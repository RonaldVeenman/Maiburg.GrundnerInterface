codeunit 51102 "Grundner Azure Blob"
{
    /// <summary>
    /// Uploads a text file to Azure Blob Storage.
    /// </summary>
    /// <param name="FileName">The name of the file, for example 'output_commissioning.csv'.</param>
    /// <param name="Content">The text content of the file.</param>
    /// <param name="Subfolder">The subfolder within the container, for example 'outbound'.</param>
    procedure UploadFile(FileName: Text; Content: Text; Subfolder: Text)
    var
        Client: HttpClient;
        RequestMessage: HttpRequestMessage;
        ResponseMessage: HttpResponseMessage;
        RequestContent: HttpContent;
        ContentHeaders: HttpHeaders;
        Url: Text;
    begin
        Url := BuildBlobUrl(FileName, Subfolder);

        RequestContent.WriteFrom(Content);
        RequestContent.GetHeaders(ContentHeaders);
        SetHeader(ContentHeaders, 'Content-Type', 'text/plain; charset=windows-1252');

        RequestMessage.Method := 'PUT';
        RequestMessage.SetRequestUri(Url);
        RequestMessage.Content := RequestContent;
        RequestMessage.GetHeaders(ContentHeaders);
        SetHeader(ContentHeaders, 'x-ms-blob-type', 'BlockBlob');

        SendAndCheck(Client, RequestMessage, ResponseMessage);
    end;

    /// <summary>
    /// Uploads a binary file (for example a BMP label) to Azure Blob Storage.
    /// </summary>
    /// <param name="FileName">The name of the file.</param>
    /// <param name="Content">The binary content as an InStream.</param>
    /// <param name="Subfolder">The subfolder within the container.</param>
    procedure UploadBinaryFile(FileName: Text; var Content: InStream; Subfolder: Text)
    var
        Client: HttpClient;
        RequestMessage: HttpRequestMessage;
        ResponseMessage: HttpResponseMessage;
        RequestContent: HttpContent;
        ContentHeaders: HttpHeaders;
        Url: Text;
    begin
        Url := BuildBlobUrl(FileName, Subfolder);

        RequestContent.WriteFrom(Content);
        RequestContent.GetHeaders(ContentHeaders);
        SetHeader(ContentHeaders, 'Content-Type', 'image/bmp');

        RequestMessage.Method := 'PUT';
        RequestMessage.SetRequestUri(Url);
        RequestMessage.Content := RequestContent;
        RequestMessage.GetHeaders(ContentHeaders);
        SetHeader(ContentHeaders, 'x-ms-blob-type', 'BlockBlob');

        SendAndCheck(Client, RequestMessage, ResponseMessage);
    end;

    local procedure BuildBlobUrl(FileName: Text; Subfolder: Text): Text
    var
        GrundnerSetup: Record "Grundner Setup";
        GrundnerSetupMgt: Codeunit "Grundner Setup Mgt.";
        SasToken: Text;
        UrlTok: Label 'https://%1.blob.core.windows.net/%2/%3/%4?%5', Locked = true;
    begin
        GrundnerSetupMgt.GetSetup(GrundnerSetup);

        SasToken := GrundnerSetup."Azure SAS Token";
        if SasToken.StartsWith('?') then
            SasToken := CopyStr(SasToken, 2);

        exit(StrSubstNo(UrlTok,
            GrundnerSetup."Azure Storage Account",
            GrundnerSetup."Azure Container",
            Subfolder,
            FileName,
            SasToken));
    end;

    local procedure SetHeader(var Headers: HttpHeaders; Name: Text; Value: Text)
    begin
        if Headers.Contains(Name) then
            Headers.Remove(Name);
        Headers.Add(Name, Value);
    end;

    local procedure SendAndCheck(var Client: HttpClient; var RequestMessage: HttpRequestMessage; var ResponseMessage: HttpResponseMessage)
    begin
        if not Client.Send(RequestMessage, ResponseMessage) then
            Error(ConnectionErr);

        if ResponseMessage.HttpStatusCode() <> 201 then
            Error(HttpErr, ResponseMessage.HttpStatusCode());
    end;

    var
        ConnectionErr: Label 'Connection to Azure Blob Storage failed. Check the internet connection and the SAS token.';
        HttpErr: Label 'Upload failed. Status code: %1. Check the settings in Grundner Setup.', Comment = '%1 = HTTP status code';
}
