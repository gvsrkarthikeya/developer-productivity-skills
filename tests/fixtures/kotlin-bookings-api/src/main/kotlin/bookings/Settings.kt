package bookings

import java.nio.file.Path
import kotlin.io.path.readText
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json

@Serializable
data class Settings(
    val host: String = "127.0.0.1",
    val port: Int = 8086,
    @SerialName("api_key") val apiKey: String,
    @SerialName("open_hour") val openHour: Int = 8,
    @SerialName("close_hour") val closeHour: Int = 18,
    @SerialName("max_minutes") val maxMinutes: Int = 240,
) {
    init {
        require(apiKey.isNotBlank()) { "api_key must not be empty" }
        require(openHour in 0..23 && closeHour in 1..24 && openHour < closeHour) {
            "open_hour and close_hour must be hours of the day with open_hour first"
        }
        require(maxMinutes >= 15) { "max_minutes must be at least 15" }
    }

    companion object {
        private val format = Json { ignoreUnknownKeys = true }

        fun fromJson(text: String): Settings = format.decodeFromString(serializer(), text)

        fun load(path: Path): Settings = fromJson(path.readText())
    }
}
