table 51102 "Grundner Pick Log Line"
{
    Caption = 'Grundner Pick Log Line';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
        }
        field(2; "Log Entry No."; Integer)
        {
            Caption = 'Log Entry No.';
            TableRelation = "Grundner Pick Log"."Entry No.";
        }
        field(3; "Sequence No."; Integer)
        {
            Caption = 'Sequence No.';
        }
        field(4; "Item No."; Code[20])
        {
            Caption = 'Item No.';
            TableRelation = Item."No.";
        }
        field(5; Description; Text[100])
        {
            Caption = 'Description';
        }
        field(6; "Type No."; Integer)
        {
            Caption = 'Grundner Type No.';
        }
        field(7; Quantity; Integer)
        {
            Caption = 'Quantity';
        }
        field(8; "Element ID"; Text[14])
        {
            Caption = 'Element ID';
        }
        field(9; "Line Type"; Option)
        {
            Caption = 'Line Type';
            OptionMembers = "Cover Board","Pick Line","Cover Carton";
            OptionCaption = 'Cover Board,Pick Line,Cover Carton';
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(LogLine; "Log Entry No.", "Sequence No.") { }
    }

    fieldgroups
    {
        fieldgroup(DropDown; "Sequence No.", "Item No.", Description, Quantity) { }
    }
}
