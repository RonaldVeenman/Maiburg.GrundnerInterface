page 51107 "MBG Receipt Lookup"
{
    Caption = 'Find Warehouse Receipt';
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';

                field(VendorShipmentNoField; VendorShipmentNo)
                {
                    ApplicationArea = All;
                    Caption = 'Vendor Shipment No.';
                    ToolTip = 'Specifies the vendor shipment number. Press Enter to open the warehouse receipt that belongs to this number.';

                    trigger OnValidate()
                    begin
                        OpenWarehouseReceipt();
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WarehouseReceipts)
            {
                ApplicationArea = All;
                Caption = 'Warehouse Receipts';
                Image = List;
                RunObject = page "Warehouse Receipts";
                ToolTip = 'Opens the list of warehouse receipts.';
            }
        }
        area(Promoted)
        {
            actionref(WarehouseReceipts_Promoted; WarehouseReceipts) { }
        }
    }

    var
        VendorShipmentNo: Code[35];
        NoReceiptFoundMsg: Label 'No warehouse receipt could be found for vendor shipment no. %1.', Comment = '%1 = Vendor Shipment No.';

    local procedure OpenWarehouseReceipt()
    var
        WarehouseReceiptHeader: Record "Warehouse Receipt Header";
        ShipmentNo: Code[35];
    begin
        ShipmentNo := VendorShipmentNo;
        VendorShipmentNo := '';

        if ShipmentNo = '' then
            exit;

        WarehouseReceiptHeader.SetRange("Vendor Shipment No.", ShipmentNo);
        if WarehouseReceiptHeader.IsEmpty() then begin
            Message(NoReceiptFoundMsg, ShipmentNo);
            exit;
        end;

        // A unique match opens the receipt directly; several matches are shown in the list to choose from.
        if WarehouseReceiptHeader.Count() = 1 then begin
            WarehouseReceiptHeader.FindFirst();
            Page.Run(Page::"Warehouse Receipt", WarehouseReceiptHeader);
        end else
            Page.Run(Page::"Warehouse Receipts", WarehouseReceiptHeader);
    end;
}
