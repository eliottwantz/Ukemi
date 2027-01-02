#!/usr/bin/env bash
# Prints the list of updates for installed copies, with only this version in it: scripts/appcast.sh APP DMG. What's new comes
# from CHANGELOG.md. scripts/sealed/appcast.sh puts the signature in and signs the list, so nobody else can change it.
set -euo pipefail
APP=$(cd "$1" && pwd) DMG=$2
cd "$(dirname "$0")/.."
info() { /usr/libexec/PlistBuddy -c "Print :$1" "$APP/Contents/Info.plist"; }
# All of it up here, because what fails inside the text below wouldn't stop this.
VERSION=$(info CFBundleShortVersionString)
BUILD=$(info CFBundleVersion)
MIN=$(info LSMinimumSystemVersion)
SIZE=$(stat -f %z "$DMG")
REPO=$(sed -n 's/^pub const PROJECT: str = "\(.*\)"/\1/p' src/updates.blood)
NOTES=$(scripts/notes.sh --print "$VERSION")
[[ $NOTES != *']]>'* && $NOTES != *@SIGNATURE@* ]] || { echo "appcast: the notes can't have ]]> or @SIGNATURE@ in them" >&2; exit 1; }
cat <<XML
<?xml version="1.0" standalone="yes"?>
<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" version="2.0">
  <channel>
    <title>Ukemi</title>
    <item>
      <title>$VERSION</title>
      <pubDate>$(LC_ALL=C date '+%a, %d %b %Y %H:%M:%S %z')</pubDate>
      <sparkle:version>$BUILD</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>$MIN</sparkle:minimumSystemVersion>
      <description sparkle:format="markdown"><![CDATA[$NOTES
]]></description>
      <enclosure url="https://github.com/$REPO/releases/download/v$VERSION/${DMG##*/}" length="$SIZE" type="application/octet-stream" sparkle:edSignature="@SIGNATURE@"/>
    </item>
  </channel>
</rss>
XML
