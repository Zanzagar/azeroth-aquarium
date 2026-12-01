# Replay fixtures (SYNTHETIC)

Captures in the client's SavedVariables layout for `tools/replay.lua` (`make replay FILE=<file>`), which replays each
loot window through a fresh `Adapters/Catch` in the stub client and compares its verdicts with the recorded ones.
They are **stub-verified only**: `generator/make-fixtures.lua` drove the stub client (`tests/stubs/wow_env.lua`) through
each scenario with this addon loaded and saved what `Capture/Probe.lua` recorded. Every item, object, creature, map and
spell ID is synthetic (99xxxx). Each file says so in its first line and in `capture.meta.synthetic`;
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
| `mismatch/stack-counted-as-one.lua` | 4 | `auto-loot-on` with the stack recorded as confirmed x1 (TAMPERED): the replay must report a MISMATCH and exit 1. |

Regenerate them all from the repository root (then read the diff: the recorded verdicts are what Catch decided).
`tests/test_replay.lua` fails while a committed file differs from what the generator records:

```
tools/lua51/bin/lua fixtures/replay/generator/make-fixtures.lua
```
