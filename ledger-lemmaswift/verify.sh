#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
LEMMASWIFT="${LEMMASWIFT:-$ROOT/../../LemmaSwift/tools/.build/debug/lemmaswift}"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-/tmp/clang-cache}"
export SWIFT_MODULECACHE_PATH="${SWIFT_MODULECACHE_PATH:-/tmp/clang-cache}"

echo "==> Running lemmaswift check (swiftChecked + ConservationAndPriorityProofs.dfy)"
"$LEMMASWIFT" check --config "$ROOT/lemmaswift.toml"

echo "==> Running dafny audit (0 assumptions/axioms expected)"
dafny audit "$ROOT/Proofs/LedgerCore/dfyconfig.toml"

echo "==> Checking proof workspace freshness"
"$LEMMASWIFT" freshness --config "$ROOT/lemmaswift.toml"

echo "==> Building LedgerCore, TradingBlotterApp, and running LedgerCoreTests"
xcrun swift build --package-path "$ROOT" --disable-sandbox \
  --scratch-path "$ROOT/.build" \
  --cache-path /tmp/swift-cache \
  --config-path /tmp/swift-cache \
  --security-path /tmp/swift-cache \
  --manifest-cache none
"$ROOT/.build/debug/LedgerCoreTests"
