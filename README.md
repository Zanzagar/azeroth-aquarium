# Azeroth Aquarium

A fishing aquarium addon for **World of Warcraft: Forever**. Every fish in your tank is one you
actually caught out in Azeroth.

> [!IMPORTANT]
> **Not ready to download yet.** Nothing has been released. What's here today is a test build: it
> checks how the game reports fishing and shows a basic tank, but none of the game is playable yet.
> If a guildmate sent you here, please wait for the developer's go-ahead.
>
> When it comes, this notice will change. Downloads will be on the
> [Releases page](https://github.com/Zanzagar/azeroth-aquarium/releases), but test builds can appear
> there first, so a new release on its own is not the go-ahead. To hear when one appears, sign in to
> GitHub (a free account), click **Watch** at the top right of this page, choose **Custom**, tick
> **Releases** and click **Apply**.

It takes its core loop from the Virtual Tank in Insaniquarium. You feed and care for your fish,
they produce a currency you spend growing the tank, and the tank becomes a little world of its own.
On top of that sits a WoW-style progression and rarity system built around real fishing and the rest
of the game.

## Progress

**December 16, 2026 · Keep watch is in review.** The tank can now fill the screen on the
[development branch](https://github.com/Zanzagar/azeroth-aquarium/tree/side/w1-lantern).
You can open it with the lantern, or opt in to have it open while you’re AFK. The default is still
**Pause the tank**. Watching gives no idle rewards.

The [December 16 checkpoint](https://github.com/Zanzagar/azeroth-aquarium/commit/9fe9943c9d566397ce6a270b2bcd3dd089fd49bc)
passed 2,184 automated tests outside WoW. Keep watch still needs its first in-game test.

The latest changes help us check what the game recorded. When you loot twice in quick
succession, the same loot message can appear in both records. The offline report now uses
timing from later records to check whether a copy belongs in an earlier one. If there are
too many possible explanations for an item request, it shows the loot and leaves the
result unscored.

The [Windows tank and screensaver](#a-windows-tank-and-screensaver) are also in development.
The snapshot reader and fish animation have passed headless tests on Linux. Windows testing is still ahead.

**Living Barrel** will be the first playable milestone. Milestones 1 to 7 make up v1.0.
There’s no release date yet.

| # | Milestone | What it adds | Status |
|---|---|---|---|
| 0 | Evidence | A test build that records how the game reports fishing and loot and how well it draws 3D fish, plus a basic tank window that shows your recent catches as icons | **Partly confirmed in Forever.** The December 10 log showed no false catches across 400 loot windows. The first fishing session is still ahead. |
| W1 | Keep watch | A full-screen tank outside combat and instances. With Keep watch enabled, a new AFK period can open it after five minutes of inactivity. | **In review.** Tested outside WoW. Still needs an in-game check. |
| 1 | Living Barrel | **First playable.** Your catches live in a small tank that grows from a rain barrel to a cask. Every fish rolls its own grade, weight and rarity. Feeding and care, with happy fish making the currency you spend on the tank. Keeper levels 1 to 10 and a starter fish journal. | **Planned.** Some parts have passed automated tests. The first fishing session will help us check catch detection. |
| 2 | Keeper's Ledger | A fish journal for every zone, junk as decor, a coin hoard and a trophy wall, a rested bonus, weekly orders, achievements and talents | Planned |
| 3 | Guild Waters | See which guildmates keep a tank and how far they've got, weekly guild leaderboards, guild fishing derbies, an opt-in feed of rare catches, and fish you can share in chat | Planned |
| 4 | Bodies | Fish as real 3D creature models | Planned |
| 5 | Bloodlines | Breeding with real two-parent genetics | Planned |
| 6 | Ecosystem | More tank chambers, companions, visitors, decor sets, day and night | Planned |
| 7 | Azeroth Feeds | Zone postcards, holidays and the Fishing Extravaganza, quest, dungeon and reputation relics, and visiting a guildmate's tank | Planned (completes v1.0) |
| 8 | Paragons and Seasons | Long-term breeding goals and the full holiday year | After v1.0 |

### What's built so far

**Confirmed in the game** across 39 sessions of Forever 1.60.1. These covered crafting, fighting
mobs and opening chests. We still need a fishing session.

- The build tested on December 10 logged no addon errors and passed its built-in self-check.
- It never mistook mob loot for a catch: 743 loot windows from mobs and objects, none counted as a fish.
- The 85 game functions, 22 events and 3D model widgets the earlier build checked for all exist.
- It recognises your own loot messages and reads your Fishing skill.

**Built and tested outside the game.** These features pass automated tests that simulate the game.
They still need to be checked in Forever.

- On the development branch, the full-screen tank, its AFK setting and a snapshot of your fish
  saved at logout for the future Windows viewer.
- Catch detection for fishing itself: spotting your own catches and sorting them into fish, junk,
  coins, treasure and the rest. (Ignoring mob loot is already confirmed, above.)
- A fair rarity-roll engine whose results other players' addons can re-check. Grades, weights and
  rare finds will be built on it.
- A two-parent genetics engine for breeding.
- How addons will talk to each other across the guild for the social features, kept within the
  addon-message limits reported for Forever.
- Drawing fish as 3D models, with item icons as the fallback.
- Saved data that upgrades itself from one version to the next.
- A replay tool that turns the developer's fishing sessions into automatic tests (the first session
  is still to come).

**Next up** are the in-game Keep watch checks and the first fishing session.

### A Windows tank and screensaver

[Spyglass](docs/design/asap-plan.md#3-dc1-spyglass-the-standalone-client-first-version) is a
standalone Windows companion in development alongside Keep watch. The plan is to let you watch
your fish in an animated desktop window or use the tank as a screensaver, even with WoW closed.

The Keep watch branch is designed to save a snapshot when you log out or type `/reload`. Spyglass will
show the time of that save so you can tell how current the tank is. The snapshot reader and
animation have automated tests. The desktop window and screensaver still need testing on Windows.

## What it will do

- **Your catches come to life** as real WoW creature models, with the exact item icon in the journal
  and on labels (icons are the fallback when a model doesn't fit).
- **Care without punishment.** Fed, happy fish produce currency. They never die; neglected fish sulk
  and stop producing until you come back. Time away gives a rested bonus, not decay.
- **Rarity that matters.** Every fish gets its own size, weight and grade. There are rare specimens
  found only in their home waters, special variants, and record catches for your trophy wall.
- **Breeding with real genetics.** Two-parent inheritance with dominant and recessive traits,
  polygenic traits like size, and mutations, with a preview of possible offspring before you breed.
- **Everything you fish up counts.** Junk becomes decor (yes, the old boot), coins and treasure
  become collections, and trophy fish get mounted on the wall.
- **A fish journal for every zone**, plus tank themes and decor unlocked by exploring, cooking,
  resting at inns, holidays, the Stranglethorn Fishing Extravaganza, quests, dungeons and reputation.
- **Social, from milestone 3.** Show off your tank to your guild, run guild fishing derbies, and climb
  leaderboards. This uses only guild, party, raid and whisper addon messages, within Forever's limits.

The design lives in [`docs/design/`](docs/design/), and the research it's built on (the Forever API,
the fishing system, other aquarium addons, Insaniquarium's Virtual Tank, WoW's progression systems
and the client's art assets) lives in [`docs/research/`](docs/research/).

## Install

**Not yet.** Please wait for the developer's go-ahead (see the note at the top). Installing from this
repository today gets you the test build: a basic tank and some test commands, but no game, and
nothing it saves is game progress.

Once the go-ahead comes:
1. On the [Releases page](https://github.com/Zanzagar/azeroth-aquarium/releases), download the
   `AzerothAquarium-….zip` file under **Assets** (not the "Source code" links).
2. Unzip it into `World of Warcraft/_forever_/Interface/AddOns/`, so that you have an
   `AddOns/AzerothAquarium` folder.
3. Start the game (or `/reload`) and type `/aquarium`.

Requires WoW Forever 1.60.1 or later.

## Commands (test build)

These are the developer's test commands. The beta's commands will be listed here.

| Command | What it does |
|---|---|
| `/aquarium` | Open or close the tank (`/azaq` works too) |
| `/aquarium capture [on\|off\|clear]` | Show the test log's status, turn it on or off, or clear it |
| `/aquarium models [displayID ...]` | Test which creature models load (built-in list if no IDs) |
| `/aquarium render [2d\|scene\|models]` | Switch the tank between item icons (the default) and the two 3D model looks |
| `/aquarium bench` | About 40 s benchmark of 3D fish rendering cost (takes 2 screenshots) |
| `/aquarium commtest` | Test which addon-message channels work for you |
| `/aquarium reloadtest` | Check whether addons may reload the UI |
| `/aquarium selftest` | Check that the game runs the addon's maths the same way the automated tests do |
| `/aquarium checklist` | The steps for a useful test session |
| `/aquarium version` | Version and interface number |

## Helping test

Right now the testing happens on the developer's own client. When the beta opens, this section will
say what to try and how to report problems. Questions are welcome as
[GitHub issues](https://github.com/Zanzagar/azeroth-aquarium/issues) (needs a free GitHub account).

On its own, the test build only reads game state: it never casts, loots, uses, moves or deletes
anything. Three test commands do a little more: `/aquarium commtest` sends one hidden addon test
message on each channel you can use (guild, raid or party, and a whisper to yourself),
`/aquarium bench` takes two screenshots, and `/aquarium reloadtest` reloads your interface.

Its test log, written to `WTF/Account/<account>/SavedVariables/AzerothAquarium.lua` when you log
out, records the order of game events, every loot window you open (fishing or not) with your own loot
messages, zone and game time, the addon's own errors, which game features exist, and test and
benchmark results. It never records other players' names.

## Development

The addon is plain Lua 5.1, and the tests run headlessly on Linux or WSL.

```sh
make setup     # builds Lua 5.1.5, fetches luacheck, and generates the client API tables
make check     # lint plus tests
make deploy    # copies AzerothAquarium/ into your Forever AddOns folder (set WOW=... if it lives elsewhere)
make captures  # copies the client's saved capture into fixtures/captures/
```

`make setup` needs `cc`, `make`, `curl`, `git` and `python3`.

Some guardrails keep the code honest about the real client:
- **The lint knows the client.** luacheck's allowed globals are generated from an in-game dump of the
  Forever client, via [ForeverAPI](https://github.com/zmarotrix/ForeverAPI). Calling an API that
  Forever doesn't have (most classic globals, `os`, `debug`) is a lint error.
- **The simulation is pure.** `Core/`, `Sim/` and `Data/` may not touch the WoW API at all. The lint
  enforces this, so game logic is fully testable outside the client.
- **The stubs are honest.** Test stubs check argument types against the client's own API
  documentation, refuse widget methods the client lacks, and reject events it doesn't know.
- **Evidence tiers.** "Stub-verified" means our code agrees with our model of the client.
  "Client-verified" means it was seen in the real game, through a capture in `fixtures/captures/`.
  Nothing is called working until it's client-verified.

Layout:

```
AzerothAquarium/   the addon (Core and Sim are pure; Adapters, Capture and UI talk to WoW)
tests/             headless tests and the dump-derived WoW stubs
tools/             build scripts, generators, capture tools
fixtures/          captures from the real client
docs/              design decisions, research, session handoffs
```

## How it's made

Azeroth Aquarium is built by Zanzagar with Claude (Anthropic's AI) doing most of the research,
design drafting and engineering, and OpenAI's Codex as an independent code reviewer. Design decisions
are recorded in `docs/design/`, and every commit points at the decision it implements.

## Credits

- [ForeverAPI](https://github.com/zmarotrix/ForeverAPI) by Maro: the reference data behind the lint
  and test stubs. See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
- Insaniquarium (PopCap Games) inspired the core loop. This project uses no Insaniquarium names, art
  or assets and is not affiliated with PopCap or EA.
- World of Warcraft is a trademark of Blizzard Entertainment. This addon references the game's own
  art and sounds by in-client path or ID and includes none of Blizzard's assets. Not affiliated with or
  endorsed by Blizzard.

## License

MIT. See [LICENSE](LICENSE).
