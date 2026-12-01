# Feats: the purist's achievement system

Date: 2026-12-01 · Status: pitch (lens: WoW achievement purist). Every mechanic here is **DEFAULT (unconfirmed)**, so no `Decided:` trailer may point at it (`docs/design/README.md:8-9`).

**The owner asked**, verbatim: "Can we design more point milestones? You can design as many as are meaningful and if the amount of feats needs to be adjusted sticking to tehe same design tenets so be it use your best judgment to make this the most fun". Earlier: "I dont want anythingto be bloated or feel mobile game-y but I want progression to feel robust and exciting" (brief.md:104-105).

**How to read.**
- **Tags.** [V] verified at the cited line (client data, Blizzard's UI source or a probe); [L] lead; [I] inferred, including every pacing number. A cited research line inherits its document's tag. Untagged text is this pitch's proposal.
- **Citations.** `name.md:N` is `docs/research/name.md` line N, except `gdd.md`, `keepers-path.md`, `ui-style.md`, `brief.md`, `owner-forks.md` and `depths/*.md`, which live in `docs/design/`. K-codes are the GDD's (gdd.md:138-209) and the Path's (keepers-path.md:311-327); F-codes are this pitch's (§7). P-numbers are the GDD's probes (gdd.md:790-813).
- **IDs.** Every ID appears at a cited line. "needs client probe" marks a client claim with no research behind it.
- **WoW conventions the research does not cover** (proto-drake metas, mount-count rewards) come from this pitch's brief and carry no citation.

## Summary

- **One list, one number, one ladder.** Feats, the Tidemark deeds folded into one list (brief.md:121), pay unspendable points in WoW's own denominations: 5, 10, 25 and 50. Feats of Strength pay 0 (wow-progression-systems.md:178-179). The points climb one **18-rung milestone ladder**, a rung every 50 points, the way Forever's own Legacy Challenges fill the Legacy reward track (15 / 25 / 40 / 55 of 65 points: wow-progression-systems.md:83). It is the list's own reward track, not a second deed track.
- **125 feats** in 10 categories plus Feats of Strength, worth 1,670 points, with 11 meta-feats and 5 Feats of Strength. K58 had 59 deeds worth 109 Tidemarks (gdd.md:197). All 59 survive.
- **Every rung changes something you see or use:** six Heritage Reef stages, two titles, two chamber trims, a Codex cover, a backdrop, a reef shimmer, a lighting preset, a shoal, the Standard (your guild-facing banner) and three power rewards.
- **Power is exactly K39's budget, no more:** the croaker and +2 talent points (gdd.md:178). They count only points from the six water categories. 46 + 2 = 48 talent points still buy just one capstone (keepers-path.md:193).
- **Metas pay prestige, proto-drake style.** The grand meta, *Heart of the Aquarium*, puts a sea serpent behind the Tidal Court's glass. Category metas give titles, companion liveries, showpieces and decor.
- **WoW conventions throughout:** a category tree, criteria lists and progress bars, account-wide credit stamped "earned by", retroactive credit at first login, hidden Feats of Strength, and a Track pin on the goal tracker.
- **Paced for 2 h a day** [I]. The first rung comes in the first session and the croaker on day 5. Then a rung comes every few days to about day 20, and roughly weekly after. The finished Reef lands near day 54 at C = 40 (day 41 at C = 80), shortly before the one-time sinks are all bought (gdd.md:350).
- **Lean.** No currency, no Glimmer from feats, no dailies, streaks, timers or missable feats. Bursts merge into one toast. A pure angler reaches every rung.

## 1. Decisions

### 1.1 One list, one number, one ladder
- The Tidemark track retires (brief.md:121). The Feats list is the only achievement list, and its points are never spent (wow-progression-systems.md:178). The ladder is how the list pays out, as Forever's Legacy Challenges feed an account-wide reward track (wow-progression-systems.md:7,83).
- keepers-path.md:373 calls a Feat-point threshold for the croaker and the talent points "a deed track by another name". That would be true of a second track with its own points. Here there is one list, one number on screen and one bar (ui-style.md:274), and the ladder is that list's reward track. The owner's new ask is for exactly these point milestones.
- The amendments this needs are in §1.6.

### 1.2 Denominations: 5 / 10 / 25 / 50, Feats of Strength 0 (F1)
- **WoW's own scale.** "10 each, 25 for metas, 50 for Universal Explorer; 5-point achievements arrived in Legion. Points cannot be spent", and Feats of Strength are "worth 0 points and hidden until earned" (wow-progression-systems.md:178-179).
- **Why not keep 1-4.** Forever's small-integer points are Legacy Points, a spendable trait currency (currency 4225: wow-progression-systems.md:64,82). Feat points that look like them would read as a second currency, which the owner ruled out (brief.md:110). WoW's scale reads as a score.
- **Weight at a glance.** 5 is a stepping stone, 10 a landmark, 25 a major goal or a meta, and 50 a capstone (three exist).
- **Not inflation.** Inflation multiplies rewards to no purpose, as Curator's 10× retune did (curator-addon.md:148). No feat is worth more than 50. The total, 1,670, is below Curator's 3,000-point title ladder (curator-addon.md:96), and feats pay no Glimmer.
- **Keeper XP stays put (F2).** K103's 50 XP a Tidemark becomes 3 XP a point (keepers-path.md:315). The 1,555 XP-bearing points pay 4,665 XP, against today's 99 × 50 = 4,950 [I]. As in K103, water feats pay at once, Azeroth and Depths feats bank (K104), and Seasons, Guild Waters and Feats of Strength pay nothing.

### 1.3 How many feats: 125
- **Baseline.** The computed brief's "109 deeds" is K58's point total: 59 deeds worth 109 Tidemarks, 99 of them outside Seasons and Guild Waters (gdd.md:197).
- **Why more.** The 59 deeds gave 3-10 per category and left gaps WoW players expect filled: catch counts, big fish, Legends past five, regional criteria lists, collection counts for companions, decor and visitors, water bosses, and metas. 125 gives each category 6-20 feats, one or two screens, with stepping stones between the landmarks.
- **Why not more.** Curator ships 391 achievements (curator-addon.md:95). Every feat here is a distinct goal (§9).
- **What changed.** All 59 deeds survive one-to-one. 66 are new, among them 11 metas and 5 Feats of Strength. Three deeds change their measure: "each further chamber" now means full size, because K108 opens chambers by level (keepers-path.md:320); "5 zone themes" becomes 10 postcards (AZ7), since a postcard brings its zone's theme (K65); and "3 reputation themes" becomes Honored with 3 home cities (AZ14).

### 1.4 WoW conventions
- **Account-wide** (wow-progression-systems.md:177). One list per account, and any character's actions count. Each earned feat stores its server day and "earned by" with the character's "First-Last" key (gdd.md:599). Nothing pays twice (wow-progression-systems.md:84).
- **Retroactive credit** comes at each character's first login, for whatever the client can read: skills (SK), standings (R), quests (Q, P22), dungeon kills (B, needs client probe), titles (TI), the Fish caught statistic (ST) and the migration's seeded catches. Seeded catches earn feats but no XP, as K70 pays them nothing (gdd.md:209).
- **Bursts merge.** Retroactive credit arrives as one toast and one chat line, "9 Feats earned before install · 85 points". A catch that earns several feats gives one toast too, as K111 merges level-ups (keepers-path.md:275).
- **Criteria and progress.** A count feat shows a bar ("3 / 5"). A list feat shows its criteria with checkmarks. A meta lists its feats, each one clickable.
- **Feats of Strength** pay 0, stay hidden until earned, and are never in a meta or rung (§6).
- **Tracking.** Any feat can be pinned to the goal tracker (keepers-path.md:257).

### 1.5 Power: K39's budget, counted from water points only (F4)
- **The budget.** One companion, the croaker, and +2 talent points. That is what K39 gave (gdd.md:178), and what K109 moved or retired (keepers-path.md:321). Nothing else from Feats carries power.
- **Water points.** A power rung counts only the six water categories: Angling, Codex, Specimens, Bloodlines, Aquarium and Collections. That is stricter than K39's "non-seasonal, non-social" rule (gdd.md:452).
  - Why stricter: Azeroth and Depths feats are largely retroactive or group content. Leaving that pool out means a well-travelled account cannot bank power from Cooking, standings, quests or relics before its first cast, the problem the pantry's rank key was added to stop (gdd.md:995). Retroactive Fishing skill and seeded catches still count: they are fishing.
  - The water count shows only in a power rung's tooltip. The screen shows one number.
- **Arithmetic.**
  - Talent points: 46 from levels (K106: keepers-path.md:318) + 2 = 48. Two capstones cost 52 (keepers-path.md:193), so a build stays a choice.
  - The croaker is one of 7 companions competing for 4 slots (K25: gdd.md:164).
- **Reachability floors** [I]. "Always available" leaves out R8 Paragons, the after-v1.0 camp feat, rumours (P11), The 1 Ring (LEAD only), the Sunday Extravaganza, coins (their source is open: gdd.md:478), Seasons, Guild Waters and raids.
  - Water points: 1,000 always available. The croaker is at 150 and the talent points at 350 and 650, which leaves 350 of slack.
  - Every rung: the top is 900. Water alone gives 1,000, so the top needs 90 % of it; water plus Azeroth gives 1,155 (78 %) and Depths on top 1,285 (70 %). A player who never breeds still has 1,020 with Azeroth.

### 1.6 Amendments (all DEFAULT; forks 2-3 in §10)

| Where | Today | This pitch |
|---|---|---|
| K58 (gdd.md:197) | 59 deeds, 109 Tidemarks, 11 categories | 125 feats, 1,670 points, 10 categories plus Feats of Strength |
| K39 (gdd.md:178); K109 (keepers-path.md:321) | track retired; croaker at level 14 (keepers-path.md:168); Reef stage per rank (keepers-path.md:227-231); "Aquarist" a meta, top title "every power Feat" (keepers-path.md:225) | croaker at rung 3; Reef at rungs 1, 4, 8, 12, 16 and 18; "Aquarist" at rung 2; top title at rung 18. Level 14 becomes an ordinary level. Ranks keep title, colour, pantry tier, chamber deed and choice (keepers-path.md:166-179) |
| K103 (keepers-path.md:315) | points 1-4, 50 XP a point | 5 / 10 / 25 / 50, 3 XP a point; Depths banks like Expeditions |
| K55; K106 (keepers-path.md:318) | 46 points; the +2 retired | 46, plus 2 from rungs 7 and 13 |
| Feats tab (ui-style.md:272-276) | cards grouped by deed category; bar aimed at Reef stages and titles | tree, summary and milestones view (§8). The bar's aim is unchanged, so keepers-path.md:299's flag is withdrawn |
| HELLO (gdd.md:587) | no title or points | adds points (2 B), title (1 B) and emblem (1 B), by estimate |
| SavedVariables (keepers-path.md:307) | `feats = { [featId] = serverDay }` | `feats = { [id] = { day, by } }`, `crit = { [id] = n }`, `rungs = { [n] = day }`. Schema bump with a migration and a test |

## 2. Signal legend

| Code | Client signal | Evidence |
|---|---|---|
| C | `CATCH_CONFIRMED`: `LOOT_READY` + `IsFishingLoot()`, committed on its `CHAT_MSG_LOOT` receipt. Item IDs from `Data/Catalog.lua` | forever-api.md:7 [V code]; never yet seen on a fishing window, so P1 (gdd.md:218) |
| T | Our own sim state: Codex, rolls, tank, breeding, purchases, decor, companions, visitors. Pure, with no client call | gdd.md:213-542 |
| SK | `GetProfessions` → `GetProfessionInfo` (Fishing is the 4th return, Cooking the 5th), re-read on `SKILL_LINES_CHANGED`. Any character; retroactive | forever-api.md:179-189 [V] |
| Z | `ZONE_CHANGED_NEW_AREA` → `C_Map.GetBestMapForUnit`, re-read after a delay | forever-api.md:269-270 [V] |
| Q | `QUEST_TURNED_IN`, plain 53 of 53 times. Credit from before install via `C_QuestLog.IsQuestFlaggedCompleted` needs P22 | instance-signals.md:19,172 [V]; gdd.md:813 |
| B | `ENCOUNTER_END` with `success == 1` (plain 26 of 26), keyed on each boss's whole ID set. Never `BOSS_KILL`, names or GUIDs. Credit from before install, through Legacy criteria or statistics, needs client probe (instance-signals.md:16-17) | instance-signals.md:9-17 [V/I] |
| R | `UPDATE_FACTION` → `C_Reputation.GetFactionDataByID`; retroactive | instance-signals.md:19,176 [V] |
| K | `LOOT_ITEM_CREATED_SELF` through `CHAT_MSG_LOOT`; Forever's wording is P10 | curator-addon.md:267; gdd.md:801 |
| IN | `IsResting` at logout and `PLAYER_UPDATE_RESTING` (P9) | curator-addon.md:269; gdd.md:800 |
| H | `C_Calendar.OpenCalendar` → `GetHolidayInfo` (dates P12), plus T for the holiday decor placed | forever-api.md:268; gdd.md:557,803 |
| RU | An innkeeper rumour (K64), which needs P11, plus C | gdd.md:554,802 |
| G | Our addon messages on GUILD, PARTY and WHISPER (P8; whispers to others P20) | gdd.md:570,799,811 |
| TI | `IsTitleKnown(maskID)` | boss-and-shore-assets.md:351 [V] |
| AU | Fishing Rack and Hut auras 1280341 / 1280342 (P16) | fishing-log-addon.md:393 [L] |
| ST | `GetStatistic(1518)` "Fish caught", per character. Never yet called with an argument, so it needs client probe | instance-signals.md:17 [V/I] |

No feat needs a catch inside an instance, which nobody has captured (instance-signals.md:15). The one possible exception is the coins, if their "City of Dalaran" proves to be the dungeon (instances-and-bosses.md:15); the coin feats already sit outside every floor.

## 3. The feat list

Feat icons are the related item's icon, read at run time (`C_Item.GetItemIconByID`: wow-assets.md:190), or a boss icon for Depths. Stars are written ★ here; on screen they follow ui-style.md:472.

**Angling** · water · 18 feats · 230 points · subcategories: Skill, Catches, Waters, Big fish, Oddities

| # | Feat | Pts | Criteria | Sig |
|---|---|---|---|---|
| AN1 | First Splash | 5 | Catch a fish into the aquarium | C |
| AN2 | Apprentice of the Line | 5 | Fishing 75 on any character | SK |
| AN3 | Journeyman of the Line | 10 | Fishing 150 on any character | SK |
| AN4 | Expert of the Line | 10 | Fishing 225 on any character | SK |
| AN5 | Artisan of the Line | 25 | Fishing 300 on any character | SK |
| AN6 | A Hundred Bites | 5 | 100 account catches | C |
| AN7 | A Thousand Bites | 10 | 1,000 account catches | C |
| AN8 | Five Thousand Bites | 25 | 5,000 account catches | C |
| AN9 | Ten Waters | 5 | A catch on 10 Codex pages | C, Z |
| AN10 | Twenty Waters | 10 | A catch on 20 pages | C, Z |
| AN11 | Thirty Waters | 25 | A catch on 30 pages | C, Z |
| AN12 | Prize of the Day | 5 | A Prize-grade catch (K13) | C |
| AN13 | Colossal! | 10 | A Colossal catch (K13) | C |
| AN14 | Lunker! | 10 | A Lunker (K41) | C |
| AN15 | Home-Water Heavyweights | 25 | Lunkers on 5 different pages | C |
| AN16 | Hot Water | 10 | Fish The 1 Ring 8350 out of the Ironforge lava (forever-fishing.md:289 [L]). Withdrawn if Forever's captures show it cannot be fished | C |
| AN17 | Fireside Angler | 10 | One catch under the Fishing Rack's buff and one under the Hut's; after v1.0 | C, AU |
| AN18 | **The Long Line** (meta) | 25 | AN5, AN7, AN10, AN13, AN15 | T |

**Codex** · water · 16 feats · 310 points · subcategories: Species, Pages, Legends, Regions

| # | Feat | Pts | Criteria | Sig |
|---|---|---|---|---|
| CX1 | Five Species | 5 | 5 species in the Codex | C |
| CX2 | Ten Species | 10 | 10 species | C |
| CX3 | Twenty Species | 10 | 20 species | C |
| CX4 | Thirty Species | 25 | 30 species | C |
| CX5 | Charted Thrice | 5 | 3 pages at ★ Charted | T |
| CX6 | Ten Pages Charted | 10 | 10 pages at ★ | T |
| CX7 | Surveyor | 10 | 3 pages at ★★ Surveyed | T |
| CX8 | Master Surveyor | 25 | 10 pages at ★★ | T |
| CX9 | A Legend Landed | 25 | A page's Legend (K40) | T |
| CX10 | Five Legends | 25 | 5 Legends | T |
| CX11 | Fifteen Legends | 50 | 15 Legends | T |
| CX12 | Charted: Eastern Kingdoms | 25 | ★ on every Eastern Kingdoms page, as a criteria list; K61's optional rows never block it | T, Z |
| CX13 | Charted: Kalimdor | 25 | ★ on every Kalimdor page | T, Z |
| CX14 | Charted: Forever's Waters | 25 | ★ on Mount Hyjal 2482, Zephras Isle 2521, Darkspear Islands 2524, Riverglades 2548 and Shen'dralas 2652 (gdd.md:465) | T, Z |
| CX15 | Rumour Has It | 10 | Catch 5 species while their rumour holds (K64) | RU |
| CX16 | **Every Water Charted** (meta) | 25 | CX4, CX8, CX10, CX12, CX13 | T |

**Specimens** · water · 9 feats · 120 points · subcategories: Quality, Sheens

| # | Feat | Pts | Criteria | Sig |
|---|---|---|---|---|
| SP1 | Uncommon Find | 5 | First Uncommon (K14) | C |
| SP2 | Rare Find | 5 | First Rare | C |
| SP3 | Epic Find | 10 | First Epic | C |
| SP4 | Legendary Find | 25 | First Legendary, wild or bred | C, T |
| SP5 | First Shimmer | 5 | First sheen; K15 promises one by catch 12 | C |
| SP6 | Three Sheens | 10 | Own an Opaline, a Gleam and a Ghost at once | T |
| SP7 | Blue Water | 10 | Every slot of a chamber with 6 or more slots holds Rare or better | T |
| SP8 | Hall of Legends | 25 | 5 Legendary residents on display at once | T |
| SP9 | **Connoisseur of Scales** (meta) | 25 | SP4, SP6, SP7, SP8 | T |

**Bloodlines** · water · 10 feats · 210 points (75 of them in R8)

| # | Feat | Pts | Criteria | Sig |
|---|---|---|---|---|
| BL1 | New Life | 5 | Hatch a fry | T |
| BL2 | All Grown Up | 10 | Raise a fry to adult (K19) | T |
| BL3 | Bred Shimmer | 10 | Hatch a fry that shows a sheen | T |
| BL4 | Three Generations | 10 | A line 3 generations deep | T |
| BL5 | Five Generations | 25 | A line 5 generations deep | T |
| BL6 | Starlit Pair | 25 | Hatch a fry with a matched Starlit pair (K14) | T |
| BL7 | Bred to Glory | 25 | Raise a bred Legendary to adult | T |
| BL8 | First Paragon | 25 | Meet a Paragon target; R8 (gdd.md:400) | T |
| BL9 | Paragon Line | 50 | Meet 6 Paragon targets; R8 | T |
| BL10 | **Line of Kings** (meta) | 25 | BL2, BL3, BL5, BL6, BL7 | T |

**Aquarium** · water · 20 feats · 255 points · subcategories: Chambers, Companions, Decor, Visitors

| # | Feat | Pts | Criteria | Sig |
|---|---|---|---|---|
| AQ1 | Banded Cask | 5 | Buy Brookwater's Banded Cask (K26) | T |
| AQ2 | Glass Tank | 5 | Buy the Glass Tank | T |
| AQ3 | Reef Tank | 10 | Buy the Reef Tank | T |
| AQ4 | Grand Basin | 10 | Buy the Grand Basin | T |
| AQ5 | Full Sail | 10 | Saltreach at 12 slots | T |
| AQ6 | Lamps in the Grotto | 10 | Twilight Grotto at 8 slots | T |
| AQ7 | Wildwater Tamed | 10 | Wildwater Basin at 8 slots | T |
| AQ8 | Court in Session | 10 | Tidal Court at 8 slots | T |
| AQ9 | A Helping Fin | 5 | Own a companion | T |
| AQ10 | Four Companions | 10 | Own 4 companions | T |
| AQ11 | The Full Roster | 25 | Own all 7 companions (K59) | T |
| AQ12 | Homely Waters | 5 | Own 25 decor pieces | T |
| AQ13 | Well Appointed | 10 | Own 50 decor pieces | T |
| AQ14 | A Hundred Treasures | 25 | Own 100 decor pieces | T |
| AQ15 | Set Piece | 5 | Complete a decor set (K36) | T |
| AQ16 | Five Sets | 10 | Complete 5 sets | T |
| AQ17 | First Visitor | 5 | A visitor's first visit (K30) | T |
| AQ18 | Ten Visitors | 10 | 10 visitors in the Visitors' Log | T |
| AQ19 | **The Grand Aquarium** (meta) | 25 | AQ4, AQ5, AQ6, AQ7, AQ8, AQ11, AQ13 | T |
| AQ20 | **Heart of the Aquarium** (grand meta) | 50 | AN18, CX16, SP9, BL10, AQ19, CO10 | T |

**Collections** · water · 10 feats · 135 points · subcategories: Coin Hoard, Finds, Trophy Wall, Extravaganza

| # | Feat | Pts | Criteria | Sig |
|---|---|---|---|---|
| CO1 | Ten Hero Coins | 10 | 10 coins in the Coin Hoard (K61) | C |
| CO2 | Twenty Hero Coins | 10 | 20 coins | C |
| CO3 | Thirty Hero Coins | 25 | 30 coins; never all 44 (K61) | C |
| CO4 | Finders Keepers | 5 | 5 Finds | C |
| CO5 | Beachcomber | 10 | 15 Finds | C |
| CO6 | Trophy Shelf | 5 | 5 trophies on the Trophy Wall | C |
| CO7 | Trophy Room | 10 | 15 trophies | C |
| CO8 | Tournament Catch | 10 | A rare tournament fish: 19803, 19805, 19806 or 19808 (forever-fishing.md:102) | C |
| CO9 | Full Tackle Box | 25 | All four | C |
| CO10 | **Cabinet of Curiosities** (meta) | 25 | CO2, CO5, CO7. If coins prove unfishable (gdd.md:478), CO2 leaves the meta | T |

**Azeroth** · adjacent · 16 feats · 165 points · subcategories: Kitchen and inns, Postcards, Quests, Reputation

| # | Feat | Pts | Criteria | Sig |
|---|---|---|---|---|
| AZ1 | Apprentice Cook | 5 | Cooking 75 on any character | SK |
| AZ2 | Journeyman Cook | 5 | Cooking 150 | SK |
| AZ3 | Expert Cook | 10 | Cooking 225 | SK |
| AZ4 | Artisan Cook | 10 | Cooking 300 | SK |
| AZ5 | From Line to Pan | 10 | Cook 25 fish dishes | K |
| AZ6 | Hearthside | 10 | Log out resting on 10 different server days, in any order; never a streak | IN |
| AZ7 | Wish You Were Here | 5 | 10 postcards, the first visits to zones with water (K65) | Z |
| AZ8 | Well-Stamped | 10 | 25 postcards | Z |
| AZ9 | Every Shore a Postcard | 25 | 40 postcards | Z |
| AZ10 | Pagle's Pupil | 10 | Quest 6607 turned in (forever-fishing.md:59) | Q |
| AZ11 | Lucky Coin | 5 | Quest 99143 turned in (forever-fishing.md:113) | Q |
| AZ12 | Balanced Scales | 10 | Quests 97065, 97066 and 97067 turned in (forever-fishing.md:104) | Q |
| AZ13 | Honored at Home | 5 | Honored with a home city, which gives K65's decor set | R |
| AZ14 | Three Banners | 10 | Honored with 3 home cities | R |
| AZ15 | Exalted at Home | 10 | Exalted with a home city, which gives K65's trim | R |
| AZ16 | **Azeroth Feeds the Water** (meta) | 25 | AZ4, AZ6, AZ8, AZ10, AZ15 | T |

**Depths** · adjacent · 9 feats · 130 points · **HOOK.** `depths-and-shores.md` does not exist yet, and `depths/*.md` are pitches, not decisions. These feats hold the category's shape with real encounter IDs (instances-and-bosses.md:107-121,316,318,331); the Depths design finalises them.

| # | Feat | Pts | Criteria | Sig |
|---|---|---|---|---|
| DP1 | First Relic | 5 | A dungeon relic set, from a dungeon's first clear by any character (K65) | B |
| DP2 | Five Relics | 10 | 5 relic sets | B |
| DP3 | Ten Relics | 25 | 10 relic sets | B |
| DP4 | Fathom-Lord | 10 | Ghamoo-ra 2916, Lady Sarevess 2915, Gelihast 2914, Old Serra'kis 2912 and Aku'mai 2910, or the same five in the set 2761-2767 | B |
| DP5 | Murloc Kings | 10 | Gelihast (2914 or 2763), Cookie 2746 and Mutanus 592 | B |
| DP6 | Hydra-Bane | 10 | Aku'mai (2910, 2767 or 2891) and Gahz'rilla 594. Gahz'ranka 790 joins as a hidden, optional criterion if Zul'Gurub opens (instances-and-bosses.md:14) | B |
| DP7 | Sirens and Naga | 10 | Lady Sarevess (2915 or 2762), Tidemistress Ca'zass 3410 and Var'Taka 3475 | B |
| DP8 | The Drowned City | 25 | All six: 3474, 3475, 3476, 3478, 3511 and 3479 | B |
| DP9 | **Fathoms Deep** (meta) | 25 | DP4, DP5, DP6, DP7, DP8 | T |
| hook | Raids | — | IDs TBD from the DungeonEncounter DB2 after the raids open on 9 Dec 2026 (instances-and-bosses.md:7; instance-signals.md:14) | B, needs client probe |
| hook | The Shore | — | Ships with the Shore's deed at Keeper 35 (keepers-path.md:175,209) | T |

**Seasons** · yearly · 6 feats · 55 points · no power, outside every power count (owner-forks.md:104-105; gdd.md:452)

| # | Feat | Pts | Criteria | Sig |
|---|---|---|---|---|
| SE1 | Winter at the Water | 5 | During the Feast of Winter Veil or the Lunar Festival, place that holiday's decor, such as the lanterns 199855-199858 (gdd.md:557) | H |
| SE2 | Spring at the Water | 5 | The same during Love is in the Air, Noblegarden or Children's Week | H |
| SE3 | Summer at the Water | 5 | The same during the Midsummer Fire Festival or the Fireworks Spectacular | H |
| SE4 | Autumn at the Water | 5 | The same during the Harvest Festival or Hallow's End | H |
| SE5 | Both Halves of the Year | 10 | Catch a Raw Winter Squid 13755 and a Raw Summer Bass 13756 | C |
| SE6 | **A Year at the Water** (meta) | 25 | SE1, SE2, SE3, SE4, SE5 | T |

Holiday names come from the client's HolidayNames table (wow-progression-systems.md:68). Which ones run, and when, is P12.

**Guild Waters** · social · 6 feats · 60 points · no power. Trial and Veteran accounts cannot send (forever-api.md:287), so they lose only these cosmetics.

| # | Feat | Pts | Criteria | Sig |
|---|---|---|---|---|
| GW1 | House Calls | 5 | Visit 5 guildmates' showcase chambers | G |
| GW2 | Lines in the Water | 5 | Finish a guild or party derby | G |
| GW3 | Derby Host | 10 | Host a derby that 3 or more anglers finish | G |
| GW4 | Shared Blood | 5 | Send a gene gift | G |
| GW5 | Guild Cross | 10 | Raise a "guild cross" fry to adult | G, T |
| GW6 | **Good Neighbours** (meta) | 25 | GW1, GW2, GW3, GW4, GW5 | T |

**Totals** [I, checked by script]: 125 feats and 1,670 points. Water categories hold 1,260 points, adjacent ones 295 and seasonal or social ones 115.

## 4. The point milestone ladder (F3)

**Rules.**
- **The count.** One number, Feat points from every category. Power rungs (marked W) count water points only (§1.5), shown in that rung's tooltip.
- **Listed in advance, granted at once.** Every rung's reward is listed ahead, as trainers list theirs (gdd.md:406), and grants itself. There is no claim button and no choice: pick-1-of-3 stays at milestone levels (brief.md:122-123).
- **Looks are options.** A trim, backdrop, light or Codex cover becomes a selectable option, so nothing restyles a tank unasked. The Reef and the croaker arrive at once.
- **Permanent.** Rungs never expire or reset, and points never fall.
- **The Heritage Reef** is one centrepiece, placed in the chamber the player picks (Brookwater by default). It sits outside the Comfort budget (K36) and draws as one decor group in the 3D budget (K34; fileIDs need P6). Under the icon tank it shows as decor icons.
- **Pacing** [I]. A throwaway model over GDD §6.4 (gdd.md:336-354) and the Path's level table (keepers-path.md:78-89). It follows a solo angler (water plus Azeroth, owner case: Cooking 300 at install) playing 2 h a day.
  - Skill, coin and postcard times are guesses, since skill-ups per catch are unmeasured (gdd.md:627).
  - Players who also run dungeons reach rungs 14-18 about a third sooner.
  - A W rung reads water points, so it can land after the next cosmetic rung, as rung 13 does.

| # | At | Reward: what you see or use | Kind | ≈ h at C = 40 / 80 (day at C = 40) |
|---|---|---|---|---|
| 1 | 50 | **Heritage Reef, stage 1:** coral 201354 with rising bubbles 165411 (wow-assets.md:303,382) | cosmetic | 0.4 / 0.3 (day 1) |
| 2 | 100 | **Title "Aquarist"**, K39's own (gdd.md:178) | title | 2.4 / 1.3 (day 2) |
| 3 | 150 W | **The croaker joins**, free: every 5 min each Content fish sheds an extra mote (K59) | power-capped | 9 / 6 (day 5) |
| 4 | 200 | **Reef stage 2:** starfish 201331 and barnacle rock 201352 (wow-assets.md:304-305) | cosmetic | 9.4 / 6.2 (day 5) |
| 5 | 250 | **Feat trim:** the achievement wood border 130672 around any chamber's water well (wow-assets.md:205; ui-style.md:55; P7) | cosmetic (frame) | 12 / 9 (day 7) |
| 6 | 300 | **Codex cover:** journal pages on the achievement parchment 130661, missing cells on its grey twin 130660 (wow-assets.md:203-204) | cosmetic (Codex) | 15 / 11 (day 8) |
| 7 | 350 W | **+1 talent point** (47) | power-capped | 26 / 19 (day 13) |
| 8 | 400 | **Reef stage 3:** coral tree 201355 (wow-assets.md:302) | cosmetic | 25 / 18 (day 13) |
| 9 | 450 | **Reef shimmer:** enchant sparkle 166027 and a bubble emitter 199932 play over the reef (wow-assets.md:383,388; P5, P6) | cosmetic (effect) | 29 / 22 (day 15) |
| 10 | 500 | **Backdrop:** the Deeprun Tram's loading screen 131834, the tunnel aquarium, for any chamber (wow-assets.md:354; P7) | cosmetic (backdrop) | 33 / 24 (day 17) |
| 11 | 550 | **The Standard:** a hanging banner rebuilt from `BossBanner-BgBanner-Top`, `-Mid` and `-Bottom` (file 1093802: boss-and-shore-assets.md:345) carrying one earned emblem. It heads your Guild Waters card, visits and brag tokens | cosmetic (guild banner) | 36 / 27 (day 18) |
| 12 | 600 | **Reef stage 4:** lagoon coral 1103146 and bush coral 344225 (wow-assets.md:306,308) | cosmetic | 40 / 30 (day 20) |
| 13 | 650 W | **+1 talent point** (48) | power-capped | 75 / 48 (day 38) |
| 14 | 700 | **Heritage light:** a gold scene light and fog preset for any chamber (gdd.md:514; P3) | cosmetic (lighting) | 66 / 39 (day 33) |
| 15 | 750 | **A shoal:** the fishing-pool model 219404 swirls behind the glass (wow-assets.md:323,334; P6) | collection (decor) | 77 / 49 (day 39) |
| 16 | 800 | **Reef stage 5:** Azshara bubbles 201286 and a coral tube 306867 (wow-assets.md:307,384) | cosmetic | 87 / 58 (day 44) |
| 17 | 850 | **Gold trim:** Blizzard's `Dialog` nine-slice, the top of the GDD's frame layer (gdd.md:511; ui-style.md:387) | cosmetic (frame) | 96 / 70 (day 48) |
| 18 | 900 | **The finished Reef**, crowned by the Great Pearl display 112666 (wow-assets.md:330), and the **top title**: K39's last title, which the owner names (placeholder "Reefwarden") | cosmetic and title | 107 / 82 (day 54) |

**Why this shape.**
- **The Reef is the spine.** Levels grow what the tank can do; Feats grow what it shows.
- **Early rungs come fast**, because early progress raises completion (wow-progression-systems.md:405).
- **Power rungs are spaced** at days 5, 13 and 38.
- **The top lands shortly before the one-time sinks are all bought** (gdd.md:350) and well before the level cap (keepers-path.md:89), so the Reef finishes with the aquarium.
- **What remains after it:** 770 points of long tail, the metas' own rewards (§5) and the Keeper's Bounty (K114).

## 5. Meta-feats and category rewards

**Rules.**
- **A category's meta is its completion reward**, as in WoW, where metas carry the big rewards.
- **100 % of a category** adds only a gold check on its tree entry. Completionism never gates anything.
- **What a meta never needs:** a Feat of Strength, R8, or a raid. The grand meta needs only water metas.
- **A livery** swaps a companion's display and nothing else; its job is unchanged.
- **A showpiece** is a creature display drawn as moving decor in one chamber. It is never a resident, has no job and produces nothing. It is one actor in K34's budget and a portrait under Focus 3D or the icon tank. The DB2-only displays among them need P4.
- **Collection counts carry a reward**, in the spirit of WoW's mount and pet count rewards: AQ11 and AQ14 below.

| Feat | Reward | Kind |
|---|---|---|
| AN18 The Long Line | Title "the Unhurried"; a giant fishing bobber 201000 floats at the surface (wow-assets.md:318) | title, decor |
| CX16 Every Water Charted | Title "the Chartmaker"; backdrop: Blizzard's fishing profession art 4723316 (Listed: wow-assets.md:367; P7) | title, backdrop |
| SP9 Connoisseur of Scales | Showpiece: the dark-diamond crab 147042 walks Brookwater's floor (wow-assets.md:88) | showpiece |
| BL10 Line of Kings | Title "Lineagewright"; the pink baby-murloc look 15396 for the murloc gleaner (wow-assets.md:98) | title, livery |
| AQ11 The Full Roster | The white sea-turtle look 2307 for the turtle steward (wow-assets.md:111), the "albino" milestone mount re-cast | livery |
| AQ14 A Hundred Treasures | The Jinyu fish trap 633051 (wow-assets.md:322) | decor |
| AQ19 The Grand Aquarium | A waterfall 200202 for a chamber's back wall (wow-assets.md:333; P6) | decor |
| CO10 Cabinet of Curiosities | The black makrura look 1246 for the makrura valet (wow-assets.md:96) | livery |
| AZ16 Azeroth Feeds the Water | Title "the Well-Travelled"; the tropical frog look 6297 for the croaker (wow-assets.md:92) | title, livery |
| DP9 Fathoms Deep | Title "Depth-Warden"; the Aku'mai icon 236403 as a Standard emblem (boss-and-shore-assets.md:332, Listed) | title, emblem |
| SE6 A Year at the Water | Title "of Four Seasons"; showpiece: an orca 4591 cruises Saltreach (wow-assets.md:105) | title, showpiece |
| GW6 Good Neighbours | Title "the Neighbourly"; the fishing icon 236573 as a Standard emblem (ui-style.md:187) | title, emblem |
| AQ20 Heart of the Aquarium | Title "of the Endless Tide"; showpiece: a sea serpent 138221 behind the Tidal Court's glass (wow-assets.md:109) | title, showpiece |

Seasonal and social metas give cosmetics only (owner-forks.md:104-105; gdd.md:452). No title collides with Forever's CharTitles rows (boss-and-shore-assets.md:351), The Fishing Log's ranks (fishing-log-addon.md:156-160) or the Keeper ranks (K57). None reuses "Legacy" (gdd.md:79).

## 6. Feats of Strength

**Rules.** 0 points; hidden until earned (wow-progression-systems.md:179); never in a meta or rung. Every one stays earnable by anyone, forever: no realm firsts, no "in your first N catches", nothing time-limited, because missable feats caused regret (curator-addon.md:408).

| # | Feat | Criteria | Sig | Why it is a Feat of Strength |
|---|---|---|---|---|
| FS1 | Riggle's Forty | Win the Stranglethorn Extravaganza: quest 8193 turned in with the first 40 Speckled Tastyfish 19807 (forever-fishing.md:92 [L]) | Q; TI 37 while the week's title lasts (forever-fishing.md:93 [L]) | competitive (first 50 per ruleset), and open every Sunday |
| FS2 | First Past the Post | Finish first in a derby on flat water (gdd.md:603) | G | competitive and social |
| FS3 | Born Under Starlight | Catch a wild fish carrying a matched Starlit pair, about 0.0036 % of wild fish (K49) | C, T | pure luck, with no pity |
| FS4 | The Big One | Catch a Lunker at 1.58× its species maximum or more, the top 5 % of K41's 1.2-1.6× | C, T | pure luck; badged "rolled" (gdd.md:473) |
| FS5 | Ten Thousand Fish | Any character's "Fish caught" statistic 1518 reads 10,000 or more (instance-signals.md:17) | ST, needs client probe | WoW's own count, retroactive |

## 7. Reward catalogue and constants

**Power: the whole budget of the Feats pillar.**
- **The croaker.** One of 7 companions for 4 slots (K25), so it widens a choice rather than adding a slot.
- **+2 talent points,** for 48 in all. Two capstones need 52.
- **Where power is counted.** Only from water points. Seasons, Guild Waters, Depths and Azeroth points never move a power rung; a water meta's points count like any water points, but no meta reward and no Feat of Strength carries power.
- **The cap.** No feat reward is a production multiplier. The croaker's extra mote sits outside the ×4 cap, as K42 already has it (gdd.md:181).

**Cosmetic catalogue.**
- 10 titles: 2 from rungs, 8 from metas.
- 6 Heritage Reef stages, with 10 models and effects.
- 2 trims and 1 Codex cover.
- 2 backdrops and 1 lighting preset.
- 1 reef shimmer.
- 4 decor pieces: the shoal, the bobber, the fish trap and the waterfall.
- 4 companion liveries and 3 showpieces.
- The Standard, with 2 earned emblems.

**Keeper XP:** 4,665 in all at 3 a point, against K103's 4,950. **Glimmer:** none.

| F | Constant | Value (provisional) |
|---|---|---|
| F1 | Denominations | 5 / 10 / 25 / 50; Feats of Strength 0 |
| F2 | Feat XP | 3 Keeper XP a point, paid or banked as in K103. Seasons, Guild Waters and Feats of Strength pay 0. Seeded catches (K70) earn feats but no XP |
| F3 | Ladder | 18 rungs, one every 50 points from 50 to 900. Rungs 150, 350 and 650 are power rungs, read in water points |
| F4 | Water points | Angling, Codex, Specimens, Bloodlines, Aquarium and Collections; read by power rungs only |
| F5 | Retroactive credit and bursts | Each character's first login reads SK, R, Q, B, TI and ST. One toast and one chat line per burst |
| F6 | Feats of Strength | 0 points; hidden until earned; never in a meta or rung; always earnable |

## 8. UI: the Feats tab and the toast

**Where.** The Feats tab of the Keeper's Path window, a `PortraitFrameTemplate` at about 920×575 (ui-style.md:186,248,272-276). It is not a new window. The retail achievement frame is load-on-demand, so it is rebuilt, never inherited (ui-style.md:39; blizzlike-ui.md:316).

```
┌[INV_Fishingpole_02]─────────────── Keeper's Path ───────────────[X]┐
│ ◈ 512  Feat points        [======bar======] 550 · The Standard      │ summary band
│┌─ Categories ───┐┌─ Feats ───────────────────────────────────────┐ │
││ Summary        ││ [icon] Lunker!                          ◈ 10  │ │ Legacy challenge card
││ Angling  12/18 ││        A Lunker.        ✓ 3 Dec · Ondra-Brand │ │
││   Skill        ││ [icon] Home-Water Heavyweights          ◈ 25  │ │
││   Catches      ││        Lunkers on 5 pages  [====  3 / 5 ] Track│ │
││ Codex     9/16 ││                                               │ │
││ ...            ││                                               │ │
││ Feats of Str.  ││ [Search…]                       [All ▾]       │ │
│└────────────────┘└───────────────────────────────────────────────┘ │
└────────────────────────────────────────────────────────────────────┘ side tabs on the right edge
```

- **Summary band.** The Legacy point summary (520×36: ui-style.md:274). The total sits on `UI-Achievement-Shield-1`, and the row 15 bar (`Legacy-Progressbar-BG`, `-Fill`, `-Frame`: ui-style.md:157) aims at the next rung.
- **Category tree.** On the left, where the Legacy challenges page keeps its category list (ui-style.md:264), with `PetList-Button*` rows (ui-style.md:151). Subcategories are indented, and each line reads "earned / total".
- **Feat cards.**
  - Frame: `Legacy-Challenge-Cards` at 516×122, with the title on `-Cards-Ribbon-Brown` in `GameFontHighlightLarge` and the description in `SystemFont_Shadow_Med1` (ui-style.md:264-267).
  - Points on `UI-Achievement-Shield-1`, not on Forever's Legacy emblem (ui-style.md:273).
  - Earned: the full card, `worldquest-tracker-checkmark`, the date and "earned by". Unearned: `GameFontDisable` and a desaturated icon (ui-style.md:275).
  - An "account-wide" tag in `ACCOUNT_WIDE_FONT_COLOR` (ui-style.md:129).
- **Criteria.** A click expands the card.
  - A count shows a thin bar, gold while filling and green when full, on `bonusobjectives-bar-glow`, as the goal tracker does (keepers-path.md:241).
  - A list shows its criteria with checkmarks. A meta lists its feats as links.
  - No feat bar is ever a pity meter: pity stays in tooltips (brief.md:124-125; ui-style.md:155).
- **Summary page**, the default view.
  - The last 5 feats earned.
  - One Green `ColoredProgressBarTemplate` bar per category (ui-style.md:158).
  - The next three rungs as Legacy reward cards.
- **Milestones view.** The 18 rungs on the Path tab's reward-track art: `Legacy-Rewards-Tracker-Cards`, `-Cards-Green` for the latest, `-Cards-Disable` for the future, `-Icons-Frame` and `-Diamond` (ui-style.md:251-261). A power rung adds a "water points" line to its tooltip.
- **Feats of Strength.** The tree's last entry. The shield shows no number; dedicated no-points shield art needs client probe.
- **Controls.** Search and a filter (All · Earned · Unearned · Tracked), on row 12 (ui-style.md:154). A Track toggle on each card pins the feat to the goal tracker (keepers-path.md:257).
- **Sounds.** Tab 841; toggles 856 and 857 (ui-style.md:437). If a toast click opens the window straight to Feats, it plays `ACHIEVEMENT_MENU_OPEN` 13832 and, on close, 13833 (blizzlike-ui.md:239).
- **Unviewed feats.** Marked as Blizzard marks unviewed Legacy Challenges (keepers-path.md:301). The minimap button gets a static count, never a pulse (ui-style.md:440,449).

**The toast** (ui-style.md:161, row 19). The achievement alert, rebuilt at 300×101:
- **Art:** `UI-Achievement-Alert-Background`, `UI-Achievement-IconFrame` and `UI-Achievement-Shield-1` with the points, plus `-Glow-glow` and `-shine` (blizzlike-ui.md:198).
- **Text:** "Feat earned" in `GameFontBlackTiny`.
- **Sound:** 878. Retail's fanfare, kit 12891, is absent in Forever (blizzlike-ui.md:241).
- **Timing:** Blizzard's alert timing, 0.2 s in, 4.05 s held, 1.5 s out; mouse-over pauses the fade (ui-style.md:409-410).

```
┌ UI-Achievement-Alert-Background ───────────────────┐
│ [IconFrame]  Feat earned                    [◈ 25]  │
│              Home-Water Heavyweights                │
│              Milestone 550: The Standard            │
└─────────────────────────────────────────────────────┘
```

- **One at a time.** Toasts queue, wait out combat and game dialogs, and only one shows (ui-style.md:419-420).
- **Merged lines.** A burst becomes one toast ("3 Feats · 35 points"). A rung reached in the same moment is the toast's third line, never a second pop-up.
- **Clicks.** Left-click opens the feat; right-click dismisses (ui-style.md:200).
- **Feats of Strength and metas.** A Feat of Strength's toast hides the number. A meta's third line names its reward.

**Guild-facing.**
- **The Guild Waters card** reads "Keeper 23 · 31 species · 512 feat points · Aquarist" under the Standard (ui-style.md:315).
- **HELLO** carries the three fields (§1.6), labelled "self-reported" like every board (gdd.md:606).
- **Not built:** a comparison window (§9).

**Flags for the consolidation pass:**
1. The tree replaces flat deed groups (ui-style.md:272).
2. The summary and milestones views are new; the milestones view reuses the Path tab's component.
3. The optional 13832 / 13833 pair on a direct open.
4. keepers-path.md:299's bar-aim flag is withdrawn.
5. The Codex cover is an alternate page ground for row 23, and the two trims join the chamber trims of ui-style.md:387 (ui-style.md:165).

## 9. Anti-bloat self-check

| Test | Result |
|---|---|
| Size | 125 feats, against 59 deeds; Curator has 391 (curator-addon.md:95), Vibe 8 (competitor-addons.md:169), Forever Fishing 22 (competitor-addons.md:232). 6-20 per category |
| One number, no currency | Feat points only, never spent; no Glimmer. The water count lives in one tooltip |
| Every rung visible or usable | 18 of 18 (§4, Kind column) |
| No mobile patterns | No login, streak, timer, energy, offer or countdown feat. AZ6 counts distinct days in any order. Sunday and holiday feats follow Blizzard's own calendar, come back weekly or yearly, and sit off every power path (brief.md:109-110) |
| Nothing missable | Seasons come back yearly and the Extravaganza weekly. Feats of Strength stay earnable. The Shore's feats reach anyone (keepers-path.md:209), and Gahz'ranka is never required |
| No pop-ups | One queued toast, with bursts merged; no window opens by itself (ui-style.md:442-449) |
| No inflated numbers | The top feat is worth 50 and the total 1,670; XP is rescaled to today's (F2) |
| Power few, small, capped | Exactly K39's budget, from water points only; 48 talent points against 52 for two capstones |
| No parallel system | Tidemarks retire; one list, one ladder (§1.1) |
| No grind walls | The biggest counts (5,000 catches, 100 decor, 15 Legends) come with ordinary play. A pure angler reaches every rung: water alone gives 1,000 against a top of 900, and water plus Azeroth 1,155 |
| Fishing central | 1,260 of 1,670 points are water points, and every power point is one |
| Lean screens | No Statistics tab (the Codex keeps records), no comparison window, no new on-screen meter |
| Trial and Veteran accounts | They lose only Guild Waters' 60 cosmetic points, never power |

## 10. Forks for the owner

1. **Denominations (F1).**
   - **A. 5 / 10 / 25 / 50, Feats of Strength 0** *(recommended)*.
   - B. Keep 1-4. That is Forever's Legacy scale: fewer distinctions, and it reads like a spendable currency.
2. **Power on the ladder (F4).**
   - **A. The croaker and +2 talent points, on water points** *(recommended; K39's budget, amending K109)*.
   - B. A cosmetic-only ladder: K109's placements stand (the croaker at level 14, no extra talent points).
   - C. K39's literal rule: every non-seasonal, non-social point counts, so Cooking, standings and relics move power.
3. **The Heritage Reef.**
   - **A. On the ladder, in 6 stages** *(recommended)*.
   - B. On the ranks, as K109 has it. The ladder then needs four other rewards.
4. **Size.**
   - **A. 125 feats** *(recommended)*.
   - B. About 95: drop the 5-point stepping stones and the Depths hook.
5. **The top rung.**
   - **A. 900, within a pure angler's reach** *(recommended)*.
   - B. 1,100, which needs most of Azeroth, or some Depths, Sundays, seasons or coins.

## Sources

- Design: `docs/design/brief.md`, `owner-forks.md`, `gdd.md` (§5, §6.6-§6.10, §11), `keepers-path.md`, `ui-style.md`, and the pitches `depths/bestiary.md`, `depths/cosmetics.md`, `depths/expansions.md` and `depths/judge-fun.md` (read as pitches only).
- Research: `docs/research/wow-progression-systems.md`, `instance-signals.md`, `instances-and-bosses.md`, `boss-and-shore-assets.md`, `wow-assets.md`, `blizzlike-ui.md`, `forever-fishing.md`, `forever-api.md`, `fishing-log-addon.md`, `curator-addon.md` and `competitor-addons.md`.
