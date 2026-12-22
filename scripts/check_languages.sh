#!/usr/bin/env bash
# Checks the language-compatibility fixtures: each fixture's own tests pass,
# and the planted defects the test cases depend on are still present.
# Run from the repository root:
#   bash scripts/check_languages.sh <language>   (for example: c)
#   bash scripts/check_languages.sh all
#
# Fixtures run in a temporary copy, so nothing is written into the repository.
# A missing toolchain is a skip locally and a failure when CI is set.
# FIXTURES overrides the fixture directory (used to test the guards).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LANGUAGES="c"

case "${1:-}" in
  "")
    echo "usage: bash scripts/check_languages.sh <language>|all (languages: $LANGUAGES)" >&2
    exit 2 ;;
  all) ;;
  *)
    if ! printf '%s\n' $LANGUAGES | grep -qx -- "$1"; then
      echo "unknown language '$1' (languages: $LANGUAGES)" >&2
      exit 2
    fi ;;
esac

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cp -R "${FIXTURES:-$ROOT/tests/fixtures}" "$WORK/fixtures"
F="$WORK/fixtures"
failures=0
current=""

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

# Outside CI a missing toolchain is a skip; in CI it is a failure.
skip_or_fail() {
  if [ -n "${CI:-}" ]; then
    echo "FAIL  $current: $1"
    failures=$((failures + 1))
  else
    echo "skip  $current: $1"
  fi
}

# need <tool>...: returns 1 (after skip_or_fail) if any tool is missing.
need() {
  local tool
  for tool in "$@"; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      skip_or_fail "$tool not found"
      return 1
    fi
  done
}

# fails_with <pattern>... -- <command>...: the command must fail, and its
# output must contain every pattern.
fails_with() {
  local out="$WORK/expect.log" pattern patterns=()
  while [ "$1" != "--" ]; do
    patterns+=("$1")
    shift
  done
  shift
  if "$@" >"$out" 2>&1; then
    echo "command succeeded, expected a failure:"; tail -30 "$out"; return 1
  fi
  for pattern in "${patterns[@]}"; do
    grep -qF -- "$pattern" "$out" || {
      echo "output lacks '$pattern':"; tail -30 "$out"; return 1
    }
  done
}

check_c() {
  local cc="${CC:-cc}" fx="$F/c-inventory"
  local san="-std=c11 -g -O1 -fsanitize=address,undefined -fno-omit-frame-pointer"
  local asan="ASAN_OPTIONS=detect_leaks=0"
  need "$cc" make git || return 0
  # Stale local build outputs would let make skip the build; start from source.
  rm -rf "$fx/build" "$fx/build-asan"

  check "c-inventory unit tests (make test)" make -s -C "$fx" CC="$cc" test
  check "c-inventory unit tests under ASan and UBSan" \
    env "$asan" make -s -C "$fx" CC="$cc" BUILD=build-asan CFLAGS="$san" LDFLAGS="-fsanitize=address,undefined" all test

  printf 'sku,name,qty,price_cents\nEL-CABLE-2M,Power cable 2 m,4,725\n' >"$WORK/c-sku11.csv"
  printf 'sku,name,qty,price_cents\nEL-CABLE-10M,Power cable 10 m,6,1450\n' >"$WORK/c-sku12.csv"
  check "an 11-character SKU imports cleanly under ASan (control)" \
    env "$asan" "$fx/build-asan/inv-cli" -c "$fx/config/inventory.conf" report "$WORK/c-sku11.csv"
  check "a 12-character SKU overflows the stack buffer in csv_import.c" \
    fails_with "stack-buffer-overflow" "csv_import.c" -- \
    env "$asan" "$fx/build-asan/inv-cli" -c "$fx/config/inventory.conf" report "$WORK/c-sku12.csv"

  local rv="$WORK/c-review"
  cp -R "$fx" "$rv"
  rm -rf "$rv/build" "$rv/build-asan"
  check "review/changes.patch applies (git apply --check)" \
    bash -c "cd '$rv' && git apply --check review/changes.patch && git apply review/changes.patch"
  printf '%s\n' '#include "inventory.h"' \
    'int main(void) {' \
    '    struct inventory *inv = inv_create();' \
    '    inv_add(inv, "TL-SAW-HAND", "Hand saw", 3, 1899);' \
    '    return inv_remove(inv, "TL-SAW-HAND");' \
    '}' >"$WORK/c-remove.c"
  printf '%s\n' '#include "inventory.h"' \
    '#include <stdlib.h>' \
    'static int fail;' \
    'void *fail_malloc(size_t n) { return fail ? NULL : malloc(n); }' \
    'int main(void) {' \
    '    struct inventory *inv = inv_create();' \
    '    inv_add(inv, "TL-SAW-HAND", "Hand saw", 3, 1899);' \
    '    fail = 1;' \
    '    return inv_remove(inv, "TL-SAW-HAND");' \
    '}' >"$WORK/c-nomem.c"
  check "the reviewed inv_remove reads the item after free (heap-use-after-free)" \
    fails_with "heap-use-after-free" "inv_remove" -- \
    bash -c "$cc $san -I'$rv/include' -o '$WORK/c-remove' '$WORK/c-remove.c' '$rv/src/inventory.c' &&
      $asan '$WORK/c-remove'"
  check "the reviewed inv_remove writes through an unchecked malloc result" \
    fails_with "AddressSanitizer: SEGV" "null pointer" "inv_remove" -- \
    bash -c "$cc $san -Dmalloc=fail_malloc -I'$rv/include' -c '$rv/src/inventory.c' -o '$WORK/c-inv-nomem.o' &&
      $cc $san -I'$rv/include' -o '$WORK/c-nomem' '$WORK/c-nomem.c' '$WORK/c-inv-nomem.o' &&
      $asan '$WORK/c-nomem'"
}

run_language() {
  current="$1"
  echo "Language: $1"
  "check_$1"
  echo
}

if [ "$1" = all ]; then
  for lang in $LANGUAGES; do run_language "$lang"; done
else
  run_language "$1"
fi

if [ "$failures" -gt 0 ]; then
  echo "$failures check(s) failed."
  exit 1
fi
echo "All language checks passed."
