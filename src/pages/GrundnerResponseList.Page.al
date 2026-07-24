page 51108 "Grundner Response List"
{
    Caption = 'Grundner Response';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = History;
    SourceTable = "Grundner Response Log";
    Editable = false;
    SourceTableView = sorting("Entry No.") order(descending);

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Job No."; Rec."Job No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Grundner job number of the delivered order.';
                }
                field("Type No."; Rec."Type No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Grundner type number of the delivered board.';
                }
                field("Quantity Delivered"; Rec."Quantity Delivered")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the number of boards delivered.';
                }
                field("Output Place No."; Rec."Output Place No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the output place where the boards were delivered.';
                }
                field(Finished; Rec.Finished)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether this is the last board of the job.';
                }
                field("Delivery Date"; Rec."Delivery Date")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the delivery date reported by the machine.';
                }
                field("Delivery Time"; Rec."Delivery Time")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the delivery time reported by the machine.';
                }
                field(Status; Rec.Status)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the processing status of the response entry.';
                    StyleExpr = StatusStyle;
                }
                field("Variance Description"; Rec."Variance Description")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the explanation of a variance or error.';
                    StyleExpr = StatusStyle;
                }
                field("Processed On"; Rec."Processed On")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the moment the response was processed by Business Central.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(PollResponse)
            {
                ApplicationArea = All;
                Caption = 'Retrieve response';
                Image = GetLines;
                ToolTip = 'Retrieves and processes the response file from the board warehouse.';

                trigger OnAction()
                var
                    GrundnerResponse: Codeunit "Grundner Response";
                begin
                    GrundnerResponse.PollResponse();
                    CurrPage.Update(false);
                end;
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';

                actionref(PollResponse_Promoted; PollResponse) { }
            }
        }
    }

    var
        StatusStyle: Text;

    trigger OnAfterGetRecord()
    begin
        case Rec.Status of
            Rec.Status::Processed:
                StatusStyle := 'Favorable';
            Rec.Status::Variance:
                StatusStyle := 'Ambiguous';
            Rec.Status::Error:
                StatusStyle := 'Unfavorable';
            else
                StatusStyle := 'Standard';
        end;
    end;
}
