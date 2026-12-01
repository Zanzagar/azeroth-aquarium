# Pitch: Angler's Legacy

Date: 2026-12-01 · Status: pitch (all non-owner items are proposals)

**How to read this.**
- **Citations.** `name.md:N` means line N of `docs/research/name.md`; `README.md` is the research index. Owner decisions are cited by their anchor in `docs/design/owner-forks.md`. Code paths are relative to `AzerothAquarium/`.
- **Provisional numbers.** Any number not quoted from research is provisional and marked **(P)**. Each one is a constant in `Data/Economy.lua`, to be recalibrated from the owner's catch logs, because no Forever catch-rate or drop-rate data exists (`README.md:118`).
- **C** is catches per hour of play; **gl** is Glimmer, the tank's currency.

## The pitch in one breath
Forever gives classes, crafters, PvP and dungeons a Legacy ladder, but its 65 points award nothing for fishing (`wow-progression-systems.md:7,82`; `forever-fishing.md:64`). **Angler's Legacy** builds that missing ladder as an aquarium.
- **Inputs.** Real catches, Fishing skill-ups, cooked dishes, nights at an inn, new zones, holidays and dungeon clears all pay into one account-wide progression spine.
- **The spine.** An Aquarist rank, Deeds that light a Legacy track, three talent trees, standing with an in-world aquarists' society, and a Codex that pays for every first.
- **Output.** The spine's unlocks are what physically grow the tank: more water, new biomes, companions, decor and bloodlines.
- **The moment-to-moment loop** comes from Insaniquarium's Virtual Tank, mechanics only: feed, fish shed currency, collect, reinvest, and owned fish never die.

## Summary
- **Spine (§1).** Aquarist Rank 1–40 from XP; Deeds that pay Tidemarks onto the Legacy track (100 at launch); three talent trees (Keeper, Angler, Shaper); Lantern Society standing, which gates the Exchange; a Codex with first-acquisition XP; and Commissions, Charters and innkeeper Rumours.
- **Rarity (§3.2).** Species tier, per-catch rolls (grade, weight, Lunker, variant) and genes add up to one WoW quality colour, and the colour sets production. Pity meters are visible.
- **Ownership (§3.1).** Every catch is logged and pays. A Keep rule decides which catches become owned residents. Nothing owned is ever lost; surplus is stocked back into the wild for standing.
- **Look (§4).** 33 species ride 9 body-skins of 7 models, labelled with exact item icons. Variants show through actor scale, desaturation and alpha. An in-game benchmark sets a 4-step render ladder.
- **Pacing at C = 80, 1 h a day (P).** First tank upgrade in about 20 min; rank 10 in about 5 h; first Legendary in about 21 h (guaranteed by catch 2,400); rank 40 in about 85 h. Tripling C roughly halves the long goals (MA 7).
- **Social (MA 5).** GUILD, PARTY, RAID and WHISPER only, with a byte budget for each message type. Every receiver can recompute derby weights. Trial and Veteran accounts get listen-only mode and export strings.
- **First playable (MA 6).** M1 "First Cast" turns real catches into rolled residents and adds sulking, Glimmer, ranks 1–10, the Codex, daily commissions, the first tank upgrade and Rested Tide. It doubles as the fishing capture session.
- **Top risks.** The cost of 3D rendering; fishing-window events that have never been captured; an unknown C; and scope, with genetics, social and the spine all at once.

## Pillars
1. **Your fishing finally counts.** Real catches and skill-ups climb a Legacy-shaped ladder that Forever withholds from anglers (`wow-progression-systems.md:7`). Curator counts a catch as one "gather" (`curator-addon.md:32`).
2. **The tank is where progress lives.** Every major unlock is physical: water, biome wings, companions, decor, bloodlines.
3. **Every catch is an individual.** A tank of Brilliant Smallfish still differs by grade, weight, variant and genes, and rarity changes what a fish does (`competitor-addons.md:298`).
4. **Never punished.** Owned fish never die, neglect only makes them sulk, and time away banks a bonus (`owner-forks.md#decided-fish-care-2026-12-01`, `owner-forks.md#decided-away-2026-12-01`).
5. **Honest numbers.** Pity is shown, nothing is bought with luck, and shared rolls are labelled or verifiable. The addon only observes: it never casts, loots, uses, sells, moves or deletes an item.

## 1. The spine: the Angler's Legacy
| Real play (inputs) | Spine track | What it unlocks |
|---|---|---|
| catches, skill-ups, care, Codex firsts, commissions, activities | **Aquarist XP → Rank 1–40** | tank tiers, talent points, companion slots, decor budget, new systems staged by rank |
| one-time account feats (**Deeds**) | **Tidemarks → the Legacy track** | Heritage Reef stages, a companion slot, a frame, titles, a showpiece visitor, bonus talent points |
| rank | **talent points → 3 trees** | tank-side bonuses only |
| commissions, stocking, registrations, patronage | **Lantern Society standing** | Exchange tiers, discounts, T4 and T5 licences |
| first acquisitions | **Codex pages** | XP, standing, page rewards |

**Where the shape comes from.** The shape is Forever's own Legacy System: one-time challenges pay account-wide points that fill a reward track and feed trees (`wow-progression-systems.md:7,64-65,81-85`). The names differ on purpose, because "Legacy Points" is Blizzard's real currency (`wow-progression-systems.md:64`).

**Systems open by rank (P).** Standing counts from minute 0. Rank 1: tank T1, Live Well, Codex, daily commissions · 2: Keeper's Tank licence · 4: the Lantern Society writes, weekly commissions · 5: talents · 6: companion slot 1 · 8: decor mode · 10: Journeyman Charter, Hatchery and breeding, pantry tier 2 · 15: monthly commission, rumours · 18: companion slot 3 · 20: Expert Charter · 30: Artisan Charter · 40: Master Aquarist.

### 1.1 Aquarist XP and rank
| XP source (P) | XP |
|---|---|
| any fishing catch (per item, by quantity) | 8, +2 at Hefty or better |
| a real Fishing skill point on any character (`forever-api.md:181`) | 5 |
| Codex first: species / variant / a species' grade / Lunker / decor, coin or trophy / bred morph | 100 / 60 / 10 / 80 / 40 / 150 |
| a Feed (3 a day count) · hand-collected Glimmer | 5 · 1 per 20 |
| daily / weekly / monthly commission · each Deed | 60 / 400 / 1,200 · 50 per Tidemark |
| hatch · first fishing in a zone · dungeon relic · quest turn-in (10 a day) · get-away, if detectable | 30 · 25 · 50 · 5 · 2 |

**Curve (P).** XP to the next rank = 400 + 80k + 4k², where k = rank − 1. Total XP: rank 2 = 400, 5 = 2,136, 10 = 7,296, 20 = 29,716, 30 = 74,936, 40 = 150,956. After rank 40, every 5,000 XP opens a Lantern cache (cosmetics and Glimmer).

**Brackets** mirror Fishing's 75/150/225/300 (`forever-fishing.md:54-59`): Apprentice 1–9, Journeyman 10–19, Expert 20–29, Artisan 30–39, Master 40. Each bracket opens with a trainer-style **Charter** (`wow-progression-systems.md:155`).

**Rank-up reward.** Pick 1 of 3 small offers (decor, food or Glimmer). The offers are drawn once and saved, so a reload cannot reroll them (`curator-addon.md:92,405`).

### 1.2 Deeds, Tidemarks and the Legacy track
**Deeds** are one-time, account-wide feats worth 1–4 **Tidemarks**, and no feat pays twice across characters (`wow-progression-systems.md:84`). **Feats** are worth 0 and mark one-off moments such as a first Zone Legend (`wow-progression-systems.md:185`). Credit is retroactive at first login, so an account with Cooking 300/300 (`forever-api.md:13`) banks 4 Tidemarks at minute 0.

| Category | Deeds (Tidemarks) | Total |
|---|---|---|
| Profession | Fishing 75/150/225/300 on any character (1/2/3/4) | 10 |
| Codex | 5/10/20/30 species (1/2/3/4); 3 and 6 silver pages (2/3); coins 10/20/30 (1/2/3) | 21 |
| Rarity | first Rare/Epic/Legendary colour (1/2/3); first Lunker (2); 10 variants (2) | 10 |
| Husbandry | first hatch (2); a bred variant (2); a 3-generation bloodline (3); a Sport morph (4) | 11 |
| Tank | T2/T3/T4/T5 (1/2/3/4) | 10 |
| Society | Friendly/Honored/Revered/Exalted (1/2/3/4) | 10 |
| Kitchen and inns | Cooking 75/150/225/300 (1 each); 10 nights at inns (2) | 6 |
| Explorer | fish in 10/20/30 zones (1/1/2); 5 biomes (2) | 6 |
| Seasons | a Lantern Derby (2); one holiday per season (1 each) | 6 |
| Expeditions | 5 dungeon relics (2); 3 reputation themes (2); Nat Pagle's quest 6607 (2) | 6 |
| Guild Waters | visit 5 tanks (1); host a derby (2); gift an egg (1) | 4 |

| Tidemarks (P; Forever's track pays at 15/25/40/55 of 65: `wow-progression-systems.md:83`) | Reward |
|---|---|
| 15 | **Heritage Reef** stage 1, a small coral that grows with the track (fileID 201354: `wow-assets.md:303`); a bubble-wand toy (Particles/Bubbles 165411: `wow-assets.md:382`) |
| 25 | companion slot 2 and Old Shellback, the feeder turtle |
| 40 | Lantern heraldry tank frame; title "Aquarist" |
| 55 | showpiece visitor: the toothless shark 143835 cruises the tank (`wow-assets.md:115`); +4 Live Well slots |
| 75 | +2 talent points; Reef stage 3 (coral tree 201355 and lagoon coral 1103146: `wow-assets.md:302,308`) |
| 100 | the final Reef, crowned by the glowing Great Pearl display 112666 (`wow-assets.md:330`); title "of the Angler's Legacy" |

**Fairness.** Every reward up to 75 can be earned solo; Trial and Veteran accounts top out at 96, missing only the final title. Seasonal Deeds return every year (owner default 4).

### 1.3 Aquarist talents
**Shape.** Three trees of about 21 points each. A tier opens for every 3 points spent in its tree, and a capstone needs 20 points in its tree, which scales down vanilla's gating (`wow-progression-systems.md:164`).

**Points.** One per rank from rank 3 (38 in all), plus 2 at 75 Tidemarks, makes **40. Two capstones need 42**, so every build is a choice.

**Respec** is free until rank 10, then costs a fee that falls over time, as Forever's does (`wow-progression-systems.md:69,171`).

**Scope.** All effects stay inside the tank; the addon cannot change loot (`wow-progression-systems.md:231`).

| Tier | Keeper (husbandry) | Angler (catch and rarity) | Shaper (habitat and trade) |
|---|---|---|---|
| 1 | Gentle Hands 3: meals +10 % each; Clean Water 1: sulkers recover at once | Steady Line 3: grade lift +0.05 | Tidy Tank 3: silt bed +25 % |
| 2 | Calm Waters 3: sulk delay +10 min; Hatchery Hands 2: +1 slot | Glint 3: variant odds ×1.05; Lunker Sense 2: soft pity +25 % | Snug Fit 3: +1 volume; Biome Lore 2: habitat bonus +5 % |
| 3 | Bloodline Ledger 1: the preview shows carrier odds; Hearty Brood 2: +1 egg | Patience 3: every pity threshold −5 % | Companion's Call 1: +1 slot; Kelp Warden 1 (companion) |
| 4 | Steady Growth 2: adulthood 1 tended day sooner; Keen Eye 1: see hidden alleles | Rumourmonger 2: +1 lead, +1 day; First Finds 3: first-acquisition XP +10 % | Set Collector 3: set bonuses +10 %; Well Rested 3: Rested accrual +10 % (as in Forever: `wow-progression-systems.md:72`) |
| 5 | Mutagenic Tides 3: mutation +0.3 point; Elder's Grace 2 | Peerless Hunter 3: Peerless band +1 point; Native Waters 2 | Bright Motes 3: hand-collect +10 %; Market Eye 2: +1 Wharf Stall slot |
| cap | **Living Lineage:** Sport chance ×2; bred variants +0.5 rarity | **Legend's Lure:** Legendary pity −25 %; Zone Legend plaques | **Living Reef:** +3 % production per complete decor set (max 15 %) |

### 1.4 The Lantern Society
**What it is.** An in-world circle of aquarists. It is addon fiction and imitates no Blizzard faction.

**Standing.** Standing climbs WoW's classic ladder from Neutral: Friendly 3,000, Honored 9,000, Revered 21,000, Exalted 42,000 (`wow-progression-systems.md:120-126`). Each step brings the classic discount of 5/10/15/20 % (`wow-progression-systems.md:141`). Revered pays out in renown-style steps of 2,500, each with a reward (`wow-progression-systems.md:131,142`).

**Sources of standing (P).**
- **Commissions:** daily 150, weekly 1,000, monthly 3,000.
- **Registering a new species:** 150.
- **Stocking a fish:** 10, 20, 40, 80 or 160 by colour (Common or lower through Legendary), ×1.5 for a registered bloodline, soft-capped at 3,000 a week and ×0.25 beyond that.
- **Patronage, from Honored:** 1 standing per 10 Glimmer, up to 15,000 Glimmer a week.
- **Events:** 200–500.

| Exchange tier | Stock |
|---|---|
| Neutral | basic decor, Live Well rows |
| Friendly | biome kits II, the Feeder fixture, the Bubbling Murkling |
| Honored | Spawning Box II, hatchery slots, the T4 licence, the Shipwreck set |
| Revered | special waters (deviate, elemental), the Wavecaller, a Zone Legend plinth, the T5 licence |
| Exalted | companion slot 4, the Society Beacon (blue lantern 191096: `wow-assets.md:317`), title "of the Lantern", repeatable Lantern caches |

**Wharf Stall.** A daily stall seeded by the server date, so every player sees the same stock: 2 fixed decor slots, 2 rotating slots and 1 holiday slot. It borrows the VT's daily store as a mechanic only (`insaniquarium-virtual-tank.md:10`). It never sells fish: residents come only from catches and breeding.

### 1.5 Codex
**Scope.** The Codex is account-wide (`owner-forks.md#decided-tank-scope-2026-12-01`).

**Pages.** There is one page per fishing zone, seeded from the curated catch lists (`forever-fishing.md:178-207`). Those lists come from Classic, so they are only LEAD for Forever (`forever-fishing.md:16`). Pages also grow from any itemID the account actually fishes there, through an unknown-ID logger.

**Collection pages:** Coins (`forever-fishing.md:112`), Trophies (`forever-fishing.md:264-277`), Salvage and Treasure (`forever-fishing.md:250-262,282-293`), Event fish (`forever-fishing.md:101-104`) and Bloodlines.

**Completion.** Each species row holds 6 grades, the variants, a Lunker and a Zone Legend.
- **Silver page:** every species at Hefty or better with any variant, plus each treasure. Pays 500 Glimmer, a zone-themed decor piece and 300 standing.
- **Gold page:** silver, plus a Peerless and a Lunker of each species. Pays a biome trim and counts toward Deeds.

**Species milestones** fall at 10/20/40/60/all (the museum-miles idea: `insaniquarium-virtual-tank.md:439`).

**Coins.** Only 30 of the 44 coins have fishing evidence, possibly from a dungeon (`README.md:131`; `forever-fishing.md:12`). Coin Deeds therefore stop at 30 and never require all 44.

### 1.6 Commissions, Charters, Rumours
**Commissions.**
- **No messages needed.** Each is drawn from the server date plus an account seed (idea: `fishing-log-addon.md:127-131`).
- **How many.** Pick 3 of 5 dailies; 2 weeklies; 1 monthly.
- **No FOMO.** Missed dailies bank for up to 3 days, and expired completions still pay (`curator-addon.md:97`). There is no hard daily cap (`wow-progression-systems.md:420`).
- **Where.** Only zones the account has fished are drawn (`fishing-log-addon.md:449`).
- **Templates.** Catch N fish · catch a Hefty X · keep the tank Content for 60 min · hatch a fry · stock 5 fish into a zone · cook a fish dish · rest at an inn · fish a zone you haven't fished this week.

**Charters** are the bracket quests.

| Charter | Rank | Tasks | Grants |
|---|---|---|---|
| Journeyman | 10 | 5 species, 3 adults raised, a silver page, Friendly | T3 licence and the Hatchery |
| Expert | 20 | a bred variant, 2 biomes, 15 species, Honored | T4 licence |
| Artisan | 30 | a 3-generation bloodline, 3 silver pages, Revered, a Lunker mounted | T5 licence |

**Rumours** (`owner-forks.md#decided-beyond-fishing-2026-12-01`). The idea comes from Curator's leads (`curator-addon.md:180`).
- **Source.** Talking to an innkeeper (`GOSSIP_SHOW`: `curator-addon.md:271`) gives one lead a day. Innkeeper detection needs client probe, and the NPC IDs are TBD from Creature DB2.
- **Content.** A lead names a missing Codex species and the waters where the curated lists place it. It lasts 3 days.
- **Payoff.** The next catch of that species is Hefty or better and re-rolls its variant once, tank-side, plus 150 XP and 100 standing.

## 2. Core loops
| Loop | What the player does |
|---|---|
| **Moment** (seconds) | catch → the roll is saved before any animation (`curator-addon.md:233-238`) → splash card → Keep rule → tank. Feed → Content fish shed Glimmer motes → click them in flight or let them settle |
| **Session** (15–60 min) | login recap (Rested Tide, ready eggs, banked commissions) → a fishing trip with a live trip log → 3 commissions → place keepers, stock surplus → spend on decor, food, talents → breed one pair |
| **Weekly** | weekly commissions · the Lantern Derby in the Extravaganza window, Sunday 14:00–16:00 (`forever-fishing.md:91`) · guild derby and board · Society renown steps |
| **Long-term** | rank brackets and Charters · the Legacy track · T3 → T5 and biome wings · bloodlines toward Sport morphs · Exalted · gold pages · the yearly holiday round |

## 3. Systems

### 3.1 From catch to owned fish
**Detection.** On `LOOT_READY`, check `IsFishingLoot()` and read the slots in the same handler; commit on the `CHAT_MSG_LOOT` receipt (`forever-api.md:7,63-64`).
- **Edge cases.** Handlers are idempotent, since a double `LOOT_READY` is only a LEAD (`README.md:112`). Money slots are skipped (`forever-api.md:113`). A full bag gives no receipt, so it gives no catch (`forever-api.md:116`). A Luremaster stack counts by quantity (`fishing-log-addon.md:381`).
- **Classification** uses curated itemID tables first (`forever-fishing.md:21,379-390`), never channel spellIDs, which are secret (`forever-api.md:8`). No fishing window has been captured yet (`README.md:10`).

**Ownership.** Most catches cannot become residents, so this rule matters:
1. **Every catch is logged.** It feeds the Codex tally, XP, Glimmer and standing.
2. **The Keep rule picks owned fish.** By default it keeps a Codex first (species, grade or variant), Rare colour or better, a Lunker, a rumour target, or any catch while there is room. The rest are "released at the water" for +1 standing each; they appear only in the trip summary, with no prompt per fish.
3. **Owned fish need room.** They go into the tank if volume allows, otherwise into the **Live Well** (8 → 24 slots). Notable keepers may overflow it: that shows a badge and never deletes anything. Past twice its size, the Keep rule tightens to Codex firsts and Epic or better, so the overflow stays bounded.
4. **Current code must change.** `Sim/Tank.lua:29` drops the oldest swimmer when over capacity, which breaks `owner-forks.md#decided-fish-care-2026-12-01`.

**Get-aways.** `UI_ERROR_MESSAGE` with `ERR_FISH_ESCAPED` may be detectable (`forever-fishing.md:70,400`), and shipping code relies on it (`fishing-log-addon.md:382`). If it is, a get-away pays +2 XP and a flavour line. If not, a get-away does nothing.

### 3.2 Rarity model
Fishing loot is almost all Common (`forever-fishing.md:18`), so the tank assigns rarity itself, in four layers.

**1. Species tier**, curated in `Data/Species.lua`:

| Tier | Which fish | Item IDs |
|---|---|---|
| Common | open-water staples below the 205 band | 6291, 6303, 6289, 6361, 6308, 21071, 6362, 8365, 4603, 6358, 6359 |
| Uncommon | staples of the 205+ bands; zone-locked, rare-pool or Forever-new fish | 13758, 13754, 13889, 6317, 21153, 13422, 6522, 251524 (Whimsyfin), 8959, 19807 (Tastyfish) |
| Rare | gated by time, season or depth (`forever-fishing.md:19,195-202`) | 13759, 13760, 13756, 13755, 13757, 13890, 13888 |
| Epic | Large Raw Mightfish and the four Extravaganza fish (`forever-fishing.md:101-102`) | 13893, 19803, 19805, 19806, 19808 |
| Legendary | none wild: bloodlines and Zone Legends only | — |

The Fishing Hut's "rare fish" look like extra loot rather than species (`fishing-log-addon.md:394`), so no tier hangs on them. Tiers are recalibrated from the account's own catch log.

**2. Per-catch rolls.** Seeded, tank-side, and never touching loot.
- **Grade** comes from the percentile p = u^(1/(1+L)).
  - L is a lift from 0 to 0.5, set by Fishing skill above the zone's band plus Angler talents. Skill raises the floor, not the ceiling (idea: `fishing-log-addon.md:442`).
  - Runt p < .10 (−1) · Slender < .35 (0) · Sturdy < .70 (0) · Hefty < .90 (+0.5) · Prime < .98 (+1) · Peerless (+1.5).
- **Weight** = min + (max − min)·p^1.8 lb. Ranges are anchored on real trophy weights where they exist (`forever-fishing.md:270-276`), and are design values elsewhere.
- **Lunker:** 0.5 %, with soft pity of +0.01 % a catch capped at 2 %. A Lunker weighs 1.3–1.8× the maximum, adds +2.5, and can be mounted on the trophy wall. The word is WoD's (`wow-progression-systems.md:218-224`).
- **Variant:** Normal 96.9 % · Gleaming 2.5 % (+1) · Gilded 0.4 % (+1.5) · Pale 0.15 % (+1.5) · Wraith 0.04 % (+2) · Abyssal 0.01 % (+2).

**3. Genes (bred fish).** Size genes set the grade and Morph genes set the variant. Each expressed rare trait adds +0.5, to a maximum of +1. Sport morphs add +2.5 (§3.5).

**4. Colour.** The species tier (0–4) plus the bonuses above sets the colour: below 0 Poor, from 0 Common, from 1 Uncommon, from 2 Rare, from 3 Epic, from 4.5 Legendary. It is drawn from the player's own `ITEM_QUALITY_COLORS` (`wow-progression-systems.md:10`). Colour is mechanical. It sets mote value (0.5 / 1 / 1.5 / 2.5 / 4 / 7, Poor to Legendary), stocking value and Codex XP.

**Pity.** The player sees these meters in Codex → Luck (idea: `curator-addon.md:414`).
- Any variant is guaranteed by catch 60, Rare colour by 150 and Epic colour by 500.
- Legendary has soft pity from catch 1,600 (+0.05 % a catch) and is guaranteed at 2,400.
- Patience cuts each threshold by up to 15 %.
- **Missing variants.** Stocking 10 residents from one page earns a Society spawn: an egg of a species you have caught, carrying a variant you lack on that page. The idea is Curator's collection clause (`curator-addon.md:413`).

| Per catch, no lift (computed) | Poor | Common | Uncommon | Rare | Epic | Legendary |
|---|---|---|---|---|---|---|
| Common species | 9.6 % | 77.4 % | 12.0 % | 0.93 % | 0.031 % | 1 in 400,000 |
| Uncommon species | — | 9.6 % | 77.4 % | 12.0 % | 0.94 % | 1 in 6,100 |
| Rare species | — | — | 9.6 % | 77.4 % | 12.3 % | 1 in 160 |
| Epic species | — | — | — | 9.6 % | 86.6 % | 1 in 27 |

**The honest caveat.** A player's first Epic, and usually the first Legendary, come from the guarantees. Common species give an Epic only once in about 3,200 catches.

### 3.3 Care, food, growth
**Meals.** Meals, mood and sulking are specified in MA 10. Basic food is free and unlimited (owner default 3).

**Pantry.** The pantry tier is the lower of the Cooking bracket and the Aquarist bracket. That way an account with Cooking 300/300 on day one (`forever-api.md:13`) does not unlock everything at once. Meals cost Glimmer and never consume real items (owner default 3).

| Food | Needs | Cost | Effect |
|---|---|---|---|
| Spiced Flakes | Cooking 75, rank 10 | 40 gl | production +15 % for 2 h |
| Kelp Mash | Cooking 150, rank 20 | 80 gl | sulk-proof for 4 h |
| Brood Broth | Cooking 225, rank 25 | 150 gl | next clutch's mutation chance +25 % |
| Deepwater Feast | Cooking 300, rank 30 | 300 gl | production +25 % for 3 h, plus the Rested glow |

**Growth** counts tended days: server days with at least one Feed (the VT's day-gated growth: `insaniquarium-virtual-tank.md:353`).
- **Stages.** Fry → juvenile after 1 tended day, adult after 2 more, elder after 10 more.
- **Wild catches** arrive juvenile (Runt or Slender) or adult (Sturdy and up).
- **Missed days** pause growth and never reverse it.

### 3.4 Production and Glimmer
**Output.** A Content adult sheds 40 motes an hour (juvenile 20, elder 48, fry 0). That is multiplied by colour value, habitat (a match +20 %, a mismatch −20 %), the Vigor gene (0.85–1.25), mood (Content 1, Peckish 0.5, Sulking 0) and the Rested glow (1.5).

**Collecting.** This is the VT's collect-before-it-fades, made forgiving (`insaniquarium-virtual-tank.md:222`).
- **Clicking.** Motes sink in about 10 s, and a click in flight pays ×1.5.
- **Silt.** Otherwise motes settle into the silt bed, which holds 2 h of production; Tidy Tank and the Reef Frog enlarge it.
- **Banking.** "Gather", or the Sandsifter Crab, banks silt at ×1.
- **A full bed** pauses drops and loses nothing.

**When it runs.** The sim ticks at 1 Hz while a character is logged in, with the window open or closed, driven by `C_Timer.NewTicker` (`forever-api.md:408`). Today the tank only steps in the window's `OnUpdate` (`UI/TankWindow.lua:100,113-116`), which stops when the frame is hidden, so this moves to an adapter. It pauses in combat, instances and encounters (`forever-api.md:311`), as My Aquarium pauses in instances (`competitor-addons.md:92`). A dungeon therefore never makes fish sulk.

**Lantern Alarm.** An opt-in Exchange fixture at Honored, borrowing the VT's opt-in raid as a mechanic only (`insaniquarium-virtual-tank.md:13`).
- **The raider** appears about every 20 min while the window is open: a naga (4763) or siren (4973) (`wow-assets.md:102-104`).
- **What it does.** It snatches unclaimed motes until it is clicked 5 times. Repelling it pays a ribbon and 25 Glimmer.
- **It never touches a fish.**

### 3.5 Genetics and breeding (`owner-forks.md#decided-breeding-2026-12-01`)
| Locus | Alleles | Expressed as |
|---|---|---|
| Morph | W (wild, dominant) over recessive l, g, p, w, a; s (Sport) arises only by mutation | homozygous l/g/p/w/a → Gleaming/Gilded/Pale/Wraith/Abyssal; g+p → Opaline and w+a → Voidwraith (breeding-only morphs); other mixed pairs show as wild; s+s → Tidesworn (+2.5) |
| Size | 3 additive loci, + or − | bred percentile p = 0.25 + 0.1 × (number of +) + U(0, 0.2): line-breeding reaches Peerless; Lunker 1 % at six + |
| Vigor | 2 additive loci | production ×0.85–1.25 |
| Temperament | Calm, Bold, Shy (codominant) | swim style: Bold darter, Shy lurker, Calm species default (`Sim/Motion.lua:12-19`) |
| Appetite | Light / Hearty | a meal lasts 2.5 h / 1.5 h with production +10 % |
| Hardiness | H / h | sulk delay 60 / 30 min |

**Wild genotypes.** A rolled variant is homozygous for its allele. A Normal fish hides a recessive 5 % of the time, weighted like the variant odds (so mostly l), and breeding or Keen Eye reveals it. Two Gleaming fish of one species (2.5 % of catches each) breed true, so the "bred variant" gate is reachable well before rank 20. This borrows Fish Tycoon's rediscovery puzzle as a hook (`insaniquarium-virtual-tank.md:400`).

**Inheritance.**
- Each parent passes one allele per locus. Each allele mutates 1 % of the time; Mutagenic Tides adds up to 0.9 points.
- A Sport appears in 0.2 % of clutches. That chance doubles when both parents show a variant, and doubles again with Living Lineage.
- A Sport takes two generations to express, so a Tidesworn line is a weeks-long project.

**Rules.**
- **Parents.** Same species only. Both must be adult, Content and in a matching wing, with a Spawning Box (2,500 gl).
- **Cadence.** Each fish can spawn once per tended day.
- **Room first.** A clutch of 3 eggs (+1 with Hearty Brood) needs that many free hatchery slots, or the button stays disabled.
- **Free, shown odds.** Spawning costs nothing, and a Punnett preview shows the odds first, so no currency is ever staked on a roll (owner default 1).
- **Eggs** hatch after 1 tended day, and dormant eggs never expire.

**Capacity.** Eggs sit in the Hatchery (2 → 8 slots), not the tank. Fry take 0.5 volume; adults take their size class (small 1, medium 2, large 3, plus 1 for a Lunker).

**Rarity.** Bred fish take their colour from their genes (§3.2, layer 3) and skip catch pity. Their card shows "Tank-bred" and a 3-generation pedigree.

### 3.6 Growing the tank: mechanics and theme
| Tier | Name | Volume | Wings | Live Well | Gate (P) |
|---|---|---|---|---|---|
| T1 | Glass Basin | 12 (today's `Sim/Tank.lua:10`) | 1 | 8 | start |
| T2 | Keeper's Tank | 20 | 1 | 12 | rank 2 + 250 gl |
| T3 | Lakeshore Tank | 32 | 2 | 16 | Journeyman Charter (rank 10) + 3,000 gl |
| T4 | Reef Gallery | 48 | 2 | 20 | Expert Charter (rank 20), Honored + 15,000 gl |
| T5 | Grand Aquarium | 72 | 3 | 24 | Artisan Charter (rank 30), Revered + 60,000 gl |

**Biomes** (`owner-forks.md#decided-beyond-fishing-2026-12-01`).
- **Unlocking.** Fishing in or visiting a zone unlocks its biome kit (1,000–8,000 gl to install).
- **What a biome is.** Each wing runs one biome: a water type (fresh, coastal, open sea or special), a backdrop, an ambience and a decor set.
- **Habitat.** Species carry a water type, partly sourced and partly inferred (`forever-fishing.md:171-176`). A match gives +20 % and allows breeding. A mismatch gives −20 % and blocks breeding. This makes My Aquarium's inert water label mechanical (`competitor-addons.md:128`).

| Biome | Water | Backdrop fileID (`wow-assets.md:351-356`) | Unlocked by |
|---|---|---|---|
| Crystal Lake | fresh | today's gradient | start |
| Darkspear Shallows | coastal | 8423398 | Durotar or Darkspear Islands (uiMap 2524: `fishing-log-addon.md:376`) |
| Blackfathom Grotto | open sea | 131823 | Ashenvale, or a BFD relic |
| Drowned City | open sea | 7963741 | The Drowned City |
| Sunken Temple Mire | fresh (swamp) | 131872 | Swamp of Sorrows, or a Sunken Temple relic |
| Zephras Springs | fresh | 7950679 | Zephras Isle (uiMap 2521: `forever-api.md:17`) |
| Deeprun Depths | special | 131834 | riding the Deeprun Tram |
| Deviate and Elemental waters | special | wing trims only | Revered water treatments |

**Backdrop caveat.** Showing a loading screen with `SetTexture(fileID)` is inferred, and no addon does it (`wow-assets.md:17,374`), so it needs client probe. The fallback is today's gradient plus decor layers.

**Decor and budget.**
- **Entries** follow the housing model: size, placement cost against a budget, quality, first-acquisition XP and set (`wow-progression-systems.md:334-339`).
- **Budget** runs from 20 at T1 to 150 at T5, plus 2 per rank. A piece costs from 1 (a shell) to 12 (a centrepiece).
- **Models load by fileID** (`wow-assets.md:286-327`). That route is proven only for chests and gold piles (`wow-assets.md:10`), so every other piece needs the probe.

| Decor set | Pieces (fileID) | Bonus |
|---|---|---|
| Shipwreck | rowboat 190677, anchor 197836, bell 200891, barrel 199713 | coastal fish +10 % |
| Naga Shrine | statue 201452, trident 366782, altar 198717 | mood for open-sea fish |
| Angler's Camp | pole 189093, tackle box 189092, fish rack 189091, bobber 201000 | hand-collect +5 % |

**Companions.** The VT's helper pets, as mechanics (`insaniquarium-virtual-tank.md:16,252-268`); bodies are from `wow-assets.md:117,492-527`. Slots open at rank 6, 25 Tidemarks, rank 18 and Exalted.

| Companion | Body (display) | Job | Source |
|---|---|---|---|
| Sandsifter Crab | crab 342 | banks silt every 2 min | rank 6 |
| Old Shellback | sea turtle 1244 | feeds a meal when a fish turns Peckish (4 an hour at most) | 25 Tidemarks |
| Bubbling Murkling | baby murloc 15369 | sulkers recover 2× faster; +5 % production | Exchange, Friendly |
| Reef Frog | frog 6297 | silt bed +50 % | rank 15 |
| Makrura Scrubber | lobstrok 1246 | dormant eggs show their genotype | Exchange, Honored |
| Kelp Warden | kelp elemental 129945 | plant-set bonus +10 % | Shaper tier 3 |
| Wavecaller | water elemental 4907 | every 10 min, each Content fish sheds a mote | Revered |

**Visitors** are temporary and never harm fish (`wow-assets.md:97-115,509-525`): a shark (12192) in the Extravaganza window, a mana ray (130113) at coin milestones, a threshadon (2836) after a BFD relic, a gilgoblin (144023) in Riverglades, a sea serpent (138221) when a Sport morph hatches, and one guest per holiday.

### 3.7 Non-fish catches (`owner-forks.md#decided-catch-types-2026-12-01`)
**Junk → decor.** Forever has no Old Boot and no Poor "Waterlogged" junk (`forever-fishing.md:290-293`). The real junk is Old Teamster's Skull 6301, Old Wagonwheel 6455 (`forever-fishing.md:285`) and Broken Wine Bottle 6651 (`forever-fishing.md:286`). Salvage also takes containers (`forever-fishing.md:250-262`: Battered Chest 6356, crates 6351/6352/6357, trunks 20708/21113/21150/21228, Message in a Bottle 6307), plus Stranglekelp 3820, Rumsey Rum and clams (`forever-fishing.md:206-207`). A first catch places a piece: skull pile 190400, chests 196976/196982, barrel 199713 or seaweed 200829. Wagonwheel and bottle fileIDs are TBD from GameObjectDisplayInfo; until then they show as icon plaques.

**Coins → the Coin Cabinet.** The 44 IDs fill copper, silver and gold rows (`forever-fishing.md:112`). Deeds land at 10/20/30, and a gold pile grows with the count (200137 → 200136: `wow-assets.md:289-290`).

**Trophy wall.** It mounts "N Pound" items at their name weight (`forever-fishing.md:264-277`), Extravaganza fish (`forever-fishing.md:101-102`), Lunkers, Peerless records and derby ribbons. Records stay personal, because rolled weights rest on trust (`fishing-log-addon.md:479`).

**Bloated fish** (`forever-fishing.md:231-246`) become a "Bloated" Codex morph of the parent species (+1 rarity), not a body of their own.

### 3.8 Events
**Holidays.**
- **Detection.** Holidays come from `C_Calendar` (`forever-api.md:268`), with a curated fallback because the Holidays DB2 dates were never decoded (`wow-progression-systems.md:431`). Dates are TBD from Holidays DB2.
- **What each brings.** A visitor, a cosmetic decor set (for example the Lunar Festival lanterns 199855–199858: `wow-assets.md:333`), ribbons and a seasonal Deed.
- **No FOMO.** Each returns every year and carries no power (owner default 4).

**Lantern Derby.**
- **Window.** It runs in the real Extravaganza window, Sunday 14:00–16:00 (`forever-fishing.md:91`; `fishing-log-addon.md:386`). The calendar may not show the event (`forever-api.md:274`), so the window comes from the schedule.
- **Scoring.** Any catch counts, and a Speckled Tastyfish 19807 counts triple.
- **Prizes.** Personal thresholds pay ribbons; nobody takes all (`wow-progression-systems.md:419`).

**Ribbons** buy cosmetics only: frames, holiday decor, nameplate trims.

## 4. The hybrid look (`owner-forks.md#decided-fish-look-2026-12-01`)
**Constraints.** There are 8 fish bodies, 4 of them small. No squid, eel or jellyfish creature exists. Actors can't be tinted (`README.md:11,139-140`; `wow-assets.md:53`).

| Body (display; `wow-assets.md` line) | Species (itemID: scale, swim style) |
|---|---|
| Fish 4878 (:89) | Brilliant Smallfish 6291: .55 shoal · Slitherskin Mackerel 6303: .7 darter · Sagefish 21071: .8 · Greater Sagefish 21153: 1.0 · Oily Blackmouth 6358: .75 · Mithril Head Trout 8365: 1.0 · Summer Bass 13756: 1.1 · Whitescale Salmon 13889: 1.25 surface · Speckled Tastyfish 19807: .8 |
| Frenzy blue 245, 1004 (:91) | Longjaw Mud Snapper 6289: .7 bottom · Bristle Whisker Catfish 6308: .9 bottom · Rockscale Cod 6362: 1.0 · Nightfin Snapper 13759: 1.0 lurker · Brownell's Racer 19803: 1.1 darter |
| Frenzy yellow 7449, 143192 (:91) | Rainbow Fin Albacore 6361: .85 darter · Spotted Yellowtail 4603: 1.0 · Sunscale Salmon 13760: 1.1 surface · Dezian Queenfish 19806: 1.2 |
| Frenzy red 15234, 143191 (:91) | Loch Frenzy 6317: .8 darter · Firefin Snapper 6359: .8 · Redgill 13758: 1.0 · Glossy Mightfish 13754: 1.2 · Large Raw Mightfish 13893: 1.6 lurker |
| Piranha 143514 (:118) | Deviate Fish 6522: .9 darter · Plated Armorfish 13890: 1.3 bottom · Rockhide Strongfish 19808: 1.4 |
| Lionfish 149177 (:90) | Whimsyfin 251524: .7 drifter (a Forever fish on a Forever-only body) · Keefer's Angelfish 19805: .9 |
| Mana ray 130113 (:97) | Spinefin Halibut 8959: .45 bottom (a flatfish on a flat body) |
| Sea snake 142288 (:110) | Stonescale Eel 13422: .55 lurker · Lightning Eel 13757: .6 with a glint |
| Crab 1938 or 147042 (:88) | Darkclaw Lobster 13888: .45, walks the floor |
| none | Raw Winter Squid 13755: no squid display exists, so a 2D icon drifter (the owner's icon fallback) |

**Big bodies stay special.** Sharks, hammerheads, the toothless shark, sea serpents, turtles, murlocs and naga are reserved for companions and visitors.

**Probe first.** The piranha, lionfish, sea snake and crab 147042 exist only as DB2 rows (`wow-assets.md:570`).

**Showing a resident without tint.** The actor methods are in `forever-api.md:201`.

| Trait | How it shows |
|---|---|
| Grade | `SetScale` 0.85–1.3 (a Lunker 1.45) |
| Pale | `SetDesaturation(1)` |
| Wraith | `SetAlpha(0.5)`; whether alpha actually fades the model is unmeasured (`forever-api.md:213`) |
| Gilded | a gold skin where the body has one (Frenzy 7449/143192); otherwise a second, warm-lit ModelScene used as a light group (scene lights: `forever-api.md:202`; needs client probe); otherwise a gold glow ring (`bags-glow-orange`: `wow-assets.md:244`) |
| Gleaming | a star glint (131010: `wow-assets.md:213`) pinned to the fish with `Project3DPointTo2D` (`forever-api.md:202`); `SetSpellVisualKit` is unresearched (`wow-assets.md:582`) |
| Genes | swim style and animation speed |
| Mood | a sulk pose |
| Label | the exact item icon from `C_Item.GetItemIconByID` (`forever-api.md:126`), in a quality border (`wow-assets.md:243`) |

**Render ladder.** `/aquarium bench` times 5, 15 and 30 actors against PlayerModels with `C_AddOnProfiler` and `GetFramerate` (`forever-api.md:219`). The budget (P) is at most 1.0 ms a frame and at most 5 % FPS loss with the window open.

| Bench result | Tier | Tank rendering |
|---|---|---|
| 30 actors in budget | A | every resident, companion and decor piece in 3D in one ModelScene (`forever-api.md:217`) |
| 15 | B | 12 spotlight residents in 3D (best colour, newest, hovered); the rest are 2D icon swimmers in a back layer |
| 5 | C | 3D only for the hovered fish and one showpiece |
| under 5, or clipping or alpha fails | D | full 2D: masked icons with per-fish `SetVertexColor` tints (2D *can* tint) and Translation/Path swims (`forever-api.md:228-232`); 3D only on the Fish card (Curator's focus pattern: `curator-addon.md:301`) |

Tier D already exists: the current slice draws icon swimmers in a clipped layer (`UI/TankWindow.lua:88,104-111`).

## 5. UI screens
| Screen | Contents |
|---|---|
| Tank window | the tank; a header with rank and XP bar, Glimmer, the Rested Tide meter and volume used; an action bar with Feed, Gather, Live Well, Codex, Legacy, Society, Hatchery, Decor and Guild. Opens with `/aquarium` or the addon compartment (`forever-api.md:242`) |
| Compact view | the tank alone, with alpha and scale (a My Aquarium idea: `competitor-addons.md:288`) |
| Catch card | a reveal sized by colour: icon, grade, weight, variant, Keep or Release. Commons get a chat line only |
| Trip log | the live session list, with a summary when you stop |
| Fish card | name (renamable), icon, colour, grade and weight, variant, known alleles, mood, stage, lineage, origin (character, zone, time), 3D view |
| Live Well | owned fish waiting for room; place or stock them; Keep-rule settings |
| Codex | zone pages; Coins, Trophies, Salvage, Events, Bloodlines; the Luck meters |
| Legacy | rank, brackets and Charters; Deeds; the track; the three trees |
| Society | standing, the commission board, Exchange tiers, the Wharf Stall, stocking, patronage |
| Hatchery | a pair picker with the Punnett preview; eggs to hatch, stock or gift |
| Decor mode | place and move pieces, a budget meter, set bonuses |
| Trophy wall | plaques: N Pound items, Lunkers, Extravaganza fish, ribbons |
| Guild Waters | guild aquarists, cards, visits, the derby board, the feed; rolled values labelled "self-reported" |
| Login recap | Rested Tide, ready eggs, banked commissions, what changed |
| Options | `Settings.RegisterCanvasLayoutCategory` (`forever-api.md:241`): toasts, chat level, render tier, social opt-ins |

Popups wait until combat and game dialogs end (`curator-addon.md:242-246`).

## Must-answer list

### 1. Where surplus offspring go
**Spawning is gated.** Nothing breeds by itself. Spawning is a free click, disabled unless the Hatchery has room for the whole clutch, so the population can't outgrow capacity.

**Eggs wait dormant forever** in the Hatchery (2 → 8 slots). They need no care and take no volume.

**Each surplus egg or fish has four exits, all chosen by the player:**
- **Stock it** into a zone you've fished. This pays standing (10–160 by colour, ×1.5 for a registered bloodline), 5–150 Glimmer, a "Stocked" stamp on that Codex page, and progress toward a Society spawn. The genome stays in the Bloodline Ledger, so no lineage leaves the record.
- **Gift it** as an egg to a guildmate, by WHISPER with an acknowledgement, 5 a day.
- **Move it** to another wing (T3 and up).
- **Keep it** dormant.

**Bulk release asks for confirmation.** Vibe's one-click wipe is the anti-pattern (`competitor-addons.md:189,308`).

**The addon never evicts a fish,** so `Sim/Tank.lua:29` must change. Owned fish never die (`owner-forks.md#decided-fish-care-2026-12-01`); stocking is a paid gift to Azeroth's waters, not a death.

### 2. Rarity when nearly all loot is Common
The full model is in §3.2. Four layers sum to one quality colour:
1. **Species tier.** Curated by how a fish is gated, not by item quality.
2. **Per-catch rolls.** A grade from a skill-lifted percentile, a weight in pounds, a 0.5 % Lunker with soft pity, and a variant (any variant 3.1 %).
3. **Genes,** for bred fish.
4. **One quality colour.** The sum of the above; it sets production, stocking value and XP.

**Pity.** Any variant by catch 60, Rare by 150, Epic by 500; Legendary soft from 1,600 and guaranteed at 2,400. Society spawns cover missing variants. The odds table and the honest caveat are in §3.2.

### 3. About 30 species on a few bodies
- **Bodies.** 33 species ride 9 body-skins of 7 models: Fish, three Frenzy skins, piranha, lionfish, mana ray, sea snake and crab. One species is icon-only (§4).
- **Telling species apart.** Scale, skin, swim style, animation speed and the exact item icon label.
- **Telling variants apart.** Actor scale, desaturation, alpha, glint overlays, and light-group scenes if the probe allows.
- **If 3D is too costly.** If the bench says so, tiers B to D keep 3D for spotlit or focused fish and draw the rest as tinted 2D icons, as today's window already does.

### 4. The first 30 minutes at Fishing 1/75 in a starter zone
**Assumptions (P).** The zone is Elwynn Forest, a 1/25 zone (`forever-fishing.md:158`). At skill 1 some fish get away (`forever-fishing.md:61-62`), so the effective rate is about 30–40 catches an hour. The account has no catches yet (`forever-api.md:118`), and every catch is Raw Brilliant Smallfish 6291 (`forever-fishing.md:180`). The beats are keyed to catch numbers, so slower fishing moves them later without changing their order.

| Minute | Catch | What happens |
|---|---|---|
| 0 | — | **Login and setup.** Account data is created (schema 2), and skill reads show Fishing 1/75 (`forever-api.md:13,185`). Retroactive Deeds bank 4 Tidemarks and 200 XP on this account, from Cooking 300/300. A skippable welcome card says you start fully rested: 600 bonus XP, so catch XP is doubled. The tank is an empty Glass Basin (12 volume) with one bobber (201000). The board offers 5 dailies, with 3 pre-picked |
| 2 | 1 | **First Smallfish.** Its roll (say Sturdy, 0.6 lb) is saved before the splash card plays, and the fish is placed automatically. The "Waters of Elwynn Forest" page opens: +100 XP, +25 gl, +150 standing. Skill 1 → 2 adds 5 XP |
| 4 | 2 | **First Feed** (free). The fish turns Content. A minute later its first mote drifts down, and a click pays ×1.5 |
| 5–12 | 3–6 | **Grade firsts.** Each pays +10 XP. A get-away, if detectable, pays +2 XP and a line. Common catches are chat lines only |
| 13–16 | 8–10 | **First commission done.** "Catch 10 fish" pays +60 XP, +40 gl and +150 standing. **Rank 2** (400 XP) arrives at about catch 10 on a fresh account, or about catch 5 on the owner's account thanks to the Cooking credit. It brings a pick-1-of-3 and the Keeper's Tank licence |
| 17–20 | 11–12 | **Tank full** at 12 of 12, so the Live Well opens (8 slots). A second Feed completes "Feed twice" |
| 20–26 | 12–15 | **Maybe a first variant.** There is a 38 % chance of one by catch 15; a Gleaming Smallfish is the first Uncommon colour, with a bigger card and +60 XP. "Collect 30 by hand" is done. Glimmer stands near 250–300 |
| 25–35 | ~15 | **First tank upgrade:** the Keeper's Tank (20 volume, 250 gl). The window widens and the Live Well fish swim in. The Deed pays 1 Tidemark |
| 30 | 15–20 | **Trip summary.** 15–20 catches, 1 species, 3–5 grades, perhaps a variant. Rank 2 (rank 3 lands near catch 26, or near catch 20 with the Cooking credit), T2, about 600 standing. Next goals shown: rank 4 brings the Society's letter, rank 5 the talents |

**If fishing is slower.** At an effective 24 catches an hour the beats land 1.5× later, and T2 arrives by about minute 38, still inside 45.

**To measure.** Skill-ups per catch and get-away rates at skill 1 are unknown; calibrate them in the M1 capture session.

### 5. Social: what crosses the wire
**Routes.** GUILD, PARTY, RAID and WHISPER only. Custom channels refuse addon traffic (`fishing-log-addon.md:22,418`), and addons cannot post to public chat (`forever-api.md:288`).

**Format.** The prefix is `AzAq`, within the 16-character limit, and every message fits in 255 bytes (`forever-api.md:283`). Fields are separated by `:` and `,`, numbers are base-36, and every message carries a version tag.

| Message | Route | Size (P) | When and how often |
|---|---|---|---|
| HELLO: version, capability bits, rank, tier, Codex count | GUILD; PARTY on join | ≤ 48 B | once per login, 30 s after load |
| CARD: 6 showcase fish × 12 B (species, colour, variant, grade, weight × 10, 4-byte genome hash) | WHISPER reply; GUILD only on "Share" | ≤ 110 B | at most 1 a minute per requester |
| VISIT: biome, ≤ 30 residents × 10 B, ≤ 40 decor × 5 B, as CBOR → Deflate → Base64 (`forever-api.md:289`) | WHISPER, on request | ≤ 960 B in ≤ 4 parts | at most 1 per 2 min per requester |
| FEED: a notable catch (species, colour, variant, weight) | GUILD, opt-in | ≤ 40 B | Rare or better only, batched, at most 1 per 2 min |
| DERBY: OPEN / JOIN / ENTRY ×3 / RESULT | PARTY, RAID or GUILD | 64 / 24 / ≤ 120 / ≤ 200 B | entries at most 1 per 4 s per angler |
| GIFT an egg (genotype 8 B + lineage 8 B) / ACK | WHISPER | ≤ 60 / 24 B | 5 a day |
| BOARD row (Tidemarks, Codex count, best Lunker) | GUILD | ≤ 60 B | at most 1 per 10 min |

**Throttle.** Our own bucket allows 6 per prefix and refills 1 every 1.5 s.
- **Why that low.** The wiki gives 10, refilling at 1 a second (`forever-api.md:284`, LEAD). The Fishing Log ran 6 at 1.2 a second and still drew "doing that too fast" errors (`fishing-log-addon.md:423,435`).
- **Result codes.** Back off on result 3 and pause on result 11 (`forever-api.md:282`).
- **Lockdown.** Queue during combat, instances and encounters (`forever-api.md:311`), and never send inside an instance, as My Aquarium already does (`competitor-addons.md:355`).

**Identity.** Players are keyed "First-Surname", with no realm (`curator-addon.md:320-325`), because realm APIs return "" (`fishing-log-addon.md:422`). Brag tokens are plain text the player pastes (`[AzAq:…]`), which our chat filter renders as links; the server refuses custom hyperlinks (`fishing-log-addon.md:424`).

**Honesty.**
- **Labelled.** Every rolled value on the wire carries a "rolled" flag and displays as "self-reported".
- **Verified derby weights.** In a derby, a weight is a pure function of a hash of four inputs: the host's salt, the sender, the catch's sequence number and its itemID. The hash runs in pure Lua with the client's `bit` library (`tools/forever_globals.lua:48177`), so every receiver recomputes the weight and rejects an inflated one. Derby weights are separate from tank rolls, so the water is flat for everyone.
- **Bounded catches.** The catches themselves stay self-reported, bounded by plausibility checks of the kind The Fishing Log uses (`fishing-log-addon.md:197-204`): at most 1 catch per 4 s, species from the derby list, and weights inside the ceilings.
- **No power at stake.** Boards rank counts, and every award is a cosmetic ribbon.

**Trial and Veteran accounts** cannot send addon messages (`forever-api.md:287`, LEAD). We detect this from the `SendAddonMessage` result code, not an account flag. Such accounts get **listen-only** mode. They see guildmates' broadcasts (HELLO, shared CARDs, FEED, derby boards) if they can receive, which needs client probe. They can run solo derbies on the same schedule and copy an export string (CBOR → Deflate → Base64) to share outside the game. Nobody can visit their tank.

### 6. First playable milestone, and the ladder after it
**M1 "First Cast"** loads with `make deploy` and can be tested at Fishing 1/75 in any starter zone. It is also the capture session: the probe stays on, so the owner's first test produces the fishing-window fixtures research still lacks (`README.md:209`).

**In M1.**
- **Catching and ownership.** The catch pipeline with idempotent handlers and an unknown-ID logger; data for about 12 low-level species, junk and containers; all per-catch rolls with pity meters; the Catch Log, Keep rule, Live Well and volume capacity (fixing `Sim/Tank.lua:29`).
- **Care and the spine.** Feed, mood and sulk; motes, clicks, silt and Gather; ranks 1–10; Codex pages and firsts; 3 daily commissions; T2; Rested Tide.
- **Plumbing.** Schema 2 with a migration and a test (`AGENTS.md:33-34`); `/aquarium bench` with a tier D tank and a 3D Fish card; a comms probe that sends HELLO and logs the result code, with no features yet; a save reminder.

**Cut from M1.** Talents, Deeds and the track · the Society beyond a standing counter · genetics and the Hatchery · every biome but Crystal Lake · decor mode, companions, the trophy wall, coins and events · social features · activity hooks beyond skill reads.

**Owner's check.** Fish 20–30 minutes with auto-loot on, then with it off. Every catch should appear once; you should reach rank 2–3 and buy T2; the Smallfish shoal should swim. `/reload` should keep everything, and the bench numbers should land in the capture file.

| Milestone | Adds | Done when (client-verified) |
|---|---|---|
| M2 Lantern & Trees | Deeds and the track to 55 · talents · the Society to Honored, with the Exchange · weekly and monthly commissions · decor mode and budget · junk → decor · coins · trophy wall · Sandsifter Crab and Old Shellback · tiers A–B if the bench allows · rank 20 · T3 and the Journeyman Charter · HELLO and CARD, to exercise comms early | the owner reaches Friendly and picks a first talent build |
| M3 Bloodlines | genetics, the Spawning Box and the Hatchery · stocking and Society spawns · biome wings and habitat rules · the pantry · the inn rate for Rested Tide · rumours | a first bred variant in game |
| M4 Guild Waters = v1.0 | VISIT and FEED · derbies with verifiable weights · the guild board · gifts · listen-only mode and export strings (social is in the first full version: `owner-forks.md#decided-social-2026-12-01`) · holidays and the Lantern Derby · quest, dungeon and reputation unlocks · T4 | two guildmates visit each other's tanks and run a derby |
| M5 Deep Legacy | ranks 31–40 · the track to 100 · Exalted and patronage · Sport morphs · T5 · the full holiday year · tuning from catch logs | — |

### 7. The economy as a function of C
**Currencies.** Two are spendable: *Glimmer*, the main currency, and *Ribbons*, event tokens for cosmetics only. The rest are tracks that are never spent: XP and rank, Tidemarks, standing, talent points (allocated, not spent) and the Rested Tide pool.

| Glimmer sources (P) | Amount |
|---|---|
| a catch · a first species · a first variant | 3 · +25 · +15 |
| production (§3.4) | about 0.3–0.5k an hour in the first hour, 0.8–1.5k at 5 h, 1.5–2.7k at 20 h, 4.7–5.1k at 100 h |
| daily · weekly · monthly commission | 40 · 300 · 1,000 |
| stocking a fish · a silver page | 5–150 by colour · 500 |

| Glimmer sinks (P) | Size |
|---|---|
| tank tiers T2–T5 | 78k in total |
| decor catalogue (about 120 pieces at 50–3,000) | ~90k |
| biome kits (8) | ~35k |
| companions and fixtures | ~25k |
| hatchery and Spawning Boxes | ~15k |
| Exchange specials | ~40k |
| Live Well rows | ~3k |
| repeatable sinks | premium meals (40–300 a feed), respec (2,000 falling to 200), the Wharf Stall, patronage (Honored and up, at most 15k a week) |

**Glimmer stays scarce.** One-time sinks total about 290k. In the model, half of all income goes to tiers once T2 is bought. At C = 80 the other half builds to about 19k by 20 h, 67k by 50 h and 190k by 100 h. So Glimmer stays scarce for about 100 hours, and patronage absorbs the tail. This avoids the VT's finite-sink problem (`insaniquarium-virtual-tank.md:387`).

| Goal (P; hours of play at 1 h a day) | Driver | C = 40 | C = 80 | C = 120 |
|---|---|---|---|---|
| first tank upgrade (T2) | rank 2 + 250 gl (about 15–28 catches) | 27 min | 20 min | 14 min |
| first rank-up (rank 2) | 400 XP | 10 min | 6 min | 4 min |
| first zone page silver (Elwynn) | median catch 23; guaranteed by 60 | 34 min | 17 min | 12 min |
| first Rare colour | about 1 % a catch; guaranteed by catch 150 | 1.8 h | 55 min | 36 min |
| first Epic colour | **guaranteed by catch 500: t = 500/C** | 12.5 h | 6.2 h | 4.2 h |
| rank 10 (first bracket) · T3 | 7,296 XP; then 3,000 gl | 7.1 · 7.1 h | 5.2 · 5.3 h | 3.9 · 4.6 h |
| first Legendary colour | median about catch 1,650; **guaranteed by 2,400: t ≤ 2,400/C** | 41 h | 21 h | 14 h |
| Society Friendly / Honored / Revered / Exalted | mostly daily commissions, so days count more than C | 4.8 / 12 / 26 / 47 h | 4.2 / 9.6 / 21 / 42 h | 3.3 / 8.3 / 21 / 37 h |
| T4 / T5 | gated by rank, then by Glimmer | 28 / 67 h | 19 / 57 h | 18 / 52 h |
| rank 30 / rank 40 | 74,936 / 150,956 XP | 67 / 134 h | 43 / 85 h | 34 / 64 h |
| **endgame:** rank 40 + T5 + Exalted + 75 Tidemarks | the slowest of these | ~134 h | ~85 h | ~64 h |

**Scaling.** Catch XP is 8.6·C an hour, against about 300–450 XP an hour from commissions, rest, care and firsts. So tripling C roughly halves the long goals, rather than cutting them to a third.

**Model assumptions.** None of these come from research; calibrate them from catch logs.
- **Play and content.** 1 h a day, with C held for the whole hour. Content follows catches: Uncommon-tier fish from catch 480, Rare from 1,600, Epic from 4,000. Species found: 2 by catch 80, 5 by 480, 13 by 1,600, 22 by 4,000, 30 by 8,000. Fishing skill = 300·(1 − e^(−n/1200)), where n is catches so far.
- **Tank and spending.** The Keep rule keeps 60 % until the tank is full. Mean resident colour value rises from 1.0 to 3.2 by catch 8,000. Rested Tide averages 18 % of a rank a day. Half of all income goes to tank tiers.
- **Longer sessions** dilute the daily sources, so the hour counts stretch.

### 8. Activities that feed the aquarium (`owner-forks.md#decided-beyond-fishing-2026-12-01`)
| Activity | What it feeds | Client signal |
|---|---|---|
| Cooking skill | pantry tiers (dual-gated), Kitchen Deeds | the 5th return of `GetProfessions()` → `GetProfessionInfo`; refresh on `SKILL_LINES_CHANGED` (`forever-api.md:181,185`) |
| cooking a fish dish | "Cook" commissions | `CHAT_MSG_LOOT` "You create" lines (Curator matches `LOOT_ITEM_CREATED_SELF`: `curator-addon.md:267`); needs client probe. Cooked itemIDs TBD from ItemSparse; the fishing foods are 5476, 4593, 13930 and 8957 (`fishing-log-addon.md:385`) |
| resting at inns | 4× Rested Tide rate, inn-night Deeds | `IsResting` / `PLAYER_UPDATE_RESTING` at logout (`curator-addon.md:269`) |
| innkeepers | rumours of missing fish | `GOSSIP_SHOW` (`curator-addon.md:271`); innkeeper NPC IDs TBD; needs client probe |
| exploring zones | biome kits, Codex pages, Explorer Deeds | `ZONE_CHANGED_NEW_AREA` + `C_Map.GetBestMapForUnit`, re-read after a delay because zone text is stale (`forever-api.md:269-270`) |
| holidays | visitors, seasonal decor, ribbons, Deeds | `C_Calendar.OpenCalendar` → `GetHolidayInfo` (`forever-api.md:268`); fallback dates TBD from Holidays DB2 |
| the Extravaganza | the Lantern Derby, the shark visitor, ribbons | the Sunday 14:00–16:00 schedule (`forever-fishing.md:91`) plus a Tastyfish 19807 catch; calendar visibility is unknown (`forever-api.md:274`) |
| quests | decor and visitors for Nat Pagle's 6607, Bottles and Baubles 99143 and Tip the Scales 97065–97067 (`forever-fishing.md:59,104,113`) | `QUEST_TURNED_IN` (`curator-addon.md:258`); retroactive `C_QuestLog.IsQuestFlaggedCompleted` needs client probe |
| dungeons | expedition relics: BFD → the naga statue 201452 and the threshadon; Deadmines → anchor 197836; Sunken Temple → its backdrop 131872. The Fishing Rack and Hut blueprints drop in BFD and Sunken Temple (`forever-fishing.md:78-79`) | `ENCOUNTER_END` (`competitor-addons.md:291,354`). Its success flag can be secret (`curator-addon.md:262`), so fall back to looting a boss in the instance (`competitor-addons.md:98`). Encounter IDs TBD from DungeonEncounter DB2 (`README.md:216`) |
| reputation | themes (a Booty Bay pirate set, the Darkspear backdrop) | `C_Reputation.GetFactionDataByID`; needs client probe; faction IDs TBD from Faction DB2 |

Activity XP is capped at about a quarter of a typical day's XP, so fishing stays the centre (`owner-forks.md:69`).

### 9. Staying distinct from My Aquarium and the other rivals
| My Aquarium (`competitor-addons.md`) | Angler's Legacy |
|---|---|
| a bucket of 12 that releases the oldest fish (`:71`) | the Catch Log, Keep rule and Live Well; nothing owned is ever dropped |
| a tank of 6 → 8 → 10 fish (`:74,129`) | volume from 12 to 72 over five tiers, with biome wings |
| pearls from care (`:106-117`) | Glimmer that fed fish produce, plus the Tidemark and standing tracks |
| death and memorials (`:89,132`) | owned fish never die; they only sulk |
| rarity as a species flag (`:127`) | tier × rolls × genes → a colour that changes production |
| an inert water label (`:128`) | habitat rules that change production and breeding |
| bundled pixel art (`:103,130`) | in-client models, icons and fileIDs only |
| dungeon "ornaments" by boss name (`:98`) | expedition relics keyed by encounter ID |
| no levels or XP (`:17,336`) | the whole Legacy-shaped spine |

**The other rivals.**
- **Vibe** draws icons, has cosmetic rarity and starves fish in an hour (`competitor-addons.md:10-11,157,162`). Here rarity matters and nothing dies.
- **The Fishing Log**'s ranks gate nothing (`fishing-log-addon.md:20`), while ours unlock the tank. Its terms are all renamed here (`fishing-log-addon.md:470`): new grade words, Lunker instead of "specimen", and records go on a trophy wall.
- **Curator** has no pity and sells cases with keys (`curator-addon.md:23,39-42`). Here pity is visible, and there are no cases, keys or gambling trees.
- **SuperRod**'s aquarium is a decorative strip that never shows your catches (`competitor-addons.md:211`).
- **Insaniquarium** gives mechanics only: no names, characters, art or look (`AGENTS.md:35-37`).

### 10. Sulking and the rested bonus (P)
| Mood | Trigger | Effect |
|---|---|---|
| Content | at least 1 meal banked; a meal lasts 2 h of logged-in time, and the belly holds 3 | full production; can breed |
| Peckish | 0 meals | production ×0.5; a hunger glyph; one chat nudge if the window is closed |
| Sulking | 30 min Peckish (60 with the Hardy gene; +10 min per rank of Calm Waters) | no production, no breeding; hides low behind decor, with a slowed animation |
| Soothed | any meal while sulking | ×0.5 for 5 min, then Content. There is no lasting debt, unlike the VT's multi-day depression (`insaniquarium-virtual-tank.md:8,394`) |

**Sulking costs little.** The hunger clock runs only while a character is logged in and out of combat, instances and encounters; logout freezes it (`owner-forks.md#decided-away-2026-12-01`). Old Shellback makes a tank sulk-proof. A sulk costs production only, never a fish, a grade or a gene.

**Rested Tide** (`owner-forks.md#decided-away-2026-12-01`), modelled on rested XP:
- **Accrual.** It builds only while no character on the account is online, measured in server time from the last logout (`forever-api.md:267`). The rate is 2.5 % of the current rank's XP-to-next per 8 h. If that logout was resting in an inn or city (`IsResting`: `curator-addon.md:269`), it is 10 % per 8 h, WoW's 4× inn ratio.
- **Cap.** 150 % of XP-to-next (`wow-progression-systems.md:385`). Well Rested adds 10 % per rank, and a new install starts with 150 % of rank 1.
- **Spending.** Catch XP is doubled, and the bonus drains the pool, as rested XP does. While the pool is above zero the tank glows and production runs ×1.5; the glow does not drain the pool.
- **Example.** At rank 12, with 1,764 XP to the next rank, a 16-hour night at an inn banks 353 bonus XP, about 22 doubled catches. Three days at an inn bank 1,588.
- **Nothing else happens offline:** no growth, hunger, production or decay. The VT produced nothing while closed either (`insaniquarium-virtual-tank.md:17`). The login recap shows the pool and what is ready.

## Data: runtime versus curated
| Data | Runtime (adapter) | Curated (`Data/`, pure) and source |
|---|---|---|
| catch itemID, quantity, quality, icon, name | loot slots and `CHAT_MSG_LOOT`; `C_Item` (`forever-api.md:63-64,124-127`). Names are read at runtime, since Forever renamed items (`forever-fishing.md:21`) | — |
| category and species | — | itemID sets: fish, Bloated, trophies, coins, junk, containers, event and quest fish (`forever-fishing.md:178-307`, client DB2) |
| species tier, water, weight range, size class, body, display, scale, skin, swim style | — | `Species.lua`: tiers and ranges are design values; displays come from `wow-assets.md:88-118` |
| zone, subzone, uiMapID, server time, day or night | `C_Map` and zone text (`forever-api.md:269-270`); `GetGameTime` and `IsDayTime` (`forever-api.md:266`) | zone bands and biomes (`forever-fishing.md:154-165`, LEAD) |
| Fishing and Cooking skill | `GetProfessions` / `GetProfessionInfo` (`forever-api.md:179-186`) | bracket tables |
| resting, quests, encounters, reputation, holidays, gossip | `IsResting`, `QUEST_TURNED_IN`, `ENCOUNTER_END`, `C_Reputation`, `C_Calendar`, `GOSSIP_SHOW` | quest IDs (`forever-fishing.md`); encounter, faction and innkeeper IDs and holiday dates TBD from their DB2s |
| decor, backdrops, effects, sounds | — | fileIDs and sound kits from `wow-assets.md:286-327,351-356,380-396,405-424`, each probed |
| Deeds, talents, commissions, Charters, foods, companions, economy | — | design data from this pitch |
| guild data | `CHAT_MSG_ADDON` | protocol constants; a capped cache (50 players, 7 days) |

**Saves.**
- **Account-wide.** The tank, Codex, progression, eggs and social cache live in `AzerothAquariumDB`. Per-character data holds only window layout and that character's skill reads (`owner-forks.md#decided-tank-scope-2026-12-01`).
- **Schema.** Schema 2 migrates the capture-only schema 1 (`Core/SavedData.lua:9-10`).
- **Format.** Logs are capped, and numbers are stored as integers, because floats are written to 16 digits (`curator-addon.md:349`).

## Module map
```
Core/ (pure)      Init · Util · EventBus · SavedData (+ migrations) · Capture              [exist]
                  Rng (seeded streams, 32-bit hash) · Ledger (Glimmer, ribbons; commit-first) · Clock (server time, tended days)
Sim/  (pure)      Motion [exists] · Tank [exists → volume and residents; remove the eviction at Tank.lua:29]
                  CatchRoll (grade, weight, Lunker, variant, pity) · Rarity · Keep (Keep rule, Live Well)
                  Care (meals, mood, sulk) · Growth · Production (motes, silt) · Rested
                  Genetics (genome, inheritance, mutation, phenotype) · Hatchery
                  Progression (XP, ranks, Charters) · Deeds (Tidemarks, track) · Talents · Society (standing, commissions, Exchange, stocking)
                  Codex · Decor (budget, sets) · Companions · Events (holiday and derby windows) · Protocol (encode, decode, verify)
Data/ (pure)      Species · Catches · Zones · Biomes · Decor · Companions · Deeds · Talents · Commissions · Foods · Holidays · Encounters · Economy
Adapters/ (glue)  WoWEnv [exists] · Ticker (1 Hz C_Timer driver; replaces stepping in TankWindow's OnUpdate) · CatchSource · Skills · World (zone, resting, quests, encounters, reputation, calendar, gossip)
                  Comms (bucket, queue, lockdown) · Render3D (ModelScene + CreateActorPool) · Render2D · Sound · Persist (save reminder, /reload button)
Capture/ (probe)  Probe [exists] · Bench (render cost) · CommsProbe · UnknownIDs
UI/               TankWindow [exists → header, action bar, modes] · CatchCard · TripLog · FishCard · LiveWell · Codex · Legacy · Society
                  Hatchery · DecorMode · TrophyWall · GuildWaters · Recap · Options · Compartment
```
- **Data flow.** The bus carries `CATCH`, `SKILL`, `ZONE`, `REST`, `QUEST`, `ENCOUNTER`, `HOLIDAY` and `ADDON_MSG` from the adapters into the pure Sim. The Sim steps on an injected clock and RNG, so headless tests exercise the real logic (`AGENTS.md:31-32`).
- **TOC.** It needs a `Data\` block, which it lacks today (`AzerothAquarium.toc:10-21`).
- **Lint.** It already fails any WoW call in Core, Sim or Data (`STATE.md:24-26`).
- **File size.** Keep one module per file, to stay clear of Lua 5.1's 200-local limit (`competitor-addons.md:146`).

## Risks
| Risk | Mitigation |
|---|---|
| 3D cost, clipping and alpha are unmeasured (`forever-api.md:212-213`) | bench first; the tier A–D ladder; tier D already ships |
| catch events never seen on a fishing window (`README.md:10,209`) | M1 doubles as the capture; idempotent handlers; commit only on the receipt |
| C unknown (`README.md:118`) | everything per catch; constants in `Data/Economy.lua`; recalibrate from logs |
| scope: the spine, genetics and social together | the M1–M5 ladder; a thin spine first; social at v1.0 |
| too many systems for a casual player | systems open by rank; one moment per catch |
| early Epic and Legendary colours come from pity | say so in the UI; retune with real logs |
| Glimmer inflation (the VT's finite sinks: `insaniquarium-virtual-tank.md:387`) | a ~290k catalogue plus patronage |
| comms throttling and refusals (`fishing-log-addon.md:418,435`) | a small bucket; WHISPER on request; silence in instances; the listen-only fallback |
| crash loss, since saves happen only on reload or logout (`curator-addon.md:350-355`) | commit first; small integer saves; a save reminder; a secure `/reload` button if `ReloadUI` is blocked |
| catch lists are Classic LEAD (`forever-fishing.md:16`) | the unknown-ID logger; pages grow from observed IDs |
| secret payloads (`curator-addon.md:262`; `forever-api.md:293`) | `issecretvalue` guards and fallbacks |
| odd body choices (a halibut on a ray) | the icon label is always on; the owner reviews the mapping table |
| feeling mandatory, the garrison lesson (`wow-progression-systems.md:415`) | tank power stays inside the tank |

## Client probes before building
| # | Probe | Decides |
|---|---|---|
| 1 | **Fishing-window capture.** Event counts, `IsFishingLoot` at `LOOT_READY`, the `GetLootSlotInfo` order, the receipt, auto-loot on and off, full bags, a Luremaster stack (`README.md:225-227`) | the catch pipeline |
| 2 | **Catches per hour and skill-ups per catch** at Fishing 1/75 (`README.md:234`) | C, and the first-30-minutes script |
| 3 | **The get-away signal** (`forever-fishing.md:411`) | get-away XP |
| 4 | **Render bench.** 5/15/30 actors against PlayerModels; ModelScene clipping; actor `SetAlpha` fading, `SetDesaturation` and `SetSpellVisualKit`; two scenes with different lights (`README.md:210-211`; `forever-api.md:419`) | the render tier, and how variants show |
| 5 | **Displays and fileIDs.** `/aquarium models` for the 9 body-skins and the companions, plus the decor fileIDs (`wow-assets.md:570-572`) | the visual table |
| 6 | **Loading screens** via `SetTexture(fileID)` (`wow-assets.md:374`) | biome backdrops |
| 7 | **Comms.** Test sends to GUILD, PARTY and WHISPER; result codes; the throttle; whether Trial and Veteran accounts can send and receive (`README.md:220`) | social |
| 8 | **Calendar.** Whether `GetHolidayInfo` shows the Extravaganza (`forever-api.md:418`) | events |
| 9 | **`ReloadUI`** against a secure `/reload` button (`curator-addon.md:353`) | the save button |
| 10 | **`IsResting` at logout,** and innkeeper identification in `GOSSIP_SHOW` | the inn rate and rumours |
| 11 | **`ENCOUNTER_END`** in Forever dungeons (its secret flag), and the DungeonEncounter IDs (`README.md:216`) | relics |
| 12 | **Cooking "You create" lines, `C_Reputation` reads and `IsQuestFlaggedCompleted`** | activity hooks |

## Questions this pitch raises for the owner
1. Forever has only three junk items, so is it acceptable to widen "junk becomes decor" to containers, kelp and clams?
2. Should coin Deeds stop at 30, since only 30 coins have fishing evidence?
3. Is a 2D tank with a 3D Fish card acceptable for M1 while the bench runs?
4. Breeding opens at rank 10, about 5 h at C = 80. Is that too early or too late?
5. Are the fiction and names acceptable: the Lantern Society, Glimmer, Tidemarks, Deeds?
