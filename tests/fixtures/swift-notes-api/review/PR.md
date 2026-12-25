# Note previews

The web app wants to show a formatted preview of a note next to the editor,
with web addresses turned into links, without rendering on the client.

## Changes

- `GET /notes/{id}/preview` (needs `X-Api-Key`) returns
  `{"id", "revision", "html", "links"}`: each line of the note becomes a
  `<p>`, HTML characters are escaped and `http://` and `https://` addresses
  become links. `?lines=N` (1 to 200, default 20) limits the number of lines.
- New `Sources/NotesAPI/Previews.swift`:
  - `LineFormatter` formats one line and reports each link it finds through
    its `onLink` callback.
  - `PreviewRenderer` renders a note and collects the links.
  - `PreviewCache` keeps the last preview of each note and line count, so a
    note is only rendered again after it changes (its revision goes up). One
    cache is shared by all requests.
- `configure` registers the new routes.

## Testing

- Added `PreviewTests` (links, escaping, `?lines=`, unknown note).
- `swift test` passes.
