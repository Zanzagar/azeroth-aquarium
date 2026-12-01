# Insaniquarium Deluxe's Virtual Tank: Mechanics Reference for Azeroth Aquarium
Date: 2026-12-01 · Status: research

## Summary

- **The Virtual Tank (VT) is never locked.** PopCap's readme says it can be played "any time" and that new profiles get 200 shells. The other modes feed it: they pay out most of the shells and unlock the pets. This corrects the brief's assumption that the VT has an unlock condition. [V] [S1:172-173][S1:306-309]
- **Shells are the VT's only currency.** They come from Adventure bonus rounds (streak combos), Time Trial (5 % of final money), Challenge (2,000 / 5,000 / 10,000 / 20,000 per tank), and from fed VT fish and some pets. The screensaver also earns them, but only if a collector pet picks them up. Coins are worth 1 to 20 shells. [V] [S1:254-261][S1:281-282][S1:300-302][S1:383-389][S1:464-482]
- **Owned fish never die, but each needs 3 pieces of food per calendar day to stay happy.** Hungry fish drop no shells. Mood shows on each fish. Neglected fish turn depressed and stop producing, and the guides say heavy neglect takes days to undo. [V] [S1:311-313][S1:376-379][S1:386-387]; [L] [S10:6][S3:2191-2197]
- **Growth takes days, not minutes.** A stage takes about a week (sources give 5 to 7 days) [L]. That growth counts days of care rather than feedings is my inference; no source states the rule [I]. A grown fish resells for up to 200 % of its price, and a fish sold on the day it was bought is fully refunded. [L] [S10:8][S3:2220-2221][S22:187]; [V] [S1:317-321]
- **The store has 8 slots and restocks at local midnight. Each slot sells one item per day.** It has 2 fixed slots, 2 daily-colour slots, 1 random-species slot, 1 trait slot that follows a fixed calendar of about 20 days, and 2 slots that walk through a fixed list (4 upgrades, 5 backdrops) and then sell random fish. [L] [S11:10-46][S11:116-140][S3:2049][S4:1256]
- **The store sells no music, no food and no pets.** Food is free. The 4 bonus pets and the pet-limit upgrades cost shells but are bought on the end-of-level screen, not in the store. This corrects the brief's premise. [L] [S11][S13:83-91][S28]
- **One tank per profile, 10 owned fish (20 after a 20,000-shell upgrade).** Backdrops only change the look; no source mentions multiple tanks. [L] [S24:5][S5:156]
- **Predators never eat owned fish.** They eat free, unowned "feeder" fish spawned by a Feed button, which can die. An opt-in alien raid (a 50,000-shell upgrade) attacks only feeders and drops shells. [L] [S11:18][S25:8-10][S3:1994-2010]
- **Traits are the rarity layer.** The trait fish (25,000 to 30,000) eat an odd diet, sing, swim backwards, move fast, turn invisible or roar. "Extremely rare" fish carry 2 traits (40,000), and 4 named fish (50,000) can each be owned once. Traits other than diet are almost purely cosmetic. [L] [S14][S17][S18]
- **Breeding passes traits to one heir.** A breeder's first baby is a named, owned fish that inherits its parent's traits and likes and drops better shells. Every later baby is edible feeder stock. [L] [S23:45-56]
- **Adventure pets become tank helpers, with 3 slots at first and up to 4, 7 or 11.** The automation puzzle (pets that feed, breed feeders and collect) is what lets the screensaver earn. [V] [S1:385-389]; [L] [S28:47-69][S31:112-149]
- **I found no evidence that anything is produced while the game is closed.** The screensaver is a separate program that runs the tank, and one guide reports a cap of about 5,000 to 9,000 shells per session. Changing the system clock is punished: fish turn depressed and the store sells out. [L] [S9:317][S3:2202-2215][S3:2515-2536][S53:3]; [I]
- **Completion is thin.** There are 2 trophies, one for the bonus-pet chain and one for all Challenge stories. The VT has no collection log, and its one-time purchases total about 610,000 shells. [L] [S29:5-12]; [I] §2.3
- **Genre hooks worth adopting:** collections that visibly fill the tank (Animal Crossing), themed set bundles and producing ponds whose capacity is raised by item requests (Stardew), visitors drawn by food plus a log book (Neko Atsume), fusion and hidden unlock conditions around a centrepiece that grows (AbyssRium), and real-time breeding toward "magic" fish (Fish Tycoon). [L] §11
- **The sources disagree on many numbers:** breeder price, trait-cycle length, alien drop value, singing cadence and the refund window. See §9 before reusing any figure.

## Scope, method, evidence

**Question.** How does Insaniquarium! Deluxe's Virtual Tank work, which Adventure mechanics feed it, and what could a WoW Forever addon reimplement under its own names and art?

**Tags.**
- **[V] VERIFIED:** a primary source, meaning PopCap's own readme or product page (archived) or the ForeverAPI client dump.
- **[L] LEAD:** a community wiki, StrategyWiki, GameFAQs guide, forum thread or store listing. Text I read raw is still a LEAD. A "(fetch summary)" note means a summarising fetch tool's paraphrase, so I give no quote marks.
- **[I] INFERRED:** my own reasoning or arithmetic.

**Citations.** `[S1:311]` means source S1, line 311 of the local copy named under Sources. A range reads `:311-315`. A citation with no line points to a whole page I saw only as a fetch summary. Wiki sources are pinned to `oldid` revisions.

**Method.**
1. The Insaniquarium fandom HTML is behind Cloudflare, so I pulled all 215 articles, 2 blog pages and 1 Lua module as wikitext through the MediaWiki API.
2. PopCap's readme (v1.1) and its product page came from the Wayback Machine (2011 snapshots).
3. GameFAQs returns 403 to automated fetches, so its 3 guides came from Wayback snapshots (2019 and 2024).
4. StrategyWiki came through its API and TCRF through Wayback. Wikipedia, Steam and the App Store came through the fetch tool.
5. For the genre scan, the AbyssRium, Neko Atsume, Stardew and Nookipedia wikis came through their APIs, and Fish Tycoon came from store listings.

I executed nothing from downloaded data. I parsed it with `python3 -I` scripts kept in a separate `scripts/` folder.

**Path aliases** (each `alias/file:line` resolves to an absolute path):

| Alias | Absolute root |
|---|---|
| W | `/home/corey/.cache/azeroth-aquarium-scratch/insaniquarium-virtual-tank/wiki/pages` |
| WD / WB / WM | the same root with `wiki/pages_deluxe`, `wiki/blogs` or `wiki/modules` in place of `wiki/pages` |
| GF | `/home/corey/.cache/azeroth-aquarium-scratch/insaniquarium-virtual-tank/gamefaqs` |
| PC | `/home/corey/.cache/azeroth-aquarium-scratch/insaniquarium-virtual-tank/popcap` |
| SW | `/home/corey/.cache/azeroth-aquarium-scratch/insaniquarium-virtual-tank/strategywiki` |
| TC | `/home/corey/.cache/azeroth-aquarium-scratch/insaniquarium-virtual-tank/tcrf` |
| GN | `/home/corey/.cache/azeroth-aquarium-scratch/insaniquarium-virtual-tank/genre` |
| FA | `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI` |

**IP rule.** Insaniquarium's names appear only in the fact tables (§1 to §9), so each claim can be checked against its source, and every name carries a neutral role. §10 uses neutral names only. None of the game's names, bios, songs or art should ship.

**Version caveat.** The readme is v1.1 (built 2008-01-23) [S1:7-11], and TStodden's bug notes describe v1.0 [S3:2464]. Some conflicts in §9 may come from version drift. [I]

## 1. Identity and access

| Fact | Detail | Tag / source |
|---|---|---|
| Game | *Insaniquarium! Deluxe*, developed by Flying Bear Entertainment and published by PopCap. Readme v1.1, release date 2004-09-01. | [V] [S1:5-15] |
| Designer | George Fan worked at Blizzard from 2002 to 2004 while developing the game further for PopCap (fetch summary). | [L] [S8] |
| Modes | 4 modes: Adventure, Timed, Challenge, Virtual Tank. | [V] [S2:105]; [L] [S7] |
| VT access | "You can play Virtual Tank any time." Two guides agree it is open from the start. | [V] [S1:172]; [L] [S3:207][S5:3] |
| Starting shells | 200. | [V] [S1:308-309] |
| Gates on other modes | Each tank opens in Time Trial once cleared in Adventure. Challenge opens after Adventure is finished. | [V] [S1:265-266][S1:286-287] |
| Profiles | Each person on a PC gets a profile. Winning the pets again needs a new profile. | [V] [S1:177-183][S1:510-515] |
| Top bar | **Store** (buy), **Fish** (rename, sell, hide, details), **Pets** (add pets), **Feed** (shown only when a fish needs special food), **Tank** (backdrops, names, screensaver). | [V] [S1:323-348] |
| Tank options | Show fish names; show the capacity device; show the alien beacon (hiding it stops aliens); allow fish to drop shells; always show hunger. | [V] [S1:355-379] |
| Pre-release name | "Trophy Tank", per early screenshots. | [L] [S10:53] |
| Screensaver binary | The `-screensaver` flag launches a separate executable, `WinFish_Scr.exe`. | [L] [S9:317] |

## 2. Shells (the VT currency)

### 2.1 Where shells come from

| Source | Amount and rule | Tag / source |
|---|---|---|
| Adventure bonus round | Shells rain down for a timed round, and clicking the same shell type in a row pays more each time. A first playthrough has 3 bonus rounds. Bonus Adventure adds one after every level. | [V] [S1:254-261] |
| Bonus-round combo detail | The nth same-type shell in a row pays n × its value, capped at 10 and then reset (so 20-shell sacks give up to 500 each). The timer grows each round. | [L] [S39:8-12] |
| Time Trial | 5 % of the money held when time runs out. | [V] [S1:281-282] |
| Challenge | 2,000 / 5,000 / 10,000 / 20,000 shells for tanks 1 to 4. | [V] [S1:300-302] |
| VT fish and pets | They drop shells when fed. A screensaver session adds shells only if a pet collects them. | [V] [S1:383-389][S1:551-555] |
| "give" code | Moves shells to another profile on the same PC, once Tank 1 is cleared. | [L] [S37:61][S3:2326] |
| Wallet cap | 9,999,999 shells. | [L] [S3:2039][S37:61] |

### 2.2 Denominations

| Coin (VT) | Value | Dropped by (VT) |
|---|---|---|
| Silver shell | 1 | medium guppy; smallest ball fish |
| Gold shell | 2 | large guppy; small heir; skull-head fish; the skeleton pet |
| Star | 3 | star guppy (glitch only), elephant pet. Feed-button stars cannot be collected. |
| Blue shell | 5 | king guppy, medium heir, carnivore, starcatcher (1 per 3 stars), large ball fish, defeated alien |
| Bomb / Beetle | 5 / 7 | bomb pet / guppycruncher |
| Spiral shell, oyster pearl | 10 | beetlemuncher, large heir, mini-alien; oyster pet |
| Sack of shells | 20 | ultravore, king heir, grown alien, some named fish |

Values are [V] [S1:464-482]. The droppers are [L] [S13:12-81].

### 2.3 Where shells go (one-time sinks)

| Sink | Cost | Tag / source |
|---|---|---|
| Upgrade chain: capacity 20,000 → alien beacon 50,000 → feed tier 20,000 → utility feeder fish 50,000 | 140,000 | [L] [S11:116-133][S26:28] |
| 5 backdrops at 15,000 each | 75,000 | [L] [S11:136]; [I] arithmetic |
| Bonus chain (end-of-level screen): 4 bonus pets (20k, 25k, 30k, 35k), then a 4-pet limit (40k), then a 7-pet limit (45k) | 195,000 | [L] [S28:11-69][S13:83-91] |
| 4 named fish at 50,000 each | 200,000 | [L] [S18:2-4] |
| Trait fish | 25,000–40,000 each, unlimited | [L] [S14] |
| **One-time total** | **≈610,000** | [I] |

The guide author says "over 1,000,000 Shells is a bit excessive" [L] [S3:2039-2041]. Shells run out of uses. [I]

## 3. The store ("Fish Emporium")

### 3.1 Slots and rotation

| Slot | Contents | Rotation | Tag / source |
|---|---|---|---|
| A | Basic guppy, 25 | daily; owned guppies can never be eaten | [L] [S11:12-15] |
| B | Basic carnivore, 100 | daily; never eats owned fish | [L] [S11:17-18] |
| C | Colour guppy, 500 (sometimes rainbow, 2,500) | the colour changes daily; these fish never reach king | [L] [S11:21-24] |
| D | Colour carnivore, 1,000 (rainbow 5,000) | the colour changes daily | [L] [S11:26-29] |
| E | Another random species, with no traits | random, and some species rarer; usually 2,500–10,000, up to 20,000 | [L] [S11:31-41] |
| F | A trait fish (§3.3) | fixed cycle: 20 days per wiki, 21 per one guide | [L] [S11:43-48][S3:2148] |
| Upgrade | 3 upgrades, then the utility fish, in order; then a random fish (25–50,000) | walks the list, then random | [L] [S11:116-119] |
| Backdrop | 5 backdrops, then a random fish | walks the list, then random | [L] [S11:135-138] |

- A bought slot shows SOLD OUT until tomorrow [L] [S4:1255-1257].
- The store restocks at midnight on the PC clock [L] [S11:10][S3:2049].

### 3.2 Species catalogue (wiki table, [L] [S12:10-185])

| Species | Neutral role | Price | Eats | Drops by stage (shells) | Cadence |
|---|---|---|---|---|---|
| Guppy | basic producer | 25 | pellets | med 1 / large 2 / king 5 | ~30 s |
| Colour / rainbow guppy | cosmetic producer | 500 / 2,500 | pellets | 1 / 2 (no king) | ~30 s |
| Carnivore (+ colour 1,000, rainbow 5,000) | predator producer | 100 | feeder babies | 5 | ~30 s |
| Starcatcher | converter | 2,500 | stars | 5 per 3 meals | per 3 meals |
| Guppycruncher | chain producer | 2,500 | feeder babies | beetle (7) | ~30 s |
| Beetlemuncher | chain consumer | 3,500 | beetles | 10 | ~30 s |
| Breeder | breeder | 5,000 (§9) | pellets + exotic food | 1 named heir, then feeders | ~60 s |
| Heir (breeder's first baby) | bred producer | free | pellets | small 2 / med 5 / large 10 / king 20 | ~30 s |
| Ultravore | apex producer | 10,000 | carnivores | 20 | ~30 s |
| Skull head (VT-only) | novelty predator | 10,000 | feeder babies | 2; never grows | ~30 s |
| Tamed mini-alien (VT-only) | growing apex | 15,000 | carnivores, then ultravores | 10 → 20 | ~30 s |
| Ball fish (VT-only) | diet-shifting grower | 20,000 (§9) | 3 exotic foods, one per stage | 1 → 2 → 5 | ~7 s |
| Utility beetlemuncher (named) | universal provisioner | 50,000 | pellets | drops food for every special diet; no shells | ~15 s |
| 4 named fish | named uniques | 50,000 | pizza / carnivores / guppies / ultravores | 5 or 20 | ~30 s |
| Name-code guppy | secret unique | as bought | pellets | 20 once large; grows after 2 feedings | ~30 s |

The wiki table labels the smallest ball fish's drop "Spiral Shell (1)", but its value matches a silver shell, as the ball-fish and shell pages say. [L] [S12:142-147][S32:23][S13]

### 3.3 Traits (the rarity layer)

| Trait | Effect | Price | Days in the 20-day table |
|---|---|---|---|
| Exotic diet | Eats only pizza, ice cream or chicken. | 25,000 | 1, 3, 5, 9, 11, 13, 15, 19 |
| Very special diet | Eats guppies, carnivores or ultravores, which can mean cannibalism. In guppies, a glitch on about 1 in 20,000 feedings kills a small or medium guppy or turns a large one into a star dropper. | 30,000 | 4 |
| Musical genius | Sings a short public-domain melody every 5 feedings; hunger pauses during the song. | 30,000 | 2, 8, 12, 18 |
| Forwardly challenged | Swims backwards. | 25,000 | 6 |
| Speedy | Very fast. | 30,000 | 14 |
| Invisible | Translucent; shows when eating or singing. | 30,000 | 16 |
| Voracious | Roars at meals. | 25,000–30,000 | 10, 20 |
| Extremely rare | 2 traits (3 if invisible). About 10 combinations have been seen, in rarity tiers that testers observed. | 40,000 | 7 |
| Named unique | Fixed traits, colours, bio and hometown. One each per player. | 50,000 | 17 (an extremely rare fish once all 4 are owned) |

Sources: [L] [S14][S11:50-110][S15][S16:21][S16:141][S17][S18:2-8].
- **Name-entry codes.** Naming a basic guppy "Santa" at purchase gives it fast growth, 20-shell drops and seasonal songs; only one can exist. Naming any fish "1singingfish" adds singing. [L] [S37:42-56][S49]
- **Prediction.** The fixed order makes the next day's stock knowable: an extremely rare fish always follows a backwards fish. [L] [S14]

### 3.4 Upgrades (bought in order) [L]

| Upgrade | Price | Effect | Source |
|---|---|---|---|
| Capacity device | 20,000 | Raises named-fish capacity from 10 to 20. It can be hidden and keeps working. | [S24:5-7][S5:156] |
| Alien beacon | 50,000 | Summons aliens at intervals; the player fights them with a level-6 laser. Each vanishes after about a minute and drops a blue shell when killed (10 per one guide). Aliens cannot harm owned fish or pets, only feeders. | [S25:2-16][S3:451-452] |
| Feed tier | 20,000 | Pellets go from level 1 to level 3 (the best nutrition). | [S27:13][S27:19] |
| Utility feeder fish | 50,000 | Eats pellets and drops whichever special food the tank's fish need. | [S26:28-37] |

### 3.5 Backdrops, music, pets

- **Backdrops:** there are 6. The default is the Tank 1 scene; Tanks 2–5 and a VT-exclusive castle scene cost 15,000 each. The screensaver can rotate the owned backdrops. [L] [S11:135-140][S35:2][S36:5]; [V] [S1:410-413]
- **Music:** the store sells none, and no source describes choosing music in the VT. The music lives in tracker modules, with a range of patterns per tank. It probably follows the backdrop: the wiki notes Sandbox mode is the only place music can mismatch the backdrop. [L] [S62:2-5][S38:152-153]; [I]
- **Pets:** not sold in the store. Adventure unlocks them, and the bonus pets are bought with shells on end-of-level screens. [L] [S28:1][S30:13]

### 3.6 Selling, refunds, appreciation

- **Refund:** a fish sold on the day it was bought is fully refunded. Hovering the Sell button shows the refund. [V] [S1:317-321][S1:528-532]
  - Conflict: one guide says "24-hour" [L] [S3:2053-2054], against "same day" in the readme.
- **Resale after that:** a guppy sells for 50 % of its price when small, 100 % medium, 150 % large and 200 % as a king [L] [S22:187]. A ball fish sells for 50 %, 100 % or 150 % by stage [L] [S32:23-31]. A mini-alien sells for 50 % and 150 % once grown [L] [S33:43].
  - One guide gives "half" as the default and warns that grown fish appreciate [L] [S3:2069-2074].

## 4. Fish behaviour in the VT

### 4.1 Hunger, the daily quota, mood

| Layer | Rule | Tag / source |
|---|---|---|
| Daily quota | 3 pieces of food a day keep a fish "completely happy". After 3, it stops looking hungry until the next day unless the "always show" option is on. | [V] [S1:311-313][S1:376-379] |
| Satiety (moment-to-moment) | Hungry fish drop no shells, so screensaver income needs pets that feed. | [V] [S1:386-387] |
| Mood | Shown per fish on the Fish screen. Low mood stops shell drops until the fish is happy again. Heavy neglect takes "a couple of days" to undo. | [V] [S1:331-334]; [L] [S10:6][S3:2191-2197] |
| Mood labels | A 2019 wiki blog quotes "totally stoked", "pumped" and "horribly depressed". It says a clock jump of 7 or more days drops even top-mood fish to the bottom. | [L] [S53:3] |
| Food is free | Pellets and feeder fish cost nothing in the VT. The Feed button releases only one meal per fish that needs it. | [L] [S3:2000-2002][S3:2092-2093] |

How the layers combine [I]: the calendar quota drives mood and growth, and the moment-to-moment satiety timer gates each drop. Neither can kill an owned fish. No source states this combined rule, and I found no full list of mood states.

### 4.2 Growth

- **Pace:** about a week per stage with proper care [L] [S10:8]. One guide says about 5 days, "week tops" [L] [S3:2220-2221]. Another says "a few days" [L] [S5:5].
- **Long tail:** a king guppy takes "several weeks" [L] [S22:154]. A ball fish goes from small to medium to large about a week apart [L] [S32:16-31].
- **Shortcut:** the "Santa" name code makes a guppy grow after 2 feedings, the only fast path found [L] [S49].
- **Which species grow:** one guide says only guppies and mini-aliens grow [L] [S3:2228]. The wiki adds ball fish and breeders, says skull heads never grow, and says carnivores have a single stage [L] [S32][S23:43][S34:16][S57:65]. See §9.
- **Overfeeding risk:** a very-special-diet guppy is at risk on every feeding until it is large, so the wiki advises feeding only the daily minimum [L] [S15].

### 4.3 Drops

- **Cadence:** most species drop about every 30 s once grown and content. The ball fish drops about every 7 s, the breeder about every 60 s, and the starcatcher every 3 meals [L] [S12].
- **Pet effects:** in the VT, the singing pet makes every guppy drop 3 coins every 2 minutes [L] [S45:29]. The click-to-punch pet makes a fed fish drop at once, but not a hungry one [L] [S48:40-41].
- **Waste:** dropped coins sink and disappear at the floor. Several pets exist to collect them, slow their fall, or bounce them back up [L] [S30:117-129].

### 4.4 Predators, feeders, death

- **Owned fish never die and are never eaten.** The one exception is the very-special-diet glitch above. [V] [S1:311]; [L] [S10:6][S15]
- **Feeders.** The Feed button spawns unowned feeders. They never drop or grow, can be eaten, and can die. Owned predators eat only feeders and the pets' or breeders' babies. [L] [S10:20][S11:18][S57:71]
- **Aliens.** They appear only through the beacon and attack only feeders. [L] [S25:10][S3:2004-2010]
- **Pets.** They cannot be harmed. [L] [S30:11]

### 4.5 Names, profiles, heirs

- **Names:** every fish is named at purchase and can be renamed later. Names show under each fish unless turned off. [V] [S1:331-333][S1:355-358]
- **Fish screen:** shows mood, hometown and hobbies or interests, plus the purchase date. It also offers hide/show (double-click) and sell. [V] [S1:331-334][S1:534-535]; [L] [S10:16]
  - One guide sums it up as "names, likes and dislikes, personality, and needs" [L] [S4:1245].
- **Likes:** normal fish get random likes; a wiki note says 2 random likes plus the trait as a third. Named fish have scripted bios and hometowns. [L] [S60:94][S18:2]
- **Heirs:** a large breeder's first baby is named after it ("<parent> Jr."). The heir is owned and cannot be eaten. It inherits the parent's traits, likes and price basis, lists the tank itself as its hometown, and shows a birth date. Each breeder produces one heir; if the tank is full, the heir waits for a free slot. [L] [S23:46-54]

### 4.6 VT-only creatures

- **Fish:** the colour and rainbow variants, ball fish, skull heads, tamed mini-aliens and the named fish. Sandbox mode cannot spawn any of them. [L] [S38:159]
- **Backdrop:** the castle scene. [L] [S35:2]
- **Glitch fish:** the star guppy exists in the VT only through the glitch. [L] [S10:31][S15]

## 5. Pets (companions) in the VT [L]

- **How pets are won:** each Adventure level awards one pet, and only unlocked pets can join the VT. [V] [S1:243-246]; [L] [S3:2019-2021]
- **Slots:** 3 at first. Buying all 4 bonus pets offers a 4-pet limit (40,000, all modes), then a 7-pet limit (45,000, VT only). The 7-pet limit grants the silver trophy and Sandbox mode, and entering Sandbox raises the VT limit to 11 for free. Pets can be swapped at any time. [L] [S28:47-69][S3:2083]

| Pet | Neutral role | Effect in the VT | Screensaver value |
|---|---|---|---|
| Seahorse | auto-feeder | drops a pellet whenever a fish is hungry | essential [S31:113] |
| Momma fish | fodder breeder | births a feeder baby about every 26 s, food for predators | essential [S30:43-47] |
| Snail / jellyfish | collectors | collect coins on the floor or while drifting; fall asleep after about 3 min idle in the VT, but not in the screensaver | essential [S44:38][S30:56-62] |
| Elephant (bonus 1) | fed producer | eats pellets and throws stars or 5/10/20 coins; feeds converters | high [S30:157-162] |
| Mermaid | burst | every 2 min, all guppies drop 3 coins | high [S45:29] |
| Skeleton fish | free producer | drops a 2-shell coin every 6 s without food; collectors can pick it up | medium [S30:64-69] |
| Turtle / manta / hermit crab | waste control | slows falling coins / bounces them back up / keeps fish off the floor | medium [S30:90-129] |
| Oyster | click producer | a 10-shell pearl about every 40 s; must be clicked | none [S31:143] |
| Robot fish | risky producer | a 5-shell bomb every 18 s that kills feeders and cannot be auto-collected | harmful [S31:144] |
| Eel | culler | turns feeders (never owned guppies) into blue shells; needs clicks | none [S30:131-137][S31:143] |
| Penguin (bonus 4) | tap trigger | a click-punch makes fish drop or triggers pets; never sleeps in the VT | none [S48:72] |
| Dolphin | hunger oracle | marks hungry fish within the 3-a-day quota | none [S47:24][S31:147] |
| Nose fish (bonus 2) | delay / nuisance | 1-shell snot every 30 s; makes owned guppies hungry again; kills feeders | low [S46:37] |
| Swordfish / crab / shark / serpent (bonus 3) | defenders | attack beacon aliens; the shark sometimes eats a guppy | only with beacon [S30:37-41][S30:71-75][S30:139-143][S30:171-176] |
| Whale / angler | guardians | shelter guppies; pointless, since owned fish cannot die | none [S31:145-146] |
| Angelfish | reviver | revives corpses; rarely needed | low [S31:141] |
| Tadpole | mimic | turns into any unlocked pet (a second copy) | flexible [S30:151-155] |

- **Recipes.** The readme's recipe is "some fish to drop shells, a pet that feeds your fish, and a pet that collects shells" [V] [S1:517-522]. The community baseline is seahorse, momma fish and snail; with 11 slots, every income pet goes in [L] [S31:113][S31:137]. A guide walks through the same build as a "Tank Automation Team" [L] [S3:1443-1478].

## 6. Screensaver, time away, and the clock

- **Screensaver mode:** runs the selected fish and pets without opening the game, and adds the shells collected to the balance. It needs a feeder pet and a collector pet. [V] [S1:383-389]; [L] [S10:43-47]
  - Options: monitor power-save, sound, rotating owned backdrops, periodic darkening, and an on-screen count of shells collected. [V] [S1:395-422]
- **Session cap:** one guide reports a hidden cap of at least 5,000 and about 9,000 shells per screensaver session, after which fish stop dropping until the screensaver is interrupted [L] [S3:2202-2215]. In a 2017 Steam thread, the original poster reported fish stopping after about 7,000 to 8,000 shells, an independent data point; a 2023 reply only quotes the guide (fetch summary). [L] [S6]
- **In-game idling:** the VT does not auto-pause when the window loses focus [L] [S3:2012-2016]. The collector pets fall asleep after about 3 minutes with no input [L] [S44:38].
- **Game closed:** no source describes any catch-up production. [I]
  - What changes is calendar state: the daily quota resets, missed days lower mood, and the store restocks at midnight. [V] [S1:376-379]; [L] [S11:10][S3:2191-2197]
  - A save editor can "feed all your fish ... the maximum times needed for the day", which points to a per-fish counter of feedings per day in the save. [L] [S51:12]; [I]
- **Clock tampering:** moving the PC clock causes "The Bends": depressed fish and empty store slots, fixed by caring for the fish one day at a time back to the present. [L] [S3:2515-2536][S53:3]
- **Shell sharing:** the "give" code acts as a bank between profiles. [L] [S37:61]

## 7. Trophies and completion

| Item | Rule | Tag / source |
|---|---|---|
| Silver trophy | Buy all 4 bonus pets and both pet limits (195,000 shells). It appears next to the host on the title screen and opens Sandbox mode; Adventure need not be finished. | [L] [S29:5][S29:20][S28:51-60] |
| Gold trophy | Unlock every Challenge story (8 per tank, plus 1) while holding silver. The wiki flags this as uncited. | [L] [S29:12] |
| 100 % | The wiki counts 61 playthroughs (21 Adventure levels, 33 stories, Sandbox, the bonus purchases). | [L] [S55:11-12] |
| VT collection | Not found: no catalogue of unowned species and no completion reward. The Fish screen lists only owned fish. | [I] from [S1:331-334] |
| Backdrops | A guide flags "Collect All 6!"; nothing rewards it. | [L] [S3:2140] |

## 8. Adventure-mode loop (what defines the genre)

| Mechanic | How it works | Tag / source |
|---|---|---|
| Drops to click | Fed fish grow and drop coins and gems; the player clicks them. Bigger fish drop more valuable items. | [V] [S1:187-204] |
| Money values | Silver 15, gold 35, star 40, beetle 150, bomb 150, diamond 200, oyster pearl 250, pearl 500, chest 2,000. | [V] [S1:444-462] |
| Food economy | Each pellet costs $5. Quality upgrades take food from level 1 to level 3 ($200 each); a quantity upgrade ($300) allows more pellets at once, and holding the mouse button auto-feeds. | [L] [S27:4][S40:36-38]; [V] [S1:507-508] |
| Growth | Small, medium, large, then king after about 10 minutes alive. | [L] [S22:150] |
| Gated shop bar | In Tank 1, a medium guppy unlocks food upgrades, a large one unlocks the carnivore, and buying a carnivore unlocks the laser and egg pieces. | [L] [S3:1635-1637] |
| Food chains | Tank 1: guppy → carnivore. Tank 2: potion → star guppy → starcatcher. Tank 3: guppycruncher → beetle → beetlemuncher. Tank 4: breeder → guppy → carnivore → ultravore. Tank 5: boss. | [L] [S3:139-154] |
| Egg pieces | Buy 3 per level to hatch the level's pet. Prices climb from $150 (level 1-1) to $99,999 (the last level). | [V] [S1:196-199][S1:241-243]; [L] [S40:41-46][S41:1] |
| Aliens | Periodic invaders with about a 7.5 s warning. The player shoots them, or clicks beside them to push them away. One is immune to lasers and must be overfed. | [V] [S1:189-192][S1:493-499]; [L] [S58:5] |
| Pets | One per level; choose 3 per level (4 after the upgrade). | [V] [S1:243-246] |
| Time Trial | A money race (5 or 10 min) in which random helper pets can be bought at rising prices. | [V] [S1:265-279]; [L] [S42:6] |
| Challenge | All prices inflate (one guide: 1 % per 5 s) and aliens escalate every 6 min. Buying an egg piece resets prices. | [V] [S1:286-298]; [L] [S3:190-191] |

## 9. Source conflicts

| Item | Claim A | Claim B | Note |
|---|---|---|---|
| Breeder price | 5,000 [S12:112] | 10,000 [S5:54-55]; one guide gives a range of "2,500 – 25,000" [S3:365] | Slot E prices vary [S11:41]. |
| Ball fish price | 20,000 [S32:16][S5] | 25,000 [S3:406] | |
| Trait-slot cycle | 20 days [S11:46] | 21 days [S3:2148] | |
| Cycle order | Table: very special diet on day 4, speedy on day 14 [S11:50-110] | The live stock module swaps them [S54] | The named-fish page counts days ending in 2 from 2025 [S18:7], while the table has day 17. |
| Alien drop (VT) | blue shell, 5 [S13][S25:6] | spiral shell, 10 [S3:451-452] | |
| Singing cadence | every 5 feedings [S16:21] | every 3 [S4:1316] | |
| Refund window | the same calendar day [S1:319-320] (primary) | 24 hours [S3:2053][S32:23] | The primary source should win. |
| Capacity | 10, then 20 [S24:5][S5:156] | "only 20 fish slots" [S3:2079] | That guide probably assumes the upgrade. [I] |
| Selling the utility fish | it can be re-bought for 50,000 [S26:37] | the whole upgrade chain returns: 140,000 and 4 days [S3:2546] | Possibly v1.0 versus later builds. [I] |
| Growth pace | about a week per stage [S10:8] | about 5 days [S3:2220]; "a few days" [S5:5] | |
| Who grows | guppy and mini-alien only [S3:2228] | ball fish and breeder grow too [S32][S23:43] | |
| Smallest ball fish's drop | labelled "Spiral (1)" [S12:145] | silver, 1 [S32:23][S13] | A table typo. |
| When bonus pets can be bought | after every level once Adventure is finished [S13:84] | after any bonus round or Time Trial tank, even early [S30:13][S29:20] | |

## 10. Distillation for Azeroth Aquarium

All neutral names. Every "addon" line in this section is **[I] INFERRED** design reasoning, not a decision.

### 10a. Core loops

| Loop | Source pattern (neutral) |
|---|---|
| Moment-to-moment (seconds) | Drop food → fish eat → fish release currency tokens that sink → click them, or let a collector companion grab them before they fade. An opt-in raid adds click-to-defeat invaders that drop a bonus token. |
| Session (5 to 15 minutes a day) | Meet every fish's daily quota (3 meals) → check moods → visit the daily market (fixed, rotating and calendar slots) → buy, sell, rename or hide fish → set companions → leave the idle display running. [S3:2163-2166] |
| Long-term (weeks) | Raise fish through stages gated by days (about 1 week each) → grow apex producers and heirs → buy the upgrade chain (capacity, raids, feed tier, provisioner) → backdrops → named uniques and rare trait fish → companion slots (3 → 4 → 7 → 11) → trophies. |
| Cross-mode bridge | The skill modes pay currency and unlock companions. The tank is where that progress persists and is displayed. |

### 10b. Neutral mechanics list → WoW addon window

| Mechanic | Source behaviour | How it could work in a WoW addon window [I] |
|---|---|---|
| Catch intake | The store's fixed slots supply basic fish. | Each real fishing catch offers its species to the tank. `IsFishingLoot` is in the dump [V] [S90:344001]; catch detection is covered in competitor-addons.md §8. |
| Producer fish | Drops tokens whose value grows with stage. | Each species has a token tier per stage; tokens are clickable icons that sink and fade in the tank frame. |
| Predator producer | Eats feeder fodder, never owned fish. | Predators eat "fodder" (junk or small catches turned into fodder); owned fish are always safe. |
| Converter | Eats a drop type and returns a better token every N meals. | Turns low tokens into high ones, which rewards building food chains. |
| Chain producer and consumer | One fish's drop is another fish's food. | Species pairs that make a chain, e.g. a crawler-dropping fish feeding a crawler-eater. |
| Breeder → heir | One named heir inherits traits and likes and drops better; later babies are fodder. | Pairing two fish yields an heir with inherited affixes; extra babies become fodder. Extending this to two-parent genetics fills a gap (10c). |
| Daily care quota | 3 meals per calendar day keep a fish happy. | A quota per server day; `GetServerTime` and `C_DateAndTime.GetCurrentCalendarTime` are in the dump [V] [S90:335800][S90:193142]. |
| Mood | Visible; low mood stops drops; recovery takes days. | A mood bar per fish that gates drops, plus a gentler recovery to avoid the source's punishment spiral. |
| Day-gated growth | About a week per stage while cared for. | Stages count days fed on server time, which also removes the clock-change exploit. |
| Appreciation + buyback | Same-day refund; resale grows with stage. | Release or sell a fish back for currency that scales with stage; free undo on the day of purchase. |
| Daily market | Fixed slots, rotating slots, a trait calendar, one item per slot per day. | A daily stall seeded by the server date, so it is the same for everyone and invites "what's in stock today" talk. |
| Traits (affixes) | Diet swap, motion and visibility quirks, singing, roar; double-trait rares. | Affixes with real effects (yield, diet, companion synergy) as well as looks; this fixes the cosmetic gap. |
| Named uniques | One per account, fixed bio, very expensive. | Hand-written "legendary" fish, each with its own story and acquisition. |
| Naming secrets | Typing special names unlocks hidden fish. | Easter-egg names that unlock hidden variants. |
| Capacity expansion | 10 → 20 fish. | Tank tiers or extra tanks per water type (fixes the one-tank gap). |
| Feed quality tier | A better pellet makes fish grow and fill faster. | Food tiers, possibly crafted (an open question for the WoW-systems research). |
| Universal provisioner | One fish that feeds every special diet. | A late-game companion or fixture that automates odd diets. |
| Invasion beacon | Opt-in raiders that harm only fodder and drop currency. | Opt-in WoW-like raiders as a click mini-event; owned fish are never at risk. |
| Collector companion | Auto-collects tokens; sleeps when the player is idle. | Helpers that auto-collect while the window is open. |
| Waste control | Slow fall, bounce, floor-keeping. | Upgrades that slow or keep tokens; cheap, readable synergies. |
| Burst companion | Every 2 min, all basic producers drop at once. | A periodic "chorus" proc and a visible timer. |
| Companion slots | 3 → 4 → 7 → 11. | Slots unlocked by WoW progress such as fishing skill or dungeons (the cross-mode bridge). |
| Idle display | The screensaver runs the tank and earns, but only with automation, and is capped per session. | Addons run only while the client is logged in, so offer an idle mode while AFK. Any credit for time logged out must be computed at login, with a cap. |
| Streak bonus | Same-type streaks multiply, capped at 10. | A bonus mini-game or catch-streak multiplier. |
| Backdrops | Owned scenes rotate in the idle display. | Scenes per zone or water type using in-client art by path or fileID (project rule). |

### 10c. What made the VT compelling, and where it was thin

I found no survey of player opinion. The judgements below are inferred from the mechanics, plus signals from fan tools (all [I] unless tagged).

| Strength | Evidence | Keep as |
|---|---|---|
| Persistent, named individuals with profiles | Mood, hometown, hobbies, rename [S1:331-334] | Fish identity cards. |
| Progress elsewhere pays into the tank | Shells from 3 modes; pets from Adventure [S1:172-173][S1:243-246] | WoW play (fishing, dungeons, skills) pays into the tank. |
| Daily rhythm | A 3-a-day quota, midnight restock, trait calendar [S1:311-313][S11:10][S11:46] | Daily care plus a daily market. |
| An automation puzzle | Readme recipe; community combo guides [S1:517-522][S31:112-149][S3:1443-1478] | Companion synergies as the main buildcraft. |
| Rarity to chase | Traits, double-trait rares, 4 named fish, multi-week growers [S14][S17][S18][S32:18] | A rarity ladder with real effects. |
| Secrets | Name codes, the Konami code [S37:42-68] | Hidden names and variants. |
| Patience rewarded | Resale up to 200 % [S22:187] | Growth that raises value. |

| Gap | Evidence | Fix direction |
|---|---|---|
| Finite sinks; currency piles up | About 610,000 shells of one-time sinks (§2.3); "over 1,000,000 ... excessive" [S3:2039-2041] | Repeatable sinks: tank tiers, habitats, rerolls, upkeep, cosmetics. |
| No collection log or completion reward in the VT | §7 | A catalogue of unowned species with set rewards (§11: the museum fill, bundles). |
| One tank, capped at 20 | [S24:5] | Several habitats keyed to water or zone. |
| Traits mostly cosmetic | [S14] (only diet changes care) | Affixes that change yield or synergy. |
| One heir; no mixing of two parents | [S23:48] | Pairing genetics with inherited affixes. |
| Feeding becomes a chore | Fans built feeder bots and auto-feeders; a save editor adds "feed all ... maximum times needed for the day" [S52][S51:12] | Gentle decay; companions that automate care. |
| No trading or social layer | The same save editor adds fish trading via package files [S51:10] | Shareable fish cards or links (feasibility unknown). |
| Punitive clock and recovery | The Bends; multi-day depression [S3:2515-2536][S3:2195-2197] | Server time, plus fast recovery from neglect. |
| The idle tank plays itself | A fully automated tank "just let it run" [S3:1472-1473] | Goals, requests and events that need the player's choices. |

## 11. Genre scan

### Fish Tycoon (2004) / Fish Tycoon 2 (2018)
- **Goal by breeding:** cross-breed fish to rediscover 7 "magic fish", a genetic puzzle. [L] [S70][S71] (fetch summaries)
- **Real time:** the game keeps progressing in real time even with the device off. [L] [S71]
- **Care:** fish get illnesses to cure, and tank supplies "magically enhance" the aquarium. [L] [S71]
- **Fish Tycoon 2:** more than 400 species; research into advertising, environment and food sustains rarer species; renovating the storefront reveals surprises; a hired mascot draws crowds. [L] [S72]
- **Not found:** the actual gene model (which traits, how they are inherited). I tried Wikipedia, Steam, the App Store and search; a breeding-chart PDF was garbled and unsourced.

### Tap Tap Fish AbyssRium (2016)
- **Core loop:** earn "Vitality" to buy fish and coral (the game launched 2016-07-14). A central rock creature grows with every upgrade, and upgrades include tap bonuses, fish and coral. [L] [S73:15][S73:23][S74:2-4]
- **Materials and fusion:** 5 material farms feed decorations and "fusion fish", each made from another fish plus materials (108 species as of July 2024). [L] [S74:4][S75:1]
- **Event layers:** "hiding fish" are bought with event currency (281 as of July 2024). The feature list includes daily attendance, a lucky bubble, a luck shell and a season pass. [L] [S76:2-6][S74:77-86]
- **Unlock conditions:** a 2016 guide lists hidden-fish conditions such as playing at midnight 10 times or at 4 a.m. 5 times, playing 20 times in a day, idling an hour, returning from a notification after 2 h away (a 10 % chance), and sharing photos (fetch summary). [L] [S86]
- **Away play:** the App Store editors' note says the world comes alive while the player is away (fetch summary). [L] [S77]

### Neko Atsume (2014)
- **Food gates visits:** cats visit only while food is out. A bowl runs out over hours (the free food lasts 8 h), and some rare cats need particular foods. [L] [S79:8-10][S79:20]
- **Log book:** the Catbook records every cat's visits and the goodies it used. Visits the player missed are still logged and still rewarded, and repeat visitors leave mementos. [L] [S80:4][S80:11][S80:17]
- **Scale:** 86 cats (26 rare) as of v1.15.0, daily passwords, 7 yard remodel styles, and no end game (fetch summary). [L] [S78]

### Stardew Valley
- **Display tanks:** furniture tanks hold 1, 3, 4, 5 or 6 swimming fish by size, plus decorations. [L] [S81:3][S81:44-56]
- **Collection bundle:** the Community Center fish tank is completed with themed bundles (river, lake, ocean, night fishing, crab pot, specialty), each paying a reward. The finished tank fills with fish. [L] [S82:388][S82:400-527]
- **Producing ponds:** a pond holds one species. Fish reproduce every 1 to 5 days up to capacity, which starts at 3 and rises to 10 through item-request "quests"; ponds produce roe and other items. [L] [S83:20][S83:28][S83:38-44]

### Animal Crossing: New Horizons
- **Exhibit fill:** the museum's fish tanks start bare and fill with plants and rocks as more fish are donated. Rooms are sorted by freshwater, river altitude and sea depth. [L] [S84:96]
- **Catalogue:** the Critterpedia shows each fish's season, hours, location and donated flag. Completing the fish page earns a golden-rod recipe, and miles tiers pay at 10, 20, 40, 60 and all entries. [L] [S85:3-5][S85:56-64]

### Hooks to adopt

| Hook | Proven in | Fixes VT gap | Azeroth Aquarium shape [I] |
|---|---|---|---|
| A collection that visibly fills the tank | ACNH museum; Stardew bundle tank | No collection log | Each set of species completed adds scenery to its habitat. |
| Themed set bundles with rewards | Stardew | No completion reward | Sets by zone, water type and season or time of day. |
| Capacity raised by item requests | Stardew ponds | Finite sinks | A habitat asks for specific catches or materials to grow. |
| Food sets the visitors | Neko Atsume | Little reason for player choices | The bait or food placed decides which rare fish or visitors appear. |
| A log that records missed events | Neko Atsume | Punishing absence | A "while you were away" ledger with capped rewards. |
| Fusion and hidden unlock conditions | AbyssRium | Thin rarity | Secret recipes (time of day, zone, combinations of fish). |
| A centrepiece that grows | AbyssRium | No visible progress | A centrepiece that levels with tank progress. |
| A breeding puzzle toward "magic" fish | Fish Tycoon | One heir, no genetics | Pairing to reach legendary fish. |
| Tiered catalogue milestones | ACNH miles | No completion arc | Rewards at 10, 20, 40, 60 and all species. |

## 12. Not found, and what I tried

- **A full list of mood states and their thresholds.** I tried the wiki (all 215 articles), the readme, 3 GameFAQs guides and StrategyWiki. I found only 3 labels in a blog [S53].
- **The lists of random likes and hometowns.** I tried the wiki, the guides and TCRF via Wayback. The save editor's field list was not retrieved.
- **Music the player can choose, or music for sale.** The wiki, readme and guides have none [S11][S1].
- **Multiple tanks per profile.** None found. The save editor's "all your tanks" means one tank per profile [S51:10-12]. [I]
- **Production while the game is closed.** None found; see §6.
- **The exact rule for growth (days fed versus feedings) and the mood decay curve.** Sources give only rough durations.
- **Live GameFAQs.** It returns 403, so I used Wayback copies. I could not read TCRF or Fandom HTML directly (Cloudflare) and used the API and Wayback instead.
- **Fish Tycoon's gene model and AbyssRium's exact unlock conditions.** Only paraphrases and search snippets were available.
- **Direct evidence of player opinion** (reviews quoting the VT). Not gathered; 10c is inference plus the fan-tool signals.

## 13. Open questions

1. **Food:** should the daily quota be free clicks (as in the source) or cost WoW items, such as cooked fish or bait? This decides how much the tank ties into WoW systems.
2. **Away time:** no credit (as in the source), capped catch-up computed at login, or an in-game AFK display mode only?
3. **Fodder:** what replaces the free feeder fish for predators? Junk catches, a free spawn, or no predators at all?
4. **Market:** keep a daily rotating stall at all, given that fish come from real catches? Or turn it into a store for decorations, companions and food?
5. **Heir inheritance:** one parent (as in the source) or two-parent genetics?

## Sources

1. **[S1]** PopCap, *Insaniquarium Deluxe Readme* v1.1 (Wayback 2011-07-22). [V] http://web.archive.org/web/20110722115404/http://www.popcap.com:80/games/insaniquarium/pc/readme. Local: `PC/popcap_readme_2011.txt`.
2. **[S2]** PopCap, Insaniquarium PC product page (Wayback 2011-04-06). [V] http://web.archive.org/web/20110406041720/http://www.popcap.com:80/games/insaniquarium/pc. Local: `PC/popcap_pc_2011.txt`.
3. **[S3]** TStodden, *Insaniquarium Deluxe FAQ* v2.002 (2010-01-02), GameFAQs 35666, CC licence (Wayback 2024-01-05). [L] http://web.archive.org/web/20240105224340/https://gamefaqs.gamespot.com/pc/924446-insaniquarium-deluxe/faqs/35666. Local: `GF/faq_35666_body.txt`.
4. **[S4]** tiamat101, *Insaniquarium Deluxe FAQ/Walkthrough* v1.4 (2005-02-16), GameFAQs 34368 (Wayback 2024-01-05). [L] http://web.archive.org/web/20240105224632/https://gamefaqs.gamespot.com/pc/924446-insaniquarium-deluxe/faqs/34368. Local: `GF/faq_34368_body.txt`.
5. **[S5]** StrategyWiki, "Insaniquarium! Deluxe/Virtual Tank", oldid 1105814. [L] https://strategywiki.org/w/index.php?title=Insaniquarium!_Deluxe/Virtual_Tank&oldid=1105814. Local: `SW/Insaniquarium_Deluxe_Virtual_Tank.wiki`.
6. **[S6]** Steam Community thread on VT fish that stop dropping shells (2017–2023), fetch summary. [L] https://steamcommunity.com/app/3320/discussions/0/1488866813757893216
7. **[S7]** Wikipedia, "Insaniquarium", fetch summary. [L] https://en.wikipedia.org/wiki/Insaniquarium
8. **[S8]** Wikipedia, "George Fan", fetch summary. [L] https://en.wikipedia.org/wiki/George_Fan
9. **[S9]** TCRF, "Insaniquarium" (Wayback 2025-09-15). [L] http://web.archive.org/web/20250915202626/https://tcrf.net/Insaniquarium. Local: `TC/tcrf_insaniquarium.txt`.
10. **[S10]** Insaniquarium Wiki (fandom), "Virtual Tank Mode", oldid 14677. [L] https://insaniquarium.fandom.com/wiki/Virtual_Tank_Mode?oldid=14677. Local: `W/Virtual_Tank_Mode.wiki`.
11. **[S11]** Insaniquarium Wiki, "The Fish Emporium", oldid 14622. [L] `W/The_Fish_Emporium.wiki`
12. **[S12]** Insaniquarium Wiki, "Virtual Tank Fish", oldid 14624. [L] `W/Virtual_Tank_Fish.wiki`
13. **[S13]** Insaniquarium Wiki, "Shells", oldid 14522. [L] `W/Shells.wiki`
14. **[S14]** Insaniquarium Wiki, "Attributes", oldid 14646. [L] `W/Attributes.wiki`
15. **[S15]** Insaniquarium Wiki, "Very Special Diet", oldid 14679. [L] `W/Very_Special_Diet.wiki`
16. **[S16]** Insaniquarium Wiki, "Musical Genius", oldid 14617. [L] `W/Musical_Genius.wiki`
17. **[S17]** Insaniquarium Wiki, "Extremely Rare Fish", oldid 14633. [L] `W/Extremely_Rare_Fish.wiki`
18. **[S18]** Insaniquarium Wiki, "Pre-named", oldid 14665. [L] `W/Pre-named.wiki`
19. **[S22]** Insaniquarium Wiki, "Guppy", oldid 14686. [L] `W/Guppy.wiki`
20. **[S23]** Insaniquarium Wiki, "Breeder", oldid 14609. [L] `W/Breeder.wiki`
21. **[S24]** Insaniquarium Wiki, "Bubbulator", oldid 14551. [L] `W/Bubbulator.wiki`
22. **[S25]** Insaniquarium Wiki, "Alien Attractor", oldid 14552. [L] `W/Alien_Attractor.wiki`
23. **[S26]** Insaniquarium Wiki, "Cookie", oldid 14647. [L] `W/Cookie.wiki`
24. **[S27]** Insaniquarium Wiki, "Fish Food", oldid 14320. [L] `W/Fish_Food.wiki`
25. **[S28]** Insaniquarium Wiki, "Bonus Pets", oldid 13410. [L] `W/Bonus_Pets.wiki`
26. **[S29]** Insaniquarium Wiki, "Trophies", oldid 13888. [L] `W/Trophies.wiki`
27. **[S30]** Insaniquarium Wiki, "Pets", oldid 14302. [L] `W/Pets.wiki`
28. **[S31]** Insaniquarium Wiki, "Pet Combinations", oldid 14570. [L] `W/Pet_Combinations.wiki`
29. **[S32]** Insaniquarium Wiki, "Ball Fish", oldid 14454. [L] `W/Ball_Fish.wiki`
30. **[S33]** Insaniquarium Wiki, "Minisylvester", oldid 14463. [L] `W/Minisylvester.wiki`
31. **[S34]** Insaniquarium Wiki, "Bilaterus Head", oldid 14464. [L] `W/Bilaterus_Head.wiki`
32. **[S35]** Insaniquarium Wiki, "Exclusive Tank", oldid 14281. [L] `W/Exclusive_Tank.wiki`
33. **[S36]** Insaniquarium Wiki, "Tanks", oldid 13588. [L] `W/Tanks.wiki`
34. **[S37]** Insaniquarium Wiki, "Codes", oldid 14541. [L] `W/Codes.wiki`
35. **[S38]** Insaniquarium Wiki, "Sandbox Mode", oldid 14294. [L] `W/Sandbox_Mode.wiki`
36. **[S39]** Insaniquarium Wiki, "Bonus Round", oldid 11452. [L] `W/Bonus_Round.wiki`
37. **[S40]** Insaniquarium Wiki, "Adventure Mode", oldid 14636. [L] `W/Adventure_Mode.wiki`
38. **[S41]** Insaniquarium Wiki, "Egg Pieces", oldid 13795. [L] `W/Egg_Pieces.wiki`
39. **[S42]** Insaniquarium Wiki, "Time Trial Mode", oldid 14093. [L] `W/Time_Trial_Mode.wiki`
40. **[S44]** Insaniquarium Wiki, "Stinky", oldid 14588. [L] `W/Stinky.wiki`
41. **[S45]** Insaniquarium Wiki, "Meryl", oldid 14515. [L] `W/Meryl.wiki`
42. **[S46]** Insaniquarium Wiki, "Nostradamus", oldid 14438. [L] `W/Nostradamus.wiki`
43. **[S47]** Insaniquarium Wiki, "Blip", oldid 14209. [L] `W/Blip.wiki`
44. **[S48]** Insaniquarium Wiki, "Walter", oldid 14107. [L] `W/Walter.wiki`
45. **[S49]** Insaniquarium Wiki, "Santa", oldid 14674. [L] `W/Santa.wiki`
46. **[S51]** Insaniquarium Wiki, "Cheat Programs" (save editor feature list), oldid 13622. [L] `W/Cheat_Programs.wiki`
47. **[S52]** Insaniquarium Wiki, "Insaniquarium mods" (fan utilities list), oldid 14682. [L] `W/Insaniquarium_mods.wiki`
48. **[S53]** Insaniquarium Wiki, "Blog:Time traveling", oldid 9904. [L] `WB/Blog_Time_traveling.wiki`
49. **[S54]** Insaniquarium Wiki, "Module:EmporiumStock", oldid 14441. [L] `WM/Module_EmporiumStock.wiki`
50. **[S55]** Insaniquarium Wiki, "Insaniquarium! Deluxe", oldid 14640. [L] `WD/Insaniquarium_Deluxe.wiki`
51. **[S57]** Insaniquarium Wiki, "Carnivore", oldid 14685. [L] `W/Carnivore.wiki`
52. **[S58]** Insaniquarium Wiki, "Aliens", oldid 14675. [L] `W/Aliens.wiki`
53. **[S60]** Insaniquarium Wiki, "Ludwig", oldid 14650. [L] `W/Ludwig.wiki`
54. **[S62]** Insaniquarium Wiki, "Blog:Music modding tutorial (by canine rappah)", oldid 9899. [L] `WB/Blog_Music_modding_tutorial_by_canine_rappah_.wiki`
55. **[S70]** Wikipedia, "Fish Tycoon", fetch summary. [L] https://en.wikipedia.org/wiki/Fish_Tycoon
56. **[S71]** Apple App Store, *Fish Tycoon* (LDW Software), fetch summary. [L] https://apps.apple.com/gb/app/fish-tycoon/id297606726
57. **[S72]** Steam, *Fish Tycoon 2: Virtual Aquarium* (Last Day of Work, 2018-05-17), fetch summary. [L] https://store.steampowered.com/app/845250/
58. **[S73]** AbyssRium Wiki, main page (API, 2026-12-01). [L] https://abyssrium.fandom.com/wiki/Abyssrium_Wiki. Local: `GN/abyssrium/Abyssrium_Wiki.wiki`.
59. **[S74]** AbyssRium Wiki, "Saltwater Tank". [L] https://abyssrium.fandom.com/wiki/Saltwater_Tank. Local: `GN/abyssrium/Saltwater_Tank.wiki`.
60. **[S75]** AbyssRium Wiki, "Fusion Fish". [L] `GN/abyssrium/Fusion_Fish.wiki`
61. **[S76]** AbyssRium Wiki, "Hiding Fish". [L] `GN/abyssrium/Hiding_Fish.wiki`
62. **[S77]** Apple App Store, *Tap Tap Fish – AbyssRium*, fetch summary. [L] https://apps.apple.com/nz/app/abyssrium/id1068366937
63. **[S78]** Wikipedia, "Neko Atsume", fetch summary. [L] https://en.wikipedia.org/wiki/Neko_Atsume
64. **[S79]** Neko Atsume Wiki, "Food" (API, 2026-12-01). [L] https://nekoatsume.fandom.com/wiki/Food. Local: `GN/neko/Food.wiki`.
65. **[S80]** Neko Atsume Wiki, "Catbook". [L] https://nekoatsume.fandom.com/wiki/Catbook. Local: `GN/neko/Catbook.wiki`.
66. **[S81]** Stardew Valley Wiki, "Fish Tank" (API, 2026-12-01). [L] https://stardewvalleywiki.com/Fish_Tank. Local: `GN/stardew/Fish_Tank.wiki`.
67. **[S82]** Stardew Valley Wiki, "Bundles" (Fish Tank section). [L] https://stardewvalleywiki.com/Bundles. Local: `GN/stardew/Bundles.wiki`.
68. **[S83]** Stardew Valley Wiki, "Fish Pond", oldid 194160. [L] https://stardewvalleywiki.com/mediawiki/index.php?title=Fish_Pond&oldid=194160. Local: `GN/stardew/Fish_Pond.wiki`.
69. **[S84]** Nookipedia, "Museum", oldid 1256148. [L] https://nookipedia.com/w/index.php?title=Museum&oldid=1256148. Local: `GN/acnh/museum.wiki`.
70. **[S85]** Nookipedia, "Critterpedia", oldid 1255732. [L] https://nookipedia.com/w/index.php?title=Critterpedia&oldid=1255732. Local: `GN/acnh/critterpedia.wiki`.
71. **[S86]** GameSkinny, "Tap Tap Fish AbyssRium: how to unlock every hidden fish" (2016-08-20), fetch summary. [L] https://www.gameskinny.com/tips/tap-tap-fish-abyssrium-how-to-unlock-every-hidden-fish/
72. **[S90]** ForeverAPI `docs/api.json` (dump of build 1.60.1.70862; the installed client is 71139), clone @ d7ba56e. [V] `FA/docs/api.json`: `GetServerTime` :335800, `C_DateAndTime.GetCurrentCalendarTime` :193142 (both status "verified"), `IsFishingLoot` :344001 (status "undocumented"), all inside the `functions` block (lines 145708–387882).

Fandom page URLs follow the pattern `https://insaniquarium.fandom.com/wiki/<Page>?oldid=<id>`. Source numbers skip values I did not end up citing.
