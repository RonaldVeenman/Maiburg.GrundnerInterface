codeunit 51103 "Grundner Label Generation"
{
    /// <summary>
    /// Generates and uploads labels and position files for all lines in the order.
    /// </summary>
    /// <param name="JobNo">The Grundner job number (max 8 characters).</param>
    /// <param name="LogLine">The log lines for which labels are created.</param>
    /// <param name="LocationCode">The board warehouse storage location the order is sent from.</param>
    procedure CreateLabels(JobNo: Text[8]; var LogLine: Record "Grundner Pick Log Line"; LocationCode: Code[10])
    begin
        if LogLine.FindSet() then
            repeat
                // Skip the BMP label for the cover board and cover carton lines
                if LogLine."Line Type" = LogLine."Line Type"::"Pick Line" then
                    CreateLabelBmp(JobNo, LogLine."Sequence No.", LogLine, LocationCode);
                CreatePositionFile(JobNo, LogLine."Sequence No.", LogLine."Element ID", LocationCode);
            until LogLine.Next() = 0;
    end;

    /// <summary>
    /// Generates the BMP label file for one board and uploads it to Azure Blob Storage.
    /// The label layout is defined in report 51100 'Grundner Label'. The report is first
    /// rendered to PDF and page 1 is then converted to a BMP image.
    /// </summary>
    /// <param name="JobNo">The Grundner job number.</param>
    /// <param name="SequenceNo">The sequence number of the board within the order.</param>
    /// <param name="LogLine">The log line printed on the label.</param>
    /// <param name="LocationCode">The board warehouse storage location the order is sent from.</param>
    local procedure CreateLabelBmp(JobNo: Text[8]; SequenceNo: Integer; LogLine: Record "Grundner Pick Log Line"; LocationCode: Code[10])
    var
        GrundnerAzureBlob: Codeunit "Grundner Azure Blob";
        PdfTempBlob: Codeunit "Temp Blob";
        ImageTempBlob: Codeunit "Temp Blob";
        PdfOutStr: OutStream;
        PdfInStr: InStream;
        ImageInStr: InStream;
        FileName: Text;
        BmpTok: Label '%1_%2.bmp', Locked = true;
    begin
        FileName := StrSubstNo(BmpTok, JobNo, SequenceNo);

        PdfTempBlob.CreateOutStream(PdfOutStr);
        if not RenderLabel(LogLine, JobNo, PdfOutStr) then
            exit;

        PdfTempBlob.CreateInStream(PdfInStr);
        ImageTempBlob.CreateInStream(ImageInStr);
        if not ConvertPdfToBmp(PdfInStr, ImageInStr) then
            exit;

        GrundnerAzureBlob.UploadBinaryFile(FileName, ImageInStr, 'outbound/labels', LocationCode);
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
    /// Converts page 1 of a rendered PDF stream into a BMP image stream.
    /// </summary>
    /// <param name="PdfInStr">The input stream of the PDF document.</param>
    /// <param name="ImageInStr">The resulting BMP image stream.</param>
    [TryFunction]
    local procedure ConvertPdfToBmp(var PdfInStr: InStream; var ImageInStr: InStream)
    var
        PDFDocument: Codeunit "PDF Document";
    begin
        PDFDocument.Load(PdfInStr);
        PDFDocument.ConvertPdfToImage(ImageInStr, "Image Format"::Bmp, 1);
    end;

    /// <summary>
    /// Generates the position file (CSV) for one board and uploads it to Azure Blob Storage.
    /// </summary>
    /// <param name="JobNo">The Grundner job number.</param>
    /// <param name="SequenceNo">The sequence number of the board within the order.</param>
    /// <param name="ElementID">The Element ID of the board.</param>
    /// <param name="LocationCode">The board warehouse storage location the order is sent from.</param>
    local procedure CreatePositionFile(JobNo: Text[8]; SequenceNo: Integer; ElementID: Text; LocationCode: Code[10])
    var
        GrundnerSetup: Record "Grundner Setup";
        GrundnerSetupMgt: Codeunit "Grundner Setup Mgt.";
        GrundnerAzureBlob: Codeunit "Grundner Azure Blob";
        FileName: Text;
        Content: Text;
        FirstFileTok: Label '%1.csv', Locked = true;
        NextFileTok: Label '%1-%2.csv', Locked = true;
        LineTok: Label '%1;%2;0;%3;', Locked = true;
    begin
        GrundnerSetupMgt.GetSetup(GrundnerSetup, LocationCode);

        if SequenceNo <= 1 then
            FileName := StrSubstNo(FirstFileTok, JobNo)
        else
            FileName := StrSubstNo(NextFileTok, JobNo, SequenceNo);

        Content := StrSubstNo(LineTok, GrundnerSetup."Label X Position", GrundnerSetup."Label Y Position", ElementID);

        GrundnerAzureBlob.UploadFile(FileName, Content, 'outbound', LocationCode);
    end;
}
