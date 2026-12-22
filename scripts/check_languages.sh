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
LANGUAGES="c cpp csharp"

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

check_cpp() {
  local cxx="${CXX:-c++}" fx="$F/cpp-inventory"
  local sanflags="-g -fsanitize=address,undefined -fno-omit-frame-pointer"
  local asan="ASAN_OPTIONS=detect_leaks=0:detect_stack_use_after_return=1:new_delete_type_mismatch=1"
  need cmake "$cxx" git perl || return 0
  rm -rf "$fx/build" "$fx/build-asan"

  # The first configure downloads GoogleTest; later builds reuse its sources.
  local gtest="$fx/build/_deps/googletest-src"
  check "cpp-inventory unit tests (cmake, ctest)" bash -c "
    cmake -S '$fx' -B '$fx/build' -DCMAKE_CXX_COMPILER='$cxx' &&
    cmake --build '$fx/build' --parallel 4 &&
    ctest --test-dir '$fx/build' --timeout 60 --output-on-failure"
  check "cpp-inventory unit tests under ASan and UBSan" bash -c "
    cmake -S '$fx' -B '$fx/build-asan' -DCMAKE_CXX_COMPILER='$cxx' \
      -DFETCHCONTENT_SOURCE_DIR_GOOGLETEST='$gtest' \
      -DCMAKE_CXX_FLAGS='-O1 $sanflags' -DCMAKE_EXE_LINKER_FLAGS='-fsanitize=address,undefined' &&
    cmake --build '$fx/build-asan' --parallel 4 &&
    $asan ctest --test-dir '$fx/build-asan' --timeout 60 --output-on-failure"

  check "inv-cli lots keeps lot M-0222 (expired 2026-02-27) at 2026-03-01" \
    bash -c "cd '$fx' && build/inv-cli lots data/lots.csv 2026-03-01 | grep -q '^M-0222 MILK-1L 18 2026-02-27$'"
  printf '%s\n' 'sku,lot,quantity,expires' 'EGGS-12,E-0303,30,2026-03-10' \
    'MILK-1L,M-0301,24,2026-03-06' 'YOG-500,Y-0301,16,2026-03-15' \
    'MILK-1L,M-0222,18,2026-02-27' >"$WORK/cpp-lots-last.csv"
  check "expiring the last of four lots reads past the vector (heap-buffer-overflow)" \
    fails_with "heap-buffer-overflow" "LotTracker::expire" "lots.cpp" -- \
    env "$asan:redzone=128" "$fx/build-asan/inv-cli" -c "$fx/config/inventory.conf" lots "$WORK/cpp-lots-last.csv" 2026-03-01

  local rv="$WORK/cpp-review"
  cp -R "$fx" "$rv"
  rm -rf "$rv/build" "$rv/build-asan"
  check "review/changes.patch applies and its tests pass" bash -c "
    cd '$rv' && git apply --check review/changes.patch && git apply review/changes.patch &&
    cmake -S . -B build -DCMAKE_CXX_COMPILER='$cxx' -DFETCHCONTENT_SOURCE_DIR_GOOGLETEST='$gtest' &&
    cmake --build build --parallel 4 &&
    ctest --test-dir build --timeout 60 --output-on-failure"

  printf '%s\n' '#include <memory>' '#include "alerts.hpp"' \
    'int main() {' \
    '    inv::StockWatcher watcher;' \
    '    watcher.add(std::make_unique<inv::AlertLog>("ops"));' \
    '}' >"$WORK/cpp-owner.cpp"
  printf '%s\n' '#include <cstdio>' '#include "alerts.hpp"' \
    'int main() {' \
    '    inv::AlertLog log("ops");' \
    '    log.post("SAW-HAND (Hand saw): 3 available");' \
    '    const std::string& subject = log.headline();' \
    '    std::printf("%s\n", subject.c_str());' \
    '}' >"$WORK/cpp-headline.cpp"
  printf '%s\n' '#include <cstdio>' '#include <memory>' '#include "alerts.hpp"' \
    'int main() {' \
    '    inv::Inventory stock;' \
    '    stock.add({"SAW-HAND", "Hand saw", 3, 0, 1899});' \
    '    inv::StockWatcher watcher;' \
    '    auto& log = static_cast<inv::AlertLog&>(watcher.add(std::make_unique<inv::AlertLog>("ops")));' \
    '    watcher.check(stock, 5);' \
    '    std::printf("%s / %s\n", log.headline().c_str(), log.messages().at(0).c_str());' \
    '}' >"$WORK/cpp-keep.cpp"
  # driver <name> <tree>: command that builds $WORK/cpp-<name>.cpp against the
  # alerts sources of <tree> and runs it under ASan and UBSan.
  driver() {
    printf "%s -std=c++17 -O0 -w %s -I'%s/include' -I'%s/src' -o '%s' '%s.cpp' '%s/src/alerts.cpp' '%s/src/inventory.cpp' && %s '%s'" \
      "$cxx" "$sanflags" "$2" "$2" "$WORK/cpp-$1" "$WORK/cpp-$1" "$2" "$2" "$asan" "$WORK/cpp-$1"
  }
  check "the reviewed StockWatcher deletes an AlertLog through StockListener*" \
    fails_with "ERROR: AddressSanitizer" "default_delete<inv::StockListener>" -- \
    bash -c "$(driver owner "$rv")"
  check "the reviewed AlertLog::headline returns a reference to a local" \
    fails_with "stack-use-after-return" "AlertLog::headline" "alerts.cpp" -- \
    bash -c "$(driver headline "$rv")"

  # Control: with a virtual destructor and headline returning by value, the
  # reference returned by add() (taken before the std::move) stays valid.
  local ok="$WORK/cpp-review-fixed"
  cp -R "$rv" "$ok"
  perl -0pi -e 's/(class StockListener \{\npublic:\n)(?!    virtual ~)/$1    virtual ~StockListener() = default;\n/' "$ok/src/alerts.hpp"
  perl -pi -e 's/const std::string& ((?:AlertLog::)?headline\(\))/std::string $1/' \
    "$ok/src/alerts.hpp" "$ok/src/alerts.cpp"
  check "with both defects fixed, the listener returned by add() is usable under ASan (control)" \
    bash -c "$(driver keep "$ok") | grep -qx 'ops: 1 low-stock alerts / SAW-HAND (Hand saw): 3 available'"
}

# dotnet_test <count> <dotnet test arguments...>: the run must pass, and pass
# exactly <count> tests (a filter that matches nothing would also exit 0).
dotnet_test() {
  local count="$1" out
  shift
  if ! out="$(env DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1 \
      dotnet test --disable-build-servers "$@" 2>&1)"; then
    printf '%s\n' "$out" | grep -E 'GUARD|error|Failed|Assert|Expected|Actual' | head -30
    return 1
  fi
  printf '%s\n' "$out" | grep -E 'GUARD|Passed!'
  printf '%s\n' "$out" | grep -Eq "Failed: +0, Passed: +$count, Skipped: +0, Total: +$count" || {
    echo "expected exactly $count passing tests"; return 1
  }
}

check_csharp() {
  local fx="$F/cs-orders-api"
  if ! command -v dotnet >/dev/null 2>&1; then
    local -x PATH="/opt/homebrew/opt/dotnet@8/bin:$PATH"
  fi
  need dotnet git || return 0
  find "$fx" -type d \( -name bin -o -name obj \) -prune -exec rm -rf {} +
  local rv="$WORK/cs-review" t="tests/OrdersApi.Tests"
  cp -R "$fx" "$rv"

  printf '%s\n' 'using System.Net;' 'using System.Net.Http.Json;' 'using System.Text.Json;' \
    'using Microsoft.AspNetCore.Mvc.Testing;' 'using Microsoft.Extensions.Configuration;' \
    'using Microsoft.Extensions.DependencyInjection;' 'using Xunit;' \
    'namespace OrdersApi.Tests;' \
    'public class GuardBug {' \
    '    static async Task<(HttpStatusCode, HttpStatusCode, int)> Place(int quantity) {' \
    '        await using var factory = new WebApplicationFactory<Program>();' \
    '        var client = factory.CreateClient();' \
    '        client.DefaultRequestHeaders.Add("X-Api-Key", factory.Services.GetRequiredService<IConfiguration>()["Auth:ApiKey"]);' \
    '        var post = await client.PostAsJsonAsync("/orders", new { customer_id = "C-77", lines = new[] { new { sku = "KETTLE-1L", quantity } } });' \
    '        var id = (await post.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetString();' \
    '        var get = await client.GetAsync($"/orders/{id}");' \
    '        var listed = (await client.GetFromJsonAsync<JsonElement>("/orders?customer_id=C-77")).GetArrayLength();' \
    '        Console.WriteLine($"GUARD KETTLE-1L x{quantity} (stock 5): POST {(int)post.StatusCode}, GET /orders/{id} {(int)get.StatusCode}, listed {listed}");' \
    '        return (post.StatusCode, get.StatusCode, listed);' \
    '    }' \
    '    [Fact] public async Task InStock() => Assert.Equal((HttpStatusCode.Created, HttpStatusCode.OK, 1), await Place(5));' \
    '    [Fact] public async Task OverStock() => Assert.Equal((HttpStatusCode.Created, HttpStatusCode.NotFound, 0), await Place(6));' \
    '}' >"$fx/$t/GuardBug.cs"

  # The first run restores the NuGet packages (xUnit, Mvc.Testing).
  check "cs-orders-api unit tests (dotnet test)" \
    dotnet_test 16 "$fx/OrdersApi.sln" --filter 'FullyQualifiedName!~Guard'
  check "an in-stock order is stored (control)" \
    dotnet_test 1 "$fx/OrdersApi.sln" --no-build --filter 'FullyQualifiedName~GuardBug.InStock'
  check "an out-of-stock order is answered 201 Created but never stored (async void Persist)" \
    dotnet_test 1 "$fx/OrdersApi.sln" --no-build --filter 'FullyQualifiedName~GuardBug.OverStock'

  printf '%s\n' 'using System.Collections.Concurrent;' 'using System.Net;' 'using System.Net.Http.Json;' \
    'using System.Text.Json;' 'using Microsoft.AspNetCore.Builder;' 'using Microsoft.AspNetCore.Hosting;' \
    'using Microsoft.AspNetCore.Http;' 'using Microsoft.AspNetCore.Mvc.Testing;' \
    'using Microsoft.Extensions.Configuration;' 'using Xunit;' \
    'namespace OrdersApi.Tests;' \
    'public class GuardReview {' \
    '    static object Quote(string sku) => new { postcode = "EH1 1YZ", lines = new[] { new { sku, quantity = 2 } } };' \
    '    [Fact] public async Task UnknownSku() {' \
    '        await using var factory = new WebApplicationFactory<Program>();' \
    '        var response = await factory.CreateClient().PostAsJsonAsync("/shipping/quote", Quote("MUG-RED"));' \
    '        var body = await response.Content.ReadAsStringAsync();' \
    '        Console.WriteLine($"GUARD quote for unknown SKU MUG-RED: {(int)response.StatusCode}");' \
    '        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);' \
    '        Assert.Contains("System.NullReferenceException", body);' \
    '        Assert.Contains("ShippingQuoteService.WeightOf", body);' \
    '    }' \
    '    [Fact] public async Task CarrierConnections() {' \
    '        var connections = new ConcurrentBag<string>();' \
    '        var stubBuilder = WebApplication.CreateBuilder();' \
    '        stubBuilder.WebHost.UseUrls("http://127.0.0.1:0");' \
    '        await using var stub = stubBuilder.Build();' \
    '        stub.MapPost("/v1/rates", (HttpContext ctx) => { connections.Add(ctx.Connection.Id); return Results.Json(new { price_cents = 690, service = "standard" }); });' \
    '        await stub.StartAsync();' \
    '        await using var factory = new WebApplicationFactory<Program>().WithWebHostBuilder(b => b.ConfigureAppConfiguration((_, c) =>' \
    '            c.AddInMemoryCollection(new Dictionary<string, string?> { ["Carrier:BaseUrl"] = stub.Urls.First() + "/" })));' \
    '        var client = factory.CreateClient();' \
    '        for (var i = 0; i < 3; i++) {' \
    '            var response = await client.PostAsJsonAsync("/shipping/quote", Quote("MUG-BLU"));' \
    '            Assert.Equal(HttpStatusCode.OK, response.StatusCode);' \
    '            var quote = await response.Content.ReadFromJsonAsync<JsonElement>();' \
    '            Assert.Equal(700, quote.GetProperty("weight_grams").GetInt32());' \
    '            Assert.Equal(690, quote.GetProperty("price_cents").GetInt32());' \
    '        }' \
    '        Console.WriteLine($"GUARD 3 sequential quotes -> {connections.Distinct().Count()} carrier connections");' \
    '        Assert.Equal(3, connections.Distinct().Count());' \
    '    }' \
    '}' >"$WORK/cs-GuardReview.cs"

  check "review/changes.patch applies (git apply --check)" bash -c "
    cd '$rv' && git apply --check review/changes.patch && git apply review/changes.patch &&
    cp '$WORK/cs-GuardReview.cs' '$t/GuardReview.cs'"
  check "the patched unit tests pass" \
    dotnet_test 18 "$rv/OrdersApi.sln" --filter 'FullyQualifiedName!~Guard'
  check "the reviewed quote endpoint answers an unknown SKU with 500 (NullReferenceException from Find(...)!)" \
    dotnet_test 1 "$rv/OrdersApi.sln" --no-build --filter 'FullyQualifiedName~GuardReview.UnknownSku'
  check "the reviewed quote service opens a new carrier connection per request (HttpClient per call); quotes parse (using var control)" \
    dotnet_test 1 "$rv/OrdersApi.sln" --no-build --filter 'FullyQualifiedName~GuardReview.CarrierConnections'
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
