#!/usr/bin/env bash
# Builds build/Marginleaf.app and build/Marginleaf.dmg (Apple Silicon only). Run on macOS.
#   VERSION=0.1.0 BUILD=1 bash scripts/make-app.sh
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${VERSION:-0.0.0-dev}"
BUILD="${BUILD:-1}"

# SELFTEST=1 compiles in the CI self-test hook (MARGINLEAF_SELFTEST). Releases are built without it.
FLAGS=(-c release --arch arm64)
if [[ "${SELFTEST:-0}" == "1" ]]; then FLAGS+=(-Xswiftc -DSELFTEST); fi

swift build "${FLAGS[@]}"
BIN="$(swift build "${FLAGS[@]}" --show-bin-path)/Marginleaf"

if [[ "${SELFTEST:-0}" != "1" ]] && grep -a -q MARGINLEAF_SELFTEST "$BIN"; then
  echo "error: the self-test hook is in a build that should not have it" >&2
  exit 1
fi

rm -rf build
APP="build/Marginleaf.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Marginleaf"
sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD/" Resources/Info.plist > "$APP/Contents/Info.plist"
plutil -lint "$APP/Contents/Info.plist"

# Mermaid (MIT), read only when a note contains a diagram.
cp Resources/mermaid.min.js "$APP/Contents/Resources/mermaid.min.js"

# Licences travel with the binary.
cp LICENSE THIRD-PARTY-NOTICES.md "$APP/Contents/Resources/"

# Icon: Resources/AppIcon.iconset holds every size Apple expects (16 to 512 at 1x and 2x),
# pre-rendered from AppIcon.png (1024px) with Lanczos resampling so small sizes stay sharp.
iconutil -c icns Resources/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"

# Ad-hoc signature. Not an Apple Developer ID, so Gatekeeper still asks on first launch.
codesign --force --sign - "$APP"

# Disk image: the app and an Applications shortcut, on a background that says "drag here".
# create-dmg (Homebrew) lays the window out; if it is not installed, fall back to a plain image.
DMG="build/Marginleaf.dmg"
STAGE="build/dmg"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
if command -v create-dmg >/dev/null 2>&1 && create-dmg \
    --volname "Marginleaf" \
    --background "Resources/dmg-background.png" \
    --window-pos 200 120 --window-size 600 400 \
    --icon-size 128 \
    --icon "Marginleaf.app" 150 200 \
    --app-drop-link 450 200 \
    --hide-extension "Marginleaf.app" \
    --no-internet-enable \
    "$DMG" "$STAGE"; then
  echo "dmg: styled with create-dmg"
else
  echo "dmg: create-dmg unavailable or failed, using a plain image"
  rm -f "$DMG"
  ln -s /Applications "$STAGE/Applications"
  hdiutil create -volname "Marginleaf" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
fi
rm -rf "$STAGE"

echo "Built Marginleaf $VERSION ($BUILD)"
du -sh "$APP" build/Marginleaf.dmg
