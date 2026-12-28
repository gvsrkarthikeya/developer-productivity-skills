package bookings

import io.ktor.client.request.delete
import io.ktor.client.request.get
import io.ktor.client.request.header
import io.ktor.client.request.post
import io.ktor.client.request.setBody
import io.ktor.client.statement.HttpResponse
import io.ktor.client.statement.bodyAsText
import io.ktor.http.ContentType
import io.ktor.http.HttpStatusCode
import io.ktor.http.contentType
import io.ktor.server.testing.ApplicationTestBuilder
import io.ktor.server.testing.testApplication
import kotlin.test.Test
import kotlin.test.assertEquals

class RoutesTest {
    private val settings = Settings(apiKey = "test-key")

    private fun withApp(block: suspend ApplicationTestBuilder.() -> Unit) = testApplication {
        application { bookingsModule(settings) }
        block()
    }

    private suspend fun ApplicationTestBuilder.book(body: String, key: String = "test-key"): HttpResponse =
        client.post("/bookings") {
            header("X-Api-Key", key)
            contentType(ContentType.Application.Json)
            setBody(body)
        }

    @Test
    fun listsAndShowsRooms() = withApp {
        val rooms = client.get("/rooms")
        assertEquals(HttpStatusCode.OK, rooms.status)
        assertEquals(4, Regex("\"code\"").findAll(rooms.bodyAsText()).count())
        assertEquals(
            """{"code":"ELM-1","name":"Elm","capacity":6,"projector":true}""",
            client.get("/rooms/ELM-1").bodyAsText(),
        )
        val missing = client.get("/rooms/ASH-9")
        assertEquals(HttpStatusCode.NotFound, missing.status)
        assertEquals("""{"error":"room not found"}""", missing.bodyAsText())
    }

    @Test
    fun createsShowsAndCancelsABooking() = withApp {
        val created = book("""{"room": "OAK-2", "start": "2026-03-02T09:00", "minutes": 90, "organizer": "Grace", "attendees": 6}""")
        assertEquals(HttpStatusCode.Created, created.status)
        assertEquals("/bookings/1", created.headers["Location"])
        val view = """{"id":1,"room":"OAK-2","room_name":"Oak Large","start":"2026-03-02T09:00","end":"2026-03-02T10:30",""" +
            """"minutes":90,"organizer":"Grace","attendees":6}"""
        assertEquals(view, created.bodyAsText())
        assertEquals(view, client.get("/bookings/1") { header("X-Api-Key", "test-key") }.bodyAsText())
        assertEquals(HttpStatusCode.NoContent, client.delete("/bookings/1") { header("X-Api-Key", "test-key") }.status)
        assertEquals(HttpStatusCode.NotFound, client.get("/bookings/1") { header("X-Api-Key", "test-key") }.status)
    }

    @Test
    fun refusesOverlapsAndSmallRooms() = withApp {
        book("""{"room": "ELM-1", "start": "2026-03-03T14:00", "minutes": 60, "organizer": "Ada"}""")
        val clash = book("""{"room": "ELM-1", "start": "2026-03-03T14:45", "minutes": 30, "organizer": "Lin"}""")
        assertEquals(HttpStatusCode.Conflict, clash.status)
        assertEquals("""{"error":"room already booked","detail":"booking 1"}""", clash.bodyAsText())
        val small = book("""{"room": "OAK-1", "start": "2026-03-03T14:00", "organizer": "Lin", "attendees": 8}""")
        assertEquals(HttpStatusCode.UnprocessableEntity, small.status)
        assertEquals("""{"error":"room too small","detail":"capacity 4"}""", small.bodyAsText())
    }

    @Test
    fun validatesTheRequest() = withApp {
        val weekend = book("""{"room": "OAK-2", "start": "2026-03-07T10:00", "organizer": "Ada"}""")
        assertEquals(HttpStatusCode.BadRequest, weekend.status)
        assertEquals("""{"error":"invalid booking","detail":"rooms can only be booked Monday to Friday"}""", weekend.bodyAsText())
        val code = book("""{"room": "Oak Large", "start": "2026-03-02T10:00", "organizer": "Ada"}""")
        assertEquals("""{"error":"invalid booking","detail":"room must look like OAK-1"}""", code.bodyAsText())
        val broken = book("""{"room": "OAK-2", "organizer": "Ada"}""")
        assertEquals(HttpStatusCode.BadRequest, broken.status)
        assertEquals("""{"error":"malformed JSON body"}""", broken.bodyAsText())
    }

    @Test
    fun checksTheApiKey() = withApp {
        val denied = book("""{"room": "OAK-2", "start": "2026-03-02T09:00", "organizer": "Ada"}""", key = "wrong")
        assertEquals(HttpStatusCode.Unauthorized, denied.status)
        assertEquals("""{"error":"missing or invalid API key"}""", denied.bodyAsText())
        assertEquals(HttpStatusCode.Unauthorized, client.get("/bookings/1").status)
    }
}
