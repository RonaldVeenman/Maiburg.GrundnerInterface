codeunit 51100 "MBG Shipment"
{
    /// <summary>
    /// Determines whether the main (unsplit) order can be sent to the board warehouse.
    /// Requires at least one pick line on a board warehouse location, a valid Grundner
    /// type number on all relevant items, and that the order has not yet been sent.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to check.</param>
    /// <returns>True if the order may be sent.</returns>
    procedure CanBeSent(WarehouseActivityHeader: Record "Warehouse Activity Header"): Boolean
    begin
        exit(CanBeSent(WarehouseActivityHeader, 0));
    end;

    /// <summary>
    /// Determines whether the given sub-order (or the main order, if SplitNo = 0) can be
    /// sent to the board warehouse. Requires at least one pick line on a board warehouse
    /// location in that split, a valid Grundner type number on all relevant items, and
    /// that the split has not already been sent.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to check.</param>
    /// <param name="SplitNo">The sub-order number to check, or 0 for the main order.</param>
    /// <returns>True if the split may be sent.</returns>
    procedure CanBeSent(WarehouseActivityHeader: Record "Warehouse Activity Header"; SplitNo: Integer): Boolean
    var
        WhseActLine: Record "Warehouse Activity Line";
        Item: Record Item;
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
        HasBoardWarehouseLine: Boolean;
    begin
        if (SplitNo = 0) and WarehouseActivityHeader."Grundner Sent" then
            exit(false);
        if IsSplitSent(WarehouseActivityHeader, SplitNo) then
            exit(false);

        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetRange("Action Type", WhseActLine."Action Type"::Take);
        WhseActLine.SetRange("Split No.", SplitNo);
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
    /// Queues the main (unsplit) pick order for sending to the Grundner board warehouse.
    /// Creates the Grundner Pick Log entry (status Created) and its log lines; the CSV file
    /// and BMP labels are only generated and uploaded when the queue is actually processed
    /// (see codeunit "Grundner Queue Processor"), since the physical board warehouse can
    /// only handle one order at a time.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to queue.</param>
    procedure QueuePickOrder(var WarehouseActivityHeader: Record "Warehouse Activity Header")
    begin
        QueuePickOrder(WarehouseActivityHeader, 0);
    end;

    /// <summary>
    /// Queues the given sub-order (or the main order, if SplitNo = 0) for sending to the
    /// Grundner board warehouse. Creates its own Grundner Pick Log entry (status Created)
    /// and log lines, with a job number derived from the pick order and the split number.
    /// The CSV file and BMP labels are only generated and uploaded when the queue is
    /// actually processed. On error the status change is rolled back and the error is
    /// logged. The header's Sent fields (used to lock the order against re-queueing) are
    /// only updated when the main order (SplitNo = 0) is queued.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to queue.</param>
    /// <param name="SplitNo">The sub-order number to queue, or 0 for the main order.</param>
    procedure QueuePickOrder(var WarehouseActivityHeader: Record "Warehouse Activity Header"; SplitNo: Integer)
    var
        JobNo: Text[8];
    begin
        AutoSplitByLocation(WarehouseActivityHeader);

        if not CanBeSent(WarehouseActivityHeader, SplitNo) then
            Error(NotSendableErr);

        JobNo := QueueOneSplit(WarehouseActivityHeader, SplitNo);
        Message(QueuedMsg, JobNo);
    end;

    /// <summary>
    /// Queues the main order and every sub-order (split) that can currently be sent, in a
    /// single call. A pick order auto-split by location (see AutoSplitByLocation) otherwise
    /// requires each sub-order to be queued separately via its own Grundner Order Details
    /// screen; this is used by the "Queue order for board warehouse" action on the Warehouse
    /// Pick page so that one click queues all of them.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to queue.</param>
    /// <returns>The Grundner job numbers of the splits that were queued.</returns>
    procedure QueueAllSplits(var WarehouseActivityHeader: Record "Warehouse Activity Header"): List of [Text]
    var
        WhseActLine: Record "Warehouse Activity Line";
        JobNos: List of [Text];
        SplitNo: Integer;
        IsFirstLine: Boolean;
    begin
        AutoSplitByLocation(WarehouseActivityHeader);

        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetRange("Action Type", WhseActLine."Action Type"::Take);
        WhseActLine.SetRange("Board Warehouse", true);
        WhseActLine.SetCurrentKey("Split No.");
        WhseActLine.SetAscending("Split No.", true);
        if not WhseActLine.FindSet() then
            exit(JobNos);

        // Lines are sorted by Split No., so a distinct split starts whenever the value changes.
        IsFirstLine := true;
        repeat
            if IsFirstLine or (WhseActLine."Split No." <> SplitNo) then begin
                SplitNo := WhseActLine."Split No.";
                IsFirstLine := false;
                if CanBeSent(WarehouseActivityHeader, SplitNo) then
                    JobNos.Add(QueueOneSplit(WarehouseActivityHeader, SplitNo));
            end;
        until WhseActLine.Next() = 0;

        exit(JobNos);
    end;

    local procedure QueueOneSplit(var WarehouseActivityHeader: Record "Warehouse Activity Header"; SplitNo: Integer): Text[8]
    var
        GrundnerSetup: Record "MBG Setup";
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
        LocationCode: Code[10];
        JobNo: Text[8];
    begin
        LocationCode := GetBoardWarehouseLocationCode(WarehouseActivityHeader, SplitNo);
        GrundnerSetupMgt.GetSetup(GrundnerSetup, LocationCode);
        JobNo := GenerateJobNo(GrundnerSetup);

        ClearLastError();
        if DoQueue(WarehouseActivityHeader, GrundnerSetup, LocationCode, JobNo, SplitNo) then
            exit(JobNo);

        LogError(WarehouseActivityHeader, JobNo, SplitNo, CopyStr(GetLastErrorText(), 1, 250));
        Error(FailedErr, GetLastErrorText());
    end;

    [TryFunction]
    local procedure DoQueue(var WarehouseActivityHeader: Record "Warehouse Activity Header"; GrundnerSetup: Record "MBG Setup"; LocationCode: Code[10]; JobNo: Text[8]; SplitNo: Integer)
    var
        PickLog: Record "MBG Pick Log";
        OutputPlaceNo: Integer;
    begin
        OutputPlaceNo := GetOutputPlaceNo(WarehouseActivityHeader, GrundnerSetup, SplitNo);

        WriteLogHeader(WarehouseActivityHeader, JobNo, SplitNo, LocationCode, OutputPlaceNo, PickLog);
        BuildOrder(WarehouseActivityHeader, GrundnerSetup, PickLog, JobNo, SplitNo);

        if SplitNo = 0 then begin
            WarehouseActivityHeader."Grundner Sent" := true;
            WarehouseActivityHeader."Grundner Sent On" := CurrentDateTime();
            WarehouseActivityHeader."Grundner Sent By" := CopyStr(UserId(), 1, 50);
            WarehouseActivityHeader.Modify();
        end;
    end;

    local procedure WriteLogHeader(WarehouseActivityHeader: Record "Warehouse Activity Header"; JobNo: Text[8]; SplitNo: Integer; LocationCode: Code[10]; OutputPlaceNo: Integer; var PickLog: Record "MBG Pick Log")
    begin
        PickLog.Init();
        PickLog."Job No." := JobNo;
        PickLog."Pick No." := WarehouseActivityHeader."No.";
        PickLog."Split No." := SplitNo;
        PickLog."Sent Date" := Today();
        PickLog."Sent Time" := Time();
        PickLog."Sent By" := CopyStr(UserId(), 1, 50);
        PickLog."Output Place No." := OutputPlaceNo;
        PickLog."Location Code" := LocationCode;
        PickLog.Status := PickLog.Status::Created;
        PickLog."Queue Priority" := GetNextQueuePriority();
        ResolveShipTo(WarehouseActivityHeader, PickLog);
        PickLog.Insert(true);
    end;

    local procedure GetNextQueuePriority(): Integer
    var
        PickLog: Record "MBG Pick Log";
    begin
        PickLog.SetCurrentKey("Queue Priority");
        if PickLog.FindLast() then
            exit(PickLog."Queue Priority" + 10000);
        exit(10000);
    end;

    local procedure ResolveShipTo(WarehouseActivityHeader: Record "Warehouse Activity Header"; var PickLog: Record "MBG Pick Log")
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
        PickLog."Ship-to Country/Region Code" := SalesHeader."Ship-to Country/Region Code";
        PickLog."Sales Order No." := SalesHeader."No.";
    end;

    local procedure BuildOrder(WarehouseActivityHeader: Record "Warehouse Activity Header"; GrundnerSetup: Record "MBG Setup"; var PickLog: Record "MBG Pick Log"; JobNo: Text[8]; SplitNo: Integer)
    var
        WhseActLine: Record "Warehouse Activity Line";
        Item: Record Item;
        TempBuffer: Record "MBG Pick Log Line" temporary;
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

        // Collect pick lines in a temporary buffer, sorted by Sequence No.
        WhseActLine.SetCurrentKey("Sequence No.");
        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetRange("Action Type", WhseActLine."Action Type"::Take);
        WhseActLine.SetRange("Split No.", SplitNo);
        if WhseActLine.FindSet() then
            repeat
                if IsBoardWarehouse(WhseActLine."Location Code", WhseActLine."Bin Code") then begin
                    Item.Get(WhseActLine."Item No.");
                    TempBuffer.Init();
                    TempBuffer."Entry No." += 1;
                    TempBuffer."Sequence No." := WhseActLine."Sequence No.";
                    TempBuffer."Item No." := WhseActLine."Item No.";
                    TempBuffer.Description := CopyStr(WhseActLine.Description, 1, 100);
                    TempBuffer."Type No." := Item."Grundner Type No.";
                    TempBuffer.Quantity := Round(WhseActLine.Quantity, 1, '=');
                    TempBuffer."Line Type" := TempBuffer."Line Type"::"Pick Line";
                    TempBuffer.Insert();
                end;
            until WhseActLine.Next() = 0;

        SeqNo := 0;

        // Line 1: Cover Board
        SeqNo += 1;
        WriteLogLine(PickLog."Entry No.", SeqNo, GrundnerSetup."Cover Board Item No.", 'Cover Board', CoverBoardType, 1, JobNo, TempBuffer."Line Type"::"Cover Board");
        LineCount += 1;

        // Lines 2..N: Pick lines in sequence
        TempBuffer.SetCurrentKey("Sequence No.");
        if TempBuffer.FindSet() then
            repeat
                SeqNo += 1;
                WriteLogLine(PickLog."Entry No.", SeqNo, TempBuffer."Item No.", TempBuffer.Description, TempBuffer."Type No.", TempBuffer.Quantity, JobNo, TempBuffer."Line Type"::"Pick Line");
                LineCount += 1;
            until TempBuffer.Next() = 0;

        // Last line: Cover Carton
        SeqNo += 1;
        WriteLogLine(PickLog."Entry No.", SeqNo, GrundnerSetup."Cover Carton Item No.", 'Cover Carton', CoverCartonType, 1, JobNo, TempBuffer."Line Type"::"Cover Carton");
        LineCount += 1;

        PickLog."No. of Lines" := LineCount;
        PickLog."Type No." := CoverBoardType;
        PickLog.Modify();
    end;

    local procedure WriteLogLine(LogEntryNo: Integer; SequenceNo: Integer; ItemNo: Code[20]; Description: Text[100]; TypeNo: Integer; Quantity: Integer; JobNo: Text[8]; LineType: Option "Cover Board","Pick Line","Cover Carton")
    var
        LogLine: Record "MBG Pick Log Line";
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
    /// Generates the next Grundner job number from the setup's configured No. Series.
    /// </summary>
    /// <param name="GrundnerSetup">The setup whose No. Series is used.</param>
    /// <returns>A job number of at most 8 characters.</returns>
    procedure GenerateJobNo(GrundnerSetup: Record "MBG Setup"): Text[8]
    var
        NoSeries: Codeunit "No. Series";
    begin
        exit(CopyStr(NoSeries.GetNextNo(GrundnerSetup."No. Series"), 1, 8));
    end;

    /// <summary>
    /// Creates a single new Grundner Pick Log entry for the given (already-queued but not yet
    /// sent) order, taking one pick line for each of its lines that has a "Qty to Split" > 0,
    /// with its own job number and its own cover board/cover carton lines, so the split-off
    /// quantities can be sent to the board warehouse independently. Used to correct an order
    /// that has already been queued, without deleting and requeuing it from scratch. Cover
    /// Board/Cover Carton lines themselves cannot be split off.
    /// </summary>
    /// <param name="LogEntryNo">The "Entry No." of the Grundner Pick Log entry to split lines from.</param>
    /// <returns>The job number of the newly created entry.</returns>
    procedure SplitLogLinesToNewOrder(LogEntryNo: Integer): Text[8]
    var
        SelectedLine: Record "MBG Pick Log Line";
        PickLog: Record "MBG Pick Log";
        NewPickLog: Record "MBG Pick Log";
        GrundnerSetup: Record "MBG Setup";
        OtherPickLine: Record "MBG Pick Log Line";
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
        NewJobNo: Text[8];
        NewSeqNo: Integer;
        RemainingPickLines: Integer;
    begin
        if not PickLog.Get(LogEntryNo) then
            exit('');
        if PickLog.Status <> PickLog.Status::Created then
            Error(CannotSplitStatusErr);

        SelectedLine.SetRange("Log Entry No.", LogEntryNo);
        SelectedLine.SetRange("Line Type", SelectedLine."Line Type"::"Pick Line");
        SelectedLine.SetFilter("Qty to Split", '>0');
        if not SelectedLine.FindSet() then
            Error(NoQtyToSplitErr);

        OtherPickLine.SetRange("Log Entry No.", LogEntryNo);
        OtherPickLine.SetRange("Line Type", OtherPickLine."Line Type"::"Pick Line");
        RemainingPickLines := OtherPickLine.Count();

        GrundnerSetupMgt.GetSetup(GrundnerSetup, PickLog."Location Code");

        repeat
            if SelectedLine."Qty to Split" >= SelectedLine.Quantity then
                RemainingPickLines -= 1;
            if RemainingPickLines < 1 then
                Error(CannotSplitLastLineErr);

            if NewJobNo = '' then begin
                NewJobNo := GenerateJobNo(GrundnerSetup);
                NewPickLog := PickLog;
                NewPickLog."Entry No." := 0;
                NewPickLog."Job No." := NewJobNo;
                NewPickLog.Status := NewPickLog.Status::Created;
                NewPickLog."Queue Priority" := GetNextQueuePriority();
                NewPickLog."Error Message" := '';
                NewPickLog.Insert(true);

                NewSeqNo := 1;
                WriteLogLine(NewPickLog."Entry No.", NewSeqNo, GrundnerSetup."Cover Board Item No.", 'Cover Board', GetTypeNo(GrundnerSetup."Cover Board Item No."), 1, NewJobNo, SelectedLine."Line Type"::"Cover Board");
            end;

            NewSeqNo += 1;
            WriteLogLine(NewPickLog."Entry No.", NewSeqNo, SelectedLine."Item No.", SelectedLine.Description, SelectedLine."Type No.", SelectedLine."Qty to Split", NewJobNo, SelectedLine."Line Type"::"Pick Line");

            if SelectedLine."Qty to Split" >= SelectedLine.Quantity then
                SelectedLine.Delete()
            else begin
                SelectedLine.Quantity -= SelectedLine."Qty to Split";
                SelectedLine."Qty to Split" := 0;
                SelectedLine.Modify();
            end;
        until SelectedLine.Next() = 0;

        NewSeqNo += 1;
        WriteLogLine(NewPickLog."Entry No.", NewSeqNo, GrundnerSetup."Cover Carton Item No.", 'Cover Carton', GetTypeNo(GrundnerSetup."Cover Carton Item No."), 1, NewJobNo, SelectedLine."Line Type"::"Cover Carton");

        NewPickLog."No. of Lines" := NewSeqNo;
        NewPickLog."Type No." := GetTypeNo(GrundnerSetup."Cover Board Item No.");
        NewPickLog.Modify();

        RenumberLogLines(LogEntryNo);

        exit(NewJobNo);
    end;

    local procedure RenumberLogLines(LogEntryNo: Integer)
    var
        LogLine: Record "MBG Pick Log Line";
        PickLog: Record "MBG Pick Log";
        SeqNo: Integer;
        LineCount: Integer;
    begin
        if not PickLog.Get(LogEntryNo) then
            exit;

        LogLine.SetRange("Log Entry No.", LogEntryNo);
        LogLine.SetCurrentKey("Log Entry No.", "Sequence No.");
        if LogLine.FindSet(true) then
            repeat
                SeqNo += 1;
                LogLine."Sequence No." := SeqNo;
                LogLine."Element ID" := GenerateElementID(PickLog."Job No.", SeqNo);
                LogLine.Modify();
                LineCount += 1;
            until LogLine.Next() = 0;

        PickLog."No. of Lines" := LineCount;
        PickLog.Modify();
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

    /// <summary>
    /// Rebuilds the full commissioning CSV for a queued pick log entry from its stored
    /// Grundner Pick Log Line records, so it does not need to be kept around from the
    /// moment the order was queued until the moment it is actually sent.
    /// </summary>
    /// <param name="PickLog">The pick log entry to rebuild the CSV for.</param>
    /// <returns>The CSV content, one line per Grundner Pick Log Line, ordered by Sequence No.</returns>
    procedure BuildCsvFromLog(PickLog: Record "MBG Pick Log"): Text
    var
        LogLine: Record "MBG Pick Log Line";
        CsvText: Text;
    begin
        LogLine.SetRange("Log Entry No.", PickLog."Entry No.");
        LogLine.SetCurrentKey("Log Entry No.", "Sequence No.");
        if LogLine.FindSet() then
            repeat
                CsvText += BuildCsvLine(PickLog."Job No.", LogLine."Type No.", LogLine.Quantity, PickLog."Output Place No.") + GetCRLF();
            until LogLine.Next() = 0;
        exit(CsvText);
    end;

    /// <summary>
    /// Checks whether all pick lines on a board warehouse location in the main order have
    /// a valid Grundner type number.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to check.</param>
    /// <returns>True if all relevant items have a type number greater than 0.</returns>
    procedure ValidatePickLines(WarehouseActivityHeader: Record "Warehouse Activity Header"): Boolean
    begin
        exit(ValidatePickLines(WarehouseActivityHeader, 0));
    end;

    /// <summary>
    /// Checks whether all pick lines on a board warehouse location in the given sub-order
    /// (or the main order, if SplitNo = 0) have a valid Grundner type number.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to check.</param>
    /// <param name="SplitNo">The sub-order number to check, or 0 for the main order.</param>
    /// <returns>True if all relevant items have a type number greater than 0.</returns>
    procedure ValidatePickLines(WarehouseActivityHeader: Record "Warehouse Activity Header"; SplitNo: Integer): Boolean
    var
        WhseActLine: Record "Warehouse Activity Line";
        Item: Record Item;
    begin
        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetRange("Action Type", WhseActLine."Action Type"::Take);
        WhseActLine.SetRange("Split No.", SplitNo);
        if WhseActLine.FindSet() then
            repeat
                if IsBoardWarehouse(WhseActLine."Location Code", WhseActLine."Bin Code") then
                    if not Item.Get(WhseActLine."Item No.") or (Item."Grundner Type No." <= 0) then
                        exit(false);
            until WhseActLine.Next() = 0;
        exit(true);
    end;

    local procedure GetOutputPlaceNo(WarehouseActivityHeader: Record "Warehouse Activity Header"; GrundnerSetup: Record "MBG Setup"; SplitNo: Integer): Integer
    var
        WhseActLine: Record "Warehouse Activity Line";
        OutputPlace: Record "MBG Output Place";
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
        OutputPlaceCode: Code[20];
    begin
        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetRange("Action Type", WhseActLine."Action Type"::Take);
        WhseActLine.SetRange("Split No.", SplitNo);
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
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
    begin
        exit(GrundnerSetupMgt.IsBoardWarehouseLocation(LocationCode, BinCode));
    end;

    /// <summary>
    /// Determines the board warehouse storage location the given sub-order (or the main
    /// order, if SplitNo = 0) is taken from, used to resolve the applicable Grundner Setup
    /// record. Returns the location of the first Take line on a board warehouse location.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to check.</param>
    /// <param name="SplitNo">The sub-order number to check, or 0 for the main order.</param>
    /// <returns>The board warehouse storage location code, or blank if none found.</returns>
    local procedure GetBoardWarehouseLocationCode(WarehouseActivityHeader: Record "Warehouse Activity Header"; SplitNo: Integer): Code[10]
    var
        WhseActLine: Record "Warehouse Activity Line";
    begin
        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetRange("Action Type", WhseActLine."Action Type"::Take);
        WhseActLine.SetRange("Split No.", SplitNo);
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

    local procedure LogError(WarehouseActivityHeader: Record "Warehouse Activity Header"; JobNo: Text[8]; SplitNo: Integer; ErrorMessage: Text[250])
    var
        PickLog: Record "MBG Pick Log";
    begin
        PickLog.Init();
        PickLog."Job No." := JobNo;
        PickLog."Pick No." := WarehouseActivityHeader."No.";
        PickLog."Split No." := SplitNo;
        PickLog."Sent Date" := Today();
        PickLog."Sent Time" := Time();
        PickLog."Sent By" := CopyStr(UserId(), 1, 50);
        PickLog.Status := PickLog.Status::Error;
        PickLog."Error Message" := ErrorMessage;
        PickLog.Insert(true);
        Commit();
    end;

    /// <summary>
    /// Determines whether the given sub-order (or the main order, if SplitNo = 0) has
    /// already been sent (or confirmed) to the board warehouse.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to check.</param>
    /// <param name="SplitNo">The sub-order number to check, or 0 for the main order.</param>
    /// <returns>True if a non-error Grundner Pick Log entry already exists for this split.</returns>
    procedure IsSplitSent(WarehouseActivityHeader: Record "Warehouse Activity Header"; SplitNo: Integer): Boolean
    var
        PickLog: Record "MBG Pick Log";
    begin
        PickLog.SetRange("Pick No.", WarehouseActivityHeader."No.");
        PickLog.SetRange("Split No.", SplitNo);
        PickLog.SetFilter(Status, '<>%1', PickLog.Status::Error);
        exit(not PickLog.IsEmpty());
    end;

    /// <summary>
    /// Determines whether the given sub-order (or the main order, if SplitNo = 0) can no
    /// longer be manually adjusted (quantity, location, ...) because it has already been
    /// sent, processed, or completed by the board warehouse.
    /// </summary>
    /// <param name="PickNo">The warehouse pick number to check.</param>
    /// <param name="SplitNo">The sub-order number to check, or 0 for the main order.</param>
    /// <returns>True if the split has progressed beyond Created and is locked for editing.</returns>
    procedure IsSplitLocked(PickNo: Code[20]; SplitNo: Integer): Boolean
    var
        PickLog: Record "MBG Pick Log";
    begin
        PickLog.SetRange("Pick No.", PickNo);
        PickLog.SetRange("Split No.", SplitNo);
        PickLog.SetFilter(Status, '%1|%2|%3', PickLog.Status::Sent, PickLog.Status::Processed, PickLog.Status::Completed);
        exit(not PickLog.IsEmpty());
    end;

    /// <summary>
    /// Resets a Grundner Pick Log entry back to Created so that the Queue Processor offers
    /// it to the board warehouse again. Intended for testing purposes; it does not undo
    /// anything that has already happened on the physical board warehouse or been recorded
    /// in the response log.
    /// </summary>
    /// <param name="PickLog">The pick log entry to reset.</param>
    procedure ResendOrder(var PickLog: Record "MBG Pick Log")
    begin
        PickLog.Status := PickLog.Status::Created;
        PickLog."Error Message" := '';
        PickLog."Queue Priority" := GetNextQueuePriority();
        PickLog.Modify();
    end;

    /// <summary>
    /// Sets the related Grundner Pick Log entries to Completed once the warehouse pick has
    /// been registered in Business Central. Fires on every registration of the pick header
    /// (partial or full); only entries currently Sent or Processed are affected.
    /// </summary>
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Whse.-Activity-Register", 'OnAfterRegisterWhseActivity', '', false, false)]
    local procedure OnAfterRegisterWhseActivity(var WarehouseActivityHeader: Record "Warehouse Activity Header"; SuppressCommit: Boolean)
    begin
        if WarehouseActivityHeader.Type <> WarehouseActivityHeader.Type::Pick then
            exit;
        CompletePickLogEntries(WarehouseActivityHeader."No.");
        ResetBoardWarehouseQtyToHandle(WarehouseActivityHeader."No.");
    end;

    local procedure CompletePickLogEntries(PickNo: Code[20])
    var
        PickLog: Record "MBG Pick Log";
        RegisteredPickNo: Code[20];
    begin
        PickLog.SetRange("Pick No.", PickNo);
        PickLog.SetFilter(Status, '%1|%2', PickLog.Status::Sent, PickLog.Status::Processed);
        if not PickLog.FindSet(true) then
            exit;

        RegisteredPickNo := GetRegisteredPickNo(PickNo);
        repeat
            PickLog.Status := PickLog.Status::Completed;
            PickLog."Registered Pick No." := RegisteredPickNo;
            PickLog."Pick No." := '';
            PickLog.Modify();
        until PickLog.Next() = 0;
    end;

    /// <summary>
    /// Looks up the number the warehouse pick was registered under, i.e. the most recent
    /// "Registered Whse. Activity Hdr." created for this pick number (registered pick
    /// numbers come from their own No. Series, so the highest one is the most recent).
    /// </summary>
    /// <param name="PickNo">The warehouse pick number that was just registered.</param>
    /// <returns>The registered pick number, or blank if none was found.</returns>
    local procedure GetRegisteredPickNo(PickNo: Code[20]): Code[20]
    var
        RegisteredWhseActivityHdr: Record "Registered Whse. Activity Hdr.";
    begin
        RegisteredWhseActivityHdr.SetRange(Type, RegisteredWhseActivityHdr.Type::Pick);
        RegisteredWhseActivityHdr.SetRange("Whse. Activity No.", PickNo);
        if RegisteredWhseActivityHdr.FindLast() then
            exit(RegisteredWhseActivityHdr."No.");
        exit('');
    end;

    /// <summary>
    /// Resets Qty. to Handle/Qty. to Handle (Base) back to 0 on any remaining board warehouse
    /// lines (Take lines, and their matching Place lines) of the pick after registration, so
    /// quantities left open by a partial registration aren't mistaken for new deliveries the
    /// next time the Grundner response is processed (see codeunit "MBG Response").
    /// </summary>
    /// <param name="PickNo">The warehouse pick that was just registered.</param>
    local procedure ResetBoardWarehouseQtyToHandle(PickNo: Code[20])
    var
        WhseActLine: Record "Warehouse Activity Line";
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
    begin
        WhseActLine.SetRange("Activity Type", WhseActLine."Activity Type"::Pick);
        WhseActLine.SetRange("No.", PickNo);
        if not WhseActLine.FindSet(true) then
            exit;
        repeat
            if WhseActLine."Board Warehouse" or
               ((WhseActLine."Action Type" = WhseActLine."Action Type"::Place) and GrundnerSetupMgt.IsBoardWarehouseItem(WhseActLine."Item No."))
            then
                if (WhseActLine."Qty. to Handle" <> 0) or (WhseActLine."Qty. to Handle (Base)" <> 0) then begin
                    WhseActLine."Qty. to Handle" := 0;
                    WhseActLine."Qty. to Handle (Base)" := 0;
                    WhseActLine.Modify();
                end;
        until WhseActLine.Next() = 0;
    end;

    /// <summary>
    /// Returns the next free sub-order (split) number for the given pick order, i.e. one
    /// higher than the highest Split No. currently used on its lines.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to check.</param>
    /// <returns>The next free split number (at least 1).</returns>
    procedure GetNextSplitNo(WarehouseActivityHeader: Record "Warehouse Activity Header"): Integer
    var
        WhseActLine: Record "Warehouse Activity Line";
    begin
        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetCurrentKey("Split No.");
        WhseActLine.SetAscending("Split No.", true);
        if WhseActLine.FindLast() then
            exit(WhseActLine."Split No." + 1);
        exit(1);
    end;

    /// <summary>
    /// Automatically splits the main order into separate sub-orders per distinct Grundner
    /// board warehouse Location Code + Bin Code combination found on its (not yet split)
    /// Take lines, since the physical board warehouse can only be sent one combination at a
    /// time. The first combination encountered keeps Split No. 0 (the main order); every
    /// other combination is moved to its own new split. Lines that already belong to a
    /// split (Split No. not equal to 0) are left untouched, and nothing happens once
    /// the main order (Split No. 0) has already been queued or sent. Safe to call repeatedly.
    /// </summary>
    /// <param name="WarehouseActivityHeader">The pick order to split.</param>
    procedure AutoSplitByLocation(WarehouseActivityHeader: Record "Warehouse Activity Header")
    var
        WhseActLine: Record "Warehouse Activity Line";
        ComboSplitNo: Dictionary of [Text, Integer];
        ComboKey: Text;
        FirstComboKey: Text;
        SplitNo: Integer;
    begin
        if IsSplitSent(WarehouseActivityHeader, 0) then
            exit;

        WhseActLine.SetRange("Activity Type", WarehouseActivityHeader.Type);
        WhseActLine.SetRange("No.", WarehouseActivityHeader."No.");
        WhseActLine.SetRange("Action Type", WhseActLine."Action Type"::Take);
        WhseActLine.SetRange("Board Warehouse", true);
        WhseActLine.SetRange("Split No.", 0);
        if not WhseActLine.FindSet(true) then
            exit;

        repeat
            ComboKey := WhseActLine."Location Code" + '|' + WhseActLine."Bin Code";
            if FirstComboKey = '' then
                FirstComboKey := ComboKey;

            if ComboKey <> FirstComboKey then begin
                if not ComboSplitNo.Get(ComboKey, SplitNo) then begin
                    SplitNo := GetNextSplitNo(WarehouseActivityHeader);
                    ComboSplitNo.Add(ComboKey, SplitNo);
                end;
                WhseActLine."Split No." := SplitNo;
                WhseActLine.Modify();
            end;
        until WhseActLine.Next() = 0;
    end;

    local procedure GetCRLF(): Text[2]
    begin
        exit(TypeHelper.CRLFSeparator());
    end;

    var
        TypeHelper: Codeunit "Type Helper";
        QueuedMsg: Label 'Order %1 has been added to the Grundner send queue.', Comment = '%1 = job no.';
        FailedErr: Label 'Queueing failed: %1', Comment = '%1 = error message';
        NotSendableErr: Label 'This pick order cannot be queued. Check that there are board warehouse lines with a valid Grundner type number and that the order has not already been queued or sent.';
        TypeNoNotSetErr: Label 'The item %2 used as %1 in the Grundner Setup does not have a Grundner Type No. Set this on the Item Card (Grundner FastTab) first.', Comment = '%1 = field caption, %2 = item no.';
        CannotSplitStatusErr: Label 'This order can no longer be split because it has already been sent to the board warehouse.';
        CannotSplitLastLineErr: Label 'This order has only one pick line left and cannot be split further.';
        NoQtyToSplitErr: Label 'Enter a quantity in the Qty to Split field for at least one pick line before creating a split order.';
}
