#!/usr/bin/env bash
# Drafts the notes of the version in package.blood, at the top of CHANGELOG.md, from the commits since the last
# release. Read them before you commit: the update window shows them to people. `--print VERSION` prints the notes of one.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION=$(sed -n 's/^ *version: "\(.*\)"/\1/p' package.blood)
FILE=CHANGELOG.md
if [[ ${1:-} == --print ]]; then
  NOTES=$(awk -v v="$2" '/^## /{on = $2 == v; next} on' "$FILE")
  [[ $NOTES == *[![:space:]]* ]] || { echo "notes: $FILE has none for $2" >&2; exit 1; }
  # Without the empty line under the title.
  sed '/./,$!d' <<<"$NOTES"
  exit 0
fi
[[ -f $FILE ]] || printf '# Changelog\n' > "$FILE"
! grep -qE "^## \[?$VERSION\]?( |$)" "$FILE" || { echo "notes: $FILE already has $VERSION"; exit 0; }
jj git fetch --quiet
LAST=$(jj log --no-graph -r 'latest(tags(glob:"v*") & ::@)' -T 'commit_id')
if [[ -n $LAST ]]; then
  LOG=$(jj log --no-graph -r "$LAST..@ ~ empty() ~ merges()" -T '"- " ++ description ++ "\n"' | sed '/^Co-Authored-By:/d;/^$/d')
  [[ -n $LOG ]] || { echo "notes: no commits since the last release" >&2; exit 1; }
  NOTES=$(claude -p "Write the release notes of a Mac app from the commits on stdin, for the people who use it.
Answer with only Markdown bullets, at most 8, the most useful first. Say what they can do now or what got fixed, in plain words.
Leave out what they can't notice, such as refactoring, tests, build scripts and release tools. Don't make anything up." --model claude-sonnet-5-6 --effort medium --tools "" <<<"$LOG")
elif grep -q '^## ' "$FILE"; then
  echo "notes: $FILE has older versions, but there's no v* tag to start from" >&2; exit 1
else
  NOTES='- The first release.'
fi
[[ $NOTES == "- "* ]] || { echo "notes: that draft isn't a list, so $FILE is unchanged:" >&2; echo "$NOTES" >&2; exit 1; }
NEW=$(mktemp)
# Under the title, above the older versions.
{ printf '# Changelog\n\n## %s - %s\n\n%s\n' "$VERSION" "$(date +%F)" "$NOTES"; tail -n +2 "$FILE"; } > "$NEW"
cat "$NEW" > "$FILE"
rm "$NEW"
echo "Drafted $VERSION in $FILE. Read it, then commit."
