# The overnight build of December 25

Claude Code (Opus 5.6), session `3e6a928e-83d7-41bd-b001-e4791ea75dee`, continued the same evening in
`382b439a-3278-4935-9740-b448c8d349f4`. The owner asked to
[build ahead on branches](../design/owner-forks.md#decided-overnight-build-2026-12-25). Spyglass on
Windows has [its own report](2026-12-25-windows-run.md). Nothing here is merged or deployed.

Codex ran out of quota at about 10:07 that morning. The owner bought credits, and reviews resumed at
13:45. Every change below marked *pending* was built and green without an approval at that point.

| Branch | Holds | State |
|---|---|---|
| `side/dc1-spyglass` `0d61887` | settings save, lock and drive cases, quoted selection, `AzerothAquarium.scr`, clearer words, and main merged in | approved; full Windows run passed at `4174403` |
| `side/dc2-moonbell` `5de1ce8` | the Moonbell reef, 41 fish shapes, the study's sources, the Look choice in Status (2D stays the default) | approved, WSL-verified with pictures; never run on Windows |
| `pending/moonbell-swim` | an older copy of the swimming fish; the current work stands uncommitted in the worktree `moonbell` | *pending*: seven reviews, one major point left, in the slowness guard |
| `rung/r1-living-barrel` `9d288a7` | every engine: traits, species, catch roll, Keep rule and undo, hunger, Glimmer and motes, journal, tank store, pacing check, trip summary | approved; 1,811 tests. *Being built*: the module that joins them (`r1`), toasts, banner and trip panel (`r1-t`) |
| `rung/r3-guild-waters` `0481367` | guild judging, derby, boards, messages, text codes, looks and the 3D gate | approved; engines only, no sending and no windows |
| `main` `69db4e7` | the recorder keeps a fish that the first loot message does not list, and stores loot once | approved on the third review; **installed on December 25**. `evidence/empty-read` was its draft |
| `pending/fishing-trace` | the same repair in full, and a permanent fishing record | *pending*: six reviews, none approving |

The `pending/*` branches are copies for safekeeping. The same work stands uncommitted in its worktree,
where the pinned review reads it. After an approval, commit it there and delete the copy.

**Merge `side/dc1-spyglass` into `side/dc2-moonbell` before any Windows run of Moonbell.** The Moonbell branch
still names the screensaver file with a space, and Windows never starts that one by itself.

## What the night found

- **The installed recorder can lose a fish.** When a fishing window's first `LOOT_READY` lists nothing,
  no catch is saved, although the pipeline confirms it. Reproduced against stubs. 15 of 400 windows in
  the public December 10 capture start that way, none of them from fishing. An independent check replayed
  717 real windows as fishing: the small repair mended two and made none worse. Both versions store the
  same loot twice when a window lists it again, as four windows did with full bags.
- The owner's saves show Fishing 1/75 on December 11 and 4/75 on December 16 without a recorded catch.
  **Answered:** a Legacy talent gives a free skill-up every 23 hours. They have not fished yet, and
  [nothing was missed](../design/owner-forks.md#decided-moonbell-run-2026-12-25). The large fishing record,
  built to settle that question, is parked. Decide on it after the first real fishing capture.
- **"Ask me" is out of R1.** A list of waiting fish would have been the catch bucket the owner
  [ruled out](../design/owner-forks.md#decided-ground-rules-2026-12-01).

## Next step

1. The owner's fishing session can go ahead on the installed build. Its catch list may miss or repeat a
   fish, but the raw loot windows hold everything, so run `make captures` right after the session, before
   400 more loot windows push them out.
2. Living Barrel: finish wave 3 (`Sim/Game.lua` and the first tank for a new save), then wave 4 (saving, the
   connection to WoW) and wave 5 (the windows). `Game.repair` mends what is broken where it stands and rebuilds
   nothing: six reviews of a larger version kept finding faults that the rebuilding itself had made.
3. Moonbell: the review until approval, the merge above, then the allowed run on the owner's PC in both looks.
4. DC1: account selection, lock cleanup (a lock left behind with our own file in it blocks later
   saves) and an honest backup copy, planned small from the code, then both merge reviews.
5. **The Line Home**, a proposal for our own fishing screen, waits for four answers from the owner. It is a private page
   for the owner, and nothing of it is decided or built.

Private notes, plans, briefs and run files are in `session-1225/` under the project's scratch folder:
start with `RESUME.md`, then `questions.md` for the owner's open questions.
