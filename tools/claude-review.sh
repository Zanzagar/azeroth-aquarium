#!/bin/sh
# Pinned Claude review, the mirror of tools/codex-review.sh for work Codex wrote: claude-review.sh <worktree> <outfile> "<focus>"
# OFF BY DEFAULT (owner, 2026-12-13: "I will want claude review off by default since I dont have much claude usage"):
# it runs only with CLAUDE_REVIEW=1 set for that one call, when the owner asks for it. Without it, it exits 4 and prints no
# verdict line, so no runner can count it as a pass. The default reviews of Codex's work use no Claude: docs/agents/codex.md.
# The model and effort are pinned on every call, so ambient settings cannot move them; CLAUDE_REVIEW_MODEL and
# CLAUDE_REVIEW_EFFORT change them on purpose, and the output's first line records what reviewed. Tools are read-only,
# anything that would prompt is denied, and no session is saved. It needs the network and writes Claude's own state under
# ~/.claude, so a sandboxed Codex runs it with escalated permissions (or under the full-access launcher).
set -eu
if [ "${CLAUDE_REVIEW:-0}" != 1 ]; then
  echo "claude-review.sh: off by default (the owner has little Claude usage). Use tools/codex-review.sh; set CLAUDE_REVIEW=1 only when he asks." >&2
  exit 4
fi
MODEL=${CLAUDE_REVIEW_MODEL:-claude-opus-5-5}
EFFORT=${CLAUDE_REVIEW_EFFORT:-max}
# The heavy-process slots are shared box-wide with tools/codex-review.sh and the peggul-reloaded project (see that script).
HEAVY_LOCK=${HEAVY_LOCK:-$HOME/.cache/azeroth-aquarium-scratch/heavy.lock}
mkdir -p "$(dirname "$HEAVY_LOCK")"
HERE=$(cd "$(dirname "$0")" && pwd -P)
WT=${1:?worktree}; OUT=${2:?outfile}; FOCUS=${3:-"the uncommitted changes"}
mkdir -p "$(dirname "$OUT")"
cd "$WT"
PROMPT="You are an adversarial code reviewer for a World of Warcraft: Forever addon written in Lua 5.1, with a Windows
desktop companion in Electron. Review ONLY the uncommitted changes in this git worktree: run 'git status --short',
'git diff', and read any untracked files listed by 'git ls-files --others --exclude-standard'. Project rules are in
AGENTS.md (pure Core/Sim/Data with no WoW API; stubs derived from the client dump; no invented IDs; versioned saved
data; IP rules). Focus: $FOCUS.
Find concrete defects: wrong logic, unhandled edge cases, Lua 5.1 incompatibilities, WoW API misuse, violated project
rules, tests that cannot fail. For each finding give file:line, severity (blocker/major/minor), a one-line failure
scenario, and the smallest fix. Do not modify any file. End with exactly one final line: 'Verdict: approve' (no blocker
or major findings) or 'Verdict: needs-attention'."
SLOTS=1
TL=$(tasklist.exe /FI "IMAGENAME eq Wow.exe" 2>/dev/null || true)
case "$TL" in *[Ww]ow.exe*) SLOTS=1 ;; *"No tasks"*) SLOTS=2 ;; *) SLOTS=1 ;; esac
exec 8>"$HEAVY_LOCK.2"
if [ "$SLOTS" -ge 2 ] && flock -n 8; then :; else exec 8>"$HEAVY_LOCK"; flock 8; fi
{
  echo "reviewer: claude --model $MODEL --effort $EFFORT (tools/claude-review.sh)"
  printf '%s\n' "$PROMPT" | "$HERE/capped.sh" claude -p --model "$MODEL" --effort "$EFFORT" \
    --permission-mode dontAsk --permission-prompts none --no-session-persistence --output-format text \
    --allowedTools "Read,Grep,Glob,Bash(git status *),Bash(git diff *),Bash(git log *),Bash(git show *),Bash(git ls-files *),Bash(git merge-base *)" \
    --disallowedTools "Edit,Write,NotebookEdit"
} < /dev/null > "$OUT" 2>&1 || true
tail -n 1 "$OUT"
