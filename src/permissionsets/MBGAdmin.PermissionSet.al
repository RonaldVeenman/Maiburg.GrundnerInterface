permissionset 51101 "MBG Admin"
{
    Assignable = true;
    Caption = 'Plate Warehouse Admin';

    IncludedPermissionSets = "MBG User";

    Permissions =
        tabledata "MBG Setup" = RIMD,
        tabledata "MBG Output Place" = RIMD,
        tabledata "MBG Pick Log" = D,
        tabledata "MBG Pick Log Line" = D,
        tabledata "MBG Response Log" = D,
        tabledata "MBG Stock" = D,
        page "MBG Setup List" = X,
        report "MBG Clear Test Data" = X;
}
