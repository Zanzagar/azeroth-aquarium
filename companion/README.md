# Azeroth Aquarium companion

A small Windows app for the Azeroth Aquarium addon. It shows your tank as it was at your last save, in a window and
as a screensaver. It is being built in slices (`docs/design/asap-plan.md` section 3, "DC1 Spyglass"). So far: its data
path (the reader, the snapshot rules, the launch modes, the save finder and the WoW check), and the animated tank page.

Not affiliated with or endorsed by Blizzard Entertainment.

## What it reads, and what it never does

- It reads one line: `AzerothAquariumExport` in `WTF\Account\<account>\SavedVariables\AzerothAquarium.lua` under
  your WoW Forever folder. The addon writes that line each time you log out or `/reload`. The format, AAQ 1, is in
  `docs/design/asap-plan.md` Appendix B.
- It never executes, loads or evaluates the save file, and it reads no other part of it.
- It never writes anything in the WoW folder.
- It never reads the game's memory, sends keys or touches the running game. It learns whether WoW is running from the
  Windows process list (`tasklist`) only.
- It makes no network request. The tank page loads only its own four files, under a content security policy that
  allows nothing else.

## The tank page

The tank runs the addon's own pure Lua, unchanged: six files (`src/renderer/lua-files.js`) in PUC Lua 5.1 compiled to
WASM by wasmoon-lua5.1, so fish swim by the same rules as in the game (`docs/design/asap-plan.md` section 3.4). Each
fish's body comes from the addon's `Data/Visuals.lua` and its name from `Data/Catalog.lua`. The art is our own: simple
shapes drawn on a canvas, one per body, in Blizzard's palette (`src/renderer/palette.js` cites every colour). The page
holds no image, sound or font file.

## Layout

- `src/shared/`: the AAQ 1 reader (`aaq1.js`) and the snapshot rules (`snapshot.js`). Pure, Node built-ins only.
- `src/main/`: the main process. Small pure modules (`mode.js`, `paths.js`, `wow.js`), with the Electron glue to come.
- `src/renderer/`: the tank page, as ES modules: `sim.js` (the addon's Lua in wasmoon), `draw.js` and `palette.js` (the
  art), `loop.js` (at most 30 frames a second, none while hidden), `banner.js` (the status line), and `tank.js`, which
  wires them to the canvas. It uses no Electron API, so another host could load it unchanged.
- `src/cli/read-export.js`: decodes a save file's export line from the command line.
- `scripts/`: build steps. `copy-lua.mjs` copies the addon's six Lua files into `lua/`; `bundle.mjs` bundles the page
  into `out/page/`. Both folders are gitignored.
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

To build the tank page into `companion/out/page/`:

```sh
make companion-page
```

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
