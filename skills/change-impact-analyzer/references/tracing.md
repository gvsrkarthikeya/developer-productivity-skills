# Tracing references that a name search misses

A search for the changed name finds the obvious references. The ones that cause
surprises are reached some other way, or share the name without being related.
Check the kinds below that the codebase actually uses, and say which ones you
checked.

## Contents

- Same name, different thing
- Imports that use something else
- String-keyed and injected references
- Config-driven wiring
- Reflection over fields
- Consumers across a boundary
- Monorepos and packages
- Docs, contracts and generated code
- Tests that hide the change

## Same name, different thing

A field called `total` on an invoice is not the `total` on an order response.
Before you count a match, follow the value back to where it comes from: which
function built the object, which type it has. Record same-name matches you
ruled out as not affected, because the reader will wonder about them.

## Imports that use something else

`const { toSummary } = require('./serialize')` does not depend on `toDto` from
the same file. Check which names each importer actually uses. A namespace
import (`import * as s`, `require('./x')` kept whole) needs a look at which
members are accessed.

## String-keyed and injected references

Service registries, dependency-injection containers, event buses, message
topics, route tables and plugin systems connect code by a string, so the
consumer never imports the provider.

- Find where the provider is registered (`register('tax', tax)`, a provider
  token, a bean name, a topic name) and then search for that key.
- A lookup with a literal key (`get('tax')`) is a confirmed reference once you
  have read the registration.
- A lookup with a computed key (`get(p.service)`) depends on the data behind
  it; follow it to the config or code that sets the key. If you cannot, label
  the consumer Possibly affected and say so.

## Config-driven wiring

Code loaded by name from configuration (`require('./' + name)`, plugin lists,
feature flags, framework auto-discovery) is invisible to an import search. Read
the config that names the modules, then read those modules.

## Reflection over fields

Code that walks an object's fields changes its output when the fields change,
without ever naming them: `Object.keys`, `for ... in`, spreading into another
object, generic serializers, CSV and spreadsheet exporters, form and table
builders, ORM mappings, schema generators. A rename shows up there as a changed
column header, key or label.

## Consumers across a boundary

Frontends, mobile apps, other services, partners, scripts and analytics read an
API, a message or a file by field name, with no import at all.

- Search for the field name and the route or topic in those consumers, in the
  case they use (`totalCents`, `total_cents`, `TotalCents`).
- Match the consumer's request to the route that serves it before you count it.
- A consumer outside the repository cannot be traced. Name it from what the
  repository shows (a README, a webhook list, a client config) and label it
  Unknown.

## Monorepos and packages

Follow imports across packages through the workspace names (`@acme/shared`)
and through re-exports in the package's entry file. If the package is
published, its users outside the repository are Unknown, and the change is a
semantic-versioning question: removing or changing a public name is breaking.

## Docs, contracts and generated code

OpenAPI and GraphQL schemas, protobuf and Avro definitions, JSON schemas,
README examples and changelogs describe the changed part to people and tools
that cannot read the code. They need updating, and clients generated from them
need regenerating.

## Tests that hide the change

A test that replaces the dependency with a stub (a fake service registered in a
registry, a mocked module, a fixture that hard-codes the old shape) keeps
passing after the change and gives false comfort. Say which tests do this, and
which real behavior then has no test.
