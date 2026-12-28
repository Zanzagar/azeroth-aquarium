# Azeroth Aquarium: Game Design Document

Date: 2026-12-01 · Status: draft for owner review

**How to read.**
- **Basis tags.** An owner decision is cited by its full anchor, `docs/design/owner-forks.md#decided-…` (shortened in tables to `owner-forks.md#decided-…`) or `docs/design/brief.md#decided-brief-2026-12-01`. Every other mechanic is **DEFAULT (unconfirmed)**; in tables the Basis column says `DEFAULT`, which always means DEFAULT (unconfirmed). Round-2 and round-3 answers are owner decisions, cited by their anchors in `owner-forks.md`. Round 3 confirmed the last five round-2 items, 3 E, 3 G, 8 A, 9 D and 11 A (`owner-forks.md#decided-round2-confirmed-2026-12-07`). The owner vetoed none of round 3's 57 "defaults you can veto", so they stay DEFAULT. Where this design narrows or departs from an owner decision, the text says so.
- **Numbers.** Every number in this document is **provisional**. Constants are defined once as K-codes in the §5 K-table and only retuned there; each addendum keeps its own block (§5's lead). Where the text repeats a constant, its K-code follows in brackets, e.g. "(K37)", which reads as "(provisional, K37)"; for a table, its header or lead-in sentence carries the code for every row. Research facts, IDs, the §6.4 pacing results, the trait definitions in `Data/Genes.lua` (§6.5) and per-species curated rows in `Data/` (tier, water, body, base scale: §9) are not K-table constants. Economy figures are functions of **C = catches per fishing hour**, planned over C = 40..120 (C = 40 is the owner's own Fishing 1/75 case; C = 30 is the worst case). Times are real played time.
- **Feasibility.** `name.md:N` is `docs/research/name.md` line N and inherits that document's tier (V verified, L lead, I inferred); the exceptions are `owner-forks.md:N` and `brief.md:N`, which are lines of those files in `docs/design/`. `REPO/path:N` is a repository line and `REPO/path` a whole file. "needs client probe" marks a client claim with no research backing; probes are numbered P1-P51 in §11 (P19 retired).
- **Evidence tiers** (`REPO/AGENTS.md`). *Stub-verified*: our logic passed against our own API stubs. *Client-verified*: seen in the Forever client (a capture in `fixtures/captures/` or the owner's report). Client-verified today, from one crafting session, are only the items `REPO/STATE.md` lists: probed APIs and events exist, model widgets exist, Fishing reads 1/75, own cast spellIDs are plain, skill-up text is readable, own-loot detection works. No fishing window, bench, comm test or ReloadUI result is client-verified yet.
- **IDs.** Every item, display, file, sound, quest and map ID below appears in a cited research table. Where none exists the text says "ID TBD from <source>".
- **Inputs.** The three pitches (`pitches/living-tank.md` LT, `pitches/collectors-atlas.md` CA, `pitches/anglers-legacy.md` AL) and the three verdicts (`pitches/judge-fun.md`, `judge-feasibility.md`, `judge-fidelity.md`). Aliases are local to this doc.
- **Consolidation.** `consolidation.md` is the decision ledger for this document and its five addenda. Its pillar map gives each system one owning doc.

## 0. Summary

- **The game.** Every fish you really catch can move into one account-wide aquarium (`owner-forks.md#decided-tank-scope-2026-12-01`). Fed fish shed Glimmer motes; you click or sweep them, or a companion gathers them. Neglected fish sulk and stop shedding, and nothing owned ever dies (`owner-forks.md#decided-fish-care-2026-12-01`). Glimmer grows the aquarium into five chambers, each with its own water rules and look, plus decor, companions and visitors. Two-parent genetics turns catches into bloodlines (`owner-forks.md#decided-breeding-2026-12-01`). The RPG progression (`brief.md#decided-brief-2026-12-01`) rides on Keeper levels and talents (`brief.md#decided-level-progression-2026-12-01`: keepers-path.md), Feats (`brief.md#decided-lean-ups-2026-12-01`: feats.md) and a zone-by-zone Codex. Levels hold all the power and Feats hold looks and titles (`owner-forks.md#decided-power-from-levels-2026-12-07`); the other details are DEFAULT. WoW life feeds the water (`owner-forks.md#decided-beyond-fishing-2026-12-01`), and guildmates visit tanks and run derbies (`owner-forks.md#decided-social-2026-12-01`) and can gift genes (DEFAULT).
- **The rule that keeps fishing central.** The tank makes most of the Glimmer, but **only fishing brings in what the tank can become**: new species, wild traits, Codex pages, Lunkers, Legends, trophies and coins. Bred fry descend from caught fish, yours or, through a gene gift, a guildmate's (§6.5). Fishing also lifts production while you fish (Kinship, K10).
- **Spine: Living Tank**, the top tally (23 against 21.5 and 19.5). Two of three judges chose it, and no judge found a fatal flaw. The fun judge's objections to it are the graft targets (§1.2). Eighteen grafts follow (§1.3): seventeen come from the other two pitches (graft 12 partly from the fidelity judge's shared gaps), and graft 18 comes from those shared gaps alone.
- **Two gates.**
  - The 3D look waits on `/aquarium models` and `/aquarium bench` (P3-P5). If it fails: Focus 3D, then an icon tank with 3D on the resident card. Both steps depart from the decided look, in the order the owner chose (`owner-forks.md#decided-look-fallback-2026-12-01`).
  - Social waits on `/aquarium commtest` on GUILD, PARTY and WHISPER (P8), and visiting and gene gifts also on a whisper to a guildmate (P20). If P8 fails: watch-only mode plus plain-text tokens and export strings. That would ship v1.0 without two-way social, so the owner chose a labelled fallback (`owner-forks.md#decided-social-fallback-2026-12-01`).
- **First playable (R1 "Living Barrel")** builds on today's capture probe and icon tank window. The owner can test it at Fishing 1/75 in one 25-30 minute session, sized to the first-upgrade target (K69). **v1.0 = R1-R7**, with social from R3, and the Depths come right after, as R9 (`owner-forks.md#decided-depths-after-v1-2026-12-07`).
- **Pacing results** (C = 40 / 80 / 120): first upgrade at 20 / 14 / 11 min; Journeyman Keeper at 4.2 / 2.8 / 2.1 h (K27, as published; K101's levels: keepers-path.md §2); every one-time sink bought at about 122 / 102 / 92 h (§6.4). They meet K69's targets, including every one-time sink in roughly 1.5-3 months at 2 h a day (`owner-forks.md#decided-session-length-2026-12-01`).

## 1. Spine and grafts

### 1.1 Why Living Tank is the spine

| Pitch | Fun | Feasibility | Fidelity | Sum | Named as spine by |
|---|---|---|---|---|---|
| Living Tank (LT) | 7 | 8 | 8 | **23** | feasibility, fidelity |
| Collector's Atlas (CA) | 8 | 7 | 6.5 | 21.5 | fun |
| Angler's Legacy (AL) | 6.5 | 6 | 7 | 19.5 | none |

- **It is the brief's first ask.** The Virtual Tank loop (feed, shed, collect, reinvest: insaniquarium-virtual-tank.md:7-8,336) is the product (`brief.md#decided-brief-2026-12-01`), and it is the gap no Forever rival fills (competitor-addons.md:17).
- **Its complexity sits where proof is cheapest.** Care, production and genetics are pure Lua that `make check` exercises. It has one spendable currency and one constants table (judge-feasibility §Living Tank).
- **It goes deepest on full genetics**, the one decision the owner took against advice (`owner-forks.md#decided-breeding-2026-12-01`).
- **No fatal flaw.** All three judges found none in LT (judge-fun §Fatal flaws; judge-feasibility §Fatal flaws; judge-fidelity §Fatal flaws).
- **The fun judge preferred CA** for its legible chase. A preference is not a fatal flaw. Its objections to LT become the fixes below, and CA's chase devices (stars, Legends, visible pity) are grafted in.

### 1.2 Objections to the spine and how they are fixed

| Objection (source) | Fix in this GDD |
|---|---|
| Thinnest first 30 minutes; about 15 Swap/Restock prompts (judge-fun §2) | Keep rule plus trip summary: no prompt per fish (§6.1). Page ★ on catch 1 and ★★ within minutes; a new-account sheen guarantee by catch 12 (K15); first upgrade at 20 min at C = 40 (§6.12) |
| Rarity is opaque: the tier counts hidden loci, and lab words show on screen (judge-fun §2; judge-fidelity §Living Tank) | Quality is a sum of visible layers only, shown on the card (§6.2). On-screen words are WoW-like: trait, bloodline, carrier, study. "Locus", "genome", "allele" and "sequence" stay in code |
| The long game runs through the hardest system; wild Legendary pity is 125 h at C = 40 (judge-fun §2) | Long goals that need no breeding: Lunkers (wild-only Epics), Legends (one named, Legendary fish per zone page) and Feats (feats.md). Breeding is one road to the top, not the only one |
| Fishing fades late (judge-fun §2; judge-fidelity) | Kinship is counted in the pacing (K10); Lunkers, Legends, Codex, coins and trophies come only from catches; non-fishing Keeper XP waits in the Wayfarer bank, paid beside catch XP (K104: keepers-path.md) |
| Tide Day ×1.5 in a fixed weekly window is appointment FOMO (judge-fun §2) | Removed. The Extravaganza brings a derby slot, visitors and plaques, and no production buff (§6.9) |
| First upgrade and Keeper 2 times do not follow from the constants (judge-fun §2; judge-fidelity) | Recomputed with a throwaway model over §5. Keeper 2 lands on catch 1, and the first upgrade at 20 min at C = 40 (§6.4) |
| Genetics has no pity (judge-fidelity) | Breeding pity (K22) and a floor on mythic mutation (K17) |
| The icon tank changes the decided look (judge-fidelity; judge-feasibility) | Ordered fallback. Both steps (Focus 3D, then the icon tank) depart from the decided look, in the order the owner chose (`owner-forks.md#decided-look-fallback-2026-12-01`) |
| Feasibility conditions (judge-feasibility §Spine and grafts) | One 3D actor budget (K34); P14 split from the aura probe (§11); Wildborn echo and kin crosses deferred to R8; a committed pacing simulator in R1; every log capped (K44); debug time controls in R1 |

### 1.3 Grafts (each fits the spine's vocabulary: Glimmer, chambers, Keeper, Codex, Tide's Favor)

Every graft is DEFAULT (unconfirmed). An anchor in the Why column gives a reason; it does not decide the graft.

| # | Graft | From | Attaches to (replaces) | Why |
|---|---|---|---|---|
| 1 | Keep rule, trip summary, reveals sized by quality | AL §3.1, §5 | §6.1 catch intake (LT's per-catch offer card) | Ends reveal fatigue at C = 120 (judge-fun graft 6; curator-addon.md:240). Its restocking is decided (`owner-forks.md#decided-keep-rule-2026-12-01`) |
| 2 | Visible quality sum, pity shown on hover (`brief.md#decided-lean-ups-2026-12-01`), new-account sheen by catch 12 (K15) | CA §4.2-4.3 | §6.2 rarity (LT's hidden-locus score) | Readable rarity (judge-fun §2) |
| 3 | Legends: one named, once-per-account fish per zone page, after the first Epic | CA §3.2 | §6.7 Codex | A wild road to Legendary (judge-fidelity graft 3) |
| 4 | Breeding pity, mythic floor, free spawning | CA §4.3; AL §3.5 | §6.5 breeding | `owner-forks.md#decided-ground-rules-2026-12-01` for genetics (judge-fidelity graft 4; judge-feasibility fix 4) |
| 5 | Tidemarks: account-wide one-time deeds, retroactive, a growing reef (folded into Feats: `brief.md#decided-lean-ups-2026-12-01`; feats.md) | AL §1.2 (renamed: not "Legacy") | §6.6 progression | The most WoW-native piece (judge-fidelity graft 2; judge-fun graft 9) |
| 6 | Fewer companion slots than companions | AL §1.3, §3.6 | §6.8 (LT's fixed helper order, K25) | Restores the VT's choice of pets (insaniquarium-virtual-tank.md:270,380) |
| 7 | Podiums score only real-item facts; received data never changes a collection | CA §12 | §6.10 boards (seed-check stays as a badge) | Honest leaderboards (`owner-forks.md#decided-social-2026-12-01`) |
| 8 | Self-healing Codex pages: source tags, 150-catch rule (K61), "Discovered here" | CA §3.1 | §6.7 Codex | Zone lists are LEAD (forever-fishing.md:16) |
| 9 | 1 Hz ticker adapter (K47); care frozen in combat, instances and encounters | AL §3.4, MA10 | §6.3 clock (window-only stepping) | The tank must run with the window closed (judge-feasibility) |
| 10 | Renderer interface; icons above the measured cap; look fork to owner | CA §13, §16 | §7 (LT's silent icon-tank mode) | Both fallback steps depart from `owner-forks.md#decided-fish-look-2026-12-01`, and the owner chose them (`owner-forks.md#decided-look-fallback-2026-12-01`) |
| 11 | A mote clicked in flight pays ×1.5 (K37) | AL §3.4 | §6.4 production | An active-play reward (judge-fidelity graft 8). VT coins are clicked as they fall and vanish at the floor (insaniquarium-virtual-tank.md:222,298); the bonus is our own |
| 12 | Two-key pantry; adjacent XP banked (K104); picky eaters | AL §3.3, MA8; judge-fidelity shared gap | §6.9 | Cooking 300 does not unlock everything at minute 0; the VT's special diets bridge to cooking (insaniquarium-virtual-tank.md:160,361). The Keeper-rank key narrows `owner-forks.md#decided-beyond-fishing-2026-12-01`, and the owner confirmed it (`owner-forks.md#decided-food-pantry-2026-12-01`) |
| 13 | Seasons collection outside every total | CA §3.3 | §6.7 (LT's seasonal producers) | `owner-forks.md#decided-ground-rules-2026-12-01` (judge-fidelity graft 10; curator-addon.md:419) |
| 14 | A new install starts rested | AL MA10 | §6.11 | A cheap first-session boost (judge-fun graft 10) |
| 15 | Comms early (R3) and a "Done when (client-verified)" exit per rung | CA §17; AL MA6 | §14 ladder (LT's social at M6) | Comms carry the least-verified constraints (judge-feasibility) |
| 16 | Export string with a checksum, never a tamper lockout | CA §Risks | §6.10, Core/Codec | curator-addon.md:430 |
| 17 | Lunker: a wild-only, home-water specimen | CA §4.1 D | §6.2 rarity | Some things only the wild gives, so fishing stays the centre (`owner-forks.md#decided-beyond-fishing-2026-12-01`) |
| 18 | Weekly-first orders whose dailies bank | judge-fidelity shared gap | §6.6 orders (LT's daily-first K29) | Daily quests are not year one (wow-progression-systems.md:18) |

**Not taken.** AL's Lantern Society and Charters (a calendar wall: judge-fun §3), AL's Lantern caches (`owner-forks.md#decided-ground-rules-2026-12-01`), AL's raider that takes motes (a loss mechanic), the name "Legacy" (clashes with Blizzard's system), CA's paid clutches (`owner-forks.md#decided-ground-rules-2026-12-01`), CA's hopper (care nearly vanishes: judge-fidelity), CA's extra currencies (meter count), CA's subzone-text signs (localized text: README.md:221), and LT's Tide Day buff. LT's Wildborn echo, kin crosses and Paragons move to R8.

## 2. Vision and design rules

**Vision.** A living aquarium beside your WoW Forever character, stocked only with fish you really caught. Each session at the water visibly changes it, and the tank grows over months in both mechanics and look (`brief.md#decided-brief-2026-12-01`).

| # | Design rule | What it rules out |
|---|---|---|
| 1 | **Every fish is one you caught**, or one bred from your catches. Species are curated real itemIDs (forever-fishing.md:21) | Invented species, fish sold for currency, fish from nowhere |
| 2 | **The tank is alive.** It eats, sheds, sulks, hosts visitors and follows its water (the Virtual Tank loop: `brief.md#decided-brief-2026-12-01`; sulking: `owner-forks.md#decided-fish-care-2026-12-01`; visitors and water rules DEFAULT) | A static display case |
| 3 | **Fishing makes the tank; the tank pays for itself.** Production funds growth; catches bring in every new species and wild trait, and bred fry descend from catches (a fishing addon on the Virtual Tank loop: `brief.md#decided-brief-2026-12-01`; fishing stays the centre: `owner-forks.md#decided-beyond-fishing-2026-12-01`; this split between catches and production is DEFAULT) | A tank that needs no fishing, or fishing that ignores the tank |
| 4 | **Kind by design.** Nothing owned dies, decays or leaves without a confirmed choice. Away time is a bonus, luck has a floor, and nothing is a gamble (`owner-forks.md#decided-fish-care-2026-12-01`, `owner-forks.md#decided-away-2026-12-01`, `owner-forks.md#decided-ground-rules-2026-12-01`) | Death, debt, decay, loot boxes, paid rerolls |
| 5 | **Azeroth feeds the water.** Cooking, inns, zones, holidays, quests, dungeons and reputation unlock things; fishing stays the centre (`owner-forks.md#decided-beyond-fishing-2026-12-01`) | Chores that replace fishing |
| 6 | **Honest.** The addon is passive. It labels self-reported values, uses no invented IDs, and calls nothing working until it is client-verified (passive: `REPO/README.md:21-22`; labelled boards: `owner-forks.md#decided-social-2026-12-01`; evidence tiers: `REPO/AGENTS.md:23-27`; the rest DEFAULT) | Automation of real items; unlabelled leaderboards |

**It never acts on its own.** The addon observes catches and game state. It never casts for the player, and never uses, moves or deletes an item. With the Line Home, and only after a yes, the player's own Fishing key also reels in, and a few of the game's settings, Auto Loot among them, change while they fish and go back afterwards (`owner-forks.md#decided-line-home-2026-12-25`). No build does that yet.

### 2.1 The four pillars

| Pillar | What it holds | Owning doc |
|---|---|---|
| Keeper level | levels 1-50, talents, milestone choices, chamber deeds, the Wayfarer bank; orders (gdd.md §6.6, K29) | keepers-path.md |
| The tank | the catch pipeline, chambers, residents, care, production, breeding, the hybrid look, companions, visitors, decor, the Lurker; later likenesses, the Shore and the watch | gdd.md §6.1-§6.5, §6.8, §7 (depths-and-shores.md and idle-progression.md for their parts) |
| The Codex | zone pages, stars, Legends, Lunkers, collections, rumours; later the Depths world | gdd.md §6.7 |
| Feats | one achievement list, point milestones, titles, the crest | feats.md |

Glimmer is the only currency. Every other system feeds a pillar. The full map, with one owning doc per system, is `consolidation.md` §2 (the four-pillar framing is DEFAULT).

## 3. Owner decisions and where they live

| Decision (anchor) | What it fixes | Where |
|---|---|---|
| `docs/design/brief.md#decided-brief-2026-12-01` | A Forever fishing addon; Virtual Tank loop, mechanics only; WoW RPG progression; WoW assets; rarity and expansion in mechanics and look | Whole document; §6.8 for expansion |
| `docs/design/brief.md#decided-setup-2026-12-01` | Local git and GitHub, pushing after every commit; Workflow runs announced, not gated; Claude may deploy to the client and read SavedVariables | Process: none here |
| `docs/design/brief.md#decided-public-repo-2026-12-01` | The repository is public, with a fresh history and the MIT licence | Process: none here |
| `docs/design/brief.md#decided-release-pipeline-2026-12-01` | A build-only release workflow now; CurseForge uploads only after a readiness review | Process: none here |
| `docs/design/brief.md#decided-gdd-plan-2026-12-01` | This GDD is the build plan, from R1 "Living Barrel" to v1.0 at R7; numbers and minor details stay tunable | This document and §14's ladder |
| `docs/design/brief.md#decided-bench-screenshots-2026-12-01` | The bench may take two screenshots, and Claude views only those two | §7's bench; the owner views any other screenshot himself (consolidation D61) |
| `docs/design/brief.md#decided-level-progression-2026-12-01` | Keeper levels from fishing and adjacent play grant talent points, tank expansions and goals | §6.6 → keepers-path.md |
| `docs/design/brief.md#decided-blizzlike-ui-2026-12-01` | Every UI element looks Blizzlike; `ui-style.md` is the binding guide | §8 → ui-style.md, which wins |
| `docs/design/brief.md#decided-lean-progression-2026-12-01` | Few, deep systems; no mobile-game patterns | Every system; consolidation.md |
| `docs/design/brief.md#decided-lean-ups-2026-12-01` | Tidemarks fold into Feats; pick-1-of-3 only at milestone levels; pity meters only on hover | Feats replace Tidemarks (§6.6 → feats.md); pick-1-of-3 at milestone levels (keepers-path.md); pity on hover (K15, §8) |
| `docs/design/brief.md#decided-test-latest-build-2026-12-01` | Every owner test runs the newest build on `main` that passes `make check` | Process: none here |
| `docs/design/brief.md#decided-readme-status-2026-12-01` | The README tells guildmates what is playable; it says "not ready to download" until the owner gives the word | Process: none here |
| `docs/design/owner-forks.md#decided-tank-scope-2026-12-01` | One account-wide aquarium | `AzerothAquariumDB` holds everything; the per-character file holds layout, skill reads, last zone and logout-resting only (§9) |
| `docs/design/owner-forks.md#decided-fish-care-2026-12-01` | Owned fish never die; neglect means sulking | §6.3. No death, disease, eviction or forced release. A full aquarium blocks breeding instead (§6.5). Ownership starts at the Keep rule (`owner-forks.md#decided-keep-rule-2026-12-01`) |
| `docs/design/owner-forks.md#decided-fish-look-2026-12-01` | Hybrid 3D models plus exact item icons, after a performance check | §7, gated on P3-P5; the fallback order is `owner-forks.md#decided-look-fallback-2026-12-01` |
| `docs/design/owner-forks.md#decided-away-2026-12-01` | Rested bonus while away; no decay | §6.11. Amended by `owner-forks.md#decided-screensaver-idle-2026-12-01`: nothing else runs offline except the bounded watch (idle-progression.md). Rested hours are spent only while fishing (`owner-forks.md#decided-rested-spend-2026-12-01`) |
| `docs/design/owner-forks.md#decided-social-2026-12-01` | Sharing, visiting, derbies and leaderboards from the start | §6.10, from R3 (P8; visits and gifts also P20); the fallback is `owner-forks.md#decided-social-fallback-2026-12-01` |
| `docs/design/owner-forks.md#decided-catch-types-2026-12-01` | Junk becomes decor; coins and treasure are collections; trophy wall | §6.1 routing; §6.7 Finds, Coin Hoard, Trophy Wall |
| `docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01` | Cooking and inns, exploring, holidays and the Extravaganza, quests, dungeons and rep all feed the aquarium | §6.9, each with its client signal. The pantry's rank key is decided (food-pantry), and round 3 confirmed postcards only for zones with water and the labelled fallbacks (round2-confirmed) |
| `docs/design/owner-forks.md#decided-breeding-2026-12-01` | Full two-parent genetics with inherited traits and mutations | §6.5 |
| `docs/design/owner-forks.md#decided-ground-rules-2026-12-01` | Visible bad-luck protection on rare rolls, and Glimmer never buys better odds; distinct from My Aquarium; seasonal fish may live in the tank with no production or power, and seasonal content returns yearly | §6.2, §6.5, §6.7, §12 Q9 |
| `docs/design/owner-forks.md#decided-food-pantry-2026-12-01` | Basic food is free; premium foods cost Glimmer and open by both Cooking and Keeper rank; a real dish is observed, never consumed | §6.3, §6.9 |
| `docs/design/owner-forks.md#decided-look-fallback-2026-12-01` | If the bench fails: Focus 3D, then the icon tank with "See in 3D" on the card | §7 |
| `docs/design/owner-forks.md#decided-social-fallback-2026-12-01` | If comms fail, ship the labelled fallback: watch-only plus tokens and export strings; local boards if receiving fails; visits and gene gifts wait if whispers fail | §6.10 |
| `docs/design/owner-forks.md#decided-session-length-2026-12-01` | Tuned for 2 h a day, so one-time sinks take roughly 1.5-3 months | K35, K69 |
| `docs/design/owner-forks.md#decided-orders-cadence-2026-12-01` | Weekly orders plus one daily that banks up to 3 days | §6.6, K29 |
| `docs/design/owner-forks.md#decided-rested-spend-2026-12-01` | Rested hours are spent only while fishing | K32 |
| `docs/design/owner-forks.md#decided-keep-rule-2026-12-01` | The Keep rule decides at catch time; ordinary repeats and unhatched roe are restocked; Release has a confirmation and a 24 h undo | §6.1, §6.5 |
| `docs/design/owner-forks.md#decided-screensaver-idle-2026-12-01` | Idle time watching the tank may add bounded progress, favouring discovery and care over currency; it amends away | §6.3's clock, §6.11; idle-progression.md |
| `docs/design/owner-forks.md#decided-afk-choice-2026-12-07` | AFK never runs the played clock: the tank pauses as at logout, or keeps watch (the Watch view under the bounded idle rules), as the player chooses | §5's played clock, §6.3's ticker, W1, R1 and W2; idle-progression.md §2.1 (K301); its detection defaults are decided by `owner-forks.md#decided-round3-defaults-2026-12-07` |
| `docs/design/owner-forks.md#decided-power-from-levels-2026-12-07` | Keeper levels hold all power, and Feats hold looks and titles: talent points come only from levels (46 at the cap), and the croaker joins free at Keeper level 14 | §6.6; K39, K55, K59 → keepers-path.md (K106, K109), feats.md |
| `docs/design/owner-forks.md#decided-depths-after-v1-2026-12-07` | v1.0 stays R1-R7; all Depths work comes right after it, as R9 | K65, §6.9, R7 and R9 → depths-and-shores.md §7.1 |
| `docs/design/owner-forks.md#decided-companion-order-2026-12-07` | Addon work now: the span probe on a free evening, then the in-game second screen right after R1. The Windows viewer, the screensaver and desktop 3D come after v1.0. Curator's standalone client is studied for ideas, as its licence allows. Amended by `owner-forks.md#decided-asap-companion-2026-12-07`: Keep watch (W1) and the Windows viewer and screensaver (DC1) now ship before R1 (asap-plan.md §1). | §11's P36-P39 → desktop-companion.md §5; asap-plan.md; curator-standalone-client.md §8 |
| `docs/design/owner-forks.md#decided-played-hour-breeding-2026-12-07` | Breeding counts played hours (care, growth, a parent's rest, the ray seer) at 2 played hours per server day | K5, K18, K19, K52, K59; §6.5, §6.12, R5 |
| `docs/design/owner-forks.md#decided-round2-confirmed-2026-12-07` | Round 2's last five defaults are confirmed: 3 E, 3 G, 8 A, 9 D and 11 A. Inns, holidays and reputation are built in full, so that P11, P12 and P13 pass; a labelled fallback ships only where its probe truly fails | §6.7, §6.9, §6.10, §11, R3 and R7 |
| `docs/design/owner-forks.md#decided-ui-style-amendments-2026-12-07` | ui-style.md takes round 3's amendments (a)-(e), the pinned tank's Escape exception included; Peg'gul and, to an extent, Curator are the exemplars | §8 → ui-style.md; K56 |
| `docs/design/owner-forks.md#decided-glimmer-icon-2026-12-07` | Glimmer's icon is 132877 `INV_Enchant_ShardGlimmeringSmall` | the coin box (ui-style.md row 17), from R1 |
| `docs/design/owner-forks.md#decided-top-title-2026-12-07` | The top title is "%s the Reefwarden" | feats.md §4, point milestone 19 |

## 4. Core loops

```
 cast ─► catch (rolled, committed) ─► Keep rule ─► resident ──► fed? ─► sheds motes ─► click / sweep / gleaner
   ▲          │                                       │  └─ hungry ─► peckish ─► sulks (never dies) ─► feed
   │          ├─► Codex, Lunker, Legend trail, coins, trophies, Finds → decor
   │          └─► Kinship: residents shed faster while you fish
   └──── Glimmer ─► chambers, Nursery, Reserve, companions, food, decor, study ─► a bigger, livelier tank
```

| Loop | Span | What the player does | Basis |
|---|---|---|---|
| Moment | seconds | A catch splashes in; motes fall and are clicked (×1.5 in flight, K37) or swept; a hungry fish is fed; a visitor drifts by | `brief.md#decided-brief-2026-12-01`; DEFAULT |
| Session | 15-120 min | Fish a zone while the trip summary ticks; feed; pick roe; spend Glimmer on the next upgrade; claim an order; log out in an inn | DEFAULT |
| Week | days | Fry grow up with care (K19); weekly orders; a guild derby or the Sunday Extravaganza; study a bloodline | `owner-forks.md#decided-breeding-2026-12-01` (fry, bloodlines); `owner-forks.md#decided-social-2026-12-01` (derbies); `owner-forks.md#decided-beyond-fishing-2026-12-01` (the Extravaganza); weekly orders, study and the cadence DEFAULT |
| Long term | months | Chambers and themes; companions; Codex stars and Legends as fishing skill rises; Lunker and Legendary lines; Keeper levels, talents and Feats; holidays that return yearly | DEFAULT |

## 5. Provisional constants (K-table)

All values are provisional and DEFAULT (unconfirmed). They live in `Data/Constants.lua` and are retuned only there, from logged C (P2) and the pacing simulator. Each addendum keeps its own block: K71-K100 depths-and-shores, K101-K199 keepers-path, K201-K299 feats, K301-K399 idle-progression, K401-K499 desktop-companion. A superseded row keeps only a pointer (consolidation.md §4.1).

**Clocks.**
- **Played:** logged-in time outside addon restrictions (`Enum.AddOnRestrictionType` Combat, Encounter, ChallengeMode, PvPMatch, Map or Chat, with `ADDON_RESTRICTION_STATE_CHANGED`: forever-api.md:311) and outside instances (My Aquarium pauses there: competitor-addons.md:92; how we detect an instance needs client probe P18) and, from R1, outside idle time: AFK or the Watch view up (K301: idle-progression.md; `owner-forks.md#decided-afk-choice-2026-12-07`). The tank sim pauses there and at logout. From W1 the player may have AFK open the Watch view instead (Keep watch), whose time is watch time, never played time.
- **Per catch.**
- **Server day:** `GetServerTime` and the daily reset (forever-api.md:267; wow-progression-systems.md:386). Day-gated items assume 2 played hours per server day (K35).
- **"While fishing"** (K10, K32) is defined in K46.

| K | Constant | Value |
|---|---|---|
| K1 | Meal ("Fed") | lasts 120 played min; Hardy +30, Delicate −30 |
| K2 | Peckish | the next 60 played min; production ×0.5 |
| K3 | Sulking | production ×0; growth credit and spawning pause. After a meal, ×0.5 for 15 played min, then Content |
| K4 | New arrival | arrives fed for 20 played min (the first Feed is a tutorial beat) |
| K5 | Hour of care | a played hour the fish spends fed or Peckish (by you or a companion), never while it sulks (K1-K3). Breeding's clocks (K18, K19, K59's ray seer) count played hours, converted from the approved server days at K35's 2 played h per server day (`owner-forks.md#decided-played-hour-breeding-2026-12-07`). Idle time is never played time (§5's played clock; K301), so they hold while AFK or watching |
| K6 | Base production, Glimmer per played hour (Content adult) | species tier I 30 · II 45 · III 70 · IV 100 · V 130 · seasonal fish 0 (`owner-forks.md#decided-ground-rules-2026-12-01`). "Seasonal fish", here and in K7, K40, K59 and K61, means the two species in season half the year, Raw Winter Squid 13755 and Raw Summer Bass 13756 (§6.7); tournament fish are not seasonal |
| K7 | Quality multiplier | Common 1.0 · Uncommon 1.2 · Rare 1.45 · Epic 1.75 · Legendary 2.2. A resident's aura: an Epic or better resident gives +5 % to its chamber-mates, and a Legend +10 % to residents from its page in its chamber; a seasonal fish gives none (`owner-forks.md#decided-ground-rules-2026-12-01`) |
| K8 | Yield trait; life stage | ×0.9 to ×1.3; fry 0, juvenile 0.5, adult 1 |
| K9 | Floor cap with no gatherer | 4 played h of production. Then shedding pauses; nothing is lost |
| K10 | Kinship (while fishing) | each catch: every resident +3 % for 30 played min (to +15 %), and residents of its species a further +5 % (to +25 %). So ×1.40 in a one-species starter zone, about ×1.15-1.25 once the tank is mixed |
| K11 | Catch Glimmer | 3 per fish, +1 / +2 / +3 from 400 / 1,600 / 4,800 account catches (a stand-in for zone bands: no research measures the per-catch skill-up rate, and forever-fishing.md:61 says only that skill-ups come from caught fish); 1 per non-fish catch; +5 on each of the first 10 catches; restocking pays +1 Glimmer and +1 XP |
| K12 | Codex rewards | new species +50 Glimmer, +40 XP (seasonal fish (K6) excluded: they grant no Glimmer or XP, per `owner-forks.md#decided-ground-rules-2026-12-01`). Page ★: 25 / 150 / 300 Glimmer and 40 / 250 / 500 XP (starter / mid / high band). ★★ pays double plus the page's own decor piece, never a piece of a set: each §6.8 set has one source, and a zone's theme set comes from its postcard (K65). ★★★ (its Legend) pays 5× plus a plaque |
| K13 | Grades below effective skill 150 | Runt 15 % · Slight 25 % · Sound 30 % · Hefty 22 % · Prize 6 % · Colossal 2 %, worth 0 / 1 / 2 / 3 / 5 / 7 points. Skill 150 removes Runt, 225 removes Slight, 300 doubles Prize and Colossal (skill lifts the floor, never the ceiling: fishing-log-addon.md:63) |
| K14 | Quality score and tiers | score = grade + sheen (Opaline 3, Gleam 4, Ghost 6) + Hardy 1 + a matched mythic pair 12; a Lunker scores grade 10. Only visible layers count. Common 0-3 · Uncommon 4-6 · Rare 7-9 · Epic 10-12 · Legendary ≥ 13, so a matched pair is Legendary only with at least 1 more point. Computed wild odds in home waters, from K13, K41 and K49 with wild matched pairs counted: 78.5 / 18.0 / 2.9 / 0.65 / 0.03 % |
| K15 | Tide's Favor (every bad-luck guarantee, shown on hover only: `brief.md#decided-lean-ups-2026-12-01`) | Prize or better within 30 catches of a species; a sheen within 300 (a new account: by catch 12); a Lunker within 250 home-water catches; Legendary within 5,000. A get-away counts ½ once detectable (P14). K17, K22, K40's guarantee, depths-and-shores K82 and idle K304 are Tide's Favor too. |
| K16 | Bloodline record | 12 traits × 2 copies at 4 bits = 12 bytes, 16 base64 characters |
| K17 | Mutation | 1 % per copy passed on. A mythic mark appears in 0.2 % of roe spawned in a chamber of the matching theme, guaranteed by the 500th such roe |
| K18 | Spawning | free; clutch of 2-6 roe (fertility trait); takes 2 played h. A parent then rests 4 played h, 14 if it carries a matched mythic pair (`owner-forks.md#decided-played-hour-breeding-2026-12-07`) |
| K19 | Growth | fry → juvenile after 2 hours of care; → adult after 4 more (tempo trait ±2 h) (`owner-forks.md#decided-played-hour-breeding-2026-12-07`) |
| K20 | Inbreeding | offspring of parents who share a parent are Frail: −15 % yield, never lethal. A wild outcross or gene gift clears it |
| K21 | Study (reveal one hidden trait) | 40 Glimmer × species tier; the mythic mark costs 200. Deterministic, never a roll |
| K22 | Breeding pity | after 2 clutches without a chosen phenotype whose odds were ≥ 25 % per roe, the 3rd clutch contains it |
| K23 | Nursery slots | 1 with the Banded Cask; then +1 at 2,100 / 8,400 / 25,200 |
| K24 | Reserve slots (dormant storage) | 10 free; +10 at 1,400 / 4,200 / 11,200 / 22,400 / 42,000 (60 max; 70 with the Reserve Keeper talent: keepers-path.md §4.2) |
| K25 | Companion slots | 1 / 2 / 3 / 4 at Keeper 3 / 12 / 24 / 36, aquarium-wide; a roster of 7 companions (§6.8) |
| K26 | Chambers (capacity by level; cost by level in Glimmer; opens at) | Brookwater 4 / 6 / 8 / 10 / 12; — / 300 / 900 / 4,200 / 11,200; start (its Glass Tank, Reef Tank and Grand Basin frames go on sale at Keeper 4 / 7 / 12). Saltreach 6 / 8 / 10 / 12; 8,400 / 16,800 / 28,000 / 42,000. Twilight Grotto 4 / 6 / 8; 33,600 / 50,400 / 70,000. Wildwater Basin 4 / 6 / 8; 33,600 / 50,400 / 70,000; its key: a Wailing Caverns clear or 3 wild-water species. Tidal Court 4 / 6 / 8; 42,000 / 56,000 / 78,400; its early road: Keeper 20 plus any tournament fish or 5 trophies. Every one-time sink (chambers, Nursery, Reserve, companions) totals about 789,000 Glimmer (§6.8). Chambers open by deeds at Keeper levels 10 / 20 / 25 / 30 (K108: keepers-path.md); costs and capacities stand. |
| K27 | Keeper XP to the next level | Superseded by K101 (keepers-path.md §6). |
| K28 | Keeper XP sources | catch 3 (+1 per grade above Sound) · restock 1 · feeding 1 (10 per played h max) · spawn 20 · hatch 15 · fry grows up 50 · first visit of a visitor 25 · Codex (K12) · orders (K29); Lunkers and skill-ups per K102 (keepers-path.md). First visits are a finite pot: 25 × the visitors met (K30), except holiday, night, likeness and sighting rows, which pay none. Holidays pay no XP, as seasonal content carries no power (keepers-path.md §3.2; `owner-forks.md#decided-ground-rules-2026-12-01`); idle K306 gives night rows 0 XP; a likeness's own kill and a sighted rare's own sighting already banked their XP (depths-and-shores.md §2.9). |
| K29 | Orders (weekly-first) | weekly 3 × (250 Glimmer, 200 XP); daily 1 × (40, 40), banking up to 3; from Keeper 5; drawn only from zones the account visits |
| K30 | Visitors | One table. Each row is a creature display with a source tag (base, relic, holiday, likeness, sighting, Feats, night, Shore, Lurker) and an unlock condition. From Keeper 8, a roll every 20 played min for the chamber on view; one visitor per chamber at a time, and a roll while none is present brings one, weighted by the rows unlocked. A visitor stays 30-60 min, and 1 in 3 leaves a gift (20-100 Glimmer or a decor piece). The base roster is the base rows in `Data/Visitors`. Night rows draw only during the watch (idle K306). `tools/pacing.lua` is to derive visitor Glimmer and XP from this row (consolidation D16). |
| K31 | Rested accrual | 1 rested hour per 8 h logged out; per 4 h if the character logged out resting (inn or city), and at that rate online while resting and not fishing. Cap 8. A new install starts with 4 |
| K32 | Rested effect | while fishing with rested hours left, production ×1.5; each such hour uses 1 rested hour (rested XP is likewise spent only while earning). Spent only while fishing (`owner-forks.md#decided-rested-spend-2026-12-01`) |
| K33 | Comms | prefix `AzAq` (the client allows ≤ 16 characters) and ≤ 255 bytes per message (forever-api.md:283), longer payloads in parts. Our send budget: 4 messages, refilling 0.8 per second (DEFAULT; also the wire track's setting). It sits under the reported 10 per prefix refilling 1 per second [L] (forever-api.md:284) and below The Fishing Log's 6 refilling 1.2 per second, which still met "too fast" errors (fishing-log-addon.md:423,435). Nothing is sent while an addon restriction is active (forever-api.md:311) |
| K34 | Render gate | one budget for every 3D actor (fish, companions, visitors, sparkles, decor). Full 3D if the mixed-body bench at that actor count costs ≤ 5 % FPS against the bench baseline (binding) and ≤ 1.0 ms/frame of addon time. Otherwise Focus 3D with the largest count ≥ 3 that passes. Otherwise the icon tank. The owner chose this fallback order (`owner-forks.md#decided-look-fallback-2026-12-01`) |
| K35 | Pacing assumptions | average resident base 30 / 45 / 70 / 100 / 130 below 200 / 800 / 2,400 / 6,000 account catches / after; quality ×1.03 / 1.10 / 1.25 / 1.45 / 1.65 and yield ×1.0 / 1.0 / 1.08 / 1.15 / 1.22 below 5 / 20 / 60 / 150 played h / after; uptime 0.85 before the turtle steward, 0.98 after; Kinship ×1.4 / 1.25 / 1.15 below 1 / 5 h / after; rested on throughout (a 2 h/day player banks 2.75 rested h a day); 2 played h per server day; Codex 50 / 30 / 15 Glimmer and 80 / 50 / 25 XP per h below 20 / 100 h / after; orders 74 Glimmer per played h from Keeper 5 (K29 at 2 h a day: 1,030 a week over 14 h); visitor gifts as `tools/pacing.lua` is to derive them from K30 (D16). Every multiplier other than rested and Kinship (food, sets, talents, auras, Shoaling, habitat, the Trophy Wall, the croaker, click in flight) is ×1, so the K42 cap never binds in §6.4 and a player who uses them runs ahead of the tables. A point exactly on a band edge takes the higher band. Purchases cheapest-first |
| K36 | Comfort (decor budget) | 10 / 16 / 22 / 28 / 34 points per chamber level. A piece costs 1 (small), 2 (medium), 4 (large) or 8 (centrepiece). ≥ 80 % used raises the mood floor by 10 %; a complete set gives +5 % production in that chamber. A set is complete when all of its pieces are placed, whatever its size. Every named set is eligible: each theme set as §6.8 lists it (1-3 pieces), each dungeon relic set at the 2 pieces K65 gives it (where §6.8 shows fewer, the rest are ID TBD) and each reputation decor set (K65). Display decor costs no Comfort and counts toward neither the 80 % nor a set, though each piece is still one actor in K34. Display decor is any piece from Feats (milestones, metas, Feats of Strength), the Night Watch, a holiday (`owner-forks.md#decided-ground-rules-2026-12-01`) or a social chapter. |
| K37 | Click in flight | a mote clicked before it settles pays ×1.5 |
| K38 | Activity XP cap | Superseded by K104 (keepers-path.md §6). |
| K39 | Tidemark thresholds and rewards | Superseded (`owner-forks.md#decided-power-from-levels-2026-12-07`): the croaker joins at Keeper level 14 (K109: keepers-path.md); the Heritage Reef, "Aquarist" and the top title are Feats point milestones (K205, K208: feats.md); the +2 talent points retire (K106). |
| K40 | Legend trail; a Legend | opens at Keeper 15 with the page at ★★. After the page's sign, each catch of the Legend's species on that page rolls 2.0 / 1.6 / 1.3 / 1.1 / 0.9 / 0.8 % (skill bands 1-6), guaranteed by the 60 / 80 / 100 / 130 / 160 / 200th. A Legend is Legendary, at 1.5× scale, with a halo and a plaque; its aura is K7's. A seasonal species is never a Legend (`owner-forks.md#decided-ground-rules-2026-12-01`) |
| K41 | Lunker | 0.5 % of home-water catches; wild only, never inherited; weight = species maximum × 1.2-1.6 |
| K42 | Multiplier cap | The product of every production bonus is capped at ×4: food (K52, picky eaters included), rested (K32), Kinship (K10), decor sets (K36, the makrura's +5 %: K59), talents (K56), a resident's aura (K7), Shoaling and time-of-day habitat (K62) and the Trophy Wall (K61). Outside the cap: a resident's own rate (K6 × K7 × K8 × mood), the wrong-salinity ×0.9 (K62), and payouts per mote or per catch (click in flight K37, the croaker's extra mote K59, catch Glimmer K11). Curator caps its stacking at 6× (curator-addon.md:182) |
| K43 | Keep rule (default) | keep a Codex first (species, grade or sheen), Rare or better, a Lunker, a rumour target, or anything while a display slot is free; send other keepers to the Reserve; restock the rest with a trip-summary line |
| K44 | Log caps | pedigree stubs 2,000 · restock log 500 · social cache 200 players · unknown-ID log 300 · catch log 1,000 (older entries summarised) |
| K45 | Wildborn echo (R8) | 3 % of later wild rolls of a restocked species in that zone take half their traits from your line, for 30 days, at most 20 lines; 12 Paragon targets |
| K46 | "While fishing" (K10, K32) | a Fishing cast (`UNIT_SPELLCAST_SENT` with an ID in `Data/FishingSpells.lua`: forever-api.md:300) or a catch within the last 5 played min |
| K47 | Tick rates | the sim steps at 1 Hz, window open or closed (`Adapters/Ticker`); motion steps per frame while the window is shown, and 3D positions update at ≤ 30 Hz |
| K48 | Trip summary | one line every 10 catches, and one on stopping. Extended by keepers-path K112 (its XP line) and feats.md's Feats line (K211). |
| K49 | Wild trait defaults (copy frequencies; each fish draws two copies) | the Hardy copy 0.3, so 51 % of wild fish are Hardy; the Gleam and Ghost copies about 0.079 each, so 2.5 % show a sheen (Opaline 1.25 %, Gleam 0.625 %, Ghost 0.625 %); the Starlit mark about 0.006, so about 1.2 % of wild fish carry it and 0.0036 % are a matched pair. The K14 odds assume these. Per-zone tables in `Data/Genes.lua` may differ |
| K50 | Mood look (`SetDesaturation`) | Content 0 · Peckish .4 · Sulking .85 |
| K51 | Mote value | 1-5 Glimmer a mote |
| K52 | Premium food | 60-300 Glimmer per chamber-day. Effects: +15 % production · +60 min fed · +1 roe on the next clutch · +2 hours of growth once per fry (`owner-forks.md#decided-played-hour-breeding-2026-12-07`) · Kinship +10 points. Picky eaters (a few tier IV-V species): +25 % on their favourite premium food only. Cooking a fish dish: 1 free serving, at most 21 a server week |
| K53 | Pantry tiers | food tier 1-5 = the lower of the Cooking bracket (1 / 75 / 150 / 225 / 300) and the Keeper rank (Apprentice … Master Keeper: K57). Both keys are decided (`owner-forks.md#decided-food-pantry-2026-12-01`) |
| K54 | Decor price | 50-5,000 Glimmer a piece |
| K55 | Talent points and respec | from Keeper 5, 1 point a level (46 by level 50, from levels only: `owner-forks.md#decided-power-from-levels-2026-12-07`); three trees of about 30 points, a tier per 5 points in a tree; respec 2,000 Glimmer, falling to 200 over 30 days. → K106 (keepers-path.md) |
| K56 | Talent effects (one per tier) | The table in keepers-path.md §4.2 (Husbandry, Angling, Aquascaping); every value provisional. ui-style.md §3's Talents tab names the same three trees (`owner-forks.md#decided-ui-style-amendments-2026-12-07`). |
| K57 | Keeper ranks and unlocks | ranks at levels 1 / 10 / 20 / 30 / 40 (Apprentice, Journeyman, Expert, Artisan, Master Keeper); level cap 50, with a title; naming residents at 2. The other level gates are in K25, K26, K29, K30, K40, K55, K59 and K108. The cap title is Grand Keeper (keepers-path.md §4.5). |
| K58 | Tidemark deeds (Tidemarks each; category total) | Superseded by feats.md §3 (K202). |
| K59 | Companions (price; gate; effect) | Turtle steward: 300 Glimmer; Keeper 3; feeds basic food to hungry fish. Murloc gleaner: 1,500; Keeper 6; collects settled motes. Croaker: free at Keeper level 14 (K109; `owner-forks.md#decided-power-from-levels-2026-12-07`); every 5 min, each Content fish except a seasonal one (`owner-forks.md#decided-ground-rules-2026-12-01`) sheds one extra mote. Kelp tender: 11,200; Keeper 18; Nursery spawning −25 % time, +1 roe. Ray seer: Codex, 10 pages at ★; reveals one hidden trait per 2 played h slotted (`owner-forks.md#decided-played-hour-breeding-2026-12-07`). Makrura valet: 21,000; Keeper 15, or any 3 relic sets; +5 Comfort per chamber, set bonuses +5 %. Tide spirit: 42,000; Keeper 36; doubles visitor rolls |
| K60 | Release | a confirmation, a 24 h undo, then a pedigree stub of about 30 bytes (stubs capped in K44). `owner-forks.md#decided-keep-rule-2026-12-01` |
| K61 | Collections | Codex: a row its page's stars ask for turns optional after 150 account catches on that page without it, *Sampled* ones too (§6.7). Coin Hoard: displays at 10 / 20 / 30 coins, never all 44. Trophy Wall: +1 % production per mounted plaque, to +10 %; fished trophies only (loot, kill and Extravaganza-win recognitions are Feats of Strength: feats.md §6); a plaque for a seasonal species is for show and adds nothing (`owner-forks.md#decided-ground-rules-2026-12-01`). Visitors' Log: set decor at 5 / 10 / all visitors (all = the base rows of K30) |
| K62 | Habitat and schooling | native chamber ×1.0; wrong salinity ×0.9 (stockable only with Water affinity); night-only and day-only fish ×1.25 at their time of day; night fish ×1.25 at all hours in the Twilight Grotto; Shoaling +5 % beside its own species |
| K63 | The Lurker | circles for 60 s; 5 clicks drive it off for a purse of 20-100 Glimmer (the visitor-gift range, K30). It is an opt-in row of K30; its weight is to come from `tools/pacing.lua`, which will count its purse in visitor income (consolidation D18). Nothing wards it off: switch it off instead. |
| K64 | Rumours | A rumour names a missing species and its waters or, for a ★★ page whose Legend trail is open, that Legend. It holds until caught; at most 3 hold at once; an inn visit brings a new one while fewer than 3 hold. Catching a species rumour doubles its new-species reward (K12). No expiry. |
| K65 | World tie-in rewards | postcard (first visit to a zone with water: fork 3 E, `owner-forks.md#decided-round2-confirmed-2026-12-07`): that zone's theme (backdrop, light, 1-3 decor pieces) and its visitors; dungeon relic set: a theme, 2 decor pieces and a visitor (after v1.0 a water instance's set becomes a Reliquary: depths-and-shores K79; `owner-forks.md#decided-depths-after-v1-2026-12-07`); reputation: Honored with a home city gives its decor set, Exalted a chamber trim; fishing camp (after v1.0): +1 grade floor |
| K66 | Derbies | 30 or 60 min; plausibility: ≤ 3 catches per 3 s, a weight ceiling, catch times inside the window (fishing-log-addon.md:197-204) |
| K67 | Wire rates, batch limits and payload estimates | HELLO at login after 10-60 s of jitter, then ≤ 1 per 10 min; BOARD (top 5 weekly bests) at login and on change, ≤ 1 per 5 min; VISIT (8 decor IDs, ≤ 12 residents) ≤ 1 per 2 min per requester; GIFT ≤ 1 per 2 min per partner; DERBY entry batches of ≤ 5 catches, ≤ 1 per 10 s; FEED batched, ≤ 1 per 2 min. Payload estimates, not limits: HELLO ~40 B; BOARD ~200 B; VISIT request 12 B, reply ≤ 2 × 230 B (a resident ~18 B); GIFT ~70 B, ACK ~20 B; DERBY OPEN ~40 B, ENTRY ~160 B (a catch ~30 B), END ~40 B; FEED ~40 B. Payload growth: HELLO about +6 B in all (Feat total and worn title, crest index: R2; Depths count: R9); VISIT reply +1 B (Reef stage) and about +48 B (Feats comparison bitfield, total, title, crest, 3 featured feats: R7), and about +8 B (placed likeness, Reliquary page: R9). There is no separate FEATS message. This row absorbs depths-and-shores K87 and feats K212. |
| K68 | Actor channels | scale = species base × grade: Runt .85 … Colossal 1.35, Lunker 1.5, a Legend per K40; alpha: Ghost .55, Opaline .8; animation speed: Flighty 1.3, Placid .8 |
| K69 | Real-time targets (§6.4 is held to them) | first upgrade ≤ 25 min at C = 40 and ≤ 30 min at C = 30, so R1's owner test runs 25-30 min; a companion inside the first hour; Journeyman inside a first long weekend; an expected first Epic inside the first week at 1 h a day; every one-time sink in roughly 1.5-3 months at 2 h a day, about 90-180 played h (`owner-forks.md#decided-session-length-2026-12-01`); `tools/pacing.lua` flags any change that takes the C = 120 finish under 90 h (K115) |
| K70 | Seeded catches (migration 4 → 5, §9) | history only: they fill Codex counts and firsts but pay no Glimmer or XP, earn no Codex one-off or star (K12), and advance neither K11's first-10 bonus nor K15's new-account count, all of which count live catches only. The first 4 seeded fish become residents and fill the Rain Barrel (K26) |

## 6. Systems

### 6.1 Catch pipeline

Basis: `owner-forks.md#decided-catch-types-2026-12-01`, `owner-forks.md#decided-tank-scope-2026-12-01`; the detection rules, the seeded rolls, routing details and the Keep rule are DEFAULT.

**Detection** (the catch track's `Adapters/Catch.lua`).
1. On `LOOT_READY` with `IsFishingLoot()`, read the slots in the same handler. Commit each item when its own `CHAT_MSG_LOOT` receipt arrives, matched by itemID; handlers are idempotent (forever-api.md:7,10). Four documents agree on this; nobody has seen it on a fishing window yet (README.md:10), so P1 is the first gate.
2. The adapter emits `CATCH_CONFIRMED` (receipt seen) or `CATCH_UNCONFIRMED` (no receipt, e.g. full bags: forever-api.md:116). An unconfirmed catch is logged as evidence only and pays nothing, and the trip summary says "bags full".
3. Never identify Fishing from channel events, whose spellIDs are secret; `UNIT_SPELLCAST_SENT` is plain (forever-api.md:8,300).
4. A Luremaster stack (several fish in one slot) rolls once per fish (fishing-log-addon.md:381).
5. Pool versus open water cannot be told apart yet (forever-api.md:117), so no rule depends on it.

**Rolls** (DEFAULT; the rolls track's `Sim/Rolls.lua`, pure). Each catch gets a seeded roll from a pure-arithmetic hash of shared facts only: (character "First-Last", itemID, catch server time, account catch number, slot index). It yields weight and grade, sheen, Hardy or Delicate, temperament and the wild traits. Because every input travels with a shared catch, a guildmate can recompute it (§6.10); no private seed is involved. Rolls commit before any animation, so a reload cannot reroll them (curator-addon.md:233). No `bit` library: the client has it (`REPO/tools/forever_globals.lua:48177`, a dump-derived table that `tools/setup-foreverapi.sh` generates locally and git ignores), but the headless runtime, stock Lua 5.1.5 (`REPO/tools/setup-lua.sh:2`), does not (judge-feasibility finding 3).

**Classification** (the catch track's `Sim/Classify.lua` plus the generated `Data/Catalog.lua`: 41 fish, 3 junk, 44 coins, 19 treasure, 42 trophies, 9 quest, 4 reagent and 4 other items, each with a research `src`). Curated itemIDs first, then the client class/subclass fallback; names are read at runtime because Forever renamed items (forever-fishing.md:21,379-390).

| Kind | Goes to | Basis |
|---|---|---|
| Fish | the Keep rule (below) | `brief.md#decided-brief-2026-12-01` |
| Bloated fish | its parent species, with an Uncommon floor and a "Bloated" tag (the pairing is inferred: forever-fishing.md:246, I) | DEFAULT |
| Junk, containers, reagents (clams, Stranglekelp) | **Finds** → placeable decor (§6.7) | `owner-forks.md#decided-catch-types-2026-12-01` for junk and containers; DEFAULT for reagents, which the decision does not name |
| Hero coins | **Coin Hoard** (§6.7) | `owner-forks.md#decided-catch-types-2026-12-01` |
| "N Pound" trophies, tournament fish | **Trophy Wall**; tournament fish may also live in the Tidal Court | `owner-forks.md#decided-catch-types-2026-12-01` for the Trophy Wall; DEFAULT for living in the Tidal Court |
| Quest fish, other | a Trophy Wall plaque (quest fish) or a Finds log entry (other) | DEFAULT (the catch track left these undecided) |

**The Keep rule** (graft 1, DEFAULT; K43). Nothing asks per fish.
- A catch the rule keeps goes to a free display slot, or else to the Reserve (dormant, 10 slots free: K24). A notable keeper gets its reveal, and its card offers "Swap in?"; a toast carries no buttons (ui-style.md §3, "Toasts follow row 18").
- Everything else is restocked at once (+1 Glimmer, +1 XP: K11, K28). It still counts for the Codex, Kinship and XP, and gets one line in the **trip summary** (every 10 catches, and on stopping: K48). This design treats a restocked catch as never owned, so the never-lose rule (`owner-forks.md#decided-fish-care-2026-12-01`) does not apply to it. The owner confirmed this reading (`owner-forks.md#decided-keep-rule-2026-12-01`).
- Reveals are sized by quality: Commons and Uncommons get the trip-summary line; a new species, Rare and better get a toast (ui-style.md row 18) and a Legend the legendary toast; every toast is skippable and none is long (`brief.md#decided-lean-progression-2026-12-01`; curator-addon.md:240). Toasts queue out of combat and game dialogs (curator-addon.md:242).
- "Keep everything" is an option. "Ask me" was dropped (`owner-forks.md#decided-small-answers-2026-12-25`). The default exists because about 15 prompts in the first half hour was the spine's biggest fun flaw (judge-fun §2).

**Unknown IDs** are logged with zone and time (capped, K44), shown with a stable look hashed from the name (competitor-addons.md:285), and reviewed into `Data/` (forever-fishing.md:402).

### 6.2 Species and rarity

Basis: `brief.md#decided-brief-2026-12-01` (a robust rarity system); the model below is DEFAULT; pity follows `owner-forks.md#decided-ground-rules-2026-12-01`.

Real item quality cannot carry rarity: fishing loot is almost all Common (forever-fishing.md:18; README.md:117). No Forever drop or catch rates exist (README.md:118). So the tank assigns rarity itself, in visible layers.

| Layer | When | Source | Changes | Basis |
|---|---|---|---|---|
| Species tier I-V | curated per itemID | zone band (forever-fishing.md:156-165, L); night, day and season flags (forever-fishing.md:355-363); event fish | base production (K6) | DEFAULT |
| Weight and grade | per catch, seeded | a weight skewed low in the species range (an idea from fishing-log-addon.md:15, with our own grade names: K13) | size, score, records | DEFAULT |
| Lunker | per catch, home pages only | 0.5 % (K41); wild only, never bred (graft 17) | score 10 (Epic), records, Trophy Wall | DEFAULT |
| Sheen, mark, Hardy, temperament | per catch from the wild traits; inherited when bred | per-zone trait frequencies (§6.5) | look (§7), score, swim style | DEFAULT (the trait list and its effects); that bred fish inherit them follows `owner-forks.md#decided-breeding-2026-12-01` |
| Quality tier | derived | the score in K14, drawn in `ITEM_QUALITY_COLORS` read at runtime (wow-progression-systems.md:10) | production ×K7, a resident's aura (K7), boards | DEFAULT |
| Legend | Codex trail | one named fish per zone page (K40; §6.7) | forced Legendary, 1.5× scale, a halo, a plaque (K40) | DEFAULT |

**Readable by construction.** The resident card shows quality as its sum, for example "Rare 8 = Hefty 3 + Hardy 1 + Gleam 4". Hidden traits, carriers included, never count toward quality. They change only production (Bounty) and breeding, which the card shows in Glimmer per hour and odds, so revealing a trait never changes a fish's colour. Computed wild odds, assuming skill below 150 and K49's wild frequencies (Hardy 51 %; a sheen 2.5 %, split Opaline 1.25 %, Gleam 0.625 %, Ghost 0.625 %; a matched Starlit pair 0.0036 %): Common 78.5 %, Uncommon 18.0 %, Rare 2.9 %, Epic 0.65 % (mostly Lunkers), Legendary 0.03 %. Vibe's cosmetic 84 / 14 / 1.6 / 0.35 / 0.05 % (competitor-addons.md:157) is the baseline; here rarity changes income (competitor-addons.md:298).

**Pity: Tide's Favor** (K15; `owner-forks.md#decided-ground-rules-2026-12-01`). Every counter shows on hover (`brief.md#decided-lean-ups-2026-12-01`; ui-style.md row 13). Pity can bias only **tank-side** rolls; the addon cannot make a species drop (wow-progression-systems.md:231). A species you lack gets an innkeeper rumour instead (§6.9).
- A new account is guaranteed a sheen by catch 12 (K15), so the first session has an "aha".
- Breeding has its own pity (K22) and a mythic floor (K17).
- Ruled out: paid rerolls, keys, caches and better odds bought with Glimmer (curator-addon.md:423). Glimmer can buy extra roe (premium food and the kelp tender each add 1 to a clutch: K52, K59), which is more draws at unchanged odds; the owner's ground rules allow it (`owner-forks.md#decided-ground-rules-2026-12-01`: fork 1 A). Curator has no pity (curator-addon.md:23); Blizzard added Battle-Stone pity in 5.3.0 (wow-progression-systems.md:210).

**Roads to the top** (scores from K13 and K14). Epic: a Lunker (expected about 143 home-water catches, guaranteed by 250: K41, K15), or a big fish with a sheen: a Colossal with Opaline or Gleam, a Prize with Ghost, a Hardy Prize with Gleam, or a Hardy Hefty with Ghost. Legendary: a Legend (from Keeper 15: K40), a bred matched mythic pair with at least 1 more point from grade, Hardy or a sheen (§6.5; a Delicate, unsheened Runt pair scores 12, which is Epic), a sheened Lunker or a Colossal Ghost (both rare), or the 5,000-catch backstop (K15). The first Epic lands before the first Legend at every C (§6.4), which fixes CA's Legendary-before-Epic order (judge-fidelity §Collector's Atlas).

### 6.3 Tank, care and sulking

Basis: `owner-forks.md#decided-fish-care-2026-12-01` (never die; neglect = sulk), `owner-forks.md#decided-away-2026-12-01` (no decay); food per `owner-forks.md#decided-food-pantry-2026-12-01`; the AFK pause per `owner-forks.md#decided-afk-choice-2026-12-07`; timings DEFAULT.

**Where fish live.** Display chambers (rendered, eat, shed; at most 12 per chamber: K26), the Nursery (roe and fry), and the Reserve (dormant: no needs, no production). Wild catches arrive adult. There is **no eviction**: the first slice's evict-oldest line (`REPO/AzerothAquarium/Sim/Tank.lua:29`) and its 12-fish ring rebuild in `Main.lua` are replaced by the persistent aquarium (§9).

| State | Trigger | Production | Look (3D / icon) |
|---|---|---|---|
| Content | fed (K1: 120 played min) | full | normal |
| Peckish | the 60 min after a meal ends (K2) | ×0.5 | desaturation .4 (K50), slower swim |
| Sulking | after that, until fed (K3) | ×0; growth credit and spawning pause | desaturation .85 (K50); drifts to the floor |
| Making up | the first 15 played min after a sulk (K3) | ×0.5 | colour returns |

- **Never:** death, disease, stat or grade loss, release, debt (insaniquarium-virtual-tank.md:8). My Aquarium kills after about 19 h of play (competitor-addons.md:8,89-90); Vibe starves fish on the wall clock (competitor-addons.md:162). Neither happens here.
- **Played time only, through a 1 Hz ticker** (graft 9; K47). `C_Timer.NewTicker` (forever-api.md:408) drives the sim with the window closed. Today the tank steps only in the window's `OnUpdate` (`REPO/AzerothAquarium/UI/TankWindow.lua`), so this moves into `Adapters/Ticker`. The ticker pauses during addon restrictions and in instances (forever-api.md:311; My Aquarium pauses in instances: competitor-addons.md:92; our instance check needs client probe P18), so a dungeon never makes a fish sulk. It also pauses while idle: AFK or the Watch view up (K301; `owner-forks.md#decided-afk-choice-2026-12-07`). If P18 finds no reliable signal, only the addon restrictions pause the tank (Encounter covers boss fights), and a long dungeon run counts as played time. Motion still steps per frame while the window is shown.
- **Food.** Basic food is free and unlimited, and Feed all is one click (`owner-forks.md#decided-food-pantry-2026-12-01`). Premium foods cost Glimmer and are unlocked by a two-key pantry (§6.9). The addon never consumes a real item.
- **The turtle steward** (the first companion, §6.8) feeds hungry fish. K69 wants it inside the first hour at every C; `tools/pacing.lua` regenerates its time (consolidation D56), so early sulking teaches the loop and then stops being a chore.
- **One reminder**, at the first peckish fish, governed by a verbosity setting (competitor-addons.md:288). Never in combat or instances.
- **Recovery is fast** (K3), fixing the VT's multi-day depression (insaniquarium-virtual-tank.md:394).

### 6.4 Production economy and currencies

Basis: `brief.md#decided-brief-2026-12-01` (the Virtual Tank production loop); every number is provisional and DEFAULT.

**Meters.** One spendable currency, as LT proposed; Curator switched off its own second currency the day it was built (curator-addon.md:159).

| Meter | Sources (clock) | Sinks |
|---|---|---|
| **Glimmer** (spend) | catches (per catch, K11); production (played h, K6-K10); Codex one-offs (K12); orders (server day, K29); visitor gifts (K30); restocking (K11) | chambers, Nursery, Reserve, companions (§6.8); premium food at 60-300 per chamber-day (K52); study (K21); decor at 50-5,000 (K54); talent respec at 2,000, falling to 200 over 30 days (K55; Forever's falling fee: wow-progression-systems.md:69) |
| **Keeper XP** (progress) | catches, care, breeding, Codex, orders, visitors (K28); adjacent activities, banked (K104) | none: levels open slots, chambers and talents |
| **Tide's Favor** (pity) | catches or clutches that miss (K15, K22) | spent automatically by each guarantee; shown on hover only |

Rested hours are a multiplier pool, not a currency (§6.11).

**Production.** Each Content resident sheds motes worth 1-5 (K51) at the rate K6 × K7 × yield × mood per played hour. Motes sink and rest on the floor without fading; the floor holds K9, and Sweep or the gleaner collects them. A mote clicked in flight pays ×1.5 (K37). Epic and better fish lift their chamber-mates by 5 % (K7; competitor-addons.md:298 asks for mechanical rarity). Food, rested, Kinship, sets, talents, a resident's aura (K7), Shoaling, time-of-day habitat and the Trophy Wall multiply, capped together at ×4 (K42). A resident's own rate, the wrong-salinity penalty, click in flight and the croaker's extra mote sit outside the cap.

**Glimmer per played hour, as a function of C:**

`G(C, t) = C·(3 + b + r) + Σ residents [K6·K7·yield·mood]·R·Kin + Codex(t) + Orders + Visitors`

- `b` = 0..3, the band bonus (K11); `r` ≈ 1 once the display is full (restocking).
- `R` = 1.5 while fishing on rested hours (K32); `Kin` = 1.15-1.40 while fishing (K10), 1.0 when not.
- Keeper XP per hour = `C·(3.4 + r) + Codex + Orders + Feeding + Breeding + Visitors`, with adjacent XP paid from the Wayfarer bank (K104). The 3.4 is K28's 3 XP a catch plus its grade bonus at K13's odds below skill 150 (Hefty 0.22 × 1 + Prize 0.06 × 2 + Colossal 0.02 × 3 = 0.40); here `r` ≈ 1 is K28's restock XP.

**Where the Glimmer comes from**, in Glimmer per played hour at each point, from a throwaway calculation over K35:

| Played h | Residents (C = 40 / 80 / 120) | Catches (C = 40 / 80 / 120) | Tank (C = 40 / 80 / 120) | Codex, orders, visitors | Tank share |
|---|---|---|---|---|---|
| 0.5 | 6 / 6 / 6 | 160 / 320 / 480 | 331 / 331 / 331 | 50 / 124 / 124 | 61 / 43 / 35 % |
| 3 | 8 / 8 / 8 | 160 / 320 / 480 | 454 / 681 / 681 | 154 | 59 / 59 / 52 % |
| 10 | 8 / 10 / 10 | 200 / 400 / 600 | 669 / 1,302 / 1,302 | 154 | 65 / 70 / 63 % |
| 30 | 18 / 18 / 20 | 200 / 480 / 720 | 2,876 / 4,108 / 4,564 | 134 | 90 / 87 / 84 % |
| 60 | 20 / 26 / 32 | 240 / 560 / 840 | 5,638 / 7,329 / 11,727 | 134 | 94 / 91 / 92 % |
| 120 | 46 / 48 / 48 | 280 / 560 / 840 | 12,967 / 17,590 / 17,590 | 119 | 97 / 96 / 95 % |

**Reproducing it from §5.** Catches = C × (3 + b + r), with b from K11 and r = 1. Tank = residents × base × quality × yield × uptime × 1.5 (rested) × Kinship, all from K35, with every other multiplier at ×1 (K35), so the ×4 cap (K42) never binds here. The fifth column is Codex (K35) plus 74 for orders from Keeper 5 and 30 for visitor gifts from Keeper 8 (K35, as published; `tools/pacing.lua` is to derive visitor gifts from K30, a code-track item: consolidation D16, §6.7). Tank share = Tank ÷ (Tank + Catches + that column). Account catches are C × played h, and six cells sit exactly on an account-catch band edge: C = 40 at 10 h (400, K11), C = 80 at 10 h (800, K35), C = 80 at 30 h and C = 40 at 60 h (2,400, K35), and C = 80 at 60 h and C = 40 at 120 h (4,800, K11). The whole 60 h row also sits on K35's 60-played-hour edge for quality and yield. Every such cell takes the higher band, as K11 and K35 read. The resident counts come from cheapest-first buying (K35).

**What the table says.**
- Early goals scale about 1/C: catches and Codex one-offs pay for the first upgrade.
- From about hour 30 the tank earns 84-97 % of the Glimmer, so later goals are weakly sensitive to C. Tripling C (40 → 120) moves the finish line only from 122 h to 92 h. That is the robustness the feasibility judge wanted against an unmeasured C (README.md:118).
- **Fishing keeps its place** by what it makes, not by its Glimmer share. While you fish, Kinship lifts production by 15-40 % (K10), and rested hours are spent only while fishing (K32; `owner-forks.md#decided-rested-spend-2026-12-01`). Every new species, wild trait, page, Lunker, Legend, coin and trophy comes only from a catch, and every bred fry descends from caught fish (yours, or a guildmate's through a gene gift: §6.5). A player who stands in town at the keyboard earns base production and nothing new; while he is AFK, the tank produces nothing (K301).

**Time to key goals** (played hours of fishing; day-gated items assume 2 h a day, K35; expected value, with the pity cap in brackets):

Levels on K27, as published; K101's levels: keepers-path.md §2. `tools/pacing.lua` regenerates both (consolidation D57).

| Goal | C = 40 | C = 80 | C = 120 |
|---|---|---|---|
| Keeper 2 (catch 1) and Elwynn page ★ | 1-2 min | 1 min | 1 min |
| First sheen (new-account pity by catch 12) | ≤ 18 min | ≤ 9 min | ≤ 6 min |
| **First upgrade:** Banded Cask, 300 Glimmer (K26; C = 30: 22 min) | **20 min** | 14 min | 11 min |
| Keeper 5: talents and orders open (to be regenerated: D56) | 34 min | 21 min | 15 min |
| Turtle steward (Keeper 3 slot, 300 Glimmer: K25, K59; to be regenerated: D56) | 51 min | 38 min | 31 min |
| **First rank:** Journeyman Keeper (level 10) | 4.2 h | 2.8 h | 2.1 h |
| First Epic (a Lunker or better) [I] | 3.0 h (6.3 h) | 1.5 h (3.1 h) | 1.0 h (2.1 h) |
| Legend trails open (Keeper 15) | 11.7 h | 7.8 h | 5.8 h |
| First Legend (the trail opens at Keeper 15; a rumour names the Legend at the next inn visit (K64); then about 35 catches of its species, from K40's 2.0 % a catch guaranteed by the 60th; only if P11 truly fails, the Lunker sign of fork 3 G (`owner-forks.md#decided-round2-confirmed-2026-12-07`) can take longer) | ≈ 12.5-14.5 h | ≈ 8-10 h | ≈ 6-8 h |
| First bred Legendary, counted from owning two carriers of one species: clutches, breeding pity and 6 hours of care (K18, K19, K22; `owner-forks.md#decided-played-hour-breeding-2026-12-07`); the matched pair needs 1 more point to reach 13 (K14) | ≈ 10-20 played h over 1-2 weeks | same | same |
| Saltreach, the second chamber | 21.7 h | 16.5 h | 13.9 h |
| Expert Keeper (level 20) | 24.2 h | 15.9 h | 11.9 h |
| Artisan Keeper (level 30) | 67.7 h | 44.6 h | 33.2 h |
| Tidal Court (fifth chamber) | 83.3 h | 71.4 h | 62.8 h |
| **Every one-time sink** (≈ 789k Glimmer) | **122 h** | **102 h** | **92 h** |
| Master Keeper (level 40) | 141 h | 91 h | 68 h |
| Level cap (50) | 250 h | 162 h | 120 h |
| Wild Legendary backstop (5,000 catches) | 125 h | 62.5 h | 41.7 h |
| Every Codex page and Paragon line | 300 h+; needs Fishing 300 on some character (forever-fishing.md:7) | | |

**Owning the two carriers comes first, and it scales with 1/C.** About 1.2 % of wild fish carry the Starlit mark (K49), so two of one species take about 170 catches of it (about 4.2 / 2.1 / 1.4 h at C = 40 / 80 / 120 on a one-species page). Carriers glint at night (§6.5), but the default Keep rule keeps no fish for carrying a mark (K43), so once the display is full a breeder keeps carriers by hand, with "Ask me" or "keep everything" (§6.1).

**Real-time targets this tuning is held to** (K69). All of K69's targets hold. Every one-time sink lands at 122 / 102 / 92 h at C = 40 / 80 / 120, inside the decided roughly 1.5-3 months (about 90-180 h at 2 h a day: `owner-forks.md#decided-session-length-2026-12-01`). C = 120 has about 2 h of headroom, so a change that adds Glimmer is checked against 90 h on the tool's run (K115: keepers-path.md).

**After the finish line**, production flows into repeatable sinks (food, study, decor, Paragon projects in R8) under the ×4 cap (K42). The VT ran out of sinks at about 610,000 of its currency (insaniquarium-virtual-tank.md:18,387).

**Reproducibility.** These tables come from a throwaway calculation. R1 ships `tools/pacing.lua`, which drives the real `Sim/` modules headless on an injected clock with synthetic catches at C = 30/40/80/120 and regenerates this section (judge-feasibility finding 2).

### 6.5 Genetics, breeding and surplus offspring

Basis: `owner-forks.md#decided-breeding-2026-12-01` (full two-parent genetics, inherited traits, mutations); `owner-forks.md#decided-fish-care-2026-12-01` (no death, so nothing is culled); `owner-forks.md#decided-played-hour-breeding-2026-12-07` (breeding counts played hours); trait list, costs and pity DEFAULT (pity itself follows `owner-forks.md#decided-ground-rules-2026-12-01`). Research found no Fish Tycoon gene model (insaniquarium-virtual-tank.md:404), so this model is our own.

**Engine and data.** The genetics track's `Sim/Genetics.lua` is a generic, data-driven two-parent engine: discrete and additive loci, dominance orders, blends, per-copy mutation and "impossible" genotypes that are re-rolled, never killed. This design is a definition table in `Data/Genes.lua` (unsexed, 12 traits), plus per-zone wild frequencies. Changing traits later changes data, not the engine.

| # | Trait (on-screen name) | Inheritance | Effect | Shown at catch? |
|---|---|---|---|---|
| 1-3 | Growth I-III | additive, 0-3 each | adult weight percentile, which sets a bred fish's grade at maturity | hidden |
| 4-5 | Bounty I-II | additive, 0-2 each | production ×0.9-1.3 (K8) | hidden |
| 6 | Hardiness | Hardy dominant over Delicate | meal length ±30 min (K1); quality +1 (K14) | yes |
| 7 | Temperament | Placid > Shoaling > Curious > Flighty > Ornery | swim style (`REPO/AzerothAquarium/Sim/Motion.lua:12-19`); Shoaling +5 % beside its own species (K62) | yes |
| 8 | Sheen | plain dominant; Gleam and Ghost recessive; one of each shows as Opaline | shine and translucency; quality +3 to +6 (K14) | when expressed |
| 9 | Mark | recessive mythic marks, one per region (Starlit first; the others TBD) | carriers glint at night; a matched pair adds +12 (K14) | as a night glint |
| 10 | Fertility | additive | clutch of 2-6 (K18) | hidden |
| 11 | Tempo | additive | growth ±2 hours of care (K19; `owner-forks.md#decided-played-hour-breeding-2026-12-07`) | hidden |
| 12 | Water affinity | fresh / salt / twilight, codominant | Content in a second water type | hidden |

- **Wild fish** draw traits from per-zone frequencies (curated, tunable). Starlit has a frequency of about 0.006, so about 1.2 % of wild fish carry it (K49).
- **Revealing** a hidden trait: Study (K21, deterministic), the ray seer (one per 2 played h slotted: K59; `owner-forks.md#decided-played-hour-breeding-2026-12-07`), breeding evidence, a courtship reveal in the watch (idle-progression.md K309) or a visiting likeness's Reveal act (depths-and-shores.md K74). Roe previews show Punnett odds for every revealed trait, and a "suggested pair" hint helps new breeders.
- **On screen** the words are trait, bloodline, lineage, carrier and study; never locus, genome, allele or sequence (judge-fidelity).

**Breeding** (all DEFAULT).
1. **Pair:** two Content adults of one species in one chamber, plus a free Nursery slot (the first comes with the Banded Cask, K23, about 20 min in at C = 40: §6.4). The courting glint teases it before then.
2. **Spawn:** free (graft 4), with odds shown first; takes 2 played h (K18). Nothing is ever staked on a roll (`owner-forks.md#decided-ground-rules-2026-12-01`).
3. **Clutch:** 2-6 roe (K18), each showing its visible traits. Hatch as many as you have free Nursery slots.
4. **Grow:** fry → juvenile → adult over 6 hours of care (K5, K19; `owner-forks.md#decided-played-hour-breeding-2026-12-07`). Growth runs on the played clock, so changing the PC clock gains nothing (K47) [I].
5. **Pity:** after 2 clutches that missed a chosen phenotype at ≥ 25 % per roe, the 3rd contains it (K22). The mythic mark mutates only in a matching-theme chamber and is guaranteed by the 500th such roe (K17).
6. **Frail** offspring of close kin lose 15 % yield and never die; a wild catch or a guild gene gift clears it (K20).

**Where surplus offspring go** (must-answer 1).
- **Roe are not owned until hatched** (`owner-forks.md#decided-keep-rule-2026-12-01`). Unhatched roe are restocked into the zone's restock log (tank-side only; capped at 500 entries, K44) for +1 Glimmer and +1 XP each (K11, K28).
- **A grown fry needs a display or Reserve slot** to leave the Nursery. Until then it waits, as the VT's heir waits for space (insaniquarium-virtual-tank.md:237), and a waiting fry blocks further spawning. A full aquarium plus a full Reserve means no pairing; the Spawning screen says "make room to breed". Breeding is **blocked, never lossy** (CA §10).
- **Owned fish leave only by an explicit act.** Move to the Reserve (K24); Release, with a confirmation, a 24 h undo and a 30-byte pedigree stub (K60; stubs capped at 2,000: K44); or Gift, which sends genes, never the fish (§6.10). Release removes an owned fish for good once the undo lapses, as the owner confirmed (`owner-forks.md#decided-keep-rule-2026-12-01`). Vibe's one-click wipe is the anti-pattern (competitor-addons.md:189).
- **Population stays bounded** by Nursery slots, growth time and space, never by C. Pacing never assumes a release: past a full Reserve, the planning player's breeding stays blocked (consolidation D55).

**Later (R8):** Paragons, 12 curated multi-trait targets (K45), each paying its own title through feats.md BL10-11 (First Paragon, Paragon Line); the Heritage Reef is the one growing centrepiece (feats.md K208; insaniquarium-virtual-tank.md:400,437); the Wildborn echo (K45), where a restocked line can return as "descendant of your line"; and kin crosses between same-body species. The feasibility judge deferred the last two for their coupling and state (judge-feasibility §Spine and grafts, condition 3).

### 6.6 Progression spine: Keeper levels, Feats, standing, orders, Codex

Basis: `brief.md#decided-brief-2026-12-01` (RPG progression from WoW's systems); `owner-forks.md#decided-tank-scope-2026-12-01` (account-wide); `owner-forks.md#decided-power-from-levels-2026-12-07` (levels hold the power, Feats the looks); every other element DEFAULT.

**Keeper levels and ranks.** Levels 1-50 on K101, account-wide. Levels 1-50, ranks, talents, milestone choices and chamber deeds are keepers-path.md (K101-K115), which amends this section (`brief.md#decided-level-progression-2026-12-01`). Its §4.1 lists every level's reward.

**Feats.** Tidemarks fold into Feats (`brief.md#decided-lean-ups-2026-12-01`): one WoW-style achievement list with titles, its point milestones and the Heritage Reef. feats.md owns them (K201-K213). Feats give looks and titles; every power reward comes from Keeper levels (K39, K55).

**Standing.** There is no addon-side reputation grind; AL's daily-commission society was a calendar wall (judge-fun §3). Standing means WoW's own reputations, read as inputs that unlock decor and themes (§6.9; the read is researched: instance-signals.md:174,176; P13 confirms it at 71139).

**Orders** (K29; graft 18). Weekly-first: three weekly orders and one daily, of which up to three stay open. An open daily never expires, and a day that finds three open adds none, so a player who left none open loses nothing within three days (`owner-forks.md#decided-orders-cadence-2026-12-01`). They are derived from server time (fishing-log-addon.md:127) and drawn only from zones the account visits (an earlier The Fishing Log drew empty zones on 58 % of days: fishing-log-addon.md:137). Examples: "catch 20 fish in Westfall", "hatch a fry", "earn a page ★★". An order that expires after completion still pays (curator-addon.md:97).

**Codex** progression (pages, stars, Legends) is in §6.7.

### 6.7 Collections

Basis: `owner-forks.md#decided-catch-types-2026-12-01` (junk → decor, coins and treasure, trophy wall); `owner-forks.md#decided-beyond-fishing-2026-12-01` (exploring); Seasons per `owner-forks.md#decided-ground-rules-2026-12-01`; page rules, Legends, the Bloodline Folio and rewards DEFAULT. Postcards only for zones with water narrow the exploring decision, and the owner confirmed that (fork 3 E: `owner-forks.md#decided-round2-confirmed-2026-12-07`).

**The Codex, by zone.**
- **About 45 zone pages**, one per page row in `Data/Pages`, keyed by page ID; `Data/Pages` maps one or more uiMapIDs from `C_Map.GetBestMapForUnit` (forever-api.md:270) to a page (Zephras Isle is 2521 and 2665: fishing-log-addon.md:376). Skill bands come from forever-fishing.md:156-165; Forever's own zones include Mount Hyjal 2482, Zephras Isle 2521, Darkspear Islands 2524, Riverglades 2548 and Shen'dralas 2652 (fishing-log-addon.md:376).
- **Self-healing** (graft 8). Each species row carries a source tag: *Sampled* (a Wowhead Forever sample), *Classic* (Classic-derived) or *Observed* (this account's catches). A row that the page's stars ask for turns optional after 150 account catches on that page without it (K61). That is a *Classic* row, or a *Sampled* one on a page that no Classic list names a fish for. A species caught where the page doesn't list it gets a "Discovered here" entry. No page can dead-end on LEAD data (forever-fishing.md:16).
- **Stars.** ★ Charted: every required species caught on the page. ★★ Surveyed: each required species at Hefty or better. ★★★: the page's Legend. Rewards in K12.
- **Legends** (graft 3; K40). A Legend is a named, once-per-account resident of one of the page's **real** species, so no new item IDs are needed. Names are our own (Forever lacks Old Ironjaw and Old Crafty: README.md:132), for example *Old Brightscale*, a Raw Brilliant Smallfish 6291 of Elwynn.
  - The trail opens at Keeper 15 with the page at ★★ (K40), after the first Epic at every C (§6.4).
  - **The sign** is ID-keyed, never subzone text (localized: README.md:221). It is an innkeeper's rumour naming the Legend (K64; P11), or, only if that probe truly fails, a Lunker caught on the page (fork 3 G, §6.9).
  - A Legend is Legendary, 1.5× scale, with a halo, a plaque and a page aura (+10 % to residents from that page in its chamber: K7).
- **Special pages:** the Extravaganza (tournament fish), Angler's Quests (Nat Pagle's quest fish: forever-fishing.md:300-303) and Seasons (below).
- **Records** per species: best weight account-wide and per page, grade firsts, and first-catch provenance (character, page, date), after Curator's per-copy history (curator-addon.md:24). Rolled weights always carry a "rolled" badge.

| Collection | Contents | Completion and rewards | Basis |
|---|---|---|---|
| **Finds** → decor | Junk, containers and reagents. Forever has no Old Boot (forever-fishing.md:293); "waterlogged" exists only as the Waterlogged Crate 6352. Mapping: Old Teamster's Skull 6301 → skull pile 190400; Battered Chest 6356 and Tightly Sealed Trunk 20708 → chests 196976 / 196982; Stranglekelp 3820 → seaweed 200829; clams 5523 / 5524 / 7973 → clam beds 196998 / 196999; Old Wagonwheel 6455, Waterlogged Crate 6352 and Message in a Bottle 6307 → icon decor (model ID TBD from wow-assets.md §5). Item IDs: forever-fishing.md:206-207,252-253,257,260,285; decor fileIDs: wow-assets.md:286-287,291-292,300,314 | first find: an entry plus a placeable piece | `owner-forks.md#decided-catch-types-2026-12-01` for junk and treasure; DEFAULT for reagents and the mapping |
| **Coin Hoard** | 44 Poor hero coins, 14 copper, 13 silver, 17 gold, in the range 286263-286328 (forever-fishing.md:12,112). Only 30 have fishing evidence, and which Dalaran yields them is open (README.md:131,191); the other 14 are marked "source unconfirmed" | thresholds by count, **never all 44**: 10 / 20 / 30 (K61), shown as gold piles 200137 → 200136 → 200135 (wow-assets.md:289-290,333) | `owner-forks.md#decided-catch-types-2026-12-01`; thresholds DEFAULT |
| **Trophy Wall** | Real "N Pound" trophies at the true weight from their name (forever-fishing.md:264-278); tournament fish 19803 / 19805 / 19806 / 19808 (forever-fishing.md:101-105) and Speckled Tastyfish 19807 (forever-fishing.md:92,304); quest fish; Lunker, Legend and derby plaques; each species' heaviest resident as a "rolled" record; fished trophies only | +1 % production per mounted plaque, capped at +10 %; plaques for seasonal species add nothing (K61; from CA §3.3) | `owner-forks.md#decided-catch-types-2026-12-01`; the production bonus, quest fish and plaques DEFAULT |
| **Visitors' Log** | every visitor seen, in sections by source tag (K30), with a Night section for the watch (idle-progression.md §5), including those that came while the tank window was closed (visitors roll on played time, window open or not: K30, K47), which still leave their gift (insaniquarium-virtual-tank.md:415) | 25 XP on a first visit (K28); set decor at 5 / 10 / all (K61) | DEFAULT |
| **Postcards** | the first visit to each zone with water | unlocks that zone's theme (§6.8) | `owner-forks.md#decided-beyond-fishing-2026-12-01` (exploring unlocks themes); "with water": `owner-forks.md#decided-round2-confirmed-2026-12-07` (fork 3 E) |
| **Bloodline Folio** | bred lines; Paragons in R8 | a display tab; its titles are Feats (feats.md BL10-11) | DEFAULT |
| **Seasons** | Raw Winter Squid 13755 and Raw Summer Bass 13756, each in season half the year (forever-fishing.md:361-362); holiday visitors and decor | returns yearly; **outside every completion total**, with no power: seasonal fish may live in the tank but produce no Glimmer, give no aura or croaker mote, are never a Legend and add nothing to the Trophy Wall's bonus, and holiday decor counts toward neither Comfort's 80 % nor a set (K6, K7, K59, K40, K61, K36; curator-addon.md:419; `owner-forks.md#decided-ground-rules-2026-12-01`); they count only in the Seasons chapter (feats.md §3) | `owner-forks.md#decided-ground-rules-2026-12-01` |

### 6.8 Tank expansion: chambers, themes, decor, companions, visitors

Basis: `brief.md#decided-brief-2026-12-01` (expand the tank in mechanics and theme; WoW assets); `owner-forks.md#decided-tank-scope-2026-12-01` (one aquarium); `owner-forks.md#decided-beyond-fishing-2026-12-01` (exploring unlocks themes); the five chambers, habitat rules, companions, visitors, the Lurker, costs and gates are DEFAULT, except the croaker's gate: free at Keeper level 14 (`owner-forks.md#decided-power-from-levels-2026-12-07`).

**Chambers.** One aquarium, five chambers, each with its own water rules and look. Only the chamber on view renders (K34). Costs are LT's ×1.4, retuned for counted Kinship and rested. The capacities and costs below restate K26. K108 (keepers-path.md) owns the openings.

| Chamber | Water and theme | Capacity by level | Cost by level (Glimmer) | Opens at |
|---|---|---|---|---|
| Brookwater | fresh, inland. Frames: Rain Barrel → Banded Cask → Glass Tank → Reef Tank → Grand Basin | 4 / 6 / 8 / 10 / 12 | — / 300 / 900 / 4,200 / 11,200 | start |
| Saltreach | coastal and open sea | 6 / 8 / 10 / 12 | 8,400 / 16,800 / 28,000 / 42,000 | K108 |
| Twilight Grotto | night and deep water; night fish ×1.25 at all hours (K62); mythic marks mutate here | 4 / 6 / 8 | 33,600 / 50,400 / 70,000 | K108 |
| Wildwater Basin | Deviate fish, eels, elemental water | 4 / 6 / 8 | 33,600 / 50,400 / 70,000 | K108 (key: K26) |
| Tidal Court | tournament and trophy fish; the trophy chamber | 4 / 6 / 8 | 42,000 / 56,000 / 78,400 | K108 (key: K26) |

48 fish on display in all, plus the Nursery (1-5) and the Reserve (10-70), each top with a talent (K23, K24, K26).

**Habitat rules** (DEFAULT; multipliers in K62).
- Water class is sourced for some species only (forever-fishing.md:171-176); an unsourced species is accepted in a fresh or salt chamber without penalty until confirmed.
- A native chamber pays ×1.0. The wrong salinity can't be stocked unless Water affinity allows it, and then pays ×0.9 (K62).
- Night-only and day-only fish (Nightfin, Sunscale: forever-fishing.md:195-196) pay ×1.25 at their time of day (K62; `C_DateAndTime.IsDayTime`: forever-api.md:266). In the Twilight Grotto, night fish pay ×1.25 at all hours (K62).
- There are no hygiene chores (§12 Q9).

**Themes and look.** A chamber's look has three slots, each a list of presets with one source per preset (consolidation D21): backdrop, light and trim; water and sound are fixed layers. A zone's first visit unlocks its theme preset (postcard; zones with water only: `owner-forks.md#decided-round2-confirmed-2026-12-07`).

| Layer | Art | Evidence |
|---|---|---|
| Trim | a trim around the water well (ui-style.md, "What this guide amends", item 4). Presets: the two Feats trims (feats.md point milestones 7 and 18) and reputation's Exalted trim (K65) | The "Marine" texture kit is listed only (wow-assets.md:258): P7. The gold `Dialog` border is backed by ui-style.md §4 (the water well's layer 7) |
| Backdrop | loading screens where a zone has one: Blackfathom 131823, The Drowned City 7963741, Darkspear Islands 8423398. Presets: postcards, relic themes (a dungeon's first-entry vista is its relic theme's backdrop), Feats vistas | DB2 rows (wow-assets.md:351-353); drawing them with `SetTexture` is inferred (wow-assets.md:374): P7. Fallback: today's water gradient |
| Water | the 30 `ocean_h` frames, cycled | inferred (wow-assets.md:263-264): P7 |
| Light | a scene light and fog preset per chamber, plus server day or night. Presets: biome and day or night, holiday presets, Feats moods, relic themes' lights | scene methods (forever-api.md:202); their effect on actors is inferred (README.md:140): P3 |
| Sound | ambience kits 1114 and 131153 (wow-assets.md:416-417); optional music kit 363078 played with `PlaySound(kit)`, never `PlaySoundFile` (wow-assets.md:447-449; the judge caught CA mixing them up) | DB2; how ambience kits behave under `PlaySound` (looping, channel) is inferred (wow-assets.md:443): P21. Fallback: a kit that fails plays nothing |

**Decor and the Comfort budget** (K36). Each chamber level adds placement points, as housing's placement cost does (wow-progression-systems.md:14). Decor comes from Finds, coins, Codex stars, zone themes, relics, the stall (and so milestone keepsakes) and Feats (display decor: K36). Pieces load by fileID through `SetModelByFileID`, whose only Forever user wraps it in `pcall` (README.md:102), so every piece needs probe P6, with decor icons as the fallback. Decor actors count against the one 3D budget (K34). Each set below, each dungeon relic set and each reputation decor set (K65) is complete once all of its pieces are placed, whatever its size (K36). The table lists only pieces with a sourced fileID: Blackfathom, a relic set, has 2 pieces (K65), and its second is ID TBD from wow-assets.md §5.

| Set | Pieces (fileIDs: wow-assets.md:295-297,302-305,311-312,315,317,319-321) | Source |
|---|---|---|
| Westfall wreck | rowboat 190677, barrel 199713, ship's bell 200891 | Westfall postcard |
| Booty Bay docks | pole 189093, tackle box 189092, fish rack 189091 | the stall (a milestone keepsake gives one of its pieces free: keepers-path.md §4.4) |
| Azshara reef | starfish 201331 (coral 201354 and coral tree 201355 are Heritage Reef stages: feats.md K208) | Azshara postcard |
| Darkshore | sea-monster carcass 201568, blue lantern 191096 | Darkshore postcard |
| Stranglethorn | serpent effigy 190304 | a tournament-fish plaque (§6.9; our reading of the old "Extravaganza plaque" [I]) |
| Blackfathom | naga priestess statue 201452 | Blackfathom Deeps relic (§6.9) |

**Companions** (graft 6). The VT's helper pets as mechanics (insaniquarium-virtual-tank.md:16,270), with our own names. Seven companions compete for four aquarium-wide slots (K25), so which ones you run is a choice. Companions never pair fish, pick roe or spend Glimmer, so the tank never plays itself (insaniquarium-virtual-tank.md:395). A companion whose display fails to load shows as an icon sprite. Prices, gates and effects restate K59.

| Companion (display, grade) | Job (K59) | How you get it (K59) |
|---|---|---|
| Turtle steward (sea turtle 1244, A: wow-assets.md:506) | feeds basic food to hungry fish | 300 Glimmer from Keeper 3 |
| Murloc gleaner (baby murloc 15369, DB2 only: wow-assets.md:519, P4) | collects settled motes | 1,500 from Keeper 6 |
| Croaker (frog 6296, A: wow-assets.md:501) | every 5 min, each Content fish except a seasonal one sheds one extra mote | free at Keeper level 14 (K109; `owner-forks.md#decided-power-from-levels-2026-12-07`) |
| Kelp tender (kelp elemental 129945, DB2 only: wow-assets.md:527, P4) | Nursery: spawning −25 % time, +1 roe | 11,200 from Keeper 18 |
| Ray seer (display ID TBD from wow-assets.md; the only mana-ray display is the Spinefin Halibut's body: consolidation D3) | reveals one hidden trait per 2 played h slotted (`owner-forks.md#decided-played-hour-breeding-2026-12-07`) | Codex: 10 pages at ★ |
| Makrura valet (makrura 2835, A: wow-assets.md:522) | +5 Comfort per chamber; set bonuses +5 % | 21,000 from Keeper 15, or any 3 relic sets |
| Tide spirit (water elemental 4907, A: wow-assets.md:117) | doubles visitor rolls | 42,000 from Keeper 36 |

**Liveries.** A livery swaps a companion's look only; job, slot and price stay. Liveries come from Feats (metas and AQ11: feats.md §5) and, after the Depths ship, from bosses and rares with no likeness (depths-and-shores.md §2.1). A boss with a likeness lends no livery.

**Living decor.** A creature display that is never a resident (no slot, food, mood or production) is one actor in K34; its Comfort follows its source (K36).

**Visitors** (K30). Never owned, so never at risk. Who comes is weighted by chamber theme, decor tags, food, holidays and relics; food gating visits is Neko Atsume's idea (insaniquarium-virtual-tank.md:414). The pool (displays from wow-assets.md:494-527): crabs 342 and 979, makrura 2835, frogs, the sea snake 142288 (P4), the gilgoblin 144023, the siren 4973, the naga 4763 (behind a relic), and rarely the threshadon 2836 or hydra 10898. A first visit is logged and pays 25 XP (K28); some leave a gift (K30). Every visitor class in the addenda (relic visitors, visiting likenesses, sighted rares, the Feats hammerhead, night visitors, Shore settlers, the Lurker) is a row of this one table, with a source tag (K30). Each display has one role (consolidation D3), so four displays leave this pool before R6: makrura 2835 (the valet), the sea snake 142288 (the eel body), the gilgoblin 144023 (Gill's livery, after v1.0) and the siren 4973 (Ca'zass's likeness, after v1.0). So no visitor that ships ever leaves the pool. A frog visitor uses neither 6296 nor 6297. The naga 4763 stays; the addenda re-pick theirs. Re-picks are ID TBD from wow-assets.md, and R6 waits for them (consolidation §6.7).

**The Lurker at the Glass** (opt-in; DEFAULT). A toothless shark (143835, A: wow-assets.md:512) circles for 60 s and cannot harm anything or take motes. Five clicks drive it off for a purse of Glimmer (K63). It is an opt-in row of the visitor table. Nothing wards it off. It is the VT's opt-in raid, as a mechanic only (insaniquarium-virtual-tank.md:13).

### 6.9 World tie-ins and their client signals

Basis: `owner-forks.md#decided-beyond-fishing-2026-12-01` (all four activity groups feed the aquarium; fishing stays the centre); the specific rewards are DEFAULT; holidays per `owner-forks.md#decided-ground-rules-2026-12-01`; food per `owner-forks.md#decided-food-pantry-2026-12-01`. Postcards only for zones with water (3 E), the rumour fallback (3 G) and the holiday and reputation fallbacks (11 A) are confirmed, aiming for full function: inns, holidays and reputation are built in full so that P11, P12 and P13 pass, and a labelled fallback ships only where its probe truly fails (`owner-forks.md#decided-round2-confirmed-2026-12-07`).

| Activity | What it feeds | Client signal | Status |
|---|---|---|---|
| Cooking skill | **Two-key pantry** (graft 12; K53): food tier 1-5 = the lower of the Cooking bracket (1 / 75 / 150 / 225 / 300) and the Keeper rank (Apprentice … Master), so Cooking 300 on day one opens tier 1 at once and the rest by rank. Both keys are decided (`owner-forks.md#decided-food-pantry-2026-12-01`). Foods (K52): +15 % production; +60 min fed; +1 roe on the next clutch; +2 hours of growth once per fry (`owner-forks.md#decided-played-hour-breeding-2026-12-07`); Kinship +10 points | 5th return of `GetProfessions` → `GetProfessionInfo`; refresh on `SKILL_LINES_CHANGED` (forever-api.md:181,185); Cooking 300 read in this client (forever-api.md:189) | read V; P10 |
| Cooking a fish dish | 1 free serving of a premium food (at most 21 a server week: K52); the real dish is only observed, never consumed | `LOOT_ITEM_CREATED_SELF` through `CHAT_MSG_LOOT` (curator-addon.md:267); Forever's wording needs client probe P10 | P10 |
| Picky eaters | a few curated species (tier IV-V) gain +25 % (K52) only on their favourite premium food; on basic food they are simply Content, never punished. This is the VT's special diets (insaniquarium-virtual-tank.md:160) as a bridge to cooking. Owned fish are never fodder | — | DEFAULT; food per `owner-forks.md#decided-food-pantry-2026-12-01` |
| Resting in inns | rested accrual ×2 (K31); the home inn shows in the ledger | `IsResting`, `PLAYER_UPDATE_RESTING` (curator-addon.md:269); `HEARTHSTONE_BOUND` (curator-addon.md:270) | P9 |
| Innkeepers | an inn visit brings a rumour while fewer than 3 hold: a missing species and its waters, or an open Legend (K64; Curator's leads: curator-addon.md:180). It holds until caught. The aim is this full feature, with P11 passing. Only if P11 truly fails are there no rumours, labelled, and the Legend sign falls back to a Lunker caught on the page (fork 3 G: `owner-forks.md#decided-round2-confirmed-2026-12-07`). | `GOSSIP_SHOW` (curator-addon.md:271); identifying an innkeeper needs client probe P11 | P11 |
| Exploring zones | the account's first visit to a zone with water earns a postcard (fork 3 E: `owner-forks.md#decided-round2-confirmed-2026-12-07`): that zone's theme (backdrop, light, 1-3 decor pieces: K65) and its visitors join the pool | `ZONE_CHANGED_NEW_AREA` plus `C_Map.GetBestMapForUnit`, re-read after a delay because zone text is stale at load (forever-api.md:269-270) | V |
| Weekly Extravaganza | the suggested guild derby slot; Tastyfish visitors; tournament fish 19803 / 19805 / 19806 / 19808 go to the Trophy Wall and are a Tidal Court key; a win (quest 8193: forever-fishing.md:92) earns the Feat of Strength FS1 (feats.md §6). **No production buff** (the fixed-window buff was FOMO: judge-fun §2) | the window is Sunday 14:00-16:00 (forever-fishing.md:91; fishing-log-addon.md:386); whether the calendar shows it is unknown (forever-api.md:18): P12; `QUEST_TURNED_IN` (curator-addon.md:258) | P12 |
| Holidays | seasonal decor, visitor variants and a chamber light preset; cosmetic, back every year, outside every total (`owner-forks.md#decided-ground-rules-2026-12-01`). Example: the Lunar Festival lanterns 199855-199858 (wow-assets.md:333). The aim is the full calendar read, with P12 passing. Only if P12 truly fails does fork 11 A's labelled fallback apply: dates decoded from the client's Holidays DB2 for this build, re-checked each patch (`owner-forks.md#decided-round2-confirmed-2026-12-07`). | `C_Calendar.OpenCalendar` → `GetHolidayInfo` (forever-api.md:268); holiday names exist (wow-progression-systems.md:68) but dates are undecoded (wow-progression-systems.md:431): P12 | P12 |
| Quests | relics: Nat Pagle's 6607 gives an angler's tackle set (IDs TBD from wow-assets.md §5); Bottles and Baubles 99143 a coin-fountain piece (IDs TBD from wow-assets.md §5); Tip the Scales 97065-97067 Tidal Court plaques | `QUEST_TURNED_IN` (curator-addon.md:258); quest IDs at forever-fishing.md:59,104,113. Retroactive credit through `C_QuestLog.IsQuestFlaggedCompleted` needs client probe P22 | V event; P22 |
| Dungeon clears | the first clear by any character gives a relic set: a theme, 2 decor pieces and a visitor (K65; a water instance's set becomes a Reliquary after v1.0: depths-and-shores.md; `owner-forks.md#decided-depths-after-v1-2026-12-07`). Example: Blackfathom Deeps gives the naga priestess statue 201452 and a siren visitor | `ENCOUNTER_END` with `success == 1` behind `issecretvalue`, plain in 26 of 26 firings (instance-signals.md:9,108; [V] for ForeverAPI's probe of build 70862); P26 confirms it at 71139. The loot-a-boss fallback is dropped: it cannot credit Forever dungeons (instance-signals.md:156). Encounter IDs TBD from the DungeonEncounter DB2 (README.md:216): P26 | P26 |
| Reputation | Honored with a home city gives its decor set; Exalted gives a chamber trim (K65) | `UPDATE_FACTION` → `C_Reputation.GetFactionDataByID` (instance-signals.md:174,176; [V] for ForeverAPI's probe); P13 confirms it at 71139. The aim is the full read, with P13 passing. Only if P13 truly fails do reputation rewards wait, labelled "coming soon" (fork 11 A: `owner-forks.md#decided-round2-confirmed-2026-12-07`). Standing labels exist (wow-progression-systems.md:134) | P13 |
| Fishing camp (Rack, Hut) | catches under the buff get a +1 grade floor (tank-side only: K65) | aura IDs 1280341 / 1280342 [L] (fishing-log-addon.md:393); needs Fishing 140 / 300 (forever-fishing.md:9): P16, learned from logs | after v1.0 |

- **None of these is required.** Every chamber and companion also has a Glimmer-and-Keeper path, so a pure angler is never locked out (Curator's late-starter lesson: curator-addon.md:282).
- **Fishing stays the centre.** Keeper XP from these activities waits in the Wayfarer bank and pays out only beside catch XP, at most 1:1 (K104: keepers-path.md §3.2).

### 6.10 Social

Basis: `owner-forks.md#decided-social-2026-12-01` (sharing or visiting, derbies and leaderboards in the first full version); testing with the owner plus one guildmate (8 A) and the party board (9 D) are confirmed (`owner-forks.md#decided-round2-confirmed-2026-12-07`); the feature details, wire format and trust rules are DEFAULT.

**Gate (P8).** Nothing social is built on beliefs. Rung R3 starts only after `/aquarium commtest` (`REPO/AzerothAquarium/Capture/CommTest.lua`) has recorded real send results on GUILD, PARTY and WHISPER, plus a receive, from the owner and one guildmate. Its WHISPER goes only to the player's own name (`REPO/AzerothAquarium/Capture/CommTest.lua:4,29`), so a whisper to a guildmate, which GIFT (R5) and VISIT (R7) need, is a separate probe, P20. **Fallback if sending fails:** watch-only (receive boards, derby feeds and guildmates' HELLO) plus plain-text tokens and export strings. **If receiving fails too:** local boards and copyable brag text, and the panel says so plainly. Either fallback would ship v1.0 without visiting, derbies or two-way boards, and a failed P20 alone would ship it without visiting and gene gifts. Each departs from `owner-forks.md#decided-social-2026-12-01`. The owner chose this fallback (`owner-forks.md#decided-social-fallback-2026-12-01`).

**Features (v1.0).**
- **Guild Waters panel:** guildmates from HELLO: their shared chamber, Codex count, chamber tiers, Feat total, worn title and crest.
- **Visiting:** a read-only render of a guildmate's shared chamber, drawn by our own renderer. "View Aquarium" goes on the unit menu through `Menu.ModifyMenu` (as The Fishing Log does: fishing-log-addon.md:425).
- **Gene gifts** (DEFAULT): the sender keeps the fish; the receiver gets a one-use donor bloodline for an outcross, and its offspring are tagged "guild cross". Owned fish never leave (`owner-forks.md#decided-fish-care-2026-12-01`).
- **Derbies:** 30 or 60 min (K66), guild or party, opt-in, suggested on Sunday at the Extravaganza. Clocks run off server time, so starting one needs no handshake (fishing-log-addon.md:207).
- **Weekly boards:** a **podium** that scores only real-item facts (distinct species, fish count, real trophy items, coins), and a **records board** of rolled weights, always badged (graft 7).
- **Notable-catch feed:** opt-in, batched, mutable. A guild once dropped Curator over alerts it couldn't mute (curator-addon.md:248).
- **Sharing outside the addon:** a plain-text token the player pastes, which other users' addons render through a chat filter, because the server refuses custom hyperlinks (fishing-log-addon.md:424; P17) and addons cannot post in public chat (forever-api.md:288). An export string in the AAQ format (canonical JSON, then Base64, with an Adler-32 checksum, all pure Lua in `Core/Codec`: asap-plan.md Appendix B), built by one adapter (`Adapters/Export`) that the companion's export line shares, flags corruption but never locks anything (curator-addon.md:430).

**Wire format** (the wire track's `Core/Wire.lua` codec and `Adapters/Comm.lua`). One prefix, `AzAq`, within the 16-character limit; messages ≤ 255 bytes (K33; forever-api.md:283), longer payloads in reassembled parts. Output is printable ASCII without `|`, every message type has a strict schema in both directions, and decoding never raises. Each message carries a protocol version.

Sizes are estimates, not limits; sizes, rates and batch limits restate K67.

| Message | Route | Size (estimate, K67) | Rate (K67) | Rung · protocol version |
|---|---|---|---|---|
| HELLO: version, capability bits, Keeper level, chamber tiers, Codex count, opt-ins; Feat total, worn title, crest index (R2); Depths count (R9) | GUILD; PARTY on joining | ~40 B | at login after 10-60 s of jitter, then ≤ 1 per 10 min | R3 · 1 |
| BOARD: the player's top 5 weekly bests, each flagged real-item or rolled | GUILD; PARTY for the length of a party derby (fork 9 D: `owner-forks.md#decided-round2-confirmed-2026-12-07`) | ~200 B | at login and on change, ≤ 1 per 5 min | R3 · 1 |
| VISIT request / reply: chamber, theme, 8 decor IDs, ≤ 12 residents at ~18 B (itemID, quality, grade, sheen, temperament, trait hash, short name); Reef stage, featured feats and the Feats comparison bitfield (R7, P20); placed likeness and Reliquary page (R9) | WHISPER | 12 B / ≤ 2 × 230 B | on request; ≤ 1 per 2 min per requester | R7 · 1 |
| GIFT / ACK: species, 16-character bloodline (K16), weight, line ID, name | WHISPER; both sides opted in | ~70 / ~20 B | ≤ 1 per 2 min per partner | R5 · 1 |
| DERBY: OPEN / ENTRY batch (≤ 5 catches at ~30 B) / END hash | GUILD, PARTY or RAID | ~40 / ~160 / ~40 B | batches ≤ 1 per 10 s | R3 · 1 |
| FEED: one notable catch (Rare or better) | GUILD, opt-in | ~40 B | batched, ≤ 1 per 2 min | R3 · 1 |

There is no separate FEATS message (feats.md §9). The R9 and R11 additions bump the protocol version.

**Distributions and throttling.**
- GUILD, PARTY, RAID and WHISPER only: custom channels carry no addon messages on Forever (fishing-log-addon.md:418).
- One send budget for every route, since the limit is per prefix: 4 messages, refilling 0.8 per second (K33). That stays under the reported 10 per prefix refilling 1 per second [L] (forever-api.md:284). The Fishing Log ran 6 refilling 1.2 per second and still met "doing that too fast" errors (fishing-log-addon.md:423,435). Control messages go before data.
- Nothing is sent while an addon restriction is active (combat, encounter and others: forever-api.md:311) or inside an instance (as My Aquarium does: competitor-addons.md:355; the instance check is P18, and without it only the restrictions hold sends).
- Result codes (forever-api.md:282): 3 (throttled) re-queues with back-off; 11 (lockdown) waits for `ADDON_RESTRICTION_STATE_CHANGED`; 12 (offline) drops. `AreOutgoingAddonChatMessagesRestricted()` is not trusted (forever-api.md:286).
- Players are keyed as "First-Last" with no realm, because realm APIs return "" (fishing-log-addon.md:421-422). Whispering another player by that name is probe P20.

**Trust: tamper-evident, never tamper-proof.**
- **Seed-check.** An unmodified wild roll travels with its seed inputs; a receiver recomputes weight, grade and wild traits with the same pure-arithmetic hash. A match shows "seed-checked"; a mismatch is struck out. Rolls changed by local state (pity, skill floor, the fishing camp's grade floor, the R8 echo) and every bred fish show "self-reported".
- **Derbies run on flat water:** no skill lift, no pity, no floors. A derby weight is a pure-arithmetic hash of (the host's salt from DERBY OPEN, sender, sequence number, itemID), so every receiver recomputes it and rejects an inflated one (AL MA5, without the `bit` library). Plausibility checks borrowed from The Fishing Log: ≤ 3 catches per 3 s, a weight ceiling, catch times inside the window (K66; fishing-log-addon.md:197-204).
- **Podiums use real-item facts only**; rolled formats award a badge, never a place (CA §12). A self-reported column, such as Feat points, carries a "self-reported" badge in its header (feats.md §9).
- **Received data never changes the receiver's collection.**
- Boards are for the guild, plus a party board for the length of a party derby (fork 9 D: `owner-forks.md#decided-round2-confirmed-2026-12-07`), with no realm-wide records (fishing-log-addon.md:448). A modified client can still invent catches, and the boards say "honour system" (fishing-log-addon.md:479).

**Trial and Veteran accounts** cannot send addon messages [L] (forever-api.md:287).
- The client switches to watch-only when a real send on a route that should work (GUILD while in a guild, PARTY while grouped) fails with a code other than 3, 8, 11 or 12; a debug flag can force such a failure for R3's exit (§14). A guildless, ungrouped character simply sends nothing, which proves nothing. For one Trial or Veteran account this follows a constraint the decision itself lists (`owner-forks.md#decided-social-2026-12-01`); if every account fails this way, that is the P8 failure, and the decided fallback applies (`owner-forks.md#decided-social-fallback-2026-12-01`).
- Whether such accounts *receive* is part of P8. The tank stays fully playable solo, tokens still work, and power rewards never depend on social Feats (feats.md §7).

### 6.11 Rested bonus

Basis: `owner-forks.md#decided-away-2026-12-01` (rested bonus while away, no decay, capped, modelled on rested XP); rates DEFAULT. Spending rested hours only while fishing is decided (`owner-forks.md#decided-rested-spend-2026-12-01`).

- **Accrual (K31).** 1 rested hour per 8 h logged out, or per 4 h if the character logged out resting in an inn or city (`IsResting` at logout: curator-addon.md:269; P9). The same inn rate applies online while resting and not fishing. Cap 8 rested hours, about 1.3 days in an inn or 2.7 days elsewhere. A new install starts with 4 (graft 14).
- **Effect (K32).** While you fish with rested hours left, production is ×1.5 and the motes glow; each such hour spends 1 rested hour. Like rested XP, which is spent only while earning, a rested hour is never spent standing in town. The tank earns whether or not you fish, so that analogy does not settle the trigger; the owner decided it (`owner-forks.md#decided-rested-spend-2026-12-01`). A 2 h/day player banks 2.75 rested hours a day, so is rested for all of a normal session; a marathon player runs out and sees about a third less tank income for the rest of the day.
- **WoW's framing.** Rest turned from a penalty into a bonus in WoW's beta (wow-progression-systems.md:384), with a 150 % cap (wow-progression-systems.md:385). We copy the framing: away time only ever adds.
- **Nothing else happens offline:** no hunger, no growth, no production, no decay. The one exception is the bounded watch (`owner-forks.md#decided-screensaver-idle-2026-12-01`, which amends `owner-forks.md#decided-away-2026-12-01`; idle-progression.md). Going AFK counts as away: the tank pauses, or keeps watch if the player chose that (idle-progression.md K301).
- **The login ledger** sums it up, for example: "While you were away: +5 rested hours. Ondra's fry grows up after 2 more hours of care. Weekly orders reset Tuesday." Its one strip also carries the banked-XP clause and the Night Watch clause (keepers-path.md §5.3; idle-progression.md §5).
- **Crash safety.** SavedVariables reach disk only on logout or reload (curator-addon.md:349-355). Rolls and grants commit first, but a crash still loses catches since the last save. The ledger suggests a save after big moments; if addons can't call `ReloadUI`, a secure `/reload` button does it (curator-addon.md:353, L; P15). A crash also makes time away look longer, which the cap makes harmless.

### 6.12 Onboarding: the first 30 minutes at Fishing 1/75

Basis: `owner-forks.md#decided-tank-scope-2026-12-01`, `owner-forks.md#decided-fish-care-2026-12-01`, `owner-forks.md#decided-breeding-2026-12-01`; the beats are DEFAULT. This is the full game for a new account; its first 25-30 minutes are also the R1 owner test. On the owner's account, migrated to account schema 5 (migration 4 → 5: §9; W1 took schema 4), the test counts from the first live catch and the barrel starts full (K70). R1 already has Kinship and the 4 starting rested hours that the timings assume. The Feats line, premium food, talents, orders, companion slot 1 (Keeper 3) and the steward arrive in R2. In R1, ★★ pays its Glimmer and XP, and its decor piece (the postcard frame) waits for decor in R2. Spawning arrives in R5 (§14).

**Assumptions.** Elwynn Forest (band 1/25: forever-fishing.md:158), whose only sourced fish is Raw Brilliant Smallfish 6291 (forever-fishing.md:180, L). Fish can get away below skill 25 (forever-fishing.md:61-62, L), so plan for C ≈ 40 with C ≈ 30 as the worst case. No coins, pools or junk assumed. The owner's account reads Fishing 1/75 and Cooking 300/300 (forever-api.md:189). Skill-ups per catch are unmeasured, so no beat depends on skill.

Levels here are on K27, and Glimmer leaves out K106's level purses, as published. R1 builds K101 and those purses, so `tools/pacing.lua` will regenerate this table (consolidation D56, D57).

| Time (C ≈ 40) | What happens |
|---|---|
| 0:00 | Login. The minimap button may show a static count badge, never a pulse (ui-style.md, "What this guide amends", item 5; §5's "Reward waiting" row); the compartment entry is registered as forever-api.md:242; no window pops over the game (curator-addon.md:242). One chat line: "Cooking 300 found: 4 Feats earned before install; your first premium food is ready". The tank starts with 4 rested hours (K31) |
| 0:01 | First cast, seen on `UNIT_SPELLCAST_SENT` (forever-api.md:300). The Rain Barrel opens in compact mode if the player allowed it |
| 0:02 | **Catch 1.** It commits, then splashes in. "New species: +50 Glimmer (K12). Elwynn page ★ Charted" (Elwynn lists one species). **Keeper 2.** The card shows grade, weight, the quality sum, temperament and Hardy or Delicate |
| 0:03-0:06 | Catches 2-4 fill the barrel (4/4: K26). Each catch pulses Kinship and the fish shed faster. Motes fall; a click in flight pays ×1.5 (K37), and Sweep takes the rest |
| ~0:05-0:09 | A Hefty or better (30 % per catch: K13) earns **page ★★** and the page's one decor piece, a postcard frame (ID TBD from wow-assets.md §5; decor: R2). **Keeper 3**: companion slot 1 opens (R2) |
| 0:08 onward | The barrel is full. The Keep rule restocks ordinary catches, and the trip summary ticks every 10 (K48). No prompts |
| ≤ 0:18 | **First sheen** (new-account pity by catch 12: K15): a Gleam smallfish with a sparkle: a row-18 toast if it is Rare or better, otherwise its trip-summary line (§6.1; ui-style.md row 18). It goes to the Reserve and its card offers "Swap in?" |
| ~0:20 | **First upgrade:** Rain Barrel → Banded Cask, 6 slots and Nursery slot 1, for 300 Glimmer (K26, K23; C = 30: 0:22; C = 80: 0:14; C = 120: 0:11) |
| ~0:22 | The first fish turns **peckish**: it slows, its colour drains, and one reminder line appears. Feed all is free and pays XP |
| ~0:25 | Two Content adults **court**, with a glint between them. The tooltip: "You have a Nursery slot: spawn to start a bloodline". Spawning is free and takes 2 played hours (K18) |
| 0:30 | Where things stand: about 20 catches, 6 residents, Keeper 4, about 100 Glimmer banked, Elwynn at ★★, one sheen, a spawn possible (to be regenerated: consolidation D56) |
| ~0:34 / ~0:51 | Keeper 5 opens talents and orders; the turtle steward (300 Glimmer: K59) takes over basic feeding (to be regenerated: consolidation D56) |

**What day one does not show yet:** roe hatch 2 played hours after spawning (K18), and fry grow up over 6 hours of care (K19; `owner-forks.md#decided-played-hour-breeding-2026-12-07`). A spawn started at about 0:30 gives a juvenile at about 4½ played hours and an adult at about 8½: days 3 and 5 at 2 h a day [I].

## 7. The hybrid look and its gate

Basis: `owner-forks.md#decided-fish-look-2026-12-01` (3D creature models plus exact item icons, conditional on an in-game performance check); `brief.md#decided-brief-2026-12-01` (WoW assets); channel rules DEFAULT; the fallback order is decided (`owner-forks.md#decided-look-fallback-2026-12-01`).

**Facts that shape it.** Forever has 8 fish-shaped models, 4 of them small-fish bodies, and no eel, squid or jellyfish creature (README.md:139; wow-assets.md:53). `ModelSceneActor` has no tint method, only desaturation, alpha, scale, spell kits and gradient masks (README.md:140). Cost per model and actor alpha are unmeasured (forever-api.md:213). Curator draws creatures with `SetModelByCreatureDisplayID` in Forever (README.md:136), which is code evidence, not client-verified for us.

**Renderer.** One `ModelScene` for the chamber on view, with actors from `CreateActorPool`; clicks and labels go through `Project3DPointTo2D` (forever-api.md:217-218). Positions update at ≤ 30 Hz (K47) and models clear on hide. Behind a **renderer interface** (graft 10): `IconRenderer` is today's mirrored-icon sprites (`REPO/AzerothAquarium/UI/TankWindow.lua`), and `ModelRenderer` is the renderer track's `UI/Renderer3D.lua`. Bench and tint results can change channels without touching the sim. The exact item icon (`C_Item.GetItemIconByID`: wow-assets.md:190) stays on cards, labels, toasts, the Codex and the Trophy Wall.

**Body map** (must-answer 3). Displays are from wow-assets.md:494-527: "A" means Curator draws it; "P4" means DB2 only and probed by `/aquarium models`. ItemIDs are from the catch catalogue (forever-fishing.md:178-207; Whimsyfin at forever-fishing.md:12; tournament fish at forever-fishing.md:101-105; Speckled Tastyfish 19807 at forever-fishing.md:92,304). Base scales are our own: provisional per-species rows in `Data/Visuals.lua`, multiplied by the grade scale in K68.

| Body (display) | Species (itemID, base scale) | Grade |
|---|---|---|
| Fish.m2 (4878) | Brilliant Smallfish 6291 (.7), Slitherskin Mackerel 6303 (.8), Sagefish 21071 (.8), Greater Sagefish 21153 (1.0), Mithril Head Trout 8365 (1.1), Rainbow Fin Albacore 6361 (1.1), Sunscale Salmon 13760 (1.2), Whitescale Salmon 13889 (1.3), Speckled Tastyfish 19807 (.9) | A |
| Frenzy blue (245) | Loch Frenzy 6317, Rockscale Cod 6362, Nightfin Snapper 13759, Glossy Mightfish 13754 (1.4), Blue Striped Racer 19803 | A |
| Frenzy yellow (7449) | Longjaw Mud Snapper 6289, Bristle Whisker Catfish 6308, Spotted Yellowtail 4603, Summer Bass 13756 | A |
| Frenzy red (15234) | Redgill 13758, Firefin Snapper 6359 | A |
| Piranha (143514) | Deviate Fish 6522, Oily Blackmouth 6358, Plated Armorfish 13890 (1.3) | P4 |
| Lionfish (149177) | Whimsyfin 251524, Keefer's Angelfish 19805, Dezian Queenfish 19806 | P4 |
| Mana ray (130113) at .35 | Spinefin Halibut 8959 (the flatfish stand-in) | A |
| Sea snake (142288) | Stonescale Eel 13422, Lightning Eel 13757 (the eel stand-in: wow-assets.md:53) | P4 |
| Shark brown (12193), scaled small | Large Raw Mightfish 13893 | A; the look needs P4 |
| Crab vermilion (1938) | Darkclaw Lobster 13888 (walks the floor) | A |
| Item icon only | Raw Winter Squid 13755 (icon 133899: wow-assets.md:151); any unknown fish, with a stable look hashed from its name (competitor-addons.md:285) | — |

**One meaning per channel**, so a grey fish always means one thing.

| Channel | Meaning | Evidence |
|---|---|---|
| Display and skin | species body (fixed) | forever-api.md:200 |
| `SetScale` | size: species base × grade (Runt .85 … Colossal 1.35; Lunker 1.5; Legend 1.5: K68, K40) | forever-api.md:201 |
| `SetDesaturation` | mood only: Content 0, Peckish .4, Sulking .85 (K50) | README.md:140; effect needs P3 |
| `SetAlpha` | translucency only: Ghost .55, Opaline .8 (K68) | needs client probe P3 (forever-api.md:213) |
| `SetSpellVisualKit`, or a sparkle actor that follows the fish (166027) | shine only: Gleam, Opaline, a matched mythic mark | kit IDs need P5 (wow-assets.md:72); 166027 is DB2 (wow-assets.md:388) |
| `SetAnimation` speed and motion style | temperament (Flighty 1.3, Placid .8: K68) and species habit (`REPO/AzerothAquarium/Sim/Motion.lua:12-19`) | forever-api.md:201 |
| 2D badge: the item icon in a `WhiteIconFrame` ring tinted by quality | quality and identity, pinned with `Project3DPointTo2D` | wow-assets.md:278; forever-api.md:202 |
| Scene light and fog | chamber biome plus server day or night (no per-actor tint) | scene methods and `IsDayTime` (forever-api.md:202,266); their effect on actors is inferred (README.md:140): P3 |

**The gate (K34).** Today's `/aquarium bench` draws one body (display 245) at 5 / 15 / 30 actors, with a separate tint panel (`REPO/AzerothAquarium/Capture/Bench.lua`; `REPO/AzerothAquarium/Data/ModelCandidates.lua`). Before R4 builds on 3D it gains a mixed-body run with companions, a visitor, sparkles and fileID decor, because every 3D actor shares one budget, and a scene light and fog stage on actors, because today's tint panel lights and fogs `PlayerModel`s only (`REPO/AzerothAquarium/Capture/Bench.lua:106-113`). FPS against the bench baseline binds, because `C_AddOnProfiler` time likely measures script time, not draw time (an inference from judge-feasibility finding 1; needs client probe P3). `/aquarium models` confirms each P4 display loads.

**If the gate fails**, in order:
1. **Focus 3D:** actors only for the newest catch, Epic and better, Legends and the hovered fish, up to the largest count that passed (K34); icon sprites for the rest.
2. **Icon tank:** every channel maps to a 2D equivalent (sprite size, `SetDesaturated`, alpha, a `star4` glint: forever-api.md:232; wow-assets.md:213), and the 3D model appears only on the resident card ("See in 3D", Curator's on-request pattern: curator-addon.md:301).

The owner chose this order (`owner-forks.md#decided-look-fallback-2026-12-01`). Focus 3D keeps the **showcase fish** in 3D: the newest catch, Epic and better, Legends and the hovered fish. This is the one definition of "showcase fish".

## 8. UI screens

Basis: DEFAULT. Look and behaviour follow ui-style.md, which binds (`brief.md#decided-blizzlike-ui-2026-12-01`; round 3's amendments: `owner-forks.md#decided-ui-style-amendments-2026-12-07`) and wins over this table. Every popup waits out combat and game dialogs (curator-addon.md:242). Options use the vertical layout (`Settings.RegisterVerticalLayoutCategory`: ui-style.md row 27); the legacy options call is absent (README.md:152). The compartment button opens the tank (forever-api.md:242). Files stay small to avoid Lua 5.1's 200-local limit (competitor-addons.md:146).

| Screen | Purpose | Rung |
|---|---|---|
| Tank window | the chamber on view: motes, Feed all, Sweep, chamber tabs, companion bar, meters for capacity and rested hours (Tide's Favor shows on hover); a Buy button for the next Brookwater frame; compact mode; Escape closes it. Grows out of `UI/TankWindow.lua` | R1 |
| Catch toast and trip summary | commit first; reveals sized by quality; "Swap in?" on the card; the running summary | R1 |
| Resident card | item icon, name, grade, weight, the quality sum, traits (revealed or hidden), production per hour, mood, parents, origin; "See in 3D"; move, pair, release | R1 (3D in R4) |
| Codex | world → band → page; silhouettes and caught icons; stars; Legend trail (its guarantee on hover); "next missing"; rumours | R1 v0, R2; the Legend trail and rumours R7 |
| Collections | Finds and decor inventory, Coin Hoard, Trophy Wall, Visitors' Log, Postcards, Seasons | R2; the Visitors' Log R6; Postcards R7 |
| Keeper | the Keeper's Path window: Path, Orders, Feats and Talents tabs (keepers-path.md §5.4; feats.md §8) | R1-R2 |
| Spawning grounds | pair picker with Punnett odds for revealed traits, clutch picker, Nursery, breeding pity | R5 |
| Bloodlines | pedigree, lines, (R8) Paragons | R5 |
| Supply and stall | upgrades, companions, food, decor, study; the stall rotates by server date with the Stallholder talent (owner-forks.md V12) and never sells fish | R2, R6 |
| Arrange | decor placement against the Comfort budget | R6 |
| Guild Waters | guildmates, visits, gene gifts, derby board and live scoreboard, weekly boards, feed toggles, watch-only notice | R3, R5, R7 |
| Login ledger | rested gained, what is growing, what reset, with the banked-XP and Night Watch clauses | R2 |
| Options | render mode and cap, verbosity, sounds, popups, Keep rule, social opt-ins, the AFK choice ("When AFK": Pause the tank or Keep watch; from W1: idle-progression.md K301), debug time controls (dev builds; R1) and a forced send failure (dev builds; R3) | W1 (the category, When AFK and Sounds); R1 (the rest) |

## 9. Data model and SavedVariables schema

Basis: `owner-forks.md#decided-tank-scope-2026-12-01` (account-wide state); `REPO/AGENTS.md` (versioned from day one; every change ships a migration and a test); layout DEFAULT.

**Runtime versus curated.**

| Data | Read at runtime | Curated in `Data/` (pure, each row cites its source) |
|---|---|---|
| Catch: itemID, count, name, icon, class | loot slots and `C_Item` (forever-api.md:7) | `Data/Catalog.lua` (generated; the catch track) |
| Species: tier, water, flags, body, scale, swim style, weight range | — | forever-fishing.md §4 and §7 (L); wow-assets.md §3 (DB2 / A); weight ranges are our own |
| Zone pages | uiMapID from `C_Map` (forever-api.md:270) | species lists per zone (L) with source tags, corrected from observed catches |
| Time | `GetGameTime`, `IsDayTime`, `GetServerTime`, reset timers (forever-api.md:266-267) | night, day and season rules (forever-fishing.md:355-363) |
| Skills, resting, quests, encounters, calendar | the §6.9 signals | quest IDs (forever-fishing.md); encounter IDs TBD from the DungeonEncounter DB2; holiday dates TBD from the Holidays DB2 |
| Art and sound | `C_Item.GetItemIconByID`; `ITEM_QUALITY_COLORS` | displays, fileIDs, atlases, sound kits (wow-assets.md) |
| Traits, costs, odds | — | `Data/Genes.lua`, `Data/Constants.lua` (the K-table) |

**SavedVariables: the full shape. W1 writes account schema 4 (`settings.afk`, `settings.sound`, `export.seq`, `capture.afk`), R1 writes account schema 5, and each other part arrives with its rung's bump (consolidation.md §4.3)** (a sketch; integers only, since floats are written to 16 digits: curator-addon.md:349).

```lua
AzerothAquariumDB = {                 -- account-wide (owner-forks.md#decided-tank-scope-2026-12-01)
  schema = 5,
  capture = { ... },                  -- schema 1's evidence store, kept as is
  seed = 0,                           -- local seed for unshared rolls (visitors, stall); catch rolls hash shared facts
  clock = { played = 0, serverDay = 0, lastLogout = 0 },        -- seconds / day numbers
  wallet = { glimmer = 0 },
  keeper = { xp = 0, level = 1, talents = { [talentId] = rank }, respecFeeAt = 0,
    bank = 0, offers = {}, title = nil },  -- xp, level: R1; the rest: R2 (keepers-path.md §5.4)
  pity = { [counterId] = n },         -- every guarantee, namespaced (depths, watch); shown on hover
  rested = { centiHours = 400 },      -- 4.00 rested hours for a new install
  aquarium = {
    nextId = 1,
    chambers = { [chamberId] = { level = 1, theme = themeId, decor = { { id, x, y, layer } } } },
    residents = { [id] = { item = itemID, at = "brook" | "reserve" | "nursery",
      w = hundredthsOfLb, grade = 0, q = 0, traits = "16 base64 chars", stage = 3,
      careSec = 0, fedUntil = playedSeconds, name = nil, p1 = nil, p2 = nil,
      origin = { map = uiMapID, ts = serverTime, n = catchNo }, flags = 0 } },
    nursery = { slots = 0, roe = { ... } }, reserve = { slots = 10 },
    companions = { owned = { [companionId] = true }, slotted = { companionId } },
  },
  codex = { species = { [itemID] = { n = 0, best = { w, grade, q }, sheens = 0, first = { map, ts } } },
            pages = { [pageId] = { stars = 0, legend = residentId } },  -- Data/Pages; Depths pages are "i" .. instanceID
            finds = {}, coins = {}, trophies = {}, visitors = {}, postcards = {} },
  orders = { weekly = { ... }, daily = { ... }, banked = 0 },
  logs = { pedigree = {}, restock = {}, unknownIDs = {}, catchLog = {} },   -- capped (K44)
  social = { optIn = {}, cache = { ["First-Last"] = { hello = ..., board = ..., ts = 0 } } },  -- cap 200
  settings = { verbosity = 1, keep = { mode = "rule" }, afk = "pause", sound = true },  -- the render mode is per character (ui.renderMode); afk ("pause" or "watch": idle K301) and sound arrive with W1's bump (account 4)
  export = { seq = 0 },               -- W1: the AAQ export line's sequence (asap-plan.md Appendix B)
}
AzerothAquariumCharDB = {             -- per character: only what is truly per character
  schema = 3, ui = { tank = { w, h, x, y } },  -- written by the first rung that saves these fields; character schema 2 is the shipped render settings
  skills = { fishing = { rank, max }, cooking = { rank, max } }, lastZone = uiMapID,
  loggedOutResting = false,
}
```

**Version streams:** account (4 at W1, 5 at R1, then one bump per rung in build order: consolidation.md §4.3); character (3); the export line `AzerothAquariumExport` (AAQ 1 from W1: asap-plan.md Appendix B; AAQ 2 adds idle's watch block at R10: consolidation.md §4.3); the companion-owned watch log (v 1: idle-progression.md); `feats.v` (feats.md §10).

**Migration 4 → 5** (`SavedData.accountMigrations[5]`). Account schema 2 (the probe's windows and errors) has shipped, schema 3 holds the capture probe's verdict fields (shipped: f4f77b0), and schema 4 (W1) holds `settings`, `export.seq` and `capture.afk`. It creates the new tables, keeps `capture`, and seeds the Codex from fishing catches already in `capture.catches` (counts and firsts only; the first 4 become residents, filling the Rain Barrel: K26). Seeded catches are history only (K70): they pay nothing and leave the onboarding counters untouched, so §6.12's catch-1 beat, the new-account sheen and R1's exit count from the first live catch. A save written by a newer schema still opens read-only (`REPO/AzerothAquarium/Main.lua:31-32`). Each later bump adds `migrations[N]` and a test.

**Size budget.** At most 123 fish (48 on display: K26; 70 in the Reserve: K24 plus the Reserve Keeper talent; 5 in the Nursery: K23 plus Nursery Wing: keepers-path.md §4.2), plus at most one pending clutch per Nursery slot (up to 9 roe each); the Shore adds up to 6 tide-pool fish after v1.0 (depths-and-shores K88). At about 160 bytes each as Lua tables, counting each roe as a fish, an upper bound: (123 + 45) × 160 B ≈ 27 KB in v1.0, and (129 + 45) × 160 B ≈ 28 KB with the Shore [I]; every log is capped (K44), as Curator caps every log (curator-addon.md:356) and The Fishing Log caps its tables (fishing-log-addon.md:431).

## 10. Module map

Basis: `REPO/AGENTS.md` (the sim core never calls the WoW API; clock, RNG and events are injected) and the TOC's load order, Core → Sim → Data → Adapters → Capture → UI → Main (`REPO/AzerothAquarium/AzerothAquarium.toc`). Lint keeps Core, Sim and Data pure (`REPO/.luacheckrc`). The five running tracks keep their file names, and this GDD defines only what they plug into.

| Layer | Exists today (keep) | Being built by a track (keep the name) | New in this design |
|---|---|---|---|
| `Core/` (pure) | Init (module registry), Util, EventBus, SavedData (→ account schema 5), Capture | `Wire.lua`: codec, schemas, registry, parts (wire track) | `Hash` (seeded streams in pure arithmetic, no `bit`), `Codec` (W1: AAQ's canonical JSON, Base64 and Adler-32; later bloodline ↔ base64 and tokens; pure), `Clock` (played time, server days), `Log` (capped logs) |
| `Sim/` (pure) | `Motion.lua` (styles now chosen by temperament); `Tank.lua` → replaced by `Aquarium`/`Chamber` (no eviction) | `Rolls.lua` (rolls track: grade, weight, sheen, temperament, wild traits); `Classify.lua` (catch track); `Genetics.lua` (genetics track: the generic engine) | `Away` (W1: K301's idle state), `Resident`, `KeepRule`, `Care`, `Production`, `Rested`, `Pity`, `Breeding`, `Codex`, `Keeper`, `Feats`, `Orders`, `Companions`, `Visitors`, `Habitat`, `Events`, `SocialModel` (validate, seed-check, plausibility) |
| `Data/` (pure) | `ModelCandidates.lua`, `FishingSpells.lua` | `Catalog.lua` (catch track, generated); `Visuals.lua` (renderer track: the body map in §7) | `Species`, `Pages`, `Genes` (definitions for the engine), `Chambers`, `Constants` (the K-table), `Foods`, `Companions`, `Visitors` (the one table: K30), `Decor`, `Themes`, `Feats`, `Quests`, `Encounters` (TBD), `Holidays` (TBD), `Sounds` |
| `Adapters/` (WoW glue) | `WoWEnv.lua` | `Catch.lua` (catch track: `CATCH_CONFIRMED` / `CATCH_UNCONFIRMED`); `Comm.lua` (wire track: send budget, restrictions, result codes) | `Ticker` (1 Hz: K47; pauses on restrictions, in instances (P18) and while idle (K301)), `Skills`, `World` (zone, resting, time, calendar), `Credit` (quests, encounters, reputation and titles: credit from before install, feats.md K204), `Export` (W1: the export line; R3: export strings), `Chat` (token filter), `Away` (W1: the AFK flag, presence and evidence) |
| `Capture/` | `Probe.lua` (its catch records already carry time, zone and uiMapID, so P2 can be read from them today), `Bench.lua`, `CommTest.lua` | — | mixed-body bench stage; unknown-ID logger; a running catches-per-hour log (P2 in every build) |
| `UI/` | `TankWindow.lua` (becomes the frame plus `IconRenderer`) | `Renderer3D.lua` (renderer track: `ModelRenderer`) | ResidentCard, CatchToast, TripSummary, Codex, Collections, Keeper, Spawning, Bloodlines, Supply, Arrange, GuildWaters, Ledger, Options (W1) |
| `tools/` | gen, capture report | `gen_catalog.py` (catch track) | `pacing.lua`: drives the real Sim modules headless on an injected clock at C = 30/40/80/120 and regenerates §6.4 and the addenda's pacing tables (consolidation D57) |
| `Main.lua` | bootstrap, module hooks, slash commands | — | wires `CATCH_CONFIRMED` → KeepRule → Aquarium; adds `/aquarium fast` and `/aquarium day` (R1) and a forced send failure (R3) behind a debug flag (judge-feasibility finding 4) |

**Event flow:** `Adapters/Catch` → bus `CATCH_CONFIRMED` → `Sim/Classify` → `Sim/Rolls` (with `Data/Genes` through `Sim/Genetics`) → `Sim/KeepRule` → `Sim/Aquarium` and `Sim/Codex` → `UI` toasts. `Adapters/Ticker` → `Sim/Care`, `Sim/Production`, `Sim/Rested` each second. `Adapters/Comm` ↔ `Core/Wire` ↔ `Sim/SocialModel`.

## 11. Client gates and probes

Each probe names the command or capture that answers it, or the doc that holds its method, and the rung that waits on it. Commands marked † exist today (`REPO/STATE.md`; `REPO/README.md`). The aim is that P11, P12 and P13 pass, so that inns, holidays and reputation ship in full; their labelled fallbacks (forks 3 G and 11 A) ship only where one truly fails (`owner-forks.md#decided-round2-confirmed-2026-12-07`).

| # | Probe | How | Needed by |
|---|---|---|---|
| P1 | A fishing loot window: `LOOT_READY` count, `IsFishingLoot` timing, slot order and auto-loot on and off (README.md:225), the `CHAT_MSG_LOOT` receipt (README.md:111), and a Luremaster stack (fishing-log-addon.md:381) | capture probe † during a 10+ min fishing session | R1 working |
| P2 | Catches per hour at the owner's skill, by zone | today: the capture probe's catch records, each with a timestamp, zone and uiMapID (`REPO/AzerothAquarium/Capture/Probe.lua:239-242`); from R1, the catch log in every build | R1 tuning, then every retune |
| P3 | Render cost: mixed bodies plus decor at N actors, FPS against baseline, ModelScene clipping; actor `SetAlpha`, `SetDesaturation`, `SetScale` (forever-api.md:212-213,219); whether scene light and fog change how actors look (README.md:140; today's tint panel lights and fogs `PlayerModel`s only: `REPO/AzerothAquarium/Capture/Bench.lua:106-113`) | `/aquarium bench` †, extended with a mixed-body stage and a scene light and fog stage | R4 |
| P4 | DB2-only displays 143514, 149177, 142288, 15369, 129945 (wow-assets.md:570); and whether the shark 12193 (A: wow-assets.md:510) still reads as a fish scaled to small-fish size (needs client probe P4, this row) | `/aquarium models <ids>` † | R4 |
| P5 | `SetSpellVisualKit` kits for a sparkle; fallback, a sparkle actor using 166027 (one run with P25, from one kit list: consolidation.md §4.2) | bench tint panel † plus a kit list | R4 |
| P6 | Decor and effect fileIDs through `SetModelByFileID` (wow-assets.md:572) | a models-style fileID test | R6 |
| P7 | Texture and atlas art (wow-assets.md:573): loading-screen and other backdrops through `SetTexture`, cycling `ocean_h`, the "Marine" nine-slice, the Feat trim's wood border 130672 (wow-assets.md:205) and the "Chart" cover's delve atlas (wow-assets.md:256); and Listed art from boss-and-shore-assets.md:329-336,349: icons used as crest emblems, Encounter Journal portraits and the village card. Used by ui-style.md (§4's backdrop art, animated water and chamber trim; §9's probe 3), feats.md point milestones 11 and 18 and §5, and depths-and-shores.md §2.3, §2.4, §3.7 and §3.8 | texture test panel | R6 |
| P8 | `SendAddonMessage` on GUILD, PARTY and WHISPER: result codes and the receive path (its WHISPER goes to the player's own name only: `REPO/AzerothAquarium/Capture/CommTest.lua:4,29`); Trial and Veteran behaviour (README.md:220) | `/aquarium commtest` † by the owner and one guildmate | R3 |
| P9 | `IsResting` at logout, `PLAYER_UPDATE_RESTING`, whether the logout time survives | capture | R2 |
| P10 | Cooking read through `GetProfessions`; Forever's "You create" loot line | capture | R2 |
| P11 | How to recognise an innkeeper at `GOSSIP_SHOW` | capture at an inn | R7 |
| P12 | `C_Calendar` holidays and the Extravaganza; holiday dates (README.md:217) | capture on a Sunday and on a holiday | R7 |
| P13 | Confirm at 71139 the reputation read, `UPDATE_FACTION` → `C_Reputation.GetFactionDataByID` (instance-signals.md:174,176); the encounter half is P26 (depths-and-shores.md) | capture after a dungeon | R7 |
| P14 | Get-away detection (`ERR_FISH_ESCAPED`: forever-fishing.md:70; fishing-log-addon.md:382) | capture below skill 25 | R2 (split from P16) |
| P15 | `ReloadUI` from addon code versus a secure `/reload` button (README.md:233) | `/aquarium reloadtest` † | R2 |
| P16 | Rack and Hut aura IDs and what they yield; needs Fishing 140 / 300 (forever-fishing.md:9) | learned from catch logs | after v1.0 |
| P17 | A pasted plain-text token turned into a link by a receiver's chat filter (fishing-log-addon.md:424) | two clients | R3 |
| P18 | How the addon tells it is in an instance, for the ticker's pause and for holding sends (`IsInInstance` is in the client dump: `REPO/tools/forever_globals.lua:24034`). Research found detection solved for 70862 (instance-signals.md:7); this is the 71139 recheck. It also reads map 369 on the Deeprun Tram (feats.md AZ12). | the R1 build's capture, entering and leaving any instance | R1 (the pause; if no signal works, only addon restrictions pause the tank: §6.3); R3 reuses it |
| P19 | Retired: ui-style.md bans the pulse ("What this guide amends", item 5). The number is never reused. | — | — |
| P20 | An addon whisper to another player as "First-Last", with the plain-name retry (fishing-log-addon.md:421) | a commtest extension (built in R3) that whispers a named guildmate, run by the owner and that guildmate | R5 (GIFT), R7 (VISIT) |
| P21 | Ambience kits 1114 and 131153 and music kit 363078 through `PlaySound`: `willPlay`, looping, channel (wow-assets.md:443,574) | a sound test panel (built in R6) | R6 |
| P22 | Whether `C_QuestLog.IsQuestFlaggedCompleted` (in the client dump: `REPO/tools/forever_globals.lua:7303`) reads quests turned in before install, for retroactive credit | capture at login on a character with a known turned-in quest | R7 (retroactive credit only; a live turn-in needs no probe) |
| P23 | Display scale: does `SetModelByCreatureDisplayID` apply a display's scale? | depths-and-shores.md §7.2 | R9 |
| P24 | Animations: which animations do the likeness, livery and Shore displays have, and do they play in a ModelScene? | depths-and-shores.md §7.2 | R9, R11-R12 |
| P25 | Kits: spell visual kits on a carrier model (one run with P5) | depths-and-shores.md §7.2 | R9 |
| P26 | The one dungeon run: the `ENCOUNTER_*` arguments and their secrecy, which Blackfathom ID set fires, loot and fishing inside | depths-and-shores.md §7.2 | R7 (the clear signal for relic sets), R9 |
| P27 | Login reads of Legacy criteria and statistics, for earlier clears | depths-and-shores.md §7.2 | R7 (credit for earlier clears), R9 |
| P28 | An open-world rare: `UnitCreatureID` on target or mouseover, and which event fires | depths-and-shores.md §7.2 | R9 |
| P29 | A title read: `IsTitleKnown` for one title only, for feats.md FS1's credit; the pet journal is not read | depths-and-shores.md §7.2 | R2 |
| P30 | A raid's `ENCOUNTER_END` payload and secrecy; it also covers keepers-path.md's raid-boss row | depths-and-shores.md §7.2 | R9 |
| P31 | A Shore stage on the mixed-body bench, and the Shore's textures | depths-and-shores.md §7.2 | R11 |
| P32 | Boss displays in `/aquarium models` †, with the owner's report of which is the live Primeval Elemental | depths-and-shores.md §7.2 | R9 |
| P33 | AFK flag: do `UnitIsAFK("player")` and `PLAYER_FLAGS_CHANGED` fire on auto-AFK and `/afk`, and clear on movement, chat and a Fishing cast? Is the read secret, and does `IsChatAFK()` agree? (idle-progression.md §4.4) | a capture-probe hook | W1 (R1 reuses it) |
| P34 | AFK logout: does Forever log out an AFK character in an inn, a city and the open, and when? | stand AFK and time it | W1 records it; W2 sizes the bell (K303) |
| P35 | Watch view: can the tank fill the screen over the world while AFK, without the keyboard, open from the AFK flag with no click, and stay below Blizzard's dialogs? | the W1 build | W1 |
| P36 | Export round trip: does the AAQ 1 line written at logout decode on the PC? W1's in-client self-test checks the encoder first | one logout with the W1 build; `node companion/src/cli/read-export.js` on the pulled file | DC1 |
| P37 | Watch log: does `AzerothAquarium_Watch/WatchLog.lua` load after a restart, and after an edit and `/reload`? | one client restart, then an edited copy and `/reload` (companion-data-channel.md:321) | R10 (the screensaver door) |
| P38 | Second-screen span: Windowed span, WorldFrame re-anchor in and out of combat, FPS A/B/C, combat clicks, relog (desktop-companion.md §5) | the span probe evening | the span probe |
| P39 | `CreateWindow`: does `/etrace` open its own OS window? (desktop-companion.md §2.1) | `/etrace` on the span probe evening | the span probe |
| P40 | Templates: does every template in ui-style.md §2 exist? | ui-style.md §9, probe 1 | per ui-style.md §8 |
| P41 | Atlases: does every atlas on ui-style's check list resolve? | ui-style.md §9, probe 2 | per ui-style.md §8 |
| P42 | Files: do the listed icon and art fileIDs resolve? | ui-style.md §9, probe 3 | per ui-style.md §8 |
| P43 | Sounds: does every listed sound kit play? | ui-style.md §9, probe 4 | per ui-style.md §8 |
| P44 | Combat: do close, Escape and a tab switch work in combat? | ui-style.md §9, probe 5 | per ui-style.md §8 |
| P45 | Tooltip bar: does the pity bar draw in our own tooltip without taint? | ui-style.md §9, probe 6 | per ui-style.md §8 |
| P46 | Blizzard helpers: do popups and help tips from addon code leave no taint? | ui-style.md §9, probe 7 | per ui-style.md §8 |
| P47 | Settings: does our category show, and open from a click in and out of combat? | ui-style.md §9, probe 8 | per ui-style.md §8 |
| P48 | Minimap and compartment: do the button and the compartment entry work? | ui-style.md §9, probe 9 | per ui-style.md §8 |
| P49 | Scene layering: do the window's shadow and border draw above the 3D scene? | ui-style.md §9, probe 10 | per ui-style.md §8 |
| P50 | Scale and colour-blind mode: does text stay legible at both test scales, with the glyphs shown? | ui-style.md §9, probe 11 | per ui-style.md §8 |
| P51 | Bronze: do screenshots confirm Forever's bronze look? | ui-style.md §9, probe 12 | per ui-style.md §8 |

The owner's next session (`REPO/STATE.md:32-33`, "Next client session") already covers P1, P3 as far as today's single-body bench and tint panel reach, P4, P8 (if in a guild or party) and P15. Its 10+ minutes of fishing also yield a first P2, read from the catch records' timestamps and zones.

## 12. Must-answer list (1-10)

The ten items every pitch answered, answered here for the synthesis. All answers are DEFAULT (unconfirmed) except where an anchor is cited.

1. **Where do surplus offspring go?** Roe are not owned until hatched. Unhatched roe are restocked into the restock log for a token reward. A grown fry waits in the Nursery until a display or Reserve slot frees, and a waiting fry blocks spawning, so breeding is blocked, never lossy. Owned fish leave the display only by moving to the Reserve or by a confirmed Release with a 24 h undo (K60); a gift sends genes, never the fish. Nothing is evicted (`owner-forks.md#decided-fish-care-2026-12-01`; §6.5). Where ownership starts (the Keep rule, hatching) and the release undo are this design's reading of "nothing owned is ever lost", and the owner confirmed them (`owner-forks.md#decided-keep-rule-2026-12-01`).
2. **How is rarity assigned when nearly all loot is Common?** By the tank, in visible layers: a seeded weight grade, Lunker, sheen, a matched mythic mark and Hardy are summed into a quality score shown on the card (K14), while the curated species tier sets base production (K6). Pity is visible and covers only tank-side rolls, including breeding (K15, K22; `owner-forks.md#decided-ground-rules-2026-12-01`). Legends, Lunkers and bred mythic pairs are the roads to the top (§6.2).
3. **How do about 30 species map onto the few fish bodies?** Ten displays on eight bodies (4878, three Frenzy skins, piranha, lionfish, mana ray, sea snake, shark, crab) carry 31 species, distinguished by scale, motion and the name plate. Every actor channel carries one meaning. Winter Squid and unknown fish use the item icon. The hybrid look is gated on P3-P5, with Focus 3D and then the icon tank as fallbacks, in the order the owner chose (§7; `owner-forks.md#decided-fish-look-2026-12-01`, `owner-forks.md#decided-look-fallback-2026-12-01`).
4. **The first 30 minutes at Fishing 1/75 in a starter zone.** Page ★ and Keeper 2 on catch 1; ★★ within minutes; a sheen by catch 12 (K15); the first upgrade at about 20 min (22 at C = 30); the first feed at about 22 min; courting at 25; no per-fish prompts (§6.12).
5. **Social: what crosses the wire, and how?** HELLO, BOARD, VISIT, GIFT, DERBY and FEED under the prefix `AzAq`. They go on GUILD, PARTY, RAID and WHISPER only, in messages ≤ 255 bytes, with a client send budget of 4 messages refilling 0.8 per second (K33), never during restrictions, with result codes handled and names without realms. Rolls are seed-checked, podiums use real-item facts, and Trial and Veteran accounts get watch-only. Gated on P8, with VISIT and GIFT also on P20 (a whisper to another player); the fallback if either fails is the decided one (§6.10; `owner-forks.md#decided-social-fallback-2026-12-01`).
6. **First playable milestone, and the ladder after it.** R1 "Living Barrel" on today's skeleton, testable at Fishing 1 in one 25-30 min session (K69), then R2-R7 to v1.0 with social at R3. Each rung is client-loadable and has a client-verified exit (§14).
7. **The economy as a function of C.** `G(C, t) = C·(3 + b + r) + production·R·Kin + one-offs`, tabulated at C = 40 / 80 / 120 (§6.4). Catches pay for the first hours; the tank earns 84-97 % of income from hour 30, so the finish line moves only from 122 h to 92 h as C triples.
8. **Non-fishing activities.** Cooking (two-key pantry, free servings, picky eaters), inns (rested ×2: K31; rumours: K64), exploring (postcards and themes), holidays (cosmetic, yearly) and the weekly Extravaganza (a derby slot, Trophy Wall plaques, a Tidal Court key), quests, dungeons and reputation (relic sets), each with its client signal or probe. None is required, and adjacent XP waits in the Wayfarer bank (K104: keepers-path.md; §6.9; `owner-forks.md#decided-beyond-fishing-2026-12-01`). The pantry's rank key is decided (`owner-forks.md#decided-food-pantry-2026-12-01`), and so are postcards only for zones with water and the labelled fallbacks, which ship only where P11, P12 or P13 truly fails (`owner-forks.md#decided-round2-confirmed-2026-12-07`).
9. **How does it stay distinct from My Aquarium and the other rivals?** (`owner-forks.md#decided-ground-rules-2026-12-01`: fork 2 A confirmed this list)

| Rival mechanic | Azeroth Aquarium |
|---|---|
| My Aquarium: catches wait in a 12-slot bucket and the oldest is freed (competitor-addons.md:71) | no holding area for catches; the Keep rule decides at once, and owned fish (display or Reserve) never leave without a confirmed choice |
| My Aquarium: currency from care, with pearls (competitor-addons.md:106) | Glimmer from production: motes whose value scales with tier, quality and traits |
| My Aquarium: one tank of 6-10 (competitor-addons.md:8); water type only a label (competitor-addons.md:128) | five chambers holding 4-48 on display (K26); water rules change production and stocking |
| My Aquarium: fouling, disease, death (competitor-addons.md:89) after about 19 h of play (competitor-addons.md:8,90) | no hygiene chores, no disease, no death: fish only sulk |
| My Aquarium: rarity is a flag on 3 species (competitor-addons.md:127); dungeon "ornaments" by boss name (competitor-addons.md:98) | layered, mechanical rarity plus genetics; relic sets keyed by encounter ID |
| Vibe: icon fish, cosmetic rarity, wall-clock starvation, an unconfirmed RESET (competitor-addons.md:157,162,189) | hybrid 3D; rarity pays; played-time needs; every destructive action confirmed and undoable |
| SuperRod: a decorative strip that ignores catches (competitor-addons.md:211) | the tank is the game |
| The Fishing Log: weights, realm records, scheduled waters (fishing-log-addon.md:14-15) | our own grade words feeding production; guild-only, seed-checked records; no scheduled waters |
| Curator: cases with keys and a gambling tree (curator-addon.md:39-41,423), no pity (curator-addon.md:23) | pity on every rare roll; nothing to open, nothing to bet |

We also keep their trade dress out: no pearls, bucket or ornaments; no Insaniquarium names; none of The Fishing Log's grade words, crowns or "specimen" (fishing-log-addon.md:470); no My Aquarium art.

10. **Sulking (neglect) and the rested bonus (away).** Sulking runs on played time only, outside combat, instances and AFK (K301). Fed for 2 h, peckish for 1 h, then sulking with no production, recovered by any meal in 15 min (K1-K3); nothing is ever lost (§6.3; `owner-forks.md#decided-fish-care-2026-12-01`). Away time banks one rested hour per 8 h (per 4 h after logging out in an inn), capped at 8, and each rested hour makes an hour of fishing ×1.5 productive (K31, K32; it is spent only while fishing: `owner-forks.md#decided-rested-spend-2026-12-01`); nothing decays offline (§6.11; `owner-forks.md#decided-away-2026-12-01`).

## 13. Risks

| Risk | Mitigation |
|---|---|
| No fishing window has been captured (README.md:209); the catch pipeline rests on other addons' code | P1 in the owner's next session, before any tuning; R1's exit needs it |
| C is unknown (README.md:118) | the economy is written in C; every build logs C (P2); one constants table; `tools/pacing.lua` regenerates §6.4 |
| 3D is too costly (render cost is unmeasured: README.md:141) or reads badly at UI scale (needs client probe P3: the bench shows it) | one actor budget (K34) on a mixed-body bench; Focus 3D, then the icon tank, the decided fallback (`owner-forks.md#decided-look-fallback-2026-12-01`) |
| Comms limits: throttling, "too fast" errors (fishing-log-addon.md:435), Trial and Veteran accounts | a strict send budget, no sends in restrictions or instances, result codes acted on, watch-only, tokens; if P8 fails outright, the decided fallback (`owner-forks.md#decided-social-fallback-2026-12-01`) |
| Scope: full genetics plus social from the start, built by AI agents for one owner | a ladder of small client-loadable rungs with client exits; the genetics engine and wire codec are already being built; R8 holds the deferred extras |
| Genetics overwhelms players | four traits visible at catch, Punnett odds for revealed traits, a suggested pair, plain words, deterministic study |
| The tank plays itself (insaniquarium-virtual-tank.md:395) | companions never pair, choose roe or spend; slots force a choice; orders and pairing need decisions |
| Fishing fades late | Kinship counted, wild-only Lunkers and Legends, catch-only collections, the Wayfarer bank's 1:1 payout (K104) |
| Inflation after the finish line (insaniquarium-virtual-tank.md:387) | repeatable sinks and the ×4 multiplier cap (K42) |
| Data lost in a crash (curator-addon.md:350) | commit first, save prompts, small versioned SavedVariables, P15 |
| Secret values and taint (forever-api.md:293) | `issecretvalue` guards; no protected calls in combat (forever-api.md:250) |
| Catch lists are LEAD (forever-fishing.md:16) | source tags, the 150-catch rule (K61), "Discovered here", the unknown-ID logger |
| Localized text breaks keys (README.md:221) | everything keyed by ID; no subzone-text signs |
| `bit` is absent from the headless runtime, stock Lua 5.1.5 (`REPO/tools/setup-lua.sh:2`; judge-feasibility finding 3) | pure-arithmetic hash and codec in Core |
| Day-gated features can't be checked in one sitting (judge-feasibility finding 4) | `/aquarium fast` and `/aquarium day` behind a debug flag |
| Unbounded logs (judge-feasibility finding 6) | caps in K44 |
| Clock exploits | breeding on the played clock (`owner-forks.md#decided-played-hour-breeding-2026-12-07`), which AFK never runs (K301); seeded rolls |
| IP and trade dress (`REPO/AGENTS.md`) | mechanics only from Insaniquarium; ideas only from ARR or unlicensed addons; Blizzard art by path or fileID only; the Q9 list |

## 14. Release ladder

Every rung is **client-loadable**: `make deploy` copies `AzerothAquarium/` into the owner's AddOns folder and it runs in game. Every rung is **stub-verified at merge** (`make check`: lint plus headless tests, including a migration test whenever the schema changes). It is **client-verified only at its "Done when (client-verified)" exit**, through the owner's session plus the capture file that `make captures` copies into `fixtures/captures/` (`REPO/Makefile:46-47`; `REPO/AGENTS.md`). Every rung from R0 to R8 names its In, Out, Gate and that exit here; R9-R12 name their In, Gate, exit and anchors in the doc their line points to. The side rungs W1, DC1, W2 and DC2 name theirs in asap-plan.md §1-§3. Every exit uses only what its rung builds. Commits carry the `Decided:` trailer of the owner anchor they implement. Each rung's Anchors line lists those anchors, then the rung's DEFAULT parts, at which no `Decided:` trailer may point until the owner confirms them (`docs/design/README.md`). The full ladder is this section; consolidation.md §4.4 records how it was assembled.

**R0 Evidence (exists today).**
- *In:* the skeleton, the capture probe, the icon tank window, `/aquarium models | bench | commtest | reloadtest | checklist`, `Sim/Motion`, `Sim/Tank`, and placeholder modules for the five tracks.
- *Out:* every game system: the tank still evicts its oldest swimmer and rebuilds from the capture ring, and nothing is persisted beyond evidence.
- *Client-verified already:* API presence, event registration, model widgets, Fishing 1/75, plain SENT spellIDs, own-loot detection (crafting-session capture; `REPO/STATE.md`).
- *Gate:* none to build (it exists); its exit needs the owner's next client session (`REPO/STATE.md:32-33`).
- *Done when (client-verified):* the owner's next session captures P1; P2; P3 as far as today's single-body bench and tint panel reach (the mixed-body stage is built in R4); P4; P8 if the owner is in a guild or party; and P15. P2 needs nothing new: each catch record the probe writes carries a timestamp (`ts`), zone and uiMapID (`REPO/AzerothAquarium/Capture/Probe.lua:239-242`). `make captures` copies the file into `fixtures/captures/` (`REPO/Makefile:46-47`), the records' `ts` values give the fishing span, and `tools/capture-report.lua` lists the catches with zone, uiMapID and game time (`REPO/tools/capture-report.lua:28-35`), so catches per hour by zone is the count over that span.
- *Anchors:* `brief.md#decided-brief-2026-12-01`, `owner-forks.md#decided-fish-look-2026-12-01` (the bench), `owner-forks.md#decided-social-2026-12-01` (commtest).

**Side rungs before R1: W1 Lantern and DC1 Spyglass** (`owner-forks.md#decided-asap-companion-2026-12-07`; asap-plan.md §2-§3). W1: display-only Keep watch, the export line, the tank window's chrome, account schema 4; gate none (P33 decides whether Keep watch stays offered); done when the owner's capture answers P33, shows Keep watch opening and closing, and its export line decodes on the PC. DC1: the Windows viewer, tray, status panel and `.scr` screensaver on an unsigned beta prerelease; done when the owner reports the checks in asap-plan.md §3.8.

**R1 Living Barrel (first playable).**
- *In:* merge the catch and rolls tracks; `CATCH_CONFIRMED` → Keep rule → persistent Aquarium (Brookwater: Rain Barrel 4 → Banded Cask 6: K26), Reserve 10 (K24), no eviction. Seeded rolls (grade, weight, sheen, temperament, Lunker), with traits stored silently through the genetics engine and `Data/Genes`. Care on played time through the 1 Hz ticker (K47), frozen in restrictions and in instances (P18) and while idle (K301's AFK pause, read from W1's `Sim/Away`: `owner-forks.md#decided-afk-choice-2026-12-07`; the Keep watch choice ships earlier, in W1). Production with motes, click in flight, Sweep, the floor cap, Kinship (K10) and the new install's 4 starting rested hours (K31-K32; accrual comes in R2). Glimmer in the coin box (ui-style.md row 17), with icon 132877 `INV_Enchant_ShardGlimmeringSmall` (`owner-forks.md#decided-glimmer-icon-2026-12-07`). A Buy button for the next Brookwater frame. Keeper levels 1-10 on K101 without talents, each paying its 10 × L Glimmer purse (K106), with the XP bar, the level-up banner and the trip summary's XP line (keepers-path.md §5). Codex v0 (species and the starter pages' ★ and ★★). Tide's Favor shown on hover (ui-style.md row 13). Trip summary and toasts. Account schema 5 (W1 took 4), with migration 4 → 5 and its test. The export line (W1's `Adapters/Export`) takes its residents from the persistent aquarium and adds grade, weight and name, still AAQ 1. `/aquarium fast` and `/aquarium day` (debug). `tools/pacing.lua` with K101. The icon renderer.
- *Out:* 3D, breeding UI (the courting glint shows; spawning waits for R5), other chambers, companions, decor, orders, rested accrual and the login ledger, social, world inputs, Feats, talents, milestone choices, the Wayfarer bank; a level reward whose system comes later reads "arrives with Rn" (keepers-path.md §4.1).
- *Gate:* P1 before building R1 ([delivery order](asap-plan.md#1-sequencing)). P18 for the instance pause (if no signal works, only addon restrictions pause the tank: §6.3); P33, answered by W1's capture, for the AFK pause (if P33 failed, 15 minutes with no cast, catch, movement or tank click count as idle: idle-progression.md K301).
- *Done when (client-verified):* the owner fishes 25-30 min at Fishing 1/75 on a one-species starter page such as Elwynn (§6.12; K69; the Banded Cask is modelled at 20 min at C = 40 and 22 min at C = 30). On the owner's migrated account, everything below counts from the first live catch (K70). Each catch appears exactly once with auto-loot on and off. A Hefty or better earns ★★, a sheen arrives by catch 12 (K15), and the Banded Cask is bought with the Buy button, without a debug grant. `/aquarium fast` shows a sulk and the recovery. Entering any instance pauses the tank and leaving resumes it (if P18 found a signal; otherwise this clause drops). A capture shows the played clock and production paused across an `/afk` span, then resuming, and running while he fishes under `/afk` (K301's presence rule). `/reload` keeps everything, and the pulled capture holds account schema 5 residents. If the owner's character fishes on a page with more than one species, the ★★ clause moves to R2's exit.
- *Anchors:* `brief.md#decided-brief-2026-12-01`, `brief.md#decided-gdd-plan-2026-12-01`, `owner-forks.md#decided-tank-scope-2026-12-01`, `owner-forks.md#decided-fish-care-2026-12-01`, `owner-forks.md#decided-catch-types-2026-12-01` (routing; non-fish catches logged), `owner-forks.md#decided-keep-rule-2026-12-01` (the Keep rule and restocking), `owner-forks.md#decided-ground-rules-2026-12-01` (pity), `brief.md#decided-lean-ups-2026-12-01` (pity on hover), `owner-forks.md#decided-rested-spend-2026-12-01` (the starting rested hours), `brief.md#decided-level-progression-2026-12-01` (Keeper levels), `brief.md#decided-blizzlike-ui-2026-12-01` (every frame per ui-style.md), `owner-forks.md#decided-afk-choice-2026-12-07` (the AFK pause), `owner-forks.md#decided-round3-defaults-2026-12-07` (K301's presence rule and fallback), `owner-forks.md#decided-glimmer-icon-2026-12-07` (the Glimmer icon). DEFAULT: the seeded rolls and quality score, Kinship, K101's values, Codex v0, the ticker, the migration's seeding (K70) and the pacing tool.

**R2 Keeper's Path.**
- *In:* Codex pages with source tags and self-healing; Finds as 2D decor, Coin Hoard, Trophy Wall; rested accrual (offline, inns, online resting) and the login ledger; weekly-first orders; Feats: the list, point milestones and the Heritage Reef, with credit from before install's first batch, skills and the title (feats.md K204; the other batches join at R7 and R9); talents from level 5, milestone choices, the goal tracker and the Wayfarer bank, which holds retroactive credit until R7 adds adjacent sources (keepers-path.md); companion slot 1 with the turtle steward and gleaner; free basic food and the two-key pantry (`owner-forks.md#decided-food-pantry-2026-12-01`); get-away pity; save prompt; the daily rotating stall with Stallholder (owner-forks.md V12); Lunker card rings in 2D (depths-and-shores.md §2.4).
- *Out:* 3D, breeding, other chambers, social; Feats, level rewards and talent nodes whose features come later read "arrives with Rn" (feats.md §4; keepers-path.md §4.1-§4.2).
- *Gate:* P9, P10, P14, P15, P29.
- *Done when (client-verified):* the owner logs out in an inn and back in; the ledger shows the rested hours and the Cooking Feats arrive as one login-ledger line; the steward takes over feeding; any coin, Find or trophy caught lands in its collection; captures show it.
- *Anchors:* `owner-forks.md#decided-away-2026-12-01` (amended by `owner-forks.md#decided-screensaver-idle-2026-12-01`), `owner-forks.md#decided-catch-types-2026-12-01`, `owner-forks.md#decided-beyond-fishing-2026-12-01` (cooking and inns), `brief.md#decided-brief-2026-12-01`, `brief.md#decided-lean-ups-2026-12-01` (Feats), `brief.md#decided-level-progression-2026-12-01`, `owner-forks.md#decided-power-from-levels-2026-12-07` (talent points from levels only; Feats give looks and titles), `owner-forks.md#decided-top-title-2026-12-07` (the top title), `owner-forks.md#decided-food-pantry-2026-12-01`, `owner-forks.md#decided-rested-spend-2026-12-01`, `owner-forks.md#decided-orders-cadence-2026-12-01`, `owner-forks.md#decided-ground-rules-2026-12-01` (get-away pity), `owner-forks.md#decided-defaults-audit-2026-12-08` (V12 daily rotation and Stallholder). DEFAULT: Codex pages and self-healing, the Finds mapping, the Coin Hoard thresholds and the Trophy Wall bonus, the rested rates, the orders' contents, Feats and their point milestones, talents and their values, the steward and gleaner, the save prompt and individual stall items.

**Side rung after R2: W2 Night Watch** (asap-plan.md §1; idle-progression.md §8).

**R3 Guild Waters.**
- *In:* HELLO, BOARD (podium and badged records), DERBY (flat water, seed-check, plausibility), FEED (opt-in), tokens with the chat filter, export strings, watch-only and local-only modes, the Guild Waters panel, and a debug flag that forces a send failure with a code other than 3, 8, 11 or 12 (dev builds, like `/aquarium fast`); the P20 commtest extension.
- *Out:* gene gifts (R5) and VISIT (R7).
- *Gate:* P8 and P17. *Fallback:* the decided one (`owner-forks.md#decided-social-fallback-2026-12-01`).
- *Done when (client-verified):* if P8 passed, two guild accounts see each other's HELLO and boards and finish a 30-min derby (K66), and the debug flag's forced send failure flips one client to watch-only. If P8 failed, the decided fallback ships, and this exit stands in for v1.0: after its real send failure the client shows the watch-only notice, or the local-only notice if receiving failed too; the panel shows the player's own weekly board; an export string copied from one client imports on a second with its checksum intact; and a pasted token reaches the second client's chat, as a link if P17 passed.
- *Anchors:* `owner-forks.md#decided-social-2026-12-01`, `owner-forks.md#decided-social-fallback-2026-12-01` (the watch-only and local-only fallbacks), `owner-forks.md#decided-round2-confirmed-2026-12-07` (the party board, fork 9 D; testing with one guildmate, fork 8 A). DEFAULT: the wire format and rates, seed-check and the trust rules, the podium and records rules, the derby rules, FEED, and tokens and export strings.

**R4 Bodies.**
- *In:* the renderer track's `UI/Renderer3D` behind the renderer interface; `Data/Visuals` body map; channel meanings; render modes chosen by K34; "See in 3D" on the card; the mixed-body bench stage and the scene light-and-fog stage (P3); 3D card rings (depths-and-shores.md).
- *Out:* 3D decor, visitors and the Lurker (R6); chamber backdrops and trims (R6).
- *Gate:* P3, P4, P5, with the mixed-body bench. *Fallback:* Focus 3D, then the icon tank (`owner-forks.md#decided-look-fallback-2026-12-01`).
- *Done when (client-verified):* the bench capture is recorded and the chosen mode holds ≤ 5 % FPS loss (K34) with a full chamber on the owner's machine.
- *Anchors:* `owner-forks.md#decided-fish-look-2026-12-01`, `owner-forks.md#decided-look-fallback-2026-12-01` (Focus 3D, then the icon tank). DEFAULT: the channel meanings and the K34 thresholds.

**R5 Bloodlines.**
- *In:* pairing, free spawning with Punnett odds, Nursery slots, roe choice and restocking, Study, the ray seer hook, pedigree (capped), breeding pity, Frail, Reserve upgrades; gene gifts if R3 passed two-way and P20 passed.
- *Out:* mythic mutation and its floor (R6, with the Twilight Grotto), Paragons, the Wildborn echo and kin crosses (R8).
- *Gate:* P20 for gene gifts only; timed checks use `/aquarium fast`, because breeding counts played hours (`owner-forks.md#decided-played-hour-breeding-2026-12-07`).
- *Done when (client-verified):* a bred fry grows to adult in game over 6 hours of care (K19; or with `/aquarium fast` on a test build), and captures show its pedigree and pity counters. If gene gifts were built, one GIFT and its ACK cross between two accounts and the receiver holds the donor bloodline. If they were not (P8 or P20 failed), they wait under the decided fallback (`owner-forks.md#decided-social-fallback-2026-12-01`), and the rest of this exit stands.
- *Anchors:* `owner-forks.md#decided-breeding-2026-12-01`, `owner-forks.md#decided-fish-care-2026-12-01`, `owner-forks.md#decided-ground-rules-2026-12-01` (breeding pity), `owner-forks.md#decided-keep-rule-2026-12-01` (roe restocking and release), `owner-forks.md#decided-played-hour-breeding-2026-12-07` (breeding's played hours). DEFAULT: the trait list, spawning rules, Study and Frail, and gene gifts.

**R6 Ecosystem.**
- *In:* Saltreach, Twilight Grotto, Wildwater Basin and Tidal Court; chamber deeds at levels 10-30 (K108); habitat and day/night rules; the full companion roster and slots 2-4; visitors and the log; the Comfort budget and sets (3D decor if P6 passes); chamber themes and trims; the opt-in Lurker as a visitor row; mythic mutation in the Grotto with its floor (K17); P6's fileID test, P7's texture panel and P21's sound panel.
- *Out:* zone postcards, relic sets, holiday decor and Legends (R7). Until R7 the Wildwater and Tidal Court keys use their Keeper-level and catch paths only.
- *Gate:* P6, P7, P21; decor and visitors counted in K34; the base visitor re-picks for makrura 2835, the sea snake 142288, the gilgoblin 144023, the siren 4973 and a frog display, and the ray seer's new display, are in `Data/`, each citing its research row (consolidation §6.7).
- *Done when (client-verified):* the owner opens Saltreach, places a set, and sees a visitor and its log entry, and every crossed point milestone's reward renders.
- *Anchors:* `brief.md#decided-brief-2026-12-01` (expansion in mechanics and theme), `owner-forks.md#decided-tank-scope-2026-12-01`, `owner-forks.md#decided-fish-look-2026-12-01`, `owner-forks.md#decided-ground-rules-2026-12-01` (the mythic floor, K17; seasonal fish and holiday decor carry no power, K59 and K36), `brief.md#decided-level-progression-2026-12-01` (chamber deeds: tank expansion by Keeper level, K108), `owner-forks.md#decided-power-from-levels-2026-12-07` (the croaker, free at Keeper level 14). DEFAULT: the four new chambers' rules, costs and gates, chamber deeds, habitat, the companions, visitors, Comfort and sets, the Lurker and mythic mutation.

**R7 Azeroth Feeds.**
- *In:* innkeeper rumours in full (P11 must pass), zone postcards and themes, holidays and the Extravaganza (derby slot, plaques, Tidal Court key), quest, dungeon and reputation relics (plain K65 sets; Reliquaries come with the Depths in R9: `owner-forks.md#decided-depths-after-v1-2026-12-07`), Legend trails, VISIT (if R3 passed two-way and P20 passed) with the Feats comparison and featured feats, picky eaters, adjacent Keeper XP into the Wayfarer bank (K104-K105), credit from before install's R7 batch (quests, standings, earlier clears and "Fish caught": feats.md K204), Legend card rings.
- *Out:* the fishing camp's grade floor (K65; needs P16), Paragons, the Wildborn echo, kin crosses and the full holiday year (R8); raid-boss Keeper XP (R9, which gates on P30: depths-and-shores.md §7).
- *Gate:* P11, P12 and P13, each meant to pass (§11); P26 (the clear signal for relic sets), P27 (credit for earlier clears); P20 for VISIT; P22 for retroactive quest credit; the Blackfathom relic set's siren display is in `Data/`, citing its wow-assets.md row (consolidation §6.7).
- *Done when (client-verified):* each hook has a capture: a rumour, a postcard, a dungeon relic, a quest relic, a holiday read (or the debug clock), a reputation standing read and an Extravaganza Sunday (or the debug clock). Only where P12 or P13 truly failed does fork 11 A's labelled fallback stand in for its read. Only if P11 truly failed does fork 3 G ship without rumours, with a Legend sign from a Lunker caught on the page in the rumour's place (`owner-forks.md#decided-round2-confirmed-2026-12-07`). If VISIT was built, one guild account opens a guildmate's shared chamber; if it was not (P8 or P20 failed), VISIT waits under the decided fallback (`owner-forks.md#decided-social-fallback-2026-12-01`), and the rest of this exit stands.
- *Anchors:* `owner-forks.md#decided-beyond-fishing-2026-12-01`, `owner-forks.md#decided-catch-types-2026-12-01` (trophy fish; quest-fish plaques are DEFAULT), `owner-forks.md#decided-social-2026-12-01` (visits), `owner-forks.md#decided-ground-rules-2026-12-01` (holidays cosmetic), `owner-forks.md#decided-round2-confirmed-2026-12-07` (postcards only for zones with water, 3 E; inns, holidays and reputation in full, with the labelled fallbacks 3 G and 11 A only where a probe truly fails), `owner-forks.md#decided-depths-after-v1-2026-12-07` (plain relic sets; Reliquaries wait for R9). DEFAULT: the specific rewards (K64, K65), Legend trails and picky eaters.

**v1.0 = R1-R7.** Social is inside the first full version from R3 (`owner-forks.md#decided-social-2026-12-01`). If P8 or P20 fails, R3, R5 and R7 meet their exits by the decided fallback's paths above (`owner-forks.md#decided-social-fallback-2026-12-01`), so v1.0 can still ship, labelled.

**R8 Paragons and Seasons (after v1.0).**
- *In:* Paragon lines (12 targets: K45), each target paying its own title through feats.md BL10-11; the Wildborn echo (K45, capped); kin crosses between same-body species; the full holiday year (every holiday's decor, visitor variants and light preset, cosmetic and outside every total); the fishing camp's grade floor (K65) once P16 is learned; retuning `Data/Constants.lua` from the C logged since R1 (P2).
- *Out:* any power from seasonal content (`owner-forks.md#decided-ground-rules-2026-12-01`); the fishing camp's grade floor while P16 is unlearned; holidays whose dates P12 has not decoded.
- *Gate:* v1.0 shipped (the R1-R7 exits met, by the decided fallback's paths where comms failed: `owner-forks.md#decided-social-fallback-2026-12-01`); P12 for each holiday's dates; P16 for the fishing camp's grade floor.
- *Done when (client-verified):* captures show a bred fish meeting a Paragon target, a kin-cross clutch, and a wild catch rolled through the Wildborn echo in a zone where a line was restocked (debug day-advance allowed on a test build). One real holiday, or the debug clock, shows its decor and visitors with production unchanged. The pulled captures hold the logged C that the retuned `Data/Constants.lua` was fitted to. The fishing camp's grade floor joins this exit only if P16 has been learned.
- *Anchors:* `owner-forks.md#decided-breeding-2026-12-01`, `owner-forks.md#decided-beyond-fishing-2026-12-01`, `owner-forks.md#decided-ground-rules-2026-12-01` (the holiday year). DEFAULT: Paragons, the Wildborn echo, kin crosses and the fishing camp's grade floor.

**R9-R12.** R9, R11 and R12 come after v1.0; R10 lands once R6 has (asap-plan.md §1). One line per rung. Their mechanics are DEFAULT, and each rung's In, Gate, exit and anchors are in the doc its line names.
- **R9 The Depths:** the detection stack, Reliquaries, the Depths world of the Codex, likenesses and liveries (depths-and-shores.md §7.1). It comes right after v1.0 (`owner-forks.md#decided-depths-after-v1-2026-12-07`).
- **R10 Night Watch II:** the night roster and mementos, Night Notes and the six behaviours, courtship reveals and the Keeper's sky, then the screensaver door with the companion's watch log, which comes with R10 (Q4's default, kept by `owner-forks.md#decided-asap-companion-2026-12-07`; idle-progression.md §8). W1 and W2 ship the rest of the Night Watch earlier.
- **R11 The Shore I, "The Waterline":** after R9, the Shore chamber with its tides, tide pools and settlers (depths-and-shores.md §7.1).
- **R12 The Shore II, "The Village":** the murloc village set, likenesses ashore and Shore visits (depths-and-shores.md §7.1).

## Known issues: resolved

The traceability checker's 26 known issues are resolved in `consolidation.md`. Each has a row in its findings ledger (§5, "GDD known issues"), and the fixes are applied above. Issue 25 was already fixed in K12. Issues 7 and 26 became round-2 forks 11 A and 9 D, which the owner confirmed in round 3 (`owner-forks.md#decided-round2-confirmed-2026-12-07`). Git keeps the old text.

## Round 2 forks: answered

The owner answered round 2 on 2026-12-01 (`owner-forks.md`, round 2). Every answer took the recommended option. Five stayed DEFAULT until round 3 confirmed them (the last row). Git keeps the options as they were asked.

| Fork | Answer | Anchor |
|---|---|---|
| 1, 2, 4 | ground rules: visible bad-luck protection and no odds for Glimmer; distinct from My Aquarium, with the §12 Q9 list; seasonal content has no power | `owner-forks.md#decided-ground-rules-2026-12-01` |
| 3, first question | food and the two-key pantry | `owner-forks.md#decided-food-pantry-2026-12-01` |
| 5 | Focus 3D, then the icon tank | `owner-forks.md#decided-look-fallback-2026-12-01` |
| 6 | 2 h a day, so one-time sinks take roughly 1.5-3 months; weekly orders plus one banked daily | `owner-forks.md#decided-session-length-2026-12-01`, `owner-forks.md#decided-orders-cadence-2026-12-01` |
| 7 | rested hours spent only while fishing | `owner-forks.md#decided-rested-spend-2026-12-01` |
| 9 A-C | ship the labelled social fallback | `owner-forks.md#decided-social-fallback-2026-12-01` |
| 10 | the Keep rule, restocking and release as designed | `owner-forks.md#decided-keep-rule-2026-12-01` |
| 3 E, 3 G, 8 A, 9 D, 11 A | confirmed in round 3, aiming for full function: postcards only for zones with water (3 E); testing with the owner plus one guildmate (8 A); guild boards plus a party board for a party derby (9 D); inns, holidays and reputation in full, with no rumours (3 G) or the holiday and reputation fallbacks (11 A) only where P11, P12 or P13 truly fails | `owner-forks.md#decided-round2-confirmed-2026-12-07` |
