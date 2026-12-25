# cs-orders-api

A small ASP.NET Core minimal API (.NET 8) that takes orders for a tea shop:
customers place orders against a product catalog, stock is reserved when an
order is stored, and the back office can export orders as CSV.

## Layout

- `OrdersApi.sln`: the solution (API project and test project).
- `src/OrdersApi/Program.cs`: service registration and the `/products` endpoint.
- `src/OrdersApi/Orders/`: the order model, the `/orders` endpoints, the order
  service and the in-memory order store.
- `src/OrdersApi/Catalog/ProductCatalog.cs`: the products and their stock.
- `src/OrdersApi/Pricing/PriceCalculator.cs`: subtotal, bulk discount, tax and
  shipping for an order.
- `src/OrdersApi/Export/CsvExporter.cs`: writes orders as CSV with the columns
  listed in the settings.
- `src/OrdersApi/Auth/ApiKeyFilter.cs`: checks the `X-Api-Key` header.
- `src/OrdersApi/appsettings.json`: settings.
- `tests/OrdersApi.Tests/`: xUnit tests (endpoint tests use
  `WebApplicationFactory`).

## Build and test

Needs the .NET 8 SDK.

```sh
dotnet build OrdersApi.sln
dotnet test OrdersApi.sln
dotnet run --project src/OrdersApi
```

## Endpoints

- `GET /products`: the catalog.
- `POST /orders`: place an order (needs `X-Api-Key`).
- `GET /orders`, `GET /orders?customer_id=...`: list orders.
- `GET /orders/{id}`: one order.
- `GET /orders/export`: all orders as CSV (needs `X-Api-Key`).

Example order:

```json
{ "customer_id": "C-1001", "lines": [ { "sku": "MUG-BLU", "quantity": 2 } ] }
```

## Settings

- `Auth:ApiKey`: the key clients send in `X-Api-Key`.
- `Pricing`: bulk discount, tax rate and shipping.
- `Export:Columns`: comma-separated order properties for the CSV export.

Orders and stock are kept in memory, so they reset when the service restarts.
