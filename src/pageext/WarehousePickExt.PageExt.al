pageextension 51102 "Grundner Whse. Pick Ext" extends "Warehouse Pick"
{
    actions
    {
        addlast(Processing)
        {
            group(Grundner)
            {
                Caption = 'Grundner Board Warehouse';
                Image = Warehouse;

                action(SendToBoardWarehouse)
                {
                    ApplicationArea = All;
                    Caption = 'Send order to board warehouse';
                    Image = SendTo;
                    ToolTip = 'Sends the pick order to the Grundner board warehouse.';
                    Enabled = not Rec."Grundner Sent";

                    trigger OnAction()
                    var
                        GrundnerShipment: Codeunit "Grundner Shipment";
                    begin
                        GrundnerShipment.SendPickOrder(Rec);
                        CurrPage.Update(false);
                    end;
                }
                action(ResetSent)
                {
                    ApplicationArea = All;
                    Caption = 'Reset (sent)';
                    Image = ResetStatus;
                    ToolTip = 'Resets the sent status so the order can be sent again. Administrators only.';
                    Visible = Rec."Grundner Sent";

                    trigger OnAction()
                    begin
                        if not Confirm(ResetQst, false) then
                            exit;
                        Rec."Grundner Sent" := false;
                        Rec."Grundner Sent On" := 0DT;
                        Rec."Grundner Sent By" := '';
                        Rec.Modify();
                        CurrPage.Update(false);
                        Message(ResetMsg);
                    end;
                }
                action(AdjustSequence)
                {
                    ApplicationArea = All;
                    Caption = 'Adjust sequence';
                    Image = SortAscending;
                    ToolTip = 'Opens the screen to adjust the sequence of the pick lines to the board warehouse.';
                    Visible = not Rec."Grundner Sent";

                    trigger OnAction()
                    var
                        WhseActLine: Record "Warehouse Activity Line";
                        PickLineSequence: Page "Grundner Pick Line Sequence";
                    begin
                        WhseActLine.SetRange("Activity Type", Rec.Type);
                        WhseActLine.SetRange("No.", Rec."No.");
                        PickLineSequence.SetTableView(WhseActLine);
                        PickLineSequence.Run();
                    end;
                }
            }
        }
        addlast(Promoted)
        {
            group(Category_Grundner)
            {
                Caption = 'Grundner Board Warehouse';

                actionref(SendToBoardWarehouse_Promoted; SendToBoardWarehouse)
                {
                }
                actionref(ResetSent_Promoted; ResetSent)
                {
                }
                actionref(AdjustSequence_Promoted; AdjustSequence)
                {
                }
            }
        }
    }

    var
        ResetQst: Label 'Are you sure you want to reset the sent status? The order can then be sent again.';
        ResetMsg: Label 'The sent status has been reset. The order can be sent again.';
}
