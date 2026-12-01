# Judge: fun (the Depths pitches)

Date: 2026-12-01 · Status: verdict

**Lens: player excitement and long-term pull.** I judged the wow moments, the chase, the collection, the social bragging and the variety that each pitch adds to the tank. I penalised grind walls, FOMO, chores, and anything that makes a dungeon mandatory or pushes fishing aside. The owner asked, verbatim: "Do dungeons and raids tie into the progression system as well? I am wondering about, say, aquatic bosses and their role as tank members, pets, etc, rare cosmetics. Go CRAZY with this idea I want everything thematic to be able to bolster the tank idea. We can even think about later "Expansions" where there is an adjacent shore to the tank for amphibious lads" (C:5 [V]).

**How to read.**
- **Tags.** [V] VERIFIED: a 71139 client DB2 row or primary code. For a design file, [V] means only that the file says it: a pitch citation proves the proposal exists, not that it works. [L] LEAD: a wiki, guide, forum or addon data. [I] INFERRED: my own reading or arithmetic. Signal facts from SIG are [V] for ForeverAPI's probe of build 70862, not of 71139 (SIG:32). An untagged citation points into a design file and is [V] in that sense.
- **Citations** take the form `ALIAS:line`, and each alias expands to an absolute path in the table below. Idea numbers and names are each pitch's own (B idea N, C N, E I-N), so a synthesis step can match them. The scores use this lens only; feasibility and fidelity belong to the other judges.

| Alias | Absolute path |
|---|---|
| B | /home/corey/projects/azeroth-aquarium/docs/design/depths/bestiary.md |
| C | /home/corey/projects/azeroth-aquarium/docs/design/depths/cosmetics.md |
| E | /home/corey/projects/azeroth-aquarium/docs/design/depths/expansions.md |
| GDD; KP | /home/corey/projects/azeroth-aquarium/docs/design/gdd.md; /home/corey/projects/azeroth-aquarium/docs/design/keepers-path.md (a draft amending GDD §6.6) |
| BR; OF | /home/corey/projects/azeroth-aquarium/docs/design/brief.md; /home/corey/projects/azeroth-aquarium/docs/design/owner-forks.md |
| IB; SIG | /home/corey/projects/azeroth-aquarium/docs/research/instances-and-bosses.md; /home/corey/projects/azeroth-aquarium/docs/research/instance-signals.md |
| BSA; FF | /home/corey/projects/azeroth-aquarium/docs/research/boss-and-shore-assets.md; /home/corey/projects/azeroth-aquarium/docs/research/forever-fishing.md |
| DE | /home/corey/.cache/azeroth-aquarium-scratch/instance-signals/db2/DungeonEncounter.csv (https://wago.tools/db2/DungeonEncounter/csv?build=1.60.1.71139) |
| CDI; ISP | /home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/CreatureDisplayInfo_71139.csv; /home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/ItemSparse_71139.csv (the same wago.tools URL pattern) |
| CT; AT; UM | /home/corey/.cache/azeroth-aquarium-scratch/boss-and-shore-assets/dl/CharTitles_71139.csv; /home/corey/.cache/azeroth-aquarium-scratch/boss-and-shore-assets/dl/AreaTable_71139.csv; /home/corey/.cache/azeroth-aquarium-scratch/cosmetics/dl/UiMap_71139.csv |

## Verdict at a glance

| Pitch | Score | In one line |
|---|---|---|
| Relics, Rarities and Regalia (C) | **8.5 / 10** | The most wow and the most to show off: a stone boss that wakes when you fish its water, plaques that fishing turns gold, and boss crowns on your Lunkers. A few unlocks hang on real drops with no floor. |
| The Bestiary of the Deep (B) | **7.5 / 10** | The best chase and the most variety: a kill sends you fishing (the Wake), and each boss behaves differently. As written, though, its marks and Depth Legends need kills, and a boss is on screen only about a tenth of the time. Two cheap fixes would make it an 8.5. |
| Tides of Expansion (E) | **7.5 / 10** | The Shore is the round's most delightful design: the tide comes in while you fish, and a Lunker floods the beach. Its +10-level cap bands, extra micro-systems and ×1.1 crumbs are the grind and bloat the lean rule bans. |

None of the three has a fatal flaw (§1-§4). The combined list is in §6.

## 1. The Bestiary of the Deep: 7.5 / 10

**What pulls**
- **Kills send you back to the water.** Its rule is "kills open doors, catches fill rooms" (B:9). Each kill banks a 25-catch Wake, up to 50, that makes the boss's water ×10 as likely to carry its mark. A Wake has no clock and is spent only by catches (B:269-274) [V]. It is the round's best loop from a dungeon run back to the rod [I].
- **A breeder's payoff with a face.** The first matched pair of a boss mark calls that boss to circle the pair (B:288-290). The pair is worth Starlit's +12 and no more (B:262) [V].
- **Variety.** Each boss brings its own tide: Hydrospawn sweeps the floor (B:162), Cookie feeds every hungry fish (B:176), Mutanus reveals a trait (B:212), the turtles keep the Lurker away (B:204), and predators circle the glass for the opt-in Lurker's purse (B:183) [V].
- **The tank celebrates fishing.** Boss-bodied companions cheer every Rare or better catch (B:237-238). Gill casts when you cast and plays his Loot animation when your catch lands (B:244-247); the gilgoblin model has FishingCast 133 and FishingLoop 134 (BSA:225) [V].
- **Lean and honest.** It is one Codex tab, with no currency, meter, timer or cooldown (B:28). Apparitions replace visitor rolls, so dungeons add no Glimmer an hour (B:149). Real-drop unlocks get kill-count floors, shown on hover (B:254,506; BR:124) [V].

**What hurts**
- **Fishing collectibles locked behind kills.** A boss mark exists only after the account kills its boss (B:261) [V]. In the fallback, a Depth Legend's trail runs only during a Wake, which only kills bank (B:269,302) [V]. The fishing stars "sit above the kill star" (B:118); if ★★ needs ★ first, as zone pages imply, every Depth Legend needs every water boss on its page dead [I]. Power stays at parity (B:304), but a pure angler can never finish the mark or Legend collection [I].
- **Bosses barely live in the tank.** At most 1 visitor roll in 5 is an apparition (B:503), rolls come every 20 played minutes (GDD:169), and an apparition stays 10 minutes (B:510). So a boss is on screen at most about a tenth of played time [I]. Rolls also happen while the window is closed (GDD:480), so the signature "Coming home" arrival (B:431) can play to nobody [I].
- **Crumbs nobody feels.** Abyssal Gloom gives ×1.25 for 60 s, Tidesong +5 % and Rootbloom ×1.5 motes (B:155,169,211), all inside the ×4 cap (GDD:181) [V]. They add rules, not moments [I].
- **A chore and some dead ends.** Lord Angler's floor is sightings on 5 different server days (B:368,506) [V]. That is a day-count camp, against the lean rule's ban on timers that gate play (BR:109) [I]. Sealed raid and Zul'Gurub pages sit in the chapter with nothing to do (B:120,394) [V].

**Best 10**
1. **The Wake: the water remembers its master** (idea 20).
2. **Apparitions** (idea 5), with the "Coming home" arrival (B:431).
3. **Spawnlings** (idea 15): the companion keeps its job and wears the boss (B:220-222) [V].
4. **Gill fishes when you fish** (idea 17).
5. **The line calls its master** (idea 22).
6. **The Bestiary: the Codex's Depths chapter** (idea 1), with its fishing stars above the kill star.
7. **Your spawnlings cheer your catch** (idea 16).
8. **Depth Legends** (idea 24), once they no longer need kills.
9. **Veteran's credit ("earned before install")** (idea 3). It pays no Glimmer, so there is no windfall at install (B:132) [V].
10. **Leviathan shadows** (idea 31): a 29-yard shape behind the backdrop, in 1 dark roll out of 200 (B:375-377) [V].

**Cut or fix**
- **Fix: separate the fishing stars and Depth Legends from kills.** ★★ and ★★★ count without ★, and the Legend trail runs on the home page with no Wake clause [I]. Marks get a second road, as Cosmetics C28 gives them (C:333) [V].
- **Fix: hold the first apparition until the tank is next opened**, as E's reveal does "on the next open" (E:416) [V].
- **Cut the tide multipliers:** idea 6, idea 8, and the Rootbloom half of idea 14. Keep the spectacle, Incursions (idea 10), and the one-shot helpers: Undertow (idea 7), Cookie's Feast (idea 9), Shell Ward (idea 13) and Dream Flicker (idea 14) [I].
- **Cut Twinmarked fish** (idea 23). It needs lines from two dungeons, earns no score, and gives only an alternating glint (B:295-297). The pitch puts it first on its own cut list too (B:528) [V].
- **Cut Lord Angler's 5-day floor** (idea 30). One sighting should unlock the look, as C18 does (C:244) [V].
- **Hide sealed pages** (ideas 1 and 33) until their content exists. Keep the raid Conquest Feats.
- **Cut the Abyssal Window** (idea 36). It is one model in an annex with no residents, and C15's likenesses do the same job in the tank [I].
- **Trim Dressed waters** (idea 21) to the mutation site. Its three extra habitat flags add rules for their own sake [I].
- **Optional: Harpoon of Command** (idea 12). It spends 3 actors of the shared budget on a few seconds (B:198) [V].

**Fatal flaws:** none. Near-misses: the 5-day floor, against the lean rule (BR:109) [I]; kill-only marks, against "fishing stays the centre" (OF:69) [I].

## 2. Relics, Rarities and Regalia: 8.5 / 10

**What pulls**
- **A boss of your own, woken by your rod.** A first kill brings a living likeness, shrunk the way Blizzard shrinks its own Baby Shark: the adult shark at scale 0.2 (BSA:194; CDI:9929) [V]. It is never a resident (C:219) [V]. It arrives stone-grey and wakes on your first catch in its home water (C:230-231) [V], so both the kill and the cast get a moment [I].
- **Fishing crowns every trophy.** A kill earns a Bronze plaque, a catch on the boss's page earns Silver, and a Lunker or Legend there earns Gold (C:192-194) [V]. "The wall turns gold" months later (C:384), which is a long-tail wow [I]. Rank rings put a boss's crown on wild Lunkers and Legends (C:201), and they are cheap enough to ship in R2 (C:431) [V].
- **A collection that reads like WoW's.** There is one relic per water boss, so mid-bosses matter (C:107). Boss families cross dungeons and open-world rares (C:289-295). Kills from before install arrive as heirloom-blue relics with one ledger line (C:337), and each run gets one Blizzard boss banner (C:186-187; BSA:345) [V].
- **The best bragging.** Your chosen emblem becomes a crest in HELLO (C:343), a guildmate's visit shows your Aku'mai circling your plaques (C:347), and derbies are held at the dungeon's door (C:355) [V].
- **Lean.** It uses six existing surfaces and adds no currency, meter, window, timer or daily (C:410-418) [V].

**What hurts**
- **Real drops with no floor.** The Angler's Camp needs the Rack or Hut blueprint (C:315) [V]. The Rack dropped at 0.75 % in beta (FF:78) [L], so it takes about 133 kills on average [I]. Gill on the dock and Umbra's livery come only through Spoils (C:240,379) [V]. The owner wants visible pity on rare rolls (OF:100); the addon doesn't roll these, so the pitch asks the owner instead (C:464) [V]. B's floors would fix it (B:506) [V].
- **A family you can't finish.** The Hydras family includes Gahz'ranka (C:290) [V], and his raid isn't live (IB:14) [V/I].
- **Thin long-term play, by design.** Everything dungeons add is cosmetic (C:424) [V], so past Gold the only chase is collecting [I].

**Best 10**
1. **C16. Awakening: a likeness wakes when you fish its water.**
2. **C11. The Hall of Depths: boss plaques that fishing turns gold.**
3. **C15. Likenesses: bosses as small, living tank members.**
4. **C12. Rank rings for the wild.**
5. **C1. Reliquaries: one relic per water boss**, with the C2-C4 rosters.
6. **C29. Homecoming: relics earned before install.**
7. **C10. The Relic banner.**
8. **C23. Boss families.**
9. **C31. Visit a Reliquary.**
10. **C33. Depth derbies: a race at the dungeon's door.**

**Cut or fix**
- **Fix C25 (The Angler's Camp).** Keep it, and add B's 10-kill floor, shown on hover (B:334,506) [V].
- **Fix C36 (Gill goes fishing).** Unlock it by any of E's three roads: the drop, any Drowned City clear, or a sale at Keeper 45 (E:383) [V].
- **Cut C32 (Shared Depths: the party seal) for now.** It needs partymates' names inside instances, which is unprobed (C:352) [V]. It would also store other players' names for a small brag [I].
- **Fix C23.** Count only live bosses, and add Gahz'ranka on the day Zul'Gurub opens [I].
- **Drop the Bloodsail trim from C22.** How the title is earned in Forever is unknown (C:286) [V]. Keep the Master Angler plaque (CT:40) [V].
- **Retire the Tideline annex (C34)** in favour of E's Shore. Keep C35's rule that a relic piece may stand on the shore (C:375) [V].

**Fatal flaws:** none. Near-miss: the drops with no floor, against the spirit of the visible-pity decision (OF:100) [I].

## 3. Tides of Expansion: 7.5 / 10

**What pulls**
- **The tank answers your cast.** The tide is high while you fish and ebbs when you stop (E:136-140); "while fishing" is K46 (GDD:185) [V]. A Lunker or a Legend sends a king tide up the beach (E:139) [V]. It is the best wow in the round, and it is all fishing [I].
- **The beach fills because you fish.** 50 catches on a page call a pair of that page's crabs, turtles, frogs or crocolisks, if you have built their place. Without a place they visit instead, and nothing is lost (E:107,181) [V].
- **"Aha" moments.** A "Lungs" Deviate climbs out and waddles, on a body that can only walk (E:191-192,380; BSA:241). The murloc village grows from a camp to an elder's seat (E:200-203), and sirens rise from the surf at night (E:384) [V].
- **An expansion-shaped long game.** Each expansion adds a habitat, a creature class, a mark and a Codex chapter (E:30). It builds only the Shore until the Shore passes (E:463,534), and every key has a twin that needs only fishing (E:456) [V].

**What hurts**
- **Cap bands that gate habitats.** It adds +10 Keeper levels per expansion, up to 100 (E:85-92,519) [V]. Each habitat opens 10 levels below the cap in force when it ships, or 20 below with a key (E:114,259,282,306,323) [V]. So Wellspring without its key, Stormtide and Beyond the Breakers all need levels past KP's cap of 50 [I]. If KP's K101 curve is extended past its defined cap, the 50-60 band costs about 60,900 XP. That is about 179 played hours at C = 40's late XP rate (KP:313,326), so Stormtide's keyed gate at 60 sits about 3 months past level 50 at 2 h a day [I]. KP keeps the cap at 50, gives the Shore's deed at level 35, and offers at most +5 as fork 7's option C (KP:24,209,380) [V]. E's Shore gate at Keeper 40, or 30 with a key, clashes with that (E:105) [V].
- **Bloat and crumbs.** Crews add +10 % job speed (E:112) and the frog chorus +10 % visitor rolls (E:111) [V]. The ×1.1 temperament and size bonuses (E:116-118) are numbers nobody will feel [I]. The lean rule asks for few, deep systems (BR:108) [V].
- **Squalls skip slow anglers.** 10 catches in 10 played minutes (E:407) is a 60-an-hour pace, but the owner's own case is C = 40 (GDD:7) [I].
- **Dungeon loot buys power.** Boss-loot plaques count toward the Trophy Wall's +10 % (E:336,389) [V]. B and C keep loot plaques for show only (B:326; C:194) [V].
- **A floorless drop.** Lord Angler's likeness and style come only with the pole (E:235) [V].
- **Motes with no stated source.** Crabs and gulls bring up "buried" motes (E:110,385), labelled "collection only". If these are new motes, they are Glimmer from non-fish, which E's own rule forbids (E:458) [I]. The pitch should say which it means.

**Best 10**
1. **Angler's tide** (I-2).
2. **King tide** (I-3).
3. **Settlers called by catches** (I-5), with **Places, not chores** (I-6).
4. **The walking Deviate** (I-11), built on **Gills and lungs** (I-10).
5. **Gilgoblin angler** (I-14).
6. **The deep stirs** (II-5): a Lunker on a dungeon page calls its boss (E:396) [V].
7. **The murloc village** (I-12).
8. **Siren nights** (I-15).
9. **Lanterns** (II-2): sheened fish light the deep, which gives sheens a second job (E:245) [V].
10. **The Drowned Archive** (II-3): Finds raise ruins, so junk matters (E:246; OF:52-53) [V].

**Cut or fix**
- **Cut the +10-level cap bands** (§2.3 and A-3, The cap breaks). Follow KP instead: cap 50, the Shore's deed at 35, and at most fork 7's +5. Gate the later habitats by keys [I].
- **Cut Crews** (X8, in I-13), **Frog chorus** (I-9) and the ×1.1 habitat bonuses (X12-X14).
- **Fix Squalls** (IV-2): trigger on every Nth catch on a page, as Migrations do (E:412) [V].
- **Fix Shore plaques** (I-20): loot plaques for show, fished plaques count [I].
- **Fix Crab diggers and Gulls and sea lions** (I-7, I-16): they carry motes that were already shed, or they are only animation [I].
- **Fix the Lord Angler style:** add a sighting road, as C18 has (C:244) [V].
- **Fix Hatch run** (I-8): play it at the next tank open after dawn, not only at the moment day flips (E:377) [V/I].
- **Keep Q1 A** (settlers are never owned). Q1 B would break Pillar 1 (E:513; GDD:87) [V].
- **Shelve Expansions III-V**, as the pitch itself does (E:463) [V].

**Fatal flaws:** none. Near-misses: Q1 B, if the owner chose it (GDD:87) [V]; loot plaques that buy power, against "fishing stays the centre" (OF:69) [I].

## 4. Shared near-miss: WoW text shipped as strings

All three pitches label features with WoW proper names: Zin'aka's "true name" (C:268; E:250), "the Unsinkable" as a title and as a wreck set (C:279; E:257), Tortolla's shrine (E:275), and tides named after the items Blueprint: Cookie's Feast and Harpoon of Command (B:174,178,195,328) [V]. This task's IP rule takes WoW lore and assets by ID only, and the repo references Blizzard art in-client by path or fileID (/home/corey/projects/azeroth-aquarium/AGENTS.md:39-41) [V]. Where the client can supply a name, read it at run time by ID, as B does with `encounterName` (B:125). Elsewhere, use our own words, as B does for the Lurker (B:190) [V]. Zin'aka's name cannot be read inside the instance, where identity is secret (SIG:11) [V].

## 5. Spot-checks against the 71139 CSVs (2026-12-01)

| Claim (where) | Row | Result |
|---|---|---|
| Aku'mai is encounter 2910 on map 48 (B:92; C:117) | DE:245 | Held [V] |
| Baby Shark display 15595 is at scale 0.2 (B:223; C:216) | CDI:9929 | Held: 0.20000000298 [V] |
| Gill's display 144023 exists (B:246; E:383) | CDI:13195 | Held [V] |
| Blueprint: Fishing Rack is item 273141 (B:332; C:312) | ISP:17291 | Held [V]. The 0.75 % drop rate is LEAD (FF:78) |
| "Master Angler %s" is title 1313, mask 37 (B:340; C:284) | CT:40 | Held [V] |
| Sunken Hollow is area 17853 under area 33, and Ashenvale is uiMap 1440 (C:75-76; E:259) | AT:1376; UM:32 | Held [V] |

On signals: `ENCOUNTER_END` success was plain 26 times out of 26, and enemy identity is secret in instances (SIG:9,11) [V, 70862 probe]. All three pitches key on encounter-ID sets and never on names or GUIDs (B:78; C:69; E:340) [V].

## 6. The combined addendum, in priority order

**Ship first: the Depths core for R7-R8.**
1. **The rule and the trophy ladder.** "Kills open doors, catches fill rooms" (B:9), made concrete by C11's Bronze, Silver and Gold plaques, which sit outside the Trophy Wall's +10 % (C:194).
2. **Likenesses that wake on a catch** (C15, C16, and E's likeness in its §8). This is an owner question: may a boss live in the tank as a non-resident? (C:460). B:544 already rules out bosses as owned residents. I recommend yes: one likeness per chamber on view, and a portrait under Focus 3D (C:219).
3. **One arrival per run:** B idea 5's bubble, C10's banner and E A-2's water column, held until the tank is next open, out of combat.
4. **Boss looks for companions and the cheer** (B idea 15, C17, E's styles; B idea 16). Call them liveries, because "spawnling" clashes with spawning (B:538).
5. **Gill casts when you cast** (B idea 17), unlocked by any of E I-14's three roads (E:383).
6. **The Depths chapter** (B idea 1, C27, E II-4): ★ for its kills; ★★ for catches in its water or on its home page (C:71-82); ★★★ for a Depth Legend (B idea 24) whose trail needs no kill and no Wake.
7. **Reliquaries and the boss's court** (C1-C4, C6). One piece per water boss replaces K65's two pieces per clear (GDD:204).
8. **Rank rings for the wild** (C12), shipped early (C:431).
9. **Homecoming** (C29, B idea 3). It pays no Glimmer, as seeded catches pay none (GDD:209).
10. **Marks, the Wake, and "The line calls its master"** (B ideas 19, 20, 22), with C28's second road (C:333) and one mark per region (GDD:377).
11. **Boss tides, trimmed** (B ideas 7, 9, 10, 13 and Dream Flicker from 14). An apparition plays one, inside B's share of visitor rolls (B:503), and a Lunker on a Depths or home page calls its boss too (E II-5).
12. **Feats of the Depths and Boss families** (C21, C23, B idea 28): titles only, counting live bosses only.
13. **Showing off:** the Standard (C30), Visit a Reliquary (C31), Depth derbies (C33) and the Guild Bestiary (B idea 34).

**Cut line.** Items 1-13 are the addendum's first version. Items 14-20 wait for a later rung or a probe, and items 21-25 for the Shore expansion.

14. **Spoils and Angler's spoils, with floors** (C24, C25; B ideas 18, 26, 27). Floors are kill counts shown on hover, never day counts (B:506; BR:124).
15. **Open-sea sightings** (B idea 29, C18): one sighting adds a visitor.
16. **Vistas and Fathomlight** (C7, C8).
17. **The Lurker comes home** (B idea 11), in our own words.
18. **Leviathan shadows** (B idea 31).
19. **Raids:** a Conquest Feat and an emblem (B idea 33, C5), and no visible sealed page. They sit below the cut because no launch raid has an announced water theme (IB:16) [V/I].
20. **Gahz'ranka**, hidden until Zul'Gurub opens (B idea 32, C26, E II-9).

**Expansion I: the Shore** (its deed at Keeper 35: KP:209).

21. **Angler's tide and King tide** (E I-2, I-3).
22. **Settlers called by catches, and Places, not chores** (E I-5, I-6).
23. **Bosses ashore:** Saltspine basks, naga emerge, and Siren nights (B idea 35, C34, E I-15, I-19).
24. **Gills and lungs, and The walking Deviate** (E I-10, I-11).
25. **The murloc village, Gill on the dock, and Shore relics** (E I-12, C36, C35).

**Shelf (pitch only):** E's Fathoms (Lanterns, The Drowned Archive), Expansions III-V, and B's Abyssal Window.

**Merge rulings**
- **Names.** "Likeness" means a boss in the tank, "apparition" a visit, and "livery" a companion look.
- **Marks.** B and E both claim "Abyssal" (B:264; E:415), and the GDD allows one mark per region (GDD:377).
- **Plaques.** Loot plaques are for show and fished plaques count, as in B:326 and C:194, not E:336.
- **Legends.** A Depth Legend whose trail runs on a home page needs a species or name different from that page's own zone Legend, since each zone page already has one (GDD:179,468).
- **XP.** Kill XP follows KP's Wayfarer bank (KP:26). Gates follow KP's cap of 50 (KP:24).
