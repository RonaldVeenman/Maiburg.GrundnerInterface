page 51106 "Grundner Stock List"
{
    Caption = 'Grundner Stock';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Lists;
    SourceTable = "Grundner Stock";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Location Code"; Rec."Location Code")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the board warehouse storage location this stock was reported for.';
                }
                field("Bin Code"; Rec."Bin Code")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the bin this stock was reported for.';
                }
                field("Type No."; Rec."Type No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Grundner type number of the board.';
                }
                field("Material Name"; Rec."Material Name")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the material name as configured in the Grundner system.';
                }
                field("Length"; Rec."Length")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the board length in mm.';
                }
                field(Width; Rec.Width)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the board width in mm.';
                }
                field(Thickness; Rec.Thickness)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the board thickness in mm.';
                }
                field("Warehouse Stock"; Rec."Warehouse Stock")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the current physical stock in the board warehouse.';
                }
                field("Available Stock"; Rec."Available Stock")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the available stock (warehouse stock minus outstanding picks).';
                }
                field("Reserved Stock"; Rec."Reserved Stock")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the number of boards already ordered but not yet picked.';
                }
                field("BC Stock"; Rec."BC Stock")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the stock according to the Business Central administration.';
                }
                field(Variance; Rec.Variance)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the difference between the warehouse stock and the Business Central stock.';
                    StyleExpr = VarianceStyle;
                }
                field("Item No."; Rec."Item No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Business Central item linked to the Grundner type number.';
                }
                field("Last Query"; Rec."Last Query")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the moment of the most recent stock query.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(QueryStock)
            {
                ApplicationArea = All;
                Caption = 'Query stock';
                Image = SendTo;
                ToolTip = 'Sends a stock query request to the board warehouse.';

                trigger OnAction()
                var
                    GrundnerStockQuery: Codeunit "Grundner Stock Query";
                begin
                    GrundnerStockQuery.QueryStock();
                end;
            }
            action(RetrieveResponse)
            {
                ApplicationArea = All;
                Caption = 'Retrieve response';
                Image = GetLines;
                ToolTip = 'Retrieves and processes the stock response from the board warehouse.';

                trigger OnAction()
                var
                    GrundnerStockQuery: Codeunit "Grundner Stock Query";
                begin
                    GrundnerStockQuery.RetrieveResponse();
                    CurrPage.Update(false);
                end;
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';

                actionref(QueryStock_Promoted; QueryStock) { }
                actionref(RetrieveResponse_Promoted; RetrieveResponse) { }
            }
        }
    }

    var
        VarianceStyle: Text;

    trigger OnAfterGetRecord()
    begin
        if Rec.Variance <> 0 then
            VarianceStyle := 'Unfavorable'
        else
            VarianceStyle := 'Standard';
    end;
}
