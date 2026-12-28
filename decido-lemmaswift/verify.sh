#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
LEMMASWIFT="${LEMMASWIFT:-$ROOT/../../LemmaSwift/tools/.build/debug/lemmaswift}"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-/tmp/clang-cache}"
export SWIFT_MODULECACHE_PATH="${SWIFT_MODULECACHE_PATH:-/tmp/clang-cache}"

echo "==> 1. Verifying DecisionCore with LemmaSwift + Dafny (swiftChecked + opaque)"
"$LEMMASWIFT" check --timeout 30 --config "$ROOT/lemmaswift.toml"

echo "==> 2. Auditing generated + authored Dafny proofs (must be 0 findings)"
dafny audit "$ROOT/Proofs/DecisionCore/dfyconfig.toml"

echo "==> 3. Checking proof workspace freshness"
"$LEMMASWIFT" freshness --config "$ROOT/lemmaswift.toml"

echo "==> 4. Running native Swift 6 DecisionCoreTests"
xcrun swift test --package-path "$ROOT" --disable-sandbox --scratch-path "$ROOT/.build" \
  --cache-path /tmp/swift-cache --config-path /tmp/swift-cache --security-path /tmp/swift-cache --manifest-cache none

echo "==> 5. Compiling & linking DecidoApp against iOS 17 Simulator SDK (Swift 6)"
IOS_SDK="$(xcrun --sdk iphonesimulator --show-sdk-path)"
IOS_OUT="/tmp/decido-ios-verify"
rm -rf "$IOS_OUT"
mkdir -p "$IOS_OUT"

SDKROOT="$IOS_SDK" xcrun swiftc -swift-version 6 -wmo \
  -sdk "$IOS_SDK" -target arm64-apple-ios17.0-simulator \
  -module-name DecisionCore \
  -emit-module -emit-module-path "$IOS_OUT/DecisionCore.swiftmodule" \
  -parse-as-library -emit-object -o "$IOS_OUT/DecisionCore.o" \
  "$ROOT"/Sources/DecisionCore/*.swift

SDKROOT="$IOS_SDK" xcrun swiftc -swift-version 6 -Xfrontend -disable-sandbox \
  -sdk "$IOS_SDK" -target arm64-apple-ios17.0-simulator \
  -I "$IOS_OUT" -module-name Decido -parse-as-library \
  "$IOS_OUT/DecisionCore.o" \
  "$ROOT"/App/DecidoApp/DecidoApp.swift \
  "$ROOT"/App/DecidoApp/State/*.swift \
  "$ROOT"/App/DecidoApp/Views/*.swift \
  -o "$IOS_OUT/Decido"

if command -v xcodegen >/dev/null 2>&1; then
  echo "==> 6. Verifying XcodeGen project generation"
  xcodegen generate --spec "$ROOT/project.yml" --project "$ROOT"
fi

echo "ALL DECIDO CHECKS PASSED!"
