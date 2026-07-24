permissionset 51100 "Grundner User"
{
    Assignable = true;
    Caption = 'Grundner User';

    Permissions =
        tabledata "Grundner Pick Log" = RIMD,
        tabledata "Grundner Pick Log Line" = RIMD,
        tabledata "Grundner Output Place" = R,
        tabledata "Grundner Setup" = R,
        tabledata "Grundner Stock" = RIMD,
        tabledata "Grundner Response Log" = RIMD,
        table "Grundner Pick Log" = X,
        table "Grundner Pick Log Line" = X,
        table "Grundner Output Place" = X,
        table "Grundner Setup" = X,
        table "Grundner Stock" = X,
        table "Grundner Response Log" = X,
        page "Grundner Sent Orders" = X,
        page "Grundner Order Detail" = X,
        page "Grundner Order Lines Sub" = X,
        page "Grundner Pick Line Sequence" = X,
        page "Grundner Output Place List" = X,
        page "Grundner Stock List" = X,
        page "Grundner Response List" = X,
        report "Grundner Label" = X,
        codeunit "Grundner Shipment" = X,
        codeunit "Grundner Azure Blob" = X,
        codeunit "Grundner Label Generation" = X,
        codeunit "Grundner Setup Mgt." = X,
        codeunit "Grundner Stock Query" = X,
        codeunit "Grundner Response" = X;
}
