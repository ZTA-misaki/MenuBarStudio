#!/bin/bash
# Builds MenuBar Studio and installs it into /Applications.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="MenuBar Studio"
TARGET="/Applications/$APP_NAME.app"

"$ROOT/Scripts/build.sh"

echo "==> Installing to $TARGET…"
pkill -x MenuBarStudio 2>/dev/null || true
sleep 0.6
rm -rf "$TARGET"
ditto "$ROOT/dist/$APP_NAME.app" "$TARGET"

echo "==> Launching…"
open -a "$TARGET"
echo "Done. MenuBar Studio is now installed and running."
