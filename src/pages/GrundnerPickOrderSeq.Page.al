page 51104 "Grundner Pick Line Sequence"
{
    Caption = 'Grundner Pick Line Sequence';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "Warehouse Activity Line";
    SourceTableView = sorting("Grundner Sequence No.");
    DelayedInsert = true;
    DeleteAllowed = false;
    Editable = false;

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
                field("Grundner Sequence No."; Rec."Grundner Sequence No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the sequence of this pick line in the order. A lower number is processed earlier.';
                }
                field("Item No."; Rec."Item No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the item number of the pick line.';
                    Editable = false;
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
                var
                    PrevLine: Record "Warehouse Activity Line";
                    TempSeqNo: Integer;
                begin
                    if IsSent then
                        Error(NotEditableErr);

                    PrevLine.CopyFilters(Rec);
                    PrevLine.SetFilter("Grundner Sequence No.", '<%1', Rec."Grundner Sequence No.");
                    PrevLine.SetCurrentKey("Grundner Sequence No.");
                    if not PrevLine.FindLast() then
                        exit;

                    TempSeqNo := Rec."Grundner Sequence No.";
                    Rec."Grundner Sequence No." := PrevLine."Grundner Sequence No.";
                    Rec.Modify();
                    PrevLine."Grundner Sequence No." := TempSeqNo;
                    PrevLine.Modify();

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
                var
                    NextLine: Record "Warehouse Activity Line";
                    TempSeqNo: Integer;
                begin
                    if IsSent then
                        Error(NotEditableErr);

                    NextLine.CopyFilters(Rec);
                    NextLine.SetFilter("Grundner Sequence No.", '>%1', Rec."Grundner Sequence No.");
                    NextLine.SetCurrentKey("Grundner Sequence No.");
                    if not NextLine.FindFirst() then
                        exit;

                    TempSeqNo := Rec."Grundner Sequence No.";
                    Rec."Grundner Sequence No." := NextLine."Grundner Sequence No.";
                    Rec.Modify();
                    NextLine."Grundner Sequence No." := TempSeqNo;
                    NextLine.Modify();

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
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';

                actionref(MoveUp_Promoted; MoveUp)
                {
                }
                actionref(MoveDown_Promoted; MoveDown)
                {
                }
                actionref(Renumber_Promoted; Renumber)
                {
                }
            }
        }
    }

    var
        GrundnerTypeNo: Integer;
        IsSent: Boolean;
        NotEditableErr: Label 'The sequence cannot be changed because the order has already been sent to the board warehouse.';

    trigger OnOpenPage()
    var
        WhseActHeader: Record "Warehouse Activity Header";
        GrundnerSetupMgt: Codeunit "Grundner Setup Mgt.";
        LocationFilter: Text;
        DocNo: Code[20];
        NoBoardWarehouseMsg: Label 'No board warehouse locations are configured. Set this up in Grundner Setup first.';
        NoTakeLinesMsg: Label 'No Take lines were found for this order on a Grundner board warehouse location. Check the Action Type and Location Code on the warehouse activity lines.';
    begin
        // Limit to pick lines on board warehouse locations (Take lines)
        LocationFilter := GrundnerSetupMgt.GetBoardWarehouseLocationFilter();

        if LocationFilter <> '' then
            Rec.SetFilter("Location Code", LocationFilter)
        else
            Rec.SetRange("Location Code", '~');

        Rec.SetRange("Action Type", Rec."Action Type"::Take);

        // Determine whether the related order has already been sent
        if Rec.GetFilter("No.") <> '' then begin
            DocNo := CopyStr(Rec.GetRangeMin("No."), 1, MaxStrLen(DocNo));
            if WhseActHeader.Get(Rec.GetRangeMin("Activity Type"), DocNo) then
                IsSent := WhseActHeader."Grundner Sent";
        end;

        if Rec.IsEmpty() then
            if LocationFilter = '' then
                Message(NoBoardWarehouseMsg)
            else
                Message(NoTakeLinesMsg);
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
