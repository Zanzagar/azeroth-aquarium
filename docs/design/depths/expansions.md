# Pitch: Tides of Expansion

Date: 2026-12-01 · Status: pitch

**Lens: the tank grows the way WoW grew, one expansion at a time.** After v1.0, each expansion opens one new habitat beside the tank and brings one new kind of creature. It raises the Keeper cap with a new rank and a talent tier, and adds a mythic mark, a Codex chapter and a Feats chapter. It also ties its theme to real dungeons and raids. The first is **The Shore**, a beach for amphibious lads beside Saltreach. The rest go down (**Fathoms**), inward (**Wellspring**), up into the weather (**Stormtide**) and out to sea (**Beyond the Breakers**). Every mechanic here is a proposal and would be DEFAULT (unconfirmed) if adopted.

**How to read.**
- **Tags.** [V] VERIFIED means client DB2 for build 1.60.1.71139, Blizzard's Forever UI source, or primary code. [L] LEAD means a wiki, a guide or addon data. [I] INFERRED means my reasoning, and every mechanic is [I] unless tagged otherwise. A cited research line inherits its document's tier. Nothing here is client-verified (REPO/STATE.md:38).
- **Citations** take the form `ALIAS:line`, and each alias below expands to an absolute path. Zone IDs always name their ID space: **area** (AreaTable), **uiMap** (`C_Map`) or **Map** (the Map DB2, which is the 8th return of `GetInstanceInfo`: IS:91). "ID TBD from <source>" marks a missing ID. "Needs client probe" marks a client claim with no evidence; P23-P33 are new probes (§13).
- **Owner terms.** Tidemarks are now **Feats** (BR:121), and pity shows on hover (BR:124). K-codes are the GDD's (GDD:128-209). X-codes are this pitch's own (§2.4).

| Alias | Absolute path |
|---|---|
| REPO | `/home/corey/projects/azeroth-aquarium` |
| GDD, OF, BR | `/home/corey/projects/azeroth-aquarium/docs/design/gdd.md`, `.../docs/design/owner-forks.md`, `.../docs/design/brief.md` |
| IB, IS, BSA | `/home/corey/projects/azeroth-aquarium/docs/research/instances-and-bosses.md`, `.../instance-signals.md`, `.../boss-and-shore-assets.md` |
| WA, FF, FAPI, WPS, VT | `/home/corey/projects/azeroth-aquarium/docs/research/wow-assets.md`, `.../forever-fishing.md`, `.../forever-api.md`, `.../wow-progression-systems.md`, `.../insaniquarium-virtual-tank.md` |
| UIDOC | `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/Blizzard_APIDocumentationGenerated` (Blizzard Forever UI, 71139) |
| GLOB | `/home/corey/projects/azeroth-aquarium/tools/forever_globals.lua` (client dump globals) |
| AT | `/home/corey/.cache/azeroth-aquarium-scratch/boss-and-shore-assets/dl/AreaTable_71139.csv` (https://wago.tools/db2/AreaTable/csv?build=1.60.1.71139) |
| FAC | `/home/corey/.cache/azeroth-aquarium-scratch/tides-of-expansion/dl/Faction_71139.csv` (https://wago.tools/db2/Faction/csv?build=1.60.1.71139, fetched 2026-12-01) |
| ZM | `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/ZoneMusic_71139.csv` (https://wago.tools/db2/ZoneMusic/csv?build=1.60.1.71139) |
| MAP | `/home/corey/.cache/azeroth-aquarium-scratch/instance-signals/db2/Map.csv` (https://wago.tools/db2/Map/csv?build=1.60.1.71139) |
| GOP | `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/out/forever_go_paths.txt` (GameObjectDisplayInfo 71139 joined to the listfile; columns: path, GODI, fileID) |

## 0. The pitch on one screen

- **Yes, dungeons and raids already feed the tank, and this pitch makes them matter more without making them required.** In v1.0, a first clear by any character gives a relic set keyed by encounter ID: a theme, 2 decor pieces and a visitor (GDD:204,559). Any 3 relic sets are a key to the makrura valet (GDD:198), and a Wailing Caverns clear is one key to the Wildwater Basin (GDD:165). One fix is due. The GDD's fallback, looting your dead target, cannot fire in Forever dungeons, because enemy identity is secret there (IS:11,156). Use the stack in IS §9 instead (IS:217-224) [V/I].
- **Bosses join the tank as likenesses and styles, never as bred fish.** Owned residents stay caught fish (GDD:87). A first kill unlocks a once-per-account **likeness**: the boss model shrunk to a living centrepiece. The client already does this with its own Baby Shark, the adult shark at scale 0.2 (BSA:189,194). The kill also unlocks a **style**, the boss's look for a companion to wear. Both are deterministic, never drops (§8).
- **Five expansions, each 1-2 rungs after R8 (GDD:933):** The Shore (R9-R10), Fathoms (R11-R12), Wellspring (R13), Stormtide (R14) and Beyond the Breakers (R15). Each one adds a habitat, a creature class, 10 Keeper levels with a rank and a talent tier, a mythic mark, a Codex chapter, a Feats chapter and relics. **None adds a currency or a meter** (BR:108-110).
- **The Shore** is a beach reached through Saltreach's glass.
  - The tide comes in while you fish and goes out when you stop, and a king tide floods the beach when you land a Lunker or a Legend.
  - Crabs, turtles, frogs and crocolisks settle when your catches on their home pages call them. Murlocs build a village, naga emerge at night, and a gilgoblin casts when you cast.
  - Fish that carry a new **Tidal** water affinity cross the waterline and walk the flats.
- **Fishing stays the centre.** Only catches call settlers, fill the new pages, raise Legends and Lunkers, and carry the new marks. Every dungeon, raid or reputation key also has a Glimmer-and-Keeper twin (GDD:563).
- **One ruling comes first: may shore wildlife be owned and bred (Q1)?** The design below works without that ruling, because settlers are never owned, and §3.3 shows what a "yes" would add.

## 1. The owner's rules, and how the expansions keep them

| Owner decision | How the expansions keep it |
|---|---|
| One account-wide tank (OF:9) | New habitats join the one aquarium. Any character's catches, clears and standing count |
| Owned fish never die (OF:17) | Nothing on the Shore dies, starves or leaves. A settler with no place visits instead of settling |
| Hybrid 3D, then Focus 3D, then icons (OF:24, OF:116) | Each habitat shares K34's one actor budget (GDD:173). The icon fallback uses round portraits from a display ID (BSA:202) |
| Rested bonus, no decay (OF:32) | Tides and settlers run on played time only. Nothing changes offline |
| Social from the start (OF:38) | VISIT can show a guildmate's Shore, which needs a protocol bump (§11) |
| Junk, coins and trophies count (OF:49) | Finds rebuild the Drowned Archive. Boss-loot trophies mount on the Trophy Wall |
| Other activities feed the tank, and fishing stays central (OF:57) | Dungeons, raids, reputation and exploring unlock looks, likenesses and alternate keys. Catches make everything that lives |
| Full genetics (OF:71) | A new Water affinity value and five new marks fit the existing 12-trait record (GDD:155) |
| No gambling, visible pity (OF:96; pity on hover: BR:124) | Every unlock is deterministic. The only rolls are existing ones: marks (K17), Lunkers (K15) and visitors (K30) |
| Seasonal content has no power (OF:96) | None of this is seasonal |
| The Keep rule (OF:145) | Unchanged. Tidal carriers are kept by hand or found by Study, as Starlit carriers are (GDD:356,383) |
| Tuned for 2 h a day (OF:129) | `tools/pacing.lua` (GDD:362) prices each expansion's one-time sinks to last 1.5-3 months at 2 h a day |
| Lean progression (BR:101-114) | Per expansion: one habitat, one creature class, one mark, and no currency or meter. Only the Shore is proposed for building now (Q7) |
| Keeper level-ups (BR:78-88) | Cap raises extend Keeper levels. The numbers defer to `keepers-path.md` once it exists |
| Blizzlike UI (BR:90-99) | BossBanner toasts, boss portrait rings and Collections-style tabs (BSA:345-347) |

## 2. What an "expansion" is here

### 2.1 The template

| Piece | WoW analogue | Extends (v1.0) | Budget |
|---|---|---|---|
| One habitat | a new continent | chambers (GDD:489-499) | Capacity and its own Comfort budget (K36). It renders alone (K34) |
| One creature class | a new race | visitors (GDD:540) and companions (GDD:528-538) | No currency. Owned only if Q1 says so |
| +10 Keeper levels, a rank and a talent tier | a level cap and new talents | K27 and K55-K57 (GDD:166,194-196) | The arithmetic is in §2.3 |
| One mythic mark | a legendary chase | locus 9 (GDD:377) and K17 | A new value in an existing locus |
| A Codex chapter | new zones | Codex pages (GDD:464-473) | Legends and Lunkers per page, as today |
| A Feats chapter with a title | achievements | Feats (BR:121) | Power rewards count only non-seasonal, non-social Feats (GDD:178) |
| Relics | new dungeons and raids | relic sets (GDD:204,559) | Cosmetic, or an alternate key that has a Glimmer-and-Keeper twin (GDD:563) |
| A pre-patch teaser and catch-up | pre-patch events and catch-up | visitors, and retroactive credit (IS:213) | Cosmetic and deterministic |

### 2.2 The arc

| # | Expansion | Lore anchor | Habitat | Creature class | Mark | Main instances (Map) | Rung |
|---|---|---|---|---|---|---|---|
| I | **The Shore** | Riverglades' Eastwind Shore (area 16728: AT:1300); Tortolla, "the patron ancient to all creatures who move effortlessly between land and sea" (https://warcraft.wiki.gg/wiki/Tortolla) [L] | a beach off Saltreach | shorefolk: settlers and village folk | Seafoam | Excavation Site (2998), Wailing Caverns (43), Blackfathom (48), Deadmines (36), Alcaz Prison (2994) | R9-R10 |
| II | **Fathoms** | The Drowned City (2970), "ancient troll ruins once lost beneath the waves" (IB:9) [V] | deep ruins below the Grotto | deepkin | Abyssal | Drowned City, Blackfathom, Sunken Temple (109), Zul'Farrak (209); Zul'Gurub (309) dormant | R11-R12 |
| III | **Wellspring** | Mount Hyjal (area 616, uiMap 2482: AT:489; GDD:465) and the second Well of Eternity made there (https://warcraft.wiki.gg/wiki/Well_of_Eternity) [L] | a moonwell | Tortolla's brood and spring visitors | Moonlit | Hyjal Summit and Barrow Deeps (IDs TBD) | R13 |
| IV | **Stormtide** | Zephras Isle (area 16593, uiMap 2521, Map 2991: AT:1242; GDD:465; MAP:62) with Skywall and the Shrine of Akir | a storm chamber | bound elementals | Tempest | Dire Maul (429), Maraudon (349), Gnomeregan (90), Drowned City; Molten Core (409) dormant | R14 |
| V | **Beyond the Breakers** | Riverglades' The Forbidding Sea (area 16820: AT:1325) and Powderfuse Port (area 16727: AT:1299) | an open-sea horizon | giants and migrations | Leviathan | Deadmines, Drowned City | R15 |

### 2.3 The cap raises, in numbers

| After | Keeper cap | New rank at the old cap (names are placeholders) | XP for the new band (K27 continued) | Talent points | Tree capacity | Points ÷ capacity |
|---|---|---|---|---|---|---|
| v1.0 | 50 | Master Keeper at 40 (GDD:196) | 83,967 cumulative to 50 (GDD:166) | 48 (GDD:194) | about 90 (GDD:194) | 53 % |
| I | 60 | Grand Master Keeper at 50 | 48,581 | 58 | 105 | 55 % |
| II | 70 | owner names it, at 60 | 62,458 | 68 | 120 | 57 % |
| III | 80 | at 70 | 77,457 | 78 | 135 | 58 % |
| IV | 90 | at 80 | 93,501 | 88 | 150 | 59 % |
| V | 100 | at 90 | 110,526 | 98 | 165 | 59 % |

- **XP.** These come from K27's formula, 25 + 12·L^1.5 (GDD:166), which reproduces the GDD's cumulative 83,967 at level 50 [I].
- **Points.** Talents give one point a level, plus 2 from Feats (K55).
- **Capacity.** Each expansion adds one 5-point tier to each of the three trees, so capacity grows by 15 while points grow by 10. A build therefore stays a choice (GDD:419).
- **If `keepers-path.md` reshapes levels** (BR:88), read the table as relative: one band and one tier per expansion.

### 2.4 Provisional constants (X)

All values are DEFAULT (unconfirmed) and would live in `Data/Costs.lua` (GDD:130).

| X | Constant | Value |
|---|---|---|
| X1 | Shore levels and gate | Tide pools 2 / 4 / 6 (owned fish) and places 6 / 9 / 12. Opens at Keeper 40, or at Keeper 30 with 2 shore relics or 3 coast pages at ★★. Prices come from the pacing tool |
| X2 | Angler's tide | It flows in over 60 s once "while fishing" (K46: GDD:185) is true, and ebbs over 60 s when it lapses |
| X3 | Settler call | 50 catches on a page call one pair of each family that page lists, if the family's place exists. Otherwise the pair visits |
| X4 | Tidal affinity, wild | Copy frequency about 0.005 on curated marsh and coast pages (about 1 % carriers), and 0 elsewhere |
| X5 | New marks | Each works like Starlit: wild copy frequency about 0.006 on its region's pages (K49), 0.2 % mutation in its own habitat, and a floor at the 500th roe (K17) |
| X6 | Crab digging | At low tide, each crab brings up one buried mote every 2 played min. This is collection only |
| X7 | Frog chorus | At night, Shore visitor rolls get +10 % (K30) |
| X8 | Crews | Up to 3 settlers of a companion's family. Each adds 10 % to that companion's job speed or reach, never to production |
| X9 | Likeness | Costs 8 Comfort, as a centrepiece (K36). Whether it completes its relic set is Q5 |
| X10 | Habitat gate rule | A habitat opens 10 levels below the cap it raises, or 10 levels earlier still with its alternate key |
| X11 | Fathoms light | Gleam and Opaline give 1 each, Ghost 2, a lantern decor piece 1. Deep visitors need 1-6 |
| X12 | Moonwell | No wrong-salinity penalty (K62). Placid fish ×1.1, inside the ×4 cap (K42) |
| X13 | Stormglass | Flighty and Curious fish ×1.1, inside the ×4 cap. A squall after 10 catches in 10 played min (cosmetic) |
| X14 | Open Sea | Species of base scale ≥ 1.2 get ×1.1, inside the ×4 cap. A school crosses on every 10th catch on an open-sea page (cosmetic) |
| X15 | Other capacities | Fathoms, Moonwell, Stormglass and Open Sea hold 4 / 6 / 8 each, like the Grotto (K26) |

## 3. Expansion I: The Shore

Riverglades (area 16591, uiMap 2548: AT:1241; GDD:465) is Forever's own coast. Its Eastwind Shore has its own music, kit 352864 (ZoneMusic 3533: ZM:118; WA:451) [V]. The Riverglades roster in Curator is "a ready-made shore food chain: crabs, crawfish and makrura, murlocs, crocolisks and a threshadon, with Gul'gash on top" (BSA:169) [L]. Tortolla is "the patron ancient to all creatures who move effortlessly between land and sea" (https://warcraft.wiki.gg/wiki/Tortolla) [L], and Forever's Hyjal has a Child of Tortolla (NPC 249224, turtle display 7840: IB:175,237) [L]. The Shore is his beach.

### 3.1 Where it attaches to the tank window

- **Through the glass.** Saltreach, the coastal chamber (GDD:494), gets a "Shore" tab after it in the chamber tabs (GDD:697). The first time each session, opening it pans the camera sideways through Saltreach's glass onto the sand. The pan lasts 2 s or less and can be skipped (long unskippable reveals are ruled out: BR:110).
- **One scene at a time.** Only the chamber on view renders (GDD:489; K34). Drawing the tank and the Shore together in one window would double the actors and is unprobed, so this pitch never does it [I].
- **Compact strip.** In compact mode, a 2D beach strip runs under the tank. It uses sand 187040 (BSA:276) and round portraits from `SetPortraitTextureFromCreatureDisplayID` (BSA:202) [V API; I look], with no 3D actors.
- **Fallbacks,** in the decided order (OF:116): Focus 3D first (the newest settler, likenesses and the hovered actor), then an icon shore of round portraits.
- **Waterline.** The Forever swamp rim and wave textures 8140736 and 8141225 (BSA:278) over wet and dry sand 187044 and 187040 (BSA:276) [V files]. Drawing them with `SetTexture` is untested (BSA:282) [I].
- **Notices.** Shore events add one line to the trip summary (K48) and never a popup (BR:109-111).

### 3.2 Tides that follow the angler

- **High tide while you fish.** "While fishing" means a Fishing cast seen on `UNIT_SPELLCAST_SENT`, or a catch within 5 played min (K46: GDD:185; FAPI:300) [V event]. At high tide the tide pools join the sea, Tidal fish swim out, settlers wade, and buried motes float up.
- **Low tide otherwise.** The flats are exposed: crabs dig (X6) and turtles nest. Crocolisks and makrura bask in Sleep 100 by day (BSA:220-221), and the gilgoblin naps in Sleep 99-101 (BSA:225).
- **Day and night** come from `C_DateAndTime.IsDayTime` (FAPI:266) [V]. At night the lighthouse beam 190615 (BSA:258) sweeps the beach.
- **King tide.** Landing a Lunker (K41) or a Legend (K40) sends a surge up the whole beach for 60 s. It is cosmetic: a celebration of a wild catch that pity already guarantees in time (K15) [I].
- **No tide is a penalty, and there is no clock to wait for** (BR:109).

### 3.3 Who lives on the Shore

| Group | Who | How they come | Owned? |
|---|---|---|---|
| Shore residents | Darkclaw Lobster 13888 on crab body 1938, which already "walks the floor" (GDD:667); any fish with a Tidal copy (§3.6) | caught, as today | yes, through the Keep rule (OF:145) |
| Settlers | crabs, sea turtles, frogs, crocolisks | called by catches on their home pages (X3) | **not owned** under Q1 A (recommended); owned and bred under Q1 B |
| Village folk | murlocs, and makrura by the jetty | arrive with village stages (§3.7) | never owned, because they are people |
| Visitors | sirens and naga, seagulls, sea lions, offshore threshadons | rolled as K30 visitors, weighted by Shore decor and relics | never |
| Companions | the existing seven (GDD:530-538) plus the gilgoblin angler | as today | yes. Unslotted companions rest on the Shore |
| Likenesses | shore bosses (§3.9) | a first kill, once per account | a cosmetic relic, not a resident |

**Settler families and the pages that call them.** Display → model is [V]. NPC and zone placements are Curator's albums [L].

| Family | Patterns (display: home page) | Place it needs |
|---|---|---|
| Crabs | bronze 342 Westfall, sapphire 979 Darkshore, vermilion 1938 Durotar (WA:502-504); Shore Crawler 999, Trapclaw 1939 and Sand Crawler 5557 Riverglades (BSA:166); Windsong Crawler 139449, a Forever-only display, Zephras Isle (BSA:167) | a rock or shell |
| Sea turtles | white 2307 Thousand Needles (WA:508); 7114 The Hinterlands and 7046 Azshara (IB:224,229); Krek 143766, a Forever-only display, Riverglades (BSA:166) | open nest sand |
| Frogs | blue-spotted 6296 and tropical 6297, the Gustjumpers of Zephras Isle (NPCs 259005 and 259006: IB:237; WA:500-501) | a tide pool |
| Crocolisks | 1251 and albino 2850 Riverglades (BSA:166). If instance catches count (Q2), also 1035 from the Excavation Site and 2996 from Wailing Caverns (IB:145,148) | a basking log or rock |

- **No pattern is invented.** A page that lists no family calls none. The dark-diamond crab 147042, a Forever-only display with no home zone (WA:505), is called by a matched Seafoam pair (§3.6) [I].
- **Under Q1 B** (owned and bred), settlers would use ordinary care (GDD:269-287), the Reserve and Release. A **Pattern** trait whose values are the display IDs above would run on the same engine (GDD:368). The cost: a second record type, a wire protocol bump (GDD:581) and a migration.

### 3.4 Walking, basking, digging, nesting, fishing

| Behaviour | Who, with animation IDs | Evidence |
|---|---|---|
| Walk, run, swim | Every shore body has Stand 0, Walk 4, Run 5, SwimIdle 41 and Swim 42, except the sea lion (Shuffle 11-12) and the kelp elemental (Stand only) | BSA:208-228 |
| Bask | Crocolisks and makrura use Sleep 100. Sea lions and the gilgoblin use SitGround 96-98 and Sleep 99-101; seagulls use SitGround. Crabs, turtles, frogs and murlocs bask in Stand | BSA:220-227,234 |
| Dig | No model has a dig animation. A crab walks into a rock or shell prop and back out with a mote; the gilgoblin uses Loot 50; naga use Work 62 and Kneel 114-116 | BSA:235 |
| Nest | No turtle or murloc egg model exists. A turtle stands on `snake_nest_002` 202734 with the raptor eggs 199222-199225 as **stand-ins**. Murloc eggs are the 2D icons 294473 and 294479 (Listed) | BSA:260,270 |
| Fish | The gilgoblin, display 144023, has FishingCast 133 and FishingLoop 134 | BSA:225,237 |
| Come ashore | Naga use Emerge 224. The kelp elemental uses Submerge 201, Submerged 202 and Emerge 224 | BSA:222,228,236 |
| Moult | The makrura shells 198708 and 198712 carry Walk and Run, so a cast-off shell can wander off | BSA:253 |

These animations exist in the 71139 files [V]. Whether they play in a ModelScene needs the animation probe (P25; BSA:403). The fallback is Stand plus a motion path.

### 3.5 Shore-only care: places, not chores

- **The Shore asks for places.** Each family settles only where its place exists, bought from the Shore's own Comfort budget (K36: GDD:175). Called settlers with no place come as visitors and leave, and nothing is lost [I].
- **The tide feeds the shore.** Settlers need no feeding. Owned tide-pool fish use ordinary care, and Feed all covers them.
- **The Shore's mood floor** rises with Comfort, as in every chamber (≥ 80 % used: K36).
- This takes Neko Atsume's "food sets the visitors" and AbyssRium's growing centrepiece (VT:434,437) and turns them into placement: you build the beach and the beach fills [L/I].

### 3.6 Amphibious genetics: gills and lungs

- **Tidal is a fourth value of Water affinity,** alongside fresh, salt and twilight (locus 12: GDD:380). The 12-trait bloodline record (K16: GDD:155) and the GIFT and VISIT payloads (GDD:589-590) are therefore unchanged. Each copy has 4 bits, which leaves room for 16 values [I].
- **On screen,** in plain words (GDD:384): a fish with no Tidal copy reads "Gills". One copy reads "Gills and lungs": the fish crosses the waterline and is Content in tide pools as well as its native water. Two copies read "Lungs": the fish also lives on the mudflats and walks them at low tide.
- **Wild source.** Carriers appear only on curated marsh and coast pages (X4), for example the Wetlands, Swamp of Sorrows, Dustwallow Marsh and Riverglades. Water affinity is hidden (GDD:380), so a resident carrier shows a tell instead of a meter: at high tide it presses against the tide-pool glass, as Starlit carriers glint at night (GDD:377) [I].
- **Walking for real.** `Fish.m2` and the critter piranha body have Walk and Run but no Swim (BSA:241,298). So the species on those bodies can waddle: Brilliant Smallfish 6291 and Sagefish 21071 on 4878, and Deviate Fish 6522 and Oily Blackmouth 6358 on 143514 (GDD:658,662). Frenzy bodies wait for `HasAnimation` (P25).
- **The Deviate line.** Deviate Fish 6522 is reported fished in Wailing Caverns (IB:182) [L], which makes it the natural first walking-fish project.
- **The Seafoam mark** is a new value of locus 9 (GDD:377). Wild carriers live on coast pages (X5), and it mutates only in tide pools (K17). A matched pair adds +12, as Starlit does (K14).
- **The Keep rule is unchanged.** It decides at catch time (OF:145), before any tell can show. Like Starlit carriers, Tidal carriers are kept by hand, with "Ask me" or "keep everything", or found by Study, the ray seer or breeding evidence (GDD:356,383).

### 3.7 The murloc village

| Stage | Unlock (any one) | Adds | Assets (stand-ins named) |
|---|---|---|---|
| Camp | any murloc-coast page at ★ | a hut, a crab basket, 2 villagers | `WaterHut01` 190430, a Swamp of Sorrows water hut, because no murloc hut model exists (BSA:257,269-270); crab basket 195350 (BSA:259) |
| Hamlet | 3 murloc-coast pages at ★★ | a second hut, nets, the altar | `WaterHut02` 190431, cargo net 198090 (BSA:259), `MurlocAltar_01` 198717 (WA:309) |
| Village | a murloc boss relic (Gelihast 2914, 2763 or 2704; Mutanus 592; Cookie 2746), or 6 pages at ★★ | the great pearl and hatchlings | `GreatPearl_01` 198719 (WA:310); baby murloc displays 15393, 15394, 15396, 15397 and 15398 (BSA:187) |
| Elder's seat | any murloc likeness | the elder, in a look you choose | Gelihast 1773, Mutanus 4088, Cookie 1305 (BSA:122,126-127) or Umbra 144022 (BSA:139) |

- **Murloc-coast pages** are the zones where research places murlocs: Westfall, Darkshore, Ashenvale, Hillsbrad, Redridge, Tirisfal, Stranglethorn, Swamp of Sorrows, Dustwallow and Riverglades (IB:221-236) [L].
- **Its job.** The village is the murloc gleaner's home, and up to 3 villagers crew it (X8). This is quality of life only.
- **Its look.** The atlas `islands-queue-card-whisperingreef-murlocs` (BSA:349, Listed) is its Collections card, and `INV_Misc_Head_Murloc_01` 134169 (WA:54) is its icon.

### 3.8 Shore decor, look and sound

| Set | Pieces (fileIDs) | Source |
|---|---|---|
| Lighthouse point | `WestfallLighthouse` 190515, beam 190615, boulder 190623, driftwood 190574 (BSA:254-255,258) | the Westfall page at ★★ |
| Fisher's jetty | dock 201524, Jinyu fish trap 633051, Jinyu fishing rack 630748, fishing basket 195352, bait-and-tackle sign 189879 (BSA:256,259,263) | the Riverglades page at ★★ |
| Powderfuse holiday | bucket 320486, parasol 320489, shovel 320491, towel 320493, beach chair 321803 (BSA:261) | Powderfuse (faction 2827: FAC:253) at Honored, or the Riverglades page at ★★★ |
| Palm cove | `DurotarPalm01-03` 201800-201802, fallen palm 368831, floating palm 368835 (BSA:252) | the Durotar page at ★★ |
| Tide pool | anemones 201279 and 201280, urchins 201281 and 201357, coral 201288, rock 201305 (BSA:254), foam 317230 (BSA:277) | the first Tidal fish |
| Beachcomber | Azshara shells 201310, 201312, 201316 and 201323, and barnacle rock 201284 (BSA:253-254) | any 5 Finds |

- **Backdrop.** The Darkspear Islands loading screen 8423398 (WA:353) [V row; I drawn]. On the horizon, the Tuskarr turtle boat 200045 crosses using ShipMoving (BSA:262).
- **Music.** The Eastwind Shore kit 352864 by day (ZM:118; WA:451), played with `PlaySound(kit)` (GDD:515).
- **Effects.** Bubble kit 4149 (BSA:369) and splash 248020 (BSA:371).

### 3.9 Shore relics: dungeons, rares and raids

Kills are detected with S5 (§9); the IDs are DungeonEncounter rows (BSA:87-102) [V]. Boss → display links are [L].

| Source | Likeness (display) | Style it unlocks | Trophy plaque (item) |
|---|---|---|---|
| Excavation Site: Wetlands (Map 2998): Saltspine 3480 | the albino crocolisk 144209, a Forever-only display (BSA:135), basking in Sleep 100 | none | Saltscale Girdle 273023 (IB:207) |
| Wailing Caverns (Map 43): Kresh 587, Mutanus 592, Skum 589 | Kresh, blue turtle 5126 (BSA:125); Mutanus 4088 (BSA:126) | turtle steward → Kresh; murloc gleaner → Mutanus | Kresh's Back 13245, Skum's Bucket 273137 (IB:201) |
| Blackfathom Deeps (Map 48): Ghamoo-ra 2916/2761/2697, Gelihast 2914/2763/2704, Lady Sarevess 2915/2762/2699 (BSA:87-89) | red turtle 5027, orange murloc 1773, siren 4979 (BSA:120-122) | steward → Ghamoo-ra; gleaner → Gelihast | Blueprint: Fishing Rack 273141 (IB:198) |
| Deadmines (Map 36): Cookie 2746 | blue murloc 1305 (BSA:127) | gleaner → Cookie | Blueprint: Cookie's Feast 273102 (IB:200) |
| Alcaz Prison (Map 2994): Tidemistress Ca'zass 3410 | siren 4973 (BSA:134). Sirens then rise from the surf at night | none | Ca'zass's Head 273883 (IB:206) |
| Lord Angler (NPC 14236), an open-world rare with no encounter row (BSA:105) | makrura 14257 (IB:226), unlocked on loot of the Ravaged Fishing Pole 285094 (S7; FF:116) | makrura valet → Lord Angler | the pole |
| Gill (NPC 264177), a Drowned City rare | none | unlocks the gilgoblin angler, on loot of Gill's Gills 286646 or the Tidebound Dagger 286649 (S7; IB:205) | Gill's Gills |
| Raids | None of Forever's three raids is aquatic (IB:7,172-174), so the Shore has no raid relic [I] | none | none |

**Talent tier (example).** Husbandry: +1 tide-pool slot. Trade: crab digging ×1.5 (QoL). Lore: settlers are called at 40 catches instead of 50.

## 4. Expansion II: Fathoms (deep waters and ruins)

- **Anchor.** The Drowned City (Map 2970) is a risen troll city with naga, a wrecked pirate ship and a dive entrance (IB:9,248) [V Blizzard]. Its subzones include Deep Archives 17039, Altar of the Serpent 17040, Abyssal Dais 17042 and The Unsinkable 17043 (area IDs: AT:1395-1399) [V]. Its music is the naga kit 363078 (WA:449), and its backdrop is the loading screen 7963741 (WA:352).
- **Habitat.** The floor of the Twilight Grotto (GDD:495) opens onto the Fathoms: heavy fog and no daylight. Scene fog and light on actors need P3 (GDD:794).
- **Mechanic 1: lanterns.** The only light comes from residents' sheens: Gleam and Opaline glow, and Ghost glows brightest (X11). Deep visitors appear only when the light reaches their threshold, which gives sheened fish, made only by catches and breeding, a second job [I].
- **Mechanic 2: the Drowned Archive.** A centrepiece that Finds restore (junk, containers and bottles: GDD:477). Each first Find of a kind lifts a ruin piece back into place, in stages at 5, 15 and 30 Finds. The pieces are the naga statue 201452, trident 366782, `BFD_NagaBrazier` 201422, troll serpent statue 190348, serpent statue 190304, giant snake skull 201486, Vashj'ir bush coral 344225 and abyssal coral tube 306867 (WA:306-313,333; GOP:2641). The great pearl 112666 crowns it (WA:330).
- **Creature class: deepkin,** visitors and likenesses only. Naga 4762, 4763 and 4764; sirens 4972-4975, 4979 and 4982; the naga lord 144487; sea snake 142288; sea serpent 138221; threshadons 1816, 2836 and 14390; mana ray 130113; Umbra 144022; and Gill 144023 (IB:143,255-266; WA:513-516).
- **Codex chapter: dungeon waters.** Each instance gets a page keyed by Map ID (S4). These pages are **Observed-only**, with no species list until this account catches something there (source tags: GDD:466), because no Forever instance's species are known (IB:15,186-188,297). They exist only if Q2 lets instance catches count (IB:298; IS:99).
- **The deep stirs.** A Lunker caught on a dungeon page brings that dungeon's likeness for a visit, or its silhouette if you have not killed the boss [I].
- **Zin'aka.** The Lurker's body, 143835, is Zin'aka's (GDD:542; IB:139). After any Drowned City clear (S5: 3474-3476, 3478, 3479 or 3511), the Lurker takes its name and moves to the Fathoms' edge with the spectral-shark kit 243003 (BSA:372). It is cosmetic.
- **Likenesses.**
  - Aku'mai (2910, 2767 or 2891): hydra 2837, the only display with that silver skin (BSA:119,144-146), with Curator's acid-breath kits 2373 and 805 (BSA:366).
  - Old Serra'kis (2912 or 2765): threshadon 1816 (BSA:123).
  - Var'Taka (3475): naga lord 144487 with the water-cyclone kit 2896 (BSA:136,364).
  - Gahz'rilla (594): hydra 7271 (BSA:129).
  - Min'loth (3479): his serpent form's display is ID TBD from a client probe (BSA:157,401).
- **Styles and plaques.** The Primeval Elemental (3511) gives the kelp tender a style; DBM says display 129945 and Curator says 143898, so screenshot both (BSA:137). Captain Dreadrise (3476) gives "The Unsinkable" wreck set: wrecked rowboat 190677, anchors 197836 and 197838, and ship's bell 200891 (WA:293-297). Jammal'an (Sunken Temple, 3589 or 488) gives a Blueprint: Fishing Hut 273119 plaque (IB:124,199). Hydromancer Velratha (593) gives Tiara of the Deep 9234 and Wall of Water 274652 plaques (IB:209).
- **Dormant hook.** Zul'Gurub's Gahz'ranka is encounter 790, with the Mudskunk Lure 19974, the Zulian Mudskunk 19975 and Pagle's Pointe, area 3419 (IB:162-166). If Zul'Gurub opens, a Zulian Mudskunk caught at Pagle's Pointe raises his likeness, hydra 15288 (BSA:130). None of this exists at launch (IB:168).
- **Gate.** Keeper 50 (X10), or Keeper 40 with any Drowned City clear, 15 Finds, or a dive to Sunken Hollow (exterior area 17853 under Stranglethorn: AT:1376; S11 + S12). The instance has its own Sunken Hollow, area 17037 (AT:1393), so the dive check also requires "not in an instance" (S4).
- **Talent tier (example).** Husbandry: +1 Fathoms slot. Trade: Archive pieces cost 1 less Comfort. Lore: +1 light from each sheened fish.

## 5. Expansion III: Wellspring (hidden springs and Mount Hyjal)

- **Anchor.** Mount Hyjal (area 616, uiMap 2482) is Forever's level 55-60 zone, fished at 326/425, where Raw Redgill 13758 and Raw Whitescale Salmon 13889 are sampled (FF:13,136) [L].
  - Illidan made a second Well of Eternity at Hyjal with vials from the first, and Nordrassil "became a seal over the fount of power" (https://warcraft.wiki.gg/wiki/Well_of_Eternity) [L].
  - Forever's Hyjal subzones include the Shrine of Aviana 16867, Malorne's Retreat 17144 and the Cradle of Tranquility 17145 (area IDs: AT:1331,1351-1352), but none is named as a spring. "Wellspring is Hyjal" is therefore INFERRED.
  - The Guardians of Hyjal are faction 2765 (FAC:229), and Hyjal's music is kit 359855 (ZoneMusic 3546: ZM:123) [V].
- **Habitat: the Moonwell.** Its water is sacred: every species is Content there, with no wrong-salinity penalty and no Water-affinity check (X12, K62). It is also the only chamber where kin crosses (R8: GDD:400,934) may spawn [I].
- **Mechanic 1: spring stones.** The first catch at each named spring or fall sets a stone in the Moonwell's rim, with stages at 3, 6 and all. The springs are keyed by area ID (AT:52,62,228-229,376,396,474,738,751,833): Golakka Hot Springs 543, Frostfire Hot Springs 2246, Wellspring Lake 266, Wellspring River 265, Moonwell 425, Cliffspring Falls 445, Bloodvenom Falls 1765, Nek'mani Wellspring 1738, Thunder Falls 61 and Stonewatch Falls 71.
  - **Signal.** At runtime, compare `GetSubZoneText()` (GLOB:20826) with `C_Map.GetAreaInfo(areaID)` (UIDOC/MapDocumentation.lua:34-46), and check the parent zone's uiMap (S3), because names repeat. The client localizes both strings, so the key stays the ID. This needs client probe P28.
  - Whether each spring has fishable water is unconfirmed, so Observed catches prune the list [I].
- **Mechanic 2: still water.** Placid fish get ×1.1 in the Moonwell (X12), which gives temperament (GDD:375) a home [I].
- **Creature class: Tortolla's brood.** Tortolla, the patron of creatures between land and sea ([L] above), ties the Wellspring back to the Shore.
  - The Child of Tortolla (NPC 249224, turtle display 7840: IB:237) visits once the Hyjal page reaches ★★.
  - Tortolla's shrine, a centrepiece, grows with the Shore's turtle settlers. Its **stand-ins** are the Darkshore giant-sea-turtle doodads 201475 and 201476 (GOP:2661-2662).
  - Turning in quest 96561, which ends at Hyjal's "Broken Fishing Basket" object 654150 (FF:136), adds a fishing basket, 195352 (BSA:259), to the rim.
- **Look.** `ElvenFountain` 198754, `MoonWellLight` 198798 and `NightElfMoonWell_nowater` 523791 (GOP:1758,1768,2655); waterfalls 200202, 200203 and 201929 (GOP:2297-2298,2723); the Un'Goro geyser 202766 (GOP:2880); and the blue lantern 191096 (WA:317). The moonwell WMOs 112871, 112873 and 112877 (GOP:3215-3217) are out, because no source shows a ModelScene actor loading a WMO [I].
- **Raids.** Hyjal Summit (20 players, 13 bosses) and Barrow Deeps (10 players, 8 bosses) open on 9 Dec 2026 (IB:7). Neither has a Map or DungeonEncounter row in 71139 (IS:14,147), so their encounter IDs are TBD from the DungeonEncounter DB2 after the patch. Blizzard calls Hyjal Summit's first boss "an ancient guardian" and describes the Barrow Deeps as linking "the Night Elves' barrow dens" (IB:172-173) [V]. No source ties water to either raid (IB:174), so their relics are thematic crowns [I]:
  - Hyjal Summit gives the Moonwell a night-sky backdrop, whose ID is TBD from a loading-screen row after the patch.
  - Barrow Deeps gives barrow lanterns, with the blue lantern 191096 as a stand-in.
  - Retroactive credit through "Conqueror of the Wilds" (62034, 64019) and "Conqueror of the Deeps" (62035, 64020) (IS:194) needs client probe P27.
- **Gate.** Keeper 60, or Keeper 50 with 3 spring stones or the Hyjal page at ★★ (X10).
- **Talent tier (example).** Husbandry: kin-cross clutches get +1 roe. Trade: +1 Moonwell slot. Lore: the Child of Tortolla visits twice as often.

## 6. Expansion IV: Stormtide (elemental tides and Zephras Isle)

- **Anchor.** Zephras Isle is the Skyborne start zone (FF:132), and the client has player faction rows for the Skyborne, 2794 and 2795 (FAC:241-242) [V/L]. Its subzones include Windsong Lake 16625, the Shrine of Akir 16629, the Sanctum of Storms 16679, Skywall 17221 and Rise of Spirits 16988 (area IDs: AT:1261,1264,1292,1355,1344). The Shrine of Akir has its own music, kit 352868 (ZM:122) [V].
  - The Hydraxian Waterlords are faction 749, "elementals [that] have made their home on the islands east of Azshara. Sworn enemies of the armies of Ragnaros" (FAC:161) [V].
  - The Earthen Ring is faction 2787, which its DB2 text calls "Horde-aligned" (FAC:238) [V].
- **Habitat: the Stormglass.** Water in motion: currents, rain on the glass and a waterspout (kit 2896: BSA:364).
- **Mechanic 1: current riders.** Flighty and Curious fish get ×1.1 in the Stormglass (X13). This is the counterpart of the Moonwell's still water: a temperament gets a place to shine instead of a penalty [I].
- **Mechanic 2: squalls.** 10 catches in 10 played min raise a squall: rain, a waterspout, and the tide spirit (GDD:538) rising. Luremaster bursts help (FF:9). It is cosmetic [I].
- **Creature class: bound elementals,** as likenesses and styles, never bred:
  - Hydrospawn 5489 (Dire Maul, 344: BSA:133).
  - Noxxion 11172 (Maraudon, 422: BSA:131).
  - Viscous Fallout 5497 (Gnomeregan, 2769 or 2928: BSA:95,128).
  - The Primeval Elemental (the Drowned City, 3511).
  - Duke Hydraxis 10849 (NPC 13278 in Azshara: IB:224), who visits as the Hydraxian emissary once faction 749 is at Honored (S8; needs P29).
- **Zephras callings.** The Zephras Isle page (uiMap 2521) gains a storm row:
  - Its Windsong Crawlers (139449) and Gustjumper frogs already settle on the Shore from this page (§3.3).
  - The Musical Gustjumper (NPC 259006, frog 6297) now leads the frog chorus.
  - The Lost One (NPC 256028, threshadon 14390: IB:237) is a rare Stormglass visitor.
  - The page's band is 1/25 (FF:13,132), so a brand-new angler can chase its Legend.
- **Backdrop.** The Zephras Isle loading screen 7950679 (WA:356).
- **Dormant hook.** Molten Core (Map 409) exists in data only (IB:82). Because the Hydraxians are Ragnaros's enemies (FAC:161), if MC opens its clears could add a Hydraxian set [I].
- **Gate.** Keeper 70, or Keeper 60 with Hydraxian Honored or the Zephras Isle page at ★★★ (X10).
- **Talent tier (example).** Husbandry: +1 Stormglass slot. Trade: a squall also sweeps the floor (QoL). Lore: elemental visitors +20 %.

## 7. Expansion V: Beyond the Breakers (the open sea)

- **Anchor.** Riverglades' The Forbidding Sea (area 16820) and Powderfuse Port (area 16727). Powderfuse is faction 2827, "a strong arm of the Steamwheedle Cartel, this port is home to seafaring sailors and back-alley dealers spanning the eastern sea trading routes" (FAC:253) [V]. The Bloodsail Buccaneers are faction 87 (FAC:84), and "Bloodsail Admiral" is CharTitles 144 (BSA:351) [V]. Powderfuse Port's music is kit 363525 (WA:452).
- **Habitat: the Open Sea,** a horizon chamber with a surface and a drop-off. The Tuskarr turtle boat 200045 crosses using its ShipStart, ShipMoving and ShipStop animations (BSA:262).
- **Mechanic 1: big water.** Species of base scale ≥ 1.2 get ×1.1 here (X14). They are Sunscale Salmon 13760 (1.2), Whitescale Salmon 13889 (1.3), Plated Armorfish 13890 (1.3) and Glossy Mightfish 13754 (1.4) (GDD:658-662) [I].
- **Mechanic 2: migrations.** Every 10th catch on an open-sea page sends a school across the horizon (fish-school kit 266149: BSA:373), and a Lunker sends a giant [I].
- **Creature class: giants,** as visitors and likenesses:
  - Gul'gash (NPC 259758, sea giant 12812), a Riverglades rare (IB:236; BSA:141).
  - The Monstrous Threshadon 992 (BSA:166), and Blightsculler 146542, a Forever-only threshadon display (BSA:178; WA:114).
  - Sea giants 170 and 10039 (IB:265); sharks 12192 and 12193 and hammerhead 2851 (WA:509-511); and orca 4591, which has a DB2 row only (WA:517).
  - A sighting counts through `UnitCreatureID` on target or mouseover, which returns a plain number outside instances (IS:71). Seeing it on a rare needs P30.
- **Pirate cove set:** wrecked rowboat 190677, rowboat 190104, anchors 197836 and 197838, ship's bell 200891 and cargo nets 198090 and 198091 (WA:293-297; BSA:259,262). Its music is the pirate tavern kit 362851 or the Kul Tiras high-seas file 1781896 (WA:453,460). The keys are Bloodsail standing (S8), the "Bloodsail Admiral" title (S14) or the Riverglades page at ★★, the last of which is the pure angler's path.
- **Pirate likenesses.** Captain Dreadrise (3476; orc display 142144: BSA:155) becomes a figurehead, and Cookie (2746) becomes the ship's cook [I].
- **Raid.** None fits this theme. A raid reportedly returning in summer 2027 is unnamed (IB:167) [L], so it is TBD.
- **Gate.** Keeper 80, or Keeper 70 with the Riverglades page at ★★★ (X10).
- **Talent tier (example).** Husbandry: +1 Open Sea slot. Trade: the Open Sea's floor cap +25 % (K9). Lore: giants visit twice as often.

## 8. Bosses as tank members, pets and rare cosmetics (rules for every expansion)

- **Likeness.** The boss's own display, sized at render time to about 3 yd with `GetActiveBoundingBox` and `SetScale` (BSA:194-199). For example, Aku'mai's factor is about ×0.18 (BSA:119).
  - Whether the display's own model scale is applied is still open (BSA:200,415; probe P26).
  - A likeness is never fed, bred or counted as a resident (GDD:87), and it produces nothing.
  - It costs 8 Comfort, as a centrepiece (X9). Q5 asks whether it completes its relic set, worth +5 % in its chamber inside the ×4 cap (K36, K42).
- **Style.** A companion can wear a boss's display. The turtle steward can wear Kresh 5126, Ghamoo-ra 5027 or the Child of Tortolla 7840. The murloc gleaner can wear Gelihast 1773, Cookie 1305, Mutanus 4088 or Umbra 144022. The makrura valet can wear Lord Angler 14257, and the kelp tender the Primeval Elemental (129945 or 143898). The tide spirit can wear Hydrospawn 5489 or Duke Hydraxis 10849, and the croaker the Frog Familiar 148792 (BSA:190). Styles are cosmetic.
- **Pets the account already owns visit the Shore.** These are Murky (creature 15186), Gurky (16069) and the Frog Familiar (268744) (BSA:186-190), and the Bitter Baitling (item 276275, Jang's coin pet: FF:99). Reading the pet journal is unresearched (WPS:48), so this needs client probe P32.
- **Reveal.** The next time the tank opens out of combat, a BossBanner-style toast plays, using the `BossBanner-*` atlases Forever loads (BSA:345). The likeness then arrives in a water column (kit 270748: BSA:371). The whole beat lasts 3 s or less and can be skipped (BR:110).
- **Card.** The likeness card uses the gold winged boss ring (BSA:347) and, where one is Listed, the Encounter Journal portrait: Aku'mai 607532, Gelihast 607609, Kresh 607676 (BSA:329). Loading these with `SetTexture` is untested (BSA:336).
- **Plaques.** Boss-loot trophies mount on the Trophy Wall when looted (S7), inside K61's +10 % cap (GDD:200).
- **Detection follows IS §9.**
  - `ENCOUNTER_END` with success == 1, guarded by `issecretvalue`, confirmed by `isKilled`, and keyed on the whole ID set (IS:13,219-221).
  - Retroactive credit through Legacy Spelunker criteria (62031-62033 and 64016-64018) and statistics needs client probe P27 (IS:185,206-207).
  - Never names, GUIDs, yells or the combat log (IS:222).
  - Rares outside the encounter frame (Lord Angler, Gill, Umbra, Zin'aka) have no encounter row (BSA:105), and their identity is secret inside instances (IS:70-71). They key on loot item IDs (S7), or are marked "needs client probe".
- **GDD fix.** This replaces §6.9's "loot-a-boss fallback" (GDD:559), which never credits in Forever dungeons (IS:156).

## 9. The ideas

**Signals.** Each idea names its signal by code.

| S | Signal | Source | Tier |
|---|---|---|---|
| S1 | Fishing cast: `UNIT_SPELLCAST_SENT` with a Fishing spell ID (K46) | GDD:185; FAPI:300 | V event |
| S2 | Confirmed catch: `LOOT_READY` + `IsFishingLoot()` + its `CHAT_MSG_LOOT` receipt | GDD:218; FAPI:7 | V code; P1 open |
| S3 | Zone page: `ZONE_CHANGED_NEW_AREA` + `C_Map.GetBestMapForUnit` (uiMap) | FAPI:269-270 | V |
| S4 | In an instance: `IsInInstance()` and the 8th return of `GetInstanceInfo()` (Map ID) | IS:7,90-91 | V plain; L that it equals the Map ID |
| S5 | Boss kill: `ENCOUNTER_END` success == 1 behind `issecretvalue`, then `isKilled` | IS:9,157,217-221 | V |
| S6 | Retroactive clear: Legacy Spelunker and Conqueror criteria; `GetStatistic` | IS:189-196,206-207 | V data; needs client probe (P27) |
| S7 | Loot receipt: the item ID in `CHAT_MSG_LOOT`, plain in instances | IS:79,162 | V |
| S8 | Standing: `C_Reputation.GetFactionDataByID` on `UPDATE_FACTION` | IS:174-176 | V API; these faction IDs need client probe (P29) |
| S9 | Day or night: `C_DateAndTime.IsDayTime`; server time | FAPI:266-267 | V |
| S10 | Open-world sighting: `UnitCreatureID` on target or mouseover | IS:70-71 | V outside instances; a rare needs client probe (P30) |
| S11 | Named subzone: `GetSubZoneText()` equals `C_Map.GetAreaInfo(areaID)`, checked together with the parent zone's uiMap (S3) because names repeat (Bloodvenom Falls is area 1765 and area 15811: AT:751,1092) | GLOB:20826; UIDOC/MapDocumentation.lua:34-46 | V exists; needs client probe (P28) |
| S12 | Under water: `IsSubmerged`, `IsSwimming`, `MIRROR_TIMER_START` | UIDOC/UnitDocumentation.lua:450-479,3669-3682; GLOB:24136,24138 | V exists; needs client probe (P31) |
| S13 | Quest turn-in: `QUEST_TURNED_IN` | IS:172 | V |
| S14 | Title known: `IsTitleKnown(maskID)` | BSA:351 | V |
| S15 | Tank state only, with no client signal | n/a | n/a |

**Power** is measured against K42 (GDD:181). "Cosmetic" means no effect, "QoL" means collection or care convenience only, "inside ×4" means a multiplier counted under the cap, and "outside cap" means a resident's own rate or a removed penalty.

| # | Idea | Trigger or acquisition | Tank behaviour or effect | Rarity | Power | Assets (IDs) | Signal |
|---|---|---|---|---|---|---|---|
| I-1 | **The Shore** | X1 | A beach through Saltreach's glass, with tide pools for owned fish | guaranteed | capacity | sand 187040 and 187044 (BSA:276); rim 8140736 (BSA:278); backdrop 8423398 (WA:353) | S15 |
| I-2 | **Angler's tide** | fishing (K46) | High tide while you fish, ebb 5 min after. Pools open, settlers wade, buried motes rise | always | none | foam 317230 (BSA:277); bubbles kit 4149 (BSA:369) | S1, S2 |
| I-3 | **King tide** | a Lunker or Legend catch | The surf floods the beach for 60 s and settlers ride it; one trip-summary line | as rare as Lunkers (pity K15) | cosmetic | wave kit 276992, splash 248020 (BSA:371) | S2 |
| I-4 | **Darkclaw on the sand** | catch Darkclaw Lobster 13888 | The first shore resident; it walks the sand at low tide | as caught | its own rate | crab body 1938 (GDD:667); Walk 4 (BSA:212) | S2 |
| I-5 | **Settlers called by catches** | 50 catches on a home page, plus a place (X3) | A pair of that page's crabs, turtles, frogs or crocolisks settles for good (§3.3) | deterministic | none (Q1 A) | displays in §3.3 | S2, S3 |
| I-6 | **Places, not chores** | place a family's place from the Shore's Comfort budget | Lets a family settle; mood floor as K36 | n/a | Comfort only | rocks 201305 and 201284, nest 202734, log 201503, anemone 201279 (BSA:254-260) | S15 |
| I-7 | **Crab diggers** | crab settlers | At low tide each crab walks into a rock or shell and comes back with a buried mote (X6) | n/a | QoL | crab Walk 4, Run 5 (BSA:212); shell 201310 (BSA:253) | S15 |
| I-8 | **Hatch run** | turtle settlers with nest sand, after 3 server days | Hatchlings, a turtle body at small scale, race to the surf at dawn | n/a | cosmetic | turtle 1244 (WA:506); raptor-egg stand-ins 199222-199225 (BSA:260) | S9 |
| I-9 | **Frog chorus** | frog settlers, at night | Shore visitor rolls +10 % (X7) | n/a | visitor gifts (K30) | frogs 6296 and 6297 (WA:500-501) | S9 |
| I-10 | **Gills and lungs** | wild Tidal carriers on marsh and coast pages (X4), then breeding | A "Gills and lungs" fish crosses into the tide pools; a "Lungs" fish also walks the flats | about 1 % carriers | capacity | bodies 4878 and 143514 (GDD:658,662); Walk without Swim (BSA:241) | S2 |
| I-11 | **The walking Deviate** | breed a Deviate Fish 6522 with two Tidal copies | It climbs out and waddles; a Feat and a title | bred | its own rate | piranha body 143514 (GDD:662); IB:182 | S2 |
| I-12 | **The murloc village** | murloc-coast pages, a murloc relic or a likeness (§3.7) | Four stages; the gleaner's home; villagers crew it | deterministic | QoL | huts 190430 and 190431, altar 198717, pearl 198719, babies 15393-15398 (BSA:187,257; WA:309-310) | S2, S3, S5 |
| I-13 | **Companions' beach** | always | Unslotted companions rest on the Shore; a slotted one takes up to 3 kin as crew (X8) | n/a | QoL | companion displays (GDD:530-538) | S15 |
| I-14 | **Gilgoblin angler** | loot Gill's Gills 286646 or the Tidebound Dagger 286649, any Drowned City clear, or on sale at Keeper 45 | A companion who casts when you cast; each catch sweeps one chamber's floor | deterministic | QoL | gilgoblin 144023; FishingCast 133, FishingLoop 134 (BSA:225) | S1, S5, S7 |
| I-15 | **Siren nights** | a siren relic: Ca'zass 3410, or Sarevess 2915/2762/2699 | At night, sirens Emerge from the surf and sing | visitor roll, no pity (GDD:984) | visitor gifts | sirens 4973 and 4979 (BSA:121,134); Emerge 224 (BSA:222) | S5, S9 |
| I-16 | **Gulls and sea lions** | Shore level 2 | Gulls peck the sand (Loot 50) and drop a buried mote; sea lions doze on the rocks | visitor roll | visitor gifts | gull 145329, sea lion 2428 (BSA:226-227) | S15 |
| I-17 | **Moulted shells** | a crab or makrura grows | It leaves a shell that wanders off and becomes decor | first per family | cosmetic | makrura shells 198708 and 198712 (BSA:253) | S15 |
| I-18 | **Shore decor sets** | page stars, Finds, Powderfuse standing | Six sets (§3.8); a complete set gives +5 % in the Shore | n/a | inside ×4 (K36) | §3.8 | S3, S8 |
| I-19 | **Shore likenesses and styles** | a first kill, keyed on the whole ID set (§3.9) | A living centrepiece and a companion style | once per account | cosmetic, or a set piece (Q5) | 5126, 5027, 1773, 4088, 1305, 144209 (BSA:120-135) | S5, S6 |
| I-20 | **Shore plaques** | loot of shore trophies | Trophy Wall plaques | as looted | inside K61's +10 % | 273141, 273102, 273137, 13245, 273883, 273023, 285094 (IB:198-207,211) | S7 |
| I-21 | **Pre-patch** | the update is installed before the Shore opens | Called settlers press against Saltreach's glass | n/a | cosmetic | settler displays (§3.3) | S15 |
| I-22 | **Pets you already own** | the account knows Murky 15186, Gurky 16069, the Frog Familiar 268744 or the Bitter Baitling 276275 | They visit the Shore | deterministic | cosmetic | BSA:186-190; FF:99 | needs client probe (P32) |
| II-1 | **The Fathoms** | Keeper 50, or Keeper 40 with a key (§4) | A dark chamber below the Grotto | guaranteed | capacity | backdrop 7963741 (WA:352); music 363078 (WA:449) | S15 |
| II-2 | **Lanterns** | sheened residents placed in the Fathoms | Their light admits deep visitors (X11) | n/a | visitor gifts | sparkle actor 166027 (GDD:678); lantern 191096 (WA:317) | S15 |
| II-3 | **The Drowned Archive** | Finds at 5, 15 and 30 | Ruins rise in stages | deterministic | cosmetic | 201452, 366782, 201422, 190348, 190304, 201486, 344225, 306867 (WA:306-313,333; GOP:2641) | S2 |
| II-4 | **Dungeon waters** | catching inside an instance (Q2) | An Observed-only page per Map ID, each with its own Legend | as caught | Codex rewards (K12) | Maps 36, 43, 48, 109, 349, 2970, 2998 (IB:180-188) | S2, S4 |
| II-5 | **The deep stirs** | a Lunker on a dungeon page | That dungeon's likeness visits, or its silhouette if the boss is unkilled | Lunker pity (K15) | cosmetic | water-column kit 270748 (BSA:371) | S2, S4 |
| II-6 | **Zin'aka** | any Drowned City clear | The Lurker takes its name and moves to the Fathoms' edge | once | the Lurker's purse (K63) | 143835; kit 243003 (BSA:138,372) | S5 |
| II-7 | **Deep likenesses** | Aku'mai 2910/2767/2891, Old Serra'kis 2912/2765, Var'Taka 3475, Gahz'rilla 594, Min'loth 3479 | Living centrepieces over the Archive | once each | cosmetic, or Q5 | 2837, 1816, 144487 with kit 2896, 7271; Min'loth's serpent ID TBD from a client probe (BSA:119,123,129,136,157) | S5, S6 |
| II-8 | **The dive key** | swim down to the exterior Sunken Hollow, area 17853 | An alternate key to the Fathoms, and a Feat | once | none | AT:1376 | S4, S11, S12 |
| II-9 | **Gahz'ranka, dormant** | if Zul'Gurub opens: a Zulian Mudskunk 19975 caught at Pagle's Pointe, area 3419 | His likeness rises | once | cosmetic | hydra 15288 (BSA:130); IB:162-168 | S2, S11 |
| III-1 | **The Moonwell** | Keeper 60, or Keeper 50 with a key (§5) | Sacred water, so any species is Content; home of kin crosses; Placid ×1.1 | guaranteed | capacity; outside cap (removes ×0.9); Placid inside ×4 | 198754, 523791, 198798 (GOP:1758,1768,2655) | S15 |
| III-2 | **Spring stones** | the first catch at a named spring or fall (§5) | A stone in the Moonwell's rim; stages at 3, 6 and all | deterministic | Codex XP | area IDs in §5 | S2, S11 |
| III-3 | **Tortolla's shrine** | turtle settlers and the Hyjal page at ★★; optionally Guardians of Hyjal standing | A turtle shrine; the Child of Tortolla visits | deterministic | cosmetic | 201475 and 201476 (GOP:2661-2662); 7840 (IB:237); faction 2765 (FAC:229) | S3, S8 |
| III-4 | **The broken basket** | turn in quest 96561, which ends at object 654150 | A broken fishing basket on the Moonwell's rim | once | cosmetic | basket 195352 (BSA:259); FF:136 | S13 |
| III-5 | **Raid crowns** | a first Hyjal Summit or Barrow Deeps clear | A night-sky backdrop; barrow lanterns | once each | cosmetic | encounter IDs TBD from DungeonEncounter after 9 Dec (IS:147); lantern 191096 (WA:317) | S5, S6 (P33) |
| IV-1 | **The Stormglass** | Keeper 70, or Keeper 60 with a key (§6) | Moving water; Flighty and Curious ×1.1 (X13) | guaranteed | capacity; inside ×4 | backdrop 7950679 (WA:356); music 352868 (ZM:122) | S15 |
| IV-2 | **Squalls** | 10 catches in 10 played min | Rain, a waterspout, and the tide spirit rising | per flurry | cosmetic | kit 2896 (BSA:364); riptide kit 12081 (BSA:370) | S2 |
| IV-3 | **Bound elementals** | Hydrospawn 344, Noxxion 422, Viscous Fallout 2769/2928, Primeval Elemental 3511 | Elemental likenesses; kelp tender and tide spirit styles | once each | cosmetic | 5489, 11172, 5497, 129945 or 143898 (BSA:95,128,131,133,137) | S5, S6 |
| IV-4 | **Hydraxian emissary** | Hydraxian Waterlords (749) at Honored | Duke Hydraxis's likeness visits; a tide spirit style | deterministic | cosmetic | display 10849 (IB:224); FAC:161 | S8 |
| IV-5 | **Zephras callings** | catches on the Zephras Isle page | The Musical Gustjumper leads the frog choir, and The Lost One visits the Stormglass | as caught | Codex | 6297, 14390 (IB:237) | S2, S3 |
| V-1 | **The Open Sea** | Keeper 80, or Keeper 70 with the Riverglades page at ★★★ | A horizon chamber; big water ×1.1 (X14) | guaranteed | capacity; inside ×4 | turtle boat 200045 (BSA:262) | S15 |
| V-2 | **Migrations** | every 10th open-sea catch; a Lunker | Schools cross the horizon; a Lunker sends a giant | n/a | cosmetic | kit 266149 (BSA:373) | S2 |
| V-3 | **Giants sighted** | target or mouse over a sea giant or rare in the open world | It joins the horizon visitors | once each | visitor gifts | Gul'gash 259758 (12812), The Lost One 256028 (14390), Blightsculler 146542 (IB:236-237; BSA:141,178) | S10 |
| V-4 | **Pirate cove** | Bloodsail standing, the "Bloodsail Admiral" title, or the Riverglades page at ★★ | A wreck set and pirate music | deterministic | inside ×4 (set) | 190677, 190104, 197836, 197838, 200891 (WA:293-297; BSA:262); music 362851 (WA:453) | S3, S8, S14 |
| A-1 | **Five region marks** | wild carriers on each expansion's pages; mutation in its own habitat (X5) | Seafoam, Abyssal, Moonlit, Tempest, Leviathan: a matched pair adds +12 (K14) | Legendary road; floor at the 500th roe (K17) | as K14 | values of locus 9 (GDD:377) | S2 |
| A-2 | **Boss reveal** | any first likeness | A BossBanner toast on the next open, then a water column | once each | cosmetic | `BossBanner-*` (BSA:345); kit 270748 (BSA:371) | S5 |
| A-3 | **The cap breaks** | reaching each old cap | The new rank with Curator's level-up burst | once each | talent points (§2.3) | kit 6375 (BSA:365) | S15 |

## 10. Signature moments

1. **Through the glass.** The first time, Saltreach's glass turns to surf. The camera slides onto a sunlit beach, a bronze crab scuttles past, and the Eastwind Shore theme starts (kit 352864).
2. **The tide answers your cast.** You cast in Stranglethorn, and on the tank window the sea rolls up the beach. You stop, and it ebbs, leaving pools where the crabs dig.
3. **King tide.** You land a Lunker, and the surf rolls over the whole beach. Turtles and frogs bob on it, and the trip summary says why.
4. **The fishing buddy.** The gilgoblin on the jetty casts the moment you do (FishingCast 133). When your bobber dips, his line jerks too (FishingLoop 134).
5. **The first walking fish.** A Lungs Deviate Fish climbs out of a tide pool and waddles across the flats, on a body that can only walk.
6. **Hatch run.** At dawn, when `IsDayTime` flips, turtle hatchlings race from the nest to the surf.
7. **Siren night.** With Ca'zass's relic held, sirens rise from the surf under the lighthouse beam (Emerge 224) and sing.
8. **The relic returns.** After your first Aku'mai kill, a boss banner unfurls the next time you open the tank. A silver hydra then uncoils in a water column above the Drowned Archive.
9. **Lights in the deep.** You place a Ghost fish in the Fathoms, the dark lifts a little, and Zin'aka's shape passes at the edge of the light.
10. **The Moonwell at night.** A stone from Golakka Hot Springs clicks into the rim, and the Child of Tortolla swims up.
11. **The squall.** A Luremaster flurry sets rain against the Stormglass. A waterspout rises, and the tide spirit stands up inside it.
12. **The turtle ship.** On the open sea, the Tuskarr turtle boat crosses the horizon while a school passes beneath it.
13. **The cap breaks.** At 50 the rank "Grand Master Keeper" lands with a golden burst (kit 6375), and the talent trees grow a tier.

## 11. How it attaches to the GDD's systems

| System | v1.0 | The Shore | Later expansions |
|---|---|---|---|
| Chambers | 5 chambers, 48 fish on display (GDD:489-499) | the Shore, with 2 / 4 / 6 tide-pool slots (X1) | 4 / 6 / 8 per habitat (X15) |
| Companions | 7 for 4 slots (GDD:528-538; K25) | the gilgoblin angler; unslotted companions rest on the Shore; crews (X8) | at most one new companion per expansion, and one new slot per two expansions, so slots stay fewer than companions |
| Visitors | the K30 pool (GDD:540) | gulls, sea lions, sirens at night, and called settlers that have no place | deepkin (by light), the Child of Tortolla, the Hydraxian emissary, giants |
| Codex | about 45 zone pages, Legends and Lunkers (GDD:464-473) | a Shore row on coast pages naming the families they call; it adds no star requirement | dungeon waters (Observed-only), springs, Zephras callings, open-sea pages |
| Feats (formerly Tidemarks) | one list with titles (BR:121) | a Shore chapter: a walking fish, a king tide, the village, every pattern | one chapter each |
| Genetics | 12 traits, a 16-character record (GDD:155,370-380) | Tidal in locus 12; Seafoam in locus 9 | one mark each in locus 9 |
| Decor budget | Comfort per chamber level (K36) | the Shore's own budget, spent on places and sets | each habitat's own budget |
| Trophy Wall | +1 % per plaque, to +10 % (K61) | boss-loot plaques | the same, with the cap unchanged |
| Keeper | levels 1-50, ranks, talents (K55-K57) | cap 60, Grand Master Keeper, a talent tier | +10 levels each (§2.3) |
| Orders | weekly, plus a banked daily (OF:135) | may name shore goals, such as calling a settler pair | the same |
| Social | HELLO and VISIT (GDD:587-590) | VISIT can render a Shore, with settlers sent as up to 8 display IDs inside the reply limit (K67) and a protocol version bump (GDD:581) | the same |
| Kinship and rested | K10, K31-K32 | Kinship also reaches tide-pool fish | unchanged |

## 12. How fishing stays central

1. **Only catches make the living parts.** Catches call settlers (X3), fill every new page (shore rows, dungeon waters, springs, Zephras, open sea), raise their Legends and Lunkers, and carry the Tidal copies and all five marks.
2. **The tide is your fishing (X2), and the king tide is your Lunker.** Squalls and migrations answer catch flurries, and the gilgoblin answers your cast.
3. **Every dungeon, raid, reputation or title key has a twin** that needs only fishing, Glimmer and Keeper levels (GDD:563). Dungeon rewards are cosmetic or alternate keys.
4. **Activity XP stays capped** at 25 % of a server day's XP (K38: GDD:177), dungeon, quest and reputation unlocks included.
5. **Settlers, village folk, elementals and giants never shed Glimmer.** Only fish do, because production is set per fish species tier (K6: GDD:145).
6. **Instance fishing makes dungeons new water, not a new grind** (Q2). Their pages fill only from what you catch there.

## 13. Rungs after v1.0, and new probes

Each rung is client-loadable, stub-verified at merge and client-verified at its exit (GDD:872). **Only R9-R10 are proposed for building now.** R11-R15 stay pitches until R10's exit passes (Q7).

| Rung | In | Gate | Done when (client-verified) |
|---|---|---|---|
| R9 Shore I, "The Waterline" | the Shore, tides, king tide, tide pools, Darkclaw, the Tidal value, Seafoam, settlers (as Q1 rules), places, decor sets, the compact strip, cap 60 with its rank and tier, the Shore Feats | P23-P25, plus P4, P6 and P7 (GDD:795-798) | The owner opens the Shore. A cast brings the tide in, and it ebbs 5 played min after the last catch. A page threshold brings a settler pair to a placed nest or rock (or a visit, under Q1 C). `/reload` keeps it, and the capture shows the schema bump and its migration |
| R10 Shore II, "Mrgl" | the murloc village, shore likenesses, styles and plaques, the gilgoblin angler, siren nights | P26, P27; P30 and P32 for their ideas only | A Blackfathom or Wailing Caverns kill credits its likeness and style exactly once, live or by retroactive credit at login if P27 passed. The toast plays out of combat. A village stage advances on a page star. The angler casts on the owner's next cast |
| R11 Fathoms I | the Fathoms, lanterns, the Archive, Zin'aka, Abyssal, cap 70 | P3's scene light and fog, P24 | Sheened residents light the dark, a deep visitor appears only above its threshold, and a Find raises an Archive stage |
| R12 Fathoms II | dungeon waters, the deep stirs, Drowned City, Blackfathom, Sunken Temple and Zul'Farrak relics | Q2; P27, including a fishing window inside an instance | A catch inside Blackfathom lands on its Observed page with Map 48, and a Lunker there brings the likeness or its silhouette |
| R13 Wellspring | the Moonwell, kin crosses' home, spring stones, Tortolla's shrine, Moonlit, cap 80; raid crowns once the IDs exist | P28, P29 (2765), P33; R8's kin crosses | A non-native species is Content in the Moonwell. A first catch at a named spring sets a stone, or the chapter ships at zone level, labelled, if P28 failed |
| R14 Stormtide | the Stormglass, currents, squalls, elementals, Zephras callings, Tempest, cap 90 | P29 (749, 2787), P24 | A 10-catch flurry raises a squall, Hydraxian standing brings the emissary, and a Flighty fish shows ×1.1 |
| R15 Beyond the Breakers | the Open Sea, migrations, giants, the pirate cove, Leviathan, cap 100 | P24 (12812, 4591), P6 (200045), P30 | A 10th open-sea catch sends a school, and a sighted giant joins the visitors |

| P | Probe | How | For |
|---|---|---|---|
| P23 | Shore actors inside K34's single budget | add a shore stage to the mixed-body bench (GDD:683) | R9 |
| P24 | Displays 342, 979, 1938, 147042, 2307, 143766, 6296, 6297, 1251, 2850, 2428, 145329, 144023, 144022, 144487, 142288, 138221, 2837, 5489, 12812 and 4591 | `/aquarium models` (BSA:400) | R9-R15 |
| P25 | Animations 4, 41, 42, 50, 96, 100, 133, 134, 201 and 224 on those displays | `HasAnimation` on a PlayerModel, then a ModelScene (BSA:403) | R9 |
| P26 | Whether display scale is applied (compare the boxes of 1305 and 4088) | BSA:402 | R10 |
| P27 | One dungeon run: the ENCOUNTER_END ID sets, `isKilled`, Legacy criteria and statistics at login, `CHAT_MSG_LOOT`, and a fishing window inside | IS §10 (IS:230-274) | R10, R12 |
| P28 | `GetSubZoneText()` against `C_Map.GetAreaInfo(id)` at Sunken Hollow 17853 and at two springs | capture | R11, R13 |
| P29 | `C_Reputation.GetFactionDataByID` for 749, 2765, 2787, 2827 and 87 | capture at login | R10, R13-R15 |
| P30 | `UnitCreatureID` on target or mouseover for an open-world rare | capture at Tidefury Cove (area 517: AT:465) by Lord Angler | R10, R15 |
| P31 | `IsSubmerged`, `IsSwimming` and `MIRROR_TIMER_START` while diving | capture at Sunken Hollow | R11 |
| P32 | Pet and mount journal reads: pets 15186, 16069 and 268744, and the Bitter Baitling; the Verdant Sea Turtle mount 286724 (FF:120), mount ID TBD from the client | capture | R10 |
| P33 | Raid `ENCOUNTER_END` payloads and IDs for Hyjal Summit and Barrow Deeps | capture after 9 Dec, plus a DungeonEncounter re-fetch (IS:274) | R13 |

## 14. Risks

| Risk | Mitigation |
|---|---|
| **Bloat** against the lean decision (BR:101-114): five habitats, settlers, crews, marks | The template caps each expansion at one habitat, one class and one mark, with no currency or meter. Crews and the chorus are QoL or visitor tweaks. Only the Shore is proposed (Q7), and the consolidation pass (BR:114) can cut the rest |
| Ownership against Pillar 1 (GDD:87; IB:286) | Settlers are not owned by default; Q1 rules on it |
| One actor budget (K34: GDD:173) on a busy beach | Cap the Shore at the budget and rotate settlers; Focus 3D, then portraits (BSA:202); P23 |
| Animations may not play in a ModelScene (BSA:67,242) | P25; Stand plus motion paths |
| Unknown model scale (BSA:200,415) | P26; bounding-box scaling; portraits |
| Missing models: murloc huts, turtle and murloc eggs, tide pools (BSA:269-270,414) | Named stand-ins (water huts, raptor eggs, rocks with foam) and 2D egg icons |
| Forever-only displays never drawn (IB:268; BSA:9) | P24 before any data row uses them |
| Kill detection: the GDD's fallback is dead (IS:156), and which Blackfathom or Sunken Temple ID set fires is unknown (IS:136,140) | The IS §9 stack keyed on whole sets; P27 |
| Instance catches against the instance pause (IB:298; IS:99; GDD:283) | Q2; Observed-only pages |
| Raids: no IDs (IS:14,147) and no water theme (IB:174) | Crowns only, and only after P33 |
| Subzone keys are localized (GDD:79) | Runtime comparison by ID (P28); if it fails, springs ship at zone level, labelled |
| Inflation after the finish line (GDD:358-360; VT:18) | The pacing tool prices each band; the ×4 cap (K42) is unchanged |
| Reputation reads are untested; the Earthen Ring is "Horde-aligned" (FAC:238) | P29; any character counts; never required (Q8) |
| Hotfix drift: DB2 exports lack hotfixes (BSA:417; WA:583) | Re-fetch the DB2 tables each patch |
| IP (REPO/AGENTS.md:39) | Our own names; WoW art by ID only; nothing from Insaniquarium but mechanics |

## 15. Questions only the owner can answer

1. **Shore wildlife.** Should crabs, sea turtles, frogs and crocolisks be owned? Pillar 1 keeps owned residents to caught fish (GDD:87). Murlocs and makrura stay unowned village folk under every option.
   - **A. Settlers, never owned** *(recommended)*. Catches call them, places keep them, and they never leave. No ruling on Pillar 1 is needed.
   - B. Owned and bred, with a Pattern trait whose values are real display IDs. This costs a second record, a wire bump and a migration (§3.3).
   - C. Visitors only.
2. **Instance catches** (IB:298). The sim pauses in instances (GDD:283).
   - **A. A catch made in an instance counts when it is caught, while the sim stays paused** *(recommended)*. This enables dungeon waters (§4).
   - B. Instance catches don't count, and dungeon waters are dropped.
3. **Cap raises.**
   - **A. +10 levels per expansion, with a rank and a talent tier** *(recommended; WoW's own shape)*.
   - B. +5 levels.
   - C. No cap raises; expansions add only habitats.
4. **Habitat gates.**
   - **A. Each habitat opens 10 levels below the cap it raises, with an alternate key and a Glimmer-and-Keeper twin** *(recommended, X10)*.
   - B. Only at the new band.
   - C. Earlier, small versions for new accounts.
5. **Likenesses.**
   - **A. A likeness completes its relic set (+5 % in its chamber, inside the ×4 cap)** *(recommended; the same power K36 already gives)*.
   - B. Purely cosmetic.
6. **Tides.**
   - **A. The tide follows your fishing** *(recommended)*.
   - B. A server-clock tide.
   - C. Both.
7. **Scope.**
   - **A. Build the Shore now (R9-R10) and keep the other four as pitches until R10 passes** *(recommended)*.
   - B. Commit to the whole arc.
8. **Faction-limited reputations,** such as the Earthen Ring (FAC:238), feeding an account-wide tank.
   - **A. Any character's standing counts** *(recommended)*.
   - B. Leave faction-limited reputations out.
9. **Raids.** No launch raid is aquatic.
   - **A. Cosmetic crowns once their IDs exist** *(recommended)*.
   - B. Leave raids out until an aquatic one opens.
10. **Names.** Rank names after Grand Master Keeper, and the expansions' names.

## Sources

- Client DB2 for 1.60.1.71139 from wago.tools [V]:
  - AreaTable, Map, DungeonEncounter and ZoneMusic, via the research topics' copies (aliases AT, MAP, ZM), at https://wago.tools/db2/AreaTable/csv?build=1.60.1.71139 and the same pattern for the others.
  - Faction, fetched for this pitch on 2026-12-01 into FAC: https://wago.tools/db2/Faction/csv?build=1.60.1.71139.
  - GameObjectDisplayInfo joined to the listfile (GOP).
- Blizzard Forever UI source at 71139 (UIDOC): `MapDocumentation.lua:34-46` (`GetAreaInfo`) and `UnitDocumentation.lua:450-479,3669-3682` (`IsSubmerged`, `IsSwimming`, `MIRROR_TIMER_START`) [V]. The client dump globals (GLOB:20826,24136,24138) [V].
- warcraft.wiki.gg, fetched 2026-12-01 through a summarising fetch tool, so the quotes may not be verbatim [L]:
  - https://warcraft.wiki.gg/wiki/Tortolla (fetch summary): "the turtle demigod", "the patron ancient to all creatures who move effortlessly between land and sea".
  - https://warcraft.wiki.gg/wiki/Well_of_Eternity (fetch summary): the second Well "created at Mount Hyjal by Illidan Stormrage"; Nordrassil "became a seal over the fount of power".
- Research: IB, IS, BSA, WA, FF, FAPI, WPS and VT, at the lines cited. Design: GDD, OF and BR (the aliases are at the top).
