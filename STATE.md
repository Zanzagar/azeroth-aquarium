# STATE: Azeroth Aquarium

One page, current truth. Correct a line where it stands; history lives in git.

- **Development** — Claude Code. Reserve Codex for review.
  [Resume here](docs/handoffs/2026-12-25-overnight-build.md) · [Switch agents](docs/handoffs/README.md)
- **W1 Keep watch** deployed from main at `eb6cc57` on 2026-12-16. Forever loaded schema 4 and
  recorded two AFK timer runs. Export 19 still has no fish. The default is **Pause the tank**.
  Keep watch is display-only. The full-screen view still needs client verification.
  See `docs/handoffs/2026-12-14-w1-keep-watch.md`.
- **Open tasks in order** (DC1 and study details in `docs/handoffs/2026-12-13-codex-takeover.md`)
  1. **DC1 Spyglass**, the Windows viewer and screensaver, is on `side/dc1-spyglass` at `fe3ab5c`. A
     [full run on the owner's PC](docs/handoffs/2026-12-25-windows-run.md#the-full-run-with-the-new-file-name)
     passed at `4174403`: tank, saved settings, the start by itself, an update and Remove.
     - Account selection is done. Left: an honest backup copy, and [the settings lock that Windows holds](docs/design/owner-forks.md#decided-spyglass-lock-2026-12-25). The owner's [controls](docs/design/owner-forks.md#decided-spyglass-controls-2026-12-18) and
       [verified handle](docs/design/owner-forks.md#decided-spyglass-cleanup-handle-2026-12-18) decisions bind them.
       The large [trials of December 18 and 19](docs/handoffs/2026-12-18-spyglass.md) are leads, never patches to apply.
     - Then both merge reviews, the full gate and the merge. Before a beta tag run the manual workflow on main and
       the client smoke steps in `docs/release.md`, including one real catch and persistence after `/reload`.
     - The screensaver needs an NTFS drive ([owner](docs/design/owner-forks.md#decided-spyglass-windows-run-2026-12-25)).
       Remove only checks and explains: [Windows owns the selection](docs/design/owner-forks.md#decided-spyglass-windows-selection-2026-12-18)
       and [the player deletes the file](docs/design/owner-forks.md#decided-spyglass-explorer-2026-12-18).
     - Work in the worktree `dc1-winfix`. The worktree `spyglass` is behind and keeps four earlier unstaged drafts.
     - **DC2:** Moonbell is on `side/dc2-moonbell`, its swimming fish approved. It waits for a last check with WoW closed,
       then for the [allowed run](docs/design/owner-forks.md#decided-moonbell-run-2026-12-25) on the owner's PC. Every
       other desktop test stays on hold. Then: Moonbell as [the standard look](docs/design/owner-forks.md#decided-moonbell-standard-2026-12-25)
       and [one tank across both monitors](docs/design/owner-forks.md#decided-both-monitors-2026-12-25) as an option. DC1 ships in 2D.
     - **Built ahead** under the [overnight decision](docs/design/owner-forks.md#decided-overnight-build-2026-12-25):
       R1 on `rung/r1-living-barrel`, guild engines on `rung/r3-guild-waters`. Nothing there is merged or deployed
       before its gate. Right after R1 comes [the Line Home](docs/design/owner-forks.md#decided-line-home-2026-12-25),
       our own fishing screen. [What exists, and what waits for review](docs/handoffs/2026-12-25-overnight-build.md).
     - The recorder lost a fish whose window opened empty. `69db4e7` repairs it and is installed. No fish was missed:
       the rise to Fishing 4 came from a Legacy talent. Pull the save right after the fishing session, before 400
       more loot windows.
  2. Finish the loot report on `side/w1-lantern`. The owner split it from the client release.
     Through `2e7bde5` a later channel start can limit the deadline for
     copied receipts, even if the last loot read has no channel age.
     A lone opening needs a possible age. Channel fields on a close
     keep the evidence visible but prevent scoring.
     Keep every row and withhold disputed scores. The owner chose to count each
     request once. A spare can support a hidden start even on a tied timestamp.
     If both histories fit and the receipt timing changes the verdict, say
     “receipt timing uncertain” and keep the rows. The wording is in a draft.
     Review the paused START and STOP split, then handler bounds and
     duplicate events across logins. Keep elapsed-time changes separate.
     See the [Lantern trials](docs/handoffs/2026-12-18-spyglass.md#lantern-and-the-build-runner)
     and the earlier W1 handoff.
     The [newer scratch trials](docs/handoffs/2026-12-18-spyglass.md#receipt-timing-and-the-runner)
     separate window and general log requests and test upper bounds.
     Reconcile eight older cases and two gaps in alternate history coverage.
     The W1 handoff lists the remaining receipt and capture changes.
     Preserve the report changes when integrating the client split. Run a separate full gate.
  3. Pull the next Forever captures when the owner reaches the checklist stops. Finish
     the P33 and P34 trials, test P35 and repeat P36 with a fish in the tank.
  4. The private U1–U12 page and Brookwater preview are ready under the scratch folder’s `pages/`.
     Keep the answers private.
     Apply choices only after the owner sends them back.
  5. Finish `tools/codex-slices.mjs` before a Codex-led multi-slice run. Claude Code uses its existing Workflow.
     The offline trial checks plans, snapshots and reviewer verdicts.
     The process adapter has only driven test doubles. Live integration,
     shared validation and approval remain open.
  6. The owner's fishing session (`/aquarium checklist`) gates R1 and the Catch slice.
     [Milestone checks](docs/design/milestone-readiness.md) has the R1 and R2 examples and DC2 prerequisites.
  7. Address Catch fix-a, probe filing and INCONCLUSIVE windows, then R1 at account schema 5.
     Finish the design rework and fix Comm ID reuse before R3.
- **Deployed build** `69db4e7` (W1 plus the recorder repair) uses account schema 4 for AFK settings, P33–P35 evidence and
  the AAQ 1 logout export. Catch is unchanged since `7f9dbc9`. The WSL-verified installation
  matches the merged addon. The main suite passed 1253 stub tests. Luacheck reported
  no warnings or errors across 60 files. The next fishing session follows `docs/client-checklist.md`.
  - Two published mob-loot captures and no fishing session yet. See Evidence. Their facts are pinned in
    `tests/test_client_fixtures.lua`.
  - Open evidence work, all stub-verified:
    - Catch fix-a waits on branch `evidence/closeout` (replay worktree; local only, not on origin), not merged. The client names money-slot
      sources, so fix-a's path is live, but with the Codex step's a5c5f0f it misses a fish that base confirms (an open
      money-only mob window, then the bobber's empty first READY). The closeout verifier's fix (f) and Codex's F1 are
      in `~/.cache/azeroth-aquarium-scratch/night-20261201e/`. Build it as its own reviewed slice after a fishing
      capture. Its tests must also cover what the 2026-12-10 capture shows: an empty first read, LOOT_OPENED with no
      LOOT_READY, and a chest (a GameObject) as a money slot's source.
    - Probe filing has two limits: a verdict whose record has left the 400-record buffer, and z1 (two reads at one
      GetTime go to the ring, where base filed them right).
    - Replay's INCONCLUSIVE windows: read every one by hand on the first fishing capture.
  - Design: consolidated (f506d84). Round 3 is answered (4e36ab4, `owner-forks.md` round 3) and applied (4b90d01).
    - AFK is a Settings choice: "Pause the tank" (the default) or "Keep watch", in idle-progression §2.1. Keep watch ships
      display-only in W1, before R1 (`owner-forks.md#decided-asap-companion-2026-12-07`).
    - Round 3's defaults are confirmed and audited (`owner-forks.md#decided-defaults-audit-2026-12-08`): 6 vetoes, 5 other
      answers and 4 approvals await their design rework.
    - The Curator standalone-client study is in `docs/research/curator-standalone-client.md` (8b905a8).
  - Open before R3: Comm message ids reuse after 46 h 39 m uptime.
- **Repository:** PUBLIC at github.com/Zanzagar/azeroth-aquarium (MIT), fresh history since 2026-12-01. The
  private `azeroth-aquarium-archive` holds the earlier history. Commit as the GitHub no-reply address.
- **Design:** `docs/design/gdd.md`, spine Living Tank (Glimmer, 5 chambers, Keeper ranks, Tidemarks, Codex with
  Legends and Lunkers, two-parent genetics, Keep rule), release ladder R0-R12 with side rungs W1, DC1 and W2
  (`gdd.md` §14), v1.0 = R1-R7.
  - Owner decisions: `docs/design/brief.md` (brief, setup, public repo, release pipeline) and
    `docs/design/owner-forks.md`.
  - Round 1: 8 forks.
  - Round 2: ground rules (DEFAULTs 1, 2, 4 confirmed), the food pantry, the look and social fallbacks, a 2 h/day
    tuning target, weekly orders plus a banked daily, rested hours spent while fishing, the Keep rule.
  - Forks 3 E, 3 G, 8 A, 9 D and 11 A were confirmed on 2026-12-07 (`owner-forks.md#decided-round2-confirmed-2026-12-07`);
    the GDD's 26 known issues are resolved in `consolidation.md` §5.
- **Release:** `.pkgmeta` and `.github/workflows/release.yml` run the BigWigs packager (v2.7.0 pin). A tag publishes a
  GitHub Release; manual runs never upload. CurseForge switches on when the TOC ID and `CF_API_KEY` exist. The
  readiness gates are in `docs/release.md`. A real GitHub run has not happened yet; make the first tag a beta.
- **README Progress section:** for the owner's guildmates (`brief.md#decided-readme-status-2026-12-01`). Update it with
  every milestone, client-verified item or release. It says "not ready to download" until the owner gives the word.
- **Target client** is WoW Forever 1.60.1, build 71427 in the December 16–17 saves.
  Research used 71139 and the API dump uses 70862. One unsuffixed TOC declares `## Interface: 16001`.
- **Research:** `docs/research/`: 19 studies, all indexed in its README (the critic's review covers the first seven).
- **Tooling:**
  - `make setup` builds Lua 5.1.5 and luacheck, and generates the lint globals from ForeverAPI (not distributed).
  - `make check`; `make package`; `make deploy`; `make captures`.
  - Agent tools: `tools/capped.sh` wraps every heavy command; `tools/private-scan.sh` runs before every push;
    `tools/codex-review.sh` is the pinned Codex review (`tools/claude-review.sh` only when the owner asks);
    `tools/codex-probe.sh` shows what a session may do; `tools/check-codex-guards.sh` checks Codex's guards.
  - Gap: headless Lua lacks the client's `bit` library and string/table extras, so pure code avoids them for now.
- **Evidence:**
  - Client-verified (crafting capture `fixtures/captures/capture-20261201-043743-1.lua`): every probed API and event
    exists; the model widgets exist; Fishing reads 1/75; own cast spellIDs are plain; skill-up text is readable;
    own-loot detection works; links use `|cnIQ`.
  - Client-verified (mob-loot capture `fixtures/captures/capture-20261207-161832-1.lua`, build 08a1a0c, client 71309):
    15 sessions with no addon Lua error; every module boots; the login self-test passes; 343 mob loot windows and
    not one counted as a catch; money slots name their loot source (564/564), which settles fix-a's client
    question; LOOT_READY usually fires twice, and one window in 343 never saw LOOT_CLOSED.
  - Client-verified (mob-loot capture `fixtures/captures/capture-20261210-190730-1.lua`, build 8b905a8, client
    71346): no addon Lua error logged by session 39; the login self-test passes; none of the last 400 loot windows
    counted as a catch. LOOT_OPENED came with no LOOT_READY in 5, and the first read listed zero slots in 15.
  - Client-verified in saves from December 16–17, sessions 61–66. Each login passed 8 checks. AFK and
    chat agreed on all 57 reads. The timer marked Away at 300.022 s and 300.008 s.
    Session 64 added 144 loot windows and session 66 added seven. None recorded a fishing
    verdict. All six empty AAQ 1 exports decoded in WSL with matching sequences 1–6.
    See `fixtures/captures/README.md`.
  - Client-verified in the December 22 save on build 71542. Of 197 retained player AFK
    readings, 172 were secret and all 25 plain readings agreed with chat. The save
    contained zero catches and no Watch events. Export 19 decoded in WSL with zero residents.
  - Still awaiting client verification are the Watch view, any fishing window, the bench,
    the comm test, ReloadUI, the 3D models, and anything social.
- **Deploys:** every build merged to `main` that passes `make check` is deployed at once, even mid-session; the owner
  always tests the newest (`brief.md#decided-test-latest-build-2026-12-01`).
  `make deploy` runs `make check` in the tree it is run from. Uncommitted `gdd.md` edits break `test_constants`, which
  checks `Data/Constants.lua`'s GDD line citations, and worktrees lack `tools/lua51/` and `tools/.cache/`:
  run the main tree's interpreter and `tools/luacheck` from the worktree (`docs/agents/map.md`).
- **Next client session** W1 has loaded. Check that `/aquarium capture` shows **AFK records**
  and says ON. The previous build and W1 can both report `dev`. If capture is off, run `/aquarium capture on`
  and `/reload` to record login. If saved catches are damaged, preserve the save and report the warning.
  - Follow `/aquarium checklist`. After `/aquarium reloadtest`, have the main session run
    `tools/capped.sh make captures` before `/aquarium selftest` replaces the login evidence.
  - For P35, select Keep watch and do two automatic trials. Move just before `/afk` each time.
    Report whether Escape closed the first view before clearing AFK. Close the second by moving.
    Then open Watch manually and check that the `/camp` countdown appears above the tank.
  - Log out to write the final capture and export. Pull the save again. For P36 check that the sequence
    advanced and matches the decoded line on the PC.
