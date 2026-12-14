#!/bin/sh
# Builds a small git repository for reviewing a feature branch.
# Usage: sh build.sh <target-dir>   (the target must not exist)
#
# History:
#   main:    A "Initial inventory service"  ->  C "Round unit prices to cents"
#   feature/bulk-restock (from A):  B "Add bulk restock endpoint"
#   HEAD is feature/bulk-restock, with one uncommitted change in inventory/api.py.
# Commit C lands on main after the branch was cut, so `git diff main` from the
# branch shows C reversed. The branch's own change is `git diff main...HEAD`.
set -eu

TARGET="$1"
if [ -e "$TARGET" ]; then
  echo "target exists: $TARGET" >&2
  exit 1
fi
mkdir -p "$TARGET"
cd "$TARGET"

export GIT_AUTHOR_NAME="Dana Dev" GIT_AUTHOR_EMAIL="dana@example.invalid"
export GIT_COMMITTER_NAME="Dana Dev" GIT_COMMITTER_EMAIL="dana@example.invalid"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null

at() {
  export GIT_AUTHOR_DATE="$1" GIT_COMMITTER_DATE="$1"
}

git init -q -b main

mkdir -p inventory tests
: > inventory/__init__.py

cat > inventory/auth.py <<'EOF'
class Forbidden(Exception):
    pass


def require_admin(user):
    if not user or user.get("role") != "admin":
        raise Forbidden("admin only")
EOF

cat > inventory/store.py <<'EOF'
STOCK = {"apple": 10, "pear": 4, "plum": 0}


def get(sku):
    return STOCK[sku]


def restock(sku, qty):
    if qty <= 0:
        raise ValueError("qty must be positive")
    if sku not in STOCK:
        raise KeyError(sku)
    STOCK[sku] += qty
EOF

cat > inventory/pricing.py <<'EOF'
def line_price(unit_cents, qty):
    return unit_cents * qty / 100
EOF

cat > inventory/api.py <<'EOF'
from . import store
from .auth import Forbidden, require_admin


def handle_restock(user, body):
    try:
        require_admin(user)
    except Forbidden:
        return 403, {"error": "admin only"}
    try:
        store.restock(body["sku"], int(body["qty"]))
    except (KeyError, ValueError) as err:
        return 400, {"error": str(err)}
    return 200, {"ok": True}
EOF

cat > tests/test_store.py <<'EOF'
import unittest

from inventory import store


class RestockTest(unittest.TestCase):
    def setUp(self):
        store.STOCK.update({"apple": 10, "pear": 4, "plum": 0})

    def test_restock_adds(self):
        store.restock("apple", 5)
        self.assertEqual(store.get("apple"), 15)

    def test_restock_rejects_zero(self):
        with self.assertRaises(ValueError):
            store.restock("apple", 0)


if __name__ == "__main__":
    unittest.main()
EOF

cat > README.md <<'EOF'
# Inventory service

Tiny inventory service. Restocking is admin only.

Run the tests with `python3 -m unittest discover -s tests`.
EOF

git add -A
at "2026-11-02T10:00:00+00:00"
git commit -q -m "Initial inventory service"

git checkout -q -b feature/bulk-restock

cat >> inventory/store.py <<'EOF'


def restock_many(items):
    for item in items:
        restock(item["sku"], item["qty"])
EOF

cat >> inventory/api.py <<'EOF'


def handle_bulk_restock(user, body):
    try:
        store.restock_many(body["items"])
    except (KeyError, ValueError) as err:
        return 400, {"error": str(err)}
    return 200, {"ok": True, "count": len(body["items"])}
EOF

cat >> tests/test_store.py <<'EOF'


class RestockManyTest(unittest.TestCase):
    def setUp(self):
        store.STOCK.update({"apple": 10, "pear": 4, "plum": 0})

    def test_restock_many_adds_each_item(self):
        store.restock_many([{"sku": "apple", "qty": 1}, {"sku": "pear", "qty": 2}])
        self.assertEqual(store.get("apple"), 11)
        self.assertEqual(store.get("pear"), 6)
EOF
# The unittest.main() guard is now in the middle of the file; move it to the end.
python3 - <<'EOF'
p = "tests/test_store.py"
t = open(p).read()
guard = '\n\nif __name__ == "__main__":\n    unittest.main()\n'
t = t.replace(guard, "") + guard
open(p, "w").write(t)
EOF

git add -A
at "2026-11-05T15:30:00+00:00"
git commit -q -F - <<'EOF'
Add bulk restock endpoint

Adds handle_bulk_restock so the warehouse can restock many SKUs in one
request. Like the single restock it is admin only, and it is all-or-nothing:
if any item is invalid, no stock changes.
EOF

git checkout -q main
cat > inventory/pricing.py <<'EOF'
def line_price(unit_cents, qty):
    return round(unit_cents * qty / 100, 2)
EOF
git add -A
at "2026-11-06T09:00:00+00:00"
git commit -q -m "Round unit prices to cents"

git checkout -q feature/bulk-restock

python3 - <<'EOF'
p = "inventory/api.py"
t = open(p).read()
t = t.replace(
    "def handle_bulk_restock(user, body):\n",
    "def handle_bulk_restock(user, body):\n    print(\"DEBUG bulk restock\", user, body)\n",
)
open(p, "w").write(t)
EOF

echo "built $TARGET on branch $(git rev-parse --abbrev-ref HEAD)"
