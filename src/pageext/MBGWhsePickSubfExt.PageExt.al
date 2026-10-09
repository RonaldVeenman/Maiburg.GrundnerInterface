pageextension 51103 "MBG Whse. Pick Subf. Ext" extends "Whse. Pick Subform"
{
    layout
    {
        addafter("Item No.")
        {
            field("Board Warehouse"; Rec."Board Warehouse")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies whether this line goes through the Grundner board warehouse.';
            }
        }
        modify("Location Code")
        {
            Editable = not GrundnerLineLocked;
        }
        modify("Bin Code")
        {
            Editable = not GrundnerLineLocked;
        }
        modify(Quantity)
        {
            Editable = not GrundnerLineLocked;
        }
        modify("Qty. to Handle")
        {
            Editable = not GrundnerLineLocked;
        }
    }

    trigger OnAfterGetRecord()
    var
        GrundnerShipment: Codeunit "MBG Shipment";
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
        IsBoardWarehouseLine: Boolean;
    begin
        // Place lines' own bin is the destination, not the board warehouse, so they are
        // identified by Action Type = Place + a board warehouse item instead of the Board Warehouse flag.
        IsBoardWarehouseLine := Rec."Board Warehouse" or
            ((Rec."Action Type" = Rec."Action Type"::Place) and GrundnerSetupMgt.IsBoardWarehouseItem(Rec."Item No."));

        // Lines outside the board warehouse never have a Pick Log entry, so they may never be locked.
        GrundnerLineLocked := IsBoardWarehouseLine and GrundnerShipment.IsSplitLocked(Rec."No.", Rec."Split No.");
    end;

    var
        GrundnerLineLocked: Boolean;
}
