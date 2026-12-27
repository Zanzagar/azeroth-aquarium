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

*As of December 27, 2026. The [changelog](CHANGELOG.md) lists what has changed.*

**The first playable milestone, Living Barrel, is built, but it isn't in the game yet.** It waits for the developer's
first real fishing session with the test build, which will show whether the game reports a catch the way we expect.

- **Being built now:** a row of words beside your cast bar while you fish, the talents and offers of Keeper's Path,
  the nursery for breeding, and one tank across two monitors for Spyglass.
- **Next:** that fishing session, then Living Barrel in the game.

Milestones 1 to 7 make up v1.0. There's no release date yet.

| # | Milestone | What it adds | Status |
|---|---|---|---|
| 0 | Evidence | A test build that records how the game reports fishing and loot and how well it draws 3D fish, plus a basic tank window that shows your recent catches as icons | **Partly confirmed in Forever.** It never took mob loot for a catch. The first fishing session is still ahead. |
| W1 | Keep watch | Your tank, full screen, while you take a break. Open it with the lantern or `/aquarium watch`, or let it open by itself when you go AFK (Options → AddOns → Azeroth Aquarium → **When AFK**). It gives no idle rewards. | **Partly confirmed in Forever.** The five-minute AFK timer fired in two sessions. The full-screen view still needs a look in the game. |
| DC1 | Spyglass | Your last saved tank on the Windows desktop, or as a screensaver. | **Finished, not released yet.** It passed its checks on Windows as a window and as a screensaver. A 3D reef for it has run on Windows too. |
| 1 | Living Barrel | **First playable.** Your catches live in a small tank that grows from a rain barrel to a cask. Every fish rolls its own grade, weight and rarity. Feeding and care, with happy fish making the currency you spend on the tank. Keeper levels 1 to 10 and a starter fish journal. | **Built and reviewed, not in the game yet.** Everything in it passes automated tests that simulate the game. The [first two catches](docs/design/milestone-readiness.md#a-two-catch-example) show how it adds up. |
| 1+ | The Line Home | Company while you fish: a small row by your cast bar says what the next press does, then what you caught and where it went. Later the line you cast also hangs in your own tank. | **Being built.** [The design](docs/design/fishing-moment.md) |
| 2 | Keeper's Path | A fish journal for every zone, junk as decor, a coin hoard and a trophy wall, a rested bonus, weekly orders, achievements and talents | Planned. Its talents and offers are being built. |
| 3 | Guild Waters | See which guildmates keep a tank and how far they've got, weekly guild leaderboards, guild fishing derbies, an opt-in feed of rare catches, and fish you can share in chat | Planned. The rules for derbies and leaderboards are built and tested outside the game. |
| 4 | Bodies | Fish as real 3D creature models | Planned |
| 5 | Bloodlines | Breeding with real two-parent genetics | Planned. The genetics engine is built, the nursery is being built. |
| 6 | Ecosystem | More tank chambers, companions, visitors, decor sets, day and night | Planned |
| 7 | Azeroth Feeds | Zone postcards, holidays and the Fishing Extravaganza, quest, dungeon and reputation relics, and visiting a guildmate's tank | Planned (completes v1.0) |
| 8 | Paragons and Seasons | Long-term breeding goals and the full holiday year | After v1.0 |

### What's built so far

**Confirmed in Forever 1.60.1.** Testing so far covers crafting, fighting mobs, opening chests and going AFK. No fishing yet.

- The addon loads cleanly: in six sessions on December 16 and 17 every login check passed and no addon error was recorded.
- It never mistook mob loot for a catch: 743 loot windows from mobs and objects, none counted as a fish.
- It recognises your own loot messages and reads your Fishing skill.
- The AFK timer works. Forever often hides whether you are AFK, but every answer it did give agreed with the chat.
- Spyglass can read the real saves. Each showed an empty tank, as it should without a catch.

**Built and tested outside the game.** These features pass automated tests that simulate the game.
They still need to be checked in Forever.

- All of Living Barrel: catches that move into a saved tank, feeding, Glimmer, Keeper levels, the fish journal and
  its windows. Two reviews of the whole milestone approved it.
- Keep watch's full-screen tank, and the snapshot of your tank that Spyglass shows.
- Catch detection for fishing itself: spotting your own catches and sorting them into fish, junk,
  coins, treasure and the rest.
- Fair rarity rolls that other players' addons can check, and two-parent genetics for breeding.
- Derbies, weekly boards and messages for the guild, within the limits reported for Forever.
- Drawing fish as 3D models, with item icons as the fallback.
- Saved data that upgrades itself from one version to the next.

### A Windows tank and screensaver

**Spyglass** is a small Windows app for watching your aquarium while WoW is closed, in a window or as a screensaver.
Its fish swim by the same rules as in the addon. The screensaver shows your tank at night on the monitor you choose
and dark water on the others.

The addon saves a snapshot when you log out or type `/reload`, and Spyglass shows when that was. It only reads the
snapshot: it never changes your WoW save, and watching earns no rewards. It has run on Windows with sample fish, on two
monitors. A real catch is still to come. [More about Spyglass](companion/README.md)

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
3. Restart the game fully so it loads the new files, then type `/aquarium`.

Requires WoW Forever 1.60.1 or later.

## Commands (test build)

These are the developer's test commands. The beta's commands will be listed here.

| Command | What it does |
|---|---|
| `/aquarium` | Open or close the tank (`/azaq` works too) |
| `/aquarium watch` | Open the full-screen tank outside combat and instances. Use the command again or press Escape to close it. |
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
benchmark results. With logging on, it also records AFK status and when the full-screen tank opens
and closes. It never records other players' names.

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
