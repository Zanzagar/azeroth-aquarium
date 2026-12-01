#!/bin/sh
# Fetch luacheck (MIT) + argparse (MIT) at pinned tags into tools/.cache (gitignored); run with our Lua 5.1.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
C="$ROOT/tools/.cache"
mkdir -p "$C"
[ -d "$C/luacheck" ] || git -c advice.detachedHead=false clone -q --depth 1 --branch v1.2.0 https://github.com/lunarmodules/luacheck.git "$C/luacheck"
[ -d "$C/argparse" ] || git -c advice.detachedHead=false clone -q --depth 1 --branch 0.7.1 https://github.com/luarocks/argparse.git "$C/argparse"
echo "luacheck $(git -C "$C/luacheck" rev-parse --short HEAD), argparse $(git -C "$C/argparse" rev-parse --short HEAD)"
