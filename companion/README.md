# Azeroth Aquarium companion

A small Windows app for the Azeroth Aquarium addon. It shows your tank as it was at your last save, in a window and as
a screensaver. It is being built in slices (`docs/design/asap-plan.md` section 3, "DC1 Spyglass"). So far: the tank
window, the tray icon and the status panel, which follow your save. The screensaver and the Windows download come
next. It has been tested headless on Linux only: nothing below has run on Windows yet.

Not affiliated with or endorsed by Blizzard Entertainment.

## What it reads, and what it never does

- It reads one line of your save: `AzerothAquariumExport` in
  `WTF\Account\<account>\SavedVariables\AzerothAquarium.lua` under your WoW Forever folder. The addon writes that line
  each time you log out or `/reload`. The format, AAQ 1, is in `docs/design/asap-plan.md` Appendix B.
- It also lists the account folders with the time of each one's save, and reads the version in the addon's
  `AzerothAquarium.toc`.
- It never executes, loads or evaluates the save file, and it uses no other part of it.
- It never writes anything in the WoW folder.
- It never reads the game's memory, sends keys or touches the running game. It learns whether WoW is running from the
  Windows process list (`tasklist`) only, and asks only while the status panel is open.
- It makes no network request. Its pages load only their own files, through the app's own `app://` address, under a
  content security policy that allows nothing else. A request filter cancels anything that is not the app's, and
  Chromium looks up no network name.
- It shows no balloons or notifications, and does not start with Windows.

## The window, the tray icon and the status panel

- **The tank window** opens where you last had it on each display. Closing it hides it: the tray icon's *Show tank*
  brings it back, and *Quit* ends the app. It looks at your save every 2 seconds, and shows a new one once the file
  has been quiet for 1.5 seconds. When a save is damaged or only half written, the last good copy stays.
- **The status panel** (the tray icon's *Status*) says what is on show and why, whether WoW is running, and which
  version of the addon is installed. With several accounts it lets you pick one; until you do, the newest save shows.
  It also holds the window's three options:
  - *Always on top*. The panel then stays on top too, so the tank never covers it.
  - *Borderless*. Drag the window by its water.
  - *Do not take focus*: a click on the tank leaves WoW in front. Windows gives such a window no taskbar button, so
    use the tray icon to bring it back.
- **Its own files** are in `%LOCALAPPDATA%\AzerothAquarium\`: `settings.json`, `last-good.json` (the last good copy of
  your tank) and one folder of Chromium's data per mode.
- **WoW Forever somewhere else?** It looks in `C:\Program Files (x86)\World of Warcraft\_forever_`. For another
  folder, quit the companion, change `"wowFolder": null` in `settings.json` to
  `"wowFolder": "D:/World of Warcraft/_forever_"` (your own path, with forward slashes), and start it again.

## The tank page

The tank runs the addon's own pure Lua, unchanged: six files (`src/renderer/lua-files.js`) in PUC Lua 5.1 compiled to
WASM by wasmoon-lua5.1, so fish swim by the same rules as in the game (`docs/design/asap-plan.md` section 3.4). Each
fish's body comes from the addon's `Data/Visuals.lua` and its name from `Data/Catalog.lua`. The art is our own: simple
shapes drawn on a canvas, one per body, in Blizzard's palette (`src/renderer/palette.js` cites every colour). The page
holds no image, sound or font file.

## Layout

- `src/shared/`: the AAQ 1 reader (`aaq1.js`) and the snapshot rules (`snapshot.js`). Pure, Node built-ins only.
- `src/main/`: the main process.
  - `main.js` hands Electron to `launch.js`, which picks the mode and settles what must come before Electron is ready.
    `shell.js` then runs the app. `windows.js` is the only module that makes a window, and hardens every page;
    `tank-window.js` holds the tank window and its three options.
  - `poller.js` watches the save, `store.js` is the only module that writes to the disk, and `programs.js` the only
    one that starts a program.
  - `preload.js` gives the pages their eight calls, and `bridge.js` answers them and checks every argument.
    `app-protocol.js` and `request-filter.js` decide what a page may load.
  - The rest are small and pure: `settings.js`, `last-good.js`, `placement.js`, `paths.js`, `dirs.js`, `inside.js`,
    `mode.js`, `wow.js` and `addon-version.js`. `smoke.js` is the app's part of the headless smoke.
- `src/renderer/`: the two pages, as ES modules. They use no Electron API, so another host could load them unchanged.
  - The tank page: `sim.js` (the addon's Lua in wasmoon), `draw.js` and `palette.js` (the art), `loop.js` (at most 30
    frames a second, none while hidden), `banner.js` (the status line), and `tank.js`, which wires them to the canvas.
  - The status panel: `status-text.js` (its words), `status-panel.js` (its controls) and `status.js`.
- `src/cli/read-export.js`: decodes a save file's export line from the command line.
- `scripts/`: build steps. `copy-lua.mjs` copies the addon's six Lua files into `lua/`; `bundle.mjs` bundles the
  pages; `make-icon.mjs` draws the icon; `build-app.mjs` puts the whole app into `out/app/`; `smoke.mjs` is the
  headless smoke. Everything they make is gitignored.
- `test/`: `node --test` suites. Every test file is named `*.test.js`.

## Build and test

You need Node 22 or later. From the repository root:

```sh
make companion-test
```

From a git worktree, where the gitignored `tools/lua51` is absent, give it a Lua 5.1 by absolute path:

```sh
make LUA=/absolute/path/to/lua companion-test
```

Or by hand: `cd companion && npm ci --ignore-scripts && LUA51=/absolute/path/to/lua npm test`.

The sim's tests run the page's Lua driver on native Lua 5.1 too (`test/drivers/sim-native.lua`) and require the same
digits. They use `$LUA51` when it exists, else `../tools/lua51/bin/lua`, and skip only when neither exists.

To build the two pages into `companion/out/page/`:

```sh
make companion-page
```

To run the real app headless, on Linux x64:

```sh
make companion-smoke
```

It fetches Electron's Linux build (kept in `~/.cache/electron`), packs the app into an `app.asar` as the Windows app
will be, and runs it with no display on a test save. It fails unless the tank page draws the save's two fish, again
after *Borderless* has made its window anew, the status panel shows the save, every request is the app's own, Chromium
itself used no network, and the app keeps its settings and its last good copy, under `companion/out/smoke/` only.

`test/cross-codec.test.js` encodes Appendix B's golden vectors with the addon's own `AzerothAquarium/Core/Codec.lua`
and decodes them here. It skips, naming what is missing, while that file does not exist. Once it exists the check
must run: without a Lua 5.1 binary it fails, and so does a codec the addon's TOC does not list.

## Reading a save by hand

```sh
node companion/src/cli/read-export.js path/to/AzerothAquarium.lua
```

It prints the status (`ok`, `missing`, `torn`, `checksum`, `corrupt` or `newer`), the version, and the payload or
the reason. It exits 0 when the export is ok, 1 for any other status, and 2 when it cannot read the file.

## License

MIT, as the rest of this repository (`LICENSE`).
