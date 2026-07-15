page 51102 "Grundner Order Detail"
{
    Caption = 'Grundner Order Detail';
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "Grundner Pick Log";
    Editable = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';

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
                field("Type No."; Rec."Type No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Grundner type number of the order.';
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
                }
                field("Error Message"; Rec."Error Message")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the error message if sending failed.';
                    Visible = Rec.Status = Rec.Status::Error;
                }
            }
            part(LogLines; "Grundner Order Lines Sub")
            {
                ApplicationArea = All;
                Caption = 'Log Lines';
                SubPageLink = "Log Entry No." = field("Entry No.");
            }
        }
    }
}
