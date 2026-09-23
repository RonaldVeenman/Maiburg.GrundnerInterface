tableextension 51104 "MBG Item Journal Line Ext" extends "Item Journal Line"
{
    fields
    {
        field(51100; "Item Description 2"; Text[50])
        {
            Caption = 'Description 2';
            FieldClass = FlowField;
            CalcFormula = lookup(Item."Description 2" where("No." = field("Item No.")));
        }
    }
}
