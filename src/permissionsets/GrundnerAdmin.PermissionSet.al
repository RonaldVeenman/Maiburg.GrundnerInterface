permissionset 51101 "Grundner Admin"
{
    Assignable = true;
    Caption = 'Grundner Admin';

    IncludedPermissionSets = "Grundner User";

    Permissions =
        tabledata "Grundner Setup" = RIMD,
        tabledata "Grundner Output Place" = RIMD,
        page "Grundner Setup" = X;
}
