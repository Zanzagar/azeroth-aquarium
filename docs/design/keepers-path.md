# Keeper's Path: the level-up progression

Date: 2026-12-01 · Status: design addendum amending GDD §6.6, under docs/design/brief.md#decided-level-progression-2026-12-01

## How to read

- **What this is.** The owner asked for "a level-up kind of progression system (for talent points, tank expansion, nice goals to meet with xp and currency to promote growth with gameplay -- i liked this part of what curator was doing so there is always something exciting to be progressing toward with in-game actions both directly related to and adjacent to fishing)" (`brief.md#decided-level-progression-2026-12-01`). This addendum designs it by extending GDD §6.6 (`D/gdd.md:402-458`). Every mechanic here is **DEFAULT (unconfirmed)** except what a decided anchor cited beside it settles, and no `Decided:` trailer may point at a DEFAULT (`D/README.md:8-9`). The owner's round-3 answers settled where power comes from: Keeper levels hold all of it, so the croaker joins at level 14 and talent points come only from levels (`owner-forks.md#decided-power-from-levels-2026-12-07`). It adds no decision anchors.
- **Tags.** **V** VERIFIED: read at the cited line in Blizzard's Forever UI source, a DB2 row for build 71139, the ForeverAPI dump, or working addon code. **L** LEAD: an author's comment, a wiki or a guide. **I** INFERRED: reasoning, including every number from the pacing model. A cited research line inherits that document's tag. Untagged sentences are this design's proposals.
- **Numbers.** Every number is provisional. This doc's block is K101-K199; K101-K115 are in use (§6). Older K-codes are the GDD's (`D/gdd.md:128-209`). C is catches per fishing hour; times are played hours under the owner's 2 h a day (`owner-forks.md#decided-session-length-2026-12-01`).
- **Blizzard art and sound.** Every atlas, fileID and sound kit named here appears in Blizzard's Forever UI source, in `R/wow-assets.md`, in `R/blizzlike-ui.md`, or in DB2 for 71139. Anything else says "needs client probe". Curator (All Rights Reserved) and Peg'gul (FlightMinigames, no licence file) are studied for patterns only; no code, text or media is copied.
- **Sibling documents.** `D/ui-style.md`, the binding style guide (`brief.md#decided-blizzlike-ui-2026-12-01`), landed while this addendum was being written. §4-§5 follow it, and it defers mechanics to this file (`D/ui-style.md`, "What this guide amends", item 6). The Feats bar aims at the next point milestone (feats.md §8). `D/depths-and-shores.md` now exists, and `D/depths/bestiary.md` is a pitch in progress; both are referenced by name only. The owner approved the ui-style amendments this doc flagged (`owner-forks.md#decided-ui-style-amendments-2026-12-07`): ui-style.md now names the talent trees as §4.2 does, and its row 35 is the goal tracker (§5.1).

| Alias | Absolute path |
|---|---|
| `D/`, `R/`, `REPO/`, `AA/` | `/home/corey/projects/azeroth-aquarium/docs/design/`, `.../docs/research/`, `/home/corey/projects/azeroth-aquarium/`, `.../AzerothAquarium/` |
| `UI/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/` (Gethe/wow-ui-source `forever` @ d9c22e3, 1.60.1 71139) |
| `CUR/`, `FMG/` | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/Curator/`, `.../AddOns/FlightMinigames/` (Peg'gul is `FMG/Games/PegCraft/`) |
| `DB2` | `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/UiTextureAtlasElement_71139.csv` and `UiTextureAtlasMember_71139.csv` (wago.tools, build 1.60.1.71139) |
| `SC/` | `/home/corey/.cache/azeroth-aquarium-scratch/keepers-path/`: `pacing.py`, `final.py` and `cap60.py` (the throwaway pacing model behind §2, §6 and fork 2), `atlas_q.py` (the atlas check against `DB2`) |

Aliases are local to this doc. Lines of `D/gdd.md` and `D/ui-style.md` are as of commit `f53d9cc`, because later passes move them; a cite by section or row reads the current file.

## Summary

- **One spine, not a new system.** The Keeper's Path is GDD §6.6 made into a full level-up track. It keeps the Keeper levels, ranks, talents, orders and Codex, and folds the Tidemark deeds into Feats (`brief.md#decided-lean-ups-2026-12-01`). It adds no currency: Glimmer stays the only one.
- **Levels 1-50**, account-wide like the tank. A new curve (K101) makes the early levels fast and gives the late levels a long tail. At C = 40 the cap takes about 279 played hours, or 140 days at 2 h a day. At C = 120 it takes 132 h, after every one-time sink is bought. [I, model]
- **Fishing XP is uncapped.** Catches, skill-ups, Codex stars, Lunkers, Legends, care, breeding, orders and fishing Feats pay directly.
- **Adjacent XP goes into a Wayfarer bank.** Cooking, inns, new zones, quests, dungeon and raid bosses and reputation fill it, and it pays out only as catches earn XP, never more than 1:1, like rested XP. That makes fishing the largest XP source by construction at any C, our reading of "Fishing stays the centre" (`owner-forks.md#decided-beyond-fishing-2026-12-01`). The bank replaces K38. Holidays and guild social pay no XP, because power never rests on seasonal or social content (`owner-forks.md#decided-ground-rules-2026-12-01`; `D/gdd.md:452,610`).
- **Every level pays something listed in advance.** That means a talent point from level 5, a Glimmer purse, and the GDD's unlocks.
- **Milestones pay more.** Every 5th level offers a pick-1-of-3 that is drawn once, stays fixed and is never rerolled; it comes only at milestones, as the owner decided (`brief.md#decided-lean-ups-2026-12-01`). Ranks add a title. Chamber deeds open Saltreach, the Twilight Grotto, the Wildwater Basin and the Tidal Court at levels 10, 20, 25 and 30, and later the Shore.
- **Always a next goal.**
  - A Blizzard-style goal tracker shows the next level, the next unlock and three suggestions for the water you are fishing.
  - A short rebuild of Blizzard's own level-up banner celebrates each level.
  - The trip summary carries an XP line.
- **Lean and Blizzlike.**
  - No daily login reward, streak or appointment. The banked daily order is decided (`owner-forks.md#decided-orders-cadence-2026-12-01`). Breeding's clocks and the ray seer count played hours (K5, K18, K19, K59; `owner-forks.md#decided-played-hour-breeding-2026-12-07`). The server-day clocks left are the respec fee's fall over 30 days (K55) and the Wildborn echo's 30 days (K45).
  - No pop-up windows, but for one panel, once, after the first fish (`owner-forks.md#decided-line-home-2026-12-25`). Nothing earned is ever lost; weekly allowances reset with the week, as weekly orders do.
  - Pity shows on hover only (`brief.md#decided-lean-ups-2026-12-01`).
  - All art and sound are Blizzard's own Forever atlases and kits.

## 1. How the Path relates to the GDD

**Where owner decisions override the computed brief.**

| The brief asked | The owner decided | So this addendum |
|---|---|---|
| A pick-1-of-3 offer on every level | "Pick-1-of-3 reward choices only at milestone levels (for example every 5-10 levels)" (`brief.md#decided-lean-ups-2026-12-01`) | Offers at levels 5, 10 … 50; ordinary levels pay a talent point, Glimmer and their listed unlock (§4) |
| A Tidemarks track beside the levels (GDD §6.6) | "Tidemarks fold into Feats. One WoW-style achievement list with titles; no separate deed track" (`brief.md#decided-lean-ups-2026-12-01`) | K58's deeds become Feats that pay XP (feats.md K201, K203); K39's track retires and each of its rewards is re-homed (K109) |
| XP from holidays and guild social | Seasonal content carries no power (`owner-forks.md#decided-ground-rules-2026-12-01`); the GDD keeps power off social Feats (gdd.md §6.10; feats.md §7) | 0 XP; cosmetic Feats only |
| Visible pity everywhere (GDD K15) | "Pity meters only on hover" (`brief.md#decided-lean-ups-2026-12-01`) | The tracker never shows a pity counter |
| Curator's daily inn stamp (`R/curator-addon.md:175,415`) | No daily login rewards or streak pressure; no extra currencies (`brief.md#decided-lean-progression-2026-12-01`) | Inns pay rested hours (K31) and one-time Feats, never a daily XP drip |

**Amendment table.** Kept = unchanged; amended = changed here; superseded = replaced by a K1xx.

| GDD item | Status | Keeper's Path treatment |
|---|---|---|
| Levels 1-50, ranks at 1/10/20/30/40 (K57, `D/gdd.md:196`) | kept | Same cap, ranks and gates. The cap title is named Grand Keeper (§4.5) |
| XP curve K27 `25 + 12·L^1.5` (`D/gdd.md:166`) | superseded by K101 | With the Path's new sources, K27 would bring level 10 at 2.2 h and level 30 at 50 h at C = 40, against the GDD's 4.2 h and 67.7 h (`D/gdd.md:341,348`). K101 keeps the first sessions lively and puts levels 20-30 back where the GDD had them (§2) [I] |
| XP sources K28 (`D/gdd.md:167`) | kept, extended | K102 adds Lunkers and Fishing skill-ups, feats.md K201 and K203 add Feats, K104-K105 add adjacent play |
| Activity XP cap K38: non-fishing XP ≤ 25 % of a server day (`D/gdd.md:177`) | superseded by K104 | Under K38, a boss killed before you fish pays nothing. The bank pays it later, through catches (fork 1) |
| Tidemark thresholds K39 (`D/gdd.md:178`) | superseded | Levels hold all power and Feats hold looks (`owner-forks.md#decided-power-from-levels-2026-12-07`). The croaker joins at level 14 (K109), and K55's +2 talent points retire. The Heritage Reef, "Aquarist" and the top title are Feats point milestones (feats.md K205, K208) |
| Talent points and respec K55 (`D/gdd.md:194`) | amended | 1 point a level from 5, so 46 at the cap; the respec fee falls from 2,000 to 200 Glimmer over 30 days, as before |
| Talent trees K56 Husbandry/Trade/Lore (`D/gdd.md:195`) | amended | The same effects regrouped as Husbandry / Angling / Aquascaping, in six tiers (§4.2) |
| Tidemark deeds K58 (`D/gdd.md:197`) | folded into Feats (feats.md §3; K103 is superseded by feats K201, K203) | Each deed becomes a Feat on WoW's 5 / 10 / 25 / 50 (feats.md K201) |
| Unlock ladder (`D/gdd.md:406-417`) | kept, extended | §4.1 lists all 50 levels. "Every level grants something listed in advance, as trainers do" (`D/gdd.md:406`) |
| Chambers "open at" in K26 (`D/gdd.md:165`) | amended by K108 | A level grants the chamber's deed with 2 free slots; the paid tiers are unchanged |
| Orders K29 (`D/gdd.md:168`; `owner-forks.md#decided-orders-cadence-2026-12-01`) | kept | These are the Path's "goals with XP and currency" (`brief.md#decided-level-progression-2026-12-01`). They ask only for fishing and tank acts (K105) |
| Codex, stars, Legends (K12, K40; `D/gdd.md:464-473`) | kept | The largest lump XP, and the source of the tracker's suggestions |
| Trip summary K48 (`D/gdd.md:187`) | extended by K112 | Adds the XP line |
| Pantry rank key K53 (`D/gdd.md:192`; `owner-forks.md#decided-food-pantry-2026-12-01`) | kept | Ranks still open food tiers 2-5 |
| Rested hours K31-K32 (`owner-forks.md#decided-rested-spend-2026-12-01`) | kept | Rested hours pay Glimmer and Wayfarer XP pays XP; both are spent only at the water |
| Release ladder R1 "levels 1-10 without talents", R2 talents and Tidemark deeds (`D/gdd.md:883,890`) | kept | R1: K101, direct XP, the XP bar, the banner and the trip XP line. R2: talents, Feats, offers, tracker and bank. R6: chamber deeds. R7: adjacent sources, except raid bosses. R9, the Depths right after v1.0 (`owner-forks.md#decided-depths-after-v1-2026-12-07`): raid bosses, once P30 passes, and the Depths' feats |

## 2. Levels, the curve and account-wide progress

**The curve (K101).** XP to the next level = `50 + 15·L^1.5`, with the cap at 50 (K57). The constant term weights the early levels most: L1→2 costs 65, L5→6 costs 218, L20→21 costs 1,392 and L49→50 costs 5,195. Cumulative totals: L5 455, L10 2,115, L20 11,019, L30 29,805, L40 60,781, L50 105,879, which is ×1.26 of K27 at the cap and ×1.36 at L10 [I, `SC/final.py`].

**Played hours to each level.** These come from a throwaway model over §3's sources, 2 h a day [I]. Breakdown: catches C·(3.4 + 1 restock) (`D/gdd.md:312`); Codex XP from K35 (`D/gdd.md:174`), whose 80 an hour for the first 20 h is split here into the starter page's 160 XP of lumps plus 60 an hour, then 50 and 25; orders 62.9 an hour from level 5 (K29 at 2 h a day); care 4; breeding 12 an hour from 3 h and 25 an hour from 30 h; visitors 6 an hour from Keeper 8 to 60 h; Lunkers at 0.4 % of catches; the K103 Feats at their expected hours; skill-ups as below; the Wayfarer inflow as in §3.3.

| Level | C = 30 | C = 40 (owner) | C = 80 | C = 120 | Days at 2 h (C = 40) |
|---|---|---|---|---|---|
| 5 (talents, orders, first choice) | 0.4 h | 0.3 h | 0.3 h | 0.2 h | day 1 |
| 10 Journeyman | 3.7 | 3.2 | 2.0 | 1.4 | day 2 |
| 15 (Legend trails) | 11.2 | 9.7 | 6.3 | 4.5 | day 5 |
| 20 Expert | 24.3 | 21.0 | 14.4 | 10.7 | day 11 |
| 25 | 46.4 | 40.0 | 26.3 | 20.0 | day 20 |
| 30 Artisan | 76.1 | 65.9 | 43.4 | 32.6 | day 33 |
| 35 | 117.6 | 100.7 | 66.3 | 49.8 | day 51 |
| 40 Master Keeper | 172.6 | 148.8 | 95.7 | 71.6 | day 75 |
| 45 | 241.6 | 207.4 | 133.6 | 98.7 | day 104 |
| 50 Grand Keeper (cap) | 325.4 | 279.4 | 178.8 | 131.9 | day 140 |

(K101, from the throwaway model `SC/final.py`; `tools/pacing.lua` regenerates it: consolidation D57)

**What the table says** [I]:
- **Early fast.** Level 2 comes on catch 1, as in GDD §6.12 (`D/gdd.md:633`), and level 3 with the Elwynn page ★★ at about 6 min. For the owner, at C = 40 with his Cooking 300 Feats banked at install (K104), levels 4, 5 and 6 land at about 9, 20 and 37 min, and level 9 at about 2 h. Without any skill-up XP, which is unmeasured (`D/gdd.md:627`), level 5 lands at 22 min and level 8 at about 2 h. At C = 30 with no bank and no skill XP, level 5 lands at 35 min and level 7 at about 2 h. So the first session gains at least five levels at every C.
- **Mid-game steady.** At C = 40, levels 15-20 take about one session each and levels 25-30 about 2.6 sessions each.
- **Long tail.** Levels 45-50 take about 7 sessions each at C = 40 and 3.3 at C = 120. Codex stars, Lunkers, Legends, chambers, orders and Feats fill the gaps between them (§5).
- **The gates still fit.** Keeper 15 opens the Legend trails after the first-Epic pity cap at every C: 9.7 / 6.3 / 4.5 h against 6.3 / 3.1 / 2.1 h (`D/gdd.md:342`). Gates through level 30 land before the Glimmer for what they gate. For example, Saltreach's paid tier (8,400) is affordable at about 21.7 h at C = 40 (`D/gdd.md:346`), against level 10 at 3.2 h. Level 36 (the tide spirit, companion slot 4) lands at about 110 h at C = 40, after the GDD's 42,000-Glimmer purchases begin (the Tidal Court at 83.3 h: `D/gdd.md:349`). So it can bind there, as it already could under K27; at C = 120 it lands first (53 h against 62.8 h). Journeyman stays inside "a first long weekend" (K69, `D/gdd.md:208`).
- **Against K27.** With these sources, K27 would reach level 30 at 50 h and the cap at 215 h at C = 40. K101 restores the GDD's mid-game (level 30 at 65.9 h against the GDD's 67.7 h: `D/gdd.md:348`) and lengthens the tail.

**One account, one Keeper.** The aquarium is account-wide (`owner-forks.md#decided-tank-scope-2026-12-01`), so the Keeper is too: one level, one talent build, one Feat list, one bank, one set of offers, kept in `AzerothAquariumDB.keeper` (`D/gdd.md:736`). How alts contribute:
- **Catches.** Every character's confirmed catches pay in full, at any character level or skill. Curator's grey-level lockout and its alt penalty both drew complaints, and the penalty was removed (`R/curator-addon.md:121,282,432` V/L).
- **Skill-ups.** Fishing skill-ups pay only above the account's best skill, so levelling an alt's Fishing from 1 to 75 again pays nothing extra (K102). That alt's catches still pay.
- **One-time credit.** Species, stars, Feats, zones, standings and first boss kills count once per account. Forever's Legacy points never pay twice across characters (`R/wow-progression-systems.md:84` L).
- **Weekly allowances** (K105) are per account, so five alts cannot multiply them. A quest pays on each character's first turn-in, within the shared allowance.
- **Retroactive credit.** Credit from before install arrives through Feats at each character's first login (feats.md K204): skills, standings, quest 6607, dungeon clears from Legacy criteria and the Master Angler title. Their Feat XP banks past the cap (K104). Nothing from before install pays Glimmer. Standings held at install pay no per-standing XP (§3.2), and Fishing points from before install pay no per-point XP (K102): progress from before install counts through Feats only.
- **Trial and Veteran accounts** cannot send addon messages (`R/forever-api.md:287` L). Nothing in the Path needs sending.

## 3. XP sources

### 3.1 Direct: fishing and the tank (paid at once, uncapped)

| Source | Client signal | XP (K) | Cap or diminishing return |
|---|---|---|---|
| Catch | `CATCH_CONFIRMED` from `Adapters/Catch`: `LOOT_READY` + `IsFishingLoot()`, committed on its `CHAT_MSG_LOOT` receipt (`R/forever-api.md:7` V code; never yet seen on a fishing window: P1, `D/gdd.md:218`) | 3, +1 per grade above Sound; restocking +1 (K28, K11) | None: fishing is the centre. An unconfirmed catch pays nothing (`D/gdd.md:219`) |
| Fishing skill-up | `GetProfessions()` 4th return → `GetProfessionInfo`, refreshed on `SKILL_LINES_CHANGED` (`R/forever-api.md:181,185` V); Fishing 1/75 read in our capture (`REPO/fixtures/captures/capture-20261201-043743-1.lua:128-150`, client-verified) | 5 per point above the account's best (K102) | 1,500 in all. **Assumption:** skill-ups per catch are unmeasured (`D/gdd.md:627`), so no target depends on this source (§2) |
| New species | Codex, on a confirmed catch (pure) | 40 (K12) | Once per species. Seasonal fish pay 0 (K12, `D/gdd.md:151`) |
| Codex stars | `Data/Pages` maps the uiMapID from `C_Map.GetBestMapForUnit` to a page ID (`R/forever-api.md:270` V; gdd.md §6.7) | ★ 40 / 250 / 500 by band; ★★ ×2 (K12) | Once per page |
| Lunker | tank-side roll on a home-water catch (K41) | 100 (K102) | Bounded by its 0.5 % odds and the pity cap (K41, K15) |
| Legend | the page's trail (K40) | ★★★ = 5× the star (K12) | Once per page |
| Care | a Feed click in our UI | 1 (K28) | 10 an hour. Companion feeding pays nothing, so the tank never levels itself |
| Breeding | our Spawning screen | spawn 20, hatch 15 a fry, fry grows up 50 (K28) | Bounded by Nursery slots and growth time (K18, K19, K23) |
| Visitors | our visitor roll | 25 on a first visit (K28) | Once per visitor |
| Orders | drawn from server time (`R/fishing-log-addon.md:127` V) | weekly 3 × 200, daily 40 banking up to 3 (K29) | As decided (`owner-forks.md#decided-orders-cadence-2026-12-01`); only fishing and tank tasks (K105) |
| Feats: fishing and tank | feats.md's list (K202): Angling (its zone feats AN9-11 included), Codex, Rarities, Bloodlines, Aquarium and Collections, plus the Depths' fishing feats | 3 per Feat point (feats K203) | Once per account |
| Extravaganza and derbies | catches during them; `QUEST_TURNED_IN` 8193 for a win (`R/forever-fishing.md:92` L; event plain 53/53: `R/instance-signals.md:172` V) | catches pay as catches; a win is the Feat of Strength FS1 (feats.md §6), which pays no XP | No bonus for the window, which would be appointment FOMO (`D/gdd.md:48`). No derby-finish bonus, which would be social (`D/gdd.md:610`) |

### 3.2 Adjacent: life in Azeroth (into the Wayfarer bank, K104)

| Source | Client signal | XP banked (K105) | Allowance |
|---|---|---|---|
| Cooking skill | `GetProfessions` → `GetProfessionInfo` (`R/forever-api.md:185,189` V) | the Cooking Feats AZ1-4 (feats.md), at 3 XP a point (K203) | Once per account, retroactive |
| Inns and rested | `IsResting`, `PLAYER_UPDATE_RESTING` (`R/curator-addon.md:269` V code); logout state needs P9 (`D/gdd.md:800`) | No XP for a night: rest pays rested hours (K31). Hearthside (feats AZ8: 10 zones where you logged out resting), at 3 XP a point | One-time only; no daily inn XP (`brief.md#decided-lean-progression-2026-12-01`) |
| First zone visit | `ZONE_CHANGED_NEW_AREA`, then `C_Map.GetBestMapForUnit`, re-read after a delay because zone text is stale (`R/forever-api.md:269-270` V) | 40 | Once per uiMapID per account |
| Quests | `QUEST_TURNED_IN` (questID; plain 53/53: `R/instance-signals.md:172` V probe); repeatables skipped via `C_QuestLog.IsRepeatableQuest` (`R/curator-addon.md:258` V code) | 12 | First turn-in per character; 25 a week per account |
| Dungeon bosses | `ENCOUNTER_END` with `success == 1` behind `issecretvalue` (plain 26/26: `R/instance-signals.md:9,108` V probe); IDs from DungeonEncounter DB2 (`R/instance-signals.md:132-140` V); never `BOSS_KILL`, names or GUIDs (`R/instance-signals.md:10,222` V) | 30; a dungeon's final encounter 60 | Each encounter once per account per week; 10 kills a week. The first kill's relic set stays an unlock (K65) |
| Raid bosses | Same event. Raids are unprobed (`R/instance-signals.md:147` V absence) and open 9 Dec 2026 (`R/instances-and-bosses.md:7` V); needs client probe P30, so this row arrives with R9 (`D/depths-and-shores.md` §7.1 R9, §7.2 P30) | 60 | 6 a week |
| Reputation | `UPDATE_FACTION` → `C_Reputation.GetFactionDataByID` (`R/instance-signals.md:174,176` V probe), built in full to pass P13 at 71139; the row waits, labelled, only if P13 truly fails (`owner-forks.md#decided-round2-confirmed-2026-12-07`) | Friendly 40, Honored 60, Revered 90, Exalted 150 | The first time per faction per account. Standings held at install pay no per-standing XP; they count through retroactive Feats (feats.md K204) |
| Other adjacent Feats | The rest of feats.md's Azeroth category (AZ5-AZ7, AZ9-AZ17), such as the postcards, quest 6607 and standings; and the Depths' kills and sightings, such as Relic Hunter (DP20) | 3 per point (K203) | Once per account |
| Holidays | `C_Calendar.OpenCalendar` → `GetHolidayInfo` (`R/forever-api.md:268` V), built in full to pass P12; the labelled fallback, dates decoded from the client's Holidays DB2, ships only if P12 truly fails (`owner-forks.md#decided-round2-confirmed-2026-12-07`) | **0**: decor, visitors and a cosmetic Feat only | Seasonal content carries no power (`owner-forks.md#decided-ground-rules-2026-12-01`) |
| Guild social | our comms (P8, P20) | **0**: cosmetic Guild Waters Feats only | Power never rests on social Feats (gdd.md §6.10; feats.md §7); fork 6 |

**The bank's cap** (K104) is max(300, 1.5 levels). Only the weekly-allowance rows above (quests, boss kills) stop at it, and their allowance is not spent while the bank is full. Every once-only row (zones, standings, Feats) and all retroactive credit bank past it, so nothing earnable only once in play is ever lost; progress from before install counts through Feats (feats.md K204).

**XP earned inside instances.** The tank's sim pauses in instances, and the `Map` restriction is on there from entry (`R/instance-signals.md:8,59` V). So every banner and tracker change waits until the player leaves. A catch made inside still pays at once, because it is fishing.

### 3.3 Why fishing stays the largest source

- **Structurally, at any C.** Wayfarer XP pays out only alongside catch XP: each catch draws up to its own XP (catch + grade + restock) from the bank. So adjacent XP can never exceed catch XP, which is itself only part of the fishing XP, whatever C is (our reading of `owner-forks.md#decided-beyond-fishing-2026-12-01`). [I]
- **The allowances bound the inflow.** The recurring ceiling is 900 banked XP a week: 25 quests × 12 and 10 dungeon kills × 60 at most. R9 adds 6 raid bosses × 60, for 1,260. One-time zones, standings and Feats come on top. A 2 h-a-day angler earns 1,850 / 2,460 / 4,930 / 7,390 catch XP a week at C = 30 / 40 / 80 / 120 (14 h × C × 4.4). [I]
- **Typical play, derived from the table.** In weeks 1-4, assume 15 quests (180), two dungeon runs of three bosses each, the last a final encounter (2 × (30 + 30 + 60) = 240), five new zones (200) and one new standing (about 75): 695 a week. Weeks 5-12 drop to one new zone (535). Later weeks have 10 quests (120), the same two runs (240) and about 40 from reputation: 400 [I]. Under that assumption, Wayfarer XP is 11.8 / 10.5 / 7.5 / 5.8 % of all XP at C = 30 / 40 / 80 / 120. Catch XP alone is 41 / 46 / 59 / 66 %, the largest single source at every C. These shares are [I, `SC/final.py`], from before the dish cut; `tools/pacing.lua` regenerates them (consolidation D57).

## 4. Rewards

### 4.1 Every level, listed in advance (K106)

Every level from 5 adds **1 talent point** (46 at the cap). Every level pays a **Glimmer purse** of 10 × L: 12,740 Glimmer in all [I]. A milestone level's larger purse is its choice's Purse (§4.4). Levels 5, 10 … 50 also bring a **milestone choice** (§4.4).

**Rewards from later rungs.** A level reward whose system has not shipped yet (gdd.md §14) is still granted at the level, so nothing is missed. Wherever the reward is shown, it reads "arrives with Rn" until its rung ships, as a Feat reward does (feats.md §4). For example, in R1, Keeper 3's companion slot 1 reads "arrives with R2". Talents (§4.2), deeds (§4.3) and choices (§4.4) say how they apply this.

| Level | Brings (GDD gate cited, or new here) |
|---|---|
| 2 | Naming residents (K57) |
| 3 | Companion slot 1; the turtle steward goes on sale (K25, K59) |
| 4 | The Glass Tank goes on sale (K26) |
| 5 | Talents open; orders begin (K55, K29); **first choice** |
| 6 | The murloc gleaner goes on sale (K59) |
| 7 | The Reef Tank goes on sale (K26) |
| 8 | Visitors begin (K30) |
| 10 | **Journeyman Keeper**: title, pantry tier 2 (K53), **Saltreach deed** (K108), choice |
| 12 | Companion slot 2; the Grand Basin goes on sale (K25, K26) |
| 14 | **The croaker joins**, free (K109; formerly 25 Tidemarks; `owner-forks.md#decided-power-from-levels-2026-12-07`) |
| 15 | Legend trails (K40); the makrura valet goes on sale (K59); choice |
| 18 | The kelp tender goes on sale (K59) |
| 20 | **Expert Keeper**: title, pantry tier 3, **Twilight Grotto deed**, choice |
| 24 | Companion slot 3 (K25) |
| 25 | **Wildwater Basin deed** once its key is met (K26: a Wailing Caverns clear or 3 wild-water species), choice |
| 30 | **Artisan Keeper**: title, pantry tier 4, **Tidal Court deed** (or at 20 with its key: K26), choice |
| 35 | **The Shore's deed**, when that expansion ships (depths-and-shores.md §3.1, after v1.0); choice |
| 36 | Companion slot 4; the tide spirit goes on sale (K25, K59) |
| 40 | **Master Keeper**: title, pantry tier 5, choice |
| 45 | Choice |
| 50 | **Grand Keeper**: cap title, choice. Level 50 is the end (DEFAULT: consolidation §7.2, V25). No offer follows it: pick-1-of-3 comes only at milestone levels (`brief.md#decided-lean-ups-2026-12-01`). |

The other levels (9, 11, 13, 16-17, 19, 21-23, 26-29, 31-34, 37-39, 41-44, 46-49) pay their talent point and purse. Late in the game each of these stretches is three or four levels long, and the tracker's next-unlock line (§5.1) carries the player across it.

### 4.2 Talent trees: Husbandry, Angling, Aquascaping (amends K56)

**Shape.**
- **Tiers.** Each tree has six tiers. Tier n opens with 5 × (n − 1) points spent in that tree, as vanilla's 5-point tiers did (`R/wow-progression-systems.md:164` L).
- **Size.** Each tree holds 31 ranks, more than any build can fill, so a build is a choice (fewer points than the trees hold: `R/wow-progression-systems.md:171` I).
- **Respec** (K55). The fee falls over time, as Forever's own does (`R/wow-progression-systems.md:69` L). Talents are never wiped after launch; a rework comes with a free respec (`R/curator-addon.md:407` L).
- **What talents can touch.** Every effect is tank-side, because the addon cannot change loot (`R/wow-progression-systems.md:231` I). Effects sit under the ×4 cap (K42).
- **What they never do.** No talent changes XP, since XP potions are Curator's inflation (`R/curator-addon.md:427` V). No talent gambles, since the Gambler tree is an "Avoid" (`R/curator-addon.md:424` V).
- **Later rungs.** A node whose system has not shipped yet reads "arrives with Rn" (§4.1), and its effect starts with that rung. It still takes points, and they count toward its tier. Otherwise a tree could stall: before R7 brings rumours for Tall Tales, Angling's tier 1 has only Kindred Waters' 3 working ranks, short of the 5 that open tier 2 [I].
- **Names.** ui-style.md §3's Talents tab names the same three trees (`owner-forks.md#decided-ui-style-amendments-2026-12-07`).

Each of tiers 1-5 holds exactly 6 ranks and the capstone 1, so every tree holds 31. The ranks through tier n always total 6n, at least the 5n that open tier n + 1. A capstone costs 26 points (25 to open it, plus itself), so 46 points buy one capstone plus 20 elsewhere, and two capstones (52) never fit. Rank counts are in brackets; per-rank values are provisional. [K56] marks an effect taken from K56, which reaches at least its K56 value at full rank.

| Tier (points in tree) | Husbandry: care, growth, breeding | Angling: the catch side, Codex, Legends | Aquascaping: production, decor, chambers, visitors |
|---|---|---|---|
| 1 (0) | Hearty Rations: meals +5 % a rank (3) [K56]; Patient Waters: sulking starts 5 min later a rank (3) [K56] | Kindred Waters: Kinship +1 point per catch a rank (3) (K10); Tall Tales: one more rumour may hold at once, a rank (3) (K64) | Deep Floor: floor cap +10 % a rank (3) [K56]; Quick Hands: click in flight +0.05 a rank (2) [K56]; Wide Sweep: Sweep also gathers chambers off view (1) (K9) |
| 2 (5) | Brood Keeper: +1 roe (1) [K56]; Gentle Current: making up −3 min a rank (3) (K3); Careful Netting: a hatched fry arrives fed 10 min longer a rank (2) (K4) | Practised Eye: Prize-floor pity 30 → 25 (1) [K56]; Steady Line: catch Glimmer +1 a rank (2) (K11); Long Kinship: Kinship lasts 10 min longer a rank (3) (K10) | Shrewd Builder: chamber upgrades −2.5 % a rank (2) [K56]; Welcoming Waters: visitor rolls +10 % a rank (2) [K56]; Open House: visitors stay 10 min longer a rank (2) (K30) |
| 3 (10) | Swift Fry: growth −2 played hours of care once per fry (`owner-forks.md#decided-played-hour-breeding-2026-12-07`) (1) [K56]; Hardy Stock: Frail's penalty −3 points a rank (5) (K20) | Field Notes: Codex star Glimmer +10 % a rank (3) (K12); Lunker Lore: Lunker pity −25 catches a rank (2) (K15); Seasoned Hand: a Classic-only row turns optional after 125 catches, not 150 (1) (K61) | Stallholder: +1 stall slot (1) [K56]; Comfort Craft: +1 Comfort per chamber level a rank (3) (K36); Decorator's Eye: decor −5 % a rank (2) (K54) |
| 4 (15) | Nursery Wing: +1 Nursery slot (1) (K23); Fond Parents: a parent rests 2 played h less (1) (K18; `owner-forks.md#decided-played-hour-breeding-2026-12-07`); Bloodline Insight: roe previews show one more hidden trait a rank (2) (§6.5); Calm Waters: a Peckish fish produces +0.1 more a rank (2) (K2) | Legend's Pull: Legend roll ×1.05 a rank (2) [K56]; Sheen Seeker: sheen pity −25 catches a rank (2) (K15); Trophy Eye: Lunker weight +5 % a rank (2) (K41) | Tidy Shoals: Shoaling +1 % a rank (3) (K62); Habitat Lore: wrong salinity ×0.95, not ×0.9 (1) (K62); Lurker Warden: the Lurker's purse +25 % a rank (2) (K63) |
| 5 (20) | Lineage Lore: Study −10 % a rank (3) (K21); Mutation Watch: mythic-mark floor −25 roe a rank (3) (K17) | Home Waters: "while fishing" lasts 5 min longer a rank (2) (K46); Patient Angler: Legend guarantee −5 catches a rank (2) (K40); Second Chances: a get-away counts ⅝, then ¾, toward Tide's Favor (2) (K15) | Trophy Hall: Trophy Wall cap +2 % a rank (2) (K61); Grand Design: set bonus +1 % a rank (2) (K36); Reserve Keeper: +5 Reserve slots a rank (2) (K24) |
| 6 (25): capstone | Kindred Spawn: breeding pity 2 → 1 clutch (1) [K56] | Angler's Instinct: Lunker odds +0.1 point (1) [K56] | Master Aquascaper: +3 % per complete set, to 15 % (1) [K56] |

### 4.3 Tank expansion at milestone levels (K108)

- **A level grants a chamber's deed.** The new water opens with **2 free slots**, its theme and its water rule. Its paid tiers are unchanged and raise it to K26's capacities: Saltreach 2 → 6 for 8,400 Glimmer, then 8 / 10 / 12; the Grotto, the Wildwater Basin and the Tidal Court 2 → 4, then 6 / 8 (`D/gdd.md:165`). A level does more than put a chamber on sale: it delivers a new water at once, which is the owner's "tank expansion" (`brief.md#decided-level-progression-2026-12-01`). Glimmer still buys the growth, much as WoW's trainers charge for spells a level unlocks.
- **Keys.** A deed whose key is not yet met (the Wildwater Basin, the Tidal Court's early road: K26) waits with its key shown in the tracker. Before R6 ships chambers, a deed reads "arrives with R6" (§4.1). Nothing expires.
- **Capacity.** Brookwater's frames stay purchases (K26), because the first upgrade at about 20 min is a GDD beat (`D/gdd.md:638`). Companion slots stay level grants (K25).
- **The Shore.** When the Shore expansion ships (the owner's ask: depths-and-shores.md:7; after v1.0), its deed is a level-35 reward. Accounts already past 35 receive it at their next login, so it is never missable. Raising the cap with that expansion is fork 7's option C.
- **Economy** (K115). The Path adds up to 40,240 Glimmer: 12,740 from purses plus 27,500 if every milestone purse is taken [I]. That is about 5 % of the one-time sinks (about 789,000: `D/gdd.md:165`). The deeds' 8 early slots also lift production. `tools/pacing.lua` re-checks the one-time finish against 90 h at every C (K115; `D/gdd.md:208,362`). If it comes before 90 played hours at any C, the four later chambers' paid tiers rise until it clears. [I]

### 4.4 Milestone choices: pick 1 of 3 (K107)

- **When.** At levels 5, 10 … 50, ten in all (`brief.md#decided-lean-ups-2026-12-01`). Ordinary levels never offer one.
- **What.** Three visible options, one from each kind. Each comes from a system that has already shipped, so a free Study is offered only from R5 (gdd.md §14). **Never** a fish, roe or egg (design rule 1: gdd.md §2). Never a talent point, odds or a reroll (`owner-forks.md#decided-ground-rules-2026-12-01`).
  - **Keepsake:** a decor piece or set. A keepsake is a piece the stall also sells, so it is a free stall piece, never a second home (consolidation D23). Candidates include the Booty Bay docks pieces 189093 / 189092 / 189091, which the stall sells (gdd.md §6.8; fileIDs `R/wow-assets.md:319-321` V).
  - **Purse:** 100 × L Glimmer.
  - **Provision:** a one-off convenience worth about the purse. It is 3 chamber-days of an unlocked premium food (K52), a free Study (K21), a free respec (K55) or one free stall item.
- **Stable.** Offers are drawn once, at the level-up, from the pure-arithmetic hash of shared facts (account, level) that rolls already use (gdd.md §6.1), and saved with the grant. A milestone reached before R2, which ships offers, is drawn instead by R2's schema migration, from the same hash and the level R1 saved (gdd.md §9). Reload, relog or waiting never changes them. This is Curator's rule: three drawn, one taken, "drawn once: nothing draws them again" (`CUR/Level.lua:324-328` V).
- **Never missable.** Unlike Curator, where "the two others go" (`CUR/Level.lua:326` V), a passed keepsake returns to the pool and can come again. Purses and provisions are fungible. An unclaimed offer waits forever, marked in the Path window (§5.4). Nothing pops up.
- **On screen.** The milestone's card on the Path tab holds the choice until it is taken, with a glowing claim button (`D/ui-style.md:261`). The choice is three `LargeItemButtonTemplate` buttons under a "choose one" line; selecting plays 1115 and claiming plays 878 (`D/ui-style.md:163`).

### 4.5 Titles and the Heritage Reef (K109)

- **Titles.** Apprentice, Journeyman, Expert, Artisan and Master Keeper at the ranks (K57), and **Grand Keeper** at 50, one step past Master in the profession-bracket style the ranks already mirror (`D/gdd.md:406`). It clashes with neither The Fishing Log's twenty ranks (`R/fishing-log-addon.md:157-160` V) nor Forever's real title "Master Angler" (`R/boss-and-shore-assets.md:43` V/L). Every other title is a Feat reward listed in feats.md §5; the top one, on the last point milestone, is "%s the Reefwarden" (`owner-forks.md#decided-top-title-2026-12-07`). You wear one title, chosen in the Path window header (`keeper.title`), and guildmates see it through HELLO (gdd.md K67).
- **Colours.** Rank titles show in one Blizzard title colour; quality colours mean item quality only (ui-style.md:115). The Path tab's level number follows `D/ui-style.md:253`.
- **The Heritage Reef** grows on Feats point milestones (feats.md K208), and **K55's +2 talent points** retire: levels hold all power and Feats hold looks (`owner-forks.md#decided-power-from-levels-2026-12-07`).

## 5. Always a next goal

### 5.1 The goal tracker (K110)

**Look: Blizzard's objective tracker, rebuilt in our own frame.**
- **Model.** Forever loads the tracker: its TOC has no game-type gate and adds a camelot override (`UI/Blizzard_ObjectiveTracker/Blizzard_ObjectiveTracker.toc:36` V).
- **Art and fonts.** The header uses the module-header atlas `UI-QuestTracker-Secondary-Objective-Header` (`UI/Blizzard_ObjectiveTracker/Blizzard_ObjectiveTrackerModule.xml:22` V; DB2 rows include a c60 member: `SC/atlas_q.py` V). Text uses `ObjectiveTrackerHeaderFont` and `ObjectiveTrackerLineFont` (`UI/Blizzard_ObjectiveTracker/Blizzard_ObjectiveTrackerFonts.xml:202,210` V). The collapse button follows `ObjectiveTrackerModuleMinimizeButtonTemplate` (`…/Blizzard_ObjectiveTrackerModule.xml:4` V).
- **Bars and checkmarks.** One thin bar shows progress, gold while filling and green when full, on `bonusobjectives-bar-glow`, as Peg'gul's quest bar does (`FMG/Games/PegCraft/Quests.lua:304-312` V). `worldquest-tracker-checkmark` marks a finished line (DB2 V).
- **Placement.** We never register a module in Blizzard's tracker or `AlertFrame`, to avoid taint (`R/blizzlike-ui.md:328` V/I). The frame anchors below Blizzard's tracker, as The Fishing Log's does (`R/fishing-log-addon.md:276` V).
- **Style guide.** `D/ui-style.md` row 35, the goal tracker, binds this look (`owner-forks.md#decided-ui-style-amendments-2026-12-07`). The tracker also keeps the guide's general rules: font objects only (`D/ui-style.md:84,404`), no pulsing and one frame at a time (`D/ui-style.md:442-449`).

**Content: five lines at most, and never a pity counter** (`brief.md#decided-lean-ups-2026-12-01`).
1. **Next level.** "Keeper 14 → 15 · 640 / 921" on the bar, with "brings: Legend trails, a choice".
2. **Next unlock.** The nearest of: Glimmer toward the next chamber tier or companion, a deed's key, or the next Feat within reach.
3-5. **Three suggestions for where you are fishing.** The page is the one `Data/Pages` maps the current uiMapID to (gdd.md §6.7). The uiMapID is re-read after a zone change (`R/forever-api.md:269-270` V). The suggestions come in this order:
   - a missing species on this page;
   - what the next star needs ("★★: 2 of 5 at Hefty");
   - this page's Legend trail, once open;
   - a rumour's species here;
   - an order this water advances;
   - otherwise, the nearest page in your skill band with something missing.

**Behaviour.**
- **When it shows.** It shows while fishing (K46: a cast or catch in the last 5 min, `D/gdd.md:185`) or when the player pins a goal. It hides in combat, in instances and during addon restrictions (`R/forever-api.md:311` V).
- **Updates.** A finished line shows its checkmark for 5 s, then the next goal takes its place (`R/fishing-log-addon.md:276` V). A finished order plays 878 `IG_QUEST_LIST_COMPLETE` (`R/blizzlike-ui.md:230` V).
- **No bonus XP.** Goals pay nothing of their own, as in The Fishing Log, whose goals progress only from real catches (`R/fishing-log-addon.md:275` V). The orders are the goals that pay XP and currency.

### 5.2 The level-up celebration (K111)

**A rebuild of Blizzard's own level-up banner in our own frame.**
- **Why rebuild.** `LevelUpDisplay` is gone, and the art lives in the singleton `EventToastManagerFrame` (`R/blizzlike-ui.md:46-47` V).
- **The source.** That frame loads in Forever through `[AllowLoadGameType mainline]` (`UI/Blizzard_FrameXML/Blizzard_FrameXML.toc:103-104` V). "mainline" includes camelot (`R/blizzlike-ui.md:24` V).
- **Art.**
  - `levelup-shadow-upper` (`UI/Blizzard_FrameXML/EventToastManager.xml:572` V).
  - Two `levelup-bar-gold` lines (`:597,617` V).
  - `levelup-glow-gold` and `levelup-dot-gold` (`:708,718` V).
  - All have DB2 element and member rows (`SC/atlas_q.py` V).
- **Layout** (`D/ui-style.md:162`, row 20). Anchored TOP (0, −190), strata `HIGH`, 418 wide, as Blizzard's banner (`EventToastManager.xml:536` V). The title is "Keeper Level 15" in `GameFont_Gigantic` (`:442` V). The subtitle, in `SystemFont_Shadow_Large`, lists the rewards: "Legend trails · +1 talent point · 150 Glimmer".
- **Sound.** Kit 888 (LevelUp.ogg), which has no SOUNDKIT name in Forever, so the call is guarded (`R/blizzlike-ui.md:231,315` V). It plays behind the addon's mute option, as both exemplars allow (`R/blizzlike-ui.md:263` V).
- **Timing.** It fades in over 0.5 s and out over 1.0 s, as Blizzard's event toasts do (`D/ui-style.md:412`). It holds about 4 s, and a click dismisses it (`D/ui-style.md:421`).
- **Etiquette.** One banner at a time, waiting out combat, instances, StaticPopups and game windows, as Curator's queue does (`CUR/UI/Toast.lua:267-273` V).
- **Bursts merge.** A level-up that arrives while a banner is showing or queued joins it, so the banner reads "Keeper Level 4" with levels 2-4's rewards on one line.
- **Ranks and milestones.** A rank adds its title. A milestone adds the line "A reward awaits on the Keeper's Path" (`D/ui-style.md:343`). **No window opens by itself,** but for the one panel of `owner-forks.md#decided-line-home-2026-12-25`.
- **Not Curator's full screen.** Curator's level-up takes the whole screen (`CUR/UI/LevelUp.lua:7-11` V), and Peg'gul's end screen plays out a count-up (`FMG/UI/EndScreen.lua:3-7` V). The owner bans long unskippable reveals (`brief.md#decided-lean-progression-2026-12-01`), so the Path keeps Blizzard's short banner (`R/blizzlike-ui.md:88` I).

**The XP bars.**
- **In a window**, the Keeper bar is `ColoredProgressBarTemplate` in Green, reading "Keeper 12 · 340 / 900", as Forever's own pet XP bar does (`D/ui-style.md:156`, row 14).
- **On the Path tab**, the track bar rebuilds Blizzard's Legacy progress bar (`D/ui-style.md:157`, row 15).
- **XP gain** eases the bar up over about 0.3 s, silently (`D/ui-style.md:432`).
- **One line in the Keeper bar's tooltip** shows banked XP from both pools, for example "Banked: 340 XP (Wayfarer 220, night 120), paid beside your catches" (consolidation D8). It is not an on-screen meter (`brief.md#decided-lean-ups-2026-12-01`).

### 5.3 The trip summary's XP line (K112, extends K48)

K48 gives the trip summary a line every 10 catches and one on stopping (`D/gdd.md:187`). It is one summary instead of per-catch pop-ups (`brief.md#decided-lean-progression-2026-12-01`). In `D/ui-style.md` it is a flat panel about 330 wide. The panel refreshes in place every 10 catches and never opens itself, and its footer holds the Glimmer coin box and the XP gained (`D/ui-style.md:196-205`). The Path fills that footer's XP line:
- **Every 10 catches:** "Keeper +46 XP (banked +44) · 640 / 921 to level 15".
- **When fishing stops** (K46 lapses), the footer keeps the trip's totals: "Keeper +612 XP, levels 6-7 · next: level 8 brings visitors".
- **Bursts:** several levels in one refresh read as one clause ("levels 2-4").
- **The login ledger** (`D/gdd.md:620`) adds one clause: "Banked: 380 XP from your travels and the night waits for your next catches."

### 5.4 The Keeper's Path window

The binding anatomy is `D/ui-style.md` §3 (`D/ui-style.md:186,247-283`). In outline:
- **Frame.** A `PortraitFrameTemplate` window at about the Legacy window's 920×575, with Path · Orders · Feats · Talents tabs down the right edge and the `INV_Fishingpole_02` portrait (132932). Blizzard's own Forever-only Legacy System is the model (`UI/Blizzard_LegacySystem/Blizzard_LegacySystem.toc:3` V; `R/blizzlike-ui.md:34-36` V).
- **Path tab.** The rebuilt Legacy reward track: one card per level showing its listed reward, the milestone cards holding their choice (§4.4).
- **Orders tab.** K29's weekly orders and the banked daily, which never shows a streak (`D/ui-style.md:263-270`).
- **Feats tab.** One card per Feat, points on `UI-Achievement-Shield-1` (`D/ui-style.md:272-275`).
- **Talents tab.** Three columns with a 5-point gate per tier and Apply / Reset (`D/ui-style.md:277-283`).
- **Unclaimed rewards.** A yellow glow on the claim button and a static count badge on the minimap button (`D/ui-style.md:440`), never a pop-up. New Feats are marked the way Blizzard marks unviewed Legacy Challenges: set when earned, cleared when viewed (`UI/Blizzard_LegacyChallengeTracker/Blizzard_LegacyChallengeTracker.lua:51-77` V).
- **Sounds** (`D/ui-style.md:429-438`; kits V: `R/blizzlike-ui.md:223-238`):
  - open and close: 839 / 840;
  - tab: 841;
  - talent spend, refund and apply: 207765 / 207762 / 207763;
  - claim: 878.
- **Data.** `keeper = { xp, level, talents, respecFeeAt, bank, offers = { [level] = { k, p, v, taken } }, title }`; `title` is the one worn-title slot. Feats keep their own table (feats.md §10). R1's schema 5 writes `xp` and `level`; the rest ships with R2's account schema bump (consolidation.md §4.3).

## 6. Pacing targets and the new K-codes

| K | Constant | Value (provisional) |
|---|---|---|
| K101 | Keeper XP to the next level (supersedes K27) | `50 + 15·L^1.5`, rounded; cap 50 (K57). Cumulative: L5 455 · L10 2,115 · L15 5,499 · L20 11,019 · L25 19,022 · L30 29,805 · L35 43,642 · L40 60,781 · L45 81,455 · L50 105,879 |
| K102 | Direct XP added to K28 | Lunker 100. Fishing skill point above the account's best 5 (1,500 in all; per-catch rate unmeasured) |
| K103 | Feats (K58's deeds, folded) | Superseded by feats.md K201 (points) and K203 (3 XP a point). |
| K104 | Wayfarer bank (supersedes K38) | Holds adjacent XP and all retroactive credit. Each catch's XP (catch, grade, restock) draws the same amount from it. Cap = max(300, 1.5 × XP to the next level), after WoW's 150 % rested cap (`R/wow-progression-systems.md:385` L). Only the weekly-allowance sources (quests, boss kills) stop at the cap, and XP that does not bank leaves their allowance unspent. One-time sources (zones, standings, adjacent Feats) and retroactive credit bank past the cap, so nothing earnable only once in play is lost; progress from before install counts through Feats (feats.md K204). Shown in the XP bar's tooltip and the trip line only. Its tooltip line, trip clause and login clause also show idle reflection (K305); each pool keeps its own draw (consolidation D8). |
| K105 | Adjacent amounts and allowances | As in §3.2. Recurring ceiling 900 a week, and 1,260 once R9 adds raid bosses (P30). Orders ask only for fishing and tank acts. Reset with the week, as weekly orders do. |
| K106 | Every level | 1 talent point from level 5, the only source of talent points (46 at the cap; K55's +2 retired: `owner-forks.md#decided-power-from-levels-2026-12-07`); Glimmer 10 × L (12,740 in all) |
| K107 | Milestone choices | Levels 5, 10 … 50. Keepsake / Purse (100 × L) / Provision, each from a shipped system; drawn once at the level-up, or by R2's migration for a milestone reached before R2; never rerolled; claimed any time; a passed keepsake returns |
| K108 | Chamber deeds (amends K26's "opens at") | Saltreach 2 slots at level 10; Twilight Grotto 2 at 20; Wildwater Basin 2 at 25 with its key; Tidal Court 2 at 30 (or 20 with its key); the Shore at 35 when it ships. Paid tiers unchanged |
| K109 | Former Tidemark rewards (supersedes K39) | The croaker joins at level 14, and the +2 talent points retire (`owner-forks.md#decided-power-from-levels-2026-12-07`). The Reef and the old titles are Feats point milestones (feats.md K205, K208). |
| K110 | Goal tracker | ui-style row 35. At most 5 lines: next level, next unlock, 3 suggestions here. Shown while fishing (K46) or when pinned; hidden in combat, instances and restrictions; a done line holds 5 s |
| K111 | Level-up banner | ui-style row 20. Fades in over 0.5 s, holds about 4 s, fades out over 1.0 s; a click dismisses. One at a time; merges bursts; kit 888 behind the mute option |
| K112 | Trip summary XP line (extends K48) | In the trip-summary panel's footer. Every 10 catches: XP with the banked share and the distance to the next level. When fishing stops: the trip's XP, the levels gained and the next level's reward |
| K113 | Path pacing targets | See the list below |
| K114 | Keeper's Bounty after the cap (fork 7) | Retired: the Keeper's Bounty broke `brief.md#decided-lean-ups-2026-12-01` (pick-1-of-3 only at milestone levels). Level 50 is the end, and lifetime XP past it shows on hover (DEFAULT: consolidation §7.2, V25). |
| K115 | Path Glimmer check | Purses up to 12,740, plus milestone purses up to 27,500, plus the deeds' slots. `tools/pacing.lua` re-checks the one-time finish at every C. If it comes before 90 played hours at any C (our guard on the decided roughly 1.5-3 months: `owner-forks.md#decided-session-length-2026-12-01`), the four later chambers' paid tiers rise until it clears. |

**K113 targets** (all provisional; `tools/pacing.lua` regenerates §2 from the real `Sim/` modules: `D/gdd.md:362`):
1. Level 2 on catch 1. Level 5 (talents, orders, the first choice) by 30 min at C = 40 and by 40 min at C = 30.
2. At least five levels gained in the first 2-h session at every C from 30, even with no skill-up XP. Model: level 7 at C = 30, six levels gained [I].
3. Journeyman inside a first long weekend, by 6 h at C = 30 (K69). Model: 3.7 h [I].
4. Mid-game, levels 15-30 take 1-3 sessions each at C = 40. Model: 1.1-2.6 [I].
5. Long tail, levels 40-50 take 5-8 sessions each at C = 40. Model: 5.9-7.2 [I].
6. The cap comes in 120-170 days at 2 h a day for C = 30-40. Model: 163 / 140 [I]. At no C does it come before every one-time sink is bought (K69). Model at C = 120: 131.9 h against 92 h [I].
7. Keeper 15 comes after the first-Epic pity cap at every C (`D/gdd.md:342`). Model: met [I].
8. Wayfarer payout never exceeds catch XP (structural). In typical play it is 5-12 % of all XP [I].
9. Every target holds with release off: pacing never assumes the player releases Reserve fish (consolidation D55). Release off may move the C = 30 cap past target 6's 170 days (163 days × 314.0 / 288.9 ≈ 177 [I]). `tools/pacing.lua` checks this when K101 lands; a miss retunes K101's coefficient or target 6's window, never assumes a release.

## 7. Anti-patterns to avoid

| Anti-pattern | Where the exemplars show it | What the Path does instead |
|---|---|---|
| **Gambling** | Curator's cases with keys and CS2 odds, and its Gambler tree (`R/curator-addon.md:39-41,423-424` V) | Offers are three visible, fixed rewards: no packs, boosters or rerolls. No talent gambles. Glimmer never buys odds (`owner-forks.md#decided-ground-rules-2026-12-01`) |
| **FOMO** | Curator's golden quests lost at the reset, and its limited editions (`R/curator-addon.md:438-443` V). The Fishing Log's daily bounties, 25-min frenzies and 7-day title (`R/fishing-log-addon.md:474-478` V). The GDD's dropped Tide Day (`D/gdd.md:48`) | No timed XP windows. Orders bank, and a finished order still pays after it expires (`R/curator-addon.md:97` V; Peg'gul pays unclaimed quests at the rollover: `FMG/Games/PegCraft/Quests.lua:4-5` V). Choices wait forever. The bank has no weekly reset. Holidays are cosmetic and return yearly |
| **Chores** | A daily stamp card (`R/curator-addon.md:175` V); daily-first boards; streaks (`brief.md#decided-lean-progression-2026-12-01`) | No daily login or inn XP. Orders are weekly-first with a banked daily (`owner-forks.md#decided-orders-cadence-2026-12-01`). Adjacent XP is a bonus, never a requirement: every deed and chamber also has a fishing road (`D/gdd.md:563`) |
| **Missable rewards** | Missable one-time feats caused regret (`R/curator-addon.md:63,408` V/L). The Fishing Log's quest fish become uncollectable after the quest (`R/fishing-log-addon.md:326` L) | Every level reward is listed in advance and kept. A passed keepsake returns. Feats are retroactive. Once-only adjacent XP banks past the cap (K104). The Shore's deed reaches anyone already past 35. Seasonal Feats sit outside power |
| **Non-fishing grind out-earning fishing** | Curator counts a catch as one "gather" beside its kill bars (`R/curator-addon.md:32` V) | Payout never exceeds catch XP; weekly allowances; holidays and social pay 0; catch XP alone is 41-66 % of all XP in the model (§3.3) |
| **Inflated numbers and boosters** | Curator multiplied every reward by 10 (`R/curator-addon.md:148` V) and sells XP potions (`R/curator-addon.md:99` V). The Fishing Log's 620k-XP, roughly 930-hour title ladder gates nothing (`R/fishing-log-addon.md:20,473` V/I) | Small integers; no XP boosters or XP talents; a finite cap whose every level unlocks something |
| **Pop-ups over play** | Curator lost a player whose escort prompt sat behind an alert (`CUR/UI/Toast.lua:267-273` V) | Banners wait out combat, dialogs and windows; no window opens by itself (§5.2) |
| **Late-starter lockouts** | Curator's grey-level gating (`R/curator-addon.md:282,432` L) | No gate on any catch; alts' catches pay in full (§2) |
| **Churn** | Weekly rule changes and 10× retunes after launch (`R/curator-addon.md:43,422` L) | K-table retunes ship with a migration and a changelog; a talent rework comes with a free respec |

## Forks: where each went

1. Wayfarer bank: A is the default (consolidation §7.2).
2. Curve: A, from R1 (consolidation §7.2).
3. Chamber deeds: A; C is struck because it takes the C = 120 finish under the 90 h guard (consolidation §7.2).
4. Milestone choices: A (consolidation §7.2).
5. K39's rewards: merged with feats.md forks 2 and 4 into round 3's Q2, which the owner answered C: levels hold all power, Feats hold looks (`owner-forks.md#decided-power-from-levels-2026-12-07`).
6. Holiday and guild XP: the holiday half is settled by `owner-forks.md#decided-ground-rules-2026-12-01` (no XP); the guild half stays A (consolidation §7.2).
7. After the cap: A, the Keeper's Bounty, is struck by `brief.md#decided-lean-ups-2026-12-01` (pick-1-of-3 only at milestone levels). B is the default: level 50 is the end, and lifetime XP past it shows on hover (consolidation §7.2, V25). C (raise the cap with the Shore) is parked until the Shore.
8. Goal tracker: A (consolidation §7.2).
