package billing;

public class InvoiceService {

    private final DiscountService discounts = new DiscountService();

    public double invoiceTotal(Customer customer, double subtotal) {
        int percent = discounts.percentFor(customer);
        double total = subtotal * (100 - percent) / 100.0;
        return Rounding.round2(total);
    }
}
