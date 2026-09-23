pageextension 51101 "MBG Item Card Ext" extends "Item Card"
{
    layout
    {
        addlast(Content)
        {
            group(Grundner)
            {
                Caption = 'Plate Warehouse';

                field("Grundner Type No."; Rec."Grundner Type No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Grundner type number (1-4095) of this item, used by the board warehouse.';
                }
                field("Grundner Minimum Stock"; Rec."Grundner Minimum Stock")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the minimum stock level for this item in the board warehouse.';
                }
            }
        }
    }
}
