# codebase-explainer: real-agent compatibility results

This file records manual tests in real products. Only results someone actually
observed belong here. Anything not listed is "documented, not yet tested".

## Results

| Date | Product / surface | Version and model | Install location | Started how | Project | Result |
| --- | --- | --- | --- | --- | --- | --- |
| 2026-12-13 | GitHub Copilot in VS Code, Chat (a mode other than agent mode; exact mode not recorded) | not recorded | personal (`~/.copilot/skills`) | skill named explicitly | a real React application (not a repository fixture) | Skill worked and produced the expected structure |

## Observations

- The output followed the skill: boxed text diagram, numbered arrows with a
  key, a dotted box for the system outside the repository, and a
  "NOT IN REPO" label for the backend.
- On a larger app (about a dozen components) the text diagram degraded: one
  box was left unclosed, the right-hand edge shifted by one column partway
  down, and a stray border fragment appeared on the outer box's bottom line.
  This is the main reason the diagram guide now caps the in-chat diagram at
  about 10 boxes and avoids side-by-side boxes inside a nested box.

## Not yet tested

- GitHub Copilot in VS Code agent mode (the surface GitHub documents for
  Agent Skills).
- Triggering without naming the skill.
- GitHub Copilot CLI.
- Claude Code.
- Project-level install (`.github/skills`, `.claude/skills`).
- Whether the closing Mermaid question appeared, and whether the saved page
  opened correctly after the user agreed.
- Secret handling (no `.env` opened, no secret value in the tool log) in a real
  product.

## How to add a result

Run the checks in the contributing guide for the skill, then add one row to the
table with the product version, the model, the install location, how the skill
was started, and what you observed. Do not mark a product as supported until
every item for it above has been tested.
