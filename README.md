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

**Keep watch is in the test build.** You can open the full-screen tank with the
lantern or `/aquarium watch`. To have it open while you’re AFK, go to
**Options → AddOns → Azeroth Aquarium** and set **When AFK** to **Keep watch**.
The default is **Pause the tank**. Watching gives no idle rewards.

**Spyglass is the standalone Windows companion.** It can display the tank saved when you
log out or use `/reload`. The viewer and screensaver share the addon's day and night water
colors. A Linux test opened the packaged app and drew two sample fish. In simulations, Spyglass
started loading a pinned account while it looked for other saves. If the tray icon failed
to start, the tank kept its close button and could take focus. A tank opened from
screensaver settings did the same.
On December 25 it ran on Windows for the first time. The tank, the screensaver on two screens and an
update all worked. It also found that settings were not saved and that the screensaver did not start
by itself. Both are fixed and checked on Windows. A tank with a real catch is still ahead.

**Before editing `settings.json` outside Spyglass**, choose **Quit** from each viewer’s tray menu.
Close all Status and tank windows, including any opened from screensaver settings,
and close screensaver settings too. Spyglass saves `settings.json` in one step.
If an external editor changes or deletes the file between the final read and the
rename, Spyglass can overwrite the change or recreate the file.

**Living Barrel** will be the first playable milestone. Milestones 1 to 7 make up v1.0.
There’s no release date yet.

| # | Milestone | What it adds | Status |
|---|---|---|---|
| 0 | Evidence | A test build that records how the game reports fishing and loot and how well it draws 3D fish, plus a basic tank window that shows your recent catches as icons | **Partly confirmed in Forever.** The December 10 log showed no false catches across 400 loot windows. The first fishing session is still ahead. |
| W1 | Keep watch | A full-screen tank outside combat and instances. With Keep watch enabled, a new AFK period can open it after five minutes of inactivity. | **Partly confirmed in Forever.** The five-minute AFK timer fired in two Forever sessions. Testing the full-screen view is next. |
| DC1 | Spyglass | Watch your last saved tank on the Windows desktop or use it as a screensaver. | **In testing.** It ran on Windows for the first time, as a window and as a screensaver, and passed its first full check there. |
| 1 | Living Barrel | **First playable.** Your catches live in a small tank that grows from a rain barrel to a cask. Every fish rolls its own grade, weight and rarity. Feeding and care, with happy fish making the currency you spend on the tank. Keeper levels 1 to 10 and a starter fish journal. | **In design.** The [first two catches](docs/design/milestone-readiness.md#a-two-catch-example) show how the planned XP, journal stars and Glimmer fit together. The first fishing session gates development. |
| 2 | Keeper's Path | A fish journal for every zone, junk as decor, a coin hoard and a trophy wall, a rested bonus, weekly orders, achievements and talents | Planned |
| 3 | Guild Waters | See which guildmates keep a tank and how far they've got, weekly guild leaderboards, guild fishing derbies, an opt-in feed of rare catches, and fish you can share in chat | Planned |
| 4 | Bodies | Fish as real 3D creature models | Planned |
| 5 | Bloodlines | Breeding with real two-parent genetics | Planned |
| 6 | Ecosystem | More tank chambers, companions, visitors, decor sets, day and night | Planned |
| 7 | Azeroth Feeds | Zone postcards, holidays and the Fishing Extravaganza, quest, dungeon and reputation relics, and visiting a guildmate's tank | Planned (completes v1.0) |
| 8 | Paragons and Seasons | Long-term breeding goals and the full holiday year | After v1.0 |

### What's built so far

**Confirmed in Forever 1.60.1.** Testing so far covers crafting, fighting mobs, opening
chests and going AFK. We still need a fishing session.

- The six saves from December 16–17 show all eight login checks passing in every session
  and no recorded addon errors. The five-minute timer marked the player Away twice.
  All six sessions used **Pause the tank**.
- In the December 22 save, Forever hid the player’s AFK status on 172 of 197 checks.
  All 25 readable results agreed with chat. The full-screen view still needs a test.
- The companion’s reader opened all six December 16–17 snapshots in an offline test.
  It also opened snapshot 19 from December 22. Each showed an empty tank.
- It never mistook mob loot for a catch: 743 loot windows from mobs and objects, none counted as a fish.
- The 85 game functions, 22 events and 3D model widgets the earlier build checked for all exist.
- It recognises your own loot messages and reads your Fishing skill.

**Built and tested outside the game.** These features pass automated tests that simulate the game.
They still need to be checked in Forever.

- Opening and closing the full-screen tank, including automatic opening with **Keep watch**
  selected, and saving a snapshot of a tank with fish in it.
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

**Preparing for the first fishing session.** We’re testing the offline report with simulated
catches. The [Lantern branch](https://github.com/Zanzagar/azeroth-aquarium/tree/side/w1-lantern)
checks the timing of casts even when one cast spans several loot windows. In a simulated
400-window recording with conflicting times, the report kept every window visible and
withheld the scores. It also tells us when it reaches its search limit so we can tell
an unfinished check from a timing conflict.

**Next up** are the in-game Keep watch checks and the first fishing session.

### A Windows tank and screensaver

[Spyglass](docs/design/asap-plan.md#3-dc1-spyglass-the-standalone-client-first-version)
is a standalone Windows companion for watching your aquarium while WoW is closed.
The desktop window and screensaver use the same swimming rules as the addon.
The screensaver shows your tank at night on the monitor you choose and dark water on the others.

The addon saves a snapshot when you log out or type `/reload`. The status panel shows
when it was saved. Spyglass reads the snapshot without changing your WoW save.
Watching earns no rewards.

The test app drew two sample fish in a headless Linux test. We still need to check
a real catch on the Windows desktop, including the tray controls and both monitors.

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
