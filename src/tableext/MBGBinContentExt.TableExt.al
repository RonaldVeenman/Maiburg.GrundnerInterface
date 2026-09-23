tableextension 51105 "MBG Bin Content Ext" extends "Bin Content"
{
    fields
    {
        field(51100; "Grundner Lot No."; Code[50])
        {
            Caption = 'Lot No.';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(51101; "Grundner Expiration Date"; Date)
        {
            Caption = 'Expiration Date';
            DataClassification = CustomerContent;
            Editable = false;
        }
    }

    /// <summary>
    /// Fills the Grundner Lot No./Expiration Date fields from the most recently registered Warehouse Entry for this bin content's location, bin, item and variant.
    /// </summary>
    procedure SetGrundnerLotInfo()
    var
        WarehouseEntry: Record "Warehouse Entry";
    begin
        WarehouseEntry.SetCurrentKey("Entry No.");
        WarehouseEntry.Ascending(false);
        WarehouseEntry.SetRange("Location Code", "Location Code");
        WarehouseEntry.SetRange("Bin Code", "Bin Code");
        WarehouseEntry.SetRange("Item No.", "Item No.");
        WarehouseEntry.SetRange("Variant Code", "Variant Code");
        if WarehouseEntry.FindFirst() then begin
            "Grundner Lot No." := WarehouseEntry."Lot No.";
            "Grundner Expiration Date" := WarehouseEntry."Expiration Date";
        end else begin
            "Grundner Lot No." := '';
            "Grundner Expiration Date" := 0D;
        end;
    end;
}
