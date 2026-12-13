#!/bin/sh
# Pinned Codex review for claude-harness implement-slices: codex-review.sh <worktree> <outfile> "<focus>"
# The model and effort are pinned on every call (never lowered), so the review cannot drift with
# ~/.codex/config.toml: codex exec --sandbox read-only -m gpt-6.3-astra -c model_reasoning_effort="ultra".
set -eu
# Heavy steps share a lock (AGENTS.md: at most 2 heavy processes, and the owner's WoW client counts as one). Electron
# packaging takes slot 1 ($HEAVY_LOCK) only. A Codex review may also use slot 2 ($HEAVY_LOCK.2), but only when Windows
# reports no Wow.exe running; if that check fails for any reason, it waits for slot 1. So: WoW running, one heavy step
# at a time; WoW closed, two.
# These lock files are box-wide: the peggul-reloaded project's Codex reviews take the same two slots (its commit
# 7a8ab64). Before moving or renaming them, tell that session (ListAgents: "Peg'gul Forever addon fork").
HEAVY_LOCK=${HEAVY_LOCK:-$HOME/.cache/azeroth-aquarium-scratch/heavy.lock}
mkdir -p "$(dirname "$HEAVY_LOCK")"
HERE=$(cd "$(dirname "$0")" && pwd -P)
WT=${1:?worktree}; OUT=${2:?outfile}; FOCUS=${3:-"the uncommitted changes"}
mkdir -p "$(dirname "$OUT")"
cd "$WT"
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
# Under the shared memory cap (tools/capped.sh); the wait for the lock above is outside it.
"$HERE/capped.sh" codex exec --sandbox read-only -m gpt-6.3-astra -c model_reasoning_effort="ultra" "$PROMPT" < /dev/null > "$OUT" 2>&1 || true
tail -n 1 "$OUT"
