#!/bin/bash
# Regenerates docs/demo.png: a macOS wallpaper with the app icon centered.
# The wallpaper is Apple artwork used only as a placeholder, until a real screen
# recording replaces it. Requires docs/icon.png (run make-icon.sh first).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WALLPAPER="${1:-/System/Library/Desktop Pictures/iMac Purple.heic}"

swift "$ROOT/scripts/make-demo.swift" "$WALLPAPER" "$ROOT/docs/icon.png" "$ROOT/docs/demo.png"
echo "wrote docs/demo.png"
