#!/bin/sh
# Build the release package locally with the same pinned BigWigs packager the release workflow uses
# (.github/workflows/release.yml). Never uploads (-d). Output: .release/AzerothAquarium[-<version>.zip]
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
PIN=01e8631a69c69d7654c788d152630d5fed9e3812 # BigWigsMods/packager v2.7.0
C="$ROOT/tools/.cache/packager"
mkdir -p "$C"
[ -f "$C/release-$PIN.sh" ] || curl -fsS -m 60 -o "$C/release-$PIN.sh" \
  "https://raw.githubusercontent.com/BigWigsMods/packager/$PIN/release.sh"
cd "$ROOT"
FLAGS="-d"
if ! command -v zip >/dev/null 2>&1; then
  FLAGS="$FLAGS -z"
  echo "zip is not installed: building the package folder only (.release/AzerothAquarium)"
fi
bash "$C/release-$PIN.sh" $FLAGS
