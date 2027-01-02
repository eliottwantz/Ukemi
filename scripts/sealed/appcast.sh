#!/bin/bash
# Signs a DMG, puts that in the list of updates, and signs the list. Runs in Sealwax's sealed room, with the key on standard
# input: it gets nothing but these files, Sparkle's sign_update and public-key, and only the finished list comes out.
# Usage: appcast.sh DMG LIST-WITHOUT-SIGNATURES PUBLIC-KEY-FILE FOLDER-FOR-THE-SIGNED-LIST
set -euo pipefail
dmg=$1 draft=$2 public=$3 out=$4
key=$(cat)
[[ -n $key ]] || { echo "No key on standard input. Run scripts/release.sh --sign" >&2; exit 1; }
# Installed copies would refuse what another key signed, for good.
[[ $(printf %s "$key" | public-key) == "$(<"$public")" ]] || { echo "That key isn't the one that the app knows." >&2; exit 1; }
signature=$(printf %s "$key" | sign_update --ed-key-file - -p "$dmg")
[[ $signature =~ ^[A-Za-z0-9+/]{86}==$ ]] || { echo "The DMG wasn't signed." >&2; exit 1; }
text=$(<"$draft")
printf '%s\n' "${text/@SIGNATURE@/$signature}" > "$out/appcast.xml"
printf %s "$key" | sign_update --ed-key-file - "$out/appcast.xml"
printf %s "$key" | sign_update --ed-key-file - --verify "$out/appcast.xml"
