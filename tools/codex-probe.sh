#!/bin/sh
# codex-probe.sh: what commands in this agent session can do on this box, one OK or FAIL line each. Agent-neutral; writes
# nothing (only `test -w` and read-only commands). Measured 2026-12-13 on Codex 0.177.4 (docs/agents/codex.md):
#   - Codex in this repo with the project profile (.codex/config.toml): everything passes except Windows interop.
#   - The owner's full-access `astra` launcher, or Claude: everything passes.
#   - Codex's plain :workspace sandbox: the cap, .git, worktrees, scratch, AddOns, interop and network lines fail.
R=$(cd "$(dirname "$0")/.." && pwd -P); S=$HOME/.cache/azeroth-aquarium-scratch
W="/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns"
t() { n=$1; shift; if out=$("$@" 2>&1); then echo "OK   $n"; else echo "FAIL $n | $(printf '%s\n' "$out" | head -n 1 | cut -c1-100)"; fi; }
t "memory cap (tools/capped.sh lands in aquarium.slice)" sh -c "CAPPED_REQUIRE=1 '$R/tools/capped.sh' cat /proc/self/cgroup | grep -q /aquarium.slice/"
t "write the repo" test -w "$R"
t "write .git (commit)" test -w "$R/.git"
t "write the worktrees" test -w "$HOME/projects/azeroth-aquarium-wt"
t "write scratch (heavy.lock)" test -w "$S"
t "write the AddOns folder (make deploy)" test -w "$W"
t "Windows interop (tasklist.exe; fails in any Codex sandbox)" sh -c "tasklist.exe /FI 'IMAGENAME eq Wow.exe' >/dev/null"
t "network (git ls-remote origin)" sh -c "cd '$R' && timeout 20 git ls-remote origin HEAD >/dev/null"
t "Lua suite (make test)" sh -c "cd '$R' && make -s test 2>&1 | tail -n 1 | grep -q ' 0 failed'"
