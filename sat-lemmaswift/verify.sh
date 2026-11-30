#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
LEMMASWIFT="${LEMMASWIFT:-$ROOT/../../LemmaSwift/tools/.build/debug/lemmaswift}"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-/tmp/clang-cache}"
export SWIFT_MODULECACHE_PATH="${SWIFT_MODULECACHE_PATH:-/tmp/clang-cache}"

echo "==> 1. Verifying SATCore with LemmaSwift + Dafny"
"$LEMMASWIFT" check --config "$ROOT/lemmaswift.toml"

echo "==> 2. Auditing generated + authored Dafny proofs (must be 0 findings)"
dafny audit "$ROOT/Proofs/SATCore/dfyconfig.toml"

echo "==> 3. Checking proof workspace freshness"
"$LEMMASWIFT" freshness --config "$ROOT/lemmaswift.toml"

echo "==> 4. Building & running native Swift 6 SATCoreTests"
xcrun swift build --package-path "$ROOT" --disable-sandbox --scratch-path "$ROOT/.build" \
  --cache-path /tmp/swift-cache --config-path /tmp/swift-cache --security-path /tmp/swift-cache --manifest-cache none \
  --product SATCoreTests
"$ROOT/.build/debug/SATCoreTests"

echo "==> 5. Building SATLabApp (macOS SwiftUI)"
xcrun swift build --package-path "$ROOT" --disable-sandbox --scratch-path "$ROOT/.build" \
  --cache-path /tmp/swift-cache --config-path /tmp/swift-cache --security-path /tmp/swift-cache --manifest-cache none \
  --product SATLabApp

echo "ALL SAT-LEMMASWIFT CHECKS PASSED!"
