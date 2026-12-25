#!/bin/sh
# Pinned Codex review: codex-review.sh <worktree> <outfile> "<focus>". Any agent may run it (Claude's implement-slices passes it
# as args.codex; for Codex it is the default review of every slice, docs/agents/codex.md). It runs a nested `codex exec`, which
# must write ~/.codex: inside a Codex sandbox that fails, so a sandboxed session runs this with an approved escalation.
# The model and effort are pinned on every call (never lowered), so the review cannot drift with
# ~/.codex/config.toml: codex exec --sandbox read-only -m gpt-6.3-astra -c model_reasoning_effort="ultra".
set -eu
unset CDPATH
# Heavy steps share a lock (AGENTS.md: at most 2 heavy processes, and the owner's WoW client counts as one). Electron
# packaging takes slot 1 ($HEAVY_LOCK) only. A Codex review may also use slot 2 ($HEAVY_LOCK.2), but only when Windows
# reports no Wow.exe running; if that check fails for any reason, it waits for slot 1. So: WoW running, one heavy step
# at a time; WoW closed, two.
# These lock files are box-wide: the peggul-reloaded project's Codex reviews take the same two slots (its commit
# 7a8ab64). Ask the owner before moving or renaming them.
HEAVY_LOCK=${HEAVY_LOCK:-$HOME/.cache/azeroth-aquarium-scratch/heavy.lock}
case "$HEAVY_LOCK" in /*) ;; *) HEAVY_LOCK="$PWD/$HEAVY_LOCK" ;; esac
mkdir -p "$(dirname "$HEAVY_LOCK")" 2>/dev/null || true
[ -w "$(dirname "$HEAVY_LOCK")" ] || { echo "codex-review.sh: $(dirname "$HEAVY_LOCK") is read-only here (a sandbox?): run this with escalated permissions (docs/agents/codex.md)" >&2; exit 5; }
HERE=$(cd "$(dirname "$0")" && pwd -P)
WT=${1:?worktree}; OUT=${2:?outfile}; FOCUS=${3:-"the uncommitted changes"}
case "$OUT" in /*) ;; *) OUT="$PWD/$OUT" ;; esac
# The parent CLI needs writable local state before it can start a
# read-only reviewer. A saved approval may still leave that mount locked.
cd "$WT"
STATE=${CODEX_HOME:-"$HOME/.codex"}
# The CLI creates its default directory on first use. An explicit
# CODEX_HOME must already be usable from this working directory.
if [ -z "${CODEX_HOME:-}" ] && [ ! -e "$STATE" ] && [ ! -L "$STATE" ]; then
  STATE=$HOME
fi
if [ ! -d "$STATE" ] || [ ! -x "$STATE" ] || [ ! -w "$STATE" ]; then
  echo "codex-review.sh: Codex state directory is missing, inaccessible or read-only. Check the review environment." >&2
  exit 5
fi
umask 077
mkdir -p "$(dirname "$OUT")"
PROMPT="You are an adversarial code reviewer for a World of Warcraft: Forever addon written in Lua 5.1.
Review ONLY the uncommitted changes in this git worktree: run 'git status --short', 'git diff', and read
any untracked files listed by 'git ls-files --others --exclude-standard'. Project rules are in AGENTS.md
(pure Core/Sim/Data with no WoW API; stubs derived from the client dump; no invented IDs; versioned saved
data; IP rules). Focus: $FOCUS.
Find concrete defects: wrong logic, unhandled edge cases, Lua 5.1 incompatibilities, WoW API misuse,
violated project rules, tests that cannot fail. For each finding give file:line, severity
(blocker/major/minor), a one-line failure scenario, and the smallest fix. Do not modify any file.
End with exactly one final line: 'Verdict: approve' (no blocker or major findings) or
'Verdict: needs-attention'."
SLOTS=1
TL=$(tasklist.exe /FI "IMAGENAME eq Wow.exe" 2>/dev/null || true)
case "$TL" in *[Ww]ow.exe*) SLOTS=1 ;; *"No tasks"*) SLOTS=2 ;; *) SLOTS=1 ;; esac
exec 8>"$HEAVY_LOCK.2"
if [ "$SLOTS" -ge 2 ] && flock -n 8; then :; else exec 8>"$HEAVY_LOCK"; flock 8; fi
# Only the final response on stdout belongs in the file consumed by
# review callers. Keep progress and startup errors in a private log.
DIAGNOSTICS=$(mktemp "$OUT.stderr.XXXXXXXX")
REPLY_FILE=$(mktemp "$OUT.response.XXXXXXXX")
status=0
# Under the shared memory cap (tools/capped.sh); the wait for the lock above is outside it.
"$HERE/capped.sh" codex exec --sandbox read-only -m gpt-6.3-astra -c model_reasoning_effort="ultra" "$PROMPT" < /dev/null > "$REPLY_FILE" 2> "$DIAGNOSTICS" || status=$?
# Keep the cap warning visible without forwarding private reviewer output.
if grep -q '^capped.sh: WARNING: running WITHOUT the memory cap' "$DIAGNOSTICS"; then
  echo "codex-review.sh: WARNING: running WITHOUT the memory cap" >&2
fi
# Parse this process's private reply before publishing it. A second
# reviewer may replace a shared output path with a different verdict.
verdict=
if [ "$status" -eq 0 ]; then
  # Publish a separate copy. An inherited stdout descriptor must not
  # change it, and an in-place edit must not change both sides of cmp.
  stream=$REPLY_FILE
  REPLY_FILE=$(mktemp "$OUT.snapshot.XXXXXXXX")
  cp -- "$stream" "$REPLY_FILE"
  exec 7< "$stream"
  unlink -- "$stream"
  # Both files could receive the same late write. Keep a fingerprint
  # of this private snapshot before making the answer visible.
  expected=$(sha256sum < "$REPLY_FILE")
  cr=$(printf '\r')
  # Accept LF, CRLF or no final newline. A lone CR belongs to the text.
  ending=
  if [ "$(tail -c 1 "$REPLY_FILE" | wc -l)" -eq 1 ]; then ending="$cr?"; fi
  verdict=$(tail -n 1 "$REPLY_FILE" | LC_ALL=C grep -axE "Verdict: (approve|needs-attention)$ending") || verdict=
fi
# Preserve even a partial response for diagnosis, with private permissions.
if ! mv -fT -- "$REPLY_FILE" "$OUT"; then
  echo "codex-review.sh: could not publish the response. See $REPLY_FILE and $DIAGNOSTICS" >&2
  if [ "$status" -ne 0 ]; then exit "$status"; fi
  exit 6
fi
if [ "$status" -ne 0 ]; then
  if grep -q '^Error: Not logged in\.' "$DIAGNOSTICS" "$OUT"; then
    echo "codex-review.sh: Codex has no login in this process. Retry from your signed-in terminal." >&2
  fi
  echo "codex-review.sh: reviewer exited $status. See $DIAGNOSTICS" >&2
  exit "$status"
fi
if [ -z "$verdict" ]; then
  echo "codex-review.sh: missing final verdict. See $OUT and $DIAGNOSTICS" >&2
  exit 6
fi
# Each caller must reserve a unique path through its own read of the answer.
if ! cmp -s - "$OUT" <&7 || ! published=$(sha256sum < "$OUT") || [ "$published" != "$expected" ]; then
  echo "codex-review.sh: the published answer changed. Use a new output path." >&2
  exit 6
fi
printf '%s\n' "${verdict%"$cr"}"
