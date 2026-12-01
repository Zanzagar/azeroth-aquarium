# WoW progression, rarity and collection systems → aquarium mechanics

Date: 2026-12-01 · Status: research

## Summary

- **Forever already ships a progression stack that maps almost one-to-one onto a tank.** It works like this: challenges award points; the points are account-wide (a tooltip string named `LEGACY_POINTS_SEASONAL_CAP` suggests a per-season cap [I]); they fill one account reward track (rewards at 15/25/40/55 of 65 points) and three trees that each character spends separately. In Blizzard's Forever UI this is the *Legacy System*: achievements renamed Legacy Challenges, Legacy Points as a trait currency, and a renown-style reward track. Anglers get nothing from it: **fishing earns no Legacy Points**, because the 65 points come from classes, the six non-gathering crafts, PvP, adventure, dungeons and raids [6:36-51][4 §3.1]. Copying that shape for the tank fills a real gap. [V/L] §3
- **The brief's premise that these are later-expansion systems is partly wrong.** Forever natively has achievements (shown as Legacy Challenges), a renown engine, Dragonflight-style trait trees, account-wide Collections (Mounts / Pets / Toys / Wardrobe, plus a Heirlooms tab shown only when the client enables it), a Statistics panel, a Darkmoon calendar filter, 12 named events in its client data (vanilla's 8 seasonal holidays, 2 fireworks shows, the Darkmoon Faire and the Extravaganza), and fishable Dalaran coins. [V] §2–3
- **Absent from Forever:** housing (its editor loads only in the `standard`, i.e. retail, game type), garrisons and the Trading Post (both excluded from Forever's UI), and Archaeology (not a Forever skill). **Battle pets are code-present but unconfirmed:** Forever loads Blizzard's classic pet journal, whose battle-pet features switch on only if `GetClassicExpansionLevel()` reaches Mists, a value nothing I read records. Use all of these only as *mechanics*, re-skinned in year-one terms. [V/I] §2
- **Quality vocabulary:** Poor `#9d9d9d`, Common `#ffffff`, Uncommon `#1eff00`, Rare `#0070dd`, Epic `#a335ee`, Legendary `#ff8000`, Artifact `#e6cc80`, Heirloom/WoW Token `#00ccff`. The hex values come from the wiki. The client builds its colour table at runtime from `C_ColorOverrides`, which players can override, so **read `ITEM_QUALITY_COLORS` at runtime**. Fishing loot is almost all Common, so **the addon must assign rarity itself**. [L/V] §4.1
- **Reputation:** the classic standings span 36,000 / 3,000 / 3,000 / 3,000 / 6,000 / 12,000 / 21,000 points (Hated → Revered), with Exalted at 42,000 above Neutral. Vendor discounts run 5 / 10 / 15 / 20 %. Friendships have 6 ranks of 8,400 each, and renown takes 2,500 per level. Blizzard added catch-up later: +100 % reputation account-wide (Grand Commendation) and +100–200 % on alts (Word of a Worthy Ally). [L] §4.2
- **Professions:** Apprentice / Journeyman / Expert / Artisan cap at 75 / 150 / 225 / 300, unlocked at character level 5 / 10 / 20 / 35 and skill 0 / 50 / 125 / 200. Every fish caught can raise skill. [L] §4.3
- **Vanilla talents:** three trees, 51 points (one per level from 10), each tier needing 5 more points in that tree, and a 31-point capstone. Forever keeps the 51-point cap and adds dual spec (level 40, 50 g) and a respec fee that falls over time. [L/V] §4.4
- **Housing decor is the best-documented tank-decor model.** Each decor entry has a size, a placement cost against a budget, a quality, house XP on first acquisition, and a unique-trophy flag. House level 1→12 raises the interior budget from 910 to 5,975, and house XP comes from first-time decor acquisitions plus Endeavor tasks. [V/L] §4.14
- **Battle pets give the specimen model:** 4 obtainable qualities, 10 breeds that bias stats, levels 1–25 with ability unlocks at 1/2/4/10/15/20, 10 families with strengths and weaknesses, spawns gated by weather, time and season, and quality-upgrade stones whose drops got bad-luck protection in 5.3.0. [L] §4.7
- **Fishing-specific ladders to borrow:** WoD Fishing Shack levels (small → medium → enormous fish, then lunkers); Legion Underlight Angler (12 traits, some per species, some utility); Fisherfriend of the Isles (6 masters × 560 turn-ins, one master visiting per day); Pandaria Anglers (3 of 14 dailies per day, plus Nat Pagle's friendship); Iskaara renown (new fishing methods unlock at ranks 4–18); TWW Hallowfall Derby (weekly, a 1-hour buff, 20 fish → a mount). [L] §4.8–4.13
- **Set collections that already work in Forever:** the 44 Dalaran coins (14 copper, 13 silver, 17 gold, all fishable), library-book turn-ins at 10/20/25/35, and Darkmoon tickets (now a currency). Retail's equivalents are the coin achievements (23/15/15 coins) and Darkmoon decks of 8 cards. [V/L] §4.11
- **Cadence:** daily quests arrived in 2.1 and weekly quests in 3.1.2, so neither is year-one. Forever does have a level-60 weekly quest and the weekly Extravaganza. The client exposes `C_DateAndTime.GetSecondsUntilDailyReset` / `GetSecondsUntilWeeklyReset`. Rested XP began in beta as a 50 % penalty and was **reframed as a 200 % bonus**, which argues for offline growth over decay. [L/V] §4.17
- **Top of the ranked 12:** (1) the Legacy-shaped meta loop; (2) a specimen roll of quality × variant × size, with pity; (3) an account-wide Codex that awards first-acquisition XP and grows the tank level and decor budget; (4) tank tiers that unlock fish size classes and lunkers; (5) guild standing that gates shop tiers. [I] §5
- **Pitfalls, each with Blizzard's own fix:** garrisons felt mandatory and isolating, so housing was designed to avoid that; Battle-Stones got bad-luck protection; alts got catch-up multipliers; Endeavor XP has caps and diminishing returns; first-N fishing contests gave way to more winners or were removed; daily caps were removed. Avoid decay and other avoidance schedules. [L/V] §6

## 1. Evidence key and method

| Tag | Meaning here |
|---|---|
| **V** VERIFIED | Blizzard's own Forever UI source at the installed build 71139 [1]; Forever client DB2 [3]; ForeverAPI probe dump [2]. |
| **L** LEAD | warcraft.wiki.gg [6]–[37] (raw wikitext saved under `/home/corey/.cache/azeroth-aquarium-scratch/wow-progression-systems/wiki/`); web pages read through a summarising fetch tool [38]–[42] (Blizzard's housing article, Blizzard Watch, design sources), so their quoted text may not be verbatim; fan data. |
| **I** INFERRED | My reasoning. **Every "Tank:" mapping is a proposal, not a decision.** |

Untagged claims inherit the tag of the source they cite.

**How "in Forever?" is decided.** Each system gets one of three states: **Native** / **Code only or unknown** / **Absent**. The evidence used:
- Blizzard's per-game-type TOC gates. Forever's game type is `camelot`: `WOW_PROJECT_CAMELOT = 18` at `UI/Blizzard_ProjectConstants/Camelot/ProjectConstants.lua:1-2` [1].
- The wiki's Forever pages.
- The wowf DB2 tables.

**What is not used:** the presence of a function in `api.json`. The client carries the whole mainline API: `C_Housing.*` and `C_ArtifactUI.GetPowers` are marked "verified" present [2], even though the housing editor loads only in `standard` (`UI/Blizzard_HouseEditor/Blizzard_HouseEditor.toc:5`) and no Forever source shows artifacts.

**One inferred reading of the TOCs:** a top-level `AllowLoadGameType: mainline` seems to cover camelot, with per-file `[Game] … [AllowLoadGameType camelot]` lines swapping in Forever files. I take this from how the TOCs are written, not from a definition [I]. The clearest case: GarrisonUI declares `AllowLoadGameType: mainline` and then `ExcludeLoadGameType: camelot` (`UI/Blizzard_GarrisonUI/Blizzard_GarrisonUI.toc:10-11`), and the exclusion would be pointless unless `mainline` matched camelot.

Path aliases: `UI/` = `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/`; `FAPI/` = `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/`.

## 2. Premise check

| Brief premise | Finding |
|---|---|
| "Most of these are later expansions: thematic borrowings" | **Partly wrong.** Forever natively ships these:<br>• Achievements, as Legacy Challenges (`UI/Blizzard_AchievementUI/Camelot/Blizzard_AchievementUI.lua:12`).<br>• A renown-style reward track, faction 2802 (`UI/Blizzard_APIDocumentationGenerated/LegacyConstantsDocumentation.lua:10`).<br>• Trait trees: Legacy trees 1187–1189, and class talents on the trait engine.<br>• Account-wide Collections [8:33].<br>• A Statistics panel (`UI/Blizzard_Statistics/Blizzard_Statistics.toc:2`).<br>• Holidays, Darkmoon Faire and the Extravaganza in DB2 [3].<br>• Fishable Dalaran coins [4 §3.5]. V |
| Battle pets "incl. Aquatic, rarity of wild pets" | **Code present, unconfirmed (no Forever source shows battles).**<br>• Camelot loads `Classic\Blizzard_PetCollection.lua` and excludes the mainline journal (`UI/Blizzard_Collections/Blizzard_Collections.toc:28-31`).<br>• That file sets `BATTLEPETS_SUPPORTED = GetClassicExpansionLevel() >= LE_EXPANSION_MISTS_OF_PANDARIA` (`UI/Blizzard_Collections/Classic/Blizzard_PetCollection.lua:8`).<br>• `Blizzard_PetBattleUI` may load in camelot (`…/Blizzard_PetBattleUI.toc:3`), but no Forever source shows battles.<br>• The verdict hinges on what `GetClassicExpansionLevel()` returns in Forever; the dump stores no values. The wiki's Forever pages never mention pet battles (L). V/I |
| Fishing dailies "(Old Crafty / Old Ironjaw)" | **Wrong category.** These are extremely rare city **trophy fish** added in 2.3.0 [29], not dailies, and both are absent from Forever's client data [4 §Summary]. Daily quests began in 2.1 [33]; Dalaran's fishing dailies (Marcia Chase) in 3.1.0 [37]. |
| "Fisherfriends of the Isles" | The achievement is **"Fisherfriend of the Isles"** (singular; 7.3.0, 5 points) [24]. |
| "Fish Feast" under the WoD Fishing Shack | **Wrong expansion.** Fish Feast is a Wrath recipe (Northrend Cooking 450, added 3.0.2) [36]. |
| Kalu'ak Fishing Derby as a live system | It ran from **3.3.0 until its removal in 5.1.0**, when the Extravaganza was redesigned for three winners [25]. |
| Housing decor "rarity" | Decor carries an `ItemQuality` field (`UI/Blizzard_APIDocumentationGenerated/HousingCatalogUIDocumentation.lua:564`). Blizzard's rewards article instead describes *commodity / investment / trophy* categories [38]. Housing is **absent** in Forever. |
| "Forever's first-year-of-WoW setting" | **True as lore**: "focused on this year one period" [8:15]. **Not true as a patch cut-off**: the client also defines holidays first added in 1.9–1.11 (Lunar Festival, Love is in the Air, Midsummer) [3][31]. Don't limit themes to patches 1.2–1.8. |
| Legacy class challenges | **Wiki conflict.** The Forever overview says 25/40/60 [8:426]. The Legacy page and the challenge pages say **25/45/60** ("Reach level 45… on a Druid") [6][7]. |
| Legacy tree names | **Conflict.** The wiki names the third tree "Resourcefulness" [6:58]; the client constant is `LEGACY_TREE_PROGRESSION_ID = 1189`, atlas `UI-Legacy-Tree-Progression` (`UI/Blizzard_LegacySystem/Blizzard_LegacySystemConstants.lua:12-16`). The display string's value was not found. |
| Quality hex values | **Wiki only** (LEAD). The client fills `ITEM_QUALITY_COLORS` from `C_ColorOverrides.GetColorForQuality(i)` at runtime (`UI/Blizzard_Colors/Mainline/ColorManager.lua:19-25`). |
| "No addon code exists yet" | **Stale.** The repo holds an addon skeleton plus capture probe (`AzerothAquarium/`) and `tests/` (`/home/corey/projects/azeroth-aquarium/STATE.md:5`). No gameplay yet. |

## 3. What Forever itself ships

| System | State | Evidence and numbers |
|---|---|---|
| **Legacy System** | Native | • TOC is `AllowLoadGameType: camelot` only (`UI/Blizzard_LegacySystem/Blizzard_LegacySystem.toc:3`).<br>• Three trait trees: Professions 1187, Adventure 1188, Progression 1189.<br>• Points are trait currency 4225; the reward track is major faction 2802 (`…LegacyConstantsDocumentation.lua:10-14`).<br>• Tree tooltip uses `LEGACY_POINTS_SEASONAL_CAP` (`UI/Blizzard_LegacySystem/Blizzard_LegacyTree.lua:308`).<br>• Reward track reads `C_MajorFactions.GetRenownLevels` (`…Blizzard_LegacyRewardTrack.lua:36-40`). V |
| Legacy Challenges = achievements | Native | • "Camelot surfaces achievements as Legacy Challenges" (`UI/Blizzard_AchievementUI/Camelot/Blizzard_AchievementUI.lua:12`).<br>• Achievement points are replaced by Legacy Points per achievement (`UI/Blizzard_LegacySystem/Blizzard_LegacyAchievementOverrides.lua:25-28`).<br>• A game rule can hide the panel (`…Camelot/Blizzard_AchievementUI.lua:4`). V |
| Collections | Native, account-wide | • Tabs are Mounts, Pets, Toys, Heirlooms, Wardrobe (`UI/Blizzard_Collections/Camelot/Blizzard_CollectionsTabs.xml:20-44`).<br>• The Heirlooms tab shows only if `C_HeirloomInfo.HeirloomsAvailable()` (`…/Shared/Blizzard_Collections.lua:20-22`) V.<br>• "Account-wide Collections (with new transmog, toys, mounts, and companions)" [8:33] L. |
| Statistics panel | Native | Camelot-only addon (`UI/Blizzard_Statistics/Blizzard_Statistics.toc:2`). V |
| Calendar and holidays | Native | • Filters: Holidays, Darkmoon, Raid lockouts, Raid resets, Weekly holidays, Battlegrounds (`UI/Blizzard_Calendar/Camelot/CalendarFilterData.lua:5-12`).<br>• DB2 `HolidayNames` (build 71139): Darkmoon Faire, Fireworks Celebration, Stranglethorn Fishing Extravaganza, Love is in the Air, Midsummer Fire Festival, Fireworks Spectacular, Children's Week, Feast of Winter Veil, Noblegarden, Hallow's End, Harvest Festival, Lunar Festival, and four "Call to Arms" battleground weekends [3]. V |
| Class talents | Native, reworked | • Built on the trait engine with per-tree headers that show points spent (`UI/Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.lua:331-339`), and "No tree talent points in Camelot" (`:236`) V.<br>• Dual spec at level 40 for 50 g; each spec's respec fee "will slowly drop its way down to" 1 g over time [8:146] L. |
| Camping (Fish Bowl / Rack / Hut) | Native | Tiered placeable fishing structures at skill 20 / 140 / 300 [4 §3.3]. |
| Fishing Extravaganza | Native, weekly | Sundays. The first 50 per ruleset win; a hotfix raised the number of winners; Jang runs a coin shop [4 §3.4]. |
| Rested XP, plus the Cozy Sleeping Bag (portable rest) | Native | Season of Discovery carryover [8:525]. Legacy talent *Well Rested*: rested XP accumulates 4–20 % faster, and its cap rises by the same [9]. |
| Library-book turn-ins | Native | Rewards at 10 / 20 / 25 / 35 books [8:533]. |
| Weekly quest (Pix Xizzix) | Native | At level 60, for max-level dungeons [8:504]. |
| Reputation with currency | Native | Azeroth Commerce Authority / Durotar Supply and Logistics, with *Merchant's Favor* [8:464]. |
| Hardcore rulesets | Coming | "Winter 2026/2027" [8:54]. Wiki, verbatim: Hardcore points "will carry over to the other rulesets, but no challenges or earned points will cross over to Forever" (ambiguous) [6:34]. |
| Housing, garrison, Trading Post | Absent | • HouseEditor loads only in `standard` (`…/Blizzard_HouseEditor.toc:5`).<br>• GarrisonUI has `ExcludeLoadGameType: camelot` (`…/Blizzard_GarrisonUI.toc:11`).<br>• PerksProgram likewise (`…/Blizzard_PerksProgram.toc:4`). V |
| Battle pets | Code present, unconfirmed | §2: the classic journal's battle-pet features depend on an expansion-level check whose Forever value is unknown. |
| Archaeology | Absent | Forever's skills are two primaries plus Cooking, First Aid and Fishing [8:460]. L |

**Legacy System in numbers** [6] L:
- **Points:** 65 at launch. Classes give 27 (25/45/60 on 9 classes), tradeskills 18 (150/225/300 in six crafting skills, not gathering), PvP 12, Adventure 2, Dungeons 3, Raids 3.
- **Account-wide rewards:** 15 points → toy, 25 → companion, 40 → tabard, 55 → mount (`:9-29`).
- **No double-dipping:** a point is never earned twice across characters (`:34`).
- **Trees:** four tiers each. A character can spend up to **16** points at launch and respecs at a class trainer (`:58-60`).
- **Fishing perk:** *Luremaster* sits in tier 3 of the Professions tree with 2 ranks (`:84`).
- **Roadmap:** "professions and legacy updates" in Summer 2027 [8:56].

## 4. System catalog

Each system below follows the same layout: **How** it works, whether it is in **Forever**, and the proposed **Tank** mapping [I].

### 4.1 Item quality (rarity colours)

| Quality | Enum (Forever) | Hex | Wiki note |
|---|---|---|---|
| Poor | 0 | `#9d9d9d` | vendor trash |
| Common | 1 | `#ffffff` | most profession and quest items |
| Uncommon | 2 | `#1eff00` | random world drops, 1–2 stats |
| Rare | 3 | `#0070dd` | dungeon drops |
| Epic | 4 | `#a335ee` | end-game |
| Legendary | 5 | `#ff8000` | long chains, lore-pivotal |
| Artifact | 6 | `#e6cc80` | Legion artifacts; GM-only before that |
| Heirloom | 7 | `#00ccff` | was light gold until Legion |
| WoW Token | 8 | `#00ccff` | token only |

- **How:** hex values from [10:6-67]; heirloom colour change at [10:133] (L). Forever's enum, Poor = 0 … WoWToken = 8, is probe-verified (`FAPI/docs/systems/ItemQualities.md:7-16`) [2]. The client defines `ITEM_QUALITY0_DESC`…`ITEM_QUALITY8_DESC` [2] V.
- **Forever:** Native vocabulary. Nearly all fishing loot is Common; Uncommon covers only Bloated fish and a few others [4 §5].
- **Tank:**
  - Give every specimen its own quality roll, using these names and colours.
  - **Poor** = runts and junk fish (decor scrap). **Common / Uncommon / Rare** = the main ladder. **Epic** = trophy or lunker. **Legendary** = named one-of-a-kind specimens.
  - **Artifact gold** is reserved for the relic rod and its trait web (§4.9).
  - **Heirloom blue** marks account-bound bloodlines that move between characters' tanks.
  - Take colours from `ITEM_QUALITY_COLORS` at draw time so player overrides apply.

### 4.2 Reputation, friendship, renown, paragon

| Standing | Points to next | Discount | Cumulative from Neutral 0 [I] |
|---|---|---|---|
| Hated | 36,000 | — | −42,000 → −6,000 |
| Hostile / Unfriendly | 3,000 each | — | −6,000 → 0 |
| Neutral | 3,000 | — | 0 |
| Friendly | 6,000 | 5 % | 3,000 |
| Honored | 12,000 | 10 % | 9,000 |
| Revered | 21,000 | 15 % | 21,000 |
| Exalted | cap | 20 % | 42,000 |

- **How:** the standings table is at [11:1-58].
- **Individual friendships** (MoP+): Stranger → Pal/Acquaintance → Buddy → Friend → Good Friend → Best Friend, **8,400** each [11:122-140].
- **Paragon** (Legion): a repeatable bar after Exalted that fills to a cache [11:142-146].
- **Renown** (DF+): **2,500** reputation per level, a reward at every level, and then a repeatable 7,500 "Maximum Renown" bar [12:14,25].
- **Warband reputations** (TWW) [11:152-153].
- **Catch-up:** the Grand Commendation gives +100 % account-wide once a character reaches Revered [11:196]. Word of a Worthy Ally gives +100 % on alts below renown 10, and later +100 % below 20 / +200 % below 10 [13:64,90].
- **Forever:** classic standings are native (`FACTION_STANDING_LABEL1`–`8` present [2]). The renown engine is present and used by the Legacy track. The ACA/DSL reputations pay a currency. V/L
- **Tank:**
  - An **Aquarists' Guild** with 8 standings gating shop tiers:
    - Friendly: tier-2 decor.
    - Honored: specimen eggs and bait.
    - Revered: rare water types.
    - Exalted: a showpiece.
  - Discounts of 5 / 10 / 15 / 20 %.
  - Long Revered stretches are broken into renown-style 2,500-point steps, each with a reward.
  - After the cap, a paragon chest.
  - Alts get an account-wide catch-up multiplier.

### 4.3 Profession skill brackets and fishing skill-ups

- **How:**
  - **Brackets:** Apprentice 75 (char. level 5); Journeyman 150 (level 10, skill 50); Expert 225 (20, 125); Artisan 300 (35, 200) [16:10-13].
  - **Recipe colours:** orange always gives a point, yellow about 60 % of the time, green rarely, grey never [17:169].
  - **Fishing:** every catch counts towards a skill-up, higher skill needs more catches, and hard zones cause more misses [17:171].
  - **Patch 3.1.0** removed zone minimums and fish getting away [18:282-287].
- **Forever:** Native, capped at 300. Expert comes from a book (skill 125); Artisan from Nat Pagle's quest 6607 [4 §3.1].
- **Tank:**
  - A **Keeper rank** with four brackets that cap tank capacity and maximum specimen level.
  - Each bracket opens with a trainer-style test, for example "bring Nat-style four quest fish".
  - Colour every task orange / yellow / green / grey to show whether it still gives rank XP.

### 4.4 Talent trees and Forever's Legacy trees

- **How:**
  - **Vanilla:** three trees per class, and points can go in any of them [19:25-28].
  - **Points:** talents open at level 10 [19-T:3]; one point per level gives 51 at level 60.
  - **Tiers:** each new tier needs 5 more points in that tree (thresholds 5…25), and the capstone is "the 31-point talent" [39] L (so 30 points spent in that tree first [I]).
  - **Respec:** at a class trainer, for gold that "rose with each reset" [19:58].
  - **Forever confirms the cap:** the *Talented* legacy talent still says "may not have more than 51 total talent points" [9].
- **Forever:** Native, reworked (§3).
- **Tank:**
  - Three **tank upgrade trees**, for example Husbandry (growth, hardiness), Trade (income, shop) and Mysteries (rarity, events).
  - Each tier needs 5 more points in its tree, with one 31-point-style capstone.
  - Give fewer points than the trees hold, so choosing a specialisation matters.
  - Use Forever's falling respec fee rather than vanilla's rising one.

### 4.5 Achievements, points, titles, Feats of Strength

- **How:**
  - **History:** achievements were added in 3.0.2 and most became account-wide in 5.0.4 [20-A:96-98].
  - **Points:** 10 each, 25 for metas, 50 for Universal Explorer; 5-point achievements arrived in Legion. Points cannot be spent [20-P:1,21].
  - **Feats of Strength:** worth 0 points and hidden until earned [20-F:1].
  - **Fishing title:** *Salty* comes from the meta *Accomplished Angler* (14 fishing achievements) [20-AA][20-T:762].
- **Forever:** Native, as Legacy Challenges. Points are spendable Legacy Points (§3).
- **Tank:**
  - **Aquarist Challenges** that pay spendable points, the Forever twist players already know.
  - Metas grant a tank title shown in the tank header.
  - Feats of Strength mark unrepeatable moments: your first Legendary, an Extravaganza win.

### 4.6 Collections and account-wide progress

- **How:** account-wide collections spread expansion by expansion [21:4-8]:
  - MoP: mounts, pets, achievements.
  - WoD: the Toy Box.
  - Legion: transmog appearances.
  - TWW: Warbands.

  Classic Era is the only version with no account-wide unlocks [21:28].
- **Forever:** Native from launch [21:31]. Tabs as in §3.
- **Tank:**
  - An account-wide **Codex** of species × variants × decor; each character's tank draws from it.
  - Mounts become one *showpiece* specimen per tank; toys become tank toys; the Wardrobe becomes tank themes and skins.

### 4.7 Battle pets (thematic only)

- **How** [22] L:
  - **Levels:** 1–25, with abilities unlocking at 1, 2, 4, 10, 15 and 20, and 3 of 6 abilities active (`:15`).
  - **Families:** 10, each taking 67 % damage from one attack type and 150 % from another (`:18`).
  - **Aquatic:** damage-over-time taken −50 %, up from 25 % in 5.4.0 (`:160,615`).
  - **Quality:** Poor, Common, Uncommon or Rare as a direct stat multiplier; Epic and Legendary only on NPC pets (`:191-193`).
  - **Breeds:** **10**, each biasing stats (`:200`).
  - **Wild spawns:** gated by weather, time of day and season (`:243`); max 3 of a species (`:293`).
  - **Battle-Stones:** upgrade quality. **Bad-luck protection on Battle-Stone drops** was added in 5.3.0 (`:638`); 3 family stones trade for 1 universal in 5.4.0 (`:612`).
- **Forever:** Code present, unconfirmed (§2). Treat as thematic.
- **Tank:**
  - Specimen = quality multiplier × breed bias (swim speed, hardiness, income) × level 1–25, with new behaviours at the same unlock levels.
  - Families become water types or biomes, each strong against one and weak against another.
  - "Polished" and "Flawless" pearls upgrade quality, with a pity counter.
  - Time, weather and season gate rare variants (Forever has day/night/seasonal fish [4 §7]).

### 4.8 WoD Garrison Fishing Shack and lunkers

- **How:**
  - **Shack levels:** L1 free (small Draenor fish, dailies); L2 costs 50 garrison resources and 300 g (medium fish); L3 costs 100 resources and 500 g ("enormous" fish plus a chance at a unique fish that lures creatures ashore) [23-S:1-22].
  - **Nat Pagle as a follower:** needs L3 and maximum Draenor fishing. His ability *Angler* lets you "catch lunkers without bait" [15:115,144].
  - **Lunkers:** 8 kinds, each handed in to Nat for +350 reputation and *Nat's Lucky Coin* [23-L:7-16].
  - **Nat's coin vendor:** Sea Calf at Stranger; Land Shark at Good Friend; Crimson Water Strider (100 coins) at Best Friend [15-T:4-25].
  - **Bait:** species-targeted bait raises the chance of that species (small / normal / enormous) for 10 minutes. It comes from fishing, the Shack daily's supply pack, and cave mobs [23-B:6,14-19].
- **Forever:** Absent.
- **Tank:**
  - **Tank tiers** unlock size classes: small → medium → enormous.
  - Tier 3 adds a lunker trophy slot.
  - Lunkers become a currency for a visiting master's friendship.
  - "Bait" can only bias the tank-side roll for a species (variant or size). The addon cannot change WoW's loot. [I]

### 4.9 Legion: Underlight Angler and Fisherfriend of the Isles

- **How:**
  - **Underlight Angler:** item 133755, Artifact quality, +15 Fishing [24-U:1-15].
  - **To get it:** Legion fishing 100, plus *Bigger Fish to Fry* (every rare Legion fish), then *Luminous Pearl* → *Fish Frenzy* (`:22-25`).
  - **Its 12 traits** (`:27-55`):
    - Six per-species "Angling" traits with 3 ranks each (per the table). The one trait page I opened, Black Barracuda Angling, reads "a chance to fish up an entire school… in one cast".
    - Bloodfishing.
    - Better Luck Next Time (boots).
    - Surface Tension (water walking).
    - Undercurrent (teleport to the nearest node).
    - Underlight Blessing (become a fish: water breathing, +150 % swim speed).
    - Way of the Flounder (−5 yd detection).
  - **Fisherfriend of the Isles:** reach Best Friend with **6** masters, each needing **560** turn-ins. One master appears per day, in a fixed cycle. Reward: *Underlight Emerald*, which unlocks 2 hidden appearances [24-F:6-44].
  - **Patch 12.1.5** made Akule Riverhorn's reputation warband-wide [35-A:68]; wiki search snippets show the same note on other masters' pages (not opened).
- **Forever:** Absent.
- **Tank:**
  - A **Relic Rod** with an artifact-gold trait web.
  - Per-species nodes, e.g. "catches of X sometimes add a 2nd specimen".
  - Utility nodes, e.g. auto-feed or reveal water type.
  - Hidden appearances behind a meta.
  - A **daily rotating visitor** cycle, each visitor with a 6-rank friendship and a signature turn-in item.

### 4.10 Pandaria: the Anglers and Nat Pagle

- **How:**
  - **Dailies:** 3 a day at Anglers Wharf, from a pool of 14, worth +500 each. Rare-fish quests give +350 [14:104-123]; Nat's own dailies +600 [15:136].
  - **Anglers vendor** [14-T:4-36]:
    - Honored: Pandaren Fishing Pole, Tiny Goldfish.
    - Revered: Grand Commendation, Anglers Fishing Raft, Dragon Fishing Pole.
    - Exalted: Azure Water Strider, tabard.
    - Nat at Good Friend: *Nat's Fishing Journal*; at Best Friend: *Nat's Hat*.
  - **Patch 5.2.0:** "Fish of the Day" pools [18:270-274].
- **Forever:** Absent, but Nat Pagle himself is a Forever NPC (the Artisan quest) [4 §3.1].
- **Tank:**
  - A daily random 3-of-N task board.
  - A faction track plus a personal friendship with one famous angler.
  - A "Fish of the Day" species bonus.

### 4.11 Fishing events and set collections

- **Stranglethorn Extravaganza:** native in Forever, Sundays [4 §3.4].
- **Kalu'ak Derby:** 3.3.0–5.1.0, Saturdays 14:00–15:00; the first to catch a Blacktip Shark won. It was removed when the Extravaganza gained 3 winners [25:4-6].
- **Hallowfall Fishing Derby (TWW, 11.0.2):**
  - Saturdays, for 24 h. The quest grants a 1-hour buff to catch requested trophy fish; the buff "will tick down even offline".
  - Pays *Derby Marks*; catching all 20 Algari fish within the buff gives the mount *Kah* [26-H:11-20].
  - Developer note: "a community event that is mostly an individual competition… Every minute counts!" [26-P:1001-1004].
- **Dalaran coins:**
  - Retail: 53 coins across three 10-point achievements (23 copper / 15 silver / 15 gold, counted inside each criteria list), plus the meta *The Coin Master* (toy: Titanium Seal of Dalaran) [27].
  - **Forever: 44 fishable hero coins (14 / 13 / 17), with no achievement** [4 §3.5]. V/L
- **Darkmoon Faire:**
  - Added in 1.6.0; runs the first full week of each month [28:23,37,702].
  - Classic prizes cost 5–1,200 tickets [28-C:45-69]. **In Forever, tickets are a currency** [28-C:43].
  - Darkmoon Cards: each deck is an Ace plus 2–8 (8 cards); the level-60 decks are Beasts / Elementals / Portals / Warlords [28-D:7-11].
- **Tank:**
  - A **weekly Derby window**: 1 hour, a requested species list, personal goals, and marks as currency.
  - **Coin and deck pages** that pay set bonuses: the 44 Forever coins and 8-card "decks" of decor.
  - A monthly Faire week with a ticket shop.

### 4.12 Rare "jackpot" catches

- **How:**
  - **Old Crafty / Old Ironjaw** (2.3.0): extremely rare city trophy fish (off-hand items) [29-C:17-37].
  - **Mr. Pinchy:** very rare. It grants 3 wishes with random outcomes, one of them a pet, on a 4 h cooldown [29-P:6,14-21].
  - **Sea Turtle:** a mount fished up "very rarely" from pools (Wrath+) [29-T:14-20].
- **Forever:** the three above are absent [4]. Forever's own oddities include *The 1 Ring*, *Whimsyfin* and the coins [4 §3.5].
- **Tank:**
  - One named **Legendary** specimen per water or zone, once per account, each a Feat of Strength.
  - A "wish" fish that grants 3 random boons.

### 4.13 Dragonflight → Midnight fishing

- **Iskaara Tuskarr** (10.0.2, renown 30) unlocks fishing methods by rank [13:43-109]:
  - Fishing Holes at 4; Nets I at 5; Highlands Fishing at 6; Harpoon I at 7.
  - Ice Fishing at 10; Nets II at 13; Lava Fishing at 15; Harpoon II at 18.
  - Tackleboxes at 27; title *of Iskaara* at 30.
  - Rewards are account-wide except recipes, armor and questlines (`:41`).
- **TWW (11.0.2):** fishing journal entries for important fish, and the Hallowfall Derby [26-P:1001-1003]. Algari Anglerthread / Seekerthread give +1 skill or +1 Perception each, capped at +100 [18:133-137]. Perception (10.0.2) raises the chance of rare reagents [35-P:2-5].
- **Midnight:**
  - Midnight Fishing 1–300 in Eversong, Zul'Aman, Harandar and Voidspire [18:65]; proficiency added in 12.0.1 [35-M:27].
  - "Venom Fishing" arrived in 12.1.0 [35-121:59].
  - **No fishing notes found in the 12.0.0 patch page** (grep for "fish": 0 hits).
- **Forever:** All absent.
- **Tank:**
  - New stocking methods unlock with guild renown: a passive net trap that slowly adds common fish, plus "ice" and "lava" biomes.
  - A **lore journal page** per species, unlocked by catching it.
  - Small permanent "thread" upgrades (+1 each, capped).

### 4.14 Housing decor (Midnight)

| House level | XP | Exterior | Interior | Rooms | Unlock (selected) |
|---|---|---|---|---|---|
| 1 | 0 | 200 | 910 | 19 | initial rooms |
| 3 | 1,200 | 250 | 1,450 | 30 | |
| 5 | 3,700 | 300 | 2,050 | 43 | |
| 8 | 10,300 | 350 | 3,500 | 76 | medium exteriors |
| 10 | 15,700 | 350 | 4,675 | 104 | 1 Arcanostorage Sphere per week |
| 12 | 21,900 | 350 | 5,975 | 134 | large exteriors |

- **How:**
  - House XP comes from obtaining **new** decor, and also from Endeavor tasks (below). The cap was 5 in early access (11.2.7), 9 in 12.0.0 and 12 in 12.1.0 [30-H:24-56,106-116].
  - **Each decor entry has** (`UI/Blizzard_APIDocumentationGenerated/HousingCatalogUIDocumentation.lua:553-566`) V:
    - `size` (Tiny / Small / Medium / Large / Huge, `…HousingCatalogConstantsDocumentation.lua:26-38`).
    - `placementCost` against a budget.
    - `quality`.
    - `firstAcquisitionBonus` ("House XP… upon acquiring this entry for the first time").
    - `isUniqueTrophy`, indoor/outdoor flags and dye slots.
  - **Collection achievements** at 1, 50, 100 … 500 unique decor of Uncommon or better, the last granting the title *the Furnished* [30-D:1-11].
  - **Endeavors:**
    - Monthly and neighborhood-wide, with a 4-milestone shared bar.
    - Personal House XP capped at 2,250, plus 250 from the coffer.
    - Repeats give diminishing rewards that reset weekly [30-E:3-12,46-50].
  - **Blizzard's design statements** [38]:
    - Decor is cosmetic and account-wide.
    - "Unique" decor can be placed once.
    - Sources include vendors, the Auction House, crafting, dungeons and raids (trophies), achievements, reputation, quests and local currencies.
- **Forever:** Absent.
- **Tank:**
  - Decor items carry size, placement cost, quality, first-acquisition Tank XP and a trophy flag.
  - **Tank Level** rises only from *new* Codex entries and raises the decor budget and capacity.
  - Trophy decor comes from lunkers, derbies and dungeon tie-ins.
  - Weekly-capped "endeavor" tasks.

### 4.15 World events and holidays

- **How:** wiki patch dates [31:13-41]:
  - Feast of Winter Veil 1.2.0 (the first seasonal event).
  - Noblegarden 1.3.0; Children's Week 1.4.0.
  - Harvest Festival 1.6.0 (the Darkmoon Faire also 1.6.0).
  - Hallow's End 1.8.0; Lunar Festival 1.9.0; Love is in the Air 1.9.3; Midsummer 1.11.0.
  - Brewfest, Pilgrim's Bounty and Day of the Dead came later.
- **Forever:** the client defines the vanilla set plus the Extravaganza and Darkmoon Faire (§3). Which events actually run, and when, was not decoded [3].
- **Tank:**
  - Seasonal variants and decor tied to the 8 seasonal holidays and the Faire in Forever's client data.
  - They **return every year** and never carry power.

### 4.16 Archaeology (thematic only)

- **How:**
  - Most artifacts are common (Poor quality, worth 1–200 g to a vendor).
  - Rare artifacts (blue or purple) can each be solved **once per character** [32-A:59-63,146].
  - Skill: +1 per fragment haul, +5 per common artifact, +15 per rare [32-A:142].
  - **Keystones** count as 12 fragments: 1–2 on common projects, up to 3 on rare ones [32-K:4-8]. Archaeology itself was added in 4.0.3a [32-A:323].
- **Forever:** Absent.
- **Tank:** **Sunken-relic projects** fed by fishing junk and containers, with keystone-style shortcuts. Rare relics are one-time decor.

### 4.17 Cadence, offline time, account versus character

- **How:**
  - **Daily quests:** introduced in 2.1 (10 a day), 25 a day from 2.4, cap removed in 5.0.4 [33-D:17-44].
  - **Weekly quests:** 3.1.2; reset Tuesday (US) / Wednesday (EU) [33-W:2-5].
  - **Rest:** in beta, XP was "divided by 50% after few hours"; testers hated it, and it became a 200 % rested bonus, the "same numbers seen from the opposite point of view" [34:58].
  - **Rested cap:** 150 % of a level [34:12].
- **Forever:** a weekly quest and the weekly Extravaganza. Reset timers are in the client API [2] (`C_DateAndTime.GetSecondsUntilDailyReset` / `…WeeklyReset`, "verified" present; behaviour not tested in game). Legacy is account-wide points with per-character spending (§3).
- **Tank:**
  - Daily visitor and weekly derby keyed to these timers.
  - A **rested growth bank** that fills while you are offline and is capped, instead of hunger death.
  - Codex and points account-wide; tanks and tree spends per character.

## 5. The 12 strongest mappings, ranked

| # | Mapping (Tank) | Why it hooks | Pitfall → guard |
|---|---|---|---|
| 1 | **Legacy-shaped meta loop.** Challenges pay account-wide points; the points fill a reward track (thresholds) and 3 per-tank trees; a per-season cap. | • Forever players already know this loop (§3). Anglers are left out of it: none of the 65 points comes from fishing [6:36-51][4 §3.1].<br>• Chained goals make "access to the next stage… a reward in itself" [40].<br>• Retail achievement points can't be spent ("no plans to allow spending them on anything" [20-P:1]); Forever made them spendable (§3). | **Inflation and grind walls** → cap per season and raise it with content. Forever appears to do the same: a tooltip string named `LEGACY_POINTS_SEASONAL_CAP`, plus "legacy updates" on the roadmap [1][8:56] [I]. |
| 2 | **Specimen roll:** quality × variant/breed × size/weight, with a pity counter. | • Variable-ratio rewards "produce the highest overall rates of activity" [40].<br>• Breeds give each copy a reason to exist [22:200].<br>• No competitor makes rarity change how a fish plays; Vibe's purely cosmetic roll (84 / 14 / 1.6 / 0.35 / 0.05 %) is the baseline to beat [5 §Summary]. | **Long dry streaks** → bad-luck protection like Battle-Stones (5.3.0) [22:638]. **Cosmetic-only rarity** → tie it to income and behaviour. |
| 3 | **Codex plus decor budget plus Tank Level from first acquisitions.** | • Each new entry pays XP once (`firstAcquisitionBonus`) and grows the budget (house levels) [1][30-H].<br>• Milestones at 1…500 give specific goals [30-D][42]. | **Useless duplicates** → store them as placeable copies or convert them (cf. the 3→1 stone trade) [22:612]. **Budgets too tight** → follow the housing curve (910→5,975). |
| 4 | **Tank tiers unlocking size classes** (small → medium → enormous), then a lunker trophy slot. | • A visible, physical expansion of the tank, staged like the Shack's three levels [23-S].<br>• Forever's own camping ladder already teaches it: Fish Bowl (skill 20) → Fishing Rack (140, "catch uncommon fish") → Fishing Hut (300, "catch rare fish") [4 §3.3].<br>• Gold sinks at each tier. | **Feeling mandatory** (the garrison lesson) → tank power stays inside the tank [30-H:79]. |
| 5 | **Aquarists' Guild standing → shop tiers and discounts.** | Reputation gates and 5–20 % discounts are WoW's oldest long-tail ladder [11]. | **The 21,000-point Revered slog** → renown-style 2,500 steps [12:14], paragon after the cap, alt catch-up [13:64,90]. |
| 6 | **Three upgrade trees**, 5-point tier gates, 31-style capstones. | Build identity: "every choice… affecting all future options" [19:33]. | **Solved builds and respec pain** → Forever's falling respec fee [8:146]. |
| 7 | **Weekly Derby:** 1-hour window, requested species, personal goals, marks currency. | • Appointment urgency plus preparation ("Every minute counts!") [26-P:1004].<br>• Forever already teaches a weekly fishing event [4 §3.4]. | **Winner-take-all** → Blizzard removed Kalu'ak and widened the Extravaganza's winners [25:6][4 §3.4]; use personal bests. **FOMO** → cosmetics rotate back. |
| 8 | **Rotating visitors:** one per day in a fixed cycle, each with 6 friendship ranks. Plus a 3-of-N daily board and a "Fish of the Day". | Fisherfriend / Anglers patterns give variety and a reason to log in [24-F:26][14:104]. | **Daily chore** → bank missed days; no hard daily cap (removed in 5.0.4) [33-D:38]. |
| 9 | **Relic Rod trait web** in artifact gold: per-species double-catch nodes and utility nodes. | Turns your real fishing habits into build choices [24-U:27-55]. | **Out-of-tank power creep** → effects stay tank-side only (the addon can't change loot anyway) [I]. |
| 10 | **Set pages:** the 44 Dalaran coins, 8-card decor "decks", book-style turn-ins at 10/20/25/35. | • The goods already exist in Forever [4][8:533].<br>• Endowed progress raises completion [41].<br>• Specific goals help [42]. | **The one missing piece** → pity or trade-in for the last card. |
| 11 | **Seasonal specimens and decor** for the 8 seasonal holidays (+ Faire) in Forever's client data. | Calendar-driven freshness at no extra grind [3][31]. | **FOMO** → returns yearly, never power. |
| 12 | **Rested growth bank** offline, instead of decay. | • Rest turned a penalty into a bonus [34:58].<br>• Avoidance schedules punish [40].<br>• Vibe's 1-hour starvation is the cautionary case [5 §Summary]. | **Idle inflation** → cap it like rest (150 %) [34:12]. |

Next tier, not in the 12: battle-pet levels 1–25 (§4.7) and sunken relics (§4.16). Fold them into #2 and #10 if scope allows.

## 6. Pitfalls, and how Blizzard corrected them

| Pitfall | Blizzard evidence | Guard for the tank [I] |
|---|---|---|
| A side system feels mandatory or isolating | The wiki, summarising developer interviews: garrisons were "criticized… for feeling isolating… and… mandatory", and housing was designed to avoid this [30-H:79] L. | No in-world power; the tank stays optional. |
| Bad-luck streaks | Battle-Stone protection, 5.3.0 [22:638]. | Pity counters on quality and Legendary rolls. |
| Alt grind | Account-wide Legacy points [6]; Word of a Worthy Ally; Grand Commendation [13][11:196]. | Codex and points account-wide; catch-up for new tanks. |
| Inflation and runaway grind | Endeavor XP cap of 2,250 (+250) and diminishing repeats that reset weekly [30-E:12,47-49]; Legacy seasonal cap [1]. | Weekly soft caps with diminishing returns. |
| Winner-take-all events | Kalu'ak removed in 5.1.0 [25:6]; Forever hotfix raised Extravaganza winners [4 §3.4]. | Personal-best and threshold rewards. |
| Hard daily caps | Cap of 10, then 25, then removed in 5.0.4 [33-D]. | No hard daily cap. |
| Penalty framing | Rest's beta reframe [34:58]; "reducing the level of reinforcement is a very punishing thing" [40]. | Bonus framing; no death or decay. |
| Accessibility of quality colours | Colours come from `C_ColorOverrides`, which players can override [1]. | Read the colours at runtime; also show text tiers. |

## 7. Not found, and what I tried

| Item | What I tried |
|---|---|
| Wild battle-pet quality odds | Wiki (no rate). Web search found only a 2012 fan tally (n = 585: ~49 / 23 / 24 / 4 %) on a warcraftpets.com forum, which returned 403 to fetch. **Unverified; not used.** |
| Value of `LEGACY_POINTS_SEASONAL_CAP` and the third tree's display name | The ForeverAPI dump stores global names only (types `s`/`t`) [2]; the UI source is sparse (no GlobalStrings). |
| Unknown Legacy tier-3/4 talents | Wiki rows marked "Unknown" [6:82,87,110,115,138,143]. |
| Forever holiday dates | DB2 `Holidays` has 23 rows but packed dates; I did not decode them [3]. |
| Midnight fishing system changes | Wiki Patch 12.0.0 page: 0 hits for "fish"; only the 12.0.1 proficiency, 12.1.0 Venom Fishing and 12.1.5 warband reputation [35]. |
| Decor quality distribution and rules | The field exists [1]; Blizzard's article defines no tiers [38]. |
| Vanilla respec cost schedule | Only a summarizer's quote of Blizzard Watch, which conflicts with my recollection. Not used. |
| Whether Forever has daily quests | None found in the pages read; Forever has 23 h / 1 h cooldowns and weekly content [4][8]. |
| Design papers | Lewis et al. ('ville patterns, ACM): connection reset. Ryan / Rigby / Przybylski (SDT): paywall or binary PDF. Yee (motivations): 403. Not cited. |

## Sources

Raw wikitext for every wiki source: `/home/corey/.cache/azeroth-aquarium-scratch/wow-progression-systems/wiki/<Page>.raw.txt`, fetched 2026-12-01 with `?action=raw` by `/home/corey/.cache/azeroth-aquarium-scratch/wow-progression-systems/tools/fetch_wiki.sh`. Line numbers cited as `[n:line]` refer to those files.

1. Blizzard Forever UI source (Gethe/wow-ui-source, branch `forever` @ d9c22e3, "1.60.1 (71139)"), local `UI/` = `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/`. Files as cited inline (Legacy, Achievement, Collections, Calendar, PlayerSpells, Statistics, Colors, HouseEditor, GarrisonUI, PerksProgram, APIDocumentationGenerated).
2. ForeverAPI @ d7ba56e, `FAPI/` = `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/`: `docs/api.json` (build 1.60.1.70862; queried by `/home/corey/.cache/azeroth-aquarium-scratch/wow-progression-systems/tools/api_q.py`), `docs/systems/ItemQualities.md:7-16`, `dumps/1.60.1.70862/20261107-191831.json.gz` (globals).
3. Forever client DB2 via wago.tools, build 1.60.1.71139 — https://wago.tools/db2/HolidayNames/csv?build=1.60.1.71139 , https://wago.tools/db2/Holidays/csv?build=1.60.1.71139 (local `/home/corey/.cache/azeroth-aquarium-scratch/wow-progression-systems/dl-wago/HolidayNames.csv:2-17`, `Holidays.csv`).
4. Sibling research, "Fishing in WoW Forever" — `/home/corey/projects/azeroth-aquarium/docs/research/forever-fishing.md` (§3.1, §3.3–3.5, §5, §7).
5. Sibling research, "Competitor Addons" — `/home/corey/projects/azeroth-aquarium/docs/research/competitor-addons.md` (Summary).
6. warcraft.wiki.gg, Legacy System — https://warcraft.wiki.gg/wiki/Legacy_System
7. warcraft.wiki.gg, Legacy Challenges; Novice/Experienced/Master Druid — https://warcraft.wiki.gg/wiki/Legacy_Challenges , /Experienced_Druid
8. warcraft.wiki.gg, World of Warcraft: Forever — https://warcraft.wiki.gg/wiki/World_of_Warcraft:_Forever (quotes Blizzard's 2026-09-18 short "WoW: Forever unfolds in original WoW's year one")
9. warcraft.wiki.gg, Well Rested; Talented (legacy talent) — https://warcraft.wiki.gg/wiki/Well_Rested , /Talented_(legacy_talent)
10. warcraft.wiki.gg, Quality — https://warcraft.wiki.gg/wiki/Quality
11. warcraft.wiki.gg, Reputation — https://warcraft.wiki.gg/wiki/Reputation
12. warcraft.wiki.gg, Renown — https://warcraft.wiki.gg/wiki/Renown
13. warcraft.wiki.gg, Iskaara Tuskarr — https://warcraft.wiki.gg/wiki/Iskaara_Tuskarr
14. warcraft.wiki.gg, Anglers; [14-T] Template:Anglers — https://warcraft.wiki.gg/wiki/Anglers , /Template:Anglers
15. warcraft.wiki.gg, Nat Pagle; [15-T] Template:Nat_Pagle — https://warcraft.wiki.gg/wiki/Nat_Pagle , /Template:Nat_Pagle
16. warcraft.wiki.gg, Classic proficiency — https://warcraft.wiki.gg/wiki/Classic_proficiency
17. warcraft.wiki.gg, Profession — https://warcraft.wiki.gg/wiki/Profession
18. warcraft.wiki.gg, Fishing — https://warcraft.wiki.gg/wiki/Fishing
19. warcraft.wiki.gg, Talent; [19-T] Template:ClassicTalentDesc — https://warcraft.wiki.gg/wiki/Talent , /Template:ClassicTalentDesc
20. warcraft.wiki.gg: [20-A] Achievement, [20-P] Achievement point, [20-F] Feats of Strength, [20-AA] Accomplished Angler, [20-T] Title — https://warcraft.wiki.gg/wiki/Achievement , /Achievement_point , /Feats_of_Strength , /Accomplished_Angler , /Title
21. warcraft.wiki.gg, Account-wide — https://warcraft.wiki.gg/wiki/Account-wide
22. warcraft.wiki.gg, Pet Battle System — https://warcraft.wiki.gg/wiki/Pet_Battle_System
23. warcraft.wiki.gg: [23-S] Fishing Shack, [23-L] Lunker, [23-B] Abyssal Gulper Eel Bait — https://warcraft.wiki.gg/wiki/Fishing_Shack , /Lunker , /Abyssal_Gulper_Eel_Bait
24. warcraft.wiki.gg: [24-U] Underlight Angler (+ trait pages Better_Luck_Next_Time, Bloodfishing, Surface_Tension, Undercurrent, Underlight_Blessing, Way_of_the_Flounder, Black_Barracuda_Angling), [24-F] Fisherfriend of the Isles — https://warcraft.wiki.gg/wiki/Underlight_Angler , /Fisherfriend_of_the_Isles
25. warcraft.wiki.gg, Kalu'ak Fishing Derby — https://warcraft.wiki.gg/wiki/Kalu%27ak_Fishing_Derby
26. warcraft.wiki.gg: [26-H] Hallowfall Fishing Derby, [26-P] Patch 11.0.2 — https://warcraft.wiki.gg/wiki/Hallowfall_Fishing_Derby , /Patch_11.0.2
27. warcraft.wiki.gg, A Penny For Your Thoughts; Silver in the City; There's Gold In That There Fountain; The Coin Master — https://warcraft.wiki.gg/wiki/The_Coin_Master (and siblings)
28. warcraft.wiki.gg: Darkmoon Faire, [28-C] Darkmoon Faire (Classic), [28-D] Darkmoon Cards — https://warcraft.wiki.gg/wiki/Darkmoon_Faire , /Darkmoon_Faire_(Classic) , /Darkmoon_Cards
29. warcraft.wiki.gg: [29-C] Old Crafty (+ Old Ironjaw), [29-P] Mr. Pinchy, [29-T] Sea Turtle — https://warcraft.wiki.gg/wiki/Old_Crafty , /Old_Ironjaw , /Mr._Pinchy , /Sea_Turtle
30. warcraft.wiki.gg: [30-H] Housing, [30-E] Endeavors, [30-D] Template:Decor series (+ Fully Furnished, Score A Decor) — https://warcraft.wiki.gg/wiki/Housing , /Endeavors , /Template:Decor_series
31. warcraft.wiki.gg, Holiday — https://warcraft.wiki.gg/wiki/Holiday
32. warcraft.wiki.gg: [32-A] Archaeology, [32-K] Keystone — https://warcraft.wiki.gg/wiki/Archaeology , /Keystone
33. warcraft.wiki.gg: [33-D] Daily quest, [33-W] Weekly quest — https://warcraft.wiki.gg/wiki/Daily_quest , /Weekly_quest
34. warcraft.wiki.gg, Rest — https://warcraft.wiki.gg/wiki/Rest (cites Blizzard's 2005 "resting" page via web.archive.org)
35. warcraft.wiki.gg: [35-M] Midnight proficiency, [35-121] Patch 12.1.0, Patch 12.0.0, [35-A] Akule Riverhorn, [35-P] Perception — https://warcraft.wiki.gg/wiki/Midnight_proficiency , /Patch_12.1.0 , /Patch_12.0.0 , /Akule_Riverhorn , /Perception
36. warcraft.wiki.gg, Fish Feast — https://warcraft.wiki.gg/wiki/Fish_Feast
37. warcraft.wiki.gg, Marcia Chase — https://warcraft.wiki.gg/wiki/Marcia_Chase
38. Blizzard Entertainment, "Azeroth Living: A Look at Housing Rewards" (dated "April 25th"; the year was not captured) — https://worldofwarcraft.blizzard.com/en-us/news/24196547 (LEAD: read through a summarising fetch tool)
39. Matthew Rossi, "What are talents and talent trees in WoW Classic?", Blizzard Watch, 2019-06-19 — https://blizzardwatch.com/2019/06/19/talents-talent-trees-wow-classic/ (LEAD)
40. John Hopson, "Behavioral Game Design", Gamasutra / Game Developer, 2001-04-27 — https://www.gamedeveloper.com/design/behavioral-game-design (LEAD, via fetch summary)
41. J. C. Nunes & X. Drèze, "The Endowed Progress Effect: How Artificial Advancement Increases Effort", *Journal of Consumer Research* 32(4):504–512, 2006 — https://doi.org/10.1086/500480 (LEAD, abstract via fetch summary)
42. Jamie Madigan, "Why Do Achievements, Trophies, and Badges Work?", The Psychology of Games, 2016-07-04 — https://www.psychologyofgames.com/2016/07/why-do-achievements-trophies-and-badges-work/ (LEAD, via fetch summary)
