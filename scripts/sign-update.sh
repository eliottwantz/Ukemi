#!/usr/bin/env bash
# Signs the update that scripts/release.sh built, and uploads it with the DMG to a draft release on GitHub.
# The private update key comes on standard input, from Sealwax, where other programs can't read it as they could a
# variable. Run it with: scripts/release.sh --sign
set -euo pipefail
cd "$(dirname "$0")/.."
[[ ! -t 0 ]] || { echo "sign-update: run this through sealwax: scripts/release.sh --sign" >&2; exit 1; }
# The release command starts its tools with an empty standard input, so the key waits on descriptor 3.
exec 3<&0 </dev/null
OUT=build/release
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$OUT/Ukemi.app/Contents/Info.plist")
REPO=$(sed -n 's/^pub const PROJECT: str = "\(.*\)"/\1/p' src/updates.blood)
TEAM=$(sed -n 's/^pub const UPDATE_TEAM: str = "\(.*\)"/\1/p' src/updates.blood)
RELEASE=$(scripts/updater.sh)/build/release
rm -rf "$OUT/update"
# The log is public and for good, so a signature that isn't yours can be noticed. The update is made from the
# finished app, with patches from the last versions, and the DMG is for people who don't have the app yet.
"$RELEASE" make --app "$OUT/Ukemi.app" --project "github.com/$REPO" --public-key assets/update-key.pub \
  --key-command 'cat <&3' --team "$TEAM" --out "$OUT/update" --also "$OUT/Ukemi-$VERSION.dmg" \
  --draft "$(<"$OUT/ready")"
echo "Publishing it also creates the v$VERSION tag."
