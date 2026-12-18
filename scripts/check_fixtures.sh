#!/usr/bin/env bash
# Checks that the test fixtures still behave the way the test cases assume.
# Needs only Python 3 and Node.js 20+ (no package installs).
# Run from the repository root:  bash scripts/check_fixtures.sh
#
# Fixtures run in a temporary copy, so nothing is written into the repository.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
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
  bash -c "cd '$F/node-orders-contract' && node --test test/"
check "node-order-status (node:test)" \
  bash -c "cd '$F/node-order-status' && node --test test/"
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
if [ "$failures" -gt 0 ]; then
  echo "$failures check(s) failed."
  exit 1
fi
echo "All fixture checks passed."
