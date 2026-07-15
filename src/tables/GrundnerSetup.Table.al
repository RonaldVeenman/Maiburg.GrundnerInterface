table 51103 "Grundner Setup"
{
    Caption = 'Grundner Setup';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Primary Key"; Code[10])
        {
            Caption = 'Primary Key';
        }
        field(10; "Azure Storage Account"; Text[100])
        {
            Caption = 'Azure Storage Account';
        }
        field(11; "Azure Container"; Text[100])
        {
            Caption = 'Azure Container';
        }
        field(12; "Azure SAS Token"; Text[500])
        {
            Caption = 'Azure SAS Token';
            ExtendedDatatype = Masked;
        }
        field(20; "Cover Board Item No."; Code[20])
        {
            Caption = 'Cover Board Item No.';
            TableRelation = Item."No.";
        }
        field(21; "Cover Carton Item No."; Code[20])
        {
            Caption = 'Cover Carton Item No.';
            TableRelation = Item."No.";
        }
        field(30; "Label X Position"; Integer)
        {
            Caption = 'Label X Position';
            InitValue = 550;
        }
        field(31; "Label Y Position"; Integer)
        {
            Caption = 'Label Y Position';
            InitValue = 800;
        }
        field(40; "Default Output Place No."; Integer)
        {
            Caption = 'Default Output Place No.';
            MinValue = 0;
            MaxValue = 255;
        }
    }

    keys
    {
        key(PK; "Primary Key")
        {
            Clustered = true;
        }
    }

    /// <summary>
    /// Retrieves the singleton record and creates it if it does not yet exist.
    /// </summary>
    procedure GetOrCreate()
    begin
        if not Get() then begin
            Init();
            Insert(true);
        end;
    end;
}
