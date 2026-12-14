# Failure patterns to prompt your thinking

Use these to generate candidate causes, not to conclude. Every pattern is a
question to test against the evidence you actually have. A pattern that fits
the symptom is a candidate until you have traced the real values through the
code.

## Contents

- Empty or missing results
- Wrong values
- Extra or repeated work (renders, calls, events)
- Errors and crashes
- Timing, ordering and state
- Environment and data
- Multi-package repositories
## Empty or missing results

- A filter that is stricter than intended: case, whitespace, type (string vs
  number), null versus empty, date boundaries, inclusive versus exclusive.
- Pagination: 0-based versus 1-based pages, an offset past the end, a page size
  of zero, a default that is applied in one layer but not another.
- Scoping: tenant, user, role or feature-flag filters that remove everything.
- A mapping step that drops items (a missing key, a failed type conversion, a
  flatMap that returns nothing).
- An error swallowed by a catch block that returns an empty value. Check
  whether the logs show an error actually occurred before blaming it.
- The data was never written, or was written somewhere else (another store, key
  prefix or environment).
- A query or request built from the wrong parameter name, so the filter is
  silently ignored or matches nothing.

## Wrong values

- Integer versus floating-point arithmetic, rounding, unit or currency
  conversions.
- Off-by-one at a boundary, including loop bounds and range ends.
- Time zones, daylight saving, and treating local time as UTC.
- A stale value: a cached or memoized result, or a closure that captured an old
  variable.
- Mutation of shared or input data, so a later step sees changed values.
- Defaults applied for missing fields that hide a missing input.
- Sorting or comparison that is lexical when it should be numeric.

## Extra or repeated work (renders, calls, events)

- A development-only behavior of the framework or tooling (for example a mode
  that deliberately runs setup twice). Check whether the symptom appears in a
  production build.
- A normal second pass: state updated after an asynchronous load causes a
  legitimate re-render or re-run.
- An effect, watcher or subscription that re-runs because its dependency list is
  missing, unstable or recreated on every pass.
- A handler or listener registered more than once and never removed.
- Parent re-renders that pass a new object, array or function each time.
- Retries, redirects or duplicate requests from a client or proxy.

## Errors and crashes

- Null or undefined access on a path where the value is optional.
- A type or schema mismatch between producer and consumer.
- Resource limits: timeouts, memory, connection pools, file handles.
- Version skew between a library and the code that calls it.
- An unhandled rejection or exception that escapes the code that should catch
  it.

## Timing, ordering and state

- A race between two asynchronous operations, or a read before a write
  completes.
- Initialization order: something used before it is set up.
- Shared mutable state across requests, threads or tests, including tests that
  pass alone but fail together.
- Idempotency: an operation run twice has a different effect from running once.

## Environment and data

- Configuration that differs between environments, or a variable that is unset
  and silently defaults.
- Data shapes in production that the code and test data never cover (empty
  strings, very large values, unusual encodings).
- Feature flags, permissions or locale that change the code path.
- A build that does not include a recent change, or a stale deployment.

## Multi-package repositories

- The symptom shows up in one package but the cause lives in a shared package
  the first one imports. Trace the call across the package boundary.
- A shared package's change affects every package that uses it, so the same
  defect may show up elsewhere too.
- State that looks shared but is not: an in-memory store in a shared package
  exists once per process, so two apps running as separate processes do not see
  each other's data.
- Which copy of a package is used: a linked workspace package, a published
  version, or stale build output instead of the source.
- A declared dependency that is never imported, or an imported one that is never
  declared and works only because another package hoisted it.
