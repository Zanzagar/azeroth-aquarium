# The Fishing Log addon: systems study

Date: 2026-12-01 · Status: research

**How to read this.**
- `TFL/` stands for `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-fishinglog116/x/TheFishingLog`: v1.1.6, CurseForge project 1702832, file 9887233. I read it and executed nothing.
- `OC/` stands for `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-onecast127/x/OneCast`: OneCast 1.2.7, used only as a cross-check.
- **Tags.** **V** means verified in code or data. **L** means LEAD: the author's comments on how the game behaves, release notes and web pages. **I** means INFERRED: my own reasoning or arithmetic. "Beta" marks a claim made before the 4 November 2026 launch.
- **Licence.** TFL is All Rights Reserved, except `Rework/`, which is MIT (Godfall; `TFL/LICENSE-UIRework.txt:1-7`). This page describes mechanics in my own words and copies no code, long text or media.
- **Sibling studies:** `competitor-addons.md` (TFL row in §4), `curator-addon.md`, `forever-fishing.md` and `forever-api.md`.

## Summary

- **What it is.** TFL is a fishing meta-game with no tank: 47 species cards, a rolled weight for every catch, records for each water, bounties on three cadences, 20 angler ranks, monthly seasons, live matches and scheduled events. It has 99.2K downloads (about 22.7K for v1.1.6) and shipped 31 files between 3 Oct and 29 Nov, 7 of them in 8 days (22–29 Nov). The uploader is "boomflex"; the TOC credits "Jake". Players praise the cards and the "King of the Spot" rivalry. The complaints on 1.1.6 are channel join errors (INVALID_NAME) and spam of the server error "You are doing that too fast", which the developer says 1.1.7 fixes. [V/L] (`TFL/News.lua:33-107`; `TFL/TheFishingLog.toc:5`; [S3][S4][S6]; A17)
- **Weight model.** Each catch rolls a weight between the fish's floor and its max, with the roll skewed hard toward the floor (exponent 2.2). Fishing skill at 150 / 225 / 300 / 350 raises the floor by 17 / 28 / 39 / 44.5 % of the range. Night or day fish caught at their time get ×1.15, and a frenzy gives ×1.2. A specimen is a 1 % roll in the fish's native water (2 % in a frenzy) at 1.3–2× the max weight. Skill raises the floor but never the ceiling, so a beginner can still tie a record. [V] (A2)
- **Grades.** The skew is undone to give a percentile, which maps to six grades from "tiddler" to "monster". By my arithmetic, effective skill of 150 or more (lures, gear and food count) removes the bottom two grades entirely, and skill 350 raises the chance of a monster from 2 % to about 3.6 %. [V/I] (A2)
- **Cards.** A card is earned by first catching that fish, never dropped at random. Its "edition" is your best grade so far, and a specimen card gets a moving holographic sheen. Trophies are a sub-category. Forever's new fish, Whimsyfin, has no card. [V] (A3)
- **Spots and records.** A water is keyed by its area ID, then by a hash of its name, then by snapping to a known spot within 50 yd, then by a 10×10 grid cell. Each water keeps an all-time and a season record for every species, and the angler with the heaviest catch there is "King of the Spot". With no server, a forged record can't be prevented, only struck out by a later release. [V/L] (A4)
- **Bounties pay XP only.** Daily, weekly and 28-day monthly contests are computed from server time. Podiums pay 150 / 100 / 50, 750 / 500 / 250 and 2,000 / 1,250 / 750 rank XP. TFL has no currency and no sinks. [V] (A5)
- **Ranks are a title and nothing more.** There are 20 ranks, from Fry at 0 XP to Legend of the Deep at 620,000, each step 1.3–2× the last, and none of them unlocks anything. At the pace the author gives for the beta ladder, reaching the top would take roughly 930 hours. [V/I] (A6)
- **The feeding frenzy is TFL's own invention.** A clock, offset by a hash of each location's ID, gives each of 99 curated casting spots 25 minutes of every 2 hours. The wiki, Icy Veins, Warcraft Tavern, wow.gg and Blizzard's hotfix thread have no such mechanic; "frenzy" appears in Forever only in food names. [V/L] (A11, C)
- **TFLAnglers carries no addon messages.** TFL marks addon sends over custom channels as unsupported on Forever, so it uses the channel only for its member list, which it reads through the Chat Channels UI to find anglers to whisper. Data travels by guild, party or raid, and whisper, and each angler passes on the names it has heard from. This corrects `competitor-addons.md` §4 and §8. [V/L] (D)
- **Catch detection.** TFL watches three paths: `LOOT_READY`, `LOOT_OPENED` and `CHAT_MSG_LOOT`, reconciled by quantity. A cast window comes from the channel-start event for spell 7620. Opening a trade, mail, quest, bank or auction window mid-cast invalidates the cast; a vendor already open when you cast is tolerated. A trace of the last 60 decisions is kept in saved data. [V] (D)
- **The catch moment.** A line rises from the water like combat text, the session board slides the catch in, and a queue of banners carries specimens, new cards, Kings and rank-ups. Losing a record triggers an alert, and a recap at login lists what you lost while away. [V] (B)
- **Forever facts.** TFL knows new-zone map IDs, including Darkspear Islands (2524) and a second Zephras Isle map (2665). It also knows Riverglades, Zephras Isle and Hyjal subzones, a "School of Whimsyfin" pool, food item IDs, and that a Luremaster double catch arrives as a stack in one slot. A cross-check in OneCast adds the Rack and Hut buff IDs and an 84-catch sample of Rare Fishing loot. [V/L] (C)
- **Client surprises.** Realm APIs return "" after the 1.60.1 hotfix, and one guild can sit on several hidden realms. `ListChannelByName` stopped answering. The server refuses custom hyperlinks in chat. Reading a hidden tooltip fails, while `C_TooltipInfo` works. Catch tracking needs the player's own channel-start spellID to be readable, which conflicts with the probe in `forever-api.md`. [L/I] (D)
- **The ten ideas to take** are in §E: weight grades, a skill floor, editions earned by catching, specimen variants, a personal trophy wall, deterministic bounties, a recap at login, plain-text share tokens, a goal tracker, and finds as decor.
- **Avoid** realm-wide social built on channel workarounds, a 620k-XP title ladder, releasing daily while cutting off versions more than two releases old, frenzy countdowns, and shared leaderboards built on unverifiable `math.random` weights.

## A. System inventory

### A1. One catch, everything it feeds

| Consumer, in listener order | Effect | Evidence |
|---|---|---|
| Catch | Rolls weight, specimen and junk; stamps spot, zone, frenzy, night and server time; prints the catch line; one `TFL_CATCH` per fish | `TFL/Catch.lua:1-13, 491-546` [V] |
| Profile | Journal count and best; zone bitmask and per-zone best; logs zones with no data; XP; personal best; spot record; bounty | `TFL/Profile.lua:204-268` [V] |
| Session, Match | Solo log (an idle gap counts at most 120 s); live match scoring | `TFL/Session.lua:1-2, 67`; `TFL/Match.lua:605-638` [V] |
| Cards, Float, Frenzy discovery, Pool atlas, Finds | New card toast or upgrade line; the floating text; casting evidence at unnamed waters; pool sightings; trunks and bottles | `TFL/Cards.lua:1076-1127`; `TFL/Float.lua:151-168`; `TFL/FrenzyLocations.lua:283-314`; `TFL/PoolAtlas.lua:245-252`; `TFL/FishingFinds.lua:7-19` [V] |

### A2. Fish data, weight, grade, specimen

- **Roster.** `MF.FISH` holds 47 species: 24 cooking or alchemy fish, 6 quest fish, 5 Extravaganza fish, 6 Bloated fish and 6 others, each with a weight range and a list of "native" zones. A comment calls this "best-guess vanilla data". [V] (`TFL/Fish.lua:4-5, 23-85`)
- **Trophies and junk.**
  - 34 trophies are listed with the weight from their name, and other "N Pound" names are parsed. [V] (`TFL/Fish.lua:243-250, 396-402`)
  - About 620 non-fish IDs are said to come from "Forever's own fishing loot table". The highest is 209027, so no Forever-new ID (≥ 240000) is in the list. [V/L] (`TFL/Fish.lua:88-150`)
  - An unknown item weighs 0.5–4 lb, and is capped at 100 lb for validation. [V] (`TFL/Fish.lua:274-276`)
- **Roll.**
  - Grey items or listed junk weigh 0.
  - A trophy weighs its name's pounds plus a flat 0–0.99.
  - Otherwise, the multiplier is ×1.2 in a frenzy, times ×1.15 when a night or day fish is caught at its time.
  - A specimen happens if the zone is native and a roll under 0.01 succeeds (doubled in a frenzy). It weighs a flat roll between `specMin` and `specMax` (default 1.3× and 2× the max), times the multiplier.
  - Otherwise: floor = min + (max − min) × lift, and weight = (floor + (max − floor) × r^2.2) × multiplier, rounded to 0.01.

  [V] (`TFL/Fish.lua:567-602`, constants `:275-282`)
- **Validation ceiling:** specimen max × 1.2 × 1.15 (plus 0.01), or the trophy's pounds + 1. Every receiver checks shared weights against this. [V] (`TFL/Fish.lua:404-412`)
- **Native waters.**
  - A fish with no zone list is native anywhere.
  - A zone that no fish lists (Forever's new zones) counts as native for every fish, until data exists.
  - City-water guidance came from another addon, GuildedVellum's FishFry Forever reference.

  [V] (`TFL/Fish.lua:284-323, 380-387`)
- **Skill floor ("lift").** Effective skill (base, plus lure, gear and food) of 150, 225, 300 and 350 lifts the floor by 0.17, 0.28, 0.39 and 0.445 of the range, as steps rather than a slope. Lift is zero during a match. [V] (`TFL/Fish.lua:509-554`)
- **Night** is server hour ≥ 20 or < 6. [V] (`TFL/Conditions.lua:50-53`)
- **Grades.** Percentile p = ((w − min)/(max − min))^(1/2.2): ≤ .15 tiddler, ≤ .40 small, ≤ .70 fair, ≤ .90 good, ≤ .98 cracker, otherwise monster. A trophy's percentile is its fraction ÷ 0.99. A card shows the weight needed for the next grade. [V] (`TFL/Fish.lua:414-500`)
- **What this does in practice.** Lift 0.17 sets the lowest percentile at 0.45, so every catch at effective skill 150 or more grades "fair" or better. The share of monsters is 2.0 % at lift 0 and about 3.6 % at lift 0.445. One catch in 100 in native water is a specimen, which comes to roughly one an hour at the beta's pace (A6). [I]

### A3. Cards (album of 47)

- **Earning.** A card unlocks on your first catch of that species. The author rejected random drops (the Russian Fishing 4 model) because, with no trading, 46 of 47 cards would stay blank for months. Nothing on a card is stored; every figure is read from your log when you open it. [V/L] (`TFL/Cards.lua:1-18`)
- **What a card holds.**
  - Item icon as art, name, edition and colour, and pips showing how far up the grades you are.
  - Count, best weight, specimen weight, number of waters, best water, and the first catch with where and when.
  - The realm's best and who holds it, with a bar toward it.
  - Lore only where the fish has real lore.

  [V/L] (`TFL/Cards.lua:35-41, 131-190`; `TFL/News.lua:136-137`)
- **Editions.**
  - The edition is your best grade name, or "specimen", which earns the moving holo sheen (0.85 s sweep, 2.9 s rest).
  - Trophies form a category inside the album. They can never be specimens.
  - The album counts only `MF.FISH`, as "Album – N of 47".
  - Whimsyfin (251524) is not in `MF.FISH`.

  [V] (`TFL/Cards.lua:145-172, 213-227, 326-372`; `TFL/Fish.lua:25-85`)
- **Announcements.**
  - A new card gets a toast, which waits 7 s if a specimen toast is showing.
  - An edition upgrade is one chat line. It happens at most five times in a species' life.

  [V] (`TFL/Cards.lua:1057-1127`)
- **Finds.** 15 trunks, crates and bottles form a separate "Fishing finds" checklist. They have no weight. [V] (`TFL/FishingFinds.lua:1-6, 20-37`)

### A4. Spots and records

**What a spot is.**
- **Keys, in order.**
  1. `a<areaID>`: the subzone name looked up against area IDs 1–15000, which are scanned at load. Because area IDs are global, a lake on the border of two maps is one spot.
  2. `n<map>:<hash>`: a named water with no area ID.
  3. `z<hash>`: a place with no map at all, such as a dungeon; "Excavation Site" is the author's example.
  4. A known spot within 50 yd that has the same name.
  5. `<map>@x,y`: one cell of a 10×10 grid.

  [V] (`TFL/Spots.lua:1-7, 135-153, 480-535, 559-572, 679-715`)
- **Folding.** Translated subzones and new-zone subzones fold into English names through an alias table. Duplicate grid or nameless keys fold at every login, and the heavier record survives. [V] (`TFL/Spots.lua:234-364, 617-640, 820-838`)

**Records.**
- **Book.** For each water, the book keeps the all-time and the season record of every species. A tie goes to the earlier catch. The "King" is whoever holds the heaviest record at that water. [V] (`TFL/Records.lua:1-20, 150-221`)
- **XP.** A new all-time record gives +40 XP and a season record +15. [V] (`TFL/Records.lua:20, 351-360`)
- **Validation:**
  - the weight is within the ceiling;
  - the catch is no more than 300 s in the future and not before the launch wipe;
  - the item is not junk or struck;
  - the holder's version still counts (A16).

  [V] (`TFL/Records.lua:165-208`)
- **Holding catches back.** A catch waits until the zone's records have synced, or until 8 s pass with no answer. [V] (`TFL/Records.lua:17-21, 304-324`)
- **Forgery.** The author concedes a tampered client can write a record nobody caught. A record can only be struck out later, by catch key (fish, weight, second), in a list that "ships empty". [L/V] (`TFL/Records.lua:83-137`)
- **The record book.** Once a session, each angler hands over up to 80 entries. These mix their own records (60 % share) with the King of every spot, interleaving the heaviest and the freshest. A receiver can top it up with 30 entries, twice per session, with a 15-minute cooldown. [V] (`TFL/Records.lua:580-700`)
- **Losses and rivalry.**
  - Losing a record you hold sounds a raid warning wherever you are.
  - Losses found during a sync are collected into one window.
  - Other anglers' records are announced only on your map, and only if under 10 minutes old.

  [V] (`TFL/Records.lua:363-460`)

### A5. Bounties

- **Derivation.** Bounties are worked out from server time, so no message is needed to agree on them. [V] (`TFL/Conditions.lua:1-3, 351-358, 402-423`)
  - The daily and weekly periods are `floor(time/span)`, which makes the week start on Thursday 00:00 UTC.
  - The "month" is a fixed 28 days.

  [V/I] (`TFL/Conditions.lua:143-146`; `TFL/BountyRewards.lua:4`)
- **Three cadences, deliberately different in kind:**
  - Daily: heaviest X in zone Y. It is drawn per faction from 27 zones where people were seen to fish; cities borrow the surrounding zone's fish.
  - Weekly: heaviest X anywhere.
  - Monthly: most X caught anywhere.

  The author found an earlier version drew a zone nobody was in on 58 % of days. [V/L] (`TFL/Conditions.lua:77-141`)
- **Formats**, drawn by hash:
  - Daily: heaviest, or a three-fish haul.
  - Weekly: heaviest, specimens, combined weight, species collection, zone challenge, or a three-fish haul.
  - Monthly: count, specimens, species, or specimen collection.

  Bloated fish count toward the collections from 10 Dec 2026. Quest, contest, Bloated and "shut" fish are never targets. [V] (`TFL/BountyFormats.lua:18-34, 48-57, 62-68, 199-215`; `TFL/Fish.lua:222-241`)
- **Stability.** A bounty never moves mid-period. The roster is a frozen list, rule changes take effect by dated "era", and each client writes down its first draw. [V] (`TFL/Conditions.lua:153-261, 360-397`)
- **Rewards.**
  - The first daily bounty fish you catch gives +30 XP.
  - Podiums pay day 150 / 100 / 50, week 750 / 500 / 250 and month 2,000 / 1,250 / 750 XP.
  - Results settle locally only after 120 s of sync and 30 s with no board change, and each claim is saved before it pays.
  - The only reward currency is XP.

  [V] (`TFL/Conditions.lua:15, 659-686`; `TFL/BountyRewards.lua:1-7, 26-94`)
- **UI.** `/tfl bounty` shows each bounty, its reset timer and the top three. The board and the Here page show your entry against the lead. [V] (`TFL/Conditions.lua:814-832`; `TFL/Rework/HerePage.lua:1-9`)

### A6. Angler ranks and XP

- **Ladder.** There are 20 titles at these XP totals:
  - Fry 0, Minnow 100, Guppy 300, Bait Thief 700, Shore Angler 1,400
  - Angler 2,600, Keen Angler 4,500, Seasoned Angler 7,500, Old Hand 12,000, Master Angler 19,000
  - Trophy Hunter 29,000, Deep Water Angler 44,000, Netmaster 65,000, Tidemaster 94,000, Leviathan Hunter 133,000
  - Abyssal Angler 185,000, Stormfisher 255,000, Fathomless 345,000, Myth of the Deep 465,000, Legend of the Deep 620,000

  It replaced a beta ladder of 6 ranks that topped out at 20,000, which the author says was "about thirty hours of fishing". [V/L] (`TFL/Profile.lua:9-66`)
- **XP sources:**
  - a catch gives 5, +1 per 2 lb up to +20; junk gives 1;
  - a new species +25; a specimen +100;
  - a record +40, or a season record +15;
  - the first daily bounty fish +30;
  - a match: played +20, won +100, team win +50;
  - bounty podiums (A5).

  Higher or Lower and goals give none. [V] (`TFL/Profile.lua:68-69, 204-266`; `TFL/Match.lua:12, 1026-1035`; `TFL/HigherLower.lua:18-20`; `TFL/Goals.lua:1-2`)
- **What a rank does.** It is only displayed: in tooltips, on the permit, on the XP board and in the journal header. Nothing is gated by it. A rank-up gets a toast. [V/I] (`TFL/Tooltip.lua:99`; `TFL/Permit.lua:506`; `TFL/HallOfFame.lua:167`; `TFL/Profile.lua:117-134`)
- **Time to rank.** 20,000 XP in about 30 hours is about 670 XP an hour. At that pace, Master Angler takes about 28 hours, Trophy Hunter 43 and Legend of the Deep about 930. [I]

### A7. Seasons and the Fishing Permit

- **Season.** A season is a UTC calendar month. Each water keeps its season records next to the all-time ones, and keeps the season just ended through the following month. Season XP accumulates. November 2026 was named "The Pre-Season". [V] (`TFL/Season.lua:1-59`; `TFL/Records.lua:62-71`)
- **Season end.** A "SEASON OVER" toast reports your XP, records and Kings, and the result goes to your history. Nothing is awarded and nothing else resets. [V] (`TFL/Season.lua:138-159`; `TFL/HallOfFame.lua:32-37`)
- **The permit is a profile card, not a rule.** It shows rank, XP, skill and bonus, catches, species, specimens, heaviest fish, guild, and your fishing outfit with each piece's bonus. You can link it in chat as a plain-text token, which only its owner can post, or open someone's with right-click → View Fishing Permit, which sends a whisper request that can be refused. [V] (`TFL/Permit.lua:1-14, 62-121, 174-185, 608-621`)

### A8. Live matches and scheduled events

- **Hosting.** `/tfl host [minutes|sprint] [mode] [team] [hcp] [in N] [fish]` starts a match: 15 minutes by default, 5 for a sprint, from 1 to 120 minutes. A 30 s lobby can be stretched to 60 minutes with "in N". The match water is the host's spot, or anywhere within 0.12 map units of it. [V] (`TFL/Match.lua:7-22, 433-482, 598-603`)
- **Modes:**
  - heaviest total bag;
  - biggest single fish;
  - most fish;
  - first specimen, which ends the match at once.

  [V] (`TFL/Match.lua:17-22, 112-120, 633-635`)
- **Teams and handicap.**
  - Team mode groups players by party leader, or by raid subgroup in a raid.
  - The handicap multiplies weight by 1 + (300 − skill)/600, which is up to +50 %.
  - The skill floor is off in every match: "the water is flat for everybody".

  [V] (`TFL/Match.lua:77-106`; `TFL/Fish.lua:540-546`)
- **Anti-cheat:**
  - a weight within the ceiling (×1.5 with handicap);
  - a catch time inside the match window;
  - no more than 3 catches within 3 s ("one bobber's worth");
  - sequence counts bounded by elapsed time ÷ 3 s;
  - three rejected catches print a warning.

  [V] (`TFL/Match.lua:823-905`)
- **Cues.**
  - A minute's notice and a tick at 10 s, then 3-2-1 in big centre text, then "LINES IN!" with a horn. The end mirrors it.
  - All cues come from the server-time start, so no message is needed.

  [V] (`TFL/MatchCues.lua:1-21, 30-31`)
- **Noticeboard.** It is a board of player-scheduled events, not rumours.
  - An event is posted 10 minutes to 7 days ahead, runs 5 to 120 minutes and takes 2 to 40 players.
  - Each host may have 3 open events, and the board holds 50.
  - Reminders come at 10 minutes and at 1 minute.
  - If the host is absent 120 s after the start, a signed-up player takes over.
  - The winner holds the title "Tournament Champion" for 7 days.

  [V] (`TFL/Noticeboard.lua:1-43`)

### A9. Higher or Lower

- **The game.** It is a flight-path minigame played with your own album. One card is face up; is your best of the next fish heavier or lighter? Variants compare times caught or number of waters. [V] (`TFL/HigherLower.lua:1-17, 31-46`)
- **Offering.** It is offered when `UnitOnTaxi` becomes true and needs 5 or more cards. It earns no XP, to prevent flight farming, and keeps a best streak per mode. [V] (`TFL/HigherLower.lua:18-29, 751-769`)

### A10. Hall of Fame, Census, titles, nameplates

- **Hall of Fame.** It adds up the records this client has heard of, so "fish more places, hear more records". Views are season (the default), all-time, last season, by fish, by guild and by XP. [V] (`TFL/HallOfFame.lua:1-37`; `TFL/Rework/RealmPage.lua:1-6`)
- **Census.** It lists anglers confirmed online in the last 10 minutes. The author notes it can only see players online on your realm and faction. [V/L] (`TFL/Census.lua:1-27`)
- **Titles**, highest first:
  1. Tournament Champion, for a week.
  2. "King of <water>".
  3. Specimen Hunter, for a specimen in 3 or more species.

  [V] (`TFL/Tooltip.lua:83-91`)
- **Angler hook.** A gold hook marks the nameplate, chat and target frame of anyone whose TFL messages you received in the last 3 days. It uses a custom TGA. [V] (`TFL/AnglerNameplates.lua:4-5`; `TFL/Core.lua:109-116`)

### A11. Feeding frenzy, the Frenzy Planner, map pins

- **Schedule.** Each catalogue water frenzies for 25 minutes in every 2 hours, offset by a hash of its ID, so no two waters run together. The frenzy gives ×1.2 weight and twice the specimen chance. A banner and toast appear when you arrive. [V] (`TFL/Conditions.lua:7-32, 55-75`; `TFL/Fish.lua:278-279`)
- **Catalogue.** 99 static "casting-access patches" with a 25 yd radius, citing internal research dated 2026-10-23.
  - 50 are community discoveries, 8 of them in Riverglades.
  - None are in Zephras Isle, Hyjal or Shen'dralas.

  [V] (`TFL/FrenzyLocations.lua:1-116`)
- **Discovery.** At an unnamed water, three anglers with five catches each within 30 days mark it "Awaiting review". Only a maintainer's release turns it into a frenzy water, and rejected points also ship with releases. [V] (`TFL/FrenzyLocations.lua:171-266`)
- **Planner and pins.**
  - The planner offers search, a timeline, favourites, and repeating reminders 2 minutes before a frenzy.
  - The world map shows only live frenzies.
  - The author's own arithmetic: with ten waters in a zone, one is in frenzy 97 % of the time, so the map answers "which" rather than "whether".

  [V/L] (`TFL/FrenzyPlanner.lua:1-30`; `TFL/MapPins.lua:1-17, 42-60`)

### A12. Crowd-sourced geography: Finder, CatchSkill, Guide, Pool Atlas

- **Finder.** It rates zones by your skill and level. The level comes from `C_Map.GetMapLevels` if present, else a fixed table. [V] (`TFL/FishingFinder.lua:1-57`)
- **CatchSkill.** It counts get-aways by zone and effective skill, in 25-point bands. A band is "reliable" after 20 or more casts with escapes at or below 10 %. Each angler contributes at most 50 casts to a band, and shared data shows only after a second angler agrees. [V] (`TFL/CatchSkill.lua:1-25`)
- **Guide.** It logs where skill-ups happen, so others can see "anglers have gained skill here between 1 and 68". It was started in beta so the curve up to 225 could be recorded before the wipe. [V/L] (`TFL/Guide.lua:1-18`)
- **Pool Atlas.** A pool is recorded when its name was on the hover tooltip and a genuine catch follows within 40 s.
  - Only names matching school, swarm or pool, plus a few named pool objects, count.
  - A pin is merged within 25 yd, and the atlas holds 3,000 nodes.
  - A shared sighting expires after 60 days; each sender may add 150 per session; a node records at most 6 witnesses.

  [V] (`TFL/PoolAtlas.lua:1-70, 192-252`)

### A13. Goals and the Goal Tracker

- **Goals.** Up to three at a time:
  - a missing fish;
  - a specimen;
  - a grade or better;
  - beating your best at one water;
  - every fish of a zone;
  - a skill level;
  - a bounty podium.

  Progress comes only from real catches, with no bonus XP. [V] (`TFL/Goals.lua:1-21`)
- **Tracker.** A quest-tracker-style frame shows the goals, sitting under Questie's or Blizzard's tracker. A finished goal shows "Done" for 5 s, and the frame hides in combat. [V] (`TFL/GoalTracker.lua:1-29`)

### A14. Tackle, outfit, value

- **Fishing tools.**
  - Secure buttons for cast and lure, a lure timer and warnings, and cast on double right-click.
  - A volume panel, plus a louder splash while the line is out.
  - A combat swap back to weapons, which the player must click.

  [V] (`TFL/Fishing.lua:1-5`; `TFL/Volume.lua:1-15`; `TFL/News.lua:298-299`)
- **Outfit and Tacklebox.** You choose which slots to save; by default pole, head, feet, hands and back. Items are matched by GUID, and a restore point keeps your old gear. Nothing changes in combat. A paper-doll page shows the saved pieces. [V] (`TFL/Outfit.lua:1-7, 42-50`; `TFL/Rework/TacklePage.lua:1-12`)
- **Value.** Price comes from Auctionator API v1, else TSM `dbmarket`, else the vendor price, cached for 60 s. It is shown only on your own log, never used in shared scoring. [V] (`TFL/Value.lua:1-44`)

### A15. Report, Discord export, card share

- **Reports.**
  - `/tfl report` lists catches in zones or of fish the data doesn't cover, to paste into Discord.
  - `/tfl diag` and `/tfl clientdiag` give copyable diagnostics.
  - `/tfl catchtrace` shows recent catch decisions.

  [V] (`TFL/Report.lua:1-92`; `TFL/Catch.lua:87-92`)
- **Discord export.** At logout, a hex snapshot of realm species records is written to `TheFishingLogDiscord` for an optional desktop relay. The addon makes no network calls. [V] (`TFL/DiscordExport.lua:1-22`)
- **Card share.** A card snapshot travels as a plain-text token, which other TFL users see as a clickable `|Haddon:|` link through a chat filter and a `SetItemRef` callback. It carries nothing that scores or imports. [V] (`TFL/CardShare.lua:1-45, 230-241`)

### A16. Plumbing that shapes play

- **Eligibility.** A version two releases behind stops counting for shared scores 7 days after the second of those releases. A client learns it is out of date only from newer peers, and needs 2 to agree. [V] (`TFL/Eligibility.lua:3-30`)
- **Compat.** A runtime suppression contract, written with FishFry's author, lets two fishing addons agree on who draws floating text, changes volume and binds the cast. Suppression stacks by owner. [V] (`TFL/Compat.lua:1-35`)
- **Recap, welcome, history.**
  - The login recap lists records and Kings lost while you were away, bounties that ended, and events you signed up for.
  - A welcome panel and one-time tips run until about 500 XP.
  - A logbook of sessions, matches and season banners.

  [V] (`TFL/Recap.lua:1-67`; `TFL/Welcome.lua:10-12`; `TFL/Rework/History.lua:1-3`)

### A17. Player reception (online; all LEAD)

The background web pass read all 143 CurseForge comments (21 Sep to 1 Dec) and all 31 changelogs. I re-checked every CurseForge ID and quote below against its saved dumps [S6]; the forum items rest on the agent's reading [S7].
- **Praise.**
  - Players call it a favourite from the beta that "feels like an extension of the base game", and like the random weights and the "king of the hill" rivalry. (CF comment 8509759)
  - Others credit the responsive developer and the cards.
  - Two Blizzard forum posts mention it positively. [S7]
- **Open on 1.1.6:**
  - Spam of the server error "You are doing that too fast" (CF 100035797, 100040393). The developer replied "fixed in 1.1.7" (CF 100040480), which isn't released yet.
  - "cannot join discovery channel INVALID_NAME" (CF 100034874).
- **Earlier problems:**
  - Channel notices at login (CF 100002609).
  - Leaderboards that showed only yourself: at launch (CF 8644044), and again on 27–28 Nov (CF 100019475, 100025066). The developer called it "a Blizzard limitation", then said Blizzard "have changed something in the latest update" and fixed it in 1.1.5 (CF 100019546, 100025124).
  - `ADDON_ACTION_BLOCKED` for `ListChannelByName` (CF 100023538).
  - A screen reader reading out the hidden "No player … is currently playing" lines (CF 100032559).
  - Quest fish that can't be collected once the quest is done (CF 100026873).
  - To share a log between a PC and a laptop, the developer's advice is to copy the SavedVariables file by hand (CF 100039635).

  No complaints about lag or fake records were found.
- **What the author says about the platform.**
  - The changelog says that on Forever "the channel carries no addon messages", and that the queue in 1.1.5 "could grow into the thousands" in a busy guild.
  - On 7 Nov the developer wrote that Blizzard was "removing the entire core way my addon works" (addon messages on custom channels). (CF 8660090)
  - The file titles for 1.1.5 and 1.1.6 call it cat and mouse with Blizzard.

  [S5][S6]
- **Couldn't read:** Reddit (blocked), X (HTTP 402), Discord, the CurseForge description endpoint (404), and Wowhead's Forever guides (boilerplate only).

## B. The catch experience

What one ordinary catch produces, in order:
1. **Chat line.** "Caught [link]: 4.59 lb (a good one)", with "SPECIMEN!", "(frenzy)" or "your best yet!" when they apply. Junk says so, and a find is called a find. [V] (`TFL/Catch.lua:466-479`)
2. **Floating line.** It rises 80 px from a movable anchor above centre and holds 1.4 s before a 1.1 s fade, with up to 6 alive at once.
   - It shows the icon, weight and coloured grade; junk is dimmed.
   - A specimen and "best yet" use the large font.
   - Several fish arriving together, such as a Luremaster double catch, queue so each gets its full animation, while scoring and chat happen immediately.

   [V] (`TFL/Float.lua:1-16, 33-56, 151-166`; `TFL/News.lua:296-297`)
3. **Board.** The session board's feed slides the new catch in at the top, coloured by grade. A specimen gets a star and a tint, and the session's best is tagged. The header shows fish, weight and best, or your score in a match, with a frenzy banner and glow while that water is in frenzy. The board opens on its own when you start fishing and hides in combat through a secure state driver. [V] (`TFL/Rework/Board.lua:1-16, 478-520`; `TFL/Core.lua:91`; `TFL/UI.lua:608-652`)
4. **Banners**, in an achievement-style frame. It drops in over 0.35 s and holds 5.5 s, pausing while the mouse is over it. Clicking a fish banner opens its card. [V] (`TFL/Rework/Toast.lua:1-4, 13, 70-100`)
   - **NEW SPECIMEN!** "Foil card unlocked", with the store-purchase sound. [V] (`TFL/Catch.lua:480-487`)
   - **NEW CARD** "Album – N of 47". It waits 7 s if a specimen banner is up. [V] (`TFL/Cards.lua:1070-1098`)
   - **KING OF THE SPOT**, with a crown icon. An all-time record gets the ready-check sound and a chat line. [V] (`TFL/Records.lua:343-357`)
   - **RANK UP!** [V] (`TFL/Profile.lua:129-133`)
   - **FEEDING FRENZY**, **BOUNTY REWARD**, **MATCH OVER**, **SEASON OVER**, **TOURNAMENT CHAMPION** and **GOAL COMPLETE**. [V] (`TFL/UI.lua:531-550`)
5. **Queue rules.**
   - The queue holds 20 banners and drops the oldest when full.
   - A banner tied to a water is dropped if you have left that water.
   - Frenzy banners are suppressed while you are on a taxi.
   - Each banner category has its own on/off switch and its own sound switch.

   [V] (`TFL/UI.lua:531-606`; `TFL/Core.lua:120-139`)
6. **Bad news is loud.**
   - A record taken from you sounds a raid warning and prints a red line, wherever you are.
   - Losses found during a sync collect into one window.
   - At login, a recap banner opens over the journal.

   [V] (`TFL/Records.lua:363-449`; `TFL/Recap.lua:56-74`)
7. **Missed catches are explained.** If a fish reaches your bags without counting, TFL says so with the reason and points to `/tfl catchtrace`, at most once every 30 s per item. [V] (`TFL/Catch.lua:65-92`)

**Pacing.** Common catches stay at chat-and-float level. A banner needs a milestone: a specimen, a new card, a King, a rank-up, a reward or an event. An edition upgrade is deliberately only a chat line. The author's comments argue each step against noise. [V/L] (`TFL/Cards.lua:1060-1067, 1100-1108`; `TFL/MapPins.lua:8-17`)

## C. Forever-specific facts the code relies on

| Fact | Evidence | Tag | Relation to `forever-fishing.md` |
|---|---|---|---|
| New-zone uiMap IDs: Mount Hyjal 2482, Zephras Isle 2521 and **2665**, **Darkspear Islands 2524**, Riverglades 2548, Shen'dralas 2652 | `TFL/Spots.lua:67-72` (dumped from an English client, `:14-16`) | V data / L origin | Adds 2524 and 2665 to §3.6 |
| Fishing subzones in the alias table, which exists because catches were filed under these labels: Riverglades (Eastwind Shore, Powderfuse Port, Sunnyglade, Farholde Keep, Turner's Logging Camp, Krol'dok Stronghold, Windstead, Rog'mar); Zephras Isle (Windsong Lake, Shen'dar Highlands, Shen'dar Village, Valanaar); Hyjal (Cradle of Tranquility, Malorne's Retreat); Dalaran-in-Alterac (The Eventide, Cantrips & Crows, The Underbelly) | `TFL/Spots.lua:234-364` | L (I: each alias implies a catch there) | Partly answers Q6, "new zones": there is fishing in all of them; no skill bands given |
| 8 approved frenzy waters in Riverglades, from community catch evidence, 13–14 Nov | `TFL/FrenzyLocations.lua:62-63, 96-112` | L | Confirms fishable Riverglades water at precise coordinates |
| A "School of Whimsyfin" pool object exists | `TFL/MapMarkers.lua:4-7`; `TFL/News.lua:308-309` | L | New: §4.2 lists Whimsyfin only as Redridge open water |
| Forever's new fish have **no** data in TFL; new zones are treated as native for everything | `TFL/Fish.lua:284-293`; `TFL/Conditions.lua:123-127` | V | Leaves Q6 open |
| Luremaster's extra fish arrives as a **stack in one loot slot**. TFL rolls each fish separately and lets 3 catches through per bobber in matches | `TFL/News.lua:286-287, 302-303`; `TFL/Catch.lua:208-235`; `TFL/Match.lua:10` | L (beta) / V code | Sharpens §1 "loot windows ≠ casts": count quantity, not slots |
| Get-aways are the model: a low-skill angler is not locked out, the fish escape more often. Detection is `UI_ERROR_MESSAGE` = `ERR_FISH_ESCAPED`, and "too early" is `ERR_FISH_NOT_HOOKED` | `TFL/CatchSkill.lua:1-12`; `TFL/CastOutcomes.lua:80-92` | L / V code | Supports Q4 (shipping code relies on it); still needs our capture |
| `GetLootSlotInfo` read with name in position 2, quantity in 3 and quality in 5 (positions 1 and 4 skipped) | `TFL/Catch.lua:363-372` | V code | Usage evidence for Q5's return order |
| No pool-source API is used; a pool is inferred from the hover tooltip plus a catch | `TFL/PoolAtlas.lua:192-252` | V | Negative evidence for Q3 (`GetLootSourceInfo`) |
| Lures and buffs (tooltips from Forever build 70450, 20 Oct): Camper's Lure +60 (skill 50, 5 min); "Secret" Bait +25 (10 min); Wide-Brimmed Fishing Hat +25 (10 min); foods 5476 +5, 4593 +8, 13930 +18, 8957 +18 (15 min); Shiny Silver Coin +30 (30 min) | `TFL/Fishing.lua:78-99`; names and IDs match `OC/Food.lua:12-24` (Well Fed spell 1249521, 15 min) | L (beta) / V data | Answers "Fishing-food item IDs: not collected" (§9 table); OC adds 6316 +3 and 4594 +12 |
| Weekly Extravaganza: Sunday 14:00 realm time, 120 minutes, 15-minute reminder | `TFL/Conditions.lua:834-857` | V | Agrees with §3.4 |
| Night/day flags (Winter Squid and Lightning Eel at night, Summer Bass by day) are TFL's own design | `TFL/Fish.lua:4-5, 46-47, 79` | V (design, not game data) | Conflicts with §7: squid and bass are seasonal, and Lightning Eel prefers day. Don't reuse |
| Sickly Looking Fish (6299) and Spotted Sunfish (1467) are weighed as catchable fish | `TFL/Fish.lua:82-84, 337-345` | V (design) | §4.7 found no fishing evidence for 6299 |
| A fishable place with no client map (`MapID` 0) called "Excavation Site" | `TFL/Records.lua:308-315`; `TFL/Spots.lua:507-519` | L | New lead: likely a new instance; unverified |
| TFL resolves subzone names to area IDs at runtime with `C_Map.GetAreaInfo` (for locale independence). Its static geography table is a pre-Cataclysm baseline that it says is "not authoritative for unknown Forever areas" | `TFL/Spots.lua:1-7, 126-153`; `TFL/Geography.lua:1-3` | V | Resolve area names at runtime; treat static tables as incomplete for Forever |

**Cross-check via OneCast**, which is not TFL. It answers open questions that TFL never touches:
- **Q6, aura IDs.** The Rack gives buff spell **1280341 "Uncommon Fishing"** and the Hut gives **1280342 "Rare Fishing"**. Both need 60 s seated by the campfire, last 1 hour and share an hour-long cooldown. Placed features stand 15 minutes. Taken from client data on wago.tools, build 70862. [L/V data] (`OC/Camp.lua:1-16, 24-47, 59-61`)
- **Q1, the Hut's "rare fish".** In 84 catches under Rare Fishing in Stranglethorn (23 Nov 2026), the extra rewards were ore, bars, herbs, hides, vials and Dream Dust alongside the fish, plus a trunk about one catch in three. That suggests "rare fish" means extra loot, not new species. [L] (`OC/Camp.lua:45-47`)
- **Luremaster.** Spell 1225455, up to 50 % chance. [V data] (`OC/Lure.lua:233-238`)

**Not answered by TFL:** the Rack's and Hut's catches, the Chef's Knife, Seasonal Fish Steaks, Find Fish, the fish lists and skill bands of the new zones, and real drop rates (weights are invented by design: `TFL/Report.lua:82-92`).

**Online cross-checks** (LEAD):
- **Feeding frenzy.** Not a Forever mechanic in any of these: the Forever fishing wiki page, Icy Veins, Warcraft Tavern, wow.gg, or the hotfix thread. Icy Veins mentions "frenzy" only in the names of two foods. TFL's changelogs describe the schedule as the addon's own ("25 minutes in every 120"; candidate waters wait "for a future update"). [S6][S8]
- **Seasonal Fish Steaks.** Icy Veins says they are "prepared from Raw Winter Squid or Raw Summer Bass" and used in the Fishing Hut recipe. This fills a gap in `forever-fishing.md` §9 ("Sources of Seasonal Fish Steaks"). The Chef's Knife's "unique fish" are still unnamed. [S8]
- **Rack and Hut.**
  - Icy Veins calls them "uncommon catches" and "rare catches" for an hour.
  - Its camping page and players tie the Rack to Bloated fish, reporting 0–15 an hour and mostly junk inside.
  - Warcraft Tavern calls the Hut's catches "Rare (blue-quality)". OneCast's sample (above) shows extra loot instead.
  - These conflict, so Q1 needs our own capture.
  
  [S7][S8][S9]
- **Luremaster** is "a 25 / 50% chance to catch an extra fish" while a lure is active (wow.gg). This agrees with §3.3. [S9]

## D. Technical evidence about the Forever client

| Topic | What TFL does or says | Evidence | Tag |
|---|---|---|---|
| Catch detection | Three paths, each reporting a total quantity per item and weighing only the missing fish. A 5 s loot window after the channel ends, 3 s de-duplication, a 35 s maximum channel and 1 s grace for the rest of one bobber's loot. `IsFishingLoot()` gates the window. A trade, vendor, mail, quest, bank, guild bank or auction window opened mid-cast, or another spell's cast, invalidates the bobber. A verified fishing window can recover it, and a vendor already open when you cast is tolerated. Chat receipts need self-loot wording and the player's GUID, and exclude "You create" and "You receive item". Container fish are kept out | `TFL/Catch.lua:17-22, 105-138, 140-149, 190-235, 272-382, 406-460` | V |
| Early `LOOT_READY` | The fishing-source flag can read false before the client identifies the source; `LOOT_OPENED` resolves it. Ties in with the double `LOOT_READY` in `forever-fishing.md` §8 | `TFL/Catch.lua:330-343` | L |
| **Spell ID conflict** | The cast window starts only if the player's `UNIT_SPELLCAST_CHANNEL_START` spellID compares equal to 7620 (or its spell name), and catches after launch need that window. `forever-api.md` saw this spellID secret in 708 of 708 events. Either the player's own spellID is readable on live, or something else lets TFL work; it has 99.2K downloads. The readable `UNIT_SPELLCAST_SENT` is used only to arm the one-button cast binding, not the catch window (`TFL/Fishing.lua:1183-1196`) | `TFL/Catch.lua:152-158, 237-263, 283-285`; `forever-api.md:8, 415` | I (resolve with our probe) |
| Addon comms: channel | TFL treats addon messages over custom channels as unsupported on Forever. TFLAnglers exists for discovery, and v1.1.6 moved there because the old channel refused some players outright (`NOT_ALLOWED_IN_CHANNEL`, no member list). The first join at login is often refused, and a later one succeeds. The server can set a channel aside, or list you in it while `GetChannelName` returns 0 | `TFL/Comm.lua:24-34, 249-272, 306-370, 523-561`; `TFL/News.lua:34-35, 100-101` | L (independently agrees with Curator's author: `curator-addon.md` §D2) |
| Discovery | `ListChannelByName` "has stopped answering". TFL instead selects another channel and then its own in the Chat Channels list, and reads `C_ChatInfo.GetChannelRosterInfo` (up to 1,500 names). It credits the technique to Overlord by Troma. The scan is skipped in combat, under chat lockdown or an AddOn chat restriction, and rests 30 minutes after `ADDON_ACTION_BLOCKED`. If the scan fails, it whispers recently heard anglers, 4 per round, every 5 minutes. Each sync passes on a list of 12 anglers heard from in the last 3 days | `TFL/Records.lua:785-818, 881-1012, 1016-1177` | V code / L behaviour |
| Roads that work | GUILD, PARTY/RAID and WHISPER. "Updated" and "Classic" guildmates apparently don't share a channel, so records also go to the guild | `TFL/Comm.lua:435-456, 587-640` | L |
| Whisper names | Forever names have two words. `UnitName` can drop the surname, and `UnitFullName` puts the surname in the realm slot. Addon messages arrive as "First-Last". In November one guild sat on different hidden realms, so a plain name works and adding a realm fails; a refused whisper is retried in the other form and the working form is kept. The game's "No player named" errors for these whispers are hidden | `TFL/Core.lua:256-283, 324-326, 395-422`; `TFL/Comm.lua:458-521`; `TFL/News.lua:107-109, 144-145` | L |
| Realm API | After the 1.60.1 hotfix, every realm API returns "", so TFL keeps each character's realm from before | `TFL/Core.lua:227-241`; `TFL/News.lua:102-103` | L |
| Throttle and envelope | Token bucket of 6 messages, refilled at 1.2 per second. On `AddonMessageThrottle` the message is re-queued. Messages over 250 bytes split into parts of 220 (at most 1,024 parts). Priorities: match control, then live catches, then bulk. Bulk is skipped past 150 queued. After launch, every message carries a "LIVE1" envelope with the launch epoch, so beta clients are ignored | `TFL/Comm.lua:36-48, 58-108, 113-146, 158-163, 719-800` | V |
| Chat links | A custom hyperlink sent through the server is refused, so cards and permits travel as plain tokens and receivers turn them into `|Haddon:...|h` links. The click comes through `EventRegistry` "SetItemRef", with a hook fallback | `TFL/CardShare.lua:1-3, 238-241`; `TFL/Permit.lua:6-9, 600-606` | L / V |
| Unit menus | Adds "View Fishing Permit" through `Menu.ModifyMenu` on the player, target, friend, party, raid-player and focus menu tags | `TFL/Permit.lua:608-621` | V |
| Tooltips and skill | Forever "answers to" `C_TooltipInfo` and spell descriptions, but not a hidden `GameTooltip` scanned off-screen. TFL avoids `TooltipUtil.SurfaceArgs` on clients with secret values. `C_SkillInfo.GetSkillLineInfoByID(356)` gives rank, max and modifier, and the modifier already includes the lure | `TFL/Fishing.lua:546-595, 619-658` | L / V |
| HereBeDragons | HBD-2.0 r35 detects Forever by `WOW_PROJECT_CAMELOT`: no transforms, Forever's own Azeroth world-map data, and Classic-style traversal of the world map. TFL uses HBD for zone size in yards (distances) and HBD-Pins r17 for pool pins on the world map and minimap. Frenzy pins are a hand-made `MapCanvasDataProvider` with a pin pool at `PIN_FRAME_LEVEL_AREA_POI`, setting both the old and new pool callback names because "this client is neither" | `TFL/Libs/HereBeDragons/HereBeDragons-2.0.lua:3, 19, 99-103, 252-255, 289-295`; `TFL/FrenzyLocations.lua:123-142`; `TFL/PoolPins.lua:19-20, 142-146`; `TFL/MapPins.lua:62-78, 270-302` | V |
| Minimap and map art | Hand-made minimap button with a saved angle; an LDB launcher only if another addon ships LibDataBroker; `AddonCompartmentFunc`. The zone map is drawn "fully explored" from `WorldMapOverlay` tile fileDataIDs of build 70338 | `TFL/Options.lua:8-15, 47-82, 161-165`; `TFL/TheFishingLog.toc:10`; `TFL/Rework/MapRevealData.lua:1-3` | V |
| Saved data structure | Account-wide `TheFishingLogDB` holds realm knowledge: spots, names, positions, anglers, notices, pools, frenzy discoveries, bounty boards, surveys and settings. `TheFishingLogChar` holds the profile, records, history, catches by zone, gear and goals. `TheFishingLogDiscord` holds the export. `AnglersLodgeDB` holds the Rework look | `TFL/TheFishingLog.toc:7-8`; `TFL/Core.lua:711-776` | V |
| Saving history | Early betas wrote saved variables but never read them back, so rank and journal were also kept in up to 4 account macros of 230 characters ("TFL Save N"). These are no longer read on their own. A launch wipe at 00:00 UTC on 4 Nov reset everything | `TFL/Core.lua:700-709, 778-813`; `TFL/Storage.lua:1-19, 241-316` | L (beta) / V |
| Size control | Caps: atlas 3,000 nodes, frenzy discoveries 500, anglers seen 400, tips 200, notices 50, catch trace 60, finished goals 12, recap 512 records. Bounty boards keep 2 periods. Numbers go out in base 36 and weights in hundredths. Backups are checksummed, data-only (never executed), with an undo. History and spots have no cap that I found | `TFL/PoolAtlas.lua:5, 25-26`; `TFL/FrenzyLocations.lua:173`; `TFL/Census.lua:168`; `TFL/Records.lua:950`; `TFL/Noticeboard.lua:28`; `TFL/Catch.lua:61`; `TFL/Goals.lua:17`; `TFL/Recap.lua:18-19`; `TFL/Conditions.lua:151`; `TFL/Core.lua:469-535`; `TFL/Storage.lua:21-119`; `TFL/FreshStart.lua:5-13` | V; I for the uncapped tables |
| Secret values | A single `IsSecret` wrapper guards realm and unit names, loot chat, the channel list and roster, bobber soft-target reads, skill rows, tooltip lines, pool tooltips and chat filters | `TFL/Core.lua:235, 260-261, 330-331, 567-569`; `TFL/Catch.lua:407`; `TFL/Comm.lua:313, 393-399`; `TFL/Records.lua:846-863, 1039-1041`; `TFL/Bobber.lua:9-17`; `TFL/Fishing.lua:570-577, 651-658`; `TFL/PoolAtlas.lua:205`; `TFL/Permit.lua:175` | V |
| Bobber | The bobber is found through the `softinteract` unit (a GameObject named "Fishing Bobber" or "Fishing Float"). TFL borrows `SoftTargetInteract=3` and `SoftTargetNameplateInteract=1`, and puts back only values still equal to what it wrote | `TFL/Bobber.lua:37-60, 94-127` | V |
| Channels, online evidence | A beta test (build 70058, 30 Sep) found sends to General or Trade refused with `NOT_ALLOWED_IN_CHANNEL`; a send to a player-made channel came back only as the sender's own echo; `JoinTemporaryChannel` works from a timer; and `C_ChatInfo.AreOutgoingAddonChatMessagesRestricted()` returned true. On the live realm, players see "not permitted in this channel" on custom and world channels with no blue reply. A Blizzard post (Kaivax, 5 Nov) admitted Invite-a-Friend accounts were wrongly kept out of some channels. GuildOS reports channel limits too, while its guild route works | [S10]; [S7] (threads 2403383, 2408113, 2401646); [S11] | L |
| Throttle in practice | 1.1.6 made players' screens fill with the server's red "You are doing that too fast" error, and the developer says 1.1.7 fixes it. The cause isn't stated. New in 1.1.6 were the member-list reads (switching the selected display channel), join retries and more whispers, all behind a bucket of 6 messages refilled at 1.2 per second. Any of them might hit a server throttle, so treat quoted limits as unverified | CF 100035797, 100040393, 100040480 [S6]; `TFL/Comm.lua:58-59`; `TFL/Records.lua:1131-1137`; `forever-api.md`:284 | L / I |

## E. Adopt / Adapt / Avoid for Azeroth Aquarium

| TFL system | Aquarium mapping | Verdict | Combines with | Flags |
|---|---|---|---|---|
| Rolled weight + six-grade ladder (A2) | Each resident keeps its catch weight and grade. The grade sets its size in the tank and a production multiplier; the tooltip shows "good" or "monster" and the weight for the next grade | **Adopt** | OC species tiers as the first layer (`competitor-addons.md` §4); Curator's hidden wear revealed by an NPC (`curator-addon.md` §E): we could reveal the grade at a fishing trainer | `math.random` makes it unverifiable, so keep it personal |
| Skill lifts the floor, not the ceiling (A2) | Levelling fishing (with lures and food) makes the tank's catches better on average while the jackpot stays reachable for alts and beginners | **Adopt** | Pairs with our RPG layer: aquarist perks can also lift floors | Watch the side effect that grades below "fair" vanish at 150+ (A2); rescale grades per skill band if that matters |
| Specimen, 1 % in native water (A2, A3) | A "specimen" variant: larger model, shimmer, a unique behaviour (it leads schools or drops rare currency), and its own slot in the codex. The native-water rule turns "where" into a goal | **Adapt** | Curator's titanforged patterns; VB variants; MA rare flag (cosmetic in those, mechanical for us) | About one an hour (I) is too frequent for strong mechanics; use diminishing returns or a lower rate in tank terms |
| Album earned by catching, with editions (A3) | A Fish Codex entry per species, unlocked by a real catch; the edition shows your best and the tank displays it | **Adopt** | Curator albums and "collection clause"; MA journal | Forever's new fish need a fallback look, since TFL has no Whimsyfin card. Use MA's name-hash look (`competitor-addons.md` §6) |
| Trophy fish category ("N Pound") (A3) | Mounted trophy plaques on the tank's back wall, or a trophy cabinet | **Adopt** | MA and SR already read trophy weights from names | None; it's a real item |
| Fishing finds (trunks, bottles) (A3) | Keepsakes become **decor**: a sunken chest, a message-in-a-bottle ornament | **Adopt** | Insaniquarium decor; MA ornaments (rename, per `competitor-addons.md` §6 Avoid 9) | None |
| Personal bests per water + King of the Spot (A4) | A **trophy wall**: your heaviest of each species per water, as framed mounts with plaques. "King" crowns show only within the guild, opt-in | **Adapt** | Curator showcase (3 fish in your tooltip) | Realm-wide Kings are forgeable (`TFL/Records.lua:83-98`); keep crowns guild-scoped and labelled "rolled" |
| Realm record book, gossip sync (A4, D) | None in v1 | **Avoid** (v1) | — | Fragile under Forever's channel limits; forgery; churn ("cat and mouse with Blizzard" in file titles [S5]) |
| Bounties from server time; varied formats (A5) | A **tank bounty board**: daily, weekly and monthly "orders" (heaviest X, three-fish haul, N species, a zone challenge) generated with no comms. Personal thresholds pay **tank currency** and XP; a guild podium is optional cosmetic | **Adapt** | Curator boards (expired completions still pay; free daily reroll); Hooked! bounties (L) | TFL podiums need a populated, synced realm; daily resets are FOMO; draw only zones the player actually visits (TFL's 58 % lesson) |
| Rank ladder (A6) | Aquarist ranks that **unlock** things (tank size, decor slots, helper creatures), with a finite curve and a reward pick at each rank | **Adapt** | Curator pick 1 of 3 and talent trees | TFL's top title takes about 930 hours (I) and gates nothing; avoid both |
| Seasons as calendar months (A7) | **Tank seasons**: a monthly theme (backdrop, seasonal decor), plus a "season trophy" for your best catch of the month. Never reset the tank | **Adapt** | Curator limited editions kept outside the totals; real Forever seasonal fish (Winter Squid, Summer Bass) | Seasonal decor must be re-earnable next year (FOMO) |
| Matches with flat water, cues, anti-cheat (A8) | A **guild fishing derby** over guild or party: flat water (no skill lift), 3-2-1 "LINES IN!", a podium paid in trophy decor | **Adapt** | Hooked! guild leaderboards (L) | Trust-based; requires presence; reuse TFL's checks (catches per 3 s, distance, ceilings) |
| Noticeboard (A8) | A guild derby calendar, if the derby exists. **The "rumours" idea is not here**; source it from Goals, Finder and the Here page's "to catch" list, plus Curator's innkeeper leads | **Defer** | Curator innkeeper leads | 7-day "Champion" titles are FOMO; low value for a tank |
| Goals + tracker (A13) | Three "tank wishes": a missing species, a grade, a specimen, a zone set. Shown under the quest tracker with where to fish. Rumours point to waters for a missing fish | **Adopt** | Curator leads; Forever Fishing mastery tiers (L) | None; no bonus XP needed |
| Finder, CatchSkill, Guide (A12) | "Where can my tank's next species come from?": zone suitability from your own observed get-away rates and skill-ups; sharing optional | **Adapt** | `forever-fishing.md` §8 curation from observed IDs | Shared data is gameable (TFL caps each source and needs 2 agreeing); start personal-only |
| Pool Atlas hover technique (A12) | Tag a resident "pool-caught" (school vs open water) for habitat rules | **Adopt** | `forever-fishing.md` Q3 | Hover heuristics miss fast casts; treat as optional metadata |
| Feeding frenzy (A11) | A **tank-side** "feeding frenzy" event (Insaniquarium-style) where fish produce more for a few minutes, clearly an Aquarium event. Maybe a frenzy-caught tag if we ever track waters | **Adapt** (cautious) | Insaniquarium periodic events (`competitor-addons.md` §7) | TFL's is invented, so don't present it as Forever content; 25-minute windows with reminders create "go now" pressure |
| Higher or Lower on taxis (A9) | A flight or idle minigame with your residents (guess heavier; feeding), cosmetic rewards only | **Adapt** | Insaniquarium screensaver mode | No progression rewards, as TFL argues, to prevent AFK farming |
| Catch feedback pacing (B) | The catch-to-tank moment: rising line, then a banner only for milestones (new species, specimen, record, rank). Queue banners, drop stale ones, give each its own switch | **Adopt** | VB cinematic card; Curator's commit-first reveals and popup queue | Keep one moment per catch; edition upgrades stay in chat |
| Login recap (A16) | "While you were away": fish grew, bounties ended, records lost in the guild | **Adopt** | Curator inn rest; MA offline-safe care | Never punish absence |
| Session log with a 120 s idle cap (A1) | A "fishing trip" summary: the haul, time actually fished, and new residents | **Adopt** | MA bucket | None |
| Permit and card tokens (A7, A15) | A shareable "tank card" (rank, best fish, tank size) as a plain-text token any user's addon renders; "View Aquarium" in the unit menu | **Adopt** | Curator chat links; SR/TFL brag text | Tokens are self-reported; TFL accepts one only if poster = owner |
| Value (A14) | Market value in tooltips only | **Adopt** (minor) | VB AH value | Never feed the economy |
| Compat contract (A16) | Publish a small API so fishing addons can stand down each other's floaters and sounds | **Adopt** | — | None |
| Outfit, lures, volume, secure cast (A14) | None (other addons do this) | **Avoid** | — | Protected-action complexity; off-core |
| Version cut-off + daily releases (A16) | None; tank progress is local and never invalidated by version | **Avoid** | Curator churn complaints (`curator-addon.md` Summary) | Forced updates via a social penalty |
| Macro backups; export + undo (D) | No macros; an export string with checksum, plus undo on reset | **Adapt** | Curator export (LEB128, Adler-32) | Avoid punitive tamper seals (Curator false positive) |
| Angler hook on nameplates (A10) | An optional "aquarist" marker using an in-client icon | **Adapt** (low) | — | Opt-in; TFL ships custom TGA |

**Trade dress.** TFL is ARR, so we take ideas only. Rename everything we adopt: the grade words ("tiddler" … "monster"), "specimen", "King of the Spot", "edition", "Fishing Permit", "feeding frenzy". This follows the ideas-only rule in `competitor-addons.md` §6 (Avoid 9) and the Curator study.

**Flags.**
- **Grindy:** a 620k-XP title ladder (about 930 hours, I) (`TFL/Profile.lua:38-59`); monthly "most X caught" (`TFL/Conditions.lua:97-99`); frenzy discovery needing 3 anglers × 5 catches (`TFL/FrenzyLocations.lua:252-258`).
- **FOMO:**
  - daily bounties drawn per faction (`TFL/Conditions.lua:86-91`);
  - 25-minute frenzies with repeating reminders (`TFL/FrenzyPlanner.lua:10-12`);
  - a 7-day Champion title (`TFL/Noticeboard.lua:37`);
  - season boards (`TFL/HallOfFame.lua:25-37`).
- **Unverifiable:** every weight and specimen is a local `math.random` (`TFL/Fish.lua:579-600`), so records, bounties and match scores are trust-based. The author says so (`TFL/Records.lua:83-94`).
- **Exploitable:**
  - forged `REC2`/`BNTY` messages from a tampered client;
  - a manual struck list (`TFL/Records.lua:95-102`);
  - podium XP on a quiet realm;
  - the old loopholes it fixed: container loot weighed and paid XP (`TFL/Catch.lua:190-195`), and an Empty Vial counted as a fish (`TFL/Fish.lua:146-149`).
- **Churn:**
  - 7 releases from 22 to 29 Nov (`TFL/News.lua:33-107`);
  - a version stops counting two releases and a week later (`TFL/Eligibility.lua:24-25`);
  - the author's own file titles describe a "cat and mouse" with Blizzard [S5].

## Sources

1. The Fishing Log 1.1.6 (alias `TFL/`): https://mediafilez.forgecdn.net/files/9887/233/TheFishingLog-1.1.6.zip → `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-fishinglog116/` (as in `competitor-addons.md` [S14]).
2. TFL in-addon changelog: `TFL/News.lua:33-310`.
3. CurseForge, The Fishing Log: https://www.curseforge.com/wow/addons/the-fishing-log
4. CurseForge files API: https://www.curseforge.com/api/v1/mods/1702832/files?pageIndex=0&pageSize=50&sort=dateCreated&sortDescending=true
5. Saved copy of [4] (file titles, dates, download counts): `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/cf-api/files_1702832.json`
6. CurseForge comments and changelogs:
   - comments API https://www.curseforge.com/api/v1/mods/1702832/comments?page=0 (pages 0–7; `page=` paginates);
   - changelogs https://www.curseforge.com/api/v1/mods/1702832/files/9887233/change-log (and the other 30 file IDs);
   - dumps re-checked: `/home/corey/.cache/azeroth-aquarium-scratch/fishing-log/web/comments_all.txt` (e.g. lines 13–14, 23, 25, 54, 117, 134) and `/home/corey/.cache/azeroth-aquarium-scratch/fishing-log/web/changelogs_all.txt` (lines 4, 9, 134, 181).
7. Blizzard forums:
   - hotfixes https://us.forums.blizzard.com/en/wow/t/2403040 ;
   - channel-refusal threads https://us.forums.blizzard.com/en/wow/t/2403383 , /t/2408113 , /t/2402959 ;
   - Kaivax on Invite-a-Friend channel limits https://us.forums.blizzard.com/en/wow/t/2401646 ;
   - TFL mentions /t/2414061 , /t/2379125 ;
   - Rack yield reports /t/2419766 , /t/2420544
8. Icy Veins, "WoW: Forever Fishing Guide": https://www.icy-veins.com/wow-forever/fishing (re-fetched 2026-12-01: Seasonal Fish Steaks, Rack/Hut wording, no frenzy); camping https://www.icy-veins.com/wow-forever/camping
9. wow.gg Forever fishing (Luremaster): https://wow.gg/professions/forever/fishing ; Warcraft Tavern: https://www.warcrafttavern.com/forever/guides/fishing-leveling/ ; warcraft.wiki.gg: https://warcraft.wiki.gg/wiki/Forever_fishing_techniques , https://warcraft.wiki.gg/wiki/Fishing_Hut
10. Offroads/WoWForeverRace issue #40, channel test on beta build 70058: https://github.com/Offroads/WoWForeverRace/issues/40 (read with `gh issue view`)
11. GuildOS issue #466: https://github.com/danielcosta42/guildos/issues/466
12. OneCast 1.2.7 (alias `OC/`): `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-onecast127/x/OneCast` (`Camp.lua`, `Food.lua`, `Lure.lua`)
13. `/home/corey/projects/azeroth-aquarium/docs/research/competitor-addons.md` (TFL row §4; matrix §5; §6–§8)
14. `/home/corey/projects/azeroth-aquarium/docs/research/curator-addon.md` (§D2 comms; §E)
15. `/home/corey/projects/azeroth-aquarium/docs/research/forever-fishing.md` (§3.6, §7, §8, §9 open questions)
16. `/home/corey/projects/azeroth-aquarium/docs/research/forever-api.md` (lines 8, 284, 329, 415)
