# Entry history and balance snapshots

Support staff want to see the latest movements on an account, and operations
want the balances written to disk regularly so they can be restored after a
crash.

## Changes

- `GET /accounts/{id}/entries` returns the most recent entries of an account,
  newest first (needs `X-Api-Key`). `?limit=N` sets how many; the default
  is 20.
- New module `src/snapshot.rs`: when `LEDGER_SNAPSHOT_DIR` is set, the
  service writes every account with its balance to
  `<dir>/ledger-snapshot.json` every `LEDGER_SNAPSHOT_SECS` seconds
  (default 60). An invalid `LEDGER_SNAPSHOT_SECS` stops the service at
  startup with a clear message.
- The snapshot loop runs next to the server in `main`.
- Enabled the tokio `fs` and `time` features.

## Testing

- Added tests for the entries endpoint and for writing a snapshot.
- `cargo test` passes.
