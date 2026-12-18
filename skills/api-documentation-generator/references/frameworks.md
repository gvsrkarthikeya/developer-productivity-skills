# Where frameworks keep API facts

Look in these places for routes, models, validation, errors and auth. Confirm
from the files you read; do not assume a framework's defaults are in use when
the code overrides them.

## Spring Boot (Java, Kotlin)

- **Routes:** `@RestController` with `@RequestMapping` on the class (prefix) and
  `@GetMapping`, `@PostMapping` and similar on methods. Check
  `server.servlet.context-path` and `spring.mvc.servlet.path` in
  `application.yml` or `.properties` for a global prefix.
- **Request:** `@RequestBody` models (records or classes), `@PathVariable`,
  `@RequestParam` (`required`, `defaultValue`). Validation from
  `jakarta.validation` annotations (`@NotBlank`, `@Min`, `@Max`, `@Size`,
  `@Pattern`, `@Email`) applies only when the parameter is annotated `@Valid` or
  `@Validated`.
- **Response:** the return type, `ResponseEntity` status choices, and
  `@ResponseStatus` (default 200).
- **Errors:** `@RestControllerAdvice` and `@ExceptionHandler` methods,
  `ProblemDetail` (RFC 7807 body with `type`, `title`, `status`, `detail`,
  `instance`), `ResponseStatusException`. Unhandled framework errors, such as
  unreadable JSON or a path variable of the wrong type, get Spring's default
  400 handling: label them as framework default.
- **Auth:** Spring Security config (`SecurityFilterChain`), servlet filters
  (`OncePerRequestFilter`) and which paths they skip, method annotations such as
  `@PreAuthorize`.
- **Naming:** `@JsonProperty`, and Jackson's naming strategy in config.

## Express, Fastify and plain Node

- **Routes:** `app.get`, `router.post`, route tables, `app.use(prefix, router)`
  mounts. For hand-written routers, read the matching code to find which URLs
  actually match (for example a regular expression that only accepts digits).
- **Request:** `req.body`, `req.params`, `req.query` reads; validation
  libraries (`zod`, `joi`, `express-validator`, Fastify schemas).
- **Errors:** explicit `res.status(...)` calls and error middleware.
- **Auth:** middleware in the route chain and global `app.use` middleware.

## Python (FastAPI, Flask, Django REST)

- **FastAPI:** decorators and `APIRouter(prefix=...)`; Pydantic models give
  fields, types and constraints; `status_code=` and `HTTPException`; the
  framework returns 422 for validation errors by default. `Depends` shows auth.
- **Flask:** `@app.route` and blueprints with `url_prefix`; validation is manual
  or through a library; `abort()` and error handlers set statuses.
- **Django REST framework:** `urls.py` with routers and viewsets, serializers
  for fields and validation, `permission_classes` and authentication classes.

## Contracts

OpenAPI or Swagger files, GraphQL schemas, protobuf definitions and Postman
collections state what the API promises. Compare them with the code both ways:
endpoints in the contract but not the code, and the reverse.
