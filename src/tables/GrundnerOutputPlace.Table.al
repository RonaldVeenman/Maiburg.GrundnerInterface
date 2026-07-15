table 51100 "Grundner Output Place"
{
    Caption = 'Grundner Output Place';
    DataClassification = CustomerContent;
    LookupPageId = "Grundner Output Place List";
    DrillDownPageId = "Grundner Output Place List";

    fields
    {
        field(1; "Code"; Code[20])
        {
            Caption = 'Code';
            NotBlank = true;
        }
        field(2; Description; Text[100])
        {
            Caption = 'Description';
        }
        field(3; "Output Place No."; Integer)
        {
            Caption = 'Output Place No.';
            MinValue = 0;
            MaxValue = 255;
        }
    }

    keys
    {
        key(PK; "Code")
        {
            Clustered = true;
        }
    }

    fieldgroups
    {
        fieldgroup(DropDown; "Code", Description, "Output Place No.") { }
    }
}
