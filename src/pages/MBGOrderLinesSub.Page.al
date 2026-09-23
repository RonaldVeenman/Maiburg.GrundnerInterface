page 51105 "MBG Order Lines Sub"
{
    Caption = 'Log Lines';
    PageType = ListPart;
    ApplicationArea = All;
    SourceTable = "MBG Pick Log Line";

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
                    Editable = false;
                }
                field("Line Type"; Rec."Line Type")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the type of line (cover board, pick line or cover carton).';
                    Editable = false;
                }
                field("Item No."; Rec."Item No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the item number of this line.';
                    Editable = false;
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the item description of this line.';
                    Editable = false;
                }
                field("Type No."; Rec."Type No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Grundner type number of this line.';
                    Editable = false;
                }
                field(Quantity; Rec.Quantity)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the number of boards for this line.';
                    Editable = false;
                }
                field("Element ID"; Rec."Element ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Element ID of this line.';
                    Editable = false;
                }
                field("Qty to Split"; Rec."Qty to Split")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies how many boards of this pick line to move to a new order when you click Create split order.';
                    Editable = Rec."Line Type" = Rec."Line Type"::"Pick Line";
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
                    LogLine: Record "MBG Pick Log Line";
                    GrundnerLabel: Report "MBG Label";
                begin
                    LogLine.SetRange("Entry No.", Rec."Entry No.");
                    if LogLine.IsEmpty() then
                        Error(NoLabelLineErr);

                    GrundnerLabel.SetTableView(LogLine);
                    GrundnerLabel.RunModal();
                end;
            }
            action(CreateSplitOrder)
            {
                ApplicationArea = All;
                Caption = 'Create split order';
                Image = Split;
                ToolTip = 'Creates a single new order for all pick lines above that have a Qty to Split entered.';

                trigger OnAction()
                var
                    GrundnerShipment: Codeunit "MBG Shipment";
                    NewJobNo: Text[8];
                begin
                    NewJobNo := GrundnerShipment.SplitLogLinesToNewOrder(Rec."Log Entry No.");
                    CurrPage.Update(false);
                    Message(SplitDoneMsg, NewJobNo);
                end;
            }
        }
    }

    var
        NoLabelLineErr: Label 'There is no line selected to print a label for.';
        SplitDoneMsg: Label 'A new order %1 has been created for the split-off lines.', Comment = '%1 = job no.';
}
