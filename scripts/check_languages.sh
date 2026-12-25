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
# Package caches default to the work dir. A caller (such as CI) can point
# them at a reusable directory with COMPOSER_CACHE_DIR, BUNDLE_PATH,
# CARGO_HOME, GRADLE_USER_HOME, NUGET_PACKAGES, GOMODCACHE or SWIFTPM_CACHE_DIR.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LANGUAGES="c cpp csharp go rust kotlin php swift ruby"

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
# Keep the exit status of a fatal error. Bash 3.2 reports $? as 0 in the
# trap after errors such as an unbound variable, so an exit before the end
# of the script (where finished is set) counts as a failure.
finished=
trap 'rc=$?; rm -rf "$WORK"; [ "$rc" -ne 0 ] || [ -n "${finished:-}" ] || rc=1; exit $rc' EXIT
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
  for pattern in ${patterns[@]+"${patterns[@]}"}; do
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
# The summary line is parsed, so the CLI must answer in English. The CLI home
# and NuGet's state are in the work dir; the packages and the HTTP cache go to
# the caller's NUGET_PACKAGES and NUGET_HTTP_CACHE_PATH when set.
dotnet_test() {
  local count="$1" out
  shift
  if ! out="$(env DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1 \
      DOTNET_CLI_UI_LANGUAGE=en DOTNET_CLI_HOME="$WORK/dotnet-home" \
      NUGET_PACKAGES="${NUGET_PACKAGES:-$WORK/nuget-packages}" \
      NUGET_HTTP_CACHE_PATH="${NUGET_HTTP_CACHE_PATH:-$WORK/nuget-http}" \
      NUGET_PLUGINS_CACHE_PATH="$WORK/nuget-plugins" NUGET_SCRATCH="$WORK/nuget-scratch" \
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
  # Pin the .NET 8 SDK even where newer SDKs are installed (and the default).
  printf '%s\n' '{ "sdk": { "version": "8.0.100", "rollForward": "latestFeature" } }' >"$fx/global.json"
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

# gocmd <dir> <go arguments...>: runs go in <dir> with its build cache, module
# path and temporary files inside the work dir. The module cache is the
# caller's GOMODCACHE when set, else in the work dir. -modcacherw lets the
# trap remove a toolchain that go may download for the go.mod version. HOME
# is in the work dir too, so go's telemetry settings and counters stay there
# (check_go turns telemetry off; GOTELEMETRY cannot be set from the environment).
gocmd() {
  local dir="$1"
  shift
  (cd "$dir" && env HOME="$WORK/go-home" XDG_CONFIG_HOME="$WORK/go-home/.config" \
    GOFLAGS=-modcacherw GOCACHE="$WORK/go-cache" GOPATH="$WORK/go-path" \
    GOMODCACHE="${GOMODCACHE:-$WORK/go-path/pkg/mod}" \
    GOTMPDIR="$WORK/go-tmp" TMPDIR="$WORK/go-tmp" go "$@")
}

check_go() {
  local fx="$F/go-orders-api"
  need go git || return 0
  # On Linux, -race needs cgo and so a C compiler.
  if [ "$(uname -s)" = Linux ]; then need cc || return 0; fi
  mkdir -p "$WORK/go-cache" "$WORK/go-path" "$WORK/go-tmp" "$WORK/go-home"
  gocmd "$fx" telemetry off >/dev/null 2>&1 || true
  local rv="$WORK/go-review"
  cp -R "$fx" "$rv"

  check "go-orders-api unit tests (go vet, go test -race)" bash -c "
    $(declare -f gocmd); WORK='$WORK'
    gocmd '$fx' vet ./... && gocmd '$fx' test -race -count=1 ./..."

  printf '%s\n' 'package api' \
    'import (' '"fmt"' '"reflect"' '"testing"' \
    '"example.com/orders/internal/orders"' '"example.com/orders/internal/pricing"' ')' \
    'func TestGuardPickupSlot(t *testing.T) {' \
    '	slots := orders.NewSlotBook(24)' \
    '	svc := orders.NewService(orders.DefaultMenu(), slots, pricing.DefaultOptions())' \
    '	s := NewServer(svc, testKey)' \
    '	plain := do(s, "POST", "/orders", testKey, `{"customer":"Ada","lines":[{"item":"CROISSANT","qty":2}]}`)' \
    '	slotted := do(s, "POST", "/orders", testKey, `{"customer":"Lin","pickup_slot":"08:30","lines":[{"item":"CROISSANT","qty":2}]}`)' \
    '	_, err := svc.Place(orders.NewOrder{Customer: "Kim", PickupSlot: "09:00", Lines: []orders.Line{{Item: "QUICHE", Qty: 1}}})' \
    '	typedNil := err != nil && reflect.ValueOf(err).Kind() == reflect.Pointer && reflect.ValueOf(err).IsNil()' \
    '	fmt.Printf("GUARD no slot: %d; slot 08:30 (nothing booked, capacity 24): %d %s", plain.Code, slotted.Code, slotted.Body)' \
    '	fmt.Printf("GUARD Place with slot 09:00: err %T, err != nil %v, nil pointer %v; 09:00 has %d of 24 left\n", err, err != nil, typedNil, slots.Left("09:00"))' \
    '	if plain.Code != 201 || slotted.Code != 409 || !typedNil || slots.Left("08:30") != 22 || slots.Left("09:00") != 23 {' \
    '		t.Fatal("pickup-slot orders are no longer rejected with a nil *SlotError")' \
    '	}' \
    '}' >"$fx/internal/api/guard_bug_test.go"
  check "an order with a free pickup slot is rejected 409: Place returns a nil *SlotError as a non-nil error" \
    gocmd "$fx" test -count=1 -v -run GuardPickupSlot ./internal/api

  check "review/changes.patch applies and its tests pass under -race" bash -c "
    $(declare -f gocmd); WORK='$WORK'
    cd '$rv' && git apply --check review/changes.patch && git apply review/changes.patch &&
    gocmd '$rv' vet ./... && gocmd '$rv' test -race -count=1 ./..."

  printf '%s\n' 'package api' \
    'import (' '"fmt"' '"path/filepath"' '"strings"' '"sync"' '"testing"' '"time"' ')' \
    'const order = `{"customer":"Ada","lines":[{"item":"CROISSANT","qty":1}]}`' \
    'func TestGuardConcurrentOrders(t *testing.T) {' \
    '	s := newTestServer()' \
    '	var wg sync.WaitGroup' \
    '	for g := 0; g < 8; g++ {' \
    '		wg.Add(1)' \
    '		go func() {' \
    '			defer wg.Done()' \
    '			for i := 0; i < 50; i++ {' \
    '				do(s, "POST", "/orders", testKey, order)' \
    '			}' \
    '		}()' \
    '	}' \
    '	wg.Wait()' \
    '	fmt.Printf("GUARD 400 concurrent orders, counts %s", do(s, "GET", "/kitchen/counts", testKey, "").Body)' \
    '}' \
    'func TestGuardCloseDayBadBody(t *testing.T) {' \
    '	s := newTestServer()' \
    '	s.ExportDir = t.TempDir()' \
    '	before := time.Now().Format(time.DateOnly)' \
    '	do(s, "POST", "/orders", testKey, order)' \
    '	rec := do(s, "POST", "/kitchen/close-day", testKey, `{"date": 20260313}`)' \
    '	after := time.Now().Format(time.DateOnly)' \
    '	counts := strings.TrimSpace(do(s, "GET", "/kitchen/counts", testKey, "").Body.String())' \
    '	files, _ := filepath.Glob(filepath.Join(s.ExportDir, "*.csv"))' \
    '	fmt.Printf("GUARD close-day {\"date\": 20260313}: %d %s counts after: %s, %d files\n", rec.Code, strings.TrimSpace(rec.Body.String()), counts, len(files))' \
    '	today := strings.Contains(rec.Body.String(), before) || strings.Contains(rec.Body.String(), after)' \
    '	if rec.Code != 200 || !today || counts != "{}" || len(files) != 3 {' \
    '		t.Fatal("a body that does not decode is no longer accepted as today")' \
    '	}' \
    '}' >"$WORK/go-guard_review_test.go"
  printf '%s\n' 'package api' \
    'import (' '"fmt"' '"os"' '"path/filepath"' '"testing"' ')' \
    'func TestGuardCloseDayFiles(t *testing.T) {' \
    '	s := newTestServer()' \
    '	s.ExportDir = t.TempDir()' \
    '	do(s, "POST", "/orders", testKey, `{"customer":"Ada","lines":[{"item":"CROISSANT","qty":2},{"item":"OAT-LATTE","qty":1}]}`)' \
    '	rec := do(s, "POST", "/kitchen/close-day", testKey, `{"date":"2026-03-14"}`)' \
    '	want := map[string]string{' \
    '		"oven":    "item,qty\nCINNAMON-BUN,0\nCROISSANT,2\nSOURDOUGH,0\n",' \
    '		"bar":     "item,qty\nFLAT-WHITE,0\nOAT-LATTE,1\n",' \
    '		"counter": "item,qty\nQUICHE,0\n",' \
    '	}' \
    '	for station, content := range want {' \
    '		data, err := os.ReadFile(filepath.Join(s.ExportDir, "2026-03-14-"+station+".csv"))' \
    '		if rec.Code != 200 || err != nil || string(data) != content {' \
    '			t.Fatalf("%s: %d %v %q", station, rec.Code, err, data)' \
    '		}' \
    '	}' \
    '	fmt.Println("GUARD close-day 2026-03-14: 200, 3 station files complete")' \
    '}' >"$WORK/go-guard_lookalike_test.go"
  cp "$WORK/go-guard_review_test.go" "$rv/internal/api/guard_review_test.go"
  cp "$WORK/go-guard_lookalike_test.go" "$rv/internal/api/guard_lookalike_test.go"

  check "the reviewed placeOrder writes s.counts from concurrent requests (go test -race: DATA RACE)" \
    fails_with "WARNING: DATA RACE" "placeOrder" "server.go" -- \
    env GORACE=halt_on_error=1 bash -c "$(declare -f gocmd); WORK='$WORK'
      gocmd '$rv' test -race -count=1 -v -run GuardConcurrentOrders ./internal/api"
  check "the reviewed close-day ignores the Decode error: a bad body exports today and clears the counts" \
    gocmd "$rv" test -count=1 -v -run GuardCloseDayBadBody ./internal/api
  check "the deferred Close in the bounded station loop writes all three files (control)" \
    gocmd "$rv" test -race -count=1 -v -run GuardCloseDayFiles ./internal/api
}

# cargocmd <dir> <cargo arguments...>: runs cargo in <dir> with its registry,
# build outputs and temporary files inside the work dir (the first run of a
# fresh work dir downloads the crates pinned by Cargo.lock). The registry is
# in the caller's CARGO_HOME when set, so CI can reuse it.
cargocmd() {
  local dir="$1"
  shift
  (cd "$dir" && env CARGO_HOME="${CARGO_HOME:-$WORK/cargo-home}" CARGO_TARGET_DIR="$WORK/cargo-target" \
    TMPDIR="$WORK/cargo-tmp" CARGO_TERM_COLOR=never cargo "$@")
}

# cargo_passes <dir> <cargo test arguments...>: the tests must pass, and at
# least one test must have run (a filter that matches nothing also exits 0).
cargo_passes() {
  local dir="$1" out="$WORK/cargo.log"
  shift
  if ! cargocmd "$dir" "$@" >"$out" 2>&1; then
    grep -E 'GUARD|panicked|error|FAILED' "$out" | head -30
    return 1
  fi
  grep -E 'GUARD|test result' "$out" || true
  grep -Eq 'test result: ok\. [1-9][0-9]* passed' "$out" || { echo "no test ran"; return 1; }
}

check_rust() {
  local fx="$F/rust-ledger-api"
  need cargo git || return 0
  mkdir -p "$WORK/cargo-tmp"
  # Stale local build outputs are never used; cargo builds into the work dir.
  rm -rf "$fx/target"
  local rv="$WORK/rust-review"
  cp -R "$fx" "$rv"

  check "rust-ledger-api unit tests (cargo test --locked)" cargo_passes "$fx" test --locked

  mkdir -p "$fx/tests"
  printf '%s\n' 'use axum::body::Body;' 'use axum::http::Request;' 'use http_body_util::BodyExt;' \
    'use ledger_api::api::{router, AppState};' 'use ledger_api::config::Config;' \
    'use ledger_api::ledger::Ledger;' 'use tower::ServiceExt;' \
    '#[tokio::test]' \
    'async fn guard_overdraw() {' \
    '    let config = Config::from_json(r#"{"api_key": "k", "min_balance_cents": 500, "max_withdrawal_cents": 25000}"#).unwrap();' \
    '    let app = router(AppState::new(Ledger::new(500), config));' \
    '    let steps = [' \
    '        ("/accounts", r#"{"owner": "Ada"}"#),' \
    '        ("/accounts/ACC-0001/deposits", r#"{"amount": "100.00"}"#),' \
    '        ("/accounts/ACC-0001/withdrawals", r#"{"amount": "99.00"}"#),' \
    '        ("/accounts/ACC-0001/withdrawals", r#"{"amount": "150.00"}"#),' \
    '    ];' \
    '    let mut out = Vec::new();' \
    '    for (uri, body) in steps {' \
    '        let req = Request::post(uri).header("x-api-key", "k").header("content-type", "application/json");' \
    '        let res = app.clone().oneshot(req.body(Body::from(body)).unwrap()).await.unwrap();' \
    '        let status = res.status().as_u16();' \
    '        let bytes = res.into_body().collect().await.unwrap().to_bytes();' \
    '        out.push(format!("{uri} {body} -> {status} {}", String::from_utf8_lossy(&bytes)));' \
    '    }' \
    '    println!("GUARD {}", out.join("\nGUARD "));' \
    '    assert!(out[2].contains("-> 409") && out[3].contains("-> 200") && out[3].contains(r#""balance":"42949622.96""#),' \
    '        "a withdrawal larger than the balance is no longer accepted with a wrapped balance");' \
    '}' >"$fx/tests/guard_bug.rs"
  check "release build: withdrawing 150.00 from 100.00 is accepted and the u32 balance wraps to 42949622.96" \
    cargo_passes "$fx" test --locked --release --test guard_bug -- --nocapture
  check "debug build: the same withdrawal panics (attempt to subtract with overflow in src/ledger.rs)" \
    fails_with "attempt to subtract with overflow" "src/ledger.rs" -- \
    cargocmd "$fx" test --locked --test guard_bug

  rm -rf "$rv/target"
  # git apply silently does nothing inside an enclosing repo, so check a new file appeared.
  check "review/changes.patch applies and its tests pass (cargo test --locked)" bash -c "
    $(declare -f cargocmd cargo_passes); WORK='$WORK'
    cd '$rv' && git apply --check review/changes.patch && git apply review/changes.patch &&
    { [ -f src/snapshot.rs ] || { echo 'patch did not apply: src/snapshot.rs is missing'; exit 1; }; } &&
    cargo_passes '$rv' test --locked"

  mkdir -p "$rv/tests"
  printf '%s\n' 'use axum::body::Body;' 'use axum::http::Request;' 'use http_body_util::BodyExt;' \
    'use ledger_api::api::{router, AppState};' 'use ledger_api::config::Config;' \
    'use ledger_api::ledger::Ledger;' 'use ledger_api::snapshot::SnapshotSettings;' \
    'use std::time::Duration;' 'use tower::ServiceExt;' \
    'async fn entries(uri: &str) -> String {' \
    '    let config = Config::from_json(r#"{"api_key": "k"}"#).unwrap();' \
    '    let mut ledger = Ledger::new(0);' \
    '    let id = ledger.open("Ada").id;' \
    '    ledger.deposit(&id, 1_000).unwrap();' \
    '    ledger.deposit(&id, 2_000).unwrap();' \
    '    let app = router(AppState::new(ledger, config));' \
    '    let req = Request::get(uri).header("x-api-key", "k").body(Body::empty()).unwrap();' \
    '    let res = app.oneshot(req).await.unwrap();' \
    '    let status = res.status().as_u16();' \
    '    let bytes = res.into_body().collect().await.unwrap().to_bytes();' \
    '    format!("{status} {}", String::from_utf8_lossy(&bytes))' \
    '}' \
    '#[tokio::test]' \
    'async fn guard_entries_limit_word() {' \
    '    let out = entries("/accounts/ACC-0001/entries?limit=ten").await;' \
    '    println!("GUARD ?limit=ten -> {out}");' \
    '}' \
    '#[tokio::test]' \
    'async fn guard_entries_limit_number() {' \
    '    let out = entries("/accounts/ACC-0001/entries?limit=1").await;' \
    '    println!("GUARD ?limit=1 -> {out}");' \
    '    assert!(out.starts_with("200 [{") && out.matches("\"seq\"").count() == 1, "{out}");' \
    '}' \
    '#[test]' \
    'fn guard_snapshot_settings() {' \
    '    std::env::set_var("LEDGER_SNAPSHOT_DIR", "snapshots");' \
    '    std::env::set_var("LEDGER_SNAPSHOT_SECS", "15");' \
    '    let every = SnapshotSettings::from_env().map(|s| s.every);' \
    '    std::env::set_var("LEDGER_SNAPSHOT_SECS", "15s");' \
    '    let bad = std::panic::catch_unwind(SnapshotSettings::from_env).is_err();' \
    '    std::env::remove_var("LEDGER_SNAPSHOT_DIR");' \
    '    let off = SnapshotSettings::from_env().is_none();' \
    '    println!("GUARD LEDGER_SNAPSHOT_SECS=15 -> {every:?}; 15s stops startup: {bad}; no dir -> off: {off}");' \
    '    assert!(every == Some(Duration::from_secs(15)) && bad && off);' \
    '}' >"$rv/tests/guard_review.rs"

  check "the reviewed GET /accounts/{id}/entries?limit=ten panics on .unwrap() of the parse in src/api.rs" \
    fails_with 'ParseIntError { kind: InvalidDigit }' "src/api.rs" -- \
    cargocmd "$rv" test --locked --test guard_review guard_entries_limit_word
  check "the reviewed entries endpoint returns one entry for ?limit=1 (control)" \
    cargo_passes "$rv" test --locked --test guard_review guard_entries_limit_number -- --nocapture
  check "the expect on LEDGER_SNAPSHOT_SECS only runs at startup and reads valid settings (control)" \
    cargo_passes "$rv" test --locked --test guard_review guard_snapshot_settings -- --nocapture
  if need cargo-clippy; then
    check "clippy finds no MutexGuard held across an await in the fixture (control)" \
      cargocmd "$fx" clippy --locked -- -D clippy::await_holding_lock
    check "the reviewed snapshot::write holds the std Mutex guard across .await (clippy await_holding_lock)" \
      fails_with "await_holding_lock" "src/snapshot.rs" -- \
      cargocmd "$rv" clippy --locked -- -D clippy::await_holding_lock
  fi
  # main can only run the snapshot loop inline: the guard makes its future !Send.
  sed -i.orig 's/_ = snapshot::run(ledger, settings)/_ = tokio::spawn(snapshot::run(ledger, settings))/' "$rv/src/main.rs"
  check "the reviewed snapshot::run cannot be passed to tokio::spawn (MutexGuard is not Send)" \
    fails_with "tokio::spawn(snapshot::run" "cannot be sent between threads safely" "std::sync::MutexGuard" -- \
    cargocmd "$rv" build --locked --bin ledgerd
}

# gradlecmd <dir> <gradle arguments...>: runs the installed gradle in <dir>
# with its caches and temporary files inside the work dir. The caches are in
# the caller's GRADLE_USER_HOME when set, so CI can reuse them. The first run
# in a work dir resolves the dependencies online; later runs reuse them offline.
gradlecmd() {
  local dir="$1" offline=""
  shift
  [ -f "$WORK/gradle-resolved" ] && offline="--offline"
  mkdir -p "$WORK/gradle-tmp"
  (cd "$dir" && env GRADLE_USER_HOME="${GRADLE_USER_HOME:-$WORK/gradle-home}" TMPDIR="$WORK/gradle-tmp" \
    gradle --no-daemon --console=plain -Pkotlin.compiler.execution.strategy=in-process $offline "$@") &&
    touch "$WORK/gradle-resolved"
}

# gradle_passes <dir> <pattern>... -- <gradle arguments...>: the build must
# pass, at least one test must have passed, and the output must contain every
# pattern.
gradle_passes() {
  local dir="$1" out="$WORK/gradle.log" pattern patterns=()
  shift
  while [ "$1" != "--" ]; do
    patterns+=("$1")
    shift
  done
  shift
  if ! gradlecmd "$dir" "$@" >"$out" 2>&1; then
    grep -E 'GUARD|FAILED|Exception|Error|e: |What went wrong' "$out" | head -30
    tail -5 "$out"
    return 1
  fi
  grep -E 'GUARD|PASSED' "$out" || true
  grep -q ' PASSED$' "$out" || { echo "no test ran"; return 1; }
  for pattern in ${patterns[@]+"${patterns[@]}"}; do
    grep -qF -- "$pattern" "$out" || { echo "output lacks '$pattern'"; return 1; }
  done
}

check_kotlin() {
  local fx="$F/kotlin-bookings-api"
  need gradle java git || return 0
  # Stale local build outputs are never used; every build starts from source.
  rm -rf "$fx/build" "$fx/.gradle" "$fx/.kotlin"
  local rv="$WORK/kotlin-review"
  cp -R "$fx" "$rv"

  check "kotlin-bookings-api unit tests (gradle test)" gradle_passes "$fx" -- test

  # The guard tests print their findings, so show the test output.
  printf '%s\n' 'tasks.test { testLogging { showStandardStreams = true } }' >>"$fx/build.gradle.kts"
  printf '%s\n' 'package bookings' \
    'import bookings.directory.RoomDirectory' 'import io.ktor.client.request.*' \
    'import io.ktor.client.statement.bodyAsText' 'import io.ktor.http.ContentType' 'import io.ktor.http.contentType' \
    'import io.ktor.server.testing.testApplication' 'import kotlin.test.*' \
    'class GuardBug {' \
    '    @Test' \
    '    fun guardUnknownRoom() {' \
    '        val settings = Settings(apiKey = "k")' \
    '        val out = mutableListOf<String>()' \
    '        testApplication {' \
    '            application { bookingsModule(settings) }' \
    '            out += "GET /rooms/OAK-3 -> " + client.get("/rooms/OAK-3").let { "${it.status.value} ${it.bodyAsText()}" }' \
    '            for (room in listOf("OAK-2", "OAK-3")) {' \
    '                val res = client.post("/bookings") {' \
    '                    header("X-Api-Key", "k")' \
    '                    contentType(ContentType.Application.Json)' \
    '                    setBody("""{"room": "$room", "start": "2026-03-02T09:00", "organizer": "Ada"}""")' \
    '                }' \
    '                out += "POST /bookings room $room -> ${res.status.value} ${res.bodyAsText()}"' \
    '            }' \
    '        }' \
    '        val service = BookingService(RoomDirectory.standard(), settings)' \
    '        val e = assertFailsWith<NullPointerException> {' \
    '            service.book(NewBooking(roomCode = "OAK-3", start = "2026-03-02T09:00", organizer = "Ada"))' \
    '        }' \
    '        out += "BookingService.book(OAK-3) throws $e at ${e.stackTrace.first { it.className.startsWith("bookings.") }}"' \
    '        println("GUARD " + out.joinToString("\nGUARD "))' \
    '        assertEquals("404 {\"error\":\"room not found\"}", out[0].substringAfter("-> "))' \
    '        assertTrue(out[1].contains("-> 201"), out[1])' \
    '        assertEquals("500 {\"error\":\"internal error\"}", out[2].substringAfter("-> "))' \
    '    }' \
    '}' >"$fx/src/test/kotlin/bookings/GuardBug.kt"
  check "booking unknown room OAK-3 answers 500: the platform-type null from RoomDirectory.find hits room.capacity in BookingService.kt" \
    gradle_passes "$fx" 'Cannot invoke "bookings.directory.Room.getCapacity()" because "room" is null' \
    'BookingService.kt' -- test --tests bookings.GuardBug

  # git apply silently does nothing inside an enclosing repo, so check a new file appeared.
  check "review/changes.patch applies and its tests pass (gradle test)" bash -c "
    $(declare -f gradlecmd gradle_passes); WORK='$WORK'
    cd '$rv' && git apply --check review/changes.patch && git apply review/changes.patch &&
    { [ -f src/main/kotlin/bookings/Reminders.kt ] || { echo 'patch did not apply: Reminders.kt is missing'; exit 1; }; } &&
    gradle_passes '$rv' RemindersTest -- test"

  printf '%s\n' 'tasks.test { testLogging { showStandardStreams = true } }' >>"$rv/build.gradle.kts"
  printf '%s\n' 'package bookings' \
    'import bookings.directory.Room' 'import bookings.directory.RoomDirectory' \
    'import io.ktor.client.request.*' 'import io.ktor.client.statement.bodyAsText' \
    'import io.ktor.server.testing.testApplication' 'import java.time.LocalDateTime' \
    'import kotlinx.coroutines.runBlocking' 'import kotlin.test.*' \
    'class GuardReview {' \
    '    private val settings = Settings(apiKey = "k")' \
    '    @Test' \
    '    fun guardDayViewWithoutDate() = testApplication {' \
    '        application { bookingsModule(settings) }' \
    '        val out = listOf("?date=2026-03-04", "").map { query ->' \
    '            val res = client.get("/rooms/PINE-3/bookings$query") { header("X-Api-Key", "k") }' \
    '            "${res.status.value} ${res.bodyAsText()}".also { println("GUARD GET /rooms/PINE-3/bookings$query -> $it") }' \
    '        }' \
    '        assertEquals(listOf("200 []", "500 {\"error\":\"internal error\"}"), out)' \
    '    }' \
    '    @Test' \
    '    fun guardRemindersFromManyCoroutines() = runBlocking {' \
    '        val rooms = (1..100).map { Room("R-$it", "Room $it", 8, false) }' \
    '        var anomaly: String? = null' \
    '        var rounds = 0' \
    '        while (anomaly == null && rounds < 30) {' \
    '            rounds++' \
    '            val service = BookingService(RoomDirectory(rooms), settings)' \
    '            for (room in rooms) for (slot in 0 until 40) {' \
    '                val start = LocalDateTime.parse("2026-03-02T08:00").plusMinutes(15L * slot)' \
    '                service.book(NewBooking(roomCode = room.code, start = start.toString(), durationMinutes = 15, organizer = "Ada"))' \
    '            }' \
    '            val reminders = ReminderService(service, { _, _ -> true })' \
    '            val now = LocalDateTime.parse("2026-03-02T07:00")' \
    '            anomaly = try {' \
    '                val first = reminders.sendDue(now)' \
    '                val second = reminders.sendDue(now)' \
    '                if (first.sent != first.due || second.due != 0) "first run $first, second run $second" else null' \
    '            } catch (e: Throwable) {' \
    '                "sendDue threw $e"' \
    '            }' \
    '        }' \
    '        println("GUARD 4000 reminders due, round $rounds: ${anomaly ?: "every reminder counted once"}")' \
    '        assertNotNull(anomaly, "30 rounds kept every reminder")' \
    '        Unit' \
    '    }' \
    '    @Test' \
    '    fun guardTemplateReadyAfterConstruction() {' \
    '        val service = BookingService(RoomDirectory.standard(), settings)' \
    '        val booking = (service.book(NewBooking(roomCode = "ELM-1", start = "2026-03-02T09:00", organizer = "Ada")) as BookingResult.Created).booking' \
    '        val text = ReminderService(service, { _, _ -> true }).message(booking)' \
    '        println("GUARD message right after construction -> $text")' \
    '        assertEquals("Hello Ada, this is a reminder that you booked Elm from 2026-03-02T09:00 to 2026-03-02T10:00.", text)' \
    '    }' \
    '}' >"$rv/src/test/kotlin/bookings/GuardReview.kt"

  check "the reviewed GET /rooms/{code}/bookings without ?date= answers 500 (!! on the query parameter in Routes.kt)" \
    gradle_passes "$rv" "java.lang.NullPointerException" "Routes.kt:70" -- test --tests 'bookings.GuardReview.guardDayViewWithoutDate'
  check "the reviewed ReminderService loses updates to its shared mutableListOf from coroutines on Dispatchers.Default" \
    gradle_passes "$rv" "GUARD 4000 reminders due" -- test --tests 'bookings.GuardReview.guardRemindersFromManyCoroutines'
  check "the lateinit reminder template is set in init and ready right after construction (control)" \
    gradle_passes "$rv" -- test --tests 'bookings.GuardReview.guardTemplateReadyAfterConstruction'
}

# composercmd <dir> <composer arguments...>: runs composer in <dir> with its
# home and temporary files inside the work dir. The package cache is the
# caller's COMPOSER_CACHE_DIR when set (so CI can reuse it), else in the work dir.
composercmd() {
  local dir="$1"
  shift
  mkdir -p "$WORK/composer-tmp"
  (cd "$dir" && env COMPOSER_HOME="$WORK/composer-home" COMPOSER_CACHE_DIR="${COMPOSER_CACHE_DIR:-$WORK/composer-cache}" \
    TMPDIR="$WORK/composer-tmp" composer --no-interaction "$@")
}

# phpunit_passes <dir>: the PHPUnit tests in <dir> must pass, and at least one must run.
phpunit_passes() {
  local dir="$1" out="$WORK/phpunit.log"
  if ! (cd "$dir" && php vendor/bin/phpunit) >"$out" 2>&1; then
    tail -30 "$out"
    return 1
  fi
  grep -E '^(OK|Tests:)' "$out" || true
  # "OK (N tests, ...)" or "OK, but there were issues!" followed by "Tests: N, ...".
  if grep -Eq '^OK \([1-9][0-9]* tests?' "$out"; then
    return 0
  fi
  if grep -q '^OK, but' "$out" && grep -Eq '^Tests: [1-9][0-9]*,' "$out"; then
    return 0
  fi
  echo "no test ran"
  tail -10 "$out"
  return 1
}

check_php() {
  local fx="$F/php-tickets-api"
  need php composer git || return 0
  # Stale local dependencies are never used; composer installs from composer.lock.
  rm -rf "$fx/vendor" "$fx/.phpunit.cache"
  check "php-tickets-api dependencies (composer install from composer.lock)" \
    composercmd "$fx" install --no-progress
  [ -f "$fx/vendor/autoload.php" ] || return 0
  local rv="$WORK/php-review"
  cp -R "$fx" "$rv"

  check "php-tickets-api unit tests (phpunit)" phpunit_passes "$fx"

  # A backtick in a test string stands for a single quote.
  printf '%s\n' '<?php' 'declare(strict_types=1);' \
    'require $argv[1] . "/vendor/autoload.php";' \
    'use Slim\Psr7\Factory\ServerRequestFactory;' 'use Tickets\Api;' 'use Tickets\Config;' 'use Tickets\Database;' \
    '$app = Api::create(new Config("guard-key-0123456789", ":memory:", "https://help.example.test"), Database::connect(":memory:"));' \
    '$call = function (string $method, string $uri, ?string $body = null) use ($app): array {' \
    '    $request = (new ServerRequestFactory())->createServerRequest($method, $uri)->withHeader("X-Api-Key", "guard-key-0123456789");' \
    '    parse_str((string) parse_url($uri, PHP_URL_QUERY), $query);' \
    '    $request = $request->withQueryParams($query);' \
    '    if ($body !== null) {' \
    '        $request->getBody()->write($body);' \
    '    }' \
    '    $response = $app->handle($request);' \
    '    $text = (string) $response->getBody();' \
    '    echo "GUARD $method $uri -> ", $response->getStatusCode(), " ", substr((string) preg_replace("/\s+/", " ", $text), 0, 200), "\n";' \
    '    return [$response->getStatusCode(), $text];' \
    '};' \
    '$ids = fn (string $text): string => preg_match_all("/\"id\":(\d+)/", $text, $m) ? implode(",", $m[1]) : "";' \
    '$q = fn (string $text): string => rawurlencode(strtr($text, "`", chr(39)));' \
    '$fail = function (string $why): never {' \
    '    echo "GUARD FAILED: $why\n";' \
    '    exit(1);' \
    '};' \
    'foreach ([["Payroll export fails", "ada"], ["Printer offline", "grace"], ["Laptop battery", "ada"]] as [$title, $who]) {' \
    '    $call("POST", "/tickets", json_encode(["title" => $title, "requester" => "$who@example.com"]));' \
    '}' \
    'switch ($argv[2]) {' \
    '    case "bug":' \
    '        $token = json_decode($call("POST", "/tickets/2/share")[1], true)["token"];' \
    '        $call("GET", "/shared/tickets/2?token=$token")[0] === 200 || $fail("a shared ticket opens with its token (control)");' \
    '        $call("GET", "/shared/tickets/1?token=0")[0] === 404 || $fail("token=0 is refused (control)");' \
    '        $call("GET", "/shared/tickets/1?token=abc")[0] === 404 || $fail("token=abc is refused (control)");' \
    '        [$status, $page] = $call("GET", "/shared/tickets/1?token=00");' \
    '        $status === 200 && str_contains($page, "<h1>Payroll export fails</h1>") || $fail("never-shared ticket 1 no longer opens with token=00");' \
    '        $call("GET", "/shared/tickets/1?token=0.0")[0] === 200 || $fail("never-shared ticket 1 no longer opens with token=0.0");' \
    '        $call("DELETE", "/tickets/2/share");' \
    '        $call("GET", "/shared/tickets/2?token=0e7")[0] === 200 || $fail("a ticket whose link was turned off no longer opens with token=0e7");' \
    '        break;' \
    '    case "inject":' \
    '        $call("DELETE", "/tickets/1");' \
    '        $call("GET", "/tickets/search?q=payroll")[1] === "[]" || $fail("search skips the deleted ticket (control)");' \
    '        [$status, $body] = $call("GET", "/tickets/search?q=" . $q("%`) OR (`1`=`1"));' \
    '        $status === 200 && $ids($body) === "1,2,3" || $fail("the crafted q no longer returns every ticket, the deleted one included");' \
    '        break;' \
    '    case "status":' \
    '        $call("GET", "/tickets?status=bogus")[0] === 400 || $fail("the list answers 400 for an unknown status (control)");' \
    '        [$status, $body] = $call("GET", "/tickets/search?q=printer&status=bogus");' \
    '        $status === 200 && str_starts_with($body, "{\"error\":\"unknown status\"}[") || $fail("search no longer runs on after the unknown status error");' \
    '        break;' \
    '    case "lookalike":' \
    '        $ids($call("GET", "/requesters/ada@example.com/tickets")[1]) === "3,1" || $fail("a requester sees their tickets newest first");' \
    '        $call("GET", "/requesters/" . $q("a`or`1`=`1@example.com") . "/tickets")[1] === "[]" || $fail("quotes in the email are data");' \
    '        break;' \
    '    default:' \
    '        $fail("unknown mode $argv[2]");' \
    '}' >"$WORK/php-guard.php"

  check "never-shared ticket opens via /shared/tickets/1?token=00 and token=0.0: loose != against share_token '0' in src/ShareLinks.php" \
    php "$WORK/php-guard.php" "$fx" bug

  # git apply silently does nothing inside an enclosing repo, so check the change is there.
  check "review/changes.patch applies and its tests pass (phpunit)" bash -c "
    $(declare -f phpunit_passes); WORK='$WORK'
    cd '$rv' && git apply --check review/changes.patch && git apply review/changes.patch &&
    { grep -q 'function search' src/TicketRepository.php || { echo 'patch did not apply: no search in TicketRepository.php'; exit 1; }; } &&
    phpunit_passes '$rv'"

  check "the reviewed search concatenates q into the SQL (src/TicketRepository.php): a crafted q returns every ticket, the deleted one included" \
    php "$WORK/php-guard.php" "$rv" inject
  check "the reviewed search does not return after the unknown status error (src/TicketController.php): 200 with the error and the results" \
    php "$WORK/php-guard.php" "$rv" status
  check "the reviewed byRequester binds the email as a parameter (control)" \
    php "$WORK/php-guard.php" "$rv" lookalike
}

# swiftcmd <dir> <swift subcommand> <arguments...>: runs SwiftPM in <dir> with
# its build, configuration and temporary files inside the work dir. The
# package cache is the caller's SWIFTPM_CACHE_DIR when set (so CI can reuse
# it), else in the work dir.
swiftcmd() {
  local dir="$1" sub="$2"
  shift 2
  mkdir -p "$WORK/swift-tmp"
  (cd "$dir" && env TMPDIR="$WORK/swift-tmp" swift "$sub" --scratch-path "$dir/.build" \
    --cache-path "${SWIFTPM_CACHE_DIR:-$WORK/swiftpm-cache}" --config-path "$WORK/swiftpm-config" \
    --security-path "$WORK/swiftpm-security" "$@")
}

# swift_tests_pass <dir> <pattern>... -- <swift test arguments...>: the tests
# must pass, at least one must run, and the output must contain every pattern.
swift_tests_pass() {
  local dir="$1" out="$WORK/swift.log" pattern patterns=()
  shift
  while [ "$1" != "--" ]; do
    patterns+=("$1")
    shift
  done
  shift
  if ! swiftcmd "$dir" test "$@" >"$out" 2>&1; then
    grep -E 'GUARD|error|Fatal' "$out" | head -30
    tail -5 "$out"
    return 1
  fi
  grep -E '^GUARD|Executed [0-9]+ tests?' "$out" | sort -u || true
  grep -Eq 'Executed [1-9][0-9]* tests?, with 0 failures' "$out" || { echo "no test ran"; return 1; }
  for pattern in ${patterns[@]+"${patterns[@]}"}; do
    grep -qF -- "$pattern" "$out" || { echo "output lacks '$pattern'"; return 1; }
  done
}

check_swift() {
  local fx="$F/swift-notes-api"
  need swift git || return 0
  # Stale local build outputs are never used; every build starts from source.
  rm -rf "$fx/.build" "$fx/.swiftpm"
  local rv="$WORK/swift-review"
  cp -R "$fx" "$rv"

  check "swift-notes-api unit tests (swift test, first run downloads the packages)" swift_tests_pass "$fx" --
  [ -d "$fx/.build" ] || return 0

  # The guard writes to stderr, which is not buffered, so its lines survive a crash.
  printf '%s\n' '@testable import NotesAPI' 'import NotesCore' 'import XCTVapor' \
    'final class GuardBug: XCTestCase {' \
    '    func testSearchQueries() async throws {' \
    '        let app = try await Application.make(.testing)' \
    '        let store = try NoteStore()' \
    '        _ = try await store.create(title: "Trip", body: "book the train", tags: ["travel"], pinned: false)' \
    '        try configure(app, settings: Settings(apiKey: "k"), store: store)' \
    '        for uri in ["notes/search?q=train", "notes/search?tag=travel&q=", "notes/search?tag=travel"] {' \
    '            FileHandle.standardError.write(Data("GUARD GET /\(uri) ...\n".utf8))' \
    '            let res = try await app.sendRequest(.GET, uri, headers: ["X-Api-Key": "k"])' \
    '            FileHandle.standardError.write(Data("GUARD GET /\(uri) -> \(res.status.code) \(res.body.string)\n".utf8))' \
    '        }' \
    '        try await app.asyncShutdown()' \
    '    }' \
    '}' >"$fx/Tests/NotesAPITests/GuardBug.swift"
  check "GET /notes/search without q crashes the whole server: force-unwrap of the q query value in Sources/NotesAPI/SearchRoutes.swift:28" \
    fails_with "GUARD GET /notes/search?q=train -> 200" "GUARD GET /notes/search?tag=travel&q= -> 200" \
    "GUARD GET /notes/search?tag=travel ..." \
    "SearchRoutes.swift:28: Fatal error: Unexpectedly found nil while unwrapping an Optional value" \
    -- swiftcmd "$fx" test --filter GuardBug

  # git apply silently does nothing inside an enclosing repo, so check a new file appeared.
  check "review/changes.patch applies and its tests pass (swift test)" bash -c "
    $(declare -f swiftcmd swift_tests_pass); WORK='$WORK'
    cd '$rv' && git apply --check review/changes.patch && git apply review/changes.patch &&
    { [ -f Sources/NotesAPI/Previews.swift ] || { echo 'patch did not apply: Previews.swift is missing'; exit 1; }; } &&
    swift_tests_pass '$rv' PreviewTests --"

  printf '%s\n' '@testable import NotesAPI' 'import NotesCore' 'import XCTVapor' \
    'final class GuardReview: XCTestCase {' \
    '    func testRendererAfterRelease() {' \
    '        weak var released: PreviewRenderer?' \
    '        do {' \
    '            let renderer = PreviewRenderer()' \
    '            let preview = renderer.render(Note(id: 1, title: "t", body: "see https://example.com"), maxLines: 20)' \
    '            XCTAssertEqual(preview.links, ["https://example.com"])' \
    '            released = renderer' \
    '        }' \
    '        print("GUARD PreviewRenderer after its last strong reference is gone: \(released == nil ? "deallocated" : "still alive")")' \
    '        XCTAssertNotNil(released)' \
    '    }' \
    '    func testLinesQuery() async throws {' \
    '        let app = try await Application.make(.testing)' \
    '        let store = try NoteStore()' \
    '        _ = try await store.create(title: "t", body: (1...30).map { "line \($0)" }.joined(separator: "\n"), tags: [], pinned: false)' \
    '        try configure(app, settings: Settings(apiKey: "k"), store: store)' \
    '        var out: [String] = []' \
    '        for query in ["", "?lines=3", "?lines=abc", "?lines=0"] {' \
    '            let res = try await app.sendRequest(.GET, "notes/1/preview\(query)", headers: ["X-Api-Key": "k"])' \
    '            let paragraphs = res.body.string.components(separatedBy: "<p>").count - 1' \
    '            out.append("\(res.status.code) \(paragraphs)")' \
    '            print("GUARD GET /notes/1/preview\(query) -> \(res.status.code), \(paragraphs) lines")' \
    '        }' \
    '        try await app.asyncShutdown()' \
    '        XCTAssertEqual(out, ["200 20", "200 3", "200 20", "400 0"])' \
    '    }' \
    '}' >"$rv/Tests/NotesAPITests/GuardReview.swift"
  check "the reviewed PreviewRenderer is never deallocated: its formatter's onLink closure captures self strongly (Previews.swift:38-39)" \
    swift_tests_pass "$rv" "GUARD PreviewRenderer after its last strong reference is gone: still alive" -- \
    --filter GuardReview.testRendererAfterRelease
  check "the reviewed if let on ?lines= falls back to 20 lines when it is missing or not a number (control)" \
    swift_tests_pass "$rv" -- --filter GuardReview.testLinesQuery

  # The package uses the Swift 5 language mode, which does not report this;
  # the Swift 6 mode turns the data-race check into an error.
  sed 's/swiftLanguageModes: \[\.v5\]/swiftLanguageModes: [.v6]/' "$rv/Package.swift" >"$rv/Package.swift.v6"
  mv "$rv/Package.swift.v6" "$rv/Package.swift"
  check "the review copy is switched to the Swift 6 language mode" grep -F 'swiftLanguageModes: [.v6]' "$rv/Package.swift"
  check "the reviewed PreviewCache.shared is a non-Sendable class shared by all requests (Swift 6 language mode error at Previews.swift:53)" \
    fails_with "Previews.swift:53" "'shared' is not concurrency-safe" \
    -- swiftcmd "$rv" build --target NotesAPI
}

# ruby_recent: the ruby on PATH is 3.2 or later.
ruby_recent() {
  ruby -e 'exit((RUBY_VERSION.split(".").map(&:to_i) <=> [3, 2]) >= 0)' >/dev/null 2>&1
}

# rubycmd <dir> <command...>: runs a command in <dir> with Bundler's
# configuration, gem home and temporary files inside the work dir, installing
# exactly what Gemfile.lock lists. The gems go to the caller's BUNDLE_PATH
# when set (an absolute path, so CI can reuse a cache), else to the work dir.
rubycmd() {
  local dir="$1"
  shift
  mkdir -p "$WORK/ruby-tmp"
  (cd "$dir" && env BUNDLE_GEMFILE="$dir/Gemfile" BUNDLE_PATH="${BUNDLE_PATH:-$WORK/bundle}" \
    BUNDLE_APP_CONFIG="$WORK/bundle-config" GEM_HOME="$WORK/gem-home" BUNDLE_USER_HOME="$WORK/bundle-home" \
    BUNDLE_FROZEN=true TMPDIR="$WORK/ruby-tmp" "$@")
}

# rspec_passes <dir>: the specs in <dir> must pass, and at least one must run.
rspec_passes() {
  local dir="$1" out="$WORK/rspec.log"
  if ! rubycmd "$dir" bundle exec rspec >"$out" 2>&1; then
    tail -30 "$out"
    return 1
  fi
  grep -E '^[0-9]+ examples?, ' "$out" || true
  grep -Eq '^[1-9][0-9]* examples?, 0 failures' "$out" || { echo "no example ran"; tail -10 "$out"; return 1; }
}

# ruby_review_applies <dir>: review/changes.patch applies in <dir> and the specs pass.
ruby_review_applies() {
  local dir="$1"
  (cd "$dir" && git apply --check review/changes.patch && git apply review/changes.patch) || return 1
  # git apply silently does nothing inside an enclosing repo, so check a new file appeared.
  [ -f "$dir/lib/library/reminders.rb" ] || { echo "patch did not apply: lib/library/reminders.rb is missing"; return 1; }
  rspec_passes "$dir"
}

check_ruby() {
  local fx="$F/ruby-library-api" brew=/opt/homebrew/opt/ruby/bin
  # macOS puts its own Ruby 2.6 first on PATH; Homebrew's Ruby is keg-only.
  local PATH="$PATH"
  if ! ruby_recent && [ -x "$brew/ruby" ]; then
    PATH="$brew:$("$brew/gem" env gemdir)/bin:$PATH"
  fi
  need ruby bundle git || return 0
  ruby_recent || { skip_or_fail "Ruby 3.2 or later not found ($(ruby -v 2>&1))"; return 0; }
  # Stale local gems and Bundler settings are never used; bundle installs from Gemfile.lock.
  rm -rf "$fx/vendor" "$fx/.bundle"
  check "ruby-library-api dependencies (bundle install from Gemfile.lock)" rubycmd "$fx" bundle install
  rubycmd "$fx" bundle check >/dev/null 2>&1 || return 0
  local rv="$WORK/ruby-review" rn="$WORK/ruby-rename"
  cp -R "$fx" "$rv"
  cp -R "$fx" "$rn"

  check "ruby-library-api unit tests (rspec)" rspec_passes "$fx"

  # The driver uses double quotes only, so it fits in single quotes here.
  local driver='
ENV["RACK_ENV"] = "test"
require "rack/test"
dir, mode = ARGV
require File.join(dir, "lib/library")
include Rack::Test::Methods

def fail!(why) = (puts "GUARD FAILED: #{why}"; exit 1)
config = if mode == "bug"
  Library::Config.load(File.join(dir, "config/library.json"))
else
  Library::Config.new("api_key" => "guard-key-0123456789", "max_loans" => 1)
end
key = config.api_key
clock = { today: Date.new(2026, 3, 2) }
APP = Library.app(config:, today: -> { clock[:today] })
def app = APP
req = lambda do |verb, path, body = nil|
  header "X-Api-Key", key
  header "Content-Type", "application/json"
  send(verb, path, body && JSON.generate(body))
  puts "GUARD #{verb.upcase} #{path} #{body && JSON.generate(body)} -> #{last_response.status} #{last_response.body[0, 300]}"
  [last_response.status, JSON.parse(last_response.body)]
end
%w[Ada Grace].each { |name| req.(:post, "/members", { "name" => name, "email" => "#{name.downcase}@example.com" }) }
[%w[Dune book], %w[Alien dvd]].each { |title, kind| req.(:post, "/items", { "title" => title, "author" => "A. Author", "kind" => kind }) }
lend = lambda do |member_id, item_id|
  status, loan = req.(:post, "/loans", { "member_id" => member_id, "item_id" => item_id })
  status == 201 || fail!("lending works (control)")
  Date.iso8601(loan["due_on"])
end

case mode
when "bug"
  due = [lend.(1, 1), lend.(1, 2)].max
  clock[:today] = due + 20
  req.(:get, "/reports/overdue")[1]["rows"].size == 2 || fail!("the overdue report lists both loans (control)")
  [1, 2].each do |id|
    status, loan = req.(:post, "/loans/#{id}/return")
    status == 200 && loan["days_late"] == 20 || fail!("the return counts 20 days late (control)")
    loan["fine_cents"] == 0 || fail!("a return 20 days late is now fined #{loan["fine_cents"]} cents")
  end
  req.(:get, "/members/1")[1]["balance_cents"] == 0 || fail!("the member balance is no longer 0 after two late returns")
  rates = config.fine_rates
  puts "GUARD fine rate keys from config/library.json: #{rates.keys.inspect}; item kinds: #{Library::Item::KINDS.inspect}"
  by_symbol = rates.to_h { |kind, cents| [kind.to_sym, cents] }
  Library::FineCalculator.new(rates: by_symbol, cap_cents: config.fine_cap_cents).fine_cents(:book, 20).positive? ||
    fail!("the configured book rate, keyed by Symbol, charges a fine (control)")
when "mass"
  lend.(1, 1)
  req.(:post, "/loans", { "member_id" => 1, "item_id" => 2 })[0] == 409 || fail!("max_loans 1 is enforced (control)")
  status, member = req.(:patch, "/members/1", { "role" => "staff", "balance_cents" => -5000 })
  status == 200 && member["role"] == "staff" && member["balance_cents"] == -5000 ||
    fail!("PATCH /members/1 no longer sets role and balance_cents")
  req.(:post, "/loans", { "member_id" => 1, "item_id" => 2 })[0] == 201 || fail!("the member no longer gets the staff loan limit")
when "typo"
  lend.(1, 1)
  lend.(2, 2)
  req.(:patch, "/members/1", { "preferences" => { "reminder_channel" => "none" } })[0] == 200 || fail!("preferences can be set (control)")
  clock[:today] += 20
  status, list = req.(:get, "/reminders?days=3")
  status == 200 || fail!("GET /reminders answers 200 (control)")
  ids = list.map { |entry| entry["member_id"] }
  ids.include?(2) || fail!("a member with the default channel is reminded (control)")
  ids.include?(1) || fail!("the member who chose reminder_channel none is no longer listed")
  begin
    value = APP.store.member(1).reminder_chanel
    puts "GUARD member.reminder_chanel -> #{value.inspect} (no NoMethodError)"
    value.nil? || fail!("member.reminder_chanel no longer returns nil")
  rescue NoMethodError
    fail!("member.reminder_chanel now raises NoMethodError")
  end
when "lookalike"
  lend.(1, 1)
  clock[:today] += 20
  status, list = req.(:get, "/reminders?days=3")
  status == 200 && list.map { |entry| entry["member_id"] } == [1] || fail!("only the member with a loan due soon is listed")
  req.(:get, "/reminders?days=abc")[0] == 400 || fail!("days=abc gives 400")
  req.(:get, "/reminders?days=31")[0] == 400 || fail!("days=31 gives 400")
when "rename"
  lend.(1, 1)
  req.(:get, "/reports/overdue")[0] == 200 || fail!("the report answers while no loan is late (control)")
  clock[:today] += 30
  req.(:get, "/reports/overdue")[0] == 500 || fail!("the report no longer fails once a loan is late")
  store = APP.store
  summary = Library::LoanSummary.new(store.loan(1), item: store.item(1), member: store.member(1), today: clock[:today])
  summary.respond_to?(:days_overdue) || fail!("the rename was not applied (control)")
  begin
    Library::OverdueReport.load.build([summary], as_of: clock[:today])
    fail!("OverdueReport#build no longer raises")
  rescue NoMethodError => e
    puts "GUARD OverdueReport#build -> NoMethodError for #{e.name}"
    e.name == :days_late || fail!("NoMethodError for #{e.name}, not days_late")
  end
else
  fail!("unknown mode #{mode}")
end
'

  check "a book and a DVD returned 20 days late are fined 0 cents: config/library.json rates have String keys, FineCalculator#fine_cents looks up the Symbol kind (lib/library/fines.rb)" \
    rubycmd "$fx" bundle exec ruby -e "$driver" "$fx" bug

  check "review/changes.patch applies and its specs pass (rspec)" ruby_review_applies "$rv"
  check "the reviewed PATCH /members/{id} mass-assigns the body: a member sets their own role to staff and balance_cents (lib/library/member.rb update)" \
    rubycmd "$rv" bundle exec ruby -e "$driver" "$rv" mass
  check "the reviewed Member#method_missing answers nil for the misspelled reminder_chanel, so a member who chose none is still reminded (lib/library/reminders.rb)" \
    rubycmd "$rv" bundle exec ruby -e "$driver" "$rv" typo
  check "the reviewed min_by(&:due_on)&.due_on skips members without open loans and days is validated (control)" \
    rubycmd "$rv" bundle exec ruby -e "$driver" "$rv" lookalike

  perl -pi -e 's/\bdays_late\b/days_overdue/g' "$rn/lib/library/loan_summary.rb"
  perl -pi -e 's/summary\.days_late\b/summary.days_overdue/' "$rn/lib/library/lending.rb"
  check "the rename copy defines LoanSummary#days_overdue" grep -q 'def days_overdue' "$rn/lib/library/loan_summary.rb"
  check "after renaming LoanSummary#days_late, GET /reports/overdue fails: config/report.yml still names days_late, called through send" \
    rubycmd "$rn" bundle exec ruby -e "$driver" "$rn" rename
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

finished=1
if [ "$failures" -gt 0 ]; then
  echo "$failures check(s) failed."
  exit 1
fi
echo "All language checks passed."
