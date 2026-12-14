# cart-service

A tiny in-memory shopping cart module. Each customer has their own cart.

```
add_for_customer(customer_id, sku, qty)   # add an item to that customer's cart
total(cart)                               # sum of price * qty, rounded to 2 places
```

Run the tests with `pytest`.
