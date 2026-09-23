tableextension 51102 "MBG Whse. Act. Hdr Ext" extends "Warehouse Activity Header"
{
    fields
    {
        field(51100; "Grundner Sent"; Boolean)
        {
            Caption = 'Sent to Board Warehouse';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(51101; "Grundner Sent On"; DateTime)
        {
            Caption = 'Sent On';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(51102; "Grundner Sent By"; Code[50])
        {
            Caption = 'Sent By';
            DataClassification = EndUserIdentifiableInformation;
            Editable = false;
            TableRelation = User."User Name";
            ValidateTableRelation = false;
        }
        field(51103; "Grundner Board Warehouse"; Boolean)
        {
            Caption = 'Plate Warehouse';
            Editable = false;
            FieldClass = FlowField;
            CalcFormula = exist("Warehouse Activity Line" where("Activity Type" = field(Type), "No." = field("No."), "Board Warehouse" = const(true)));
        }
    }
}
