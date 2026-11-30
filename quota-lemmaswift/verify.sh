#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")" && pwd)"
lemmaswift="${LEMMASWIFT:-$root/../../LemmaSwift/tools/.build/debug/lemmaswift}"

echo "==> Running lemmaswift check (translation + Dafny verification + BookingProofs.dfy)"
"$lemmaswift" check --config "$root/lemmaswift.toml"

echo "==> Running dafny audit (0 assumptions/axioms expected)"
dafny audit "$root/Proofs/QuotaCore/dfyconfig.toml"

echo "==> Running native Swift tests against QuotaCore"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/quota-tests.XXXXXX")"
trap 'rm -r "$tmp"' EXIT
swiftc="$(xcrun --find swiftc)"
"$swiftc" -sdk "$(xcrun --show-sdk-path)" -swift-version 6 -emit-module -emit-library \
  -module-name QuotaCore -parse-as-library \
  "$root"/Sources/QuotaCore/*.swift -o "$tmp/libQuotaCore.dylib" -emit-module-path "$tmp/QuotaCore.swiftmodule"
"$swiftc" -sdk "$(xcrun --show-sdk-path)" -swift-version 6 -parse-as-library \
  -I "$tmp" -L "$tmp" -lQuotaCore -Xlinker -rpath -Xlinker "$tmp" \
  "$root"/Tests/QuotaTests/main.swift -o "$tmp/QuotaTests"
"$tmp/QuotaTests"
