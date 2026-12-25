# Switching between Claude Code and Codex

Say **“Switch to Claude Code”** or **“Switch to Codex”** to the current developer.
Then open the named agent in `~/projects/azeroth-aquarium` and say **“Resume the handoff.”**
The owner can also give the switch directly to the incoming agent after a cutoff.
A review request leaves the developer unchanged.

[STATE.md](../../STATE.md) names the developer and links the current brief. Use that link even
if another file has a newer timestamp. Both agents load [AGENTS.md](../../AGENTS.md) here.
Keep one coordinating session in charge of edits, workers and git. A switch transfers the work
through files. It neither starts another process nor transfers chat history.

## Hand off or close a development session

1. On a switch, stop starting work. Let active writers reach a safe stop and account for background
   jobs, including Workflow agents. If a writer is still running, mark its tree busy and say how to
   check it. Keep pending changes in place. Never commit unfinished code just to switch.
2. Check each active tree by path with `git status --short --branch -uall` and `git rev-parse HEAD`.
   In a fresh private directory under `~/.cache/azeroth-aquarium-scratch/`, save the base, status,
   `git diff --cached --full-index --binary` and `git diff --full-index --binary` separately per tree.
   Record untracked source paths, modes and checksums too. Preserve any review evidence with the
   exact inputs it covered. Keep logs, private captures, identities and raw diffs outside Git.
3. Write one public-safe `docs/handoffs/YYYY-MM-DD-<slug>.md` per development session.
   Use a unique slug even on the same day. Include the outgoing agent and session ID, decisions,
   branch and worktree, remaining drafts and their ownership, scratch references, checks with
   evidence tiers, review status, holds and **one exact next step**. Link earlier details.
4. In main, update the **Development** line and **Resume here** link together. On a normal close
   keep the developer unchanged. Commit the brief and state together, isolating unrelated edits.
   Follow the scan and push rules in AGENTS.md. Report any local-only changes. Leave the incoming
   agent a one-line resume prompt and stop. Freeze the brief once the session ends.

## Resume or recover after a cutoff

1. Start in the main checkout. Check the linked brief, current state, map and relevant decisions.
   If the outgoing agent was cut off, the owner's switch call takes precedence. Check live jobs,
   git status, staged and unstaged diffs, untracked files and scratch before changing anything.
   Reconcile differences and record the new assignment, including any still-busy trees.
   For Claude Workflow, the chain-stop log counts only skipped slices. Check the final result
   for pending verifiers. If a track crashed, even that list can omit jobs. Compare the original
   briefs with saved results and treat every unconfirmed check as pending.
2. Preserve unrelated drafts. Resume only when the previous writers have stopped in that tree.
   Verify the base and compare live work with the saved inputs. If they differ or evidence is
   missing, establish a new baseline and repeat affected checks and reviews. Never blindly apply
   a saved patch. Correct stale instructions in the source document.
3. Continue at the recorded next step. Claude Code leads its own builds, research and verification.
   For several decided slices use main's `.claude/workflows/implement-slices.js` with fresh scratch,
   main's absolute `tools/codex-review.sh` path and capped checks. Use `resume` only for the first
   slice's own interrupted work. Codex follows [its build instructions](../agents/codex.md#build-runs-several-agents).
   Either agent can run a single slice directly.

## Review stays separate

Follow [Reviews](../agents/codex.md#reviews) in either direction. While Claude leads, reserve
Codex calls for reviews. Check the actual exit status, saved answer, unchanged input and verifier
findings before committing. Workflow status alone cannot establish approval. If usage runs out,
record review as pending and pause dependent work. Preserve both pinned merge checks.
