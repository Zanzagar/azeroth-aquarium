# Idle progression: the screensaver and the idle tank

Date: 2026-12-01; the AFK choice 2026-12-07 · Status: design addendum under owner-forks.md#decided-screensaver-idle-2026-12-01 and owner-forks.md#decided-afk-choice-2026-12-07; placement amended by owner-forks.md#decided-asap-companion-2026-12-07 (asap-plan.md)

## How to read

- **The ask.** The owner, verbatim: "Consider designing the screensaver so that it contributes reasonably and meaningfully to progression without overwhelming things (in insaniquarium, youd eventually earn so many shells as to negate the progress of earning shells otherwise). Think of fun ways we could design idle progression with this screensaver in general" (`owner-forks.md#decided-screensaver-idle-2026-12-01`).
  - The decision `owner-forks.md#decided-screensaver-idle-2026-12-01` amends `owner-forks.md#decided-away-2026-12-01`.
  - Watched idle time may count, kept "well below active play". It favours "discovery, care and the tank coming alive over raw currency" (`owner-forks.md#decided-screensaver-idle-2026-12-01`).
- **The AFK ask (round 3).** The owner, verbatim: "Allow the option to pause or switch to a virtual tank type mode (like the screensaver in insaniquarium). Ill let you work out the functionality/toggle kinks." (`owner-forks.md#decided-afk-choice-2026-12-07`). §2.1 works out the kinks.
- **Basis.** An owner decision is cited by its anchor. Everything else here is **DEFAULT (unconfirmed)**, so no `Decided:` trailer may point at it (`README:8-9`). This file adds no decision anchors. Every number is provisional.
- **Inputs.** This is the synthesis of two lens pitches, Night Watch (NW) and tank-sitting (TS), and of the judge's verdict (J).
  - J says to build on Night Watch's watch and night table, and to graft in tank-sitting's sizing rule, shadow, dish and data path (`J:31`).
  - Where this file departs from J, it says so.
- **Tags.** [V] means read at the cited line; for a design file, that proves only that the file says it. [L] is a lead, and [I] is my reasoning or arithmetic.
  - Every share and hour figure is [I]. It comes from a throwaway model, kept in the scratchpad and not in the repo, that interpolates the Keeper's Path level table (`KP:78-89`), as NW's and J's models do.
- **Codes.**
  - New constants are K301-K315 (§7). Older K-codes come from the GDD (`GDD:138-209`) or the Keeper's Path (`KP:313-327`).
  - Its probes are P33-P37 (consolidation.md §4.2).
- **Siblings.** desktop-companion.md answers §4.2's requirements; feats.md §3.9 holds the Night Watch chapter.

| Alias | Absolute path |
|---|---|
| OF; BR; README | /home/corey/projects/azeroth-aquarium/docs/design/owner-forks.md; /home/corey/projects/azeroth-aquarium/docs/design/brief.md; /home/corey/projects/azeroth-aquarium/docs/design/README.md |
| GDD; KP; UIS; DS | /home/corey/projects/azeroth-aquarium/docs/design/gdd.md; .../design/keepers-path.md; .../design/ui-style.md; .../design/depths-and-shores.md |
| NW; TS; J | /home/corey/projects/azeroth-aquarium/docs/design/idle/night-watch.md; .../idle/tank-sitting.md; .../idle/judge.md |
| FJ; FC | /home/corey/projects/azeroth-aquarium/docs/design/feats/judge.md; .../feats/collector.md |
| CDC; SS; CA; VT | /home/corey/projects/azeroth-aquarium/docs/research/companion-data-channel.md; .../research/in-game-second-screen.md; .../research/companion-assets.md; .../research/insaniquarium-virtual-tank.md |
| FA; UI | ForeverAPI's docs @ d7ba56e, its probe of build 70862: /home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/docs; Blizzard's Forever UI source @ d9c22e3, build 71139: /home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns |
| DUMP; CHK | the client dump (build 70862): /home/corey/projects/azeroth-aquarium/tools/forever_globals.lua; the idle checker: /home/corey/projects/azeroth-aquarium/docs/design/checks/idle-progression.md |

Aliases are local to this doc. Lines of gdd.md (GDD), keepers-path.md (KP) and ui-style.md (UIS) are as of commit `f53d9cc`; later edits move them.

## Summary

- **Idle time finds things. It does not print things.** Watching the tank rings a **bell** every 5 watched minutes, up to 12 a server week (24 after a skipped week: K303).
  - You can watch through the desktop screensaver while WoW is closed, or through the in-game Watch view: open it from the lantern, or let going AFK open it (§2.1).
  - Each bell draws one find from one **night table**. A find is one of these:
    - a night visitor and its memento;
    - a Night Note, which teaches a species a night behaviour that the live tank then plays;
    - a courtship dance, which reveals a hidden trait;
    - a shadow, which names water worth fishing.
- **The night retells the day.**
  - Every 10 XP you earn by playing puts 1 XP of **reflection** into a pool. Bells write it out.
  - Reflection pays only beside XP you earn by playing, and adds at most 15 % to it. No play, nothing.
  - The watch pays **0 Glimmer** (fork 1).
- **The hard ceiling (§1)** holds at the owner's 2 h/day tuning, because AFK never runs the played clock (`owner-forks.md#decided-afk-choice-2026-12-07`):
  - in any week, idle adds **at most 15 %** of a normal week's progress, by construction;
  - in steady play it adds about 9 % (8.9-9.6 % at C = 30-120);
  - over an account's life it adds at most 10 %;
  - Glimmer, the Codex, growth, odds and power gain 0 % directly; level rewards come up to 12.8 / 8.3 / 6.2 days sooner at C = 40 / 80 / 120 [I].
- **One watch, two doors, one allowance.** Both doors run one pure `Sim/Idle` module under the same caps, so a player without the companion, on any OS, loses nothing (§3). Bells are sized so that one in-game sitting rings the whole week.
- **AFK: pause or keep watch (§2.1).** One setting, "When AFK", picks what going AFK does.
  - *Pause the tank*, the default, freezes it as a logout does.
  - *Keep watch* opens the Watch view, the in-game screensaver, under the same caps.
  - Neither runs production, hunger, companions or breeding's played hours.
- **Finite, kind, never missable.**
  - Nothing you have found expires. A skipped week costs nothing: its 12 bells and 3 reveals carry over to the next week (K303, K309). The reflection pool never lapses.
  - No streaks, daily caps, countdowns or desktop notifications.
- **One line at login (§5),** folded into the login ledger. No toast, banner or window.
- **The watch log carries time, not loot (§4, §6).** The companion writes watched intervals into an addon folder it owns (`CDC` option B). The addon recomputes everything and claims each interval once.
- **Placement (§8).** The AFK pause and the AFK choice come first, display-only, in W1: Keep watch opens the Watch view, which rings nothing yet, and R1's ticker reads W1's `Sim/Away`. The Night Watch's rewards come in W2, right after R2, with its in-game door. The night roster, notes and courtship join in R10 (Night Watch II) once R6 has landed, and the screensaver door comes with R10 too: the companion's watch log, never before the in-game door (Q4's default: the watch log comes with R10).

## 1. Principles and the hard ceiling

### 1.1 Principles

1. **Bounded by construction, never by a hidden cap.**
   - The Virtual Tank's screensaver capped a session at about 5,000-9,000 shells, and the cap was hidden.
   - Sessions could be restarted without end, while the one-time sinks totalled about 610,000 shells (`VT:17-18,276`). So 70-120 sessions bought everything without play (`NW:183`). That is the failure the owner named.
   - Here every cap is visible and derives from your own play.
2. **Idle mirrors play and never replaces it.** Idle XP is a fixed fraction of the XP you earned by playing, and it pays out only while you play.
3. **Discovery over currency** (`owner-forks.md#decided-screensaver-idle-2026-12-01`). The only recurring payout is XP. Everything else is a find, a moment of care or a cosmetic.
4. **One system** (`brief.md#decided-lean-progression-2026-12-01`). Bells draw from one table and feed the four pillars: Keeper level, the tank, the Codex and Feats. No new pillar, currency or on-screen meter.
5. **Kind** (`owner-forks.md#decided-fish-care-2026-12-01`, `owner-forks.md#decided-away-2026-12-01`). Owned fish never die and nothing decays. Nothing the watch gives can be lost.
6. **WoW-shaped.** The allowance is weekly, like a raid lockout, on the reset that weekly orders use (K29; `owner-forks.md#decided-orders-cadence-2026-12-01`). No daily login reward, streak or appointment. The banked daily order is decided (`owner-forks.md#decided-orders-cadence-2026-12-01`). Breeding's clocks and the ray seer count played hours, and AFK or watch time is never played (K5, K18, K19, K59; `owner-forks.md#decided-played-hour-breeding-2026-12-07`). The server-day clocks left are the respec fee's fall over 30 days (K55) and the Wildborn echo's 30 days (K45). The watch has no daily cap, moon phase or "come back" prompt (`brief.md#decided-lean-progression-2026-12-01`).
7. **Fishing stays central** (`owner-forks.md#decided-beyond-fishing-2026-12-01`).
   - Finds exist only for fish you caught and pages you charted.
   - The shadow and the sky point back to the water.
   - No gamble: draws stake nothing and carry pity (`owner-forks.md#decided-ground-rules-2026-12-01`).

### 1.2 What "a normal week" is

- **Play.** 14 played hours and no idle: the 2 h/day tuning (`owner-forks.md#decided-session-length-2026-12-01`).
- **XP.** K101's curve over the level hours (`KP:78-89`), taken week by week.
  - Direct XP is all XP minus the typical Wayfarer payout: 695 / 535 / 400 a week in weeks 1-4 / weeks 5-12 / later (KP §3.3 after consolidation D9).
    - A cooked fish dish's banked XP (cut by consolidation D9) leaves both all XP and the payout, so direct XP barely moves [I]; §1.4 is regenerated with KP's tables (consolidation D57).
  - Catch XP is 14 × C × 4.4 a week (`KP:148`).
- **Glimmer.** GDD §6.4's table, integrated per week (`NW:151-155`).
- **Denominator.** Every share below is idle ÷ the normal week, with idle not included. NW and J divide by the week plus idle, so their 8.2-8.7 % reads as 8.9-9.6 % here. Their figures are not mixed in.

### 1.3 The ceiling

**In any week, idle adds at most 15 % of a normal week's progress. In steady play it adds about 9 %, and over an account's life at most 10 %.** Keeper XP is the only axis it moves by more than a few per cent. Glimmer, the Codex, growth throughput, odds and power get 0 directly; level rewards come up to 12.8 / 8.3 / 6.2 days sooner at C = 40 / 80 / 120 [I].

This holds because AFK never runs the played clock: it pauses the tank or keeps watch under these caps, as the player chooses (§2.1; `owner-forks.md#decided-afk-choice-2026-12-07`). Under the approved GDD's rule, one AFK evening in town earned uncapped base production worth 32-41 % of a week (`TS:62`; `NW:22`).

**Why it holds (K305):**
- **Inflow.** Each direct XP point (fishing and the tank: `KP:108-123`) adds 0.1 to the pool. So reflection ever written is at most 10 % of direct XP, which is at most 10 % of all normal XP.
- **Payout.** Each direct XP grant also pays reflection worth at most 15 % of that grant.
  - So in any window, reflection paid is at most 15 % of that window's direct XP, and so at most 15 % of its normal XP. That holds for any pattern of play and watching, at any C.
  - The draw is per grant, not per week, so no rule can be straddled across a reset (`NW:142`).
- **Steady play** writes 10 % and draws under 15 %, so the draw never binds. A backlog from weeks unwatched drains through the 5-point margin.
- **Departure from J.** J's ¼-of-catch drain (`J:82,129-130`) gives worst weeks of 13.0 / 16.3 / 17.9 % at C = 40 / 80 / 120, and it holds back steady XP at C ≤ 40. A drain of a fifth of catch XP never clears C = 30's backlog: 365 XP are written and at most 370 drawn a week. A draw of 15 % of direct XP is the only rule tried whose bound is the same at every C: 15 %, with modelled worst weeks of 13.4-14.4 %.

### 1.4 The proof: Keeper XP

Normal-week XP, steady reflection and its share are given for week 1, week 5 and late weeks (levels 45-50, where a week's XP is lowest). The figures use K101's curve and predate the dish cut (§1.2).

| C | Normal week (1 / 5 / late) | Reflection, steady (1 / 5 / late) | Steady share | Worst week, after weeks unwatched | Level cap at 2 h a day: no idle → watched |
|---|---|---|---|---|---|
| 30 (worst case) | 6,680 / 5,083 / 4,080 | 593 / 450 / 365 | 8.9 % | 548 (13.4 %) | 163 → ≥ 148 days |
| **40 (owner)** | 7,601 / 5,752 / 4,749 | 686 / 517 / 432 | 9.0-9.1 % | 648 (13.6 %) | 140 → ≥ 126.9 days |
| **80** | 10,747 / 8,380 / 7,565 | 1,000 / 780 / 713 | 9.3-9.4 % | 1,070 (14.1 %) | 89 → ≥ 81 days |
| **120** | 13,859 / 11,007 / 10,299 | 1,311 / 1,042 / 987 | 9.5-9.6 % | 1,480 (14.4 %) | 66 → ≥ 59.8 days |

- **The worst week** is 15 % of a late week's direct XP. It drains a backlog after 5 or 10 unwatched weeks, and no run of the model exceeds it.
- **The level cap** moves at most 12.8 / 8.3 / 6.2 days sooner at C = 40 / 80 / 120 [I]. That stays inside K113's 120-170 days at C = 30-40 (`KP:335`). At C = 120 the cap still comes after every one-time sink: at least 119.5 h against 92 h (`GDD:358`).
- **Stacking with the Wayfarer bank.**
  - Reflection is its own balance, drawn by direct XP. The bank (K104) is drawn by catch XP, at most 1:1. Reflection takes 15 % of a grant itself, never of a Wayfarer payout, so the two never compound.
  - Catch XP stays the largest source. With reflection added, it is about 38 / 42 / 54 / 60 % of all XP at C = 30 / 40 / 80 / 120, down from 41 / 46 / 59 / 66 % (`KP:149`). Wayfarer XP is about 11 / 10 / 7 / 5 %, and reflection 8-9 %.
  - One tooltip line, one trip clause and one login clause show both pools; each keeps its own draw (K305 here, K104 in keepers-path.md).

### 1.5 The proof: everything else

| Axis | What idle adds to a normal week | Why |
|---|---|---|
| Glimmer | 0 % (fork 1 A); level purses may arrive sooner | No motes, purses, gifts or shares |
| Glimmer-equivalent | Never more than 3 trait reveals for each week that passes, and at most 6 in any one week, since unused ones carry over a week. Three are worth at most 600 Glimmer of Study (K21). That is at most 1.8 % of week 1 at C = 40 with tier I-II fish, at most 1.2 % from week 3, and 0.3 % by week 9. A 6-reveal week at most doubles its own share | K309; `NW:149-157` |
| Growth and breeding | 0 %: the watch never touches the Nursery (K310 is cut) | — |
| Rested hours | 0 %. K31 accrues exactly as it does today | — |
| Codex, Lunkers, Legends, pity, orders, power, Feat points | 0 % directly; level rewards come up to 12.8 / 8.3 / 6.2 days sooner at C = 40 / 80 / 120 [I] | §2.5 |
| Discovery | 12 draws a week from a finite layer that grows only as you fish | K303-K304 |

### 1.6 The Insaniquarium test

- **No play, nothing.** A year of screensaver with no play behind it pays 0 XP and 0 Glimmer, because the pool fills only from direct XP and pays out only beside it. It fills a finite cosmetic layer and reveals at most 3 traits for each week that passes.
- **Heavy and light players alike.** Reflection is the same fraction of every player's own play, so it can never outgrow that play.
- **Returning players.**
  - A claim counts only the current and the previous server week (K314), so older watching is dropped and months away bring at most 36 bells of finds: 24 in the previous week, carry-over included, and 12 in this one [I].
  - The night table's finds wait, and so does the pool. It drains at no more than 15 % on top of what the player then earns.

## 2. The mechanics

### 2.1 The frame (K301, K302)

- **Two doors, one watch.**
  - **The screensaver.** Minutes count while the companion shows the tank and WoW is not running.
  - **The Watch view,** the in-game screensaver: a night mode of the tank window, grown to fill the screen inside its own frame (`UIS` §2, the row "Watch view and its lantern", added by `owner-forks.md#decided-ui-style-amendments-2026-12-07`).
    - It opens from the lantern button, from `/aquarium watch`, or by going AFK when the AFK choice is Keep watch (below). It needs only to be out of combat and outside instances (P18).
    - It draws below Blizzard's dialogs, so an invite, a ready check or the 20-second logout countdown shows over it. Blizzard's popups take the `DIALOG` strata (`UI/Blizzard_StaticPopup/StaticPopup.lua:908-910`), and `PLAYER_CAMPING` raises the countdown (`UI/Blizzard_Game/Shared/EventRouting.lua:60`, `EventImplementation.lua:160-162`; `UI/Blizzard_StaticPopup_Game/GameDialogDefs.lua:245-258`) [V]. It never takes the keyboard (`UIS:448`).
    - It closes on Escape (through `UISpecialFrames`), from the lantern, on movement (`PLAYER_STARTED_MOVING`: `FA/events.md:1387`), a cast or a catch, on combat or an instance, and when the AFK flag clears. The tank window then goes back to where it was.
  - Minutes from both doors merge per server week as a union of intervals, account-wide. Two PCs, every alt and both doors share one allowance (`NW:34`).
- **The idle state: AFK pauses or keeps watch** (amends the played clock, gdd.md §5; `owner-forks.md#decided-afk-choice-2026-12-07`; K301).
  - You are idle while WoW is closed, while the Watch view is up, or while you are AFK. Idle time never runs the tank on the played clock. One setting picks what going AFK shows.
  - **Detection.**
    - The flag is `UnitIsAFK("player")`, read at login and on each `PLAYER_FLAGS_CHANGED` whose unit is `"player"`; the event fires for other units too. The function is in the dump (`DUMP:45521`) and returned a boolean for `player` in and out of combat. The event registered and fired 356 times, 37 in combat (`FA/systems/Unit.md:1345-1354,2667-2672`), and Forever's own friends window listens to it (`UI/Blizzard_FriendsFrame/Camelot/FriendsFrame.lua:290,1073-1075`) [V].
    - The read is secret during chat lockdown (`UI/Blizzard_APIDocumentationGenerated/UnitDocumentation.lua:1780`) [V]. It goes through `issecretvalue`, a secret keeps the last plain answer, and the Chat restriction pauses the tank anyway (gdd.md §5) [I]. `IsChatAFK()` is a second read (`DUMP:23986`; one boolean: `FA/globals-undocumented.md:979`) [V].
    - Recheck at the idle deadline. If the flag is still secret, keep the last plain answer for pausing. Wait for a plain AFK confirmation at a player flag change, combat end or world entry before opening the view (owner, 2026-12-13).
    - **Presence wins.** A cast, catch, movement or tank click in the last 5 real minutes keeps you present, so `/afk` while you fish never pauses the tank [I].
    - **If P33 fails,** 15 real minutes with no presence count as AFK. That guess only pauses: it never opens the Watch view, because a guess must not cover the screen [I].
  - **What ends it.** The flag clears when you move or chat while the client's `autoClearAFK` is on, as it is by default (`FA/cvars.md:82`) [V]. Presence or a logout ends it too. The played clock resumes on the next tick. Combat and instances pause the tank on their own (gdd.md §5).
  - **Pause the tank** (the default).
    - The played clock stops as at a logout (gdd.md §6.11): no production or motes, no hunger or making up, and no companion action, visitor roll or timer. Breeding's played hours hold: care, growth, spawning, a parent's rest and the ray seer (`owner-forks.md#decided-played-hour-breeding-2026-12-07`).
    - Still building: rested hours, as K31 says (online only in a rest area, at the inn rate), and the calendar. Orders reset and the daily banks (K29), and the week's bells wait (K303).
    - Nothing opens, and no line prints. An open tank window keeps its fish swimming and drops nothing; its subheader reads "Paused while away" in `DISABLED_FONT_COLOR` (the `UIS` palette).
  - **Keep watch,** the owner's "virtual tank". Insaniquarium calls its mode the Virtual Tank, so the game never uses that name (AGENTS.md, IP).
    - The Watch view opens when AFK begins, and again after combat or an instance if you are still AFK. It never opens at login or after `/reload`, nor again in an AFK spell in which you closed it.
    - In W1 a boat or zeppelin loading screen can close the view without changing instances. The tank stays paused. Crossing back into the world does not reopen the view, so it can stay shut for the rest of the spell. Manual open and the usual reopening after combat or an instance remain available.
    - It is the in-game counterpart of the screensaver: one night scene, one `Sim/Idle`, one set of caps and one weekly allowance. The played clock stays paused exactly as under Pause, so production, hunger, companions and breeding's played hours hold. Only the watch runs: a bell every 5 watched minutes, each a find and a slice of reflection (§2.2-§2.3), up to 12 a server week, or 24 after a skipped one (K303).
    - It stays inside §1's bounds: 0 Glimmer, reflection only beside direct XP, so idle adds at most 15 % of any week (§1.3), and no daily cap, streak or expiry. After the week's last bell the tank sleeps, still on screen, with nothing new until the reset.
    - When it closes, its one watch line prints if a bell rang (§5). Closing the view while AFK leaves the tank paused. In particular, closing it with the lantern or close button does not count as a tank click for presence. Closing the ordinary tank does count (owner, 2026-12-13).
  - **The setting.**
    - One dropdown, "When AFK", in our Settings category (`UIS` row 27: `Settings.CreateDropdown`), offering "Pause the tank" and "Keep watch". One account-wide value, `settings.afk` (§4.3).
    - **Default: Pause the tank.** Keep watch opens a full-screen view unasked, and no window of ours opens by itself (`KP` §5.2). A player who comes back finds the game as he left it [I].
    - The lantern's tooltip names the choice, and the empty Night section says where to change it (§5). Nothing pops up to offer it (`brief.md#decided-lean-progression-2026-12-01`: no pop-up offers).
    - It comes with the Watch view in W1. Until W2 the view rings no bells, and the lantern's tooltip says Night Watch finds arrive later. If P33 failed, Keep watch is not offered (a follow-up build removes it); the lantern still opens the view by hand.
  - **Boards.** Neither choice sends anything or reaches a board. A jiggler that defeats the flag falls under the boards' honour system (§6).
  - **Probes.** P33, the flag, and P35, the view opening on the flag (W1); P34, the AFK logout, recorded from W1, which sizes the bell (K303) for W2.
- **Night is a state, not a clock.** The watch always shows the tank at night, in its night light preset (`GDD:514`; P3). There is no real-night window and no moon phase.
- **A second-screen tank during play is played time.** This answers `SS:194`. It is the live tank on the ordinary sim, with no bells. When you go AFK it pauses. Under Keep watch it becomes the Watch view, as any tank window does: full screen, closed by Escape (`UIS` row 36). Whenever the Watch view closes, the tank goes back to its pinned place, where Escape leaves it open (row 37).

### 2.2 The chosen set

| # | Mechanic | Trigger | Reward | Cap | Pillar |
|---|---|---|---|---|---|
| 1 | **Bells and the night table** | every bell: 5 watched minutes (K303) | one find from the night table (§2.3); the bell also writes a slice of reflection | 12 a server week, no daily cap; unrung bells carry over one week. After the week's last bell the tank sleeps: it swims and plays known behaviours, and known night visitors may drift past, but nothing new comes before the reset | the tank |
| 2 | **Reflection** (NW's "journal", renamed because the Codex journal is a window: `UIS:185`) | direct XP fills the pool at 1 per 10. Bell n of the week writes ⌈pool ÷ (13 − n)⌉; a carried bell past the 12th writes the whole pool, as the 12th does | Keeper XP, paid by each later direct XP grant at up to 15 % of it, on that grant's own event. A level-up it causes is therefore a play event | at most 10 % of direct XP over a lifetime, and at most 15 % of any window's direct XP. Never lapses | Keeper level |
| 3 | **Night visitors and mementos** | a draw, weighted by the chamber on view, its theme and its decor, as K30 weights visitors | a first visit logged in the Night section of the Visitors tab. One visit in 3 leaves that visitor's memento, a decor piece | the night roster (§2.4), each visitor and memento once; a memento is guaranteed by the visitor's 3rd visit. A new visitor is guaranteed by the 4th bell without one, shown on hover only (`brief.md#decided-lean-ups-2026-12-01`). 0 XP and no Glimmer. Outside the Visitors' Log totals (K61); mementos are display decor (K36) | the Codex; the tank |
| 4 | **Night Notes and behaviours** | a draw, when a species on display has no note, or a Legend you hold has no tale | a hand-written lore line on its Codex row, and the species learns one of six shared night behaviours, which the live tank plays at server night (`C_DateAndTime.IsDayTime`) | 1 per species (about 30: `GDD:823`) and 1 tale per Legend. A note is guaranteed by the 3rd bell without one. Outside every Codex total | the Codex; the tank |
| 5 | **Courtship reveals** | a draw, when two Content adults of one species share a chamber and one has a hidden trait | the dance plays, and one trait shows: the first still hidden in §6.5's order (Growth, Bounty, Fertility, Tempo, Water affinity). Deterministic, never a roll. A mythic carrier's night glint is noted on its card | at most 3 a server week and 1 a bell; unused reveals carry over one week, as bells do, so at most 6 in one week. Each is one Study's worth (K21) | the tank |
| 6 | **The shadow behind the glass** | a draw, while a lead is open: a Legend trail (K40), a rumour (K64), or a page one species short of its next star (K110) | a dim silhouette of that species passes, and the Night Log names the water | at most 3 a server week. Never a Legend's sign (`GDD:470`). No progress | the Codex |
| 7 | **The Keeper's sky and the Reef's night glow** | always in the watch; the Reef's night glow grows with first-time finds | a star (131010) above the water for each Legend you hold, and a constellation for each fully charted region. No motes fall at night, so the glint reads as sky. Decor with a night form shows it: the giant clam (196998) opens and lanterns glow. First-time night finds light the Heritage Reef at night in four steps, at 1 / 8 / 20 / 35 finds (feats.md K208); there is no second coral | display only. The glow counts finds, never bells or hours | the tank |
| 8 | **The Night Log and the Night Watch chapter** | each claim, or each closed watch | one parchment page per night; the Night Watch chapter is in feats.md §3.9 | 14 nights kept (K313). No Feat counts hours watched or nights in a row (`FC:72`) | Feats; the Codex |

- **The six behaviours** are shared motion scripts, filed with the swim styles (`GDD:375`), so no species needs its own animation: rest on the floor, shelter under decor, circle a light, rise to the surface, school, and drift with fins spread. Schooling is one of the six, not a separate track (`J:84`).
- **The Night Watch chapter** (zero points, 0 XP, its own title) is listed in feats.md §3.9. This file keeps the signals its feats read: bells rung, visitors met, notes and tales, mementos and the Reef's night glow.

### 2.3 The night table (K304)

Each bell runs these steps in order:
1. Write the bell's reflection slice (K305).
2. If the visitor pity is due and any visitor is unmet, a new night visitor comes. Otherwise, if the note pity is due and any note remains, a Night Note.
3. Otherwise draw among the eligible entries by weight: new visitor 3 · Night Note 3 · repeat visit 2 · courtship 2 · shadow 1. Entries that are capped, finished or impossible drop out.
4. If nothing is eligible, a dream: a story line for a named resident, keyed to its origin page and temperament ("Ondra dreamt of the Elwynn falls").

- **Deterministic.** Each draw is a pure hash h(account seed, server day, bell index) over the tank as last saved, the way rolls already hash shared facts (`GDD:224`). A reload or relog never changes a night (`NW:42`).
- **Pace.** A full week brings at least 3 new visitors while any remain, so the whole roster comes within 3 weeks. While species lack notes, about one bell in 3 brings a note.
- **Late game.** The table settles into repeat visits, courtship, notes and tales for new catches and Legends, shadows and dreams. The day keeps giving the night something to say (`NW:113-114`).

### 2.4 The night visitors

- **The roster** is NW §2.1's after the one-home rule (consolidation.md D3). The murloc lamplighter (murloc 1079, memento lantern 198327) and the bubble wisp (bubble creature 378601, memento great pearl 198719) stay (`NW:91`, `NW:93`). Five visitors and five mementos are re-picked from wow-assets.md rows no other doc uses (ID TBD from wow-assets.md): NW's White Wanderer 2307, moonclaw crab 147042, murloc pup 15396 and passing orca 4591 are Feats rewards; its hammerhead 2851 gives way to the Feats hammerhead visitor; and its mementos 201475, 201352, 198717, 197836 and 306867 are Reliquary pieces or Heritage Reef stages. R10 waits for the re-picks (§8).
- **Who sees them.** They are night-tagged rows of the one visitor table (gdd.md K30), drawn only during the watch, so ordinary play never shows them and either door shows them all. A display that fails P4 or P6 shows as an icon sprite.
- **Holidays.** On holiday nights the visitors wear yearly cosmetic variants (`owner-forks.md#decided-ground-rules-2026-12-01`).

### 2.5 What the watch never does

- **Pay Glimmer** (fork 1): no motes, purses or gifts.
- **Create or settle ownership.** No fish, roe or eggs. It never pairs, spawns, hatches, grows, releases, spends or feeds. Companions likewise never pair, pick roe or spend (`GDD:528`).
- **Touch odds.** No Tide's Favor, species, star, Lunker or Legend.
- **Gate power.** No chamber, companion, talent or scoring Feat needs the watch. Night entries stay out of every completion total and out of HELLO's Codex count (`NW:55`).
- **Ask for clicks.** The Lurker never comes at night.
- **Decay, expire or nag.**

### 2.6 Considered and not taken

- **TS's Glimmer share** (one hour of town production for every 7 played hours) was fork 1 C, now struck (consolidation D50).
- **Rested by the glass** is worth 0 at the tuning (`TS:141`).
- **Counted rolls into the Visitors' Log** are replaced by the night table.
- **The steward's rounds** are not needed, because the idle clock freezes hunger.
- **NW's passing runs** are folded into the sky.
- **NW's bottle** would have been a second rumour; the shadow replaces it.
- **NW's companion vignettes** would have meant seven animations, each drawn twice.
- **The school's three stages** are folded into the behaviours.
- **A rest-area gate on the Watch view** (`J:79`) is dropped. Keep watch should come on wherever a screensaver would. The bounds never depended on place, and rested hours still accrue only in a rest area (K31).
- **Keep watch as the default** would open a full-screen view unasked (§2.1).
- **Idle catches, XP per watched hour, real-night windows, daily caps, streaks and desktop toasts** are all rejected: they are the printer, the clock-in or the nag (`NW:318-327`; `TS:388-398`).

## 3. Equal access

- **Same rules, same module.** Both doors run `Sim/Idle` with the same caps and the same table. Nothing is screensaver-only (`J:103`). Night content is watch-only, and either door, on any OS, reaches all of it (fork 4).
- **One sitting fills the week.**
  - K303 sizes the bell from the AFK-logout probe, so 12 bells fit inside one in-game sitting.
  - That closes the asymmetry. The screensaver rings bells unattended for hours, while an AFK logout could cut an inn sitting short (`J:49`).
- **Keep watch makes the in-game door unattended too.** Once you are AFK, bells ring with nobody at the keyboard, as on the screensaver (§2.1) [I].
- **Neither door touches breeding.** Watch time is never played time, so no door finishes a spawn, grows a fry or rests a parent (`owner-forks.md#decided-played-hour-breeding-2026-12-07`). The idle checker's gap, a screensaver that "can finish a 2-hour spawn unattended" (`CHK`, violation 3), stays closed (consolidation D47) [I].
- **The in-game door ships no later than the screensaver door** (§8).
- **If the companion channel fails** (no write access, or the stub never loads), the screensaver is a viewer only and says so. The Watch view carries the whole system (`NW:35`).
- **Not watching costs little and loses nothing,** whichever AFK choice you keep.
  - A player who never watches forgoes the cosmetic night layer, at most 3 reveals a week (Study and the ray seer also give them: K21, K59) and the pace of reflection.
  - Their pool waits. Whenever they do watch, it is written.

## 4. The data path

### 4.1 Assumptions

- **The rejected candidate.** Night Watch proposed a companion-owned SavedVariables file (`NW:271-274`). `CDC` §8.4 rejects it as option A (`CDC:280`):
  - the running client rewrites SavedVariables from memory at every logout, so two programs would write one file;
  - a write made while WoW runs, or one that races a launch, is lost silently.
- **This design adopts option B** (`CDC:281-287`).
- **Inbound.**
  - The companion owns the addon folder `Interface/AddOns/AzerothAquarium_Watch/`: a TOC and `WatchLog.lua`.
  - It writes `WatchLog.lua` atomically and keeps the TOC's `## Interface:` in step with ours.
  - The watch log holds time only: `{seq, from, to, ch}` rows in PC time (`ch` is the chamber on view), plus the clock offset from the last export.
- **Outbound.** The export line `AzerothAquariumExport`, written at `PLAYER_LOGOUT` (`CDC:245-246`), gains a `watch` block (§4.3). That makes the line AAQ 2 (consolidation.md §4.3).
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
2. **The watch log writer**, per option B:
   - atomic replace, at most 64 rows;
   - the folder kept out of our release package (`CDC:281`);
   - a plain viewer-only message if writing under `AddOns/` is refused (`CDC:287`).
3. **The export reader**, per `CDC` §7: full file sharing, a quiet wait, prefix and CRC checks, and the last good snapshot. It prunes rows by `claimedThrough`.
4. **The night scene:** night light, the six behaviours, the sky, night decor, the Reef's night glow, and the night roster with its mementos.
   - A public companion ships original art (`CA:21`). So each watch-only visitor needs a second, non-Blizzard drawing (`J:48`).
5. **Finds on screen** (fork 6). Two options:
   - **A.** The companion runs the same `Sim/` modules (Lua 5.1, with clock and RNG injected, as `tools/pacing.lua` runs them headless) and shows finds as they happen (`TS:359-361`). Each find is marked "settles at your next login", and the addon's claim always wins.
   - **B.** Animation only, as `CDC:269` rules, with finds shown at login.
6. **Silence:** no tray balloons, default sounds, reminders or "come back" prompts (`brief.md#decided-lean-progression-2026-12-01`).

**Answered in desktop-companion.md §2-§5:**
- the screensaver's own form (`.scr` file or app);
- whether its stack can embed Lua 5.1 for fork 6 A;
- write access under `AddOns/` on a default install (Raider.IO's EPERM article: `CDC:287`);
- the two channel probes below.

### 4.3 Saved data (integers only: `GDD:727`)

```lua
-- Interface/AddOns/AzerothAquarium_Watch/WatchLog.lua: written only by the companion, never by WoW (CDC option B)
AzerothAquariumWatchLog = { v = 1, offset = 0,                       -- server minus PC seconds, from the last export
  rows = { { seq = 1, from = 0, to = 0, ch = 1 } } }                 -- <= 64 rows: time and chamber only
AzerothAquariumDB.watch = {                                          -- W2's account schema bump, with migration and test; claimedThrough arrives with R10's watch log
  week = 0, bells = 0, reveals = 0, carry = { b = 0, r = 0 },        -- this server week; bells and reveals carried in from last week (K303, K309)
  newFinds = 0, poolTenths = 0, reflectionTenths = 0,                -- lifetime first-time finds (a new visitor, memento, note or tale); unwritten pool; written reflection (K305)
  claimedThrough = 0, watches = { { s = 0, e = 0 } },                -- watch log seq; this and last week's watches
  notes = { [itemID] = 0 }, tales = { [pageId] = 0 },                -- server day of each note or tale
  visitors = { [visitorId] = { n = 0, first = 0, memento = false } },
  log = {} }                                                         -- 14 nights (K313)
AzerothAquariumDB.settings.afk = "pause"                             -- the AFK choice, "pause" or "watch" (K301); W1's bump (account 4), beside settings.sound
-- The visitor and note pity counters live in the one `pity` table, watch namespace (gdd.md §9). The export's watch block carries:
-- seed, week, bells, pity, visitors met, notes, open leads {item, page},
-- Legends held and charted regions (the sky), claimedThrough.
```

### 4.4 Probes

| Probe | Question | How | Needed by |
|---|---|---|---|
| P33 AFK flag | Do `UnitIsAFK("player")` and `PLAYER_FLAGS_CHANGED` fire on auto-AFK and on `/afk`, and clear on movement, on chat and on a Fishing cast? Is the read secret outside chat lockdown, and does `IsChatAFK()` agree? | a capture-probe hook (`TS:367`) | W1 (R1 reuses it; K301) |
| P34 AFK logout | Does Forever log out an AFK character in an inn, in a city and in the open, and after how long? | stand AFK and time it (`TS:366`) | W1 records it; W2 (K303) |
| P35 Watch view | Can the tank window fill the screen over the world while AFK and out of combat, without the keyboard, and stay up as the AFK flag sets? Does it open from `PLAYER_FLAGS_CHANGED` with no click, and stay below Blizzard's dialogs (the logout countdown shows over it)? | the W1 build | W1 |
| P37 Watch log | Does `AzerothAquarium_Watch/WatchLog.lua` load after one client restart, and again after an edit and `/reload`? | `CDC` §9, question 5 | R10, the screensaver door |
| P36 Export round trip | Does the AAQ 1 line written at logout decode on the PC? | `CDC` §9, question 2 | DC1 |
| Displays | P3 for the night light; P4 and P6 for the night roster's displays and fileIDs | as in the GDD | R10 |

## 5. The login summary

It is Blizzlike (`brief.md#decided-blizzlike-ui-2026-12-01`), per `UIS:324-327`, and opens no window at login.
- **One chat line**, folded into the login ledger's (`GDD:620`), and only if a watch happened: "While you were away: +5 rested hours · Night Watch: 9 bells over 3 nights: the murloc lamplighter (new), 2 Night Notes, a courtship dance · a memento to place · Banked: 212 XP from the night waits for your catches."
- **The login strip** (gdd.md §6.11) gains a Night Watch clause on the tank window's first open: what needs a choice (a memento to place), finds by name, banked XP. There is no second strip (consolidation D29).
- **The Night Log** is the Night section of the Codex journal's Visitors tab (`UIS:185,239`).
  - One page per night, on `QuestBG-Parchment` in `QuestFont` (`UIS:165`, row 23).
  - Entries run in bell order, each with the visitor's or resident's icon.
- **In game**, when the Watch view closes, the same single line prints for that watch.
- **Nothing announces a find.**
  - No toast, banner, sound or window.
  - New entries are marked unviewed, as Blizzard marks Legacy challenges (`KP:301`), and counted on the static minimap badge (`UIS:56`).
  - A level-up paid by reflection plays K111's banner on the play event that paid it.
- **The lantern's tooltip** carries the only count, "Night Watch: 7 of 12 bells this week", the pity, on hover only (`brief.md#decided-lean-ups-2026-12-01`), and the AFK choice ("When AFK: Pause the tank").
- **Never** "you missed N nights", a reminder to watch, a countdown to the reset, or a pulse (`UIS:442-449`). An empty Night section shows one static line on how to watch: the lantern, or "Keep watch" under "When AFK" in Options.

```text
Night of 3 December · 5 bells · Brookwater
First bell   Pell and Ondra danced over the gravel. Pell's Fertility shows: clutches of 5.
Second bell  The bubble wisp drifted up through the Grotto and left a great pearl.
Third bell   Night Note: Raw Brilliant Smallfish sleep nose-down in the lee of the wreck.
Fourth bell  A shadow passed behind the glass, heading for the waters of Elwynn Forest.
Fifth bell   Old Brightscale dreamt of the Elwynn falls.
Reflection   +184 XP written, to come as you play.
```

## 6. Anti-exploit and leaderboard honesty

- **Honest caps, nothing hidden.** It is one player's tank, so the defence is small, visible caps rather than secrecy (`TS:302`). The worst forgery pays the honest maximum:
  - a forged watch log can claim only more watched time;
  - time buys at most 12 bells a week, or 24 in a week that follows a skipped one;
  - reflection depends on play, not on time.
- **The watch log carries time, never results** (`CDC:294`). The addon computes every reward from its own logout state and seed.
- **Clamps (K314).**
  - Rows convert with the export's clock offset.
  - Only time inside (`lastLogout`, this initial login] counts, in the current and the previous server week.
  - At most 64 rows. Malformed rows are dropped, and decoding never raises.
  - Moving the PC clock gains nothing, and nothing punishes it, unlike the Virtual Tank's "Bends" (`VT:281`). One ledger line says "some watch time could not be counted".
- **Claims are idempotent.** `claimedThrough` is saved with the grant. A re-copied watch log, a second PC or a second companion claims nothing twice: intervals merge, and caps are per account (`TS:312-314`).
- **No double clock.** The screensaver counts only while WoW is closed, and the Watch view only while it is shown. A second-screen tank during play is played time. AFK time is never played time: under Pause it counts for nothing, and under Keep watch only as watch time.
- **Defeating AFK detection** with a mouse jiggler keeps the ordinary played clock running, under either choice. That falls under the honour system the boards already declare (`GDD:606`). It rings no bells, since bells need the Watch view up, and it never touches the watch's caps.
- **Labelled.** Night visitors, notes, mementos, the Reef's night glow and Night Watch Feats carry a "Night Watch" tooltip line with the lantern icon `INV_Misc_Lantern_01` 134249 (`NW:217`).
- **Off the boards** (leaderboards labelled or verifiable: `owner-forks.md#decided-social-2026-12-01`).
  - Podiums score only real-item facts (`GDD:604`), and the watch makes none.
  - HELLO, BOARD, VISIT, derby and FEED messages carry nothing idle-derived except the Keeper level and chamber tiers, which reflection can bring sooner; neither is ranked. Night entries stay out of HELLO's Codex count, and derbies count only live catches.
  - The Keeper level travels in HELLO and is never ranked. Reflection is at most 9.1 % of it (of all XP, idle included), as a WoW level holds rested XP.
  - Glimmer and Visitors' Log counts are never ranked.
- **Nothing to send.** The watch and the AFK choice need no addon messages, and none carries AFK time, so Trial and Veteran accounts lose nothing (`GDD:608`).

## 7. New constants (K301-K315)

All values are DEFAULT (unconfirmed) and provisional. Only K301's rule is decided: AFK never runs the played clock, and the player chooses what it shows (`owner-forks.md#decided-afk-choice-2026-12-07`).

| K | Constant | Value |
|---|---|---|
| K301 | Idle state and the AFK choice (amends the played clock, gdd.md §5; `owner-forks.md#decided-afk-choice-2026-12-07`) | WoW closed, the Watch view up, or AFK: the AFK flag on (`UnitIsAFK("player")` on `PLAYER_FLAGS_CHANGED` for `player`, read through `issecretvalue`; `IsChatAFK()` as a second read) with no presence (a cast, catch, movement or tank click) in the last 5 real minutes. If the AFK probe fails: no presence for 15 real minutes, and that guess only pauses. While idle, the played clock pauses (production, hunger, making up, companion actions, breeding's played hours, timers). Rested hours accrue (K31). The AFK choice, one account-wide setting from W1: Pause the tank (default) or Keep watch, which opens the Watch view when AFK begins |
| K302 | The watch: two doors | Screensaver minutes count while the companion shows the tank and WoW is not running. Watch view minutes count while it is shown, out of combat and outside instances: opened from the lantern, `/aquarium watch`, or AFK under Keep watch (K301). Both merge as a union of intervals per server week, account-wide. A second-screen tank during play is played time; on AFK it pauses or, under Keep watch, becomes the Watch view |
| K303 | Bell | 5 watched minutes, the same for both doors. If the AFK-logout probe finds a logout, the bell shortens so that 12 fit inside one in-game sitting. 12 a server week, on the weekly orders' reset (K29). No daily cap. After the week's last bell the tank sleeps. Unrung bells carry over one week, so at most 24 ring in a week that follows a skipped one |
| K304 | Night table | Pity: a new visitor by the 4th bell without one, otherwise a new note by the 3rd. Weights: new visitor 3, note 3, repeat visit 2, courtship 2, shadow 1; otherwise a dream. Hash h(account seed, server day, bell index) over the tank as last saved |
| K305 | Reflection | Each direct XP point (K28, K102, feats.md K203's paid-at-once Feats, orders; never Wayfarer payouts or reflection itself) adds 0.1 to the pool, kept in tenths. Bell n of a server week writes ⌈pool ÷ (13 − n)⌉ into reflection; a carried bell past the 12th (K303) writes the whole pool, as the 12th does. Each later direct XP grant also pays min(reflection, 15 % of the grant); grants made by a claim pay none. No cap, no decay |
| K306 | Night visitors and mementos | The night roster (§2.4): night-tagged rows of gdd.md K30, one per bell. A memento comes on 1 visit in 3 and is guaranteed by the visitor's 3rd visit, each once. 0 XP, no gift. Outside the Visitors' Log totals (K61); mementos are display decor (K36). Holiday variants are cosmetic |
| K307 | Tonight's dish | Retired: tonight's dish is cut |
| K308 | Night Notes | 1 per species on display and 1 tale per Legend held. Each maps the species to one of six night behaviours, played at server night. Outside every Codex total |
| K309 | Courtship reveals | At most 3 a server week and 1 a bell. Unused reveals carry over one week, as unrung bells do (K303), so at most 6 come in one week. Reveals the first hidden trait in §6.5's order. Deterministic. Each is worth one Study (K21) |
| K310 | The Nursery's clocks | Retired: the watch never touches the Nursery |
| K311 | Shadow | Only while a lead is open (a K40 trail, a K64 rumour, or a K110 page one species short). At most 3 a server week. Names the water. Never a Legend's sign |
| K312 | Moonlit Bloom | Retired: folded into feats.md K208 as the Reef's night glow |
| K313 | Night Log | 14 nights kept. Older nights are summarised as lifetime counts |
| K314 | Claim and clamps | Initial login only. Watch log rows with `seq > claimedThrough`, converted by the export's offset, inside (`lastLogout`, login], in the current and the previous server week only. At most 64 rows. Malformed rows are dropped, and decoding never raises. Merged with in-game watches |
| K315 | Night Watch Feats | Retired: the chapter is listed in feats.md §3.9 |

## 8. Release placement

- **W1 "Lantern" (before R1; asap-plan.md §2; `owner-forks.md#decided-asap-companion-2026-12-07`).**
  - *In:* `Sim/Away` (K301's idle state, pure, with the clock injected) and its adapter; the AFK choice in Settings
    (Pause the tank, the default, or Keep watch); the Watch view and its lantern, display-only, so no bells yet;
    "Paused while away"; the P33-P35 evidence in `capture.afk`. Account schema 4.
  - *Gate:* none to build. P33 decides whether Keep watch stays offered: if it fails, a follow-up removes it, and the
    lantern still opens the view by hand (`owner-forks.md#decided-round3-defaults-2026-12-07`).
  - *Done when (client-verified):* the owner's capture answers P33 and shows, with Keep watch chosen, the Watch view
    opening on the AFK flag with no click and closing on movement; he reports that Blizzard's popups and the logout
    countdown draw over it.
- **R1, amended (`owner-forks.md#decided-afk-choice-2026-12-07`).**
  - R1's 1 Hz ticker (`GDD:882`) reads W1's `Sim/Away` and pauses production, hunger and timers while it reports idle,
    because uncapped AFK production exists from R1 onward.
  - *Gate:* P33, answered by W1's capture; if it failed, the 15-minute fallback.
  - *Done when (client-verified):* a capture shows the played clock and production paused across an `/afk` span, then
    resuming, and running while the owner fishes under `/afk`.
- **W2: the Night Watch with its in-game door (right after R2).**
  - *In:* `Sim/Idle` (pure, with clock and RNG injected); bells (K303); the night table (K304) with the entries R1 and
    R2 can fill (dreams, and shadows on K110 pages), the rest joining as their rungs land; reflection (K305); the Night
    Log in the Codex journal; the chapter's signals; the login line, folded into R2's ledger. The Watch view starts
    ringing. A schema bump ships with its migration and test, and `tools/pacing.lua` regenerates §1.4.
  - *Depends on:* R1 (Keeper XP) and R2 (the login ledger and the Codex journal).
  - *Gate:* P34, recorded from W1, which sizes the bell (K303).
  - *Done when (client-verified):* the owner opens the Watch view in an inn and rings bells (debug time allowed). The
    capture shows the finds, reflection written and then paid by his next catches, the week's 13th bell finding
    nothing (none carried over), and a `/reload` adding nothing.
- **R10 Night Watch II, with the screensaver door (once R6 has landed, beside R7).**
  - *In:* night visitors and mementos (the night roster, §2.4); Night Notes and the six behaviours (about 30 lines plus
    Legend tales, shipped in batches); courtship reveals (K309); the Keeper's sky and the Reef's night glow.
  - *In, the screensaver door:* the companion's watch log, which comes with R10 (Q4's default, kept by
    `owner-forks.md#decided-asap-companion-2026-12-07`); the claim, the clamps and the export's watch block (AAQ 2).
    Only the watch log touches progression, and it never ships before the in-game door (W1, W2).
  - A schema bump ships with its migration and test (the night roster's fields and `watch.claimedThrough`).
  - *Depends on:* R4 (behaviours), R5 (courtship) and R6 (visitors and night light).
  - *Gate:* the night roster's five re-picked visitors and mementos in `Data/`, each citing its wow-assets.md row; P3,
    P4, P6; P37 and P36 for the screensaver door.
  - *Done when (client-verified):*
    - a watch brings a night visitor and its memento, a Night Note whose behaviour the live tank then plays at server
      night, and a courtship reveal;
    - with WoW closed, a screensaver session followed by a login shows its bells in the login line; a re-copied watch
      log claims nothing; a row outside (`lastLogout`, login] is dropped.
- **Anchors.** Commits may cite `owner-forks.md#decided-screensaver-idle-2026-12-01` and
  `owner-forks.md#decided-away-2026-12-01`; `owner-forks.md#decided-afk-choice-2026-12-07` for the AFK pause and the
  choice itself; `owner-forks.md#decided-round3-defaults-2026-12-07` for the choice's default and the detection rules
  (the 5-minute presence rule, the 15-minute fallback, one account-wide setting, no rest-area gate, no Keep watch if
  P33 fails); `owner-forks.md#decided-asap-companion-2026-12-07` for the placement of W1, W2 and R10; and
  `owner-forks.md#decided-companion-order-2026-12-07` for Q4's default that the watch log comes with R10. Every other
  mechanic in this file is DEFAULT until the owner rules.

## Forks: where each went

1. **What the watch pays (K305).** A, reflection only and 0 Glimmer, is the default (consolidation.md §7.2, V41). C is struck: it pays raw currency, and it lands the C = 120 finish on the 90 h guard (consolidation D50).
2. **AFK and the played clock (K301).** Decided (`owner-forks.md#decided-afk-choice-2026-12-07`): AFK never runs the played clock, and the player chooses Pause the tank or Keep watch, the in-game screensaver. Pause is the default (§2.1). (decided: `owner-forks.md#decided-round3-defaults-2026-12-07`) B, AFK as played time, is closed.
3. **The watch and the Nursery (K310).** B: K310 is cut, so the watch never touches the Nursery (consolidation.md §7.2, V42).
4. **Night visitors (K306).** A: they are night rows of K30, one home per creature (consolidation.md §7.2, V43).
5. **Cadence (K303).** B: unrung bells carry over one week (consolidation.md §7.2, V44). Unused reveals carry with them (K309).
6. **What the screensaver shows (§4.2, item 5).** A: the companion runs the same `Sim/` code and shows finds marked "settles at your next login". Its condition, a Lua 5.1 runtime, is reported met in desktop-companion.md §2.2 ("One rulebook") (consolidation.md §7.2, V46).
