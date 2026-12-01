# Pitch: Collector's Atlas
Date: 2026-12-01 · Status: pitch (all non-owner items are proposals)

> **In one breath.** Azeroth Aquarium as a naturalist's atlas. Every fish you really catch becomes an Atlas entry *and* a living resident. Rarity is layered, readable and chased with visible pity. Completing the Atlas grows the aquarium itself: zone pages with one Legend each, a trophy wall, coin and salvage sets, and bred bloodlines.

**Conventions.**
- Owner decisions are cited as `owner-forks.md#decided-…` or `brief.md#decided-brief-2026-12-01`. "DEFAULT n" means owner-forks.md Defaults 1–4 (unconfirmed).
- `file:line` points into `docs/research/` unless prefixed `REPO/`. "probe" means the claim needs a client probe.
- **Every number is provisional.** C = catches per hour of fishing (planning range 40–120).
- Quantities ≥ 1,000 are written with commas or "k". Bare 4+ digit numbers are IDs from the cited research tables.
- "Specimen" is a document term for one individual fish record; in game it is a **resident**. The Fishing Log's terms "specimen", its grade words and "King of the Spot" are trade dress to rename (fishing-log-addon.md:470), so its oversized-catch idea is called a **Lunker** here (WoD's word: wow-progression-systems.md:218-224).

## 1. Pillars

1. **Real catches only, each one unique.** The tank fills only from your own fishing loot. Tank-side rolls (size, variant, Lunker, genes) make every resident an individual with provenance: who caught it, where and when. The addon stays passive.
2. **Rarity you can read, chase and finish.** Quality is *derived* from visible layers, so every fish's card explains its colour. Pity counters are on screen. Rarity changes how fish play, not just their colour (the gap at competitor-addons.md:298).
3. **The collection builds the aquarium** (the brief's "expand the tank in mechanics and thematics": brief.md#decided-brief-2026-12-01). Atlas stars, Legends, coin and salvage sets and trophies gate tank tiers, basins, decor budget and companions. Visiting zones unlocks biomes, and Azeroth activities add pages, rumours and relics (owner-forks.md#decided-beyond-fishing-2026-12-01).
4. **A gentle keeper and an honest showman.** No death, no decay, mild sulking with a quick cure, and a rested bonus for time away. Guild boards label every rolled value as rolled.

## 2. Core loops

| Loop | The player does | The Atlas and tank answer |
|---|---|---|
| Moment (seconds) | Lands a real catch (the addon never casts or loots). In the open tank: Feed, sweep shimmer flakes, drag decor, inspect a resident | A reveal shows species, size class, weight, variant and quality. The Atlas ticks. The resident swims in or goes to Holding. Fed fish shed **shimmer**; sulkers perk up |
| Session (20–90 min) | Picks a page to work from the Atlas "missing" list, Wishes, rumours and Requests. Fishes there and opens the tank once | Page stars and pity bars move; an upgrade or decor is bought; a breeding pair is set; a save prompt follows big moments |
| Weekly | Guild Derby, the weekly Survey request, the Extravaganza Sunday, 1–2 breeding generations | Ribbons, derby plaques, bred variants, guild board movement |
| Long-term (months) | Masters pages (one Legend each), completes variant sets (wild or bred), coin and salvage sets, the trophy wall, tier 6 with 3 basins, Keeper 30 | The aquarium physically grows: capacity, biomes, decor budget, companions, visitors |

## 3. The spine: the Atlas (account-wide, owner-forks.md#decided-tank-scope-2026-12-01)

### 3.1 Pages and entries
- **One page per zone with fishable water**: about 45 pages (provisional).
  - Six skill bands come from forever-fishing.md:156-165.
  - Forever's own zones add Zephras Isle 2521, Riverglades 2548, Mount Hyjal 2482, Darkspear Islands 2524, Shen'dralas 2652 and the City of Dalaran (fishing-log-addon.md:376; forever-fishing.md:131-137).
  - Pages are keyed by the uiMapID from `C_Map.GetBestMapForUnit` (forever-api.md:270).
- **Three special pages:** the Stranglethorn Extravaganza (event fish), Angler's Quests (Nat Pagle's four quest fish, forever-fishing.md:300-303) and Seasons (§3.3).
- **Page entries:** species rows, "curios" (the salvage and coins of that water), and records (best weight and size firsts per species on that page).
- **Evidence and self-healing.** The zone catch lists are Classic-derived, so they are LEAD (forever-fishing.md:16).
  - Each species row carries a source tag: *Sampled* (a Wowhead Forever sample), *Classic* (ATT) or *Observed* (this account's own catches).
  - A Classic-only row turns optional after 150 account catches on that page without one.
  - A species caught on a page that doesn't list it gets a bonus "Discovered here" entry.
  - Data releases promote or demote rows from capture logs (the table grows from observed IDs: forever-fishing.md:402). No page can dead-end.

### 3.2 Page stars and Legends

| Star | Requirement | Reward (Keeper XP / shimmer) |
|---|---|---|
| ★ Charted | Every required non-seasonal species caught on this page | 30 XP and 50 shimmer per species; adds the page's ambient decor set (§9.4). Visiting the zone already unlocked its biome theme (§9.2) |
| ★★ Surveyed | Each required species caught at Large or better on this page | 60 XP and 100 shimmer per species, plus the page's signature decor piece |
| ★★★ Mastered | The page's **Legend** landed | 300 XP and 1,000 shimmer × band, a Legend plaque, titles at 5 / 15 / 30 / all Legends |

**A Legend is a named, once-per-account resident of one of the page's real species**, so no new item IDs are needed.
- Examples (names provisional): Elwynn's *Old Brightscale* (a Raw Brilliant Smallfish 6291) and Redridge's *the Whimsy Duke* (a Whimsyfin 251524).
- **Opening the trail:** it opens at Keeper Rank I with the page at ★★.
- **The sign:** one condition, such as a Large one caught in a named subzone (`GetSubZoneText`, forever-api.md:269), or one caught while rested. A time-of-day sign is used only for species the game already gates by time (forever-fishing.md:359-360).
- **The roll:** after the sign, each catch of that species on that page rolls 2.0 / 1.6 / 1.3 / 1.1 / 0.9 / 0.8 % (bands 1–6). It is guaranteed by the 60 / 80 / 100 / 130 / 160 / 200th such catch.
- **What a Legend gets:** Legendary quality, 1.5× scale, a halo, a page aura (§4.4) and a plaque.

### 3.3 Collections (owner-forks.md#decided-catch-types-2026-12-01)

| Collection | Contents | Completion and rewards |
|---|---|---|
| **Trophy Wall** | <ul><li>Personal-best mounts (rolled weights, labelled).</li><li>Real "N Pound" trophy items, whose weight comes from the item name (forever-fishing.md:264-276).</li><li>Extravaganza fish 19803 / 19805 / 19806 / 19808 and Tastyfish 19807 (forever-fishing.md:101-105).</li><li>Nat Pagle quest fish 16967 / 16968 / 16969 / 16970.</li><li>Lunker, Legend, Gilded-assay and derby plaques.</li></ul> | 3 → 24 slots by tier, plus an archive. +1 % shedding per mounted plaque (cap +10 %) |
| **Coin Purse** | <ul><li>44 Poor hero coins: 14 copper, 13 silver, 17 gold.</li><li>The ID range 286263–286328 also holds 3 unrelated quest items.</li><li>Only 30 coins have fishing evidence (forever-fishing.md:112), and which Dalaran yields them is open (README.md:191).</li></ul> | Thresholds by count, **never "all 44"**: 5 / 10 / 15 per metal and 10 / 20 / 30 in total. These give gold piles 200137 → 200136 → 200135, and the chest 200952 at 30 (wow-assets.md:286-290,333) |
| **Salvage Ledger** | <ul><li>Junk: skull 6301, wagonwheel 6455, bottle 6651, Steelscale Crushfish 6360, The 1 Ring 8350, Rockhide Strongfish 19808 (forever-fishing.md:285-289).</li><li>Containers: 6356, 20708, 6351, 6353, 6354, 6355, 13875, 13918, 21113, 6352, 6357, 13874, 21150, 21228, 6307 (forever-fishing.md:250-260).</li><li>Clams, Stranglekelp, rums and water reagents (forever-fishing.md:205-207).</li></ul> | Each first find is an entry plus decor where a model exists (§9.4), otherwise a 2D plaque. The owner's examples don't exist in Forever: there is no Old Boot and no Poor "Waterlogged" junk (forever-fishing.md:290-293) |
| **Bloated forms** | 12 Bloated fish, real Uncommon items (forever-fishing.md:10,231-246) | Each records the **Bloated** variant of its parent species (the pairing is INFERRED: forever-fishing.md:246) |
| **Visitors' Log** | Every visitor seen, or missed while away | 50 XP the first time; set decor at 5 / 10 / all |
| **Breeder's Folio** | Hidden strains (§10) | 200 XP each; titles |
| **Seasons** | <ul><li>Raw Winter Squid 13755 and Raw Summer Bass 13756, each in season for half a year (forever-fishing.md:361-362).</li><li>Holiday visitors and decor.</li></ul> | Returns yearly. **Outside every completion total**, and carries no power (DEFAULT 4; limited editions kept outside totals, an idea from curator-addon.md:419) |

**Records.** For each species the Atlas keeps:
- the best weight, account-wide and per page;
- size-class firsts;
- first-catch provenance (character, page, date), after Curator's per-copy history (curator-addon.md:24).

Real trophy weights are facts. Rolled weights always carry a "rolled" badge.

## 4. Rarity model (fishing loot is almost all Common, so the addon assigns rarity: README.md:117; forever-fishing.md:18)

### 4.1 Layers

| Layer | When | Values | Notes |
|---|---|---|---|
| A. Species tier | Curated | T1–T5 from availability: skill band, pool-only, time or season, event | Not loot odds: no Forever odds exist (README.md:118) |
| B. Real quality floor | At catch | Poor for junk and coins; Uncommon for Bloated and rare event fish | `GetLootSlotInfo` quality (forever-api.md:353) |
| C. Size class | At catch | `r ~ U(0,1)`: Small < .50, Medium < .85, Large < .97, Enormous ≥ .97 | Effective Fishing 150 / 225 / 300 lifts the floor `r` by .10 / .18 / .25 (the skill-floor idea: fishing-log-addon.md:63). Weight = min + (max − min)·r², stored in hundredths (fishing-log-addon.md:431) |
| D. Lunker | At catch, home pages only | 0.5 %; weight max × 1.2–1.6 | "Rare home-water specimens"; wild-only, never bred |
| E. Variant | At catch | 2.5 % per catch, split Pale 45 / Colorway 35 / Gleaming 15 / Gilded 5, so Gilded ≈ 1 in 800. Colorway exists only on multi-skin bodies; elsewhere its share goes to Pale | Bloated is a real-item variant, not rolled |
| F. Genotype | At catch or breeding | Wild genes agree with E, and 8 % carry one hidden recessive (shown as a "carrier" tag). Bred genes are inherited, with mutation | §10 |
| G. Legend | Page trail | Forced Legendary | §3.2 |

**Weight ranges are tank fiction, except one bridge to real items.** For species with real trophy items, the range tops out just under the smallest trophy: Mud Snapper < 10 lb, Catfish < 17, Redgill < 34 (forever-fishing.md:270-276). A real "N Pound" catch therefore enters as a Lunker-class resident at its true weight.

### 4.2 Quality is derived (shown on the card as a sum)

Q = tier (T1 0 … T5 4) + size (Large 1, Enormous 2, Lunker 3) + best variant (Pale or Colorway 1, Bloated or Gleaming 2, Gilded 3) + genes (strain +1, mutant +1, cap +2).
- Q 0–1 is Common, 2–3 Uncommon, 4–5 Rare, 6–7 Epic, ≥ 8 Legendary.
- The real-item floor (B) applies on top.
- Colours come from `ITEM_QUALITY_COLORS` at draw time, so player overrides apply (wow-progression-systems.md:10).

Resulting wild distribution in home waters, computed from C–E:

| Species tier (example) | Common | Uncommon | Rare | Epic | Legendary |
|---|---|---|---|---|---|
| T1 (Raw Brilliant Smallfish) | 95.8 % | 4.2 % | 0.04 % | < 0.001 % | 0 |
| T3 (Raw Mithril Head Trout) | 0 | 95.8 % | 4.2 % | 0.04 % | < 0.001 % |
| T5 (Raw Whitescale Salmon) | 0 | 0 | 95.8 % | 4.2 % | 0.04 % (≈ 1 in 2,400) |

Legends and bred strains are the intended road to Legendary.

### 4.3 Pity and bad-luck protection (DEFAULT 1)

| Counter (visible) | Guarantee | Notes |
|---|---|---|
| Variant | One by 80 catches without one; for a new account, by catch 12 | A get-away (`ERR_FISH_ESCAPED`, forever-fishing.md:70; probe) counts ½. That helps a 1/75 angler |
| Gilded | By 1,000 catches | |
| Lunker | By 250 home-water catches | |
| Legend | The per-band caps in §3.2 | |
| Breeding target | After 2 failed clutches at ≥ 25 % odds for a phenotype, the next clutch contains it | |
| **Shoal Offering** | Release 10 non-notable duplicates of one species for 1 **Lure Charm**. The next catch of a chosen species then rolls a guaranteed variant from those you lack | Adapts Curator's 10 → 1 exchange (curator-addon.md:84). Curator itself has no pity (:23); Blizzard added Battle-Stone pity (wow-progression-systems.md:210) |

There are no loot boxes, keys, gambling, paid rerolls or real money (curator-addon.md:423-424 avoided).

### 4.4 What rarity does (mechanical, inside the tank only)
- **Shedding per hour** by quality: Common 60, Uncommon 90, Rare 135, Epic 210, Legendary 330. Size multiplies it: Large ×1.1, Enormous ×1.25, Lunker ×1.5.
- **Catch shed** is 20 × quality multiplier (1 / 1.5 / 2.5 / 4 / 10).
- **Variant perks:** Gleaming sheds +30 % at night (`GetGameTime`, forever-api.md:266). Gilded flakes are worth 2.
- **Legend aura:** +10 % to residents from the Legend's page in the same basin.

## 5. Residents, the tank and capacity

- **Where a resident can be:**
  - **Display**: rendered, eats, sheds.
  - **Holding Pools**: individual records with no care and no shedding, capped by tier.
  - **Shoals**: non-notable duplicates stacked as counts per species and size class, never capped. *Notable* means a variant, carrier, Large or bigger, Lunker, Legend, bred, renamed or favourited fish.
  - **Nursery**: fry.
  - **Genebank**: unhatched roe.
- **No eviction, ever.** Today `REPO/AzerothAquarium/Sim/Tank.lua:29` drops the oldest swimmer at capacity, and `Main.lua startTank` rebuilds the tank from the capped capture ring. Both are replaced by a persistent store (§16).
- **Release is voluntary and tank-side**: the real item is never touched. Releasing a notable fish asks for confirmation (unlike Vibe's one-click wipes: competitor-addons.md:189).
- **Basins (one aquarium, several waters):**
  - Freshwater from the start, Saltwater at T3, and Wildwater at T5 (deviate, eel, oily and elemental waters).
  - Water type is curated; it is sourced for some species and inferred for others (forever-fishing.md:171-176).
  - In the wrong water a fish is *Uneasy*: −30 % shedding and no breeding.
  - Only the selected basin renders.
- **Display synergies:**
  - Home Waters: 3+ species from one page in a basin, +10 %.
  - Shoal: 3+ of one species, +5 % each (max +15 %).
  - Legend aura: +10 %.
  - Comfort: matched decor tags, up to +15 %.
- **A resident record** holds species, weight (hundredths), size class, variant bits, quality, a compact genotype, provenance, stage, care-days, satiety and flags. That is about 120 bytes in SavedVariables. Keep integers only, since floats are written to 16 digits (curator-addon.md:349).

## 6. Care, sulking and rest (owner-forks.md#decided-fish-care-2026-12-01, owner-forks.md#decided-away-2026-12-01)

| Element | Rule (provisional) |
|---|---|
| Satiety | 0–100. Drains 20 per hour of **logged-in play only**. The sim pauses at logout and, by default, in instances (My Aquarium pauses there too: competitor-addons.md:92) |
| Feeding | The Feed button gives a free basic meal, +40 (DEFAULT 3). Premium meals give +60 and Well-fed (×1.2 shedding for 1 h); their tiers unlock at Cooking 50 / 125 / 200 / 275 |
| Hopper | From T2, serves a basic meal when satiety drops below 30. Holds 20 / 40 / 60 / 90 / 120 rations at T2–T6. Refilling is one click |
| States | Content (≥ 30) sheds 100 %; Peckish (1–29) 60 %; Hungry (0) nothing. Hungry for 30 min of play → **Sulking** |
| Sulking | No shedding, no growth credit, no breeding. The fish hugs the floor facing the glass and shows a grey sulk mark. It never starts offline |
| Recovery | Any meal makes it Peckish at once; it is Content after 10 min fed. No lasting penalty, which fixes the VT's multi-day depression (insaniquarium-virtual-tank.md:394) |
| Scale of neglect | T3, 8 residents, a full hopper of 40: sulking needs about 10 h of play without opening the tank once |
| Rested accrual | +1 *rested catch* per 45 min logged out, ×2 if the character logged out while resting (inn or city: `IsResting` / `PLAYER_UPDATE_RESTING`, curator-addon.md:269). Online in an inn: +1 per 30 min. Cap 40 |
| Rested spend | One per fish catch: ×2 Keeper XP, the better of two variant rolls, and +50 % catch shed. It shows as a blue segment on the Keeper bar, after WoW's rest-as-bonus reframe (wow-progression-systems.md:18,384-385) |
| While you were away | A login ledger: rested gained, and visitors that came and left a gift (missed visits still count: insaniquarium-virtual-tank.md:415) |

Nothing decays offline. The nearest working model is Curator's rest pool, 100 per 8 h up to 300 (curator-addon.md:178).

## 7. Economy (every number provisional; C = catches per fishing hour)

### 7.1 Currencies

| Currency | Sources | Sinks |
|---|---|---|
| **Shimmer** (the one soft currency, after Curator's lesson: curator-addon.md:159) | <ul><li>Catch shed (§4.4).</li><li>Firsts: +50 per new Atlas entry, +40 per coin or salvage.</li><li>Tank shedding.</li><li>Page stars (§3.2).</li><li>Keeper level-ups: +50 × the new level.</li><li>Requests: daily 3 × 150, weekly 1,500.</li><li>Visitor gifts (100–400).</li><li>Release: 5 per shoal fish, 25 × quality multiplier per individual.</li></ul> | <ul><li>Tank tiers (§9.1) and basins (Saltwater 10,000; Wildwater 60,000).</li><li>Premium meals (5–25 each).</li><li>Breeding fee (150 × tier).</li><li>Hatching roe (100).</li><li>Gilded assay (2,000).</li><li>Salvage Merchant decor and themes (100–8,000; daily rotation at fixed prices).</li><li>Companions (1,000–20,000).</li><li>Discipline respec (2,000, halving each week without one).</li></ul> |
| **Derby Ribbons** (cosmetic) | Live Derby personal thresholds (5 / 10 / 20), weekly Guild Ledger (5), Tastyfish Run (10) | Derby decor, plaque frames, banner themes (20–150). No power |
| **Lure Charms** (pity tokens, cap 10) | Shoal Offering, visitors, +3 per Legend | A guaranteed variant roll on the next catch of a chosen species |
| *Not spendable:* Keeper XP, rested catches, Discipline points | §8, §6 | — |

### 7.2 Three income terms
- **Catch term (∝ C).** Shimmer per hour = s̄·C, with s̄ ≈ 20 early (Commons), 30 mid and 50 late, plus the front-loaded firsts. Keeper XP per hour ≈ 2·C plus discoveries. Every pity counter advances ∝ C.
- **Production term (per logged-in hour, independent of C).** P = Σ displayed fed residents × rate × synergy: about 240 at T1, 360 at T2, 850 at T4 and 2,800 at T6. With the tank window closed, only a collector companion gathers. Otherwise flakes stop at 60 per basin, as the VT's screensaver needs a collector pet to earn (insaniquarium-virtual-tank.md:274).
- **Calendar term (fixed real time).**
  - Growth and breeding run on *care-days*: server days with at least one meal (resets via `C_DateAndTime.GetSecondsUntilDailyReset`, wow-progression-systems.md:386).
  - Requests bank for 3 days.
  - Derby and Survey are weekly; seasonal species come for half a year; holidays are yearly.
- **Time to a goal** ≈ max(K / C, shimmer needed / (s̄·C + P), calendar floor).

### 7.3 Time to key goals

| Goal (requirement) | C = 40 | C = 80 | C = 120 | Real-time floor |
|---|---|---|---|---|
| **First upgrade**, T2 (Keeper 2 + 500 shimmer ≈ 10 catches) | ~15 min | ~8 min | ~5 min | — |
| First page complete ★★, starter page (1–2 species; first Large in ≈ 7–15 catches) | 10–23 min | 5–11 min | 4–8 min | — |
| ★★ on a typical band-3 page (4–6 species incl. pool or time-gated) | 4–7.5 h | 2–3.75 h | 1.25–2.5 h | Time-gated species |
| **First rank**, Keeper Rank I = level 5, 2,090 XP (≈ 100–120 catches over 3–4 pages) | 2.5–3 h | 1.25–1.5 h | 50–60 min | — |
| **First Legendary-tier fish**: first Legend (Rank I + ★★ + ≈ 35–60 catches of its species) | 3.4–4.5 h | 1.7–2.25 h | 1.1–1.5 h | — |
| First wild Gilded (expected 800 catches, pity 1,000) | ~20 h | ~10 h | ~6.7 h | Plus a visit to a fishing trainer for the assay |
| First bred variant (two carriers, 1–2 clutches) | — | — | — | 2–4 server days |
| T3 (Keeper 6 + 1 page ★★ + 4,000; ≈ 160–180 catches) | 4–4.5 h | 2–2.25 h | 1.4–1.5 h | — |
| T4 (Keeper 10 + 3 ★★ + 15,000; ≈ 500–600 catches) | 12–15 h | 6–7.5 h | 4.2–5 h | — |
| T5 (Keeper 15 + 6 ★★ + 1 Legend + 45,000) | 32–40 h | 16–20 h | 11–14 h | — |
| T6 (Keeper 22 + 12 ★★ + 3 Legends + 110,000) | 75–90 h | 40–45 h | 27–30 h | — |
| **Endgame rank**, Keeper 30 (≈ 90k XP; Requests supply ~25 %) | 160–200 h | 85–105 h | 60–70 h | Weekly Requests |
| Atlas complete: all ★★★ (~45 Legends), every non-seasonal variant set wild or bred, coin and salvage thresholds (≈ 22–25k catches) | 550–625 h | 275–310 h | 185–210 h | <ul><li>Breeding needs ≥ 4 care-days per generation (a species' set takes 2–4 weeks).</li><li>Band-6 pages need about 300+ effective skill (forever-fishing.md:156-165).</li></ul> |

The economy is calibrated by logging every catch with zone, time and buffs (README.md:212, gap 4). Daily and weekly Requests have no hard cap and bank missed days (wow-progression-systems.md:403,420).

## 8. Progression: Keeper levels, ranks and disciplines

- **Keeper XP sources** (the Atlas gives most of them; account-wide):
  - New species: 100 × tier. A new page entry: 30.
  - New variant: 150 wild or 100 bred, counted separately.
  - First Large / Enormous / Lunker per species: 25 / 50 / 150.
  - Page stars (§3.2).
  - First coin / salvage / decor: 40 / 30 / 20. Strain: 200. First sighting of a visitor: 50.
  - Requests: 60 daily, 600 weekly.
  - Fishing-skill stamps: +75 every 25 skill up to 300 (read as the 4th return of `GetProfessions`, forever-api.md:179,185).
  - Duplicate catch: 2.
  - Rested doubles every catch-derived amount.
- **Curve:** XP(L) = 150·(L−1)^1.9. Cumulative totals: level 2 is 150, 3 is 560, 5 is 2,090, 10 is 9,770, 15 is 22,600, 20 is 40,300, 25 is 62,800 and 30 is 90,100.
- **Ranks every 5 levels:** Pondkeeper, Aquarist, Tidewarden, Reefwright, Fathomkeeper and Keeper of the Atlas.
  - Each rank brings a frame trim.
  - Each brings a **pick-1-of-3**, drawn once and saved so a reload can't reroll it (curator-addon.md:405 adopt).
- **Disciplines:** 3 trees.
  - 1 point per level from 5, so 26 by level 30, against 45 ranks on offer.
  - A tier opens per 5 points in its tree (the vanilla rule: wow-progression-systems.md:164).
  - The respec fee falls over time, as Forever's does (:69).

| Tree | Sample nodes |
|---|---|
| Cartography (collection) | Variant pity −10 / −20 %; Lunker pity −15 %; rumours name 2 waters; tooltips show a page's missing species; a Legend-sign hint |
| Husbandry (care and genes) | Satiety drain −15 %; hopper +25 %; +1 egg per clutch; mutation ×1.25; capstone +1 nursery slot |
| Showmanship (display and social) | Decor budget +15 %; +3 trophy slots; visitors +25 %; shedding +5 / +10 %; capstone +1 companion slot |

## 9. Expansion path: mechanical and thematic

### 9.1 Tank tiers (gated by the collection; names are ours)

| Tier | Display per basin | Holding | Companions | Trophy slots | Nursery / Genebank | Gate | Shimmer |
|---|---|---|---|---|---|---|---|
| T1 Tackle Tub | 4 | 12 | 0 | 3 | — | Start | — |
| T2 Cooper's Cask | 6 | 24 | 1 | 6 | 1 / 30 | Keeper 2 | 500 |
| T3 Glassblower's Basin | 8 | 40 | 2 | 9 | 1 / 30 | Keeper 6 + 1 page ★★ | 4,000 |
| T4 Harbor Tank | 10 | 60 | 2 | 12 | 2 / 60 | Keeper 10 + 3 ★★ | 15,000 |
| T5 Admiralty Aquarium | 12 | 100 | 3 | 18 | 2 / 60 | Keeper 15 + 6 ★★ + 1 Legend | 45,000 |
| T6 Tidecaller's Grotto | 14 | 150 | 4 | 24 | 3 / 90 | Keeper 22 + 12 ★★ + 3 Legends | 110,000 |

- Display counts above the benchmark cap draw as icons (§13).
- Basins: Saltwater needs T3, 10,000 and 2 coastal species caught. Wildwater needs T5, 60,000, 1 special-water species and 1 Legend.

### 9.2 Biomes and themes
- **Visiting a zone with water unlocks its biome theme** (owner-forks.md#decided-beyond-fishing-2026-12-01): a water gradient (today's `REPO/AzerothAquarium/UI/TankWindow.lua:65`), optional music and a backdrop where one exists. ★ Charted then adds the page's ambient decor set.
- **Music** uses `PlaySoundFile` with 363078 (Drowned City), 352864 (Eastwind Shore) or 6837 (High Seas) (wow-assets.md:449-455). Curator plays music fileIDs this way (wow-assets.md:467).
- **Backdrop where a loading screen exists:** Blackfathom Deeps 131823, The Drowned City 7963741, Darkspear Islands 8423398, Zephras Isle 7950679, Sunken Temple 131872 and Deeprun Tram 131834 (wow-assets.md:351-356).
  - Drawing one with `SetTexture(fileID)` is INFERRED; no addon does it (wow-assets.md:374-375). Probe it.
  - Fallback: gradient, caustics and decor.

### 9.3 Decor and budget (the housing model: wow-progression-systems.md:14,334-338)
- **Placement cost by size:** Tiny 2, Small 5, Medium 10, Large 20, Huge 40.
- **Budget:** 60 at Keeper 1, +20 a level, plus tier bonuses (≈ 700 at 30).
- **Each piece also has** a quality, a first-acquisition XP bonus and comfort tags: Plants, Coral/Rock, Wreck, Treasure, Relic, Light.
- **Seasonal decor has comfort 0** (DEFAULT 4).
- **Placement:** drag in Decor mode, front or back layer, saved per basin.
- **Models load by fileID** (wow-assets.md:286-327). Curator's only evidence for this route is pcall-wrapped (README.md:102), so probe every piece. Fallback: decor icons (wow-assets.md:335-345).

### 9.4 Decor sources

| Source | Examples (fileIDs from wow-assets.md §5) |
|---|---|
| Salvage | Chests 196976 / 196982, floating barrel 199713, skull pile 190400, giant clam 196998 / 196999, wrecked rowboat 190677 |
| Coin Purse | Gold piles 200137 / 200136 / 200135, Ahn'Qiraj chest 200952 |
| Page sets (★ ambient set, ★★ signature piece) | Seaweed 200829 / 200840, plant 200819, coral tree 201355, coral 201354, barnacle rock 201352, starfish 201331, lanterns 198327 / 191096 |
| Expedition relics (dungeon clears and reputation; §11) | Naga priestess statue 201452 (Blackfathom), Deadmines anchor 197836, Booty Bay anchor 197838, serpent statue 190304, naga trident 366782 |
| Derby | Fishing pole 189093, tackle box 189092, fish rack 189091, bobber 201000 |
| Holidays (yearly) | Lunar Festival lanterns 199855–199858 (wow-assets.md:333); others ID TBD from wow-assets.md's GO path list |

### 9.5 Companions (the VT's helper pets as mechanics: insaniquarium-virtual-tank.md:16; our own names)

| Companion (display) | Role | Unlock |
|---|---|---|
| Scuttler (crab 342; A via Curator: wow-assets.md:502) | Gathers shimmer, even with the window closed | T2 + Keeper 3 + 1,000 |
| Paddlefoot (sea turtle 1244; A: :506) | Halves sulk recovery; Uneasy fish lose only 15 % | T3 + Keeper 8 |
| Gurgler (baby murloc 15369; DB2 only, probe) | Hopper +50 % | T4 + Keeper 12 |
| Valet (makrura 2835; A: :522) | +5 comfort; tidies decor | T5 + 6 pages ★ |
| Escort (toothless shark 143835; A: :512) | Legend aura +5 % | T6 + 3 Legends |

### 9.6 Visitors
- **Pacing:** about 1 visitor per 45 min with the tank open. Each stays 2–5 min. Missed ones are logged and still leave a small gift.
- **Holiday visitors** appear yearly and leave holiday decor.
- **The rumour-bearer** (frog 6296) brings a Lure Charm for the species an innkeeper named.
- **The derby herald** (seagull 145329, DB2 only) brings ribbons.
- **Expedition visitors** after clears and reputation tiers bring relics: naga 4763, siren 4973, makrura 1246, threshadon 2836 and gilgoblin 144023.
- **The kelp elemental** (129945, DB2 only) is a rare Wildwater visitor.

## 10. Genetics (owner-forks.md#decided-breeding-2026-12-01): genes serve the collection

| Locus | Alleles and dominance | Phenotype | Visual channel (§13) |
|---|---|---|---|
| Hue | H (wild) > h | hh = **Pale** | Desaturation |
| Colorway | The body's skins, wild skin dominant | A non-default skin = **Colorway** (Azure / Amber / Crimson on Frenzy) | Skin swap |
| Gleam | G (rare) > g | G_ = **Gleaming** | Glow |
| Gild | D (wild) > d | dd = **Gilded** | Glint overlay, gold plate |
| Size S1–S3 | +/−, additive | Size percentile bias ±.15 | Scale |
| Temperament | Calm / Bold / Shy / Restless | Motion style (`REPO/AzerothAquarium/Sim/Motion.lua:12`) | Motion |
| Traits (2 alleles, both express; a homozygous "pure" pair +50 %) | Thrifty (+10 % shedding), Hardy (−25 % drain), Social (+5 % per same species, max 15), Nocturne (×1.3 at night), Prolific (+1 egg), Showy (+trophy value), Gentle (soothes sulkers), Keen (×1.5 mutation in offspring) | Mechanical | Card icons |

**Inheritance and mutation**
- **Inheritance:** each locus is Mendelian, one allele from each parent.
- **Size:** the child's r = clamp(mean of the parents' r + S bias + N(0, .08)).
- **Mutation:** μ = 0.8 % per locus per egg. It flips an allele to h, d, G, another colorway or a new trait.
- **Lunker is never inherited.** Some things only the wild gives, which keeps fishing at the centre (owner-forks.md:69).

**The breeding loop**
1. Pick two Adult, Content residents of one species in their correct-water basin, with a nursery slot free. Pay 150 × tier.
2. The Punnett odds show before you commit.
3. After 1 care-day a **clutch of 3 eggs** arrives, with every genotype and phenotype shown.
4. Hatch one. The rest go to the **Genebank** as roe (cap 30 / 60 / 90), or are released.
5. The fry takes 1 care-day to become a juvenile and 1 more to become an adult. Each parent then rests 2 care-days. A generation is ≥ 4 care-days.

**How genes meet rarity and capacity**
- Bred fish use the same Q (+1 strain, +1 mutant).
- The Atlas ticks wild and bred variants separately. A species' **Variant Set** completes with each variant in either form; a "Wild Set" is the prestige version.
- When the nursery, Genebank or Holding is full, breeding is **blocked rather than lossy**.

**Strains.** The **Breeder's Folio** lists 12 hidden named combinations (hidden unlock conditions as in AbyssRium: insaniquarium-virtual-tank.md:436):
- Moonsilver = Pale + Gleaming;
- Ghostgild = Pale + Gilded;
- Sunforged = Amber + Gilded;
- Pureblood = a homozygous trait;
- and 8 more.

**Worked example.** Two wild Pale carriers (Hh × Hh) give 25 % Pale per egg, so 58 % for at least one in a clutch. Breeding pity guarantees one in the third clutch, so expect 2–4 server days.

## 11. Azeroth feeds the Atlas (owner-forks.md#decided-beyond-fishing-2026-12-01)

| Activity | What it feeds | Client signal | Status |
|---|---|---|---|
| Cooking skill | Premium meal tiers at 50 / 125 / 200 / 275. The owner's Cooking 300/300 (forever-api.md:189) unlocks all four on day one | 5th return of `GetProfessions` + `GetProfessionInfo`; `SKILL_LINES_CHANGED` (forever-api.md:181,185-186) | V (code path) |
| Cooking a fish dish | +3 premium meals ("Chef's Ration") | "You create" via `LOOT_ITEM_CREATED_SELF` / `CHAT_MSG_LOOT` (curator-addon.md:267). Dish item IDs TBD from Forever cooking data | probe |
| Inn rest | Rested-catch accrual (§6) | `IsResting`, `PLAYER_UPDATE_RESTING` (curator-addon.md:269) | probe |
| Innkeeper rumours | Names a missing species and a page. For 3 days, its first catch earns ×3 XP and a guaranteed variant roll | `GOSSIP_SHOW` + NPC ID from `UnitGUID("npc")` (curator-addon.md:271). Innkeeper NPC IDs TBD from QuestieDB | probe |
| Exploring | First visit to a watered zone opens its page and unlocks its biome theme and a postcard decor | `ZONE_CHANGED_NEW_AREA` + `C_Map.GetBestMapForUnit`, re-read after a delay (forever-api.md:269-270); `UI_INFO_MESSAGE` discovery (curator-addon.md:259) | V / probe |
| Holidays | Seasonal visitors, decor and Seasons entries, yearly and without power (DEFAULT 4) | `C_Calendar.OpenCalendar` → `GetHolidayInfo` (forever-api.md:268). Forever's dates are undecoded (wow-progression-systems.md:431). Fallback: curated windows | probe |
| Extravaganza | **Tastyfish Run** tank event, Trophy Wall plaques, and a plaque for the Master Angler quest 8193 | Catches of 19807 / 19803 / 19805 / 19806 / 19808 (forever-fishing.md:101-105). Fallback window Sunday 14:00–16:00 (forever-fishing.md:91; fishing-log-addon.md:386); calendar visibility unknown (forever-api.md:274); `QUEST_TURNED_IN` (curator-addon.md:258) | probe |
| Fishing quests | Angler's Quests page and plaques | `QUEST_TURNED_IN` for 6607, 99143, 97065–97067 and 97904 (forever-fishing.md:59,77,104,113) | probe |
| Dungeons | Expedition relics, visitors, themes | `ENCOUNTER_END` keyed by encounter ID; its success flag can be secret (competitor-addons.md:354; curator-addon.md:262). Encounter IDs TBD from DungeonEncounter for wowf 71139 (README.md:216) | probe |
| Reputation | Commendation decor at Honored / Revered | `C_Reputation.GetFactionDataByID` (in the probe's API list). Faction IDs TBD | probe |
| Fishing skill | Stamps (§8); size-floor lift (§4.1) | `GetProfessions` 4th return (forever-api.md:179) | V (code path) |

Fishing stays the centre: these are unlocks and inputs, not replacements (owner-forks.md:69).

## 12. Social from the start (owner-forks.md#decided-social-2026-12-01)

**Features**
- **Guild Atlas board:** pages, Legends and showcases.
- **Two records boards:**
  - Real Trophies: item-based weights.
  - Tank Records: rolled weights, always badged "rolled · self-reported".
- **Live Derby** (guild or party, 30 or 60 min, opt-in) and a weekly **Guild Ledger** of new Atlas entries.
- **Open House:** view a guildmate's tank.
- **Notable-catch feed:** opt-in, batched and mutable. A guild once dropped Curator over alerts it couldn't mute (curator-addon.md:248).
- **Copyable brag text**, which needs no addon messages.

**Wire format.** One prefix, `AzAq`, with a version digit and parts of ≤ 220 bytes. Small messages use base-36 text fields. VISIT uses CBOR → Deflate → Base64, and its ~300 B is the size after encoding.

| Message | Route | Size | Rate |
|---|---|---|---|
| HELLO: version, Keeper level, species count, ★ / ★★ / ★★★ counts, 3 showcase residents | GUILD | ~60 B | Once per login, with 10–60 s jitter |
| SUM (board request and reply) | WHISPER | ~120 B | On opening the board |
| REC: up to 8 records (species, weight, size, day, page) | GUILD | ~120 B | Debounced 60 s, ≤ 1 per min |
| DERBY: up to 10 catches (itemID, offset, quantity) | GUILD / PARTY / RAID | ~90 B | ≤ 1 per 10 s during a derby |
| VISIT: 12 residents + 20 decor + theme | WHISPER | ~300 B encoded, in 2 parts | On request (encoding utilities: forever-api.md:289) |
| FEED: a notable moment | GUILD | ~30 B | ≤ 1 per 2 min |

**Sending rules**
- **Throttle:** a client send budget of 6 tokens, refilled 1 per 1.5 s, which sits under the reported 10 per prefix refilling 1/s (forever-api.md:284, LEAD).
- **Priority:** derby, then visit, then records, then hello. Bulk is dropped past 50 queued.
- **Result codes:** read `Enum.SendAddonMessageResult`. Back off on 3 (throttle); queue on 11 (lockdown) until `ADDON_RESTRICTION_STATE_CHANGED` (forever-api.md:282,305,311).
- **No sends** in combat or instances by default (as My Aquarium: competitor-addons.md:355).
- **Distributions:** GUILD, PARTY, RAID and WHISPER only. Custom channels carry no addon messages on Forever (fishing-log-addon.md:22,418), and addons can't post in public chat (forever-api.md:288).

**Honesty rules**
- Rolled values (weights, size classes, variants, genotypes and bred strains) are badged "rolled · self-reported".
- Plausibility filters:
  - weight ≤ the species ceiling × 1.6;
  - ≤ 3 catches per 3 s (The Fishing Log's check: fishing-log-addon.md:197-204);
  - derby catches only inside the window ± 60 s;
  - the current protocol version only.
- **Podium plaques score only real-item facts:** distinct species, fish count, real trophy items, curios. Rolled formats award nothing beyond a badge.
- Received data never changes the receiver's collection.
- Boards say "honour system": a tampered client can forge (fishing-log-addon.md:18,479).

**Identity**
- Key players by the `CHAT_MSG_ADDON` sender string, "First-Surname". Never add a realm, because realm APIs return "" (fishing-log-addon.md:421-422; curator-addon.md:320-325).
- Chat tokens travel as plain text and are rendered by receivers through a chat filter, because the server refuses custom hyperlinks (fishing-log-addon.md:424; probe).

**Trial and Veteran accounts** cannot send (forever-api.md:287, LEAD).
- Detect this from the result of a real send; `AreOutgoingAddonChatMessagesRestricted()` is unreliable (forever-api.md:286).
- If they can still **receive** (probe), they see every broadcast board, showcase and derby scoreboard read-only, and earn personal derby ribbons without a podium place.
- They cannot request visits; they see each member's last HELLO showcase instead.
- If receiving also fails, they get a local-only mode plus brag text. Their screen says "Receive-only account: your catches stay local".

## 13. Visual plan: the hybrid look (owner-forks.md#decided-fish-look-2026-12-01)

**Renderer.**
- One `ModelScene` per visible basin, with actors from `CreateActorPool` and clicks and labels through `Project3DPointTo2D` (forever-api.md:202,216-219).
- Actor positions update at ≤ 30 Hz; models clear on hide.
- Item icons stay on labels, Atlas cards, toasts and trophies (`C_Item.GetItemIconByID`, wow-assets.md:190).
- The fallback sprite is today's mirrored icon (`REPO/AzerothAquarium/UI/TankWindow.lua:128`) inside the clipping layer (`:88`).

**Variant channels** (`ModelSceneActor` has no tint, only desaturation, alpha, scale, spell kits and gradient masks: README.md:140):

| Variant | 3D channel | Evidence | 2D or icon fallback |
|---|---|---|---|
| Size, Lunker, Bloated, Legend | `SetScale` | Method present | Sprite size |
| Colorway | Another display of the same body: Frenzy 245 / 7449 / 15234; crab 342 / 979 / 1938 / 147042 | A (Curator) except 147042, which is DB2 only | `SetVertexColor` (forever-api.md:232) |
| Pale | Actor `SetDesaturation` | Present; effect unprobed | `SetDesaturated` |
| Gleaming | `SetSpellVisualKit`, kit ID TBD (kits never researched: wow-assets.md:72,582) | probe | ADD-blend halo of `IconAlert` 457293 (A: wow-assets.md:215), pinned at the projected point |
| Gilded | 2D glints of `star4` 131010 (A: wow-assets.md:213) over the actor, plus the gold artifact border atlas (wow-assets.md:273) | A (textures) | Same |
| Legend | Scale + halo + orange plate | — | Same |

**Body map** (about 28 species on 6 model bodies, 8 displays, plus one icon-only species; display IDs from wow-assets.md:82-118,490-527):

| Body | Grade | Species (itemID: skin, scale, motion) |
|---|---|---|
| Small fish 4878 | A | Brilliant Smallfish 6291 (0.6, darter); Slitherskin Mackerel 6303 (0.7, darter); Sagefish 21071 (0.8); Greater Sagefish 21153 (1.0); Whitescale Salmon 13889 (1.2) |
| Frenzy 245 Azure | A | Loch Frenzy 6317 (0.8); Rainbow Fin Albacore 6361 (0.9, surface); Rockscale Cod 6362 (1.0, bottom); Mithril Head Trout 8365 (1.0); Nightfin Snapper 13759 (1.0, lurker) |
| Frenzy 7449 Amber | A | Longjaw Mud Snapper 6289 (0.8, bottom); Bristle Whisker Catfish 6308 (1.0, bottom); Spotted Yellowtail 4603 (1.0); Sunscale Salmon 13760 (1.1, surface); Summer Bass 13756 (1.15); Speckled Tastyfish 19807 (0.7) |
| Frenzy 15234 Crimson | A | Redgill 13758 (1.0); Firefin Snapper 6359 (0.9, darter); Glossy Mightfish 13754 (1.15); Large Raw Mightfish 13893 (1.35, lurker) |
| Piranha 143514 | DB2, probe | Deviate Fish 6522 (0.9, darter); Oily Blackmouth 6358 (0.9, bottom); Plated Armorfish 13890 (1.2, bottom) |
| Lionfish 149177 | DB2, probe | Whimsyfin 251524 (0.8, drifter); Spinefin Halibut 8959 (1.1, bottom) |
| Sea snake 142288 | DB2, probe | Stonescale Eel 13422 (0.6, lurker); Lightning Eel 13757 (0.7, darter). There are no eel creatures (wow-assets.md:11,53) |
| Crab 147042 | DB2, probe | Darkclaw Lobster 13888 (0.7, bottom) |
| Icon only | — | Raw Winter Squid 13755 (icon 133899; no squid model: wow-assets.md:53,151) |

- **Honest cost:** Frenzy-bodied species look alike. Identity comes from skin, scale, motion style, the name plate and the Atlas card. A Crimson Loch Frenzy resembles a Redgill; the plate settles it.
- **Visitors and companions** use the non-fish bodies (§9.5–9.6), so the tank feels varied without giving fish the wrong silhouettes.

**If the benchmark says 3D is too costly.** The benchmark is being built in the working tree (uncommitted on 2026-12-01) as `/aquarium bench`. It runs 5 / 15 / 30 actors against PlayerModels, a tint panel, `GetFramerate` and `C_AddOnProfiler` (forever-api.md:219). Pass: addon time ≤ 2 ms and FPS drop ≤ 10 % (provisional).

| Step | Fallback |
|---|---|
| (1) N3D cap | The largest N that passes renders in 3D; everyone else is an icon sprite |
| (2) Heroes only | Only Legends, Lunkers, Gilded residents and companions render in 3D |
| (3) Inspect-only 3D | The tank is all icons; the 3D model appears only in the resident card, one at a time (Curator's live-3D-on-request pattern: curator-addon.md:301) |

Step (3) departs from the decided look, so it goes back to the owner as a fork.

## 14. UI screens

| Screen | Contents |
|---|---|
| Tank window (today's slice, extended) | <ul><li>Basin tabs.</li><li>Keeper bar with a rested segment; shimmer count.</li><li>Feed / Refill / Sweep / Decor / Breed buttons.</li><li>Companion row; sulk and hunger marks; click a resident for its card.</li></ul> |
| Collector's Atlas | <ul><li>World → band → page.</li><li>A species grid of silhouettes and caught icons.</li><li>Stars, the Legend trail with its pity bar, curios, records.</li><li>A "next missing" list and rumours.</li></ul> |
| Species card | <ul><li>Best weights and size pips.</li><li>Variant grid (wild and bred ticks).</li><li>Residents owned; Folio strains.</li></ul> |
| Resident card | Name (renamable), species, weight, size, variant, quality as the sum of its layers, genotype, provenance, mood, care-days, assay number |
| Trophy Wall | Plaques on a wooden nine-slice (`Neutral-NineSlice`, A: wow-assets.md:226), an archive, coin frames |
| Collections | Coin Purse, Salvage Ledger, Visitors' Log, Seasons, and a decor inventory with a budget meter |
| Hatchery | Pair picker with Punnett odds, clutch view, Genebank, Breeder's Folio |
| Holding | Individuals and shoals; swap into display; release with confirmation; Shoal Offering |
| Requests and Wishes | Daily and weekly Requests (banked); 3 Wishes pinned under the quest tracker (The Fishing Log's goal idea: fishing-log-addon.md:454) |
| Guild Hall | Guild Atlas board, both records boards, derby board and live scoreboard, Open House, feed toggles |
| Toasts, recap, options | <ul><li>Toasts: commit first, animate second; queued out of combat and game dialogs (curator-addon.md:233-246).</li><li>The away ledger.</li><li>Options through `Settings.RegisterCanvasLayoutCategory` (forever-api.md:16,241): render mode, model cap, verbosity, social opt-ins.</li></ul> |

## 15. Data: what is read at runtime, what is curated

| Data | Runtime or curated | Source |
|---|---|---|
| Catch facts: itemID, quantity, quality, icon, name | Runtime | `LOOT_READY` + `IsFishingLoot` snapshot, committed on `CHAT_MSG_LOOT` (forever-api.md:7,63-64). Names are read at runtime because Forever renamed items (forever-fishing.md:21) |
| Page, subzone, day or night, server day, resets | Runtime | forever-api.md:266-270; wow-progression-systems.md:386 |
| Fishing and Cooking skill, resting, logout time | Runtime | forever-api.md:179-189; curator-addon.md:269 |
| Holidays, encounters, quests, reputation, NPCs | Runtime events plus curated IDs (TBD) | §11 |
| Quality colours | Runtime | wow-progression-systems.md:10 |
| Species: tier, water, body, skin, scale, weight range, home pages, time or season flags, variant set | Curated | forever-fishing.md:178-207,355-362; wow-assets.md:82-118 |
| Category sets: trophy, event, quest, Bloated, coin, junk, container | Curated | forever-fishing.md:101-105,231-303 |
| Page lists, bands, Legends (our fiction) | Curated plus observed | forever-fishing.md:131-137,156-207 |
| Decor, companions, visitors, themes, sounds | Curated | wow-assets.md:82-118,286-345,351-356,409-432,449-455 |
| Unknown-ID log and personal C | Runtime → curation | forever-fishing.md:390; README.md:212 |

## 16. Module map (onto today's layout; luacheck keeps Core/, Sim/ and Data/ pure)

| Layer | Module | Status | Job |
|---|---|---|---|
| Core (pure) | Init, Util, EventBus, Capture | Keep | — |
| Core | SavedData | Extend | Schema 1 → 2 (`accountMigrations[2]`, `REPO/AzerothAquarium/Core/SavedData.lua:31`). Seeds the Atlas and store from `capture.catches`, which stays as evidence. Migration test (AGENTS.md:34) |
| Core | Rng, Codec, Ledger | New | Seeded streams per purpose (moving `Motion.newRng`, `Sim/Motion.lua:102`); base-36 and parts codec; commit-first currency ledger |
| Sim (pure) | Motion | Keep | Temperament picks a style |
| Sim | Basin (replaces Tank) | Rework | Display, holding, shoals; **no eviction** |
| Sim | Store, Roll, Rarity, Pity, Atlas | New | Records; catch rolls; Q score; counters; pages, stars, trails, records, collections |
| Sim | Care, Production, Rested, Calendar | New | Satiety, hopper, sulk; flakes, tray, collectors; rest; care-days, Requests, derby schedule, seasons (server time injected) |
| Sim | Genetics, Progression, Decor, Visitors, Social | New | Punnett odds, mutation, clutches; Keeper, ranks, tiers, disciplines; budget, comfort; visit scheduling; message model and plausibility |
| Data (pure) | Species, Bodies, Pages, Catches, Decor, Companions, Visitors, Themes, Sounds, Unlocks, Holidays | New | Each row cites its source. Today's uncommitted `Data/ModelCandidates.lua` and `Data/FishingSpells.lua` feed Bodies and CatchSource |
| Adapters | WoWEnv | Keep | Resolve, call, `isSecret` |
| Adapters | CatchSource, Skills, World, Clock, Comms, Chat | New | Promote `Probe:OnLoot`'s window logic (2 s idempotency: forever-api.md:111; skip money slots: :113; quantity-aware for Luremaster stacks: fishing-log-addon.md:381). Professions; zone, rest, calendar, encounters, quests, rep, NPC panels; server and game time; prefix, send budget and lockdown; plain-token rendering |
| Capture | Probe | Keep | Plus an unknown-ID logger |
| Capture | Bench, CommTest | In progress (uncommitted) | Render benchmark; distribution test |
| UI | TankWindow | Extend | Renderer interface: IconRenderer (today) and ModelRenderer |
| UI | Atlas, cards, Trophy Wall, Collections, Hatchery, Holding, Requests, Guild Hall, Toasts, Recap, Options | New | §14. Many small files, to stay clear of Lua's 200-local limit (competitor-addons.md:311) |

## 17. Milestones

| Milestone | Contents | Cut | Exit check (evidence tier) |
|---|---|---|---|
| **M0 Ground truth** | <ul><li>Fishing-window capture.</li><li>`/aquarium bench` and `/aquarium commtest` (in the working tree).</li><li>Display, fileID, atlas and sound probes.</li><li>A catches-per-hour baseline at 1/75.</li></ul> | — | Captures in `fixtures/captures/` (client-verified) |
| **M1 First Catch, First Page** (first playable) | <ul><li>CatchSource; Store + schema 2; Roll, Rarity, Pity; 9 starter and band-2 species (6291, 6303, 6289, 6361, 6317, 6308, 21071, 251524, 6522).</li><li>Their pages: Elwynn 1429, Stormwind 1453, Zephras Isle 2521; other uiMapIDs TBD from QuestieDB (forever-api.md:270).</li><li>Atlas with ★ / ★★ and records.</li><li>Icon tank with Display / Holding / Shoals; Feed → flakes → sweep; T2.</li><li>Keeper 1–5 with pick-1-of-3; toast queue; save prompt; brag text.</li></ul> | 3D, care states, hopper, rested, companions, Trophy Wall (a records list only), decor placement (curios logged only), Legends, genetics, guild comms, basins, biomes, activity hooks, visitors, disciplines, Requests | The owner fishes 15–20 min at 1/75 in a starter zone, sees a page ★, a variant and T2, then `/reload` → `make captures` shows schema 2 with residents (client-verified) |
| M2 Living Tank | Care, sulk, hopper, rested; Trophy Wall; Coin Purse and Salvage → decor with budget; Scuttler and Paddlefoot; Legend trails; T3; 3D renderer if M0 passes | — | Owner session plus captures |
| M3 Guild Atlas | Comms (HELLO / SUM / REC / FEED / VISIT); boards; Live Derby; receive-only mode | — | Two guild accounts exchange messages (captures) |
| M4 Bloodlines | Genetics, Nursery, Genebank, Folio, Gilded assay | — | Bred variant seen in game |
| M5 Wide World | Activity hooks, basins, visitors, holidays, T4–T6, disciplines, Requests | — | Per-hook captures |
| **v1.0** | M1–M5. Social is in the first full version, as owner-forks.md:41-42 requires | — | — |

## Must-answer list

1. **Surplus offspring.**
   - Breeding can't overflow: it needs a free nursery slot (1 / 2 / 3 by tier), and each clutch hatches only the egg you choose.
   - Siblings wait as roe in the Genebank (cap 30 / 60 / 90) to hatch later, or are released.
   - Hatched surplus moves to Holding Pools (12–150 individuals by tier), where it doesn't eat, sulk or shed. Non-notable wild duplicates stack in uncapped shoals.
   - Voluntary release pays shimmer (§7.1), and the Atlas keeps each released fish's provenance and lineage record.
   - When everything is full, breeding is **blocked, never lossy**. Nothing owned is ever evicted (§5, §10; owner-forks.md#decided-fish-care-2026-12-01, #decided-breeding-2026-12-01).
2. **Rarity from Common loot.** Quality is derived, not rolled (§4):
   - Q = species tier (curated from availability) + size class (a per-catch roll) + best variant (2.5 % per catch; Gilded ≈ 1 in 800) + Lunker (0.5 % in home waters) + genes (strain or mutant).
   - Real item quality is a floor: Bloated fish are Uncommon, junk is Poor.
   - Legends are forced Legendary.
   - Pity covers variants (80, or 12 for a new account), Gilded (1,000), Lunkers (250), Legends (60–200), breeding targets (third clutch) and Shoal Offerings.
   - Odds and counters are shown, and there is nothing to buy.
3. **About 28 species on few bodies** (§13; owner-forks.md#decided-fish-look-2026-12-01):
   - 5 on the small-fish body 4878 and 15 across Frenzy's three skins (245 / 7449 / 15234).
   - 3 on the piranha 143514, 2 on the lionfish 149177, 2 on the sea snake 142288, 1 on the crab 147042, and the squid as an icon.
   - Identity comes from skin, scale, motion, plates and the Atlas card. Variants use skin swaps, desaturation, spell kits (probe), scale and 2D glint or halo overlays, never actor tint.
   - If the benchmark fails: cap N 3D models with icons for the rest, then 3D for heroes only, then 3D only in the resident card. That last step goes back to the owner.
4. **First 30 minutes at Fishing 1/75 in Elwynn** (Raw Brilliant Smallfish only; C ≈ 40, get-aways below 25: forever-fishing.md:61-62,180). Every beat works on duplicates of one species:
   - **0:00** The welcome card; the Atlas opens on Elwynn; an empty Tackle Tub.
   - **0:02** Catch #1 reveal. Atlas entry, page ★ Charted, Keeper 2 with a pick-1-of-3, about 220 shimmer.
   - **0:04–0:06** Duplicates swim in. The Feed nudge leads to pellets, chasing (`Motion.seek`, `Sim/Motion.lua:50`), the first flakes and a sweep. A get-away adds ½ to variant pity.
   - **0:08–0:12** Display is full at 4, so catch #5 goes to a Holding shoal. The first Large (15 % per catch; 80 % likely by catch 10) gives a size record and **Elwynn ★★**.
   - **~0:15–0:18** Shimmer reaches 500: **the first upgrade, Cooper's Cask** (display 6, hopper and companion slot shown as next goals).
   - **≤ 0:18** Catch #12 at the latest guarantees the first variant, for example a **Pale Smallfish**: a big reveal and a variant-grid tick.
   - **0:20** The first Requests appear, one of them "fish a new page": Stormwind's Longjaw Mud Snapper.
   - **0:20–0:30** The shoal grows. Each catch is a 3 % Enormous chance, and Wishes suggest the next pages. Skill has climbed to about 21 (at most +1 per landed fish: forever-fishing.md:61).
   - **0:30** A trip summary, plus a save reminder with a secure `/reload` button (`ReloadUI` is reported blocked: curator-addon.md:353; probe). Keeper XP is about 430–540 by now.
   - **Just past the half hour at C = 40** (inside it at C ≥ 60): the skill-25 stamp (+75 XP; get-aways stop in this water, LEAD) at about catch 24, then Keeper 3 (560 XP) and another pick-1-of-3 at about catch 25–30.
   - At C = 80 every beat comes about twice as fast.
5. **Social wire** (§12; owner-forks.md#decided-social-2026-12-01):
   - Prefix `AzAq` on GUILD, PARTY, RAID and WHISPER.
   - Messages: HELLO ~60 B once per login; REC ~120 B at ≤ 1 per min; DERBY ~90 B at ≤ 1 per 10 s in a derby; VISIT ~300 B in 2 parts by whisper; FEED ≤ 1 per 2 min.
   - Throttle: a send budget of 6 tokens refilled every 1.5 s, priorities, result-code back-off, and no sends in combat or instances.
   - Rolled values (weights, size classes, variants, genotypes, strains) are badged "rolled · self-reported" and pass plausibility filters. Podium plaques score only real-item facts.
   - Trial and Veteran accounts can't send (LEAD). If they can receive (probe), they see boards read-only; otherwise they get a local mode with brag text.
6. **First playable is M1, "First Catch, First Page"** (§17):
   - Real catches feed the Atlas, rolls and pity, an icon tank with Holding and shoals, Feed and shimmer, and the T2 upgrade, with persistence and migration.
   - Cut: 3D, care and rest, Legends, genetics, social comms, decor, activity hooks.
   - The ladder: M0 ground truth → M2 Living Tank → M3 Guild Atlas → M4 Bloodlines → M5 Wide World → v1.0, which includes social.
7. **Economy in C** (§7):
   - **Shimmer.** Sources: catch shed ∝ C, tank shedding per logged-in hour, firsts, page stars, level-ups, Requests, visitors, release. Sinks: tiers, basins, meals, breeding, assay, decor, companions, respec.
   - **Derby Ribbons** (cosmetic) come from derby thresholds and are spent on derby decor.
   - **Lure Charms** (pity tokens) come from Shoal Offerings, visitors and Legends, and are spent on guaranteed variant rolls.
   - Income is s̄·C + P + calendar. At C = 40 / 80 / 120:
     - first upgrade ~15 / 8 / 5 min;
     - first rank 2.5–3 h / 1.25–1.5 h / 50–60 min;
     - first page ★★ 10–23 / 5–11 / 4–8 min (starter) or 4–7.5 / 2–3.75 / 1.25–2.5 h (band 3);
     - first Legend 3.4–4.5 / 1.7–2.25 / 1.1–1.5 h;
     - Keeper 30 160–200 / 85–105 / 60–70 h;
     - Atlas complete 550–625 / 275–310 / 185–210 h, plus care-day floors.
8. **Non-fishing activities** (§11; owner-forks.md#decided-beyond-fishing-2026-12-01):
   - Cooking skill unlocks premium meals (`GetProfessions` 5th return); cooked dishes add rations (`LOOT_ITEM_CREATED_SELF`, probe).
   - Inns: rest accrual (`IsResting`) and rumours (`GOSSIP_SHOW` + NPC ID, probe).
   - Exploring opens pages and themes (`ZONE_CHANGED_NEW_AREA`, `C_Map`).
   - Holidays bring yearly visitors and decor (`C_Calendar.GetHolidayInfo`, probe); the Extravaganza brings a Tastyfish Run, plaques and a quest plaque (catch IDs, a Sunday window, `QUEST_TURNED_IN`).
   - Quests, dungeons and reputation give pages, relics and visitors (`QUEST_TURNED_IN`, `ENCOUNTER_END` by encounter ID, `C_Reputation`; IDs TBD).
9. **Distinct from rivals** (DEFAULT 2):
   - **My Aquarium** (competitor-addons.md:7-9,71-75,127-132): no bucket, since catches go straight to display or Holding and are never auto-released. No pearls (shimmer comes from fed residents and the Atlas). No dungeon ornaments (Expedition relics keyed by encounter ID). Rarity is per catch and mechanical, not a 3-species flag. Basins have real water rules, tiers go past 10 fish, fish never die, and all art is in-client.
   - **Vibe**: no icon-only fish, no cosmetic-only rarity, no death clocks, no unconfirmed wipes (:156-164,189).
   - **SuperRod**: not decoration; real catches swim (:206-211).
   - **The Fishing Log and OneCast**: they have no tank and no currency, and The Fishing Log's ranks gate nothing (fishing-log-addon.md:19-20). Our collection builds the aquarium. Classic odds aren't claimed as Forever's (competitor-addons.md:231). Their terms are renamed (fishing-log-addon.md:470).
   - **Curator**: pity everywhere; no cases, keys or gambling (curator-addon.md:23,39-42).
   - No rival has a production economy, tank levels or mechanical rarity (competitor-addons.md:17).
10. **Sulk and rest** (§6; owner-forks.md#decided-fish-care-2026-12-01, owner-forks.md#decided-away-2026-12-01):
    - Satiety drains 20 per hour of logged-in play only. Below 30 the fish is Peckish (60 % shedding); at 0 it is Hungry (0 %); after 30 min Hungry it Sulks.
    - Sulking means no shedding, growth or breeding. A meal makes the fish Peckish at once and Content 10 min later.
    - The hopper (20–120 rations) means sulking needs about 10 h of play without opening the tank.
    - Rest: +1 rested catch per 45 min offline (×2 if resting at logout), +1 per 30 min online in an inn, cap 40. Each one doubles a catch's XP, takes the better of two variant rolls and adds +50 % shed.
    - No decay, ever.

## Risks

| Risk | Impact | Mitigation |
|---|---|---|
| The catch pipeline is unseen on a fishing window (README.md:209) | Everything | M0 capture; idempotent handlers; commit on receipt |
| 3D cost and variant channels are unmeasured (README.md:211; wow-assets.md:72,582) | The look and display caps | `/aquarium bench`; the three-step fallback; 2D overlays need no tint |
| Too few fish bodies (README.md:139) | Species read alike | Skins, scale, motion, plates; non-fish bodies for visitors only |
| Page lists are Classic LEAD (forever-fishing.md:16) | Pages could dead-end | Source tags, the 150-catch self-heal, data releases from logs |
| Coins: 30 of 44 evidenced; which Dalaran is open (README.md:191) | An unfinishable set | Count thresholds; never "all 44" |
| No catch-rate data (README.md:118) | Pacing can be off by 2× | Express goals in C; calibrate from personal logs |
| Social: forgery, throttles, Trial blocks, channel churn (fishing-log-addon.md:18,435) | Trust and noise | Badges, real-fact podiums, a conservative send budget, opt-ins, receive-only mode |
| Scope: genetics + social + 3D | Slipped milestones | M1 stands alone; each M ships playable |
| SavedVariables lost on a crash (README.md:154,215) | Lost Legends | Commit-first; save prompts after big moments; export string with a checksum, never a tamper lockout (curator-addon.md:430) |
| Legends feel cheap or grindy | Spine fatigue | Gate on Rank I; band-scaled pity; tune from logs |
| Calendar, encounter, NPC and faction data are missing (README.md:216-217) | Hooks slip to M5 | Curated fallbacks; hooks optional |
| Taint or popups during combat (README.md:218) | Player anger | Pause the sim and toasts in combat; no protected calls in combat (forever-api.md:250) |

## Client probes before building

| # | Probe | Unblocks |
|---|---|---|
| P1 | Fishing loot windows: counts of `LOOT_READY` / `LOOT_CLOSED`; `IsFishingLoot` at `LOOT_READY`; `GetLootSlotInfo` order; `CHAT_MSG_LOOT` timing; auto-loot on and off; a Luremaster stack; get-away errors (README.md:225-228; forever-api.md:412-419) | M1 |
| P2 | `/aquarium bench`: 5 / 15 / 30 actors vs PlayerModels; ModelScene clipping; actor `SetAlpha` (forever-api.md:212-213,219) | §13, display caps |
| P3 | `/aquarium models` over every §13 display, plus visitor and companion IDs (wow-assets.md:570) | Body map |
| P4 | Actor `SetDesaturation`, `SetSpellVisualKit` (find kit IDs), `SetGradientMask`; PlayerModel `SetLight` (README.md:210) | Variant channels |
| P5 | `SetModelByFileID` on §9 decor; `SetTexture` on §9.2 backdrops; `C_Texture.GetAtlasInfo` on the atlases used (wow-assets.md:572-573) | Decor and biomes |
| P6 | `/aquarium commtest`: result codes per distribution, receive path, throttle, a Trial account's send and receive (README.md:220) | M3 |
| P7 | Chat filter rendering a plain token as a clickable link (fishing-log-addon.md:424) | Brag tokens |
| P8 | `ReloadUI` from addon code vs a secure `/reload` button (README.md:196,233) | Save prompt |
| P9 | `C_Calendar.GetHolidayInfo`: holidays and the Extravaganza (forever-api.md:418) | Holidays, derby timing |
| P10 | Innkeeper and fishing-trainer detection: `GOSSIP_SHOW` / `TRAINER_SHOW` + NPC ID | Rumours, assay |
| P11 | `ENCOUNTER_END` payload in a Forever dungeon; fetch DungeonEncounter for 71139 | Relics |
| P12 | `IsResting` at logout; `PLAYER_LOGOUT` ordering versus the SavedVariables write | Rested |
| P13 | The "You create" line for cooked fish dishes | Chef's Rations |
| P14 | `GetGameTime` versus local time; `GetSecondsUntilDailyReset` | Care-days, night perks |
| P15 | Catches per hour at the owner's 1/75, by zone (README.md:234) | The whole §7 calibration |
| P16 | Fishing in the City of Dalaran for coins (README.md:214) | Coin Purse |
