package billing;

import java.util.ArrayList;
import java.util.List;

public final class CustomerImporter {

    private CustomerImporter() {
    }

    public static List<Customer> fromIds(List<String> legacyIds) {
        List<Customer> customers = new ArrayList<>();
        for (String id : legacyIds) {
            customers.add(Customer.imported(id));
        }
        return customers;
    }
}
