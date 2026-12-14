package billing;

public class DiscountService {

    public int percentFor(Customer customer) {
        switch (customer.getTier()) {
            case GOLD:
                return 15;
            case STANDARD:
                return 5;
            default:
                return 0;
        }
    }
}
