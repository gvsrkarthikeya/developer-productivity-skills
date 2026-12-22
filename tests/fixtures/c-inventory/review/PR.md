# Add inv_remove for discontinued SKUs

Purchasing wants to drop discontinued items from the stock list instead of
keeping them at zero quantity.

## Changes

- New `inv_remove(inv, sku)` unlinks the item and frees it. It returns
  `INV_ENOTFOUND` when the SKU is not in the inventory.
- Removed items go into a small removal log that keeps the SKU and its last
  price, so the pricing desk can look up the old price with
  `inv_removed_price` if a SKU comes back.
- `inv_destroy` frees the removal log.
- The `inv_find` comment now says the item pointer is invalid after the
  item is removed.

## Testing

- Added a test for removing a SKU that is not present.
- `make test` passes.
