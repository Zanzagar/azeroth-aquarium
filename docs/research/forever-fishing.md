# Fishing in WoW Forever (1.60.x): mechanics and catch catalog

Date: 2026-12-01 · Status: research

## Summary

- **Core model = Classic, plus additions.** Cap 300. Apprentice and Journeyman come from trainers. Expert comes from the book *Expert Fishing - The Bass and You* (16083), which the client data says needs skill **125** and level 20; the wiki says 150. Artisan comes from the quest *Nat Pagle, Angler Extreme* (6607; skill 225, level 35). Only successful catches give skill-ups, and zone difficulty doesn't speed them up. [1][7][14] V/L
- **Casting** uses the classic rank spells 7620/7731/7732/18248 ("Channeled (30 sec cast)", 10–20 yd). Retail's 131474 isn't in Forever data. The client defines `ERR_FISH_ESCAPED` / `LE_GAME_ERR_FISH_ESCAPED`, and the wiki and Icy Veins describe Classic-style **get-aways**, not retail "low skill = junk". [8][18][1][31] V/L
- **New in Forever:** three camping fishing items: Fish Bowl (skill 20; +8% stats), Fishing Rack (140; "catch uncommon fish" + lures) and Fishing Hut (300; "catch rare fish"). Legacy perks: **Luremaster** (25/50% extra fish while a lure is active), Working Overtime and Dedicated Study. Cooked food gives +3 to +18 Fishing. The **Chef's Knife** (Fishing 275) has "Prepare Fish: use on unique fish". [1][7][8][20] V/L
- **Bloated fish are the Rack's "uncommon fish".** In Forever, 10 of the 12 Bloated fish are **Uncommon + BoP** (they are Common in Classic Era), and several were renamed. The Nov 16 hotfix raised their drop chance from the Rack. [7][11][4] V
- **Not identified anywhere:** the Hut's "rare fish", the Chef's Knife's "unique fish", and the source of *Seasonal Fish Steaks* (a Hut reagent). These are the top capture tasks. [§9]
- **New catches:** *Whimsyfin* (251524; Redridge). **44 named hero coins** (14 copper, 13 silver, 17 gold; all Poor): one is shown fished in the **City of Dalaran**, and QuestieDB marks 30 as fished; the other 14 have no fishing evidence. *Recipe: Draught of Water Walking* (288206). *Camper's Lure* (+60) from Rack/Hut objects. New starter quest *Bottles and Baubles* (99143, Elwynn) rewards *Shiny Silver Coin* (286732: toss it into the water for +30 Fishing for 30 min). [7][10][12][13] V/L
- **New-zone waters (Wowhead Forever samples, LEAD):** Raw Brilliant Smallfish on Zephras Isle; Raw Mithril Head Trout in Riverglades, Shen'dralas and Dalaran; Raw Redgill and Raw Whitescale Salmon on Mount Hyjal; Raw Redgill in Krol'dok Stronghold. One Forever guide's table puts Zephras Isle at 1/25, Riverglades ("along the coast") at 126/225 and Hyjal at 326/425; Shen'dralas isn't listed. [10][30]
- **Extravaganza:** Sundays 2–4 PM region time. The first **50 per ruleset** win (per the wiki); a Nov 13 hotfix "greatly increas[ed]" the number of winners. Prizes: the Arcanite pole, an *Extravagant Extravaganza Coin* (spent at Jang) and the title *Master Angler!* for a week. Jang now sells coin bags and *Message in a Bottle* for Tastyfish. New "Tip the Scales" quests trade a rare fish for a Tastyfish. Tastyfish now stack to **40** (Classic Era: 20); they still expire after 4 h. [1][13][4][7]
- **Absent from Forever:** Mr. Pinchy, Old Ironjaw and Old Crafty (all TBC-era items; missing from both client DB2 tables) [7][23] V. No Darkmoon Faire fish, no fishing Legacy points or achievements, and no fishing journal were found [26] L/I. *Weather-Beaten Journal* (the Find Fish book) has only a stub row, so it is likely not live [7] I.
- **Classic catch tables are LEAD for Forever.** That covers the zone bands (1/25–96, 55/150, 130/225, 205/300, 330/425) and the per-zone fish lists. ATT's Forever DB has a classic-derived catch map with no new zones in it. [33][34][13]
- **Client item classes (build 71139):** raw cooking fish are **7/8**. Alchemy fish and Whimsyfin are 7/11. Deviate Fish, Raw Winter Squid and Large Raw Mightfish are 0/5, and Raw Plated Armorfish is 12/0. Bloated fish and containers are 15/4 or 15/0. Coins and junk are 15/0 Poor. QuestieDB's class fields are **stale** (it has raw fish as 0/0), so don't use them. [7]
- **Quality is a weak rarity signal.** Almost all fishing loot is Common. Uncommon covers Bloated fish, the rare Extravaganza fish, a few fished weapons, The 1 Ring, Essence of Water and pearls. Rare and Epic appear only as rewards. Poor covers the coins and junk. [7]
- **Time and season:** Raw Nightfin Snapper is night-only, Raw Sunscale Salmon day-only, and Raw Winter Squid / Raw Summer Bass are seasonal. Sources disagree on the exact windows. No weather effect was found. [22][13]
- **Detection:** gate on `IsFishingLoot()`, which is in the client and used by Blizzard's LootFrame and by working Forever addons [15][16][18] V. Forever fires **LOOT_READY twice per window (~0.25 s apart)**, so dedupe [15] V. Rack bugs gave "There is no loot" [4] V, and Luremaster can probably put 2+ fish in one window (I), so loot windows ≠ casts.
- **Classify by curated itemID tables first**, then fall back to runtime class/subclass and quality. Read names at runtime, because Forever renamed items (e.g. 13876 "40 Pound Grouper" → "40 Pound Yellowtail"). [§8]

## 1. Evidence key

| Tag | Meaning here |
|---|---|
| **V** VERIFIED | Blizzard post [4]; Forever client tables (DB2 export of build 1.60.1.71139 via wago.tools [7]); ForeverAPI probe dump [18]; working Forever addon **code** [15][16]; a real client capture [19]. |
| **L** LEAD | Wowhead Forever datamine (tooltip/XML/pages [8][9][10]); curated addon **data** (QuestieDB [12], ATT [13], often classic-derived); warcraft.wiki.gg; guide sites [29]–[35]. |
| **I** INFERRED | My reasoning. |

These are the brief's tags, not the repo's `stub-verified` / `client-verified` tiers. Only [19] is a real client capture. The DB2 tables [7] are base files without server hotfixes, which is why open question 5 exists.

Caveats:
- ItemSparse in the wago export lacks rows for some live items (e.g. 285094 Ravaged Fishing Pole, 19808 Rockhide Strongfish, 8350 The 1 Ring, 288206), presumably because they arrive as server hotfixes (I). Only absence from **both** `Item` and `ItemSparse` is treated as strong evidence of absence.
- Wowhead "Fishing Locations" lists reached me through a summarizer, because direct HTML returned 403. Treat their counts as sample sizes and infer nothing from absence.

## 2. Premise check

| Brief premise | Finding |
|---|---|
| wiki pages Patch_1.60, Patch_1.60.1, 1.60.1 hold patch notes | **Wrong.** All three (and /Forever) are `#REDIRECT [[World of Warcraft: Forever]]` [3]. No Forever patch-note page found. |
| Blizzard news 24302093 covers fishing | **No fishing content.** It is the Sept 12 "Carve a New Path…" pre-purchase/BlizzCon recap [5]. |
| Forum "Fishing is a mess" documents fishing problems | **A help thread** (2026-11-20): the OP couldn't cast. Advice: the Fishing button is in the profession UI, not the spellbook; use the Interact key. No blue reply [6]. |
| Mr. Pinchy, Old Ironjaw, Old Crafty are special catches | **Not this era.** Pinchy was added 2.0.3; Ironjaw/Crafty 2.3.0 [23]. All three are absent from Forever client DB2 and from Wowhead Forever [7][8]. V |
| Darkmoon Faire fish | **None.** The Classic-era DMF has no fishing. ATT's Forever DB lists classic DMF quests but none involve fish [13]. Darkmoon Island fishing is a later-expansion feature [21]. I/L |
| Low skill gives junk (implied) | Probably wrong: sources describe Classic **get-aways** below zone skill [1][31] (L, pending capture). "Only junk if under-skilled" is the post-3.1 retail rule [21]. |
| "No addon code exists yet" | **Stale.** The repo gained an addon skeleton plus capture probe at 01:13–01:34 today, and a copy sits in the live AddOns folder (`.../AddOns/AzerothAquarium/`, 01:34). |
| Wowhead may have a Forever DB | **Yes:** tooltip API, `&xml` item records and item pages with "Fishing Locations". Zone Fishing tabs are not readable here (JS-rendered; HTML 403) [8][9][10]. |

## 3. Forever fishing vs Classic Era

### 3.1 Ranks, trainers, skill-ups

| Rank | Range | How (Forever) | Requirement | Evidence |
|---|---|---|---|---|
| Apprentice | 1–75 | Fishing trainer (all starting areas and capitals) | — | wiki [1]; a real capture shows skill line 356, `max = 75` at rank 1 [19] V |
| Journeyman | 75–150 | Trainer, spell 7731, cost 500c | skill 50, level 10 | WhatsTraining `Fishing.lua:5` [14] L (addon data) |
| Expert | 150–225 | Book 16083 from Old Man Heming (NPC 2626), Booty Bay 27.4,77.0 | **skill 125**, level 20 ("allowing a maximum of 225") | DB2 `RequiredSkillRank=125` [7]; tooltip [8]; [14] V. Wiki says 150 [1] (conflict) |
| Artisan | 225–300 | Quest 6607 from Nat Pagle (NPC 12919), Dustwallow 58.6,60.0; breadcrumbs 6608/6609 | skill 225, level 35; four quest fish (§4.8) | wiki [1]; [14]; ATT has spell 18248 at `learnedAt=200` [13] (conflict) |

- Skill-ups are given only on caught fish, and the area's difficulty doesn't affect the rate. Below 25, use a Shiny Bauble to guarantee catches in starter zones [1] L. "You can keep leveling in starter waters up to 300" [31] L.
- Fish "can get away even if you click the bobber in time" in harder waters [31] L. "After achieving the required skill, all catches in that zone will be successful" [1] L.
- **Working Overtime** (spell 1225451): +4/8/12/16/20% skill-up chance. **Dedicated Study** (1225469): +1 to the lowest tradeskill, 23 h cooldown [20][8] L.
- Fishing earns **no Legacy Points**. Legacy tradeskill challenges cover only the six non-gathering primaries [26][32] L.

### 3.2 Casting, bobber, client strings

- Spells 7620/7731/7732/18248 are "Fishing Rank 1–4", "Channeled (30 sec cast)", "10 - 20 yd range" [8] L. Retail 131474 returns "not found" on Wowhead Forever [8].
- Loot the bobber by right-click or the **Interact Key** [1] L. Players find the Fishing button in the profession UI [6] L.
- Globals present in the client (build 70862 dump): `ERR_FISH_ESCAPED`, `ERR_FISH_NOT_HOOKED`, `LE_GAME_ERR_FISH_ESCAPED`, `LE_GAME_ERR_FISH_NOT_HOOKED`, `SPELL_FAILED_FISHING_TOO_LOW`, `SPELL_FAILED_NOT_FISHABLE`, `SPELL_FAILED_NO_FISH`, `PROFESSIONS_FISHING`, `FISHINGTOOLSLOT` [18] V (names only; the probe records no values).
- **Find Fish:** spell 43308 exists in Forever data [8]. Its classic book, *Weather-Beaten Journal* (34109, added 2.3.0 [23]), has an `Item` row but no `ItemSparse` row, and Wowhead Forever says "not found" [7][8], so the book is likely not live (I). Guides still mention Find Fish [31][32]. Acquisition is **unverified**.

### 3.3 New Forever systems: camping, perks, food, knife

| Thing | IDs | Skill | Effect | Source / how obtained |
|---|---|---|---|---|
| Fish Bowl | item 279967; craft 1229745; use 1307245 | 20 | +8% stats for nearby seated players (exclusive with Blessing of Kings); needs a campfire; 1 h shared camp cooldown | Taught by "Camping 101: Fishing" (97904 / 96050 / 97920 / 97932 / 97943 / 97956 / 97967, level 4) [14][12]; reagents: Raw Brilliant Smallfish + Empty Vial [8] V/L |
| Fishing Rack | 279965; craft 1262990; use 1307247 | 140 | "catch uncommon fish for 1 hour, provides Fishing Skill lures" + Bowl buff | Blueprint 273141 drops from Gelihast (NPC 6243, BFD) [12][20]; beta drop rate 0.75% [32] L. Reagents: Simple Wood ×2, Crystal Vial, Raw Mithril Head Trout ×2 [17] |
| Fishing Hut | 279966; craft 1262998; use 1307246 | 300 | "catch rare fish for 1 hour" + lures + Bowl | Blueprint 273119 from Jammal'an the Prophet (NPC 5710, Sunken Temple) [12][20]. Reagents: Simple Wood ×5, Bolt of Runecloth ×2, Seasonal Fish Steaks (273295) ×1 [17] |
| Camper's Lure | 291005 | 50 | +60 Fishing for 5 min; conjured, BoP, Unique(5) | Loot of the Rack/Hut camp objects 612090/612092 [12][8]. The Hut object also gives Shiny Bauble and Nightcrawlers [12] |
| Luremaster | spell 1225455 | — | 25/50% chance of an extra fish while a lure is active | Legacy Professions tree, tier 3 [20][8] |
| Chef's Knife | 273636; spell 1292332 "Prepare Fish" | 275 (level 35) | "Use on unique fish to prepare them in a special way." | Sold by many fishing/cooking vendors, incl. NPC 2626 [12]; DB2 7/11 [7]. **Target fish unknown** |
| Fishing food | (IDs not collected) | — | Loch Frenzy Delight +3 (lvl 5), Fillet of Frenzy +5 (5), Bristle Whisker Catfish +8 (15), Rockscale Cod +12 (25), Filet of Redgill +18 (35), Spinefin Halibut +18 (45) | Forever cooking [1][25] L |

Hotfixes [4] V:
- **Nov 10:** "Fixed a condition mismatch that sometimes caused Fishing Racks to fail to provide lures… We are aware there are other ongoing issues with the Fishing Rack, including… 'There is no loot' errors."
- **Nov 16:** "The Fishing Rack now provides lures for everyone." Also: "Bloated Fish caught from the Fishing Rack effect have had their drop chance increased and their loot tables adjusted accordingly."

### 3.4 Stranglethorn Fishing Extravaganza in Forever

- **Schedule:** Sundays 14:00–16:00 region time. Tastyfish schools exist only during the event; turn-in NPCs stay until 17:00. In Classic and Forever, **only School of Tastyfish (object 180248)** pools hold contest fish [21-SFE] L.
- **Win:** first to turn in 40 *Speckled Tastyfish* (19807) to Riggle Bassbait (NPC 15077), quest *Master Angler* (8193, weekly). In Forever the **first 50 per ruleset** win [1][20] L. Nov 13 hotfix: "greatly increasing the number of players per ruleset who can win… performance issues… additional fixes in the weeks to come" [4] V.
- **Prize:** Arcanite Fishing Pole (19970, +35), one *Extravagant Extravaganza Coin* (274026, Rare BoP) and title 37 "Master Angler!" for the week [13][20] L.
- **Jang (NPC 15078) coin shop**, 1 coin each [13] L/[7] V:
  - Hook of the Master Angler (19979, Rare trinket, frenzy-fish form)
  - Surfer Shoes (276274, walk on water 5 min)
  - Master Angler's Fishing Hat (276272, cosmetic)
  - Empty Fish Bucket (276273, cosmetic off-hand)
  - Bitter Baitling (276275, pet; species 5094, NPC 267842)
- **Jang Tastyfish shop (new):** Handful of Coins 276278 (1 Tastyfish), Small Bag of Coins 276279 (5), Hefty Sack of Coins 276280 (10), *Message in a Bottle* 274974 (20; Uncommon). The bottle may hold rare plans [13][31] L. Jang also still buys Tastyfish in fives (quest 8194).
- **Rare fish:**
  - Keefer's Angelfish (19805), Brownell's Blue Striped Racer (19803), Dezian Queenfish (19806) and Rockhide Strongfish (19808, a 1H mace) come from Tastyfish schools [13].
  - Fishbot 5000 (NPC 15079) gives Lucky Fishing Hat / Anglin' Boots / Eternium Line for them [13].
  - **New "Tip the Scales – <fish>" quests** (97065 / 97066 / 97067; NPC 267806) trade each rare fish for one Speckled Tastyfish [12][13] L.
- **Item data (client):** Tastyfish stack **40** (Classic Era: 20 [11]), 4 h duration, BoP. The three rare fish have `DurationInInventory = 14400` (4 h), which conflicts with the wiki's "do not expire" [7][21-SFE].

### 3.5 Forever-new or changed fishing items (client DB2 [7] unless noted)

| ID | Name | Q | Class | What / source |
|---|---|---|---|---|
| 251524 | Whimsyfin | C | 7/11 | New fish. "Use: Eat me." Redridge (WH-F; "river and smaller lake east of Lake Everstill" [31]). Cooks into Savory Whimsyfin Delight (251525, transform) |
| 286263–286328 | 44 named hero coins (e.g. Muradin Bronzebeard's Silver Coin, Thrall's Gold Coin, A Footman's Copper Coin, Elaadrin Evengale's Silver Coin) | Poor | 15/0 | One coin's Wowhead page says it is fished in **City of Dalaran** [10]. QuestieDB has all 44 and gives 30 of them `objectDrops={35591}` (no object record exists for 35591; read as "fished", I) [12]. The other 14 have no fishing evidence. Sell 1c/3c/4c. The three other rows in this ID range are unrelated quest items |
| 286732 | Shiny Silver Coin | C BoP | 0/8 | "Toss the lucky coin into the water to increase your Fishing Skill by 30 for 30 min." Reward of new quest *Bottles and Baubles* (99143; Elwynn, levels 4–7, quest giver NPC 1651; collect *Shiny Junk* 286209 from *Junk Pile* objects 694785) [8][9][12][13] |
| 288206 | Recipe: Draught of Water Walking | U | 9/6 | QuestieDB source 35591 (read as fished, I) [12]; WH-F U [9] |
| 291005 | Camper's Lure | C | 0/14 | §3.3 |
| 285094 | Ravaged Fishing Pole | C | 2/20 | +15, req Fishing 50, level 20, BoE. Lord Angler (NPC 14236, rare, Tidefury Cove, Dustwallow) [20][12] |
| 259846 | Wide-Brimmed Fishing Hat | U | 4/1 head | +13 Sta / +13 Spi; on use: lure +25 for 10 min (10 min CD); req Fishing 1. **Source unknown** |
| 259890 | Deep-Sea Waders | U | 4/1 feet | Walk on water 1 min (30 min CD). **Source unknown** |
| 268880 | "Secret" Bait | C | 0/8 | +25 for 10 min, conjured, Unique(5). **Source unknown** |
| 286724 | Verdant Sea Turtle | Epic | 15/5 mount | Account-wide, level 60, Journeyman Riding. **Source unknown** (no fishing evidence) |
| 273636 / 273295 | Chef's Knife / Seasonal Fish Steaks | C | 7/11 / 7/8 | §3.3; the Steaks' source is unknown (WowVendor: "prepared from seasonal fish" [32] L) |
| 286152 / 286153 | Plated Armorfish (cooked, 0/5) / its recipe | C | | Recipe drops from object 694054 [12] |
| 244229 / 244230 / 244231 | Angler's Mantle / Strawhat of Frosted Currents / Ensemble: Stillwater Fisher Attire | C | 4/5 (ensemble 0/0) | Fishing-themed cosmetics; **source unknown** |
| 273495 | Enchant Gloves – Fishing | C | 0/6 | +2 Fishing; the formula comes from Hillsbrad murlocs [1] L |
| renamed | 6643 Bloated **Brilliant** Smallfish; 6647 Bloated **Bristle Whisker** Catfish; 8366 Bloated **Mithril Head** Trout; 13891 Bloated **Whitescale** Salmon; 21243 Bloated **Glossy** Mightfish; 13755 **Raw** Winter Squid; 13890 **Raw** Plated Armorfish; 13876–13880 "N Pound **Yellowtail**" (Classic: Grouper) | | | Forever vs Classic names [7][11] V |
| changed | All Bloated fish except 6644/6646 are Uncommon + BoP; trophy-fish sell price = weight in silver (10 Pound Mud Snapper = 10s; 103 Pound = 1g 3s) | | | [7][11] |

### 3.6 New zones' waters

| Zone (area / uiMap) | Levels | Fishing evidence |
|---|---|---|
| Zephras Isle (16593 / 2521), Skyborne start | start zone | Raw Brilliant Smallfish (WH-F sample 46) [10]. Windsong Lake subzone [28]. Camping 101: Fishing variant 97967 at 41.6,44.8 [13]. Guide: 1/25 [30] L |
| Riverglades (16591 / 2548) | 35–45 (zone page) / 33–54 (Forever page) | Raw Mithril Head Trout (40) [10]. "Fresh Wreckage" object 630533 (one spawn) [12]. Guide: 126/225 "along the coast" [30] L |
| Krol'dok Stronghold (Riverglades dungeon) | 40–47 | Raw Redgill listed [10] |
| Shen'dralas (16651 / 2652) | ? | Raw Mithril Head Trout (6) [10]. Not in the guide table [30] |
| Mount Hyjal (616 / 2482) | 55–60 | Raw Redgill (10), Raw Whitescale Salmon (16) [10]. "Broken Fishing Basket" object 654150 ends quest 96561 [12]. Guide: 326/425 [30] L |
| City of Dalaran (Alterac Mountains) | — | 44 hero coins; Raw Mithril Head Trout [10] |

Other Forever fishing-themed objects [12]:
- "Fishing Trap" 694772 (Elwynn; quest item Half-Eaten Fish 286205)
- "Discarded Fishing Toolbox" 665289 (Loch Modan; starts quest 86614 "Silver of the Waves")
- "Strange Debris" 693670 (Durotar)

### 3.7 Checked and not fishing-related

- **Skyborne racials:** Elemental Insight, Read Leyline, Walk on Air (a glide), Wind Blessed, Skysight. None affect fishing [27] L.
- **Legacy rewards:** a toy, companion, tabard and mount. Nothing for fishing [26].
- **Forever companions:** the only fishing-tied one is Bitter Baitling [26].

## 4. Catch catalog

All zone lists here are classic data carried into Forever, so treat them as **LEAD for Forever**. Class/subclass and quality come from client DB2 [7].

### 4.1 Zone skill bands (Classic; min to cast / no get-aways)

| Band | Zones (Classic) |
|---|---|
| 1 / 25 | Dun Morogh, Durotar, Elwynn, Mulgore, Teldrassil, Tirisfal [33] |
| 1 / 75 (WT: 1/96 for both groups [34]) | Barrens, Darkshore, Loch Modan, Silverpine, Westfall, capitals, BFD, Deadmines, WC [33] |
| 55 / 150 | Ashenvale, Duskwood, Hillsbrad, Redridge, Stonetalon, Wetlands |
| 130 / 225 | Alterac Mts, Arathi, Desolace, Dustwallow, STV, Swamp of Sorrows, Thousand Needles, SM |
| 205 / 300 | Azshara, Felwood, Feralas, Hinterlands, Moonglade, Jaguero Isle, Tanaris, Un'Goro, WPL, Maraudon, Sunken Temple |
| 330 / 425 | Azshara (Bay of Storms), Burning Steppes, Deadwind Pass, EPL, Feralas (Jademir Lake), Silithus, Winterspring, Scholomance, Stratholme, ZG [34] |

The Forever guide [30] gives 1/25 (all tier-1 zones plus Zephras Isle), 51/150, 126/225 (adds "Riverglades (along the coast)"), 201/300 and 326/425 (adds Hyjal). That is a 99-point offset. All three sources are LEAD.

### 4.2 Fish (open water and schools)

Zones come from ATT's Forever DB [13] (`maps_disp`); "+WH-F" marks extra zones from Wowhead Forever samples [10].

Water type is sourced only for some rows:
- Coastal: Slitherskin [30]; Oily Blackmouth, Firefin, Stonescale Eel [31]
- Inland: Mud Snapper, Catfish, Mithril Head Trout, Redgill [30]; Nightfin and Sunscale [22][13]
- Open sea: Winter Squid / Summer Bass [13]

Every other "coastal/inland" label is INFERRED from Classic convention.

| ID | Forever name | Cls | Water / zones |
|---|---|---|---|
| 6291 | Raw Brilliant Smallfish | 7/8 | Inland starter: Elwynn, Dun Morogh, Tirisfal, Mulgore. +WH-F Zephras Isle, cities, Durotar, Teldrassil, Darkshore… |
| 6303 | Raw Slitherskin Mackerel | 7/8 | Coastal starter: Durotar, Teldrassil |
| 6289 | Raw Longjaw Mud Snapper | 7/8 | Inland cities: Stormwind, Orgrimmar, Thunder Bluff, Darnassus |
| 6361 | Raw Rainbow Fin Albacore | 7/8 | Coastal 10–25: Barrens, Silverpine, Hillsbrad, Westfall, Wetlands, Darkshore, Ashenvale |
| 6317 | Raw Loch Frenzy | 7/8 | Loch Modan |
| 6308 | Raw Bristle Whisker Catfish | 7/8 | Inland: Duskwood, Redridge, Ashenvale, Stonetalon |
| 21071 | Raw Sagefish | 7/8 | (Lesser) Sagefish School: Silverpine, Hillsbrad, Loch Modan, Ashenvale, Stonetalon |
| 251524 | Whimsyfin (new) | 7/11 | Redridge |
| 6522 | Deviate Fish | 0/5 | School of Deviate Fish, Barrens oases |
| 6362 | Raw Rockscale Cod | 7/8 | Coastal: Swamp of Sorrows, Dustwallow |
| 8365 | Raw Mithril Head Trout | 7/8 | Inland: Arathi, Thousand Needles. +WH-F **Riverglades, Shen'dralas, Dalaran**, Alterac, STV, WPL, Dustwallow, Desolace… |
| 21153 | Raw Greater Sagefish | 7/8 | Greater Sagefish School: Alterac, STV |
| 4603 | Raw Spotted Yellowtail | 7/8 | Coastal: Hinterlands, Swamp, Tanaris |
| 13754 | Raw Glossy Mightfish | 7/8 | Coastal: Hinterlands, Feralas, Tanaris, Azshara (+STV) |
| 13758 | Raw Redgill | 7/8 | Inland: WPL, Felwood, Un'Goro, Moonglade. +WH-F **Mount Hyjal, Krol'dok**, Feralas, Hinterlands, Azshara, EPL, Winterspring |
| 13759 | Raw Nightfin Snapper | 7/8 | Inland, **night**: WPL, EPL, Deadwind, Feralas, Felwood, Un'Goro, Moonglade, Winterspring |
| 13760 | Raw Sunscale Salmon | 7/8 | Inland, **day**: Feralas (Verdantis River), Moonglade, Winterspring, Plaguelands [22] |
| 13756 / 13755 | Raw Summer Bass / Raw Winter Squid | 7/8 / 0/5 | Coastal, **seasonal** (§7) |
| 13889 | Raw Whitescale Salmon | 7/8 | 425-band inland: EPL, Deadwind, Silithus, Winterspring. +WH-F **Mount Hyjal**, Feralas |
| 13888 / 13893 | Darkclaw Lobster / Large Raw Mightfish | 7/8 / 0/5 | Azshara (Bay of Storms). +WH-F EPL for 13893 |
| 13890 | Raw Plated Armorfish | **12/0** | EPL, Winterspring, Jademir Lake [31]; more at night [22] |
| 13422 | Stonescale Eel | 7/11 | Stonescale Eel Swarm: Hinterlands, STV, Feralas, Tanaris, Azshara |
| 13757 | Lightning Eel | 7/11 | EPL, Burning Steppes, Deadwind, Winterspring; more by day [22] |
| 6358 / 6359 | Oily Blackmouth / Firefin Snapper | 7/11 | Their schools, 17 coastal zones (Barrens…Azshara) |
| 8959 | Raw Spinefin Halibut | 7/8 | QuestieDB: mob drops; "higher-level waters" [32] L. Cooks to +18 Fishing food |
| 7070 / 7079 / 7080 | Elemental Water / Globe of Water / Essence of Water (U) | 7/10 | Patch of Elemental Water, Azshara [24] |
| 3820; 20709 / 21114 / 21151 | Stranglekelp; Rumsey Rum Light / Dark / Black Label | 7/9; 0/5 | Debris and wreckage pools [24] |
| 5523 / 5524 / 7973 | Small Barnacled / Thick-shelled / Big-mouth Clam | 7/11 | Clams (Big-mouth gives pearls and Zesty Clam Meat 7974) |

### 4.3 Pools and nodes

Names are given with each source where they differ.

| Object | Name | Main contents | Zones (ATT [13]) |
|---|---|---|---|
| 180655 | Floating Debris | Tightly Sealed Trunk 60%, Rumsey Rum Light 20%, Stranglekelp 20% [24] | Barrens, Silverpine, Duskwood, Redridge, Westfall, Darkshore |
| 180662 | Schooner Wreckage | Watertight Trunk | Hillsbrad, Wetlands, Ashenvale, Stonetalon |
| 180685 | "Floating Wreckage" (QuestieDB) / "Waterlogged Wreckage" (ATT `LocalizationDB.lua:2602`) | Iron Bound Trunk | STV, Tanaris |
| 180751 | Floating Wreckage | Mithril Bound Trunk; trunks, bloated fish, Stranglekelp, rum [24] | Blasted Lands, EPL, Swamp, Tanaris |
| 180901 | Bloodsail Wreckage | Iron Bound Trunk | STV |
| 180682 (also 180582) / 180683 | Oily Blackmouth / Firefin Snapper School | Their fish, plus Iron Bound Trunk | 16–17 coastal zones |
| 180656 / 180663 / 180684 | Lesser / Sagefish / Greater Sagefish School | Raw (Greater) Sagefish | 180684: Alterac, STV |
| 180658 | School of Deviate Fish | Deviate Fish, Tightly Sealed Trunk | Barrens |
| 180712 | Stonescale Eel Swarm | Stonescale Eel, Mithril Bound Trunk | Hinterlands, STV, Feralas, Tanaris, Azshara |
| 180753 | Patch of Elemental Water | Elemental / Globe / Essence of Water | Azshara |
| 180661 | Oil Spill | Oil Covered Fish (6458), Firefin Snapper [24] | inland lakes |
| 180248 | School of Tastyfish | Event fish (§3.4) | STV, Sundays only |
| 180369 | Muddy Churning Waters | Zulian Mudskunk (ZG; Gahz'ranka) [24] | Forever status unknown |

Pool names: ATT `LocalizationDB.lua:2592-2612`; QuestieDB objects [12].

### 4.4 Bloated fish (openable "uncommon fish"; all 15/4, stack 1)

| ID | Forever name | Q / bind | Contents (QuestieDB / ATT / wiki) |
|---|---|---|---|
| 6643 | Bloated Brilliant Smallfish | U BoP | Tigerseye, Malachite |
| 6644 | Bloated Mackerel | C | — |
| 6645 | Bloated Mud Snapper | U BoP | Tigerseye, Shadowgem, Moss Agate, Malachite |
| 6646 | Bloated Albacore | C | — |
| 6647 | Bloated Bristle Whisker Catfish | U BoP | Moss Agate, Shadowgem, Jade, Lesser Moonstone |
| 8366 | Bloated Mithril Head Trout | U BoP | Jade, Lesser Moonstone, Citrine, Aquamarine |
| 21162 / 21163 | Bloated Oily Blackmouth / Firefin Snapper | U BoP | — |
| 21164 | Bloated Rockscale Cod | U BoP | Aquamarine, Citrine, Jade, Lesser Moonstone |
| 13881 | Bloated Redgill | U BoP | Entwined Opaline Talisman, Fairy's Embrace, Aquamarine, Citrine |
| 13891 / 21243 | Bloated Whitescale Salmon / Glossy Mightfish | U BoP | — |

Each Bloated fish parallels a raw species (I). Contents shown are classic data, and the Nov 16 hotfix "adjusted" them, so they need re-capture.

### 4.5 Treasure containers (all Common; 15/0 or 15/4; "Right Click to Open" or "Locked")

| ID | Name | Cls | ilvl | Notes |
|---|---|---|---|---|
| 6356 | Battered Chest | 15/0 | 8 | Worn/patchwork gear, Light Leather, linen |
| 20708 | Tightly Sealed Trunk | 15/0 | 15 | Floating Debris / Deviate school; gems, bags, potions, cloth |
| 6351 / 6353 | Dented Crate / Small Chest | 15/4 / 15/0 | 15 | |
| 6354 / 6355 / 13875 / 13918 | Small / Sturdy / Ironbound / Reinforced **Locked** Chest | 15/0 | 20 / 30 / 45 / 55 | Need lockpicking or a key (I) |
| 21113 | Watertight Trunk | 15/0 | 25 | Schooner Wreckage |
| 6352 / 6357 / 13874 | Waterlogged / Sealed / Heavy Crate | 15/4 | 25 / 35 / 45 | Engineering parts. Waterlogged has *Damp Diary Page* and *Hammer of the Vesper* |
| 21150 | Iron Bound Trunk | 15/0 | 35 | 18 zones; now includes SoD patterns (217249, 217254, 217262, 217264) [12] |
| 21228 | Mithril Bound Trunk | 15/0 | 45 | Floating Wreckage, Eel Swarm |
| 6307 | Message in a Bottle | 15/0 | | Scrolls, recipes, three *Damp Diary Pages* (6304 / 6305 / 6306) |

Duplicate names: 274974 is the *Jang* Message in a Bottle (U, BoP, 15/4), and 238985 "Heavy Crate" is a quest item (12/0). **Key everything by ID.**

### 4.6 Trophy "N Pound" fish (15/0, Common, sell = weight in silver)

Many of these are **holdable off-hands** (invType 23) and are appearance sources in ATT [13].

| Species | IDs (weights) | Off-hand? |
|---|---|---|
| Mud Snapper | 6292 / 6294 / 6295 (10 / 12 / 15 lb) | yes |
| Catfish | 6309 / 6310 / 6311 / 6363 / 6364 (17 / 19 / 22 / 26 / 32) | yes |
| Salmon | 13901–13906 (15 / 18 / 22 / 25 / 29 / 32) | yes |
| Redgill | 13885 / 13886 / 13882 / 13883 / 13884 / 13887 (34 / 37 / 42 / 45 / 49 / 52) | yes |
| Yellowtail (Classic "Grouper") | 13876–13880 (40 / 47 / 53 / 59 / 68) | no |
| Lobster | 13907–13913 (7 / 9 / 12 / 15 / 19 / 21 / 22) | no |
| Mightfish | 13914–13917 (70 / 85 / 92 / 103) | yes |

Which waters drop each weight is not sourced. Pairing them with the same-named raw fish is INFERRED.

### 4.7 Junk and oddities

| ID | Name | Q | Cls | Note |
|---|---|---|---|---|
| 286263–286328 | 44 named hero coins | Poor | 15/0 | §3.5; a natural collection set |
| 6301 / 6455 | Old Teamster's Skull / Old Wagonwheel | Poor | 15/0 | Classic junk; in the wiki's "Fished items" category [38] |
| 6651 | Broken Wine Bottle | C | 2/4 | 1H mace; in [38] |
| 6360 | Steelscale Crushfish | U | 2/4 | Hillsbrad, Wetlands, Ashenvale [13]; in [38] |
| 19808 | Rockhide Strongfish | U | 2/4 | Tastyfish schools [13] |
| 8350 | The 1 Ring | U | 4/0 ring | "fish this out of the lava in Ironforge" [13] |
| "Waterlogged" items | 4433 Waterlogged Envelope (12/0 BoP; no fishing source found); 6352 Waterlogged Crate (container, §4.5); 247813 / 247817 / 247818 Waterlogged Saw / Axe / Toolbox (quest items from objects 562103 / 562105 / 562106) | — | — | **No Poor-quality "Waterlogged" junk exists** in the client data [7][12] |

- Beyond Old Teamster's Skull, Old Wagonwheel and the coins, no other Classic-era Poor fishing junk was found.
- Later-expansion junk (Old Boot, Tangled Fishing Line, Torn Caster's Net, etc.) is absent from the Forever client tables [7].
- Sickly Looking Fish (6299, 0/5) has no fishing evidence: it is not in [38], and its tooltip shows only a mob drop (I).

### 4.8 Quest and event fish

| ID | Name | Cls | Where |
|---|---|---|---|
| 16967 | Feralas Ahi | 15/0, off-hand | Feralas 63.5,53.6 (ATT objective coords [13]; Questie marker 400006); needs 300 + lures [30] L |
| 16970 | Misty Reed Mahi Mahi | 12/0 | Swamp of Sorrows 94.1,39.7 [13] (marker 400007) |
| 16968 | Sar'theris Striker | 12/0 | Desolace 26.0,80.1 / 36.2,32.9 [13] (marker 400008) |
| 16969 | Savage Coast Blue Sailfin | 12/0 | STV 26.3,67.8 [13] (marker 400009) |
| 19807 / 19803 / 19805 / 19806 | Tastyfish + three rare fish | 15/4; 15/0 | §3.4 |
| 6717 / 6718; 1467; 19975; 286205 | Gaffer Jack / Electropeller (quests 1579 / 1580); Spotted Sunfish; Zulian Mudskunk; Half-Eaten Fish | 12/0 | Quest items |

Markers 400006–400009 are Questie-synthetic "Fishing Location" objects, not game object IDs (I).

## 5. Quality and class distribution (client DB2 [7])

| Category | Class/sub (`GetItemInfoInstant`) | Quality |
|---|---|---|
| Raw cooking fish | 7/8 (Tradegoods/"Meat") | Common |
| Edible-food fish: Deviate, Raw Winter Squid, Large Raw Mightfish | 0/5 | Common |
| Alchemy fish + Whimsyfin; clams | 7/11 | Common |
| Raw Plated Armorfish; Nat Pagle fish (exc. Ahi); quest catches | 12/0 | Common |
| Water reagents | 7/10 | C (Essence U) |
| Stranglekelp | 7/9 | C |
| Rumsey Rum | 0/5 | C |
| Bloated fish | 15/4 | **U BoP** (6644, 6646 C) |
| Treasure containers | 15/0 or 15/4 | C (274974 U) |
| Trophy N Pound fish | 15/0 (invType 0 or 23) | C |
| Coins, skull, wagonwheel | 15/0 | **Poor** |
| Extravaganza: Tastyfish / rare fish | 15/4 / 15/0 | C / U |
| Fished weapons / ring / recipe | 2/4, 4/0, 9/6 | C–U |
| Rewards only | poles 2/20 (Arcanite R), Jang items (R), coin 15/4 (R), Verdant Sea Turtle 15/5 (Epic) | — |

The enum names are verified in game: ItemClass 0 Consumable, 2 Weapon, 4 Armor, 5 Reagent, 7 Tradegoods, 9 Recipe, 12 Questitem, 15 Miscellaneous; Misc subclass 0 Junk, 4 Other [18].

Wowhead's `&xml` uses negative pseudo-subclasses for some categories (e.g. "-5 Off-hand Frills", "-3 temp enhancements"). The client values are the ones above [9][7].

## 6. Fishing gear (client DB2 [7]; sources [1][13][20])

| ID | Item | +Fishing | Req skill | Q | Source |
|---|---|---|---|---|---|
| 6256 | Fishing Pole | 0 | — | C | Vendor |
| 12225 | Blump Family Fishing Pole | 3 | 1 | C BoP | Alliance quest, Darkshore |
| 6365 | Strong Fishing Pole | 5 | 10 | C | Vendor |
| 285094 | Ravaged Fishing Pole (new) | 15 | 50 | C BoE | Lord Angler |
| 6367 | Big Iron Fishing Pole | 20 | 100 | C | Shellfish Trap, Desolace (quest 5421 period) |
| 19022 | Nat Pagle's Extreme Angler FC-5000 | 25 | 100 | U BoP | Horde quest, Hinterlands |
| 19970 | Arcanite Fishing Pole | 35 | 300 | R BoP | Master Angler |
| 6366 | Darkwood Fishing Pole | — | — | — | `Item` stub only; not on Wowhead Forever: **likely not live** (I) |
| 276203 | Primitive Fishing Pole | — | — | R | Actually a **polearm** (2/6) |
| 6529 / 6530 / 6811 | Shiny Bauble / Nightcrawlers / Aquadynamic Fish Lens | 25 / 50 / 50 (10 min) | — / 50 / 50 | C | Vendors |
| 6532 / 7307 / 6533 | Bright Baubles / Flesh Eating Worm / Aquadynamic Fish Attractor | 75 / 75 / 100 (Attractor 5 min) | 100 | C | Vendors / drop |
| 291005 / 268880 | Camper's Lure / "Secret" Bait | 60 (5 min) / 25 | 50 / — | C | Rack/Hut / unknown |
| 7996 / 19972 | Worn Fishing Hat / Lucky Fishing Hat | 5 | 1 | C / U | ? / Keefer's Angelfish |
| 259846 | Wide-Brimmed Fishing Hat | lure +25 on use | 1 | U | unknown |
| 19969 | Nat Pagle's Extreme Anglin' Boots | 5 | 1 | U | Brownell's Racer |
| 19971 | High Test Eternium Fishing Line | +5 to pole | 150 | U | Dezian Queenfish |
| 273495 | Enchant Gloves – Fishing | 2 | — | C | Hillsbrad murlocs (formula) |
| 259890 / 276274 / 19979 | Deep-Sea Waders / Surfer Shoes / Hook of the Master Angler | utility | — | U / R / R | unknown / coin / coin |

## 7. Time of day, season, weather

| Fish | Rule | Sources (conflicting) |
|---|---|---|
| Raw Nightfin Snapper | Night only | Wiki item page: 18:00–06:00 server [22]. Wiki Fishing page: 18:00–00:00 [21]. ATT: "18:00/6pm to 12:00/12pm" (garbled) [13] |
| Raw Sunscale Salmon | Day only | ATT: 06:00–21:00 [13]; Fishing page: 06:00–12:00 [21] |
| Raw Winter Squid | Seasonal | ATT: 23 Sep – 20 Mar, coastal Azshara / Tanaris / Hinterlands / Feralas / STV [13]. Wiki: winter from 23 Sep, best 12:00–18:00, zones Blasted Lands / Swamp / Badlands / EPL / Tanaris / 1K Needles [22] |
| Raw Summer Bass | Seasonal | ATT: 20 Mar – 22 Sep, same five zones [13]; wiki: summer [22] |
| Plated Armorfish / Lightning Eel | Night / day *preference* | [22] |

- **Weather:** no source mentions a weather effect on catches. Not found.
- The Hut reagent *Seasonal Fish Steaks* hints that seasons matter in Forever (I).
- Runtime has `GetGameTime` (server time) and `C_DateAndTime.GetCurrentCalendarTime` (both verified in the API [18]).

## 8. Recommendation: classifying a catch

**Capture pipeline.** The functions are present in the client; the exact return values are unverified for Forever:

1. On `LOOT_READY`, continue only if `IsFishingLoot()` is true. Blizzard's own LootFrame uses it [18]; so do Farscribe [15] and Curator [16].
2. **Dedupe** the second `LOOT_READY`, which arrives about 0.25 s later. Farscribe treats a window as new after 2 s; Curator uses a 1 s guard [15][16].
3. For each slot, record `GetLootSlotType` (Enum.LootSlotType 1 item, 2 money, 3 currency [18]), `GetLootSlotLink` → itemID, and `GetLootSlotInfo` → quantity, quality, isQuestItem. The mainline order is assumed and must be confirmed by the probe.
4. Confirm receipt on `CHAT_MSG_LOOT` (Farscribe's pattern [15]) before committing a catch. This covers full bags and Luremaster's extra fish.
5. Stamp each catch with zone/subzone (`C_Map.GetBestMapForUnit`, `GetZoneText`, `GetSubZoneText`), server time, and the active Rack/Hut buff (the aura ID is still to be captured).

**Category resolution.**

1. Look up the **curated itemID table** first.
2. If the ID isn't there, fall back on `C_Item.GetItemInfoInstant` class/subclass:
   - 7/8 or 0/5 → fish
   - 7/11 → fish or reagent (needs review)
   - 15/4 with "openable" → treasure or bloated
   - 15/0 with quality 0 → junk
   - 12 → quest
   - 2 or 4 → gear
   - 9 → recipe
3. Log every unknown ID with its zone and time for curation. Do **not** derive tank rarity from item quality.

| Data | Runtime | Curated table |
|---|---|---|
| Is-fishing, itemID, quantity, quality, icon, name | ✔ (names must be runtime: Forever renamed IDs) | — |
| Class/subclass | ✔ `GetItemInfoInstant` | Overrides for odd cases (13890 = 12/0, 16967 = 15/0) |
| Zone, subzone, time, date | ✔ | Zone bands, time/season rules (§4.1, §7) |
| Category (fish / bloated / trophy / treasure / coin / junk / quest / event / gear / reagent) | partial | ✔ itemID sets (§4) |
| Species grouping (trophy weight → species; Bloated → parent; coin metal) | — | ✔ |
| Pool-only, Rack/Hut-only, event-only, night/season flags | — | ✔ (from captures) |
| Get-aways | `UI_ERROR_MESSAGE` vs `LE_GAME_ERR_FISH_ESCAPED` (to confirm) | — |

Two ideas adopted from the competitor [37]: a separate "plant/reagent" category (e.g. Stranglekelp), and a table that grows from IDs actually observed in fishing loot.

## 9. Open questions (fields for the existing capture probe) and not found

**Capture next:**

1. Which item IDs drop with the Fishing **Hut** buff ("rare fish")? Which with the **Rack** buff, and at what rates?
2. Which items accept the Chef's Knife (spell 1292332), and what do they produce? Is it Seasonal Fish Steaks?
3. Does `GetLootSourceInfo` identify a pool GUID for fishing loot (pool vs open water)? Farscribe skips it for fishing [15].
4. Does `LE_GAME_ERR_FISH_ESCAPED` fire below zone skill (confirming get-aways), and does under-skilled fishing ever give Poor junk?
5. `GetLootSlotInfo` return order, plus `C_Item.GetItemInfoInstant` class/subclass for a few catches. These cross-check the DB2 table.
6. Rack/Hut/Luremaster aura IDs; whether Find Fish (43308) is learnable; zone skill for the new zones.

**Not found (and what I tried):**

| Item | What I tried |
|---|---|
| Hut rare-fish and knife "unique fish" IDs | wiki, four Forever guides, Wowhead Forever item pages, ATT, QuestieDB, ProfPlanner, AtlasLoot, and a client DB2 name scan of IDs ≥ 200000. Then Wowhead lookups of 62 **nameless** DB2 rows in classes 7/8, 7/11, 0/5, 15/4 and 0/8 (found only Shiny Silver Coin). Rows served purely by hotfix are invisible to this scan |
| Sources of Seasonal Fish Steaks, Wide-Brimmed Fishing Hat, Deep-Sea Waders, "Secret" Bait, Verdant Sea Turtle, Stillwater Fisher Attire | Wowhead Forever pages (no source sections), addon DBs, web search |
| Forever per-zone catch percentages | Wowhead zone tabs: JS-rendered, raw HTML 403 |
| Forever patch notes | Wiki redirects; Blizzard news has no fishing content |
| Weather effects | No source |
| Angler's Field Guide / Fishbringer Reloaded data | No public repo found. Fishbringer says Forever uses "the Vanilla database, not fully tested" [35] |
| Fishing-food item IDs | Not collected |

## Sources

1. warcraft.wiki.gg, "Forever fishing techniques" — https://warcraft.wiki.gg/wiki/Forever_fishing_techniques (raw copy `/home/corey/.cache/azeroth-aquarium-scratch/forever-fishing/wiki/Forever_fishing_techniques.raw.txt:9-117`)
2. warcraft.wiki.gg, "World of Warcraft: Forever" — https://warcraft.wiki.gg/wiki/World_of_Warcraft:_Forever (zones, tradeskills, Legacy, Skyborne racials)
3. Redirect-only pages — https://warcraft.wiki.gg/wiki/Patch_1.60 , https://warcraft.wiki.gg/wiki/Patch_1.60.1 , https://warcraft.wiki.gg/wiki/1.60.1 , https://warcraft.wiki.gg/wiki/Forever (fetched `?action=raw`, 2026-12-01)
4. Blizzard forums, Kaivax, "WoW: Forever Hotfixes" (cumulative, to Nov 25) — https://us.forums.blizzard.com/en/wow/t/2403040 (text `/home/corey/.cache/azeroth-aquarium-scratch/forever-fishing/blizz/hotfix_us.txt:747-754` (Nov 16), `:1072-1081` (Nov 13), `:1448-1457` (Nov 10))
5. Blizzard news, "Carve a New Path with World of Warcraft: Forever" — https://worldofwarcraft.blizzard.com/en-us/news/24302093
6. Blizzard forums, "Fishing is a mess" (2026-11-20) — https://us.forums.blizzard.com/en/wow/t/fishing-is-a-mess/2423443
7. Forever client DB2, build 1.60.1.71139 via wago.tools — https://wago.tools/db2/Item/csv?build=1.60.1.71139 , https://wago.tools/db2/ItemSparse/csv?build=1.60.1.71139 ; build list https://wago.tools/api/builds . Local: `/home/corey/.cache/azeroth-aquarium-scratch/forever-fishing/wago/` + query script `client_items.py`
8. Wowhead Forever tooltip API — `https://nether.wowhead.com/forever/tooltip/item/<id>` and `/spell/<id>` (summary `/home/corey/.cache/azeroth-aquarium-scratch/forever-fishing/wowhead/forever_summary.tsv`)
9. Wowhead Forever XML — `https://www.wowhead.com/forever/item=<id>&xml` (summary `/home/corey/.cache/azeroth-aquarium-scratch/forever-fishing/wowhead_xml/forever_xml_summary.tsv`)
10. Wowhead Forever item pages (via WebFetch, "Fishing Locations") — https://www.wowhead.com/forever/item=6291 , =8365 , =13758 , =13889 , =13754 , =13893 , =251524 , =286263
11. Wowhead Classic tooltip API (comparison) — `https://nether.wowhead.com/classic/tooltip/item/<id>`
12. QuestieDB (Forever, v1.1.7) — `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/QuestieDB/QuestieDB_Forever.toc` (e.g. `:103926` Whimsyfin, `:111812` coin, `:90373` Feralas Ahi, `:33268` quest 97065, `:33876` quest 97904, `:126649` obj 630533, `:126857` obj 654150, `:127554` obj 694772); schema `src/meta/itemMeta.lua`; decoded with `/home/corey/.cache/azeroth-aquarium-scratch/forever-fishing/decode_questiedb.py`
13. AllTheThings, Forever ("Camelot") DB — `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/AllTheThings/db/Camelot/Categories/Craftables.lua:5` (fishing block), `Categories/Holidays.lua:5` (Extravaganza, seasonal fish), `Categories/Zones.lua:5` (trainers, quests), `LocalizationDB.lua:2592-2612` (pool names)
14. WhatsTraining — `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/WhatsTraining/Crafting/Recipes/Camelot/Fishing.lua:4-9`
15. Farscribe — `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/Farscribe/Loot.lua:19,129-134`
16. Curator — `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/Curator/Quests.lua:2057-2068`
17. AtlasLootContinued — `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/AtlasLootContinued/Data/Profession.lua:5162,5164`
18. ForeverAPI @ d7ba56e — `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/docs/globals-undocumented.md:986` (IsFishingLoot in LootFrame), `docs/enums.md:955` and `docs/api.json` (enums, functions), `dumps/1.60.1.70862/20261108-200900.json.gz` → `globals.ERR_FISH_ESCAPED` etc.
19. Farscribe SavedVariables capture — `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/WTF/Account/<account>/SavedVariables/Farscribe.lua:12222-12225`
20. warcraft.wiki.gg item/NPC/perk pages — https://warcraft.wiki.gg/wiki/Fishing_Rack , /Fishing_Hut , /Fish_Bowl , /Ravaged_Fishing_Pole , /Lord_Angler , /Luremaster , /Working_Overtime_(legacy_talent) , /Dedicated_Study , /Extravagant_Extravaganza_Coin , /Master_Angler , /Bitter_Baitling , /Surfer_Shoes
21. warcraft.wiki.gg, "Fishing" — https://warcraft.wiki.gg/wiki/Fishing ; [21-SFE] "Stranglethorn Fishing Extravaganza" — https://warcraft.wiki.gg/wiki/Stranglethorn_Fishing_Extravaganza
22. warcraft.wiki.gg fish pages — https://warcraft.wiki.gg/wiki/Raw_Nightfin_Snapper , /Raw_Sunscale_Salmon , /Winter_Squid , /Raw_Summer_Bass , /Plated_Armorfish
23. warcraft.wiki.gg — https://warcraft.wiki.gg/wiki/Mr._Pinchy , /Old_Ironjaw , /Old_Crafty , /Weather-Beaten_Journal , /Find_Fish
24. warcraft.wiki.gg pools — https://warcraft.wiki.gg/wiki/Floating_Wreckage , /Floating_Debris , /Oil_Spill , /Patch_of_Elemental_Water , /Muddy_Churning_Waters
25. warcraft.wiki.gg, "Forever cooking recipes" — https://warcraft.wiki.gg/wiki/Forever_cooking_recipes
26. warcraft.wiki.gg — https://warcraft.wiki.gg/wiki/Legacy_System , /Legacy_Challenges , /Camping , /Forever_companions , /Forever_toys
27. warcraft.wiki.gg Skyborne racials — https://warcraft.wiki.gg/wiki/Walk_on_Air , /Wind_Blessed , /Elemental_Insight , /Read_Leyline , /Skysight
28. warcraft.wiki.gg zones — https://warcraft.wiki.gg/wiki/Riverglades , /Zephras_Isle , /Shen'dralas , /Mount_Hyjal_(Forever) , /Darkmoon_Faire
29. Warcraft Tavern, "Fishing Overview: Equipment, Lures & Bonuses" (Forever) — https://www.warcrafttavern.com/forever/guides/fishing/ (LEAD)
30. Warcraft Tavern, "Fishing Leveling Guide (1-300)" (Forever) — https://www.warcrafttavern.com/forever/guides/fishing-leveling/ (LEAD)
31. Icy Veins, "WoW: Forever Fishing Guide" (Abide, updated 2026-11-03) — https://www.icy-veins.com/wow-forever/fishing (LEAD)
32. WowVendor, "WoW Forever Fishing guide" (2026-10-19, beta) — https://wowvendor.com/media/wow-forever/fishing-guide/ (LEAD)
33. Blizzard Watch, "Fishing in WoW Classic" (2019-09-16) — https://blizzardwatch.com/2019/09/16/wow-classic-fishing-guide/ (LEAD for Forever)
34. Warcraft Tavern, "WoW Classic Fishing Guide 1-300" — https://warcrafttavern.com/wow-classic/guides/fishing-1-300 (LEAD)
35. CurseForge — https://www.curseforge.com/wow/addons/anglers-field-guide , https://www.curseforge.com/wow/addons/paldas-fishbringer-reloaded (LEAD; data provenance)
36. Wowhead Forever hub — https://www.wowhead.com/forever (confirms a Forever section exists)
37. Vibe – Fishing Aquarium (ideas only, no license) — `/home/corey/.cache/azeroth-aquarium-scratch/refs/VibeAquarium/Core/VibeFishin.lua:862-874`
38. warcraft.wiki.gg, "Category:Fished items" (via MediaWiki API, two pages) — https://warcraft.wiki.gg/wiki/Category:Fished_items
