# Add low-stock alerts

The operations team wants a daily digest of items that are running low,
instead of someone running `inv-cli low` by hand every morning.

## Changes

- New `StockWatcher` in `src/alerts.hpp` / `src/alerts.cpp`. It owns a list of
  `StockListener`s and, on `check(inventory, threshold)`, tells each of them
  about every item at or below the threshold (using `Inventory::low_stock`).
  `add` returns the listener so callers can keep using it after handing it
  over.
- New `AlertLog`, both an `AlertChannel` and a `StockListener`, which keeps the
  alert text in memory. The digest job reads `messages()` and uses
  `headline()` as the mail subject ("ops: 2 low-stock alerts").
- `AlertChannel` is the interface the chat and pager senders will implement
  in a follow-up PR.
- README layout table updated.

No change to `inv-cli` yet; the digest job will be wired up separately.

## Testing

- Added `tests/test_alerts.cpp`: notifications for low items, null listener
  rejected, alert text format.
- `ctest --test-dir build` passes (25 tests).
