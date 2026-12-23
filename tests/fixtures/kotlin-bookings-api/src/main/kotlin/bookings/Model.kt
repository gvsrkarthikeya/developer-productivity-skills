package bookings

import bookings.directory.Room
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

@Serializable
data class NewBooking(
    @SerialName("room") val roomCode: String,
    val start: String,
    @SerialName("minutes") val durationMinutes: Int = 60,
    val organizer: String,
    val attendees: Int = 1,
)

@Serializable
data class BookingView(
    val id: Long,
    val room: String,
    @SerialName("room_name") val roomName: String,
    val start: String,
    val end: String,
    val minutes: Int,
    val organizer: String,
    val attendees: Int,
)

@Serializable
data class RoomView(
    val code: String,
    val name: String,
    val capacity: Int,
    val projector: Boolean,
)

@Serializable
data class ErrorBody(
    val error: String,
    val detail: String? = null,
)

fun Booking.toView(): BookingView = BookingView(
    id = id,
    room = roomCode,
    roomName = roomName,
    start = TimeSlots.format(slot.start),
    end = TimeSlots.format(slot.end),
    minutes = java.time.Duration.between(slot.start, slot.end).toMinutes().toInt(),
    organizer = organizer,
    attendees = attendees,
)

fun Room.toView(): RoomView = RoomView(code, name, capacity, hasProjector())
