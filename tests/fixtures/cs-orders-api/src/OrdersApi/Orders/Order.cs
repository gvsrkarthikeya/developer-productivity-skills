using System.Text.Json.Serialization;

namespace OrdersApi.Orders;

public sealed class Order
{
    [JsonPropertyName("id")]
    public required string Id { get; init; }

    [JsonPropertyName("customer_id")]
    public required string CustomerId { get; init; }

    [JsonPropertyName("lines")]
    public required IReadOnlyList<OrderLine> Lines { get; init; }

    [JsonPropertyName("subtotal_cents")]
    public int SubtotalCents { get; init; }

    [JsonPropertyName("tax_cents")]
    public int TaxCents { get; init; }

    [JsonPropertyName("shipping_cents")]
    public int ShippingCents { get; init; }

    [JsonPropertyName("total_cents")]
    public int TotalCents { get; init; }

    [JsonPropertyName("created_at")]
    public DateTimeOffset CreatedAt { get; init; }
}

public sealed record OrderLine(
    [property: JsonPropertyName("sku")] string Sku,
    [property: JsonPropertyName("quantity")] int Quantity);

public sealed record NewOrder(
    [property: JsonPropertyName("customer_id")] string? CustomerId,
    [property: JsonPropertyName("lines")] IReadOnlyList<OrderLine>? Lines);
