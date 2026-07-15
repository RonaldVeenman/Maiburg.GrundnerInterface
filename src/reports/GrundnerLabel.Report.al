report 51100 "Grundner Label"
{
    Caption = 'Grundner Label';
    UsageCategory = None;
    ApplicationArea = All;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/reports/GrundnerLabel.rdlc';

    dataset
    {
        dataitem(LogLine; "Grundner Pick Log Line")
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

            trigger OnAfterGetRecord()
            var
                PickLog: Record "Grundner Pick Log";
            begin
                if PickLog.Get("Log Entry No.") then begin
                    if JobNo = '' then
                        JobNo := PickLog."Job No.";
                    ShipToName := PickLog."Ship-to Name";
                    ShipToAddress := PickLog."Ship-to Address";
                    ShipToPostCity := DelChr(PickLog."Ship-to Post Code" + ' ' + PickLog."Ship-to City", '<>', ' ');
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

    /// <summary>
    /// Sets the Grundner job number that is shown on the label.
    /// </summary>
    /// <param name="NewJobNo">The job number to show.</param>
    procedure SetJobNo(NewJobNo: Text[8])
    begin
        JobNo := NewJobNo;
    end;
}
