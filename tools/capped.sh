#!/bin/sh
# capped.sh <command...>: run a command inside one memory-capped slice that every agent on this box shares.
# Why: on 2026-12-10 at 19:53 Windows ran out of memory (15.3 GB in all; the owner's WoW client held 11.5 GB, WSL 8.1 GB)
# and WSL died under two builds. Windows counts Linux's file cache as WSL's memory, so the cap covers the cache too. Above
# CAPPED_HIGH the kernel takes memory back; above CAPPED_MAX it kills a process in the slice ("Killed"), not the whole VM.
# Without a systemd user manager (CI, another machine) it only runs the command.
set -eu
[ $# -gt 0 ] || { echo "usage: capped.sh <command...>" >&2; exit 2; }
SLICE=aquarium.slice
if command -v systemd-run >/dev/null 2>&1 && systemctl --user set-property --runtime "$SLICE" \
  "MemoryHigh=${CAPPED_HIGH:-2G}" "MemoryMax=${CAPPED_MAX:-2560M}" >/dev/null 2>&1; then
  exec systemd-run --user --scope --quiet --collect --slice="$SLICE" -- "$@"
fi
exec "$@"
