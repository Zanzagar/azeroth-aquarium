# The overnight build of December 25

Claude Code (Opus 5.6), session `3e6a928e-83d7-41bd-b001-e4791ea75dee`. The owner asked to
[build ahead on branches](../design/owner-forks.md#decided-overnight-build-2026-12-25). Spyglass on
Windows has [its own report](2026-12-25-windows-run.md). Nothing here is merged or deployed.

Codex ran out of quota at about 10:07 that morning. The owner bought credits, and reviews resumed at
13:45. Every change below marked *pending* was built and green without an approval at that point.

| Branch | Holds | State |
|---|---|---|
| `side/dc1-spyglass` `c8606bb` | settings save, lock and drive cases, quoted selection, `AzerothAquarium.scr`, clearer words | approved; full Windows run passed at `4174403` |
| `side/dc2-moonbell` `5de1ce8` | the Moonbell reef, 41 fish shapes, the study's sources, the Look choice in Status (2D stays the default) | approved, WSL-verified with pictures; never run on Windows |
| `pending/moonbell-swim` | the Moonbell fish swimming in the reef, with a guard against slowness | *pending* |
| `rung/r1-living-barrel` `736c9d9` | contract, level constants, client seam, traits, species, residents, catch roll, bookkeeping, tank store | approved. *Pending*: `pending/r1-keep-release` (worktree `r1-t`), `pending/r1-codex` (`r1-f`), `pending/r1-ui-stubs` (`r1`) |
| `rung/r3-guild-waters` `0481367` | guild judging, derby, boards, messages, text codes, looks and the 3D gate | approved; engines only, no sending and no windows |
| `evidence/empty-read` `9825b13` | the recorder keeps a fish that the first loot message does not list | *pending*, one condition and one test |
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
   400 more loot windows push them out. Review `evidence/empty-read`; after approval, merge and `make deploy`.
2. Then the pending R1 slices, and wave 2 onwards from `plan/r1.json`; Moonbell's swimming fish; the
   full fishing record, made smaller if it still grows.
3. DC1: automatic selection, lock cleanup (a lock left behind with our own file in it blocks later
   saves) and the last-good cache, then both merge reviews.

Private notes, plans, briefs and run files are in `session-1225/` under the project's scratch folder:
start with `RESUME.md`, then `questions.md` for the owner's open questions.
