# Azeroth Aquarium: Game Design Document

Date: 2026-12-01 · Status: draft for owner review

**How to read.**
- **Basis tags.** An owner decision is cited by its full anchor, `docs/design/owner-forks.md#decided-…` (shortened in tables to `owner-forks.md#decided-…`) or `docs/design/brief.md#decided-brief-2026-12-01`. Every other mechanic is **DEFAULT (unconfirmed)**; in tables the Basis column says `DEFAULT`, which always means DEFAULT (unconfirmed). Owner DEFAULTs 1-4 are the four unconfirmed items at the end of `owner-forks.md`; they are confirmed or overridden in Round 2.
- **Numbers.** Every number in this document is **provisional**. Constants are defined once as K-codes in §5 and only retuned there. Economy figures are functions of **C = catches per fishing hour**, planned over C = 40..120 (C = 40 is the owner's own Fishing 1/75 case; C = 30 is the worst case). Times are real played time.
- **Feasibility.** `name.md:N` is `docs/research/name.md` line N and inherits that document's tier (V verified, L lead, I inferred). `REPO/path:N` is a repository file. "needs client probe" marks a client claim with no research backing; probes are numbered P1-P17 in §11.
- **Evidence tiers** (`REPO/AGENTS.md`). *Stub-verified*: our logic passed against our own API stubs. *Client-verified*: seen in the Forever client (a capture in `fixtures/captures/` or the owner's report). Client-verified today, from one crafting session, are only the items `REPO/STATE.md` lists: probed APIs and events exist, model widgets exist, Fishing reads 1/75, own cast spellIDs are plain, skill-up text is readable, own-loot detection works. No fishing window, bench, comm test or ReloadUI result is client-verified yet.
- **IDs.** Every item, display, file, sound, quest and map ID below appears in a cited research table. Where none exists the text says "ID TBD from <source>".
- **Inputs.** The three pitches (`pitches/living-tank.md` LT, `pitches/collectors-atlas.md` CA, `pitches/anglers-legacy.md` AL) and the three verdicts (`pitches/judge-fun.md`, `judge-feasibility.md`, `judge-fidelity.md`).

## 0. Summary

- **The game.** Every fish you really catch can move into one account-wide aquarium (`owner-forks.md#decided-tank-scope-2026-12-01`). Fed fish shed Glimmer motes; you click or sweep them, or a companion gathers them. Neglected fish sulk and stop shedding, and nothing owned ever dies (`owner-forks.md#decided-fish-care-2026-12-01`). Glimmer grows the aquarium into five chambers, each with its own water rules and look, plus decor, companions and visitors. Two-parent genetics turns catches into bloodlines (`owner-forks.md#decided-breeding-2026-12-01`). Keeper levels, talents, a deed track (Tidemarks) and a zone-by-zone Codex carry the RPG progression (`brief.md#decided-brief-2026-12-01`). WoW life feeds the water (`owner-forks.md#decided-beyond-fishing-2026-12-01`), and guildmates visit tanks, gift genes and run derbies (`owner-forks.md#decided-social-2026-12-01`).
- **The rule that keeps fishing central.** The tank makes most of the Glimmer, but **only fishing makes what the tank can become**: new residents, wild traits, Codex pages, Lunkers, Legends, trophies and coins. Fishing also lifts production while you fish (Kinship, K10).
- **Spine: Living Tank**, the top tally (23 against 21.5 and 19.5). Two of three judges chose it, and no judge found a fatal flaw. The fun judge's objections to it are the graft targets (§1.2). Eighteen grafts come from the other two pitches (§1.3).
- **Two gates.**
  - The 3D look waits on `/aquarium models` and `/aquarium bench` (P3-P5). If it fails: Focus 3D, then an icon tank with 3D on the resident card, which goes to the owner as Round 2 fork 5.
  - Social waits on `/aquarium commtest` on GUILD, PARTY and WHISPER (P8). If it fails: watch-only mode plus plain-text tokens and export strings.
- **First playable (R1 "Living Barrel")** builds on today's capture probe and icon tank window. The owner can test it at Fishing 1/75 in one 25-30 minute session. **v1.0 = R1-R7**, with social from R3.
- **Pacing targets** (C = 40 / 80 / 120): first upgrade at 20 / 14 / 11 min; Journeyman Keeper at 4.2 / 2.8 / 2.1 h; every one-time sink bought at about 122 / 102 / 92 h (§6.4).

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
| Thinnest first 30 minutes; about 15 Swap/Restock prompts (judge-fun §2) | Keep rule plus trip summary: no prompt per fish (§6.1). Page ★ on catch 1 and ★★ within minutes; a new-account sheen guarantee by catch 12; first upgrade at 20 min at C = 40 (§6.12) |
| Rarity is opaque: the tier counts hidden loci, and lab words show on screen (judge-fun §2; judge-fidelity §Living Tank) | Quality is a sum of visible layers only, shown on the card (§6.2). On-screen words are WoW-like: trait, bloodline, carrier, study. "Locus", "genome", "allele" and "sequence" stay in code |
| The long game runs through the hardest system; wild Legendary pity is 125 h at C = 40 (judge-fun §2) | Long goals that need no breeding: Lunkers (wild-only Epics), Legends (one named, Legendary fish per zone page) and the Tidemarks deed track (§6.2, §6.6, §6.7). Breeding is one road to the top, not the only one |
| Fishing fades late (judge-fun §2; judge-fidelity) | Kinship is counted in the pacing (K10); Lunkers, Legends, Codex, coins and trophies come only from catches; non-fishing Keeper XP is capped (K38) |
| Tide Day ×1.5 in a fixed weekly window is appointment FOMO (judge-fun §2) | Removed. The Extravaganza brings a derby slot, visitors and plaques, and no production buff (§6.9) |
| First upgrade and Keeper 2 times do not follow from the constants (judge-fun §2; judge-fidelity) | Recomputed with a throwaway model over §5. Keeper 2 lands on catch 1, and the first upgrade at 20 min at C = 40 (§6.4) |
| Genetics has no pity (judge-fidelity) | Breeding pity (K22) and a floor on mythic mutation (K17) |
| The icon tank changes the decided look (judge-fidelity; judge-feasibility) | Ordered fallback, with the last step sent to the owner as Round 2 fork 5 (§7) |
| Feasibility conditions (judge-feasibility §Spine and grafts) | One 3D actor budget (K34); P14 split from the aura probe (§11); Wildborn echo and kin crosses deferred to R8; a committed pacing simulator in R1; every ledger capped (K44); debug time controls in R1 |

### 1.3 Grafts (each fits the spine's vocabulary: Glimmer, chambers, Keeper, Codex, Tide's Favor)

| # | Graft | From | Attaches to (replaces) | Why |
|---|---|---|---|---|
| 1 | Keep rule, trip summary, reveals sized by quality | AL §3.1, §5 | §6.1 catch intake (LT's per-catch offer card) | Ends reveal fatigue at C = 120 (judge-fun graft 6; curator-addon.md:240) |
| 2 | Visible quality sum, visible pity counters, new-account sheen by catch 12 | CA §4.2-4.3 | §6.2 rarity (LT's hidden-locus score) | Readable rarity (judge-fun §2) |
| 3 | Legends: one named, once-per-account fish per zone page, after the first Epic | CA §3.2 | §6.7 Codex | A wild road to Legendary (judge-fidelity graft 3) |
| 4 | Breeding pity, mythic floor, free spawning | CA §4.3; AL §3.5 | §6.5 breeding | DEFAULT 1 for genetics (judge-fidelity graft 4; judge-feasibility fix 4) |
| 5 | Tidemarks: account-wide one-time deeds, retroactive, a growing reef | AL §1.2 (renamed: not "Legacy") | §6.6 progression | The most WoW-native piece (judge-fidelity graft 2; judge-fun graft 9) |
| 6 | Fewer companion slots than companions | AL §1.3, §3.6 | §6.8 (LT's fixed helper order, K25) | Restores the VT's choice of pets (insaniquarium-virtual-tank.md:270,380) |
| 7 | Podiums score only real-item facts; received data never changes a collection | CA §12 | §6.10 boards (seed-check stays as a badge) | Honest leaderboards (`owner-forks.md#decided-social-2026-12-01`) |
| 8 | Self-healing Codex pages: source tags, 150-catch rule, "Discovered here" | CA §3.1 | §6.7 Codex | Zone lists are LEAD (forever-fishing.md:16) |
| 9 | 1 Hz ticker adapter; care frozen in combat, instances and encounters | AL §3.4, MA10 | §6.3 clock (window-only stepping) | The tank must run with the window closed (judge-feasibility) |
| 10 | Renderer interface; icons above the measured cap; look fork to owner | CA §13, §16 | §7 (LT's silent icon-tank mode) | Stays inside `owner-forks.md#decided-fish-look-2026-12-01` |
| 11 | A mote clicked in flight pays ×1.5 | AL §3.4 | §6.4 production | An active-play reward (judge-fidelity graft 8; insaniquarium-virtual-tank.md:222) |
| 12 | Two-key pantry; activity XP cap; picky eaters | AL §3.3, MA8; judge-fidelity shared gap | §6.9 | Cooking 300 does not unlock everything at minute 0; the VT's special diets bridge to cooking (insaniquarium-virtual-tank.md:160,361) |
| 13 | Seasons collection outside every total | CA §3.3 | §6.7 (LT's seasonal producers, pending fork 4) | Strict DEFAULT 4 (judge-fidelity graft 10; curator-addon.md:419) |
| 14 | A new install starts rested | AL MA10 | §6.11 | A cheap first-session boost (judge-fun graft 10) |
| 15 | Comms early (R3) and a "Done when (client-verified)" exit per rung | CA §17; AL MA6 | §14 ladder (LT's social at M6) | Comms carry the least-verified constraints (judge-feasibility) |
| 16 | Export string with a checksum, never a tamper lockout | CA §Risks | §6.10, Core/Codec | curator-addon.md:430 |
| 17 | Lunker: a wild-only, home-water specimen | CA §4.1 D | §6.2 rarity | Some things only the wild gives, so fishing stays the centre (`owner-forks.md#decided-beyond-fishing-2026-12-01`) |
| 18 | Weekly-first orders whose dailies bank | judge-fidelity shared gap | §6.6 orders (LT's daily-first K29) | Daily quests are not year one (wow-progression-systems.md:18) |

**Not taken.** AL's Lantern Society and Charters (a calendar wall: judge-fun §3), AL's Lantern caches (DEFAULT 1), AL's raider that takes motes (a loss mechanic), the name "Legacy" (clashes with Blizzard's system), CA's paid clutches (DEFAULT 1), CA's hopper (care nearly vanishes: judge-fidelity), CA's extra currencies (meter count), CA's subzone-text signs (localized text: README.md:221), and LT's Tide Day buff. LT's Wildborn echo, kin crosses and Paragons move to R8.

## 2. Vision and pillars

**Vision.** A living aquarium beside your WoW Forever character, stocked only with fish you really caught. Each session at the water visibly changes it, and the tank grows over months in both mechanics and look (`brief.md#decided-brief-2026-12-01`).

| # | Pillar | What it rules out |
|---|---|---|
| 1 | **Every fish is one you caught**, or one bred from your catches. Species are curated real itemIDs (forever-fishing.md:21) | Invented species, fish sold for currency, fish from nowhere |
| 2 | **The tank is alive.** It eats, sheds, sulks, hosts visitors and follows its water | A static display case |
| 3 | **Fishing makes the tank; the tank pays for itself.** Production funds growth, and catches supply everything new | A tank that needs no fishing, or fishing that ignores the tank |
| 4 | **Kind by design.** Nothing owned dies, decays or leaves without a confirmed choice. Away time is a bonus, luck has a floor, and nothing is a gamble (`owner-forks.md#decided-fish-care-2026-12-01`, `owner-forks.md#decided-away-2026-12-01`, DEFAULT 1) | Death, debt, decay, loot boxes, paid rerolls |
| 5 | **Azeroth feeds the water.** Cooking, inns, zones, holidays, quests, dungeons and reputation unlock things; fishing stays the centre (`owner-forks.md#decided-beyond-fishing-2026-12-01`) | Chores that replace fishing |
| 6 | **Honest.** The addon is passive. It labels self-reported values, uses no invented IDs, and calls nothing working until it is client-verified | Automation of real items; unlabelled leaderboards |

**Passive, always.** The addon observes catches and game state. It never casts, loots, uses, sells, moves or deletes a real item (`REPO/README.md`; forever-api.md:7).

## 3. Owner decisions and where they live

| Decision (anchor) | What it fixes | Where |
|---|---|---|
| `docs/design/brief.md#decided-brief-2026-12-01` | A Forever fishing addon; Virtual Tank loop, mechanics only; WoW RPG progression; WoW assets; rarity and expansion in mechanics and look | Whole document; §6.8 for expansion |
| `docs/design/owner-forks.md#decided-tank-scope-2026-12-01` | One account-wide aquarium | `AzerothAquariumDB` holds everything; the per-character file holds layout, skill reads, last zone and logout-resting only (§9) |
| `docs/design/owner-forks.md#decided-fish-care-2026-12-01` | Owned fish never die; neglect means sulking | §6.3. No death, disease, eviction or forced release. A full aquarium blocks breeding instead (§6.5) |
| `docs/design/owner-forks.md#decided-fish-look-2026-12-01` | Hybrid 3D models plus exact item icons, after a performance check | §7, gated on P3-P5. Fallback order, with the last step sent to the owner (fork 5) |
| `docs/design/owner-forks.md#decided-away-2026-12-01` | Rested bonus while away; no decay | §6.11. Nothing runs offline; a capped rested pool builds |
| `docs/design/owner-forks.md#decided-social-2026-12-01` | Sharing, visiting, derbies and leaderboards from the start | §6.10; in v1.0 from rung R3, gated on P8 |
| `docs/design/owner-forks.md#decided-catch-types-2026-12-01` | Junk becomes decor; coins and treasure are collections; trophy wall | §6.1 routing; §6.7 Finds, Coin Hoard, Trophy Wall |
| `docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01` | Cooking and inns, exploring, holidays and the Extravaganza, quests, dungeons and rep all feed the aquarium | §6.9, each with its client signal |
| `docs/design/owner-forks.md#decided-breeding-2026-12-01` | Full two-parent genetics with inherited traits and mutations | §6.5 |
| DEFAULTs 1-4 (unconfirmed) | Pity, no gambling; distinct from My Aquarium; free basic food; seasonal content returns yearly with no power | §6.2 and §6.5; §12 Q9; §6.3; §6.7. All four are Round 2 forks 1-4 |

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
| Moment | seconds | A catch splashes in; motes fall and are clicked (×1.5 in flight) or swept; a hungry fish is fed; a visitor drifts by | `brief.md#decided-brief-2026-12-01`; DEFAULT |
| Session | 15-120 min | Fish a zone while the trip summary ticks; feed; pick roe; spend Glimmer on the next upgrade; claim an order; log out in an inn | DEFAULT |
| Week | days | Fry grow by days of care; weekly orders; a guild derby or the Sunday Extravaganza; study a bloodline | `owner-forks.md#decided-breeding-2026-12-01`; DEFAULT |
| Long term | months | Chambers and themes; companions; Codex stars and Legends as fishing skill rises; Lunker and Legendary lines; Keeper ranks, talents and Tidemarks; holidays that return yearly | DEFAULT |

## 5. Provisional constants (K-table)

All values are provisional and DEFAULT (unconfirmed). They live in `Data/Costs.lua` and are retuned only there, from logged C (P2) and the pacing simulator.

**Clocks.**
- **Played:** logged-in time outside addon restrictions (combat, encounter, instance; forever-api.md:311). The tank sim pauses there and at logout.
- **Per catch.**
- **Server day:** `GetServerTime` and the daily reset (forever-api.md:267; wow-progression-systems.md:386). Day-gated items assume 2 played hours per server day.
- **"While fishing"** (K10, K32) means a Fishing cast (`UNIT_SPELLCAST_SENT` with an ID in `Data/FishingSpells.lua`: forever-api.md:300) or a catch within the last 5 played minutes.

| K | Constant | Value |
|---|---|---|
| K1 | Meal ("Fed") | lasts 120 played min; Hardy +30, Delicate −30 |
| K2 | Peckish | the next 60 played min; production ×0.5 |
| K3 | Sulking | production ×0; growth credit and spawning pause. After a meal, ×0.5 for 15 played min, then Content |
| K4 | New arrival | arrives fed for 20 played min (the first Feed is a tutorial beat) |
| K5 | Day of care | a server day in which the fish was fed at least once (by you or a companion) |
| K6 | Base production, Glimmer per played hour (Content adult) | species tier I 30 · II 45 · III 70 · IV 100 · V 130 |
| K7 | Quality multiplier | Common 1.0 · Uncommon 1.2 · Rare 1.45 · Epic 1.75 · Legendary 2.2. Epic and better also give +5 % to their chamber-mates |
| K8 | Yield trait; life stage | ×0.9 to ×1.3; fry 0, juvenile 0.5, adult 1 |
| K9 | Floor cap with no gatherer | 4 played h of production. Then shedding pauses; nothing is lost |
| K10 | Kinship (while fishing) | each catch: every resident +3 % for 30 played min (to +15 %), and residents of its species a further +5 % (to +25 %). So ×1.40 in a one-species starter zone, about ×1.15-1.25 once the tank is mixed |
| K11 | Catch Glimmer | 3 per fish, +1 / +2 / +3 from 400 / 1,600 / 4,800 account catches (a stand-in for zone bands, since skill-ups per catch are unmeasured: forever-fishing.md:61); 1 per non-fish catch; +5 on each of the first 10 catches; restocking pays +1 Glimmer and +1 XP |
| K12 | Codex rewards | new species +50 Glimmer, +40 XP. Page ★: 25 / 150 / 300 Glimmer and 40 / 250 / 500 XP (starter / mid / high band). ★★ pays double plus a decor piece. ★★★ (its Legend) pays 5× plus a plaque |
| K13 | Grades below effective skill 150 | Runt 15 % · Slight 25 % · Sound 30 % · Hefty 22 % · Prize 6 % · Colossal 2 %, worth 0 / 1 / 2 / 3 / 5 / 7 points. Skill 150 removes Runt, 225 removes Slight, 300 doubles Prize and Colossal (skill lifts the floor, never the ceiling: fishing-log-addon.md:63) |
| K14 | Quality score and tiers | score = grade + sheen (Opaline 3, Gleam 4, Ghost 6) + Hardy 1 + a matched mythic pair 12; a Lunker scores grade 10. Only visible layers count. Common 0-3 · Uncommon 4-6 · Rare 7-9 · Epic 10-12 · Legendary ≥ 13. Computed wild odds in home waters: 78.4 / 18.0 / 3.0 / 0.65 / 0.02 % |
| K15 | Tide's Favor (visible pity) | Prize or better within 30 catches of a species; a sheen within 300 (a new account: by catch 12); a Lunker within 250 home-water catches; Legendary within 5,000. A get-away counts ½ once detectable (P14) |
| K16 | Bloodline record | 12 traits × 2 copies at 4 bits = 12 bytes, 16 base64 characters |
| K17 | Mutation | 1 % per copy passed on. A mythic mark appears in 0.2 % of roe spawned in a chamber of the matching theme, guaranteed by the 500th such roe |
| K18 | Spawning | free; clutch of 2-6 roe (fertility trait); takes 2 played h. A parent then rests 2 server days, 7 if it carries a matched mythic pair |
| K19 | Growth | fry → juvenile after 1 day of care; → adult after 2 more (tempo trait ±1) |
| K20 | Inbreeding | offspring of parents who share a parent are Frail: −15 % yield, never lethal. A wild outcross or gene gift clears it |
| K21 | Study (reveal one hidden trait) | 40 Glimmer × species tier; the mythic mark costs 200. Deterministic, never a roll |
| K22 | Breeding pity | after 2 clutches without a chosen phenotype whose odds were ≥ 25 % per roe, the 3rd clutch contains it |
| K23 | Nursery slots | 1 with the Banded Cask; then +1 at 2,100 / 8,400 / 25,200 |
| K24 | Reserve slots (dormant storage) | 10 free; +10 at 1,400 / 4,200 / 11,200 / 22,400 / 42,000 (60 max) |
| K25 | Companion slots | 1 / 2 / 3 / 4 at Keeper 3 / 12 / 24 / 36, aquarium-wide; a roster of 7 companions (§6.8) |
| K26 | Chambers | §6.8. Every one-time sink (chambers, Nursery, Reserve, companions) totals about 789,000 Glimmer |
| K27 | Keeper XP to the next level | 25 + 12·L^1.5. Cumulative: L10 1,558 · L20 8,531 · L30 23,409 · L40 48,039 · L50 83,967 |
| K28 | Keeper XP sources | catch 3 (+1 per grade above Sound) · restock 1 · feeding 1 (10 per played h max) · spawn 20 · hatch 15 · fry grows up 50 · first visit of a visitor 25 · Codex (K12) · orders (K29) |
| K29 | Orders (weekly-first) | weekly 3 × (250 Glimmer, 200 XP); daily 1 × (40, 40), banking up to 3; from Keeper 5; drawn only from zones the account visits |
| K30 | Visitors | a roll every 20 played min for the chamber on view; a visitor stays 30-60 min; 1 in 3 leaves a gift (20-100 Glimmer or a decor piece) |
| K31 | Rested accrual | 1 rested hour per 8 h logged out; per 4 h if the character logged out resting (inn or city), and at that rate online while resting and not fishing. Cap 8. A new install starts with 4 |
| K32 | Rested effect | while fishing with rested hours left, production ×1.5; each such hour uses 1 rested hour (rested XP is likewise spent only while earning) |
| K33 | Comms | prefix `AzAq`; ≤ 255 bytes per message, longer payloads in parts; client send budget of 4 messages, refilling 0.8 per second (the wire track's setting); nothing sent while an addon restriction is active |
| K34 | Render gate | one budget for every 3D actor (fish, companions, visitors, sparkles, decor). Full 3D if the mixed-body bench at that actor count costs ≤ 5 % FPS against the bench baseline (binding) and ≤ 1.0 ms/frame of addon time. Otherwise Focus 3D with the largest count ≥ 3 that passes. Otherwise the icon tank |
| K35 | Pacing assumptions | average resident base 30 / 45 / 70 / 100 / 130 below 200 / 800 / 2,400 / 6,000 account catches / after; quality ×1.03 / 1.10 / 1.25 / 1.45 / 1.65 and yield ×1.0 / 1.0 / 1.08 / 1.15 / 1.22 below 5 / 20 / 60 / 150 played h / after; uptime 0.85 before the turtle steward, 0.98 after; Kinship ×1.4 / 1.25 / 1.15 below 1 / 5 h / after; rested on throughout (a 2 h/day player banks 2.75 rested h a day); Codex 50 / 30 / 15 Glimmer and 80 / 50 / 25 XP per h below 20 / 100 h / after; purchases cheapest-first |
| K36 | Comfort (decor budget) | 10 / 16 / 22 / 28 / 34 points per chamber level. A piece costs 1 (small), 2 (medium), 4 (large) or 8 (centrepiece). ≥ 80 % used raises the mood floor by 10 %; a full 3-piece theme set gives +5 % production in that chamber |
| K37 | Click in flight | a mote clicked before it settles pays ×1.5 |
| K38 | Activity XP cap | Keeper XP from non-fishing activities ≤ 25 % of that server day's total |
| K39 | Tidemark thresholds | 10 / 25 / 40 / 60 / 80 / 100 (§6.6) |
| K40 | Legend trail | opens at Keeper 15 with the page at ★★. After the page's sign, each catch of the Legend's species on that page rolls 2.0 / 1.6 / 1.3 / 1.1 / 0.9 / 0.8 % (skill bands 1-6), guaranteed by the 60 / 80 / 100 / 130 / 160 / 200th |
| K41 | Lunker | 0.5 % of home-water catches; wild only, never inherited; weight = species maximum × 1.2-1.6 |
| K42 | Multiplier cap | food × rested × Kinship × sets × talents ≤ ×4 (Curator caps its stacking at 6×: curator-addon.md:182) |
| K43 | Keep rule (default) | keep a Codex first (species, grade or sheen), Rare or better, a Lunker, a rumour target, or anything while a display slot is free; send other keepers to the Reserve; restock the rest with a trip-summary line |
| K44 | Ledger caps | pedigree stubs 2,000 · restock ledger 500 · social cache 200 players · unknown-ID log 300 · catch log 1,000 (older entries summarised) |
| K45 | Wildborn echo (R8) | 3 % of later wild rolls of a restocked species in that zone take half their traits from your line, for 30 days, at most 20 lines |

## 6. Systems

### 6.1 Catch pipeline

Basis: `owner-forks.md#decided-catch-types-2026-12-01`, `owner-forks.md#decided-tank-scope-2026-12-01`; routing details DEFAULT.

**Detection** (the catch track's `Adapters/Catch.lua`).
1. On `LOOT_READY` with `IsFishingLoot()`, read the slots in the same handler. Commit each item when its own `CHAT_MSG_LOOT` receipt arrives, matched by itemID; handlers are idempotent (forever-api.md:7,10). Four documents agree on this; nobody has seen it on a fishing window yet (README.md:10), so P1 is the first gate.
2. The adapter emits `CATCH_CONFIRMED` (receipt seen) or `CATCH_UNCONFIRMED` (no receipt, e.g. full bags: forever-api.md:116). An unconfirmed catch is logged as evidence only and pays nothing, and the trip summary says "bags full".
3. Never identify Fishing from channel events, whose spellIDs are secret; `UNIT_SPELLCAST_SENT` is plain (forever-api.md:8,300).
4. A Luremaster stack (several fish in one slot) rolls once per fish (fishing-log-addon.md:381).
5. Pool versus open water cannot be told apart yet (forever-api.md:117), so no rule depends on it.

**Rolls** (the rolls track's `Sim/Rolls.lua`, pure). Each catch gets a seeded roll from a pure-arithmetic hash of shared facts only: (character "First-Last", itemID, catch server time, account catch number, slot index). It yields weight and grade, sheen, Hardy or Delicate, temperament and the wild traits. Because every input travels with a shared catch, a guildmate can recompute it (§6.10); no private seed is involved. Rolls commit before any animation, so a reload cannot reroll them (curator-addon.md:233). No `bit` library: the client has it, but the headless runtime does not (judge-feasibility finding 3).

**Classification** (the catch track's `Sim/Classify.lua` plus the generated `Data/Catalog.lua`: 41 fish, 3 junk, 44 coins, 19 treasure, 42 trophies, 9 quest, 4 reagent and 4 other items, each with a research `src`). Curated itemIDs first, then the client class/subclass fallback; names are read at runtime because Forever renamed items (forever-fishing.md:21,379-390).

| Kind | Goes to | Basis |
|---|---|---|
| Fish | the Keep rule (below) | `brief.md#decided-brief-2026-12-01` |
| Bloated fish | its parent species, with an Uncommon floor and a "Bloated" tag (the pairing is inferred: forever-fishing.md:10) | DEFAULT |
| Junk, containers, reagents (clams, Stranglekelp) | **Finds** → placeable decor (§6.7) | `owner-forks.md#decided-catch-types-2026-12-01` |
| Hero coins | **Coin Hoard** (§6.7) | `owner-forks.md#decided-catch-types-2026-12-01` |
| "N Pound" trophies, tournament fish | **Trophy Wall**; tournament fish may also live in the Tidal Court | `owner-forks.md#decided-catch-types-2026-12-01` |
| Quest fish, other | a Trophy Wall plaque (quest fish) or a Finds log entry (other) | DEFAULT (the catch track left these undecided) |

**The Keep rule** (graft 1, DEFAULT; K43). Nothing asks per fish.
- A catch the rule keeps goes to a free display slot, or else to the Reserve (dormant, 10 slots free). A notable keeper raises one non-modal toast, "Swap in for your weakest?", which can be ignored.
- Everything else is restocked at once (+1 Glimmer, +1 XP). It still counts for the Codex, Kinship and XP, and gets one line in the **trip summary** (every 10 catches, and on stopping). A restocked catch was never owned, so the never-lose rule never applies to it.
- Reveals are sized by quality: Commons get the summary line; Uncommon a small toast; Rare and better a full reveal with sound; Lunkers and Legends the long one (curator-addon.md:240). Toasts queue out of combat and game dialogs (curator-addon.md:242).
- "Ask me" and "keep everything" are options. The default exists because about 15 prompts in the first half hour was the spine's biggest fun flaw (judge-fun §2).

**Unknown IDs** are logged with zone and time (capped, K44), shown with a stable look hashed from the name (competitor-addons.md:285), and reviewed into `Data/` (forever-fishing.md:402).

### 6.2 Species and rarity

Basis: `brief.md#decided-brief-2026-12-01` (a robust rarity system); the model below is DEFAULT; pity is DEFAULT 1.

Real item quality cannot carry rarity: fishing loot is almost all Common (forever-fishing.md:18; README.md:117). No Forever drop or catch rates exist (README.md:118). So the tank assigns rarity itself, in visible layers.

| Layer | When | Source | Changes | Basis |
|---|---|---|---|---|
| Species tier I-V | curated per itemID | zone band (forever-fishing.md:156-165, L); night, day and season flags (forever-fishing.md:355-363); event fish | base production (K6) | DEFAULT |
| Weight and grade | per catch, seeded | a weight skewed low in the species range (an idea from fishing-log-addon.md:15, with our own grade names: K13) | size, score, records | DEFAULT |
| Lunker | per catch, home pages only | 0.5 % (K41); wild only, never bred (graft 17) | score 10 (Epic), records, Trophy Wall | DEFAULT |
| Sheen, mark, Hardy, temperament | per catch from the wild traits; inherited when bred | per-zone trait frequencies (§6.5) | look (§7), score, swim style | `owner-forks.md#decided-breeding-2026-12-01` |
| Quality tier | derived | the score in K14, drawn in `ITEM_QUALITY_COLORS` read at runtime (wow-progression-systems.md:10) | production ×K7, the Epic+ aura, boards | DEFAULT |
| Legend | Codex trail | one named fish per zone page (K40; §6.7) | forced Legendary, 1.5× scale, a halo, a plaque | DEFAULT |

**Readable by construction.** The resident card shows quality as its sum, for example "Rare 8 = Hefty 3 + Hardy 1 + Gleam 4". Hidden traits, carriers included, never count toward quality. They change only production (Bounty) and breeding, which the card shows in Glimmer per hour and odds, so revealing a trait never changes a fish's colour. Computed wild odds, assuming skill below 150, Hardy in 51 % and sheen in 2.5 % of wild fish: Common 78.4 %, Uncommon 18.0 %, Rare 3.0 %, Epic 0.65 % (mostly Lunkers), Legendary 0.02 %. Vibe's cosmetic 84 / 14 / 1.6 / 0.35 / 0.05 % (competitor-addons.md:157) is the baseline; here rarity changes income (competitor-addons.md:298).

**Pity: Tide's Favor** (K15; DEFAULT 1). Every counter is on screen. Pity can bias only **tank-side** rolls; the addon cannot make a species drop (wow-progression-systems.md:231). A species you lack gets an innkeeper rumour instead (§6.9).
- A new account is guaranteed a sheen by catch 12, so the first session has an "aha".
- Breeding has its own pity (K22) and a mythic floor (K17).
- Ruled out: paid rerolls, keys, caches, odds bought with Glimmer (curator-addon.md:423). Curator has no pity (curator-addon.md:23); Blizzard added Battle-Stone pity in 5.3.0 (wow-progression-systems.md:210).

**Roads to the top.** Epic: a Lunker (expected about 150 home-water catches, guaranteed by 250), or a sheen on a Prize fish. Legendary: a Legend (from Keeper 15), a bred matched mythic pair (§6.5), a sheened Lunker (rare), or the 5,000-catch backstop. The first Epic lands before the first Legend at every C (§6.4), which fixes CA's Legendary-before-Epic order (judge-fidelity §Collector's Atlas).

### 6.3 Tank, care and sulking

Basis: `owner-forks.md#decided-fish-care-2026-12-01` (never die; neglect = sulk), `owner-forks.md#decided-away-2026-12-01` (no decay); food per DEFAULT 3; timings DEFAULT.

**Where fish live.** Display chambers (rendered, eat, shed; at most 12 per chamber), the Nursery (roe and fry), and the Reserve (dormant: no needs, no production). Wild catches arrive adult. There is **no eviction**: the first slice's evict-oldest line (`REPO/AzerothAquarium/Sim/Tank.lua:29`) and its 12-fish ring rebuild in `Main.lua` are replaced by the persistent aquarium (§9).

| State | Trigger | Production | Look (3D / icon) |
|---|---|---|---|
| Content | fed (K1: 120 played min) | full | normal |
| Peckish | the 60 min after a meal ends (K2) | ×0.5 | desaturation .4, slower swim |
| Sulking | after that, until fed (K3) | ×0; growth credit and spawning pause | desaturation .85; drifts to the floor |
| Making up | the first 15 played min after a sulk | ×0.5 | colour returns |

- **Never:** death, disease, stat or grade loss, release, debt (insaniquarium-virtual-tank.md:8). My Aquarium kills after about 19 h of play (competitor-addons.md:89); Vibe starves fish on the wall clock (competitor-addons.md:162). Neither happens here.
- **Played time only, through a 1 Hz ticker** (graft 9). `C_Timer.NewTicker` (forever-api.md:408) drives the sim with the window closed. Today the tank steps only in the window's `OnUpdate` (`REPO/AzerothAquarium/UI/TankWindow.lua`), so this moves into `Adapters/Ticker`. The ticker pauses during addon restrictions and in instances (forever-api.md:311; My Aquarium pauses in instances: competitor-addons.md:92), so a dungeon never makes a fish sulk. Motion still steps per frame while the window is shown.
- **Food.** Basic food is free and unlimited, and Feed all is one click (DEFAULT 3). Premium foods cost Glimmer and are unlocked by a two-key pantry (§6.9). The addon never consumes a real item.
- **The turtle steward** (the first companion, §6.8) feeds hungry fish. It typically arrives 31-56 min in (C = 120 to C = 30), so early sulking teaches the loop and then stops being a chore.
- **One reminder**, at the first peckish fish, governed by a verbosity setting (competitor-addons.md:288). Never in combat or instances.
- **Recovery is fast** (K3), fixing the VT's multi-day depression (insaniquarium-virtual-tank.md:394).

### 6.4 Production economy and currencies

Basis: `brief.md#decided-brief-2026-12-01` (the Virtual Tank production loop); every number is provisional and DEFAULT.

**Meters.** One spendable currency, as LT proposed; Curator switched off its own second currency the day it was built (curator-addon.md:159).

| Meter | Sources (clock) | Sinks |
|---|---|---|
| **Glimmer** (spend) | catches (per catch, K11); production (played h, K6-K10); Codex one-offs (K12); orders (server day, K29); visitor gifts (K30); restocking (K11) | chambers, Nursery, Reserve, companions (§6.8); premium food at 60-300 per chamber-day; study (K21); decor at 50-5,000; talent respec at 2,000, falling to 200 over 30 days (Forever's falling fee: wow-progression-systems.md:69) |
| **Keeper XP** (progress) | catches, care, breeding, Codex, orders, visitors (K28); non-fishing activities, capped (K38) | none: levels open slots, chambers and talents |
| **Tidemarks** (deeds) | one-time account-wide feats (§6.6) | none: a track with fixed rewards |
| **Tide's Favor** (pity) | catches or clutches that miss (K15, K22) | spent automatically by each guarantee |

Rested hours are a multiplier pool, not a currency (§6.11).

**Production.** Each Content resident sheds motes worth 1-5 at the rate K6 × K7 × yield × mood per played hour. Motes sink and rest on the floor without fading; the floor holds K9, and Sweep or the gleaner collects them. A mote clicked in flight pays ×1.5 (K37). Epic and better fish lift their chamber-mates by 5 % (competitor-addons.md:298 asks for mechanical rarity). Food, rested, Kinship, sets and talents multiply, capped at ×4 (K42).

**Glimmer per played hour, as a function of C:**

`G(C, t) = C·(3 + b + r) + Σ residents [K6·K7·yield·mood]·R·Kin + Codex(t) + Orders + Visitors`

- `b` = 0..3, the band bonus (K11); `r` ≈ 1 once the display is full (restocking).
- `R` = 1.5 while fishing on rested hours (K32); `Kin` = 1.15-1.40 while fishing (K10), 1.0 when not.
- Keeper XP per hour = `C·(3.4 + r) + Codex + Orders + Feeding + Breeding + Visitors`, with non-fishing XP capped (K38).

**Where the Glimmer comes from**, in Glimmer per played hour at each point, from a throwaway calculation over K35:

| Played h | Residents (C = 40 / 80 / 120) | Catches (C = 40 / 80 / 120) | Tank (C = 40 / 80 / 120) | Codex, orders, visitors | Tank share |
|---|---|---|---|---|---|
| 0.5 | 6 / 6 / 6 | 160 / 320 / 480 | 331 / 331 / 331 | 50 / 124 / 124 | 61 / 43 / 35 % |
| 3 | 8 / 8 / 8 | 160 / 320 / 480 | 454 / 681 / 681 | 154 | 59 / 59 / 52 % |
| 10 | 8 / 10 / 10 | 200 / 400 / 600 | 669 / 1,302 / 1,302 | 154 | 65 / 70 / 63 % |
| 30 | 18 / 18 / 20 | 200 / 480 / 720 | 2,876 / 2,876 / 4,564 | 134 | 90 / 82 / 84 % |
| 60 | 20 / 26 / 32 | 240 / 560 / 840 | 5,638 / 7,329 / 11,727 | 134 | 94 / 91 / 92 % |
| 120 | 46 / 48 / 48 | 240 / 560 / 840 | 12,967 / 17,590 / 17,590 | 119 | 97 / 96 / 95 % |

**What the table says.**
- Early goals scale about 1/C: catches and Codex one-offs pay for the first upgrade.
- From about hour 30 the tank earns 82-94 % of the Glimmer, so later goals are weakly sensitive to C. Tripling C (40 → 120) moves the finish line only from 122 h to 92 h. That is the robustness the feasibility judge wanted against an unmeasured C (README.md:118).
- **Fishing keeps its place** by what it makes, not by its Glimmer share. While you fish, Kinship lifts production by 15-40 %, and rested hours are spent only while fishing. Every new resident, wild trait, page, Lunker, Legend, coin and trophy comes only from a catch. A player who stands in town earns base production and nothing new.

**Time to key goals** (played hours of fishing; day-gated items assume 2 h a day; expected value, with the pity cap in brackets):

| Goal | C = 40 | C = 80 | C = 120 |
|---|---|---|---|
| Keeper 2 (catch 1) and Elwynn page ★ | 1-2 min | 1 min | 1 min |
| First sheen (new-account pity by catch 12) | ≤ 18 min | ≤ 9 min | ≤ 6 min |
| **First upgrade:** Banded Cask, 300 Glimmer (C = 30: 22 min) | **20 min** | 14 min | 11 min |
| Keeper 5: talents and orders open | 34 min | 21 min | 15 min |
| Turtle steward (Keeper 3 slot, 300 Glimmer) | 51 min | 38 min | 31 min |
| **First rank:** Journeyman Keeper (level 10) | 4.2 h | 2.8 h | 2.1 h |
| First Epic (a Lunker or better) | 3.7 h (6.3 h) | 1.9 h (3.1 h) | 1.3 h (2.1 h) |
| Legend trails open (Keeper 15) | 11.7 h | 7.8 h | 5.8 h |
| First Legend (trail, sign, about 50 band-1 catches) | ≈ 13-15 h | ≈ 9-10 h | ≈ 6.5-7 h |
| First bred Legendary (two carriers, 3 days of care) | ≈ 10-20 played h over 1-2 weeks at any C | same | same |
| Saltreach, the second chamber | 21.7 h | 16.5 h | 13.9 h |
| Expert Keeper (level 20) | 24.2 h | 15.9 h | 11.9 h |
| Artisan Keeper (level 30) | 67.7 h | 44.6 h | 33.2 h |
| Tidal Court (fifth chamber) | 83.3 h | 71.4 h | 62.8 h |
| **Every one-time sink** (≈ 789k Glimmer) | **122 h** | **102 h** | **92 h** |
| Master Keeper (level 40) | 141 h | 91 h | 68 h |
| Level cap (50) | 250 h | 162 h | 120 h |
| Wild Legendary backstop (5,000 catches) | 125 h | 62.5 h | 41.7 h |
| Every Codex page and Paragon line | 300 h+; needs Fishing 300 on some character (forever-fishing.md:7) | | |

**Real-time targets this tuning is held to** (provisional): first upgrade ≤ 25 min at C = 40 and ≤ 30 min at C = 30; a companion inside the first hour; Journeyman inside a first long weekend; a first Epic inside the first week at 1 h a day; all one-time sinks in 2-3 months at 2 h a day.

**After the finish line**, production flows into repeatable sinks (food, study, decor, Paragon projects in R8) under the ×4 cap. The VT ran out of sinks at about 610,000 of its currency (insaniquarium-virtual-tank.md:18,387).

**Reproducibility.** These tables come from a throwaway calculation. R1 ships `tools/pacing.lua`, which drives the real `Sim/` modules headless on an injected clock with synthetic catches at C = 30/40/80/120 and regenerates this section (judge-feasibility finding 2).

### 6.5 Genetics, breeding and surplus offspring

Basis: `owner-forks.md#decided-breeding-2026-12-01` (full two-parent genetics, inherited traits, mutations); `owner-forks.md#decided-fish-care-2026-12-01` (no death, so nothing is culled); trait list, costs and pity DEFAULT (pity is DEFAULT 1). Research found no Fish Tycoon gene model (insaniquarium-virtual-tank.md:404), so this model is our own.

**Engine and data.** The genetics track's `Sim/Genetics.lua` is a generic, data-driven two-parent engine: discrete and additive loci, dominance orders, blends, per-copy mutation and "impossible" genotypes that are re-rolled, never killed. This design is a definition table in `Data/Genes.lua` (unsexed, 12 traits), plus per-zone wild frequencies. Changing traits later changes data, not the engine.

| # | Trait (on-screen name) | Inheritance | Effect | Shown at catch? |
|---|---|---|---|---|
| 1-3 | Growth I-III | additive, 0-3 each | adult weight percentile, which sets a bred fish's grade at maturity | hidden |
| 4-5 | Bounty I-II | additive, 0-2 each | production ×0.9-1.3 (K8) | hidden |
| 6 | Hardiness | Hardy dominant over Delicate | meal length ±30 min; quality +1 | yes |
| 7 | Temperament | Placid > Shoaling > Curious > Flighty > Ornery | swim style (`REPO/AzerothAquarium/Sim/Motion.lua:12-19`); Shoaling +5 % beside its own species | yes |
| 8 | Sheen | plain dominant; Gleam and Ghost recessive; one of each shows as Opaline | shine and translucency; quality +3 to +6 | when expressed |
| 9 | Mark | recessive mythic marks, one per region (Starlit first; the others TBD) | carriers glint at night; a matched pair adds +12 | as a night glint |
| 10 | Fertility | additive | clutch of 2-6 | hidden |
| 11 | Tempo | additive | growth ±1 day of care | hidden |
| 12 | Water affinity | fresh / salt / twilight, codominant | Content in a second water type | hidden |

- **Wild fish** draw traits from per-zone frequencies (curated, tunable). Starlit has a frequency of about 0.006, so about 1.2 % of wild fish carry it.
- **Revealing** a hidden trait: Study (K21, deterministic), the ray seer (one a day), or breeding evidence. Roe previews show Punnett odds for every revealed trait, and a "suggested pair" hint helps new breeders.
- **On screen** the words are trait, bloodline, lineage, carrier and study; never locus, genome, allele or sequence (judge-fidelity).

**Breeding** (all DEFAULT).
1. **Pair:** two Content adults of one species in one chamber, plus a free Nursery slot (the first comes with the Banded Cask, about 20 min in at C = 40). The courting glint teases it before then.
2. **Spawn:** free (graft 4), with odds shown first; takes 2 played h (K18). Nothing is ever staked on a roll (DEFAULT 1).
3. **Clutch:** 2-6 roe, each showing its visible traits. Hatch as many as you have free Nursery slots.
4. **Grow:** fry → juvenile → adult over 3 days of care (K19). Counting server days also blocks clock tricks (insaniquarium-virtual-tank.md:353).
5. **Pity:** after 2 clutches that missed a chosen phenotype at ≥ 25 % per roe, the 3rd contains it (K22). The mythic mark mutates only in a matching-theme chamber and is guaranteed by the 500th such roe (K17).
6. **Frail** offspring of close kin lose 15 % yield and never die; a wild catch or a guild gene gift clears it (K20).

**Where surplus offspring go** (must-answer 1).
- **Roe are not owned until hatched.** Unhatched roe are restocked into the zone's Wild Ledger (tank-side only; capped at 500 entries, K44) for +1 Glimmer and +1 XP each.
- **A grown fry needs a display or Reserve slot** to leave the Nursery. Until then it waits, as the VT's heir waits for space (insaniquarium-virtual-tank.md:237), and a waiting fry blocks further spawning. A full aquarium plus a full Reserve means no pairing; the Spawning screen says "make room to breed". Breeding is **blocked, never lossy** (CA §10).
- **Owned fish leave only by an explicit act.** Move to the Reserve (K24); Release, with a confirmation, a 24 h undo and a 30-byte pedigree stub (capped at 2,000); or Gift, which sends genes, never the fish (§6.10). Vibe's one-click wipe is the anti-pattern (competitor-addons.md:189).
- **Population stays bounded** by Nursery slots, days of care and space, never by C.

**Later (R8):** Paragons, 12 curated multi-trait targets, each with a title and a growing centrepiece (insaniquarium-virtual-tank.md:400,437); the Wildborn echo (K45), where a restocked line can return as "descendant of your line"; and kin crosses between same-body species. The feasibility judge deferred the last two for their coupling and state (judge-feasibility §Spine and grafts, condition 3).

### 6.6 Progression spine: Keeper levels, talents, Tidemarks, standing, Codex

Basis: `brief.md#decided-brief-2026-12-01` (RPG progression from WoW's systems); `owner-forks.md#decided-tank-scope-2026-12-01` (account-wide); every element DEFAULT.

**Keeper levels and ranks.** Levels 1-50 on K27, account-wide. Ranks at levels 1 / 10 / 20 / 30 / 40 (Apprentice, Journeyman, Expert, Artisan, Master Keeper) mirror the profession brackets (wow-progression-systems.md:12); level 50 is the cap. **Every level grants something listed in advance**, as trainers do:

| Level | Unlock | Level | Unlock |
|---|---|---|---|
| 2 | naming residents | 15 | Legend trails (K40) |
| 3 | companion slot 1 (turtle steward on sale) | 18 | kelp tender on sale |
| 4 | Glass Tank on sale | 20 | Expert; Twilight Grotto |
| 5 | talents (1 point a level), orders | 24 | companion slot 3 |
| 6 | murloc gleaner on sale | 25 | Wildwater Basin (plus a key, §6.8) |
| 7-8 | Reef Tank on sale (7); visitors begin (8) | 30 | Artisan; Tidal Court |
| 10 | Journeyman; Saltreach | 36 | companion slot 4; tide spirit |
| 12 | companion slot 2; Grand Basin | 40 / 50 | Master Keeper / the level cap and its title |

**Talents.** From level 5, one point a level (46 by level 50, +2 from Tidemarks). Three trees of about 30 points each, a tier per 5 points in a tree (vanilla's shape: wow-progression-systems.md:164), and fewer points than the trees hold, so a build is a choice (wow-progression-systems.md:171). Respec at 2,000 Glimmer, falling to 200 over 30 days (wow-progression-systems.md:69). Effects stay inside the tank; the addon cannot change loot (wow-progression-systems.md:231).

| Tree | Covers | Examples (one per tier) |
|---|---|---|
| Husbandry | care, growth, breeding | meals +10 % · sulk delay +10 min · +1 roe · growth −1 day once per fry · capstone: breeding pity at 2 clutches → 1 |
| Trade | production, costs, the stall | floor cap +25 % · click-in-flight ×1.6 · chamber upgrades −5 % · +1 stall slot · capstone: +3 % per complete decor set (max 15 %) |
| Lore | visitors, Codex, roll floors | +1 rumour day · visitor rolls +20 % · Prize floor pity 30 → 25 · Legend roll ×1.1 · capstone: Lunker odds +0.1 point |

**Tidemarks: the deed track** (graft 5; AL's Deeds renamed so they don't read as Blizzard's Legacy System). One-time, account-wide feats worth 1-4 Tidemarks; no deed pays twice across characters (Forever's own rule: wow-progression-systems.md:84). Credit is **retroactive** at first login where the client can tell: an account with Cooking 300/300 (forever-api.md:189) banks 4 Tidemarks at minute 0.

| Category | Deeds (Tidemarks) | Total |
|---|---|---|
| Angler | Fishing 75 / 150 / 225 / 300 on any character (1 / 2 / 3 / 4) | 10 |
| Codex | 5 / 10 / 20 / 30 species (1 / 2 / 3 / 4); 3 and 10 pages ★ (2 / 3); 3 and 10 pages ★★ (2 / 3); first Legend, 5 Legends (3 / 4) | 27 |
| Rarity | first Uncommon / Rare / Epic / Legendary (1 / 1 / 2 / 3); first Lunker (2); first sheen (1) | 10 |
| Husbandry | first hatch (2); a bred sheen (2); a 3-generation line (3); a Paragon, R8 (4) | 11 |
| Aquarium | Banded Cask / Glass Tank / Reef Tank / Grand Basin (1 / 1 / 2 / 3); each further chamber (1 × 4) | 11 |
| Collections | 10 / 20 / 30 coins (1 / 2 / 3); 5 / 15 Finds (1 / 2); 5 / 15 trophies (1 / 2) | 12 |
| Kitchen and inns | Cooking 75 / 150 / 225 / 300 (1 each); 10 nights logged out in an inn (2) | 6 |
| Explorer | fish in 10 / 20 / 30 zones (1 / 1 / 2); 5 zone themes (2) | 6 |
| Expeditions | 5 dungeon relic sets (2); 3 reputation themes (2); Nat Pagle's quest 6607 (2) | 6 |
| Seasons (yearly) | one holiday per season (1 × 4); a tournament fish (2) | 6 |
| Guild Waters | visit 5 tanks (1); host a derby (2); send a gene gift (1) | 4 |

| Tidemarks | Reward | Kind |
|---|---|---|
| 10 | **Heritage Reef** stage 1, a coral that grows with the track (201354: wow-assets.md:303), plus bubbles (165411: wow-assets.md:382) | cosmetic |
| 25 | the croaker companion (§6.8) | power |
| 40 | Reef stage 2; title "Aquarist" | cosmetic |
| 60 | +2 talent points | power |
| 80 | Reef stage 3 (coral tree 201355: wow-assets.md:302); a chamber frame trim | cosmetic |
| 100 | the finished Reef, crowned by the Great Pearl display 112666 (wow-assets.md:330); a title | cosmetic |

Power rewards count only the 99 non-seasonal, non-social Tidemarks, so Seasons never carry power (DEFAULT 4) and Trial or Veteran accounts, which cannot send (forever-api.md:287), lose nothing. The reef is the growing centrepiece idea (insaniquarium-virtual-tank.md:437).

**Standing.** There is no addon-side reputation grind; AL's daily-commission society was a calendar wall (judge-fun §3). Standing means WoW's own reputations, read as inputs that unlock decor and themes (§6.9; needs client probe P13).

**Orders** (K29; graft 18). Weekly-first: three weekly orders and one daily that banks up to three days, so a twice-a-week player loses nothing. They are derived from server time (fishing-log-addon.md:127) and drawn only from zones the account visits (an earlier The Fishing Log drew empty zones on 58 % of days: fishing-log-addon.md:137). Examples: "catch 20 fish in Westfall", "hatch a fry", "earn a page ★★". An order that expires after completion still pays (curator-addon.md:97).

**Codex** progression (pages, stars, Legends) is in §6.7.

### 6.7 Collections

Basis: `owner-forks.md#decided-catch-types-2026-12-01` (junk → decor, coins and treasure, trophy wall); `owner-forks.md#decided-beyond-fishing-2026-12-01` (exploring); Seasons per DEFAULT 4; page rules, Legends and rewards DEFAULT.

**The Codex, by zone.**
- **About 45 zone pages** (provisional), keyed by uiMapID from `C_Map.GetBestMapForUnit` (forever-api.md:270). Skill bands come from forever-fishing.md:156-165; Forever's own zones include Mount Hyjal 2482, Zephras Isle 2521, Darkspear Islands 2524, Riverglades 2548 and Shen'dralas 2652 (fishing-log-addon.md:376).
- **Self-healing** (graft 8). Each species row carries a source tag: *Sampled* (a Wowhead Forever sample), *Classic* (Classic-derived) or *Observed* (this account's catches). A Classic-only row turns optional after 150 account catches on that page without it. A species caught where the page doesn't list it gets a "Discovered here" entry. No page can dead-end on LEAD data (forever-fishing.md:16).
- **Stars.** ★ Charted: every required species caught on the page. ★★ Surveyed: each required species at Hefty or better. ★★★: the page's Legend. Rewards in K12.
- **Legends** (graft 3; K40). A Legend is a named, once-per-account resident of one of the page's **real** species, so no new item IDs are needed. Names are our own (Forever lacks Old Ironjaw and Old Crafty: README.md:132), for example *Old Brightscale*, a Raw Brilliant Smallfish 6291 of Elwynn.
  - The trail opens at Keeper 15 with the page at ★★, after the first Epic at every C (§6.4).
  - **The sign** is ID-keyed, never subzone text (localized: README.md:221). It is an innkeeper's rumour naming the page (§6.9; P11), or, if that probe fails, a Lunker caught on the page.
  - A Legend is Legendary, 1.5× scale, with a halo, a plaque and a page aura (+10 % to residents from that page in its chamber).
- **Special pages:** the Extravaganza (tournament fish), Angler's Quests (Nat Pagle's quest fish: forever-fishing.md:300-303) and Seasons (below).
- **Records** per species: best weight account-wide and per page, grade firsts, and first-catch provenance (character, page, date), after Curator's per-copy history (curator-addon.md:24). Rolled weights always carry a "rolled" badge.

| Collection | Contents | Completion and rewards | Basis |
|---|---|---|---|
| **Finds** → decor | Junk, containers and reagents. Forever has no Old Boot (forever-fishing.md:293); "waterlogged" exists only as the Waterlogged Crate 6352. Mapping: Old Teamster's Skull 6301 → skull pile 190400; Battered Chest 6356 and Tightly Sealed Trunk 20708 → chests 196976 / 196982; Stranglekelp 3820 → seaweed 200829; clams 5523 / 5524 / 7973 → clam beds 196998 / 196999; Old Wagonwheel 6455, Waterlogged Crate 6352 and Message in a Bottle 6307 → icon decor (model ID TBD from wow-assets.md §5). Item IDs: forever-fishing.md:206-207,252-253,257,260,285; decor fileIDs: wow-assets.md:286-287,291-292,300,314 | first find: an entry plus a placeable piece | `owner-forks.md#decided-catch-types-2026-12-01` |
| **Coin Hoard** | 44 Poor hero coins, 14 copper, 13 silver, 17 gold, in the range 286263-286328 (forever-fishing.md:12,112). Only 30 have fishing evidence, and which Dalaran yields them is open (README.md:131,191); the other 14 are marked "source unconfirmed" | thresholds by count, **never all 44**: 10 / 20 / 30, shown as gold piles 200137 → 200136 → 200135 (wow-assets.md:289-290,333) | `owner-forks.md#decided-catch-types-2026-12-01` |
| **Trophy Wall** | Real "N Pound" trophies at the true weight from their name (forever-fishing.md:264-278); tournament fish 19803 / 19805 / 19806 / 19808 and Tastyfish 19807 (forever-fishing.md:101-105); quest fish; Lunker, Legend and derby plaques; each species' heaviest resident as a "rolled" record; a quest 8193 win as a gold plaque (forever-fishing.md:92) | +1 % production per mounted plaque, capped at +10 % (from CA §3.3) | `owner-forks.md#decided-catch-types-2026-12-01` |
| **Visitors' Log** | every visitor seen, including those missed while away, which still leave their gift (insaniquarium-virtual-tank.md:415) | 25 XP on a first visit; set decor at 5 / 10 / all | DEFAULT |
| **Postcards** | the first visit to each zone with water | unlocks that zone's theme (§6.8) | `owner-forks.md#decided-beyond-fishing-2026-12-01` |
| **Bloodline Folio** | bred lines; Paragons in R8 | titles | `owner-forks.md#decided-breeding-2026-12-01` |
| **Seasons** | Raw Winter Squid 13755 and Raw Summer Bass 13756, each in season half the year (forever-fishing.md:361-362); holiday visitors and decor | returns yearly; **outside every completion total**, with no power (curator-addon.md:419; DEFAULT 4, fork 4) | DEFAULT 4 |

### 6.8 Tank expansion: chambers, themes, decor, companions, visitors

Basis: `brief.md#decided-brief-2026-12-01` (expand the tank in mechanics and theme; WoW assets); `owner-forks.md#decided-tank-scope-2026-12-01` (one aquarium); `owner-forks.md#decided-beyond-fishing-2026-12-01` (exploring unlocks themes); costs and gates DEFAULT.

**Chambers.** One aquarium, five chambers, each with its own water rules and look. Only the chamber on view renders (K34). Costs are LT's ×1.4, retuned for counted Kinship and rested.

| Chamber | Water and theme | Capacity by level | Cost by level (Glimmer) | Opens at |
|---|---|---|---|---|
| Brookwater | fresh, inland. Frames: Rain Barrel → Banded Cask → Glass Tank → Reef Tank → Grand Basin | 4 / 6 / 8 / 10 / 12 | — / 300 / 900 / 4,200 / 11,200 | start |
| Saltreach | coastal and open sea | 6 / 8 / 10 / 12 | 8,400 / 16,800 / 28,000 / 42,000 | Keeper 10 |
| Twilight Grotto | night and deep water; night fish ×1.25 at all hours; mythic marks mutate here | 4 / 6 / 8 | 33,600 / 50,400 / 70,000 | Keeper 20 |
| Wildwater Basin | Deviate fish, eels, elemental water | 4 / 6 / 8 | 33,600 / 50,400 / 70,000 | Keeper 25, plus a Wailing Caverns clear or 3 wild-water species |
| Tidal Court | tournament and trophy fish; the showcase | 4 / 6 / 8 | 42,000 / 56,000 / 78,400 | Keeper 30, or Keeper 20 plus any tournament fish or 5 trophies |

48 fish on display in all, plus the Nursery (1-4) and the Reserve (10-60).

**Habitat rules** (DEFAULT).
- Water class is sourced for some species only (forever-fishing.md:171-176); an unsourced species is accepted in a fresh or salt chamber without penalty until confirmed.
- A native chamber pays ×1.0. The wrong salinity can't be stocked unless Water affinity allows it, and then pays ×0.9.
- Night-only and day-only fish (Nightfin, Sunscale: forever-fishing.md:195-196) pay ×1.25 at their time of day (`C_DateAndTime.IsDayTime`: forever-api.md:266).
- There are no hygiene chores (§12 Q9).

**Themes and look.** A chamber's look stacks five layers; a zone's first visit unlocks its theme preset (postcard).

| Layer | Art | Evidence |
|---|---|---|
| Frame | WoodenNeutral nine-slice (A) → DiamondMetal → "Marine" → gold dialog border | "Marine" is listed only (wow-assets.md:258): needs client probe P7 |
| Backdrop | loading screens where a zone has one: Blackfathom 131823, The Drowned City 7963741, Darkspear Islands 8423398 | DB2 rows (wow-assets.md:351-353); drawing them with `SetTexture` is inferred (wow-assets.md:374): P7. Fallback: today's water gradient |
| Water | the 30 `ocean_h` frames, cycled | inferred (wow-assets.md:263-264): P7 |
| Light | a scene light and fog preset per chamber, plus server day or night | scene methods (forever-api.md:202) |
| Sound | ambience kits 1114 and 131153 (wow-assets.md:416-417); optional music kit 363078 played with `PlaySound(kit)`, never `PlaySoundFile` (wow-assets.md:447-449; the judge caught CA mixing them up) | DB2 |

**Decor and the Comfort budget** (K36). Each chamber level adds placement points, as housing's placement cost does (wow-progression-systems.md:14). Decor comes from Finds, coins, Codex stars, zone themes, relics, orders and the stall. Pieces load by fileID through `SetModelByFileID`, whose only Forever user wraps it in `pcall` (README.md:102), so every piece needs probe P6, with decor icons as the fallback. Decor actors count against the one 3D budget (K34).

| Set | Pieces (fileIDs: wow-assets.md:295-297,302-305,311-312,315,317,319-321) | Source |
|---|---|---|
| Westfall wreck | rowboat 190677, barrel 199713, ship's bell 200891 | Westfall postcard and page ★★ |
| Booty Bay docks | pole 189093, tackle box 189092, fish rack 189091 | derby and orders |
| Azshara reef | coral tree 201355, coral 201354, starfish 201331 | Azshara page ★★ |
| Darkshore | sea-monster carcass 201568, blue lantern 191096 | Darkshore page ★★ |
| Stranglethorn | serpent effigy 190304 | Extravaganza plaque |
| Blackfathom | naga effigy 201452 | Blackfathom Deeps relic (§6.9) |

**Companions** (graft 6). The VT's helper pets as mechanics (insaniquarium-virtual-tank.md:16,270), with our own names. Seven companions compete for four aquarium-wide slots (K25), so which ones you run is a choice. Companions never pair fish, pick roe or spend Glimmer, so the tank never plays itself (insaniquarium-virtual-tank.md:395). A companion whose display fails to load shows as an icon sprite.

| Companion (display, grade) | Job | How you get it |
|---|---|---|
| Turtle steward (sea turtle 1244, A: wow-assets.md:506) | feeds basic food to hungry fish | 300 Glimmer from Keeper 3 |
| Murloc gleaner (baby murloc 15369, DB2 only: wow-assets.md:519, P4) | collects settled motes | 1,500 from Keeper 6 |
| Croaker (frog 6296, A: wow-assets.md:501) | every 5 min, each Content fish sheds one extra mote | Tidemarks 25 |
| Kelp tender (kelp elemental 129945, DB2 only: wow-assets.md:527, P4) | Nursery: spawning −25 % time, +1 roe | 11,200 from Keeper 18 |
| Ray seer (mana ray 130113, A: wow-assets.md:514) | reveals one hidden trait a day | Codex: 10 pages at ★ |
| Makrura valet (makrura 2835, A: wow-assets.md:522) | +5 Comfort per chamber; set bonuses +5 % | 21,000 from Keeper 15, or any 3 relic sets |
| Tide spirit (water elemental 4907, A: wow-assets.md:117) | doubles visitor rolls; wards off the Lurker | 42,000 from Keeper 36 |

**Visitors** (K30). Never owned, so never at risk. Who comes is weighted by chamber theme, decor tags, food, holidays and relics; food gating visits is Neko Atsume's idea (insaniquarium-virtual-tank.md:414). The pool (displays from wow-assets.md:494-527): crabs 342 and 979, makrura 2835, frogs, the sea snake 142288 (P4), the gilgoblin 144023, the siren 4973, the naga 4763 (behind a relic), and rarely the threshadon 2836 or hydra 10898. A first visit is logged and pays 25 XP; some leave a gift.

**The Lurker at the Glass** (opt-in). A toothless shark (143835, A: wow-assets.md:512) circles for 60 s and cannot harm anything or take motes. Five clicks drive it off for a purse of Glimmer. It is the VT's opt-in raid, as a mechanic only (insaniquarium-virtual-tank.md:13).

### 6.9 World tie-ins and their client signals

Basis: `owner-forks.md#decided-beyond-fishing-2026-12-01` (all four activity groups feed the aquarium; fishing stays the centre); the specific rewards are DEFAULT; holidays per DEFAULT 4; food per DEFAULT 3.

| Activity | What it feeds | Client signal | Status |
|---|---|---|---|
| Cooking skill | **Two-key pantry** (graft 12): food tier 1-5 = the lower of the Cooking bracket (1 / 75 / 150 / 225 / 300) and the Keeper rank (Apprentice … Master), so Cooking 300 on day one opens tier 1 at once and the rest by rank. Foods: +15 % production; +60 min fed; +1 roe on the next clutch; +1 growth day once per fry; Kinship +10 points | 5th return of `GetProfessions` → `GetProfessionInfo`; refresh on `SKILL_LINES_CHANGED` (forever-api.md:181,185); Cooking 300 read in this client (forever-api.md:189) | read V; P10 |
| Cooking a fish dish | 1 free serving of a premium food (3 a day max); the real dish is only observed, never consumed | `LOOT_ITEM_CREATED_SELF` through `CHAT_MSG_LOOT` (curator-addon.md:267); Forever's wording needs client probe P10 | P10 |
| Picky eaters | a few curated species (tier IV-V) gain +25 % only on their favourite premium food; on basic food they are simply Content, never punished. This is the VT's special diets (insaniquarium-virtual-tank.md:160) as a bridge to cooking. Owned fish are never fodder | — | DEFAULT 3 |
| Resting in inns | rested accrual ×2 (K31); the home inn shows in the ledger | `IsResting`, `PLAYER_UPDATE_RESTING` (curator-addon.md:269); `HEARTHSTONE_BOUND` (curator-addon.md:270) | P9 |
| Innkeepers | once a day, a rumour names a missing species and its waters for 3 days (Curator's leads: curator-addon.md:180); catching it doubles its Codex reward. A rumour is also a Legend sign (§6.7) | `GOSSIP_SHOW` (curator-addon.md:271); identifying an innkeeper needs client probe P11 | P11 |
| Exploring zones | the first visit on the account earns a postcard: that zone's theme (backdrop, light, 1-3 decor pieces) and its visitors join the pool | `ZONE_CHANGED_NEW_AREA` plus `C_Map.GetBestMapForUnit`, re-read after a delay because zone text is stale at load (forever-api.md:269-270) | V |
| Weekly Extravaganza | the suggested guild derby slot; Tastyfish visitors; tournament fish 19803 / 19805 / 19806 / 19808 go to the Trophy Wall and are a Tidal Court key; a quest 8193 win (forever-fishing.md:92) mounts a gold plaque. **No production buff** (the fixed-window buff was FOMO: judge-fun §2) | the window is Sunday 14:00-16:00 (forever-fishing.md:91; fishing-log-addon.md:386); whether the calendar shows it is unknown (forever-api.md:18): P12; `QUEST_TURNED_IN` (curator-addon.md:258) | P12 |
| Holidays | seasonal decor, visitor variants and a chamber light preset; cosmetic, back every year, outside every total (DEFAULT 4). Example: the Lunar Festival lanterns 199855-199858 (wow-assets.md:333) | `C_Calendar.OpenCalendar` → `GetHolidayInfo` (forever-api.md:268); holiday names exist (wow-progression-systems.md:68) but dates are undecoded (wow-progression-systems.md:431): P12 | P12 |
| Quests | relics: Nat Pagle's 6607 gives an angler's tackle set; Bottles and Baubles 99143 a coin-fountain piece; Tip the Scales 97065-97067 Tidal Court plaques | `QUEST_TURNED_IN` (curator-addon.md:258); quest IDs at forever-fishing.md:59,104,113. Retroactive credit through `C_QuestLog.IsQuestFlaggedCompleted` needs client probe | V event |
| Dungeon clears | the first clear by any character gives a relic set: a theme, 2 decor pieces and a visitor. Example: Blackfathom Deeps gives the naga effigy 201452 and a siren visitor | `ENCOUNTER_END`, whose success flag can be secret (curator-addon.md:262), with the loot-a-boss fallback (competitor-addons.md:98). Encounter IDs TBD from the DungeonEncounter DB2 (README.md:216): P13 | P13 |
| Reputation | Honored with a home city gives its decor set; Exalted gives a chamber trim | the read API wasn't researched: P13. Standing labels exist (wow-progression-systems.md:134) | P13 |
| Fishing camp (Rack, Hut) | catches under the buff get a +1 grade floor (tank-side only) | aura IDs 1280341 / 1280342 [L] (fishing-log-addon.md:393); needs Fishing 140 / 300 (forever-fishing.md:9): P16, learned from logs | after v1.0 |

- **None of these is required.** Every chamber and companion also has a Glimmer-and-Keeper path, so a pure angler is never locked out (Curator's late-starter lesson: curator-addon.md:282).
- **Fishing stays the centre.** Keeper XP from these activities is capped at 25 % of a server day's XP (K38; AL §8).

### 6.10 Social

Basis: `owner-forks.md#decided-social-2026-12-01` (sharing or visiting, derbies and leaderboards in the first full version); the feature details, wire format and trust rules are DEFAULT.

**Gate (P8).** Nothing social is built on beliefs. Rung R3 starts only after `/aquarium commtest` (`REPO/AzerothAquarium/Capture/CommTest.lua`) has recorded real send results on GUILD, PARTY and WHISPER, plus a receive, from the owner and one guildmate. **Fallback if sending fails:** watch-only (receive boards, derby feeds and HELLO showcases) plus plain-text tokens and export strings. **If receiving fails too:** local boards and copyable brag text, and the panel says so plainly.

**Features (v1.0).**
- **Guild Waters panel:** guild aquarists from HELLO, their showcase, Codex count and chamber tiers.
- **Visiting:** a read-only render of a guildmate's showcase chamber, drawn by our own renderer. "View Aquarium" goes on the unit menu through `Menu.ModifyMenu` (as The Fishing Log does: fishing-log-addon.md:425).
- **Gene gifts:** the sender keeps the fish; the receiver gets a one-use donor bloodline for an outcross, and its offspring are tagged "guild cross". Owned fish never leave (`owner-forks.md#decided-fish-care-2026-12-01`).
- **Derbies:** 30 or 60 min, guild or party, opt-in, suggested on Sunday at the Extravaganza. Clocks run off server time, so starting one needs no handshake (fishing-log-addon.md:207).
- **Weekly boards:** a **podium** that scores only real-item facts (distinct species, fish count, real trophy items, coins), and a **records board** of rolled weights, always badged (graft 7).
- **Notable-catch feed:** opt-in, batched, mutable. A guild once dropped Curator over alerts it couldn't mute (curator-addon.md:248).
- **Sharing outside the addon:** a plain-text token the player pastes, which other users' addons render through a chat filter, because the server refuses custom hyperlinks (fishing-log-addon.md:424; P17) and addons cannot post in public chat (forever-api.md:288). An export string (CBOR → Deflate → Base64 with `C_EncodingUtil`: forever-api.md:289) carries a checksum that flags corruption but never locks anything (curator-addon.md:430).

**Wire format** (the wire track's `Core/Wire.lua` codec and `Adapters/Comm.lua`). One prefix, `AzAq`, within the 16-character limit; messages ≤ 255 bytes (forever-api.md:283), longer payloads in reassembled parts. Output is printable ASCII without `|`, every message type has a strict schema in both directions, and decoding never raises. Each message carries a protocol version.

| Message | Route | Size | Rate |
|---|---|---|---|
| HELLO: version, capability bits, Keeper level, chamber tiers, Codex count, opt-ins | GUILD; PARTY on joining | ~40 B | at login after 10-60 s of jitter, then ≤ 1 per 10 min |
| BOARD: the player's top 5 weekly bests, each flagged real-item or rolled | GUILD | ~200 B | at login and on change, ≤ 1 per 5 min |
| VISIT request / reply: chamber, theme, 8 decor IDs, ≤ 12 residents at ~18 B (itemID, quality, grade, sheen, temperament, trait hash, short name) | WHISPER | 12 B / ≤ 2 × 230 B | on request; ≤ 1 per 2 min per requester |
| GIFT / ACK: species, 16-character bloodline, weight, line ID, name | WHISPER; both sides opted in | ~70 / ~20 B | 3 per partner per day |
| DERBY: OPEN / ENTRY batch (≤ 5 catches at ~30 B) / END hash | GUILD, PARTY or RAID | ~40 / ~160 / ~40 B | batches ≤ 1 per 10 s |
| FEED: one notable catch (Rare or better) | GUILD, opt-in | ~40 B | batched, ≤ 1 per 2 min |

**Distributions and throttling.**
- GUILD, PARTY, RAID and WHISPER only: custom channels carry no addon messages on Forever (fishing-log-addon.md:418).
- One send budget for every route, since the limit is per prefix: 4 messages, refilling 0.8 per second (K33). That stays under the reported 10 per prefix refilling 1 per second [L] (forever-api.md:284). The Fishing Log ran 6 refilling 1.2 per second and still met "doing that too fast" errors (fishing-log-addon.md:423,435). Control messages go before data.
- Nothing is sent while an addon restriction is active (combat, encounter and others: forever-api.md:311) or inside an instance (as My Aquarium does: competitor-addons.md:355).
- Result codes (forever-api.md:282): 3 (throttled) re-queues with back-off; 11 (lockdown) waits for `ADDON_RESTRICTION_STATE_CHANGED`; 12 (offline) drops. `AreOutgoingAddonChatMessagesRestricted()` is not trusted (forever-api.md:286).
- Players are keyed as "First-Last" with no realm, because realm APIs return "" (fishing-log-addon.md:421-422).

**Trust: tamper-evident, never tamper-proof.**
- **Seed-check.** An unmodified wild roll travels with its seed inputs; a receiver recomputes weight, grade and wild traits with the same pure-arithmetic hash. A match shows "seed-checked"; a mismatch is struck out. Rolls changed by local state (pity, skill floor, camp floor, the R8 echo) and every bred fish show "self-reported".
- **Derbies run on flat water:** no skill lift, no pity, no floors. A derby weight is a pure-arithmetic hash of (the host's salt from DERBY OPEN, sender, sequence number, itemID), so every receiver recomputes it and rejects an inflated one (AL MA5, without the `bit` library). Plausibility checks borrowed from The Fishing Log: ≤ 3 catches per 3 s, a weight ceiling, catch times inside the window (fishing-log-addon.md:197-204).
- **Podiums use real-item facts only**; rolled formats award a badge, never a place (CA §12).
- **Received data never changes the receiver's collection.**
- Boards are guild-only, with no realm-wide records (fishing-log-addon.md:448). A modified client can still invent catches, and the boards say "honour system" (fishing-log-addon.md:479).

**Trial and Veteran accounts** cannot send addon messages [L] (forever-api.md:287).
- The client switches to watch-only when a real send on a route that should work (GUILD while in a guild, PARTY while grouped) fails with a code other than 3, 11 or 12. A guildless, ungrouped character simply sends nothing, which proves nothing.
- Whether such accounts *receive* is part of P8. The tank stays fully playable solo, tokens still work, and power rewards never depend on social deeds (§6.6).

### 6.11 Rested bonus

Basis: `owner-forks.md#decided-away-2026-12-01` (rested bonus while away, no decay, capped, modelled on rested XP); rates DEFAULT.

- **Accrual (K31).** 1 rested hour per 8 h logged out, or per 4 h if the character logged out resting in an inn or city (`IsResting` at logout: curator-addon.md:269; P9). The same inn rate applies online while resting and not fishing. Cap 8 rested hours, about 1.3 days in an inn or 2.7 days elsewhere. A new install starts with 4 (graft 14).
- **Effect (K32).** While you fish with rested hours left, production is ×1.5 and the motes glow; each such hour spends 1 rested hour. Like rested XP, which is spent only while earning, a rested hour is never spent standing in town. A 2 h/day player banks 2.75 rested hours a day, so is rested for all of a normal session; a marathon player runs out and sees about a third less tank income for the rest of the day.
- **WoW's framing.** Rest turned from a penalty into a bonus in WoW's beta (wow-progression-systems.md:384), with a 150 % cap (wow-progression-systems.md:385). We copy the framing: away time only ever adds.
- **Nothing else happens offline,** as in the VT (insaniquarium-virtual-tank.md:17): no hunger, no growth, no production, no decay.
- **The login ledger** sums it up, for example: "While you were away: +5 rested hours. Ondra's fry grows tomorrow if fed. Weekly orders reset Tuesday."
- **Crash safety.** SavedVariables reach disk only on logout or reload (curator-addon.md:349-355). Rolls and grants commit first, but a crash still loses catches since the last save. The ledger suggests a save after big moments; if addons can't call `ReloadUI`, a secure `/reload` button does it (curator-addon.md:353, L; P15). A crash also makes time away look longer, which the cap makes harmless.

### 6.12 Onboarding: the first 30 minutes at Fishing 1/75

Basis: `owner-forks.md#decided-tank-scope-2026-12-01`, `owner-forks.md#decided-fish-care-2026-12-01`, `owner-forks.md#decided-breeding-2026-12-01`; the beats are DEFAULT. This is the full game; its first 20-25 minutes are also the R1 owner test. R1 already has Kinship and the 4 starting rested hours that the timings assume. The Tidemarks line, premium food, talents, orders and the steward arrive in R2, and spawning in R5 (§14).

**Assumptions.** Elwynn Forest (band 1/25: forever-fishing.md:158), whose only sourced fish is Raw Brilliant Smallfish 6291 (forever-fishing.md:180, L). Fish can get away below skill 25 (forever-fishing.md:61-62, L), so plan for C ≈ 40 with C ≈ 30 as the worst case. No coins, pools or junk assumed. The owner's account reads Fishing 1/75 and Cooking 300/300 (forever-api.md:189). Skill-ups per catch are unmeasured, so no beat depends on skill.

| Time (C ≈ 40) | What happens |
|---|---|
| 0:00 | Login. The compartment button pulses (forever-api.md:242); no window pops over the game (curator-addon.md:242). One chat line: "Cooking 300 found: 4 Tidemarks; your first premium food is ready". The tank starts with 4 rested hours |
| 0:01 | First cast, seen on `UNIT_SPELLCAST_SENT` (forever-api.md:300). The Rain Barrel opens in compact mode if the player allowed it |
| 0:02 | **Catch 1.** It commits, then splashes in. "New species: +50 Glimmer. Elwynn page ★ Charted" (Elwynn lists one species). **Keeper 2.** The card shows grade, weight, the quality sum, temperament and Hardy or Delicate |
| 0:03-0:06 | Catches 2-4 fill the barrel (4/4). Each catch pulses Kinship and the fish shed faster. Motes fall; a click in flight pays ×1.5, and Sweep takes the rest |
| ~0:05-0:09 | A Hefty or better (30 % per catch) earns **page ★★** and a postcard frame for the shelf. **Keeper 3**: companion slot 1 opens |
| 0:08 onward | The barrel is full. The Keep rule restocks ordinary catches, and the trip summary ticks every 10. No prompts |
| ≤ 0:18 | **First sheen** (new-account pity by catch 12): a Gleam smallfish with a sparkle, revealed in full. It goes to the Reserve with a "Swap in?" toast |
| ~0:20 | **First upgrade:** Rain Barrel → Banded Cask, 6 slots and Nursery slot 1, for 300 Glimmer (C = 30: 0:22; C = 80: 0:14; C = 120: 0:11) |
| ~0:22 | The first fish turns **peckish**: it slows, its colour drains, and one reminder line appears. Feed all is free and pays XP |
| ~0:25 | Two Content adults **court**, with a glint between them. The tooltip: "You have a Nursery slot: spawn to start a bloodline". Spawning is free and takes 2 played hours |
| 0:30 | Where things stand: about 20 catches, 6 residents, Keeper 4, about 100 Glimmer banked, Elwynn at ★★, one sheen, a spawn possible |
| ~0:34 / ~0:51 | Keeper 5 opens talents and orders; the turtle steward (300 Glimmer) takes over basic feeding |

**What day one does not show yet:** roe hatch 2 played hours after spawning, and fry grow over 3 days of care, so genetics is a visible promise with a first payoff on day 3-4. That is intentional: the bloodline is the reason to come back.

## 7. The hybrid look and its gate

Basis: `owner-forks.md#decided-fish-look-2026-12-01` (3D creature models plus exact item icons, conditional on an in-game performance check); `brief.md#decided-brief-2026-12-01` (WoW assets); channel and fallback rules DEFAULT.

**Facts that shape it.** Forever has 8 fish-shaped models, 4 of them small-fish bodies, and no eel, squid or jellyfish creature (README.md:139; wow-assets.md:53). `ModelSceneActor` has no tint method, only desaturation, alpha, scale, spell kits and gradient masks (README.md:140). Cost per model and actor alpha are unmeasured (forever-api.md:213). Curator draws creatures with `SetModelByCreatureDisplayID` in Forever (README.md:136), which is code evidence, not client-verified for us.

**Renderer.** One `ModelScene` for the chamber on view, with actors from `CreateActorPool`; clicks and labels go through `Project3DPointTo2D` (forever-api.md:217-218). Positions update at ≤ 30 Hz and models clear on hide. Behind a **renderer interface** (graft 10): `IconRenderer` is today's mirrored-icon sprites (`REPO/AzerothAquarium/UI/TankWindow.lua`), and `ModelRenderer` is the renderer track's `UI/Renderer3D.lua`. Bench and tint results can change channels without touching the sim. The exact item icon (`C_Item.GetItemIconByID`: wow-assets.md:190) stays on cards, labels, toasts, the Codex and the Trophy Wall.

**Body map** (must-answer 3). Displays are from wow-assets.md:494-527: "A" means Curator draws it; "P4" means DB2 only and probed by `/aquarium models`. ItemIDs are from the catch catalogue (forever-fishing.md:178-207; Whimsyfin at forever-fishing.md:12; tournament fish at forever-fishing.md:101-105). Base scales are our own.

| Body (display) | Species (itemID, base scale) | Grade |
|---|---|---|
| Fish.m2 (4878) | Brilliant Smallfish 6291 (.7), Slitherskin Mackerel 6303 (.8), Sagefish 21071 (.8), Greater Sagefish 21153 (1.0), Mithril Head Trout 8365 (1.1), Rainbow Fin Albacore 6361 (1.1), Sunscale Salmon 13760 (1.2), Whitescale Salmon 13889 (1.3), Speckled Tastyfish 19807 (.9) | A |
| Frenzy blue (245) | Loch Frenzy 6317, Rockscale Cod 6362, Nightfin Snapper 13759, Glossy Mightfish 13754 (1.4), Blue Striped Racer 19803 | A |
| Frenzy yellow (7449) | Longjaw Mud Snapper 6289, Bristle Whisker Catfish 6308, Spotted Yellowtail 4603, Summer Bass 13756 | A |
| Frenzy red (15234) | Redgill 13758, Firefin Snapper 6359 | A |
| Piranha (143514) | Deviate Fish 6522, Oily Blackmouth 6358, Plated Armorfish 13890 (1.3), Rockhide Strongfish 19808 | P4 |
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
| `SetScale` | size: species base × grade (Runt .85 … Colossal 1.35; Lunker 1.5; Legend 1.5) | forever-api.md:201 |
| `SetDesaturation` | mood only: Content 0, Peckish .4, Sulking .85 | README.md:140; effect needs P3 |
| `SetAlpha` | translucency only: Ghost .55, Opaline .8 | needs client probe P3 (forever-api.md:213) |
| `SetSpellVisualKit`, or a sparkle actor that follows the fish (166027) | shine only: Gleam, Opaline, a matched mythic mark | kit IDs need P5 (wow-assets.md:72); 166027 is DB2 (wow-assets.md:388) |
| `SetAnimation` speed and motion style | temperament (Flighty 1.3, Placid .8) and species habit (`REPO/AzerothAquarium/Sim/Motion.lua:12-19`) | forever-api.md:201 |
| 2D badge: the item icon in a `WhiteIconFrame` ring tinted by quality | quality and identity, pinned with `Project3DPointTo2D` | wow-assets.md:278; forever-api.md:202 |
| Scene light and fog | chamber biome plus server day or night (no per-actor tint) | forever-api.md:202,266 |

**The gate (K34).** Today's `/aquarium bench` draws one body (display 245) at 5 / 15 / 30 actors, with a separate tint panel (`REPO/AzerothAquarium/Capture/Bench.lua`; `REPO/AzerothAquarium/Data/ModelCandidates.lua`). Before R4 builds on 3D it gains a mixed-body run with companions, a visitor, sparkles and fileID decor, because every 3D actor shares one budget. FPS against the bench baseline binds, because `C_AddOnProfiler` time likely measures script time, not draw time (an inference from judge-feasibility finding 1; needs client probe P3). `/aquarium models` confirms each P4 display loads.

**If the gate fails**, in order:
1. **Focus 3D:** actors only for the newest catch, Epic and better, Legends and the hovered fish, up to the largest count that passed; icon sprites for the rest.
2. **Icon tank:** every channel maps to a 2D equivalent (sprite size, `SetDesaturated`, alpha, a `star4` glint: forever-api.md:232; wow-assets.md:213), and the 3D model appears only on the resident card ("See in 3D", Curator's on-request pattern: curator-addon.md:301).

Step 2 departs from the decided look, so it is **Round 2 fork 5**, not a silent default.

## 8. UI screens

Basis: DEFAULT. Every popup waits out combat and game dialogs (curator-addon.md:242). Options use `Settings.RegisterCanvasLayoutCategory` (forever-api.md:241); the legacy options call is absent (README.md:152). The compartment button opens the tank (forever-api.md:242). Files stay small to avoid Lua 5.1's 200-local limit (competitor-addons.md:146).

| Screen | Purpose | Rung |
|---|---|---|
| Tank window | the chamber on view: motes, Feed all, Sweep, chamber tabs, companion bar, meters for capacity, rested hours and Tide's Favor; compact mode; Escape closes it. Grows out of `UI/TankWindow.lua` | R1 |
| Catch toast and trip summary | commit first; reveals sized by quality; "Swap in?"; the running summary | R1 |
| Resident card | item icon, name, grade, weight, the quality sum, traits (revealed or hidden), production per hour, mood, parents, origin; "See in 3D"; move, pair, release | R1 (3D in R4) |
| Codex | world → band → page; silhouettes and caught icons; stars; Legend trail with its pity bar; "next missing"; rumours | R1 v0, R2 |
| Collections | Finds and decor inventory, Coin Hoard, Trophy Wall, Visitors' Log, Postcards, Seasons | R2 |
| Keeper | level and unlock ladder, talents, Tidemarks track and Heritage Reef, orders | R1-R2 |
| Spawning grounds | pair picker with Punnett odds for revealed traits, clutch picker, Nursery, breeding pity | R5 |
| Bloodlines | pedigree, lines, (R8) Paragons | R5 |
| Supply and stall | upgrades, companions, food, decor, study; a rotating stall seeded by server date, never selling fish (the VT's daily market: insaniquarium-virtual-tank.md:10) | R2, R6 |
| Arrange | decor placement against the Comfort budget | R6 |
| Guild Waters | aquarists, visits, gene gifts, derby board and live scoreboard, weekly boards, feed toggles, watch-only notice | R3, R5, R7 |
| Login ledger | rested gained, what grows today, what reset | R2 |
| Options | render mode and cap, verbosity, popups, Keep rule, social opt-ins, debug time controls (dev builds) | R1 |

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
| Traits, costs, odds | — | `Data/Genes.lua`, `Data/Costs.lua` (the K-table) |

**SavedVariables, schema 2** (a sketch; integers only, since floats are written to 16 digits: curator-addon.md:349).

```lua
AzerothAquariumDB = {                 -- account-wide (owner-forks.md#decided-tank-scope-2026-12-01)
  schema = 2,
  capture = { ... },                  -- schema 1's evidence store, kept as is
  seed = 0,                           -- local seed for unshared rolls (visitors, stall); catch rolls hash shared facts
  clock = { played = 0, serverDay = 0, lastLogout = 0 },        -- seconds / day numbers
  wallet = { glimmer = 0 },
  keeper = { xp = 0, level = 1, talents = { [talentId] = rank }, respecFeeAt = 0 },
  tidemarks = { deeds = { [deedId] = serverDay }, claimed = { [threshold] = true } },
  pity = { [counterId] = n },         -- Tide's Favor, all visible
  rested = { centiHours = 400 },      -- 4.00 rested hours for a new install
  aquarium = {
    nextId = 1,
    chambers = { [chamberId] = { level = 1, theme = themeId, decor = { { id, x, y, layer } } } },
    residents = { [id] = { item = itemID, at = "brook" | "reserve" | "nursery",
      w = hundredthsOfLb, grade = 0, q = 0, traits = "16 base64 chars", stage = 3,
      careDays = 0, fedUntil = playedSeconds, name = nil, p1 = nil, p2 = nil,
      origin = { map = uiMapID, ts = serverTime, n = catchNo }, flags = 0 } },
    nursery = { slots = 0, roe = { ... } }, reserve = { slots = 10 },
    companions = { owned = { [companionId] = true }, slotted = { companionId } },
  },
  codex = { species = { [itemID] = { n = 0, best = { w, grade, q }, sheens = 0, first = { map, ts } } },
            pages = { [uiMapID] = { stars = 0, legend = residentId } },
            finds = {}, coins = {}, trophies = {}, visitors = {}, postcards = {} },
  orders = { weekly = { ... }, daily = { ... }, banked = 0 },
  ledgers = { pedigree = {}, restock = {}, unknownIDs = {}, catchLog = {} },   -- capped (K44)
  social = { optIn = {}, cache = { ["First-Last"] = { hello = ..., board = ..., ts = 0 } } },  -- cap 200
  settings = { render = "auto", verbosity = 1, keep = { mode = "rule" } },
}
AzerothAquariumCharDB = {             -- per character: only what is truly per character
  schema = 2, ui = { tank = { w, h, x, y } },
  skills = { fishing = { rank, max }, cooking = { rank, max } }, lastZone = uiMapID,
  loggedOutResting = false,
}
```

**Migration 1 → 2** (`SavedData.accountMigrations[2]`, `REPO/AzerothAquarium/Core/SavedData.lua:31`). It creates the new tables, keeps `capture`, and seeds the Codex from fishing catches already in `capture.catches` (counts and firsts only; the first 4 become residents). A save written by a newer schema still opens read-only (`REPO/AzerothAquarium/Main.lua:17-18`). Each later bump adds `migrations[N]` and a test.

**Size budget.** At most 124 fish (48 display, 60 Reserve, 4 Nursery, plus roe) at about 160 bytes each as Lua tables, roughly 20 KB; every ledger is capped (K44), as Curator caps every log (curator-addon.md:356) and The Fishing Log caps its tables (fishing-log-addon.md:431).

## 10. Module map

Basis: `REPO/AGENTS.md` (the sim core never calls the WoW API; clock, RNG and events are injected) and the TOC's load order, Core → Sim → Data → Adapters → Capture → UI → Main (`REPO/AzerothAquarium/AzerothAquarium.toc`). Lint keeps Core, Sim and Data pure (`REPO/.luacheckrc`). The five running tracks keep their file names, and this GDD defines only what they plug into.

| Layer | Exists today (keep) | Being built by a track (keep the name) | New in this design |
|---|---|---|---|
| `Core/` (pure) | Init (module registry), Util, EventBus, SavedData (→ schema 2), Capture | `Wire.lua`: codec, schemas, registry, parts (wire track) | `Hash` (seeded streams in pure arithmetic, no `bit`), `Codec` (bloodline ↔ base64, tokens, export checksum), `Clock` (played time, server days), `Ledger` (capped logs) |
| `Sim/` (pure) | `Motion.lua` (styles now chosen by temperament); `Tank.lua` → replaced by `Aquarium`/`Chamber` (no eviction) | `Rolls.lua` (rolls track: grade, weight, sheen, temperament, wild traits); `Classify.lua` (catch track); `Genetics.lua` (genetics track: the generic engine) | `Resident`, `KeepRule`, `Care`, `Production`, `Rested`, `Pity`, `Breeding`, `Codex`, `Keeper`, `Tidemarks`, `Orders`, `Companions`, `Visitors`, `Habitat`, `Events`, `SocialModel` (validate, seed-check, plausibility) |
| `Data/` (pure) | `ModelCandidates.lua`, `FishingSpells.lua` | `Catalog.lua` (catch track, generated); `Visuals.lua` (renderer track: the body map in §7) | `Species`, `Pages`, `Genes` (definitions for the engine), `Chambers`, `Costs` (the K-table), `Foods`, `Companions`, `Visitors`, `Decor`, `Themes`, `Deeds`, `Quests`, `Encounters` (TBD), `Holidays` (TBD), `Sounds` |
| `Adapters/` (WoW glue) | `WoWEnv.lua` | `Catch.lua` (catch track: `CATCH_CONFIRMED` / `CATCH_UNCONFIRMED`); `Comm.lua` (wire track: send budget, restrictions, result codes) | `Ticker` (1 Hz, pauses on restrictions and in instances), `Skills`, `World` (zone, resting, time, calendar), `Deeds` (quests, encounters, reputation), `Chat` (token filter) |
| `Capture/` | `Probe.lua`, `Bench.lua`, `CommTest.lua` | — | mixed-body bench stage; unknown-ID logger; catches-per-hour log (P2) |
| `UI/` | `TankWindow.lua` (becomes the frame plus `IconRenderer`) | `Renderer3D.lua` (renderer track: `ModelRenderer`) | ResidentCard, CatchToast, TripSummary, Codex, Collections, Keeper, Spawning, Bloodlines, Supply, Arrange, GuildWaters, Ledger, Options |
| `tools/` | gen, capture report | `gen_catalog.py` (catch track) | `pacing.lua`: drives the real Sim modules headless on an injected clock at C = 30/40/80/120 and regenerates §6.4 |
| `Main.lua` | bootstrap, module hooks, slash commands | — | wires `CATCH_CONFIRMED` → KeepRule → Aquarium; adds `/aquarium fast` and `/aquarium day` behind a debug flag (judge-feasibility finding 4) |

**Event flow:** `Adapters/Catch` → bus `CATCH_CONFIRMED` → `Sim/Classify` → `Sim/Rolls` (with `Data/Genes` through `Sim/Genetics`) → `Sim/KeepRule` → `Sim/Aquarium` and `Sim/Codex` → `UI` toasts. `Adapters/Ticker` → `Sim/Care`, `Sim/Production`, `Sim/Rested` each second. `Adapters/Comm` ↔ `Core/Wire` ↔ `Sim/SocialModel`.

## 11. Client gates and probes

Each probe names the command or capture that answers it and the rung that waits on it. Commands marked † exist today (`REPO/STATE.md`; `REPO/README.md`).

| # | Probe | How | Needed by |
|---|---|---|---|
| P1 | A fishing loot window: `LOOT_READY` count, `IsFishingLoot` timing, slot order, `CHAT_MSG_LOOT`, auto-loot on and off, a Luremaster stack (README.md:225-227) | capture probe † during a 10+ min fishing session | R1 working |
| P2 | Catches per hour at the owner's skill, by zone | catch log in every build | R1 tuning, then every retune |
| P3 | Render cost: mixed bodies plus decor at N actors, FPS against baseline, ModelScene clipping; actor `SetAlpha`, `SetDesaturation`, `SetScale` (forever-api.md:212-213,219) | `/aquarium bench` †, extended with a mixed-body stage | R4 |
| P4 | DB2-only displays 143514, 149177, 142288, 15369, 129945, and 12193 scaled to small-fish size (wow-assets.md:570) | `/aquarium models <ids>` † | R4 |
| P5 | `SetSpellVisualKit` kits for a sparkle; fallback, a sparkle actor using 166027 | bench tint panel † plus a kit list | R4 |
| P6 | Decor and effect fileIDs through `SetModelByFileID` (wow-assets.md:572) | a models-style fileID test | R6 |
| P7 | Loading-screen backdrops through `SetTexture`, cycling `ocean_h`, the "Marine" nine-slice (wow-assets.md:573) | texture test panel | R6 |
| P8 | `SendAddonMessage` on GUILD, PARTY and WHISPER: result codes, whisper name form, receive path; Trial and Veteran behaviour (README.md:220) | `/aquarium commtest` † by the owner and one guildmate | R3 |
| P9 | `IsResting` at logout, `PLAYER_UPDATE_RESTING`, whether the logout time survives | capture | R2 |
| P10 | Cooking read through `GetProfessions`; Forever's "You create" loot line | capture | R2 |
| P11 | How to recognise an innkeeper at `GOSSIP_SHOW` | capture at an inn | R7 |
| P12 | `C_Calendar` holidays and the Extravaganza; holiday dates (README.md:217) | capture on a Sunday and on a holiday | R7 |
| P13 | Whether `ENCOUNTER_END` success is secret; encounter IDs; a reputation read API (README.md:216) | capture after a dungeon | R7 |
| P14 | Get-away detection (`ERR_FISH_ESCAPED`: forever-fishing.md:70; fishing-log-addon.md:382) | capture below skill 25 | R2 (split from P16) |
| P15 | `ReloadUI` from addon code versus a secure `/reload` button (README.md:233) | `/aquarium reloadtest` † | R2 |
| P16 | Rack and Hut aura IDs and what they yield; needs Fishing 140 / 300 (forever-fishing.md:9) | learned from catch logs | after v1.0 |
| P17 | A pasted plain-text token turned into a link by a receiver's chat filter (fishing-log-addon.md:424) | two clients | R3 |

The owner's next session (`REPO/STATE.md`, "Next client session") already covers P1, P3, P4, P8 (if in a guild or party) and P15.

## 12. Must-answer list (1-10)

The ten items every pitch answered, answered here for the synthesis. All answers are DEFAULT (unconfirmed) except where an anchor is cited.

1. **Where do surplus offspring go?** Roe are not owned until hatched. Unhatched roe are restocked into the Wild Ledger for a token reward. A grown fry waits in the Nursery until a display or Reserve slot frees, and a waiting fry blocks spawning, so breeding is blocked, never lossy. Owned fish leave the display only by moving to the Reserve or by a confirmed Release with a 24 h undo; a gift sends genes, never the fish. Nothing is evicted (`owner-forks.md#decided-fish-care-2026-12-01`; §6.5).
2. **How is rarity assigned when nearly all loot is Common?** By the tank, in visible layers: a seeded weight grade, Lunker, sheen, a matched mythic mark and Hardy are summed into a quality score shown on the card (K14), while the curated species tier sets base production (K6). Pity is visible and covers only tank-side rolls, including breeding (K15, K22; DEFAULT 1). Legends, Lunkers and bred mythic pairs are the roads to the top (§6.2).
3. **How do about 30 species map onto the few fish bodies?** Ten displays on eight bodies (4878, three Frenzy skins, piranha, lionfish, mana ray, sea snake, shark, crab) carry 32 species, distinguished by scale, motion and the name plate. Every actor channel carries one meaning. Winter Squid and unknown fish use the item icon. The hybrid look is gated on P3-P5, with Focus 3D and then the icon tank as fallbacks; the last goes to the owner (§7; `owner-forks.md#decided-fish-look-2026-12-01`).
4. **The first 30 minutes at Fishing 1/75 in a starter zone.** Page ★ and Keeper 2 on catch 1; ★★ within minutes; a sheen by catch 12; the first upgrade at about 20 min (22 at C = 30); the first feed at about 22 min; courting at 25; no per-fish prompts (§6.12).
5. **Social: what crosses the wire, and how?** HELLO, BOARD, VISIT, GIFT, DERBY and FEED under the prefix `AzAq`. They go on GUILD, PARTY, RAID and WHISPER only, in messages ≤ 255 bytes, with a client send budget of 4 messages refilling 0.8 per second, never during restrictions, with result codes handled and names without realms. Rolls are seed-checked, podiums use real-item facts, and Trial and Veteran accounts get watch-only. Gated on P8 (§6.10; `owner-forks.md#decided-social-2026-12-01`).
6. **First playable milestone, and the ladder after it.** R1 "Living Barrel" on today's skeleton, testable at Fishing 1 in one 25-30 min session, then R2-R7 to v1.0 with social at R3. Each rung is client-loadable and has a client-verified exit (§14).
7. **The economy as a function of C.** `G(C, t) = C·(3 + b + r) + production·R·Kin + one-offs`, tabulated at C = 40 / 80 / 120 (§6.4). Catches pay for the first hours; the tank earns 82-94 % of income from hour 30, so the finish line moves only from 122 h to 92 h as C triples.
8. **Non-fishing activities.** Cooking (two-key pantry, free servings, picky eaters), inns (rested ×2, rumours), exploring (postcards and themes), holidays and the Extravaganza (cosmetic, yearly; derby slot and plaques), quests, dungeons and reputation (relic sets), each with its client signal or probe. None is required, and activity XP is capped (§6.9; `owner-forks.md#decided-beyond-fishing-2026-12-01`).
9. **How does it stay distinct from My Aquarium and the other rivals?** (DEFAULT 2)

| Rival mechanic | Azeroth Aquarium |
|---|---|
| My Aquarium: catches wait in a 12-slot bucket and the oldest is freed (competitor-addons.md:71) | no holding area for catches; the Keep rule decides at once, and owned fish (display or Reserve) never leave without a confirmed choice |
| My Aquarium: currency from care, with pearls (competitor-addons.md:106) | Glimmer from production: motes whose value scales with tier, quality and traits |
| My Aquarium: one tank of 6-10; water type only a label (competitor-addons.md:128) | five chambers holding 4-48 on display; water rules change production and stocking |
| My Aquarium: fouling, disease, death after about 19 h of play (competitor-addons.md:89) | no hygiene chores, no disease, no death: fish only sulk |
| My Aquarium: rarity is a flag on 3 species (competitor-addons.md:127); dungeon "ornaments" by boss name (competitor-addons.md:98) | layered, mechanical rarity plus genetics; relic sets keyed by encounter ID |
| Vibe: icon fish, cosmetic rarity, wall-clock starvation, an unconfirmed RESET (competitor-addons.md:157,162,189) | hybrid 3D; rarity pays; played-time needs; every destructive action confirmed and undoable |
| SuperRod: a decorative strip that ignores catches (competitor-addons.md:211) | the tank is the game |
| The Fishing Log: weights, realm records, scheduled waters (fishing-log-addon.md:15) | our own grade words feeding production; guild-only, seed-checked records; no scheduled waters |
| Curator: cases with keys, a gambling tree, no pity (curator-addon.md:23) | pity on every rare roll; nothing to open, nothing to bet |

We also keep their trade dress out: no pearls, bucket or ornaments; no Insaniquarium names; none of The Fishing Log's grade words, crowns or "specimen" (fishing-log-addon.md:470); no My Aquarium art.

10. **Sulking (neglect) and the rested bonus (away).** Sulking runs on played time only, outside combat and instances. Fed for 2 h, peckish for 1 h, then sulking with no production, recovered by any meal in 15 min; nothing is ever lost (§6.3; `owner-forks.md#decided-fish-care-2026-12-01`). Away time banks one rested hour per 8 h (per 4 h after logging out in an inn), capped at 8, and each rested hour makes an hour of fishing ×1.5 productive; nothing decays offline (§6.11; `owner-forks.md#decided-away-2026-12-01`).

## 13. Risks

| Risk | Mitigation |
|---|---|
| No fishing window has been captured (README.md:209); the catch pipeline rests on other addons' code | P1 in the owner's next session, before any tuning; R1's exit needs it |
| C is unknown (README.md:118) | the economy is written in C; every build logs C (P2); one Costs table; `tools/pacing.lua` regenerates §6.4 |
| 3D is too costly or reads badly at UI scale (README.md:141) | one actor budget (K34) on a mixed-body bench; Focus 3D; the icon tank as fork 5 |
| Comms limits: throttling, "too fast" errors (fishing-log-addon.md:435), Trial and Veteran accounts | a strict send budget, no sends in restrictions or instances, result codes acted on, watch-only, tokens |
| Scope: full genetics plus social from the start, built by AI agents for one owner | a ladder of small client-loadable rungs with client exits; the genetics engine and wire codec are already being built; R8 holds the deferred extras |
| Genetics overwhelms players | four traits visible at catch, Punnett odds for revealed traits, a suggested pair, plain words, deterministic study |
| The tank plays itself (insaniquarium-virtual-tank.md:395) | companions never pair, choose roe or spend; slots force a choice; orders and pairing need decisions |
| Fishing fades late | Kinship counted, wild-only Lunkers and Legends, catch-only collections, the activity XP cap |
| Inflation after the finish line (insaniquarium-virtual-tank.md:387) | repeatable sinks and the ×4 multiplier cap |
| Data lost in a crash (curator-addon.md:350) | commit first, save prompts, small versioned SavedVariables, P15 |
| Secret values and taint (forever-api.md:293) | `issecretvalue` guards; no protected calls in combat (forever-api.md:250) |
| Catch lists are LEAD (forever-fishing.md:16) | source tags, the 150-catch rule, "Discovered here", the unknown-ID logger |
| Localized text breaks keys (README.md:221) | everything keyed by ID; no subzone-text signs |
| `bit` is absent from the headless runtime (judge-feasibility finding 3) | pure-arithmetic hash and codec in Core |
| Day-gated features can't be checked in one sitting (judge-feasibility finding 4) | `/aquarium fast` and `/aquarium day` behind a debug flag |
| Unbounded ledgers (judge-feasibility finding 6) | caps in K44 |
| Clock exploits | growth by server day; seeded rolls |
| IP and trade dress (`REPO/AGENTS.md`) | mechanics only from Insaniquarium; ideas only from ARR or unlicensed addons; Blizzard art by path or fileID only; the Q9 list |

## 14. Milestone ladder

Every rung is **client-loadable**: `make deploy` copies `AzerothAquarium/` into the owner's AddOns folder and it runs in game. Every rung is **stub-verified at merge** (`make check`: lint plus headless tests, including a migration test whenever the schema changes). It is **client-verified only at its "Done when" exit**, through the owner's session plus `make captures` (`REPO/AGENTS.md`). Commits carry the `Decided:` trailer of the anchor each rung implements.

**R0 Evidence (exists today).**
- *In:* the skeleton, the capture probe, the icon tank window, `/aquarium models | bench | commtest | reloadtest | checklist`, `Sim/Motion`, `Sim/Tank`, and placeholder modules for the five tracks.
- *Out:* every game system: the tank still evicts its oldest swimmer and rebuilds from the capture ring, and nothing is persisted beyond evidence.
- *Client-verified already:* API presence, event registration, model widgets, Fishing 1/75, plain SENT spellIDs, own-loot detection (crafting-session capture; `REPO/STATE.md`).
- *Done when:* the owner's next session captures P1, P2, P3/P4, P8 and P15.
- *Anchors:* `brief.md#decided-brief-2026-12-01`, `owner-forks.md#decided-fish-look-2026-12-01` (the bench), `owner-forks.md#decided-social-2026-12-01` (commtest).

**R1 Living Barrel (first playable).**
- *In:* merge the catch and rolls tracks; `CATCH_CONFIRMED` → Keep rule → persistent Aquarium (Brookwater: Rain Barrel 4 → Banded Cask 6), Reserve 10, no eviction. Seeded rolls (grade, weight, sheen, temperament, Lunker), with traits stored silently through the genetics engine and `Data/Genes`. Care on played time through the 1 Hz ticker (frozen in restrictions); production with motes, click in flight, Sweep, the floor cap, Kinship (K10) and the new install's 4 starting rested hours (K31-K32; accrual comes in R2); Glimmer; Keeper levels 1-10 without talents; Codex v0 (species and the starter pages' ★ and ★★); visible pity; trip summary and toasts; schema 2 with migration and test; `/aquarium fast` and `/aquarium day` (debug); `tools/pacing.lua`. The icon renderer.
- *Out:* 3D, breeding UI (the courting glint shows; spawning waits for R5), other chambers, companions, decor, orders, rested accrual and the ledger, social, world inputs, Tidemarks, talents.
- *Gate:* none to build; P1 to call it working.
- *Done when (client-verified):* the owner fishes 25-30 min at Fishing 1/75 in a starter zone (the Banded Cask is modelled at 20 min at C = 40 and 22 min at C = 30). Each catch appears exactly once with auto-loot on and off. A Hefty or better earns ★★, a sheen arrives by catch 12, and the Banded Cask is bought without a debug grant. `/aquarium fast` shows a sulk and the recovery, `/reload` keeps everything, and `make captures` shows schema 2 residents.
- *Anchors:* `brief.md#decided-brief-2026-12-01`, `owner-forks.md#decided-tank-scope-2026-12-01`, `owner-forks.md#decided-fish-care-2026-12-01`, `owner-forks.md#decided-catch-types-2026-12-01` (routing; non-fish catches logged).

**R2 Keeper's Ledger.**
- *In:* Codex pages with source tags and self-healing; Finds as 2D decor, Coin Hoard, Trophy Wall; rested accrual (offline, inns, online resting) and the login ledger; weekly-first orders; Tidemarks with retroactive deeds and the Heritage Reef; talents from level 5; companion slot 1 with the turtle steward and gleaner; free basic food and the two-key pantry; get-away pity; save prompt; the stall.
- *Out:* 3D, breeding, other chambers, social.
- *Gate:* P9, P10, P14, P15.
- *Done when:* the owner logs out in an inn and back in; the ledger shows the rested hours and Cooking deeds are credited; the steward takes over feeding; any coin, Find or trophy caught lands in its collection; captures show it.
- *Anchors:* `owner-forks.md#decided-away-2026-12-01`, `owner-forks.md#decided-catch-types-2026-12-01`, `owner-forks.md#decided-beyond-fishing-2026-12-01` (cooking and inns), `brief.md#decided-brief-2026-12-01`.

**R3 Guild Waters.**
- *In:* HELLO, BOARD (podium and badged records), DERBY (flat water, seed-check, plausibility), FEED (opt-in), tokens with the chat filter, export strings, watch-only and local-only modes, the Guild Waters panel.
- *Out:* gene gifts (R5) and VISIT (R7).
- *Gate:* P8 and P17. *Fallback:* watch-only plus tokens.
- *Done when:* two guild accounts see each other's HELLO and boards and finish a 30-min derby, and a forced send failure flips one client to watch-only.
- *Anchors:* `owner-forks.md#decided-social-2026-12-01`.

**R4 Bodies.**
- *In:* the renderer track's `UI/Renderer3D` behind the renderer interface; `Data/Visuals` body map; channel meanings; render modes chosen by K34; "See in 3D" on the card.
- *Out:* 3D decor, visitors and the Lurker (R6); chamber backdrops and frames (R6).
- *Gate:* P3, P4, P5, with the mixed-body bench. *Fallback:* Focus 3D, then the icon tank (fork 5).
- *Done when:* the bench capture is recorded and the chosen mode holds ≤ 5 % FPS loss with a full chamber on the owner's machine.
- *Anchors:* `owner-forks.md#decided-fish-look-2026-12-01`.

**R5 Bloodlines.**
- *In:* pairing, free spawning with Punnett odds, Nursery slots, roe choice and restocking, Study, the ray seer hook, pedigree (capped), breeding pity, Frail, Reserve upgrades; gene gifts if R3 passed.
- *Out:* mythic mutation and its floor (R6, with the Twilight Grotto), Paragons, the Wildborn echo and kin crosses (R8).
- *Gate:* none new; day-gated checks use `/aquarium day`.
- *Done when:* a bred fry grows to adult in game over 3 server days (or by debug day-advance on a test build), and captures show its pedigree and pity counters.
- *Anchors:* `owner-forks.md#decided-breeding-2026-12-01`, `owner-forks.md#decided-fish-care-2026-12-01`, `owner-forks.md#decided-social-2026-12-01` (gifts).

**R6 Ecosystem.**
- *In:* Saltreach, Twilight Grotto, Wildwater Basin and Tidal Court; habitat and day/night rules; the full companion roster and slots 2-4; visitors and the log; the Comfort budget and sets (3D decor if P6 passes); chamber themes and frames; the opt-in Lurker; mythic mutation in the Grotto with its floor (K17).
- *Out:* zone postcards, relic sets, holiday decor and Legends (R7). Until R7 the Wildwater and Tidal Court keys use their Keeper-level and catch paths only.
- *Gate:* P6, P7; decor and visitors counted in K34.
- *Done when:* the owner opens Saltreach, places a set, and sees a visitor and its log entry.
- *Anchors:* `brief.md#decided-brief-2026-12-01` (expansion in mechanics and theme), `owner-forks.md#decided-tank-scope-2026-12-01`, `owner-forks.md#decided-fish-look-2026-12-01`.

**R7 Azeroth Feeds.**
- *In:* innkeeper rumours, zone postcards and themes, holidays and the Extravaganza (derby slot, plaques, Tidal Court key), quest, dungeon and reputation relics, Legend trails, VISIT, picky eaters, the activity XP cap.
- *Out:* fishing-camp floors (needs P16), Paragons, the Wildborn echo, kin crosses and the full holiday year (R8).
- *Gate:* P11, P12, P13.
- *Done when:* each hook has a capture: a rumour, a postcard, a dungeon relic, a quest relic, and an Extravaganza Sunday (or the debug clock).
- *Anchors:* `owner-forks.md#decided-beyond-fishing-2026-12-01`, `owner-forks.md#decided-catch-types-2026-12-01` (trophy and quest fish), `owner-forks.md#decided-social-2026-12-01` (visits).

**v1.0 = R1-R7.** Social is inside the first full version from R3 (`owner-forks.md#decided-social-2026-12-01`).

**R8 Paragons and Seasons (after v1.0).** Paragon lines, the Wildborn echo (capped), kin crosses, the full holiday year, fishing-camp floors once P16 is learned, and retuning from logged C. *Anchors:* `owner-forks.md#decided-breeding-2026-12-01`, `owner-forks.md#decided-beyond-fishing-2026-12-01`, DEFAULT 4 once confirmed.

## Round 2 forks for the owner

Decisions only the owner can make that remain open after synthesis. Forks 1-4 confirm the four DEFAULT (unconfirmed) items in `owner-forks.md`. Each has a recommendation; until answered, the design follows it as DEFAULT (unconfirmed).

1. **Chance, pity and gambling (DEFAULT 1).** Rolls cover grade, sheen, Lunker, traits and clutches.
   - **A. Confirm as designed** *(recommended)*: visible pity on every tank-side roll, breeding included (K15, K22, K17); Study is deterministic; no paid rerolls, caches, keys or odds for sale.
   - B. Also print exact odds beside every roll (more transparency, more UI).
   - C. Allow Glimmer rerolls of catch rolls (not recommended: it is a gamble in all but name).
2. **Distance from My Aquarium (DEFAULT 2).**
   - **A. Confirm** *(recommended)*: Glimmer from production, the Reserve, relic sets by encounter ID, no pearls, bucket or ornaments, and the §12 Q9 trade-dress list.
   - B. Stricter: also drop the Keep rule's automatic restocking (every catch asks), which brings back the prompt load the fun judge flagged.
   - C. Looser: allow shared genre terms where they read naturally.
3. **Food (DEFAULT 3).**
   - **A. As designed** *(recommended)*: basic food free and unlimited; premium foods cost Glimmer behind the two-key pantry; cooking a real dish is observed for a free serving and never consumed; picky eaters gain a bonus and lose nothing.
   - B. Basic food costs a little Glimmer, for VT-style pressure.
   - C. No premium foods (simpler; cooking then feeds only Tidemarks and visitors).
4. **Seasonal content (DEFAULT 4)**, including the two real seasonal fish, Raw Winter Squid 13755 and Raw Summer Bass 13756 (forever-fishing.md:361-362). All options keep holidays cosmetic, yearly and outside every total, and keep seasonal Tidemarks off power rewards.
   - **A. Seasonal fish live in the tank but produce no more than a tier-I Common and sit outside every total** *(recommended: they are real catches half the year, never missable, and carry no power)*.
   - B. Cosmetic only: they produce nothing.
   - C. Ordinary species with full production (LT and AL), which breaks the default's letter.
5. **The look if the bench fails** (`owner-forks.md#decided-fish-look-2026-12-01`).
   - **A. Focus 3D, then an icon tank with "See in 3D" on the card** *(recommended)*.
   - B. Fewer fish per chamber, to keep full 3D for all of them.
   - C. Icon tank only, with no 3D anywhere.
6. **Session length the economy is tuned for.** It sets day-gated pacing and how often rested covers a session.
   - A. 30 min a day.
   - B. 1 h a day.
   - **C. 2 h a day** *(recommended as the planning default; §6.4 uses it)*. Also confirm the real-time targets: first upgrade ≤ 25 min at C = 40, Journeyman about 4 h, all one-time sinks about 120 h.
7. **Order cadence.**
   - **A. Weekly-first, with one daily that banks 3 days** *(recommended: year-one WoW had no dailies, wow-progression-systems.md:18)*.
   - B. Daily-first (3 a day, LT's model).
   - C. No orders; goals come only from the Codex and Tidemarks.
8. **Test capacity for the gates.** Social and day-gated rungs need client sessions this project cannot run alone.
   - **A. The owner plus one guildmate run `/aquarium commtest` and a derby for R3; Rack and Hut catches are learned from logs until the owner reaches Fishing 140 / 300** *(recommended)*.
   - B. The owner alone, with a second account in a party.
   - C. Ship social stub-verified only until a guildmate is available (not recommended: nothing is "working" until client-verified).
