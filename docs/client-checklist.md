# Client checklist: the owner's next play session

`/aquarium checklist` prints a compact version of this list in game. Every step only records: the addon
never casts, loots, moves or uses anything. What each step yields is **client-verified** evidence once the
capture is pulled (`make captures`). Until then, the code that records it is only stub-verified.

Before the session the main session deploys the build (`make deploy`). Check it loaded with
`/aquarium version`. Keep a few free bag slots: full bags change what the catch pipeline reports.

## The session, step by step

| # | Do | What it proves | Where it lands |
|---|---|---|---|
| 1 | Log in. The quick self-test runs on its own. | Whether the client's Lua computes the Rolls, Genetics and Wire known-answer vectors exactly as the headless Lua 5.1 does. Which modules loaded, and whether each `OnAddonLoaded` and `OnLogin` ran. | `capture.meta.selftest` (mode `quick`), `capture.meta.modules`, `capture.errors` |
| 2 | Fish open water for about 15 min with **auto-loot ON**. | P1 and the open questions. Does a LOOT_READY ever list zero slots before a repeat? Does LOOT_CLOSED go missing? Does IsFishingLoot() read false at READY on a fishing window? Does GetNumLootItems() read 0 after a close? Which UNIT_SPELLCAST_SENT spellID does a Fishing cast carry? Does a receipt arrive after the next window's READY? It also gives a first P2 (catches per hour). | `capture.windows`, one record per loot window; the pipeline's verdict sits in each |
| 3 | Fish about 5 min more with **auto-loot OFF**, clicking each item. | The LOOT_OPENED path, the LOOT_SLOT_CLEARED slot indices, and what the client still reports at a manual close. | `capture.windows` |
| 4 | Fish **one pool** until it is gone. | What GetLootSourceInfo names for fishing loot (the pool or the bobber), and whether the same GUID repeats across casts. Each slot keeps the GUID's last 6 characters as `srcTag`. | `capture.windows[i].ev[j].slots` |
| 5 | Cast, then **loot a mob** before the bobber bites. | A creature's loot window right after a Fishing cast. The pipeline must not count it as a catch, so the mob window should carry no verdict. | `capture.windows` |
| 6 | `/aquarium models` | P4: which candidate creature display IDs load in Forever. | `capture.meta.modelTests` |
| 7 | `/aquarium bench`, keeping its window in view for about 40 s. | P3: frame rate at 5, 15 and 30 models. It takes **exactly 2 screenshots**, at the 30-actor ModelScene stage and at the tint panel (`docs/design/brief.md#decided-bench-screenshots-2026-12-01`). | `capture.meta.bench`; `capture.meta.bench.screens` gives each shot's GetServerTime, local date and the client's SCREENSHOT_SUCCEEDED or _FAILED |
| 8 | `/aquarium commtest` while in a guild or party. | P8: which addon-message routes work, and their result codes. | `capture.meta.commTest` |
| 9 | `/aquarium reloadtest` (the UI reloads). | P15: whether an addon may call ReloadUI. | `capture.meta.reloadTest` |
| 10 | `/aquarium selftest` | The full self-test, which adds SMHasher's MurmurHash3 verification, after the reload. | `capture.meta.selftest` (trigger `command`, mode `full`) |
| 11 | `/aquarium render scene`, then `/aquarium render models`, and look at the tank; then `/aquarium render 2d`. | Whether the 3D looks show the caught fish. Only the owner's eyes can answer this; say what you saw. | the owner's report |
| 12 | Log out. | Logging out writes the SavedVariables file. | `WTF/Account/*/SavedVariables/AzerothAquarium.lua` |

Do not run `/aquarium capture clear` during the session: it empties the windows and errors too.
`/aquarium capture` (no argument) prints the counts so far.

## After the session (main session)

1. `make captures` copies the SavedVariables file into `fixtures/captures/`, dated.
2. `lua tools/capture-report.lua fixtures/captures/<file>.lua` prints the self-test, modules, errors and
   bench results, including the screenshot times. It then prints every window's event sequence, with the
   pipeline's verdicts scored against the raw events, and a tally for each open question.
3. Open only the two screenshots whose times match `meta.bench.screens`, in `_forever_/Screenshots`.
   They show the whole screen, chat included, so open no other file, and never commit them.
4. Record each answer in `fixtures/captures/README.md` with its evidence, and correct `STATE.md`.
