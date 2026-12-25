# Add a shipping quote endpoint

The checkout page wants to show a shipping price before the customer places
an order. ParcelHub, our carrier, prices parcels by weight and postcode.

## Changes

- New `POST /shipping/quote` endpoint. It takes a postcode and the basket
  lines, adds up the weight from the catalog and asks the carrier's rates API
  for a price.
- New `ShippingQuoteService` in `src/OrdersApi/Shipping/ShippingQuotes.cs`,
  registered as a scoped service.
- New setting `Carrier:BaseUrl` in `appsettings.json`.
- Responses and streams are disposed with `using` declarations.

## Testing

- Added tests for incomplete quote requests (missing postcode, no lines).
- `dotnet test` passes.
