page 51100 "MBG Output Place List"
{
    Caption = 'Plate Warehouse Output Places';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Lists;
    SourceTable = "MBG Output Place";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Code"; Rec."Code")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the unique code of the output place.';
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the description of the output place.';
                }
                field("Output Place No."; Rec."Output Place No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the number of the output place in the board warehouse.';
                }
            }
        }
    }
}
