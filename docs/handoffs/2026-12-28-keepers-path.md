# The reef, the fishing row and every engine are built: three answers decide what comes next

Claude Code (Opus 5.6), session `2638ad77-19d1-4978-96b9-31bfd26a13df`, December 27 to 28, 2026. It took over a session that had reached its
context limit. Development stays with Claude Code. Nothing of ours is running, no tree holds uncommitted work, and every branch named here is pushed.

## The one next step

**Read what the owner answered** and do that part. All three were asked on December 28 and are open:

1. **May Keeper's Path be wired before the in-game second screen?** The [order of December 26](../design/owner-forks.md#decided-build-on-2026-12-26)
   says the other way round. Recommended: yes, since the second screen needs an evening in the game first. On a yes, record it in
   `owner-forks.md` and start wave 1 of the wiring plan.
2. **The two choices of the first evening.** Recommended: early Fishing points pay Keeper XP, with 10 XP more on the first 20 fish (option 1 D), and
   small first grades take no Reserve place while places are on sale (2 E). Both touch Living Barrel, so they come before wave 2.
3. **"Go" for one run of the finished reef** on the owner's two screens ([the yes](../design/owner-forks.md#decided-reef-run-2026-12-28)). The first
   start on December 28 ended after a minute, because a full-screen Remote Desktop window covered the screen. Nothing was seen or measured.

Without an answer little is left to build. Open with the owner for later rungs: `questions.md` in the private folder.

## Where things stand

| Branch | Holds | State |
|---|---|---|
| `side/dc2-moonbell` `6bf74b0` | Spyglass with the Moonbell reef, on every display, or one tank across them | complete: two whole-branch reviews approve, the full picture check passes, 1,629 companion tests. A Windows build is made. Left: the run, then the merge |
| `rung/r1-living-barrel` `def98bc` | Living Barrel | complete since December 27. Its gate is a real fishing session |
| `rung/line-home` `410ccca` | the Line Home, step 1: the fishing row | complete: every part approved, independent checks done and their findings fixed, 3,071 tests. Same gate |
| `rung/engines` `2aeb6f3` | every engine of rungs 2 to 8 | approved, none wired in |
| `rung/r2-keepers-path` `a329d73` | the engines, Living Barrel and the Line Home together | 4,313 tests. The base of the wiring |

Worktrees: `moonbell`, `r1`, `r1-t` (Line Home), `r1-b` (Keeper's Path), `r1-f` (engines) and `r2-pieces`, all clean. The older ones keep their
parked drafts, as [the last brief](2026-12-26-next-tasks.md#where-things-stand) says.

## If the answer is yes to 1: the wiring

The plan has eight waves, from the save to the windows and a played session. A critic's 15 findings are worked in. It is private, as `r2wire/plan.json`,
with `critique.md` beside it; its `howToRun` says how. Three things have moved since it was written:

- `base:wish` is done, so wave 1 starts with `contract` and the track `client`. Leave `wish` out.
- The track `facts` and the slice `save:pieces` are built and merged. Leave them out of wave 2.
- The branch exists. Its base is `a329d73`, not the merge that the plan describes.

## If the answer is go: the reef's run

Pause everything else: it needs 1.5 GB of free memory and a quiet PC. Then start `desk/wait-moon2` in the background. It waits until nobody has touched
the PC for five minutes, WoW is closed and no Remote Desktop window fills a screen, runs once, puts the screensaver settings back and removes its files.
Look at the pictures and the log in `desk/moon2-out/`. If they are right: merge main into the branch, merge the branch into main, correct the README
row of DC1, and add a picture of the reef there.

## Checks at the stop

| What | Result | Tier |
|---|---|---|
| Addon, all branches together | 4,313 tests, lint clean, both captures replay without a mismatch | stub-verified |
| Companion | 1,629 tests, two displays and page crashes in headless Electron | WSL-verified |
| Windows build of the reef | packaged main code equals the reviewed branch | built, not run |
| Saves of December 27 and 28 | no fishing in them: Fishing still 4, all 400 windows are mobs, chests and the like | read only |

No real fishing window has been recorded yet, and no part of Living Barrel, the Line Home or the engines has been seen in the game.

## Holds

- Nothing of a rung reaches main or the game before its gate. The installed build `69db4e7` stays: it is the recorder. After a fishing session run
  `make captures` at once.
- No tag, no release and no further test on the owner's PC without their word.
- **Memory:** WoW grew to 12.6 GB. With it open, one run at a time and no Electron or packaging. On December 27 Windows fell to 1 GB free although our
  own programs were small, so stop our work early.

## What this session learned

- **Reviews that hunt for gaps in tests do not end.** Tell the reviewer that such a gap is minor, and ask what a player would see.
- **Independent checkers found what reviews had not:** a stall that stood still, a Feat nobody could earn, pages without a way out, and words on
  the fishing row that were untrue in ordinary play. Give each finished part one claim to break.

Private notes, plans, run files and scripts: `session-1226/` under the project's scratch folder. Start with the end of its `NEXT.md`.
