namespace OrdersApi.Pricing;

public sealed class PricingOptions
{
    public int BulkQuantity { get; set; } = 10;
    public int BulkDiscountPercent { get; set; } = 5;
    public decimal TaxRatePercent { get; set; } = 8.5m;
    public int ShippingCents { get; set; } = 495;
    public int FreeShippingFromCents { get; set; } = 5000;
}

public readonly record struct OrderTotals(int SubtotalCents, int TaxCents, int ShippingCents)
{
    public int TotalCents => SubtotalCents + TaxCents + ShippingCents;
}

public sealed class PriceCalculator
{
    private readonly PricingOptions _options;

    public PriceCalculator(PricingOptions options)
    {
        _options = options;
    }

    // Each line is (unit price in cents, quantity).
    public OrderTotals Calculate(IEnumerable<(int UnitPriceCents, int Quantity)> lines)
    {
        var subtotal = 0;
        var any = false;
        foreach (var (unitPrice, quantity) in lines)
        {
            if (quantity <= 0)
            {
                throw new ArgumentOutOfRangeException(nameof(lines), quantity, "Quantity must be positive.");
            }
            var lineTotal = checked(unitPrice * quantity);
            if (quantity >= _options.BulkQuantity)
            {
                lineTotal -= lineTotal * _options.BulkDiscountPercent / 100;
            }
            subtotal = checked(subtotal + lineTotal);
            any = true;
        }
        if (!any)
        {
            throw new ArgumentException("An order needs at least one line.", nameof(lines));
        }

        var tax = (int)Math.Round(subtotal * _options.TaxRatePercent / 100m, MidpointRounding.ToEven);
        var shipping = subtotal >= _options.FreeShippingFromCents ? 0 : _options.ShippingCents;
        return new OrderTotals(subtotal, tax, shipping);
    }
}
