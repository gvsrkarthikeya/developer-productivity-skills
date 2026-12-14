# orders-service

A small multi-tenant orders API built with Express. Orders are kept in memory.

## API

`GET /orders` lists a tenant's orders.

| Query parameter | Meaning |
| --- | --- |
| `status` | Optional. `open` or `closed`, case-insensitive. |
| `page` | Optional. 1-based page number. Default 1. |
| `pageSize` | Optional. Items per page. Default 20. |

Send the tenant in the `x-tenant` header. All requests need the `x-api-key`
header, which must match `ORDERS_API_KEY`.

## Running

```
npm start
```
