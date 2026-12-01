# Pitch: Relics, Rarities and Regalia

Date: 2026-12-01 · Status: pitch

**Lens: rare cosmetics and collections.** The owner, verbatim, in the request relayed to this workflow on 2026-12-01: "Do dungeons and raids tie into the progression system as well? I am wondering about, say, aquatic bosses and their role as tank members, pets, etc, rare cosmetics. Go CRAZY with this idea I want everything thematic to be able to bolster the tank idea. We can even think about later "Expansions" where there is an adjacent shore to the tank for amphibious lads". This pitch's answer is yes: dungeons and raids feed the tank through things you collect and show off. Power, and the best tier of every trophy, stay with fishing.

**How to read.**
- **Tags.** [V] VERIFIED: a 71139 client DB2 row, Blizzard's Forever UI source or another primary source. [L] LEAD: addon data, wikis, guides, forums. [I] INFERRED. A cited research row keeps that document's tag.
- **Untagged text is design.** It is a proposal, labelled DEFAULT (unconfirmed) under `D/README.md:8-9` until the owner rules.
- **Citations** are `alias/file:line`, and each alias expands to the absolute path in the table below. The DB2 CSVs come from `https://wago.tools/db2/<Table>/csv?build=1.60.1.71139`.
- **IDs.** Every ID is in a cited research row or a 71139 CSV row, and Appendix A lists the rows I checked on 2026-12-01. Anything else says "ID TBD from <source>".
- **Labels.** C1-C36 are this pitch's ideas and S1-S12 its client signals (§2). K-codes and P-probes are the GDD's (`D/gdd.md:138-209,786-813`). "Feats" is the single achievement list that the Tidemarks were folded into (`D/brief.md:121`). Where the task brief says "Tidemarks deeds", this pitch says Feats.

| Alias | Absolute path |
|---|---|
| `D/` | `/home/corey/projects/azeroth-aquarium/docs/design/` |
| `R/` | `/home/corey/projects/azeroth-aquarium/docs/research/` |
| `UI/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/` (Blizzard Forever UI, 1.60.1.71139) |
| `FA/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/docs/` (in-game API dump, build 70862) |
| `DB/` | `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/` (71139 CSVs) |
| `IS/` | `/home/corey/.cache/azeroth-aquarium-scratch/instance-signals/db2/` (71139 CSVs) |
| `BS/` | `/home/corey/.cache/azeroth-aquarium-scratch/boss-and-shore-assets/dl/` (71139 CSVs) |
| `CS/` | `/home/corey/.cache/azeroth-aquarium-scratch/cosmetics/dl/` (fetched for this pitch: UiMap 71139) |
| `LF/` | `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/listfile-community/` (community file-name list; names [L]) |

## 0. The pitch on one screen

- **Yes: every water boss leaves something in the tank.** It adds a relic piece to its instance's **Reliquary** (C1-C4) and a plaque to the **Hall of Depths**, a new wing of the Trophy Wall (C11). The great ones also leave a **likeness**: the boss itself at pet size, alive in your aquarium (C15).
- **Bosses become tank members, and "every fish is one you caught" still holds** (`D/gdd.md:87`). A likeness is not a fish. It takes no display slot, eats nothing, never sulks, produces nothing and never breeds. It is the living centrepiece of its Reliquary.
- **Pets.** Companions can wear boss liveries (C17). The aquatic rares you meet in the open world become visitors (C18). Your account's own aquatic WoW pets drop by as guests (C19).
- **Rare cosmetics.** Loading-screen vistas (C7), relic light (C8), spell-visual flourishes (C9), Blizzard's own boss banner and boss rings (C10-C12), emblems and painted reef cards (C13-C14), titles (C21-C23), the real boss loot you looted (C24) and the Angler's Camp (C25).
- **Fishing crowns everything.** A kill earns a Bronze plaque. A catch in that boss's home water earns Silver, and a Lunker or the page's Legend earns Gold (C11). A likeness arrives as stone and wakes on your first catch in its water (C16). The one Legendary relic is Gahz'ranka, a boss you summon with a fish (C26).
- **Power stays where it is.** There is no new currency, meter, window, timer or daily (`D/brief.md:108-110`). Depths Feats give titles only (C21). Boss plaques sit outside the Trophy Wall's +10 % (`D/gdd.md:200`), and Reliquaries use the existing set rule and nothing more (`D/gdd.md:175`).
- **Passive and keyed by ID.** Everything keys on what a passive addon can read: instanceID, encounterID, loot receipts, account Legacy criteria, statistics, titles and the pet journal (§2). Enemy names and GUIDs are secret inside dungeons, so nothing keys on them (`R/instance-signals.md:11`) [V].
- **The Tideline, a later expansion.** A shore strip beside the water holds the amphibious lads: basking crocolisks, naga rising from the surf, and Gill the gilgoblin fishing off your dock (C34-C36).

## 1. Owner decisions this pitch keeps

| Decision | How this pitch keeps it |
|---|---|
| One account-wide aquarium (`D/owner-forks.md:9-15`) | A kill or loot receipt on any character counts once, for the account. Legacy criteria carry the account flag (`R/instance-signals.md:196`) [V] |
| Nothing owned is ever lost (`D/owner-forks.md:17-22`) | Relics, likenesses, plaques and titles never decay or leave |
| Other activities feed the tank; fishing stays the centre (`D/owner-forks.md:57-69`) | Every idea is optional and cosmetic or collection-first, and the top tier of each needs a catch (§7) |
| No gambling; visible pity (`D/owner-forks.md:100-101`) | Unlocks are deterministic first kills. The addon adds no roll; the only chance involved is WoW's own loot table (C24) |
| Distinct from My Aquarium; no "ornaments" naming (`D/owner-forks.md:102-103`) | Relics come per boss, keyed by encounter-ID sets, with fishing tiers and living likenesses (risk 10 in §9) |
| Seasonal content carries no power (`D/owner-forks.md:104-105`) | Nothing here is seasonal |
| Robust, never bloated or mobile-gamey (`D/brief.md:101-114`) | Everything folds onto six existing surfaces, with no new currency, meter, window, timer or daily (§6.1) |
| Tidemarks fold into Feats; pity shows on hover (`D/brief.md:121,124`) | Dungeon titles live in the one Feats list (C21). No idea here needs pity |
| Blizzlike UI (`D/brief.md:90-99`) | Blizzard atlases, toasts and sound kits only (§3) |
| Passive (`D/gdd.md:94`) | The addon observes events, loot and collections, and never touches an item |

## 2. Client signals (S1-S12) and home waters

| S | What it tells us | How | Evidence |
|---|---|---|---|
| S1 | Which instance you are in | `IsInInstance()`, plus the 8th return of `GetInstanceInfo()` (Map.ID). Both are plain in party instances | `R/instance-signals.md:7,90-91` [V dump 70862; L that it equals Map.ID]; P18 |
| S2 | A boss died | `ENCOUNTER_END` gives the encounterID, difficultyID and success (1 = kill). It was plain 26 of 26 times in party instances. Guard it with `issecretvalue` and key on the boss's whole ID set | `R/instance-signals.md:9,108,115-116,136-137,219` [V dump 70862]; raids are unprobed (`:147`) |
| S3 | The kill stuck | `GetInstanceLockTimeRemainingEncounter(i)` returns isKilled | `R/instance-signals.md:157,220` [V types; I use] |
| S4 | Account history | Account-flagged Legacy criteria, read with `GetAchievementCriteriaInfo`: Spelunker 62031-62033 / 64016-64018; Conqueror 684 / 64030, 62034 / 64019, 62035 / 64020 | `R/instance-signals.md:189-196,206`; `IS/Achievement.csv:69,299-303,384-388,398` [V rows; I behaviour] |
| S5 | Character history | `GetStatistic` boss kills: 6137 Aku'mai, 15028 Mutanus, 1098 Onyxia, 63580 "The Wild King kills (Hyjal Summit)", 63581 "Sonya Darkhallow Kills (Barrow Deeps)" | `IS/Achievement.csv:146,207,218,330-331` [V rows]; `R/instance-signals.md:207` [I return values] |
| S6 | A catch, and where | The GDD's catch pipeline, tagged with the uiMapID (S11) or the instanceID (S1) | `D/gdd.md:218-219`; `R/instance-signals.md:161-166` [V outside instances; I inside] |
| S7 | You looted an item | `CHAT_MSG_LOOT` has no lockdown flag and was plain 2,746 of 2,746 times. Take the itemID from its link and tag it with S1 | `R/instance-signals.md:79,162` [V dump 70862] |
| S8 | You met an open-world rare | An enemy's `UnitGUID` is plain in the open world and secret in party instances. Parse the creature ID from the GUID | `R/instance-signals.md:70-71` [V secrecy; I parse]. Which event to watch needs client probe |
| S9 | The titles you hold | `IsTitleKnown(mask)` and `GetTitleName(mask)`, which Forever's character sheet calls | `FA/api.json:347163-347187`; `UI/Blizzard_UIPanels_Game/Camelot/PaperDollFrame.lua:3317-3318` [V] |
| S10 | The pets you own | `C_PetJournal.GetNumPets`, `GetPetInfoByIndex` and `GetPetInfoByPetID` (which returns the creatureID and displayID). Forever's pet journal calls all three | `UI/Blizzard_Collections/Blizzard_Collections.toc:28`; `UI/Blizzard_Collections/Classic/Blizzard_PetCollection.lua:239,256,586` [V code]. Collections are native and account-wide; battle pets are unconfirmed (`R/wow-progression-systems.md:66,78`). Live contents need client probe |
| S11 | Your zone page | `C_Map.GetBestMapForUnit("player")` returns the uiMapID | `R/forever-api.md:270` [V] |
| S12 | Guildmates | HELLO and VISIT. Nothing is sent inside instances or under the Chat or Encounter restriction | `D/gdd.md:587-597`; `R/instance-signals.md:84` [V limits]; P8, P20 |

**Never used:** names, GUIDs inside instances, boss yells, the combat log, PARTY_KILL and UNIT_DIED. Nor My Aquarium's "loot your dead target" fallback, which cannot credit anything in Forever dungeons (`R/instance-signals.md:156,222`) [V/I]. The GDD's dungeon row still names that fallback (`D/gdd.md:559`); this pitch drops it.

**Home waters.** An instance's home page is the zone page around its entrance. It sets the Silver and Gold plaques (C11), wakes likenesses (C16) and hosts depth derbies (C33).

| Instance (Map) | Home page (uiMapID) | Evidence |
|---|---|---|
| Blackfathom Deeps (48) | Ashenvale (1440) | exterior area 2797 under Ashenvale 331: `BS/AreaTable_71139.csv:982,286`; `CS/UiMap_71139.csv:32` [V] |
| The Drowned City (2970) | Stranglethorn Vale (1434) | Sunken Hollow 17853 under area 33: `BS/AreaTable_71139.csv:1376,29`; `CS/UiMap_71139.csv:26` [V] |
| Zul'Farrak (209) | Tanaris (1446) | area 978 under 440: `BS/AreaTable_71139.csv:568,391`; `CS/UiMap_71139.csv:38` [V] |
| Dire Maul (429) | Feralas (1444) | area 2577 under 357: `BS/AreaTable_71139.csv:954,312`; `CS/UiMap_71139.csv:36` [V] |
| Alcaz Prison (2994) | Dustwallow Marsh (1445) | Alcaz Island 2079 under 15: `BS/AreaTable_71139.csv:801,14`; `CS/UiMap_71139.csv:37` [V] |
| Excavation Site: Wetlands (2998) | Wetlands (1437) | area 17732 under 11: `BS/AreaTable_71139.csv:1365,10`; `CS/UiMap_71139.csv:29` [V] |
| Gnomeregan (90) | Dun Morogh (1426) | area 133 under 1: `BS/AreaTable_71139.csv:116,2`; `CS/UiMap_71139.csv:18` [V] |
| Wailing Caverns (43), Deadmines (36), Maraudon (349), Sunken Temple (109) | The Barrens (1413), Westfall (1436), Desolace (1443), Swamp of Sorrows (1435) | No exterior area row was found, so this rests on Classic geography [I]. UiMap rows: `CS/UiMap_71139.csv:5,28,35,27` [V] |

## 3. The Regalia ladder: how rarity presents

Rarity here means how hard a thing was to earn, shown in WoW's quality colours. The addon rolls nothing here, so there is nothing to pity; the only chance is a real WoW drop (C24). It never multiplies production, unlike a fish's quality (`D/gdd.md:146`).

| Tier | Earned by (examples) | Frame and glow | Reveal (once, after you leave the instance and combat) | Sound |
|---|---|---|---|---|
| Uncommon | a vista on first entry; a sighting; a guest | `bags-glow-green` | a trip-summary or ledger line only | none |
| Rare | a boss's relic piece; a Bronze plaque; Spoils | `auctionhouse-itemicon-border-blue` | `LootToast-LessAwesome` (276×80) | 878 `IG_QUEST_LIST_COMPLETE` |
| Epic | a likeness; a complete Reliquary; a Silver plaque; a raid emblem; a boss family | `auctionhouse-itemicon-border-purple` | `LootToast-MoreAwesome` (276×96), or the Relic banner (C10) | 31578 `UI_EPICLOOT_TOAST` |
| Legendary | a Gold plaque; Gahz'ranka; every Reliquary; Master Angler regalia | `auctionhouse-itemicon-border-orange`, plus `LegendaryToast-OrangeStarglow` | `LegendaryToast-background` (302×119) | 63971 `UI_LEGENDARY_LOOT_TOAST` |
| Heirloom (account) | anything earned before install (C29) | `bags-glow-heirloom`, `auctionhouse-itemicon-border-account` | one login-ledger line covering all of it | none |

- **Evidence.** Borders and glows: `R/wow-assets.md:273-278`. Toasts: `R/blizzlike-ui.md:196-198`. Sounds: `R/wow-assets.md:422-424` and `R/blizzlike-ui.md:230,232`. Atlas rows are in Appendix A [V].
- **Colours** come from `ITEM_QUALITY_COLORS` and `ColorManager` at run time and are never hard-coded (`R/blizzlike-ui.md:55-56`) [V].
- **Reveals** last about 3 s and are skipped with a click. They wait for combat to end (`D/gdd.md:240`), and each instance run gets one reveal, never one per piece. The owner bans long unskippable reveals and notification spam (`D/brief.md:109-110`).

## 4. The ideas

Each header gives the idea's rarity, its power budget and its signal. The bullets give how you get it, what it does in the tank, and its assets.

### 4.1 Reliquaries: relic sets keyed by encounter ID

**C1. Reliquaries: one relic per water boss.** *Rare per piece, Epic per set · power: the existing set rule only · S2, then S3; S4 and S5 for history*
- *Get:* the account's first kill of each water-themed boss adds that boss's piece, keyed by any ID in the boss's set. This replaces K65's "2 decor pieces per clear" (`D/gdd.md:204`) with one piece per water boss, so mid-bosses matter too.
- *Tank:* pieces are decor, placed with Arrange against Comfort, from 1 (small) to 8 (centrepiece) (`D/gdd.md:175`). A Reliquary is complete when all its pieces are placed, which makes it a K36 set like any theme set, with no new bonus.
- *Unlike My Aquarium,* whose 28 dungeon "ornaments" unlock on a final-boss kill, matched by boss name (`R/competitor-addons.md:96,98`) [V].

**C2. The Blackfathom Reliquary (Map 48).** *Rare to Epic · existing set rule · S2*
- *Pieces* (ID sets: `R/boss-and-shore-assets.md:87-91` [V rows; L which set fires]):
  - Ghamoo-ra {2916, 2761, 2697} → giant sea-turtle shell 201475.
  - Lady Sarevess {2915, 2762, 2699} → naga priestess statue 201452, already the GDD's own example (`D/gdd.md:526`).
  - Gelihast {2914, 2763, 2704} → murloc altar 198717.
  - Old Serra'kis {2912, 2765} → threshadon carcass 201573.
  - Aku'mai {2910, 2767, 2891} → its likeness, the centrepiece (C15).
- *Assets:* fileIDs at `R/wow-assets.md:309,311,333` and `R/boss-and-shore-assets.md:263`, with GODI rows in Appendix A [V]. Twilight Lord Kelris (2911) and Lorgus Jett (2913) are not water bosses [I] and give nothing.

**C3. The Sunken Hollow Reliquary: The Drowned City (Map 2970), the flagship.** *Rare to Epic · existing set rule · S2 with 3474-3476, 3478, 3511, 3479*
- *Pieces* (`R/instances-and-bosses.md:101-106` [V IDs; L names, order and bodies]):
  - Zul'Alai 3474 → troll chest 197063.
  - Var'Taka 3475 → naga trident 366782.
  - Captain Dreadrise 3476 → Deadmines anchor 197836. The subzone "The Unsinkable" is probably his wreck (`R/instances-and-bosses.md:249`) [I].
  - Deathless Guardians 3478 → giant snake skull 201486.
  - Primeval Elemental 3511 → an Abyssal Maw coral chunk, creature display 129916 (`R/wow-assets.md:329`).
  - Min'loth the Serpent 3479 → troll serpent statue 190348, for his "Altar of the Serpent", area 17040 (`R/instances-and-bosses.md:249`).
- *Centrepiece:* Var'Taka's likeness, Forever's own naga lord 144487 (`R/boss-and-shore-assets.md:136`). Min'loth's serpent form has no known display: ID TBD from a client probe (`R/boss-and-shore-assets.md:157`).
- *Vista:* 7963741, with the naga theme 363078 or the pirate theme 363077 (`R/wow-assets.md:352,449-450`) [V].

**C4. The other water Reliquaries.** *Rare to Epic · existing set rule · S2*

| Instance (Map) | Boss (encounter) → piece | Centrepiece likeness | Vista |
|---|---|---|---|
| Wailing Caverns (43) | Kresh (587) → sea-turtle shell 201476 | Mutanus (592), display 4088 | 131882 |
| Deadmines (36) | Cookie (2746) → cargo net 198090 | Cookie, 1305 | 131833 |
| Zul'Farrak (209) | Hydromancer Velratha (593) → piece ID TBD from GameObjectDisplayInfo 71139 | Gahz'rilla (594), 7271 | 131885 |
| Maraudon (349) | — | Rotgrip (428), 13589 | 131850 |
| Dire Maul (429) | — | Hydrospawn (344), 5489 | 131835 |
| Gnomeregan (90) | — | Viscous Fallout (2769), 5497 | 131841 |
| Alcaz Prison (2994) | — | Tidemistress Ca'zass (3410), siren 4973 | 7963734 |
| Excavation Site: Wetlands (2998) | Highland Horror (3644) → a bog-beast likeness 9010 (a weak fit) | Saltspine (3480), albino crocolisk 144209 | 7963777 |
| Sunken Temple (109) | Jammal'an {3589, 488} → the Angler's Camp (C25) | — | 131872 |
| Zul'Gurub (309; not live) | — | Gahz'ranka (790), 15288 (C26) | 131886 |

- *Evidence.* Encounters: `R/boss-and-shore-assets.md:93-102` and `R/instances-and-bosses.md:107-125`. Displays: `R/boss-and-shore-assets.md:117-141` [V display rows; L boss → display]. Vistas: `DB/Map_71139.csv` → `DB/LoadingScreens_71139.csv` (Appendix A) [V].
- *Left out:* Skum, a thunder lizard, and Noxxion, a poison boss on a water-elemental body (`R/instances-and-bosses.md:116,120`). Which bosses count as water bosses is a design call from names and bodies (`R/instance-signals.md:143`) [I].

**C5. Raid regalia.** *Epic · none · S2 (raids unprobed), S4 Conqueror criteria, S5*
- A raid boss gets no likeness unless it is a water boss. A raid's first kill pins its emblem to a chamber frame (atlases `Raid` 50×50 and `DungeonSkull` 32×32: `R/boss-and-shore-assets.md:348`) and adds its vista.
- *Onyxia's Lair (249):* encounter 1084, Legacy "Conqueror of the Lair" 684 / 64030, statistic 1098 (`R/instances-and-bosses.md:350`; `IS/Achievement.csv:69,146,398`). Its vista is 131863 (`DB/Map_71139.csv:27` → `DB/LoadingScreens_71139.csv:8`) [V], the generic raid screen `LoadScreenRaid` (`LF/community-listfile-withcapitals.csv:25176`) [L name].
- *Hyjal Summit (2981) and Barrow Deeps (3052)* open on 9 Dec (`R/instances-and-bosses.md:81`) and have no Map or encounter rows yet (`R/instance-signals.md:147`). Their kill statistics already name "The Wild King" and "Sonya Darkhallow" (`IS/Achievement.csv:330-331`) [V], and neither name suggests water [I]. Encounter IDs TBD from the DungeonEncounter DB2 after the patch.

**C6. The boss's court: relic visitors.** *Uncommon · existing K30 gifts · derived from C1*
- A placed Reliquary adds its instance's creatures to that chamber's visitor pool, which relics already weight (`D/gdd.md:540`). The first visit of each is certain on the next chamber view; later visits roll as K30 does (`D/gdd.md:169`).
- *The court* [V displays; L NPC → display]:
  - Blackfathom: naga 4762, siren 4982, makrura 2835, turtles 1244 and 5026, threshadon 2836 (`R/instances-and-bosses.md:146`).
  - The Drowned City: naga 4763, sirens 4974 and 4975, murloc 983, makrura 2426, crab 981, water elemental 5561 (`:143`).
  - Alcaz Prison: siren 4972, naga 4764 (`:144`).
  - Excavation Site: turtles 4829 and 7114 (`:145`).
  - Maraudon: hydra 6737, turtle 6368, frog 6297 (`:147`).
- Fish-bodied trash, such as the Frenzy displays 15101 and 14528 (`:143`), is left out, so no visitor can be mistaken for a resident fish (`D/gdd.md:87`).

### 4.2 Vistas, light and spell visuals

**C7. Vistas: loading-screen backdrops.** *Uncommon · none · S1*
- *Get:* the account's first entry into an instance. It is a depth postcard beside the GDD's zone postcards (`D/gdd.md:481`).
- *Tank:* the chamber's backdrop layer (`D/gdd.md:512`) shows that instance's loading screen, and plays its music if you opt in (`PlaySound(kit)`, P21). The fallback is today's water gradient.
- *Assets* (Map → LoadingScreens, Appendix A [V]):
  - Classic screens: 131823 Blackfathom, 131882 Wailing Caverns, 131833 Deadmines, 131885 Zul'Farrak, 131850 Maraudon, 131835 Dire Maul, 131872 Sunken Temple, 131841 Gnomeregan, 131886 Zul'Gurub, and 131863 for raids.
  - Forever screens: 7963741 The Drowned City, 7963734 Alcaz Prison, 7963777 Excavation Site.
  - Drawing them with `SetTexture` is P7 (`R/wow-assets.md:374`) [I].
- *Unlike My Aquarium,* whose backgrounds unlock on a dungeon clear or a catch (`R/competitor-addons.md:99`) [V], a vista comes on entry, and its frame improves with fishing (C27).

**C8. Fathomlight: relic light.** *Epic · none · derived from C1*
- A complete Reliquary offers its chamber a light-and-fog preset in its instance's mood: deep blue for Blackfathom, jade for the Drowned City. Per-chamber light and fog are already a GDD layer (`D/gdd.md:514`); their effect on actors needs P3 [I]. It uses scene methods only, so it needs no asset ID.

**C9. Relic flourishes: spell-visual kits.** *by tier · none · derived*
- *Rare:* kit 55751 (the LootFX sparkle) on a new piece for its first day.
- *Epic:* kit 2896 (`CycloneWater_State`) around an awake naga or siren likeness. Curator plays this kit in Forever around aquatic rares such as Prince Nazjak and Lady Zephris (`R/boss-and-shore-assets.md:364`) [V].
- *Legendary:* kit 270748, a water column, for the arrival, then 2896.
- *Idle:* bubble kits 4149, 285616 or 270974. Their only effect type is the model attach, which makes them the safest choice (`R/boss-and-shore-assets.md:359,369`) [I].
- Free-standing kits ride the invisible carrier, display 11686, as Curator's do (`R/boss-and-shore-assets.md:360`) [V]. Each kit is one actor in K34's budget (`D/gdd.md:173`), and P5 probes them.

**C10. The Relic banner.** *Epic and above · none · derived*
- A likeness, a complete Reliquary or a Legendary relic is revealed on Blizzard's own boss banner, which Forever loads: `BossBanner-BgBanner-Top/Mid/Bottom`, `-SkullCircle` and `LootBanner-ItemBg`, in file 1093802 (`R/boss-and-shore-assets.md:345`) [V].
- One banner per instance run lists everything won, for example "Relic recovered: Blackfathom Deeps, 5 of 5".

### 4.3 Plaques, rings, emblems and cards

**C11. The Hall of Depths: boss plaques that fishing turns gold.** *Rare (Bronze), Epic (Silver), Legendary (Gold) · none · S2, S6*
- A new wing of the Trophy Wall. Each water boss kill mounts its plaque.
- **Bronze** comes with the kill. **Silver** comes with any catch on the boss's home page (§2) or on its Depth page (C27). **Gold** comes when that page gives you a Lunker or its Legend (`D/gdd.md:179-180`).
- *Power:* none. Boss plaques sit outside K61's +1 % per plaque (`D/gdd.md:200`), which stays a fishing reward.
- *Portraits* (render [I]):
  - Encounter Journal portraits, Listed in the 71139 manifest (`R/boss-and-shore-assets.md:329`): Aku'mai 607532, Ghamoo-ra 607613, Sarevess 607682, Gelihast 607609, Old Serra'kis 607733, Kresh 607676, Mutanus 607721, Cookie 5875506, Gahz'rilla 607604, Velratha 607652, Hydrospawn 607653, Rotgrip 607761.
  - Forever's own bosses have no portrait file, so they use `SetPortraitTextureFromCreatureDisplayID`. It is "verified" in the dump (`FA/api.json:364829-364855`), and RareScanner calls it in Forever (`R/boss-and-shore-assets.md:202`) [V].
- *Ring:* `UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold` (80×79), or `-Gold-Winged` (99×81) for a final boss (`R/boss-and-shore-assets.md:347`) [V].

**C12. Rank rings for the wild.** *Epic (Lunker), Legendary (Legend) · none · the existing catch rolls (`D/gdd.md:255,258`)*
- This is the fishing side of the same regalia. A Lunker's card and badge wear `UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Silver-Winged` (110×89), and a Legend's wear the `-Gold-Winged` ring. Forever's target frame gives these rings to rare elites and bosses (`R/boss-and-shore-assets.md:347`) [V], so a fish you caught wears a dungeon boss's crown.

**C13. Emblems.** *Epic · none · derived from C1*
- A complete Reliquary unlocks a corner emblem for any chamber frame. The emblem is its LFG icon (Blackfathom 136325, Wailing Caverns 136364, Deadmines 136332) or a boss achievement icon (Aku'mai 236403, Mutanus 236425) (`R/boss-and-shore-assets.md:331-332`) [V Listed; I render].
- The frame ladder itself stays the GDD's (`D/gdd.md:511`); an emblem is a small layer on top of it. The Bloodsail trim is in C22.

**C14. Relic cards on painted reef art.** *collection · none · derived*
- The Collections page shows each Reliquary as a card on `islands-queue-card-whisperingreef` (412×268). Murloc sets go on `-murlocs`, naga and siren sets on `-naga`, and the Sightings page on `-makrura` (`R/boss-and-shore-assets.md:349`; rows in Appendix A) [V present; I render].
- Missing pieces show as silhouettes with the instance's name. The back of a card carries a caption in our own words over the Encounter Journal lore art (Blackfathom 608234, Wailing Caverns 608313: `R/boss-and-shore-assets.md:330`).

### 4.4 Likenesses, liveries and guests: the "tank members"

**C15. Likenesses: bosses as small, living tank members.** *Epic (Gahz'ranka: Legendary) · none · S2; S4 and S5 for history*
- *Get:* the account's first kill of a boss on the roster below.
- *Tank:* the boss's own display, shrunk to about 3 yd at render time.
  - Blizzard ships its Baby Shark as the adult shark model at scale 0.2 (`R/boss-and-shore-assets.md:189,194`) [V]. The scale comes from `GetActiveBoundingBox()` (`:196`).
  - Each likeness lives in one chamber. The likeness named as centrepiece in C2-C4 completes its Reliquary (8 Comfort); the others are extras you can place anywhere.
  - It moves only with the animations its model has (`:206-242`): turtles swim, naga can Emerge, and the kelp elemental only stands, submerges and emerges (`:228`) [V].
- *Never a resident:* it gets no slot, food, mood, production, breeding or Codex row, so "every fish is one you caught" holds (`D/gdd.md:87`). One likeness per chamber is on view at a time, and it counts as one actor in K34 (`D/gdd.md:173`). Under Focus 3D it becomes a round portrait on a plinth (`R/boss-and-shore-assets.md:202`).
- *Roster.* Each display is followed by the factor that makes it about 3 yd (`R/boss-and-shore-assets.md:119-141` [V; L boss → display]):
  - Aku'mai 2837 (0.18; its silver hydra skin is unique), Gahz'rilla 7271 (0.12), Gahz'ranka 15288 (0.12).
  - Mutanus 4088 (0.57), Cookie 1305 (1.76), Gelihast 1773 (1.15).
  - Ghamoo-ra 5027 (0.44), Kresh 5126 (0.66).
  - Sarevess 4979 (0.81), Ca'zass 4973 (1.05), Var'Taka 144487 (0.84).
  - Old Serra'kis 1816 (0.29), Hydrospawn 5489 (0.51), Viscous Fallout 5497 (0.68).
  - Saltspine 144209 (0.29), Rotgrip 13589 (0.10).
  - The Primeval Elemental waits until a screenshot settles 129945 against 143898 (`:137`).

**C16. Awakening: a likeness wakes when you fish its water.** *state, not a tier · none · S6, S11*
- A new likeness arrives still and stone-grey. Your first catch on its home page (§2), or on its Depth page (C27), wakes it: it gains colour, motion and its flourish (C9). On a veteran account it wakes at once if the Codex already holds a catch there. Gahz'ranka arrives awake, since a catch summoned him (C26).
- On a fish, desaturation means mood (`D/gdd.md:676`). A likeness is not a fish, and its card says "dormant", so a grey fish still means only one thing.

**C17. Liveries: boss-styled companions.** *Rare to Epic · none · S2, S8 or S7*
- A companion keeps its job (`D/gdd.md:198,532-538`) and gains an optional look, chosen on its card:
  - Turtle steward (1244) → Ghamoo-ra 5027, Kresh 5126, Scalebeard 7046 or Krek the Noxious 143766, a turtle display found only in Forever.
  - Murloc gleaner (15369) → Gelihast 1773, Cookie 1305, Mutanus 4088 or Umbra 144022, Forever's blue-black murloc, all at gleaner size.
  - Makrura valet (2835) → Lord Angler 14257.
  - Tide spirit (4907) → Hydrospawn 5489, Duke Hydraxis 10849 or Princess Tempestria 14514.
  - Kelp tender (129945) → the Primeval Elemental's look, if the live display proves to be 143898.
- *Get:* the boss kill (S2), a sighting (C18) for an open-world rare, or Spoils (C24) for Umbra.
- *Evidence:* `R/boss-and-shore-assets.md:120-139,166,177` and `R/instances-and-bosses.md:224,226,235-236` [V displays; L NPC → display].

**C18. Sightings: aquatic rares you meet in the open world.** *Rare; Epic per family · existing K30 gifts when they visit · S8*
- Target or mouse over a named aquatic rare outside an instance, and the Visitors' Log records a sighting with its portrait. From then on it can visit (K30).
- *Roster* (`R/instances-and-bosses.md:221-237`; NPC [L] → display [V]):
  - Lord Angler 14236 → 14257 (Dustwallow Marsh); Old Murk-Eye 391 → 5243 (Westfall).
  - Lady Vespira 7016 → 4982 (Darkshore); Lord Sakrasis 2541 → 4910 (Stranglethorn).
  - Scalebeard 13896 → 7046 (Azshara); Ironback 8213 → 7840 (The Hinterlands).
  - Gul'gash 259758 → 12812 and Krek the Noxious 263615 → 143766 (Riverglades).
  - The Lost One 256028 → 14390 (Zephras Isle); Child of Tortolla 249224 → 7840 (Mount Hyjal).
  - Duke Hydraxis 13278 → 10849 (Azshara); Princess Tempestria 14457 → 14514 (Winterspring).
  - The hydras Gesharahan 3398 → 1397 and Trigore the Lasher 3652 → 1092 (The Barrens; `R/boss-and-shore-assets.md:177`), and Hetaera 6140 (Azshara). Hetaera's display is ID TBD from a client probe that reads it off the target (`R/boss-and-shore-assets.md:401`).
- Giants stay portraits rather than visitors; Gul'gash would need scale 0.22 (`R/boss-and-shore-assets.md:141`).
- Which event to watch (target, mouseover or nameplate) needs client probe.

**C19. Guests from your Collections.** *Uncommon · none · S10*
- If the account owns aquatic companion pets in Blizzard's Collections, they drop by as guests. They are never owned and bring no gifts.
- *Guests* (`R/boss-and-shore-assets.md:186-190`) [V]:
  - Baby Shark (creature 15661, display 15595).
  - Murky 15186 (15369), Murki 15361 (15395) and Gurky 16069 (15984).
  - The baby murlocs, 15356-15360.
  - The Tree, Wood, Dart and Island Frogs, 7549-7552, and the Lifelike Toad, 12419.
  - Forever's own Frog Familiar, 268744 (148792).
- Keyed on the creatureID that `GetPetInfoByPetID` returns (`UI/Blizzard_Collections/Classic/Blizzard_PetCollection.lua:586`) [V]. Whether Forever's journal lists these pets needs client probe.

**C20. Zin'aka unmasked.** *Epic · existing K63 purse · derived from C3 plus the opt-in Lurker (`D/gdd.md:202`)*
- The GDD's Lurker already uses display 143835 (`D/gdd.md:542`). Curator names it Zin'aka, a Drowned City creature with no encounter row (`R/instances-and-bosses.md:139`) [L].
- Once the Sunken Hollow Reliquary is complete, the Lurker shows its true name and lunges in with kit 243003, a spectral dread-shark strike (`R/boss-and-shore-assets.md:372`) [V].
- Driving it off 25 times mounts "Zin'aka's Jaws" in the Hall of Depths, using icon 463487 `TRADE_ARCHAEOLOGY_SHARK JAWS` (`DB/ManifestInterfaceData_71139.csv:18599`) [V].

### 4.5 Titles and Feats

**C21. Feats of the Depths.** *collection · none · derived*
- A "Depths" category in the Feats list (`D/brief.md:121`). Each Feat gives a title, in our own strings, shown in the tank header, on the Guild Waters card and in tokens. None is a WoW title, and no name below is one of Forever's titles (`BS/CharTitles_71139.csv:1-42`) [V].
  - *Reliquarian:* 5 water Reliquaries, then 10, then all of them.
  - *of the Fathoms:* every Blackfathom water boss.
  - *Tidebreaker:* all six Drowned City bosses.
  - *Hydra-bane:* Aku'mai, Gahz'rilla and, once live, Gahz'ranka.
  - *the Unsinkable:* Captain Dreadrise, plus a Lunker on the Stranglethorn page.
  - *Gold-Walled:* 10 Gold plaques.
- New Depths Feats count toward no power threshold, as Seasons and Guild Waters already do not (`D/gdd.md:178,452`), so a dungeon never buys a talent point. The GDD's one existing dungeon deed, "5 dungeon relic sets", stays as it is (`D/gdd.md:197,439`).

**C22. Your real titles as regalia.** *Legendary (Master Angler), Epic (Bloodsail) · none · S9 per character at login, kept account-wide*
- If any character knows "Master Angler %s" (CharTitles 1313, mask 37), the tank header takes gold lettering and the Trophy Wall gains a Master Angler plaque.
- "Bloodsail Admiral %s" (CharTitles 144, mask 111) unlocks a Bloodsail trim for Saltreach, which pairs with Captain Dreadrise's relic (`BS/CharTitles_71139.csv:2,40`; `R/boss-and-shore-assets.md:351`) [V].
- How either title is earned in Forever is unconfirmed.

**C23. Boss families.** *Epic per family; Legendary for all · none · derived*
- Likenesses, sightings, guests and plaques group into families. Finishing a family adds its emblem to your Standard (C30) and a Feat title.
  - *Hydras:* Aku'mai, Gahz'rilla and Gahz'ranka, plus the rares Gesharahan 3398, Trigore the Lasher 3652 and Hetaera 6140 (`R/instances-and-bosses.md:224-225`) [L].
  - *Sirens and naga:* Sarevess, Ca'zass, Var'Taka, Lady Vespira and Lord Sakrasis.
  - *Murloc kings:* Gelihast, Cookie, Mutanus, Old Murk-Eye and Umbra.
  - *Shellbacks:* Ghamoo-ra, Kresh, Scalebeard, Ironback, Krek and the Child of Tortolla.
  - *Tidebound:* Hydrospawn, Viscous Fallout, Duke Hydraxis and Princess Tempestria.
- *Emblems,* Listed icons (`R/boss-and-shore-assets.md:332`): white hydra figurine 463493, naga 1391616 and 1391617, blue-black baby murloc 3987165, baby turtle 1738657, tidal waves 237590.

### 4.6 Spoils and blueprints

**C24. Spoils: the boss loot you really looted.** *the item's own quality · none · S7 with S1*
- When you loot an aquatic boss item, its icon joins a Spoils shelf beside the Trophy Wall. The item stays in your bags; the addon only reads the receipt.
- *Items* (Item rows [V]; names and sources [L]: `R/instances-and-bosses.md:198-211`):
  - The Drowned City rares: Gill's Gills 286646 and Tidebound Dagger 286649 (Gill); Umbral Scaled Belt 286658 and Deep-Dweller's Grips 286662 (Umbra).
  - Drowned City bosses: Harpoon of Command 274601 (Var'Taka), Heart of the Primeval 274615, Maw of Min'loth 274608 and Serpentbane Crown 274609.
  - Alcaz Prison: Tidesong Wand 276735 and Ca'zass's Head 273883.
  - Classic bosses: Sapphire of Aku'Mai 16784, Fathom Core 16762, Hydrospawn Essence 18299, Tiara of the Deep 9234, Deep Fathom Ring 6463, Kresh's Back 13245 and Skum's Bucket 273137.
  - The open world: Lord Angler's Ravaged Fishing Pole 285094, which also unlocks his livery (C17).
- Inside an instance a loot receipt is the only proof that a rare died, because GUIDs are secret there (`R/instance-signals.md:11`). So Gill's and Umbra's Spoils, looted while S1 reads 2970, also log their sightings.
- The chance belongs to WoW's own drop table. The addon rolls nothing and sells nothing (`D/owner-forks.md:100-101`).

**C25. The Angler's Camp.** *Epic (Rack), Legendary (Hut) · none · S7*
- Forever already ties dungeons to fishing (`R/instances-and-bosses.md:198-200`; names in `DB/ItemSparse_71139.csv:17291,17279,17268`) [V names; L sources]:
  - Gelihast drops Blueprint: Fishing Rack 273141.
  - Jammal'an drops Blueprint: Fishing Hut 273119, on one unconfirmed report.
  - Cookie drops Blueprint: Cookie's Feast 273102.
- Looting the Rack or the Hut blueprint builds a camp corner in Brookwater: a Jinyu fishing rack 630748, a Jinyu fish trap 633051 and a swamp water hut 190430 (`R/boss-and-shore-assets.md:257,259`) [V]. Cookie's Feast joins the Spoils shelf.

### 4.7 Relics born of fishing

**C26. Gahz'ranka, the colossus you fish up.** *Legendary · none · S6 sees 19975, then S2 sees 790*
- In Classic you summon him by fishing. You fish Zulian Mudskunk 19975 from Muddy Churning Water at skill 330 or more, then use the Mudskunk Lure 19974 at Pagle's Pointe (area 3419). His encounter is 790 (`R/instances-and-bosses.md:160-166`; `DB/ItemSparse_71139.csv:10437-10438`; `BS/AreaTable_71139.csv:1059`) [V IDs; L ritual].
- The relic needs both the catch and the kill. It brings his likeness, the green hydra 15288 at about 0.12 (`R/boss-and-shore-assets.md:130`), coiled in the Tidal Court, together with a Gold plaque and the Zul'Gurub vista 131886.
- Zul'Gurub is not one of Forever's launch raids (`R/instances-and-bosses.md:167-168`). Until it opens, the Codex shows one sealed line, "awaits Zul'Gurub", and nothing else.

**C27. Depth pages: fishing inside instances.** *page stars · existing K12 Codex rewards · S6 with S1*
- Catches made inside an instance are tagged with its instanceID and fill that instance's Depth page in the Codex (`R/instances-and-bosses.md:182-190`) [L]:
  - Classic fishing bands, unconfirmed for Forever: Blackfathom, the Deadmines and Wailing Caverns at 75; Maraudon and Sunken Temple at 300; Scholomance and Stratholme at 425.
  - Players report catches in The Drowned City (at skill 350-374) and the Excavation Site, without naming a species.
- A Depth page's catches earn Silver plaques (C11) and wake likenesses (C16). Its ★★ puts a gold frame on that instance's vista.
- The tank sim pauses in instances (`D/gdd.md:283`), but catch detection must not (`R/instance-signals.md:99`) [I]. Whether instance catches count is the owner's call (`R/instances-and-bosses.md:298`).

**C28. Relic marks.** *mythic · existing K14 and K17 only · derived*
- The GDD leaves every mythic mark but Starlit as "TBD", and a mark mutates only in a chamber of its theme (`D/gdd.md:156,377`). Proposal: each water Reliquary names one mark, such as Fathom (Blackfathom), Serpent (Sunken Hollow) or Tidesong (Alcaz).
- A mark mutates in a chamber dressed with its Reliquary *or* with its home page's ★★ decor, so a pure angler can breed every mark.
- The mark shows on the shine channel (`D/gdd.md:678`), with a kit from its Reliquary's palette: bubbles 270974 for Fathom, 2896 for Serpent. This waits on P5.

**C29. Homecoming: relics earned before install.** *Heirloom · none · S4, S5*
- At first login, account Legacy criteria and each character's statistics grant every relic, plaque and likeness already earned. They come in heirloom blue, with one ledger line: "Your Reliquary remembers 7 bosses". Grants key on the encounter set, so a later live kill never grants twice (`R/instance-signals.md:213`) [I].
- *Limits:* the criteria name only end bosses. Experienced Spelunker counts the Drowned City by Min'loth's creature 260243 and Blackfathom by Aku'mai's 4829 (`R/instance-signals.md:192`), so mid-boss pieces wait for a live kill. Which criteria row set is live is unknown (`:196`).

### 4.8 Showing it off

**C30. The Standard: your tank's crest.** *display · none · S12*
- Choose one earned emblem (C13, C23) or a guest's icon, such as the Baby Shark's 294472 (`DB/ManifestInterfaceData_71139.csv:11871`), as your tank's crest. It heads your Guild Waters card, your HELLO showcase and your brag tokens (`D/gdd.md:573,579`).
- HELLO grows by one emblem index, about 2 B by estimate, on its ~40 B (`D/gdd.md:587`).

**C31. Visit a Reliquary.** *display · none · S12 (P8, P20)*
- A VISIT reply also carries the showcase chamber's likeness and Reliquary ID, about 8 B more by estimate. A guildmate then sees your Aku'mai circle your plaques (`D/gdd.md:589`). Received data never changes the receiver's collection (`D/gdd.md:605`).

**C32. Shared Depths: the party seal.** *Rare · none · S12, after you leave the instance*
- When two or more addon users in one party kill a water boss, each of their plaques gets a party seal with their names. It is opt-in.
- HELLO on PARTY before the pull says who runs the addon. The seal is exchanged after you leave, because nothing is sent inside an instance (`D/gdd.md:597`).
- Whether partymates' names are plain inside instances is untested; only enemy identity is known to be secret (`R/instance-signals.md:70-72`). This needs client probe.

**C33. Depth derbies: a race at the dungeon's door.** *Rare plaque · none · S6, S11, S12*
- A guild derby held on a Reliquary's home page, such as Ashenvale for Blackfathom or Stranglethorn for the Drowned City, under the GDD's flat-water rules (`D/gdd.md:205,603`). The winner's derby plaque wears that boss's portrait. The theme is the dungeon; the activity is all fishing.

### 4.9 The Tideline: a shore for amphibious lads (later expansion)

**C34. The Tideline annex.** *expansion · none · S11 for the postcard that opens it*
- A later expansion adds a shore strip beside the water: one more scene, home to the amphibious lads. It holds likenesses, visitors, guests and relics, never fish.
- *Behaviour* comes from each model's own animations (`R/boss-and-shore-assets.md:212-230`) [V]:
  - Saltspine and Rotgrip (crocolisks 144209 and 13589) bask with Sleep 100, and makrura sleep too.
  - Naga Emerge (224) from the surf.
  - The sea lion (2428, 148716) sits and sleeps but cannot walk.
  - Seagulls (145329, 148225) fly, hover and peck.
- *Props,* all served for 71139 (`R/boss-and-shore-assets.md:252-263`) [V]:
  - Durotar palms 201800-201802, Azshara shells 201310-201323, makrura shells 198708-198715, barnacle rock 201352 and driftwood 190574.
  - Darkshore docks 201524 and 201526, the Westfall lighthouse 190515 with its beam 190615, and swamp water huts 190430 and 190431.
  - The Kezan beach set (320486, 320489, 320491, 320493, 321803), with the Tuskarr turtle boat 200045 on the horizon.
- *Ground and sound:* DurotarShoreSand 187040, DarkshoreSandWaves 186986 and the c60 swamp wave 8141225 (`R/boss-and-shore-assets.md:276-278`; drawing them with `SetTexture` is [I]). Music is Eastwind Shore 352864 (`R/wow-assets.md:451`).
- *Opens with* the Riverglades postcard (uiMap 2548: `CS/UiMap_71139.csv:59`), since Eastwind Shore is on Riverglades' coast (`R/instances-and-bosses.md:252`).

**C35. Shore relics.** *Rare · existing set rule · derived from C1*
- Boss remains wash up on the shore: Old Serra'kis' bones (threshadon carcass 201573), Ghamoo-ra's and Kresh's shells (201475, 201476), the Darkshore sea-monster carcass 201568, and a whirlpool 374475 in the surf (`R/boss-and-shore-assets.md:263`; `R/wow-assets.md:315,333`) [V].
- Any relic piece can stand on the shore instead of in the water, at the same Comfort cost.

**C36. Gill goes fishing.** *Epic · none · S7 with S1 (C24)*
- Gill the gilgoblin (144023, a Forever-only display) sits on your dock and fishes with his model's own FishingCast 133 and FishingLoop 134 animations (`R/boss-and-shore-assets.md:140,225,237`) [V present; I playback]. He never lands a fish: nothing enters the tank that you did not catch (`D/gdd.md:87`).
- *Get:* Gill's Spoils (C24), looted in the Drowned City.

## 5. Signature moments

1. **Aku'mai in the glass.** You kill Aku'mai and hearth out. The Relic banner rolls once: "Relic recovered: Blackfathom Deeps, 5 of 5". In the Twilight Grotto a water column rises (kit 270748), and a silver hydra no bigger than a sea turtle uncoils in front of the Blackfathom loading screen, grey as stone. The next evening you fish Ashenvale's coast. At the first catch the hydra takes colour, and the tide swirl (kit 2896) wraps it.
2. **The wall turns gold.** Months later a Lunker bites on the Stranglethorn page. In the Hall of Depths the six Drowned City plaques flip from Silver to Gold, with one legendary toast and its sound (63971). Captain Dreadrise's plaque is among them, so the Feats list awards *the Unsinkable*.
3. **The Drowned City sings.** You place the last Sunken Hollow piece in Saltreach. The backdrop becomes the Drowned City's loading screen, and the naga theme plays if you opted in. Var'Taka's likeness drifts through the kelp, Brinescale naga start to visit, and the Lurker circles back under its true name: Zin'aka.
4. **Homecoming.** A veteran account installs the addon and sees one ledger line: "Your Reliquary remembers 7 bosses". The Collections page opens on heirloom-blue cards that are already filled.
5. **The god from the mud,** once Zul'Gurub opens. A Zulian Mudskunk lands in your trip summary marked with a gold star. Later your raid kills Gahz'ranka at Pagle's Pointe, and the one Legendary relic coils into the Tidal Court: earned with a fishing pole.
6. **Gill goes fishing.** The Tideline opens. On the Darkshore dock, the small gilgoblin you once met in the Drowned City sits down, casts and waits, as patient as you.
7. **A guildmate's Reliquary.** You choose "View Aquarium" on a guildmate, and Aku'mai circles the plaques on her wall. One of them carries your name on a party seal.

## 6. How it attaches to the GDD

| GDD system | What this pitch adds | What stays unchanged |
|---|---|---|
| Chambers (`D/gdd.md:165,491-497`) | likeness centrepieces, light presets, emblems, vistas | capacities, costs, water rules |
| Comfort and sets (K36: `D/gdd.md:175`) | relic pieces as decor; a Reliquary is a set; shore placement | point values; no new set bonus |
| Companions (K59: `D/gdd.md:198,528-538`) | liveries (C17). The makrura valet's "any 3 relic sets" path now means 3 complete Reliquaries | jobs, prices, slots |
| Visitors and their log (K30, K61: `D/gdd.md:169,200,540`) | the boss's court, sightings and guests (C6, C18, C19) | roll rate, gifts, log rewards |
| Codex (`D/gdd.md:464-473`) | Depth pages (C27); home pages give Silver, Gold and awakening | page rules, stars, Legends |
| Feats, formerly Tidemarks (K58, K39; `D/brief.md:121`) | a Depths category of titles (C21-C23) | power thresholds count what they count today |
| Genetics (`D/gdd.md:156,377`) | names for the TBD mythic marks (C28) | engine, odds, floors |
| Trophy Wall (K61: `D/gdd.md:200,479`) | the Hall of Depths, Spoils, the Master Angler plaque, Zin'aka's Jaws | +1 % per plaque to +10 % stays fishing-only |
| The Lurker (K63: `D/gdd.md:202,542`) | Zin'aka's name and lunge (C20) | opt-in, purse |
| Render budget (K34: `D/gdd.md:173,686`) | likenesses and kits are actors; one likeness per chamber on view; portraits under Focus 3D | thresholds, fallback order |
| Social (`D/gdd.md:573-605`) | the Standard in HELLO, the likeness in VISIT, the party seal, depth derbies | wire limits, trust rules |
| World tie-ins (K65: `D/gdd.md:204,559`) | one piece per water boss instead of 2 per clear; vistas on entry; the loot-your-target fallback dropped | quest and reputation rows |

### 6.1 Fold map: no new system

Every idea lands on a surface the GDD already plans (`D/gdd.md:697-709`):
1. **Collections:** the Reliquary page (C1-C4, C14), with the Hall of Depths and Spoils as sections of the Trophy Wall (C11, C20, C24, C25).
2. **Arrange:** relic pieces, likenesses, the camp and shore placement (C1-C4, C15, C25, C35).
3. **The companion card:** a Livery menu (C17).
4. **The Visitors' Log:** Sightings and Guests filters (C18, C19).
5. **Feats:** the Depths category (C21-C23).
6. **Guild Waters:** the Standard, visits, seals and derbies (C30-C33).

Three chamber options are added as well: vista, light and emblem (C7, C8, C13). There is no new currency, meter, window, timer or daily, and no pop-up except one banner per run (`D/brief.md:108-110`).

## 7. How fishing stays central

- **Fishing makes the best of every trophy.** Bronze is a kill; Silver and Gold are catches (C11). Likenesses wake on a catch (C16). The one Legendary relic is summoned by a catch (C26), and Depth pages are catches (C27). Rank rings crown your Lunkers and Legends, not your kills (C12).
- **Dungeons add no power beyond what the GDD already allows.** No new Glimmer or XP source is added: relic visitors and sightings pay only what any visitor pays (`D/gdd.md:167,169`), and the GDD's dungeon unlocks stay under its 25 % cap on activity XP (`D/gdd.md:177`). Depths Feats are titles only (C21), boss plaques stay outside K61 (C11), and Reliquaries use K36 exactly as theme sets do (C1).
- **A pure angler loses nothing that matters.** Every chamber and companion keeps its Glimmer-and-Keeper path (`D/gdd.md:563`). Relic marks can be bred from fishing decor alone (C28), and everything dungeons add is cosmetic.
- **Dungeons point back to the water.** Each instance has a home page (§2) and a depth derby (C33). The Angler's Camp blueprints and the Ravaged Fishing Pole are real fishing items (C24, C25).

## 8. Build order and cut line

| When | Ships | Waits on |
|---|---|---|
| R2, then R4 | C12 rank rings (2D in R2; on 3D badges in R4) | nothing new |
| R7 "Azeroth Feeds" (`D/gdd.md:924-929`) | C1-C4, C6, C7, C10, C11, C21, C24, C25, C29 | one probed dungeon run for S2-S5 (`R/instance-signals.md:228-274`); P7 for vistas |
| R7, if P3 and P4 pass | C15 likenesses, C16 awakening, C9 kits (P5) | the mixed-body bench and the scale probe (`R/boss-and-shore-assets.md:400-406`) |
| R8 | C5 raids (after 9 Dec), C8, C13, C14, C17-C20, C22, C23, C27 (owner question 2), C28, C30-C33; C26 once Zul'Gurub opens | the probes in §11 |
| Expansion: the Tideline | C34-C36 | owner question 8; P6 and P7 for props and sand |

**If scope bites, keep these eight:** C1 Reliquaries, C7 vistas, C11 Hall of Depths, C12 rank rings, C15 likenesses, C21 Depths Feats, C24 Spoils and C29 homecoming. Together they answer the owner's question.

## 9. Risks

| # | Risk | Mitigation |
|---|---|---|
| 1 | Bloat, against the owner's lean rule (`D/brief.md:101-114`) | the §6.1 fold map; the eight-idea cut line; one banner per run |
| 2 | 3D cost: likenesses, kits and relics share K34 with the fish (`D/gdd.md:173`) | one likeness per chamber on view; portraits under Focus 3D; decor icons if P6 fails |
| 3 | Scale and animation unknowns, such as whether `SetModelByCreatureDisplayID` applies the display scale (`R/boss-and-shore-assets.md:415`) | size from `GetActiveBoundingBox`; request only the animations a model has (`:242`) |
| 4 | Which encounter-ID set fires in Blackfathom, Sunken Temple and Gnomeregan (`R/instance-signals.md:136,140`) | key on whole sets; one probed run |
| 5 | Raids are unprobed, and Hyjal Summit and Barrow Deeps have no IDs yet (`R/instance-signals.md:147`) | raids ship last; Legacy criteria and statistics give credit for past kills |
| 6 | Display conflicts (the Primeval Elemental, the Deathless Guardians) and Min'loth's unknown serpent form (`R/boss-and-shore-assets.md:411-413`) | hold those likenesses until screenshots settle them |
| 7 | Listed art may not draw: Encounter Journal portraits, reef cards, loading screens through `SetTexture` (`R/wow-assets.md:374`) | P7; fall back to `SetPortraitTextureFromCreatureDisplayID` and the water gradient |
| 8 | Dungeons crowd out fishing | §7: Gold needs a catch; no new power; everything is cosmetic |
| 9 | A flood of past credit at install | one ledger line; the heirloom tag (C29) |
| 10 | My Aquarium's trade dress: dungeon "ornaments", scenery unlocked by a clear, statues (`R/competitor-addons.md:96-99`) | per-boss relics keyed by encounter-ID set, fishing tiers, living likenesses, vistas on entry; the word "ornament" never appears |
| 11 | A fish-shaped visitor or likeness reads as a resident (`D/gdd.md:87`) | no fish bodies among likenesses or visitors (C6) |
| 12 | Party seals expose names | opt-in, addon users only, and kept out of captures (`R/instance-signals.md:230`) |
| 13 | Forever data is hotfixed, so gear names are missing from ItemSparse (`R/instances-and-bosses.md:36`) | read names and icons at run time; key on IDs |
| 14 | Pet journal and title reads are untested in Forever | the probes in §11; both features are optional |

## 10. Questions only the owner can answer

1. **Tank members.** May boss likenesses live in the chambers as living members that are not fish (C15), or should bosses appear only as decor and visitors? *Recommended: likenesses, never residents.*
2. **Catches inside instances.** Should they fill Depth pages (C27), even though the tank sim pauses there? *Recommended: yes. The catch counts and the tank still pauses.*
3. **Relic power.** Should a complete Reliquary keep K36's +5 % set bonus, or be purely cosmetic? *Recommended: keep it, as for any theme set, and add nothing more.*
4. **Credit for past kills.** Should relics earned before install be granted from Legacy criteria and statistics (C29)? *Recommended: yes, with the heirloom tag.*
5. **Real loot as trophies.** Is a WoW drop chance acceptable as a cosmetic chase (C24), given that the addon itself rolls nothing? *Recommended: yes.*
6. **Your WoW collections.** May the addon read your pet journal and titles (C19, C22)? *Recommended: yes, read-only.*
7. **Raids without water.** Should raids with no water theme give emblems and vistas (C5), or nothing? *Recommended: emblems and vistas.*
8. **The Tideline.** Should the shore be a post-v1.0 expansion (C34-C36), or should amphibious bodies fold into today's chambers? *Recommended: an expansion after R8.*
9. **Party seals.** May a plaque store the names of partymates who also run the addon (C32)? *Recommended: opt-in only.*
10. **One piece per boss.** Should one piece per water boss replace K65's "2 pieces per clear" (C1)? *Recommended: yes.*

## 11. Probes this pitch adds

These extend the one-dungeon-run plan (`R/instance-signals.md:228-274`) and the asset probes (`R/boss-and-shore-assets.md:398-407`):
1. **Likeness scale and look.** Run `/aquarium models` on the C15 roster, then compare `GetActiveBoundingBox` on 1305 against 4088 (`R/boss-and-shore-assets.md:402`).
2. **Titles.** Read `IsTitleKnown(37)` and `IsTitleKnown(111)` at login, on characters with and without each title (S9).
3. **Pet journal.** Read `C_PetJournal.GetNumPets()` and one `GetPetInfoByPetID` row, out of combat (S10).
4. **Open-world rares.** Read the creature ID from `UnitGUID("target")` on a rare, and record which of the target, mouseover and nameplate events fires (S8).
5. **Partymates inside an instance.** Check whether `UnitName("party1")` is plain at ENCOUNTER_END (C32).
6. **A fishing window inside an instance,** tagged with its instanceID (`R/instance-signals.md:263`).
7. **Atlases.** Draw `islands-queue-card-whisperingreef`, the `BossBanner-*` pieces and the boss rings once on a test panel.

## 12. What I could not confirm

- Which encounter-ID set fires in Blackfathom, Sunken Temple and Gnomeregan, and what a raid's `ENCOUNTER_END` looks like (`R/instance-signals.md:136-147`).
- The Drowned City's boss names, order and bodies, which come from DBM, Curator, AtlasLoot and Method (L). The Primeval Elemental and Deathless Guardians displays conflict, and Min'loth's serpent display is unknown (`R/boss-and-shore-assets.md:411-413`).
- The NPC IDs and loot names for Gill, Umbra and Zin'aka are LEAD, and Zin'aka's role is unknown (`R/instances-and-bosses.md:139-141,296`). The Fishing Hut blueprint's source rests on one report (`:199`).
- How "Master Angler" and "Bloodsail Admiral" are earned in Forever, whether Forever's pet journal lists these aquatic pets, and whether the Frog Familiar can be obtained.
- Which species, if any, swim in Forever's dungeon water (`R/instances-and-bosses.md:297`).
- Whether Hyjal Summit or Barrow Deeps have water bosses. Only one boss name each is known, from statistics (`IS/Achievement.csv:330-331`).
- Whether Listed art (Encounter Journal portraits, reef cards) and loading screens draw through `SetTexture` (`R/wow-assets.md:374`).
- When, or whether, Zul'Gurub returns. A 2027 raid return is reported but not named (`R/instances-and-bosses.md:167`).

## Appendix A. ID ledger (71139 rows checked 2026-12-01)

The format is ID@line in the named CSV.
- **Encounters,** `IS/DungeonEncounter.csv`: 2910@245 · 2767@197 · 2891@243 · 2916@251 · 2761@191 · 2697@163 · 2915@250 · 2762@192 · 2699@164 · 2914@249 · 2763@193 · 2704@165 · 2912@247 · 2765@195 · 587@88 · 592@93 · 2746@176 · 594@95 · 593@94 · 428@51 · 344@30 · 2769@199 · 3410@353 · 3480@327 · 3644@342 · 3474@361 · 3475@362 · 3476@363 · 3478@364 · 3511@375 · 3479@365 · 790@141 · 1084@145 · 3589@341 · 488@74.
- **Boss and rare displays,** `DB/CreatureDisplayInfo_71139.csv`: 2837@2264 · 7271@5433 · 15288@9673 · 4088@3388 · 1305@859 · 1773@1307 · 5027@4243 · 5126@4300 · 4979@4199 · 4973@4193 · 144487@13284 · 1816@1350 · 5489@4418 · 5497@4424 · 144209@13226 · 13589@8829 · 129945@11709 · 143898@13166 · 143835@13163 · 144022@13194 · 144023@13195 · 12812@8440 · 9010@6085 · 7046@5268 · 143766@13154 · 14257@9084 · 10849@7272 · 14514@9252 · 4910@4130 · 7840@5658 · 5243@4335 · 14390@9182 · 4982@4202 · 1397@948 · 1092@709.
- **Court, shore, pet and carrier displays,** same file: 4762@4029 · 2835@2262 · 1244@810 · 5026@4242 · 2836@2263 · 4763@4030 · 4974@4194 · 4975@4195 · 983@619 · 2426@1939 · 981@617 · 5561@4460 · 4972@4192 · 4764@4031 · 4829@4058 · 7114@5307 · 6737@4989 · 6368@4762 · 6297@4747 · 2428@1941 · 148716@14122 · 145329@13475 · 148225@14048 · 15595@9929 · 15369@9752 · 15395@9778 · 15984@10281 · 148792@14145 · 11686@7963 · 4907@4127 · 129916@11699.
- **Props, as fileID@line (GODI row),** `DB/GameObjectDisplayInfo_71139.csv`: 201475@916 (4153) · 201476@918 (4155) · 201452@1016 (4853) · 198717@293 (402) · 201573@836 (3512) · 201568@839 (3533) · 197063@701 (2450) · 366782@3156 (132338) · 197836@888 (4011) · 201486@3090 (129524) · 190348@1967 (90800) · 198090@1877 (88130) · 630748@2517 (116310) · 633051@3164 (132606) · 190430@2227 (102791) · 190431@2228 (102793) · 201524@1425 (6556) · 201526@1426 (6557) · 190515@1910 (88163) · 190615@1224 (6231) · 374475@2656 (122388) · 190574@396 (627) · 201352@536 (888). The palms, shells, beach set and boat have no GODI row; wago served them for 71139 (`R/boss-and-shore-assets.md:73-79,252-262`).
- **Items,** `DB/Item_71139.csv`, with the `DB/ItemSparse_71139.csv` name line in brackets: 273141@31406 (17291) · 273119@31405 (17279) · 273102@31396 (17268) · 273883@8117 (17632) · 16784@19073 (8976) · 16762@25346 (8966) · 18299@4371 (9476) · 19975@4879 (10438) · 19974@4878 (10437) · 9234@11644 (5817). Item row only, with a LEAD name: 273137@8069 · 285094@21788 · 286646@9003 · 286649@27734 · 286658@31951 · 286662@31947 · 274601@30435 · 274615@8185 · 274608@8182 · 274609@29709 · 276735@30083 · 6463@2145 · 13245@3586.
- **Spell visual kits,** `BS/SpellVisualKit_71139.csv`: 2896@5839 · 55751@6435 · 270748@4469 · 243003@3117 · 4149@5992 · 285616@5066 · 270974@4477.
- **Atlases,** `DB/UiTextureAtlasElement_71139.csv`, with sizes from `DB/UiTextureAtlasMember_71139.csv`: `UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold`@9407 (80×79) · `-Boss-Gold-Winged`@9406 (99×81) · `-Boss-Rare-Silver-Winged`@20331 (110×89) · `islands-queue-card-whisperingreef`@3593, `-makrura`@3590, `-murlocs`@3591, `-naga`@3592 (412×268) · `BossBanner-BgBanner-Top`@1322 (440×112) · `BossBanner-SkullCircle`@1232 (44×44) · `LootBanner-ItemBg`@1324 (269×41) · `LootToast-MoreAwesome`@1454 (276×96) · `LegendaryToast-background`@2002 (302×119) · `LegendaryToast-OrangeStarglow`@2197 (200×202) · `auctionhouse-itemicon-border-orange`@4487 and `-account`@4489 (136×136) · `bags-glow-heirloom`@651 (39×39) · `Raid`@2264 (50×50) · `DungeonSkull`@1598 (32×32).
- **Art files,** `DB/ManifestInterfaceData_71139.csv`:
  - Portraits: 607532@22335 · 607613@22416 · 607682@22485 · 607609@22412 · 607733@22537 · 607676@22479 · 607721@22524 · 5875506@125704 · 607604@22407 · 607652@22455 · 607653@22456 · 607761@22565.
  - Lore art: 608234@22729 · 608313@22767. LFG icons: 136325@5631 · 136364@5670 · 136332@5638.
  - Icons: 236403@7493 · 236425@7514 · 463493@18605 · 1391616@39251 · 1391617@39252 · 3987165@102710 · 1738657@47579 · 237590@8671 · 463487@18599 · 294472@11871. Banner file: 1093802@35474.
- **Vistas,** as Map@line → LoadingScreens@line → fileID, in `DB/Map_71139.csv` and `DB/LoadingScreens_71139.csv`: 48@17 → 196@61 → 131823 · 43@14 → 143@18 → 131882 · 36@11 → 142@17 → 131833 · 209@24 → 146@21 → 131885 · 309@30 → 161@22 → 131886 · 349@32 → 81@9 → 131850 · 429@36 → 82@10 → 131835 · 109@20 → 191@33 → 131872 · 90@19 → 193@35 → 131841 · 2970@77 → 695@58 → 7963741 · 2994@79 → 690@55 → 7963734 · 2998@68 → 691@52 → 7963777 · 249@27 → 61@8 → 131863.
- **Achievements and statistics,** `IS/Achievement.csv`: 684@69 · 1098@146 · 6137@207 · 15028@218 · 62031-62035@299-303 · 63580@330 · 63581@331 · 64016-64020@384-388 · 64030@398.
- **Titles,** `BS/CharTitles_71139.csv`: 144@2 · 1313@40.
- **Areas and zone maps:** the `BS/AreaTable_71139.csv` and `CS/UiMap_71139.csv` lines are in the §2 home-waters table. Pagle's Pointe, area 3419, is at `BS/AreaTable_71139.csv:1059`.

## Sources

- **Client data [V]:** wago.tools DB2 CSVs for build 1.60.1.71139, from `https://wago.tools/db2/<Table>/csv?build=1.60.1.71139`. The tables are CreatureDisplayInfo, GameObjectDisplayInfo, Item, ItemSparse, Map, LoadingScreens, ManifestInterfaceData, UiTextureAtlasElement, UiTextureAtlasMember, Achievement, CharTitles, AreaTable, DungeonEncounter, SpellVisualKit and UiMap. UiMap was fetched for this pitch on 2026-12-01 into `CS/`; the rest were fetched by the research topics.
- **Blizzard's Forever UI source [V]:** Gethe/wow-ui-source, branch `forever`, 1.60.1 (71139), https://github.com/Gethe/wow-ui-source/tree/forever (local copy at `UI/`).
- **ForeverAPI in-game dump [V for build 70862]:** https://github.com/zmarotrix/ForeverAPI (local copy at `FA/`).
- **Research (tags per row):** `R/instances-and-bosses.md`, `R/instance-signals.md`, `R/boss-and-shore-assets.md`, `R/wow-assets.md`, `R/blizzlike-ui.md`, `R/competitor-addons.md`, `R/forever-api.md`, `R/wow-progression-systems.md`.
- **Design:** `D/gdd.md`, `D/brief.md`, `D/owner-forks.md`, `D/README.md`.
