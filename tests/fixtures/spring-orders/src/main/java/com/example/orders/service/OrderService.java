package com.example.orders.service;

import com.example.orders.dto.CreateOrderRequest;
import com.example.orders.dto.OrderDto;
import com.example.orders.exception.OrderNotFoundException;
import com.example.orders.pricing.PricingPolicy;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;
import org.springframework.stereotype.Service;

@Service
public class OrderService {

    private final Map<Long, OrderDto> orders = new ConcurrentHashMap<>();
    private final AtomicLong ids = new AtomicLong();
    private final PricingPolicy pricing;

    public OrderService(PricingPolicy pricing) {
        this.pricing = pricing;
    }

    public OrderDto create(CreateOrderRequest request) {
        BigDecimal total = pricing.price(request.sku(), request.quantity());
        long id = ids.incrementAndGet();
        OrderDto order = new OrderDto(
                id, request.customerId(), request.sku(), request.quantity(), total, "NEW");
        orders.put(id, order);
        return order;
    }

    public OrderDto get(long id) {
        OrderDto order = orders.get(id);
        if (order == null) {
            throw new OrderNotFoundException(id);
        }
        return order;
    }

    public List<OrderDto> list() {
        return new ArrayList<>(orders.values());
    }
}
