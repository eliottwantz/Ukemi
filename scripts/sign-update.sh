#!/usr/bin/env bash
# Signs the update that scripts/release.sh built, and uploads it with the DMG to a draft release on GitHub.
# The private update key never gets here: scripts/sealed/appcast.sh signs in Sealwax. Run this with: scripts/release.sh --sign
set -euo pipefail
cd "$(dirname "$0")/.."
[[ -n ${SEALWAX_KEY:-} ]] || { echo "sign-update: run scripts/release.sh --sign" >&2; exit 1; }
OUT=build/release
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$OUT/Ukemi.app/Contents/Info.plist")
REPO=$(sed -n 's/^pub const PROJECT: str = "\(.*\)"/\1/p' src/updates.blood)
DMG=$OUT/Ukemi-$VERSION.dmg
LIST=$OUT/update/appcast.xml
# If only the upload failed, it's signed already. release.sh removes that when it builds again.
if [[ ! -f $LIST ]]; then
  SPARKLE=$(scripts/sparkle.sh)
  swiftc -O scripts/sealed/public-key.swift -o build/public-key
  rm -rf "$OUT/update" "$OUT/signed"
  mkdir "$OUT/signed"
  scripts/appcast.sh "$OUT/Ukemi.app" "$DMG" > "$OUT/appcast-draft.xml"
  xmllint --noout "$OUT/appcast-draft.xml"
  sealwax run --stdin "$SEALWAX_KEY" --tool "$SPARKLE/bin/sign_update" --tool "$PWD/build/public-key" --file "$DMG" --file "$OUT/appcast-draft.xml" \
    --file assets/update-key.pub --result "$OUT/signed/" -- scripts/sealed/appcast.sh "$DMG" "$OUT/appcast-draft.xml" assets/update-key.pub "$OUT/signed"
  xmllint --noout "$OUT/signed/appcast.xml"
  # Installed copies refuse a list or an update without a signature.
  grep -q 'sparkle:edSignature="[^@"]' "$OUT/signed/appcast.xml"
  grep -q '^edSignature: ' "$OUT/signed/appcast.xml"
  mv "$OUT/signed" "$OUT/update"
fi
gh release create "v$VERSION" "$DMG" "$LIST" --repo "$REPO" --draft --target "$(<"$OUT/ready")" --title "$VERSION" --notes "$(scripts/notes.sh --print "$VERSION")"
echo "Publishing it also creates the v$VERSION tag."
