tableextension 51101 "Grundner Item Ext" extends Item
{
    fields
    {
        field(50100; "Grundner Type No."; Integer)
        {
            Caption = 'Grundner Type No.';
            DataClassification = CustomerContent;
            MinValue = 1;
            MaxValue = 4095;

            trigger OnValidate()
            begin
                if ("Grundner Type No." < 1) or ("Grundner Type No." > 4095) then
                    Error(TypeNoOutOfRangeErr);
            end;
        }
    }

    var
        TypeNoOutOfRangeErr: Label 'The Grundner Type No. must be between 1 and 4095.';
}
