package bookings.directory;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * The room list kept by the facilities team. Room codes are matched without
 * regard to case or surrounding spaces, for example "oak-2" finds "OAK-2".
 */
public final class RoomDirectory {
    private final Map<String, Room> rooms = new LinkedHashMap<>();

    public RoomDirectory(Collection<Room> rooms) {
        for (Room room : rooms) {
            this.rooms.put(normalize(room.getCode()), room);
        }
    }

    public static RoomDirectory standard() {
        return new RoomDirectory(Arrays.asList(
                new Room("OAK-1", "Oak", 4, false),
                new Room("OAK-2", "Oak Large", 10, true),
                new Room("ELM-1", "Elm", 6, true),
                new Room("PINE-3", "Pine Hall", 30, true)));
    }

    public Room find(String code) {
        return rooms.get(normalize(code));
    }

    public List<Room> all() {
        return new ArrayList<>(rooms.values());
    }

    private static String normalize(String code) {
        return code.trim().toUpperCase(Locale.ROOT);
    }
}
