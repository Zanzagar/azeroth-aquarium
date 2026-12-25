# Consolidation: one decision ledger for the six design docs

Date: 2026-12-01; round 3 answered 2026-12-07 · Status: every item is DEFAULT (unconfirmed) unless it cites an owner anchor

## How to read

- **What this is.** The plan for one consolidation pass over `gdd.md`, `keepers-path.md`, `feats.md`,
  `depths-and-shores.md`, `desktop-companion.md` and `idle-progression.md`. Six editors applied §6, each alone on one doc.
  The owner answered §7 in one round on 2026-12-07 (`forks-round-3.md` was drawn from it); §1 lists his answers.
- **Status line.** Every item here is **DEFAULT (unconfirmed)** unless it cites an owner anchor
  (`brief.md#decided-…` or `owner-forks.md#decided-…`). No `Decided:` trailer may point at a DEFAULT.
- **Ids.**
  - `D1`…`D62`: decision records (§3). `gdd.1`, `kp.1`, `feats.1`, `ds.1`, `dc.1`, `idle.1`: edits (§6).
    `Q1`…`Q9`: round 3's owner questions, all answered (§1); `V1`…: vetoable defaults; `S1`…: items an anchor already
    settles (§7).
  - Audit ids (§5): `PIL-n` pillars audit item n, `CON-n` consistency audit, `F-n` findings audit, `DEC-n` decisions
    audit, `FRK-n` forks audit. The five audits are the inputs of consolidation run `wf_3ad8e029-6b5`; they live in the
    session's scratch, not in the repo. Their source findings keep the findings audit's names: `KI-n` (GDD known issue),
    `KP-n` (Keeper's Path checker, commit `bc238f7`), `PQ-n` (pacing question, commit `b10f064`), and `DS-n`, `FE-n`,
    `DC-n`, `ID-n` (the checker reports in `checks/`).
  - `CR-n`: item n of the write-nothing critic's review of this plan (§5.8).
- **Citations.** `doc:N` is line N of `docs/design/doc` at commit `f53d9cc` (the six docs are unchanged since `eb5ac06`).
  Line numbers drift once an editor starts, so every §6 edit is anchored on a section, a K-code or a quoted phrase.
  `name.md:N` under `docs/research/` keeps that file's tier.
- **Tags.** [V] read at the line; [I] reasoning or arithmetic; [L] lead. Pacing figures come from `tools/pacing.lua`
  (model k, run 2026-12-01) or from the audits' arithmetic. They are stub-level at best. Nothing here is client-verified.

## 1. Status

- **Default.** Every item is DEFAULT (unconfirmed) unless it cites an owner anchor.
- **Round 3 is answered.** The owner answered all nine questions on 2026-12-07 (`owner-forks.md`, round 3), and the
  table at the end of this section gives each anchor. Every answer but Q1's took the recommended option, so most lines
  change status only. Q1's answer keeps A's rule that AFK never runs the played clock, and adds a choice: the tank
  pauses or keeps watch (D45). Q5's A rests on Q1's pause, and the owner chose both
  (`owner-forks.md#decided-afk-choice-2026-12-07`; `owner-forks.md#decided-played-hour-breeding-2026-12-07`). He vetoed
  none of the defaults (§7.2), so they stay DEFAULT: the working plan, unconfirmed. §6 keeps its edits as applied and §7
  its questions as asked, both written before the answers; where §6 tagged Q5 with server days, the docs carry A's
  played hours.
- **Authority for the folds.** The lean decision asks a consolidation pass to apply the lean rule to `gdd.md`,
  `keepers-path.md` and `depths-and-shores.md` (`brief.md#decided-lean-progression-2026-12-01`; brief:114). Folds and cuts
  of approved GDD content (`brief.md#decided-gdd-plan-2026-12-01`) are made under that line, as vetoable defaults.
  Larger changes went to the owner as questions, now answered: v1.0's scope (Q3), the played clock (Q1) and breeding's
  clock (Q5).
- **Tie-break order** where the audits disagree:
  1. an owner anchor;
  2. approved GDD content changes only through a §7 question or a vetoable default;
  3. the lean rule: fold or cut beats keep;
  4. the smallest change to R1, which is built next.
- **The four pillars** are Keeper level, the tank, the Codex and Feats. This framing comes from the kickoff handoff's plan
  for this pass (`docs/handoffs/2026-12-01-kickoff.md:70`), not from an owner anchor. It is DEFAULT (V1).
- **New fact.** Account schema 3 holds the capture probe's verdict and slot fields. It shipped in commit `f4f77b0`; the
  main session chose the number (`docs/handoffs/2026-12-01-recovery.md:32-34`), not an owner anchor. R1's persistent
  tank is therefore account schema 5 (§4.3; W1 takes 4, asap-plan.md §2).

**Round 3's answers** (`owner-forks.md`, round 3; §7 keeps the questions as asked):

| Q | The owner's answer | Anchor | Where it lands here |
|---|---|---|---|
| Q1 | AFK never runs the played clock: the tank pauses as at logout, or keeps watch (the Watch view, under the bounded idle rules), as the player chooses. The default, Pause, and the detection rules are DEFAULT | `owner-forks.md#decided-afk-choice-2026-12-07` | D45; rows 55-56; K301, K302, P33, P35, R1, R10, `settings.afk` |
| Q2 | C: Keeper levels hold all power (the croaker free at level 14; talent points only from levels, 46 at the cap); Feats hold looks and titles | `owner-forks.md#decided-power-from-levels-2026-12-07` | D5, D30; rows 15, 38; K39, K59, K109, K205-K207 |
| Q3 | B: v1.0 stays R1-R7, as approved; all Depths work comes right after, as R9 | `owner-forks.md#decided-depths-after-v1-2026-12-07` | D42; row 51; R7, R9 |
| Q4 | B: the span probe and the in-game second screen after R1; the Windows viewer, screensaver and desktop 3D after v1.0; its three attached defaults as stated; and a study of Curator's standalone client | `owner-forks.md#decided-companion-order-2026-12-07` | D52; row 78; the side track |
| Q5 | A: breeding's clocks and the ray seer count played hours, at 2 played hours per server day (the GDD's planning rate) | `owner-forks.md#decided-played-hour-breeding-2026-12-07` | D9; rows 35-36; K5, K18, K19, K52, K59 |
| Q6 | Confirm 3 E, 3 G, 8 A, 9 D and 11 A, aiming for full function: inn recognition (P11), the holiday read (P12) and the reputation read (P13) are built in full and their probes made to pass; a labelled fallback ships only where a probe truly fails | `owner-forks.md#decided-round2-confirmed-2026-12-07` | D26, D59; row 48; P13 |
| Q7 | A: ui-style.md takes amendments (a)-(e), the pinned tank's Escape exception included; Blizzlike, with Peg'gul and, to an extent, Curator as exemplars | `owner-forks.md#decided-ui-style-amendments-2026-12-07` | D40, D61; K89; P40-P51 |
| Q8 | A: Glimmer's icon is 132877 `INV_Enchant_ShardGlimmeringSmall` | `owner-forks.md#decided-glimmer-icon-2026-12-07` | — |
| Q9 | A: the top title is "%s the Reefwarden" | `owner-forks.md#decided-top-title-2026-12-07` | D62 |

## 2. The pillar map

One row per system: its pillar, its **one** owning doc, and the verdict. Pillars: **KL** Keeper level, **T** the tank,
**C** the Codex, **F** Feats, **—** none (the system earns its place through an owner decision). "Decided" means an owner
anchor covers the system itself; every other row is DEFAULT. `gdd.md` stays the spine. Its §2 gains a short version of
this map that points here (gdd.6).

| # | System | Pillar | Owning doc (section) | Verdict | Record |
|---|---|---|---|---|---|
| 1 | Glimmer, the only currency | T | gdd §6.4 | keep (`brief.md#decided-lean-progression-2026-12-01`: no extra currencies) | — |
| 2 | Keeper XP, levels 1-50, ranks, the K101 curve | KL | keepers-path §2, §4 | keep (levels: `brief.md#decided-level-progression-2026-12-01`; the curve is DEFAULT) | D7 |
| 3 | Talents (Husbandry, Angling, Aquascaping) | KL → T | keepers-path §4.2 | keep; prune one node | D12 |
| 4 | Level purses | KL → T | keepers-path §4.1 (K106) | fold: 10 × L at every level | D10 |
| 5 | Milestone choices (pick 1 of 3) | KL → T | keepers-path §4.4 (K107) | keep (lean-ups item 2: only at milestone levels) | — |
| 6 | Chamber deeds | KL → T | keepers-path §4.3 (K108) | keep | D13 |
| 7 | Orders: weekly, plus one daily that banks 3 days | KL, T | gdd §6.6 (K29) | keep (decided: `owner-forks.md#decided-orders-cadence-2026-12-01`) | — |
| 8 | Keeper's Bounty after the cap | KL | — | cut (decided: lean-ups item 2) | D6 |
| 9 | Wayfarer bank (adjacent XP) | KL | keepers-path §3.2 (K104) | keep; one surface with reflection | D8 |
| 10 | Weekly adjacent-XP allowances | KL | keepers-path §3.2 (K105) | keep | D9 |
| 11 | Reflection (idle XP) | KL | idle §2.2 (K305) | keep; one surface with the bank | D8 |
| 12 | Rested hours | T | gdd §6.11 | keep (decided: away, rested-spend) | — |
| 13 | Tidemarks | F | — | cut into Feats (decided: lean-ups item 1) | D4 |
| 14 | The Feat list, points, categories | F | feats §2-§3 | keep | D30 |
| 15 | Point milestones (the Feats ladder) | F | feats §4 | keep, cosmetic only (decided: `owner-forks.md#decided-power-from-levels-2026-12-07`) | D5 |
| 16 | Metas and keepsakes | F | feats §5 | keep | — |
| 17 | Feats of Strength | F | feats §6 | keep; cut FS8 | D33 |
| 18 | Chapters: Seasons, Guild Waters, the Night Watch | F | feats §3.9 | keep; the Night Watch moves in | D31 |
| 19 | Titles other than Keeper ranks | F | feats §5 | fold | D34 |
| 20 | Keeper rank titles | KL | keepers-path §4.5 | keep; one title colour | D14 |
| 21 | The crest and the Standard | F | feats §5 | fold into one crest | D22 |
| 22 | Credit from before install | F, KL | feats §3.11 (K204) | fold into one rule | D11 |
| 23 | Feat toasts | F | feats §8 (K211) | fold: 10+ points only | D32 |
| 24 | Goal tracker | all | keepers-path §5.1 (K110) | keep | — |
| 25 | Level-up banner | KL | keepers-path §5.2 (K111) | keep | — |
| 26 | Trip summary | all | gdd §6.1 (K48) | keep | — |
| 27 | Login ledger | all | gdd §6.11 | keep; one strip | D29 |
| 28 | Care, sulking, mood | T | gdd §6.3 | keep (decided: fish-care) | — |
| 29 | Motes, click in flight, Sweep, floor cap, Kinship | T | gdd §6.4, K10 | keep | — |
| 30 | Production multipliers and the ×4 cap | T | gdd K42 | fold the two auras | D24 |
| 31 | Catch pipeline: detection, classification and routing, the Keep rule, restocking, the restock log | T, C | gdd §6.1 | keep (decided: keep-rule for the Keep rule and restocking, catch-types for where junk, coins and trophies go; detection and the other routing are DEFAULT) | — |
| 32 | Reserve and Nursery | T | gdd §6.5 | keep; pacing never assumes a release | D55 |
| 33 | Rolls, grades, sheens, quality score, Lunkers | T, C | gdd §6.2 | keep (`brief.md#decided-brief-2026-12-01`: rarity) | — |
| 34 | Tide's Favor: every guarantee | T, C | gdd K15 | fold names; hover only (decided: lean-ups item 3) | D25 |
| 35 | Genetics and breeding (marks, Tidal, Seafoam are trait values) | T | gdd §6.5 | keep (decided: breeding; its clocks count played hours: `owner-forks.md#decided-played-hour-breeding-2026-12-07`) | — |
| 36 | Trait reveals: Study, breeding evidence and the ray seer (courtship reveals are row 56's; a likeness's Reveal act is row 50's) | T | gdd §6.5 | keep; the ray seer counts played hours (`owner-forks.md#decided-played-hour-breeding-2026-12-07`) | — |
| 37 | Chambers | T | gdd §6.8 (K26) | keep | — |
| 38 | Companions and slots | T | gdd §6.8 (K59) | keep; the croaker joins free at Keeper level 14 (decided: `owner-forks.md#decided-power-from-levels-2026-12-07`) | D5 |
| 39 | Liveries | T | gdd §6.8 (one definition) | fold | D17 |
| 40 | Visitors: the one K30 table (its roll and source tags), the Visitors' Log and the GDD's own rows. The Lurker is row 41, and each addendum's class has its own row: the Feats hammerhead 15; likenesses, relic visitors and sighted rares 50; night visitors 57; Shore settlers 62 | T, C | gdd §6.8 (K30) | fold into one table | D16 |
| 41 | The Lurker | T | gdd §6.8 (K63) | keep; wards and incursions cut | D18 |
| 42 | Decor, Comfort, sets | T | gdd §6.8 (K36) | keep; one display-decor rule | D19 |
| 43 | The Heritage Reef, the one growing centrepiece | F, T | feats §4 (K208) | keep; three others fold in | D20 |
| 44 | Chamber looks: backdrop (every vista is one of its presets), light, trim, Codex cover | T, C | gdd §6.8 (backdrop, light, trim); the Codex cover: feats §4 (point milestone 9) and §5 (CX19) | fold into look slots | D21 |
| 45 | The stall (Supply) | T | gdd §8 | keep; nothing rotates | D23 |
| 46 | Premium food, pantry, free servings | T | gdd §6.9 (K52-K53) | keep (decided: food-pantry); one weekly count, and the dish's banked XP goes | D9 |
| 47 | Picky eaters | T | gdd §6.9 | keep | — |
| 48 | World inputs: §6.9's activities and their client signals (cooking, inns, zones, holidays, the Extravaganza, quests, dungeon clears, reputation; the fishing camp after v1.0). Their rewards have their own rows | T, C | gdd §6.9 | keep (decided: `owner-forks.md#decided-beyond-fishing-2026-12-01`; each built in full, with P11 (inns), P12 (holidays) and P13 (reputation) made to pass and a labelled fallback only where a probe truly fails: `owner-forks.md#decided-round2-confirmed-2026-12-07`; the fishing camp is DEFAULT) | — |
| 49 | Tonight's dish | T | — | cut | D46 |
| 50 | Likenesses (placed, or visiting: K73), relic visitors, sighted rares (K84), boss acts (K74) and the awakening (K76) | T | depths-and-shores §2.1 | keep, folded | D36, D37 |
| 51 | Relic sets (plain, in v1.0) | T | gdd K65 | keep (decided: `owner-forks.md#decided-depths-after-v1-2026-12-07`) | D42 |
| 52 | Reliquaries (after v1.0) | T | depths-and-shores §2.4 (K79) | keep | D36 |
| 53 | The Angler's Camp | T | depths-and-shores §2.5 | keep; its plaque goes | D39 |
| 54 | The Wake | T | — | cut | D37 |
| 55 | The idle state: AFK pauses the tank or keeps watch | T | idle §2.1 (K301); gdd §5's played clock points there (gdd.11) | keep (decided: `owner-forks.md#decided-afk-choice-2026-12-07`; the default, Pause, and the detection rules are DEFAULT) | D45 |
| 56 | Watch view (also Keep watch's view on AFK), bells, the night table, courtship reveals (K309) | T | idle §2 | keep; bells and reveals carry over; no rest-area gate | D48, D45 |
| 57 | Night visitors and mementos | T, C | idle §2.4 (K306: the night rows of K30) | keep; roster re-picked | D51 |
| 58 | The Nursery's clocks | T | — | cut | D47 |
| 59 | Night Notes and behaviours | C, T | idle §2.2 | keep | — |
| 60 | The shadow | C | idle §2.2 (K311) | keep; weekly cap | D49 |
| 61 | The Keeper's sky | T | idle §2.2 | keep | — |
| 62 | The Shore and its settlers (the Shore rows of K30: K90) | T | depths-and-shores §3 | keep (the owner's ask: ds:7), folded; after v1.0 | D40 |
| 63 | Expansions after the Shore | T | depths-and-shores §4 | cut to a template | D41 |
| 64 | Zone pages, stars, self-healing, records | C | gdd §6.7 | keep | — |
| 65 | Legends and trails (Depth Legends are data) | C, T | gdd §6.7 (K40) | keep | — |
| 66 | Rumours | C | gdd §6.9 (K64) | keep (decided: beyond-fishing); the cadence folds | D26 |
| 67 | The Depths world: pages and stars | C | depths-and-shores §2.3 | fold to fishing stars | D27 |
| 68 | Hall of Depths | C | — | fold into the Depths page | D27 |
| 69 | Finds, Coin Hoard, Trophy Wall | C, T | gdd §6.7 | keep (decided: catch-types); the Wall holds fished trophies | D39 |
| 70 | Spoils shelf, kill and loot plaques, the Extravaganza's gold plaque | — | — | fold into Feats of Strength and page icons | D39 |
| 71 | Postcards | C, T | gdd §6.7 | keep | — |
| 72 | Bloodline Folio | C | gdd §6.7 | keep as a display tab; its titles move | D34 |
| 73 | Seasons | C, F | gdd §6.7 (its zero-point chapter is row 18's, in feats §3.9) | keep (its rules: ground-rules, item 3) | D28 |
| 74 | Night Log | C | idle §5 (the Visitors' Log's Night section) | fold | D29 |
| 75 | Guild Waters, visits, gene gifts, derbies, boards, feed, tokens | — (feeds F, T) | gdd §6.10 | keep (decided: social, social-fallback) | D35 |
| 76 | HELLO and VISIT payloads; the FEATS message | — | gdd §6.10 (K67) | fold: one HELLO, one VISIT change | D35 |
| 77 | Second screen (span probe, pinned tank) | T | desktop-companion §5 | keep | D52 |
| 78 | Viewer, screensaver, desktop 3D | T | desktop-companion §5 | keep; after v1.0 (decided: `owner-forks.md#decided-companion-order-2026-12-07`) | D52 |
| 79 | Watch log | KL, T | idle §4 (its format and claim); desktop-companion §5 writes it and points there | keep | D53 |
| 80 | Export line | T | desktop-companion §2; its format is gdd §6.10's export string, from one adapter | keep | D53 |
| 81 | Regalia ladder, relic banner | — | — | cut | D38 |
| 82 | Homecoming | T | depths-and-shores §2.1 | keep as a short toast | D38 |
| 83 | Raid emblems (were "raid crowns") | F, T | feats §5 (the crest) and §3.8 (DP19); depths-and-shores §2.5 points there | fold | D44 |
| 84 | Pet-journal guests | — | — | cut | D43 |
| 85 | The K-table | all | gdd §5, one block per doc | fold | D2 |
| 86 | SavedVariables schema | all | gdd §9 | one plan | §4.3 |
| 87 | Probe register | all | gdd §11 | one numbering | §4.2 |
| 88 | Release ladder | all | gdd §14 | one ladder | §4.4 |
| 89 | The hybrid look: the renderer, the body map, channel meanings (K68), the render gate (K34) and its fallbacks (Focus 3D, then the icon tank) | T | gdd §7 | keep (decided: `owner-forks.md#decided-fish-look-2026-12-01`; the fallback order: `owner-forks.md#decided-look-fallback-2026-12-01`; the channel meanings and K34's thresholds are DEFAULT) | D3 |
| 90 | R8 genetics: Paragons, the Wildborn echo, kin crosses | T, F | gdd §6.5 (K45) | keep; after v1.0 (R8) | D9, D20, D34 |
| 91 | Card rings: the Lunker's and the Legend's rank rings, and boss rings on likeness and livery cards | T, C | depths-and-shores §2.4 | keep | — |

## 3. Folds and cuts: the decision records

Each record gives the verdict, the lean-rule reason or anchor, and where the content goes. The audit ids it settles are
listed; §5 maps every audit id, and §6 carries the edits. "V" and "Q" numbers are §7's.

### 3.1 Frame and homes

**D1. "Pillar" means the four** (fold; V1). GDD §2's six rules become "design rules" (rule 1 "Every fish is one you
caught", and so on). "Pillar 1" in depths-and-shores and keepers-path becomes "design rule 1". Why: one word, one
meaning; the six are principles that cut across the four. Audits: PIL-1, DEC-45.

**D2. One home per system, one K-table** (fold). `gdd.md` owns the core. An addendum owns only its own new systems; where
it amended a GDD row, the amendment moves into that row and the addendum keeps a one-line pointer. Each doc keeps its own
block of K-codes (§4.1), all in `AzerothAquarium/Data/Constants.lua`. A superseded row keeps only a pointer. Why: one
constant read in two places can carry two values, and gdd:7 promises "defined once". Audits: PIL-2, CON-1, CON-2, CON-3,
F-40.

**D3. One role per creature display, one source per decor piece** (fold; V2). A display's role order is (1) a resident's
body, (2) a companion or its livery, (3) a boss likeness, (4) a visitor, settler or showpiece. Between equal roles, and
for decor fileIDs, the earlier rung keeps the asset; within one rung, a named rare keeps its own display. The doc that
yields cuts the row or re-picks from research rows no other doc uses, written "ID TBD from <source>". This pass names no
replacement ID. Why: a grey fish always means one thing (gdd:670), and a second grant of a piece is a wasted reward
("fold any overlap together": `brief.md#decided-lean-progression-2026-12-01`). Audits: PIL-13, PIL-14, CON-40, F-8,
DEC-20, FRK-33, ID-10, CR-6, CR-7.

| Display | Keeps it | Yields |
|---|---|---|
| makrura 2835 | the makrura valet (gdd K59) | the GDD's base visitor row; DS's Blackfathom relic visitors |
| sea snake 142288 | the eel body (gdd §7) | the base visitor row; DS's Fathoms (cut: D41) |
| mana ray 130113, the only mana-ray display (wow-assets.md:97) | the Spinefin Halibut 8959 body (gdd §7) | the ray seer (gdd K59), whose look re-picks, ID TBD from wow-assets.md; DS's Fathoms (cut: D41) |
| crab 1938 | the Darkclaw Lobster body | DS's Shore settlers |
| crabs 342, 979 | the GDD's base visitors (R6) | DS's Shore settlers (R11) |
| frogs 6296, 6297 | the croaker's body (6296) and its Feats livery (6297) | DS's Shore frog family, which goes; a GDD frog visitor uses neither |
| sea turtle 1244 | the turtle steward | DS's Blackfathom relic visitors (turtle 5026 stays there) |
| sea turtles 7046, 143766 | the steward's liveries Scalebeard and Krek (DS) | DS's Shore turtle settlers |
| sea turtle 7114 | DS's Excavation Site relic visitors (R9) | DS's Shore turtle settlers (R11), which re-pick |
| the rares that lend liveries: Scalebeard 7046, Krek 143766, Lord Angler 14257, Duke Hydraxis 10849, Princess Tempestria 14514 | their liveries (ds §2.1) | their visits as sighted rares: the sighting unlocks the livery and adds no visitor row (ds §5 row 28 lists only the four other rares) |
| gilgoblin 144023 | Gill, a gleaner livery (DS) | the GDD's base visitor row, re-picked before R6, so no shipped visitor ever leaves |
| siren 4973 | Tidemistress Ca'zass's likeness (DS) | the GDD's base visitor row, re-picked before R6; DS's Siren nights as a class |
| siren 4979 | Lady Sarevess's likeness (DS) | DS's Siren nights as a class |
| Old Serra'kis 1816, Gahz'rilla 7271, Saltspine 144209 (ds §5 rows 5, 9, 14) | their likenesses (DS) | the Lurker's looks (cut: D18) |
| siren 4982 | Lady Vespira's sighting: a named rare keeps its own display | DS's Blackfathom relic visitors, which re-pick a siren |
| naga 4763 | the GDD's base visitor (behind a relic, R7) | DS's Drowned City relic visitors and the Shore's surf naga (ds §5 row 51), which re-pick |
| threshadon 2836 | the GDD's rare base visitor (R6) | DS's Blackfathom relic visitors |
| kelp elemental 129945 | the kelp tender | the Primeval Elemental's likeness and livery, if P32 shows the boss is 129945 |
| white sea turtle 2307 | Feats AQ11's steward look | the night White Wanderer; DS's Shore settler |
| dark-diamond crab 147042 | Feats SP9's showpiece | the night moonclaw crab; DS's Seafoam crab |
| pink baby murloc 15396 | Feats BL12's gleaner livery | the night murloc pup; DS's village hatchling (15393, 15394, 15397, 15398 stay) |
| orca 4591 | Feats SE6's showpiece | the night passing orca |
| hammerheads 12198, 2851 | one rare hammerhead visitor: Feats' 12198 | the night hammerhead 2851; DS's Beyond the Breakers (cut: D41) |

| Decor fileID | Keeps it | Yields |
|---|---|---|
| coral 201354, coral tree 201355 | the Heritage Reef (Feats) | the GDD's Azshara reef set, which keeps starfish 201331, a one-piece set as K36 allows |
| rowboat 190677, ship's bell 200891 | the GDD's Westfall wreck | DS's pirate cove (cut: D41) |
| giant sea-turtle shell 201475 | Ghamoo-ra's Reliquary piece (R9) | the night memento (R10) |
| barnacle rock 201352 | Reef II (Feats) | the night memento |
| murloc altar 198717 | Gelihast's Reliquary piece | the night memento; DS's village |
| anchor 197836 | Captain Dreadrise's Reliquary piece | the night memento; DS's pirate cove |
| great pearl 198719 | the night memento (R10) | DS's village (R12) |
| coral tube 306867 | Reef V (Feats) | the night memento |
| bush coral 344225 | Reef IV (Feats) | the Moonlit Bloom, which folds into the Reef (D20) |
| swamp water hut 190430 | the Angler's Camp (DS, R9) | DS's village |
| cargo net 198090 | Cookie's Reliquary piece | DS's village |
| Booty Bay docks 189091-189093 | the stall (D23) | "derby and orders", which pay no decor |

**D4. Tidemarks fold into Feats** (settled: `brief.md#decided-lean-ups-2026-12-01`, item 1). Every Tidemarks line leaves
the GDD and points to feats.md; the meter row goes; `tidemarks` (§9) and `Sim/Tidemarks` (§10) become Feats. Audits:
PIL-3, CON-42, DEC-3.

### 3.2 Keeper level

**D5. Where power lives** (settled: `owner-forks.md#decided-power-from-levels-2026-12-07`, Q2 C). The croaker joins free
at Keeper level 14 (K109); talent points come from levels only, 46 at the cap (K106); the Heritage Reef, "Aquarist" and
the top title are Feats point milestones (K205, K208); no point milestone carries power, so the ladder has 19 (old rungs
6, 12 and 19 go). Why C, the recommendation the owner took:
the owner names talent points among level grants (`brief.md#decided-level-progression-2026-12-01`, brief:86-87); WoW's
achievements pay titles and looks, not power; and one power track removes five special cases that exist only because
points carry power (feats K207 items 4-5, Feats fork 2 B, the clash between DS K85 and feats:536, and the power wording
at feats:19 and :400). Cost: three point milestones lose their rewards. Audits: PIL-4, CON-5, CON-6, CON-7, CON-8, CON-9,
CON-58, F-8 (part), F-15, F-47, DEC-39, FRK-2, FRK-28.

**D6. The Keeper's Bounty is cut** (settled: `brief.md#decided-lean-ups-2026-12-01`, item 2: pick-1-of-3 "only at
milestone levels"; past the cap there are no levels). Level 50 is the end (DEFAULT, V25: KP fork 7 B); XP past it shows
as a lifetime total on hover. K114 and `bountyXP` go, and feats:327 drops the Bounty. KP fork 7 C (raise the cap with
the Shore) is parked until the Shore. This also closes idle reflection's only path to Glimmer purses. Audits: PIL-10,
CON-59 (part), F-7, DEC-2, FRK-13, KP-2.

**D7. The XP curve is K101 from R1** (V25). `50 + 15·L^1.5`, cap 50 (KP fork 2 A). R1 builds K101, not K27: a curve is a
tunable number (`brief.md#decided-gdd-plan-2026-12-01`: "numbers and minor details stay tunable"), and switching after
R1 ships would need a migration. Any later switch keeps every earned level (the new curve applies from the next level)
and ships with a migration and a test. `tools/pacing.lua` gains K101 before R1's XP slice. Audits: CON-22, FRK-15,
DEC-11 (part).

**D8. The Wayfarer bank and night reflection: one surface, two rules** (fold; V17). One tooltip line on the Keeper bar,
one trip-summary clause and one login-ledger clause show banked XP from both pools, for example "Banked: 340 XP
(Wayfarer 220, night 120), paid beside your catches". Each pool keeps its own draw: the bank 1:1 against catch XP
(K104), reflection at most 15 % of each direct grant (K305), because the idle ceiling's proof needs that rule
(idle:91-97). Why: one idea, "XP that waits for your catches", had two names and two surfaces. Audits: PIL-8, CON-50
(part), DEC-22 (part), FRK-16.

**D9. Cadence: weekly allowances stay, a dish has one weekly count, one sentence** (keep and fold; V13, V18). KP's
weekly allowances (K105) stay. An unused allowance takes nothing already earned, and a weekly reset matches the decided
weekly orders (`owner-forks.md#decided-orders-cadence-2026-12-01`). Pillars' cut is not taken: without the allowances
one recurring source could fill the bank alone. K52's free servings move from "at most 3 a day" to "at most 21 a server
week": the same rate, no daily rhythm. That is the dish's one count: its 10 banked XP (kp:130) goes, so K105's
recurring ceiling falls from 1,360 to 1,260 a week. Raid bosses' 360 of that come only with R9 (P30), so the ceiling is
900 a week until then [I]. GIFT's limit moves from "3 per partner per day" to
"≤ 1 per 2 min per partner" (K67 and gdd §6.10's table), a wire rate like VISIT's, so gifts keep no daily count.
Every doc's "no dailies" line uses one sentence: "No daily login
reward, streak or appointment. The banked daily order is decided (`owner-forks.md#decided-orders-cadence-2026-12-01`).
Breeding's clocks and the ray seer count played hours, and AFK or watch time is never played (K5, K18, K19,
K59; `owner-forks.md#decided-played-hour-breeding-2026-12-07`). The server-day clocks left are the respec fee's fall
over 30 days (K55) and
the Wildborn echo's 30 days (K45)." Audits: PIL-9, PIL-45, CON-54, F-10, DEC-18 (part), FRK-34 (part), KP-4, CR-13,
CR-19.

**D10. One purse per milestone** (fold; V16). Every level pays 10 × L Glimmer, 12,740 in all; the milestone choice's
Purse (100 × L) is the larger purse at levels 10-50. Today the rank levels pay 100 × L twice (K106 and K107). This
removes 13,500 Glimmer from the one-time-finish check (K115) [I]. Audits: PIL-50.

**D11. Credit from before install: one rule** (fold; V19). feats K204 is the rule. At each character's first login, out
of combat and outside instances, one scan in `Adapters/Credit` reads skills, standings, quest 6607, Legacy dungeon
criteria (end-boss kills only: instance-signals.md:206), the Master Angler title and statistic 1518. It grants the
retroactive Feats, whose XP banks (K104). After the Depths ship, a credited end-boss kill also grants that boss's
likeness and relic piece. One login-ledger line, no toasts, no plaques. Nothing from before install pays Glimmer (K70,
K83). Progress from before install counts through Feats only. Standings held at install pay no per-standing XP (kp
§3.2), and Fishing points from before install pay no per-point XP, because the account's best skill starts at the
install read (K102). Their Feats (AN2-5, AZ1-4, AZ14-16) pay Feat XP into the bank. Live play pays both a standing's XP
and its Feat, so this is not a guard against paying twice. It is one retroactive path, by the lean rule, and the veteran's
smaller lump is shown on V19. F-39's extra banking is not taken. kp:141's "nothing earnable only once is ever lost"
gains "in play" (kp.6). Audits: PIL-7, CON-36 (part), CON-55, F-39, F-46, FRK-41, KP-1, CR-10.

**D12. Talents: keepers-path's trees** (fold). Husbandry, Angling and Aquascaping (KP §4.2) replace Husbandry, Trade and
Lore, and K56 points to KP's table, which is the constant. One node goes: Stallholder ("+1 stall slot"), moot once the
stall stops rotating (D23); Decorator's Eye rises from 2 ranks to 3, so Aquascaping tier 3 keeps 6. Tall Tales becomes
"one more rumour may hold at once, a rank (3)" (D26). The talent "Showcase" is renamed "Trophy Hall". Lurker Warden,
Tidy Shoals and Seasoned Hand stay, because the Lurker's purse and Shoaling's bonus stay (D18, D24). Audits: PIL-23,
CON-48, F-40.

**D13. The unlock ladder is printed once** (fold). keepers-path §4.1 lists all 50 levels; gdd §6.6's table becomes a
pointer. K26 keeps costs and capacities, and K108 owns the openings (KP fork 3 A: V26). Audits: PIL-24, FRK-11.

**D14. Rank titles take one title colour** (fold; V56). Keeper rank titles drop the white-to-artifact-gold quality ramp.
ui-style's principle 8, "One meaning per channel, and never colour alone" (ui-style.md:115), and its quality row
(ui-style.md:131, 467) read quality colours as item quality. Whether title text falls under that is a judgement, not a
MUST, so this is a vetoable default. Audits: CON-47 (part), DEC-23 (part).

**D15. Holidays and guild play pay no XP.** The holiday half is settled (`owner-forks.md#decided-ground-rules-2026-12-01`:
seasonal content has no power), so KP fork 6 B's holiday option is removed. The guild half stays at 0 as a default
(V29). Audits: CON-59 (part), F-12 (part), DEC-12, FRK-14, KP-5.

### 3.3 The tank

**D16. Visitors: one table** (fold; V3). K30 becomes one table of rows. Each row is a creature display with a source tag
(base, relic, holiday, likeness, sighting, Feats, night, Shore, Lurker) and an unlock condition; a rare that lends a
livery gets no sighting row (D3). The roll gains its missing rule: one visitor per chamber at a time, and a roll while none is present brings one, weighted by the rows
unlocked. The base roster's size is the count of base rows in `Data/Visitors`, so it needs no new constant. Visitor XP is
25 per first visit (K28), a finite pot. `tools/pacing.lua` derives visitor Glimmer and XP from K30 and drops both hourly
readings (10 an hour in the tool, 6 in KP). One Visitors' Log, in sections; K61's "all visitors" means the base rows.
Cut: pet-journal guests (D43), and two special roll triggers, the Lunker call and the unkilled boss's "shadow" form. The
×3 weight after a mark line's first matched pair stays, as a plain weight (K73). Night rows draw only during the watch
(idle fork 4 A: V43). Audits: PIL-12, CON-13, F-5, F-61 (part), DEC-19, FRK-8, FRK-18 (part), KI-19, PQ-1.

**D17. Liveries: one definition** (fold; V5). A livery swaps a companion's look only: job, slot and price stay. A boss
with a likeness lends no livery, so one boss never shows twice on one screen. Liveries come from Feats (metas and AQ11)
and, after the Depths ship, from the bosses and rares without a likeness: Scalebeard, Krek, Umbra, Gill, Lord Angler,
Noxxion, Duke Hydraxis and Princess Tempestria (ds:141-144). Ghamoo-ra, Kresh, Gelihast, Cookie, Mutanus, Hydrospawn and Viscous
Fallout lose their liveries, and the kelp tender's Primeval livery goes. The cheer and Gill's cast are livery animation
data (P24), not systems. The definition lives in gdd §6.8. Audits: PIL-31.

**D18. The Lurker: no incursions, nothing wards it off** (fold and cut; V6). The opt-in Lurker becomes a K30 row
(source tag Lurker). Its weight comes from `tools/pacing.lua`, which counts its purse in visitor income; K63 had no
frequency at all. The incursions go. Old Serra'kis, Gahz'rilla and Saltspine stay likenesses, and the Lurker wears no
boss look: D3 gives a display one role, a likeness outranks the Lurker's visitor row, and one boss never shows twice on
one screen (D17). With no incursion purse, dungeons add no Glimmer, and ds:57 holds. The wards go: the tide spirit's
"wards off the Lurker", the Ward act and the jaws plaque. A player who opts in wants the purse; one who does not switches
it off. Audits: PIL-30, F-57, DEC-19 (part), DS-2.

**D19. Display decor and living decor** (fold; V7). One K36 rule. Display decor is any piece from Feats (milestones,
metas, Feats of Strength), the Night Watch, a holiday or a social chapter. It costs no Comfort and counts toward neither
the 80 % mood floor nor a set; each piece is still one actor in K34. Shop, Finds, theme, relic and Reliquary decor keep
K36 as written. gdd §6.8 also gets one definition of living decor: a creature display that is never a resident (no slot,
food, mood or production), one actor in K34, with its Comfort set by its source, so a Feats showpiece costs none and a
Reliquary's likeness costs 8. Why: three rules become one, and the mood-floor leaks from the social sign and the meta
keepsakes close, so feats:341 holds. The Heritage Reef no longer fills Brookwater's first budget on its own. Audits:
PIL-15, CON-50 (part), CON-51, F-43, DEC-29, FE-1, FE-7 (part).

**D20. One growing centrepiece, the Heritage Reef** (fold; V9). The Moonlit Bloom becomes the Reef's night glow:
first-time night finds light the Reef in four steps (1 / 8 / 20 / 35 finds), with sparkle motes 3184514
(wow-assets.md:401) at the last. K312 folds into K208. Paragons keep their Feats (BL10-11) and lose their twelve
centrepieces. The murloc village becomes one Shore decor set (D40), and K92 retires. Audits: PIL-18, CON-50 (part),
DEC-21.

**D21. Look slots per chamber** (fold; V10). Three slots, backdrop, light and trim, each a list of presets with one
source per preset; plus one Codex cover slot with two presets (point milestone 9's parchment and CX19's chart), which
feats.md defines (§4's "Looks are options"; §5).
- Backdrops: postcards; each instance's relic theme (its first-entry vista is that backdrop); Feats vistas (point
  milestone 11, AZ12, DP21); the Shore's own; a raid's vista.
- Lights: biome and day or night; holiday presets; Feats moods (point milestones 4 and 14); each relic theme's light
  (Fathomlight folds in); the watch's night light.
- Trims: the two Feats trims (point milestones 7 and 18) and reputation's Exalted trim (K65). The GDD's frame layer
  becomes this list; ui-style already makes it a trim on the water well (ui-style.md §1, item 4). Keeper's Path keepsakes
  are decor only, and emblems never go on trims (D22).

Audits: PIL-19.

**D22. One crest** (fold; V11). feats.md owns it: one emblem the player picks from those earned (meta emblems from R2;
complete Reliquaries' and raids' emblems after the Depths ship). It shows in the Keeper's Path header beside the worn
title, so a solo or Trial player sees it, and on the Guild Waters card, in visits and on brag tokens. Point milestone 10
(old rung 11), the Standard, is the crest's banner frame (file 1093802). It works in v1.0 because meta emblems exist from
R2. Audits: PIL-20, CON-24, F-50, FE-11.

**D23. The stall sells a fixed list** (cut the rotation; V12). Supply sells upgrades, companions, food, Study and the
decor sets no other shop sells: the Booty Bay docks and the pieces milestone keepsakes offer. A keepsake is therefore a
free stall piece, never a second home. Nothing rotates by server date. The decor sources (gdd:517) drop "orders", which
pay Glimmer and XP only (K29). Each §6.8 set has one source, as its table names it: Westfall, Azshara and Darkshore their
postcards (K65, which gives a zone its theme set), the docks the stall, Blackfathom its relic, and Stranglethorn a
tournament-fish plaque (our reading of gdd §6.8's "Extravaganza plaque" [I]). K12's ★★ pays the page's own decor piece, never a set piece, so no piece is granted twice. R6's
"places a set" exit is met by the stall's Booty Bay docks, on sale from R2. Why: stock that changes by date rewards
checking in daily (`brief.md#decided-lean-progression-2026-12-01`). Counter-argument, shown on the veto line: it is the
Virtual Tank's daily market (insaniquarium-virtual-tank.md:10). Audits: PIL-43, PIL-52, F-23, DEC-25, KI-5, KI-20, CR-5.

**D24. One aura row; Shoaling stays** (fold). K7 holds "a resident's aura": an Epic or better resident gives +5 % to its
chamber-mates, and a Legend +10 % to residents from its page in its chamber. K40 points there, and the ×4 cap's list
(K42) loses one entry. Pillars' cut of Shoaling's +5 % is not taken: it is part of the approved trait table, the card
already shows it in production per hour (gdd §8), and the cut would force a talent rework (Tidy Shoals). Audits: PIL-49.

**D25. Tide's Favor: one name, on hover** (settled: `brief.md#decided-lean-ups-2026-12-01`, item 3, read with
`owner-forks.md#decided-ground-rules-2026-12-01`'s "visible bad-luck protection", which a tooltip meets). Every guarantee
is Tide's Favor: K15's, breeding pity (K22), the mythic floor (K17), the Legend guarantee (K40), DS's floors (K82) and the
watch's pity (K304). One surface: ui-style row 13's tooltip. The GDD's on-screen meters go, R1 first. Audits: PIL-11,
CON-41, F-16, DEC-4.

### 3.4 The Codex

**D26. Rumours hold until caught; CX18 is cut** (fold and cut; V14). K64: a rumour names a missing species and its
waters or, for a ★★ page whose Legend trail is open, that Legend, so gdd:470's Legend sign works. It holds until caught.
At most 3 hold at once, and an inn visit brings a new one while fewer than 3 hold. Catching a species rumour doubles its
new-species reward (K12). No expiry and no daily drip, which resolves FE-4. CX18 Rumour Has It (feats:131) is cut, which
resolves FE-3. A player with no species missing (a full Codex, or a veteran whose seeded catches fill it: K70) gets no
species rumour, so CX18 could close for good, against feats:44's "Nothing missable". Counting Legend rumours would not
save it: with P11, every Legend's sign is a rumour (gdd:470), so CX18 would mostly repeat CX11, Five Legends [I]. It is ◇,
so the reachable base and the point milestones do not move. The aim is inns recognised in full, with P11 passing; fork
3 G's labelled fallback ships only if P11 truly fails (`owner-forks.md#decided-round2-confirmed-2026-12-07`).
Audits: PIL-44, F-6, DEC-18 (part), FRK-36 (part), KI-24, FE-3, FE-4.

**D27. The Depths world: fishing stars only** (fold; V39). The kill-star (★ Sounded) and Sounded I-III (DP2-4) go; boss
progress shows on the page as portraits (silhouette, sighted, defeated) and as Reliquary pieces. ★★ Fished stays, and
"★★★ Crowned" becomes "★★★ Legend" (its Depth Legend, or a home-page Lunker). Depths stars pay no K12, because their
catches already paid on the home page, and they count only toward the Depths feats. The Hall of Depths folds into the
page; a fished Depth Legend or depth-water Lunker is an ordinary Trophy Wall plaque (K61). Audits: PIL-27, PIL-28, CR-18.

**D28. Seasonal content scores nothing** (settled: `owner-forks.md#decided-ground-rules-2026-12-01`, item 3). One sentence
in feats §3 replaces the row-by-row exclusions: seasonal fish (K6), holiday decor and holiday visitors never advance a
scoring feat; they count only in the Seasons chapter. Night Watch finds count only in the Night Watch chapter. CO9
Tournament Catch keeps scoring, because tournament fish are not seasonal (gdd K6). Audits: PIL-16, CON-52, F-9, DEC-7,
FE-12, KI-25, FE-14.

**D29. One login strip** (fold). The login ledger has one strip, with a Night Watch clause and the banked-XP clause (D8).
The Night Log is the Visitors' Log's Night section (idle:309), and K313 stays as its 14-night cap. Audits: PIL-41.

### 3.5 Feats

**D30. feats.md owns Feat points and the Depths category** (fold; V20, V21). WoW's 5 / 10 / 25 / 50 (Feats fork 1 A) and 3
Keeper XP a point (K203) are the one source. KP K103 and DS K85 become pointers, KP §3 and DS §2.6 drop their XP figures,
and idle K305 cites K203. Seasons, Guild Waters and the Night Watch carry zero points, and the Depths score (Feats fork
3 A). No Feat point carries power (`owner-forks.md#decided-power-from-levels-2026-12-07`), so DS's "no Depths Feat
counts toward any power threshold" holds trivially. Audits: PIL-5, CON-4, CON-9 (part), F-15, FRK-26, FRK-27.

**D31. The Night Watch chapter moves into feats.md** (fold). feats §3.9 lists it beside Seasons and Guild Waters: nine
zero-point feats, with the title "%s the Lamplighter" on its chapter meta (feats.12). "By Moonlight" and "Tonight's
Guest" go with K310 and the dish. idle-progression keeps only the signals its feats read. K315 retires. Audits: PIL-6.

**D32. Toasts for 10 points and up** (fold; V22). Five-point feats go to the trip-summary line and the login ledger.
Toasts are for feats of 10 points or more, metas, Feats of Strength and crossed point milestones. The toast option stays
(feats:467). Why: a fresh account's first minutes would stack a species toast, the level-2 banner and several 5-point
toasts (`brief.md#decided-lean-progression-2026-12-01`: no notification spam). Audits: PIL-48.

**D33. No feat rewards a gap in our data; AZ8 counts zones** (cut; V23, V24). FS8 Uncharted and CX17 Discovered Here go:
unknown IDs and off-list pairs are reviewed into `Data/`, so both close as the catalogue fills (gdd:243, gdd:466). The
"Discovered here" Codex entry stays. AZ8 Hearthside counts 10 zones where you logged out resting, not 10 server days,
because feats:39 bans counting days. Audits: PIL-47, PIL-51, F-44, F-45, F-54, FE-2, FE-5, FE-17.

**D34. Titles** (fold). Keeper ranks keep their titles in keepers-path §4.5. Every other title is a Feat reward listed in
feats.md: Paragon titles sit on BL10-11, the Night Watch title on its chapter meta, DS's titles on their Depths feats. The
Bloodline Folio is a display tab with no reward of its own. The worn title is one slot, `keeper.title`, holding any
earned title. Audits: PIL-17, CON-37.

**D35. Social: one HELLO change, one VISIT change** (fold). gdd §6.10's message table lists every field with its rung and
protocol version. HELLO adds the Feat total, the worn title and the crest index (R2) and the Depths count (R9). VISIT's
reply adds the Reef stage, three featured feats and the Feats comparison bitfield (R7, P20), and the placed likeness with
its Reliquary page (R9). The FEATS message folds into VISIT: a VISIT request can ask for Feats, at VISIT's rate. DS K87
and feats K212 point to K67. Audits: PIL-21, CON-25 (part), CON-39 (part).

### 3.6 The Depths and the Shore

**D36. One bundle per boss kill** (fold; V30). A first kill pays its relic piece, its likeness (water bosses only),
banked XP (K83) and feat progress, and nothing else. The likeness has two states: placed in a chamber, or visiting
through the visitor roll (the old apparition, K73). Acts are Sweep, Feed and Reveal; turtles act by animation only.
Relic visitors and sighted rares are rows of the visitor table (D16), except the five rares that lend liveries (D3), and
Gill is a livery (D17). DS's six forms become
one, and ds:39 then names what is new honestly: likenesses, Reliquaries and the Shore. Audits: PIL-26, F-61, DEC-23
(part), FRK-18, DS-7.

**D37. The Wake is cut** (cut; V34). Boss marks stay wild on their home pages from day one (ds:291), the Reliquary stays a
mutation site (ds:293), and the awakening (K76) already sends the player from the kill back to the rod. The Wake was a
fourth pay-out-by-catches pool for one effect on one trait. This takes DS fork 6 B over the forks audit's A, by the lean
rule. Audits: PIL-29, DEC-22 (part), FRK-22.

**D38. Reveals: one rule** (cut and keep). The regalia ladder (K86) goes: Depths reveals follow the GDD's reveal rule by
event (gdd §6.1 as amended; ui-style rows 18-19), and quality colours mean quality only. Its Heirloom tier becomes D11's
single login-ledger line. The relic banner goes: it has no ui-style row, and DS already falls back to row 18 (ds:647).
The homecoming stays as a row-18 toast plus the likeness's arrival motion, at most 1.5 s (ui-style.md:498); a click ends
both. Audits: PIL-32, CON-47 (part), DEC-23 (part), DEC-26 (part).

**D39. The Trophy Wall holds fished trophies; loot and kills are Feats of Strength** (fold; V40). Bronze kill plaques, the
jaws plaque, the blueprint plaque, Lord Angler's pole plaque, and the Master Angler plaque with its gold header lettering
go. Each recognition lives once, as its Feat of Strength: FS1 for an Extravaganza win (quest 8193 or the Master Angler
title: feats:385), FS11 for the blueprint, FS12 for the pole. So the GDD's gold plaque for a quest 8193 win goes too
(gdd:479, 556); the tournament-fish plaques stay, and by our reading one of them is Stranglethorn's set source (D23). The
Spoils shelf
folds into the Depths page, where a boss's notable drops show as icons, for show. Sapphire of Aku'Mai 16784 and Fathom
Core 16762 are Blackfathom quest items, not boss drops (instances-and-bosses.md:203), so neither is listed. Audits:
PIL-33, F-63, DS-9, CR-4.

**D40. The Shore: kept and folded** (fold; V37). The owner asked for it: "an adjacent shore to the tank for amphibious
lads" (ds:7). It ships after v1.0, as R11-R12. Settlers are Shore-tagged rows of the visitor table, called by catches and
kept while their place stands, and never owned (DS fork 7 A). The village is one Shore decor set (D20). K88 is K36
applied to one more chamber. Siren nights are a night weight on the siren likenesses' visits. The Seafoam crab, the frog
family, the white turtle and the other displays D3 gives elsewhere leave the Shore. Tides and the king tide stay: they
present K46 and a Lunker and add no rule, and their 60 s flows are ambient scene states, outside the 1.5 s rule by
ui-style's scope line (ui-style.md §6, Other rules; K89; Q7 (c):
`owner-forks.md#decided-ui-style-amendments-2026-12-07`). On the Shore, Focus 3D keeps the showcase fish in 3D
(`owner-forks.md#decided-look-fallback-2026-12-01`). Audits: PIL-34, F-58, DEC-8, DS-4.

**D41. After the Shore, a template only** (cut; V38). depths-and-shores §4 keeps its template's first two sentences and a
one-line list of four names (Fathoms, Wellspring, Stormtide, Beyond the Breakers) as ideas, not designs. None reserves an
ID, a trait value or a rung. The early returns go: the pirate cove repeats the Westfall wreck (D3), and the Hydraxian
emissary would be one more reputation visitor. This takes DS fork 8 C over the forks audit's A, by the lean rule; a veto
restores the parked table. Audits: PIL-35, FRK-25 (part).

**D42. The Depths ship after v1.0** (settled: `owner-forks.md#decided-depths-after-v1-2026-12-07`, Q3 B). v1.0 stays
R1-R7 with the GDD's plain K65 relic sets. The Depths, DS's core and its fishing half, become R9, and DS's R6 and R7
additions move there with them. Audits: DEC-11 (part), FRK-3.

**D43. Collections reads: titles yes, the pet journal no** (fold; V36). The addon reads `IsTitleKnown(37)` for FS1's
credit and nothing else of titles. It does not read the pet journal, so guests go and P29 narrows. The Master Angler
header lettering goes (D39). Audits: FRK-24, PIL-12 (part), PIL-33 (part).

**D44. Raid emblems** (fold; V35). "Raid crowns" become three things: a raid's emblem (for the crest), its vista (a
backdrop preset) and its feat (DP19, 10 points, ◇: feats:223). Nothing pins to a chamber trim. "Crowns" is a word the
confirmed trade-dress list keeps out (D62). Audits: FRK-23, FRK §5 note, CR-3.

### 3.7 Idle

**D45. Going AFK pauses the tank or keeps watch** (settled: `owner-forks.md#decided-afk-choice-2026-12-07`, Q1).
Decided: AFK never runs the played clock, and the player chooses what it does: pause the tank as a logout does, or keep
watch (the in-game screensaver, under the bounded idle rules). The default (Pause), detection, fallback, setting and
Watch view rules are DEFAULT and live only in idle §2.1 (K301-K302). K301's pause goes into R1's ticker behind P33, and
the choice comes with R10's Watch view (§4.4). gdd:133 gains the clause. Audits: PIL-40, CON-21, F-74, DEC-14, FRK-1,
ID-1.

**D46. Tonight's dish is cut** (cut; V45). It only orders first visits and goes inert once the roster is met (idle:160,
182). K307, the `dish` field and the "Tonight's Guest" feat go. Picky eaters stay. Audits: PIL-36, DEC-30.

**D47. The watch never touches the Nursery** (cut; V42). K310 goes, taking idle fork 3 B over the doc's A. It adds "0
throughput at the tuning" (idle:415) and causes the two screensaver-only gains the doc admits (idle:219-222). The "By
Moonlight" feat, the login strip's Nursery line and K301's exemption go with it. Audits: PIL-37, F-76, FRK-32, ID-3.

**D48. Unrung bells and unused reveals carry over one week** (fold; V44). Idle fork 5 B, over the doc's A. A skipped
week's bells ring the next week, so at most 24 in a week after a skipped one. Unused courtship reveals carry over one week
as bells do, so at most 6 come in a week that follows a skipped one (K309); a 6-reveal week is worth at most 1,200
Glimmer of Study [I]. A claim still counts only the current and the previous server week (K314), so watching older than
that is dropped; finds and the reflection pool wait [I]. The XP ceiling is unchanged: reflection writes only from the
pool and pays at most 15 % of each direct grant. Why: "lost at the reset" is the FOMO keepers-path itself rejects
(kp:344). Audits: PIL-38, DEC-28, FRK-34 (part), ID-4.

**D49. The shadow: at most 3 a server week** (fold). K311's "at most 1 a server day" rewarded watching every day, against
the doc's own "no daily cap" (idle:50, 70, 211). Audits: PIL-39, F-10 (part), DEC-18 (part), FRK-34 (part), ID-5.

**D50. One pay question; the Glimmer options are struck** (fold and cut; V41, V49). What the watch pays lives only in idle
fork 1 (A: reflection only, never Glimmer). Idle fork 1 C is struck. It pays raw currency, which the owner's amendment
steers away from (`owner-forks.md#decided-screensaver-idle-2026-12-01`: "discovery, care and the tank coming alive over
raw currency"), and it lands the C = 120 finish on the 90 h guard (D54). Desktop fork 4 C is removed outright: an
uncapped Glimmer screensaver breaks the same decision's bound (S6). The "0 %" rows read "0 % directly; level rewards come
up to 12.8 / 8.3 / 6.2 days sooner at C = 40 / 80 / 120" [I]. Audits: PIL-42, CON-53, CON-59 (part), F-12 (part), F-75,
F-77, DEC-15, DEC-16, DEC-27, FRK-31, ID-2, ID-6.

**D51. The night roster after D3** (fold; V4). The murloc lamplighter (murloc 1079, memento lantern 198327) and the
bubble wisp (bubble creature 378601, memento great pearl 198719) stay (idle/night-watch.md:88-94). Five visitors and
five mementos are re-picked from wow-assets.md rows no other doc uses (ID TBD), written into idle-progression §2.4,
since night-watch.md is a pitch. R10 waits for the re-picks (§6.7), so the Night Watch never ships a roster of two.
Night visitors are night-tagged rows of K30. No memento pity is added: the decisions audit is right that F-78 is no
breach (round-2 fork 1 A put visitors and their gifts outside pity: gdd:984), a memento stays guaranteed by the visitor's
3rd visit (K306), and the orca F-78 names leaves the roster (D3). Audits: PIL-13 (part), F-78, FRK-33, ID-7, ID-10,
CR-16.

### 3.8 The companion

**D52. Build order** (settled: `owner-forks.md#decided-companion-order-2026-12-07`, Q4 B). The span probe on the next
free evening; the in-game second screen right after R1, if the probe passes; the Windows viewer, screensaver and desktop
3D after v1.0; the watch log with R10. Q4's three attached defaults stand as stated (the anchor lists them). The owner
also asked for a study of Curator's standalone client, to borrow from or build on as its licence allows:
`docs/research/curator-standalone-client.md` finds a sync and install tool whose licences allow ideas only (its
Summary, §7). Audits: FRK-4, FRK-29, FRK-30. **Amended 2026-12-07** by
`owner-forks.md#decided-asap-companion-2026-12-07`: W1 (Keep watch, display-only) and DC1 (the viewer and screensaver)
ship before R1; asap-plan.md sequences the rest.

**D53. One export format, one watch log** (fold). Export strings and the companion's export line share the AAQ format.
Pure Lua in `Core/Codec` encodes canonical JSON as Base64 and adds an Adler-32 checksum (asap-plan.md §2.9 and
Appendix B). The companion's "watch ledger" is the watch log (`WatchLog.lua`, `AzerothAquariumWatchLog`), and it
rides idle's schema bump. Audits: CON-32 (part), CON-38.

### 3.9 Pacing

**D54. The one-time sinks take roughly 1.5-3 months** (settled: `owner-forks.md#decided-session-length-2026-12-01`: "all
one-time sinks take roughly 1.5-3 months"). K69 reads "roughly 1.5-3 months at 2 h a day, about 90-180 played h". The
tool reads a month as 30 days, so the floor is 90 h; at C = 120 the finish is 92 h [V tool], about 2 h above it. The
guard: `tools/pacing.lua` flags any change that takes the C = 120 finish under 90 h, and K115 raises the later chambers'
paid tiers until it clears. The anchor says "roughly", so this is our guard, not the owner's hard line. KP fork 3 C
(−117,600 Glimmer) and idle fork 1 C are struck because each breaks the guard. A caveat for the owner: his verbatim answer
was "2 h a day", and the "1.5-3 months" sentence is recorded under the anchor as its consequence. Audits: CON-11, CON-12,
F-4, F-77 (part), DEC-1, DEC-13, DEC-16 (part), FRK-7, PQ-3.

**D55. Pacing never assumes a release** (V50). Every K69 and K113 target must hold with `release = false`. With release
off, no one-time finish moves (130 / 122 / 102 / 92 h at C = 30 / 40 / 80 / 120); only the late levels move: level 50
from 288.9 to 314.0 h at C = 30, from 250.0 to 266.2 h at C = 40 and from 162.0 to 163.8 h at C = 80, and not at C = 120
[V tool, K27 model; reported by the decisions and forks audits]. Under K101, release off may move the C = 30 cap past
K113 target 6's 170 days (FRK-10): KP's model puts it at 163 days (kp:335), and the same +8.7 % gives about 177 [I].
`tools/pacing.lua` checks this when K101 lands. If it misses, retune K101's coefficient or target 6's window; never assume
a release. Release stays the player's confirmed choice (`owner-forks.md#decided-keep-rule-2026-12-01`), measured as a
sensitivity run. It is not a fork: three audits route it as a default, and it settles no owner question. Audits: PIL-53,
CON-14 (part), F-38, DEC-34, FRK-10, PQ-4, CR-12.

**D56. A companion inside the first hour at every C** (V51). The tool puts the turtle steward at 68 min at C = 30,
against K69's first hour [V tool]. In order: the tool stops paying K35's hourly Codex rate while no unstarred page is in
reach, which double counts (F-21); it adds K101 and KP's level purses; the GDD's early rows are regenerated. If C = 30
still misses, the steward's price or gate moves (K59), not the target. Audits: CON-10 (part), F-21, FRK-9, KI-3, PQ-2.

**D57. One generator for the pacing tables** (fold). After the curve (D7) lands, `tools/pacing.lua` model k regenerates
gdd §6.4, keepers-path §2, feats §4 and idle §1.4 from one `Data/Constants.lua`. Until then each table names the curve it
used. Audits: CON-10, CON-11 (part).

### 3.10 The text

**D58. The GDD's two appendices close** (cut). The known-issues appendix (gdd:940-969, cut off mid-sentence) and the
round-2 forks section (gdd:971-1043) become short resolved sections that point here (gdd.104, gdd.105). Git keeps the old
text. Audits: PIL-62, F-2 (part), F-3, F-18, DEC-35, FRK-42.

**D59. Answered labels become anchors** (fix). Every "Round 2 fork N" and "DEFAULT 1-4" that refers to an answered item
cites its anchor. §3's table is rebuilt from all 29 anchors. Each rung's Anchors line is rebuilt, because commit
trailers read them (gdd:872). "DEFAULT" stayed only for 3 E, 3 G, 8 A, 9 D and 11 A, which round 3 confirmed
(`owner-forks.md#decided-round2-confirmed-2026-12-07`). "Nothing runs offline" lines cite
the screensaver-idle amendment. gdd.106 sweeps the body lines the other gdd edits leave. Audits: CON-56, CON-57,
CON-61, F-2, DEC-5, DEC-33, KI-8, KI-11, CR-1.

**D60. GDD lines that ui-style overrules** (settled: `brief.md#decided-blizzlike-ui-2026-12-01`; ui-style binds). No
toast below Rare or a first, and none is long; "Swap in?" lives on the card; no compartment pulse, so P19 retires;
Options use the vertical layout; the frame layer is a trim. Audits: CON-16, F-17, DEC-10.

**D61. Screenshots: the owner views them and reports** (V54). The bench-screenshots decision limits what Claude opens
(`brief.md#decided-bench-screenshots-2026-12-01`). A probe that needs eyes says "the owner views it and reports", and his
report is client-verified evidence (AGENTS.md). P32 compares 129945 and 143898 in `/aquarium models`. P19 retires (D60).
ui-style's four screenshot probes (2, 10, 11 and 12) take the same wording (Q7 (d):
`owner-forks.md#decided-ui-style-amendments-2026-12-07`). Audits: CON-18, F-11, DEC-6, FRK-40, DS-3.

**D62. Trade dress** (settled: `owner-forks.md#decided-ground-rules-2026-12-01`. Its fork 2 A, as worded at gdd:989,
confirmed "the §12 Q9 trade-dress list": none of The Fishing Log's grade words, crowns or "specimen": gdd:843;
fishing-log-addon.md:470). So "Specimens" becomes "Rarities", "★★★ Crowned" becomes "★★★ Legend", "raid crowns" become
"raid emblems", and Q9 did not offer the Feats draft's "Tide-Crowned %s": the top title is "%s the Reefwarden"
(`owner-forks.md#decided-top-title-2026-12-07`). Audits: FRK §5 note, CR-15.

## 4. Numbering

### 4.1 K-codes

No two docs define the same K-code today [V: every K row in the six docs], so nothing is renumbered. Each doc owns a
block, and one file holds them all: `AzerothAquarium/Data/Constants.lua`. A retired code is never reused.

| Block | Home | In use | Reserved |
|---|---|---|---|
| K1-K70 | gdd §5 | K1-K70 | none |
| K71-K100 | depths-and-shores §6 | K71-K93 | K94-K100 |
| K101-K199 | keepers-path §6 | K101-K115 | K116-K199 |
| K201-K299 | feats §11 | K201-K213 | K214-K299 |
| K301-K399 | idle-progression §7 | K301-K315 | K316-K399 |
| K401-K499 | desktop-companion (new constants table) | K401-K403 | K404-K499 |

**New codes.** K401 companion frame cap: 20-30 fps (desktop-companion.md:164). K402 export quiet wait: 1.5 s
(desktop-companion.md:150). K403 pinned-window size cap: above today's 1600×1000 (desktop-companion.md:120); the value
is TBD from the span probe (P38). K404 companion poll interval: 2 s (asap-plan.md §3.2).

**Supersession register.** Status after this pass. Codes not listed are kept as written.

| Code | Status | Now lives in |
|---|---|---|
| K5, K18, K19 breeding clocks | amended: hours of care and rest in played hours, at K35's rate (`owner-forks.md#decided-played-hour-breeding-2026-12-07`) | gdd |
| K7 quality multiplier | amended: holds "a resident's aura" (Epic+ +5 % to chamber-mates; a Legend +10 % to its page-mates) | gdd (D24) |
| K11 catch Glimmer | citation fixed (F-28) | gdd |
| K12 Codex rewards | amended: ★★ pays the page's own decor piece, never a set piece (D23) | gdd |
| K15 Tide's Favor | amended: every guarantee, shown on hover | gdd (D25) |
| K24 Reserve slots | amended: 60 max, 70 with the Reserve Keeper talent | gdd (F-34, CR-19) |
| K26 "opens at" | amended by K108 | keepers-path |
| K27 XP curve | superseded by K101 | keepers-path |
| K28 XP sources | amended by K102; first-visit XP is a finite pot | gdd, keepers-path |
| K30 visitors | amended: one table, source tags, arrival rule, base roster from `Data/Visitors` | gdd (D16) |
| K35 pacing assumptions | amended: visitor gifts derived from K30 | gdd (D16) |
| K36 Comfort | amended: display decor | gdd (D19) |
| K38 activity XP cap | superseded by K104 | keepers-path |
| K39 Tidemark rewards | superseded: the croaker → K109; the Reef, "Aquarist" and the top title → K205, K208; +2 talent points retired | keepers-path, feats (`owner-forks.md#decided-power-from-levels-2026-12-07`) |
| K40 Legend | amended: its aura moves to K7 | gdd |
| K42 multiplier cap | amended: one aura entry | gdd |
| K44 ledger caps | renamed "Log caps"; "restock log" | gdd |
| K45 R8 genetics | amended: holds "12 Paragon targets" | gdd (F-26) |
| K48 trip summary | extended by K112 and the Feats line | gdd |
| K52 premium food | amended: free servings at most 21 a server week; +2 hours of growth (`owner-forks.md#decided-played-hour-breeding-2026-12-07`) | gdd (D9) |
| K55 talent points | amended by K106: 46 at the cap | keepers-path |
| K56 talent effects | amended: the table in keepers-path §4.2 | keepers-path (D12) |
| K58 Tidemark deeds | superseded by feats §3 (K202) | feats |
| K59 companions | amended: croaker free at level 14 (`owner-forks.md#decided-power-from-levels-2026-12-07`); tide spirit loses the ward; the ray seer reveals a trait per 2 played hours slotted (`owner-forks.md#decided-played-hour-breeding-2026-12-07`); the ray seer's look re-picks (D3) | gdd |
| K61 collections | amended: the Trophy Wall holds fished plaques; "all visitors" = the base rows | gdd (D39, D16) |
| K63 the Lurker | amended: a K30 row; no boss looks | gdd (D18) |
| K64 rumours | amended: hold until caught, at most 3 | gdd (D26) |
| K65 world tie-ins | amended: a water instance's set becomes a Reliquary (K79) after v1.0; the relic theme carries the vista and the light | gdd |
| K67 wire | amended: one HELLO and one VISIT change; GIFT ≤ 1 per 2 min per partner, not 3 a day; absorbs K87 and K212 | gdd (D35, D9) |
| K69 real-time targets | amended: roughly 1.5-3 months (`owner-forks.md#decided-session-length-2026-12-01`) | gdd (D54) |
| K70 seeded catches | R1 migration 4 → 5 after W1 | gdd |
| K73 apparitions | amended: a likeness's visiting state | depths-and-shores |
| K74 boss acts | amended: Ward cut | depths-and-shores |
| K75 homecoming | amended: arrival motion at most 1.5 s plus a row-18 toast | depths-and-shores |
| K77 Depths stars | amended: fishing stars only; no K12 | depths-and-shores (D27) |
| K78 Hall of Depths | retired: folds into the page | — |
| K81 the Wake | retired | — |
| K82 tank-side floors | renamed "Tide's Favor floors" | depths-and-shores |
| K84 sightings | renamed "sightings log" | depths-and-shores |
| K85 Depths Feats | superseded by K201, K203 | feats |
| K86 regalia ladder | retired | — |
| K87 social payloads | superseded by K67 (payloads) and K209 (the crest) | gdd, feats |
| K88 the Shore | amended: K36 applied to one more chamber | depths-and-shores |
| K89 tides | amended: the 60 s flows are ambient scene states, outside the 1.5 s rule (ui-style.md §6, Other rules: `owner-forks.md#decided-ui-style-amendments-2026-12-07`) | depths-and-shores (D40) |
| K90 settler call | amended: settlers are Shore rows of K30 | depths-and-shores |
| K92 murloc village | retired: one decor set | — |
| K93 later habitats | retired: a template only | — |
| K101 curve | rounding fixed (F-41) | keepers-path |
| K103 Feat values | superseded by K201, K203 | feats |
| K104 Wayfarer bank | amended: "nothing earnable only once in play is lost" (D11); its tooltip line, trip clause and login clause also show reflection (D8); the dish leaves its allowance sources (D9) | keepers-path (D8, D9, D11) |
| K105 adjacent allowances | amended: the dish's XP row goes; recurring ceiling 900 a week, and 1,260 once R9 adds raid bosses (P30) | keepers-path (D9) |
| K106 every level | amended: 10 × L at every level, 12,740 in all | keepers-path (D10) |
| K107 milestone choices | amended: each offer comes from a shipped system; R2's migration draws the offers for milestones reached before R2 | keepers-path |
| K109 former Tidemark rewards | amended: the croaker at level 14 only | keepers-path (`owner-forks.md#decided-power-from-levels-2026-12-07`) |
| K112 trip summary XP line | renamed: "the banked share" | keepers-path (D8) |
| K114 Keeper's Bounty | retired (`brief.md#decided-lean-ups-2026-12-01`) | — |
| K115 Glimmer check | amended: the 90 h guard | keepers-path (D54) |
| K202 the list | amended: 155 entries (123 scoring feats, 21 chapter feats, 11 Feats of Strength) and 1,730 points | feats (D26, D27, D31, D33) |
| K203 Feat XP | amended: credit from before install banks in every category | feats (D11) |
| K204 credit before install | amended: the one rule; absorbs KP's and DS's scans | feats (D11) |
| K205 ladder | amended: 19 point milestones, retuned to v1.0 content | feats (`owner-forks.md#decided-power-from-levels-2026-12-07`) |
| K206 power rungs | retired (`owner-forks.md#decided-power-from-levels-2026-12-07`) | — |
| K207 point milestone targets | amended: five invariants; the two power items go | feats (`owner-forks.md#decided-power-from-levels-2026-12-07`) |
| K208 Heritage Reef | amended: display decor; absorbs K312 as its night glow | feats (D19, D20) |
| K209 metas | amended: emblems feed the one crest | feats (D22) |
| K211 toasts | amended: 10+ points | feats (D32) |
| K212 social payloads | superseded by K67 | gdd |
| K301 idle state | amended: no exception for the Nursery, whose clocks retire (K310); the AFK choice, a presence rule and a fallback that only pauses (`owner-forks.md#decided-afk-choice-2026-12-07`) | idle (D47, D45) |
| K302 the watch's two doors | amended: the Watch view needs no rest area, and opens on the AFK flag under Keep watch | idle (D45) |
| K303 bell | amended: unrung bells carry over one week | idle (D48) |
| K305 reflection | amended: cites K203 | idle |
| K306 night visitors | amended: night rows of K30; the roster per D51 | idle |
| K307 tonight's dish | retired | — |
| K309 courtship reveals | amended: unused reveals carry over one week, so at most 6 come in one week | idle (D48) |
| K310 Nursery's clocks | retired | — |
| K311 shadow | amended: at most 3 a server week | idle (D49) |
| K312 Moonlit Bloom | retired: folded into K208 | — |
| K315 Night Watch Feats | retired: listed in feats §3.9 | — |
| gdd:133 played clock | amended: K301 (`owner-forks.md#decided-afk-choice-2026-12-07`) | gdd |

### 4.2 Probes

One numbering, P1-P51. P1-P32 keep their numbers; P19 is retired and never reused. The Shore pitch's own P23-P33
(`docs/design/depths/expansions.md:477-487`) are superseded, and no design doc gates on them.

| P | Change | Needed by |
|---|---|---|
| P5 | runs with P25 on the bench tint panel, from one list of every visual kit any doc names (247439, 6375, 276992, 248020, 4149 added). Sound kit 8437 goes to the P21 and P43 sound panel | R4 |
| P13 | narrowed: confirm at build 71139 the reputation read, `UPDATE_FACTION` → `C_Reputation.GetFactionDataByID` (instance-signals.md:174,176). Its encounter half is P26. The aim is the full reputation feature with P13 passing; fork 11 A's labelled wait ships only if it truly fails (`owner-forks.md#decided-round2-confirmed-2026-12-07`) | R7 |
| P18 | narrowed: recheck instance detection at 71139; research found it solved for 70862 (instance-signals.md:7). Also reads map 369 on the Deeprun Tram (feats AZ12) | R1 |
| P19 | **retired**: ui-style bans the pulse (D60) | — |
| P24 | adds every (display, animation) pair §2-§3 of depths-and-shores use: the murloc throws 107-112, the turtle liveries kept, Sleep 100 on 2835 and 13589, ShipMoving on 200045 (F-59) | R9, R11-R12 |
| P25 | adds kits 276992, 248020 and 4149; runs with P5 | R9 |
| P26 | the one dungeon run; it also confirms the clear signal that K65's plain relic sets need | R7, R9 |
| P27 | login reads; adds statistic 1518 (feats FS10) | R7 (credit for earlier clears), R9 |
| P28 | an open-world rare | R9 |
| P29 | narrowed: `IsTitleKnown(37)` only, for FS1's credit; the pet journal is not read (D43) | R2 |
| P30 | a raid's payload; also covers keepers-path's raid-boss row | R9 |
| P31 | a Shore stage on the mixed-body bench | R11 |
| P32 | the owner views displays 129945 and 143898 in `/aquarium models` and reports which is the live Primeval Elemental (no screenshot for Claude: D61); Min'loth's display by a target read | R9 |
| P33 | AFK flag: do `UnitIsAFK("player")` and `PLAYER_FLAGS_CHANGED` fire on auto-AFK and `/afk`, and clear on movement, chat and a Fishing cast? Is the read secret, and does `IsChatAFK()` agree? (idle §4.4) | W1 (R1 reuses it) |
| P34 | AFK logout: does Forever log out an AFK character in an inn, a city and the open, and when? | W1 (records); W2 (bell size) |
| P35 | Watch view: can the tank fill the screen over the world while AFK, without the keyboard, open from the AFK flag with no click, and stay below Blizzard's dialogs? | W1 |
| P36 | export round trip: does the AAQ 1 line written at logout decode on the PC? | DC1 |
| P37 | watch log: does `AzerothAquarium_Watch/WatchLog.lua` load after a restart, and after an edit and `/reload`? | R10 (the screensaver door) |
| P38 | second-screen span: Windowed span, WorldFrame re-anchor in and out of combat, FPS A/B/C, combat clicks, relog (desktop-companion §5) | the span probe |
| P39 | `CreateWindow`: does `/etrace` open its own OS window? (desktop-companion §2.1) | the span probe |
| P40-P51 | ui-style.md §9's probes 1-12, in order: templates, atlases, files, sounds, combat, tooltip bar, Blizzard helpers, settings, minimap and compartment, scene layering, scale and colour-blind, bronze. ui-style keeps its own numbers, and its text changed only by Q7's amendments (`owner-forks.md#decided-ui-style-amendments-2026-12-07`) | per ui-style §8 |

Shared runs: P5 with P25; P21 with P43. desktop-companion's file-event trace is an exit check, not a probe. Its
chat-log flush check (route F, "Probe only": desktop-companion.md:191) gets no number, because route F is rejected (dc.6).

### 4.3 Schema

The rule: one account bump per rung that changes saved state, numbered at merge in build order, each with a migration
and a test (AGENTS.md). A doc names only the next number; later docs say "this rung's schema bump".

| Stream | Version | Content | Status |
|---|---|---|---|
| Account `AzerothAquariumDB` | 1 | capture | shipped |
| | 2 | `capture.windows`, `capture.errors` | shipped (`AzerothAquarium/Core/SavedData.lua`) |
| | 3 | the capture probe's verdict and slot fields | shipped (`f4f77b0`) |
| | 4 | W1: `settings.afk`, `settings.sound`, `export.seq`, `capture.afk` (asap-plan.md §2.8) | shipped in the test build |
| | 5 | R1's persistent tank: the parts of gdd §9's sketch that R1 writes, among them `rested` and the Codex's species and pages, without `tidemarks`, talents or `settings.render`; every other part arrives with its rung's bump below. Migration 4 → 5 seeds K70 from `capture.catches` | |
| | 6 and on | in build order: R2 (keeper bank, offers, talents, title; `feats` in feats §10's shape; orders; companions; Finds, coins and trophies), W2 (`watch`), R3 (social cache), R5 (Nursery and pedigree), R6 (chambers, decor, visitors), R10 (the night roster's fields and the watch log's claim), R7 (postcards and relics), R8 (Paragons), R9 (`depths`), R11 (the Shore) | |
| Character `AzerothAquariumCharDB` | 2 | `ui.renderMode`, `ui.modelCap` | shipped |
| | 3 | skills, `lastZone`, `loggedOutResting`, at the first rung that writes them (R2's resting, or R1 if it caches the Fishing skill) | |
| Export line `AzerothAquariumExport` | AAQ 1 | asap-plan.md Appendix B | W1 writes it, DC1 reads it |
| | AAQ 2 | idle's watch block | R10's screensaver door |
| Watch log (companion-owned) | v 1 | rows `{seq, from, to, ch}` | R10 |
| `Data/Feats.lua` list | `feats.v` 1 | re-derives points when the list changes | R2 |

`tidemarks` never shipped, and neither did keepers-path's flat `feats`, so feats §10's migration from them is deleted.
A level-curve switch after R1 keeps every earned level and ships with a migration and a test (D7).

### 4.4 Release ladder

| Rung | Name | Holds |
|---|---|---|
| R0 | Evidence | exists |
| W1 | Lantern (side rung) | display-only Keep watch, the AAQ 1 export line, the tank window's chrome (ui-style M1-M3, M7); account schema 4 (asap-plan.md §2) |
| DC1 | Spyglass (side rung) | the Windows companion: viewer, tray, status panel, `.scr` screensaver; an unsigned beta prerelease (asap-plan.md §3) |
| R1 | Living Barrel | GDD R1 as rewritten in gdd.94: K101 levels 1-10 with their 10 × L purses, Tide's Favor on hover, no pulse, a Buy button; K301's AFK pause behind P33; account schema 5; reuses W1's `Sim/Away` and export line |
| R2 | Keeper's Path (was "Keeper's Ledger") | GDD R2 with Feats in place of Tidemarks; keepers-path's talents, milestone choices, tracker and bank (retroactive credit only); the Feat list and point milestones; Lunker card rings in 2D |
| W2 | Night Watch (side rung) | `Sim/Idle`: bells, reflection, dreams, shadows, the Night Log and login line |
| R3 | Guild Waters | GDD R3, plus the P20 commtest extension |
| R4 | Bodies | GDD R4, plus the mixed-body bench and the light-and-fog stage; 3D card rings |
| R5 | Bloodlines | GDD R5 |
| R6 | Ecosystem | GDD R6, plus chamber deeds (K108); P6's fileID test, P7's texture panel and P21's sound panel |
| R7 | Azeroth Feeds, completing v1.0 | GDD R7, plus adjacent Keeper XP into the bank; VISIT with the Feats comparison; Legend card rings; dungeon relics as plain K65 sets (`owner-forks.md#decided-depths-after-v1-2026-12-07`) |
| v1.0 | R1-R7 | `brief.md#decided-gdd-plan-2026-12-01` |
| R8 | Paragons and Seasons | GDD R8, without the Paragon centrepieces |
| R9 | The Depths | depths-and-shores' core and fishing half, right after v1.0 (`owner-forks.md#decided-depths-after-v1-2026-12-07`) |
| R10 | Night Watch II | the night roster and mementos, Night Notes and behaviours, courtship reveals, the sky; then the screensaver door with the watch log (AAQ 2's watch block, `WatchLog.lua`, the claim and clamps: P37), which comes with R10 by Q4's default; once R6 has landed |
| R11-R12 | The Shore I and II | depths-and-shores' old R9 and R10 |
| side track | the companion | DC1 now; the span probe on a free evening; the second screen after R1, if it passes; DC2 after DC1; the watch log with R10; desktop 3D after the owner opts in to Art-3, or with original 3D (`owner-forks.md#decided-asap-companion-2026-12-07`) |

**Renumbering, per doc.** gdd: R0-R8 stay. feats: "R8" (Paragons) stays; the Depths rows wait for R9. depths-and-shores:
its R2 and R4 lines stay; its R6, R7 and R8 additions become R9; its R9 and R10 become R11 and R12; its R11-R15 go (D41).
idle-progression: its R8 becomes R10. desktop-companion: "R8 or later" becomes R10. asap-plan: W1, W2, DC1 and DC2 are
side rungs, not R numbers (not D numbers either, which name this file's decisions); R10 keeps its number for Night Watch
II and the watch log.

### 4.5 Renaming list

| Old | New | Where | Why |
|---|---|---|---|
| "pillar" for gdd §2's six | "design rule" | gdd §2; "Pillar 1" in depths-and-shores (5) and keepers-path (1) | D1 |
| `Data/Costs.lua` | `Data/Constants.lua` | gdd (4), depths-and-shores (1) | the file that exists |
| "Milestone ladder" (gdd §14) | "Release ladder" | gdd §14 | frees "milestone" |
| "Milestone placement" | "Release placement" | depths-and-shores §7, idle §8 | the same |
| Feats' "milestone ladder", "rung n" | "point milestones", "point milestone n" | feats throughout; K205, K206, K208 | "rung" stays with releases |
| the "Milestones" view | the "Point milestones" view | feats §8 | the same |
| Tidemarks, Tidemark deeds, deed track | Feats | gdd, keepers-path, feats, depths-and-shores | D4 |
| `Sim/Tidemarks` | `Sim/Feats` | gdd §10 | D4 |
| `Adapters/Deeds` | `Adapters/Credit` | feats §10 (and gdd §10 if a Deeds adapter appears) | "deed" means chamber deeds only |
| R2 "Keeper's Ledger" | R2 "Keeper's Path" | gdd:889, ds:573 | matches the window |
| Wild Ledger, restock ledger | restock log | gdd (3), depths-and-shores (1) | one thing, two names |
| `Core/Ledger`, `ledgers`; K44 "Ledger caps" | `Core/Log`, `logs`; "Log caps" | gdd §9, §10, K44 | "ledger" means the login ledger only |
| sighting ledger | sightings log | depths-and-shores K84 | the same |
| watch ledger, `Ledger.lua`, `AzerothAquariumWatchLedger` | watch log, `WatchLog.lua`, `AzerothAquariumWatchLog` | idle §4, desktop-companion §5 | the same |
| Ledger School | the Restock School | feats point milestone 13 | the same |
| "showcase chamber" (VISIT) | "shared chamber" | gdd §6.10, depths-and-shores §2.8, feats GW1, GW6, §9 | "showcase fish" is the owner's term (`owner-forks.md#decided-look-fallback-2026-12-01`) |
| the Tidal Court as "the showcase" | "the trophy chamber" | gdd §6.8 | the same |
| Feats' showcase pins, `show` | featured feats, `featured` | feats §9, §10 | apart from tracker pins |
| DS "social showcase" | "the social side" | depths-and-shores §2.8 | the same |
| the talent "Showcase" | "Trophy Hall" | keepers-path §4.2 | the same |
| "Depths chapter of the Codex" | "the Depths world" | depths-and-shores | "chapter" means a zero-point Feats category |
| "the court" (instance visitors) | relic visitors | depths-and-shores §2.1, §5 | "Court" is a chamber |
| "★★★ Crowned"; "raid crowns"; "The Onyxia crown" | "★★★ Legend"; "raid emblems"; "The Onyxia emblem" | depths-and-shores, feats DP8 | D62 |
| the category "Specimens" | "Rarities" | feats §3.3 | D62 |
| Trade, Lore (talent trees) | Angling, Aquascaping | gdd K56, §6.6 | D12 |
| the Guild Waters "Aquarists" tab | "Guildmates" | gdd §6.10, feats §9 | "Aquarist" is a title |
| Moonlit Bloom | the Reef's night glow | idle, desktop-companion | D20 |
| desktop-companion phases S0, S1, C1, C2, C3, C4 | the span probe, the second screen, the viewer, the screensaver, desktop 3D, the watch log | desktop-companion, idle §8 | DS uses C1-C36 for pitch items |
| desktop-companion §4's art routes A, B, C | Art-1 (our own art), Art-2 (Blizzard's API media), Art-3 (reading your install) | desktop-companion §4, §5, §6, §7 and its forks; `forks-round-3.md` | route letters mean only §3.1's live routes, which keep A-G (dc.6) |
| "desktop-verified", "headless in WSL" | "client-verified (the owner's report)", "stub-verified" | desktop-companion §5 | AGENTS.md's two tiers |
| Feats' purist alias "P" | "PUR" | feats, and every "P:n" cite | "P" is a probe |
| account schema "2" for R1; character "2" in gdd §9 | account schema 5 (migration 4 → 5; W1 takes 4); character schema 3 | gdd | §4.3 |
| idle's named probes | P33-P37 | idle §4.4 | §4.2 |

**Aliases.** "CA", "C", "J", "ST" and "SK" each mean different files in different docs. Every doc's alias table gains the
line "Aliases are local to this doc." No alias is renamed.

## 5. The findings ledger

Every audit finding, by id, with its resolution. **Dn** means a fix by that record (it names the docs; §6 holds the
edits). **fix** names edits directly. **Qn** is a §7 question; round 3 answered all nine (§1). **settled** means an
owner anchor decides it, and a fix follows. **keep** means no change. **rejected** gives the evidence.

### 5.1 Pillars audit

PIL-1 D1 · PIL-2 D2 · PIL-3 D4, settled · PIL-4 D5, settled · PIL-5 D30 · PIL-6 D31 · PIL-7 D11 · PIL-8 D8 · PIL-9 D9:
the allowances stay; the cut is rejected (an unused allowance takes nothing earned, and without them one recurring
source could fill the bank alone) · PIL-10 D6, settled · PIL-11 D25, settled · PIL-12 D16 · PIL-13 D3 · PIL-14 D3 ·
PIL-15 D19 · PIL-16 D28 and D15, settled · PIL-17 D34 · PIL-18 D20 · PIL-19 D21 · PIL-20 D22 · PIL-21 D35 · PIL-22 §4.5
· PIL-23 D12 · PIL-24 D13 · PIL-25 §4.3 · PIL-26 D36 · PIL-27 D27 · PIL-28 D27 · PIL-29 D37 · PIL-30 D18 · PIL-31 D17 ·
PIL-32 D38 · PIL-33 D39 · PIL-34 D40 · PIL-35 D41 · PIL-36 D46 · PIL-37 D47 · PIL-38 D48 · PIL-39 D49 · PIL-40 D45,
settled · PIL-41 D29 · PIL-42 D50 · PIL-43 D23 · PIL-44 D26 · PIL-45 D9 · PIL-46 Q5, settled · PIL-47 D33 · PIL-48 D32 ·
PIL-49 D24: the aura fold is taken; the Shoaling cut is rejected (D24) · PIL-50 D10 · PIL-51 D33 · PIL-52 D23 · PIL-53
D55 · PIL-54 keep · PIL-55 keep · PIL-56 keep · PIL-57 keep · PIL-58 keep · PIL-59 keep · PIL-60 keep · PIL-61 keep ·
PIL-62 D58.

### 5.2 Consistency audit

CON-1 fix gdd.10, gdd.84, gdd.87, ds.33 (§4.5) · CON-2 D2 and §4.1's register · CON-3 fix dc.4 (§4.1) · CON-4 D30 ·
CON-5 D5, settled · CON-6 D5, settled · CON-7 D5, settled · CON-8 D5 and Q9, settled · CON-9 D5, settled; D30 · CON-10
D56, D57 · CON-11 D54, D57 · CON-12 D54, settled · CON-13 D16, D18 · CON-14 fix gdd.86; release is D55 · CON-15 §4.2 ·
CON-16 D60, settled · CON-17 §4.2 (P13, P18); fix gdd.72, gdd.73, gdd.88 · CON-18 D61 · CON-19 §4.2 (P5 with P25) ·
CON-20 §4.5 (feats.1); ui-style's "P1-P9" is Q7, settled · CON-21 D45, settled · CON-22 D7 · CON-23 fix feats.5,
feats.9, feats.14 · CON-24 D22 · CON-25 fix ds.34 (Legend ring at R7), kp.13 (a deed waits for its rung); D35 (FEATS
folds into VISIT) · CON-26 fix ds.3 · CON-27 §4.4 · CON-28 fix dc.3 · CON-29 §7.4 · CON-30 §4.3 (gdd.43, gdd.84, gdd.85)
· CON-31 §4.3 (gdd.84) · CON-32 §4.3, D53 · CON-33 §4.3; fix feats.22 · CON-34 fix gdd.84 · CON-35 fix gdd.58, gdd.84,
ds.23 · CON-36 fix gdd.84 (one `pity` table); D11 (one credit adapter) · CON-37 D34 · CON-38 D53 · CON-39 D35; fix
idle.17 · CON-40 D3 · CON-41 D25, settled · CON-42 D4, §4.5 · CON-43 §4.5 · CON-44 §4.5 · CON-45 §4.5; fix gdd.82, ds.30
· CON-46 §4.5; D16, D38 · CON-47 D38, D14 · CON-48 D12 · CON-49 §4.5 (local aliases; companion phase names; evidence
words: dc.7) · CON-50 D8, D19, D20 · CON-51 D19 · CON-52 D28 · CON-53 D50 · CON-54 D9 · CON-55 D11 · CON-56 D59 · CON-57
D59 · CON-58 D5, settled · CON-59 settled (S4, S5); D50 · CON-60 fix kp.24, kp.25, feats.13, idle.1, idle.19, dc.1; the
ui-style rows are Q7, settled · CON-61 D59.

### 5.3 Findings audit

F-1 §4.3; fix gdd.43, gdd.84, gdd.85, gdd.87, gdd.94; the code's comment already reads schema 4 (`f4f77b0`) · F-2 D58,
D59 · F-3 Q6, settled; fix gdd.76 (9 D applied) · F-4 D54, settled · F-5 D16 · F-6 D26 · F-7 D6, settled · F-8 D3; D5,
settled · F-9 D28, settled · F-10 D9, D48, D49; the ray seer is Q5, settled · F-11 D61; ui-style's probes are Q7,
settled · F-12 settled (S5, S6, S7); idle fork 2 B is closed by the owner's AFK choice (D45) · F-13 fix kp.25, feats.13,
idle.1, idle.19, dc.1; its DS-12 half is rejected (idle-progression.md exists since `32f5aa7`) · F-14 §4.2; fix gdd.89,
idle.15, dc.7 · F-15 D30; D5, settled · F-16 D25, settled · F-17 D60, settled · F-18 D58 (gdd.104) · F-19 fix gdd.44 ·
F-20 fix gdd.42, gdd.46, gdd.50 · F-21 D56 · F-22 fix gdd.80 · F-23 D23 (its ★★ set grant is not taken: CR-5) · F-24 fix
gdd.97 · F-25 fix gdd.72, gdd.73, gdd.88, gdd.100 · F-26 fix gdd.28, gdd.58 · F-27 fix gdd.90; its FE-14 half is
rejected (D28) · F-28 fix gdd.14 · F-29 fix gdd.90 · F-30 fix gdd.7 · F-31 fix gdd.81 · F-32 fix gdd.61, gdd.71, gdd.80;
its Reef and trim halves leave with the Tidemarks text (D4) · F-33 fix gdd.2 · F-34 fix gdd.86 · F-35 fix gdd.83, gdd.94
· F-36 fix gdd.94 · F-37 fix gdd.96, gdd.99, ds.34 · F-38 D55: a default, not a fork, because three audits route it so
and it settles no owner question · F-39 D11: rejected; progress from before install counts only through Feats (one
retroactive path), though live play pays both; kp.6 makes kp:141 true · F-40 D12 (gdd.32) · F-41 fix kp.5, kp.20 · F-42
fix kp.24; ui-style's own lines are Q7, settled · F-43 D19 · F-44 D33 · F-45 D33 · F-46 fix feats.10, feats.14; its
205-point scenario is rejected (Legacy criteria credit only a dungeon's end-boss kill: instance-signals.md:206) · F-47
D5; fix feats.19 · F-48 fix feats.15; D3 (one hammerhead) · F-49 fix feats.15, gdd.99 · F-50 D22 (feats.15) · F-51
rejected: every Bloodlines feat is earnable solo, so power never depends on social play (gdd:610); feats.2 rewords
feats:19 · F-52 Q5, settled · F-53 fix feats.13 · F-54 D33 · F-55 fix feats.18 · F-56 fix ds.12 · F-57 D18 · F-58 D40
(ds.30, gdd.82) · F-59 fix ds.30, ds.35; §4.2 · F-60 fix ds.1 · F-61 D36 · F-62 fix ds.17 · F-63 D39 (ds.16, ds.32) ·
F-64 fix ds.19 · F-65 fix ds.19 · F-66 fix dc.2, dc.3 · F-67 fix dc.5 · F-68 fix dc.11 · F-69 fix dc.7 · F-70 fix dc.11
· F-71 fix dc.6, dc.12 · F-72 fix dc.4 · F-73 fix dc.10 · F-74 D45, settled · F-75 D50, D6 (idle.2, idle.5) · F-76 D47 ·
F-77 D50 · F-78 D51: rejected; visitors and their gifts sit outside pity (round-2 fork 1 A: gdd:984) · F-79 fix idle.17
· F-80 fix idle.4.

### 5.4 Decisions audit

DEC-1 D54, settled · DEC-2 D6, settled · DEC-3 D4, settled · DEC-4 D25, settled · DEC-5 D59 (gdd.79, ds.3) · DEC-6 D61 ·
DEC-7 D28, settled · DEC-8 D40 (ds.30) · DEC-9 fix gdd.76, feats.21; Q6, settled · DEC-10 D60 · DEC-11 D45 and D42,
settled; D7 (K101 in R1 is a tunable number) · DEC-12 settled (S5) · DEC-13 D54 · DEC-14 D45, settled · DEC-15 settled
(S6) · DEC-16 D50 · DEC-17 Q5, settled · DEC-18 D9, D26, D33, D49 · DEC-19 D16, D18 · DEC-20 D3 · DEC-21 D20 · DEC-22
D8, D37 · DEC-23 D14, D36, D38 · DEC-24 Q7, settled · DEC-25 D23: a vetoable default (V12), its counter-argument shown ·
DEC-26 D38; Q7 (the scope line), settled · DEC-27 D50 · DEC-28 D48 · DEC-29 D19 · DEC-30 moot: the dish is cut (D46);
keepers-path's Provision stands · DEC-31 Q7, settled · DEC-32 §4.3 · DEC-33 D59 (gdd.106 sweeps the body lines); the
code track (§6.7) · DEC-34 D55, D54 · DEC-35 D58 · DEC-36 fix kp.23 · DEC-37 fix kp.2, kp.9 · DEC-38 fix kp.13 · DEC-39
D5, settled; fix kp.22 · DEC-40 fix kp.3, kp.8 · DEC-41 fix ds.3 · DEC-42 fix ds.3 · DEC-43 fix ds.2 · DEC-44 fix dc.9 ·
DEC-45 D1 · DEC-46 fix gdd.57.

### 5.5 Forks audit

FRK-1 D45, settled · FRK-2 D5, settled · FRK-3 D42, settled · FRK-4 D52, settled · FRK-5 Q8, settled · FRK-6 Q9, settled
· FRK-7 D54, settled · FRK-8 D16 · FRK-9 D56 · FRK-10 D55 · FRK-11 D13 (V26) · FRK-12 V27 · FRK-13 D6, settled · FRK-14
D15 · FRK-15 D7 (V25) · FRK-16 D8, D50; V57 · FRK-17 V28 · FRK-18 D36 · FRK-19 V31 · FRK-20 V32; S7 · FRK-21 V33 ·
FRK-22 D37: taken over the audit's A, by the lean rule · FRK-23 D44 · FRK-24 D43 · FRK-25 D41, taken over the audit's A;
V37; keepers-path fork 7 C parked (D6) · FRK-26 D30 · FRK-27 D30 · FRK-28 D5, settled (19 point milestones) · FRK-29 V47
· FRK-30 V48 · FRK-31 D50; V46, V49 · FRK-32 D47 · FRK-33 D51 · FRK-34 D48, taken over the audit's A; D49; D9 · FRK-35
Q6, settled · FRK-36 Q6, settled; D26 · FRK-37 Q6, settled · FRK-38 Q6, settled · FRK-39 Q6, settled · FRK-40 D61 ·
FRK-41 D11 · FRK-42 D58. Its §5 notes: trade dress D62; the Shore's Focus 3D D40; the orca's memento D51 (the orca
leaves the roster; no memento pity); stale lines F-13's fixes.

### 5.6 Source findings, by their original names

**GDD known issues** (gdd:944-969; the full text is in the findings audit). KI-1 fix gdd.44 · KI-2 fix gdd.42, gdd.46,
gdd.50 · KI-3 D56 · KI-4 fix gdd.80 · KI-5 D23 · KI-6 fix gdd.97 · KI-7 fix gdd.72, gdd.73, gdd.100; Q6 (11 A), settled
· KI-8 D59 · KI-9 fix gdd.28, gdd.58 · KI-10 fix gdd.90; K58 is superseded (D4) · KI-11 rejected as moot:
`owner-forks.md#decided-food-pantry-2026-12-01` keeps "The addon never consumes, moves or deletes real items" · KI-12
fix gdd.14 · KI-13 fix gdd.90 · KI-14 fix gdd.7 · KI-15 fix gdd.81 · KI-16 fix gdd.61, gdd.71, gdd.80 · KI-17 fix gdd.2
· KI-18 fix gdd.86 · KI-19 D16 · KI-20 D23 · KI-21 fix gdd.83, gdd.94 · KI-22 fix gdd.94 · KI-23 fix gdd.96, gdd.99 ·
KI-24 D26 · KI-25 already fixed in K12; D28 covers Feats · KI-26 fix gdd.76; Q6 (9 D), settled.

**GDD round-2 forks** (gdd:971-1043): answered in `owner-forks.md`; D58 and Q6, settled.

**Keeper's Path checker** (commit `bc238f7`). KP-1 progress before install D11 · KP-2 the post-cap Bounty D6, settled ·
KP-3 the talent table's K-code D12 (gdd.32) · KP-4 weekly allowances lapse D9 · KP-5 fork 6 B's seasonal power S5 · KP-6
rounding and stale citations fix kp.5, kp.20, kp.24.

**Pacing questions** (commit `b10f064`). PQ-1 no K-row gives a visitor XP rate: D16 · PQ-2 the C = 30 steward: D56 · PQ-3
does "1.5-3 months" replace K69's "2-3 months"? Yes, settled (D54) · PQ-4 is releasing Reserve fish the steady state? No
(D55).

**Depths checker.** DS-1 fix ds.12 · DS-2 D18 · DS-3 D61 · DS-4 D40 · DS-5 fix ds.30, ds.35 · DS-6 fix ds.1 · DS-7 D36 ·
DS-8 fix ds.17 · DS-9 D39 · DS-10 fix ds.19 · DS-11 fix ds.19 · DS-12 rejected: idle-progression.md exists.

**Feats checker.** FE-1 D19 · FE-2 D33 · FE-3 D26 · FE-4 D26 · FE-5 D33 · FE-6 fix feats.10, feats.14 · FE-7 D5, D19 ·
FE-8 fix feats.19 · FE-9 fix feats.15 · FE-10 fix feats.15, gdd.99 · FE-11 D22 · FE-12 D28 · FE-13 rejected (F-51) ·
FE-14 rejected: tournament fish are not seasonal (gdd K6) · FE-15 Q5, settled · FE-16 fix feats.13 · FE-17 D33 · FE-18
fix feats.18.

**Desktop checker.** DC-1 fix dc.2, dc.3 · DC-2 fix dc.5 · DC-3 fix dc.5 · DC-4 fix dc.11 · DC-5 fix dc.7 · DC-6 fix
dc.11 · DC-o1 fix dc.6, dc.12 · DC-o2 fix dc.12 · DC-o3 fix dc.4 · DC-n1 fix dc.10.

**Idle checker.** ID-1 D45, settled · ID-2 D50 · ID-3 D47 · ID-4 D48 · ID-5 D49 · ID-6 D50 · ID-7 D51 · ID-8 fix idle.17
· ID-9 fix idle.4 · ID-10 D3, D51 · ID-a1 fix idle.1.

### 5.7 What this pass rejects or overrides

- DS-12 and the DS-12 half of F-13: idle-progression.md exists (commit `32f5aa7`).
- KI-11: moot, because the food-pantry decision keeps the "never consumes real items" clause.
- FE-14: tournament fish are not seasonal (gdd K6), so CO9 scores.
- FE-13 and F-51's leak: every Bloodlines feat is earnable solo (gdd:610).
- FE-6's 205-point scenario: Legacy criteria credit a dungeon's end boss only (instance-signals.md:206).
- F-39's bank credit for standings and Fishing points held at install: progress from before install counts only
  through Feats, one retroactive path by the lean rule. Live play pays both, so the cost is a smaller veteran lump, shown
  on V19 (D11).
- F-23's ★★ theme-set grant: a zone's postcard already grants its theme set (K65), so ★★ keeps its own piece (D23).
- The pillars audit's halibut exception (audit-pillars.md:272): the role order stands, so the Spinefin Halibut keeps the
  mana ray and the ray seer re-picks (D3). Moving a fish with a fitting model to an icon would narrow
  `owner-forks.md#decided-fish-look-2026-12-01` ("the icon is the fallback where no model fits").
- The pillars audit's gold plaque for an Extravaganza win (its map row B100 kept it beside FS1): FS1 alone recognises the
  win (D39).
- PIL-9's cut of the weekly allowances (D9) and PIL-49's cut of Shoaling's bonus (D24).
- PIL-19's cut of CX19's Codex cover: both covers stay, as two presets of one cover slot (D21), so CX19 keeps its keepsake.
- PIL-12's cut of the hammerhead milestone: it stays, with F-48's first visit, and the night hammerhead yields instead (D3).
- The forks audit's defaults for DS fork 6 A, DS fork 8 A and idle fork 5 A: the lean rule prefers the cut or the
  carry-over (D37, D41, D48).
- DEC-18's and FRK-36's reworded CX18: the lean rule prefers F-6's cut, because no wording keeps CX18 both earnable and
  apart from CX11 [I] (D26).
- F-38 as an owner fork: it is a default (D55).
- F-78 and its memento pity: round-2 fork 1 A put visitors and their gifts outside pity (gdd:984), a memento stays
  guaranteed by the visitor's 3rd visit (K306), and no finding needs the extra rule (D51).

### 5.8 The critic's review of this plan

A write-nothing critic checked this plan against the five audits and returned 19 items (CR-1 … CR-19). Each was re-read
at the cited lines before it was applied.

CR-1 gdd.106, which also sweeps the "fork 9 A" lines, the Seasons row (gdd.59) and the "activity XP cap" lines; picky
eaters stay DEFAULT, on the food-pantry basis · CR-2 §2 rows 7, 36, 48, 51-53, 55, 73, 79-80, 83 and gdd.6; the awakening
folds into the likenesses row (50) instead of a new row · CR-3 D44, V35 · CR-4 D39, V40, gdd.37, gdd.59, gdd.69, kp.7;
gdd §6.8's "Extravaganza plaque" is read as a tournament-fish plaque (gdd.62) · CR-5 D23, gdd.15, gdd.62, §4.1, applied as
"★★ pays the page's own piece, never a set piece", so Elwynn's beat (gdd.80) and ds:293's mutation site stand · CR-6 D3,
V2, gdd.63, gdd.81, gdd.99, §6.7 · CR-7 D3, gdd.64, gdd.99, ds.11, ds.32, §6.7; the re-check found two more cases of the
same kind, sea turtle 7114 (ds.25) and the five rares that lend liveries (ds.12, D16, D36, ds.5, ds.37, V5) · CR-8 kp.4,
kp.15 · CR-9 feats.14, feats.15, feats.19, idle.18, ds.2, ds.16, ds.25 · CR-10 D11, V19, kp.6, §5.3, §5.7: the rejection
stays, with a true reason · CR-11 §1 · CR-12 D55, kp.21 · CR-13 D9, V13, kp.8, kp.20, idle.3: the leaner option (the dish's XP row goes) ·
CR-14 §4.3, §4.4, gdd.84: the "drop" branch; schema 4 now names "the parts R1 writes", so companions and Finds move to
R2's bump · CR-15 Q9, D62 · CR-16 D51, V4, idle.7, idle.9, idle.18, §4.1 · CR-17 feats.15, which also notes the 480 → 610
gap · CR-18 D27, ds.16, ds.33 · CR-19 §4.2 and dc.6 (route F is rejected), V12, D9, feats.12 (WT1-WT9), dc.12, gdd.86
(an upper-bound byte figure, not the critic's 22 KB).

## 6. Per-doc edit lists

**Applied before round 3; kept as history.** Six editors applied §6.1-§6.6 before the owner answered, so do not re-apply
them: the docs now hold the current text. The owner's answers (§1) replace every interim and "(round 3, Qn)" tag below,
and rule 4 no longer applies. §6.7's code track and data tasks are still open; the code track predates round 3, whose
K-code changes are the §4.1 register's rows that cite a 2026-12-07 anchor. No `Decided:` trailer may point at §6.

### 6.0 Rules for every editor

1. Work only in your doc. Never edit another design doc, `ui-style.md`, a pitch, the README or code; §6.7 lists those.
2. Anchor each edit by its section and the quoted phrase. Line numbers are at `f53d9cc` and drift as you edit.
3. Apply §4.5's renaming list everywhere in your doc: grep for each old term before you finish.
4. **Superseded 2026-12-07** (the owner's answers, §1, replace it). Where a line hung on a round-3 question, editors
   wrote the interim option's text (§7) and added "(round 3, Qn)".
5. Cite an owner decision by its full anchor (`owner-forks.md#decided-…-2026-12-01`), never by line. Everything else
   stays DEFAULT.
6. Add no ID. A re-pick reads "ID TBD from <source>". Keep [V], [L] and [I] tags with the claims they mark.
7. Grow the doc only where an edit says so. A pointer reads "→ <doc> §n (Kxxx)".
8. When you change a count or total, fix every line that prints it.
9. Every doc's alias table gains the line "Aliases are local to this doc."
10. Every doc's "no dailies" claim uses D9's sentence.

### 6.1 gdd.md (the spine)

**Front matter, §0-§4**
- **gdd.1** How to read, "Basis tags": replace the sentence that begins "**Claude's DEFAULTs 1-4 (unconfirmed)**" with
  "Round-2 answers are owner decisions, cited by their anchors in `owner-forks.md`. Five round-2 items stay DEFAULT: 3 E,
  3 G, 8 A, 9 D and 11 A (round 3, Q6)."
- **gdd.2** How to read: in "Numbers", after "defined once as K-codes in the §5 K-table", add "; each addendum keeps its own
  block (§5's lead)". In "Feasibility", "probes are numbered P1-P22 in §11" becomes "probes are numbered P1-P51 in §11
  (P19 retired)", and "`REPO/path:N` is a repository file" becomes "`REPO/path:N` is a repository line and `REPO/path` a
  whole file" (F-33). Add a last bullet: "**Consolidation.** `consolidation.md` is the decision ledger for this document and
  its five addenda. Its pillar map gives each system one owning doc."
- **gdd.3** §0 "Two gates": "so both go to the owner as Round 2 fork 5" becomes "in the order the owner chose
  (`owner-forks.md#decided-look-fallback-2026-12-01`)"; "so it goes to the owner as Round 2 fork 9" becomes "so the owner
  chose a labelled fallback (`owner-forks.md#decided-social-fallback-2026-12-01`)".
- **gdd.4** §0 "Pacing results": "Journeyman Keeper at 4.2 / 2.8 / 2.1 h" gains "(K27, as published; K101's levels:
  keepers-path.md §2)". Replace the last sentence, "They meet the real-time targets (K69) except one: …", with "They meet
  K69's targets, including every one-time sink in roughly 1.5-3 months at 2 h a day
  (`owner-forks.md#decided-session-length-2026-12-01`)."
- **gdd.5** §1.2 objections table: "and the Tidemarks deed track (§6.2, §6.6, §6.7)" becomes "and Feats (feats.md)";
  "non-fishing Keeper XP is capped (K38)" becomes "non-fishing Keeper XP waits in the Wayfarer bank, paid beside catch XP
  (K104: keepers-path.md)"; "both go to the owner as Round 2 fork 5 (§7)" becomes "in the order the owner chose
  (`owner-forks.md#decided-look-fallback-2026-12-01`)". §1.3 grafts table: graft 1 "Its restocking is Round 2 fork 10" →
  "Its restocking is decided (`owner-forks.md#decided-keep-rule-2026-12-01`)"; graft 2 "visible pity counters" → "pity
  shown on hover (`brief.md#decided-lean-ups-2026-12-01`)"; graft 4 "DEFAULT 1 for genetics" →
  "`owner-forks.md#decided-ground-rules-2026-12-01` for genetics"; graft 5's Graft cell gains "(folded into Feats:
  `brief.md#decided-lean-ups-2026-12-01`; feats.md)"; graft 10 "so they go to the owner as Round 2 fork 5 instead of shipping
  silently" → "and the owner chose them (`owner-forks.md#decided-look-fallback-2026-12-01`)"; graft 12 "so it is Round 2
  fork 3" → "and the owner confirmed it (`owner-forks.md#decided-food-pantry-2026-12-01`)"; graft 13 "Strict DEFAULT 4" →
  "`owner-forks.md#decided-ground-rules-2026-12-01`".
- **gdd.6** §2: heading "Vision and pillars" → "Vision and design rules"; the table's "Pillar" column → "Design rule";
  rule 4's "DEFAULT 1" → "`owner-forks.md#decided-ground-rules-2026-12-01`". After the table, add **§2.1 The four pillars**
  (grow by this much only):

  | Pillar | What it holds | Owning doc |
  |---|---|---|
  | Keeper level | levels 1-50, talents, milestone choices, chamber deeds, the Wayfarer bank; orders (gdd.md §6.6, K29) | keepers-path.md |
  | The tank | the catch pipeline, chambers, residents, care, production, breeding, the hybrid look, companions, visitors, decor, the Lurker; later likenesses, the Shore and the watch | gdd.md §6.1-§6.5, §6.8, §7 (depths-and-shores.md and idle-progression.md for their parts) |
  | The Codex | zone pages, stars, Legends, Lunkers, collections, rumours; later the Depths world | gdd.md §6.7 |
  | Feats | one achievement list, point milestones, titles, the crest | feats.md |

  Then one line: "Glimmer is the only currency. Every other system feeds a pillar. The full map, with one owning doc per
  system, is `consolidation.md` §2 (the four-pillar framing is DEFAULT)."
- **gdd.7** §2 "Passive, always": "never casts, loots, uses, sells, moves or deletes" → "never casts, loots, uses, moves or
  deletes" (F-30).
- **gdd.8** §3: rebuild the table with one row per anchor, 29 in all. Keep the nine rows' "What it fixes" text. Fix their
  "Where" cells: fish-care → "… §6.5. Ownership starts at the Keep rule (`owner-forks.md#decided-keep-rule-2026-12-01`)";
  fish-look → "§7, gated on P3-P5; the fallback order is `owner-forks.md#decided-look-fallback-2026-12-01`"; away → "§6.11.
  Amended by `owner-forks.md#decided-screensaver-idle-2026-12-01`: nothing else runs offline except the bounded watch
  (idle-progression.md). Rested hours are spent only while fishing (`owner-forks.md#decided-rested-spend-2026-12-01`)";
  social → "§6.10, from R3 (P8; visits and gifts also P20); the fallback is
  `owner-forks.md#decided-social-fallback-2026-12-01`"; beyond-fishing → "§6.9, each with its client signal. The pantry's
  rank key is decided (food-pantry); postcards only for zones with water and the rumour and holiday fallbacks stay DEFAULT
  (round 3, Q6)". Replace the last row ("Claude's DEFAULTs 1-4 …") with rows for: `brief.md#` gdd-plan (this document and
  §14's ladder), bench-screenshots (§7's bench; the owner views any other screenshot himself: consolidation D61),
  level-progression (§6.6 → keepers-path.md), blizzlike-ui (§8 → ui-style.md, which wins), lean-progression (every system;
  consolidation.md), lean-ups (Feats replace Tidemarks; pick-1-of-3 at milestone levels; pity on hover), test-latest-build,
  setup, public-repo, release-pipeline, readme-status (process: none here); `owner-forks.md#` ground-rules (§6.2, §6.5,
  §6.7, §12 Q9), food-pantry (§6.3, §6.9), look-fallback (§7), social-fallback (§6.10), session-length (K35, K69),
  orders-cadence (§6.6, K29), rested-spend (K32), keep-rule (§6.1, §6.5), screensaver-idle (§6.3's clock, §6.11;
  idle-progression.md).
- **gdd.9** §4 loops table, "Long term" row: "Keeper ranks, talents and Tidemarks" → "Keeper levels, talents and Feats".

**§5 the K-table**
- **gdd.10** Lead: "They live in `Data/Costs.lua`" → "They live in `Data/Constants.lua`". Add: "Each addendum keeps its own
  block: K71-K100 depths-and-shores, K101-K199 keepers-path, K201-K299 feats, K301-K399 idle-progression, K401-K499
  desktop-companion. A superseded row keeps only a pointer (consolidation.md §4.1)."
- **gdd.11** Clocks, "Played:": after "outside instances (…P18)", add "and, from R1, while idle: the AFK flag on or the Watch
  view up (K301: idle-progression.md; round 3, Q1)".
- **gdd.12** K6: "(DEFAULT 4; Round 2 fork 4)" → "(`owner-forks.md#decided-ground-rules-2026-12-01`)".
- **gdd.13** K7: replace "Epic and better also give +5 % to their chamber-mates; a seasonal fish gives no aura (DEFAULT 4)"
  with "A resident's aura: an Epic or better resident gives +5 % to its chamber-mates, and a Legend +10 % to residents from
  its page in its chamber; a seasonal fish gives none (`owner-forks.md#decided-ground-rules-2026-12-01`)". K40: "with a
  halo, a plaque and a page aura of +10 % to residents from its page in its chamber" → "with a halo and a plaque; its aura
  is K7's"; "(DEFAULT 4)" → "(`owner-forks.md#decided-ground-rules-2026-12-01`)".
- **gdd.14** K11: "(a stand-in for zone bands, since skill-ups per catch are unmeasured: forever-fishing.md:61)" → "(a
  stand-in for zone bands: no research measures the per-catch skill-up rate, and forever-fishing.md:61 says only that
  skill-ups come from caught fish)" (F-28).
- **gdd.15** K12: "per DEFAULT 4" → "per `owner-forks.md#decided-ground-rules-2026-12-01`"; delete "; their Rarity deeds
  (K58) do not count toward power thresholds"; "★★ pays double plus a decor piece" → "★★ pays double plus the page's own
  decor piece, never a piece of a set: each §6.8 set has one source, and a zone's theme set comes from its postcard (K65)"
  (D23).
- **gdd.16** K15: "Tide's Favor (visible pity)" → "Tide's Favor (every bad-luck guarantee, shown on hover only:
  `brief.md#decided-lean-ups-2026-12-01`)". Append: "K17, K22, K40's guarantee, depths-and-shores K82 and idle K304 are
  Tide's Favor too."
- **gdd.17** K26: append "Chambers open by deeds at Keeper levels 10 / 20 / 25 / 30 (K108: keepers-path.md); costs and
  capacities stand."
- **gdd.18** K27: value → "Superseded by K101 (keepers-path.md §6)."
- **gdd.19** K28: append "; Lunkers and skill-ups per K102 (keepers-path.md). First visits are a finite pot: 25 × the
  visitors met (K30)."
- **gdd.20** K30: value → "One table. Each row is a creature display with a source tag (base, relic, holiday, likeness,
  sighting, Feats, night, Shore, Lurker) and an unlock condition. From Keeper 8, a roll every 20 played min for the chamber
  on view; one visitor per chamber at a time, and a roll while none is present brings one, weighted by the rows unlocked.
  A visitor stays 30-60 min, and 1 in 3 leaves a gift (20-100 Glimmer or a decor piece). The base roster is the base rows
  in `Data/Visitors`. Night rows draw only during the watch (idle K306). `tools/pacing.lua` derives visitor Glimmer and XP
  from this row."
- **gdd.21** K32: "The while-fishing trigger narrows `owner-forks.md#decided-away-2026-12-01` and is Round 2 fork 7" →
  "Spent only while fishing (`owner-forks.md#decided-rested-spend-2026-12-01`)".
- **gdd.22** K35: "visitor gifts 30 Glimmer per played h from Keeper 8" → "visitor gifts as `tools/pacing.lua` derives
  them from K30 (D16)".
- **gdd.23** K36: replace the last sentence, "Holiday decor counts toward neither the 80 % nor a set (DEFAULT 4)", with
  "Display decor costs no Comfort and counts toward neither the 80 % nor a set, though each piece is still one actor in
  K34. Display decor is any piece from Feats (milestones, metas, Feats of Strength), the Night Watch, a holiday
  (`owner-forks.md#decided-ground-rules-2026-12-01`) or a social chapter."
- **gdd.24** K38: value → "Superseded by K104 (keepers-path.md §6)."
- **gdd.25** K39: value → "Superseded (round 3, Q2; interim option C): the croaker joins at Keeper level 14 (K109:
  keepers-path.md); the Heritage Reef, "Aquarist" and the top title are Feats point milestones (K205, K208: feats.md); the
  +2 talent points retire (K106)."
- **gdd.26** K42: "the Epic+ aura (K7), the Legend's page aura (K40)" → "a resident's aura (K7)".
- **gdd.27** K44: "Ledger caps" → "Log caps"; "restock ledger 500" → "restock log 500".
- **gdd.28** K45: append "; 12 Paragon targets" (F-26).
- **gdd.29** K52: "Cooking a fish dish: 1 free serving, at most 3 a day" → "Cooking a fish dish: 1 free serving, at most 21
  a server week" (D9).
- **gdd.30** K53: "The rank key is Round 2 fork 3" → "Both keys are decided
  (`owner-forks.md#decided-food-pantry-2026-12-01`)".
- **gdd.31** K55: delete ", plus 2 at 60 Tidemarks (K39)"; append "→ K106 (keepers-path.md)".
- **gdd.32** K56: value → "The table in keepers-path.md §4.2 (Husbandry, Angling, Aquascaping); every value provisional."
- **gdd.33** K57: append "The cap title is Grand Keeper (keepers-path.md §4.5)." Add K108 to "The other level gates are
  in …".
- **gdd.34** K58: value → "Superseded by feats.md §3 (K202)."
- **gdd.35** K59: "Croaker: 25 Tidemarks (K39)" → "Croaker: free at Keeper level 14 (K109; round 3, Q2)"; "(DEFAULT 4)" →
  "(`owner-forks.md#decided-ground-rules-2026-12-01`)"; "reveals one hidden trait a day" gains "(round 3, Q5)"; "doubles
  visitor rolls, wards off the Lurker" → "doubles visitor rolls".
- **gdd.36** K60: "Round 2 fork 10" → "`owner-forks.md#decided-keep-rule-2026-12-01`".
- **gdd.37** K61: "(DEFAULT 4)" → the ground-rules anchor. After "Trophy Wall: +1 % production per mounted plaque, to
  +10 %", add "; fished trophies only (loot, kill and Extravaganza-win recognitions are Feats of Strength: feats.md §6)".
  "Visitors' Log: set
  decor at 5 / 10 / all visitors" gains "(all = the base rows of K30)".
- **gdd.38** K63: append "It is an opt-in row of K30; its weight comes from `tools/pacing.lua`, which counts its purse in
  visitor income. Nothing wards it off: switch it off instead."
- **gdd.39** K64: value → "A rumour names a missing species and its waters or, for a ★★ page whose Legend trail is open,
  that Legend. It holds until caught; at most 3 hold at once; an inn visit brings a new one while fewer than 3 hold.
  Catching a species rumour doubles its new-species reward (K12). No expiry."
- **gdd.40** K65: "(first visit to a zone with water; the water condition is Round 2 fork 3)" → "(first visit to a zone
  with water: DEFAULT, round 3, Q6)". After "dungeon relic set: a theme, 2 decor pieces and a visitor", add "(after v1.0 a
  water instance's set becomes a Reliquary: depths-and-shores K79; round 3, Q3)".
- **gdd.41** K67: append "Payload growth: HELLO about +6 B in all (Feat total and worn title, crest index: R2; Depths
  count: R9); VISIT reply +1 B (Reef stage) and about +48 B (Feats comparison bitfield, total, title, crest, 3 featured
  feats: R7), and about +8 B (placed likeness, Reliquary page: R9). There is no separate FEATS message. This row absorbs
  depths-and-shores K87 and feats K212." "GIFT 3 per partner per day" → "GIFT ≤ 1 per 2 min per partner" (D9).
- **gdd.42** K69: "a first Epic inside the first week" → "an expected first Epic inside the first week" (F-20); "every
  one-time sink in 2-3 months at 2 h a day (120-180 played h)" → "every one-time sink in roughly 1.5-3 months at 2 h a day,
  about 90-180 played h (`owner-forks.md#decided-session-length-2026-12-01`); `tools/pacing.lua` flags any change that takes
  the C = 120 finish under 90 h (K115)".
- **gdd.43** K70: "(migration 1 → 2, §9)" → "(migration 3 → 4, §9)".

**§6.1-§6.5**
- **gdd.44** §6.1 routing, Bloated fish: "(the pairing is inferred: forever-fishing.md:10)" → "(the pairing is inferred:
  forever-fishing.md:246, I)" (F-19).
- **gdd.45** §6.1 Keep rule. Bullet 1: replace "A notable keeper raises one non-modal toast, "Swap in for your weakest?",
  which can be ignored." with "A notable keeper gets its reveal, and its card offers "Swap in?"; a toast carries no buttons
  (ui-style.md row 18)." Bullet 3: replace "Commons get the summary line; Uncommon a small toast; Rare and better a full
  reveal with sound; Lunkers and Legends the long one" with "Commons and Uncommons get the trip-summary line; a new
  species, Rare and better get a toast (ui-style.md row 18) and a Legend the legendary toast; every toast is skippable and
  none is long (`brief.md#decided-lean-progression-2026-12-01`)".
- **gdd.46** §6.2: Basis "pity is DEFAULT 1" → "pity follows `owner-forks.md#decided-ground-rules-2026-12-01`". "**Pity:
  Tide's Favor** (K15; DEFAULT 1). Every counter is on screen." → "**Pity: Tide's Favor** (K15;
  `owner-forks.md#decided-ground-rules-2026-12-01`). Every counter shows on hover (`brief.md#decided-lean-ups-2026-12-01`;
  ui-style.md row 13)." "; Round 2 fork 1 puts that to the owner" → "; the owner's ground rules allow it (fork 1 A)". Roads
  to the top: "expected about 150 home-water catches" → "expected about 143" (F-20).
- **gdd.47** §6.3: Basis "food per DEFAULT 3" → "food per `owner-forks.md#decided-food-pantry-2026-12-01`". "Played time
  only" bullet: after "so a dungeon never makes a fish sulk.", add "It also pauses while idle (K301; round 3, Q1)." "Food"
  bullet: "(DEFAULT 3)" → the food-pantry anchor; "(§6.9; its Keeper-rank key is Round 2 fork 3)" → "(§6.9)". Steward
  bullet: "It typically arrives 31-56 min in (C = 120 to C = 30)" → "K69 wants it inside the first hour at every C;
  `tools/pacing.lua` regenerates its time (consolidation D56)".
- **gdd.48** §6.4 meters table: delete the "**Tidemarks** (deeds)" row. Keeper XP row: "non-fishing activities, capped
  (K38)" → "adjacent activities, banked (K104)". Tide's Favor row: append "; shown on hover only".
- **gdd.49** §6.4: in the XP formula bullet, "with non-fishing XP capped (K38)" → "with adjacent XP paid from the Wayfarer
  bank (K104)". "What the table says": "(K32; Round 2 fork 7)" → "(K32; `owner-forks.md#decided-rested-spend-2026-12-01`)".
- **gdd.50** §6.4 "Time to key goals": add under the heading "Levels on K27, as published; K101's levels:
  keepers-path.md §2. `tools/pacing.lua` regenerates both (consolidation D57)." First Epic row → "3.0 h (6.3 h) | 1.5 h
  (3.1 h) | 1.0 h (2.1 h)" [I] (F-20). Keeper 5 and steward rows: append "(to be regenerated: D56)". First Legend row: "a
  rumour names the page on the next server day's inn visit, 0-2 h: K64, K35" → "a rumour names the Legend at the next inn
  visit (K64)".
- **gdd.51** §6.4 "Real-time targets this tuning is held to (K69)": replace the paragraph with "All of K69's targets hold.
  Every one-time sink lands at 122 / 102 / 92 h at C = 40 / 80 / 120, inside the decided roughly 1.5-3 months (about
  90-180 h at 2 h a day: `owner-forks.md#decided-session-length-2026-12-01`). C = 120 has about 2 h of headroom, so a change
  that adds Glimmer is checked against 90 h on the tool's run (K115: keepers-path.md)."
- **gdd.52** §6.5: Basis "pity is DEFAULT 1" → the ground-rules anchor. "Revealing" bullet: "the ray seer (one a day:
  K59)" gains "(round 3, Q5)", and its end ", or breeding evidence." becomes ", breeding evidence, a courtship reveal in
  the watch (idle-progression.md K309) or a visiting likeness's Reveal act (depths-and-shores.md K74)." Breeding step 2
  "(DEFAULT 1)" → the ground-rules anchor. Step 4 gains "(round 3, Q5: played hours of care)".
- **gdd.53** §6.5 surplus: "Wild Ledger" → "restock log"; "(this design's reading of ownership, not an owner ruling: Round
  2 fork 10)" → "(`owner-forks.md#decided-keep-rule-2026-12-01`)". After "Population stays bounded …", add "Pacing never
  assumes a release: past a full Reserve, the planning player's breeding stays blocked (consolidation D55)."
- **gdd.54** §6.5 "Later (R8)": "12 curated multi-trait targets, each with a title and a growing centrepiece" → "12
  curated multi-trait targets (K45), each paying its own title through feats.md BL10-11 (First Paragon, Paragon Line);
  the Heritage Reef is the one growing centrepiece (feats.md K208)".

**§6.6-§6.9**
- **gdd.55** §6.6: heading → "Progression spine: Keeper levels, Feats, standing, orders, Codex". Replace the "Keeper levels
  and ranks" paragraph's second and later sentences, the unlock-ladder table and the "Talents" paragraph with its table with
  one paragraph: "Levels 1-50, ranks, talents, milestone choices and chamber deeds are keepers-path.md (K101-K115), which
  amends this section (`brief.md#decided-level-progression-2026-12-01`). Its §4.1 lists every level's reward."
- **gdd.56** §6.6: replace the "**Tidemarks: the deed track**" paragraph, both Tidemark tables and the "Power rewards count
  only …" paragraph with "**Feats.** Tidemarks fold into Feats (`brief.md#decided-lean-ups-2026-12-01`): one WoW-style
  achievement list with titles, its point milestones and the Heritage Reef. feats.md owns them (K201-K213)."
- **gdd.57** §6.6 "Standing": "(§6.9; needs client probe P13)" → "(§6.9; the read is researched: instance-signals.md:174,176;
  P13 confirms it at 71139)". "Orders": "so a twice-a-week player loses nothing" → "so a player who returns within three
  days loses nothing (`owner-forks.md#decided-orders-cadence-2026-12-01`)" (DEC-46).
- **gdd.58** §6.7: Basis "Seasons per DEFAULT 4" → "Seasons per `owner-forks.md#decided-ground-rules-2026-12-01`"; its
  postcard clause, if it names Round 2 fork 3 → "(DEFAULT: round 3, Q6)". "About 45 zone pages (provisional), keyed by
  uiMapID" → "About 45 zone pages, one per page row in `Data/Pages`, keyed by page ID; `Data/Pages` maps one or more
  uiMapIDs to a page (Zephras Isle is 2521 and 2665: fishing-log-addon.md:376)" (F-26, CON-35). Legend sign: "an
  innkeeper's rumour naming the page (§6.9; P11)" → "an innkeeper's rumour naming the Legend (K64; P11)".
- **gdd.59** §6.7 collections table: Trophy Wall row: add "fished trophies only", and delete "a quest 8193 win as a gold
  plaque (forever-fishing.md:92)" (FS1 recognises a win: D39). Visitors' Log row: "every visitor seen"
  → "every visitor seen, in sections by source tag (K30), with a Night section for the watch (idle-progression.md §5)".
  Postcards row: "narrows it: Round 2 fork 3" → "is DEFAULT (round 3, Q6)". Bloodline Folio row:
  "titles" → "a display tab; its titles are Feats (feats.md BL10-11)". Seasons row: "DEFAULT 4, Round 2 fork 4" and the
  status cell "DEFAULT 4" → the ground-rules anchor; add "they count only in the Seasons chapter (feats.md §3)".
- **gdd.60** §6.8 chambers table, Tidal Court: "the showcase" → "the trophy chamber". "Themes and look": "(postcard; zones
  with water only, Round 2 fork 3)" → "(postcard; zones with water only: DEFAULT, round 3, Q6)".
- **gdd.61** §6.8 look layers: lead → "A chamber's look has three slots, each a list of presets with one source per
  preset (consolidation D21): backdrop, light and trim; water and sound are fixed layers." Frame row → "Trim: a trim around
  the water well (ui-style.md §1 item 4). Presets: the two Feats trims (feats.md point milestones 7 and 18) and reputation's
  Exalted trim (K65). The "Marine" texture kit is listed only (wow-assets.md:258): P7. The gold `Dialog` border is backed by
  ui-style.md:387." Backdrop row: append "Presets: postcards, relic themes (a dungeon's first-entry vista is its relic
  theme's backdrop), Feats vistas." Light row: append "Presets: biome and day or night, holiday presets, Feats moods, relic
  themes' lights."
- **gdd.62** §6.8 decor: "Decor comes from Finds, coins, Codex stars, zone themes, relics, orders and the stall" → "Decor
  comes from Finds, coins, Codex stars, zone themes, relics, the stall (and so milestone keepsakes) and Feats (display
  decor: K36)". Sets table: Booty Bay docks source "derby and orders" → "the stall (a milestone keepsake gives one of its
  pieces free: keepers-path.md §4.4)"; Azshara reef pieces → "starfish 201331 (coral 201354 and coral tree 201355 are Heritage Reef
  stages: feats.md K208)". Sources, one per set (D23): "Westfall postcard and page ★★" → "Westfall postcard"; "Azshara page
  ★★" → "Azshara postcard"; "Darkshore page ★★" → "Darkshore postcard"; Stranglethorn's "Extravaganza plaque" → "a
  tournament-fish plaque (§6.9)", our reading of the old cell [I], since the gold plaque goes (D39).
- **gdd.63** §6.8 companions table: Croaker "Tidemarks 25" → "free at Keeper level 14 (K109; round 3, Q2)"; Ray seer
  "(mana ray 130113, A: wow-assets.md:514)" → "(display ID TBD from wow-assets.md; the only mana-ray display is the
  Spinefin Halibut's body: consolidation D3)", and its job gains "(round 3, Q5)"; Tide spirit "doubles visitor rolls; wards
  off the Lurker" → "doubles visitor rolls". After the table
  add two short paragraphs. "**Liveries.** A livery swaps a companion's look only; job, slot and price stay. Liveries come
  from Feats (metas and AQ11: feats.md §5) and, after the Depths ship, from bosses and rares with no likeness
  (depths-and-shores.md §2.1). A boss with a likeness lends no livery." "**Living decor.** A creature display that is never a resident (no slot,
  food, mood or production) is one actor in K34; its Comfort follows its source (K36)."
- **gdd.64** §6.8 Visitors: append "Every visitor class in the addenda (relic visitors, visiting likenesses, sighted rares,
  the Feats hammerhead, night visitors, Shore settlers, the Lurker) is a row of this one table, with a source tag (K30).
  Each class's rows and rules live in the doc that adds it. Each display has one role (consolidation D3), so four
  displays leave this pool before R6: makrura 2835 (the valet), the sea snake 142288 (the eel body), the gilgoblin 144023 (Gill's livery, after v1.0) and the siren 4973 (Ca'zass's likeness,
  after v1.0). So no visitor that ships ever leaves the pool. A frog visitor uses neither 6296 nor 6297. The naga 4763
  stays; the addenda re-pick theirs. Re-picks are ID TBD from wow-assets.md, and R6 waits for them (consolidation §6.7)."
- **gdd.65** §6.8 Lurker: after "Five clicks drive it off for a purse of Glimmer (K63).", add "It is an opt-in row of the
  visitor table. Nothing wards it off."
- **gdd.66** §6.9 Basis: replace "holidays per DEFAULT 4; food per DEFAULT 3" and the "Three places narrow the decision …"
  sentence with "holidays per `owner-forks.md#decided-ground-rules-2026-12-01`; food per
  `owner-forks.md#decided-food-pantry-2026-12-01`. Postcards only for zones with water, the rumour fallback (3 G) and the
  holiday and reputation fallbacks (11 A) stay DEFAULT (round 3, Q6)."
- **gdd.67** §6.9 Cooking skill row: replace "The rank key makes Cooking necessary but not sufficient, which narrows
  "cooking skill unlocks premium fish foods" (`owner-forks.md#decided-beyond-fishing-2026-12-01`), so it is Round 2 fork 3."
  with "Both keys are decided (`owner-forks.md#decided-food-pantry-2026-12-01`)." Cooking a fish dish row: "(3 a day max: K52)" → "(at most 21 a server
  week: K52)".
- **gdd.68** §6.9 Innkeepers row: replace with "an inn visit brings a rumour while fewer than 3 hold: a missing species and
  its waters, or an open Legend (K64; Curator's leads: curator-addon.md:180). It holds until caught. If P11 fails there are
  no rumours, labelled, and the Legend sign falls back to a Lunker caught on the page (fork 3 G: DEFAULT, round 3, Q6)."
- **gdd.69** §6.9 Exploring zones row: "(the water condition narrows the decision: Round 2 fork 3)" → "(DEFAULT: round 3,
  Q6)". Weekly Extravaganza row: "a quest 8193 win (forever-fishing.md:92) mounts a gold plaque" → "a win (quest 8193:
  forever-fishing.md:92) earns the Feat of Strength FS1 (feats.md §6)" (D39).
- **gdd.70** §6.9 Holidays row: "(DEFAULT 4)" → the ground-rules anchor; add "If P12 fails, fork 11 A's labelled fallback
  applies (DEFAULT: round 3, Q6)."
- **gdd.71** §6.9 Quests row: after "an angler's tackle set" and "a coin-fountain piece", add "(IDs TBD from wow-assets.md
  §5)" (F-32).
- **gdd.72** §6.9 Dungeon clears row: replace "`ENCOUNTER_END`, whose success flag can be secret (curator-addon.md:262),
  with the loot-a-boss fallback (competitor-addons.md:98)" with "`ENCOUNTER_END` with `success == 1` behind `issecretvalue`, plain in 26 of 26 firings
  (instance-signals.md:9,108; [V] for ForeverAPI's probe of build 70862); P26 confirms it at 71139. The loot-a-boss
  fallback is dropped: it cannot credit Forever dungeons (instance-signals.md:156)." In the same cell, "Encounter IDs TBD
  from the DungeonEncounter DB2 (README.md:216): P13" → "…: P26"; the status cell "P13" → "P26". Add to the rewards cell "(a
  water instance's set becomes a Reliquary after v1.0: depths-and-shores.md; round 3, Q3)".
- **gdd.73** §6.9 Reputation row: "the read API wasn't researched: P13" → "`UPDATE_FACTION` →
  `C_Reputation.GetFactionDataByID` (instance-signals.md:174,176; [V] for ForeverAPI's probe); P13 confirms it at 71139.
  If it fails, fork 11 A's labelled wait applies (DEFAULT: round 3, Q6)".
- **gdd.74** §6.9 "Fishing stays the centre": "Keeper XP from these activities is capped at 25 % of a server day's XP
  (K38; AL §8)" → "Keeper XP from these activities waits in the Wayfarer bank and pays out only beside catch XP, at most
  1:1 (K104: keepers-path.md §3.2)".

**§6.10-§8**
- **gdd.75** §6.10 Features: "guild aquarists from HELLO, their showcase, Codex count and chamber tiers" → "guildmates
  from HELLO: their shared chamber, Codex count, chamber tiers, Feat total, worn title and crest"; "a guildmate's showcase
  chamber" → "a guildmate's shared chamber". Message table: add a column "Rung · protocol version" (HELLO R3 · 1; BOARD R3 ·
  1; VISIT R7 · 1; GIFT R5 · 1; DERBY R3 · 1; FEED R3 · 1; the R9 and R11 additions bump the version). HELLO row: add "Feat
  total, worn title, crest index (R2); Depths count (R9)". VISIT row: add "Reef stage, featured feats and the Feats
  comparison bitfield (R7, P20); placed likeness and Reliquary page (R9)". GIFT row rate: "3 per partner per day" →
  "≤ 1 per 2 min per partner" (D9). After the table: "There is no separate FEATS message (feats.md §9)."
- **gdd.76** §6.10: BOARD row route "GUILD" → "GUILD; PARTY for the length of a party derby (fork 9 D: DEFAULT, round 3,
  Q6)". Trust bullet "Boards are guild-only, with no realm-wide records" → "Boards are for the guild, plus a party board for
  the length of a party derby (fork 9 D: DEFAULT, round 3, Q6), with no realm-wide records". After "rolled formats award a
  badge, never a place (CA §12)", add "A self-reported column, such as Feat points, carries a "self-reported" badge in its
  header (feats.md §9)."
- **gdd.77** §6.10 "Sharing outside the addon": "An export string (CBOR → Deflate → Base64 with `C_EncodingUtil`:
  forever-api.md:289) carries a checksum that flags corruption but never locks anything" → "An export string (CBOR, then
  Gzip, then Base64, with `C_EncodingUtil`: forever-api.md:289; Gzip's CRC-32 is the checksum), built by one adapter
  (`Adapters/Export`) that the companion's export line shares, flags corruption but never locks anything" (D53).
- **gdd.78** §6.10 Trial and Veteran: "power rewards never depend on social deeds (§6.6)" → "power rewards never depend
  on social deeds (feats.md §7)".
- **gdd.79** §6.11: Basis "Spending rested hours only while fishing is DEFAULT too, and it narrows the decision, so it
  goes to the owner as Round 2 fork 7." → "Spending rested hours only while fishing is decided
  (`owner-forks.md#decided-rested-spend-2026-12-01`)." "**Nothing else happens offline,** as in the VT
  (insaniquarium-virtual-tank.md:17): no hunger, no growth, no production, no decay." → "**Nothing else happens offline:**
  no hunger, no growth, no production, no decay. The one exception is the bounded watch
  (`owner-forks.md#decided-screensaver-idle-2026-12-01`, which amends `owner-forks.md#decided-away-2026-12-01`;
  idle-progression.md)." Login ledger bullet: append "Its one strip also carries the banked-XP clause and the Night Watch
  clause (keepers-path.md §5.3; idle-progression.md §5)."
- **gdd.80** §6.12: "its first 20-25 minutes are also the R1 owner te…" → "its first 25-30 minutes are also the R1 owner
  test" (F-22). 0:00 row: "The compartment button pulses (the pulse needs client probe P19; registering the button is
  forever-api.md:242)" → "The compartment button shows a static count badge, never a pulse (ui-style.md §1 item 5;
  registering it is forever-api.md:242)"; "4 Tidemarks" → "4 Feats earned before install". ~0:05-0:09 row: "and a postcard
  frame for the shelf (decor: R2)" → "and the page's one decor piece, a postcard frame (ID TBD from wow-assets.md §5;
  decor: R2)". ≤ 0:18 row: "with a "Swap in?" toast" → "and its card offers "Swap in?"". ~0:34 / ~0:51 row: append "(to be
  regenerated: consolidation D56)". "What day one does not show yet": "fry grow over 3 days of care (K19)" gains "(round 3,
  Q5)".
- **gdd.81** §7: Basis "both fallback steps depart from the decision …" → "the fallback order is decided
  (`owner-forks.md#decided-look-fallback-2026-12-01`)". Body map: its citation gains "forever-fishing.md:92,304" for
  Speckled Tastyfish 19807; remove "Rockhide Strongfish 19808" from the piranha row (a one-hand mace: forever-fishing.md:102;
  it stays a Trophy Wall plaque and a Tidal Court key) (F-31). The mana ray row stays: the Spinefin Halibut keeps 130113,
  and the ray seer re-picks its look (consolidation D3).
- **gdd.82** §7: replace "Both steps depart from the decided look, which keeps the icon as "the fallback where no model
  fits" (owner-forks.md:29). … K34 would pick step 1 on its own, so both …" (the paragraph after "If the gate fails") with
  "The owner chose this order (`owner-forks.md#decided-look-fallback-2026-12-01`). Focus 3D keeps the **showcase fish** in
  3D: the newest catch, Epic and better, Legends and the hovered fish. This is the one definition of "showcase fish"."
- **gdd.83** §8: Basis "Options use `Settings.RegisterCanvasLayoutCategory` (forever-api.md:241)" → "Options use the
  vertical layout (`Settings.RegisterVerticalLayoutCategory`: ui-style.md row 27)"; add first "Look and behaviour follow
  ui-style.md, which binds (`brief.md#decided-blizzlike-ui-2026-12-01`) and wins over this table." Rows: Tank window
  "meters for capacity, rested hours and Tide's Favor" → "meters for capacity and rested hours (Tide's Favor shows on
  hover); a Buy button for the next Brookwater frame" (F-35). Catch toast row: ""Swap in?"" → ""Swap in?" on the card".
  Codex row: "Legend trail with its pity bar" → "Legend trail (its guarantee on hover)"; rung cell → "R1 v0, R2; the Legend
  trail and rumours R7". Collections row: rung cell → "R2; the Visitors' Log R6; Postcards R7". Keeper row: "level and unlock
  ladder, talents, Tidemarks track and Heritage Reef, orders" → "the Keeper's Path window: Path, Orders, Feats and Talents
  tabs (keepers-path.md §5.4; feats.md §8)". Supply row: "a rotating stall seeded by server date, never selling fish (the
  VT's daily market: insaniquarium-virtual-tank.md:10)" → "the stall: a fixed list of upgrades, companions, food, Study and
  decor sets no other shop sells; never fish; nothing rotates by date (consolidation D23)". Login ledger row: append "with
  the banked-XP and Night Watch clauses".

**§9-§13**
- **gdd.84** §9: "`Data/Costs.lua` (the K-table)" → "`Data/Constants.lua` (the K-table)". "**SavedVariables, schema 2**" →
  "**SavedVariables: the full shape. R1 writes account schema 5, and each other part arrives with its rung's bump
  (consolidation.md §4.3)**". Sketch: `schema = 2` → `schema = 4`; delete the `tidemarks = …` line;
  `keeper = { xp = 0, level = 1, talents = …, respecFeeAt = 0 }` gains `bank, offers, title` with the comment "R2:
  keepers-path.md §5.4"; `pity = { [counterId] = n }, -- Tide's Favor, all visible` → `pity = { [counterId] = n },  --
  every guarantee, namespaced (depths, watch); shown on hover`; `pages = { [uiMapID] = …` → `pages = { [pageId] = …  --
  Data/Pages; Depths pages are "i" .. instanceID`; `ledgers = { …` → `logs = { …`; in `settings`, delete `render = "auto",`
  (the render mode is per character: `ui.renderMode`). Character sketch: `schema = 2` → `schema = 3`, with the comment
  "written by the first rung that saves these fields; character schema 2 is the shipped render settings". Under the
  sketch add "**Version streams:** account (4 at R1, then one bump per rung in build order: consolidation.md §4.3);
  character (3); the export line `AzerothAquariumExport` (AAQ 1 at the viewer phase: desktop-companion.md; AAQ 2 adds
  idle's watch block at R10: consolidation.md §4.3); the companion-owned watch log (v 1: idle-progression.md); `feats.v`
  (feats.md §10)."
- **gdd.85** §9 migration: "**Migration 1 → 2** (`SavedData.accountMigrations[2]`, `REPO/AzerothAquarium/Core/SavedData.lua:30`)."
  → "**Migration 3 → 4** (`SavedData.accountMigrations[4]`). Account schema 2 (the probe's windows and errors) has shipped,
  and schema 3 holds the capture probe's verdict fields (shipped: f4f77b0; `REPO/AzerothAquarium/Core/SavedData.lua:9,53-65`)." Keep
  the rest: it keeps `capture` and seeds the Codex from `capture.catches`, which schemas 2 and 3 keep (F-1).
- **gdd.86** §9 size budget: "At most 124 fish (48 display, 60 Reserve, 4 Nursery, plus roe)" → "At most 123 fish (48 on
  display: K26; 70 in the Reserve: K24 plus the Reserve Keeper talent; 5 in the Nursery: K23 plus Nursery Wing:
  keepers-path.md §4.2), plus at most one pending clutch per Nursery slot (up to 9 roe each); the Shore adds up to 6
  tide-pool fish after v1.0 (depths-and-shores K88)". Then "roughly 20 KB" → "counting each roe as a fish, an upper bound:
  (123 + 45) × 160 B ≈ 27 KB in v1.0, and (129 + 45) × 160 B ≈ 28 KB with the Shore [I]" (F-34). The same talents fix two
  lines that print the old maxima: K24's "(60 max)" → "(60 max; 70 with the Reserve Keeper talent: keepers-path.md §4.2)",
  and §6.8's "the Nursery (1-4) and the Reserve (10-60)" → "the Nursery (1-5) and the Reserve (10-70), each top with a
  talent".
- **gdd.87** §10 module map. Core: "SavedData (→ schema 2)" → "SavedData (→ account schema 4)"; "`Codec` (bloodline ↔
  base64, tokens, export checksum)" → "`Codec` (bloodline ↔ base64, tokens; pure)"; "`Ledger` (capped logs)" → "`Log`
  (capped logs)". Sim: "`Tidemarks`" → "`Feats`". Data: "`Costs` (the K-table)" → "`Constants` (the K-table)"; "`Deeds`" →
  "`Feats`" (`Visitors` is the one table). Adapters: "`Deeds` (quests, encounters, reputation)" → "`Credit` (quests,
  encounters, reputation and titles: credit from before install, feats.md K204)"; add "`Export` (export strings and the
  export line)". tools: "regenerates §6.4" → "regenerates §6.4 and the addenda's pacing tables (consolidation D57)".
- **gdd.88** §11 probe rows. P5: append "(one run with P25, from one kit list: consolidation.md §4.2)". P13: replace its
  question with "Confirm at 71139 the reputation read, `UPDATE_FACTION` → `C_Reputation.GetFactionDataByID`
  (instance-signals.md:174,176); the encounter half is P26 (depths-and-shores.md)". P18: append "Research found detection
  solved for 70862 (instance-signals.md:7); this is the 71139 recheck. It also reads map 369 on the Deeprun Tram (feats.md
  AZ12)." P19: replace the row with "Retired: ui-style.md bans the pulse (§1 item 5). The number is never reused." P20: "(not
  built today)" → "(built in R3)". P21: "(not built today)" → "(built in R6)".
- **gdd.89** §11: add one row per probe from P23 to P51, in number order, so §11 is the one probe register (§2, row 87).
  P23-P32 and P40-P51 give the name and rung and point to depths-and-shores.md §7.2 and ui-style.md §9 for the method;
  P33-P39 take consolidation.md §4.2's wording and rungs. The lead adds "or the doc that holds its method". The closing
  paragraph's R1 references drop P19.
- **gdd.90** §12: Q1 "Wild Ledger" → "restock log". Q8 "holidays and the Extravaganza (cosmetic, yearly; derby slot and
  plaques)" → "holidays (cosmetic, yearly) and the weekly Extravaganza (a derby slot, Trophy Wall plaques, a Tidal Court
  key)" (F-27). Q9 "(DEFAULT 2)" → "(`owner-forks.md#decided-ground-rules-2026-12-01`: fork 2 A confirmed this list)". Q9
  table: "(fishing-log-addon.md:15)" → "(fishing-log-addon.md:14-15)" (F-29).
- **gdd.91** §13: "one Costs table" → "one constants table"; "Clock exploits | growth by server day; seeded rolls" gains
  "(round 3, Q5)"; "both put to the owner as fork 5" → "the decided fallback
  (`owner-forks.md#decided-look-fallback-2026-12-01`)"; "if P8 fails outright, fork 9" → "if P8 fails outright, the decided
  fallback (`owner-forks.md#decided-social-fallback-2026-12-01`)"; "Fishing fades late" row: "the activity XP cap" → "the
  Wayfarer bank's 1:1 payout (K104)".

**§14 the release ladder**
- **gdd.92** Heading "Milestone ladder" → "Release ladder". In the lead, "Every rung, R8 included, names its In, Out,
  Gate and that exit" → "Every rung from R0 to R8 names its In, Out, Gate and that exit here; R9-R12 name their In, Gate,
  exit and anchors in the doc their line points to". End the lead with: "The full ladder is this section;
  consolidation.md §4.4 records how it was assembled." §14 is the one ladder (§2, row 88).
- **gdd.93** R0 Done when: "(the mixed-body stage is built before R4)" → "(the mixed-body stage is built in R4)".
- **gdd.94** R1: replace In, Out, Gate, Done when and Anchors with:
  - *In:* merge the catch and rolls tracks; `CATCH_CONFIRMED` → Keep rule → persistent Aquarium (Brookwater: Rain Barrel
    4 → Banded Cask 6: K26), Reserve 10 (K24), no eviction. Seeded rolls (grade, weight, sheen, temperament, Lunker), with
    traits stored silently through the genetics engine and `Data/Genes`. Care on played time through the 1 Hz ticker
    (K47), frozen in restrictions and in instances (P18) and, if round 3's Q1 is A, while idle (K301 behind P33; it comes
    out if the owner answers B). Production with motes, click in flight, Sweep, the floor cap, Kinship (K10) and the new
    install's 4 starting rested hours (K31-K32; accrual comes in R2). Glimmer in the coin box (ui-style.md row 17), with
    icon 132877 until the owner picks (round 3, Q8). A Buy button for the next Brookwater frame. Keeper levels 1-10 on
    K101 without talents, each paying its 10 × L Glimmer purse (K106), with the XP bar, the level-up banner and the trip
    summary's XP line (keepers-path.md §5). Codex
    v0 (species and the starter pages' ★ and ★★). Tide's Favor shown on hover (ui-style.md row 13). Trip summary and
    toasts. Account schema 4, with migration 3 → 4 and its test. `/aquarium fast` and `/aquarium day` (debug).
    `tools/pacing.lua` with K101. The icon renderer.
  - *Out:* 3D, breeding UI (the courting glint shows; spawning waits for R5), other chambers, companions, decor, orders,
    rested accrual and the login ledger, social, world inputs, Feats, talents, the Wayfarer bank.
  - *Gate:* none to build. P1 to call it working; P18 for the instance pause (if no signal works, only addon restrictions
    pause the tank: §6.3); P33 for the idle pause, if Q1 is A (if P33 fails, 15 minutes with no cast, catch, movement or
    tank click count as idle: idle-progression.md K301).
  - *Done when (client-verified):* the owner fishes 25-30 min at Fishing 1/75 on a one-species starter page such as
    Elwynn (§6.12; K69; the Banded Cask is modelled at 20 min at C = 40 and 22 min at C = 30). On the owner's migrated
    account, everything below counts from the first live catch (K70). Each catch appears exactly once with auto-loot on and
    off. A Hefty or better earns ★★, a sheen arrives by catch 12 (K15), and the Banded Cask is bought with the Buy button,
    without a debug grant. `/aquarium fast` shows a sulk and the recovery. Entering any instance pauses the tank and leaving
    resumes it (if P18 found a signal; otherwise this clause drops). If Q1 is A, a capture shows the played clock and
    production paused across an `/afk` span, then resuming. `/reload` keeps everything, and the pulled capture holds account
    schema 4 residents. If the owner's character fishes on a page with more than one species, the ★★ clause moves to R2's
    exit.
  - *Anchors:* `brief.md#decided-brief-2026-12-01`, `brief.md#decided-gdd-plan-2026-12-01`,
    `owner-forks.md#decided-tank-scope-2026-12-01`, `owner-forks.md#decided-fish-care-2026-12-01`,
    `owner-forks.md#decided-catch-types-2026-12-01` (routing; non-fish catches logged),
    `owner-forks.md#decided-keep-rule-2026-12-01` (the Keep rule and restocking),
    `owner-forks.md#decided-ground-rules-2026-12-01` (pity), `brief.md#decided-lean-ups-2026-12-01` (pity on hover),
    `owner-forks.md#decided-rested-spend-2026-12-01` (the starting rested hours), `brief.md#decided-level-progression-2026-12-01`
    (Keeper levels), `brief.md#decided-blizzlike-ui-2026-12-01` (every frame per ui-style.md). The idle pause cites round 3's
    answer to Q1 once given. DEFAULT: the seeded rolls and quality score, Kinship, K101's values, Codex v0, the ticker, the
    migration's seeding (K70), the pacing tool and the Glimmer icon.
- **gdd.95** R2: name "Keeper's Ledger" → "Keeper's Path". In: "Tidemarks with retroactive deeds and the Heritage Reef;
  talents from level 5 (K55)" → "Feats: the list, point milestones and the Heritage Reef, with credit from before install
  (feats.md; K204); talents from level 5, milestone choices, the goal tracker and the Wayfarer bank, which holds
  retroactive credit until R7 adds adjacent sources (keepers-path.md)"; "free basic food and the two-key pantry (its rank
  key per fork 3)" → "free basic food and the two-key pantry (`owner-forks.md#decided-food-pantry-2026-12-01`)"; "the
  stall" → "the stall (a fixed list)"; add "Lunker card rings in 2D (depths-and-shores.md §2.4)". Out: "deeds whose features
  come later, such as the Expeditions deeds with their relics in R7 (…)" → "Feats whose features come later read "arrives
  with Rn" (feats.md §4)". Gate: add P29. Done: "and Cooking deeds are credited" → "and the Cooking Feats arrive as one
  login-ledger line". Anchors: rewrite as away (amended by screensaver-idle), catch-types, beyond-fishing (cooking and inns),
  brief, lean-ups (Feats), level-progression, food-pantry, rested-spend, orders-cadence, ground-rules (get-away pity), each
  by its full anchor; DEFAULT: Codex pages and self-healing, the Finds mapping, the Coin Hoard thresholds and the Trophy
  Wall bonus, the rested rates, the orders' contents, Feats and their point milestones, talents and their values, the
  steward and gleaner, the save prompt and the stall.
- **gdd.96** R3: In: add "the P20 commtest extension" (F-37). "*Fallback:* watch-only plus tokens, which departs from
  `owner-forks.md#decided-social-2026-12-01` and is Round 2 fork 9." → "*Fallback:* the decided one
  (`owner-forks.md#decided-social-fallback-2026-12-01`)." Done when: "fork 9 A (followed until answered) ships the
  fallback" → "the decided fallback ships". Anchors: add social-fallback; the DEFAULT list adds "the party board (fork 9 D:
  round 3, Q6)" and drops "(fork 9)".
- **gdd.97** R4: In: add "the mixed-body bench stage and the scene light-and-fog stage (P3)" (F-24) and "3D card rings
  (depths-and-shores.md)". "*Fallback:* Focus 3D, then the icon tank (fork 5)." → "*Fallback:* Focus 3D, then the icon tank
  (`owner-forks.md#decided-look-fallback-2026-12-01`)." Anchors: add look-fallback; drop "(fork 5)".
- **gdd.98** R5: Done when: "over 3 server days (K19; …)" gains "(round 3, Q5)". Anchors: "breeding pity (fork 1), roe
  restocking and release (fork 10)" → "breeding pity (`owner-forks.md#decided-ground-rules-2026-12-01`), roe restocking and
  release (`owner-forks.md#decided-keep-rule-2026-12-01`)".
- **gdd.99** R6: In: add "chamber deeds at levels 10-30 (K108)", "P6's fileID test, P7's texture panel and P21's sound
  panel" (F-37) and "the opt-in Lurker as a visitor row". Gate: add "the base visitor re-picks for makrura 2835, the sea
  snake 142288, the gilgoblin 144023, the siren 4973 and a frog display, and the ray seer's new display, are in `Data/`,
  each citing its research row (consolidation §6.7)". Done when: append "and every crossed point milestone's reward
  renders" (F-49). Anchors: the DEFAULT list adds "chamber deeds".
- **gdd.100** R7: In: "quest, dungeon and reputation relics" → "quest, dungeon and reputation relics (plain K65 sets;
  Reliquaries come with the Depths after v1.0: round 3, Q3)"; "the activity XP cap" → "adjacent Keeper XP into the Wayfarer
  bank (K104-K105)"; "VISIT (if R3 passed two-way and P20 passed)" gains "with the Feats comparison and featured feats";
  add "Legend card rings". Gate: "P11, P12, P13" → "P11, P12, P13, P26 (the clear signal for relic sets), P27 (credit for
  earlier clears)"; append "; the Blackfathom relic set's siren display is in `Data/`, citing its wow-assets.md row
  (consolidation §6.7)". Done when: add "a holiday read (or the debug clock) and a reputation standing read, or fork 11 A's
  labelled wait" (F-25); "fork 3 G (followed until answered)" → "fork 3 G (DEFAULT: round 3, Q6)". Anchors: add ground-rules
  (holidays cosmetic); the DEFAULT list names postcards with water (3 E), the rumour fallback (3 G) and the holiday and
  reputation fallbacks (11 A) as round 3, Q6.
- **gdd.101** The v1.0 line: delete "; under fork 9 B it waits for two-way social".
- **gdd.102** R8: In: "Paragon lines (12 curated multi-trait targets, each with a title and a growing centrepiece)" →
  "Paragon lines (12 targets: K45), each target paying its own title through feats.md BL10-11". Out: "(DEFAULT 4; fork 4)" →
  "(`owner-forks.md#decided-ground-rules-2026-12-01`)". Gate: delete "; Round 2 fork 4 answered". Done when: delete "with its
  centrepiece's first stage". Anchors: "the holiday year follows DEFAULT 4, which a trailer may cite only once fork 4
  confirms it" → "the holiday year follows `owner-forks.md#decided-ground-rules-2026-12-01`".
- **gdd.103** After R8 add one line per rung for R9, R10, R11 and R12, from §4.4: its name, what it holds, and the doc
  that holds its In, Gate, exit and anchors (depths-and-shores.md §7.1; idle-progression.md §8). R9 keeps Q3's caveat.

**The two appendices**
- **gdd.104** Replace the "Known issues (traceability checker, round 2, 2026-12-01)" section, heading and all 26 items, with:
  "## Known issues: resolved" and one paragraph: "The traceability checker's 26 known issues are resolved in
  `consolidation.md`. Each has a row in its findings ledger (§5, "GDD known issues"), and the fixes are applied above. Issue
  25 was already fixed in K12. Issues 7 and 26 became round-2 forks 11 A and 9 D, which stay DEFAULT (round 3, Q6). Git
  keeps the old text."
- **gdd.105** Replace the "Round 2 forks for the owner" section, from its heading to the end of the file, with:

  "## Round 2 forks: answered

  The owner answered round 2 on 2026-12-01 (`owner-forks.md`, round 2). Every answer took the recommended option.

  | Fork | Answer | Anchor |
  |---|---|---|
  | 1, 2, 4 | ground rules: visible bad-luck protection and no odds for Glimmer; distinct from My Aquarium, with the §12 Q9 list; seasonal content has no power | `owner-forks.md#decided-ground-rules-2026-12-01` |
  | 3, first question | food and the two-key pantry | `owner-forks.md#decided-food-pantry-2026-12-01` |
  | 5 | Focus 3D, then the icon tank | `owner-forks.md#decided-look-fallback-2026-12-01` |
  | 6 | 2 h a day, so one-time sinks take roughly 1.5-3 months; weekly orders plus one banked daily | `owner-forks.md#decided-session-length-2026-12-01`, `owner-forks.md#decided-orders-cadence-2026-12-01` |
  | 7 | rested hours spent only while fishing | `owner-forks.md#decided-rested-spend-2026-12-01` |
  | 9 A-C | ship the labelled social fallback | `owner-forks.md#decided-social-fallback-2026-12-01` |
  | 10 | the Keep rule, restocking and release as designed | `owner-forks.md#decided-keep-rule-2026-12-01` |

  Still DEFAULT, and asked again as one question (consolidation.md §7, Q6): 3 E, postcards only for zones with water; 3 G,
  no rumours if P11 fails, labelled; 8 A, test capacity is the owner plus one guildmate; 9 D, guild boards plus a party
  board for a party derby; 11 A, labelled fallbacks for holidays and reputation (the reputation read is now researched:
  instance-signals.md:174,176). Git keeps the options as they were asked."

**Sweep**
- **gdd.106** Every remaining "Round 2 fork N", "fork N" or "DEFAULT 1-4" that names an answered item cites its full
  anchor, and every "goes to the owner as … fork N" clause goes (D59). These are the lines the edits above leave:
  - §1.3 grafts: row 13's "(LT's seasonal producers, pending fork 4)" → "(LT's seasonal producers)"; row 12's graft
    "activity XP cap" → "adjacent XP banked (K104)".
  - §1.3 "Not taken": "AL's Lantern caches (DEFAULT 1)" and "CA's paid clutches (DEFAULT 1)": each "(DEFAULT 1)" →
    "(`owner-forks.md#decided-ground-rules-2026-12-01`)".
  - K34: "Both fallbacks depart from the decided look and are Round 2 fork 5" → "The owner chose this fallback order
    (`owner-forks.md#decided-look-fallback-2026-12-01`)".
  - §6.1 Keep rule, the "Everything else is restocked" bullet: "That reading of ownership is not an owner ruling, so it
    goes to the owner as Round 2 fork 10." → "The owner confirmed this reading
    (`owner-forks.md#decided-keep-rule-2026-12-01`)."
  - §6.5, "Owned fish leave only by an explicit act": ", so it goes to the owner with the Keep rule as Round 2 fork 10" →
    ", as the owner confirmed (`owner-forks.md#decided-keep-rule-2026-12-01`)".
  - §6.7 Seasons row: gdd.59 covers it.
  - §6.9 Picky eaters, status "DEFAULT 3" → "DEFAULT; food per `owner-forks.md#decided-food-pantry-2026-12-01`". Picky
    eaters themselves stay DEFAULT (§2 row 47).
  - §6.10 Gate (P8): "It is therefore not a silent default: it goes to the owner as **Round 2 fork 9**, and until answered
    the design follows fork 9's recommendation." → "The owner chose this fallback
    (`owner-forks.md#decided-social-fallback-2026-12-01`)." Trust bullet: "that is the P8 failure in Round 2 fork 9" →
    "that is the P8 failure, and the decided fallback applies (`owner-forks.md#decided-social-fallback-2026-12-01`)".
  - §6.11 Effect (K32): "it is DEFAULT (Round 2 fork 7)" → "the owner decided it
    (`owner-forks.md#decided-rested-spend-2026-12-01`)".
  - §12. Item 1: "so they go to the owner as Round 2 fork 10" → "and the owner confirmed them
    (`owner-forks.md#decided-keep-rule-2026-12-01`)". Item 2: "(K15, K22; DEFAULT 1)" → "(K15, K22;
    `owner-forks.md#decided-ground-rules-2026-12-01`)". Item 3: "; both depart from the decided look and go to the owner as
    fork 5 (§7; `owner-forks.md#decided-fish-look-2026-12-01`)" → ", in the order the owner chose (§7;
    `owner-forks.md#decided-fish-look-2026-12-01`, `owner-forks.md#decided-look-fallback-2026-12-01`)". Item 5: "the
    fallback if either fails is Round 2 fork 9 (§6.10; `owner-forks.md#decided-social-2026-12-01`)" → "the fallback if
    either fails is the decided one (§6.10; `owner-forks.md#decided-social-fallback-2026-12-01`)". Item 8: "and activity
    XP is capped" → "and adjacent XP waits in the Wayfarer bank (K104: keepers-path.md)"; its last sentence → "The pantry's
    rank key is decided (`owner-forks.md#decided-food-pantry-2026-12-01`); postcards only for zones with water and the
    rumour fallback if P11 fails stay DEFAULT (round 3, Q6)." Item 10: "spending it only while fishing is Round 2 fork 7"
    → "it is spent only while fishing: `owner-forks.md#decided-rested-spend-2026-12-01`".
  - R3 Done when: delete "Under fork 9 B only the two-way exit counts." R5 Done when: "they wait under fork 9 A" → "they
    wait under the decided fallback (`owner-forks.md#decided-social-fallback-2026-12-01`)"; R7 Done when: "VISIT waits
    under fork 9 A" → the same. The v1.0 line: "by the fork 9 A paths above" → "by the decided fallback's paths above
    (`owner-forks.md#decided-social-fallback-2026-12-01`)". R8 Gate: "by the fork 9 A paths where comms failed" → "by the
    decided fallback's paths where comms failed (`owner-forks.md#decided-social-fallback-2026-12-01`)".
  - R7 Anchors: delete "and the activity XP cap" from the DEFAULT list (K38 is superseded: gdd.24).
  - Last step: grep the doc for "fork [0-9]" and "DEFAULT [1-4]". What may remain: 3 E, 3 G, 8 A, 9 D and 11 A (round 3,
    Q6); a fork letter beside its full anchor (gdd.46, gdd.90); and the two closing sections (gdd.104, gdd.105).

### 6.2 keepers-path.md (Keeper level)

- **kp.1** How to read: "New constants are K101-K115 (§6)" → "This doc's block is K101-K199; K101-K115 are in use (§6)".
  "Sibling documents": end with "The ui-style amendments this doc flags go to the owner (round 3, Q7)." Alias table: rule 9.
- **kp.2** Summary. "folds the Tidemark deeds into Feats as the owner decided (`D/brief.md:121`)" → "folds the Tidemark deeds
  into Feats (`brief.md#decided-lean-ups-2026-12-01`)". "That makes "fishing stays the largest source"
  (`D/owner-forks.md:69`) structural at any C." → "That makes fishing the largest XP source by construction at any C, our
  reading of "Fishing stays the centre" (`owner-forks.md#decided-beyond-fishing-2026-12-01`)." (DEC-37) Milestones bullet: cite
  `brief.md#decided-lean-ups-2026-12-01`; "Ranks add a title in the rank's quality colour and a Heritage Reef stage" →
  "Ranks add a title". Lean bullets: "No daily login XP, streaks or timed windows." → D9's sentence; "No pop-up windows,
  and nothing lost by waiting." → "No pop-up windows. Nothing earned is ever lost; weekly allowances reset with the week, as
  weekly orders do."; "Pity shows on hover only (`D/brief.md:124-125`)" → cite `brief.md#decided-lean-ups-2026-12-01`.
- **kp.3** §1 "Where owner decisions override" table: cite anchors, not lines (lean-ups for rows 1, 2 and 4;
  lean-progression for row 5). Row 3's "Seasonal content carries no power (`D/owner-forks.md:86-87,104-105`)" →
  "`owner-forks.md#decided-ground-rules-2026-12-01`" (DEC-40); its last cell → "0 XP; cosmetic Feats only".
- **kp.4** §1 amendment table. K39 row → "superseded | The croaker joins at level 14 (K109). The Heritage Reef, "Aquarist"
  and the top title are Feats point milestones (feats.md K205, K208). K55's +2 talent points retire (round 3, Q2; interim
  option C)". K58 row: "folded into Feats (K103)" → "folded into Feats (feats.md §3; K103 is superseded by feats K201,
  K203)", and its last cell → "Each deed becomes a Feat on WoW's 5 / 10 / 25 / 50 (feats.md K201)". Orders row: cite
  `owner-forks.md#decided-orders-cadence-2026-12-01`. Pantry and rested rows: cite the food-pantry and rested-spend
  anchors.
- **kp.5** §2 curve paragraph and K101 (in §6): print the sums of the rounded costs: "L10 2,115 · L15 5,499 · L20 11,019 ·
  L25 19,022 · L35 43,642 · L40 60,781 · L45 81,455 · L50 105,879"; L5 455 and L30 29,805 stand [I] (F-41). Under the
  level table add "(K101, from the throwaway model `SC/final.py`; `tools/pacing.lua` regenerates it: consolidation D57)".
- **kp.6** §2 "One account, one Keeper", "Retroactive credit" bullet → "Credit from before install arrives through Feats at
  each character's first login (feats.md K204): skills, standings, quest 6607, dungeon clears from Legacy criteria and the
  Master Angler title. Their Feat XP banks past the cap (K104). Nothing from before install pays Glimmer. Standings held
  at install pay no per-standing XP (§3.2), and Fishing points from before install pay no per-point XP (K102): progress
  from before install counts through Feats only." In §3.2's bank paragraph, "so nothing earnable only once is ever lost"
  → "so nothing earnable only once in play is ever lost; progress from before install counts through Feats (feats.md
  K204)" (consolidation D11).
- **kp.7** §3.1 table: "Feats: fishing and tank" row → "feats.md's list (K201) … | 3 per Feat point (feats K203)". Orders
  row: cite `owner-forks.md#decided-orders-cadence-2026-12-01`. Extravaganza and derbies row: "a win is a Collections
  Feat" → "a win is the Feat of Strength FS1 (feats.md §6), which pays no XP" (consolidation D39).
- **kp.8** §3.2 table. Cooking skill: "Kitchen Feats: 75 / 150 / 225 / 300, 1 point each = 50 each" → "the Cooking Feats
  AZ1-4 (feats.md), at 3 XP a point (K203)". Cooking a fish dish: delete the row; a dish's one reward is K52's free
  serving, at most 21 a server week (gdd.md; consolidation D9). Then drop the dishes everywhere they print: the bank
  paragraph's "(dishes, quests, boss kills)" → "(quests, boss kills)"; §3.3's "1,360 banked XP a week: 10 dishes × 10, 25
  quests × 12, …" → "900 banked XP a week: 25 quests × 12 and 10 dungeon kills × 60 at most. R9 adds 6 raid bosses × 60,
  for 1,260"; in its typical-play bullet, delete "and five dishes
  (50)" and "and three dishes (30)", so the sums 745 / 585 / 430 become 695 / 535 / 400 [I]; and that bullet's shares
  (11.8 / 10.5 / 7.5 / 5.8 % and 41 / 46 / 59 / 66 %) gain "[I], before the dish cut; `tools/pacing.lua` regenerates
  them (consolidation D57)". Inns and rested: "The Feat "10 nights logged out in an inn" (2
  points) = 100" → "Hearthside (feats AZ8: 10 zones where you logged out resting), at 3 XP a point". Reputation: "Standings
  held at install pay nothing" → "Standings held at install pay no per-standing XP; they count through retroactive Feats
  (feats.md K204)" (D11). Other adjacent Feats: "50 per point" → "3 per point (K203)". Holidays: "(`D/owner-forks.md:86-87,104-105`);
  fork 6" → "(`owner-forks.md#decided-ground-rules-2026-12-01`)".
- **kp.9** §3.3 first bullet: "(`D/owner-forks.md:69`)" → "(our reading of `owner-forks.md#decided-beyond-fishing-2026-12-01`)".
- **kp.10** §4.1 lead: "Every level pays a **Glimmer purse** of 10 × L, and the rank levels 10 / 20 / 30 / 40 / 50 pay
  100 × L instead: 26,240 Glimmer in all." → "Every level pays a **Glimmer purse** of 10 × L: 12,740 Glimmer in all [I]. A
  milestone level's larger purse is its choice's Purse (§4.4)." (D10)
- **kp.11** §4.1 ladder rows. Levels 10, 20, 30, 40: delete the colour words ("in green", "in blue", "in purple", "in
  orange") and the Heritage Reef stage. Level 14 gains "(round 3, Q2)". Level 35: "(`D/depths-and-shores.md`, not yet
  written)" → "(depths-and-shores.md §3.1, after v1.0)". Level 50 → "**Grand Keeper**: cap title, choice. Level 50 is the
  end: pick-1-of-3 comes only at milestone levels (`brief.md#decided-lean-ups-2026-12-01`)."
- **kp.12** §4.2. "Names" bullet → "ui-style.md's Talents tab still names the GDD's trees; the rename goes to the owner as a
  binding-guide amendment (round 3, Q7)." Table: Tall Tales "rumours last 1 day longer a rank (3) [K56]" → "one more rumour
  may hold at once, a rank (3) (K64)"; delete "Stallholder: +1 stall slot (1) [K56]"; Decorator's Eye "(2)" → "(3)", so
  Aquascaping tier 3 keeps 6 ranks; rename the tier-5 "Showcase" to "Trophy Hall". Re-check that every tier still holds 6
  ranks and every tree 31.
- **kp.13** §4.3. Keys bullet: "A deed whose key is not yet met … waits with its key shown in the tracker." gains "A deed
  also waits for its rung: chambers arrive in R6 (gdd.md §14)" (CON-25). Shore bullet: "(`D/brief.md:114`; there is shore
  material …)" → "(the owner's ask: depths-and-shores.md:7; after v1.0)" (DEC-38). Economy bullet: "The Path adds up to 53,740 Glimmer: 26,240 from purses plus 27,500 if every
  milestone purse is taken" → "The Path adds up to 40,240 Glimmer: 12,740 from purses plus 27,500 if every milestone purse
  is taken [I]"; "`tools/pacing.lua` must re-check K69" → "`tools/pacing.lua` re-checks the one-time finish against 90 h
  at every C (K115)".
- **kp.14** §4.4. "When": cite `brief.md#decided-lean-ups-2026-12-01`. Keepsake: "a decor piece or set, or a chamber frame trim. Each
  keepsake also has another source: the stall, a Codex star or a Feat." → "a decor piece or set. A keepsake is a piece the
  stall also sells, so it is a free stall piece, never a second home (consolidation D23)."; delete "Trim art needs client
  probe P7 (`D/gdd.md:959`)." (trims come only from Feats and reputation: D21). "On screen": re-point its ui-style citations (kp.24).
- **kp.15** §4.5. "Titles": replace everything from "Feat titles come from meta-Feats" to the end of the bullet with "Every
  other title is a Feat reward listed in feats.md §5. You wear one title, chosen in the Path window header
  (`keeper.title`), and guildmates see it through HELLO (gdd.md K67)." (D34, D35). "Colours and frames": replace "Each rank
  title shows in its rank's quality colour, climbing white → green
  → blue → purple → orange → artifact gold …" with "Rank titles show in one Blizzard title colour; quality colours mean
  item quality only (ui-style.md:115)" (D14; V56). Heritage Reef bullet and its four sub-bullets → "The Heritage Reef grows on
  Feats point milestones (feats.md K208)." "K55's +2 talent points at 60 Tidemarks retire with the track. Fork 5 covers the
  relocations." → "K55's +2 talent points retire (round 3, Q2)."
- **kp.16** §5.1 "Style guide" bullet: "It is offered to the consolidation pass as a new component row." → "The proposed
  tracker row goes to the owner (round 3, Q7)."
- **kp.17** §5.2 "The XP bars": the Wayfarer bullet → "One line in the Keeper bar's tooltip shows banked XP from both
  pools, for example "Banked: 340 XP (Wayfarer 220, night 120), paid beside your catches" (consolidation D8). It is not an
  on-screen meter (`brief.md#decided-lean-ups-2026-12-01`)."
- **kp.18** §5.3: "Keeper +46 XP (Wayfarer +44)" → "Keeper +46 XP (banked +44)". Login ledger clause: "Wayfarer: 380 XP from
  your travels waits for your next catches." → "Banked: 380 XP from your travels and the night waits for your next
  catches." (one clause for both pools).
- **kp.19** §5.4. Feats tab: delete the "**Flag for the consolidation pass:** …" sentence (resolved: the bar aims at the
  next point milestone, feats.md §8). Talents tab: delete its flag (→ Q7). Data: "`keeper = { xp, level, talents,
  respecFeeAt, bank, offers = { [level] = { k, p, v, taken } }, bountyXP }` and `feats = { [featId] = serverDay }` replace
  `tidemarks` (…)" → "`keeper = { xp, level, talents, respecFeeAt, bank, offers = { [level] = { k, p, v, taken } }, title }`;
  `title` is the one worn-title slot. Feats keep their own table (feats.md §10). It ships with R2's account schema bump
  (consolidation.md §4.3)."
- **kp.20** §6 K-table. K101: kp.5's totals. K103 → "Superseded by feats.md K201 (points) and K203 (3 XP a point)." K104:
  append "Its tooltip line, trip clause and login clause also show idle reflection (K305); each pool keeps its own draw
  (consolidation D8).", and its "(dishes, quests, boss kills)" → "(quests, boss kills)". K105: "Recurring ceiling 1,360
  a week" → "Recurring ceiling 900 a week, and 1,260 once R9 adds raid bosses (P30)" (consolidation D9); append "Reset with the week, as weekly orders do."
  K106: "Glimmer 10 × L, or 100 × L at levels 10 / 20 / 30 / 40 / 50 (26,240 in all)" → "Glimmer 10 × L (12,740 in all)". K109 → "The croaker joins at level 14 (round
  3, Q2; interim option C). The Reef and the old titles are Feats point milestones (feats.md K205, K208). The +2 talent
  points retire." K112: "XP with the Wayfarer share" → "XP with the banked share". K114 → "Retired: the Keeper's Bounty broke
  `brief.md#decided-lean-ups-2026-12-01` (pick-1-of-3 only at milestone levels). Level 50 is the end, and lifetime XP past
  it shows on hover (DEFAULT: consolidation §7.2, V25)." K115 → "Purses up to 12,740, plus milestone purses up to 27,500,
  plus the deeds' slots.
  `tools/pacing.lua` re-checks the one-time finish at every C. If it comes before 90 played hours at any C (our guard on the
  decided roughly 1.5-3 months: `owner-forks.md#decided-session-length-2026-12-01`), the four later chambers' paid tiers
  rise until it clears."
- **kp.21** K113 targets: add "9. Every target holds with release off: pacing never assumes the player releases Reserve
  fish (consolidation D55). Release off may move the C = 30 cap past target 6's 170 days (163 days × 314.0 / 288.9 ≈ 177
  [I]). `tools/pacing.lua` checks this when K101 lands; a miss retunes K101's coefficient or target 6's window, never
  assumes a release." Target 6's "(K69)" stays.
- **kp.22** "Forks for the owner" → "Forks: where each went", with eight one-line items: 1 Wayfarer bank: A is the default
  (consolidation §7.2). 2 Curve: A, from R1 (§7.2). 3 Chamber deeds: A; C is struck because it takes the C = 120 finish under
  the 90 h guard (§7.2). 4 Milestone choices: A (§7.2). 5 K39's rewards: merged with feats.md forks 2 and 4 into round 3's
  Q2 (interim option C); option B's "against `D/brief.md:121`" is withdrawn, because the decision rules out a separate deed
  track, not thresholds on the one list. 6 Holiday and guild XP: the holiday half is settled by
  `owner-forks.md#decided-ground-rules-2026-12-01` (no XP); the guild half stays A (§7.2). 7 After the cap: A, the
  Keeper's Bounty, is struck by `brief.md#decided-lean-ups-2026-12-01` (pick-1-of-3 only at milestone levels). B is the
  default: level 50 is the end, and lifetime XP past it shows on hover (§7.2, V25). C (raise the cap with the Shore) is
  parked until the Shore. 8 Goal tracker: A (§7.2).
- **kp.23** Sweep: every owner decision cited by line becomes its full anchor (DEC-36). `D/brief.md:107-110` →
  `brief.md#decided-lean-progression-2026-12-01`; `:121-125` → `#decided-lean-ups-2026-12-01`; `:86-88` and `:81-88` →
  `#decided-level-progression-2026-12-01`; `:99` → `#decided-blizzlike-ui-2026-12-01`; `D/owner-forks.md:9-15` →
  `#decided-tank-scope-2026-12-01`; `:69` → `#decided-beyond-fishing-2026-12-01`; `:100-101` →
  `#decided-ground-rules-2026-12-01`; `:107-114` → `#decided-food-pantry-2026-12-01`; `:129-133` →
  `#decided-session-length-2026-12-01`; `:135-138` → `#decided-orders-cadence-2026-12-01`; `:140-143` →
  `#decided-rested-spend-2026-12-01`. "As the owner decided" and "As decided" keep their anchor beside them.
- **kp.24** Sweep: re-point the stale ui-style citations (F-42): uis:163 → 156; uis:164 → 157; uis:169 → 162; uis:268 →
  261 (the glowing claim button); uis:170 → 268 and 433 (sound 878); uis:284 → 277; uis:281 → 274; uis:279-282 → 272-275;
  uis:270-277 → 263-270; uis:350 → 343; uis:417 and 426 → 412; uis:435 → 432; uis:436-439 → 429-438; uis:443 → 440;
  uis:445-452 → 442-449; uis:99 (for "font objects only") → uis:84 and 404; uis:193 and 254-290 → 186 and 247-283;
  uis:209-214 → 196-205.
- **kp.25** Sweep: "pillar 1: `D/gdd.md:87`" → "design rule 1 (gdd.md §2)". "`D/depths-and-shores.md` does not exist yet"
  (How to read) → "`D/depths-and-shores.md` now exists". Apply §4.5's renames (point milestones; "Feats" for Tidemarks).

### 6.3 feats.md (Feats)

- **feats.1** How to read: "The purist pitch (P)" → "(PUR)", and every "P:n" citation → "PUR:n". "K201-K213 this file's
  (§11). P1-P32 are the GDD's and DS's probes." → "K201-K299 is this file's block, K201-K213 in use (§11). Probes are
  P1-P51 (consolidation.md §4.2)." Alias table: rule 9.
- **feats.2** Summary, under Q2's interim. "A **22-rung milestone ladder**" → "**19 point milestones**". The "152 entries"
  bullet → "**155 entries**: 123 scoring feats in 8 categories (9 of them metas), 21 chapter feats in Seasons, Guild Waters
  and the Night Watch, and 11 Feats of Strength. They total 1,730 points, 1,560 of them in the reachable base [I]. All 59
  K58 deeds survive." The "Every rung changes something" bullet → "Every point milestone changes something you see or use:
  the Heritage Reef's 6 stages, 3 titles, a toy, two lighting moods, two chamber trims, a Codex cover, the Standard, a
  vista, a bubble column, a waterfall, the Restock School and a rare visitor. None carries power (round 3, Q2; interim
  option C)." The "Power is K39's budget" bullet → "Power lives on Keeper levels (round 3, Q2): the croaker joins at level
  14, and talent points come only from levels (keepers-path.md K106, K109). Feat points pay Feat XP (K203) and looks.
  Chapters carry zero points of their own (F-51)." Pacing bullet: delete "to the croaker on day 5". Lean bullet: "Each feat
  gets one toast" → "Feats of 10 points or more get a toast; 5-point feats get a trip-summary line".
- **feats.3** §1. Principle 1: delete the KP:373 sub-bullet; add "Feat points carry no power (round 3, Q2)." Principle 5 →
  "**Feats carry no power** (round 3, Q2; interim option C). Feat XP (K203) is their one effect on progress, and seasonal
  content never scores (§3)."
- **feats.4** §2 "Chapters": "Seasons, Guild Waters, and the Night Watch hook" → "Seasons, Guild Waters and the Night Watch
  (§3.9)".
- **feats.5** §3, after the Signals table and its "A tier series" line, add two short paragraphs. "**Seasonal content
  scores nothing.** Seasonal fish (K6), holiday decor and holiday visitors never advance a scoring feat; they count only in
  the Seasons chapter (`owner-forks.md#decided-ground-rules-2026-12-01`). Night Watch finds and visitors count only in the
  Night Watch chapter." "**When a category opens.** Each category opens with the rung that ships its content (R2 unless a
  row says otherwise). A feat whose content ships later is ◇ until that rung (consolidation.md §4.4)."
- **feats.6** §3.2 Codex: heading "19 feats · 365 points" → "17 feats · 350 points". Delete CX17 (D33) and CX18 (D26),
  and the Signals table's RU row, which only CX18 used. CX7-9: "A Depths page's ★★ counts, since it is fishing (DS K77)" →
  "A Depths page's stars never count (depths-and-shores K77)".
- **feats.7** §3.3: heading "Specimens" → "Rarities" (D62).
- **feats.8** §3.7 AZ8: criteria "Log out resting on 10 different server days, in any order. It is never a streak" → "Log
  out resting in 10 different zones (an inn or a city)"; signal "IN" → "IN, Z (P9)". Fix §11's K58 note: "10 nights in an
  inn" becomes 10 zones.
- **feats.9** §3.8 Depths: heading → "18 feats · 250 points". Add under it: "DP20 Relic Hunter opens at R7 with K65's plain
  relic sets; every other row opens with the Depths (R9: round 3, Q3) and is ◇ until then." Lead
  bullets: "they bank XP (DS K85)" → "they bank XP (K203)". Delete DP2-4 (Sounded I-III). DP8 → "Ten Deep Waters | 25 | 10
  Depths pages at ★★★: a Depth Legend or a home-page Lunker (depths-and-shores K77). "%s of the Deep Waters" | C, T".
  DP15, DP19: unchanged.
- **feats.10** §3.8 DP1's signal: "S ↺" → "S; ↺ through E (P27): a pre-install clear of a dungeon whose end boss is a page
  boss implies a sighting" (F-46).
- **feats.11** §3.9 Guild Waters: GW1 "Visit 5 guildmates' showcase chambers" → "Visit 5 guildmates' shared chambers".
- **feats.12** §3.9: add the **Night Watch** chapter after Guild Waters (zero points, 0 XP, outside every meta, point
  milestone and power count; no feat counts hours watched or nights in a row: idle-progression.md K303-K313). Its prefix is
  WT, because idle-progression and desktop-companion use "NW" for night-watch.md:

  | # | Feat | Criteria | Signal |
  |---|---|---|---|
  | WT1 | First Bell | Ring a bell in the watch | T |
  | WT2-3 | Night Visitors / The Whole Night Roster | Meet 3 night visitors / every one on the roster | T |
  | WT4-5 | Night Notes | 10 / 25 Night Notes | T |
  | WT6 | Every Memento | Every night memento | T |
  | WT7 | A Legend's Tale | A Legend's night tale | T |
  | WT8 | Full Glow | The Heritage Reef's night glow reaches its fourth step (K208) | T |
  | WT9 | **Lamplighter** (chapter meta) | WT1-WT8. Title "%s the Lamplighter" | T |
- **feats.13** §3.10 Hooks: delete the Night Watch row. The Shore row: "With its village and settler feats" → "With its
  settler feats and the village set"; its signals are C and T (the king tide is sim state) (F-53). Add to Gahz'ranka's line
  in §3.8: "signal E; probes P26 and P30".
- **feats.14** §3.11. Credit (K204): end with "After the Depths ship, a credited end-boss kill also grants that boss's
  likeness and relic piece (depths-and-shores.md §2.9). One scan in `Adapters/Credit` serves every doc. E credit is dungeon
  clears only (instance-signals.md:206)." The 135-point maximum stands [I]; delete the sentence "The croaker's rung sits
  at 200 (K207 item 5)." and "(K207 item 5)" wherever else it appears.
  Totals bullet → "155 entries and 1,730 points [I]. The reachable base is 1,560: fishing and tank 1,270 (the six water
  categories and the Depths' fishing feats), the Azeroth feats 160 and the Depths' kills and sightings 130. ◇ feats hold
  170. For v1.0 (R1-R7), with the Depths after v1.0 (round 3, Q3), the reachable base is 1,355: fishing and tank 1,185,
  Azeroth 160 and DP20's 10 [I]. K205's thresholds must be re-tuned to that: today's top, 1,100, is 93 % of v1.0's fishing-and-tank
  points, above K207's 90 % line [I]."
- **feats.15** §4: heading "The milestone ladder" → "Point milestones". Rules: "rung" → "point milestone" throughout. In
  "Looks are options", delete "and the croaker". "The Heritage Reef … It costs K36's flat 8 Comfort and belongs to no set."
  → "It is display decor: no Comfort and no set (K36)." Ladder table: delete old rows 6 (the croaker), 12 and 19 (+1
  talent point); renumber the rest 1-19 in order; keep the thresholds until `tools/pacing.lua` re-spaces them for v1.0
  content (K207). Tag the hours column "[I], before re-spacing", and add under the table: "Interim: the cuts widen two
  gaps. 480 → 610 is 13 h at C = 40, more at C = 30 [I]. 900 → 1,000 is 19 h at C = 40 on the owner's path and 21 h for
  the pure angler, over K207 item 3's 14 h. `tools/pacing.lua` re-spaces the thresholds before R2's Feats slice." Swap
  the two trims (F-49): new 7 (300) is the gold trim, Blizzard's `Dialog` nine-slice (UIS:387); new 18 (1,050) is the
  Feat trim, wood border 130672 (P7). New 16
  (900, the hammerhead) → "makes its first visit when the milestone is crossed, the next time a chamber is on view, and its
  Visitors' Log entry appears at once; it then joins the pool at the rare weight. Before R6 it reads "arrives with R6
  Ecosystem"" (F-48). New 13 → "The Restock School". New 10, the Standard → "the crest's banner frame (file 1093802 …) with
  its first emblem, "the Journeyman's Hook" 236573 (UIS:187). It hangs in the Keeper's Path header beside your worn title
  and, for guildmates, on your Guild Waters card, visits and brag tokens" (D22, F-50). New 19 → "K39's last title, "%s the
  Reefwarden" until the owner names it (round 3, Q9)". Add a Fallback column: 4 and 14 (lights) fall back to a water-tint
  preset if P3 shows scene light does not reach actors (UIS:380); 11 (vista) and 18 (wood trim) to a light-and-tint mood of
  the same name; the Reef, toy, bubble column and waterfall to decor icons; the Restock School to faint icons; the visitor to
  a sprite. The "Fallbacks" list's "Unaffected" line → "**Unaffected** by either fallback: titles, the gold trim, the
  cover and the Standard." The wood trim is now P7-gated with a fallback, and no point milestone carries power.
- **feats.16** §4 pacing and targets. Delete "The croaker comes on day 5 …" and "The talent points come on days 22 and
  49." Tag the top's "128 h" line "[I], before this pass's cuts; `tools/pacing.lua` re-checks it". "crosses rungs 1-3
  silently and reaches the croaker in session 2" → "crosses point milestones 1-3 silently". "After the top, the bar aims at
  the nearest unearned meta, and the Keeper's Bounty (K114) carries on." → "After the top, the bar aims at the nearest
  unearned meta." K207 targets: delete item 4 (power order) and item 5 (pre-install credit and power), and renumber.
- **feats.17** §5. "What a meta pays: a title, an emblem for DS's crest and the Standard, and one keepsake." → "What a meta
  pays: a title, an emblem for the crest, and one keepsake. Decor keepsakes are display decor (K36)." Livery bullet: "clear of
  DS's boss liveries" → "under gdd.md §6.8's one definition". Titles bullet: "You wear one title, chosen in the Keeper's
  Path header." → "You wear one title, chosen in the Keeper's Path header from every title you have earned: the Keeper
  ranks (keepers-path.md §4.5) and every Feat title (`keeper.title`)." Add a crest bullet: "**The crest.** One emblem you
  pick from those earned: meta emblems from R2, and complete Reliquaries' and raids' emblems after the Depths ship. It shows
  in the Keeper's Path header and, for guildmates, on your card and in visits." Meta table, GW6: "for your showcase chamber,
  which guests see" → "for your shared chamber, which visiting guildmates see". "Folded" list: "The Standard and the crest
  become one banner." → "The Standard is the crest's banner frame."
- **feats.18** §6. Lead: "Each stays earnable by anyone, forever: no realm firsts, …" → "Each stays earnable forever: no realm
  firsts, no first-N, no dates. FS2 needs addon messages, which Trial and Veteran accounts cannot send (forever-api.md:287)."
  (F-55) FS1: delete "; DS's regalia stay that title's reward". Delete FS8. FS12: "DS's zero-point feat" → "the pole's one
  recognition; there is no plaque".
- **feats.19** §7 → "What Feats change". Lead → "Feats carry no power (round 3, Q2; interim option C): Keeper levels hold
  it (keepers-path.md). Seasons, Guild Waters, the Night Watch and Feats of Strength pay 0 XP." Table: delete the croaker
  and +1 talent point rows. Feat XP row → "3 Keeper XP a point | at most 5,190 XP for the whole list (1,730 × 3 [I]), about
  5 % of K101's 105,879 | Water and Depths fishing feats pay at once; Azeroth and Depths kill feats bank (K104); chapters
  and Feats of Strength pay 0" (F-47). Ray seer row: add "(round 3, Q5)". Decor row's middle cell → "They are display decor:
  no Comfort, no mood floor (K36)". Bullets: delete "Veterans …" and "Ordered …"; the kept bullet → "**Never from
  chapters.** Holidays, guild play and idle watching pay 0 XP (KP §3.2)."
- **feats.20** §8. Mock-up's bottom line "next 550: +1 talent point" → "next 610: vista "Angler's Rest"". "Milestones view"
  → "Point milestones view"; "the 22 rungs" → "the 19 point milestones"; delete "Power rungs say "power" in words." Toast:
  "**One toast per feat,** one on screen at a time, queued (UIS:419)." → "**Toasts for feats of 10 points or more,** metas,
  Feats of Strength and crossed point milestones, one on screen at a time, queued (UIS:419). A 5-point feat gets a
  trip-summary line and a login-ledger clause instead." "A crossed rung is the toast's last line ("Milestone 550: +1 talent
  point")" → "A crossed point milestone is the toast's last line ("Milestone 610: vista "Angler's Rest"")". Reef growth's kit
  6375 joins P5's kit list.
- **feats.21** §9. HELLO: "about 3 B on top of DS K87's crest and Depths count, within K67's estimates" → "(gdd.md K67:
  one HELLO change)". "The Aquarists tab gains a sortable Feat-points column." → "The Guildmates tab gains a sortable
  Feat-points column, its header badged "self-reported"." Replace the FEATS-message and Rate bullets with "**Comparison
  rides VISIT.** A VISIT request can ask for Feats; the reply adds a bitfield over the stable feat IDs (155 bits, about 26
  base64 characters), the total, the title, the crest and three featured feats, at VISIT's rate (gdd.md K67). There is no
  separate FEATS message." "Pinned feats. You pin up to 3 feats." → "**Featured feats.** You feature up to 3 feats." "showcase
  chamber" → "shared chamber". Fallbacks: "comparison shows HELLO's summary only" gains ", labelled
  (`owner-forks.md#decided-social-fallback-2026-12-01`)" (DEC-9).
- **feats.22** §10. `show = {…}, -- showcase` → `featured = {…}, -- featured feats`. Delete `title = titleId, -- worn title;
  the crest stays DS's field`; add `crest = emblemId, -- the one crest (§5)`; the worn title lives in `keeper.title`
  (keepers-path.md §5.4). Modules: "`Adapters/Deeds` reads SK, Q, R, E, TI and ST." → "`Adapters/Credit` reads SK, Q, R, E,
  TI and ST: one scan with one per-character marker, for every doc." Migration bullet → "`feats` ships at R2's account schema
  bump with a test. No older shape ever shipped, so nothing migrates (consolidation.md §4.3)." Size: "about 152 × 20 B" →
  "about 155 × 20 B".
- **feats.23** §11 tables. K39 row → "superseded | K205, K208; the croaker → keepers-path K109 (round 3, Q2)". K55 and K106
  row → "46 from levels (round 3, Q2)". K59 row → "the croaker at Keeper level 14 (keepers-path K109; round 3, Q2)". K109 row
  → "amended | the Reef → point milestones; "Aquarist" → point milestone 3; the top title → point milestone 19; the croaker
  stays at level 14 (round 3, Q2)". DS K85 row → "amended | rescaled to 5 / 10 / 25; they score toward the point milestones
  (Feats fork 3 A: consolidation.md §7.2); depths-and-shores K85 points here". DS K87 row → "the crest moves here (K209):
  one emblem from earned meta, Reliquary and raid emblems; point milestone 10 adds its banner". HELLO row: "K212" → "gdd.md
  K67". K202 → "155 entries: 123 scoring feats in 8 categories (9 metas, 9 ◇), 21 chapter feats (3 metas), 11 Feats of
  Strength. 1,730 points; reachable 1,560; fishing and tank 1,270; v1.0's reachable base 1,355 [I]". K204: add "and, after
  the Depths ship, a credited end-boss kill's likeness and relic piece; one scan in `Adapters/Credit`". K205 → "19 point
  milestones at 30 / 60 / 100 / 140 / 170 / 250 / 300 / 360 / 420 / 480 / 610 / 670 / 730 / 790 / 850 / 900 / 1,000 / 1,050 /
  1,100, until `tools/pacing.lua` re-spaces them for v1.0 content (K207). Granted at once, stored, never revoked, never a
  choice. The top title is the owner's to name (round 3, Q9; interim "%s the Reefwarden")." K206 → "Retired while round 3's
  Q2 interim stands (option C): no point milestone carries power." K207: "The seven invariants" → "The five invariants".
  K208 → "6 stages at point milestones 1, 5, 8, 12, 15 and 19. Display decor: no Comfort and no set (K36); at most 4 actors
  (K34); Brookwater first, and movable. In the watch, first-time night finds light it at night in four steps, at 1 / 8 / 20
  / 35 finds, with sparkle motes 3184514 (wow-assets.md:401) at the last (absorbs idle K312)." K211 → "UIS row 19. Toasts for
  feats of 10 points or more, metas, Feats of Strength and crossed point milestones; 5-point feats go to the trip summary
  and the login ledger. One on screen; held feats come out as one batch toast; credit from before install never toasts.
  Option: All / Milestones only / Off." K212 → "Superseded by gdd.md K67 (one HELLO change, one VISIT change; no FEATS
  message)."
- **feats.24** "Forks for the owner" → "Forks: where each went": 1 denomination: A is the default (consolidation §7.2). 2
  and 4, power and the Reef: round 3's Q2 (interim option C). 3 what carries points: A (§7.2). 5 the top: under Q2's
  interim, 19 point milestones whose thresholds `tools/pacing.lua` re-spaces. 6 the top title: round 3's Q9 (interim
  "%s the Reefwarden").
- **feats.25** Sweep: "rung" for a ladder step → "point milestone"; release rungs (R2, R6, R8) stay. "Milestones view" →
  "Point milestones view". Apply §4.5's renames.

### 6.4 depths-and-shores.md (the Depths and the Shore)

- **ds.1** How to read. "New codes. Constants K71-K93 (§6)" → "This doc's block is K71-K100, K71-K93 in use (§6)"; the
  probes line: "P23-P32 (§7.2), as amended by consolidation.md §4.2". "fetched by the research topics on 2026-12-01" →
  "fetched by the research topics or the design pitches (UM, FAC), all from wago.tools for 1.60.1.71139" (F-60). Alias
  table: rule 9.
- **ds.2** Summary. Replace bullet 2 ("Bosses become tank members four ways …") with "A boss joins the tank one way: its
  **likeness**, placed in a chamber or, unplaced, visiting through the visitor roll. Bosses and rares without a likeness
  lend **liveries** to companions you already run. None is an owned fish." Bullet 3: delete the Wake sentence. Bullet 4
  ("One ladder, two views …") → "Each water instance gets a page in the Codex's Depths world. Its stars are fishing stars:
  ★★ for 25 catches in its water, ★★★ for its Depth Legend or a home-page Lunker. Boss progress shows as portraits on the
  page and as Reliquary pieces." Bullet 6 → "**Rare cosmetics with honest odds:** vistas (each instance's relic backdrop),
  boss rings, crest emblems and the Angler's Camp. Real drops get kill-count floors, shown on hover
  (`brief.md#decided-lean-ups-2026-12-01` for the hover)" (DEC-43). Bullet 7 → "**Lean.** No currency, meter, window,
  timer, daily or cooldown. New here: likenesses, Reliquaries and the Shore. The rest are data rows on surfaces the GDD has
  (the visitor table, the Codex, Feats, the Trophy Wall)." Bullet 8: "one expansion after v1.0" → "after v1.0 (R11-R12)",
  and "crabs, turtles, frogs and crocolisks" → "crabs, turtles and crocolisks" (D3).
  Bullet 9 → "**After the Shore**, expansions follow one template (§4)." Bullet 10 → "**Forks** are resolved in
  consolidation.md §7; round 3's Q3 asks when the Depths ship." In bullet 1, "fishing crowns everything they give" → "fishing
  tops everything they give".
- **ds.3** §1. Item 3: "Its page's Silver and Gold, its mark, its Wake, its Depth Legend and its Lunkers" → "Its page's
  stars, its mark, its Depth Legend and its Lunkers". Item 5: "Reliquaries per instance, a Hall of Depths, Feats with titles,
  vistas and boss rings" → "Reliquaries per instance, Feats with titles, vistas and boss rings". "How fishing stays central"
  heading's citation → "(`owner-forks.md#decided-beyond-fishing-2026-12-01`: other activities are inputs, not replacements;
  "never required" is the GDD's DEFAULT, gdd.md:563)" (DEC-41). Its item 4: delete ", and the Wake is spent only by
  catches". Its item 5: "and can earn a Gold-framed plaque for a boss they have never fought: …" → "and can reach every
  page's ★★★ without fighting its bosses". "What the Depths never do": "roll anything with odds hidden from the player" →
  "roll anything without the decided bad-luck protection" (DEC-42). Decisions table: the gdd-plan row adds "; v1.0 keeps the
  GDD's plain K65 sets (round 3, Q3; interim B)"; the away row → "Nothing else runs offline; only the bounded watch counts
  (idle-progression.md). Boss content adds no idle income. The in-game Watch view shows placed likenesses; the companion
  shows them only if its export carries them and our own art exists, which is not in its first version" (DEC-5, CON-26);
  the social row: "The showcase rides on" → "The social side rides on"; the catch-types row → "Fished trophies count on the
  Trophy Wall; loot and kill recognitions are Feats of Strength".
- **ds.4** §2.0 Timing: delete "· Abyssal Wake 25" from the example line.
- **ds.5** §2.1 lead: "(Pillar 1, GDD:87). Bosses join the tank in six forms, none of which …" → "(design rule 1, gdd.md
  §2). A boss joins the tank as one form, its likeness, in two states: placed, or visiting. None …". Table: keep Likeness;
  the Apparition row's name → "Likeness, visiting (was the apparition)"; Livery row's "How you get it" → "a sighting or a
  loot receipt with a floor, for a boss or rare with no likeness"; delete the Gill row (Gill is a row of the livery table);
  "The court and the sea's named" row → "Relic visitors and sighted rares | a placed Reliquary; a sighted open-water rare
  that lends no livery | rows of the one visitor table (gdd.md K30), tagged relic or sighting | the K30 gift only | the
  roll; `UnitCreatureID` · P28"; delete the Guests row.
- **ds.6** §2.1 Likenesses. "Whether a boss may live in a chamber at all is **fork 1**." → "A likeness may live in a chamber
  (fork 1 A, the default: consolidation.md §7.2)." "**Held until screenshots settle them:**" → "**Held until P32 settles
  them** (the owner compares 129945 and 143898 in `/aquarium models` and reports which the live boss uses):".
- **ds.7** §2.1 Homecoming (K75): "while the relic banner (§2.4) names what the run recovered. The beat lasts at most 4 s
  and a click ends it, as UIS row 20 does (UIS:162; UIS:442-449). The run's other new likenesses join unplaced, are named in
  the banner, and visit later as apparitions." → "while a row-18 toast names what the run recovered. The arrival's motion
  lasts at most 1.5 s (ui-style.md:498), and a click ends both. The run's other new likenesses join unplaced, are named in
  the toast, and visit later."
- **ds.8** §2.1 "Apparitions, acts and incursions" → "Visiting likenesses and acts". Apparitions bullet: "Unplaced likenesses
  visit through the existing roll …" stays; "apparition" → "visiting likeness" here and wherever it means that. Acts
  bullet: "four data rows" → "three data rows"; delete the Ward act; add "Turtles act by animation only." Delete "The Lunker
  call" bullet and the "Incursions" bullet (D18).
- **ds.9** §2.1 liveries table. Turtle steward: delete "Ghamoo-ra 5027 and Kresh 5126 (kills);". Murloc gleaner: delete
  "Gelihast 1773, Cookie 1305 and Mutanus 4088 (kills);". Tide spirit: "Hydrospawn 5489, Viscous Fallout 5497 and Noxxion
  11172 (kills)" → "Noxxion 11172 (kill)". Delete the Kelp tender row. Under the table add "A boss with a likeness lends no
  livery, so one boss never shows twice on one screen (gdd.md §6.8)."
- **ds.10** §2.1 Gill and the cheer: keep both, as livery animation data (P24). In the cheer paragraph, "slotted boss
  liveries" stays.
- **ds.11** §2.1 "The court" → "**Relic visitors** (C6). A placed Reliquary unlocks its instance's creatures as relic-tagged
  rows of the visitor table (gdd.md K30) for that chamber. A display that is already a resident's body, a companion's or a
  likeness keeps that role (consolidation.md D3)." Blackfathom list → "naga 4762, a siren (ID TBD from wow-assets.md),
  turtle 5026": makrura 2835, turtle 1244 and threshadon 2836 leave it, and siren 4982 stays Lady Vespira's. The Drowned
  City list's "naga 4763" → "a naga (ID TBD from wow-assets.md)": 4763 is the GDD's base visitor. The other lists stand.
- **ds.12** §2.1 "The sea's named": "logs a sighting with its portrait in the Visitors' Log; from then on it can visit at
  half an apparition's weight (K84)" → "logs a sighting in the Visitors' Log; from then on it is a sighting-tagged row of
  the visitor table, at half a visiting likeness's weight (K84)". After it, add "A rare that lends a livery (§2.1's table)
  unlocks it and never visits, so one rare never shows twice; §5's open-water sightings row already lists only the four
  that visit (consolidation.md D3)." "because outdoor kill credit is untrusted (SIG:74) [V]" → "because outdoor kill credit is
  unprobed (SIG:74 holds no open-world data) [I]: P28" (F-56).
- **ds.13** §2.1 The Lurker of the Drowned City: delete "Driving it off 25 times mounts a jaws plaque for show (icon
  463487: MID:18599)."
- **ds.14** §2.1: delete the "Guests" paragraph (D43).
- **ds.15** §2.2: "**Catches inside count at catch time** (fork 2 A)." → "**Catches inside count at catch time**
  (`owner-forks.md#decided-tank-scope-2026-12-01`: every character's catches feed the one tank). Depths pages and Depth
  Legends are DEFAULT extras (fork 2 A: consolidation.md §7.2)."
- **ds.16** §2.3: heading → "The Depths world of the Codex". Delete the "★ Sounded" bullet. "★★★ Crowned" → "★★★ Legend".
  Replace the bullet "★★ and ★★★ pay K12 at the home page's band … re-checks K69" with "★★ and ★★★ pay no K12, because their
  catches already paid on the home page. They count only toward the Depths feats (feats.md §3.8)." In "On the page",
  ", its Reliquary, its plaques and, on hover, its Wake" → " and its Reliquary", and add "A boss's notable drops show as
  icons on its page, for show; the addon reads only your own loot receipts. Blackfathom's Sapphire of Aku'Mai 16784 and
  Fathom Core 16762 are quest items (instances-and-bosses.md:203), not boss drops, and are not listed."
- **ds.17** §2.3 table: each "species TBD from a P26 capture" and "species TBD from a capture" → "item ID TBD from a P26
  capture" (F-62).
- **ds.18** §2.4. Relic sets: after "a theme (backdrop and light), 2 decor pieces and a visitor", add "An instance's
  first-entry vista is its relic theme's backdrop, and a complete Reliquary's light is its relic theme's light." Vistas: "as
  a chamber backdrop, beside the zone postcards" → "as its relic theme's backdrop". Delete "**Fathomlight**". Emblems: "A
  complete Reliquary unlocks a corner emblem on its chamber's trim" → "A complete Reliquary unlocks its emblem for the crest
  (feats.md §5); emblems never go on chamber trims". Delete "The relic banner (C10)". Replace "The regalia ladder (K86)" and
  its table with "**Reveals** follow the GDD's rule by event (gdd.md §6.1; ui-style.md rows 18-19): a likeness or a complete
  Reliquary gets a row-18 toast, everything else the run's summary line, and credit from before install one login-ledger
  line (feats.md K204). Quality colours mean item quality only (ui-style.md:115)." Signals line: delete "banner atlases".
- **ds.19** §2.5. Delete the Hall of Depths bullet and the Spoils shelf bullet (moved to the page: ds.16). Angler's Camp:
  keep the camp set and its floor; delete its plaque (FS11 recognises the blueprint). Lord Angler's pole: "a plaque and a
  zero-point Feat" → "a zero-point Feat (feats.md FS12)"; "(FF:116)" → "(IB:211)" (F-65). Delete the Master Angler regalia
  bullet. "**Raid crowns** (C5, B33). A raid's first kill pins its emblem (…) to a chamber trim and offers its vista" →
  "**Raid emblems** (C5, B33). A raid's first kill unlocks its emblem for the crest (`Raid` atlas: ATL:2264) and offers its
  vista as a backdrop preset. The crest and the raid's feat, DP19, are feats.md's (§5, §3.8)". Titles: "Forever's 42 titles (CT:1-42)" → "Forever's 41 titles (CT:2-42)" (F-64).
- **ds.20** §2.6: replace the section body (the table and the 39-point paragraph) with "The Depths category lives in
  feats.md §3.8: 18 feats on WoW's 5 / 10 / 25 points. Kill and sighting feats bank their XP in the Wayfarer bank (feats
  K203). Its titles are cosmetic. The blueprint and the pole are Feats of Strength (feats.md §6)."
- **ds.21** §2.7. "Three roads to one ceiling" → "Two roads to one ceiling": delete road 2 (the Wake) and renumber. Delete
  "The line calls its master" bullet; K73's ×3 weight after a line's first matched pair stays. "Five boss marks, Seafoam
  and the four roadmap marks (§4) use 10 of the 14 free values, leaving 4" → "Five boss marks and Seafoam use 6 of the 14
  free values, leaving 8 [I]". Signals: delete "kills from §2.0 for the Wake (P26);".
- **ds.22** §2.8: heading → "The social side". Crest bullet → "**Crest emblems** (C30). A complete Reliquary's emblem and a
  raid's emblem join the crest's choices; feats.md §5 owns the crest. HELLO's Depths count rides gdd.md K67." "Visit a
  Reliquary": "about 8 B (K87)" → "(gdd.md K67)"; "showcase chamber" → "shared chamber".
- **ds.23** §2.9. Credit paragraph → "**Credit from before install** follows feats.md K204: one scan, one rule. A credited
  end-boss kill grants that boss's likeness and relic piece and its feats, with one login-ledger line, no toasts and no
  plaques." Data sketch: delete `pages` (Depths pages live in `codex.pages`, keyed `"i" .. instanceID`: gdd.md §9),
  `wakes`, `floors` (the counters live in the one `pity` table, depths namespace: gdd.md §9), `spoils` and `crest` (feats.md
  §10); `defeated` loses `retro` (the credit marker is `Adapters/Credit`'s); `sightings`' comment → "sightings log, capped at
  200 (K84)". Power budget table: Cosmetic examples → "likenesses, liveries, vistas, rings, emblems, titles"; Visit acts row
  → "Sweep, Feed (basic food), Reveal | one act per visit, in place of the K30 gift | visiting likenesses replace rolls |
  ordinary visitors; the steward; the ray seer" (D18); Bloodlines row: "boss marks; the Wake" → "boss marks".
- **ds.24** §3.1: "In the idle screensaver the Shore sits at low tide with its settlers basking: scenery …" → "In the
  in-game Watch view the Shore sits at low tide: scenery, with no income of its own (idle-progression.md)". "Its own Comfort
  budget buys places and sets (K36, K88)" → "Its Comfort budget is K36 applied to one more chamber (K88)".
- **ds.25** §3.3 table. Settlers row: "crabs, sea turtles, frogs, crocolisks" → "crabs, sea turtles, crocolisks"; its last
  two cells → "Shore-tagged rows of the visitor table (gdd.md K30), called by catches (K90) and kept while their place
  stands | never (fork 7 A: consolidation.md §7.2)". Village folk row: "the village stages (§3.7)" → "the murloc village
  set (§3.7)". Settler patterns (D3): Crabs: delete bronze 342, sapphire 979 and vermilion 1938; Sea turtles: delete white
  2307, 7046, Krek 143766 and 7114 (the Excavation Site's relic visitor), and the family re-picks its patterns (ID TBD from
  wow-assets.md) when the Shore is built; delete the Frogs row. Delete "The dark-diamond crab 147042 … is called by the
  first matched Seafoam pair."
- **ds.26** §3.4: "**Fork 7.** Owned, bred settlers …" → "**Fork 7 A is the default:** settlers stay unowned (owned, bred
  settlers would need a second record type, a Pattern trait, a wire bump and a migration, and would bend design rule 1)."
- **ds.27** §3.6 Sirens: replace the "With a siren relic on the Shore …" sentence with "Siren nights are a night weight on
  the siren likenesses' visits (Ca'zass 4973, Lady Sarevess 4979), raised by a siren relic piece on the Shore; there is no
  separate siren class."
- **ds.28** §3.7: replace the stage table and its bullets with "**The murloc village** is one Shore decor set: the broken
  crab basket 195350 (PR:46), hut 190431 (GODI:2228) and villagers on baby murloc displays 15393, 15394, 15397 and 15398;
  with any murloc likeness placed on the Shore, an elder wears that likeness's look. The basket unlocks at the first
  murloc-coast page at ★, the hut at 3 at ★★, the villagers at 6 at ★★ or a murloc boss's relic piece. Complete, it gives
  +5 % to tide-pool residents (K36). Pieces other docs own stay theirs (consolidation.md D3): hut 190430, cargo net 198090,
  altar 198717, great pearl 198719, baby murloc 15396." Keep the murloc-coast pages bullet and "Its job" bullet.
- **ds.29** §3.9: Feats "each village stage" → "the village set". Visits "can be the showcase in VISIT" → "can be the shared
  chamber in VISIT".
- **ds.30** §3.10. Gates: add P25 (F-59). "**Focus 3D on the Shore:** tide-pool fish keep the actors first; settlers and
  bosses become round portraits" → "**Focus 3D on the Shore:** its showcase fish (the newest catch, Epic and better, Legends
  and the hovered fish: gdd.md §7) keep the actors; other tide-pool fish become icons, and settlers and bosses round
  portraits (`owner-forks.md#decided-look-fallback-2026-12-01`)" (F-58).
- **ds.31** §4 → "## 4. After the Shore: a template only". Keep the template's first two sentences (Each expansion adds
  exactly one habitat, one creature class that is never owned, one mark, one Codex world and one Feats category; no
  currency, meter, timer …). Then: "Ideas, not designs: Fathoms, Wellspring, Stormtide and Beyond the Breakers. None reserves
  an ID, a trait value or a rung; each is designed only after the Shore's exit passes (DS fork 8 C: consolidation.md
  §7.2)." Keep "Kin crosses stay in R8 (GDD:400,934)". Delete the table, "Four rows can return early" and "Parked ideas".
- **ds.32** §5 catalogue. Lead: delete the "Rarity" sentence and the Rarity column. Rows: 2 and 6 "act: Ward" → "act: by
  animation"; 5, 9 and 14 lose "incursion" (D18); 19 keeps only 7046 and 143766; delete row 20; 24 keeps only 11172,
  10849 and 14514; 25 → "Blackfathom relic visitors: naga 4762, a siren (ID TBD from wow-assets.md), turtle 5026"; 26 →
  "Drowned City relic visitors", with "naga 4763" → "a naga (ID TBD from wow-assets.md)"; 51's naga 4763 → "a naga (ID
  TBD from wow-assets.md), re-picked when the Shore is built"; 32 → "Relic backdrops (first-entry vistas)"; delete rows
  33 (relic banner), 37 (Fathomlight), 38 (Hall of Depths plaques), 42 (Master Angler regalia) and 54 (dark-diamond crab); 35 → "Crest emblems"; 40 → "Page drop icons",
  without 16784; 41 → "Lord Angler's pole: a Feat of Strength"; 43 → "The Onyxia emblem"; 44-45 lose "the Wake"; 50 per
  ds.27; 52 → "The murloc village: one decor set", pieces per ds.28. Renumber the rows, fix every in-doc "row n" reference
  (§2.3's row 18, Gahz'ranka) and the "55 best" count.
- **ds.33** §6 K-table. Lead: "They join the K-table in `Data/Costs.lua` (GDD:130)" → "`Data/Constants.lua`; this doc's
  block is K71-K100". K73: "all apparitions together" → "visiting likenesses together"; "½ for a sighted open-water rare"
  stays. K74 → "one per visit, in place of the K30 gift: Sweep · Feed (basic food) · Reveal (one hidden trait on one
  resident). Turtles act by animation only." K75: "at most 4 s, a click ends it" → "arrival motion at most 1.5 s, plus a
  row-18 toast; a click ends both". K77: delete "★ every page boss defeated: 0 Glimmer, counts toward no zone total ·";
  "a Lunker-crowned ★★★ is no Legend for K58" → "a Lunker-made ★★★ is no Legend"; the rest → "★★ and ★★★ pay no K12 and
  count only toward the Depths feats". K78 → "Retired: the Hall of Depths folds into the page; fished
  plaques are ordinary Trophy Wall plaques (gdd.md K61)." K79: "the court as its visitors" → "its relic visitors (rows of
  gdd.md K30)". K81 → "Retired: the Wake is cut." K82: "Tank-side floors" → "Tide's Favor floors". K84: "the sighting ledger"
  → "the sightings log"; "½ an apparition's weight" → "½ a visiting likeness's weight". K85 → "Superseded by feats.md K201 and
  K203." K86 → "Retired: reveals follow gdd.md §6.1." K87 → "Superseded by gdd.md K67 (payloads) and feats.md K209 (the
  crest)." K88: "its own Comfort budget 10 / 16 / 22 per Shore level (as K36)" → "Comfort: K36 applied to the Shore as one
  more chamber, 10 / 16 / 22 per level". K90: append "Settlers are Shore-tagged rows of gdd.md K30." K92 → "Retired: the
  village is one decor set (§3.7)." K93 → "Retired: later habitats are a template only (§4)."
- **ds.34** §7: heading → "Release placement (amends gdd.md §14)". §7.1 lead: replace "The recommended split is **fork 4
  A** …" with "Round 3's Q3 asks when the Depths ship. The interim is option B: v1.0 keeps the GDD's plain K65 relic sets,
  and every Depths rung below comes after v1.0, as R9 (the Depths) and R11-R12 (the Shore). Under option A the core would
  move into R7." R2: "**R2 Keeper's Ledger**" → "**R2 Keeper's Path**"; the rings: Lunker cards in R2; Legend cards in R7,
  when Legends arrive (gdd.md R7) (CON-25). Merge the R6, R7 and R8 blocks into one "**R9 The Depths (after v1.0)**": *In*
  the detection stack, Reliquaries, the Depths world with ★★ and ★★★, likenesses with homecoming and awakening, visiting
  likenesses with their acts, liveries, boss marks and mutation sites, depth water, Depths pages from instance
  catches and Depth Legends (fork 2 A), Gill, the Angler's Camp with its floors, relic backdrops, credit from before
  install's boss grants, the Depths feats, crest emblems and VISIT's likeness fields (P8, P20). *Gate* P23, P24, P25, P26,
  P27, P28, P30, P32; P5 for glints; P7 for vistas. *Done when* the old R7 and R8 clauses, without the Hall's plaques and
  the Wake's countdown line. *Anchors* as the old R7's. The Shore's R9 and R10 → R11 and R12: R11's In, "settlers and places
  (fork 7)" → "settlers (Shore visitor rows)"; R12's In, "the murloc village" → "the murloc village set" and "Siren nights" →
  "the siren likenesses' night weight"; R12's Out, "expansions II-V (§4)" → "later expansions (§4: a template only)". Delete
  "**R11-R15, parked** (§4) …".
- **ds.35** §7.2 probes. P24: add the pairs from consolidation §4.2. P25: add kits 276992, 248020 and 4149; "Needed by" R9.
  P26, P27: "Needed by" → "R7 (the GDD's plain relic sets and their credit), R9". P28, P30, P32: "Needed by" → R9. P27: add statistic 1518 (feats FS10). P29 → "`IsTitleKnown(37)` only, for
  feats FS1's credit; the pet journal is not read | login capture | R2". P30: add "also covers keepers-path's raid-boss row".
  P31: "Needed by" → R11. P32: "a screenshot of 129945 against 143898" → "the owner compares 129945 and 143898 in `/aquarium
  models` and reports which is the live Primeval Elemental (his report is client-verified)".
- **ds.36** §8 risks. "Go crazy" row: "one Codex chapter … the Shore is the only new system; the roadmap is parked" → "one
  Codex world; new: likenesses, Reliquaries and the Shore; the rest are data rows; later expansions are a template only
  (§4)". "Toast spam" row: "(K75, K86)" → "(K75; gdd.md §6.1's reveal rule)". "Coherence with KP" row → "Reconciled by
  consolidation.md: Feat points in feats.md, kill XP in keepers-path K104-K105, the level-35 deed in K108". Delete the
  relic banner row.
- **ds.37** "Forks for the owner" → "Forks: where each went": 1 A, folded: one form in two states; relic visitors and
  sighted rares are visitor rows, except rares that lend a livery; guests cut (consolidation §7.2). 2 A: that catches inside count is decided
  (`owner-forks.md#decided-tank-scope-2026-12-01`); the Depths pages and Depth Legends are defaults (§7.2). 3 A; C is
  removed, because it narrowed `owner-forks.md#decided-beyond-fishing-2026-12-01`. 4: round 3's Q3 (interim B). 5 A (§7.2).
  6 B: the Wake is cut (§7.2). 7 A, as visitor rows (§7.2). 8 C: a template only (§7.2). 9 A, renamed raid emblems (§7.2).
  10: titles are read for FS1; the pet journal is not; guests are cut (§7.2).
- **ds.38** Sweep: "Pillar 1" → "design rule 1" (and "bend Pillar 1" in §3.4); "apparition" → "visiting likeness" where it
  means the state; "the court" → "relic visitors"; "Depths chapter" → "Depths world"; "★★★ Crowned" → "★★★ Legend"; "raid
  crown(s)" → "raid emblem(s)"; apply §4.5's renames.

### 6.5 desktop-companion.md (second screen and screensaver)

- **dc.1** How to read: the IDLE alias row's "(DEFAULT; written from 15:40 today by a sibling run and still changing; line
  numbers as of 15:44, …)" → "(DEFAULT; line numbers at commit f53d9cc)" (F-13). Alias table: rule 9.
- **dc.2** Premise correction 2: "No file the client writes is live (CDC:7-8)" → "No file the client writes is known to be
  live (CDC:7-8,11); the chat log's flush is unknown (CDC:12,122)" (F-66).
- **dc.3** §1 option 1: "**Interactive.** You can click, feed and sweep even mid-fight" → "**Interactive.** The pinned tank
  stays drawn and clickable mid-fight, on a paused sim (gdd.md §6.3): a feed or a sweep takes effect when combat ends"
  (CON-28). "The client writes its files only at logout, `/reload`, quit or disconnect" → "The client writes the addon's
  SavedVariables only at logout, `/reload`, quit or disconnect" (F-66).
- **dc.4** §2: the export payload line gains "the rested pool, with `IsResting` at logout (CDC:251)" (F-72). After §2.2
  add a small "**Constants (K401-K403)**" table (grow by this much): K401 frame cap 20-30 fps (ST:113-119); K402 export quiet
  wait 1.5 s (CDC:229-239); K403 pinned-window size cap above 1600×1000 (TW:21,138), value TBD from the span probe (P38).
- **dc.5** §3 build facts: replace "The page and Lua already run and test in WSL under Node (ST:239)" and "The host
  cross-builds with a user-local llvm-mingw and the 9.8 MB WebView2 package (ST:240)" with "The Lua core runs and tests in
  WSL under Node (ST:7) [V]. The page is not built yet (ST:239). The host should cross-build with three user-local
  downloads, llvm-mingw, the WebView2 headers and the webview source, and no cmake (ST:18,240) [I]." (F-67)
- **dc.6** §3.1's options table: keep its letters (A span, B minimal viewport, C `CreateWindow`, D external companion, E
  pixel strip). Row F's verdict "Probe only (CDC:319)" → "Rejected: no tank state, and it reads all your chat; its flush is
  never probed (consolidation.md §4.2)".
- **dc.7** §5 phases: S0 → "the span probe" (its probes are P38 and P39); S1 → "the second screen"; C1 → "the viewer"
  (P36); C2 → "the screensaver"; C3 → "desktop 3D"; C4 → "the watch log" (P37), writing `WatchLog.lua`, and "at R8 or later"
  → "with R10". Exits: "(headless in WSL, then desktop- and client-verified)" → "(stub-verified headless in WSL, then
  client-verified by the owner's report: ST:243)"; "desktop-verified on your PC" and "desktop-verified" → "client-verified by
  the owner's report" (F-69). In the watch log's night-scene list, "Bloom" → "the Reef's night glow".
- **dc.8** §5 "Order (DEFAULT)" → "The span probe on your next free evening; the second screen right after R1, if the probe
  passes. The viewer, the screensaver and desktop 3D after v1.0 (round 3, Q4; interim option B). The watch log with R10, with
  the idle design's in-game door."
- **dc.9** §6: the decisions table cites full anchors with "-2026-12-01" (`#decided-screensaver-idle` →
  `owner-forks.md#decided-screensaver-idle-2026-12-01`, and so on for away, fish-look, look-fallback, blizzlike-ui,
  lean-progression, public-repo, release-pipeline and tank-scope) (DEC-44). The Blizzlike row adds "The companion's own art
  follows ui-style.md's own-art rule: Blizzard's palette where the client has nothing."
- **dc.10** §6 "The Insaniquarium option is only a fork": its last bullet → "So the Insaniquarium form (its hidden cap
  resets every session: VT:276) is not offered: a screensaver that earns Glimmer would break
  `owner-forks.md#decided-screensaver-idle-2026-12-01`'s bound." (F-73, D50) Heading → "The Insaniquarium option is not
  offered".
- **dc.11** §7 risks: "Route C meets the EULA's text (CA:8). **V**" → "Read literally, the EULA bars Art-3 (CA:8,59). V
  quotes / I reading" (F-70; Art-3 is the old route C: §4.5). Add a row: "**ToS: the watch log** | The companion writes a
  data file the client loads (`AzerothAquarium_Watch`); the EULA bars software that "changes and/or facilitates …
  functionality" (CDC:171) | The WeakAuras Companion pattern (CDC:152-154,281); time rows only; a default you can veto
  (round 3, Q4)" (F-68).
- **dc.12** "Forks for the owner" → "Forks: where each went": 1 A, plus route C (`CreateWindow`, §3.1) first if P39 shows
  `/etrace` opens a window (consolidation §7.2). 2 A: the tank stays drawn and steps down Focus 3D, then icons; clicks wait for the
  sim (§7.2). 3: attached to round 3's Q4: Art-3, reading the install, stays off unless the owner accepts the risk on his PC,
  and never enters public builds. 4 A; C is removed (`owner-forks.md#decided-screensaver-idle-2026-12-01`); what the watch pays is idle fork 1.
  5: attached to Q4: unsigned prereleases, then SignPath Foundation. 6: round 3's Q4 (interim B: after v1.0).
- **dc.13** Sweep: "watch ledger", in any case ("C4 (optional). Watch ledger."), → "watch log"; "`Ledger.lua`" →
  "`WatchLog.lua`"; "R8 or later" → "R10"; apply §4.5's renames.

### 6.6 idle-progression.md (idle progress)

- **idle.1** How to read: "Probes are named, not numbered, because sibling drafts already collide on P23-P33 (`DS:13`). The
  consolidation pass numbers them." → "Its probes are P33-P37 (consolidation.md §4.2)." "Missing siblings. … do not exist
  yet. So §4 lists requirements, and the Feats in §2 follow the Feats judge (FJ)." → "Siblings: desktop-companion.md
  answers §4.2's requirements; feats.md §3.9 holds the Night Watch chapter." (F-13) Alias table: rule 9.
- **idle.2** Summary. "Glimmer, the Codex, growth, odds and power gain 0 %." → "Glimmer, the Codex, growth, odds and power
  gain 0 % directly; level rewards come up to 12.8 / 8.3 / 6.2 days sooner at C = 40 / 80 / 120 [I]." (F-75, F-80) "only
  with the AFK fix (fork 2)" → "only with the AFK pause (round 3, Q1; the interim is option A)". "Nothing expires. A skipped
  week costs at most 3 trait reveals, …" → "Nothing you have found expires. A skipped week costs nothing: its 12 bells
  and 3 reveals carry over to the next week (K303, K309). The reflection pool never lapses." Placement bullets: "The AFK pause rides on R1's ticker." gains "(round 3,
  Q1)"; "The Night Watch joins R8" → "joins R10"; "the companion's ledger phase" → "the companion's watch log".
- **idle.3** §1.2: "745 / 585 / 430 a week" → "695 / 535 / 400 a week" (KP §3.3 after consolidation D9). The dish XP
  leaves both all XP and the payout, so direct XP barely moves [I]; §1.4 is regenerated with KP's tables (D57). §1.3: "This holds only under fork 2 A, the AFK
  pause." → "This holds only under the AFK pause (round 3, Q1; option A is the interim)."
- **idle.4** §1.4: "at most 12.7 / 8.1 / 6.0 days sooner" → "at most 12.8 / 8.3 / 6.2 days sooner"; "at least 119.9 h
  against 92 h" → "at least 119.5 h against 92 h"; the table's C = 120 cell "66 → ≥ 60 days" → "66 → ≥ 59.8 days" [I]
  (F-80). "Stacking with the Wayfarer bank": append "One tooltip line, one trip clause and one login clause show both pools;
  each keeps its own draw (K305 here, K104 in keepers-path.md)."
- **idle.5** §1.5 table: Growth and breeding row → "0 %: the watch never touches the Nursery (K310 is cut) | —". Glimmer
  row: "0 % recurring (fork 1)" → "0 % (fork 1 A); level purses may arrive sooner".
- **idle.6** §2.1 idle state: "(amends the played clock, `GDD:133`; fork 2)" → "(amends the played clock, gdd.md §5; round 3,
  Q1, interim A)".
- **idle.7** §2.2 table. Row 1's cap: after "12 a server week, no daily cap", add "; unrung bells carry over one week".
  Row 3's cap → "the night roster (§2.4), each visitor and memento once; a memento is guaranteed by the visitor's 3rd
  visit. A new visitor is guaranteed by the 4th bell without one, shown on hover only
  (`brief.md#decided-lean-ups-2026-12-01`). 0 XP and no Glimmer. Outside the
  Visitors' Log totals (K61); mementos are display decor (K36)". Row 6's cap (courtship reveals) → "at most 3 a server
  week and 1 a bell; unused reveals carry over one week, as bells do, so at most 6 in one week. Each is one Study's worth
  (K21)" (D48). Delete row 4 (Tonight's dish) and row 7 (the Nursery's
  clocks). Row 8's cap: "at most 1 a server day" → "at most 3 a server week". Row 9 → "**The Keeper's sky and the Reef's
  night glow**": replace its coral-bed sentence with "First-time night finds light the Heritage Reef at night in four steps,
  at 1 / 8 / 20 / 35 finds (feats.md K208); there is no second coral"; its cap: "The Bloom counts finds" → "The glow counts
  finds". Row 10's reward → "one parchment page per night; the Night Watch chapter is in feats.md §3.9". Renumber rows 1-8.
- **idle.8** §2.2 "The Night Watch chapter follows FJ's recommended option …" and its two sub-bullets → "The Night Watch
  chapter (zero points, 0 XP, its own title) is listed in feats.md §3.9. This file keeps the signals its feats read: bells
  rung, visitors met, notes and tales, mementos and the Reef's night glow."
- **idle.9** §2.3 step 2: "a new night visitor comes (the dish's, if one is set)" → "a new night visitor comes". Pace: "so
  all 7 come within 3 weeks" → "so the whole roster comes within 3 weeks".
- **idle.10** §2.4 "The roster" → "The roster is NW §2.1's after the one-home rule (consolidation.md D3). The murloc
  lamplighter (murloc 1079, memento lantern 198327) and the bubble wisp (bubble creature 378601, memento great pearl 198719)
  stay (NW:91, NW:93). Five visitors and five mementos are re-picked from wow-assets.md rows no other doc uses (ID TBD from
  wow-assets.md): NW's White Wanderer 2307, moonclaw crab 147042, murloc pup 15396 and passing orca 4591 are Feats rewards;
  its hammerhead 2851 gives way to the Feats hammerhead visitor; and its mementos 201475, 201352, 198717, 197836 and 306867
  are Reliquary pieces or Heritage Reef stages. R10 waits for the re-picks (§8)." "Who sees
  them. None is in the K30 pool …" → "**Who sees them.** They are night-tagged rows of the one visitor table (gdd.md K30),
  drawn only during the watch, so ordinary play never shows them and either door shows them all." Delete the "Flag for the
  consolidation pass" bullet.
- **idle.11** §2.5: "Beyond K310, it never pairs, spawns, hatches, releases, spends or feeds." → "It never pairs, spawns,
  hatches, grows, releases, spends or feeds." Delete "The dish changes who comes, never how likely anything is." §2.6:
  "**TS's Glimmer share** … is fork 1 C, at half size." → "… was fork 1 C, now struck (consolidation D50)."
- **idle.12** §3: delete the "second asymmetry" and "third asymmetry" bullets (K310 is cut), so "Nothing is
  screensaver-only" holds.
- **idle.13** §4.1-§4.2: "a TOC and `Ledger.lua`" → "a TOC and `WatchLog.lua`"; "The ledger holds time only" → "The watch log
  holds time only"; "ledger" → "watch log" throughout §4. §4.2 item 4: "the Bloom, and the seven night visitors with their
  mementos" → "the Reef's night glow, and the night roster with its mementos". "Needs research (for
  `desktop-companion.md`)" → "Answered in desktop-companion.md §2-§5".
- **idle.14** §4.3: `AzerothAquariumWatchLedger` → `AzerothAquariumWatchLog`, in `WatchLog.lua`. In `watch`, delete
  `pity = { visitor = 0, note = 0 }, dish = nil,` (the counters live in the one `pity` table, watch namespace: gdd.md §9).
  Delete the comment "A fish's night of care (K310) is a bit in its resident flags." The export's watch-block list drops
  "dish, the Nursery". "-- schema bump with migration and test" → "-- R10's account schema bump, with migration and test".
- **idle.15** §4.4: the probe names gain numbers: AFK flag P33 (R1, if Q1 is A); AFK logout P34 (R10); Watch view P35
  (R10); Watch ledger → "Watch log" P37 (R10, the screensaver door); Export round trip P36 (the viewer). Displays row: "NW
  §2.1's displays and fileIDs" → "the night roster's displays and fileIDs"; "R8" → "R10".
- **idle.16** §5. Chat line example: "the White Wanderer (new)" → "the murloc lamplighter (new)"; "212 XP of reflection to
  come as you play" → "Banked: 212 XP from the night waits for your catches". Replace the "ledger strip" bullet and its two
  sub-bullets with "**The login strip** (gdd.md §6.11) gains a Night Watch clause on the tank window's first open: what needs
  a choice (a memento to place), finds by name, banked XP. There is no second strip (consolidation D29)." Night example:
  "A moonclaw crab picked along the floor and left a barnacle rock." → "The bubble wisp drifted up through the Grotto and
  left a great pearl."
- **idle.17** §6: "Night visitors, notes, mementos, the Bloom and Night Watch Feats" → "Night visitors, notes, mementos,
  the Reef's night glow and Night Watch Feats". "HELLO, BOARD, VISIT, derby and FEED messages carry nothing idle-derived." →
  "HELLO, BOARD, VISIT, derby and FEED messages carry nothing idle-derived except the Keeper level and chamber tiers, which
  reflection can bring sooner; neither is ranked." (F-79) "ledger" → "watch log".
- **idle.18** §7 K-table. K301: its name cell's "fork 2" → "round 3, Q1"; delete "except for K310 (b)". K303: append
  "Unrung bells carry over one week, so at most 24 ring in a week that follows a skipped one." K309: after "At most 3 a
  server week and 1 a bell.", add "Unused reveals carry over one week, as unrung bells do (K303), so at most 6 come in one
  week." K305: "K103's
  paid-at-once Feats" → "feats.md K203's paid-at-once Feats". K306 → "The
  night roster (§2.4): night-tagged rows of gdd.md K30, one per bell. A memento comes on 1 visit in 3 and is guaranteed by
  the visitor's 3rd visit, each once. 0 XP, no gift. Outside the Visitors' Log totals (K61); mementos are display decor
  (K36). Holiday variants are cosmetic." K307 → "Retired: tonight's dish is cut." K310 → "Retired: the watch never touches the
  Nursery." K311: "At most 1 a server day" → "At most 3 a server week". K312 → "Retired: folded into feats.md K208 as the
  Reef's night glow." K315 → "Retired: the chapter is listed in feats.md §3.9."
- **idle.19** §8: heading → "Release placement". R1 bullet: "(fork 2 A)" → "(round 3, Q1; interim A)"; "*Gate:* the
  AFK-flag probe" → "*Gate:* P33". "**R8, added: the Night Watch …**" → "**R10: the Night Watch with its in-game door (after
  v1.0)**". Its In: delete "and tonight's dish", "and the Nursery's clocks"; "the Bloom" → "the Reef's night glow". Depends:
  "It needs nothing else from R8, so it can become its own rung if R8 is full. DS already holds R9-R10 and has parked R11-R15
  (`DS:567-608`)." → "It is its own rung, R10 (consolidation.md §4.4)." Gate: "the AFK-logout and Watch view probes" → "P34,
  P35, and the night roster's five re-picked visitors and mementos in `Data/`, each citing its wow-assets.md row".
  Screensaver door: "`desktop-companion.md` is not yet written, and it owns the companion's phases. This file assumes
  three, named, not numbered: …" → "desktop-companion.md's phases are the viewer, the screensaver and the watch log, after
  v1.0 (round 3, Q4)."; "Only the ledger phase touches progression. It ships at R8 or later" → "Only the watch log touches
  progression. It ships with R10"; Gate: "the watch-ledger and export round-trip probes" → "P37, P36".
- **idle.20** "Forks for the owner" → "Forks: where each went": 1 A is the default; C is struck: it pays raw currency, and it
  lands the C = 120 finish on the 90 h guard (consolidation D50). 2: round 3's Q1 (interim A). B stays an option, labelled
  "against `owner-forks.md#decided-screensaver-idle-2026-12-01`'s bound": it is the approved GDD's rule, so the owner weighs
  it. 3 B: K310 is cut (§7.2). 4 A: night rows of K30, one home per creature (§7.2). 5 B: unrung bells carry over one week
  (§7.2, V44); unused reveals carry with them (K309). 6 A, whose condition desktop-companion.md:157-159 reports met (§7.2).
- **idle.21** Sweep: "watch ledger", in any case (the probe row "Watch ledger"), → "watch log"; "R8" for the Night Watch → "R10"; "Moonlit Bloom" and "the Bloom" →
  "the Reef's night glow"; "Milestone placement" → "Release placement"; apply §4.5's renames.

### 6.7 Outside the six docs (no editor in this pass)

- **ui-style.md** is binding (`brief.md#decided-blizzlike-ui-2026-12-01`). The owner approved its amendments,
  `forks-round-3.md` Q7 (a)-(e), the pinned tank's Escape exception included
  (`owner-forks.md#decided-ui-style-amendments-2026-12-07`), and round 3's apply run wrote them in.
- **Code track** (the next code run, not a doc editor):
  - `AzerothAquarium/Data/Constants.lua`: K69 → {1.5, 3} (D54); K27 → K101 with kp.5's rounded totals (D7); K30's arrival
    rule and base roster (D16); K35's visitor gifts derived (D16); K52 weekly 21 (D9); K15 hover (D25); K36 display decor
    (D19); K39, K58, K114 and the other retired codes marked; `decided` fields gain anchors for K15, K17 and K22
    (ground-rules), K34 (look-fallback), K43 and K60 (keep-rule), and K52 and K53 (food-pantry) (DEC-33).
  - `tools/pacing.lua`: stop paying K35's hourly Codex rate while no unstarred page is in reach (F-21); default
    `release = false`, with release on as a sensitivity run (D55); derive visitor Glimmer and XP from K30 (D16); add K101,
    KP's 10 × L level purses and the milestone purses; check the one-time finish against 90 h at every C (K115, D54);
    then regenerate the docs' pacing tables (D57).
- **Data tasks: the re-picks D3 leaves open.** Each pick cites a wow-assets.md row that no other role uses (AGENTS.md: no
  invented IDs). Before R6 (its gate: gdd.99): base visitors for makrura 2835, the sea snake 142288, the gilgoblin 144023,
  the siren 4973 and a frog display, and the ray seer's display (the mana ray is the Spinefin Halibut's). Before R7 (its
  gate: gdd.100): a siren for Blackfathom's relic visitors (4982 is Lady Vespira's). R7's plain relic set already gives
  that siren (gdd §6.9, Dungeon clears), and the Blackfathom Reliquary keeps it (ds §5, Blackfathom relic visitors).
  Before R9: a naga for the Drowned City's relic visitors (4763 is the GDD's). Before R10 (its gate: idle.19): the night
  roster's five visitors and five mementos. When the Shore is built (R11): DS's Shore settler families (the turtles lose
  7114 too), its surf naga (ds §5 row 51) and the murloc village's missing pieces. No doc ships a role with an empty
  display.
- **`docs/design/idle/night-watch.md`** is a pitch and stays as written; idle-progression §2.4 inlines the surviving roster
  (idle.10).
- **`docs/design/README.md`**: its index lists this file and `forks-round-3.md` (done in this pass).

## 7. The draft fork list (round 3)

**Answered 2026-12-07.** The owner's answers are in `owner-forks.md`, round 3, one `decided-` anchor per question, and
§1's table lists them. He vetoed none of the defaults in §7.2, so they stay DEFAULT. The text below stays as asked,
interims included, and no `Decided:` trailer may point at it.

One combined round: nine questions, a list of defaults you can veto, and the items your own decisions already settle.
Each question has a recommendation and an interim that the docs follow until you answer (§1).

### 7.1 Questions for the owner

**Q1. When your character is flagged AFK, should the tank pause like a logout?** (idle fork 2; K301)
- *Why it is yours.* The approved GDD counts every logged-in minute outside restrictions and instances as played time
  (gdd:133). Under that rule, one AFK evening in town earns uncapped base production worth 32-41 % of a normal 2 h-a-day fishing week (idle:412). Your idle
  decision bounds "idle time spent watching the tank (the screensaver, and any equivalent in-game idle mode)"
  (`owner-forks.md#decided-screensaver-idle-2026-12-01`); plain AFK may or may not be that.
- **A (recommended): yes.** AFK anywhere, or the Watch view, pauses the tank as a logout does: no production and no
  hunger. Rested hours still build. Play at the keyboard in town still earns. If the AFK flag cannot be read (P33), 15
  minutes with no cast, catch, movement or tank click count as idle.
- B: no, keep today's rule. Idle production then stays uncapped, against your bound, and the idle design's 15 % ceiling
  fails.
- *Interim:* A. R1 builds it behind P33 and takes it out if you answer B. A mouse jiggler beats it; that stays under the
  boards' honour system. *Waits on it:* R1's ticker; Q5's option A.

**Q2. Should Feat points unlock power, or should all power come from Keeper levels?** (keepers-path fork 5; feats forks 2
and 4)
- *Why it is yours.* The two drafts recommend opposite answers, and no decision breaks the tie. The approved GDD put the
  croaker and +2 talent points on the Tidemark track. Your first lean-up folded that track into Feats but did not say where
  its power goes.
- A: Feats carry it. The croaker comes at 200 Feat points (about day 5 at C = 40), +1 talent point at 550 and at 950 (48
  in all), and the Heritage Reef grows on Feat points. 22 milestones, three of which you use as well as see.
- B: levels carry everything. The croaker joins at Keeper level 14, the +2 talent points retire (46 in all), and the Reef
  grows at each rank.
- **C (recommended): levels hold power, Feats hold looks.** The croaker joins at level 14 and talent points come only from
  levels (46). The Reef, "Aquarist" and the top title stay on Feat points. 19 milestones, all looks and titles.
- *Why C.* You named talent points among the level rewards (`brief.md#decided-level-progression-2026-12-01`). WoW's
  achievements give titles and looks, never power. With one power track, seasonal, social, idle and pre-install points
  never touch power, and five special-case rules go. The cost: three milestones lose their rewards, and Feats are less
  useful.
- *Interim:* C. *Waits on it:* R2's Feats and talent slices should start only after you answer.

**Q3. Should the dungeon-and-boss content (the Depths) ship inside v1.0, or right after it?** (depths-and-shores fork 4)
- *Why it is yours.* You approved v1.0 as R1-R7 with plain dungeon relic sets (`brief.md#decided-gdd-plan-2026-12-01`;
  gdd:925). The Depths core would add a detection stack, Reliquaries, a Codex world, likenesses and liveries to it.
- A: the Depths core in R7, so v1.0 grows; its fishing half right after.
- **B (recommended): v1.0 as you approved it, with plain relic sets; all Depths work right after v1.0, as R9.**
- C: everything in R7, which delays v1.0.
- *Why B.* It keeps the plan you approved and ships v1.0 sooner. The Depths still come next. *Interim:* B.

**Q4. The second-screen tank and the Windows screensaver: build them now, or after v1.0?** (desktop-companion forks 6, 3
and 5)
- *Why it is yours.* You asked whether they could be done ("Please look into all of this": desktop-companion.md:5-7).
  The Windows companion is a second program with its own builds, signing and upkeep, and one route reads your WoW install
  for art, which the EULA's text bars.
- A: the span probe on a free evening, the in-game second screen right after R1, and the Windows viewer and screensaver as
  a side track during v1.0.
- **B (recommended): the span probe and the in-game second screen after R1 (addon work only); the Windows viewer,
  screensaver and desktop 3D after v1.0.** The watch log comes with R10 either way.
- C: all of it after v1.0.
- *Why B.* The in-game second screen is cheap and needs only the addon. The Windows program waits until v1.0 ships, so no
  build slot is split.
- *Attached defaults (veto any):* reading your WoW install for art stays off until you say "yes, on my PC, I accept the
  risk", and it never enters public builds. Prereleases ship unsigned with "Run anyway" steps, and we apply to SignPath
  Foundation, free for open source. The watch log writes one small addon folder of watch times, the WeakAuras Companion
  pattern, with a ToS risk row. The span probe asks its three questions on the probe evening: which monitor runs WoW, is
  Offhand spanned today, and is a title bar and a drag at each launch acceptable? *Interim:* B.

**Q5. Should fry growth, a parent's rest and the ray seer count played hours instead of server days?** (K5, K18, K19,
K59)
- *Why it is yours.* The approved GDD counts care in server days with a feeding (gdd:144, gdd:157-158), part of the full
  genetics you chose. Your later lean rule bans timers that gate play (`brief.md#decided-lean-progression-2026-12-01`). A
  server-day count rewards logging in on many days: a 2-hour daily player grows a fry in three days, a 14-hour weekend
  player over three weekends.
- **A (recommended, if Q1 is A): played hours,** at the GDD's planning rate of 2 played hours to a day (K35). A fry
  grows after 2 played hours of care (K5), then 4 more. A parent rests 4 played hours, or 14 with a matched mythic pair. The ray seer
  reveals one trait per 2 played hours it is slotted. Clock tricks stay blocked, because the sim runs on played time.
- B: keep server days, as approved, and let the ray seer's daily reveal bank up to 3, like the daily order.
- *Why A.* The same pace for the planning player, with no login gate. It is safe only with Q1's A; otherwise AFK time
  would grow fry. *Interim:* A while Q1's interim A stands; it reverts to the approved server days if you answer Q1 B.

**Q6. Confirm the five round-2 items that are still DEFAULT?** (round-2 forks 3 E, 3 G, 8 A, 9 D, 11 A)
- 3 E: postcards only for zones with water (a dry zone still pays 40 XP on a first visit: keepers-path §3.2).
- 3 G: if inns cannot be recognised (P11), no rumours, labelled; the Legend sign falls back to a Lunker caught on the page.
- 8 A: test capacity is you plus one guildmate. If no guildmate can help, say so: R3 then needs a second account in a party.
- 9 D: guild boards, plus a party board for the length of a party derby.
- 11 A: if holidays or reputation cannot be read, those rewards wait, labelled. The reputation read is now researched
  (instance-signals.md:174,176).
- **Recommendation: confirm all five.** *Interim:* as listed.

**Q7. Approve these amendments to ui-style.md, the binding style guide?** (`brief.md#decided-blizzlike-ui-2026-12-01`)
- (a) Three new rows: the goal tracker (keepers-path §5.1); the Watch view and its lantern (idle §2.1); the pinned
  second-screen tank (desktop-companion §2.1). The pinned tank does not close on Escape: as a pinned, HUD-style frame it
  closes from its own button. That is an exception to the Escape rule (ui-style.md:107).
- (b) Refreshed lines: the Feats tab and its bar (uis:272, 274), the talent tree names (uis:277), Tidemarks (uis:49), "not
  written yet" (uis:57), the "Aquarists" tab (uis:187), and the stall's rotation date (uis:299), which goes if V12 holds.
- (c) One scope line: ambient scene states such as tides and day and night are not UI animations under the 1.5 s rule
  (uis:498).
- (d) Probes 2, 10, 11 and 12 read "the owner views it and reports", because Claude may view only the two bench
  screenshots (`brief.md#decided-bench-screenshots-2026-12-01`).
- (e) Renames: principles "P1-P9" become "Rule 1-9", and priorities "P1 / P2 / P3" become "now / with Keeper's Path /
  polish", because "P" now means a probe.
- **A (recommended): approve them all.** B: approve all but the Escape exception, so the pinned tank closes on Escape like
  any window. C: name the ones you reject. *Interim:* ui-style stays as it is; the docs cite "proposed ui-style row (round
  3, Q7)".

**Q8. Which icon should Glimmer use?** (ui-style.md row 17)
- **A (recommended): 132877, the small glimmering shard** (`INV_Enchant_ShardGlimmeringSmall`). Its name matches
  Glimmer. It is also an enchanting reagent's icon (ui-style.md:159).
- B: 237590 `Spell_Shaman_TidalWaves` (boss-and-shore-assets.md:332). The client only lists it, with no known user,
  so it may fail to load (wow-assets.md:35; boss-and-shore-assets.md:335).
- C: 4777763 `INV_MagicalFishPet`. It is also the icon of Forever's Fish Bowl, a camping item (wow-assets.md:181).
- D: name an in-game icon you like; we check its fileID in the client data before it goes into a data file.
- Not offered: the pearls 134120 and 134122 (you ruled out a "pearls" currency:
  `owner-forks.md#decided-ground-rules-2026-12-01`), the shells 134431 and 134433 (Insaniquarium's currency, which the IP
  rule keeps out), and the coin 133784 (it reads as real money: ui-style row 17). *Interim:* A; R1 uses it.

**Q9. What is the top title called?** (the last point milestone; feats fork 6)
- **A (recommended): "%s the Reefwarden".**
- B: a name of your own. *Interim:* A.
- Not offered: the Feats draft's "Tide-Crowned %s". Your confirmed trade-dress list keeps "crown" out of names (S11).

### 7.2 Defaults you can veto

These hold unless you say otherwise. Each line names its record.

- **V1.** The four pillars name the progress tracks; the GDD's six "pillars" become "design rules" (D1).
- **V2.** One home per reward. A creature display has one role, in this order: a fish's body, a companion or its livery,
  a boss likeness, a visitor. A decor piece goes to the earlier rung. The other doc re-picks. So the Spinefin Halibut keeps
  the only mana-ray display, and the ray seer gets a new look, perhaps a new name (D3).
- **V3.** Every kind of visitor is a row in one table; pet-journal guests are cut (D16).
- **V4.** The night roster keeps its lamplighter and bubble wisp and re-picks five; there is one rare hammerhead, the Feats
  one. No memento pity is added (D51).
- **V5.** A boss that lives in your tank as a likeness lends no livery to a companion (D17). A rare that lends a livery
  (Scalebeard, Krek, Lord Angler, Duke Hydraxis, Princess Tempestria) never visits, so it never shows twice (D3).
- **V6.** The incursions are cut: Old Serra'kis, Gahz'rilla and Saltspine stay likenesses, and the Lurker wears no boss
  look. Nothing wards the Lurker off (D18, D3).
- **V7.** Reward decor from Feats, the night, holidays and social chapters costs no Comfort and adds no mood floor (D19).
- **V8.** Visitor XP and gifts come from the visitor table's size and arrival rule, not an hourly guess (D16).
- **V9.** One growing centrepiece, the Heritage Reef: the Moonlit Bloom becomes its night glow, Paragon centrepieces go,
  and the murloc village is one decor set (D20).
- **V10.** Each chamber has backdrop, light and trim slots, with one source per preset (D21).
- **V11.** One crest: an emblem you pick, shown in your Keeper's Path header and to guildmates (D22).
- **V12.** The stall sells a fixed list; nothing rotates by date. Against: the Virtual Tank's daily market rotates (D23).
  The Stallholder talent goes with the rotation (D12), and a veto restores both.
- **V13.** A cooked fish dish gives one free serving, at most 21 a server week instead of 3 a day, and no longer banks
  10 XP (D9).
- **V14.** Rumours hold until caught, at most 3 at once; an inn visit brings a new one. The feat CX18 Rumour Has It is
  cut: once no species is missing, no rumour can name one, so it could close for good (D26).
- **V15.** The Epic+ aura and the Legend's aura are one "resident's aura" row; Shoaling's bonus stays (D24).
- **V16.** Every level pays 10 × L Glimmer; the bigger purse comes only from the milestone choice (D10).
- **V17.** The Wayfarer bank and night reflection show as one "banked XP" line, each with its own rule (D8).
- **V18.** Weekly adjacent-XP allowances stay, and reset with the week like weekly orders (D9).
- **V19.** Progress from before install counts only through Feats, and their XP waits in the bank. It pays no Glimmer, no
  per-standing XP and no per-point skill XP, though live play pays both (D11).
- **V20.** Feat points use WoW's 5 / 10 / 25 / 50 (D30).
- **V21.** Seasons, Guild Waters and the Night Watch are zero-point chapters; the Depths score (D30).
- **V22.** Feats worth 5 points go to the trip summary and the login ledger, not a toast (D32).
- **V23.** FS8 Uncharted and CX17 Discovered Here are cut: no feat rewards a gap in our data (D33).
- **V24.** Hearthside counts 10 zones where you logged out resting, not 10 days (D33).
- **V25.** The XP curve is 50 + 15·L^1.5, cap 50, from R1 (D7). Level 50 is the end; XP past it shows on hover (D6).
- **V26.** Keeper levels 10, 20, 25 and 30 each grant a chamber with 2 free slots (D13).
- **V27.** A pick-1-of-3 every 5 levels (keepers-path fork 4 A).
- **V28.** The goal tracker shows while you fish or pin a goal, at most 5 lines (keepers-path fork 8 A).
- **V29.** Guild play pays no XP (D15).
- **V30.** A defeated boss can live in a chamber as a likeness, or visit; it is never an owned fish (D36).
- **V31.** Catches made inside a dungeon also fill its Depths page and can be Depth Legends (depths-and-shores fork 2 A).
- **V32.** A complete relic set gives +5 %, like every set (depths-and-shores fork 3 A).
- **V33.** Real drops unlock nothing without a kill-count floor, shown on hover (depths-and-shores fork 5 A).
- **V34.** Boss marks are wild on their home waters from day one; kills add no Wake (D37).
- **V35.** A raid gives a feat (DP19), a vista and a crest emblem (D44).
- **V36.** The addon reads your titles (for FS1), never your pet journal (D43).
- **V37.** Shore settlers are visitor rows kept by places, never owned (D40).
- **V38.** After the Shore, later expansions are a template and four names only (D41).
- **V39.** Depths pages carry fishing stars only, the Hall of Depths folds into the page, and a kill pays one bundle (D27,
  D36).
- **V40.** Cut: the regalia ladder, the relic banner, the Spoils shelf, for-show plaques, the gold plaque for an
  Extravaganza win (FS1 recognises it) and the Master Angler header lettering (D38, D39).
- **V41.** The watch pays reflection XP only, never Glimmer (D50).
- **V42.** Watching never touches the Nursery (D47).
- **V43.** Night visitors appear only through the watch (D16).
- **V44.** Unrung bells and unused courtship reveals carry over one week, so a week after a skipped one brings at most 24
  bells and 6 reveals; the shadow comes at most 3 times a week (D48, D49).
- **V45.** Tonight's dish is cut (D46).
- **V46.** The screensaver shows finds through the shared Sim code, settled at your next login (idle fork 6 A).
- **V47.** The live second screen is the in-game span, or `CreateWindow` if the span probe shows it opens a window
  (desktop-companion fork 1).
- **V48.** In combat the pinned tank steps down to Focus 3D, then icons, and its clicks wait for the paused sim
  (desktop-companion fork 2 A).
- **V49.** The screensaver is view-only first; then the watch log records watch time only, with R10 (D50, D52).
- **V50.** Pacing never assumes you release fish (D55).
- **V51.** A companion arrives within the first hour even at the slowest catch rate; prices move, not the target (D56).
- **V52.** The tool flags any change that takes the fastest finish under 90 played hours; keepers-path fork 3 C and idle
  fork 1 C are struck (D54).
- **V53.** The renames in §4.5: release ladder, point milestones, restock log, watch log, trophy chamber, shared chamber,
  featured feats, Rarities, the Guildmates tab, the Trophy Hall talent, the Restock School.
- **V54.** You compare the two boss displays in `/aquarium models` and report; Claude opens no third screenshot (D61).
- **V55.** One login strip, with the Night Watch and banked-XP clauses; the Night Log is the Visitors' Log's Night section
  (D29).
- **V56.** Keeper rank titles use one title colour; quality colours keep meaning item quality (D14).
- **V57.** The Wayfarer bank: adjacent XP (cooking, quests, zones, boss kills, reputation) waits in a bank that your
  catches draw at most 1:1, so fishing stays the largest source (K104; keepers-path fork 1 A).

### 7.3 Settled by your own decisions

No question is needed; these are listed so you see them.

- **S1.** One-time sinks take roughly 1.5-3 months at 2 h a day (`owner-forks.md#decided-session-length-2026-12-01`), so
  K69 changes from "2-3 months" (D54).
- **S2.** Tidemarks leave the GDD (`brief.md#decided-lean-ups-2026-12-01`, item 1) (D4).
- **S3.** Bad-luck protection shows on hover only, R1 first (`brief.md#decided-lean-ups-2026-12-01`, item 3, with
  `owner-forks.md#decided-ground-rules-2026-12-01`'s "visible") (D25).
- **S4.** The Keeper's Bounty is cut (`brief.md#decided-lean-ups-2026-12-01`, item 2) (D6).
- **S5.** Seasonal content scores no feat and pays no XP, so keepers-path fork 6 B's holiday option is removed
  (`owner-forks.md#decided-ground-rules-2026-12-01`, item 3) (D15, D28).
- **S6.** A screensaver that earns Glimmer (desktop-companion fork 4 C) is removed
  (`owner-forks.md#decided-screensaver-idle-2026-12-01`: bounded) (D50).
- **S7.** depths-and-shores fork 3 C (no relic pieces for dungeons without water bosses) is removed
  (`owner-forks.md#decided-beyond-fishing-2026-12-01`: dungeon clears unlock rare decor).
- **S8.** No compartment pulse; P19 retires (`brief.md#decided-blizzlike-ui-2026-12-01`, through ui-style) (D60).
- **S9.** The GDD's UI lines follow ui-style: no long toasts, "Swap in?" on the card, the vertical options layout and the
  frame layer as a trim (D60).
- **S10.** Answered round-2 forks cite their anchors, and "nothing runs offline" lines cite your screensaver amendment
  (D59).
- **S11.** "Specimen" and "crowns" stay out of names (`owner-forks.md#decided-ground-rules-2026-12-01`; round-2 fork 2 A,
  as worded at gdd:989, confirmed the §12 Q9 list) (D62).
- **S12.** Catches made inside an instance count for the one tank (`owner-forks.md#decided-tank-scope-2026-12-01`); V31
  holds the extras.

### 7.4 The order of answers

1. Q1 first: R1 is built next, and its ticker waits on it.
2. Q2 before R2's Feats and talent slices; Q3 before R6.
3. Q5 matters only if Q1 is A. The rest can come in any order.
4. Three defaults carry others: the Wayfarer bank (V57) carries DS's kill XP, Feats' banked XP and the
   idle proof; the curve (V25) carries idle §1.4 and Feats' pacing; the chamber deeds (V26) carry the Shore's opening. A
   veto of one re-edits the docs that rest on it (CON-29).

