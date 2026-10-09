table 51102 "MBG Pick Log Line"
{
    Caption = 'Plate Warehouse Pick Log Line';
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
            TableRelation = "MBG Pick Log"."Entry No.";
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
            Caption = 'Plate Warehouse Type No.';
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
        field(10; "Qty to Split"; Integer)
        {
            Caption = 'Qty to Split';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                MBGPickLog: Record "MBG Pick Log";
            begin
                if "Qty to Split" = 0 then
                    exit;
                if "Line Type" <> "Line Type"::"Pick Line" then
                    Error(CannotSplitLineTypeErr);
                if Quantity = 1 then
                    Error(CannotSplitSingleQtyErr);
                if ("Qty to Split" < 0) or ("Qty to Split" > Quantity) then
                    Error(InvalidSplitQtyErr, Quantity);
                MBGPickLog.Get("Log Entry No.");
                if MBGPickLog.Status <> MBGPickLog.Status::Created then
                    Error(CannotSplitStatusErr);
            end;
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

    var
        CannotSplitLineTypeErr: Label 'Only pick lines can be split off into a new order.';
        InvalidSplitQtyErr: Label 'Enter a quantity between 1 and %1.', Comment = '%1 = maximum quantity available to split off';
        CannotSplitSingleQtyErr: Label 'This line has a quantity of 1 and cannot be split.';
        CannotSplitStatusErr: Label 'This order can no longer be split because it has already been sent to the board warehouse.';
}
