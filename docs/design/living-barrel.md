# Living Barrel (R1): the code contract

Built on a branch under owner-forks.md#decided-overnight-build-2026-12-25. Stub-verified. The rules are gdd.md, keepers-path.md and
ui-style.md; this file fixes only names, shapes and the small defaults no document gives (marked T, which means **DEFAULT (unconfirmed)**: tunable, provisional).

## 1. Account schema 5: new keys beside capture, export and settings

Every number here is whole, at least 0 and below 2^53 (gdd.md:732). A repair treats any other number as damaged.

seed     = 0                                         the account seed. 0 only until the first login writes it, once: section 7
clock    = { played = 0, serverDay = 0, dayOffset = 0, lastLogout = 0, fastSec = 0 }
           played: played seconds. fishedAt: played second of the last Fishing cast or catch; absent means never.
           fastSec: played seconds that only /aquarium fast added. dayOffset: days that only /aquarium day added.
wallet   = { glimmer = 0 }
keeper   = { level = 1, xp = 0, total = 0 }          xp: into the present level. total: lifetime.
counts   = { live = 0, feedHour = 0, feedXP = 0 }    live: confirmed units since R1 began, every kind. It is the account catch number.
           feedHour: the played hour (played / 3600, rounded down) that feedXP counts in, for K28's 10 XP an hour.
pity     = {}                                        misses: ["prize:<speciesID>"], sheen, lunker, legendary. firstSheen = 1 once a live fish showed one.
rested   = { centiHours = 400, sec = 0 }             sec: 0 to 35, the played seconds already used of the present centi-hour.
kinship  = {}                                        { { at = playedSec, item = speciesID, or 0 for a non-fish }, ... }, oldest first
aquarium = { nextId = 1, chambers = { brook = { level = 1, floor = 0, half = 0 } }, residents = { [id] = resident },
             reserve = { slots = 10 }, released = { { id = residentID, r = resident, at = serverTime } },
             waiting = { { id, r = resident, at = serverTime of the catch, wanted = nil or a keep reason } },    section 8
             damaged = { { id = residentID or nil, r = the record as found, why = reason } } }
codex    = { species = { [speciesID] = { n = 0, live = 0, best = { w = 0, grade = 0, q = 0 }, grades = 0, sheens = 0,
             first = { map = 0, ts = 0, who = 0 }, paid = false, old = nil or { grades, sheens } } },
             pages = { [pageID] = { stars = 0, seen = { [speciesID] = bestGrade }, best = { [speciesID] = best weight } } },
             counts = {}, live = {},                 both { [itemID] = units } of each item that is no fish: section 7
             maps = { [mapID] = { n = 0, live = 0, lunkers = 0, plain = { n = 0, live = 0, lunkers = 0 } } } }
             maps: units of every kind by map. plain: the same three without the two seasonal fish. Section 7.
             grades and sheens are bit masks: grade g is 2^(g-1); Opaline 1, Gleam 2, Ghost 4. old: the bits seeded fish set.
             seen and best: live catches on that page. who: section 7.
logs     = { restock = {}, catchLog = {}, unknownIDs = {}, clock = {}, pedigree = {}, dropped = {} }    rows are strings joined with ";"
settings gains verbosity = 1 (0: no reminder line), popups = true, keep = { mode = "rule" } ("rule", "all" or "ask": section 8)

resident = { item = speciesID, at = "brook" or "reserve" ("waiting" in aquarium.waiting), grade = 1..7, w = hundredths of a pound, q = 1..5,
             traits = Genetics.serialize's string, stage = 3, careSec = 0, fedUntil = playedSec, makeUntil = 0, acc = 0, flags = 0,
             origin = { map, ts, n, who, slot = nil or above 0 }, name = nil or string, iq = nil or the client's item quality for an item Data/Catalog lacks }
Grades: 1 Runt, 2 Slight, 3 Sound, 4 Hefty, 5 Prize, 6 Colossal, 7 Lunker. q: 1 Common to 5 Legendary.
acc: Glimmer made and not yet shed as a mote, in whole units: 3600000 make one Glimmer. A second adds floor(perHour * 1000 + 0.5).
floor: whole Glimmer shed and not yet taken, motes in flight included. half: 1 when a click in flight left an odd half, else 0.
flags: 1 bloated, 2 seeded, 4 a roll that pity forced. Add and test them with arithmetic; there is no bit library.
Lists are always in ascending id, so identity and order survive a purchase and a reload. Only `waiting` keeps its own order, oldest first.

## 2. The catch result: one per unit, from ns.Game

{ kind, n, item, name, bloated, unknown, home, map, ts,
  grade, w, q, score, parts = { { name, points }, ... }, sheen, lunker, forced = { prize =, sheen =, lunker =, legendary = } or nil,
  action = "display" | "reserve" | "restock" | "wait" | "log",    "wait": section 8. "log" is a non-fish
  reason = "species" | "grade" | "sheen" | "rare" | "lunker" | "slot" | "all" | "full" | "repeat",
  wanted = the keep reason when reason is "full",
  id = the id of the resident or the waiting fish, or nil,
  letGo = nil or the answer record of the waiting fish that this catch sent back (section 8); its pay is not in this record's own,
  firsts = { species =, grade =, sheen = }, paidSpecies = boolean, page = { id, from, to } or nil (stars before and after),
  glimmer = all Glimmer gained, purses included, xp = all XP gained, levels = { { level, purse, reward, rung }, ... } }
reward here is ns.KeeperPath.line(level), everything the level brings. keeper.next.reward in the view is the short ns.KeeperPath.head(level).

## 3. The view: ns.Game:View(serverTime), a plain copy the windows read

The sim has no clock of its own: Living passes the server time, and `released` lists only fish that can still come back.

{ chamber = { id = "brook", name = "Brookwater", frame, level, capacity }, display = { row, ... }, reserve = { slots =, rows = { row, ... } },
  released = { { id, item, q, grade, w, left = seconds }, ... }, waiting = { max = 5, rows = { row, ... } }, glimmer, floor = { glimmer, cap, full },
  keeper = { level, xp, need, total, capped, next = { level, reward, rung }, or nil when capped },
  rested = { centiHours, max = 800, active }, fishing, paused = nil or "away" | "instance" | "restricted", hungry = count,
  nextFrame = nil or { level, name, cost, keeper, capacity, can, why = "glimmer" | "keeper" }, courting = nil or { idA, idB }, live, fast }
row = { id, item, name, grade, w, q, score, parts, mood = "content" | "making" | "peckish" | "sulking", moodLeft = seconds, perHour,
  hardy, temperament, sheen, mark, carrier, style, lunker, bloated, seasonal, at, origin }
A waiting row also has caught = serverTime and wanted. It rests, as a Reserve row does.

## 4. ns.Living (Adapters/Living.lua): the only door from the client to the sim. Call with a dot.

Start() View() CodexPage(pageID) CodexSpecies() CodexSummary() Step(sec) Pause(reason) Cast() SetDay(day) FeedAll() Sweep() Click(moteID) Buy() Move(id, where) Swap(inID, outID)
Release(id) Undo(id) Answer(id, "keep" or "release") Rename(id, text) Favor(speciesID or nil) SetFast(on) NextDay() Logout()
An action returns true, or nil and a short reason key.
Undo with no free place anywhere returns nil, "full". No fish makes way for it (no eviction: gdd.md:313), and its row stays, so the player can make room and undo until K60's 24 hours are over (gdd.md:239).
The Codex calls return ns.Codex.pageView, speciesView and summary on the running game's codex. Windows never read ns.db: under a newer addon's save it holds that addon's shape.

## 5. Bus events on ns.bus

LIVING_CATCH(result)      after the unit is saved, one per unit
LIVING_CHANGED()          anything the view shows has changed
LIVING_ANSWER(answer)     a waiting fish was kept or let go, one per fish: section 8. For a result's letGo, after that LIVING_CATCH
LIVING_LEVELS(levels)     levels gained by a catch (then after its LIVING_CATCH), by a fish let go (after its LIVING_ANSWER) or by Feed all
LIVING_MOTES(list)        { { id, from = resident id, value }, ... } shed this second
LIVING_FISHING(on)        "while fishing" (K46) began or lapsed
LIVING_REMINDER()         the first fish turned hungry since none was

## 6. Defaults no document gives (T)

- Seed facts: character "First-Last", item ID, server time, catch number, slot (0 when the event has none).
- A grade and its weight come from one draw. A forced Prize splits with Colossal 3 to 1, as K13 does. A forced sheen splits as K49's copies do.
- The first sheen is certain on the first fish at or after live catch 12. A forced Legendary is a Ghost: a Colossal one, or the Lunker it already is.
- Home water: any map without a page, or a page that lists the species.
- A non-fish catch pays 1 Glimmer and 3 XP, uses up a first-ten bonus and counts for the all-residents half of Kinship.
- A Lunker pays Colossal's grade XP plus its 100, and resets the Prize counter.
- The first live catch of a species that was only seeded is kept as a first of its species.
- Feed all feeds only hungry fish. A click that feeds at least one pays 1 XP.
- Kinship and rested count only while fishing (K46). Epic auras add up, never on the fish that gives one.
- A mote is worth its fish's own rate / 30, rounded down, from 1 to 5. What it does not pay stays in acc. It is on the floor, and saved, from the second it is shed; for its first 8 seconds it is also in flight, a chance to click it that is never saved. Odd halves carry to the next click.
- The floor cap is 4 hours at every resident's own rate, without mood or bonuses.
- A fish that enters the tank from the Reserve is a new arrival (fed for 20 played minutes).
- XP past level 10 is counted and shown, and pays nothing in R1.
- Both full: the fish is restocked with its own line (KeepRule.whenFull). The owner is asked; that function is the one place to change. In "ask" this fish waits like every other restock (section 8).
- The waiting list holds 5 fish.
- Every fish may live in Brookwater until R6 adds salt water.
- fast runs the care clock at 20 times (pitches/living-tank.md:242), hours of care included, since R5's timed checks use it for growth (gdd.md:954-955). Production, rested hours and motes in flight stay at real speed.
- `traits` is the engine's own 30-character string, not K16's 16 characters (gdd.md:195, gdd.md:749). A wire form can be derived later.
- A fish's name is 1 to 24 bytes of whole UTF-8 characters, without control characters or "|". A repair drops any other name.
- Every grade is rolled on K13's row for skill below 150 (gdd.md:192). What skill 150, 225 and 300 change waits until R2 reads the skill.
- The Codex counts 27 species: the 29 raw fish of the catalogue without the two seasonal ones, which stay outside every completion total (gdd.md:480).
- AAQ 1 keeps q as the item's quality. The rolled tier is a new field, tier.

## 7. What later rungs need from R1's save and rolls

These bind R1's slices: a later rung cannot add them to what R1 has already saved.

- **`seed`** is one number for the whole account, a whole number from 1 to 4294967295. Draws that only this account sees come
  from it: visitors, the stall, offers and orders (gdd.md:738). A catch roll never uses it. The new-install default and
  migration 4 to 5 are pure, so both hold 0. ns.Living.Start writes the seed in that same login, before anything draws:
  ns.Rolls.seedFrom("account", Env.serverTime(), Env.now() in whole milliseconds), or 1 if that gives 0 (T; the slice
  ground:client-seam adds Env.serverTime). Nothing changes it afterwards. Only a damaged one becomes 0 again, with a note, and
  is written anew. A read-only session writes none.
- **`codex.counts[itemID]`** goes up by one for each unit that is no fish (action "log"), through
  ns.Codex.count(codex, itemID, where, live), where and live as in ns.Codex.record. It has no cap: logs.catchLog keeps only the
  newest 1,000 rows (K44, gdd.md:223). A unit without an item ID, such as money, is not counted. Migration 4 to 5 counts the old
  captures' units too, with live = false, because K70 lets history fill the Codex's counts (gdd.md:249). `codex.live[itemID]`
  counts only the live ones, and only it may ever pay, so a lost or damaged one never turns history into rewards.
- **`codex.maps[mapID]`** counts the units caught on each map, through Codex.record and Codex.count alike (T): n all of them,
  live the live ones, lunkers the Lunkers. `plain` holds the same three without Raw Winter Squid 13755 and Raw Summer Bass
  13756, because seasonal fish never advance a scoring feat (feats.md:100); every other unit goes into both. R1 has only the
  starter pages. R2 gives other maps a page and asks what was caught there: the Classic-only rows after 150 catches (K61,
  gdd.md:240) and the feats for pages fished (feats.md:111-117). A catch without a map ID is not counted here.
- **ns.Resident.check(r)** accepts what later rungs save: "nursery" or any chamber's id in `at`, stages 1 and 2, flag values
  above 4, and fields it does not know. It refuses only what cannot be a fish at all: r is no table, or one of these is missing
  or impossible: item (above 0), grade (1 to 7), w (above 0), q (1 to 5), stage (1 to 3), traits (a string). Aquarium.repair
  sets a refused record aside in `damaged`. A traits string that cannot be read does not refuse the fish, which was really
  caught: ns.Resident.facts gives it plain traits and unreadable = true, and the string stays as found.
- **ns.Aquarium.repair** mends everything else where it stands, with a note, and the fish stays (T): a damaged careSec, fedUntil,
  makeUntil, acc or flags becomes 0; damaged flags also set origin.who to 0, because the lost Bloated flag decides which item
  was caught, so nobody can roll that fish again; `at` becomes "reserve" unless it is a non-empty string; a damaged origin becomes
  { map = 0, ts = 0, n = 0, who = 0 }; a damaged name or iq is dropped. A fish in a place R1 does not have keeps its record as
  it is: R1 neither shows, feeds, counts nor moves it. No repair grants anything: a table lost from a schema 5 save comes back
  empty, and `rested` with 0 hours, since the four starting hours are given once.
- **ns.Codex.repair** keeps a page's stars from 0 to 3 (R1 gives at most 2), and every field it does not know in the codex, a
  species and a page.
- **ns.CatchRoll.roll(facts, pity, alter)**, facts = { character, item, time, n, slot, map }, item being the ID as caught.
  - Another client can recompute a roll from its facts alone (gdd.md:264, gdd.md:605). Without `pity` every chance is the
    natural one, a Lunker's in home water included; nothing is forced and no counter moves. So a roll whose `forced` is nil, and
    which had no `alter`, comes out the same field for field under the same Rolls.VERSION and the same tables, its weight
    within one hundredth of a pound (Sim/Rolls.lua:35-37).
  - A live unit's n is counts.live as it counts that unit. Of the fish seeded from old captures only the first four, which
    become residents (K70), are rolled, and without `pity`, so one can be a Lunker. The rest only count (species n, first, maps).
    The captures hold neither character nor catch number, so the four's facts are (T): character "", time the row's ts if that
    is a sound number (section 1), else 0, n the row's place in the list, slot the unit's place in its stack, from 1.
    Their origin has the same time as ts, n = 0 and who = 0, and flag 2 says that nobody can check them.
  - `alter(genome, seed)` is optional and returns the genome to go on with. It runs once, after the wild genome is drawn and
    before the sheen, quality and Legendary steps, and takes no draw from the roll's own streams. seed is the roll's. R1 passes
    none; R8's echo will (gdd.md:224).
  - A saved fish keeps its facts: the caught ID follows from item and the bloated flag; origin holds map, ts, n and the slot
    when it is not 0. The character's name is never saved.
- **`who`**, in a resident's origin and in the Codex's first, tells characters apart without naming one. It is never a name, nor
  anything worked out from a name: a hash of a name can be guessed back. It is one whole number (T):
  - 0: unknown, as for every seeded fish, or when the client gives no plain class or race ID.
  - below 100000: class ID x 1000 + race ID, the third values of UnitClass and UnitRace (ForeverAPI docs/systems/Unit.md:781,
    :2094). R1 writes this. ground:client-seam adds it as Env.who(). Living reads it at login, because the client may hide it
    later, and passes it as ev.who beside ev.character; Codex.record takes it in `where`.
  - from 100000 up: kept for an anonymous number that each character would draw once into its own save. The owner is asked; until
    he agrees nothing writes one.
  Two characters of one class and race share a `who`, so it narrows down whose fish it is and never proves it. The roll proves it:
  before a fish's facts go out with the present character's name, the client rolls them with that name itself, and sends them only
  if that gives this very fish. `who` itself stays in the save: no export line, message or log row carries it.
- **`pity`** counts whole misses in R1: a miss adds 1. From R2 a get-away counts half a miss, or 5/8 or 3/4 with a talent
  (gdd.md:194, keepers-path.md:207), so R2's migration multiplies every counter by 8, once. firstSheen is a mark, not a counter.

## 8. "Ask me": the waiting list

The option "Ask me" is in R1 (gdd.md:281, gdd.md:714) and is off by default. "rule" and "all" still decide at once and hold nothing.
A list is the one exception to "no holding area for catches" (gdd.md:870), a line the owner confirmed with the rest of that table, so
it is (T) as a whole: ask him before R1 is merged. It never uses the word "bucket" (owner-forks.md#decided-ground-rules-2026-12-01).

- **What waits.** ns.KeepRule.decide(fish, free, mode) runs the rule first. What the rule keeps is kept at once, as always. In
  "ask" every "restock" becomes "wait": an ordinary repeat (`wanted` nil), and a fish worth keeping that found both places full,
  for which ns.KeepRule.whenFull says "restock" until the owner answers (`wanted` its keep reason). Otherwise a Rare would leave
  at once while a Common waits. If he chooses the list for that case, whenFull returns "wait" and this same list serves every
  mode.
- **What a waiting fish is.** A catch like any other: at the catch it is in the Codex, the counts, Kinship, pity and
  logs.catchLog (action "wait"), and all its catch pay is given. Only the restock's own 1 Glimmer and 1 XP (K11, K28) wait with
  it. It takes no place, needs nothing and makes nothing, and is in neither the drawn tank nor the AAQ 1 line. It is not owned
  until it is kept (gdd.md:279), so letting it go is no Release: no confirmation, no 24 hours to undo, no pedigree stub.
- **The calls.** An id comes from aquarium.nextId when the fish starts to wait, and stays its own when it is kept.
  - ns.Aquarium.wait(aq, resident, at, wanted) -> id, out. out is the oldest row when 5 were waiting already, taken off the
    list, else nil.
  - ns.Aquarium.answer(aq, id, "keep" or "release") -> row, where; or nil and "gone", "full" or "bad" (another word).
  - game:Answer(id, "keep" or "release") -> an answer record, or nil and that reason. ns.Living.Answer calls it.
  - "keep": a free display place, as a new arrival, else a free Reserve place. With neither it is refused, "full", and goes on
    waiting.
  - "release": the row leaves, and the restock's 1 Glimmer, 1 XP and row in logs.restock follow in the same step. A second
    answer finds "gone", so it is paid once.
  - An answer record is { id, item, grade, w, q, sheen, lunker, map, ts, action = "display" | "reserve" | "restock", wanted,
    glimmer, xp, levels }, the last three as in section 2. A kept fish has 0, 0 and no levels.
- **A sixth fish** lets the oldest go exactly as "release" does, in the step that saves the catch and after that catch's own
  pay. The catch result carries it as letGo. Each unit of a stack is a catch of its own.
- **What the player sees.** Nothing pops up: no dialog, toast, sound or chat line asks. The tank window lists the waiting fish
  from the view, with "Keep" and "Let go" on each. The trip summary gives a fish let go its usual line, "Restocked", or "No
  room: restocked" when `wanted` is set. An answer adds its line and its pay to the trip on view, but is no catch and starts no
  trip. A catch that earns a toast by itself (gdd.md:280) still gets it; it says that the fish is waiting, and a click on it
  opens the tank window.
- **Reload.** The rows are in the account save from the step of the catch, whole, and come back with the same ids in the same
  order. No clock runs on them: neither played time, a logout, a new day nor another character lets one go.
- **A switch of mode** counts from the next catch. Fish that wait already stay, are shown, and can be answered in every mode.
  The switch answers nothing, and without new rows nothing is pushed out. Any other saved mode reads as "rule".
- **Damage** (ns.Aquarium.repair, with notes). A `waiting` that is no table becomes empty. A row that is no table, or whose fish
  ns.Resident.check refuses, goes to `damaged` and pays nothing. Every other row stays in its place, and its fish is mended as a
  resident is (section 7), with `at` always "waiting". An unsound time becomes origin.ts, an unknown `wanted` is dropped, holes
  in the list are closed. A missing id, or one that something else already has, is replaced from nextId, which is kept above
  every waiting id too. More than 5 rows all stay: a repair lets no fish go, and each new one still sends only the oldest away.
