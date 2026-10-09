codeunit 51106 "MBG Queue Processor"
{
    trigger OnRun()
    begin
        ProcessQueue();
    end;

    /// <summary>
    /// Sends every queued Grundner Pick Log entry, in Queue Priority order (lowest first,
    /// which can be adjusted per entry to bump rush orders ahead). For each entry, the
    /// Azure Blob outbound folder for its location is checked for a pending
    /// output_commissioning.csv file first - the physical board warehouse can only
    /// process one order at a time, so an entry is skipped (left Created) while a file is
    /// still present. Once an entry is sent, any later entries for the same location are
    /// automatically blocked in the same way until the board warehouse has picked it up.
    /// Intended to be called from a job queue.
    /// </summary>
    procedure ProcessQueue()
    var
        PickLog: Record "MBG Pick Log";
    begin
        PickLog.SetRange(Status, PickLog.Status::Created);
        PickLog.SetCurrentKey("Queue Priority");
        if PickLog.FindSet() then
            repeat
                SendQueuedOrder(PickLog);
            until PickLog.Next() = 0;
    end;

    /// <summary>
    /// Sends one queued pick log entry to the Grundner board warehouse: rebuilds the CSV
    /// from its stored log lines, uploads it, creates the BMP labels, and marks the entry
    /// Sent. When the entry's board warehouse setup has the Test flag set, also uploads a
    /// dummy Report_Commissioning.csv response file (see codeunit "MBG Response"), so the
    /// full round trip can be tested without the physical board warehouse. Does nothing if
    /// an output_commissioning.csv file is still present in the outbound folder for this
    /// entry's location - the physical board warehouse can only process one order at a
    /// time. On failure the entry is marked Error with the error message.
    /// </summary>
    /// <param name="PickLog">The queued pick log entry to send.</param>
    /// <returns>True if the order was sent, false if it is blocked, not queued, or failed.</returns>
    procedure SendQueuedOrder(var PickLog: Record "MBG Pick Log"): Boolean
    var
        GrundnerAzureBlob: Codeunit "MBG Azure Blob";
    begin
        if PickLog.Status <> PickLog.Status::Created then
            exit(false);
        if GrundnerAzureBlob.FileExists('output_commissioning.csv', 'outbound', PickLog."Location Code") then
            exit(false);

        ClearLastError();
        if DoSendQueuedOrder(PickLog) then
            exit(true);

        PickLog.Status := PickLog.Status::Error;
        PickLog."Error Message" := CopyStr(GetLastErrorText(), 1, 250);
        PickLog.Modify();
        exit(false);
    end;

    /// <summary>
    /// Returns true if an output_commissioning.csv file is still pending in the outbound
    /// folder for the given location, i.e. the board warehouse has not yet picked up the
    /// previous order. A failed check (for example a connection or SAS token error) is
    /// treated as busy, so a queued order is never sent while its status is unknown.
    /// </summary>
    /// <param name="LocationCode">The board warehouse storage location to check.</param>
    /// <returns>True if a file is still pending, or if the check itself failed.</returns>
    procedure IsOutboundBusy(LocationCode: Code[10]): Boolean
    var
        Busy: Boolean;
    begin
        if not TryIsOutboundBusy(LocationCode, Busy) then
            exit(true);
        exit(Busy);
    end;

    [TryFunction]
    local procedure TryIsOutboundBusy(LocationCode: Code[10]; var Busy: Boolean)
    var
        GrundnerAzureBlob: Codeunit "MBG Azure Blob";
    begin
        Busy := GrundnerAzureBlob.FileExists('output_commissioning.csv', 'outbound', LocationCode);
    end;

    [TryFunction]
    local procedure DoSendQueuedOrder(var PickLog: Record "MBG Pick Log")
    var
        LogLine: Record "MBG Pick Log Line";
        GrundnerShipment: Codeunit "MBG Shipment";
        GrundnerAzureBlob: Codeunit "MBG Azure Blob";
        GrundnerLabelGeneration: Codeunit "MBG Label Generation";
        GrundnerResponse: Codeunit "MBG Response";
        CsvText: Text;
    begin
        CsvText := GrundnerShipment.BuildCsvFromLog(PickLog);
        GrundnerAzureBlob.UploadFile('output_commissioning.csv', CsvText, 'outbound', PickLog."Location Code");

        LogLine.SetRange("Log Entry No.", PickLog."Entry No.");
        GrundnerLabelGeneration.CreateLabels(PickLog."Job No.", LogLine, PickLog."Location Code");

        PickLog."Sent Date" := Today();
        PickLog."Sent Time" := Time();
        PickLog."Sent By" := CopyStr(UserId(), 1, 50);
        PickLog.Status := PickLog.Status::Sent;
        PickLog.Modify();

        GrundnerResponse.CreateDummyResponseFile(PickLog);
    end;
}
