permissionset 51101 "Grundner Admin"
{
    Assignable = true;
    Caption = 'Grundner Admin';

    IncludedPermissionSets = "Grundner User";

    Permissions =
        tabledata "Grundner Setup" = RIMD,
        tabledata "Grundner Output Place" = RIMD,
        tabledata "Grundner Pick Log" = D,
        tabledata "Grundner Pick Log Line" = D,
        tabledata "Grundner Response Log" = D,
        tabledata "Grundner Stock" = D,
        page "Grundner Setup List" = X,
        report "Grundner Clear Test Data" = X;
}
