#!/usr/bin/env bash
# Builds build/Ukemi.app, signed for this Mac only. `--install` also copies it to /Applications.
# `--out DIR` builds DIR/Ukemi.app instead: release.sh signs that one.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=build
INSTALL=false
case "${1:-}" in
  "") ;;
  --install) INSTALL=true ;;
  --out) OUT=${2:?--out needs a folder} ;;
  *) echo "usage: scripts/package.sh [--install | --out DIR]" >&2; exit 2 ;;
esac
APP=$OUT/Ukemi.app
BIN=$OUT/ukemi-release
VERSION=$(sed -n 's/^ *version: "\(.*\)"/\1/p' package.blood)
ID=$(sed -n 's/^pub const BUNDLE_ID: str = "\(.*\)"/\1/p' src/updates.blood)
# What's in the program has to be what the scripts go by.
grep -q "^pub const VERSION: str = \"$VERSION\"" src/updates.blood || { echo "package: VERSION in src/updates.blood isn't $VERSION, the one in package.blood" >&2; exit 1; }
if [[ -f assets/update-key.pub ]]; then
  grep -qF "$(tail -n 1 assets/update-key.pub)" src/updates.blood || { echo "package: UPDATE_KEY in src/updates.blood isn't the key in assets/update-key.pub" >&2; exit 1; }
fi

mkdir -p build "$OUT"
UPDATER=$(scripts/updater.sh)
blood build --release -o "$BIN"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Ukemi"
# It has code by others in it.
cp "$UPDATER/updater/lib/LICENSES.txt" "$APP/Contents/Resources/updater-licenses.txt"
cp assets/pierre-icons/LICENSE.md "$APP/Contents/Resources/pierre-icons-license.md"
MIN=$(otool -l "$BIN" | awk '/minos/ {print $2; exit}')
# Assets.car has the layers, for macOS 26 and later, and AppIcon.icns is for the ones before. The paths are whole ones:
# a helper of Xcode's that may have been started from another folder does the work.
if ! xcrun actool "$PWD/assets/AppIcon.icon" --compile "$PWD/$APP/Contents/Resources" --platform macosx --minimum-deployment-target "$MIN" \
  --app-icon AppIcon --output-partial-info-plist "$PWD/build/icon.plist" --warnings --errors >build/icon.log 2>&1 ||
  [[ ! -f "$APP/Contents/Resources/Assets.car" || ! -f "$APP/Contents/Resources/AppIcon.icns" ]]; then
  cat build/icon.log >&2
  echo "couldn't build the icon. It takes Xcode 26 or later." >&2
  exit 1
fi
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Ukemi</string>
  <key>CFBundleDisplayName</key><string>Ukemi</string>
  <key>CFBundleIdentifier</key><string>$ID</string>
  <key>CFBundleExecutable</key><string>Ukemi</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIconName</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>$MIN</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSSupportsAutomaticGraphicsSwitching</key><true/>
</dict></plist>
PLIST
plutil -lint "$APP/Contents/Info.plist" >/dev/null
codesign --force --sign - "$APP"
echo "Built $APP"
if $INSTALL; then
  rm -rf /Applications/Ukemi.app
  cp -R "$APP" /Applications/
  echo "Installed /Applications/Ukemi.app"
fi
