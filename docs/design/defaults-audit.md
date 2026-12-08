# Defaults audit: round 3's 57 defaults and the AFK design's five

Date: 2026-12-07 · Status: an audit aid for the owner. It adds no decision anchors, and no `Decided:` trailer may point
at it.

You confirmed all of these on 2026-12-07 ("Defaults ok.": `owner-forks.md#decided-round3-defaults-2026-12-07`). A veto
is still welcome: name the V number, or the AFK item, and the veto amends that record and re-edits the docs that rest on
it. Three defaults carry other docs, so vetoing one re-edits more than its own line: **V25** (the XP curve), **V26**
(chamber deeds) and **V57** (the Wayfarer bank) (`consolidation.md` §7.4). Each row gives the default now, what an earlier
text had instead (what a veto would bring back), why the consolidation chose the default, and what else a veto would
touch. Q4's three attached defaults: the watch log is V49 below; Art-3 and signing were confirmed with your Q4 answer
(`owner-forks.md#decided-companion-order-2026-12-07`), have no V number, and keep their options in `forks-round-3.md` Q4.

**Key.**
- **Cites.** `gdd@2568ef7 §6.8` is that section as it stood before the consolidation (commit 2568ef7; `forks-round-3.md`
  calls the same text `@23fcf90`, and git shows the two identical). A cite without `@` is today's doc. A bare "fork N X"
  right after an `@` cite is in that same old doc. kp = keepers-path, ds = depths-and-shores, dc = desktop-companion,
  idle = idle-progression.
- **Records.** D-numbers are `consolidation.md` §3's decision records. S-numbers are items your own decisions settle
  (§7.3). PIL-, F-, CON- and CR- items are audit findings (§5). PQ-n is a question the pacing tool left open (commit
  b10f064). "Checker #n" is item n in `docs/design/checks/<doc>.md`. K-codes are the numbered constants. R-numbers are
  the planned releases, R1 first (§4.4). P-numbers are probes, tests run in the real client (§4.2). Codes such as FS1 or
  CX18 are feat IDs in feats.md.
- **Words.** A *likeness* is a defeated boss living in a chamber, never owned. A *livery* is a look a companion wears. A
  *Reliquary* is a water dungeon's relic set. The *Wayfarer bank* holds non-fishing XP until your catches draw it.
  *Reflection* is idle XP, paid only beside XP you earn by playing. *Comfort* is a chamber's decor budget. *P33* is the
  probe that tests reading the AFK flag. *C* is catches per fishing hour.
- **"Nothing written"** means no doc or audit offered an alternative, so a veto would need a new design.
- **Evidence.** A reading of the design docs and their git history. Nothing here is stub-verified or client-verified.
  [I] marks Claude's reasoning, and [L] a lead: a wiki, forum or addon comment, not verified.

## Look and decor

| V | Default now | What a veto restores | Why the default | If vetoed, also changes |
|---|---|---|---|---|
| V2 | One role per creature model: fish body first, then companion or livery, boss likeness, visitor. One source per decor piece. The halibut keeps the only mana ray; the ray seer's look is "ID TBD". | Shared models and pieces: the ray seer as mana ray 130113 (gdd@2568ef7 §6.8, companion table); makrura, sea snake, gilgoblin and siren as base visitors (gdd@2568ef7 §6.8); the seven night visitors (idle@2568ef7 §2.4); coral 201354 and coral tree 201355 in both the Azshara reef set (gdd@2568ef7 §6.8) and the Reef (feats@2568ef7 §4, rungs 1 and 9). | A model means one thing (gdd §7's channel rule); a piece granted twice is a wasted reward; "fold any overlap together" (D3). The idle checker flagged the duplicates (#10). | V4, V5, V6, V9 and V37 rest on it. Ends the re-picks that R6 and R10 wait for (gdd §6.8; idle §8). |
| V7 | Reward decor from Feats, the night, holidays and social chapters is *display decor*: no Comfort cost, no credit toward the 80 % mood floor or a set. | Feats decor costs Comfort and counts toward the 80 % floor, though in no set (feats@2568ef7 §7); the Reef costs 8 (feats@2568ef7 §4). Holiday decor already got no floor or set credit (gdd@2568ef7 K36). Night mementos already counted toward neither the floor nor a set, but cost Comfort (idle@2568ef7 K306, K312). | One rule, not three. Closes a leak where a social chapter's sign lifted production through the mood floor (feats checker #1; D19). | Reopens that leak. K36. |
| V9 | One growing centrepiece, the Heritage Reef. The Moonlit Bloom becomes its night glow; Paragon centrepieces go; the murloc village is one decor set. | The Moonlit Bloom, a coral bed growing at 1/8/20/35 night finds (idle@2568ef7 §2.2, K312); 12 Paragon centrepieces (gdd@2568ef7 §6.5, R8); a four-stage murloc village (ds@2568ef7 §3.7, K92). | Fold overlapping systems: "few, deep systems" (D20; your lean decision). | K312 and K92 return; R8 regains its centrepieces. |
| V10 | Each chamber has three look slots, backdrop, light and trim; each preset has one source. D21 adds one Codex cover slot. | The GDD's five stacked layers, frame, backdrop, water, light and sound (gdd@2568ef7 §6.8), with looks added per doc (feats@2568ef7 §4, "Looks are options"; ds@2568ef7 §2.4: vistas, Fathomlight, trim emblems). | One home per look (D21). | The frame stays a trim either way: ui-style binds (D60, S9). Emblems could return to trims (V11, V35). |
| V11 | One crest: an emblem you pick, shown in your Keeper's Path header and to guildmates. The Standard is its banner. | The crest only on social surfaces: the Guild Waters card, visits, tokens (ds@2568ef7 §2.8; feats@2568ef7 rung 11). Reliquary emblems pinned on chamber trims (ds@2568ef7 §2.4). | One crest, which a solo or Trial player can see (D22; feats checker #11). | ds §2.8, feats §5, HELLO's crest field. See Claude's view: ui-style has no header band. |

## Visitors and the night

| V | Default now | What a veto restores | Why the default | If vetoed, also changes |
|---|---|---|---|---|
| V3 | Every kind of visitor is a row of one table (K30), with a source tag; one visitor per chamber at a time. Pet-journal guests are cut. | Separate classes: apparitions, the court, sighted rares, incursions and pet-journal guests (ds@2568ef7 §2.1; ds@2568ef7 fork 10 A); night visitors outside K30 (idle@2568ef7 §2.4); the Lunker call and the boss "shadow" triggers (ds@2568ef7 §2.1, §2.7). | Four overlapping kinds of visitor (depths checker #7) fold into one table, and the roll gains its missing rule (D16). | V8, V36, V37, V43. P29 widens to the pet journal (D43). |
| V4 | The night roster keeps the murloc lamplighter and bubble wisp and re-picks five (ID TBD). One rare hammerhead, the Feats one. No memento pity beyond K306's 3rd-visit guarantee. | The seven: White Wanderer, moonclaw crab, murloc pup, lamplighter, deepwater hammerhead, bubble wisp, passing orca (idle@2568ef7 §2.4, K306). Memento pity: the findings audit's F-78 (consolidation §5.7). | Under V2, four of the seven share a model with a Feats reward, and the hammerhead yields to the Feats one (D3). Round 2 put visitors and their gifts outside pity (D51). | Needs V2 vetoed too, or the Feats showpieces clash. R10 stops waiting on re-picks. |
| V5 | A boss with a likeness lends no livery. The five rares that lend liveries (Scalebeard, Krek, Lord Angler, Duke Hydraxis, Princess Tempestria) never visit. | Kill liveries from bosses that also have likenesses: Ghamoo-ra, Kresh, Gelihast, Cookie, Mutanus, Hydrospawn, Viscous Fallout, and the kelp tender's Primeval look; those five rares visiting too (ds@2568ef7 §2.1, K84). | One boss never shows twice on one screen (D17, D3). | ds §2.1's livery table. All after v1.0 either way. |
| V6 | Incursions are cut: Old Serra'kis, Gahz'rilla and Saltspine stay likenesses, and the Lurker wears no boss look. Nothing wards the Lurker off; switch it off instead. | Incursions: those three circle like the Lurker and pay its purse (ds@2568ef7 §2.1). Wards: the tide spirit's (gdd@2568ef7 K59), the turtles' Ward act (ds@2568ef7 K74). A jaws plaque for 25 drive-offs (ds@2568ef7 §2.1). | An incursion paid at least 3× the Glimmer of the visit it replaced (depths checker #2; D18). An opt-in player wants the purse. | The tide spirit's second job (K59), K74's Ward act, a plaque (V40). |
| V8 | Visitor XP and gifts are derived from the visitor table's size and arrival rule (K30), not an hourly guess. | Hourly guesses: 30 Glimmer of gifts an hour from Keeper 8 (gdd@2568ef7 K35); 6 visitor XP an hour (kp@2568ef7 §2). | Neither hourly figure came from K30: K35's gift rate (gdd@2568ef7 known issue 19) and KP's visitor XP, which no K-row gave (PQ-1; D16). | The pacing tables (gdd §6.4, kp §2). |
| V43 | Night visitors appear only through the watch, through either door. | Also rare in ordinary night play (idle@2568ef7 fork 4 B). | They stay a watch reward (idle@2568ef7 fork 4 A; D16). | K30's night rows; K306. |

## Food, the stall, rumours and auras

| V | Default now | What a veto restores | Why the default | If vetoed, also changes |
|---|---|---|---|---|
| V12 | The stall sells a fixed list; nothing rotates by date. Recorded against it: the Virtual Tank's market rotates daily [L]. | A stall that rotates by server date (gdd@2568ef7 §8), and the Stallholder talent, +1 stall slot (kp@2568ef7 §4.2; gdd@2568ef7 K56). | Stock that changes by date rewards checking in daily, which your lean decision bars (D23). | Decorator's Eye back to 2 ranks (D12); ui-style's stall line (Q7 (b) took it out). |
| V13 | Cooking a fish dish gives 1 free serving, at most 21 a server week. It no longer banks 10 XP. | At most 3 a day (gdd@2568ef7 K52); 10 banked XP a dish, 10 dishes a week (kp@2568ef7 §3.2). | The same rate with no daily rhythm, and one count per dish (D9; CR-13). | K105's weekly ceiling back to 1,360 from 1,260 (D9). |
| V14 | Rumours hold until caught, at most 3 at once; an inn visit brings a new one. The feat CX18 Rumour Has It is cut. | One rumour a day, lasting 3 days (gdd@2568ef7 K64, §6.9); CX18, "catch 5 species while their rumour holds" (feats@2568ef7 §3.2); Tall Tales as +1 rumour day (kp@2568ef7 §4.2). | The daily drip and its 3-day window were a timer (feats checker #4); CX18 could close for good (feats checker #3; D26). | Tall Tales reverts (D12); First Legend pacing (gdd §6.4). |
| V15 | The Epic+ aura and the Legend's page aura are one "resident's aura" row (K7). Shoaling's +5 % stays. | Two rows, each in the ×4 cap's list (gdd@2568ef7 K7, K40, K42). For the Shoaling half: the pillars audit's cut (PIL-49, consolidation §5.7). | One row. Shoaling is in the approved trait table, and cutting it would force a talent rework (D24). | Cutting Shoaling means reworking Tidy Shoals (D24). |

## Keeper levels and XP

| V | Default now | What a veto restores | Why the default | If vetoed, also changes |
|---|---|---|---|---|
| V16 | Every level pays 10 × L Glimmer (12,740 in all). The bigger purse comes only from the milestone choice. | Rank levels 10/20/30/40/50 pay 100 × L instead (26,240 in all: kp@2568ef7 §4.1, K106). | Rank levels paid 100 × L twice, with the milestone Purse (D10). | +13,500 Glimmer in K115's finish check (D10). |
| V17 | The Wayfarer bank and night reflection show as one "banked XP" line; each pool keeps its own draw. | Two lines: the Wayfarer's (kp@2568ef7 §5.2, §5.3) and reflection's (idle@2568ef7 §5). | One idea, "XP that waits for your catches", had two names (D8). | V55's login strip. |
| V18 | Weekly allowances on adjacent XP (quests and dungeon boss kills; raid bosses join with R9) stay, resetting with the weekly orders. | kp@2568ef7 K105 already had them. A veto takes the pillars audit's cut instead (PIL-9, consolidation §5.7). | An unused allowance takes nothing earned; without them, one recurring source could fill the bank alone (D9). | K104-K105; V57. |
| V19 | Progress from before install counts only through Feats, whose XP waits in the bank. No Glimmer, no per-standing XP, no per-point skill XP for it; live play pays both. | The findings audit's F-39: standings and Fishing points held at install bank XP too (consolidation §5.3, §5.7). kp@2568ef7 §3.2 already paid nothing for standings held at install. | One retroactive path, by the lean rule; the cost is a smaller veteran lump (D11; CR-10). | kp §2, §3.2; feats K204. |
| V25 | The XP curve is 50 + 15·L^1.5, cap 50, built from R1. Level 50 is the end; XP past it shows on hover. *Carries other docs.* | The GDD's 25 + 12·L^1.5, cap about 23 % sooner (gdd@2568ef7 K27; kp@2568ef7 fork 2 B), or cap 60 (fork 2 C). After the cap: raise it by 5 with the Shore (kp@2568ef7 fork 7 C, parked). The Keeper's Bounty cannot return: your lean-ups settle it (S4). | Fast early levels and the GDD's mid-game (kp@2568ef7 §1); built in R1 to avoid a later migration (D7, D6). | idle §1.4's proof, the Feats pacing (feats §4), K113, tools/pacing.lua (consolidation §7.4). |
| V26 | Keeper levels 10, 20, 25 and 30 each grant a chamber deed with 2 free slots; paid tiers unchanged. *Carries other docs.* | Levels only put chambers on sale (gdd@2568ef7 K26; kp@2568ef7 fork 3 B). Fork 3 C, a free first tier, stays struck (V52). | A level delivers a new water at once: your "tank expansion" (kp@2568ef7 §4.3; D13). | The Shore's level-35 deed (ds §3.1, K88); R6's deeds; K115. |
| V27 | A pick-1-of-3 every 5 levels, 10 in all: keepsake, purse or provision. No power; a passed keepsake returns. | Every 10 levels, 5 larger choices (kp@2568ef7 fork 4 B), or power options too (fork 4 C). | Inside your "every 5-10 levels" (kp@2568ef7 §4.4, fork 4 A). | K107; V16's bigger purse. |
| V28 | The goal tracker shows while you fish or pin a goal; at most 5 lines; never a pity counter. | Off by default, opened from the Path window (kp@2568ef7 fork 8 B), or always shown (fork 8 C). | kp@2568ef7 fork 8 A; pity on hover only (your lean-ups). | K110; feats K213's pins; ui-style's tracker row (Q7 (a)). |
| V29 | Guild play pays no XP. | A small banked amount: 10 per guild visit, 5 a week (kp@2568ef7 fork 6 B). | Power never rests on social play; Trial accounts can't send (kp@2568ef7 §3.2, fork 6 A; D15). | K105. The holiday half is settled (S5). |
| V56 | Keeper rank titles use one title colour; quality colours mean item quality only. | Rank titles in quality colours, white → green → blue → purple → orange → artifact gold (kp@2568ef7 §4.1, §4.5). | ui-style rule 8, one meaning per channel. D14 calls it "a judgement, not a MUST". | kp §4.1, §4.5. |
| V57 | The Wayfarer bank: adjacent XP (cooking, quests, zones, boss kills, reputation) waits in a bank your catches draw at most 1:1. *Carries other docs.* | The GDD's daily cap: non-fishing XP at most 25 % of a server day's XP (gdd@2568ef7 K38; kp@2568ef7 fork 1 C). Or the bank drawn on the Keeper bar as a second fill (fork 1 B). | Fishing stays the largest source by construction; a boss killed before you fish still pays (kp@2568ef7 §3.3, fork 1 A). | Depths kill XP (ds K83), Feats' banked XP (feats K203), idle's proof (idle §1.4); V17-V19. |

## Feats

| V | Default now | What a veto restores | Why the default | If vetoed, also changes |
|---|---|---|---|---|
| V20 | Feat points use WoW's 5 / 10 / 25 / 50; chapters and Feats of Strength are worth 0. | Points 1-4, the old Tidemark values (kp@2568ef7 K103; ds@2568ef7 K85; feats@2568ef7 fork 1 B). | Reads as a score at a glance and can't pass for Forever's spendable Legacy Points (feats@2568ef7 fork 1 A; D30). | Every milestone threshold (K205); XP per point (K203). |
| V21 | Seasons, Guild Waters and the Night Watch are zero-point chapters with their own titles; the Depths score. | The Depths as a zero-point chapter too (feats@2568ef7 fork 3 B), or cosmetic-only points for Seasons and Guild Waters, with two totals on screen (fork 3 C). | One number: a Trial account or an off-season login sees the same ladder; dungeons bolster the tank (feats@2568ef7 fork 3 A; D30). | Feat totals. Under Q3 B the Depths' points come after v1.0 anyway (feats §3.11). |
| V22 | 5-point feats go to the trip summary and the login ledger, not a toast. Toasts: 10+ points, metas, Feats of Strength, crossed milestones. | One toast per feat (feats@2568ef7 §8, K211). | A new account's first minutes would stack toasts; your lean decision bars notification spam (D32). | K211. |
| V23 | FS8 Uncharted and CX17 Discovered Here are cut: no feat rewards a gap in our data. | FS8, a fish the catalogue doesn't know (feats@2568ef7 §6); CX17, a species caught on a page that doesn't list it (feats@2568ef7 §3.2). | Both close as the catalogue fills, so they become missable (feats checker #2, #17; D33). | Feat totals (K202). |
| V24 | Hearthside (AZ8) counts 10 zones where you logged out resting. | 10 different server days (feats@2568ef7 AZ8; gdd@2568ef7 K58: "10 nights logged out in an inn"). | Feats never count days (feats checker #5; D33). | The AZ17 meta. |

## Dungeons, the Depths and the Shore

All of these ship after v1.0: the Depths in R9, the Shore in R11-R12 (`owner-forks.md#decided-depths-after-v1-2026-12-07`).

| V | Default now | What a veto restores | Why the default | If vetoed, also changes |
|---|---|---|---|---|
| V30 | A defeated boss can live in a chamber as a likeness, or visit; never an owned fish. | Visitors and liveries only, with statues as Reliquary centrepieces (ds@2568ef7 fork 1 B); or owned boss residents (fork 1 C, against design rule 1). | A likeness is not a fish (ds@2568ef7 fork 1 A; D36). | Reliquary centrepieces; V39. |
| V31 | Catches made inside a dungeon also fill its Depths page and can be Depth Legends. | Depths pages use home water only, and there are no Depth Legends (ds@2568ef7 fork 2 B); inside catches still count for the tank (S12, your tank-scope decision). | ds@2568ef7 fork 2 A, the doc's recommendation. | DP15 Deep Legend; P26. |
| V32 | A complete relic set gives +5 %, like every set. | Reliquaries purely cosmetic (ds@2568ef7 fork 3 B). | ds@2568ef7 fork 3 A. Fork 3 C is removed (S7). | ds §2.9's power table. |
| V33 | Real drops unlock nothing without a kill-count floor, shown on hover. | Floors on everything (ds@2568ef7 fork 5 B), or nothing unlocks from a real drop (fork 5 C). | The addon rolls nothing itself (ds@2568ef7 fork 5 A). | K82; FS11, FS12. |
| V34 | Boss marks are wild on their home waters from day one; kills add no Wake. | The Wake: each kill banks 25 home-page catches at ×3 mark odds (ds@2568ef7 §2.7, K81); or marks only after a kill, at ×10 (fork 6 C). | A fourth pay-by-catches pool for one effect; the awakening already sends you back to the rod (D37). | K81; the Wake's trip-summary line. |
| V35 | A raid gives a feat (DP19), a vista and a crest emblem. | The emblem pinned to a chamber trim (ds@2568ef7 §2.5), or nothing until an aquatic raid opens (fork 9 B). The name "raid crowns" can't return (trade dress: D62). | Emblems never go on trims; one crest (D44, D22). | V10, V11. |
| V36 | The addon reads your titles (for FS1), never your pet journal. | Pets in your journal visit as guests, and "Master Angler" gilds the tank header (ds@2568ef7 fork 10 A); or read neither (fork 10 B). | Guests are cut (V3); FS1 alone recognises the title (D43, D39). | V3, V40; P29 widens. |
| V37 | Shore settlers are visitor rows, called by catches, kept by places, never owned. | Owned, bred settlers with a Pattern trait (ds@2568ef7 fork 7 B), or visitors only (fork 7 C). | Owned settlers need a new record type, a wire bump and a migration (ds@2568ef7 §3.4; D40). | K90; R11. |
| V38 | After the Shore, later expansions are a template and four names, reserving nothing. | The parked roadmap: Fathoms, Wellspring, Stormtide and Beyond the Breakers, with habitats, marks and gates (ds@2568ef7 §4, K93), plus four early returns (pirate cove, Hydraxian emissary, a Hyjal basket, and raid crowns, which V35's raid emblems already cover under a name that can't return: D62). | The lean rule: ds@2568ef7 fork 8 C over A. D41 says "a veto restores the parked table". | K93; the parked rungs (old R11-R15: ds@2568ef7 §7.1), renumbered after the Shore's R11-R12; four mark values. |
| V39 | Depths pages carry fishing stars only; the Hall of Depths folds into the page; a first kill pays one bundle: relic piece, likeness (water bosses), banked XP, feat progress, no Glimmer. | ★ Sounded for kills and the Sounded I-III feats (ds@2568ef7 §2.3; feats@2568ef7 DP2-4); the Hall of Depths with Bronze, Silver and Gold plaques (ds@2568ef7 §2.5, K78); separate boss forms such as apparitions (ds@2568ef7 §2.1). | Six boss forms fold into one bundle (D27, D36; depths checker #7). | DP2-4 and the title "Sounder of the Deep"; K78. |
| V40 | Cut: the regalia ladder, the relic banner, the Spoils shelf, for-show plaques, the gold plaque for an Extravaganza win, the Master Angler header lettering. | All of them (ds@2568ef7 §2.1 for the jaws plaque, §2.4, K86, and §2.5), and the gold plaque for a quest 8193 win (gdd@2568ef7 §6.7, §6.9). | Reveals follow one rule and quality colours mean quality; each recognition lives once, as a Feat of Strength (D38, D39). | The banner needs a ui-style row; K61. |

## The watch, the screensaver and the second screen

| V | Default now | What a veto restores | Why the default | If vetoed, also changes |
|---|---|---|---|---|
| V41 | The watch pays reflection XP only, never Glimmer. | Finds only, 0 XP (idle@2568ef7 fork 1 B); or a small Glimmer share, 1 h of base production per 14 played hours (fork 1 C, also struck by V52). | Discovery over raw currency, as your screensaver decision asks (idle@2568ef7 fork 1 A; D50). | idle §1.3-§1.5's proof. |
| V42 | Watching never touches the Nursery. | A watched day counts as a day of care once per fish, and watched minutes advance a spawn (idle@2568ef7 §2.2, K310; fork 3 A); the "By Moonlight" feat. | It added no throughput but gave the screensaver gains the in-game door lacked (idle checker #3; D47). | K301's exemption. Under Q5 A it would need recasting in played hours [I]. |
| V44 | Unrung bells and unused courtship reveals carry over one week (at most 24 bells and 6 reveals after a skipped week). The shadow comes at most 3 times a week. | No carry-over (idle@2568ef7 fork 5 A), or at most 3 bells a day (fork 5 C); the shadow at most 1 a day (idle@2568ef7 K311). | "Lost at the reset" is FOMO (idle checker #4; D48); a daily shadow rewarded watching every day (idle checker #5; D49). | K303, K309, K311. |
| V45 | Tonight's dish is cut. | A free dish you pick; the next new night visitor is the one that favours it (idle@2568ef7 §2.2, K307), with the "Tonight's Guest" feat. | It only ordered first visits and went inert once the roster was met (D46). | K307; the save's `dish` field. |
| V46 | The screensaver shows finds through the shared Sim code, marked "settles at your next login". | Animation only; finds appear in the Night Log at login (idle@2568ef7 fork 6 B). | Its condition, a Lua 5.1 runtime in the companion, is met (idle@2568ef7 fork 6 A; dc §2.2). | — |
| V47 | The live second screen is the in-game span, or `CreateWindow` if the span probe shows it opens a real window. | The span with only our own minimal viewport (dc@2568ef7 fork 1 B), or a window fed from the save file, not live (fork 1 C). | Live, clickable, real WoW art (dc@2568ef7 fork 1 A); the fork had left out CreateWindow, the doc's own best case (dc checker, its "Outside the claim" list). | dc §2.1. |
| V48 | In combat the pinned tank steps down to Focus 3D, then icons; its clicks wait for the paused sim. | Full 3D always (dc@2568ef7 fork 2 B), or the tank pauses in combat (fork 2 C). | Your decided look fallback; the sim pauses in combat, so a feed lands after (dc@2568ef7 fork 2 A; CON-28). | K34. |
| V49 | The screensaver is view-only first; then the watch log (one of Q4's three) records watch time only, with R10. | View-only always; the in-game Watch view carries idle play alone (dc@2568ef7 fork 4 B). A Glimmer screensaver stays removed (S6). | dc@2568ef7 fork 4 A; one pay rule (D50); the build order (D52). | idle's screensaver door; P37. |
| V55 | One login strip, with Night Watch and banked-XP clauses. The Night Log is the Visitors' Log's Night section. | A second "Night Watch" strip on the tank window's first open (idle@2568ef7 §5). The Night Log was already that section. | One strip (D29). | V17. |

## Pacing and naming

| V | Default now | What a veto restores | Why the default | If vetoed, also changes |
|---|---|---|---|---|
| V1 | The four pillars (Keeper level, the tank, the Codex, Feats) name the progress tracks; the GDD's six "pillars" become "design rules". | "Pillar" means the GDD's six rules (gdd@2568ef7 §2), as "Pillar 1" did in kp and ds. | One word, one meaning (D1). The four come from the kickoff plan, not one of your anchors (consolidation §1). | consolidation §4.5's rename rows; gdd §2.1. |
| V50 | Pacing never assumes you release fish. | The pacing tool's runs counted releases (D55; open question PQ-4 at commit b10f064). No design doc stated it. | Release stays your choice; every target must hold with release off (D55). | K113 target 6 is no longer at risk: release-off pacing, the default, is what may push the C = 30 level cap past 170 days and force a retune (D55). |
| V51 | A companion arrives within the first hour even at the slowest catch rate (C = 30); prices move, not the target. | Nothing written. The GDD claimed 31-56 min (gdd@2568ef7 §6.3); the tool found 68 min at C = 30 (D56). | Keep K69's target: fix a double count first, then move the steward's price or gate (D56). | K69's first-hour target moves instead; the steward's price or gate (K59) then need not change (D56). |
| V52 | tools/pacing.lua flags any change that takes the fastest finish under 90 played hours; kp fork 3 C and idle fork 1 C are struck. | The old 5 % rule (kp@2568ef7 K115), and the two struck options back on the table (kp@2568ef7 fork 3 C; idle@2568ef7 fork 1 C). | Your "roughly 1.5-3 months" read as 90 h with 30-day months; C = 120 finishes at 92 h. D54 calls 90 h "our guard, not the owner's hard line". | K115; V26, V41. |
| V53 | The renames in consolidation §4.5: release ladder, point milestones, restock log, watch log, trophy chamber, shared chamber, featured feats, Rarities, Guildmates tab, Trophy Hall talent, Restock School. | The old names: milestone ladder (gdd@2568ef7 §14), rungs (feats@2568ef7 §4), Wild Ledger, watch ledger, "the showcase", "showcase chamber" (gdd@2568ef7 §6.10), the Feats showcase pins (feats@2568ef7 §9), Showcase talent, Ledger School, Specimens, the Aquarists tab. | "Milestone", "ledger" and "showcase" each meant two things (consolidation §4.5). | Two can't return: "Specimens" (trade dress: S11, D62) and the Aquarists tab (you approved "Guildmates" in Q7 (b)). |
| V54 | You compare the two boss models in `/aquarium models` and report. | Nothing a veto can restore. The earlier plan named no viewer (ds@2568ef7 §7.2, P32), and your bench-screenshots decision bars Claude; the V line itself says "not vetoable here". | Your bench-screenshots decision (D61; depths checker #3). | — |

## The AFK design's five (idle §2.1)

Confirmed in the same record. What a veto restores comes from idle §2.1 and §2.6, `forks-round-3.md` Q1, or the earlier
idle text.

| # | Default now | What a veto restores | Why the default | If vetoed, also changes |
|---|---|---|---|---|
| 1 | "When AFK" defaults to **Pause the tank**. | Keep watch as the default (idle §2.6 names it and declines it). The old AFK-to-Watch option was off by default too (idle@2568ef7 §2.1). | Keep watch opens a full-screen view unasked, and no window of ours opens by itself (idle §2.1; kp §5.2). | The saved default (`settings.afk`, idle §4.3); the lantern's tooltip. |
| 2 | The Watch view has **no rest-area gate**: it opens anywhere out of combat and instances. | Inns and cities only: it opened there and closed when you left, and AFK opened it only in a rest area (idle@2568ef7 §2.1, K302; the judge's gate, idle §2.6). | Keep watch should work wherever a screensaver would; the caps never depended on place; rested hours still need a rest area (idle §2.6). | K302; Keep watch outside an inn or city would just pause. |
| 3 | **Presence wins**: a cast, catch, movement or tank click in the last 5 real minutes keeps you present. **If P33 fails**, 15 real minutes without presence count as AFK. | Presence half: the AFK flag alone decides (`forks-round-3.md` Q1 A; idle@2568ef7 §2.1, K301). Fallback half: nothing different written; every version used 15 minutes. | So `/afk` while you fish never pauses the tank (idle §2.1). | K301; R1's exit, which checks the tank runs while you fish under `/afk` (idle §8). |
| 4 | **One account-wide setting**, not one per character. | Nothing written: no doc designed a per-character setting; your record names it only as the contrast. | idle §2.1 gives no reason; it matches your one account-wide tank [I]. | Where the setting is saved (idle §4.3). |
| 5 | **No Keep watch at all if P33 fails**: the 15-minute guess only pauses, and the lantern still opens the view by hand. | Nothing written: no doc let the guess open the Watch view. | "A guess must not cover the screen" (idle §2.1). | — |

**Tally.** Of the 57, 55 rows cite an alternative: 52 bring back earlier doc text, and 3 take an audit's or the pacing
tool's proposal (V18, V19, V50). 2 have nothing written (V51, V54). Of the AFK five, 3 cite one (item 3 for its presence
half only), and 2 have nothing written (items 4 and 5).

## Claude's view: defaults worth a second look

1. **V11, and D21's Codex cover (V10), need ui-style rows you never approved.** ui-style's Keeper's Path has no header
   band (ui-style §3), and its title band holds only the title, close and min/max (§7, Don't 7). The Codex cover
   restyles the pages ui-style row 23 fixes. The final checker asked for both in Q7 (checks/consolidation.md, decisions
   #2 and #4), but Q7 as asked did not list them, so your "Q7 A" did not cover them. A third sits outside the V list:
   boss-style rank rings on Lunker and Legend badges, planned for R2 (decisions #1; ds §2.4). Only you can amend
   ui-style, so approve these or veto them.
2. **V49 after your ASAP decision.** "The watch log comes with R10" was set when the screensaver came after v1.0. Your
   ASAP decision brings the screensaver forward but keeps that default (`owner-forks.md#decided-asap-companion-2026-12-07`),
   so an early screensaver stays view-only until R10. If you want screensaver time to count sooner, this is the default
   to change. `asap-plan.md` (its notes for you) keeps it with R10, which it moves up to "once R6 lands", and says it
   could follow W2 if you say so.
3. **V2 is the costliest fold.** It took the ray seer's only fitting model (its look is still "ID TBD"), and four base
   visitors and five night visitors must re-pick from research rows before R6 and R10 can ship. If you want the ray
   seer to look like a ray, decide here; a veto reopens V4, V5, V6, V9 and V37, which rest on it (V2's row).
4. **Two taste calls the record itself flags.** V12 is the only default filed with an argument against it: the Virtual
   Tank's daily market, in a game you asked to be Virtual Tank-style (D23). V56: D14 calls one title colour "a
   judgement, not a MUST".
5. **Timing.** V16 and V25 are built in R1 (consolidation §4.4). The AFK five land even sooner: `asap-plan.md` puts the
   "When AFK" setting, its Pause default and the presence rule and fallback in W1, a display-only Keep watch that ships
   before R1 (its Summary). A veto is cheapest before those land; changing V25 after R1 needs a migration (D7).
6. **Housekeeping.** V53 lists two renames your decisions already fix (Rarities, Guildmates), and V54 says it is not
   vetoable. Your record's "Q4's three are among them" holds only for the watch log (V49). Not a V, but still open: K52
   prices premium food "per chamber-day", which no doc defines; if it means a server day, it is a timer that runs while
   you are logged off (checks/consolidation.md, decisions #3).
