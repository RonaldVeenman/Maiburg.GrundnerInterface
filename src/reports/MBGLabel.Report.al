report 51100 "MBG Label"
{
    Caption = 'Plate Warehouse Label';
    UsageCategory = None;
    ApplicationArea = All;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/reports/GrundnerLabel.rdl';

    dataset
    {
        dataitem(LogLine; "MBG Pick Log Line")
        {
            column(Description; Description) { }
            column(ItemNo; "Item No.") { }
            column(SequenceNo; "Sequence No.") { }
            column(TypeNo; "Type No.") { }
            column(Quantity; Quantity) { }
            column(LineType; "Line Type") { }
            column(ElementID; "Element ID") { }
            column(JobNo; JobNo) { }
            column(ShipToName; ShipToName) { }
            column(ShipToAddress; ShipToAddress) { }
            column(ShipToPostCity; ShipToPostCity) { }
            column(ShipToCountry; ShipToCountry) { }
            column(SalesOrderNo; SalesOrderNo) { }
            column(CompanyAddress; CompanyAddress) { }
            column(CompanyPostCity; CompanyPostCity) { }

            trigger OnPreDataItem()
            var
                CompanyInformation: Record "Company Information";
            begin
                CompanyInformation.Get();
                CompanyAddress := CompanyInformation.Address;
                CompanyPostCity := DelChr(CompanyInformation."Post Code" + ' ' + CompanyInformation.City, '<>', ' ');
            end;

            trigger OnAfterGetRecord()
            var
                PickLog: Record "MBG Pick Log";
            begin
                if PickLog.Get("Log Entry No.") then begin
                    if JobNo = '' then
                        JobNo := PickLog."Job No.";
                    ShipToName := PickLog."Ship-to Name";
                    ShipToAddress := PickLog."Ship-to Address";
                    ShipToPostCity := DelChr(PickLog."Ship-to Post Code" + ' ' + PickLog."Ship-to City", '<>', ' ');
                    ShipToCountry := PickLog."Ship-to Country/Region Code";
                    SalesOrderNo := PickLog."Sales Order No.";
                end;
            end;
        }
    }

    requestpage
    {
        layout
        {
        }
    }

    var
        JobNo: Text[8];
        ShipToName: Text[100];
        ShipToAddress: Text[100];
        ShipToPostCity: Text[60];
        ShipToCountry: Code[10];
        SalesOrderNo: Code[20];
        CompanyAddress: Text[100];
        CompanyPostCity: Text[100];

    /// <summary>
    /// Sets the Grundner job number that is shown on the label.
    /// </summary>
    /// <param name="NewJobNo">The job number to show.</param>
    procedure SetJobNo(NewJobNo: Text[8])
    begin
        JobNo := NewJobNo;
    end;
}
