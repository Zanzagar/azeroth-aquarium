# Codex on Azeroth Aquarium

Status: first version, 2026-12-13. The full guide (skills, subagent runs, reviews, pages) is being written in the same session;
until it lands, the facts below hold and were measured on this box.

## Before the first session

- Codex CLI 0.177.4 or newer (`codex --version`). Older clients do not list GPT-6.3 Astra.
- Model: `gpt-6.3-astra` (the owner's choice: `docs/design/brief.md#decided-codex-takeover-2026-12-13`).
- `AGENTS.md` is the rule file. Codex loads it by itself; `CLAUDE.md` is Claude's one-line pointer to it.

## The sandbox on this box (measured 2026-12-13 with `codex sandbox -P :workspace` from the repo root)

| Check | Result under Codex's default workspace sandbox |
|---|---|
| write in the repo, write /tmp, `make test` | work |
| `tools/capped.sh` puts the command in `aquarium.slice` | **no: it silently runs uncapped** (no systemd user bus in the sandbox) |
| write in `~/projects/azeroth-aquarium-wt/*` (the build worktrees) | read-only |
| write in `~/.cache/azeroth-aquarium-scratch/` (scratch, `heavy.lock`) | read-only |
| write under `/mnt/c` (`make deploy`, captures) | read-only |
| run `tasklist.exe` or `powershell.exe` (Windows interop) | fails |
| network (`git push`, `gh`, `npm ci`) | blocked |

So, until the full guide gives a profile: start Codex from inside the memory slice, so every command it runs inherits the cap,
and give it the folders and the network the project needs:

```sh
cd ~/projects/azeroth-aquarium
systemd-run --user --scope --quiet --collect --slice=aquarium.slice \
  codex -m gpt-6.3-astra \
  --add-dir ~/projects/azeroth-aquarium-wt --add-dir ~/.cache/azeroth-aquarium-scratch
```

Network and the WoW folder still need the full guide's profile, or an approved escalation per command.

## Reviews (the owner, 2026-12-13: Claude review off by default)

- Every slice: a fresh, read-only Codex reviewer, `tools/codex-review.sh <worktree> <outfile> "<focus>"` (pinned
  `gpt-6.3-astra` at ultra). It sees the diff and `AGENTS.md`, never the implementer's reasoning. Findings are claims:
  reproduce each as a failing test first.
- Every merge gate, in addition: Codex's built-in reviewer on a frozen review worktree, `codex review --base main`. Its
  prompt and rubric differ from ours, so it fails differently.
- Always: the checks no model can argue with: suite and luacheck, a named one-line mutation for every new assertion, the
  replay of real captures, the commit gate, and write-nothing verifiers on one claim each. On 2026-12-11, verifiers found
  real defects in trees that Codex reviews had approved.
- Claude: only when the owner asks, `CLAUDE_REVIEW=1 tools/claude-review.sh <worktree> <outfile> "<focus>"`.
