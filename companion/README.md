# Azeroth Aquarium companion

A small Windows app for the Azeroth Aquarium addon. It shows your tank as it was at your last save, in a window and
as a screensaver. It is being built in slices (`docs/design/asap-plan.md` section 3, "DC1 Spyglass"). This first
slice is its data path: the reader, the snapshot rules, the launch modes, the save finder and the WoW check.

Not affiliated with or endorsed by Blizzard Entertainment.

## What it reads, and what it never does

- It reads one line: `AzerothAquariumExport` in `WTF\Account\<account>\SavedVariables\AzerothAquarium.lua` under
  your WoW Forever folder. The addon writes that line each time you log out or `/reload`. The format, AAQ 1, is in
  `docs/design/asap-plan.md` Appendix B.
- It never executes, loads or evaluates the save file, and it reads no other part of it.
- It never writes anything in the WoW folder.
- It never reads the game's memory, sends keys or touches the running game. It learns whether WoW is running from the
  Windows process list (`tasklist`) only.
- It makes no network request.

## Layout

- `src/shared/`: the AAQ 1 reader (`aaq1.js`) and the snapshot rules (`snapshot.js`). Pure, Node built-ins only.
- `src/main/`: the main process. Small pure modules (`mode.js`, `paths.js`, `wow.js`), with the Electron glue to come.
- `src/cli/read-export.js`: decodes a save file's export line from the command line.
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
