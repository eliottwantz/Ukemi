#!/usr/bin/env bash
# Publishes the draft release of the version in package.blood, once the files on GitHub have proved to be the signed ones.
# From then on, installed copies offer it. scripts/release.sh --publish runs this last, and it works on any draft it left.
set -euo pipefail
cd "$(dirname "$0")/.."
die() { printf 'publish: %s\n' "$*" >&2; exit 1; }
VERSION=$(sed -n 's/^ *version: "\(.*\)"/\1/p' package.blood)
REPO=$(sed -n 's/^pub const PROJECT: str = "\(.*\)"/\1/p' src/updates.blood)
TAG=v$VERSION
MANIFEST=packslip.sigstore.json
[[ $(gh release view "$TAG" --repo "$REPO" --json isDraft --jq .isDraft) == true ]] || die "$REPO has no draft of $TAG"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
gh release download "$TAG" --repo "$REPO" --dir "$TMP"
for file in "Ukemi-$VERSION.dmg" "Ukemi-$VERSION.tar.zst" "$MANIFEST"; do [[ -f $TMP/$file ]] || die "the draft has no $file"; done
FILES=()
for file in "$TMP"/*; do [[ ${file##*/} == "$MANIFEST" ]] || FILES+=(--artifact "$file"); done
SAID=$(packslip verify "$TMP/$MANIFEST" --pubkey assets/update-key.pub "${FILES[@]}") || die "the files of the draft aren't the ones that were signed"
[[ $SAID == *"github.com/$REPO $VERSION "* ]] || die "the draft was signed as something else: $SAID"

gh release edit "$TAG" --repo "$REPO" --draft=false --latest >/dev/null
# This is where installed copies look. GitHub can take a moment.
for _ in {1..15}; do
  if curl -fsSL "https://github.com/$REPO/releases/latest/download/$MANIFEST" 2>/dev/null | cmp -s - "$TMP/$MANIFEST"; then
    echo "Published: https://github.com/$REPO/releases/tag/$TAG"
    exit 0
  fi
  sleep 2
done
die "$TAG is published, but installed copies don't get it yet. Look at https://github.com/$REPO/releases"
