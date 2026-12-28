package bookings

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith

class SettingsTest {
    @Test
    fun readsEverySetting() {
        val settings = Settings.fromJson(
            """{"host": "0.0.0.0", "port": 9000, "api_key": "k", "open_hour": 7, "close_hour": 19, "max_minutes": 120}""",
        )
        assertEquals(Settings("0.0.0.0", 9000, "k", 7, 19, 120), settings)
    }

    @Test
    fun usesDefaultsForMissingSettings() {
        val settings = Settings.fromJson("""{"api_key": "k"}""")
        assertEquals("127.0.0.1", settings.host)
        assertEquals(8086, settings.port)
        assertEquals(8, settings.openHour)
        assertEquals(18, settings.closeHour)
        assertEquals(240, settings.maxMinutes)
    }

    @Test
    fun rejectsInvalidSettings() {
        assertFailsWith<IllegalArgumentException> { Settings.fromJson("""{"api_key": " "}""") }
        assertFailsWith<IllegalArgumentException> {
            Settings.fromJson("""{"api_key": "k", "open_hour": 18, "close_hour": 8}""")
        }
    }
}
