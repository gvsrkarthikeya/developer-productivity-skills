# Add DELETE /notes/:id

Lets a signed-in user delete a note.

- The route is registered behind `requireUser`, so only signed-in users reach it.
- A user may only delete their own notes.
- The response is 200 with `{ deleted: <id> }` once the note is gone, or 404 if
  there is no such note.
- If the notes file cannot be written, the request should fail so the client can
  retry.

Tests: added a 404 test in `test/routes.test.js`.
