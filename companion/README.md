# Azeroth Aquarium companion

A small Windows app for the Azeroth Aquarium addon. It shows your tank as it was at your last save, in a window and as
a screensaver (`docs/design/asap-plan.md` section 3, "DC1 Spyglass"). `README-FIRST.txt` says how to install it; it is
in the Windows download. It ran on Windows 11 on December 25, 2026, as a window and as a screensaver. What is still
open there stands in `docs/handoffs/`.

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
- It starts two other Windows programs, and only for its two screensaver buttons: `rundll32`, which opens Windows' own
  screensaver dialog, and `reg`, which reads the Windows screensaver selection and policy.
- It makes no network request. Its pages load only their own files, through the app's own `app://` address, under a
  content security policy that allows nothing else. A request filter cancels anything that is not the app's, and
  Chromium looks up no network name.
- It shows no balloons or notifications, and does not start with Windows.

## The window, the tray icon and the status panel

- **The tank window** opens where you last had it on each display. Closing it hides it: the tray icon's *Show tank*
  brings it back, and *Quit* ends the app. It looks at your save every 2 seconds, and shows a new one once the file
  has been quiet for 1.5 seconds. When a save is damaged or only half written, the last good copy stays. If another
  program keeps that copy, `last-good.json`, locked for more than a third of a second while the app starts, the app goes
  on without it, so a save older than the copy then shows as the current one.
- **The status panel** (the tray icon's *Status*) says what is on show and why, whether WoW is running, and which
  version of the addon is installed. With several accounts, *Newest save* follows the one that saved last, within about
  a minute. Picking an account keeps to it, even if its save disappears, until you choose *Newest save* again. The tank
  on show stays until the other save has been read.
  It also holds the window's three options:
  - *Always on top*. The panel then stays on top too. It comes to the front when you open Status or change an option,
    and the tank does with *Show tank*.
  - *Borderless*. Drag the window by its water.
  - *Do not take focus*: a click on the tank leaves WoW in front. Windows gives such a window no taskbar button, so
    use the tray icon to bring it back.

  Your fish swim in the Moonbell reef, unless you choose *2D* under *Look* in Status. That goes for this window and for
  the screensaver. 2D is the choice for a slow PC. When this PC cannot draw the reef or is too slow for
  it, the tank goes back to 2D by itself. For the window, Status says why. It tries the reef again at the next start,
  unless you choose 2D. A crowded tank gets simpler shapes, and so does one whose frames come too late for some seconds,
  step by step, before it goes back to 2D.
- **Without a tray icon**, the tank keeps its close button and can take focus. This also applies
  to a tank opened from the screensaver settings. You can still save *Borderless* and *Do not
  take focus* for the next viewer with a tray icon.
- **Its own files** are in `%LOCALAPPDATA%\AzerothAquarium\`: `settings.json`, `last-good.json` (the last good copy of
  your tank) and one folder of Chromium's data per mode. `settings.lock` is always empty and belongs there. A failed or
  interrupted write can leave a small file named after one of the first two with one or two numbers and `.tmp`, such as
  `settings.json.1234.0.tmp` or `last-good.json.1234.0.tmp`. Later runs leave it alone, and you can delete it once all
  copies are closed. Leave anything else in that folder alone, also another `.tmp` file or a `settings.lock` that is not
  empty. Elsewhere it makes the screensaver, beside the `.exe`. While it
  replaces an older one, that file is kept there as `AzerothAquarium.scr.previous`. Making, replacing or
  checking one also leaves a copy of a small helper in Windows' temporary folder, which Electron makes to load it.
- **If a settings save is pending**, Status shows a warning. Spyglass retries within a minute,
  on your next edit and when you quit. Until the save succeeds, the separate screensaver uses
  the last saved account, the last saved look or else the Moonbell reef, and the last saved
  display or else the primary display.
- **Before editing `settings.json`**, select **Quit** in each viewer’s tray menu.
  Close all Status and tank windows, including any opened from screensaver settings.
  Close screensaver settings too.
  Spyglass replaces the complete file in one step. If an external editor changes or deletes
  the file between the final read and the rename, Spyglass can overwrite that change or
  recreate the file.
- **If settings become unreadable**, disappear after launch, or use an unsupported
  version, Status warns on the next attempted save, or when you press **Use as screensaver**.
  Startup checks the file too. Options, account
  selection and window placement apply to this run only. The screensaver display picker is
  disabled. After detecting the problem, Spyglass leaves the file alone for the rest of this run.
  It does not make or update the screensaver either, because it cannot tell which WoW folder to stay out of.
  Select **Quit** in the viewer’s tray menu. Close every screensaver settings and tank window.
  If there is no tray icon, close every Status and tank window.
  For a newer settings file, update Spyglass instead of changing its version.
  Otherwise, repair the JSON or restore access. Then show file name extensions in File Explorer and
  restart with `AzerothAquarium.exe`.
  In a new file, omit "v" or use the number 1, without quotes.
  Use a UTF-8 JSON object with at most one leading byte-order mark. If the file is a link, check
  that its target still exists. Only changes made after a successful restart are saved.
- **On battery** the tank draws 10 frames a second instead of 30. A change shows within a minute, in the screensaver
  within half a second.
- **WoW Forever somewhere else?** It looks in `C:\Program Files (x86)\World of Warcraft\_forever_`. For another
  folder, quit the companion and change `"wowFolder": null` in `settings.json` to
  `"wowFolder": "D:/World of Warcraft/_forever_"` (your own path, with forward slashes). Then show file name extensions
  in File Explorer and start `AzerothAquarium.exe` again.

## The screensaver

- **Before first launch or an update**, show file name extensions in File Explorer and check the app folder. Use a
  fresh, empty folder for a new installation.
  Starting `AzerothAquarium.exe` can replace an existing `AzerothAquarium.scr` during automatic repair.
  Stop before launch if you cannot identify the file.
- **Use as screensaver**, in the status panel, makes `AzerothAquarium.scr` beside `AzerothAquarium.exe` as a second name
  for the same file. Spyglass does this only on an NTFS drive of this PC. Windows may refuse it in a folder that
  OneDrive or a similar service keeps in sync. `%LOCALAPPDATA%\Programs` works. Spyglass checks the installation before asking Windows to open its dialog.
  With `AzerothAquarium` chosen, set how long to wait and press **OK**.
  If installation or verification fails, leave the selection alone. Check the folder before retrying.
  Close other copies first. Another program can still change the file after Spyglass checks it.
- **Without file name extensions**, File Explorer shows both as `AzerothAquarium`. Show the extensions before you start,
  rename, move or delete either file.
- **A folder without spaces in its path** is best. Windows may not start the screensaver by itself if there is a space,
  such as in a Windows user name of two words: it can put such a path in quotes, and then never uses it. If it does not
  start, quit all copies, move the app to a folder without spaces in its path, such as `C:\Apps\AzerothAquarium`, and
  press **Use as screensaver** there.
- **To update the app**, quit all copies, show file name extensions in File Explorer and rename the old
  `AzerothAquarium.exe` to a name that is not in use, such as `AzerothAquarium-old.exe`, before you copy the new files
  into its folder. If Windows cannot rename it, stop. The screensaver can be the same file under another name, and
  copying over it could damage both if the copy is interrupted. Once the app and the screensaver work, delete only the
  file you renamed.
- **Replacing an older screensaver** takes one step. The older file is kept beside it as
  `AzerothAquarium.scr.previous` until the new one is checked. If two copies of the app try at once, the first one
  stays and the other can try again. An interruption can leave the older file there, and Status says what to do.
  If `AzerothAquarium.scr` is missing then, quit all copies, start `AzerothAquarium.exe` and press **Use as screensaver**.
- **Remove screensaver** checks the local file and the Windows selection. [Follow the steps for your result](#removing-the-screensaver).
- **While it runs**, the tank is at night on the display you picked (*Tank on*; else the primary one). Every other
  display shows the reef without fish and without its jellyfish, or plain water if you chose *2D*. A display that cannot
  draw the reef or is too slow for it goes back to 2D by itself. The others keep it. If the page on a display crashes,
  all displays start again in 2D, and after a second crash the screensaver ends. It reads your save once, as it
  starts; when the save does not read, the copy that the viewer last kept shows. It writes nothing but Chromium's
  own data, so that copy can be older than the tank that the screensaver showed the time before.
- **One tank across your displays**: with several of them, *Tank on* also offers *Both displays, as one tank* (*All
  displays, as one tank* with three or more). The displays must be side by side in Windows. One may stand higher or lower
  than another, or have another size, and each shows the whole height of the water. Your fish swim from one display to
  the next, from left to right and back. Their size goes by that height, so on an upright display they are larger than
  in a tank on that display alone. A display that needs much longer than the others to get the reef ready shows the
  water without fish until then. The time and the text of an empty tank are on the primary display. When one
  display cannot draw the reef or is too slow for it, all of them go back to 2D together.
- **It ends** on a key, a click, the wheel, a touch, or a mouse that moved more than about 12 pixels. On a display that
  Windows scales, that can be a few pixels more or less. After its first 2
  seconds it also ends, within about a second, when Windows tells of input that none of its windows saw, such as a key
  typed into a program that kept the focus. Windows reports idle time in whole seconds. If startup
  stalls, a key pressed just as the two seconds end can look like the click that started the preview.
  Press another key or move the mouse to close the screensaver.
- **It does not keep the displays on.** Your power plan decides that.
- **When a display comes or goes** while it runs, the screensaver adjusts. Some displays also go away for Windows when they
  switch off. A new display is covered at once. If the tank's display goes, the tank moves to the primary one, and back
  once its own is there again. One tank across your displays is arranged anew over those that are there. The picture
  starts again on all of them then, with your fish at new places.
- **In Windows' dialog**, *Settings* opens the status panel, and the small preview stays blank. An option changed in
  that panel reaches a tank window that is already open when the app starts next.

## Removing the screensaver

Quit all running copies using **Quit** in each tray menu. Without a tray icon, close every Status and tank window.
Close screensaver settings. Show file name extensions in File Explorer.
Before starting, verify the build and folder. Use this build with read-only removal.
Older builds can change your selection and delete files. Starting Spyglass to open Status can replace an existing
`AzerothAquarium.scr` during automatic repair, before you press any button.
Check that the file belongs to this installation. If unsure, stop before launch.

In File Explorer, open the intended app folder, type `cmd` in the address bar and press Enter.
In Command Prompt, run `.\AzerothAquarium.exe --status`.
Wait for startup to finish if the button is disabled. In Status, press **Remove screensaver**.
Wait for the result. This check leaves files and the Windows selection unchanged.

Check the folder shown in Status. Stop on any error or failed check.
Stop if the folder differs or is missing, if the file or selection changed or if you are unsure.
In these cases, leave files and the Windows selection unchanged.
If Windows policy applies or cannot be checked, ask your administrator.

- Only if Status confirms this copy is selected, open **Screen Saver Settings** in Windows.
  If this copy is still selected, choose **(None)** or another screensaver and click **OK**.
  Otherwise leave the selection unchanged. Keep all files in place.
  Close Screen Saver Settings and retry **Remove screensaver** in Status. Wait for the new result.
- If Status reports no local screensaver file and gives no warning, there is nothing to delete.
  Leave other copies and the Windows selection alone.
- Only if Status verified this copy, found it unselected and gave File Explorer instructions,
  note the folder and file name. Then quit all copies and close screensaver settings.
  In File Explorer, show file name extensions. Confirm the folder and exact name.
  If anything changed or you are unsure, stop.
  If other Windows accounts use this folder, stop. One of them may have this screensaver selected.
  Delete only `AzerothAquarium.scr` in the folder shown in Status. Leave the folder and all other files in place.
- An interrupted update can leave `AzerothAquarium.scr.previous` there. Status names it, but this check does not
  cover it. Leave it in place unless you know it is your earlier screensaver. That note alone is not a warning.

## The tank page

The tank runs the addon's own pure Lua, unchanged: six files (`src/renderer/lua-files.js`) in PUC Lua 5.1 compiled to
WASM by wasmoon-lua5.1, so fish swim by the same rules as in the game (`docs/design/asap-plan.md` section 3.4). Each
fish's body in 2D comes from the addon's `Data/Visuals.lua` and its name from `Data/Catalog.lua`. All the art is our
own, and code draws it: the Moonbell reef, with a body and colours for each fish of the catalogue
(`src/renderer/look/moonbell/`), and in 2D simple shapes, one per body, in Blizzard's palette (`src/renderer/palette.js`
cites every colour). The page holds no image, sound or font file.

## Layout

- `src/shared/`: the AAQ 1 reader (`aaq1.js`) and the snapshot rules (`snapshot.js`). Pure, Node built-ins only.
- `src/main/`: the main process.
  - `main.js` hands Electron to `launch.js`, which picks the mode (`mode.js`) and settles what must come before
    Electron is ready. `shell.js` then runs the viewer or the `.scr`'s settings, and `screensaver.js` the running
    screensaver, which `exitpolicy.js` ends. `windows.js` is the only module that makes a window, and hardens every
    page; `tank-window.js` holds the tank window and its three options.
  - `poller.js` watches the save. Only `store.js` writes the companion's own files. `install.js` has the Windows helper
    make the `.scr`, or look at the one that is there. It alone loads that helper, when you press *Use as screensaver*
    or when a start has an older `.scr` to replace. `programs.js` is the only module that starts a program.
  - `preload.js` gives the pages their thirteen calls, and `bridge.js` answers them and checks every argument.
    `app-protocol.js` and `request-filter.js` decide what a page may load.
  - The rest are small: `settings.js`, `last-good.js`, `placement.js`, `displays.js`, `paths.js`, `dirs.js`,
    `inside.js`, `wow.js` and `addon-version.js`. `smoke.js` is the app's part of the headless smoke.
- `src/renderer/`: the two pages, as ES modules. They use no Electron API, so another host could load them unchanged.
  - The tank page: `sim.js` (the addon's Lua in wasmoon), `draw.js` and `palette.js` (the art), `loop.js` (at most 30
    frames a second, 10 on battery, none while hidden), `banner.js` (the status line), and `tank.js`, which wires them
    to the canvas. `look/painter.js` draws with the look that is on, or in 2D whenever that look cannot, `look/guard.js`
    notices frames that stay late, and `look/moonbell/` is the Moonbell reef and its fish. One simulation moves the
    fish for every look. The reef keeps them a little farther from the sides of the tank, so a fish can shift when the
    look changes. For one tank across several displays, `look/panes.js` says which part each page draws, `look/roam.js`
    lets the fish swim through all of it at their own pace, and `look/scene.js` is what the one page that runs the tank
    tells the others in every frame.
  - The status panel: `status-text.js` (its words), `status-panel.js` (its controls) and `status.js`.
- `src/cli/read-export.js`: decodes a save file's export line from the command line.
- `scripts/`: build steps. `copy-lua.mjs` copies the addon's six Lua files into `lua/`; `bundle.mjs` bundles the
  pages; `make-icon.mjs` draws the icon; `build-app.mjs` puts the portable app into `out/app/`. For the
  Windows download, `package.mjs` also compiles `native/placement.c` into `src/main/placement.node`
  inside the app archive. In one call that helper gives the app its second name. An older `.scr` is moved aside first,
  then deleted once the new one was read, or put back (`native/placement.h`). `smoke.mjs` is the headless smoke, and
  `check-art.mjs` takes pictures of the Moonbell look. Everything they make is gitignored.
- `README-FIRST.txt` and `licenses/`: the texts that go into the download. What it holds of others is in
  `THIRD-PARTY-NOTICES.md`.
- `test/`: `node --test` suites. Every test file is named `*.test.js`.

## Build and test

You need Node 22.12.0 or later for the Electron build tools on Linux. Testing also needs GCC and
Node headers under `../include/node` relative to the Node executable's directory. One test
loads a Linux build of the placement helper on a simulated NTFS (`test/native/windows.h`). Only a
Windows run can check loading in Electron and actual NTFS operations.

Run this from the repository root.

```sh
make companion-test
```

From a git worktree, where the gitignored `tools/lua51` is absent, give it a Lua 5.1, by a path from the repository root or an
absolute one:

```sh
make LUA=path/to/lua companion-test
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
is, and runs it with no display on a test save. Nothing there can draw the reef, so the tank goes back to 2D. It fails
unless the tank page draws the save's two fish, again after *Borderless* has made its window anew, the status panel
shows the save, every request is the app's own, Chromium itself used no network, and the app keeps its settings and its
last good copy, under `companion/out/smoke/` only.

To build the Windows download on Linux, allow about 1 GB of free memory. Install `python3` for
the zip and `x86_64-w64-mingw32-gcc-posix` for the Windows helper (Ubuntu package
`gcc-mingw-w64-x86-64-posix`). The dry run and Linux smoke do not use the cross-compiler.

```sh
make companion-package
```

It writes `companion/dist/AzerothAquarium-Companion-<version>-win-x64.zip`, with the version from `package.json`, or
from the tag in a release run. It sets the `.exe`'s fuses, and refuses to make the zip when the `.exe` is not a 64-bit
Windows program, a file of the app is missing or unplanned, or any game art, sound, model or font file is in there.
`npm run package -- --dry-run` only lists what goes in beside Electron's own files. The `companion` job in
`.github/workflows/release.yml` does the same, and only a pushed version tag attaches the zip to the GitHub Release.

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
