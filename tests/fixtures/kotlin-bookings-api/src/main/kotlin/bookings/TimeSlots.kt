package bookings

import java.time.DayOfWeek
import java.time.LocalDateTime
import java.time.format.DateTimeParseException

data class Slot(val start: LocalDateTime, val end: LocalDateTime) {
    fun overlaps(other: Slot): Boolean = start < other.end && other.start < end
}

sealed interface SlotCheck {
    data class Valid(val slot: Slot) : SlotCheck
    data class Invalid(val reason: String) : SlotCheck
}

object TimeSlots {
    const val STEP_MINUTES = 15

    fun check(start: String, minutes: Int, settings: Settings): SlotCheck {
        val begin = try {
            LocalDateTime.parse(start)
        } catch (e: DateTimeParseException) {
            return SlotCheck.Invalid("start must look like 2026-03-02T09:00")
        }
        if (begin.minute % STEP_MINUTES != 0 || begin.second != 0 || begin.nano != 0) {
            return SlotCheck.Invalid("start must be on the hour or at :15, :30 or :45")
        }
        if (minutes < STEP_MINUTES || minutes > settings.maxMinutes) {
            return SlotCheck.Invalid("minutes must be between $STEP_MINUTES and ${settings.maxMinutes}")
        }
        if (minutes % STEP_MINUTES != 0) {
            return SlotCheck.Invalid("minutes must be a multiple of $STEP_MINUTES")
        }
        if (begin.dayOfWeek == DayOfWeek.SATURDAY || begin.dayOfWeek == DayOfWeek.SUNDAY) {
            return SlotCheck.Invalid("rooms can only be booked Monday to Friday")
        }
        val end = begin.plusMinutes(minutes.toLong())
        val opens = begin.toLocalDate().atTime(settings.openHour, 0)
        val closes = begin.toLocalDate().atStartOfDay().plusHours(settings.closeHour.toLong())
        if (begin < opens || end > closes) {
            return SlotCheck.Invalid("bookings must be between ${hour(settings.openHour)} and ${hour(settings.closeHour)}")
        }
        return SlotCheck.Valid(Slot(begin, end))
    }

    fun format(time: LocalDateTime): String = time.toString()

    private fun hour(h: Int): String = "%02d:00".format(h)
}
