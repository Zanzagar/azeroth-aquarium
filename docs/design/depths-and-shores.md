# Depths and Shores: dungeons, raids, bosses and tank expansions

Date: 2026-12-01; round 3 applied 2026-12-07 · Status: draft addendum to gdd.md for owner review

## How to read

- **What this is.** The owner asked, verbatim: "Do dungeons and raids tie into the progression system as well? I am wondering about, say, aquatic bosses and their role as tank members, pets, etc, rare cosmetics. Go CRAZY with this idea I want everything thematic to be able to bolster the tank idea. We can even think about later "Expansions" where there is an adjacent shore to the tank for amphibious lads". This addendum answers it. It amends GDD §6.7 (Codex), §6.8 (visitors, companions, decor), §6.9 (the dungeon row) and §14 (the ladder), and sits beside the Keeper's Path draft (KP), whose XP rules it follows. It was written for the consolidation pass that `brief.md#decided-lean-progression-2026-12-01` names.
- **Status of every line.** An owner decision is cited by its anchor. Everything else is **DEFAULT (unconfirmed)**, so no `Decided:` trailer may point at it (`D/README.md:8-9`). Every number is provisional. Where a good idea would bend an owner decision, it is a fork, not a default.
- **Tags.** **[V]** VERIFIED: a wago.tools DB2 row for build 1.60.1.71139, Blizzard's Forever UI source, or a primary code line re-read. **[L]** LEAD: addon data (DBM, Curator, AtlasLoot, QuestieDB, OneCast), wikis, guides, forum reports. **[I]** INFERRED. A cited research or pitch line keeps its own tag. Untagged sentences are this addendum's design.
- **Signal facts** come from ForeverAPI's probe of build 70862, in party instances only (SIG:32). They are [V] for that probe, never "client-verified" for us, and no raid has been probed (SIG:14).
- **IDs are labelled by type** (NPC, display, encounter, item, fileID, kit, Map, area, uiMap), because the spaces collide: display 4829 is a sea turtle, NPC 4829 is Aku'mai (IB:145; B:14). Encounter, display, item, file and kit rows are [V]. NPC IDs and every boss → display link are [L] (BSA:7; IB:29-37). Forever gear missing from ItemSparse has a [V] Item row and an [L] name (IB:36). A missing ID reads "ID TBD from <source>".
- **Shipped strings.** Boss names are read at run time from `encounterName` (or `GetInstanceLockTimeRemainingEncounter`) and cached for display only, never as keys (SIG:107,219). Everything else is in our own words. No lore name becomes a label or a title, and no Insaniquarium name or art is used (AG:39-41; JF:153).
- **New codes.** This doc's block is K71-K100, K71-K93 in use (§6); `keepers-path.md` owns K101-K115 (KP:313). Probes P23-P32 (§7.2), as amended by consolidation.md §4.2, continue GDD's P1-P22 (GDD:786-813) and **supersede the different P23-P33 that the Shore pitch used** (X:477-487). Pitch ideas keep their own numbers: bestiary B1-B36, cosmetics C1-C36, expansions X I-1 to A-3.
- **Citations** are `ALIAS:line`. Lines of gdd.md (GDD) and keepers-path.md (KP) are as of commit `f53d9cc`; the consolidation pass moves them. Every DB2 alias is a wago.tools export, `https://wago.tools/db2/<Table>/csv?build=1.60.1.71139`, fetched by the research topics or the design pitches (UM, FAC), all from wago.tools for 1.60.1.71139. I re-checked every encounter, display, item, file, kit, atlas, area, uiMap, title, achievement and faction ID cited here with `/home/corey/.cache/azeroth-aquarium-scratch/depths-and-shores/tools/idcheck.py` [V]; its line numbers are physical CSV lines (`grep -n` style).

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

Aliases are local to this doc.

## Summary

- **Yes: dungeons and raids feed the tank, and fishing tops everything they give.** The rule is **kills open doors, catches fill rooms** (B:9). A kill unlocks a boss's look, its visit, its relic and a page; casts earn everything that has power, and every page's ★★★.
- A boss joins the tank one way: its **likeness**, placed in a chamber or, unplaced, visiting through the visitor roll. Bosses and rares without a likeness lend **liveries** to companions you already run. None is an owned fish.
- **The water remembers.** A new likeness arrives dormant and stone-grey, and wakes on your first catch in its home water (C:230).
- Each water instance gets a page in the Codex's Depths world. Its stars are fishing stars: ★★ for 25 catches in its water, ★★★ for its Depth Legend or a home-page Lunker. Boss progress shows as portraits on the page and as Reliquary pieces.
- **Every clear still pays.** Each first clear of any dungeon keeps its K65 relic set (GDD:204). A dungeon with water bosses turns that set into a **Reliquary**: one piece per boss on its Depths page, with a likeness as centrepiece (§2.4).
- **Rare cosmetics with honest odds:** vistas (each instance's relic backdrop), boss rings, crest emblems and the Angler's Camp. Real drops get kill-count floors, shown on hover (`brief.md#decided-lean-ups-2026-12-01` for the hover).
- **Lean.** No currency, meter, window, timer, daily or cooldown. New here: likenesses, Reliquaries and the Shore. The rest are data rows on surfaces the GDD has (the visitor table, the Codex, Feats, the Trophy Wall).
- **The Shore** opens with the Keeper's level-35 deed (KP:209), after v1.0 (R11-R12). The tide comes in while you fish, a Lunker sends a king tide up the beach, your catches call crabs, turtles and crocolisks to the places you build, fish with lungs walk the flats, and amphibious bosses come ashore (§3).
- **After the Shore**, expansions follow one template (§4).
- **Forks** were resolved as defaults in consolidation.md §7; the owner's round 3 put the Depths right after v1.0, as R9 (`owner-forks.md#decided-depths-after-v1-2026-12-07`).

## 1. Vision: the water remembers its masters

**How the Depths bolster the tank.** Forever already ties dungeons to fishing: Gelihast drops the Fishing Rack blueprint, Jammal'an reportedly drops the Fishing Hut, and Gahz'ranka is a boss you fish up (IB:13-14) [V names; L sources]. This addendum makes that tie the spine of everything a dungeon gives.

1. **A kill brings the boss home.** The account's first kill of a water boss sends its likeness to the tank in one short homecoming beat, the next time you open the window outside the instance and out of combat.
2. **Your rod wakes it.** The likeness stays stone until you catch a fish in its home water, the zone page around the instance's entrance.
3. **The boss's water becomes a destination.** Its page's stars, its mark, its Depth Legend and its Lunkers all come from casts.
4. **The tank celebrates your fishing.** Boss liveries cheer Rare-or-better catches, Gill casts when you cast, and the Shore's tide follows your line.
5. **Collections read like WoW's.** Reliquaries per instance, Feats with titles, vistas and boss rings, all in Blizzard's own art (UIS:5).

**How fishing stays central** (`owner-forks.md#decided-beyond-fishing-2026-12-01`: other activities are inputs, not replacements; "never required" is the GDD's DEFAULT, gdd.md:563).
1. **No owned, powered thing comes from a kill.** Kill-only rewards are cosmetic; powered rows (marks, Legends, sets) each have a road with no dungeon at the same ceiling (GDD:563).
2. **Every Depths star and every awakening needs a cast.**
3. **Dungeons add no Glimmer an hour.** Kills pay no Glimmer (K83), visiting likenesses replace visitor rolls rather than adding them (K73), and kill XP waits in KP's Wayfarer bank, which pays out only as catches earn XP (KP:26,134-135).
4. **Marks ride only on caught or bred fish.**
5. **A pure angler can finish everything that has power**, and can reach every page's ★★★ without fighting its bosses.

**What the Depths never do.** Add a currency, a meter, a timer, a daily, a cooldown or a pop-up (`brief.md#decided-lean-progression-2026-12-01`); make a dungeon or raid required; give a raid power; make a boss an owned resident; roll anything without the decided bad-luck protection (`owner-forks.md#decided-ground-rules-2026-12-01`); key on enemy names or GUIDs (SIG:11).

**Owner decisions this keeps.**

| Decision (anchor) | How this addendum keeps it |
|---|---|
| `brief.md#decided-brief-2026-12-01`, `brief.md#decided-gdd-plan-2026-12-01`, `owner-forks.md#decided-depths-after-v1-2026-12-07` | Fishing-centred; mechanics only from the Virtual Tank; WoW assets by ID; the Living Tank spine is untouched; v1.0 stays R1-R7 with the GDD's plain K65 sets, and the Depths come right after, as R9 |
| `owner-forks.md#decided-tank-scope-2026-12-01` | A kill, sighting or loot receipt on any character counts once, for the one account-wide tank; Legacy criteria are account-flagged (SIG:16) [V data] |
| `owner-forks.md#decided-fish-care-2026-12-01` | Likenesses (placed or visiting) and settlers never harm, take or remove anything; nothing owned leaves |
| `owner-forks.md#decided-fish-look-2026-12-01`, `owner-forks.md#decided-look-fallback-2026-12-01` | Every boss is one actor in K34's one budget; under Focus 3D, showcase fish stay 3D and bosses become round portraits; the icon tank shows portraits |
| `owner-forks.md#decided-away-2026-12-01`, amended by `owner-forks.md#decided-screensaver-idle-2026-12-01`; `owner-forks.md#decided-afk-choice-2026-12-07` | Nothing else runs offline or while AFK; only the bounded watch counts (idle-progression.md §2.1). Boss content adds no idle income. The in-game Watch view shows placed likenesses; the companion shows them only if its export carries them and our own art exists, which is not in its first version |
| `owner-forks.md#decided-social-2026-12-01`, `owner-forks.md#decided-social-fallback-2026-12-01` | The social side rides on HELLO, VISIT and FEED (§2.8), with the decided watch-only and token fallbacks |
| `owner-forks.md#decided-catch-types-2026-12-01` | Fished trophies count on the Trophy Wall; loot and kill recognitions are Feats of Strength |
| `owner-forks.md#decided-beyond-fishing-2026-12-01` | Every dungeon clear unlocks rare decor, a visitor and a theme (K65 kept for all 28 dungeon maps); never required |
| `owner-forks.md#decided-breeding-2026-12-01` | Boss marks are values of trait 9 and Tidal of trait 12, on the existing engine with no wire change |
| `owner-forks.md#decided-ground-rules-2026-12-01` | No loot boxes or gambling; the addon rolls no loot; real-drop unlocks get floors; not My Aquarium's "ornaments" (§2.4) |
| `owner-forks.md#decided-food-pantry-2026-12-01` | A boss's feeding act gives basic food only, never a premium serving |
| `owner-forks.md#decided-session-length-2026-12-01` | The Shore's paid tiers are priced by `tools/pacing.lua` to fit 2 h a day (GDD:362) |
| `owner-forks.md#decided-keep-rule-2026-12-01` | Unchanged: Tidal and mark carriers are kept by the Keep rule's "Ask me" or found by Study |
| `brief.md#decided-level-progression-2026-12-01` | Kill XP, retro credit and the Shore's deed follow KP (K104, K105, K108) |
| `brief.md#decided-blizzlike-ui-2026-12-01`, `owner-forks.md#decided-ui-style-amendments-2026-12-07` | Toasts one at a time, no camera move, no music sting, no `PlaySoundFile` (UIS:442-449); the Shore's tides are ambient scene states, outside the 1.5 s rule (§3.2) |
| `brief.md#decided-lean-progression-2026-12-01`, `brief.md#decided-lean-ups-2026-12-01` | One Codex world, data rows, no new currency; the Depths' feats join the one Feats list; floors and pity live in tooltips |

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
| Quests, reputation | `QUEST_TURNED_IN` plain 53/53; `C_Reputation.GetFactionDataByID` plain | SIG:172,176 [V] | P13 at 71139 for reputation: built to pass, with the labelled wait only if it truly fails (`owner-forks.md#decided-round2-confirmed-2026-12-07`) |
| Titles | `IsTitleKnown(37)` only, for feats FS1's credit; the pet journal is not read | C:64 [V code] | P29 |

- **Never used:** enemy names or GUIDs inside instances, `PARTY_KILL` and `UNIT_DIED` GUIDs, boss yells, the combat log (SIG:11,222). This **replaces GDD §6.9's "loot-a-boss fallback"** (GDD:559), which cannot credit anything in Forever dungeons (SIG:156) [V data, I verdict].
- **Keying (K71).** A boss is keyed by its whole encounter-ID set, because Blackfathom has three sets and which fires is unprobed (SIG:13) [V/L]; its key is the set's lowest ID. A Depths page is keyed `"i" .. instanceID`, so it can never collide with a zone page's ID (gdd.md §6.7; B:80) [I].
- **Timing.** A kill is recorded at once; its toast and homecoming wait until the player is out of the instance and out of combat (GDD:240,286). Leaving an instance prints one summary line, built like the trip summary (K48): "Blackfathom Deeps: 3 water bosses (2 new)".
- **Sends** wait while the Chat or Encounter restriction is active and inside instances (SIG:84,223; GDD:597).

### 2.1 Boss residents, companions and visitors

Owned residents stay caught or bred fish (design rule 1, gdd.md §2). A boss joins the tank as one form, its likeness, in two states: placed, or visiting. None takes a display slot, eats, sulks, produces or breeds.

| Form | How you get it | In the tank | Power budget | Signal · gate |
|---|---|---|---|---|
| **Likeness** (C15) | the account's first kill of a boss on §5's likeness roster (rows 1-18), or credit from before install | the boss's own model at tank size, alive in the chamber you place it in; one on view per chamber | none of its own. As a Reliquary's centrepiece it completes a K36 set (§2.4) | `ENCOUNTER_END` · P23, P24, fork 1 |
| **Likeness, visiting** (was the apparition; B5) | any likeness not placed | visits through the visitor roll for 10 min and performs one act | replaces a visitor roll and its gift; adds no income (K73, K74) | the roll (K30) · fork 1 |
| **Livery** (B15 = C17) | a kill, a sighting or a loot receipt with a floor, for a boss or rare with no likeness | a boss body worn by a companion you already own; job, slot and price unchanged (GDD:528) | none | as its source · P23 |
| **Relic visitors and sighted rares** (C6, C18) | a placed Reliquary; a sighted open-water rare that lends no livery | rows of the one visitor table (gdd.md K30), tagged relic or sighting | the K30 gift; first-visit XP for relic rows only (gdd.md K28) | the roll; `UnitCreatureID` · P28 |

**Likenesses: the boss at home.**
- **Never a resident.** It has no slot, food, mood, production, breeding or Codex species row, so "every fish is one you caught" holds (GDD:87). A likeness may live in a chamber (fork 1 A, the default: consolidation.md §7.2).
- **Size and cost (K72).** The model is scaled at render time from `GetActiveBoundingBox()`, as Blizzard scales its own Baby Shark (display 15595 at CreatureModelScale 0.2: CDI:9929; BSA:194) [V]. Whether `SetModelByCreatureDisplayID` applies a display's own scale is unknown (BSA:200), so P23 compares displays 1305 and 4088, the same murloc model at ×1.3 and ×4 (CDI:859,3388) [V rows].
- **One on view per chamber, one actor.** It counts in K34's single budget (GDD:173). It moves only with animations its model has: turtles swim, naga can Emerge, the kelp elemental only stands, submerges and emerges (BSA:222,228) [V present]; playback in a ModelScene is P24.
- **Fallbacks** (`owner-forks.md#decided-look-fallback-2026-12-01`). Under Focus 3D, the showcase fish keep the actors and a likeness becomes a round portrait on a plinth, drawn with `SetPortraitTextureFromCreatureDisplayID` (BSA:202) [V dump; A in RareScanner]. The icon tank does the same.
- **Held until P32 settles them** (the owner compares 129945 and 143898 in `/aquarium models` and reports which the live boss uses): the Primeval Elemental (display 129945 per DBM against 143898 per Curator: BSA:137) and Min'loth's serpent form (display ID TBD from client probe P32: BSA:157,401). If the Primeval Elemental is 129945, the kelp tender keeps that display and the Elemental's likeness is cut or re-picked (consolidation.md D3).

**Homecoming and awakening.**
- **One arrival per run (K75).** The next time the tank window opens out of the instance and out of combat, the newest likeness arrives once: a water column (kit 270748: SVK:4469) rises in the chamber on view and the boss uncoils, while a row-18 toast names what the run recovered. The arrival's motion lasts at most 1.5 s (ui-style.md:498), and a click ends both. The run's other new likenesses join unplaced, are named in the toast, and visit later. It never plays in the Watch view, which going AFK can open (idle-progression.md §2.1). Because it waits for an open window, the arrival never plays to an empty room, as visitor rolls can (JF:45).
- **Dormant until your rod finds its water (K76).** The likeness arrives desaturated and still, and its card says "dormant". The account's first confirmed catch on its home page (§2.2), or in its depth water, wakes it: colour, motion and, for naga and sirens, the water-cyclone kit 2896 (SVK:5839; Curator plays it around aquatic rares in Forever: BSA:364) [V]. A likeness credited from before install wakes at once if the Codex already holds a catch there (C:229-231).
- **Channel note.** On a fish, desaturation means mood only (GDD:676). A likeness is not a fish and its card names its state, so a grey fish still means one thing [I].

**Visiting likenesses and acts.**
- **Visiting likenesses (K73).** Unplaced likenesses visit through the existing roll (K30, GDD:169). Together they take at most 1 roll in 5, and each replaces a roll rather than adding one, so visitor income stays at K35's rate (GDD:174). A visit lasts 10 played minutes. A bubble (kits 285616 or 270974: SVK:5066,4477) rises from the gravel, pops (kit 249498: SVK:3277) and the boss uncoils; the kits ride Curator's invisible carrier, display 11686 (CDI:7963; BSA:360) [V].
- **One act per visit, in place of the gift (K74).** Each act reuses a sim function that already exists, so three data rows replace the pitch's seven bespoke tides (JV:79): **Sweep** gathers every settled mote once (water elementals); **Feed** gives basic food to every hungry fish once, the steward's own job (murlocs; never a premium serving: `owner-forks.md#decided-food-pantry-2026-12-01`); **Reveal** shows one hidden trait on one resident, the ray seer's act (Mutanus). Turtles act by animation only. Naga, sirens, hydras and crocolisks act only with their own animations. No visit changes light, music or production (UIS:446).

**Liveries: boss bodies for the companions you already run** (B:219-231; C:233-240). A livery is picked on the companion card; the bar shows the boss portrait in the gold ring (ATL:9407). Displays are [V] (§5); NPC IDs [L].

| Role (GDD:530-538) | Default body | Boss liveries (display: source) |
|---|---|---|
| Turtle steward | 1244 | Scalebeard 7046 and Krek the Noxious 143766, a Forever-only turtle (sightings of NPCs 13896 and 263615) |
| Murloc gleaner | 15369 | Umbra 144022, a Forever-only murloc (your own loot of item 286658 or 286662, or the rare trail floor, K82); Gill 144023 (below) |
| Makrura valet | 2835 | Lord Angler 14257 (one sighting of NPC 14236) |
| Tide spirit | 4907 | Noxxion 11172 (kill); Duke Hydraxis 10849 and Princess Tempestria 14514 (sightings of NPCs 13278 and 14457) |

A boss with a likeness lends no livery, so one boss never shows twice on one screen (gdd.md §6.8).

**Gill, the tank's angler.** Gill (NPC 264177 [L]) is a Drowned City rare with no encounter row, on the Forever-only gilgoblin display 144023 (IB:140; CDI:13195). As the gleaner's livery he sits on the glass rim: he plays FishingCast 133 when you cast, FishingLoop 134 while your bobber waits and Loot 50 when your catch lands (BSA:225) [V present; P24 for playback]. Three roads unlock him: your own loot receipt of Gill's Gills 286646 or the Tidebound Dagger 286649 (IT:9003,27734) [V rows; L names]; the rare trail, whose 5th Drowned City clear unlocks Gill and Umbra anyway (K82, shown on hover); or the Drowned City page at ★★★, the fishing road.

**The cheer** (B16). On a Rare-or-better catch or a Codex first, slotted boss liveries play one celebration from their own models: Umbra flexes (82) or dances (69), murlocs throw (107-112), turtles play MountSpecial (94) (BSA:212-229) [V present]. It fires on about 3.6 % of wild catches (K14, GDD:153) and has no effect.

**Relic visitors** (C6). A placed Reliquary unlocks its instance's creatures as relic-tagged rows of the visitor table (gdd.md K30) for that chamber. A display that is already a resident's body, a companion's or a likeness keeps that role (consolidation.md D3). No fish bodies are used, so no visitor reads as a resident (C:162). Displays [V]; NPC links [L]:
- Blackfathom: naga 4762, a siren (ID TBD from wow-assets.md), turtle 5026 (IB:146).
- The Drowned City: a naga (ID TBD from wow-assets.md), sirens 4974 and 4975, murloc 983, makrura 2426, crab 981, water elemental 5561 (IB:143).
- Alcaz Prison: siren 4972, naga 4764 (IB:144). Excavation Site: turtles 4829 and 7114 (IB:145).

**The sea's named: open-water sightings** (B29, C18). Targeting a named aquatic rare outside an instance logs a sighting in the Visitors' Log; from then on it is a sighting-tagged row of the visitor table, at half a visiting likeness's weight (K84). A rare that lends a livery (§2.1's table) unlocks it and never visits, so one rare never shows twice; §5's open-water sightings row already lists only the four that visit (consolidation.md D3). A sighting needs no kill, because outdoor kill credit is unprobed (SIG:74 holds no open-world data) [I]: P28. Giants longer than 8 yd (Gul'gash 12812 is 12.9 × 14.0 yd: BSA:141) visit only as portraits. Roster, NPC [L] → display [V]: Old Murk-Eye 391 → 5243, Lady Vespira 7016 → 4982, Lord Sakrasis 2541 → 4910, Scalebeard 13896 → 7046, Krek the Noxious 263615 → 143766, Child of Tortolla 249224 → 7840, Duke Hydraxis 13278 → 10849, Princess Tempestria 14457 → 14514, Lord Angler 14236 → 14257 (IB:221-237; CDI:4335,4202,4130,5268,13154,5658,7272,9252,9084). Which event to watch (target, mouseover or nameplate) is P28.

**The Lurker of the Drowned City** (B11 = C20). The GDD's Lurker already uses display 143835 (GDD:542), which Curator assigns to a Drowned City creature with no encounter row (IB:139) [L]. After any Drowned City clear (any of encounters 3474, 3475, 3476, 3478, 3479 or 3511: DE:361-365,375), the Lurker's plate gains our own subtitle, "of the Drowned City", and its retreat plays the spectral-shark kit 243003 (SVK:3117). Its lore name is never shipped, since it cannot be read at run time (SIG:11; JF:153).

### 2.2 Instance waters

Every water instance has two waters. Its **home water** is the zone page around its entrance: always open water, always counted. Its **depth water** is water inside the instance, which counts once P26 captures a fishing window inside: every character's catches feed the one tank (`owner-forks.md#decided-tank-scope-2026-12-01`).

| Instance (Map) | Home page (uiMap) | Evidence for the home page | Depth water (species evidence) |
|---|---|---|---|
| Blackfathom Deeps (48) | Ashenvale (1440) | exterior area 2797 under area 331 (AT:982,286); UM:32 [V] | 75 band (IB:182) [L]; item ID TBD from a P26 capture; The Fishing Log's Sickly Looking Fish 6299 has no fishing evidence (FF:294) |
| The Drowned City (2970) | Stranglethorn Vale (1434) | Sunken Hollow, area 17853 under area 33 (AT:1376,29); UM:26 [V] | 4 catches at skill 350-374, no species named (IB:188) [L] |
| Wailing Caverns (43) | The Barrens (1413) | no exterior area row found: Classic geography [I]; UM:5 [V] | Deviate Fish 6522 "reported" in Forever (IB:182; ISP:4496) [L] |
| Deadmines (36) | Westfall (1436) | as above [I]; UM:28 [V] | Raw Longjaw Mud Snapper 6289 at Classic odds (IB:182; ISP:4355) [L] |
| Maraudon (349) | Desolace (1443) | as above [I]; UM:35 [V] | the Redgill family, e.g. Raw Redgill 13758 (IB:184; ISP:7719) [L] |
| Excavation Site: Wetlands (2998) | Wetlands (1437) | area 17732 under area 11 (AT:1365,10); UM:29 [V] | 3 catches, no species named (IB:187) [L] |
| Zul'Farrak (209) · Dire Maul (429) · Alcaz Prison (2994) · Gnomeregan (90) | Tanaris (1446) · Feralas (1444) · Dustwallow Marsh (1445) · Dun Morogh (1426) | AT:568,391 · AT:954,312 · AT:801,14 · AT:116,2; UM:38,36,37,18 [V] | no evidence found (IB:190) |

- **Catches inside count at catch time** (`owner-forks.md#decided-tank-scope-2026-12-01`: every character's catches feed the one tank). Depths pages and Depth Legends are DEFAULT extras (fork 2 A: consolidation.md §7.2). The tank's sim and care stay paused in instances (GDD:133,283); catch detection keeps running (SIG:99) [I]. The Keep rule decides as usual (`owner-forks.md#decided-keep-rule-2026-12-01`), and restocks go to the restock log, keyed `"i" .. instanceID`.
- **Depths pages are Observed-only.** No species is listed until the account catches one there, because no Forever instance's species are known (IB:297; X:248). A Depths page also appears for any instance in which the account makes a catch, even without a water boss, as the self-healing Codex already does for zones (GDD:466).
- **Depth Legends live only in depth water.** A zone page already has its one Legend (GDD:179,468), so a home page never gets a second. A Lunker on the home page also gives the Depths page its ★★★, so its ★★★ never needs the instance (K77).
- **Orders** may name a home page the account has fished (K29 unchanged). Derbies may be held there (§2.8).

### 2.3 The Depths world of the Codex

The Codex tab's world list (UIS:226) gains one world, **The Depths**: one page per water instance, keyed `"i" .. instanceID` and listed from the start as a silhouette with its home page named, so a pure angler sees where to fish. It adds no window and no tab. Page names are read at run time with `GetRealZoneText(instanceID)`, which takes a map ID (UIDOC/ZoneScriptDocumentation.lua:28-41) [V API; that it names an unvisited instance is I, part of P32], so no instance name ships as a string.

**Stars (K77).** Both stars are fishing stars, and neither needs a kill (JF:62).
- **★★ Fished:** 25 live catches in its water, home page or depth water (seeded catches never count: K70), plus every species its depth water has shown.
- **★★★ Legend:** its Depth Legend in depth water (K40's trail, chance and guarantee, unchanged: GDD:179; the trail opens at Keeper 15 with the page at ★★, which stands in for the rumour sign of GDD:470), **or** a Lunker on its home page. Either road works on every page, so ★★★ never needs the instance. A Lunker-made ★★★ is not a Legend.
- ★★ and ★★★ pay no K12, because their catches already paid on the home page. They count only toward the Depths feats (feats.md §3.8).
- **Signals:** sightings and kills from §2.0 (P26); catches from the GDD's pipeline (GDD:219), counted for the home page when `Data/Pages` maps the catch's uiMapID to it (gdd.md §6.7), or for depth water by instanceID (P26, fork 2).

**On the page** (UIS rows 9, 10, 23): the bosses as silhouettes, then sighted (round portrait in the gold boss ring: ATL:9407, `-Winged` ATL:9406 for the final boss), then defeated; names read at run time from `encounterName`, or our label ("the silver hydra") until a live encounter supplies one (B:125). Below: its home page, depth species (Observed), its mark, its Legend trail (pity on hover only: `brief.md#decided-lean-ups-2026-12-01`) and its Reliquary. A boss's notable drops show as icons on its page, for show; the addon reads only your own loot receipts. Blackfathom's Sapphire of Aku'Mai 16784 and Fathom Core 16762 are quest items (instances-and-bosses.md:203), not boss drops, and are not listed. Encounter Journal portraits such as Aku'mai 607532 and Mutanus 607721 are Listed upgrades (MID:22335,22524) behind P7.

| Page (Map) | Bosses on the page (encounter set: DE lines) | Mark (§2.7) | ★★★: a home-page Lunker, or this Depth Legend |
|---|---|---|---|
| Blackfathom Deeps (48) | Ghamoo-ra {2916, 2761, 2697}, Lady Sarevess {2915, 2762, 2699}, Gelihast {2914, 2763, 2704}, Old Serra'kis {2912, 2765}, Aku'mai {2910, 2767, 2891} (DE:251,191,163; 250,192,164; 249,193,165; 247,195; 245,197,243) | Abyssal | Depth Legend: item ID TBD from a P26 capture |
| The Drowned City (2970) | Zul'Alai 3474, Var'Taka 3475, Captain Dreadrise 3476, Deathless Guardians 3478, Primeval Elemental 3511, Min'loth the Serpent 3479 (DE:361-365,375) | Serpentine | Depth Legend: item ID TBD from a P26 capture |
| Wailing Caverns (43) | Kresh 587, Mutanus the Devourer 592 (DE:88,93) | Dreamscar | Depth Legend "the Dreaming One", a Deviate Fish 6522 [L species] |
| Deadmines (36) | Cookie 2746 (DE:176) | Galleon | Depth Legend "the Captain's Snapper", a Raw Longjaw Mud Snapper 6289 [L species] |
| Excavation Site: Wetlands (2998) | Saltspine 3480 (DE:327) | Palehide | Depth Legend: item ID TBD from a P26 capture |
| Maraudon (349) | Noxxion 422, Rotgrip 428 (DE:45,51) | none | Depth Legend "the Pale Redgill", a Raw Redgill 13758 [L species] |
| Zul'Farrak (209) · Dire Maul (429) · Gnomeregan (90) · Alcaz Prison (2994) | Hydromancer Velratha 593 and Gahz'rilla 594 · Hydrospawn 344 · Viscous Fallout {2769, 2928} · Tidemistress Ca'zass 3410 (DE:94,95; 30; 199,254; 353) | none | a home-page Lunker only (no depth water known) |

- Legend names are ours and placeholders (B:306-308). Skum (589), a thunder lizard, and Highland Horror (3644), a bog beast, are not page bosses (BSA:149; IB:109) [L]; they still count toward their dungeon's clear.
- **Raids have no visible page** until a raid has a water boss (JF:67); their conquests live in Feats and the Collections relic list (§2.4). **Gahz'ranka is hidden** until Zul'Gurub opens (§5, row 18).

### 2.4 Relic and decor sets, backdrops, frames and effects

**Relic sets: K65 stays the unit for every dungeon.** Each first clear of any of Forever's 28 dungeon maps (IB:7) by any character gives a relic set: a theme (backdrop and light), 2 decor pieces and a visitor (K65, GDD:204), which is what `owner-forks.md#decided-beyond-fishing-2026-12-01` promised ("dungeon clears ... unlock rare decor, visitors and themes"). An instance's first-entry vista is its relic theme's backdrop, and a complete Reliquary's light is its relic theme's light. Existing keys keep counting K65 sets: the makrura valet's "any 3 relic sets" (K59), the Wildwater Basin's Wailing Caverns clear (K26) and the Relic Hunter feat (feats.md DP20). A clear is the instance's Legacy criterion or our hand-checked final-encounter table, never `OrderIndex` (SIG:142) [V/I]. This repairs the narrowing both judges found in the pitches (JV:88,118).

**Reliquaries: the relic set of a water instance (K79).** Instead of a flat 2 pieces, it has one piece per page boss, each granted by that boss's first kill, so mid-bosses matter (C:107). Its likeness is the 8-Comfort centrepiece, and its relic visitors (§2.1) replace the single visitor. It is complete when every piece is placed, and then it is a K36 set like any other: +5 % in its chamber, inside the ×4 cap, and nothing more (GDD:175,181). That +5 % is fork 3 A, the default (consolidation.md §7.2). Dry dungeons keep K65's 2 pieces, which are ID TBD from GameObjectDisplayInfo 71139 (BSA §6.1 lists candidates), and their theme uses their loading screen where one exists (BSA:305-322). If a veto of fork 1 A rules out likenesses (consolidation.md §7.2), each centrepiece becomes a statue piece, ID TBD from the same table.

| Reliquary (Map) | Pieces by boss (fileID: GODI line) [V rows; boss pairing is ours] | Centrepiece |
|---|---|---|
| Blackfathom Deeps (48) | Ghamoo-ra → giant sea-turtle shell 201475 (:916) · Lady Sarevess → naga priestess statue 201452 (:1016; the GDD's own example: GDD:526) · Gelihast → murloc altar 198717 (:293) · Old Serra'kis → threshadon carcass 201573 (:836) | Aku'mai's likeness |
| The Drowned City (2970), the flagship | Zul'Alai → troll chest 197063 (:701) · Captain Dreadrise → anchor 197836 (:888) · Deathless Guardians → giant snake skull 201486 (:3090) · Primeval Elemental → abyssal coral chunk, creature display 129916 (CDI:11699; WA:329) · Min'loth → troll serpent statue 190348 (:1967) | Var'Taka's likeness (naga trident 366782, :3156, beside it) |
| Wailing Caverns (43) · Deadmines (36) | Kresh → sea-turtle shell 201476 (:918) · Cookie → cargo nets 198090 and 198091 (:1877,1861) | Mutanus's likeness · Cookie's likeness |
| Zul'Farrak (209), Maraudon (349), Dire Maul (429), Gnomeregan (90), Alcaz Prison (2994), Excavation Site (2998) | one piece per non-centrepiece boss, and at least one in all, ID TBD from GameObjectDisplayInfo 71139 | Gahz'rilla, Rotgrip, Hydrospawn, Viscous Fallout, Ca'zass, Saltspine |

**Vistas: relic backdrops** (C7). The account's first entry into an instance offers its loading screen as its relic theme's backdrop (GDD:481). Map → LoadingScreens → fileID [V]: Blackfathom 131823 (MAP:17 → LS:61), Wailing Caverns 131882 (LS:18), Deadmines 131833 (LS:17), Zul'Farrak 131885 (LS:21), Maraudon 131850 (LS:9), Dire Maul 131835 (LS:10), Sunken Temple 131872 (LS:33), Gnomeregan 131841 (LS:35), Zul'Gurub 131886 (LS:22), Onyxia's Lair 131863 (LS:8), The Drowned City 7963741 (LS:58), Alcaz Prison 7963734 (LS:55), Excavation Site 7963777 (LS:52), and six more Forever dungeons (BSA:320-322). Drawing a loading screen with `SetTexture` is P7 (WA:374) [I]; the fallback is today's water gradient (UIS:380). A vista may carry its music as optional ambience through `PlaySound(kit)` (naga 363078, pirate 363077: WA:449-450), behind P21. A visit never switches the music (UIS:446).

**Frames.**
- **Boss rings** on likeness and livery cards: `UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold` (ATL:9407) and `-Gold-Winged` for a final boss (ATL:9406), the rings Forever's own target frame uses (BSA:347) [V Blizz].
- **Rank rings for the wild** (C12). A Lunker's card and badge wear `-Boss-Rare-Silver-Winged` (ATL:20331) and a Legend's the gold winged ring, so the fish you caught wear a boss's ring. It needs no dungeon and ships early (§7).
- **Emblems** (C13). A complete Reliquary unlocks its emblem for the crest (feats.md §5); emblems never go on chamber trims. The emblem is its LFG icon (Blackfathom 136325, Wailing Caverns 136364, Deadmines 136332: MID:5631,5670,5638) or a boss icon (Aku'mai 236403, Mutanus 236425: MID:7493,7514) [V Listed; render P7]. The trim itself stays the GDD's (GDD:511; UIS amend 4).

**Effects.** Free-standing kits ride the invisible carrier (display 11686: CDI:7963), and each kit is one actor in K34 (GDD:173). Water column 270748 (SVK:4469) for a homecoming; water cyclone 2896 (SVK:5839) around an awake naga or siren likeness, and nowhere else; bubbles 285616 and 270974 and pop 249498 (SVK:5066,4477,3277) for visiting likenesses; spectral shark 243003 (SVK:3117) for the Lurker; loot sparkle 55751 (SVK:6435) once, for at most 1.5 s, when a new relic piece is first placed (ui-style.md:498), and the piece wears `collections-newglow` in the decor grid until you view it (ui-style.md row 10). Every kit waits on P25.

**Reveals** follow the GDD's rule by event (gdd.md §6.1; ui-style.md rows 18-19): a likeness or a complete Reliquary gets a row-18 toast, everything else the run's summary line, and credit from before install one login-ledger line (feats.md K204). Quality colours mean item quality only (ui-style.md:115).

**Signals and gates.** Kills and clears come from §2.0 (P26); a first entry from the instanceID (P18); placement and completion are pure sim. Art waits on P6 (decor), P7 (vistas, emblems) and P25 (kits).

### 2.5 Trophies and titles

- **The Angler's Camp** (C25 with B27). Forever's own fishing blueprints drop from bosses: Blueprint: Fishing Rack 273141 from Gelihast, Blueprint: Fishing Hut 273119 from Jammal'an (encounters 3589 or 488: DE:341,74) on one unconfirmed report, and Blueprint: Cookie's Feast 273102 from Cookie (ISP:17291,17279,17268; IB:198-200) [V names; L sources]. The Rack builds a camp corner from the Jinyu fishing rack 630748 and fish trap 633051 (GODI:2517,3164), and the Hut adds the swamp water hut 190430 (GODI:2227). The Rack dropped at 0.75 % in beta (FF:78) [L], about 133 kills on average [I], so the decor also unlocks after 10 kills of that boss, shown on hover (K82). The blueprint's zero-point Feat (feats.md FS11) stays real-drop (fork 5 A, the default: consolidation.md §7.2).
- **Lord Angler's Ravaged Fishing Pole** 285094 (IT:21788), "new to Forever" (IB:211) [L name and source]: a zero-point Feat (feats.md FS12). His livery comes from a sighting (§2.1).
- **Raid emblems** (C5, B33). A raid's first kill unlocks its emblem for the crest (`Raid` atlas: ATL:2264) and offers its vista as a backdrop preset: Onyxia's Lair (encounter 1084: DE:145; vista 131863: LS:8; Legacy "Conqueror of the Lair" 684: ACH:69). The crest and the raid's feat, DP19, are feats.md's (§5, §3.8). Hyjal Summit and Barrow Deeps have no Map or encounter rows in 71139 (SIG:147) [V absence]; their IDs are TBD from DungeonEncounter after the 9 Dec patch (IB:7), and a raid's `ENCOUNTER_END` is unprobed (P30). No raid gives a likeness unless it has a water boss, and no launch raid has an announced one (IB:16) [I]. This is fork 9 A, the default (consolidation.md §7.2).
- **Titles** come from the Feats below, in our own words; none clashes with Forever's 41 titles (CT:2-42) [V].

### 2.6 Feats of the Depths

The Depths category lives in feats.md §3.8: 18 feats on WoW's 5 / 10 / 25 points. Kill and sighting feats bank their XP in the Wayfarer bank (feats K203). Its titles are cosmetic. The blueprint and the pole are Feats of Strength (feats.md §6).

### 2.7 Genetics hooks

**Boss marks are values of trait 9.** Trait 9 holds recessive mythic marks, "one per region (Starlit first; the others TBD)" (GDD:377). Here a boss mark's region is its instance's home page, where it replaces Starlit in the wild table, so no page ever carries two marks (K80). A copy is 4 bits (K16, GDD:155): 16 values, of which none and Starlit use 2, leaving 14 (B:266) [I]. No 13th trait and no wire change.

| Mark (our word) | Boss (instance) | Region: home page (uiMap) |
|---|---|---|
| Abyssal | Aku'mai (Blackfathom Deeps) | Ashenvale (1440) |
| Dreamscar | Mutanus (Wailing Caverns) | The Barrens (1413) |
| Galleon | Cookie (Deadmines) | Westfall (1436) |
| Serpentine | Min'loth (The Drowned City) | Stranglethorn Vale (1434) |
| Palehide | Saltspine (Excavation Site) | Wetlands (1437) |

**Two roads to one ceiling.**
1. **Wild, with no dungeon at all.** On its home page a boss mark's copy frequency is about 0.006, as Starlit's (K49, GDD:188), so about 1.2 % of catches there carry it whether or not anyone has killed the boss. This fixes the pitch's kill-locked marks (JF:44,62).
2. **Mutation (K17).** 0.2 % of roe spawned in a matching chamber carry the mark, guaranteed by the 500th. A chamber matches if it holds the boss's complete Reliquary **or** its home page's ★★ decor piece (K12), so a pure angler can breed every mark (C:331-334).

- **A matched pair adds +12 quality** (K14), exactly as Starlit does: a parallel road to Legendary, never a higher one. Carriers glint through the shine channel (GDD:678), with a type-2-only water kit such as 4149, 285616 or 270974 (SVK:5992,5066,4477; BSA:369), chosen per mark at P5.
- **Cut:** twinmarked fish (B23; JF:65; JV:77) and the dressed-water habitat flags, trimmed to the mutation site (JV:84).
- **The Shore adds** Tidal, a fourth value of Water affinity (trait 12: GDD:380), and the Seafoam mark (§3.5).
- **Mark budget.** Five boss marks and Seafoam use 6 of the 14 free values, leaving 8 [I].
- **Signals:** the catch pipeline (GDD:219), with each catch's page from `Data/Pages` (gdd.md §6.7); mutation and hatching are pure sim on the data-driven engine (GDD:368).

### 2.8 The social side

Social is gated on P8, and VISIT also on P20 (GDD:570). If sending fails, the decided fallback ships: watch-only plus plain-text tokens and export strings (`owner-forks.md#decided-social-fallback-2026-12-01`). Nothing is sent inside an instance or under a restriction (GDD:597; SIG:84). Received data never changes the receiver's collection (GDD:605).

- **Crest emblems** (C30). A complete Reliquary's emblem and a raid's emblem join the crest's choices; feats.md §5 owns the crest. HELLO's Depths count rides gdd.md K67.
- **Visit a Reliquary** (C31). A VISIT reply also carries the shared chamber's placed likeness and its Reliquary page (gdd.md K67). A guildmate opening "View Aquarium" sees your Aku'mai circle its Reliquary.
- **First in guild** (B34). The opt-in, batched FEED can post a guild's first likeness of a boss.
- **Depth derbies** (C33). A guild derby can be suggested on a Reliquary's home page, Ashenvale for Blackfathom or Stranglethorn for the Drowned City, under K66's flat-water rules (GDD:205,603). The winner's derby plaque wears that boss's portrait. The theme is the dungeon; the activity is fishing.
- **Cut: the party seal** (C32). It would store other players' names, and partymates' identity inside an instance is untested (JV:107; JF:103).
- **Trial and Veteran accounts** cannot send; they watch (GDD:608). No Depths reward depends on sending.

### 2.9 Credit from before install, data and the power budget

**Credit from before install** follows feats.md K204: one scan, one rule. A credited end-boss kill grants that boss's likeness and relic piece and its feats, with one login-ledger line, no toasts and no plaques.

**Data** (one table, numeric keys only, never names; it ships with a schema bump, a migration and a test: AG:34; GDD:765).

```lua
depths = {                                     -- account-wide (owner-forks.md#decided-tank-scope-2026-12-01)
  seen      = { [bossKey] = serverDay },        -- bossKey = the lowest encounter ID in the boss's set (K71)
  defeated  = { [bossKey] = { day = serverDay, kills = 0 } },
  placed    = { [chamberId] = bossKey },        -- one likeness on view per chamber (K72)
  awake     = { [bossKey] = true },             -- K76
  liveries  = { [companionId] = lookId },
  sightings = { [npcId] = serverDay },          -- sightings log, capped at 200 (K84)
}
```

About 3 KB at the cap [I]. Depths pages live in `codex.pages`, keyed `"i" .. instanceID`, and the floor counters in the one `pity` table, depths namespace (gdd.md §9); the crest is feats.md's (§10), and the credit marker is `Adapters/Credit`'s. The renderer counts a placed likeness, a visiting likeness and each kit as one actor in K34 (GDD:173).

**Power budget.** Rule: boss content widens roads and never raises a ceiling. Every powered row has a road with no dungeon at the same ceiling (GDD:563).

| Reward class | Examples | Maximum effect | Cap that holds it | The road with no dungeon |
|---|---|---|---|---|
| Cosmetic | likenesses, liveries, vistas, rings, emblems, titles | none | — | — |
| Visit acts | Sweep, Feed (basic food), Reveal | one act per visit, in place of the K30 gift | visiting likenesses replace rolls | ordinary visitors; the steward; the ray seer |
| Sets | a complete Reliquary | +5 % in its chamber | K36, inside K42 (GDD:175,181) | every theme and zone set |
| Bloodlines | boss marks | +12 quality on a matched pair | K14, as Starlit | wild carriers on the home page; the ★★ decor mutation site |
| Legends | Depth Legends | a page aura of +10 % | K7, inside K42 | zone Legends |
| Fished plaques | a Depth Legend, a depth-water Lunker | +1 % each | K61's +10 % | every fished plaque |
| Keeper XP | kills, sightings, kill Feats | KP's amounts, banked | paid out only alongside catch XP (KP:26) | fishing |
| Glimmer | none | 0 from kills, sightings or credit before install (K83) | — | — |

## 3. The Shore: Expansion I, in full

**The idea.** A beach beside the tank, for the amphibious lads. Its lore anchor is Forever's own coast: Riverglades' Eastwind Shore (area 16728 under Riverglades 16591: AT:1300,1241), which has its own music, ZoneMusic 3533 → kit 352864 (ZM:118) [V]. Curator's Riverglades album is "a ready-made shore food chain: crabs, crawfish and makrura, murlocs, crocolisks and a threshadon" (BSA:169) [L]. The wiki calls Tortolla "the patron ancient to all creatures who move effortlessly between land and sea" (https://warcraft.wiki.gg/wiki/Tortolla, via X:77) [L]; the beach is his in spirit, and no lore text ships.

### 3.1 How it opens and where it lives

- **It opens with the Keeper's level-35 deed** when the expansion ships, with 2 free tide-pool slots (K108; KP:175,209). Accounts already past 35 receive it at their next login, so it is never missable (KP:209). The Keeper cap stays 50 (KP:24); raising it is KP's own fork 7 C (KP:380), not this addendum's.
- **One more chamber tab**, "Shore", after the chambers already open (`PanelTabButtonTemplate`, 841 on switch: UIS:396). Switching is a tab click: no camera pan (UIS:443; JV:135) and no show animation (UIS:413).
- **One scene at a time.** Only the chamber on view renders (GDD:489; K34), so the Shore never doubles the actor count.
- **In the in-game Watch view** the Shore sits at low tide: scenery, with no income of its own (idle-progression.md).
- **Its Comfort budget is K36 applied to one more chamber** (K88). Tide-pool slots grow 2 → 4 → 6, priced by `tools/pacing.lua` to fit 2 h a day (GDD:362; `owner-forks.md#decided-session-length-2026-12-01`).

### 3.2 Tides that follow the angler (X I-2, I-3)

- **High tide while you fish.** When "while fishing" is true (a Fishing cast on `UNIT_SPELLCAST_SENT`, or a catch in the last 5 played minutes: K46, GDD:185), the tide flows in over 60 s; it ebbs over 60 s after that lapses (K89). At high tide the pools join the sea, Tidal fish swim out and settlers wade.
- **Low tide when you stop.** The flats lie bare; crocolisks and makrura bask with Sleep 100 (BSA:220-221), and Gill naps with Sleep 99-101 (BSA:225) [V present].
- **King tide.** A Lunker (K41) or a Legend (K40) sends a surge up the whole beach for 60 s; settlers ride it, and one trip-summary line says why. It uses the wave kit 276992 and splash 248020 (SVK:4797,3229). It is cosmetic: a celebration of a catch that pity already guarantees in time (K15). These 60 s flows, the tide's and the king tide's, are ambient scene states, outside the 1.5 s rule for UI animations (ui-style.md §6, Other rules: `owner-forks.md#decided-ui-style-amendments-2026-12-07`).
- **Night.** `C_DateAndTime.IsDayTime` (GDD:504) turns on the lighthouse beam 190615 (GODI:1224) and brings the sirens (§3.6).
- **No tide is a penalty, and there is no clock to wait for** (`brief.md#decided-lean-progression-2026-12-01`).

### 3.3 Who lives on the Shore

| Group | Who | How they come | Owned? |
|---|---|---|---|
| Tide-pool residents | Darkclaw Lobster 13888 on crab body 1938, which already walks the floor (GDD:667; ISP:7832); any fish with a Tidal copy (§3.5) | caught, as today | yes, through the Keep rule |
| Settlers | crabs, sea turtles, crocolisks | Shore-tagged rows of the visitor table (gdd.md K30), called by catches (K90) and kept while their place stands | never (fork 7 A: consolidation.md §7.2) |
| Village folk | murlocs; makrura by the jetty | the murloc village set (§3.7) | never: they are people |
| Visitors | naga, sirens, seagulls (145329), sea lions (2428), an offshore threshadon | K30 rolls, weighted by Shore decor and relics | never |
| Likenesses ashore | amphibious bosses (§3.6) | placed like any likeness | no |
| Companions | the gleaner, in Gill's livery, on the dock; unslotted companions rest on the sand | as today | yes |

**Settler patterns** (X:153-160). Each pattern is a real display [V: CDI lines] on a page where research places it [L]. No pattern is invented: a page that lists no family calls none.

| Family | Patterns (display: home page) | Place it needs |
|---|---|---|
| Crabs | Shore Crawler 999, Trapclaw 1939 and Sand Crawler 5557, Riverglades (CDI:633,1470,4456; BSA:166); Windsong Crawler 139449, a Forever-only display, Zephras Isle (CDI:12359; BSA:167) | a beach rock 201305 or shell 201310 (PR:66-67) |
| Sea turtles | re-picked when the Shore is built (ID TBD from wow-assets.md) | nest sand: the snake nest 202734 as a stand-in (GODI:1814; BSA:260) |
| Crocolisks | 1251 and albino 2850, Riverglades (CDI:816,2266; BSA:166); if depth water counts, 1035 from the Excavation Site and 2996 from Wailing Caverns (CDI:660,2366; IB:145,148) | a basking log: driftwood 190574 or log 201503 (GODI:396,3171) |

### 3.4 Settlers and places, not chores (X I-5, I-6)

- **Catches call them.** 50 catches on a page call one pair of each family that page lists (K90), if the family's place stands on the Shore. With no place, the pair visits once under K30's rules and leaves; nothing is lost (X:181).
- **Places, not care.** Settlers never eat, sulk, shed Glimmer or breed, so the Shore adds no chore. A place is any decor piece carrying its family's tag, bought from the Shore's Comfort budget, so a set piece can double as a place.
- **The page shows it.** A coast page's Codex row names the families it calls, which gives anglers a reason to fish Riverglades or Zephras Isle, never a new star requirement (X:442).
- **Fork 7 A is the default:** settlers stay unowned (owned, bred settlers would need a second record type, a Pattern trait, a wire bump and a migration, and would bend design rule 1) (X:163; GDD:87).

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
- **Naga walk out of the surf** with Emerge 224, which the naga male model has (4763: BSA:222). 4763 is the GDD's base visitor, so the surf naga is a naga ID TBD from wow-assets.md, re-picked when the Shore is built (consolidation.md D3).
- **Sirens swim up to the surf at night.** The siren model has no Emerge (BSA:223; JV:131), so they rise by motion, never by an animation they lack. Siren nights are a night weight on the siren likenesses' visits (Ca'zass 4973, Lady Sarevess 4979), raised by a siren relic piece on the Shore; there is no separate siren class.
- **The Primeval Elemental**, once P32 settles its display, stands rooted at the waterline and rises with Submerge 201 and Emerge 224; it cannot walk (BSA:228,240).
- **Gill fishes from the Darkshore dock** 201524 (GODI:1425) with FishingCast 133 and FishingLoop 134 (BSA:225,237). He never lands a fish, so nothing enters the tank that you did not catch (GDD:87).
- **Shore relics** (C35). Any relic piece can stand on the Shore at the same Comfort cost; Old Serra'kis's carcass 201573 and the turtle shells 201475 and 201476 look at home there (GODI:836,916,918).

### 3.7 The murloc village (X I-12)

**The murloc village** is one Shore decor set: the broken crab basket 195350 (PR:46), hut 190431 (GODI:2228) and villagers on baby murloc displays 15393, 15394, 15397 and 15398 (CDI:9776-9777,9780-9781); with any murloc likeness placed on the Shore, an elder wears that likeness's look. The basket unlocks at the first murloc-coast page at ★, the hut at 3 at ★★, the villagers at 6 at ★★ or a murloc boss's relic piece. Complete, it gives +5 % to tide-pool residents (K36). Pieces other docs own stay theirs (consolidation.md D3): hut 190430, cargo net 198090, altar 198717, great pearl 198719, baby murloc 15396.

- **Murloc-coast pages** are where research places murlocs: Westfall, Darkshore, Ashenvale, Hillsbrad, Redridge, Tirisfal, Stranglethorn, Swamp of Sorrows, Dustwallow and Riverglades (IB:221-236) [L].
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

- **Backdrop.** The Shore's own, ID TBD from wow-assets.md §6, re-picked when the Shore is built; drawing it is P7. The Darkspear Islands loading screen 8423398 (LoadingScreens 702: LS:54; WA:353) [V row] stays that zone's postcard backdrop (gdd.md §6.8), since one preset has one source and the earlier rung keeps it (consolidation.md D21, D3). On the horizon, the Tuskarr turtle boat 200045 crosses with its ShipMoving animation (PR:59; BSA:262).
- **Ground and waterline.** Durotar shore sand 187040 and wet sand 187044 under the Forever c60 swamp rim 8140736 and wave 8141225 (PR:21,23,119,120) [V served; `SetTexture` on terrain files is untested: BSA:282].
- **Sound.** The Eastwind Shore kit 352864 as optional ambience through `PlaySound(kit)`, never `PlaySoundFile` (GDD:515), behind P21; never a sting (UIS:446). Effects: bubbles 4149 and splash 248020 (SVK:5992,3229).

### 3.9 Codex, Feats, orders and visits

- **Codex.** Coast pages gain a Shore row naming the families they call; it adds no star requirement.
- **Feats** (one list): the first "Lungs" fish, the first king tide, the village set, every settler pattern, and a matched Seafoam pair. Titles in our own words.
- **Orders** may ask for a settler pair (K29 unchanged: `owner-forks.md#decided-orders-cadence-2026-12-01`).
- **Visits.** A guildmate's Shore can be the shared chamber in VISIT after a protocol version bump (GDD:581), with settlers sent as up to 8 display IDs inside K67's reply estimate (X:449).

### 3.10 Gates, fallbacks and what the pitch loses

- **Gates:** P31 (a Shore stage on the mixed-body bench, and `SetTexture` on the sand and rim), P24 (animations 50, 96, 100, 133, 134, 201 and 224), P23 (display scale), P25 (kits 276992, 248020 and 4149) and P7 (the backdrop).
- **Focus 3D on the Shore:** its showcase fish (the newest catch, Epic and better, Legends and the hovered fish: gdd.md §7) keep the actors; other tide-pool fish become icons, and settlers and bosses round portraits (`owner-forks.md#decided-look-fallback-2026-12-01`).
- **Cut:** the camera pan (UIS:443); the +10-level cap bands (KP:24; JF:139); crews, the frog chorus and the ×1.1 habitat bonuses (JF:140); crab diggers and the gulls' motes (JV:137); the pre-patch teaser (JV:139); Shore loot plaques (JV:140; consolidation.md D39); music file 1781896 through `PlaySoundFile` (JV:56); pets you own visiting the sand (the pet journal is not read: consolidation.md D43).
- **Deferred:** the hatch run, played at the next tank open after dawn (JF:145); moulted shells (JV:144).

## 4. After the Shore: a template only

**The template** (X:60-71, trimmed by both verdicts). Each expansion adds exactly one habitat, one creature class that is never owned, one mark, one Codex world and one Feats category. It adds no currency, meter, timer or cap raise (the cap stays 50: KP:24), and no ×1.1 crumbs (JF:140).

Ideas, not designs: Fathoms, Wellspring, Stormtide and Beyond the Breakers. None reserves an ID, a trait value or a rung; each is designed only after the Shore's exit passes (DS fork 8 C: consolidation.md §7.2).

- **Kin crosses stay in R8** (GDD:400,934) and never move behind the Moonwell (JV:141).

## 5. Signature catalogue

The 49 best boss, pet and cosmetic items. Encounter IDs are DE rows and displays CDI rows [V]; every boss → display link and NPC ID is [L] (BSA:7). "Real drop" means Blizzard's odds, floored where the addon unlocks something (K82). Rows marked P32 or "not live" are held.

| # | Item | Kind | Instance (Map) | Encounter ID(s) (DE) | Display / file ID | How it is earned |
|---|---|---|---|---|---|---|
| 1 | Aku'mai's likeness | likeness; Blackfathom centrepiece | Blackfathom Deeps (48) | 2910 / 2767 / 2891 (:245,197,243) | 2837, the only silver hydra skin (CDI:2264; BSA:119) | first kill or credit before install; wakes on an Ashenvale catch |
| 2 | Ghamoo-ra's likeness | likeness; act: by animation | Blackfathom Deeps (48) | 2916 / 2761 / 2697 (:251,191,163) | 5027 (CDI:4243) | first kill |
| 3 | Lady Sarevess's likeness | likeness; a Siren-nights relic | Blackfathom Deeps (48) | 2915 / 2762 / 2699 (:250,192,164) | 4979 (CDI:4199) | first kill |
| 4 | Gelihast's likeness | likeness; act: Feed | Blackfathom Deeps (48) | 2914 / 2763 / 2704 (:249,193,165) | 1773 (CDI:1307) | first kill |
| 5 | Old Serra'kis's likeness | likeness | Blackfathom Deeps (48) | 2912 / 2765 (:247,195) | 1816 (CDI:1350) | first kill |
| 6 | Kresh's likeness | likeness; act: by animation | Wailing Caverns (43) | 587 (:88) | 5126 (CDI:4300) | first kill |
| 7 | Mutanus's likeness | likeness; centrepiece; act: Reveal | Wailing Caverns (43) | 592 (:93) | 4088 (CDI:3388) | first kill |
| 8 | Cookie's likeness | likeness; centrepiece; act: Feed | Deadmines (36) | 2746 (:176) | 1305 (CDI:859) | first kill |
| 9 | Gahz'rilla's likeness | likeness | Zul'Farrak (209) | 594 (:95) | 7271 (CDI:5433) | first kill |
| 10 | Hydrospawn's likeness | likeness; act: Sweep | Dire Maul (429) | 344 (:30) | 5489 (CDI:4418) | first kill |
| 11 | Viscous Fallout's likeness | likeness; act: Sweep | Gnomeregan (90) | 2769 / 2928 (:199,254) | 5497 (CDI:4424) | first kill |
| 12 | Rotgrip's likeness | likeness; basks ashore | Maraudon (349) | 428 (:51) | 13589 (CDI:8829) | first kill |
| 13 | Tidemistress Ca'zass's likeness | likeness; a Siren-nights relic | Alcaz Prison (2994) | 3410 (:353) | 4973 (CDI:4193) | first kill |
| 14 | Saltspine's likeness | likeness; basks ashore | Excavation Site: Wetlands (2998) | 3480 (:327) | 144209, Forever-only (CDI:13226) | first kill |
| 15 | Var'Taka's likeness | likeness; Drowned City centrepiece; cyclone kit when awake | The Drowned City (2970) | 3475 (:362) | 144487, Forever-only naga lord (CDI:13284) | first kill |
| 16 | The Primeval Elemental's likeness | likeness | The Drowned City (2970) | 3511 (:375) | 129945 or 143898, held for P32 (CDI:11709,13166) | first kill, after P32 |
| 17 | Min'loth's likeness | likeness, serpent form | The Drowned City (2970) | 3479 (:365) | serpent display ID TBD from client probe P32 (BSA:401) | first kill, after P32 |
| 18 | Gahz'ranka's likeness | likeness; dormant | Zul'Gurub (309), not live (IB:14) | 790 (:141) | 15288 (CDI:9673) | only if Zul'Gurub opens: catch a Zulian Mudskunk 19975 (ISP:10438), then the kill |
| 19 | Steward liveries | companion looks | open world | none (no encounter row) | 7046 · 143766 (CDI:5268,13154) | sightings of NPCs 13896 and 263615 [L] |
| 20 | Umbra | gleaner livery; flexes in the cheer | The Drowned City (2970) | none (a rare with no encounter row) | 144022, Forever-only (CDI:13194) | your loot of item 286658 or 286662 (IT:31951,31947), or 5 Drowned City clears (K82) |
| 21 | Gill, the tank's angler | gleaner livery that casts when you cast | The Drowned City (2970) | none (no encounter row) | 144023, Forever-only (CDI:13195) | your loot of item 286646 or 286649 (IT:9003,27734), 5 Drowned City clears, or the Drowned City page at ★★★ |
| 22 | Lord Angler's livery | makrura valet look | open world (Dustwallow Marsh) | none (no encounter row) | 14257 (CDI:9084) | one sighting of NPC 14236 [L] (P28) |
| 23 | Tide spirit liveries | companion looks | Maraudon (349) · open world | 422 (:45) · none | 11172 · 10849 · 14514 (CDI:7547,7272,9252) | a kill; sightings of NPCs 13278 and 14457 [L] |
| 24 | Blackfathom relic visitors | visitors | Blackfathom Deeps (48) | none (a placed Reliquary) | naga 4762, a siren (ID TBD from wow-assets.md), turtle 5026 (CDI:4029,4242) | the Blackfathom Reliquary placed |
| 25 | Drowned City relic visitors | visitors | The Drowned City (2970) | none (a placed Reliquary) | a naga (ID TBD from wow-assets.md), sirens 4974 and 4975, murloc 983, makrura 2426, crab 981, water elemental 5561 (CDI:4194,4195,619,1939,617,4460) | the Drowned City Reliquary placed |
| 26 | The Lurker of the Drowned City | the opt-in Lurker, renamed in our words | The Drowned City (2970) | any of 3474-3476, 3478, 3479, 3511 (:361-365,375) | 143835 (CDI:13163); kit 243003 (SVK:3117) | any Drowned City clear |
| 27 | Open-water sightings | visitors at half weight | open world | none (no encounter rows) | Old Murk-Eye 5243, Lady Vespira 4982, Lord Sakrasis 4910, Child of Tortolla 7840 (CDI:4335,4202,4130,5658) | target the rare outdoors (P28) |
| 28 | The Blackfathom Reliquary | relic set | Blackfathom Deeps (48) | the five page bosses' sets | shell 201475, statue 201452, altar 198717, carcass 201573 (GODI:916,1016,293,836) | one piece per first kill |
| 29 | The Drowned City Reliquary | relic set; the flagship | The Drowned City (2970) | 3474, 3476, 3478, 3511, 3479; 3475 centrepiece | chest 197063, anchor 197836, skull 201486, coral display 129916, serpent statue 190348, trident 366782 (GODI:701,888,3090,1967,3156; CDI:11699) | one piece per first kill |
| 30 | The Wailing Caverns and Deadmines Reliquaries | relic sets | Wailing Caverns (43) · Deadmines (36) | 587 and 592 · 2746 | shell 201476; cargo nets 198090 and 198091 (GODI:918,1877,1861) | first kills |
| 31 | Relic backdrops (first-entry vistas) | chamber backdrops | 13 instances (§2.4) | none (first entry) | 131823, 131882, 131833, 131885, 131850, 131835, 131872, 131841, 131886, 131863, 7963741, 7963734, 7963777 (LS rows in §2.4) | first entry; drawn by P7 |
| 32 | Rank rings for the wild | card rings | none (fishing) | none | `…-Boss-Rare-Silver-Winged` (ATL:20331), `…-Boss-Gold-Winged` (ATL:9406) | a Lunker; a Legend |
| 33 | Crest emblems | emblems for the crest (feats.md §5) | Blackfathom · Wailing Caverns · Deadmines | none | LFG icons 136325, 136364, 136332; boss icons 236403, 236425 (MID:5631,5670,5638,7493,7514) | a complete Reliquary; P7 |
| 34 | The awakening swirl | effect | Drowned City · Blackfathom · Alcaz Prison | none | kit 2896 (SVK:5839) | an awake naga or siren likeness |
| 35 | The Angler's Camp | camp decor | Blackfathom (48) · Sunken Temple (109) | 2914 set · 3589 / 488 (:341,74) | rack 630748, trap 633051, hut 190430 (GODI:2517,3164,2227) | loot Blueprint: Fishing Rack 273141 or Fishing Hut 273119 (ISP:17291,17279), or 10 kills of that boss |
| 36 | Page drop icons | loot icons for show, on the Depths page | Dire Maul · Alcaz · Drowned City | 344 · 3410 · 3475 | items 18299, 273883 (ISP:9476,17632), 274601 (IT:30435) | your own loot receipt (P26) |
| 37 | Lord Angler's pole | a Feat of Strength (feats.md FS12) | open world | none (no encounter row) | item 285094 (IT:21788) | your loot of the pole [L source] |
| 38 | The Onyxia emblem | raid emblem, vista, Feat | Onyxia's Lair (249) | 1084 (:145) | `Raid` atlas (ATL:2264); vista 131863 (LS:8) | first kill (P30) |
| 39 | The Abyssal mark | trait 9 value | Blackfathom (48); region Ashenvale (1440) | 2910 set | glint kit chosen at P5 (BSA:369) | wild in Ashenvale; mutation by the Reliquary or Ashenvale's ★★ decor |
| 40 | The Serpentine mark | trait 9 value | Drowned City (2970); region Stranglethorn (1434) | 3479 | glint kit chosen at P5 | as row 39, in Stranglethorn |
| 41 | The Dreaming One | Depth Legend | Wailing Caverns (43) | none (fishing) | Deviate Fish 6522 (ISP:4496) on piranha 143514 (CDI:13067) | depth water, K40's trail (fork 2) |
| 42 | The Captain's Snapper · the Pale Redgill | Depth Legends | Deadmines (36) · Maraudon (349) | none (fishing) | Longjaw Mud Snapper 6289 on Frenzy 7449; Redgill 13758 on Frenzy 15234 (ISP:4355,7719; CDI:5505,9621) | depth water, K40 (fork 2) |
| 43 | Gill on the dock | gleaner livery, on the Shore | The Drowned City (2970), then the Shore | none | 144023; dock 201524 (GODI:1425); FishingCast 133 (BSA:225) | Gill, once the Shore opens |
| 44 | Saltspine and Rotgrip basking | likenesses ashore | Excavation Site (2998) · Maraudon (349) | 3480 · 428 | 144209 · 13589; Sleep 100 (BSA:221) | their likenesses placed on the Shore |
| 45 | Siren nights | a night weight on the siren likenesses' visits | Alcaz Prison (2994) · Blackfathom (48) | 3410 · 2915 set | 4973 · 4979; no Emerge (BSA:223) | a siren relic piece on the Shore raises their visits at night |
| 46 | Naga from the surf | Shore visitor | none | none | a naga (ID TBD from wow-assets.md), re-picked when the Shore is built; Emerge 224 (BSA:222) | the Shore's visitor roll |
| 47 | The murloc village | one decor set | murloc-coast pages | Gelihast, Mutanus or Cookie, for the villagers | crab basket 195350 (PR:46), hut 190431 (GODI:2228); villagers on baby murlocs 15393, 15394, 15397, 15398 (CDI:9776-9777,9780-9781) | murloc-coast page stars, or a murloc boss's relic piece; a murloc likeness on the Shore lends the elder its look |
| 48 | The walking Deviate | a bred "Lungs" fish | Wailing Caverns water, or any page with carriers | none (fishing and breeding) | Deviate Fish 6522 on piranha 143514, Walk without Swim (BSA:241) | breed two Tidal copies |
| 49 | The Tuskarr turtle boat | Shore horizon | none | none | fileID 200045 (PR:59) | the Shore |

## 6. New constants (K71-K93)

All values are provisional and DEFAULT (unconfirmed). They join the K-table in `Data/Constants.lua` and are retuned only there; this doc's block is K71-K100. K101-K115 belong to KP (KP:313).

| K | Constant | Value (provisional) |
|---|---|---|
| K71 | Detection and credit | A kill is `ENCOUNTER_END` with `success == 1`, guarded by `issecretvalue`, confirmed by isKilled. Keyed on the boss's whole encounter-ID set (bossKey = its lowest ID); a page on `"i" .. instanceID`. Credit once per account. Toasts and reveals wait until out of the instance and out of combat; one summary line on leaving |
| K72 | Likeness | longest side = 2 × the chamber's largest resident, at most 0.6 of the scene width, from `GetActiveBoundingBox`; one on view per chamber; 1 actor (K34); 8 Comfort as a centrepiece (K36); a round portrait under Focus 3D and in the icon tank |
| K73 | Visiting likenesses | visiting likenesses together take at most 1 visitor roll in 5, each replacing a roll; bosses split that share evenly, ×4 in the chamber showing their Reliquary, ×3 after their line's first matched pair, ½ for a sighted open-water rare; a visit lasts 10 played min; one per chamber at a time |
| K74 | Boss acts | one per visit, in place of the K30 gift: Sweep · Feed (basic food) · Reveal (one hidden trait on one resident). Turtles act by animation only. |
| K75 | Homecoming | one arrival per run: the run's newest likeness plays at the next tank open out of the instance and out of combat, never in the Watch view; arrival motion at most 1.5 s, plus a row-18 toast; a click ends both; the run's other new likenesses join unplaced |
| K76 | Awakening | a new likeness is dormant until the account's next confirmed catch on its home page or in its depth water; one credited from before install wakes at once if the Codex holds a catch there |
| K77 | Depths stars | ★★ 25 live catches in its water (home page or depth water) plus every depth species shown · ★★★ its Depth Legend in depth water or a Lunker on its home page, either road on every page; a Lunker-made ★★★ is no Legend. ★★ and ★★★ pay no K12 and count only toward the Depths feats |
| K78 | Hall of Depths | Retired: the Hall of Depths folds into the page; fished plaques are ordinary Trophy Wall plaques (gdd.md K61). |
| K79 | Reliquary | the K65 relic set of a water instance: one piece per page boss (at least 2), the likeness as centrepiece, its relic visitors (rows of gdd.md K30); complete = a K36 set (+5 %), nothing more. Dry dungeons keep K65's 2 pieces |
| K80 | Boss marks | on its home page a boss mark replaces Starlit, at a wild copy frequency of 0.006 (K49); mutation 0.2 % of roe in a chamber holding its complete Reliquary or its home page's ★★ decor piece, guaranteed by the 500th (K17); a matched pair +12 (K14) |
| K81 | The Wake | Retired: the Wake is cut. |
| K82 | Tide's Favor floors | the rare trail: 5 Drowned City clears unlock Gill's and Umbra's liveries · blueprint decor: 10 kills of the dropping boss · Lord Angler's livery: 1 sighting. All shown on hover only |
| K83 | Kill economy | 0 Glimmer for any kill, sighting or credit before install (as K70); Keeper XP per KP's K104-K105 (banked) |
| K84 | Sightings log | the sightings log is capped at 200 (as K44's caps); a sighted rare visits at ½ a visiting likeness's weight; giants longer than 8 yd visit as portraits only |
| K85 | Depths Feats | Superseded by feats.md K201 and K203. |
| K86 | Regalia ladder | Retired: reveals follow gdd.md §6.1. |
| K87 | Social payloads | Superseded by gdd.md K67 (payloads) and feats.md K209 (the crest). |
| K88 | The Shore | opens with the level-35 deed (K108) holding 2 free tide-pool slots; tide pools 2 → 4 → 6, priced by `tools/pacing.lua`; Comfort: K36 applied to the Shore as one more chamber, 10 / 16 / 22 per level; a complete Shore set +5 % for tide-pool residents |
| K89 | Tides | high tide flows in over 60 s once K46 is true and ebbs over 60 s after it lapses; a king tide lasts 60 s on a Lunker or Legend; cosmetic. The 60 s flows are ambient scene states, outside the 1.5 s rule (ui-style.md §6, Other rules: `owner-forks.md#decided-ui-style-amendments-2026-12-07`) |
| K90 | Settler call | 50 catches on a page call one pair of each family it lists, if that family's place stands; otherwise the pair visits once (K30). Settlers never eat, sulk, shed Glimmer or breed. Settlers are Shore-tagged rows of gdd.md K30. |
| K91 | Tidal and Seafoam | Tidal wild copy frequency 0.005 on curated marsh and coast pages, 0 elsewhere; Seafoam as K80 on coast pages carrying no boss mark, mutating only in tide pools |
| K92 | Murloc village | Retired: the village is one decor set (§3.7). |
| K93 | Later habitats | Retired: later habitats are a template only (§4). |

## 7. Release placement (amends gdd.md §14)

### 7.1 What moves where

The GDD's rule holds: every rung is client-loadable, stub-verified at merge and client-verified only at its exit, and each exit uses only what its rung builds (GDD:872). Below, only the additions are listed; the rest of each rung stands. The owner decided when the Depths ship (`owner-forks.md#decided-depths-after-v1-2026-12-07`): v1.0 stays R1-R7 and keeps the GDD's plain K65 relic sets, and all Depths work comes right after, as R9. The Shore follows, as R11-R12. Only the rank rings, which need no dungeon (§2.4), ride v1.0's rungs.

**R2 Keeper's Path** (GDD:889). *In, added:* rank rings for the wild on Lunker cards in 2D (ATL:20331). No exit change; the rings ride UIS's atlas probe (UIS:574).

**R4 Bodies** (GDD:903). *In, added:* the same rings on 3D badges.

**R7 Azeroth Feeds, completing v1.0** (GDD:924). *In, added:* the gold winged ring on Legend cards and badges (ATL:9406), when Legends arrive (gdd.md R7).

**R9 The Depths (after v1.0).**
- *In:* the detection stack, Reliquaries, the Depths world with ★★ and ★★★, likenesses with homecoming and awakening, visiting likenesses with their acts, liveries, boss marks and mutation sites, depth water, Depths pages from instance catches and Depth Legends (fork 2 A), Gill, the Angler's Camp with its 10-kill floor (K82), relic backdrops, credit from before install's boss grants, the Depths feats, crest emblems, raid-boss Keeper XP (keepers-path.md §3.2; P30) and VISIT's likeness fields (P8, P20).
- *Gate:* P23, P24, P25, P26, P27, P28, P30, P32; P5 for glints; P7 for vistas, emblems and portraits.
- *Done when (client-verified):* one Blackfathom run captures `ENCOUNTER_END` with success for each page boss and records which ID set fired, and keying by whole set credits it either way. On leaving, one summary line appears and the Depths page shows those bosses defeated; at the next tank open Aku'mai's likeness arrives once, dormant, and the run's relic pieces sit in the decor inventory. The owner's next Ashenvale catch wakes it. `/reload` keeps it all, and the capture holds the `depths` table with its schema bump and migration. If P27 passed, a second character's first login credits its earlier clears once, in one login-ledger line. Gill casts on the owner's next cast; under fork 2 A, a catch inside Blackfathom lands on its Depths page tagged instanceID 48.
- *Anchors:* `owner-forks.md#decided-depths-after-v1-2026-12-07` (the rung's place), `owner-forks.md#decided-beyond-fishing-2026-12-01`, `owner-forks.md#decided-tank-scope-2026-12-01`, `owner-forks.md#decided-ground-rules-2026-12-01`, `owner-forks.md#decided-look-fallback-2026-12-01`. DEFAULT: every Depths mechanic and K71-K87.

**R11 The Shore I, "The Waterline"** (after R9).
- *In:* the Shore tab and scene; tides and the king tide; tide pools with Darkclaw; the Tidal value and Seafoam; settlers (Shore visitor rows); the six Shore sets; the Focus 3D order; the K108 deed.
- *Out:* the village set, bosses ashore, Gill on the dock, Siren nights, Shore visits (R12).
- *Gate:* R9 shipped; P31, P24, P7.
- *Done when (client-verified):* the owner opens the Shore through its deed (or at the next login past level 35); a cast brings the tide in and it ebbs after the fishing window lapses; a page's 50th catch brings a settler pair to a placed rock, or a single visit without one; `/reload` keeps it; the capture shows the schema bump and its migration.
- *Anchors:* `brief.md#decided-brief-2026-12-01` (expansion in mechanics and theme), `owner-forks.md#decided-fish-look-2026-12-01`. DEFAULT: the Shore entire.

**R12 The Shore II, "The Village".**
- *In:* the murloc village set; likenesses ashore (basking, emerging, sirens swimming up at night); Gill on the dock; relics on the sand; Shore Feats; the Shore as a VISIT shared chamber after a protocol bump.
- *Gate:* P24; P7 for the village card; P8 and P20 for visits.
- *Out:* the hatch run and moulted shells (deferred: §3.10); later expansions (§4: a template only).
- *Done when (client-verified):* a village piece unlocks on a page star; a placed Saltspine likeness basks at low tide; Gill casts from the dock on the owner's cast; with a siren relic on the sand, a siren visits at night (debug clock allowed).
- *Anchors:* `brief.md#decided-brief-2026-12-01`, `owner-forks.md#decided-social-2026-12-01` (Shore visits). DEFAULT: the Shore entire.

### 7.2 Probes this addendum adds (P23-P32)

These numbers supersede the Shore pitch's own P23-P33 (X:477-487).

| P | Probe | How | Needed by |
|---|---|---|---|
| P23 | Does `SetModelByCreatureDisplayID` apply a display's scale? Compare `GetActiveBoundingBox` for 1305 against 4088, and 15595 against the adult shark 12192 (BSA:402) | a ModelScene test | R9 |
| P24 | Animations in a ModelScene: `HasAnimation` on a PlayerModel for 50, 69, 82, 94, 96, 100, 107-112, 133, 134, 201 and 224 on displays 144023, 144022, 144209, 4763, 2428, 129945, 7046, 143766, 2835 and 13589, and ShipMoving on the boat 200045 (BSA:262), then `SetAnimation` in a ModelScene (BSA:403) | uiprobe | R9, R11-R12 |
| P25 | Kits on the carrier 11686: 2896, 270748, 285616, 270974, 249498, 243003, 55751, 276992, 248020 and 4149 (BSA:406; SVK:4797,3229,5992) | bench tint panel, in one run with P5 | R9 |
| P26 | The one dungeon run: every `ENCOUNTER_*` argument with its secrecy, which Blackfathom set fires, isKilled, `CHAT_MSG_LOOT` inside, and a fishing window inside tagged with instanceID (SIG:228-271) | capture | R7 (the GDD's plain relic sets and their credit), R9 |
| P27 | Login reads: Legacy criteria 62031-62035, 64016-64020, 684 and 64030; `GetStatistic` 6137, 15028, 1098 and 1518 (feats FS10) (SIG:257-261; ACH:299-303,384-388,69,207,218,146) | login capture | R7 (the GDD's plain relic sets and their credit), R9 |
| P28 | An open-world rare: `UnitCreatureID` on target or mouseover, and which event fires, near Lord Angler at Tidefury Cove (area 517: AT:465) (C:477) | capture | R9 |
| P29 | `IsTitleKnown(37)` only, for feats FS1's credit; the pet journal is not read (C:475) | login capture | R2 |
| P30 | A raid's `ENCOUNTER_END` payload and secrecy; Hyjal Summit and Barrow Deeps IDs from a DungeonEncounter re-fetch after 9 Dec (SIG:147,274); also covers keepers-path's raid-boss row | capture, re-fetch | R9 |
| P31 | A Shore stage on the mixed-body bench inside K34, and `SetTexture` on sand 187040, rim 8140736, wave 8141225 and a test backdrop, the loading screen 8423398 (BSA:405; WA:353) | bench, texture panel | R11 |
| P32 | `/aquarium models` over §5's displays; the owner compares 129945 and 143898 in `/aquarium models` and reports which is the live Primeval Elemental (his report is client-verified); Min'loth's serpent display read by targeting NPC 260274 and calling `GetDisplayInfo` (BSA:400-401); `GetRealZoneText` on the ten page Map IDs before entry | models, target read | R9 |

## 8. Risks

| Risk | Mitigation |
|---|---|
| "Go crazy" against the lean rule (`brief.md#decided-lean-progression-2026-12-01`) | Breadth arrives as data rows on existing surfaces (JV:31): one Codex world, no currency, meter, timer or daily; new: likenesses, Reliquaries and the Shore; the rest are data rows; later expansions are a template only (§4); cut lists in §2.1, §2.7, §3.10 and §4 |
| Signal facts come from a third-party probe of build 70862, in party instances only; no raid probed (SIG:14,32) | Whole-set keying; P26 before R7's exit; every raid reward, raid-boss XP included, waits for R9 and P30 |
| Which encounter-ID set fires in Blackfathom, Sunken Temple and Gnomeregan (SIG:13; IB:127-131) | Credit any ID of the set (K71); P26 records which fired |
| Instance fishing is unobserved and dungeon species are unknown (SIG:15; IB:297) | Home water always counts; Observed-only Depths pages; fork 2 |
| Boss → display links are [L] and CMaNGOS-derived; the Primeval Elemental and Deathless Guardians conflict; Min'loth's serpent display is unknown (BSA:137,156-157; IB:300) | P32 before those rows ship; held rows; portraits |
| Display scale and animation playback in a ModelScene are unknown (BSA:200,242) | Bounding-box scaling; request only animations a model has; Stand plus a motion path; P23, P24 |
| K34's one actor budget, shared by fish, likenesses (placed or visiting), kits, decor and a busy beach (GDD:173) | One likeness per chamber, one visiting likeness at a time, the cyclone kit only on naga and sirens; Focus 3D keeps the showcase fish; P31 for the Shore |
| Listed art may not draw: Encounter Journal portraits, emblems, loading screens, reef cards (BSA:336; WA:374) | P7; `SetPortraitTextureFromCreatureDisplayID`; the water gradient |
| Pure anglers feel locked out | Every powered row has a no-dungeon road (§2.9); marks are wild from day one; every page's ★★★ by a home-page Lunker |
| Dungeons crowd out fishing | Kills pay 0 Glimmer (K83); visiting likenesses replace rolls (K73); kill XP waits behind catches (KP:26) |
| Real drops read as gambling | The addon rolls nothing; floors on hover (K82); fork 5 |
| Toast spam after a six-boss run | One summary line; one arrival and one reveal per run (K75; gdd.md §6.1's reveal rule); UIS's one-toast rule (UIS:447) |
| Trade dress: My Aquarium unlocks dungeon "ornaments" on a final-boss kill (CA:98) [V]; lore names as strings | Per-boss pieces keyed by encounter sets, fishing tiers and living likenesses; names read at run time or written in our own words; "ornament" never appears |
| Hotfix drift: Forever gear is missing from ItemSparse (IB:36), and the raids add rows after 9 Dec | Key on IDs; read names at run time; re-fetch DungeonEncounter each patch (SIG:274) |
| Credit before install is unprobed: secrecy, which criteria set is live (SIG:196,207) | It is a bonus; live kills always work; P27 |
| Coherence with KP, itself DEFAULT: kill XP, the level-35 deed, Feat points | Reconciled by consolidation.md: Feat points in feats.md, kill XP in keepers-path K104-K105, the level-35 deed in K108 |
| Zul'Gurub and a 2027 raid are unannounced (IB:167) | Hidden until live; no Feat can become unfinishable |

## Forks: where each went

consolidation.md resolved these forks. Each outcome is DEFAULT (unconfirmed) except where an anchor is cited. Round 3 listed them as defaults to veto (consolidation.md §7.2), and the owner vetoed none (owner-forks.md, round 3), so they stand as the working plan. Fork 4 went to him as Q3, and he decided it.

1. **Bosses as tank members.** A, folded: one form in two states; relic visitors and sighted rares are visitor rows, except rares that lend a livery; guests cut (consolidation.md §7.2).
2. **Catches made inside an instance.** A: that catches inside count is decided (`owner-forks.md#decided-tank-scope-2026-12-01`); the Depths pages and Depth Legends are defaults (§7.2).
3. **Every clear's relic set, and its power.** A (§7.2); C is removed, because it narrowed `owner-forks.md#decided-beyond-fishing-2026-12-01`.
4. **When the Depths ship.** B, decided: right after v1.0, as R9 (`owner-forks.md#decided-depths-after-v1-2026-12-07`).
5. **Real drops as a cosmetic chase.** A (§7.2).
6. **Boss marks and the Wake.** B: the Wake is cut (§7.2).
7. **Shore settlers.** A, as visitor rows (§7.2).
8. **How far the expansions go.** C: a template only (§7.2).
9. **Raids with no water boss.** A, renamed raid emblems (§7.2).
10. **Reading your WoW collections.** Titles are read for FS1; the pet journal is not; guests are cut (§7.2).
