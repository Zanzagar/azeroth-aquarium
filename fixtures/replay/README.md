# Replay fixtures (SYNTHETIC)

Captures in the client's SavedVariables layout for `tools/replay.lua` (`make replay FILE=<file>`), which replays each
loot window through a fresh `Adapters/Catch` in the stub client and compares its verdicts with the recorded ones.
They are **stub-verified only**: `generator/make-fixtures.lua` drove the stub client (`tests/stubs/wow_env.lua`) through
each scenario with this addon loaded and saved what `Capture/Probe.lua` recorded. Every item, object, creature, currency,
map and spell ID is synthetic (99xxxx). Each file says so in its first line and in `capture.meta.synthetic`;
`capture.meta.fishingSpells` names the made-up spell cast as Fishing. Client evidence lives in `fixtures/captures/`.

| File | Windows | What it plays |
|---|---|---|
| `auto-loot-on.lua` | 4 | A fish; a junk item whose only LOOT_READY read IsFishingLoot false (inferred); a stack of 2; a chest opened without a new cast (no catch). |
| `auto-loot-off.lua` | 3 | LOOT_READY false then LOOT_OPENED true; a fish taken after 2 s; a fish left in the window; a fish taken and the junk left. |
| `double-ready.lua` | 3 | Two READYs before LOOT_OPENED; auto-loot's second READY after LOOT_CLOSED; an empty first READY, the receipt, then a READY listing the fish. |
| `late-receipt.lua` | 4 | A catch whose receipt lands after the next window's READY, twice; the second time both windows hold the same fish and the next one is left. |
| `mob-after-cast.lua` | 2 | A mob looted 2 s after a Fishing cast (no catch), then the bobber, inferred from that cast. |
| `pool.lua` | 4 | One pool fished until it is gone; a fish left in the window while the next cast takes the same fish. |
| `full-bags.lua` | 2 | "Inventory is full." keeps the fish in the window (unconfirmed, bagsFull); after making room the next catch arrives. |
| `mob-money-only.lua` | 2 | A mob drops only money and its LOOT_CLOSED never comes; the bobber bites 1 s later. Catch joins the bobber's read to the mob's window (it reads only item slots); the fish is judged in the bobber's record, whose read listed it. |
| `mob-currency-only.lua` | 2 | The same with currency only; the bobber's READY reads false, its LOOT_OPENED true, and the fish is left in the window: unconfirmed, with reason noReceipt (Catch counts the mob's cleared slot for the window it joined). |
| `mismatch/stack-counted-as-one.lua` | 4 | `auto-loot-on` with the stack recorded as confirmed x1 (TAMPERED): the replay must report a MISMATCH and exit 1. |

## How verdicts are attributed

`Capture/Probe.lua` files each Catch verdict under the record holding the read that listed its unit (Catch's `unitAt`,
kept as `catchUnitAt`), and the replay judges each replayed verdict the same way. That read can sit in a later record than
the read that opened Catch's window (`catchAt`), as in `mob-money-only.lua`.

## Limits

- **Two reads at the same GetTime cannot be told apart.** Two windows whose reads come in one frame (two pools' READYs,
  say) put a read at the same GetTime in two records. The probe files a verdict whose read two records hold in the
  general ring as `"none"`, and the replay calls both records MISMATCH ("same millisecond"). One such case still lands
  in a wrong record. Catch makes a verdict inside the read that lists its unit (it claims a held receipt there), another
  record already holds a read at that GetTime, and the client calls Catch's frame first. The probe has not yet seen
  the listing read, so it files the verdict under the other record. The replay still calls both records MISMATCH.
  Whether the client fires two loot windows' reads in one frame is not client-verified.
- **Money and currency sources are assumed.** The money and currency fixtures assume that `GetLootSourceInfo` names a
  source for money and currency slots, as it does for items. That is not client-verified; a lead is that the installed
  Farscribe addon reads it for those slots.

Regenerate them all from the repository root (then read the diff: the recorded verdicts are what Catch decided).
`tests/test_replay.lua` fails while a committed file differs from what the generator records:

```
tools/lua51/bin/lua fixtures/replay/generator/make-fixtures.lua
```
