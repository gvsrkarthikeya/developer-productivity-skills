package com.example.orders.pricing;

import java.math.BigDecimal;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

@Component
@ConditionalOnProperty(name = "orders.pricing", havingValue = "bulk")
public class BulkPricing implements PricingPolicy {

    @Override
    public BigDecimal price(String sku, int quantity) {
        BigDecimal unit = quantity >= 50 ? BigDecimal.valueOf(8) : BigDecimal.valueOf(9);
        return unit.multiply(BigDecimal.valueOf(quantity));
    }
}
