# kotlin-bookings-api

A small HTTP service for booking meeting rooms, written in Kotlin with Ktor
and kotlinx.serialization. Staff list the rooms, book a room for a time slot
on a weekday, look a booking up and cancel it. The room list comes from the
facilities team's existing Java code.

## Layout

- `settings.gradle.kts`, `build.gradle.kts`: the Gradle build (Kotlin JVM,
  JDK 21, application main class `bookings.ApplicationKt`).
- `src/main/kotlin/bookings/Application.kt`: loads the settings and starts
  the HTTP server (Ktor CIO engine).
- `src/main/kotlin/bookings/Routes.kt`: the routes, the API key check and the
  error responses.
- `src/main/kotlin/bookings/BookingService.kt`: bookings kept in memory,
  room capacity and overlap checks.
- `src/main/kotlin/bookings/Model.kt`: the JSON request and response types.
- `src/main/kotlin/bookings/TimeSlots.kt`: reads and checks the start time and
  length of a booking.
- `src/main/kotlin/bookings/Settings.kt`: reads the settings file.
- `src/main/java/bookings/directory/`: `RoomDirectory` and `Room`, the room
  list shared with other facilities tools.
- `src/test/kotlin/bookings/`: JUnit 5 tests (kotlin-test, Ktor test host).
- `config/bookings.json`: settings.

## Build and test

Needs JDK 21 and Gradle 9.

```sh
gradle test
gradle run --args="config/bookings.json"
```

## Endpoints

- `GET /rooms`: all rooms.
- `GET /rooms/{code}`: one room.
- `POST /bookings`: book a room (needs `X-Api-Key`).
- `GET /bookings/{id}`: one booking (needs `X-Api-Key`).
- `DELETE /bookings/{id}`: cancel a booking (needs `X-Api-Key`).

Example booking:

```json
{ "room": "OAK-2", "start": "2026-03-02T09:00", "minutes": 90, "organizer": "Grace", "attendees": 6 }
```

`minutes` defaults to 60 and `attendees` to 1. Bookings start on a quarter
hour, last a multiple of 15 minutes and must fit within opening hours on a
weekday.

## Settings

- `host`, `port`: where to listen (default `127.0.0.1:8086`).
- `api_key`: the key clients send in `X-Api-Key`.
- `open_hour`, `close_hour`: opening hours (default 8 to 18).
- `max_minutes`: the longest booking (default 240).

Bookings reset when the service restarts.
