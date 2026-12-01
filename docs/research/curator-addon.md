# Curator addon: progression systems study
Date: 2026-12-01 · Status: research

**How to read this.** `.../Curator` stands for `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/Curator` (the installed v1.15.8, read only; nothing was executed). Tags, as in `competitor-addons.md`:
- **[V]** verified: read in the 1.15.8 code or data, our ForeverAPI dump, or Blizzard's Forever UI source.
- **[L]** lead: README and changelog text, the website, CurseForge pages and comments, and the author's code comments about how the client behaves.
- **[I]** inferred: my own reasoning or arithmetic.

The README stops at 1.15.6, and much of its body predates 1.15.0. Where it disagrees with the code, I give the code value. Licence: the code is All Rights Reserved, `Data/` is GPL-3.0 (`.../Curator/LICENSE.txt:27-38`). This page paraphrases mechanics and copies no code, strings or media.

## Summary

- **What it is.** Curator is a card-collecting meta-game laid over normal WoW Forever play. Every creature is a card, every zone, dungeon and raid an album: 79 album entries in `Data/` (42 zones, 35 dungeons and raids, 2 limited editions), with 6 rarities. Scale: 183,061 CurseForge downloads, 10,720 collectors ranked on its site, and 9 releases in 16 days (1.15.0 to 1.15.8). [V/L] (§A1, [S1]-[S4])
- **Core loop: an activity bar above the XP bar.**
  - World points: an XP-giving kill 2, a quest objective step 4, a quest 20, a discovery 10, a level 40.
  - 100 points give a booster of the album you are standing in.
  - Instances have their own bar, capped at 45 dungeon and 5 raid boosters a week. [V] (§A1)
- **Progression stack, all account-wide.**
  - Collector level 1–100: 3,493,040 XP to level 60, 11,784,640 to level 100.
  - A rank emblem every 5 levels, and a visible pick-1-of-3 reward on every level.
  - 3 talent trees used at the same time; about 391 achievements (README count) that feed titles.
  - Daily, weekly and monthly quest boards with server-timed resets. [V/L] (§A2)
- **Rarity has no pity.** Every card rolls on its own. A guaranteed epic existed, then was removed in 1.2. The bad-luck valve is the 10→1 exchange contract, whose "collection clause" guarantees a card the album is missing when all 10 inputs come from that album. [V] (§A3)
- **Every copy is unique, and that is the endgame.** Each copy has a story, a hidden wear grade (20 levels), and, if titanforged, one of 19,683 patterns. Grade and pattern are revealed only by paid NPC services: appraisal at a banker, a certificate from a mage trainer, and restoration by an enchanter that runs in real time. [V] (§A4)
- **Tie-ins to the real game are its strongest idea.** Bankers, innkeepers, general-goods vendors, auctioneers, capital leaders and the enchanting, mage, warlock, priest, alchemy and rogue trainers each host a Curator service in a panel beside the game's own window. [V] (§C)
- **Inns double as a retention system.**
  - A daily stamp card (7 stamps give a booster) and a passport of 47 inns (README count).
  - Innkeeper loyalty ranks.
  - Offline rest (100 per 8 h, cap 300), each point doubling a card-find roll.
  - A daily dish buff and 3-day "leads" on a missing card.
  This transfers most directly to an aquarium. [V] (§A8)
- **Fishing barely counts.** A catch (`IsFishingLoot` on `LOOT_READY`) is one "gather" for quests and one tick for a few gathering talents. Professions stopped giving boosters in 1.2, and a player asked for fishing albums. That leaves the niche open for us. [V/L] (§C)
- **The reveal is the product.**
  - The pack's light climbs the rarity colours up to its best card before it bursts.
  - Cards turn over in slow motion, with effects that scale by rarity, and the best ones come last.
  - Legendary cards get a cinematic with the creature's own voice line.
  - Everything can be skipped, and a compact window keeps the world visible. [L/V] (§B)
- **Economy.** One soft currency, rubies, comes from play only. It is tuned so a heavy player can buy one zone display (16 boosters) a week. Paid services and a shop are the sinks. Trades between players are free but held 7 days before they count, and an auction house is judged by the author's website. [V/L] (§A6, §A7)
- **Loot-box and gambling patterns.**
  - "Collection cases" use Counter-Strike 2 odds and keys bought with rubies.
  - A Gambler talent tree offers All In, Martingale and Double or Nothing.
  - Rewards tied to the author's Twitch channel were withdrawn after a player reported them. [V/L] (§A9, §E)
- **Churn is the main complaint.** Within days, 1.15.x reworked the currency display, the talents, prices and event dates. Players also cite mandatory updates of 0.9–2 GB, popups over game dialogs and guild spam. [L] (§E, [S6])
- **Forever client facts (detail in §D6).**
  - `ReloadUI` is blocked for addons; Curator overlays a secure `/reload` macro instead.
  - Names are "First Surname", with no realm.
  - Addons cannot post on chat channels.
  - SavedVariables floats are written to 16 digits.
  - Secret values cause real taint errors.
  - Kill credit pairs `PARTY_KILL`, whose GUIDs are sometimes secret, with the XP chat line.
  - Models use ModelScene actors, framed by their bounding box, and flat art gets perspective from `Texture:SetVertexOffset`.
  [V/L] (§D)
- **Adopt, re-implemented:**
  - a catch bar that pays out zone-themed bait;
  - a fish journal by zone with big completion rewards;
  - visible pick-1-of-3 level rewards;
  - hidden per-fish quality revealed at an NPC;
  - pattern-numbered golden fish;
  - releasing 10 duplicates for a missing fish;
  - inn rest for the tank, and innkeeper rumours that point to a missing fish. (§E)
- **Avoid:**
  - cases, keys and gambling talents;
  - missable one-time feats;
  - weekly rule churn;
  - an external-app gate and a remote kill switch;
  - one huge media folder;
  - popups over game dialogs;
  - level gates that lock late starters out of early content. (§E)

## A. System inventory

### A1. Core loop: albums, boosters, cards

| System | What it does | Motivation | Key numbers (code @1.15.8 unless [L]) | Evidence |
|---|---|---|---|---|
| Albums | One album per zone (its capital included), per dungeon and per raid. Event albums are limited editions that count toward no total. | Collection, exploration | 79 entries: 42 zones, 35 dungeon/raid, plus Hallow's End and Hardcup [V]. The site says 77 albums and 7,926 cards [L]; the README still says 69 and 7,317 [L]. Each album has exactly one mythic (its capital's leader, last boss or mightiest creature). | `Data/*.lua` (grep of `ns.Series`); `.../Curator/README.md:8-18`; [S1] |
| World booster bar | What you do where an album lives fills a 100-point bar; when full, you get a booster of that album. | Routine, steady drip | Kill 2, objective step 4, quest 20, discovery 10, level 40. Collector daily quest 25, dungeon daily 50. | `.../Curator/Rewards.lua:25-37`; `.../Curator/README.md:45-56` |
| Instance bar | A separate bar inside dungeons and raids. | Group content | Creature 0.2, elite 0.5, boss 10, last boss 30. Cap of 45 dungeon and 5 raid boosters a week (5 a day before 1.15.1). A too-low dungeon gives nothing. Each character's first clear gives a bonus booster. | `.../Curator/Rewards.lua:31-41`; `.../Curator/README.md:60-62` |
| Zone booster | 8 cards, each rolled on its own. | Luck, anticipation | Common 70 %, uncommon 22, rare 6.5, epic 1.2, legendary 0.25, mythic 0.05. Titanforged 2 % per card; thunderforged dropped to 0 in 1.15.1. [I] About 49 % of boosters hold a rare or better, 11 % an epic or better, 2.4 % a legendary or better, 15 % a titanforged card. | `.../Curator/Collection.lua:9-19` |
| Instance booster | 5 cards, rare at least. | Prestige | Rare 89 %, epic 10, legendary 1. In 0.5 % of boosters the last boss's mythic replaces the best card. Titanforged 2 %. | `.../Curator/Collection.lua:22-30` |
| Event booster | 5 cards. | Seasonal | Mythic 0.4 %, legendary 1.5, epic 5, rare 15, uncommon 33. One card in 10 is "corrupted", with a 1–100 % gauge skewed low. | `.../Curator/Collection.lua:32-47` |
| Golden booster | 5 cards, all epic or better. | Big reward | First card legendary (mythic 5 %); the others 85 % epic, 14 % legendary, 1 % mythic. Given for a complete album and by golden quests (paused). | `.../Curator/Golden.lua:37-39`; `.../Curator/Level.lua:36-41` |
| Card found on a creature | An XP-giving kill can drop that creature's own card. | Surprise, mastery of a zone | By rarity: 1.2 %, 0.8, 0.5, 0.3, 0.15, 0.05. Bosses: 3 / 2 / 0.8 / 0.3 % for rare to mythic. | `.../Curator/Rewards.lua:50-51` |
| Exchange contracts | 10 duplicates of one rarity and finish give 1 card of the next rarity: legendary at most, never a mythic. The output comes from the input albums in proportion. With all 10 from one album, the "collection clause" gives a card that album lacks. By default one copy of each card is kept. Up to 100 at once. | Turns duplicates into progress (the pity valve) | Size 10, max 100. Legendary and mythic copies cannot go in. A register keeps the last 20. | `.../Curator/Contract.lua:14-23`; `.../Curator/README.md:111-128` |

### A2. Progression

| System | What it does | Motivation | Key numbers | Evidence |
|---|---|---|---|---|
| Collector level | Levels 1–100. XP comes from cards (by rarity and finish) and from quests. | Long arc | Card XP by rarity: 10, 15, 25, 45, 60, 100. Titanforged adds 100 in a zone, 500 in an instance; corrupted adds 150. Curve: 1,000 XP for level 2, a ramp to 5,400 at level 11, then ×1.10 a level from a 2,000 base to level 40 (82,290), +5,500 a level to 59, +1,000 a level after 60. Totals: 3,493,040 to level 60, 11,784,640 to 100. The author estimates level 60 at about six months for a very big player. | `.../Curator/Level.lua:4-11`; `.../Curator/Level.lua:25-35`; [I] computed |
| Ranks | A new emblem every 5 levels: 12 metals, Copper to Elementium; Legend at 60; 7 gems, Citrine to Diamond; "Curator" at 100. A new rank breaks the old emblem on screen. | Status | 21 ranks | `.../Curator/Level.lua:59-82`; `.../Curator/README.md:169` |
| Level reward | Each level shows 3 offers, drawn once and kept in the sealed save. The player takes one. Plus rubies. | Agency, anticipation | Weights: zone booster 20, rubies 20 (2,000–20,000), card 20, dungeon booster 10, raid booster 8, golden booster 2. Cases have their own chance (Winter Veil 20 %). 2,500 rubies a level, +20,000 on a new rank. | `.../Curator/Level.lua:217-225`; `.../Curator/Level.lua:324-344`; `.../Curator/Rubies.lua:44-45`; `.../Curator/Cases.lua:138` |
| Talents | Since 1.15.1, three trees used at once: Explorator, Bounty Hunter, Gambler. Tiers open as points go in; summits; buttons for active talents. | Build identity | First point at level 5, then one a level to 60 (56), then one every 2 levels (76 at 100). 7 tiers × 4 columns; a tier opens per 5 points spent in its tree. Respec costs 16,000 rubies, doubling up to 5 times (512,000), one step cheaper for every 30 days without one. | `.../Curator/Talents.lua:5-31` |
| Gathering talents (Explorator) | Gathering, fishing included, feeds the bar and finds. | Mastery of a profession | Per rank (5 ranks): +0.4 bar points per node or fish; 0.3 % chance of a missing common or uncommon card of the zone. Bountiful double count: 5 % a rank. Ruby proc: 1 % a rank. Gold Rush: once a day, gathering counts ×3 for 30 min. Crafting is capped at 50 items a day. | `.../Curator/Talents.lua:111-121`; `.../Curator/Talents.lua:132`; `.../Curator/Talents.lua:48-55`; `.../Curator/Talents.lua:2503-2543` |
| Achievements | 391 in 13 categories by the README [L] (the code lists 14 categories, `.../Curator/Achievements.lua:17`), plus 21 secret ones shown as riddles. Each point claims rubies and XP. A complete album pays far more. A bestiary tracks creature types and 17 beast families. | Completion, status | 200 rubies a point. A complete album gives a whole level of XP, 50k / 100k / 200k rubies (zone, dungeon, raid) and a golden booster of your choice. | `.../Curator/README.md:133-145`; `.../Curator/Rubies.lua:43-51` |
| Titles | 8 titles from achievement points, Novice to Eternal Collector (3,000 points), plus prestige titles from feats and talent summits. Shown in tooltips, the guild and the profile. | Social status | Thresholds 50, 200, 500, 900, 1,400, 2,000, 3,000 | `.../Curator/README.md:150-152` |
| Quest boards | Account-wide; goals drawn from what the account can do. See the table below. | Routine (daily, weekly, monthly) | Reset at the server's daily and weekly times; months by the calendar. Rewards of a quest done but expired are still granted. | `.../Curator/Quests.lua:4-16`; `.../Curator/README.md:206-208` |
| Golden quests (**paused** since 1.13.0) | A weekly quest from a capital leader, sized to the character's level bracket. | Weekly goal | 215 kills (or 150 kills plus 100 gathers, never fish), 3 rares and 4 dungeons. Pays 12,000 XP, 250 bar points, a golden booster (pick 1 of 3) and 40,000 rubies. All progress is lost at the weekly reset. | `.../Curator/Golden.lua:6-16`; `.../Curator/Golden.lua:28-48`; `.../Curator/Golden.lua:672`; `.../Curator/Rubies.lua:46` |
| XP potions (1.15.1) | Bought from alchemy trainers. | Speed-up sink | Minor: +50 % for 1 h, 10,000 rubies. Major: +200 % for 2 h, 150,000. Infinite: +300 % for 3 h. | `.../Curator/Gifts.lua:1609-1613` |

**Quest boards** (`.../Curator/Quests.lua:233-253`) [V]. Goal sizes, day / week / month: kills 60 / 700 / 2,500; turn-ins 5 / 40 / 150; gathers 25 / 220 / 800; boosters opened 2 / 18 / 70 (`.../Curator/Quests.lua:60-66`). You can reroll a whole page for 3× its rubies (`.../Curator/README.md:202`). Since 1.15.0 there is also one free single-quest reroll a day, and a quest type can be set aside (`.../Curator/README.md:538`).

| Board | Count | XP | Other reward | Rubies |
|---|---|---|---|---|
| Daily | 10 | 200 | 25 bar points | 800 |
| Weekly | 5 | 1,200 | 1 zone booster to choose | 6,000 |
| Monthly | 3 | 6,000 | 3 zone boosters | 25,000 |
| Dungeon daily (level 15) / weekly / monthly | 2 / 1 / 1 | 500 / 3,000 / 10,000 | 50 points / 1 / 2 dungeon boosters | 1,200 / 10,000 / 35,000 |
| Raid weekly / monthly (max level) | 1 / 1 | 4,000 / 15,000 | 1 / 2 raid boosters | 15,000 / 50,000 |
| PvP daily / weekly / monthly (level 10) | 5 / 3 / 2 | 400 / 2,500 / 8,000 | points / boosters | 800 / 6,000 / 25,000 |
| Event boards (Discovery, Winter Veil, Weapon Case) | 4 daily (chain up to 8), 2 weekly (up to 4) | 300 / 2,500 | 1 case each (3 for the Veil weekly) | 800 / 6,000 |

### A3. Luck, rates, pity and rerolls

| System | What it does | Evidence |
|---|---|---|
| Luck tracker | Your epic, legendary and mythic cards against what the odds predicted, and boosters since your last legendary or mythic. Moved off the public profile to a private statistics page in 1.14.0. | `.../Curator/Luck.lua:5-17` |
| Statistics page | Every rate comes from the same functions the draws use, and lists the talents that modify it, so the page cannot disagree with the draws. | `.../Curator/Rates.lua:5-11` |
| No pity | Before 1.2 an epic was guaranteed after a dry run of boosters. 1.2 removed it along with the per-album gauges. The code comment says plainly: no guarantee, contracts instead. | `.../Curator/Core.lua:893-904`; `.../Curator/Collection.lua:9-12`; `.../Curator/README.md:780` |
| Outcome rerolls | A paid quest-page change, a free daily quest reroll, Second Chance (redraws a case result; 1–3 charges, each back after 6 h) and Double or Nothing (±2 cards). | `.../Curator/README.md:202`; `.../Curator/README.md:492`; `.../Curator/Talents.lua:173-178` |
| "Reroll" is a naming trap | `Reroll.lua` covers alts. The first Forever character is the main, changeable once a week. An alt under level 10 banks everything in a chest that opens at 10 (no penalty since 1.15.0; −75 % before). Alts open nothing, do no quests and sign no contracts. | `.../Curator/Reroll.lua:6-23`; `.../Curator/Reroll.lua:38-43` |

### A4. Copies, condition and NPC services: the collector-grade endgame

| System | What it does | Key numbers | Evidence |
|---|---|---|---|
| Copy identity | Each copy records its number, finish, when, how, where and by which character it came, and where a traded copy first came from. Also its grade, restorations, pattern and wear seed. All of it travels in trades and chat links. | Short keys, whole numbers only | `.../Curator/Copies.lua:16-34`; `.../Curator/README.md:81-90` |
| Wear | Each copy draws a hidden condition: flaws drawn on the card art (corners, edges, scratches, creases, stains, paper). No number shows until it is appraised. | 20 levels in bands: 1–13 20 %, 14–17 70 %, 18–20 10 % | `.../Curator/Wear.lua:5-30`; `.../Curator/README.md:303-305` |
| Appraisal (banker) | A paid grade from 1 to 10 to the tenth, from 3 marks (corners, edges, surface; centering was dropped in 1.15.1). The copy goes into a labelled slab with a certificate number. Only a flawless copy gets a 10. | 500 / 800 / 1,500 / 2,500 / 4,500 / 7,500 rubies, common to mythic | `.../Curator/Expertise.lua:6-32`; `.../Curator/README.md:314`; `.../Curator/README.md:522` |
| Certificate (mage trainer) | A titanforged copy must be certified before appraisal. The certificate reveals its pattern number (1–19,683, i.e. 27³ foil variants) and its family, one of 12 equally likely; the first twelve numbers count as "originals". | Price = appraisal price | `.../Curator/Mages.lua:6-16`; `.../Curator/Patterns.lua:23-24`; `.../Curator/README.md:324` |
| Restoration (enchanting trainer) | A real-time job that runs while you are offline, one kind of flaw per job. Rate and odds depend on the enchanter's rank. Each restoration costs 0.2 grade, and a restored copy never reaches 10. | 550 rubies an hour (journeyman) to 2,500 (master); success 70–80 % to 100 %; stain risk 25 % to 1 %; price × rarity (1, 3, 6, 12, 25, 50); titanforged ×3 | `.../Curator/Restore.lua:5-25`; `.../Curator/Restore.lua:208-219` |
| Seal and purify (warlock and priest trainers) | For Hallow's End's corrupted copies: a sealing ceremony with a rank from I to X, or a purification. | Rank X is 4 %; seal 750–11,250 rubies; purification 10 + gauge × a rarity factor | `.../Curator/Seal.lua:27-32`; `.../Curator/README.md:237-240` |
| Naming trap | There are two "seals": the save's anti-tamper hash and the warlock seal. There are also two "cases": the protective slab or display case, and the loot crates. | | `.../Curator/Core.lua:430`; `.../Curator/Displays.lua:20`; `.../Curator/Cases.lua:76-80` |

### A5. Showcasing and social status

| System | What it does | Evidence |
|---|---|---|
| Profile showcase | 3 pinned cards, the finest 30 pulls, a title and a rank emblem. Shown to other Curator users in the tooltip. | `.../Curator/README.md:155-160` |
| Chat link | Shift-click posts a plain-text tag. Curator renders it as a rarity-coloured link to the exact copy, wear and grade included. | `.../Curator/README.md:360` |
| Guild feed | Best pulls are announced. A live panel replays a guildmate's pack climbing to its best card (rare or better since 1.14.2). Cards on your wanted list are marked in guildmates' albums. | `.../Curator/README.md:384-386`; `.../Curator/README.md:402`; `.../Curator/UI/Live.lua:9-19` |
| Displays and protective case | A sealed 3D box of 16 boosters, sold in a shop that rotates every 3 days and offers unlocked albums only. A protective case keeps one sealed as a collectible. | `.../Curator/Displays.lua:6-20`; `.../Curator/Displays.lua:43-60` |
| Souvenirs | Certified titanforged cards from the author's streams. Inventory only; they count toward nothing. Their Twitch-drop delivery was withdrawn. | `.../Curator/README.md:259-263`; [S6] comment 100002397 |
| Leaderboard | On the website, fed by the companion app. 10,720 collectors; median level 20, top level 57. | `.../Curator/README.md:409`; [S3] |

### A6. Currencies

**Rubies** are the only live currency: account-bound, earned from play only, and tradeable only through the ruby box added to trades in 1.15.2 (`.../Curator/README.md:509`; `.../Curator/Trade.lua:73`). The design target is that a player of 3–5 hours a day can afford one zone display a week (`.../Curator/README.md:266`; `.../Curator/Displays.lua:32-35`). Every reward was multiplied by 10 in 1.15.0, and the weekly guard was removed (`.../Curator/Rubies.lua:41`; `.../Curator/Rubies.lua:85-87`; `.../Curator/README.md:535`).

| Sources (code @1.15.8) | Sinks (code @1.15.8) |
|---|---|
| Quests per board (§A2 table) | Displays: 70k / 120k / 200k / 600k (zone, event, dungeon, raid), doubled on 19 Nov (`.../Curator/Displays.lua:39-43`) |
| 200 per achievement point; 2,500 a level, +20,000 a rank; complete album 50k / 100k / 200k (`.../Curator/Rubies.lua:43-51`) | Boosters to choose: 2,000 / 7,500 / 20,000, 2 a week (`.../Curator/Rubies.lua:62-63`). A player reported booster prices doubling on 20 Nov ([S6] comment 8760680), but `RB.PACK` is unchanged, so that likely means the displays [I]. |
| A real quest turned in pays 1 ruby per copper of its reward (10 at least), once per quest and character (`.../Curator/Rubies.lua:52-59`) | Reseller's 5 cards of the day: 2,000 to 1,000,000; 1 in 15 titanforged at ×3 (`.../Curator/Reseller.lua:23-39`) |
| Reseller buyback: 10 / 20 / 40 / 100 / 250 / 600, cut to a fifth on 12 Nov (`.../Curator/Reseller.lua:32-37`) | Appraisal and certificates (500–7,500); restoration by the hour; seal and purify; rumour 800 (`.../Curator/Tavern.lua:74`) |
| Talent procs; gift codes (`.../Curator/Gifts.lua:6-15`) | Quest-page change at 3× its reward; respec 16k→512k; case keys 1,500–5,000 (`.../Curator/Cases.lua:153`); potions; Mystery Box 10,000 (`.../Curator/Talents.lua:63`) |

Other currencies:
- **Diamonds** were meant for dungeons, raids and battlegrounds only, and to be the only way to buy displays and cases. They were built and switched off the same day (`ns.DIAMONDS = false`) [V] (`.../Curator/Diamonds.lua:6-28`; `.../Curator/Core.lua:15-19`).
- **Gold, silver and red rubies** (1.15.1) was a display change only. It was reverted in 1.15.2 because players read the red count as their whole purse [V/L] (`.../Curator/Rubies.lua:24-32`; `.../Curator/README.md:504-505`).

### A7. Player-to-player economy

| System | What it does | Key numbers | Evidence |
|---|---|---|---|
| Reseller (general-goods and trade-supply vendors) | Sells 5 cards of the day; buys back anything for very little. Sales of a card's last copy are confirmed. | Stock 5 | `.../Curator/Reseller.lua:20-41`; `.../Curator/README.md:293-296` |
| Trades | Free and serverless, up to 8 lines a side. A value gauge is a guide only. Received cards stay locked until the partner's game saves (3 days at most), then held 7 days before they count for achievements or can be traded again, so lending a card to finish an album earns nothing. Offers expire after 7 days. Wanted list of 60. | Gauge by rarity 1 / 3 / 10 / 60 / 300 / 1,500 (×25 thunderforged, ×100 titanforged) | `.../Curator/Trade.lua:70-101`; `.../Curator/README.md:390-406` |
| Steamwheedle Exchange | A cross-faction, cross-realm market held by the website: listings sit in deposit in the save, the app uploads them, the website judges each one, and answers return in a signed feed every 15 min. Requires the companion app. | Listings of 1/3/5/7 days; 10 % cut; 7-day quarantine | `.../Curator/Market.lua:5-20`; `.../Curator/Market.lua:49`; `.../Curator/README.md:606` |
| Winter Veil gifts (1 Dec – 2 Jan) | Wrapped cards, cases or rubies with a letter, to friends only; they open on 25 Dec. Half-price "market" items can only be given. | Gifts open from 25 Dec | `.../Curator/Discovery.lua:679-685`; `.../Curator/README.md:488-491` |

### A8. Location-based play: inns, tavern, lodging

| System | What it does | Key numbers | Evidence |
|---|---|---|---|
| Loyalty card | One stamp a day for the account, at any innkeeper. A full card gives a booster of that inn's album. Friday evening counts double; a toast with another collector adds one. | 7 stamps; the day starts at 5:00 Paris | `.../Curator/Inns.lua:25`; `.../Curator/README.md:346` |
| Passport | One visa per inn. | Boosters at 10, 25 and all inns (47 by the README [L]) | `.../Curator/Inns.lua:35`; `.../Curator/README.md:347` |
| Innkeeper loyalty | Ranks at 1 / 5 / 10 / 20 stamps (rumours from rank 2; a signed card at the top). Your home inn (hearthstone) counts double. | XP: stamp 40, full card 200, visa 25 | `.../Curator/Inns.lua:27-37`; `.../Curator/Tavern.lua:69-70` |
| Rest | Logged out, or online, in a resting area, the account accrues rest. Each point doubles one card-find roll, never on bosses or mythics. | 100 per 8 h, cap 300 | `.../Curator/Lodging.lua:5-10`; `.../Curator/Lodging.lua:28-30` |
| Dish of the day | One buff a day for the account, from that day's innkeeper. It lasts 1–3 h of play, longer with loyalty. | Finds ×2, elites and rares ×3, cases ×2, leads ×2 more, missing cards ×3 | `.../Curator/Lodging.lua:33-46` |
| Leads | A rumour, free for regulars or bought for 800 rubies, names a missing card for 3 days and triples its find chance. The innkeeper rewards a lead that pays off. | 6 at most; a payoff gives 150 XP and 1,000 rubies | `.../Curator/Tavern.lua:47-56`; `.../Curator/Tavern.lua:74` |
| Bet | Stake 2 duplicates and pick 1 of 7 face-down cards: 1 rarity up, 2 the same, 4 empty. | Win 3 in 7 | `.../Curator/Tavern.lua:59-66` |
| Stacking cap | Rest, dish and lead multiply to 6× at most. | 6 | `.../Curator/Lodging.lua:31` |

### A9. Events, cases and limited editions

| System | What it does | Status | Evidence |
|---|---|---|---|
| Hallow's End (16 Oct – 2 Nov) | 72-card album, a welcome gift of 10 boosters, up to 12 quests a day, a daily trick-or-treat at innkeepers, a bonus booster for every 2 earned, the corrupted finish. Counted in no total, so no achievement goes out of reach. | Ended | `.../Curator/Hallow.lua:5-15`; `.../Curator/README.md:229-242` |
| Discovery tabs | Event quest boards that give cases: the Paladin Collection (29 Oct – 1 Dec, with quests to cast paladin spells) and the Weapon Case Classic (until 2 Jan). | Weapon Case live | `.../Curator/Discovery.lua:33`; `.../Curator/Discovery.lua:3098`; `.../Curator/Quests.lua:130-156` |
| Winter Veil (1 Dec – 2 Jan) | A case edition (limited edition from 2 Jan), quests, gifts and a tree. | **Live today** | `.../Curator/Discovery.lua:679-685`; `.../Curator/Cases.lua:145-155` |
| Collection cases | Rank odds 79.92 / 15.98 / 3.2 / 0.64 / 0.26 %, Rare to Priceless, explicitly CS2's. Drops per edition: 0.05–1 % per XP kill, 0.5–10 % per quest turned in, 1–20 % as a level offer. In December the Winter Veil case also comes 3 per weekly quest, 1 per inn stamp and 1 per dungeon boss. Keys cost 1,500–5,000 rubies. A talent opens 2 a day without a key. | Live | `.../Curator/Cases.lua:80-127`; `.../Curator/Cases.lua:130-168`; `.../Curator/Cases.lua:558-563`; `.../Curator/Talents.lua:182` |
| Hardcup | The album of an outside streamer event, delivered by signed gift code. | Closed | `.../Curator/README.md:250-257` |

### A10. Dormant or removed (do not copy as live)

- Diamonds: off (`.../Curator/Core.lua:19`).
- Golden quests: paused (`.../Curator/Golden.lua:45-48`).
- The PvP album, trophies, duels and front: removed in 1.14.0 (`.../Curator/README.md:357`).
- The collectors' chat channel: removed in 1.15.0 (`.../Curator/Channel.lua:9-16`); an opt-in "lounge" came back in 1.15.7 ([S2]).
- Thunderforged: no longer drops (`.../Curator/Collection.lua:17-19`).
- Twitch drops: withdrawn ([S6] comment 100002397).
- Hallow's End: ended.

### A11. Infrastructure: control and anti-cheat

| System | What it does | Evidence |
|---|---|---|
| Mandatory updates | Each build carries a fingerprint. A newer build whispers the old version's secret to peers it meets, and those copies lock themselves until updated. Every version since 1.8.0 is mandatory. | `.../Curator/Mandatory.lua:5-14`; `.../Curator/README.md:418` |
| Presence | An opt-out roll call to the author over a hidden channel: name, level, class, version and collection numbers. | `.../Curator/Presence.lua:6-21`; `.../Curator/README.md:424` |
| Pass (not a battle pass) | Website-signed proof that a collection belongs to a Battle.net account linked to the app. Since 1.14.3 only the Exchange needs it. | `.../Curator/Pass.lua:6-26` |
| Guard | Snapshots the card and album definitions at load. If another addon changes them, all gains stop until `/reload`. | `.../Curator/Guard.lua:6-23` |
| Save seal and bans | A salted hash of the save; an edited save suspends the collection until it is reset. Bans by account and character name; timed bans arrive by signed feed. | `.../Curator/Core.lua:419-430`; `.../Curator/README.md:426-430` |

## B. Reward reveal and feedback UX

| Moment | Sequence | Device | Evidence |
|---|---|---|---|
| Zone booster | The pack lands in front of the zone's photo. On click it shakes while its light climbs green, blue, purple, gold and crimson up to its best card (runes and darkness for legendary or better), then bursts. 8 cards fly out face down, the best ones glowing; a card lifts under the mouse. | A "tell" builds anticipation without saying which card | `.../Curator/README.md:23` |
| Instance booster | A chained, sealed pack in that place's own atmosphere: embers, snow, spores, the boss's roar, eyes in the dark. It is destroyed in the place's style (burnt, shattered, rotted, blown up, clawed), and the cards fan out like a hand. | Theming per source | `.../Curator/README.md:25` |
| Turning a card | The build-up scales with rarity: a tremble, then a rise, darkness, a rune circle, the camera closing in, a heartbeat. Time slows at the face, then a burst and a rarity banner. A second click speeds it up; Reveal all pauses before the best cards; at the end the album bar fills. | Escalation, skip, best last | `.../Curator/README.md:27` |
| Legendary or mythic entrance | Letterbox bars; the creature's own line typed out as its voice plays; its place's music; the model lit; its signature attack; a boss-name banner. Skippable, replayable, can be turned off. | A cinematic only for rare cards | `.../Curator/README.md:20`; `.../Curator/UI/Cinematic.lua:438-480` |
| Holding a card | A true-perspective card you can drag to spin, with inertia; the creature seen through the card's window. | Tactile inspection | `.../Curator/README.md:29`; `.../Curator/UI/Card.lua:3216-3223` |
| Open all (up to 10) | Packs burst one after another, all cards turn in a wave, then epic and forged cards turn one by one. Level-up and album screens queue after. Since 1.15.1, a button reveals commons and uncommons at once. | Batching, best last | `.../Curator/README.md:31`; `.../Curator/README.md:521`; `.../Curator/README.md:534` |
| Compact mode | The whole reveal plays in a small, movable, framed window while you keep playing. | Respects play | `.../Curator/README.md:33` |
| Level up | Darkness, rays, the emblem slams down (a new rank shatters the old one), the number counts up; the reward can be claimed now or later. | Status beat | `.../Curator/UI/LevelUp.lua:7-11` |
| Album complete | Darkness, gold rays, the place's photo in a gold frame, a gold seal strikes, the finest cards parade, then the reward claim. | Peak moment | `.../Curator/UI/Complete.lua:8-12` |
| Toasts and claims | Loot-style toasts and achievement banners, queued one at a time. Claimed XP flies into the bar and a gold stamp lands on the quest card. | Small dopamine, no overlap | `.../Curator/UI/Toast.lua:9-11`; `.../Curator/README.md:208` |
| Wheel, scratch card | The prize is drawn and granted on the click, then the wheel lands on it. The scratch card has 9 foil boxes scratched with the mouse; its prize is fixed when the booster is kept, and an unscratched ticket survives logout. | Commit, then animate | `.../Curator/UI/Wheel.lua:9-13`; `.../Curator/UI/Scratch.lua:8-13` |
| Display box, contract, appraisal | A 3D box: seals tear, the lid swings, 16 boosters fly to the album and are counted as they land. A contract ceremony (1–4 heartbeats by target rarity). An appraisal whose marks roll; a 10 gets gold rays, a poor grade a thud and dust. | Ritual for big moments | `.../Curator/README.md:104-107`; `.../Curator/README.md:128`; `.../Curator/README.md:314` |
| Guild live | A small panel replays a guildmate's tell and reveal. | Shared excitement | `.../Curator/UI/Live.lua:9-19` |

What makes it work, and the pacing rules:
1. **Commit first, animate second.**
   - A reward is granted the moment it is drawn, so closing a window, a crash or a reload loses nothing and cannot reroll it.
   - Level offers are drawn once and saved.
   - The display opening says a click skips it and nothing is lost.

   [V] (`.../Curator/UI/Wheel.lua:11-13`; `.../Curator/Level.lua:324-328`; `.../Curator/README.md:107`)
2. **Anticipation without spoilers.** The pack only signals its best tier. Face-down glows build hope.
3. **Spend the spectacle on rarity.** Only epic and better get the long build-up; commons batch.
4. **Everything can be skipped.** The best moments can be replayed.
5. **Never interrupt real play.**
   - Since 1.15.3, popups wait out combat, game dialogs and windows, and can be resized or turned off.
   - The fix followed a player who missed an escort-quest prompt behind a popup and uninstalled.

   [V/L] (`.../Curator/UI/Toast.lua:267-273`; [S6] comment 8770595)
6. **Pain points.**
   - Guild alerts could not be fully muted, and a whole guild dropped the addon. [L] ([S6] comment 8650933)
   - Bulk case opening spammed the chat. [L] ([S6] comment 8764606)

## C. Tie-ins to the real game

| Real activity | How Curator detects it | Effect | Evidence |
|---|---|---|---|
| Killing a mob that gives XP | `PARTY_KILL` (attacker and target GUID) is paired within 1.5 s with a `CHAT_MSG_COMBAT_XP_GAIN` line, in either order. Our dump's probe saw `PARTY_KILL`'s two GUIDs arrive both as plain strings and as secret values; when they are secret, the XP line (matched by creature name) is the fallback that keeps credit working [V dump, I]. At max level it falls back to the grey rule, using the unit's level from `UnitTokenFromGUID`, else the card's level. | 2 bar points, a card-find roll, quest counts, rare-kill tracking | `.../Curator/Rewards.lua:48`; `.../Curator/Rewards.lua:1079-1150`; `.../Curator/Rewards.lua:1365-1416`; `.../Curator/Rewards.lua:1876-1883` |
| Grey rule | Highest grey level for player level L: L ≤ 5 → 0; L ≤ 39 → L − 5 − ⌊L/10⌋; L ≤ 59 → L − 1 − ⌊L/5⌋; L = 60 → L − 9. | Grey mobs count for nothing anywhere | `.../Curator/Rewards.lua:1116-1125` |
| Quest objectives | `QUEST_LOG_UPDATE`, then `C_QuestLog` objectives compared by `numFulfilled`. | 4 points per new step | `.../Curator/Rewards.lua:1734-1772` |
| Turning in a quest | `QUEST_TURNED_IN` (id, xp, money), first time per character; `C_QuestLog.IsRepeatableQuest`. | 20 points; rubies from its money | `.../Curator/Rewards.lua:1686-1731` |
| Discovering a place | `UI_INFO_MESSAGE` matched against the zone-explored game errors, or via `GetGameMessageInfo`. | 10 points | `.../Curator/Rewards.lua:1816-1830` |
| Level up | `PLAYER_LEVEL_UP` | 40 points | `.../Curator/Rewards.lua:1917-1924` |
| Which album | `ZONE_CHANGED*` → the album by instance ID, uiMapID (zone and capital), else the localised zone name. | Where points go | `.../Curator/Rewards.lua:72-123`; `.../Curator/Data/Elwynn.lua:5` |
| Bosses, clears | `ENCOUNTER_END` (its success flag can be secret) or `BOSS_KILL`; boss names with localised aliases. | 10 or 30 points, a first-clear booster, weekly caps | `.../Curator/Rewards.lua:1418-1467`; `.../Curator/Rewards.lua:1884-1900` |
| A dungeon too low | Decided by its strongest mobs, unless XP was gained there this visit: the author notes that newer clients scale dungeons to the player. | Never wrongly "too low" | `.../Curator/Rewards.lua:1152-1176` |
| Herbs, ore, skins | `UNIT_SPELLCAST_SUCCEEDED` (player) matched by the localised names of 3 gathering spells. | Quest "gather" count, Explorator talents, golden quests | `.../Curator/Quests.lua:2011-2055` |
| **Fishing** | `LOOT_READY`, then `IsFishingLoot()`, deduplicated within 1 s. | One "gather". Not counted for golden quests. | `.../Curator/Quests.lua:2057-2068`; `.../Curator/Golden.lua:672` |
| Professions | `SKILL_LINES_CHANGED` → `C_SkillInfo.GetSkillLineInfo`; primary professions plus cooking, first aid and fishing (skill 356), by rank gained. | Quest counts and talents; no boosters since 1.2 | `.../Curator/Rewards.lua:43-44`; `.../Curator/Rewards.lua:1775-1814`; `.../Curator/README.md:60` |
| Crafting | `LOOT_ITEM_CREATED_SELF(_MULTIPLE)` | Craftsman points, 50 a day | `.../Curator/Talents.lua:2604` |
| Class spells, weapons | `UNIT_SPELLCAST_SUCCEEDED`, `SPELLS_CHANGED`; `CHAT_MSG_LOOT` and weapon skill-ups. | Event quests ("cast X n times", "loot weapons") | `.../Curator/Discovery.lua:634-645`; `.../Curator/Discovery.lua:3339-3345` |
| Resting, logout location | `PLAYER_UPDATE_RESTING`, `IsResting`, logout time | Rest pool | `.../Curator/Lodging.lua:5-10`; `.../Curator/Lodging.lua:422` |
| Binding a hearthstone | `CONFIRM_BINDER`, `HEARTHSTONE_BOUND` | Home inn | `.../Curator/Tavern.lua:1385-1398` |
| NPC roles | `GOSSIP_SHOW` (innkeepers, leaders); `TRAINER_SHOW` (enchanting, mage, warlock, priest, alchemy and rogue trainers); `BANKFRAME_OPENED` and `PLAYER_INTERACTION_MANAGER_FRAME_SHOW` (bankers); `MERCHANT_SHOW` (vendors); `AUCTION_HOUSE_SHOW`; `MAIL_SHOW` (gift codes in letters). | A Curator panel beside the game window | `.../Curator/UI/Gossip.lua:677-680`; `.../Curator/Restore.lua:1469-1473`; `.../Curator/Expertise.lua:867-879`; `.../Curator/Reseller.lua:1091-1092`; `.../Curator/UI/Market.lua:2189-2191`; `.../Curator/UI/Gift.lua:556-557` |
| Capital leaders | Nameplates (`NAME_PLATE_UNIT_ADDED`), target, map and minimap markers | Golden quest givers | `.../Curator/UI/Golden.lua:1302-1314`; `.../Curator/README.md:224` |
| PvP | `PLAYER_PVP_KILLS_CHANGED`, `CHAT_MSG_COMBAT_HONOR_GAIN`, `PVP_MATCH_COMPLETE` and `C_PvP.IsMatchComplete` | PvP quests | `.../Curator/Quests.lua:2441-2483`; `.../Curator/Pvp.lua:382-391` |
| Server periods | `C_DateAndTime.GetSecondsUntilDailyReset` and `GetSecondsUntilWeeklyReset`, with sanity bounds; the calendar for months; a 60 s ticker. | Quests, caps | `.../Curator/Quests.lua:301-318`; `.../Curator/Quests.lua:2456` |

Design rules worth noting:
- **Only real effort counts.**
  - Grey kills and too-low dungeons give nothing.
  - Instanced repetition is capped (45 and 5 a week), but open-world points are not.
  - A quest counts once per character. [V]
- **The account owns the progress.** Collection, quests and currency are account-wide. Alts bank their gains in a chest until level 10 and open nothing meanwhile (`.../Curator/Reroll.lua:6-23`) [V]. The likely aim is to stop fresh alts being farmed for boosters [I].
- **Late starters are locked out of early zones.** Players who start at level 20–30 cannot earn in the zones they have outgrown (grey mobs) and ask for catch-up. [L] ([S6] comments 8726018, 8761380, 100026228)
- **Fishing is underserved.** A catch is one gather tick, and a player asked for fishing and other profession content. [L] ([S6] comment 8747256)

## D. Technical patterns (evidence about the Forever client)

**Proof standard.** Curator wraps most modern calls in `pcall` with a fallback, so a call site proves the code path, not that the API is live. I paired each claim with our ForeverAPI dump (build 70862) or Blizzard's Forever UI source where possible. For us, all of it stays [L] until it is client-verified.

### D1. Creature models and 3D

- **ModelScene first.** Curator creates a `ModelScene`, then an actor (plain, falling back to `ModelSceneActorTemplate`), and calls `actor:SetModelByCreatureDisplayID(id)` with idle animation 0. Scene settings: near and far clip, `SetAllowOverlappedModels`, field of view 0.45 rad. Display IDs come from the GPL `Data/` rows (NPC, rarity, type, family, levels, display ID, sound kit). [V] (`.../Curator/UI/Card.lua:59-66`; `.../Curator/UI/Card.lua:461-482`; `.../Curator/UI/Card.lua:498-529`; `.../Curator/Data/Elwynn.lua:12-13`)
- **Camera from the bounding box.**
  - `GetActiveBoundingBox` (the current animation) is preferred; `GetMaxBoundingBox` is used only after 0.6 s; boxes are cached per display.
  - Tall creatures are framed from the shins up; wide ones fill at least 50 % of the height.
  - Calibration uses `GetCameraFieldOfView`, and the camera is placed with `SetCameraPosition` plus `SetCameraOrientationByYawPitchRoll`.
  - A card held in the hand orbits the camera, not the model.

  [V] (`.../Curator/UI/Card.lua:108-143`; `.../Curator/UI/Card.lua:158-235`)
- **Lighting and animation probes.** Light tables are built with `CreateVector3D` and `CreateColor`. Hidden tiny `PlayerModel` frames probe `HasAnimation`, because actors cannot tell which animations a creature has. [V] (`.../Curator/UI/Card.lua:92-99`; `.../Curator/UI/Card.lua:566-568`; `.../Curator/UI/Card.lua:667`)
- **Fallback.** Without ModelScene, a `PlayerModel` with `SetDisplayInfo`, `SetPortraitZoom` and `SetCamDistanceScale`. [V] (`.../Curator/UI/Card.lua:918-925`; `.../Curator/UI/Card.lua:1643-1650`)
- **Performance.** Grids show pre-rendered HD portraits: 6,560 BLP files, 1.7 GB, produced by the author's "studio" build. The live 3D model loads only on request ("See in 3D"). Pre-rendering Blizzard models would break our IP rule, so take the pattern (live 3D only for the focused item) and use in-client art. [V] (`.../Curator/UI/Card.lua:1555-1575`; `.../Curator/Data/Portraits.lua:2-4`; `du` of `Media/Portraits`)
- **Perspective for flat art.** `Texture:SetVertexOffset` moves a texture's corners. Faces are cut into cells to get true perspective; a capability probe falls back to flat drawing. Used for the cards, the display box and case pallets. [V] (`.../Curator/UI/Card.lua:3216-3223`; `.../Curator/UI/Box3D.lua:6-19`)
- **Dump check.** `SetModelByCreatureDisplayID`, `GetActiveBoundingBox`, `GetMaxBoundingBox`, `SetCameraOrientationByYawPitchRoll`, `GetCameraFieldOfView`, `SetAllowOverlappedModels` and `SimpleTextureBaseAPI.SetVertexOffset` are all present. [V] (ForeverAPI `api.json`)

### D2. Addon-to-addon communication

- **Prefixes.** `Curator` carries guild summaries, profiles, pulls and album requests: messages of at most 250 bytes, `:` and `,` fields, versioned like `S:1:`. `CuratorW` is a separate prefix for the reliable "wire" used by trades and gifts. [V] (`.../Curator/Comm.lua:4-50`; `.../Curator/Comm.lua:54-58`; `.../Curator/Wire.lua:14-26`)
- **Routes.** GUILD, WHISPER, and Battle.net game data (`C_BattleNet.SendGameData`, else `BNSendGameData`), which reaches friends of the other faction. The dump lists `C_BattleNet.SendGameData` and `C_ChatInfo.SendAddonMessage` as verified. [V] (`.../Curator/Wire.lua:306-345`)
- **Throttle.**
  - A token bucket of 8 messages, refilled one per 1.2 s; the author says the game allows 10, then one a second.
  - It reads the `Enum.SendAddonMessageResult` codes: 0 OK, 3 throttled, 8 channel throttled, 9 error, 11 lockdown, 12 offline.

  [V] (`.../Curator/Wire.lua:35-40`; `.../Curator/Wire.lua:423-440`)
- **Reliability.**
  - Numbered messages stay in the save until acknowledged, in parts of 170 characters (64 parts at most).
  - Retries back off from 4 s to 240 s; an offline receiver is retried after 5 min; messages give up after 7 days.
  - Delivery is in order per receiver and survives reloads.

  [V] (`.../Curator/Wire.lua:5-36`)
- **Forever names.**
  - Characters are "First Surname" with no realm, and `UnitFullName` returns the surname in the realm slot.
  - Curator addresses players as "First-Surname".
  - It detects Forever by an interface number from 16000 to 19999.

  [L, author] (`.../Curator/Comm.lua:159-176`)
- **Chat channels.**
  - The author states that Forever lets addons say nothing on chat channels: no addon message, no chat line, not even a secure macro the addon prepared.
  - The 1.15.7 lounge therefore carries only what players type.
  - Yet `Presence.lua` still sends addon messages on a hidden channel, so whether `SendAddonMessage` over CHANNEL works is **unresolved**.

  [L] (`.../Curator/Channel.lua:9-16`; `.../Curator/Channel.lua:447-456`; `.../Curator/Presence.lua:129`)
- **Battle.net group chat.** The author says addons get a code for these messages, never their words. [L] (`.../Curator/Channel.lua:448-449`)

### D3. SavedVariables at scale

- **Two SavedVariables.** `CuratorDB` holds the collection; `CuratorExport` holds a packed code for the external app. [V] (`.../Curator/Curator.toc:19`)
- **Hidden while the game runs.**
  - On `ADDON_LOADED` the table is deep-copied into a local and the global set to nil, so `/run` cannot reach it.
  - At logout a fresh copy is put back and sealed.
  - A frame registered last re-seals it, in case another handler changed it.

  [V] (`.../Curator/Core.lua:3-5`; `.../Curator/Core.lua:848-871`; `.../Curator/Core.lua:877-950`)
- **Tamper seal.**
  - A salted hash over a byte-sorted flattening of the save, with settings left out.
  - A mismatch suspends the collection.
  - False positives hurt: a crash rollback produced "save edited outside the game".

  [V/L] (`.../Curator/Core.lua:419-430`; [S6] comment 8647798)
- **Float precision.** Forever writes non-integers to 16 significant digits, so a value read back can differ. Curator rounds sealed floats to 12 digits. [L author, V code] (`.../Curator/Core.lua:453-460`; `.../Curator/README.md:562`)
- **Crash loss and saving.**
  - SavedVariables reach the disk only on a reload or logout.
  - Curator reminds the player to save after 45 min, or after a great pull.
  - The author says `ReloadUI` is blocked for addons, so a `SecureActionButtonTemplate` with the macro text `/reload` is laid under the cursor instead.

  [L] (`.../Curator/UI/Save.lua:9-15`; `.../Curator/UI/Save.lua:340-345`; `.../Curator/UI/Save.lua:414-419`)
- **Size control.**
  - Logs are capped: wire 250, ledger 30, contracts 20, trades 100, market 60, finest pulls 30.
  - Copy records use 1–2-letter keys and whole numbers only; wear is a seed plus a hidden condition; card counts are the truth and copies follow them.
  - The export packs LEB128 varints, delta-encoded NPC IDs, base64 and an Adler-32 checksum.

  [V] (`.../Curator/Wire.lua:36`; `.../Curator/Rubies.lua:100`; `.../Curator/Contract.lua:23`; `.../Curator/Trade.lua:81`; `.../Curator/Market.lua:50`; `.../Curator/README.md:157`; `.../Curator/Copies.lua:16-34`; `.../Curator/Export.lua:5-23`)
- **Defence against other addons.**
  - Guard snapshots the card data at load.
  - The draws capture `math.random` when their file loads, so a later replacement cannot change the odds.

  [V] (`.../Curator/Guard.lua:6-23`; `.../Curator/Cases.lua:5-7`)

### D4. Minimap, compartment and options

- **Minimap button.** Hand-made, with no LibDBIcon. Its angle is saved in degrees from `atan2`, it respects `GetMinimapShape`, and a badge counts rewards to claim. [V] (`.../Curator/UI/Minimap.lua:34-42`; `.../Curator/UI/Minimap.lua:49-95`)
- **Addon compartment.** The TOC line `AddonCompartmentFunc` points to the global `Curator_OnAddonCompartmentClick`. Forever's UI source has `AddonCompartmentFrame`. [V] (`.../Curator/Curator.toc:21`; `.../Curator/Core.lua:1888`; ui-source `Blizzard_Minimap/Mainline/Minimap.lua:462`)
- **Options panel.** `Settings.RegisterCanvasLayoutCategory` with `RegisterAddOnCategory`, falling back to `InterfaceOptions_AddCategory`; opened with `Settings.OpenToCategory`. Both functions are in the Forever UI source. [V] (`.../Curator/UI/Options.lua:806-834`; ui-source `Blizzard_Settings_Shared/Blizzard_Settings.lua:134-162`)

### D5. Secret values and taint

- **Checked everywhere.** Payloads and return values pass an `issecretvalue` check before use: GUIDs, names, encounter success, money, spell IDs, reset timers. [V] (`.../Curator/Rewards.lua:55-66`; `.../Curator/Rewards.lua:1886`; `.../Curator/Quests.lua:306-318`)
- **Seen in a real client.**
  - A player reported a taint error, a boolean test on a secret value, at `UI/Save.lua:86` on 2026-11-27.
  - Gamepad mode broke the right-click menu entries ("Blizzard Only Action"); 1.15.8 fixed it.

  [L] ([S6] comments 100020503, 100017120; [S2])

### D6. Surprises for our assumptions

| Fact | Evidence | Tier | Why it matters to us |
|---|---|---|---|
| Addons cannot call `ReloadUI`; use a secure `/reload` macro button. | `.../Curator/UI/Save.lua:340-345`; `.../Curator/UI/Save.lua:414-419` (dump: present, "undocumented") | [L] | Any "save now" button |
| Names are "First Surname"; whisper "First-Surname"; no realm. | `.../Curator/Comm.lua:159-176` | [L] | Comms, guild features, any player key |
| Addons cannot post on chat channels. | `.../Curator/Channel.lua:9-16` | [L] | Use GUILD, WHISPER, BN only |
| `PARTY_KILL` exists, but its two GUIDs are sometimes secret (the dump's probe saw `S,S` and `s,s`). Curator pairs it with the XP chat line and checks every value. | `.../Curator/Rewards.lua:1857-1883`; dump `events.md:3`, `events.md:1233` | [V] dump and call site; not client-verified by us | Kill-based unlocks need a fallback |
| `UNIT_SPELLCAST_SUCCEEDED` sometimes delivers its cast GUID and spell ID as secrets (dump saw `s,S,S,s`); Curator then ignores the cast. | dump `events.md:1914`; `.../Curator/Quests.lua:2037-2040` | [V] dump | Don't detect fishing from casts alone; confirm from loot |
| `IsFishingLoot()` (in the dump, "undocumented") is what Curator calls on `LOOT_READY` to spot catches. `C_SkillInfo.GetSkillLineInfo` (dump: verified) reads fishing, skill 356. | `.../Curator/Quests.lua:2057-2068`; `.../Curator/Rewards.lua:1775-1814` | Present in dump and used by Curator; not client-verified by us | Our core input |
| SavedVariables floats are written to 16 significant digits. | `.../Curator/Core.lua:453-460` | [L] | Round before hashing or comparing |
| Dungeons scale to the player's level ("newer clients"). | `.../Curator/Rewards.lua:1152-1154` | [L/I] | Level-gated rewards |
| A 2.8 GB addon folder loads, but installing while WoW runs can crash it, and 0.9 GB updates anger players. | `du`; [S5]; [S6] comments 8740162, 100030791 | [V/L] | Keep the addon small; in-client art |
| The in-game Feast of Winter Veil runs from 15 Dec. | `.../Curator/Discovery.lua:681-685` | [L] | Seasonal fish timing |

## E. Adopt / Adapt / Avoid for Azeroth Aquarium

| Curator system | Aquarium mapping | Verdict | Notes and flags |
|---|---|---|---|
| Booster bar | A "catch log" bar: each real catch, fishing skill-up, pool fished and quest near water fills it; when full, a bait or tackle bundle themed to the zone's waters. | **Adopt** | Fish have no grey level, so dampen spam of the same pool instead [I]. Show what fills the bar in its tooltip (`.../Curator/README.md:64`). |
| Album by zone, one mythic per album | A fish journal by zone and water body, each with one "legend" fish. | **Adopt** | Fish lists must trace to Forever loot data (no invented IDs). |
| Album completion reward | A completed zone journal gives a tank expansion or decor piece, a big currency payout and golden bait. | **Adopt** | Curator raised this reward after a player said a complete album must be worth the chase (`.../Curator/Rubies.lua:47-51`). |
| Pick 1 of 3, drawn once | Each tank level offers 3 visible choices (decor, egg, upgrade), fixed in the save when drawn. | **Adopt** | Agency without rerolling by reload |
| Ranks every 5 levels | Angler or aquarist ranks with tank-frame trims. | **Adapt** | Use our own names |
| Talents | Trees such as Angler (catch-driven) and Keeper (care, breeding), used together. | **Adapt** | No Gambler-style tree. Never wipe trees after launch ([S6] comments 8757588, 8759678). |
| Achievements and titles | Points to titles; prestige titles for zone mastery. | **Adopt** | No missable one-time feats: "a legendary in your first 10 boosters" caused regret ([S6] comment 8668431). |
| Quest boards | Daily, weekly and monthly "angler's orders", account-wide, timed to the server reset; expired completions still pay; a free daily reroll. | **Adopt** | Far smaller counts than Curator's 700 kills a week; this is a side activity. |
| Titanforged pattern and mage certificate | A golden or shimmer variant on individual fish, with a pattern number (e.g. 27³) revealed by a fishing trainer. | **Adapt** | Collectible identity without a second rarity ladder |
| Wear, appraisal | Each catch rolls hidden size, weight and condition; an NPC appraisal reveals a grade; the tank shows it. | **Adapt** | Combine with The Fishing Log's weight rolls (`competitor-addons.md` §4). |
| Restoration (real-time job) | Tank-care jobs (water treatment, nursing a sick fish) that run offline with visible timers. | **Adapt** | Never let a job make things worse (no "stains") |
| Contracts with the collection clause | Release 10 duplicates to get one fish of the next tier that the zone journal is missing. | **Adopt** | This is our bad-luck protection |
| No pity, private luck page | Show luck against expectation, plus a **visible pity counter for the top tier**. | **Adapt** | Players asked for pity on cases ([S6] comment 8781383) [I] |
| Inns: stamps, passport, rest, dish, leads | A "rested tank": logging out in an inn or city banks bonus rare-catch rolls. An innkeeper "catch of the day" buff, a daily stamp, a passport of fishing spots, and rumours pointing to a missing fish for 3 days. | **Adopt** | The strongest real-world tie for us. Note the reported offline-rest bug ([S6] comment 8752191). |
| NPC service hooks | Fishing trainers appraise, cooking trainers sell feed recipes, innkeepers give rest and rumours, bankers hold displays, vendors sell supplies. | **Adopt** | Panels beside the game window, never over it |
| Showcase, guild live, chat link | 3 showcase fish in the tooltip; opt-in "big catch" guild toasts; links that carry weight and grade. | **Adopt** | Strict opt-in, mute and move ([S6] comment 8650933). Batch announcements. |
| Commit-first reveals and the popup queue | Grant first, then animate; queue popups until combat and dialogs end; compact mode. | **Adopt** | `.../Curator/UI/Toast.lua:267-273` |
| Limited editions outside totals | Seasonal fish never count toward completion. | **Adopt** | `.../Curator/Hallow.lua:12-15` |
| Displays and protective case | Sealed aquarium kits you may keep sealed as a collectible. | **Adapt** (low) | |
| Account-bound alts with a chest | The tank is account-wide; alts' catches count at once. | **Adapt** | Curator's penalty drew complaints and was removed in 1.15.0 (`.../Curator/Reroll.lua:38-43`). |
| One soft currency with a published target | Pearls or coins from play only, with a stated weekly purchasing target. | **Adapt** | Never retune by 10× or reformat after launch ([S6] comments 8761184, 8760680). |
| Collection cases with keys, CS2 odds | none | **Avoid** | A loot box in all but money: "This isn't CSGO." ([S6] comment 8692626) |
| Gambler tree (All In at 45 %, Martingale, Side Bet, Double or Nothing) | none | **Avoid** | Gambling loops; predatory in tone even without money |
| Twitch drops, streamer-only cards | none | **Avoid** | Withdrawn after a report: "tying rewards … to my Twitch channel was a mistake" ([S6] comment 100002397) |
| Diamonds, a second currency | none | **Avoid** | Curator switched its own off the same day (`.../Curator/Core.lua:15-19`) |
| XP potions | none | **Avoid** | Speeding up with currency; inflation |
| Trades, Exchange, website judging | none in v1 | **Avoid** (v1) | Needs anti-dupe holds and an external app; players called the Battle.net link "sus" ([S6] comment 8764293) |
| Mandatory-update kill switch, presence telemetry | none | **Avoid** | Intrusive ([S6] comment 8644566); ties into the external app |
| Punitive tamper seal | A version and checksum to detect corruption, never a lockout | **Avoid** | False positive after a crash ([S6] comment 8647798) |
| Huge media in the addon folder | In-client art by fileID (AGENTS.md) | **Avoid** | Updates of 0.9–2 GB several times a week ([S6] comment 100030791) |
| Grey-level gating | Low-level fish stay catchable at any level; reduced XP at most | **Avoid** | Late starters ([S6] comment 8726018) |
| Event chains that end early or remove earned items | none | **Avoid** | Paladin cases removed with 10 days left ([S6] comment 8760687) |

**Flags.**
- **Grindy:** monthly boards of 2,500 kills and 800 gathers; about a year to level 100; real-time restoration. (`.../Curator/Quests.lua:60-66`; `.../Curator/README.md:167`)
- **Predatory:** cases with keys, the Gambler tree, Mystery Box, Coin Flip. (§A9; `.../Curator/Talents.lua:163-187`)
- **FOMO:**
  - golden quests lost at the reset with all progress;
  - limited case editions;
  - event-only cards;
  - missable feats.
  (`.../Curator/Golden.lua:13-16`; `.../Curator/Cases.lua:145-168`)
- **Won't fit a fishing aquarium:**
  - PvP trophies;
  - sealed instance packs;
  - weapon cases;
  - paladin-spell quests;
  - warlock seals;
  - the card-slab metaphor, which is better recast as fish size records.

## Sources

1. Curator 1.15.8, installed copy, read only: `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/Curator/`. Files cited: `Curator.toc`, `LICENSE.txt`, `README.md`, `Core.lua`, `Collection.lua`, `Rewards.lua`, `Quests.lua`, `Level.lua`, `Talents.lua`, `Golden.lua`, `Rubies.lua`, `Diamonds.lua`, `Reroll.lua`, `Luck.lua`, `Rates.lua`, `Wear.lua`, `Expertise.lua`, `Restore.lua`, `Seal.lua`, `Mages.lua`, `Patterns.lua`, `Copies.lua`, `Contract.lua`, `Cases.lua`, `Displays.lua`, `Reseller.lua`, `Trade.lua`, `Market.lua`, `Gifts.lua`, `Hallow.lua`, `Discovery.lua`, `Inns.lua`, `Tavern.lua`, `Lodging.lua`, `Comm.lua`, `Wire.lua`, `Channel.lua`, `Presence.lua`, `Mandatory.lua`, `Pass.lua`, `Guard.lua`, `Export.lua`, `Pvp.lua`, `Data/Elwynn.lua`, `Data/Portraits.lua`, and `UI/` files `Card.lua`, `Box3D.lua`, `Cinematic.lua`, `Save.lua`, `Toast.lua`, `Live.lua`, `Wheel.lua`, `Scratch.lua`, `LevelUp.lua`, `Complete.lua`, `Options.lua`, `Minimap.lua`, `Golden.lua`, `Gossip.lua`, `Gift.lua`, `Market.lua`. Folder sizes from `du`: `Media` 2.8 GB, `Media/Portraits` 6,560 files, 1.7 GB.
2. [S1] Curator website, home page: https://www.curator-wow.com/ (fetched 2026-12-01). It claims 77 albums and 7,926 cards, says Curator is free with "no boosters to buy", and links a Windows app, Ko-fi and Twitch.
3. [S2] Curator patch notes: https://www.curator-wow.com/patch-notes (fetched 2026-12-01). Latest is 1.15.8 of 29 Nov 2026; 1.15.4 and 1.15.5 are titled "A bad decision, sorry".
4. [S3] Curator leaderboard: https://www.curator-wow.com/leaderboard (fetched 2026-12-01). 10,720 collectors ranked; top level 57, median 20.
5. [S4] CurseForge project page: https://www.curseforge.com/wow/addons/curator (project 1738264, author "hudson_tv", fetched 2026-12-01). 183,061 downloads, updated 28 Nov 2026, "no purchases and no ads", 254 comments.
6. [S5] CurseForge files API: https://www.curseforge.com/api/v1/mods/1738264/files?pageIndex=0&pageSize=20&sort=dateCreated&sortDescending=true (JSON). `Curator-1.15.8.zip`, 944,139,450 bytes, 22,279 downloads, created 2026-11-28.
7. [S6] CurseForge comments API: https://www.curseforge.com/api/v1/mods/1738264/comments?page=N for N = 0–12 (JSON; 255 unique comments, 2026-10-14 to 2026-11-30). Raw copies are in `/home/corey/.cache/azeroth-aquarium-scratch/curator/web/`; comments are cited by ID.
8. ForeverAPI dump (build 70862): `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/docs/api.json` and `events.md`.
9. Blizzard Forever UI source: `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/` (`Blizzard_Settings_Shared/Blizzard_Settings.lua`, `Blizzard_Minimap/Mainline/Minimap.lua`).
10. Sibling study: `/home/corey/projects/azeroth-aquarium/docs/research/competitor-addons.md`.
