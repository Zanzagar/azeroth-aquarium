# Keeper's Path: the level-up progression

Date: 2026-12-01 · Status: design addendum amending GDD §6.6, under docs/design/brief.md#decided-level-progression-2026-12-01

## How to read

- **What this is.** The owner asked for "a level-up kind of progression system (for talent points, tank expansion, nice goals to meet with xp and currency to promote growth with gameplay -- i liked this part of what curator was doing so there is always something exciting to be progressing toward with in-game actions both directly related to and adjacent to fishing)" (`D/brief.md:81-84`). This addendum designs it by extending GDD §6.6 (`D/gdd.md:402-458`). Every mechanic here is **DEFAULT (unconfirmed)** until the owner rules, so no `Decided:` trailer may point at it (`D/README.md:8-9`). It adds no decision anchors.
- **Tags.** **V** VERIFIED: read at the cited line in Blizzard's Forever UI source, a DB2 row for build 71139, the ForeverAPI dump, or working addon code. **L** LEAD: an author's comment, a wiki or a guide. **I** INFERRED: reasoning, including every number from the pacing model. A cited research line inherits that document's tag. Untagged sentences are this design's proposals.
- **Numbers.** Every number is provisional. New constants are K101-K115 (§6); older K-codes are the GDD's (`D/gdd.md:128-209`). C is catches per fishing hour; times are played hours under the owner's 2 h a day (`D/owner-forks.md:129-133`).
- **Blizzard art and sound.** Every atlas, fileID and sound kit named here appears in Blizzard's Forever UI source, in `R/wow-assets.md`, in `R/blizzlike-ui.md`, or in DB2 for 71139. Anything else says "needs client probe". Curator (All Rights Reserved) and Peg'gul (FlightMinigames, no licence file) are studied for patterns only; no code, text or media is copied.
- **Sibling documents.** `D/ui-style.md`, the binding style guide (`D/brief.md:99`), landed while this addendum was being written. §4-§5 follow it, and it defers mechanics to this file (`D/ui-style.md:57`). Two places where this addendum's mechanics change its anatomy are flagged for the consolidation pass (`D/brief.md:114`): the talent tree names (§4.2) and the Feats bar's target (§5.4). `D/depths-and-shores.md` does not exist yet, and `D/depths/bestiary.md` is a pitch in progress; both are referenced by name only.

| Alias | Absolute path |
|---|---|
| `D/`, `R/`, `REPO/`, `AA/` | `/home/corey/projects/azeroth-aquarium/docs/design/`, `.../docs/research/`, `/home/corey/projects/azeroth-aquarium/`, `.../AzerothAquarium/` |
| `UI/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/` (Gethe/wow-ui-source `forever` @ d9c22e3, 1.60.1 71139) |
| `CUR/`, `FMG/` | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/Curator/`, `.../AddOns/FlightMinigames/` (Peg'gul is `FMG/Games/PegCraft/`) |
| `DB2` | `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/UiTextureAtlasElement_71139.csv` and `UiTextureAtlasMember_71139.csv` (wago.tools, build 1.60.1.71139) |
| `SC/` | `/home/corey/.cache/azeroth-aquarium-scratch/keepers-path/`: `pacing.py`, `final.py` and `cap60.py` (the throwaway pacing model behind §2, §6 and fork 2), `atlas_q.py` (the atlas check against `DB2`) |

## Summary

- **One spine, not a new system.** The Keeper's Path is GDD §6.6 made into a full level-up track. It keeps the Keeper levels, ranks, talents, orders and Codex, and folds the Tidemark deeds into Feats as the owner decided (`D/brief.md:121`). It adds no currency: Glimmer stays the only one.
- **Levels 1-50**, account-wide like the tank. A new curve (K101) makes the early levels fast and gives the late levels a long tail. At C = 40 the cap takes about 279 played hours, or 140 days at 2 h a day. At C = 120 it takes 132 h, after every one-time sink is bought. [I, model]
- **Fishing XP is uncapped.** Catches, skill-ups, Codex stars, Lunkers, Legends, care, breeding, orders and fishing Feats pay directly.
- **Adjacent XP goes into a Wayfarer bank.** Cooking, inns, new zones, quests, dungeon and raid bosses and reputation fill it, and it pays out only as catches earn XP, never more than 1:1, like rested XP. That makes "fishing stays the largest source" (`D/owner-forks.md:69`) structural at any C. The bank replaces K38. Holidays and guild social pay no XP, because power never rests on seasonal or social content (`D/owner-forks.md:86-87,104-105`; `D/gdd.md:452,610`).
- **Every level pays something listed in advance.** That means a talent point from level 5, a Glimmer purse, and the GDD's unlocks.
- **Milestones pay more.** Every 5th level offers a pick-1-of-3 that is drawn once, stays fixed and is never rerolled; it comes only at milestones, as the owner decided (`D/brief.md:122-123`). Ranks add a title in the rank's quality colour and a Heritage Reef stage. Chamber deeds open Saltreach, the Twilight Grotto, the Wildwater Basin and the Tidal Court at levels 10, 20, 25 and 30, and later the Shore.
- **Always a next goal.**
  - A Blizzard-style goal tracker shows the next level, the next unlock and three suggestions for the water you are fishing.
  - A short rebuild of Blizzard's own level-up banner celebrates each level.
  - The trip summary carries an XP line.
- **Lean and Blizzlike.**
  - No daily login XP, streaks or timed windows.
  - No pop-up windows, and nothing lost by waiting.
  - Pity shows on hover only (`D/brief.md:124-125`).
  - All art and sound are Blizzard's own Forever atlases and kits.

## 1. How the Path relates to the GDD

**Where owner decisions override the computed brief.**

| The brief asked | The owner decided | So this addendum |
|---|---|---|
| A pick-1-of-3 offer on every level | "Pick-1-of-3 reward choices only at milestone levels (for example every 5-10 levels)" (`D/brief.md:122-123`) | Offers at levels 5, 10 … 50; ordinary levels pay a talent point, Glimmer and their listed unlock (§4) |
| A Tidemarks track beside the levels (GDD §6.6) | "Tidemarks fold into Feats. One WoW-style achievement list with titles; no separate deed track" (`D/brief.md:121`) | K58's deeds become Feats that pay XP; K39's track retires and each of its rewards is re-homed (K103, K109) |
| XP from holidays and guild social | Seasonal content carries no power (`D/owner-forks.md:86-87,104-105`); the GDD keeps power off social deeds (`D/gdd.md:452,610`) | 0 XP; cosmetic Feats only (fork 6) |
| Visible pity everywhere (GDD K15) | "Pity meters only on hover" (`D/brief.md:124-125`) | The tracker never shows a pity counter |
| Curator's daily inn stamp (`R/curator-addon.md:175,415`) | No daily login rewards or streak pressure; no extra currencies (`D/brief.md:107-110`) | Inns pay rested hours (K31) and one-time Feats, never a daily XP drip |

**Amendment table.** Kept = unchanged; amended = changed here; superseded = replaced by a K1xx.

| GDD item | Status | Keeper's Path treatment |
|---|---|---|
| Levels 1-50, ranks at 1/10/20/30/40 (K57, `D/gdd.md:196`) | kept | Same cap, ranks and gates. The cap title is named Grand Keeper (§4.5) |
| XP curve K27 `25 + 12·L^1.5` (`D/gdd.md:166`) | superseded by K101 | With the Path's new sources, K27 would bring level 10 at 2.2 h and level 30 at 50 h at C = 40, against the GDD's 4.2 h and 67.7 h (`D/gdd.md:341,348`). K101 keeps the first sessions lively and puts levels 20-30 back where the GDD had them (§2) [I] |
| XP sources K28 (`D/gdd.md:167`) | kept, extended | K102 adds Lunkers and Fishing skill-ups, K103 adds Feats, K104-K105 add adjacent play |
| Activity XP cap K38: non-fishing XP ≤ 25 % of a server day (`D/gdd.md:177`) | superseded by K104 | Under K38, a boss killed before you fish pays nothing. The bank pays it later, through catches (fork 1) |
| Tidemark thresholds K39 (`D/gdd.md:178`) | superseded by K109 | Croaker → level 14; Heritage Reef → rank-ups; titles → meta-Feats; K55's +2 talent points retire with the track (fork 5) |
| Talent points and respec K55 (`D/gdd.md:194`) | amended | 1 point a level from 5, so 46 at the cap; the respec fee falls from 2,000 to 200 Glimmer over 30 days, as before |
| Talent trees K56 Husbandry/Trade/Lore (`D/gdd.md:195`) | amended | The same effects regrouped as Husbandry / Angling / Aquascaping, in six tiers (§4.2) |
| Tidemark deeds K58 (`D/gdd.md:197`) | folded into Feats (K103) | A deed's Tidemark value becomes its Feat points |
| Unlock ladder (`D/gdd.md:406-417`) | kept, extended | §4.1 lists all 50 levels. "Every level grants something listed in advance, as trainers do" (`D/gdd.md:406`) |
| Chambers "open at" in K26 (`D/gdd.md:165`) | amended by K108 | A level grants the chamber's deed with 2 free slots; the paid tiers are unchanged |
| Orders K29 (`D/gdd.md:168`; `D/owner-forks.md:135-138`) | kept | These are the Path's "goals with XP and currency" (`D/brief.md:86-88`). They ask only for fishing and tank acts (K105) |
| Codex, stars, Legends (K12, K40; `D/gdd.md:464-473`) | kept | The largest lump XP, and the source of the tracker's suggestions |
| Trip summary K48 (`D/gdd.md:187`) | extended by K112 | Adds the XP line |
| Pantry rank key K53 (`D/gdd.md:192`; `D/owner-forks.md:107-114`) | kept | Ranks still open food tiers 2-5 |
| Rested hours K31-K32 (`D/owner-forks.md:140-143`) | kept | Rested hours pay Glimmer and Wayfarer XP pays XP; both are spent only at the water |
| Ladder R1 "levels 1-10 without talents", R2 talents and deeds (`D/gdd.md:883,890`) | kept | R1: K101, direct XP, the XP bar, the banner and the trip XP line. R2: talents, Feats, offers, tracker and bank. R6: chamber deeds. R7: adjacent sources |

## 2. Levels, the curve and account-wide progress

**The curve (K101).** XP to the next level = `50 + 15·L^1.5`, with the cap at 50 (K57). The constant term weights the early levels most: L1→2 costs 65, L5→6 costs 218, L20→21 costs 1,392 and L49→50 costs 5,195. Cumulative totals: L5 455, L10 2,116, L20 11,020, L30 29,805, L40 60,780, L50 105,877, which is ×1.26 of K27 at the cap and ×1.36 at L10 [I, `SC/final.py`].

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

**What the table says** [I]:
- **Early fast.** Level 2 comes on catch 1, as in GDD §6.12 (`D/gdd.md:633`), and level 3 with the Elwynn page ★★ at about 6 min. For the owner, at C = 40 with his Cooking 300 Feats banked at install (K104), levels 4, 5 and 6 land at about 9, 20 and 37 min, and level 9 at about 2 h. Without any skill-up XP, which is unmeasured (`D/gdd.md:627`), level 5 lands at 22 min and level 8 at about 2 h. At C = 30 with no bank and no skill XP, level 5 lands at 35 min and level 7 at about 2 h. So the first session gains at least five levels at every C.
- **Mid-game steady.** At C = 40, levels 15-20 take about one session each and levels 25-30 about 2.6 sessions each.
- **Long tail.** Levels 45-50 take about 7 sessions each at C = 40 and 3.3 at C = 120. Codex stars, Lunkers, Legends, chambers, orders and Feats fill the gaps between them (§5).
- **The gates still fit.** Keeper 15 opens the Legend trails after the first-Epic pity cap at every C: 9.7 / 6.3 / 4.5 h against 6.3 / 3.1 / 2.1 h (`D/gdd.md:342`). Gates through level 30 land before the Glimmer for what they gate. For example, Saltreach's paid tier (8,400) is affordable at about 21.7 h at C = 40 (`D/gdd.md:346`), against level 10 at 3.2 h. Level 36 (the tide spirit, companion slot 4) lands at about 110 h at C = 40, after the GDD's 42,000-Glimmer purchases begin (the Tidal Court at 83.3 h: `D/gdd.md:349`). So it can bind there, as it already could under K27; at C = 120 it lands first (53 h against 62.8 h). Journeyman stays inside "a first long weekend" (K69, `D/gdd.md:208`).
- **Against K27.** With these sources, K27 would reach level 30 at 50 h and the cap at 215 h at C = 40. K101 restores the GDD's mid-game (level 30 at 65.9 h against the GDD's 67.7 h: `D/gdd.md:348`) and lengthens the tail.

**One account, one Keeper.** The aquarium is account-wide (`D/owner-forks.md:9-15`), so the Keeper is too: one level, one talent build, one Feat list, one bank, one set of offers, kept in `AzerothAquariumDB.keeper` (`D/gdd.md:736`). How alts contribute:
- **Catches.** Every character's confirmed catches pay in full, at any character level or skill. Curator's grey-level lockout and its alt penalty both drew complaints, and the penalty was removed (`R/curator-addon.md:121,282,432` V/L).
- **Skill-ups.** Fishing skill-ups pay only above the account's best skill, so levelling an alt's Fishing from 1 to 75 again pays nothing extra (K102). That alt's catches still pay.
- **One-time credit.** Species, stars, Feats, zones, standings and first boss kills count once per account. Forever's Legacy points never pay twice across characters (`R/wow-progression-systems.md:84` L).
- **Weekly allowances** (K105) are per account, so five alts cannot multiply them. A quest pays on each character's first turn-in, within the shared allowance.
- **Retroactive credit.** At each character's first login, readable Feats bank without the cap (K104). Those cover skills (`R/forever-api.md:185,189` V), quest 6607 (P22), and dungeon clears from account-wide Legacy criteria (`R/instance-signals.md:206` V data, I behaviour). A Feat the account already holds never pays twice.
- **Trial and Veteran accounts** cannot send addon messages (`R/forever-api.md:287` L). Nothing in the Path needs sending.

## 3. XP sources

### 3.1 Direct: fishing and the tank (paid at once, uncapped)

| Source | Client signal | XP (K) | Cap or diminishing return |
|---|---|---|---|
| Catch | `CATCH_CONFIRMED` from `Adapters/Catch`: `LOOT_READY` + `IsFishingLoot()`, committed on its `CHAT_MSG_LOOT` receipt (`R/forever-api.md:7` V code; never yet seen on a fishing window: P1, `D/gdd.md:218`) | 3, +1 per grade above Sound; restocking +1 (K28, K11) | None: fishing is the centre. An unconfirmed catch pays nothing (`D/gdd.md:219`) |
| Fishing skill-up | `GetProfessions()` 4th return → `GetProfessionInfo`, refreshed on `SKILL_LINES_CHANGED` (`R/forever-api.md:181,185` V); Fishing 1/75 read in our capture (`REPO/STATE.md:35-37`) | 5 per point above the account's best (K102) | 1,500 in all. **Assumption:** skill-ups per catch are unmeasured (`D/gdd.md:627`), so no target depends on this source (§2) |
| New species | Codex, on a confirmed catch (pure) | 40 (K12) | Once per species. Seasonal fish pay 0 (K12, `D/gdd.md:151`) |
| Codex stars | page = uiMapID from `C_Map.GetBestMapForUnit` (`R/forever-api.md:270` V) | ★ 40 / 250 / 500 by band; ★★ ×2 (K12) | Once per page |
| Lunker | tank-side roll on a home-water catch (K41) | 100 (K102) | Bounded by its 0.5 % odds and the pity cap (K41, K15) |
| Legend | the page's trail (K40) | ★★★ = 5× the star (K12) | Once per page |
| Care | a Feed click in our UI | 1 (K28) | 10 an hour. Companion feeding pays nothing, so the tank never levels itself |
| Breeding | our Spawning screen | spawn 20, hatch 15 a fry, fry grows up 50 (K28) | Bounded by Nursery slots and days of care (K18, K19, K23) |
| Visitors | our visitor roll | 25 on a first visit (K28) | Once per visitor |
| Orders | drawn from server time (`R/fishing-log-addon.md:127` V) | weekly 3 × 200, daily 40 banking up to 3 (K29) | As decided (`D/owner-forks.md:135-138`); only fishing and tank tasks (K105) |
| Feats: fishing and tank | our Feat list (K103): Angler, Codex, Rarity, Husbandry, Aquarium, Collections, and Explorer's "fish in 10 / 20 / 30 zones" | 50 per Feat point | Once per account |
| Extravaganza and derbies | catches during them; `QUEST_TURNED_IN` 8193 for a win (`R/forever-fishing.md:92` L; event plain 53/53: `R/instance-signals.md:172` V) | catches pay as catches; a win is a Collections Feat | No bonus for the window, which would be appointment FOMO (`D/gdd.md:48`). No derby-finish bonus, which would be social (`D/gdd.md:610`) |

### 3.2 Adjacent: life in Azeroth (into the Wayfarer bank, K104)

| Source | Client signal | XP banked (K105) | Allowance |
|---|---|---|---|
| Cooking skill | `GetProfessions` → `GetProfessionInfo` (`R/forever-api.md:185,189` V) | Kitchen Feats: 75 / 150 / 225 / 300, 1 point each = 50 each | Once per account, retroactive |
| Cooking a fish dish | `LOOT_ITEM_CREATED_SELF` through `CHAT_MSG_LOOT` (`R/curator-addon.md:267` V code); Forever's wording needs client probe P10 (`D/gdd.md:801`) | 10 | 10 dishes a week |
| Inns and rested | `IsResting`, `PLAYER_UPDATE_RESTING` (`R/curator-addon.md:269` V code); logout state needs P9 (`D/gdd.md:800`) | No XP for a night: rest pays rested hours (K31). The Feat "10 nights logged out in an inn" (2 points) = 100 | One-time only; no daily inn XP (`D/brief.md:109`) |
| First zone visit | `ZONE_CHANGED_NEW_AREA`, then `C_Map.GetBestMapForUnit`, re-read after a delay because zone text is stale (`R/forever-api.md:269-270` V) | 40 | Once per uiMapID per account |
| Quests | `QUEST_TURNED_IN` (questID; plain 53/53: `R/instance-signals.md:172` V probe); repeatables skipped via `C_QuestLog.IsRepeatableQuest` (`R/curator-addon.md:258` V code) | 12 | First turn-in per character; 25 a week per account |
| Dungeon bosses | `ENCOUNTER_END` with `success == 1` behind `issecretvalue` (plain 26/26: `R/instance-signals.md:9,108` V probe); IDs from DungeonEncounter DB2 (`R/instance-signals.md:132-140` V); never `BOSS_KILL`, names or GUIDs (`R/instance-signals.md:10,222` V) | 30; a dungeon's final encounter 60 | Each encounter once per account per week; 10 kills a week. The first kill's relic set stays an unlock (K65) |
| Raid bosses | Same event. Raids are unprobed (`R/instance-signals.md:147` V absence) and open 9 Dec 2026 (`R/instances-and-bosses.md:7` V); needs client probe | 60 | 6 a week |
| Reputation | `UPDATE_FACTION` → `C_Reputation.GetFactionDataByID` (`R/instance-signals.md:174,176` V probe) | Friendly 40, Honored 60, Revered 90, Exalted 150 | The first time per faction per account. Standings held at install pay nothing |
| Other adjacent Feats | Expeditions (relic sets, reputation themes, quest 6607) and Explorer's "5 zone themes" (K58) | 50 per point | Once per account |
| Holidays | `C_Calendar.OpenCalendar` → `GetHolidayInfo` (`R/forever-api.md:268` V); dates P12 | **0**: decor, visitors and a cosmetic Feat only | Seasonal content carries no power (`D/owner-forks.md:86-87,104-105`); fork 6 |
| Guild social | our comms (P8, P20) | **0**: cosmetic Guild Waters Feats only | Power never rests on social deeds (`D/gdd.md:452,610`); fork 6 |

**The bank's cap** (K104) is max(300, 1.5 levels). Only the weekly-allowance rows above (dishes, quests, boss kills) stop at it, and their allowance is not spent while the bank is full. Every once-only row (zones, standings, Feats) and all retroactive credit bank past it, so nothing earnable only once is ever lost.

**XP earned inside instances.** The tank's sim pauses in instances, and the `Map` restriction is on there from entry (`R/instance-signals.md:8,59` V). So every banner and tracker change waits until the player leaves. A catch made inside still pays at once, because it is fishing.

### 3.3 Why fishing stays the largest source

- **Structurally, at any C.** Wayfarer XP pays out only alongside catch XP: each catch draws up to its own XP (catch + grade + restock) from the bank. So adjacent XP can never exceed catch XP, which is itself only part of the fishing XP, whatever C is (`D/owner-forks.md:69`). [I]
- **The allowances bound the inflow.** The recurring ceiling is 1,360 banked XP a week: 10 dishes × 10, 25 quests × 12, 10 dungeon kills × 60 at most, and 6 raid bosses × 60. One-time zones, standings and Feats come on top. A 2 h-a-day angler earns 1,850 / 2,460 / 4,930 / 7,390 catch XP a week at C = 30 / 40 / 80 / 120 (14 h × C × 4.4). [I]
- **Typical play, derived from the table.** In weeks 1-4, assume 15 quests (180), two dungeon runs of three bosses each, the last a final encounter (2 × (30 + 30 + 60) = 240), five new zones (200), one new standing (about 75) and five dishes (50): 745 a week. Weeks 5-12 drop to one new zone (585). Later weeks have 10 quests (120), the same two runs (240), about 40 from reputation and three dishes (30): 430. Under that assumption, Wayfarer XP is 11.8 / 10.5 / 7.5 / 5.8 % of all XP at C = 30 / 40 / 80 / 120. Catch XP alone is 41 / 46 / 59 / 66 %, the largest single source at every C. [I, `SC/final.py`]

## 4. Rewards

### 4.1 Every level, listed in advance (K106)

Every level from 5 adds **1 talent point** (46 at the cap). Every level pays a **Glimmer purse** of 10 × L, and the rank levels 10 / 20 / 30 / 40 / 50 pay 100 × L instead: 26,240 Glimmer in all. Levels 5, 10 … 50 also bring a **milestone choice** (§4.4).

| Level | Brings (GDD gate cited, or new here) |
|---|---|
| 2 | Naming residents (K57) |
| 3 | Companion slot 1; the turtle steward goes on sale (K25, K59) |
| 4 | The Glass Tank goes on sale (K26) |
| 5 | Talents open; orders begin (K55, K29); **first choice** |
| 6 | The murloc gleaner goes on sale (K59) |
| 7 | The Reef Tank goes on sale (K26) |
| 8 | Visitors begin (K30) |
| 10 | **Journeyman Keeper**: title in green, pantry tier 2 (K53), Heritage Reef stage 1, **Saltreach deed** (K108), choice |
| 12 | Companion slot 2; the Grand Basin goes on sale (K25, K26) |
| 14 | **The croaker joins**, free (K109; formerly 25 Tidemarks) |
| 15 | Legend trails (K40); the makrura valet goes on sale (K59); choice |
| 18 | The kelp tender goes on sale (K59) |
| 20 | **Expert Keeper**: title in blue, pantry tier 3, Reef stage 2, **Twilight Grotto deed**, choice |
| 24 | Companion slot 3 (K25) |
| 25 | **Wildwater Basin deed** once its key is met (K26: a Wailing Caverns clear or 3 wild-water species), choice |
| 30 | **Artisan Keeper**: title in purple, pantry tier 4, Reef stage 3, **Tidal Court deed** (or at 20 with its key: K26), choice |
| 35 | **The Shore's deed**, when that expansion ships (`D/depths-and-shores.md`, not yet written); choice |
| 36 | Companion slot 4; the tide spirit goes on sale (K25, K59) |
| 40 | **Master Keeper**: title in orange, pantry tier 5, Reef stage 4, choice |
| 45 | Choice |
| 50 | **Grand Keeper**: cap title in artifact gold, the finished Heritage Reef, choice; the Keeper's Bounty begins (K114, fork 7) |

The other levels (9, 11, 13, 16-17, 19, 21-23, 26-29, 31-34, 37-39, 41-44, 46-49) pay their talent point and purse. Late in the game each of these stretches is three or four levels long, and the tracker's next-unlock line (§5.1) carries the player across it.

### 4.2 Talent trees: Husbandry, Angling, Aquascaping (amends K56)

**Shape.**
- **Tiers.** Each tree has six tiers. Tier n opens with 5 × (n − 1) points spent in that tree, as vanilla's 5-point tiers did (`R/wow-progression-systems.md:164` L).
- **Size.** Each tree holds 31 ranks, more than any build can fill, so a build is a choice (fewer points than the trees hold: `R/wow-progression-systems.md:171` I).
- **Respec** (K55). The fee falls over time, as Forever's own does (`R/wow-progression-systems.md:69` L). Talents are never wiped after launch; a rework comes with a free respec (`R/curator-addon.md:407` L).
- **What talents can touch.** Every effect is tank-side, because the addon cannot change loot (`R/wow-progression-systems.md:231` I). Effects sit under the ×4 cap (K42).
- **What they never do.** No talent changes XP, since XP potions are Curator's inflation (`R/curator-addon.md:427` V). No talent gambles, since the Gambler tree is an "Avoid" (`R/curator-addon.md:424` V).
- **Names.** `D/ui-style.md:284` still lays out the GDD's Husbandry, Trade and Lore; the consolidation pass renames them.

Each of tiers 1-5 holds exactly 6 ranks and the capstone 1, so every tree holds 31. The ranks through tier n always total 6n, at least the 5n that open tier n + 1. A capstone costs 26 points (25 to open it, plus itself), so 46 points buy one capstone plus 20 elsewhere, and two capstones (52) never fit. Rank counts are in brackets; per-rank values are provisional. [K56] marks an effect taken from K56, which reaches at least its K56 value at full rank.

| Tier (points in tree) | Husbandry: care, growth, breeding | Angling: the catch side, Codex, Legends | Aquascaping: production, decor, chambers, visitors |
|---|---|---|---|
| 1 (0) | Hearty Rations: meals +5 % a rank (3) [K56]; Patient Waters: sulking starts 5 min later a rank (3) [K56] | Kindred Waters: Kinship +1 point per catch a rank (3) (K10); Tall Tales: rumours last 1 day longer a rank (3) [K56] | Deep Floor: floor cap +10 % a rank (3) [K56]; Quick Hands: click in flight +0.05 a rank (2) [K56]; Wide Sweep: Sweep also gathers chambers off view (1) (K9) |
| 2 (5) | Brood Keeper: +1 roe (1) [K56]; Gentle Current: making up −3 min a rank (3) (K3); Careful Netting: a hatched fry arrives fed 10 min longer a rank (2) (K4) | Practised Eye: Prize-floor pity 30 → 25 (1) [K56]; Steady Line: catch Glimmer +1 a rank (2) (K11); Long Kinship: Kinship lasts 10 min longer a rank (3) (K10) | Shrewd Builder: chamber upgrades −2.5 % a rank (2) [K56]; Welcoming Waters: visitor rolls +10 % a rank (2) [K56]; Open House: visitors stay 10 min longer a rank (2) (K30) |
| 3 (10) | Swift Fry: growth −1 day once per fry (1) [K56]; Hardy Stock: Frail's penalty −3 points a rank (5) (K20) | Field Notes: Codex star Glimmer +10 % a rank (3) (K12); Lunker Lore: Lunker pity −25 catches a rank (2) (K15); Seasoned Hand: a Classic-only row turns optional after 125 catches, not 150 (1) (K61) | Stallholder: +1 stall slot (1) [K56]; Comfort Craft: +1 Comfort per chamber level a rank (3) (K36); Decorator's Eye: decor −5 % a rank (2) (K54) |
| 4 (15) | Nursery Wing: +1 Nursery slot (1) (K23); Fond Parents: a parent rests 1 server day less (1) (K18); Bloodline Insight: roe previews show one more hidden trait a rank (2) (§6.5); Calm Waters: a Peckish fish produces +0.1 more a rank (2) (K2) | Legend's Pull: Legend roll ×1.05 a rank (2) [K56]; Sheen Seeker: sheen pity −25 catches a rank (2) (K15); Trophy Eye: Lunker weight +5 % a rank (2) (K41) | Tidy Shoals: Shoaling +1 % a rank (3) (K62); Habitat Lore: wrong salinity ×0.95, not ×0.9 (1) (K62); Lurker Warden: the Lurker's purse +25 % a rank (2) (K63) |
| 5 (20) | Lineage Lore: Study −10 % a rank (3) (K21); Mutation Watch: mythic-mark floor −25 roe a rank (3) (K17) | Home Waters: "while fishing" lasts 5 min longer a rank (2) (K46); Patient Angler: Legend guarantee −5 catches a rank (2) (K40); Second Chances: a get-away counts ⅝, then ¾, toward Tide's Favor (2) (K15) | Showcase: Trophy Wall cap +2 % a rank (2) (K61); Grand Design: set bonus +1 % a rank (2) (K36); Reserve Keeper: +5 Reserve slots a rank (2) (K24) |
| 6 (25): capstone | Kindred Spawn: breeding pity 2 → 1 clutch (1) [K56] | Angler's Instinct: Lunker odds +0.1 point (1) [K56] | Master Aquascaper: +3 % per complete set, to 15 % (1) [K56] |

### 4.3 Tank expansion at milestone levels (K108)

- **A level grants a chamber's deed.** The new water opens with **2 free slots**, its theme and its water rule. Its paid tiers are unchanged and raise it to K26's capacities: Saltreach 2 → 6 for 8,400 Glimmer, then 8 / 10 / 12; the Grotto, the Wildwater Basin and the Tidal Court 2 → 4, then 6 / 8 (`D/gdd.md:165`). A level does more than put a chamber on sale: it delivers a new water at once, which is the owner's "tank expansion" (`D/brief.md:86-88`). Glimmer still buys the growth, much as WoW's trainers charge for spells a level unlocks.
- **Keys.** A deed whose key is not yet met (the Wildwater Basin, the Tidal Court's early road: K26) waits with its key shown in the tracker. Nothing expires.
- **Capacity.** Brookwater's frames stay purchases (K26), because the first upgrade at about 20 min is a GDD beat (`D/gdd.md:638`). Companion slots stay level grants (K25).
- **The Shore.** When the Shore expansion ships (`D/brief.md:114`; there is shore material for an amphibious annex: `R/instances-and-bosses.md:18` V/L), its deed is a level-35 reward. Accounts already past 35 receive it at their next login, so it is never missable. Raising the cap with that expansion is fork 7's option C.
- **Economy** (K115). The Path adds up to 53,740 Glimmer: 26,240 from purses plus 27,500 if every milestone purse is taken. That is about 7 % of the one-time sinks (about 789,000: `D/gdd.md:165`). The deeds' 8 early slots also lift production. `tools/pacing.lua` must re-check K69 (`D/gdd.md:208,362`). If the one-time finish moves more than 5 % sooner at any C, the paid tiers of the four later chambers rise by that share. [I]

### 4.4 Milestone choices: pick 1 of 3 (K107)

- **When.** At levels 5, 10 … 50, ten in all (`D/brief.md:122-123`). Ordinary levels never offer one.
- **What.** Three visible options, one from each kind. **Never** a fish, roe or egg (pillar 1: `D/gdd.md:87`). Never a talent point, odds or a reroll (`D/owner-forks.md:100-101`).
  - **Keepsake:** a decor piece or set, or a chamber frame trim. Each keepsake also has another source: the stall, a Codex star or a Feat. Candidates include the Booty Bay docks pieces 189093 / 189092 / 189091, whose GDD sources pay no decor (`D/gdd.md:522,948` V fileIDs). Trim art needs client probe P7 (`D/gdd.md:959`).
  - **Purse:** 100 × L Glimmer.
  - **Provision:** a one-off convenience worth about the purse. It is 3 chamber-days of an unlocked premium food (K52), a free Study (K21), a free respec (K55) or one free stall item.
- **Stable.** Offers are drawn once, at the level-up, from the pure-arithmetic hash of shared facts (account, level) that rolls already use (`D/gdd.md:224`), and saved with the grant. Reload, relog or waiting never changes them. This is Curator's rule: three drawn, one taken, "drawn once: nothing draws them again" (`CUR/Level.lua:324-328` V).
- **Never missable.** Unlike Curator, where "the two others go" (`CUR/Level.lua:326` V), a passed keepsake returns to the pool and can come again. Purses and provisions are fungible. An unclaimed offer waits forever, marked in the Path window (§5.4). Nothing pops up.
- **On screen.** The milestone's card on the Path tab holds the choice until it is taken, with a glowing claim button (`D/ui-style.md:268`). The choice is three `LargeItemButtonTemplate` buttons under a "choose one" line; selecting plays 1115 and claiming plays 878 (`D/ui-style.md:170`).

### 4.5 Titles, frames and the Heritage Reef (K109)

- **Titles.** Apprentice, Journeyman, Expert, Artisan and Master Keeper at the ranks (K57), and **Grand Keeper** at 50, one step past Master in the profession-bracket style the ranks already mirror (`D/gdd.md:406`). It clashes with neither The Fishing Log's twenty ranks (`R/fishing-log-addon.md:157-160` V) nor Forever's real title "Master Angler" (`R/boss-and-shore-assets.md:43` V/L). Feat titles come from meta-Feats, as WoW's do. "Aquarist" (formerly 40 Tidemarks) becomes the meta-Feat "earn 40 Feat points", and the old 100-Tidemark title becomes "earn every power Feat" (its name is the owner's). Titles show in the Path window header. Guildmates would see them only if HELLO gains a title field; its fields today carry the Keeper level but no title (`D/gdd.md:587`).
- **Colours and frames.** Each rank title shows in its rank's quality colour, climbing white → green → blue → purple → orange → artifact gold. The colour is read at run time from `ITEM_QUALITY_COLORS`, so the player's colour overrides apply (`R/blizzlike-ui.md:172` V). The Path tab's level number follows `D/ui-style.md:260`. The cosmetic frames are chamber frame trims, offered as keepsakes (§4.4; trim art needs client probe P7), beside Brookwater's bought frames (K26).
- **Heritage Reef.** The growing centrepiece (`D/gdd.md:445-450`) now grows with rank:
  - level 10: coral 201354 and bubbles 165411 (`R/wow-assets.md:303,382` V);
  - level 30: coral tree 201355 (`R/wow-assets.md:302` V);
  - level 50: the Great Pearl display 112666 (`R/wow-assets.md:330` V);
  - levels 20 and 40: art ID TBD from `R/wow-assets.md` §5 (needs client probe P6).
- **K55's +2 talent points** at 60 Tidemarks retire with the track. Fork 5 covers the relocations.

## 5. Always a next goal

### 5.1 The goal tracker (K110)

**Look: Blizzard's objective tracker, rebuilt in our own frame.**
- **Model.** Forever loads the tracker: its TOC has no game-type gate and adds a camelot override (`UI/Blizzard_ObjectiveTracker/Blizzard_ObjectiveTracker.toc:36` V).
- **Art and fonts.** The header uses the module-header atlas `UI-QuestTracker-Secondary-Objective-Header` (`UI/Blizzard_ObjectiveTracker/Blizzard_ObjectiveTrackerModule.xml:22` V; DB2 rows include a c60 member: `SC/atlas_q.py` V). Text uses `ObjectiveTrackerHeaderFont` and `ObjectiveTrackerLineFont` (`UI/Blizzard_ObjectiveTracker/Blizzard_ObjectiveTrackerFonts.xml:202,210` V). The collapse button follows `ObjectiveTrackerModuleMinimizeButtonTemplate` (`…/Blizzard_ObjectiveTrackerModule.xml:4` V).
- **Bars and checkmarks.** One thin bar shows progress, gold while filling and green when full, on `bonusobjectives-bar-glow`, as Peg'gul's quest bar does (`FMG/Games/PegCraft/Quests.lua:304-312` V). `worldquest-tracker-checkmark` marks a finished line (DB2 V).
- **Placement.** We never register a module in Blizzard's tracker or `AlertFrame`, to avoid taint (`R/blizzlike-ui.md:328` V/I). The frame anchors below Blizzard's tracker, as The Fishing Log's does (`R/fishing-log-addon.md:276` V).
- **Style guide.** `D/ui-style.md` has no tracker row yet. The tracker keeps its rules: font objects only (`D/ui-style.md:99`), no pulsing and one frame at a time (`D/ui-style.md:445-452`). It is offered to the consolidation pass as a new component row.

**Content: five lines at most, and never a pity counter** (`D/brief.md:124-125`).
1. **Next level.** "Keeper 14 → 15 · 640 / 921" on the bar, with "brings: Legend trails, a choice".
2. **Next unlock.** The nearest of: Glimmer toward the next chamber tier or companion, a deed's key, or the next Feat within reach.
3-5. **Three suggestions for where you are fishing.** The page is the uiMapID, re-read after a zone change (`R/forever-api.md:269-270` V). The suggestions come in this order:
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
- **Layout** (`D/ui-style.md:169`, row 20). Anchored TOP (0, −190), strata `HIGH`, 418 wide, as Blizzard's banner (`EventToastManager.xml:536` V). The title is "Keeper Level 15" in `GameFont_Gigantic` (`:442` V). The subtitle, in `SystemFont_Shadow_Large`, lists the rewards: "Legend trails · +1 talent point · 150 Glimmer".
- **Sound.** Kit 888 (LevelUp.ogg), which has no SOUNDKIT name in Forever, so the call is guarded (`R/blizzlike-ui.md:231,315` V). It plays behind the addon's mute option, as both exemplars allow (`R/blizzlike-ui.md:263` V).
- **Timing.** It fades in over 0.5 s and out over 1.0 s, as Blizzard's event toasts do (`D/ui-style.md:417`). It holds about 4 s, and a click dismisses it (`D/ui-style.md:426`).
- **Etiquette.** One banner at a time, waiting out combat, instances, StaticPopups and game windows, as Curator's queue does (`CUR/UI/Toast.lua:267-273` V).
- **Bursts merge.** A level-up that arrives while a banner is showing or queued joins it, so the banner reads "Keeper Level 4" with levels 2-4's rewards on one line.
- **Ranks and milestones.** A rank adds its title. A milestone adds the line "A reward awaits on the Keeper's Path" (`D/ui-style.md:350`). **No window opens by itself.**
- **Not Curator's full screen.** Curator's level-up takes the whole screen (`CUR/UI/LevelUp.lua:7-11` V), and Peg'gul's end screen plays out a count-up (`FMG/UI/EndScreen.lua:3-7` V). The owner bans long unskippable reveals (`D/brief.md:110`), so the Path keeps Blizzard's short banner (`R/blizzlike-ui.md:88` I).

**The XP bars.**
- **In a window**, the Keeper bar is `ColoredProgressBarTemplate` in Green, reading "Keeper 12 · 340 / 900", as Forever's own pet XP bar does (`D/ui-style.md:163`, row 14).
- **On the Path tab**, the track bar rebuilds Blizzard's Legacy progress bar (`D/ui-style.md:164`, row 15).
- **XP gain** eases the bar up over about 0.3 s, silently (`D/ui-style.md:435`).
- **The Wayfarer bank** shows only in the Keeper bar's tooltip, for example "Wayfarer: 340 XP; doubles your catch XP until spent", and in the trip summary. It is not a new on-screen meter (`D/brief.md:124-125`; fork 1 B).

### 5.3 The trip summary's XP line (K112, extends K48)

K48 gives the trip summary a line every 10 catches and one on stopping (`D/gdd.md:187`). It is one summary instead of per-catch pop-ups (`D/brief.md:111-112`). In `D/ui-style.md` it is a flat panel about 330 wide. The panel refreshes in place every 10 catches and never opens itself, and its footer holds the Glimmer coin box and the XP gained (`D/ui-style.md:209-214`). The Path fills that footer's XP line:
- **Every 10 catches:** "Keeper +46 XP (Wayfarer +44) · 640 / 921 to level 15".
- **When fishing stops** (K46 lapses), the footer keeps the trip's totals: "Keeper +612 XP, levels 6-7 · next: level 8 brings visitors".
- **Bursts:** several levels in one refresh read as one clause ("levels 2-4").
- **The login ledger** (`D/gdd.md:620`) adds one clause: "Wayfarer: 380 XP from your travels waits for your next catches."

### 5.4 The Keeper's Path window

The binding anatomy is `D/ui-style.md` §3 (`D/ui-style.md:193,254-290`). In outline:
- **Frame.** A `PortraitFrameTemplate` window at about the Legacy window's 920×575, with Path · Orders · Feats · Talents tabs down the right edge and the `INV_Fishingpole_02` portrait (132932). Blizzard's own Forever-only Legacy System is the model (`UI/Blizzard_LegacySystem/Blizzard_LegacySystem.toc:3` V; `R/blizzlike-ui.md:34-36` V).
- **Path tab.** The rebuilt Legacy reward track: one card per level showing its listed reward, the milestone cards holding their choice (§4.4).
- **Orders tab.** K29's weekly orders and the banked daily, which never shows a streak (`D/ui-style.md:270-277`).
- **Feats tab.** One card per Feat, points on `UI-Achievement-Shield-1` (`D/ui-style.md:279-282`). **Flag for the consolidation pass:** ui-style aims the tab's summary bar at K39's Reef stages and titles (`D/ui-style.md:281`). Under K109 the Reef follows rank, so the bar aims at the next meta-Feat title.
- **Talents tab.** Three columns with a 5-point gate per tier and Apply / Reset (`D/ui-style.md:284-290`). **Flag for the consolidation pass:** ui-style names the GDD's Husbandry, Trade and Lore; amended K56 names them Husbandry, Angling and Aquascaping (§4.2).
- **Unclaimed rewards.** A yellow glow on the claim button and a static count badge on the minimap button (`D/ui-style.md:443`), never a pop-up. New Feats are marked the way Blizzard marks unviewed Legacy Challenges: set when earned, cleared when viewed (`UI/Blizzard_LegacyChallengeTracker/Blizzard_LegacyChallengeTracker.lua:51-77` V).
- **Sounds** (`D/ui-style.md:436-439`; kits V: `R/blizzlike-ui.md:223-238`):
  - open and close: 839 / 840;
  - tab: 841;
  - talent spend, refund and apply: 207765 / 207762 / 207763;
  - claim: 878.
- **Data.** `keeper = { xp, level, talents, respecFeeAt, bank, offers = { [level] = { k, p, v, taken } }, bountyXP }` and `feats = { [featId] = serverDay }` replace `tidemarks` (`D/gdd.md:736-737`). The change ships with a schema bump, a migration and a test (`REPO/AGENTS.md:34`).

## 6. Pacing targets and the new K-codes

| K | Constant | Value (provisional) |
|---|---|---|
| K101 | Keeper XP to the next level (supersedes K27) | `50 + 15·L^1.5`, rounded; cap 50 (K57). Cumulative: L5 455 · L10 2,116 · L15 5,500 · L20 11,020 · L25 19,021 · L30 29,805 · L35 43,641 · L40 60,780 · L45 81,453 · L50 105,877 |
| K102 | Direct XP added to K28 | Lunker 100. Fishing skill point above the account's best 5 (1,500 in all; per-catch rate unmeasured) |
| K103 | Feats (K58's deeds, folded) | Feat points = the old Tidemark values (1-4); 50 XP a point. Paid at once: Angler, Codex, Rarity, Husbandry, Aquarium, Collections and Explorer's "fish in N zones". Banked (K104): Kitchen and inns, Expeditions and Explorer's "5 zone themes". 0 XP: Seasons and Guild Waters. "A tournament fish" moves from Seasons to Collections, since tournament fish are not seasonal (`D/gdd.md:145,953`) |
| K104 | Wayfarer bank (supersedes K38) | Holds adjacent XP and all retroactive credit. Each catch's XP (catch, grade, restock) draws the same amount from it. Cap = max(300, 1.5 × XP to the next level), after WoW's 150 % rested cap (`R/wow-progression-systems.md:385` L). Only the weekly-allowance sources (dishes, quests, boss kills) stop at the cap, and XP that does not bank leaves their allowance unspent. One-time sources (zones, standings, adjacent Feats) and retroactive credit bank past the cap, so nothing earnable only once is lost. Shown in the XP bar's tooltip and the trip line only |
| K105 | Adjacent amounts and allowances | As in §3.2. Recurring ceiling 1,360 a week. Orders ask only for fishing and tank acts |
| K106 | Every level | 1 talent point from level 5 (46 at the cap; K55's +2 retired); Glimmer 10 × L, or 100 × L at levels 10 / 20 / 30 / 40 / 50 (26,240 in all) |
| K107 | Milestone choices | Levels 5, 10 … 50. Keepsake / Purse (100 × L) / Provision; drawn once at the level-up; never rerolled; claimed any time; a passed keepsake returns |
| K108 | Chamber deeds (amends K26's "opens at") | Saltreach 2 slots at level 10; Twilight Grotto 2 at 20; Wildwater Basin 2 at 25 with its key; Tidal Court 2 at 30 (or 20 with its key); the Shore at 35 when it ships. Paid tiers unchanged |
| K109 | Former Tidemark rewards (supersedes K39) | Croaker at level 14. Heritage Reef stage at each rank, finished at 50. Meta-Feat titles. The +2 talent points retire |
| K110 | Goal tracker | At most 5 lines: next level, next unlock, 3 suggestions here. Shown while fishing (K46) or when pinned; hidden in combat, instances and restrictions; a done line holds 5 s |
| K111 | Level-up banner | ui-style row 20. Fades in over 0.5 s, holds about 4 s, fades out over 1.0 s; a click dismisses. One at a time; merges bursts; kit 888 behind the mute option |
| K112 | Trip summary XP line (extends K48) | In the trip-summary panel's footer. Every 10 catches: XP with the Wayfarer share and the distance to the next level. When fishing stops: the trip's XP, the levels gained and the next level's reward |
| K113 | Path pacing targets | See the list below |
| K114 | Keeper's Bounty after the cap (fork 7) | Every 5,000 XP past level 50: a choice of Keepsake / Purse (5,000 Glimmer) / Provision, with no power. About every 15 / 9 / 7 h at C = 40 / 80 / 120 (late XP 340 / 540 / 736 an hour: `SC/final.py` I) |
| K115 | Path Glimmer check | Purses up to 26,240, plus milestone purses up to 27,500, plus the deeds' slots. `tools/pacing.lua` re-checks K69. If the one-time finish moves more than 5 % sooner at any C, the four later chambers' paid tiers rise by that share |

**K113 targets** (all provisional; `tools/pacing.lua` regenerates §2 from the real `Sim/` modules: `D/gdd.md:362`):
1. Level 2 on catch 1. Level 5 (talents, orders, the first choice) by 30 min at C = 40 and by 40 min at C = 30.
2. At least five levels gained in the first 2-h session at every C from 30, even with no skill-up XP. Model: level 7 at C = 30, six levels gained [I].
3. Journeyman inside a first long weekend, by 6 h at C = 30 (K69). Model: 3.7 h [I].
4. Mid-game, levels 15-30 take 1-3 sessions each at C = 40. Model: 1.1-2.6 [I].
5. Long tail, levels 40-50 take 5-8 sessions each at C = 40. Model: 5.9-7.2 [I].
6. The cap comes in 120-170 days at 2 h a day for C = 30-40. Model: 163 / 140 [I]. At no C does it come before every one-time sink is bought (K69). Model at C = 120: 131.9 h against 92 h [I].
7. Keeper 15 comes after the first-Epic pity cap at every C (`D/gdd.md:342`). Model: met [I].
8. Wayfarer payout never exceeds catch XP (structural). In typical play it is 5-12 % of all XP [I].

## 7. Anti-patterns to avoid

| Anti-pattern | Where the exemplars show it | What the Path does instead |
|---|---|---|
| **Gambling** | Curator's cases with keys and CS2 odds, and its Gambler tree (`R/curator-addon.md:39-41,423-424` V) | Offers are three visible, fixed rewards: no packs, boosters or rerolls. No talent gambles. Glimmer never buys odds (`D/owner-forks.md:100-101`) |
| **FOMO** | Curator's golden quests lost at the reset, and its limited editions (`R/curator-addon.md:438-443` V). The Fishing Log's daily bounties, 25-min frenzies and 7-day title (`R/fishing-log-addon.md:474-478` V). The GDD's dropped Tide Day (`D/gdd.md:48`) | No timed XP windows. Orders bank, and a finished order still pays after it expires (`R/curator-addon.md:97` V; Peg'gul pays unclaimed quests at the rollover: `FMG/Games/PegCraft/Quests.lua:4-5` V). Choices wait forever. The bank has no weekly reset. Holidays are cosmetic and return yearly |
| **Chores** | A daily stamp card (`R/curator-addon.md:175` V); daily-first boards; streaks (`D/brief.md:109`) | No daily login or inn XP. Orders are weekly-first with a banked daily (`D/owner-forks.md:135-138`). Adjacent XP is a bonus, never a requirement: every deed and chamber also has a fishing road (`D/gdd.md:563`) |
| **Missable rewards** | Missable one-time feats caused regret (`R/curator-addon.md:63,408` V/L). The Fishing Log's quest fish become uncollectable after the quest (`R/fishing-log-addon.md:326` L) | Every level reward is listed in advance and kept. A passed keepsake returns. Feats are retroactive. Once-only adjacent XP banks past the cap (K104). The Shore's deed reaches anyone already past 35. Seasonal Feats sit outside power |
| **Non-fishing grind out-earning fishing** | Curator counts a catch as one "gather" beside its kill bars (`R/curator-addon.md:32` V) | Payout never exceeds catch XP; weekly allowances; holidays and social pay 0; catch XP alone is 41-66 % of all XP in the model (§3.3) |
| **Inflated numbers and boosters** | Curator multiplied every reward by 10 (`R/curator-addon.md:148` V) and sells XP potions (`R/curator-addon.md:99` V). The Fishing Log's 620k-XP, roughly 930-hour title ladder gates nothing (`R/fishing-log-addon.md:20,473` V/I) | Small integers; no XP boosters or XP talents; a finite cap whose every level unlocks something |
| **Pop-ups over play** | Curator lost a player whose escort prompt sat behind an alert (`CUR/UI/Toast.lua:267-273` V) | Banners wait out combat, dialogs and windows; no window opens by itself (§5.2) |
| **Late-starter lockouts** | Curator's grey-level gating (`R/curator-addon.md:282,432` L) | No gate on any catch; alts' catches pay in full (§2) |
| **Churn** | Weekly rule changes and 10× retunes after launch (`R/curator-addon.md:43,422` L) | K-table retunes ship with a migration and a changelog; a talent rework comes with a free respec |

## Forks for the owner

1. **Adjacent XP: the Wayfarer bank (K104) replaces K38's daily cap.**
   - **A. The bank** *(recommended)*: cooking, quests, zones, bosses and reputation bank XP that your catches draw at most 1:1. It shows in the XP bar's tooltip and the trip line only. Fishing then stays the largest source by construction. A boss killed before you fish still pays, and once-only XP is never lost to the cap.
   - B. The same bank, also drawn on the Keeper bar as a lighter second fill in the style of WoW's rested XP (`UI-HUD-ExperienceBar-Fill-Rested`, DB2 V). That adds an on-screen meter and departs from ui-style row 14.
   - C. Keep K38: adjacent XP is paid at once, capped at 25 % of the server day's XP, so a day without fishing pays nothing for it.
2. **The curve (K101 supersedes K27).**
   - **A. `50 + 15·L^1.5`, cap 50** *(recommended)*: the cap at about 140 days at C = 40 and 66 days at C = 120 (2 h a day).
   - B. Keep K27: the cap about 23 % sooner (215 h at C = 40), and level 30 at 50 h instead of 66.
   - C. Cap 60, with talent points from level 10 making vanilla's 51: a WoW echo, at about 64 % more time (level 60 at 459 h at C = 40) [I, `SC/cap60.py`].
3. **Tank expansion as a level reward (K108).**
   - **A. Chamber deeds with 2 free slots at levels 10 / 20 / 25 / 30, and the Shore at 35; paid tiers unchanged** *(recommended)*.
   - B. As the GDD has it: levels only put chambers on sale.
   - C. A chamber's whole first tier free at its level. That removes 117,600 of the about 789,000 Glimmer of one-time sinks (15 %: K26). The finish line already comes before K69's 120-180 h at C = 80 and 120 (102 h and 92 h: `D/gdd.md:358`), and would come sooner still [I].
4. **Milestone choices (K107), within "every 5-10 levels" (`D/brief.md:122-123`).**
   - **A. Every 5 levels, 10 in all: Keepsake / Purse / Provision, no power, passed keepsakes return** *(recommended)*.
   - B. Every 10 levels, 5 larger choices.
   - C. Also allow power options (a talent point, a companion), which makes a pass a permanent regret.
5. **What becomes of K39's Tidemark rewards after the fold (K109).**
   - **A. The croaker joins at level 14, the Heritage Reef grows with rank, "Aquarist" becomes a meta-Feat, and K55's +2 talent points retire** *(recommended)*.
   - B. Keep a Feat-point threshold for the croaker and the +2 points. That is a deed track by another name, against `D/brief.md:121`.
6. **No XP from holidays or guild social (K105).** The computed brief listed both as XP sources.
   - **A. 0 XP, with cosmetic Feats, decor and visitors only** *(recommended)*. Seasonal content carries no power (`D/owner-forks.md:104-105`), and Trial and Veteran accounts cannot send (`R/forever-api.md:287` L).
   - B. A small banked amount (25 per holiday a year; 10 per guild visit, 5 a week). That gives seasonal and social content a little power.
7. **After the cap (K114).**
   - **A. The Keeper's Bounty: every 5,000 XP past level 50 brings a no-power choice** *(recommended)*. That is about every 15 h at C = 40.
   - B. The cap is the end, and XP stops counting.
   - C. Raise the cap by 5 when the Shore ships, as WoW's expansions raise the level cap.
8. **The goal tracker (K110).**
   - **A. Shown while fishing or when a goal is pinned; hidden in combat and instances; at most 5 lines** *(recommended)*.
   - B. Off by default, opened from the Path window.
   - C. Always shown, as Blizzard's quest tracker is.
