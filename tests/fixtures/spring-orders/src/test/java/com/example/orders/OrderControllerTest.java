package com.example.orders;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.example.orders.controller.OrderController;
import com.example.orders.dto.OrderDto;
import com.example.orders.service.OrderService;
import java.math.BigDecimal;
import org.junit.jupiter.api.Test;
import org.mockito.Mockito;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(OrderController.class)
class OrderControllerTest {

    @Autowired
    private MockMvc mvc;

    @MockBean
    private OrderService service;

    @Test
    void createReturnsCreated() throws Exception {
        Mockito.when(service.create(Mockito.any()))
                .thenReturn(new OrderDto(1, "c1", "sku1", 2, BigDecimal.TEN, "NEW"));

        mvc.perform(post("/api/orders")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"customerId\":\"c1\",\"sku\":\"sku1\",\"quantity\":2}"))
                .andExpect(status().isCreated());
    }
}
