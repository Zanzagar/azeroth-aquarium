# Azeroth Aquarium

A fishing aquarium addon for **World of Warcraft: Forever**. Every fish in your tank is one you
actually caught out in Azeroth.

It takes its core loop from the Virtual Tank in Insaniquarium. You feed and care for your fish,
they produce a currency you spend growing the tank, and the tank becomes a little world of its own.
On top of that sits a WoW-style progression and rarity system built around real fishing and the rest
of the game.

> **Status: early development.** The addon loads and runs in the Forever client today, but most of
> what's described below is still being designed and built. Expect rough edges, and expect saved data
> to be reset before a first real release.

## What it does (and will do)

**Working now**
- A tank window (`/aquarium`): movable and resizable. Your recent fishing catches swim around in it,
  and new catches swim in as you reel them in. Fish are drawn with their item icons for now.
- A passive capture probe that records how the Forever client reports fishing, so the real systems
  are built on measured client behaviour rather than guesses. It only reads game state. It never
  casts, loots, uses, moves or deletes anything.

**Being built**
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
- **Social from the start.** Show off your tank to your guild, run guild fishing derbies, and climb
  leaderboards. This uses only guild, party and whisper addon messages, within Forever's limits.

The design lives in [`docs/design/`](docs/design/), and the research it's built on (the Forever API,
the fishing system, other aquarium addons, Insaniquarium's Virtual Tank, WoW's progression systems
and the client's art assets) lives in [`docs/research/`](docs/research/).

## Install

Requires WoW Forever 1.60.1 or later (`## Interface: 16001`).

1. Download or clone this repository.
2. Copy the `AzerothAquarium` folder into `World of Warcraft/_forever_/Interface/AddOns/`.
3. Start the game (or `/reload`) and type `/aquarium`.

## Commands

| Command | What it does |
|---|---|
| `/aquarium` | Open or close the tank (`/azaq` works too) |
| `/aquarium capture [on\|off\|clear]` | Show or control the client-evidence capture |
| `/aquarium models [displayID ...]` | Test which creature models load (built-in list if no IDs) |
| `/aquarium bench` | About 40 s benchmark of 3D fish rendering cost |
| `/aquarium commtest` | Test which addon-message channels work for you |
| `/aquarium reloadtest` | Check whether addons may reload the UI |
| `/aquarium checklist` | The steps for a useful test session |
| `/aquarium version` | Version and interface number |

## Helping test

The most useful thing right now is a play session with the addon installed:

1. Fish for 10+ minutes with auto-loot on, then a few minutes with it off.
2. Run `/aquarium models`, `/aquarium bench`, `/aquarium commtest` (while in a guild or group) and
   `/aquarium reloadtest`.
3. Log out normally, so the game writes the addon's saved data.

The capture is written to `WTF/Account/<account>/SavedVariables/AzerothAquarium.lua`. It records
event order, loot data for your own catches, API availability and benchmark numbers. It never records
other players' names.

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
