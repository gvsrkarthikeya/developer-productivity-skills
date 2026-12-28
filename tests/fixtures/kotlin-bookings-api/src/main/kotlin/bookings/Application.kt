package bookings

import io.ktor.server.cio.CIO
import io.ktor.server.engine.embeddedServer
import java.nio.file.Path
import kotlin.system.exitProcess

fun main(args: Array<String>) {
    val path = Path.of(args.firstOrNull() ?: "config/bookings.json")
    val settings = try {
        Settings.load(path)
    } catch (e: Exception) {
        System.err.println("cannot read settings from $path: ${e.message}")
        exitProcess(2)
    }
    embeddedServer(CIO, host = settings.host, port = settings.port) {
        bookingsModule(settings)
    }.start(wait = true)
}
