#!/usr/bin/env bash
# Builds a copy of Ukemi that opens on any Apple silicon Mac: checked, signed, notarized and packed in a DMG.
# The version comes from package.blood.
#
# For each release: `mise run bump minor` raises the version and drafts its notes in CHANGELOG.md. Edit those, since the
# updater shows them, commit and push. Then `mise run release` and approve it in Sealwax: it's
# published right after. `mise run release:draft` leaves it as a draft on GitHub instead.
#
# Once per Mac: the team's Developer ID Application certificate in the keychain, a login for Apple's notary service
# (`xcrun notarytool store-credentials notary-profile`), `mise use -g packslip zstd`, and
# Sealwax 0.4.0 or later.
#
# The update key is "Ukemi update key" in the Sealwax vault of 1Password, and its public half is assets/update-key.pub and
# UPDATE_KEY in src/updates.blood. Installed copies only take what it signed, so without it nobody can update anymore.
set -euo pipefail
cd "$(dirname "$0")/.."

usage() {
  cat <<'TEXT'
usage: scripts/release.sh [--publish | --draft | --sign | --rehearse]
  (nothing)    builds build/release/Ukemi-VERSION.dmg, signed and notarized
  --publish    also signs the update for people who have the app, and releases both on GitHub
  --draft      the same, but leaves the release as a draft
  --sign       only the last part of the two above, for when the update key wasn't approved in time
  --rehearse   does everything but Apple's part and the upload; the DMG isn't for sharing

UKEMI_NOTARY_PROFILE   the saved notarization login (default: notary-profile)
UKEMI_KEY_REF          where the private update key is in the Sealwax vault of 1Password
TEXT
}
say() { printf '\n==> %s\n' "$*"; }
die() { printf 'release: %s\n' "$*" >&2; exit 1; }

DRAFT=false
PUBLISH=false
SIGN=false
REHEARSE=false
[[ $# -le 1 ]] || { usage >&2; exit 2; }
case "${1:-}" in
  "") ;;
  --publish) DRAFT=true PUBLISH=true ;;
  --draft) DRAFT=true ;;
  --sign) SIGN=true ;;
  --rehearse) REHEARSE=true ;;
  -h | --help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac

VERSION=$(sed -n 's/^ *version: "\(.*\)"/\1/p' package.blood)
[[ $VERSION =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "the version in package.blood should look like 1.2.3, not '$VERSION'"
TAG=v$VERSION
OUT=build/release
APP=$OUT/Ukemi.app
DMG=$OUT/Ukemi-$VERSION.dmg
PROFILE=${UKEMI_NOTARY_PROFILE:-notary-profile}
KEY_REF=${UKEMI_KEY_REF:-op://Sealwax/Ukemi update key/password}
# Installed copies only take updates by the team they know.
TEAM=$(sed -n 's/^pub const UPDATE_TEAM: str = "\(.*\)"/\1/p' src/updates.blood)
PROJECT=$(sed -n 's/^pub const PROJECT: str = "\(.*\)"/\1/p' src/updates.blood)
# The commit a finished and notarized app was built from. Without it, there's nothing to sign.
READY=$OUT/ready
# There when that release is to be published, and not left as a draft.
PUBLIC=$OUT/public

# Sealwax asks on your iPhone and this Mac, and gives the key to that one script.
sign_update() {
  command -v sealwax >/dev/null || die "sealwax isn't installed, and it has the update key"
  say "Signing the update. Approve it in Sealwax, on your iPhone or this Mac, within an hour"
  # It starts the script without your PATH, so this names the folders of the tools it runs.
  local tools="" tool at
  for tool in gh packslip zstd; do
    at=$(command -v "$tool") || die "$tool isn't installed. The top of this script has the setup"
    tools+="$(dirname "$at"):"
  done
  sealwax run --stdin "$KEY_REF" --env "PATH=$tools/usr/bin:/bin:/usr/sbin:/sbin" -- scripts/sign-update.sh ||
    die "the update isn't signed and uploaded. The app is ready, so to try only this part again: mise run release:sign"
  # Signing it twice would make a second draft.
  rm -f "$READY"
  if [[ -f $PUBLIC ]]; then
    say "Publishing"
    scripts/publish.sh || die "it's not published properly, see above. If it's still a draft, try only this part again: scripts/publish.sh"
    rm -f "$PUBLIC"
  else
    echo "It's a draft. To publish it: scripts/publish.sh"
  fi
}
if $SIGN; then
  [[ -f $READY && -f $DMG ]] || die "there's no finished $VERSION to sign. Make it with: mise run release"
  sign_update
  exit 0
fi

# Everything that can be wrong is checked before the slow part.
if ! $REHEARSE; then
  [[ $(jj log --no-graph -r @ -T 'if(empty, "empty")') == empty ]] || die "commit your changes first, so the release matches a commit"
  ID=$(security find-identity -v -p codesigning | awk -v team="($TEAM)" '/"Developer ID Application:/ && index($0, team) && !id {id = $2} END {print id}')
  [[ -n $ID ]] || die "no Developer ID Application certificate for team $TEAM in the keychain. Import its .p12, or try --rehearse"
  xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null ||
    die "can't sign in to Apple's notary service. To save a login: xcrun notarytool store-credentials $PROFILE"
fi
if $DRAFT; then
  COMMIT=$(jj log --no-graph -r @- -T 'commit_id')
  [[ $COMMIT =~ ^[0-9a-f]{40}$ ]] || die "the working copy should be on top of the one commit to release"
  [[ -f assets/update-key.pub ]] || die "there's no update key yet"
  REPO=$(gh repo view --json nameWithOwner --jq .nameWithOwner) || die "gh can't find this repository on GitHub"
  [[ $REPO == "$PROJECT" ]] || die "this is $REPO, but the app looks for updates in $PROJECT"
  # Installed copies read the releases without an account.
  [[ $(gh repo view --json visibility --jq .visibility) == PUBLIC ]] || die "$REPO is private, so nobody could download the app or its updates"
  for tool in packslip zstd sealwax; do command -v "$tool" >/dev/null || die "$tool isn't installed. The top of this script has the setup"; done
  grep -qE "^## \[?$VERSION\]?( |$)" CHANGELOG.md 2>/dev/null || die "CHANGELOG.md has no notes for $VERSION. Draft them with: mise run notes"
  gh api "repos/$REPO/commits/$COMMIT" --silent 2>/dev/null || die "push commit ${COMMIT:0:12} to $REPO first"
  # Lists drafts too, which looking a release up by its tag wouldn't find.
  TAGS=$(gh api --paginate "repos/$REPO/releases" --jq '.[].tag_name') || die "can't read the releases of $REPO"
  ! grep -qxF "$TAG" <<<"$TAGS" || die "$REPO already has a $TAG release. Raise the version in package.blood"
fi

say "Checking"
blood check
blood test
blood lint

say "Building $VERSION"
rm -f "$READY" "$PUBLIC"
scripts/package.sh --out "$OUT"
if $DRAFT; then scripts/updater.sh --build >/dev/null; fi

TMP=$(mktemp -d)
DONE=false
finish() {
  hdiutil detach -quiet "$TMP/mount" 2>/dev/null || true
  # A disk image that's still mounted there must not be deleted from.
  rmdir "$TMP/mount" 2>/dev/null || true
  [[ -e $TMP/mount ]] || rm -rf "$TMP"
  # One that failed on the way shouldn't be shared by mistake.
  $DONE || rm -f "$DMG"
}
trap finish EXIT

# notarytool can exit 0 for something refused, so the status decides.
notarize() {
  local result
  result=$(xcrun notarytool submit "$1" --keychain-profile "$PROFILE" --wait --output-format json) || die "notarizing failed: $result"
  if [[ $(plutil -extract status raw -o - - <<<"$result") != Accepted ]]; then
    xcrun notarytool log "$(plutil -extract id raw -o - - <<<"$result")" --keychain-profile "$PROFILE" >&2 || true
    die "Apple refused ${1##*/}. The reasons are above"
  fi
}

say "Signing"
rm -f "$DMG" "$DMG.sha256"
# Apple only notarizes apps with the hardened runtime.
if $REHEARSE; then
  DMG=$OUT/Ukemi-$VERSION-rehearsal.dmg
  codesign --force --options runtime --sign - "$APP"
else
  codesign --force --options runtime --timestamp --sign "$ID" "$APP"
fi
if ! $REHEARSE; then
  codesign --verify --strict -R "=anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists \
      and certificate leaf[field.1.2.840.113635.100.6.1.13] exists and certificate leaf[subject.OU] = $TEAM" "$APP" ||
    die "the app isn't signed with the team's Developer ID"
fi
SIGNED=$(codesign -dv "$APP" 2>&1)
[[ $SIGNED =~ flags=[^[:space:]]*runtime ]] || die "the app is signed without the hardened runtime"
ARCHS=$(lipo -archs "$APP/Contents/MacOS/Ukemi")
[[ $ARCHS == arm64 ]] || die "the app should be built for Apple silicon, not $ARCHS"

if ! $REHEARSE; then
  say "Notarizing the app (Apple usually takes a few minutes)"
  ditto -c -k --keepParent "$APP" "$TMP/Ukemi.zip"
  notarize "$TMP/Ukemi.zip"
  # With Apple's answer inside, the app opens offline too, wherever it's copied.
  xcrun stapler staple "$APP"
  spctl --assess --type execute --verbose=2 "$APP"
fi

say "Making the DMG"
mkdir "$TMP/files" "$TMP/mount"
ditto "$APP" "$TMP/files/Ukemi.app"
ln -s /Applications "$TMP/files/Applications"
# On macOS 27, every other HFS+ image comes out corrupt, and hdiutil calls it a success.
hdiutil create -quiet -ov -volname Ukemi -fs APFS -format UDZO -srcfolder "$TMP/files" "$DMG"
hdiutil verify -quiet "$DMG" || die "macOS made a corrupt DMG. Try again"
if ! $REHEARSE; then codesign --timestamp --sign "$ID" "$DMG"; fi

# What people will copy out of it has to be intact.
hdiutil attach -quiet -readonly -nobrowse -mountpoint "$TMP/mount" "$DMG"
codesign --verify --strict "$TMP/mount/Ukemi.app" || die "the app inside the DMG has a broken signature"
hdiutil detach -quiet "$TMP/mount"

if $REHEARSE; then
  DONE=true
  say "Rehearsal done: $DMG. Don't share it: other Macs will block it."
  exit 0
fi

say "Notarizing the DMG"
notarize "$DMG"
xcrun stapler staple "$DMG"
xcrun stapler validate "$DMG"
spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
(cd "$OUT" && shasum -a 256 "${DMG##*/}" > "${DMG##*/}.sha256")
DONE=true
say "Ready to share: $DMG"

if $DRAFT; then
  echo "$COMMIT" > "$READY"
  if $PUBLISH; then touch "$PUBLIC"; fi
  sign_update
fi
