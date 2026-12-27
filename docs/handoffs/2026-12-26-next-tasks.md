# After Spyglass and Living Barrel: what comes next

Claude Code (Opus 5.6), session `382b439a-3278-4935-9740-b448c8d349f4`, December 25 to 26, 2026. The owner will not fish yet and
asked to go on with the next tasks, whether that improves what exists or starts new milestones
([decision](../design/owner-forks.md#decided-build-on-2026-12-26)). Development stays with Claude Code. Nothing of ours was running
when this was written.

## The one next step

**Start the paused run `run-r1w12.js`** with the Workflow tool (`scriptPath` in the private folder below). It finishes Living Barrel: one
review of the simulated play session, the documents, two independent checkers. It is light enough to run beside WoW. Then go
down the list.

## Where things stand

| Branch | Holds | State |
|---|---|---|
| `main` `1fa783d` | the addon as installed, and **Spyglass**, merged on December 26 (`24e7791`) | two reviews of the whole branch, five independent checks, a green build on GitHub. Not released |
| `rung/r1-living-barrel` `bb99970` | **all of Living Barrel**, the first playable milestone | every slice approved. 2,657 tests, stub-verified. Merges into main without a conflict. Its gate is a real fishing session |
| `side/dc2-moonbell` `9ece560` | Moonbell as the standard look, the reef on the other displays, on DC1 as of `8397c38` | approved. An earlier build [ran on Windows](2026-12-25-windows-run.md#moonbell-december-26-at-0512). Merging main meets four conflicts: `README.md`, `screensaver.js`, `settings.js`, `fake-electron.js` |
| `rung/r3-guild-waters` `0481367` | guild judging, derby, boards, messages, text codes, looks and the 3D gate | approved engines, nothing wired |
| `side/w1-lantern` `2e7bde5` | the loot report | parked until a fishing capture |
| `pending/fishing-trace` | a permanent fishing record | parked, never approved. Decide after a fishing capture |

**Uncommitted work, both paused cleanly** (snapshots with checksums in `session-1226/handoff/`):

- Worktree `r1`: the slice *acceptance*, `tests/test_living_session.lua` and the regenerated `tests/stubs/signatures.lua`. 22 tests play two
  whole first sessions. They found no fault in the addon. Six reviews; the points of the last one are fixed and unreviewed.
- Worktree `moonbell`: the slice *both*, **one tank across all displays**. Built, green and looked at, not approved. The reviews kept finding
  faults in counters against late or reordered messages. Decided: they go, because Electron delivers in order. That run was stopped halfway
  because Windows ran out of memory.

Older drafts in `spyglass`, `dc1-quoted`, `moonbell-fish` and `spyglass-3d` are replaced by what is merged. Leave them until the owner agrees to
clear them away. The worktrees `dc1-winfix`, `r1-t`, `r1-f` and `r1-b` are clean and free to use.

## The tasks, in order

1. **Close Living Barrel:** `run-r1w12.js`. Then review the whole branch twice on a frozen copy, as DC1's was
   (`docs/agents/codex.md`, "A whole branch"): once the sim and the save, once the windows. Then it can go to the owner's game within the
   hour after a fishing session.
2. **Close the two-monitor tank:** `run-mb-h.js`. Then merge main into `side/dc2-moonbell`, build the list in `dc2-later.md` as one slice
   (displays that come and go while the screensaver runs, nine last remarks on DC1, Moonbell's open minors), run the full picture check
   on a quiet PC, review the whole branch twice, and **ask the owner for one run on their PC**. Merge after it.
3. **The Line Home, its words** ([design](../design/fishing-moment.md), sections 4, 10 and 11), on a new branch from the head of Living Barrel. Plan it
   first: the pure state machine and the row, then the glue. Which events a real cast sends (P1, P14, P52) is unknown until a fishing
   session, so keep that in one adapter and say so.
4. **Keeper's Path,** beside it: `plan/later.json` holds critiqued briefs for the engines of R2 to R8 in five waves. They were written before Living Barrel
   existed. Check them against its real code and contract (`docs/design/living-barrel.md` on that branch) before wave 1. The guild
   waves are built.
5. **Improve what exists:** bring the owner two choices with real alternatives, each measured with `tools/pacing.lua --r1`:
   - **Levels are slow after the first tank.** At 40 catches an hour the Banded Cask comes after 15 minutes, but Keeper 5 after 101 minutes
     (target 30) and Keeper 10 after 9.7 hours (target 6). Living Barrel lacks most later sources of XP.
   - **The Reserve fills early.** With three kinds of fish its ten places are full after about 50 minutes, and more are not for sale yet.

## Holds

- **Nothing of a rung reaches main or the game before its gate.** The installed build `69db4e7` stays: it is the recorder for the first
  fishing session. After that session run `make captures` at once, before 400 more loot windows push it out.
- **No test on the owner's PC without a new yes.** The runs of December 25 and 26 are used up.
- **No tag and no release** without the owner's word. A manual run of the release workflow publishes nothing.

## Checks at the stop

| What | Result | Tier |
|---|---|---|
| Spyglass on main | 1,238 companion and 1,258 addon tests, headless run, Windows package, GitHub build | WSL-verified |
| Spyglass on Windows | tank, screensaver on two displays, saving, update, removal, the settings lock after three forced ends | desktop-verified |
| Moonbell on Windows | twelve fish, 2 % of the processor, 6 to 8 % of the graphics card, WoW closed | desktop-verified |
| Living Barrel | 2,679 tests with the uncommitted session. One speed test missed its limit on a loaded PC and passed alone | stub-verified |

No real fishing window has been recorded yet, and no part of Living Barrel has been seen in the game.

## This PC runs out of memory

It is the main cause of lost time. With WoW open (10 GB and more) three builds at once took Windows to 0.3 GB.

- **WoW open:** one run at a time, no headless Electron, no packaging. **WoW closed:** three to four runs.
- Start the guard beside every run. It gives cache back, ends searches that read too much and reports danger. The scripts and what each does
  are in the private folder. `free -m` inside Linux says nothing about Windows: read `host.sh`.
- Crashed test browsers wrote 8 GB of dumps to drive C. `tools/capped.sh` prevents that now, so run everything through main's copy.
- The Linux clock jumps by about 7 seconds. Measure time with the monotonic clock.

**Reviews that do not end** found ever rarer cases: a folder redirected within milliseconds, a message out of order. What worked: decide the limit,
write it into the review's focus text as settled, and ask for a sequence that a player can meet. Simplify the part that draws the findings.

## Open with the owner

None of these blocks the next step.

- The two choices of task 5, and later one run of the two-monitor tank on their screens.
- The middle of the wide reef is open water, as recommended. The other version has rocks there too.
- For later milestones, collected in `questions.md`: salt-water fish when Saltreach opens, who may live in the special waters, water pets, group
  bonuses, how much a guild catch message tells, seasonal fish, and 3D for more than the showcase fish.

Private notes, plans, briefs, run files and helper scripts are in `session-1225/` under the project's scratch folder. Start with
`session-1226/NEXT.md`.
