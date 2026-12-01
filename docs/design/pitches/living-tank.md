# Pitch: Living Tank
Date: 2026-12-01 · Status: pitch (all non-owner items are proposals)

**Spine: ecosystem, care and genetics first.** The fish you really catch move into a living tank. Fed, content fish shed Glimmer that you collect. Helpers take over the chores, visitors drop by, and new chambers open up, each with its own water. Two-parent breeding turns wild catches into bloodlines. Progression is what the tank becomes.

**How to read.**
- `file:line` cites `docs/research/<file>` and inherits that document's tier: V verified, L lead, I inferred. `README.md` is the research index.
- Owner decisions are cited as `owner-forks.md#decided-…`. "DEFAULT n" means owner-forks.md's unconfirmed default n.
- Every number is provisional and is defined once, in §3 (K-codes). "needs client probe" marks a client claim with no research backing. Nothing here is client-verified yet (README.md:8).
- Q1–Q10 are the numbered items in the Must-answer list.
- Mechanics are borrowed from Insaniquarium only. No name, character or look ships, and the names below are our own.

## 0. The pitch on one screen

- **Catch, then stock.** Each fishing catch is detected passively (forever-api.md:7) and rolled into an individual fish: a weight grade, a quality tier, a temperament and a hidden genome. Rolls are seeded, so a reload cannot reroll them. You stock the fish, or restock it to the wild for a small reward.
- **Feed, shed, collect.** Fed fish shed Glimmer motes that sink to the floor. Click them, sweep them up, or let a helper gather them; this is the Insaniquarium production loop, mechanics only (insaniquarium-virtual-tank.md:7-8,336). Neglected fish sulk and stop shedding. They never die.
- **Breed, select, found lines.** Two adults of a species, or of close kin, spawn a clutch of roe. You hatch what you have room for and raise the fry over real days of care. Rare alleles lead to Legendary fish and named Paragon lines.
- **The tank grows.** One account-wide aquarium has five chambers: fresh, coastal, twilight, wild and tidal. Each has its own water rules, decor budget, helpers and visitors. You start with a Rain Barrel at minute 0 and can reach 48 residents in about 120–150 h.
- **Azeroth feeds it.** Cooking unlocks foods, inns bank a rested tank, and exploring unlocks themes. Holidays and the Extravaganza bring events. Dungeons and quests unlock relic sets and visitors.
- **Guild waters.** Visit guildmates' tanks, trade genes (never fish), and run derbies and weekly boards. Everything travels over GUILD, PARTY, RAID or WHISPER.

## 1. Pillars

1. **Every fish is one you caught.** Residents come from real catches or are bred from them. Species are curated item IDs (forever-fishing.md:21). Nothing is sold, and no fish is invented.
2. **The tank is alive.** It eats, produces, sulks, hosts visitors and obeys its water. The player's craft is a balanced ecosystem, not a wallet.
3. **Bloodlines are the long game.** Two-parent genetics drives everything after the first week (owner-forks.md#decided-breeding-2026-12-01). Rarity is mostly bred, not rolled.
4. **Kind by design.** Nothing owned dies or decays. Nothing leaves without an explicit choice that can be undone. Away time is a bonus, luck has a floor, and nothing is a gamble (DEFAULT 1).
5. **Azeroth feeds the water.** Fishing stays the centre (owner-forks.md#decided-beyond-fishing-2026-12-01). Other activities are inputs, never requirements for basic play.

## 2. Owner decisions honoured

| Decision | Where |
|---|---|
| One account-wide aquarium (owner-forks.md#decided-tank-scope-2026-12-01) | One aquarium of 5 chambers in `AzerothAquariumDB`. Per character: layout, skill reads and last zone only (§10) |
| Owned fish never die; neglect = sulk (#decided-fish-care-2026-12-01) | Q10, §6.3. No death, disease, eviction or forced release; a full aquarium blocks breeding (Q1) |
| Hybrid look, conditional on a perf check (#decided-fish-look-2026-12-01) | Q3: a body map, one meaning per actor channel, and a benchmark that picks one of 3 render modes |
| Rested bonus while away, no decay (#decided-away-2026-12-01) | Q10: played-time clocks only, and a rested pool that banks offline (faster in inns) |
| Social from the start (#decided-social-2026-12-01) | Q5. Social is inside v1.0 on the ladder (Q6) |
| Junk → decor, coins/treasure, trophy wall (#decided-catch-types-2026-12-01) | §6.10, re-mapped to what Forever actually has |
| Cooking & inns, zones, holidays & Extravaganza, quests/dungeons/rep (#decided-beyond-fishing-2026-12-01) | Q8, each with the client signal that detects it |
| Full two-parent genetics (#decided-breeding-2026-12-01) | §6.5–6.6. This is our own model: research found no Fish Tycoon gene model (insaniquarium-virtual-tank.md:404) |
| DEFAULTs 1–4 | Pity and no gambling (Q2); distinct from My Aquarium (Q9); free basic food (§6.3); seasonal content returns yearly and carries no power (§6.13) |

## 3. Provisional constants (K)

**Clocks.** There are three:
- **Played:** logged-in time, any activity.
- **Per catch.**
- **Server day:** `GetServerTime` and the daily reset (forever-api.md:267).

Day-gated items assume 2 played hours per server day. The pacing figures come from a throwaway calculation over these constants; tune them here only.

| K | Constant | Value |
|---|---|---|
| K1 | Meal ("Fed") | lasts 120 played min; Hardy +30, Delicate −30 |
| K2 | Peckish | the next 60 played min; production ×0.5 |
| K3 | Sulking | production ×0, and growth and spawning pause. After a meal, ×0.5 for 15 played min, then content |
| K4 | New arrival | arrives fed for 20 played min |
| K5 | Day of care | the fish was content for at least 30 played min in that server day |
| K6 | Base production, Glimmer per played h (content adult, Common, neutral genes) | species tier I 40 · II 60 · III 90 · IV 130 · V 180 |
| K7 | Quality multiplier | Poor 0.8 · Common 1.0 · Uncommon 1.2 · Rare 1.45 · Epic 1.75 · Legendary 2.2. Epic and above also give +5 % to their chamber-mates |
| K8 | Yield genes; life stage | ×0.9 to ×1.3; fry 0, juvenile 0.5, adult 1 |
| K9 | Floor cap with no collector | 4 played h of production. After that, shedding pauses; nothing is lost |
| K10 | Kinship | a catch of a species you house gives its residents +10 % for 30 played min, stacking to +50 % (left out of the pacing tables) |
| K11 | Catch Glimmer | 3 per fish, +1/+2/+3 in zone bands ≥55/≥130/≥205; 1 per non-fish catch; +5 on each of the first 10 catches ever |
| K12 | Codex rewards | new species +50 Glimmer and 60 XP; new zone +10; zone page complete 50 / 300 / 600 Glimmer and 100 / 300 / 600 XP (starter / mid / high zone) |
| K13 | Grades below effective skill 150 | Runt 15 % · Slight 25 % · Sound 30 % · Hefty 22 % · Prize 6 % · Colossal 2 %, worth 0/1/2/3/5/7 points. Skill 150 removes Runt, 225 removes Slight, and 300 doubles Prize and Colossal |
| K14 | Quality score and tiers | score = grade + yield (0–4) + Hardy 1 + sheen (Gleam 4, Ghost 6, Opaline 3) + mark (mythic pair 12, carrier 1). Poor 0 · Common 1–4 · Uncommon 5–6 · Rare 7–9 · Epic 10–12 · Legendary ≥13. Simulated wild odds: 2.8 / 77.0 / 14.9 / 5.0 / 0.29 / 0.016 % |
| K15 | Tide's Favor (pity) | Prize or better within 30 catches of a species; a sheen within 300 catches; Epic+ within 400; Legendary within 5,000 |
| K16 | Genome size | 12 loci × 2 alleles × 4 bits = 12 bytes, 16 base64 characters |
| K17 | Mutation | 1 % per allele copy. A mythic allele appears in 0.2 % of roe spawned in a chamber with the matching theme |
| K18 | Spawning | clutch 2–6 roe (fertility genes); takes 2 played h. A parent waits 2 server days between spawns, 7 if it carries a mythic pair |
| K19 | Growth | fry → juvenile: 1 day of care; → adult: 2 more (tempo genes ±1) |
| K20 | Inbreeding | offspring of parents who share a parent are Frail: −15 % yield, never lethal |
| K21 | Sequencing (reveal 1 locus) | 40 Glimmer × species tier; the mythic locus costs 200 |
| K22 | Restock | 2 Glimmer + 5 XP per fish or roe; starts a 30-day Wildborn echo (Q1) |
| K23 | Nursery slots | 1 free with Brookwater L2; then 1,500 / 6,000 / 18,000 |
| K24 | Reserve slots | 10 free; +10 each at 1,000 / 3,000 / 8,000 / 16,000 / 30,000 (60 max) |
| K25 | Helpers 1–6 | cost 800 / 2,400 / 7,000 / 16,000 / 30,000 / 50,000; each slot opens at Keeper level 3 / 8 / 14 / 20 / 28 / 38 |
| K26 | Chambers | see §7. All one-time sinks total ≈ 616,000 Glimmer |
| K27 | Keeper XP to next level | 25 + 12·L^1.5. Cumulative: L10 1,558 · L20 8,531 · L30 23,409 · L40 48,039 · L50 83,967 |
| K28 | Keeper XP sources | catch 3 (+1 per grade above Sound) · feeding 1 (30 per played h max) · spawn 20 · hatch 15 · fry grows up 50 · first visit of a visitor 25 |
| K29 | Orders | daily 3 × (40 Glimmer, 40 XP); weekly 2 × (250, 200). Up to 3 days or 2 weeks bank; 1 free reroll a day |
| K30 | Visitors | a roll every 20 played min per chamber. Each stays 30–60 min; 1 in 3 leaves a gift (20–100 Glimmer or decor) |
| K31 | Rested accrual | 1 rested hour per 6 h logged out. Every 3 h if you logged out resting (inn or city), and the same rate online while resting and not fishing. Cap 8 |
| K32 | Rested effect | production ×2 while rested hours remain; each played hour uses 1 |
| K33 | Comms | prefix `AzAq`; at most 240 bytes per message. Client send budget: 6 messages, refilled at 1 every 1.5 s. Nothing sent in combat or instances |
| K34 | Render gate | Full 3D if 12 actors cost ≤ 1.0 ms/frame (RecentAverageTime) and ≤ 5 % FPS. Otherwise Focus 3D, with the largest K ≥ 3 that fits. Otherwise the icon tank |
| K35 | Pacing assumptions (used by the calculation) | Average resident base by played hours: 40 (under 5 h), 55 (5–20), 80 (20–60), 110 (60–150), 140 after. Quality ×1.03 / 1.10 / 1.25 / 1.45 / 1.65 and yield ×1.0 / 1.0 / 1.08 / 1.15 / 1.22 over the same bands. Zone-band bonus +0 before 10 h, +1 to 40 h, +2 to 120 h, +3 after. Uptime 0.85 before the first helper, 0.98 after. Codex one-offs 50 / 30 / 15 Glimmer per h (under 20 h / under 100 h / after). Orders from Keeper 5; visitor gifts 30 per h from Keeper 8 |
| K36 | Comfort (decor budget) | 10 / 16 / 22 / 28 / 34 points per chamber level. A piece costs 1 (small), 2 (medium), 4 (large) or 8 (centrepiece). Using at least 80 % of the budget raises the mood floor by 10 %; a complete 3-piece theme set gives +5 % production in that chamber |

## Must-answer list

### 1. Where do surplus offspring go?

- **Offspring are not owned until you make room.**
  - Spawning needs a free Nursery slot (K23).
  - A clutch of 2–6 roe shows each roe's visible traits.
  - You hatch as many as you have free Nursery slots. Hatched fry are owned and permanent.
- **Unhatched roe are restocked, never destroyed.**
  - They enter the zone's Wild Ledger. This is tank-side only: the addon cannot touch real loot.
  - Each pays K22.
  - A 30-day **Wildborn echo** starts: 3 % of your later tank-side rolls for that species in that zone take half their genome from the restocked line, and are labelled "descendant of your line". This mechanic is our own [I].
- **A grown fry needs a display or Reserve slot to leave the Nursery.**
  - Until it has one, it waits in the Nursery, as the Virtual Tank's heir waits for space (insaniquarium-virtual-tank.md:237).
  - A waiting fry blocks further spawning.
  - A full aquarium plus a full Reserve means no pairing at all.
  - Nothing is ever evicted. The first slice's evict-oldest rule (`AzerothAquarium/Sim/Tank.lua:29`) is removed.
- **Owned fish leave only by an explicit act.** There are three exits:
  - **Move to the Reserve** (K24). Reserve fish are dormant: no needs, no production.
  - **Release.** It asks for confirmation and can be undone for 24 h. Afterwards a 30-byte pedigree stub remains. Vibe's one-click wipe is the anti-pattern (competitor-addons.md:189).
  - **Gift.** You send genes, not fish (Q5).
- **Why the population stays bounded.** Births are gated by Nursery slots, by days of care (K18-K19) and by space, not by C. Restock rewards stay small, so selective hatching is a choice, not a farm.

### 2. How is rarity assigned when nearly all fishing loot is Common?

Item quality is ignored, because fishing loot is almost all Common (forever-fishing.md:18; README.md:12). The tank assigns rarity in layers.

| Layer | When | Source | What it changes |
|---|---|---|---|
| Species tier I–V | curated per itemID | Zone band (forever-fishing.md:158-163, L); pool-only, night, day and season flags (:355-363); event fish (:101-104). A Bloated catch counts as its parent species with an Uncommon floor (:10, :246 [I]) | base production (K6), Codex XP |
| Weight → grade | per catch, seeded | A low-skewed weight within the species range, an idea from The Fishing Log (fishing-log-addon.md:15). Our own grade names (K13). Fishing skill lifts the floor, never the ceiling (fishing-log-addon.md:63). Trophy items keep the weight in their name (competitor-addons.md:286) | size, score, records |
| Sheen, mark, temperament | per catch, from the wild genome | allele frequencies per zone (K14, §6.5) | look (Q3), score, swim style |
| Genome | wild roll or inheritance | 12 loci (§6.5) | yield, vigor, fertility, tempo, water affinity, mythic alleles |
| Quality tier | derived | score → Poor…Legendary (K14), drawn in `ITEM_QUALITY_COLORS` read at runtime (wow-progression-systems.md:10) | production multiplier and the Epic+ aura (K7); Codex "best"; boards |

- **Wild odds (simulated, K14):** Common 77.0 %, Uncommon 14.9 %, Rare 5.0 %, Epic 0.29 %, Legendary 0.016 %. Vibe's 84 / 14 / 1.6 / 0.35 / 0.05 % (competitor-addons.md:157) is the baseline, except that here rarity changes income.
- **Pity (Tide's Favor, K15) applies only to tank-side rolls.** The addon cannot make a species drop, so a missing species gets an innkeeper rumour instead (Q8). The pity meter is always visible.
- **Breeding is the main road to the top.** Two carriers of the Starlit mark give 25 % Starlit-pair roe. A Starlit pair with any grade above Runt scores 13 or more, which is Legendary.
- **Seeded rolls.** Each roll is a pure-Lua hash of (name, itemID, catch server time, catch number, slot index). That makes rolls reload-proof (commit first, animate second: curator-addon.md:233-238) and lets guildmates recompute them (Q5).
- **Ruled out:** paid rerolls, keys, and odds bought with Glimmer.

### 3. How do ~30 species map onto the few fish bodies?

Forever has 8 fish-shaped models, 4 of them small-fish bodies. No eel, squid or jellyfish creature exists, and actors have no tint method (README.md:139-140). So species share bodies, and every per-actor channel carries exactly one meaning.

**Body map.** Displays are from wow-assets.md:494-527. "A" means Curator draws it; "probe" means DB2 only.

| Body (display) | Species (itemID, base scale) | Asset evidence |
|---|---|---|
| Fish.m2 (4878) | Brilliant Smallfish 6291 (.7), Slitherskin Mackerel 6303 (.8), Sagefish 21071 (.8), Greater Sagefish 21153 (1.0), Mithril Head Trout 8365 (1.1), Rainbow Fin Albacore 6361 (1.1), Sunscale Salmon 13760 (1.2), Whitescale Salmon 13889 (1.3), Speckled Tastyfish 19807 (.9) | A |
| Frenzy blue (245) | Loch Frenzy 6317, Rockscale Cod 6362, Nightfin Snapper 13759, Glossy Mightfish 13754 (1.4), Blue Striped Racer 19803 | A |
| Frenzy yellow (7449) | Longjaw Mud Snapper 6289, Bristle Whisker Catfish 6308, Spotted Yellowtail 4603, Summer Bass 13756 | A |
| Frenzy red (15234) | Redgill 13758, Firefin Snapper 6359 | A |
| Piranha (143514) | Deviate Fish 6522, Oily Blackmouth 6358, Plated Armorfish 13890 (1.3), Rockhide Strongfish 19808 | probe |
| Lionfish (149177) | Whimsyfin 251524, Keefer's Angelfish 19805, Dezian Queenfish 19806 | probe |
| Mana ray (130113), scaled to .35 | Spinefin Halibut 8959 (the flatfish stand-in) | A |
| Sea snake (142288) | Stonescale Eel 13422, Lightning Eel 13757 (the eel stand-in, wow-assets.md:53) | probe |
| Shark brown (12193), scaled small | Large Raw Mightfish 13893 | A, but the look needs a probe |
| Crab vermilion (1938) | Darkclaw Lobster 13888 (walks the floor) | A |
| item icon only | Winter Squid 13755 (icon 133899: wow-assets.md:151); any unknown or new fish, with a stable look hashed from its name (an idea from My Aquarium: competitor-addons.md:285) | — |

**One meaning per channel.**

| Channel | Meaning | Evidence |
|---|---|---|
| Display and skin | species body (fixed) | forever-api.md:200 |
| `SetScale` | size: species base × grade (Runt .85 … Colossal 1.35) | forever-api.md:201 |
| `SetDesaturation` | mood only: content 0, peckish .4, sulking .85 | README.md:140 |
| `SetAlpha` | translucency only: Ghost .55, Opaline .8 | needs client probe (forever-api.md:213) |
| `SetSpellVisualKit`, or a sparkle actor that follows the fish (166027) | shine only: Gleam, Opaline, and a mythic mark pair | kit IDs need a client probe (wow-assets.md:72); 166027 is DB2 (wow-assets.md:388) |
| `SetAnimation` speed | temperament: Flighty 1.3, Placid .8 | forever-api.md:201 |
| Motion style (`AzerothAquarium/Sim/Motion.lua:12-19`) | temperament plus species habit | existing code |
| 2D badge: the exact item icon in a `WhiteIconFrame` ring tinted by quality | quality tier and identity, placed with `Project3DPointTo2D` | wow-assets.md:278; forever-api.md:202,218 |
| Scene light and fog | chamber biome plus server day or night (no per-actor tint) | forever-api.md:202,266 |

**Budget.**
- Only the chamber on view renders, and chambers hold at most 12 fish.
- There is one `ModelScene` per view, with an actor pool (forever-api.md:217-219).
- Fallback modes, picked by the K34 benchmark:
  - **Full 3D.**
  - **Focus 3D:** actors only for the newest catch, Epic+ fish and the hovered fish; icon sprites for the rest.
  - **Icon tank:** today's renderer (`AzerothAquarium/UI/TankWindow.lua:104-128`). Each channel maps to a 2D equivalent: sprite size, `SetDesaturated` (forever-api.md:232), alpha, a `star4` glint (wow-assets.md:213), and the quality ring. Full 3D appears only on the resident card ("See in 3D", the Curator pattern: curator-addon.md:301).

### 4. The first 30 minutes at Fishing 1/75 in a starter zone

- **Assumptions.** Elwynn (band 1/25: forever-fishing.md:158). Its only sourced fish is Raw Brilliant Smallfish 6291 (:180, L).
- **Catch rate.** Fish get away below skill 25 (forever-fishing.md:61-62, L), so plan for C≈40, with C≈30 as the worst case. Assume no coins, pools or junk.
- **Account facts.** The account already reads Cooking 300/300 (forever-api.md:189).

| Min (C≈40) | What happens |
|---|---|
| 0:00 | Login. The compartment button pulses (forever-api.md:242); no window pops over the game (curator-addon.md:242-246). One chat line, at verbosity "Some": "Cooking 300 found: 5 tank foods unlocked". The foods cost Glimmer, so they matter only after the first upgrade |
| 0:01 | First cast, seen on `UNIT_SPELLCAST_SENT` (plain spellID: forever-api.md:300). The Rain Barrel opens in compact mode if the player has allowed it. Get-aways add +1 to the Tide's Favor meter. Detecting them needs a client probe (fishing-log-addon.md:382) |
| 0:02 | First catch. The fish is committed, then a splash and the icon dives in. "New species: +50 Glimmer, +60 XP; Elwynn page opened" (K12), plus the +5 tutorial bonus (K11). Its card shows its grade, weight, quality and 2 visible traits (temperament, vigor), with "10 traits unsequenced" |
| 0:04–0:07 | Catches 2–4. The barrel is full (4/4). Each fish sheds a mote about every 90 s (K6: 40/h). Click a mote, or use **Sweep** |
| ~0:09 | Catch 5 brings an offer card: **Swap** (shown against your weakest fish) or **Restock** (K22). You can set a default, such as "auto-restock unless better" |
| ~0:11 | Keeper level 2 (K27): naming and the Codex unlock |
| 0:15–0:20 | A Prize-grade smallfish (expected by about catch 12; pity guarantees it by catch 30) completes the Elwynn page: +50 Glimmer, +100 XP, and a postcard frame for the decor shelf |
| ~0:22 | The first fish turns peckish. It slows, its colour drains, and the card shows "hungry". **Feed** is free (DEFAULT 3) and pays +1 XP per fish |
| ~0:25 | Two content adults start "courting" (a glint between them). The tooltip reads: "Pairs need a Nursery: the barrel upgrade adds one" |
| 0:27 (C=80) / 0:38 (C=40) / 0:42 (C=30) | First upgrade: Rain Barrel → Banded Cask, 6 slots and Nursery slot 1, for 350 Glimmer. The first spawn can start now. Roe arrive 2 played h later, and fry grow up over 3 days of care |
| 0:30 | Where things stand at C=40: about 20 catches, 4 residents, about 250 Glimmer, Keeper level 3, and one zone page done. Nothing day-gated has matured: genetics is still a promise, shown only through traits and courting |

### 5. Social: what crosses the wire, and how

- **Distributions.** GUILD, PARTY, RAID and WHISPER only. Custom channels carry no addon messages on Forever (fishing-log-addon.md:418; curator-addon.md:326-331).
- **Limits.** A prefix of at most 16 characters and messages of at most 255 bytes (forever-api.md:283); we budget 240 (K33). The server allows about 10 per prefix, refilling at 1/s [L] (forever-api.md:284). Our send budget (K33) is slower than both shipped examples. The Fishing Log refilled 6 messages at 1.2 per second (fishing-log-addon.md:423) and still met server "too fast" errors, cause unstated (:435). Curator refills one per 1.2 s (curator-addon.md:310).
- **Never sent:** in combat or in instances (forever-api.md:311; competitor-addons.md:355).
- **Result codes.** 3 (throttled) re-queues, 11 (lockdown) waits, 12 (offline) drops (forever-api.md:282). `AreOutgoing…Restricted` is not trusted (forever-api.md:286).
- **Names.** Players are keyed without a realm: realm APIs return "" (fishing-log-addon.md:422). Whispers go to "First-Last" (fishing-log-addon.md:421).

| Message | Route | Bytes | Rate |
|---|---|---|---|
| HELLO: version, chamber tiers, Codex count, opt-in flags | GUILD | ~30 | login, then at most every 10 min |
| VISIT request / reply: chamber, theme, 8 decor IDs, up to 12 residents at ~18 B each (itemID, quality, grade, sheen, temperament, genome hash, short name) | WHISPER | 12 / 2 × ~230 | on request |
| ROE GIFT: species, 16-character genome, weight, line ID, name | WHISPER, both sides opt in | ~70 | 3 gifts per partner per day |
| DERBY start / catch batch (up to 5 × ~30 B) / end hash | GUILD, PARTY or RAID | ~40 / ~160 / ~40 | batches at most every 10 s |
| BOARD: the player's top 5 weekly bests | GUILD | ~200 | at login and on change, at most every 5 min |

- **Visiting.** A read-only render of a guildmate's showcase chamber, drawn by our own renderer. "View Aquarium" goes on the unit menu (The Fishing Log adds menu entries with `Menu.ModifyMenu`: fishing-log-addon.md:425).
- **Gene gifts.** The sender keeps the fish. The receiver gets a one-use donor genome for an outcross, and its offspring are tagged "guild cross". This keeps "owned fish never leave" intact.
- **Derbies.** Clocks run off server time, so no message is needed to start one (fishing-log-addon.md:207). Water is flat: no skill lift, no pity, no camp floor. Checks borrowed from The Fishing Log: at most 3 catches per 3 s, a weight ceiling, and catch times inside the window (fishing-log-addon.md:197-204). Sunday 14:00 is the suggested "Tide Day" slot (fishing-log-addon.md:386).
- **Honesty.** Every rolled value is self-reported.
  - Only an unmodified wild roll can be recomputed. A shared catch carries its seed inputs, and the receiver checks weight, grade and wild genome: a match shows "seed-checked", a mismatch is struck out.
  - Rolls changed by local state (pity, skill floor, camp floor, Wildborn echo) and every bred fish are flagged "self-reported".
  - Derbies use flat water with no pity and no floors, so every derby catch is seed-checkable.
  - All of this is tamper-evident, never tamper-proof: a modified client can still invent catches (fishing-log-addon.md:479). Boards are guild-only, and there are no realm-wide records (fishing-log-addon.md:448).
- **Sharing outside the addon.** Custom hyperlinks are refused by the server (fishing-log-addon.md:424), and addons cannot post in public chat (forever-api.md:288). So the shareable tank card is a plain-text token the player pastes; other users' addons render it.
- **Trial and Veteran accounts** cannot send addon messages [L] (forever-api.md:287).
  - A failure code other than 3, 11 or 12, on a route that should work (GUILD while in a guild, PARTY while grouped), switches the client to watch-only. A guildless, ungrouped character simply has no traffic, which proves nothing. Which code Trial accounts get needs a client probe.
  - The tank stays fully playable solo, and the token still works.
  - Whether they *receive* broadcast boards and derby feeds needs a client probe. If they don't, the social panel says so plainly.

### 6. First playable milestone, and the ladder after it

**M1 "Living Barrel"** loads in the client. The owner can test it at Fishing 1 in about 15 minutes, on the existing icon renderer.

**In M1:**
- **Catch → resident.**
  - The probe's loot logic emits `CATCH`: `LOOT_READY`, `IsFishingLoot`, read the slots, then commit on `CHAT_MSG_LOOT`, with idempotent handlers (forever-api.md:7,10).
  - About 10 starter species are curated. Unknown IDs are logged and get a stable look hashed from their name.
- **Seeded roll:** grade, weight, quality and temperament. A genome is stored silently, so M1 fish can breed in M4.
- **The tank:** a Rain Barrel of 4, offer cards (Swap / Restock) and a Reserve of 10.
- **Care:** Feed, plus Fed / Peckish / Sulking on played time (K1-K4), shown as a desaturated sprite.
- **Production:** motes, clicking and Sweep, the floor cap (K9), a Glimmer wallet, and the first upgrade (350 Glimmer → 6 slots).
- **Progress:** Keeper XP and level (no talents yet), and a Codex v0 list of species, counts and best weight and grade.
- **SavedVariables schema 1 → 2.** It adds `aquarium`, `wallet`, `codex` and `keeper`, keeps `capture`, and ships with a migration and a test (AGENTS.md:34). A save from a newer schema still opens read-only (`AzerothAquarium/Main.lua:17-18`).
- **Probes that ride along:**
  - `/aquarium bench 5|15|30` records `C_AddOnProfiler` and `GetFramerate` with N actors (forever-api.md:219). It feeds K34.
  - `/aquarium commtest` test-sends to GUILD and WHISPER and records the result codes.
  - `/aquarium fast` runs the care clock ×20, so peckish and sulking show up inside 15 minutes.

**Cut from M1:** 3D, breeding UI, the Nursery, helpers, visitors, other chambers, decor, Finds, the Trophy Wall, rested, orders, social, WoW-wide inputs, holidays and talents.

**Owner test.**
1. Fish for 15 min at Fishing 1 in a starter zone: catches appear in the barrel.
2. Feed, collect, and run `/aquarium fast` to see a sulk and the recovery.
3. Reach the upgrade, or grant it with the debug command.
4. `/reload`: everything persists.
5. Run `bench 15` and `commtest` once.

**Evidence tier.** M1 is stub-verified at merge (`make check`). It becomes client-verified only after the owner's run and `make captures` (AGENTS.md:23-27).

| M | Name | Adds | Gate |
|---|---|---|---|
| M0 | Evidence (now) | A fishing-window capture, plus the probe list in §12 | STATE.md:27-28 |
| M1 | Living Barrel | Above | — |
| M2 | Keeper's Ledger | Keeper talents and pick-1-of-3; Codex zone pages; Finds and decor in 2D; Coin Hoard; Trophy Wall; orders; rested tank and the login ledger; toast queue; cooking foods | M1 client-verified; P9, P10, P14, P15 |
| M3 | Bodies | ModelScene renderer, body map, channel meanings, render modes | The K34 benchmark (P3-P5) |
| M4 | Bloodlines | Pairing, spawning, Nursery, choosing roe, restock and Wildborn, sequencing, pedigree, kin crosses, mutation | M2 |
| M5 | Ecosystem | Chambers 2–5, habitat rules, helpers, visitors, decor budget and sets, tank events | M3, M4; P6, P7 |
| M6 | Guild Waters | HELLO, visits, gene gifts, derbies, boards, Trial/Veteran watch-only | M1's commtest evidence (P8) |
| M7 | Azeroth Feeds | Inns and rumours, zone themes, holidays and Tide Day, quest, dungeon and reputation relics | P11-P13 |
| **v1.0** | **= M1–M7** | The first full version, with social in it (owner-forks.md#decided-social-2026-12-01) | — |
| M8+ | Paragons and seasons | 12 Paragon lines, Grand Basin prestige, holidays returning yearly, retuning from logged C | after v1.0 |

### 7. The economy as a function of C

There are three meters, and only one is spendable. Curator switched off its own second currency the day it was built (curator-addon.md:159).

| Meter | Sources (clock) | Sinks |
|---|---|---|
| **Glimmer** (spendable) | Catches (per catch, K11). Tank production (played h, K6-K10). Codex one-offs (K12). Orders (server day, K29). Visitor gifts (played h, K30). Restocking (K22) | Chambers and levels (§7). Nursery (K23). Reserve (K24). Helpers (K25). Premium food at 60–300 per chamber-day. Sequencing (K21). Decor at 50–5,000. Talent respec at 2,000, falling to 200 over 30 days (Forever's falling fee: wow-progression-systems.md:69) |
| **Keeper XP** (progress) | Catches, care, breeding, Codex, orders, visitors (K28) | Nothing. Levels open slots, chambers and talents |
| **Tide's Favor** (pity meter) | Catches that miss a tier (K15) | Spent automatically by the guarantee |

Rested hours are a multiplier pool, not a currency (Q10).

**Glimmer per played hour while fishing:**

`G(C,t) = C·(3 + band) + Σ residents (K6 · K7 · yield · mood · rested) + Codex one-offs + orders ÷ 2 h/day + visitors`

| Played h | Residents (C = 40 / 80 / 120) | Catch G/h | Tank G/h | Other G/h | Tank share |
|---|---|---|---|---|---|
| 0.5 | 4 / 6 / 6 | 120 / 240 / 360 | 140 / 210 / 210 | 50 | 45 / 42 / 34 % |
| 3 | 6 / 6 / 8 | 120 / 240 / 360 | 242 / 242 / 323 | 146–176 | 48 / 37 / 38 % |
| 10 | 8 / 8 / 10 | 160 / 320 / 480 | 474 / 474 / 593 | 176 | 59 / 49 / 47 % |
| 30 | 16 / 18 / 18 | 160 / 320 / 480 | 1,693 / 1,905 / 1,905 | 156 | 84 / 80 / 75 % |
| 60 | 22 / 26 / 26 | 200 / 400 / 600 | 3,955 / 4,674 / 4,674 | 156 | 92 / 89 / 86 % |
| 120 | 46 | 240 / 480 / 720 | 8,269 | 141 | 96 / 93 / 91 % |

**What the table shows.**
- The tank out-earns catches from the first half hour at C=40, from about hour 3 at C=80, and between hours 3 and 10 at C=120.
- By hour 30 the tank is 75–84 % of income, and over 90 % by hour 120.
- So C mostly sets the early pace, and progression comes from what the tank becomes.
- The tank figures rest on the K35 assumptions. Kinship (K10) and rested (K32) are left out, so the table understates the pace.

**Time to key goals**, in played hours of fishing; day-gated items assume 2 h a day:

| Goal | C=40 | C=80 | C=120 |
|---|---|---|---|
| First upgrade (350 Glimmer) | 38 min | 27 min | 21 min |
| Keeper level 2 | 11 min | 7 min | 5 min |
| First zone page (starter: 1 species + Prize grade) | 17 min (pity ≤ 45) | 9 min (≤ 22) | 6 min (≤ 15) |
| **First rank:** Journeyman Keeper (level 10) | 5.0 h | 3.5 h | 2.7 h |
| First Epic or better catch | 5.8 h (pity ≤ 10) | 2.9 h (≤ 5) | 1.9 h (≤ 3.3) |
| A mid zone page (5 species at 40/25/15/12/8 % shares) | 4.4 h median, 8.4 h p90 | 2.2 / 4.2 h | 1.5 / 2.8 h |
| Saltreach (the coastal chamber) | 19.6 h | 16.7 h | 14.7 h |
| **First Legendary:** by catch, expected (pity cap) | 86 h (125 h) | 43 h (62.5 h) | 29 h (41.7 h) |
| **First Legendary:** by breeding, at any C | ≈ 10–20 played h over 1–2 weeks | same | same |
| Expert Keeper (level 20) | 25.5 h | 17.8 h | 13.9 h |
| **Endgame:** Grand Basin, every one-time sink (≈ 616k) | 151 h | 127 h | 122 h |
| Master Keeper (level 50) | 265 h | 185 h | 142 h |
| Full Codex and the 12 Paragon lines | 300 h+, and needs Fishing 300+ on some character (forever-fishing.md:7) | | |

**Cross-checks.**
- The Legendary pity cap (125 h at C=40) is only a backstop; breeding normally gets there first.
- The Epic pity cap (≤ 10 h) falls inside a first week.
- The first upgrade at C=30 lands at 42 min (Q4).
- After the Grand Basin, production keeps flowing into repeatable sinks: food, sequencing, decor and Paragon projects. The Virtual Tank ran out of sinks after about 610,000 of its currency (insaniquarium-virtual-tank.md:18,387).

### 8. Non-fishing activities

| Activity | What it does for the aquarium | Client signal |
|---|---|---|
| Cooking skill | Cooking 1/75/150/225/300 unlocks 5 premium foods: +15 % production; +60 min fed; +1 roe on the next clutch; +1 growth day for a fry (once per fry); and a mix of all of them. Foods cost Glimmer per chamber-day | 5th return of `GetProfessions` → `GetProfessionInfo`; refresh on `SKILL_LINES_CHANGED` (forever-api.md:181,185) |
| Cooking a fish dish | 1 free serving of a premium food (3 a day max) | `LOOT_ITEM_CREATED_SELF` through `CHAT_MSG_LOOT` (curator-addon.md:267). Forever's wording needs a client probe |
| Resting in inns | Rested accrual ×2 (K31). The home inn shows in the ledger | `IsResting`, `PLAYER_UPDATE_RESTING` (curator-addon.md:269); `HEARTHSTONE_BOUND` (:270) |
| Innkeepers | Once a day, a rumour names a missing species and its waters for 3 days (Curator's leads: curator-addon.md:180). Catching it doubles the Codex reward | `GOSSIP_SHOW` (curator-addon.md:271). Identifying an innkeeper needs a client probe |
| Exploring zones | The first visit on the account earns a postcard. It unlocks that zone's theme (backdrop preset, light, 1–3 decor pieces) and adds the zone's visitors to the pool | `ZONE_CHANGED_NEW_AREA` plus `C_Map.GetBestMapForUnit`, re-read after a delay (forever-api.md:269-270); discoveries via `UI_INFO_MESSAGE` (curator-addon.md:259) |
| Weekly Extravaganza | **Tide Day:** production ×1.5 during the window, plus Tastyfish visitors. Tournament fish (19803/19805/19806/19808) become tier-V residents and open the Tidal Court early (Keeper 20 instead of 30). A win (quest 8193) mounts a gold plaque | The window is Sunday 14:00–16:00 (forever-fishing.md:91; fishing-log-addon.md:386). Whether the calendar shows it is unknown (forever-api.md:18), so it needs a client probe. The quest is seen through `QUEST_TURNED_IN` (curator-addon.md:258) |
| Holidays | Seasonal decor and visitor variants: cosmetic, and back every year (DEFAULT 4). For example, the Lunar Festival lanterns (199855–199858: wow-assets.md:333) | `C_Calendar.OpenCalendar` → `GetHolidayInfo` (forever-api.md:268). Holiday names are in DB2 (wow-progression-systems.md:68), but the dates are undecoded (:431), so they need a client probe |
| Quests | Fishing quests unlock relics. Nat Pagle's 6607 gives an angler's tackle set; Bottles and Baubles 99143 gives a coin-fountain piece; Tip the Scales 97065–97067 gives Tidal Court plaques | `QUEST_TURNED_IN` (curator-addon.md:258); quest IDs at forever-fishing.md:59,104,113 |
| Dungeon clears | The first clear by any character gives a relic set: a theme, 2 decor pieces and a visitor. For example, Blackfathom Deeps gives the naga effigy (201452) and a siren visitor | `ENCOUNTER_END`, whose success flag can be secret (curator-addon.md:262; competitor-addons.md:354). Encounter IDs are TBD from the DungeonEncounter DB2 (README.md:216) |
| Reputation | Honored with a home city gives its decor set; Exalted gives a chamber trim | The read API wasn't researched, so it needs a client probe. The standing labels exist (wow-progression-systems.md:134) |
| Fishing camp (Rack, Hut) | Catches under the buff get a +1 floor on the grade roll (tank-side only) | Aura IDs 1280341/1280342 [L] (fishing-log-addon.md:393). Needs a client probe |

None of these is required. Every chamber and helper also has a Glimmer-and-Keeper path, so a pure angler is never locked out (Curator's late-starter lesson: curator-addon.md:282).

### 9. How this stays distinct from My Aquarium and the other rivals

| Rival mechanic | Living Tank |
|---|---|
| My Aquarium: catches wait in a 12-slot holding bucket, and the oldest is freed automatically (competitor-addons.md:71) | There is no holding area. A catch is stocked, swapped or restocked on the spot, and an owned fish leaves only by a confirmed choice |
| My Aquarium: its currency comes from care: happy fish, hand-feeding, wiping algae, and a clam that produces it (:106-115) | Glimmer comes from production: physical motes whose value scales with species tier, quality and genes, collected by helpers. That production economy is the gap no rival fills (:17) |
| My Aquarium: one tank of 6, 8 or 10 (:72,74) | 5 chambers holding 4 to 48 fish on display, plus a Nursery and a Reserve |
| My Aquarium: water fouling, an algae film, disease, medicine (:87-88) | No hygiene chores and no disease. Water rules are salinity, temperature and light (§6.9) |
| My Aquarium: a snail, a crab and a clam as helpers (:95) | A sea turtle, a baby murloc, a frog, a kelp elemental, a mana ray and a water spirit, each with a different job (§6.7) |
| My Aquarium: rarity is a flag on 3 species (:127) | Five layers of rarity, which change income, plus genetics |
| My Aquarium: dungeon unlocks matched by boss name (:98) | Relic sets keyed by encounter ID. They change a chamber's theme and add visitors |
| My Aquarium: permanent death after about 19 h of play (:89-90); growth by tank hours (:91) | Fish never die, and only sulk. Wild catches arrive adult; bred fry grow by days of care |
| My Aquarium: 14 MB of bundled pixel art (:130) | In-client models, icons and textures only |
| Vibe: icon fish, cosmetic rarity, starvation 1 h after the last meal by the wall clock, a RESET with no confirmation (:156-162,189) | Hybrid 3D; rarity pays; no wall-clock needs; every destructive action is confirmed and can be undone |
| SuperRod: a decorative strip that ignores catches (:211) | The tank is the game |
| The Fishing Log: weights, realm records, oversized rolls, scheduled waters (fishing-log-addon.md:15-22) | Our own grade names, which feed production; guild-only records that receivers can seed-check; no scheduled waters |
| OneCast: Classic loot odds as tiers (competitor-addons.md:231) | Curated species tiers. We don't depend on Classic odds of unclear licence (README.md:202) |
| Curator: cases with keys, a gambling talent tree, no pity (curator-addon.md:23,39-42) | Pity on every rare roll; nothing to open, nothing to bet |

We also keep their trade dress out. None of these ship: My Aquarium's currency, bucket and dungeon naming; Insaniquarium's names; Vibe's catch card title; and The Fishing Log's grade words, crowns and "specimen" (fishing-log-addon.md:470).

### 10. Sulking (neglect) and the rested bonus (away)

**Sulking** runs on played time only.

| State | Trigger | Production | Look |
|---|---|---|---|
| Content | fed (K1: 120 played min) | full; 30 content min in a server day make a day of care (K5) | normal |
| Peckish | the 60 min after a meal runs out (K2) | ×0.5 | desaturation .4, slower swimming |
| Sulking | after that, until fed (K3) | ×0; growth credit and spawning pause | desaturation .85; it drifts to the floor |
| Making up | the first 15 played min after a sulk ends | ×0.5 | colour fades back |

- **What never happens:** death, stat loss, grade loss, release or debt.
- **Feeding is free** (DEFAULT 3). Feed all is one click. The turtle steward then automates basic feeding. Its slot opens at Keeper level 3 and it costs 800 (K25), so it typically arrives 1.5–2.5 h in (C=120 to C=40). Until then, sulking mostly teaches the loop.
- **Played time, never the wall clock.** The wall clock is Vibe's trap (competitor-addons.md:162). A missed day of care pauses growth; it never reverses it (K5, K19).
- **One reminder**, at the first peckish fish. Never in combat or instances, and governed by a verbosity setting (the tiered-chat idea: competitor-addons.md:288).

**The rested tank** builds up while you are away.
- **Accrual (K31).**
  - 1 rested hour per 6 h logged out.
  - 1 per 3 h if you logged out resting in an inn or city (`IsResting` at logout: curator-addon.md:269), and the same online while resting and not fishing.
  - Cap: 8 rested hours, about 1 day in an inn or 2 days elsewhere.
  - WoW turned rest from a penalty into a bonus (wow-progression-systems.md:384); we copy that framing.
- **Effect (K32).** Production ×2 while the pool lasts, using 1 rested hour per played hour; the motes glow. A full pool is worth at most 8 extra hours of production.
- **Nothing else happens offline**, as in the Virtual Tank (insaniquarium-virtual-tank.md:17): no hunger, no growth, no production.
- **The login ledger** sums it up, for example: "While you were away: +5 rested hours. Ondra's fry grows tomorrow if fed. Tide Day starts Sunday 14:00."
- **Crash safety.**
  - SavedVariables reach disk only on logout or reload (curator-addon.md:349-355). Rolls and grants are committed first, but a crash still loses catches since the last save.
  - The ledger suggests a save after big moments. If addons can't call `ReloadUI`, a secure `/reload` button does it (curator-addon.md:353, L); this needs a client probe.
  - A crash also makes the time away look longer, which the cap makes harmless.

## 5. Core loops

| Loop | Span | What happens |
|---|---|---|
| Moment | seconds | A catch is rolled and splashes into the tank. Motes fall; click or sweep them. A fish turns peckish; feed it. A visitor drifts in; inspect it |
| Session | 15–120 min | Fish a zone, and stock or restock each offer. Feed. Pick roe to hatch. Spend Glimmer on an upgrade, a helper or food. Claim orders. Log out in an inn |
| Weekly | days | Days of care grow the fry. Weekly orders. Tide Day or a guild derby. Sequence a line. Check the rotating stall |
| Long-term | months | Chambers and themes; helpers; Codex zones as your fishing skill rises; Legendary and Paragon lines; Keeper ranks and talents; holidays that come back every year |

## 6. Systems

### 6.1 Catch intake
- **Pipeline.**
  - On `LOOT_READY` with `IsFishingLoot()`, read the slots in the same handler. Commit each item when its `CHAT_MSG_LOOT` receipt arrives, matched by itemID. Handlers are idempotent (forever-api.md:7,10,111).
  - A Luremaster stack (several fish in one slot) gets one roll per fish (fishing-log-addon.md:381).
  - With full bags no receipt arrives, so no catch is recorded (forever-api.md:116).
- **Classification.** Curated itemID tables first, then a class/subclass fallback; unknown IDs are logged (forever-fishing.md:379-390). Names are read at runtime, because Forever renamed items (:21).
- **Where each kind of catch goes:**
  - Fish → an offer card.
  - Bloated fish → its parent species, with an Uncommon floor.
  - Trophy "N Pound" fish → the Trophy Wall.
  - Hero coins → the Coin Hoard.
  - Containers and junk → Finds, which become decor.
  - Quest and event fish → plaques.
- **Passive only.** The addon never casts, loots, uses, sells, moves or deletes an item.
- **Limit.** Pool versus open water can't be detected (forever-api.md:117), so no rule depends on it.

### 6.2 Residents, chambers, Nursery, Reserve
- **Record.** A resident is about 60 bytes packed: id, itemID, genome (16 chars), weight in hundredths, stage, days of care, fed timer, chamber, name, parents, origin (uiMapID, server time) and seed.
- **Where fish live.** Wild catches arrive adult; bred fry start in the Nursery. A chamber shows at most 12 fish. The Nursery has 1–4 slots and the Reserve 10–60, where fish are dormant.
- **Size budget.**
  - At most 124 fish at about 160 bytes each as Lua tables: roughly 20 KB.
  - Pedigree stubs are 30 bytes, capped at 2,000.
  - Logs are capped, as Curator caps every log (curator-addon.md:356-361).

### 6.3 Care and food
- **Neglect and away time** work as in Q10.
- **Basic food** is free and unlimited (DEFAULT 3).
- **Premium foods** need a cooking threshold and cost Glimmer (Q8). Each serving lasts one chamber-day.
- **The addon never consumes a real item.**

### 6.4 Production
- **Motes.** Each content resident sheds motes worth 1–5, at the rate K6 × K7 × yield per played hour. They sink and rest on the floor without fading.
- **Collection.** The floor holds K9; helpers or Sweep collect.
- **Rarity is mechanical.** Epic and better fish give +5 % to their chamber-mates (competitor-addons.md:298 asks for exactly this).
- **Kinship (K10)** keeps fishing at the centre late in the game.
- **Stacking.** Food, rested (×2) and Tide Day (×1.5) multiply, capped at ×4 (Curator caps its stacking at 6×: curator-addon.md:182).

### 6.5 Genetics: the model (our own)

| # | Locus | Inheritance | Effect |
|---|---|---|---|
| 1–3 | Size A/B/C | additive, 0–3 each | adult weight percentile, which sets a bred fish's grade at maturity |
| 4–5 | Yield A/B | additive, 0–2 each | production ×0.9–1.3; score +0–4 |
| 6 | Vigor | Hardy is dominant over Delicate | meal length ±30 min; score +1 |
| 7 | Temper | dominance order: Placid > Shoaling > Curious > Flighty > Ornery | swim style; Shoaling gives +5 % with others of its species |
| 8 | Sheen | plain is dominant; Gleam and Ghost are recessive; one of each shows as Opaline | shine and translucency (Q3); score Gleam 4, Ghost 6, Opaline 3 |
| 9 | Mark | recessive mythic alleles, one per region (Starlit first; the rest TBD) | carriers glint at night; a matching pair adds +12 |
| 10 | Fertility | additive | clutch of 2–6 |
| 11 | Tempo | additive | growth ±1 day |
| 12 | Affinity | fresh / salt / twilight, codominant | lets a fish be content in a second water type |

- **Wild genomes** come from allele frequencies per zone, curated and tunable. Starlit has q ≈ 0.006, so about 1.2 % of wild fish carry it.
- **Inheritance.** Each parent passes one seeded allele per locus. Mutation follows K17 and inbreeding K20.
- **Kin crosses.** Two species with the same body and water class can pair. Each roe is one parent's species with genes from both, so traits move between species while no species is ever invented.
- **Disclosure.**
  - 2 loci are visible at catch; the rest stay unsequenced until you sequence them (K21) or the ray seer reveals one a day.
  - Roe previews show the sequenced loci, with Punnett odds.
  - A "suggested pair" hint helps new breeders.
- **Paragons** are 12 curated multi-locus targets, for example "Starlit Colossal Nightfin, Placid, top yield". Each is a bloodline feat with a title and a centrepiece in its chamber. The ideas come from AbyssRium's growing centrepiece (insaniquarium-virtual-tank.md:437) and Fish Tycoon's magic fish (:400).
- **Bytes.**
  - The genome is 12 bytes, written as 16 base64 characters: in pure Lua, or with `C_EncodingUtil.EncodeBase64` (forever-api.md:289).
  - A packed resident is about 60 bytes, and a gene gift about 70 (Q5).

### 6.6 Breeding
- **Pairing.** Two content adults of the same species (or kin) in one chamber, plus a free Nursery slot. Spawning takes 2 played h (K18), and each parent then waits before spawning again.
- **Clutch.** Choose which roe to hatch, up to your free Nursery slots. The rest are restocked (Q1).
- **Growth.** Fry grow by days of care (K19). Counting server days also stops clock tricks (insaniquarium-virtual-tank.md:353).
- **Outcrossing.** Wild catches and guild gene gifts clear Frail.

### 6.7 Helpers (owned, never die, own slots: K25)

Display IDs are from wow-assets.md:494-527; 4907 is at wow-assets.md:117.

| Helper (display) | Job | Opens at |
|---|---|---|
| Turtle steward (sea turtle 1244, A) | feeds basic food to hungry fish | Keeper 3 |
| Hatchling gleaner (baby murloc 15369, probe) | collects motes | Keeper 8 |
| Croaker (frog 6296, A) | every 5 min, every content fish sheds one extra mote | Keeper 14 |
| Kelp tender (kelp elemental 129945, probe) | Nursery: −25 % spawning time, +1 roe per clutch | Keeper 20 |
| Ray seer (mana ray 130113, A) | sequences one locus a day for free | Keeper 28 |
| Tide spirit (water elemental 4907, A) | doubles visitor rolls; wards off the Lurker | Keeper 38 |

- **Fallback.** If a display fails to load, the helper shows as an icon sprite (Q3).
- **What they cover.** The Virtual Tank's automation puzzle: feeding, collecting, a periodic burst and breeding (insaniquarium-virtual-tank.md:16,270).
- **What they never do:** pair fish, choose roe or spend Glimmer. This guards against a tank that plays itself (:395).

### 6.8 Visitors and tank events
- **Visitors.** Food sets who visits, and a log records each visit (Neko Atsume: insaniquarium-virtual-tank.md:414-415).
  - The pool: crabs (342, 979), makrura (2835), frogs, the sea snake, a gilgoblin (144023), a siren (4973), a naga (4763, behind a relic), and rarely a threshadon (2836) or hydra (10898). Displays: wow-assets.md:494-527.
  - The roll (K30) is weighted by the chamber's theme, decor tags, food, holidays and relics.
  - A first visit is logged and pays XP; some leave a gift.
  - Visitors are never owned, so the never-die rule never comes up.
- **Tide Day** (Q8).
- **Lurker at the Glass** (opt-in).
  - A toothless shark (143835, A) circles for 60 s and cannot harm residents.
  - Five clicks drive it off for a purse of Glimmer.
  - It is the Virtual Tank's opt-in raid, as a mechanic only (insaniquarium-virtual-tank.md:13).
- **Chorus:** the croaker's burst (§6.7).

### 6.9 Habitat and biome rules
- **Water class** is sourced for only some species (forever-fishing.md:171-176). An unsourced species is flagged [I] and accepted in a fresh or salt chamber, without penalty, until confirmed.
- **Fit.**
  - A native chamber pays ×1.0.
  - The wrong salinity can't be stocked unless Affinity allows it; then it pays ×0.9.
  - Night-only and day-only fish (Nightfin and Sunscale: forever-fishing.md:195-196) pay ×1.25 at their time of day (`C_DateAndTime.IsDayTime`: forever-api.md:266). In the Twilight Grotto, night fish get ×1.25 all the time.
- **Comfort.**
  - Decor fills a per-chamber budget (K36), as housing's placement cost does (wow-progression-systems.md:14).
  - Using at least 80 % of the budget raises the mood floor by 10 %.
  - A complete 3-piece theme set gives that chamber +5 % production.
  - There are no hygiene chores (Q9).

### 6.10 Codex, Finds, Coin Hoard, Trophy Wall (owner-forks.md#decided-catch-types-2026-12-01)
- **Codex.**
  - Zone pages list species from forever-fishing.md §4.2 (L), confirmed against what you actually catch.
  - Each species records its best grade, sheens and bred lines.
  - It also holds the visitor log and the postcards from zones you have visited.
- **Finds → decor.** Forever has no Old Boot (forever-fishing.md:293). "Waterlogged" items exist only as the Waterlogged Crate container (6352: :257,290). The mapping:

  | Find | Decor |
  |---|---|
  | Old Teamster's Skull 6301 | skull pile 190400 |
  | Old Wagonwheel 6455 | icon decor (model TBD from wow-assets) |
  | Battered Chest 6356, Tightly Sealed Trunk 20708 | chests 196976 / 196982 (A) |
  | Stranglekelp 3820 | seaweed 200829 |
  | Clams 5523 / 5524 / 7973 | clam-bed 196998 / 196999 |
  | Waterlogged Crate 6352, Message in a Bottle 6307 | icon decor |

  Item IDs: forever-fishing.md:206-207,252-253,257,260,285. Decor fileIDs: wow-assets.md:286-287,291-292,300,314.

- **Coin Hoard.** 44 slots for the hero coins (286263–286328: forever-fishing.md:112).
  - 30 of them have fishing evidence and may need the City of Dalaran instance (README.md:131,191). The other 14 are marked "source unconfirmed".
  - The hoard shows as treasure: gold piles 200137 → 200136 → 200135 at 5 / 15 / 30 coins (A: wow-assets.md:289-290,333).
- **Trophy Wall.**
  - "N Pound" trophies keep the true weight from their name (forever-fishing.md:264-278).
  - Quest fish (:300-303) and Extravaganza fish hang as plaques.
  - The heaviest resident of each species hangs as a record, labelled "rolled".
  - A quest 8193 win becomes a gold plaque.

### 6.11 Keeper progression
- **Levels and ranks.** Levels 1–50 (K27). A new rank every 10 levels: Apprentice, Journeyman, Expert, Artisan, Master Keeper. The shape mirrors the profession brackets (wow-progression-systems.md:12).
- **Level rewards.** Each level offers a visible pick-1-of-3, drawn once and saved (curator-addon.md:92,405).
- **Talents** start at level 5: 46 points spread over 3 trees of 60. A tier opens per 5 points, and the respec fee falls over time (wow-progression-systems.md:169-172).

  | Tree | Covers |
  |---|---|
  | Husbandry | care, growth, breeding |
  | Trade | production, costs, the stall |
  | Lore | visitors, Codex, roll floors |

- **Level gates.** Saltreach 10, Twilight Grotto 20, Wildwater 25, Tidal Court 30 (20 with an Extravaganza catch), plus the helper slots (K25).

### 6.12 Orders, Supply, the stall
- **Keeper's Orders (K29).**
  - Derived from server time (fishing-log-addon.md:127) and drawn only from zones you actually visit, The Fishing Log's lesson about empty zones (:137).
  - Examples: "catch 8 fish in Westfall", "hatch a fry", "feed every fish twice".
  - Completions that expire still pay (curator-addon.md:97).
- **Supply** sells upgrades, helpers, foods, decor and sequencing.
- **Wandering stall.**
  - 4 rotating slots seeded by the server date, so everyone sees the same stock (the Virtual Tank's daily market: insaniquarium-virtual-tank.md:10,355).
  - It sells decor, foods and discounted sequencing; never fish.

### 6.13 Seasonal content
- **Holidays** (Q8) bring decor, visitor variants and a chamber lighting preset.
  - All of it is cosmetic and comes back every year (DEFAULT 4).
  - None of it counts toward collection totals, as Curator keeps its limited editions out of totals (curator-addon.md:419).
- **Real seasonal fish** (Winter Squid and Summer Bass: forever-fishing.md:197,361-362) are ordinary species.

## 7. Expansion path (mechanical and thematic)

| Chamber | Water and theme | Capacity by level | Cost by level (Glimmer) | Opens at |
|---|---|---|---|---|
| Brookwater | fresh, inland. Frames go Rain Barrel → Banded Cask → Glass Tank → Reef Tank → Grand Basin | 4 / 6 / 8 / 10 / 12 | — / 350 / 900 / 3,000 / 8,000 | start |
| Saltreach | coastal and open sea | 6 / 8 / 10 / 12 | 6,000 / 12,000 / 20,000 / 30,000 | Keeper 10 |
| Twilight Grotto | night and deep water; night fish ×1.25; where mythic alleles mutate | 4 / 6 / 8 | 24,000 / 36,000 / 50,000 | Keeper 20 |
| Wildwater Basin | Deviate fish, eels, elemental water | 4 / 6 / 8 | 24,000 / 36,000 / 50,000 | Keeper 25, plus either a Wailing Caverns clear or 3 wild-water species |
| Tidal Court | Extravaganza and seasonal fish; the showcase | 4 / 6 / 8 | 30,000 / 40,000 / 56,000 | Keeper 30, or Keeper 20 with any Extravaganza catch |

48 fish on display in all. Each chamber also changes in look:

| Layer | Art | Evidence |
|---|---|---|
| Frame | nine-slice WoodenNeutral (A) → DiamondMetal → "Marine" → gold dialog border (A) | "Marine" is listed only: wow-assets.md:258 (needs client probe) |
| Backdrop | loading screens: Blackfathom 131823, Drowned City 7963741, Darkspear 8423398 | the rows are DB2, but showing them with `SetTexture` is inferred: wow-assets.md:351-353,374 (needs client probe) |
| Water | the 30 `ocean_h` frames, cycled | inferred: wow-assets.md:263-264 |
| Light | a scene lighting preset per chamber | — |
| Ambience | sound kits 1114 and 131153 | wow-assets.md:416-417 |
| Music (optional) | 363078 | wow-assets.md:449 |

**Decor sets** come from zones, relics and holidays:

| Set | Pieces |
|---|---|
| Westfall wreck | rowboat 190677, barrel 199713, ship's bell 200891 |
| Booty Bay docks | pole 189093, tackle box 189092, fish rack 189091 |
| Azshara reef | coral tree 201355, coral 201354, starfish 201331 |
| Darkshore | sea-monster carcass 201568, blue lantern 191096 |
| Stranglethorn | serpent effigy 190304 |
| Blackfathom | naga effigy 201452 |

FileIDs are at wow-assets.md:295-297,302-305,311-312,315,317,319-321. They load through `SetModelByFileID`. That route's one user wraps it in `pcall` (README.md:102), so it needs a client probe.

## 8. UI screens

| Screen | Purpose |
|---|---|
| Tank window | The chamber on view: motes, Feed all, Sweep, chamber tabs, helper bar, and the capacity, rested and Tide's Favor meters. Has a compact mode; Escape closes it. Grows out of today's `UI/TankWindow.lua` |
| Catch toast and offer | Commits first. Swap or Restock. Queued, and waits out combat and game dialogs (curator-addon.md:242-246; fishing-log-addon.md:355-361) |
| Resident card | 3D on focus, the item icon, grade, weight, quality, traits, sequenced loci, parents, production, mood. Move, pair or release |
| Spawning grounds | Pair picker with odds for known loci, clutch picker, Nursery |
| Pedigree | Lines, ancestors, Paragon progress |
| Codex | Zone pages, Finds, Coin Hoard, visitor log, postcards |
| Trophy Wall | Plaques and records |
| Keeper | Level, pick-1-of-3, talents, orders |
| Supply and stall | Purchases |
| Arrange | Decor placement against the Comfort budget |
| Guild Waters | Guild aquarists, visits, gene gifts, the derby board, weekly boards |
| Login ledger | What happened while you were away |
| Options | Through `Settings.RegisterCanvasLayoutCategory` (forever-api.md:241): render mode, verbosity, popups, social opt-in, auto-restock |

## 9. Data: runtime versus curated

| Data | Read at runtime | Curated in `Data/` (pure, cited) |
|---|---|---|
| Catch: itemID, count, name, icon, class | loot slots and `C_Item` (forever-api.md:124-131) | — |
| Species: tier, water, flags, body, scale, swim style, weight range | — | forever-fishing.md §4.2, §4.6, §7 (L); wow-assets.md §3 (DB2/A). The weight ranges are our own |
| Finds, coins, trophies | — | forever-fishing.md §4.5–4.7 |
| Zone pages | uiMapID from `C_Map` (forever-api.md:270) | species lists per zone (L), corrected from what you catch |
| Day and night, server day | `GetGameTime`, `IsDayTime`, `GetServerTime` (forever-api.md:266-267) | night and day rules (forever-fishing.md:355-363) |
| Skills | `GetProfessions` (forever-api.md:185) | food thresholds |
| Resting, quests, encounters, calendar | the Q8 signals | quest IDs (forever-fishing.md). Encounter IDs TBD from the DungeonEncounter DB2; holiday dates TBD |
| Art | `C_Item.GetItemIconByID`; quality colours | displays, fileIDs, atlases, sound kits (wow-assets.md) |
| Genetics, costs, odds | — | our own tables (§3) |
| Unknown IDs | logged with zone and time | reviewed into `Data/` |

## 10. Module map onto the existing architecture

Core, Sim and Data never call the WoW API, and lint enforces it (STATE.md:24-26). Files stay small enough to avoid Lua 5.1's limit of 200 locals per function (competitor-addons.md:146).

| Layer | Keep | Add |
|---|---|---|
| `Core/` (pure) | Init, Util, EventBus, SavedData (schema 2, with migration and test), Capture | Hash: seeded rolls in pure arithmetic, no `bit` library. Codec: genome and token packing. Clock: played-time and server-day bookkeeping |
| `Sim/` (pure) | Motion; its styles now follow temperament | Tank is rewritten as Aquarium plus Chamber. That drops the evict-oldest rule at `AzerothAquarium/Sim/Tank.lua:29` and the quality-to-style table at `:13`. New: Resident, Roll, Pity, Care, Economy, Rested, Genetics, Breeding, Codex, Keeper, Orders, Helpers, Visitors, Habitat, Events, SocialModel (encode, validate, seed-check) |
| `Data/` (pure) | — | Species, Bodies, Finds, Decor, Zones, Foods, Helpers, Visitors, Genes, Chambers, Costs (the K table), Quests, Holidays, Encounters, Sounds |
| `Adapters/` | WoWEnv | CatchFeed (the Probe's loot logic). Skills. World (zone, resting, time). Calendar. Deeds (quests, encounters, reputation). Comms (prefix, send budget, result codes). Render3D (ModelScene, actor pool, benchmark). Audio |
| `Capture/` | Probe | the bench and commtest commands; an unknown-ID logger |
| `UI/` | TankWindow, which becomes the icon mode and the window frame | ResidentCard, CatchToast, Spawning, Pedigree, Codex, TrophyWall, Keeper, Supply, Arrange, GuildWaters, Ledger, Options |
| SavedVariables | `AzerothAquariumDB` (account): aquarium, wallet, codex, keeper, pity, rested, orders, social cache, capture | `AzerothAquariumCharDB` (per character): layout, skill reads, last zone, whether the character logged out resting |

## 11. Risks

| Risk | Mitigation |
|---|---|
| 3D is too costly, or reads badly at UI scale (README.md:141) | The K34 gate, Focus 3D, and the icon tank (Q3) |
| No fishing loot window has been captured yet (README.md:209) | Capture in M0/M1, before any tuning |
| C is unknown (README.md:212) | The economy is written in C; log the real C each session; one Costs table to retune |
| Genetics overwhelms players | 2 visible loci, paid sequencing, suggested pairs, Paragons as guides |
| The tank plays itself | Helpers never choose; orders and pairing need decisions |
| Inflation after the Grand Basin | Repeatable sinks and a ×4 multiplier cap |
| Data lost in a crash (curator-addon.md:349-355) | Commit first, save prompts, small versioned SavedVariables |
| Comms throttling and server errors (fishing-log-addon.md:435) | A strict send budget, no sends in combat or instances, act on result codes |
| Trial/Veteran accounts, whose receive behaviour is unknown | Watch-only mode, tokens, and probe P8 |
| Secret values and taint (forever-api.md:293) | `issecretvalue` guards; no protected calls in combat (forever-api.md:250) |
| Catch lists are LEAD | Confirm from observed IDs, and flag unconfirmed entries |
| Scope: full genetics plus social from the start | The milestone ladder; social only after M1's commtest evidence |
| IP and trade dress | The Q9 list; mechanics only |
| Clock exploits | Growth by server day; seeded rolls |

## 12. Client probes needed before building

| # | Probe | Needed by |
|---|---|---|
| P1 | A fishing loot window: LOOT_READY count, `IsFishingLoot` timing, slot order, `CHAT_MSG_LOOT`, auto-loot on and off, a Luremaster stack (README.md:225-227) | M1 |
| P2 | Catches per hour at the owner's skill, logged with zone and time (README.md:234) | M1 tuning |
| P3 | 5 / 15 / 30 actors versus PlayerModels: RecentAverageTime, FPS, ModelScene clipping, actor `SetAlpha`, `SetDesaturation` and `SetScale` (README.md:211; forever-api.md:212-213) | M3 |
| P4 | The DB2-only displays 143514, 149177, 142288, 15369 and 129945, and 12193 scaled down to small-fish size (wow-assets.md:570) | M3 |
| P5 | `SetSpellVisualKit` kits for a sparkle; fallback, a sparkle actor using 166027 | M3 |
| P6 | Decor and effect fileIDs through `SetModelByFileID` (wow-assets.md:572) | M5 |
| P7 | Loading-screen backdrops through `SetTexture`, cycling `ocean_h`, the Marine nine-slice (wow-assets.md:573) | M5 |
| P8 | `SendAddonMessage` to GUILD and WHISPER: result codes, the whisper name form, and Trial/Veteran send and receive behaviour (README.md:220) | M6 |
| P9 | `IsResting` at logout, `PLAYER_UPDATE_RESTING`, and whether the logout timestamp survives | M2 |
| P10 | The cooking read through `GetProfessions`, and the "You create" loot line | M2 |
| P11 | How to identify an innkeeper at `GOSSIP_SHOW` | M7 |
| P12 | `C_Calendar` holidays and the Extravaganza, and holiday dates (README.md:217) | M7 |
| P13 | Whether `ENCOUNTER_END` is secret, and the encounter IDs; the reputation read API (README.md:216) | M7 |
| P14 | Get-away detection (`ERR_FISH_ESCAPED`); the Rack and Hut aura IDs (forever-fishing.md:411,413) | M2 |
| P15 | `ReloadUI` versus a secure `/reload` button (README.md:233) | M2 |
