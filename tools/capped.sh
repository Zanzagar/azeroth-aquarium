#!/bin/sh
# capped.sh <command...>: run a command inside one memory-capped slice that every agent on this box shares.
# Why: on 2026-12-10 at 19:53 Windows ran out of memory (15.3 GB in all; the owner's WoW client held 11.5 GB, WSL 8.1 GB)
# and WSL died under two builds. Windows counts Linux's file cache as WSL's memory, so the cap covers the cache too. Above
# CAPPED_HIGH the kernel takes memory back; above CAPPED_MAX it kills a process in the slice ("Killed"), not the whole VM.
# Without a systemd user manager (CI, another machine) it only runs the command. Inside the slice already, it runs it
# directly.
set -eu
[ $# -gt 0 ] || { echo "usage: capped.sh <command...>" >&2; exit 2; }
# A crash writes no dump. WSL sends each one to Windows (%LOCALAPPDATA%\\Temp\\wsl-crashes), and ten crashes of a test browser
# took 8 GB of the owner's C drive on 2026-12-26. A limit of 1 byte is the kernel's sign for "none" when dumps go to a program.
if command -v prlimit >/dev/null 2>&1; then prlimit --core=1:1 --pid $$ 2>/dev/null || true; fi
SLICE=${CAPPED_SLICE:-aquarium.slice}
LIMITS="MemoryHigh=${CAPPED_HIGH:-2G} MemoryMax=${CAPPED_MAX:-2560M}"
# Already inside the slice, and the slice really has a limit (a WSL restart deletes the runtime limit): run directly.
UID_=$(id -u)
MAXF=/sys/fs/cgroup/user.slice/user-$UID_.slice/user@$UID_.service/$SLICE/memory.max
if grep -q "/$SLICE/" /proc/self/cgroup 2>/dev/null && m=$(cat "$MAXF" 2>/dev/null) && [ -n "$m" ] && [ "$m" != max ]; then
  exec "$@"
fi
if command -v systemd-run >/dev/null 2>&1; then
  # shellcheck disable=SC2086
  if systemctl --user set-property --runtime "$SLICE" $LIMITS >/dev/null 2>&1; then
    exec systemd-run --user --scope --quiet --collect --slice="$SLICE" -- "$@"
  fi
  # Inside Codex's sandbox the private systemd socket drops the connection, but the D-Bus session bus answers while the
  # sandbox allows network (measured 2026-12-13): reach it without XDG_RUNTIME_DIR, and give the command its value back.
  # shellcheck disable=SC2086
  if [ -n "${XDG_RUNTIME_DIR:-}" ] && env -u XDG_RUNTIME_DIR systemctl --user set-property --runtime "$SLICE" $LIMITS >/dev/null 2>&1; then
    exec env -u XDG_RUNTIME_DIR systemd-run --user --scope --quiet --collect --slice="$SLICE" -- env XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" "$@"
  fi
fi
# No cap could be applied. On a systemd box that means the user bus is out of reach (a Codex sandbox with network off),
# and the command would run uncapped without anyone knowing, so say it. CAPPED_REQUIRE=1 makes it an error.
if [ -d /run/systemd/system ]; then
  if [ "${CAPPED_REQUIRE:-0}" = 1 ]; then
    echo "capped.sh: no memory cap here (systemd unreachable); run this with network allowed or escalated (docs/agents/codex.md)" >&2
    exit 3
  fi
  echo "capped.sh: WARNING: running WITHOUT the memory cap (systemd unreachable); see docs/agents/codex.md" >&2
fi
exec "$@"
