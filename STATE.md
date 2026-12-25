# STATE: Azeroth Aquarium

One page, current truth. Correct a line where it stands; history lives in git.

- **Development** — Claude Code. Reserve Codex for review.
  [Resume here](docs/handoffs/2026-12-25-overnight-build.md) · [Switch agents](docs/handoffs/README.md)
- **W1 Keep watch** deployed from main at `eb6cc57` on 2026-12-16. Forever loaded schema 4 and
  recorded two AFK timer runs. Export 19 still has no fish. The default is **Pause the tank**.
  Keep watch is display-only. The full-screen view still needs client verification.
  See `docs/handoffs/2026-12-14-w1-keep-watch.md`.
- **Open tasks in order** (DC1 and study details in `docs/handoffs/2026-12-13-codex-takeover.md`)
  1. DC1 Spyglass is in testing on `side/dc1-spyglass`. W1 is integrated.
     Startup settings protection and temporary save warnings are on GitHub.
     The frozen trial at `0f3e1b0` built the Windows zip and drew two test fish in WSL.
     Both reviews found blockers. The package file list and tests are fixed through
     `a8e83c9`. Battery checks continue during slow searches.
     A denied lookup keeps the current tank on screen. Each watch tracks
     failures separately from the last successful check. Manual choices
     recheck the file. Pinned accounts start loading without waiting for discovery.
     Through `4414d2d` the viewer and screensaver settings keep no-tray tanks
     framed and focusable in WSL tests. Windows verification remains open.
     `91357ef` ignores superseded account listings, including errors.
     Both editing guides through `0a9a589` explain the one-step save tradeoff.
     Through `12dc9d8`, the viewer and screensaver settings protect rejected
     files across retries and Quit. Status and both guides explain the accepted versions.
     `a6dd1ec` tightened folder lookups and `8fa3ff2` tests concurrent saves with real delays.
     At `bfdb183`, a timed-out save leaves an occupied lock alone. Spyglass checks
     for redirects and volume changes before reclaiming an empty lock.
     At `9a8bfc7`, the viewer and screensaver settings recheck an existing file
     after Electron starts. A failed check keeps edits in memory through Quit.
     At `e3ab20a`, automatic repair checks the app and screensaver before
     reading settings and after account discovery. A detected change
     skips repair. At `f23064a`, installation and repair use separate temporary
     names and preserve occupied ones. WSL tests cover links and copies.
     At `fea7e72`, failed updates stop before Windows opens. Use as screensaver
     compares separate copies before requesting the dialog. At `1cd28b2` a Windows
     helper [makes or replaces the screensaver in one call](docs/handoffs/2026-12-24-one-call-screensaver.md).
     The first finished copy stays, and the older file is kept until the new one is read.
     Its file handling was [measured on Windows](docs/handoffs/2026-12-24-one-call-screensaver.md#measured-on-windows-on-december-25)
     with throwaway files. On December 25 [Spyglass ran on the owner's PC](docs/handoffs/2026-12-25-windows-run.md):
     tank, screensaver, a real update and Remove all worked. Settings were never saved there; `42e8e19` repairs it (seen on Windows).
     Windows does not start a screensaver whose path it put in quotes, so the file is now `AzerothAquarium.scr`.
     At `4174403` a [full run on Windows](docs/handoffs/2026-12-25-windows-run.md#the-full-run-with-the-new-file-name) passed every check, the start by itself included.
     The screensaver now needs an NTFS drive ([owner](docs/design/owner-forks.md#decided-spyglass-windows-run-2026-12-25)).
     Next: automatic selection, lock cleanup and the last-good cache, then both merge reviews.
     The desktop look is now [Moonbell HD](docs/design/owner-forks.md#decided-spyglass-moonbell-hd-2026-12-25), first in DC2.
     The owner also asked to [build ahead overnight](docs/design/owner-forks.md#decided-overnight-build-2026-12-25) on branches, R1 onward.
     [What exists, and what waits for review](docs/handoffs/2026-12-25-overnight-build.md). Codex reviews resumed on December 25.
     The recorder lost a fish whose window opened empty. `69db4e7` repairs it, is approved and was installed on December 25.
     No fish was missed so far: the rise to Fishing 4 came from a Legacy talent. The fishing session need not wait: the raw windows are saved either way. Pull the save right after it, before 400 more loot windows.
     **Four files remain unstaged in spyglass.** The directory retry and game
     path trials need separate work. Keep first creation and cleanup distinct.
     See the [December 22 update](docs/handoffs/2026-12-21-spyglass.md#read-only-screensaver-removal-on-december-22).
     At `16524fe`, **Remove screensaver** checks the local files and Windows
     settings without changing them. Only a verified, unselected copy gets
     manual deletion instructions. Older builds can change the selection and
     delete the file. **Keep desktop testing on hold.** Startup repair can still
     replace an existing screensaver before the player presses the button.
     Finish automatic selection, lock cleanup, cache and screensaver checks.
     Repeat the full gate before merging.
     Run the manual workflow on main before a beta tag. Check the client smoke steps
     in `docs/release.md`, including one real catch and persistence after `/reload`.
  2. Finish the loot report on `side/w1-lantern`. The owner split it from the client release.
     Through `2e7bde5` a later channel start can limit the deadline for
     copied receipts, even if the last loot read has no channel age.
     A lone opening needs a possible age. Channel fields on a close
     keep the evidence visible but prevent scoring.
     Keep every row and withhold disputed scores. The owner chose to count each
     request once. A spare can support a hidden start even on a tied timestamp.
     If both histories fit and the receipt timing changes the verdict, say
     “receipt timing uncertain” and keep the rows. The wording is in a draft.
     Split the paused START and STOP cases from the elapsed-time changes.
     The W1 handoff records the five reproductions and independent trials.
     Recheck duplicate events across logins before merging the report.
     Review request counts in windows separately from the general log.
     Then finish upper bounds and alternate histories.
     The W1 handoff lists the remaining receipt and capture changes.
     Preserve the report changes when integrating the client split. Run a separate full gate.
  3. Pull the next Forever captures when the owner reaches the checklist stops. Finish
     the P33 and P34 trials, test P35 and repeat P36 with a fish in the tank.
  4. The private U1–U12 page and Brookwater preview are ready under the scratch folder’s `pages/`.
     Keep the answers private.
     Apply choices only after the owner sends them back.
  5. Finish `tools/codex-slices.mjs` before a Codex-led multi-slice run. Claude Code uses its existing Workflow.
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
- **Research:** `docs/research/`: 17 studies, all indexed in its README (the critic's review covers the first seven).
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
