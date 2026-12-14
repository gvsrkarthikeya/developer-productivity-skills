# Examples

Both examples use invented projects. The files, symbols and values are
illustrative only; a real answer must cite files actually read. The causes here
are deliberately ordinary, so the method is what carries over, not the answer.

## Example 1: Why does this API return an empty list?

**Report:** `GET /invoices?customer=42` returns `[]`, but invoices exist for
customer 42. A log line shows `list customer=42 found=0`.

**Approach:** Start at the log line, then read the handler, the service and the
data access code on the path. Trace the value `42` through each step.

**Sample answer (synthetic):**

**Problem summary.** The endpoint returns an empty list where the user expects
invoices for customer 42.

**Reproduction status.** Not reproduced; I did not run the service. Diagnosis is
from the log line and the code I read.

**Execution path.**
1. `routes/invoices.py` `list_invoices` reads `request.args["customer"]` as the
   string `"42"` and passes it on.
2. `services/invoices.py` `find_by_customer(customer_id)` filters
   `[i for i in store if i.customer_id == customer_id]`.
3. `models.py` `Invoice.customer_id` is annotated and populated as an `int`
   (see `seed.py`, `customer_id=42`).

**Findings.**
- **Confirmed:** type mismatch. The route passes the string `"42"`; the service
  compares it with an `int` using `==`, which is never true in Python. That
  yields zero matches and the log's `found=0`.
- **Ruled out:** the try/except in `find_by_customer`. The log shows no error
  line, so no exception was swallowed.
- **Ruled out:** missing data. `seed.py` creates three invoices for customer 42.

**Root cause.** The query parameter is never converted to `int` before it is
compared.

**Suggested fix (not applied).** Convert at the boundary, in the route:
`customer = request.args.get("customer", type=int)`.

**Regression tests.** Request with `customer=42` returns the three invoices; a
non-numeric `customer` returns 400 (check the current behavior first); a
customer with no invoices returns `[]`.

**Not inspected.** The database layer used in production, if different from the
in-memory store in `store.py`.

## Example 2: Why does this component render twice?

**Report:** `PriceTag` logs "render" twice every time the parent updates.

**Approach:** Read the component, then its parent. Look for what changes on
each parent update, and for anything that makes a memoized child re-render.

**Sample answer (synthetic):**

**Problem summary.** `PriceTag` renders two times per parent update where one is
expected.

**Reproduction status.** Not reproduced. I cannot count renders from static
reading, so the render count is taken from the report.

**Execution path.**
1. `Cart.tsx` renders `<PriceTag options={{ currency: "EUR" }} />`, creating a
   new object literal on every `Cart` render.
2. `PriceTag.tsx` is wrapped in `React.memo` with the default shallow
   comparison.
3. The shallow comparison sees a new `options` reference each time, so memo does
   not skip the render.

**Findings.**
- **Confirmed for one render per parent update:** the new `options` object
  defeats `React.memo`, so `PriceTag` re-renders whenever `Cart` does.
- **Possible for the second render:** an effect in `PriceTag.tsx` sets state
  after mount, which causes one more render. That is normal, not a defect, but I
  cannot tell from the code whether it fires on every update.
- **Ruled out:** a duplicate `PriceTag` in the tree. `Cart.tsx` renders it once.

**Root cause.** Confirmed only for the memo being defeated. The "twice" is
partly explained; the second render is **Possible** and needs the effect's
dependency list to confirm.

**Suggested fix (not applied).** Hoist the options to a constant or wrap them in
`useMemo` so the reference is stable.

**What would confirm the second render.** The effect's dependency array and a
render-count log with and without the state update.

**Not inspected.** Whether the app runs in a development mode that double-invokes
renders on purpose.
