# Codex takes over: every engine is built, and the wiring of Keeper's Path waits for the owner

Outgoing: Claude Code (Opus 5.6), session `2638ad77-19d1-4978-96b9-31bfd26a13df`. The owner called the switch on December 29, 2026.
**Development is Codex's from here.** Nothing of ours is running, no active tree holds uncommitted work, and each active branch is on GitHub.
Where each branch stands: [the brief of December 28](2026-12-28-keepers-path.md#where-things-stand). It still holds but for the points below.

## The one next step

**Ask the owner these three questions, in one message, and wait for the answers.** None has been answered yet.

1. **May Keeper's Path be wired before the in-game second screen?** Recommended: yes. Their [order of December 26](../design/owner-forks.md#decided-build-on-2026-12-26)
   says the other way round. The second screen is planned since: nothing of it should be built before half an hour with them in the
   client, because WoW may need more memory than this PC has.
2. **The first evening of Living Barrel.** Recommended: *1 D*, early Fishing points pay Keeper XP and the first 20 fish 10 XP more each (level 5 after
   about 27 minutes instead of 101); and *2 E*, small first grades take no Reserve place and ten more places cost 1,400 Glimmer (the Reef Tank
   comes about three hours later). All twelve options, measured, are on the local page `first-evening`.
3. **"Go" for the reef on their two screens?** The [yes of December 28](../design/owner-forks.md#decided-reef-run-2026-12-28) was for one run, and that one
   stopped at its first step, because a Remote Desktop window covered the screen. Ask again. They have to close WoW and Remote Desktop
   and leave the PC on, unlocked and alone for ten minutes.

## Then

- **Yes to 1:** record it in `docs/design/owner-forks.md`. Work in the worktree `r1-b`, branch `rung/r2-keepers-path` (`a329d73`, 4,313 tests), one slice at a
  time, from `1-base-base-02-contract`. There are 34 briefs, one file each, in the order of `00-order.md`. What was built early is left out of them.
- **Yes to 2:** a slice of its own on `rung/r1-living-barrel`, before the wave `2-save`. Then merge that branch into `rung/line-home` and `rung/r2-keepers-path`.
- **Go:** the steps are in [the brief of December 28](2026-12-28-keepers-path.md#if-the-answer-is-go-the-reefs-run). It needs a session with full access,
  since it starts programs on Windows.
- **While waiting:** the small open points that reviews left, on their own branches. `rung/line-home`: five in the file `ears-10.txt`, and
  `tools/gen_api_tables.py`, which does not see names inside `ask("...")` and would drop stub lines. `rung/r2-keepers-path`: two in `wish-1.txt`.
  `rung/engines`: one in `epoints-2.txt`.
- **After a fishing session** all of this waits: run `make captures` at once. It is the gate of Living Barrel and the Line Home. The saves up to
  December 28 hold none.

## What differs for Codex

- Read [docs/agents/codex.md](../agents/codex.md) first. Checked on December 29 with Codex 0.180.0: the guard checks pass, and a session sees the rules,
  the skills, the worktrees and the scratch folder. Not checked: `tools/codex-probe.sh` inside a sandboxed session. Run it once.
- The plan was written for Claude's Workflow tool. Codex builds **one slice at a time in the session**: tests first, the suite, a pinned review by
  `tools/codex-review.sh` in a fresh session, the commit, the next slice. `tools/codex-slices.mjs` is not needed for that and does not exist.
- After each finished track give one fresh write-nothing verifier one claim to break. The briefs end with those claims. They found real faults in
  approved code: a stall that stood still, a Feat nobody could earn, words that were untrue in ordinary play.
- **Reviews that do not end:** tell the reviewer that a gap in the tests is minor unless a player would see something, and name what is settled.
  After three passes on one part make it simpler, or write its limit into its header.
- Decision pages were Claude artifacts. Use a local page or plain text. The owner wants the whole picture in plain words, real alternatives and
  a recommendation.

## Holds

- Nothing of a rung reaches main or the game before its gate. The installed build `69db4e7` stays: it is the recorder.
- No tag, no release and no test on the owner's PC without their word. No Claude review unless they ask for one.
- **Memory:** WoW grows past 12 GB on a PC with 15.3 GB. While it is open: one light run, no Electron, no packaging. Look at Windows' own memory
  with `host.sh`, which needs interop, and stop our work under 3 GB. The guard that ran beside the builds is off.
- Leave the uncommitted drafts in `dc1-quoted`, `fishing-trace`, `moonbell-fish`, `spyglass` and `spyglass-3d` alone until the owner agrees to clear them.
- `tools/private-scan.sh` before every push.

## Private folder

`~/.cache/azeroth-aquarium-scratch/session-1229/`, made for this switch:

| There | What |
|---|---|
| `briefs/` | the 34 slices of Keeper's Path, `00-order.md` first |
| `claude-notes/` | what Claude had learned about this PC, the reviews and how the owner likes to be asked. Start with `MEMORY.md` |
| `trees/` | base, status, diffs and checksums of every worktree at the switch |
| `commit_slices.py` | commits a track slice by slice from its snapshots. Set `COAUTHOR` to your own line |

In `session-1226/` beside it: `NEXT.md` (the whole log, the end counts), `r2wire/` (plan and critique), `span/` (the second screen and its evening),
`pages/first-evening/index.html`, `fm1/ears-10.txt`, `r2wire/wish-1.txt`, `r2w5/epoints-2.txt`. Questions for later rungs: `session-1225/questions.md`.
Quick test scripts: `session-1225/suite-quick <tree>` (addon) and `suite-all <tree>` (with Spyglass). The reef's run: `session-1224/claude-install/desk/`.

Resume prompt for Codex, from the main checkout: **"Resume the handoff."**
