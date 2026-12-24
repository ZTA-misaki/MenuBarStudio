#!/bin/bash
# Builds MenuBar Studio into dist/MenuBar Studio.app
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="MenuBar Studio"
DIST="$ROOT/dist"
APP="$DIST/$APP_NAME.app"
BUILD="$ROOT/.build"

mkdir -p "$BUILD" "$DIST"

# Under GitHub Actions the step log needs a login to read, so surface every
# failure as a public annotation: which line/command failed, plus a notice
# at each phase so the run page shows how far the build got.
# Plain ::error::/::notice:: annotations did not show on the public run
# page (runs #3/#5), so attach file/line/title properties and mirror every
# diagnostic into the step summary, which renders on the run Summary page.
annotate() {
  # $1 = error|notice, $2 = message (single line)
  local msg="$2"
  msg="${msg//%/%25}"
  msg="${msg//$'\r'/%0D}"
  echo "::$1 file=Scripts/build.sh,line=1,title=MenuBar Studio build::$msg"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    printf -- '- **%s:** %s\n' "$1" "$2" >> "$GITHUB_STEP_SUMMARY"
  fi
}

if [ "${GITHUB_ACTIONS:-}" = "true" ]; then
  trap 'annotate error "build.sh line $LINENO in ${FUNCNAME[*]:-main} failed (exit $?): $BASH_COMMAND"' ERR
fi

phase() {
  echo "==> $1"
  if [ "${GITHUB_ACTIONS:-}" = "true" ]; then
    annotate notice "build phase: $1"
  fi
}

# Runs a compile command, echoing its output. On failure under GitHub
# Actions, also emits the first error lines as ::error:: annotations so the
# cause is visible on the run page without opening the (login-gated) logs.
run_compile() {
  local log
  log="$(mktemp)"
  if "$@" >"$log" 2>&1; then
    cat "$log"
    rm -f "$log"
    return 0
  fi
  cat "$log"
  if [ "${GITHUB_ACTIONS:-}" = "true" ]; then
    local errors
    errors="$(grep -m 20 -E '(^| )(error|fatal error):|Undefined symbols|symbol\(s\) not found|^ld: ' "$log" || true)"
    if [ -z "$errors" ]; then
      errors="$(head -n 5 "$log")"
    fi
    printf '%s\n' "$errors" | while IFS= read -r line; do
      [ -n "$line" ] && annotate error "Build failed: $line"
    done
    # The grep above can miss failure shapes it does not know about, so also
    # mirror the tail of the raw log into the step summary.
    if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
      {
        printf -- '- **error:** compile log tail (%s):\n\n```\n' "$1"
        tail -n 40 "$log"
        printf '```\n'
      } >> "$GITHUB_STEP_SUMMARY"
    fi
  fi
  rm -f "$log"
  return 1
}

if [ "${GITHUB_ACTIONS:-}" = "true" ]; then
  annotate notice "Toolchain: $(swiftc --version 2>&1 | head -n 1) / $(xcrun --show-sdk-version 2>/dev/null || echo unknown) SDK / macOS $(sw_vers -productVersion)"
fi

phase "Compiling Objective-C visibility shim…"
run_compile xcrun clang -fobjc-arc -O2 -mmacosx-version-min=14.0 -c "$ROOT/Sources/Services/VisibilityShim.m" -o "$BUILD/VisibilityShim.o"

phase "Compiling Swift sources…"
SOURCES=()
while IFS= read -r f; do
  SOURCES+=("$f")
done < <(find "$ROOT/Sources" -name '*.swift' | sort)

run_compile swiftc \
  -swift-version 5 \
  -O \
  -target arm64-apple-macos14.0 \
  -import-objc-header "$ROOT/Sources/Services/VisibilityShim.h" \
  "${SOURCES[@]}" \
  "$BUILD/VisibilityShim.o" \
  -o "$BUILD/MenuBarStudio"

phase "Assembling app bundle…"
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

phase "Ad-hoc signing…"
codesign --force --deep --sign - --timestamp=none "$APP" >/dev/null 2>&1 || {
  echo "!! codesign failed; continuing with unsigned bundle"
}

echo "==> Built: $APP"
/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Contents/Info.plist"
du -sh "$APP"
