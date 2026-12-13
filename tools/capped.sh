#!/bin/sh
# capped.sh <command...>: run a command inside one memory-capped slice that every agent on this box shares.
# Why: on 2026-12-10 at 19:53 Windows ran out of memory (15.3 GB in all; the owner's WoW client held 11.5 GB, WSL 8.1 GB)
# and WSL died under two builds. Windows counts Linux's file cache as WSL's memory, so the cap covers the cache too. Above
# CAPPED_HIGH the kernel takes memory back; above CAPPED_MAX it kills a process in the slice ("Killed"), not the whole VM.
# Without a systemd user manager (CI, another machine) it only runs the command. Inside the slice already, it runs it
# directly.
set -eu
[ $# -gt 0 ] || { echo "usage: capped.sh <command...>" >&2; exit 2; }
SLICE=aquarium.slice
# Already inside the slice (a session started in it, as docs/agents/codex.md starts Codex): its cap covers this command,
# and a sandboxed session could not reach systemd to start another scope anyway.
if grep -q "/$SLICE/" /proc/self/cgroup 2>/dev/null; then exec "$@"; fi
if command -v systemd-run >/dev/null 2>&1 && systemctl --user set-property --runtime "$SLICE" \
  "MemoryHigh=${CAPPED_HIGH:-2G}" "MemoryMax=${CAPPED_MAX:-2560M}" >/dev/null 2>&1; then
  exec systemd-run --user --scope --quiet --collect --slice="$SLICE" -- "$@"
fi
# No cap could be applied. On a systemd box that means the user bus is out of reach (measured 2026-12-13: Codex's
# sandbox), and the command would run uncapped without anyone knowing, so say it. CAPPED_REQUIRE=1 makes it an error.
if [ -d /run/systemd/system ]; then
  if [ "${CAPPED_REQUIRE:-0}" = 1 ]; then
    echo "capped.sh: no memory cap here (no systemd user bus); start the session inside $SLICE (docs/agents/codex.md)" >&2
    exit 3
  fi
  echo "capped.sh: WARNING: running WITHOUT the memory cap (no systemd user bus); see docs/agents/codex.md" >&2
fi
exec "$@"
