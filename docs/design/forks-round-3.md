# Owner forks: round 3 (after the consolidation)

Date: 2026-12-01 · Status: **answered 2026-12-07**. The answers are recorded in `owner-forks.md`, round 3 (one `decided-`
anchor per question). The questions below stay as asked, and no `Decided:` trailer may point at this file.

Drawn from `consolidation.md` §7. Nine questions, then the defaults you can veto.

**How to answer.** One line is enough, for example "Q1 A, Q2 C, Q3 B, Q4 B, Q5 A, Q6 confirm, Q7 A, Q8 A, Q9 A", or
"all recommended". Name any default you veto by its V number, or one of Q4's three by name.

**How to read.**
- The numbers and letters match the docs' "(round 3, Qn)" tags. In each question the recommended option comes first,
  so the letters are not always in order. An option's *Changes* names what it rewrites; the docs' fork records
  ("Forks: where each went") change with any answer [I].
- Until you answer, the docs follow each question's interim. The defaults at the end hold now, and a veto reverts one
  (`consolidation.md` §1).
- Cites name a place that stays put when a doc is edited, never a line: a section (§), K-code, fork, rung (R), probe
  (P), feat or point milestone. Files in `docs/design/` are shortened: gdd = `gdd.md`, kp = `keepers-path.md`, feats =
  `feats.md`, ds = `depths-and-shores.md`, dc = `desktop-companion.md`, idle = `idle-progression.md`, uis =
  `ui-style.md`. D and S numbers are `consolidation.md`'s records. `doc@23fcf90` is the text committed before this
  pass, kept in git. Research files (`docs/research/`) are cited by name and section.
- Tags: [V] read at the cited place (for a design doc, that proves only what the doc says); [I] reasoning or
  arithmetic, which covers every pacing figure (stub-level at best); [L] a lead. A bare cite is [V]. A research cite
  keeps its source's tag where it is weaker. Nothing here is client-verified.
- **Answer Q1 first,** because R1 is built next and its ticker waits on it. Answer Q2 before R2's Feats and talent
  slices, and Q3 before R6. Q5 matters only if Q1 is A. The rest can come in any order (`consolidation.md` §7.4).

## Questions

### Q1. When your character is flagged AFK, should the tank pause as it does at logout?

*Why it matters.* Under the approved GDD's played clock (gdd@23fcf90 §5, Clocks), one AFK evening in town earns uncapped base
production worth 32-41 % of a normal 2 h-a-day fishing week (idle §1.3) [I]. Your idle decision bounds idle time spent watching the tank
(`owner-forks.md#decided-screensaver-idle-2026-12-01`), and whether plain AFK counts as that is the question.

- **A (recommended): yes.** AFK anywhere, or the Watch view, pauses production, hunger and companions, as a logout
  does. Rested hours still build (idle K301, §2.1). Play at the keyboard in town still earns [I]. If the AFK flag
  cannot be read (gdd P33), 15 minutes with no cast, catch, movement or tank click count as idle (idle K301).
  *Changes:* nothing; the docs already say this (gdd §5's played clock, §6.3's ticker and R1; idle §8, R1). The idle
  ceiling of 15 % a week then holds (idle Summary, §1.3).
- **B: no, keep the approved rule.** AFK time stays played time. *Changes:* the idle clause leaves gdd §5's played
  clock, §6.3's ticker and R1. The AFK flag leaves idle K301 and §2.1's idle state. Idle §8's R1 block and its Summary
  line go, and its ceiling lines are rewritten (idle Summary, §1.3). P33 drops (gdd §11; idle §4.4), and Q5's interim
  A reverts to server days (Q5 B lists the lines). *Cost:* AFK production stays uncapped, and the idle design's 15 %
  ceiling stops holding (idle §1.3) [I]. If plain AFK counts as idle time under your screensaver decision, B goes
  against that decision's bound (idle fork 2).
- Under A, a mouse jiggler defeats the pause and keeps the clock running. That stays under the boards' honour system
  (idle §6).

*Interim:* A, built in R1 behind P33 and taken out if you answer B (gdd R1). *Waits on it:* R1's ticker, and Q5's A.

### Q2. Should Feat points carry power, or should all power come from Keeper levels?

*Why it matters.* The approved Tidemark track carried the croaker companion and two talent points (gdd@23fcf90 K39),
and your fold into Feats did not say where they go (`brief.md#decided-lean-ups-2026-12-01`, item 1). The Feats and
Keeper's Path drafts recommended opposite answers (feats@23fcf90 fork 2; kp@23fcf90 fork 5).

- **C (recommended): levels hold power, Feats hold looks.** The croaker joins free at Keeper level 14 (kp K109, §4.1).
  Talent points come only from levels, 46 at the cap (kp K106). The Heritage Reef, "Aquarist" and the top title stay
  on Feat points. That leaves 19 point milestones, all looks and titles (feats K205; feats K206, retired). *Changes:*
  nothing; the docs already say this (gdd K39, K55, K59; feats Summary, §7).
- **A: Feats carry it.** The croaker comes at 200 Feat points, about day 5 at 40 catches a fishing hour (gdd's How to
  read) [I], and +1 talent point at 550 and at 950, 48 in all. That makes 22 point milestones, three of which you use
  as well as see (feats@23fcf90 §4, rungs 6, 12 and 19). *Changes:* feats K205 gains three thresholds and its §4 table
  three rows, and K206 returns. gdd K39, K55 and the croaker's gate in K59 change, with the croaker's row in gdd §6.8.
  kp K106 and K109 change, with the talent count and the croaker's level (kp §1, §4.1). So does every "(round 3, Q2)"
  line that keeps power off Feats (feats Summary, §1, §7, §11; kp §1, §4.5).
- **B: levels carry everything.** As C, but the Heritage Reef grows at each Keeper rank instead of on Feat points
  (kp@23fcf90 fork 5 A). *Changes:* feats K208 moves to the ranks (kp §4.5), and the Reef leaves the Feats lists in
  gdd K39, kp K109 and kp §1. The six point milestones that carry Reef stages (feats §4: 1, 5, 8, 12, 15 and 19) lose
  them, so the ladder needs six other headline rewards (feats Summary; feats@23fcf90 fork 4 B).

*Why C.* You named talent points among the level rewards (`brief.md#decided-level-progression-2026-12-01`). Under C,
power comes only through Keeper XP, and XP from outside fishing waits in the Wayfarer bank until your catches draw it
(kp K104). Under A, Feat points move power directly: a veteran's credit from before install reaches the croaker in
session 2 (feats@23fcf90 §4, its pacing notes). One power track also removes five special-case rules
(`consolidation.md` D5). WoW points both ways: retail achievement points cannot be spent (wow-progression-systems.md
§4.5) [L], but Forever's own Legacy Challenges pay spendable points into trees (wow-progression-systems.md Summary,
§4.5) [V/L]. *Cost:* three point milestones go, and Feats give looks only.

*Interim:* C. R2's Feats and talent slices start only after you answer (`consolidation.md` §7.4).

### Q3. Should the Depths (dungeons and bosses) ship inside v1.0, or right after it?

*Why it matters.* You approved v1.0 as R1-R7, with plain dungeon relic sets in R7
(`brief.md#decided-gdd-plan-2026-12-01`; gdd R7). The Depths were designed after that, at your ask (ds's How to read),
and their core adds a detection stack, Reliquaries, a Codex world, likenesses and liveries (ds R9).

- **B (recommended): v1.0 as you approved it; all Depths work right after, as R9.** *Changes:* nothing; the docs
  already say this (gdd K65, R7, R9; ds §7.1; feats §3.8). *Cost:* v1.0 can reach 1,355 Feat points, so the top point
  milestones must be re-spaced (feats §3.11) [I].
- **A: the Depths core in v1.0, its fishing half right after.** This was the Depths draft's pick (ds@23fcf90 fork 4 A).
  *Changes:* R6 gains likeness actors and visiting likenesses, and R7 gains the detection stack, Reliquaries and the
  Depths world, with their probes (ds@23fcf90 §7.1, R6 and R7; ds R9). The "after v1.0" clauses in gdd K65, §6.9 and
  R7 change, as do gdd R9, the Depths feats' opening rung and v1.0's Feat base (feats §3.8, §3.11), and the placement
  lines (ds §1, §7.1). v1.0 ships later [I].
- **C: everything in R7.** v1.0 waits for all of it (ds@23fcf90 fork 4 C). *Changes:* the lines A changes, and R9's
  fishing half moves into R7 as well (ds R9).

*Why B.* It keeps the plan you approved and ships v1.0 sooner. The Depths still come next. *Interim:* B. Answer before
R6 starts.

### Q4. The second-screen tank and the Windows screensaver: build them now, or after v1.0?

*Why it matters.* You asked whether both could be done (dc's opening). The in-game second screen needs only the addon.
The Windows companion is a second program, with its own builds, signing and upkeep (dc §7, Maintenance).

- **B (recommended): addon work now, Windows work after v1.0.** The span probe on a free evening, and the in-game second
  screen right after R1. The Windows viewer, the screensaver and desktop 3D after v1.0 (dc §5, Order). *Changes:*
  nothing; the docs already say this (dc fork 6; idle §8).
- **A: as B, plus the Windows viewer and screensaver as a side track during v1.0.** This was the companion draft's pick
  (dc@23fcf90 fork 6 A). *Changes:* dc §5's order line and dc fork 6, idle §8's placement line and the side track in
  `consolidation.md` §4.4. *Cost:* a second product's builds and signing share build time with R2-R7 [I].
- **C: all of it after v1.0,** the in-game second screen too. *Changes:* the span probe and the second screen move
  after v1.0 in dc §5's order line and dc fork 6, and in the side track of `consolidation.md` §4.4.
- Under every option, the watch log (a default below) comes with R10 (idle §8).

*Three defaults attached to Q4.* Each holds as stated unless you change it (`consolidation.md` §7.1, Q4).
- **Art from your WoW install (Art-3).** It stays off until you say "yes, on my PC, I accept the risk", and it never
  enters public builds or the repo (dc §4; dc fork 3). It is yours to decide because the EULA bars software that
  "reads ... information ... stored by the Platform" (dc §4). Under B it matters only after v1.0, for desktop 3D
  (dc §5, Desktop 3D).
- **Signing.** Prereleases ship unsigned with "Run anyway" steps, and we apply to SignPath Foundation, which is free
  for open source (dc fork 5). The other options were paid signing at about $9.99 a month, for the US and Canada only,
  or no signing ever (dc@23fcf90 fork 5 B and C).
- **The watch log.** It writes one small addon folder of watch times, in the WeakAuras Companion pattern, and ships
  with R10 (dc §5, The watch log). It carries a terms-of-service risk (dc §7). If you veto it, the screensaver stays a
  viewer, and the in-game Watch view carries idle play alone (dc §5).

The span probe evening will also ask you three things: which monitor runs WoW, whether Offhand is spanned today, and
whether a title bar and a drag at each launch are acceptable (dc §5, The span probe).

*Interim:* B.

### Q5. Should breeding's clocks count played hours instead of server days?

*Why it matters.* The approved GDD counts care in fed server days (gdd@23fcf90 K5, K18, K19), and your lean decision
bans timers that gate play (`brief.md#decided-lean-progression-2026-12-01`). There, a fry needs 3 fed server days:
3 days for a 2-hour-a-day player, 3 weeks for one who plays the same 14 hours in one weekly sitting [I].

- **A (recommended, if Q1 is A): played hours,** at the GDD's planning rate of 2 played hours per server day (gdd K35;
  gdd §5, Clocks). A fry becomes a juvenile after 2 played hours of care (K5), and an adult after 4 more. A parent
  rests 4 played hours, or 14 with a matched mythic pair. The ray seer reveals one trait per 2 played hours it is
  slotted. Modifiers convert at the same rate: tempo ±2 h, 2 h of growth from premium food or Swift Fry, 2 h less rest
  from Fond Parents [I]. Changing the PC clock still gains nothing, because the sim steps on played time (gdd §6.3) [I].
  *Changes:* nothing; the docs already say this (gdd K5, K18, K19, K52 and K59; kp §4.2).
- **B: keep server days, as approved,** and let the ray seer's daily reveal bank up to 3, as the daily order does
  (`owner-forks.md#decided-orders-cadence-2026-12-01`). *Changes:* the approved values return (gdd@23fcf90 K5, K18,
  K19, K52 and K59; kp@23fcf90 §4.2). A day of care is a server day with a feeding. A parent rests 2 server days, or 7
  with a matched mythic pair. A fry needs 1 day of care, then 2 more (tempo ±1). Premium food and Swift Fry give 1
  growth day, and Fond Parents 1 server day less rest. The lines that use them revert too: the bred-Legendary row,
  Tempo, Revealing, Grow, the ray seer and pantry rows, the ledger example, the day-one paragraph, the clock-exploit
  row, and R5's gate and exit (gdd §6.4, §6.5, §6.8, §6.9, §6.11, §6.12, §13 and R5); the ray seer row (feats §7); and
  the lean sentence (kp Summary; feats Summary; idle §1.1; `consolidation.md` D9).

*Why A.* The planning player keeps the same pace, and no login gate remains. It is safe only with Q1's A; otherwise AFK
time would grow fry. *Interim:* A, while Q1's interim A stands; it reverts to the approved server days if you answer Q1
B. *Depends on:* Q1.

### Q6. Confirm the five round-2 items that are still DEFAULT?

*Why it matters.* These five are the only round-2 answers still marked DEFAULT, and R3 and R7 build on them (gdd R3,
R7; gdd's "Round 2 forks: answered"). Each restates round 2's question (gdd@23fcf90, "Round 2 forks for the owner")
with its main alternative, and says where round 2 found that an option falls short of one of your decisions.
- **3 E.** A postcard, and with it a zone's theme, comes only from zones with water (gdd K65, §6.9). A dry zone still
  pays 40 XP on a first visit (kp §3.2). This narrows your decision that "visiting zones unlocks themed tank biomes and
  decor" (`owner-forks.md#decided-beyond-fishing-2026-12-01`; gdd §6.7). *Instead:* F, every zone, as the decision
  reads, each dry zone then needing a theme of its own (gdd@23fcf90 round-2 fork 3 F).
- **3 G.** If inns cannot be recognised (gdd P11), there are no rumours, labelled, and the Legend sign falls back to a
  Lunker caught on the page (gdd §6.9, Innkeepers). The same decision's "innkeepers share rumours of missing fish"
  then waits for a later P11 run (`owner-forks.md#decided-beyond-fishing-2026-12-01`; gdd@23fcf90 round-2 fork 3 G).
  *Instead:* H, the first rest each server day in an inn or city brings a rumour (gdd@23fcf90 round-2 fork 3 H). It
  keeps rumours but loses the innkeeper. A rumour for each day's first rest also rewards logging in on more days, which
  makes it a daily login reward [I]. Your lean decision bars those (`brief.md#decided-lean-progression-2026-12-01`),
  and kp §1 drops Curator's daily inn stamp on the same ground. Where P11 fails, H swaps V14's inn-visit trigger for a
  once-a-day one (gdd K64), and choosing it would amend the lean decision.
- **8 A.** Test capacity is you plus one guildmate: `/aquarium commtest` and a derby for R3, and the whisper test P20
  before R5 and R7. Rack and Hut catches are learned from logs until you reach Fishing 140 / 300 (gdd@23fcf90 round-2
  fork 8 A; gdd P8, P16, P20). *Instead:* B, you alone with a second account in a party (gdd@23fcf90 round-2 fork
  8 B). If no guildmate can help, say so.
- **9 D.** Guild boards, plus a party board for the length of a party derby (gdd §6.10). *Instead:* E, guild boards
  only, which narrows your social decision for parties (`owner-forks.md#decided-social-2026-12-01`; gdd@23fcf90
  round-2 fork 9 E).
- **11 A.** If the calendar's holiday read fails (P12), holidays use dates decoded from the client's Holidays DB2 for
  this build, re-checked each patch. If the reputation read fails (P13), reputation rewards wait, labelled "coming
  soon" (gdd@23fcf90 round-2 fork 11 A). The reputation read is now researched (instance-signals.md §6, [V] for
  ForeverAPI's probe only; gdd P13).
  *Instead:* hold v1.0 until both probes pass, or drop the failed input from v1.0, which narrows your beyond-fishing
  decision (`owner-forks.md#decided-beyond-fishing-2026-12-01`; gdd@23fcf90 round-2 fork 11 B and C).

- **Confirm all five (recommended).**
- **Or change any:** name the item, and its alternative above replaces it.

*Interim:* as listed (gdd's "Round 2 forks: answered").

### Q7. Approve these amendments to ui-style.md, the binding style guide?

*Why it matters.* ui-style.md binds every frame (`brief.md#decided-blizzlike-ui-2026-12-01`), so only you can change it.
The new docs need five kinds of change.
- **(a) Three new rows:** the goal tracker (kp §5.1, K110), the Watch view and its lantern (idle §2.1) and the pinned
  second-screen tank (dc §2.1). The pinned tank does not close on Escape; it closes from its own button. That is an
  exception to the Escape rule (uis §1, principle P6; dc §5, The second screen).
- **(b) Refreshed lines:** Tidemarks become Feats (uis "What this guide amends", item 2); "not written yet" goes (its
  item 6); the "Aquarists" tab becomes "Guildmates" (uis §3, window map); the Feats tab and its bar follow feats.md
  (uis §3, Feats tab); the talent trees become Husbandry, Angling and Aquascaping (uis §3, Talents tab; kp §4.2); the
  stall's rotation date goes (uis §3, Supply and stall; V12).
- **(c) One scope line:** ambient scene states such as tides and day and night are not UI animations under the 1.5 s
  rule (uis §6, Other rules; ds §3.2, K89).
- **(d) Probes 2, 10, 11 and 12** (uis §9) read "the owner views it and reports", because Claude may view only the two
  bench screenshots (`brief.md#decided-bench-screenshots-2026-12-01`).
- **(e) Renames:** principles "P1-P9" become "Rule 1-9" (uis §1), and priorities "P1 / P2 / P3" become "now / with
  Keeper's Path / polish" (uis §8), because "P" now means a probe (gdd §11).

- **A (recommended): approve them all.**
- **B: all but the Escape exception.** The pinned tank then closes on Escape like any window, and dc §2.1 and §5's
  second-screen exit change.
- **C: name the ones you reject** among (a), (b) except its Tidemarks line, (c) and (e). (d) and the Tidemarks line
  only bring the guide's text in line with your decisions (`brief.md#decided-bench-screenshots-2026-12-01`;
  `brief.md#decided-lean-ups-2026-12-01`, item 1).

*Interim:* ui-style.md stays as it is, and the docs cite "proposed ui-style row (round 3, Q7)".

### Q8. Which icon should Glimmer use?

*Why it matters.* Glimmer is the only currency (gdd §2.1), and its icon sits in every coin box (uis §2, row 17). Row 17
leaves the pick to you. Each candidate is a client icon, shown in game by fileID and never copied into the repo.

| Option | Icon | Cited in | A pearl, shell or coin? | Also a real item's icon? | Evidence grade | Other role in the docs? |
|---|---|---|---|---|---|---|
| **A (recommended)** | 132877 `INV_Enchant_ShardGlimmeringSmall` | uis row 17 | no | yes: an enchanting reagent (uis row 17) | DB2 (Item rows) [V] | none |
| B | 237590 `Spell_Shaman_TidalWaves` | boss-and-shore-assets.md §8.2 | no | no item uses it [V]; by its name, a shaman spell's icon | Listed only: "the file may still fail" (wow-assets.md §1.1; boss-and-shore-assets.md §8.2) | none (a Depths pitch floated it as an emblem: depths/cosmetics.md §4.5) |
| C | 4777763 `INV_MagicalFishPet` | wow-assets.md §3.3 | no | yes: Forever's Fish Bowl, item 279967, a Fishing 20 camping item (forever-fishing.md §3.3) | DB2 (wow-assets.md §3.3) | none |
| D | another in-game icon you name | — | we check | we check | we check its fileID in the client data before it enters a data file | — |

The two [V] marks read the client's Item table for this round: the `IconFileDataID` column of `Item_71139.csv`, the
wago.tools export for build 71139 that ui-style.md names as its `DB2` source.

- *Why A.* Its name matches Glimmer, and real items already use it, so it should render in this client [I]. It does not
  look like money, a pearl or a shell. *Cost:* enchanters carry a reagent with the same icon (uis row 17).
- *Not offered:* the pearls 134120 and 134122 (wow-assets.md §5, decor icons), because you ruled out a "pearls"
  currency (`owner-forks.md#decided-ground-rules-2026-12-01`); the shells 134431 and 134433 (the same list),
  Insaniquarium's currency (insaniquarium-virtual-tank.md, Summary), which the IP rule keeps out; the clam 463514
  (boss-and-shore-assets.md §8.2), which reads as a shell or a pearl; the coin 133784 (wow-assets.md §5, decor icons), which reads as
  real money [I] (row 17 keeps money frames for real coin) and is the stall's portrait candidate (uis §3, window map);
  and the lantern 134249 (wow-assets.md §5, decor icons), the Night Watch's label (idle §6).

*Interim:* A, which R1 uses (gdd R1).

### Q9. What is the top title called?

*Why it matters.* It is the title on the last point milestone, the longest Feats goal (feats §4, point milestone 19;
feats K205). The Keeper's Path left its name to you (kp@23fcf90 §4.5).

- **A (recommended): "%s the Reefwarden"** (feats §4, point milestone 19).
- **B: a name of your own.**
- *Not offered:* the Feats draft's "Tide-Crowned %s" (feats@23fcf90 fork 6 A). Round-2 fork 2 A, which you confirmed
  (`owner-forks.md#decided-ground-rules-2026-12-01`), included "the §12 Q9 trade-dress list" (gdd@23fcf90 round-2
  fork 2 A), and that list bars The Fishing Log's crowns (gdd@23fcf90 §12, Q9; gdd §12, Q9), its "King of the Spot"
  record crown (fishing-log-addon.md §B). A crowned title reads close to it [I]; B still lets you choose it.

*Interim:* A.

## Defaults you can veto

These hold now, and a veto reverts one (`consolidation.md` §1). Each line says where its doc states it now, and names
its record in `consolidation.md` (D-numbers) or the fork it came from. The V-numbers match the docs' "§7.2, Vn" cites.
All numbers (K-values) also stay tunable DEFAULTs and are not listed one by one (gdd §5).

Three of them carry other docs, so a veto of one re-edits the docs that rest on it (`consolidation.md` §7.4): **V25**,
**V26** and **V57**.

- **V1.** The four pillars (Keeper level, the tank, the Codex, Feats) name the progress tracks; the GDD's six "pillars"
  become "design rules" (gdd §2, §2.1; D1).
- **V2.** One home per reward. A creature display has one role, in this order: a fish's body, a companion or its livery,
  a boss likeness, a visitor. A decor piece goes to the earlier rung, and the other doc re-picks. So the Spinefin
  Halibut keeps the only mana-ray display, and the ray seer gets a new look (gdd §6.8, R6; idle §2.4; D3).
- **V3.** Every kind of visitor is a row of one table; pet-journal guests are cut (gdd K30, §6.8; ds fork 10; D16).
- **V4.** The night roster keeps its lamplighter and bubble wisp and re-picks five. There is one rare hammerhead, the
  Feats one. No memento pity is added (idle §2.4, K306; D51).
- **V5.** A boss that lives in your tank as a likeness lends no livery. A rare that lends a livery (Scalebeard, Krek,
  Lord Angler, Duke Hydraxis, Princess Tempestria) never visits, so it never shows twice (gdd §6.8; ds §2.1; D17, D3).
- **V6.** The incursions are cut: Old Serra'kis, Gahz'rilla and Saltspine stay likenesses, and the Lurker wears no boss
  look. Nothing wards the Lurker off (gdd K63, §6.8; D18, D3).
- **V7.** Reward decor from Feats, the night, holidays and social chapters costs no Comfort and adds no mood floor
  (gdd K36; D19).
- **V8.** Visitor XP and gifts come from the visitor table's size and arrival rule, not an hourly guess (gdd K28, K30,
  K35; D16).
- **V9.** One growing centrepiece, the Heritage Reef. The Moonlit Bloom becomes its night glow, Paragon centrepieces go,
  and the murloc village is one decor set (feats K208; idle K312; ds K92; D20).
- **V10.** Each chamber has backdrop, light and trim slots, with one source per preset (gdd §6.8; D21).
- **V11.** One crest: an emblem you pick, shown in your Keeper's Path header and to guildmates (feats §5, K209; D22).
- **V12.** The stall sells a fixed list; nothing rotates by date. Against it: the Virtual Tank's market rotates daily
  (insaniquarium-virtual-tank.md, Summary) [L]. The Stallholder talent went with the rotation, and a veto restores both
  (gdd §8; D23, D12).
- **V13.** A cooked fish dish gives one free serving, at most 21 a server week instead of 3 a day, and no longer banks
  10 XP (gdd K52, §6.9; D9).
- **V14.** Rumours hold until caught, at most 3 at once; an inn visit brings a new one (gdd K64). The feat CX18 Rumour
  Has It is cut: once no species is missing, no rumour can name one, so it could close for good (feats §3.2; D26).
- **V15.** The Epic+ aura and the Legend's aura are one "resident's aura" row; Shoaling's bonus stays (gdd K7, K62;
  D24).
- **V16.** Every level pays 10 × L Glimmer; the bigger purse comes only from the milestone choice (kp K106, §4.1; D10).
- **V17.** The Wayfarer bank and night reflection show as one "banked XP" line, each with its own rule (kp §5.2, §5.3;
  idle §1.4; D8).
- **V18.** Weekly adjacent-XP allowances stay, and reset with the week like weekly orders (kp K105, Summary; D9).
- **V19.** Progress from before install counts only through Feats, and their XP waits in the bank. It pays no Glimmer,
  no per-standing XP and no per-point skill XP, though live play pays both (feats K204; kp §2, §3.2; D11).
- **V20.** Feat points use WoW's 5 / 10 / 25 / 50 (feats K201; feats fork 1 A; D30).
- **V21.** Seasons, Guild Waters and the Night Watch are zero-point chapters; the Depths score (feats §2, §3.9; feats
  fork 3 A; D30).
- **V22.** Feats worth 5 points go to the trip summary and the login ledger, not a toast (feats §8, K211; D32).
- **V23.** FS8 Uncharted and CX17 Discovered Here are cut: no feat rewards a gap in our data. Neither is in the list now
  (feats §3.2, §6; D33).
- **V24.** Hearthside counts 10 zones where you logged out resting, not 10 days (feats AZ8; kp §3.2; D33).
- **V25.** *Carries other docs.* The XP curve is 50 + 15·L^1.5, cap 50, from R1 (kp K101, §2; kp fork 2 A; D7). Level
  50 is the end; lifetime XP past it shows on hover (kp K114, §4.1; kp fork 7 B; D6). Idle §1.4 and the Feats pacing
  rest on the curve.
- **V26.** *Carries other docs.* Keeper levels 10, 20, 25 and 30 each grant a chamber deed with 2 free slots (kp K108,
  §4.3; gdd K26; kp fork 3 A; D13). The Shore's opening rests on it.
- **V27.** A pick-1-of-3 every 5 levels (kp K107, §4.4; kp fork 4 A).
- **V28.** The goal tracker shows while you fish or pin a goal, at most 5 lines (kp K110, §5.1; kp fork 8 A).
- **V29.** Guild play pays no XP (kp §3.2; kp fork 6, its guild half; D15).
- **V30.** A defeated boss can live in a chamber as a likeness, or visit; it is never an owned fish (ds §2.1; D36).
- **V31.** Catches made inside a dungeon also fill its Depths page and can be Depth Legends (ds K77; ds fork 2 A).
- **V32.** A complete relic set gives +5 %, like every set (ds K79; ds fork 3 A).
- **V33.** Real drops unlock nothing without a kill-count floor, shown on hover (ds K82; ds fork 5 A).
- **V34.** Boss marks are wild on their home waters from day one; kills add no Wake (ds K80, K81; D37).
- **V35.** A raid gives a feat (DP19), a vista and a crest emblem (ds §2.5; feats DP19; D44).
- **V36.** The addon reads your titles (for FS1), never your pet journal (ds §2.0, P29; D43).
- **V37.** Shore settlers are visitor rows kept by places, never owned (ds §3.4, K90; D40).
- **V38.** After the Shore, later expansions are a template and four names only (ds §4; D41).
- **V39.** Depths pages carry fishing stars only, the Hall of Depths folds into the page, and a first kill pays one
  bundle: its relic piece, its likeness (water bosses only), banked XP and feat progress, and no Glimmer (ds K77, K78,
  K83; ds §1, §2.9; D27, D36).
- **V40.** Cut: the regalia ladder, the relic banner, the Spoils shelf, for-show plaques, the gold plaque for an
  Extravaganza win (FS1 recognises it) and the Master Angler header lettering (ds K86; gdd K61; feats FS1; D38, D39).
- **V41.** The watch pays reflection XP only, never Glimmer (idle K305, Summary; idle fork 1; D50).
- **V42.** Watching never touches the Nursery (idle K310; idle fork 3; D47).
- **V43.** Night visitors appear only through the watch (gdd K30; idle §2.4; idle fork 4; D16).
- **V44.** Unrung bells and unused courtship reveals carry over one week, so a week after a skipped one brings at most
  24 bells and 6 reveals; the shadow comes at most 3 times a week (idle K303, K309, K311; idle fork 5; D48, D49).
- **V45.** Tonight's dish is cut (idle K307; D46).
- **V46.** The screensaver shows finds through the shared Sim code, settled at your next login (idle §4.2; idle fork 6;
  dc §5, The watch log).
- **V47.** The live second screen is the in-game span, or `CreateWindow` if the span probe shows it opens a window
  (dc fork 1).
- **V48.** In combat the pinned tank steps down to Focus 3D, then icons, and its clicks wait for the paused sim
  (dc fork 2 A).
- **V49.** The screensaver is view-only first; then the watch log, one of Q4's three defaults, records watch time only,
  with R10 (dc §6; dc fork 4; D50, D52).
- **V50.** Pacing never assumes you release fish (gdd §6.5; kp K113, target 9; D55).
- **V51.** A companion arrives within the first hour even at the slowest catch rate; prices move, not the target
  (gdd K69, §6.3; D56).
- **V52.** The pacing tool flags any change that takes the fastest finish under 90 played hours; Keeper's Path fork 3 C
  and idle fork 1 C are struck (gdd K69; kp K115; kp fork 3; idle fork 1; D54).
- **V53.** The renames in `consolidation.md` §4.5: release ladder, point milestones, restock log, watch log, trophy
  chamber, shared chamber, featured feats, Rarities, the Guildmates tab, the Trophy Hall talent and the Restock School
  (for example gdd §14's heading, feats K205, feats point milestone 13).
- **V54.** You compare the two boss displays in `/aquarium models` and report (ds P32, §2.1; D61). Not vetoable here:
  Claude opens no screenshot but the bench's two, as you decided (`brief.md#decided-bench-screenshots-2026-12-01`;
  gdd §3).
- **V55.** One login strip, with the Night Watch and banked-XP clauses; the Night Log is the Visitors' Log's Night
  section (gdd §6.11; idle §5; D29).
- **V56.** Keeper rank titles use one title colour; quality colours keep meaning item quality (kp §4.5; D14).
- **V57.** *Carries other docs.* The Wayfarer bank: adjacent XP (cooking, quests, zones, boss kills, reputation) waits
  in a bank that your catches draw at most 1:1, so fishing stays the largest source (kp K104, §3.2; kp fork 1 A). The
  Depths' kill XP (ds K83), the Feats' banked XP (feats K203) and the idle proof (idle §1.4) rest on it.

Items that your own decisions already settle need no answer. They are listed in `consolidation.md` §7.3 (S1-S12).
