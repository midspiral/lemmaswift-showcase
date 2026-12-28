#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
export LEMMASWIFT="${LEMMASWIFT:-$ROOT/../../LemmaSwift/tools/.build/debug/lemmaswift}"
export CLANG_MODULE_CACHE_PATH=/tmp/clang-cache
export SWIFT_MODULECACHE_PATH=/tmp/clang-cache

DAFNY_BIN="${DAFNY_BIN:-$(command -v dafny || echo /opt/homebrew/bin/dafny)}"
XCODEGEN_BIN="${XCODEGEN_BIN:-$(command -v xcodegen || true)}"

mkdir -p /tmp/clang-cache /tmp/swift-cache

echo "=== [1/6] LemmaSwift formal verification (swiftChecked, timeout=60s) ==="
"$LEMMASWIFT" check --timeout 60 --config "$ROOT/lemmaswift.toml"

echo "=== [2/6] Dafny audit (strict 0 findings) ==="
AUDIT_OUT="$("$DAFNY_BIN" audit "$ROOT/Proofs/KitchenScaleCore/dfyconfig.toml" 2>&1)"
echo "$AUDIT_OUT"
if ! echo "$AUDIT_OUT" | grep -q "Dafny auditor completed with 0 findings"; then
  echo "ERROR: dafny audit did not report 0 findings!" >&2
  exit 1
fi

echo "=== [3/6] LemmaSwift proof freshness ==="
"$LEMMASWIFT" freshness --config "$ROOT/lemmaswift.toml"

echo "=== [4/6] Native Swift 6 unit tests (KitchenScaleCoreTests) ==="
xcrun swift test \
  --package-path "$ROOT" \
  --disable-sandbox \
  --scratch-path "$ROOT/.build" \
  --cache-path /tmp/swift-cache \
  --config-path /tmp/swift-cache \
  --security-path /tmp/swift-cache \
  --manifest-cache none

echo "=== [5/6] iOS 17 Simulator Swift 6 compile & link ==="
IOS_SDK="$(xcrun --sdk iphonesimulator --show-sdk-path)"
IOS_BUILD_DIR="/tmp/kitchenscale-lemmaswift-ios-build"
rm -rf "$IOS_BUILD_DIR"
mkdir -p "$IOS_BUILD_DIR"

SDKROOT="$IOS_SDK" xcrun swiftc \
  -sdk "$IOS_SDK" \
  -target arm64-apple-ios17.0-simulator \
  -swift-version 6 \
  -Xfrontend -disable-sandbox \
  -emit-module \
  -emit-library \
  -module-name KitchenScaleCore \
  -o "$IOS_BUILD_DIR/libKitchenScaleCore.dylib" \
  -emit-module-path "$IOS_BUILD_DIR/KitchenScaleCore.swiftmodule" \
  "$ROOT"/Sources/KitchenScaleCore/*.swift

SDKROOT="$IOS_SDK" xcrun swiftc \
  -sdk "$IOS_SDK" \
  -target arm64-apple-ios17.0-simulator \
  -swift-version 6 \
  -Xfrontend -disable-sandbox \
  -I "$IOS_BUILD_DIR" \
  -L "$IOS_BUILD_DIR" \
  -lKitchenScaleCore \
  -o "$IOS_BUILD_DIR/KitchenScaleApp" \
  "$ROOT"/App/KitchenScaleApp/*.swift

echo "iOS 17 Simulator binary linked cleanly at $IOS_BUILD_DIR/KitchenScaleApp"

if [[ -n "$XCODEGEN_BIN" ]]; then
  echo "=== [6/6] XcodeGen project generation ==="
  "$XCODEGEN_BIN" generate --spec "$ROOT/project.yml" --project "$ROOT"
fi

echo "=== ALL 6 VERIFICATION GATES PASSED ==="
