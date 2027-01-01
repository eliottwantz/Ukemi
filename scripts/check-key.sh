#!/usr/bin/env bash
# Checks that the private update key matches assets/update-key.pub, by signing a file that's thrown away. It publishes
# nothing. Run it with:
#   sealwax run --stdin 'Ukemi update key' --tool packslip --file assets/update-key.pub -- scripts/check-key.sh
set -euo pipefail
cd "$(dirname "$0")/.."
[[ ! -t 0 ]] || { echo "check-key: run this through sealwax" >&2; exit 1; }
PUB=${1:-assets/update-key.pub}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
echo test >"$TMP/test.tar.gz"
packslip create --project github.com/eliottwantz/Ukemi --version 0.0.0 --key /dev/stdin --no-log \
  --url-base https://example.com --out "$TMP/out" "$TMP/test.tar.gz" >/dev/null
packslip verify "$TMP/out/packslip.sigstore.json" --pubkey "$PUB" --allow-unlogged --artifact "$TMP/test.tar.gz" >/dev/null
echo "The private update key matches $PUB."
