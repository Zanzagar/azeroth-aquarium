# STATE: Azeroth Aquarium

One page, current truth. Correct a line where it stands; history lives in git.

- **Agents (2026-12-13):** development continues in Codex (GPT-6.3 Astra) for now; Claude and Codex may both work here
  (`docs/design/brief.md#decided-codex-takeover-2026-12-13`). Codex sets up with `docs/agents/codex.md` first. Both agents
  have the `wow-addon-dev` plugin and the `wow` MCP server (`codex.md`, WoW tools).
- **W1 checkpoint (2026-12-16)** on `side/w1-lantern` at `9fe9943` on GitHub. The snapshot, four
  test-first takeover fixes, outdoor loading limit in both designs and three slice commits are complete.
  At this checkpoint 2,184 stub tests passed. The latest report changes use later observations
  to check when a loot window closed. W1 is unmerged and has no client verification.
  The installed build remains `8b905a8`.
  The Windows companion has a reader and animated tank on `side/dc1-spyglass`. The desktop shell
  and screensaver still have uncommitted changes, a missing report and four open findings.
- **Open tasks in order** (W1 details in `docs/handoffs/2026-12-14-w1-keep-watch.md`,
  other tasks in `docs/handoffs/2026-12-13-codex-takeover.md`)
  1. Codex setup passed on Atman. The full-access probe was WSL-verified and all 83 guard cases were stub-verified.
  2. Finish the report slices in Lantern. The W1 handoff records the current order and the
     owner decisions on capture gaps, event order and the limit on item request searches.
     Fix the reproduced cases test-first. Repeat the complete W1 gate, merge, deploy and push.
     Ask the owner to restart WoW after deployment for the new TOC.
  3. DC1: delete the three `mirror/` symlinks; write the screensaver report; fix the idle edge and the two untested lines;
     decide `install.js:128`; rebase onto W1; fix the palette test; merge gate; rebuild the zip; then asap-plan §5.
  4. Cards U1-U12: rebuild from the corrections and publish the page (the route is the owner's call: codex.md, Pages).
  5. Codex's own build runner, `tools/codex-slices.mjs` (codex.md, Build runs), before the next multi-slice run.
  6. The owner's fishing session (`/aquarium checklist`) gates R1 and the Catch slice.
  7. Catch fix-a, the probe-filing limits and the INCONCLUSIVE windows; then R1 at account schema 5. Design rework behind
     W1 (6 vetoes, 5 other answers, 4 approvals). Before R3: Comm id reuse.
- **Phase (2026-12-07):** the DEPLOYED build is 8b905a8 (755 tests then; `main` has since gained docs, tools and tests, and
  its addon differs from the deployed one only by a comment in `Data/Constants.lua`): the hardened probe, verdicts filed by the read that
  listed each unit, account schema 3, the replay (`make replay FILE=...`), the capture-report fixes and the K1-K70
  constants synced to the decided GDD. Catch is unchanged since `7f9dbc9`. The owner's next fishing session follows `docs/client-checklist.md` (`/aquarium checklist`).
  - Two mob-loot captures so far, and no fishing yet. See Evidence. Their facts are pinned in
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
      answers and 4 approvals await their design rework, behind W1.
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
- **Target client:** WoW Forever 1.60.1, build 71346 in the 2026-12-10 capture (the research read 71139; the API dump is 70862),
  `## Interface: 16001`, one unsuffixed TOC.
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
  - Client-verified (mob-loot capture `fixtures/captures/capture-20261210-190730-1.lua`, the deployed 8b905a8, client
    71346): no addon Lua error logged by session 39; the login self-test passes; none of the last 400 loot windows
    counted as a catch. LOOT_OPENED came with no LOOT_READY in 5, and the first read listed zero slots in 15.
  - NOT client-verified: any fishing window, the bench, the comm test, ReloadUI, the 3D models, and anything social.
- **Deploys:** every build merged to `main` that passes `make check` is deployed at once, even mid-session; the owner
  always tests the newest (`brief.md#decided-test-latest-build-2026-12-01`).
  `make deploy` runs `make check` in the tree it is run from. Uncommitted `gdd.md` edits break `test_constants`, which
  checks `Data/Constants.lua`'s GDD line citations, and worktrees lack `tools/lua51/` and `tools/.cache/`:
  run the main tree's interpreter and `tools/luacheck` from the worktree (`docs/agents/map.md`).
- **Next client session (owner):** fish 10+ min with auto-loot on, then off (a pool, open water, a mob nearby). Then
  run `/aquarium models`, `/aquarium bench`, `/aquarium commtest` (in a guild or party) and `/aquarium reloadtest`,
  then log out.
