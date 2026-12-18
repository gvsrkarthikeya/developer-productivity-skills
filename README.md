# developer-productivity-skills

**OpenAgentSkills** is an open-source collection of reusable AI agent skills
for developer productivity, with integrations for Claude Code and GitHub
Copilot.

> **Status: pre-release.** All six v1.0 skills are available in
> `skills/` and can be installed by hand. They are tested on synthetic
> fixtures and have early real-agent results; nothing is released yet.

## Goals

- Evidence over assumptions: skills separate confirmed facts, inferences and unknowns.
- Safe by default: read-only behavior, no telemetry, no source-code uploads.
- Independently installable skills built on the open
  [Agent Skills specification](https://agentskills.io/specification).
- Compatibility that is tested, not assumed.

## v1.0 skills

| Skill | Purpose | Status |
| --- | --- | --- |
| `codebase-explainer` | Explain how an unfamiliar repository works, with a text block diagram and an optional Mermaid page. | Available |
| `bug-investigator` | Investigate a reported defect with evidence-backed root-cause analysis. | Available |
| `code-reviewer` | Review a bounded code change (PR, branch, diff) for actionable defects. | Available |
| `change-impact-analyzer` | Identify what a proposed change may affect, with confirmed vs possible impact and a verification checklist. | Available |
| `test-case-generator` | Design test scenarios from the actual implementation, and write tests in the repo's own framework when asked. | Available |
| `api-documentation-generator` | Document existing APIs from source, schemas and contracts, as Markdown or OpenAPI. | Available |

## Supported agents

| Agent | Project scope | Personal scope | Status |
| --- | --- | --- | --- |
| Claude Code | `.claude/skills/` | `~/.claude/skills/` | Not yet tested |
| GitHub Copilot in VS Code (agent mode) | `.github/skills/` | `~/.copilot/skills/` | Early results: skills are picked automatically; see [tests/compatibility](tests/compatibility) |
| GitHub Copilot CLI | `.github/skills/` | `~/.copilot/skills/` | Not yet tested |

GitHub documents Agent Skills support for the Copilot cloud agent, Copilot
code review and the Copilot app. These are not yet tested by this project, so
no compatibility is claimed for them.

## Installation

An installer is planned. Until it exists, copy the whole skill directory, not
only `SKILL.md`, into one of the locations above. For example, for one project
using Copilot:

```sh
mkdir -p /path/to/project/.github/skills
cp -R skills/codebase-explainer /path/to/project/.github/skills/
```

Install each skill in only one project location. Copilot also reads
`.claude/skills/`, so a copy in both `.github/skills/` and `.claude/skills/`
makes it appear twice.

## Testing

- `tests/test-cases/` holds the test prompts and expectations, and
  `tests/fixtures/` the small synthetic repositories they run against.
- `tests/compatibility/` records results observed in real products, and
  [real-agent-trial.md](tests/compatibility/real-agent-trial.md) explains how
  to run a trial yourself.

## Safety

Skills are read-only by default. They must not reveal secrets, upload source
code, install dependencies or run destructive actions without confirmation.
The one exception is `bug-investigator`: when you ask it to fix a problem, it
edits code, and only once the root cause is confirmed.
See [SECURITY.md](SECURITY.md).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
