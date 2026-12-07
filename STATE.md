# STATE: Azeroth Aquarium

One page, current truth. Correct a line where it stands; history lives in git.

- **Phase (2026-12-01, night):** `main` 08a1a0c (717 tests) is DEPLOYED: the hardened probe, exact verdict filing and
  account schema 3. The owner's next fishing session follows `docs/client-checklist.md` (`/aquarium checklist`).
  - New since the afternoon: capture.windows and capture.errors, Catch verdicts, 2 bench screenshots,
    `/aquarium selftest`, `Data/Constants.lua` (K1-K70), `tools/pacing.lua`, account schema 2.
  - Merged (22 commits, stub-verified): the replay (`make replay FILE=...`); verdicts filed by the read that listed
    each unit; account schema 3; capture-report fixes for Codex run-2 findings 2-4. Not yet fixed (a closeout run):
    - the probe looks up a verdict's read in only its 8 newest records (base had the same limit, wider);
    - Catch joins a fish read to a money-only mob window. The fix makes Catch read every slot's source, which works
      only if the client names money-slot sources: the capture's `srcKind`/`nSources` on money slots settle it;
    - capture-report regresses vs base in two contrived cases (T1b, a receipt from an unrelated record). Cite no
      capture-report "ok" as evidence until the closeout lands;
    - z1: two reads at one GetTime now go to the ring, where base filed them right;
    - 4 commits after Codex pass 3 are unreviewed. Read every INCONCLUSIVE replay window by hand on the first
      real capture.
  - Design drafts committed (aea08ae..32f5aa7): Depths & Shores, Feats, the desktop companion, idle
    progression. Each checker's verdict is in `docs/design/checks/`. The consolidation pass is running.
  - Open before R3: Comm message ids reuse after 46 h 39 m uptime. Catch edge cases wait on a fishing
    capture.
  - Next build rung: R1 "Living Barrel" (GDD section 14) after the capture replay passes. R1's schema is account 4
    (account 3 goes to the replay's verdict fields; the account-2 precedent bumps even additive changes).
- **Repository:** PUBLIC at github.com/Zanzagar/azeroth-aquarium (MIT), fresh history since 2026-12-01. The
  private `azeroth-aquarium-archive` holds the earlier history. Commit as the GitHub no-reply address.
- **Design:** `docs/design/gdd.md`, spine Living Tank (Glimmer, 5 chambers, Keeper ranks, Tidemarks, Codex with
  Legends and Lunkers, two-parent genetics, Keep rule), milestone ladder R0-R8, v1.0 = R1-R7.
  - Owner decisions: `docs/design/brief.md` (brief, setup, public repo, release pipeline) and
    `docs/design/owner-forks.md`.
  - Round 1: 8 forks.
  - Round 2: ground rules (DEFAULTs 1, 2, 4 confirmed), the food pantry, the look and social fallbacks, a 2 h/day
    tuning target, weekly orders plus a banked daily, rested hours spent while fishing, the Keep rule.
  - Still DEFAULT: forks 3 E, 3 G, 8 A, 9 D and 11 A. The GDD has 26 known polish issues in an appendix.
- **Release:** `.pkgmeta` and `.github/workflows/release.yml` run the BigWigs packager (v2.7.0 pin). A tag publishes a
  GitHub Release; manual runs never upload. CurseForge switches on when the TOC ID and `CF_API_KEY` exist. The
  readiness gates are in `docs/release.md`. A real GitHub run has not happened yet; make the first tag a beta.
- **README Progress section:** for the owner's guildmates (`brief.md#decided-readme-status-2026-12-01`). Update it with
  every milestone, client-verified item or release. It says "not ready to download" until the owner gives the word.
- **Target client:** WoW Forever 1.60.1, build 71309 since 2026-12-06 (the research read 71139; the API dump is 70862),
  `## Interface: 16001`, one unsuffixed TOC.
- **Research:** `docs/research/`: 8 studies (plus Curator and The Fishing Log) and the critic's README index.
- **Tooling:**
  - `make setup` builds Lua 5.1.5 and luacheck, and generates the lint globals from ForeverAPI (not distributed).
  - `make check`; `make package`; `make deploy`; `make captures`.
  - `tools/codex-review.sh` is the pinned Codex review.
  - Gap: headless Lua lacks the client's `bit` library and string/table extras, so pure code avoids them for now.
- **Evidence:**
  - Client-verified (crafting capture `fixtures/captures/capture-20261201-043743-1.lua`): every probed API and event
    exists; the model widgets exist; Fishing reads 1/75; own cast spellIDs are plain; skill-up text is readable;
    own-loot detection works; links use `|cnIQ`.
  - Client-verified (mob-loot capture `fixtures/captures/capture-20261207-161832-1.lua`, build 08a1a0c, client 71309):
    15 sessions with no addon Lua error; every module boots; the login self-test passes; 343 mob loot windows and
    not one counted as a catch; money slots name their loot source (564/564), which settles fix-a's client
    question; LOOT_READY usually fires twice, and one window in 343 never saw LOOT_CLOSED.
  - NOT client-verified: any fishing window, the bench, the comm test, ReloadUI, the 3D models, and anything social.
- **Deploys:** every build merged to `main` that passes `make check` is deployed at once, even mid-session; the owner
  always tests the newest (`brief.md#decided-test-latest-build-2026-12-01`).
  `make deploy` runs `make check` in the tree it is run from. Uncommitted `gdd.md` edits break `test_constants`, which
  checks `Data/Constants.lua`'s GDD line citations, and worktrees lack the built `tools/luacheck`.
- **Next client session (owner):** fish 10+ min with auto-loot on, then off (a pool, open water, a mob nearby). Then
  run `/aquarium models`, `/aquarium bench`, `/aquarium commtest` (in a guild or party) and `/aquarium reloadtest`,
  then log out.
