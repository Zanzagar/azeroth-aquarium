# STATE: Azeroth Aquarium

One page, current truth. Correct a line where it stands; history lives in git.

- **Phase (2026-12-01, evening):** the 5 tracks plus run 2 are on `main` (93e9624, 578 tests). The hardened probe is
  DEPLOYED, so the owner's next fishing session follows `docs/client-checklist.md` (`/aquarium checklist`).
  - New since the afternoon: capture.windows and capture.errors, Catch verdicts, 2 bench screenshots,
    `/aquarium selftest`, `Data/Constants.lua` (K1-K70), `tools/pacing.lua`, account schema 2.
  - Replay harness: built in `~/projects/azeroth-aquarium-wt/replay` (branch `evidence/replay`, uncommitted,
    619 tests, stub-verified) but NOT merged. A money-only mob window misfiles the next fish's verdict, and the
    Codex pass-3 fixes are unreviewed. A follow-up run fixes this, adds account schema 3 for the new verdict
    fields, and fixes Codex run-2 findings 2-4 (`tools/capture-report.lua`). See the 2026-12-01-recovery handoff.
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
- **Target client:** WoW Forever 1.60.1 (build 71139), `## Interface: 16001`, one unsuffixed TOC.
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
  - NOT client-verified: any fishing window, the bench, the comm test, ReloadUI, and all integrated modules.
- **Deploys:** every build merged to `main` that passes `make check` is deployed at once, even mid-session; the owner
  always tests the newest (`brief.md#decided-test-latest-build-2026-12-01`).
- **Next client session (owner):** fish 10+ min with auto-loot on, then off (a pool, open water, a mob nearby). Then
  run `/aquarium models`, `/aquarium bench`, `/aquarium commtest` (in a guild or party) and `/aquarium reloadtest`,
  then log out.
