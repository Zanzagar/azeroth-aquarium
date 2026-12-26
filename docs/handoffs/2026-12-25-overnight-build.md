# The overnight build of December 25

Claude Code (Opus 5.6), session `3e6a928e-83d7-41bd-b001-e4791ea75dee`, continued the same evening in
`382b439a-3278-4935-9740-b448c8d349f4`. The owner asked to
[build ahead on branches](../design/owner-forks.md#decided-overnight-build-2026-12-25). Spyglass on
Windows has [its own report](2026-12-25-windows-run.md). Nothing here is merged or deployed.

Codex ran out of quota at about 10:07 that morning. The owner bought credits, and reviews resumed at
13:45. Every change below marked *pending* was built and green without an approval at that point.

| Branch | Holds | State |
|---|---|---|
| `side/dc1-spyglass` `8397c38` | everything DC1 needs: the repairs from the Windows runs, a tank that stays until another save is read, **Newest save**, the backup warning and the settings lock | approved slice by slice; the last full Windows run was at `4174403`. Independent checks and both merge reviews are left |
| `side/dc2-moonbell` `480c511` | the Moonbell reef, 41 fish shapes that swim, the Look choice, and all of DC1 | approved, and [ran on Windows](2026-12-25-windows-run.md#moonbell-december-26-at-0512) on December 26. *Being built*: Moonbell as the standard, the reef on the other displays, one tank across both |
| `rung/r1-living-barrel` `03e753f` | everything below the windows: engines, account schema 5, catches in the saved tank, played time, the export, toasts, banner and trip panel | approved; 2,257 tests. *Being built*: the tank window with its bar and motes (`r1`), the fish card, the roster and the journal (`r1-f`), small repairs (`r1-t`) |
| `rung/r3-guild-waters` `0481367` | guild judging, derby, boards, messages, text codes, looks and the 3D gate | approved; engines only, no sending and no windows |
| `main` `69db4e7` | the recorder keeps a fish that the first loot message does not list, and stores loot once | approved on the third review; **installed on December 25**. `evidence/empty-read` was its draft |
| `pending/fishing-trace` | the same repair in full, and a permanent fishing record | *pending*: six reviews, none approving |

The `pending/*` branches are copies for safekeeping. The same work stands uncommitted in its worktree,
where the pinned review reads it. After an approval, commit it there and delete the copy.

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
2. Living Barrel: finish wave 5 (the windows), then wave 6 (pacing on the real engine, a whole simulated session, the
   documents). `Game.repair` mends what is broken where it stands and rebuilds
   nothing: six reviews of a larger version kept finding faults that the rebuilding itself had made.
3. Moonbell: the three pieces above, the check that was cut off and the full picture check.
4. DC1: the independent checks of its last slices, then both merge reviews and the merge.
5. After R1: **the Line Home** ([decided](../design/owner-forks.md#decided-line-home-2026-12-25)), its words first.

Private notes, plans, briefs and run files are in `session-1225/` under the project's scratch folder:
start with `RESUME.md`, then `questions.md` for the owner's open questions.
