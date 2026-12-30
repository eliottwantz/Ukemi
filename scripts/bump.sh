#!/usr/bin/env bash
# Raises the version in package.blood, and the one the app knows itself by. It doesn't commit.
set -euo pipefail
cd "$(dirname "$0")/.."
OLD=$(sed -n 's/^ *version: "\([0-9]*\.[0-9]*\.[0-9]*\)"/\1/p' package.blood)
[[ -n $OLD ]] || { echo "bump: no version like 1.2.3 in package.blood" >&2; exit 1; }
IFS=. read -r major minor patch <<<"$OLD"
case "${1:-}" in
  major) NEW=$((major + 1)).0.0 ;;
  minor) NEW=$major.$((minor + 1)).0 ;;
  patch) NEW=$major.$minor.$((patch + 1)) ;;
  *) echo "usage: scripts/bump.sh major|minor|patch" >&2; exit 2 ;;
esac
sed -i '' "s/^\( *version: \)\"$OLD\"/\1\"$NEW\"/" package.blood
sed -i '' "s/^\(pub const VERSION: str = \)\"$OLD\"/\1\"$NEW\"/" src/updates.blood
echo "$OLD -> $NEW"
