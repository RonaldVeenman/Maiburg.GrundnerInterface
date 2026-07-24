report 51101 "Grundner Clear Test Data"
{
    Caption = 'Grundner Clear Test Data';
    ApplicationArea = All;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Integer; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));

            trigger OnPreDataItem()
            begin
                if not Confirm(ConfirmQst) then
                    CurrReport.Quit();

                ClearData();
                Message(CompletedMsg);
            end;
        }
    }

    /// <summary>
    /// Deletes all data from the Maiburg/Grundner custom tables, except the Grundner Setup
    /// and Grundner Output Place tables (which hold configuration and must be kept).
    /// </summary>
    local procedure ClearData()
    var
        GrundnerPickLogLine: Record "Grundner Pick Log Line";
        GrundnerPickLog: Record "Grundner Pick Log";
        GrundnerResponseLog: Record "Grundner Response Log";
        GrundnerStock: Record "Grundner Stock";
    begin
        GrundnerPickLogLine.DeleteAll();
        GrundnerPickLog.DeleteAll();
        GrundnerResponseLog.DeleteAll();
        GrundnerStock.DeleteAll();
    end;

    var
        ConfirmQst: Label 'This will delete all data from the Grundner Pick Log, Pick Log Line, Response Log and Stock tables. The Grundner Setup and Output Place tables are not affected. Do you want to continue?';
        CompletedMsg: Label 'All Grundner custom table data has been deleted.';
}
