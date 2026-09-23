pageextension 51107 "MBG Bin Contents List Ext" extends "Bin Contents List"
{
    layout
    {
        addlast(Control1)
        {
            field("Grundner Lot No."; Rec."Grundner Lot No.")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the lot number of the item currently in the bin.';
            }
            field("Grundner Expiration Date"; Rec."Grundner Expiration Date")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the expiration date of the lot currently in the bin.';
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Rec.SetGrundnerLotInfo();
    end;
}
