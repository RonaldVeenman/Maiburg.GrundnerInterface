tableextension 51102 "Grundner Whse. Act. Hdr Ext" extends "Warehouse Activity Header"
{
    fields
    {
        field(50100; "Grundner Sent"; Boolean)
        {
            Caption = 'Sent to Board Warehouse';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(50101; "Grundner Sent On"; DateTime)
        {
            Caption = 'Sent On';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(50102; "Grundner Sent By"; Code[50])
        {
            Caption = 'Sent By';
            DataClassification = EndUserIdentifiableInformation;
            Editable = false;
            TableRelation = User."User Name";
            ValidateTableRelation = false;
        }
    }
}
