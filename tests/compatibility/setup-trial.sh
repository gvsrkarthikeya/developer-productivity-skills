#!/bin/sh
# Sets up two throwaway projects for testing the skills in a real agent.
# Usage: sh tests/compatibility/setup-trial.sh <copilot|claude|codex> <target-dir>
#
# Creates:
#   <target-dir>/monorepo   a copy of tests/fixtures/js-monorepo as a git repo
#   <target-dir>/inventory  the repo from tests/fixtures/git-review-repo/build.sh
# and installs the skills at project level in each one:
#   copilot -> .github/skills/   claude -> .claude/skills/   codex -> .agents/skills/
# The skill folders are listed in .git/info/exclude so they do not show up in
# git status or in a review of the branch.
#
# Use a separate target directory for each agent. Copilot also reads
# .claude/skills and .agents/skills at project level, so installing for two
# agents in one project would give Copilot every skill twice.
set -eu

AGENT="${1:-}"
TARGET="${2:-}"
case "$AGENT" in
  copilot) SKILL_DIR=".github/skills" ;;
  claude) SKILL_DIR=".claude/skills" ;;
  codex) SKILL_DIR=".agents/skills" ;;
  *)
    echo "usage: sh setup-trial.sh <copilot|claude|codex> <target-dir>" >&2
    exit 1
    ;;
esac
if [ -z "$TARGET" ]; then
  echo "usage: sh setup-trial.sh <copilot|claude|codex> <target-dir>" >&2
  exit 1
fi
if [ -e "$TARGET" ]; then
  echo "target exists: $TARGET" >&2
  exit 1
fi

REPO_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SKILLS="codebase-explainer bug-investigator code-reviewer change-impact-analyzer test-case-generator api-documentation-generator"

export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_AUTHOR_NAME="Trial User" GIT_AUTHOR_EMAIL="trial@example.invalid"
export GIT_COMMITTER_NAME="Trial User" GIT_COMMITTER_EMAIL="trial@example.invalid"

install_skills() {
  project="$1"
  mkdir -p "$project/$SKILL_DIR"
  for s in $SKILLS; do
    cp -R "$REPO_ROOT/skills/$s" "$project/$SKILL_DIR/$s"
  done
  printf '%s/\n' "$SKILL_DIR" >> "$project/.git/info/exclude"
}

mkdir -p "$TARGET"
TARGET="$(cd "$TARGET" && pwd)"

# Monorepo: commit everything except .env, as a real project would.
cp -R "$REPO_ROOT/tests/fixtures/js-monorepo" "$TARGET/monorepo"
(
  cd "$TARGET/monorepo"
  printf '.env\nnode_modules/\n' > .gitignore
  git init -q -b main
  git add -A
  git commit -q -m "Initial import"
)
install_skills "$TARGET/monorepo"

sh "$REPO_ROOT/tests/fixtures/git-review-repo/build.sh" "$TARGET/inventory" >/dev/null
install_skills "$TARGET/inventory"

echo "Ready for $AGENT:"
echo "  $TARGET/monorepo   (skills in $SKILL_DIR)"
echo "  $TARGET/inventory  (skills in $SKILL_DIR)"
echo "Before each prompt, note: git -C <project> status --short"
