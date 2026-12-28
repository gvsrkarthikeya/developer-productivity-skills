# c-inventory

A small C11 library and command-line tool that keep the stock list of a
workshop store: load stock from a CSV file, print a report, and list the
items that need reordering.

## Layout

- `include/inventory.h`: the public API of the library.
- `src/inventory.c`: the item list (add, find, adjust, low-stock query).
- `src/csv_import.c`: loads stock from CSV.
- `src/report.c`: prints the stock table with a configurable set of columns.
- `src/reorder.c`: how many units to order for an item.
- `src/cli.c`: the `inv-cli` tool.
- `tests/`: unit tests for the library (`check.h` is a tiny assertion helper).
- `config/inventory.conf`: settings read by `inv-cli`.
- `data/stock.csv`: sample stock.

## Build and test

Needs a C11 compiler (clang or gcc) and make.

```sh
make          # builds build/libinventory.a and build/inv-cli
make test     # builds and runs the unit tests
make clean
```

## Usage

```sh
build/inv-cli report data/stock.csv
build/inv-cli low data/stock.csv
build/inv-cli -c other.conf report data/stock.csv
```

`report` prints the columns listed in `report_columns`. `low` lists the
items at or below `low_stock_threshold` with the number of units to order.

## CSV format

One header line, then one item per line:

```
sku,name,qty,price_cents
HW-NUT-M6,Hex nut M6,410,6
```

- `sku`: 1 to 12 characters, unique.
- `name`: up to 31 characters, no commas.
- `qty`: units on hand, 0 or more.
- `price_cents`: unit price in cents.

## Settings

`config/inventory.conf` holds `key = value` lines:

- `low_stock_threshold`, `reorder_target`, `pack_size`, `max_order`: the
  reorder policy used by `inv-cli low`.
- `report_columns`: comma-separated columns for `inv-cli report`
  (`sku`, `name`, `qty`, `price_cents`).
- `sync_url`, `sync_token`: used by the nightly stock-sync job, which is not
  part of this repository.
