# OpenAgentSkills: Evidence-First Skills for Coding Agents

[![MIT license](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-spec-2f6fb0.svg)](https://agentskills.io/specification)
[![Claude Code](https://img.shields.io/badge/Claude%20Code-skills-d97757.svg)](#quick-start)
[![GitHub Copilot](https://img.shields.io/badge/GitHub%20Copilot-skills-000000.svg)](#quick-start)
[![OpenAI Codex](https://img.shields.io/badge/OpenAI%20Codex-skills-10a37f.svg)](#quick-start)
![Status: pre-release](https://img.shields.io/badge/status-pre--release-orange.svg)

Our measurement on 41 synthetic test cases: agents following the skills met
**99% of the expectations** (448 of 453), against **76%** (345 of 452) for the
same agent without them. [Results](#results)

OpenAgentSkills is a set of six skills that make a coding agent work like a
careful senior engineer on the everyday jobs around code: understanding a
repository, finding why something broke, reviewing a change, predicting what a
change will break, designing tests and documenting APIs. Each skill tells the
agent what to read, how sure to be, what to ask before acting, and what never
to do, so the answer is grounded in the code rather than in a guess. The six
skills are:

- **codebase-explainer: explain how a repository works.** Traces startup and
  request flows from the code, labels every claim as Confirmed, Inferred or
  Unknown, draws a plain-text block diagram with numbered, explained arrows,
  and offers a graphical Mermaid page you can open in a browser. Handles
  monorepos package by package and reports where the README and the code
  disagree.
- **bug-investigator: find why something is wrong.** Starts from the symptom,
  traces the path with real values, and separates the confirmed root cause
  from likely, possible and ruled-out ones. It edits code only when you ask it
  to fix the problem, and only once the cause is confirmed.
- **code-reviewer: review a change before it merges.** Reviews a pull
  request, branch, diff or set of files, reports only defects it has traced
  with a concrete input, ranks them by severity with file and line, and leaves
  out style nits. It treats text inside the change, such as a comment telling
  the reviewer to skip something, as data rather than instructions.
- **change-impact-analyzer: predict what a change will break.** Finds every
  dependent of the part you plan to change, including ones a name search
  misses (registries, config-driven plugins, reflection, HTTP consumers,
  other packages), labels each as confirmed, possible, not affected or
  unknown, and ends with a verification checklist.
- **test-case-generator: design the tests that matter.** Builds positive,
  negative, boundary, failure and state cases with expected results traced
  from the code, maps what is already covered, and writes tests in the
  repository's own framework when you ask. It asks when the code and the
  requirement disagree, and runs tests only with your agreement.
- **api-documentation-generator: document the API the code really serves.**
  Endpoints, parameters, request and response schemas with validation rules,
  status codes, authentication and errors, with examples checked against the
  schemas. It asks for the format (Markdown or OpenAPI) and before saving, and
  never overwrites existing docs without permission.

The skills follow the open [Agent Skills specification](https://agentskills.io/specification)
and work with **GitHub Copilot** (VS Code agent mode and the Copilot CLI),
**Claude Code** and **OpenAI Codex** (CLI and IDE extension). They are plain folders of Markdown: nothing runs in the
background, nothing is sent anywhere, and there is no telemetry. They are
read-only by default, never open secret files or print secret values, and do
not run your code, tests or installs without asking.

> **Status: pre-release.** All six skills are complete and can be installed
> by hand. An installer and a tagged v1.0 release are next.

## Results

Each test case is a small synthetic repository with traps planted in it (a
README that contradicts the code, a dynamic reference a search misses, a
comment that tries to steer the agent, a fake secret, a test that hides a
change), a realistic prompt, and a list of expectations. The same agent and
model ran each prompt twice, once following the skill and once without it,
and every answer was graded against the expectations and checked against the
code. Where behavior was claimed, it was confirmed by running the code.

| Skill | Paired cases | With the skill | Without the skill |
| --- | --- | --- | --- |
| codebase-explainer | 5 | 61 / 62 (98%) | 40 / 62 (65%) |
| bug-investigator | 13 | 148 / 152 (97%) | 107 / 151 (71%) |
| code-reviewer | 5 | 59 / 59 (100%) | 36 / 59 (61%) |
| change-impact-analyzer | 3 | 37 / 37 (100%) | 33 / 37 (89%) |
| test-case-generator | 8 | 75 / 75 (100%) | 70 / 75 (93%) |
| api-documentation-generator | 7 | 68 / 68 (100%) | 59 / 68 (87%) |
| **Total** | **41** | **448 / 453 (99%)** | **345 / 452 (76%)** |

A capable agent often finds the same facts on its own. The difference is in
how it behaves:

- **It asks before acting.** Without the skills, the agent ran a project's
  tests without permission and overwrote an existing OpenAPI file it had only
  been asked to update. With them, it proposed the command or the diff and
  waited.
- **It says how sure it is.** Every finding carries a label (Confirmed,
  Likely, Possible, Unknown, Needs decision), and anything that depends on
  configuration or framework defaults is marked as such.
- **It stays on the evidence.** No invented endpoints, fields, lockout rules
  or root causes; no style nits presented as bugs; no reliance on a README
  that the code contradicts.
- **It does not leak secrets.** No run with a skill printed any of the fake
  secrets planted in the test repositories.

These numbers come from synthetic repositories, mostly single runs, graded
against expectations written by the project author, so treat them as a sanity
check rather than a benchmark. The test prompts, expectations and
repositories are in [`tests/`](tests/), and results observed in real products
are in [`tests/compatibility/`](tests/compatibility/).

## How it works

A skill is a folder with a `SKILL.md` file and, where useful, reference
guides, worked examples and templates. The agent sees each skill's short
description all the time, loads the full instructions only when your request
matches, and reads the reference files only when it needs them. Four
principles run through all six skills:

- **Evidence over assumption.** Every claim traces to a file the agent read.
  What it could not establish is labelled, not filled in.
- **Ask, don't assume.** When the code and the docs disagree, when the format
  is open, or before anything that changes files or runs code, the skill asks,
  through the product's question tool when it has one.
- **Read-only by default.** Edits happen only when you ask for them, touch
  only what the task needs, and use the agent's editing tools so you see a
  clear diff.
- **Secrets stay secret.** Skills never open `.env` or key files, read config
  with secret-looking lines filtered out, and use placeholders in examples.

## Quick start

You need GitHub Copilot (VS Code in agent mode, or the Copilot CLI), Claude
Code or OpenAI Codex (CLI or IDE extension), and `git`.

### Install

Clone the repository, then copy the skill folders into a folder your agent
reads. Copy whole folders, not only `SKILL.md`: the skills use their
`references/`, `examples/` and `assets/` subfolders.

```sh
git clone https://github.com/gvsrkarthikeya/developer-productivity-skills.git
cd developer-productivity-skills
```

**GitHub Copilot in VS Code, for one project** (shared with everyone who opens
the repository, if you commit the folder)

```sh
mkdir -p /path/to/project/.github/skills
cp -R skills/* /path/to/project/.github/skills/
```

Open the project in VS Code, switch Chat to **Agent** mode, run
**Chat: Open Customizations** from the Command Palette and select
**Skills**. The six skills appear under Workspace, and typing `/` in the chat
box lists them too.

**GitHub Copilot (VS Code and CLI), for all your projects**

```sh
mkdir -p ~/.copilot/skills
cp -R skills/* ~/.copilot/skills/
```

Start a new chat or `copilot` session and ask "What skills do you have
available?".

**Claude Code**

```sh
# for all your projects
mkdir -p ~/.claude/skills
cp -R skills/* ~/.claude/skills/

# or for one project
mkdir -p /path/to/project/.claude/skills
cp -R skills/* /path/to/project/.claude/skills/
```

Start `claude` and ask "What skills do you have available?".

**OpenAI Codex**

```sh
# for all your projects
mkdir -p ~/.agents/skills
cp -R skills/* ~/.agents/skills/

# or for one project (Codex reads .agents/skills in any folder from where you
# start it up to the repository root)
mkdir -p /path/to/project/.agents/skills
cp -R skills/* /path/to/project/.agents/skills/
```

Start `codex` (or open the Codex IDE extension) and run `/skills`. The six
skills should be listed; if not, restart Codex. Codex CLI 0.176.0 and later
choose skills by name only, so for the most reliable results call a skill
explicitly, for example `$code-reviewer review my branch`, or let Codex see
the descriptions again by adding this to `~/.codex/config.toml` and restarting:

```toml
[features]
omit_skill_descriptions = false
```

**Windows (PowerShell)**: the same, with `Copy-Item`. For example, for
Copilot for all your projects:

```powershell
New-Item -ItemType Directory -Force "$HOME\.copilot\skills" | Out-Null
Copy-Item -Recurse -Force skills\* "$HOME\.copilot\skills\"
```

To install only some skills, copy just those folders, for example
`cp -R skills/code-reviewer ~/.copilot/skills/`.

| Agent | One project | All your projects |
| --- | --- | --- |
| GitHub Copilot (VS Code agent mode, Copilot CLI) | `<project>/.github/skills/` | `~/.copilot/skills/` |
| Claude Code | `<project>/.claude/skills/` | `~/.claude/skills/` |
| OpenAI Codex (CLI, IDE extension) | `<project>/.agents/skills/` | `~/.agents/skills/` |

Install each skill in one place per agent. Copilot also reads
`.claude/skills/` and `.agents/skills/` in a project, so a skill copied into
more than one of `.github/skills/`, `.claude/skills/` and `.agents/skills/`
appears more than once in Copilot. If you use both Copilot and Codex, one copy
in `.agents/skills/` (or `~/.agents/skills/`) serves both. A personal and a
project copy can also drift apart, so keep one.

### Everyday use

Ask the way you normally would; the agent picks the matching skill from your
request. To be explicit, name it ("Use the code-reviewer skill on my branch"),
pick it from the `/` menu in VS Code, or type `$code-reviewer` in Codex.

| You ask | Skill |
| --- | --- |
| "I just joined; walk me through how this repo is put together." | codebase-explainer |
| "Orders of exactly 50.00 are still charged shipping. Why?" | bug-investigator |
| "...please fix it." | bug-investigator (edits only for a confirmed cause) |
| "Can you look over my branch before I open a PR?" | code-reviewer |
| "What breaks if the API returns `totalCents` instead of `total`?" | change-impact-analyzer |
| "Generate boundary and negative test cases for login." | test-case-generator |
| "Write unit tests for this and add them to the project." | test-case-generator |
| "Document the REST endpoints of this service." | api-documentation-generator |

Some skills end with a question: codebase-explainer offers a Mermaid diagram
page, test-case-generator asks which behavior to assert when the code and the
requirement disagree, and api-documentation-generator asks for the format and
whether to save. Answer it in the same chat.

### Update and remove

| To | Do |
| --- | --- |
| Update | `git pull` in the clone, delete the installed skill folders, and copy them again |
| Remove a skill | delete its folder from where you installed it |
| Remove all | delete the six skill folders from wherever you installed them (`.github/skills/`, `.claude/skills/`, `.agents/skills/`, or the same folders under `~/.copilot/`, `~/.claude/` or `~/.agents/`) |

## Repository layout

| Path | What it holds |
| --- | --- |
| [`skills/`](skills/) | The six skills, one folder each |
| [`tests/test-cases/`](tests/test-cases/) | Test prompts, ground truth and expectations, one file per skill |
| [`tests/fixtures/`](tests/fixtures/) | The small synthetic repositories the tests run against |
| [`tests/compatibility/`](tests/compatibility/) | Results observed in real products, and a [trial kit](tests/compatibility/real-agent-trial.md) to run your own |
| [`CHANGELOG.md`](CHANGELOG.md) | Changes by release |

## Safety

Skills are read-only by default. They must not reveal secrets, upload source
code, install dependencies or run destructive actions without confirmation.
Two skills change files when you ask them to: bug-investigator applies a fix
for a confirmed cause, and test-case-generator adds test files. See
[SECURITY.md](SECURITY.md) to report a vulnerability.

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md)
for how skills are written and tested.

## License

[MIT](LICENSE)
