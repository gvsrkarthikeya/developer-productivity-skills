# Web services and runtime facts

When the project serves requests or runs as a long-lived process, newcomers
need these facts first. Each one follows the evidence rules: cite what you
read, and label anything inferred or unknown.

## HTTP surface

List every route as method and path, taken from where the routes are
registered (route tables, controller annotations, router mounts, framework
extensions), with any global prefix. Say which routes skip authentication or
use a different check. For a large API, group the routes and give the count.

## Runtime state

Say where state lives (process memory, a file, a database, a cache), how
concurrent access to it is synchronised (a lock, a mutex, an actor, a
transaction, or nothing), and whether it survives a restart. In-memory state
is lost when the process stops; say so.

## Errors to responses

Say how a thrown or returned error becomes a response: the framework error
middleware, exception handlers or status pages, which errors map to which
status, and the error body shape. Label framework defaults as such.

## Wire names

Say how serialization maps wire names to fields where they differ, for example
`@SerialName`, `@JsonProperty`, Go `json:"..."` tags, serde `rename`,
`[JsonPropertyName]` or Swift `CodingKeys`. Give defaults, and how unknown keys
are handled when the code shows it.
