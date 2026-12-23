# Ticket search and requester history

Agents asked for a way to find a ticket without scrolling the whole list,
and the account managers want to see everything one customer has asked for.

## Changes

- `GET /tickets/search?q=...` finds tickets whose title or body contains the
  text (at least 2 characters), optionally limited to one `status`. An
  unknown status gives 400.
- `GET /requesters/{email}/tickets` lists a requester's tickets, newest
  first. An invalid email gives 400.
- `TicketRepository::search()` and `TicketRepository::byRequester()` run the
  queries; both return at most `page_size` tickets and skip deleted ones.
- README lists the new endpoints.

Both endpoints need the API key like the other `/tickets` endpoints.

## Testing

- Added `testSearchesTitlesAndBodies` and `testListsTheTicketsOfARequester`
  to `RoutesTest`.
- `composer test` passes (14 tests).
