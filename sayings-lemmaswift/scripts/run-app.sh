#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$ROOT/.build/Sayings.app"
CONTENTS="$APP_DIR/Contents"
MACOS="$CONTENTS/MacOS"

export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-/tmp/clang-cache}"
export SWIFT_MODULECACHE_PATH="${SWIFT_MODULECACHE_PATH:-/tmp/clang-cache}"

echo "==> Building SayingsApp..."
xcrun swift build --package-path "$ROOT" --product SayingsApp --disable-sandbox \
  --scratch-path "$ROOT/.build" \
  --cache-path /tmp/swift-cache \
  --config-path /tmp/swift-cache \
  --security-path /tmp/swift-cache \
  --manifest-cache none

mkdir -p "$MACOS"
cp "$ROOT/.build/debug/SayingsApp" "$MACOS/SayingsApp"

cat > "$CONTENTS/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleExecutable</key>
  <string>SayingsApp</string>
  <key>CFBundleIdentifier</key>
  <string>dev.lemmaswift.sayings</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>Sayings</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>0.1.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
EOF

# Ad-hoc sign so macOS UserNotifications and local launch work smoothly.
codesign --force --deep --sign - "$APP_DIR" >/dev/null 2>&1 || true

echo "==> Built $APP_DIR"
if [[ "${1:-}" != "--build-only" ]]; then
  echo "==> Launching Sayings.app..."
  open "$APP_DIR"
fi
