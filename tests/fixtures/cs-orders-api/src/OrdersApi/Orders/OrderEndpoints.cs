using OrdersApi.Auth;
using OrdersApi.Catalog;
using OrdersApi.Export;

namespace OrdersApi.Orders;

public static class OrderEndpoints
{
    public const int MaxLines = 50;

    public static IEndpointRouteBuilder MapOrderEndpoints(this IEndpointRouteBuilder app)
    {
        var orders = app.MapGroup("/orders");

        orders.MapPost("/", (NewOrder request, ProductCatalog catalog, OrderService service) =>
        {
            var errors = Validate(request, catalog);
            if (errors.Count > 0)
            {
                return Results.ValidationProblem(errors);
            }
            var order = service.Place(request.CustomerId!.Trim(), request.Lines!);
            return Results.Created($"/orders/{order.Id}", order);
        }).AddEndpointFilter<ApiKeyFilter>();

        orders.MapGet("/", (string? customer_id, IOrderStore store) =>
            Results.Ok(store.List(customer_id)));

        orders.MapGet("/{id}", (string id, IOrderStore store) =>
            store.Get(id) is { } order ? Results.Ok(order) : Results.NotFound());

        orders.MapGet("/export", async (HttpContext http, IOrderStore store, CsvExporter exporter) =>
        {
            http.Response.ContentType = "text/csv; charset=utf-8";
            await using var writer = new StreamWriter(http.Response.Body);
            await exporter.WriteAsync(writer, store.List());
        }).AddEndpointFilter<ApiKeyFilter>();

        return app;
    }

    private static Dictionary<string, string[]> Validate(NewOrder request, ProductCatalog catalog)
    {
        var errors = new Dictionary<string, string[]>();
        if (string.IsNullOrWhiteSpace(request.CustomerId))
        {
            errors["customer_id"] = new[] { "customer_id is required." };
        }
        if (request.Lines is null || request.Lines.Count == 0)
        {
            errors["lines"] = new[] { "At least one line is required." };
            return errors;
        }
        if (request.Lines.Count > MaxLines)
        {
            errors["lines"] = new[] { $"At most {MaxLines} lines are allowed." };
        }
        for (var i = 0; i < request.Lines.Count; i++)
        {
            var line = request.Lines[i];
            if (line is null || catalog.Find(line.Sku ?? "") is null)
            {
                errors[$"lines[{i}].sku"] = new[] { "Unknown SKU." };
            }
            else if (line.Quantity < 1 || line.Quantity > 1000)
            {
                errors[$"lines[{i}].quantity"] = new[] { "Quantity must be between 1 and 1000." };
            }
        }
        return errors;
    }
}
