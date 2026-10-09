page 51104 "MBG Order Details"
{
    Caption = 'Plate Warehouse Order Details';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "Warehouse Activity Line";
    SourceTableView = sorting("Split No.", "Sequence No.");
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
                field("Split No."; Rec."Split No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the sub-order this line belongs to, or 0 for the main order.';
                }
                field("Sequence No."; Rec."Sequence No.")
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
                    Caption = 'Plate Warehouse Type No.';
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
                Enabled = not CurrentSplitSent;

                trigger OnAction()
                var
                    PrevLine: Record "Warehouse Activity Line";
                    TempSeqNo: Integer;
                begin
                    if CurrentSplitSent then
                        Error(NotEditableErr);

                    PrevLine.CopyFilters(Rec);
                    PrevLine.SetRange("Split No.", Rec."Split No.");
                    PrevLine.SetFilter("Sequence No.", '<%1', Rec."Sequence No.");
                    PrevLine.SetCurrentKey("Sequence No.");
                    if not PrevLine.FindLast() then
                        exit;

                    TempSeqNo := Rec."Sequence No.";
                    Rec."Sequence No." := PrevLine."Sequence No.";
                    Rec.Modify();
                    PrevLine."Sequence No." := TempSeqNo;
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
                Enabled = not CurrentSplitSent;

                trigger OnAction()
                var
                    NextLine: Record "Warehouse Activity Line";
                    TempSeqNo: Integer;
                begin
                    if CurrentSplitSent then
                        Error(NotEditableErr);

                    NextLine.CopyFilters(Rec);
                    NextLine.SetRange("Split No.", Rec."Split No.");
                    NextLine.SetFilter("Sequence No.", '>%1', Rec."Sequence No.");
                    NextLine.SetCurrentKey("Sequence No.");
                    if not NextLine.FindFirst() then
                        exit;

                    TempSeqNo := Rec."Sequence No.";
                    Rec."Sequence No." := NextLine."Sequence No.";
                    Rec.Modify();
                    NextLine."Sequence No." := TempSeqNo;
                    NextLine.Modify();

                    CurrPage.Update(false);
                end;
            }
            action(Renumber)
            {
                ApplicationArea = All;
                Caption = 'Renumber';
                Image = NumberSetup;
                ToolTip = 'Renumbers the sequence numbers of the current (sub-)order in steps of 10.';
                Enabled = not CurrentSplitSent;

                trigger OnAction()
                var
                    WhseActLine: Record "Warehouse Activity Line";
                    SeqNo: Integer;
                begin
                    if CurrentSplitSent then
                        Error(NotEditableErr);
                    WhseActLine.CopyFilters(Rec);
                    WhseActLine.SetRange("Split No.", Rec."Split No.");
                    WhseActLine.SetCurrentKey("Sequence No.");
                    SeqNo := 0;
                    if WhseActLine.FindSet() then
                        repeat
                            SeqNo += 10;
                            WhseActLine."Sequence No." := SeqNo;
                            WhseActLine.Modify();
                        until WhseActLine.Next() = 0;
                    CurrPage.Update(false);
                end;
            }
            action(SplitOrder)
            {
                ApplicationArea = All;
                Caption = 'Split order';
                Image = Split;
                ToolTip = 'Moves the selected pick lines to a new sub-order that can be sent separately to the board warehouse.';
                Enabled = false; // temporarily disabled, not working correctly

                trigger OnAction()
                var
                    SelectedWhseActLine: Record "Warehouse Activity Line";
                begin
                    if CurrentSplitSent then
                        Error(NotEditableErr);

                    CurrPage.SetSelectionFilter(SelectedWhseActLine);
                    if not SelectedWhseActLine.FindFirst() then
                        Error(NoLinesSelectedErr);

                    SplitSelectedLines(SelectedWhseActLine);

                    CurrPage.Update(false);
                end;
            }
            action(ResetSplit)
            {
                ApplicationArea = All;
                Caption = 'Remove from sub-order';
                Image = MoveUp;
                ToolTip = 'Moves the selected pick lines back to the main order.';
                Enabled = not CurrentSplitSent;

                trigger OnAction()
                var
                    WhseActHeader: Record "Warehouse Activity Header";
                    SelectedWhseActLine: Record "Warehouse Activity Line";
                    GrundnerShipment: Codeunit "MBG Shipment";
                begin
                    if CurrentSplitSent then
                        Error(NotEditableErr);

                    CurrPage.SetSelectionFilter(SelectedWhseActLine);
                    if not SelectedWhseActLine.FindSet() then
                        Error(NoLinesSelectedErr);

                    if not WhseActHeader.Get(Rec."Activity Type", Rec."No.") then
                        exit;

                    // Re-anchor on the primary key: the selection's current key may be "Split No.", which is
                    // being modified below and would otherwise cause Next() to skip records mid-loop.
                    SelectedWhseActLine.SetCurrentKey("Activity Type", "No.", "Line No.");
                    if not SelectedWhseActLine.FindSet() then
                        exit;

                    repeat
                        if GrundnerShipment.IsSplitSent(WhseActHeader, SelectedWhseActLine."Split No.") then
                            Error(LineAlreadySentErr);
                        SelectedWhseActLine."Split No." := 0;
                        SelectedWhseActLine.Modify();
                    until SelectedWhseActLine.Next() = 0;

                    CurrPage.Update(false);
                end;
            }
            action(SendSplit)
            {
                ApplicationArea = All;
                Caption = 'Queue sub-order';
                Image = SendTo;
                ToolTip = 'Adds this sub-order to the Grundner send queue.';
                Visible = Rec."Split No." <> 0;
                Enabled = (Rec."Split No." <> 0) and not CurrentSplitSent;

                trigger OnAction()
                var
                    WhseActHeader: Record "Warehouse Activity Header";
                    GrundnerShipment: Codeunit "MBG Shipment";
                begin
                    if not WhseActHeader.Get(Rec."Activity Type", Rec."No.") then
                        exit;
                    GrundnerShipment.QueuePickOrder(WhseActHeader, Rec."Split No.");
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
                actionref(SplitOrder_Promoted; SplitOrder)
                {
                }
                actionref(ResetSplit_Promoted; ResetSplit)
                {
                }
                actionref(SendSplit_Promoted; SendSplit)
                {
                }
            }
        }
    }

    local procedure SplitSelectedLines(var SelectedWhseActLine: Record "Warehouse Activity Line")
    var
        SplitWhseActHeader: Record "Warehouse Activity Header";
        NewSplitNo: Integer;
        LineCount: Integer;
    begin
        if not SplitWhseActHeader.Get(SelectedWhseActLine."Activity Type", SelectedWhseActLine."No.") then
            exit;

        NewSplitNo := GrundnerShipment.GetNextSplitNo(SplitWhseActHeader);

        // Re-anchor on the primary key: the selection's current key may be "Split No.", which is
        // being modified below and would otherwise cause Next() to skip records mid-loop.
        SelectedWhseActLine.SetCurrentKey("Activity Type", "No.", "Line No.");
        if not SelectedWhseActLine.FindSet() then
            exit;

        repeat
            if GrundnerShipment.IsSplitSent(SplitWhseActHeader, SelectedWhseActLine."Split No.") then
                Error(LineAlreadySentErr);
            SelectedWhseActLine."Split No." := NewSplitNo;
            SelectedWhseActLine.Modify();
            LineCount += 1;
        until SelectedWhseActLine.Next() = 0;

        Message(SplitCreatedMsg, NewSplitNo, LineCount);
    end;

    var
        WhseActHeader: Record "Warehouse Activity Header";
        GrundnerShipment: Codeunit "MBG Shipment";
        GrundnerTypeNo: Integer;
        IsSent: Boolean;
        CurrentSplitSent: Boolean;
        NotEditableErr: Label 'The (sub-)order cannot be changed because it has already been sent to the board warehouse.';
        NoLinesSelectedErr: Label 'Select one or more lines first.';
        LineAlreadySentErr: Label 'One or more selected lines belong to a (sub-)order that has already been sent and can no longer be moved.';
        SplitCreatedMsg: Label 'Sub-order %1 has been created with %2 line(s).', Comment = '%1 = split no., %2 = number of lines';

    trigger OnOpenPage()
    var
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
        LocationFilter: Text;
        DocNo: Code[20];
        NoBoardWarehouseMsg: Label 'No board warehouse locations are configured. Set this up in Grundner Setup first.';
        NoTakeLinesMsg: Label 'No Take lines were found for this order on a Grundner board warehouse location. Check the Action Type and Location Code on the warehouse activity lines.';
    begin
        LocationFilter := GrundnerSetupMgt.GetBoardWarehouseLocationFilter();

        // Determine whether the related order has already been sent, and auto-split it by
        // Grundner location/bin combination before the lines are filtered and shown below
        if Rec.GetFilter("No.") <> '' then begin
            DocNo := CopyStr(Rec.GetRangeMin("No."), 1, MaxStrLen(DocNo));
            if WhseActHeader.Get(Rec.GetRangeMin("Activity Type"), DocNo) then begin
                IsSent := WhseActHeader."Grundner Sent";
                GrundnerShipment.AutoSplitByLocation(WhseActHeader);
            end;
        end;

        // Limit to Take lines on an actual Grundner board warehouse location + bin combination
        Rec.SetRange("Board Warehouse", true);
        Rec.SetRange("Action Type", Rec."Action Type"::Take);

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

        if Rec."Split No." = 0 then
            CurrentSplitSent := IsSent
        else
            if WhseActHeader."No." <> '' then
                CurrentSplitSent := GrundnerShipment.IsSplitSent(WhseActHeader, Rec."Split No.")
            else
                CurrentSplitSent := false;
    end;
}

