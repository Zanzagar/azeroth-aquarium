#!/bin/sh
# Pinned Codex review for claude-harness implement-slices: codex-review.sh <worktree> <outfile> "<focus>"
# The model and effort are pinned on every call (never lowered), so the review cannot drift with
# ~/.codex/config.toml: codex exec --sandbox read-only -m gpt-6-astra -c model_reasoning_effort="ultra".
set -eu
# One heavy process at a time on this box (AGENTS.md: at most 2 heavy, the WoW client counts): every Codex review and
# every Electron packaging run takes the same lock, so parallel tracks queue for it instead of running at once.
HEAVY_LOCK=${HEAVY_LOCK:-$HOME/.cache/azeroth-aquarium-scratch/heavy.lock}
mkdir -p "$(dirname "$HEAVY_LOCK")"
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
flock "$HEAVY_LOCK" codex exec --sandbox read-only -m gpt-6-astra -c model_reasoning_effort="ultra" "$PROMPT" < /dev/null > "$OUT" 2>&1 || true
tail -n 1 "$OUT"
