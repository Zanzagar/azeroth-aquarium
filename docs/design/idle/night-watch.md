# Night Watch: idle time as discovery

Date: 2026-12-01 · Status: lens pitch for `D/idle-progression.md` (not yet written). Every mechanic and number here is **DEFAULT (unconfirmed)**, so no `Decided:` trailer may point at it, and it adds no decision anchors · Lens: Night Watch (discovery, collection and story)

## How to read

- **The ask.** The owner, verbatim: "Consider designing the screensaver so that it contributes reasonably and meaningfully to progression without overwhelming things (in insaniquarium, youd eventually earn so many shells as to negate the progress of earning shells otherwise). Think of fun ways we could design idle progression with this screensaver in general" (`D/owner-forks.md#decided-screensaver-idle-2026-12-01`, which amends `#decided-away-2026-12-01`).
- **Paths.** `D/` is `docs/design/`, `R/` is `docs/research/`, and `file:N` is line N of that file. A cited research line keeps its own tier (V, L, I).
- **Constants** are this lens's own, NW1-NW14 (§8), because K1-K115 and P1-P33 are taken. The synthesis renumbers them. Probes are named, not numbered (§9).
- **Numbers** are provisional. Every hour, share and weekly total is [I], from a throwaway model (kept in the scratchpad, not the repo) over K101 and the level hours (`D/keepers-path.md:76-90,313`) and the Glimmer table of `D/gdd.md` §6.4.
- **Departures from the lens brief.** There is no daily cap, because a daily reset is login pressure (fork 5 keeps the option). Night visitors leave "mementos", not "keepsakes", because K107 already uses Keepsake for a milestone option (`D/keepers-path.md:319`).
- **Feasibility is a hypothesis.** `R/companion-data-channel.md`, `D/desktop-companion.md` and `R/in-game-second-screen.md` do not exist yet. The whole design also works with the in-game door alone (§1.1).

## Summary

- **Idle time finds things; it does not print things.** A watch rings a bell every 10 minutes. Each bell turns up one discovery and banks a small slice of Keeper XP. The discoveries are night visitors and their mementos, Night Notes in the Codex, courtship dances that reveal a trait, a school that gathers, runs that cross the glass, a coral bloom, and a bottle that points you back to the water.
- **The night retells the day.** Every 10 direct XP you earn (fishing and tending) adds 1 XP to the Keeper's journal, and bells only write out what the journal holds. The Wayfarer bank pays that out only alongside catch XP. So watch XP is at most 10 % of direct XP and 9.1 % of all XP, for any pattern of play, by construction. A screensaver with no fishing behind it levels nothing. The watch pays **0 Glimmer**.
- **One watch, two doors.** The screensaver (WoW closed) and the in-game Watch view (in an inn or city) feed one allowance: 12 bells a server week, so 2 h of watching fills it. Neither door gives more, and nothing is exclusive to the screensaver.
- **Finite, kind, never missable.** Nothing expires, nights need not be consecutive, there is no daily cap, and nothing counts down or reminds you. When the week's bells are rung, the tank keeps you company without new finds until the weekly reset, like a raid lockout.
- **Ceiling (§4).** In a steady week, watch XP is at most 8.3 / 8.6 / 8.7 % of a 2 h/day week's XP late in the game at C = 40 / 80 / 120, and 9.1 % of all XP cumulatively for any pattern. It brings the level cap at most 12.7 / 8.1 / 6.0 days sooner. The only Glimmer-like value is ≤ 3 trait reveals a week, worth ≤ 600 Glimmer: ≤ 1.2 % of a week's Glimmer from week 3 at any C.
- **One line at login (§5),** folded into the existing login ledger. No toast, banner or window opens.
- **A gap this lens found in the GDD.** AFK time counts as played time, so an AFK character in town earns base production with no cap. At hour 120 that is about 7,500 Glimmer an hour (C = 40), so 10 AFK hours are worth about 41 % of a 2 h/day fishing week. NW2 pauses the played clock while idle (fork 2).

## 1. Ground rules

### 1.1 One watch, two doors

| Door | Who has it | When minutes count | How it reaches the tank |
|---|---|---|---|
| **Screensaver** | Players running the desktop companion (Windows) | While the screensaver shows the tank and WoW is closed | The companion writes a watch ledger. The addon claims it at the next login (§9) |
| **Watch view** | Every player, any OS | While the tank window's full-screen night mode is shown in a rest area (inn or city), out of combat and outside instances (P18) | Recorded by the addon as it happens, claimed when the view closes |

- **Opening the Watch view.** It opens from a lantern button on the tank window's bar or with `/aquarium watch` in a rest area. An option (off by default, because no window opens by itself: `D/keepers-path.md:276`) opens it when the AFK flag sets in a rest area. Any key closes it. It is a mode of the tank window, not a new window.
- **One pool.** Minutes from both doors merge as a union of time intervals per server week. Two PCs, alts and both doors share one account-wide allowance.
- **Parity.** The same night table, caps and rewards apply to both doors. If the companion channel fails, the screensaver becomes a viewer only, and the Watch view carries the whole system.
- **The idle state (NW2, amends the GDD's played clock: `D/gdd.md:133,283`).** The tank is idle while WoW is closed, while the Watch view is up, or while the AFK flag is on (needs client probe). The fallback signal is no cast, catch, movement or tank click for 15 min. While idle, the played clock pauses as at logout: no production, hunger, making up or companion actions. Rested hours still accrue (K31). Only the Night Watch's rules run, so the in-game door cannot double-dip on base production (§6).
- **Night is a tank state, not a clock.** The watch always shows the tank at night, with its night light preset (`D/gdd.md:514`; P3). There is no real-night window, no moon phase and no appointment.

### 1.2 The companion reports; the addon decides

- **The ledger carries time only.** Each row is a watch interval (start, end, chamber on view). It has no rewards, counts or flags to edit.
- **Draws are deterministic.** Each bell's discovery comes from the pure hash h(account seed, server day, bell index) over the tank as last saved, the way rolls already hash shared facts (`D/gdd.md:224`). A reload or relog never changes a night. The companion may preview the same draws on screen. Where it disagrees (an old version), the Night Log shows what the addon decided.
- **The ledger is untrusted.** The addon clamps it (NW12, §6), so an edited ledger gains nothing beyond leaving the screensaver on.

### 1.3 The night retells the day

- **XP follows play (NW3).** The journal holds only what direct XP put in it, 1 for every 10. Watch time decides when it is written out, never how much.
- **Discoveries are about your own fish.** Notes are written only for species you have on display. Courtship happens only between your residents. Runs head only for pages you have charted. The bottle names only a species you lack, and you must catch it. The sky shows only Legends you hold. The more you fish, the more the night has to say.

### 1.4 What the watch never does

- **Pay Glimmer.** No motes, purses or Glimmer gifts.
- **Create or settle ownership.** No fish, roe or eggs. It never pairs, starts a spawn, hatches, releases, spends or feeds, beyond NW7's day-of-care rule. Companions likewise never pair, pick roe or spend (`D/gdd.md:528`).
- **Touch odds.** No Tide's Favor, Codex species, star, Legend or Lunker.
- **Gate power.** No chamber, companion, talent, Codex star or power Feat needs it. Night entries stay out of every completion total and out of HELLO's Codex count.
- **Decay, expire or nag.**

## 2. The mechanics

One system, bells drawing from one night table (§3), so it adds no pillar, window, meter or currency. **Every mechanic is earned through either door,** the screensaver or the Watch view, with the same trigger, reward and cap (§1.1). The words on screen are WoW-native: bell, watch, note, memento, run. Its 19 mechanics:

| # | Mechanic | Trigger | Reward | Cap or diminishing return |
|---|---|---|---|---|
| 1 | **Bells** | every 10 watched minutes (NW1) | one draw on the night table and a journal slice | 12 a server week, with no daily cap. After the 12th the tank sleeps: it still swims and replays known behaviours, but finds nothing new until the weekly reset |
| 2 | **The Keeper's journal** | each bell | Keeper XP into the Wayfarer bank (K104): an equal share of the journal pool, which direct XP fills at 1 per 10 (NW3) | The pool only ever holds 10 % of direct XP already earned, and the week's 12th bell empties it. Paid out only as catches draw the bank, at most 1:1. A slice that finds the bank full stays in the pool |
| 3 | **Night Notes** | a draw, when a species on display has no note | a hand-written lore line on its Codex row, and the species gains a night behaviour that the in-game tank plays at server night | 1 per species (about 30: `D/gdd.md:823`) and 1 tale per Legend. Guaranteed by the 3rd bell without one while any remain |
| 4 | **Night visitors** | a draw, weighted by the chamber on view, its theme and decor, as K30 weights visitors | a first visit logged in the Visitors tab's Night section; it plays on screen and in the Night Log. It pays no first-visit XP (K28) and leaves no Glimmer gift (K30): its only gift is its memento | 7 visitors (§2.1), one per bell. A new one is guaranteed by the 4th bell without one while any remain; the counter shows on hover only (`D/brief.md:124`) |
| 5 | **Mementos** | any night visit | that visitor's decor piece | 1 in 3 per visit, guaranteed by its 3rd visit; 7 pieces, each once. Placed, they cost Comfort points but count toward neither the 80 % floor nor a set, as holiday decor (K36) |
| 6 | **Courtship dances** | a draw, when two Content adults of one species share a chamber and one has a hidden trait | the dance plays, and one hidden trait of a dancer is revealed: the first still hidden in the trait table's order (`D/gdd.md` §6.5: Growth, Bounty, Fertility, Tempo, Water affinity). Deterministic, never a roll | 3 night reveals a server week (NW5), so at most 3 Studies' worth |
| 7 | **Moonlit spawning** | a spawn you started before the watch | watched minutes advance its 2 played hours (K18, NW8). The spawning shimmer plays on screen; the roe wait unhatched | Never starts, pairs or hatches. The parents still rest 2 server days (K18), so breeding throughput is unchanged |
| 8 | **A night of care** | a server day with at least one bell and the turtle steward slotted | counts as a day of care (K5) for each fry and juvenile | once per fish (NW7); a day you also fed counts once |
| 9 | **Passing runs** | a draw, when a page you have charted (★) has no run | a fish school (the "School of Fish" critter 4878: `R/wow-assets.md:494`) crosses the glass, "running for Westfall"; the page card gets a run stamp | 1 per charted page; at most 1 a server day (NW14) |
| 10 | **The school gathers** | a draw, when 3 or more residents of a Shoaling species share a chamber | the school gathers one stage. At stage 3 that species can swim in formation in any chamber (a toggle on its card) | 3 stages per species; at most 1 per chamber a server day (NW10). Shoaling's +5 % (K62) is unchanged |
| 11 | **The Moonlit Bloom** | lifetime bells | a coral bed in Brookwater, the grey bush coral 344225 (`R/wow-assets.md:306`; P6), grows a stage at 6 / 24 / 60 / 120 lifetime bells (NW9). At the last stage its polyps glow with sparkle motes 3184514 (`R/wow-assets.md:401`) | Never resets. It counts bells, not days, so there is no daily nudge. Cosmetic, like a memento |
| 12 | **The bottle** | a draw, once the week's 4th bell has rung | a Message in a Bottle (6307: `R/forever-fishing.md:260`) drifts in, shown as its icon (model ID TBD: `D/gdd.md:477`). It names a species you lack and its waters for 3 days. It never carries a Legend's sign (`D/gdd.md:470`), which stays with inns and Lunkers | 1 a server week (NW11). Unlike K64's rumour it does not double the Codex reward: the bottle points, the catch pays |
| 13 | **Companion vignettes** | a draw, when a slotted companion has none | a short scene on its card and in the log. The steward naps with a fry on its shell; the gleaner sorts motes by colour; the croaker sings to the lantern | 1 per companion (7) |
| 14 | **Dreams** | filler: a bell with nothing else eligible, or a night's last bell | a dream line for a named resident, keyed to its origin page and temperament: "Ondra dreamt of the Elwynn falls" | 1 a server day; story only |
| 15 | **The Keeper's sky** | always, in the Watch view and the screensaver | a star (`Interface\Cooldown\star4` 131010: `R/wow-assets.md:213`) above the water for each Legend you hold, and a constellation for each region whose pages are all charted | Display only. It shows active-play progress |
| 16 | **Night decor** | always, in the watch | decor with a night form shows it: the giant clam from Finds opens (196998: `D/gdd.md:477`), and lanterns glow | Display only |
| 17 | **Holiday nights** | a WoW holiday (P12) | visitors wear holiday variants, and the Lunar Festival lanterns 199855-199858 drift down (`R/wow-assets.md:333`) | Cosmetic, back every year, outside every total (`D/owner-forks.md#decided-ground-rules-2026-12-01`) |
| 18 | **Night Watch Feats** | the counts above | a Feats-tab category with its own cosmetic title (§7.2) | 0 XP; counts toward no meta-Feat |
| 19 | **The Night Log** | each claim | one page per night in the Neko Atsume spirit (`R/insaniquarium-virtual-tank.md:415`): what came, what was noted, who danced | 14 nights kept, older ones summarised as lifetime counts (NW13; §5) |

### 2.1 The night visitors and their mementos

| Visitor | Display (evidence) | Comes most when | Memento (fileID, evidence) |
|---|---|---|---|
| the White Wanderer | sea turtle, white, 2307 (A: `R/wow-assets.md:508`) | Brookwater or Saltreach is on view | giant sea turtle 201475 (GODI: `R/wow-assets.md:333`; P6) |
| a moonclaw crab | crab, dark diamond, 147042 (DB2: `:505`; P4) | decor stands on the floor | barnacle rock 201352 (`:304`) |
| a dozing murloc pup | baby murloc, pink, 15396 (DB2: `:520`; P4) | the gleaner is slotted (it naps beside it) | murloc altar 198717 (`:309`) |
| the murloc lamplighter | murloc 1079 (A: `:518`) | a freshwater chamber is on view | lantern 198327 (`:316`) |
| a deepwater hammerhead | hammerhead 2851 (A: `:511`) | Saltreach is on view | Deadmines anchor 197836 (`:293`) |
| a bubble wisp | bubble creature 378601 (GODI: `:386`; P6) | the Twilight Grotto is on view | great pearl 198719 (`:310`) |
| a passing orca, the rarest (weight ÷ 3) | orca 4591 (DB2: `:517`; P4) | Saltreach or the Tidal Court is on view | coral tube 306867 (`:307`) |

- None is in the K30 pool, so ordinary play never shows them, and either door shows all of them. A display that fails P4 or P6 shows as an icon sprite, as companions do (`D/gdd.md:528`).
- No memento is a set piece, a Find or a Heritage Reef stage, so none can complete a +5 % set (K36). Forever has no jellyfish, squid, octopus or eel display (`R/wow-assets.md:11`), so none is used. Where sibling pitches use the same IDs, the synthesis picks.

### 2.2 Night Notes and behaviours

- **A note is one hand-written line**, for example: "Raw Brilliant Smallfish sleep nose-down in the lee of the wreck." A Legend's tale names it: "Old Brightscale circles the lantern until the last bell."
- **Behaviours come from a shared set of six** motion scripts, so each species does not need its own animation: rests on the floor, shelters under decor, circles a light, rises to the surface, schools, and drifts with fins spread. They live with the swim styles (`D/gdd.md:375`). Noting a species maps it to one script, which the in-game tank then plays at server night (`C_DateAndTime.IsDayTime`: `R/forever-api.md:266`).
- **Authoring cost:** about 30 lines plus one per Legend, shipped in batches. A species without a written line is skipped, never blocked.

## 3. The night table (NW4)

Each bell, in order:
1. Bank the journal slice (NW3).
2. If the visitor pity is due (the 4th bell without a new visitor) and any remain, a new night visitor comes. Otherwise, if the note pity is due (the 3rd bell without a new note) and any remain, a Night Note.
3. Otherwise draw by weight among the eligible entries: new visitor 3 · Night Note 3 · repeat visit 2 · courtship 2 · school stage 2 · run 1 · vignette 1 · bottle 1. Entries that are capped, done or impossible drop out.
4. If nothing is eligible, a dream.

- **Pace.** A full week (12 bells) brings at least 3 new visitors while any remain, so all 7 come within 3 full weeks. It brings about one note every 3 bells while species lack them (a visitor's pity goes first when both are due). The Bloom's stages fall at about half a week, 2, 5 and 10 full weeks.
- **Late game.** The finite entries run out, and the table settles into repeat visits, courtship, notes and tales for new catches and Legends, runs for newly charted pages, and dreams. The journal continues. The night stays interesting because the day keeps adding to it.

## 4. Ceiling maths

### 4.1 What "a normal week" is

- **Play.** 2 h a day is 14 played hours a week (`D/owner-forks.md#decided-session-length-2026-12-01`).
- **XP.** Keeper XP comes from K101's curve and the level hours (`D/keepers-path.md:76-90`). The late rates are 340 / 540 / 736 XP an hour (`:326`).
- **Wayfarer and direct XP.** The bank takes in 745 / 585 / 430 XP a week in weeks 1-4 / 5-12 / later (`D/keepers-path.md:149`). Direct XP is all XP minus that payout.
- **Glimmer** comes from the six rows of `D/gdd.md` §6.4, integrated over each week.

### 4.2 Keeper XP, the only recurring payout

The rule: every direct XP point puts 0.1 into the journal pool, and bells move only what the pool holds. So total watch XP ≤ 0.10 × total direct XP, and at most 0.10 ÷ 1.10 = **9.1 % of all XP**, for any pattern of play and watching, at every C and level. The table shows steady weeks, playing and watching every week, in which a week's journal is 10 % of that week's direct XP.

| C | Week | Active XP | Direct XP | Watch XP (max) | Share of all XP | Catch XP (the bank's payout limit) | Bank inflow (Wayfarer + watch) |
|---|---|---|---|---|---|---|---|
| 30 (worst case) | late | 4,080 | 3,650 | 365 | 8.2 % | 1,848 | 795 |
| 40 (owner) | 1 | 7,601 | 6,856 | 686 | 8.3 % | 2,464 | 1,431 |
| 40 | 5 | 5,752 | 5,167 | 517 | 8.2 % | 2,464 | 1,102 |
| 40 | late | 4,749 | 4,319 | 432 | 8.3 % | 2,464 | 862 |
| 80 | 1 | 10,747 | 10,002 | 1,000 | 8.5 % | 4,928 | 1,745 |
| 80 | 5 | 8,380 | 7,795 | 780 | 8.5 % | 4,928 | 1,365 |
| 80 | late | 7,565 | 7,135 | 713 | 8.6 % | 4,928 | 1,143 |
| 120 | 1 | 13,859 | 13,114 | 1,311 | 8.6 % | 7,392 | 2,056 |
| 120 | 5 | 11,007 | 10,422 | 1,042 | 8.6 % | 7,392 | 1,627 |
| 120 | late | 10,299 | 9,869 | 987 | 8.7 % | 7,392 | 1,417 |

- **The bound is cumulative.** A light week after a heavy one can pay out more than 10 % of that week's own XP, but never more than 10 % of the XP that filled the pool. A trailing-window rule was rejected because 12 bells either side of a weekly reset would read the same seven days, paying 20 %.
- **Stacking with the Wayfarer bank.** The bank's own limit (payout ≤ catch XP) is far looser than 10 %, so NW3 is what binds idle XP. In every row, inflow stays below catch XP, so the bank empties within the week, and the watch builds no backlog.
- **Time to the cap.** Total XP is at most ×1.1 active XP, so the cap comes at most 25.4 / 16.3 / 12.0 played hours sooner (12.7 / 8.1 / 6.0 days at 2 h a day), out of 279.4 / 178.8 / 131.9 h. With typical Wayfarer XP it is about 23 / 15 / 11 h. K113's target 6 still holds: at least 127 days at C = 40 and 148 at C = 30, inside 120-170. At C = 120 the cap (at least 119.9 h) still comes after every one-time sink (92 h) (`D/keepers-path.md:335`).

### 4.3 Glimmer

- **Paid: 0.**
- **The one Glimmer-like value** is ≤ 3 night reveals a week (NW5). Study costs 40 × species tier, and the mythic mark 200 (K21), so 3 reveals are worth ≤ 600 Glimmer.

| C | Week 1: weekly Glimmer (600 as a share) | Week 3 | Week 9 |
|---|---|---|---|
| 40 | 13,142 (4.6 %) | 51,446 (1.2 %) | 183,202 (0.3 %) |
| 80 | 21,909 (2.7 %) | 73,744 (0.8 %) | 250,301 (0.2 %) |
| 120 | 24,647 (2.4 %) | 92,995 (0.6 %) | 256,567 (0.2 %) |

A starter tank holds tier I-II fish, so the real week-1 value is at most 240 (≤ 1.8 % at C = 40). The ray seer already reveals one trait a day (K59), so late in the game night reveals matter little.

### 4.4 Growth, breeding and collections

- **A night of care: 0 at the tuning.** A 2 h/day player feeds on every server day anyway. A player who skips days gains at most 1 of a fry's 3 days of care (K19), once per fish.
- **Moonlit spawning: 0 throughput.** The parents' rest binds (K18). It moves *when* roe appear, not *how many*.
- **Codex: 0.** No species, stars, Legends, coins, trophies or Finds. The bottle points; the catch pays as usual.
- **Feats: 0 XP,** outside every meta (§7.2).
- **Collections.** The Night section is its own finite layer, outside the Visitors' Log totals (K61) and the Codex count.

### 4.5 Totals, recurring and one-time

| Kind | Recurring (a week) | One-time (in all) |
|---|---|---|
| Keeper XP | ≤ 10 % of direct XP, cumulatively (365-987 in a steady late week) | 0 (night visitors and Feats pay none) |
| Glimmer | 0 | 0 |
| Glimmer-equivalent (reveals) | ≤ 600 | 0 |
| Growth | 0 at the tuning; ≤ 1 day of care per fish, ever | — |
| Decor | 0 | 7 mementos and the Bloom, all cosmetic |
| Codex | 0 | about 30 notes plus Legend tales (lore only) |
| Feats | 0 XP | the Night Watch category, cosmetic |

**Hard ceiling:** watch XP ≤ 10 % of direct XP for any pattern (≤ 9.1 % of all XP). Glimmer is 0, and reveals are worth ≤ 4.6 % of any week's Glimmer. Everything else is 0 or cosmetic.

### 4.6 The Insaniquarium test

- **The VT.** A screensaver session paid about 5,000-9,000 shells and could be restarted, while the one-time sinks totalled about 610,000 (`R/insaniquarium-virtual-tank.md:17-18,276`). So 70-120 sessions bought everything without play.
- **The Night Watch.** A year of screensaver with no fishing pays 0 Glimmer and 0 XP: the journal is empty without direct XP, and the bank pays only with catches. It reveals at most 3 traits a week and fills a finite cosmetic layer.
- **Light and heavy players.** The pool holds 10 % of each player's own direct XP, so the cumulative share is the same for everyone.
- **Returning players.** A claim covers only the current and the previous server week (NW12), so months away bring at most 24 bells of discoveries. A pool left unwatched is never lost. It writes out into the bank only as far as the bank's cap (K104) allows, and pays out only with catches, so there is no XP flood.

## 5. The next login: one Blizzlike summary

- **One chat line,** folded into the login ledger's line (`D/gdd.md:620`; `D/ui-style.md:324-327`), for example: "While you were away: +5 rested hours · Night Watch: 9 bells over 3 nights: the White Wanderer (new), 2 Night Notes, a courtship dance · a memento to place · journal 212 XP (Wayfarer)."
- **The ledger strip,** shown on the tank window's first open of the session, adds at most four lines: bells and nights · finds by name · a memento waiting to be placed · the journal's XP.
- **The Night Log** lives in the Codex journal's Visitors tab, as its Night section. Each night is a parchment page in `QuestFont` on `QuestBG-Parchment` (`D/ui-style.md:165`, row 23). Entries come in bell order, each with the visitor's or resident's icon (example below).
- **In game,** when the Watch view closes, the same single line prints for that watch.
- **No toast, banner, sound or window** marks anything the watch found. Night Watch Feats are marked unviewed, as Blizzard marks Legacy Challenges, and counted on the static minimap badge (`D/keepers-path.md:301`). A level-up that a later catch pays from the bank plays K111's banner as usual, because it is a catch event.
- **Never:** "you missed N nights", a reminder to watch, a countdown to the reset, or a pulse. When the Night section is empty, it shows one static line on how to watch (an inn, the lantern button), never a pop-up.

```text
Night of 3 December · 5 bells · Brookwater
First bell   Pell and Ondra danced over the gravel. Pell's Fertility shows: clutches of 5.
Second bell  A moonclaw crab picked along the floor and left a barnacle rock.
Third bell   Night Note: Raw Brilliant Smallfish sleep nose-down in the lee of the wreck.
Fourth bell  A school of fish ran for Westfall.
Fifth bell   Old Brightscale dreamt of the Elwynn falls.
Journal      +184 XP to the Wayfarer bank.
```

## 6. Anti-exploit and honesty

- **A single-player tank with honest caps.** The most a forged or edited ledger can reach is 12 bells a week, the same as leaving the screensaver on, so cheating gains nothing. Rewards are computed by the addon, never read from the ledger.
- **Clamps (NW12).**
  - Companion times are converted with the server-to-PC clock offset recorded at logout (`GetServerTime`, `time`: `R/forever-api.md:267`).
  - They must lie between `clock.lastLogout` and the login's server time (`D/gdd.md:734`).
  - They are merged with in-game watches as a union, and only the current and the previous server week count.
  - The addon reads at most 64 rows, drops malformed ones, and never raises while decoding.
  - Moving the PC clock gains nothing beyond these caps. Unlike the VT's "Bends" (`R/insaniquarium-virtual-tank.md:281`), nothing is punished; one ledger line says "some watch time could not be counted".
- **The companion never writes live data.** It writes only while WoW is closed, because SavedVariables reach disk only on logout or reload (`R/curator-addon.md:351`). After claiming, the addon empties the ledger and records `claimedThrough`, which WoW saves at logout.
- **Labelled.** Night visitors, notes, mementos, runs, the Bloom and Night Watch Feats carry a "Night Watch" line and the lantern icon `INV_Misc_Lantern_01` 134249 in their tooltips (`R/wow-assets.md:340`).
- **Off the boards.**
  - Podiums score only real-item facts (`D/gdd.md:604`), and the watch makes none.
  - Night entries stay out of HELLO's Codex count and the notable-catch feed.
  - Derbies count catches only, and the watch never changes a seed-check badge.
  - Keeper level holds at most 9.1 % watch XP and is never shown as a separate idle score.
- **AFK is not a printer (NW2).** Today, AFK time is played time (`D/gdd.md:133`), and the gleaner keeps collecting (K59). So an AFK character in town earns base production with no cap: about 7,500 Glimmer an hour at hour 120 (C = 40; 12,967 ÷ (1.5 rested × 1.15 Kinship)). Ten AFK hours are worth about 41 % of a 2 h/day fishing week (183,202 Glimmer in week 9), and 8 AFK hours a day for a week about 2.3 fishing weeks' worth. That is the Insaniquarium failure the owner named, inside today's GDD. The idle state closes it, and the Night Watch becomes the only idle path, with caps.

## 7. How it attaches to the four pillars

| Pillar | What the Night Watch adds | What it never touches |
|---|---|---|
| **Keeper level** | the journal: 1 XP per 10 direct XP, banked and paid out with catches | levels' contents, talents, milestone offers, the curve |
| **The tank** | night behaviours, school formations, the Bloom, mementos, night decor, the sky, a day of care and moonlit spawning's timing | production, capacity, chambers, companions, food, Comfort's floor and sets |
| **The Codex** | Night Notes and Legend tales on species rows, run stamps on page cards, the Visitors tab's Night section, and the bottle's pointer back to the water | species, stars, Legends, Lunkers, Finds, coins, trophies, pity |
| **Feats** | a Night Watch category with a cosmetic title | power Feats and every meta-Feat count |

### 7.2 Night Watch Feats (sample, on K103's point scale; the synthesis rescales)

| Feat | Criterion | Points |
|---|---|---|
| First Bell | ring your first bell | 1 |
| Night Visitors | 3 / all 7 night visitors | 1 / 2 |
| Night Notes | 10 / 25 notes | 1 / 2 |
| By Moonlight | a spawn finishes under the watch | 1 |
| The School Gathers | any species at stage 3 | 1 |
| Full Bloom | the Moonlit Bloom's last stage | 2 |
| Every Companion's Night | all 7 vignettes | 1 |
| Message Received | 5 bottles | 1 |

- **0 XP,** as K103 already rules for Seasons and Guild Waters (`D/keepers-path.md:315`).
- **The category's own title,** "%s the Lamplighter", comes when all of it is done. Its points show only in the category and count toward no meta-Feat, so a player who never watches can still earn every other title.

## 8. Constants (NW1-NW14)

| NW | Constant | Value (provisional) |
|---|---|---|
| NW1 | Bell | 10 watched minutes; 12 a server week (the weekly reset orders use: K29); no daily cap |
| NW2 | Idle state (amends the played clock, `D/gdd.md:133`) | WoW closed; the Watch view up; or the AFK flag on (needs client probe), else no cast, catch, movement or tank click for 15 min. The played clock pauses (production, hunger, making up, companion actions, timers) except NW8; rested accrues (K31) |
| NW3 | Journal | Every direct XP point (K28, K102, K103's paid-at-once Feats, orders; never Wayfarer payouts or the journal itself) adds 0.1 XP to the journal pool, kept in tenths. The bell numbered n in a week moves ⌈pool ÷ (13 − n)⌉ XP to the Wayfarer bank, so the 12th empties it. A slice that finds the bank at its cap (K104) stays in the pool. No cap, no decay: the pool only ever holds 10 % of XP already earned |
| NW4 | Night table | pity: a new visitor by the 4th bell without one, a new note by the 3rd. Weights: new visitor 3, note 3, repeat visit 2, courtship 2, school 2, run 1, vignette 1, bottle 1; otherwise a dream. Hash h(seed, server day, bell index) |
| NW5 | Night reveals | ≤ 3 a server week, ≤ 1 a bell; the first still-hidden trait in the §6.5 trait order; each is worth one Study (K21) |
| NW6 | Mementos | 1 in 3 per visit, guaranteed by the visitor's 3rd visit; outside Comfort's 80 % floor and every set (K36) |
| NW7 | A night of care | a server day with ≥ 1 bell and the steward slotted counts as a day of care (K5) for fry and juveniles, once per fish |
| NW8 | Moonlit spawning | watched minutes advance a running spawn's 2 played hours (K18) |
| NW9 | Moonlit Bloom | stages at 6 / 24 / 60 / 120 lifetime bells |
| NW10 | The school gathers | ≥ 3 of a Shoaling species in a chamber; 3 stages; ≤ 1 per chamber a server day |
| NW11 | The bottle | ≤ 1 a server week, after the week's 4th bell; a missing species and its waters for 3 days (K64's window); never a Legend's sign; no doubled reward |
| NW12 | Claim window | intervals inside (`lastLogout`, login]; the current and the previous server week only; ≤ 64 rows; a union with in-game watches |
| NW13 | Night Log | 14 nights kept; older ones summarised as counts |
| NW14 | Runs and vignettes | 1 run per charted page, ≤ 1 a server day; 1 vignette per companion |

## 9. Feasibility and data

- **The data path (a hypothesis for `R/companion-data-channel.md` to settle).**
  - A stub addon, `AzerothAquarium_Watch`, declares `## SavedVariables: AzerothAquariumWatchLedger` (TOC fields: `R/forever-api.md:245,327`).
  - The companion writes its file under `WTF/Account/<account>/SavedVariables/` (`R/forever-api.md:427`), only while WoW is closed.
  - At login the addon claims it and writes back `{ v = 1, claimedThrough = T }`, which WoW saves at logout.
  - The companion reads the addon's own saved file at rest for the tank and the seed. At logout the addon can write a small watch snapshot there: residents on display, chambers, met visitors, the seed and the clock offset.
- **The Watch view** reuses the tank window's renderer under the one 3D budget (K34), with the night light preset (P3).
- **Saved data,** integers only (`D/gdd.md:727`):

```lua
AzerothAquariumWatchLedger = { v = 1, claimedThrough = 0,       -- companion-owned file (hypothesis)
  watches = { { s = pcEpoch, e = pcEpoch, ch = chamberId } } }  -- ≤ 64 rows
AzerothAquariumDB.watch = { week = 0, bells = 0, lifetimeBells = 0, reveals = 0, bottleWeek = 0,
  journalTenths = 0,                                  -- the journal pool in tenths of XP (NW3)
  pity = { visitor = 0, note = 0 },                   -- shown on hover only
  notes = { [itemID] = serverDay }, tales = { [uiMapID] = serverDay },
  visitors = { [visitorId] = { n = 0, first = 0, memento = false } },
  schools = { [itemID] = 0 }, runs = { [uiMapID] = true }, vignettes = { [companionId] = true },
  log = {}, offset = 0 }                              -- 14 nights (NW13); server minus PC seconds
```

- **Probes (named, not numbered):**
  - **watch ledger:** does a stub addon's SavedVariables file, written by an outside program while WoW is closed, load at the next login and get rewritten at logout?
  - **AFK flag:** do `UnitIsAFK("player")` and `PLAYER_FLAGS_CHANGED` exist and fire in Forever? The research does not cover them.
  - **AFK logout:** does Forever log out an AFK character, in an inn or elsewhere, and when? If it does, sittings are short, which is why bells are 10 minutes.
  - **Watch view:** can a full-screen frame show over the world while AFK, out of combat?
  - P4 and P6 for the displays and fileIDs in §2.1, and P3 for the night light.
- **Build cost.** One night-table data file, about 30 note lines plus Legend tales, six shared motion scripts, seven visitor rows and seven mementos, one view mode, and a pure claim module that `make check` exercises with an injected clock.

## 10. Forks for the owner

1. **How much XP the watch may bank (NW3).**
   - **A. 1 journal XP per 10 direct XP, written out by bells through the Wayfarer bank: ≤ 9.1 % of all XP** *(recommended)*.
   - B. 0 XP: collection and story only.
   - C. 15 % (3 per 20): ≤ 13 % of all XP.
2. **AFK and the played clock (NW2; amends `D/gdd.md:133`).**
   - **A. AFK or the Watch view pauses the played clock, so the Night Watch is the only idle path** *(recommended)*.
   - B. Keep today's rule. AFK in town then earns uncapped base production, about 41 % of a fishing week per 10 AFK hours late in the game, which is the failure the owner named.
3. **The watch and the Nursery (NW7, NW8).**
   - **A. A watched day can count as a day of care, once per fish, and a spawn you started can finish under the watch** *(recommended)*.
   - B. Neither: the watch never touches the Nursery.
4. **Night visitors.**
   - **A. Idle-only (either door), in their own Night section outside the Visitors' Log totals** *(recommended)*.
   - B. Also rare in ordinary night play. They would then no longer be a watch reward.
5. **Cadence (NW1).**
   - **A. 12 bells a server week, with no daily cap** *(recommended)*.
   - B. Also at most 3 a day. That spreads the finds, but it asks for four separate days a week.

## Not taken

- **Screensaver Glimmer, motes or purses.** That is the shell printer.
- **XP per watched hour.** It would scale with AFK time instead of play.
- **Moon phases and real-night windows.** They are appointments.
- **Daily caps, consecutive-night counts and streaks.**
- **Notifications from the companion.**
- **Idle pairing, hatching, feeding or spending.**
- **The Lurker at night.** It needs clicks.
- **Night finds on guild boards.**
