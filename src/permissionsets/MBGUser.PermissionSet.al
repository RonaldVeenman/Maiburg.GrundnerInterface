permissionset 51100 "MBG User"
{
    Assignable = true;
    Caption = 'Plate Warehouse User';

    Permissions =
        tabledata "MBG Pick Log" = RIMD,
        tabledata "MBG Pick Log Line" = RIMD,
        tabledata "MBG Output Place" = R,
        tabledata "MBG Setup" = R,
        tabledata "MBG Stock" = RIMD,
        tabledata "MBG Response Log" = RIMD,
        table "MBG Pick Log" = X,
        table "MBG Pick Log Line" = X,
        table "MBG Output Place" = X,
        table "MBG Setup" = X,
        table "MBG Stock" = X,
        table "MBG Response Log" = X,
        page "MBG Job Queue" = X,
        page "MBG Order Detail" = X,
        page "MBG Order Lines Sub" = X,
        page "MBG Order Details" = X,
        page "MBG Output Place List" = X,
        page "MBG Stock List" = X,
        page "MBG Response List" = X,
        page "MBG Receipt Lookup" = X,
        report "MBG Label" = X,
        codeunit "MBG Shipment" = X,
        codeunit "MBG Azure Blob" = X,
        codeunit "MBG Label Generation" = X,
        codeunit "MBG Setup Mgt." = X,
        codeunit "MBG Stock Query" = X,
        codeunit "MBG Response" = X,
        codeunit "MBG Queue Processor" = X;
}
