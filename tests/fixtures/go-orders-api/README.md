# go-orders-api

A small HTTP service for a bakery's click-and-collect orders, written in Go
with the standard library only. Customers order from a fixed menu and can ask
for a pickup slot; the till prints a receipt for each order.

## Layout

- `go.mod`: the module `example.com/orders`.
- `cmd/ordersd/main.go`: loads the settings and starts the HTTP server.
- `internal/api/`: the HTTP handlers and the API key check.
- `internal/orders/`: the menu, the order types, the pickup slot book and the
  order service (orders are kept in memory).
- `internal/pricing/`: subtotal, multi-buy discount, packaging and VAT.
- `internal/config/`: reads the settings file.
- `receipt/`: the client the till uses to fetch an order and print a receipt.
- `config/orders.json`: settings.

## Build and test

Needs Go 1.23 or later.

```sh
go test ./...
go run ./cmd/ordersd -config config/orders.json
```

## Endpoints

- `GET /menu`: the menu.
- `POST /orders`: place an order (needs `X-Api-Key`).
- `GET /orders/{id}`: one order.
- `POST /orders/{id}/collect`: mark an order as collected (needs `X-Api-Key`).

Example order:

```json
{ "customer": "Ada", "pickup_slot": "08:30", "lines": [ { "item": "CROISSANT", "qty": 2 } ] }
```

## Settings

- `listen`: the address to listen on.
- `api_key`: the key clients send in `X-Api-Key`.
- `slot_capacity`: how many items the kitchen can prepare for one pickup slot.

Amounts are whole pence (the `_cents` fields). Orders and slot bookings reset when the service restarts.
