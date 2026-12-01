# Feats pitch: the Collector's Ladder

Date: 2026-12-01 · Status: pitch. Every mechanic here is **DEFAULT (unconfirmed)**, so no `Decided:` trailer may point at it (`D/README.md:8-9`), and it adds no decision anchors · Lens: reward-forward collector

## How to read

- **The ask.** The owner, verbatim: "Can we design more point milestones? You can design as many as are meaningful and if the amount of feats needs to be adjusted sticking to tehe same design tenets so be it use your best judgment to make this the most fun". He had already said "I dont want anythingto be bloated or feel mobile game-y but I want progression to feel robust and exciting" (`D/brief.md:104`).
- **Tags.**
  - [V] verified at the cited line or DB2 row.
  - [L] a lead.
  - [I] inferred. That covers every hour and every pacing figure in this file.
  - A cited research line keeps its own tag. Untagged text is this pitch's proposal.
- **Numbers** are provisional. This pitch's constants are FL1-FL9 (§8). The GDD's K-codes (`D/gdd.md:128-209`) and the Keeper's Path's K101-K115 (`KP:311-327`) keep their meaning. C is catches per fishing hour. Hours are played hours at the owner's 2 h a day (`D/owner-forks.md:132`).
- **The pacing model** is a throwaway [I], not kept.
  - **Inputs:** the "≈ h" column of §1, which gives hours at C = 40 for a player who fishes and tends the tank without chasing feats.
  - **Scaling to other C:**
    - catch-paced hours scale by 40/C;
    - level-paced hours follow the Keeper's Path table (`KP:78-89`);
    - day-paced hours (care, inns, rumours) do not scale;
    - Glimmer-paced hours follow GDD §6.4 (`D/gdd.md:334-353`).
  - **Replacement:** `tools/pacing.lua` (`D/gdd.md:362`).
- **IDs** come from cited research rows. Anything else says "ID TBD from <source>" or "needs client probe".

| Alias | Absolute path |
|---|---|
| `D/`, `R/` | `/home/corey/projects/azeroth-aquarium/docs/design/`, `/home/corey/projects/azeroth-aquarium/docs/research/` |
| `KP`, `UIS` | `/home/corey/projects/azeroth-aquarium/docs/design/keepers-path.md`, `/home/corey/projects/azeroth-aquarium/docs/design/ui-style.md` |
| `B`, `C`, `X` (pitches) | `/home/corey/projects/azeroth-aquarium/docs/design/depths/bestiary.md`, `.../depths/cosmetics.md`, `.../depths/expansions.md` |
| `JF`, `JFF` (verdicts) | `/home/corey/projects/azeroth-aquarium/docs/design/depths/judge-fun.md`, `.../depths/judge-fidelity-feasibility.md` |
| `DS` | `/home/corey/projects/azeroth-aquarium/docs/design/depths-and-shores.md` (the depths addendum, a draft for owner review that was still being edited. Its line numbers were re-read on 2026-12-01, and its sections are named where they matter) |

## Summary

- **Point milestones come back as the star.** The Feats list keeps one point total, and a 24-rung ladder reads it. Forever's own Legacy system works the same way: challenges pay points, and a reward track pays out at point thresholds (`R/wow-progression-systems.md:64,83` [V/L]). So the ladder is the Feats list's own bar, not a second track (`D/brief.md:121`).
- **Every rung changes something you can see or use, listed in advance.**
  - The Heritage Reef grows in 7 stages.
  - There are 3 titles.
  - Looks: 2 vistas, a lighting mood, an ambience, a bubble column, a waterfall, a fishing-bobber toy, a steward livery, a Codex cover, carved plaque frames, a crest emblem and the Ledger School.
  - A rare visitor for the Visitors' Log.
  - Three power rewards: the croaker and two talent points.
- **Paced for 2 h a day** [I]:
  - Rungs 1-6 arrive in the first three sessions. A fresh account reaches rung 1 in about an hour at C = 40.
  - Then a rung comes every 2-3 days until day 12, and about weekly after that.
  - Rung 24 arrives at about 150 h (day 75) for an all-round player at C = 40, about 185 h (day 93) for a pure angler, and about 80 h at C = 120.
- **The list grows** from K58's 59 deeds (109 points) to 101 feats plus 10 metas: 311 points, 293 of them certainly earnable at v1.0.
  - Every feat reads a counter or a first the tank already keeps, and tiers share one row.
  - Values stay small: 1-5 points, and 10 for a meta.
- **One number.** Seasons, Guild Waters, and Depths and Shore (folded in from DS) become zero-point chapters. Each pays its own titles and emblems, the way WoW's Feats of Strength carry 0 points (`R/wow-progression-systems.md:179`).
  - Holidays, social play and boss kills never move the ladder or its power, and a Trial account loses nothing.
  - Fishing in depth water still counts: DS's depth ★★ and ★★★ feed the Codex tiers.
- **Power stays few, small and capped.**
  - The croaker comes at rung 7, after companion slot 2 opens at every C. A veteran's retroactive credit can bring it sooner; it then waits in the roster.
  - Rungs 13 and 20 give +1 talent point each, for 48 at the cap. Two capstones need 52, so they still never fit (`KP:193`).
  - Nothing else on the ladder touches production, odds or XP.
- **Nine Feats of Strength.** They are worth zero points, hidden until earned and never time-limited.
- **The UI.**
  - The Feats tab rebuilds Forever's Legacy challenges page. Its bottom bar aims at the next rung.
  - A Milestones view lays the rungs on the Legacy reward-track art.
  - A feat that crosses a rung is still one achievement toast, with one more line. Nothing opens by itself.

## 0. What this keeps, and what moves

**Owner decisions kept.**
- **Tidemarks fold into Feats** (`D/brief.md:121`): one list, one total, and the ladder is its bar.
- **No choices on the ladder.** Choices come only at milestone levels (`D/brief.md:122-123`), so every rung is fixed and shown in advance.
- **Pity only on hover** (`D/brief.md:124-125`).
- **No mobile patterns** (`D/brief.md:109`): no daily logins, streaks, timers, pop-ups, extra currencies or inflated numbers.
- **Seasonal content returns yearly and carries no power** (`D/owner-forks.md:104-105`), so Seasons is a zero-point chapter.
- **Social from the start** (`D/owner-forks.md:41-45`). Trial and Veteran accounts cannot send (`R/forever-api.md:287` [L]), so Guild Waters is a zero-point chapter.
- **One account-wide aquarium** (`D/owner-forks.md:9-15`). No feat pays twice across characters (`R/wow-progression-systems.md:84`).
- **Fishing stays the centre** (`D/owner-forks.md:69`): 87 % of reachable points come from fishing and the tank (§7).
- **Idle time contributes, bounded** (`D/owner-forks.md:162-175`). No feat counts idle or played hours. A visitor logged while the screensaver runs counts like any other visitor, so idle time can never farm points.
- **The look falls back to Focus 3D, then icons** (`D/owner-forks.md:116-120`). Every rung keeps a visible form under it (§2).
- **Blizzlike UI** (`D/brief.md:99`; UIS).

**What moves.** Both columns are DEFAULT.

| Item | Today (GDD or Keeper's Path) | This pitch |
|---|---|---|
| K39's six point thresholds | Retired by K109 (`KP:59,321`) | Back as 24 rungs (FL3). The owner's ask reopens Keeper's Path fork 5 (`KP:371-373`) |
| The croaker | Joins at level 14 (`KP:168`) | Rung 7 (40 points). Level 14 keeps its talent point and purse |
| Heritage Reef | A stage per rank (`KP:227-231`) | 7 ladder stages. Ranks keep their title colour, pantry tier and chamber deed (`KP:166-179`) |
| K55's +2 talent points | Retired: 46 at the cap (`KP:318`) | +1 at rungs 13 and 20: 48 at the cap |
| "Aquarist" | Meta "earn 40 Feat points" (`KP:225`) | Rung 5 |
| K39's 100-Tidemark title | An owner-named meta (`KP:225`) | The grand meta, still named by the owner (§3) |
| Feat XP (K103) | 50 a point (`KP:315`) | 20 a point (FL5): about 6,200 XP for the list, against K103's 5,450 |
| K58 "5 dungeon relic sets" | Expeditions, 2 points; DS keeps it there (`DS:209`) | The Depths and Shore chapter, 0 points (§1.12): a dungeon clear never moves a power rung (`B:487`) |
| DS's Depths Feats (DS §2.6, `DS:254-276`) | 1-4 points each, 39 in all, none counting toward a power threshold (`DS:256`) | 0 ladder points; DS's titles, signals and XP split stay (§1.12; fork 2) |
| DS's crest (K87, `DS:306`) | An emblem picker for the Guild Waters card and tokens | Unchanged. Rung 11 and the metas add emblems to it |
| K58 Seasons and Guild Waters | 0 XP, but counted toward K39's cosmetic thresholds | Zero-point chapters with their own titles |
| K58 "a tournament fish" | Collections (K103) | Collections ◇, outside the reachable base: it needs the Sunday window |
| The Feats tab's summary bar | Aimed at the Reef and titles (`UIS:274`), flagged at `KP:299` | Aimed at the next rung |
| Untouched | K107 keepsakes (chamber trims, Booty Bay pieces), K106 purses, K108 deeds, K114's Keeper's Bounty | — |

## 1. The feat list

### 1.0 Shape, count and signals

- **Correction.** K58 lists 59 deeds worth 109 points (`D/gdd.md:197`). The brief's "109 deeds" is the point total.
- **This list:**
  - 101 core feats in 9 categories. The 8 marked ◇ sit outside the reachable base, and no rung ever needs them.
  - 10 meta-feats (§3).
  - 3 zero-point chapters: Seasons (11 entries), Guild Waters (6), and Depths and Shore (DS's 19 Depths Feats plus K58's relic sets; DS's Shore Feats after v1.0).
  - 9 Feats of Strength (§4).
  - Core feats and metas total 311 points; the reachable base is 293.
- **Why it grows.**
  - The ladder needs points that keep arriving from minute 20 to month 4. K58 goes quiet after the first Legend.
  - Every new feat is a tier or a first on a counter the tank already keeps (Codex, rolls, breeding, aquarium, visitors). It costs a data row, not a system.
  - 76 of the 101 sit on 25 shared tier rows.
- **Refused:**
  - catch counts above 5,000, which is the Legendary backstop (K15). Higher would be a pure grind wall;
  - "own every species", since tournament fish need a Sunday window and some rows are Classic-only;
  - playtime, logins, streaks, and Glimmer spent or earned;
  - points from social, seasonal or group content.
- **Point values.** 1 is a first-session first, 2 a notable step, 3 a major step, 4-5 a capstone, and 10 a meta. K58's deeds keep their values.
- **Names are ours.**
  - Zone, item and quest names in criteria are read at run time by ID where the client offers them (`C_Map.GetMapInfo`: `R/forever-api.md:270`; item names: `D/gdd.md:226`).
  - They are never shipped as strings, which is DS's rule (`DS:12`; `JF:153`).
  - Quests are labelled by what they ask.

| Signal key | What the addon reads |
|---|---|
| Catch | `CATCH_CONFIRMED`: `LOOT_READY` plus `IsFishingLoot()`, committed on the `CHAT_MSG_LOOT` receipt (`R/forever-api.md:7` [V code]). Not yet seen on a fishing window (P1, `D/gdd.md:218`) |
| Tank | Our own pure sim state (Codex, rolls, breeding, aquarium, visitors), driven by Catch and the 1 Hz ticker (`D/gdd.md:283`). No further client signal |
| Skill | `GetProfessions` → `GetProfessionInfo`, refreshed on `SKILL_LINES_CHANGED` (`R/forever-api.md:181,185` [V]). Retroactive: Cooking 300 reads in this client (`:189`) |
| Map | `ZONE_CHANGED_NEW_AREA`, then `C_Map.GetBestMapForUnit("player")`, re-read after a delay (`R/forever-api.md:269-270` [V]) |
| Quest | `QUEST_TURNED_IN`, plain 53 of 53 (`R/instance-signals.md:172` [V]). Retroactive through `C_QuestLog.IsQuestFlaggedCompleted` (P22) |
| Rep | `UPDATE_FACTION` → `C_Reputation.GetFactionDataByID` (`R/instance-signals.md:174,176` [V]) |
| Rest | `IsResting`, `PLAYER_UPDATE_RESTING` (`R/curator-addon.md:269`). The state at logout needs P9 |
| Cook | `LOOT_ITEM_CREATED_SELF` through `CHAT_MSG_LOOT` (`R/curator-addon.md:267`). Forever's wording needs P10 |
| Cal | `C_Calendar.OpenCalendar` → holiday events (`R/forever-api.md:268`). Dates need P12 |
| Wire | Our own HELLO, VISIT, GIFT and DERBY messages (`D/gdd.md:585-592`). Needs P8 and P20 |
| Enc | `ENCOUNTER_END` with `success == 1` behind `issecretvalue` (`R/instance-signals.md:9,108` [V], party instances only). Raids are unprobed (`:147`) |
| Loot | `CHAT_MSG_LOOT` itemID, plain 2,746 of 2,746 (`R/instance-signals.md:79` [V]) |
| Title | `IsTitleKnown(mask)` (`R/boss-and-shore-assets.md:351` [V]) |

### 1.1 Angler: 8 feats, 19 points

| Feat | Points | Criteria | Signal | ≈ h (C = 40) |
|---|---|---|---|---|
| Fishing 75 / 150 / 225 / 300 | 1 / 2 / 3 / 4 | The account's best Fishing skill on any character (K58) | Skill; retroactive | 2 / 6 / 15 / 40. Skill-ups per catch are unmeasured (`D/gdd.md:627`) |
| Catches 100 / 1,000 / 5,000 | 1 / 2 / 3 | Confirmed catches on every character; unconfirmed ones never count (`D/gdd.md:219`). 5,000 is K15's backstop, and there is no higher tier | Catch | 2.5 / 25 / 125 |
| Every Band | 3 | A catch on a page in each of the five skill bands, 1/25 to 330/425 (`R/forever-fishing.md:156-165` [L]) | Catch + Map | 55 |

### 1.2 Codex: 17 feats, 51 points

| Feat | Points | Criteria | Signal | ≈ h |
|---|---|---|---|---|
| Species 5 / 10 / 20 / 30 | 1 / 2 / 3 / 4 | Distinct non-seasonal species (K58) | Tank | 3 / 10 / 35 / 100 |
| Pages ★ 3 / 10 / 25 / every page | 2 / 3 / 4 / 5 | Pages at ★ Charted. "Every page" counts self-healed rows as optional (K61), so no page dead-ends on LEAD data. The 10-page tier also brings the ray seer (K59) | Tank + Map | 2.5 / 15 / 80 / 260 |
| Pages ★★ 3 / 10 / 25 | 2 / 3 / 4 | Pages at ★★ Surveyed (K58 had the 3 and 10 tiers). A Depths page's ★★ counts here, since it is fishing (`DS:189`); its ★ never counts toward a "pages ★" tier (`DS:186`) | Tank | 3 / 25 / 140 |
| Legends 1 / 5 / 15 / 25 | 3 / 4 / 4 / 5 | Legends caught (K40), Depth Legends included (`DS:189`). The trail's sign is a rumour, or a Lunker if P11 fails (`D/gdd.md:470`) | Tank | 13.5 / 50 / 160 / 230 |
| Discovered Here | 1 | A species caught on a page that does not list it (graft 8: `D/gdd.md:466`) | Tank + Map | 20 |
| ◇ Rumour Run | 1 | A rumoured species caught within its 3 days (K64). Hidden if P11 fails | Tank; P11 | 6 |

### 1.3 Rarity: 12 feats, 25 points

| Feat | Points | Criteria | Signal | ≈ h |
|---|---|---|---|---|
| First Uncommon / Rare / Epic / Legendary | 1 / 1 / 2 / 3 | Quality tier (K14; K58) | Tank | 0.1 / 0.9 / 3.7 / 13.5 |
| First Sheen · Three Sheens | 1 · 2 | A sheen (K58); then one each of Opaline, Gleam and Ghost (K49) | Tank | 0.3 · 6 |
| Colossal | 1 | A Colossal-grade catch (K13) | Tank | 1.3 |
| First Lunker · Lunkers 10 / 25 | 2 · 2 / 3 | Wild Lunkers (K41; K58 had the first) | Tank | 5 · 50 / 150 |
| Showcase | 3 | A full display chamber in which every resident is Rare or better | Tank | 60 |
| ◇ Five Crowns | 4 | A Legendary resident on display in each of the five chambers. It is ◇ because habitat rules may keep a Legendary out of the Wildwater Basin or the Tidal Court (`D/gdd.md:496-497,501-503`) | Tank | 180 |

### 1.4 Husbandry: 11 feats, 26 points

| Feat | Points | Criteria | Signal | ≈ h |
|---|---|---|---|---|
| First Hatch · First Fry Grown | 2 · 1 | K58's first hatch; then a fry reaches adulthood (K19) | Tank | 3 · 8 |
| Fry Raised 10 / 50 | 1 / 3 | Fry grown to adulthood | Tank | 15 / 80 |
| Bred Sheen | 2 | K58 | Tank | 15 |
| Fully Read | 1 | Every hidden trait of one fish revealed, by study, the ray seer or breeding evidence (`D/gdd.md:383`) | Tank | 15 |
| Fresh Blood | 1 | A wild outcross clears Frail (K20) | Tank | 20 |
| Lines of 3 / 5 Generations | 3 / 4 | K58 had the 3-generation line | Tank | 25 / 50 |
| Bred Legendary | 4 | A bred matched mythic pair at quality 13 or more (K14) | Tank | 40 |
| ◇ Paragon | 4 | K58. R8 content, which joins the base when R8 ships | Tank | R8 |

### 1.5 Aquarium: 20 feats, 36 points

| Feat | Points | Criteria | Signal | ≈ h |
|---|---|---|---|---|
| Banded Cask / Glass Tank / Reef Tank / Grand Basin | 1 / 1 / 2 / 3 | Brookwater frames (K26; K58) | Tank | 0.3 / 1.2 / 5 / 14 |
| Saltreach / Twilight Grotto / Wildwater Basin / Tidal Court | 1 each | The chamber opens (K108's deed; K58) | Tank | 3.2 / 21 / 40 / 60 |
| Full House | 5 | All five chambers at full capacity: 48 on display (K26) | Tank | 115 |
| First Companion · Four Slots · The Whole Crew | 1 · 2 · 3 | A companion; all four slots filled (K25); all seven companions owned (K59) | Tank | 0.85 · 110 · 118 |
| First Visitor | 1 | K30 | Tank | 1.8 |
| First Set · Sets 4 · Comfort Everywhere | 1 · 3 · 2 | A complete set placed (K36). Four sets: the GDD names four that need no dungeon, Sunday window or standing, namely Westfall wreck, Booty Bay docks (through orders), Azshara reef and Darkshore (`D/gdd.md:521-524`). Comfort at 80 % or more in every open chamber | Tank | 25 · 90 · 60 |
| Decor 25 / 50 / 75 | 1 / 2 / 3 | Unique decor pieces owned, counted the way WoW housing counts them (`R/wow-progression-systems.md:340` [L]). Also a sink for Glimmer after the finish line (`D/gdd.md:360`) | Tank | 40 / 130 / 200 |
| ◇ Lurker Warden | 1 | Drive off the opt-in Lurker (K63) | Tank | 10 |

### 1.6 Collections: 12 feats, 22 points

| Feat | Points | Criteria | Signal | ≈ h |
|---|---|---|---|---|
| Coins 10 / 20 / ◇30 | 1 / 2 / 3 | Hero coins in the Coin Hoard (286263-286328: `R/forever-fishing.md:12,112`); the Hoard's gold piles stay its own display (K61). The 30 tier is ◇, because only 30 coins have fishing evidence (`D/gdd.md:478`) | Catch | 15 / 50 / 150. Coin drop rates are unmeasured |
| Finds 5 / 15 | 1 / 2 | K58 | Catch | 4 / 40 |
| Trophies 5 / 15 | 1 / 2 | Real "N Pound" trophies (`R/forever-fishing.md:264-278`; K58) | Catch | 15 / 70 |
| A Full Wall | 2 | Ten mounted plaques: the Trophy Wall's +10 % cap (K61) | Tank | 40 |
| Visitors' Log 5 / 10 / all available | 1 / 2 / 3 | Visitors logged. "All available" means every visitor the account can call without a relic or a holiday, so the top tier always fits the pool. K61's set decor at 5 / 10 / all stays the Log's own | Tank | 10 / 30 / 150 |
| ◇ Tournament Fish | 2 | Any of 19803, 19805, 19806 or 19808 (`R/forever-fishing.md:101-105`), moved here by K103 | Catch | The Sunday window |

### 1.7 Kitchen and Inns: 8 feats, 10 points

| Feat | Points | Criteria | Signal | ≈ h |
|---|---|---|---|---|
| Cooking 75 / 150 / 225 / 300 | 1 each | K58 | Skill; retroactive | At install for the owner |
| Ten Nights at the Inn | 2 | 10 logouts while resting (K58) | Rest; P9 | 20 |
| Ten Fish Dishes | 1 | 10 fish dishes cooked, observed and never consumed | Cook; P10 | 10 |
| Picky Eater | 1 | A picky eater served its favourite premium food (K52) | Tank | 40 |
| Full Pantry | 2 | Every food tier open: Cooking 300 and Master Keeper (K53) | Skill + Tank | 149 |

### 1.8 Explorer: 7 feats, 12 points

| Feat | Points | Criteria | Signal | ≈ h |
|---|---|---|---|---|
| Fish in 10 / 20 / 30 Zones | 1 / 1 / 2 | K58 | Catch + Map | 8 / 30 / 80 |
| Postcards 5 / 15 | 2 / 2 | Zone themes earned (K58 had the 5 tier) | Map | 5 / 25 |
| New Shores | 3 | A catch in each of Forever's own zones: Mount Hyjal 2482, Zephras Isle 2521 or 2665, Darkspear Islands 2524, Riverglades 2548 and Shen'dralas 2652 (`R/fishing-log-addon.md:376` [V]) | Catch + Map | 60 |
| ◇ The Tram's Aquarium | 1 | Visit the Deeprun Tram, map 369 (`R/wow-assets.md:354`). Its own reward is the tram's loading screen as a vista (131834) and its underwater ambience, kit 6755 (`R/wow-assets.md:418`). It is ◇ until the probe passes | `GetInstanceInfo()` 8th return (`R/instance-signals.md:7` [V]). Whether it reads 369 on the tram needs a client probe | 3 |

### 1.9 Expeditions (quests and standing): 6 feats, 10 points

| Feat | Points | Criteria | Signal | ≈ h |
|---|---|---|---|---|
| Starter's Luck | 1 | Quest 99143, Forever's Elwynn starter that pays a lucky coin (`R/forever-fishing.md:12`) | Quest; P22 | 6 |
| The Old Angler's Test | 2 | Quest 6607, the Artisan Fishing quest (K58; `R/forever-fishing.md:59`) | Quest; P22 | 20 |
| Honored at Home · Three Standings · Exalted | 1 · 2 · 2 | Honored with a home city; three reputation themes (K58); Exalted with any faction. K65's decor set and trim stay the reputations' own rewards | Rep | 12 · 45 · 90 |
| ◇ Fair Trade | 2 | Quests 97065, 97066 and 97067, which trade each rare Extravaganza fish (`R/forever-fishing.md:104` [L]) | Quest | Needs tournament fish |

### 1.10 Seasons: a zero-point chapter (11 entries)

These feats return every year and count toward no rung and no power (`D/owner-forks.md:104-105`). Dates wait on P12. Each holiday's own decor, visitors and light preset stay where GDD §6.9 puts them (`D/gdd.md:557`).

| Entry | Criteria | Signal |
|---|---|---|
| A Holiday Catch × 8 | A confirmed catch during each of Lunar Festival, Love is in the Air, Noblegarden, Children's Week, Midsummer Fire Festival, Hallow's End, Harvest Festival and Feast of Winter Veil (`R/wow-progression-systems.md:68` [V names]). Replaces K58's "one holiday per season" | Cal + Catch |
| Winter Squid · Summer Bass | 13755 and 13756, each in its half of the year (`R/forever-fishing.md:361-362` [L]) | Catch |
| A Year at the Water (chapter meta) | All ten above. Title "%s of the Turning Year" | — |

### 1.11 Guild Waters: a zero-point chapter (6 entries)

Social play (`D/owner-forks.md:41-45`). If P8 or P20 fails, these rows wait, labelled (`D/owner-forks.md:125-127`).

| Entry | Criteria | Signal |
|---|---|---|
| Visit 5 Tanks | K58 | Wire: VISIT (P20) |
| Host a Derby · Finish a Derby | K58's host; then a derby run to its end | Wire: DERBY OPEN, END (P8) |
| Send a Gene Gift | K58 | Wire: GIFT (P20) |
| Open House | Guildmates open your showcase 5 times | Wire: VISIT requests received (P20) |
| Good Neighbour (chapter meta) | All five above. Title "%s the Neighbourly"; crest emblem `INV_Misc_Makrura` 2743564 (`R/boss-and-shore-assets.md:332`) | — |

### 1.12 Depths and Shore: a zero-point chapter, folded in from DS

DS landed while this pitch was being written. Its Depths category (DS §2.6, `DS:254-276`) and its Shore Feats (DS §3.9, `DS:446-449`) join the one list as written, with one change: they carry **no ladder points**.
- **Why zero.** DS already rules that no Depths Feat counts toward any power threshold (`DS:256`). This ladder carries power, and zero points keeps a single total (fork 2).
- **Fishing still climbs the ladder.** A Depths page's ★★ and ★★★ count wherever zone stars count (DS K77, `DS:189`), so they feed §1.2's Pages ★★ and Legends tiers.
- **What stays DS's:** titles, signals, and the XP split (paid at once for fishing and breeding, banked for kills and sightings: K85, `DS:256`). XP is FL5's 20 for each point DS assigns.
- **The relic sets move here.** K58's "5 dungeon relic sets" joins this chapter. DS keeps it in Expeditions (`DS:209`), but a dungeon clear should not move a power rung (`B:487`).
- **Gahz'ranka.** His Feat appears only on the day Zul'Gurub opens (`DS:276`).
- **Feats of Strength.** DS's two zero-point Feats (a fishing blueprint, Lord Angler's pole) are listed once, in §4.

| Entry | Criteria | Title (DS's) | Signal |
|---|---|---|---|
| First Sighting · The Sea's Named I · II | Sight a page boss; sight 5 · 10 aquatic rares | — | Enc; open-world sightings (DS P28) |
| Sounded I · II · III | 1 · 5 · 10 Depths pages at ★ | "Sounder of the Deep" (III) | Enc |
| Fished the Depths I · II | 3 · 8 Depths pages at ★★ (home page or depth water) | — | Catch + Map |
| The Water Remembers · Deep Legend | Wake a likeness with a catch; catch any Depth Legend (it ships only with depth water: DS fork 2 A, P26) | — | Catch |
| Gold Wall | 10 Gold plaques | "of the Golden Wall" | Catch |
| Reliquarian I · II · Five Relic Sets | Complete 1 · 5 Reliquaries; K58's five relic sets | "Reliquarian" (II) | Enc |
| Fathomsworn · Drowned No More · Hydra-bane | Every Blackfathom page boss; all six Drowned City bosses, encounters 3474-3476, 3478, 3479 and 3511 (`R/instances-and-bosses.md:101-106` [V]); Aku'mai and Gahz'rilla | "Fathomsworn", "Hydra-bane" | Enc |
| A Line of Masters | Hatch a matched pair of any boss mark | "Keeper of Lines" | Tank |
| The Tank's Angler · Conqueror | Gill joins the tank; a raid's first final-boss kill. Raids are unprobed (DS P30; `R/instance-signals.md:147`) | — | Loot; Enc |
| Shore, after v1.0 (`DS:449`) | The first "Lungs" fish, the first king tide, each village stage, every settler pattern, a matched Seafoam pair | Ours, per DS | The Shore's signals (DS §3) |

- **When the Shore ships,** its catch-driven Feats (Lungs, the king tide, Seafoam) may join the core and add rungs above 220. No v1.0 rung moves.

## 2. The point milestone ladder

**Rules.**
- **One total.** Every rung reads the account's Feat points (FL1). Chapters and Feats of Strength carry no points, so no rung ever needs seasonal, social, group or ◇ content.
- **Fixed and shown in advance.** Every rung's reward is on its card from day one. Nothing is drawn, rolled or offered as a choice (`D/brief.md:122-123`).
- **Granted at once,** with nothing to claim. A new reward wears `collections-newglow` (UIS row 10) in its drawer until you view it.
- **Power rungs placed by the hour** [I], with their thresholds read off the model:
  - The croaker lands after companion slot 2 (Keeper 12) at every C.
  - A veteran's retroactive credit can bring the croaker at about 3.5 h, before the slot opens. It then waits in the roster, and the player can swap it into slot 1.
  - The talent points land near Keepers 25 and 35.
- **Reachable.** 220 is 75 % of the 293 reachable points, and 90 % of a pure angler's 245 (no Kitchen or Expeditions).
- **Why 24 rungs.** The catalogue holds 26 distinct rewards with sourced IDs, each with one home. More rungs would need filler: purses and recolours.
- **The Legacy echo.** Forever's Legacy track pays a toy, a companion, a tabard and a mount at 15 / 25 / 40 / 55 points (`R/wow-progression-systems.md:83` [L]). The ladder mixes its own toy (rung 2), companion (rung 7) and crest emblem (rung 11) among the looks.
- **The Heritage Reef** is one centrepiece.
  - It costs a flat 8 Comfort, K36's centrepiece cost.
  - It never draws more than four actors (K34). A stage that would add a fifth sends its smallest piece to the Arrange drawer, where it stays as decor.
  - It first appears in Brookwater, and Arrange can move it.

| Rung | Points | Reward: what you see or use | Kind | ≈ h at C = 40, all-round (day) · pure angler · C = 120 |
|---|---|---|---|---|
| 1 | 5 | **Heritage Reef I:** coral 201354 and rising bubbles 165411 (`R/wow-assets.md:303,382`), K39's first stage | cosmetic | 0.1 (day 1; a fresh account about 1 h) · 0.9 · minutes |
| 2 | 10 | **The Great Bobber**, a toy: fishing bobber 201000 rides the surface (`R/wow-assets.md:318`). A click dips it with a splash: model 469402 and sound kit 8437 (`:392,411`). It makes no motes and no Glimmer | cosmetic | 1.2 (day 1) · 2.2 · 0.5 |
| 3 | 15 | **Lighting mood "Moonlit Shallows":** a scene light and fog preset for any chamber (`D/gdd.md:514`; P3) | cosmetic | 2.3 (day 2) · 2.8 · 1.1 |
| 4 | 20 | **Heritage Reef II:** underwater plant 200822 and seaweed 200840 (`R/wow-assets.md:299,301`) | cosmetic | 2.9 (day 2) · 3.7 · 1.6 |
| 5 | 25 | **Title "Aquarist %s"** (K39's title; the Keeper's Path made it a 40-point meta) | title | 4.0 (day 2) · 4.7 · 1.9 |
| 6 | 30 | **Bubble column:** bubble emitter 199932 (`R/wow-assets.md:383`), placeable in any chamber | cosmetic | 4.8 (day 3) · 5.8 · 2.4 |
| 7 | 40 | **The croaker** (frog 6296; K59): every 5 min, each Content non-seasonal fish sheds one extra mote | power-capped | 9 (day 5) · 12 · 4.8 |
| 8 | 50 | **Heritage Reef III:** coral tree 201355 (`R/wow-assets.md:302`), K39's third stage | cosmetic | 14 (day 7) · 14 · 6.5 |
| 9 | 60 | **Steward livery "Grey Shell":** sea turtle 7836 (`R/wow-assets.md:111`), chosen on the steward's card. Its job is unchanged | cosmetic | 15 (day 8) · 21 · 9 |
| 10 | 70 | **Vista "Angler's Rest":** Blizzard's fishing profession art 4723316 as a backdrop (`R/wow-assets.md:367`; Listed; P7) | cosmetic | 20 (day 10) · 25 · 13 |
| 11 | 80 | **A crest emblem, "the Journeyman's Hook":** `Achievement_Profession_Fishing_JourneymanFisher` 236573 (`UIS:187`) for DS's crest (K87, `DS:306`). It heads your Guild Waters card and brag tokens, so a pure angler can wear a crest before any dungeon. This pitch also proposes showing the crest as the Keeper's Path portrait. Metas and chapters add more emblems | cosmetic | 24 (day 13) · 36 · 15 |
| 12 | 90 | **Heritage Reef IV:** lagoon coral 1103146 (`R/wow-assets.md:308`) | cosmetic | 36 (day 18) · 40 · 19 |
| 13 | 100 | **+1 talent point** | power-capped | 39 (day 20; about Keeper 25) · 48 · 21 |
| 14 | 110 | **Codex cover "Pearl":** the journal's portrait becomes `INV_Misc_Gem_Pearl_01` 134120 (`R/wow-assets.md:341`). Its world page wears the renown art `Dragonflight-MajorFactions-Tuskarr-Background`, 820×578, listed only (`:253`; needs client probe) | cosmetic | 47 (day 24) · 57 · 25 |
| 15 | 120 | **The Ledger School:** the fish your Keep rule restocked (K43; the restock ledger, K44) swim past behind the glass as a fishing-pool school, model 219404 (`R/wow-assets.md:323`; P6). They are never residents and never produce | cosmetic | 55 (day 28) · 71 · 40 |
| 16 | 130 | **Heritage Reef V:** branching and fan corals 2168176 and 2205578 (`R/wow-assets.md:399`; DB2 rows, names L). Also **title "%s the Reefwright"** | cosmetic + title | 65 (day 33) · 75 · 41 |
| 17 | 140 | **Ambience "Bubbling Glass":** kit 133299, opt-in, played through `PlaySound` (`R/wow-assets.md:413`; P21) | cosmetic | 73 (day 37) · 78 · 45 |
| 18 | 150 | **Carved plaque frames:** each mounted plaque on the Trophy Wall sits in `UI-Tuskarr-RewardFrame`, 128×128, listed only (`R/wow-assets.md:254`; needs client probe). The quality word and colour stay | cosmetic | 77 (day 39) · 93 · 50 |
| 19 | 165 | **A rare visitor, the violet hammerhead:** display 12198 (`R/wow-assets.md:112`; P4) joins the visitor pool at the rare weight (K30) and gets a Visitors' Log entry | collection | 83 (day 42) · 119 · 57 |
| 20 | 180 | **+1 talent point** | power-capped | 105 (day 53; about Keeper 35) · 135 · 70 |
| 21 | 190 | **Heritage Reef VI:** Abyssal Maw coral chunks, displays 129919 and 129920 (`R/wow-assets.md:329`) | cosmetic | 119 (day 60) · 143 · 72 |
| 22 | 200 | **Vista "The Coral Throne":** loading screen 397151 (`R/wow-assets.md:357`; Listed; P7) | cosmetic | 124 (day 62) · 147 · 75 |
| 23 | 210 | **Waterfall:** 200202 or 200203 pours into any chamber (`R/wow-assets.md:333`; P6). The shelved Wellspring pitch also names them (`X:277`; `JF:203`) | cosmetic | 142 (day 71) · 155 · 78 |
| 24 | 220 | **Heritage Reef VII, finished:** the Great Pearl 112666 crowns it (`R/wow-assets.md:330`). Also **title "Tide-Crowned %s"** | cosmetic + title | 149 (day 75) · 185 (day 93) · 79 |

**When each reward shows, and its fallback.**
- **Ship rung.** The Feats list, its points and this ladder ship together in GDD R2, the rung that brings the deeds and the Heritage Reef (`D/gdd.md:890`). All 24 rungs are listed from day one.
  - Some rewards need a surface that ships later: 3D decor, chamber looks, backdrops, visitors and companion slots 2-4 come in R6 (`D/gdd.md:918`; P3, P6, P7, P21).
  - Such a reward is granted when earned. Its card reads "arrives with the Ecosystem update" until then, and nothing is lost. In v1.0 (R1-R7) every surface exists.
- **Under Focus 3D or the icon tank** (`D/owner-forks.md:116-120`):
  - The Reef, the bobber, the bubble column, the waterfall and the Altar draw as decor icons (`D/gdd.md:517`).
  - The Ledger School becomes faint icons of the restocked species in the backdrop.
  - The visitor becomes an icon sprite.
  - A livery shows on the companion card's portrait (`SetPortraitTextureFromCreatureDisplayID`: `R/boss-and-shore-assets.md:202`).
  - A lighting mood becomes a water-tint preset, the one layer we may draw ourselves (`UIS:91-95`).
  - Vistas, frames, covers, emblems, titles, ambience and power do not change.
- **Actor budget** (K34). The Reef (at most 4 actors), the bobber, the bubble column, the Ledger School, the waterfall and the Altar each count, and Arrange shows the cost before you place one.
- **If listed-only art fails P7:**
  - The vistas "Angler's Rest", "The Coral Throne" and "The Deep Kingdom" become light-and-tint moods of the same names.
  - The Pearl cover keeps its portrait and takes `UI-Frame-Neutral-CardParchmentWider` (`R/blizzlike-ui.md:209`).
  - The carved plaque frames fall back to `AutoQuest-badgeborder` (`R/blizzlike-ui.md:200`).
  - The Chart cover takes `QuestLog-main-background` (`R/blizzlike-ui.md:209`).
  - No rung is ever left empty.

**Pacing notes** [I].
- **First sessions.** Rungs 1-6 land within 5 h at C = 40, in sessions 1-3. The owner's 4 Cooking points bank at install. That is under rung 1, so no rung lands at minute 0.
- **Gaps.**
  - To day 12: 1-5 h.
  - Day 12 onward: 3-22 h. Keeper levels 40-50, about 14 h each (`KP:94`), land in between.
  - Rungs 21-24 land at 119-149 h for the all-round player. The model is coarse, and it stacks several capstones at the same hour. `tools/pacing.lua` must check the real spacing.
- **Without skill-ups.** Skill-ups per catch are unmeasured. With no Fishing-skill points, rungs 1-6 move by minutes, rungs 7-24 land 5-50 % later, and the all-round player reaches rung 24 at about 179 h.
- **Higher C.** At C = 80 the top lands at about 95 h. At C = 120 it lands at about 79 h, before every one-time sink (92 h: `D/gdd.md:350`). The ladder's tail shortens as the economy's does.
- **Retroactive credit** banks at first login: Fishing and Cooking skills, quests through P22, and standings.
  - A veteran with Fishing 300 on an alt banks about 14-22 points, which crosses rungs 1-4.
  - Those rungs unlock silently, and the login ledger names them in one line (FL6).
- **A pure angler who never breeds** tops out near 213 points, at rung 23. Husbandry is worth 32 points. An all-round player who never breeds still reaches the top (261 points).

## 3. Meta-feats and category completion

- **What a meta needs:** every non-◇ feat in its category, as WoW's metas require their listed achievements (`R/wow-progression-systems.md:178,180`).
- **What it pays:** 10 points, a title, an emblem for your crest (DS K87) and one keepsake. Each of those rewards lives only here.
- **Metas count on the ladder:** 100 of the 293 reachable points.
- **Emblem icons** are listed at `R/wow-assets.md:337-345` unless a row cites another source.
- **Titles** are our own strings. None matches a row of Forever's CharTitles table (`R/boss-and-shore-assets.md:351`), one of The Fishing Log's 20 ranks (`R/fishing-log-addon.md:156-160`) or a Curator title (`R/curator-addon.md:96`). You wear one title at a time, chosen in the Keeper's Path header.

| Meta | Needs | ≈ h | Title | Crest emblem | Keepsake: what you see or use |
|---|---|---|---|---|---|
| The Long Line | Angler | 125 | "%s of the Long Line" | `INV_Fishingpole_01` 132931 | Dwarven fishing sign 197506 (`R/wow-assets.md:333`) |
| Chartwright | Codex | 260 | "Chartwright %s" | `INV_Misc_Map03` 237382 | Codex cover "Chart": portrait 237382 over `delve-entrance-background-the-waterworks`, 584×384, listed only (`R/wow-assets.md:256`; needs client probe) |
| The Lunker-Wise | Rarity | 150 | "%s the Lunker-Wise" | `INV_Misc_Gem_Pearl_03` 134122 | Lighting mood "Sunken Gold" (P3) |
| Bloodline Sage | Husbandry | 80 | "Bloodline Sage %s" | `INV_Misc_Shell_01` 134431 | A Nursery lantern, 198327 (`R/wow-assets.md:316`) |
| Of the Glass | Aquarium | 200 | "%s of the Glass" | `Trade_Fishing` 136245 (`UIS:184`) | Bubble column "Vortex", 2398189 (`R/wow-assets.md:395`) |
| Hoardwarden | Collections | 150 | "Hoardwarden %s" | `INV_Misc_Coin_01` 133784 | The Titan chest, 199748 (`R/wow-assets.md:333`) |
| Of the Hearth | Kitchen and Inns | 149 | "%s of the Hearth" | `INV_Misc_Lantern_01` 134249 | The day's catch on a string, 189085 (`R/wow-assets.md:333`) |
| Of Many Waters | Explorer | 80 | "%s of Many Waters" | `INV_Misc_Shell_03` 134433 | Vista "The Deep Kingdom": loading screen 3008537 (`R/wow-assets.md:358`; Listed; P7) |
| The Well-Met | Expeditions | 90 | "%s the Well-Met" | `INV_Misc_Anchor` 1686581 (Listed) | A Darkshore anchor, 201490 (`R/wow-assets.md:333`) |
| **Grand meta** | All nine | 260 | The owner names it: this is K39's 100-Tidemark title (`KP:225`). Proposal: "Grand Aquarist %s" | `INV_Misc_SeaGiant` 2743565 (`R/boss-and-shore-assets.md:332`) | **The Angler's Altar:** kit 247439, model `7AF_ArtifactHub_AltarFishing` 1450066, on the invisible carrier 11686 (`R/boss-and-shore-assets.md:360,374`; P5) |

**Chapter completion.**
- Seasons: the title "of the Turning Year" (§1.10).
- Guild Waters: a title and the makrura emblem (§1.11).
- Depths: DS's titles (§1.12), and its crest emblems from complete Reliquaries and raid crowns (`DS:306`).

Each category row also shows "12 / 17" and a bar in the Feats tab's summary.

## 4. Feats of Strength

- They are worth zero points and stay hidden until earned (`R/wow-progression-systems.md:179` [L]).
- They are never missable: no dates, no "first N catches", no launch window. Each can be earned whenever its content is live.
- Each pays only its card and its date.
- Real drops with no floor live here, so they gate nothing (`JF:84`).

| Feat of Strength | Earned by | Signal |
|---|---|---|
| Out of the Forge | Fishing The 1 Ring, 8350, out of Ironforge's lava (`R/forever-fishing.md:289` [L]) | Catch |
| Sunday's Best | Turning in the Extravaganza's quest 8193 (`R/forever-fishing.md:92`), or any character knowing "Master Angler %s" (CharTitles 1313, mask 37: `R/boss-and-shore-assets.md:351` [V]). The race is weekly, so it is never missable. DS's Master Angler regalia stay that title's reward (`DS:250`) | Quest; Title |
| Starlit Twins | A wild catch that rolls a matched mythic pair: 0.0036 % (K49) | Tank |
| Ghost of the Deep | A sheened Lunker or a Colossal Ghost (`D/gdd.md:267`) | Tank |
| Stubborn as the Tide | The 5,000-catch Legendary backstop pays out (K15): a consolation for the unluckiest anglers | Tank |
| Two on One Line | Two or more fish in one loot slot (`R/fishing-log-addon.md:381`; P1) | Catch |
| Blueprint Bearer | Looting Blueprint: Fishing Rack 273141 or Blueprint: Fishing Hut 273119 (`R/forever-fishing.md:78-79`; drop sources L). This is DS's zero-point blueprint Feat (`DS:248`); its camp decor keeps DS's 10-kill floor | Loot |
| The Lord's Pole | Looting the Ravaged Fishing Pole 285094 from Lord Angler (`R/instances-and-bosses.md:211` [L]). This is DS's zero-point Feat (`DS:249`) | Loot |
| Uncharted | A fish the catalogue does not know, caught by the unknown-ID logger (`D/gdd.md:243`) | Catch |

## 5. Reward catalogue totals

| Source | Cosmetic | Collection | Title | Power-capped |
|---|---|---|---|---|
| Ladder (24 rungs) | 19: Reef × 7, 2 vistas, a lighting mood, an ambience, a bubble column, a waterfall, the toy, a livery, a Codex cover, plaque frames, a crest emblem and the Ledger School | 1: the violet hammerhead | 3 | 3: the croaker and +2 talent points |
| Metas (10) | 10 keepsakes (5 decor, a Codex cover, a lighting mood, a bubble column, a vista, the Altar) and 10 crest emblems | — | 10 | — |
| Single feats | The Tram's vista and ambience | — | — | The ray seer on Codex 10 pages ★ (K59, unchanged) |
| Chapters | The Guild Waters crest emblem; DS's Reliquary and raid emblems (`DS:306`) | — | Seasons 1, Guild Waters 1, Depths 6 (DS's) | None |
| Feats of Strength | — | — | — | None |

**Power, and where it is capped.**

| Reward | How much | Capped by |
|---|---|---|
| The croaker (rung 7) | One extra mote per Content non-seasonal fish every 5 min. That is at most 48 × 12 = 576 motes an hour at 1-5 Glimmer each (K51), outside the ×4 cap (K42). K59 is unchanged | It fills one of 4 companion slots (K25), against six other companions |
| +2 talent points (rungs 13 and 20) | 48 at the cap instead of 46 (K106) | A capstone costs 26 points (`KP:193`). 48 buys one capstone and 22 more; two need 52, so they never fit |
| The ray seer (a Codex feat) | Reveals one hidden trait a day (K59) | Unchanged; it takes a slot like any companion |
| Everything else | No production, odds, pity, XP or Glimmer | — |

- **Power arrives at ordinary hours:** about 9, 39 and 105 h at C = 40. That is where any player arrives anyway, so nobody has to chase feats for power.
- **Chapters cannot reach power.** Seasonal, social and group content add zero points.
- **Feat XP** (FL5) pays 20 a point.
  - The whole list pays about 6,200 XP (5,860 reachable), against K103's 5,450 (109 × 50). The difference is about 0.7 % of the 105,877 XP to the cap (K101).
  - The owner's install credit falls from 200 to 80 XP.
  - `tools/pacing.lua` re-checks K113's first two targets (`KP:330-331`).

## 6. The UI: panel and toast

**The Feats tab** (Keeper's Path window, tab 3: `UIS:186,272-276`).
- **Page:** Forever's Legacy challenges page, rebuilt.
  - `Legacy-Challenge-BG` (813×510).
  - Cards `Legacy-Challenge-Cards` (484×120) under the ribbon `Legacy-Challenge-Cards-Ribbon-Brown` (479×46) (`R/blizzlike-ui.md:199` [V]).
- **Left list:** ScrollBox rows (UIS row 9), each showing "12 / 17".
  - Summary.
  - Angler · Codex · Rarity · Husbandry · Aquarium · Collections · Kitchen and Inns · Explorer · Expeditions.
  - A `common-framedivider`, then the chapters: Seasons · Guild Waters · Depths and Shore · Feats of Strength.
- **Card:**
  - The feat's icon.
  - The name on the ribbon in `GameFontHighlightLarge`; the criteria in `SystemFont_Shadow_Med1`.
  - The points on `UI-Achievement-Shield-1` (63×56: `UIS:273`).
  - Tiered rows add a Green `ColoredProgressBarTemplate` reading "Lunkers 7 / 10" (UIS row 16).
  - Earned: the full card, `worldquest-tracker-checkmark` and the date. Unearned: `GameFontDisable` and a desaturated icon (`UIS:275`).
  - Chapter cards show the chapter emblem where the shield would be. Feat of Strength cards read "Feat of Strength".
- **Summary view:** the five newest feats, a bar per category and the next rung's card, laid out like WoW's achievement summary.
- **Bottom bar:** this is the ladder's home, and it closes the Keeper's Path flag (`KP:299`).
  - The Legacy point summary (520×36, as `UIS:274` cites it) with the row 15 bar: `Legacy-Progressbar-BG` and `-Fill` (117×12), `-Frame` (131×26), `NumberFontNormal`.
  - It reads "Feat points 87 · next: 90, Heritage Reef IV".
- **Milestones view:** a `TabSystemTemplate` pair at the top of the tab, Feats | Milestones (UIS row 7).
  - Milestones lays the 24 rungs on the Legacy reward-track art that the Path tab uses (`UIS:251-261`): `Legacy-Rewards-Tracker-background` (813×510); 216×241 cards on `-Cards`, `-Cards-Green` for the last earned and `-Cards-Disable` for the future; `-Icons-Frame`.
  - A rung's points sit on `UI-Achievement-Shield-1` where the Path tab draws its level diamond, so points never read as levels.
  - Hover names the reward and where it shows, for example "Brookwater · Arrange drawer". Power rungs say "power" in words.
- **Sounds:** window open and close 839 / 840, tabs 841 (UIS rows 1 and 5). Nothing ever needs claiming.

**The toast** (UIS row 19; `R/blizzlike-ui.md:198` [V]).
- **Art:** a rebuild of the achievement alert, 300×101.
  - `UI-Achievement-Alert-Background` (310×101).
  - `UI-Achievement-IconFrame` (74×74).
  - `UI-Achievement-Shield-1` with the points.
  - `UI-Achievement-Alert-Glow-glow` and `-shine`.
  - The "unlocked" line in `GameFontBlackTiny`.
- **Sound:** 878 `IG_QUEST_LIST_COMPLETE`. Kit 12891 does not exist in Forever (`R/blizzlike-ui.md:241`).
- **Timing:** fade in 0.2 s, hold 4.05 s, fade out 1.5 s, and mouse-over pauses it (`UIS:409-410`).
- **Etiquette:** one toast on screen, queued, held through combat and game dialogs (`UIS:419-420`). Left-click opens the feat's card; right-click dismisses it.
- **A crossed rung** adds one more line to the same toast: "Milestone 90: Heritage Reef IV". There is no second frame, no banner and no window.
- **Merging:** feats earned within one trip-summary refresh (K48) share a toast: "3 Feats earned · +5". Retroactive credit at install is one login-ledger line and one chat line, with no toasts (FL6).

**Elsewhere.**
- When a feat lands, the trip summary's footer adds "Feat: Lunkers 10 (+2)" (K112).
- The minimap button's static count badge covers unviewed feats and rewards. Viewing clears them, the way Legacy marks unviewed challenges (`KP:301`). Nothing pulses (`UIS:449`).
- In the tank, a new Reef stage plays Curator's SpellLevelUp burst, kit 6375 (`R/boss-and-shore-assets.md:365` [V]). It plays once, the next time that chamber is on view, and skipping it loses nothing (`UIS:423`).
- **Settings** (UIS row 27): Feat toasts All (the default), Milestones only, or Off.
- Titles show in the Keeper's Path header and on your Guild Waters row. Guildmates see one only if HELLO gains a title field (`KP:225`).

**Data.** `feats = { [featId] = serverDay }` (`KP:307`), plus `ladder = { seen = rung }` for the NEW marks. Points and rungs are derived, never stored, so retuning a threshold needs no point migration.

## 7. Anti-bloat self-check

| Check | Result |
|---|---|
| A new currency or meter? | No. Points are a count shown in one bar, and nothing spends them |
| A parallel track? | No. One list, one total. The ladder is the Feats tab's bar, as Forever's Legacy track is its challenges' bar (`R/wow-progression-systems.md:64`) |
| Two numbers on screen? | No. Chapters and Feats of Strength carry zero points |
| Daily, streak, timer, pop-up or login reward? | None. Seasons are yearly. Extravaganza feats are weekly and either ◇ or a Feat of Strength |
| Missable? | None. Feats of Strength have no dates. DS adds Gahz'ranka's Feat only when Zul'Gurub is live. The Paragon (R8) and the Shore join later without moving a rung |
| Pure grind walls? | No. Catch counts stop at 5,000, K15's backstop. Every long-tail feat is content: pages, Legends, chambers, decor, crowns |
| Inflated numbers? | No. A feat is worth 1-5 points and a meta 10. The top rung is 220 |
| Idle farming? | None. No feat counts idle or played hours. A visitor logged under the screensaver counts like any visitor (`D/owner-forks.md:162-175`) |
| Every rung visible or usable? | Yes. 26 rewards, each in the tank, a window or your name. No Glimmer purses |
| Power small and capped? | The croaker and +2 talent points, bounded in §5 |
| Fishing central? | 87 % of the reachable points come from fishing and the tank. Kitchen and Expeditions make up 38 of the 293. Dungeons, holidays and guild play add none |
| Notification load? | One toast per feat or merged batch; a rung adds a line; install credit is one ledger line. Session 1 earns about 9 feats in about 6 toasts [I], and later sessions 1-2 |
| One home per reward? | Yes, against K107's keepsakes (trims stay there), K114, DS's own rewards (the crest stays DS's; the ladder only adds emblems), the depths pitches and the Shore's claims. Only the waterfall is also named, by a shelved pitch |
| Count justified? | 101 feats plus 10 metas against K58's 59. Each is a data row on an existing counter, and 76 of them share 25 tier rows. The extra grain lets 24 rungs arrive steadily |
| Blizzlike? | Every frame is a UIS row. Listed-only art (the Tuskarr frame and background, the waterworks art, the vistas) falls back to older Blizzard art under P7 (`UIS:113`), never to custom art |
| Passive? | Every feat names its signal or probe, and nothing touches an item |

## 8. Constants and pacing targets

| FL | Constant | Value (provisional) |
|---|---|---|
| FL1 | Feat points | 1-5 a feat and 10 a meta; 0 for chapters and Feats of Strength. One account-wide total, never spent |
| FL2 | The list | 101 core feats (8 marked ◇) in 9 categories, 10 metas, 3 zero-point chapters (DS's Depths and Shore Feats among them) and 9 Feats of Strength. 311 points; reachable base 293; pure-angler base 245 |
| FL3 | Ladder | 24 rungs: 5 / 10 / 15 / 20 / 25 / 30 / 40 / 50 / 60 / 70 / 80 / 90 / 100 / 110 / 120 / 130 / 140 / 150 / 165 / 180 / 190 / 200 / 210 / 220 |
| FL4 | Power rungs | The croaker at 40. +1 talent point at 100 and at 180, for 48 at the cap. Supersedes K109's croaker line and K106's retirement of K55's +2 |
| FL5 | Feat XP | 20 a point instead of K103's 50, paid at once or banked by category as K103 says. Chapters and Feats of Strength pay 0 |
| FL6 | Retroactive credit | Banks at first login. Rungs it crosses unlock silently, with one login-ledger line |
| FL7 | Toasts | UIS row 19, one at a time. A trip-summary refresh's feats merge into one; a crossed rung adds a line |
| FL8 | Heritage Reef | 7 stages, on rungs 1, 4, 8, 12, 16, 21 and 24. A flat 8 Comfort; at most 4 actors |
| FL9 | Pacing targets | Listed below |

**FL9 targets** [I]. `tools/pacing.lua` regenerates §2. Retune the thresholds, never the point values, so feats already earned keep their worth.
1. A fresh account reaches rung 1 in its first session at C = 30-40. Model: 0.9 h at C = 40.
2. The owner gets no rung at minute 0. Model: 4 points banked at install.
3. Without retroactive credit, the croaker lands after companion slot 2 (Keeper 12) at every C. Model: 9 h against about 5.8 h at C = 40, and 4.8 h against about 2.6 h at C = 120. A veteran with about 22 banked points gets it at about 3.5 h, and it waits in the roster.
4. No gap over 12 played hours among rungs that land before 60 h, and none over 22 h after that. Model: at most 11.4 h and 21.7 h.
5. The top rung lands at 120-180 h for an all-round player at C = 40, and by 200 h for a pure angler who breeds. Model: 149 h and 185 h.

## Forks for the owner

1. **Power on the ladder** (this reopens Keeper's Path fork 5).
   - **A. The croaker at 40, and +1 talent point at each of 100 and 180** *(recommended)*. These are rungs you can use as well as see, and they stay capped (§5).
   - B. Keep the Keeper's Path homes: the croaker at level 14 and no extra talent points. The ladder is then all cosmetic.
2. **Zero-point chapters.**
   - **A. Seasons, Guild Waters and Depths pay their own titles and emblems and carry 0 points** *(recommended)*. There is one number, and a Trial account or an off-season login sees the same ladder. DS's Depths Feats keep their titles and XP but lose their 39 points; their fishing half still counts through the Codex tiers.
   - B. Their feats keep points (DS's 39 for the Depths) that count for cosmetic rungs only. That is more like WoW, but the tab must show two totals, one of them for the power rungs.
3. **How many rungs.**
   - **A. 24 rungs, up to 220** *(recommended)*.
   - B. 12 rungs: the Reef, titles and power only.
   - C. 36 rungs, adding more lighting, ambience and decor. Each reward gets thinner, closer to filler.
4. **Feat XP.**
   - **A. 20 XP a point** *(recommended)*, close to K103's total.
   - B. Keep 50 a point. That pays about 9,300 XP more than A, and `tools/pacing.lua` must re-check K113.
5. **The crest emblem at rung 11.**
   - **A. A first emblem for DS's crest (K87), and the crest shown as the Keeper's Path portrait** *(recommended)*. A pure angler gets a crest without a dungeon.
   - B. Leave the crest to DS's dungeon emblems (the fidelity judge would defer the wire field: `JFF:112`), and give rung 11 a lighting mood instead.
