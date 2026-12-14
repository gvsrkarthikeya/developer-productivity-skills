package com.example.orders.pricing;

import java.math.BigDecimal;

public interface PricingPolicy {

    BigDecimal price(String sku, int quantity);
}
