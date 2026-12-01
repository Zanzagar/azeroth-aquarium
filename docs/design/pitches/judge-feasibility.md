# Judge: feasibility

Date: 2026-12-01 · Status: verdict

**Lens.** Feasibility in the Forever client, and maintainability: API and restriction realities, the render cost of the hybrid look, addon-message limits and Trial/Veteran accounts, data without invented IDs, SavedVariables size, testability with a pure sim core and stubs, scope for an AI-built solo project, and how client-verifiable each milestone is. Fun and fidelity to the brief belong to the other judges.

**How to read.**
- `R/x.md:N` is `docs/research/x.md` line N, and `REPO/` is the repository root. Bare code paths such as `Sim/Tank.lua:29` sit under `REPO/AzerothAquarium/`. Owner decisions are cited as `owner-forks.md#decided-…`.
- **LT** is Living Tank, **CA** Collector's Atlas and **AL** Angler's Legacy. "Q n" is a pitch's must-answer item n; AL numbers them "MA n".
- My checks re-open research files and repo code, so none of them is client-verified. The only client evidence is one crafting session with no fishing window (`REPO/fixtures/captures/README.md:9`; `REPO/STATE.md:26-31`).
- [I] marks my own inference.

## Verdict

| Pitch | Score | In one line |
|---|---|---|
| Living Tank | **8** | The spine is pure sim. One spendable currency, every constant in one K-table, bounded render and save budgets, and a ladder gated on named probes. It loses points on render-budget scope and two sequencing slips. |
| Collector's Atlas | **7** | It has the most deterministic first milestone and handles the hybrid fallback most faithfully. But tank growth is gated on page stars and Legends over about 45 zone pages of LEAD data, and it has one ID-kind error. |
| Angler's Legacy | **6** | It is buildable and well cited, and it is the only one that saw the sim-timing gap. But its spine is the most client-coupled (five tracks, two currencies), its tier-A render is unbounded, and its derby hash cannot run headless. |

**Spine: Living Tank**, under the conditions in §Spine and grafts.

**Fatal flaws: none.** No pitch breaks an owner decision, a Forever constraint or the IP rules. The must-fix items are in §Fatal flaws.

**Why LT wins this lens: its complexity sits where proof is cheapest.**
- Care, production and genetics are pure Lua, so `make check` runs the real logic (`REPO/AGENTS.md:32-33`).
- **What gates tank growth:**
  - **LT:** Glimmer and Keeper level, with a Glimmer path around every activity gate (LT Q8, §7).
  - **CA:** ★★ page counts and Legends (§9.1), built from LEAD zone lists (`R/forever-fishing.md:16`).
  - **AL:** Charters that need standing earned over calendar days (§1.6, §3.6).

**Robustness to the unknown C** (`R/README.md:118`). Endgame hours from C = 40 to 120, from each pitch's own table:

| Pitch | Endgame measure | C = 40 | C = 120 | Source |
|---|---|---|---|---|
| LT | every one-time sink | 151 h | 122 h | Q7 |
| AL | rank 40, T5, Exalted, 75 Tidemarks | 134 h | 64 h | MA7 |
| CA | Keeper 30 | 160–200 h | 60–70 h | §7.3 |

LT's pacing is the least sensitive to a number nobody has measured. The same property means fishing matters less late in LT, which the other lenses will weigh.

## Cross-cutting findings (all three)

1. **The render budgets count fish, not actors.**
   - **Which part renders.** LT renders only the chamber on view, at most 12 fish (Q3), and CA only the selected basin (§5). AL never says only one wing renders; its tier A draws "every resident, companion and decor piece" once 30 actors pass (§4), and T5 holds 72 volume (§3.6).
   - **What no budget counts.** None counts helpers, visitors, sparkle actors or decor. LT has up to 6 helpers (§6.7) and decor up to 34 comfort points (K36). CA's decor budget reaches about 700 points, with 2-point pieces (§9.3).
   - **The bench.** It draws one body, display 245 (`Data/ModelCandidates.lua:71`; `Capture/Bench.lua:117-135`). It runs 5, 15 and 30 actors with no fileID decor, while LT's K34 gates on 12.
   - **The metric.** `C_AddOnProfiler` RecentAverageTime likely counts addon script time, not engine draw time [I]. So the FPS drop against the bench baseline is the number that binds.
   - **Fix:** one budget for every 3D actor, measured with the mixed body set plus decor.
2. **The pacing tables cannot be reproduced.** LT's come from "a throwaway calculation" (§3). AL lists assumptions but has no model (MA7), and CA gives a formula with ranges (§7.2). **Fix:** commit a headless pacing simulator that runs the real Sim modules on an injected clock, with synthetic catches at C = 40/80/120, and regenerates the tables.
3. **The client's `bit` library is missing from the test runtime.**
   - `bit` exists in the client (`REPO/tools/forever_globals.lua:48177`, generated locally), and lint allows it in pure code (`REPO/.luacheckrc:21-23`).
   - But `tools/lua51` prints `nil` for `type(bit)` (checked), and no stub defines it. Sim code that uses `bit` can't run headless.
   - A shim whose semantics differ from the client's would silently break cross-client recompute. LT's pure-arithmetic hash (§10 `Core/`) avoids this. The gap is fixable, not pitch-sinking.
4. **Day-gated features can't be client-verified in one sitting.** Growth, spawn cooldowns and orders run on server days (LT K18-K19; CA §10; AL §3.3, §3.5). LT's `/aquarium fast` (Q6) speeds up only the care clock. **Fix:** dev-only time controls (care ×20 and a day-advance) behind a debug flag.
5. **No module map uses the files the five tracks are filling now.**
   - The placeholders are `Sim/Rolls`, `Sim/Classify`, `Sim/Genetics`, `Core/Wire`, `Adapters/Catch`, `Adapters/Comm`, `Data/Catalog`, `Data/Visuals` and `UI/Renderer3D` (`REPO/STATE.md:7-9`; `REPO/AzerothAquarium/AzerothAquarium.toc:16-32`).
   - **Fix:** the GDD keeps those names. It defines genetics as a locus table in `Data/` that drives a generic engine, so the genetics track's work survives whichever loci are chosen.
6. **Some ledgers have no cap.** AL keeps every stocked fish's genome (MA1), and CA every released fish's provenance and lineage (Q1). LT caps pedigree stubs at 2,000 (§6.2). **Fix:** cap or aggregate every ledger.
7. **Stubs can't check CBOR → Deflate → Base64 sizes.** AL's VISIT is ≤ 960 B in 4 parts (MA5) and CA's about 300 B in 2 (§12), and both depend on real `C_EncodingUtil` output (`R/forever-api.md:289`). LT's hand-packed records (Q5, §6.5) have byte budgets pure Lua can test. **Fix:** keep `C_EncodingUtil` for export strings.
8. **Probe gaps.**
   - **Chat tokens.** All three paste plain tokens that a receiver's chat filter turns into links (`R/fishing-log-addon.md:424`, L/V). Only CA lists this as a probe (P7).
   - **Tint.** The bench's tint panel tests per-PlayerModel light (`Capture/Bench.lua:106-113`), which no variant plan uses. Keep variant channels behind a renderer interface until that result lands.

## Living Tank: 8/10

**Strong under this lens.**
- **A pure-sim spine.** Care (K1-K5), production (K6-K10) and genetics (§6.5-6.6) are pure sim, so stub tests prove them. Client risk is confined to the catch adapter, the renderer (M3) and comms (M6).
- **The simplest economy to retune.** One spendable currency, one XP track and one pity meter (Q7), and every number is defined once as a K-code (§3).
- **A bounded render.**
  - One chamber renders at a time, in one ModelScene with an actor pool (Q3; `R/forever-api.md:217-219`).
  - Each actor channel carries one meaning, with evidence or "needs client probe", and K34 picks one of three modes.
- **The most rigorous wire.**
  - Byte budgets per field, and a send budget below both shipped examples (K33; `R/fishing-log-addon.md:423`; `R/curator-addon.md:310`).
  - Result codes 3, 11 and 12 are each handled, and names carry no realm.
  - A real send result decides watch-only mode (Q5).
- **A sized save.** Residents take about 20 KB, pedigree stubs are capped at 2,000, and logs are capped (§6.2). M1 ships schema 2 with a migration and a test (Q6).
- **The most owner decisions proven in one sitting.**
  - M1 at Fishing 1 shows catch → resident, and sulking without death through `/aquarium fast` (`owner-forks.md#decided-fish-care-2026-12-01`).
  - `bench` and `commtest` ride along, and every later milestone names its gating probes (Q6, §12).
- **The crash case is handled.** A crash inflates time away, and the cap makes that harmless (Q10).

**Weak.**
- **The render budget leaves things out.** It omits helpers, visitors, sparkles and decor (finding 1). The icon-tank mode isn't flagged as a departure from `owner-forks.md#decided-fish-look-2026-12-01`.
- **M2 is gated on a probe the owner can't run yet.** P14 bundles get-away detection with the Rack and Hut aura IDs. Those need Fishing 140 and 300 (`R/forever-fishing.md:9`), and the owner reads 1/75 (`R/forever-api.md:189`; `REPO/STATE.md:28`).
- **The Wildborn echo (Q1) adds coupling.** It feeds restock history into later catch rolls: 30 days of extra state, and rolls nobody can seed-check (LT says so in Q5). Kin crosses (§6.5) add a second cross-species path.
- **A large UI.** v1.0 spans M1–M7: five chambers, a 12-locus genome with sequencing, six helpers and talents. The logic is cheap to prove headless, but every screen in §8 needs a client check.
- **Pacing and one stale cite.** Pacing comes from a throwaway calculation (finding 2). `STATE.md:24-26` is cited for lint; the fact itself holds at `REPO/.luacheckrc:2-3,38-40`.

**Citations re-opened.**
- **Held:**
  - `R/forever-api.md:283`: a 16-character prefix, 255 B.
  - `R/fishing-log-addon.md:423,435`: TFL ran 6 at 1.2/s and still got "too fast".
  - `R/curator-addon.md:310`: one refill per 1.2 s.
  - `R/forever-api.md:300`: the SENT spellID is plain.
  - `R/forever-api.md:213`: cost and alpha are unmeasured.
  - `R/wow-assets.md:513,526`: threshadon 2836 and hydra 10898 are both A.
  - `R/fishing-log-addon.md:393`: the aura IDs are L, correctly tagged "needs probe".
  - `R/forever-fishing.md:293`: no Old Boot.
  - Code: `Sim/Tank.lua:13,29`, `Main.lua:17-18`, `UI/TankWindow.lua:104-128`.
- **Stale:** the lint cite.

## Collector's Atlas: 7/10

**Strong.**
- **The most deterministic first milestone.** M0 comes first. M1's exit fits one 15–20 min session with no debug grant: a variant by catch 12 through new-account pity (§4.3), T2 after about 10 catches, ★ on catch 1, and `make captures` showing schema 2 residents (§17, Q4).
- **The most faithful hybrid fallback.**
  - Above the per-basin bench cap, fish draw as icons (§9.1).
  - "Inspect-only 3D" goes back to the owner as a fork (§13).
  - Colorway is another display of one body, the cheapest variant channel; the Frenzy skins 245, 7449 and 15234 are A (`R/wow-assets.md:497-499`).
- **Honest boards.** Podiums score only real-item facts, and received data never changes the receiver's collection (§12; `owner-forks.md#decided-social-2026-12-01`).
- **Data discipline.** Source tags and a 150-catch self-heal stop LEAD pages from dead-ending (§3.1). Coin sets never require all 44 (§3.3). Shoals keep duplicates as counts (§5).
- **Social at M3.**

**Weak.**
- **Growth is gated on data the project doesn't have.**
  - Tank tiers need ★★ counts and Legends (§9.1) across about 45 pages from Classic LEAD lists and samples (`R/forever-fishing.md:13,16`). The owner can fish only starter bands.
  - Legend signs use `GetSubZoneText` (§3.2), which returns localized text, against "keep everything keyed by ID" (`R/README.md:221`; `R/fishing-log-addon.md:390`).
  - It is also the pitch most sensitive to C.
- **M1 cuts care**, so the sulk decision isn't client-verified until M2.
- **Many currencies.** Shimmer, Ribbons and Lure Charms, plus XP and rest (§7.1), and no constants module in the map (§16).
- **An ID-kind error.** §9.2 passes 363078, 352864 and 6837 to `PlaySoundFile`, but `R/wow-assets.md:447-455` lists them as SoundKit IDs. Use `PlaySound(kit)` or the file IDs at `R/wow-assets.md:459-465`.
- **A fee staked on a roll.** The breeding fee (150 × tier, §10) is paid before a random clutch. That is a DEFAULT 1 tension, softened by breeding pity.
- **Smaller issues.**
  - Decor sits outside the render budget (finding 1), and released-fish records are unbounded (finding 6).
  - Crab 147042 is DB2-only, picked over Curator-proven skins (`R/wow-assets.md:502-505`).
  - "Uncommitted" Bench, CommTest and two Data files (§13, §16) are tracked now.

**Citations re-opened.**
- **Held:**
  - `R/forever-api.md:353`: `GetLootSlotInfo` quality is the 5th return.
  - `R/fishing-log-addon.md:431`: hundredths, base 36.
  - `R/wow-progression-systems.md:386`: the daily-reset API.
  - `R/forever-api.md:282,286,305,311`: result codes, the unreliable restriction flag, lockdown, and the restriction event.
  - `R/curator-addon.md:178`: rest at 100 per 8 h, capped at 300.
  - `R/competitor-addons.md:311`: the 200-local limit.
  - Code: `Sim/Motion.lua:50,102`, `Core/SavedData.lua:31`.
- **Failed:** `R/wow-assets.md:449-455,467` doesn't support `PlaySoundFile` with those IDs.

## Angler's Legacy: 6/10

**Strong.**
- **The only pitch that saw the sim-timing gap.**
  - Today the sim steps only in the window's `OnUpdate` (`UI/TankWindow.lua:100,113-116`), which stops when the window hides.
  - AL moves it to a 1 Hz `C_Timer.NewTicker` adapter (`R/forever-api.md:408`). That adapter pauses in combat, instances and encounters (§3.4), and hunger freezes there too (MA10).
- **Client exits.** Every milestone has a "Done when (client-verified)" exit, and M1 doubles as the fishing capture (MA6).
- **Nothing staked on spawning.** It is free, with the odds shown (§3.5).
- **Trial and Veteran accounts are covered.** They get listen-only mode and export strings (MA5).
- **Tier D already exists in code** (§4; `UI/TankWindow.lua:88,104-111`).

**Weak.**
- **The most client-coupled spine.**
  - Five tracks run side by side (rank XP, Tidemarks, standing, talents and the Codex), with two currencies and daily, weekly and monthly commissions (§1, §1.6, MA7).
  - Deeds for inns, dungeons, reputation, holidays and comms need signals nobody has probed (§1.2, MA8).
- **Rendering past the check.** Tier A is unbounded (finding 1). It builds past the measured N that `owner-forks.md#decided-fish-look-2026-12-01` requires.
- **Two untestable pieces.** The derby hash uses the client's `bit` (MA5; finding 3), and VISIT sizes depend on Deflate (finding 7).
- **M2 is a whole game.** It holds Deeds, the track to 55, talents, the Society to Honored with the Exchange, decor, coins, the trophy wall, two companions, T3, rank 20, and HELLO and CARD. Its exit, "reaches Friendly", takes about 4–5 days at an hour a day (MA6, MA7).
- **The M1 sulk goes unchecked.** M1 includes sulking, but the owner's check never exercises it. An unfed fish sulks after 30 min Peckish, and a fed one only after 2.5 h or more (MA10), with no fast clock.
- **Smaller issues.**
  - The Bloodline Ledger is unbounded (finding 6).
  - "Lantern caches" (§1.1, §1.4) don't say whether their contents are fixed.
  - "The TOC lacks a `Data\` block" is stale: `AzerothAquarium.toc:22-25` loads four Data files. The `STATE.md:24-26` lint cite is stale here too, as in LT.

**Citations re-opened.**
- **Held:**
  - `REPO/tools/forever_globals.lua:48177`: `bit` exists (see finding 3).
  - `R/forever-api.md:408`: `C_Timer.NewTicker`.
  - `R/forever-api.md:289`: `C_EncodingUtil` CBOR, Deflate and Base64.
  - `R/wow-progression-systems.md:7,82-83`: 65 points, crafting only; the track pays at 15/25/40/55.
  - `R/forever-api.md:228-232`: 2D textures can tint.
  - `R/wow-assets.md:330,382`: the Great Pearl display 112666, and bubbles 165411.
  - `R/forever-fishing.md:78-79`: the blueprints drop in BFD and Sunken Temple.
  - `R/fishing-log-addon.md:376`: Darkspear is 2524.
- **Stale:** the TOC claim, and the lint cite.

## Must-answer lists under this lens

| Q | Living Tank | Collector's Atlas | Angler's Legacy |
|---|---|---|---|
| 1 Surplus | Complete and bounded; the Wildborn echo adds state | Complete; blocked, never lossy; release records unbounded | Complete; Bloodline Ledger unbounded |
| 2 Rarity | Complete; says pity applies only to tank-side rolls | Complete; quality shown as a sum | Complete; admits early Epics and Legendaries come from pity |
| 3 Bodies | Honest grades and probes; budget counts fish only; icon mode not flagged | Most honest; step 3 goes to the owner; decor not counted | Honest probes; tier A unbounded; a second lit scene for Gilded (probe) |
| 4 First 30 min | Realistic at C 30–40; the 38-min upgrade needs a debug grant in a 15-min test | Deterministic; one sitting | Keyed to catch counts; T2 at 25–38 min |
| 5 Social | Most rigorous; seed-check called tamper-evident only | Real-item podiums; token probe listed | Complete; `bit` hash; 4-part VISIT |
| 6 Milestones | Gated on probes; P14 blocks M2 at 1/75 | Crisp exits; social at M3; no care in M1 | An exit per milestone; M2 oversized |
| 7 Economy in C | Formula and table; least sensitive to C; calculation not committed | Formula with ranges; most sensitive to C | Table; two currencies, five tracks |
| 8 Activities | Signals cited; probes flagged | Adds a V-or-probe status column | Signals cited; probes flagged |
| 9 Rivals | Complete | Complete | Complete |
| 10 Sulk and rest | Played time; crash case noted | Satiety and hopper; logout-order probe (P12) | Clock frozen in combat and instances |

## Spine and grafts

**Spine: Living Tank.** Carry LT §3 (the K-table), §6.1–6.6, §7 (one chamber rendered at a time), Q3, Q5, §10, and §12 (probes tied to milestones).

**Conditions.**
1. **One 3D actor budget** for fish, helpers, visitors, sparkles and decor, set from a mixed-body bench. FPS delta binds (finding 1).
2. **Split P14.** Get-away detection gates M2. The Rack and Hut aura IDs move to M7, or are learned from catch logs.
3. **Defer the Wildborn echo and kin crosses.** Loci become data, matching the genetics track's file (finding 5).
4. **Commit the pacing simulator** (finding 2). Keep LT's pure hash and codec (findings 3 and 7).
5. **Cap every ledger:** the restock ledger, the social cache and the unknown-ID log, as LT caps stubs (finding 6).
6. **Add dev-only time controls** (finding 4).

**Grafts.** Each one says where it attaches, and what it replaces.
- **CA §13 and §9.1: icons above the bench cap, and inspect-only 3D as an owner fork.**
  - Attaches to LT Q3's render modes, replacing the silent icon-tank mode: Focus 3D first, then the owner fork.
  - Why: it stays inside `owner-forks.md#decided-fish-look-2026-12-01`.
- **CA §16: a renderer interface (IconRenderer and ModelRenderer).**
  - Attaches to LT §10 (`UI/`, `Adapters/Render3D`).
  - Why: bench and tint results can change the variant channels without touching the sim.
- **CA §17 (M3): comms early.**
  - Attaches to LT's ladder: HELLO, BOARD and derbies move from M6 to right after M2.
  - Why: comms carry the least-verified constraints (Trial/Veteran, the throttle, the receive path), and they need a guildmate's session.
- **CA §12: podiums score only real-item facts, and received data never changes the receiver's collection.**
  - Attaches to LT Q5's BOARD and derby. The seed-check stays, as a badge only.
  - Why: rolled values are trust-based (`R/fishing-log-addon.md:479`), and leaderboards must be labelled or verifiable (`owner-forks.md#decided-social-2026-12-01`).
- **CA §3.1: Sampled, Classic and Observed source tags, plus the 150-catch self-heal.**
  - Attaches to LT's Codex zone pages (§6.10) and order draws (§6.12).
  - Why: zone lists are LEAD (`R/forever-fishing.md:16`).
- **CA Risks: an export string with a checksum, never a tamper lockout** (`R/curator-addon.md:430`).
  - Attaches to LT `Core/Codec` and Options.
  - Why: saves land only at logout or reload (`R/curator-addon.md:349-355`).
- **AL §3.4: a 1 Hz ticker adapter that pauses in combat, instances and encounters.**
  - Attaches to LT §10 Adapters, replacing window-only stepping. Motion stays per-frame while the window is shown.
  - Why: LT's played-time clocks (K1–K9) must run with the window closed.
- **AL MA10: hunger frozen in combat, instances and encounters.**
  - Attaches to LT's "Played" clock (§3), replacing "any activity".
  - Why: fish shouldn't sulk in dungeons, where the player can't tend them (`R/forever-api.md:311`).
- **AL MA6: a "Done when (client-verified)" column.**
  - Attaches to LT's ladder (Q6), next to "Gate".
  - Why: each milestone gets an explicit client exit.

## Fatal flaws

**None.** Fix each of these before a slice builds on it:
1. **AL §4, tier A:** cap 3D at the measured N.
2. **AL MA5:** keep `bit` out of `Core/` and `Sim/`.
3. **CA §9.2:** stop passing SoundKit IDs to `PlaySoundFile`.
4. **CA §10:** make spawning free, and charge only for deterministic choices (DEFAULT 1).
5. **AL §1.4, "Lantern caches":** give them fixed, shown contents (DEFAULT 1).
6. **For the synthesis (outside this lens):** LT §6.13 and AL §3.2 give the real seasonal fish (Winter Squid, Summer Bass) production power, while CA §3.3 keeps them out of totals. DEFAULT 4 is the owner's call.

## What I checked

- **Read in full:** the three pitches; `docs/design/brief.md`, `owner-forks.md`, `R/README.md`, `REPO/STATE.md`, `REPO/AGENTS.md`, `REPO/.luacheckrc`, `REPO/Makefile` and the TOC; `Main.lua`, `Sim/Tank.lua`, `Sim/Motion.lua`, `Core/SavedData.lua`, `UI/TankWindow.lua`, `Capture/Bench.lua`, `Capture/CommTest.lua` and the placeholder modules.
- **Read at each cited range:** `R/forever-api.md`, `fishing-log-addon.md`, `curator-addon.md`, `competitor-addons.md`, `wow-assets.md`, `forever-fishing.md` and `wow-progression-systems.md`.
- **Ran:** `tools/lua51/bin/lua` on `print(type(bit))`, which printed `nil`; a `grep` for `BENCH_DISPLAY_ID`; `git status`; and `git log` on the bench and data files.
