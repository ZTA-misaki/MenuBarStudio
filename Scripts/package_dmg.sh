#!/bin/bash
# Builds dist/MenuBar Studio <version>.dmg from dist/MenuBar Studio.app.
#
# The disk image contains the app, an Applications symlink for drag-install,
# and the local install notes. Run Scripts/build.sh first.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="$ROOT/dist"
APP="$DIST/MenuBar Studio.app"
BUILD_DIR="$ROOT/.build"

if [ ! -d "$APP" ]; then
  echo "!! Missing $APP — run Scripts/build.sh first."
  exit 1
fi

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")"
BUILD="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist")"
VOLNAME="MenuBar Studio $VERSION"
DMG="$DIST/MenuBar-Studio-$VERSION.dmg"
STAGE="$BUILD_DIR/dmg-stage"

echo "==> Staging MenuBar Studio $VERSION (build $BUILD)…"
rm -rf "$STAGE"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/MenuBar Studio.app"
ln -s /Applications "$STAGE/Applications"
if [ -f "$DIST/安装说明.txt" ]; then
  cp "$DIST/安装说明.txt" "$STAGE/安装说明.txt"
fi

echo "==> Creating compressed disk image…"
rm -f "$DMG"
hdiutil create \
  -volname "$VOLNAME" \
  -srcfolder "$STAGE" \
  -ov \
  -format UDZO \
  -fs HFS+ \
  "$DMG" >/dev/null

hdiutil verify "$DMG" >/dev/null
rm -rf "$STAGE"

echo "==> Built: $DMG"
ls -lh "$DMG"
shasum -a 256 "$DMG"
