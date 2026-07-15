tableextension 51100 "Grundner Location Ext" extends Location
{
    fields
    {
        field(50100; "Grundner Board Warehouse"; Boolean)
        {
            Caption = 'Board Warehouse';
            DataClassification = CustomerContent;
        }
        field(50101; "Grundner Output Place No."; Integer)
        {
            Caption = 'Grundner Output Place No.';
            DataClassification = CustomerContent;
            MinValue = 0;
            MaxValue = 255;
        }
    }
}
