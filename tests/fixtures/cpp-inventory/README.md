# inventory

A small C++17 stock library and the `inv-cli` tool used by the warehouse team.

## Layout

| Path | What it is |
|---|---|
| `include/inventory.hpp` | Public API: `Inventory`, `Item`, `InventoryError`, `LotTracker`, `Lot`, `Date`, `ReorderPolicy`, CSV loaders |
| `src/inventory.cpp` | `Inventory` and `InventoryError` |
| `src/lots.cpp` | `Date` and `LotTracker` (perishable stock batches) |
| `src/csv.cpp` | `load_stock` and `load_lots` |
| `src/report.hpp`, `src/report.cpp` | Report columns and `write_report` |
| `src/metrics.hpp` | Stock figures for any store type (header-only templates) |
| `src/reorder.cpp` | `reorder_quantity` |
| `src/main.cpp` | `inv-cli` |
| `tests/` | GoogleTest unit tests |
| `config/inventory.conf` | `inv-cli` settings |
| `data/` | Sample stock and lot files |

## Build and test

Needs CMake 3.16+ and a C++17 compiler. The first configure downloads GoogleTest 1.17.0.

```sh
cmake -S . -B build
cmake --build build
ctest --test-dir build --output-on-failure
```

Configure with `-DINVENTORY_BUILD_TESTS=OFF` to build only the library and `inv-cli`.

## inv-cli

Run from this directory (the default config path is `config/inventory.conf`; use `-c FILE` for another).

```sh
build/inv-cli report data/stock.csv          # table with the report_columns
build/inv-cli low data/stock.csv             # low stock and how much to order
build/inv-cli total data/stock.csv DRL-18V SAW-HAND
build/inv-cli lots data/lots.csv 2026-03-01  # drop lots that expired before the date
```

Report columns: `sku`, `name`, `on_hand` (quantity), `reserved`, `available` (quantity minus reserved) and `value_cents` (available times price).

## File formats

- Stock CSV: `sku,name,quantity,reserved,price_cents`, one header line.
- Lots CSV: `sku,lot,quantity,expires`, dates as `YYYY-MM-DD`, one header line. A lot expiring on the given date is kept.

## Settings

`low_stock_threshold`, `report_columns`, and the reorder policy (`reorder_point`, `reorder_target`, `reorder_pack_size`, `reorder_max_order`; 0 means no limit). `sync_url` and `sync_token` are read by the nightly stock-sync job, not by `inv-cli`.
