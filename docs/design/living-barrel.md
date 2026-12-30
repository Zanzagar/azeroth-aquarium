# Living Barrel (R1): the code contract

**Stub-verified, not merged into `main`, not deployed** (December 29, 2026, on `rung/r1-living-barrel`). Nothing here was seen in the
client. The gates are in [gdd.md](gdd.md) section 14, and the owner's trial after them is in the
[client checklist](../client-checklist.md#r1-trial-not-yet-only-after-its-gates). Built under
owner-forks.md#decided-overnight-build-2026-12-25.

The rules are gdd.md, keepers-path.md and ui-style.md; which file does what is in the [map](../agents/map.md#codebase). This file fixes names,
shapes and the small defaults no document gives (marked T, which means **DEFAULT (unconfirmed)**: tunable, provisional).

## 1. Account schema 5: new keys beside capture, export and settings

Every number here is whole, at least 0 and below 2^53 (gdd.md:732). A repair treats any other number as damaged.

```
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
             damaged = { { id = residentID or nil, r = the record as found, why = reason } } }
codex    = { species = { [speciesID] = { n = 0, live = 0, best = { w = 0, grade = 0, q = 0 }, grades = 0, sheens = 0,
             first = { map = 0, ts = 0, who = 0 }, paid = false, old = nil or { grades, sheens } } },
             pages = { [pageID] = { stars = 0, seen = { [speciesID] = bestGrade }, best = { [speciesID] = best weight } } },
             counts = {}, live = {},                 both { [itemID] = units } of each item that is no fish: section 7
             maps = { [mapID] = { n = 0, live = 0, lunkers = 0, plain = { n = 0, live = 0, lunkers = 0 } } } }
             maps: units of every kind by map. plain: the same three without the two seasonal fish. Section 7.
             grades and sheens are bit masks: grade g is 2^(g-1); Opaline 1, Gleam 2, Ghost 4. old: the bits seeded fish set.
             seen and best: live catches on that page. who: section 7.
logs     = { restock = {}, catchLog = {}, unknownIDs = {}, clock = {}, pedigree = {}, dropped = {} }    dropped: { [log] = rows lost to its cap }
settings gains verbosity = 1 (0: no reminder line), popups = true, keep = { mode = "rule" } ("rule" or "all": section 8), places = {}
settings.places = { [frame name of a UI/Kit window] = { point, relativePoint, x, y } }: the anchor to the screen where the player's last drag
             left it. x and y may be below 0.
             Account schema 6 (the Line Home's words) adds line = true (the fishing row is shown) and one name to places, AzerothAquariumLine.
             A schema 5 save is repaired on its way there as it was at schema 5.

resident = { item = speciesID, at = "brook" or "reserve", grade = 1..7, w = hundredths of a pound, q = 1..5,
             traits = Genetics.serialize's string, stage = 3, careSec = 0, fedUntil = playedSec, makeUntil = 0, acc = 0, flags = 0,
             origin = { map, ts, n, who, slot = nil or above 0 }, name = nil or string, iq = nil or a number }
             iq: the client's item quality, for an item Data/Catalog lacks
```

Grades: 1 Runt, 2 Slight, 3 Sound, 4 Hefty, 5 Prize, 6 Colossal, 7 Lunker. q: 1 Common to 5 Legendary.
acc: Glimmer made and not yet shed as a mote, in whole units: 3600000 make one Glimmer. A second adds floor(perHour * 1000 + 0.5).
floor: whole Glimmer shed and not yet taken, motes in flight included. half: 1 when a click in flight left an odd half, else 0.
flags: 1 bloated, 2 seeded, 4 a roll that pity forced. Add and test them with arithmetic; there is no bit library.
Lists are always in ascending id, so identity and order survive a purchase and a reload.

A log's row is one string, its values joined with ";". A value that is not there is empty, and an unknown map or time is 0. `item` is the ID
as caught, but the species in `pedigree`.

| Log | Row | Rows kept |
|---|---|---|
| `catchLog` | `n;ts;kind;item;grade;w;q;action;map` | 1,000 (K44) |
| `restock` | `n;ts;item;grade;w;q;map` | 500 (K44) |
| `unknownIDs` | `item;name;map;ts` | 300 (K44) |
| `pedigree` | `item;grade;w;q;n;releasedAt` | 2,000 (K44) |
| `clock` | `serverTime;played;Glimmer of wallet and floor;away, instance or run` | 200 (T) |

### Fishing and the first evening

[Decided on December 29](owner-forks.md#decided-first-evening-2026-12-29). Account schema 5 gains
`keeper.skills.fishing` when the first rank is known. Character schema 3 adds `credit = { feats = {} }`.
`credit.fishing` is the server day of the first real rank for that character, or 1 without a known day.
That reading raises the account best without paying. Each higher point after that pays 5 Keeper XP
through rank 300. If the account best is lost, establish a fresh baseline.
The character also remembers the best it has seen in `credit.fishingBest`. This can restore a lost
high rank as soon as that character returns, even inside an instance. Until then only the
available records can be used. Records lost from both saves cannot be recovered. No skill change starts
a fishing trip, adds to its catch totals or counts toward the first 20 fish.

Ticker asks at login and on SKILL_LINES_CHANGED. It waits through restrictions and instances and
checks again once a minute and at logout even after a valid answer. The probe still makes its own observations. Verify the
event timing, the reported rank and the first reading after a reload on the client (P10).

## 2. The catch result: one per unit, from ns.Game

```
{ kind, n, item, caught, name, bloated, unknown, home, map, ts,
  grade, w, q, score, parts = { { name, points }, ... }, sheen, lunker, forced = { prize =, sheen =, lunker =, legendary = } or nil,
  action = "display" | "reserve" | "restock" | "log",    "log" is a non-fish
  reason = "species" | "grade" | "sheen" | "rare" | "lunker" | "slot" | "all" | "full" | "repeat",
  wanted = the keep reason when reason is "full",
  id = the id of the resident, or nil,
  firsts = { species =, grade =, sheen = }, firstLive = whether it is the account's first live fish of its species, recorded before or not,
  paidSpecies = boolean, page = { id, from, to } or nil (stars before and after),
  glimmer = all Glimmer gained, purses included, xp = all XP gained, levels = { { level, purse, reward, rung }, ... } }
```

kind is ns.Classify's answer. A non-fish has no grade, w, q, score, parts, reason or id. unknown: Data/Catalog.lua lacks the item, or
Data/Species.lua a fish's row.
caught is the item as it came out of the water, for its icon: a Bloated fish's own ID, while item is its species. For all others
the two are the same.
reward here is ns.KeeperPath.line(level), everything the level brings. rung is nil when the first of it comes with R1 itself.
keeper.next.reward in the view is the short ns.KeeperPath.head(level).

First evening 1D gives 10 extra Keeper XP per live fish through fish 20 on the account.
Sum the live species counts after recording each unit. Junk and seeded history use none of the 20.

## 3. The view: ns.Game:View(serverTime), a plain copy the windows read

The sim has no clock of its own: Living passes the server time, and `released` lists only fish that can still come back.

```
{ chamber = { id = "brook", name = "Brookwater", frame, level, capacity }, display = { row, ... }, reserve = { slots =, rows = { row, ... }, offer },
  released = { { id, item, name, q, grade, w, left = seconds }, ... }, glimmer, floor = { glimmer, landed, cap, full },
  keeper = { level, xp, need, total, rank, capped, next = { level, reward, rung }, or nil when capped },
  rested = { centiHours, max = 800, active }, fishing, paused = nil or "away" | "instance" | "restricted", hungry = count,
  nextFrame = nil or { level, name, cost, keeper, capacity, can, why = "glimmer" | "keeper" }, courting = nil or { idA, idB }, live, fast }
row = { id, item, name, grade, w, q, score, parts, mood = "content" | "making" | "peckish" | "sulking", moodLeft = seconds, perHour,
  hardy, temperament, sheen, mark, carrier, style, lunker, bloated, seeded, unreadable, seasonal, at, origin = { map, ts, n, who, slot } }
```

`reserve.offer` is the next purchase `{ slots, step, cost, keeper, can, why }` or nil at the limit or for an
unknown tier. The Residents panel shows the offer from Keeper 5, using the new capacity as the purchase key.
A row of the Reserve has no mood or moodLeft, and its perHour is 0. A sulking fish has no moodLeft. An offer that can be bought has no why.
keeper.next.rung is nil when the first thing that level brings comes with R1 itself.
paused names the first that holds: an addon restriction, an instance, or an idle player ("away"). Idle is K301's absence, which fishing under
/afk is not, or an open Watch view. A dungeon is expected to keep a restriction on (docs/research/instance-signals.md section 1.1), so it reads
"restricted" there, as in a fight; UI/TankWindow.lua asks for the place itself.
floor.landed: what a sweep takes now, which is floor.glimmer without the motes still in flight.
seeded: from the old captures (flag 2). unreadable: nobody can read its traits any more, so those of the row are plain ones, and its
parts need not add up to q (section 7).
A card tells no hidden trait but two: Bounty, in its Glimmer an hour (gdd.md:300), and the carrier of a Mark, by "A glint at night"
(gdd.md:418). The row brings nothing of any other.

## 4. ns.Living (Adapters/Living.lua): the door to the sim for every window and every action. Call with a dot.

An action returns true, or nil and a short reason key. Two adapters go to ns.game beside it: `Adapters/Export.lua` reads the view and
`Adapters/Ticker.lua` writes logs.clock.

| Call | Besides true | Reason keys |
|---|---|---|
| `FeedAll()` | how many fish ate | "none" |
| `Sweep()` | the Glimmer | "none" |
| `Click(moteID)` | the Glimmer | "gone" |
| `Settle(isTold)`: nobody can see the water any more, so its motes land. isTold: LIVING_CHANGED is on its way already | | |
| `Buy()` | | "max", "keeper", "glimmer" |
| `BuyReserve(slots)` | | "max", "changed", "keeper", "glimmer" |
| `Move(id, where)`, where "brook" or "reserve" | | "gone", "there", "full" |
| `Swap(inID, outID)`: one of the Reserve for one of the tank | | "gone", "there" |
| `Release(id)` | | "gone" |
| `Undo(id)` | | "gone", "late", "full" |
| `Rename(id, text)`; an empty text takes the name away | | "keeper", "gone", "bad" |
| `SetFast(on)` | | |
| `NextDay()` | the day it is now | |

| Call | Returns |
|---|---|
| `View()` | section 3 |
| `CodexPage(pageID)`, `CodexSpecies()`, `CodexSummary()` | ns.Codex.pageView, speciesView and summary on the running game's codex |
| `Favor(speciesID or nil)` | ns.Pity.view's rows, for a tooltip |
| `Start()`, for Main.lua | whether the tank could be drawn |
| `Step(sec)`, `Pause(reason)`, `Cast()`, `SetDay(day)`, `Logout()`, for Adapters/Ticker.lua | true, but nothing for `Logout()` |

Undo with no free place anywhere returns nil, "full". No fish makes way for it (no eviction: gdd.md:313), and its row stays, so the player can
make room and undo until K60's 24 hours are over (gdd.md:239).
Windows read nothing of the game from ns.db: under a newer addon's save it holds that addon's shape. Only the settings are read there.

## 5. Bus events on ns.bus

| Event | When |
|---|---|
| `LIVING_CATCH(result)` | after the unit is saved, one per unit |
| `LIVING_LEVELS(levels)` | levels gained by a catch (then after its LIVING_CATCH) or by Feed all |
| `LIVING_MOTES(list)` | `{ { id, from = resident id, value }, ... }` shed this second |
| `LIVING_FISHING(on)` | "while fishing" (K46) began or lapsed, told at the next second of the played clock |
| `LIVING_REMINDER()` | the first fish turned hungry since none was |
| `LIVING_CHANGED()` | last of all: draw again, because anything the view shows has changed. It can come when nothing did. It does not come for the seconds that run down (moodLeft, and left of a released fish), so a window that shows those looks once a second. A mote that settles changes floor.landed. UI/Kit.lua sends it too, when the player changes a quality's colour |

## 6. Defaults no document gives (T)

This is every default that R1 added and no document gives. A number with a K-code has its document, and stands in `ns.K` or `ns.KP`
(`Data/Constants.lua`), but K301's in `Sim/Away.lua` and K113's targets in `tools/pacing.lua`. Older defaults stay in their own files, such as
`Data/Visuals.lua` (the 3D look) and `Adapters/Comm.lua` (addon messages). A new number goes into its file's table, which carries
`provisional = true`, and into this section.

### Rules

| Rule | Where |
|---|---|
| Seed facts: character "First-Last", item ID, server time, catch number, slot (0 when the event has none). While the client gives no last name the first one alone, and "?" without either | `Adapters/WoWEnv.lua` Env.characterName, `Adapters/Living.lua` onConfirmed, `Sim/CatchRoll.lua` CatchRoll.roll |
| After the Prize trial one more draw gives the place inside its band. That one number is the grade and the weight. A forced Prize splits with Colossal 3 to 1, as K13 does. A forced sheen splits as K49's copies do | `Sim/CatchRoll.lua` CatchRoll.roll |
| Every grade is rolled on K13's row for skill below 150 (gdd.md:192) | `Sim/CatchRoll.lua` gradeCuts |
| The first sheen is certain on the first fish at or after live catch 12. One may come earlier by itself, and then it was the first | `Sim/Pity.lua` Pity.trial |
| A forced Legendary is a Ghost: a Colossal one, or the Lunker it already is | `Sim/CatchRoll.lua` CatchRoll.roll |
| A Lunker pays Colossal's grade XP plus its 100, and resets the Prize counter | `Sim/Game.lua` gradeXP, `Sim/CatchRoll.lua` CatchRoll.roll |
| Home water: any map without a page, or a page that lists the species | `Data/Pages.lua` Pages.isHome |
| A non-fish catch pays 1 Glimmer and 3 XP, and 5 more Glimmer among the first ten catches, of which it is one. It counts for the all-residents half of Kinship | `Sim/Game.lua` catchOther, catchUnit |
| The first live catch of a species that was only seeded is kept as a first of its species. It is called "First for the Living Barrel", not "New species" | `Sim/Game.lua` catchFish, `Sim/Trip.lua`, `UI/CatchToast.lua` |
| Every fish may live in Brookwater until R6 adds salt water | `Sim/Aquarium.lua` Aquarium.add, which asks nothing |
| Feed all feeds only hungry fish. A click that feeds at least one pays 1 XP, up to K28's 10 a played hour | `Sim/Care.lua` Care.feed, Care.feedAll |
| A fish that enters the tank from the Reserve is a new arrival (fed for 20 played minutes). | `Sim/Care.lua` Care.arrive |
| Kinship and rested count only while fishing (K46). Epic auras add up, never on the fish that gives one. A hungry fish still gives its own, a seasonal one none (K7) | `Sim/Production.lua` Production.rates, Production.aura |
| A mote is worth its fish's own rate / 30, rounded down, from 1 to 5. What it does not pay stays in acc | `Sim/Motes.lua` Motes.value, Motes.shed |
| A mote is on the floor, and saved, from the second it is shed. For its first 8 played seconds it is also in flight, a chance to click it that is never saved, but only while the water that shows it is open: when the window closes or the Watch view opens it lands. Odd halves carry to the next click | `Sim/Motes.lua` Motes.fly, Motes.click, Motes.settle; `UI/MoteView.lua` |
| The floor cap is 4 hours at the own rates of the fish on display, rounded down, without mood or bonuses | `Sim/Motes.lua` Motes.cap |
| XP past level 10 is counted and shown, and pays nothing in R1 | `Sim/Keeper.lua` Keeper.add, `Data/KeeperPath.lua` r1Cap |
| fast runs the care clock at 20 times (pitches/living-tank.md:242), hours of care included, since R5's timed checks use it for growth (gdd.md:954-955). Production, rested hours and motes in flight stay at real speed | `Adapters/Living.lua` FAST, `Sim/Game.lua` step |
| Feeding while fast is on earns no XP, because K28's hour comes round 20 times as fast. It still counts in its hour | `Sim/Game.lua` Game:FeedAll |
| Accepted: a second under fast pays the real rate for the mood of that moment. K3's 15 minutes of making up take 45 seconds then, so a fish can earn a little more, once per sulk | `Sim/Game.lua` step |
| A fish released at an unknown server time (0) has its 24 hours from the first known one, in a pause and at the logout too | `Sim/Aquarium.lua` Aquarium.expire, `Adapters/Living.lua` expire |
| A fish's name is 1 to 24 bytes of whole UTF-8 characters, without control characters or "\|". A repair drops any other name | `Sim/Aquarium.lua` Aquarium.rename |
| `traits` is the engine's own 30-character string, not K16's 16 characters (gdd.md:195, gdd.md:749). A wire form can be derived later | `Sim/Genetics.lua` Genetics.serialize |
| The Codex counts 27 species: the 29 raw fish of the catalogue without the two seasonal ones, which stay outside every completion total (gdd.md:480) | `Sim/Codex.lua` Codex.speciesView |
| AAQ 1 keeps q as the item's quality: the catalogue's, else the saved iq, held to 0 to 5, and 1 when nobody knows it. The rolled tier is a new field, tier | `Adapters/Export.lua` resident |
| "Swap in?" lets the player pick who steps back. It is a trade, so a full Reserve does not stop it. A pick whose own words are no longer true asks again, with the present ones | `UI/ResidentCard.lua` askWhoStepsBack |
| With its price on the button one click on Buy buys. As a small picture it asks first | `UI/TankBar.lua` onBuy |
| The floor shows min(G, 40, max(5, ceil(40 * sqrt(G / max(cap, 1))))) glints, where G is floor.glimmer without what is still seen falling, and none for G = 0 | `UI/MoteView.lua` glintsFor |
| The trip summary opens left of the tank, else mid-screen, and shows Tide's Favor on its footer's tooltip. While it is open it tells of every catch: K48's one line every ten catches is for a text that comes by itself, and R1 has none. A loss told after fishing has stopped joins the trip that is over | `UI/TripSummary.lua` TripSummary.Show, TripSummary:OnAddonLoaded, `Sim/Trip.lua` Trip:Lost |
| A toast says what became of the fish at the catch ("Joined the tank"), which stays true if it is moved or released while the toast waits | `UI/CatchToast.lua` |

The other T rules are in section 7. Both full: the fish is restocked with its own line, which is no default any more but
[the owner's answer](owner-forks.md#decided-small-answers-2026-12-25) (section 8).

### Numbers and lookups, table by table

| Table | File | Holds |
|---|---|---|
| `Game.TUNABLE` | `Sim/Game.lua` | stackMax 100: a catch holds 1 to 100 units. Any other quantity counts as one |
| `CatchRoll.TUNABLE` | `Sim/CatchRoll.lua` | legendary: grade 6, sheen "Ghost" |
| `Codex.TUNABLE` | `Sim/Codex.lua` | lost: a species whose record is damaged beyond reading counts as caught once and paid |
| `Resident.TUNABLE` | `Sim/Resident.lua` | style: Placid drifter, Shoaling midwater, Curious surface, Flighty darter, Ornery lurker. otherStyle "midwater". plain: Curious, yield 1.0, for traits nobody can read |
| `Production.TUNABLE` | `Sim/Production.lua` | kinshipMax 100 |
| `Motes.TUNABLE` | `Sim/Motes.lua` | ownPerGlimmer 30, flightSec 8 |
| `Tank.TUNABLE` | `Sim/Tank.lua` | surface 0.95, floor 0.04, speed: peckish 0.6, sulking 0.25 |
| `Trip.TUNABLE` | `Sim/Trip.lua` | maxGroups 50 |
| `Aquarium.DEFAULTS` | `Sim/Aquarium.lua` | nameBytes 24 |
| `Log.DEFAULTS` | `Core/Log.lua` | clockRows 200 |
| `Genes.TUNABLE` | `Data/Genes.lua` | wild copy frequencies: growth, bounty, temperament, fertility, tempo, water |
| `Species.TUNABLE` | `Data/Species.lua` | skew 2, unknown: tier 1, 0.20 to 5.00 lb. fish: tier, weights and water of the 29 raw fish |
| `Pages.TUNABLE` | `Data/Pages.lua` | homeWithoutPage true |
| `Ticker.TUNABLE` | `Adapters/Ticker.lua` | longestStep 5: seconds one step can bring. After a login or a pause it is 1. dayEvery 60: seconds between two looks at the server's day, which goes on with the daily reset while the player stays online |
| `Export.TUNABLE` | `Adapters/Export.lua` | textBytes 48 |
| `Options.TUNABLE` | `UI/Options.lua` | mostModels 30 |
| `Popups.TUNABLE` | `UI/Popups.lua` | most 5, lookEvery 0.25, longestFrame 0.5, gameWindows: Blizzard's windows that a popup waits for |
| `Kit.TUNABLE` | `UI/Kit.lua` | coinBoxWidth 90, coinBoxInset 5, makingUpFace "peckish", daysFrom 48, dockGap 8 |
| `TankWindow.TUNABLE` | `UI/TankWindow.lua` | wellTop 78, fightLine false, makingUp "Peckish", glint 0.5, gradeStep: even steps from Runt to Colossal |
| `TankBar.TUNABLE` | `UI/TankBar.lua` | narrow 440, barWidth 150, track 19, gap 4, groupGap 8, countUp 0.5, buyRest 1, refreshEvery 1. full, small: the controls' widths. steps: what shrinks first. pictures: the small buttons' |
| `MoteView.TUNABLE` | `UI/MoteView.lua` | motes 60, moteSize 24, moteGrows 3, glints 40, glintEach 5, glintSize 14, pairSize 24, pairAlpha 0.6, refreshEvery 1 |
| `CatchToast.TUNABLE` | `UI/CatchToast.lua` | bottom 250 (or 12 above the fishing row, when that is higher and at its own place), textLeft 10, textWidth 180, textTop 5, lineGap 2 |
| `LevelBanner.TUNABLE` | `UI/LevelBanner.lua` | margin 10, gap 3, textWidth 398 |
| `TripSummary.TUNABLE` | `UI/TripSummary.lua` | margin 8, gap 6, textWidth 195, textTop 14, textGap 2, countInset 8, footerLines 3, footerHeight 55 |
| `ResidentCard.TUNABLE` | `UI/ResidentCard.lua` | footer 294, nameWidth 260, icon 96, margin 18, gutter 16, rowHeight 17, sumTop 14, traitsTop 52, glimmerTop 166, originTop 192, buttonTop 258, buttonGap 6, refreshEvery 1, buttonWidth: 104, 64, 80, 64 |
| `Roster.TUNABLE` | `UI/Roster.lua` | width 330, height 424, besideCard 200, left 10, right 20, top 26, bottom 6, headHeight 26, buyWidth 150, buyRest 1 s, rowHeight 48, iconLeft 4, icon 38, textLeft 46, textWidth 160, nameTop 10, nameTopOfThree 5, besideMiddle 48, moodTop 22, backTop 20, backWidth 84, refreshEvery 1. No document draws this list at all |
| `CodexWindow.TUNABLE` | `UI/CodexWindow.lua` | width 920, height 606, listPad 6, listTop 30, textLeft 12, nameTop 8, starsBottom 6, gap 3, margin 16, nameTopOnCard 25, under 8, cellWidth 163, cellHeight 57, nameGap 8, nameWidth 100, pageColumns 2, allColumns 4, allTop 44, seasonsGap 22 |
| `P.TUNABLE` | `tools/pacing.lua` | nextPageFromBaseEdge 1, livingSeeds 20, livingMaxHours 40, livingStart 1766600000, threeSpecies: 6291, 6317, 6361 |

## 7. What later rungs need from R1's save and rolls

A later rung cannot add these to what R1 has already saved, so they bind every change to it.

- **`seed`** is one number for the whole account, a whole number from 1 to 4294967295. Draws that only this account sees come
  from it: visitors, the stall, offers and orders (gdd.md:738). A catch roll never uses it. The new-install default and
  migration 4 to 5 are pure, so both hold 0. ns.Living.Start writes the seed in that same login, before anything draws:
  ns.Rolls.seedFrom("account", Env.serverTime(), Env.now() in whole milliseconds), or 1 if that gives 0 (T). Nothing changes it
  afterwards. Only a damaged one becomes 0 again, with a note, and is written anew. A read-only session writes none.
- **Server time** is Env.serverTime(): the server's whole seconds, or 0 when the client does not give them, and never the PC's own
  clock. 0 means unknown. It ends no fish's 24 hours, it sets no day (Living.SetDay is not called, so the last one stays), and it is
  written as it is into a catch's ts and into the seed facts, the account seed's included: there the milliseconds are enough. A jump
  forward of the server's own clock cannot be told from an absence, so it can end a released fish's 24 hours early.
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
  it is: R1 neither shows, feeds, counts nor moves it. No repair grants anything by itself, and none rebuilds what is gone
  from a schema 5 save, be it a table, a record or a mark: it reads as never there, so what nothing else in the save remembers
  can be earned again (the client writes the save whole, so such a gap is a change by hand). A lost table comes back empty, but
  `rested` with 0 hours, since the four starting hours are given once, and `counts.live` at the newest catch in the log.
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
    :2094). R1 writes this. It is Env.who(). Living reads it at login, because the client may hide it later, and passes it as
    ev.who beside ev.character; Codex.record takes it in `where`.
  - from 100000 up: kept for an anonymous number that each character would draw once into its own save. That is open with the
    owner, and nothing writes one.
  Two characters of one class and race share a `who`, so it narrows down whose fish it is and never proves it. The roll proves it:
  before a fish's facts go out with the present character's name, the client rolls them with that name itself, and sends them only
  if that gives this very fish. `who` itself stays in the save: no export line, message or log row carries it.
- **`pity`** counts whole misses in R1: a miss adds 1. From R2 a get-away counts half a miss, or 5/8 or 3/4 with a talent
  (gdd.md:194, keepers-path.md:207), so R2's migration multiplies every counter by 8, once. firstSheen is a mark, not a counter.

## 8. The Keep modes

settings.keep.mode is "rule" (the default) or "all". A saved mode it does not know reads as "rule" and is left as it is. "Ask me" is dropped, and
no catch ever waits: with the tank and the Reserve full, a fish worth keeping is let go, with a line of its own
([the owner](owner-forks.md#decided-small-answers-2026-12-25)). So R1 saves no list of waiting fish. ns.KeepRule.decide chooses, and
ns.KeepRule.whenFull is the case where both are full.

Under the [December 29 rule](owner-forks.md#decided-first-evening-2026-12-29) a first Runt, Slight or Sound
still counts in the Codex and can fill a tank slot. In the Reserve it needs another reason to stay, such as
a new species, first live catch of a seeded species, new sheen or Rare quality. A first Hefty or larger grade
still qualifies by itself. Keep everything is unchanged. K24 sells ten places at a time from Keeper 5
in Residents, for 1,400, 4,200, 11,200, 22,400 and 42,000 Glimmer, ending at 60.

## 9. What R1 leaves out, and what brings it

| Left out | Comes with |
|---|---|
| The Line Home, our own fishing screen ([design](fishing-moment.md), [decided](owner-forks.md#decided-line-home-2026-12-25)) | right after R1 |
| What Fishing 150, 225 and 300 change in K13's grades | R2 |
| Decor for a page's second star (K12), which pays Glimmer and XP alone | R2 (gdd.md:640) |
| Rested accrual (K31): the four starting hours are all there are | R2 |
| The Codex's search and pager (ui-style.md:237), and pages beyond the seven starter ones | R2, with those pages |
| A home for what is no fish: it is counted and logged | R2 |
| "See in 3D" on the card (ui-style.md section 3) | R4 |
| Pair: the card's button is there and says "Spawning arrives with R5" | R5 |
| Chamber tabs (ui-style.md section 4), with the other chambers | R6 |
| The "Aquarium scale" slider and the minimap button (ui-style.md:338-339) | no rung named yet |
| Locales: every text is English and stands in its own file (ui-style.md:557) | no rung named yet |

gdd.md:923 has the rest of the list.

## 10. The pace, as the engine plays it today

Measured by `tools/pacing.lua --r1`: 20 players a column who never stop fishing, sweep each minute, feed at once and buy frames as soon as they can. For this baseline they gain no Fishing points and buy no Reserve places. C is
catches an hour, and every catch is a fish that the page asks for. The last column is a made-up page with three species, each as likely as the
others; no starter page asks for more than one. Medians, but averages for the first Epic or better. **Bold** misses its target, with the players
who met it. The whole table is `fixtures/pacing/r1.txt`. After a change to the engine or the constants `--r1 --check` compares it: the
[map](../agents/map.md#checks-and-what-green-looks-like-2026-12-26) has the command.

| Target | C = 30 | C = 40 | C = 80 | C = 120 | C = 40, three species |
|---|---|---|---|---|---|
| Banded Cask within 30 min at C = 30, 25 min at C = 40 (K69) | 18.0 min | 14.2 min | 6.8 min (no target) | 5.0 min (no target) | 10.5 min |
| First sheen by catch 12 (K15) | catch 12 | catch 12 | catch 12 | catch 12 | catch 12 |
| First Epic or better within 7 h on average (K69) | 2.7 h | 3.1 h | 1.5 h | 0.8 h | 2.2 h |
| Keeper 2 by catch 1 (K113) | catch 1 | catch 1 | catch 1 | catch 1 | **catch 2** (0 of 20) |
| Keeper 5 within 40 min at C = 30, 30 min at C = 40 (K113) | **45.0 min** (3 of 20) | **34.5 min** (1 of 20) | 17.2 min (no target) | 12.0 min (no target) | **24.0 min** (14 of 20) |
| Keeper 6 within 2 h (K113) | **141.0 min** (8 of 20) | 106.5 min | 53.2 min | 35.0 min | 79.5 min |
| Keeper 10 within 6 h (K69) | **11.5 h** (0 of 20) | **8.8 h** (0 of 20) | 4.4 h | 2.9 h | **7.8 h** (0 of 20) |

- At 40 fish an hour, the ten free Reserve places fill at catch 203 with one species and 99 with three.
- A separate trial of the same 20 seeds at 40 an hour in Elwynn starts at Fishing 1 and grants one point
  every two fish. Keeper 5 arrives at a median 27 minutes (18 to 27). The client gain rate is still unknown.
- The Keeper targets include later sources of XP such as orders, further pages and Feats (keepers-path.md:78).

### 10.1. The first session, minute by minute

One fresh install in `tests/test_living_session.lua` with 40 fish per hour in Elwynn, a constant Fishing
rank and a reload after catch 8. Section 10 gives the spread across players. These are simulated times.

| Minute | What happens |
|---|---|
| 0 | `/aquarium` opens an empty Rain Barrel, 0/4. The Banded Cask costs 300 Glimmer. |
| 1.5 | The first Smallfish opens the page, earns 93 XP and 103 Glimmer and brings Keeper 2. Fish can be named. |
| 2.9 | The first mote falls. A click in flight pays half as much again. Landed motes wait for Sweep. |
| 3 | A Hefty fish earns the second star and brings Keeper 3. |
| 6 | Catch 4 fills the barrel. |
| 7.5 | The first ordinary repeat goes back to the water for 1 extra Glimmer and 1 extra XP. |
| 10.5 | The first Runt enters the Codex and goes back to the water. |
| 15 | The first Prize takes a Reserve place. Keeper 4 brings the Glass Tank into reach after the Cask. |
| 15.2 | Buy lights up. One click buys the Banded Cask, now 4/6. |
| 18 | Catch 12 has the first sheen. The Cask is full, 6/6. |
| 21.6 | The chat reminds the player to feed the fish. |

- On a migrated save a first live Hefty fish can go straight back to the water, because a recorded one counts as the first (K70, gdd.md:249). It
  still earns the second star. The first live fish of a species stays all the same, while there is room.

## 11. Rung 2 — Keeper's Path

This is the contract for the wiring on the development branch. Listing a module in the TOC reserves its name.
The save changes and actions below arrive in later steps. Until the migration can pay every purse owed for saved
XP, `KeeperPath.cap()` stays at 10. `KeeperPath.shipped` controls which rewards name a future rung.

### Account schema 7 and character schema 3

The account builds on the Line Home's schema 6. Section 1 still applies except where a field changes here.

| Account table | Additions and changes |
|---|---|
| `clock` | `serverWeek = 0`, `lastResting = true` or absent. `Clock.week(c)` adds `floor(c.dayOffset / 7)` to the server week. |
| `keeper` | `talents = {}`, `respecFeeAt = 0`, `offers = {}`, `bank = 0`, `bankWeek` and `once` from `Bank.newState()`. Optional title key `title`. |
| `keeper.skills` | Account best `fishing` and `cooking` ranks. Each is absent until a first answer. |
| `keeper.free` | `respec = 0` and `stall = {}`. Each entry in the latter is the maximum Glimmer price of one free item. |
| `pity` | Misses in eighths. Multiply old counters by eight once. Leave the `firstSheen` mark alone. |
| `rested` | `gain` from 0 to 287, absent until the first gain. |
| `aquarium` | `decor = {}` and `companions = Companions.newState()`. |
| `aquarium.chambers.brook` | `part` in twentieths of a Glimmer (0–19) replaces `half`. No `decor` until the first piece. Its `x` and `y` are thousandths of water width and height from the lower left, with `layer = 0`. |
| `codex` | `finds`, `coins` and `trophies` from `Collections.newState()`. Add `pages[id].n` and `.opt` only when needed. |
| `orders`, `stall`, `feats` | Each engine's `newState()`. In `feats.earned[id]`, `d` is the server day, `r = true` marks prior credit and `s = true` marks a seeded catch. Store no character name. |
| `food` | `Pantry.newState()` plus `dishes = 0`, the lifetime count of fish dishes cooked. |
| `settings` | `feats = "all"` (also `"milestones"` or `"off"`), `goals = false` for the pinned list. Add `AzerothAquariumPath`, `AzerothAquariumSupply` and `AzerothAquariumGoals` to `places`. |

The character holds `credit = { feats = {} }`. A mark is the server day, or 1 if unknown. Absence means no answer yet.

| Character marks | Only writer | When |
|---|---|---|
| `credit.fishing`, `credit.cooking` | `Living.Skills` | First known rank of each skill for this character. |
| `credit.feats.fishing`, `.cooking`, `.title` | `Credit` | After judging prior Feats for that source. |

### Results and views

| Record | Extra fields |
|---|---|
| Catch | `banked` is part of `xp`. Optional `collection = { kind, first, piece, display }`, `plaque = true` for a new Lunker plaque and `mark` for a pair's mark name. |
| Catch progress | `optional = { species, ... }`, optional species `discovered`, optional decor ID `pagePiece`, newly finished `orders = { { cadence, index, t }, ... }`, `feats` as IDs and `milestones` as one-based indices into `ns.KP.K205.points`. |
| View | `keeper.points` unspent, `keeper.waiting` levels with open offers, `keeper.bank`, `keeper.title`. |
| View of the tank | `companions = { slots, owned, slotted }`, `food = { id, left, stock }`, `decor = { { index, id, icon, x, y }, ... }`. |

### Living and the bus

All windows read copies through `ns.Living`. Actions return true, or nil and a reason. As in section 4, write only
to the game being played, including the temporary copy under a newer save.

| Purpose | Calls on Living |
|---|---|
| Read | `Ledger()`, `Path()`, `Titles()`, `Collections()`, `StarPays(pageID)`, `Orders()`, `Talents()`, `Supply()`, `Stall()`, `Decor()`, `Feats()`, `Goals()` |
| Progress | `ClaimOffer(level, kind)`, `Wear(key or nil)`, `ClaimOrder(cadence, index)`, `Learn(build)`, `Respec(useFree)` |
| Tank | `Join(id)`, `Slot(id or nil)`, `Serve(foodID, useFree)`, `BuyDecor(id, useFree)`, `Place(id)`, `Take(index)` |
| Tracking | `PinFeat(id)`, `PinGoals(on)`, `Seen(what)` |
| Adapters | `Login(now, day, week)`, `Look(day, week)` once a minute, `NewDay(day, week)`, `Rest(seconds)`, `Skills(read)`, `Dish()`, `Looted(item)`, `GotAway(map)` |

| Event | When |
|---|---|
| `LIVING_LEDGER()` | Once at login and again only for late credit. |
| `LIVING_ORDERS(list)` | Orders just finished. |
| `LIVING_FEATS({ ids, milestones, retro, login })` | Newly earned Feats and the same milestone indices as above. Set `login` for those met at login. |
| `LIVING_LEVELS` | Can follow any action. |
