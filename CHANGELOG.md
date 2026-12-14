# Changelog

All notable changes are documented here. This project follows
[Semantic Versioning](https://semver.org/) with one version per repository
release.

## [Unreleased]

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
