pageextension 51102 "MBG Whse. Pick Ext" extends "Warehouse Pick"
{
    layout
    {
        addafter("No.")
        {
            field("Grundner Board Warehouse"; Rec."Grundner Board Warehouse")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies whether one or more lines on this pick go through the Grundner board warehouse.';
            }
        }
    }

    actions
    {
        addlast(Processing)
        {
            group(Grundner)
            {
                Caption = 'Plate Warehouse';
                Image = Warehouse;

                action(SendToBoardWarehouse)
                {
                    ApplicationArea = All;
                    Caption = 'Queue order for board warehouse';
                    Image = SendTo;
                    ToolTip = 'Adds the pick order (and any sub-orders) to the Grundner send queue.';
                    Enabled = not Rec."Grundner Sent";

                    trigger OnAction()
                    var
                        GrundnerShipment: Codeunit "MBG Shipment";
                        JobNos: List of [Text];
                        JobNo: Text;
                        JobNoList: Text;
                    begin
                        JobNos := GrundnerShipment.QueueAllSplits(Rec);
                        if JobNos.Count() = 0 then
                            Error(NothingToQueueErr);

                        foreach JobNo in JobNos do
                            if JobNoList = '' then
                                JobNoList := JobNo
                            else
                                JobNoList += ', ' + JobNo;

                        CurrPage.Update(false);
                        Message(QueuedSummaryMsg, JobNos.Count(), JobNoList);
                    end;
                }
                action(AdjustSequence)
                {
                    ApplicationArea = All;
                    Caption = 'Order Details';
                    Image = SortAscending;
                    ToolTip = 'Opens the screen to adjust the sequence of the pick lines to the board warehouse.';

                    trigger OnAction()
                    var
                        WhseActLine: Record "Warehouse Activity Line";
                        PickLineSequence: Page "MBG Order Details";
                    begin
                        WhseActLine.SetRange("Activity Type", Rec.Type);
                        WhseActLine.SetRange("No.", Rec."No.");
                        PickLineSequence.SetTableView(WhseActLine);
                        PickLineSequence.Run();

                        // Grundner Order Details may auto-split the lines (OnOpenPage), so refresh
                        // this page's cached data to avoid a stale-record conflict on the subform.
                        CurrPage.Update(false);
                    end;
                }
            }
        }
        addlast(Promoted)
        {
            group(Category_Grundner)
            {
                Caption = 'Plate Warehouse';

                actionref(SendToBoardWarehouse_Promoted; SendToBoardWarehouse)
                {
                }
                actionref(AdjustSequence_Promoted; AdjustSequence)
                {
                }
            }
        }
    }

    var
        NothingToQueueErr: Label 'There is nothing to queue. Check that there are board warehouse lines with a valid Grundner type number and that the order has not already been queued or sent.';
        QueuedSummaryMsg: Label '%1 order(s) added to the Grundner send queue: %2.', Comment = '%1 = number of orders, %2 = comma-separated job numbers';
}
