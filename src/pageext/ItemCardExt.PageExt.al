pageextension 51101 "Grundner Item Card Ext" extends "Item Card"
{
    layout
    {
        addlast(Content)
        {
            group(Grundner)
            {
                Caption = 'Grundner';

                field("Grundner Type No."; Rec."Grundner Type No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Grundner type number (1-4095) of this item, used by the board warehouse.';
                }
            }
        }
    }
}
