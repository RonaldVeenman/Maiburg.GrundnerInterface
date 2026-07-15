page 51103 "Grundner Setup"
{
    Caption = 'Grundner Setup';
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = Administration;
    SourceTable = "Grundner Setup";
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(AzureBlobStorage)
            {
                Caption = 'Azure Blob Storage';

                field("Azure Storage Account"; Rec."Azure Storage Account")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the name of the Azure Storage Account, for example maiburgstorage.';
                }
                field("Azure Container"; Rec."Azure Container")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the name of the blob container, for example grundner-communication.';
                }
                field("Azure SAS Token"; Rec."Azure SAS Token")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Shared Access Signature (SAS) token used for authentication.';
                }
            }
            group(Items)
            {
                Caption = 'Items';

                field("Cover Board Item No."; Rec."Cover Board Item No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the item number of the cover board that is sent as the first line.';
                }
                field("Cover Carton Item No."; Rec."Cover Carton Item No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the item number of the cover carton that is sent as the last line.';
                }
            }
            group(Label)
            {
                Caption = 'Label';

                field("Label X Position"; Rec."Label X Position")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the X position (in mm) of the label on the board.';
                }
                field("Label Y Position"; Rec."Label Y Position")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the Y position (in mm) of the label on the board.';
                }
            }
            group(Other)
            {
                Caption = 'Other';

                field("Default Output Place No."; Rec."Default Output Place No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the default output place number used when the location has none.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(TestConnection)
            {
                ApplicationArea = All;
                Caption = 'Test connection';
                Image = Link;
                ToolTip = 'Tests the connection to Azure Blob Storage by uploading a test file.';

                trigger OnAction()
                var
                    GrundnerAzureBlob: Codeunit "Grundner Azure Blob";
                begin
                    GrundnerAzureBlob.UploadFile('connection-test.txt', 'Grundner connection test', 'outbound');
                    Message(ConnectionOkMsg);
                end;
            }
        }
    }

    var
        ConnectionOkMsg: Label 'Connection to Azure Blob Storage successful.';

    trigger OnOpenPage()
    begin
        Rec.GetOrCreate();
    end;
}
