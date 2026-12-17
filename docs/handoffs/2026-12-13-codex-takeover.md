# Handoff 2026-12-13: the overnight runs verified, and Codex takes over

Session: local Claude Code session 4d96c5c5 (continued from eee1295e), host Atman. It verified the three runs that finished
after the last session died at its context limit, and laid the framework for Codex
(`docs/design/brief.md#decided-codex-takeover-2026-12-13`). `2026-12-10-resume.md` is now frozen, and so is this brief: the
session ended on 2026-12-13 with everything below committed and pushed. The next session writes its own brief.

## Start here (Codex or Claude)

1. **Codex: read `docs/agents/codex.md` first.** The machine setup is done on Atman. Under Codex's plain sandbox the memory cap,
   `.git`, the worktrees, the scratch folder, the WoW folder and the network are closed; the project profile in
   `.codex/config.toml` opens what the work needs, and `tools/codex-probe.sh` shows what a session can do.
2. Read `STATE.md`, then this brief's "Next" section. The framework for Codex is on `main`; the build work below is not.
3. Both build branches are **uncommitted in their worktrees** and byte-identical to what their last Codex review approved.
   Do not edit them before taking a snapshot.

## What the overnight runs produced (verified 2026-12-11)

How it was checked: every suite re-run by the main session, both trees compared byte for byte with the Codex-approved
snapshots, every agent transcript read for rule breaks (none), each reported defect reproduced, then 13 more agents (4 auditors
against the original briefs, 4 skeptics against their findings, 5 checkers on the study). All results, with evidence and fixes:
`~/.cache/azeroth-aquarium-scratch/session-1211/verify/out/results.json`.

### W1, Keep watch: complete, ready for its merge gate (stub-verified)

- Worktree `~/projects/azeroth-aquarium-wt/lantern`, branch `side/w1-lantern` at 6035827 (slices 1-3 committed).
  Uncommitted: `lanternfix`, `keepwatch`, `export`, each Codex-approved. Reports and per-slice cumulative diffs:
  `~/.cache/azeroth-aquarium-scratch/night-asap-a3/lantern/0{1,2,3}-*`. Each diff applies on its own and is green (950, 1004,
  1045), so the three can be three commits. Their trailers are at the end of each report.
- Re-run by the main session: 1045 passed, luacheck 0/0 in 60 files, `Adapters/Catch.lua` unchanged since ce1f315, both real
  captures replay with 0 MISMATCH (343 and 400 windows; every one NO-VERDICT, so this check cannot fail on these captures).
- Audit: 84 of 91 brief requirements met, almost all guarded by a test that fails when the behaviour breaks. No blocker.
- **Defects to settle before the merge** (each reproduced by two agents):
  1. Only the lantern's click counts as presence (`UI/TankWindow.lua:372`); the design says any tank click. Fix: an
     `OnMouseDown` on the frame after `RegisterForDrag` (:293), and `Presence("click")` first in the mode button (:322) and the
     resize grip (:357). Not the close button.
  2. A lantern close ends the AFK spell (`Presence` runs before `ToggleWatch`, :371-374), so the view can reopen 300 s later.
     `asap-plan.md:130` and `idle-progression.md:170` say it stays shut. One-line fix per the plan:
     `if not (self.watching and ns.Away.IsAway()) then ns.Away.Presence("click") end`; `test_keepwatch.lua:263` pins today's
     behaviour and changes with it.
  3. After a secret AFK read (chat lockdown in a boss fight) the addon can keep a stale "AFK", and the view later covers the
     screen of a player who is not AFK. Fix: re-read the flag in the timer (`Adapters/Away.lua:98`); also cover the deadline
     passing while the read is still secret.
  4. A boat or zeppelin loading screen closes the view for the rest of that AFK spell (`Sim/Away.lua:165-175`). A code fix is
     not small; the cheap answer is to write the limit into `asap-plan.md` §2.4 and `idle-progression.md` §2.1.
  5. Errors while the view is opened or closed by hand never reach `capture.errors` (the slash handler, the lantern, the
     loading-screen timer, the close button). Fix: one `Probe.Guard` helper around them. It matters because the owner's next
     session is the evidence for the Watch view.
  - Nits: the P35 test cannot tell the view's size from the screen's; `consolidation.md:579` (D53) still says CBOR and Gzip;
    two comments (`Core/SavedData.lua:79-80`, `tests/test_core.lua:249-250`) say later slices only read the new keys.
- **Deploy note:** W1 adds files to the TOC. After `make deploy`, ask the owner to restart WoW once, not `/reload`.
- Merge gate (unchanged from `2026-12-10-resume.md`): commit the slices, one pinned review of the whole branch against `main`
  on a frozen review worktree, suite and luacheck green, Catch unchanged, both captures 0 MISMATCH, merge, `make deploy` from
  a clean `main`, push, README Progress row.

### DC1, the Windows companion: one slice never finished (WSL-verified)

- Worktree `~/projects/azeroth-aquarium-wt/spyglass`, branch `side/dc1-spyglass` at bb6a0d9 (slices 1-2 committed).
  Uncommitted: `shell` and `screensaver`. Lua 755 passed; companion 566 tests, 560 pass, 6 skip (the cross-codec tests, because
  W1's `Core/Codec.lua` is not in this branch).
- `shell`: done and Codex-approved; report and diff in `~/.cache/azeroth-aquarium-scratch/night-asap-b3/spyglass/01-shell.*`
  (the diff rebuilds the post-shell state exactly). Audit: 54 of 55 requirements met.
- `screensaver`: **returned blocked.** Its code is all in the tree and Codex pass 2 approved this exact tree (diff hash
  34cea03854b75f20), but its author hit a usage limit before writing the report, and the agent that replaced it stopped on three
  leftover symlinks. Settled since: mutant K63 now fails its test; a 30-minute headless soak stayed flat at about 665 MB and
  30 fps (`~/.cache/azeroth-aquarium-scratch/session-1211/soak/soak-30.txt`). Still open:
  - a report or commit message (evidence in `night-asap-b3/spyglass/screensaver/`: both Codex passes, batteries,
    `ci-package.txt`, `zip-check-beta.txt`);
  - rebuild the zip at the merge gate (`make companion-package`; about 0.9 GB, so it takes a heavy slot);
  - decide Codex's one minor, `src/main/install.js:128` ("Remove screensaver" leaves Windows' setting when the .scr is already
    gone; the brief's own rule asks for that);
  - delete the three symlinks in `night-asap-b3/spyglass/screensaver/mirror/` before any agent resumes that slice.
- **Defects:** input elsewhere 2.0-2.5 s after the screensaver starts is never noticed (`src/main/exitpolicy.js:37`; the
  verifier's fix aligns the looks to the grace in `src/main/screensaver.js:39` and :90, with a test); no test covers
  `src/renderer/tank.js:39` (pointer hiding) or :94 (10 fps on battery); README-FIRST step 2 opens a folder a new Windows account
  may lack; a `settings.json` broken by hand before a start is overwritten with defaults at the first change
  (`src/main/launch.js:47`; leave a file that was already bad at start alone, and say so in the panel).
- **Found by merging both branches in scratch:** all 6 cross-codec tests run and pass, but
  `companion/test/renderer/palette.test.js` fails: its regex wants literal `SetGradient` numbers, which W1 moved into
  `WATER_DEEP`/`WATER_SHALLOW`. The colours are identical; the test needs updating at the rebase.
- The release job builds Lua in CI instead of skipping its tests. That departs from the brief on purpose and is right: once W1
  is merged, the cross-codec tests fail rather than skip without Lua. All four pinned Actions match their tags.
- Merge gate (unchanged): rebase onto the W1 `main`; one pinned review of the whole branch; companion tests with the
  cross-codec tests running; one verifier for "the companion decodes W1's real encoder output byte for byte"; merge and push;
  then `asap-plan.md` §5: a manual release-workflow run on `main`, then the beta tag.

### The progression study for cards U1-U12: finished, not ready to show

- Workflow `wf_a6aaeca3-cf4` (9 readers, a journey map, 4 drafters, 4 checkers). The checkers found 95 problems in the 12 cards.
  Re-checked: 61 right as written, 24 right but with a proposed fix that is itself wrong, 10 overstated, 0 false; 18 more errors
  found. The journey map, unchecked before, has 32 of 112 statements wrong or overstated, and several spread into the cards.
- 10 of 12 recommendations survive. U11's does not as argued; U7 should offer C and D together.
- The owner's quotes are word for word, but several are used on the wrong subject: his Insaniquarium remark was about the
  screensaver, and "I like visiting too" was about bosses.
- Inputs: `~/.cache/azeroth-aquarium-scratch/session-1211/verify/in/` (drafts, checks, map, readers). The page draft in
  `session-1210/choices-page/` predates every correction. The Swords & Sandals II material in `session-1210/ss2/` is private:
  never copy it into this public repository.

### Housekeeping

- The verifiers' Electron crashes left 2.25 GB of new dumps in `C:\Users\corey\AppData\Local\Temp\wsl-crashes` (5.6 GB in all).
  Safe to delete; the owner's call.
- The harness runner reported "complete" although a slice returned blocked. Count blocked and partial slices as incomplete.
- The owner's save of 2026-12-11 still shows Fishing at 1/75: no fishing capture yet.

## Codex, as found and set up on 2026-12-13

- The owner updated Codex CLI to 0.177.4. `codex debug models` lists `gpt-6.3-astra` (GPT-6.3 Astra, released 2026-12-11) with
  efforts low, medium, high, xhigh, max, ultra and persistent. CLI 0.167.0 could not see it.
- A research run (`wf_6b5dcd82-1ea`: 7 questions, each with one verifier) measured Codex on this box; its results, with
  evidence, are in `~/.cache/azeroth-aquarium-scratch/session-1213/research/results.json`, and `docs/agents/codex.md` is
  written from it. Commits on `main`: c22f540 through 7efb510, then this brief's last edit.
- Built and checked (stub- or WSL-verified; nothing client-verified):
  - the project profile, guard rules and hook in `.codex/` (Codex's twin of `.claude/settings.json`); live, under the
    owner's full-access flags in a scratch clone, the hook blocked `git push --force`;
  - `tools/capped.sh` caps commands inside Codex's sandbox (over the session bus) and refuses to run uncapped where it
    cannot; `tools/codex-probe.sh`; `tools/check-codex-guards.sh`; `tools/private-scan.sh` (now named in AGENTS.md);
  - reviews: Codex's adversarial reviews of Claude's work run on `gpt-6.3-astra` (this repo, Peg'gul Reloaded, the
    `/adversarial-review` command, the `astra` launcher, Codex's default); `tools/claude-review.sh` runs only when the
    owner asks (his decision, quoted in `brief.md#decided-codex-takeover-2026-12-13`);
  - `AGENTS.md` made agent-neutral; `docs/agents/map.md` (codebase, checks, evidence, glossary); `STATE.md` corrected and
    given the ordered open-task list;
  - in the private harness: upstream's `agents/openai.yaml` restored, five skills widened for Codex, the skills linked into
    `~/.agents/skills` (Codex lists 12), ADR 0001's review-model amendment dated again, `docs/machine-sync.md` updated.
- WoW tools for both agents, the owner's pick of the community options: the `wow-addon-dev` plugin (3.0.2) and the
  `hated-wow-mcp` server (0.10.1, as `wow`), pinned (`codex.md`, WoW tools).
- The test of all this: a fresh read-only Codex session answered seven onboarding questions correctly from the repo alone
  (reading order, the open tasks in order, W1's defects and merge gate, reviews, the private scan, private material, the
  memory cap): `~/.cache/azeroth-aquarium-scratch/session-1213/comprehension.txt`.
- On this machine, outside any repo: `~/.codex/config.toml` (model, effort ultra, trust for this repo, the hook's trust
  hash; backups `config.toml.bak-20261213*`), `~/.bashrc`'s `astra` launcher (backup `.bashrc.bak-20261213`), and
  `~/.claude/commands/adversarial-review.md`.

## Open with the owner

- **Review effort:** `ultra` reaches the API as `xhigh` plus delegation to subagents; `max` is the deepest single reviewer.
  The reviews use `ultra` until he decides.
- **Pages:** ChatGPT Pages (answers coming back is unproven; a pilot settles it) or a local HTML page (`codex.md`, Pages).
- **GitHub rulesets** that stop a force-push or deleting `main` for every writer (ready in the research scratch).
- **README "How it's made"**: crediting Codex beside Claude needs his wording.

## Next, in order

1. Codex: read `docs/agents/codex.md`, run `tools/codex-probe.sh` and `tools/capped.sh tools/check-codex-guards.sh`.
2. W1: fix defects 1, 2, 3 and 5, write up 4, commit the slices, run the merge gate, deploy, and ask the owner to restart WoW.
3. DC1: write the screensaver report, fix the idle edge and the two untested lines, rebase onto W1, fix the palette test, run the
   merge gate, rebuild the zip.
4. Cards U1-U12: rebuild them from the corrections and publish the page by the route the owner picks.
5. Codex's build runner, `tools/codex-slices.mjs`, before the next multi-slice run (`codex.md`, Build runs).
6. The owner's fishing session (`/aquarium checklist`) gates R1 and the Catch slice, and with W1 deployed it also answers the
   AFK probes.
