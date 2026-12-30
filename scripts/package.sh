#!/usr/bin/env bash
# Builds build/Ukemi.app, signed for this Mac only. `--install` also copies it to /Applications.
set -euo pipefail
cd "$(dirname "$0")/.."
INSTALL=false
case "${1:-}" in
  "") ;;
  --install) INSTALL=true ;;
  *) echo "usage: scripts/package.sh [--install]" >&2; exit 2 ;;
esac
ID=com.develiott.Ukemi
APP=build/Ukemi.app
BIN=build/ukemi-release
VERSION=$(sed -n 's/^ *version: "\(.*\)"/\1/p' package.blood)

mkdir -p build
blood build --release -o "$BIN"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Ukemi"
MIN=$(otool -l "$BIN" | awk '/minos/ {print $2; exit}')
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Ukemi</string>
  <key>CFBundleDisplayName</key><string>Ukemi</string>
  <key>CFBundleIdentifier</key><string>$ID</string>
  <key>CFBundleExecutable</key><string>Ukemi</string>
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
