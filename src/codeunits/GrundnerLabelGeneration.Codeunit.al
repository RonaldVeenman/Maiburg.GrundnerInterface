codeunit 51103 "Grundner Label Generation"
{
    /// <summary>
    /// Generates and uploads labels and position files for all lines in the order.
    /// </summary>
    /// <param name="JobNo">The Grundner job number (max 8 characters).</param>
    /// <param name="LogLine">The log lines for which labels are created.</param>
    procedure CreateLabels(JobNo: Text[8]; var LogLine: Record "Grundner Pick Log Line")
    begin
        if LogLine.FindSet() then
            repeat
                CreateLabelBmp(JobNo, LogLine."Sequence No.", LogLine);
                CreatePositionFile(JobNo, LogLine."Sequence No.", LogLine."Element ID");
            until LogLine.Next() = 0;
    end;

    /// <summary>
    /// Generates the BMP label file for one board and uploads it to Azure Blob Storage.
    /// The label layout is defined in report 51100 'Grundner Label'.
    /// </summary>
    /// <param name="JobNo">The Grundner job number.</param>
    /// <param name="SequenceNo">The sequence number of the board within the order.</param>
    /// <param name="LogLine">The log line printed on the label.</param>
    local procedure CreateLabelBmp(JobNo: Text[8]; SequenceNo: Integer; LogLine: Record "Grundner Pick Log Line")
    var
        GrundnerAzureBlob: Codeunit "Grundner Azure Blob";
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
        FileName: Text;
        BmpTok: Label '%1_%2.bmp', Locked = true;
    begin
        FileName := StrSubstNo(BmpTok, JobNo, SequenceNo);

        TempBlob.CreateOutStream(OutStr);
        if not RenderLabel(LogLine, JobNo, OutStr) then
            exit;

        TempBlob.CreateInStream(InStr);
        GrundnerAzureBlob.UploadBinaryFile(FileName, InStr, 'outbound/labels');
    end;

    [TryFunction]
    local procedure RenderLabel(var LogLine: Record "Grundner Pick Log Line"; JobNo: Text[8]; var OutStr: OutStream)
    var
        LabelFilter: Record "Grundner Pick Log Line";
        GrundnerLabel: Report "Grundner Label";
    begin
        LabelFilter.SetRange("Entry No.", LogLine."Entry No.");
        GrundnerLabel.SetJobNo(JobNo);
        GrundnerLabel.SetTableView(LabelFilter);
        GrundnerLabel.SaveAs('', ReportFormat::Pdf, OutStr);
    end;

    /// <summary>
    /// Generates the position file (CSV) for one board and uploads it to Azure Blob Storage.
    /// </summary>
    /// <param name="JobNo">The Grundner job number.</param>
    /// <param name="SequenceNo">The sequence number of the board within the order.</param>
    /// <param name="ElementID">The Element ID of the board.</param>
    local procedure CreatePositionFile(JobNo: Text[8]; SequenceNo: Integer; ElementID: Text)
    var
        GrundnerSetup: Record "Grundner Setup";
        GrundnerAzureBlob: Codeunit "Grundner Azure Blob";
        FileName: Text;
        Content: Text;
        FirstFileTok: Label '%1.csv', Locked = true;
        NextFileTok: Label '%1-%2.csv', Locked = true;
        LineTok: Label '%1;%2;0;%3;', Locked = true;
    begin
        GrundnerSetup.GetOrCreate();

        if SequenceNo <= 1 then
            FileName := StrSubstNo(FirstFileTok, JobNo)
        else
            FileName := StrSubstNo(NextFileTok, JobNo, SequenceNo);

        Content := StrSubstNo(LineTok, GrundnerSetup."Label X Position", GrundnerSetup."Label Y Position", ElementID);

        GrundnerAzureBlob.UploadFile(FileName, Content, 'outbound');
    end;
}
