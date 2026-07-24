codeunit 51100 "Grundner Shipment"
{
    /// <summary>
    /// Determines whether the given pick order can be sent to the board warehouse.
    /// Requires at least one pick line on a board warehouse location, a valid Grundner
    /// type number on all relevant items, and that the order has not yet been sent.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to check.</param>
    /// <returns>True if the order may be sent.</returns>
    procedure CanBeSent(WarehouseActivityHeader: Record "Warehouse Activity Header"): Boolean
    var
        WhseActLine: Record "Warehouse Activity Line";
        Item: Record Item;
        GrundnerSetupMgt: Codeunit "Grundner Setup Mgt.";
        HasBoardWarehouseLine: Boolean;
    begin
        if WarehouseActivityHeader."Grundner Sent" then
            exit(false);

        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetRange("Action Type", WhseActLine."Action Type"::Take);
        if not WhseActLine.FindSet() then
            exit(false);

        repeat
            if GrundnerSetupMgt.IsBoardWarehouseLocation(WhseActLine."Location Code", WhseActLine."Bin Code") then begin
                HasBoardWarehouseLine := true;
                if not Item.Get(WhseActLine."Item No.") then
                    exit(false);
                Item.TestField("Grundner Type No.");
            end;
        until WhseActLine.Next() = 0;

        exit(HasBoardWarehouseLine);
    end;

    /// <summary>
    /// Sends the selected pick order to the Grundner board warehouse.
    /// Generates the CSV file and the BMP labels and uploads them to Azure Blob Storage.
    /// On error the status change is rolled back and the error is logged.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to send.</param>
    procedure SendPickOrder(var WarehouseActivityHeader: Record "Warehouse Activity Header")
    var
        JobNo: Text[8];
    begin
        if not CanBeSent(WarehouseActivityHeader) then
            Error(NotSendableErr);

        JobNo := GenerateJobNo(WarehouseActivityHeader."No.");

        ClearLastError();
        if DoSend(WarehouseActivityHeader, JobNo) then
            Message(SuccessMsg, JobNo)
        else begin
            LogError(WarehouseActivityHeader, JobNo, CopyStr(GetLastErrorText(), 1, 250));
            Error(FailedErr, GetLastErrorText());
        end;
    end;

    [TryFunction]
    local procedure DoSend(var WarehouseActivityHeader: Record "Warehouse Activity Header"; JobNo: Text[8])
    var
        GrundnerSetup: Record "Grundner Setup";
        PickLog: Record "Grundner Pick Log";
        LogLine: Record "Grundner Pick Log Line";
        GrundnerSetupMgt: Codeunit "Grundner Setup Mgt.";
        GrundnerAzureBlob: Codeunit "Grundner Azure Blob";
        GrundnerLabelGeneration: Codeunit "Grundner Label Generation";
        LocationCode: Code[10];
        OutputPlaceNo: Integer;
        CsvText: Text;
    begin
        LocationCode := GetBoardWarehouseLocationCode(WarehouseActivityHeader);
        GrundnerSetupMgt.GetSetup(GrundnerSetup, LocationCode);
        OutputPlaceNo := GetOutputPlaceNo(WarehouseActivityHeader, GrundnerSetup);

        WriteLogHeader(WarehouseActivityHeader, JobNo, OutputPlaceNo, PickLog);
        BuildOrder(WarehouseActivityHeader, GrundnerSetup, PickLog, JobNo, OutputPlaceNo, CsvText);

        GrundnerAzureBlob.UploadFile('output_commissioning.csv', CsvText, 'outbound', LocationCode);

        LogLine.SetRange("Log Entry No.", PickLog."Entry No.");
        GrundnerLabelGeneration.CreateLabels(JobNo, LogLine, LocationCode);

        WarehouseActivityHeader."Grundner Sent" := true;
        WarehouseActivityHeader."Grundner Sent On" := CurrentDateTime();
        WarehouseActivityHeader."Grundner Sent By" := CopyStr(UserId(), 1, 50);
        WarehouseActivityHeader.Modify();
    end;

    local procedure WriteLogHeader(WarehouseActivityHeader: Record "Warehouse Activity Header"; JobNo: Text[8]; OutputPlaceNo: Integer; var PickLog: Record "Grundner Pick Log")
    begin
        PickLog.Init();
        PickLog."Job No." := JobNo;
        PickLog."Pick No." := WarehouseActivityHeader."No.";
        PickLog."Sent Date" := Today();
        PickLog."Sent Time" := Time();
        PickLog."Sent By" := CopyStr(UserId(), 1, 50);
        PickLog."Output Place No." := OutputPlaceNo;
        PickLog.Status := PickLog.Status::Sent;
        ResolveShipTo(WarehouseActivityHeader, PickLog);
        PickLog.Insert(true);
    end;

    local procedure ResolveShipTo(WarehouseActivityHeader: Record "Warehouse Activity Header"; var PickLog: Record "Grundner Pick Log")
    var
        WhseActLine: Record "Warehouse Activity Line";
        SalesHeader: Record "Sales Header";
    begin
        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        if not WhseActLine.FindFirst() then
            exit;

        if WhseActLine."Source Type" <> Database::"Sales Line" then
            exit;

        if not SalesHeader.Get(WhseActLine."Source Subtype", WhseActLine."Source No.") then
            exit;

        PickLog."Ship-to Name" := SalesHeader."Ship-to Name";
        PickLog."Ship-to Address" := SalesHeader."Ship-to Address";
        PickLog."Ship-to Post Code" := SalesHeader."Ship-to Post Code";
        PickLog."Ship-to City" := SalesHeader."Ship-to City";
    end;

    local procedure BuildOrder(WarehouseActivityHeader: Record "Warehouse Activity Header"; GrundnerSetup: Record "Grundner Setup"; var PickLog: Record "Grundner Pick Log"; JobNo: Text[8]; OutputPlaceNo: Integer; var CsvText: Text)
    var
        WhseActLine: Record "Warehouse Activity Line";
        Item: Record Item;
        TempBuffer: Record "Grundner Pick Log Line" temporary;
        CoverBoardType: Integer;
        CoverCartonType: Integer;
        SeqNo: Integer;
        LineCount: Integer;
    begin
        CoverBoardType := GetTypeNo(GrundnerSetup."Cover Board Item No.");
        CoverCartonType := GetTypeNo(GrundnerSetup."Cover Carton Item No.");
        if CoverBoardType <= 0 then
            Error(TypeNoNotSetErr, GrundnerSetup.FieldCaption("Cover Board Item No."), GrundnerSetup."Cover Board Item No.");
        if CoverCartonType <= 0 then
            Error(TypeNoNotSetErr, GrundnerSetup.FieldCaption("Cover Carton Item No."), GrundnerSetup."Cover Carton Item No.");

        // Collect pick lines in a temporary buffer, sorted by Grundner Sequence No.
        WhseActLine.SetCurrentKey("Grundner Sequence No.");
        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetRange("Action Type", WhseActLine."Action Type"::Take);
        if WhseActLine.FindSet() then
            repeat
                if IsBoardWarehouse(WhseActLine."Location Code", WhseActLine."Bin Code") then begin
                    Item.Get(WhseActLine."Item No.");
                    TempBuffer.Init();
                    TempBuffer."Entry No." += 1;
                    TempBuffer."Sequence No." := WhseActLine."Grundner Sequence No.";
                    TempBuffer."Item No." := WhseActLine."Item No.";
                    TempBuffer.Description := CopyStr(WhseActLine.Description, 1, 100);
                    TempBuffer."Type No." := Item."Grundner Type No.";
                    TempBuffer.Quantity := Round(WhseActLine.Quantity, 1, '=');
                    TempBuffer."Line Type" := TempBuffer."Line Type"::"Pick Line";
                    TempBuffer.Insert();
                end;
            until WhseActLine.Next() = 0;

        SeqNo := 0;
        CsvText := '';

        // Line 1: Cover Board
        SeqNo += 1;
        WriteLogLine(PickLog."Entry No.", SeqNo, GrundnerSetup."Cover Board Item No.", 'Cover Board', CoverBoardType, 1, JobNo, TempBuffer."Line Type"::"Cover Board");
        AddCsvLine(CsvText, JobNo, CoverBoardType, 1, OutputPlaceNo);
        LineCount += 1;

        // Lines 2..N: Pick lines in sequence
        TempBuffer.SetCurrentKey("Sequence No.");
        if TempBuffer.FindSet() then
            repeat
                SeqNo += 1;
                WriteLogLine(PickLog."Entry No.", SeqNo, TempBuffer."Item No.", TempBuffer.Description, TempBuffer."Type No.", TempBuffer.Quantity, JobNo, TempBuffer."Line Type"::"Pick Line");
                AddCsvLine(CsvText, JobNo, TempBuffer."Type No.", TempBuffer.Quantity, OutputPlaceNo);
                LineCount += 1;
            until TempBuffer.Next() = 0;

        // Last line: Cover Carton
        SeqNo += 1;
        WriteLogLine(PickLog."Entry No.", SeqNo, GrundnerSetup."Cover Carton Item No.", 'Cover Carton', CoverCartonType, 1, JobNo, TempBuffer."Line Type"::"Cover Carton");
        AddCsvLine(CsvText, JobNo, CoverCartonType, 1, OutputPlaceNo);
        LineCount += 1;

        PickLog."No. of Lines" := LineCount;
        PickLog."Type No." := CoverBoardType;
        PickLog.Modify();
    end;

    local procedure WriteLogLine(LogEntryNo: Integer; SequenceNo: Integer; ItemNo: Code[20]; Description: Text[100]; TypeNo: Integer; Quantity: Integer; JobNo: Text[8]; LineType: Option "Cover Board","Pick Line","Cover Carton")
    var
        LogLine: Record "Grundner Pick Log Line";
    begin
        LogLine.Init();
        LogLine."Log Entry No." := LogEntryNo;
        LogLine."Sequence No." := SequenceNo;
        LogLine."Item No." := ItemNo;
        LogLine.Description := Description;
        LogLine."Type No." := TypeNo;
        LogLine.Quantity := Quantity;
        LogLine."Element ID" := GenerateElementID(JobNo, SequenceNo);
        LogLine."Line Type" := LineType;
        LogLine.Insert(true);
    end;

    /// <summary>
    /// Shortens the Business Central number to a maximum of 8 alphanumeric characters (job no.).
    /// </summary>
    /// <param name="No">The BC warehouse pick number.</param>
    /// <returns>A job number of at most 8 characters.</returns>
    procedure GenerateJobNo(No: Code[20]): Text[8]
    var
        Clean: Text;
        Character: Char;
        i: Integer;
    begin
        for i := 1 to StrLen(No) do begin
            Character := No[i];
            if Character in ['0' .. '9', 'A' .. 'Z', 'a' .. 'z'] then
                Clean += Format(Character);
        end;
        if StrLen(Clean) > 8 then
            Clean := CopyStr(Clean, StrLen(Clean) - 7, 8);
        exit(CopyStr(Clean, 1, 8));
    end;

    local procedure GenerateElementID(JobNo: Text[8]; SequenceNo: Integer): Text[14]
    var
        ElementID: Text;
        Suffix: Text;
        MaxJobLen: Integer;
    begin
        Suffix := '_' + Format(SequenceNo);
        MaxJobLen := 14 - StrLen(Suffix);
        if StrLen(JobNo) > MaxJobLen then
            ElementID := CopyStr(JobNo, StrLen(JobNo) - MaxJobLen + 1, MaxJobLen) + Suffix
        else
            ElementID := JobNo + Suffix;
        exit(CopyStr(ElementID, 1, 14));
    end;

    /// <summary>
    /// Builds one CSV line according to Grundner Gateway Communication section 1.3 (command !P).
    /// Format: job-no;type;quantity;output-place;0;0;0;0;;
    /// </summary>
    /// <param name="JobNo">The Grundner job number.</param>
    /// <param name="TypeNo">The Grundner type number of the item.</param>
    /// <param name="Quantity">The number of boards.</param>
    /// <param name="OutputPlaceNo">The output place number.</param>
    /// <returns>The built CSV line.</returns>
    procedure BuildCsvLine(JobNo: Text[8]; TypeNo: Integer; Quantity: Integer; OutputPlaceNo: Integer): Text
    var
        LineTok: Label '%1;%2;%3;%4;0;0;0;0;;', Locked = true;
    begin
        exit(StrSubstNo(LineTok, JobNo, TypeNo, Quantity, OutputPlaceNo));
    end;

    local procedure AddCsvLine(var CsvText: Text; JobNo: Text[8]; TypeNo: Integer; Quantity: Integer; OutputPlaceNo: Integer)
    begin
        CsvText += BuildCsvLine(JobNo, TypeNo, Quantity, OutputPlaceNo) + GetCRLF();
    end;

    /// <summary>
    /// Checks whether all pick lines on a board warehouse location have a valid
    /// Grundner type number.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to check.</param>
    /// <returns>True if all relevant items have a type number greater than 0.</returns>
    procedure ValidatePickLines(WarehouseActivityHeader: Record "Warehouse Activity Header"): Boolean
    var
        WhseActLine: Record "Warehouse Activity Line";
        Item: Record Item;
    begin
        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetRange("Action Type", WhseActLine."Action Type"::Take);
        if WhseActLine.FindSet() then
            repeat
                if IsBoardWarehouse(WhseActLine."Location Code", WhseActLine."Bin Code") then
                    if not Item.Get(WhseActLine."Item No.") or (Item."Grundner Type No." <= 0) then
                        exit(false);
            until WhseActLine.Next() = 0;
        exit(true);
    end;

    local procedure GetOutputPlaceNo(WarehouseActivityHeader: Record "Warehouse Activity Header"; GrundnerSetup: Record "Grundner Setup"): Integer
    var
        WhseActLine: Record "Warehouse Activity Line";
        OutputPlace: Record "Grundner Output Place";
        GrundnerSetupMgt: Codeunit "Grundner Setup Mgt.";
        OutputPlaceCode: Code[20];
    begin
        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetRange("Action Type", WhseActLine."Action Type"::Take);
        if WhseActLine.FindSet() then
            repeat
                OutputPlaceCode := GrundnerSetupMgt.GetOutputPlaceCode(WhseActLine."Location Code");
                if (OutputPlaceCode <> '') and OutputPlace.Get(OutputPlaceCode) then
                    exit(OutputPlace."Output Place No.");
            until WhseActLine.Next() = 0;
        if OutputPlace.Get(GrundnerSetup."Default Output Place Code") then
            exit(OutputPlace."Output Place No.");
        exit(0);
    end;

    local procedure IsBoardWarehouse(LocationCode: Code[10]; BinCode: Code[10]): Boolean
    var
        GrundnerSetupMgt: Codeunit "Grundner Setup Mgt.";
    begin
        exit(GrundnerSetupMgt.IsBoardWarehouseLocation(LocationCode, BinCode));
    end;

    /// <summary>
    /// Determines the board warehouse storage location the pick order is taken
    /// from, used to resolve the applicable Grundner Setup record. Returns the
    /// location of the first Take line on a board warehouse location.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to check.</param>
    /// <returns>The board warehouse storage location code, or blank if none found.</returns>
    local procedure GetBoardWarehouseLocationCode(WarehouseActivityHeader: Record "Warehouse Activity Header"): Code[10]
    var
        WhseActLine: Record "Warehouse Activity Line";
    begin
        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetRange("Action Type", WhseActLine."Action Type"::Take);
        if WhseActLine.FindSet() then
            repeat
                if IsBoardWarehouse(WhseActLine."Location Code", WhseActLine."Bin Code") then
                    exit(WhseActLine."Location Code");
            until WhseActLine.Next() = 0;
        exit('');
    end;

    local procedure GetTypeNo(ItemNo: Code[20]): Integer
    var
        Item: Record Item;
    begin
        if Item.Get(ItemNo) then
            exit(Item."Grundner Type No.");
        exit(0);
    end;

    local procedure LogError(WarehouseActivityHeader: Record "Warehouse Activity Header"; JobNo: Text[8]; ErrorMessage: Text[250])
    var
        PickLog: Record "Grundner Pick Log";
    begin
        PickLog.Init();
        PickLog."Job No." := JobNo;
        PickLog."Pick No." := WarehouseActivityHeader."No.";
        PickLog."Sent Date" := Today();
        PickLog."Sent Time" := Time();
        PickLog."Sent By" := CopyStr(UserId(), 1, 50);
        PickLog.Status := PickLog.Status::Error;
        PickLog."Error Message" := ErrorMessage;
        PickLog.Insert(true);
        Commit();
    end;

    local procedure GetCRLF(): Text[2]
    begin
        exit(TypeHelper.CRLFSeparator());
    end;

    var
        TypeHelper: Codeunit "Type Helper";
        SuccessMsg: Label 'Order %1 successfully sent to the board warehouse.', Comment = '%1 = job no.';
        FailedErr: Label 'Sending failed: %1', Comment = '%1 = error message';
        NotSendableErr: Label 'This pick order cannot be sent. Check that there are board warehouse lines with a valid Grundner type number and that the order has not yet been sent.';
        TypeNoNotSetErr: Label 'The item %2 used as %1 in the Grundner Setup does not have a Grundner Type No. Set this on the Item Card (Grundner FastTab) first.', Comment = '%1 = field caption, %2 = item no.';
}
