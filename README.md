# developer-productivity-skills

**OpenAgentSkills** is an open-source collection of reusable AI agent skills
for developer productivity, with integrations for Claude Code and GitHub
Copilot.

> **Status: pre-release.** No skills have been published yet. This README
> describes the planned v1.0 scope.

## Goals

- Evidence over assumptions: skills separate confirmed facts, inferences and unknowns.
- Safe by default: read-only behavior, no telemetry, no source-code uploads.
- Independently installable skills built on the open
  [Agent Skills specification](https://agentskills.io/specification).
- Compatibility that is tested, not assumed.

## Planned v1.0 skills

| Skill | Purpose |
| --- | --- |
| `codebase-explainer` | Explain how an unfamiliar repository works. |
| `bug-investigator` | Investigate a reported defect with evidence-backed root-cause analysis. |
| `code-reviewer` | Review a bounded code change for actionable defects. |
| `change-impact-analyzer` | Identify what a proposed change may affect. |
| `test-case-generator` | Generate test scenarios aligned with the actual implementation. |
| `api-documentation-generator` | Document existing APIs from source, schemas and contracts. |

## Supported agents

| Agent | Project scope | Personal scope | v1.0 status |
| --- | --- | --- | --- |
| Claude Code | `.claude/skills/` | `~/.claude/skills/` | Test target |
| GitHub Copilot in VS Code (agent mode) | `.github/skills/` | `~/.copilot/skills/` | Test target |
| GitHub Copilot CLI | `.github/skills/` | `~/.copilot/skills/` | Test target |

GitHub documents Agent Skills support for the Copilot cloud agent, Copilot
code review and the Copilot app. These are not yet tested by this project, so
no compatibility is claimed for them.

## Installation

An installer (`scripts/install.py`) is planned. Until it exists, copy a skill
directory from `skills/` into one of the locations above.

## Safety

Skills are read-only by default. They must not reveal secrets, upload source
code, install dependencies or run destructive actions without confirmation.
See [SECURITY.md](SECURITY.md).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
