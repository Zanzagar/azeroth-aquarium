# From a recorded catch to a living tank

These are acceptance examples for future builds. The [delivery order](asap-plan.md#1-sequencing)
and the [owner’s decisions](owner-forks.md) govern implementation. No example below establishes
a catch rate, a Windows result or a Forever result.

## What can be tested when

| Milestone | Evidence needed to start | Evidence needed to call it working |
|---|---|---|
| R1 Living Barrel | P1, a real fishing capture from [the client checklist](../client-checklist.md). Inspect each inconclusive window and resolve the Catch and probe regressions first. | Client-verified catch counts, care, progression, AFK pause and persistence after reload. Check instance pausing if P18 supplies a reliable signal. See GDD §14. |
| R2 Keeper’s Path | R1 and the relevant client probes P9, P10, P14, P15 and P29 | Client-verified rest after an inn logout, Cooking credit, one login summary, steward feeding and captures showing each caught coin, Find or trophy in its collection. |
| DC2 Spyglass II | The owner’s Windows report on DC1, including both modes | Desktop verification for each change to the viewer or screensaver. A Linux build alone establishes packaging only. |

W2 follows R2 and P34. The login ledger, Keeper XP and the journal must exist first.
W1 and DC1 only display the tank. No AFK rewards or companion writes into WoW belong in either build.

## R1 test cases

Start with the public saved-data, catch and export interfaces. Use injected time and randomness.
[The GDD](gdd.md) §§6, 9 and 14 and [Keeper’s Path](keepers-path.md) K101 and K106 supply the expectations.

| Input | Expected result in stubs |
|---|---|
| New install, current save, and the same migrated save opened twice | Every account has the same initial table shapes. A repeated load cannot grant currency, XP or residents again. A newer schema remains read-only. |
| Account schema 4 with more than four identified fishing catches | Migration 5 preserves W1 settings, export sequence and capture evidence. Seed counts and firsts, then the first four eligible fish in recorded order. The temporary W1 display uses recent catches, so a test must distinguish oldest from newest. |
| Seeded fish followed by a first live catch | No seed XP, Glimmer, stars or one-time payouts. Only live catches advance the first ten and first sheen counters. Damaged history still needs explicit recovery coverage. |
| An unconfirmed catch, a raw catch and a confirmed stack | Only confirmed units enter the roll and Keep path. One roll per unit. Non-fish stay out of resident slots. Replaying the same input with the same seed must reproduce each grade, weight and inherited trait. |
| A full Rain Barrel and an ordinary repeat | Restock the repeat for one additional Glimmer and one XP. Never evict a resident. Keep ten free dormant Reserve slots for keepers. |
| Hidden tank, idle player, restrictions, instance, then return | Tick active care once a second even while hidden. Freeze played time and production while blocked. Resume without paying for the gap. Read W1’s `IsIdle()`. Manually opening Watch must pause both even while the player is present. If P18 yields no reliable signal, rely on restrictions for the instance case. Check P33 separately. |
| A new arrival left unfed | Content for 20 played minutes, then peckish for 60, then sulking. Feeding after a sulk restores half output for 15 minutes. Check either side of each boundary. |
| A full floor and unused rest | Stop shedding at four hours of production. Begin with four of eight possible rested hours. Only fishing spends them for 1.5× production. Test the five-minute activity boundary. Rested accrual arrives in R2. |
| Buy the Banded Cask for 300 Glimmer | Capacity changes from four to six. Preserve resident identity and order. A failed purchase spends nothing. Reload and decode the AAQ 1 export in Spyglass, including grades, weights and names. |

**Overflow, answered on December 25** ([decision](owner-forks.md#decided-small-answers-2026-12-25)). If both display and Reserve
are full, a new catch that qualifies for Keep is let go with a line of its own. There is no waiting list.

### A two-catch example

Use a fresh Elwynn Forest page and Raw Brilliant Smallfish (6291, GDD §6.12). Assume no skill gain,
restock, passive collection, rested production or other activity. Each fish gets a display slot.
The second catch is deliberately Hefty. Both earn the [first evening bonus](owner-forks.md#decided-first-evening-2026-12-29).

| After | XP gained | Total XP | Keeper progress | Glimmer gained | Balance |
|---|---|---|---|---|---|
| Sound, new species, Charted | 3 + 40 + 40 + 10 | 93 | Level 2, 28 / 92 | 8 + 50 + 25 + 20 | 103 |
| Hefty, Surveyed | 4 + 80 + 10 | 187 | Level 3, 30 / 128 | 8 + 50 + 30 | 191 |

The next-level cost is `floor(50 + 15 * L^1.5 + 0.5)`. Pay ten times the new level on each
crossing. Cumulative XP and level purses are 455 and 140 at level 5, 2,115 and 540 at level 10,
and 105,879 and 12,740 at level 50. Stop at level 10 in R1.

For the **later R1 client trial**, allow 25–30 minutes on a one-species starter page. Count each
catch once with auto-loot on and off. Check two stars at Hefty or better, a sheen by live catch
12 and an unaided Buy. Use `/aquarium fast` to check sulking and recovery. Test an instance,
AFK and return. Use a capture to check that the played clock and production both pause while
idle, resume on return and continue during active fishing under `/afk`. Then `/reload` and
verify schema 5 residents. The current evidence build cannot perform that trial.

## R2 migration and UI checks

- R1 stores XP and level. The next account migration keeps both and opens any earned milestone
  choices once, including levels 5 and 10 earned in R1. Check that a reload preserves the offer
  and a taken choice. Talent points start at level 5. Keep the cap at 50.
- Keep the Feats version inside its own table. Use the separate character migration from 2 to 3
  when the first skill cache or resting state is persisted. Verify a second character and a second
  login. Skills and titles are the first K204 batch outside combat and instances. Show one ledger
  line without individual toasts. Seed history can earn eligible Feats without XP.
- Test retroactive credit separately from ordinary deposits. Credit from before installation
  can exceed the bank cap. Check the draw against catches, grade and restocking. See
  [Feats](feats.md) K203–K204 and Keeper’s Path K104.
- Use the [UI guide](ui-style.md) §§3–4 for the tank, Codex, and Path, Orders, Feats and Talents.
  Keep pity information in hover tooltips only. Test the daily stall rotation and Stallholder talent
  against owner decision V12. A rotating shop adds no login streak.

## DC1 evidence for DC2

Record each result separately on the target PC. See [the desktop checklist](asap-plan.md) §3.8.

1. Compare the viewer with a populated logout export and time refresh after `/reload` (about five seconds).
2. Click the tank with Do not take focus selected. Observe WoW’s foreground frame rate.
3. Install the screensaver through Status. Record the selection in Windows and any SmartScreen prompt.
4. Start full-screen mode on both displays, including the one with negative coordinates.
   Test mouse and keyboard exit separately. Record whether a focused WoW prevents startup.
5. Measure CPU, GPU and memory for ten minutes in each mode.
6. With this copy selected, press **Remove screensaver** in Status. Check that the file stays
   in place and Status shows instructions. In Windows choose **(None)** or another screensaver
   and click **OK**. Retry in Status. Verify the selection and file are unchanged and the
   instructions name this copy's folder. Stop on a warning or folder mismatch.
   Quit all copies and close screensaver settings.
   If the file or selection has changed, stop and check again. Otherwise show file name
   extensions in File Explorer and delete only this copy's `AzerothAquarium.scr`. Reopen Status and confirm it reports no
   local screensaver file on the next check. Verify the new Windows selection remains.

Use that report to prioritize the preview thumbnail, signing, optional update checks, Linux and
eventual desktop 3D. Automatic startup remains a proposal. Keep AAQ 1 through R1. The return
channel and AAQ 2 belong to R10.
