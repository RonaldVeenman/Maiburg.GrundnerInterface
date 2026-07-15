codeunit 51101 "Grundner Setup Mgt."
{
    /// <summary>
    /// Retrieves the Grundner Setup. Raises an error if the setup has not yet
    /// been fully configured.
    /// </summary>
    /// <param name="GrundnerSetup">The retrieved setup record.</param>
    procedure GetSetup(var GrundnerSetup: Record "Grundner Setup")
    begin
        if not GrundnerSetup.Get() then
            Error(NotConfiguredErr);
        GrundnerSetup.TestField("Azure Storage Account");
        GrundnerSetup.TestField("Azure Container");
        GrundnerSetup.TestField("Azure SAS Token");
        GrundnerSetup.TestField("Cover Board Item No.");
        GrundnerSetup.TestField("Cover Carton Item No.");
    end;

    var
        NotConfiguredErr: Label 'The Grundner Setup has not yet been configured. Go to Grundner Setup to configure the connection.';
}
