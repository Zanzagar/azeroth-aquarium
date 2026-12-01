# Idle progression: the screensaver and the idle tank

Date: 2026-12-01 · Status: design addendum under owner-forks.md#decided-screensaver-idle-2026-12-01

## How to read

- **The ask.** The owner, verbatim: "Consider designing the screensaver so that it contributes reasonably and meaningfully to progression without overwhelming things (in insaniquarium, youd eventually earn so many shells as to negate the progress of earning shells otherwise). Think of fun ways we could design idle progression with this screensaver in general" (`OF:165-168`).
  - The decision `owner-forks.md#decided-screensaver-idle-2026-12-01` amends `owner-forks.md#decided-away-2026-12-01`.
  - Watched idle time may count, kept "well below active play". It favours "discovery, care and the tank coming alive over raw currency" (`OF:170-177`).
- **Basis.** An owner decision is cited by its anchor. Everything else here is **DEFAULT (unconfirmed)**, so no `Decided:` trailer may point at it (`README:8-9`). This file adds no decision anchors. Every number is provisional.
- **Inputs.** This is the synthesis of two lens pitches, Night Watch (NW) and tank-sitting (TS), and of the judge's verdict (J).
  - J says to build on Night Watch's watch and night table, and to graft in tank-sitting's sizing rule, shadow, dish and data path (`J:31`).
  - Where this file departs from J, it says so.
- **Tags.** [V] means read at the cited line; for a design file, that proves only that the file says it. [L] is a lead, and [I] is my reasoning or arithmetic.
  - Every share and hour figure is [I]. It comes from a throwaway model, kept in the scratchpad and not in the repo, that interpolates the Keeper's Path level table (`KP:78-89`), as NW's and J's models do.
- **Codes.**
  - New constants are K301-K315 (§7). Older K-codes come from the GDD (`GDD:138-209`) or the Keeper's Path (`KP:313-327`).
  - Probes are named, not numbered, because sibling drafts already collide on P23-P33 (`DS:13`). The consolidation pass numbers them.
- **Missing siblings.** `D/desktop-companion.md` and `D/feats.md` do not exist yet. So §4 lists requirements, and the Feats in §2 follow the Feats judge (FJ).

| Alias | Absolute path |
|---|---|
| OF; BR; README | /home/corey/projects/azeroth-aquarium/docs/design/owner-forks.md; /home/corey/projects/azeroth-aquarium/docs/design/brief.md; /home/corey/projects/azeroth-aquarium/docs/design/README.md |
| GDD; KP; UIS; DS | /home/corey/projects/azeroth-aquarium/docs/design/gdd.md; .../design/keepers-path.md; .../design/ui-style.md; .../design/depths-and-shores.md |
| NW; TS; J | /home/corey/projects/azeroth-aquarium/docs/design/idle/night-watch.md; .../idle/tank-sitting.md; .../idle/judge.md |
| FJ; FC | /home/corey/projects/azeroth-aquarium/docs/design/feats/judge.md; .../feats/collector.md |
| CDC; SS; CA; VT | /home/corey/projects/azeroth-aquarium/docs/research/companion-data-channel.md; .../research/in-game-second-screen.md; .../research/companion-assets.md; .../research/insaniquarium-virtual-tank.md |

## Summary

- **Idle time finds things. It does not print things.** Watching the tank rings a **bell** every 5 watched minutes, up to 12 a server week.
  - You can watch through the desktop screensaver while WoW is closed, or through the in-game Watch view in an inn or city.
  - Each bell draws one find from one **night table**. A find is one of these:
    - a night visitor and its memento;
    - a Night Note, which teaches a species a night behaviour that the live tank then plays;
    - a courtship dance, which reveals a hidden trait;
    - a shadow, which names water worth fishing.
- **The night retells the day.**
  - Every 10 XP you earn by playing puts 1 XP of **reflection** into a pool. Bells write it out.
  - Reflection pays only beside XP you earn by playing, and adds at most 15 % to it. No play, nothing.
  - The watch pays **0 Glimmer** (fork 1).
- **The hard ceiling (§1)** holds at the owner's 2 h/day tuning, and only with the AFK fix (fork 2):
  - in any week, idle adds **at most 15 %** of a normal week's progress, by construction;
  - in steady play it adds about 9 % (8.9-9.6 % at C = 30-120);
  - over an account's life it adds at most 10 %;
  - Glimmer, the Codex, growth, odds and power gain 0 %.
- **One watch, two doors, one allowance.** Both doors run one pure `Sim/Idle` module under the same caps, so a player without the companion, on any OS, loses nothing (§3). Bells are sized so that one inn sitting rings the whole week.
- **Finite, kind, never missable.**
  - Nothing expires. A skipped week costs at most 3 trait reveals, which Study and the ray seer also give. The reflection pool never lapses.
  - No streaks, daily caps, countdowns or desktop notifications.
- **One line at login (§5),** folded into the login ledger. No toast, banner or window.
- **The ledger carries time, not loot (§4, §6).** The companion writes watched intervals into an addon folder it owns (`CDC` option B). The addon recomputes everything and claims each interval once.
- **Placement (§8).**
  - The AFK pause rides on R1's ticker.
  - The Night Watch joins R8, after v1.0, with its in-game door.
  - The screensaver door follows with the companion's ledger phase, never before the in-game door.

## 1. Principles and the hard ceiling

### 1.1 Principles

1. **Bounded by construction, never by a hidden cap.**
   - The Virtual Tank's screensaver capped a session at about 5,000-9,000 shells, and the cap was hidden.
   - Sessions could be restarted without end, while the one-time sinks totalled about 610,000 shells (`VT:17-18,276`). So 70-120 sessions bought everything without play (`NW:183`). That is the failure the owner named.
   - Here every cap is visible and derives from your own play.
2. **Idle mirrors play and never replaces it.** Idle XP is a fixed fraction of the XP you earned by playing, and it pays out only while you play.
3. **Discovery over currency** (`owner-forks.md#decided-screensaver-idle-2026-12-01`, `OF:175`). The only recurring payout is XP. Everything else is a find, a moment of care or a cosmetic.
4. **One system** (`brief.md#decided-lean-progression-2026-12-01`, `BR:108-110`). Bells draw from one table and feed the four pillars: Keeper level, the tank, the Codex and Feats. No new pillar, currency or on-screen meter.
5. **Kind** (`owner-forks.md#decided-fish-care-2026-12-01`, `owner-forks.md#decided-away-2026-12-01`). Owned fish never die and nothing decays. Nothing the watch gives can be lost.
6. **WoW-shaped.** The allowance is weekly, like a raid lockout, on the reset that weekly orders use (K29; `owner-forks.md#decided-orders-cadence-2026-12-01`). There is no streak, daily cap, appointment, moon phase or "come back" prompt (`brief.md#decided-lean-progression-2026-12-01`).
7. **Fishing stays central** (`owner-forks.md#decided-beyond-fishing-2026-12-01`).
   - Finds exist only for fish you caught and pages you charted.
   - The shadow and the sky point back to the water.
   - No gamble: draws stake nothing and carry pity (`owner-forks.md#decided-ground-rules-2026-12-01`).

### 1.2 What "a normal week" is

- **Play.** 14 played hours and no idle: the 2 h/day tuning (`owner-forks.md#decided-session-length-2026-12-01`).
- **XP.** K101's curve over the level hours (`KP:78-89`), taken week by week.
  - Direct XP is all XP minus the typical Wayfarer payout: 745 / 585 / 430 a week in weeks 1-4 / weeks 5-12 / later (`KP:149`).
  - Catch XP is 14 × C × 4.4 a week (`KP:148`).
- **Glimmer.** GDD §6.4's table, integrated per week (`NW:151-155`).
- **Denominator.** Every share below is idle ÷ the normal week, with idle not included. NW and J divide by the week plus idle, so their 8.2-8.7 % reads as 8.9-9.6 % here. Their figures are not mixed in.

### 1.3 The ceiling

**In any week, idle adds at most 15 % of a normal week's progress. In steady play it adds about 9 %, and over an account's life at most 10 %.** Keeper XP is the only axis it moves by more than a few per cent. Glimmer, the Codex, growth throughput, odds and power get 0.

This holds only under fork 2 A, the AFK pause. Without it, one AFK evening in town earns uncapped base production worth 32-41 % of a week (`TS:62`; `NW:22`).

**Why it holds (K305):**
- **Inflow.** Each direct XP point (fishing and the tank: `KP:108-123`) adds 0.1 to the pool. So reflection ever written is at most 10 % of direct XP, which is at most 10 % of all normal XP.
- **Payout.** Each direct XP grant also pays reflection worth at most 15 % of that grant.
  - So in any window, reflection paid is at most 15 % of that window's direct XP, and so at most 15 % of its normal XP. That holds for any pattern of play and watching, at any C.
  - The draw is per grant, not per week, so no rule can be straddled across a reset (`NW:142`).
- **Steady play** writes 10 % and draws under 15 %, so the draw never binds. A backlog from weeks unwatched drains through the 5-point margin.
- **Departure from J.** J's ¼-of-catch drain (`J:82,129-130`) gives worst weeks of 13.0 / 16.3 / 17.9 % at C = 40 / 80 / 120, and it holds back steady XP at C ≤ 40. A drain of a fifth of catch XP never clears C = 30's backlog: 365 XP are written and at most 370 drawn a week. A draw of 15 % of direct XP is the only rule tried whose bound is the same at every C: 15 %, with modelled worst weeks of 13.4-14.4 %.

### 1.4 The proof: Keeper XP

Normal-week XP, steady reflection and its share are given for week 1, week 5 and late weeks (levels 45-50, where a week's XP is lowest).

| C | Normal week (1 / 5 / late) | Reflection, steady (1 / 5 / late) | Steady share | Worst week, after weeks unwatched | Level cap at 2 h a day: no idle → watched |
|---|---|---|---|---|---|
| 30 (worst case) | 6,680 / 5,083 / 4,080 | 593 / 450 / 365 | 8.9 % | 548 (13.4 %) | 163 → ≥ 148 days |
| **40 (owner)** | 7,601 / 5,752 / 4,749 | 686 / 517 / 432 | 9.0-9.1 % | 648 (13.6 %) | 140 → ≥ 127 days |
| **80** | 10,747 / 8,380 / 7,565 | 1,000 / 780 / 713 | 9.3-9.4 % | 1,070 (14.1 %) | 89 → ≥ 81 days |
| **120** | 13,859 / 11,007 / 10,299 | 1,311 / 1,042 / 987 | 9.5-9.6 % | 1,480 (14.4 %) | 66 → ≥ 60 days |

- **The worst week** is 15 % of a late week's direct XP. It drains a backlog after 5 or 10 unwatched weeks, and no run of the model exceeds it.
- **The level cap** moves at most 12.7 / 8.1 / 6.0 days sooner at C = 40 / 80 / 120. That stays inside K113's 120-170 days at C = 30-40 (`KP:335`). At C = 120 the cap still comes after every one-time sink: at least 119.9 h against 92 h (`GDD:358`).
- **Stacking with the Wayfarer bank.**
  - Reflection is its own balance, drawn by direct XP. The bank (K104) is drawn by catch XP, at most 1:1. Reflection takes 15 % of a grant itself, never of a Wayfarer payout, so the two never compound.
  - Catch XP stays the largest source. With reflection added, it is about 38 / 42 / 54 / 60 % of all XP at C = 30 / 40 / 80 / 120, down from 41 / 46 / 59 / 66 % (`KP:149`). Wayfarer XP is about 11 / 10 / 7 / 5 %, and reflection 8-9 %.

### 1.5 The proof: everything else

| Axis | What idle adds to a normal week | Why |
|---|---|---|
| Glimmer | 0 % recurring (fork 1) | No motes, purses, gifts or shares |
| Glimmer-equivalent | At most 3 trait reveals a week, worth at most 600 Glimmer of Study (K21). That is at most 1.8 % of week 1 at C = 40 with tier I-II fish, at most 1.2 % from week 3, and 0.3 % by week 9 | K309; `NW:149-157` |
| Growth and breeding | 0 % at the tuning. A daily feeder already earns every day of care. A night of care adds at most 1 of a fry's 3 days, once per fish. A watched spawn moves when roe appear, not how many | K310; K18-K19 |
| Rested hours | 0 %. K31 accrues exactly as it does today | — |
| Codex, Lunkers, Legends, pity, orders, power, Feat points | 0 % | §2.5 |
| Discovery | 12 draws a week from a finite layer that grows only as you fish | K303-K304 |

### 1.6 The Insaniquarium test

- **No play, nothing.** A year of screensaver with no play behind it pays 0 XP and 0 Glimmer, because the pool fills only from direct XP and pays out only beside it. It fills a finite cosmetic layer and reveals at most 3 traits a week.
- **Heavy and light players alike.** Reflection is the same fraction of every player's own play, so it can never outgrow that play.
- **Returning players.**
  - A claim counts only the current and the previous server week (K314), so months away bring at most 24 bells of finds.
  - The pool waits. It drains at no more than 15 % on top of what the player then earns.

## 2. The mechanics

### 2.1 The frame (K301, K302)

- **Two doors, one watch.**
  - **The screensaver.** Minutes count while the companion shows the tank and WoW is not running.
  - **The Watch view.** A night mode of the tank window, grown to fill the screen inside its own frame.
    - It opens from the lantern button or `/aquarium watch`, in a rest area (inn or city), out of combat and outside instances (P18).
    - It closes on Escape (through `UISpecialFrames`), on movement, combat or leaving the rest area, or from the lantern. It never takes the keyboard (`UIS:448`).
    - An option, off by default because no window opens by itself (`KP:276`), opens it when the AFK flag sets in a rest area.
  - Minutes from both doors merge per server week as a union of intervals, account-wide. Two PCs, every alt and both doors share one allowance (`NW:34`).
- **The idle state** (amends the played clock, `GDD:133`; fork 2).
  - Idle means WoW is closed, the Watch view is up, or the AFK flag is on. `UnitIsAFK("player")` and `PLAYER_FLAGS_CHANGED` are in the dump, and the read is secret during chat lockdown (`TS:71-73`).
  - While idle, the played clock pauses as a logout does: no production, hunger, making up or companion actions. Rested hours still accrue (K31).
  - If the AFK probe fails, the fallback is 15 minutes with no cast, catch, movement or tank click.
- **Night is a state, not a clock.** The watch always shows the tank at night, in its night light preset (`GDD:514`; P3). There is no real-night window and no moon phase.
- **A second-screen tank during play is played time.** This answers `SS:194`. It is the live tank on the ordinary sim, with no bells. It becomes the Watch view only through the lantern or the AFK option.

### 2.2 The chosen set

| # | Mechanic | Trigger | Reward | Cap | Pillar |
|---|---|---|---|---|---|
| 1 | **Bells and the night table** | every bell: 5 watched minutes (K303) | one find from the night table (§2.3); the bell also writes a slice of reflection | 12 a server week, no daily cap. After the 12th the tank sleeps: it swims and plays known behaviours, and known night visitors may drift past, but nothing new comes before the reset | the tank |
| 2 | **Reflection** (NW's "journal", renamed because the Codex journal is a window: `UIS:185`) | direct XP fills the pool at 1 per 10. Bell n of the week writes ⌈pool ÷ (13 − n)⌉ | Keeper XP, paid by each later direct XP grant at up to 15 % of it, on that grant's own event. A level-up it causes is therefore a play event | at most 10 % of direct XP over a lifetime, and at most 15 % of any window's direct XP. Never lapses | Keeper level |
| 3 | **Night visitors and mementos** | a draw, weighted by the chamber on view, its theme and its decor, as K30 weights visitors | a first visit logged in the Night section of the Visitors tab. One visit in 3 leaves that visitor's memento, a decor piece | 7 visitors and 7 mementos, each once; a memento is guaranteed by the 3rd visit. A new visitor is guaranteed by the 4th bell without one; that counter shows on hover only (`brief.md#decided-lean-ups-2026-12-01`). 0 XP and no Glimmer. Outside the Visitors' Log totals (K61), Comfort's 80 % floor and every set (K36) | the Codex; the tank |
| 4 | **Tonight's dish** | the player picks one unlocked food as the dish, free, in the tank window or the Watch view | the next new night visitor is the one that favours that dish, if it is still unmet. The dish chooses who; the night chooses when | changes no odds and no counts, and costs nothing, so Glimmer never buys odds (`owner-forks.md#decided-ground-rules-2026-12-01`). The rarest visitor favours no dish | the tank |
| 5 | **Night Notes and behaviours** | a draw, when a species on display has no note, or a Legend you hold has no tale | a hand-written lore line on its Codex row, and the species learns one of six shared night behaviours, which the live tank plays at server night (`C_DateAndTime.IsDayTime`) | 1 per species (about 30: `GDD:823`) and 1 tale per Legend. A note is guaranteed by the 3rd bell without one. Outside every Codex total | the Codex; the tank |
| 6 | **Courtship reveals** | a draw, when two Content adults of one species share a chamber and one has a hidden trait | the dance plays, and one trait shows: the first still hidden in §6.5's order (Growth, Bounty, Fertility, Tempo, Water affinity). Deterministic, never a roll. A mythic carrier's night glint is noted on its card | at most 3 a server week and 1 a bell, so at most 3 Studies' worth (K21) | the tank |
| 7 | **The Nursery's clocks** | (a) a server day with one bell's worth of watched minutes and the turtle steward slotted; (b) a spawn you started before you watched | (a) that day counts as a day of care (K5) for each fry and juvenile, and a growth plays on the glass; (b) watched minutes advance the spawn's 2 played hours (K18) | (a) at most once per fish, ever; the fry's own growth XP (K28) is unchanged, only its day moves; (b) never starts, pairs or hatches anything, and parents still rest 2 server days, so throughput is unchanged | the tank |
| 8 | **The shadow behind the glass** | a draw, while a lead is open: a Legend trail (K40), a rumour (K64), or a page one species short of its next star (K110) | a dim silhouette of that species passes, and the Night Log names the water | at most 1 a server day. Never a Legend's sign (`GDD:470`). No progress | the Codex |
| 9 | **The Keeper's sky and the Moonlit Bloom** | always in the watch; the Bloom grows with first-time finds | a star (131010) above the water for each Legend you hold, and a constellation for each fully charted region. No motes fall at night, so the glint reads as sky. Decor with a night form shows it: the giant clam (196998) opens and lanterns glow. A coral bed (bush coral 344225, P6) grows a stage at 1 / 8 / 20 / 35 first-time finds and glows with sparkle motes (3184514) at the last | display only. The Bloom counts finds, never bells or hours | the tank |
| 10 | **The Night Log and the Night Watch chapter** | each claim, or each closed watch | one parchment page per night; a zero-point Feats chapter with one title | 14 nights kept (K313). No Feat counts hours watched or nights in a row (`FC:72`) | Feats; the Codex |

- **The six behaviours** are shared motion scripts, filed with the swim styles (`GDD:375`), so no species needs its own animation: rest on the floor, shelter under decor, circle a light, rise to the surface, school, and drift with fins spread. Schooling is one of the six, not a separate track (`J:84`).
- **The Night Watch chapter** follows FJ's recommended option for Seasons and Guild Waters, itself still a fork: zero points, 0 XP, outside every meta-Feat and power count, with its own title (`FJ:74`).
  - Sample feats: First Bell; Night Visitors (3, then all 7); Night Notes (10, then 25); Every Memento; By Moonlight (a spawn finishes under the watch); Tonight's Guest (a visitor comes to its dish); A Legend's Tale; Full Bloom.
  - The title is "%s the Lamplighter".

### 2.3 The night table (K304)

Each bell runs these steps in order:
1. Write the bell's reflection slice (K305).
2. If the visitor pity is due and any visitor is unmet, a new night visitor comes (the dish's, if one is set). Otherwise, if the note pity is due and any note remains, a Night Note.
3. Otherwise draw among the eligible entries by weight: new visitor 3 · Night Note 3 · repeat visit 2 · courtship 2 · shadow 1. Entries that are capped, finished or impossible drop out.
4. If nothing is eligible, a dream: a story line for a named resident, keyed to its origin page and temperament ("Ondra dreamt of the Elwynn falls").

- **Deterministic.** Each draw is a pure hash h(account seed, server day, bell index) over the tank as last saved, the way rolls already hash shared facts (`GDD:224`). A reload or relog never changes a night (`NW:42`).
- **Pace.** A full week brings at least 3 new visitors while any remain, so all 7 come within 3 weeks. While species lack notes, about one bell in 3 brings a note.
- **Late game.** The table settles into repeat visits, courtship, notes and tales for new catches and Legends, shadows and dreams. The day keeps giving the night something to say (`NW:113-114`).

### 2.4 The night visitors

- **The roster.** The visitors, displays and mementos are NW §2.1's (`NW:86-97`): the White Wanderer, a moonclaw crab, a dozing murloc pup, the murloc lamplighter, a deepwater hammerhead, a bubble wisp and, rarest at a third of the usual weight, a passing orca.
- **Who sees them.** None is in the K30 pool, so ordinary play never shows them, and either door shows them all. A display that fails P4 or P6 shows as an icon sprite.
- **Holidays.** On holiday nights the visitors wear yearly cosmetic variants (`owner-forks.md#decided-ground-rules-2026-12-01`).
- **Flag for the consolidation pass.** An orca, a dark-diamond crab and a hammerhead also appear as Feats rewards (`FJ:51,121,130`). Each should have one home.

### 2.5 What the watch never does

- **Pay Glimmer** (fork 1): no motes, purses or gifts.
- **Create or settle ownership.** No fish, roe or eggs. Beyond K310, it never pairs, spawns, hatches, releases, spends or feeds. Companions likewise never pair, pick roe or spend (`GDD:528`).
- **Touch odds.** No Tide's Favor, species, star, Lunker or Legend. The dish changes who comes, never how likely anything is.
- **Gate power.** No chamber, companion, talent or power Feat needs the watch. Night entries stay out of every completion total and out of HELLO's Codex count (`NW:55`).
- **Ask for clicks.** The Lurker never comes at night.
- **Decay, expire or nag.**

### 2.6 Considered and not taken

- **TS's Glimmer share** (one hour of town production for every 7 played hours) is fork 1 C, at half size.
- **Rested by the glass** is worth 0 at the tuning (`TS:141`).
- **Counted rolls into the Visitors' Log** are replaced by the night table.
- **The steward's rounds** are not needed, because the idle clock freezes hunger.
- **NW's passing runs** are folded into the sky.
- **NW's bottle** would have been a second rumour; the shadow replaces it.
- **NW's companion vignettes** would have meant seven animations, each drawn twice.
- **The school's three stages** are folded into the behaviours.
- **Idle catches, XP per watched hour, real-night windows, daily caps, streaks and desktop toasts** are all rejected: they are the printer, the clock-in or the nag (`NW:318-327`; `TS:388-398`).

## 3. Equal access

- **Same rules, same module.** Both doors run `Sim/Idle` with the same caps and the same table. Nothing is screensaver-only (`J:103`). Night content is watch-only, and either door, on any OS, reaches all of it (fork 4).
- **One sitting fills the week.**
  - K303 sizes the bell from the AFK-logout probe, so 12 bells fit inside one in-game sitting.
  - That closes the first asymmetry. The screensaver rings bells unattended for hours, while an AFK logout could cut an inn sitting short (`J:49`).
- **The second asymmetry is a day with no login.**
  - The screensaver can credit a night of care (K310) on a day WoW never starts.
  - This is bounded at once per fish, so at most 1 of a fry's 3 days of care. A one-minute login with Feed all does the same (`TS:174-177`).
- **The third asymmetry is the spawn clock.** K310 (b) counts raw watched minutes, not bells, so a screensaver can finish a 2-hour spawn unattended where an AFK logout would cut an inn sitting short. The parents' 2-day rest binds (K18), so it changes when roe appear, never how many, and 2 played hours do the same.
- **The in-game door ships no later than the screensaver door** (§8).
- **If the companion channel fails** (no write access, or the stub never loads), the screensaver is a viewer only and says so. The Watch view carries the whole system (`NW:35`).
- **Not watching costs little and loses nothing.**
  - A player who never watches forgoes the cosmetic night layer, at most 3 reveals a week (Study and the ray seer also give them: K21, K59) and the pace of reflection.
  - Their pool waits. Whenever they do watch, it is written.

## 4. The data path

### 4.1 Assumptions

- **The rejected candidate.** Night Watch proposed a companion-owned SavedVariables file (`NW:271-274`). `CDC` §8.4 rejects it as option A (`CDC:280`):
  - the running client rewrites SavedVariables from memory at every logout, so two programs would write one file;
  - a write made while WoW runs, or one that races a launch, is lost silently.
- **This design adopts option B** (`CDC:281-287`).
- **Inbound.**
  - The companion owns the addon folder `Interface/AddOns/AzerothAquarium_Watch/`: a TOC and `Ledger.lua`.
  - It writes `Ledger.lua` atomically and keeps the TOC's `## Interface:` in step with ours.
  - The ledger holds time only: `{seq, from, to, chamber}` rows in PC time, plus the clock offset from the last export.
- **Outbound.** The export line `AzerothAquariumExport`, written at `PLAYER_LOGOUT` (`CDC:245-246`), gains a `watch` block (§4.3).
- **The claim.**
  - It runs only on an initial login (`isInitialLogin`). A `/reload` adds no time.
  - The addon accepts rows with `seq > claimedThrough`, clamps them (K314), merges them with in-game watches and applies the caps.
  - It then advances `claimedThrough`. The next export echoes it, and the companion prunes the claimed rows (`CDC:290-292`).
- **Feasibility is a hypothesis** until the probes in §4.4 pass. The Watch view needs none of this.

### 4.2 What `desktop-companion.md` must provide

1. **Watch intervals.**
   - Count minutes only while the tank is shown full-screen and `Wow.exe` is absent from the process list, which reads no memory (`CDC:268`).
   - Record the chamber on view, in PC epoch seconds.
   - Write each interval when the screensaver stops, so it is on disk before WoW can start.
2. **The ledger writer**, per option B:
   - atomic replace, at most 64 rows;
   - the folder kept out of our release package (`CDC:281`);
   - a plain viewer-only message if writing under `AddOns/` is refused (`CDC:287`).
3. **The export reader**, per `CDC` §7: full file sharing, a quiet wait, prefix and CRC checks, and the last good snapshot. It prunes rows by `claimedThrough`.
4. **The night scene:** night light, the six behaviours, the sky, night decor, the Bloom, and the seven night visitors with their mementos.
   - A public companion ships original art (`CA:21`). So each watch-only visitor needs a second, non-Blizzard drawing (`J:48`).
5. **Finds on screen** (fork 6). Two options:
   - **A.** The companion runs the same `Sim/` modules (Lua 5.1, with clock and RNG injected, as `tools/pacing.lua` runs them headless) and shows finds as they happen (`TS:359-361`). Each find is marked "settles at your next login", and the addon's claim always wins.
   - **B.** Animation only, as `CDC:269` rules, with finds shown at login.
6. **Silence:** no tray balloons, default sounds, reminders or "come back" prompts (`brief.md#decided-lean-progression-2026-12-01`).

**Needs research** (for `desktop-companion.md`):
- the screensaver's own form (`.scr` file or app);
- whether its stack can embed Lua 5.1 for fork 6 A;
- write access under `AddOns/` on a default install (Raider.IO's EPERM article: `CDC:287`);
- the two channel probes below.

### 4.3 Saved data (integers only: `GDD:727`)

```lua
-- Interface/AddOns/AzerothAquarium_Watch/Ledger.lua: written only by the companion, never by WoW (CDC option B)
AzerothAquariumWatchLedger = { v = 1, offset = 0,                    -- server minus PC seconds, from the last export
  rows = { { seq = 1, from = 0, to = 0, ch = 1 } } }                 -- <= 64 rows: time and chamber only
AzerothAquariumDB.watch = {                                          -- schema bump with migration and test
  week = 0, bells = 0, reveals = 0, newFinds = 0,                    -- this server week; lifetime first-time finds
  poolTenths = 0, reflectionTenths = 0,                              -- unwritten pool; written reflection (K305)
  claimedThrough = 0, watches = { { s = 0, e = 0 } },                -- ledger seq; this and last week's watches
  pity = { visitor = 0, note = 0 }, dish = nil,                      -- pity shows on hover only
  notes = { [itemID] = 0 }, tales = { [uiMapID] = 0 },               -- server day of each note or tale
  visitors = { [visitorId] = { n = 0, first = 0, memento = false } },
  log = {} }                                                         -- 14 nights (K313)
-- A fish's night of care (K310) is a bit in its resident flags. The export's watch block carries:
-- seed, week, bells, pity, visitors met, notes, dish, the Nursery, open leads {item, map},
-- Legends held and charted regions (the sky), claimedThrough.
```

### 4.4 Probes (named; the consolidation pass numbers them)

| Probe | Question | How | Needed by |
|---|---|---|---|
| AFK flag | Do `UnitIsAFK("player")` and `PLAYER_FLAGS_CHANGED` fire on auto-AFK and on `/afk`? Is the read secret outside chat lockdown? | a capture-probe hook (`TS:367`) | R1 (K301) |
| AFK logout | Does Forever log out an AFK character in an inn, in a city and in the open, and after how long? | stand AFK and time it (`TS:366`) | R8 (K303) |
| Watch view | Can the tank window fill the screen over the world while AFK and out of combat, without the keyboard, and stay up as the AFK flag sets? | the R8 build | R8 |
| Watch ledger | Does `AzerothAquarium_Watch/Ledger.lua` load after one client restart, and again after an edit and `/reload`? | `CDC` §9, question 5 | the screensaver door |
| Export round trip | Does `C_EncodingUtil`'s output decode on the PC: Gzip, CBOR, and one long line? | `CDC` §9, question 2 | the screensaver door |
| Displays | P3 for the night light; P4 and P6 for NW §2.1's displays and fileIDs | as in the GDD | R8 |

## 5. The login summary

It is Blizzlike (`brief.md#decided-blizzlike-ui-2026-12-01`), per `UIS:324-327`, and opens no window at login.
- **One chat line**, folded into the login ledger's (`GDD:620`), and only if a watch happened: "While you were away: +5 rested hours · Night Watch: 9 bells over 3 nights: the White Wanderer (new), 2 Night Notes, a courtship dance · a memento to place · 212 XP of reflection to come as you play."
- **The ledger strip** on the tank window's first open of the session.
  - It uses `InsetFrameTemplate3` with `GameFontHighlightSmall`, and `UIPanelHideButtonNoScripts` dismisses it.
  - Headed "Night Watch", it holds at most four lines, in this order: what needs a choice (a memento to place, roe ready), finds by name, the Nursery, reflection.
- **The Night Log** is the Night section of the Codex journal's Visitors tab (`UIS:185,239`).
  - One page per night, on `QuestBG-Parchment` in `QuestFont` (`UIS:165`, row 23).
  - Entries run in bell order, each with the visitor's or resident's icon.
- **In game**, when the Watch view closes, the same single line prints for that watch.
- **Nothing announces a find.**
  - No toast, banner, sound or window.
  - New entries are marked unviewed, as Blizzard marks Legacy challenges (`KP:301`), and counted on the static minimap badge (`UIS:56`).
  - A level-up paid by reflection plays K111's banner on the play event that paid it.
- **The lantern's tooltip** carries the only count, "Night Watch: 7 of 12 bells this week", and the pity, on hover only (`brief.md#decided-lean-ups-2026-12-01`).
- **Never** "you missed N nights", a reminder to watch, a countdown to the reset, or a pulse (`UIS:442-449`). An empty Night section shows one static line on how to watch.

```text
Night of 3 December · 5 bells · Brookwater
First bell   Pell and Ondra danced over the gravel. Pell's Fertility shows: clutches of 5.
Second bell  A moonclaw crab picked along the floor and left a barnacle rock.
Third bell   Night Note: Raw Brilliant Smallfish sleep nose-down in the lee of the wreck.
Fourth bell  A shadow passed behind the glass, heading for the waters of Elwynn Forest.
Fifth bell   Old Brightscale dreamt of the Elwynn falls.
Reflection   +184 XP written, to come as you play.
```

## 6. Anti-exploit and leaderboard honesty

- **Honest caps, nothing hidden.** It is one player's tank, so the defence is small, visible caps rather than secrecy (`TS:302`). The worst forgery pays the honest maximum:
  - a forged ledger can claim only more watched time;
  - time buys at most 12 bells a week;
  - reflection depends on play, not on time.
- **The ledger carries time, never results** (`CDC:294`). The addon computes every reward from its own logout state and seed.
- **Clamps (K314).**
  - Rows convert with the export's clock offset.
  - Only time inside (`lastLogout`, this initial login] counts, in the current and the previous server week.
  - At most 64 rows. Malformed rows are dropped, and decoding never raises.
  - Moving the PC clock gains nothing, and nothing punishes it, unlike the Virtual Tank's "Bends" (`VT:281`). One ledger line says "some watch time could not be counted".
- **Claims are idempotent.** `claimedThrough` is saved with the grant. A re-copied ledger, a second PC or a second companion claims nothing twice: intervals merge, and caps are per account (`TS:312-314`).
- **No double clock.** The screensaver counts only while WoW is closed, and the Watch view only while it is shown. A second-screen tank during play is played time.
- **Defeating AFK detection** with a mouse jiggler keeps the played clock running, as today. That falls under the honour system the boards already declare (`GDD:606`), and it never touches the watch's caps.
- **Labelled.** Night visitors, notes, mementos, the Bloom and Night Watch Feats carry a "Night Watch" tooltip line with the lantern icon `INV_Misc_Lantern_01` 134249 (`NW:217`).
- **Off the boards** (leaderboards labelled or verifiable: `owner-forks.md#decided-social-2026-12-01`).
  - Podiums score only real-item facts (`GDD:604`), and the watch makes none.
  - HELLO, BOARD, VISIT, derby and FEED messages carry nothing idle-derived. Night entries stay out of HELLO's Codex count, and derbies count only live catches.
  - The Keeper level travels in HELLO and is never ranked. Reflection is at most 9.1 % of it (of all XP, idle included), as a WoW level holds rested XP.
  - Glimmer and Visitors' Log counts are never ranked.
- **Nothing to send.** The watch needs no addon messages, so Trial and Veteran accounts lose nothing (`GDD:608`).

## 7. New constants (K301-K315)

All are DEFAULT (unconfirmed) and provisional.

| K | Constant | Value |
|---|---|---|
| K301 | Idle state (amends the played clock, `GDD:133`; fork 2) | WoW closed, the Watch view up, or the AFK flag on (`UnitIsAFK("player")` on `PLAYER_FLAGS_CHANGED`, read through `issecretvalue`). If the AFK probe fails: no cast, catch, movement or tank click for 15 min. While idle, the played clock pauses (production, hunger, making up, companion actions, timers) except for K310 (b). Rested hours accrue (K31) |
| K302 | The watch: two doors | Screensaver minutes count while the companion shows the tank and WoW is not running. Watch view minutes count while it is shown in a rest area, out of combat and outside instances. Both merge as a union of intervals per server week, account-wide. A second-screen tank during play is played time |
| K303 | Bell | 5 watched minutes, the same for both doors. If the AFK-logout probe finds a logout, the bell shortens so that 12 fit inside one in-game sitting. 12 a server week, on the weekly orders' reset (K29). No daily cap. After the 12th the tank sleeps |
| K304 | Night table | Pity: a new visitor by the 4th bell without one, otherwise a new note by the 3rd. Weights: new visitor 3, note 3, repeat visit 2, courtship 2, shadow 1; otherwise a dream. Hash h(account seed, server day, bell index) over the tank as last saved |
| K305 | Reflection | Each direct XP point (K28, K102, K103's paid-at-once Feats, orders; never Wayfarer payouts or reflection itself) adds 0.1 to the pool, kept in tenths. Bell n of a server week writes ⌈pool ÷ (13 − n)⌉ into reflection. Each later direct XP grant also pays min(reflection, 15 % of the grant); grants made by a claim pay none. No cap, no decay |
| K306 | Night visitors and mementos | 7 visitors (NW §2.1), one per bell. A memento comes on 1 visit in 3 and is guaranteed by the visitor's 3rd visit, each once. 0 XP, no gift. Outside the Visitors' Log totals (K61), Comfort's 80 % floor and every set (K36). Holiday variants are cosmetic |
| K307 | Tonight's dish | Free; any unlocked food. Six visitors each favour one of the six foods (basic food and pantry tiers 1-5: K53); the rarest favours none. The next new night visitor is the one that favours the dish, if unmet. Changes no odds or counts |
| K308 | Night Notes | 1 per species on display and 1 tale per Legend held. Each maps the species to one of six night behaviours, played at server night. Outside every Codex total |
| K309 | Courtship reveals | At most 3 a server week and 1 a bell. Reveals the first hidden trait in §6.5's order. Deterministic. Each is worth one Study (K21) |
| K310 | The Nursery's clocks | (a) A server day with at least one bell's worth of watched minutes and the steward slotted counts as a day of care (K5) for fry and juveniles, once per fish, ever. (b) Watched minutes advance a running spawn's 2 played hours (K18) |
| K311 | Shadow | Only while a lead is open (a K40 trail, a K64 rumour, or a K110 page one species short). At most 1 a server day. Names the water. Never a Legend's sign |
| K312 | Moonlit Bloom | Stages at 1 / 8 / 20 / 35 first-time night finds: a new visitor, memento, note or tale. Cosmetic. Costs Comfort like a memento |
| K313 | Night Log | 14 nights kept. Older nights are summarised as lifetime counts |
| K314 | Claim and clamps | Initial login only. Ledger rows with `seq > claimedThrough`, converted by the export's offset, inside (`lastLogout`, login], in the current and the previous server week only. At most 64 rows. Malformed rows are dropped, and decoding never raises. Merged with in-game watches |
| K315 | Night Watch Feats | A zero-point chapter with one title, 0 XP, outside every meta-Feat and power count (FJ's recommended option: `FJ:74`). No Feat counts hours watched or nights in a row |

## 8. Milestone placement

- **R1, amended (fork 2 A).**
  - K301's idle state goes into `Adapters/Ticker` with the 1 Hz ticker (`GDD:882`), because uncapped AFK production exists from R1 onward.
  - *Gate:* the AFK-flag probe; if it fails, the 15-minute fallback.
  - *Done when (client-verified):* a capture shows the played clock and production paused across an `/afk` span, then resuming.
- **R8, added: the Night Watch with its in-game door (after v1.0).**
  - *In:* `Sim/Idle` (pure, with clock and RNG injected) and the Watch view; bells, the night table and reflection; night visitors, mementos and tonight's dish; Night Notes and behaviours (about 30 lines plus Legend tales, shipped in batches); courtship reveals and the Nursery's clocks; the shadow, the sky and the Bloom; the Night Log, the chapter and the login lines.
  - A schema bump ships with its migration and test, and `tools/pacing.lua` regenerates §1.4.
  - *Depends on:* R4 (behaviours), R5 (courtship and the Nursery) and R6 (visitors and night light). It needs nothing else from R8, so it can become its own rung if R8 is full. DS already holds R9-R10 and has parked R11-R15 (`DS:567-608`).
  - *Gate:* the AFK-logout and Watch view probes; P3, P4, P6.
  - *Done when (client-verified):* the owner opens the Watch view in an inn and rings bells (debug time allowed). The capture shows the finds, reflection written and then paid by his next catches, the week's 13th bell finding nothing, and a `/reload` adding nothing.
- **The screensaver door, with the companion's ledger phase.**
  - `desktop-companion.md` is not yet written, and it owns the companion's phases. This file assumes three, named, not numbered:
    - the viewer, which reads the export;
    - the screensaver, which shows the tank while the PC idles;
    - the ledger, which writes watch intervals.
  - Only the ledger phase touches progression. It ships at R8 or later, and never before the in-game door.
  - *In:* the claim, the clamps and the export's watch block.
  - *Gate:* the watch-ledger and export round-trip probes.
  - *Done when (client-verified):*
    - with WoW closed, a screensaver session followed by a login shows its bells in the login line;
    - a re-copied ledger claims nothing;
    - a row outside (`lastLogout`, login] is dropped.
- **Anchors.** Commits may cite `owner-forks.md#decided-screensaver-idle-2026-12-01` and `owner-forks.md#decided-away-2026-12-01`. Every mechanic in this file is DEFAULT until the owner rules.

## Forks for the owner

1. **What the watch pays (K305).**
   - **A. Reflection only, 0 Glimmer** *(recommended)*. You get 1 XP per 10 earned by play, at most 15 % on top in any week, and about 9 % of a normal week in steady play.
   - B. Finds, care and story only, with 0 XP.
   - C. A, plus a small Glimmer share: 1 hour of the tank's base production (no rested or Kinship) per 14 played hours, at most 1 hour a week (`J:94`).
     - With that rate's multipliers capped at ×4 ÷ (1.5 × 1.15), it stays at or below 4.1 % of tank income and brings the one-time finish 1.8-2.2 h sooner.
     - The C = 120 finish (46 days) already sits on the 1.5-month floor (`GDD:358`; `owner-forks.md#decided-session-length-2026-12-01`).
2. **AFK and the played clock (K301; amends `GDD:133`).**
   - **A. AFK anywhere, or the Watch view, pauses the played clock, so the watch is the only idle path** *(recommended)*. Play at the keyboard in town still earns base production (`TS:268`). §1's ceiling holds only under A.
   - B. Keep today's rule.
     - One AFK evening in town then earns uncapped base production, 32-41 % of a week (`TS:62`; `NW:22`), which is the failure the owner named.
     - The Watch view would also cost the production that plain AFK keeps.
3. **The watch and the Nursery (K310).**
   - **A. A watched day can count as a day of care, once per fish, and watched minutes advance a running spawn** *(recommended)*. 0 throughput at the tuning.
   - B. Neither: the watch never touches the Nursery.
4. **Night visitors (K306).**
   - **A. Watch-only, through either door, in their own Night section outside every total** *(recommended)*.
   - B. Also rare in ordinary night play. They would then stop being a watch reward.
5. **Cadence (K303).**
   - **A. 12 bells a server week, no daily cap, sized so one in-game sitting rings them all** *(recommended)*. A skipped week costs at most 3 reveals.
   - B. A, and unrung bells carry over one week, like the banked daily order (`owner-forks.md#decided-orders-cadence-2026-12-01`).
   - C. Also at most 3 bells a server day. Finds spread out, but a full week takes four sittings.
6. **What the screensaver shows (§4.2, item 5).**
   - **A. The companion runs the same `Sim/` code and shows finds as they happen, marked "settles at your next login"** *(recommended, if `desktop-companion.md` finds a Lua 5.1 runtime for its stack)*.
   - B. Animation only (`CDC:269`). The screensaver shows the tank, and finds appear in the Night Log at login.
