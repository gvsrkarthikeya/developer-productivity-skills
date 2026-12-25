# Review checklist

Use this to decide where to look, not as a list to recite. Start from what the
change could break, and report only what you can validate.

## Contents

- Functional correctness and logic
- Error handling
- Security
- Data validation
- Performance
- Maintainability
- Test coverage
- Analyzers and lints
- Before you report

## Functional correctness and logic

- Does the code do what the description says? Check the description's claims
  one by one against the code.
- Boundaries: off-by-one, `<` against `<=`, empty collections, zero, one, the
  maximum, the first and last element.
- Conditions: inverted or incomplete logic, `&&` against `||`, a branch that
  can never run, a missing `else`, a `switch` without a default for a new value.
- State and ordering: a value read before it is set, a stale copy, a mutation
  that other callers see, work that depends on the order of async operations.
- Concurrency: shared state changed without a lock, a check-then-act race, a
  lock held while the code waits (an `await`, a suspending call, a blocking
  I/O call), locks taken in different orders.
- Types and units: string against number, seconds against milliseconds, time
  zones, rounding of money, integer overflow.
- Callers: does every caller still work after a signature, default, return
  shape or error behavior changed? Search for them; do not assume.

## Error handling

- Trace each operation that can fail (I/O, parsing, network, database, lookup
  of a missing key) and follow the failure to the caller.
- Swallowed errors: an empty `catch`, a log-and-continue that leaves the data
  half-written, a default value that hides a failure.
- Resources: closed, released or rolled back on the failure path as well as the
  success path.
- Partial failure: what state is left behind when step two of three fails?
- Error messages and status codes: does the caller get a truthful result, and
  does the message leak internals?
- Only report missing handling when you have shown that the failure can happen
  and what the consequence is. A language or framework may already handle it.
- Failing fast once at startup is not a defect. A program that checks its
  configuration before it starts serving and stops with a clear message (an
  exception during boot, `log.Fatal`, `sys.exit`, a panic in `main`) is making
  a reasonable choice. Crashing on untrusted input at runtime is different: if
  a request body, a query parameter or a queued message can make the code
  throw or panic unhandled, it can take down the process or the worker, and
  that is a finding.

## Security

- Input that reaches a query, a command, a file path, a template, a redirect,
  an HTML response or a deserializer without validation or escaping.
- Access control: is the check present on every path to the data, is it done on
  the server, and does it use the right identity (the caller's, not a value the
  caller supplies)?
- Secrets in code, config or logs. Tokens or personal data written to logs.
- Authentication and session handling, token comparison, password storage.
- Trust of data from the client, a header, a webhook or another service.
- New dependencies: is the package expected, and is the version pinned?
- Weak randomness or crypto where it matters.
- Prove the path from untrusted input to the sink. A suspicious call on a value
  that is constant or already validated is not a finding.

## Data validation

- Where does the data enter, and what is checked there? Types, ranges, length,
  required fields, allowed values.
- Does the validation match the contract (schema, docs, database constraints)?
- Is the validated value the one that is used afterwards?

## Performance

Only where the evidence supports it: a query inside a loop, an unbounded read,
an accidental quadratic step on data that can be large, a missing index for a
new query, work repeated on every request. State the input size that makes it
matter. Do not report micro-optimizations.

## Maintainability

Report only costs that are concrete: a rule duplicated in two places that will
drift, a public contract changed without updating its documentation or callers,
dead code the change leaves behind that misleads, a misleading name that will
cause a mistake. Style, taste and formatting are not findings.

## Test coverage

- Which tests exercise the changed code? What do they pin down?
- Does the change make an existing test wrong or meaningless?
- Which risky paths are untested: the boundary, the error path, the new branch?
- Suggest the specific cases, with inputs and expected results.
- Do not say that tests pass or fail unless you ran them.

## Analyzers and lints

When a finding belongs to a class that a standard analyzer or lint catches,
suggest running it as part of verification, next to the test you propose. Say
that you did not run it. For example:

- Rust: `cargo clippy`.
- Go: `go vet`, and `go test -race` for data races.
- C and C++: compiler warnings (`-Wall -Wextra`) and sanitizers
  (`-fsanitize=address,undefined`, or `-fsanitize=thread` for races).
- Java: Error Prone or SpotBugs.
- Swift: strict concurrency checking, and the Thread Sanitizer.
- PHP: PHPStan or Psalm.
- Others: the compiler's nullable and analyzer warnings in .NET and Kotlin,
  mypy or ruff for Python, `tsc --strict` or ESLint for TypeScript.

## Before you report

For each candidate, answer these. If you cannot, drop it or turn it into a
question.

1. What is the exact input or state that triggers it?
2. What happens, step by step, in the code I read?
3. What would have prevented it (a guard, a caller check, a test, the
   framework), and did I look for it?
4. What is the consequence for a user or for the data?
5. Is it caused by this change, or was it there before?
