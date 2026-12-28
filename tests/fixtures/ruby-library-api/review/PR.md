# Member self-service details and loan reminders

Members asked to keep their own contact details up to date at the
self-service kiosk, and the front desk wants a list of people to remind
before their loans fall due.

## Changes

- `PATCH /members/{id}` changes a member's `name`, `email`, `phone` and
  `preferences`. The name and email are checked like on registration.
- Members get `preferences`. For now the only one is `reminder_channel`
  (`email`, `sms` or `none`; `email` when not set). `Member` reads
  preferences like attributes, so new preferences need no code.
- `GET /reminders?days=3` lists members whose next open loan is due within
  `days` days, with the channel and the address (email or phone) to use.
  Members who chose `none` are left out.
- Member JSON now includes `preferences`.
- README lists the new endpoints.

## Testing

- Added `spec/members_spec.rb` (4 examples) and updated the member JSON in
  `spec/routes_spec.rb`.
- `bundle exec rspec` passes (22 examples).
