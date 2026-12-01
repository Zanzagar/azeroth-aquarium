# The owner's brief

Date: 2026-12-01 · Status: decided (owner's words, verbatim)

<a id="decided-brief-2026-12-01"></a>
## Decided: what to build (2026-12-01)

The owner, Corey, in the session that started this project, verbatim:

> I want you to develop a full fishing addon for world of warcraft forever that emulates the
> virtual tank mode in insaniquarium with the rpg progression elements that can be adopted from
> world of warcraft and the fishing system. Reserach how you can make this progression the most
> exciting adn robust within the systems in world of warcraft including (but not limited to)
> fishing. Research the current addons on curseforge for WoW forever "My Aquarium" and "Superrod"
> to see if they have any ideas that are good and worth adopting. Please use wow-like or wow
> assets when possible for designing the aquarium. Please have a robust progression and rarity
> system for developing and expanding the tank in both mechanics and thematics. Please let me
> know if you have any questions

What this decides, read narrowly:
1. A WoW **Forever** addon, centred on **fishing**.
2. The core loop emulates Insaniquarium's **Virtual Tank** mode, taking mechanics only (see the IP rule in `AGENTS.md`).
3. **RPG progression** drawn from WoW's systems, fishing included but not limited to it.
4. Use **WoW or WoW-like assets** for the aquarium.
5. A **robust progression and rarity system** that expands the tank both **mechanically and thematically**.

How exactly each of these works is NOT decided here. Those are grilling rounds recorded in
other files under `docs/design/`.

<a id="decided-setup-2026-12-01"></a>
## Decided: project setup (2026-12-01)

The owner's answers to four setup questions:
- Local git plus a ~~private~~ GitHub repository, pushing after every commit. **► Public since 2026-12-01: see `#decided-public-repo-2026-12-01` below.**
- Claude runs `git config core.hooksPath .githooks`.
- `Workflow` is not behind an approval prompt; each run is announced before it launches.
- Claude may deploy builds into the Forever client's `Interface/AddOns` and read the addon's SavedVariables.

<a id="decided-public-repo-2026-12-01"></a>
## Decided: the repository goes public (2026-12-01)

The owner: "can you make the repo public". His answers to the follow-up questions:
- **Fresh public history.** The private repository was renamed `azeroth-aquarium-archive` and keeps
  the full history. The public `azeroth-aquarium` starts from one clean commit authored with the GitHub
  no-reply address, and all later commits use that address.
- **MIT licence** (`LICENSE`), with `THIRD-PARTY-NOTICES.md` for the ForeverAPI-derived stub tables.
  The dump-derived lint table is generated locally rather than distributed.
- **Harness files are fine to publish** (`.claude/workflows/implement-slices.js`, `AGENTS.md`).
