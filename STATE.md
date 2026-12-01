# STATE: Azeroth Aquarium

One page, current truth. Correct a line where it stands; history lives in git.

- **Phase (2026-12-01, night):** research done; design and implementation are running in parallel.
  - Design workflow `wf_bf62915b-22d`: 3 pitches, 3 judges, then `docs/design/gdd.md` and a traceability check.
  - Implementation run `wf_d682a17f-300` (`.claude/workflows/implement-slices.js`, maxTracks 3): 5 tracks in
    worktrees under `~/projects/azeroth-aquarium-wt/` from base 5699f55: catch, genetics, wire, rolls,
    renderer. The main session merges them; nothing is merged yet.
- **Target client:** WoW Forever 1.60.1 (installed build 71139), `## Interface: 16001`, one unsuffixed TOC.
- **Repository:** PUBLIC at github.com/Zanzagar/azeroth-aquarium (MIT), fresh history since 2026-12-01. The
  private `azeroth-aquarium-archive` holds the full earlier history.
- **Owner decisions:** `docs/design/brief.md`, `docs/design/owner-forks.md`. That is 8 forks: an account-wide
  tank; fish never die; a hybrid 3D + icon look, gated on the bench; a rested bonus with no decay; social
  from the start; junk, coins and trophies count; cooking, inns, exploring, holidays, quests, dungeons and
  rep feed the tank; full genetics. Four DEFAULTs await confirmation.
- **Research:** `docs/research/` (8 studies plus the critic's README index).
- **In the addon now:**
  - the capture probe, plus `/aquarium models|bench|commtest|reloadtest|checklist`
  - the tank window, with caught fish as icon sprites
  - Sim/Motion and Sim/Tank
  - a module lifecycle hook, and placeholder modules for the 5 tracks
- **Tooling:** `make check` runs luacheck against the Forever dump and the tests (49). `tools/codex-review.sh` is
  the pinned Codex review. `make deploy`, `make captures`, `tools/capture-report.lua`.
- **Evidence:**
  - **Client-verified** (fixtures/captures/capture-20261201-043743-1.lua, a crafting session):
    - every probed API exists; every event registers; the model widgets exist
    - Fishing reads 1/75
    - own cast spellIDs are plain; skill-up text is readable
    - own-loot detection works; links use `|cnIQ`
  - **NOT yet client-verified:** any fishing window, the model bench, the comm test, ReloadUI.
- **Next client session (owner):** fish 10+ min with auto-loot on, then off. Then run `/aquarium models`,
  `/aquarium bench`, `/aquarium commtest` (in a guild or party) and `/aquarium reloadtest`, then log out.
