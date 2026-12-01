# Judge: the idle lenses (tank-sitting and Night Watch)

Date: 2026-12-01 · Status: verdict. Every mechanic and number here is **DEFAULT (unconfirmed)**. No `Decided:` trailer may point at it, and the file adds no decision anchors.

**Lens: fun, and not overwhelming.** The owner, verbatim: "Consider designing the screensaver so that it contributes reasonably and meaningfully to progression without overwhelming things (in insaniquarium, youd eventually earn so many shells as to negate the progress of earning shells otherwise). Think of fun ways we could design idle progression with this screensaver in general" (OF:165-168).
- **FUN:** discovery, the tank coming alive, care and growth (OF:175).
- **NOT OVERWHELMING:** idle never negates earning by play. That is the Virtual Tank's failure: a session cap that could be restarted without end (VT:276).

**How to read.**
- **Tags.** [V] means read at the cited line; for a pitch that proves only that the pitch says it. [I] means my reasoning or arithmetic.
- **IDs.** Each pitch keeps its own: tank-sitting M1-M17 and T1-T12; Night Watch #1-#19 and NW1-NW14.
- **[MOD]** is my throwaway model, not kept in the repo.
  - **Glimmer:** linear interpolation of GDD §6.4's six rows, with no purchase compounding. Its no-idle finish (121.4 / 104.0 / 90.2 h) is within about 2 h of the GDD's 122 / 102 / 92, so only its deltas are quoted.
  - **XP:** Night Watch's own §4.2 rows.

| Alias | Absolute path |
|---|---|
| TS; NW | /home/corey/projects/azeroth-aquarium/docs/design/idle/tank-sitting.md; /home/corey/projects/azeroth-aquarium/docs/design/idle/night-watch.md |
| GDD; KP | /home/corey/projects/azeroth-aquarium/docs/design/gdd.md; /home/corey/projects/azeroth-aquarium/docs/design/keepers-path.md |
| BR; OF | /home/corey/projects/azeroth-aquarium/docs/design/brief.md; /home/corey/projects/azeroth-aquarium/docs/design/owner-forks.md |
| CDC; CA; SS | /home/corey/projects/azeroth-aquarium/docs/research/companion-data-channel.md; .../companion-assets.md; .../in-game-second-screen.md |
| VT | /home/corey/projects/azeroth-aquarium/docs/research/insaniquarium-virtual-tank.md |

## Verdict at a glance

| Pitch | Fun | Not overwhelming | In one line |
|---|---|---|---|
| Night Watch | **8 / 10** | **8.5 / 10** | Idle *finds* things instead of printing them. A bell every 10 minutes draws from one night table, and the only payout is XP that mirrors your own play: 0 Glimmer. It has too many small parts, and its XP bound is cumulative, not weekly. |
| Tank-sitting | **6 / 10** | **7.5 / 10** | The round's best accounting and its best equal-access rule. But its headline reward is Glimmer on the floor, the axis with the least headroom, and most of what it shows is existing clocks ticking while you look away. |

Neither pitch has a fatal flaw. Build on Night Watch's watch and night table, and graft in tank-sitting's sizing rule, shadow, dish and data path (§3).

## 1. Night Watch: fun 8, not overwhelming 8.5

**What pulls**
- **A rhythm of finds.** Each bell draws one discovery from one weighted table, with pity on new visitors and notes, 12 bells a week (NW:64-67,105-114) [V]. It is one system that always has something new, and never a pile to clear [I].
- **Watching enriches the live tank.** A Night Note gives a species one of six shared night behaviours, which the in-game tank then plays at server night (NW:66,99-103) [V]. Of everything in the round, this best answers "the tank coming alive" (OF:175) [I].
- **The night celebrates fishing.** Finds exist only for fish you caught and pages you charted (NW:47-48). The Keeper's sky puts a star over the water for each Legend you hold (NW:78) [V].
- **Care and genetics get moments.** A courtship dance reveals a hidden trait, up to 3 a week (NW:69,258), and a spawn can finish under the watch [V].
- **WoW-shaped.** A weekly lockout "like a raid lockout" (NW:19), no real-night window or moon phase (NW:37), and a parchment Night Log with one login line (NW:190-205) [V].
- **Safe by construction.**
  - It pays 0 Glimmer (NW:52,148). Every 10 direct XP put 1 XP in the journal, and bells only write it into the Wayfarer bank, which pays out only beside catch XP (NW:127; KP:316). So a screensaver with no fishing levels nothing (NW:184) [V].
  - I re-derived its table: 8.2-8.7 % of a steady week's XP, and the level cap at most 12.7 / 8.1 / 6.0 days sooner at C = 40 / 80 / 120 (NW:131-144) [I].

**What hurts**
- **The bound is cumulative, not weekly.** The journal pool has no cap (NW:256), and NW:142 concedes that one week can exceed 10 %. Say a player fishes for 5 weeks without watching and then rings the bells. Watch XP then reaches 26 / 30 / 36 / 37 % of that week's XP at C = 30 / 40 / 80 / 120 (late game), held back only by catch XP [I, MOD]. The fix is in §6.
- **Nineteen mechanics** (NW:60) work against "few, deep systems over many shallow ones" (BR:108). Dreams, vignettes, runs, the school's stages and the bottle are thin. The bottle also repeats K64's rumour, with its own 3-day window (NW:75; GDD:203) [V].
- **Art doubles.** A public companion ships original art (CA:21). So each watch-only visitor and memento, plus the Bloom and the sky, needs a second, non-Blizzard drawing besides its in-game model [I].
- **In-game parity is not sized.** If Forever logs out AFK characters at around 30 minutes (NW:294), the in-game door rings about 3 bells a sitting, while a screensaver rings 12 unattended [I].
- **Its data path is superseded.** It writes a stub addon's SavedVariables (NW:272-274). CDC rejects that, because two programs would write one file, and recommends a companion-owned addon folder (CDC:281-283) [V].
- **"Full Bloom" pays for time watched.** It takes 120 lifetime bells, about 20 hours (NW:74,243,262) [V].

## 2. Tank-sitting: fun 6, not overwhelming 7.5

**What pulls**
- **The best accounting in the round.** Every cap derives from played time and is shown, unlike the VT's hidden cap (TS:39-41,140; VT:276). Its town-rate and active-week cells re-derive exactly from GDD §6.4 [I].
- **Every cap fits one short inn sitting** (TS:170-173), and the pour window T5 shrinks to fit the AFK-logout probe. This rule is what makes the in-game door equal.
- **Shadows beyond the glass** (M14, TS:153). A silhouette of an open lead's species names the water, which points back to fishing without a new rumour system.
- **A dish for the night** (M11, TS:150). You pick who comes, and it is a Glimmer sink with a decision, refunded if no sitting serves it. It is Neko Atsume's food-and-visitors loop (VT:414-415).
- **Sound rulings.** A second-screen tank while you play counts as played time, not a sitting (TS:79-81), which answers SS:194. The ledger carries time, not loot, and is claimed only once (TS:303-314). It adopts CDC's option B (TS:347-356).

**What hurts**
- **The headline is currency.** The login line and the strip lead with "3,334 Glimmer settled" (TS:274,282), the very thing the owner named. The share even pays a player who never fishes, up to 1/7 of their town income (TS:209). Its discovery is the existing visitors re-weighted (M8, M10, M12), so once the 30-minute pour ends, the glass mostly shows what play already shows [I].
- **Glimmer has the least headroom.** One for seven brings the one-time-sink finish 4.3 / 3.6 / 3.5 h sooner at C = 40 / 80 / 120: 3.5-3.9 %, uncompounded [I, MOD]. The owner's window is "roughly 1.5-3 months" (OF:133). At C = 120 the GDD finishes in 46 days (GDD:358), so the share takes it under 1.5 months [I].
- **The 8.3 % bound leaks under K42.**
  - The town rate drops rested and Kinship (T4), so the sitting's multipliers get the whole ×4 cap, while play must share it (GDD:181).
  - Once the non-fishing product passes ×2.32, the share exceeds 8.3 % of tank income: 10.7 % at ×3 and 14.3 % at ×4 [I, MOD].
  - Late play looks able to reach about ×2.5 [I].
- **Fork 1 A is ambiguous.** M17 says AFK stops counting as played time (TS:166), but the fork itself names only AFK *while resting* (TS:403). The narrow reading leaves open-world AFK at the uncapped town rate, unless TP1 finds a logout. NW2 states the broad rule outright [I].
- **The share lapses.** It is a rolling 7-day allowance (T3), so Glimmer you did not sit for is gone. TS:392 rejects that shape for daily allowances [I].
- **Rested by the glass** (M7) is worth 0 at the tuning (TS:141), and it lets screensaver users skip the inn.

## 3. The combined design: ten mechanics, one system

Both doors run one pure module, `Sim/Idle` (TS:34), under the same caps.

| # | Mechanic | From | Rule |
|---|---|---|---|
| 1 | One watch, two doors | NW §1.1; TS M17 | The screensaver while WoW is closed, or the Watch view in a rest area (lantern button or `/aquarium watch`; auto-open on AFK is opt-in). Time counts only while it shows. A second-screen tank during play is played time |
| 2 | The idle state | NW2 | AFK anywhere, the Watch view or WoW closed pauses the played clock, as at logout. The 15-min no-input fallback applies only if the AFK probe fails |
| 3 | Bells and the night table | NW #1, #14, NW4; TS T5 | One draw a bell, NW4's pity, 12 a server week. A dream fills a bell with nothing eligible. The AFK-logout probe sets the bell length, so one inn sitting can ring the week's 12 |
| 4 | The journal | NW3, plus §6's drain | 1 XP per 10 direct XP. Bells write it into the Wayfarer bank. Journal XP pays out at most 1 per 4 catch XP |
| 5 | Night visitors and mementos; tonight's dish | NW #4-#5, #17; TS M11 | 7 visitors and 7 mementos, outside the Visitors' Log totals, Comfort's floor and sets. Holiday variants are cosmetic and yearly. The dish, paid for in play, weights who comes, never how many, and never the orca (M11's rare-pair guard) |
| 6 | Night Notes and behaviours | NW #3, #10 | One note per species on display. Its behaviour plays in the in-game tank at server night. Schooling is one of the six behaviours, not a 3-stage track |
| 7 | Courtship reveals | NW #6; TS M13 | At most 3 hidden traits a week, in a fixed order. A mythic carrier's night glint is noted on its card |
| 8 | The Nursery's clocks | NW #7-#8; TS M1-M2 | A server day with a bell and the steward slotted counts as a day of care, once per fish (NW7). Watched minutes advance a running spawn. 0 throughput at the tuning |
| 9 | The shadow behind the glass | TS M14 | Once a sitting, for an open lead. It names the water and is never a Legend sign. It replaces the bottle |
| 10 | The record | NW #11, #15-#16, #18-#19; TS M16 | The Night Log, one login line, the Keeper's sky and night decor, the Moonlit Bloom grown by finds, and one 0-XP Feats category with a title. TS's guard applies: no Feat for hours watched or nights in a row |

## 4. Cuts

- **TS M6, the share.**
  - The owner asked for discovery over raw currency (OF:175). The share is the only recurring Glimmer, pays even a non-fisher, lapses, leaks under K42, and takes C = 120 under 1.5 months (§2).
  - If the owner wants the VT's motes anyway: one for fourteen, at most 1 h a week. That brings the finish 1.8-2.2 h sooner and stays at or below 4.1 % of tank income below ×2.32. Cap the town rate's multipliers at ×4 ÷ (1.5 × 1.15) [I, MOD].
- **TS M3, M4, M5, M7.** The steward's rounds (NW2 freezes hunger, so nothing needs feeding). The ray seer's idle study (courtship covers reveals, and it was half of the screensaver's no-login asymmetry: TS:174-177; the care-day half stays, bounded at once per fish by NW7). Companions at work (moot at 0 Glimmer). Rested by the glass.
- **TS M8-M10, M12, M15.** Counted rolls into the Visitors' Log with their XP, passers-by as a rule (ambience needs none), quiet-hour weights, regulars and idle-event XP. The journal replaces their XP.
- **NW #9, #12, #13.** Passing runs (the sky already shows charted pages), the bottle (a second rumour) and companion vignettes (seven animations, each drawn twice).
- **NW #10's stages and NW9's trigger.** Fold schooling into the Notes, and grow the Bloom and "Full Bloom" by night finds, so no reward counts hours watched (TS:160).
- **NW §9's data path.** Use CDC's option B. The addon cannot empty a file in an addon folder, so it saves `ledgerClaimedThrough`, the export echoes it, and the companion prunes (TS:352-356).

## 5. Rulings where the pitches disagree

- **Idle-only content: allowed if watch-only, never screensaver-only.**
  - TS has nothing idle-only (TS:45,397). NW makes its night layer watch-only (NW:311-313).
  - Both doors work on every OS, so no player is behind, and the layer stays outside every total and meta-Feat (NW:55).
  - A watch with nothing of its own has no reason to exist [I].
- **Allowance shape: NW's weekly reset passes, and TS's rolling share fails.**
  - With 0 Glimmer, a skipped week only delays finite, pity-backed finds, and forgoes at most 3 reveals that Study or the ray seer also give.
  - The journal never lapses. The share does [I].
- **The in-game door counts only while the Watch view is up, not whenever you are AFK (TS:78).** The decision says "watching" (OF:171). The opt-in auto-open and #3's sizing keep the doors equal [I].
- **Companion previews.** Both pitches narrow CDC's "animation only" rule (CDC:269). Allow previews only when the companion runs the same `Sim/` code (TS:359-361), labelled "settles at your next login". The addon's claim wins.
- **The dish, flagged for the synthesis.**
  - NW §2.1 gives its visitors no food weights yet. With the clock paused (NW2), the food's own effect is void, so its Glimmer buys only a weighting.
  - That follows the GDD's own food-weights-visitors rule (GDD:540), but check it against "Glimmer never buys better odds" (OF:100).

## 6. The right ceiling

At the 2 h/day tuning, C = 30-120, re-derived from NW §4 [I]:

| Axis | Ceiling | Proof |
|---|---|---|
| Keeper XP | ≤ 10 % of direct XP, cumulatively (≤ 9.1 % of all XP). 8.2-8.7 % in a steady week. No week above 11 / 13 / 16 / 18 % of a normal week's XP at C = 30 / 40 / 80 / 120 | 0.1 ÷ 1.1; NW:131-140; the ¼ drain below [MOD] |
| Level cap | At most 12.7 / 8.1 / 6.0 days sooner at C = 40 / 80 / 120 | NW:144. KP:335's target 6 still holds at 127 and 148 days |
| Glimmer | 0 recurring. Reveals worth ≤ 600 a week (≤ 1.2 % from week 3) | NW:148-157 |
| Growth, breeding, rested | 0 above a daily player | K5, K18, K19; NW:161-162 |
| Codex, Lunkers, Legends, pity, orders, power | 0 | NW:52-55; TS:93-98 |
| Discovery | 12 draws a week from a finite, cosmetic layer | NW1, NW §2.1 |

- **The ¼ drain makes the weekly ceiling hard.**
  - Journal XP pays out at most 1 per 4 catch XP.
  - In NW §4.2's rows it holds back only C = 40's first week, by 70 XP, which pays the week after. It loses nothing: a long-unwatched journal pays out over several weeks instead of one [I, MOD].
  - A rested-style cap on the pool would also bound the week, but an unwatched week would then lapse.
- **Why XP and not Glimmer.**
  - The owner asked for discovery over raw currency (OF:175).
  - XP has headroom: the level cap moves from 140 to 127 days at C = 40, inside K113's 120-170 (KP:335).
  - Glimmer has the least: at C = 120 the finish (46 days: GDD:358) already sits on the owner's 1.5-month floor (OF:133) [I].
- **Both ceilings need the AFK fix.**
  - Both pitches read GDD:133 as counting AFK as played time [I]. Then one AFK evening in town is worth 32 % (TS:62) to 41 % (NW:22) of a week, a bigger leak than any screensaver.
  - NW2 closes it, but only once the AFK probes run (TS TP1-TP2; NW:293-294).

## 7. Currency against discovery

- **One payout line, and everything else is a find.**
  - The only recurring payout is the journal's XP, which mirrors your own direct XP.
  - All the rest is discovery (visitors, notes, courtship, the shadow), care timing (days of care, spawns) or cosmetic (mementos, the Bloom, the sky).
- **The login line leads with choices and finds, and ends with XP.** For example: "Night Watch: 9 bells over 3 nights · 4 roe await you · the White Wanderer (new) · 2 Night Notes · a courtship dance · journal 212 XP (Wayfarer)". It has no Glimmer line and no toast.
- **In proportion:** every bell brings a find, until the finite layer is done and some bring only a dream. XP is the footer line, and at most 9.1 % of the Keeper bar [I].
