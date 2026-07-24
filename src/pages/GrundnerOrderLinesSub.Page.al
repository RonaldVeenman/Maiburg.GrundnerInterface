page 51105 "Grundner Order Lines Sub"
{
    Caption = 'Log Lines';
    PageType = ListPart;
    ApplicationArea = All;
    SourceTable = "Grundner Pick Log Line";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Sequence No."; Rec."Sequence No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the sequence of this line in the order.';
                }
                field("Line Type"; Rec."Line Type")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the type of line (cover board, pick line or cover carton).';
                }
                field("Item No."; Rec."Item No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the item number of this line.';
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the item description of this line.';
                }
                field("Type No."; Rec."Type No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Grundner type number of this line.';
                }
                field(Quantity; Rec.Quantity)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the number of boards for this line.';
                }
                field("Element ID"; Rec."Element ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Element ID of this line.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PrintLabel)
            {
                ApplicationArea = All;
                Caption = 'Print Label';
                Image = Print;
                ToolTip = 'Prints the Grundner label of this line to screen, so it can be reviewed and printed manually.';

                trigger OnAction()
                var
                    LogLine: Record "Grundner Pick Log Line";
                    GrundnerLabel: Report "Grundner Label";
                begin
                    LogLine.SetRange("Entry No.", Rec."Entry No.");
                    if LogLine.IsEmpty() then
                        Error(NoLabelLineErr);

                    GrundnerLabel.SetTableView(LogLine);
                    GrundnerLabel.RunModal();
                end;
            }
        }
    }

    var
        NoLabelLineErr: Label 'There is no line selected to print a label for.';
}
