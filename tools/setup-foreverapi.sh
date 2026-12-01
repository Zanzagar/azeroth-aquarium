#!/bin/sh
# Fetch the ForeverAPI reference (https://github.com/zmarotrix/ForeverAPI) at the pinned commit and
# generate the client API tables from it (tools/gen_api_tables.py). tools/forever_globals.lua is
# generated locally and not distributed (see THIRD-PARTY-NOTICES.md).
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
PIN=d7ba56e51d12ad74b18ef3b1cc80ac855ce75427
DIR="${AA_SCRATCH:-$HOME/.cache/azeroth-aquarium-scratch}/refs/ForeverAPI"
if [ ! -d "$DIR/.git" ]; then
  mkdir -p "$(dirname "$DIR")"
  git clone -q https://github.com/zmarotrix/ForeverAPI.git "$DIR"
fi
if [ "$(git -C "$DIR" rev-parse HEAD)" != "$PIN" ]; then
  git -C "$DIR" fetch -q origin "$PIN" 2>/dev/null || git -C "$DIR" fetch -q origin
  git -C "$DIR" -c advice.detachedHead=false checkout -q "$PIN"
fi
python3 -I "$ROOT/tools/gen_api_tables.py" --forever-api "$DIR"
