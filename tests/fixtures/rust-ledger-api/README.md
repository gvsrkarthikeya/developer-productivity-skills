# rust-ledger-api

A small HTTP service that keeps customer accounts for a savings club, written
in Rust with axum and tokio. Members open an account, pay money in and take
money out; every account keeps a minimum balance and each withdrawal has a
maximum amount.

## Layout

- `Cargo.toml`, `Cargo.lock`: the crate `ledger-api` (library `ledger_api`,
  binary `ledgerd`).
- `src/main.rs`: loads the settings and starts the HTTP server.
- `src/api.rs`: the routes, the API key check, the request and response
  types and the error responses.
- `src/ledger.rs`: accounts, deposits, withdrawals and the entry history
  (kept in memory).
- `src/money.rs`: reads amounts such as `12.34` and formats cents.
- `src/config.rs`: reads the settings file.
- `config/ledger.json`: settings.

## Build and test

Needs Rust 1.80 or later.

```sh
cargo test
cargo run --release -- config/ledger.json
```

## Endpoints

- `GET /limits`: the withdrawal limit and the minimum balance.
- `POST /accounts`: open an account (needs `X-Api-Key`).
- `GET /accounts/{id}`: one account (needs `X-Api-Key`).
- `POST /accounts/{id}/deposits`: pay money in (needs `X-Api-Key`).
- `POST /accounts/{id}/withdrawals`: take money out (needs `X-Api-Key`).

Example deposit:

```json
{ "amount": "120.50" }
```

## Settings

- `listen`: the address to listen on (default `127.0.0.1:8085`).
- `api_key`: the key clients send in `X-Api-Key`.
- `min_balance_cents`: the balance every account must keep (default 0).
- `max_withdrawal_cents`: the largest single withdrawal (default 100000).

Amounts are sent as strings with up to two decimals and stored as whole cents.
Accounts reset when the service restarts.
