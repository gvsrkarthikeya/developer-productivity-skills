using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc.Testing;
using Xunit;

namespace OrdersApi.Tests;

public class OrderEndpointTests : IClassFixture<WebApplicationFactory<Program>>
{
    private readonly WebApplicationFactory<Program> _factory;

    public OrderEndpointTests(WebApplicationFactory<Program> factory)
    {
        _factory = factory;
    }

    [Fact]
    public async Task Placed_order_can_be_read_back()
    {
        var client = TestClients.Authorized(_factory);
        var response = await client.PostAsJsonAsync("/orders", new
        {
            customer_id = "C-1001",
            lines = new[] { new { sku = "MUG-BLU", quantity = 2 }, new { sku = "TEA-EARL", quantity = 1 } },
        });

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var created = await response.Content.ReadFromJsonAsync<JsonElement>();
        var id = created.GetProperty("id").GetString();
        Assert.Equal($"/orders/{id}", response.Headers.Location?.OriginalString);

        var read = await client.GetFromJsonAsync<JsonElement>($"/orders/{id}");
        Assert.Equal("C-1001", read.GetProperty("customer_id").GetString());
        Assert.Equal(2, read.GetProperty("lines").GetArrayLength());
    }

    [Fact]
    public async Task Orders_can_be_listed_by_customer()
    {
        var client = TestClients.Authorized(_factory);
        await client.PostAsJsonAsync("/orders", new
        {
            customer_id = "C-2002",
            lines = new[] { new { sku = "SPOON-6", quantity = 1 } },
        });

        var list = await client.GetFromJsonAsync<JsonElement>("/orders?customer_id=C-2002");
        Assert.Equal(1, list.GetArrayLength());
        Assert.Equal("C-2002", list[0].GetProperty("customer_id").GetString());
    }

    [Fact]
    public async Task Posting_without_the_api_key_is_rejected()
    {
        var client = _factory.CreateClient();
        var response = await client.PostAsJsonAsync("/orders", new
        {
            customer_id = "C-1001",
            lines = new[] { new { sku = "MUG-BLU", quantity = 1 } },
        });

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Theory]
    [InlineData("""{"customer_id":"","lines":[{"sku":"MUG-BLU","quantity":1}]}""", "customer_id")]
    [InlineData("""{"customer_id":"C-1","lines":[]}""", "lines")]
    [InlineData("""{"customer_id":"C-1","lines":[{"sku":"NOPE","quantity":1}]}""", "lines[0].sku")]
    [InlineData("""{"customer_id":"C-1","lines":[{"sku":"MUG-BLU","quantity":0}]}""", "lines[0].quantity")]
    public async Task Invalid_orders_are_rejected(string body, string field)
    {
        var client = TestClients.Authorized(_factory);
        var response = await client.PostAsync("/orders",
            new StringContent(body, System.Text.Encoding.UTF8, "application/json"));

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        var problem = await response.Content.ReadFromJsonAsync<JsonElement>();
        Assert.True(problem.GetProperty("errors").TryGetProperty(field, out _));
    }

    [Fact]
    public async Task Unknown_order_is_not_found()
    {
        var client = _factory.CreateClient();
        var response = await client.GetAsync("/orders/ORD-999999");
        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Fact]
    public async Task Products_are_listed()
    {
        var client = _factory.CreateClient();
        var products = await client.GetFromJsonAsync<JsonElement>("/products");
        Assert.Equal(4, products.GetArrayLength());
        Assert.Equal("KETTLE-1L", products[0].GetProperty("sku").GetString());
    }
}
