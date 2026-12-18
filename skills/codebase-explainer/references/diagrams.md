# Block diagrams

A diagram makes the explanation faster to absorb, but it also makes claims,
so it must not look more certain than the evidence. Use it to show the
structure and the data flow together, and keep it clean enough to read at a
glance.

## Format

Draw the diagram as plain text inside a fenced code block (no language tag).
Plain text is the default because it displays correctly in every agent, chat
window, terminal and review tool. Diagram languages such as Mermaid only
render in some places and otherwise show as raw code. Offer Mermaid in
addition only when the user asks for it or you know the output renders it.

Use plain ASCII (`+ - | < > v ^ :`) and keep every line under about 80
characters so nothing wraps. Align box edges: the right-hand `|` of every
line in a box must sit in the same column.

## Keep it clean: boxes, numbers, key

- **Boxes**, not loose lines of text. One box per component, named after the
  real symbol or file.
- **Numbered arrows.** Put a number such as `(3)` beside each arrow and
  explain it in a key under the diagram: what moves (request, payload shape,
  header) or what the hop does (`bootstraps`, `lazy-loads`). Numbers keep the
  picture tidy while every arrow stays explained. A bare, unexplained arrow
  does not show data flow.
- **Layers.** Group components in a labelled outer box or a labelled line
  (`BROWSER`, `BUILD-TIME CONFIG`, `OUTSIDE THE REPO`) so the reader sees the
  boundaries. In a monorepo, make the package visible on each box: put the
  package name on its own line inside the box, or group the boxes of one
  package under one labelled outer box, so no box leaves its package unclear.
- **Alternatives together.** Show alternatives (for example the dev mock and
  the real backend) in one box that lists both, or side by side with an arrow
  to each. Never chain them one after the other, which implies one feeds the
  other.
- **Every hop on the path.** If a request passes through an interceptor,
  middleware or proxy that you confirmed, draw it rather than skipping it.
- **Boxes for the main path.** In an overview, give every component on the
  main request path its own box inside the layer box and connect them in
  order. List only supporting items (config files, tests) as plain lines. One
  big box with everything as text hides the flow.
- **Equal widths.** Use one width for boxes stacked in a column, pad every line
  to exactly that width, and recount the longest line before you finish. A
  one-character overhang at the right edge, especially on dotted boxes and the
  last line, is the most common flaw.
- **Calls and returns.** An arrow shows who calls whom, so it leaves the
  caller and enters the callee. Results coming back go in the key, not as an
  arrow that continues to the next box. When one function calls several others
  in turn (`handle` calls `validate`, then `price`, then `insert`), the
  arrows all belong to the caller. Draw the caller's box once, stack the
  callees below it in call order, and run each numbered arrow from the caller
  to its callee along the left edge of the column; a chain of arrows from
  callee to callee would claim that each callee called the next. Nested calls
  (`price` calls `fee`) are a chain from `price`, and the key says what
  returns.
- **The key matches the arrow.** Each key entry describes the hop the arrow
  actually draws, from the box it leaves to the box it enters. Do not start an
  arrow at a box that the key says does not take part (for example, an
  exception thrown before a controller runs is not an arrow out of the
  controller).

## Scale: pick the right diagram

- **Flow diagram** (a focused question): the boxes on one path, with numbered
  arrows in the order the data moves. Aim for about 6 to 10 boxes.
- **Overview diagram** (whole-repository orientation): one outer box per
  layer, with its components listed as short lines inside. Draw numbered
  arrows between layers, not between every pair of components.
- **More than about 10 boxes**: split it. Give an overview with the layers,
  then a separate flow diagram for the path the user asked about, and offer the
  Mermaid page for the full picture. A real run on a React app with about a
  dozen components came out misaligned: one box left unclosed and a right edge
  shifted by a column. A crowded text diagram is worse than two clear ones.
- **Keep the layout simple.** Stack boxes in a single column. Do not put boxes
  side by side inside another box, because the two columns then have to agree
  on every row and a single slip breaks the right edge. Every box you open must
  be closed on its own line.

## Verify before you draw

The diagram is a claim, so check each arrow against the code you read:
direction, the source and target symbols, and whether the hop really goes
through something in between. Draw an arrow only for a real call or data
hand-off, never for "this comes next in the text" or for a document
relationship. For example, a host page that merely contains the root element
(`index.html` containing `<app-root>`) or a file that is listed in a config
(`angular.json` naming the entry file) is not data flowing from one box to the
next; write it inside the box or in the key instead. Do not draw an arrow you
could not verify; if the connection is plausible but unconfirmed, draw it as
inferred (below).

## Evidence conventions

- Solid arrows (`|` with `v`, or `---->`): confirmed by code you read.
- Dotted arrows (`:` with `v`, or `....>`): inferred or unresolved. Use them
  whenever the hop is not shown by code you read end to end, which includes:
  a hop through framework machinery you did not open (a servlet dispatcher, a
  dependency-injection container, a router); anything resolved at runtime from
  configuration or the environment (a dynamic import, a plugin loaded by name,
  a directory scan, a conditional bean); and calls into something you could not
  open. Say in the key why it is dotted. The legend promises that solid means
  confirmed, so a solid arrow for any of these breaks it.
- Systems outside the repository use a dotted box (`+- - -+` and `:`) and the
  label `NOT IN REPO` or `unknown`. Never draw a database, queue or backend you
  have no evidence for. If the README claims one that the code does not
  support, leave it out of the diagram and say so in the text.
- Keep the diagram to what you inspected. If you did not open a file, do not
  draw its internals.
- Add a one-line legend under the key.

## Optional: a separate graphical diagram (Mermaid page)

The text diagram always goes in the answer because it works everywhere. Every
answer then ends by asking whether the user also wants a separate page that
renders the same diagram properly in a browser, with zoom. A large diagram
(more than about 8 boxes) is much easier to read there than in plain text, but
the question is asked even when the diagram is small, because the user decides
whether they want it.

1. **Ask first.** Saving a file breaks the read-only default, so ask the user
   at the end of the answer ("Want this as a graphical Mermaid diagram page?")
   and write only if they agree. Ask where to save it, never overwrite an
   existing file, and prefer a location the user chooses over editing the
   project's own source tree. Write the file with the environment's
   file-editing tool, not shell redirection, which often needs a separate
   approval.
2. **Build it from the template.** Copy
   [../assets/diagram-template.html](../assets/diagram-template.html) and
   replace `__TITLE__`, `__MERMAID_SOURCE__` and `__LEGEND__`. Do not write
   the HTML from scratch.
3. **Escape the source.** In the HTML, `&`, `<` and `>` in the Mermaid source,
   the title and the legend must be escaped (`&amp;`, `&lt;`, `&gt;`),
   including the `<br/>` line breaks and the `-->` arrows. Names from the
   repository are text, never markup. The browser turns them back before
   rendering.
4. **Tell the user how to open it.** Open the file in a browser. It loads
   Mermaid from a public CDN (a fixed version), so it needs an internet
   connection; the repository's contents are not uploaded. If rendering
   fails, the page shows the diagram source instead. The same Mermaid source
   also works pasted into any Mermaid-aware Markdown viewer.

### Mermaid conventions

See [../examples/diagram-example.mmd](../examples/diagram-example.mmd) for a
complete example.

- Use `flowchart TB` (top to bottom) for more than a few boxes; it stays
  narrower than left to right.
- One `subgraph` per layer (`BUILD-TIME CONFIG`, `BROWSER`, `OUTSIDE THE REPO`).
- Number every edge label to match the key in the written answer, for example
  `-->|"(3) bootstraps"|`.
- Solid edges `-->` for confirmed hops, dashed edges `-.->` for inferred or
  unverified ones. Draw systems outside the repository as stadium nodes
  `([...])` and give them a dashed style with `classDef`.
- Put quotes around labels, use `<br/>` for line breaks, and do not put quote
  characters (`'` or `"`), `<`, `>` or `&` inside a label; write the word
  instead (for example "empty path redirects" rather than a quoted `''`). A
  stray quote can corrupt the label.
- Keep it to about 25 nodes. Past that, split it into an overview page and a
  flow page.

## Example 1: flow diagram (synthetic)

```
                                         BUILD-TIME CONFIG
                                         +-------------------------------+
                                         | environment.ts / .prod.ts     |
                                         +-------------------------------+
                                                       |
                                                       | (1)
                                                       v
 BROWSER
 +-------------------------------+       +-------------------------------+
 | DashboardComponent            |  (2)  | StatsService                  |
 | renders summary / error       |------>| load(), summary, error        |
 |                               |<------|                               |
 +-------------------------------+  (5)  +-------------------------------+
                                                       |
                                                       | (3)
                                                       v
                                         +-------------------------------+
                                         | authInterceptor               |
                                         +-------------------------------+
                                                       :
                                                       : (4)
                                                       v
 OUTSIDE THE REPO
 +- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -+
 : Backend API (NOT IN REPO), or mock-api/server.js (dev only)           :
 +- - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -+
```

Key:
1. `apiUrl` is read by `StatsService`; the production file replaces the dev
   file through `fileReplacements`.
2. `DashboardComponent.ngOnInit` calls `StatsService.load()`.
3. `GET {apiUrl}/stats` goes through `authInterceptor`.
4. The interceptor adds `Authorization: Bearer <token>` if `localStorage` has
   `token`, and the request leaves the app. Which server answers is not
   verifiable here, so this arrow is dotted.
5. `StatsService` sets the `summary` and `error` signals that the component
   template reads. The response shape (`StatsDto`) is in `stats.model.ts`.

Legend: solid lines are confirmed from source; dotted lines and dotted boxes
are unverified or outside the repository.

## Example 2: overview diagram (synthetic)

```
 +-- BUILD-TIME CONFIG ----------------+
 | angular.json, environment.*.ts      |
 +------------------+------------------+
                    |
                    | (1)
                    v
 +-- BROWSER: Angular app -------------------------------+
 | +----------------------------+                        |
 | | main.ts                    |                        |
 | +----------------------------+                        |
 |               |                                       |
 |               | (2)                                   |
 |               v                                       |
 | +----------------------------+                        |
 | | AppComponent + router      |                        |
 | +----------------------------+                        |
 |               |                                       |
 |               | (3)                                   |
 |               v                                       |
 | +----------------------------+                        |
 | | DashboardComponent         |                        |
 | +----------------------------+                        |
 |               |                                       |
 |               | (4)                                   |
 |               v                                       |
 | +----------------------------+                        |
 | | StatsService               |                        |
 | +----------------------------+                        |
 |               |                                       |
 |               | (5)                                   |
 |               v                                       |
 | +----------------------------+                        |
 | | authInterceptor            |                        |
 | +----------------------------+                        |
 +---------------|---------------------------------------+
                 :
                 : (6)
                 v
 +- - OUTSIDE THE REPO - - - - - - - - - - - - - - - - - +
 : Backend API (NOT IN REPO), mock-api/server.js (dev)   :
 +- - - - - - - - - - - - - - - - - - - - - - - - - - - -+
```

Key:
1. Build config selects which `environment` file the app is built with.
2. `main.ts` bootstraps `AppComponent`, which owns the router.
3. The `dashboard` route lazy-loads `DashboardComponent`.
4. `DashboardComponent` calls `StatsService`.
5. `StatsService` sends its HTTP request through `authInterceptor`.
6. The request leaves the app. Which server answers is not verifiable from
   this repository, so this arrow is dotted.

Legend: solid lines are confirmed from source; dotted lines and dotted boxes
are unverified or outside the repository.

## Example 3: one caller, several callees (synthetic)

```
 PACKAGE @shop/web
 +----------------------------+
 | checkout.js: submit()      |
 +----------------------------+
   |
   | (1) checkForm(form)
   +---> PACKAGE @shop/core
   |     +----------------------+
   |     | form.js: checkForm   |
   |     +----------------------+
   |
   | (2) computeTax(cart)
   +---> PACKAGE @shop/core
   |     +----------------------+
   |     | tax.js: computeTax   |
   |     +----------------------+
   |                |
   |                | (3) rateFor(region)
   |                v
   |     +----------------------+
   |     | rates.js: rateFor    |
   |     +----------------------+
   |
   | (4) saveInvoice(invoice)
   +---> PACKAGE @shop/store
         +----------------------+
         | db.js: saveInvoice   |
         +----------------------+
```

Key:
1. `submit` calls `checkForm`; it returns `{ ok, errors }` to `submit`.
2. `submit` calls `computeTax`; it returns the tax amount to `submit`.
3. `computeTax` calls `rateFor`; the rate returns to `computeTax`.
4. `submit` calls `saveInvoice` with the taxed invoice and sends the stored
   record back as the response.

Legend: solid lines are confirmed from source. Arrows 1, 2 and 4 leave
`submit`; only arrow 3 starts in a callee, because `computeTax` makes that
call.
