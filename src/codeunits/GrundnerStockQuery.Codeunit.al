codeunit 51104 "Grundner Stock Query"
{
    /// <summary>
    /// Sends a stock query request to the board warehouse by uploading an empty request
    /// file (stock_request.csv) to Azure Blob Storage (Grundner Gateway section 1.14,
    /// command ?m). The Grundner system responds by writing stock_request.csv to the
    /// inbound folder, which is processed by RetrieveResponse.
    /// </summary>
    procedure QueryStock()
    var
        GrundnerSetup: Record "Grundner Setup";
        GrundnerSetupMgt: Codeunit "Grundner Setup Mgt.";
        GrundnerAzureBlob: Codeunit "Grundner Azure Blob";
    begin
        GrundnerSetupMgt.GetSetup(GrundnerSetup);

        GrundnerAzureBlob.UploadFile(RequestFileNameTok, '0', 'outbound', '');

        GrundnerSetup."Stock Query Active" := true;
        GrundnerSetup.Modify();
        Commit();

        Message(RequestSentMsg);
    end;

    /// <summary>
    /// Checks the inbound folder for the stock response file (stock_request.csv, command
    /// !c) for every configured Grundner Setup record (each may point to a different Azure Storage
    /// account/container). When present, the file is downloaded, processed into the
    /// Grundner Stock table (tagged with that setup's Location Code and Bin Code) and
    /// removed from the inbound folder. Can be run manually or from a job queue.
    /// </summary>
    procedure RetrieveResponse()
    var
        GrundnerSetup: Record "Grundner Setup";
        GrundnerStock: Record "Grundner Stock";
        GrundnerAzureBlob: Codeunit "Grundner Azure Blob";
        Content: Text;
        TypeCount: Integer;
        VarianceCount: Integer;
        AnyResponseFound: Boolean;
    begin
        GrundnerStock.DeleteAll();

        if GrundnerSetup.FindSet() then
            repeat
                if GrundnerAzureBlob.TryDownloadFile(ResponseFileNameTok, 'inbound', Content, GrundnerSetup."Location Code") then begin
                    AnyResponseFound := true;
                    ProcessResponseFile(Content, GrundnerSetup."Location Code", GrundnerSetup."Bin Code", TypeCount, VarianceCount);
                    GrundnerAzureBlob.DeleteFile(ResponseFileNameTok, 'inbound', GrundnerSetup."Location Code");
                    GrundnerSetup."Stock Query Active" := false;
                    GrundnerSetup.Modify();
                end;
            until GrundnerSetup.Next() = 0;

        if GuiAllowed() then
            if AnyResponseFound then
                Message(ProcessedMsg, TypeCount, VarianceCount)
            else
                Message(NoResponseMsg);
    end;

    trigger OnRun()
    begin
        RetrieveResponse();
    end;

    /// <summary>
    /// Processes the content of stock_request.csv for one Grundner Setup, writing one Grundner Stock
    /// record per board type (tagged with the given Location Code and Bin Code) and
    /// calculating the variance against the Business Central inventory in that bin.
    /// </summary>
    /// <param name="Content">The raw content of the response file.</param>
    /// <param name="LocationCode">The board warehouse storage location this response belongs to.</param>
    /// <param name="BinCode">The bin this response belongs to.</param>
    /// <param name="TypeCount">Accumulates the number of board types processed.</param>
    /// <param name="VarianceCount">Accumulates the number of board types with a variance.</param>
    local procedure ProcessResponseFile(Content: Text; LocationCode: Code[10]; BinCode: Code[10]; var TypeCount: Integer; var VarianceCount: Integer)
    var
        GrundnerStock: Record "Grundner Stock";
        Lines: List of [Text];
        FieldValues: List of [Text];
        Line: Text;
        TypeNo: Integer;
    begin
        Lines := SplitLines(Content);
        foreach Line in Lines do
            if Line.Trim() <> '' then begin
                FieldValues := Line.Split(';');
                if FieldValues.Count() >= 8 then
                    if Evaluate(TypeNo, GetField(FieldValues, 1)) and (TypeNo > 0) then begin
                        GrundnerStock.Init();
                        GrundnerStock."Location Code" := LocationCode;
                        GrundnerStock."Bin Code" := BinCode;
                        GrundnerStock."Type No." := TypeNo;
                        GrundnerStock."Material Name" := CopyStr(GetField(FieldValues, 2), 1, MaxStrLen(GrundnerStock."Material Name"));
                        GrundnerStock."Length" := TextToInt(GetField(FieldValues, 3));
                        GrundnerStock.Width := TextToInt(GetField(FieldValues, 4));
                        GrundnerStock.Thickness := TextToInt(GetField(FieldValues, 5));
                        GrundnerStock."Warehouse Stock" := TextToInt(GetField(FieldValues, 7));
                        GrundnerStock."Available Stock" := TextToInt(GetField(FieldValues, 8));
                        if FieldValues.Count() >= 15 then
                            GrundnerStock."Reserved Stock" := TextToInt(GetField(FieldValues, 15));
                        FillBCStock(GrundnerStock);
                        GrundnerStock.Variance := GrundnerStock."Warehouse Stock" - GrundnerStock."BC Stock";
                        GrundnerStock."Last Query" := CurrentDateTime();
                        if GrundnerStock.Insert() then;
                        TypeCount += 1;
                        if GrundnerStock.Variance <> 0 then
                            VarianceCount += 1;
                    end;
            end;
    end;

    /// <summary>
    /// Retrieves the Business Central inventory for the item linked to the Grundner type
    /// number and fills the BC-related fields on the stock record. The inventory is the
    /// quantity in the specific Location Code + Bin Code the stock record was reported for,
    /// summed from the Warehouse Entry table.
    /// </summary>
    /// <param name="GrundnerStock">The stock record to fill.</param>
    local procedure FillBCStock(var GrundnerStock: Record "Grundner Stock")
    var
        Item: Record Item;
        WarehouseEntry: Record "Warehouse Entry";
    begin
        Item.SetRange("Grundner Type No.", GrundnerStock."Type No.");
        if not Item.FindFirst() then
            exit;

        GrundnerStock."Item No." := Item."No.";
        GrundnerStock."Minimum Stock" := Round(Item."Reorder Point", 1, '=');

        WarehouseEntry.SetRange("Item No.", Item."No.");
        WarehouseEntry.SetRange("Location Code", GrundnerStock."Location Code");
        WarehouseEntry.SetRange("Bin Code", GrundnerStock."Bin Code");
        WarehouseEntry.CalcSums("Qty. (Base)");

        GrundnerStock."BC Stock" := Round(WarehouseEntry."Qty. (Base)", 1, '=');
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

    var
        RequestFileNameTok: Label 'stock_request.csv', Locked = true;
        ResponseFileNameTok: Label 'stock_request.csv', Locked = true;
        RequestSentMsg: Label 'Stock query request sent. Retrieve the response once the machine has answered.';
        NoResponseMsg: Label 'No stock response is available yet. Try again later.';
        ProcessedMsg: Label 'Stock query completed. %1 board types processed. %2 variances found.', Comment = '%1 = number of board types, %2 = number of variances';
}
