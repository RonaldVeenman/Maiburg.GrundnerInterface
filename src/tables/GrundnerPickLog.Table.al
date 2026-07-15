table 51101 "Grundner Pick Log"
{
    Caption = 'Grundner Pick Log';
    DataClassification = CustomerContent;
    LookupPageId = "Grundner Sent Orders";
    DrillDownPageId = "Grundner Sent Orders";

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
        }
        field(2; "Job No."; Text[8])
        {
            Caption = 'Job No.';
        }
        field(3; "Pick No."; Code[20])
        {
            Caption = 'Pick No.';
            TableRelation = "Warehouse Activity Header"."No." where("Type" = const(Pick));
        }
        field(4; "Sent Date"; Date)
        {
            Caption = 'Sent Date';
        }
        field(5; "Sent Time"; Time)
        {
            Caption = 'Sent Time';
        }
        field(6; "Sent By"; Code[50])
        {
            Caption = 'Sent By';
            TableRelation = User."User Name";
            ValidateTableRelation = false;
        }
        field(7; "Output Place No."; Integer)
        {
            Caption = 'Output Place No.';
        }
        field(8; "No. of Lines"; Integer)
        {
            Caption = 'No. of Lines';
        }
        field(9; Status; Option)
        {
            Caption = 'Status';
            OptionMembers = Sent,Confirmed,Error;
            OptionCaption = 'Sent,Confirmed,Error';
        }
        field(10; "Type No."; Integer)
        {
            Caption = 'Grundner Type No.';
        }
        field(11; "Error Message"; Text[250])
        {
            Caption = 'Error Message';
        }
        field(20; "Ship-to Name"; Text[100])
        {
            Caption = 'Ship-to Name';
        }
        field(21; "Ship-to Address"; Text[100])
        {
            Caption = 'Ship-to Address';
        }
        field(22; "Ship-to Post Code"; Code[20])
        {
            Caption = 'Ship-to Post Code';
        }
        field(23; "Ship-to City"; Text[30])
        {
            Caption = 'Ship-to City';
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(JobNo; "Job No.") { }
    }

    fieldgroups
    {
        fieldgroup(DropDown; "Job No.", "Pick No.", "Sent Date", Status) { }
    }
}
