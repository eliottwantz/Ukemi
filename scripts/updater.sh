#!/usr/bin/env bash
# Gets blood-updater's source, from the very commit in package.lock, so that a release is made by the same version as the
# one in the app. Prints the folder it's in. `--build` also builds its release command, build/release in there.
set -euo pipefail
cd "$(dirname "$0")/.."
entry() { sed -n '/^      name: "updater"$/,/^    }$/s/^      '"$1"': "\(.*\)"$/\1/p' package.lock; }
URL=$(entry url) TAG=$(entry ref) COMMIT=$(entry commit)
[[ $COMMIT =~ ^[0-9a-f]{40}$ && $TAG == refs/tags/* ]] || { echo "updater: package.lock doesn't have the updater at a tag" >&2; exit 1; }
DIR=$PWD/build/updater-$COMMIT
if [[ ! -d $DIR ]]; then
  mkdir -p build
  TMP=$(mktemp -d build/updater.XXXXXX)
  trap 'rm -rf "$TMP"' EXIT
  git -c advice.detachedHead=false clone --quiet --depth 1 --branch "${TAG#refs/tags/}" "$URL" "$TMP/files"
  [[ $(git -C "$TMP/files" rev-parse HEAD) == "$COMMIT" ]] || { echo "updater: $TAG isn't the commit in package.lock any more" >&2; exit 1; }
  mv "$TMP/files" "$DIR"
fi
if [[ ${1:-} == --build && ! -x $DIR/build/release ]]; then (cd "$DIR" && blood build release.main -o build/release) >&2; fi
echo "$DIR"
