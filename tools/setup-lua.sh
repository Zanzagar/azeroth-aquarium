#!/bin/sh
# Build the headless Lua 5.1.5 interpreter the tests run on (WoW runs a modified Lua 5.1).
# Output: tools/lua51/bin/lua (gitignored). Idempotent. Needs: curl, sha256sum, cc, make.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
OUT="$ROOT/tools/lua51"
[ -x "$OUT/bin/lua" ] && { "$OUT/bin/lua" -v; exit 0; }
SHA=2640fc56a795f29d28ef15e13c34a47e223960b0240e8cb0a82d9b0738695333   # lua.org published sha256
WORK="${AA_SCRATCH:-$HOME/.cache/azeroth-aquarium-scratch}/downloads/lua51"
mkdir -p "$WORK"
cd "$WORK"
[ -f lua-5.1.5.tar.gz ] || curl -fsS -m 120 -o lua-5.1.5.tar.gz https://www.lua.org/ftp/lua-5.1.5.tar.gz
echo "$SHA  lua-5.1.5.tar.gz" | sha256sum -c -
rm -rf src-build && mkdir src-build && tar -xzf lua-5.1.5.tar.gz -C src-build
cd src-build/lua-5.1.5
make posix >/dev/null   # 'posix' target: no readline dependency
mkdir -p "$OUT/bin"
cp src/lua src/luac "$OUT/bin/"
"$OUT/bin/lua" -v
