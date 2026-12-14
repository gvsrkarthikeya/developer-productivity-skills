# Add discount codes to checkout

Customers can now enter a discount code at checkout.

- A code has a fixed amount that is taken off the subtotal.
- The discount is applied before tax.
- Codes expire: a code is only valid until its `expires_at` date.
- An unknown code is rejected with a 400 response.
- The payment settings now live in `shop/config.py`.

Tested with `tests/test_checkout.py`.
