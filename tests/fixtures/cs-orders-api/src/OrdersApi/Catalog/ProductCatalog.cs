using System.Text.Json.Serialization;

namespace OrdersApi.Catalog;

public sealed record Product(
    [property: JsonPropertyName("sku")] string Sku,
    [property: JsonPropertyName("name")] string Name,
    [property: JsonPropertyName("price_cents")] int PriceCents,
    [property: JsonPropertyName("weight_grams")] int WeightGrams,
    [property: JsonIgnore] int InitialStock);

public sealed class ProductCatalog
{
    private readonly Dictionary<string, Product> _products;

    public ProductCatalog(IEnumerable<Product> products)
    {
        _products = products.ToDictionary(p => p.Sku, StringComparer.OrdinalIgnoreCase);
    }

    public static ProductCatalog Default() => new(new[]
    {
        new Product("MUG-BLU", "Blue mug", 1250, 350, 40),
        new Product("TEA-EARL", "Earl Grey 100 g", 695, 120, 25),
        new Product("SPOON-6", "Tea spoons, set of 6", 899, 180, 12),
        new Product("KETTLE-1L", "Kettle 1 l", 3999, 1400, 5),
    });

    public IReadOnlyCollection<Product> All => _products.Values;

    public Product? Find(string sku) =>
        _products.TryGetValue(sku, out var product) ? product : null;
}
