table 51103 "Grundner Setup"
{
    Caption = 'Grundner Setup';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Location Code"; Code[10])
        {
            Caption = 'Location Code';
            DataClassification = CustomerContent;
            TableRelation = Location.Code;
        }
        field(2; "Bin Code"; Code[10])
        {
            Caption = 'Bin Code';
            DataClassification = CustomerContent;
            TableRelation = Bin.Code where("Location Code" = field("Location Code"));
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
        field(40; "Default Output Place Code"; Code[20])
        {
            Caption = 'Default Output Place';
            TableRelation = "Grundner Output Place"."Code";
        }
        field(50; "Stock Query Active"; Boolean)
        {
            Caption = 'Stock Query Active';
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; "Location Code", "Bin Code")
        {
            Clustered = true;
        }
    }

    /// <summary>
    /// Retrieves the first setup record and creates a default (blank key) record
    /// if none exists yet.
    /// </summary>
    procedure GetOrCreate()
    begin
        if not FindFirst() then begin
            Init();
            Insert(true);
        end;
    end;
}
