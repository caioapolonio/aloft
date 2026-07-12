#!/bin/bash
# Builds Aloft.app from the SwiftPM executable and ad-hoc code-signs it.
# Usage: ./build-app.sh [debug|release]   (default: debug)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
CONFIG="${1:-debug}"
APP="$ROOT/build/Aloft.app"

echo "==> swift build ($CONFIG)"
swift build -c "$CONFIG"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

echo "==> assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/Aloft" "$APP/Contents/MacOS/Aloft"
cp "$ROOT/bundle/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/bundle/Aloft.icns" "$APP/Contents/Resources/Aloft.icns"

echo "==> code-signing (ad-hoc)"
codesign --force --sign - \
	--entitlements "$ROOT/bundle/Aloft.entitlements" \
	--options runtime \
	"$APP" 2>/dev/null || codesign --force --sign - "$APP"

echo "==> done: $APP"
echo "    run with:  open \"$APP\""
