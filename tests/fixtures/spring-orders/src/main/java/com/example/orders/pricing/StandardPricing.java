package com.example.orders.pricing;

import java.math.BigDecimal;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

@Component
@ConditionalOnProperty(name = "orders.pricing", havingValue = "standard", matchIfMissing = true)
public class StandardPricing implements PricingPolicy {

    @Override
    public BigDecimal price(String sku, int quantity) {
        return BigDecimal.valueOf(10).multiply(BigDecimal.valueOf(quantity));
    }
}
