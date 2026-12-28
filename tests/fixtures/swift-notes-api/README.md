# swift-notes-api

A small HTTP service for personal notes, written in Swift with Vapor 4. The
web app creates, edits, tags, pins and searches notes through it.

## Layout

- `Package.swift`, `Package.resolved`: the SwiftPM package (Swift tools 6.0,
  Swift 5 language mode, Vapor 4.122.4).
- `Sources/NotesText/`: text helpers with no dependencies: `Tags` (reads a
  tag list typed by a person) and `Excerpt` (one-line previews).
- `Sources/NotesCore/`: `Note` (the stored and returned note), `NoteStore`
  (an actor that keeps the notes in memory and saves them to the data file)
  and `Settings` (reads the settings file).
- `Sources/NotesAPI/`: the HTTP layer: `Configure.swift` (routes and the API
  key check), `NoteRoutes.swift` (create, read, update, delete, list) and
  `SearchRoutes.swift` (search).
- `Sources/NotesServer/main.swift`: loads the settings and the notes and
  starts the server.
- `Tests/NotesCoreTests/`, `Tests/NotesAPITests/`: XCTest tests (XCTVapor
  for the routes).
- `config/notes.json`: settings. `data/notes.json`: the saved notes.

## Build and test

Needs Swift 6.2.3 or later (the versions in `Package.resolved` need it).

```sh
swift build
swift test
swift run NotesServer serve
```

The server reads `config/notes.json`, or the file named by `NOTES_CONFIG`.

## Endpoints

- `GET /health`: `{"status": "ok"}`.
- `GET /notes`: all notes, pinned first. `?tag=` and `?pinned=true` filter.
- `POST /notes`: create a note.
- `GET /notes/{id}`, `PUT /notes/{id}`, `DELETE /notes/{id}`.
- `GET /notes/search?q=words`: notes that contain the words, best first.
  `?tag=` narrows the search and `?limit=` caps it (default 20, at most 50).

Every `/notes` endpoint needs the `X-Api-Key` header. Example note:

```json
{ "title": "Trip to Leeds", "body": "Book the 07:40 train.", "tags": "travel, #rail", "pinned": true }
```

`tags` is a comma or space separated list; `body` is the note text.

## Settings

- `host`, `port`: where to listen (default `127.0.0.1:8087`).
- `api_key`: the key clients send in `X-Api-Key`.
- `data_file`: where the notes are saved (optional; without it notes are only
  kept in memory).
