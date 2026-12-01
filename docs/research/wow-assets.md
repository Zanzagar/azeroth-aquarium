# WoW art and audio assets an addon can use in the Forever client

Date: 2026-12-01 · Status: research

## Summary

- **Forever's own client tables are available, so nothing here leans on Classic Era.** wago.tools indexes product `wowf` build 1.60.1.71139, which is the installed build (indexed 2026-11-25). Every ID below was checked against that build's DB2 exports [1][2]. **V**
- **The client is a hybrid.** The UI-art tables are retail-sized: 20,817 atlas names (retail 20,378, Classic Era 5,014) and 134,284 Interface files (retail 142,948), including 30,411 icons. The creature tables are Classic-sized: 14,228 creature displays (Classic Era 11,449, retail 122,009). So most retail UI art is present, but retail creatures are not [2][3]. **V**
- **3D fish are real and plentiful.** 31 sea-life models carry 361 Forever display IDs: Frenzy (3 skins), piranha, a new lionfish, shark, hammerhead, toothless shark, sea turtle (5 skins), turtle, crab (5), makrura (6), threshadon (5), hydra, sea snake, sea serpent, mana ray, orca, sea lion, frogs, murlocs (5 skins, 7 baby colours), naga, gilgoblin, sea giant, and water and kelp elementals (§3.1). **V**
- **Curator draws 25 of the 34 palette fish.** Curator is a Forever-native addon, and it draws creatures with `SetModelByCreatureDisplayID` (`AO/Curator/UI/Card.lua:478`). It also loads chests and gold piles by fileID with `SetModelByFileID` (`AO/Curator/UI/DiscoveryPage.lua:6372,6886-6887`). Both model routes therefore have a working Forever user [9]. **V**
- **No jellyfish, squid, octopus or eel creature exists in Forever's tables.** Eels exist only as the yellow-eel fishing-pool model. The listfile has seahorse, octopus, goldfish and pufferfish models, but no Forever table references them, so whether those files ship is UNKNOWN (§3.2). **V/I**
- **Fish icons:** the vanilla fish items use `INV_Misc_Fish_01`–`_33`. Forever's new fishing items add `_51`, `_58`, `_62`, `_65`, `_68`/`_69` (Whimsyfin) and later-set icons: chum, bones, bait, a worm lure, and `INV_MagicalFishPet` for the Fish Bowl (§3.3). Most other numbered fish icons are listed but unused. **V**
- **Decor:** 41 model fileIDs are referenced by Forever's GameObjectDisplayInfo or SpellVisualEffectName. They include chests, gold piles, giant clams, anchors, a rowboat, a ship's bell, seaweed, corals, a murloc altar, a great pearl, naga statues, skulls, lanterns, a bobber, a tackle box and fishing-pool "fish schools" (§5). **V**
- **Frames:** Forever-native addons (16001-only) draw the classic DialogFrame and Tooltip textures, the WoodenNeutral nine-slice pieces and the DiamondDialogBox border. The Achievement parchment is drawn only by Podium, a multi-client addon; its desaturated twin is drawn by RareScanner. Blizzard's own Forever profession book uses `Profession-overview-card-generic-fishing` (§4). **V**
- **Rarity art comes ready-made.** Blizzard's 71139 colour constants map item quality to `auctionhouse-itemicon-border-*`, `bags-glow-*` and `ShipMission_BoatRarity-*`. The loot and legendary toast frames are drawn only by FlightMinigames, a multi-client addon (B) (§4.4). **V**
- **Water layers:** Forever's Ocean liquid animates 30 frames, `ocean_h.1`–`30` (fileIDs in §4.3). Caustics exist only as glue-screen Interface textures, with no user. Bubble, splash, coin and sparkle effect models sit in SpellVisualEffectName (§7). **V**
- **Backdrops:** Forever's own loading screens include Blackfathom Deeps (131823), The Drowned City (7963741), Darkspear Islands (8423398), Deeprun Tram and Sunken Temple. Retail underwater art (Throne of the Tides, Nazjatar, the Eye of Azshara, EJ/LFG backgrounds, Dragonflight fishing art) is listed but unused. No installed addon shows a loading screen, so `SetTexture(fileID)` for one is INFERRED (§6). **V/I**
- **Sounds:** fishing reel-in (3407), bobber and bite (3355), splash (8437), bubbles, ocean and underwater ambiences (1114, 131153, 6755), coins, chest and level-up (888) all have Forever sound-kit rows. Curator and Overlord play several of them. Retail's achievement fanfare (kit 12891) is **absent**, which is why Curator falls back to 31578 (§8). **V**
- **Music:** Forever ships new tracks under `Sound\Music\Forever\`: the Drowned City naga ("Riplash", "Naga Incursion") and pirate sets, Eastwind Shore, Pirate Tavern, and a re-encoded Stormwind "High Seas" moment. The Classic SoggyPlace tracks and Battle for Azeroth's Kul Tiras "high seas" track are present too. Curator plays music fileIDs with `PlaySoundFile` (§9). **V**
- **Premise errors (§1.2):** addon code already exists. Jellyfish, squid, octopus and eel visuals are unavailable, and no "murloc statue" model was found. The ForeverAPI dumps hold no atlas list and no SOUNDKIT values, only counts. The `UiTextureAtlasMember` names are the wrong key for atlas checks.
- **Next step:** run the probe list in §11 to turn the DB2-only and Listed rows into `client-verified`. Today's probe tests creature display IDs only.

## 1. Evidence model, method and premise check

### 1.1 Grades

The grades below sit under the brief's VERIFIED-IN-FOREVER and run from strongest to weakest. **None of them is the repo's `client-verified`**: nothing here was watched rendering in this session.

| Grade | Means | Proves |
|---|---|---|
| **A** | Drawn or played at the cited line by a **Forever-native** addon. These have a TOC declaring only `16001`, and they have SavedVariables in `WTF/.../SavedVariables` [9]. Examples: Curator, Overlord, NeedRoll, NodeSight, OpenMap, RareScanner, GlowingBars, ForeverCore, ProfPlanner, ExtendedVendorForever, Leatrix_Maps | Real code issues the call in Forever |
| **B** | Same, in a multi-client addon that loads in Forever, such as FlightMinigames, Podium, LootTriage, SexyMap or DBM-Core | The code may be gated to other clients |
| **Blizz** | Referenced by Blizzard's 71139 UI code in a file that loads in Forever. That is either a `Camelot/` file or a `[Family]=Mainline` file without a camelot exclusion (§1.3) | Blizzard uses it, or holds it in a table |
| **DB2** | Referenced by a row of a `wowf` 71139 client table: CreatureDisplayInfo (CDI), CreatureModelData (CMD), GameObjectDisplayInfo (GODI), SpellVisualEffectName (SVEN), SoundKitEntry, LoadingScreens, LiquidTypeXTexture, or Item | The data exists. Rendering is not confirmed |
| **Listed** | In ManifestInterfaceData or the atlas tables only, with no user found | Weakest. The file may still fail |
| Outside Forever | "Classic Era" = in the 1.15.9.70576 tables. "Not referenced, presence UNKNOWN" = only in the community listfile | — |

**Path keys.**
- `AO/` = `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/`
- `UI/` = Blizzard Forever UI source at 71139, `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/`
- `FA/` = the ForeverAPI clone, `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/`
- `SC/` = my scratch, `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/`: `dl/` holds the CSVs, `out/` the derived TSVs, `tools/` the scripts that generated every table here.

**Names.** Model and texture names come from the hash-verified listfile [4]. A name marked **(C)** comes from the community listfile [5] and can be a guess; names with a `_<fileID>` suffix are placeholders. Descriptions such as "lionfish" or "toothy fish" are INFERRED from model and texture names. Wowhead was not used: the client tables and listfile answered every ID question, and its HTML returned 403 to a sibling topic.

### 1.2 Premise check

| Premise in the brief | Finding |
|---|---|
| "No addon code exists yet" | **Stale.** The repo has `AzerothAquarium/` with a capture probe. `/aquarium models <displayID...>` exists (`/home/corey/projects/azeroth-aquarium/STATE.md`; `AzerothAquarium/Main.lua:69-72`; `Capture/Probe.lua:329-358`). A copy is installed in `AO/AzerothAquarium/`. **V** |
| Use wago with "?build= for Forever if available, otherwise Classic Era" | **A Forever build is available.** `wowf` 1.60.1.71139 is indexed [1], and every table used here came from it [2]. Classic Era serves only for comparison. **V** |
| Mainline shims imply mainline assets | **Half true.** UI art is mainline-sized, but CreatureDisplayInfo/CreatureModelData are Classic-sized (14,228 / 1,198). Retail creatures such as the seahorse, jellyfish mounts and octopus have no display row (§3.2). **V** |
| Fish visuals should include jellyfish, squid/octopus, eels, sea snakes | **Sea snake: yes** (142288, new in Forever). **Jellyfish, squid, octopus: no creature display.** Only icons are listed: `INV_Misc_Fish_13` (squid), `Ability_Mount_ProgenitorJellyFish_*`, `INV_EyeballJellyfish`. **Eels:** only the fishing-pool model 219407 and the eel icons `INV_Misc_Fish_11`/`_12`. **V** |
| A "murloc statue?" decor piece | **Not found.** I searched the GODI, CMD and SVEN model names for `murloc`. The nearest pieces are `MurlocAltar_01` (198717), `GreatPearl_01` (198719) and the icon `INV_Misc_Head_Murloc_01` (134169). **V** |
| ForeverAPI may list atlases or SOUNDKIT values | **Counts only.** The dump stores `tables.SOUNDKIT = {"(non-function members)": "n:894"}` (`FA/dumps/1.60.1.70862/20261108-200900.json.gz`), with no values and no atlas list. Values come from `UI/Blizzard_SharedXML/Mainline/SoundKitConstants.lua`, which has **exactly 894** constants. **V** |
| Check atlases by name | Use **UiTextureAtlasElement.Name**, not `UiTextureAtlasMember.CommittedName`. Member names carry `-2x` variants, so checking against them misses 28 atlas names that working Forever addons use. Checked against element names, all 243 atlas names that addons use exist, except dynamic prefixes and two classic-only names [2]. **V** |

### 1.3 What loads in Forever (Blizzard UI)

- Forever's game type is `camelot`. In TOCs, `[Game]` resolves to a `Camelot/` file (for example `UI/Blizzard_FrameXML/Camelot/AlertFrameSystemsOverride.lua`) and `[Family]` to a `Mainline/` file.
- `Blizzard_UIPanels_Game.toc` pairs `[Family]\QuestMapFrameOverrides.lua [AllowLoadGameType mainline] [ExcludeLoadGameType camelot]` with a camelot-only `[Game]` file (`UI/Blizzard_UIPanels_Game/Blizzard_UIPanels_Game.toc:173-178`). So **`mainline` includes `camelot` unless excluded**. **V**: the in-game dump has globals that only mainline-tagged files define. They are `EventToastManagerFrame` (`UI/Blizzard_FrameXML/EventToastManager.xml:536`, TOC line 104 `[AllowLoadGameType mainline]`), `QuestMapFrame` (`Mainline/QuestMapFrame.xml:426`, `...UIPanels_Game.toc:176`) and `GroupLootFrame1` (`Mainline/GroupLootFrame.xml:641`, `...toc:130`) (`FA/dumps/1.60.1.70862/20261108-200900.json.gz` → `globals`). The SOUNDKIT count match (894 = 894) agrees.
- So the Blizz-grade references in `Mainline/` files below count as loaded in Forever. Examples are the loot frame, alert toasts and colour constants (`...toc:127-128`; `UI/Blizzard_FrameXML/Blizzard_FrameXML.toc:51-53`; `UI/Blizzard_Colors/Blizzard_Colors.toc:7`).

## 2. How each asset type reaches the screen

API status comes from `FA/docs/api.json` [8]. For functions, "verified" means the probe saw the function in game. Widget methods come from the in-game widget dump, with client docs, and carry no status flag. Layout and performance belong to the forever-api topic [11].

| Asset | Call | Status / Forever user |
|---|---|---|
| Creature display | `ModelSceneActor:SetModelByCreatureDisplayID(id[, useActivePlayerCustomizations])`, `PlayerModel:SetDisplayInfo(id)` | In the in-game widget dump, with client docs. A: `AO/Curator/UI/Card.lua:478`, `AO/Curator/UI/DiscoveryPage.lua:6369` |
| Model by fileID (GO doodads, effect M2s) | `ModelSceneActor:SetModelByFileID(asset[, useMips])`, `Model:SetModel(asset)` | In the widget dump. A: `AO/Curator/UI/DiscoveryPage.lua:6372` with chests and gold piles at `:6886-6887`. WMOs (`.wmo`) were left out: there is no evidence that a model widget loads them |
| Spell visual on an actor | `ModelSceneActor:SetSpellVisualKit(kitID[, oneShot])` | In the widget dump. Kit→model mapping not researched; use effect M2 fileIDs (§7) |
| Texture | `Texture:SetTexture(fileID or "Interface\\...")`; `Texture:SetAtlas(name[, useAtlasSize])` | A: many (§4) |
| Runtime existence checks | `C_Texture.GetAtlasInfo`, `C_Texture.GetAtlasExists`, `GetFileIDFromPath`, `C_Texture.GetFilenameFromFileDataID`, `actor:GetModelFileID()` | The four functions are `verified` in api.json. `GetModelFileID` is in the widget dump. All are ready for the probe |
| Nine-slice | `NineSliceUtil.ApplyLayoutByName(frame, name[, kit])`, `ApplyUniqueCornersLayout(frame, kit)` | Blizz: `UI/Blizzard_SharedXML/NineSlice.lua:152-160,226` |
| Sound kit | `PlaySound(kitID[, channel])` → `willPlay, handle` | undocumented, in game. A: `AO/Curator/Core.lua:155` |
| Sound/music file | `PlaySoundFile(fileID, channel)` | A: `AO/Curator/UI/Crate.lua:663-672` (`PlayAny`: a `{file=n}` entry → `PlaySoundFile(n, "SFX")`, else a kit) and `AO/Curator/UI/CaseFilm.lua:199` (Forever music fileIDs). B: `AO/FlightMinigames/Games/GemWaves/GemWaves.lua:324` (567428) |
| Music channel | `PlayMusic(file)` / `StopMusic()` | undocumented, in game. B: `AO/DBM-Core/modules/objects/Sounds.lua:325` |

## 3. Fish visuals

### 3.1 Creature displays by model (all DB2; `*` = Curator draws it, A; `^` = Forever-only, absent from Classic Era)

The table is generated by `SC/tools/catalog.py` from CDI+CMD 71139. Each row lists up to 4 display IDs per skin. All 312 Classic Era sea-life displays (19 models) also exist in Forever, and Forever adds 49 displays and 12 models [2][3].

| Model (fileID) | Displays | Skin: display IDs |
|---|---|---|
| `Crab.m2` (123291) | 30 | CRABSKINSAPHIRE: 979* 996 998 1000* …; CRABSKINVERMILLIAN: 1307* 1938* 1939* 5560* …; CrabSkinBronze: 342* 641 699* 5557* …; CrabSkinDarkDiamond: 147042^; CrabSkinIvory: 981* 997 999* 1001* … |
| `Fish.m2` (123947) | 1 | baked: 4878* |
| `fishpterois.m2` (C) (4035893) | 1 | fishpterois_blue: 149177^ |
| `Frenzy.m2` (124004) | 11 | FrenzySkinBlue: 245* 705* 1004* 14528* …; FrenzySkinRed: 15234* 143191^; FrenzySkinYellow: 7449* 14389* 15101* 143192^ |
| `Frog.m2` (124008) | 12 | FROGBROWNSPOTS: 901* 5379* 114611; FROGGREEN: 6295 14936 148792^; FrogBlueSpots: 6296*; FrogOrange: 1924* 14932 14934 14938; Frogtropical: 6297* |
| `Gilgoblin.M2` (368597) | 2 | Gilgoblin: 129946^ 144023*^ |
| `Hydra.M2` (124581) | 22 | HydraSkinBlack: 2423* 2728; HydraSkinBlue: 62 800* 1993 6735* …; HydraSkinBronze: 10897* 10899* 10900*; HydraSkinGreen: 4872* 15288*; HydraSkinRed: 1092*; HydraSkinSilver: 2837*; HydraSkinViolet: 1397* 1772; HydraSkinWhite: 5051 6674 6736 6737* … |
| `kelpelemental.m2` (2446341) | 1 | baked: 129945^ |
| `Lobstrok.M2` (124790) | 23 | LOBSTROKRED: 1818* 1940* 3213 3214* …; LobstrokBlack: 1246* 1247* 1248* 2426* …; LobstrokBrown: 11371*; LobstrokDead: 112021; LobstrokPurple: 1817* 2598* 2599* 15361; LobstrokblueGreen: 1819 2835* 2975 3900* … |
| `manaray.m2` (1570694) | 1 | manaray_blue: 130113*^ |
| `BabyMurloc.m2` (125023) | 10 | baked: 144096^; MURLOCBABYGREEN: 15394; MurlocBabyBlue: 15369 15393; MurlocBabyOrange: 15395; MurlocBabyPink: 15396 15984; MurlocBabyPurple: 15397 114202; MurlocBabyWhite: 15398 |
| `Murloc.m2` (125024) | 51 | Sahauginskin: 31 369 385* 386* …; SahauginskinBlue: 188 391* 486* 504 …; SahauginskinGray: 346* 478* 531 540* …; SahauginskinOrange: 1755 1761 1762 1763 …; SahauginskinWhite: 3615 3617* 3619* 3940* … |
| `MurlocBabyThrall.m2` (C) (5770793) | 1 | MurlocBabyThrall_Skin: 120330^ |
| `murlocblueblack.m2` (C) (3983360) | 1 | murlocblueblack_3987167: 144022*^ |
| `Siren.M2` (125069) | 26 | SirenSkinAqua: 4972* 4981* 6749* 6750* …; SirenSkinBlue: 4973* 4980* 6766 11262*; SirenSkinGreen: 4974* 4977 4978* 5029* …; SirenSkinOrange: 4975* 4979* 11261* 11263 …; SirenSkinPurple: 4976* 4982* 4983* 5765* |
| `nagalord2.m2` (1889841) | 2 | nagalord2_white: 141192^ 144487*^ |
| `NagaMale.m2` (125078) | 30 | NagaMaleSkinBlack: 4762* 5028 6763* 11257* …; NagaMaleSkinBlue: 4763*; NagaMaleSkinBlue: 5775 11253* 11254* 11255*; NagaMaleSkinGreen: 4764* 4921 4922* 6765 …; NagaMaleSkinSilver: 4765* 6747* 6748* 11264* …; NagaMaleSkinTeal: 4036* 4910* 4923* 6764 … |
| `Orca.m2` (125358) | 1 | ORCASKINBLACK: 4591 |
| `SeaGiant.M2` (125830) | 18 | SeaGiantSkin01: 170* 791 1099 1133 … |
| `seagull.M2` (357812) | 2 | seagull: 145329^ 148225^ |
| `SeaLion.m2` (125835) | 2 | SeaLionSkin: 2428 148716^ |
| `seaserpent.m2` (1537045) | 1 | seaserpant_blue: 138221^ |
| `SeaSnake.M2` (368580) | 1 | SeaSnake_blue: 142288^ |
| `SeaTurtle.M2` (125837) | 32 | SeaTurtleSkin: 1244* 2902* 6126 14659 …; SeaTurtleSkinBlue: 5126* 5127* 6368* 7046* …; SeaTurtleSkinGrey: 4829* 7836* 7837 7839 …; SeaTurtleSkinRed: 5026* 5027* 5030 14660 …; SeaTurtleSkinWhite: 2307* 2308* 5052* 10947* … |
| `HammerHead.M2` (125859) | 10 | SHARKSKINBLUE: 2851* 7352 12195 12204 …; SharkSkinBrown: 12196 12197 12206 12210; SharkSkinPurple: 12198 |
| `Shark.M2` (125860) | 14 | SHARKSKINBLUE: 1557 12192* 12194 12203* …; SharkSkinBrown: 12193* 12199 12201 12205 …; SharkSkinPurple: 12200 12202 |
| `Threshadon.M2` (126153) | 18 | ThreshadonSkinAqua: 993 994* 995 1754 …; ThreshadonSkinGray: 2425 2601* 2602* 6431* …; ThreshadonSkinGreen: 867* 992* 1816*; ThreshadonSkinSiena: 846* 1467 1752*; ThreshadonSkin_Brown: 146542^ |
| `ToothlessShark.M2` (382368) | 1 | Toothless_Shark: 143835*^ |
| `Turtle.M2` (126281) | 4 | TURTLESKINGREEN: 16259 16359; TurtleSkinBlack: 16361; TurtleSkinBrown: 16360 |
| `WaterElemental.M2` (126426) | 31 | WATERELEMENTALGREENSKIN: 4907* 5491 5492* 5493* …; WATERELEMENTALSKIN: 110 525* 2069 4606 … |
| `FishPiranha01.m2` (915392) | 1 | baked: 143514^ |

- **Visual notes (I):** "Frenzy" is the vanilla toothy fish creature. "Threshadon" is a long-necked sea beast. "Lobstrok" is the makrura (lobster-folk) body. `Fish.m2` is the single small fish that Curator's "School of Fish" card uses. `fishpterois` (display 149177, the highest sea-life display ID in Forever) reads as a lionfish.
- **NPC names are LEAD.** Curator's display mapping is "CMaNGOS classic-db" derived (`AO/Curator/Data/Blackfathom.lua:1`), and it is visibly imperfect: crab display 1307 is on "Silithid Protector". Name tank fish yourself; use only the display IDs.

### 3.2 Not in Forever's tables (presence UNKNOWN)

These are in the community listfile but are **not referenced by any Forever creature, gameobject or spell-effect table**. They cannot load by display ID. `SetModelByFileID` might load the bare file if it ships, though replaceable-skin models would then lack textures (I).

- Creatures: `Creature/Goldfish/Goldfish.M2` 571916, `PufferFish` 378602, `Seahorse` 377247, `Stingray` 405002, `WhaleShark` 369759, `DeepSeaCrab` 370048, `MonstrousEel` 369377, `seaeel` 1670967, `hermitcrab` 1516642, `babyoctopus` 2100909, `fishbunch` 2746822, `MagicalFishPetClassic` 4755140, `TreasureCrabPetClassic` 5599747.
- Critters: `world/critter/fish/FishBasic01-04` 915383-915390, `FishPiranha02/03`, `FishSkinny01-03`, `Fish01` 190733.
- **Tried:** CDI/CMD/GODI/SVEN at 71139 joined to the verified and community listfiles (46,769 referenced fileIDs; 1,862 still unnamed). That leaves gaps, so "no jellyfish/squid/octopus/eel" holds only for **named** models.
  - **47 Forever creature models** have no real name (unnamed, or a `unk_exp00_<id>` placeholder). Curator names 7 of them: a bear, elementals, Skyborne people and sprites. **40 stay unidentified** and could include sea life; their display IDs are in §11.
  - **80 GameObjectDisplayInfo and 36 SpellVisualEffectName model references** are unnamed as well.

### 3.3 Fish item icons (DB2: icon fileID used by Forever Item rows; names from ItemSparse 71139)

The icons suit an icon mode, journal entries and fallbacks. Vibe already draws fish as item icons, and the competitor topic judged it reads "as an inventory grid" [11].

| Icon fileID | File | Depicts | Forever items using it (count: examples) |
|---|---|---|---|
| 133887 | `INV_Misc_Fish_01.blp` | yellowtail | 3: Raw Spotted Yellowtail; Spotted Yellowtail; Striped Yellowtail |
| 133888 | `INV_Misc_Fish_02.blp` | trout / sunfish | 29: Deprecated Elwynn Trout; Deprecated Broiled Sunfish; Sauteed Sunfish |
| 133889 | `INV_Misc_Fish_03.blp` | frenzy / bass | 4: Raw Loch Frenzy; Pet Fish; Hot Smoked Bass |
| 133890 | `INV_Misc_Fish_04.blp` | cod / armorfish | 9: Rockscale Cod; Soft Frenzy Flesh; Fast Test Generic |
| 133891 | `INV_Misc_Fish_05.blp` | frenzy fillet | 2: Fillet of Frenzy; Zulian Mudskunk |
| 133892 | `INV_Misc_Fish_06.blp` | redgill | 15: Bloodbelly Fish; Raw Redgill; 40 Pound Yellowtail |
| 133893 | `INV_Misc_Fish_07.blp` | smallfish (cooked) | 1: Brilliant Smallfish |
| 133894 | `INV_Misc_Fish_08.blp` | smallfish | 4: Raw Brilliant Smallfish; Bloated Brilliant Smallfish; Savage Coast Blue Sailfin |
| 133895 | `INV_Misc_Fish_09.blp` | queenfish | 1: Dezian Queenfish |
| 133896 | `INV_Misc_Fish_10.blp` | striped racer | 1: Brownell's Blue Striped Racer |
| 133897 | `INV_Misc_Fish_11.blp` | stonescale eel | 1: Stonescale Eel |
| 133898 | `INV_Misc_Fish_12.blp` | lightning eel | 1: Lightning Eel |
| 133899 | `INV_Misc_Fish_13.blp` | squid | 3: Raw Winter Squid; Grilled Squid; Grilled Squid |
| 133900 | `INV_Misc_Fish_14.blp` | lobster / shellfish | 9: Shellfish; Darkclaw Lobster; 7 Pound Lobster |
| 133905 | `INV_Misc_Fish_19.blp` | sunscale salmon | 3: Raw Sunscale Salmon; Poached Sunscale Salmon; Harvest Fish |
| 133906 | `INV_Misc_Fish_20.blp` | whitescale salmon / sagefish | 5: Raw Whitescale Salmon; Bloated Whitescale Salmon; Baked Salmon |
| 133907 | `INV_Misc_Fish_21.blp` | mahi mahi / tastyfish | 4: Misty Reed Mahi Mahi; Speckled Tastyfish; Raw Greater Sagefish |
| 133908 | `INV_Misc_Fish_22.blp` | spinefin halibut | 2: Spinefin Halibut; Raw Spinefin Halibut |
| 133909 | `INV_Misc_Fish_23.blp` | nightfin snapper | 1: Raw Nightfin Snapper |
| 133910 | `INV_Misc_Fish_24.blp` | mackerel | 3: Slitherskin Mackerel; Raw Slitherskin Mackerel; Bloated Mackerel |
| 133911 | `INV_Misc_Fish_25.blp` | rainbow fin albacore | 1: Raw Rainbow Fin Albacore |
| 133912 | `INV_Misc_Fish_26.blp` | grouper | 1: Darkshore Grouper |
| 133914 | `INV_Misc_Fish_28.blp` | sickly fish | 1: Sickly Looking Fish |
| 133916 | `INV_Misc_Fish_30.blp` | catfish | 8: Bristle Whisker Catfish; Raw Bristle Whisker Catfish; 17 Pound Catfish |
| 133917 | `INV_Misc_Fish_31.blp` | mud snapper / ghoulfish | 2: Bloated Mud Snapper; Pale Ghoulfish |
| 133918 | `INV_Misc_Fish_32.blp` | longjaw mud snapper | 3: Longjaw Mud Snapper; Raw Longjaw Mud Snapper; Sar'theris Striker |
| 133919 | `INV_Misc_Fish_33.blp` | mud snapper | 4: 10 Pound Mud Snapper; Crunchy Frog; 12 Pound Mud Snapper |

**Forever-new fishing items** (icons used by Item rows with IDs above 200000; generated the same way):

| Icon fileID | File | Depicts | Forever items using it (count: examples) |
|---|---|---|---|
| 237319 | `INV_Misc_Fish_68.blp` | Whimsyfin (new Forever catch) | 1: Whimsyfin |
| 237320 | `INV_Misc_Fish_69.blp` | Savory Whimsyfin Delight | 1: Savory Whimsyfin Delight |
| 237316 | `INV_Misc_Fish_65.blp` | assorted fish | 1: Assorted Fish |
| 237302 | `INV_Misc_Fish_51.blp` | fish (item 238504) | 1:  |
| 237313 | `INV_Misc_Fish_62.blp` | fish (item 238505) | 1:  |
| 237309 | `INV_Misc_Fish_58.blp` | Slippery Dalaran Relic | 1: Slippery Dalaran Relic |
| 970830 | `INV_Fishing_Innards_Bones.blp` | fish bones | 1: Half-Eaten Fish |
| 970833 | `INV_Fishing_Innards_Guts.blp` | chum (guts) | 1: Fresh Chum |
| 4554362 | `INV_10_Fishing_Bait_Color1.blp` | bait | 1: "Secret" Bait |
| 970852 | `INV_Fishing_Lure_Worm.blp` | worm lure | 2: Lucky Lure |
| 4777763 | `INV_MagicalFishPet.blp` | fish bowl (Forever camping item) | 1: Fish Bowl |
| 1053359 | `INV_Misc_2H_DraenorFishingPole_A_01.blp` | fishing rack (Forever camping item) | 1: Fishing Rack |
| 132930 | `INV_FISHINGCHAIR.BLP` | fishing chair (Fishing Hut) | 1: Fishing Hut |
| 656556 | `INV_Pet_BabyMurlocs_Blue.blp` | baby murloc pet | 1: Azurky |
| 1508493 | `INV_Misc_Claw_DeepCrab_Purple.blp` | crab claw | 1: Pincer Bites |
| 1498849 | `INV_Misc_Food_Legion_seashellE2.blp` | crawfish shell | 1: Jumbo Crawfish Shell |
| 237349 | `INV_Misc_Food_136_Fish.blp` | shark steak | 1: Mammoth Shark Steak |

- The other `INV_Misc_Fish_34`–`_105` icons (range 133920-645525) are Listed but unused. So are the WoD `INV_Fishing_F_*1/2/3` size triplets (970806-970829), which map naturally onto size or rarity tiers but would need a client check. The full list of fish-like icons with Forever item usage is `SC/out/fish_icons.tsv`.
- Call `C_Item.GetItemIconByID(itemID)` at runtime rather than hard-coding these.

## 4. Tank and UI art

### 4.1 Frame textures (paths resolve through ManifestInterfaceData; grade from `SC/tools/addonref2.py`)

| Path | fileID | Use | Grade: evidence |
|---|---|---|---|
| `Interface\DialogFrame\UI-DialogBox-Border` | 131072 | classic dialog border (backdrop edge) | A: `AO/Curator/UI/Copies.lua:590` |
| `Interface\DialogFrame\UI-DialogBox-Background-Dark` | 312922 | dark dialog fill | A: `AO/Curator/UI/Copies.lua:589` |
| `Interface\DialogFrame\UI-DialogBox-Header` | 131080 | dialog title plate | A: `AO/OpenMap/Map/Panel.lua:1402` |
| `Interface\DialogFrame\UI-DialogBox-Gold-Border` | 131076 | gold dialog border | A: `AO/Curator/UI/Booster.lua:752` |
| `Interface\Tooltips\UI-Tooltip-Border` | 137057 | tooltip border | A: `AO/Curator/UI/Album.lua:2799` |
| `Interface\AchievementFrame\UI-Achievement-Parchment-Horizontal` | 130661 | achievement parchment | B: `AO/Podium/Podium.lua:2778` |
| `Interface\AchievementFrame\UI-Achievement-Parchment-Horizontal-Desaturated` | 130660 | achievement parchment, grey | A: `AO/RareScanner/RareScanner.lua:104` |
| `Interface\AchievementFrame\UI-Achievement-WoodBorder` | 130672 | achievement wood border | B: `AO/SexyMap/BorderPresets.lua:604` |
| `Interface\FrameGeneral\UI-Background-Marble` | 374154 | marble tile | A: `AO/Curator/UI/Market.lua:1140` |
| `Interface\FrameGeneral\UI-Background-Rock` | 374155 | rock tile | A: `AO/ExtendedVendorForever/ForeverSkin.lua:6` |
| `Interface\Collections\CollectionsBackgroundTile` | 984835 | collections tile | A: `AO/Overlord/UIShared.lua:14` |
| `Interface\Garrison\GarrisonUIBackground` | 939610 | garrison background | LSM registry only |
| `Interface\QuestFrame\UI-TextBackground-BackdropBackground` | 136812 | quest text backdrop | A: `AO/Curator/UI/Market.lua:3257` |
| `Interface\LootFrame\LootToast` | 609618 | loot toast art | A: `AO/Curator/UI/Live.lua:94` |
| `Interface\Common\WhiteIconFrame` | 651080 | white icon frame (tint per rarity) | A: `AO/Curator/UI/Toast.lua:53` |
| `Interface\Cooldown\star4` | 131010 | 4-point star glint | A: `AO/GlowingBars/GlowingBars.lua:4607` |
| `Interface\Cooldown\starburst` | 131011 | starburst | A: `AO/Leatrix_Maps/Leatrix_Maps.lua:3086` |
| `Interface\SpellActivationOverlay\IconAlert` | 457293 | proc glow ring | A: `AO/GlowingBars/GlowingBars.lua:4819` |
| `Interface\Glues\Models\UI_NightElf\caustic01` | 131989 | water caustic (glue-screen model texture) | listed only |
| `Interface\Glues\Models\UI_NightElf\causticblend` | 131990 | caustic blend | listed only |
| `Interface\GLUES\MODELS\UI_Human\CAUSTIC02` | 131941 | caustic 02 | listed only |

Podium composes a WoW-style panel from exactly these pieces: `PARCHMENT`, `MARBLE`, `STONE_EDGE` = DialogBox-Border, and `HEADER_PLATE` (`AO/Podium/Podium.lua:2777-2781`). That makes it a good style reference.

### 4.2 Atlases (UiTextureAtlasElement 71139; size = 1x member)

| Atlas | Size | Use | Grade: evidence |
|---|---|---|---|
| `Neutral-NineSlice-Corner` | 166×166 | wooden neutral frame corner (WoodenNeutralFrameTemplate) | A: `AO/RareScanner/Core/Plugins/ExplorerPlugin/RSExplorerLootTemplate.xml:59` |
| `UI-Frame-Neutral-CardParchmentWider` | 515×438 | parchment card | A: `AO/RareScanner/Core/Plugins/ExplorerPlugin/RSExplorerLootTemplate.xml:256` |
| `UI-Frame-DiamondMetal-CornerTopLeft` | 128×128 | Dialog nine-slice corner | Blizz: `UI/Blizzard_CharacterCreate/Camelot/Blizzard_CharacterCreate.lua:37` |
| `UI-DiamondDialogBox-Border` | 70×70 | diamond dialog border | A: `AO/ForeverCore/Core/Loader.lua:93` |
| `Marine-NineSlice-CornerTopLeft` | 166×166 | 'Marine' nine-slice corner (UniqueCornersLayout kit) | listed only |
| `collections-background-tile` | 256×256 | collections tile | A: `AO/NeedRoll/UI/DevKit.lua:142` |
| `QuestLog-main-background` | 307×510 | quest log page | A: `AO/OpenMap/Map/News.lua:265` |
| `Profession-overview-card-generic-Fishing` | 225×275 | Forever profession-book fishing card | Blizz: `UI/Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBookTemplates.xml:262` (file not in manifest) |
| `Profession-background-card-Fishing` | 360×484 | fishing card background (c60) | listed only (file not in manifest) |
| `Professions-Recipe-Background-Fishing` | 675×548 | DF fishing recipe background art | listed only |
| `Professions-Specializations-Background-Fishing` | 708×522 | DF fishing specialization art | listed only |
| `QuestBG-fishing` | 299×407 | fishing quest background | listed only |
| `worldquest-icon-fishing` | 13×13 | small fishing glyph | Blizz: `UI/Blizzard_FrameXMLBase/Constants.lua:18` |
| `Fishing-Hole` | 32×32 | minimap fishing-hole icon | listed only |
| `Mobile-Fishing` | 128×128 | fishing app icon | listed only |
| `Skillbar_Fill_Flipbook_Fishing` | 1712×1020 | fishing skill-bar fill flipbook | listed only |
| `UI-HUD-ActionBar-Proc-Loop-Flipbook` | 333×400 | proc loop flipbook | A: `AO/GlowingBars/GlowingBars.lua:4623,5417` (constant, then `SetAtlas`) |
| `auctionhouse-itemicon-border-orange` | 136×136 | quality border (gray…orange set) | Blizz: `UI/Blizzard_Colors/Mainline/ColorConstants.lua:38` |
| `bags-glow-purple` | 39×39 | quality glow (white…orange set) | Blizz: `UI/Blizzard_Colors/Mainline/ColorConstants.lua:57` |
| `Adventurers-Followers-Epic-Gem` | 14×20 | rarity gem (uncommon…legendary set) | listed only |
| `ShipMission_BoatRarity-Epic` | 27×20 | ship rarity flag (uncommon/rare/epic) | Blizz: `UI/Blizzard_Colors/Mainline/ColorConstants.lua:124` |
| `LootToast-MoreAwesome` | 276×96 | loot toast frame | B: `AO/FlightMinigames/Games/PegCraft/Trinkets.lua:279` |
| `LegendaryToast-background` | 302×119 | legendary toast | B: `AO/FlightMinigames/Games/PegCraft/Trinkets.lua:280` |
| `Looting_RarityTag_Frame` | 208×15 | loot rarity tag | Blizz: `UI/Blizzard_UIPanels_Game/Mainline/LootFrame.xml:77` |
| `LevelUp-Glow-Gold` | 224×115 | level-up glow | Blizz: `UI/Blizzard_FrameXML/EventToastManager.xml:708` |
| `Coin-Gold` | 20×20 | gold coin | Blizz: `UI/Blizzard_MoneyFrame/Shared/MoneyFrame.lua:350` |
| `BonusLoot-Chest` | 78×78 | bonus-loot chest | Blizz: `UI/Blizzard_UIPanels_Game/Mainline/GroupLootFrame.lua:512` |
| `Dragonflight-MajorFactions-Tuskarr-Background` | 820×578 | Tuskarr renown background (fishing faction) | listed only |
| `UI-Tuskarr-RewardFrame` | 128×128 | Tuskarr reward frame | listed only |
| `BfAMission-Icon-DeepSea` | 80×80 | deep-sea mission icon | listed only |
| `delve-entrance-background-the-waterworks` | 584×384 | Waterworks delve art | listed only |

- **Nine-slice layouts in Forever's UI:** `Dialog` (DiamondMetal), `WoodenNeutralFrameTemplate` (Neutral wood) and `GenericMetal`, among others. `UniqueCornersLayout` builds `%s-NineSlice-*` atlas names, so `ApplyUniqueCornersLayout(frame, "Marine")` should find the 8 `Marine-NineSlice-*` corner and edge pieces (166×166 corners; `UI/Blizzard_SharedXML/Mainline/NineSliceLayouts.lua:157-181,399-411`) (I). There is no `Marine-NineSlice-Center` atlas, so supply your own fill. What "Marine" looks like is unverified.
- "(file not in manifest)" marks the new `...c60.blp` Forever textures (8164414, 8164442). The manifest does not list them, though the atlas table and Blizzard's Camelot XML reference them.

### 4.3 Water, caustics and bubbles (textures)

- **Water surface (DB2).** LiquidType 2 "Ocean" uses `XTextures\ocean\ocean_h.%d.blp` with 30 frames and SoundID 1114. Its LiquidTypeXTexture rows give the frame fileIDs in order: 219855, 219866, 219877, 219879, 219880, 219881, 219882, 219883, 219884, 219856, 219857, 219858, 219859, 219860, 219861, 219862, 219863, 219864, 219865, 219867, 219868, 219869, 219870, 219871, 219872, 219873, 219874, 219875, 219876, 219878.
- **Lake (DB2).** LiquidType 1 uses `lake_a.1`–`30`: 219901, 219912, 219923, 219925–219930, 219902–219911, 219913–219922, 219924. Cycling `SetTexture` over the frames gives animated water. That technique is INFERRED; no Forever addon does it.
- **Caustics (Listed):** `Interface\Glues\Models\UI_NightElf\caustic01` (131989), `causticblend` (131990), `UI_Human\CAUSTIC02` (131941). `XTextures\caustic\caustic02-30` (219766-219794) exist in the listfile, but no Forever table references them, so their presence is UNKNOWN.
- **Bubble textures:** `Spells\WATERBUBBLE.BLP` (167176), `WATERBLOB` (167173) and `WATERFOAM` (167181) are not Interface files, and no Forever table references them, so their presence is UNKNOWN. Use the bubble effect **models** in §7 instead (DB2).
- **Sand floor: not found.** I searched the manifest for sand, beach, seabed, gravel and pebble outside icons and maps. The candidates are the A-grade `UI-Background-Rock` tile and 3D rocks and corals (§5).

### 4.4 Rarity art ready to map onto quality tiers

| Tier source | Atlases | Grade |
|---|---|---|
| Blizzard quality → border (`UI/Blizzard_Colors/Mainline/ColorConstants.lua:32-42`) | `auctionhouse-itemicon-border-{gray,white,green,blue,purple,orange,artifact,account}` | Blizz (the table is live in the dump: `AUCTION_HOUSE_ITEM_QUALITY_ICON_BORDER_ATLASES` n:9) |
| Quality → glow (`:52-61`) | `bags-glow-{white,green,blue,purple,orange,artifact,heirloom}` | Blizz (`NEW_ITEM_ATLAS_BY_QUALITY` n:8 in dump) |
| Quality → flag (`:121-125`) | `ShipMission_BoatRarity-{Uncommon,Rare,Epic}` | Blizz |
| Gems | `Adventurers-Followers-{Uncommon,Rare,Epic,Legendary}-Gem` | Listed. OneCast, a downloaded Forever addon that isn't installed, uses one (competitor topic [11]) |
| Toasts | `LootToast-LessAwesome`, `LootToast-MoreAwesome`, `LegendaryToast-background` | B: `AO/FlightMinigames/Games/PegCraft/Trinkets.lua:278-281` (multi-client) |
| Tint-any frame | `Interface\Common\WhiteIconFrame` + `SetVertexColor` with the quality colour | A: `AO/Curator/UI/Toast.lua:53` |

## 5. Decor models (by fileID: load with `SetModelByFileID`; **not** creature display IDs)

These are generated by `SC/tools/palette.py`. "GODI n" means GameObjectDisplayInfo row n at 71139, and "SVEN n" means SpellVisualEffectName row n. Every row is at least DB2.

| fileID | Model | What it is | Evidence |
|---|---|---|---|
| 196976 | `World/Generic/ActiveDoodads/Chest01/Chest01.m2` | treasure chest (Chest01) | A: `AO/Curator/UI/DiscoveryPage.lua:6886`; GODI 10 |
| 196982 | `World/Generic/ActiveDoodads/Chest03/Chest03.M2` | treasure chest (Chest03) | A: `AO/Curator/UI/DiscoveryPage.lua:6886`; GODI 41 |
| 200952 | `World/Goober/G_ChestAhnQiraj.m2` | Ahn'Qiraj chest | A: `AO/Curator/UI/DiscoveryPage.lua:6886`; GODI 6502 |
| 200136 | `World/Generic/PassiveDoodads/TreasurePiles/GoldPilemedium01.m2` | gold pile, medium | A: `AO/Curator/UI/DiscoveryPage.lua:6887`; GODI 97167 |
| 200137 | `World/Generic/PassiveDoodads/TreasurePiles/GoldPilesmall01.m2` | gold pile, small | A: `AO/Curator/UI/DiscoveryPage.lua:6887`; GODI 2614 |
| 196998 | `World/Generic/ActiveDoodads/Clam/GiantClamActive.M2` | giant clam, open | GODI 261 |
| 196999 | `World/Generic/ActiveDoodads/Clam/GiantClamCLOSED.m2` | giant clam, closed | GODI 123946 |
| 197836 | `World/Generic/Human/Passive Doodads/ANCHOR/DeadMineAnchor.m2` | anchor (Deadmines) | GODI 4011 |
| 197838 | `World/Generic/Human/Passive Doodads/Anchors/BootyAnchor.m2` | anchor (Booty Bay) | GODI 116811 |
| 190677 | `World/Azeroth/Westfall/PassiveDoodads/WRECKEDROWBOAT/WreckedRowBoat.m2` | wrecked rowboat | GODI 223 |
| 199713 | `World/Generic/PassiveDoodads/FloatingDebris/FloatingBarrel01.m2` | floating barrel | GODI 6366 |
| 200891 | `World/Goober/G_BellShip.m2` | ship's bell | GODI 4052 |
| 200819 | `World/Generic/Underwater/PassiveDoodads/Plants/Plant01.m2` | underwater plant 1 | GODI 6318 |
| 200822 | `World/Generic/Underwater/PassiveDoodads/Plants/Plant04.m2` | underwater plant 4 | GODI 1567 |
| 200829 | `World/Generic/Underwater/PassiveDoodads/Plants/SeaWeed01.m2` | seaweed 1 | GODI 6322 |
| 200840 | `World/Generic/Underwater/PassiveDoodads/SeaWeed/GenericSeaWeed05.m2` | seaweed (generic 05) | GODI 6317 |
| 201355 | `World/Kalimdor/Azshara/SeaPlants/CoralTree01_06/CoralTree01_06.m2` | coral tree (Azshara) | GODI 887 |
| 201354 | `World/Kalimdor/Azshara/SeaPlants/Coral03_01/Coral03_01.m2` | coral (Azshara) | GODI 2251 |
| 201352 | `World/Kalimdor/Azshara/SeaPlants/BarnacleRock01_04/BarnacleRock01_04.m2` | barnacle rock (Azshara) | GODI 888 |
| 201331 | `World/Kalimdor/Azshara/PassiveDoodads/Starfish/Starfish02.m2` | starfish (Azshara) | GODI 134127 |
| 344225 | `World/Expansion03/Doodads/VASHJIR/Corals/VJ_BushCoralGray01.M2` | bush coral, grey (Vashj'ir) | GODI 128955 |
| 306867 | `World/Expansion03/Doodads/ABYSSALMAW/Coral/Abyssal_CoralTube_04.M2` | coral tube (Abyssal Maw) | SVEN 54078 |
| 1103146 | `World/Expansion06/Doodads/Aszuna/7AZ_LagoonCoralPlant_B03.m2` | lagoon coral plant (Azsuna) | SVEN 54080 |
| 198717 | `World/Generic/Murloc/Passive Doodads/Altars/MurlocAltar_01.m2` | murloc altar | GODI 402 |
| 198719 | `World/Generic/Murloc/Passive Doodads/Pearl/GreatPearl_01.m2` | great pearl | GODI 429; CMD 14055,17954 |
| 201452 | `World/Kalimdor/BLACKFATHOM/PASSIVEDOODADS/STATUE/BFD_StatueNagaPriestess.M2` | naga priestess statue (Blackfathom) | GODI 4853 |
| 190304 | `World/Azeroth/STRANGLETHORN/PASSIVEDOODADS/SERPENTSTATUE02/SerpentStatue02.m2` | serpent statue (Stranglethorn) | GODI 212,91234; CMD 14848 |
| 366782 | `World/Generic/PassiveDoodads/Weapons/Naga_Trident02.M2` | naga trident | GODI 132338 |
| 190400 | `World/Azeroth/SwampOSorrow/PassiveDoodads/SwampSkulls/SwampSkulls01.M2` | skull pile (Swamp of Sorrows) | GODI 105048 |
| 201568 | `World/Kalimdor/Darkshore/PassiveDoodads/SeaMonsterCarcass/DarkshoreSeaMonster01.M2` | sea-monster carcass (Darkshore) | GODI 3533 |
| 198327 | `World/Generic/Human/Passive Doodads/Lanterns/GeneralLantern01.M2` | lantern | GODI 6038 |
| 191096 | `World/ENVIRONMENT/DOODAD/GENERALDOODADS/NightElfLanternBlue/NE_LanternBlue01.M2` | night elf lantern, blue | GODI 6666 |
| 201000 | `World/Goober/G_FishingBobber.M2` | fishing bobber | GODI 668 |
| 189093 | `World/Azeroth/BOOTYBAY/PASSIVEDOODAD/FishingPoles/FishingPole01.m2` | fishing pole | GODI 6324; SVEN 50617 |
| 189092 | `World/Azeroth/BOOTYBAY/PASSIVEDOODAD/FishingBox/FishingBox.m2` | fishing tackle box | GODI 6396 |
| 189091 | `World/Azeroth/BOOTYBAY/PASSIVEDOODAD/DeadFish/FishRack.m2` | fish rack | GODI 117908 |
| 633051 | `World/Expansion04/Doodads/Jinyu/Jinyu_Fish_Trap.M2` | Jinyu fish trap | GODI 132606 |
| 219404 | `World/SkillActivated/TradeskillEnablers/Tradeskill_FishSchool_01.M2` | fish school (fishing pool 01) | GODI 6291; SVEN 55746 |
| 219405 | `World/SkillActivated/TradeskillEnablers/Tradeskill_FishSchool_02.m2` | fish school (fishing pool 02) | GODI 6482 |
| 219407 | `World/SkillActivated/TradeskillEnablers/Tradeskill_FishSchool_EelsYellow.M2` | eel school, yellow | GODI 6742 |
| 219411 | `World/SkillActivated/TradeskillEnablers/Tradeskill_FishSchool_Shipwreck.m2` | shipwreck debris pool | GODI 6434 |

- **Decor that is a creature display, so it loads by display ID (DB2):**
  - Abyssal Maw coral chunks 129916, 129919, 129920.
  - Great Pearl 112666 (purple glow), 138239, 147461.
  - Westfall dead sea monster 114598.
  - Vrykul corpse with seaweed 147563.
- **More GODI decor in the same table:** `TreasureChest01` 219372, `TrollChest` 197063, `TitanChest` 199748, `VRS_Chest_01` 195179, `GoldPileLarge01` 200135 (A, Curator), `DarkshoreAnchor01` 201490, `RowBoat01` 190104, `GiantSeaTurtle03/04` 201475/201476, `SnakeSkullGiant` 201486, `TrollDungeonSerpentStatue` 190348, `FishDeadBlue/Green` 189085/189086, `TS_FishingBasket_Broken02` 195352, `DwarfSign_Fishing` 197506, waterfalls 200202/200203, and Lunar Festival lanterns 199855-199858. The full list is in `SC/out/forever_go_paths.txt`.
- **Fish schools as tank "shoals":** the fishing-pool models 219404-219411 are the in-world fish schools. Their shapes in a model frame are unverified; probe them.
- **Decor icons (DB2 unless noted):**
  - Chests: `INV_Box_01` 132594, `INV_Box_03` 132596.
  - `INV_Misc_Anchor` 1686581 (Listed).
  - Skull: `INV_Misc_Bone_HumanSkull_01` 133730.
  - Murloc head: `INV_Misc_Head_Murloc_01` 134169.
  - Lantern: `INV_Misc_Lantern_01` 134249.
  - Pearls: `INV_Misc_Gem_Pearl_01/03` 134120/134122.
  - Shells: `INV_Misc_Shell_01/03` 134431/134433.
  - Coin: `INV_Misc_Coin_01` 133784.
  - Fishing pole: `INV_Fishingpole_01` 132931.
  - Treasure map: `INV_Misc_Map03` 237382.

## 6. Backdrops

| fileID | File | What | Evidence |
|---|---|---|---|
| 131823 | `LoadScreenBlackFathomDeeps.blp` | Blackfathom Deeps loading screen (vanilla underwater cave) | DB2: LoadingScreens 187 (NarrowScreen), 196 (NarrowScreen) → Map 48 Blackfathom Deeps |
| 7963741 | `Loadscreen_TheDrownedCity_7963741.blp (C)` | The Drowned City loading screen (Forever) | DB2: LoadingScreens 695 (MainImage) → Map 2970 The Drowned City |
| 8423398 | `Loadscreen_DarkspearIslands_8423398.blp (C)` | Darkspear Islands loading screen (Forever) | DB2: LoadingScreens 702 (MainImage) → Map 2997 Darkspear Islands |
| 131834 | `LoadScreenDeepRunTram.blp` | Deeprun Tram loading screen (vanilla) | DB2: LoadingScreens 205 (NarrowScreen) → Map 369 Deeprun Tram |
| 131872 | `LoadScreenSunkenTemple.blp` | Sunken Temple loading screen (vanilla) | DB2: LoadingScreens 191 (NarrowScreen) → Map 109 Sunken Temple |
| 7950679 | `LoadScreen_Camelot_ZephrasIsle.blp` | Zephras Isle loading screen (Forever) | DB2: LoadingScreens 687 (MainImage) → Map 2991 Zephras Isle |
| 397151 | `LoadScreenThroneoftheTides.blp` | Throne of the Tides loading screen | Listed (manifest) |
| 3008537 | `LoadingScreen_Nazjatar.blp` | Nazjatar loading screen | Listed (manifest) |
| 1467575 | `LoadScreen_NagaDungeon.blp` | Eye of Azshara (naga dungeon) loading screen | Listed (manifest) |
| 2139069 | `LoadScreen_IslandExpeditions.blp` | Island Expeditions loading screen | Listed (manifest) |
| 2068775 | `LoadScreen_BoralusDungeon.blp` | Siege of Boralus loading screen | Listed (manifest) |
| 608156 | `UI-EJ-BACKGROUND-BlackfathomDeeps.blp` | EJ background: Blackfathom Deeps | Listed (manifest) |
| 522346 | `UI-EJ-BACKGROUND-ThroneoftheTides.blp` | EJ background: Throne of the Tides | Listed (manifest) |
| 3025318 | `UI-EJ-BACKGROUND-EternalPalace.blp` | EJ background: Eternal Palace | Listed (manifest) |
| 340655 | `UI-LFG-BACKGROUND-BLACKFATHOMDEEPS.BLP` | LFG background: Blackfathom Deeps | Listed (manifest) |
| 2179220 | `UI-LFG-BACKGROUND-Islands.blp` | LFG background: Islands | Listed (manifest) |
| 4723316 | `ProfessionBackgroundArtFishing.BLP` | DF fishing profession art (atlas Professions-Recipe-Background-Fishing) | Listed (manifest) |
| 4723343 | `ProfessionSpecializationBackgroundArtFishing.BLP` | DF fishing specialization art | Listed (manifest) |
| 235458 | `Calendar_FishingExtravaganza.blp` | calendar: Fishing Extravaganza | Listed (manifest) |
| 2827083 | `Calendar_VashjirDivingDay.blp` | calendar: Vashj'ir Diving Day | Listed (manifest) |
| 1851129 | `answer-warboard-cata-Vashjir.blp` | warboard choice art: Vashj'ir | Listed (manifest) |
| 1851071 | `answer-warboard-classic-Azshara.blp` | warboard choice art: Azshara (classic) | Listed (manifest) |

- **Can an addon show these? INFERRED yes.** The textures are BLPs in the client's Interface tree or loading-screen data, and `Texture:SetTexture(fileID)` loads any texture fileID.
- **No working example found.** No installed addon references `LoadScreen`/`LOADINGSCREENS`; I searched the whole AddOns index.
- **Shapes.** Vanilla screens sit in the `NarrowScreen` column (4:3). Forever screens use `MainImage` with `LoadingScreenSkinID` 11 (new skin). Exact pixel sizes are unknown.

## 7. Effects (spell and particle models by fileID)

| fileID | Model | Effect | Evidence |
|---|---|---|---|
| 165411 | `Particles/Bubbles.M2` | rising bubbles particle | GODI 134135; SVEN 108,53126 |
| 199932 | `World/Generic/PassiveDoodads/ParticleEmitters/Bubbles01.M2` | bubble emitter | GODI 42 |
| 201286 | `World/Kalimdor/Azshara/PassiveDoodads/Bubbles/AzsharaBubbles.M2` | Azshara bubbles | SVEN 56360 |
| 167177 | `SPELLS/WaterBubble.m2` | water bubble (spell) | SVEN 1182,42113 |
| 378601 | `Creature/Bubble_Creature/Bubble_Creature.M2` | bubble creature | GODI 116355; SVEN 58264 |
| 165434 | `Particles/LootFX.m2` | loot sparkle | GODI 73277; SVEN 14,27848 |
| 166027 | `SPELLS/Enchantments/Sparkle_A.M2` | enchant sparkle | GODI 113169; SVEN 44889 |
| 2532429 | `spells/8fx_generic_coin_impact.m2` | coin burst impact | SVEN 49010,49092 |
| 2313834 | `world/expansion07/doodads/fx/8fx_zuldazar_coin_verticaldrop.m2` | coins dropping | SVEN 49296,52498 |
| 918931 | `SPELLS/TreasureGoblin_CoinImpact.M2` | coin impact (treasure goblin) | SVEN 52501 |
| 469402 | `SPELLS/Water_Impact.M2` | water impact | SVEN 53279,55657 |
| 2024066 | `world/expansion07/doodads/8xp_kultiras_generic_water_splash01.m2` | water splash (Kul Tiras) | SVEN 55656 |
| 469401 | `SPELLS/Water_Explosion_nofish.M2` | water explosion ('nofish') | SVEN 55747 |
| 2398189 | `spells/8fx_generic_water_bubble_vortex.m2` | water bubble vortex | SVEN 53125 |
| 167175 | `SPELLS/Waterbreathing_Impact_Base.m2` | water-breathing impact | SVEN 468 |

- Also DB2 (SVEN), with community names:
  - Nazjatar corals `8nzj_branchingcoral_b01` 2168176 and `8nzj_fancoral_a03` 2205578.
  - `8fx_ambient_water_splash01` 3023275.
  - `9fx_generic_sparkle_motes` 3184514.
  - `11FX_SparklySparkles01` 5876234.
- **2D effects:** `UI-HUD-ActionBar-Proc-Loop-Flipbook` (A: GlowingBars) and `Skillbar_Fill_Flipbook_Fishing` (Listed) suit FlipBook animations. `Interface\Cooldown\star4`/`starburst` and `SpellActivationOverlay\IconAlert` give glints and glows (A, §4.1).

## 8. Sounds (`PlaySound(kitID, "SFX")`; kit and file rows from SoundKit/SoundKitEntry 71139)

| Kit (`SOUNDKIT` name) | Files | n | Use | Evidence |
|---|---|---|---|---|
| 3407 `FISHING_REEL_IN` | FishReelIn.ogg | 1 | fish reeled in (Blizzard plays it on fishing loot) | Blizz: `UI/Blizzard_UIPanels_Game/Mainline/LootFrame.lua:139` |
| 3355 | FishBite.ogg, FishingBobber_ver2_1.ogg, FishingBobber_ver2_2.ogg +1 | 4 | bobber splash / fish bite | DB2 |
| 8437 | FX_Splash_Water_Medium_01.ogg, FX_Splash_Water_Medium_010.ogg, FX_Splash_Water_Medium_02.ogg +7 | 10 | medium water splash (10 variants) | DB2 |
| 12588 | Borean_Bubbles_01.ogg | 1 | bubbles (Borean) | DB2 |
| 133299 | FX_Bubbles_Large_Loop_01.ogg, FX_Bubbles_Large_Loop_02.ogg, FX_Bubbles_Large_Loop_03.ogg | 3 | large bubbles loop (3 files) | DB2 |
| 199994 | FX_Water_Bubble_Impact_Light01.OGG, FX_Water_Bubble_Impact_Light02.OGG, FX_Water_Bubble_Impact_Light03.OGG +7 | 10 | light water-bubble impacts (10) | DB2 |
| 90926 | LiquidBubblesLoop01.ogg | 1 | liquid bubbles loop | DB2 |
| 1114 | OceanA.ogg | 1 | ocean ambience (also the Ocean liquid's sound) | DB2 |
| 131153 | AMB_DraenorOceanUnderwaterGlobal_Loop.OGG | 1 | underwater ambience loop | DB2 |
| 6755 | SubwayUnderwater.ogg | 1 | Deeprun Tram underwater ambience | DB2 |
| 120 `LOOT_WINDOW_COIN_SOUND` | LootCoinSmall.ogg | 1 | small coin loot | A: `AO/Overlord/Core.lua:1684-1685`, `AO/Curator/Core.lua:119` |
| 1277 | ChestOpen.ogg, go_genericchest_open.ogg | 2 | chest open | DB2. Curator plays `OpenChest.ogg` 566020 first and this kit's file 567125 only as fallback (`AO/Curator/UI/DiscoveryPage.lua:949`) |
| 888 | LevelUp.ogg | 1 | player level-up | A: `AO/Curator/Core.lua:114` |
| 878 `IG_QUEST_LIST_COMPLETE` | iQuestComplete.ogg | 1 | quest complete | A: `AO/ProfPlanner/ProfPlanner.lua:3533` |
| 31578 `UI_EPICLOOT_TOAST` | UI_EpicLoot_Toast_01.OGG | 1 | epic loot toast | A: `AO/Curator/Core.lua:125` (first entry) |
| 63971 `UI_LEGENDARY_LOOT_TOAST` | UI_Legendary_Item_Toast.ogg | 1 | legendary item toast | A: `AO/Curator/Core.lua:126` (first entry) |
| 38326 `UI_DIG_SITE_COMPLETION_TOAST` | UI_DigsiteCompletionToast.OGG | 1 | dig-site completion toast | DB2 |
| 46893 `UI_GARRISON_COMMAND_TABLE_FOLLOWER_LEVEL_UP` | UI_Pet_Levelup_01.OGG | 1 | pet level-up | DB2 |
| 850 `IG_MAINMENU_OPEN` | uEscapeScreenOpen.ogg | 1 | window open | A: `AO/Overlord/Core.lua:1690` |
| 851 `IG_MAINMENU_CLOSE` | uEscapeScreenClose.ogg | 1 | window close | A: `AO/Overlord/Core.lua:1694` |
| 841 `IG_CHARACTER_INFO_TAB` | uCharacterSheetTab.ogg | 1 | tab click | A: `AO/NeedRoll/UI/MainFrame.lua:524` |
| 836 `IG_ABILITY_PAGE_TURN` | iAbilitiesTurnPageA.ogg, iAbilitiesTurnPageB.ogg, iAbilitiesTurnPageC.ogg | 3 | page turn | A: `AO/NodeSight/SparkleWindow.lua:1787`, `AO/Curator/Core.lua:128` |
| 1197 | PickUpWater_Liquid01.ogg | 1 | pick up water/liquid | DB2 |
| 8475 | BabyMurlocA.OGG, BabyMurlocB.OGG, BabyMurlocC.OGG | 3 | baby murloc chatter | DB2 |

- **Also DB2.** These need no kit:
  - `PlaySoundFile` with three files that Curator plays as the first entry of a sound list (each `VSound` call goes through `PlayAny`, `AO/Curator/UI/DiscoveryPage.lua:930-934`, `AO/Curator/UI/Crate.lua:663-672`):
    - `EnterWaterGiantA.ogg` 540232, a big splash (A: listed `:943`, played `:1311`).
    - `LootCoinLarge.ogg` 567413 (A: `:946`, played `:1366`).
    - `OpenChest.ogg` 566020 (A: `:949`, played `:5983`).
  - Reputation chime kit 8473 (A: `AO/Curator/Core.lua:144`). Parchment kits 1192/1201 (A: `AO/Curator/Core.lua:108-110`).
- **Absent from Forever:**
  - Kit 12891, retail's achievement fanfare: no SoundKit row. Curator lists it first in `ach` and falls back to 31578/888 (`AO/Curator/Core.lua:112`). That the fallback fires is INFERRED.
  - `SOUNDKIT.UI_PROFESSION_LEARNED_RECIPE`: not in the 71139 constants, though ProfPlanner references it (`AO/ProfPlanner/Recorder.lua:1050`).
- **Ambience kits need a test.** Kits of sound types 14, 22 and 50 may behave differently under `PlaySound` (looping, channel) (I).

## 9. Music

| Kit | Files (community names) | n | Mood | Evidence |
|---|---|---|---|---|
| 363078 | MUS_C_Naga_Incursion_1.mp3, MUS_C_Naga_Incursion_2.mp3, MUS_C_Naga_Incursion_3.mp3 +5 | 8 | Drowned City: naga theme (Forever) | DB2 |
| 363077 | MUS_C_Freehold_1.mp3, MUS_C_Freehold_2.mp3, MUS_C_Freehold_3.mp3 +4 | 7 | Drowned City: pirate theme (Forever) | DB2 |
| 352864 | MUS_C60_Eastwind_Shore_A.mp3, MUS_C60_Eastwind_Shore_B.mp3, MUS_C60_Eastwind_Shore_C.mp3 | 3 | Riverglades: Eastwind Shore (Forever) | DB2 |
| 363525 | MUS_C_Goblin_11.mp3, MUS_C_Goblin_13.mp3, MUS_C_Goblin_15.mp3 +3 | 6 | Riverglades: Powderfuse Port (Forever) | DB2 |
| 362851 | MUS_C_Pirate_Tavern_1A.mp3, MUS_C_Pirate_Tavern_1B.mp3, MUS_C_Pirate_Tavern_2A.mp3 +3 | 6 | pirate tavern (Forever) | DB2 |
| 6837 | MUS_C_Stormwind_High_Seas_Moment.mp3 | 1 | Stormwind 'South Seas' moment, Forever re-encode | DB2 |
| 361816 | stormwind_highSeas-moment.mp3 | 1 | stormwind_highSeas-moment (classic file) | DB2 |
| 361864 | soggyplace-zone1.mp3, soggyplace-zone3.mp3, soggyplace-zone4.mp3 | 3 | soggy place 1/3/4 (swamp) | DB2 |
| 113560 | mus_80_ashvanecompany_h.mp3, mus_80_bloodsacrifice_h.mp3, mus_80_classicbattle_h.mp3 +15 | 18 | BfA set incl. kultiran_highseas, islands_adventure, stormsong | DB2 |

- **Files worth playing alone (DB2, files of the kits above):**
  - `mus_80_kultiran_highseas_h` 1781896.
  - `mus_80_islands_adventure_h1` 2146608.
  - `mus_80_stormsong_h` 2150462.
  - `MUS_C_Stormwind_High_Seas_Moment` 8180882.
  - `stormwind_highSeas-moment` 53210.
  - `soggyplace-zone1..5` 53695-53699.
- **Playback.**
  - Curator plays Forever music fileIDs with `PlaySoundFile(fileID, "SFX")`. It tries the Forever re-encode first, then the classic file (`AO/Curator/Data/CrateWeapon.lua:30-33`, `AO/Curator/UI/CaseFilm.lua:199`) (A). Copy that fallback pattern.
  - The "Music" channel and `PlayMusic` need a client check (§11).
  - Forever's own ZoneMusic rows name these sets: `MUS_C60_DrownedCity_NagaGeneral` (363078), `MUS_C60_Riverglades_EastwindShore` (352864), `Moment-StormwindSouthSeas` (6837), `Zone-PirateTavern` (362851) [2].

## 10. Recommended starter palette

**Backdrops (pick 1-3):**
1. 131823 Blackfathom Deeps loading screen: vanilla, underwater, DB2 in Forever's own loading-screen data.
2. 7963741 The Drowned City loading screen: Forever-only and on theme, DB2.
3. A lighter "study" wall for the journal: atlas `Professions-Recipe-Background-Fishing` (Listed) or `QuestBG-fishing` (Listed). Fall back to `UI-Frame-Neutral-CardParchmentWider` (A).

Add the 30-frame `ocean_h` water strip (§4.3) for motion.

**Frame art.**
- Main window: `NineSliceUtil.ApplyLayoutByName(frame, "WoodenNeutralFrameTemplate")`. Its `Neutral-NineSlice-*` pieces are A-grade.
- Fill: `UI-Frame-Neutral-CardParchmentWider` (A).
- Fallback backdrop: DialogBox-Border/Background-Dark/Header (A).
- Journal pages: `UI-Achievement-Parchment-Horizontal` (B: Podium) or the `QuestLog-main-background` atlas (A: OpenMap).
- Tab bodies: `collections-background-tile` (A).
- Fishing header: `Profession-overview-card-generic-fishing` (Blizz Camelot).
- Rarity: `auctionhouse-itemicon-border-*` + `bags-glow-*` (Blizz), with toasts `LootToast-*`/`LegendaryToast-background` (B), or the A-grade `Interface\LootFrame\LootToast` texture (Curator).
- Coins: `Coin-Gold/Silver/Copper` (Blizz).

**Fish visuals (34 displays; 25 are A via Curator; tier ideas are INFERRED).**

| Display | Model | Skin | Scale | Shows | Grade: evidence | In Classic Era |
|---|---|---|---|---|---|---|
| 4878 | `Fish.m2` | (baked) | 1.00 | small single fish ('School of Fish' critter) | A: `AO/Curator/Data/Darkshore.lua:14` | yes |
| 143514 | `FishPiranha01.m2` | (baked) | 1.30 | piranha critter | DB2: CDI row only | no (Forever-only) |
| 149177 | `fishpterois.m2` (C) | fishpterois_blue.blp | 1.00 | lionfish, blue | DB2: CDI row only | no (Forever-only) |
| 245 | `Frenzy.m2` | FrenzySkinBlue.blp | 1.25 | Frenzy fish, blue | A: `AO/Curator/Data/Darkshore.lua:38` | yes |
| 7449 | `Frenzy.m2` | FrenzySkinYellow.blp | 1.25 | Frenzy fish, yellow | A: `AO/Curator/Data/Barrens.lua:50` | yes |
| 15234 | `Frenzy.m2` | FrenzySkinRed.blp | 2.00 | Frenzy fish, red | A: `AO/Curator/Data/Dalaran.lua:340` | yes |
| 6297 | `Frog.m2` | Frogtropical.blp | 1.00 | frog, tropical | A: `AO/Curator/Data/Maraudon.lua:16` | yes |
| 6296 | `Frog.m2` | FrogBlueSpots.blp | 1.00 | frog, blue spots | A: `AO/Curator/Data/Zephras.lua:19` | yes |
| 342 | `Crab.m2` | CrabSkinBronze.blp | 1.00 | crab, bronze | A: `AO/Curator/Data/Westfall.lua:36` | yes |
| 979 | `Crab.m2` | CRABSKINSAPHIRE.BLP | 1.00 | crab, sapphire | A: `AO/Curator/Data/Darkshore.lua:37` | yes |
| 1938 | `Crab.m2` | CRABSKINVERMILLIAN.BLP | 0.85 | crab, vermilion | A: `AO/Curator/Data/Durotar.lua:34` | yes |
| 147042 | `Crab.m2` | CrabSkinDarkDiamond.blp | 2.00 | crab, dark diamond | DB2: CDI row only | no (Forever-only) |
| 1244 | `SeaTurtle.M2` | SeaTurtleSkin.blp | 1.00 | sea turtle | A: `AO/Curator/Data/Blackfathom.lua:20` | yes |
| 5126 | `SeaTurtle.M2` | SeaTurtleSkinBlue.blp | 1.00 | sea turtle, blue | A: `AO/Curator/Data/Wailing.lua:30` | yes |
| 2307 | `SeaTurtle.M2` | SeaTurtleSkinWhite.blp | 1.15 | sea turtle, white | A: `AO/Curator/Data/Needles.lua:65` | yes |
| 12192 | `Shark.M2` | SHARKSKINBLUE.BLP | 1.15 | shark, blue | A: `AO/Curator/Data/Dustwallow.lua:144` | yes |
| 12193 | `Shark.M2` | SharkSkinBrown.blp | 0.85 | shark, brown | A: `AO/Curator/Data/Durotar.lua:248` | yes |
| 2851 | `HammerHead.M2` | SHARKSKINBLUE.BLP | 1.00 | hammerhead, blue | A: `AO/Curator/Data/Wetlands.lua:148` | yes |
| 143835 | `ToothlessShark.M2` | Toothless_Shark.blp | 5.00 | toothless shark | A: `AO/Curator/Data/Dalaran.lua:136` | no (Forever-only) |
| 2836 | `Threshadon.M2` | ThreshadonSkinAqua.blp | 1.00 | threshadon (long-necked sea beast), aqua | A: `AO/Curator/Data/Blackfathom.lua:24` | yes |
| 130113 | `manaray.m2` | manaray_blue.blp, manarayemissive_blue.blp | 1.00 | mana ray | A: `AO/Curator/Data/Dalaran.lua:22` | no (Forever-only) |
| 142288 | `SeaSnake.M2` | SeaSnake_blue.blp | 1.00 | sea snake | DB2: CDI row only | no (Forever-only) |
| 138221 | `seaserpent.m2` | seaserpant_blue.blp | 1.00 | sea serpent | DB2: CDI row only | no (Forever-only) |
| 4591 | `Orca.m2` | ORCASKINBLACK.BLP | 1.00 | orca | DB2: CDI row only | yes |
| 1079 | `Murloc.m2` | SahauginskinBlue.blp | 1.50 | murloc | A: `AO/Curator/Data/Darkshore.lua:144` | yes |
| 15369 | `BabyMurloc.m2` | MurlocBabyBlue.blp | 0.65 | baby murloc, blue | DB2: CDI row only | yes |
| 15396 | `BabyMurloc.m2` | MurlocBabyPink.blp | 0.65 | baby murloc, pink | DB2: CDI row only | yes |
| 1246 | `Lobstrok.M2` | LobstrokBlack.blp | 0.55 | makrura (lobster-folk), black | A: `AO/Curator/Data/Durotar.lua:28` | yes |
| 2835 | `Lobstrok.M2` | LobstrokblueGreen.blp | 0.85 | makrura, blue-green | A: `AO/Curator/Data/Barrens.lua:83` | yes |
| 4763 | `NagaMale.m2` | NagaMaleSkinBlue.blp | 1.00 | naga, male | A: `AO/Curator/Data/Dalaran.lua:116` | yes |
| 4973 | `Siren.M2` | SirenSkinBlue.blp | 1.00 | naga siren | A: `AO/Curator/Data/Dalaran.lua:273` | yes |
| 144023 | `Gilgoblin.M2` | Gilgoblin.blp, GilgoblinHair00_00.blp | 1.00 | gilgoblin | A: `AO/Curator/Data/Dalaran.lua:125` | no (Forever-only) |
| 10898 | `Hydra.M2` | HydraSkinBlue.blp | 1.00 | hydra, blue | A: `AO/Curator/Data/Ashenvale.lua:25` | yes |
| 129945 | `kelpelemental.m2` | (baked) | 1.00 | kelp elemental | DB2: CDI row only | no (Forever-only) |

- **Suggested rarity ladder (I):**
  - Common: Frenzy, Fish, frogs, crabs, baby murlocs.
  - Uncommon: sea turtles, makrura, piranha.
  - Rare: sharks, hammerhead, threshadon, sea snake.
  - Epic: mana ray, sea serpent, hydra, orca, lionfish.
  - Legendary "visitors": naga, gilgoblin, kelp elemental, toothless shark.
- **Icon fallback:** the 27 vanilla and 17 Forever-new icons in §3.3, all used by Forever items.

**Decor (19 to start):**
- Chest01 196976 (A) and the Ahn'Qiraj chest 200952 (A).
- Gold piles 200136/200137 (A).
- Giant clam open/closed 196998/196999.
- Anchors 197836/197838.
- Wrecked rowboat 190677, ship's bell 200891.
- Seaweed 200829/200840, plant 200819.
- Azshara coral tree 201355, starfish 201331.
- Murloc altar 198717, great pearl 198719.
- Naga statue 201452.
- Fishing bobber 201000.
- All of these load by fileID through `SetModelByFileID`.

**Effects:**
- Bubbles 165411 (also GODI 134135) and 199932.
- Loot sparkle 165434.
- Coin burst 2532429.
- Water splash 2024066.
- 2D: proc flipbook (A: GlowingBars), starburst (A: Leatrix_Maps).

**Sounds (15):**
- Fishing: 3407, 3355.
- Water: 8437, 12588, 133299.
- Ambience: 1114, 131153.
- Rewards: 120, 1277, 888, 31578, 63971.
- UI: 850/851 and 836.

**Music:** 363078 (Drowned City naga) for the tank, and 352864 (Eastwind Shore) or 6837/361816 ("High Seas") for calm.

## 11. Client-probe list (to reach `client-verified`)

The current probe tests creature display IDs through `PlayerModel:SetDisplayInfo` + `GetModelFileID` (`AzerothAquarium/Capture/Probe.lua:329-358`). It needs four more checks:

1. **Displays, DB2-only first:** `/aquarium models 143514 149177 147042 142288 138221 4591 15369 15396 129945 4878 15234 143835 130113 144023`. Expect `GetModelFileID` = the CMD fileID in §3.1.
   - **To identify the 40 unnamed Forever models (§3.2), screenshot each:** 15374 15375 136071 142071 137308 137726 138177 138344 139660 140380 141478 142196 144267 144287 144924 145087 145131 145488 145591 145729 145730 145731 145732 146599 146600 146674 146780 146825 146832 146842 146849 146866 147403 148274 148664 148665 148666 148833 4613 149143.
2. **FileID models (new):** run `actor:SetModelByFileID(f)`, then `IsLoaded()`/`GetModelFileID()`, on the §5 decor and §7 effect fileIDs plus 219404-219411. Log blank or untextured results by eye or screenshot.
3. **Atlases and textures (new):** run `C_Texture.GetAtlasInfo(name)` over every §4.2 atlas. Run `C_Texture.GetFilenameFromFileDataID(f)` over §4.1, §4.3 and §6 fileIDs, plus `ocean_h` 219855 and the `c60` files 8164414/8164442.
4. **Sounds (new):** `PlaySound(kit, "SFX")` returns `willPlay, handle` for every §8 kit. Run `PlaySoundFile(f, "Music")` for 8200652 and 1781896, then `StopSound(handle)`. Run it with SFX volume low.

## 12. Open questions and not-found

1. Does a ModelScene actor render GO doodads with their particle emitters (bubbles, sparkles) at UI scale? Curator proves loading only for chests, gold piles, trees and gifts (A).
2. What do `Marine-NineSlice-*`, the `c60` profession cards and the caustic glue textures look like? They need an in-client preview; the file names don't say.
3. Are the files in §3.2 (seahorse, octopus, goldfish...) in Forever's CASC at all? This needs the probe; there is no DB2 path to them.
4. Pixel sizes and aspect ratios of the Forever `MainImage` loading screens: not found in the client tables.
5. Kit-to-model links for `SetSpellVisualKit` (SpellVisualKit, SpellVisualKitModelAttach): not researched. FileID effect models cover the need.
6. DB2 exports lack server hotfixes [11]. A hotfix could add rows (for example new displays) that these tables don't show.

## Sources

1. wago.tools builds API, product `wowf` 1.60.1.71139 (created 2026-11-25): https://wago.tools/api/builds (saved `SC/web/builds_api.json`).
2. wago.tools DB2 CSV exports, build 1.60.1.71139: `https://wago.tools/db2/<Table>/csv?build=1.60.1.71139`. Tables: CreatureDisplayInfo, CreatureModelData, Creature, GameObjectDisplayInfo, GameObjects, SpellVisualEffectName, UiTextureAtlas, UiTextureAtlasElement, UiTextureAtlasMember, ManifestInterfaceData, SoundKit, SoundKitEntry, ZoneMusic, SoundAmbience, ZoneIntroMusicTable, LoadingScreens, Map, LiquidType, LiquidTypeXTexture, Item, ItemSparse. Local copies are in `SC/dl/*_71139.csv`. `SoundKitName` returned "Table not found".
3. The same exports for Classic Era 1.15.9.70576 (CreatureDisplayInfo, CreatureModelData, GameObjectDisplayInfo, UiTextureAtlasElement, ManifestInterfaceData) and retail 12.1.7.71138 (UiTextureAtlasElement, ManifestInterfaceData, CreatureDisplayInfo), for comparison: `SC/dl/*_70576.csv`, `SC/dl/*_12.1.7.71138.csv`.
4. wowdev/wow-listfile release 202611291806, `verified-listfile-withcapitals.csv`: https://github.com/wowdev/wow-listfile/releases/tag/202611291806 (`SC/listfile/`).
5. Same release, `community-listfile-withcapitals.csv` (names may be guesses) (`SC/listfile-community/`; filtered to Forever-referenced IDs in `SC/out/community_names_for_forever_ids.tsv`).
6. wago.tools file search, used for a few unnamed IDs: https://wago.tools/files?search=8200652 (similarly 8180882, 8158702, 8195285 and the loading-screen IDs).
7. Blizzard Forever UI source, Gethe/wow-ui-source branch `forever` @ d9c22e3 "1.60.1 (71139)": https://github.com/Gethe/wow-ui-source/tree/forever (local `UI/`). Key files: `Blizzard_SharedXML/Mainline/SoundKitConstants.lua`, `Blizzard_SharedXML/Mainline/NineSliceLayouts.lua`, `Blizzard_SharedXML/NineSlice.lua`, `Blizzard_Colors/Mainline/ColorConstants.lua`, `Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBookTemplates.xml:262`, `Blizzard_FrameXMLBase/Constants.lua:18`, `Blizzard_UIPanels_Game/Mainline/LootFrame.lua:139`.
8. ForeverAPI @ d7ba56e (zmarotrix/ForeverAPI): `FA/docs/api.json` (function and widget signatures) and `FA/dumps/1.60.1.70862/20261108-200900.json.gz` (`tables`): https://github.com/zmarotrix/ForeverAPI.
9. Installed Forever addons, `AO/`: Curator (`UI/Card.lua`, `UI/DiscoveryPage.lua`, `Core.lua`, `Collection.lua:173`, `Data/*.lua`, `Data/CrateWeapon.lua`, `UI/CaseFilm.lua`), FlightMinigames, Podium, RareScanner, OpenMap, Overlord, ExtendedVendorForever, ForeverCore, ForeverCCG, GlowingBars, LootTriage, NodeSight, NeedRoll, ProfPlanner and DBM-Core. Which addons run comes from the SavedVariables listing in `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/WTF/Account/<account>/SavedVariables/` and their TOC `## Interface` lines. The one-pass index is `SC/out/addon_index.txt`.
10. Repo state: `/home/corey/projects/azeroth-aquarium/STATE.md`; `/home/corey/projects/azeroth-aquarium/AzerothAquarium/Main.lua:69-82`; `/home/corey/projects/azeroth-aquarium/AzerothAquarium/Capture/Probe.lua:329-358`.
11. Sibling research: `/home/corey/projects/azeroth-aquarium/docs/research/forever-api.md` (render APIs, SOUNDKIT, PlaySoundFile), `competitor-addons.md` (Vibe icon fish, OneCast gems), `forever-fishing.md` (catch catalog, hotfix caveat).
12. Generated tables and scripts: `SC/tools/{load,catalog,palette,frames,addonref2,blizzref,needed_ids}.py`; `SC/tools/palette_spec.json`, `SC/tools/frames_spec.json`; outputs `SC/out/*.tsv|md`.
