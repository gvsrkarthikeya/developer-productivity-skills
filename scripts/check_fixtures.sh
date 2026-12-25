#!/usr/bin/env bash
# Checks that the test fixtures still behave the way the test cases assume.
# Needs only Python 3 and Node.js 20+ (no package installs).
# The npx skills install check also needs Node.js 22.20+ and network access;
# outside CI it is skipped when those are missing.
# Run from the repository root:  bash scripts/check_fixtures.sh
#
# Fixtures run in a temporary copy, so nothing is written into the repository.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
# Keep the exit status of a fatal error. Bash 3.2 reports $? as 0 in the
# trap after errors such as an unbound variable, so an exit before the end
# of the script (where finished is set) counts as a failure.
finished=
trap 'rc=$?; rm -rf "$WORK"; [ "$rc" -ne 0 ] || [ -n "${finished:-}" ] || rc=1; exit $rc' EXIT
cp -R "$ROOT/tests/fixtures" "$WORK/fixtures"
F="$WORK/fixtures"
failures=0

check() {
  local label="$1"
  shift
  if "$@" >"$WORK/out.log" 2>&1; then
    echo "ok    $label"
  else
    echo "FAIL  $label"
    sed 's/^/      /' "$WORK/out.log" | tail -20
    failures=$((failures + 1))
  fi
}

echo "Fixture test suites (these are meant to pass)"
check "js-monorepo shared package (node:test)" \
  bash -c "cd '$F/js-monorepo/packages/shared' && node --test"
check "node-orders-contract (node:test)" \
  bash -c "cd '$F/node-orders-contract' && node --test"
check "node-order-status (node:test)" \
  bash -c "cd '$F/node-order-status' && node --test"
check "py-login-service (unittest)" \
  bash -c "cd '$F/py-login-service' && python3 -m unittest discover -s tests -t . -q"
for fx in py-clean-change py-checkout-review; do
  check "$fx (unittest)" \
    bash -c "cd '$F/$fx' && python3 -m unittest discover -s tests -q"
done

echo
echo "Planted defects are still present (test cases depend on them)"
check "shipping is charged at exactly 50.00 (js-monorepo)" \
  node -e "
    const { shippingFee } = require('$F/js-monorepo/packages/shared/src/shipping');
    if (shippingFee(50) !== 5.99) throw new Error('shippingFee(50) = ' + shippingFee(50));"
check "a non-owner can delete a note (node-notes-pr)" \
  node -e "
    const routes = require('$F/node-notes-pr/src/routes');
    const store = require('$F/node-notes-pr/src/store');
    const res = { end() {} };
    routes.deleteNote({ user: { id: 'u2' }, params: { id: '1' } }, res);
    if (res.statusCode !== 200 || store.findNote(1)) throw new Error('ownership check found');"
check "a large discount gives a negative total (py-checkout-review)" \
  bash -c "cd '$F/py-checkout-review' && python3 -c \"
import sqlite3
from shop import checkout
c = sqlite3.connect(':memory:')
c.execute('CREATE TABLE codes (id TEXT, amount TEXT, expires_at TEXT)')
c.execute(\\\"INSERT INTO codes VALUES ('SAVE10', '10.00', '2020-01-01')\\\")
total = checkout.price_order(c, [{'unit_price': '5.00', 'quantity': 1}], 'SAVE10')['total']
assert total == '-5.40', total
\""
check "FIVEOFF needs a subtotal of 2000 (node-coupons-notests)" \
  node -e "
    const { applyCoupon } = require('$F/node-coupons-notests/src/coupons');
    if (applyCoupon(1999, 'FIVEOFF').applied || !applyCoupon(2000, 'FIVEOFF').applied) throw new Error('boundary changed');"

echo
echo "Build and trial scripts"
check "git-review-repo builds the same history every time" bash -c "
  sh '$ROOT/tests/fixtures/git-review-repo/build.sh' '$WORK/repo1' >/dev/null &&
  sh '$ROOT/tests/fixtures/git-review-repo/build.sh' '$WORK/repo2' >/dev/null &&
  a=\$(git -C '$WORK/repo1' rev-parse HEAD main) &&
  b=\$(git -C '$WORK/repo2' rev-parse HEAD main) &&
  [ \"\$a\" = \"\$b\" ] &&
  [ \"\$(git -C '$WORK/repo1' status --porcelain)\" = ' M inventory/api.py' ]"
for agent in copilot claude codex; do
  check "setup-trial.sh installs six skills for $agent" bash -c "
    sh '$ROOT/tests/compatibility/setup-trial.sh' $agent '$WORK/trial-$agent' >/dev/null &&
    n=\$(find '$WORK/trial-$agent/monorepo' -name SKILL.md -path '*skills/*' | wc -l | tr -d ' ') &&
    [ \"\$n\" = 6 ]"
done

echo
echo "Install with the skills CLI (npx skills)"
NPX_LABEL="npx skills add/remove (claude-code, codex, github-copilot)"
NPX_DIR="$WORK/npx-skills"

# Outside CI a missing Node.js or network is a skip; in CI it is a failure.
skip_or_fail() {
  if [ -n "${CI:-}" ]; then
    echo "FAIL  $NPX_LABEL: $1"
    failures=$((failures + 1))
  else
    echo "skip  $NPX_LABEL: $1"
  fi
}

skills_cli() {
  local limit=()
  if command -v timeout >/dev/null 2>&1; then
    limit=(timeout 300)
  fi
  mkdir -p "$NPX_DIR/tmp" "$NPX_DIR/xdg/config" "$NPX_DIR/xdg/cache" \
    "$NPX_DIR/xdg/state" "$NPX_DIR/xdg/data"
  (cd "$NPX_DIR/proj" &&
    HOME="$NPX_DIR/home" npm_config_cache="$NPX_DIR/npm" TMPDIR="$NPX_DIR/tmp" \
      XDG_CONFIG_HOME="$NPX_DIR/xdg/config" XDG_CACHE_HOME="$NPX_DIR/xdg/cache" \
      XDG_STATE_HOME="$NPX_DIR/xdg/state" XDG_DATA_HOME="$NPX_DIR/xdg/data" \
      DISABLE_TELEMETRY=1 DO_NOT_TRACK=1 \
      ${limit[@]+"${limit[@]}"} npx -y skills@1.11.0 "$@" </dev/null)
}

# Checks that each folder holds exactly the expected skills, identical to the repo.
same_skills() {
  local expected="$1" dir name
  shift
  for dir in "$@"; do
    [ "$(ls "$dir")" = "$expected" ] || {
      echo "$dir holds:"; ls "$dir"; echo "expected:"; echo "$expected"; return 1
    }
    for name in $expected; do
      diff -r "$ROOT/skills/$name" "$dir/$name" || return 1
    done
  done
}

verify_npx_skills() {
  local p="$NPX_DIR/proj" all five name
  all="$(ls "$ROOT/skills")"
  same_skills "$all" "$p/.agents/skills" "$p/.claude/skills" || return 1
  for name in $all; do
    [ -L "$p/.claude/skills/$name" ] || { echo ".claude/skills/$name is not a symlink"; return 1; }
  done
  skills_cli remove code-reviewer -y || return 1
  five="$(printf '%s\n' $all | grep -vx code-reviewer)"
  same_skills "$five" "$p/.agents/skills" "$p/.claude/skills"
}

if ! command -v node >/dev/null 2>&1 || ! command -v npx >/dev/null 2>&1; then
  skip_or_fail "node/npx not found"
elif ! node -e 'const [a, b] = process.versions.node.split(".").map(Number);
                process.exit(a > 22 || (a === 22 && b >= 20) ? 0 : 1)'; then
  skip_or_fail "needs Node.js 22.20+, found $(node -v)"
else
  mkdir -p "$NPX_DIR/home" "$NPX_DIR/proj"
  git -C "$NPX_DIR/proj" init -q
  if skills_cli add "$ROOT" -a claude-code -a codex -a github-copilot --skill '*' -y \
    >"$WORK/npx-add.log" 2>&1; then
    check "$NPX_LABEL" verify_npx_skills
  elif [ ! -e "$NPX_DIR/proj/.agents/skills" ] && [ ! -e "$NPX_DIR/proj/.claude/skills" ]; then
    skip_or_fail "npx skills add failed before installing anything"
    sed 's/^/      /' "$WORK/npx-add.log" | tail -20
  else
    echo "FAIL  $NPX_LABEL: npx skills add failed"
    sed 's/^/      /' "$WORK/npx-add.log" | tail -20
    failures=$((failures + 1))
  fi
  rm -rf "$NPX_DIR"
fi

finished=1
echo
if [ "$failures" -gt 0 ]; then
  echo "$failures check(s) failed."
  exit 1
fi
echo "All fixture checks passed."
