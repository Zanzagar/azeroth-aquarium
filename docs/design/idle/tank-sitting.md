# Idle lens: tank-sitting

Date: 2026-12-01 · Status: lens pitch for `docs/design/idle-progression.md`, under `D/owner-forks.md#decided-screensaver-idle-2026-12-01`. Every mechanic here is **DEFAULT (unconfirmed)**, so no `Decided:` trailer may point at it (`D/README.md:8-9`), and it adds no decision anchors · Lens: tank-sitting

## How to read

- **The ask.** The owner, verbatim: "Consider designing the screensaver so that it contributes reasonably and meaningfully to progression without overwhelming things (in insaniquarium, youd eventually earn so many shells as to negate the progress of earning shells otherwise). Think of fun ways we could design idle progression with this screensaver in general" (`D/owner-forks.md:165-168`). The decision lets watched idle time count, kept "well below active play", and favours "discovery, care and the tank coming alive over raw currency" (`D/owner-forks.md:170-177`).
- **This lens.** While you watch from afar, the living systems keep their own clocks. Fry grow by days of care, clutches finish, companions do their chores, and visitors come and go. Those clocks bound themselves. Currency is one small, structural share.
- **Tags.**
  - **V** verified: read at the cited line in a design file, research, the ForeverAPI dump or working addon code.
  - **L** lead: an author's comment or a wiki.
  - **I** inferred: reasoning, and every number from the throwaway model in §3.
  - A cited research line keeps that document's tag.
- **Numbers.** Every number is provisional.
  - Constants are lens-local: T1-T12 (§8) and probes TP1-TP4 (§7). The synthesis gives them K- and P-codes.
  - Older K-codes are the GDD's (`D/gdd.md:128-209`) or the Keeper's Path's (`D/keepers-path.md:313-327`).
  - C is catches per fishing hour. A week is 14 played hours, the owner's 2 h a day (`D/owner-forks.md:129-133`).
- **Siblings.**
  - Read: `R/in-game-second-screen.md`, `R/companion-assets.md` and `R/companion-data-channel.md`, which all landed during this run, and the Feats pitches in `D/feats/`.
  - §7 adopts the data channel's recommended design and adds only what this lens needs.
  - Not yet written: `D/desktop-companion.md`.
  - `D/idle/night-watch.md`, a sibling lens, landed as this was finished. It is not reconciled here; the synthesis does that.

| Alias | Absolute path |
|---|---|
| `D/`, `R/`, `REPO/` | `/home/corey/projects/azeroth-aquarium/docs/design/`, `.../docs/research/`, `/home/corey/projects/azeroth-aquarium/` |
| `CUR/` | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/Curator/` (All Rights Reserved: patterns only) |
| `FA/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/docs/` (the ForeverAPI dump, `api.json`) |

## Summary

- **The tank keeps living while you watch from afar.**
  - A *sitting* is watched time. That is the desktop screensaver while WoW is closed, or the in-game sitting: AFK in an inn or city.
  - Both run one pure module, `Sim/Idle`, under the same caps (§1).
- **Natural clocks bound themselves.**
  - Fry gain their day of care, clutches finish, the steward feeds and the ray seer studies, but none of it more than once per server day.
  - A player who logs in daily already meets that cap, so idle adds 0 % to a reference week's growth (§2.1-2.2).
- **One for seven.**
  - The only Glimmer is a share. Over any 7 days, the tank sheds for at most 1 hour of its town rate for every 7 hours you played, and never more than 2 hours.
  - It pours onto the floor over a sitting's first half hour. Then the fish visibly rest.
  - This fixes the Insaniquarium failure: that screensaver hid a cap per session, but sessions could repeat without end (`R/insaniquarium-virtual-tank.md:17,276`).
- **Discovery leads back to the water.**
  - Counted visitor rolls are one for seven too. Shy visitors favour a quiet glass.
  - The sitter notes night glints and courting pairs, and a shadow behind the glass names your next fishing goal.
  - Nothing is idle-only, and nothing is missable (§2.4).
- **Idle never fishes.**
  - It brings no catch, species, Codex page or star, Lunker, Legend, coin or trophy.
  - It moves no pity counter or order, earns no power Feat, and gives seasonal content no power.
  - It never pairs, picks, hatches or spends (§1.3).
- **The hard ceiling at the 2 h/day tuning, at C = 40-120** (§3). Idle adds at most:
  - 10 % of a week's Glimmer. The model peaks at 8.0 %, and construction holds it to 1/7 of town-rate income.
  - 3 % of a week's Keeper XP, through an allowance of 150 a week (3.7 % at C = 30).
  - 1/7 of a week's visitor rolls.
  - 0 % of a week's growth, rested hours, Codex or power.

  The ceiling covers the screensaver whatever the owner picks for fork 1. It covers the in-game path only under fork 1 A.
- **One summary at login.** One chat line, and the ledger strip on the tank's first open. No toast and no window (§4).
- **The ledger carries time, not loot.**
  - The companion reports watched intervals. The addon recomputes every outcome with its own seeds and caps, and claims it once.
  - Every idle line is labelled "by the glass", and nothing idle-derived reaches a guild board (§5, §7).
- **One fork with teeth.**
  - Today's Played clock does not exclude AFK time [I]. So an 8-hour AFK evening in town, with the gleaner slotted, earns about 32 % of a reference week (C = 40, 120 played hours), uncapped.
  - This lens recommends that AFK while resting counts as a sitting instead (fork 1).

## 1. The frame

### 1.1 What counts as a sitting (T1)

- **The screensaver.** The desktop companion the owner asked for (`R/companion-assets.md:28`) shows the tank while WoW is closed. Only those minutes count.
- **The in-game sitting.** The character must be AFK and resting.
  - **AFK:** `UnitIsAFK` is in the dump (`REPO/tools/forever_globals.lua:45521` V), and `PLAYER_FLAGS_CHANGED` registers (`FA/api.json` V).
  - **Resting:** `IsResting` (`REPO/tools/forever_globals.lua:24115` V); its logout behaviour is P9.
  - **Guard:** `UnitIsAFK` is flagged secret during chat-messaging lockdown (`FA/api.json`, its flags V), so every read goes through `issecretvalue`.
  - **Unknown:** how both behave in Forever, and whether Forever logs an idle character out. Both need client probes (TP1-TP2).
- **The glass** is the large tank view.
  - It opens only from the player's own click ("Sit by the glass" on the tank window) or `/aquarium sit`.
  - It never opens by itself and never takes the keyboard (`D/ui-style.md:448`).
  - The rules apply whether or not it is open.
- **Not a sitting.** A tank on a second monitor while you play is played time and runs the ordinary sim.
  - `R/in-game-second-screen.md:193` asks whether it qualifies. It does only while the character is AFK and resting.
  - No minute counts twice. The screensaver counts only while WoW is closed, and in-game AFK counts as a sitting only under fork 1 A.

### 1.2 Three shapes of reward

| Shape | What it covers | Why it is bounded |
|---|---|---|
| **Natural clocks** | days of care, clutch timers, the steward's meals, the ray seer's daily study, rested hours | each already has a per-server-day or pool cap (K5, K18, K59, K31), which a daily player reaches without idle |
| **One for seven** | Glimmer (the share), counted visitor rolls | a fixed fraction of what your own play made over the last 7 days, under an absolute weekly cap |
| **One-time discovery** | Visitors' Log entries, regulars' stamps, notes on cards, shadows, By the Glass Feats | finite lists, information the player can also see in play, zero-point Feats |

### 1.3 What idle never does

- **Never fishes.**
  - Fishing is the only source of species, wild traits, Codex pages and stars, Lunkers, Legends, coins and trophies (`D/gdd.md:16,330`).
  - Idle makes no catch. So the Keep rule, catch Glimmer (K11), Kinship (K10), click in flight (K37), pity (K15) and orders (K29, K105) never move.
- **Never plays the tank.**
  - Companions never pair fish, pick roe or spend Glimmer (`D/gdd.md:528`), and idle doesn't either. It also never hatches or releases.
  - Feeding XP needs a click (`D/keepers-path.md:118`).
- **Never punishes.**
  - Owned fish never die and nothing decays (`D/owner-forks.md:17-22,32-37`). A sitting never makes a fish hungrier.
  - No streaks, no daily allowance to lose, no desktop notification and no "come back" prompt (`D/brief.md:109`).
- **No seasonal power, no gamble.**
  - Seasonal fish shed nothing (K6), so they add nothing to the share. Holiday visitors pay no XP (`D/keepers-path.md` §3.2).
  - Visitor rolls stay common rolls with no pity, and Glimmer buys no odds (`D/owner-forks.md:96-105`).
- **No new meter, currency or pillar.** The share is Glimmer on the floor. It shows only in a tooltip and the ledger (`D/brief.md:109,124-125`).

### 1.4 A night by the glass (I)

You log out in Goldshire at 23:10. The turtle steward is slotted, and the Ondra × Brightfin clutch is half done.

At 23:40 the screensaver comes on. For half an hour the fish shed their share (your 14 h of play this week earned 2 h of it), and two counted visitors call, one of them new to the Log. Then the motes stop, the corner reads "The fish are resting", and the tank swims on. The steward noses pellets to the hungry, known visitors drift past, and the glass tours on to Saltreach.

At 00:40 the clutch finishes, and four roe wait. Brightfin glints in the night light. After the daily reset, the steward's next meal makes a new day of care, and one fry grows into a juvenile on screen.

At 19:00 you log in to one chat line. You open the tank, sweep 3,334 Glimmer, pick two roe and go fishing.

## 2. The mechanics

Each row names its trigger, reward, cap and paths: **S** is the screensaver and **G** the in-game sitting. Every row runs in `Sim/Idle` for both paths, so they are equal by construction. §2.7 names the one asymmetry.

### 2.1 Care and the Nursery

| # | Mechanic | Trigger | Reward | Cap or taper | Paths |
|---|---|---|---|---|---|
| M1 | **Sitter's care-day** | A server day with ≥ 15 watched min (T2) and the turtle steward slotted | That day counts as a day of care (K5) for every fry and juvenile, so they grow by K19. A growth that lands during a sitting plays on the glass | One day of care per fish per server day (K5): never faster than a daily player. A grown fry still waits in the Nursery for a slot (`D/gdd.md:396`) | S, G; or a one-minute login and Feed all |
| M2 | **The clutch keeps time** | A spawn the player started (K18) | Watched minutes count toward its 2 played hours (−25 % with the kelp tender: K59). Finished roe wait, unhatched and unowned, for the player's choice at login (`D/gdd.md:389`) | The player starts every spawn and picks every roe; parents rest 2 server days (K18); Nursery slots (K23). Roe never restock without the player | S, G |
| M3 | **The steward's rounds** | Any watched time | With the steward slotted, hungry fish are fed as in play, at K35's uptime of 0.98. So nobody sulks while watched, a fish that logged out sulking makes up (K3), and every resident starts the next session Content. Without a steward, hunger stays frozen as it does offline (`D/gdd.md:619`): no fish gets hungrier, nothing sheds, and no day of care counts | One meal (K1) carried into the session; no production beyond the share | S, G |

### 2.2 Companions at their posts

| # | Mechanic | Trigger | Reward | Cap or taper | Paths |
|---|---|---|---|---|---|
| M4 | **The ray seer's study** | The ray seer slotted (K59), and a server day with ≥ 15 watched min | That day's one reveal (K59) plays on the glass and is noted on the fish's card | One per server day, the same as a played day; it never banks | S, G |
| M5 | **Companions at work** | Any watched time | Each slotted companion does its job where you can see it. The gleaner ferries settled motes and sweeps them at login. The croaker's extra mote (K59) counts inside the share. The kelp tender tends the roe (M2). The tide spirit doubles counted visitor rolls (M8). The makrura tends the decor, with no idle effect | Each effect stays inside the cap of the mechanic it feeds. The Lurker (K63) never visits a sitting, so idle earns no purse | S, G |

### 2.3 The share and rest

| # | Mechanic | Trigger | Reward | Cap or taper | Paths |
|---|---|---|---|---|---|
| M6 | **One for seven (the share)** | A sitting with the steward slotted. The Virtual Tank's screensaver also needed a feeder pet (`R/insaniquarium-virtual-tank.md:274`) | The fish shed onto the floor at the town rate (T4): their own rate × mood × the non-fishing multipliers under K42, with no rested or Kinship. Sweep or the gleaner collects it at login. A visitor's gift during a sitting is Glimmer paid out of the share, never on top of it | Over any 7 days, the share paid ≤ min(played hours ÷ 7, 2 h) of the town rate (T3). It pours at 4× over a sitting's first 30 min (T5), so one short sitting reaches it. Then the fish rest: no motes, and the glass and the tooltip say so, unlike the VT's hidden cap (`R/insaniquarium-virtual-tank.md:276`) | S, G |
| M7 | **Rested by the glass** | Watched time | Rested hours accrue at K31's inn rate (1 per 4 h), wherever you logged out | K31's cap of 8, spent only while fishing (`D/owner-forks.md:140-143`). Worth 0 at the tuning, where a 2 h/day player banks 2.75 h a day and spends 2 (K35). Never more than an inn logout already gives | S; G is already resting (K31) |

### 2.4 Visitors and discovery

| # | Mechanic | Trigger | Reward | Cap or taper | Paths |
|---|---|---|---|---|---|
| M8 | **Counted visitors** | From Keeper 8 (K30), during a sitting, while counted rolls remain | K30's roll for the chamber on view (the glass tours your chambers, or holds the one you pin). In a sitting's first 30 min it rolls every 5 min (T5). A first visit enters the Visitors' Log (`D/gdd.md:480`), and its 25 XP banks (M15). A gift is Glimmer from the share (M6), never a decor piece | Over any 7 days, counted idle rolls ≤ 1/7 of the rolls your played time made (T6): 6 a week at the tuning, 12 with the tide spirit. First visits count once per visitor | S, G |
| M9 | **Passers-by** | Watched time once counted rolls are spent | Visitors you have already logged drift by at K30's pace, for the look | No progress: no Log entry, gift, XP or regular's stamp | S, G |
| M10 | **Quiet-hour visitors** | A counted idle roll | The GDD's rare pair, the threshadon 2836 and the hydra 10898 (`D/gdd.md:540`), weigh ×3, doubled at game night (`C_DateAndTime.IsDayTime`: `R/forever-api.md:266`) | Inside M8's rolls. They still come in play at ×1, so nothing is idle-only | S, G |
| M11 | **A dish for the night** | The player sets one unlocked premium food (K52) for one chamber as "tonight's dish" | Its usual effect for that chamber-day, plus its food weights in counted rolls (`D/gdd.md:540`). It changes who comes, never how often or what they leave | One dish a sitting. The player pays for it in play when setting it (60-300 Glimmer: K52), and it is refunded at the next login if no sitting served it. It never weights the rare pair. A Glimmer sink | S, G |
| M12 | **Regulars** | A visitor's 5th counted visit, in play or in a counted idle roll | A regular's stamp on its Log page | Once per visitor; cosmetic; passers-by never count | S, G |
| M13 | **The sitter's notes** | A sitting at game night; two Content adults courting (`D/gdd.md:640`); a shoal forming (K62) | Card notes: "seen glinting" on a mythic-mark carrier (`D/gdd.md:377`), which otherwise takes a look at night or a 200-Glimmer Study (K21); "seen courting" pairs listed on the Spawning screen with their odds; Shoaling noted | Only what a player sees by opening the tank at game night; once per resident; never a reveal beyond the glint | S, G, and in play by looking |
| M14 | **Shadows beyond the glass** | A sitting while a lead is open: a Legend trail (K40), a rumour (K64), or a page one species short of its next star (K110) | Once a sitting, a dim silhouette of that species passes behind the glass, and the ledger names the water | No progress. Never a Legend sign, which stays a rumour or a Lunker (`D/gdd.md:470`) | S, G |

### 2.5 Keeper and Feats

| # | Mechanic | Trigger | Reward | Cap or taper | Paths |
|---|---|---|---|---|---|
| M15 | **Banked by the glass** | XP from an idle event: a first visit (25), or a fry that grows up on an idle day of care (50: K28) | Banks in the Wayfarer bank (K104) like a once-only source, and pays out only beside catch XP, at most 1:1 | ≤ 150 XP over any 7 days (T9). Past it, the event still happens and pays no XP. No level-up banner can come from idle. If the owner keeps K38 (`D/keepers-path.md:355-358`, option C), idle XP is non-fishing XP inside K38's 25 %, so a day without play pays none, and T9 still holds | S, G |
| M16 | **By the Glass Feats** | Things seen: 10 visitors first met by the glass; a fry grows up during a sitting; both rare visitors; 10 regulars; 5 carriers seen glinting | A zero-point chapter with one title, the way the Feats pitches treat Seasons and the Depths (`D/feats/collector.md:88,251`) | 0 XP and no power rung; nothing for hours watched or nights in a row | S, G |

### 2.6 The in-game sitting

| # | Mechanic | Trigger | Reward | Cap or taper | Paths |
|---|---|---|---|---|---|
| M17 | **Sit by the glass** | AFK while resting (T1). The glass opens only from the player's click or `/aquarium sit` | M1-M16 run live in `Sim/Idle`: motes land on the floor, visitors call, and the ledger sums it up on return | The same caps. It ends on movement, combat, an instance, or the AFK flag clearing. Under fork 1 A, AFK time stops counting as played time (`D/gdd.md:133`) | G: the path for players without the screensaver, on any OS |

### 2.7 Equal access

- **Every cap fits one short inn sitting.**
  - The share and the counted rolls pour over 30 min (T5).
  - Days of care and the seer's study need 15 min (T2).
  - If Forever logs an idle character out sooner than about 30 min (TP1), T5 shortens to fit.
- **The one asymmetry is a day with no login at all.**
  - The screensaver can credit a day of care (M1) and a seer's study (M4) on a day WoW never starts.
  - Without it, a one-minute login with Feed all, or a 15-minute sitting, does the same.
  - Both are capped at one per server day, a daily player's level.
  - Neither Glimmer nor discovery is asymmetric, because the share and the counted rolls derive from played time.
- **Nobody needs the companion.** The in-game sitting works on every OS.

## 3. Ceiling maths

### 3.1 The hard ceiling

At the 2 h/day tuning, at C = 40, 80 and 120 and at every stage, idle adds at most:

| Axis | Ceiling | Model maximum (C = 40 / 80 / 120) | Why |
|---|---|---|---|
| Glimmer | 10 % of a week's | 8.0 / 8.0 / 7.9 % | one for seven, at most 2 h of the town rate (§3.2) |
| Keeper XP | 3 % of a week's | 3.0 / 2.0 / 1.5 % | T9: 150 a week |
| Visitor rolls (discovery) | 1/7 of a week's | 6 of 42; 12 of 84 with the tide spirit | T6 |
| Growth (days of care), seer reveals | 0 % above a daily player | 0 | K5, K59: one per server day, which a daily player already reaches |
| Rested hours | 0 % | 0 | K35: always rested at 2 h a day |
| Codex, Lunkers, Legends, coins, trophies, power Feats | 0 % | 0 | §1.3 |

- **C = 30**, the GDD's worst case: 150 XP is 3.7 % of a late week. The GDD tables no Glimmer at C = 30.
- **Scope of the ceiling.** It covers the screensaver whatever the owner picks for fork 1. It covers the in-game path only under fork 1 A. Under B, AFK in town stays played time and earns the uncapped town rate (§3.6).

### 3.2 Why it holds by construction

- **A share minute pays exactly a town minute.** [I]
  - The share is counted in minutes of the town rate, at most played time ÷ 7.
  - Those minutes use the same mood rules (the steward feeds, at K35's uptime of 0.98), the same non-fishing multipliers, and no rested or Kinship.
  - The 4× pour changes when the share lands, not how much.
  - So over any 7 days, idle Glimmer is at most 1/7 of what those played hours make standing in town.
- **Against an angler it is smaller.**
  - At the tuning every played hour is rested (×1.5: K32), with Kinship of at least ×1.15 (K10). So idle ≤ 1/(7 × 1.5 × 1.15) = 8.3 % of tank income.
  - Catches, the Codex, orders and level purses only add to the denominator.
  - Even a player who never fishes is held to 1/7 = 14.3 % of their own town income.
- **The absolute cap** is 2 h of the town rate a week, whatever the play.
- **The natural clocks run per server day** (K5, K59), and a daily player already reaches them. Rested is a capped pool the tuned player never runs dry (K35).

### 3.3 Glimmer per week (the model)

**Method** [I]. The figures come from §6.4's table (`D/gdd.md:318-323`).
- **Town rate** = Tank ÷ (1.5 rested × Kinship). Tank already includes uptime, ×1.5 and K35's Kinship: ×1.25 below 5 played hours, ×1.15 after.
- **Active week** = 14 × (Tank + Catches + Codex, orders and visitors).
- **Idle week** = 2 h × the town rate, the share of a full 14-hour week.

| Played h | Town rate per h (C = 40 / 80 / 120) | Active week | Idle week | Idle ÷ active |
|---|---|---|---|---|
| 3 | 242 / 363 / 363 | 10,752 / 16,170 / 18,410 | 484 / 726 / 726 | 4.5 / 4.5 / 3.9 % |
| 10 | 388 / 755 / 755 | 14,322 / 25,984 / 28,784 | 776 / 1,510 / 1,510 | 5.4 / 5.8 / 5.2 % |
| 30 | 1,667 / 2,381 / 2,646 | 44,940 / 66,108 / 75,852 | 3,334 / 4,763 / 5,292 | 7.4 / 7.2 / 7.0 % |
| 60 | 3,268 / 4,249 / 6,798 | 84,168 / 112,322 / 177,814 | 6,537 / 8,497 / 13,597 | 7.8 / 7.6 / 7.6 % |
| 120 | 7,517 / 10,197 / 10,197 | 187,124 / 255,766 / 259,686 | 15,034 / 20,394 / 20,394 | 8.0 / 8.0 / 7.9 % |

- **Early on the share is smaller still.** In the first week it is 1/7 of what has been played so far: at hour 3, about 26 minutes of the town rate.
- **Gifts and the croaker's motes are paid out of the share.** A dish or any other non-fishing multiplier raises the town rate for play and sitting alike, so the ratio holds.
- **These shares are an upper bound.** Level purses (K106) and the multipliers K35 sets to ×1 only raise the denominator.
- `tools/pacing.lua` regenerates this table once `Sim/Idle` exists.

### 3.4 Keeper XP per week

**Method** [I]. Weekly XP is read off the Keeper's Path level table (`D/keepers-path.md:78-89`) as XP per hour between the levels either side of each stage, × 14.

| Played h | Week's XP (C = 40 / 80 / 120) | 150 as a share |
|---|---|---|
| 3 | 8,019 / 11,018 / 15,283 | 1.9 / 1.4 / 1.0 % |
| 30 | 5,895 / 8,829 / 11,982 | 2.5 / 1.7 / 1.3 % |
| 60 | 5,829 / 8,459 / 11,007 | 2.6 / 1.8 / 1.4 % |
| 120 | 4,988 / 7,636 / 10,299 | 3.0 / 2.0 / 1.5 % |

- **A daily player's idle XP is first visits only.** K35's 30 gift-Glimmer an hour implies about one visitor per two rolls. So 6 counted rolls bring about 3 new visitors a week, or 75 XP.
- **That total is finite**, because the Log is.

### 3.5 Other play patterns (C = 40, at 30 played hours)

| Pattern | Share | Idle ÷ that player's week |
|---|---|---|
| 30 min a day (3.5 h a week) | 30 min | 7.4 % |
| 1 h a day | 1 h | 7.4 % |
| 2 h a day (the tuning) | 2 h | 7.4 % |
| 4 h a day | 2 h (capped) | 3.7 % |
| A week without play | 0 | 0 Glimmer; days of care still keep the Nursery growing |

One for seven keeps idle in proportion for light players. The cap halves it for heavy ones.

### 3.6 What the caps prevent

- **The Insaniquarium failure.**
  - Shedding at the town rate for 8 h every night comes to 56 h a week.
  - At C = 40 and 120 played hours that is 420,958 Glimmer, 225 % of a reference week. Idle would earn twice what fishing does.
- **Today's AFK clock.**
  - The Played clock (`D/gdd.md:133`) does not exclude AFK time [I], and the gleaner empties the floor (K9, K59).
  - So an AFK evening in town earns the town rate without limit: about 60,000 Glimmer per 8 hours at that stage, 32 % of a week. That assumes Forever doesn't log the character out (TP1).
  - Fork 1 closes this.
- **Play at the keyboard is untouched.** An active hour in town, not AFK, keeps paying the town rate, as §6.4 intends (`D/gdd.md:330`). The share binds time away from the keyboard, not play.

## 4. At the next login: one summary

The summary folds into the GDD's login ledger (`D/gdd.md:620`), in ui-style's form (`D/ui-style.md:324-327`). It adds no window, toast or sound of its own.

- **One chat line** at login, only if a sitting happened. For example: "While you were away: the steward kept 2 days of care · Ondra's fry is a juvenile · 4 roe await you · 3,334 Glimmer settled · a new visitor, the hydra."
- **The ledger strip.**
  - It appears on the tank's first open of the session (`InsetFrameTemplate3`, `GameFontHighlightSmall`), headed "By the glass".
  - Line order: what needs a choice (roe), the floor (with Sweep), the Nursery, visitors, notes, a shadow, rested.

```
By the glass · 2 sittings, 9 h 40 min watched
  Brightfin × Ondra: 4 roe are ready. Choose which to hatch.
  3,334 Glimmer settled on the floor (your share for the week).            [Sweep]
  Ondra's fry grew into a juvenile (2 of 3 days of care).
  Visitors: the hydra (new: 25 XP to your Wayfarer bank) · a crab, now a regular.
  Seen glinting: Brightfin carries the Starlit mark.
  A shadow passed behind the glass: Elwynn's Legend trail is open.
  Rested: +2 h (8 of 8).
```

- **Behaviour.**
  - Sweep plays 120 once, and the coin box counts up (`D/ui-style.md:438`).
  - New Log entries are marked unviewed, the way Blizzard marks Legacy challenges (`D/keepers-path.md:301`).
  - A grown resident's badge shines once.
  - Idle XP banks, so no banner fires at login. Lines with nothing to report are left out.
- **On the glass itself** (the desktop companion's design, not yet written):
  - A quiet corner tally of the share left, visitors and the Nursery, each marked "settles at your next login" (§7).
  - "The fish are resting" once the share is poured.
  - Never a desktop notification.

## 5. Anti-exploit and honesty

- **One player's tank, honest caps.** Exploiting idle hurts nobody else, so the defence is caps that are small and visible, not secrecy. The VT's cap was hidden (`R/insaniquarium-virtual-tank.md:276`); ours shows on the glass and in the tooltip.
- **The ledger carries time, not loot.**
  - The companion reports only watched intervals and the chamber on view (§7).
  - The addon's `Sim/Idle` replays them against its own logout state, with its own caps and the shared seeded hash (as in the GDD's seed-check: `D/gdd.md:602`).
  - Where the glass previewed something else, the addon's result stands and the line reads "recounted".
  - A forged ledger can only claim more watched time, which T3, T6, T9, K5 and K31 already cap. The worst forgery pays the honest maximum.
- **Server time anchors everything.**
  - Rows count only between the last logout's `savedAt` and this initial login (`R/companion-data-channel.md:281`).
  - Overlaps merge, and the total cannot exceed the gap.
  - Impossible time is dropped, never punished: there is no "Bends" (`R/insaniquarium-virtual-tank.md:281`).
- **Claims are idempotent.**
  - `ledgerClaimedThrough` is saved with the grant.
  - A re-copied ledger, a second PC or a second companion claims nothing twice, because rows below that `seq` are ignored, intervals merge, and the caps are per account.
- **No double clock.** The screensaver counts only while WoW is closed. Under fork 1 A, in-game AFK counts only as a sitting. A second-screen tank while you play is played time.
- **Labelled.** Every idle-derived line and tooltip says "by the glass".
- **Off the boards.**
  - HELLO, BOARD, VISIT and derby messages carry nothing idle-derived (`D/gdd.md:587-592`).
  - Podiums score real-item facts, which idle never makes, and derbies run on live catches (`D/gdd.md:603-604`).
  - Glimmer and Visitors' Log counts are never ranked.
- **Nothing to trade or send.** Idle grants no item, and nothing in it needs addon messages, so Trial and Veteran accounts lose nothing (`D/gdd.md:608`).
- **The limit we accept.** A player who defeats AFK detection with a macro or a mouse jiggler earns the town rate as played time. The boards already call this the honour system (`D/gdd.md:606`), and it never touches the share.

## 6. The four pillars

| Pillar | What idle can move | What it never moves | Bound |
|---|---|---|---|
| **Keeper level** | XP from first visits and idle-grown fry, banked in the Wayfarer bank (M15) | feeding, catch and Codex XP, orders; no level-up banner from idle | ≤ 150 a week, ≤ 3 % (§3.4) |
| **The tank** | days of care, clutch timers, meals, the seer's study, companions at work, the share, rested hours (M1-M7) | pairing, picking, hatching, releasing, spending, the Keep rule | one per server day; one for seven, ≤ 2 h a week; rested cap 8 |
| **The Codex** and collections | Visitors' Log first visits and regulars, card notes, shadows that name a page (M8-M14) | species, stars, Lunkers, Legends, coins, trophies, Finds, postcards, pity | finite lists; counted rolls at one for seven |
| **Feats** | the By the Glass chapter (M16) | Feat points, XP or power rungs | zero points, one title |

No pillar is added. `Sim/Idle` is a rule for how the clock runs while you watch, not a track.

## 7. Data path and probes

`R/companion-data-channel.md` §8 settles the channel. This lens adopts it and adds what the glass needs.

1. **The export at logout.**
   - The addon writes one versioned line, `AzerothAquariumExport`, at `PLAYER_LOGOUT` (`R/companion-data-channel.md:238-245`).
   - This lens adds to its payload:
     - the Nursery and clutch timers, and days of care;
     - slotted companions, logged visitors, open leads and tonight's dish;
     - the last 7 days of played time, share, rolls and idle XP;
     - the account seed.
   - With WoW closed, that save is final (`R/companion-data-channel.md:7`), which is exactly when the glass runs.
2. **The ledger while WoW is closed.**
   - The companion owns the addon folder `AzerothAquarium_Watch/` and writes `Ledger.lua` atomically.
   - Rows are `{seq, from, to, chamber}` in companion time, plus the PC-to-server clock offset from the last export (`R/companion-data-channel.md:273-277`, option B).
   - Curator's app feeds its addon the same way: `CUR/Curator.toc:143` loads `Feed.lua`, and its comment says it is "written here by the app" (`CUR/Feed.lua:3-5`, L).
   - The ledger is time only. Both sides draw visitors, gifts and notes from the same seeded hash of shared facts (account seed, server day, roll index), so no seed or outcome travels in the file.
3. **The claim at login.**
   - It runs only on an initial login (`isInitialLogin`); a `/reload` adds no idle time.
   - `Sim/Idle` accepts rows with `seq > ledgerClaimedThrough`, clamps them to the time between the last logout's `savedAt` and this login, and applies the caps (`R/companion-data-channel.md:280-282`).
   - It saves `ledgerClaimedThrough` and `idle = { days = { [serverDay] = { played, watched, share, rolls, xp } } }`, keeping 7 days. That is a schema bump, with a migration and a test (`REPO/AGENTS.md:34`).
   - The next export echoes the claimed `seq`, and the companion prunes those rows.
   - The in-game sitting calls the same `Sim/Idle` live.
4. **One rulebook.**
   - The sim core never calls the WoW API, and its clock and RNG are injected (`REPO/AGENTS.md:32`). So the companion can embed Lua 5.1 and run the same `Sim/` modules, as `tools/pacing.lua` does headless (`REPO/tools/pacing.lua:1-5`).
   - The glass may then preview what the claim will pay, marked "settles at your next login". It never shows a catch, and the addon's claim always wins.
   - This narrows the channel's "animation only" rule (`R/companion-data-channel.md:261`) for the screensaver, so the synthesis rules on it.
5. **No network.** Nothing here needs one, unlike Curator's app (`R/curator-addon.md:168`).

| Probe | Question | How |
|---|---|---|
| TP1 | Does Forever log out an idle character, and after how long, resting or not? | stand AFK in an inn and in the open, timing it |
| TP2 | Do `UnitIsAFK("player")` and `PLAYER_FLAGS_CHANGED` fire on auto-AFK and on `/afk`? Is the read secret outside chat lockdown? | a capture-probe hook |
| TP3 | Does `AzerothAquarium_Watch/Ledger.lua` load after one client restart, and again after an edit and `/reload`? | the channel's question 4 (`R/companion-data-channel.md:310`) |
| TP4 | `IsResting` at logout | the GDD's P9 (`D/gdd.md:800`) |

## 8. Constants (lens-local; K-codes come with the synthesis)

| T | Constant | Value (provisional) |
|---|---|---|
| T1 | A sitting | The screensaver while WoW is closed, or AFK while resting in game. Counted in whole minutes, bucketed by server day |
| T2 | Day threshold | 15 watched min on a server day, for a day of care (M1) or the seer's study (M4) |
| T3 | The share | Over any 7 days, the share paid ≤ min(played h ÷ 7, 2 h) of the town rate. Needs the steward slotted |
| T4 | Town rate | Residents' K6 × K7 × K8 × mood × the non-fishing multipliers under K42, plus the croaker's motes. No rested (K32) or Kinship (K10); seasonal fish 0 |
| T5 | Pour | The share and the counted rolls pour at 4× over a sitting's first 30 min (rolls every 5 min). Shortened to fit TP1 |
| T6 | Counted visitor rolls | Over any 7 days, ≤ 1/7 of the rolls played time made. Gifts are Glimmer only, paid from the share |
| T7 | Quiet-hour weight | The threshadon and the hydra ×3 in counted idle rolls, ×6 at game night; ×1 in play |
| T8 | Regulars | A stamp on a visitor's 5th counted visit |
| T9 | Idle XP | Banks in the Wayfarer bank; ≤ 150 over any 7 days |
| T10 | Dish | One premium food per sitting, paid in play when set and refunded if no sitting serves it. It weights who comes, never how many or what they leave |
| T11 | Shadows | One silhouette a sitting while a lead is open; no progress |
| T12 | Rested by the glass | Watched time accrues at K31's inn rate; cap 8 |

## 9. Considered and rejected

- **The tank fishes for you** (an idle catch roll). It breaks "only fishing brings in what the tank can become" (`D/gdd.md:16`) and pillar 1 (`D/gdd.md:87`).
- **Shedding at the town rate all night.** That is the Virtual Tank's failure (§3.6).
- **A daily idle allowance that resets.** It is a streak by another name. The share regenerates with play and waits for whenever you sit.
- **Growth while logged out, unwatched.** The amendment covers only watched time (`D/owner-forks.md:170-172`).
- **Idle progress on orders, pity or the Codex.** Those belong to fishing.
- **Glimmer to enlarge the share or skip the pour.** It buys power and turns the share into a printer by proxy.
- **XP per watched hour.** The tank would level itself (`D/keepers-path.md:118`).
- **Visitors or decor only the screensaver can bring.** That would make the companion mandatory for completion.
- **Desktop toasts such as "your fry grew!"** That is notification spam (`D/brief.md:109`).

## 10. Forks for the owner

1. **AFK time.** This amends the Played clock (`D/gdd.md:133`), which today does not exclude AFK time [I].
   - **A. AFK while resting is a sitting** *(recommended)*. The share caps it, and the in-game sitting matches the screensaver. It closes today's uncapped AFK income: about 32 % of a reference week per 8-hour evening at C = 40 and 120 played hours.
   - B. AFK stays played time. The in-game sitting is then only a view, and AFK in town keeps the uncapped town rate unless Forever logs idle players out (TP1).
2. **The share's size.**
   - **A. One for seven, at most 2 h a week** *(recommended)*: at most 8 % of a week's Glimmer.
   - B. One for four, at most 3.5 h: about 8-14 %, still inside the 10-20 % band but near its top.
   - C. No Glimmer from idle: only the living systems and discovery.
3. **How the share pours.**
   - **A. Over a sitting's first 30 min** *(recommended)*. One short inn sitting does it, so the in-game path equals the screensaver.
   - B. At the town rate, so filling it takes 2 h of watching. In-game players then need several sittings, which a TP1 logout may cut short.
4. **Idle XP.**
   - **A. Banked, at most 150 a week** *(recommended)*: at most 3 % of a week's XP at C = 40-120, and 3.7 % at C = 30.
   - B. None. Idle never touches the Keeper bar, and first visits made while idle pay nothing.
