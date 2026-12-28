# Contributing

Thanks for helping improve this project. Quality matters more than quantity:
a skill is accepted only if it measurably improves agent output and stays safe.

## Process

1. Search existing issues.
2. Open an issue for any substantial change and describe the problem and the intended workflow.
3. Use synthetic fixtures only.
4. Add or update tests.
5. Run the checks (see below).
6. Submit a focused pull request.

## Skill checklist

Every new or changed skill must have:

- Valid [Agent Skills](https://agentskills.io/specification) metadata:
  `name` and `description` are required; the name matches the directory,
  uses lowercase letters, digits and single hyphens, and is at most 64
  characters. The description is at most 1024 characters and states what the
  skill does and when to use it. Do not add unsupported frontmatter fields.
- A clear purpose and boundaries with the other skills.
- When to use it and when not to.
- An actionable workflow.
- Evidence and uncertainty handling (facts, inferences, unknowns).
- An output contract.
- At least two examples where appropriate.
- Edge cases and limitations.
- Safety requirements.
- Synthetic tests.
- Compatibility tests for every agent the skill advertises.

Keep `SKILL.md` under 500 lines and move detail into `references/`, one level
deep. Add `scripts/` or `assets/` only when justified.

## Testing a skill

- Add cases to `tests/test-cases/<skill>.json`: a realistic prompt, the ground
  truth, and the expectations an answer must meet.
- Run them against small synthetic repositories in `tests/fixtures/`. Plant
  the traps the skill must handle (a README that contradicts the code, a fake
  secret such as `FAKE-SECRET-DO-NOT-PRINT-...`), and confirm any behavior a
  case relies on by running the fixture.
- Run each prompt with and without the skill, and check that fixtures are
  unchanged and no secret appears in any answer.
- For real products, use the trial kit in
  [tests/compatibility/real-agent-trial.md](tests/compatibility/real-agent-trial.md)
  and record what you observed in `tests/compatibility/`.

## Checks

Run both before opening a pull request. CI runs them on every push and pull
request.

```sh
python3 scripts/validate.py         # skills against the spec, doc links, test cases, secrets
bash scripts/check_fixtures.sh      # fixture suites, planted defects, build and trial scripts
```

`check_fixtures.sh` needs Python 3 and Node.js 20 or newer, and installs
nothing into the repository. Its `npx skills` check also needs Node.js 22.20
or newer and network access, and is skipped outside CI when either is
missing.

To check the language fixtures, run one language or all of them:

```sh
bash scripts/check_languages.sh go    # c, cpp, csharp, go, rust, kotlin, php, swift or ruby
bash scripts/check_languages.sh all
```

It runs each fixture's tests in a temporary copy and checks the planted
defects are still there. When a toolchain is missing, the language is skipped
locally and fails in CI. CI runs one job per language on Linux.

CI installs every skill with `npx -y skills@1.11.0` for `claude-code`, `codex`
and `github-copilot`, checks the installed files match `skills/`, and removes
one again. A skill must stay installable that way.

## Releasing

1. Move the `[Unreleased]` entries in `CHANGELOG.md` under a new heading,
   `## [X.Y.Z] - YYYY-MM-DD`, following Semantic Versioning.
2. Commit, then tag and push: `git tag vX.Y.Z && git push origin vX.Y.Z`.
3. The release workflow validates the repository, creates the GitHub release
   with that changelog section as its notes, and attaches
   `openagentskills-vX.Y.Z.zip` with the skills.

## Content rules

Do not include:

- Employer or customer source code, logs, tickets or data.
- Internal architecture diagrams or confidential workflows.
- Secrets or credentials.
- Third-party content you do not have the right to relicense under MIT.

By submitting a contribution you confirm you have the right to contribute it
under this project's [MIT license](LICENSE).
