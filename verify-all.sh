#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
export LEMMASWIFT="${LEMMASWIFT:-$ROOT/../LemmaSwift/tools/.build/debug/lemmaswift}"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-/tmp/clang-cache}"
export SWIFT_MODULECACHE_PATH="${SWIFT_MODULECACHE_PATH:-/tmp/clang-cache}"

if [[ ! -x "$LEMMASWIFT" ]]; then
  echo "==> Building LemmaSwift verifier..."
  xcrun swift build --package-path "$ROOT/../LemmaSwift/tools" --disable-sandbox \
    --scratch-path "$ROOT/../LemmaSwift/tools/.build" \
    --cache-path /tmp/swift-cache --config-path /tmp/swift-cache \
    --security-path /tmp/swift-cache --manifest-cache none
fi

STUDIES=(
  quota-lemmaswift
  sayings-lemmaswift
  crdt-lemmaswift
  rope-lemmaswift
  policy-lemmaswift
  raft-lemmaswift
  ledger-lemmaswift
  compiler-lemmaswift
  wire-lemmaswift
  sat-lemmaswift
  regex-lemmaswift
  rbtree-lemmaswift
  vault-lemmaswift
  sheet-lemmaswift
  decido-lemmaswift
  talktimer-lemmaswift
  kitchenscale-lemmaswift
)

echo "============================================================"
echo " LemmaSwift Showcase Suite — Verifying ${#STUDIES[@]} Case Studies"
echo "============================================================"

passed=0
for study in "${STUDIES[@]}"; do
  echo ""
  echo ">>> [$((passed + 1))/${#STUDIES[@]}] $study"
  "$ROOT/$study/verify.sh"
  passed=$((passed + 1))
done

echo ""
echo "============================================================"
echo " ALL $passed/${#STUDIES[@]} CASE STUDIES VERIFIED, AUDITED (0 FINDINGS), AND TESTED!"
echo "============================================================"
