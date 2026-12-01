# Feats: achievements and the milestone ladder

Date: 2026-12-01 · Status: design addendum replacing GDD Tidemarks (§6.6, K39, K58), under docs/design/brief.md#decided-lean-ups-2026-12-01

## How to read

- **The ask.** The owner, verbatim: "Can we design more point milestones? You can design as many as are meaningful and if the amount of feats needs to be adjusted sticking to tehe same design tenets so be it use your best judgment to make this the most fun". Earlier: "I dont want anything to be bloated or feel mobile game-y but I want progression to feel robust and exciting". The ask is a quote, not a decision.
- **Status of every line.** Owner decisions are cited by anchor. Everything else is **DEFAULT (unconfirmed)**, so no `Decided:` trailer may point at it (`docs/design/README.md`). This file adds no anchors. Every number is provisional, and every pacing figure is inferred from a throwaway model (§4).
- **Inputs.** The purist pitch (P), the collector pitch (C) and the judge's verdict (J): `docs/design/feats/purist.md`, `collector.md` and `judge.md`. This file builds the judge's merge: the purist's rules with the collector's rhythm and rewards (J §3-§6).
- **Citations.** `name.md:N` is `docs/research/name.md` line N. GDD, KP, DS and UIS are `docs/design/gdd.md`, `keepers-path.md`, `depths-and-shores.md` and `ui-style.md`. K1-K70 are the GDD's, K71-K93 DS's, K101-K115 KP's, and K201-K213 this file's (§11). P1-P32 are the GDD's and DS's probes.
- **IDs.** Every ID appears at a cited research line. Anything else says "ID TBD from <source>" or "needs client probe".
- **Marks.** ↺ means retroactive (credited at first login). ◇ means outside the reachable base: the feat scores, but no rung's pacing assumes it.

## Summary

- **One list, one number, one ladder.** The Tidemark deeds fold into one WoW-style Feats list. It pays unspendable points in WoW's denominations: 5, 10, 25 and 50, with 0 for Feats of Strength and the zero-point chapters. A **22-rung milestone ladder** reads that one total, the way Forever's Legacy track reads its challenges. It is the list's own bar, not a second track.
- **152 entries**: 128 scoring feats in 8 categories (9 of them metas), 12 chapter feats in Seasons and Guild Waters, and 12 Feats of Strength. They total 1,785 points, 1,605 of them in the reachable base. All 59 K58 deeds survive.
- **Every rung changes something you see or use.** The Heritage Reef grows in 6 stages, and the ladder adds 3 titles, a toy, two lighting moods, two chamber trims, a Codex cover, the guild Standard, a vista, a bubble column, a waterfall, the Ledger School and a rare visitor. Three rungs carry power.
- **Power is K39's budget, no more.** That means the croaker and +2 talent points, read from the one total. Seasonal, social and idle content carry zero points, so they can never move power. With 48 talent points, two capstones still don't fit.
- **Metas pay prestige.** Each pays a title, a crest emblem and a keepsake. The grand meta puts a sea serpent behind the Tidal Court's glass.
- **Paced for 2 h a day** (`owner-forks.md#decided-session-length-2026-12-01`) at C = 40 on the owner's path [I]:
  - two rungs in session 1;
  - then about one per session to the croaker on day 5;
  - then one every 2-5 days to the finished Reef near day 65.
  - The top lands after every one-time sink is bought and before Master Keeper.
- **Lean and WoW-like.** There are no dailies, streaks, timers, offers or gambling. Each feat gets one toast, and toasts batch in combat. Guildmates can compare feats and see your showcase, labelled self-reported.

## 1. Principles

1. **One list, one number, one ladder** (`brief.md#decided-lean-ups-2026-12-01`: "Tidemarks fold into Feats").
   - The ladder is how the list pays out, as Forever's Legacy Challenges fill one reward track (`wow-progression-systems.md:7,83`).
   - There is no claim button and no second point pool.
   - KP:373 warned that a Feat-point threshold for power is "a deed track by another name". That holds only for a second count beside the list; here the list is the count.
2. **Every rung and meta changes something you see or use.**
   - Each is listed in advance and granted at once.
   - None is a choice: pick-1-of-3 stays at milestone levels (`brief.md#decided-lean-ups-2026-12-01`).
3. **WoW-like, never mobile-like** (`brief.md#decided-lean-progression-2026-12-01`).
   - No login, streak, timer, energy, offer or countdown feat.
   - No feat counts played hours, idle or watched hours, logins or consecutive days. That keeps idle time from farming points (`owner-forks.md#decided-screensaver-idle-2026-12-01`).
4. **Fishing stays central** (`owner-forks.md#decided-beyond-fishing-2026-12-01`). 1,275 of the 1,605 reachable points (79 %) come from fishing and tending the tank. Cooking, inns, travel, quests, standing and dungeons widen the road.
5. **Power is few, small and capped.**
   - It is K39's budget: the croaker and +2 talent points.
   - It counts only scoring points. Seasonal content carries no power (`owner-forks.md#decided-ground-rules-2026-12-01`), and power never rests on social deeds (GDD:610).
6. **Nothing missable.** Seasonal feats return yearly (`owner-forks.md#decided-ground-rules-2026-12-01`), and weekly content returns weekly. Feats of Strength stay earnable forever. Content that ships later adds rungs above the top and moves none.
7. **No pure grind walls.**
   - Catch counts stop at 5,000, which is K15's Legendary backstop.
   - Every long-tail feat is content: pages, Legends, chambers, decor, standings and bosses.
8. **Account-wide, retroactive, once.**
   - The list is per account (`owner-forks.md#decided-tank-scope-2026-12-01`), and any character's play counts.
   - A feat pays once and stores "earned by" with that character's "First-Last" key (GDD:599).
9. **Passive and honest.**
   - Every feat names its client signal or a probe.
   - IDs are real, or "ID TBD from <source>".
   - Social data is labelled self-reported and never changes your list (GDD:605-606).
10. **Blizzlike** (`brief.md#decided-blizzlike-ui-2026-12-01`). The UI uses the achievement alert, Legacy challenge cards and the reward-track art, each a UIS row.
11. **Retune thresholds, never values.** An earned feat keeps its points, and a granted rung is stored and never taken back (C:513; P:74).

## 2. The point denomination

| Value | Means | Examples |
|---|---|---|
| 5 | a stepping stone | First Splash, Uncommon Find, Ten Waters |
| 10 | a landmark | Lunker!, Epic Find, Full Sail |
| 25 | a major goal, or a meta | Artisan of the Line, A Legend Landed, The Long Line |
| 50 | a capstone; there are three | Fifteen Legends, Paragon Line (R8), Heart of the Aquarium |
| 0 | a chapter feat, or a Feat of Strength | A Year at the Water, Sunday's Best |

- **Why WoW's scale.** WoW gives 10 a feat, 25 for a meta and 50 for Universal Explorer, and Feats of Strength are "worth 0 points and hidden until earned" (`wow-progression-systems.md:178-179`).
  - A WoW player reads that weight at a glance.
  - It cannot pass for Forever's spendable Legacy Points, which are currency 4225 (`wow-progression-systems.md:64`; UIS:273). The owner ruled out extra currencies (`brief.md#decided-lean-progression-2026-12-01`).
- **Not inflation.**
  - No feat is worth more than 50, and no feat pays Glimmer.
  - The 1,785 total sits below Curator's 3,000-point title ladder (`curator-addon.md:96`).
- **Chapters** are categories that carry zero points but pay their own titles, emblems and showpieces: Seasons, Guild Waters, and the Night Watch hook. Their cards show the chapter's emblem where the points shield would be.
- **◇ feats** score when earned, but they sit outside the reachable base. Each needs a weekly window, an unconfirmed source, R8, a raid or a probe. No rung's pacing assumes them, and no meta needs one.

## 3. The feat list

**Signals** (each code is cited here once; the rows below use the codes).

| Code | Client signal | Evidence |
|---|---|---|
| C | `CATCH_CONFIRMED`: `LOOT_READY` + `IsFishingLoot()`, committed on its `CHAT_MSG_LOOT` receipt; item IDs from `Data/Catalog.lua` | `forever-api.md:7`; never yet seen on a fishing window: P1 (GDD:218) |
| T | our own sim state: Codex, rolls, residents, breeding, purchases, decor, companions, visitors. Pure, no client call | GDD:213-542 |
| SK | `GetProfessions` → `GetProfessionInfo` (Fishing 4th, Cooking 5th), refreshed on `SKILL_LINES_CHANGED`; any character | `forever-api.md:179-189` |
| Z | `ZONE_CHANGED_NEW_AREA` → `C_Map.GetBestMapForUnit`, re-read after a delay | `forever-api.md:269-270` |
| Q | `QUEST_TURNED_IN`, plain 53 of 53; before install via `C_QuestLog.IsQuestFlaggedCompleted` (P22) | `instance-signals.md:172`; GDD:813 |
| R | `UPDATE_FACTION` → `C_Reputation.GetFactionDataByID` | `instance-signals.md:174,176` |
| K | `LOOT_ITEM_CREATED_SELF` through `CHAT_MSG_LOOT`; Forever's wording is P10 | `curator-addon.md:267`; GDD:801 |
| IN | `IsResting` at logout, `PLAYER_UPDATE_RESTING` (P9) | `curator-addon.md:269`; GDD:800 |
| H | `C_Calendar.OpenCalendar` → `GetHolidayInfo`; dates P12 | `forever-api.md:268`; GDD:803 |
| RU | an innkeeper rumour (K64), which needs P11 | GDD:554,802 |
| E | `ENCOUNTER_END` with `success == 1` behind `issecretvalue`, keyed on each boss's whole encounter set (DS K71; P26); before install via Legacy Spelunker and Conqueror criteria (P27) | `instance-signals.md:9-17,206` |
| S | a sighting: `ENCOUNTER_START` for page bosses (P26), `UnitCreatureID` for open-world rares (P28) | DS §2.0 |
| L | `CHAT_MSG_LOOT` itemID, plain 2,746 of 2,746 | `instance-signals.md:79` |
| MAP | `GetInstanceInfo()` 8th return | `instance-signals.md:7` |
| TI | `IsTitleKnown(maskID)` (P29) | `boss-and-shore-assets.md:351` |
| ST | `GetStatistic(1518)` "Fish caught", per character. It has never been called with an argument: needs client probe | `instance-signals.md:17` |
| G | our HELLO, VISIT, GIFT and DERBY messages on GUILD, PARTY and WHISPER (P8; whispers to others P20) | GDD:570,585-592 |

A tier series such as "75 / 150 / 225 / 300" is several feats sharing one card with a bar (C:109). Feat icons are the related item's icon read at run time (`C_Item.GetItemIconByID`: `wow-assets.md:190`), or a boss icon for the Depths.

### 3.1 Angling · 18 feats · 230 points

| # | Feat | Pts | Criteria | Signal |
|---|---|---|---|---|
| AN1 | First Splash | 5 | Catch a fish into the aquarium | C |
| AN2-5 | Apprentice / Journeyman / Expert / Artisan of the Line | 5 / 10 / 10 / 25 | Fishing 75 / 150 / 225 / 300 on any character | SK ↺ |
| AN6-8 | A Hundred / A Thousand / Five Thousand Bites | 5 / 10 / 25 | 100 / 1,000 / 5,000 confirmed account catches; unconfirmed ones never count (GDD:219) | C |
| AN9-11 | Ten / Twenty / Thirty Waters | 5 / 10 / 25 | A catch on 10 / 20 / 30 Codex pages (K58's "fish in N zones") | C, Z |
| AN12 | Every Band | 10 | A catch on a page in each of the five skill bands, 1/25 to 330/425 (`forever-fishing.md:156-165`, L) | C, Z |
| AN13 | New Shores | 10 | A catch on each of Forever's own pages: Mount Hyjal 2482, Zephras Isle 2521 or 2665, Darkspear Islands 2524, Riverglades 2548, Shen'dralas 2652 (`fishing-log-addon.md:376`) | C, Z |
| AN14 | Prize of the Day | 5 | A Prize-grade catch (K13) | C |
| AN15 | Colossal! | 10 | A Colossal-grade catch (K13) | C |
| AN16 | Lunker! | 10 | A wild Lunker (K41) | C |
| AN17 | Home-Water Heavyweights | 25 | Lunkers on 5 different pages | C |
| AN18 | **The Long Line** (meta) | 25 | AN5, AN7, AN10, AN15, AN17 | T |

### 3.2 Codex · 19 feats · 365 points

| # | Feat | Pts | Criteria | Signal |
|---|---|---|---|---|
| CX1-4 | Five / Ten / Twenty / Thirty Species | 5 / 10 / 10 / 25 | Distinct non-seasonal species (K58) | C |
| CX5-6 | Charted Thrice / Ten Pages Charted | 5 / 10 | 3 / 10 zone pages at ★ Charted. A Depths page's ★ never counts (DS K77). The 10-page count also brings the ray seer (K59) | T, Z |
| CX7-9 | Surveyor / Master Surveyor / Surveyor General | 10 / 25 / 25 | 3 / 10 / 25 pages at ★★ Surveyed. A Depths page's ★★ counts, since it is fishing (DS K77) | T |
| CX10-13 | A Legend Landed / Five / Ten / Fifteen Legends | 25 / 25 / 25 / 50 | Legends caught (K40), Depth Legends included. A Lunker-crowned ★★★ is no Legend (DS K77) | T |
| CX14 | Charted: Eastern Kingdoms | 25 | ★ on every Eastern Kingdoms page, as a criteria list; K61's optional rows never block it | T, Z |
| CX15 | Charted: Kalimdor | 25 | ★ on every Kalimdor page | T, Z |
| CX16 | Charted: Forever's Waters | 25 | ★ on each of AN13's five pages | T, Z |
| CX17 | Discovered Here | 5 | A species caught on a page that does not list it (graft 8: GDD:466) | C, Z |
| CX18 | ◇ Rumour Has It | 10 | Catch 5 species while their rumour holds (K64). Hidden if P11 fails | RU |
| CX19 | **Every Water Charted** (meta) | 25 | CX4, CX8, CX11, CX14, CX15 | T |

### 3.3 Specimens · 9 feats · 105 points

| # | Feat | Pts | Criteria | Signal |
|---|---|---|---|---|
| SP1-4 | Uncommon / Rare / Epic / Legendary Find | 5 / 5 / 10 / 10 | Your first resident of that quality tier (K14), wild or bred | C, T |
| SP5 | First Shimmer | 5 | A first sheen; K15 promises one by catch 12 | C |
| SP6 | Three Sheens | 10 | Own an Opaline, a Gleam and a Ghost at once (K49) | T |
| SP7 | Blue Water | 10 | Every slot of a chamber with 6 or more slots holds Rare or better | T |
| SP8 | Hall of Legends | 25 | 5 Legendary residents on display at once | T |
| SP9 | **Connoisseur of Scales** (meta) | 25 | SP4, SP6, SP7, SP8 | T |

### 3.4 Bloodlines · 12 feats · 220 points (75 of them ◇)

| # | Feat | Pts | Criteria | Signal |
|---|---|---|---|---|
| BL1 | New Life | 5 | Hatch a fry | T |
| BL2 | All Grown Up | 10 | Raise a fry to adult (K19) | T |
| BL3 | Bred Shimmer | 10 | Hatch a fry that shows a sheen | T |
| BL4-5 | Three / Five Generations | 10 / 25 | A line 3 / 5 generations deep | T |
| BL6 | Starlit Pair | 25 | Hatch a fry with a matched Starlit pair (K14) | T |
| BL7 | Bred to Glory | 25 | Raise a bred Legendary to adult | T |
| BL8 | Fully Read | 5 | Every hidden trait of one fish revealed, by study, the ray seer or breeding evidence (GDD:383) | T |
| BL9 | Fresh Blood | 5 | A wild outcross clears Frail (K20) | T |
| BL10-11 | ◇ First Paragon / Paragon Line | 25 / 50 | Meet 1 / 6 Paragon targets; R8 (GDD:400). They join the base when R8 ships | T |
| BL12 | **Line of Kings** (meta) | 25 | BL2, BL3, BL5, BL6, BL7 | T |

### 3.5 Aquarium · 22 feats · 290 points

| # | Feat | Pts | Criteria | Signal |
|---|---|---|---|---|
| AQ1-4 | Banded Cask / Glass Tank / Reef Tank / Grand Basin | 5 / 5 / 10 / 10 | Buy Brookwater's frame (K26) | T |
| AQ5-8 | Full Sail / Lamps in the Grotto / Wildwater Tamed / Court in Session | 10 each | Saltreach at 12 slots, and the Twilight Grotto, the Wildwater Basin and the Tidal Court at 8. K108 opens each chamber by level, so the feat marks its full size | T |
| AQ9-11 | A Helping Fin / Four Companions / The Full Roster | 5 / 10 / 25 | Own 1 / 4 / all 7 companions (K59). The Full Roster pays its own reward (§5) | T |
| AQ12-14 | Homely Waters / Well Appointed / Treasure Keeper | 5 / 10 / 25 | 25 / 50 / 75 unique decor pieces, counted as housing counts them (`wow-progression-systems.md:340`) | T |
| AQ15-16 | Set Piece / Four Sets | 5 / 10 | 1 / 4 complete sets (K36). Four of them need no dungeon, Sunday or standing (GDD:521-524) | T |
| AQ17 | Comfort Everywhere | 10 | Comfort at 80 % or more in every open chamber (K36) | T |
| AQ18-20 | First Visitor / Ten Visitors / The Visitors' Log | 5 / 10 / 25 | A first visit (K30); 10 visitors logged; every visitor the account can call without a relic, a holiday or a ladder rung | T |
| AQ21 | **The Grand Aquarium** (meta) | 25 | AQ4, AQ5, AQ6, AQ7, AQ8, AQ11, AQ13 | T |
| AQ22 | **Heart of the Aquarium** (grand meta) | 50 | AN18, CX19, SP9, BL12, AQ21, CO10 | T |

### 3.6 Collections · 10 feats · 120 points (55 of them ◇)

| # | Feat | Pts | Criteria | Signal |
|---|---|---|---|---|
| CO1-3 | ◇ Ten / Twenty / Thirty Hero Coins | 10 / 10 / 25 | Coins in the Coin Hoard (286263-286328: `forever-fishing.md:112`). It never needs all 44 (K61). They stay ◇ until coins are confirmed fished in open water (GDD:478) | C |
| CO4-5 | Finders Keepers / Beachcomber | 5 / 10 | 5 / 15 Finds (K58) | C |
| CO6-7 | Trophy Shelf / Trophy Room | 5 / 10 | 5 / 15 real "N Pound" trophies (`forever-fishing.md:264-278`) | C |
| CO8 | A Full Wall | 10 | Ten mounted plaques, the Trophy Wall's +10 % cap (K61) | T |
| CO9 | ◇ Tournament Catch | 10 | Any of 19803, 19805, 19806, 19808 (`forever-fishing.md:102`). They need the Sunday window, so this sits outside every floor. K103 moved it from Seasons | C |
| CO10 | **Cabinet of Curiosities** (meta) | 25 | CO5, CO7, CO8; CO2 joins once coins are confirmed fishable | T |

### 3.7 Azeroth · 17 feats · 165 points (adjacent: XP banks in the Wayfarer bank, K104)

| # | Feat | Pts | Criteria | Signal |
|---|---|---|---|---|
| AZ1-4 | Apprentice / Journeyman / Expert / Artisan Cook | 5 / 5 / 5 / 10 | Cooking 75 / 150 / 225 / 300 on any character | SK ↺ |
| AZ5 | From Line to Pan | 10 | Cook 25 fish dishes. The addon observes them and never consumes them (`owner-forks.md#decided-food-pantry-2026-12-01`) | K |
| AZ6 | Picky Eater | 5 | Serve a picky eater its favourite premium food (K52) | T |
| AZ7 | Both Keys | 10 | Every food tier open: Cooking 300 and Master Keeper (K53; `owner-forks.md#decided-food-pantry-2026-12-01`) | SK, T |
| AZ8 | Hearthside | 10 | Log out resting on 10 different server days, in any order. It is never a streak | IN |
| AZ9-11 | Wish You Were Here / Well-Stamped / Every Shore a Postcard | 5 / 10 / 25 | 10 / 25 / 40 postcards: first visits to zones with water. Each brings that zone's theme (K65) | Z |
| AZ12 | ◇ The Tram's Aquarium | 5 | Visit the Deeprun Tram, map 369 (`wow-assets.md:354`). It pays its own reward (§5) | MAP: whether 369 reads on the tram needs client probe |
| AZ13 | Pagle's Pupil | 10 | Quest 6607 turned in (`forever-fishing.md:59`) | Q ↺ |
| AZ14-16 | Honored at Home / Three Banners / Exalted at Home | 5 / 10 / 10 | Honored with a home city; Honored with 3; Exalted with one. K65's decor sets and trim stay the reputations' own | R ↺ |
| AZ17 | **Azeroth Feeds the Water** (meta) | 25 | AZ4, AZ8, AZ10, AZ13, AZ16 | T |

### 3.8 Depths · 21 feats · 290 points (DS §2.6, rescaled 1 → 5, 2 → 10, 3 → 25)

The Depths feats are earned four ways:
- **Fishing and breeding:** Fished the Depths, Gold Wall and A Line of Masters (85 points). They pay XP at once, and a pure angler can earn them on the home pages (DS K77, K80).
- **Kills and sightings:** they bank XP (DS K85).
- **Titles:** DS's own titles stay on their feats.
- **Gahz'ranka:** his feat is added only on the day Zul'Gurub opens (encounter 790; DS §2.3).

| # | Feat | Pts | Criteria | Signal |
|---|---|---|---|---|
| DP1 | First Sighting | 5 | Sight any page boss | S ↺ |
| DP2-4 | Sounded I / II / III | 5 / 10 / 25 | 1 / 5 / 10 Depths pages at ★: every page boss defeated (DS K77). III: "Sounder of the Deep" | E |
| DP5-6 | Fished the Depths I / II | 10 / 25 | 3 / 8 Depths pages at ★★: 25 live catches in its water, home page or depth water | C, Z |
| DP7 | The Water Remembers | 5 | Wake a likeness with a catch (DS K76) | C, T |
| DP8 | Gold Wall | 25 | 10 Gold plaques, from page ★★★ by a Depth Legend or a home-page Lunker (DS K78). "%s of the Golden Wall" | C, T |
| DP9-10 | Reliquarian I / II | 10 / 25 | Complete 1 / 5 Reliquaries (DS K79). II: "Reliquarian" | E, T |
| DP11 | Fathomsworn | 10 | Every Blackfathom page boss, each keyed on its set (e.g. Aku'mai {2910, 2767, 2891}: DS §2.3). "Fathomsworn" | E |
| DP12 | Drowned No More | 10 | All six Drowned City bosses: 3474, 3475, 3476, 3478, 3479, 3511 (`instances-and-bosses.md:101-106`) | E |
| DP13 | Hydra-bane | 10 | Aku'mai {2910, 2767, 2891} and Gahz'rilla 594. "Hydra-bane" | E |
| DP14 | A Line of Masters | 25 | Hatch a matched pair of any boss mark (DS K80). "Keeper of Lines" | T |
| DP15 | ◇ Deep Legend | 25 | Catch any Depth Legend. It ships only with depth water (DS fork 2 A; P26) | C |
| DP16-17 | The Sea's Named I / II | 5 / 10 | Sight 5 / 10 aquatic rares (P28) | S |
| DP18 | The Tank's Angler | 5 | Gill joins the tank (DS K82) | L, T |
| DP19 | ◇ Conqueror | 10 | A raid's first final-boss kill. Raids are unprobed (P30) and their IDs are TBD from DungeonEncounter after 9 Dec (`instances-and-bosses.md:7`) | E ↺ |
| DP20 | Relic Hunter | 10 | Five dungeon relic sets, from first clears of any dungeons (K58, K65; DS §2.4) | E ↺ |
| DP21 | **Fathoms Deep** (meta) | 25 | DP6, DP8, DP9, DP12, DP14 | T |

### 3.9 Chapters: zero points, own titles

**Seasons** (yearly; no power and no XP: `owner-forks.md#decided-ground-rules-2026-12-01`). Holiday names come from the HolidayNames table (`wow-progression-systems.md:68`). Which holidays run, and when, is P12.

| # | Feat | Criteria | Signal |
|---|---|---|---|
| SE1-4 | Winter / Spring / Summer / Autumn at the Water | During one of that season's holidays, catch a fish and place that holiday's decor. Winter: Winter Veil or the Lunar Festival, whose lanterns are 199855-199858 (`wow-assets.md:333`). Spring: Love is in the Air, Noblegarden or Children's Week. Summer: Midsummer or the Fireworks Spectacular. Autumn: Harvest Festival or Hallow's End | H, C, T |
| SE5 | Both Halves of the Year | Catch a Raw Winter Squid 13755 and a Raw Summer Bass 13756 (`forever-fishing.md:361-362`) | C |
| SE6 | **A Year at the Water** (chapter meta) | SE1-SE5 | T |

**Guild Waters** (social, from the start: `owner-forks.md#decided-social-2026-12-01`). Trial and Veteran accounts cannot send (`forever-api.md:287`), so these and the Feat of Strength First Past the Post are the only feats they lose, all worth 0 points. If P8 or P20 fails, these rows wait, labelled (`owner-forks.md#decided-social-fallback-2026-12-01`).

| # | Feat | Criteria | Signal |
|---|---|---|---|
| GW1 | House Calls | Visit 5 guildmates' showcase chambers | G: VISIT (P20) |
| GW2 | Lines in the Water | Finish a guild or party derby | G: DERBY (P8) |
| GW3 | Derby Host | Host a derby that 3 or more anglers finish | G (P8) |
| GW4 | Shared Blood | Send a gene gift | G: GIFT (P20) |
| GW5 | Guild Cross | Raise a "guild cross" fry to adult | G, T |
| GW6 | **Good Neighbours** (chapter meta) | GW1-GW5 | T |

### 3.10 Hooks: content that joins later, moving no rung

| Hook | When | Rule |
|---|---|---|
| Night Watch (idle) | with `docs/design/idle-progression.md`, not yet written | A zero-point chapter with its own title; it counts toward no rung, meta or power. No feat counts hours watched or nights in a row (`docs/design/idle/judge.md:88`) |
| The Shore | after v1.0, with the level-35 deed (DS §3.9) | Its catch feats score: the first "Lungs" fish, the first king tide, a matched Seafoam pair. With its village and settler feats, they add rungs above the top |
| Raids, Paragons, coins, depth water | as each is confirmed | Their ◇ feats join the reachable base, and the thresholds stay put (K207 item 7) |

### 3.11 Credit from before install, and the totals

- **Credit from before install** (K204). At each character's first login, out of combat and outside instances, the addon reads skills (SK), standings (R), quest 6607 (Q, P22), Legacy criteria (E, P27), the Master Angler title (TI, P29) and "Fish caught" (ST).
  - It arrives as one login-ledger line and one chat line ("9 Feats earned before install · 120 points"), and it never toasts.
  - Catch, Codex and tank feats count only what the addon saw. Seeded catches (K70) earn feats but no XP.
- **The most credit from before install can bank** is 135 points [I], the sum of every ↺ row: 50 from Fishing, 25 from Cooking, 25 from standings, 10 from quest 6607, 10 from relic sets, 10 from Conqueror and 5 from First Sighting. The croaker's rung sits at 200 (K207 item 5).
- **Totals** (scripted from this file): 152 entries and 1,785 points. The reachable base is 1,605: fishing and tank 1,275 (the six water categories and the Depths' fishing feats), the Azeroth feats 160, and the Depths' kills and sightings 170. ◇ feats hold 180.

## 4. The milestone ladder

**Rules.**
- **One total.** Every rung reads the account's Feat points.
  - Chapters and Feats of Strength carry none, so no rung ever needs seasonal, social, idle or ◇ content.
  - A rung is stored when crossed and never revoked (K205).
- **Listed in advance and granted at once.** Every rung's card shows its reward from day one, as trainers list theirs (GDD:406). There is no claim button and no choice. A new reward wears `collections-newglow` (UIS row 10) until you view it.
- **Looks are options.** A trim, light, vista or cover becomes a selectable option, so nothing restyles a tank unasked. The Reef, the toy, the bubble column, the waterfall and the croaker arrive placed, and you can move or stow them.
- **The Heritage Reef** is one centrepiece (K208).
  - It costs K36's flat 8 Comfort and belongs to no set.
  - It draws at most 4 actors (K34). A stage that would add a fifth sends its smallest piece to the Arrange drawer, where it stays as decor.
  - It starts in Brookwater and can be moved with Arrange.
- **When a surface ships later.** The list, its points and the ladder ship in R2 with the Feats tab (GDD:890). 3D decor, looks, backdrops, visitors and companion slots 2-4 come in R6 (GDD:918). A reward that needs one of those is granted when earned and reads "arrives with R6 Ecosystem" until then.

| # | At | Reward: what you see or use | Kind | ≈ h at C = 40, owner (day) · pure angler · C = 120 owner |
|---|---|---|---|---|
| 1 | 30 | **Heritage Reef I:** coral 201354 and rising bubbles 165411 (`wow-assets.md:303,382`), K39's first stage | cosmetic | 0.1 (1) · 0.8 · 0.1 |
| 2 | 60 | **The Great Bobber,** a toy: bobber 201000 rides the surface (`wow-assets.md:318`). A click dips it with a splash, model 469402 and kit 8437 (`wow-assets.md:392,411`). It makes no motes | toy | 1.0 (1) · 2.0 · 0.4 |
| 3 | 100 | **Title "Aquarist %s"**, K39's own (GDD:178) | title | 2.7 (2) · 3.9 · 1.0 |
| 4 | 140 | **Lighting mood "Moonlit Shallows":** a scene light and fog preset for any chamber (GDD:514; P3) | lighting | 4.8 (3) · 6.6 · 1.9 |
| 5 | 170 | **Heritage Reef II:** barnacle rock 201352 and seaweed 200840 (`wow-assets.md:304,301`) | cosmetic | 7.0 (4) · 9.3 · 3.3 |
| 6 | 200 | **The croaker joins**, free (frog 6296; K59): every 5 min, each Content non-seasonal fish sheds one extra mote | power-capped (rare companion) | 9.7 (5) · 12 · 4.9 |
| 7 | 250 | **Bubble column:** emitter 199932, placeable in any chamber (`wow-assets.md:383`; P6) | effect | 14 (8) · 17 · 7.6 |
| 8 | 300 | **The Feat trim:** the achievement wood border 130672 around any chamber's water well (`wow-assets.md:205`; UIS:387; P7) | frame | 19 (10) · 22 · 10 |
| 9 | 360 | **Heritage Reef III:** coral tree 201355, with the enchant sparkle 166027 playing over the reef (`wow-assets.md:302,388`; P5) | cosmetic | 25 (13) · 28 · 13 |
| 10 | 420 | **Codex cover:** journal pages on the achievement parchment 130661, missing cells on its grey twin 130660 (`wow-assets.md:203-204`) | Codex cover | 31 (16) · 34 · 16 |
| 11 | 480 | **The Standard:** a hanging banner rebuilt from `BossBanner-BgBanner-Top`, `-Mid` and `-Bottom` (file 1093802: `boss-and-shore-assets.md:345`), with its first emblem, "the Journeyman's Hook" 236573 (UIS:187). DS's crest (K87) made visible: any earned emblem can hang on it, at the head of your Guild Waters card, visits and brag tokens | guild banner | 36 (19) · 40 · 19 |
| 12 | 550 | **+1 talent point** (47) | power-capped | 43 (22) · 47 · 23 |
| 13 | 610 | **Vista "Angler's Rest":** Blizzard's fishing profession art 4723316 as a chamber backdrop (`wow-assets.md:367`; Listed; P7) | backdrop | 49 (25) · 53 · 27 |
| 14 | 670 | **Heritage Reef IV:** lagoon coral 1103146 and bush coral 344225 (`wow-assets.md:308,306`) | cosmetic | 55 (28) · 60 · 31 |
| 15 | 730 | **The Ledger School:** the fish your Keep rule restocked (K43, K44) swim past behind the glass as a school, the fishing-pool model 219404 (`wow-assets.md:323`; P6). They are never residents and never produce | living decor | 63 (32) · 68 · 35 |
| 16 | 790 | **Heritage light:** a gold scene light and fog preset for any chamber (GDD:514; P3) | lighting | 70 (36) · 76 · 39 |
| 17 | 850 | **Heritage Reef V:** Azshara bubbles 201286 and a coral tube 306867 (`wow-assets.md:384,307`), and the **title "%s the Reefwright"** | cosmetic and title | 79 (40) · 86 · 44 |
| 18 | 900 | **A rare visitor, the violet hammerhead:** display 12198 (`wow-assets.md:112`; P4) joins the visitor pool at the rare weight (K30), with a Visitors' Log entry | visitor | 87 (44) · 94 · 49 |
| 19 | 950 | **+1 talent point** (48) | power-capped | 96 (49) · 104 · 53 |
| 20 | 1,000 | **Waterfall:** 200202 or 200203 pours down any chamber's back wall (`wow-assets.md:333`; P6) | effect | 106 (53) · 115 · 59 |
| 21 | 1,050 | **Gold trim:** Blizzard's `Dialog` nine-slice, the top of the GDD's frame layer (GDD:511; UIS:387) | frame | 116 (59) · 126 · 64 |
| 22 | 1,100 | **The finished Reef:** Abyssal Maw corals 129919 and 129920 crowned by the Great Pearl 112666 (`wow-assets.md:329-330`), and **K39's last title**, which the owner names (fork 6) | cosmetic and title | 128 (65) · 140 · 71 |

**Fallbacks.**
- **Focus 3D or the icon tank** (`owner-forks.md#decided-look-fallback-2026-12-01`):
  - The Reef, the bobber, the bubble column and the waterfall draw as decor icons (GDD:517).
  - The Ledger School becomes faint icons of the restocked species, and the visitor a sprite.
  - A lighting mood becomes a water-tint preset, the one layer we draw ourselves (UIS:380).
- **If listed-only art fails P7,** "Angler's Rest" becomes a light-and-tint mood of the same name. No rung is ever left empty.
- **Unaffected** by either fallback: titles, frames, the cover, the Standard and power.

**Pacing** [I]. A throwaway model (not kept) covers 128 feats. Each feat lands on a lognormal curve around an hour guess taken from the pitches and from GDD §6.4 (GDD:336-354) and KP §2 (KP:78-89).
- **Scaling with C:** catch-paced hours scale by 40/C, level- and Glimmer-paced hours follow those tables, and day-paced ones (care, inns) don't scale.
- **The owner's path** is a solo angler with natural travel, inns and the kitchen, Cooking 300 at install (25 points), and no dungeons. On that path:
  - **The croaker** comes on day 5 at C = 40, after companion slot 2 (Keeper 12) at every C.
  - **The talent points** come on days 22 and 49.
  - **The top** comes at 128 h: after every one-time sink (122 h: GDD:350) and before Master Keeper (149 h: KP:87).
- **Other profiles** at C = 40:
  - A pure angler with no kitchen tops out at 140 h.
  - A player who also runs dungeons tops out at about 94 h.
  - A veteran with 125 points banked at install crosses rungs 1-3 silently and reaches the croaker in session 2.
- **Gaps.**
  - On the smoothed curve, the owner's path has no gap over 11.8 h at C = 40, or 13.9 h at C = 30. The pure angler reaches 13.5 h at C = 40 and 16 h at C = 30.
  - The same list run feat by feat shows gaps of up to 15 h on the owner's path at C = 40 (17.8 h at C = 30) and 19 h for the pure angler at C = 30, where 25- and 50-point feats fall together. `tools/pacing.lua` (GDD:362) closes them by moving thresholds, never values.
- **Reachability.**
  - Fishing and tending reach the top at 86 % of their 1,275 points. A non-breeder with the Depths reaches it at 81 %. Skipping both breeding and the Depths takes about 95 % of everything else (fork 5).
  - Fishing skill-ups per catch are unmeasured (GDD:627). Without skill feats, every rung after rung 4 lands later.
- **After the top,** the bar aims at the nearest unearned meta, and the Keeper's Bounty (K114) carries on.

**K207 targets** (the judge's invariants, J §3.5). `tools/pacing.lua` checks them at C = 30, 40, 80 and 120 on the owner's path, and also checks the pure angler and the veteran:
1. The first rung comes inside a fresh account's first hour. The owner's Cooking alone crosses none.
2. After session 1, at most one rung per 2-hour session. A burst that crosses two rungs shares one toast.
3. No gap is over 14 played hours below the top.
4. Power rungs land in ladder order, which one total guarantees. A fresh account gets the croaker about day 5 and the two talent points across months 1-2.
5. Credit from before install never crosses a power rung.
6. At C = 40 the top lands between the one-time sinks and Master Keeper. Fishing and tending reach it at 90 % or less of their points, and no rung needs a whole-category meta.
7. After the top, the bar aims at the nearest unearned meta. Later content adds rungs above the top and moves none.

## 5. Meta-feats and category rewards

- **A meta** is a curated list of 4-7 feats, as WoW's metas are (`wow-progression-systems.md:178`). No scoring meta needs a Feat of Strength, R8, a raid, social play or a ◇ feat; a chapter's meta lists only that chapter's feats.
- **What a meta pays:** a title, an emblem for DS's crest and the Standard, and one keepsake. Each reward has one home. No meta reward carries power.
- **100 % of a category** adds only a gold check on its tree entry, so completionism never gates anything.
- **Showpieces and liveries.**
  - A showpiece is a creature display drawn as moving decor: never a resident, no job, no production, one actor in K34.
  - A livery swaps a companion's look only, clear of DS's boss liveries.
  - DB2-only displays need P4.
- **Titles** are our own strings. None clashes with Forever's CharTitles (`boss-and-shore-assets.md:351`), The Fishing Log's ranks (`fishing-log-addon.md:156-160`) or the Keeper ranks (K57), and none uses "Legacy". You wear one title, chosen in the Keeper's Path header.

| Meta | Title | Crest emblem | Keepsake |
|---|---|---|---|
| AN18 The Long Line | "%s the Unhurried" | `INV_Fishingpole_01` 132931 (`wow-assets.md:344`) | **The Angler's Altar:** kit 247439, model 1450066, on carrier 11686 (`boss-and-shore-assets.md:360,374`; P5) |
| CX19 Every Water Charted | "%s the Chartmaker" | `INV_Misc_Map03` 237382 (`wow-assets.md:345`) | **Codex cover "Chart":** portrait 237382 over `delve-entrance-background-the-waterworks` (`wow-assets.md:256`; listed only, P7). It falls back to `QuestLog-main-background` (`wow-assets.md:232`) |
| SP9 Connoisseur of Scales | "%s the Discerning" | `INV_Misc_Gem_Pearl_03` 134122 (`wow-assets.md:341`) | **Showpiece:** the dark-diamond crab 147042 walks Brookwater's floor (`wow-assets.md:88`) |
| BL12 Line of Kings | "Bloodline Sage %s" | `INV_Misc_Shell_01` 134431 (`wow-assets.md:342`) | **Livery:** the pink baby murloc 15396 for the murloc gleaner (`wow-assets.md:98`) |
| AQ21 The Grand Aquarium | "%s of the Glass" | `Trade_Fishing` 136245 (UIS:184) | **Bubble column "Vortex"** 2398189 (`wow-assets.md:395`; P6) |
| CO10 Cabinet of Curiosities | "Hoardwarden %s" | `INV_Misc_Coin_01` 133784 (`wow-assets.md:343`) | **The Titan chest** 199748 for any chamber floor (`wow-assets.md:333`; P6) |
| AZ17 Azeroth Feeds the Water | "%s the Well-Travelled" | `INV_Misc_Shell_03` 134433 (`wow-assets.md:342`) | **Livery:** the tropical frog 6297 for the croaker (`wow-assets.md:92`) |
| DP21 Fathoms Deep | "Depth-Warden %s" | `INV_Misc_NagaFemale` 1391616 (`boss-and-shore-assets.md:332`; P7) | **Vista "The Coral Throne":** loading screen 397151 (`wow-assets.md:357`; Listed, P7). It falls back to a light-and-tint mood of that name |
| AQ22 Heart of the Aquarium (grand) | "%s of the Endless Tide" | `INV_Misc_SeaGiant` 2743565 (`boss-and-shore-assets.md:332`) | **Showpiece:** a sea serpent 138221 circles behind the Tidal Court's glass (`wow-assets.md:109`) |
| SE6 A Year at the Water (chapter) | "%s of Four Seasons" | `INV_Misc_Gem_Pearl_01` 134120 (`wow-assets.md:341`) | **Showpiece:** an orca 4591 cruises Saltreach (`wow-assets.md:105`) |
| GW6 Good Neighbours (chapter) | "%s the Neighbourly" | `INV_Misc_Makrura` 2743564 (`boss-and-shore-assets.md:332`) | **The Dwarven fishing sign** 197506 for your showcase chamber, which guests see (`wow-assets.md:333`) |

**Single feats with their own reward.**
- **AQ11 The Full Roster** pays the white sea-turtle look 2307 for the turtle steward (`wow-assets.md:111`). It is WoW's mount-count reward, re-cast.
- **AZ12 The Tram's Aquarium** pays the tram's loading screen 131834 as a vista and its underwater ambience, kit 6755 (`wow-assets.md:354,418`; P21). If the map probe fails, both join rung 13 beside "Angler's Rest".
- **CX6 Ten Pages Charted** reads the count that K59 already uses for the ray seer, unchanged.

**Folded or cut from the pitches** (J §6).
- **Folded:**
  - The purist's Depths category gives way to DS §2.6.
  - The Standard and the crest become one banner.
  - The reef shimmer joins Reef III.
  - The Coral Throne becomes the Depths meta's keepsake rather than a conditional rung.
- **Cut:**
  - Hot Water becomes the Feat of Strength "Out of the Forge", and Full Tackle Box goes.
  - The ambience rung, the Pearl cover, the steward livery, and the listed-only Tuskarr plaque frames go: thin, or UI-only.
  - The Jinyu fish trap stays DS's camp piece.

## 6. Feats of Strength

They pay 0 points and stay hidden until earned (`wow-progression-systems.md:179`). They are never in a meta or rung. Each stays earnable by anyone, forever: no realm firsts, no "first N catches", no dates. Missable one-time feats caused regret (`curator-addon.md:408`). Real drops with no floor live here, so they gate nothing.

| # | Feat of Strength | Criteria | Signal |
|---|---|---|---|
| FS1 | Sunday's Best | Win the Extravaganza: quest 8193 turned in (`forever-fishing.md:92`, L), or any character knows "Master Angler %s" (CharTitles 1313, mask 37: `boss-and-shore-assets.md:351`). It recurs weekly; DS's regalia stay that title's reward | Q, TI ↺ |
| FS2 | First Past the Post | Finish first in a derby on flat water (GDD:603) | G |
| FS3 | Starlit Twins | A wild catch carrying a matched Starlit pair, about 0.0036 % (K49) | C, T |
| FS4 | The Big One | A Lunker at 1.58× its species maximum or more, the top 5 % of K41's range; badged "rolled" (GDD:473) | C, T |
| FS5 | Ghost of the Deep | A sheened Lunker, or a Colossal Ghost (GDD:267) | C, T |
| FS6 | Two on One Line | Two or more fish in one loot slot (`fishing-log-addon.md:381`; P1) | C |
| FS7 | Stubborn as the Tide | The 5,000-catch Legendary backstop pays out (K15), a consolation for the unluckiest anglers | T |
| FS8 | Uncharted | A fish the catalogue does not know, caught by the unknown-ID logger (GDD:243) | C |
| FS9 | Out of the Forge | The 1 Ring 8350 fished out of Ironforge's lava (`forever-fishing.md:289`, L) | C |
| FS10 | Ten Thousand Fish | Any character's "Fish caught" statistic 1518 reads 10,000 or more | ST ↺, needs client probe |
| FS11 | Blueprint Bearer | Loot Blueprint: Fishing Rack 273141 or Blueprint: Fishing Hut 273119 (`forever-fishing.md:78-79`). DS's zero-point feat; its camp decor keeps DS's 10-kill floor (DS K82) | L |
| FS12 | The Lord's Pole | Loot the Ravaged Fishing Pole 285094 from Lord Angler (`forever-fishing.md:116`, L); DS's zero-point feat | L |

## 7. The power budget

The Feats pillar carries exactly K39's power (GDD:178): one companion and +2 talent points. Power reads the one total, and Seasons, Guild Waters, Night Watch and Feats of Strength add nothing to it. So power counts only non-seasonal, non-social points (GDD:452), and Trial accounts lose no power.

| Reward | Effect | Cap |
|---|---|---|
| The croaker (rung 6) | Every 5 min, each Content non-seasonal fish sheds one extra mote (K59). Like every per-mote payout, it sits outside the ×4 cap (K42) | One of 7 companions for 4 slots (K25). At most 48 fish × 12 motes an hour at 1-5 Glimmer each (K51) |
| +1 talent point (rungs 12 and 19) | 48 at the cap instead of 46 (K106) | A capstone costs 26 (KP:193), so 48 buys one capstone and 22 more. Two need 52 and never fit |
| Feat XP (K203) | 3 Keeper XP a point: about 4,800 for the reachable list, against K103's 4,950 | Water and Depths fishing feats pay at once; Azeroth and Depths kill feats bank and pay out only alongside catch XP (K104). Chapters and Feats of Strength pay 0 |
| The ray seer (K59, unchanged) | Reveals one hidden trait a day | Its gate is the CX6 count, a water count; it takes a companion slot like any other |
| Decor from rungs and metas: the Reef, the bobber, both bubble columns, the waterfall, the Altar, the Titan chest and the sign | They use Comfort like any decor (K36) and help reach the 80 % mood floor like any decor | They belong to no set, so they add no set bonus |
| The hammerhead (rung 18) | It replaces a visitor roll and never adds one, so visitor income (K35) is unchanged | It is logged, but it stays out of AQ20's pool |
| Everything else | Titles, emblems, liveries, showpieces, vistas, lights, trims and covers | No effect on production, odds, pity, XP or Glimmer |

- **Veterans.** The most that credit from before install can bank is 135 points [I], below the croaker's 200 (K207 item 5). A veteran gets it in session 2, and it waits in the roster if no slot is free (C:287).
- **Ordered.** One total means the power rungs always land in ladder order, for every profile.
- **Never from chapters.** Holidays, guild play and idle watching can't reach any power rung, and they pay 0 XP (KP §3.2).

## 8. The UI: Blizzlike panel, toast and tracker

**Where.** The Feats tab of the Keeper's Path window: a `PortraitFrameTemplate` at about 920×575, with side tabs Path · Orders · Feats · Talents (UIS:186,248,272-276). It is not a new window. The retail achievement frame is load-on-demand, so it is rebuilt, never inherited (`blizzlike-ui.md:316`).

```
┌[INV_Fishingpole_02]──────────────── Keeper's Path ─────────────────[X]┐
│ [Feats | Milestones]                                                   │ TabSystemTemplate (row 7)
│┌─ Categories ────┐┌─ Feats ────────────────────────────────────────┐   │
││ Summary         ││ [icon] Lunker!                          (10)   │   │ Legacy challenge card
││ Angling   12/18 ││        A wild Lunker.   ✓ 3 Dec · Ondra-Brand  │   │
││ Codex      9/19 ││ [icon] Home-Water Heavyweights          (25)   │   │
││ ...             ││        Lunkers on 5 pages [=====   3 / 5] Track│   │
││ ─ Seasons       ││                                                │   │
││ ─ Feats of Str. ││ [Search…]                    [All ▾]           │   │
│└─────────────────┘└────────────────────────────────────────────────┘   │
│ (512) Feat points  [========bar========]  next 550: +1 talent point   │ Legacy point summary
└────────────────────────────────────────────────────────────────────────┘
```

- **Summary band.** This is the Legacy point summary (520×36: UIS:274). The total sits on `UI-Achievement-Shield-1`, and the row 15 bar aims at the next rung, which withdraws KP:299's flag. After the top, it aims at the nearest unearned meta.
- **Category tree.** It sits on the left, with `PetList-Button*` rows (UIS row 9) and indented subcategories, each reading "earned / total". A `common-framedivider` sets the chapters and Feats of Strength apart, below.
- **Feat cards.**
  - **Frame:** `Legacy-Challenge-Cards` with the title on `-Cards-Ribbon-Brown` in `GameFontHighlightLarge`, the criteria in `SystemFont_Shadow_Med1`, and the points on `UI-Achievement-Shield-1` (UIS:272-276).
  - **Earned:** the full card, `worldquest-tracker-checkmark`, the date and "earned by".
  - **Unearned:** `GameFontDisable` and a desaturated icon.
  - **Special cards:** a ◇ card adds a grey line naming what it waits on. Chapter cards show the chapter emblem, and a Feat of Strength shows no number.
- **Criteria.** A click expands the card.
  - A count shows a thin bar, gold while filling and green when full, on `bonusobjectives-bar-glow` (KP:241).
  - A list shows checkmarks, and a meta lists its feats as links.
  - No bar is ever a pity meter (`brief.md#decided-lean-ups-2026-12-01`).
- **Summary page**, the default view: the last 5 feats, a Green `ColoredProgressBarTemplate` per category (UIS row 16), and the next three rungs as reward cards.
- **Milestones view.**
  - It lays the 22 rungs on the Path tab's reward-track art: `Legacy-Rewards-Tracker-Cards`, with `-Cards-Green` for the latest and `-Cards-Disable` for the future (UIS:251-261).
  - Points sit on the shield, so they never read as levels.
  - Hover names the reward and where it lives, for example "Brookwater · Arrange drawer". Power rungs say "power" in words.
- **Controls.** Search and a filter (All · Earned · Unearned · Tracked) on row 12, plus a Track toggle on each card.
- **Sounds.**
  - Open and close play 839 and 840, and tabs play 841 (UIS rows 1 and 5).
  - A toast click that opens Feats plays `ACHIEVEMENT_MENU_OPEN` 13832, and closing it plays 13833 (`blizzlike-ui.md:239`).
- **Unviewed** feats and rewards are marked as Blizzard marks unviewed Legacy Challenges (KP:301). The minimap button shows a static count badge and never pulses (UIS:440,449).

**The toast** (UIS row 19, K211). It rebuilds the achievement alert at 300×101.
- **Art:** `UI-Achievement-Alert-Background`, `UI-Achievement-IconFrame`, and `UI-Achievement-Shield-1` with the points, plus `-Glow-glow` and `-shine`.
- **Text:** "Feat earned" in `GameFontBlackTiny`.
- **Sound:** 878. Retail's 12891 is absent in Forever (`blizzlike-ui.md:241`).
- **Timing:** 0.2 s in, 4.05 s held, 1.5 s out. Mouse-over pauses it (UIS:409-410).
- **One toast per feat,** one on screen at a time, queued (UIS:419).
- **A crossed rung** is the toast's last line ("Milestone 550: +1 talent point"), never a second frame. A meta's toast names its reward, and a Feat of Strength's hides the number.
- **Batched in combat.** Feats earned in combat, inside an instance, under an addon restriction or behind a game dialog are held (UIS:420). When that lifts, they come out together as one batch toast ("4 Feats earned · 35 points"), whose lines open their cards.
- **Credit from before install never toasts.**
- **Clicks:** a left-click opens the feat, and a right-click dismisses it.
- **Option** (UIS row 27): Feat toasts All (the default), Milestones only, or Off.

**The tracker** (KP's K110, K213).
- **Pins.** A pinned feat takes one of the three suggestion lines, so the tracker never exceeds 5 lines. Up to 3 feats can be pinned.
- **The line** shows the criteria count with the thin bar, for example "Lunkers on 3 / 5 pages", and never a pity counter.
- **Next unlock.** The tracker's next-unlock line may name the nearest feat or rung within reach.

**Elsewhere.**
- **Trip summary.** Its footer adds "Feat: Ten Legends (+25)" (K112).
- **The Reef's growth** plays Curator's SpellLevelUp burst, kit 6375 (`boss-and-shore-assets.md:365`). It plays once, the next time that chamber is on view, and skipping it loses nothing.
- **Titles** show in the Path header.

## 9. Social: guild comparison and showcase

Social is decided from the start (`owner-forks.md#decided-social-2026-12-01`), with the decided fallbacks (`owner-forks.md#decided-social-fallback-2026-12-01`). Every value is labelled self-reported, and received data never changes the receiver's list (GDD:605-606).

- **HELLO** carries the total and the worn title (K212). The total fits 2 bytes and the title index 1 byte, about 3 B on top of DS K87's crest and Depths count, within K67's estimates. The Guild Waters card reads "Keeper 23 · 31 species · 512 Feat points · Aquarist" under your Standard and crest (UIS row 26).
- **Guild comparison.**
  - **Sorting.** The Aquarists tab gains a sortable Feat-points column.
  - **Compare Feats.** Its right-click menu (UIS row 12) offers "Compare Feats". That opens the Feats tab in comparison mode, as WoW's achievement comparison does: a second checkmark column on each card, and category bars side by side.
  - **The FEATS message** goes on WHISPER (P20). The request is about 12 B; the reply is about 48 B. It carries a bitfield over the stable feat IDs (152 bits, about 28 base64 characters), the total, the title, the crest and three showcase IDs.
  - **Rate:** at most one reply per requester every 2 min, as VISIT's rate in K67.
- **Showcase.**
  - **Pinned feats.** You pin up to 3 feats. They show on your Guild Waters card, at the head of a comparison, and in VISIT.
  - **The Reef in visits.** A VISIT reply adds the Heritage Reef stage (+1 B), so guildmates who visit your showcase chamber see your Reef, your crest and your Dwarven sign if you earned it.
- **Brag tokens.** You paste a plain-text token such as "[Feat: Ten Legends]", and guildmates' chat filters render it (P17; GDD:579).
- **FEED** is opt-in on both sides and batched as K67 sets. It posts only metas, the three capstones and the top rung, which is guild news, never every feat. A guild once dropped Curator over alerts it couldn't mute (GDD:578).
- **Fallbacks.**
  - If sending fails, you watch only: you still see guildmates' HELLO totals and titles, and tokens and export strings still work. Comparison waits, labelled.
  - If whispers alone fail (P20), comparison shows HELLO's summary only.
  - Trial and Veteran accounts lose only the Guild Waters chapter and First Past the Post, all zero-point.

## 10. Data model

```lua
AzerothAquariumDB.feats = {               -- account-wide (owner-forks.md#decided-tank-scope-2026-12-01)
  v      = 1,                             -- Data/Feats.lua version; a bump re-runs the derive pass
  earned = { [featId] = { d = serverDay, by = "First-Last", r = true } },  -- r: credit from before install
  crit   = { [featId] = { [index] = true } }, -- only list criteria the sim cannot derive (holidays, bosses)
  rungs  = { [n] = serverDay },           -- stored when crossed; a retune never takes one back
  seen   = { feats = { [featId] = true }, rung = 0 },   -- unviewed marks
  track  = { featId, featId, featId },    -- tracker pins (K213)
  show   = { featId, featId, featId },    -- showcase
  title  = titleId,                       -- worn title; the crest stays DS's field
  retro  = { ["First-Last"] = serverDay },-- characters already scanned at first login
}
```

- **Stable IDs.** Feat IDs are integers in a pure `Data/Feats.lua`, never renumbered. Names are display strings, never keys.
- **Derived, not duplicated.**
  - Points, category counts and the bar are derived from `earned`, so retuning a threshold needs no point migration (C:476).
  - Counters come from sim state the tank already keeps: Codex, residents, ledgers, `depths`.
- **Modules.**
  - `Sim/Feats` is pure: it evaluates criteria and derives the ladder, and it replaces GDD §10's `Sim/Tidemarks`.
  - `Adapters/Deeds` reads SK, Q, R, E, TI and ST.
  - `UI/Feats` draws the tab and the toast.
- **Migration** at the next schema bump, with a test. GDD's `tidemarks = { deeds, claimed }` and KP's `feats = { [featId] = serverDay }` map deed IDs to feat IDs, and claimed thresholds re-derive as rungs. Seeded catches (K70) earn feats but no XP.
- **Size:** about 152 × 20 B, roughly 3 KB.

## 11. Constants: what this replaces, and K201-K213

| Item | Status | Here |
|---|---|---|
| K39 Tidemark thresholds and rewards (GDD:178) | superseded | K205, K206, K208 |
| K58 Tidemark deeds, 59 worth 109 (GDD:197) | superseded | §3. All 59 survive. Four change their measure: "each further chamber" becomes full size (K108 opens chambers by level); "5 zone themes" becomes postcards; "3 reputation themes" becomes 3 home cities at Honored; "10 nights in an inn" becomes 10 server days. "A tournament fish" stays where K103 moved it |
| K103 Feat values and XP (KP:315) | amended | K201, K203 |
| K55; K106 talent points (KP:318) | amended | 46 from levels, plus 2 from rungs 12 and 19 |
| K59 croaker gate | amended | Rung 6 (200 points), replacing 25 Tidemarks |
| K109 former Tidemark rewards (KP:321); KP fork 5 | superseded; reopened | The croaker → rung 6; the Reef → the ladder; "Aquarist" → rung 3; the top title → rung 22. Ranks keep title colour, pantry tier, chamber deed and choice (KP §4.1). Level 14 becomes an ordinary level (fork 2) |
| DS K85, §2.6 Depths Feats | amended | Rescaled to 5 / 10 / 25. They score toward the ladder and power (fork 3) |
| DS K87 crest | extended | Rung 11 adds the banner and the first emblem; metas add emblems |
| GDD §6.6 Tidemarks, §8 Keeper screen, §9 `tidemarks` | superseded | §3-§4, §8, §10 |
| UIS Feats tab (UIS:272-276) | amended | Tree, summary and milestones views; the bar aims at the next rung |
| HELLO (GDD:587, K67) | extended | K212 |

| K | Constant | Value (provisional) |
|---|---|---|
| K201 | Denomination | 5 / 10 / 25 / 50 (three capstones). 0 for chapters (Seasons, Guild Waters, Night Watch) and Feats of Strength. ◇ feats score but sit outside the reachable base |
| K202 | The list | 152 entries: 128 scoring feats in 8 categories (9 metas, 10 ◇), 12 chapter feats (2 metas), 12 Feats of Strength. 1,785 points; reachable 1,605; fishing and tank 1,275 |
| K203 | Feat XP | 3 Keeper XP a point. Paid at once for the six water categories and the Depths' fishing feats; banked (K104) for Azeroth and the Depths' kills and sightings. Chapters, hooks and Feats of Strength pay 0. Seeded catches (K70) earn feats but no XP. `tools/pacing.lua` re-checks K113 targets 1-2 |
| K204 | Credit from before install | At each character's first login, out of combat and outside instances: SK, R, Q (P22), Legacy criteria (P27), TI (P29), ST. One login-ledger line, no toasts. It may cross cosmetic rungs silently |
| K205 | Ladder | 22 rungs at 30 / 60 / 100 / 140 / 170 / 200 / 250 / 300 / 360 / 420 / 480 / 550 / 610 / 670 / 730 / 790 / 850 / 900 / 950 / 1,000 / 1,050 / 1,100. Granted at once, stored, never revoked, never a choice. The top title is the owner's to name |
| K206 | Power rungs | The croaker at rung 6 (200). +1 talent point at rung 12 (550) and rung 19 (950), for 48 at the cap |
| K207 | Ladder targets | The seven invariants in §4, checked by `tools/pacing.lua` at C = 30 / 40 / 80 / 120. Thresholds move; values never do |
| K208 | Heritage Reef | 6 stages at rungs 1, 5, 9, 14, 17 and 22. One 8-Comfort centrepiece (K36) in no set, at most 4 actors (K34); Brookwater first, and movable |
| K209 | Metas | A curated 4-7 feats. Each pays a title, a crest emblem and one keepsake. 100 % of a category adds only a gold check |
| K210 | Feats of Strength | 0 points; hidden until earned; never in a meta or rung; always earnable |
| K211 | Toasts | UIS row 19. One toast per feat, one on screen; a crossed rung is a line on it; held feats come out as one batch toast; credit from before install never toasts. Option: All / Milestones only / Off |
| K212 | Social payloads | HELLO +3 B (total, title). FEATS request about 12 B, reply about 48 B, at most one per requester every 2 min. VISIT reply +1 B (Reef stage). FEED: metas, capstones, top rung |
| K213 | Tracker pins | Up to 3 feats, each taking a suggestion line inside K110's 5. Never a pity counter |

## Forks for the owner

Until the owner answers, the design follows each recommendation as DEFAULT (unconfirmed).

1. **The denomination (K201).**
   - **A. WoW's 5 / 10 / 25 / 50, with 0 for chapters and Feats of Strength** *(recommended)*. It reads as a score at a glance, and it can't pass for Forever's spendable Legacy Points.
   - B. Keep K103's 1-4. That gives fewer distinctions, and it looks like a currency.
2. **Power on the ladder (K206; this reopens Keeper's Path fork 5, whose recommendation was the opposite).**
   - **A. The croaker and +2 talent points at rungs 6, 12 and 19, read from the one total** *(recommended)*. That is K39's own budget, rungs you use as well as see. A veteran's credit can bring the croaker in session 2, never at minute 0.
   - B. The same rungs, read from fishing-and-tank points only. Power follows real fishing, but the tooltips need a second count, and power rungs can land out of order.
   - C. A cosmetic-only ladder. K109 stands: the croaker at level 14, and the +2 retired.
3. **What carries points (K201; DS K85).**
   - **A. Seasons, Guild Waters and Night Watch are zero-point chapters with their own titles, and the Depths score** *(recommended)*. One number, so a Trial account or an off-season login sees the same ladder. Dungeons bolster the tank, as the owner asked of the Depths.
   - B. The Depths become a zero-point chapter too, as the collector proposed. Dungeons then never move the ladder.
   - C. Seasons and Guild Waters keep WoW-style points for cosmetic rungs only. That is closer to WoW, but it puts two totals on screen.
4. **The Heritage Reef (K208; K109).**
   - **A. Six stages on the ladder** *(recommended)*. Levels grow what the tank can do; Feats grow what it shows.
   - B. On the Keeper ranks, as K109 has it. The ladder then needs six other headline rewards.
5. **The top, and players who never breed (K205).**
   - **A. 22 rungs to 1,100, landing about day 65 at C = 40** *(recommended)*. That is after the one-time sinks and before Master Keeper. Breeding and the Depths are each a road to the top; skipping both takes about 95 % of everything else.
   - B. The same 22 rungs rescaled to a top of 1,000. A never-breeding angler with Cooking then reaches it at 87 %, but it lands about day 53, before the sinks are bought.
   - C. 12 rungs: the Reef, the titles and power only.
6. **Name the top title (rung 22).** K39's last title is the owner's to name (KP §4.5).
   - **A. "Tide-Crowned %s"** *(recommended)*, which matches the Great Pearl crowning the finished Reef.
   - B. "%s the Reefwarden".
   - C. A name of the owner's own.
