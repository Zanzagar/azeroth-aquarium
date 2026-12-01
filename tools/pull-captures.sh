#!/bin/sh
# Copy the Forever client's SavedVariables for this addon into fixtures/captures/ with a dated,
# account-neutral name. Usage: tools/pull-captures.sh "<WoW>/_forever_/WTF/Account"
set -eu
SV_ROOT=${1:?usage: pull-captures.sh <WTF/Account dir>}
ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
DEST="$ROOT/fixtures/captures"
mkdir -p "$DEST"
stamp=$(date +%Y%m%d-%H%M%S)
n=0
for f in "$SV_ROOT"/*/SavedVariables/AzerothAquarium.lua; do
  [ -f "$f" ] || continue
  n=$((n + 1))
  out="$DEST/capture-$stamp-$n.lua"
  cp "$f" "$out"
  echo "captured: $out"
done
[ "$n" -gt 0 ] || { echo "no AzerothAquarium.lua under $SV_ROOT/*/SavedVariables (play, then /reload or log out)"; exit 1; }
