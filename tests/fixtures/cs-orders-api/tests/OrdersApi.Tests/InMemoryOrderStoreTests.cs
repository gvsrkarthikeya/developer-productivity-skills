using OrdersApi.Catalog;
using OrdersApi.Orders;
using Xunit;

namespace OrdersApi.Tests;

public class InMemoryOrderStoreTests
{
    private static Order NewOrder(string id, params OrderLine[] lines) => new()
    {
        Id = id,
        CustomerId = "C-1",
        Lines = lines,
    };

    [Fact]
    public async Task Saving_reserves_stock()
    {
        var store = new InMemoryOrderStore(ProductCatalog.Default());

        await store.SaveAsync(NewOrder("ORD-1", new OrderLine("MUG-BLU", 3), new OrderLine("mug-blu", 2)));

        Assert.Equal(35, store.Available("MUG-BLU"));
        Assert.NotNull(store.Get("ORD-1"));
    }

    [Fact]
    public async Task An_order_over_the_stock_is_not_saved()
    {
        var store = new InMemoryOrderStore(ProductCatalog.Default());

        await Assert.ThrowsAsync<OutOfStockException>(() =>
            store.SaveAsync(NewOrder("ORD-1", new OrderLine("TEA-EARL", 1), new OrderLine("KETTLE-1L", 6))));

        Assert.Null(store.Get("ORD-1"));
        Assert.Equal(25, store.Available("TEA-EARL"));
        Assert.Equal(5, store.Available("KETTLE-1L"));
    }

    [Fact]
    public async Task Orders_are_listed_in_id_order()
    {
        var store = new InMemoryOrderStore(ProductCatalog.Default());
        await store.SaveAsync(NewOrder("ORD-2", new OrderLine("SPOON-6", 1)));
        await store.SaveAsync(NewOrder("ORD-1", new OrderLine("SPOON-6", 1)));

        Assert.Equal(new[] { "ORD-1", "ORD-2" }, store.List().Select(o => o.Id));
    }
}
