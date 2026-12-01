# Judge: fidelity and feasibility of the depths pitches

Date: 2026-12-01 · Status: judgement (input to the planned `depths-and-shores.md`, BR:114) · Lens: fidelity and feasibility

**How to read.**
- **Tags.** [V] VERIFIED: a 71139 DB2 row, Blizzard's Forever UI source or a primary line I re-read. [L] LEAD: a wiki, guide or addon data. [I] INFERRED: my reasoning. A cited research or pitch line keeps its own tag. Untagged sentences are this judge's verdicts.
- **Fatal** means it breaks an anchored owner decision, a client constraint or the IP rule. Conflicts with DEFAULT design (GDD K-values, `keepers-path.md`) are coherence issues. `ui-style.md` counts as an owner decision, because BR:99 makes it binding.
- **Idea names and numbers** are the pitches' own: bestiary 1-36, cosmetics C1-C36, expansions I-1 to A-3. Every mechanic below stays DEFAULT (unconfirmed) until the owner rules.

| Alias | Absolute path |
|---|---|
| B, C, X | /home/corey/projects/azeroth-aquarium/docs/design/depths/bestiary.md, /home/corey/projects/azeroth-aquarium/docs/design/depths/cosmetics.md, /home/corey/projects/azeroth-aquarium/docs/design/depths/expansions.md |
| GDD, OF, BR | /home/corey/projects/azeroth-aquarium/docs/design/gdd.md, /home/corey/projects/azeroth-aquarium/docs/design/owner-forks.md, /home/corey/projects/azeroth-aquarium/docs/design/brief.md |
| KP, UIS | /home/corey/projects/azeroth-aquarium/docs/design/keepers-path.md, /home/corey/projects/azeroth-aquarium/docs/design/ui-style.md |
| IS, IB, BSA | /home/corey/projects/azeroth-aquarium/docs/research/instance-signals.md, /home/corey/projects/azeroth-aquarium/docs/research/instances-and-bosses.md, /home/corey/projects/azeroth-aquarium/docs/research/boss-and-shore-assets.md |
| WA, CA | /home/corey/projects/azeroth-aquarium/docs/research/wow-assets.md, /home/corey/projects/azeroth-aquarium/docs/research/competitor-addons.md |
| DL | /home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/ (wago.tools CSVs, https://wago.tools/db2/<Table>/csv?build=1.60.1.71139) |
| PR | /home/corey/.cache/azeroth-aquarium-scratch/boss-and-shore-assets/out/presence.tsv (files served for 71139) |
| J | /home/corey/.cache/azeroth-aquarium-scratch/judge-fidelity-feasibility/ (`tools/check_ids.py`, output `out_ids.tsv`) |

## 0. Verdict

| Pitch | Score | Why |
|---|---|---|
| The Bestiary of the Deep | **8** | The tightest fit. Every reward lands in an existing system (B:28), the signal stack matches IS §9 (B:67-80), and only this pitch gives a schema (B:460-469) and defers XP to the Keeper's Path (B:35,453). Trim the per-boss tides, and keep relic sets for dungeons with no water boss |
| Relics, Rarities and Regalia | **7** | The best evidence ledger (C:493-510) and the best fishing tie: Bronze, Silver and Gold plaques (C11), and likenesses that wake on a catch (C16). It adds more presentation surfaces, gives no schema and cites the superseded K38 (C:423; KP:58) |
| Tides of Expansion | **5** | The only real Shore design, built on verified animations and props. Judged on what it proposes to build, R9-R10 (X:463), it still carries a banned camera move, a cap raise in R9 (X:467), a siren animation the model lacks, and several design conflicts (§2). The four later habitats are parked by its own Q7 A (X:533-535) |

- **No invented IDs found.** A 465-ID sample across the tables the pitches cite turned up none; every miss was my own table choice (§1).
- **IP and trade dress are clean.** Insaniquarium appears only as design citations (B:220; X:507). "Ornament", "pearl" and "bucket" appear only in comparisons or prop and item names (B:46; C:109; X:202,215) [V].
- **"Go crazy" against the lean rule.** The owner asked for everything thematic to bolster the tank (quoted at C:5) and also for few, deep systems (BR:104-108). Both hold if breadth arrives as data rows on existing surfaces (bosses, rares, relic pieces, liveries) and the Shore is the only new system.

## 1. What I verified

- `J/tools/check_ids.py` made 490 lookups of 465 distinct IDs and names against 18 tables of build 71139, written to `J/out_ids.tsv` [V]: 463 hit and 27 missed. The tables were DungeonEncounter, CreatureDisplayInfo, Item, ItemSparse, GameObjectDisplayInfo, ManifestInterfaceData, UiTextureAtlasElement, AreaTable, UiMap, Faction, ZoneMusic, SoundKit, SpellVisualKit, Achievement, CharTitles, LoadingScreens, Map and GameObjects. Its "line" column is a CSV record index, so every CSV line cited here comes from `grep -n` instead.
- **The 27 misses are my table choices, not pitch errors** [V]:
  - Props with no GameObjectDisplayInfo row are served for 71139 (201305, 200045 and 320486: PR:66,59,91), as C:499 discloses.
  - 112666 is a creature display (DL/CreatureDisplayInfo_71139.csv:10742; WA:330). 306867 is a SpellVisualEffectName model (WA:307).
  - 7963734, 7963741 and 8423398 are LoadingScreens MainImage rows (DL/LoadingScreens_71139.csv:55,58,54). Whether they draw is P7 (GDD:798), and the GDD's own backdrops share that gate (GDD:512).
  - ItemSparse has no names for 285094, 286646, 273137 or 274601, because Forever gear is hotfix-delivered (IB:36). All four resolve in Item (`J/out_ids.tsv:159-200`), which matches the pitches' LEAD tags on the names.
  - 1781896 is a music file (WA:460). Maps 2981 and 3052 are absent, as IS:147 says. Object 654150 is probably a server-side spawn [I], a LEAD from /home/corey/projects/azeroth-aquarium/docs/research/forever-fishing.md:136.
- **Spot checks of cited lines held** [V]:
  - NPC 7271 is Zum'rah while display 7271 is Gahz'rilla's hydra (IB:337,121), as B:14 warns.
  - ZoneMusic 3533 plays kit 352864 (DL/ZoneMusic_71139.csv:118).
  - Faction 749 is the Hydraxian Waterlords (/home/corey/.cache/azeroth-aquarium-scratch/tides-of-expansion/dl/Faction_71139.csv:161).
  - `GetAreaInfo` and `IsSubmerged` exist in 71139's API docs (/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/MapDocumentation.lua:34; UnitDocumentation.lua:450 in the same folder).
- **Tag drift.** B:74 and X:356 call `CHAT_MSG_LOOT` "plain inside instances" [V], but IS:162 says the probe did not record its split by situation. The event has no lockdown flag [V], but that it reads plainly inside an instance is only [I]. So every loot-receipt idea (rare trails, Spoils, blueprints, Gill) waits on the dungeon run's loot capture (IS:242). C:62 tags this correctly.

## 2. Lens scorecard

| Lens | Bestiary | Cosmetics | Expansions |
|---|---|---|---|
| Lore | Bosses keep their roles; Drowned City links stay [L] (B:15); names read at runtime, never keys (B:125) | Bosses keep their roles; weak fits are named honestly (C:142); its Jinyu camp props are out of era, but served (BSA:259) | Tortolla [L] (X:77) and the Hydraxians [V] (X:288) are sourced; "Wellspring is Hyjal" is flagged [I] (X:266) |
| Owner decisions | Water-only relics (B:117,316) narrow OF:66-67; Cookie's premium gift (B:176-177) skips the pantry's keys (OF:110-114) | Water-only pieces narrow OF:66-67 (C:107,118) | Camera pan (X:127) against UIS:443; Focus 3D keeps settlers and likenesses (X:130) against OF:119 |
| Passive signals | Matches IS §9; loot tag drift (B:74) | The most accurate table (C:54-69). The party seal needs partymates' names, untested inside (C:352), and a HELLO sent before entering (GDD:587,597) | Comparing subzone text to `GetAreaInfo` is locale-safe and keyed by area ID (X:270), so it is not the subzone-text sign GDD:79 rejected. It still needs P28 and handling for stale zone text (IS:94) |
| Asset IDs | All resolve; ID types labelled (B:14) | All resolve; full ledger (C:493-510) | All resolve. Music file 1781896 (X:320) needs `PlaySoundFile`, which GDD:515 bans; use the pirate music kit 362851 (WA:453) instead |
| Render (K34) | 1 actor per visit, at most 0.6 scene width (B:509); Harpoon takes 3 (B:198). "Behind the backdrop" (B:183,376) has no layer: the backdrop is a 2D texture (GDD:512) [I] | 1 likeness per chamber, a portrait under Focus 3D (C:219). A 5-piece Reliquary is 5 decor actors (GDD:517) [I] | A busy beach needs P23 (X:477). A pan would draw two scenes [I] |
| SavedVariables | A numeric-key table with capped sightings (B:460-469), about 3 KB [I] | No schema: plaques, Spoils, placements and seal names are unbudgeted | No Shore schema. Q1 B adds a record type and a wire bump (X:163) |
| Scope (AI, solo) | The R7 spine plus R8 (B:512-522); about 10 bespoke tide behaviours are the main cost | A cut line of 8 for R7 (C:437); many R8 surfaces | R9-R10 is a new scene plus five sub-systems; R11-R15 are parked (X:463) |
| GDD coherence | Defers XP to the Wayfarer bank (B:453; KP:26); flags the Expeditions deed (B:487) | Keeps the Expeditions deed in power (C:281); the Shore opens by postcard (C:371), against the level-35 deed (KP:320) | Keeps K65 (X:28). Clashes: the cap (X:88; KP:313,377-380), the Shore gate (X:105; KP:320), Trophy power (X:336), kin crosses (X:268; GDD:400), stale K27 and K38 (X:94,457) |

## 3. The Bestiary of the Deep: 8/10

**Best 10.**
1. **The Bestiary: the Codex's Depths chapter** (1), with **Sightings** (2). Its keys can't collide with zone pages (B:80) [I], and `ENCOUNTER_START` was plain 26 of 26 times (IS:107) [V].
2. **Apparitions** (5). A visit replaces a visitor roll, so income is unchanged (B:149). It has a portrait fallback (B:150).
3. **Spawnlings** (15). Blizzard's precedent is the Baby Shark at display scale 0.2 (BSA:189,194) [V]. Slots and jobs are unchanged.
4. **Relic sets, one per page, keyed by encounter set** (25). It keys on whole ID sets (IS:13).
5. **Veteran's credit** (3). It reads account-flagged Legacy criteria (IS:196) [V data, I behaviour] and pays no Glimmer windfall.
6. **The Mark of the Deep** (19). The marks fit trait 9's 4-bit copies with no wire change (GDD:155,377).
7. **Rare trails** (18). Real drops get a deterministic floor, shown on hover only (BR:124).
8. **The Depths row of the Trophy Wall** (26). Kill and loot plaques are for show; fished plaques count (B:326).
9. **Angler's spoils** (27). These are Forever's own fishing blueprints dropped by bosses (IB:198-200) [V names, L sources].
10. **Gill fishes when you fish** (17). FishingCast 133 and FishingLoop 134 are in the model (BSA:225) [V]. Playback in a ModelScene is unprobed (BSA:242).

**Cut or defer.**
- **Twinmarked fish** (23): cut. It is a layer that pays nothing (lean: BR:108).
- **Harpoon of Command** (12): cut. It spends 3 actors on a parade (B:198); fold it into entry 17 of §6.
- **Abyssal Gloom, Undertow, Tidesong, Cookie's Feast, Shell Ward, Rootbloom and Dream Flicker** (6-9, 13-14): fold into one behaviour driven by each model's own animations, with no economy effect. Seven bespoke effects are seven code paths and tests.
- **Leviathan shadows** (31) and the "pass behind the backdrop" fallback of **Incursions** (10): defer behind P3, plus a scene layer that can sit in front of the backdrop (GDD:512,794).
- **Expansion B, the Abyssal Window** (36): park it. B:550 already asks whether it is its own annex or a corner of the Shore; a likeness slot in an existing chamber would cost no new surface.
- **Guild Bestiary** (34): defer behind P8 and P20 (GDD:799,811).
- **The Wake** (20): keep, but retune. At ×10 a carrier comes about every 8 catches, against Starlit's 1 in 83 (B:504; GDD:188) [I], which is group content buying a much shorter road to Legendary. Use ×3 at most, or drop it once marks have home-water frequencies.
- **Dressed waters** (21): keep only the mutation site, which K17 needs (GDD:156). Drop the extra habitat flags, which duplicate Water affinity and the Grotto.
- **Also keep:** Lore seals (4) as quest-relic rows (GDD:558), with retroactive credit behind P22 (GDD:813). Incursions (10) as an opt-in Lurker variant that replaces a visitor roll (B:183; GDD:202). The line calls its master (22) as a zero-power beat in §6 Tier B. Ideas 11, 16, 24, 28-30, 32-33 and 35 are merged in §6.

**Fatal flaws.** Two decision breaks and one style friction, each fixed by a one-line edit; nothing structural.
- **Narrows an owner decision** (OF:66-67: dungeon clears unlock decor, visitors and themes). The spine "replaces R7's planned dungeon relics" (B:513), and pages and sets exist only for instances with a water boss (B:117,316). So 18 of Forever's 28 dungeon maps would unlock nothing (IB:7; B:120) [I]. Fix: keep K65's set for every first clear (GDD:204), and add the water content on top.
- **Breaks the letter of the pantry decision** (OF:110-114). Cookie's gift is a premium serving (B:176-177), even for an account without the Cooking key. Fix: gift basic food, a decor piece, or premium food only at a tier the account has opened.
- **Friction with the binding style guide** (UIS:446, no music stings). Tidesong switches the music for a visit (B:169). Fix: no music change.

## 4. Relics, Rarities and Regalia: 7/10

**Best 10.**
1. **The Hall of Depths: boss plaques that fishing turns gold** (C11). The kill earns Bronze, a home-water catch Silver, and a Lunker or Legend there Gold. Plaques sit outside K61 (C:194). It runs on the verified home-waters table (C:71-82) [V].
2. **Likenesses: bosses as small, living tank members** (C15). This is the most literal "tank member" that still keeps Pillar 1 (GDD:87). It costs 1 actor, with a portrait under Focus 3D (C:219).
3. **Awakening** (C16). A likeness wakes on its home page's first catch (C:230), so it needs no new signal.
4. **Reliquaries: one relic per water boss** (C1), with the pieces in C2-C4. Every GameObjectDisplayInfo row checks out (`J/out_ids.tsv:402-467`) [V].
5. **Homecoming: relics earned before install** (C29). It uses the heirloom tag, and grants are keyed by encounter set so a later live kill never grants twice (IS:213).
6. **Rank rings for the wild** (C12). The atlases exist (`J/out_ids.tsv:468-490`) [V], and it ships in R2-R4 with no dungeon at all.
7. **Spoils: the boss loot you really looted** (C24). It reads the itemID from your own receipt, and the addon rolls nothing (C:308).
8. **Vistas: loading-screen backdrops** (C7). The rows exist (DL/LoadingScreens_71139.csv:8-61) [V]; drawing them is P7.
9. **The Relic banner** (C10). Forever loads BossBanner (BSA:345) [V], and C shows one banner per run (C:187).
10. **Relic marks** (C28). A mark mutates in a chamber dressed with its Reliquary or with its home page's ★★ decor, so a pure angler can breed every mark (C:333).

**Cut or defer.**
- **Shared Depths: the party seal** (C32): cut. It stores other players' names, needs a HELLO sent before entering (GDD:587,597), and partymates' names are untested inside (C:352).
- **Boss families** (C23): cut. It is a fourth collection layer (BR:108).
- **Relic flourishes** (C9): keep only kit 2896 for likenesses. Each kit is an actor (C:183).
- **Fathomlight** (C8): fold into the GDD's per-chamber light layer (GDD:514), behind P3.
- **Guests from your Collections** (C19): defer behind the pet-journal probe (C:476).
- **The Standard** (C30) and **Depth derbies** (C33): defer. They are a vanity wire field and a reskinned derby.
- **Emblems** (C13) and **Relic cards on painted reef art** (C14): R8 polish behind P7. The art is Listed only, so whether it renders is [I] (BSA:336).
- **Duplicates**, merged in §6: C17 into liveries, C18 into sightings, C20 into Zin'aka, C26 into Gahz'ranka, C27 into Depth pages, C36 into Gill. The C34 opener moves to the level-35 deed (KP:320).
- **Also keep:** The boss's court (C6) as visitor rows weighted by a placed Reliquary (GDD:540), with no fish bodies (C:162). Your real titles as regalia (C22): the Master Angler plaque behind the title probe (C:475), with the Bloodsail trim deferred. The Angler's Camp (C25), merged with bestiary 27's blueprint decor. C5, C21, C31 and C35 are merged in §6.

**Fatal flaws.** One partial decision break, fixed by a one-line edit; nothing structural.
- **Partly narrows OF:66-67.** One piece per water boss replaces K65's set (C:107), and non-water bosses "give nothing" (C:118). Dry dungeons keep only a vista, since C7 is granted on first entry to any instance (C:167). Fix: keep K65 for every clear, and add the pieces on top.

## 5. Tides of Expansion: 5/10 (judged on R9-R10)

**Best 10.**
1. **The Shore** (I-1). It is the owner's amphibious annex (C:5), with one scene rendered at a time (X:128).
2. **Angler's tide** (I-2). It is driven by the plain Fishing cast (GDD:185; X:136).
3. **Settlers called by catches** (I-5), with **Places, not chores** (I-6). Catches on home pages call them, and a settler with no place visits instead, so nothing is lost (X:181).
4. **Gills and lungs** (I-10), with **The walking Deviate** (I-11). Tidal is a new value in locus 12 (GDD:155,380). Fish bodies have Walk but no Swim (BSA:241) [V].
5. **King tide** (I-3). It is a cosmetic surge on Lunkers and Legends, which pity already guarantees (GDD:154).
6. **Gilgoblin angler** (I-14). The FishingCast and FishingLoop animations exist (BSA:225) [V]; playback needs P25.
7. **Shore likenesses and styles** (I-19). Crocolisks bask with Sleep 100 and naga rise with Emerge 224 (BSA:221-222) [V].
8. **The murloc village** (I-12). It grows with page stars and names its stand-ins, since no murloc hut model exists (BSA:265-270).
9. **Siren nights** (I-15). They are visitors gated by a relic, at night (`IsDayTime`: GDD:504). But the siren model has no Emerge (BSA:223); only the naga male does (BSA:222), so I-15 and X:427 must have sirens swim up instead.
10. **Dungeon waters** (II-4). Its Observed-only rule (X:248) is the right answer to unknown species (IB:297).

**Cut or defer.**
- **The pan through the glass** (§3.1; X:127): cut. UIS:443 bans camera moves; a tab switch is enough.
- **The cap breaks** (A-3), with R9's "cap 60 with its rank and tier" (X:467) and the cap table (X:83-97): cut from R9. It clashes with KP's cap of 50 and its no-power Bounty (KP:313,377-380), uses the superseded K27 (X:94), and risks "inflated numbers" (BR:110).
- **Crab diggers** (I-7) and the gulls' motes (I-16): cut. New motes contradict "settlers never shed Glimmer" (X:458); existing motes duplicate the gleaner (GDD:533).
- **Companions' beach** crews (I-13, X8) and the **Frog chorus** (I-9, X7): cut. They are new multipliers (BR:108).
- **Pre-patch** (I-21): cut. It is a teaser with no play.
- **Shore plaques** (I-20) inside K61: make them display-only, as B:326 and C:194 do.
- **The Moonwell as the only home of kin crosses** (X:268): cut. It moves an approved R8 feature (GDD:400,934) behind expansion III.
- **Pets you already own** (I-22) behind P32, and **Hatch run** (I-8): defer.
- **II-1 to V-4**: parked behind R10's exit by its own Q7 A (X:533-535). Four can return early as plain reputation, quest and raid rows (GDD:558-560): **Hydraxian emissary** (IV-4), **Pirate cove** (V-4), **The broken basket** (III-4) and **Raid crowns** (III-5). Duplicates arrive anyway: the bosses of **Deep likenesses** (II-7) and **Bound elementals** (IV-3) come through §6 entry 4, with II-6 in entry 9, V-3 in entry 10 and II-9 in entry 11. **The deep stirs** (II-5) waits with entry 15. The rest stay parked: II-1 to II-3, II-8, III-1 to III-3, IV-1, IV-2, IV-5, V-1 and V-2.
- **Also keep:** Darkclaw on the sand (I-4), already a resident that walks the floor (GDD:667). Shore decor sets (I-18) as K36 set rows, with the Powderfuse set keyed to that reputation (X:215). Boss reveal (A-2) merges into §6 entry 4. Moulted shells (I-17) is deferred: makrura shell models do carry Walk (BSA:253), but it adds code for one prop.

**Fatal flaws.** One style break, fixed by deleting it; one fallback friction; the rest are coherence conflicts.
- **Breaks the binding style guide** (BR:90-99) with the camera pan. UIS §5 "Motion and feedback" lists camera moves under Never (UIS:406,443) and gives windows no show animation (UIS:413). Applying that to a tab pan is my reading [I], and the pan would also draw two scenes at once [I]. Fix: cut the pan.
- **Friction with the decided fallback** (OF:119: showcase fish stay 3D). Focus 3D on the Shore keeps the newest settler and likenesses (X:130). Fix: tide-pool fish first, with bosses and settlers as portraits.
- **Coherence fixes, not fatal:** the Trophy power (X:336,389), kin crosses (X:268), `PlaySoundFile` (X:320; GDD:515), the Shore gate (X:105), stale K27 and K38 (X:94,457), and the sirens' missing Emerge (BSA:223).

## 6. The combined addendum, in priority order

Each entry names the winning version, its one term and its gate. Everything is DEFAULT.

**Tier A: ships with the one probed dungeon run (IS:228-274), inside R7's gates (GDD:927)**
1. **Detection and keying** (B §3; C S1-S7; X §8). Read the instanceID, credit `ENCOUNTER_END` with success 1 behind `issecretvalue`, key on whole ID sets, and show toasts only out of the instance and combat (B:80). Drop the loot-your-target fallback (GDD:559; IS:156).
2. **A relic set for every clear, pieces for water bosses.** Keep K65 as X:28 does, and add C1-C4's pieces with B25's keying. This repairs the OF:66-67 narrowing. Terms: "Reliquary" for water instances, "relic set" for the rest.
3. **The Depths chapter** (B1, B2, and C's home waters, C:71-82). Pages are keyed by instance. ★ means every water boss defeated. ★★ means catches on the home page, until owner Q1 rules on catches inside instances.
4. **Likenesses with one homecoming** (C15 + B5 + C10). One permanent boss per chamber on view, never a resident, costing 1 actor, with a portrait under Focus 3D (OF:116-120). It first arrives in B5's bubble at the first visitor roll after you leave (B:148), with C10's banner. Unplaced bosses can visit through the existing visitor weights (GDD:540). Term: "likeness". Gate: P3 and P4 per display (BSA:400-403). Hold the Primeval Elemental and Min'loth (BSA:137,157).
5. **Awakening** (C16), with no new signal.
6. **The Hall of Depths** (C11 + B26 + C24 + B27, with B18's floors). The kill earns Bronze, a home-water catch Silver, and a Lunker or Legend there Gold. Kill and loot plaques are for show; fished plaques count in K61 (GDD:200). Floors show on hover (BR:124). Gate: a loot receipt captured inside an instance (IS:242).
7. **Liveries** (B15 = C17 = X's styles). Boss bodies for the existing companions, cosmetic only; the table is B:225-231 plus C:235-239. Term: "livery", because "spawnling" clashes with breeding (B:538) (owner Q4).
8. **Veteran's credit** (B3 + C29's heirloom tag). Read Legacy criteria (account-wide) and statistics (per character). It pays no Glimmer (K70: GDD:209), and its XP goes to KP's retroactive credit (KP:103). Gate: the run's login reads (IS:257-261).
9. **Zin'aka names the Lurker** (B11 = C20 = II-6). One Drowned City clear, keyed on 3479, reusing display 143835 (GDD:542).
10. **Open-water sightings** (B29 + B30 = C18 = V-3). `UnitCreatureID` on the target is plain outdoors (IS:71) [V]. Sighted rares visit at half weight (B:503), and giants stay portraits (C:253).
11. **Raids sealed, Gahz'ranka dormant** (B32-33 + C5 + C26). An Onyxia conquest Feat and vista 131863 (DL/LoadingScreens_71139.csv:8). The new raids wait for their IDs (IS:147). Gahz'ranka is one sealed line until Zul'Gurub opens (IB:167-168).
12. **Feats of the Depths** (B28 + C21). One category in the single Feats list (BR:121). XP follows KP:137, which also settles B:487's Expeditions point.
13. **Regalia presentation** (C §3, C12, C7). Blizzard quality frames and sound kits (C:88-98). Rank rings ship in R2-R4; vistas wait on P7.

**Tier B: gated by a probe (R8)**

14. **Boss marks** (B19 + B21's mutation site + C28's rule). They are values of trait 9 (GDD:377), and mutate in a Reliquary chamber or by home-page ★★ decor (C:333). The Wake runs at ×3 at most, or is dropped. Gate: P5 for the glints (GDD:796).
15. **Depth pages and Depth Legends** (C27 + II-4's Observed-only rule + B24). Gate: a fishing window inside an instance (IS:263) and owner Q1 (IB:298).
16. **Gill and the cheer** (B17 + B18 + C36, and B16). Unlocked by a drop or by the five-clear floor. Gate: animation playback (BSA:242).
17. **Boss behaviour from each model's own animations**, folding B6-B14. Turtles shelter fry (B:204), murlocs throw, and naga and the kelp elemental emerge (BSA:217,222,228) [V]. It has no effect on the economy.
18. **Social** (B34 + C31). VISIT carries the showcase likeness, and FEED posts a first kill. Gate: P8 and P20.

**Tier C: the Shore, one expansion after v1.0, at the level-35 deed (KP:320; B:409)**

19. **The Shore** (I-1 + C34's props). A tab with its own scene and no camera move. Focus 3D keeps fish first and shows portraits for the rest. Gate: P23 (X:477).
20. **Tides** (I-2 + I-3). High tide while you fish, and a king tide on Lunkers and Legends. Cosmetic.
21. **Settlers and places** (I-5 + I-6). Called by catches on their home pages, never owned (X:512), with no motes.
22. **Gills and lungs** (I-10 + I-11, plus the Seafoam mark from A-1 only).
23. **Amphibious lads ashore** (B35 + I-19, I-15, I-12, I-14 + C35). Saltspine basks, naga Emerge and sirens swim up at night, the gilgoblin sits on the dock, the murloc village uses stand-ins, and shore relics are display-only.

**Parked:** expansions II-V (X:533-535), the Abyssal Window (B36) and the leviathans (B31) behind P3.

## 7. Owner questions that block the addendum

1. **Do catches made inside an instance count?** (B:545; C:461; X:515-516; IB:298). This blocks entries 15 and 14's marks from instance water.
2. **May a likeness live permanently in a chamber without being a resident?** (C:460; B:544's option A is compatible). This blocks entry 4.
3. **Do dungeons with no water boss keep K65's set?** I recommend yes, under OF:66-67. This blocks entry 2.
4. **Names:** likeness, livery and Reliquary (B:548).
5. **The Shore:** its gate (KP:364 against X:105 against C:371) and unowned settlers (X:512).
6. **Tuning:** the Wake's multiplier (B:504), and the +5 % for a complete Reliquary (C:462).

## 8. What I could not confirm

- Which encounter ID set fires in Blackfathom, Sunken Temple and Gnomeregan, and what a raid's `ENCOUNTER_END` carries (IS:136-147).
- Loot receipts and fishing windows inside an instance (IS:161-162). The species in dungeon water (IB:297).
- Whether a display's own scale applies, and whether animations play in a ModelScene (BSA:200,242).
- The Primeval Elemental's display conflict and Min'loth's serpent form (BSA:137,157).
- Whether loading screens and Listed art draw through `SetTexture` (BSA:336; GDD:798).
- Whether any actor can draw behind the backdrop texture. No source covers it [I].
- Legacy criteria and `GetStatistic` returns and secrecy (IS:185,207).
- Gill's, Umbra's and Zin'aka's NPC IDs and loot names [L] (IB:139-141,205). The Fishing Hut's source rests on one report (IB:199).
- Forever's pet journal contents, and how "Master Angler" is earned (C:487).

## Sources

- **Pitches:** B, C and X at the lines cited.
- **Owner decisions:** OF and BR. **Design:** GDD; KP (DEFAULT addendum); UIS (binding: BR:99).
- **Research:** IS, IB, BSA, WA, CA and /home/corey/projects/azeroth-aquarium/docs/research/forever-fishing.md.
- **Client DB2, build 1.60.1.71139:** wago.tools CSVs (https://wago.tools/db2/<Table>/csv?build=1.60.1.71139) at DL, plus the copies under /home/corey/.cache/azeroth-aquarium-scratch/instance-signals/db2/, /home/corey/.cache/azeroth-aquarium-scratch/boss-and-shore-assets/dl/, /home/corey/.cache/azeroth-aquarium-scratch/cosmetics/dl/ and /home/corey/.cache/azeroth-aquarium-scratch/tides-of-expansion/dl/. My checks are in J.
- **Blizzard Forever UI source** (Gethe/wow-ui-source, branch `forever`, 71139): /home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever.
