codeunit 51105 "MBG Response"
{
    trigger OnRun()
    begin
        PollResponse();
    end;

    /// <summary>
    /// Polls the Azure Blob Storage inbound folder for the response file
    /// (Report_Commissioning.csv, Grundner Gateway section 2.2, command !F). Loops through
    /// all configured Grundner Setup records (each may point to a different Azure Storage
    /// account/container) and tries to download the file for each. When present, the file
    /// is downloaded, each line is logged in the Grundner Response Log, the related pick
    /// order status is updated and the source file is removed. Intended to be called from a
    /// job queue.
    /// </summary>
    procedure PollResponse()
    var
        GrundnerSetup: Record "MBG Setup";
        GrundnerAzureBlob: Codeunit "MBG Azure Blob";
        Content: Text;
    begin
        if GrundnerSetup.FindSet() then
            repeat
                if GrundnerAzureBlob.TryDownloadFile(ResponseFileNameTok, 'inbound', Content, GrundnerSetup."Location Code") then begin
                    ProcessResponseFile(Content);
                    GrundnerAzureBlob.DeleteFile(ResponseFileNameTok, 'inbound', GrundnerSetup."Location Code");
                end;
            until GrundnerSetup.Next() = 0;
    end;

    /// <summary>
    /// Simulates the board warehouse's response for a just-sent pick log entry, so the
    /// full round trip (send, response, register) can be tested without the physical
    /// Grundner machine. Only runs when the entry's board warehouse setup has the Test
    /// flag set; uploads a dummy Report_Commissioning.csv - every line delivered in full,
    /// only the last one flagged Finished - to the inbound folder, the same location
    /// PollResponse downloads the real response file from.
    /// </summary>
    /// <param name="PickLog">The pick log entry that was just sent.</param>
    procedure CreateDummyResponseFile(PickLog: Record "MBG Pick Log")
    var
        GrundnerSetup: Record "MBG Setup";
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
        GrundnerAzureBlob: Codeunit "MBG Azure Blob";
    begin
        GrundnerSetupMgt.GetSetup(GrundnerSetup, PickLog."Location Code");
        if not GrundnerSetup."Test Mode" then
            exit;

        GrundnerAzureBlob.UploadFile(ResponseFileNameTok, BuildDummyResponseCsv(PickLog), 'inbound', PickLog."Location Code");
    end;

    /// <summary>
    /// Builds a dummy Report_Commissioning.csv content for a pick log entry: one line per
    /// log line, delivered in full, with only the last line flagged Finished (= 1).
    /// </summary>
    /// <param name="PickLog">The pick log entry to build the dummy response for.</param>
    local procedure BuildDummyResponseCsv(PickLog: Record "MBG Pick Log"): Text
    var
        LogLine: Record "MBG Pick Log Line";
        CsvText: Text;
        LineNo: Integer;
        LineCount: Integer;
    begin
        LogLine.SetRange("Log Entry No.", PickLog."Entry No.");
        LineCount := LogLine.Count();
        LogLine.SetCurrentKey("Log Entry No.", "Sequence No.");
        if LogLine.FindSet() then
            repeat
                LineNo += 1;
                CsvText += BuildDummyResponseLine(PickLog."Job No.", LogLine."Type No.", LogLine.Quantity, PickLog."Output Place No.", LogLine."Element ID", LineNo = LineCount) + GetCRLF();
            until LogLine.Next() = 0;
        exit(CsvText);
    end;

    local procedure BuildDummyResponseLine(JobNo: Text[8]; TypeNo: Integer; Quantity: Integer; OutputPlaceNo: Integer; ElementID: Text[14]; Finished: Boolean): Text
    var
        LineTok: Label '%1;%2;%3;0;%4;%5;1;%6;;;;0;%7;%8', Locked = true;
        FinishedFlag: Text[1];
    begin
        if Finished then
            FinishedFlag := '1'
        else
            FinishedFlag := '0';

        exit(StrSubstNo(LineTok, JobNo, TypeNo, Quantity, OutputPlaceNo, FinishedFlag, ElementID,
            Format(Today(), 0, '<Day,2>.<Month,2>.<Year4>'), Format(Time(), 0, '<Hours24,2>:<Minutes,2>:<Seconds,2>')));
    end;

    local procedure GetCRLF(): Text[2]
    begin
        exit(TypeHelper.CRLFSeparator());
    end;

    /// <summary>
    /// Processes the content of Report_Commissioning.csv. Writes one Grundner Response Log
    /// entry per delivered board and updates the status of the related pick order.
    /// </summary>
    /// <param name="Content">The raw content of the response file.</param>
    local procedure ProcessResponseFile(Content: Text)
    var
        ResponseLog: Record "MBG Response Log";
        Lines: List of [Text];
        FieldValues: List of [Text];
        Line: Text;
        JobNo: Text[8];
        TypeNo: Integer;
        QuantityDelivered: Integer;
        Finished: Boolean;
    begin
        Lines := SplitLines(Content);
        foreach Line in Lines do
            if Line.Trim() <> '' then begin
                FieldValues := Line.Split(';');
                if FieldValues.Count() >= 6 then begin
                    JobNo := CopyStr(GetField(FieldValues, 1), 1, MaxStrLen(JobNo));
                    TypeNo := TextToInt(GetField(FieldValues, 2));
                    QuantityDelivered := TextToInt(GetField(FieldValues, 3));
                    Finished := GetField(FieldValues, 6) = '1';

                    ResponseLog.Init();
                    ResponseLog."Entry No." := 0;
                    ResponseLog."Job No." := JobNo;
                    ResponseLog."Type No." := TypeNo;
                    ResponseLog."Quantity Delivered" := QuantityDelivered;
                    ResponseLog."Output Place No." := TextToInt(GetField(FieldValues, 5));
                    ResponseLog.Finished := Finished;
                    ResponseLog."Delivery Date" := ParseDate(GetField(FieldValues, 13));
                    ResponseLog."Delivery Time" := ParseTime(GetField(FieldValues, 14));
                    ResponseLog."Processed On" := CurrentDateTime();
                    SetStatus(ResponseLog, JobNo, TypeNo, QuantityDelivered);
                    ResponseLog.Insert(true);

                    UpdateOrderStatus(JobNo, Finished);
                    UpdateQtyToHandle(JobNo, TypeNo, QuantityDelivered);
                end;
            end;
    end;

    /// <summary>
    /// Determines the response status by comparing the delivered quantity with the quantity
    /// on the sent pick order for the same job number and type number.
    /// </summary>
    /// <param name="ResponseLog">The response log entry to update.</param>
    /// <param name="JobNo">The Grundner job number.</param>
    /// <param name="TypeNo">The Grundner type number.</param>
    /// <param name="QuantityDelivered">The delivered quantity reported by the machine.</param>
    local procedure SetStatus(var ResponseLog: Record "MBG Response Log"; JobNo: Text[8]; TypeNo: Integer; QuantityDelivered: Integer)
    var
        PickLog: Record "MBG Pick Log";
        PickLogLine: Record "MBG Pick Log Line";
        ExpectedQuantity: Integer;
        LineFound: Boolean;
    begin
        PickLog.SetRange("Job No.", JobNo);
        if PickLog.FindFirst() then begin
            PickLogLine.SetRange("Log Entry No.", PickLog."Entry No.");
            PickLogLine.SetRange("Type No.", TypeNo);
            LineFound := PickLogLine.FindSet();
            if LineFound then
                repeat
                    ExpectedQuantity += PickLogLine.Quantity;
                until PickLogLine.Next() = 0;
        end;

        // no matching pick line for this type means the wrong article was reported, not a quantity mismatch
        if not LineFound then begin
            ResponseLog.Status := ResponseLog.Status::Variance;
            ResponseLog."Variance Description" := CopyStr(StrSubstNo(UnexpectedTypeMsg, TypeNo, JobNo), 1, MaxStrLen(ResponseLog."Variance Description"));
        end else
            if ExpectedQuantity <> QuantityDelivered then begin
                ResponseLog.Status := ResponseLog.Status::Variance;
                ResponseLog."Variance Description" := CopyStr(StrSubstNo(VarianceMsg, ExpectedQuantity, QuantityDelivered), 1, MaxStrLen(ResponseLog."Variance Description"));
            end else
                ResponseLog.Status := ResponseLog.Status::Processed;
    end;

    /// <summary>
    /// Sets the status of the related pick order to Processed once the final board of the
    /// job (finished = 1) has been reported.
    /// </summary>
    /// <param name="JobNo">The Grundner job number.</param>
    /// <param name="Finished">True when this is the last board of the job.</param>
    local procedure UpdateOrderStatus(JobNo: Text[8]; Finished: Boolean)
    var
        PickLog: Record "MBG Pick Log";
    begin
        if not Finished then
            exit;

        PickLog.SetRange("Job No.", JobNo);
        if PickLog.FindSet() then
            repeat
                if PickLog.Status = PickLog.Status::Sent then begin
                    PickLog.Status := PickLog.Status::Processed;
                    PickLog.Modify();
                end;
            until PickLog.Next() = 0;
    end;

    /// <summary>
    /// Increases Qty. to Handle on the source Take line and its matching Place line
    /// (both cleared when the pick line was created, see codeunit "Grundner Setup Mgt.")
    /// by the quantity confirmed delivered by the board warehouse, capped at Qty.
    /// Outstanding so it can never be set too high.
    /// </summary>
    /// <param name="JobNo">The Grundner job number.</param>
    /// <param name="TypeNo">The Grundner type number reported.</param>
    /// <param name="QuantityDelivered">The delivered quantity reported by the machine.</param>
    local procedure UpdateQtyToHandle(JobNo: Text[8]; TypeNo: Integer; QuantityDelivered: Integer)
    var
        PickLog: Record "MBG Pick Log";
        Item: Record Item;
    begin
        PickLog.SetRange("Job No.", JobNo);
        if not PickLog.FindFirst() then
            exit;

        Item.SetRange("Grundner Type No.", TypeNo);
        if not Item.FindFirst() then
            exit;

        UpdateActionLineQtyToHandle(PickLog, Item."No.", Enum::"Warehouse Action Type"::Take, QuantityDelivered);
        UpdateActionLineQtyToHandle(PickLog, Item."No.", Enum::"Warehouse Action Type"::Place, QuantityDelivered);
    end;

    /// <summary>
    /// Increases Qty. to Handle on the warehouse activity line matching the given pick
    /// order, item and action type (Take or Place) by the delivered quantity, capped at
    /// Qty. Outstanding so it can never be set too high.
    /// </summary>
    /// <param name="PickLog">The Grundner pick log entry the delivery belongs to.</param>
    /// <param name="ItemNo">The item number reported delivered.</param>
    /// <param name="ActionType">The warehouse activity line action type to update (Take or Place).</param>
    /// <param name="QuantityDelivered">The delivered quantity reported by the machine.</param>
    local procedure UpdateActionLineQtyToHandle(PickLog: Record "MBG Pick Log"; ItemNo: Code[20]; ActionType: Enum "Warehouse Action Type"; QuantityDelivered: Integer)
    var
        WhseActLine: Record "Warehouse Activity Line";
        NewQtyToHandle: Decimal;
    begin
        WhseActLine.SetRange("Activity Type", WhseActLine."Activity Type"::Pick);
        WhseActLine.SetRange("No.", PickLog."Pick No.");
        WhseActLine.SetRange("Action Type", ActionType);
        WhseActLine.SetRange("Split No.", PickLog."Split No.");
        WhseActLine.SetRange("Item No.", ItemNo);
        if not WhseActLine.FindFirst() then
            exit;

        NewQtyToHandle := WhseActLine."Qty. to Handle" + QuantityDelivered;
        if NewQtyToHandle > WhseActLine."Qty. Outstanding" then
            NewQtyToHandle := WhseActLine."Qty. Outstanding";
        WhseActLine.Validate("Qty. to Handle", NewQtyToHandle);
        WhseActLine.Modify(true);
    end;

    local procedure SplitLines(Content: Text): List of [Text]
    var
        CarriageReturn: Char;
        LineFeed: Char;
    begin
        CarriageReturn := 13;
        LineFeed := 10;
        Content := Content.Replace(Format(CarriageReturn), '');
        exit(Content.Split(Format(LineFeed)));
    end;

    local procedure GetField(FieldValues: List of [Text]; Index: Integer): Text
    begin
        if (Index >= 1) and (Index <= FieldValues.Count()) then
            exit(FieldValues.Get(Index).Trim());
        exit('');
    end;

    local procedure TextToInt(Value: Text): Integer
    var
        DecimalValue: Decimal;
    begin
        Value := Value.Trim();
        if Value = '' then
            exit(0);
        if Evaluate(DecimalValue, Value, 9) then
            exit(Round(DecimalValue, 1, '='));
        exit(0);
    end;

    local procedure ParseDate(Value: Text): Date
    var
        Parts: List of [Text];
        DayValue: Integer;
        MonthValue: Integer;
        YearValue: Integer;
    begin
        Value := Value.Trim();
        if Value = '' then
            exit(0D);

        Parts := Value.Split('.');
        if Parts.Count() <> 3 then
            exit(0D);

        if Evaluate(DayValue, Parts.Get(1)) and Evaluate(MonthValue, Parts.Get(2)) and Evaluate(YearValue, Parts.Get(3)) then
            if (DayValue in [1 .. 31]) and (MonthValue in [1 .. 12]) and (YearValue > 0) then
                exit(DMY2Date(DayValue, MonthValue, YearValue));

        exit(0D);
    end;

    local procedure ParseTime(Value: Text): Time
    var
        TimeValue: Time;
    begin
        Value := Value.Trim();
        if Value = '' then
            exit(0T);
        if Evaluate(TimeValue, Value) then
            exit(TimeValue);
        exit(0T);
    end;

    var
        TypeHelper: Codeunit "Type Helper";
        ResponseFileNameTok: Label 'Report_Commissioning.csv', Locked = true;
        VarianceMsg: Label 'Expected %1 boards but %2 were delivered.', Comment = '%1 = expected quantity, %2 = delivered quantity';
        UnexpectedTypeMsg: Label 'Type No. %1 was not expected on job %2.', Comment = '%1 = Grundner type number, %2 = job number';
}
