# Instances and bosses: Forever's aquatic dungeons, raids and rares

Date: 2026-12-01 · Status: research

## Summary

- **Forever's launch instance list is settled.** It has 9 new dungeons (maps 2959, 2970, 2974, 2994, 2998, 2999, 3001, 3039 and 3065; LFG IDs 3267-3275) and 19 returning classic dungeon maps. Three raids open on 9 Dec 2026: Onyxia's Lair (40 players) returns, and Barrow Deeps (10, eight bosses) and Hyjal Summit (20, 13 bosses) are new. Zul'Gurub, Molten Core, Blackwing Lair, both Ahn'Qiraj raids and Naxxramas keep their client rows, but none is announced. [V client rows, V Blizzard, L wiki] §2
- **Encounter IDs are now known.** DungeonEncounter for build 71139 has 376 rows. Appendix A lists every live instance's IDs, and `IB/work/encounter_join.tsv` joins 347 of them to a creature ID. This closes the ID half of README gap 8 and GDD probe P13. Creature IDs stay LEAD, because this build has no usable Creature table and no Journal tables. [V/L] §1
- **The Drowned City (map 2970) is the flagship.** Blizzard: "Ancient troll ruins once lost beneath the waves have risen from the ocean". Naga roam it, a pirate ship lies wrecked nearby, and you dive to find the entrance. Its bosses are encounters 3474-3479 and 3511. Var'Taka's body is a naga lord (`nagalord2.m2`), Primeval Elemental fights in an underwater chamber, and Min'loth the Serpent has a troll phase and a serpent phase. [V/L] §3.1
- **Its named non-bosses use Forever-only bodies that the GDD already picked.** Curator assigns Zin'aka (263742) the toothless shark 143835 (the GDD's Lurker), the rare Gill (264177) the gilgoblin 144023, and the rare Umbra (264172) a new murloc model (144022). None of them has an encounter row. [L/V] §3.2
- **Alcaz Prison's Tidemistress Ca'zass (encounter 3410) is a naga siren.** DBM and Curator both give her display 4973, a Classic-era siren skin that the GDD's visitor pool also uses. Strashaz naga and a water elemental surround her. Excavation Site: Wetlands adds the albino-crocolisk boss Saltspine (3480) and sea-turtle trash. [V/L] §3.1
- **The classic aquatic bosses keep their IDs in Forever.** They are Blackfathom's whole set 2910-2916 (turtle, siren, murloc, threshadon, hydra), Kresh (587) and Mutanus (592), Cookie (2746), Rotgrip (428), Gahz'rilla (594), Hydromancer Velratha (593) and Hydrospawn (344). DBM marks 2910-2916 "is Forever", but leaves its own Sunken Temple IDs at "TODO: Verify". [V rows; L which set fires] §3.1
- **Forever already ties dungeon loot to fishing.** Gelihast drops Blueprint: Fishing Rack (273141), and Jammal'an drops Blueprint: Fishing Hut (273119) on one unconfirmed report. Cookie drops Blueprint: Cookie's Feast (273102) and Skum drops Skum's Bucket (273137). The rare makrura Lord Angler drops the Ravaged Fishing Pole (285094). [V blueprint names; L drop sources] §5
- **Gahz'ranka is in the data but not in the game.** His encounter (790), the Mudskunk Lure (19974), the Zulian Mudskunk (19975) and Pagle's Pointe (area 3419) all survive in 71139. Zul'Gurub is not among the three announced raids, so nobody can fish him up at launch. [V/I] §3.3
- **Fishing inside instances.** By Classic bands (LEAD for Forever), Blackfathom, Deadmines and Wailing Caverns are fished at 75, Maraudon and Sunken Temple at 300, and Zul'Gurub, Stratholme and Scholomance at 425. Forever players have reported catches in "City of Dalaran" at skill 225, in the Excavation Site (3 catches) and in The Drowned City (4 catches at 350-374). None of the reports names a species. The Dalaran report cannot be pinned to the dungeon, because an open-world "Dalaran" area shares the text. [L/I] §4
- **Barrow Deeps and Hyjal Summit have nothing in 71139 yet.** There are no map or encounter rows, no named bosses and no announced water theme. Their IDs are TBD from the DungeonEncounter DB2 after the raid patch. [V/I] §2, §3.4
- **The open world adds about 60 aquatic named mobs and rares** (NPC IDs LEAD). Classic ones include Old Murk-Eye 391, Brack 520, Lord Sakrasis 2541, Lady Vespira 7016, Lord Angler 14236, Scalebeard 13896 and four sea giants. Forever's own are Gul'gash (259758, a rare sea giant in Riverglades), Krek the Noxious, Old Rot-Chum, The Lost One and Hyjal's Child of Tortolla. No aquatic world boss exists at launch. [L] §6
- **There is shore material for a later amphibious annex.** Forever's own coast includes Riverglades' Eastwind Shore (with its own music), Sunken Hollow (the Drowned City's dive entrance) and Alcaz Island. Its amphibious bodies have client models: murloc, makrura, crab, sea turtle, crocolisk, frog, gilgoblin, naga, sea giant, threshadon and bog beast. [V/L] §7
- **A passive addon can see all of this.** `ENCOUNTER_END` gives the encounter ID (its success flag may be secret), and loot gives item IDs. `IsFishingLoot` works together with the instance map ID. Rare creature IDs come from GUIDs, which may be secret. The GDD pauses the tank sim in instances, so whether catches made there count is an open decision. [V/L/I] §8
- **Top gaps.** We still need an `ENCOUNTER_END` capture in Blackfathom, Sunken Temple, Gnomeregan and The Drowned City, and Min'loth's serpent-form display (NPC 260274). Primeval Elemental's display is in conflict (DBM's kelp elemental 129945 vs Curator's 143898). The species in Forever-dungeon water are unknown, and the raid IDs wait until 9 Dec. §10

## 1. Evidence key, method and path aliases

**Tiers.**
- **V** VERIFIED: wago.tools DB2 exports of build 1.60.1.71139, and Blizzard's own posts. A post verifies what Blizzard announced, not that it is live.
- **L** LEAD: installed addon data (DBM, AtlasLoot, Curator, QuestieDB, OneCast, The Fishing Log), wikis and guides.
- **I** INFERRED: my reasoning.

**What 71139 can and cannot verify.**
- **Can verify:**
  - encounter, map, area, LFG and difficulty rows;
  - display → model-file links (CreatureDisplayInfo → CreatureModelData → listfile);
  - that an item ID exists (Item), and for some items its name (ItemSparse).
- **Cannot verify:**
  - **Creature IDs and NPC → display links (all LEAD).** `Creature` is a 190-line stub (`SCR/wow-assets/dl/Creature_71139.csv`), and JournalEncounter, JournalInstance and JournalEncounterCreature answer `{"errors":"Table not found."}` on wago.tools (fetched 2026-12-01).
  - **Forever gear names.** They are missing from ItemSparse (hotfix-delivered, `R/forever-fishing.md:34`), so their names come from AtlasLoot (LEAD).
  - **Whether content is live.** Client data proves presence only (`R/README.md:61`, P6).

**Method.** The scripts live in `IB/` and run with `python3 -I`:
1. `parse_curator.py` parses 8,044 Curator cards into `IB/work/curator_cards.tsv`. Creature IDs come from "QuestieDB (Forever build)"; models come from "CMaNGOS classic-db, client data" (`CUR/Blackfathom.lua:1`).
2. `resolve_displays.py` resolves each display to its model and textures (`IB/work/displays.tsv`, `IB/work/extra_displays_resolved.tsv` = `XD`).
3. `parse_atlasloot.py` parses AtlasLoot's Forever tables. The 2,298 item rows are checked against Item/ItemSparse 71139 in `IB/work/atlasloot_forever_checked.tsv` (`ALC`).
4. `join_encounters.py` joins DungeonEncounter to DBM by encounter ID (`SetEncounterID` → `SetCreatureID`). Then it matches Curator and AtlasLoot by name within the instance, through a hand alias map, and writes `IB/work/encounter_join.tsv` (`EJ`). `make_roster.py` builds Appendix A.

**Names that differ between DB2 and the live game** (mapped by hand):
- Geilhast = Gelihast (6243).
- Deathless Guardians = Deathless Marrow (260202, AtlasLoot) / Deathless Guardian (260213, Curator's boss card).
- Infurnus = Magmatus (261316).
- The Butcher = The Baron (250660).
- Handler Ashka = War Handler Ashka (259281).
- Overseer Mugg = Overlord Mugg (258968).
- Mana Elemental = Arcanic Enigma (246016).

Two placeholder creature IDs are dropped:
- 11517, Oggleflint's ID (`ALF:176`), which DBM-Party-Forever carries in a commented-out `--mod:SetCreatureID(11517)` (`DBF/CityofDalaran/ArcaneAnomaly.lua:6`).
- 99999.

| Alias | Absolute path |
|---|---|
| `R/` | `/home/corey/projects/azeroth-aquarium/docs/research/` |
| `D/` | `/home/corey/projects/azeroth-aquarium/docs/design/` |
| `AO/` | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/` (client 1.60.1.71139) |
| `SCR/` | `/home/corey/.cache/azeroth-aquarium-scratch/` |
| `IB/` | `/home/corey/.cache/azeroth-aquarium-scratch/instances-and-bosses/` (this topic's downloads, scripts, outputs) |
| `DE` `AT` `LFG` `DIF` | `IB/dl/DungeonEncounter_71139.csv`, `IB/dl/AreaTable_71139.csv`, `IB/dl/LFGDungeons_71139.csv`, `IB/dl/Difficulty_71139.csv` |
| `MAP` `IS` | `SCR/wow-assets/dl/Map_71139.csv`, `SCR/wow-assets/dl/ItemSparse_71139.csv` |
| `XD` `XD2` `ALC` `EJ` | `IB/work/extra_displays_resolved.tsv`, `IB/work/extra_displays_resolved2.tsv`, `IB/work/atlasloot_forever_checked.tsv`, `IB/work/encounter_join.tsv` |
| `ALF` | `AO/AtlasLootContinued_DungeonsAndRaids/data-forever.lua` (6,077 lines) |
| `CUR` | `AO/Curator/Data/` |
| `DBF` `DBV` `DBR` | `AO/DBM-Party-Forever/` (r273), `AO/DBM-Party-Vanilla/`, `AO/DBM-Raids-Vanilla/` |
| `QDB` | `AO/QuestieDB/QuestieDB_Forever.toc` (QuestieDB 1.1.7, baked Forever data) |
| `OC/` | `SCR/competitor-addons/dl-onecast127/x/OneCast/` (OneCast 1.2.7, Interface 16001) |
| `TFL/` | `SCR/competitor-addons/dl-fishinglog116/x/TheFishingLog/` |

## 2. Forever's instances

| Group | Maps (Map DB2 ID) | Evidence | Status |
|---|---|---|---|
| 9 new dungeons | 3065 Hall of Thanes, 2999 Ruins of Lordaeron, 2998 Excavation Site: Wetlands, 2959 City of Dalaran, 2970 The Drowned City, 3039 Krol'dok Stronghold, 2994 Alcaz Prison, 2974 Blackmaw Hold, 3001 The Shaper's Terrace | Map rows (`MAP:60,68,69,72,77-81`), LFGDungeons 3267-3275 (`LFG:69-77`), `DBF/DBM-Party-Forever.toc:25,38`, Blizzard's dungeon post [2] | Live since 4 Nov [V/L] |
| 19 returning classic dungeons | 389, 43, 36, 33, 34, 48, 47, 90, 189, 129, 70, 209, 349, 109, 230, 229, 429, 329, 289 | Map rows; the wiki's dungeon tables (35 entries, counting wings) [4]; AtlasLoot's "...Forever" tables (`ALF:164-5594`) | Live [L] |
| Raids from 9 Dec | 249 Onyxia's Lair (MaxPlayers 40, `MAP:27`); Barrow Deeps (10) and Hyjal Summit (20): no Map or DungeonEncounter rows in 71139 | Blizzard raid post [3]; AtlasLoot has only "Coming Soon" placeholders (`ALF:51-79`) | Announced [V]; raid IDs TBD from the DungeonEncounter DB2 |
| Classic raids, data only | 309 Zul'Gurub, 409 MC, 469 BWL, 509 AQ20, 531 AQ40, 533 Naxxramas | Map and DE rows exist; Blizzard lists three raids only [3]; the wiki shows none of these [4] | Not announced [I] |
| Season of Discovery leftovers | 2784 Demon Fall Canyon, 2875 Karazhan Crypts, 2789 Tainted Scar, 2791 Storm Cliffs, 2804 Crystal Vale, 2832 Nightmare Grove, 2856 Scarlet Enclave, 2921 Naxxramas (1 encounter), 2720 Searing Basin (test) | Map and DE rows; difficulty sets 198 and 215 belong to SoD raids (`DIF:7,14`) | Not announced; the wiki records Azuregos, Kazzak and Thunderaan only in an end-of-beta event [4] [I] |
| Unidentified | 3002 (no Map row; AreaTable 16632 "Half-Pint Tavern", `AT:1267`; DE 3369 Deathulus, 3371 Crushfist Bloodbreaker, `DE:322-323`); 3109 Manor Mistmantle (Map type 1, `MAP:74`; no DE or LFG rows); 2995 Hyjal Crater (Map type 0, `MAP:63`) | DB2 rows only | Unknown. Nothing ties any of them to the new raids. Map 2832 / area 16004 "Mount Hyjal" belongs to SoD's Nightmare Grove, not Hyjal Summit [I] |

Difficulty IDs in DungeonEncounter:
- 1 = Normal, 5 players (`DIF:2`).
- 198 = Normal, 10 players (`DIF:7`).
- 201 = Normal, 5 players (`DIF:23`).
- 215 = Normal, 20 players (`DIF:14`).
- 0 = any difficulty (no row).

## 3. Bosses and named creatures that fit the tank

### 3.1 Encounter bosses with a water or shore theme

The display columns give the model file (`XD` line, V) and the NPC → display link (DBM `SetModelID` and/or Curator, L). The "Fit" column is INFERRED.

| Instance (map) | Enc (DE line) | Boss | NPC [L] | Display → model | Why it fits | Fit |
|---|---|---|---|---|---|---|
| Drowned City (2970) | 3474 (`DE:361`) | Zul'Alai | 258905 (`ALF:1990`) | 144475 → `TrollDire.m2`, DeepTrollSkinGray (`XD:82`); DBM `DBF/TheDrownedCity/ZulAlai.lua:6` agrees | first boss (DE order 0) of the risen troll city [2] | theme |
| Drowned City | 3475 (`DE:362`) | Var'Taka | 258924 (`ALF:2000`) | 144487 → `nagalord2.m2`, nagalord2_white (`XD:83`); DBM `VarTaka.lua:6` agrees | naga lord, healed by two Brinescale Priestess adds [7]; drops Harpoon of Command | strong |
| Drowned City | 3476 (`DE:363`) | Captain Dreadrise | 260042 (`ALF:2020`) | 142144 → `OrcMale_HD.m2` (`XD:72`) | captain near the wrecked ship [7]; Briny Sash, Frosty Blunderbuss | shore/pirate |
| Drowned City | 3478 (`DE:364`) | "Deathless Guardians" (live: Deathless Marrow) | 260202 (`ALF:2030`); Curator's boss card is 260213 (`CUR/Dalaran.lua:140`) | DBM 142268 (`XD2:5`) vs Curator 142276 (`XD:74`), both `TrollMale_HD.m2`; Marrow card 142245 → goo orb (`XD:73`) | undead trolls of the drowned city | weak |
| Drowned City | 3511 (`DE:375`) | Primeval Elemental | 263886 (`ALF:2010`) | **conflict:** DBM 129945 → `kelpelemental.m2` (`XD:70`; `DBF/TheDrownedCity/PrimevalElemental.lua:6`) vs Curator 143898 → `7581795.m2`, an unnamed Forever model (`XD:78`; `CUR/Dalaran.lua:141`) | fought in an underwater chamber, needs swimming [7]; drops Heart of the Primeval | strong |
| Drowned City | 3479 (`DE:365`) | Min'loth the Serpent (final) | 260243 and 260274, both named so in `QDB:65414,65422`; `ALF:2041` | 142286 → `TrollMale_HD.m2` (`XD:75`; DBM and Curator agree); the serpent form's display is "ID TBD" | troll phase, then serpent phase [7]; area "Altar of the Serpent" (`AT:1396`) | strong (theme) |
| Alcaz Prison (2994) | 3410 (`DE:353`) | Tidemistress Ca'zass | 255997 (`ALF:3063`) | 4973 → `Siren.M2`, SirenSkinBlue (`XD:32`); DBM `TidemistressCazass.lua:6` agrees | naga siren; Blizzard: "Defias Brotherhood and naga locked in conflict" [2]; drops Tidesong Wand, Ca'zass's Head | strong |
| Excavation Site (2998) | 3480 (`DE:327`) | Saltspine | 260322 (`ALF:941`) | 144209 → `Crocodile.m2`, albino, ×1.1 (`XD:81`) | marsh crocolisk boss; Saltscale Girdle | shore |
| Excavation Site | 3644 (`DE:342`) | Highland Horror | 260808 (`CUR/Excavation.lua:38`) | 9010 → `BogBeast.M2` (`XD:51`) | bog beast; the instance has a "Lost Marsh" subzone (`AT:1334`) | weak |
| Blackfathom Deeps (48) | 2916 (`DE:251`) | Ghamoo-ra | 4887 (`ALF:1006`) | 5027 → `SeaTurtle.M2`, red, ×1.5 (`XD:35`) | giant turtle; Tortoise Armor | strong |
| Blackfathom Deeps | 2915 (`DE:250`) | Lady Sarevess | 4831 (`ALF:1022`) | 4979 → `Siren.M2`, orange (`XD:33`) | naga siren; Naga Heartpiercer | strong |
| Blackfathom Deeps | 2914 (`DE:249`) | Gelihast (DB2 "Geilhast") | 6243 (`ALF:1038`) | 1773 → `Murloc.m2`, orange, ×2 (`XD:15`) | murloc; **Blueprint: Fishing Rack** | strong |
| Blackfathom Deeps | 2912 (`DE:247`) | Old Serra'kis | 4830 (`ALF:1105`) | 1816 → `Threshadon.M2` (`XD:16`) | long-necked sea beast | strong |
| Blackfathom Deeps | 2910 (`DE:245`) | Aku'mai (final) | 4829 (`ALF:1124`) | 2837 → `Hydra.M2`, silver, ×2 (`XD:21`) | hydra | strong |
| Wailing Caverns (43) | 587 (`DE:88`) | Kresh | 3653 (`ALF:435`) | 5126 → `SeaTurtle.M2`, blue (`XD:36`) | turtle; Kresh's Back shield; Forever adds Cloak of Hermitic Bliss | strong |
| Wailing Caverns | 589 (`DE:90`) | Skum | 3674 (`ALF:461`) | 4203 → `ThunderLizard.M2` (`XD:25`) | thunder-lizard body; Forever adds **Skum's Bucket** | medium |
| Wailing Caverns | 592 (`DE:93`) | Mutanus the Devourer (final) | 3654 (`ALF:500`) | 4088 → `Murloc.m2`, white, ×4 (`XD:24`) | giant murloc; Deep Fathom Ring | strong |
| Deadmines (36) | 2746 (`DE:176`) | Cookie | 645 (`ALF:678`) | 1305 → `Murloc.m2`, blue (`XD:13`) | murloc (Cookie's Stirring Rod, Cookie's Tenderizer: `ALF:684-685`); Deadmines has an "Ironclad Cove" subzone (`AT:697`); **Blueprint: Cookie's Feast**; DBM: "2746 is Forever" (`DBV/Shared/Deadmines/Cookie.lua:17`) | strong |
| Maraudon (349) | 428 (`DE:51`) | Rotgrip | 13596 (`ALF:2950`) | 13589 → `Crocodile.m2`, albino, ×3 (`XD:62`) | crocolisk; Albino Crocscale Boots | medium |
| Maraudon | 422 (`DE:45`) | Noxxion | 13282 (`ALF:2850`) | 11172 → `WaterElemental.M2`, green, ×2 (`XD:55`) | green water-elemental body (the name suggests poison, I) | model only |
| Zul'Farrak (209) | 594 (`DE:95`) | Gahz'rilla | 7273 (`ALF:2759`) | 7271 → `Hydra.M2`, white, ×3 (`XD:49`) | hydra; Forever adds Hydra Leather Legs | strong |
| Zul'Farrak | 593 (`DE:94`) | Hydromancer Velratha | 7795 (`ALF:2744`) | 6685 → `TrollFemale_HD.m2` (`XD2:3`) | a "Hydromancer" by name; Tiara of the Deep; Forever adds Wall of Water | theme |
| Dire Maul (429) | 344 (`DE:30`) | Hydrospawn | 13280 (`ALF:4318`) | 5489 → `WaterElemental.M2`, ×1.75 (`XD:38`) | water elemental; Waveslicer, Riptide Shoes | strong |
| Sunken Temple (109) | 3589 (`DE:341`) or 488 (`DE:74`) | Jammal'an the Prophet | 5710 (`ALF:3185`) | 6708 → `TrollMale_HD.m2` (`XD2:4`) | the "Sunken Temple" (`MAP:20`); **Blueprint: Fishing Hut** | fishing tie |
| Gnomeregan (90) | 2769 (`DE:199`) | Viscous Fallout | 7079 (`EJ`) | 5497 → `WaterElemental.M2` (`XD2:2`; Curator gives the green skin, `CUR/Gnomeregan.lua:43`) | uses a green water-elemental body | model only |

Which set fires in Forever:
- **Blackfathom Deeps.** DBM registers both 2761-2767 and 2910-2916, commenting "2916 is Forever" (`DBV/Classic/BlackfathomDeeps/GhamooRa.lua:9`; likewise its siblings). Baron Aquanis (2694, `DE:162`) exists only in the SoD 10-player set and in no Forever table (`ALF:993-1166`), so he is not a Forever boss.
- **Sunken Temple.** It has 3582-3589 and 486-493/2814. DBM's comment reads "TODO: Verify 3588; may belong to a Forever version of the Season of Discovery Sunken Temple raid" (`DBV/Shared/SunkenTemple/Dreamscythe.lua:9`).
- **Gnomeregan.** Its 5-player set is 2768-2772 (difficulties 0 and 1, `DE:198-199`). A difficulty-198 SoD set also exists (Appendix A).
- **All three need a capture.**

### 3.2 Named mobs, rares and trash inside instances

All NPC IDs are LEAD. Display → model links are V (`XD`, or `IB/work/displays.tsv`).

| Instance | Creature (NPC, display → model) | Note |
|---|---|---|
| Drowned City | **Zin'aka** 263742, 143835 → `ToothlessShark.M2` ×5 | Named in `QDB:66059`; Curator lists it as an ordinary card (`CUR/Dalaran.lua:136`); not in AtlasLoot. One guide's boss list names it between Zul'Alai and Var'Taka (an unidentified guide in a search summary [10], L). No encounter row. This is the GDD's Lurker body (`D/gdd.md:542`). |
| Drowned City | **Gill** 264177 (rare, `ALF:2060`), 144023 → `Gilgoblin.M2` | Drops Gill's Gills and Tidebound Dagger; "appears ... as players approach the Deep Archives" [7] |
| Drowned City | **Umbra** 264172 (rare, `ALF:2051`), 144022 → `murlocblueblack.m2` | Walks with 5-6 Saltscale Muckdwellers in the Deep Archives [7]; the model is new to Forever (`XD:79`) |
| Drowned City | "Pyromancer" Braxton 260468 (rare, `ALF:2070`) | Not aquatic |
| Drowned City | Brinescale Explorer 258799 (4763 naga), Brinescale Priestess 260096 (4974 siren), Brinescale Sorceress 258804 (4975 siren), Saltscale Muckdweller 258849 (983 murloc), Makrura Snapper 258897 (2426 makrura), Chasm Crawler 258818 (981 crab), Bladetooth Frenzy 250187 (15101 frenzy), Mana-Rich Frenzy 268462 (14528 frenzy), Bound Elemental 268321 (5561 water elemental), Drowned Spirit 263229 (143565) | `CUR/Dalaran.lua:113-127` |
| Alcaz Prison | Strashaz Enchantress 255373 (4972 siren), Strashaz Soldier 255995 (4764 naga), Frozen Servitor 255367 (5561 water elemental) | `CUR/Dalaran.lua:266,270,271`. Strashaz naga (hydra, siren, myrmidon) also live in open-world Dustwallow (`CUR/Dustwallow.lua:122-126`). |
| Excavation Site | Highland Tortoise 260809 (4829 sea turtle), Highland Snapper 260810 (7114 sea turtle ×1.3), Marsh/Young/Elder Crocolisk 260796/260798/260797 (1035/1035/1038), Marsh Skulker 274715 (807) | `CUR/Excavation.lua:17-34` |
| Blackfathom Deeps | Blackfathom Myrmidon 4807 (4762 naga), Blackfathom Sea Witch 4805 (4982 siren), Blindlight Murloc / Muckdweller / Oracle 4818/4819/4820, Murkshallow Snapclaw 4815 (2835 makrura), Skittering / Snapping / Barbed Crustacean 4821/4822/4823 (crabs), Aku'mai Fisher / Snapjaw 4824/4825 (turtles 1244/5026), Deep Pool Threshfin 4827 (2836) | `CUR/Blackfathom.lua:16-33` |
| Maraudon | Thessala Hydra 12207 (6737), Stolid Snapjaw 13599 (6368 turtle), Frog 13321 (6297), Meshlok the Harvester 12237 (rare bog beast) | `CUR/Maraudon.lua:16,31,38,42` |
| Wailing Caverns, Blackmaw Hold, Dalaran | Deviate Crocolisk 5053 (2996); Bloodstarved Frenzy 268834 (15234 frenzy ×2) and Blackmaw Spearfisher 258152 (furbolg); Mana Ray 246684 (130113 `manaray.m2`) | `CUR/Wailing.lua:18`; `CUR/Dalaran.lua:337,340,22` |
| Zul'Gurub, AQ20 (not live) | Hooktooth Frenzy 11374, Zulian Crocolisk 15043; Canal Frenzy 15505 | `CUR/Zulgurub.lua:23,41`; `CUR/Ruins.lua:19` |

Display provenance notes for the GDD (the NPC → display links are LEAD):
- **Siren 4973.** The GDD's visitor pool uses siren 4973 (`D/gdd.md:540`), and its Blackfathom relic example offers "a siren visitor" (`D/gdd.md:559`).
  - DBM and Curator give 4973 to Alcaz Prison's Ca'zass.
  - It is a Classic-era skin (`R/wow-assets.md:524`), so it is not hers alone.
  - Blackfathom's own sirens use 4979 (Lady Sarevess) and 4982 (Sea Witch).
- **Shark 143835 and gilgoblin 144023.** These are Forever-only displays (`R/wow-assets.md:512,525`). Curator assigns them to Zin'aka and Gill.

### 3.3 Gahz'ranka and Zul'Gurub (data only)

| Fact | Evidence | Tier |
|---|---|---|
| Encounter 790 "Gahz'ranka" on map 309 | `DE:141`; Map type 2, MaxPlayers 20 (`MAP:30`) | V |
| NPC 15114, display 15288 → `Hydra.M2`, green, ×3 | `DBR/VanillaZG/Gahzranka.lua:19-22` (it has an `IsForever()` branch at `:16`); `XD:69` | L / V |
| Mudskunk Lure 19974 and Zulian Mudskunk 19975 exist | `IS:10437-10438` | V |
| Pagle's Pointe exists as area 3419 under Zul'Gurub | `AT:1059` | V |
| The summoning: fish Zulian Mudskunk from Muddy Churning Water pools (330 to cast, 425 to never fail), then use the lure at Pagle's Pointe; once per instance; loot includes Tome of Polymorph: Turtle (22739, `IS:12227`) and Nat Pagle's Fish Terminator | [5] | L |
| Zul'Gurub is not among Forever's three raids. BlizzardWatch reportedly says "one of the iconic raids" returns in summer 2027, unnamed (search summary only) | [3], [4], [9] | V / L |
| **Verdict:** Forever keeps Gahz'ranka's data, but he cannot be fished up at launch. The pool object 180369 has no Forever evidence (`R/forever-fishing.md:227`). | — | I |

### 3.4 The new raids

- Barrow Deeps is "a massive underground network connecting the Night Elves' barrow dens, holding dangerous prisoners" [8].
- Hyjal Summit's first boss is "an ancient guardian" [3].
- Neither post names a boss or mentions water [3][8].
- In the open world, Mount Hyjal has the sea turtle "Child of Tortolla" (249224, 7840 → `SeaTurtle.M2`, `CUR/Zephras.lua:657`), but no source ties a turtle to the raid [I].
- AtlasLoot holds only placeholders (`ALF:51-69`). Encounter and map IDs are TBD from the DungeonEncounter DB2 once the raids patch in.

## 4. Fishable water inside instances

| Instance (map) | Evidence | Catches | Tier |
|---|---|---|---|
| Deadmines (36), Wailing Caverns (43), Blackfathom Deeps (48) | 75-skill band (`OC/ZoneLevels.lua:26,33`; `R/forever-fishing.md:159`); OneCast files catches by `GetInstanceInfo` map ID (`OC/ZoneLevels.lua:76-88`) | Deadmines: Classic 75-band odds, e.g. Raw Longjaw Mud Snapper 6289 (`OC/Odds.lua:80`). Wailing Caverns: Deviate Fish 6522 "reported" in Forever (`OC/FishData.lua:205-206`; `OC/Odds.lua:60`). Blackfathom: Sickly Looking Fish 6299 (`TFL/Fish.lua:343`) | L |
| Scarlet Monastery (189) | 225 band (`OC/ZoneLevels.lua:48,54`) | Raw Mithril Head Trout 8365 (`OC/Odds.lua:81`) | L |
| Maraudon (349), Sunken Temple (109) | 300 band (`OC/ZoneLevels.lua:64-68`; `R/forever-fishing.md:162`) | Maraudon: the Redgill family (`OC/Odds.lua:31-38,82`) | L |
| Scholomance (289), Stratholme (329), Zul'Gurub (309) | 425 band (`OC/ZoneLevels.lua:70-72`; `R/forever-fishing.md:163`) | Salmon trophies, Bloated Whitescale Salmon 13891, Raw Plated Armorfish 13890 (`OC/Odds.lua:18-29,54,83`); Zulian Mudskunk 19975, Classic only (`OC/FishData.lua:421-422`) | L; Zul'Gurub not live |
| "City of Dalaran" (dungeon 2959?) | A Forever player's report (17 Nov): "3 of 19 got away at skill 200-224, and none in 42 catches from 225 up" (`OC/ZoneLevels.lua:60-62`). OneCast files it by zone text, not map ID (2959 is absent from `INSTANCE_ZONES`, `OC/ZoneLevels.lua:79-88`), and it aliases "Dalaran" to "City of Dalaran" (`:125-126`). In AreaTable the text "City of Dalaran" exists only on map 2959 (16544 and 16560, `AT:1235,1238`), which points to the dungeon. But "Dalaran" is also open-world area 279 in Alterac (`AT:239`), and the open-world map 2980 "Dalaran City" (`MAP:61`) has no AreaTable rows to compare. The report therefore cannot be pinned to the dungeon. | Raw Mithril Head Trout (Wowhead sample), and one hero coin "fished in City of Dalaran" (`R/forever-fishing.md:12,137`) | L; "the dungeon" is unproven (I) |
| Excavation Site: Wetlands (2998) | "3 catches, none got away" (17 Nov) (`OC/ZoneLevels.lua:117-118`). The exterior subzone 17732 shares the name (`AT:1365` vs instance 16732, `AT:1303`). | unknown | L |
| The Drowned City (2970) | "4 catches at skill 350-374, none got away" (23 Nov) (`OC/ZoneLevels.lua:119-121`) | unknown | L |
| Krol'dok Stronghold (3039) | Raw Redgill on Wowhead (`R/forever-fishing.md:134`), but area 17780 is an exterior Riverglades subzone with the same name (`AT:1367`; instance 16842, `AT:1382`) | possibly exterior water | L / I |
| Dire Maul, Alcaz Prison, Blackmaw Hold (subzone "Blackmaw Stillwater", `AT:1404`), the other new and classic dungeons | — | no evidence found | — |

## 5. Aquatic loot and quest items

An `ALC` line means the item has an Item row in 71139 (V) and an AtlasLoot name and source (L). An `IS` line means ItemSparse itself carries the name (V).

| Source (boss) | Items | Evidence |
|---|---|---|
| Gelihast | **273141 Blueprint: Fishing Rack** ("Teaches you how to place a Fishing Rack at a campsite."); 273840 Cursed Murloc Eye (new); 6906 Algae Fists; 6905 Reef Axe; 1470 Murloc Skin Bag | `IS:17291`; `ALC:300-302`; `IS:598`; "drops from Gelihast ... not on every kill" (`OC/Camp.lua:31`); `R/forever-fishing.md:78` |
| Jammal'an the Prophet | **273119 Blueprint: Fishing Hut** | `IS:17279`; "one player's report, not yet confirmed" (`OC/Camp.lua:40`); `R/forever-fishing.md:79` |
| Cookie | **273102 Blueprint: Cookie's Feast** ("place Cookie's Feast at a campsite"); 273298 Lookie's Spyglass (new) | `IS:17268`; `ALC:179` |
| Skum, Kresh, Mutanus | **273137 Skum's Bucket** (new); 13245 Kresh's Back; 6447 Worn Turtle Shell Shield; 273084 Cloak of Hermitic Bliss (new); 6463 Deep Fathom Ring; 10441 Glowing Shard (starts quest 6981) | `ALC:106,97-99,118`; `IS:6204` |
| Ghamoo-ra, Sarevess, Serra'kis, Aku'mai | 6907 Tortoise Armor, 273839 Spiked Shell Band (new); 888 Naga Battle Gloves, 3078 Naga Heartpiercer, 11121 Darkwater Talwar; 6901 Glowing Thresher Cape, 6904 Bite of Serra'kis; 6909 Strike of the Hydra, 6911 Moss Cinch | `ALC:286-295,340-351` |
| Blackfathom quest items | 16784 Sapphire of Aku'Mai; 16762 Fathom Core; 16782 Strange Water Globe (starts quest 6922); 16790 Damp Note (starts 6564); 5881 Head of Kelris | `IS:8976,8966,8974,8982,4116` |
| Drowned City bosses | Var'Taka: 274601 Harpoon of Command, 274602 Brinebelly Leggings, 274613 Priestess Cloak. Primeval Elemental: 274611 Robe of the Drowned, 274612 Waterlogged Burial Shroud, 274615 Heart of the Primeval. Dreadrise: 274605 Briny Sash, 274604 Frosty Blunderbuss. Min'loth: 274608 Maw of Min'loth, 274609 Serpentbane Crown. Marrow: 276894 Ancient Gurubashi Idol | `ALC:681-700`; `IS:18243` |
| Drowned City rares and trash | Gill: 286646 Gill's Gills, 286649 Tidebound Dagger. Umbra: 286658 Umbral Scaled Belt, 286662 Deep-Dweller's Grips. Trash: 286997 Depth-Risen Leggings, 287001 Waterlogged Shoulderpads, 287004 Touch of the Depths | `ALC:702-716` |
| Tidemistress Ca'zass | 276736 Seascale Bracers, 276737 Cloak of the Tidemistress, 276735 Tidesong Wand, 273883 Ca'zass's Head; Alcaz trash 287025 Enchantresses' Spire | `ALC:1004-1007,1023`; `IS:17632` |
| Saltspine | 273023 Saltscale Girdle, 273022 Supple Bellyskin Leggings, 273024 Glinteye Slippers | `ALC:265-267` |
| Hydrospawn | 18324 Waveslicer, 18322 Waterspout Boots, 18307 Riptide Shoes, 18305 Breakwater Legguards, 18317 Tempest Talisman, 18299 Hydrospawn Essence | `ALC:1471-1476`; `IS:9476` |
| Gahz'rilla, Velratha | 9467 Gahz'rilla Fang, 9469 Gahz'rilla Scale Armor, 274657 Hydra Leather Legs (new), 8707 Gahz'rilla's Electrified Scale; 9234 Tiara of the Deep, 274652 Wall of Water (new), 274653 Deep Ritual Girdle (new) | `ALC:927-932`; `IS:5354,5817` |
| Rotgrip | 17728 Albino Crocscale Boots, 17730 Gatorbite Axe, 17732 Rotgrip Mantle | `ALC:982-984` |
| Lord Angler (open world) | 285094 Ravaged Fishing Pole, "new to Forever" | [6]; `R/forever-fishing.md:116` |

## 6. Open-world aquatic rares, named mobs and world bosses

- **Source.** Curator's zone albums: NPC IDs from QuestieDB Forever (L), displays V via `IB/work/displays.tsv`.
- **R** marks a QuestieDB "rare" or "rare elite" in `CUR/Rares.lua:1-36`; Forever's own zones are covered at `:30-34`.
- **Displays.** They are CMaNGOS-derived and sometimes wrong (`R/wow-assets.md:121`).

| Zone | Creatures (NPC, display → model) | Curator lines |
|---|---|---|
| Westfall | Old Murk-Eye 391 (5243 murloc ×2), Slark 519 R, Brack 520 R (murlocs) | `CUR/Westfall.lua:103,108,120` |
| Darkshore | Murkdeep 10323, Flagglemurk the Cruel 7015 R (murlocs); Lady Vespira 7016 R (4982 siren); Lord Sinslayer 7017 R (4762 naga) | `CUR/Darkshore.lua:130,143-145` |
| Ashenvale | Lady Vespia 10559 R (4979 siren), Ruuzel 3943 (siren), Mugglefin 10643 R (murloc), Eck'alom 10642 R and Tideress 12759 (water elementals) | `CUR/Ashenvale.lua:197-207` |
| Azshara | Scalebeard 13896 R (7046 turtle ×2), Lady Sesspira 6649 R (siren), General Fangferror 6650 R, Warlord Krellian 8408, Caravan Master Tset 8409 (naga), Lord Arkkoroc 6134 (170 sea giant), Hetaera 6140 (hydra), Duke Hydraxis 13278 (10849 water elemental) | `CUR/Azshara.lua:108-120` |
| The Barrens | Gesharahan 3398 R, Trigore the Lasher 3652 R (hydras); Isha Awak 3476 (846 threshadon) | `CUR/Barrens.lua:280,290,291` |
| Dustwallow Marsh | **Lord Angler 14236 R** (14257 makrura; Ravaged Fishing Pole, Tidefury Cove), Burgle Eye 14230 R (murloc), Drogoth the Roamer 14231 R (bog beast), Tidelord Rrurgaz 16072 (naga, level 62), Elder Murk Thresher 4390 (threshadon), Deadmire 4841 (albino croc), Coral Shark 5434 (12192 shark) | `CUR/Dustwallow.lua:140-155`; `R/forever-fishing.md:116` |
| Feralas | Lady Szallah 5343 R (siren), Diamond Head 5345 R (makrura), Lord Shalzaru 8136 (naga) | `CUR/Feralas.lua:155,157,170` |
| Hillsbrad, Arathi, Alterac | Scargil 14276 R (murloc), Lady Zephris 14277 R (siren); Prince Nazjak 2779 R (naga); Cranky Benj 14223 R (turtle) | `CUR/Hillsbrad.lua:149-150`; `CUR/Arathi.lua:143`; `CUR/Alterac.lua:69` |
| The Hinterlands | Ironback 8213 R (7840 turtle), Gammerita 7977 (7114 turtle) | `CUR/Hinterlands.lua:96,108` |
| Stranglethorn Vale | **Lord Sakrasis 2541 R** (4910 naga ×1.5), Gluggle 14487 R (murloc), Rippa 14490 R (14528 frenzy), Gorlash 1492 and Mok'rash 1493 (sea giants), "Sea Wolf" MacKinley 2501 (pirate) | `CUR/Stranglethorn.lua:227-259` |
| Swamp of Sorrows | Gilmorian 14447 R, Fingat 14446 R, Swamp Talker 950, Jarquia 9916 (murlocs); Molt Thorn 14448 R, Mire Lord 1081 (bog beasts) | `CUR/Swamp.lua:89-101` |
| Redridge, Tirisfal, Loch Modan | Squiddic 14270 R (murloc), Seeker Aqualon 14269 R (water elemental), Lake Thresher 14357 (threshadon); Muad 1910 R, Deeb 1911 R (murlocs); Large Loch Crocolisk 2476 R | `CUR/Redridge.lua:82,88,125`; `CUR/Tirisfal.lua:239,243`; `CUR/Lochmodan.lua:152` |
| Wetlands, Silverpine, Tanaris, Desolace | Hammerhead Shark 5185 (2851), Mirelow 14424 R (bog beast); Reef Shark 12123 (12193); Deep Dweller 5467 (sea giant), Kregg Keelhaul 8203 R (goblin pirate); Accursed Slitherblade 14229 R (naga) | `CUR/Wetlands.lua:136,148`; `CUR/Silverpine.lua:103`; `CUR/Tanaris.lua:113-114`; `CUR/Desolace.lua:158` |
| Stormwind canals (Elwynn album) | Sewer Beast 3581 (2850 albino croc) | `CUR/Elwynn.lua:432` |
| Event elementals | Princess Tempestria 14457 (Winterspring, 14514 water elemental); Lord Skwol 15305 (Silithus; Curator gives display 800 = hydra, probably mis-mapped) | `CUR/Winterspring.lua:122`; `CUR/Silithus.lua:133` |
| **Riverglades (Forever)** | **Gul'gash 259758 R** (12812 sea giant; Curator rarity 6), Krek the Noxious 263615 (143766 turtle), Ghostmaw 263380 (albino croc), Old Rot-Chum 257001 (murloc); Mudfin Oracle / Warrior 258573/258574, Murloc Tideskimmer 255899, Brineshell Clacker / Snapper 272313/272315 (makrura), Jumbo Crawfish 258588 (1940 makrura), Shore Crawler 256807, Sand Crawler 255901, Trapclaw 260235 (crabs), Monstrous Threshadon 260244, Freshwater Crocolisk 259046 | `CUR/Zephras.lua:350-590` |
| **Zephras Isle, Mount Hyjal (Forever)** | The Lost One 256028 (14390 threshadon), Windsong Crawler 254588 (139449 crab), Gustjumper 259005 / Musical Gustjumper 259006 (frog critters 6296/6297); Child of Tortolla 249224 (7840 turtle) | `CUR/Zephras.lua:19,24,74,251,657` |

**World bosses.**
- No aquatic world boss exists in Classic or in Forever at launch [I].
- The wiki describes no permanent world bosses at launch; Azuregos, Kazzak, Thunderaan and others appeared in an end-of-beta event [4] [L].
- Their SoD instance rows persist: 3026 Kazzak, 3027 Azuregos, 3079 Thunderaan, 3111-3114 the Emerald Dragons (`DE:269,270,283,285-288`) [V]. None is aquatic.

## 7. Shore and amphibious material for a later "shore" annex

| Place or asset | IDs | Evidence | Tier |
|---|---|---|---|
| Sunken Hollow, the Drowned City's dive entrance in Stranglethorn | area 17853, parent 33 (`AT:1376`); the instance's own Sunken Hollow 17037 (`AT:1393`) | Blizzard: "Dive below the water to find the entrance" [2] | V |
| Drowned City subzones | Flooded Shrine 17038, Deep Archives 17039, Altar of the Serpent 17040, Eternal Amphitheater 17041, Abyssal Dais 17042, The Unsinkable 17043, Ataal'Byzal 17046 | `AT:1394-1400`. "The Unsinkable" is probably the wrecked ship [I]. | V |
| Drowned City art and music | loading screen 7963741 (LoadingScreens 695; Map row `MAP:77`); naga music 363078, pirate music 363077 | `R/wow-assets.md:352,449-450` | V |
| Alcaz Island | area 2079 (`AT:801`); the prison area 16620 (`AT:1380`) | Blizzard [2] | V |
| Riverglades' coast | Eastwind Shore music 352864 (`R/wow-assets.md:451,469`); coast fishing at 225 (`OC/ZoneLevels.lua:55-59`) | — | V / L |
| Other water art | Blackfathom loading screen 131823, Sunken Temple 131872 (`R/wow-assets.md:351,355`); Darkspear Islands 8423398 (`R/wow-assets.md:17`) | — | V |

**Amphibious bodies with client models** (V, `XD`/`IB/work/displays.tsv`):
- murlocs 983, 1305 and 5243, plus the Forever-only `murlocblueblack.m2` 144022;
- gilgoblin 144023;
- makrura 2835, 2426, 1940 and 14257;
- crabs 981, 999, 1939 and 139449;
- sea turtles 5027, 5126, 4829, 7114 and 143766;
- crocolisks 144209, 13589 and 2850;
- frogs 6296 and 6297;
- naga 4762, 4763 and 4764, sirens 4972, 4973, 4979 and 4982, and the naga lord 144487;
- sea giants 170, 10039 and 12812;
- threshadons 1816, 2836 and 14390;
- bog beast 9010, thunder lizard 4203, kelp elemental 129945, water elementals 5561 and 5489.

Forever-only bodies are rows in the 71139 tables, and none has been drawn in-game yet (`R/wow-assets.md:512-527`; probes P4/P6).

## 8. What a passive addon can observe

| Hook | Signal | Gives | Caveat | Source | Tier |
|---|---|---|---|---|---|
| Boss kill | `ENCOUNTER_END` | encounter ID (= DE `ID`), difficulty, success | The success flag can be secret. `BOSS_KILL` registers but has not been seen live. | `R/curator-addon.md:262`; `R/competitor-addons.md:291,354`; `R/README.md:155` | V event (dump); L secret flag |
| Which instance | `GetInstanceInfo()` map ID | the Map DB2 ID (OneCast files catches by it) | P18 in the GDD | `OC/ZoneLevels.lua:76-88`; `D/gdd.md:809` | V (addon code) |
| Boss loot | `CHAT_MSG_LOOT` item links | the item IDs in §5 | observe only | `R/forever-api.md:360` | V |
| Fishing in an instance | `LOOT_READY` + `IsFishingLoot()` + map ID | catches per instance | Do loot reads behave the same under `C_RestrictedActions`? | `R/forever-fishing.md:20`; `R/README.md:214`; `R/forever-api.md:311` | V API; I inside instances |
| Rares and named mobs | creature ID from a target, mouseover or nameplate GUID | Lord Angler, Gill and the others | GUIDs (and `PARTY_KILL`'s) can be secret | `R/README.md:155` | I (untested) |

## 9. Tie-in hooks for the tank (INFERRED)

The owner asked whether dungeons and raids feed progression: aquatic bosses as tank members, pets, rare cosmetics, and a shore expansion. This table maps the evidence onto the GDD's existing systems. It is input for the planned `depths-and-shores.md` (`D/brief.md:114`), not a design.

| Owner's idea | What the evidence offers | Rule that shapes it |
|---|---|---|
| Bosses as tank members | Owned residents stay caught fish (`D/owner-forks.md:17,57`). Bosses fit as never-owned **visitors** or **likenesses**, unlocked once per account by a first `ENCOUNTER_END`. Candidates: Ca'zass 4973, Var'Taka 144487, Ghamoo-ra 5027, Aku'mai 2837, Old Serra'kis 1816, Mutanus 4088 or Gelihast 1773 (murlocs), Hydrospawn 5489, Primeval Elemental 129945. | Fishing stays central; the unlock is deterministic, not a drop roll (`D/owner-forks.md:96`) |
| Pets | The GDD's companions (`D/gdd.md:198`) already match boss bodies: turtle steward with Ghamoo-ra or Kresh; murloc gleaner with Gelihast, Cookie or Mutanus; makrura valet with Lord Angler; kelp tender with Primeval Elemental's kelp elemental; tide spirit with Hydrospawn. A kill could unlock a boss-styled look. | Cosmetic only; no new currency (`D/brief.md:101-114`) |
| Rare cosmetics | Relic sets keyed by encounter ID (`D/gdd.md:559`); the §5 items as trophy triggers when looted (Gill's Gills, Cursed Murloc Eye, Tidesong Wand); the Rack and Hut blueprints and the Ravaged Fishing Pole as Feats | Observe loot, never touch it |
| Fishing them up | Gahz'ranka's ritual is the native model (§3.3); catches inside dungeons (§4) could fill "deep water" Codex pages | Zul'Gurub is not live; instance catches depend on §10 Q5 |
| Shore expansion | §7: Sunken Hollow, Alcaz Island, Riverglades' coast, the amphibious bodies and the Drowned City art and music | WoW assets by ID only (`D/brief.md`) |

## 10. Gaps and open questions

1. **Raid IDs.** Barrow Deeps and Hyjal Summit have no map or encounter rows in 71139. Re-fetch DungeonEncounter and Map after the 9 Dec patch, and check map 3002 and area 17852 "Hyjal Crater" then.
2. **Which set fires.** Capture `ENCOUNTER_END` in Blackfathom (2910-2916 or 2761-2767), Sunken Temple (3582-3589 or 486-493) and Gnomeregan (2768-2772).
3. **Drowned City displays.** Min'loth's serpent form (NPC 260274) has no display in any source. Primeval Elemental is 129945 (DBM) or 143898 (Curator). Zin'aka's role is unknown: a guide calls it a boss, but it has no encounter row.
4. **What swims in dungeon water.** The Drowned City, Excavation Site and "City of Dalaran" reports give no species. The Dalaran report is not even pinned to the dungeon. Capture a fishing session in each, and tell the instance from its same-named exterior by map ID (`GetInstanceInfo`).
5. **Instance catches and the GDD pause.** The tank sim pauses in instances (`D/gdd.md:133,283`). Do catches made inside count at catch time? This needs an owner decision plus the R1 probes P18 and P13 (`D/gdd.md:804,809`).
6. **Zul'Gurub's return.** A raid return in 2027 is reported but unnamed [9]. Until Zul'Gurub opens, Gahz'ranka is data only.
7. **Model quality.** Curator's NPC → display links are CMaNGOS-derived and imperfect (`R/wow-assets.md:121`; for example Lord Skwol → hydra). Every boss likeness must pass the model probe before use.
8. **Item names.** Names such as Skum's Bucket and Gill's Gills come from AtlasLoot (L). Check them against in-game tooltips.
9. **Rare detection.** Whether GUIDs on target and mouseover are secret inside instances is untested.

## Appendix A. Instance roster (generated)

Generated by `IB/make_roster.py` from `EJ`. Format: encounter ID, DB2 name, then the NPC ID in parentheses (LEAD). Bosses are in DB2 order and the names are DB2's (see §1 for live names). The full join, with displays and per-row sources, is `IB/work/encounter_join.tsv`.

**Forever dungeons (new)**

| Map | Instance | Encounters: ID name (NPC) |
|---|---|---|
| 3065 | The Hall of Thanes | 3493 Faldrim Anvilmar (261306) · 3495 Infurnus (261316) · 3494 Plunder (261311) · 3496 Durgen Dirgehammer (261319) |
| 2999 | Ruins of Lordaeron | 3353 Witherfang (250483) · 3357 The Abandoned (250631) · 3355 The Butcher (250660) · 3408 Lordaeron Captain (255699) · 3411 Viktor the Vile (256035) · 3412 Bjork (256097) · 3354 Rath'mael (250657) |
| 2998 | Excavation Site: Wetlands | 3480 Saltspine (260322) · 3481 Shadetooth (260325) · 3644 Highland Horror (260808) · 3482 Relic Guardian (260326) |
| 2959 | City of Dalaran | 3298 Arcane Anomaly (245999) · 3299 Fel Ancient (246003) · 3300 Mana Devourer (246008) · 3301 Mana Elemental (246016) · 3302 Unstable Sentinel (246017) · 3310 Lyn the Ignored (247032) · 3311 Atrexis the Grave Knight (247126) · 3312 Mana Wraith (246931) · 3303 Shade of the Archmage (246020) |
| 2970 | The Drowned City | 3474 Zul'Alai (258905) · 3475 Var'Taka (258924) · 3476 Captain Dreadrise (260042) · 3478 Deathless Guardians (260202) · 3511 Primeval Elemental (263886) · 3479 Min'loth the Serpent (260243) |
| 3039 | Krol'dok Stronghold | 3450 Slavecrusher Grox (258966) · 3452 Twilight Commander Zarmok (258972) · 3453 Handler Ashka (259281) · 3449 Nar'gurk (258964) · 3451 Overseer Mugg (258968) |
| 2994 | Alcaz Prison | 3403 Overseer Wrex (255391) · 3410 Tidemistress Ca'zass (255997) · 3418 Katerina the Cleaner (257016) · 3415 The Questioner (256236) · 3409 Blazeroar (255702) |
| 2974 | Blackmaw Hold | 3315 Withermaw (247195) · 3316 Impaan the Imprisoner (247206) · 3327 Elder Shaman Bloodmane (247209) · 3322 Bonesnout the Unbroken (247198) · 3334 Varrox Bleakhoof (247234) · 3323 Blackmaw Behemoth (247207) · 3336 Unbound Spirit (247231) |
| 3001 | The Shaper's Terrace | 3498 Titanosaur (253201) · 3499 Ravasaur Hunters · 3500 Thunderhoof (261812) · 3501 Venomridge (261813) · 3507 Direhorn Matriarch (262127) · 3503 Cinder (261974) · 3504 King Op (261993) · 3597 Snowtalon (262297) · 3505 Bolt (262081) · 3600 Vitrix (272561) · 3502 Nanaya (261809) |

**Returning classic dungeons**

| Map | Instance | Encounters: ID name (NPC) |
|---|---|---|
| 389 | Ragefire Chasm | 2732 Oggleflint (11517) · 2733 Taragaman the Hungerer (11520) · 2734 Jergosh the Invoker (11518) · 2735 Bazzalan (11519) |
| 43 | Wailing Caverns | 585 Lady Anacondra (3671) · 586 Lord Cobrahn (3669) · 587 Kresh (3653) · 588 Lord Pythas (3670) · 589 Skum (3674) · 590 Lord Serpentis (3673) · 591 Verdan the Everliving (5775) · 592 Mutanus the Devourer (3654) |
| 36 | Deadmines | 2741 Rhahk'Zor (644) · 2742 Sneed (642,643) · 3676 Miner Johnson (3586) · 2743 Gilnid (1763) · 2744 Captain Greenskin (647) · 2745 Mr. Smite (646) · 2746 Cookie (645) · 2747 Edwin VanCleef (639) |
| 33 | Shadowfang Keep | 2748 Rethilgore (3914) · 2749 Razorclaw the Butcher (3886) · 2750 Baron Silverlaine (3887) · 2751 Commander Springvale (4278) · 2752 Odo the Blindwatcher (4279) · 2753 Fenrus the Devourer (4274) · 2754 Wolf Master Nandos (3927) · 2755 Archmage Arugal (4275) |
| 34 | Stormwind Stockade | 2756 Targorr the Dread (1696) · 2757 Kam Deepfury (1666) · 2758 Hamhock (1717) · 2759 Dextren Ward (1663) · 2760 Bazil Thredd (1716) |
| 48 | Blackfathom Deeps | Forever set (DBM: "2910-2916 is Forever"): 2916 Ghamoo-ra (4887) · 2915 Lady Sarevess (4831) · 2914 Geilhast (6243) · 2913 Lorgus Jett (12902) · 2912 Old Serra'kis (4830) · 2911 Twilight Lord Kelris (4832) · 2910 Aku'mai (4829)<br>alt 5-player set (diff 201): 2761 Ghamoo-ra (4887) · 2762 Lady Sarevess (4831) · 2763 Geilhast (6243) · 2764 Lorgus Jett (12902) · 2765 Old Serra'kis (4830) · 2766 Twilight Lord Kelris (4832) · 2767 Aku'mai (4829)<br>SoD raid set (diff 198, not Forever): 2694, 2697, 2699, 2704, 2710, 2825, 2891 |
| 47 | Razorfen Kraul | 2773 Roogug (6168) · 2774 Aggem Thorncurse (4424) · 2775 Death Speaker Jargba (4428) · 2776 Overlord Ramtusk (4420) · 2777 Agathelos the Raging (4422) · 2778 Charlga Razorflank (4421) |
| 90 | Gnomeregan | 5-player set: 2769 Viscous Fallout (7079) · 2770 Electrocutioner 6000 (6235) · 2771 Crowd Pummeler 9-60 (6229) · 2772 Mekgineer Thermaplugg (7800) · 2768 Grubbis (7361)<br>SoD raid set (diff 198): 2925, 2928, 2899, 2927, 2935, 2940 |
| 189 | Scarlet Monastery | 444 Interrogator Vishas (3983) · 2779 Bloodmage Thalnos (4543) · 446 Houndmaster Loksey (3974) · 447 Arcanist Doan (6487) · 448 Herod (3975) · 449 High Inquisitor Fairbanks (4542) · 450 High Inquisitor Whitemane (3977,3976) |
| 129 | Razorfen Downs | 2780 Tuten'kash (7355) · 2781 Plaguemaw the Rotting (7356) · 2782 Mordresh Fire Eye (7357) · 2783 Ragglesnout (7354) · 2784 Glutton (8567) · 2785 Amnennar the Coldbringer (7358) |
| 70 | Uldaman | 547 Revelosh (6910) · 548 The Lost Dwarves (6906,6907,6908) · 549 Ironaya (7228) · 1887 Obsidian Sentinel (7023) · 551 Ancient Stone Keeper (7206) · 552 Galgann Firehammer (7291) · 553 Grimlok (4854) · 554 Archaedas (2748) |
| 209 | Zul'Farrak | 593 Hydromancer Velratha (7795) · 594 Gahz'rilla (7273) · 595 Antu'sul (8127) · 596 Theka the Martyr (7272) · 597 Witch Doctor Zum'rah (7271) · 598 Nekrum Gutchewer (7796,7275) · 599 Shadowpriest Sezz'ziz (7796,7275) · 600 Chief Ukorz Sandscalp (7267) |
| 349 | Maraudon | 422 Noxxion (13282) · 423 Razorlash (12258) · 427 Tinkerer Gizlock (13601) · 424 Lord Vyletongue (12236) · 425 Celebras the Cursed (12225) · 426 Landslide (12203) · 428 Rotgrip (13596) · 429 Princess Theradras (12201) |
| 109 | Sunken Temple | set A (diff 0; DBM: "TODO: Verify"): 3582 Atal'alarion (8580) · 3583 Avatar of Hakkar (8443) · 3584 Shade of Eranikus (5709) · 3585 Hazzas (5722) · 3586 Morphaz (5719) · 3587 Weaver (5720) · 3588 Dreamscythe (5721) · 3589 Jammal'an the Prophet (5710)<br>set B (diff 201): 492 Avatar of Hakkar (8443) · 488 Jammal'an the Prophet (5710) · 486 Dreamscythe (5721) · 487 Weaver (5720) · 490 Morphaz (5719) · 491 Hazzas (5722) · 493 Shade of Eranikus (5709) · 2814 Atal'alarion (8580)<br>SoD raid set (diff 215): 2952, 2953, 2954, 2955, 2956, 2957, 2958, 2959 |
| 230 | Blackrock Depths | 227 High Interrogator Gerstahn (9018) · 228 Lord Roccor (9025) · 229 Houndmaster Grebmar (9319) · 230 Ring of Law (9028,9031,9029,9030,9032,9027) · 231 Pyromancer Loregrain (9024) · 232 Lord Incendius (9017) · 233 Warder Stilgiss (9041) · 234 Fineous Darkvire (9056) · 235 Bael'Gar (9016) · 236 General Angerforge (9033) · 237 Golem Lord Argelmach (8983) · 238 Hurley Blackbreath (9537) · 239 Phalanx (9502) · 240 Ribbly Screwspigot (9543) · 241 Plugger Spazzring (9499) · 2791 The Vault · 242 Ambassador Flamelash (9156) · 243 The Seven (9035,9039,9040,9037,9034,9038,9036) · 244 Magmus (9938) · 2789 Princess Moira Bronzebeard (8929) · 2790 Emperor Dagran Thaurissan (9019) |
| 229 | Blackrock Spire | 267 Highlord Omokk (9196) · 268 Shadow Hunter Vosh'gajin (9236) · 269 War Master Voone (9237) · 270 Mother Smolderweb (10596) · 271 Urok Doomhowl (10584) · 272 Quartermaster Zigris (9736) · 274 Halycon (10220) · 273 Gizrul the Slavener (10268) · 275 Overlord Wyrmthalak (9568) · 3062 Pyroguard Emberseer (9816) · 3063 Warchief Rend Blackhand (10339,10429) · 3068 The Beast (10430) · 3069 General Drakkisath (10363) · 3070 Lord Valthalak (16042) |
| 429 | Dire Maul | 343 Zevrim Thornhoof (11490) · 344 Hydrospawn (13280) · 345 Lethtendris (14327) · 2792 Pusillin (14354) · 346 Alzzin the Wildshaper (11492) · 350 Tendris Warpwood (11489) · 347 Illyanna Ravenoak (11488) · 348 Magister Kalendris (11487) · 349 Immol'thar (11496) · 361 Prince Tortheldrin (11486) · 362 Guard Mol'dar (14326) · 363 Stomper Kreeg (14322) · 364 Guard Fengus (14321) · 365 Guard Slip'kik (14323) · 366 Captain Kromcrush (14325) · 367 Cho'Rush the Observer (14324) · 368 King Gordok (11501) · 2793 Lord Hel'nurath (14506) · 2794 Tsu'zee (11467) |
| 329 | Stratholme | 473 Hearthsinger Forresten (10558) · 474 Timmy the Cruel (10808) · 476 Malor the Zealous (11032) · 475 Cannon Master Willey (10997) · 477 Archivist Galford (10811) · 478 Balnazzar (10813) · 472 The Unforgiven (10516) · 479 Baroness Anastari (10436) · 480 Nerub'enkan (10437) · 481 Maleki the Pallid (10438) · 482 Magistrate Barthilas (10435) · 483 Ramstein the Gorger (10439) · 484 Baron Rivendare (10440) · 2795 Black Guard Swordsmith (11121) · 2796 Crimson Hammersmith (11120) · 2797 Ezra Grimm (11058) · 2798 Postmaster Malown (11143) · 2799 Skul (10393) · 2800 Stonespine (10809) |
| 289 | Scholomance | 2805 Kirtonos · 2804 Jandice Barov (10503) · 2811 Rattlegore (11622) · 2809 Marduk Blackpool (10433) · 2813 Vectus (10432) · 3055 Kormok (16118) · 2810 Ras Frostwhisperer · 2803 Instructor Malicia (10505) · 2802 Doctor Theolen Krastinov (11261) · 2808 Lorekeeper Polkelt (10901) · 2812 The Ravenian (10507) · 2807 Lord Alexei Barov (10504) · 2806 Lady Illucia Barov (10502) · 2801 Darkmaster Gandling (1853) |

**Raids live from 9 Dec 2026**

| Map | Instance | Encounters: ID name (NPC) |
|---|---|---|
| 249 | Onyxia's Lair | 1084 Onyxia (10184) |

**Classic raids in client data, not announced for Forever**

| Map | Instance | Encounters: ID name (NPC) |
|---|---|---|
| 309 | Zul'Gurub | 785 High Priestess Jeklik (14517) · 784 High Priest Venoxis (14507) · 786 High Priestess Mar'li (14510) · 787 Bloodlord Mandokir (11382,14988) · 788 Edge of Madness (15083) · 789 High Priest Thekal (14509,11348,11347) · 790 Gahz'ranka (15114) · 791 High Priestess Arlokk (14515) · 792 Jin'do the Hexxer (11380) · 793 Hakkar (14834) |
| 409 | Molten Core | 663 Lucifron (12118) · 664 Magmadar (11982) · 665 Gehennas (12259) · 666 Garr (12057) · 667 Shazzrah (12264) · 668 Baron Geddon (12056) · 669 Sulfuron Harbinger (12098) · 670 Golemagg the Incinerator (11988) · 671 Majordomo Executus (12018) · 672 Ragnaros (11502) · 3018 The Molten Core |
| 469 | Blackwing Lair | 610 Razorgore the Untamed (12435) · 611 Vaelastrasz the Corrupt (13020) · 612 Broodlord Lashlayer (12017) · 613 Firemaw (11983) · 614 Ebonroc (14601) · 615 Flamegor (14601,11981) · 616 Chromaggus (14020) · 617 Nefarian (11583) |
| 509 | Ruins of Ahn'Qiraj | 718 Kurinnaxx (15348) · 719 General Rajaxx (15341) · 720 Moam (15340) · 721 Buru the Gorger (15370) · 722 Ayamiss the Hunter (15369) · 723 Ossirian the Unscarred (15339) |
| 531 | Ahn'Qiraj Temple | 709 The Prophet Skeram (15263) · 710 Silithid Royalty (15544,15511,15543) · 711 Battleguard Sartura (15516) · 712 Fankriss the Unyielding (15510) · 713 Viscidus (15299) · 714 Princess Huhuran (15509) · 715 Twin Emperors (15276,15275) · 716 Ouro (15517) · 717 C'thun (15589,15727) |
| 533 | Naxxramas | 1107 Anub'Rekhan (15956) · 1110 Grand Widow Faerlina (15953) · 1116 Maexxna (15952) · 1117 Noth the Plaguebringer (15954) · 1112 Heigan the Unclean (15936) · 1115 Loatheb (16011) · 1113 Instructor Razuvious (16061) · 1109 Gothik the Harvester (16060) · 1121 The Four Horsemen (16062,16063,16064,16065) · 1118 Patchwerk (16028) · 1111 Grobbulus (15931) · 1108 Gluth (15932) · 1120 Thaddius (15928) · 1119 Sapphiron (15989) · 1114 Kel'Thuzad (15990) |

**Season of Discovery leftovers and unidentified maps**

| Map | Instance | Encounters: ID name (NPC) |
|---|---|---|
| 2784 | Demon Fall Canyon | 3023 Grimroot (226923) · 3028 Destructor's Wraith (228022) · 3029 Zilbagob (226922) · 3030 Pyranis (227140) · 3024 Diathorus the Seeker (227019) · 3031 Hellscream's Phantom (227028) · 3080 Azgaloth (232632) |
| 2875 | Karazhan Crypts | 3141 Harbinger of Sin · 3146 Creeping Malison · 3144 Three Little Wolves · 3145 Dark Rider · 3143 Kharon · 3152 Unk'omon · 3168 Hans and Greta · 3169 The Ugly Goblin · 3170 Kaigy Maryla · 3171 Sairuh Maryla · 3172 Barian Maryla |
| 2789 | The Tainted Scar | 3026 Lord Kazzak |
| 2791 | Storm Cliffs | 3027 Azuregos |
| 2804 | The Crystal Vale | 3079 Prince Thunderaan |
| 2832 | Nightmare Grove | 3111 Emeriss · 3112 Lethon · 3113 Taerar · 3114 Ysondre |
| 2856 | Scarlet Enclave | 3185 Balnazzar (240811) · 3187 Beatrix (240812) · 3196 Beastmaster (241906,240794) · 3186 Solistrasza (238954) · 3197 Mason (241021) · 3188 Reborn Council (240795,240809,240810) · 3190 Lillian Voss (243021) · 3189 Caldoran (241006) |
| 2921 | Naxxramas | 3296 Spirit of Mograine |
| 2720 | The Searing Basin | 3025 Testwerk |
| 3002 | ? | 3369 Deathulus · 3371 Crushfist Bloodbreaker |
| 13 | Test Dungeon | 3078 Rahuz |
| 0 | Eastern Kingdoms | 3061 No Longer in Use |

## Sources

Client data (V), fetched 2026-12-01 for build 1.60.1.71139 and stored under `IB/dl/` or `SCR/wow-assets/dl/`:
- DungeonEncounter: https://wago.tools/db2/DungeonEncounter/csv?build=1.60.1.71139 (376 rows)
- Map: https://wago.tools/db2/Map/csv?build=1.60.1.71139
- AreaTable: https://wago.tools/db2/AreaTable/csv?build=1.60.1.71139
- LFGDungeons: https://wago.tools/db2/LFGDungeons/csv?build=1.60.1.71139
- Difficulty: https://wago.tools/db2/Difficulty/csv?build=1.60.1.71139
- CreatureDisplayInfo: https://wago.tools/db2/CreatureDisplayInfo/csv?build=1.60.1.71139
- CreatureModelData: https://wago.tools/db2/CreatureModelData/csv?build=1.60.1.71139
- Item and ItemSparse: https://wago.tools/db2/Item/csv?build=1.60.1.71139 and https://wago.tools/db2/ItemSparse/csv?build=1.60.1.71139
- JournalEncounter, JournalInstance and JournalEncounterCreature: `{"errors":"Table not found."}` from the same URL pattern
- Model file names: the community listfile at `SCR/wow-assets/listfile-community/community-listfile-withcapitals.csv`

Web sources:
1. The client DB2 exports listed above (V)
2. Blizzard, "Explore the New Dungeons of World of Warcraft: Forever": https://news.blizzard.com/en-us/article/24301455 (V for what Blizzard announced)
3. Blizzard, "World of Warcraft: Forever Raid Overview: Locations, Raid Sizes, and Attunement" (posted Oct 20): https://worldofwarcraft.blizzard.com/news/24303009 (V)
4. warcraft.wiki.gg, "World of Warcraft: Forever" (dungeon tables, raids, end-of-beta event): https://warcraft.wiki.gg/wiki/World_of_Warcraft:_Forever (L)
5. warcraft.wiki.gg, "Gahz'ranka": https://warcraft.wiki.gg/wiki/Gahz%27ranka (L)
6. warcraft.wiki.gg, "Forever fishing techniques" (Rack and Hut sources; Ravaged Fishing Pole from Lord Angler): https://warcraft.wiki.gg/wiki/Forever_fishing_techniques (L)
7. Method, "The Drowned City WoW Forever Dungeon Guide" (boss order and mechanics, the rares Umbra and Gill, loot names): https://www.method.gg/wow-forever/dungeons/the-drowned-city (L)
8. Icy Veins, "Warcraft Forever reveals 2 new raids and teases legendary": https://www.icy-veins.com/wow-forever/news/warcraft-forever-reveals-2-new-raids-and-teases-legendary/ (L)
9. BlizzardWatch, Forever zones, dungeons and raids (spring and summer 2027 raids), seen only in a search summary: https://blizzardwatch.com/2026/09/13/know-world-warcraft-forevers-new-zones-quests-dungeons-raids/ (L, unread)
10. Web search summary, 2026-12-01, query `WoW Forever "Drowned City" dungeon naga bosses`. One unidentified guide listed "Zul'Alai, Zin'aka, Var'Taka". The candidate pages were https://www.warcrafttavern.com/forever/guides/the-drowned-city/ and https://www.icy-veins.com/wow-forever/drowned-city-guide (L, unread)

Installed Forever addons (`AO/`, client 1.60.1.71139; their code is V for what it does, their data is L):
- DBM-Party-Forever r273: one mod per boss with `SetEncounterID` / `SetModelID` / `SetZone`, and a TOC listing the 9 maps.
- DBM-Party-Vanilla and DBM-Raids-Vanilla: `IsForever()` branches and comments marking the Forever encounter IDs.
- AtlasLootContinued_DungeonsAndRaids `data-forever.lua`: Forever loot tables with npcIDs.
- Curator `Data/*.lua`: 79 albums with QuestieDB Forever creature IDs and displays; `Rares.lua`.
- QuestieDB 1.1.7 `QuestieDB_Forever.toc`: baked base64 NPC records.
- LittleWigs_Forever: a TOC only, with no boss modules.

Other Forever addons (L):
- OneCast 1.2.7 (`OC/`): zone fishing levels from players' reports, `INSTANCE_ZONES`, camp blueprint sources, Classic odds.
- The Fishing Log 1.1.6 (`TFL/`): the fish-zone list.

Sibling documents:
- `R/README.md` (gap 8, P6, secret values)
- `R/forever-fishing.md` (zone bands, the Rack and Hut, the Ravaged Fishing Pole, the City of Dalaran coin, pool 180369)
- `R/wow-assets.md` (display palette, loading screens, music)
- `R/competitor-addons.md` (`ENCOUNTER_END` live, `BOSS_KILL`)
- `R/curator-addon.md` (secret success flag)
- `R/forever-api.md` (`CHAT_MSG_LOOT`, restrictions)
- `D/gdd.md` (visitors, Lurker, companions, relic sets, pauses, P13/P18)
- `D/owner-forks.md` and `D/brief.md` (the owner's decisions)

Scripts and outputs (`IB/`): `parse_curator.py`, `resolve_displays.py`, `parse_atlasloot.py`, `join_encounters.py`, `make_roster.py`; `work/curator_cards.tsv`, `work/displays.tsv`, `work/extra_displays_resolved.tsv`, `work/atlasloot_forever_checked.tsv`, `work/encounter_join.tsv`, `work/roster.md`.
