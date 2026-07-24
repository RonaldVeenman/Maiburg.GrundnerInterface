page 51101 "Grundner Sent Orders"
{
    Caption = 'Grundner Sent Orders';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Lists;
    SourceTable = "Grundner Pick Log";
    Editable = false;
    CardPageId = "Grundner Order Detail";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Job No."; Rec."Job No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Grundner job number.';
                }
                field("Pick No."; Rec."Pick No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the related warehouse pick number.';
                }
                field("Sent Date"; Rec."Sent Date")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the date on which the order was sent.';
                }
                field("Sent Time"; Rec."Sent Time")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the time at which the order was sent.';
                }
                field("Sent By"; Rec."Sent By")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the user who sent the order.';
                }
                field("Output Place No."; Rec."Output Place No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the output place number of the order.';
                }
                field("No. of Lines"; Rec."No. of Lines")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the number of lines in the order.';
                }
                field(Status; Rec.Status)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the status of the sent order.';
                    StyleExpr = StatusStyle;
                }
            }
        }
        area(FactBoxes)
        {
            part(LogLines; "Grundner Order Lines Sub")
            {
                ApplicationArea = All;
                Caption = 'Log Lines';
                SubPageLink = "Log Entry No." = field("Entry No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowDetail)
            {
                ApplicationArea = All;
                Caption = 'Show detail';
                Image = View;
                ToolTip = 'Opens the detail card of the selected order.';
                RunObject = page "Grundner Order Detail";
                RunPageLink = "Entry No." = field("Entry No.");
            }
            action(AdjustSequence)
            {
                ApplicationArea = All;
                Caption = 'Adjust sequence';
                Image = SortAscending;
                ToolTip = 'Opens the screen to adjust the sequence of the pick lines.';
                Enabled = false;

                trigger OnAction()
                var
                    WhseActLine: Record "Warehouse Activity Line";
                    PickLineSequence: Page "Grundner Pick Line Sequence";
                begin
                    WhseActLine.SetRange("Activity Type", WhseActLine."Activity Type"::Pick);
                    WhseActLine.SetRange("No.", Rec."Pick No.");
                    PickLineSequence.SetTableView(WhseActLine);
                    PickLineSequence.Run();
                end;
            }
            action(Response)
            {
                ApplicationArea = All;
                Caption = 'Response';
                Image = ShowList;
                ToolTip = 'Opens the response received from the board warehouse for the selected order.';
                RunObject = page "Grundner Response List";
                RunPageLink = "Job No." = field("Job No.");
            }
            action(StockOverview)
            {
                ApplicationArea = All;
                Caption = 'Query stock';
                Image = Item;
                ToolTip = 'Opens the stock overview of the board warehouse.';
                RunObject = page "Grundner Stock List";
            }
        }
    }

    var
        StatusStyle: Text;

    trigger OnAfterGetRecord()
    begin
        case Rec.Status of
            Rec.Status::Confirmed:
                StatusStyle := 'Favorable';
            Rec.Status::Error:
                StatusStyle := 'Unfavorable';
            else
                StatusStyle := 'Standard';
        end;
    end;
}
