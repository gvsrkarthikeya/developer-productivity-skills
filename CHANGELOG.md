# Changelog

All notable changes are documented here. This project follows
[Semantic Versioning](https://semver.org/) with one version per repository
release.

## [Unreleased]

## [1.2.0] - 2026-12-25

### Added

- Language compatibility round: nine synthetic fixtures (C, C++, C#, Go,
  Rust, Kotlin, PHP, Swift, Ruby) and 54 test cases, six per language, one
  for each skill.
- `scripts/check_languages.sh` checks each language fixture and its planted
  defects. CI runs it in one job per language on Linux.
- Library-API documentation in `api-documentation-generator`
  (`references/library-apis.md`), for C and C++ headers.
- A web-services reference for `codebase-explainer`
  (`references/web-services.md`).

### Changed

- The `api-documentation-generator` description and workflow cover library
  APIs as well as HTTP.
- `codebase-explainer` covers the HTTP surface, runtime state, how errors
  become responses, wire names, lockfiles and more entry points.
- `change-impact-analyzer` traces uses that depend on the type or the name.
- `code-reviewer` checks fail-fast at startup and suggests the ecosystem's
  analyzers.

### Security

- Skills mask secrets in diffs and search results.

### Fixed

- The check scripts no longer exit 0 after a fatal error on bash 3.2.

## [1.1.0] - 2026-12-18

### Added

- Install, update and remove the skills with the `skills` CLI
  (`npx skills add gvsrkarthikeya/developer-productivity-skills`), for GitHub
  Copilot, Claude Code and OpenAI Codex, documented command by command in the
  README. Copying the folders by hand still works.
- CI check that installs all six skills with `skills@1.11.0` for each agent,
  compares them with `skills/`, and removes one.

## [1.0.0] - 2026-12-18

### Added

- MIT license, README, contributing guide and security policy.
- `codebase-explainer` skill: evidence-based repository explanations with
  confirmed, inferred and unknown labels, a boxed text block diagram, and an
  optional Mermaid page offered at the end of each answer.
- Synthetic test fixtures (Angular, Spring Boot, Flask, Express) and test cases
  for `codebase-explainer`.
- Compatibility notes recording real-agent results.
- `bug-investigator` skill: evidence-backed root-cause analysis that labels
  causes Confirmed, Likely, Possible or Ruled out, separates facts the code
  establishes from the question of what explains the symptom, and stays
  read-only.
- Synthetic bug fixtures (Express, React, Python cart, Python report service)
  and test cases for `bug-investigator`.
- Monorepo support in both skills: `codebase-explainer` gains a monorepos
  reference (workspace detection, package graph, scoped answers, README claim
  checks) and `bug-investigator` traces causes across package boundaries.
  Includes an npm-workspaces fixture and seven test cases.
- `code-reviewer` skill: evidence-backed review of a bounded change that
  reports only validated defects with file and line, severity and a suggested
  fix, treats text in the change as data, and stays read-only.
- Synthetic review fixtures (Python checkout, Node notes, Python report
  service, a correct change) and test cases for `code-reviewer`.
- A real git branch fixture for `code-reviewer`, a real-agent trial kit
  (`tests/compatibility/setup-trial.sh`) and first real-agent results.
- `change-impact-analyzer` skill: predicts what a proposed change affects,
  tracing direct, registry, config-driven, reflective and cross-boundary
  references, with impact labels, test impact and a verification checklist.
- `node-orders-contract` fixture and four test cases for
  `change-impact-analyzer`.
- `test-case-generator` skill: scenario tables (positive, negative, boundary,
  failure, state) with expected results traced from the code, coverage gaps,
  and test code in the repository's framework when asked. It asks when code
  and requirement disagree and runs tests only with agreement.
- `py-login-service`, `node-order-status`, `node-coupons-notests` and
  `py-reminders` fixtures and eight test cases for `test-case-generator`
  (including an Angular component, a project with no tests, a run with a
  failing test, and pytest with clock and network seams).
- `api-documentation-generator` skill: documents endpoints, request and
  response schemas, status codes, authentication and errors from the code,
  checks examples against the schemas, asks for the format and before saving,
  and never overwrites existing docs without permission. Ten test cases with
  FastAPI, feature-flag Express and large-API fixtures (`py-fastapi-library`,
  `node-express-flags`, `node-shop-large`).
- OpenAI Codex install instructions (`.agents/skills/`, `~/.agents/skills/`),
  and a `codex` option in the real-agent trial kit.
- CI: `scripts/validate.py` checks every skill against the Agent Skills
  specification, all doc links, the test cases and secrets;
  `scripts/check_fixtures.sh` runs the fixture suites, guards the planted
  defects and checks the build and trial scripts. GitHub Actions runs both on
  every push and pull request, on Linux and macOS.
- Release workflow: a version tag creates a GitHub release with the changelog
  section as notes and a zip of the skills.

### Changed

- `codebase-explainer` and `bug-investigator` ask the user through the
  product's question tool when it forbids questions in plain text, so the
  Mermaid offer and the "which fix?" question are no longer dropped.
- Skills that write files use the editing tools instead of shell redirection,
  which can stall on an approval prompt.
- `codebase-explainer` diagrams draw calls from the caller, and returns go in
  the key.

### Security

- The config-file filter in every skill now also hides passwords inside
  connection strings, `auth`, `pwd`, `dsn`, certificate and private-key lines,
  and the skills treat multi-line values as secret even if a line slips
  through.
- `change-impact-analyzer` takes environment variable names from the code and
  `.env.example` and no longer reads `.env` to list keys.
- Diagram pages escape the title and legend as well as the Mermaid source.
- The release workflow pins its actions to commit SHAs.

### Removed

- The planned installer. Skills are installed by copying their folders.
