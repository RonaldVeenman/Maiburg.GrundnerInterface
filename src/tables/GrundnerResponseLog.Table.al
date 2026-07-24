table 51105 "Grundner Response Log"
{
    Caption = 'Grundner Response Log';
    DataClassification = CustomerContent;
    LookupPageId = "Grundner Response List";
    DrillDownPageId = "Grundner Response List";

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
            DataClassification = CustomerContent;
        }
        field(2; "Job No."; Text[8])
        {
            Caption = 'Job No.';
            DataClassification = CustomerContent;
        }
        field(3; "Type No."; Integer)
        {
            Caption = 'Grundner Type No.';
            DataClassification = CustomerContent;
        }
        field(4; "Quantity Delivered"; Integer)
        {
            Caption = 'Quantity Delivered';
            DataClassification = CustomerContent;
        }
        field(5; "Output Place No."; Integer)
        {
            Caption = 'Output Place No.';
            DataClassification = CustomerContent;
        }
        field(6; Finished; Boolean)
        {
            Caption = 'Finished';
            DataClassification = CustomerContent;
        }
        field(7; "Delivery Date"; Date)
        {
            Caption = 'Delivery Date';
            DataClassification = CustomerContent;
        }
        field(8; "Delivery Time"; Time)
        {
            Caption = 'Delivery Time';
            DataClassification = CustomerContent;
        }
        field(9; "Processed On"; DateTime)
        {
            Caption = 'Processed On';
            DataClassification = CustomerContent;
        }
        field(10; Status; Option)
        {
            Caption = 'Status';
            DataClassification = CustomerContent;
            OptionMembers = Processed,Variance,Error;
            OptionCaption = 'Processed,Variance,Error';
        }
        field(11; "Variance Description"; Text[250])
        {
            Caption = 'Variance Description';
            DataClassification = CustomerContent;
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
        fieldgroup(DropDown; "Job No.", "Type No.", "Quantity Delivered", Status) { }
    }
}
