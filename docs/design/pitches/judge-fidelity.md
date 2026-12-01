# Judge: fidelity

Date: 2026-12-01 · Status: verdict

**Lens.** Fidelity and coherence. Does each pitch follow the owner's brief (`brief.md#decided-brief-2026-12-01`) and his 8 decisions (`owner-forks.md`)? Does it emulate Insaniquarium's Virtual Tank (VT) loop, mechanics only? Does it feel like WoW and like Forever's year one? Do its progression and rarity grow the tank "in both mechanics and thematics"? Is its economy consistent, and how far does it stand from My Aquarium (MA) and the other rivals?

**How to read.** LT is `pitches/living-tank.md`, AL is `pitches/anglers-legacy.md` and CA is `pitches/collectors-atlas.md`; `LT:192` is line 192 of that pitch. A bare `name.md:N` points into `docs/research/`. Every pitch number is provisional. [I] marks a figure I re-derived from the pitch's own constants. None of this is client-verified.

## Verdict

- **Spine: Living Tank.**
  - Its centre is the VT's loop: feed, shed, collect, reinvest (insaniquarium-virtual-tank.md:7-8,336). That loop is the brief's first ask, and it is the one gap no Forever rival fills (competitor-addons.md:17).
  - It honours all 8 decisions without a break.
  - Its genetics are the deepest. The owner chose the "deep style of Fish Tycoon" against advice (owner-forks.md#decided-breeding-2026-12-01).
  - Each of its five chambers adds both a water rule and a look.
- **Grafts from Angler's Legacy:** its WoW-native progression pieces. These are the Deeds track, fewer companion slots than companions, the activity-XP cap and the bonus for clicking motes in flight.
- **Grafts from Collector's Atlas:** its honesty and collection devices. These are Legends, podiums scored on real items, self-healing zone pages, breeding pity and sending the look fallback back to the owner.
- **Scores:** LT 8, AL 7, CA 6.5.
- **One flaw breaks a decision.** AL's Rested Tide glow never drains (AL:625), so the capped rested bonus has no cap for anyone who stops fishing. The fix is one line. No pitch breaks a Forever constraint or the IP rules.
- **Fix four things in the spine before it becomes the GDD:**
  - Its first-upgrade time does not follow from its own constants (LT Q4 and Q7).
  - Genetics has no pity (DEFAULT 1).
  - The icon-tank fallback should go back to the owner as a fork.
  - Lab words such as "sequencing" and "loci" show on screen.

## Scores

| Pitch | Score | Decisions | VT loop | WoW and year one | Progression and rarity | Economy | Distance from rivals |
|---|---|---|---|---|---|---|---|
| Living Tank | 8 | all 8, no break | strongest | good, but lab words on screen | chambers and deep genes | sound, with one optimistic figure | widest |
| Angler's Legacy | 7 | one break (rested glow) | good, but the spine dominates | strongest | richest ladder, but the top is reached by pity counters | sound, apart from the glow | good |
| Collector's Atlas | 6.5 | all 8; rested bonus drifts | weakest | good (Legends) | Legendary arrives before Epic | cleanest | narrowest (crowded journal niche) |

## Living Tank: 8/10

**Strengths.**
- **The VT loop is the product.**
  - Fed fish shed motes. A click, Sweep or a helper collects them (LT §0, §6.4).
  - Neglect makes a fish sulk on played time, and nothing dies (LT Q10).
  - The helpers do the jobs of the VT's feeder, collector and burst pets (LT §6.7; insaniquarium-virtual-tank.md:252-256).
  - The Lurker is the VT's opt-in raid (LT §6.8; :13).
  - A stall restocks by server date and never sells fish (LT §6.12; :10).
  - Fry grow by days of care (K19; :353) and wait for room, as the VT's heir does (LT Q1; :237).
  - Nothing is produced offline (LT Q10; :17).
  - The first playable already has care and production (LT Q6).
- **The owner's decisions.**
  - The §2 table maps all 8 decisions and the 4 DEFAULTs. I found no break.
  - Guildmates gift genes, never fish (LT Q5), so "owned fish never leave" holds in social play.
  - Unhatched roe go back to the wild and leave a Wildborn echo (LT Q1). That answers "where do surplus offspring go" kindly and in a WoW way.
- **The tank grows in mechanics and in theme.**
  - Each chamber brings its own water rules (LT §6.9), plus its own frame, backdrop, light and ambience (LT §7).
  - Rarity changes income (K7, §6.4).
  - Each model channel carries one meaning (LT Q3). That is the cleanest answer to the models having no tint method (README.md:140).
- **The economy re-derives [I].**
  - The one-time sinks sum to 615,950 (K26 says about 616k).
  - The expected times under pity reproduce: first Epic at 5.8 h and first Legendary at 86 h, at C=40.
  - K27's cumulative 1,558 XP at level 10 reproduces.
  - Late in the game, the tank earns over 90 % of income (LT Q7).
- **It stands furthest from the rivals (LT Q9).**
  - Its currency comes from fish production, where MA's pearls come from care.
  - A catch gets an offer card, not a holding bucket.
  - It has five chambers and no hygiene chores, and it keys relics by encounter ID.
  - It lists the trade dress to keep out for MA, Vibe and The Fishing Log.

**Weak spots.**
- **The first-upgrade time does not follow from the pitch's own constants.**
  - At C=40, Q4 shows about 250 Glimmer at 0:30 and the 350-Glimmer upgrade at 0:38 (LT:192-193). That is +100 in 8 minutes, but the pitch's own rates give about +35.
  - The pitch says its pacing figures leave out K10 (Kinship) (LT:297). Recomputing from K11, K12 and K35 on that basis gives 49 min at C=40 and 56 min at C=30 [I].
  - With Kinship counted, the times are 40 and 44 min [I].
  - So either the table counts Kinship without saying so, or it is about 25 % optimistic.
- **Helpers come in a fixed order.** In K25, helper n opens at a set level and price. That loses the VT's puzzle of choosing which pets to run (insaniquarium-virtual-tank.md:270,380). §0 says each chamber has its own helpers (LT:18), but §6.7 never says how they are assigned.
- **Genetics has no pity.**
  - Tide's Favor covers only catch rolls (LT:128).
  - The 0.2 % mythic mutation (K17) has no floor.
  - DEFAULT 1 lists genetics among the rolls that get bad-luck protection.
- **Lab words show on screen.** "Sequence", "locus", "unsequenced" and "genome" appear in K21 and at LT:458. None of them sounds like WoW or year one.
- **The icon tank changes the decided look** (LT Q3), but the pitch does not send it back to the owner as a fork.
- **Some figures cannot be checked.** K14's simulated odds rest on wild allele frequencies the pitch never gives. The mythic marks after Starlit are "TBD" (LT:449).
- **Seasonal fish and fishing's place late in the game.**
  - Winter Squid and Summer Bass are ordinary producers (LT:568), against the spirit of DEFAULT 4.
  - Late in the game the tank earns over 90 % of income. Fishing then stays central only through Kinship (K10) and wild genes, so watch owner-forks.md:69.

## Angler's Legacy: 7/10

**Strengths.**
- **The most WoW-native spine.**
  - It copies the shape of Forever's own Legacy System. One-time feats pay account-wide points onto a track with Forever-like thresholds, and nothing pays twice (AL §1.2; wow-progression-systems.md:83-84).
  - Its society uses WoW's classic standings and discounts (AL §1.4; :120-126,141).
  - Rested Tide copies rested XP: a 150 % cap and the 4× inn rate (AL Q10; :385).
  - Each bracket opens with a trainer-style Charter (AL §1.6; :155-156), and the respec fee falls over time, as Forever's does (:69).
  - It fills a real gap, because fishing earns no Legacy Points (forever-fishing.md:64).
  - Its biomes are keyed to Forever's own zones (AL §3.6).
- **The VT moment is faithful, and the pet puzzle survives.**
  - A mote clicked in flight pays ×1.5 before it settles into the silt (AL:253). That is a forgiving form of the VT, where coins fade unless you collect them (insaniquarium-virtual-tank.md:222).
  - A fish holds 3 meals, echoing the VT's 3 meals a day (:8).
  - Seven companions compete for 4–5 slots (AL §3.6, §1.3). Of the three pitches, AL best keeps the VT's choice of pets (:270,380).
- **It is honest about pity and pacing.**
  - It says the first Epic and the first Legendary "come from the guarantees" (AL:230).
  - It says its pacing assumes 1 h of play a day with Rested Tide (AL Q7).
  - Its per-catch colour table reproduces [I]: 1 in 6,100 for Uncommon species and 1 in 160 for Rare. That holds only if a Lunker replaces the grade bonus, which the text never says.
- **It has the most honest derbies.** The host salts a hash, so every receiver can recompute the derby weights (AL Q5).

**Weak spots.**
- **The rested glow has no cap** (AL:625; see Fatal flaws). It also pays a player for not fishing.
- **The spine is the centre, not the tank.** A player tracks 7 things: Glimmer, Ribbons, XP and rank, Tidemarks, standing, talents and Rested Tide (AL:533). The brief asks to emulate the VT first, with RPG elements added to it.
- **"Zone Legend" is never defined.** It appears 5 times (AL:64,107,126,138,201) and is one of the two named roads to Legendary.
- **The top of the rarity ladder runs on counters.** Epic is guaranteed by catch 500 and Legendary by catch 2,400 (AL §3.2).
- **The Keep rule releases catches without asking.** Every catch it doesn't keep is "released at the water" (AL:184). That is allowed, because those catches were never owned. It is still the closest any pitch comes to MA's bucket, which releases the oldest fish when full (competitor-addons.md:71).
- **"Legacy" invites confusion.** It names a tab and the pitch's title (AL:421), which blurs it with Blizzard's own Legacy System, a name AL:43 says it avoids.
- **Two DEFAULTs are at risk.**
  - Lantern caches have unspecified contents (AL:57,127). They should be fixed or pity-backed, so they never read as loot boxes (DEFAULT 1).
  - Seasonal fish sit in the Rare tier (AL:199), which gives seasonal content production power (DEFAULT 4).
- **Two code points.**
  - The derby hash uses the client's `bit` library (AL:507). Headless tests can't assume it, because the sim core must not depend on WoW; LT chose pure arithmetic.
  - AL:665 says the TOC lacks a `Data\` block. That is stale: the TOC now loads `Data\` at lines 22–25.

## Collector's Atlas: 6.5/10

**Strengths.**
- **It is the most coherent pitch.**
  - Q4's timeline reconciles exactly with §3.2, §7 and §8. Catch 1 pays 20 + 50 + 50 + 100 = 220 shimmer (CA:534), and its 160 XP clears Keeper 2 at 150.
  - The XP curve reproduces [I], and so does the wild quality table (4.2 % Uncommon and 0.04 % Rare for T1).
- **It alone keeps several promises.**
  - It sends inspect-only 3D back to the owner as a fork (CA:448).
  - Its podiums score only facts about real items (CA:390).
  - Its zone page lists, which are LEAD, heal themselves (CA:38-42).
  - It never asks for all 44 coins (CA:64).
  - It keeps Seasons outside every total (CA:69).
  - It guarantees a breeding target after failed clutches (CA:119). That makes it the only pitch that meets DEFAULT 1 for genetics.
- **Legends are the best WoW and VT idea in the set** (CA §3.2).
  - A Legend is a named fish, one per zone, caught once per account.
  - Legends bring back WoW's named fish, which Forever lacks: Old Ironjaw and Old Crafty are absent (README.md:132).
  - They mirror the VT's named fish, one per player (insaniquarium-virtual-tank.md:14,168).

**Weak spots.**
- **The VT loop is thin.**
  - The spine is a collection log, the one thing the VT never had (insaniquarium-virtual-tank.md:291,388).
  - The automatic feeder (the hopper) arrives with T2, about 15 min in (CA:158,193). From then on a fish sulks only after about 10 h of play without the tank being opened (CA:162). Care barely exists after the first quarter hour.
  - The first playable drops care states entirely (CA:506), and there is no opt-in raid.
  - Through T4, catches out-earn the tank even at C=40: 800 against 240 shimmer an hour at T1, and about 1,200 against 850 at T4 (CA §7.2) [I]. That turns the VT's fish-production engine around.
- **Legendary comes before Epic.**
  - A Legend is always Legendary, and the first one lands at 3.4–4.5 h (CA:197).
  - A wild Epic in practice needs a T3 species or better; at T3 it rolls on 0.04 % of catches (CA:106).
  - The first wild Gilded comes at about 20 h (CA:198).
- **One visual channel carries two meanings.** The skin shows both the species and the Colorway variant (CA:301,417). So a Colorway Loch Frenzy reads as a Redgill, which CA:437 admits.
- **Rest drifts from the decision.** Its rested pool boosts catches, one charge per catch (CA:163-164). The owner decided on a "rested tank" bonus (owner-forks.md#decided-away-2026-12-01). This is drift, not a break.
- **The spine is The Fishing Log's offer under new names.**
  - It has per-zone cards, rolled weights, records and an oversize roll. It also has bounty-like Requests and Wishes pinned to the quest tracker (fishing-log-addon.md:14-20).
  - This is Forever's most crowded niche. Forever Fishing has about 1.6M downloads, OneCast 202K and The Fishing Log 98.8K (competitor-addons.md:230-232).
- **Two loose ends.**
  - The Gilded "assay" has a price and a place (CA:198,457,509) but no definition.
  - Rockhide Strongfish 19808 is filed in both the Trophy Wall and the Salvage Ledger (CA:63,65).

## Must-answer lists under this lens

All three answer every item with numbers and citations. The cells note honesty and gaps.

| # | Living Tank | Angler's Legacy | Collector's Atlas |
|---|---|---|---|
| 1 Surplus offspring | Complete. Marks the Wildborn echo as its own idea [I] | Complete. Eggs wait dormant for ever; four exits, all chosen by the player | Complete. Breeding is "blocked, never lossy" |
| 2 Rarity from Common loot | Complete. States that pity covers only tank-side rolls | Complete. Admits pity delivers the top tiers, but leans on the undefined Zone Legends | Complete. The card shows quality as a readable sum |
| 3 Species on few bodies | Strongest body map, one meaning per channel. Fallback not sent to the owner | Count holds on recount (33 species, 9 skins, 7 models). Full 2D asked as owner question 3 | Admits Frenzy species look alike, and sends the fallback to the owner. Skin has two meanings |
| 4 First 30 minutes | Honest: "genetics is still a promise". Timing is optimistic | Keyed to catch numbers, with the fresh and the owner's account told apart. Consistent | Reconciles exactly, but there is no care in the first 30 minutes |
| 5 Social | Seed-checked rolls kept apart from self-reported ones; watch-only fallback | Derby weights anyone can verify; listen-only fallback | Podiums only on real items; receive-only fallback |
| 6 First playable | Has the care and production loop. v1.0 includes social | Doubles as the fishing capture session. v1.0 is M4 | A log plus shimmer flakes; care is cut |
| 7 Economy in C | Formula and tables, but the first-upgrade time drifts | Tables that hold only at 1 h a day | Clearest formula, with real-time floors |
| 8 Other activities | Every row has a client signal or a probe | Same, plus a cap on activity XP | Same, plus a status column |
| 9 Distinct from rivals | Most complete, with a trade-dress list | A table; the Keep rule is the caveat | Strong against MA; understates the overlap with The Fishing Log |
| 10 Sulking and rest | Rest multiplies tank production, the closest reading of the decision | The glow hole | Rest applies per catch, which drifts from the decision |

## Feasibility citations re-opened

| Pitch | Citation (claim) | Result |
|---|---|---|
| LT | forever-api.md:300 (the `UNIT_SPELLCAST_SENT` spellID is plain in 17,775 of 17,775 events) | Held |
| LT | fishing-log-addon.md:418 (custom channels carry no addon messages) | Held |
| LT | fishing-log-addon.md:393 (Rack and Hut auras 1280341 and 1280342) | Held (L) |
| LT | insaniquarium-virtual-tank.md:237 (the heir waits for a free slot) | Held (L) |
| LT | wow-assets.md:333 (Lunar Festival lanterns 199855–199858) | Held |
| AL | wow-progression-systems.md:83 (track rewards at 15/25/40/55 of 65 points) | Held |
| AL | tools/forever_globals.lua:48177 (the `bit` library is present) | Held, but headless tests can't assume it |
| AL | forever-api.md:408 (`C_Timer.NewTicker`) | Held |
| AL | wow-assets.md:330 (Great Pearl, creature display 112666) | Held |
| AL | AzerothAquarium.toc:10-21 (the TOC has no `Data\` block) | Failed: stale. `Data\` loads at lines 22–25 |
| CA | forever-fishing.md:270-276 (the smallest trophies weigh 10, 17 and 34 lb) | Held |
| CA | forever-api.md:353 (`GetLootSlotInfo` returns the item quality used as the real-quality floor) | Held |
| CA | wow-assets.md:512 (toothless shark 143835 is drawn by Curator, grade A) | Held |
| CA | fishing-log-addon.md:376 (uiMapIDs 2482, 2521, 2524, 2548 and 2652) | Held |
| CA | insaniquarium-virtual-tank.md:274 (the screensaver earns only with a collector pet; a design source) | Held (V) |
| CA | wow-assets.md:449-455 (music fileIDs 363078, 352864 and 6837) | Held |

The code references also held: the evict-oldest line at `Sim/Tank.lua:29` (LT and AL), and `Motion.seek` and `Motion.newRng` at `Sim/Motion.lua:50,102` (CA).

## Spine

**Living Tank carries the final design.**
- Its centre is the brief's first ask.
- It has no decision break and no drift. Its one unflagged item is the icon-tank fallback, which should go to the owner.
- It goes deepest on full genetics, the one decision the owner took against advice.
- Its chambers already grow the tank in mechanics and in theme together.
- It sits in the gap no rival fills.

Keep its single table of constants. Every number stays provisional and is retuned from logged catches per hour (README.md:212).

## Grafts (ranked)

1. **AL §3.6 and §1.3, companion slots.** Offer fewer slots than companions, in place of LT's fixed helper order (K25). This brings back the VT's choice of pets (insaniquarium-virtual-tank.md:270,380).
2. **AL §1.2, the Deeds track.** One-time, account-wide feats count backwards on first login and fill a track shaped like Forever's (wow-progression-systems.md:83-84). LT has no achievement layer, and this is the most WoW-native piece in any pitch. Leave AL's society and Charters for later, so the spine doesn't take on AL's seven tracks.
3. **CA §3.2, Legends.** They give a wild road to named fish beside LT's bred Paragons. Open the trails later, for example at Keeper 20 or skill band 3, so the first Legend lands after the first Epic.
4. **CA §4.3, breeding pity.** Add it, plus a floor on LT's mythic mutation (K17). This meets DEFAULT 1 for genetics.
5. **CA §12, podiums on real items (CA:390).** Add them on top of LT's seed-checked catches (LT Q5), so leaderboards stay honest even for bred fish (owner-forks.md#decided-social-2026-12-01).
6. **CA §3.1, self-healing pages.** Give LT's Codex pages source tags, the rule that an unseen Classic-only row turns optional after 150 catches, and "Discovered here" entries. The catch lists are LEAD (forever-fishing.md:16).
7. **CA §13, the look fork.** Send an icon-only tank, or 3D only on the fish's card, back to the owner as a fork (CA:448).
8. **AL §3.4, clicking in flight.** Pay ×1.5 for a mote clicked before it settles. This brings back an active-play reward that LT's Sweep removes (insaniquarium-virtual-tank.md:222).
9. **AL Q8 and §3.3, the activity-XP cap and the two-key pantry.** The cap keeps fishing central (owner-forks.md:69; AL:590). The pantry needs both a Cooking bracket and a rank bracket (AL:235), so Cooking 300 doesn't unlock every food at minute 0.
10. **CA §3.3, Seasons.** Real seasonal fish count only in a Seasons collection, outside every total (CA:69). That is the strict reading of DEFAULT 4.

## Fatal flaws

- **AL Q10, Rested Tide (AL:625).**
  - "The glow does not drain the pool," so the ×1.5 tank production runs for ever for anyone who does not fish.
  - That breaks the *capped* rested bonus (owner-forks.md#decided-away-2026-12-01), and it rewards not fishing.
  - The fix: the glow spends the pool per hour played, as LT's K32 does.
- **LT and CA:** none found.
- **No pitch breaks a Forever constraint.**
  - All three send only on GUILD, PARTY, RAID and WHISPER.
  - Each budgets 6 messages refilling at 1 per 1.5 s, under the reported 10 per prefix refilling at 1 per second (forever-api.md:284, L).
  - None sends in combat or in instances.
  - Shared tokens are plain text, names carry no realm, and Trial and Veteran accounts get a fallback.
- **No pitch breaks the IP rules.** None uses an Insaniquarium name. MA's pearls, bucket and dungeon ornaments are absent. None reuses The Fishing Log's distinctive grade words; CA's "Small" overlaps only as a generic word (fishing-log-addon.md:65).
- **Watch items** (these DEFAULTs are unconfirmed):
  - AL's caches with random contents (DEFAULT 1).
  - Seasonal fish with production power in LT and AL (DEFAULT 4).

## Shared gaps (all three)

- **No pitch adopts the VT's diets or food chains.** None has special diets, a provisioner that feeds every diet, or free fodder fish for predators (insaniquarium-virtual-tank.md:149-150,160,347-349,361).
  - After pets, this was the VT's main way to build a tank.
  - It is also the natural bridge to the owner's cooking decision. For example, some species could eat only a premium food that a Cooking threshold unlocks.
  - Owned fish must never be the fodder.
- **The daily cadence is not year one.**
  - All three run daily orders, but daily quests came in patch 2.1 (wow-progression-systems.md:18).
  - Forever has a weekly quest and the weekly Extravaganza. A weekly-first cadence, with dailies that bank, would feel more year one.

## Method

I read all three pitches in full, then the brief, the forks, the research index and the cited lines of the 8 studies. Every [I] figure is my own arithmetic over the pitch's constants, done in a throwaway script.
