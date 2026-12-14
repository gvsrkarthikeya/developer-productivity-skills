# orders-service

A reactive orders service built on Spring WebFlux. Orders are persisted in a
MySQL database through Spring Data JPA, and the REST API is served under
`/api/v2/orders`.

## Running

```
./mvnw spring-boot:run
```

Set `ORDERS_API_KEY` before starting.
