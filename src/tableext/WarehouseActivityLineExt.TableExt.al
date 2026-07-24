tableextension 51103 "Grundner Whse. Act. Line Ext" extends "Warehouse Activity Line"
{
    fields
    {
        field(51100; "Grundner Sequence No."; Integer)
        {
            Caption = 'Grundner Sequence No.';
            DataClassification = CustomerContent;
            InitValue = 0;
        }
    }

    keys
    {
        key(GrundnerSequenceNo; "Grundner Sequence No.") { }
    }
}
