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

## Installation

An installer is planned. Until then, install a skill by copying its whole
folder from `skills/` (including its `references/`, `examples/` and `assets/`
subfolders, not only `SKILL.md`) into a skills folder your agent reads.

### 1. Get the skills

```sh
git clone https://github.com/gvsrkarthikeya/developer-productivity-skills.git
cd developer-productivity-skills
```

### 2. Choose where to install

| Agent | One project (shared with your team through the repo) | All your projects (only you) |
| --- | --- | --- |
| GitHub Copilot (VS Code agent mode, Copilot CLI) | `<project>/.github/skills/` | `~/.copilot/skills/` |
| Claude Code | `<project>/.claude/skills/` | `~/.claude/skills/` |

- **Project install:** the skills travel with the repository, so everyone who
  opens the project gets them. Commit the folder if you want that.
- **Personal install:** the skills are available in every project you open,
  but only on your machine.

### 3. Copy the skills

macOS and Linux, one skill into one project for Copilot:

```sh
mkdir -p /path/to/project/.github/skills
cp -R skills/codebase-explainer /path/to/project/.github/skills/
```

All six skills, for yourself only, for Claude Code:

```sh
mkdir -p ~/.claude/skills
cp -R skills/* ~/.claude/skills/
```

Windows (PowerShell), all six skills for yourself, for Copilot:

```powershell
New-Item -ItemType Directory -Force "$HOME\.copilot\skills" | Out-Null
Copy-Item -Recurse -Force skills\* "$HOME\.copilot\skills\"
```

Replace the destination with any folder from the table in step 2.

### 4. Check that the agent sees them

- **VS Code (Copilot agent mode):** open a new chat in agent mode, run
  **Chat: Open Customizations** from the Command Palette and select
  **Skills**, or type `/` in the chat box. The skills should be listed.
- **Claude Code or Copilot CLI:** start a new session and ask "What skills do
  you have available?".

Then ask for something a skill covers, for example "Walk me through how this
repo is put together". The agent picks the matching skill by itself; you can
also name it, for example "Use the code-reviewer skill on my branch".

### Update or remove

- **Update:** pull the latest version of this repository, delete the old skill
  folder from where you installed it, and copy it again.
- **Remove:** delete the skill folder.

### Avoid duplicates

Install each skill in only one place per agent. Copilot also reads
`.claude/skills/` in a project, so a skill in both `.github/skills/` and
`.claude/skills/` appears twice. If you have both a personal and a project
copy, remove one so you always know which version is running.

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
