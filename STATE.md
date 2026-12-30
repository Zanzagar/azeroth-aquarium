# STATE: Azeroth Aquarium

One page, current truth. Correct a line where it stands; history lives in git.

- **Development** — Codex, since December 29. Reviews stay pinned Codex reviews in fresh sessions; Claude reviews only on request.
  [Resume here](docs/handoffs/2026-12-29-codex-takeover.md) · [Switch agents](docs/handoffs/README.md)
- **W1 Keep watch** deployed from main at `eb6cc57` on 2026-12-16. Forever loaded schema 4 and
  recorded two AFK timer runs. Export 19 still has no fish. The default is **Pause the tank**.
  Keep watch is display-only. The full-screen view still needs client verification.
  See `docs/handoffs/2026-12-14-w1-keep-watch.md`.
- **Open tasks in order** ([details](docs/handoffs/2026-12-28-keepers-path.md)). The owner will not fish yet and wants
  [building to go on](docs/design/owner-forks.md#decided-build-on-2026-12-26).
  1. **R1 Living Barrel** is complete on `rung/r1-living-barrel`, with main merged in. Two reviews of the whole branch approved it at `86ea0c4`
     on December 27, and their nine small points are closed (`425532d`): 2,704 addon tests, stub-verified. It is merged and deployed only after a
     real fishing session, which then follows "R1 trial" in that branch's `docs/client-checklist.md`.
  2. **DC2 Moonbell** on `side/dc2-moonbell` at `6bf74b0`, with main merged in, is complete: the reef is the standard look, stands on the other
     displays without fish, and [one tank can span both](docs/design/owner-forks.md#decided-both-monitors-2026-12-25). Two reviews of the whole
     branch approve it, the full picture check passes, 1,629 companion tests (WSL-verified). Left: a Windows build with WoW closed, one run on
     the owner's PC, which needs a new yes, and the merge.
  3. **[The Line Home](docs/design/owner-forks.md#decided-line-home-2026-12-25)**, our own fishing screen: its first step, the words,
     stands on `rung/line-home`, on top of Living Barrel. Step 1 is
     finished (`410ccca`, 3,071 tests, stub-verified): every part is reviewed, and independent checks found what was still untrue, which is fixed.
     Which events a real cast sends is known only after a fishing session.
  4. **R2 Keeper's Path.** Every engine of rungs 2 to 8 is built, approved and stub-verified, on `rung/engines` (`2aeb6f3`); none is wired in. On
     `rung/r2-keepers-path` (`a329d73`, 4,313 tests) they stand with Living Barrel and the Line Home, ready for the wiring, which is planned in
     eight waves. **It waits for the owner:** [the order of December 26](docs/design/owner-forks.md#decided-build-on-2026-12-26) puts the in-game
     second screen first. That one is planned too (December 28, private): nothing of it should be built before half an hour with the owner in the
     client, which may show that this PC lacks the memory for it, or that an addon gets a window of its own.
  5. **Two choices wait for the owner,** measured on the real engine: how fast the first Keeper levels come, and what a full Reserve does. The
     private page "Two early-game choices" has six options for each.
  6. **After a fishing session** (`/aquarium checklist`): pull the save at once, before 400 more loot windows. It gates R1 and the Catch slice. Then
     Catch fix-a, probe filing, the INCONCLUSIVE windows, P33 to P36, and the loot report on `side/w1-lantern`, whose open points are in the
     [Lantern trials](docs/handoffs/2026-12-18-spyglass.md#lantern-and-the-build-runner) and the
     [newer ones](docs/handoffs/2026-12-18-spyglass.md#receipt-timing-and-the-runner). The owner chose to count each request once.
  7. The design rework of the audited defaults, and Comm message ids, before R3. The private U1–U12 page waits for the owner's answers.
  - Codex builds one slice at a time. `tools/codex-slices.mjs` does not exist and is needed only for runs of several slices.
- **DC1 Spyglass**, the Windows viewer and screensaver, was **merged on December 26** (`24e7791`). It ran on Windows in full, and GitHub built it.
  Before a beta tag: the client smoke steps in `docs/release.md`, with one real catch. No tag without the owner's word. The screensaver needs an
  NTFS drive ([owner](docs/design/owner-forks.md#decided-spyglass-windows-run-2026-12-25)). [Windows owns the selection](docs/design/owner-forks.md#decided-spyglass-windows-selection-2026-12-18),
  and [the player deletes the file](docs/design/owner-forks.md#decided-spyglass-explorer-2026-12-18).
- **Desktop tests** need a new yes each time. **The recorder** keeps a fish whose window opened empty (`69db4e7`). No fish was missed so far: the rise to
  Fishing 4 came from a Legacy talent.
- **Deployed build** `69db4e7` (W1 plus the recorder repair) uses account schema 4 for AFK settings, P33–P35 evidence and
  the AAQ 1 logout export. Catch is unchanged since `7f9dbc9`. The WSL-verified installation
  matches the merged addon. The main suite passed 1258 stub tests. Luacheck reported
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
  readiness gates are in `docs/release.md`. A manual run on December 26 built both
  packages on GitHub; make the first tag a beta.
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
