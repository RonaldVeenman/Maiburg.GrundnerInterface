codeunit 51101 "MBG Setup Mgt."
{
    /// <summary>
    /// Retrieves the Grundner Setup, without resolving it for a specific location.
    /// Used by flows that are not tied to a single board warehouse location (for
    /// example stock queries and the response poller). Raises an error if no
    /// setup has been configured.
    /// </summary>
    /// <param name="GrundnerSetup">The retrieved setup record.</param>
    procedure GetSetup(var GrundnerSetup: Record "MBG Setup")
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
    procedure GetSetup(var GrundnerSetup: Record "MBG Setup"; LocationCode: Code[10])
    begin
        GetSetup(GrundnerSetup, LocationCode, '');
    end;

    /// <summary>
    /// Retrieves the Grundner Setup for the given board warehouse storage location and bin.
    /// A setup matching both Location Code and Bin Code is preferred; if none is configured
    /// for that exact combination, the search falls back to the location only, and finally to
    /// the first configured setup, so installations with a single location/bin keep working
    /// unchanged. Raises an error if the setup has not yet been fully configured.
    /// </summary>
    /// <param name="GrundnerSetup">The retrieved setup record.</param>
    /// <param name="LocationCode">The board warehouse storage location to resolve the setup for.</param>
    /// <param name="BinCode">The board warehouse bin to resolve the setup for.</param>
    procedure GetSetup(var GrundnerSetup: Record "MBG Setup"; LocationCode: Code[10]; BinCode: Code[10])
    begin
        GrundnerSetup.Reset();
        GrundnerSetup.SetRange(Active, true);
        if LocationCode <> '' then begin
            GrundnerSetup.SetRange("Location Code", LocationCode);
            if BinCode <> '' then begin
                GrundnerSetup.SetRange("Bin Code", BinCode);
                if not GrundnerSetup.FindFirst() then
                    GrundnerSetup.SetRange("Bin Code");
            end;
            if not GrundnerSetup.FindFirst() then
                GrundnerSetup.SetRange("Location Code");
        end;
        if not GrundnerSetup.FindFirst() then
            Error(NotConfiguredErr);
        GrundnerSetup.TestField("Azure Storage Account");
        GrundnerSetup.TestField("Azure Container");
        GrundnerSetup.TestField("Azure SAS Token");
        GrundnerSetup.TestField("Cover Board Item No.");
        GrundnerSetup.TestField("Cover Carton Item No.");
        GrundnerSetup.TestField("No. Series");
    end;

    var
        NotConfiguredErr: Label 'The Grundner Setup has not yet been configured. Go to Grundner Setup to configure the connection.';

    /// <summary>
    /// Determines whether the Grundner Setup resolved for the given board warehouse
    /// storage location has the Test field enabled. Used to show/enable test-only
    /// actions. Does not raise an error if no setup is configured (returns false).
    /// </summary>
    /// <param name="LocationCode">The board warehouse storage location to resolve the setup for.</param>
    /// <returns>True if the resolved setup has Test enabled.</returns>
    procedure IsTestModeActive(LocationCode: Code[10]): Boolean
    var
        GrundnerSetup: Record "MBG Setup";
    begin
        GrundnerSetup.SetRange(Active, true);
        if LocationCode <> '' then begin
            GrundnerSetup.SetRange("Location Code", LocationCode);
            if not GrundnerSetup.FindFirst() then
                GrundnerSetup.SetRange("Location Code");
        end;
        if not GrundnerSetup.FindFirst() then
            exit(false);
        exit(GrundnerSetup."Test Mode");
    end;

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
        GrundnerSetup: Record "MBG Setup";
    begin
        if (LocationCode = '') or (BinCode = '') then
            exit(false);
        GrundnerSetup.SetRange("Location Code", LocationCode);
        GrundnerSetup.SetRange("Bin Code", BinCode);
        GrundnerSetup.SetRange(Active, true);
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
        GrundnerSetup: Record "MBG Setup";
        FilterList: TextBuilder;
        LastLocationCode: Code[10];
    begin
        GrundnerSetup.SetCurrentKey("Location Code");
        GrundnerSetup.SetRange(Active, true);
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
        GrundnerSetup: Record "MBG Setup";
    begin
        if LocationCode = '' then
            exit('');
        GrundnerSetup.SetRange("Location Code", LocationCode);
        GrundnerSetup.SetRange(Active, true);
        GrundnerSetup.SetFilter("Default Output Place Code", '<>%1', '');
        if GrundnerSetup.FindFirst() then
            exit(GrundnerSetup."Default Output Place Code");
        exit('');
    end;

    /// <summary>
    /// Determines whether the given item is handled by the Grundner board warehouse,
    /// i.e. whether it has a Grundner Type No. configured.
    /// </summary>
    /// <param name="ItemNo">The item to check.</param>
    /// <returns>True if the item has a Grundner Type No.</returns>
    procedure IsBoardWarehouseItem(ItemNo: Code[20]): Boolean
    var
        Item: Record Item;
    begin
        exit(Item.Get(ItemNo) and (Item."Grundner Type No." > 0));
    end;

    /// <summary>
    /// Defaults the Sequence No. to the Line No. when a new warehouse
    /// activity line is created. Subscribing to OnBeforeInsertEvent (instead of
    /// using an OnInsert trigger on the table extension) ensures this also runs
    /// when lines are created with Insert(false), e.g. by the standard pick
    /// creation process. Qty. to Handle is cleared for board warehouse Take lines
    /// (identified by Location Code/Bin Code) as well as their matching Place lines
    /// (identified by the item having a Grundner Type No., since the Place line's own
    /// bin is the destination, not the board warehouse), since they are only handled
    /// once the Grundner response confirms delivery (see codeunit "Grundner Response").
    /// </summary>
    [EventSubscriber(ObjectType::Table, Database::"Warehouse Activity Line", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsertWarehouseActivityLine(var Rec: Record "Warehouse Activity Line")
    begin
        if Rec."Sequence No." = 0 then
            Rec."Sequence No." := Rec."Line No.";
        Rec."Board Warehouse" := IsBoardWarehouseLocation(Rec."Location Code", Rec."Bin Code");
        if Rec."Board Warehouse" or
           ((Rec."Action Type" = Rec."Action Type"::Place) and IsBoardWarehouseItem(Rec."Item No."))
        then begin
            Rec."Qty. to Handle" := 0;
            Rec."Qty. to Handle (Base)" := 0;
        end;
    end;
}
