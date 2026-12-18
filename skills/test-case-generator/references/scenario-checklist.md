# Scenario checklist

Use this to decide which cases to write, not as a list to recite. Every case
must come from a behavior you found in the code or a stated requirement.

## Contents

- Positive
- Negative
- Boundaries
- Failure and recovery
- State and transitions
- Security-relevant inputs
- Writing good cases

## Positive

- The main success path with typical input.
- Each distinct success branch (each role, mode, option or format the code
  handles differently).
- Optional inputs present and absent, if the code treats them differently.

## Negative

- Each validation rule broken one at a time: missing, wrong type, wrong format,
  out of range, unknown value.
- Unauthenticated and unauthorized callers, if the code checks identity.
- Wrong state for the action (for example paying an order that is already
  paid), if the code checks state.
- Each error the code raises or returns on purpose: assert the error type or
  status and the message or code the caller relies on.

## Boundaries

- Each side of every limit: the value just inside, exactly at and just outside
  (for a minimum length of 8: 7, 8 and 9 characters; for `> 50`: 50 and 50.01).
- Empty, zero, one and many; the first and last element.
- Rounding and precision for money and time; time zones and date boundaries
  when the code uses dates.
- Case, whitespace and Unicode, when the code normalizes or compares strings.

## Failure and recovery

- Each dependency the code calls failing: an error, a timeout, an empty or
  malformed response. Follow what the code does then: retry, fall back, return
  an error, leave state half written.
- Partial failure in batches: what happened to the items before the failure.
- Recovery: after the failure clears, does the next call succeed, and is state
  consistent?

## State and transitions

- Each allowed transition, and each forbidden one the code rejects.
- Repeated calls (idempotency), and counters or flags that accumulate.
- Clean state between tests: note shared or global state that a test must reset.

## Security-relevant inputs

Only where the code handles the input: injection into queries, commands, paths
or HTML; oversized input; identifiers belonging to another user; tokens that are
expired, malformed or for the wrong audience.

## Writing good cases

- One behavior per case, with a name that says the condition and the result
  ("rejects a password shorter than 8 characters").
- An expected result precise enough to fail: the exact value, error or status,
  not "works" or "handles it".
- Expected results come from tracing the code or from the requirement, never
  from what the function name suggests.
- Test data that is fake and minimal, and that makes the case's point obvious.
