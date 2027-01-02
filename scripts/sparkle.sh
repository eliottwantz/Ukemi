#!/usr/bin/env bash
# Gets Sparkle, which updates the app, and prints the folder it's in. The version and its checksum are fixed here.
# `--into APP` also puts it in there, and `--sign APP OPTIONS` signs what's inside it with these options of codesign. The app
# itself has to be signed after that.
set -euo pipefail
[[ $# -lt 2 ]] || APP=$(cd "$2" && pwd)
cd "$(dirname "$0")/.."
VERSION=2.11.2
SHA=5bf1bedbee125ed4de7fa2499969976ba5bd8e2a5bd0c2e3a6ad8757178ac528
DIR=$PWD/build/sparkle-$VERSION
if [[ ! -d $DIR ]]; then
  mkdir -p build
  TMP=$(mktemp -d build/sparkle.XXXXXX)
  trap 'rm -rf "$TMP"' EXIT
  curl -fsSL -o "$TMP/sparkle.tar.xz" "https://github.com/sparkle-project/Sparkle/releases/download/$VERSION/Sparkle-$VERSION.tar.xz"
  echo "$SHA  $TMP/sparkle.tar.xz" | shasum -a 256 -c - >/dev/null || { echo "sparkle: the download isn't Sparkle $VERSION as it was released" >&2; exit 1; }
  mkdir "$TMP/files"
  tar -xJf "$TMP/sparkle.tar.xz" -C "$TMP/files"
  mv "$TMP/files" "$DIR"
fi
IN=${APP:-}/Contents/Frameworks/Sparkle.framework
case "${1:-}" in
  "") echo "$DIR" ;;
  --into)
    rm -rf "$IN"
    mkdir -p "$APP/Contents/Frameworks"
    # Ukemi is for Apple silicon only.
    ditto --arch arm64 "$DIR/Sparkle.framework" "$IN"
    # Only apps in Apple's sandbox need the services, and nothing that runs needs the headers.
    for part in XPCServices Headers PrivateHeaders Modules; do rm -rf "$IN/$part" "$IN/Versions/B/$part"; done
    cp "$DIR/LICENSE" "$APP/Contents/Resources/sparkle-license.txt" ;;
  --sign)
    # From the inside out, because each signature covers what's in it.
    for part in Versions/B/Autoupdate Versions/B/Updater.app ""; do codesign --force "${@:3}" "$IN/$part"; done ;;
  *) echo "usage: scripts/sparkle.sh [--into APP | --sign APP OPTIONS]" >&2; exit 2 ;;
esac
