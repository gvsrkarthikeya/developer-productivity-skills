# ruby-library-api

A small HTTP API for a lending library, written in Ruby with Sinatra.
Librarians register members and items, lend items, take them back and
charge a fine when an item comes back after its due date. Records are kept
in memory.

## Layout

- `Gemfile`, `Gemfile.lock`: dependencies (Sinatra 4, rackup and WEBrick;
  RSpec and rack-test for the tests).
- `config.ru`: reads the settings and runs the app.
- `lib/library.rb`: loads the code and builds the app (`Library.app`).
- `lib/library/app.rb`: the Sinatra app, JSON helpers, the API key check and
  error handlers.
- `lib/library/routes/`: the routes for members, items, loans and reports.
- `lib/library/config.rb`: reads the settings file.
- `lib/library/member.rb`, `item.rb`, `loan.rb`: the records.
- `lib/library/store.rb`: in-memory storage.
- `lib/library/lending.rb`: borrowing and returning.
- `lib/library/fines.rb`: fines for late returns.
- `lib/library/loan_summary.rb`: a loan with its item and member.
- `lib/library/overdue_report.rb`: the overdue report.
- `lib/library/isbn.rb`: ISBN-10 and ISBN-13 numbers.
- `config/library.json`: settings.
- `config/report.yml`: the columns of the overdue report.
- `spec/`: RSpec tests.

## Build and test

Needs Ruby 3.2 or later and Bundler.

```sh
bundle install
bundle exec rspec
bundle exec rackup -p 9292
```

## Endpoints

Every endpoint except `GET /health` needs the `X-Api-Key` header. Request
bodies are JSON.

- `GET /health`: liveness check.
- `POST /members`: register a member (`name`, `email`, optional `phone`).
- `GET /members/{id}`: one member.
- `GET /members/{id}/loans`: the member's open loans.
- `GET /items`, `POST /items`, `GET /items/{id}`: the catalogue. An item has
  a `title`, an `author`, a `kind` (`book`, `dvd` or `magazine`) and an
  optional `isbn`.
- `POST /loans`: lend an item (`member_id`, `item_id`).
- `GET /loans/{id}`: one loan.
- `POST /loans/{id}/return`: take an item back; any fine is added to the
  member's balance.
- `GET /reports/overdue`: open loans past their due date.

## Settings

- `api_key`: the key clients send in `X-Api-Key` (at least 16 characters).
- `loan_days`: length of a loan (default 21).
- `max_loans`: open loans per member (default 5; staff may have 20).
- `fines.per_day_cents`: the fine per day late for each item kind.
- `fines.cap_cents`: the largest fine for one loan (default 2000).

`LIBRARY_CONFIG` points to another settings file.
