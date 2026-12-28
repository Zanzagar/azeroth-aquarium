# Design decisions

Each design document records grilling rounds with the owner. A decision the
owner made gets an anchor `<a id="decided-<topic>-YYYY-MM-DD"></a>` next to it,
and feature commits point at it with a `Decided: docs/design/<file>.md#decided-...`
trailer (claude-harness git-hygiene rule 14).

A design default an agent proposed but the owner has not confirmed is labelled
**DEFAULT (unconfirmed)**, and no `Decided:` trailer may point at it.

## Index

- `brief.md`, `owner-forks.md`: the owner's decisions (every `decided-` anchor).
- `ui-style.md`: the binding Blizzlike style guide.
- `gdd.md`: the spine and build plan. Its chapters: `keepers-path.md` (Keeper level), `feats.md` (Feats),
  `depths-and-shores.md` (dungeons, bosses, the Shore), `idle-progression.md` (idle progress) and
  `desktop-companion.md` (second screen and screensaver).
- `living-barrel.md`: the code contract of R1 as built: names, shapes, every default that R1 added, what R1 leaves out, the measured
  pace. Its T entries are **DEFAULT (unconfirmed)**. Stub-verified, on `rung/r1-living-barrel`, not merged or deployed.
- `fishing-moment.md`: the Line Home, our own fishing screen (decided 2026-12-25). Step 1, the words, is built on a branch and only stub-verified (its section 15); steps 2 and 3 are not built.
- `consolidation.md`: the decision ledger for those six (pillar map, numbering, findings, edit lists).
- `forks-round-3.md`: the owner's third round of questions, drawn from `consolidation.md` §7.
- `checks/`, `pitches/`, `depths/`, `feats/`, `idle/`: checker verdicts, and the pitches and judges behind the docs.
- `asap-plan.md`: the build plan for Keep watch (W1) and the standalone client (DC1) ahead of v1.0, under
  `owner-forks.md#decided-asap-companion-2026-12-07`.
