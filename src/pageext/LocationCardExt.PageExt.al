pageextension 51100 "Grundner Location Card Ext" extends "Location Card"
{
    layout
    {
        addlast(Content)
        {
            group(GrundnerBoardWarehouse)
            {
                Caption = 'Grundner Board Warehouse';

                field("Grundner Board Warehouse"; Rec."Grundner Board Warehouse")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether this location is a Grundner board warehouse.';
                }
                field("Grundner Output Place No."; Rec."Grundner Output Place No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the default output place number for this board warehouse.';

                    trigger OnAssistEdit()
                    var
                        GrundnerOutputPlace: Record "Grundner Output Place";
                        OutputPlaces: Page "Grundner Output Place List";
                    begin
                        OutputPlaces.LookupMode(true);
                        OutputPlaces.SetTableView(GrundnerOutputPlace);
                        if OutputPlaces.RunModal() = Action::LookupOK then begin
                            OutputPlaces.GetRecord(GrundnerOutputPlace);
                            Rec.Validate("Grundner Output Place No.", GrundnerOutputPlace."Output Place No.");
                        end;
                    end;
                }
            }
        }
    }
}
