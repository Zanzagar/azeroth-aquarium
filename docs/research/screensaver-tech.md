# Screensaver and second-screen tech: building the Windows companion from this machine

Date: 2026-12-01 · Status: research

## Summary

- **Yes, both, as one Windows program.** A thin native host owns the windows and the `.scr` contract. It shows a WebView2 page that draws the tank and runs our pure Lua modules, unchanged, on PUC Lua 5.1.5 compiled to WebAssembly. The same binary, renamed `.scr`, is the screensaver. No Windows binary was built here; the Lua part was run here (§4). **I** (design) on **V** parts.
- **"Affiliated with the game" has a hard limit outside the client.** An external window can only show the tank as of the last `/reload` or logout. Between saves it can animate, but it cannot learn of a new catch. A *live* second screen is the in-game route (`docs/research/in-game-second-screen.md:8`). The companion fits the screensaver, which runs with WoW closed so the save is final, and an ambient window between saves (`docs/research/companion-data-channel.md:7`). **V/L** (sibling docs) / **I**
- **The `.scr` contract is small but strict.** No argument or `/c` opens settings. `/p <decimal HWND>` draws a preview as a child of that window. `/s` runs the screensaver [S1]. This PC's own shell verbs are: Test = `"%1" /S`, Configure = `"%1"` with no argument, and Install = `rundll32.exe desk.cpl,InstallScreenSaver %l`. A bare launch must therefore open settings, never the tank (§2.1). **V**
- **The lock option changes the runtime.** With "On resume, display logon screen" on [S10], Windows switches to a separate ScreenSaver desktop [S3]. It runs the screensaver in a job object, and every process in the job "is forcibly terminated" at unlock [S4]. A WebView2 user data folder can be shared only within one desktop [S12]. So the screensaver needs its own data folder and must write its watch ledger as it goes. **V** docs / **I** consequences (§2.5)
- **Power: a screensaver does not keep the display awake.** Windows does not count video output as activity, and `SetThreadExecutionState` "does not stop the screen saver from executing" [S5]. Default to the user's power plan. On this PC the display never turns off and the laptop has hybrid graphics, so a screensaver could run all night, and idle cost matters (§1, §2.5). **V/I**
- **Lua was tested, not recalled (§4).** All 16 pure files load unchanged in every VM tried. Native PUC 5.1.5, PUC 5.1.5 in WASM (`lua-wasm-bindings`) and `wasmoon-lua5.1` reproduce every test vector and a 900-step Tank run bit for bit. Lua 5.3, 5.4 and 5.5 lose `Rolls.seedFrom` to the missing global `unpack`. wasmoon (5.4) also loses `Wire` to the missing `math.frexp`. Fengari's 32-bit integers *silently* change the MurmurHash, MRG32k3a, Motion, Genetics and Tank results. **V** (run here)
- **The brief's `setfenv` worry sits in test and tool loaders, not the addon.** `setfenv` appears only in `tests/stubs/wow_env.lua:364`, `tests/test_client_fixtures.lua:9` and `tools/capture-report.lua:23,33`. `getfenv` appears nowhere. Luacheck's PURE list leaves both out of Core, Sim and Data (`.luacheckrc:21-23`). A 5.2+ host would load each chunk with an environment instead. The real constraints are global `unpack`, `math.frexp`/`ldexp` and 5.1's number semantics. **V**
- **This machine has no Windows toolchain at all.** WSL has gcc, make, Node 26 and Python 3.12. It has no mingw, clang, zig, Rust, .NET SDK, wine or cmake. The Windows side has runtime-only .NET 6 and 8 (both past end of support), in-box .NET Framework 4.8.x with a C# 5 `csc.exe`, and WebView2 158. It has no Visual Studio, Windows SDK or signtool (§1). **V**
- **Some toolchains fit the 200 MB download cap and some do not.** These are over it: the .NET 10 SDK (243 MB), Godot's export templates (1.28 GB), and Tauri's Linux cross-build, which also needs sudo-installed NSIS and LLVM. These fit: llvm-mingw (84 MB) and each Rust component (85 MB or less). GitHub's `windows-2025` runner already has Rust 1.100, VS 2022 with the Windows 11 SDK, LLVM 20 and .NET 8 to 11 (§5). **V**
- **The second-screen window is plain Win32.** It is a borderless `WS_POPUP` on the chosen monitor, optionally topmost. `WS_EX_NOACTIVATE` means a click does not take focus from WoW, which would otherwise drop to `maxFPSBk` 30. Layered plus transparent styles make it click-through. Per-monitor-v2 DPI awareness is required, because this PC mixes 100 % and 150 % scaling and the second monitor sits at negative x (§3). **V** docs / **I**
- **Distribution:** a GitHub Release asset next to the addon zip. CurseForge rejects executables and external download links. An unsigned build gets "Windows protected your PC", restarts its reputation at every version, and is blocked outright where Smart App Control is on. Signing options: Artifact Signing at about $9.99 a month (individuals in the US and Canada only), OV at $150–300 a year, SignPath (free for open source). EV no longer skips the warning (§6). **V**
- **Recommendation (§7):** a C++ host built on `webview/webview` (MIT), plus the page and PUC 5.1 WASM. Releases build on the `windows-2025` runner. A local build needs three user-local downloads: llvm-mingw (84 MB), the WebView2 SDK headers (a 9.8 MB nupkg) and the webview source. cmake is absent. Rust with `wry` is the alternative. A C# 5 host on the in-box .NET Framework is the no-download fallback. The first spike is listed in §7.3. **I**

## How to read this

- **Tags.** **V** VERIFIED: read at the cited line or URL, or observed by a probe or test run here on 2026-12-01. **L** LEAD: a secondary or self-reported claim I did not check. **I** INFERRED: my reasoning. Nothing here has reached the repo's `client-verified` tier (`AGENTS.md:23`).
- **Aliases.** `SCR/` is `/home/corey/.cache/azeroth-aquarium-scratch/screensaver-tech/`. It holds every probe output, the Lua harness (`scripts/harness.lua`, `scripts/run-vms.js`, `scripts/native.lua`), each VM's output (`out/`), and the npm packages (`dl/`). `FF/` is `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/`. `IQ/` is `/home/corey/.cache/azeroth-aquarium-scratch/insaniquarium-virtual-tank/popcap/`. Repo paths are relative.
- **Premise corrections.**
  1. The brief cites `#decided-away-2026-12-01` ("nothing runs offline"). That rule is amended by `#decided-screensaver-idle-2026-12-01` (`docs/design/owner-forks.md:35,162-178`): screensaver time may now earn bounded progress. So the `.scr` writes a watch ledger (`docs/design/idle/night-watch.md:30,41-43`), and that shapes §2.5.
  2. The `setfenv` location is corrected in the summary.
  3. Sibling research already covers in-game spanning (`in-game-second-screen.md`), art (`companion-assets.md`) and the data channel (`companion-data-channel.md`). This file covers only the program that runs outside WoW.

## 1. This machine, probed read-only

| Area | Found | Source |
|---|---|---|
| WSL | Ubuntu 24.04.4 on WSL2 kernel 6.18.33.2; 16 vCPU; 7.4 GiB RAM (the VM's, not the PC's); 914 GB free; interop enabled | `SCR/probe-wsl.txt`, `SCR/probe-wsl-2.txt` **V** |
| WSL, present | gcc 13.3.0, GNU make 4.3, Python 3.12.3 (no `pip`, no `ensurepip`), Node 26.3.1 + npm 11.16.0, git 2.43.0, gh 2.98.0, curl, wget, xz, unzip; PUC Lua 5.1.5 in `tools/lua51` | same; `tools/setup-lua.sh:8-18` **V** |
| WSL, absent | Every Windows-targeting compiler or linker (`x86_64-w64-mingw32-gcc`, clang, lld, llvm-rc, windres, zig); rustc, cargo and rustup; dotnet, mono and msbuild; wine; docker and podman; cmake and ninja; emcc; godot; makensis; osslsigncode; signtool; zip and 7z | `SCR/probe-wsl.txt` **V** |
| Windows | Build 10.0.26200.9974 (**V**; Windows 11 by build number, **I**); Windows PowerShell 5.1 (no pwsh 7); winget; Git for Windows | `SCR/probe-host-2.txt`, `SCR/probe-host-3.txt` |
| .NET | `dotnet.exe` with NETCore.App and WindowsDesktop.App 6.0.11 and 8.0.22, and no `sdk` folder. 8.0 reached end of support on 2026-11-10 and 6.0 on 2024-11-12. The current LTS is 10.0, supported to 2028-11-14 | `SCR/probe-host.txt`; [S26] **V** |
| .NET Framework | 4.8.x (Release 0x82405, Version 4.8.09221). In-box `csc.exe` 4.8.9221.0 says it "only supports language versions up to C# 5". `MSBuild.exe` 4.0.30319. A Windows component, so no end date | `SCR/probe-host-3.txt`; [S29] **V** |
| WebView2 | Evergreen Runtime 158.0.4370.45, and Edge 158 | `SCR/probe-host.txt` **V** |
| Windows, absent | Visual Studio and Build Tools; the Windows SDK, so no signtool; Node, Rust, LLVM, MSYS2, Docker, Godot. `python.exe` resolves only to `WindowsApps` stubs (**I**: the Store alias) | `SCR/probe-host.txt`, `SCR/probe-host-3.txt` **V** |
| Hardware | Ryzen 7 7840HS (8C/16T), 15.3 GB RAM, RTX 4060 Laptop GPU plus Radeon 780M. That makes it a hybrid-graphics laptop (**I**) | `SCR/probe-host-3.txt` **V** |
| Monitors | DISPLAY5 is primary, 1920×1080 at (0,0). DISPLAY1 is 2560×1440 at (−2560, 226). A DPI-unaware query saw DISPLAY1 as 1707×960, which means 150 % scaling (**I**) | `SCR/probe-host-2.txt` **V** |
| WoW display | `GxFullscreenResolution "2560x1440"`, `GxWindowedResolution "1920x1080"`, `GxMaximize "1"`, and no `GxMonitor` line (default 0, "use the primary monitor") | `FF/WTF/Config.wtf:48,85,131`; `in-game-second-screen.md:65` **V** |
| Screensaver | None selected (`SCRNSAVE.EXE` empty). ScreenSaveActive 1, ScreenSaveTimeOut 60, ScreenSaverIsSecure 0, no policy key. "Turn off display after" is Never on both AC and DC | `SCR/probe-host-3.txt` **V** |
| Smart App Control | `VerifiedAndReputablePolicyState` = 0, which means Off | `SCR/probe-host-2.txt`; [S42] **V** |
| In-box `.scr` | `System32`: Bubbles, Mystify, PhotoScreensaver, Ribbons, scrnsave, ssText3d | `SCR/probe-host-2.txt` **V** |
| AddOns ACL | `BUILTIN\Users:(I)(OI)(CI)(F)` on `FF/Interface/AddOns`, so a non-elevated companion can write its ledger folder here | `SCR/probe-acl.txt` **V** |
| WebView2 in use now | 44 `msedgewebview2.exe` processes from 7 other apps' data folders (7 browser, 8 renderer, 7 GPU, 15 utility, 7 crashpad), 585 MB working set in all. That is about 84 MB per app (**I**) | `SCR/probe-wv2mem.txt` **V** |
| Precedent | WeakAuras Companion is installed here: Electron, 335 MB on disk, a 177 MB exe, updating from GitHub Releases (`provider: github`) | `%LOCALAPPDATA%\Programs\weakauras-companion\resources\app-update.yml` **V** |

## 2. The Windows screensaver contract

### 2.1 Arguments

| Command line | Meaning | Source |
|---|---|---|
| *(none)* | "Show the Settings dialog box." Windows' Configure verb here is `"%1"` with no argument | [S1]; `SCR/probe-host-2.txt` **V** |
| `/c` | "Show the Settings dialog box, modal to the foreground window." `/c:<hwnd>` (parent in the argument) also occurs | [S1] **V**; [S11] **L** |
| `/p <HWND>` | "Preview Screen Saver as child of window <HWND>". The HWND is "an unsigned decimal number". The preview "should cover the parent's entire client area" | [S1] **V** |
| `/s` | "Run the Screen Saver." Windows' Test verb here sends upper-case `/S` | [S1]; `SCR/probe-host-2.txt` **V** |
| `/a <HWND>` | Windows 95 password change only | [S1] **V** |

- **Parsing rules.** Parse case-insensitively. Accept `/c`, `/c:N`, `/p N` and `/p:N`, and treat anything unknown as settings. **I**
- **Dual use.** One binary is both app and screensaver. It decides its mode from its own extension: `.scr` follows this table, `.exe` opens the second-screen window. A bare `.scr` launch must stay "settings". **I**

### 2.2 Running (`/s`): windows, input, monitors

- **What the screen saver library does.** Microsoft's library "creates a full-screen window". `DefScreenSaverProc` hides the cursor, and ends the screensaver on a mouse button, key, mouse move, or `WM_ACTIVATE` with FALSE [S2]. To appear in Control Panel, a screensaver "must have the .scr file name extension". A long file name is shown as the screensaver's name [S2]. Ship it as `Azeroth Aquarium.scr`. **V** / **I**
- **WebView2 swallows input.** A WebView2 child window receives the mouse and keys, so the library's exit-on-input behaviour does not fire on our own window. Exit on events the page posts to the host, plus a system-wide idle check (`GetLastInputInfo`), with a few pixels of mouse jitter allowed. **I** (spike check)
- **When Windows won't start it.** Windows skips the screensaver if the active app swallows `SC_SCREENSAVE`. But "if password protection is enabled by policy, the screen saver is started regardless" [S2]. Whether WoW blocks the screensaver while focused is unknown. **V** / **I**
- **Multiple monitors.** The desktop is the virtual screen, the bounding box of all monitors. Its coordinates can be negative, and "all applications should be designed to work with negative coordinates" [S6]. This PC's DISPLAY1 starts at x = −2560 (§1). **V**
- **One window per monitor.** Use one window per monitor (`EnumDisplayMonitors`) rather than one spanning window. Each window then gets its own monitor's DPI under per-monitor-v2 [S7]. Put the tank on the monitor the user picks and a dim backdrop on the others. **I**

### 2.3 Preview (`/p`)

- **The child window.** Create a `WS_CHILD` window over the parent's client area [S1]. Exit when the parent window dies. **V** / **I**
- **The DPI trap.** On Windows 10 1703 and later, a cross-process `CreateWindow` whose parent has a different DPI awareness causes a **forced reset** of the caller's process DPI awareness [S7]. In `/p` mode, set the thread's DPI context to match the parent's before creating the child. **V** table / **I** fix
- **Keep the preview cheap.** WebView2 *can* go there: a controller is created against any `ParentWindow` HWND [S15], `webview_create` embeds into a given HWND [S18], and wry has `build_as_child` [S19]. But the preview is a thumbnail that relaunches whenever the dialog changes, so a static rendered image or a small GDI loop is cheaper. **V** APIs / **I** choice

### 2.4 Install and registration

- **System32.** "When compiling the list of available screen savers, the Control Panel searches the Windows Startup directory for files with the .scr extension" [S2] (**V**). On this PC the in-box ones live in `System32` (§1, **V**). Copying there needs admin (**I**). A `.scr` there also cannot create WebView2's default data folder, which sits next to the exe: "If the host app is running from a location that the user doesn't have Write access to, WebView2 isn't able to create the UDF" [S12] (**V**).
- **Per user, no admin.** Install to `%LOCALAPPDATA%\Programs\AzerothAquarium\`, the same convention WeakAuras Companion uses (§1). Then register through the shell's Install verb (`desk.cpl,InstallScreenSaver`, §2.1), or by setting `HKCU\Control Panel\Desktop\SCRNSAVE.EXE`, which exists here and is empty. **V** (verb, value) / **I** (that this makes it current; spike check)
- **Where users configure it.** On Windows 11: Settings > Personalization > Lock screen > Screen saver, which also holds "On resume, display logon screen" [S10]. **V**
- **The Insaniquarium model.** The game had its own Enable Screensaver box, Tank > Screensaver…, and told users to turn the screensaver off in Windows' dialog (`IQ/popcap_readme_2011.txt:391-393,424-440`) [S48]. The companion's settings can register and unregister the same way. **V** / **I**

### 2.5 Power, lock and the secure desktop

- **Display power.** Windows does not detect "disk or CPU activity and video display" as activity. `SetThreadExecutionState` "does not stop the screen saver from executing", and `ES_DISPLAY_REQUIRED` keeps the display on [S5]. Insaniquarium's "Allow Monitor Powersave Mode" was off by default, which implies it held the display on (`IQ/popcap_readme_2011.txt:397-404`). Our defaults: respect the power plan, and offer "keep display on" (`ES_DISPLAY_REQUIRED|ES_CONTINUOUS`) as opt-in. Never block sleep, and close the watch interval on suspend. **V** / **I**
- **This PC.** The display never turns off, and the GPU is hybrid (§1). Cap the frame rate and dim periodically, as Insaniquarium's "Periodically Darken Screen" did (`IQ/...:416-417`). Pause on battery. **I**
- **Security context.** A logged-on user's screensaver "runs in the security context of the interactive user" [S2], so the AddOns ACL in §1 applies. **V**
- **Secure (lock-on-resume) screensavers.**
  - "Whenever a secure screen saver activates, the system automatically switches to the ScreenSaver desktop" [S3]. "Nowadays, Windows also runs the secure screen saver in a job object … when the user unlocks the workstation, all processes in the job are forcibly terminated" [S4].
  - A WebView2 data folder "may only be shared among host apps that are in the same logon session (more specifically, only one HDESKTOP)" [S12].
  - So the screensaver uses its own data folder, separate from the second-screen window's. It appends and flushes the ledger at every bell, not at exit, and shows nothing interactive [S4].
  - **V** docs / **I** design. Spike check: secure mode on.
- **The ledger crosses into WoW through an addon folder.** The companion writes `AzerothAquarium_Watch/Ledger.lua`, never SavedVariables (`companion-data-channel.md:29-30`). The ledger "carries time only", and the addon clamps it (`night-watch.md:41-43`). Detect "WoW is running" from the process list by image name, never by opening the process. **V** (sibling docs) / **I**

## 3. The second-screen window

- **Freshness.** The window shows the last saved tank. Its sources are the export line and the reader rules in `companion-data-channel.md:27,209`, and it never executes the SavedVariables file. It animates with the same pure modules (§4) and refreshes about 1.5 s after each save. The companion never types `/reload` for the player, because that is automation (`companion-data-channel.md:10`). For live play, the tank belongs in the client, spread across the span (`in-game-second-screen.md:8`). **V/L** (sibling docs) / **I**
- **Window styles** [S8] [S9]:
  - Borderless `WS_POPUP` sized to the chosen monitor's rectangle.
  - Optional `WS_EX_TOPMOST`: "placed above all non-topmost windows … even when the window is deactivated".
  - `WS_EX_TOOLWINDOW`: the window "does not appear in the taskbar or in the dialog that appears when the user presses ALT+TAB". Use a tray icon instead.
  - `WS_EX_NOACTIVATE`: the window "does not become the foreground window when the user clicks it".
  - Click-through: "if the layered window has the WS_EX_TRANSPARENT extended window style … the mouse events will be passed to other windows underneath".

  **V**
- **Why NOACTIVATE matters.** If the companion takes focus, WoW drops from `maxFPS` to `maxFPSBk` (120 → 30; `in-game-second-screen.md:70,185`). With NOACTIVATE a click on a fish does not background WoW. Whether the WebView2 child honours that needs a spike check. **V** (CVars) / **I**
- **Choosing the monitor.** List monitors and remember the device name and rectangle. Fall back to the primary monitor. Re-place the window on display changes. **I**
- **DPI.** Declare per-monitor-v2 in the manifest. Unaware apps are "bitmap stretched" and see virtualized coordinates, while per-monitor-v2 sees "the raw pixels of each display" [S7]. This PC mixes 100 % and 150 % (§1). **V**
- **Low CPU when idle.**
  - Cap the page at 20–30 fps.
  - Set `IsVisible = false` when minimized. Microsoft: "There are CPU and memory benefits when the page is hidden… Chromium… throttles activities on the page like animations" [S15].
  - Stop drawing while the monitor sleeps, and prefer the integrated GPU.
  - Measure the cost: other apps' WebView2 instances average about 84 MB here (§1).

  **V** (doc, probe) / **I**

## 4. Running the pure Lua outside WoW

### 4.1 What the pure code assumes

- **Load convention.** Every module begins `local _, ns = ...` (`AzerothAquarium/Core/Init.lua:2`, `Core/Wire.lua:3`). The stub loader passes `(addonName, ns)` to each chunk after `setfenv` (`tests/stubs/wow_env.lua:363-365`). The other `setfenv` sites (`tests/test_client_fixtures.lua:9`, `tools/capture-report.lua:23,33`) load SavedVariables captures as data. No pure module can call `setfenv` or `getfenv`, because luacheck's PURE list omits them (`.luacheckrc:21-23`). A 5.2+ host uses `load(src, name, "t", env)`. **V**
- **Library assumptions.**
  - `Rolls` captures the global `unpack` (`Sim/Rolls.lua:45-46`) and calls it at `:152` and `:165`.
  - `Wire` captures `math.frexp` and `math.ldexp` (`Core/Wire.lua:10`, used at `:46`).
  - Determinism rests on IEEE doubles: "Integers stay below 2^53 and only + - * / and math.floor act on them" (`Sim/Rolls.lua:30-37`). `Motion.newRng` is a Park–Miller LCG (`Sim/Motion.lua:102-108`).
  - `Genetics.hash` sorts its keys before hashing (`Sim/Genetics.lua:1076-1081`), so it does not depend on `pairs` order.

  **V**
- **Do not execute SavedVariables.** The companion's Lua runs only our shipped modules. A SavedVariables file "is code", so never run it (`companion-data-channel.md:209`). **V/I**

### 4.2 Results

The test loaded all 16 pure files (Core, Sim, Data) in TOC order, *unchanged*, in an environment holding only the luacheck PURE globals. It then ran the repo's published and reference vectors:
- MurmurHash3 verification `0xB0F57EE3`
- 10 `seedFrom` vectors
- 9 exact MRG32k3a draws and 5 of L'Ecuyer's published draws
- 16 Wire round trips (bytes compared)
- `Motion.newRng(42)` and a `Genetics.hash`
- `Classify.validateCatalog` on the real catalog, and a 900-step `Tank` run with six catalog fish, positions compared to 17 digits

Each JS-hosted VM ran under Node 26 with npm `--ignore-scripts`, one package per directory (`SCR/scripts/`, outputs `SCR/out/`). All 16 files loaded in every row below. **V**

| VM (version) | `_VERSION` | Murmur3 | seedFrom | MRG32k3a + L'Ecuyer | Wire | Motion, Genetics, Tank run | `("%d"):format(2^31)` | `pairs` order vs PUC 5.1 |
|---|---|---|---|---|---|---|---|---|
| PUC 5.1.5, native Linux x64 (`tools/lua51`) | 5.1 | pass | 10/10 | 9/9, 5/5 | 16/16 | reference | 2147483648 | reference |
| `lua-wasm-bindings` 0.5.3 (PUC 5.1.5 → wasm) | 5.1 | pass | 10/10 | 9/9, 5/5 | 16/16 | identical | −2147483648 | identical |
| `wasmoon-lua5.1` 1.18.13 | 5.1 | pass | 10/10 | 9/9, 5/5 | 16/16 | identical | 2147483647 | identical |
| PUC 5.2.4 → wasm | 5.2 | pass | 10/10 | 9/9, 5/5 | 16/16 | identical | error | differs; changes between runs |
| PUC 5.3.6 / 5.4.7 / 5.5.0 → wasm | 5.3–5.5 | pass | **0/10** (`unpack` nil) | 9/9, 5/5 | 16/16 | identical | 2147483648 | differs; changes between runs |
| `wasmoon` 1.16.0 | 5.4 | pass | **0/10** | 9/9, 5/5 | **error** (`frexp` nil) | identical | 2147483648 | differs; changes between runs |
| `fengari` 0.1.5 | 5.3 | **fail (0)** | **0/10** | **0/9, 0/5** | **error** | **differ silently** | error | differs |

- **The test fed sources in small pieces.** Every VM got its sources in pieces of at most 3,000 characters, concatenated inside Lua. The reason: `lua-wasm-bindings`' Emscripten glue copies each string argument onto the stack (`stackAlloc` in `ccall`, read in `dl/`). Whether large files load in one call was not tested. **I**
- **Builds and provenance.**
  - `lua-wasm-bindings` downloads the PUC tarballs from lua.org and builds each with `make generic` and `emcc -O3` (its `scripts/download.sh` and `build.sh`) [S39]. Its API passes strings only. It declares MIT in `package.json`, but neither its repo nor its tarball ships a LICENSE file.
  - `wasmoon-lua5.1` vendors `LUA_RELEASE "Lua 5.1.5"` (`lua/src/lua.h:20`) and adds full JS interop. It is MIT, was updated 2026-11-23, and has 8 stars [S38].

  **V**
- **Fengari.** Its README says "floats are doubles, but integers are 32 bits" [S36]. The test shows the effect: `2147483647+1` gives −2147483648 and `65536*65536` gives 0. Reject it. **V**
- **Lua 5.3 and later.** An env shim (`unpack = table.unpack`) would fix `seedFrom` (**I**). But 5.3+ also prints `10/2` as `5.0`, errors on `("%d"):format(3.5)`, and iterates `pairs` in a different order (**V**, table). That is no longer "unchanged".
- **`%d` above 2^31.** It differs between builds: −2147483648, saturated, or correct. `SelfTest.lua:20-21` already assumes the client's `%d` uses a 32-bit C `long`, so shared code must keep `%d` below 2^31. **V** / **I**

### 4.3 What each named embedding means for us

| Option | Dialect | Verdict | Source |
|---|---|---|---|
| PUC 5.1.5 in WASM, in the page | 5.1 exact | **Use.** Our test passes; sources were fed in pieces (§4.2). One build serves the window and the screensaver, and also runs in a plain browser or under Node in WSL | §4.2 **V** / **I** |
| mlua (Rust) `lua51` + `vendored` | builds PUC from source via `lua-src` | Exact if the Lua runs in a Rust host (**I**). MIT | [S33] **V** |
| PUC 5.1.5 C, linked into a C/C++ host | 5.1 exact | Same sources as `tools/lua51` | **I** |
| MoonSharp (C#) | "99% compatible with Lua 5.2" | No `setfenv` (5.2). BSD-3. Last release v2.0.0.0, 2016-10-14. Not testable here (no .NET) | [S34] **V** / **I** |
| NLua (C#) | Lua 5.4 through KeraLua (`lua54.dll`) | Behaves as the 5.4 row: `seedFrom` fails without a shim | [S35] **V** / **I** |
| wasmoon | 5.4, no `frexp`/`ldexp` | Reject | §4.2 **V** |
| Fengari | 5.3 with 32-bit integers | Reject | [S36], §4.2 **V** |

## 5. Candidate stacks

"Here" means WSL with no sudo and no download over 200 MB. Nothing in this table was built.

| Stack | `/p` into a foreign HWND | One self-contained file | Exact 5.1 | Reuses a web/WebGL renderer | Build here | CI `windows-2025` | Footprint |
|---|---|---|---|---|---|---|---|
| **C++ host + `webview/webview` + page** | `webview_create(debug, hwnd)` embeds into the given window [S18] **V** | Yes: a built-in WebView2 loader, so `WebView2Loader.dll` is optional [S18] **V** | Page WASM **V** | Yes **I** | llvm-mingw 84 MB [S25] **V**; the README names LLVM MinGW and gives Linux cross-build files [S18] **V**; cmake absent **V** | LLVM 20, VS 2022 [S45] **V** | Host under 1 MB; WebView2 about 84 MB **I** |
| **Rust host (`windows` + `wry`) + page** | `build_as_child`: "a child window of the parent window" [S19] **V** | Yes **I** | WASM, or mlua `lua51` [S33] **V** | Yes **I** | rustc 85 + cargo 11 + std 29 MB, plus llvm-mingw [S24][S25] **V**. gnullvm needs "an LLVM-based C toolchain" [S23] **V**; wry on gnullvm unproven **I** | Rust 1.100 [S45] **V** | A few MB, plus WebView2 **I** |
| **C# 5, .NET Framework 4.8.x WinForms + WebView2** | The controller takes a `ParentWindow` HWND [S15] **V** | No: ships the WebView2 Core and WinForms DLLs plus `WebView2Loader.dll` [S13] **V** | Page WASM **V** | Yes **I** | Via interop with the in-box `csc` (C# 5) [§1] and the 9.8 MB WebView2 nupkg [S49] **V**; the tutorial targets ".NET Framework 4.7.2 or later" [S17] **V** | Yes **V** | CLR plus WebView2 **I** |
| **C# on .NET 10** | As above | Self-contained is large **I** | Page WASM | Yes | SDK 243 MB, over the cap [S26] **V**. Built on Linux it "will always launch a console window" and has no icon [S27] **V**. Native AOT: "does not support cross-OS compilation" [S28] **V** | Yes [S45] **V** | The owner has no .NET 10 runtime (60 MB installer) [S26] **V** |
| **Electron** | No API to parent into a foreign HWND **I** | No: a folder; 158.5 MB zip [S31] **V**; WeakAuras Companion is 335 MB (§1) **V** | Page WASM | Yes | `@electron/packager` lists Linux hosts and Windows targets [S30] **V** | Yes | Heaviest **I** |
| **Tauri v2** | Same as wry **I** | Bundler output **I** | Page WASM | Yes | "possible with caveats": NSIS and LLVM/lld through the package manager (sudo) [S20]; cargo-xwin needs clang [S21] **V** | Yes **V** | As Rust **I** |
| **Godot 4.7.2** | No known path **I** | Export templates are 1.28 GB, over the cap [S32] **V** | Third-party Lua only **I** | No | No | Yes | Engine-sized **I** |
| **Native renderer (Direct2D/GDI) + PUC C** | Trivial **I** | Yes **I** | Exact **I** | **No**: loses wow.export's MIT WebGL M2 renderer (`companion-assets.md:16,202`) **V/I** | llvm-mingw **V** | Yes | Smallest **I** |

- **Zig, two routes.** `cargo-zigbuild` is out for a Rust host: "Currently only Linux and macOS targets are supported" [S22] (**V**). Using `zig cc` (a 57 MB tarball, `SCR/sizes.txt`) as the C/C++ cross-compiler for a C++ host was not researched (**I**).
- **Every row is a WebView2 row except two.** Electron and Godot do not use it. All the others depend on the Evergreen Runtime, which "will be included as part of the Windows 11 operating system" and is on "the vast majority of Windows 10 devices" [S13]. A Fixed Version runtime instead adds "over 250 MB" [S13]. **V**

## 6. Signing, SmartScreen and distribution

- **The release flow today.** `release.yml` runs one Ubuntu job, and the BigWigs packager creates the GitHub Release (`.github/workflows/release.yml:17-45`). Add a `companion` job on `windows-2025` that runs after it, builds, optionally signs, and `gh release upload`s `AzerothAquarium-Companion-<tag>-win-x64.zip` to the same tag. **V** / **I**
- **Keep it out of the addon zip.** Add the companion's source folder to `.pkgmeta` `ignore:` (`.pkgmeta:8-17`), or the packager copies it into the addon zip. **V** / **I**
- **Release limits.** Each file must be "under 2 GiB", with up to 1,000 assets per release [S44]. **V**
- **CurseForge cannot carry it.** Its checks include "Verifying the absence of executable/runnable files (e.g., .exe/.sh/.bat)" [S46], and "External download links for files are not allowed" [S47]. The companion stays GitHub-only, and the decided CurseForge pipeline (`docs/design/brief.md:50-60`) stays addon-only. **V** / **I**
- **Download format.** Chromium rates `scr` like `exe` on Windows (`ALLOW_ON_USER_GESTURE`, `DISALLOW_AUTO_OPEN`, `FULL_PING`) [S43]. So ship a zip, and have the app register its own `.scr`. **V** / **I**
- **What an unsigned build gets.** No signature means "Windows protected your PC", and the user must choose "Run anyway". "Unsigned files must build reputation anew with every update" [S41]. **V**
- **Smart App Control.** It "will block execution of unsigned files unless the file has a positive reputation" and applies "to all executable files, not just those downloaded from the Internet" [S41]. Off and On are one-way settings [S42]. The owner's is Off (§1), but release users may differ. **V**
- **Signing options** [S40]:
  - Azure Artifact Signing (formerly Trusted Signing): about $9.99 a month, with "Individuals: USA and Canada only". Reputation still builds over time.
  - OV certificate: $150–300 a year, with private keys on an HSM since June 2023.
  - EV: instant bypass "was removed in 2024".
  - SignPath Foundation: free for qualifying open-source projects.
  - Store MSIX: free and warning-free. Whether a packaged app can register a screensaver was not researched (**I**).

  **V**
- **Updates.** WeakAuras Companion updates from GitHub Releases (§1). A plain "check the latest release" call is enough for us. **V** / **I**

## 7. Recommendation

### 7.1 The stack (INFERRED; nothing built)

```
 AzerothAquarium.exe  (second screen, tray)      Azeroth Aquarium.scr  (same binary; /s /p /c)
        │  thin C++ host: args, per-monitor windows, DPI, input-exit, power, file watch, ledger
        ▼
 WebView2 page (own user data folder per mode, under %LOCALAPPDATA%\AzerothAquarium\WebView2\)
   ├─ renderer: Canvas 2D first, WebGL later (companion-assets §10 art routes)
   ├─ PUC Lua 5.1.5 → WASM running all 16 Core/Sim/Data files UNCHANGED (vectors + Tank run match, §4.2)
   └─ data in: AzerothAquariumExport line; data out: Ledger.lua rows (companion-data-channel §8)
```

1. **The page carries nearly all the code.**
   - It is a TypeScript or JS renderer plus the addon's pure modules, copied at build time from `AzerothAquarium/` so they never fork.
   - It runs PUC Lua 5.1.5 compiled to WASM. Use `wasmoon-lua5.1` for the spike, because it has full interop. For releases, use `lua-wasm-bindings` or our own emscripten build of the lua.org tarball, pinned by the SHA already in `tools/setup-lua.sh:8`.
   - It runs in a normal browser, so it develops and tests in WSL under Node 26, as §4.2 did.
2. **The host.** C++ with `webview/webview` (MIT), chosen because it gives a single exe, a documented embed into any HWND, and a documented MinGW cross-build [S18]. It sets `WEBVIEW2_USER_DATA_FOLDER` [S16] to a separate folder for each mode (§2.5), declares per-monitor-v2 DPI, and follows the §2–§3 contract.
3. **Rust (`windows` + `wry`) is the alternative** if the owner prefers a memory-safe host. Build it on CI until wry is proven on gnullvm. **C# 5 on the in-box .NET Framework** is the zero-toolchain fallback for a prototype on the Windows side.

### 7.2 Building from this machine

- **Today, with no downloads.** The page and the Lua core (the §4.2 harness ran in WSL in under 0.3 s per WASM VM), and the addon's export line (headless Lua 5.1). **V**
- **With user-local downloads, no sudo.** The C++ host builds in WSL with llvm-mingw (84 MB [S25]), the WebView2 SDK headers from the 9.8 MB nupkg [S49], and the `webview/webview` source [S18]. cmake is absent, so use a plain compiler command or a user-local cmake (not checked). Releases build on the `windows-2025` runner, which has the full MSVC and LLVM toolchains [S45]. **V** sizes and image / **I** fit
- **Signing happens only in CI,** with the secret stored there and never on this box [S40]. **V** / **I**

### 7.3 First spike: the smallest test that proves it (on the owner's PC; evidence tier `client-verified` by his report)

1. Build the host and a page that runs the §4.2 harness in `wasmoon-lua5.1` and swims ten sprites. Copy the exe as `Azeroth Aquarium.scr` into `%LOCALAPPDATA%\Programs\AzerothAquarium\` and right-click Install.
2. In the Screen Saver dialog, check the `/p` preview on DISPLAY5 (100 %) and on DISPLAY1 (150 %).
3. Check that `/s` covers both monitors, including negative x, and exits on mouse and key.
4. Turn on "On resume, display logon screen". Check that it still renders on the ScreenSaver desktop and that ledger rows survive the job kill at unlock.
5. Run the second-screen mode on DISPLAY1 with NOACTIVATE while WoW is focused. Check that WoW keeps foreground fps and that the window refreshes after a `/reload`.
6. Check whether WoW, running or focused, prevents the screensaver from starting.
7. Record CPU, GPU (iGPU or dGPU) and memory after 10 minutes, in both modes.
8. Download an unsigned prerelease zip from GitHub and note the SmartScreen prompt.

## 8. Open questions for the owner

1. **Monitors.** WoW's `GxFullscreenResolution` is 2560×1440, which matches DISPLAY1. But with no `GxMonitor` line, WoW would default to the 1920×1080 primary (§1). Which monitor runs WoW, and which should get the tank?
2. **Freshness.** Is "as of the last save, animated" enough for the external window? If the second screen must be live, the in-game span is the route.
3. **Signing.** Artifact Signing (if he is a US or Canadian individual), SignPath (free; needs an application), or unsigned with "Run anyway" instructions?
4. **Display power.** Respect the power plan (recommended), or keep the display on as Insaniquarium did by default?

## Sources

All web sources were read on 2026-12-01; **V** unless marked.

- [S1] Microsoft, "Command-line arguments for Screen Savers" (KB 182383, archived), https://learn.microsoft.com/en-us/previous-versions/troubleshoot/windows/win32/screen-saver-command-line
- [S2] Microsoft, "Handling Screen Savers", https://learn.microsoft.com/en-us/windows/win32/lwef/screen-saver-library
- [S3] Microsoft, "Desktops", https://learn.microsoft.com/en-us/windows/win32/winstation/desktops
- [S4] R. Chen, "We know it's insecure, but we want to do it anyway" (2006-08-25), https://devblogs.microsoft.com/oldnewthing/20060825-17/?p=29963
- [S5] Microsoft, "SetThreadExecutionState", https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-setthreadexecutionstate
- [S6] Microsoft, "The Virtual Screen", https://learn.microsoft.com/en-us/windows/win32/gdi/the-virtual-screen
- [S7] Microsoft, "High DPI Desktop Application Development on Windows" (2026-09-10), https://learn.microsoft.com/en-us/windows/win32/hidpi/high-dpi-desktop-application-development-on-windows
- [S8] Microsoft, "Extended Window Styles", https://learn.microsoft.com/en-us/windows/win32/winmsg/extended-window-styles
- [S9] Microsoft, "Window Features" (Layered Windows; Z-Order), https://learn.microsoft.com/en-us/windows/win32/winmsg/window-features
- [S10] Microsoft Support, "Change your screen saver settings", https://support.microsoft.com/windows/change-your-screen-saver-settings-a9dc2a0c-dc8e-9161-d270-aaccc252082a
- [S11] **L** ReactOS desk.cpl `screensaver.c` (comment on `/c:<hwnd>`; seen in search results, not opened), https://doxygen.reactos.org/d5/daa/dll_2cpl_2desk_2screensaver_8c_source.html
- [S12] Microsoft, "Manage user data folders" (2026-06-26), https://learn.microsoft.com/en-us/microsoft-edge/webview2/concepts/user-data-folder
- [S13] Microsoft, "Distribute your app and the WebView2 Runtime", https://learn.microsoft.com/en-us/microsoft-edge/webview2/concepts/distribution
- [S14] Microsoft, "Process model for WebView2 apps", https://learn.microsoft.com/en-us/microsoft-edge/webview2/concepts/process-model
- [S15] Microsoft, "CoreWebView2Controller.IsVisible", https://learn.microsoft.com/en-us/dotnet/api/microsoft.web.webview2.core.corewebview2controller.isvisible
- [S16] Microsoft, WebView2 Win32 globals (`CreateCoreWebView2EnvironmentWithOptions`, environment variables), https://learn.microsoft.com/en-us/microsoft-edge/webview2/reference/win32/webview2-idl
- [S17] Microsoft, "Get started with WebView2 in WinForms apps", https://learn.microsoft.com/en-us/microsoft-edge/webview2/get-started/winforms
- [S18] webview/webview (MIT): `core/include/webview/api.h` (`webview_create`) and README (MinGW-w64, built-in loader, cross-compiling), https://github.com/webview/webview
- [S19] wry 0.58.2, `WebViewBuilder::build_as_child`, https://docs.rs/wry/latest/wry/struct.WebViewBuilder.html
- [S20] Tauri v2, "Windows Installer: Cross-compiling", https://v2.tauri.app/distribute/windows-installer/
- [S21] cargo-xwin README, https://github.com/rust-cross/cargo-xwin
- [S22] cargo-zigbuild README (Caveats), https://github.com/rust-cross/cargo-zigbuild
- [S23] The rustc book, "*-windows-gnullvm", https://doc.rust-lang.org/nightly/rustc/platform-support/windows-gnullvm.html
- [S24] Rust stable channel manifest (1.100.1, 2026-11-25) plus HEAD sizes, https://static.rust-lang.org/dist/channel-rust-stable.toml (`SCR/sizes.txt`)
- [S25] llvm-mingw release 20261117 (ucrt Ubuntu x86_64 tarball, 84,103,316 bytes), https://github.com/mstorsjo/llvm-mingw/releases (`SCR/sizes.txt`)
- [S26] .NET release metadata (support phases, EOL dates, SDK 10.0.404 at 243,138,887 bytes, desktop runtime 10.0.15 at 60,066,584 bytes), https://builds.dotnet.microsoft.com/dotnet/release-metadata/releases-index.json (`SCR/sizes.txt`)
- [S27] Microsoft, MSBuild properties: `EnableWindowsTargeting`, https://learn.microsoft.com/en-us/dotnet/core/project-sdk/msbuild-props
- [S28] Microsoft, "Native AOT: Cross-compilation", https://learn.microsoft.com/en-us/dotnet/core/deploying/native-aot/cross-compile
- [S29] Microsoft Lifecycle, ".NET Framework" (Component Lifecycle Policy), https://learn.microsoft.com/en-us/lifecycle/products/microsoft-net-framework
- [S30] @electron/packager README, https://github.com/electron/packager
- [S31] Electron v45.5.0 release assets (`electron-v45.5.0-win32-x64.zip` 158,528,093 bytes), https://github.com/electron/electron/releases/tag/v45.5.0
- [S32] Godot 4.7.2-stable release assets (export templates 1,281,349,702 bytes), https://github.com/godotengine/godot/releases/tag/4.7.2-stable
- [S33] mlua README (features, `vendored`, MIT), https://github.com/mlua-rs/mlua
- [S34] MoonSharp README and releases (v2.0.0.0, 2016-10-14), https://github.com/moonsharp-devs/moonsharp
- [S35] NLua README (KeraLua, `lua54.dll`), https://github.com/NLua/NLua
- [S36] Fengari README, https://github.com/fengari-lua/fengari
- [S37] wasmoon 1.16.0 (npm, MIT), https://github.com/ceifa/wasmoon (`SCR/npm-meta/wasmoon.json`)
- [S38] wasmoon-lua5.1 1.18.13 (npm, MIT; `lua/src/lua.h:20`), https://github.com/JX3BOX/wasmoon-lua5.1 (`SCR/npm-meta/`, `SCR/repos.txt`)
- [S39] lua-wasm-bindings 0.5.3 (npm; `scripts/download.sh`, `scripts/build.sh`), https://github.com/TypeScriptToLua/lua-wasm-bindings
- [S40] Microsoft, "Code signing options for Windows app developers" (2026-10-29), https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/code-signing-options
- [S41] Microsoft, "SmartScreen reputation for Windows app developers" (2026-05-04), https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/smartscreen-reputation
- [S42] Microsoft, "Test App Signatures with Smart App Control", https://learn.microsoft.com/en-us/windows/apps/develop/smart-app-control/test-your-app-with-smart-app-control
- [S43] Chromium `download_file_types.asciipb` (version_id 70, entry "scr" at lines 2652-2660), https://github.com/chromium/chromium/blob/main/components/safe_browsing/content/resources/download_file_types/download_file_types.asciipb
- [S44] GitHub Docs, "About releases", https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases
- [S45] actions/runner-images, Windows Server 2025 image 20261124.341.2, https://github.com/actions/runner-images/blob/main/images/windows/Windows2025-Readme.md
- [S46] CurseForge Docs, "Moderation overview", https://docs.curseforge.com/docs/capabilities/moderation/overview
- [S47] CurseForge Support, "Moderation Policies" (Third Party Downloads), https://support.curseforge.com/en/support/solutions/articles/9000197279
- [S48] PopCap, *Insaniquarium Deluxe* readme v1.1 (Wayback 2011-07-22), http://web.archive.org/web/20110722115404/http://www.popcap.com:80/games/insaniquarium/pc/readme (local `IQ/popcap_readme_2011.txt:381-440`)
- [S49] NuGet, Microsoft.Web.WebView2 1.0.4370.26 (nupkg 9,829,410 bytes), https://www.nuget.org/packages/Microsoft.Web.WebView2/1.0.4370.26
- Local probes, all read-only, in `SCR/`: `probe-wsl.txt`, `probe-wsl-2.txt`, `probe-host.txt`, `probe-host-2.txt`, `probe-host-3.txt`, `probe-acl.txt`, `probe-wv2mem.txt`, `sizes.txt`, `repos.txt`; the harness and outputs are in `scripts/` and `out/`.
