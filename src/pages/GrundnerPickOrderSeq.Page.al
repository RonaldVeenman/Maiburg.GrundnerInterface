page 51104 "Grundner Pick Line Sequence"
{
    Caption = 'Grundner Pick Line Sequence';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "Warehouse Activity Line";
    SourceTableView = sorting("Grundner Sequence No.");
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Notification)
            {
                ShowCaption = false;
                Visible = IsSent;

                label(SentWarning)
                {
                    ApplicationArea = All;
                    Caption = 'The sequence can no longer be changed because the order has already been sent to the board warehouse.';
                    Style = Unfavorable;
                }
            }
            repeater(Lines)
            {
                Editable = not IsSent;

                field("Grundner Sequence No."; Rec."Grundner Sequence No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the sequence of this pick line in the order. A lower number is processed earlier.';
                    Editable = not IsSent;
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the item description of the pick line.';
                    Editable = false;
                }
                field(GrundnerTypeNo; GrundnerTypeNo)
                {
                    ApplicationArea = All;
                    Caption = 'Grundner Type No.';
                    ToolTip = 'Specifies the Grundner type number of the item.';
                    Editable = false;
                }
                field(Quantity; Rec.Quantity)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the quantity of the pick line.';
                    Editable = false;
                }
                field("Location Code"; Rec."Location Code")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the location of the pick line.';
                    Editable = false;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(MoveUp)
            {
                ApplicationArea = All;
                Caption = 'Move up';
                Image = MoveUp;
                ToolTip = 'Decreases the sequence number of the selected line so that it is processed earlier.';
                Enabled = not IsSent;

                trigger OnAction()
                begin
                    if IsSent then
                        Error(NotEditableErr);
                    Rec."Grundner Sequence No." -= 10;
                    Rec.Modify();
                    CurrPage.Update(false);
                end;
            }
            action(MoveDown)
            {
                ApplicationArea = All;
                Caption = 'Move down';
                Image = MoveDown;
                ToolTip = 'Increases the sequence number of the selected line so that it is processed later.';
                Enabled = not IsSent;

                trigger OnAction()
                begin
                    if IsSent then
                        Error(NotEditableErr);
                    Rec."Grundner Sequence No." += 10;
                    Rec.Modify();
                    CurrPage.Update(false);
                end;
            }
            action(Renumber)
            {
                ApplicationArea = All;
                Caption = 'Renumber';
                Image = NumberSetup;
                ToolTip = 'Renumbers all sequence numbers in steps of 10.';
                Enabled = not IsSent;

                trigger OnAction()
                var
                    WhseActLine: Record "Warehouse Activity Line";
                    SeqNo: Integer;
                begin
                    if IsSent then
                        Error(NotEditableErr);
                    WhseActLine.CopyFilters(Rec);
                    WhseActLine.SetCurrentKey("Grundner Sequence No.");
                    SeqNo := 0;
                    if WhseActLine.FindSet() then
                        repeat
                            SeqNo += 10;
                            WhseActLine."Grundner Sequence No." := SeqNo;
                            WhseActLine.Modify();
                        until WhseActLine.Next() = 0;
                    CurrPage.Update(false);
                end;
            }
        }
    }

    var
        GrundnerTypeNo: Integer;
        IsSent: Boolean;
        NotEditableErr: Label 'The sequence cannot be changed because the order has already been sent to the board warehouse.';

    trigger OnOpenPage()
    var
        Location: Record Location;
        WhseActHeader: Record "Warehouse Activity Header";
        FilterList: TextBuilder;
        DocNo: Code[20];
    begin
        // Limit to pick lines on board warehouse locations (Take lines)
        Location.SetRange("Grundner Board Warehouse", true);
        if Location.FindSet() then
            repeat
                if FilterList.Length() > 0 then
                    FilterList.Append('|');
                FilterList.Append(Location.Code);
            until Location.Next() = 0;

        if FilterList.Length() > 0 then
            Rec.SetFilter("Location Code", FilterList.ToText())
        else
            Rec.SetRange("Location Code", '~');

        Rec.SetRange("Action Type", Rec."Action Type"::Take);

        // Determine whether the related order has already been sent
        if Rec.GetFilter("No.") <> '' then begin
            DocNo := CopyStr(Rec.GetRangeMin("No."), 1, MaxStrLen(DocNo));
            if WhseActHeader.Get(Rec.GetRangeMin("Activity Type"), DocNo) then
                IsSent := WhseActHeader."Grundner Sent";
        end;
    end;

    trigger OnAfterGetRecord()
    var
        Item: Record Item;
    begin
        if Item.Get(Rec."Item No.") then
            GrundnerTypeNo := Item."Grundner Type No."
        else
            GrundnerTypeNo := 0;
    end;
}
