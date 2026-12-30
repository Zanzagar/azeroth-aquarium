# Keeper’s Path after the save migration

Codex continues development. Outgoing session `01a2c4bb-4aba-7ea2-a5d5-44ce43e18830`, December 30, 2026.
The [first evening handoff](2026-12-29-first-evening.md) covers the first wave and the owner’s decisions.
The [takeover brief](2026-12-29-codex-takeover.md) gives the tools and holds.

## One next step

Start `3-day-and-catch-sim-01-day.md` in `r1-b` on `rung/r2-keepers-path` at `e544e19`.
This is slice 6 of 34. Read `00-order.md` under `~/.cache/azeroth-aquarium-scratch/session-1229/briefs/`
and section 11 of that branch's `docs/design/living-barrel.md` first. Work one slice at a time,
tests first, then the capped suite, pinned review, commit and push. Check each completed track with
independent read-only verifiers. The other wave 3 track starts at
`3-day-and-catch-kit-01-parts.md`.

The next slice determines the server day and week at login, credits rested time and reports any levels
bought by the migration. Main already passes `ns.dbReport.settled`. Read it once in `Living.Login`.
Orders, offers and the stall need login inputs. Leave the recorded Fishing baseline and the character's
existing marks intact.

## What carries forward

- The [owner's December 29 decisions](../design/owner-forks.md#decided-wire-first-2026-12-29) still apply.
  Keep the [first evening adjustments](2026-12-29-first-evening.md#adjust-the-later-briefs-for-1d-and-2e)
  in the skills, catch and pacing work. The installed recorder stays at `69db4e7`.
- All four Tide's Favor counters now use eighths. The first sheen mark stays at one.
  Brookwater saves twentieths of a Glimmer and a meal may last 13,950 played seconds.
  Account-wide repairs run after the old values have been converted. A bank with no recoverable week
  counts surviving usage against the first known week. An unreadable claim stays closed.
  A waiting offer can redraw a missing piece or provision at login. The shipped stall has enough
  pieces for every milestone. A smaller test pool can run out while other choices are open.
- Outside the list of test files in the numbers brief, the Codex window, Trip Summary and Echo needed
  inputs in eighths. The Codex window, roster and resident card load the added modules in their test clients.
  The chamber test expects `part` in Brookwater. Later chambers still use their own shape.
  The older pacing fixture is unchanged.
- Migration 7 distinguishes an old `brook.half` from the current `brook.part` before looking for new tables.
  This refines the brief's marker rule. One stray empty table in an old save could otherwise cost the level
  purses, and losing four tables plus the schema could pay again. Without the chamber, Path records can
  still prove conversion. If all distinguishing evidence is missing, the original units cannot be known.
- A Keeper at the old cap with conflicting XP can use surplus proved by lifetime XP to settle the levels.
  A lower level with fitting XP takes precedence over a lifetime total that alone would imply that surplus.
- A page, resident, released fish or entry in the catch, restock or pedigree log can prove a live Lunker.
  This includes a fish set aside after losing its release time. A live Codex record can confirm an
  uncatalogued species even when only a page survives. Known non-fish cannot earn plaques.
  When a page grade is unreadable, a weight inside that species’ K41 range
  can prove the plaque. A readable grade takes precedence over a contradictory weight.
  A grade shared with a known seeded fish needs this proof for the plaque. A seeded fish or its pedigree
  can identify a historical grade even if the old mask is gone. Without either the mask or a surviving trace
  of the seed, a mixed record looks like an ordinary live grade. Historical fish past the first four had no
  grades, so the total alone cannot resolve it.

## Checks and limits

Stub-verified only. The save work changed the Keeper’s Path integration branch alone.
`ed1d1af` passed 4,392 tests and `e544e19` passed 4,431 tests. Lint was clean. Both capture
replays ran, with 343 and 400 windows without verdicts. They provide no new client evidence.
The pinned approvals cover individual changes. The whole-branch gates still apply before promotion.

The archive builds at `26cb886` and `6bb51df` generated the synthetic account fixtures under
`fixtures/saves/`. Both builds opened both upgraded accounts read-only with neither save changed.
With 5,000 XP beyond level 10, the Keeper reached level 16, earned 810 Glimmer and kept 695 XP.
The 300 Westfall catches stayed on the map. The migration kept both live Lunker plaques and both
earned page pieces. The prior capture paid nothing. In 101 local Lua 5.1 runs of the larger schema 6 save,
the median CPU time was 0.79 ms for migration 7 and 1.54 ms for the full load, excluding file I/O.

In 4,772 copies, each with one damaged tank table or number, the conversion preserved the capture.
Reloading each copy without its schema number left it unchanged, with no repeat payments or notes.
Another 24 loads checked restock and pedigree evidence with missing or damaged species records.
The independent migration check found the missing historical mask case above. The regression now
covers the tank, release and pedigree as well as a later live catch. The separate reload check found
no R2 value loss. Quest and boss deposits start in R7.

The private folder `session-1230/keeper-save/` holds the frozen diffs and verdicts, mutation checks,
the old archive builds, fixture generator, readback and timing scripts, and active tree snapshots.
The individual code approvals are in `numbers4-review`, `schema3-review` and `identity-review`.
The independent verifier confirmed the original counterexample is fixed. The last pinned review
suggested checking the whole trophy list when junk appears on a page. Twelve extra loads in
`identity-check.lua` kept both earned plaques and the trophy. The committed regression only checks
the exclusion of the junk item.
The test changes include the nested replay mismatch fixture and the trip footer at level 50.
The earlier numbers review’s last suggestion, a quest-only account with an unknown week, now has a test.

Leave the [parked drafts](2026-12-26-next-tasks.md#where-things-stand) with their owners.
No deployment, game or desktop test, tag or release. The two-screen reef run still awaits a separate
“go”. The in-game second screen needs time with the owner in the client. If the owner reports fishing,
run `make captures` first. With WoW open, check host memory and run capped jobs one at a time.
All seven active trees were clean at the save commit. No monitors or background writers carry over.

Resume from the main checkout with “Resume the handoff.”
