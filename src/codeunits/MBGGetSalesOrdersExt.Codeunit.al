codeunit 51107 "MBG Get Sales Orders Ext"
{
    /// <summary>
    /// Excludes sales lines on sales orders that are not yet Released from report "Get Sales Orders" (698).
    /// </summary>
    [EventSubscriber(ObjectType::Report, Report::"Get Sales Orders", 'OnBeforeOnAfterGetRecord', '', false, false)]
    local procedure SkipNonReleasedSalesOrders(SalesLine: Record "Sales Line"; var IsHandled: Boolean)
    var
        SalesHeader: Record "Sales Header";
    begin
        if IsHandled then
            exit;

        if not SalesHeader.Get(SalesLine."Document Type", SalesLine."Document No.") then
            exit;

        IsHandled := SalesHeader.Status <> SalesHeader.Status::Released;
    end;
}
