# prices

A small price service. `GET /price?sku=A1` returns a price, and
`POST /price?sku=A1&price=12` updates it. Reads go through a short-lived cache.
