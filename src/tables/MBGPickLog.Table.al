table 51101 "MBG Pick Log"
{
    Caption = 'Plate Warehouse Pick Log';
    DataClassification = CustomerContent;
    LookupPageId = "MBG Job Queue";
    DrillDownPageId = "MBG Job Queue";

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
        field(24; "Split No."; Integer)
        {
            Caption = 'Split No.';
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
            OptionMembers = Created,Sent,Processed,Completed,Error;
            OptionCaption = 'Created,Sent,Processed,Completed,Error';
        }
        field(10; "Type No."; Integer)
        {
            Caption = 'Plate Warehouse Type No.';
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
        field(25; "Location Code"; Code[10])
        {
            Caption = 'Location Code';
            TableRelation = Location;
        }
        field(26; "Queue Priority"; Integer)
        {
            Caption = 'Queue Priority';
            DataClassification = CustomerContent;
        }
        field(27; "Sales Order No."; Code[20])
        {
            Caption = 'Sales Order No.';
        }
        field(28; "Ship-to Country/Region Code"; Code[10])
        {
            Caption = 'Ship-to Country/Region Code';
            TableRelation = "Country/Region";
        }
        field(29; "Registered Pick No."; Code[20])
        {
            Caption = 'Registered Pick No.';
            TableRelation = "Registered Whse. Activity Hdr."."No." where(Type = const(Pick));
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(JobNo; "Job No.") { }
        key(PickNoSplitNo; "Pick No.", "Split No.") { }
        key(QueuePriority; "Queue Priority") { }
    }

    fieldgroups
    {
        fieldgroup(DropDown; "Job No.", "Pick No.", "Sent Date", Status) { }
    }
}
