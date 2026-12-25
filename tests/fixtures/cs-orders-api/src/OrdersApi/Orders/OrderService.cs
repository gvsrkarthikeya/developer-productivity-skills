using OrdersApi.Catalog;
using OrdersApi.Pricing;

namespace OrdersApi.Orders;

public sealed class OrderService
{
    private readonly IOrderStore _store;
    private readonly ProductCatalog _catalog;
    private readonly PriceCalculator _pricing;
    private readonly TimeProvider _clock;
    private readonly ILogger<OrderService> _logger;
    private int _sequence;

    public OrderService(IOrderStore store, ProductCatalog catalog, PriceCalculator pricing,
        TimeProvider clock, ILogger<OrderService> logger)
    {
        _store = store;
        _catalog = catalog;
        _pricing = pricing;
        _clock = clock;
        _logger = logger;
    }

    public Order Place(string customerId, IReadOnlyList<OrderLine> lines)
    {
        var priced = lines.Select(l => (_catalog.Find(l.Sku)?.PriceCents ?? 0, l.Quantity));
        var totals = _pricing.Calculate(priced);
        var order = new Order
        {
            Id = $"ORD-{Interlocked.Increment(ref _sequence):D6}",
            CustomerId = customerId,
            Lines = lines,
            SubtotalCents = totals.SubtotalCents,
            TaxCents = totals.TaxCents,
            ShippingCents = totals.ShippingCents,
            TotalCents = totals.TotalCents,
            CreatedAt = _clock.GetUtcNow(),
        };

        Persist(order);
        return order;
    }

    private async void Persist(Order order)
    {
        try
        {
            await _store.SaveAsync(order);
            _logger.LogInformation("Order {OrderId} saved for {CustomerId}", order.Id, order.CustomerId);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Saving order {OrderId} failed", order.Id);
        }
    }
}
