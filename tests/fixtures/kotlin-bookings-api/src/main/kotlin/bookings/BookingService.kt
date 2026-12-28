package bookings

import bookings.directory.RoomDirectory

data class Booking(
    val id: Long,
    val roomCode: String,
    val roomName: String,
    val slot: Slot,
    val organizer: String,
    val attendees: Int,
)

sealed interface BookingResult {
    data class Created(val booking: Booking) : BookingResult
    data class Invalid(val reason: String) : BookingResult
    data class RoomTooSmall(val capacity: Int) : BookingResult
    data class Conflict(val existing: Booking) : BookingResult
}

class BookingService(private val directory: RoomDirectory, private val settings: Settings) {
    private val lock = Any()
    private val bookings = mutableListOf<Booking>()
    private var nextId = 1L

    fun book(request: NewBooking): BookingResult {
        val organizer = request.organizer.trim()
        if (organizer.isEmpty()) return BookingResult.Invalid("organizer is required")
        if (request.attendees < 1) return BookingResult.Invalid("attendees must be at least 1")
        val slot = when (val checked = TimeSlots.check(request.start, request.durationMinutes, settings)) {
            is SlotCheck.Invalid -> return BookingResult.Invalid(checked.reason)
            is SlotCheck.Valid -> checked.slot
        }
        val room = directory.find(request.roomCode)
        if (request.attendees > room.capacity) return BookingResult.RoomTooSmall(room.capacity)

        synchronized(lock) {
            val clash = bookings.firstOrNull { it.roomCode == room.code && it.slot.overlaps(slot) }
            if (clash != null) return BookingResult.Conflict(clash)
            val booking = Booking(nextId++, room.code, room.name, slot, organizer, request.attendees)
            bookings += booking
            return BookingResult.Created(booking)
        }
    }

    fun get(id: Long): Booking? = synchronized(lock) { bookings.firstOrNull { it.id == id } }

    fun cancel(id: Long): Boolean = synchronized(lock) { bookings.removeIf { it.id == id } }

    fun all(): List<Booking> = synchronized(lock) { bookings.sortedBy { it.slot.start } }
}
