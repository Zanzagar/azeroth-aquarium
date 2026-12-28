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
| 2 | Fish open water for about 15 min with **auto-loot ON**. | P1 and the open questions. Does a LOOT_READY ever list zero slots before a repeat? Does LOOT_CLOSED go missing? Does IsFishingLoot() read false at READY on a fishing window? Does GetNumLootItems() read 0 after a close? Which UNIT_SPELLCAST_SENT spellID does a Fishing cast carry? Does a receipt arrive after the next window's READY? It also gives a first P2 (catches per hour). | `capture.windows`, one record per loot window; the pipeline's verdict sits in each |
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

Do not run `/aquarium capture clear` during the session: it empties the windows, errors and AFK records too.
`/aquarium capture` (no argument) prints the counts so far.

## After the session (main session)

1. Keep the step 9 file for the login checks. Run `make captures` again. It copies the SavedVariables file into `fixtures/captures/`, dated.
2. `lua tools/capture-report.lua fixtures/captures/<file>.lua` prints the self-test, modules, errors and
   bench results, including the screenshot times. It then prints every window's event sequence, with the
   pipeline's verdicts scored against the raw events, a tally for each open question, and last the AFK
   records (P33-P35).
3. `tools/capped.sh node companion/src/cli/read-export.js fixtures/captures/<file>.lua` decodes the export line and prints the tank it
   holds (P36). The reader ships with the companion (DC1). Compare the two files. The final
   `AzerothAquariumDB.export.seq` must advance from step 9 and match the decoded line's `seq`.
   Check `capture.errors` for export failures. An old line can still decode successfully.
4. Open only the two screenshots whose times match `meta.bench.screens`, in `_forever_/Screenshots`.
   They show the whole screen, chat included, so open no other file, and never commit them.
5. Record each answer in `fixtures/captures/README.md` with its evidence, and correct `STATE.md`.

## R1 trial (not yet: only after its gates)

**Do not try this with the installed build.** R1, "Living Barrel", is stub-verified, not merged into main and not deployed. Its gates come first
([gdd.md](design/gdd.md) section 14, R1): a real fishing capture (P1) and the AFK answers, both from the session above. Then R1 goes into the
game, and these steps show whether it works there. They get their last details when that session has shown how the client reports AFK. Plan
about an hour. Set "When AFK" to **Pause the tank** and check that `/aquarium capture` says ON.

Luck and speed differ. If a star, a sheen or the Cask is missing after 30 minutes, note your catches, stars and Glimmer, and go on.

From your first catch with R1 everything counts afresh. Fish from the old captures live in the tank and the Codex but paid nothing (K70). Your
first new fish of a species stays all the same, while there is room. After it, a grade that an old fish had is no first any more, and such a
fish can go back to the water.

| # | Do | What it proves | Where it lands |
|---|---|---|---|
| R1.1 | Before the first login with R1, have the main session run `make captures`. Restart WoW completely, log in and open the tank with `/aquarium`. | The old save became account schema 5. Your oldest recorded fish swim, four at most, at 0 Glimmer, Keeper 1 and no stars. The main session compares the Codex counts and the old capture with the file from before. | `AzerothAquariumDB.schema`, `aquarium.residents`, `codex`, `capture.errors` |
| R1.2 | Fish 25 to 30 minutes at a low Fishing skill (the plan says 1/75: note yours) on a starter page with one species, such as Elwynn Forest: half with **auto-loot ON**, half with **auto-loot OFF**, clicking each item. Write down what you loot, each half by itself. Leave less than 5 minutes between a catch and your next cast, or a new trip begins. Wait 5 seconds after the last fish of each half, close the **Trip** panel, open it again and compare. It counts on, so the second half is the difference. | Each looted item counts exactly once, with auto-loot on and off. If a row says "No loot message seen", tell the main session: that one did not count. | The trip summary. Equal sums can hide a lost and a doubled fish, so the main session also matches the confirmed verdicts in `capture.windows` one by one with `logs.catchLog`: each has as many rows as its `qty`. Where their order is unclear, that one is left open |
| R1.3 | Meanwhile watch for the fish that the page asks for (Raw Brilliant Smallfish in Elwynn Forest): the first one, and the first at Hefty or better. After catch 12, once a fish has come, let the mouse rest on the foot of the Trip panel and read the line "Sheen within". | The first one brings the "New species" toast, the page's first star and Keeper 2. The first Hefty or better brings the second star. When it is the very first fish, both stars come at once, with one banner for Keeper 3. A sheen comes by the first fish at or after catch 12 (K15): the line then counts down from 300, no longer from 12. | Your report; `codex.pages`, `keeper`, `pity.firstSheen` |
| R1.4 | Click a few falling motes and press **Sweep** now and then. At 300 Glimmer the Buy button under the water, **Banded Cask 300**, lights up: click it. In a narrow window it is a small cask, which asks first. Do not type `/aquarium buy`. | Motes can be seen and hit. The first tank upgrade comes within the 30 minutes without a debug command, and the barrel's 4 places become 6. | Your report; `wallet`, `aquarium.chambers.brook.level` |
| R1.5 | `/aquarium version` must say `dev`. Type `/aquarium fast`; the chat says that the care clock runs 20 times as fast. Move a step now and then, so that you do not count as away. Wait until a fish sulks: 4 minutes at most if they were never fed, up to 11 after a meal. Press **Feed all**, wait a minute, then type `/aquarium fast` again. | A fish turns Peckish, then Sulking: grey, low and making nothing. After a free meal it is Making up, then Content, and none is lost. | Your report; `clock.fastSec` |
| R1.6 | Enter any instance, open the tank there for a minute, and leave. Open the tank again and watch it for 2 minutes. | P18: whether the client says that you are in an instance. If it does, "Paused in an instance" shows. Hunger and Glimmer stand still, though the fish swim on, and motes fall again only outside. If it does not, only the client's own restrictions can pause the tank there: say what you saw. | If it does: `logs.clock` has an `instance` row, then a `run` row with the same played second and Glimmer. From there to the next pause the played seconds grow, but no faster than the server time, give or take a second |
| R1.7 | Check AFK is off. Move a step, open the tank, type `/afk` and stand still without touching the tank until it says "Paused while away", 17 minutes at most. Wait a minute more, then move. | The line comes 5 minutes after your last step, or 15 if the client hides the AFK flag from us. Hunger and Glimmer stand still until you move, then go on without pay for the gap. If the line never comes, this step shows nothing: say so. | `logs.clock`: an `away` row, then a `run` row with the same played second and Glimmer, and from there to the last logout (`clock.played`, `clock.lastLogout`) no faster than the server time, give or take a second; `capture.afk` |
| R1.8 | Check AFK is off and press **Sweep**. Type `/afk` and fish for 6 minutes without moving, with the tank open. If casting takes the AFK mark away, this step shows nothing: say so. | Fishing under `/afk` is no absence: motes keep falling, catches count, and "Paused while away" never shows. | Your report: the AFK mark stayed, and motes fell. `capture.afk`: what the flag read each time we asked. If the client hid it, the step shows nothing |
| R1.9 | Note the fish in the list behind the fish count, and the stars in the Codex. Then wait for a fresh mote, note the sum of your Glimmer and both numbers in the tooltip of **Sweep** (on the floor, still falling), and type `/reload` at once. Look at all of it again and press **Sweep**. Do this twice. | The fish, the Reserve, the Keeper level, the stars and the Cask are as before. Your Glimmer is the old sum, and a little more for what the fish made since. This is a check by eye: if there is less, or much more, tell the main session. Only the trip summary starts anew. | Your report |
| R1.10 | Log out. The main session runs `make captures`. | The pulled file holds account schema 5 with your fish. | `aquarium.residents` |

Say also how it looks: the toast, the banner, the windows, the greyed fish. No test of ours can see that.

## Line Home trial (not yet: only after its gates)

**Do not try this with the installed build.** The fishing row, step 1 of the Line Home ([fishing-moment.md](design/fishing-moment.md) section 15), is
stub-verified, on a branch, not merged into main and not deployed. Its gates come first: the fishing session above, which shows what the client says
of a cast, its loot (P1), the two misses (P14) and the cast's own ID and time (P52), and then R1's trial. No step above asks for a miss, so in that session
also click the bobber once before the splash, and fish where your skill is far too low until one fish gets away. Both messages must be in `capture.events`
before this trial. The row's words may still change by what all this shows. Plan about an hour, a third of it with another fishing addon. Check that
`/aquarium capture` says ON.

The row only reads. It sets no key and no setting, and it cannot know a bite. If it ever changes at the splash, say so: that would be a fault.

| # | Do | What it proves | Where it lands |
|---|---|---|---|
| FM1.1 | Before the first login with it, have the main session run `make captures`. Restart WoW completely. Put Fishing on a key of Blizzard's bars and log in at the water with a pole in your hand. | The old save became account schema 6 and lost nothing. "Cast" stands low in the middle of the screen with **your** key beside it, and goes after 10 seconds. If no key shows though yours casts, say so, and on which bar it is. | Your report; `AzerothAquariumDB.schema`, `settings.line`, `capture.errors` |
| FM1.2 | Fish until you have taken 20 fish, ten with **auto-loot ON** and ten with **auto-loot OFF**, clicking each item. Write down each fish and what the row said of it. Cast again at once after some of them. | The exit of step 1: each fish has one true line, and no line names a fish that you did not get. A fish that reaches the bags when the next line is out already has none, and counts at the end. | Your notes, against `logs.catchLog` and `capture.windows` |
| FM1.3 | On some of these lines, look only at the row until the splash. | From a second after the cast until you click, nothing on it changes, moves or sounds. | Your report |
| FM1.4 | Click the bobber before the splash. Then fish where your skill is far too low, until a fish gets away twice. | P14: "That was early. Wait for the splash." and "It got away." each come for what really happened. The word on skill comes the first time alone. | Your report; `capture.events` |
| FM1.5 | Let one line run out. Cast again while a line is out. With auto-loot off, cast while the loot window is open. | The row goes back to "Cast" by itself, and to the new line at once. What the client does with an open loot window at a cast, nobody has seen (P1): say it. | Your report; `capture.windows` |
| FM1.6 | Let a mob attack you with a line out. Win, and cast again. Then mount, swim and run. | In a fight the row is gone at once and comes back after it. While you ride, swim or run it names no key. | Your report |
| FM1.6a | With a line out, jump. Cast again, and take one step. Cast again, and press Escape. | Behind a jump and a step the row says "Cast" within a second, and never again how to take the bobber, for that is gone. Whether Escape ends the line, and what the row says then, nobody has seen: say it. | Your report; `capture.events` |
| FM1.6b | With a line out, cast another spell. Cast the line again, and put a lure on the pole. Then loot a mob beside you with a line out. | The same: "Cast" at once. While the lure is being cast the row names no key. | Your report; `capture.events` |
| FM1.6c | When you happen to die, look at the row with the pole in your hand: dead, as a ghost, and alive again. | The dead see no row. It comes back within a second of your revival. | Your report |
| FM1.7 | Catch a fish, cast, and take the pole off. Click the line that comes. | "This trip: ..." says how many came home and went back, and the Glimmer. The trip summary opens and says the same. | Your report |
| FM1.8 | Type `/reload` with a line out. | Whether the line outlives it. If it does, the row says within a second or two how to take the bobber, and the fish still gets its line. | Your report; `logs.catchLog` |
| FM1.9 | Switch on the game's own Interact Key and bind it. Cast, turn away from the bobber and back, then try it with an NPC targeted. | P53: the row names that key only while it reels, and says "Turn to the bobber" while it does not reach. | Your report |
| FM1.9a | With that key still on, face the bobber and target an NPC, then a mob, then nobody. Look at the row, and press the key once with the NPC targeted. Then switch the Interact Key off again. | P53: what the key acts on beside a target. The row may name it only if it reels. Otherwise it shows the mouse and "Right-click the bobber", which works. Say what the key did. | Your report |
| FM1.10 | Move Fishing to a second page of the bar, then into a macro. If you use another bar addon or a gamepad, try those as well. Then take Fishing and every macro off your bars, leave Blizzard's main bar on the screen, `/reload`, and look within ten seconds, before you cast. Put them back. | P63, P58: the row never names a key that does not cast; in a macro it names none. On no bar it says "Fishing is in your Professions window" for ten seconds, and "Cast" from your first cast on. | Your report |
| FM1.11 | The look: probe 13 of [ui-style.md](design/ui-style.md) section 9, with Edit Mode. At its end, drag the row once more to where you want it. | Its art is there, no word is cut, it covers nothing, and it stays where you put it. | Your report; `settings.places` |
| FM1.12 | Switch "Fishing row" off in Options > AddOns > Azeroth Aquarium, fish one line, and switch it on again. | It is gone at once and comes back at once. The fish counts all the same. | Your report; `logs.catchLog` |
| FM1.13 | Load another fishing addon that casts or reels by its own key, such as Angleur, and do FM1.2 again. | The same, but the row names no key: "Cast", "Reel in at the splash" (with the sound or the effects off: "Reel in when the bobber dips"). The other addon works as before. | Your notes, against `logs.catchLog` |
| FM1.14 | Log out. The main session runs `make captures`. | The file holds schema 6, the row's place and all your fish, and `capture.errors` names none of the row's files. | `AzerothAquariumDB` |
