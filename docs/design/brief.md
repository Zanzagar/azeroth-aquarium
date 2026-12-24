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

<a id="decided-release-pipeline-2026-12-01"></a>
## Decided: release pipeline now, CurseForge later (2026-12-01)

The owner, on whether hosting on CurseForge will be easy: "sure let's get ready when we can. Later we can
assert confidence as to when we think we are ready for the first curseforge release and begin the
process of uploading there with each new version release". So:
1. **Now:** packaging and a release workflow in build-only mode. A version tag builds the addon zip
   and attaches it to a GitHub Release. Nothing uploads to CurseForge.
2. **Later:** a readiness review against the gates in `docs/release.md` asserts when the first
   CurseForge release is due. Only then do we create the CurseForge project and add its ID and API key.
3. **From then on:** every version release also uploads to CurseForge.

<a id="decided-gdd-plan-2026-12-01"></a>
## Decided: the GDD is the build plan (2026-12-01)

The owner approved `docs/design/gdd.md` as the build plan: "Approve the plan". That covers the Living
Tank core loop (Glimmer, 5 chambers, Keeper ranks, Tidemarks, a zone Codex with Legends and Lunkers,
two-parent genetics, the Keep rule) and the milestone ladder, from R1 "Living Barrel" to v1.0 at R7.
Numbers and minor details stay tunable through later forks. Feature commits for a rung may point here,
together with the specific fork anchors they implement.

<a id="decided-bench-screenshots-2026-12-01"></a>
## Decided: the bench may take two screenshots (2026-12-01)

The owner allowed `/aquarium bench` to take 2 screenshots (the tint panel and the 30-model stage), and
allowed Claude to view only those two files from `_forever_/Screenshots`. They capture the whole screen,
chat included, so no other screenshot is opened, and these are never committed.

<a id="decided-level-progression-2026-12-01"></a>
## Decided: a Curator-style level-up progression (2026-12-01)

The owner, verbatim: "other things to consider: a level-up kind of progression system (for talent points,
tank expansion, nice goals to meet with xp and currency to promote growth with gameplay -- i liked this
part of what curator was doing so there is always something exciting to be progressing toward with in-game
actions both directly related to and adjacent to fishing)".

What this decides: Keeper levels driven by XP from fishing AND from in-game actions adjacent to it.
Levels grant talent points, tank expansions, and goals with XP and currency rewards, so there is always
a next exciting step. The detailed design is `docs/design/keepers-path.md`, which amends GDD §6.6.

<a id="decided-blizzlike-ui-2026-12-01"></a>
## Decided: everything looks Blizzlike (2026-12-01)

The owner, verbatim: "making sure all of the UI elements are blizzlike and not clashing with the
aesthetics of the game -- peg'gul and curator also did an extremely good job with this: ALL design elements
should look blizzlike and fit in with the aesthetics of the game".

What this decides: every frame, button, font, colour, icon, toast and sound follows Blizzard's own UI
(Forever's FrameXML templates, atlases and SOUNDKITs first). The exemplars are Peg'gul (inside the
FlightMinigames addon) and Curator. The binding style guide is `docs/design/ui-style.md`.

<a id="decided-lean-progression-2026-12-01"></a>
## Decided: robust and exciting, never bloated or mobile-gamey (2026-12-01)

**► Clarified 2026-12-08 by `#decided-lean-clarified-2026-12-08`: "lean" means no bloat and no look-alike systems, never less depth.**

The owner, verbatim: "I dont want anythingto be bloated or feel mobile game-y but I want progression to feel
robust and exciting".

What this decides, as a design constraint over every system:
- Few, deep systems over many shallow ones. Fold any overlap together.
- No mobile-game patterns: daily login rewards or streak pressure; energy, timers or cooldowns gating play;
  pop-up offers or notification spam; extra currencies; long unskippable reveals; inflated numbers.
- Excitement comes from play itself (catches, Legends, new chambers, level-ups after a fishing trip),
  surfaced in a WoW-like way (one trip summary, Blizzlike toasts), never from engagement-bait.

A consolidation pass applies this to `gdd.md`, `keepers-path.md` and `depths-and-shores.md`.

<a id="decided-lean-ups-2026-12-01"></a>
## Decided: the first lean-ups (2026-12-01)

The owner selected these three and added "go with all your recommendations here" (all three were the
recommended ones):
1. **Tidemarks fold into Feats.** One WoW-style achievement list with titles; no separate deed track.
2. **Pick-1-of-3 reward choices only at milestone levels** (for example every 5-10 levels), not every
   level-up.
3. **Pity meters only on hover.** Bad-luck protection still works, but shows in tooltips, not as on-screen
   meters.

Orders stay as decided (`owner-forks.md#decided-orders-cadence-2026-12-01`: weekly, plus one daily that banks
3 days and never creates a streak). The owner did not select trimming them.

<a id="decided-test-latest-build-2026-12-01"></a>
## Decided: the owner always tests the newest build (2026-12-01)

The owner, verbatim: "Always fish/test with the updated build. I am doing a dunbgeon right now so no harm in
updating or whatever".

What this decides: every owner fishing or test session runs the newest build on `main` that passes `make check`.
Claude runs `make deploy` as soon as such a build is merged, without waiting for the owner. Deploying while the
client runs is fine: the new files load at the next `/reload` or login, and the running build saves its data at
logout as usual. This settles the build question the recovery handoff left open.

<a id="decided-readme-status-2026-12-01"></a>
## Decided: the README tells guildmates what is playable (2026-12-01)

The owner, verbatim: "Can you also advertise on the readme the playability status/what is implemented so
guildies can track progress? Some wanted to dowmload tonight but i told them to hold off until i gave word".

What this decides:
- `README.md` opens with a plain status: whether to install yet, and where the first release will appear.
- Its Progress section lists every milestone with its status, and what is built so far in plain words. It
  separates "confirmed in the game" (client-verified) from "built and tested, not yet confirmed" (stub-verified),
  so it never overclaims.
- Claude updates that section in the same commit whenever a milestone lands, an item becomes client-verified, or
  a release is cut.
- The README says "not ready to download" until the owner gives the word. Whether guildmates should install is
  the owner's call.

<a id="decided-lean-clarified-2026-12-08"></a>
## Decided: "lean" means no bloat and no look-alike systems, never less depth (2026-12-08)

On the defaults audit page, card V38's reason read: "Your rule of a few deep systems favoured building the Shore with no
roadmap beyond it." The owner answered, verbatim: "should never mean sacrifice the depth of the systems in any way, it was
just a comment regarding bloat and homogenization of system identity."

What this decides:
- The lean rule (`#decided-lean-progression-2026-12-01`) is against bloat (many shallow or duplicate systems) and against
  systems losing their own identity (homogenization).
- It is never a reason to reduce a system's depth, cut its content, or stop planning ahead.
- It leaves alone the mobile-game-pattern clause of `#decided-lean-progression-2026-12-01`, the three lean-ups the owner
  picked (`#decided-lean-ups-2026-12-01`), and `owner-forks.md#decided-round3-defaults-2026-12-07` until the owner's audit
  answers change it.
- Agent briefs state this rule. They never say "prefer cutting and folding to adding": that was Claude's wording,
  never the owner's.


<a id="decided-choice-cards-2026-12-11"></a>
## Decided: design choices come with the whole picture (2026-12-11)

Cards U1-U12 (the cuts that never got a card) first reached the owner as two bare options each, "keep the cut" or
"restore it". He sent them back, verbatim: "Please update the U1-U12 page. If you need some inspriation, look into how the
swords and sandals progression project presents choices for progression design. Honestly, we may want to step back and take
inspiration from how that project overall looks at progression design and how it breaks down progression choices, especially
how it provides lovely detail for each choice including recommendations and alternatives per the vision."

What this decides:
- Step back first. A choice is shown with its place in the player's journey and against the vision, not on its own.
- A choice that reaches the owner comes with real detail, a recommendation and real alternatives.

How Claude applies it (tunable):
- Each choice names the question under it and what it leaves open; the moment in play where the player meets it; at least
  three options that would ship different play, today's plan and the older plan among them; what each gives, costs, how it
  goes wrong and the guard; a recommendation tied to the owner's words, with its price and what would change it; and room to
  write his own.
- Only real forks reach him. Facts, tuning and wording do not.
- Detail is not volume: plain words, no private codes, no chains of sub-questions.
- The Swords & Sandals project is private. Its method may be used here; its content may not appear in this repository.

<a id="decided-codex-takeover-2026-12-13"></a>
## Decided: development continues in Codex for now; Claude and Codex may both work here (2026-12-13)

The [December 24 decision](#decided-agent-switch-2026-12-24) supersedes the choice of developer.

The owner, verbatim: "Handoff to next agent. There, I want you to research and lay the rigorous framework to allow ChatGPT's
Codex 6.3 Astra to take over this project. We will nominally allow both Claude and Codex to each work on this project, but due
to usage concerns right now, we will continue development next over in Codex. Research any skills, connectors, github repos,
etc that we will need to mimic functionality in Codex, as well as anything else that is necessary to ensure full efficacy of
its understanding of this project's repo, codebase, tasks, and outcomes"

What this decides:
- The next development runs in Codex, on GPT-6.3 Astra (`gpt-6.3-astra`, listed by Codex CLI 0.177.4 on 2026-12-13), because
  of Claude usage limits. It decides where the work runs now; it retires nothing. Either agent may pick the project up.
- Before Codex starts, the framework is researched and laid: what Codex needs to do here what Claude did (skills, connectors,
  repositories, configuration), and what it needs to understand the repo, the codebase, the open tasks and their outcomes.

Later the same day, verbatim: "also please update the aliases for astra 6.3 and harness so that astra 6.3 does adversarial
codex reviews for claude". So Codex's adversarial reviews of Claude's work run on `gpt-6.3-astra`, pinned by name: in
`tools/codex-review.sh`, in the user-level `/adversarial-review` command, in the `astra` shell launcher and in Codex's default
model (the harness's `docs/machine-sync.md` tells the owner's other machines to do the same).

Then, verbatim: "I will want claude review off by default since I dont have much claude usage. Is there another way we can
review?" So `tools/claude-review.sh` runs only when he asks for it (`CLAUDE_REVIEW=1`), and the default reviews of Codex's
work use no Claude (`docs/agents/codex.md`, "Reviews").

How it is applied (tunable): `docs/agents/codex.md`. Everything that binds a run stays in the repo and agent-neutral, with
`AGENTS.md` as the one rule file both agents load.

<a id="decided-agent-switch-2026-12-24"></a>
## Switching development between Claude Code and Codex (2026-12-24)

The owner moved development back to Claude Code to reserve Codex usage for review.
Either agent may take over development on the owner's call. The **Development** line
in [STATE.md](../../STATE.md) records the current assignment. A review request leaves it unchanged.

Keep the pinned Codex reviews and the opt-in rule for Claude reviews from December 13.
The [handoff procedure](../handoffs/README.md) applies in both directions.
