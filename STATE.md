# STATE: Azeroth Aquarium

One page, current truth. Correct a line where it stands; history lives in git.

- **Phase (2026-12-01, afternoon):** design decided; the 5 tracks are INTEGRATED on `main` (a1b2d45), 450 tests,
  deployed to the client.
  - Integrated modules: Sim/Rolls, Sim/Genetics, Core/Wire, Adapters/Comm (silent: sends nothing until R3),
    Data/Catalog (166 items from DB2 71139), Sim/Classify, Adapters/Catch, Data/Visuals, UI/Renderer3D.
  - Confirmed fishing catches now fill the tank through Catch, Classify and Tank. Only fish swim; other
    kinds go to in-memory `finds`. `/aquarium render 2d|scene|models` switches the look. Character schema is 2.
  - Open before R3: Comm message ids reuse after 46 h 39 m uptime (persist the counter). Catch edge cases
    wait on a fishing capture (integration report: `~/.cache/azeroth-aquarium-scratch/integrate-20261201/`).
  - Next build rung: R1 "Living Barrel" (GDD section 14).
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
- **Next client session (owner):** fish 10+ min with auto-loot on, then off (a pool, open water, a mob nearby). Then
  run `/aquarium models`, `/aquarium bench`, `/aquarium commtest` (in a guild or party) and `/aquarium reloadtest`,
  then log out.
