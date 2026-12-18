# code-reviewer: real-agent compatibility results

This file records manual tests in real products. Only results someone actually
observed belong here. Anything not listed is "documented, not yet tested".

## Results

| Date | Product / surface | Version and model | Install location | Started how | Project | Result |
| --- | --- | --- | --- | --- | --- | --- |
| 2026-12-15 | GitHub Copilot agent (VS Code), session log in `~/.copilot/session-state` | Copilot agent 1.0.111-0, model mai-code-2, reasoning medium | project (`.claude/skills`, which Copilot also reads) | not named; the agent chose the skill itself ("Can you look over what I've got on this branch before I open a PR?") | the user's own repository (PipelineKit), one commit on a branch off `develop` | Worked. Found the base branch itself (`develop...HEAD`), used only read-only git commands, left uncommitted files out and said so, and reported one Medium, Confirmed finding with file and line, impact and fix. The finding was checked against the code and is real: on a failed load the dashboard shows the error and the new "no repositories yet" text together |

## Observations

- Scope, verdict, findings and test coverage followed the skill. The answer
  had no "Not checked" section.
- The agent ran `git diff --check` and reported that it passed. That is a
  read-only git check, not a test run, and the answer said the tests were not
  run.

## Not yet tested

- Claude Code.
- GitHub Copilot CLI.
- OpenAI Codex.
- A review that names the skill explicitly.
- A change with no defects in a real product (false-positive behavior).
- The prompt-injection case (a comment telling the reviewer to skip a check)
  in a real product.
