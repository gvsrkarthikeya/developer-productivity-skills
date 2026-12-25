using OrdersApi.Catalog;
using OrdersApi.Export;
using OrdersApi.Orders;
using OrdersApi.Pricing;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddSingleton(ProductCatalog.Default());
builder.Services.AddSingleton<IOrderStore, InMemoryOrderStore>();
builder.Services.AddSingleton(TimeProvider.System);
builder.Services.AddSingleton(
    builder.Configuration.GetSection("Pricing").Get<PricingOptions>() ?? new PricingOptions());
builder.Services.AddSingleton<PriceCalculator>();
builder.Services.AddSingleton<OrderService>();
builder.Services.AddSingleton(sp => new CsvExporter(
    (sp.GetRequiredService<IConfiguration>()["Export:Columns"] ?? "").Split(',')));

var app = builder.Build();

app.MapGet("/products", (ProductCatalog catalog) =>
    Results.Ok(catalog.All.OrderBy(p => p.Sku, StringComparer.Ordinal)));

app.MapOrderEndpoints();

app.Run();

public partial class Program { }
