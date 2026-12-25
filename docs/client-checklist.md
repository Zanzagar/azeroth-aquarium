# Client checklist: the owner's next play session

`/aquarium checklist` prints a compact version of this list in game. Every step only records: the addon
never casts, loots, moves or uses anything. What each step yields is **client-verified** evidence once the
capture is pulled (`make captures`). Until then, the code that records it is only stub-verified.

After the W1 deployment, restart WoW completely so it loads the new files. Check the build with
`/aquarium version`. Run `/aquarium capture` and look for **capture ON** before starting the trials.
If it says **OFF**, run `/aquarium capture on`, then `/reload` to record the login flag and CVar.
Check again before fishing. If you see “Saved catches are damaged”, capture ON still records AFK evidence.
New fish stay in this session and the export cannot advance. Report the warning and preserve the save
before testing catches or P36.
Leave a few free bag slots because full bags change the loot results.

## The session, step by step

| # | Do | What it proves | Where it lands |
|---|---|---|---|
| 1 | Log in. The quick self-test runs on its own. | Whether the client's Lua computes the Rolls, Genetics, Wire and Codec known-answer vectors exactly as the headless Lua 5.1 does. Which modules loaded, and whether each `OnAddonLoaded` and `OnLogin` ran. | `capture.meta.selftest` (mode `quick`), `capture.meta.modules`, `capture.errors` |
| 2 | Fish open water for about 15 min with **auto-loot ON**. The fishing trace (`capture.meta.fishingTrace`) now keeps the evidence of casts, fishing windows and skill-ups through later play (its first 100 and last 200 rows, and a count of the ones between), so note whether you also fished on another PC or with addons off, which it can only show as a gap in the rank. It keeps the ranks by class and race, so two characters of the same class and race share one history. | P1 and the open questions. Does a LOOT_READY ever list zero slots before a repeat? Does LOOT_CLOSED go missing? Does IsFishingLoot() read false at READY on a fishing window? Does GetNumLootItems() read 0 after a close? Which UNIT_SPELLCAST_SENT spellID does a Fishing cast carry? Does a receipt arrive after the next window's READY? It also gives a first P2 (catches per hour). | `capture.windows`, one record per loot window; the pipeline's verdict sits in each |
| 3 | Fish about 5 min more with **auto-loot OFF**, clicking each item. | The LOOT_OPENED path, the LOOT_SLOT_CLEARED slot indices, and what the client still reports at a manual close. | `capture.windows` |
| 4 | Fish **one pool** until it is gone. | What GetLootSourceInfo names for fishing loot (the pool or the bobber), and whether the same GUID repeats across casts. Each slot keeps the GUID's last 6 characters as `srcTag`. | `capture.windows[i].ev[j].slots` |
| 5 | Cast, then **loot a mob** before the bobber bites. | A creature's loot window right after a Fishing cast. The pipeline must not count it as a catch, so the mob window should carry no verdict. | `capture.windows` |
| 6 | `/aquarium models` | P4: which candidate creature display IDs load in Forever. | `capture.meta.modelTests` |
| 7 | `/aquarium bench`, keeping its window in view for about 40 s. | P3: frame rate at 5, 15 and 30 models. It takes **exactly 2 screenshots**, at the 30-actor ModelScene stage and at the tint panel (`docs/design/brief.md#decided-bench-screenshots-2026-12-01`). | `capture.meta.bench`; `capture.meta.bench.screens` gives each shot's GetServerTime, local date and the client's SCREENSHOT_SUCCEEDED or _FAILED |
| 8 | `/aquarium commtest` while in a guild or party. | P8: which addon-message routes work, and their result codes. | `capture.meta.commTest` |
| 9 | `/aquarium reloadtest`. If the UI stays up, wait at least 3 seconds before using `/reload` so the two-second timeout can record a failed attempt. Have the main session run `make captures` now, before step 10. | P15: whether an addon may call ReloadUI. | `capture.meta.reloadTest` and the login result in `capture.meta.selftest`. Step 10 replaces it in memory. |
| 10 | `/aquarium selftest` | The full self-test, which adds SMHasher's MurmurHash3 verification, after the reload. | `capture.meta.selftest` (trigger `command`, mode `full`) |
| 11 | `/aquarium render scene`, then `/aquarium render models`, and look at the tank; then `/aquarium render 2d`. | Whether the 3D looks show the caught fish. Only the owner's eyes can answer this; say what you saw. | the owner's report |
| 12 | **AFK flag.** Check AFK is off before each trial. If still on, use `/afk` to clear it and report any manual reset. Type `/afk`, wait 6 minutes, then move. Check AFK is off. Stand still until the client marks you AFK by itself, then move. Check AFK is off. Type `/afk`, confirm AFK is on, then send a chat message without moving. Say if it clears AFK. Check AFK is off. Type `/afk` while fishing, and keep fishing for a few minutes. | P33: whether `UnitIsAFK("player")` and `PLAYER_FLAGS_CHANGED` fire on `/afk` and on the client's own AFK, and clear when you move; whether chat or a Fishing cast clears the flag; whether the read is ever secret, and whether `IsChatAFK()` agrees; the `autoClearAFK` CVar. It also shows the presence rule at work: away begins 300 s after the last presence (a cast, catch, movement or tank click), so `/afk` while fishing never counts as away. | `capture.afk`: a `flag` record for each read (its `source`, the value or `<secret>`, `IsChatAFK()`, combat, the seconds since the last presence and its kind), an `away` record for each change (why, the AFK spell's number, trusted or fallback), and a `cvar` record at login |
| 13 | **Watch view.** Do this outside inns and cities, so that logging out takes its 20 seconds. In Options > AddOns > Azeroth Aquarium, set "When AFK" to **Keep watch**. First clear the AFK flag if fishing left it on. Move a step, type `/afk` and stand still for 5 minutes. The timer starts at the last movement or other presence. When the tank fills the screen, press Escape. Report whether Escape closed Watch. Check AFK is off and clear it if needed. Move a step, type `/afk` and wait another 5 minutes. When Watch opens again, move to close it. Now open it by hand with `/aquarium watch` and type `/camp`. Say whether the logout countdown shows over the tank. Press Escape to stay logged in, then move to close Watch. In a group, also say whether a ready check shows over it. | P35: whether going AFK opens the Watch view with no click; whether it fills the screen, stays below Blizzard's popups and leaves the keyboard to the game; and whether Escape and movement close it. | `capture.afk`: a `watch` record at each open and close (how, its strata, its size and the screen's, the keyboard flag, whether a popup was up), and on the `camping` record `watch` (the view was open) and `camp` (the countdown was up). That the countdown or a ready check draws over the tank is the owner's report |
| 14 | Optional: **AFK logout.** Stay AFK in an inn until the client logs you out. | P34: whether Forever logs an AFK character out in an inn, and after how long. | `capture.afk`: a `camping` record if the logout countdown starts, and a `logout` record (away or not, the AFK spell's age, resting, zone and map) |
| 15 | **Export line.** Log out once, unless step 14 already did. Logging out also writes the whole capture to disk. | P36: whether the AAQ 1 export line, the tank as the desktop companion reads it, reaches the PC intact. The self-test at login comes first: its `codec.aaq1` and `codec.aaq1.g3` checks show whether the client's Lua writes two golden lines byte for byte (a key sort that follows the client's collation, or a number cut to 32 bits, would show in the second). The logout then writes the tank's own line, and decoding that on the PC shows whether the client's file writer kept it whole. | `AzerothAquariumExport`, the last line of `WTF/Account/*/SavedVariables/AzerothAquarium.lua`; the two checks in `capture.meta.selftest` from step 9 (trigger `login`). A failed codec check keeps the previous line and count and records an export error |

Do not run `/aquarium capture clear` during the session: it empties the windows, errors, AFK records and
fishing trace too.
`/aquarium capture` (no argument) prints the counts so far.

## After the session (main session)

1. Keep the step 9 file for the login checks. Run `make captures` again. It copies the SavedVariables file into `fixtures/captures/`, dated.
2. `lua tools/capture-report.lua fixtures/captures/<file>.lua` prints the self-test, modules, errors and
   bench results, including the screenshot times. It then prints every window's event sequence, with the
   pipeline's verdicts scored against the raw events, a tally for each open question, the fishing trace
   with its one-line conclusion, and last the AFK records (P33-P35).
3. `tools/capped.sh node companion/src/cli/read-export.js fixtures/captures/<file>.lua` decodes the export line and prints the tank it
   holds (P36). The reader ships with the companion (DC1). Compare the two files. The final
   `AzerothAquariumDB.export.seq` must advance from step 9 and match the decoded line's `seq`.
   Check `capture.errors` for export failures. An old line can still decode successfully.
4. Open only the two screenshots whose times match `meta.bench.screens`, in `_forever_/Screenshots`.
   They show the whole screen, chat included, so open no other file, and never commit them.
5. Record each answer in `fixtures/captures/README.md` with its evidence, and correct `STATE.md`.
