# Keeper's Path after the first wave and the first evening

Codex continues development. Outgoing session `01a2c4bb-4aba-7ea2-a5d5-44ce43e18830`, December 29, 2026.
The [takeover brief](2026-12-29-codex-takeover.md) gives the tools, holds and private folders.
The owner answered its questions 1 and 2. A reef run on the two screens still needs a separate “go”.

## One next step

In `r1-b` on `rung/r2-keepers-path` at `06f3ddc`, start `2-save-save-01-numbers.md`. Read `00-order.md`
in the same folder and section 11 of that branch's `docs/design/living-barrel.md` first. The briefs
are under `~/.cache/azeroth-aquarium-scratch/session-1229/briefs/`. This is slice 4 of 34.

The [owner approved wiring before the second screen](../design/owner-forks.md#decided-wire-first-2026-12-29).
Stay with one slice at a time, tests first, then suite, pinned review, commit and push. Give a fresh
write-nothing verifier each claim at the end of a track. Bring other branches in between waves.
The earlier [brief](2026-12-28-keepers-path.md) covers the completed engines and the work already
removed from this plan.

## What changed

- Main records the [first evening](../design/owner-forks.md#decided-first-evening-2026-12-29) and order at `0c43207`.
- Wave 1 in `r1-b` has the contract, loading order and reward previews (`915746d`, `224b7f2`),
  the client reads and signature generator (`1f79672`) and test templates (`a84c5bd`).
  The generator preserves the Line Home calls through ask and answer. Two runs agreed.
- In `r1` on `rung/r1-living-barrel`, `26cb886` implements 1D and 2E. The account's first 20
  live fish each pay 10 extra XP. Each Fishing point above the account best pays 5 through 300.
  The first reading on each character sets a baseline. A first grade below Hefty needs another
  reason to take a Reserve place. The Residents list sells ten more places from Keeper 5 for
  1,400 Glimmer, then the other K24 tiers.
- Integrated into `r1-t` on `rung/line-home` at `6bb51df`, then into `r1-b` at `06f3ddc`. The installed
  recorder remains `69db4e7`. All three branches still need their client gates.

The Line Home session test now expects ordinary restocking for a small first grade unless
another reason applies. Keeper 5 previews mention the new offer in Residents. The two-catch
example now earns 93 XP then 94, with balances of 103 and 191 Glimmer. The played-session
test includes the earlier Keeper 4 purse. The pacing fixture keeps the same 100 runs and
the separate short sample. The 27-minute comparison is in `skill-pace.lua` in private scratch.

## Adjust the later briefs for 1D and 2E

The new account data starts in the unreleased schema 5 and continues through the Line Home's 6.
Keep the existing `keeper.skills.fishing` and character schema 3 marks on migration to account
schema 7. Character migration 3 already exists. Extend its repair and retain `credit.fishing`,
`credit.fishingBest` and `credit.feats`. The remembered best helps if another character rebuilds
a damaged account record. Data lost from both saves cannot be recovered.

At sim:skills move Ticker's reads into World, preserving safe retries, the silent logout check
and single payment. Add Cooking and the ledger. Use Path.gain for the one Fishing award.
The 1D bonus is already in Game and the Reserve offer is in the view. Keep both. The R1 fixture
is now the December 29 baseline. At 40 fish an hour with one species, no Fishing gains and no
Reserve purchases, the median Keeper 5 was 34.5 minutes. A separate 20-seed run with one new
point per two fish took 27 minutes. During the R1.2 fishing trial, record the first readable
Fishing rank, when the next point appears relative to SKILL_LINES_CHANGED, and whether a reload
preserves its XP exactly once. Check the actual gain rate too. This check is separate from P10,
which covers Cooking and crafting receipts in the GDD.

## Evidence and holds

Stub-verified only. Final suites passed 2,728 in Living Barrel, 3,095 in the Line Home and 4,362
in Keeper's Path, lint clean. The two fixture replays had 343 and 400 windows without verdicts.
Neither is a fishing capture. No new claim of client verification.

The private folder `session-1229/codex-answers/` holds frozen inputs, review verdicts and exit
codes, mutation checks, the pacing runs, integration diffs and `trees/` at close. The pinned approvals are in
`decisions`, `contract-review`, `contract-notes`, `seam2-review`, `ui2-review`, `first3-review` and `line-review`.
Independent checks led to fixes for milestone indices, the TOC check, secret checks, late rank
updates, damaged skill data and unknown Codex keys. The UI review left four small test-only
limits in `ui2-review.txt` on inherited pager lookup errors, malformed page formats, replacing
an open radio menu and test data matching entry order. The Line Home test still sees a new sheen at stack level,
so its expected text can attribute one sheen to both fish in a mixed stack. The December 27 whole-branch approvals
predate this change. Repeat the whole-branch gates before any promotion.

Keep the [holds](2026-12-29-codex-takeover.md#holds) and [parked drafts](2026-12-26-next-tasks.md#where-things-stand).
No changes to the owner’s drafts, desktop, reef, game installation, tags or releases. If the owner
has fished, run `make captures` first. Otherwise continue on the integration branch. The second
screen needs time with the owner in the client. No reef run until the owner says “go”.
With WoW running, use one capped run at a time and check host memory. The memory monitor
ends with this session. No background writers carry over.

Resume from the main checkout with “Resume the handoff.”
