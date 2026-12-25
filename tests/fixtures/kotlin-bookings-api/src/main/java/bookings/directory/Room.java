package bookings.directory;

public final class Room {
    private final String code;
    private final String name;
    private final int capacity;
    private final boolean projector;

    public Room(String code, String name, int capacity, boolean projector) {
        this.code = code;
        this.name = name;
        this.capacity = capacity;
        this.projector = projector;
    }

    public String getCode() {
        return code;
    }

    public String getName() {
        return name;
    }

    public int getCapacity() {
        return capacity;
    }

    public boolean hasProjector() {
        return projector;
    }
}
