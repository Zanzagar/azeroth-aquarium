# Depths and Shores: dungeons, raids, bosses and tank expansions

Date: 2026-12-01 · Status: draft addendum to gdd.md for owner review

## How to read

- **What this is.** The owner asked, verbatim: "Do dungeons and raids tie into the progression system as well? I am wondering about, say, aquatic bosses and their role as tank members, pets, etc, rare cosmetics. Go CRAZY with this idea I want everything thematic to be able to bolster the tank idea. We can even think about later "Expansions" where there is an adjacent shore to the tank for amphibious lads". This addendum answers it. It amends GDD §6.7 (Codex), §6.8 (visitors, companions, decor), §6.9 (the dungeon row) and §14 (the ladder), and sits beside the Keeper's Path draft (KP), whose XP rules it follows. It was written for the consolidation pass that `brief.md#decided-lean-progression-2026-12-01` names.
- **Status of every line.** An owner decision is cited by its anchor. Everything else is **DEFAULT (unconfirmed)**, so no `Decided:` trailer may point at it (`D/README.md:8-9`). Every number is provisional. Where a good idea would bend an owner decision, it is a fork, not a default.
- **Tags.** **[V]** VERIFIED: a wago.tools DB2 row for build 1.60.1.71139, Blizzard's Forever UI source, or a primary code line re-read. **[L]** LEAD: addon data (DBM, Curator, AtlasLoot, QuestieDB, OneCast), wikis, guides, forum reports. **[I]** INFERRED. A cited research or pitch line keeps its own tag. Untagged sentences are this addendum's design.
- **Signal facts** come from ForeverAPI's probe of build 70862, in party instances only (SIG:32). They are [V] for that probe, never "client-verified" for us, and no raid has been probed (SIG:14).
- **IDs are labelled by type** (NPC, display, encounter, item, fileID, kit, Map, area, uiMap), because the spaces collide: display 4829 is a sea turtle, NPC 4829 is Aku'mai (IB:145; B:14). Encounter, display, item, file and kit rows are [V]. NPC IDs and every boss → display link are [L] (BSA:7; IB:29-37). Forever gear missing from ItemSparse has a [V] Item row and an [L] name (IB:36). A missing ID reads "ID TBD from <source>".
- **Shipped strings.** Boss names are read at run time from `encounterName` (or `GetInstanceLockTimeRemainingEncounter`) and cached for display only, never as keys (SIG:107,219). Everything else is in our own words. No lore name becomes a label or a title, and no Insaniquarium name or art is used (AG:39-41; JF:153).
- **New codes.** Constants K71-K93 (§6); `keepers-path.md` owns K101-K115 (KP:313). Probes P23-P32 (§7.2) continue GDD's P1-P22 (GDD:786-813) and **supersede the different P23-P33 that the Shore pitch used** (X:477-487). Pitch ideas keep their own numbers: bestiary B1-B36, cosmetics C1-C36, expansions X I-1 to A-3.
- **Citations** are `ALIAS:line`. Every DB2 alias is a wago.tools export, `https://wago.tools/db2/<Table>/csv?build=1.60.1.71139`, fetched by the research topics on 2026-12-01. I re-checked every encounter, display, item, file, kit, atlas, area, uiMap, title, achievement and faction ID cited here with `/home/corey/.cache/azeroth-aquarium-scratch/depths-and-shores/tools/idcheck.py` [V]; its line numbers are physical CSV lines (`grep -n` style).

| Alias | Absolute path |
|---|---|
| GDD · KP · UIS | `/home/corey/projects/azeroth-aquarium/docs/design/gdd.md` · `.../docs/design/keepers-path.md` · `.../docs/design/ui-style.md` (binding: `brief.md#decided-blizzlike-ui-2026-12-01`) |
| OF · BR · D/ | `/home/corey/projects/azeroth-aquarium/docs/design/owner-forks.md` · `.../docs/design/brief.md` · `.../docs/design/` |
| B · C · X | `/home/corey/projects/azeroth-aquarium/docs/design/depths/bestiary.md` · `.../depths/cosmetics.md` · `.../depths/expansions.md` (the three pitches) |
| JF · JV | `/home/corey/projects/azeroth-aquarium/docs/design/depths/judge-fun.md` · `.../depths/judge-fidelity-feasibility.md` (the verdicts) |
| IB · SIG · BSA | `/home/corey/projects/azeroth-aquarium/docs/research/instances-and-bosses.md` · `.../research/instance-signals.md` · `.../research/boss-and-shore-assets.md` |
| FF · WA · CA · AG | `/home/corey/projects/azeroth-aquarium/docs/research/forever-fishing.md` · `.../research/wow-assets.md` · `.../research/competitor-addons.md` · `/home/corey/projects/azeroth-aquarium/AGENTS.md` |
| DE · MAP · ACH | `/home/corey/.cache/azeroth-aquarium-scratch/instance-signals/db2/DungeonEncounter.csv` · `.../Map.csv` · `.../Achievement.csv` |
| CDI · ISP · IT · LS · GODI | `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/CreatureDisplayInfo_71139.csv` · `ItemSparse_71139.csv` · `Item_71139.csv` · `LoadingScreens_71139.csv` · `GameObjectDisplayInfo_71139.csv` (FileDataID column) |
| ATL · MID · ZM | `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/UiTextureAtlasElement_71139.csv` · `ManifestInterfaceData_71139.csv` · `ZoneMusic_71139.csv` |
| SVK · AT · CT · SK | `/home/corey/.cache/azeroth-aquarium-scratch/boss-and-shore-assets/dl/SpellVisualKit_71139.csv` · `AreaTable_71139.csv` · `CharTitles_71139.csv` · `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/SoundKit_71139.csv` |
| UM · FAC · PR | `/home/corey/.cache/azeroth-aquarium-scratch/cosmetics/dl/UiMap_71139.csv` · `/home/corey/.cache/azeroth-aquarium-scratch/tides-of-expansion/dl/Faction_71139.csv` · `/home/corey/.cache/azeroth-aquarium-scratch/boss-and-shore-assets/out/presence.tsv` (files served for 71139) |
| UIDOC | `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/` (Blizzard's Forever API docs, 71139) |

## Summary

- **Yes: dungeons and raids feed the tank, and fishing crowns everything they give.** The rule is **kills open doors, catches fill rooms** (B:9). A kill unlocks a boss's look, its visit, its relic and a page; casts earn everything that has power, and every trophy's top tier.
- **Bosses become tank members four ways, and none is an owned fish.** A **likeness** is the boss itself at tank size, alive in one chamber. An **apparition** is a likeness you have not placed, visiting through the visitor roll. A **livery** is a boss body worn by a companion you already run. A **bloodline mark** is the boss's trace, carried only by fish you catch or breed (§2.1, §2.7).
- **The water remembers.** A new likeness arrives dormant and stone-grey, and wakes on your first catch in its home water (C:230). Each kill banks a **Wake**: the next 25 catches in that water are three times as likely to carry the boss's mark (§2.7).
- **One ladder, two views.** Each water instance gets a **Depths** page in the Codex. Its three stars are also the frames of the boss plaques in the **Hall of Depths**: Bronze for the kill, Silver for catches in its water, Gold for a Lunker or a Depth Legend there (§2.3, §2.5).
- **Every clear still pays.** Each first clear of any dungeon keeps its K65 relic set (GDD:204). A dungeon with water bosses turns that set into a **Reliquary**: one piece per boss on its Depths page, with a likeness as centrepiece (§2.4).
- **Rare cosmetics with honest odds.** Loading-screen vistas, boss rings, a relic banner, emblems, Fathomlight, the Spoils shelf and the Angler's Camp. Real drops get kill-count floors shown on hover (`brief.md#decided-lean-ups-2026-12-01`).
- **Lean.** No currency, meter, window, timer, daily or cooldown. The Depths are one Codex chapter plus data rows on surfaces the GDD already has; the Shore is the only new system.
- **The Shore** opens with the Keeper's level-35 deed (KP:209), one expansion after v1.0. The tide comes in while you fish, a Lunker sends a king tide up the beach, your catches call crabs, turtles, frogs and crocolisks to the places you build, fish with lungs walk the flats, and amphibious bosses come ashore (§3).
- **Four more expansions are parked**, one habitat each: Fathoms, Wellspring, Stormtide and Beyond the Breakers (§4).
- **Ten forks** close the document. The biggest: may a boss live in a chamber without being a resident, and do catches made inside an instance count?

## 1. Vision: the water remembers its masters

**How the Depths bolster the tank.** Forever already ties dungeons to fishing: Gelihast drops the Fishing Rack blueprint, Jammal'an reportedly drops the Fishing Hut, and Gahz'ranka is a boss you fish up (IB:13-14) [V names; L sources]. This addendum makes that tie the spine of everything a dungeon gives.

1. **A kill brings the boss home.** The account's first kill of a water boss sends its likeness to the tank in one short homecoming beat, the next time you open the window outside the instance and out of combat.
2. **Your rod wakes it.** The likeness stays stone until you catch a fish in its home water, the zone page around the instance's entrance.
3. **The boss's water becomes a destination.** Its page's Silver and Gold, its mark, its Wake, its Depth Legend and its Lunkers all come from casts.
4. **The tank celebrates your fishing.** Boss liveries cheer Rare-or-better catches, Gill casts when you cast, and the Shore's tide follows your line.
5. **Collections read like WoW's.** Reliquaries per instance, a Hall of Depths, Feats with titles, vistas and boss rings, all in Blizzard's own art (UIS:5).

**How fishing stays central** (`owner-forks.md#decided-beyond-fishing-2026-12-01`: other activities feed the tank and are never required).
1. **No owned, powered thing comes from a kill.** Kill-only rewards are cosmetic; powered rows (marks, Legends, sets) each have a road with no dungeon at the same ceiling (GDD:563).
2. **Every star above ★, every Silver and Gold, and every awakening needs a cast.**
3. **Dungeons add no Glimmer an hour.** Kills pay no Glimmer (K83), apparitions replace visitor rolls rather than adding them (K73), and kill XP waits in KP's Wayfarer bank, which pays out only as catches earn XP (KP:26,134-135).
4. **Marks ride only on caught or bred fish**, and the Wake is spent only by catches.
5. **A pure angler can finish everything that has power**, and can earn a Gold-framed plaque for a boss they have never fought: it shows the boss's silhouette until the kill fills in the portrait (§2.5).

**What the Depths never do.** Add a currency, a meter, a timer, a daily, a cooldown or a pop-up (`brief.md#decided-lean-progression-2026-12-01`); make a dungeon or raid required; give a raid power; make a boss an owned resident; roll anything with odds hidden from the player (`owner-forks.md#decided-ground-rules-2026-12-01`); key on enemy names or GUIDs (SIG:11).

**Owner decisions this keeps.**

| Decision (anchor) | How this addendum keeps it |
|---|---|
| `brief.md#decided-brief-2026-12-01`, `brief.md#decided-gdd-plan-2026-12-01` | Fishing-centred; mechanics only from the Virtual Tank; WoW assets by ID; the Living Tank spine is untouched |
| `owner-forks.md#decided-tank-scope-2026-12-01` | A kill, sighting or loot receipt on any character counts once, for the one account-wide tank; Legacy criteria are account-flagged (SIG:16) [V data] |
| `owner-forks.md#decided-fish-care-2026-12-01` | Likenesses, apparitions, incursions and settlers never harm, take or remove anything; nothing owned leaves |
| `owner-forks.md#decided-fish-look-2026-12-01`, `owner-forks.md#decided-look-fallback-2026-12-01` | Every boss is one actor in K34's one budget; under Focus 3D, showcase fish stay 3D and bosses become round portraits; the icon tank shows portraits |
| `owner-forks.md#decided-away-2026-12-01`, amended by `owner-forks.md#decided-screensaver-idle-2026-12-01` | Nothing runs offline. Boss content adds no idle income; in the idle screensaver, likenesses and the Shore are scenery only (`docs/design/idle-progression.md` owns idle rules) |
| `owner-forks.md#decided-social-2026-12-01`, `owner-forks.md#decided-social-fallback-2026-12-01` | The showcase rides on HELLO, VISIT and FEED (§2.8), with the decided watch-only and token fallbacks |
| `owner-forks.md#decided-catch-types-2026-12-01` | Fished trophies count on the Trophy Wall; loot plaques are for show |
| `owner-forks.md#decided-beyond-fishing-2026-12-01` | Every dungeon clear unlocks rare decor, a visitor and a theme (K65 kept for all 28 dungeon maps); never required |
| `owner-forks.md#decided-breeding-2026-12-01` | Boss marks are values of trait 9 and Tidal of trait 12, on the existing engine with no wire change |
| `owner-forks.md#decided-ground-rules-2026-12-01` | No loot boxes or gambling; the addon rolls no loot; real-drop unlocks get floors; not My Aquarium's "ornaments" (§2.4) |
| `owner-forks.md#decided-food-pantry-2026-12-01` | A boss's feeding act gives basic food only, never a premium serving |
| `owner-forks.md#decided-session-length-2026-12-01` | The Shore's paid tiers are priced by `tools/pacing.lua` to fit 2 h a day (GDD:362) |
| `owner-forks.md#decided-keep-rule-2026-12-01` | Unchanged: Tidal and mark carriers are kept by the Keep rule's "Ask me" or found by Study |
| `brief.md#decided-level-progression-2026-12-01` | Kill XP, retro credit and the Shore's deed follow KP (K104, K105, K108) |
| `brief.md#decided-blizzlike-ui-2026-12-01` | Toasts one at a time, a short banner, no camera move, no music sting, no `PlaySoundFile` (UIS:442-449) |
| `brief.md#decided-lean-progression-2026-12-01`, `brief.md#decided-lean-ups-2026-12-01` | One chapter, data rows, no new currency; Tidemark deeds are Feats; floors and pity live in tooltips |

## 2. The systems

### 2.0 Detection and keying (the base every system uses)

| Need | Signal | Evidence | Status |
|---|---|---|---|
| Which instance | `IsInInstance()` and `select(8, GetInstanceInfo())`, the instanceID (= Map ID), read on `PLAYER_ENTERING_WORLD` and 1 s later | SIG:7,90-91,218 [V plain; L that it equals Map.ID] | P18 at 71139 |
| A sighting | `ENCOUNTER_START` (encounterID, encounterName), plain 26 of 26 | SIG:107 [V] | P26 |
| A kill | `ENCOUNTER_END` with `success == 1`, guarded by `issecretvalue`; never secret in 26 firings; `BOSS_KILL` never fired | SIG:9-10,108,219 [V] | P26 |
| A confirmation | `GetInstanceLockTimeRemainingEncounter(i)` → isKilled after the Encounter restriction clears; the `CRITERIA_UPDATE` burst | SIG:12,157,220 [V types; I use] | P26 |
| Credit from before install | Legacy Spelunker and Conqueror criteria (account flag 0x20000) and per-character boss statistics, e.g. 6137 | SIG:206-207,213; ACH:207,299-303 [V rows; I behaviour] | P27 |
| A loot receipt | `CHAT_MSG_LOOT`: no lockdown flag, plain 2,746 of 2,746; that it reads plainly inside an instance is unrecorded | SIG:79,162 [V flag; I inside] (JV:47) | P26 |
| A catch in instance water | `LOOT_READY` + `IsFishingLoot()` + its receipt, tagged with instanceID; never captured at a fishing window | SIG:161-166 [V API; I inside] | P26, fork 2 |
| An open-world rare | `UnitCreatureID("target")` is a number in the open world, nil inside instances | SIG:71 [V] | P28 (which event) |
| Quests, reputation | `QUEST_TURNED_IN` plain 53/53; `C_Reputation.GetFactionDataByID` plain | SIG:172,176 [V] | — |
| Titles, pets | `IsTitleKnown(mask)`; `C_PetJournal` getters that Forever's own UI calls | C:64-65 [V code] | P29 |

- **Never used:** enemy names or GUIDs inside instances, `PARTY_KILL` and `UNIT_DIED` GUIDs, boss yells, the combat log (SIG:11,222). This **replaces GDD §6.9's "loot-a-boss fallback"** (GDD:559), which cannot credit anything in Forever dungeons (SIG:156) [V data, I verdict].
- **Keying (K71).** A boss is keyed by its whole encounter-ID set, because Blackfathom has three sets and which fires is unprobed (SIG:13) [V/L]; its key is the set's lowest ID. A Depths page is keyed `"i" .. instanceID`, so it can never collide with a zone page's uiMapID (B:80) [I].
- **Timing.** A kill is recorded at once; its toast, banner and homecoming wait until the player is out of the instance and out of combat (GDD:240,286). Leaving an instance prints one summary line, built like the trip summary (K48): "Blackfathom Deeps: 3 water bosses (2 new) · Abyssal Wake 25".
- **Sends** wait while the Chat or Encounter restriction is active and inside instances (SIG:84,223; GDD:597).

### 2.1 Boss residents, companions and visitors

Owned residents stay caught or bred fish (Pillar 1, GDD:87). Bosses join the tank in six forms, none of which takes a display slot, eats, sulks, produces or breeds.

| Form | How you get it | In the tank | Power budget | Signal · gate |
|---|---|---|---|---|
| **Likeness** (C15) | the account's first kill of a boss on §5's likeness roster (rows 1-18), or credit from before install | the boss's own model at tank size, alive in the chamber you place it in; one on view per chamber | none of its own. As a Reliquary's centrepiece it completes a K36 set (§2.4) | `ENCOUNTER_END` · P23, P24, fork 1 |
| **Apparition** (B5) | any likeness not placed | visits through the visitor roll for 10 min and performs one act | replaces a visitor roll and its gift; adds no income (K73, K74) | the roll (K30) · fork 1 |
| **Livery** (B15 = C17) | a kill, a sighting, or a loot receipt with a floor | a boss body worn by a companion you already own; job, slot and price unchanged (GDD:528) | none | as its source · P23 |
| **Gill, the tank's angler** (B17, C36) | Gill's drop, a floor, or the Drowned City page at ★★★ | the gilgoblin casts when you cast and loots when your catch lands | none | `UNIT_SPELLCAST_SENT` (GDD:185) · P24 |
| **The court and the sea's named** (C6, C18) | a placed Reliquary; a sighted open-water rare | visitors from the instance, or the rare itself at half weight | the K30 gift only | the roll; `UnitCreatureID` · P28 |
| **Guests** (C19) | aquatic pets the account owns in Blizzard's Collections | drop by, bring nothing | none | `C_PetJournal` · P29, fork 10 |

**Likenesses: the boss at home.**
- **Never a resident.** It has no slot, food, mood, production, breeding or Codex species row, so "every fish is one you caught" holds (GDD:87). Whether a boss may live in a chamber at all is **fork 1**.
- **Size and cost (K72).** The model is scaled at render time from `GetActiveBoundingBox()`, as Blizzard scales its own Baby Shark (display 15595 at CreatureModelScale 0.2: CDI:9929; BSA:194) [V]. Whether `SetModelByCreatureDisplayID` applies a display's own scale is unknown (BSA:200), so P23 compares displays 1305 and 4088, the same murloc model at ×1.3 and ×4 (CDI:859,3388) [V rows].
- **One on view per chamber, one actor.** It counts in K34's single budget (GDD:173). It moves only with animations its model has: turtles swim, naga can Emerge, the kelp elemental only stands, submerges and emerges (BSA:222,228) [V present]; playback in a ModelScene is P24.
- **Fallbacks** (`owner-forks.md#decided-look-fallback-2026-12-01`). Under Focus 3D, the showcase fish keep the actors and a likeness becomes a round portrait on a plinth, drawn with `SetPortraitTextureFromCreatureDisplayID` (BSA:202) [V dump; A in RareScanner]. The icon tank does the same.
- **Held until screenshots settle them:** the Primeval Elemental (display 129945 per DBM against 143898 per Curator: BSA:137) and Min'loth's serpent form (display ID TBD from client probe P32: BSA:157,401).

**Homecoming and awakening.**
- **One arrival per run (K75).** The next time the tank window opens out of the instance and out of combat, the newest likeness arrives once: a water column (kit 270748: SVK:4469) rises in the chamber on view and the boss uncoils, while the relic banner (§2.4) names what the run recovered. The beat lasts at most 4 s and a click ends it, as UIS row 20 does (UIS:162; UIS:442-449). The run's other new likenesses join unplaced, are named in the banner, and visit later as apparitions. Because it waits for an open window, the arrival never plays to an empty room, as visitor rolls can (JF:45).
- **Dormant until your rod finds its water (K76).** The likeness arrives desaturated and still, and its card says "dormant". The account's first confirmed catch on its home page (§2.2), or in its depth water, wakes it: colour, motion and, for naga and sirens, the water-cyclone kit 2896 (SVK:5839; Curator plays it around aquatic rares in Forever: BSA:364) [V]. A likeness credited from before install wakes at once if the Codex already holds a catch there (C:229-231).
- **Channel note.** On a fish, desaturation means mood only (GDD:676). A likeness is not a fish and its card names its state, so a grey fish still means one thing [I].

**Apparitions, acts and incursions.**
- **Apparitions (K73).** Unplaced likenesses visit through the existing roll (K30, GDD:169). Together they take at most 1 roll in 5, and each replaces a roll rather than adding one, so visitor income stays at K35's rate (GDD:174). A visit lasts 10 played minutes. A bubble (kits 285616 or 270974: SVK:5066,4477) rises from the gravel, pops (kit 249498: SVK:3277) and the boss uncoils; the kits ride Curator's invisible carrier, display 11686 (CDI:7963; BSA:360) [V].
- **One act per visit, in place of the gift (K74).** Each act reuses a sim function that already exists, so four data rows replace the pitch's seven bespoke tides (JV:79): **Sweep** gathers every settled mote once (water elementals); **Feed** gives basic food to every hungry fish once, the steward's own job (murlocs; never a premium serving: `owner-forks.md#decided-food-pantry-2026-12-01`); **Ward** keeps the Lurker away for the stay (turtles); **Reveal** shows one hidden trait on one resident, the ray seer's daily act (Mutanus). Naga, sirens, hydras and crocolisks act only with their own animations. No visit changes light, music or production (UIS:446).
- **The Lunker call** (X II-5). A Lunker caught on a boss's home page makes that chamber's next roll the boss's apparition, or, if the account has not killed it yet, its shadow: the model desaturated and faint (P3). It is a zero-power hook back to the dungeon, never a requirement.
- **Incursions** (B10). Old Serra'kis, Gahz'rilla and Saltspine visit as the opt-in Lurker does (K63, GDD:202): they circle, harm nothing, and five clicks drive them off for the Lurker's purse. With the Lurker switched off they never appear; there is no layer behind the backdrop to pass through (JV:57) [I].

**Liveries: boss bodies for the companions you already run** (B:219-231; C:233-240). A livery is picked on the companion card; the bar shows the boss portrait in the gold ring (ATL:9407). Displays are [V] (§5); NPC IDs [L].

| Role (GDD:530-538) | Default body | Boss liveries (display: source) |
|---|---|---|
| Turtle steward | 1244 | Ghamoo-ra 5027 and Kresh 5126 (kills); Scalebeard 7046 and Krek the Noxious 143766, a Forever-only turtle (sightings of NPCs 13896 and 263615) |
| Murloc gleaner | 15369 | Gelihast 1773, Cookie 1305 and Mutanus 4088 (kills); Umbra 144022, a Forever-only murloc (your own loot of item 286658 or 286662, or the rare trail floor, K82); Gill 144023 (below) |
| Makrura valet | 2835 | Lord Angler 14257 (one sighting of NPC 14236) |
| Tide spirit | 4907 | Hydrospawn 5489, Viscous Fallout 5497 and Noxxion 11172 (kills); Duke Hydraxis 10849 and Princess Tempestria 14514 (sightings of NPCs 13278 and 14457) |
| Kelp tender | 129945 | the Primeval Elemental, only if P32 shows its live display is 143898 |

**Gill, the tank's angler.** Gill (NPC 264177 [L]) is a Drowned City rare with no encounter row, on the Forever-only gilgoblin display 144023 (IB:140; CDI:13195). As the gleaner's livery he sits on the glass rim: he plays FishingCast 133 when you cast, FishingLoop 134 while your bobber waits and Loot 50 when your catch lands (BSA:225) [V present; P24 for playback]. Three roads unlock him: your own loot receipt of Gill's Gills 286646 or the Tidebound Dagger 286649 (IT:9003,27734) [V rows; L names]; the rare trail, whose 5th Drowned City clear unlocks Gill and Umbra anyway (K82, shown on hover); or the Drowned City page at ★★★, the fishing road.

**The cheer** (B16). On a Rare-or-better catch or a Codex first, slotted boss liveries play one celebration from their own models: Umbra flexes (82) or dances (69), murlocs throw (107-112), turtles play MountSpecial (94) (BSA:212-229) [V present]. It fires on about 3.6 % of wild catches (K14, GDD:153) and has no effect.

**The court** (C6). A placed Reliquary adds its instance's creatures to that chamber's visitor pool, which relics already weight (GDD:540). No fish bodies are used, so no visitor reads as a resident (C:162). Displays [V]; NPC links [L]:
- Blackfathom: naga 4762, siren 4982, makrura 2835, turtles 1244 and 5026, threshadon 2836 (IB:146).
- The Drowned City: naga 4763, sirens 4974 and 4975, murloc 983, makrura 2426, crab 981, water elemental 5561 (IB:143).
- Alcaz Prison: siren 4972, naga 4764 (IB:144). Excavation Site: turtles 4829 and 7114 (IB:145).

**The sea's named: open-water sightings** (B29, C18). Targeting a named aquatic rare outside an instance logs a sighting with its portrait in the Visitors' Log; from then on it can visit at half an apparition's weight (K84). A sighting needs no kill, because outdoor kill credit is untrusted (SIG:74) [V]. Giants longer than 8 yd (Gul'gash 12812 is 12.9 × 14.0 yd: BSA:141) visit only as portraits. Roster, NPC [L] → display [V]: Old Murk-Eye 391 → 5243, Lady Vespira 7016 → 4982, Lord Sakrasis 2541 → 4910, Scalebeard 13896 → 7046, Krek the Noxious 263615 → 143766, Child of Tortolla 249224 → 7840, Duke Hydraxis 13278 → 10849, Princess Tempestria 14457 → 14514, Lord Angler 14236 → 14257 (IB:221-237; CDI:4335,4202,4130,5268,13154,5658,7272,9252,9084). Which event to watch (target, mouseover or nameplate) is P28.

**The Lurker of the Drowned City** (B11 = C20). The GDD's Lurker already uses display 143835 (GDD:542), which Curator assigns to a Drowned City creature with no encounter row (IB:139) [L]. After any Drowned City clear (any of encounters 3474, 3475, 3476, 3478, 3479 or 3511: DE:361-365,375), the Lurker's plate gains our own subtitle, "of the Drowned City", and its retreat plays the spectral-shark kit 243003 (SVK:3117). Its lore name is never shipped, since it cannot be read at run time (SIG:11; JF:153). Driving it off 25 times mounts a jaws plaque for show (icon 463487: MID:18599).

**Guests** (C19). If P29 shows that Forever's pet journal lists them, the account's aquatic companion pets drop by: the Baby Shark (creature 15661, display 15595), Murky (15186 → 15369), Murki, Gurky and the baby murlocs, the frogs, and Forever's Frog Familiar (268744 → 148792) (BSA:186-190) [V Creature rows]. They are never owned and bring no gift.

### 2.2 Instance waters

Every water instance has two waters. Its **home water** is the zone page around its entrance: always open water, always counted. Its **depth water** is water inside the instance, which counts only if the owner rules that instance catches count (**fork 2**) and P26 captures a fishing window inside.

| Instance (Map) | Home page (uiMap) | Evidence for the home page | Depth water (species evidence) |
|---|---|---|---|
| Blackfathom Deeps (48) | Ashenvale (1440) | exterior area 2797 under area 331 (AT:982,286); UM:32 [V] | 75 band (IB:182) [L]; species TBD from a P26 capture; The Fishing Log's Sickly Looking Fish 6299 has no fishing evidence (FF:294) |
| The Drowned City (2970) | Stranglethorn Vale (1434) | Sunken Hollow, area 17853 under area 33 (AT:1376,29); UM:26 [V] | 4 catches at skill 350-374, no species named (IB:188) [L] |
| Wailing Caverns (43) | The Barrens (1413) | no exterior area row found: Classic geography [I]; UM:5 [V] | Deviate Fish 6522 "reported" in Forever (IB:182; ISP:4496) [L] |
| Deadmines (36) | Westfall (1436) | as above [I]; UM:28 [V] | Raw Longjaw Mud Snapper 6289 at Classic odds (IB:182; ISP:4355) [L] |
| Maraudon (349) | Desolace (1443) | as above [I]; UM:35 [V] | the Redgill family, e.g. Raw Redgill 13758 (IB:184; ISP:7719) [L] |
| Excavation Site: Wetlands (2998) | Wetlands (1437) | area 17732 under area 11 (AT:1365,10); UM:29 [V] | 3 catches, no species named (IB:187) [L] |
| Zul'Farrak (209) · Dire Maul (429) · Alcaz Prison (2994) · Gnomeregan (90) | Tanaris (1446) · Feralas (1444) · Dustwallow Marsh (1445) · Dun Morogh (1426) | AT:568,391 · AT:954,312 · AT:801,14 · AT:116,2; UM:38,36,37,18 [V] | no evidence found (IB:190) |

- **Catches inside count at catch time** (fork 2 A). The tank's sim and care stay paused in instances (GDD:133,283); catch detection keeps running (SIG:99) [I]. The Keep rule decides as usual (`owner-forks.md#decided-keep-rule-2026-12-01`), and restocks go to a Wild Ledger keyed `"i" .. instanceID`.
- **Depth pages are Observed-only.** No species is listed until the account catches one there, because no Forever instance's species are known (IB:297; X:248). A Depths page also appears for any instance in which the account makes a catch, even without a water boss, as the self-healing Codex already does for zones (GDD:466).
- **Depth Legends live only in depth water.** A zone page already has its one Legend (GDD:179,468), so a home page never gets a second. A Lunker on the home page also crowns the Depths page, so its Gold never needs the instance (K77).
- **Orders** may name a home page the account has fished (K29 unchanged). Derbies may be held there (§2.8).

### 2.3 The Depths chapter of the Codex

The Codex tab's world list (UIS:226) gains one world, **The Depths**: one page per water instance, keyed `"i" .. instanceID` and listed from the start as a silhouette with its home page named, so a pure angler sees where to fish. It adds no window and no tab. Page names are read at run time with `GetRealZoneText(instanceID)`, which takes a map ID (UIDOC/ZoneScriptDocumentation.lua:28-41) [V API; that it names an unvisited instance is I, part of P32], so no instance name ships as a string.

**Stars (K77).** The three stars are independent: ★★ and ★★★ never need ★ (JF:62).
- **★ Sounded:** every boss on the page defeated. It pays **no Glimmer**, its XP is KP's boss XP in the Wayfarer bank (KP:134), and it counts toward **no** zone-page total: not the Codex Feats' "pages ★" (K58), not the ray seer's "10 pages at ★" (K59).
- **★★ Fished:** 25 live catches in its water, home page or depth water (seeded catches never count: K70), plus every species its depth water has shown.
- **★★★ Crowned:** its Depth Legend in depth water (K40's trail, chance and guarantee, unchanged: GDD:179; the trail opens at Keeper 15 with the page at ★★, which stands in for the rumour sign of GDD:470), **or** a Lunker on its home page. Either road works on every page, so Gold never needs the instance. A Lunker-crowned ★★★ is not a Legend and never counts toward K58's Legend Feats.
- ★★ and ★★★ pay K12 at the home page's band (GDD:151) and count wherever zone ★★ and ★★★ count, because they are fishing. Ten pages add at most about 10,500 Glimmer and 17,500 XP at the mid band [I], so `tools/pacing.lua` re-checks K69 (GDD:208) and KP's K113 targets (KP:325).
- **Signals:** sightings and kills from §2.0 (P26); catches from the GDD's pipeline, keyed by home-page uiMapID (GDD:219,465) or by instanceID (P26, fork 2).

**On the page** (UIS rows 9, 10, 23): the bosses as silhouettes, then sighted (round portrait in the gold boss ring: ATL:9407, `-Winged` ATL:9406 for the final boss), then defeated; names read at run time from `encounterName`, or our label ("the silver hydra") until a live encounter supplies one (B:125). Below: its home page, depth species (Observed), its mark, its Legend trail (pity on hover only: `brief.md#decided-lean-ups-2026-12-01`), its Reliquary, its plaques and, on hover, its Wake. Encounter Journal portraits such as Aku'mai 607532 and Mutanus 607721 are Listed upgrades (MID:22335,22524) behind P7.

| Page (Map) | Bosses on the page (encounter set: DE lines) | Mark (§2.7) | ★★★: a home-page Lunker, or this Depth Legend |
|---|---|---|---|
| Blackfathom Deeps (48) | Ghamoo-ra {2916, 2761, 2697}, Lady Sarevess {2915, 2762, 2699}, Gelihast {2914, 2763, 2704}, Old Serra'kis {2912, 2765}, Aku'mai {2910, 2767, 2891} (DE:251,191,163; 250,192,164; 249,193,165; 247,195; 245,197,243) | Abyssal | Depth Legend: species TBD from a P26 capture |
| The Drowned City (2970) | Zul'Alai 3474, Var'Taka 3475, Captain Dreadrise 3476, Deathless Guardians 3478, Primeval Elemental 3511, Min'loth the Serpent 3479 (DE:361-365,375) | Serpentine | Depth Legend: species TBD from a P26 capture |
| Wailing Caverns (43) | Kresh 587, Mutanus the Devourer 592 (DE:88,93) | Dreamscar | Depth Legend "the Dreaming One", a Deviate Fish 6522 [L species] |
| Deadmines (36) | Cookie 2746 (DE:176) | Galleon | Depth Legend "the Captain's Snapper", a Raw Longjaw Mud Snapper 6289 [L species] |
| Excavation Site: Wetlands (2998) | Saltspine 3480 (DE:327) | Palehide | Depth Legend: species TBD from a capture |
| Maraudon (349) | Noxxion 422, Rotgrip 428 (DE:45,51) | none | Depth Legend "the Pale Redgill", a Raw Redgill 13758 [L species] |
| Zul'Farrak (209) · Dire Maul (429) · Gnomeregan (90) · Alcaz Prison (2994) | Hydromancer Velratha 593 and Gahz'rilla 594 · Hydrospawn 344 · Viscous Fallout {2769, 2928} · Tidemistress Ca'zass 3410 (DE:94,95; 30; 199,254; 353) | none | a home-page Lunker only (no depth water known) |

- Legend names are ours and placeholders (B:306-308). Skum (589), a thunder lizard, and Highland Horror (3644), a bog beast, are not page bosses (BSA:149; IB:109) [L]; they still count toward their dungeon's clear.
- **Raids have no visible page** until a raid has a water boss (JF:67); their conquests live in Feats and the Collections relic list (§2.4). **Gahz'ranka is hidden** until Zul'Gurub opens (§5, row 18).

### 2.4 Relic and decor sets, backdrops, frames and effects

**Relic sets: K65 stays the unit for every dungeon.** Each first clear of any of Forever's 28 dungeon maps (IB:7) by any character gives a relic set: a theme (backdrop and light), 2 decor pieces and a visitor (K65, GDD:204), which is what `owner-forks.md#decided-beyond-fishing-2026-12-01` promised ("dungeon clears ... unlock rare decor, visitors and themes"). Existing keys keep counting K65 sets: the makrura valet's "any 3 relic sets" (K59), the Wildwater Basin's Wailing Caverns clear (K26) and the Expeditions Feat (K58). A clear is the instance's Legacy criterion or our hand-checked final-encounter table, never `OrderIndex` (SIG:142) [V/I]. This repairs the narrowing both judges found in the pitches (JV:88,118).

**Reliquaries: the relic set of a water instance (K79).** Instead of a flat 2 pieces, it has one piece per page boss, each granted by that boss's first kill, so mid-bosses matter (C:107). Its likeness is the 8-Comfort centrepiece, and its court (§2.1) replaces the single visitor. It is complete when every piece is placed, and then it is a K36 set like any other: +5 % in its chamber, inside the ×4 cap, and nothing more (GDD:175,181). Whether it keeps that +5 % is part of **fork 3**. Dry dungeons keep K65's 2 pieces, which are ID TBD from GameObjectDisplayInfo 71139 (BSA §6.1 lists candidates), and their theme uses their loading screen where one exists (BSA:305-322). If fork 1 rules out likenesses, each centrepiece becomes a statue piece, ID TBD from the same table.

| Reliquary (Map) | Pieces by boss (fileID: GODI line) [V rows; boss pairing is ours] | Centrepiece |
|---|---|---|
| Blackfathom Deeps (48) | Ghamoo-ra → giant sea-turtle shell 201475 (:916) · Lady Sarevess → naga priestess statue 201452 (:1016; the GDD's own example: GDD:526) · Gelihast → murloc altar 198717 (:293) · Old Serra'kis → threshadon carcass 201573 (:836) | Aku'mai's likeness |
| The Drowned City (2970), the flagship | Zul'Alai → troll chest 197063 (:701) · Captain Dreadrise → anchor 197836 (:888) · Deathless Guardians → giant snake skull 201486 (:3090) · Primeval Elemental → abyssal coral chunk, creature display 129916 (CDI:11699; WA:329) · Min'loth → troll serpent statue 190348 (:1967) | Var'Taka's likeness (naga trident 366782, :3156, beside it) |
| Wailing Caverns (43) · Deadmines (36) | Kresh → sea-turtle shell 201476 (:918) · Cookie → cargo nets 198090 and 198091 (:1877,1861) | Mutanus's likeness · Cookie's likeness |
| Zul'Farrak (209), Maraudon (349), Dire Maul (429), Gnomeregan (90), Alcaz Prison (2994), Excavation Site (2998) | one piece per non-centrepiece boss, and at least one in all, ID TBD from GameObjectDisplayInfo 71139 | Gahz'rilla, Rotgrip, Hydrospawn, Viscous Fallout, Ca'zass, Saltspine |

**Vistas: depth postcards** (C7). The account's first entry into an instance offers its loading screen as a chamber backdrop, beside the zone postcards (GDD:481). Map → LoadingScreens → fileID [V]: Blackfathom 131823 (MAP:17 → LS:61), Wailing Caverns 131882 (LS:18), Deadmines 131833 (LS:17), Zul'Farrak 131885 (LS:21), Maraudon 131850 (LS:9), Dire Maul 131835 (LS:10), Sunken Temple 131872 (LS:33), Gnomeregan 131841 (LS:35), Zul'Gurub 131886 (LS:22), Onyxia's Lair 131863 (LS:8), The Drowned City 7963741 (LS:58), Alcaz Prison 7963734 (LS:55), Excavation Site 7963777 (LS:52), and six more Forever dungeons (BSA:320-322). Drawing a loading screen with `SetTexture` is P7 (WA:374) [I]; the fallback is today's water gradient (UIS:380). A vista may carry its music as optional ambience through `PlaySound(kit)` (naga 363078, pirate 363077: WA:449-450), behind P21. A visit never switches the music (UIS:446).

**Fathomlight** (C8). A complete Reliquary offers its chamber a light-and-fog preset in its instance's mood on the GDD's light layer (GDD:514), behind P3. It needs no asset ID.

**Frames.**
- **Boss rings** on likeness, livery and plaque cards: `UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold` (ATL:9407) and `-Gold-Winged` for a final boss (ATL:9406), the rings Forever's own target frame uses (BSA:347) [V Blizz].
- **Rank rings for the wild** (C12). A Lunker's card and badge wear `-Boss-Rare-Silver-Winged` (ATL:20331) and a Legend's the gold winged ring, so the fish you caught wear a boss's crown. It needs no dungeon and ships early (§7).
- **Emblems** (C13). A complete Reliquary unlocks a corner emblem on its chamber's trim: its LFG icon (Blackfathom 136325, Wailing Caverns 136364, Deadmines 136332: MID:5631,5670,5638) or a boss icon (Aku'mai 236403, Mutanus 236425: MID:7493,7514) [V Listed; render P7]. The trim itself stays the GDD's (GDD:511; UIS amend 4).
- **The relic banner** (C10). One per run, only for Epic-and-better reveals. It is rebuilt from Forever's BossBanner atlases (`BossBanner-BgBanner-Top` ATL:1322, `BossBanner-SkullCircle` ATL:1232, `LootBanner-ItemBg` ATL:1324; file 1093802: MID:35474), which Forever loads (BSA:345) [V Blizz], and timed like UIS row 20 (UIS:162). It says what the run recovered in one line, for example "Relic recovered: Blackfathom Deeps, 5 of 5". **Flag for the consolidation pass:** UIS has no row for this banner; it is proposed as a new row under UIS's rules (UIS:442-449).

**Effects.** Free-standing kits ride the invisible carrier (display 11686: CDI:7963), and each kit is one actor in K34 (GDD:173). Water column 270748 (SVK:4469) for a homecoming; water cyclone 2896 (SVK:5839) around an awake naga or siren likeness, and nowhere else; bubbles 285616 and 270974 and pop 249498 (SVK:5066,4477,3277) for apparitions; spectral shark 243003 (SVK:3117) for the Lurker; loot sparkle 55751 (SVK:6435) on a new relic piece for its first day. Every kit waits on P25.

**The regalia ladder (K86).** Rarity here means how hard a thing was to earn, shown in WoW's quality colours read at run time from `ITEM_QUALITY_COLORS` (C:97) [V]. The addon rolls nothing here. One reveal per run, at most.

| Tier | Earned by | Frame and glow (ATL lines) | Reveal (UIS row) | Sound (SK lines) |
|---|---|---|---|---|
| Uncommon | a vista, a sighting, a guest | `bags-glow-green` (650) | a trip-summary or ledger line | none |
| Rare | a relic piece, a livery, a Bronze plaque, a Spoils item | `auctionhouse-itemicon-border-blue` (4486) | the run's summary line | none |
| Epic | a likeness, a complete Reliquary, a Silver plaque, a raid crown | `auctionhouse-itemicon-border-purple` (4482) | row 18 `LootToast-MoreAwesome` (1454), or the relic banner | 31578 (2141) |
| Legendary | a Gold plaque, Gahz'ranka, every Reliquary | `auctionhouse-itemicon-border-orange` (4487), `LegendaryToast-OrangeStarglow` (2197) | row 18 `LegendaryToast-background` (2002) | 63971 (22943) |
| Heirloom | anything credited from before install | `bags-glow-heirloom` (651), `auctionhouse-itemicon-border-account` (4489) | one login-ledger line for all of it | none |

**Signals and gates.** Kills and clears come from §2.0 (P26); a first entry from the instanceID (P18); placement and completion are pure sim. Art waits on P6 (decor), P7 (vistas, emblems, banner atlases) and P25 (kits).

### 2.5 Trophies and titles

- **The Hall of Depths** (C11 merged with B26). A row of the Trophy Wall tab (UIS row 24, UIS:166): one plaque per page boss (K78). Its frame follows its page: **Bronze** with the boss's kill, **Silver** at the page's ★★, **Gold** at its ★★★. The portrait fills in with the kill (an Encounter Journal portrait where Listed, such as Gelihast 607609 or Hydrospawn 607653: MID:22412,22456; otherwise `SetPortraitTextureFromCreatureDisplayID`). Before the kill the plaque shows the boss's silhouette in whatever frame fishing has earned, so the wall turns gold months later (C:384) for anglers and raiders alike. Kill and loot plaques sit outside K61's +10 % (GDD:200). Fished plaques, a Depth Legend or a Lunker or record weight caught in depth water, count in K61 like any fished plaque (B:326; C:194; JF:208).
- **The Spoils shelf** (C24). Your own loot receipts of aquatic boss items mount as icons beside the Hall, for show; the item stays in your bags and the addon reads only the receipt. Examples: Sapphire of Aku'Mai 16784, Fathom Core 16762, Hydrospawn Essence 18299 and Ca'zass's Head 273883 (ISP:8976,8966,9476,17632) [V names]; Harpoon of Command 274601, Heart of the Primeval 274615, Maw of Min'loth 274608, Kresh's Back 13245 and Skum's Bucket 273137 (IT:30435,8185,8182,3586,8069) [V rows; L names: IB:201,204]. A receipt from Gill or Umbra's drops while the instanceID reads 2970 also logs their sighting (C:307). Loot receipts wait on P26 (SIG:162 [I]).
- **The Angler's Camp** (C25 with B27). Forever's own fishing blueprints drop from bosses: Blueprint: Fishing Rack 273141 from Gelihast, Blueprint: Fishing Hut 273119 from Jammal'an (encounters 3589 or 488: DE:341,74) on one unconfirmed report, and Blueprint: Cookie's Feast 273102 from Cookie (ISP:17291,17279,17268; IB:198-200) [V names; L sources]. The Rack builds a camp corner from the Jinyu fishing rack 630748 and fish trap 633051 (GODI:2517,3164), and the Hut adds the swamp water hut 190430 (GODI:2227). The Rack dropped at 0.75 % in beta (FF:78) [L], about 133 kills on average [I], so the decor also unlocks after 10 kills of that boss, shown on hover (K82). The blueprint's own plaque and its zero-point Feat stay real-drop (**fork 5**).
- **Lord Angler's Ravaged Fishing Pole** 285094 (IT:21788), "new to Forever" (FF:116) [L name and source]: a plaque and a zero-point Feat. His livery comes from a sighting (§2.1).
- **Master Angler regalia** (C22). If any character knows "Master Angler %s" (CharTitles 1313, mask 37: CT:40) [V], read with `IsTitleKnown` (BSA:351), the tank header takes gold lettering and the Wall gains a Master Angler plaque. How the title is earned in Forever is unconfirmed (C:487); reading it is P29 and **fork 10**. The Bloodsail trim waits (JF:105).
- **Raid crowns** (C5, B33). A raid's first kill pins its emblem (`Raid` atlas: ATL:2264) to a chamber trim and offers its vista: Onyxia's Lair (encounter 1084: DE:145; vista 131863: LS:8; Legacy "Conqueror of the Lair" 684: ACH:69). Hyjal Summit and Barrow Deeps have no Map or encounter rows in 71139 (SIG:147) [V absence]; their IDs are TBD from DungeonEncounter after the 9 Dec patch (IB:7), and a raid's `ENCOUNTER_END` is unprobed (P30). No raid gives a likeness unless it has a water boss, and no launch raid has an announced one (IB:16) [I]. This is **fork 9**.
- **Titles** come from the Feats below, in our own words; none clashes with Forever's 42 titles (CT:1-42) [V].

### 2.6 Feats of the Depths (the task's "Tidemarks deeds")

Tidemarks fold into Feats: "One WoW-style achievement list with titles; no separate deed track" (`brief.md#decided-lean-ups-2026-12-01`). So the Depths add one **Depths** category to the one Feats list. Points are 1-4, like K103's; Feats earned by fishing or breeding pay their XP at once, and Feats earned by kills or sightings bank it in the Wayfarer bank like Expeditions (K85; KP:137,315-316). Titles are cosmetic, and no Depths Feat counts toward any power threshold.

| Feat | Earned by | Points | XP | Title |
|---|---|---|---|---|
| First Sighting | sight any page boss | 1 | banked | — |
| Sounded I · II · III | 1 · 5 · 10 Depths pages at ★ | 1 · 2 · 3 | banked | "Sounder of the Deep" (III) |
| Fished the Depths I · II | 3 · 8 Depths pages at ★★ | 2 · 3 | at once | — |
| The Water Remembers | wake a likeness with a catch | 1 | at once | — |
| Gold Wall | 10 Gold plaques | 3 | at once | "of the Golden Wall" |
| Reliquarian I · II | complete 1 · 5 Reliquaries | 2 · 3 | banked | "Reliquarian" (II) |
| Fathomsworn | defeat every Blackfathom page boss | 2 | banked | "Fathomsworn" |
| Drowned No More | defeat all six Drowned City bosses | 2 | banked | — |
| Hydra-bane | defeat Aku'mai and Gahz'rilla | 2 | banked | "Hydra-bane" |
| A Line of Masters | hatch a matched pair of any boss mark | 3 | at once | "Keeper of Lines" |
| Deep Legend | catch any Depth Legend (ships only with depth water: fork 2 A, P26) | 3 | at once | — |
| The Sea's Named I · II | sight 5 · 10 aquatic rares | 1 · 2 | banked | — |
| The Tank's Angler | Gill joins the tank | 1 | banked | — |
| Conqueror | a raid's first final-boss kill | 2 | banked | — |
| Feats of Strength | loot a fishing blueprint; loot Lord Angler's pole | 0 | — | — |

The category is worth 39 points, about 1,950 XP at 50 a point (K103) [I]; Deep Legend ships only with depth water, so without it the category holds 36. Each Feat reads its source's signal: §2.0 for kills and sightings, the catch pipeline for fishing (GDD:219), the sim for breeding. Gahz'ranka's Feat is added only on the day Zul'Gurub opens, so no live Feat is ever unfinishable (JF:85,104).

### 2.7 Genetics hooks

**Boss marks are values of trait 9.** Trait 9 holds recessive mythic marks, "one per region (Starlit first; the others TBD)" (GDD:377). Here a boss mark's region is its instance's home page, where it replaces Starlit in the wild table, so no page ever carries two marks (K80). A copy is 4 bits (K16, GDD:155): 16 values, of which none and Starlit use 2, leaving 14 (B:266) [I]. No 13th trait and no wire change.

| Mark (our word) | Boss (instance) | Region: home page (uiMap) |
|---|---|---|
| Abyssal | Aku'mai (Blackfathom Deeps) | Ashenvale (1440) |
| Dreamscar | Mutanus (Wailing Caverns) | The Barrens (1413) |
| Galleon | Cookie (Deadmines) | Westfall (1436) |
| Serpentine | Min'loth (The Drowned City) | Stranglethorn Vale (1434) |
| Palehide | Saltspine (Excavation Site) | Wetlands (1437) |

**Three roads to one ceiling.**
1. **Wild, with no dungeon at all.** On its home page a boss mark's copy frequency is about 0.006, as Starlit's (K49, GDD:188), so about 1.2 % of catches there carry it whether or not anyone has killed the boss. This fixes the pitch's kill-locked marks (JF:44,62).
2. **The Wake (K81), the dungeon's road back to the rod.** Each kill of a boss on a marked page banks 25 home-page catches, up to 50, during which a catch's chance to carry one copy is ×3, about 3.6 %. A Wake catch never draws two copies, so wild matched pairs stay at 0.0036 % (K49) and pairs still come from breeding. It has no clock and is spent only by catches, like rested hours (GDD:171). It shows as one trip-summary line ("Abyssal Wake: 18 catches left") and on hover, never as a meter. ×3 answers the fidelity judge's objection to the pitch's ×10 (JV:83) and keeps the fun judge's best loop (JF:37). The multiplier is **fork 6**.
3. **Mutation (K17).** 0.2 % of roe spawned in a matching chamber carry the mark, guaranteed by the 500th. A chamber matches if it holds the boss's complete Reliquary **or** its home page's ★★ decor piece (K12), so a pure angler can breed every mark (C:331-334).

- **A matched pair adds +12 quality** (K14), exactly as Starlit does: a parallel road to Legendary, never a higher one. Carriers glint through the shine channel (GDD:678), with a type-2-only water kit such as 4149, 285616 or 270974 (SVK:5992,5066,4477; BSA:369), chosen per mark at P5.
- **The line calls its master** (B22). When the first matched pair of a mark hatches, that chamber's next visitor roll is its boss's apparition circling the pair, or the boss's shadow if the account has not killed it (§2.1). After that its weight in that chamber is ×3 (K73). It is a deterministic beat for breeders, with no power.
- **Cut:** twinmarked fish (B23; JF:65; JV:77) and the dressed-water habitat flags, trimmed to the mutation site (JV:84).
- **The Shore adds** Tidal, a fourth value of Water affinity (trait 12: GDD:380), and the Seafoam mark (§3.5).
- **Mark budget.** Five boss marks, Seafoam and the four roadmap marks (§4) use 10 of the 14 free values, leaving 4 [I].
- **Signals:** the catch pipeline (GDD:219) with the page's uiMapID (GDD:465); kills from §2.0 for the Wake (P26); mutation and hatching are pure sim on the data-driven engine (GDD:368).

### 2.8 The social showcase

Social is gated on P8, and VISIT also on P20 (GDD:570). If sending fails, the decided fallback ships: watch-only plus plain-text tokens and export strings (`owner-forks.md#decided-social-fallback-2026-12-01`). Nothing is sent inside an instance or under a restriction (GDD:597; SIG:84). Received data never changes the receiver's collection (GDD:605).

- **The crest** (C30). The player picks one earned emblem as the tank's crest: a complete Reliquary's, a raid crown, or a guest's icon such as the Baby Shark's 294472 (MID:11871). HELLO grows by about 3 B: the crest index and a one-byte Depths count (pages at ★ or better) (K87; HELLO is ~40 B: GDD:206). Both show on the Guild Waters card (GDD:573) and in brag tokens (GDD:579).
- **Visit a Reliquary** (C31). A VISIT reply also carries the showcase chamber's placed likeness and its Reliquary page, about 8 B (K87). A guildmate opening "View Aquarium" sees your Aku'mai circle your plaques.
- **First in guild** (B34). The opt-in, batched FEED can post a guild's first likeness of a boss.
- **Depth derbies** (C33). A guild derby can be suggested on a Reliquary's home page, Ashenvale for Blackfathom or Stranglethorn for the Drowned City, under K66's flat-water rules (GDD:205,603). The winner's derby plaque wears that boss's portrait. The theme is the dungeon; the activity is fishing.
- **Cut: the party seal** (C32). It would store other players' names, and partymates' identity inside an instance is untested (JV:107; JF:103).
- **Trial and Veteran accounts** cannot send; they watch (GDD:608). No Depths reward depends on sending.

### 2.9 Credit from before install, data and the power budget

**Credit from before install** (B3's veteran's credit with C29's heirloom tag). At each character's first login, out of combat and outside instances, the addon reads the account's Legacy Spelunker and Conqueror criteria and that character's boss statistics (SIG:206-207,224). Each completed criterion names an end boss, for example Blackfathom by creature 4829 and the Drowned City by creature 260243 (SIG:192) [V data; I behaviour]. Each credited boss's likeness, livery, relic piece and Bronze plaque arrive with the heirloom tag in one ledger line, such as "Your Reliquary remembers 7 bosses" (C:337). Grants key on the encounter set, so a later live kill never grants twice (SIG:213). It pays no Glimmer, as seeded catches pay none (K70: GDD:209); its XP is KP's retroactive bank (KP:103). Mid-bosses wait for a live kill. Gate: P27.

**Data** (one table, numeric keys only, never names; it ships with a schema bump, a migration and a test: AG:34; GDD:765).

```lua
depths = {                                     -- account-wide (owner-forks.md#decided-tank-scope-2026-12-01)
  seen      = { [bossKey] = serverDay },        -- bossKey = the lowest encounter ID in the boss's set (K71)
  defeated  = { [bossKey] = { day = serverDay, kills = 0, retro = nil } },
  pages     = { [pageKey] = { stars = 0, catches = 0, legend = nil } },   -- pageKey = "i" .. instanceID
  wakes     = { [pageKey] = catchesLeft },      -- K81
  floors    = { [floorId] = n },                -- K82, shown on hover only
  placed    = { [chamberId] = bossKey },        -- one likeness on view per chamber (K72)
  awake     = { [bossKey] = true },             -- K76
  liveries  = { [companionId] = lookId },
  spoils    = { [itemID] = serverDay },         -- your own loot receipts
  sightings = { [npcId] = serverDay },          -- capped at 200 (K84)
  crest     = nil,
}
```

About 3 KB at the cap [I]. The renderer counts a placed likeness, a visiting apparition and each kit as one actor in K34 (GDD:173).

**Power budget.** Rule: boss content widens roads and never raises a ceiling. Every powered row has a road with no dungeon at the same ceiling (GDD:563).

| Reward class | Examples | Maximum effect | Cap that holds it | The road with no dungeon |
|---|---|---|---|---|
| Cosmetic | likenesses, liveries, vistas, rings, banner, emblems, Fathomlight, loot plaques, Spoils, titles, raid crowns | none | — | — |
| Visit acts and purses | Sweep, Feed (basic food), Ward, Reveal; incursion purses | one act or purse per visit, in place of the K30 gift | apparitions replace rolls, so K35's visitor income is unchanged (GDD:174) | ordinary visitors; the steward; the ray seer; the Lurker |
| Sets | a complete Reliquary | +5 % in its chamber | K36, inside K42 (GDD:175,181) | every theme and zone set |
| Bloodlines | boss marks; the Wake | +12 quality on a matched pair | K14, as Starlit | wild carriers on the home page; the ★★ decor mutation site |
| Legends | Depth Legends | a page aura of +10 % | K40, inside K42 | zone Legends |
| Fished plaques | a Depth Legend, a depth-water Lunker | +1 % each | K61's +10 % | every fished plaque |
| Keeper XP | kills, sightings, kill Feats | KP's amounts, banked | paid out only alongside catch XP (KP:26) | fishing |
| Glimmer | none | 0 from kills, sightings or credit before install (K83) | — | — |

## 3. The Shore: Expansion I, in full

**The idea.** A beach beside the tank, for the amphibious lads. Its lore anchor is Forever's own coast: Riverglades' Eastwind Shore (area 16728 under Riverglades 16591: AT:1300,1241), which has its own music, ZoneMusic 3533 → kit 352864 (ZM:118) [V]. Curator's Riverglades album is "a ready-made shore food chain: crabs, crawfish and makrura, murlocs, crocolisks and a threshadon" (BSA:169) [L]. The wiki calls Tortolla "the patron ancient to all creatures who move effortlessly between land and sea" (https://warcraft.wiki.gg/wiki/Tortolla, via X:77) [L]; the beach is his in spirit, and no lore text ships.

### 3.1 How it opens and where it lives

- **It opens with the Keeper's level-35 deed** when the expansion ships, with 2 free tide-pool slots (K108; KP:175,209). Accounts already past 35 receive it at their next login, so it is never missable (KP:209). The Keeper cap stays 50 (KP:24); raising it is KP's own fork 7 C (KP:380), not this addendum's.
- **One more chamber tab**, "Shore", after the chambers already open (`PanelTabButtonTemplate`, 841 on switch: UIS:396). Switching is a tab click: no camera pan (UIS:443; JV:135) and no show animation (UIS:413).
- **One scene at a time.** Only the chamber on view renders (GDD:489; K34), so the Shore never doubles the actor count.
- **In the idle screensaver** the Shore sits at low tide with its settlers basking: scenery, with no income of its own (`owner-forks.md#decided-screensaver-idle-2026-12-01`).
- **Its own Comfort budget** buys places and sets (K36, K88). Tide-pool slots grow 2 → 4 → 6, priced by `tools/pacing.lua` to fit 2 h a day (GDD:362; `owner-forks.md#decided-session-length-2026-12-01`).

### 3.2 Tides that follow the angler (X I-2, I-3)

- **High tide while you fish.** When "while fishing" is true (a Fishing cast on `UNIT_SPELLCAST_SENT`, or a catch in the last 5 played minutes: K46, GDD:185), the tide flows in over 60 s; it ebbs over 60 s after that lapses (K89). At high tide the pools join the sea, Tidal fish swim out and settlers wade.
- **Low tide when you stop.** The flats lie bare; crocolisks and makrura bask with Sleep 100 (BSA:220-221), and Gill naps with Sleep 99-101 (BSA:225) [V present].
- **King tide.** A Lunker (K41) or a Legend (K40) sends a surge up the whole beach for 60 s; settlers ride it, and one trip-summary line says why. It uses the wave kit 276992 and splash 248020 (SVK:4797,3229). It is cosmetic: a celebration of a catch that pity already guarantees in time (K15).
- **Night.** `C_DateAndTime.IsDayTime` (GDD:504) turns on the lighthouse beam 190615 (GODI:1224) and brings the sirens (§3.6).
- **No tide is a penalty, and there is no clock to wait for** (`brief.md#decided-lean-progression-2026-12-01`).

### 3.3 Who lives on the Shore

| Group | Who | How they come | Owned? |
|---|---|---|---|
| Tide-pool residents | Darkclaw Lobster 13888 on crab body 1938, which already walks the floor (GDD:667; ISP:7832); any fish with a Tidal copy (§3.5) | caught, as today | yes, through the Keep rule |
| Settlers | crabs, sea turtles, frogs, crocolisks | called by catches on their home pages (K90) | never (**fork 7**) |
| Village folk | murlocs; makrura by the jetty | the village stages (§3.7) | never: they are people |
| Visitors | naga, sirens, seagulls (145329), sea lions (2428), an offshore threshadon | K30 rolls, weighted by Shore decor and relics | never |
| Likenesses ashore | amphibious bosses (§3.6) | placed like any likeness | no |
| Companions | Gill on the dock; unslotted companions rest on the sand | as today | yes |

**Settler patterns** (X:153-160). Each pattern is a real display [V: CDI lines] on a page where research places it [L]. No pattern is invented: a page that lists no family calls none.

| Family | Patterns (display: home page) | Place it needs |
|---|---|---|
| Crabs | bronze 342 Westfall, sapphire 979 Darkshore, vermilion 1938 Durotar (CDI:207,616,1469; WA:502-504); Shore Crawler 999, Trapclaw 1939 and Sand Crawler 5557, Riverglades (CDI:633,1470,4456; BSA:166); Windsong Crawler 139449, a Forever-only display, Zephras Isle (CDI:12359; BSA:167) | a beach rock 201305 or shell 201310 (PR:66-67) |
| Sea turtles | white 2307 Thousand Needles (CDI:1827; WA:508); 7114 The Hinterlands and 7046 Azshara (CDI:5307,5268; IB:229,224); Krek 143766, Riverglades (CDI:13154; BSA:166) | nest sand: the snake nest 202734 as a stand-in (GODI:1814; BSA:260) |
| Frogs | blue-spotted 6296 and tropical 6297, the Gustjumpers of Zephras Isle (CDI:4746,4747; IB:237) | a tide pool: anemone 201279 (GODI:1071) on rocks, with foam |
| Crocolisks | 1251 and albino 2850, Riverglades (CDI:816,2266; BSA:166); if depth water counts, 1035 from the Excavation Site and 2996 from Wailing Caverns (CDI:660,2366; IB:145,148) | a basking log: driftwood 190574 or log 201503 (GODI:396,3171) |

### 3.4 Settlers and places, not chores (X I-5, I-6)

- **Catches call them.** 50 catches on a page call one pair of each family that page lists (K90), if the family's place stands on the Shore. With no place, the pair visits once under K30's rules and leaves; nothing is lost (X:181).
- **Places, not care.** Settlers never eat, sulk, shed Glimmer or breed, so the Shore adds no chore. A place is any decor piece carrying its family's tag, bought from the Shore's Comfort budget, so a set piece can double as a place.
- **The page shows it.** A coast page's Codex row names the families it calls, which gives anglers a reason to fish Riverglades or Zephras Isle, never a new star requirement (X:442).
- **The dark-diamond crab** 147042, a Forever-only display with no home zone (CDI:13771; WA:505), is called by the first matched Seafoam pair.
- **Fork 7.** Owned, bred settlers would need a second record type, a Pattern trait, a wire bump and a migration, and would bend Pillar 1 (X:163; GDD:87). The recommendation keeps them unowned.

### 3.5 Gills and lungs (X I-10, I-11, A-1)

- **Tidal is a fourth value of Water affinity** (trait 12, now fresh / salt / twilight / tidal, codominant: GDD:380). The 4-bit copies have room (K16), so the bloodline record and the GIFT and VISIT payloads are unchanged (GDD:589-590).
- **In plain words** (GDD:384; X:189): no Tidal copy reads "Gills"; one copy reads "Gills and lungs", and the fish crosses into the tide pools and is Content there as well as in its native water; two copies read "Lungs", and it also walks the mudflats at low tide.
- **Wild carriers** live only on curated marsh and coast pages, such as the Wetlands, Swamp of Sorrows, Dustwallow Marsh and Riverglades, at a copy frequency of about 0.005, about 1 % carriers (K91; X:190). Water affinity is hidden (GDD:380), so a carrier shows a tell, not a meter: at high tide it presses against the tide-pool glass.
- **Walking for real.** `Fish.m2` and the critter piranha have Walk and Run but no Swim (BSA:241) [V]. So the species on those bodies can waddle: Brilliant Smallfish 6291 and Sagefish 21071 on display 4878, Deviate Fish 6522 and Oily Blackmouth 6358 on display 143514 (GDD:658,662; CDI:4105,13067).
- **The walking Deviate.** Deviate Fish is reported fished in Wailing Caverns (IB:182) [L], so a "Lungs" Deviate is the natural first project: it climbs out and waddles across the flats, and earns a Feat.
- **The Seafoam mark** is a trait 9 value whose region is the curated coast pages that carry no boss mark (Darkshore, Durotar, Azshara, Riverglades). It mutates only in tide pools (K17), and a matched pair adds +12 (K14). It is the Shore's only mark.
- **The Keep rule is unchanged** (`owner-forks.md#decided-keep-rule-2026-12-01`): carriers are kept by "Ask me" or found by Study and breeding evidence (GDD:356,383).

### 3.6 Amphibious lads ashore (B35; X I-14, I-15, I-19; C35, C36)

- **Saltspine and Rotgrip bask on the sand** with Sleep 100 (displays 144209 and 13589; BSA:221) [V present].
- **Naga walk out of the surf** with Emerge 224 (naga male 4763: BSA:222).
- **Sirens swim up to the surf at night.** The siren model has no Emerge (BSA:223; JV:131), so they rise by motion, never by an animation they lack. With a siren relic on the Shore (Ca'zass's, or Lady Sarevess's piece), sirens join the night's visitors: **Siren nights**.
- **The Primeval Elemental**, once P32 settles its display, stands rooted at the waterline and rises with Submerge 201 and Emerge 224; it cannot walk (BSA:228,240).
- **Gill fishes from the Darkshore dock** 201524 (GODI:1425) with FishingCast 133 and FishingLoop 134 (BSA:225,237). He never lands a fish, so nothing enters the tank that you did not catch (GDD:87).
- **Shore relics** (C35). Any relic piece can stand on the Shore at the same Comfort cost; Old Serra'kis's carcass 201573 and the turtle shells 201475 and 201476 look at home there (GODI:836,916,918).

### 3.7 The murloc village (X I-12)

| Stage | Unlock (any one) | Adds | Assets (stand-ins named) |
|---|---|---|---|
| Camp | any murloc-coast page at ★ | a hut, a crab basket, 2 villagers | swamp water hut 190430 as a stand-in, since no murloc hut model exists (GODI:2227; BSA:257,270); broken crab basket 195350 (PR:46) |
| Hamlet | 3 murloc-coast pages at ★★ | a second hut, nets, the altar | hut 190431, cargo net 198090, murloc altar 198717 (GODI:2228,1877,293) |
| Village | a murloc boss relic piece (Gelihast, Mutanus or Cookie), or 6 murloc-coast pages at ★★ | the great pearl and hatchlings | great pearl 198719 (GODI:320); baby murloc displays 15393, 15394, 15396, 15397, 15398 (CDI:9776-9781) |
| Elder's seat | any murloc likeness | the elder, in a look you choose | Gelihast 1773, Mutanus 4088, Cookie 1305 or Umbra 144022 |

- **Murloc-coast pages** are where research places murlocs: Westfall, Darkshore, Ashenvale, Hillsbrad, Redridge, Tirisfal, Stranglethorn, Swamp of Sorrows, Dustwallow and Riverglades (IB:221-236) [L]. The stages are K92.
- **Its job** is to be the murloc gleaner's home. Villagers never shed Glimmer and form no crews (JF:140). Its Collections card is `islands-queue-card-whisperingreef-murlocs` (ATL:3591) [V Listed; P7].

### 3.8 Shore decor, look and sound

Each set is a K36 row; a complete set gives +5 % to tide-pool residents, inside the ×4 cap (X I-18; GDD:175,181).

| Set | Pieces (fileID: evidence) | Source |
|---|---|---|
| Lighthouse point | Westfall lighthouse 190515, beam 190615, driftwood 190574 (GODI:1910,1224,396) | the Westfall page at ★★ |
| Fisher's jetty | Darkshore dock 201524, fishing basket 195352, bait-and-tackle sign 189879 (GODI:1425,2890,513); the camp's trap stays the Angler's Camp's (§2.5) | the Riverglades page at ★★ |
| Powderfuse holiday | Kezan bucket 320486, parasol 320489, shovel 320491, towel 320493, beach chair 321803 (PR:91-95) | Powderfuse (faction 2827: FAC:253) at Honored, or the Riverglades page at ★★★ |
| Palm cove | Durotar palms 201800, 201801, 201802 (PR:78-80) | the Durotar page at ★★ |
| Tide pool | anemone 201279 (GODI:1071), beach rock 201305 and barnacle rock 201284 (PR:66,63), foam texture 317230 (PR:90) | the first Tidal fish |
| Beachcomber | Azshara shells 201310, 201312, 201316, 201323 (PR:67-70) | any 5 Finds |

- **Backdrop.** The Darkspear Islands loading screen 8423398 (LoadingScreens 702: LS:54; WA:353) [V row; drawn by P7]. On the horizon, the Tuskarr turtle boat 200045 crosses with its ShipMoving animation (PR:59; BSA:262).
- **Ground and waterline.** Durotar shore sand 187040 and wet sand 187044 under the Forever c60 swamp rim 8140736 and wave 8141225 (PR:21,23,119,120) [V served; `SetTexture` on terrain files is untested: BSA:282].
- **Sound.** The Eastwind Shore kit 352864 as optional ambience through `PlaySound(kit)`, never `PlaySoundFile` (GDD:515), behind P21; never a sting (UIS:446). Effects: bubbles 4149 and splash 248020 (SVK:5992,3229).

### 3.9 Codex, Feats, orders and visits

- **Codex.** Coast pages gain a Shore row naming the families they call; it adds no star requirement.
- **Feats** (one list): the first "Lungs" fish, the first king tide, each village stage, every settler pattern, and a matched Seafoam pair. Titles in our own words.
- **Orders** may ask for a settler pair (K29 unchanged: `owner-forks.md#decided-orders-cadence-2026-12-01`).
- **Visits.** A guildmate's Shore can be the showcase in VISIT after a protocol version bump (GDD:581), with settlers sent as up to 8 display IDs inside K67's reply estimate (X:449).

### 3.10 Gates, fallbacks and what the pitch loses

- **Gates:** P31 (a Shore stage on the mixed-body bench, and `SetTexture` on the sand and rim), P24 (animations 50, 96, 100, 133, 134, 201 and 224), P23 (display scale) and P7 (the backdrop).
- **Focus 3D on the Shore:** tide-pool fish keep the actors first; settlers and bosses become round portraits (`owner-forks.md#decided-look-fallback-2026-12-01`; JV:148).
- **Cut:** the camera pan (UIS:443); the +10-level cap bands (KP:24; JF:139); crews, the frog chorus and the ×1.1 habitat bonuses (JF:140); crab diggers and the gulls' motes (JV:137); the pre-patch teaser (JV:139); Shore loot plaques inside K61, now display-only (JV:140); music file 1781896 through `PlaySoundFile` (JV:56).
- **Deferred:** the hatch run, played at the next tank open after dawn (JF:145); moulted shells (JV:144); pets you own visiting the sand (P29).

## 4. The expansions roadmap after the Shore

**The template** (X:60-71, trimmed by both verdicts). Each expansion adds exactly one habitat, one creature class that is never owned, one mark, one Codex chapter and one Feats category. It adds no currency, meter, timer or cap raise (the cap stays 50: KP:24), and no ×1.1 crumbs (JF:140). Each gate is a Keeper level of at most 50 plus one key, and every key has a fishing road (K93); accounts already past the level get the habitat at their next login, as with the Shore. Each expansion is **parked**: it is designed in full only after the previous rung's exit passes (X:533-535; JF:147; JV:143), which is **fork 8**.

| # | Expansion | Habitat | Creature class | Mark (region) | Codex chapter and mechanic | Gate (K93) | Rung |
|---|---|---|---|---|---|---|---|
| II | **Fathoms** | deep ruins below the Twilight Grotto, lit only by sheened residents (X:245) | deepkin visitors: naga, sirens, threshadons 1816 and 14390, mana ray 130113, sea snake 142288 (CDI:1350,9182,11729,12835) | Deepglow (no wild region; it mutates only in the Fathoms) | **The Drowned Archive**: first Finds raise ruin stages at 5, 15 and 30, so fished junk matters (X:246; `owner-forks.md#decided-catch-types-2026-12-01`); Drowned City subzones such as Deep Archives 17039 name the stages (AT:1395) | Keeper 40, plus a Drowned City clear, 15 Finds, or a swim to the exterior Sunken Hollow (area 17853: AT:1376; needs client probe) | R11-R12 |
| III | **Wellspring** | a moonwell where every species is Content, with no wrong-salinity ×0.9 (K62) | Tortolla's brood: the Child of Tortolla (NPC 249224 [L], display 7840: CDI:5658) and spring visitors | Moonlit (the Mount Hyjal page, uiMap 2482: UM:56) | **Spring stones**: the first catch at each named spring or fall sets a stone in the rim, keyed by area ID with a runtime name compare (X:269; needs client probe) | Keeper 45, plus 3 spring stones or the Mount Hyjal page at ★★ | R13 |
| IV | **Stormtide** | a storm chamber of moving water | bound elementals (their likenesses already exist: §2.1) and the Hydraxian emissary, Duke Hydraxis 10849, at Honored with faction 749 (CDI:7272; FAC:161) | Tempest (the Zephras Isle page, uiMap 2521: UM:57) | **Zephras callings**: the Lost One (NPC 256028 [L] → 14390) and the Gustjumpers; a squall on every 10th catch on the page, never a timed flurry (JF:141) | Keeper 50, plus Hydraxian Honored or the Zephras Isle page at ★★★ | R14 |
| V | **Beyond the Breakers** | an open-sea horizon with a drop-off; the Tuskarr turtle boat 200045 crosses it (PR:59) | giants and migrations: sighted sea giants 170, 10039 and 12812, Blightsculler 146542, shark 12192, hammerhead 2851 (CDI:105,6652,8440,13634,8302,2267) | Leviathan (no wild region; it mutates only in the Open Sea) | **Migrations**: a school crosses on every 10th catch on an open-sea page (kit 266149: SVK:7562), and a Lunker sends a giant (X:314) | Keeper 50, plus the Riverglades page at ★★★ | R15 |

- **Four rows can return early** as plain reputation, quest and raid rows (JV:143): the Hydraxian emissary as a visitor at Honored; a pirate cove decor set (wrecked rowboat 190677, rowboat 190104, anchors 197836 and 197838, ship's bell 200891: GODI:123,59,888,2556,893; pirate tavern music 362851: WA:453) keyed by Bloodsail Buccaneers standing (faction 87: FAC:84) or the Westfall page at ★★; a broken fishing basket from Mount Hyjal's quest 96561 (FF:136) [L]; and the raid crowns (§2.5).
- **Kin crosses stay in R8** (GDD:400,934) and never move behind the Moonwell (JV:141).
- **Parked ideas:** the Abyssal Window (B36), better served by a likeness in an existing chamber (JV:81); leviathan shadows (B31), which need P3 and a layer in front of the backdrop (JV:80); the parade (B12), cut (JV:78).

## 5. Signature catalogue

The 55 best boss, pet and cosmetic items. Encounter IDs are DE rows and displays CDI rows [V]; every boss → display link and NPC ID is [L] (BSA:7). "Rarity" is the regalia tier (K86): how hard the thing is to earn. "Real drop" means Blizzard's odds, floored where the addon unlocks something (K82). Rows marked P32 or "not live" are held.

| # | Item | Kind | Instance (Map) | Encounter ID(s) (DE) | Display / file ID | How it is earned | Rarity |
|---|---|---|---|---|---|---|---|
| 1 | Aku'mai's likeness | likeness; Blackfathom centrepiece | Blackfathom Deeps (48) | 2910 / 2767 / 2891 (:245,197,243) | 2837, the only silver hydra skin (CDI:2264; BSA:119) | first kill or credit before install; wakes on an Ashenvale catch | Epic |
| 2 | Ghamoo-ra's likeness | likeness; act: Ward | Blackfathom Deeps (48) | 2916 / 2761 / 2697 (:251,191,163) | 5027 (CDI:4243) | first kill | Rare |
| 3 | Lady Sarevess's likeness | likeness; a Siren-nights relic | Blackfathom Deeps (48) | 2915 / 2762 / 2699 (:250,192,164) | 4979 (CDI:4199) | first kill | Rare |
| 4 | Gelihast's likeness | likeness; act: Feed | Blackfathom Deeps (48) | 2914 / 2763 / 2704 (:249,193,165) | 1773 (CDI:1307) | first kill | Rare |
| 5 | Old Serra'kis's likeness | likeness; incursion | Blackfathom Deeps (48) | 2912 / 2765 (:247,195) | 1816 (CDI:1350) | first kill | Rare |
| 6 | Kresh's likeness | likeness; act: Ward | Wailing Caverns (43) | 587 (:88) | 5126 (CDI:4300) | first kill | Rare |
| 7 | Mutanus's likeness | likeness; centrepiece; act: Reveal | Wailing Caverns (43) | 592 (:93) | 4088 (CDI:3388) | first kill | Epic |
| 8 | Cookie's likeness | likeness; centrepiece; act: Feed | Deadmines (36) | 2746 (:176) | 1305 (CDI:859) | first kill | Rare |
| 9 | Gahz'rilla's likeness | likeness; incursion | Zul'Farrak (209) | 594 (:95) | 7271 (CDI:5433) | first kill | Epic |
| 10 | Hydrospawn's likeness | likeness; act: Sweep | Dire Maul (429) | 344 (:30) | 5489 (CDI:4418) | first kill | Rare |
| 11 | Viscous Fallout's likeness | likeness; act: Sweep | Gnomeregan (90) | 2769 / 2928 (:199,254) | 5497 (CDI:4424) | first kill | Rare |
| 12 | Rotgrip's likeness | likeness; basks ashore | Maraudon (349) | 428 (:51) | 13589 (CDI:8829) | first kill | Rare |
| 13 | Tidemistress Ca'zass's likeness | likeness; a Siren-nights relic | Alcaz Prison (2994) | 3410 (:353) | 4973 (CDI:4193) | first kill | Epic |
| 14 | Saltspine's likeness | likeness; incursion; basks ashore | Excavation Site: Wetlands (2998) | 3480 (:327) | 144209, Forever-only (CDI:13226) | first kill | Rare |
| 15 | Var'Taka's likeness | likeness; Drowned City centrepiece; cyclone kit when awake | The Drowned City (2970) | 3475 (:362) | 144487, Forever-only naga lord (CDI:13284) | first kill | Epic |
| 16 | The Primeval Elemental's likeness | likeness; kelp tender livery | The Drowned City (2970) | 3511 (:375) | 129945 or 143898, held for P32 (CDI:11709,13166) | first kill, after P32 | Rare |
| 17 | Min'loth's likeness | likeness, serpent form | The Drowned City (2970) | 3479 (:365) | serpent display ID TBD from client probe P32 (BSA:401) | first kill, after P32 | Epic |
| 18 | Gahz'ranka's likeness | likeness; dormant | Zul'Gurub (309), not live (IB:14) | 790 (:141) | 15288 (CDI:9673) | only if Zul'Gurub opens: catch a Zulian Mudskunk 19975 (ISP:10438), then the kill | Legendary |
| 19 | Steward liveries | companion looks | Blackfathom (48) · Wailing Caverns (43) · open world | 2916 set · 587 · none (no encounter row) | 5027 · 5126 · 7046 · 143766 (CDI:4243,4300,5268,13154) | kills; sightings of NPCs 13896 and 263615 [L] | Rare |
| 20 | Gleaner liveries | companion looks | Blackfathom (48) · Deadmines (36) · Wailing Caverns (43) | 2914 set · 2746 · 592 | 1773 · 1305 · 4088 | first kills | Rare |
| 21 | Umbra | gleaner livery; flexes in the cheer | The Drowned City (2970) | none (a rare with no encounter row) | 144022, Forever-only (CDI:13194) | your loot of item 286658 or 286662 (IT:31951,31947), or 5 Drowned City clears (K82) | Epic |
| 22 | Gill, the tank's angler | gleaner livery that casts when you cast | The Drowned City (2970) | none (no encounter row) | 144023, Forever-only (CDI:13195) | your loot of item 286646 or 286649 (IT:9003,27734), 5 Drowned City clears, or the Drowned City page at ★★★ | Epic |
| 23 | Lord Angler's livery | makrura valet look | open world (Dustwallow Marsh) | none (no encounter row) | 14257 (CDI:9084) | one sighting of NPC 14236 [L] (P28) | Rare |
| 24 | Tide spirit liveries | companion looks | Dire Maul (429) · Gnomeregan (90) · Maraudon (349) · open world | 344 · 2769 set · 422 (:45) · none | 5489 · 5497 · 11172 · 10849 · 14514 (CDI:4418,4424,7547,7272,9252) | kills; sightings of NPCs 13278 and 14457 [L] | Rare |
| 25 | The Blackfathom court | visitors | Blackfathom Deeps (48) | none (a placed Reliquary) | naga 4762, siren 4982, makrura 2835, turtles 1244 and 5026, threshadon 2836 (CDI:4029,4202,2262,810,4242,2263) | the Blackfathom Reliquary placed | Uncommon |
| 26 | The Drowned City court | visitors | The Drowned City (2970) | none (a placed Reliquary) | naga 4763, sirens 4974 and 4975, murloc 983, makrura 2426, crab 981, water elemental 5561 (CDI:4030,4194,4195,619,1939,617,4460) | the Sunken Hollow Reliquary placed | Uncommon |
| 27 | The Lurker of the Drowned City | the opt-in Lurker, renamed in our words | The Drowned City (2970) | any of 3474-3476, 3478, 3479, 3511 (:361-365,375) | 143835 (CDI:13163); kit 243003 (SVK:3117) | any Drowned City clear | Rare |
| 28 | Open-water sightings | visitors at half weight | open world | none (no encounter rows) | Old Murk-Eye 5243, Lady Vespira 4982, Lord Sakrasis 4910, Child of Tortolla 7840 (CDI:4335,4202,4130,5658) | target the rare outdoors (P28) | Uncommon |
| 29 | The Blackfathom Reliquary | relic set | Blackfathom Deeps (48) | the five page bosses' sets | shell 201475, statue 201452, altar 198717, carcass 201573 (GODI:916,1016,293,836) | one piece per first kill | Epic, complete |
| 30 | The Sunken Hollow Reliquary | relic set; the flagship | The Drowned City (2970) | 3474, 3476, 3478, 3511, 3479; 3475 centrepiece | chest 197063, anchor 197836, skull 201486, coral display 129916, serpent statue 190348, trident 366782 (GODI:701,888,3090,1967,3156; CDI:11699) | one piece per first kill | Epic, complete |
| 31 | The Wailing Caverns and Deadmines Reliquaries | relic sets | Wailing Caverns (43) · Deadmines (36) | 587 and 592 · 2746 | shell 201476; cargo nets 198090 and 198091 (GODI:918,1877,1861) | first kills | Epic, complete |
| 32 | Depth vistas | chamber backdrops | 13 instances (§2.4) | none (first entry) | 131823, 131882, 131833, 131885, 131850, 131835, 131872, 131841, 131886, 131863, 7963741, 7963734, 7963777 (LS rows in §2.4) | first entry; drawn by P7 | Uncommon |
| 33 | The relic banner | reveal frame | any | none | `BossBanner-BgBanner-Top`, `-SkullCircle`, `LootBanner-ItemBg` (ATL:1322,1232,1324); file 1093802 (MID:35474) | an Epic-or-better reveal, once per run | presentation |
| 34 | Rank rings for the wild | card rings | none (fishing) | none | `…-Boss-Rare-Silver-Winged` (ATL:20331), `…-Boss-Gold-Winged` (ATL:9406) | a Lunker; a Legend | Epic · Legendary |
| 35 | Reliquary emblems | chamber-trim emblems | Blackfathom · Wailing Caverns · Deadmines | none | LFG icons 136325, 136364, 136332; boss icons 236403, 236425 (MID:5631,5670,5638,7493,7514) | a complete Reliquary; P7 | Epic |
| 36 | The awakening swirl | effect | Drowned City · Blackfathom · Alcaz Prison | none | kit 2896 (SVK:5839) | an awake naga or siren likeness | with its likeness |
| 37 | Fathomlight | chamber light preset | any water instance | none | none (scene light and fog: GDD:514) | a complete Reliquary; P3 | Epic |
| 38 | Hall of Depths plaques | one plaque per page boss | every Depths page | each boss's set | portraits such as 607532, 607721, 5875506 (MID:22335,22524,125704); rings ATL:9407,9406 | kill → Bronze; page ★★ → Silver; page ★★★ → Gold | Rare · Epic · Legendary |
| 39 | The Angler's Camp | camp decor | Blackfathom (48) · Sunken Temple (109) | 2914 set · 3589 / 488 (:341,74) | rack 630748, trap 633051, hut 190430 (GODI:2517,3164,2227) | loot Blueprint: Fishing Rack 273141 or Fishing Hut 273119 (ISP:17291,17279), or 10 kills of that boss | real drop, floored |
| 40 | The Spoils shelf | loot icons for show | Blackfathom · Dire Maul · Alcaz · Drowned City | 2910 set · 344 · 3410 · 3475 | items 16784, 18299, 273883 (ISP:8976,9476,17632), 274601 (IT:30435) | your own loot receipt (P26) | the item's own |
| 41 | Lord Angler's pole | plaque and Feat of Strength | open world | none (no encounter row) | item 285094 (IT:21788) | your loot of the pole [L source] | real drop |
| 42 | Master Angler regalia | header lettering and a plaque | none | none | CharTitles 1313, mask 37 (CT:40) | any character knows the title (P29) | Legendary |
| 43 | The Onyxia crown | raid emblem, vista, Feat | Onyxia's Lair (249) | 1084 (:145) | `Raid` atlas (ATL:2264); vista 131863 (LS:8) | first kill (P30) | Epic |
| 44 | The Abyssal mark | trait 9 value | Blackfathom (48); region Ashenvale (1440) | 2910 set, for the Wake | glint kit chosen at P5 (BSA:369) | wild in Ashenvale; the Wake; mutation by the Reliquary or Ashenvale's ★★ decor | Legendary road |
| 45 | The Serpentine mark | trait 9 value | Drowned City (2970); region Stranglethorn (1434) | 3479, for the Wake | glint kit chosen at P5 | as row 44, in Stranglethorn | Legendary road |
| 46 | The Dreaming One | Depth Legend | Wailing Caverns (43) | none (fishing) | Deviate Fish 6522 (ISP:4496) on piranha 143514 (CDI:13067) | depth water, K40's trail (fork 2) | Legendary |
| 47 | The Captain's Snapper · the Pale Redgill | Depth Legends | Deadmines (36) · Maraudon (349) | none (fishing) | Longjaw Mud Snapper 6289 on Frenzy 7449; Redgill 13758 on Frenzy 15234 (ISP:4355,7719; CDI:5505,9621) | depth water, K40 (fork 2) | Legendary |
| 48 | Gill on the dock | Shore companion | The Drowned City (2970), then the Shore | none | 144023; dock 201524 (GODI:1425); FishingCast 133 (BSA:225) | Gill, once the Shore opens | Epic |
| 49 | Saltspine and Rotgrip basking | likenesses ashore | Excavation Site (2998) · Maraudon (349) | 3480 · 428 | 144209 · 13589; Sleep 100 (BSA:221) | their likenesses placed on the Shore | Rare |
| 50 | Siren nights | night visitors | Alcaz Prison (2994) · Blackfathom (48) | 3410 · 2915 set | 4973 · 4979; no Emerge (BSA:223) | a siren relic piece on the Shore, at night | Rare |
| 51 | Naga from the surf | Shore visitor | none | none | 4763 (CDI:4030); Emerge 224 (BSA:222) | the Shore's visitor roll | Uncommon |
| 52 | The murloc village | four stages | murloc-coast pages | Gelihast, Mutanus or Cookie, for the Village stage | huts 190430, 190431; altar 198717; great pearl 198719 (GODI:2227,2228,293,320); hatchlings 15393-15398 (CDI:9776-9781) | page stars, a murloc relic, a murloc likeness (K92) | Epic, at the Elder's seat |
| 53 | The walking Deviate | a bred "Lungs" fish | Wailing Caverns water, or any page with carriers | none (fishing and breeding) | Deviate Fish 6522 on piranha 143514, Walk without Swim (BSA:241) | breed two Tidal copies | Epic |
| 54 | The dark-diamond crab | Shore settler | none | none | 147042, Forever-only (CDI:13771) | the first matched Seafoam pair | Epic |
| 55 | The Tuskarr turtle boat | Shore horizon | none | none | fileID 200045 (PR:59) | the Shore | cosmetic |

## 6. New constants (K71-K93)

All values are provisional and DEFAULT (unconfirmed). They join the K-table in `Data/Costs.lua` (GDD:130) and are retuned only there. K101-K115 belong to KP (KP:313).

| K | Constant | Value (provisional) |
|---|---|---|
| K71 | Detection and credit | A kill is `ENCOUNTER_END` with `success == 1`, guarded by `issecretvalue`, confirmed by isKilled. Keyed on the boss's whole encounter-ID set (bossKey = its lowest ID); a page on `"i" .. instanceID`. Credit once per account. Toasts and reveals wait until out of the instance and out of combat; one summary line on leaving |
| K72 | Likeness | longest side = 2 × the chamber's largest resident, at most 0.6 of the scene width, from `GetActiveBoundingBox`; one on view per chamber; 1 actor (K34); 8 Comfort as a centrepiece (K36); a round portrait under Focus 3D and in the icon tank |
| K73 | Apparitions | all apparitions together take at most 1 visitor roll in 5, each replacing a roll; bosses split that share evenly, ×4 in the chamber showing their Reliquary, ×3 after their line's first matched pair, ½ for a sighted open-water rare; a visit lasts 10 played min; one per chamber at a time |
| K74 | Boss acts | one per visit, in place of the K30 gift: Sweep (gather settled motes once) · Feed (basic food to hungry fish once) · Ward (no Lurker during the visit) · Reveal (one hidden trait on one resident). Nothing else changes production |
| K75 | Homecoming | one arrival per run: the run's newest likeness plays at the next tank open out of the instance and out of combat; at most 4 s, a click ends it; the run's other new likenesses join unplaced |
| K76 | Awakening | a new likeness is dormant until the account's next confirmed catch on its home page or in its depth water; one credited from before install wakes at once if the Codex holds a catch there |
| K77 | Depths stars | ★ every page boss defeated: 0 Glimmer, counts toward no zone total · ★★ 25 live catches in its water (home page or depth water) plus every depth species shown · ★★★ its Depth Legend in depth water or a Lunker on its home page, either road on every page; a Lunker-crowned ★★★ is no Legend for K58. ★★ and ★★★ pay K12 at the home page's band |
| K78 | Hall of Depths | one plaque per page boss; frame Bronze (kill) → Silver (page ★★) → Gold (page ★★★); portrait from the kill, silhouette before it; kill and loot plaques outside K61; fished plaques inside K61 |
| K79 | Reliquary | the K65 relic set of a water instance: one piece per page boss (at least 2), the likeness as centrepiece, the court as its visitors; complete = a K36 set (+5 %), nothing more. Dry dungeons keep K65's 2 pieces |
| K80 | Boss marks | on its home page a boss mark replaces Starlit, at a wild copy frequency of 0.006 (K49); mutation 0.2 % of roe in a chamber holding its complete Reliquary or its home page's ★★ decor piece, guaranteed by the 500th (K17); a matched pair +12 (K14) |
| K81 | The Wake | each kill of a boss on a marked page banks 25 catches, up to 50 per page; during it a home-page catch's single-copy carrier chance is ×3; never two copies; spent only by catches; no expiry; shown in one trip-summary line and on hover |
| K82 | Tank-side floors | the rare trail: 5 Drowned City clears unlock Gill's and Umbra's liveries · blueprint decor: 10 kills of the dropping boss · Lord Angler's livery: 1 sighting. All shown on hover only |
| K83 | Kill economy | 0 Glimmer for any kill, sighting or credit before install (as K70); Keeper XP per KP's K104-K105 (30 a boss, 60 a final boss, 60 a raid boss, banked) |
| K84 | Sightings | the sighting ledger is capped at 200 (as K44's caps); a sighted rare visits at ½ an apparition's weight; giants longer than 8 yd visit as portraits only |
| K85 | Depths Feats | points 1-4 as K103; fishing and breeding Feats pay XP at once, kill and sighting Feats bank it (K104); titles cosmetic; none counts toward a power threshold |
| K86 | Regalia ladder | Uncommon a line · Rare the run's summary line · Epic a row-18 toast (31578) or the relic banner · Legendary the legendary toast (63971) · Heirloom one ledger line. At most one reveal per run |
| K87 | Social payloads | HELLO +3 B (crest index, Depths count); VISIT reply +8 B (placed likeness, Reliquary page); FEED first-likeness lines batched as K67 |
| K88 | The Shore | opens with the level-35 deed (K108) holding 2 free tide-pool slots; tide pools 2 → 4 → 6, priced by `tools/pacing.lua`; its own Comfort budget 10 / 16 / 22 per Shore level (as K36); a complete Shore set +5 % for tide-pool residents |
| K89 | Tides | high tide flows in over 60 s once K46 is true and ebbs over 60 s after it lapses; a king tide lasts 60 s on a Lunker or Legend; cosmetic |
| K90 | Settler call | 50 catches on a page call one pair of each family it lists, if that family's place stands; otherwise the pair visits once (K30). Settlers never eat, sulk, shed Glimmer or breed |
| K91 | Tidal and Seafoam | Tidal wild copy frequency 0.005 on curated marsh and coast pages, 0 elsewhere; Seafoam as K80 on coast pages carrying no boss mark, mutating only in tide pools |
| K92 | Murloc village | Camp: any murloc-coast page at ★ · Hamlet: 3 at ★★ · Village: a murloc relic piece or 6 at ★★ · Elder's seat: any murloc likeness |
| K93 | Later habitats | gates Keeper 40 / 45 / 50 / 50 plus one key each, every key with a fishing road; capacity 4 / 6 / 8 (as K26's later chambers); no cap raise, no currency |

## 7. Milestone placement (amends GDD §14)

### 7.1 What moves where

The GDD's rule holds: every rung is client-loadable, stub-verified at merge and client-verified only at its exit, and each exit uses only what its rung builds (GDD:872). Below, only the additions are listed; the rest of each rung stands. The recommended split is **fork 4 A**: the Depths core finishes v1.0 in R7, their fishing half follows in R8, and the Shore comes after.

**R2 Keeper's Ledger** (GDD:889). *In, added:* rank rings for the wild on Lunker and Legend cards in 2D (ATL:20331, ATL:9406). No exit change; the rings ride UIS's atlas probe (UIS:574).

**R4 Bodies** (GDD:903). *In, added:* the same rings on 3D badges.

**R6 Ecosystem** (GDD:917).
- *In, added:* the apparition visitor class and its four acts (data rows calling Sweep, the steward's feed, the tide spirit's ward and the ray seer's reveal); the likeness actor with its dormant state and its portrait fallback; the boss-ring card frames. Nothing unlocks a boss yet, so a debug grant stands in, as `/aquarium fast` does (GDD:883).
- *Gate, added:* P23, P25.
- *Done when, added:* a debug-granted likeness renders as one actor in K34, becomes a portrait under Focus 3D, and wakes on the next debug catch; a debug apparition sweeps the floor once and leaves after 10 played minutes.

**R7 Azeroth Feeds, completing v1.0** (GDD:924).
- *In, replacing "dungeon relics":* the §2.0 detection stack, which replaces the loot-a-boss fallback; K65 relic sets for every first clear, as Reliquaries in water instances; the Depths chapter with ★, ★★ in home water and ★★★ by a home-page Lunker; likenesses with homecoming and awakening; apparitions with acts and incursions; liveries from kills; the Hall of Depths; credit from before install; the Lurker renamed; vistas; the relic banner and regalia ladder; Feats of the Depths; open-water sightings if P28 passed; the Onyxia crown if P30 passed.
- *Out:* boss marks and the Wake, depth water and Depth Legends, Gill and the cheer, Spoils and the Angler's Camp, guests, the crest and VISIT fields (all R8); Gahz'ranka (not live).
- *Gate:* P26 (the one dungeon run, absorbing P13's encounter half), P27 for credit before install, P32 for the held displays, P28 and P30 for their rows only; P7 for vistas.
- *Done when (client-verified):* one Blackfathom run captures `ENCOUNTER_END` with success for each page boss and records which ID set fired, and keying by whole set credits it either way. On leaving, one summary line appears, the Depths page shows ★ and the Hall's plaques show Bronze; at the next tank open Aku'mai's likeness arrives once, dormant, and the run's relic pieces sit in the decor inventory. The owner's next Ashenvale catch wakes it. `/reload` keeps it all, and the capture holds the `depths` table with its schema bump and migration. If P27 passed, a second character's first login credits its earlier clears once, with the heirloom tag.
- *Anchors:* `owner-forks.md#decided-beyond-fishing-2026-12-01`, `owner-forks.md#decided-tank-scope-2026-12-01`, `owner-forks.md#decided-ground-rules-2026-12-01`, `owner-forks.md#decided-look-fallback-2026-12-01`. DEFAULT: every Depths mechanic and K71-K87.

**R8 Paragons and Seasons, after v1.0** (GDD:933).
- *In, added:* boss marks, the Wake, mutation sites and "the line calls its master"; depth water, Depths pages from instance catches and Depth Legends (fork 2 A); Gill with his three roads, and the cheer; the Spoils shelf and the Angler's Camp with floors; guests and Master Angler regalia (fork 10); the crest, VISIT likeness fields, FEED lines and depth derbies; the Hyjal Summit and Barrow Deeps crowns once their IDs exist; Gahz'ranka only if Zul'Gurub opens.
- *Gate, added:* P5 for glints; P24; P26's loot and fishing-window parts; P29; P30; P8 and P20 for the showcase.
- *Done when, added:* a home-page catch during a Wake prints its countdown line; a matched Abyssal pair, bred with debug day-advance on a test build, draws its boss's apparition to circle it; Gill casts on the owner's next cast; under fork 2 A, a catch inside Blackfathom lands on its Depths page tagged instanceID 48.

**R9 The Shore I, "The Waterline"** (after R8).
- *In:* the Shore tab and scene; tides and the king tide; tide pools with Darkclaw; the Tidal value and Seafoam; settlers and places (fork 7); the six Shore sets; the Focus 3D order; the K108 deed.
- *Out:* the village, bosses ashore, Gill on the dock, Siren nights, Shore visits (R10).
- *Gate:* R8 shipped; P31, P24, P7.
- *Done when (client-verified):* the owner opens the Shore through its deed (or at the next login past level 35); a cast brings the tide in and it ebbs after the fishing window lapses; a page's 50th catch brings a settler pair to a placed rock, or a single visit without one; `/reload` keeps it; the capture shows the schema bump and its migration.
- *Anchors:* `brief.md#decided-brief-2026-12-01` (expansion in mechanics and theme), `owner-forks.md#decided-fish-look-2026-12-01`. DEFAULT: the Shore entire.

**R10 The Shore II, "The Village".**
- *In:* the murloc village; likenesses ashore (basking, emerging, sirens swimming up at night); Gill on the dock; relics on the sand; Shore Feats; the Shore as a VISIT showcase after a protocol bump.
- *Gate:* P24; P8 and P20 for visits.
- *Out:* the hatch run, moulted shells and owned pets on the sand (deferred: §3.10); expansions II-V (§4).
- *Done when (client-verified):* a village stage advances on a page star; a placed Saltspine likeness basks at low tide; Gill casts from the dock on the owner's cast; with a siren relic on the sand, a siren visits at night (debug clock allowed).
- *Anchors:* `brief.md#decided-brief-2026-12-01`, `owner-forks.md#decided-social-2026-12-01` (Shore visits). DEFAULT: the Shore entire.

**R11-R15, parked** (§4): Fathoms R11-R12, Wellspring R13, Stormtide R14, Beyond the Breakers R15. Each is designed in full only after the previous exit passes (fork 8).

### 7.2 Probes this addendum adds (P23-P32)

These numbers supersede the Shore pitch's own P23-P33 (X:477-487).

| P | Probe | How | Needed by |
|---|---|---|---|
| P23 | Does `SetModelByCreatureDisplayID` apply a display's scale? Compare `GetActiveBoundingBox` for 1305 against 4088, and 15595 against the adult shark 12192 (BSA:402) | a ModelScene test | R6 |
| P24 | Animations in a ModelScene: `HasAnimation` on a PlayerModel for 50, 69, 82, 94, 96, 100, 133, 134, 201 and 224 on displays 144023, 144022, 144209, 4763, 2428 and 129945, then `SetAnimation` in a ModelScene (BSA:403) | uiprobe | R6, R8, R9-R10 |
| P25 | Kits on the carrier 11686: 2896, 270748, 285616, 270974, 249498, 243003, 55751 (BSA:406) | bench tint panel | R6 |
| P26 | The one dungeon run: every `ENCOUNTER_*` argument with its secrecy, which Blackfathom set fires, isKilled, `CHAT_MSG_LOOT` inside, and a fishing window inside tagged with instanceID (SIG:228-271) | capture | R7, R8 |
| P27 | Login reads: Legacy criteria 62031-62035, 64016-64020, 684 and 64030; `GetStatistic` 6137, 15028 and 1098 (SIG:257-261; ACH:299-303,384-388,69,207,218,146) | login capture | R7 |
| P28 | An open-world rare: `UnitCreatureID` on target or mouseover, and which event fires, near Lord Angler at Tidefury Cove (area 517: AT:465) (C:477) | capture | R7 |
| P29 | `IsTitleKnown(37)`; `C_PetJournal.GetNumPets` and one `GetPetInfoByPetID` row, out of combat (C:475-476) | login capture | R8 |
| P30 | A raid's `ENCOUNTER_END` payload and secrecy; Hyjal Summit and Barrow Deeps IDs from a DungeonEncounter re-fetch after 9 Dec (SIG:147,274) | capture, re-fetch | R7, R8 |
| P31 | A Shore stage on the mixed-body bench inside K34, and `SetTexture` on sand 187040, rim 8140736, wave 8141225 and backdrop 8423398 (BSA:405) | bench, texture panel | R9 |
| P32 | `/aquarium models` over §5's displays; a screenshot of 129945 against 143898; Min'loth's serpent display read by targeting NPC 260274 and calling `GetDisplayInfo` (BSA:400-401); `GetRealZoneText` on the ten page Map IDs before entry | models, target read | R7 |

## 8. Risks

| Risk | Mitigation |
|---|---|
| "Go crazy" against the lean rule (`brief.md#decided-lean-progression-2026-12-01`) | Breadth arrives as data rows on existing surfaces (JV:31): one Codex chapter, no currency, meter, timer or daily; the Shore is the only new system; the roadmap is parked; cut lists in §2.1, §2.7, §3.10 and §4 |
| Signal facts come from a third-party probe of build 70862, in party instances only; no raid probed (SIG:14,32) | Whole-set keying; P26 before R7's exit; raids are cosmetic and wait on P30 |
| Which encounter-ID set fires in Blackfathom, Sunken Temple and Gnomeregan (SIG:13; IB:127-131) | Credit any ID of the set (K71); P26 records which fired |
| Instance fishing is unobserved and dungeon species are unknown (SIG:15; IB:297) | Home water always counts; Observed-only Depths pages; fork 2 |
| Boss → display links are [L] and CMaNGOS-derived; the Primeval Elemental and Deathless Guardians conflict; Min'loth's serpent display is unknown (BSA:137,156-157; IB:300) | P32 before those rows ship; held rows; portraits |
| Display scale and animation playback in a ModelScene are unknown (BSA:200,242) | Bounding-box scaling; request only animations a model has; Stand plus a motion path; P23, P24 |
| K34's one actor budget, shared by fish, likenesses, apparitions, kits, decor and a busy beach (GDD:173) | One likeness per chamber, one apparition at a time, the cyclone kit only on naga and sirens; Focus 3D keeps fish first; P31 for the Shore |
| Listed art may not draw: Encounter Journal portraits, emblems, loading screens, reef cards (BSA:336; WA:374) | P7; `SetPortraitTextureFromCreatureDisplayID`; the water gradient |
| Pure anglers feel locked out | Every powered row has a no-dungeon road (§2.9); marks are wild from day one; Gold-framed silhouettes |
| Dungeons crowd out fishing | Kills pay 0 Glimmer (K83); apparitions replace rolls (K73); kill XP waits behind catches (KP:26) |
| Real drops read as gambling | The addon rolls nothing; floors on hover (K82); fork 5 |
| Toast spam after a six-boss run | One summary line; one arrival and one reveal per run (K75, K86); UIS's one-toast rule (UIS:447) |
| Trade dress: My Aquarium unlocks dungeon "ornaments" on a final-boss kill (CA:98) [V]; lore names as strings | Per-boss pieces keyed by encounter sets, fishing tiers and living likenesses; names read at run time or written in our own words; "ornament" never appears |
| Hotfix drift: Forever gear is missing from ItemSparse (IB:36), and the raids add rows after 9 Dec | Key on IDs; read names at run time; re-fetch DungeonEncounter each patch (SIG:274) |
| Credit before install is unprobed: secrecy, which criteria set is live (SIG:196,207) | It is a bonus; live kills always work; P27 |
| Coherence with KP, itself DEFAULT: kill XP, the level-35 deed, Feat points | This addendum sets no XP of its own and follows K103-K105 and K108; the consolidation pass reconciles both (`brief.md#decided-lean-progression-2026-12-01`) |
| The relic banner has no UIS row yet (UIS §2) | Proposed as a new row under UIS's rules; until accepted, Epic reveals use row 18 |
| Zul'Gurub and a 2027 raid are unannounced (IB:167) | Hidden until live; no Feat can become unfinishable |

## Forks for the owner

Each fork lists its options; the recommended one is first and marked. Until the owner answers, the design follows the recommendation as DEFAULT (unconfirmed).

1. **Bosses as tank members** (C:460; B:544; JV:191).
   - **A. Likenesses** *(recommended)*: one living, never-owned boss per chamber on view, plus apparitions (unplaced likenesses visiting) and liveries on your companions. The terms are "likeness", "apparition", "livery" and "Reliquary". A likeness is not a fish, so Pillar 1 holds (GDD:87).
   - B. Visitors and liveries only: no boss lives permanently in a chamber, and each Reliquary's centrepiece becomes a statue.
   - C. Owned boss residents with their own slots. This breaks Pillar 1 and adds a system.
2. **Catches made inside an instance** (IB:298; B:545; C:461; JV:190).
   - **A. They count at catch time, while the sim stays paused** *(recommended)*. Depth water fills Observed-only Depths pages and hosts Depth Legends.
   - B. They don't count. Depths ★★ and ★★★ use home water only, and there are no Depth Legends.
3. **Every clear's relic set, and its power** (JV:192; C:462).
   - **A. Every first clear keeps its K65 set; in water instances it becomes a Reliquary with one piece per page boss; complete, it gives K36's +5 % like any set** *(recommended)*.
   - B. As A, but Reliquaries are purely cosmetic: no +5 %.
   - C. Pieces only for water bosses and nothing for dry dungeons, as the cosmetics pitch had it. This narrows `owner-forks.md#decided-beyond-fishing-2026-12-01`.
4. **When the Depths ship** (B:549).
   - **A. The core in R7, completing v1.0; the fishing half in R8; the Shore after** *(recommended)*. R7 already promised dungeon relics (GDD:924).
   - B. Everything after v1.0, in R8. v1.0 ships sooner with the GDD's plain K65 sets.
   - C. Everything in R7, which delays v1.0.
5. **Real drops as a cosmetic chase** (C:464).
   - **A. The addon rolls nothing; any tank unlock tied to a real drop (Gill, Umbra, the camp decor) also has a kill-count floor shown on hover; only the loot's own plaque and zero-point Feat stay real-drop** *(recommended)*.
   - B. Floors on everything, those plaques and Feats included.
   - C. Nothing unlocks from a real drop.
6. **Boss marks and the Wake** (JV:83,195; B:504).
   - **A. Five boss marks, wild on their home pages from day one; each kill banks a Wake of 25 catches at ×3** *(recommended)*.
   - B. The same marks with no Wake, so kills add nothing to bloodlines.
   - C. Marks exist only after the kill, with the pitch's ×10 Wake. That locks fishing collectibles behind kills (JF:44).
7. **Shore settlers** (X:511; JV:194).
   - **A. Called by catches, kept by places, never owned** *(recommended)*.
   - B. Owned and bred, with a Pattern trait. That needs a second record type, a wire bump and a migration, and bends Pillar 1.
   - C. Visitors only, with no settlers.
8. **How far the expansions go** (X:533).
   - **A. Build the Shore (R9-R10); keep Fathoms, Wellspring, Stormtide and Beyond the Breakers parked until each previous exit passes** *(recommended)*.
   - B. Commit to the whole five-expansion arc now.
   - C. The Shore only, with no roadmap.
9. **Raids with no water boss** (B:547; C:466; X:539).
   - **A. Raid crowns: a conquest Feat, a vista and an emblem; no page, no likeness, no power** *(recommended)*.
   - B. Nothing until an aquatic raid opens.
10. **Reading your WoW collections** (C:465).
    - **A. Read-only: aquatic pets in the pet journal visit as guests, and a known "Master Angler" title gilds the tank header** *(recommended)*.
    - B. The addon reads neither the pet journal nor titles.
