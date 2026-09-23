pageextension 51106 "MBG Item Reclass. Ext" extends "Item Reclass. Journal"
{
    layout
    {
        addafter(Description)
        {
            field("Item Description 2"; Rec."Item Description 2")
            {
                ApplicationArea = All;
                Editable = false;
                ToolTip = 'Specifies the second description line of the item.';
            }
        }
        modify("Item No.")
        {
            trigger OnAfterValidate()
            begin
                Rec.CalcFields("Item Description 2");
            end;
        }
    }
}
