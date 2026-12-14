package com.example.orders.dto;

import java.math.BigDecimal;

public record OrderDto(
        long id,
        String customerId,
        String sku,
        int quantity,
        BigDecimal total,
        String status) {
}
