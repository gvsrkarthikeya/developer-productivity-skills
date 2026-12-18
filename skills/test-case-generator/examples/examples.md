# Examples

Both examples use invented projects. The files, symbols and values are
illustrative only; a real answer must cite files actually read.

## Example 1: Boundary and negative test cases for sign-up

**Request:** "Generate boundary and negative test cases for sign-up."

**Approach:** Read the sign-up handler and its validator, the existing tests
and their framework, and any stated rules. Trace each rule to its exact limit.

**Sample answer (synthetic):**

**Target.** `register(email, password)` in `accounts/signup.py`. Expected
behavior comes from the code and `docs/accounts.md`. Tests use pytest with
fixtures in `tests/conftest.py` (`tests/test_signup.py` is the template).

**Needs your decision.**
- `docs/accounts.md` says passwords need "at least 10 characters", but
  `signup.py:18` checks `len(password) < 8`. Should the tests assert 8 or 10?
  Cases B1 to B3 wait for this.

**Scenarios.**

| ID | Category | Input or setup | Expected result | Label |
| --- | --- | --- | --- | --- |
| P1 | Positive | new email, valid password | returns the user, email stored lower-case (`signup.py:24`) | Covered (`test_register_ok`) |
| N1 | Negative | email already registered | raises `DuplicateEmail` | New |
| N2 | Negative | email without `@` | raises `ValueError("invalid email")` (`signup.py:12`) | New |
| N3 | Negative | `"Ann@Example.com"` when `ann@example.com` exists | raises `DuplicateEmail`, because emails are lower-cased first | New |
| B1 | Boundary | password of 7 characters | rejected | Needs decision |
| B2 | Boundary | password of 8 characters | accepted by the code | Needs decision |
| B3 | Boundary | password of 10 characters | accepted | New |

Lockout or rate limiting after repeated sign-ups: not implemented. Listed only
as a question if you want it as a requirement.

**Coverage gaps.** No test checks the duplicate path or the lower-casing.

**Not checked.** Email delivery; the mailer is a separate service.

## Example 2: Write the missing tests

**Request:** "Add unit tests for `cart.applyCoupon`."

**Approach:** Same analysis, then write tests in the existing style, add only
test files, and propose the command.

**Sample answer (synthetic):**

**Target.** `applyCoupon(cart, code)` in `src/cart.js`. Tests use `node:test`
with `assert.strictEqual` (`test/cart.test.js`).

**Test code.** Added four tests to `test/cart.test.js`:
- `applies a percentage coupon to the subtotal`
- `rejects an expired coupon`
- `does not let the total go below zero`
- `rejects a second coupon on the same cart`

**Run.** Not run yet. To run them: `node --test test/cart.test.js`. Shall I?
