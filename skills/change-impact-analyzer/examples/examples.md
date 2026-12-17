# Examples

Both examples use invented projects. The files, symbols and values are
illustrative only; a real answer must cite files actually read. The point is
the method, not the specific dependents.

## Example 1: What could break if we change this API response?

**Request:** "We want to rename `price` to `unitPrice` in the `/api/products`
response. What could break?"

**Approach:** Read the serializer that builds the response, then search for
the field and the route in every consumer: server code, the web app, scripts,
docs and tests. Check each match is the same `price`. Look for code that walks
the response's fields.

**Sample answer (synthetic):**

**The change.** The JSON field `price` in the `/api/products` response,
built by `toProductDto` in `api/products/dto.py`, is renamed to `unitPrice`.
The value and its unit stay the same.

**Summary.** Four places are confirmed affected and one is possibly affected.
The biggest risk is the mobile app, which the repository cannot show. Sending
both names for one release would keep it compatible.

**Impact.**

- **Confirmed affected**
  - `web/src/ProductCard.tsx:22` reads `product.price` from `GET
    /api/products`. After the change it renders `undefined`.
  - `api/products/feed.py:15` calls `toProductDto` and writes the result to
    the partner XML feed, so the `<price>` element is renamed.
  - `docs/openapi.yaml:48` declares `price` as required.
  - `tests/test_dto.py:9` asserts `dto["price"] == 9.99` and will fail.
- **Possibly affected**
  - `api/export/sheets.py:30` writes `dto.keys()` as column headers, so the
    header changes from `price` to `unitPrice`. Whether anything reads that
    header is not visible here.
- **Not affected**
  - `api/orders/dto.py:12` has its own `price` field on order lines, built from
    the order model, not from `toProductDto`.
  - `api/products/admin.py` imports `dto.py` but only uses `toProductSummary`.
- **Unknown**
  - The iOS app (named in `README.md`) calls `/api/products` from another
    repository.

**Tests.** `test_dto.py` will fail. No test covers the web card or the partner
feed. I did not run the tests.

**Compatibility and migration.** Old app versions keep reading `price`. Send
both fields until the app is updated, then remove `price`.

**Not traced.** Partners that parse the XML feed, and anything that reads the
exported sheet.

**Verification checklist.**
1. Add `unitPrice` and keep `price` for one release.
2. Update `ProductCard.tsx`, `openapi.yaml` and `test_dto.py`.
3. Ask the iOS team which field the app reads, and when it can switch.
4. Tell feed partners about the renamed element, or keep `<price>` in the feed.
5. Remove `price` once the app and partners have moved.

## Example 2: Which components depend on this shared service?

**Request:** "Which components depend on the `currency` service? We want to
make `convert` async."

**Approach:** Read the service and how it is registered. Search for direct
imports and for the registry key. Follow config-driven plugin loading. For
each caller, check whether it awaits the result.

**Sample answer (synthetic):**

**The change.** `currency.convert(amount, to)` will return a promise instead
of a number. Every caller that uses the result without awaiting it breaks.

**Impact.**

- **Confirmed affected**
  - `cart/total.js:8` imports `currency` and adds the result of `convert` to
    a number. After the change it adds a promise and returns a string like
    `"10[object Promise]"`.
  - `invoice/render.js:31` gets the service with `services.get('currency')`,
    which `services/index.js:5` registers, and formats the result with
    `toFixed`. That call will throw.
- **Possibly affected**
  - `plugins/loader.js:12` loads plugins named in `config/plugins.json` and
    passes each one the service named in its `service` field. The config gives
    `currency` to `fxBanner`, but other environments may use another config
    file, which I could not see.
- **Not affected**
  - `legacy/currencyTable.js` has "currency" in its name but never uses the
    service.

**Tests.** `test/total.test.js` will fail. `test/invoice.test.js` registers a
stub service that returns a number, so it keeps passing and hides the change.

**Verification checklist.**
1. Add `await` in `cart/total.js` and `invoice/render.js`, and make their
   callers async.
2. Replace the stub in `invoice.test.js` with an async one.
3. Check the plugin configs in every environment for `currency`.
