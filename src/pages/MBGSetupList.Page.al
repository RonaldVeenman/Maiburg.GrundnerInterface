page 51103 "MBG Setup List"
{
    Caption = 'Plate Warehouse Setup';
    PageType = List;
    ApplicationArea = All;
    UsageCategory = Administration;
    SourceTable = "MBG Setup";

    layout
    {
        area(Content)
        {
            repeater(Setups)
            {
                field("Location Code"; Rec."Location Code")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the board warehouse storage location this setup applies to.';
                }
                field("Bin Code"; Rec."Bin Code")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the bin this setup applies to.';
                }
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
                field("Default Output Place Code"; Rec."Default Output Place Code")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the default output place used when the location has none.';
                }
                field("No. Series"; Rec."No. Series")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the number series used to generate Grundner job numbers for this setup.';
                }
                field(Active; Rec.Active)
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies whether this setup is active. Only active setups are used to detect board warehouse locations and to resolve the Azure connection.';
                }
                field(Test; Rec."Test Mode")
                {
                    ApplicationArea = All;
                    Caption = 'Test Mode';
                    ToolTip = 'Specifies whether this setup is used for testing purposes.';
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
                Enabled = Rec."Test Mode";
                Visible = Rec."Test Mode";

                trigger OnAction()
                var
                    GrundnerAzureBlob: Codeunit "MBG Azure Blob";
                begin
                    GrundnerAzureBlob.UploadFile('connection-test.txt', 'Grundner connection test', 'outbound', Rec."Location Code");
                    Message(ConnectionOkMsg);
                end;
            }
        }
        area(Promoted)
        {
            group(Category_Process)
            {
                Caption = 'Process';

                actionref(TestConnection_Promoted; TestConnection)
                {
                }
            }
        }
    }

    var
        ConnectionOkMsg: Label 'Connection to Azure Blob Storage successful.';
}
