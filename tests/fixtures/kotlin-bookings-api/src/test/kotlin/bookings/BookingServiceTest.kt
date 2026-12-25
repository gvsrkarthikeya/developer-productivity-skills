package bookings

import bookings.directory.RoomDirectory
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull

class BookingServiceTest {
    private val settings = Settings(apiKey = "k")
    private val service = BookingService(RoomDirectory.standard(), settings)

    private fun request(room: String = "OAK-2", start: String = "2026-03-02T09:00", minutes: Int = 60, attendees: Int = 4) =
        NewBooking(roomCode = room, start = start, durationMinutes = minutes, organizer = "Grace", attendees = attendees)

    @Test
    fun booksAFreeRoom() {
        val result = assertIs<BookingResult.Created>(service.book(request()))
        assertEquals("OAK-2", result.booking.roomCode)
        assertEquals("Oak Large", result.booking.roomName)
        assertEquals("2026-03-02T10:00", TimeSlots.format(result.booking.slot.end))
        assertEquals(result.booking, service.get(result.booking.id))
    }

    @Test
    fun findsRoomsRegardlessOfCase() {
        val result = assertIs<BookingResult.Created>(service.book(request(room = " oak-2 ")))
        assertEquals("OAK-2", result.booking.roomCode)
    }

    @Test
    fun refusesAnOverlappingBooking() {
        val first = assertIs<BookingResult.Created>(service.book(request()))
        val clash = assertIs<BookingResult.Conflict>(service.book(request(start = "2026-03-02T09:30")))
        assertEquals(first.booking.id, clash.existing.id)
        assertIs<BookingResult.Created>(service.book(request(start = "2026-03-02T10:00")))
        assertIs<BookingResult.Created>(service.book(request(room = "ELM-1", start = "2026-03-02T09:30")))
    }

    @Test
    fun refusesARoomThatIsTooSmall() {
        val result = assertIs<BookingResult.RoomTooSmall>(service.book(request(room = "OAK-1", attendees = 5)))
        assertEquals(4, result.capacity)
    }

    @Test
    fun refusesABlankOrganizer() {
        val result = assertIs<BookingResult.Invalid>(service.book(request().copy(organizer = "  ")))
        assertEquals("organizer is required", result.reason)
    }

    @Test
    fun cancelsABooking() {
        val created = assertIs<BookingResult.Created>(service.book(request()))
        assertEquals(true, service.cancel(created.booking.id))
        assertEquals(false, service.cancel(created.booking.id))
        assertNull(service.get(created.booking.id))
    }
}
