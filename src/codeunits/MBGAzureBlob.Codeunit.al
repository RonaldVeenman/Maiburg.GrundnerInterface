codeunit 51102 "MBG Azure Blob"
{
    /// <summary>
    /// Uploads a text file to Azure Blob Storage.
    /// </summary>
    /// <param name="FileName">The name of the file, for example 'output_commissioning.csv'.</param>
    /// <param name="Content">The text content of the file.</param>
    /// <param name="Subfolder">The subfolder within the container, for example 'outbound'.</param>
    /// <param name="LocationCode">The board warehouse storage location to resolve the setup for, or blank if not tied to a single location.</param>
    procedure UploadFile(FileName: Text; Content: Text; Subfolder: Text; LocationCode: Code[10])
    var
        Client: HttpClient;
        RequestMessage: HttpRequestMessage;
        ResponseMessage: HttpResponseMessage;
        RequestContent: HttpContent;
        ContentHeaders: HttpHeaders;
        Url: Text;
    begin
        Url := BuildBlobUrl(FileName, Subfolder, LocationCode);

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
    /// <param name="LocationCode">The board warehouse storage location to resolve the setup for, or blank if not tied to a single location.</param>
    procedure UploadBinaryFile(FileName: Text; var Content: InStream; Subfolder: Text; LocationCode: Code[10])
    var
        Client: HttpClient;
        RequestMessage: HttpRequestMessage;
        ResponseMessage: HttpResponseMessage;
        RequestContent: HttpContent;
        ContentHeaders: HttpHeaders;
        Url: Text;
    begin
        Url := BuildBlobUrl(FileName, Subfolder, LocationCode);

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

    /// <summary>
    /// Tries to download a text file from Azure Blob Storage. Any failure (connection
    /// error, or an HTTP status other than 200) is treated as the file not existing, since
    /// this SAS token setup has been observed to return 403 Forbidden instead of 404 Not
    /// Found when the file itself is simply missing.
    /// </summary>
    /// <param name="FileName">The name of the file, for example 'Stock.csv'.</param>
    /// <param name="Subfolder">The subfolder within the container, for example 'inbound'.</param>
    /// <param name="Content">The downloaded text content when the file exists.</param>
    /// <param name="LocationCode">The board warehouse storage location to resolve the setup for, or blank if not tied to a single location.</param>
    /// <returns>True if the file exists and was downloaded, false otherwise.</returns>
    procedure TryDownloadFile(FileName: Text; Subfolder: Text; var Content: Text; LocationCode: Code[10]): Boolean
    begin
        Content := '';
        exit(DoDownloadFile(FileName, Subfolder, LocationCode, Content));
    end;

    [TryFunction]
    local procedure DoDownloadFile(FileName: Text; Subfolder: Text; LocationCode: Code[10]; var Content: Text)
    var
        Client: HttpClient;
        ResponseMessage: HttpResponseMessage;
        Url: Text;
    begin
        Url := BuildBlobUrl(FileName, Subfolder, LocationCode);

        if not Client.Get(Url, ResponseMessage) then
            Error(ConnectionErr);

        if ResponseMessage.HttpStatusCode() <> 200 then
            Error(HttpErr, ResponseMessage.HttpStatusCode());

        ResponseMessage.Content().ReadAs(Content);
    end;

    /// <summary>
    /// Checks whether a file exists in Azure Blob Storage, without needing its content.
    /// </summary>
    /// <param name="FileName">The name of the file to check.</param>
    /// <param name="Subfolder">The subfolder within the container.</param>
    /// <param name="LocationCode">The board warehouse storage location to resolve the setup for, or blank if not tied to a single location.</param>
    /// <returns>True if the file exists.</returns>
    procedure FileExists(FileName: Text; Subfolder: Text; LocationCode: Code[10]): Boolean
    var
        Content: Text;
    begin
        exit(TryDownloadFile(FileName, Subfolder, Content, LocationCode));
    end;

    /// <summary>
    /// Deletes a file from Azure Blob Storage. A missing file (HTTP 404) is treated as success.
    /// </summary>
    /// <param name="FileName">The name of the file to delete.</param>
    /// <param name="Subfolder">The subfolder within the container.</param>
    /// <param name="LocationCode">The board warehouse storage location to resolve the setup for, or blank if not tied to a single location.</param>
    procedure DeleteFile(FileName: Text; Subfolder: Text; LocationCode: Code[10])
    var
        Client: HttpClient;
        RequestMessage: HttpRequestMessage;
        ResponseMessage: HttpResponseMessage;
        Url: Text;
    begin
        Url := BuildBlobUrl(FileName, Subfolder, LocationCode);

        RequestMessage.Method := 'DELETE';
        RequestMessage.SetRequestUri(Url);

        if not Client.Send(RequestMessage, ResponseMessage) then
            Error(ConnectionErr);

        if not (ResponseMessage.HttpStatusCode() in [202, 404]) then
            Error(HttpErr, ResponseMessage.HttpStatusCode());
    end;

    local procedure BuildBlobUrl(FileName: Text; Subfolder: Text; LocationCode: Code[10]): Text
    var
        GrundnerSetup: Record "MBG Setup";
        GrundnerSetupMgt: Codeunit "MBG Setup Mgt.";
        SasToken: Text;
        UrlTok: Label 'https://%1.blob.core.windows.net/%2/%3/%4?%5', Locked = true;
    begin
        GrundnerSetupMgt.GetSetup(GrundnerSetup, LocationCode);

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
