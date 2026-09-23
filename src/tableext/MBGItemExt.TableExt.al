tableextension 51101 "MBG Item Ext" extends Item
{
    fields
    {
        field(51100; "Grundner Type No."; Integer)
        {
            Caption = 'Plate Warehouse Type No.';
            DataClassification = CustomerContent;
            MinValue = 1;
            MaxValue = 4095;

            trigger OnValidate()
            var
                Item: Record Item;
            begin
                if ("Grundner Type No." < 1) or ("Grundner Type No." > 4095) then
                    Error(TypeNoOutOfRangeErr);

                Item.SetRange("Grundner Type No.", "Grundner Type No.");
                Item.SetFilter("No.", '<>%1', "No.");
                if Item.FindFirst() then
                    Error(TypeNoNotUniqueErr, "Grundner Type No.", Item."No.");
            end;
        }
        field(51101; "Grundner Minimum Stock"; Integer)
        {
            Caption = 'Minimum Stock';
            DataClassification = CustomerContent;
        }
    }

    var
        TypeNoOutOfRangeErr: Label 'The Grundner Type No. must be between 1 and 4095.';
        TypeNoNotUniqueErr: Label 'The Grundner Type No. %1 is already used on item %2.';
}
