table 51104 "Grundner Stock"
{
    Caption = 'Grundner Stock';
    DataClassification = CustomerContent;
    LookupPageId = "Grundner Stock List";
    DrillDownPageId = "Grundner Stock List";

    fields
    {
        field(1; "Type No."; Integer)
        {
            Caption = 'Grundner Type No.';
            DataClassification = CustomerContent;
        }
        field(2; "Material Name"; Text[50])
        {
            Caption = 'Material Name';
            DataClassification = CustomerContent;
        }
        field(3; "Length"; Integer)
        {
            Caption = 'Length';
            DataClassification = CustomerContent;
        }
        field(4; Width; Integer)
        {
            Caption = 'Width';
            DataClassification = CustomerContent;
        }
        field(5; Thickness; Integer)
        {
            Caption = 'Thickness';
            DataClassification = CustomerContent;
        }
        field(6; "Warehouse Stock"; Integer)
        {
            Caption = 'Warehouse Stock';
            DataClassification = CustomerContent;
        }
        field(7; "Available Stock"; Integer)
        {
            Caption = 'Available Stock';
            DataClassification = CustomerContent;
        }
        field(8; "Reserved Stock"; Integer)
        {
            Caption = 'Reserved Stock';
            DataClassification = CustomerContent;
        }
        field(9; "BC Stock"; Integer)
        {
            Caption = 'BC Stock';
            DataClassification = CustomerContent;
        }
        field(10; Variance; Integer)
        {
            Caption = 'Variance';
            DataClassification = CustomerContent;
        }
        field(11; "Item No."; Code[20])
        {
            Caption = 'Item No.';
            DataClassification = CustomerContent;
            TableRelation = Item."No.";
        }
        field(12; "Minimum Stock"; Integer)
        {
            Caption = 'Minimum Stock';
            DataClassification = CustomerContent;
        }
        field(13; "Last Query"; DateTime)
        {
            Caption = 'Last Query';
            DataClassification = CustomerContent;
        }
        field(14; "Location Code"; Code[10])
        {
            Caption = 'Storage Location';
            DataClassification = CustomerContent;
            TableRelation = Location.Code;
        }
        field(15; "Bin Code"; Code[10])
        {
            Caption = 'Bin';
            DataClassification = CustomerContent;
            TableRelation = Bin.Code where("Location Code" = field("Location Code"));
        }
    }

    keys
    {
        key(PK; "Location Code", "Bin Code", "Type No.")
        {
            Clustered = true;
        }
    }

    fieldgroups
    {
        fieldgroup(DropDown; "Type No.", "Material Name", "Warehouse Stock") { }
    }
}
