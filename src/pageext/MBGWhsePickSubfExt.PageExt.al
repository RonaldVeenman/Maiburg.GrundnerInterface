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
    begin
        GrundnerLineLocked := GrundnerShipment.IsSplitLocked(Rec."No.", Rec."Split No.");
    end;

    var
        GrundnerLineLocked: Boolean;
}
