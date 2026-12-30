# Keeper’s Path at login and the pending Reef trial

Codex continues development. Outgoing session `01a2c61e-070a-7902-8046-ab44efc7679d`, December 30, 2026.
The [save handoff](2026-12-30-keeper-save.md) records the migration. Keep the
[first evening adjustments](2026-12-29-first-evening.md#adjust-the-later-briefs-for-1d-and-2e)
and the [takeover holds](2026-12-29-codex-takeover.md#holds).

## One next step

In worktree `r1-b`, on `rung/r2-keepers-path` at `731f00a`, start
`3-day-and-catch-sim-02-xp.md` (slice 7 of 34). Read `00-order.md` under
`~/.cache/azeroth-aquarium-scratch/session-1229/briefs/` and section 11 of the branch's
`docs/design/living-barrel.md` first. Work one slice at a time. Start with tests, then
the capped checks, pinned review, commit and push. Use independent read-only verifiers
on the finished track. The kit track still starts at `3-day-and-catch-kit-01-parts.md`.

Keep the bonus for the first 20 fish and the Fishing baseline. The bank draws against catch,
grade and restock XP. When awards move into Path.gain, carry the account seed into
the catch draft and keep the whole award inside that draft.

## Login and the clock

The ticker reads one server time for both resets at login and once a minute. A missing reset
leaves the previous pair in place. The ticker retries a missing time between minute checks.
Online rest starts from the first known sample. A pause freezes played time, including the
age of a cast, so the rested pool can still fill during a pause.

If there is an earlier logout, the first PLAYER_ENTERING_WORLD supplies the reload flag.
A reload consumes that logout without paying even a fraction of an hour. A true login ends the
absence at the first valid time, even if the calendar comes later. The live Forever
timing is still part of P9. The last two observations live in capture metadata as p9Login
and p9Logout. The fishing event ring keeps its original capacity and ordering.

Living.Login reports the migration's levels without repeating the payment. Living.Ledger
returns copies. The ledger waits for both resets and includes rested time, the migration,
unspent points, the bank and active food when applicable. The old Fishing baseline stays.
The order draw belongs with payment of expiring orders in sim:orders. The skill-dependent
part of login goes in finishLogin. Draw the first offers in sim:xp and gate them on skills
in sim:skills. Do not give a permanently foodless choice on the strength of a loading skill.

The day command now prints both numbers. The Living Barrel session expects reload to
consume the logout. One necessary expectation outside the track's list, in test_schema5.lua,
now includes the server week on the first login.

If the clock runs backward, an absence waits for a time at least as late as logout.
Online seconds already counted cannot become time away on the next character.
The prior logout travels with the login observation so the next logout cannot erase it.
Verify those observations against a real inn visit before promotion.

An unreadable logout still saves `lastLogout` as zero. In that case schema 7 uses
one new optional field, `clock.restThrough`. It holds the last known server time to keep a clock
correction from paying those online seconds again. It never starts an absence. It is
absent in older saves and cleared at a known logout. Record it in the contract in
the docs slice. An early Fishing award applies immediately, with its banner held
behind the levels the save migration already paid.

If the day or week rolls over during loading, the ledger waits for the next minute check.
The earlier of the countdown and its rounded hour ends the cached day. An unknown clock on
world entry also defers the ledger. Neither case changes when the absence ended. A forward
jump in server time is indistinguishable from a long loading screen.

## Moonbell

The [owner cleared one more run](../design/owner-forks.md#decided-reef-retry-2026-12-30)
of the two-screen test. It has not started. WoW closed, but a full-screen Remote Desktop
window still covered one display. The desktop never passed all checks together. The
screensaver settings and installed addon are unchanged. The clearance remains unused.

The Windows test build's source and build scripts match `side/dc2-moonbell` at
`6bf74b0` in worktree `moonbell`. All 43 staged payload files matched the packaged
application. The manifest has the test version `0.2.0-moon2`. All 77 files in the
extracted build matched the ZIP byte for byte.

Windows reported two displays side by side. In WSL the companion's display planner and
renderer geometry agreed on the two halves in both display orders, with and without
scaling on the left. All 20,480 sample points fell on exactly one side. An object across
the seam belonged on both. These checks provide no Windows rendering or speed evidence.

When WoW is closed and the PC is clear, pause all other jobs and follow the
[December 28 run instructions](2026-12-28-keepers-path.md#if-the-answer-is-go-the-reefs-run).
The PC needs both displays free, five minutes idle, an unlocked desktop and at least
1.5 GB of available physical memory. Check the screensaver settings still match the
expected starting state before the run. Inspect the pictures, measurements and
restoration log before deciding on the merge. After the test starts, a further attempt needs a new yes.

## Evidence and holds

Stub-verified only. At `1d8c99b` the suite passed 4,454 tests and caught 52 one-line
mutations. An independent verifier found the reset during world entry. The reviews
identified a one-second error, an unknown time on entry and a zero countdown. The
regressions include immediate delivery in the same second as a zero countdown.

At `731f00a` all 4,460 tests passed, lint reported zero warnings and errors in 230 files
and the tests caught all nine mutations of the correction. Both versions passed 84
combinations of clock availability, resting state and world entry. A separate check in
`pairs.lua` covered 125 combinations of daily and weekly countdowns and loading delay.
All passed. Ignoring the weekly reset broke 16 of them. The two real captures
replayed with 343 and 400 windows without verdicts and no mismatch. Neither is a fishing
trial. Both changes received pinned approval. Keeper’s Path still needs both whole-branch
reviews before promotion.

Private evidence is in `session-1230/day-reef/` under the project's scratch directory.
See `day-6/`, `same/`, `day-final-review.txt`, `same-review.txt`, the frozen diffs,
the mutation and matrix results, `readiness`, `reef-source.log`, `reef-zip.log`,
`physical.log` and `spanning.log`. The seven active worktrees have snapshots there.
Leave the [parked drafts](2026-12-26-next-tasks.md#where-things-stand) with their owners.

The installed recorder stays at `69db4e7`. If the owner reports fishing, run `make captures`
immediately. The in-game second screen needs the separate client session. No deployment,
game test, tag or release. No monitor or writer carries over.

Resume from the main checkout with “Resume the handoff.”
