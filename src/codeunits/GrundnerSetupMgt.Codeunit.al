codeunit 51101 "Grundner Setup Mgt."
{
    /// <summary>
    /// Retrieves the Grundner Setup, without resolving it for a specific location.
    /// Used by flows that are not tied to a single board warehouse location (for
    /// example stock queries and the response poller). Raises an error if no
    /// setup has been configured.
    /// </summary>
    /// <param name="GrundnerSetup">The retrieved setup record.</param>
    procedure GetSetup(var GrundnerSetup: Record "Grundner Setup")
    begin
        GetSetup(GrundnerSetup, '');
    end;

    /// <summary>
    /// Retrieves the Grundner Setup for the given board warehouse storage location.
    /// If no setup is configured for that specific location (or no location is
    /// given), the first configured setup is used instead, so single-location
    /// installations keep working unchanged. Raises an error if the setup has not
    /// yet been fully configured.
    /// </summary>
    /// <param name="GrundnerSetup">The retrieved setup record.</param>
    /// <param name="LocationCode">The board warehouse storage location to resolve the setup for.</param>
    procedure GetSetup(var GrundnerSetup: Record "Grundner Setup"; LocationCode: Code[10])
    begin
        GrundnerSetup.Reset();
        if LocationCode <> '' then begin
            GrundnerSetup.SetRange("Location Code", LocationCode);
            if not GrundnerSetup.FindFirst() then
                GrundnerSetup.Reset();
        end;
        if not GrundnerSetup.FindFirst() then
            Error(NotConfiguredErr);
        GrundnerSetup.TestField("Azure Storage Account");
        GrundnerSetup.TestField("Azure Container");
        GrundnerSetup.TestField("Azure SAS Token");
        GrundnerSetup.TestField("Cover Board Item No.");
        GrundnerSetup.TestField("Cover Carton Item No.");
    end;

    var
        NotConfiguredErr: Label 'The Grundner Setup has not yet been configured. Go to Grundner Setup to configure the connection.';

    /// <summary>
    /// Determines whether the given location and bin are configured as a
    /// Grundner board warehouse, i.e. whether a Grundner Setup record exists
    /// for that exact Location Code + Bin Code combination.
    /// </summary>
    /// <param name="LocationCode">The location to check.</param>
    /// <param name="BinCode">The bin to check.</param>
    /// <returns>True if the location/bin combination is a board warehouse.</returns>
    procedure IsBoardWarehouseLocation(LocationCode: Code[10]; BinCode: Code[10]): Boolean
    var
        GrundnerSetup: Record "Grundner Setup";
    begin
        if (LocationCode = '') or (BinCode = '') then
            exit(false);
        GrundnerSetup.SetRange("Location Code", LocationCode);
        GrundnerSetup.SetRange("Bin Code", BinCode);
        exit(not GrundnerSetup.IsEmpty());
    end;

    /// <summary>
    /// Returns an OR-filter of all distinct location codes configured as a
    /// Grundner board warehouse in the Grundner Setup table (for example
    /// 'LOC1|LOC2'), or an empty text if none are configured.
    /// </summary>
    /// <returns>The location code filter.</returns>
    procedure GetBoardWarehouseLocationFilter(): Text
    var
        GrundnerSetup: Record "Grundner Setup";
        FilterList: TextBuilder;
        LastLocationCode: Code[10];
    begin
        GrundnerSetup.SetCurrentKey("Location Code");
        GrundnerSetup.SetFilter("Location Code", '<>%1', '');
        if GrundnerSetup.FindSet() then
            repeat
                if GrundnerSetup."Location Code" <> LastLocationCode then begin
                    if FilterList.Length() > 0 then
                        FilterList.Append('|');
                    FilterList.Append(GrundnerSetup."Location Code");
                    LastLocationCode := GrundnerSetup."Location Code";
                end;
            until GrundnerSetup.Next() = 0;
        exit(FilterList.ToText());
    end;

    /// <summary>
    /// Returns the Default Output Place Code configured on the Grundner Setup
    /// for the given board warehouse storage location.
    /// </summary>
    /// <param name="LocationCode">The board warehouse storage location.</param>
    /// <returns>The output place code, or blank if none is configured.</returns>
    procedure GetOutputPlaceCode(LocationCode: Code[10]): Code[20]
    var
        GrundnerSetup: Record "Grundner Setup";
    begin
        if LocationCode = '' then
            exit('');
        GrundnerSetup.SetRange("Location Code", LocationCode);
        GrundnerSetup.SetFilter("Default Output Place Code", '<>%1', '');
        if GrundnerSetup.FindFirst() then
            exit(GrundnerSetup."Default Output Place Code");
        exit('');
    end;

    /// <summary>
    /// Defaults the Grundner Sequence No. to the Line No. when a new warehouse
    /// activity line is created. Subscribing to OnBeforeInsertEvent (instead of
    /// using an OnInsert trigger on the table extension) ensures this also runs
    /// when lines are created with Insert(false), e.g. by the standard pick
    /// creation process.
    /// </summary>
    [EventSubscriber(ObjectType::Table, Database::"Warehouse Activity Line", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsertWarehouseActivityLine(var Rec: Record "Warehouse Activity Line")
    begin
        if Rec."Grundner Sequence No." = 0 then
            Rec."Grundner Sequence No." := Rec."Line No.";
    end;
}
