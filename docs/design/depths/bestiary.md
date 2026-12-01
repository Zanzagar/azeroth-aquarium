# Pitch: The Bestiary of the Deep

Date: 2026-12-01 · Status: pitch

**The owner asked**, verbatim, in the request that started this workflow on 2026-12-01: "Do dungeons and raids tie into the progression system as well? I am wondering about, say, aquatic bosses and their role as tank members, pets, etc, rare cosmetics. Go CRAZY with this idea".

**This pitch's answer: yes.** Every water boss in Forever's dungeons gets a page in a new chapter of the Codex, the **Bestiary**. Killing a boss lets its likeness into your tank in two ways: as a visitor that arrives in a bubble (an **apparition**) and as a look for one of your companions (a **spawnling**). Fishing the boss's water afterwards is how its *power* enters the tank. Its bloodline mark rides in on the fish you catch there, and each dungeon's water has its own Legend. Raids join on the same rules once a raid has a water boss. At launch none does.

**The one rule: kills open doors, catches fill rooms.** A kill unlocks looks, visitors, pages and a "Wake". Everything you *own* that has power still comes from a cast.

## How to read

- **Tags.** **[V]** VERIFIED: a client DB2 row for build 1.60.1.71139 or primary code. **[L]** LEAD: addon data (DBM, Curator, AtlasLoot, QuestieDB, OneCast, The Fishing Log), wikis and guides. **[I]** INFERRED. A cited research line inherits that document's tag. **Untagged sentences are this pitch's proposals**, not facts. Every number is provisional.
- **IDs are labelled by type** (NPC, display, encounter, item, kit, fileID, map), because the namespaces collide. NPC 4829 is Aku'mai, but display 4829 is a sea turtle; display 7271 is Gahz'rilla's hydra, but NPC 7271 is Zum'rah (`R/instances-and-bosses.md:114,121,145,337`) [V/L].
- **Two link tiers.** An encounter row is [V], but *which* row set fires in Forever is [L]. A display row is [V], but the boss → display link is [L]. NPC IDs are [L] (`R/instances-and-bosses.md:29-37`). Forever gear names that are missing from ItemSparse are [L].
- **Path aliases.** Each alias expands to an absolute path. Every CSV is a wago.tools export, `https://wago.tools/db2/<Table>/csv?build=1.60.1.71139`, fetched on 2026-12-01 by a sibling topic and spot-checked for this pitch.

| Alias | Absolute path |
|---|---|
| `R/`, `D/`, `REPO/` | `/home/corey/projects/azeroth-aquarium/docs/research/`, `.../docs/design/`, `/home/corey/projects/azeroth-aquarium/` |
| `DE`, `ACH` | `/home/corey/.cache/azeroth-aquarium-scratch/instance-signals/db2/DungeonEncounter.csv`, `.../Achievement.csv` |
| `CDI`, `LS`, `MID` | `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/CreatureDisplayInfo_71139.csv`, `.../LoadingScreens_71139.csv`, `.../ManifestInterfaceData_71139.csv` |
| `IT`, `IS` | `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/Item_71139.csv`, `.../ItemSparse_71139.csv` |
| `SVK`, `CT` | `/home/corey/.cache/azeroth-aquarium-scratch/boss-and-shore-assets/dl/SpellVisualKit_71139.csv`, `.../CharTitles_71139.csv` |

## 0. The pitch on one screen

- **One new tab, no new system.** The Bestiary is the Codex's Depths chapter: a tab in the existing window, with pages keyed by instance. Every reward lands in a system the GDD already has: visitors, the Lurker, companion looks, the Mark trait, Legends, relic sets, the Trophy Wall and Feats. It adds no currency, no meter, no window, no timer and no cooldown, which is what the owner's lean rule asks (`D/brief.md:101-114`).
- **Bosses as tank members, four ways.**
  - Apparitions: never-owned visitors, scaled down and wrapped in a bubble, each with a short "tide" that touches the chamber (§5.2).
  - Spawnlings: boss bodies worn by the companions you already run. A boss body never adds a slot or a job (§5.3).
  - Boss bloodlines: a recessive mark per dungeon water, carried by real fish you catch there (§5.4).
  - Depth Legends: a named Legendary fish from each dungeon's water (§5.4).
- **Rare cosmetics with honest odds.** Some unlocks hang on real rare drops or on rares the addon can't see. The addon cannot bias real loot (`D/gdd.md:262`), so each of these gets a deterministic tank-side floor, shown only on hover (`D/brief.md:124-125`).
- **Power: wider roads, never a higher ceiling.** A boss mark is worth exactly what Starlit is, and a Depth Legend exactly what a zone Legend is. Kill-only rewards are cosmetic, and the Bestiary gives raids no power (§8). Keeper XP for kills is not set here: it follows the parallel draft `D/keepers-path.md`, whose Wayfarer bank pays adjacent XP out only alongside catches (`D/keepers-path.md:26,134-135`).
- **Later expansions.** Amphibious bosses come ashore on the Shore annex. A second annex, the Abyssal Window, shows one defeated giant at true scale (§5.8).

## 1. The decisions this pitch keeps

| Decision | How the Bestiary keeps it |
|---|---|
| Every fish is one you caught (GDD pillar 1, `D/gdd.md:87`; the GDD is the approved plan, `D/brief.md:62-69`) | A boss body is never an owned resident. A boss enters your fish only as a bloodline mark on a real catch. Owned boss residents are owner question Q1 (§12) |
| Fishing stays central; other activities feed the tank and are never required (`D/owner-forks.md:57-69`) | Kills unlock; casts earn. Every powered reward also has a road that needs no dungeon (§8, §9) |
| Owned fish never die (`D/owner-forks.md:17-22`) | Apparitions and incursions harm nothing and take nothing, like the Lurker (`D/gdd.md:542`) |
| No gambling; visible pity (`D/owner-forks.md:96-105`), shown on hover only (`D/brief.md:116-125`) | Real-drop unlocks get kill-count floors, never paid rerolls |
| Distinct from My Aquarium (`D/owner-forks.md:102-103`) | My Aquarium unlocks one "ornament" per final-boss kill (`R/competitor-addons.md:98`) [V]. Here every water boss counts and lives in the water, everything is keyed by encounter-ID sets, and the word "ornament" never appears |
| Lean, not mobile-gamey (`D/brief.md:101-114`); Tidemarks fold into Feats (`D/brief.md:121`) | Content rows in existing systems; one summary line after a run; no daily hook. The deed track is called Feats here |
| Blizzlike UI (`D/brief.md:90-99`) | Short loot-toast and banner patterns, not full-screen sequences (`R/blizzlike-ui.md:88`) [I]; the winged boss portrait frames (`R/boss-and-shore-assets.md:347`) [V Blizz] |
| Seasonal content carries no power (`D/owner-forks.md:104-105`); tuned for 2 h a day (`D/owner-forks.md:129-133`) | No seasonal hooks here. Apparitions take existing visitor rolls, so dungeons add no Glimmer per hour |
| Passive addon (`D/gdd.md:94`) | It reads encounters, loot receipts, catches, criteria and target IDs, and acts on nothing |

## 2. The Depths loop: how a boss joins your tank

```
 enter ──► SIGHT (encounter starts) ──► DEFEAT (encounter ends, success) ──► apparition · spawnling · relic set · a Wake
                                                         │
 cast in its water ◄─────────────────────────────────────┘   (the entrance zone's water if the instance has none)
   ├─► mark carriers (×10 during a Wake) ──► BREED a matched pair ──► "the line calls its master"
   ├─► page ★★ Charted ──► the Depth Legend's trail (K40 rules)
   └─► Lunkers, records and plaques that count toward the Trophy Wall
```

## 3. What the addon can see

All rows are from `R/instance-signals.md`, which is based on ForeverAPI's probe of build 70862 in party instances. No raid has been probed, and none of these is client-verified for us.

| Need | Signal | Evidence |
|---|---|---|
| Which instance | `select(8, GetInstanceInfo())` = Map ID; `IsInInstance()` is plain in idle, combat and boss | `R/instance-signals.md:7,91` [V plain; L = Map.ID] |
| A sighting | `ENCOUNTER_START`, `n,s,n,n` plain ×26 | `R/instance-signals.md:107` [V] |
| A kill | `ENCOUNTER_END` with `success == 1`, guarded by `issecretvalue`. It was never secret in 26 firings. `BOSS_KILL` never fired | `R/instance-signals.md:9-10,108,219` [V] |
| A confirmation | `GetInstanceLockTimeRemainingEncounter(i)` → isKilled, plus the CRITERIA_UPDATE burst after a kill | `R/instance-signals.md:128,157,220` [V types; I use] |
| Veteran credit | Legacy "Spelunker" criteria (account flag 0x20000); per-character boss statistics, e.g. 6137 "Aku'mai kills" | `R/instance-signals.md:192,196,206-207` [V data; I behaviour]; `ACH:207,299-301` [V] |
| Loot receipts | `CHAT_MSG_LOOT` is plain inside instances | `R/instance-signals.md:15,162` [V] |
| A catch in dungeon water | `LOOT_READY` + `IsFishingLoot()` + `CHAT_MSG_LOOT`, tagged with instanceID | `R/instance-signals.md:161,166` [V API; **unobserved at a fishing window**: needs client probe] |
| Quest chains | `QUEST_TURNED_IN` is plain (53/53) | `R/instance-signals.md:172` [V] |
| Open-world rares | `UnitCreatureID("target")` is a number in the open world and nil inside instances | `R/instance-signals.md:71` [V] |
| **Never usable** | Enemy GUIDs and names inside instances, `PARTY_KILL`/`UNIT_DIED` GUIDs, boss yells, the combat log. My Aquarium's "loot your dead target" fallback cannot work in Forever dungeons | `R/instance-signals.md:11,70-77,156` [V/I] |

**Keying.** Encounters are keyed on the whole ID **set** per boss, because Blackfathom has three sets and which one fires is unprobed (`R/instance-signals.md:13`) [V/L]. Depths pages are keyed on `"i"..instanceID`, so a Map ID can never collide with a zone page's uiMapID [I]. A kill is recorded at once, but its toast and apparition wait until you have left the instance and are out of combat. Toasts already wait out combat and dialogs (`D/gdd.md:240`), and the tank's reminders never fire in instances (`D/gdd.md:286`).

## 4. The roster

Encounter rows are from `DE` [V]. NPC IDs are [L] (`R/instances-and-bosses.md:101-125`). Display rows are from `CDI` [V]; the links are [L] (`R/boss-and-shore-assets.md:117-140`).

| Page (map) | Boss | Encounter set (DE line) | NPC | Display (CDI line) | Role in the tank |
|---|---|---|---|---|---|
| Blackfathom Deeps (48) | Ghamoo-ra | 2916 (:251) / 2761 (:191) / 2697 | 4887 | 5027 red turtle ×1.5 (:4243) | steward look; Shell Ward |
| | Lady Sarevess | 2915 (:250) / 2762 / 2699 | 4831 | 4979 siren (:4199) | Tidesong |
| | Gelihast | 2914 (:249) / 2763 / 2704 | 6243 | 1773 murloc ×2 (:1307) | gleaner look; Fishing Rack trophy |
| | Old Serra'kis | 2912 (:247) / 2765 | 4830 | 1816 threshadon (:1350) | incursion |
| | Aku'mai | 2910 (:245) / 2767 (:197) / 2891 | 4829 | 2837 silver hydra, the only display with that skin (:2264) | Abyssal Gloom; the Abyssal mark |
| Wailing Caverns (43) | Kresh | 587 (:88) | 3653 | 5126 blue turtle (:4300) | steward look; Shell Ward |
| | Mutanus the Devourer | 592 (:93) | 3654 | 4088 white murloc ×4 (:3388) | gleaner look; Dream Flicker; the Dreamscar mark |
| Deadmines (36) | Cookie | 2746 (:176) | 645 | 1305 blue murloc (:859) | gleaner look; Cookie's Feast; the Galleon mark |
| Maraudon (349) | Noxxion; Rotgrip | 422 (:45); 428 (:51) | 13282; 13596 | 11172 green water elemental (:7547); 13589 albino croc, 28.7 yd long (:8829) | tide-spirit look; a leviathan |
| Zul'Farrak (209) | Gahz'rilla | 594 (:95) | 7273 | 7271 white hydra ×3 (:5433) | incursion; a leviathan |
| Dire Maul (429) | Hydrospawn | 344 (:30) | 13280 | 5489 water elemental ×1.75 (:4418) | tide-spirit look; Undertow |
| Gnomeregan (90) | Viscous Fallout | 2769 (:199) / 2928 | 7079 | 5497 green water elemental (:4424) | tide-spirit look |
| The Drowned City (2970) | Var'Taka | 3475 (:362) | 258924 | 144487 naga lord, Forever-only (:13284) | Harpoon of Command |
| | Primeval Elemental | 3511 (:375) | 263886 | **conflict:** 129945 kelp elemental (:11709, DBM) vs 143898 (:13166, Curator) | kelp-tender look; Rootbloom |
| | Min'loth the Serpent | 3479 (:365) | 260243 / 260274 | 142286 troll (:12833); the serpent form's display is TBD from a client probe | the Serpentine mark; the rare trails |
| Alcaz Prison (2994) | Tidemistress Ca'zass | 3410 (:353) | 255997 | 4973 siren (:4193) | Tidesong |
| Excavation Site (2998) | Saltspine | 3480 (:327) | 260322 | 144209 albino croc, Forever-only display (:13226) | incursion; the Palehide mark; basks on the Shore |
| Zul'Gurub (309), not live | Gahz'ranka | 790 (:141) | 15114 | 15288 green hydra ×3 (:9673) | dormant: the fished-up boss (§5.7) |

- **Drowned City rares with no encounter row:** Zin'aka (NPC 263742, display 143835, `CDI:13163`), the GDD's Lurker body; Gill (NPC 264177, gilgoblin 144023, `CDI:13195`); Umbra (NPC 264172, murloc 144022, `CDI:13194`) (`R/instances-and-bosses.md:10,139-141`) [V rows / L links].
- The alternate encounter IDs without line numbers above come from `R/boss-and-shore-assets.md:87-95` [V rows].

## 5. The ideas (36)

Each idea gives the six fields on five lines: **Get** (trigger or acquisition), **Tank** (behaviour or effect), **Rarity · budget** (two fields on one line), **Assets** (with IDs) and **Signal**. "Visitor rules" means the GDD's visitors: Keeper 8+, a played-time roll, a 30-60 min stay, the K30 gift and a Visitors' Log entry (`D/gdd.md:169,480,540`). Apparitions keep these rules except the stay, which is 10 minutes (KB8). Rarity words: **Guaranteed** (deterministic), **Common** to **Legendary** (how often it happens), and **Real drop** (Blizzard's odds, with a tank-side floor). Proposed constants are named KB1-KB8 (§10).

### 5.1 The Bestiary itself

**1. The Bestiary: the Codex's Depths chapter.**
- **Get:** a page appears, as a silhouette, the first time any character enters an instance that has a water boss.
- **Tank:** each page lists its water bosses (sighted or defeated), its water's species (Observed tags; self-healing, like zone pages: `D/gdd.md:466`), its mark, its Legend trail, its relic set and its trophies. ★ **Sounded:** every water boss on the page defeated. ★★ **Charted:** 25 catches in its water (KB6), plus every species the page lists. ★★★: its Depth Legend. The two fishing stars sit above the kill star.
- **Rarity · budget:** Guaranteed: a page opens on entry. Its stars pay Codex rewards at the page's skill band (K12, `D/gdd.md:151`), with no new values.
- **Assets:** maps 48, 43, 36, 349, 209, 429, 90, 2970, 2994, 2998, and a sealed page for 309 (`R/instances-and-bosses.md:79-82`) [V]. The page header uses the dungeon's loading screen (idea 25) or the Encounter Journal dungeon art, e.g. Blackfathom 608195 / 608234 / 608156 (`R/boss-and-shore-assets.md:330`) [Listed: needs client probe P7].
- **Signal:** instanceID (§3).

**2. Sightings.**
- **Get:** `ENCOUNTER_START` marks a boss sighted, even on a wipe.
- **Tank:** the silhouette turns into a round portrait framed by the gold winged boss ring, and the name is read at runtime from `encounterName`. The name is cached for display only and is never used as a key, because it is localized (`R/instance-signals.md:219`) [I]. A boss the client has never named, such as a veteran-credited boss or a rare, shows our own label (for example "the silver hydra") until a live encounter supplies its name.
- **Rarity · budget:** Guaranteed on sight. A log line only; zero power.
- **Assets:** `SetPortraitTextureFromCreatureDisplayID` [V in the dump; RareScanner uses it in Forever] (`R/boss-and-shore-assets.md:202`). Frame atlas `UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged` (`R/boss-and-shore-assets.md:347`) [V Blizz]. The Encounter Journal portraits make an upgrade, e.g. 607532 Aku'mai (`MID:22335`) and 607721 Mutanus (`MID:22524`) [Listed].
- **Signal:** `ENCOUNTER_START` (§3).

**3. Veteran's credit ("earned before install").**
- **Get:** at each character's first login, the addon reads the account-wide Legacy Spelunker criteria and that character's boss statistics. Each dungeon criterion names one end boss (`R/instance-signals.md:192,206`) [V data]. So veteran's credit covers each cleared dungeon's criterion boss, plus any boss with a readable kill statistic: 6137 is Aku'mai's, and the others are TBD by enumerating category 14821 at runtime (`R/instance-signals.md:207`). The page's other water bosses wait for a live kill.
- **Tank:** each credited boss's apparition and spawnling unlock at once, marked "earned before install". Like the GDD's seeded catches (K70, `D/gdd.md:209`), these grants pay no Glimmer, so there is no minute-0 windfall. Any XP for retro clears is the Keeper's Path's call: it banks readable retro Feats (`D/keepers-path.md:103`).
- **Rarity · budget:** Guaranteed, once per account. Zero currency.
- **Assets:** Novice, Experienced and Master Spelunker 62031-62033 / 64016-64018 (`ACH:299-301,384-386`) [V]. Experienced Spelunker's criteria include Blackfathom (creature 4829) and the Drowned City (creature 260243) (`R/instance-signals.md:192`) [V data]. Statistic 6137 (`ACH:207`) [V].
- **Signal:** `GetAchievementCriteriaInfo` and `GetStatistic`. Their secrecy and live behaviour are unknown, and neither has been called with arguments (`R/instance-signals.md:185,206-207`): **needs client probe** (`R/instance-signals.md:257-259`).

**4. Lore seals (dungeon quest chains).**
- **Get:** turning in a dungeon quest started by a water boss's quest item.
- **Tank:** the boss's entry gains a lore line in our own words, and the page's relic set gains its second piece. The GDD leaves Blackfathom's second piece as ID TBD (`D/gdd.md:517`).
- **Rarity · budget:** Guaranteed once; cosmetic plus a Feat.
- **Assets:** quest-starting items [V]: Strange Water Globe 16782 → quest 6922 (`IS:8974`); Damp Note 16790 → quest 6564 (`IS:8982`); Glowing Shard 10441 → quest 6981 (`IS:6204`), a Wailing Caverns drop (`R/instances-and-bosses.md:201`) [L]. Whether each quest is live in Forever is unknown. Other dungeon quest IDs are TBD from QuestieDB (`R/instance-signals.md:172`).
- **Signal:** `QUEST_TURNED_IN` [V]. Retroactive credit through `C_QuestLog.IsQuestFlaggedCompleted` waits on probe P22 (`D/gdd.md:813`).

### 5.2 Apparitions: the boss in the bubble

**5. Apparitions.**
- **Get:** the first kill of a water boss by any character, or veteran's credit, adds the boss's apparition to the visitor pool.
- **Tank:** a bubble rises from the gravel and pops, and the boss uncoils. It plays its tide once (ideas 6-14), stays 10 minutes (KB8), and leaves the K30 gift. The first visit after a new kill is deterministic: it comes at the first visitor roll after you leave the instance, once visitors have opened at Keeper 8 (beat 1, §6).
- **Rarity · budget:** Rare: all apparitions together take at most 1 visitor roll in 5 (KB1). An apparition **replaces** a visitor roll rather than adding one, so visitor income stays at the K35 rate (`D/gdd.md:174`). It is never owned and never at risk (`D/gdd.md:540`). Each chamber shows at most one at a time.
- **Assets:** bubble kits 285616 `Bubble_Creature` and 270974 `AzsharaBubbles` (`SVK:5066,4477`); pop kit 249498 `Explosion_Water_Impact` (`SVK:3277`) (`R/boss-and-shore-assets.md:369,371`) [V]. They play on the invisible carrier, display 11686 (`CDI:7963`), as Curator does (`R/boss-and-shore-assets.md:360`) [V]. The model is scaled to about twice the largest resident with `GetActiveBoundingBox` (`R/boss-and-shore-assets.md:196-198`) [I]. **2D fallback:** the round portrait inside a bubble ring (Focus 3D or the icon tank, `D/gdd.md:686-687`).
- **Signal:** the kill (§3); visits use the existing played-time roll (K30, K47).

**6. Abyssal Gloom (Aku'mai).**
- **Get:** Aku'mai defeated (encounter set 2910 / 2767 / 2891).
- **Tank:** the silver hydra drifts the length of the chamber, and the light drops to the night preset for its 60-second tide (KB8). Night fish earn their ×1.25 (K62, `D/gdd.md:201`), and the other residents hide behind decor.
- **Rarity · budget:** Rare. Inside the ×4 cap (K42, `D/gdd.md:181`).
- **Assets:** display 2837, 9.9 × 16.8 yd, shrink factor 0.18 for 3 yd (`R/boss-and-shore-assets.md:119`) [V size, L link]. Icon 236403 `Achievement_Boss_Bazil_Akumai` (`MID:7493`) [Listed].
- **Signal:** idea 5.

**7. Undertow (Hydrospawn; green-water variants for Viscous Fallout and Noxxion).**
- **Get:** Hydrospawn (344), Viscous Fallout (2769) or Noxxion (422) defeated.
- **Tank:** Hydrospawn whips up a water-spout that gathers every settled mote and pays it out, a free Sweep. The two green elementals tint the chamber fog green for the visit, as spectacle only.
- **Rarity · budget:** Rare. Zero bonus, because Sweep already exists.
- **Assets:** displays 5489 / 5497 / 11172 (`CDI:4418,4424,7547`) [V]. Kit 2896 `CycloneWater_State`, which Curator uses as a naga aura in Forever (`SVK:5839`; `R/boss-and-shore-assets.md:364`) [V].
- **Signal:** idea 5.

**8. Tidesong (Tidemistress Ca'zass, Lady Sarevess).**
- **Get:** Ca'zass (3410) or Sarevess (the 2915 set) defeated.
- **Tank:** the siren hovers mid-water while every resident gathers into one shoal around her. During her 60-second song (KB8), Shoaling fish count as beside their own species (+5 %, K62). If chamber music is on, the ambience switches to the naga music kit for the visit.
- **Rarity · budget:** Rare. A crumb inside K42.
- **Assets:** display 4973 is Ca'zass's per DBM and Curator, and is also the GDD's visitor siren (`R/instances-and-bosses.md:107,152-155`) [V row, L link]; display 4979 (`CDI:4199`). Naga music kit 363078 (`R/instances-and-bosses.md:250`) [V]. Its behaviour under `PlaySound` is probe P21 (`D/gdd.md:812`).
- **Signal:** idea 5.

**9. Cookie's Feast (Cookie).**
- **Get:** Cookie (2746) defeated.
- **Tank:** on arrival Cookie feeds every hungry fish once (the steward's job), and his gift is one serving of the cheapest premium food.
- **Rarity · budget:** Rare. The serving *is* the visitor gift, so its value stays inside K30's 20-100 Glimmer (`D/gdd.md:169`; the cheapest K52 food costs 60: `D/gdd.md:191`).
- **Assets:** display 1305 (`CDI:859`) [V]. Cookie drops Blueprint: Cookie's Feast, item 273102 (`IS:17268`) [V name; L source] (`R/instances-and-bosses.md:200`). Portrait 5875506 (`MID:125704`) [Listed].
- **Signal:** idea 5.

**10. Incursions: predators at the glass (Old Serra'kis, Gahz'rilla, Saltspine).**
- **Get:** the boss defeated.
- **Tank:** predator apparitions follow the opt-in Lurker's rules (K63, `D/gdd.md:202,542`). They circle for 60 s, harm nothing and take nothing, and 5 clicks drive them off for the Lurker's purse. With the Lurker switched off, they pass far behind the backdrop instead. This borrows the Virtual Tank's opt-in attackers as a mechanic only (`R/insaniquarium-virtual-tank.md:13`) [L].
- **Rarity · budget:** Rare (KB1). The Lurker's purse only.
- **Assets:** displays 1816, 7271 and 144209 (`CDI:1350,5433,13226`) [V]. Curator's frost kits for Gahz'rilla, 285 / 2024 / 2025 / 68 (`R/boss-and-shore-assets.md:367`) [V]. **2D fallback:** the boss portrait sprite circles instead.
- **Signal:** idea 5.

**11. The Lurker comes home (Zin'aka's body).**
- **Get:** a Drowned City clear, keyed on Min'loth (3479). Zin'aka itself has no encounter row (`R/instances-and-bosses.md:296`) [V], and its name can't be read inside the instance, where identity is secret (§3).
- **Tank:** the GDD's Lurker *is* Zin'aka's body. After the clear, its plate gains our own subtitle, "of the Drowned City", and when it is driven off it plays a spectral shark lunge.
- **Rarity · budget:** Guaranteed (one clear). Zero power.
- **Assets:** display 143835 `ToothlessShark` (`R/instances-and-bosses.md:139`; `D/gdd.md:542`) [V row, L link]. Kit 243003 `7FX_NagaWitch_DreadShark_Impact` (`SVK:3117`; `R/boss-and-shore-assets.md:372`) [V].
- **Signal:** the Min'loth kill.

**12. Harpoon of Command (Var'Taka).**
- **Get:** Var'Taka (3475) defeated.
- **Tank:** the naga lord raises his harpoon, the residents line up and parade past the glass for a few seconds, then they scatter. Two priestess sirens attend him, because in the dungeon Brinescale Priestess adds heal him (`R/instances-and-bosses.md:102`) [L].
- **Rarity · budget:** Rare. Spectacle only. It costs 3 actors of the K34 budget, so it falls back to one actor when that budget is short.
- **Assets:** display 144487 (`CDI:13284`); his model has a Work 62 animation (`R/boss-and-shore-assets.md:224`) [V]. Siren 4974 (`CDI:4194`) [V].
- **Signal:** idea 5.

**13. Shell Ward (Ghamoo-ra, Kresh).**
- **Get:** Ghamoo-ra (the 2916 set) or Kresh (587) defeated.
- **Tank:** the turtle settles on the gravel and fry shelter under it. For its 10-minute stay (KB8), no Lurker or incursion can appear.
- **Rarity · budget:** Rare (KB1). Zero.
- **Assets:** displays 5027 / 5126 (`CDI:4243,4300`); the sea-turtle model's swim set 41-45 (`R/boss-and-shore-assets.md:214`) [V].
- **Signal:** idea 5.

**14. Rootbloom and Dream Flicker (the Primeval Elemental, Mutanus).**
- **Get:** the Primeval Elemental (3511) or Mutanus (592) defeated.
- **Tank, the Primeval Elemental:** its model cannot swim, so it Emerges from the gravel and stands as a living kelp tree. During its 60-second tide (KB8), motes that drift through its fronds pay as if clicked in flight (×1.5, K37). When it leaves, it Submerges.
- **Tank, Mutanus:** he dozes in a corner while the residents flicker through dream colours, and his visit reveals one hidden trait on one resident. That is the ray seer's daily act (K59), done once per visit.
- **Rarity · budget:** Rare. Rootbloom pays per mote, like K37, and only during the visit. Dream Flicker is worth one Study (K21).
- **Assets:** the Primeval display conflict, 129945 vs 143898 (`R/boss-and-shore-assets.md:137`) [L], to be settled by a screenshot probe. Its animations are Stand, Submerge 201 and Emerge 224 only (`R/boss-and-shore-assets.md:228-229`) [V]. Mutanus is display 4088 (`CDI:3388`).
- **Signal:** idea 5.

### 5.3 Spawnlings: boss bodies on the companion bar

**15. Spawnlings.**
- **Get:** a water boss's first kill unlocks its body as a **look** for one existing companion role. This is the Virtual Tank's rule that pets won in other modes join the tank (`R/insaniquarium-virtual-tank.md:16,247`) [V/L].
- **Tank:** the companion keeps its job (K59, `D/gdd.md:198`) and wears the boss's body at fish size. You pick the look on the companion card, and the bar shows the boss portrait in the winged ring.
- **Rarity · budget:** Guaranteed; cosmetic. Slots (K25) and jobs are unchanged. **2D fallback:** a companion whose display fails already shows as an icon sprite (`D/gdd.md:528`); a boss look uses its portrait.
- **Assets:** Blizzard's precedent is the Baby Shark: display 15595 is `Shark.M2` at CreatureModelScale 0.2 (`CDI:9929`; `R/boss-and-shore-assets.md:189,194`) [V]. Whether `SetModelByCreatureDisplayID` applies the display scale is unknown: **needs client probe** (`R/boss-and-shore-assets.md:200,402`). The looks:

| Role (K59) | Default body | Boss looks (display) |
|---|---|---|
| Turtle steward | 1244 | Ghamoo-ra 5027; Kresh 5126 |
| Murloc gleaner | 15369 | Gelihast 1773; Cookie 1305; Mutanus 4088; Gill 144023 and Umbra 144022 (idea 18) |
| Makrura valet | 2835 | Lord Angler 14257 (idea 30) |
| Kelp tender | 129945 | the Primeval Elemental (129945 or 143898). It can only stand, submerge and emerge (`R/boss-and-shore-assets.md:240`) [V] |
| Tide spirit | 4907 | Hydrospawn 5489; Viscous Fallout 5497; Noxxion 11172 |

- **Signal:** the kill (§3).

**16. Your spawnlings cheer your catch.**
- **Get:** wear at least one boss look.
- **Tank:** when a Rare or better catch lands, or a Codex first, the slotted spawnlings play one celebration from their own models' animations. Umbra Flexes (82) or Dances (69), the murlocs throw (107-112), and a turtle plays MountSpecial (94).
- **Rarity · budget:** Common: it fires on every Rare-or-better catch, about 3.6 % of wild catches at K14's odds (`D/gdd.md:153`). Zero power; it fires on fishing.
- **Assets:** the animation lists (`R/boss-and-shore-assets.md:212-229`) [V present, L names]. The renderer requests only animations the model has (`R/boss-and-shore-assets.md:242`) [I].
- **Signal:** `CATCH_CONFIRMED` (`D/gdd.md:219`).

**17. Gill fishes when you fish.**
- **Get:** Gill's look (idea 18), slotted as the gleaner.
- **Tank:** the gilgoblin sits on the glass rim. It casts when you cast, loops while your bobber waits, and plays its Loot animation when your catch lands. The tank mirrors your fishing.
- **Rarity · budget:** Guaranteed once Gill's look is earned (idea 18 is Rare); it then fires on every cast. Zero power.
- **Assets:** display 144023 (Forever-only), with FishingCast 133, FishingLoop 134 and Loot 50 (`R/boss-and-shore-assets.md:225,237`) [V present].
- **Signal:** `UNIT_SPELLCAST_SENT` with a Fishing spell ID, which is plain (`D/gdd.md:220`), then `CATCH_CONFIRMED`.

**18. Rare trails: Gill, Umbra and Zin'aka (pity for what the addon can't see).**
- **Get:**
  - **The drop:** receiving a rare's signature drop yourself unlocks that rare at once: Gill's Gills 286646 or Tidebound Dagger 286649 for Gill, Umbral Scaled Belt 286658 or Deep-Dweller's Grips 286662 for Umbra.
  - **The floor:** each Drowned City clear also steps a shared trail, and the 5th step (KB4) unlocks all three anyway.
- **Tank:** Gill and Umbra become gleaner looks, and Zin'aka names the Lurker (idea 11).
- **Rarity · budget:** Rare, on a real drop, with a deterministic floor. Trail progress shows in a tooltip only (`D/brief.md:124-125`).
- **Assets:** items 286646 and 286658 exist (`IT:9003,31951`) [V]; their names and sources are [L] (`R/instances-and-bosses.md:205`).
- **Signal:** `CHAT_MSG_LOOT` for the player's own line (§3), never a GUID.

### 5.4 Boss bloodlines and Depth Legends

**19. The Mark of the Deep: one mark per dungeon's water.**
- **Get:** wild fish caught in a Depths page's water draw that page's mark at Starlit's frequency. That is about 0.006 per copy, so about 1.2 % of catches are carriers (KB3; K49, `D/gdd.md:188`). A page's mark exists only after the account has defeated the boss it is named for. Outdoor water never carries a boss mark except during that boss's Wake (idea 20).
- **Tank:** carriers glint in that boss's way, through the shine channel (`D/gdd.md:678`). A matched pair adds +12 quality (K14, `D/gdd.md:153`), exactly as Starlit does: a parallel road to Legendary, never a higher one.
- **Rarity · budget:** Rare: about 1.2 % of catches in its water carry the mark, and a wild matched pair is Legendary-rare (0.0036 %). The same ceiling as Starlit.
- **Assets:** the marks are named in our own words, each after the boss it answers to: Abyssal (Aku'mai, Blackfathom), Dreamscar (Mutanus, Wailing Caverns), Galleon (Cookie, Deadmines), Serpentine (Min'loth, the Drowned City) and Palehide (Saltspine, the Excavation Site). Marks for other pages are TBD until their water is observed. The glints use type-2-only water kits such as 4149 and 285616 (`R/boss-and-shore-assets.md:359,369`) [V/I].
- **Signal:** a catch in instance water, which has never been observed at a fishing window: **needs client probe**. The fallback is idea 20's entrance-zone water, during a Wake.
- **Fit:** the marks are extra values of trait 9, whose other marks are "TBD" (`D/gdd.md:377`). Each copy has 4 bits (K16, `D/gdd.md:155`), so there are 16 values; no mark and Starlit use 2, leaving 14. No 13th trait is needed and the GIFT wire format doesn't change [I].

**20. The Wake: the water remembers its master.**
- **Get:** each kill of a water boss banks a 25-catch Wake for its page, up to 50 banked (KB2).
- **Tank:** during a Wake, a catch in that page's water is ×10 as likely to carry **one** copy of its mark, never two (KB2).
  - **Where:** the page's water, or the zone that holds the entrance. The entrance zone stands in whenever instance catches can't count: the instance has no water, the instance-fishing probe fails, or the owner answers Q2 with B. For the Drowned City, the entrance zone is the one holding Sunken Hollow (area 17853, parent 33: `R/instances-and-bosses.md:248`) [V].
  - **How it shows:** the trip summary counts it down ("Abyssal Wake: 18 catches left").
  - **No clock:** a Wake never expires. Like rested hours it is spent only by catches (K32, `D/gdd.md:171`), so nobody races a timer.
- **Rarity · budget:** Guaranteed per kill: 25 catches, banked up to 50 (KB2). About 12 % of Wake catches are carriers. Wild matched pairs stay at Starlit's 0.0036 % (K49), so the ceiling and the pair odds don't change.
- **Assets:** a wave kit, 276992 (`SVK:4797`) [V].
- **Signal:** the kill plus the catch path. The entrance zone is keyed by uiMapID, never by subzone text (`D/gdd.md:863`); each page's uiMapID is TBD from the Codex page table.

**21. Dressed waters.**
- **Get:** place a page's complete relic set in a chamber.
- **Tank:** the chamber takes on that water's character, in two ways:
  - It becomes the mark's mutation site (K17: 0.2 % of roe, guaranteed by the 500th: `D/gdd.md:156`), as the Twilight Grotto is for Starlit.
  - It gains one habitat flag that is a peer of an existing rule. **Abyssal:** night fish ×1.25 at all hours, as in the Grotto. **Dreamscar:** Wildwater stock lives there Content. **Serpentine:** fresh and salt fish are both native, so there is no ×0.9 (K62). Pages without a flag give the mutation site only.
- **Rarity · budget:** Guaranteed once the set is placed. K17 and K62 rates, inside K42. Every flag also exists without a dungeon.
- **Assets:** the page's relic-set pieces and backdrop (idea 25); no new art.
- **Signal:** none new (Sim).

**22. The line calls its master.**
- **Get:** hatch the first matched pair of a boss mark.
- **Tank:** that chamber's next visitor roll is guaranteed to be the boss's apparition, which circles the pair. After that, the boss's weight in that chamber triples (KB1).
- **Rarity · budget:** Guaranteed, once per line. Zero power: a deterministic beat for breeders.
- **Assets:** the boss's apparition (idea 5) and the wave kit 276992 (`SVK:4797`) [V].
- **Signal:** Sim.

**23. Twinmarked fish.**
- **Get:** breed a fish that carries two *different* boss marks, one copy each.
- **Tank:** both glints alternate on it. It gets no quality bonus, because only a matched pair scores (K14). It is a pure breeding project, a chimera of two dungeons.
- **Rarity · budget:** Epic: a breeding project across two dungeons' lines. Cosmetic.
- **Assets:** two of idea 19's shine kits, alternating. Kits on fish wait on probe P5 (`D/gdd.md:796`).
- **Signal:** Sim; the engine is data-driven (`D/gdd.md:368`).

**24. Depth Legends.**
- **Get:** the page at ★★ and Keeper 15, then catches of the Legend's species in that water, at K40's chance and guarantee (`D/gdd.md:179`). Where instance catches can't count (idea 20's three cases), the trail runs on that species in the entrance zone instead, but only during a Wake, so the Legend still answers to the boss.
- **Tank:** a named, once-per-account Legendary of a real species: 1.5× scale, a halo, a plaque, and a page aura of +10 % for residents caught in that water. These are K40's rules unchanged.
- **Rarity · budget:** Legendary, once per page. Exactly a zone Legend.
- **Assets** (the species evidence is [L]; the names are ours and are placeholders):
  - Wailing Caverns, "the Dreaming One": Deviate Fish 6522 (`IS:4496`), "reported" in Forever (`R/instances-and-bosses.md:182`).
  - Deadmines, "the Captain's Snapper": Raw Longjaw Mud Snapper 6289 (`IS:4355`); the evidence is Classic odds.
  - Maraudon, "the Pale Redgill": Raw Redgill 13758 (`IS:7719`; `R/instances-and-bosses.md:184`).
  - Blackfathom: species TBD from a fishing capture. The Fishing Log lists Sickly Looking Fish 6299 (`R/instances-and-bosses.md:182`), but `R/forever-fishing.md:294` found no fishing evidence for it.
  - The Drowned City: species TBD (4 catches, none named: `R/instances-and-bosses.md:188`).
- **Signal:** the catch path plus instanceID: **needs client probe**.

### 5.5 Trophies, relics and lore

**25. Relic sets, one per page, keyed by encounter set.**
- **Get:** the page's ★, all its water bosses defeated. The GDD gave one set per first clear (K65, `D/gdd.md:204`); this pitch keys the set on every water boss instead.
- **Tank:** a chamber theme (backdrop and light), 2 decor pieces, and ×4 apparition weight for that page's bosses in the chamber that shows the set (KB1).
- **Rarity · budget:** Guaranteed once per page. A complete set gives +5 %, like any set (K36, `D/gdd.md:175`), inside K42.
- **Assets** (loading screens, `LS` [V]; drawing them with `SetTexture` is P7 [I]):
  - Blackfathom 131823 (`LS:29`), Wailing Caverns 131882 (:18), Deadmines 131833 (:17), Maraudon 131850 (:9), Dire Maul 131835 (:10), Zul'Farrak 131885 (:21), Alcaz 7963734 (:55), Excavation Site 7963777 (:52); the Drowned City 7963741 (:58), with the naga or pirate music kit 363078 / 363077.
  - Pieces with sourced fileIDs: Blackfathom has the naga effigy 201452 (`D/gdd.md:526`) and the whirlpool 374475. The Deadmines has the cargo nets 198090 and 198091 (`R/boss-and-shore-assets.md:259,263`) [V present]. Other pieces are ID TBD from `R/boss-and-shore-assets.md` §6.1.
- **Signal:** the kills (§3).

**26. The Depths row of the Trophy Wall.**
- **Get:** your own loot receipt of a boss's signature item, or a trophy fished in dungeon water.
- **Tank:** plaques for kills and loot hang in a Depths row, for show. They add nothing to the Wall's +10 %, as seasonal plaques add nothing (K61, `D/gdd.md:200`). Plaques for things *fished* there, such as a Depth Legend, a Lunker caught in that water or a record weight, count as normal.
- **Rarity · budget:** Real drop for loot plaques; Rare to Legendary for fished ones. The Wall's cap is unchanged.
- **Assets:** Sapphire of Aku'Mai 16784 (`IS:8976`), Fathom Core 16762 (`IS:8966`), Hydrospawn Essence 18299 (`IS:9476`) and Ca'zass's Head 273883 (`IS:17632`) [V names]. Heart of the Primeval 274615 (`IT:8185`), Maw of Min'loth 274608 (`IT:8182`) and Harpoon of Command 274601 (`IT:30435`) exist [V], but their names are [L] (`R/instances-and-bosses.md:204`).
- **Signal:** `CHAT_MSG_LOOT` (§3).

**27. Angler's spoils: the fishing blueprints bosses drop.**
- **Get:** loot Blueprint: Fishing Rack 273141 (from Gelihast, the 2914 set), Blueprint: Fishing Hut 273119 (from Jammal'an, encounter 3589 / 488, `DE:341,74`, on one unconfirmed report), or Blueprint: Cookie's Feast 273102 (from Cookie, 2746).
- **Tank:** each one is a gold plaque and a zero-point Feat, in the style of WoW's Feats of Strength (`R/wow-progression-systems.md:179`) [L]. The Rack also unlocks a drying-rack decor piece (630748) and the Hut a water-hut piece (190430) (`R/boss-and-shore-assets.md:257,259`) [V present]. These feed the GDD's later camp floors (K65).
- **Rarity · budget:** Real drop; the Rack dropped at 0.75 % in beta (`R/forever-fishing.md:78`) [L]. The addon cannot change that, so the *decor piece* also unlocks after 10 kills of that boss (KB4). The Feat stays a real-drop Feat.
- **Assets:** blueprint rows `IS:17291,17279,17268` [V names]. The drop sources are [L] (`R/instances-and-bosses.md:198-200`).
- **Signal:** `CHAT_MSG_LOOT`; kill counts come from §3.

**28. Titles and Feats of the Deep.**
- **Get:** Bestiary milestones, such as 5 pages Sounded, every Blackfathom water boss, a matched Abyssal pair, or a Depth Legend.
- **Tank:** about 12 Feats in the one Feat list (`D/brief.md:121`). Under the GDD as written, they count toward the list's cosmetic rewards and titles but **never** toward its power rewards, the same treatment the GDD gives Seasons and Guild Waters (K39, `D/gdd.md:178,452`). If the Keeper's Path draft retires K39, their points bank like its Expeditions Feats, paying out only alongside catches (`D/keepers-path.md:59,137`). The addon title "of the Abyss" goes to a full Bestiary. The real title "Master Angler %s" (CharTitles 1313, mask 37: `CT:40`) [V] is read with `IsTitleKnown` as a Feat (`R/boss-and-shore-assets.md:351`).
- **Rarity · budget:** Guaranteed per milestone. Cosmetic.
- **Assets:** the Feat list's `Legacy-Challenge-Cards` art (`R/blizzlike-ui.md:199`) [V]; CharTitles 1313.
- **Signal:** Sim; the titles API.

### 5.6 The open sea: rares and sightings

**29. Sightings of the named things of the open sea.**
- **Get:** target an aquatic rare in the open world.
- **Tank:** the rare's apparition joins the pool at a lower weight than bosses get (KB1), and its portrait goes on an "Open Water" page. A sighting needs no kill, because outdoor kill credit is unreliable: `PARTY_KILL` GUIDs can be secret (`R/instance-signals.md:74`) [V], so kill credit outdoors **needs client probe**.
- **Rarity · budget:** Uncommon to sight; the apparition then visits at a rare's half weight (KB1). Visitor gift only.
- **Assets:** NPCs [L] with their displays [V]:

| Rare (NPC) | Display (CDI line) |
|---|---|
| Old Murk-Eye 391 | 5243 (:4335) |
| Lady Vespira 7016 | 4982 (:4202) |
| Lord Sakrasis 2541 | 4910 (:4130) |
| Scalebeard 13896 | 7046 (:5268) |
| Gul'gash 259758 | 12812 (:8440) |
| Krek the Noxious 263615 | 143766 (:13154) |
| Child of Tortolla 249224 | 7840 (:5658) |
| Princess Tempestria 14457 | 14514 (:9252) |

  Sources: `R/instances-and-bosses.md:221-237`; `R/boss-and-shore-assets.md:175-178`.
- **Signal:** `UnitCreatureID("target")` in the open world (§3).

**30. Lord Angler, the rare who fishes back.**
- **Get:** loot Lord Angler's Ravaged Fishing Pole 285094, which is "new to Forever"; he is NPC 14236, a Dustwallow rare (`R/instances-and-bosses.md:211,226`) [L]. As the floor, sighting him on 5 different server days also works (KB4); this is a count, not a streak.
- **Tank:** the makrura valet gains a Lord Angler look (display 14257, `CDI:9084`) [V]. The pole itself also gives a plaque and a Feat.
- **Rarity · budget:** Real drop, with a 5-day sighting floor. Cosmetic.
- **Assets:** item 285094 (`IT:21788`) [V row; L name].
- **Signal:** `UnitCreatureID`; `CHAT_MSG_LOOT`.

**31. Leviathan shadows.**
- **Get:** sight or defeat a giant: Gul'gash (12.9 × 14.0 yd), Rotgrip (5.8 × 28.7 yd), Zin'aka (8.3 × 23.8 yd) or Gahz'rilla (14.8 × 25.1 yd) (`R/boss-and-shore-assets.md:129,132,138,141`) [V sizes].
- **Tank:** rarely, while the chamber is dark, a giant passes far behind the backdrop at true scale. It is fogged and you can't interact with it. The tank feels like a window onto a sea.
- **Rarity · budget:** Epic: 1 visitor roll in 200 while the chamber is dark (KB1). Zero power. One actor of the K34 budget, skipped below Full 3D.
- **Assets:** displays 12812, 13589, 143835 and 7271 (`CDI:8440,8829,13163,5433`) [V rows, L links].
- **Signal:** a sighting or a kill.

### 5.7 Raids

**32. Gahz'ranka: the raid boss you fish up (dormant).**
- **Get:** only if Zul'Gurub returns: catch Zulian Mudskunk 19975, then kill Gahz'ranka (encounter 790, `DE:141`) [V]. In Classic he "must be fished up" using the Mudskunk Lure 19974 at Pagle's Pointe (area 3419) (`R/instances-and-bosses.md:162-166`; `R/boss-and-shore-assets.md:384`) [L].
- **Tank:** the largest apparition there is. A green hydra fills the whole chamber for one pass. A gold plaque, "Fished from the deep", counts toward the Wall, because it was fished. The Zul'Gurub backdrop is 131886 (`LS:22`).
- **Rarity · budget:** Legendary moment; cosmetic plus one fished plaque.
- **Assets:** display 15288 (`CDI:9673`) [V row, L link]; items 19974 and 19975 (`IS:10437,10438`) [V]. 19975 is already in our catch catalogue (`REPO/AzerothAquarium/Data/Catalog.lua:176`).
- **Signal:** the catch path plus `ENCOUNTER_END`. Raid secrecy is unprobed: **needs client probe** (`R/instance-signals.md:14,147`). Zul'Gurub is data-only and unannounced (`R/instances-and-bosses.md:14,167`) [V/L].

**33. Raids at launch: conquests on the wall, pages sealed until water appears.**
- **Get:**
  - Onyxia (encounter 1084, `DE:145`), live from 9 Dec (`R/instances-and-bosses.md:7`) [V].
  - Barrow Deeps and Hyjal Summit have no rows in 71139, so their IDs are TBD from DungeonEncounter after the patch (`R/instance-signals.md:147`) [V absence].
- **Tank:** no raid live at launch has an announced water boss, and no aquatic world boss exists (`R/instances-and-bosses.md:16,240`) [I]. So each raid gives a Conquest Feat and a sealed Bestiary page that opens if a water boss appears there. Hyjal's first boss is "an ancient guardian" (`R/instances-and-bosses.md:173`) [V post]. If it proves aquatic it joins on these same rules, but nothing ties it to a turtle (`R/instances-and-bosses.md:175`) [I].
- **Rarity · budget:** Guaranteed per raid. Cosmetic only in the Bestiary, so the tank never needs a raid group. Any Keeper XP for raid kills is the Keeper's Path draft's banked allowance (`D/keepers-path.md:135`).
- **Assets:** none until a water boss exists. A sealed page shows the `Raid` atlas (`R/boss-and-shore-assets.md:348`) [B].
- **Signal:** Legacy "Conqueror of the Lair" 684 (`ACH:69`), and 62034 / 62035 (`ACH:302-303`) [V rows]. `ENCOUNTER_END` in a raid is unprobed.

### 5.8 Social and later expansions

**34. Guild Bestiary.**
- **Get:** opt-in, as all social features are.
- **Tank:** HELLO carries a one-byte Bestiary count. VISIT replies add the host's slotted boss looks (up to 4 × 2 bytes), so visitors see their spawnlings. FEED can post "first in guild: Aku'mai's apparition".
- **Rarity · budget:** Guaranteed for opted-in guildmates. No power; received data never changes a collection (`D/gdd.md:605`).
- **Assets:** none; wire bytes only, inside K67's estimates (`D/gdd.md:206`).
- **Signal:** Comm. Sends are held while the Chat or Encounter restriction is active and inside instances (`R/instance-signals.md:84,223`; `D/gdd.md:597`).

**35. Expansion A, the Shore: where amphibious bosses come ashore.**
- **Get:** the Shore annex itself is a separate expansion design (`D/brief.md:114` names `depths-and-shores.md`), and the Keeper's Path draft opens it with a level-35 deed (`D/keepers-path.md:173`). This idea covers only how bosses use it.
- **Tank:**
  - Saltspine basks on the sand (the crocolisk has Sleep 100).
  - The murloc kings stand at the tideline.
  - Naga walk out of the surf (the naga male has Emerge 224).
  - The Primeval Elemental rises at the waterline (Submerge and Emerge).
  - Gill fishes from a Darkshore dock with FishingCast 133.
- **Rarity · budget:** Rare (KB1, on the Shore). Spectacle under the visitor rules.
- **Assets:** displays 144209, 4763 and 144023 and the animations above (`R/boss-and-shore-assets.md:221-228,237`) [V present]; dock fileID 201524 (`R/boss-and-shore-assets.md:256`) [V present]; Eastwind Shore music 352864 (`R/instances-and-bosses.md:252`) [V].
- **Signal:** as ideas 5 and 15.

**36. Expansion B, the Abyssal Window: one giant, held at true scale.**
- **Get:** a later annex that opens with 10 pages Sounded.
- **Tank:** a dark viewing window with no residents. You choose one defeated giant to "hold" there, and it circles slowly at true scale against its dungeon's backdrop. It is the Bestiary's trophy room, built from one actor and one texture.
- **Rarity · budget:** Guaranteed once 10 pages are Sounded. Zero power.
- **Assets:** the giants' displays (§4); backdrops (idea 25); caustic frames 219766 / 219767 / 219794 (`R/boss-and-shore-assets.md:280`) [V present; `SetTexture` I]. **2D fallback:** the boss portrait over its backdrop.
- **Signal:** Bestiary state.

## 6. Signature moments

All of these are short and skippable, with no modal and no full screen (`R/blizzlike-ui.md:88`), and they never fire in combat or inside an instance (`D/gdd.md:240,286`).

1. **Coming home.** You leave Blackfathom. One summary line, built like the trip summary (K48), says: "Blackfathom Deeps: 3 water bosses (2 new). Abyssal Wake: 25 catches." Seconds later, a bubble rises in the Twilight Grotto, pops, and the boss you just killed uncoils behind the glass.
2. **The water remembers.** Your first cast in that water afterwards: a wave crosses the tank (kit 276992), and the first carrier glints on its catch toast.
3. **The line calls its master.** Your first matched Abyssal pair hatches, and Aku'mai's apparition arrives to circle them (idea 22).
4. **Gill fishes with you.** The tank's little angler casts when you cast (idea 17).
5. **The cheer.** A Rare lands while you're out fishing; back in the tank, Umbra flexes and the murlocs throw (idea 16).
6. **A veteran's welcome.** On an old account's first login, the Bestiary already holds the end boss of every dungeon the account has cleared, and the first apparition visits within the hour (idea 3).
7. **Leviathan pass.** The light goes down, and something 29 yards long slides past behind the backdrop (idea 31).
8. **Fished from the deep.** On the day Zul'Gurub returns, the fished-up boss fills the whole chamber (idea 32).

## 7. Where it attaches in the GDD

| GDD system | The Bestiary adds | No new… |
|---|---|---|
| Codex (§6.7; `D/gdd.md:464-473`) | the Depths tab; pages keyed by instanceID; ★ Sounded, ★★ Charted, ★★★ Legend; Legend trails run on K40 | window |
| Visitors (K30; `D/gdd.md:540`) | apparitions as a visitor class with weights (KB1), using the Visitors' Log and gifts as they are | income: they take existing rolls |
| The Lurker (K63; `D/gdd.md:542`) | incursions; Zin'aka's name | loss: nothing is ever harmed |
| Companions (K25, K59; `D/gdd.md:528-538`) | boss looks for existing roles | slot or job |
| Genetics (§6.5; trait 9; K14, K16, K17, K49) | marks as values of trait 9; the Wake; dressed chambers as mutation sites; twinmarks | trait or wire field |
| Chambers and habitat (K26, K62) | dressed-water flags, each a peer of an existing rule | chamber in v1.0 (the annexes are expansions) |
| Decor and Comfort (K36; `D/gdd.md:517-526`) | one relic set per page, priced in Comfort like any set | set bonus size |
| Trophy Wall (K61; `D/gdd.md:479`) | a Depths row; loot plaques shown for display, fished plaques counted | cap |
| Feats (formerly Tidemarks: `D/brief.md:121`; K39, K58) | about 12 Bestiary Feats, kept outside the power thresholds | power threshold |
| Keeper XP (K28, K38) | nothing of its own: kill XP follows the Keeper's Path draft's Wayfarer bank, which replaces K38 (`D/keepers-path.md:26,134`) | XP source |
| Talents (K56) | Lore's "visitor rolls +20 %" also lifts apparitions | talent |
| Orders (K29; `D/gdd.md:456`) | orders may name Depths waters the account has fished | cadence |
| Renderer (§7; K34) | each apparition is 1-3 actors in the one budget; 2D portrait fallbacks | budget |
| Ticker (`D/gdd.md:283`) | the sim still pauses in instances; catch detection and kill credit keep running (`R/instance-signals.md:218`) [I] | clock |
| Data model (§9) | one table (below), schema-bumped with a migration and test (`REPO/AGENTS.md`) | ledger without a cap |

```lua
bestiary = {                                      -- account-wide; keys are numbers, never names
  seen      = { [bossKey] = serverDay },           -- bossKey = the lowest encounter ID in the boss's set
  defeated  = { [bossKey] = { day = serverDay, kills = 0, retro = nil } },
  wakes     = { [pageKey] = catchesLeft },         -- pageKey = "i" .. instanceID (KB2)
  floors    = { [floorId] = n },                   -- KB4 trails, shown on hover only
  looks     = { [companionId] = bossKey },
  sightings = { [npcId] = serverDay },             -- open-world rares; capped like K44 ledgers
}
```

## 8. Power budget

**Rule: boss content widens roads and never raises a ceiling.** Every effect sits inside the ×4 cap (K42), the Wall's +10 % (K61) and the adjacent-XP limit (K38, or the Wayfarer bank that `D/keepers-path.md:26` proposes in its place). Every powered effect also has a road that needs no dungeon (`D/gdd.md:563`).

| Reward class | Examples | Maximum effect | Cap that holds it | The road with no dungeon |
|---|---|---|---|---|
| Cosmetic | spawnlings, apparition looks, backdrops, music, loot plaques, titles, twinmarks | none | — | — |
| Gift and purse | apparition gifts, incursion purses | K30's 20-100 Glimmer; K63's purse | apparitions replace rolls, so income doesn't change | ordinary visitors; the Lurker |
| Visit tides | Gloom, Tidesong, Rootbloom, Undertow | ×1.25 for some fish, or ×1.5 per mote, for one 60-second tide per visit (KB8) | K42 (Rootbloom pays per mote, like K37) | night fish in the Grotto; Shoaling; clicking in flight |
| Information | Dream Flicker | one trait revealed per visit | — | Study (K21); the ray seer (K59) |
| Bloodlines | marks; the Wake | +12 quality on a matched pair. The Wake raises only single-copy carriers, so wild pairs stay at 0.0036 % (KB2) | the same as Starlit (K14, K7's ×2.2) | Starlit |
| Legends | Depth Legends | a page aura of +10 % | K40, inside K42 | zone Legends |
| Sets and habitat | relic sets; dressed waters | +5 %; ×1.25 for night fish; no salinity penalty | K36, K62, inside K42 | theme sets; the Grotto; Water affinity |
| Keeper XP | boss kills | set by the Keeper's Path draft, which banks it weekly (`D/keepers-path.md:134-135,146`) | paid out only alongside catch XP (`D/keepers-path.md:26`) | fishing |
| Raids | conquests; Gahz'ranka | cosmetic plus one fished plaque | — | — |

- **One consistency fix to raise.** The GDD's Expeditions category counts "5 dungeon relic sets" toward the deed track's *power* thresholds (K58, `D/gdd.md:197`), and group content should not move power. The Keeper's Path draft already moves Expeditions Feats into its Wayfarer bank (`D/keepers-path.md:137`). If that draft is not adopted, this pitch suggests treating the deed as Bestiary Feats are treated (owner question Q3).

## 9. How fishing stays central

1. **Kills open doors; catches fill rooms.** No owned, powered thing comes from a kill.
2. **Every star above ★ needs casts.** ★★ needs 25 catches in the water, and ★★★ is a fish.
3. **The boss's bloodline rides only on caught fish**, and the Wake is spent only by catches.
4. **Dungeons add no Glimmer per hour.** Apparitions take visitor rolls the tank already makes, and kill XP waits in the Keeper's Path draft's Wayfarer bank, which pays out only as catches earn XP (`D/keepers-path.md:26`).
5. **Every powered road also exists without a dungeon**, at the same ceiling (§8).
6. **The tank celebrates fishing.** Spawnlings cheer catches, and Gill casts when you cast.
7. **Dungeon water becomes a destination for the rod.** The pitch gives a level-60 angler a reason to take a fishing pole into Blackfathom, never a reason to stop fishing.

## 10. Proposed constants and where it ships

| K | Constant | Value (provisional) |
|---|---|---|
| KB1 | Apparition weight | apparitions together take at most 1 visitor roll in 5, so ordinary visitors keep 80 %. Within that share, bosses split it evenly, with these adjustments: ×4 in a chamber showing the boss's set, a further ×3 after its line's first matched pair, ½ for open-sea rares. Leviathans: 1 roll in 200 while the chamber is dark, in Full 3D only. At most one apparition per chamber at a time |
| KB2 | The Wake | 25 catches per kill, banked up to 50 per page. During a Wake a catch's chance to carry **one** copy of the mark is ×10 (about 12 %), but a Wake catch never draws two copies. Wild matched pairs stay at Starlit's 0.0036 % (K49), so pairs still come from breeding |
| KB3 | Mark frequency in the wild | 0.006 per copy per page, as Starlit (K49) |
| KB4 | Tank-side floors | the rare trail: 5 Drowned City clears; blueprint decor: 10 kills; Lord Angler: sightings on 5 different server days. All shown on hover |
| KB5 | Kill rewards in currency | no Glimmer for any kill, and none for veteran's credit (as K70). Keeper XP for kills is the Keeper's Path draft's (`D/keepers-path.md:134`). If that draft is not adopted: 25 XP per first water-boss kill, inside K38 |
| KB6 | ★★ Charted | 25 catches in the page's water (or its entrance zone's water) plus every listed species |
| KB7 | Apparition size | longest side = 2× the chamber's largest resident, capped at 0.6 of the scene width; leviathans at true scale behind the backdrop |
| KB8 | Apparition stay and tide | an apparition stays 10 played minutes, not K30's 30-60, because a boss doesn't linger. Its tide plays once, for the first 60 played seconds; one-shot tides (Undertow's sweep, Cookie's feeding, Dream Flicker's reveal) fire once. Shell Ward's ward lasts the 10-minute stay |

**Rungs** (the GDD's ladder: `D/gdd.md:870-938`).
- **R7, Azeroth Feeds, already in v1.0.** The Bestiary spine replaces R7's planned dungeon relics. It ships:
  - the §3 detection stack, which replaces the dead "loot your target" fallback;
  - pages with bosses, apparitions, boss looks, relic sets, loot plaques and rare trails;
  - marks, the Wake and dressed waters through the **entrance-zone** path only, so the first Bestiary build already sends you fishing. Genetics (R5) and mutation (R6) already exist by then.

  Over R7's planned relics, this adds a Codex tab, visitor and look data rows, mark values in `Data/Genes`, and the summary line.
  - *Done when (client-verified):* one Blackfathom run captures `ENCOUNTER_END` for each water boss together with its ID set. On leaving, the summary line appears and Aku'mai's apparition visits. The Gelihast look can be slotted. A catch in the entrance zone spends one Wake catch. The capture holds the `bestiary` table.
- **R8.** Instance-water catches (after their probe and the owner's Q2), the base-rate marks inside instances, Depth Legends, and twinmarks.
  - *Done when (client-verified):* a catch inside Blackfathom water is captured with instanceID 48 and spends one catch of the Wake.
- **Expansions A and B** (the Shore, then the Abyssal Window) come after R8. Raid pages open when an aquatic raid boss exists.

## 11. Risks

| Risk | Mitigation |
|---|---|
| "Go crazy" against the lean rule (`D/brief.md:101-114`) | one tab, no currency, no timers; every idea is a content row in an existing system; cut ideas 23, 31, 34 and 36 first |
| Fishing inside instances is unobserved, and the species there are unknown (`R/instance-signals.md:15,161`; `R/instances-and-bosses.md:297`) | the entrance-zone fallback (idea 20); pages heal themselves from Observed catches; the probe in `R/instance-signals.md:263-271` |
| Which encounter ID set fires (Blackfathom, Sunken Temple, Gnomeregan) | key on whole sets; capture one run (`R/instance-signals.md:136-140`) |
| Retro reads are unprobed: secrecy, which row set is live, progress made before the Legacy track unlocked (`R/instance-signals.md:206,274`) | treat as a bonus; live kills always work |
| Raid IDs and raid secrecy are unknown (`R/instance-signals.md:14`) | raids are cosmetic and sealed until probed |
| Display conflicts and gaps: the Primeval Elemental, the Deathless Guardians, Min'loth's serpent; the boss → display links come from CMaNGOS (`R/instances-and-bosses.md:300`) | `/aquarium models` and screenshots before use (`R/boss-and-shore-assets.md:400-403`) |
| Scaling and cost: giants run 24-29 yd; whether the display scale is applied is unknown; one actor budget (K34) | bounding-box scaling; leviathans only in Full 3D; 2D portraits |
| Players who never run dungeons feel locked out | kill-only rewards are cosmetic, and every powered road exists without a dungeon (§8) |
| Toast spam after a 6-boss run | one summary line on leaving; arrivals queue one at a time |
| Trade dress and IP: My Aquarium's dungeon "ornaments" (`R/competitor-addons.md:98`); Blizzard lore | no "ornaments"; every water boss; living apparitions; names read at runtime or in our own words, with no lore text copied |
| Name clashes: "spawnling" sounds like breeding's "spawn" (`D/gdd.md:387-391`), and "echo" is taken by the R8 Wildborn echo (K45) | "apparition" instead of "echo"; "spawnling" is put to the owner in Q5 |
| Hotfix-delivered content isn't in DB2 (`R/boss-and-shore-assets.md:417`) | the unknown-ID logger; data rows, not code |
| Overlap with the Keeper's Path draft (`D/keepers-path.md`, uncommitted on 2026-12-01): kill XP, retro Feats, the Shore's deed | the Bestiary sets no XP of its own and defers to that draft; the line numbers cited from it may move |

## 12. Questions only the owner can answer

1. **Can a boss be an owned tank member?** (A, recommended) No. Boss bodies are visitors, companion looks and spectacle, and a boss enters your fish only as a bloodline mark. (B) Yes, as a new owned "Denizen" class with its own slots, which breaks GDD pillar 1 and adds a system.
2. **Do catches made inside an instance count?** (A, recommended) Yes, at catch time; the instance pause covers only care and production. (B) No, so "Depths water" means only the entrance zone's water. This is the open item in `R/instances-and-bosses.md:298`.
3. **Power from group content.** (A, recommended) Peer power only: marks equal Starlit, Legends equal zone Legends, sets give +5 %; kill-only rewards are cosmetic; and the Expeditions deed moves out of the power thresholds. (B) Cosmetic only, so marks would become cosmetic too.
4. **Raids.** (A, recommended) Conquest Feats plus sealed pages until a raid has a water boss. (B) Also give raids a non-aquatic trophy track.
5. **Names.** "Spawnling", or a plainer word such as "mini"? "Apparition", or "echo" with the R8 Wildborn echo renamed?
6. **When it ships.** (A, recommended) The spine in R7 in place of the planned relics, the fishing half in R8, the annexes later. (B) Everything after v1.0.
7. **Expansions.** Is the Abyssal Window its own annex, or a corner of the Shore?

## Sources

- **Owner decisions:** `D/brief.md:5-28,62-69,90-125`; `D/owner-forks.md:17-22,57-69,96-105,129-133`.
- **Build plan:** `D/gdd.md` (lines as cited). The parallel draft `D/keepers-path.md` (uncommitted on 2026-12-01) amends GDD §6.6.
- **Research:**
  - `R/instances-and-bosses.md`: roster, loot, fishable water, shore material.
  - `R/instance-signals.md`: signals, secrecy, retro credit, the probe plan.
  - `R/boss-and-shore-assets.md`: displays, sizes, animations, props, kits, art.
  - `R/insaniquarium-virtual-tank.md`: mechanics only.
  - `R/wow-progression-systems.md`, `R/competitor-addons.md`, `R/forever-fishing.md`, `R/blizzlike-ui.md`.
- **Client DB2, build 1.60.1.71139** (wago.tools CSV, `https://wago.tools/db2/<Table>/csv?build=1.60.1.71139`): DungeonEncounter, Achievement, CreatureDisplayInfo, Item, ItemSparse, SpellVisualKit, LoadingScreens, ManifestInterfaceData and CharTitles, at the alias paths above. Every 3+-digit ID in this pitch was matched against them or the research docs.
- **Code:** `REPO/AzerothAquarium/Data/Catalog.lua:16,26,40,176`.
