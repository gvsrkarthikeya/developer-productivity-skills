# Monorepos and multi-package repositories

A monorepo packs several apps and libraries into one repository. Explaining it
well means knowing which package the question is about, how the packages depend
on each other, and which of the README's claims about the architecture are
actually true.

## Contents

- Recognize one
- Map the packages
- Scope the question
- Shared code and package boundaries
- Diagrams

## Recognize one

Confirm it from a manifest. Folder names such as `apps/`, `packages/` or
`services/` are only hints.

- JavaScript and TypeScript: a `workspaces` field in the root `package.json`,
  `pnpm-workspace.yaml`, `lerna.json`, `nx.json` with `project.json` files, or
  `turbo.json`.
- Java and Kotlin: `<modules>` in a parent `pom.xml`, or `include` in
  `settings.gradle` or `settings.gradle.kts`.
- Go: `go.work`. Rust: a `[workspace]` table in the root `Cargo.toml`.
- Python: several `pyproject.toml` files, or a uv or Poetry workspace.
- .NET: a solution file that lists several projects.

An orchestrator's config file (`turbo.json`, `nx.json`) being present does not
prove the repository uses it. Check that the tool is a declared dependency or
that a script runs it before you say the repository is "built with" it.

## Map the packages

- List the members from the workspace globs, and confirm each one exists.
- Note each package's name from its own manifest. Internal dependencies are the
  names that match another member, often with version `*`, `workspace:*` or a
  path reference.
- Confirm the declared dependencies against the real imports. A dependency that
  is declared but never imported, and one that is imported but never declared,
  are both worth reporting.
- Tell apps from libraries: an app has an entry point or a start script, and a
  library is imported by others.
- A package that no other member imports is unused. Say so only after you
  checked the other members.

## Scope the question

- Start at the package the question names, or at the entry point of the app it
  concerns. Follow internal imports into other packages only as far as the flow
  goes.
- For a focused question, do not explain every package. State which packages you
  did not inspect, so the reader knows the answer's reach.
- For an overview, give the package graph first (who depends on whom), then one
  line per package.
- Each app has its own entry point. List them all and trace the one that matters.

## Shared code and package boundaries

- Behavior in a shared package applies to every package that uses it. Name the
  dependents you confirmed from their imports.
- Do not assume that packages share a database, a deployment, a runtime or a
  process. Separate apps are usually separate processes, and an in-memory store
  inside a shared package exists once per process. Treat what that implies as an
  inference unless the code shows how the apps are connected.
- READMEs often describe an intended architecture, such as services with their
  own databases talking over a message queue. Check each claim against the
  manifests and the code, and report the ones that do not hold.
- Workspace dependencies resolve through the package manager's linking. If
  `node_modules` is not present, say that resolution depends on installing.

## Diagrams

Group boxes by package: one labelled box per package, joined by the confirmed
imports and calls. For an overview, draw the packages as boxes with the
dependency edges and leave their internals to the text. For a flow, draw the
boxes on the path, grouped by package, and keep to one flow per diagram.
