# Boss, rare and shore assets in the Forever client

Date: 2026-12-01 · Status: research

## Summary

- **No client table maps bosses to models; four installed addons do.** Forever's Creature table has 189 rows, 137 of them companion pets, and there are no Encounter Journal tables. The Creature → CreatureDisplayInfo → CreatureModelData join therefore finds no boss (§1.2). DBM-Party-Forever, Curator, RareScanner and AtlasLoot map NPCs to display IDs. Every aquatic display they name exists in 71139, and where several sources cover a vanilla boss they agree. Display → model is **V**; boss → display is **L**.
- **Encounter IDs for the GDD's relic sets are in DungeonEncounter 71139 (part of P13).** Examples: Aku'mai 2910 / 2767 / 2891, Mutanus 592, Gahz'ranka 790, Hydrospawn 344, Cookie 2746, and Forever's Var'Taka 3475, Tidemistress Ca'zass 3410 and Saltspine 3480. Blackfathom has three ID sets, and which one `ENCOUNTER_END` sends is still P13 (§2). **V/L**
- **23 aquatic bosses and named sea creatures have drawable displays (§3).** Most reuse a stock model and a shared skin; Aku'mai's silver hydra skin is used by no other display. Six Forever-only models sit behind one or two displays each: Var'Taka's naga lord (144487), the Primeval Elemental (129945 per DBM, 143898 per Curator), Zin'aka the toothless shark (143835), Umbra the blue-black murloc (144022) and Gill the gilgoblin (144023). **V/L**
- **The Drowned City is less aquatic than its name.** Its final boss, "Min'loth the Serpent", has a troll display in both DBM and Curator. AtlasLoot gives him a second NPC ID whose display is unknown (§3.2). **L**
- **Giants need shrinking, and the client already makes miniatures.** At display scale Gahz'rilla and Gahz'ranka stand about 15 yd, Gul'gash 13 and Aku'mai 10, while Rotgrip and Zin'aka run 24-29 yd long. The client's own Baby Shark pet (15661) is the full `Shark.M2` at display scale 0.2 (§4). **V**; the per-boss factors are **I**
- **Aquatic pets have real names in the client:** four frogs, a toad, eight baby murlocs (Murky, Murki and Gurky among them), the Baby Shark and Forever's Frog Familiar (148792) (§4.1). **V**
- **Shore animations come from the 71139 model files, not from guesses (§5).** Every shore species stands, walks, runs and swims, except as follows. The sea lion cannot walk (it shuffles, sits and sleeps), and the seagull flies, hovers, sits and pecks. Crocolisks and makrura can Sleep (bask), naga can Emerge, Kneel and Work, and the gilgoblin can sit, sleep, eat, loot and **fish**. No crab, turtle, frog or murloc has a sit, sleep or dig animation. Presence is **V**; the names are **L**.
- **Two GDD flags (§5.2).** The kelp tender's kelp elemental (D/gdd.md:535) has no walk, run or swim: only Stand, Submerge and Emerge. Critter fish (`Fish.m2`, piranha, FishBasic) walk and run but have no swim animation. **V**
- **"Unknown" sea creatures ship, but without a skin (§7).** Seahorse, pufferfish, goldfish, stingray, whale shark, hermit crab, deep-sea crab, baby octopus and two eels are all in 71139. Each needs a creature-skin slot that no display fills, so by fileID they probably draw untextured. The 11 critter fish ship with built-in textures. File presence is **V**; the rendering is **I**.
- **Shore props in 71139 (§6.1).** Present: palms (Durotar, including fallen and floating; Badlands), seashells and makrura shells, beach rocks, barnacles, anemones, urchins, driftwood, docks, swamp water huts, a lighthouse, nets, fish traps, eggs and nests, a Cataclysm beach set (bucket, parasol, shovel, towel, chair) and the Tuskarr turtle boat. Not in 71139: Legion murloc huts, Uldum and Sholazar palms, Vashj'ir shells. No tide-pool or sea-creature egg model exists by name. **V/I**
- **Sand and foam textures (§6.2):** vanilla shore tilesets ship at 1024². Forever's own liquids add "c60" swamp wave and rim textures (256-512²), plus 12fx shore and foam frames at 2048² (5.6-16.8 MB each). **V**
- **Backdrops and boss art (§8).** Forever's LoadingScreens give a screen to Wailing Caverns, the Deadmines, Zul'Farrak, Zul'Gurub, Maraudon, Dire Maul, Alcaz Prison and the Excavation Site. 17 Encounter Journal portraits of water-dungeon bosses, LFG icons and boss achievement icons are Listed, with no Forever user. Every art field in Forever's LFGDungeons table is 0. **V**/Listed
- **Frames and effects (§9).** Forever loads the BossBanner toast, and its target frame uses the winged gold and silver boss frames (Blizz). Curator calls `SetSpellVisualKit` in Forever (A): kit 2896 (a water cyclone) and kit 6375 (a level-up burst), on an invisible carrier (display 11686). 71139 also holds kits for bubbles, riptide, water waves, a dread-shark impact and a fishing altar. **V**
- **Fishing already touches dungeons (§10).** Gelihast, a Blackfathom murloc boss, drops the Fishing Rack blueprint. In Classic, Gahz'ranka "must be fished up" in Zul'Gurub, which is not yet confirmed for Forever. Forever has the titles "Master Angler" (1313) and "Bloodsail Admiral" (144). **V/L**
- **Next step:** run the §11 probes. They add these IDs to the display probe, compare `GetActiveBoundingBox` results, check animations with `PlayerModel:HasAnimation`, screenshot the two source conflicts and capture one `ENCOUNTER_END` per dungeon.

## 1. Method, grades and premise check

### 1.1 Tags, grades and path keys

| Tag | Means |
|---|---|
| **V** VERIFIED | A 71139 DB2 row [1][2], the bytes of a 71139 client file [3], or a primary source line (an installed addon's or Blizzard's code) |
| **L** LEAD | Community data: an addon's NPC → display table (built from CMaNGOS or QuestieDB: `AO/Curator/Data/Blackfathom.lua:1`), wiki pages [4][5], forum notes |
| **I** INFERRED | My reading or arithmetic; each one is a probe candidate (§11) |

"Drawn by" grades follow R/wow-assets.md:31-35:
- **A** is a Forever-native addon (TOC `16001` only) drawing at the cited line.
- **B** is a multi-client addon.
- **Blizz** is Forever's own UI.
- **DB2** means the ID exists in a 71139 client table; **Listed** means it appears only in ManifestInterfaceData or the atlas tables. Both are **V** for existence and **I** for whether it renders.

The draw sites, all **V**:
- Curator: `actor:SetModelByCreatureDisplayID` at `AO/Curator/UI/Card.lua:478` (A).
- RareScanner: `ModelView:SetDisplayInfo` at `AO/RareScanner/RareScanner.lua:652,772` (A).
- DBM-GUI: `bossPreview:SetDisplayInfo(mod.modelId)` at `AO/DBM-GUI/modules/MainFramePrototype.lua:729`. Its TOC lists nine clients (B).
- AtlasLoot: `SetDisplayInfo` at `AO/AtlasLootContinued/GUI/ModelFrame.lua:49`. Its Camelot TOC lists 16000, 16001 and 120100 (B).

**Path keys** (each expands to an absolute path):
- `AO/` = `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/`
- `UI/` = `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/`
- `FA/` = `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/`
- `SC/` = `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/` (the wow-assets topic's 71139 CSVs, reused)
- `BS/` = `/home/corey/.cache/azeroth-aquarium-scratch/boss-and-shore-assets/` (this topic: `dl/`, `m2/`, `out/`, `tools/`)
- `R/` = `/home/corey/projects/azeroth-aquarium/docs/research/`
- `D/` = `/home/corey/projects/azeroth-aquarium/docs/design/`

Source letters in the boss tables:
- **C** = Curator `AO/Curator/Data/`
- **D** = DBM `AO/DBM-Party-*` or `AO/DBM-Raids-Vanilla/`
- **A** = AtlasLoot `AO/AtlasLootContinued_DungeonsAndRaids/`
- **R** = RareScanner `AO/RareScanner/Tables/NpcInfoTables.lua`

### 1.2 Premise check

| Premise in the task | Finding |
|---|---|
| Join Creature → CreatureDisplayInfo → CreatureModelData for bosses | **Not possible.** Creature 71139 has 189 rows: 137 have type 12 (companion pets), and the rest are not dungeon bosses [2]. The NPC → display link comes from four addons, cross-checked (§3). **V** |
| Encounter data from the Journal | JournalEncounter, JournalEncounterCreature, JournalInstance and JournalEncounterSection return `{"errors":"Table not found."}` for 71139 [1]. DungeonEncounter exists (376 rows), but all 376 have `SpellIconFileID` 0 [1]. **V** |
| Raid and dungeon icons from client data | Forever's LFGDungeons has 76 rows, and **every** `IconTextureFileID`, `PopupBgTextureFileID` and `RewardsBgTextureFileID` is 0. New dungeons appear as rows 3267-3275 with names only [1]. The art exists only as manifest files (§8.2). **V** |
| Animation support from CreatureModelData or AnimationData, "else client probe" | CreatureModelData holds no animation list. AnimationData has only IDs and fallbacks. The real list is each M2's sequence table. I read it from the 71139 files themselves [3], at the header offset 0x01C and in 64-byte records whose first field is the AnimationData ID [4]. The per-model animation lists are **V**; whether they play in a ModelScene still needs the probe (§11). |
| Shore props as GameObjectDisplayInfo fileIDs | GameObjectDisplayInfo covers spawnable objects only. Most beach doodads are placed by map tiles and have no DB2 row, so I tested each file's presence in 71139 directly (§1.3, §6). |
| "Murloc huts, tide pools, nests, eggs" exist | Vanilla murloc huts and tide pools have no named file in either listfile [6]. The Legion murloc huts are not in 71139 (§6). Eggs and nests exist only for raptors, wyverns, kodos, snakes and dragons (§6.1). **V/I** |

### 1.3 How file presence in 71139 was tested

- **Method:** `https://wago.tools/api/casc/<fileID>?version=1.60.1.71139` returns the file's bytes for that build [3]. 34 creature models are in `BS/m2/`, and 131 candidate props, textures and models are in `BS/m2/cand/`. The results are in `BS/out/presence.tsv`.
- **Controls** (all **V**):
  - A bogus `version=9.9.9.99999` returns a JSON error.
  - `Crab.m2` 123291 returns 354,244 bytes for 71139 but 137,714 for Classic Era 1.15.9.70576. So wago really filters by build.
  - The Legion murloc hut 1091580 returns 113,192 bytes for retail 12.1.7.71138 and an empty body for both 71139 and Classic Era.
  - The Kezan parasol 320489 returns 26,576 bytes for 71139 and an empty body for Classic Era.
- **Reading:** "present" means the file is served for 71139 (**V**). An empty body is "not served for 71139", read as absent (**I**).

## 2. Encounter IDs (the key for relic sets)

All IDs are DungeonEncounter 71139 rows, with their DifficultyID in brackets [1] (**V**; full join in `BS/out/encounters.tsv`). The DBM column shows what DBM registers. Which row `ENCOUNTER_END` fires in Forever is **L** until P13 (D/gdd.md:559,804).

| Instance (Map) | Boss (DB2 spelling) | 71139 rows (DifficultyID) | DBM registers (file:line) |
|---|---|---|---|
| Blackfathom Deeps (48) | Ghamoo-ra | 2916 (0), 2761 (201), 2697 (198) | 2761, 2916: `AO/DBM-Party-Vanilla/Classic/BlackfathomDeeps/GhamooRa.lua:9` |
|  | Lady Sarevess | 2915 (0), 2762 (201), 2699 (198) | 2762, 2915: `.../LadySerevess.lua:9` |
|  | Gelihast ("Geilhast" in 2914 and 2763) | 2914 (0), 2763 (201), 2704 (198) | 2763, 2914: `.../Gelihast.lua:9`; 2704: `AO/DBM-Raids-Vanilla/VanillaSoD_BFD/Gelihast.lua:8` |
|  | Old Serra'kis | 2912 (1), 2765 (201) | 2765, 2912: `.../OldSerrakis.lua:9` |
|  | Aku'mai | 2910 (1), 2767 (201), 2891 (198) | 2767, 2910: `.../Akumai.lua:9`; 2891: `AO/DBM-Raids-Vanilla/VanillaSoD_BFD/Akumai.lua:8` |
|  | Baron Aquanis | 2694 (198) only | none |
| Wailing Caverns (43) | Kresh; Mutanus the Devourer | 587; 592 | `AO/DBM-Party-Vanilla/Shared/WailingCaverns/Kresh.lua:9`; `.../MutanustheDevourer.lua:9` |
| Deadmines (36) | Cookie | 2746 | "2986, 2746 -- Retail Encounter ID (2746 is Forever)": `AO/DBM-Party-Vanilla/Shared/Deadmines/Cookie.lua:17`. 2986 has no 71139 row |
| Gnomeregan (90) | Viscous Fallout | 2769 (0), 2928 (198) | `mod:IsClassic() and 2769 or 378`: `AO/DBM-Party-Vanilla/Shared/Gnomeregan/ViscousFallout.lua:9` |
| Zul'Farrak (209) | Gahz'rilla; Hydromancer Velratha (a troll caster: display 6685, `TrollFemale_HD.m2`, `AO/Curator/Data/Zulfarrak.lua:35`) | 594; 593 | 594: `AO/DBM-Party-Vanilla/Shared/ZulFarrak/Gahzrilla.lua:9` |
| Maraudon (349) | Noxxion; Rotgrip | 422; 428 | `AO/DBM-Party-Vanilla/Shared/Maraudon/Noxxion.lua:9`; `.../Rotgrip.lua:9` |
| Dire Maul (429) | Hydrospawn | 344 | `AO/DBM-Party-Vanilla/Shared/DireMaul/Hydrospawn.lua:8` |
| Zul'Gurub (309) | Gahz'ranka | 790 | `AO/DBM-Raids-Vanilla/VanillaZG/Gahzranka.lua:20` |
| The Drowned City (2970) | Zul'Alai; Var'Taka; Captain Dreadrise; Deathless Guardians; Primeval Elemental; Min'loth the Serpent | 3474; 3475; 3476; 3478; 3511; 3479 | the same IDs: `AO/DBM-Party-Forever/TheDrownedCity/<Boss>.lua:5` |
| Alcaz Prison (2994) | Tidemistress Ca'zass | 3410 | `AO/DBM-Party-Forever/AlcazPrison/TidemistressCazass.lua:5` |
| Excavation Site: Wetlands (2998) | Saltspine | 3480 | `AO/DBM-Party-Forever/ExcavationSite/Saltspine.lua:7` |

- **The 198 rows** match DBM's Season of Discovery raid modules (`VanillaSoD_BFD`, `VanillaSoD_Gnomeregan`), so a Forever 5-player clear probably sends a 0/1 row or a 201 row. DBM registers both (**I**).
- **World bosses and rares have no encounter row.** Gul'gash, Lady Vespira and the like must be keyed by NPC ID: `UnitCreatureID` is `verified` in `FA/docs/api.json` [9].

## 3. Aquatic and amphibious bosses

### 3.1 Displays, models and size

Notes on the columns:
- Display → model, skin and Stand bounds are **V** [2][3]. Boss → display is **L**, from the sources listed in each row.
- "Skin" is the display's creature-skin texture. "Shared" counts the 71139 displays with the same model and skin.
- Size is the Stand animation's box × the display's `CreatureModelScale`, as height × longest side in yards. The box is the CreatureModelData GeoBox, whose height equals the M2 Stand bounds for all 34 models fetched (`BS/out/stand.tsv`).
- The ×3-yd column is `3 / largest dimension` (height included), the scale that would make a 3-yd spawnling (**I**; §4.2).

| Boss / creature | Display | Model (fileID); skin | Shared | Size (yd) | ×3 yd | Sources (file:line) |
|---|---|---|---|---|---|---|
| Aku'mai (BFD, final) | 2837 | Hydra 124581; HydraSkinSilver | **1 (unique)** | 9.9 × 16.8 | 0.18 | C `Blackfathom.lua:43` (mythic); D `Classic/BlackfathomDeeps/Akumai.lua:10`; A `data-forever.lua:1126` |
| Ghamoo-ra (BFD) | 5027 | SeaTurtle 125837; SeaTurtleSkinRed | 6 | 3.6 × 6.8 | 0.44 | C `Blackfathom.lua:37`; D `GhamooRa.lua:10`; A `:1008` |
| Lady Sarevess (BFD) | 4979 | Siren 125069; SirenSkinOrange | 5 | 3.7 × 3.1 | 0.81 | C `Blackfathom.lua:38`; D `LadySerevess.lua:10`; A `:1024` |
| Gelihast (BFD) | 1773 | Murloc 125024; SahauginskinOrange | 8 | 2.6 × 2.1 | 1.15 | C `Blackfathom.lua:39`; D `Gelihast.lua:10`; A `:1040` |
| Old Serra'kis (BFD) | 1816 | Threshadon 126153; ThreshadonSkinGreen | 3 | 6.9 × 10.5 | 0.29 | C `Blackfathom.lua:41`; D `OldSerrakis.lua:10`; A `:1107` |
| Baron Aquanis (BFD; only a DifficultyID 198 encounter row, §2) | 110 | WaterElemental 126426; WATERELEMENTALSKIN | 15 | 4.0 × 5.1 | 0.59 | A `data.lua:833` only |
| Kresh (WC) | 5126 | SeaTurtle; SeaTurtleSkinBlue | 9 | 2.4 × 4.6 | 0.66 | C `Wailing.lua:30`; D `Kresh.lua:10`; A `:437` |
| Mutanus the Devourer (WC, final) | 4088 | Murloc; SahauginskinWhite | 8 | 5.2 × 4.2 | 0.57 | C `Wailing.lua:38` (mythic); D `MutanustheDevourer.lua:10`; A `:503` |
| Cookie (Deadmines) | 1305 | Murloc; SahauginskinBlue | 10 | 1.7 × 1.4 | 1.76 | C `Deadmines.lua:33`; D `Cookie.lua:18`; A `:680` |
| Viscous Fallout (Gnomeregan) | 5497 | WaterElemental; WATERELEMENTALGREENSKIN | 16 | 3.5 × 4.4 | 0.68 | C `Gnomeregan.lua:43`; D `ViscousFallout.lua:10`; A `:1737` |
| Gahz'rilla (ZF) | 7271 | Hydra; HydraSkinWhite | 6 | 14.8 × 25.1 | 0.12 | C `Zulfarrak.lua:42` (legendary); D `Gahzrilla.lua:10`; A `:2761` |
| Gahz'ranka (ZG) | 15288 | Hydra; HydraSkinGreen | 2 | 14.8 × 25.1 | 0.12 | C `Zulgurub.lua:59`; D `VanillaZG/Gahzranka.lua:21`; A `data.lua:5698` |
| Noxxion (Maraudon) | 11172 | WaterElemental; green skin | 16 | 5.4 × 6.7 | 0.45 | C `Maraudon.lua:44`; D `Noxxion.lua:10`; A `:2852` |
| Rotgrip (Maraudon) | 13589 | Crocodile 123324; CrocodileSkinAlbino | 6 | 5.8 × 28.7 | 0.10 | C `Maraudon.lua:47`; D `Rotgrip.lua:10`; A `:2952` |
| Hydrospawn (Dire Maul) | 5489 | WaterElemental; WATERELEMENTALSKIN | 15 | 4.7 × 5.9 | 0.51 | C `Diremaul.lua:74`; D `Hydrospawn.lua:9`; A `:4320` |
| Tidemistress Ca'zass (Alcaz) | 4973 | Siren; SirenSkinBlue | 4 | 2.9 × 2.4 | 1.05 | C `Dalaran.lua:273`; D `AlcazPrison/TidemistressCazass.lua:6` |
| Saltspine (Excavation) | **144209** (Forever-only) | Crocodile; CrocodileSkinAlbino | 6 | 2.1 × 10.5 | 0.29 | C `Excavation.lua:36`; D `ExcavationSite/Saltspine.lua:8` |
| Var'Taka (Drowned City) | **144487** (Forever-only) | nagalord2 1889841; nagalord2_white | 2 (with 141192) | 3.6 × 2.7 | 0.84 | C `Dalaran.lua:139`; D `TheDrownedCity/VarTaka.lua:6` |
| Primeval Elemental (Drowned City) | **129945** (D) vs **143898** (C) | kelpelemental 2446341 (built-in textures) vs an unnamed model 7581795 with texture 7633970 | 1 each | 3.3 × 5.8 vs 6.6 × 10.5 | 0.52 / 0.29 | D `TheDrownedCity/PrimevalElemental.lua:6`; C `Dalaran.lua:141` (legendary). **Conflict: screenshot both** (§11) |
| Zin'aka (Drowned City) | **143835** (Forever-only) | ToothlessShark 382368 (built-in textures) | 1 | 8.3 × 23.8 | 0.13 | C `Dalaran.lua:136`; the GDD's Lurker is this display (D/gdd.md:542) |
| Umbra (Drowned City rare) | **144022** (Forever-only) | murlocblueblack 3983360; texture 3987167 | 1 | 1.3 × 1.1 | 2.33 | C `Dalaran.lua:134`; R `:520` |
| Gill (Drowned City rare) | **144023** (Forever-only) | Gilgoblin 368597 | 2 | 1.4 × 1.0 | 2.19 | C `Dalaran.lua:125`; R `:521` |
| Gul'gash (Riverglades, world) | 12812 | SeaGiant 125830; SeaGiantSkin01 + 02 | 18 | 12.9 × 14.0 | 0.22 | C `Zephras.lua:590` (mythic); R `:483` |
| *Reference residents* | 342 crab · 245 Frenzy · 1244 sea turtle | Crab 123291 · Frenzy 124004 · SeaTurtle 125837 | — | 1.0 × 2.0 · 1.8 × 3.2 · 2.4 × 4.6 | — | R/wow-assets.md:497-506 |

- **Unique vs generic (V), in three tiers** (models checked against Classic Era CreatureModelData [2]):
  - *Forever-only, near-unique models:* ToothlessShark 382368 (Zin'aka), kelpelemental 2446341 and the unnamed 7581795 (the two Primeval Elemental candidates), and `murlocblueblack` 3983360 (Umbra) have one display each. `nagalord2` 1889841 (Var'Taka, with 141192) and Gilgoblin 368597 (Gill) have two each.
  - *Stock model, unique skin:* Aku'mai (Hydra + HydraSkinSilver, a single display). Gahz'ranka's green hydra skin is shared by only two displays.
  - *Stock model and shared skin:* every other row. That includes Saltspine's Forever-only display 144209, a stock crocolisk, and Gul'gash's 12812, whose sea-giant skins all 18 sea-giant displays share.
- **Huge (longest side over 8 yd):** Gahz'rilla, Gahz'ranka, Rotgrip, Zin'aka, Aku'mai, Gul'gash, Old Serra'kis, Saltspine and the Curator version of the Primeval Elemental.
- **Not aquatic** despite the dungeon: Skum (WC encounter 589) is a thunder lizard. Its display is 4203 (A `data-forever.lua:463`), which is `ThunderLizard.M2` [2]. **L**

### 3.2 The Drowned City's other bosses (Forever-only; L)

Only Var'Taka and the Primeval Elemental are sea-creature models. The rest are all Forever-only displays [2]:
- Zul'Alai: 144475 (`TrollDire.m2`); C `Dalaran.lua:137`, D `ZulAlai.lua:6`.
- Captain Dreadrise: 142144 (`OrcMale_HD.m2`); C `:138`, D `:6`.
- Deathless Guardians: DBM 142268, but Curator's "Deathless Guardian" is 142276 (both `TrollMale_HD.m2`); a second conflict. C `:140`, D `DeathlessGuardians.lua:6`.
- Min'loth the Serpent: 142286 (`TrollMale_HD.m2`) in both C `:142` and D `MinloththeSerpent.lua:6`. AtlasLoot gives him two NPC IDs, `{260243, 260274}` (`A data-forever.lua:2041`), so the serpent may be a second form. Its display is **ID TBD from a client probe** (§11).

### 3.3 Forever's own sea-creature rosters (candidate tank members; L)

These are named NPCs in Curator albums for Forever-only places. Their NPC IDs are above 250000.

| Album (Curator file) | Creature: display (model) at line |
|---|---|
| Drowned City (`Dalaran.lua`) | Saltscale Muckdweller 983 (murloc) :113 · Bladetooth Frenzy 15101 :114 · Bound Elemental 5561 (water) :115 · Brinescale Explorer 4763 (naga) :116 · Brinescale Priestess 4974 and Sorceress 4975 (siren) :117-118 · Chasm Crawler 981 (crab) :120 · Makrura Snapper 2426 :126 · Mana-Rich Frenzy 14528 :127 |
| Riverglades, with Eastwind Shore (`Zephras.lua`) | Sand Crawler 5557 (crab) :354 · Hungry Crocolisk 1251 :358 · Mudfin Warrior 6759 (murloc) :360 · Murloc Tideskimmer 385 :361 · Jumbo Crawfish 1940 (makrura at 0.55) :376 · Murloc Oracle 486 :378 · Brineshell Clacker 2835 (makrura) :387 · Shore Crawler 999 (crab) :396 · Brineshell Snapper 2426 :448 · Monstrous Threshadon 992 :454 · Trapclaw 1939 (crab) :456 · Ghostmaw 2850 (crocolisk) :554 · Krek the Noxious **143766** (sea turtle, Forever-only) :555 · Old Rot-Chum 5243 (murloc) :557 |
| Zephras Isle (`Zephras.lua`) | Gustjumper 6296 and Musical Gustjumper 6297 (frogs) :19, :24 · Windsong Crawler **139449** (crab, Forever-only) :74 · The Lost One 14390 (threshadon) :251 |

The Riverglades list is a ready-made shore food chain: crabs, crawfish and makrura, murlocs, crocolisks and a threshadon, with Gul'gash on top. The Riverglades music set "Eastwind Shore" is already in R/wow-assets.md:451.

### 3.4 Aquatic rares and named elites (91 RareScanner rares and Curator cards of rarity 3+ in `BS/out/aquatic_rares.tsv`; L)

| Family | Rares: display (source line) |
|---|---|
| Naga lords and sirens | Lady Vespira 4982 (C `Darkshore.lua:145`, mythic; R `:351`) · Lady Zephris 4978 (C `Hillsbrad.lua:150`, mythic) · Lord Sinslayer 4762 (C `Darkshore.lua:143`) · Prince Nazjak 6763 (C `Arathi.lua:143`) · Tidelord Rrurgaz 15985 (C `Dustwallow.lua:155`) · Lady Sesspira 11261, General Fangferror 11257 (Azshara) · Lady Szallah 11262 (Feralas) · Lord Sakrasis 4910 (Stranglethorn) · Accursed Slitherblade 9135 (Desolace) |
| Murloc chiefs | Old Murk-Eye 5243 (C `Westfall.lua:120`) · Murkdeep 1079 (C `Darkshore.lua:144`) · Swamp Talker 5243 · Gilmorian 4920 · Gluggle 5286 · Burgle Eye 391 · Scargil 540 · Elder Finseer 1762 (R `:271`) |
| Makrura, turtles, hydras | Lord Angler 14257 · Diamond Head 1817 · Scalebeard 7046 · Ironback 7840 · Cranky Benj 5026 · Koartul 7837 (R `:226`) · Gesharahan 1397 · Trigore the Lasher 1092 · Lord Skwol 800 (C `Silithus.lua:133`) |
| Deep things | Blightsculler **146542** (threshadon, Forever-only display; R `:184`) · Needletooth 15234 (Frenzy; R `:120`) · Rippa 14528 · Princess Tempestria 14514 (water elemental; C `Winterspring.lua:122`) · Eck'alom 5561 · Kackle 2996, Ripscale 2549, Sewer Beast 2850 (crocolisks) |

## 4. Pets and spawnlings

### 4.1 Named aquatic pets (client Creature table; V)

| Creature (ID) | Display | Model, display scale |
|---|---|---|
| Tree Frog (7549), Wood Frog (7550), Dart Frog (7551), Island Frog (7552), Lifelike Toad (12419) | 6295, 901, 6296, 6297, 901 | `Frog.m2`, 1.0 |
| Blue / Purple / White / Pink / Green Baby Murloc (15356-15360) | 15393 / 15397 / 15398 / 15396 / 15394 | `BabyMurloc.m2`, 0.65 |
| Murky (15186), Murki (15361), Gurky (16069) | 15369 / 15395 / 15984 | `BabyMurloc.m2`, 0.65 |
| Baby Shark (15661) | 15595 | `Shark.M2`, **0.2** |
| Frog Familiar (268744) | **148792** (Forever-only) | `Frog.m2`, 1.0 |

### 4.2 Making a spawnling

- **Precedent (V).** Blizzard's Baby Shark is the adult `Shark.M2` at `CreatureModelScale` 0.2 [2]. A "spawnling" of a boss is the same idea applied at render time.
- **Method (I).**
  - Load the boss display, read `actor:GetActiveBoundingBox()`, then `actor:SetScale(target / longest side)`.
  - Both widget methods are in the dump (`FA/docs/api.json`, `FrameAPIModelSceneFrameActorBase`) [9].
  - Curator already sizes its card camera from bounding boxes (R/curator-addon.md:291-303).
  - The §3.1 factors are a planning guide only.
- **Unknown (probe).** Whether `SetModelByCreatureDisplayID` applies the display's `CreatureModelScale` is unknown. Displays 1305 and 4088 are the same `Murloc.m2` at ×1.3 and ×4.0, so comparing their bounding boxes settles it (§11).
- **The opposite problem.** Frogs stand 0.27 yd (`Frog.m2` Stand bounds) [3], so a frog needs scaling **up**.
- **2D fallback.** `SetPortraitTextureFromCreatureDisplayID(texture, displayID)` is `verified` in `FA/docs/api.json`. RareScanner calls it in Forever (`AO/RareScanner/Core/Plugins/ExplorerPlugin/RSExplorerMixin.lua:1158`, A). It gives every boss a round portrait with no 3D cost.

## 5. Shore habitat: animation support

### 5.1 Animation IDs in each 71139 model (V; names from [5], L)

✓ means Stand 0, Walk 4, Run 5, SwimIdle 41 and Swim 42 are all present. The full lists are in `BS/out/m2anims.tsv`.

| Species: model (fileID) | Example displays | Locomotion | Basking and rest | Dig, eat, work, fish | In and out of water | Other |
|---|---|---|---|---|---|---|
| Crab 123291 | 342, 979, 1938 | ✓ | none (Cower 225) | none | none | Jump 37-40, Sprint 143 |
| Hermit crab 1516642 (no display, §7) | — | ✓ | none | none | none | Cower |
| Sea turtle 125837 | 1244, 5126 | ✓ + SwimLeft, SwimRight, SwimBackwards 43-45, Walkbackwards 13 | none | none | none | MountSpecial 94 |
| Land turtle 126281 | 16259, 16360 | ✓ | none | none | none | |
| Frog 124008 | 6295-6297, 148792 | ✓ (10 sequences in all) | none | none | none | 0.27 yd tall |
| Murloc 125024 | 1079, 1305 | ✓ | none | none | none | throw set 107-112 |
| Baby murloc 125023 | 15369, 15393 | ✓ | none | Dance 69 | none | pet-battle set 742-754 |
| Blue-black murloc 3983360 | 144022 | ✓ + 43-45 | none | Dance 69, Flex 82 | none | CustomSpell01-04 213-216 |
| Makrura 124790 | 1246, 2835 | ✓ | **Sleep 100** | none | none | |
| Crocolisk 123324 | 1035, 144209 | ✓ | **Sleep 100** | none | none | Sprint, Cower |
| Naga male 125078 | 4763 | ✓ + 43-44 | WASit01 1194 | **Work 62, Kneel 114-116** | **Emerge 224** | Talk 60, Roar 74 |
| Siren 125069 | 4973 | ✓ + 43-45 | none | Work 62 | none | bow set |
| Naga lord 1889841 | 144487 | ✓ + 43-44 | none | Work 62 | none | |
| Gilgoblin 368597 | 144023 | ✓ + 43-45 | **SitGround 96-98, Sleep 99-101** | **Loot 50, Eat 61, Work 62, FishingCast 133, FishingLoop 134** | none | 282 sequences, Dance |
| Sea lion 125835 | 2428, 148716 | **no Walk or Run** (Shuffle 11-12); SwimIdle and Swim | **SitGround 96-98, Sleep 99-101** | Work 62 | none | Kneel 114-116 |
| Seagull 357812 | 145329, 148225 | Walk 4 only (RunLeft and RunRight 92-93); Swim 42, no SwimIdle | SitGround 96-98 | **Loot 50, LootHold 188, LootUp 189** | **Fly 135, Hover 193** | the fly set |
| Kelp elemental 2446341 | 129945 | **Stand only**: no Walk, Run or Swim | none | none | **Submerge 201, Submerged 202, Emerge 224** | spell set |
| Unnamed 7581795 | 143898 | **Stand only** | none | none | Submerge, Emerge | same set as the kelp elemental |
| Tuskarr 122738 | 21780, 21781 (Forever-only) | ✓ | SitGround 96-98 | FishingCast and FishingLoop 133-134 | none | **not recommended** (§5.2) |

### 5.2 What the lists mean for a shore

- **Basking** comes from SitGround or Sleep, which only the sea lion, gilgoblin, seagull (sit only), crocolisk and makrura have. Crabs, turtles, frogs and murlocs must bask in Stand (**V**/I).
- **Digging** has no animation in any shore model. Fake it with the gilgoblin's Loot or Work, the naga's Work or Kneel, the seagull's Loot, or a crab moving in and out of a prop (**I**).
- **Coming ashore:** naga have Emerge 224, and the kelp elemental and model 7581795 have Submerge, Submerged and Emerge (**V**).
- **An angler on the shore:** the gilgoblin (Gill, 144023: Forever-only and fully textured through its display) has FishingCast and FishingLoop. It can fish from a dock.
  - The Tuskarr model has them too, but its texture slots are character types 1, 6 and 2 [4].
  - Its two displays carry no textures and no extended display row [2], so it would probably draw blank (**I**).
- **GDD flag, the kelp tender (D/gdd.md:535):** its model cannot walk or swim. It should stand rooted, or "travel" by Submerge, then reappear, then Emerge (**V**/I).
- **GDD flag, critter fish:** `Fish.m2` 123947 and the critter piranha and basic fish have Walk and Run but **no Swim**. Request Walk or Run, not Swim, for those bodies (**V**).
- **Fallbacks:** AnimationData 71139 lists Swim 42 → Walk 4, SwimIdle 41 → Stand 0, Sleep 100 → SleepDown 99 and Emerge 224 → Birth 127 [1]. Whether a model frame honours fallbacks is untested, so request only IDs the model has (**I**). `PlayerModel:HasAnimation(anim)` is in the dump, but ModelSceneActor has only `GetAnimation` [9], so check animations on a PlayerModel (§11).

## 6. Shore habitat: props and textures

### 6.1 Props present in 71139

Every file below was served for 71139 (§1.3). All but `EggCreature` have only built-in textures (type 0) [3], so they should load textured through `SetModelByFileID` (**I**; probe 6). Rows marked "GODI" also have a 71139 GameObjectDisplayInfo row [2].

| Kind | fileID: model (GODI row) |
|---|---|
| Palms | 201800, 201801, 201802: `DurotarPalm01-03` · 368831 `DurotarPalmFallen01` · 368835 `DurotarPalmFloating01` · 202973 `BadlandsPalmTree01` |
| Shells | 201310, 201312, 201316, 201323: `AzsharaShell01/02/04/08` (the family runs 201310-201323) · 198708, 198712: `MakuraShells01/05` (198708-198715; these carry Walk and Run animations) |
| Beach rocks, reef bits | 201305 `AzsharaRock01` · 201284 `BarnacleRock01` · 201352 `BarnacleRock01_04` (GODI 888) · 190623 `WestFallBoulder01` · 201279, 201280 `Anemone01/02` · 201281, 201357 sea urchins · 201288 `Coral01` · 201292 `CoralTree01` · 194208 `Borean_Starfish_01` · 194204 `Borean_SeaWeed_01` |
| Driftwood, logs | 190574 `WestFallDriftwood` (GODI 627) · 201503 `DarkshoreLog01` (GODI 132697) |
| Docks, piers | 201524 `DarkshoreDock` (GODI 6556) · 201526 `DarkshoreDock01` (GODI 6557) |
| Huts | 190430, 190431: `WaterHut01/02` (Swamp of Sorrows; GODI 102791/102793) · 190408 `LostTreeHuts01` |
| Lighthouse | 190515 `WestfallLighthouse` (GODI 88163) · 190615 `LightHouseEffect` beam (GODI 6231) |
| Nets, traps, baskets | 198090, 198091: Deadmines cargo nets (GODI 88130/88114) · 409565 `GrimBatol_Net` (GODI 133455) · 633051 `Jinyu_Fish_Trap` (GODI 132606) · 630748 `Jinyu_FishingRack_01` (GODI 116310) · 195350 `TS_CrabBasket_Broken` · 195352 `TS_FishingBasket_Broken02` (GODI 125591) |
| Eggs, nests | 199222-199225: `WailingCavernsRaptorEggs01-04` (GODI 321, 372, 90544, 412) · 199226, 199227 raptor nests (GODI 84161, 123622) · 202737, 202738 `WyvernEggs01/02` (GODI 3851, 4075) · 202734 `snake_nest_002` (GODI 87288) · 201375 `KodoEgg01` (GODI 1867) · 123722 `EggCreature` (GODI 128648; it has a creature-skin slot, so it may draw untextured by fileID) |
| Beach set (Cataclysm Kezan) | 320486 bucket · 320489 parasol · 320491 shovel · 320493 towel · 321803 beach chair. Present in 71139, not in Classic Era |
| Boats | 190104 `RowBoat01` (GODI 124) · 190677 `WreckedRowBoat` (GODI 223) · **200045 `Transport_Tuskarr_turtle`** (ShipStart, ShipMoving and ShipStop 162-164; about 46 yd tall, so it suits a horizon backdrop) |
| Signs, set dressing | 189879 bait-and-tackle sign (GODI 752) · 189882 boathouse sign (GODI 723) · 374475 `Darkshore_Whirlpool02` (GODI 122388) · 201573 `DarkshoreThreshadonCorpse` (GODI 3512) |

- **Not in 71139** (an empty body, §1.3; **I**):
  - Legion murloc hut 1091580 and murloc food 1091572 (the other huts, 1091581-1091585, were not tested).
  - Uldum palm 332398 and Sholazar palm 196359.
  - Vashj'ir giant shells 331508.
  - Borean dead orca 194201, Borean starfish 194199, and Tuskarr crab baskets 195269/195309.
- **Never found by name** [6]: a vanilla murloc hut, a tide pool, or a turtle, murloc or naga egg. Compose a tide pool from rocks plus a foam texture. The egg icons `INV_Pet_BlueMurlocEgg` 294473 and `INV_Pet_PinkMurlocEgg` 294479 are Listed in the manifest [2].

### 6.2 Sand, water-edge and foam textures

| Group | fileID: file (size) | Evidence |
|---|---|---|
| Beach and shore tilesets (vanilla) | 186980 DarkshoreSand · 186986 DarkshoreSandWaves · 186984 DarkshoreSandRocks · 186964 DarkshoreBarnacle · 187040 DurotarShoreSand · 187042 DurotarShoreSandRipple · 187044 DurotarShoreSandWet · 187038 DurotarShoreRocks · 186860 AshzaraBeachRockPurpleBarnacle · 188870 TanarisSandBase01 · 186850 AshenvaleShore · 188801 SilverPineShore · 187063 DustwallowSand · 188513 FeralasSand (all 1024²) · 186854 AshzaraBeachGravel (512²) | served for 71139 [3]; names [6]. **V** |
| Shore and foam, classic | 317230 `XTEXTURES/Foam/WATERCHOP7BW` (256²): LiquidType 1 "Water" Texture_3 | DB2 [2] + served. **V** |
| Shore and foam, Forever "c60" (swamp) | 8141225 `c60fx_water_swamp_wave` (256²) · 8140736 `..._rim` (512²) · 8140735 `..._depth` (512²) · 8140737 `..._river`: LiquidType 1297 · duller set 8166351 / 8166350 / 8166349: LiquidType 1313 | DB2 [2]. The first three were served; the rest are DB2 only. Names (C) match the DB2 path strings. **V** |
| Shore and foam, PBR | 6927303, 6927302 `12fx_water_shore_1/_2` · 6927300, 7296317, 6927301 `12fx_water_foam_1-3`: LiquidType 1235. The four that were fetched are 2048² and 5.6-16.8 MB each. · 7475836 `12fx_water_elwynn_foam_rim` (1024²): LiquidType 1240 · 8343879 `12fx_water_muddy_foam_rim`: LiquidType 1340 | DB2 [2] + served (6927301 is DB2 only). **V** |
| Bubbles and caustics (R/wow-assets.md:265-266 left these as UNKNOWN) | 167176 `WATERBUBBLE` and 167181 `WATERFOAM` (256²) · 167173 `WATERBLOB` (64×16) · caustic frames 219766, 219767, 219794 (256²) | served for 71139. **V**. Only these three caustic frames were tested; the rest of 219766-219794 is **I** |

- **Not Interface files.** These are terrain and liquid textures. `Texture:SetTexture(fileID)` on them is untested, as for `ocean_h` (R/wow-assets.md:263-264) (**I**).
- **Masks.** Several of them, such as `waterchop7bw` and the `*_rim` and `*_depth` files, are probably greyscale masks meant to be tinted with `SetVertexColor` (**I**).
- **Size.** Prefer the 256-512² c60 textures over the 2048² PBR frames for memory (**I**).

## 7. Creature models with no display row (extends R/wow-assets.md:123-131)

All but the last row are served for 71139 [3]. "Skin slots" are the M2 texture types [4]: 0 is built in, 11-13 are creature skins that only a CreatureDisplayInfo row can fill.

| Model (fileID) | Skin slots | Animations (V) | Usable by fileID? |
|---|---|---|---|
| Goldfish 571916 · PufferFish 378602 · Seahorse 377247 · fishbunch 2746822 | 11 (+0) | full swim sets; the pufferfish also flies and hovers; the seahorse has MountSpecial | **Probably untextured (I)** |
| Stingray 405002 · WhaleShark 369759 | 11 | SwimIdle and Swim, no Walk; the whale shark also has SwimWalk and SwimRun 526/524 | probably untextured (I) |
| hermitcrab 1516642 · DeepSeaCrab 370048 | 11, 12 (+0) | Walk, Run, Swim, Cower | probably untextured (I) |
| MonstrousEel 369377 · seaeel 1670967 | 11, 12 (+0) | Swim; the sea eel also has Submerge and Emerge 201-224 | probably untextured (I) |
| babyoctopus 2100909 | 11 (+0) | Walk, Run, Grab 226-228; **no Swim** | probably untextured (I) |
| LionSeal 124785 · RidingTurtle 125715 · NorthrendPenguin 125251 | 11-13 | walk and swim sets | probably untextured (I) |
| Critter fish: Fish01 190733 (Stand only) · FishBasic01-04 915383/915385/915387/915390 · FishPiranha01-03 915392/915394/915396 · FishSkinny01-03 915398/915400/915402 | **0 only** | Stand, Walk, Run, Death; **no Swim** | **Yes, textured (V file, I render)** |
| MagicalFishPetClassic 4755140 · TreasureCrabPetClassic 5599747 | — | — | not in 71139 (I) |

This settles R/wow-assets.md:580 (open question 3) for these files. The seahorse, octopus, goldfish and pufferfish **ship**, but no display row exists for them, so an addon cannot supply their skins. Only the critter fish are usable without a display.

## 8. Backdrops and boss art

### 8.1 Loading screens (new rows; R/wow-assets.md:351-356 already has BFD, the Drowned City, Darkspear, Deeprun Tram, Sunken Temple and Zephras)

`Map.LoadingScreenID` → LoadingScreens, all **V** [2]:

| fileID | Screen (column) | Map |
|---|---|---|
| 131833 | `LoadScreenDeadmines` (narrow 4:3) | 36 Deadmines (LoadingScreens 142) |
| 131882 | `LoadScreenWailingCaverns` (narrow) | 43 Wailing Caverns (143) |
| 131885 | `LoadScreenZulFarrak` (narrow) | 209 Zul'Farrak (146) |
| 131886 | `LoadScreenZulGurub` (narrow) | 309 Zul'Gurub (161) |
| 131850 | `LoadScreenMaraudon` (narrow) | 349 Maraudon (81) |
| 131835 | `LoadScreenDireMaul` (narrow) | 429 Dire Maul (82) |
| 7963734 | `Loadscreen_AlcazPrison_7963734` (MainImage, Forever) | 2994 Alcaz Prison (690) |
| 7963777 | `LoadScreen_Camelot_Excavation` (MainImage, Forever) | 2998 Excavation Site: Wetlands (691) |

The other Forever instances also have MainImage screens [2]:
- 7963784 Blackmaw Hold (692) and 7963781 Hall of Thanes (693).
- 7963780 Krol'dok Stronghold (694) and 7963783 Shaper's Terrace (696).
- 7963782 Ruins of Lordaeron (650) and 7963775 City of Dalaran (647).

### 8.2 Encounter Journal, LFG and achievement art (Listed: ManifestInterfaceData 71139 [2], no Forever user found)

| Use | fileID: file |
|---|---|
| Boss portraits (`Interface\EncounterJournal\UI-EJ-BOSS-*`) | 607532 Akumai · 607613 Ghamoo Ra (also 1064179 Ghamoo-Ra) · 607682 Lady Sarevess · 607609 Gelihast · 607733 Old Serrakis · 607800 Twilight Lord Kelris · 607552 Baron Aquanis · 607676 Kresh · 607775 Skum · 607721 Mutanus the Devourer · 522210 Captain Cookie, 5875506 Cookie · 607604 Gahzrilla · 607652 Hydromancer Velratha · 607653 Hydrospawn · 607728 Noxxion · 607761 Rotgrip. Retail extras: 1385750 Lady Vashj · 522259 Ozumat · 3012047 Abyssal Commander Sivara. No Gahz'ranka portrait |
| Dungeon buttons, lore pages, backgrounds (`UI-EJ-DUNGEONBUTTON-` / `-LOREBG-` / `-BACKGROUND-`) | BFD 608195 / 608234 / 608156 · WC 608229 / 608313 / 608190 · Deadmines 522352 / 526404 / 522336 · Dire Maul 608200 / 608239 / 608161 · Maraudon 608209 / 608248 / 608170 · Sunken Temple 608217 / 608256 / 608178 · ZF 608230 / 608267 / 608191 · ZG 522364 / 526416 / 522348 · Throne of the Tides 522362 / 526413 |
| LFG icons and banners (`Interface\LFGFRAME\`) | icons: BFD 136325 · Deadmines 136332 · Dire Maul 136333 · Maraudon 136345 · Sunken Temple 136360 · WC 136364 · ZG 136369 · Throne of the Tides 460875 · Kaiju Gahz'rilla event 462827. Banners: Deadmines 337488 · Dire Maul 340663 · Maraudon 340677 · Sunken Temple 340690 · WC 340702 · ZG 340705 · Kaiju Gahz'rilla 460907 |
| Boss and creature icons (`Interface\ICONS\`) | 236403 `Achievement_Boss_Bazil_Akumai` · 236425 `Achievement_Boss_Mutanus_the_Devourer` · 236422 `ACHIEVEMENT_BOSS_LADYVASHJ` · 1546413 `Achievement_Boss_NagaBruteBoss` · 3012069 `Achievement_Boss_EliteNagaMale` · 2743564 `INV_Misc_Makrura` · 1391616/1391617 `INV_Misc_NagaFemale/Male` · 2743565 `INV_Misc_SeaGiant` · 3987165 `INV_MurlocBabyBlueBlack` (Umbra's model) · 2264903 `INV_BabyNaga` · 1738657 `INV_Babyturtle2` · 463493 `Trade_Archaeology_WhiteHydraFigurine` · 463514 `inv_misc_abyssalclam` · 237590 `Spell_Shaman_TidalWaves` |
| Concept art from the credits (`Interface\GLUES\CREDITS\`) | 131577-131580 `Naga1-4` · 235936-235943 `Turtle011-018` · 1515696-1515703 `Legion\SeaGiant1-8` · 1515704-1515711 `SeaGiantKing1-8` |

- **Grade.** These are Listed only: no installed addon references `UI-EJ-BOSS`, `LFGIcon` or a boss achievement icon (`SC/out/addon_index.txt`).
- **Loading them.** Like the loading screens, they load by `SetTexture(fileID)`, which is **I** (R/wow-assets.md:374-376).
- **Sizing.** The boss portraits suit 2D "spawnling cards" beside the round portraits in §4.2.

## 9. Frames, titles and tank effects

### 9.1 Frames and titles

| Asset | Size | Grade: evidence |
|---|---|---|
| `BossBanner-BgBanner-Top/Mid/Bottom`, `-SkullCircle`, `-SkullSpikes`, `-Left/RightFillagree`, `-BottomFillagree`, `-RedFlash`, `-RedLightning`, plus `LootBanner-ItemBg/IconGlow/LootBagCircle` (file 1093802 `Interface\LevelUp\BossBanner`) | 440×112 top, 44×44 skull | **Blizz**: `UI/Blizzard_FrameXML/Blizzard_FrameXML.toc:100,102` loads `BossBannerToast` as `[AllowLoadGameType mainline]` (Forever counts as mainline: R/wow-assets.md:60-62); atlas lines `UI/Blizzard_FrameXML/BossBannerToast.xml:7-233` |
| `BossBanner-TopFillagree` · `BossBanner-PortraitBorder` | 176×74 · 61×61 | In the 71139 atlas table only; the banner code does not use them (Listed) |
| `UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold` / `-Gold-Winged` / `-Rare-Silver-Winged` (the last is file 8244541, a Forever-era file) | 80×79 / 99×81 / 110×89 | **Blizz**: `UI/Blizzard_UnitFrame/Camelot/TargetFrameUtils.lua:11-15`. Ready-made "boss" and "rare elite" rings for spawnling cards |
| `DungeonSkull` · `Dungeon` · `Raid` | 32×32 · 50×50 · 50×50 | B: `AO/RoadToSixty/Style.lua:88` (DungeonSkull) |
| `islands-queue-card-whisperingreef`, plus `-makrura`, `-murlocs` and `-naga` | 412×268 | DB2 atlas, Listed. Painted reef cards with makrura, murlocs and naga |
| `nazjatar-nagaevent` · `ElementalStorm-Boss-Water` · `Relic-Water-Slot` / `-TraitBG` · `water-extrabutton` · `shop-card-generic-water` | 32 · 128 · 72 / 120 · 256×128 · 568×463 | DB2 atlases, Listed |
| Titles: **"Master Angler %s"** (CharTitles 1313, mask 37) and **"Bloodsail Admiral %s"** (144, mask 111) | — | **V** [1]. Read them with `IsTitleKnown(maskID)` and `GetTitleName(maskID)` (`FA/docs/api.json`, TitleDocumentation) |

All atlas sizes are from UiTextureAtlasMember 71139 [2].

### 9.2 Spell visual kits as tank effects

Kit → SpellVisualKitEffect type 2 → SpellVisualKitModelAttach → SpellVisualEffectName → model, all 71139 [1][2] (**V**). The water-themed hits are in `BS/out/kits_water.tsv` (104 lines).

- **Effect types.** Type 2 is the model attach; I verified it by the join. The other types (5, 6, 1, 3 …) were not decoded. A kit whose only type is 2 carries no sound or animation, so it is the safest ambient pick (**I**).
- **Carrier.** Curator plays free-standing kits on display 11686, `InvisibleStalker.M2` 124640 (`AO/Curator/UI/DiscoveryPage.lua:6660-6689`, A). It applies them with `pcall(a.SetSpellVisualKit, a, kit, once)` (`:6463`; `AO/Curator/UI/Cinematic.lua:1464-1465`).

| Kit | Attached model (fileID) | Effect types | Forever user / use |
|---|---|---|---|
| **2896** | `CycloneWater_State` 165873 | 2, 5 | **A**: Curator's aura for Prince Nazjak, Lord Sinslayer, Lady Zephris, Lord Skwol and Tidelord Rrurgaz (`AO/Curator/Data/Cinematic.lua:290,333,397,410,418`). A water-spout aura for a boss spawnling |
| **6375** | `SpellLevelUp` 166934 | 2, 5, 6 | **A**: Curator's reward burst (`AO/Curator/UI/DiscoveryPage.lua:7633`). A Keeper rank-up |
| 2373 · 805 | `AcidLiquidBreath` 165552 · `Poison_ImpactDot_Med_Base` 166644 | 2, 5, 6 · 2, 5 | **A**: Aku'mai's cast and impact (`Cinematic.lua:312`) |
| 285 · 2024, 2025 · 68 | `Frost_Nova_state` + `Ice_Precast_Uber_Head` · `Ice_Precast_Low_Hand` · `Ice_ImpactDD_Med_Chest` | 1, 2, 5 · 2, 5, 6 · 1, 2, 5 | **A**: Gahz'rilla's aura, casts and impact (`Cinematic.lua:337`) |
| 870, 1065 | `Bubbles` 165411 | 2, 5, 6 · 2, 5 | DB2: rising bubbles |
| 4149 · 285616 · 270974 | `Bubble_Drunk` 165760 · `Bubble_Creature` 378601 · `AzsharaBubbles` 201286 | 2 only | DB2: ambient bubbles |
| 12081 · 12082 | `CFX_Shaman_Riptide_ImpactBase` 1632981 · `Mage_Riptide_State` 240954 | 2, 5 · 2 | DB2: a feeding or healing swirl |
| 276992 · 248020 · 249498 · 270748 | `8fx_generic_water_wave_state` 2180569 · `8fx_ambient_water_splash01` 3023275 · `Explosion_Water_Impact` 916391 · `Immerseus_Water_Column` 904271 | mixed | DB2: a wave, splashes, a water column (a boss arrival) |
| 243003 | `7FX_NagaWitch_DreadShark_Impact` 1597372 | 2 | DB2: a spectral shark lunge |
| 266149 · 229018 | `Tradeskill_FishSchool_01` 219404 + `Water_Explosion_nofish` 469401 · `Fish.m2` 123947 | 2, 5 · 2 | DB2: a fish school, a lone fish |
| 247439 · 73393 | `7AF_ArtifactHub_AltarFishing` 1450066 · `TradeskillLevelUp` 577603 | 2, 5 · 2 | DB2: a fishing altar, a skill-up |
| 55751 · 200119 · 221130 | `LootFX` 165434 · `8fx_generic_coin_impact` 2532429 · `8fx_zuldazar_coin_verticaldrop` 2313834 | 2 · 2, 5, 6 · 2, 6 | DB2: relic and loot sparkle, coins |

Every Curator kit checked exists in 71139, even though Curator built its table from 1.12 and 3.3.5a data (`AO/Curator/Data/Cinematic.lua:2`). All 36 kit IDs in its aquatic entries resolve to 71139 rows (`BS/tools/kits.py ids …`). **V**

## 10. Links that already tie dungeons to fishing, and the design mapping

### 10.1 Existing links (V/L)

- **Gelihast** (the BFD murloc boss, display 1773) drops the **Fishing Rack** blueprint. **Jammal'an the Prophet** (Sunken Temple) drops the **Fishing Hut** blueprint (R/forever-fishing.md:78-79).
- **Gahz'ranka "must be fished up in order to appear"**, using a Mudskunk Lure and five Zulian Mudskunk. The Mudskunk is fished from "Muddy Churning Water" pools at skill 330 or higher (Classic; [12], **L**). The pool is game object 180369, whose Forever status is unknown (R/forever-fishing.md:227).
- **The GDD's Lurker** uses display 143835, which Curator names **Zin'aka**, a Drowned City creature (D/gdd.md:542; `AO/Curator/Data/Dalaran.lua:136`).
- **The GDD's visitor naga 4763** (D/gdd.md:540) uses the same display as the Drowned City's **Brinescale Explorer** (`AO/Curator/Data/Dalaran.lua:116`).

### 10.2 Asset → mechanic map (I)

These follow the owner's rules: passive observation only, fishing at the centre, no gambling, and no "ornaments" naming (D/owner-forks.md:57-69,96-105).

| Owner idea | Asset route (this report) | Signal |
|---|---|---|
| Aquatic bosses as tank members or pets | A boss **spawnling**: the boss display scaled to about 3 yd (§3.1, §4.2), shown as a once-per-account relic visitor or companion skin. Aku'mai, Gahz'ranka, Mutanus and Gelihast are the natural four | `ENCOUNTER_END` with the §2 IDs; `UnitCreatureID` for world rares |
| Rare cosmetics | Boss portraits (§8.2) and the winged boss frames (§9.1) on spawnling cards; kit 2896 as a "tidecaller" aura; loading screens as chamber backdrops (§8.1); the "Master Angler" title shown on the Keeper card (§9.1) | the titles API; the loading-screen fileIDs |
| A shore "expansion" for amphibious lads | The Riverglades roster (§3.3) as residents. Gill the gilgoblin fishing from a Darkshore dock. Basking crocolisks and makrura, a sitting sea lion, pecking seagulls. Palms, shells, driftwood, the beach set and a c60 swamp-rim waterline (§6). The Tuskarr turtle boat on the horizon | Exploring Eastwind Shore (D/gdd.md:555) |

## 11. Client probes (to reach `client-verified`)

1. **Displays.** Run `/aquarium models 144209 144487 129945 143898 142286 144022 144023 143835 12812 2837 15288 7271 4088 1305 15595 148792 145329 2428 144475`. Expect `GetModelFileID` to match §3.1. Screenshot 129945 against 143898 (the Primeval Elemental) and 142268 against 142276 (the Deathless Guardians).
2. **The Min'loth serpent form (ID TBD).** Target NPC 260274 in the Drowned City, then run `m:SetUnit("target"); print(m:GetDisplayInfo())` on a PlayerModel (`GetDisplayInfo` is in the dump [9]).
3. **Scale.** On a ModelScene actor, compare `GetActiveBoundingBox()` for 1305 and 4088, and for 15595 against the adult shark 12192. Equal boxes would mean display scale is not applied.
4. **Animations.** On a PlayerModel, run `HasAnimation` for 96, 100, 133, 135, 201 and 224 on displays 2428, 144023, 145329, 129945 and 1035. Then `SetAnimation` each in a ModelScene and watch.
5. **Skin slots.** `SetModelByFileID` on 377247 (seahorse) and 915383 (FishBasic01). Expect the seahorse untextured and the fish textured.
6. **Props and textures.** `SetModelByFileID` on §6.1, and `SetTexture` on 8141225, 186980, 167176 and 7963734. Note the memory change after a 6927303 load.
7. **Kits.** `SetSpellVisualKit` with 2896, 4149, 270974 and 243003 on the 11686 carrier.
8. **Encounters (P13).** One `ENCOUNTER_END` capture each in BFD, WC, the Deadmines and the Drowned City, logging the ID and whether `success` is secret.

## 12. Open questions and not found

1. **Which BFD encounter set fires in Forever** (0/1, 201 or 198)? DBM registers two sets (§2).
2. **The Primeval Elemental and the Deathless Guardians:** which display is the live one? The sources conflict (§3.1, §3.2).
3. **Min'loth's second NPC (260274):** what is its display? Is it a serpent?
4. **No vanilla murloc hut, tide-pool, or turtle or murloc egg model** was found under any name. Any vanilla huts may be WMOs or doodads with unrevealing names (**I**). Inspecting a coastal map tile's doodad list in a model viewer would settle it.
5. **Does `SetModelByCreatureDisplayID` apply `CreatureModelScale`?** If it does not, every §3.1 factor shifts by the display's scale.
6. **The full caustic range 219766-219794:** only three frames were fetched.
7. **Server hotfixes:** DB2 exports lack them (R/wow-assets.md:583), so a hotfix could add Forever displays this report cannot see.

## Sources

1. wago.tools DB2 CSV exports for `wowf` 1.60.1.71139, fetched by this topic: `https://wago.tools/db2/<Table>/csv?build=1.60.1.71139` for DungeonEncounter, LFGDungeons, CharTitles, AnimationData, SpellVisualKit, SpellVisualKitEffect, SpellVisualKitModelAttach and AreaTable. Copies are in `BS/dl/<Table>_71139.csv`. JournalEncounter, JournalEncounterCreature, JournalInstance and JournalEncounterSection returned `{"errors":"Table not found."}`.
2. The same build's exports, fetched by the wow-assets topic and reused: CreatureDisplayInfo, CreatureModelData, Creature, GameObjectDisplayInfo, GameObjects, SpellVisualEffectName, LoadingScreens, Map, LiquidType, LiquidTypeXTexture, UiTextureAtlas, UiTextureAtlasElement, UiTextureAtlasMember and ManifestInterfaceData (`SC/dl/*_71139.csv`). The Forever-only flag compares against Classic Era 1.15.9.70576 CreatureDisplayInfo (`SC/dl/CreatureDisplayInfo_70576.csv`).
3. wago.tools client files by build: `https://wago.tools/api/casc/<fileID>?version=1.60.1.71139`. Copies are in `BS/m2/` and `BS/m2/cand/`. The controls used `version=12.1.7.71138`, `1.15.9.70576` and `9.9.9.99999`. Results are in `BS/out/presence.tsv`; the parsers are `BS/tools/m2anims.py`, `m2stand.py`, `textypes.py` and `fetch_check.py`.
4. wowdev wiki, "M2" (header offsets 0x01C sequences, 0x050 textures, 0x0A0 bounding box; M2Sequence; texture types 0-13): https://wowdev.wiki/M2 (local `BS/web/m2wiki.html`). LEAD.
5. wowdev wiki, "M2/AnimationList" (animation ID → name): https://wowdev.wiki/M2/AnimationList (parsed to `BS/out/animnames.tsv`). LEAD.
6. wowdev/wow-listfile release 202611291806, verified and community listfiles: https://github.com/wowdev/wow-listfile/releases/tag/202611291806 (`SC/listfile/`, `SC/listfile-community/`).
7. Installed addons in `AO/`, with their TOC `## Interface` lines:
   - DBM-Party-Forever: `16001`.
   - DBM-Party-Vanilla, DBM-Raids-Vanilla, DBM-GUI and DBM-Core: nine clients, including 16001.
   - AtlasLootContinued and its DungeonsAndRaids module, Camelot TOCs: 16000, 16001 and 120100.
   - RareScanner: 16001. RoadToSixty: 16001, 11509 and 20506.
   - Curator is Forever-native (R/wow-assets.md:31). Its data header names its sources: "QuestieDB (Forever build)" and "CMaNGOS classic-db" (`AO/Curator/Data/Blackfathom.lua:1`).
   - Parsed rows are in `BS/out/bosses.json` (`BS/tools/bosses.py`).
8. Blizzard Forever UI source, Gethe/wow-ui-source branch `forever` at 1.60.1 (71139): https://github.com/Gethe/wow-ui-source/tree/forever (local `UI/`).
9. ForeverAPI `FA/docs/api.json` (functions, widget methods, verification status): https://github.com/zmarotrix/ForeverAPI.
10. Sibling research and design:
    - `R/wow-assets.md` (§1.1 grades, §3.1-3.2, §6, §11-12).
    - `R/forever-fishing.md:78-79,227` and `R/curator-addon.md:291-303`.
    - `D/gdd.md:535,540,542,555,559,804` and `D/owner-forks.md:57-69,96-105`.
11. Generated tables:
    - `BS/out/encounters.tsv`: all 376 encounters joined to Map.
    - `BS/out/aquatic_rares.tsv`: 91 rows.
    - `BS/out/m2anims.tsv`: 34 models.
    - `BS/out/kits_water.tsv`, `BS/out/presence.tsv`, `BS/out/stand.tsv` and `BS/out/merged.txt`.
    - Scripts: `BS/tools/{enc,bosses,aquatic,merge,kits,lint}.py`. `lint.py` matched every 3+-digit number in this file against the 71139 ID sets, the addon NPC lists, the fetched files or the listfile, except four: a TOC version, the build number, the threshold 250000 and the listfile tag.
12. warcraft.wiki.gg, "Gahz'ranka" (Classic summoning by fishing): https://warcraft.wiki.gg/wiki/Gahz%27ranka (fetched 2026-12-01; local `BS/web/gahzranka.html`). LEAD.
