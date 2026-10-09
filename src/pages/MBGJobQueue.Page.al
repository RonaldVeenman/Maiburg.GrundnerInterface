page 51101 "MBG Job Queue"
{
    Caption = 'Plate Warehouse Job Queue';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Lists;
    SourceTable = "MBG Pick Log";
    SourceTableView = sorting("Queue Priority") order(ascending);
    Editable = false;
    CardPageId = "MBG Order Detail";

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
                field("Registered Pick No."; Rec."Registered Pick No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the number the warehouse pick was registered under.';
                }
                field("Split No."; Rec."Split No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the sub-order number, or 0 if the order was not split.';
                }
                field("Queue Priority"; Rec."Queue Priority")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the position of this order in the send queue. A lower number is sent earlier; use Move up/Move down to change it.';
                    Visible = false;
                }
                field("Location Code"; Rec."Location Code")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the board warehouse storage location the order is sent from.';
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
            part(LogLines; "MBG Order Lines Sub")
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
                RunObject = page "MBG Order Detail";
                RunPageLink = "Entry No." = field("Entry No.");
            }
            action(OpenWarehousePick)
            {
                ApplicationArea = All;
                Caption = 'Warehouse pick';
                Image = Document;
                ToolTip = 'Opens the warehouse pick that this order was sent from.';
                Enabled = Rec."Pick No." <> '';
                RunObject = page "Warehouse Pick";
                RunPageLink = "No." = field("Pick No.");
            }
            action(SendNow)
            {
                ApplicationArea = All;
                Caption = 'Send now';
                Image = SendTo;
                ToolTip = 'Sends the selected queued order to the Grundner board warehouse now.';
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
            action(MoveUp)
            {
                ApplicationArea = All;
                Caption = 'Move up';
                Image = MoveUp;
                ToolTip = 'Moves the selected order earlier in the send queue, e.g. to prioritize a rush order.';
                Enabled = Rec.Status = Rec.Status::Created;

                trigger OnAction()
                var
                    PrevPickLog: Record "MBG Pick Log";
                    TempPriority: Integer;
                begin
                    PrevPickLog.SetRange(Status, Rec.Status::Created);
                    PrevPickLog.SetFilter("Queue Priority", '<%1', Rec."Queue Priority");
                    PrevPickLog.SetCurrentKey("Queue Priority");
                    if not PrevPickLog.FindLast() then
                        exit;

                    TempPriority := Rec."Queue Priority";
                    Rec."Queue Priority" := PrevPickLog."Queue Priority";
                    Rec.Modify();
                    PrevPickLog."Queue Priority" := TempPriority;
                    PrevPickLog.Modify();

                    CurrPage.Update(false);
                end;
            }
            action(MoveDown)
            {
                ApplicationArea = All;
                Caption = 'Move down';
                Image = MoveDown;
                ToolTip = 'Moves the selected order later in the send queue.';
                Enabled = Rec.Status = Rec.Status::Created;

                trigger OnAction()
                var
                    NextPickLog: Record "MBG Pick Log";
                    TempPriority: Integer;
                begin
                    NextPickLog.SetRange(Status, Rec.Status::Created);
                    NextPickLog.SetFilter("Queue Priority", '>%1', Rec."Queue Priority");
                    NextPickLog.SetCurrentKey("Queue Priority");
                    if not NextPickLog.FindFirst() then
                        exit;

                    TempPriority := Rec."Queue Priority";
                    Rec."Queue Priority" := NextPickLog."Queue Priority";
                    Rec.Modify();
                    NextPickLog."Queue Priority" := TempPriority;
                    NextPickLog.Modify();

                    CurrPage.Update(false);
                end;
            }
            action(Resend)
            {
                ApplicationArea = All;
                Caption = 'Resend (test)';
                Image = SendTo;
                ToolTip = 'Test action: resets the order to Created so it is offered to the board warehouse again.';
                Enabled = IsTestMode;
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
                    PickLineSequence: Page "MBG Order Details";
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
                RunObject = page "MBG Response List";
                RunPageLink = "Job No." = field("Job No.");
            }
            action(StockOverview)
            {
                ApplicationArea = All;
                Caption = 'Query stock';
                Image = Item;
                ToolTip = 'Opens the stock overview of the board warehouse.';
                RunObject = page "MBG Stock List";
            }
            action(PollResponse)
            {
                ApplicationArea = All;
                Caption = 'Retrieve response';
                Image = GetLines;
                ToolTip = 'Retrieves and processes the response file from the board warehouse.';

                trigger OnAction()
                var
                    GrundnerResponse: Codeunit "MBG Response";
                begin
                    GrundnerResponse.PollResponse();
                    CurrPage.Update(false);
                end;
            }
            action(TestPrintLabel)
            {
                ApplicationArea = All;
                Caption = 'Print label (test)';
                Image = Print;
                ToolTip = 'Renders the label for this order on screen, for testing the label layout. For testing purposes only.';
                Enabled = IsTestMode;
                Visible = IsTestMode;

                trigger OnAction()
                var
                    PickLogLine: Record "MBG Pick Log Line";
                    GrundnerLabel: Report "MBG Label";
                begin
                    PickLogLine.SetRange("Log Entry No.", Rec."Entry No.");
                    PickLogLine.SetRange("Line Type", PickLogLine."Line Type"::"Pick Line");
                    if not PickLogLine.FindFirst() then
                        Error(NoLabelLinesErr);

                    GrundnerLabel.SetJobNo(Rec."Job No.");
                    GrundnerLabel.SetTableView(PickLogLine);
                    //GrundnerLabel.UseRequestPage(false);
                    GrundnerLabel.Run();
                end;
            }
            action(DeleteEntry)
            {
                ApplicationArea = All;
                Caption = 'Delete (Test)';
                Image = Delete;
                ToolTip = 'Deletes the selected queue entries and their log lines. For testing purposes only.';
                Enabled = IsTestMode;
                Visible = IsTestMode;

                trigger OnAction()
                var
                    SelectedPickLog: Record "MBG Pick Log";
                    PickLogLine: Record "MBG Pick Log Line";
                    WhseActHeader: Record "Warehouse Activity Header";
                begin
                    CurrPage.SetSelectionFilter(SelectedPickLog);
                    if not SelectedPickLog.FindSet() then
                        exit;

                    if not Confirm(DeleteEntryConfirmQst) then
                        exit;

                    repeat
                        PickLogLine.SetRange("Log Entry No.", SelectedPickLog."Entry No.");
                        PickLogLine.DeleteAll();

                        // Unlock the main order for re-queueing, since it is no longer sent.
                        if (SelectedPickLog."Split No." = 0) and WhseActHeader.Get(WhseActHeader.Type::Pick, SelectedPickLog."Pick No.") then begin
                            WhseActHeader."Grundner Sent" := false;
                            WhseActHeader."Grundner Sent On" := 0DT;
                            WhseActHeader."Grundner Sent By" := '';
                            WhseActHeader.Modify();
                        end;

                        SelectedPickLog.Delete();
                    until SelectedPickLog.Next() = 0;

                    CurrPage.Update(false);
                end;
            }
        }
    }

    var
        StatusStyle: Text;
        IsTestMode: Boolean;
        StillProcessingErr: Label 'The board warehouse has not yet picked up the previous order for this location. Try again later.';
        SentMsg: Label 'Order %1 sent to the board warehouse.', Comment = '%1 = job no.';
        SendFailedErr: Label 'Sending failed: %1', Comment = '%1 = error message';
        ResendQst: Label 'Do you want to reset this order to Created so it is offered to the board warehouse again? This is intended for testing purposes.';
        DeleteEntryConfirmQst: Label 'Are you sure you want to delete the selected queue entries and their log lines? This is intended for testing purposes only.';
        NoLabelLinesErr: Label 'This order has no pick lines to print a label for.';

    trigger OnOpenPage()
    begin
        //Rec.SetFilter(Status, '<>%1', Rec.Status::Processed);
    end;

    trigger OnAfterGetRecord()
    var
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
    begin
        IsTestMode := GrundnerSetupMgt.IsTestModeActive(Rec."Location Code");
        case Rec.Status of
            Rec.Status::Processed, Rec.Status::Completed:
                StatusStyle := 'Favorable';
            Rec.Status::Error:
                StatusStyle := 'Unfavorable';
            Rec.Status::Created:
                StatusStyle := 'Ambiguous';
            else
                StatusStyle := 'Standard';
        end;
    end;
}
