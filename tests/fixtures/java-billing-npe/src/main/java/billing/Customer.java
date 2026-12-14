package billing;

public class Customer {

    public enum Tier {
        STANDARD,
        GOLD
    }

    private final String id;
    private final Tier tier;

    private Customer(String id, Tier tier) {
        this.id = id;
        this.tier = tier;
    }

    public static Customer registered(String id) {
        return new Customer(id, Tier.STANDARD);
    }

    public static Customer imported(String id) {
        return new Customer(id, null);
    }

    public String getId() {
        return id;
    }

    public Tier getTier() {
        return tier;
    }
}
