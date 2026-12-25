# OpenAgentSkills: Evidence-First Skills for Coding Agents

[![CI](https://github.com/gvsrkarthikeya/developer-productivity-skills/actions/workflows/ci.yml/badge.svg)](https://github.com/gvsrkarthikeya/developer-productivity-skills/actions/workflows/ci.yml)
[![MIT license](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-spec-2f6fb0.svg)](https://agentskills.io/specification)
[![Claude Code](https://img.shields.io/badge/Claude%20Code-skills-d97757.svg)](#quick-start)
[![GitHub Copilot](https://img.shields.io/badge/GitHub%20Copilot-skills-000000.svg)](#quick-start)
[![OpenAI Codex](https://img.shields.io/badge/OpenAI%20Codex-skills-10a37f.svg)](#quick-start)
[![Release](https://img.shields.io/github/v/release/gvsrkarthikeya/developer-productivity-skills)](https://github.com/gvsrkarthikeya/developer-productivity-skills/releases)

Our measurement on 41 synthetic test cases: agents following the skills met
**99% of the expectations** (448 of 453), against **76%** (345 of 452) for the
same agent without them. [Results](#results)

OpenAgentSkills is a set of six skills that make a coding agent work like a
careful senior engineer on the everyday jobs around code: understanding a
repository, finding why something broke, reviewing a change, predicting what a
change will break, designing tests and documenting APIs. Each skill tells the
agent what to read, how sure to be, what to ask before acting, and what never
to do, so the answer is grounded in the code rather than in a guess.

| command | job | what it does |
| --- | --- | --- |
| `/codebase-explainer` | Codebase Guide | Traces how the repository starts and how a request flows through it, labels every claim Confirmed, Inferred or Unknown, draws a text block diagram with numbered arrows, and offers a Mermaid page you can open in a browser. Says where the README and the code disagree. |
| `/bug-investigator` | Bug Investigator | Starts from the symptom, traces the path with real values, and separates the confirmed root cause from likely, possible and ruled-out ones. Fixes the code only when you ask, and only for a confirmed cause. |
| `/code-reviewer` | Code Reviewer | Reviews a pull request, branch, diff or set of files. Reports only defects it traced with a concrete input, ranked by severity with file and line and a suggested fix. No style nits, and instructions hidden in the change are treated as data. |
| `/change-impact-analyzer` | Impact Analyst | Finds everything that depends on the part you plan to change, including what a name search misses (registries, config-driven plugins, reflection, HTTP consumers, other packages), labels each as confirmed, possible, not affected or unknown, and ends with a verification checklist. |
| `/test-case-generator` | Test Designer | Builds positive, negative, boundary, failure and state cases with expected results traced from the code, maps what is already covered, and writes tests in your own framework when you ask. Asks when the code and the requirement disagree, and runs tests only with your agreement. |
| `/api-documentation-generator` | API Technical Writer | Documents the HTTP endpoints the code really serves, and library APIs such as C and C++ headers: parameters, request and response schemas with validation rules, status codes, authentication and errors, with examples checked against the schemas. Asks for the format (Markdown or OpenAPI) and never overwrites existing docs without permission. |

In VS Code and Claude Code, type the command or pick it from the `/` menu; in
Codex, type it with `$` instead of `/` (for example `$code-reviewer`). You can
also just ask in your own words and let the agent pick the skill.

The skills follow the open [Agent Skills specification](https://agentskills.io/specification)
and work with **GitHub Copilot** (VS Code agent mode and the Copilot CLI),
**Claude Code** and **OpenAI Codex** (CLI and IDE extension). They are plain folders of Markdown: nothing runs in the
background, nothing is sent anywhere, and there is no telemetry. They are
read-only by default, never open secret files or print secret values, and do
not run your code, tests or installs without asking.

> **Status: v1.1.0.** All six skills are complete. See the
> [changelog](CHANGELOG.md) for what is in each release.

## How to use it

The skills do not depend on each other, so run any one on its own whenever you
need it. Over the life of a change they tend to come in this order:

```
explain -> investigate -> review -> predict impact -> design tests -> document
```

An example: [`tests/fixtures/js-monorepo`](tests/fixtures/js-monorepo), a small
npm-workspaces shop with an API, a background worker and shared packages, with
a few problems planted in it. Every result below is what the skills produced
on it in our tests, so you can open the folder and try the same prompts.

1. **`/codebase-explainer`** "Give me an overview of this monorepo." It maps the
   five packages and who uses whom, and reports what the README gets wrong:
   there is no Kafka, no database per service and no Turborepo build in the
   code, and the shared "database" is an in-memory map, so the API and the
   worker, started as separate processes, would not see each other's orders.
   It also flags an unused package, an unused dependency and one that is used
   but never declared, then offers the diagram as a Mermaid page.
2. **`/bug-investigator`** "Orders of exactly 50.00 are still charged 5.99
   shipping. Why?" Confirmed root cause: `packages/shared/src/shipping.js`
   uses `subtotal > 50` where the package README promises free shipping from
   50.00. Two items at 25.00 give a subtotal of 50, shipping 5.99 and a total
   of 55.99, and the worker's FREE or PAID label is wrong for the same orders.
   Say "fix it" and it changes `>` to `>=` in the shared package, adds
   boundary tests beside it, leaves the apps untouched, and tells you how to
   verify.
3. **`/code-reviewer`** "Review my branch before I open a PR." On a feature
   branch (build it with
   [`tests/fixtures/git-review-repo/build.sh`](tests/fixtures/git-review-repo/build.sh)),
   it compares against `main` from where the branch started, so a later fix on
   `main` is not mistaken for something the branch reverts. It reports a bulk
   endpoint with no admin check (Critical) and a batch that is not
   all-or-nothing despite what the commit message says (High), each traced
   with a real input, plus an uncommitted debug line that logs the request.
4. **`/change-impact-analyzer`** "If `shippingFee` takes a country as a second
   argument, what is affected?" Direct callers in two packages, the API's
   `POST /orders` and a seed script through `priceOrder` (the script imports by
   file path, so a search for the package name misses it), and the fact that
   no request or stored order carries a country yet. Ends with a checklist.
5. **`/test-case-generator`** "Generate test cases for the shipping fee." It
   stops to ask whether exactly 50.00 should ship free (the README) or pay 5.99
   (the code), and gives the cases that do not depend on the answer, such as
   49.99 pays and 50.01 is free. Asked to add them and run `node --test`, it
   reports the real result, 7 passed and 1 failed at 50.00, and keeps the
   failing test instead of weakening it.
6. **`/api-documentation-generator`** "Write API docs for the api app." It asks
   for Markdown or OpenAPI and whether to save, then documents the two real
   endpoints and no others, the `x-api-key` header checked on every request
   (401 `{"error": "unauthorized"}`), the 400 with the actual validation
   messages, and the 404s. It notes that a malformed JSON body crashes the
   server rather than inventing a 400 for it.

You can also point any skill at your own repository straight away: the
explainer is a good first run on a codebase you have just joined.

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

## Language compatibility

The first round covered 54 cases: 9 languages, 6 skills each. Each case ran
once with the skill and once without, before any skill was changed. Each
language has a small synthetic project with a planted bug, a change to
review, a rename to assess, untested code and an API.

| Language | With skill | Without skill |
| --- | --- | --- |
| C | 78/82 (95%) | 63/82 (77%) |
| C++ | 82/83 (99%) | 65/83 (78%) |
| C# | 74/78 (95%) | 62/78 (79%) |
| Go | 76/80 (95%) | 58/80 (73%) |
| Rust | 74/79 (94%) | 58/79 (73%) |
| Kotlin | 76/80 (95%) | 63/80 (79%) |
| PHP | 76/80 (95%) | 60/80 (75%) |
| Swift | 78/81 (96%) | 64/81 (79%) |
| Ruby | 75/76 (99%) | 57/76 (75%) |
| **Total** | **689/719 (95.8%)** | **550/719 (76.5%)** |

These first-round numbers include three corrected expectations, re-graded for
both variants. With the skill, 45 of 54 cases met at least 90% of their
expectations.

Without the skill, three runs wrote documentation files without asking. With
the skill, no run edited the project.

**After fixing the gaps it found.** The round led to these changes:

- codebase-explainer: the HTTP surface, runtime state, how errors become
  responses, wire names, lockfiles, and more entry points.
- change-impact-analyzer: uses that depend on the type or the name.
- api-documentation-generator: now covers library APIs (C/C++ headers) as
  well as HTTP.
- code-reviewer: fail-fast at startup, suggesting the ecosystem's analyzers,
  and secret masking in diffs and searches.

The 12 affected cases were re-run with the skill. All 54 cases now meet at
least 90%, and the total is 706/719 (98.2%). These re-runs are the same cases
that guided the fixes, so they show the gaps closed, not a fresh measurement.
The wording was then made more general, and that last version was not re-run.
Seven earlier cases were re-run as a regression check: 97/97, no regressions.

CI runs the planted-defect checks for every language on Linux
(`scripts/check_languages.sh <lang>`): C and C++ with sanitizers, Go with
`-race`, Rust 1.80 with clippy, .NET 8, Kotlin with JDK 21, PHP 8.2, Swift in
Docker, and Ruby 3.2.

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
Code or OpenAI Codex (CLI or IDE extension). To install with one command you
also need Node.js 22.20 or newer; without Node, you need `git` or the release
zip.

### Install

#### One command (recommended)

The free, MIT-licensed [`skills` CLI](https://github.com/vercel-labs/skills)
downloads the skills from this repository and puts them where your agent
reads them. Run the commands from your project folder. They need Node.js
22.20 or newer; check with `node --version`.

> **Pick one agent per project for Copilot and Claude Code.** Copilot also
> reads `.claude/skills/`, so if you install for both `github-copilot` and
> `claude-code` in the same project, every skill appears twice in Copilot.
> Install for one of them. Copilot and Codex both read `.agents/skills/` and
> `~/.agents/skills/`, so one install for either serves both, in a project or
> with `-g`. If you copied the skills by hand before,
> delete those copies first.

**See which skills are available.** Lists the six skills without installing
anything.

```sh
npx skills add gvsrkarthikeya/developer-productivity-skills --list
```

**Choose from a menu.** With no other flags, the CLI asks which skills, which
agents and where to install, then asks you to confirm.

```sh
npx skills add gvsrkarthikeya/developer-productivity-skills
```

**Install one skill.** Installs only `code-reviewer`.

```sh
npx skills add gvsrkarthikeya/developer-productivity-skills --skill code-reviewer
```

**Install several skills.** Put the names after one `--skill`, separated by
spaces. Skills you already installed stay installed.

```sh
npx skills add gvsrkarthikeya/developer-productivity-skills --skill bug-investigator test-case-generator
```

**Install all six skills.** `'*'` means every skill; keep the quotes.

```sh
npx skills add gvsrkarthikeya/developer-productivity-skills --skill '*'
```

In Windows `cmd`, use double quotes: `--skill "*"`. In PowerShell, `'*'`
works as shown.

**Choose the agent with `-a`.** Without `-a`, the CLI asks or uses the agents
it detects. Name one agent to install for that agent only:

```sh
# GitHub Copilot (VS Code agent mode, Copilot CLI): installs to .agents/skills/
npx skills add gvsrkarthikeya/developer-productivity-skills --skill '*' -a github-copilot

# Claude Code: installs to .claude/skills/
npx skills add gvsrkarthikeya/developer-productivity-skills --skill '*' -a claude-code

# OpenAI Codex (CLI, IDE extension): installs to .agents/skills/
npx skills add gvsrkarthikeya/developer-productivity-skills --skill '*' -a codex
```

**Install for all your projects with `-g`.** Installs into your personal
folders under `~` instead of the current project.

```sh
npx skills add gvsrkarthikeya/developer-productivity-skills --skill '*' -a claude-code -g
```

**Install in CI or a script, without prompts.** `-y` skips the CLI's
confirmations, and `npx -y` skips npx's own question about downloading the
CLI. Name the skills and the agent so nothing is left to a prompt. The
version after `@` pins the CLI; these docs were tested with `skills@1.11.0`.

```sh
npx -y skills@1.11.0 add gvsrkarthikeya/developer-productivity-skills --skill '*' -a github-copilot -y
```

**See what is installed.** Lists the skills in the current project; add `-g`
for your personal folders.

```sh
npx skills list
npx skills list -g
```

Where each agent's skills land:

| Agent | `-a` value | One project | All your projects (`-g`) |
| --- | --- | --- | --- |
| GitHub Copilot (VS Code agent mode, Copilot CLI) | `github-copilot` | `<project>/.agents/skills/` | `~/.agents/skills/` |
| Claude Code | `claude-code` | `<project>/.claude/skills/` | `~/.claude/skills/` |
| OpenAI Codex (CLI, IDE extension) | `codex` | `<project>/.agents/skills/` | `~/.agents/skills/` |

Installing for Claude Code only writes real folders to `.claude/skills/` (or
`~/.claude/skills/` with `-g`) and creates no `.agents/skills/`, so it adds no
duplicates in Copilot unless you also install for `github-copilot`.

GitHub's Copilot docs list both `~/.copilot/skills/` and `~/.agents/skills/`
as personal skill locations, so either works; just don't install the same
skill in both.

The CLI prints "Review skills before use; they run with full agent
permissions." You can read every skill in [`skills/`](skills/) before you
install it.

**Telemetry.** The skills themselves send nothing, but the `skills` CLI sends
anonymous usage telemetry. To turn it off, together with its security-audit
requests, set `DISABLE_TELEMETRY=1` (or `DO_NOT_TRACK=1`):

```sh
DISABLE_TELEMETRY=1 npx skills add gvsrkarthikeya/developer-productivity-skills --list
```

In PowerShell, run `$env:DISABLE_TELEMETRY = "1"` first; in Windows `cmd`,
run `set DISABLE_TELEMETRY=1` first.

Then start your agent and ask "What skills do you have available?" (in Codex,
run `/skills`).

#### Without Node: copy the folders

Clone the repository, then copy the skill folders into a folder your agent
reads. Copy whole folders, not only `SKILL.md`: the skills use their
`references/`, `examples/` and `assets/` subfolders.

```sh
git clone https://github.com/gvsrkarthikeya/developer-productivity-skills.git
cd developer-productivity-skills
```

Or download `openagentskills-vX.Y.Z.zip` from the
[Releases page](https://github.com/gvsrkarthikeya/developer-productivity-skills/releases)
and unzip it; it contains the same `skills/` folder.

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

If you installed with `npx skills`, run these from the same project folder.
Add `-g` to `update` or `remove` to work on your personal folders instead.

**Check for updates.** Reports which installed skills have a newer version,
without changing anything.

```sh
npx skills check
```

**Update all skills.** Updates every installed skill to the latest version.

```sh
npx skills update
```

**Update one skill.** Updates only the skill you name.

```sh
npx skills update code-reviewer
```

**Remove one skill.** Removes it for every agent it was installed for; `-y`
skips the confirmation.

```sh
npx skills remove code-reviewer -y
```

**Remove several skills.** List the names, separated by spaces.

```sh
npx skills remove bug-investigator test-case-generator -y
```

**Remove from your personal folders.** `-g` removes a skill installed with
`-g` (from `~/.claude/skills/` or `~/.agents/skills/`).

```sh
npx skills remove -g code-reviewer -y
```

Without names, `npx skills remove` shows a menu of installed skills to pick
from.

If you copied the folders by hand:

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
| [`scripts/`](scripts/) | `validate.py` (skills against the spec, links, test cases, secrets) and `check_fixtures.sh` (fixture behavior, and installing and removing the skills with `npx skills`), and `check_languages.sh` (the planted defects in each language fixture), run by CI on every push |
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
