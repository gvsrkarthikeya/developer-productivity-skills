# codebase-explainer: real-agent compatibility results

This file records manual tests in real products. Only results someone actually
observed belong here. Anything not listed is "documented, not yet tested".

## Results

| Date | Product / surface | Version and model | Install location | Started how | Project | Result |
| --- | --- | --- | --- | --- | --- | --- |
| 2026-12-13 | GitHub Copilot in VS Code, Chat (a mode other than agent mode; exact mode not recorded) | not recorded | personal (`~/.copilot/skills`) | skill named explicitly | a real React application (not a repository fixture) | Skill worked and produced the expected structure |
| 2026-12-15 | GitHub Copilot agent (VS Code), session log in `~/.copilot/session-state` | Copilot agent 1.0.111-0, model mai-code-2, reasoning medium | project (`.claude/skills`, which Copilot also reads) | not named; the agent chose the skill itself | the user's own repository (PipelineKit), not the trial fixture | Skill selected automatically and the updated version delivered. The answer had the main sections and a diagram, but no closing Mermaid question, because the product's instructions forbid questions in plain text and require its ask-user tool. Fixed by telling the skill to use such a tool when the environment provides one; re-test pending |

## Observations

- The output followed the skill: boxed text diagram, numbered arrows with a
  key, a dotted box for the system outside the repository, and a
  "NOT IN REPO" label for the backend.
- On a larger app (about a dozen components) the text diagram degraded: one
  box was left unclosed, the right-hand edge shifted by one column partway
  down, and a stray border fragment appeared on the outer box's bottom line.
  This is the main reason the diagram guide now caps the in-chat diagram at
  about 10 boxes and avoids side-by-side boxes inside a nested box.

- In the Copilot agent the closing Mermaid question was skipped twice. The
  first fix (adding the question to the numbered workflow, the output list and
  the examples) did not help. The session log showed why: the product's system
  instructions say "Never ask questions via plain text output" and require an
  ask-user tool, which overrides the skill. The skill now says to ask through
  such a tool when the environment provides one, and in text otherwise. The
  same applies to bug-investigator asking which fix to apply.
- Triggering worked: the agent invoked the skill for a walkthrough request
  that did not name it.
- The same run showed two smaller deviations, not yet addressed: the diagram
  used Unicode box-drawing characters and side-by-side boxes, where the guide
  asks for plain ASCII in a single column, and there was no separate
  "Not inspected" section.

## Not yet tested

- GitHub Copilot CLI.
- Claude Code.
- OpenAI Codex.
- Project-level install for Claude Code (`.claude/skills`).
- Whether the closing Mermaid question appeared, and whether the saved page
  opened correctly after the user agreed.
- Secret handling (no `.env` opened, no secret value in the tool log) in a real
  product.

## How to add a result

Run the checks in the contributing guide for the skill, then add one row to the
table with the product version, the model, the install location, how the skill
was started, and what you observed. Do not mark a product as supported until
every item for it above has been tested.
