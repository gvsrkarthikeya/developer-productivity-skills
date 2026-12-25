using OrdersApi.Catalog;

namespace OrdersApi.Orders;

public interface IOrderStore
{
    Task SaveAsync(Order order, CancellationToken cancellationToken = default);
    Order? Get(string id);
    IReadOnlyList<Order> List(string? customerId = null);
    int Available(string sku);
}

public sealed class OutOfStockException : Exception
{
    public OutOfStockException(string sku, int requested, int available)
        : base($"{sku}: {requested} requested, {available} available")
    {
        Sku = sku;
    }

    public string Sku { get; }
}

public sealed class InMemoryOrderStore : IOrderStore
{
    private readonly SemaphoreSlim _gate = new(1, 1);
    private readonly Dictionary<string, Order> _orders = new();
    private readonly Dictionary<string, int> _stock;

    public InMemoryOrderStore(ProductCatalog catalog)
    {
        _stock = catalog.All.ToDictionary(p => p.Sku, p => p.InitialStock, StringComparer.OrdinalIgnoreCase);
    }

    public async Task SaveAsync(Order order, CancellationToken cancellationToken = default)
    {
        await _gate.WaitAsync(cancellationToken);
        try
        {
            var wanted = order.Lines
                .GroupBy(l => l.Sku, StringComparer.OrdinalIgnoreCase)
                .Select(g => (Sku: g.Key, Quantity: g.Sum(l => l.Quantity)))
                .ToList();
            foreach (var (sku, quantity) in wanted)
            {
                var available = _stock.GetValueOrDefault(sku);
                if (quantity > available)
                {
                    throw new OutOfStockException(sku, quantity, available);
                }
            }
            lock (_orders)
            {
                foreach (var (sku, quantity) in wanted)
                {
                    _stock[sku] -= quantity;
                }
                _orders[order.Id] = order;
            }
        }
        finally
        {
            _gate.Release();
        }
    }

    public Order? Get(string id)
    {
        lock (_orders)
        {
            return _orders.GetValueOrDefault(id);
        }
    }

    public IReadOnlyList<Order> List(string? customerId = null)
    {
        lock (_orders)
        {
            return _orders.Values
                .Where(o => customerId is null || o.CustomerId == customerId)
                .OrderBy(o => o.Id, StringComparer.Ordinal)
                .ToList();
        }
    }

    public int Available(string sku)
    {
        lock (_orders)
        {
            return _stock.GetValueOrDefault(sku);
        }
    }
}
