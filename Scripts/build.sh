#!/bin/bash
# Builds MenuBar Studio into dist/MenuBar Studio.app
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="MenuBar Studio"
DIST="$ROOT/dist"
APP="$DIST/$APP_NAME.app"
BUILD="$ROOT/.build"

mkdir -p "$BUILD" "$DIST"

echo "==> Compiling Objective-C visibility shim…"
xcrun clang -fobjc-arc -O2 -mmacosx-version-min=14.0 -c "$ROOT/Sources/Services/VisibilityShim.m" -o "$BUILD/VisibilityShim.o"

echo "==> Compiling Swift sources…"
SOURCES=()
while IFS= read -r f; do
  SOURCES+=("$f")
done < <(find "$ROOT/Sources" -name '*.swift' | sort)

swiftc \
  -swift-version 5 \
  -O \
  -target arm64-apple-macos14.0 \
  -import-objc-header "$ROOT/Sources/Services/VisibilityShim.h" \
  "${SOURCES[@]}" \
  "$BUILD/VisibilityShim.o" \
  -o "$BUILD/MenuBarStudio"

echo "==> Assembling app bundle…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BUILD/MenuBarStudio" "$APP/Contents/MacOS/MenuBarStudio"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
printf 'APPL????' > "$APP/Contents/PkgInfo"

if [ -f "$ROOT/Resources/Icon/AppIcon.icns" ]; then
  cp "$ROOT/Resources/Icon/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
else
  echo "!! Resources/Icon/AppIcon.icns not found yet — building with the generic icon."
fi

if [ -f "$ROOT/Resources/Icon/AppIcon-512.png" ]; then
  cp "$ROOT/Resources/Icon/AppIcon-512.png" "$APP/Contents/Resources/AppIcon-512.png"
fi

if [ -d "$ROOT/Resources/Localization" ]; then
  rm -rf "$APP/Contents/Resources/Localization"
  cp -R "$ROOT/Resources/Localization" "$APP/Contents/Resources/Localization"
fi

echo "==> Ad-hoc signing…"
codesign --force --deep --sign - --timestamp=none "$APP" >/dev/null 2>&1 || {
  echo "!! codesign failed; continuing with unsigned bundle"
}

echo "==> Built: $APP"
/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Contents/Info.plist"
du -sh "$APP"
