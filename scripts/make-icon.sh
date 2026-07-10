#!/bin/bash
# Renders the app icon and builds bundle/Aloft.icns (+ a docs/icon.png reference).
# Requires: swift, sips, iconutil (all standard on macOS).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
ICONSET="$TMP/Aloft.iconset"
mkdir -p "$ICONSET" "$ROOT/docs"

echo "==> rendering master 1024px"
swift "$ROOT/scripts/make-icon.swift" 1024 "$TMP/icon_1024.png"
cp "$TMP/icon_1024.png" "$ROOT/docs/icon.png"

echo "==> generating iconset"
gen() { sips -z "$2" "$2" "$TMP/icon_1024.png" --out "$ICONSET/$1" >/dev/null; }
gen icon_16x16.png 16
gen icon_16x16@2x.png 32
gen icon_32x32.png 32
gen icon_32x32@2x.png 64
gen icon_128x128.png 128
gen icon_128x128@2x.png 256
gen icon_256x256.png 256
gen icon_256x256@2x.png 512
gen icon_512x512.png 512
gen icon_512x512@2x.png 1024

echo "==> building icns"
iconutil -c icns "$ICONSET" -o "$ROOT/bundle/Aloft.icns"
rm -rf "$TMP"
echo "==> wrote bundle/Aloft.icns and docs/icon.png"
