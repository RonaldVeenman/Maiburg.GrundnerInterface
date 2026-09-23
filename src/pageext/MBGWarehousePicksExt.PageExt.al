pageextension 51104 "MBG Warehouse Picks Ext" extends "Warehouse Picks"
{
    layout
    {
        addafter("No.")
        {
            field("Grundner Board Warehouse"; Rec."Grundner Board Warehouse")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies whether one or more lines on this pick go through the Grundner board warehouse.';
            }
        }
    }
}
