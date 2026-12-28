# Room day view and booking reminders

The front desk wants to see what is booked in a room on a given day, and
organizers keep forgetting their bookings, so we want to remind them the day
before.

## Changes

- `GET /rooms/{code}/bookings?date=YYYY-MM-DD` lists the bookings of a room
  on one day (needs `X-Api-Key`). An invalid date gives 400.
- New `src/main/kotlin/bookings/Reminders.kt`: `ReminderService` finds the
  bookings that start in the next 24 hours and sends each organizer a
  reminder through a `ReminderGateway`, one coroutine per reminder so a slow
  gateway does not hold up the others. A booking is reminded only once.
- `POST /reminders/run` (needs `X-Api-Key`) runs the reminders now and
  returns `{"due": n, "sent": m}`; ops will call it from a scheduler.
- For now the gateway writes the reminder to the log (`LogGateway`); the mail
  gateway follows in a later change.
- The reminder text comes from `src/main/resources/reminder.txt`.

## Testing

- Added `RemindersTest` and a test for the day view.
- `gradle test` passes.
