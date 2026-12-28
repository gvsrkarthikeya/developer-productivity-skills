# Kitchen counts and end-of-day export

The kitchen wants to see how many of each item have been ordered today, and
the manager wants a file per station at closing time to plan tomorrow's bake.

## Changes

- `GET /kitchen/counts` returns the number of each item ordered since the day
  was last closed (needs `X-Api-Key`).
- `POST /kitchen/close-day` writes `<date>-<station>.csv` for the oven, bar and
  counter into the export directory and starts counting from zero. The body
  `{"date": "YYYY-MM-DD"}` is optional and defaults to today.
- Counts are kept on the `Server` and updated when an order is placed.
- New setting `export_dir` (default `exports`).
- Each station file is closed when the export finishes, and a close error is
  reported.

## Testing

- Added tests for the counts and for the close-day export.
- `go test ./...` and `go vet ./...` pass.
