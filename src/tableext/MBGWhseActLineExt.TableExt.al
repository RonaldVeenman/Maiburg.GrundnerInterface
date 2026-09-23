tableextension 51103 "MBG Whse. Act. Line Ext" extends "Warehouse Activity Line"
{
    fields
    {
        field(51100; "Sequence No."; Integer)
        {
            Caption = 'Sequence No.';
            DataClassification = CustomerContent;
            InitValue = 0;
        }
        field(51101; "Board Warehouse"; Boolean)
        {
            Caption = 'Board Warehouse';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(51102; "Split No."; Integer)
        {
            Caption = 'Split No.';
            DataClassification = CustomerContent;
            InitValue = 0;
        }
        modify("Location Code")
        {
            trigger OnAfterValidate()
            begin
                UpdateGrundnerBoardWarehouse();
            end;
        }
        modify("Bin Code")
        {
            trigger OnAfterValidate()
            begin
                UpdateGrundnerBoardWarehouse();
            end;
        }
    }

    keys
    {
        key(GrundnerSequenceNo; "Sequence No.") { }
        key(GrundnerSplitSequence; "Split No.", "Sequence No.") { }
    }

    /// <summary>
    /// Recalculates the Board Warehouse flag from the line's current Location Code and Bin Code.
    /// </summary>
    local procedure UpdateGrundnerBoardWarehouse()
    var
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
    begin
        "Board Warehouse" := GrundnerSetupMgt.IsBoardWarehouseLocation("Location Code", "Bin Code");
    end;
}
