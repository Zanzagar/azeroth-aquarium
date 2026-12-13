# AGENTS.md — Azeroth Aquarium

Rules for every agent (Claude, Codex, human) working here. Claude Code loads this
through the one-line `CLAUDE.md`. **Keep it short**: it is paid for on every turn;
detail goes behind a pointer.

## What this project is

A World of Warcraft: **Forever** addon (product `wowf`, `## Interface: 16001`,
Lua 5.1, mainline-style `C_*` API). It is an Insaniquarium "Virtual Tank"-style
aquarium filled with the fish the player really catches while fishing, plus
WoW-style RPG progression and a rarity system. Harness:
`~/projects/claude-harness`, adopted 2026-12-01 on the owner's decision.

## Start here

1. Newest file in `docs/handoffs/` (one dated brief per session).
2. `STATE.md`: a one-page current state. Correct a wrong line where it stands; history lives in git.
3. `docs/design/`: decisions (`<a id="decided-...">` anchors), and `docs/research/`: cited findings.

## Non-negotiable

- **Evidence tiers. Name what each check proves.** `stub-verified` means our logic
  passed against our own WoW API stubs, so it agrees with our beliefs by construction.
  `client-verified` means seen in the real Forever client: a SavedVariables capture in
  `fixtures/captures/`, or the owner's report. Nothing is "working" until it is
  client-verified. Say which tier applies in commits and handoffs.
- **Stubs derive from the client's own API docs** (ForeverAPI `docs/api.json`,
  build-stamped), never from retail memory. Each stub records its source.
- **No invented IDs.** Item, display, file and sound IDs in data files must trace
  to the client dump, a working Forever addon, or a primary page cited beside them.
- **The sim core never calls the WoW API.** Clock, RNG and events are injected,
  so headless tests exercise real logic. WoW glue lives in thin adapters.
- **SavedVariables are versioned from day one.** Every schema change ships a migration and a test.
- **Blizzlike UI, always** (owner, `docs/design/brief.md#decided-blizzlike-ui-2026-12-01`). Every frame, button,
  font, colour, icon, toast and sound uses Blizzard's own Forever templates, atlases and SOUNDKITs first. The
  binding guide is `docs/design/ui-style.md`. Our own art is allowed only where the client has nothing, and
  then in Blizzard's palette.
- **IP.** Take mechanics only from Insaniquarium: never its names, characters, art or
  look. Reference Blizzard art in-client by path or fileID; never extract it into the
  repo. Take ideas only from unlicensed addons (e.g. Vibe), never code or media.

## Running things

- Tests: `make test`, headless Lua 5.1 (`tools/lua51`). `make lint` runs luacheck when present.
- Deploy to the owner's client (approved 2026-12-01): `make deploy` copies `AzerothAquarium/`
  to `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/`. Read captures
  from `.../_forever_/WTF/Account/*/SavedVariables/AzerothAquarium.lua`.
- Scratch: `~/.cache/azeroth-aquarium-scratch/`. `/tmp` is wiped when WSL restarts.
- This box (Atman, 7.5 GB) has rebooted under multi-agent load. On 2026-12-10 Windows itself ran out of memory: WoW
  grew to 11.5 GB of the PC's 15.3 GB. Run every suite, node, Electron, packaging or mutation command through
  `tools/capped.sh` (one memory cap, shared by all agents). At most 2 heavy agents run at once.
  "Heavy" means a process that can use about 1 GB or more (game client, browser, big build), or a
  pinned Codex review. This project's Lua suite (under 1 s, a few MB) is light. `implement-slices`
  runs at most `maxTracks` tracks at once (default 2). Use 3 only when the owner says his WoW client is
  closed and RAM is free (owner, 2026-12-01: "we should have a little more ram available").

## Multi-agent runs

- State what a run will spawn before launching it. `Workflow` is NOT in `permissions.ask` here
  (owner, 2026-12-01).
- Verifiers write nothing. Each question gets one verifier, on its top-ranked claim. Treat every
  premise in a brief as a hypothesis.
- No subagent runs a cheaper model than its session's own unless the owner asks. Leave `model` unset.

## Git

- **Before every push, run `tools/private-scan.sh`** (counts only, never a name; push only on 0): the repo is public,
  and the owner's WoW account, realm and character names must never reach it.
- Follow claude-harness `docs/git-hygiene.md`: commit as work completes and push after every
  commit, `main` included (PUBLIC remote `Zanzagar/azeroth-aquarium`; the full pre-2026-12-01 history is in the
  private `Zanzagar/azeroth-aquarium-archive`). Commit as the GitHub no-reply address (repo-local git config). Never force-push or
  rewrite pushed history; fix a goof with `git revert`. `.claude/settings.json` carries the deny rules.
- **Grilling gate:** every commit ends with a `Decided: <path>#<anchor>` trailer (the recorded decision it implements) or a `Fix:`/`Docs:`/`Chore:`/`Test:` trailer saying why; rule 14 of claude-harness `docs/git-hygiene.md`. `.githooks/commit-msg` refuses anything else once a clone has run `git config core.hooksPath .githooks` (once per clone), and `.github/workflows/grill-gate.yml` re-checks every new commit, and a pull request's description, in CI. <!-- grill-gate:pointer -->
