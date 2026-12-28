package bookings

import bookings.directory.RoomDirectory
import io.ktor.http.HttpStatusCode
import io.ktor.serialization.kotlinx.json.json
import io.ktor.server.application.Application
import io.ktor.server.application.ApplicationCall
import io.ktor.server.application.install
import io.ktor.server.application.log
import io.ktor.server.plugins.BadRequestException
import io.ktor.server.plugins.ContentTransformationException
import io.ktor.server.plugins.contentnegotiation.ContentNegotiation
import io.ktor.server.plugins.statuspages.StatusPages
import io.ktor.server.request.receive
import io.ktor.server.response.header
import io.ktor.server.response.respond
import io.ktor.server.routing.delete
import io.ktor.server.routing.get
import io.ktor.server.routing.post
import io.ktor.server.routing.route
import io.ktor.server.routing.routing
import kotlinx.serialization.json.Json

val ApiJson = Json {
    ignoreUnknownKeys = true
}

private val roomCodePattern = Regex("""\s*[A-Za-z]+-\d+\s*""")

fun Application.bookingsModule(
    settings: Settings,
    directory: RoomDirectory = RoomDirectory.standard(),
    service: BookingService = BookingService(directory, settings),
) {
    install(ContentNegotiation) {
        json(ApiJson)
    }
    install(StatusPages) {
        exception<BadRequestException> { call, _ ->
            call.respond(HttpStatusCode.BadRequest, ErrorBody("malformed JSON body"))
        }
        exception<ContentTransformationException> { call, _ ->
            call.respond(HttpStatusCode.UnsupportedMediaType, ErrorBody("expected Content-Type application/json"))
        }
        exception<Throwable> { call, cause ->
            call.application.log.error("request failed: ${call.request.local.uri}", cause)
            call.respond(HttpStatusCode.InternalServerError, ErrorBody("internal error"))
        }
    }

    routing {
        get("/rooms") {
            call.respond(directory.all().map { it.toView() })
        }

        get("/rooms/{code}") {
            val code = call.parameters["code"].orEmpty()
            val room = directory.find(code)
                ?: return@get call.respond(HttpStatusCode.NotFound, ErrorBody("room not found"))
            call.respond(room.toView())
        }

        route("/bookings") {
            post {
                if (!call.authorized(settings)) return@post
                val request = call.receive<NewBooking>()
                if (!roomCodePattern.matches(request.roomCode)) {
                    return@post call.respond(HttpStatusCode.BadRequest, ErrorBody("invalid booking", "room must look like OAK-1"))
                }
                when (val result = service.book(request)) {
                    is BookingResult.Created -> {
                        call.response.header("Location", "/bookings/${result.booking.id}")
                        call.respond(HttpStatusCode.Created, result.booking.toView())
                    }
                    is BookingResult.Invalid ->
                        call.respond(HttpStatusCode.BadRequest, ErrorBody("invalid booking", result.reason))
                    is BookingResult.RoomTooSmall ->
                        call.respond(HttpStatusCode.UnprocessableEntity, ErrorBody("room too small", "capacity ${result.capacity}"))
                    is BookingResult.Conflict ->
                        call.respond(HttpStatusCode.Conflict, ErrorBody("room already booked", "booking ${result.existing.id}"))
                }
            }

            get("/{id}") {
                if (!call.authorized(settings)) return@get
                val booking = call.parameters["id"]?.toLongOrNull()?.let(service::get)
                    ?: return@get call.respond(HttpStatusCode.NotFound, ErrorBody("booking not found"))
                call.respond(booking.toView())
            }

            delete("/{id}") {
                if (!call.authorized(settings)) return@delete
                val id = call.parameters["id"]?.toLongOrNull()
                if (id != null && service.cancel(id)) {
                    call.respond(HttpStatusCode.NoContent)
                } else {
                    call.respond(HttpStatusCode.NotFound, ErrorBody("booking not found"))
                }
            }
        }
    }
}

private suspend fun ApplicationCall.authorized(settings: Settings): Boolean {
    if (request.headers["X-Api-Key"] == settings.apiKey) return true
    respond(HttpStatusCode.Unauthorized, ErrorBody("missing or invalid API key"))
    return false
}
