# php-tickets-api

A small HTTP API for the support desk's tickets, written in PHP with Slim 4
and PDO SQLite. Agents create, list, update and delete tickets, and can share
a read-only page of a ticket with the customer through a public link.

## Layout

- `composer.json`, `composer.lock`: dependencies (Slim 4, slim/psr7,
  PHPUnit 11) and the `Tickets\` autoloader.
- `public/index.php`: front controller; reads the settings and runs the app.
- `src/Api.php`: builds the Slim app, the routes and the API key middleware.
- `src/TicketController.php`: the route handlers.
- `src/TicketRepository.php`: the `tickets` table (PDO).
- `src/Database.php`: opens the SQLite database and creates the table.
- `src/TicketValidator.php`: checks the body of a new ticket.
- `src/TicketView.php`: the JSON shape of a ticket and the HTML page.
- `src/ShareLinks.php`: public share links.
- `src/Json.php`: JSON responses.
- `src/Config.php`: reads the settings file.
- `templates/shared-ticket.php`: the page behind a share link.
- `tests/`: PHPUnit tests.
- `config/tickets.json`: settings.

## Build and test

Needs PHP 8.2 or later with pdo_sqlite, and Composer.

```sh
composer install
composer test
php -S 127.0.0.1:8087 -t public
```

## Endpoints

All `/tickets` endpoints need the `X-Api-Key` header.

- `GET /health`: liveness check.
- `GET /tickets?status=open&limit=20`: tickets in id order.
- `POST /tickets`: create a ticket.
- `GET /tickets/{id}`: one ticket.
- `PATCH /tickets/{id}`: change the status (`{"status": "solved"}`).
- `DELETE /tickets/{id}`: delete a ticket.
- `POST /tickets/{id}/share`: create a public link for the customer.
- `DELETE /tickets/{id}/share`: turn the public link off.
- `GET /shared/tickets/{id}?token=...`: the public page (no API key).

Example ticket:

```json
{ "title": "Printer offline", "body": "Second floor.", "priority": "high", "requester": "ada@example.com", "tags": ["printer"] }
```

`priority` is `low`, `normal` (default), `high` or `urgent`. A ticket's
status is `open`, `pending`, `solved` or `closed`.

## Settings

- `api_key`: the key clients send in `X-Api-Key` (at least 16 characters).
- `database`: the SQLite file, relative to the project root.
- `public_url`: the base URL used in share links.
- `page_size`: the largest `limit` for lists (default 50).

`TICKETS_CONFIG` points to another settings file.
