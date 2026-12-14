# Examples

Both examples use invented projects. The files, symbols and values are
illustrative only; a real review must cite files actually read. The defects here
are deliberately ordinary, so the method is what carries over.

## Example 1: Review this pull request

**Request:** "Review this pull request for potential defects." The change adds a
`discount_code` field to the checkout of a small shop.

**Approach:** Read the diff, then the checkout service, its callers, the order
schema and the tests. Trace a code through the new path with real values.

**Sample answer (synthetic):**

**Scope.** I reviewed the diff in `checkout.patch` (`services/checkout.py`,
`models/order.py`, `tests/test_checkout.py`) and read the callers in
`routes/checkout.py`. I did not review the migration file, which only adds a
column.

**Verdict.** One defect should block the merge: a discount can make the total
negative. I also found one likely problem and one question. I did not run the
tests.

**Findings.**

1. **High, Confirmed: discount can exceed the order total.**
   `services/checkout.py:41`
   - **What happens:** `total = subtotal - code.amount`. For a subtotal of 5.00
     and the code `SAVE10` (amount 10.00), the total is -5.00. Nothing clamps
     it, and `routes/checkout.py:28` passes the total straight to
     `payments.charge`.
   - **Why it matters:** a negative charge is rejected by the payment provider
     or, depending on its behavior, becomes a refund to the customer.
   - **Suggested fix:** `total = max(subtotal - code.amount, 0)`.

2. **Medium, Likely: expired codes are accepted.**
   `services/checkout.py:36`
   - **What happens:** the code is loaded with `Code.get(code_id)` and used
     without checking `expires_at`. The field exists in `models/code.py:12`.
   - **What would settle it:** whether `Code.get` filters expired rows. I read
     `models/code.py` and found no filter, but the query manager may be
     configured elsewhere.
   - **Suggested fix:** reject the code when `code.expires_at < now`.

**Questions for the author.**
- Should a code apply to the shipping cost as well as the subtotal? The code
  applies it to the subtotal only, and the description does not say.

**Test coverage.** `tests/test_checkout.py` adds one test with a valid code and
a large subtotal. It does not cover a discount larger than the subtotal, an
expired code or an unknown code. I did not run the tests.

**Not checked.** The migration, and how the payment provider treats a negative
amount.

## Example 2: Check this service for missing error handling

**Request:** "Check this service for missing error handling." The service reads a
config file and posts a report to a webhook.

**Approach:** List the operations that can fail, then follow each failure to the
caller to see what actually happens. Do not report a failure as unhandled until
the callers have been read.

**Sample answer (synthetic):**

**Scope.** `report_service.py` and its one caller, `main.py`. There is no diff,
so this is a review of the code as it stands.

**Verdict.** Two real gaps, both on the webhook path. The file read is handled
correctly.

**Findings.**

1. **Medium, Confirmed: a failed webhook call is reported as success.**
   `report_service.py:58`
   - **What happens:** `requests.post(url, json=body)` is called without
     checking the status, and the function returns `True` on the next line. A
     500 or 404 response does not raise, so `main.py:14` prints "report sent".
   - **Why it matters:** reports are silently lost.
   - **Suggested fix:** call `response.raise_for_status()` and let `main.py`
     handle the error.

2. **Medium, Confirmed: no timeout on the webhook call.**
   `report_service.py:58`
   - **What happens:** `requests.post` has no `timeout`, so a server that never
     answers blocks the job forever.
   - **Suggested fix:** pass `timeout=10`.

**Ruled out.** The config read at `report_service.py:20` looks unguarded, but
`main.py:9` wraps the call and exits with a clear message, so I did not report
it.

**Not checked.** Behavior of the webhook server; I did not run the service.
