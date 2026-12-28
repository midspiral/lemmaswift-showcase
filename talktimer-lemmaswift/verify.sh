#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
LEMMASWIFT="${LEMMASWIFT:-$ROOT/../../LemmaSwift/tools/.build/debug/lemmaswift}"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-/tmp/clang-cache}"
export SWIFT_MODULECACHE_PATH="${SWIFT_MODULECACHE_PATH:-/tmp/clang-cache}"

echo "==> 1. Verifying TalkTimerCore (opaque) & TalkTimerCodec (asciiNoCR) with LemmaSwift + Dafny"
"$LEMMASWIFT" check --timeout 30 --config "$ROOT/lemmaswift.toml"

echo "==> 2. Auditing all generated + authored Dafny proofs (must be 0 findings)"
dafny audit "$ROOT/Proofs/TalkTimerCore/dfyconfig.toml"
dafny audit "$ROOT/Proofs/TalkTimerCodec/dfyconfig.toml"

echo "==> 3. Checking proof workspace freshness"
"$LEMMASWIFT" freshness --config "$ROOT/lemmaswift.toml"

echo "==> 4. Running native Swift 6 TalkTimerCoreTests (Core + Codec)"
xcrun swift test --package-path "$ROOT" --disable-sandbox --scratch-path "$ROOT/.build" \
  --cache-path /tmp/swift-cache --config-path /tmp/swift-cache --security-path /tmp/swift-cache --manifest-cache none

echo "==> 5. Compiling & linking TalkTimerApp against iOS 17 Simulator SDK (Swift 6)"
IOS_SDK="$(xcrun --sdk iphonesimulator --show-sdk-path)"
IOS_OUT="/tmp/talktimer-ios-verify"
rm -rf "$IOS_OUT"
mkdir -p "$IOS_OUT"

SDKROOT="$IOS_SDK" xcrun swiftc -swift-version 6 -wmo \
  -sdk "$IOS_SDK" -target arm64-apple-ios17.0-simulator \
  -module-name TalkTimerCore \
  -emit-module -emit-module-path "$IOS_OUT/TalkTimerCore.swiftmodule" \
  -parse-as-library -emit-object -o "$IOS_OUT/TalkTimerCore.o" \
  "$ROOT"/Sources/TalkTimerCore/*.swift

SDKROOT="$IOS_SDK" xcrun swiftc -swift-version 6 -wmo \
  -sdk "$IOS_SDK" -target arm64-apple-ios17.0-simulator \
  -module-name TalkTimerCodec \
  -emit-module -emit-module-path "$IOS_OUT/TalkTimerCodec.swiftmodule" \
  -parse-as-library -emit-object -o "$IOS_OUT/TalkTimerCodec.o" \
  "$ROOT"/Sources/TalkTimerCodec/*.swift

SDKROOT="$IOS_SDK" xcrun swiftc -swift-version 6 -Xfrontend -disable-sandbox \
  -sdk "$IOS_SDK" -target arm64-apple-ios17.0-simulator \
  -I "$IOS_OUT" -module-name TalkTimer -parse-as-library \
  "$IOS_OUT/TalkTimerCore.o" "$IOS_OUT/TalkTimerCodec.o" \
  "$ROOT"/App/TalkTimerApp/TalkTimerApp.swift \
  "$ROOT"/App/TalkTimerApp/State/*.swift \
  "$ROOT"/App/TalkTimerApp/Views/*.swift \
  -o "$IOS_OUT/TalkTimer"

if command -v xcodegen >/dev/null 2>&1; then
  echo "==> 6. Verifying XcodeGen project generation"
  xcodegen generate --spec "$ROOT/project.yml" --project "$ROOT"
fi

echo "ALL TALKTIMER-TUTORIAL-LEMMASWIFT CHECKS PASSED!"
