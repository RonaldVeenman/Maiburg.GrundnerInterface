page 51102 "MBG Order Detail"
{
    Caption = 'Plate Warehouse Order Detail';
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "MBG Pick Log";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';

                // Suppresses the platform's automatic display of the primary key ("Entry No.") as a large header number.
                field("Entry No."; Rec."Entry No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the entry number.';
                    Visible = false;
                }
                field("Job No."; Rec."Job No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Grundner job number.';
                    Editable = false;
                }
                field("Pick No."; Rec."Pick No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the related warehouse pick number.';
                    Editable = false;
                    Visible = Rec."Registered Pick No." = '';
                }
                field("Registered Pick No."; Rec."Registered Pick No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the number the warehouse pick was registered under.';
                    Editable = false;
                    Visible = Rec."Registered Pick No." <> '';

                }
                field("Split No."; Rec."Split No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the sub-order number, or 0 if the order was not split.';
                    Editable = false;
                }
                field("Queue Priority"; Rec."Queue Priority")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the position of this order in the send queue. A lower number is sent earlier.';
                    Editable = false;
                }
                field("Location Code"; Rec."Location Code")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the board warehouse storage location the order is sent from.';
                    Editable = false;
                }
                field("Sent Date"; Rec."Sent Date")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the date on which the order was sent.';
                    Editable = false;
                }
                field("Sent Time"; Rec."Sent Time")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the time at which the order was sent.';
                    Editable = false;
                }
                field("Sent By"; Rec."Sent By")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the user who sent the order.';
                    Editable = false;
                }
                field("Output Place No."; Rec."Output Place No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the output place number of the order.';
                    Editable = false;
                }
                field("Type No."; Rec."Type No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Grundner type number of the order.';
                    Editable = false;
                }
                field("No. of Lines"; Rec."No. of Lines")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the number of lines in the order.';
                    Editable = false;
                }
                field(Status; Rec.Status)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the status of the sent order.';
                    Editable = false;
                }
                field("Error Message"; Rec."Error Message")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the error message if sending failed.';
                    Visible = Rec.Status = Rec.Status::Error;
                    Editable = false;
                }
            }
            part(LogLines; "MBG Order Lines Sub")
            {
                ApplicationArea = All;
                Caption = 'Log Lines';
                Editable = true;
                SubPageLink = "Log Entry No." = field("Entry No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(OpenWarehousePick)
            {
                ApplicationArea = All;
                Caption = 'Warehouse pick';
                Image = Document;
                ToolTip = 'Opens the (still open) warehouse pick that this order was sent from.';
                Enabled = Rec."Pick No." <> '';
                Visible = Rec."Pick No." <> '';

                trigger OnAction()
                var
                    WarehouseActivityHeader: Record "Warehouse Activity Header";
                begin
                    WarehouseActivityHeader.SetRange(Type, WarehouseActivityHeader.Type::Pick);
                    WarehouseActivityHeader.SetRange("No.", Rec."Pick No.");
                    Page.Run(Page::"Warehouse Pick", WarehouseActivityHeader);
                end;
            }
            action(OpenRegisteredWarehousePick)
            {
                ApplicationArea = All;
                Caption = 'Registered warehouse pick';
                Image = Document;
                ToolTip = 'Opens the registered warehouse pick that this order was registered under.';
                Enabled = Rec."Registered Pick No." <> '';
                Visible = Rec."Registered Pick No." <> '';

                trigger OnAction()
                var
                    RegisteredWhseActivityHeader: Record "Registered Whse. Activity Hdr.";
                begin
                    RegisteredWhseActivityHeader.SetRange(Type, RegisteredWhseActivityHeader.Type::Pick);
                    RegisteredWhseActivityHeader.SetRange("No.", Rec."Registered Pick No.");
                    Page.Run(Page::"Registered Whse. Picks", RegisteredWhseActivityHeader);
                end;
            }
            action(SendNow)
            {
                ApplicationArea = All;
                Caption = 'Send now';
                Image = SendTo;
                ToolTip = 'Sends this queued order to the Grundner board warehouse now.';
                Enabled = Rec.Status = Rec.Status::Created;

                trigger OnAction()
                var
                    GrundnerQueueProcessor: Codeunit "MBG Queue Processor";
                begin
                    if GrundnerQueueProcessor.IsOutboundBusy(Rec."Location Code") then
                        Error(StillProcessingErr);

                    if GrundnerQueueProcessor.SendQueuedOrder(Rec) then
                        Message(SentMsg, Rec."Job No.")
                    else
                        Error(SendFailedErr, Rec."Error Message");

                    CurrPage.Update(false);
                end;
            }
            action(Resend)
            {
                ApplicationArea = All;
                Caption = 'Resend (test)';
                Image = SendTo;
                ToolTip = 'Test action: resets the order to Created so it is offered to the board warehouse again.';
                Enabled = IsTestMode and (Rec.Status <> Rec.Status::Created);
                Visible = IsTestMode;

                trigger OnAction()
                var
                    GrundnerShipment: Codeunit "MBG Shipment";
                begin
                    if not Confirm(ResendQst, false) then
                        exit;
                    GrundnerShipment.ResendOrder(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';

                actionref(OpenWarehousePick_Promoted; OpenWarehousePick) { }
                actionref(OpenRegisteredWarehousePick_Promoted; OpenRegisteredWarehousePick) { }
                actionref(SendNow_Promoted; SendNow) { }
                actionref(Resend_Promoted; Resend) { }
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
    begin
        UpdatePageCaption();
        IsTestMode := GrundnerSetupMgt.IsTestModeActive(Rec."Location Code");
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        UpdatePageCaption();
    end;

    local procedure UpdatePageCaption()
    begin
        if Rec."Job No." <> '' then
            CurrPage.Caption := StrSubstNo(PageCaptionWithJobNoLbl, Rec."Job No.")
        else
            CurrPage.Caption := PageCaptionLbl;
    end;

    var
        PageCaptionLbl: Label 'Plate Warehouse Order Detail';
        PageCaptionWithJobNoLbl: Label 'Plate Warehouse Order Detail: %1', Comment = '%1 = Job No.';
        IsTestMode: Boolean;
        StillProcessingErr: Label 'The board warehouse has not yet picked up the previous order for this location. Try again later.';
        SentMsg: Label 'Order %1 sent to the board warehouse.', Comment = '%1 = job no.';
        SendFailedErr: Label 'Sending failed: %1', Comment = '%1 = error message';
        ResendQst: Label 'Do you want to reset this order to Created so it is offered to the board warehouse again? This is intended for testing purposes.';
}
