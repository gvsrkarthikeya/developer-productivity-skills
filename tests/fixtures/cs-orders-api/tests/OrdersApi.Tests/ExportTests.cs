using System.Net;
using System.Net.Http.Json;
using Microsoft.AspNetCore.Mvc.Testing;
using OrdersApi.Export;
using OrdersApi.Orders;
using Xunit;

namespace OrdersApi.Tests;

public class ExportTests
{
    private static Order Sample(string id, string customer) => new()
    {
        Id = id,
        CustomerId = customer,
        Lines = new[] { new OrderLine("MUG-BLU", 1) },
        TotalCents = 1851,
        CreatedAt = new DateTimeOffset(2026, 3, 2, 9, 30, 0, TimeSpan.Zero),
    };

    [Fact]
    public async Task Writes_the_configured_columns()
    {
        var exporter = new CsvExporter(new[] { "Id", "CustomerId", "TotalCents", "CreatedAt" });
        var writer = new StringWriter();

        await exporter.WriteAsync(writer, new[] { Sample("ORD-000001", "C-1001") });

        Assert.Equal(
            "Id,CustomerId,TotalCents,CreatedAt\nORD-000001,C-1001,1851,2026-03-02T09:30:00Z\n",
            writer.ToString().Replace("\r\n", "\n"));
    }

    [Fact]
    public async Task Quotes_values_that_contain_commas()
    {
        var exporter = new CsvExporter(new[] { "CustomerId" });
        var writer = new StringWriter();

        await exporter.WriteAsync(writer, new[] { Sample("ORD-000002", "Smith, J") });

        Assert.EndsWith("\"Smith, J\"", writer.ToString().TrimEnd());
    }

    [Fact]
    public void Unknown_column_is_rejected()
    {
        Assert.Throws<ArgumentException>(() => new CsvExporter(new[] { "Id", "Colour" }));
    }

    [Fact]
    public async Task Export_endpoint_uses_the_settings()
    {
        await using var factory = new WebApplicationFactory<Program>();
        var client = TestClients.Authorized(factory);
        await client.PostAsJsonAsync("/orders", new
        {
            customer_id = "C-3003",
            lines = new[] { new { sku = "KETTLE-1L", quantity = 1 } },
        });

        var response = await client.GetAsync("/orders/export");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var lines = (await response.Content.ReadAsStringAsync()).Split('\n', StringSplitOptions.RemoveEmptyEntries);
        Assert.Equal("Id,CustomerId,TotalCents,CreatedAt", lines[0].TrimEnd('\r'));
        Assert.StartsWith("ORD-000001,C-3003,", lines[1]);
    }
}
