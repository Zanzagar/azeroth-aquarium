# Desktop companion: second-screen tank and screensaver

Date: 2026-12-01, amended 2026-12-07 · Status: design draft under `owner-forks.md#decided-companion-order-2026-12-07`.
Amended 2026-12-07 by `owner-forks.md#decided-asap-companion-2026-12-07`: the build plan is asap-plan.md, and DC1 ships
now on Electron, chosen by spike.

The owner, verbatim: "will we be able to design a virtual tank mod so that 1) the tank can run on a second screen while
playing wow and 2) as a screensaver .exe or actual screensaver like there was for insaniquarium?" Then: "for option 1) it
would be a second screen actually affiliated with the game too. Please look into all of this".

**Short answer: yes to both, by two different routes.** Option 1, live, is the tank *inside* WoW on the second monitor.
Option 2 is a small Windows companion that is also a real `.scr` screensaver. Every mechanism, number and order below is
**DEFAULT (unconfirmed)** unless it cites an owner decision, as the build order does (§5, Order). This file adds no
decision anchors (`docs/design/README.md:7-9`).

## How to read this

- **Tags.** **V** VERIFIED: read at the cited line. A research file's own tag is carried over unchanged, and "re-read"
  marks a primary file I opened for this draft. **L** LEAD: an author's, wiki or forum claim. **I** INFERRED: my
  reasoning. In tables, a cited cell carries its source's tag, and an uncited cell is **I**. Nothing here has reached
  `client-verified` (`AGENTS.md:23-27`).
- **Aliases.** Aliases are local to this doc. Paths are relative to `/home/corey/projects/azeroth-aquarium/` unless
  absolute.

| Alias | Path |
|---|---|
| SS | `docs/research/in-game-second-screen.md` |
| CDC | `docs/research/companion-data-channel.md` |
| CA | `docs/research/companion-assets.md` |
| ST | `docs/research/screensaver-tech.md` |
| VT | `docs/research/insaniquarium-virtual-tank.md` |
| GDD | `docs/design/gdd.md` (line numbers at commit f53d9cc) |
| IJ, NW, TS | `docs/design/idle/judge.md`, `docs/design/idle/night-watch.md`, `docs/design/idle/tank-sitting.md` |
| IDLE | `docs/design/idle-progression.md` (DEFAULT; line numbers at commit f53d9cc) |
| TW | `AzerothAquarium/UI/TankWindow.lua` (line numbers at commit f53d9cc) |
| OH/ | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/Offhand/` (All Rights Reserved: ideas only, SS:33) |
| PROBE | `/home/corey/.cache/azeroth-aquarium-scratch/screensaver-tech/probe-host-2.txt` |

- **Premise corrections.**
  1. The task text for this draft quotes `owner-forks.md#decided-away-2026-12-01` as "nothing runs offline". The owner
     has amended it. Watching the tank "may now contribute to progression", bounded, and favouring "discovery, care and
     the tank coming alive over raw currency" (`owner-forks.md#decided-screensaver-idle-2026-12-01`, re-read). Both
     sibling studies flag the same (ST:25; CDC:29). The task's two instructions still hold, for the amended reason: the
     companion is view-only first, then records watch time only (§5), and a Glimmer-earning screensaver is not offered
     (§6). The idle design that the amendment names now exists, and it lists what this file must provide
     (IDLE:248-269). §2.2 and the watch log (§5) answer it. **V**
  2. The owner's words are "actually affiliated with the game" (quoted above). I read them as live and interactive: the
     second screen shows what happens in the game as it happens. **I** No file the client writes is known to be live
     (CDC:7-8,11); the chat log's flush is unknown (CDC:12,122). So option 1 takes the in-game route (§3.1), and the
     external companion carries option 2. **V/I**

## 1. What you get, in plain words

### Option 1, the live second screen: the tank inside WoW, on your other monitor

- One WoW window stretches over both monitors. The 3D world stays on your main monitor, and the tank is an ordinary
  addon window on the other one: large and pinned (SS:7,43-52). **V/L**
- **Live.** A catch lands in the tank on the same event, because the tank runs in the same Lua as catch detection
  (SS:8; `AzerothAquarium/Main.lua:72`, re-read). **Interactive.** The pinned tank stays drawn and clickable mid-fight,
  on a paused sim (gdd.md §6.3): a feed or a sweep takes effect when combat ends. WoW keeps focus because it is one
  window (SS:15,169,185). **V** code, doc / **I**
- **The real art.** Blizzard's own creature models and icons, drawn in the client by ID, as the IP rule allows
  (`AGENTS.md:39-41`). **V**
- **Honest limits.**
  - WoW must run in "Windowed" (not "Windowed (Fullscreen)") with the aspect lock off. You drag it across both monitors
    at each launch, and the title bar shows (SS:10,79-81). Offhand's optional Companion app removes the title bar and
    sets exact geometry. It is a third-party exe, and its safety claims are its author's (OH/README.md:25,38, re-read;
    SS:108). **V/L**
  - **Your monitors do not line up.** The primary is 1920×1080 at (0,0). The other is 2560×1440 at (−2560,226). They
    scale at 100 % and 150 % (ST:42; PROBE:41-42,55-56, re-read). A rectangular window is fully visible on both only
    inside the shared band y = 226-1080, which is 854 px tall. Anything taller hangs off at least one of them, by up to
    226 px above the left one and 586 px below the right one. Aligning the top edges in Windows' display settings leaves
    360 px off the bottom of the 1080p monitor, so whatever sits there must stay in its top 1080 rows. **I** (arithmetic
    on **V**)
  - Mixed scaling may blur one side. Offhand has a "Check display clarity" step for this (OH/README.md:60). **L/I**
  - Blizzard's centred panels open on the seam. The HUD must move to the main monitor through Edit Mode, done by you or
    by Offhand, never by us (SS:13,136-138). The loading screen still spans (SS:87). **V/L**
  - It costs frame rate all session. While the tank is up, the render gate K34 applies in every pull, and nobody has
    measured that cost (SS:16,181-184; GDD:173). **I**
  - **Nothing here is client-verified.** One probe evening, the span probe (§5), decides it (SS:7,219-236). **V/I**

### Option 2, the screensaver: a small Windows companion

- With WoW closed, Windows' screensaver shows your tank exactly as your last logout left it. The fish swim and your
  owned backdrops rotate, as Insaniquarium's did (CDC:7,267; VT:275). It installs like any `.scr`, with the preview in
  Windows' dialog (ST:9,82-85). **V/I**
- The same program also runs as a borderless desktop window on any monitor (ST:7,16). **I**
- **Honest limits.**
  - **Not live.** The client writes the addon's SavedVariables only at logout, `/reload`, quit or disconnect, never on a
    timer. A fish you catch now reaches the companion after the next save (CDC:7-8,304-313). **V/L/I**
  - **Windows only** for the screensaver (the `.scr` contract: ST:7,195); the Electron viewer could also run on Linux
    later (DC2). **V/I**
  - **Our own art by default**, WoW-like in palette and style. Real WoW models need it to read your install, which
    stays off until you opt in (CA:7-8,21; `owner-forks.md#decided-companion-order-2026-12-07`). **V/I**
  - Unsigned builds show "Windows protected your PC" (ST:17,204). **V**
  - It changes nothing in your game until the time-only watch log, which comes with R10
    (`owner-forks.md#decided-companion-order-2026-12-07`; Fork 4). **V/I**

## 2. Architecture

### 2.1 The in-game second screen (addon only)

```
 one WoW window in Windowed mode, spread over both monitors (SS:43-52)
┌──────── main monitor ─────────┬──────── second monitor ───────────┐
│ WorldFrame, re-anchored here  │ UIParent continues                │
│ out of combat; HUD moved here │ ┌ tank, pinned, anchored to ─────┐│
│ in Edit Mode                  │ │ UIParent: chamber │ Codex pane ││
└───────────────────────────────┴─┴───────────────────┴────────────┴┘
```

- **CVars.** `gxMaximize 0` is Windowed, `ResizeConstraints 0` frees the aspect ratio, and
  `C_VideoOptions.SetGameWindowSize` sets `GxWindowedResolution`. No CVar places the window, and Forever has no
  `gxWindow` (SS:62-74). `maxFPSBk` (30) applies whenever another app has focus (SS:70,185). `uiScale` is secure and is
  never set in combat (SS:72). DEFAULT: you set these, or Offhand does; our code does not (SS:79). **V/I**
- **The viewport.** WorldFrame's anchor methods are protected but not forbidden, and Blizzard's own cinematic code
  re-anchors it (SS:93-101). **V/L/I**
  - Change it only out of combat, and queue changes for `PLAYER_REGEN_ENABLED`.
  - Re-apply it on `CINEMATIC_STOP` and `DISPLAY_SIZE_CHANGED`.
  - Restore it on `PLAYER_LOGOUT`, so no layout cache keeps a squashed world (SS:121-122,164-175).
  - Prefer Blizzard's `nil` anchor to UIParent (SS:114-118).
  - **Stand down** whenever Offhand is loaded or WorldFrame's anchors are not the default (SS:145).
- **Placement.** UIParent spans the window, so the tank can sit on either monitor (SS:54). The client cannot see monitor
  edges, so you confirm the side and seam, or Offhand measures the visible height (SS:130-132; OH/README.md:147). Anchor
  the tank to UIParent only (SS:102). Keep Offhand's "Remember a Window" rules: one UIParent anchor, strata LOW to
  FULLSCREEN_DIALOG, and at most 256 frames (SS:148-154). **V/I**
- **TankWindow changes** (SS:156-160; TW re-read). **V/I**
  - A pinned mode that stays open on Escape and closes from its own button: the exception to the Escape rule that you
    approved (ui-style.md §2, row 37; `owner-forks.md#decided-ui-style-amendments-2026-12-07`). Unpinned, the window
    still closes on Escape through `UISpecialFrames`, as today (ui-style.md §1, Rule 6; TW:145; GDD:697).
  - A size cap above 1600×1000 (TW:21,138; K403).
  - A second layout keyed to the canvas and anchored to the tank side's edge. Today's layout is an offset from
    UIParent's centre (TW:36-43,132), which is the seam when spanned.
  - No reliance on `OnHide` to release models (TW:197; GDD:652).
- **Combat.** The tank is unprotected, so showing, moving and clicking it all work in combat (SS:169). Pop-ups wait for
  combat to end (SS:193). A cinematic in combat resets the world to full width until combat ends, and the tank stays on
  top at MEDIUM strata (SS:167). Log `ADDON_ACTION_BLOCKED` and `ADDON_ACTION_FORBIDDEN` (SS:175). **V/L/I**
- **Cost.** K34's single 3D budget applies all session (SS:184; GDD:173). Re-bench at second-monitor size. What the
  tank does in combat and instances is Fork 2. **I**
- **CreateWindow, the long shot.** The 71139 API has `CreateWindow`, which makes a real OS window, but the wiki says
  public clients get nil. Typing `/etrace` tests it (P39). If Event Trace opens as its own window, CreateWindow becomes
  the preferred design: no span and no WorldFrame changes (SS:210-217,345). **V/L**

### 2.2 The companion: window and screensaver, one Windows program

```
 addon ──PLAYER_LOGOUT──► WTF/.../SavedVariables/AzerothAquarium.lua  (last line: AzerothAquariumExport)
                                │ polled every 2 s; read whole after 1.5 s of quiet; never executed
 AzerothAquarium.exe (Electron; "AzerothAquarium.scr" is a hard link to it): modes, windows, tray, poller
   └─ sandboxed page: Canvas 2D renderer + PUC Lua 5.1.5 (wasmoon-lua5.1, WASM) running Core/Sim/Data unchanged
 watch log only (with R10): companion ──► Interface/AddOns/AzerothAquarium_Watch/WatchLog.lua (time only) ──► addon, next login
```

- **Data out of WoW.** One versioned line, `AzerothAquariumExport = "!AAQ:1!<base64>!<adler32>"`, built inside `pcall`
  at `PLAYER_LOGOUT` by `Adapters/Export` with the pure `Core/Codec` (asap-plan.md §2.9, Appendix B), declared last in
  the TOC (CDC:245-246). It needs no `C_EncodingUtil`. **V** (asap-plan.md S2) / **I**
  - Payload (AAQ 1 as W1 writes it): `v`, `seq`, `savedAt`, `clockOffset`, `addon`, `tank.capacity`, and each resident's
    item, quality and swim style. Later rungs add fields without a bump: grade, weight and names (R1), the rested pool
    (R2), chambers and decor (R6).
  - No capture data, character names or chat. IDs only, never art (CDC:254).
  - The line has its own schema, separate from DB migrations (CDC:258).
- **Reading** (CDC:229-239). Poll the file's size and time every 2 s (K404), as Curator's app does every 4 s
  (curator-standalone-client.md §2), wait for 1.5 s of quiet (K402), read the whole file once with full sharing and
  close it, match the line, check the prefix, CRC and `seq`, and keep the last good snapshot. Never hold a handle, which
  could make WoW's own save fail. Never execute the file, and never write `WTF/` (CDC:209,225,300). **V** docs / **I**
- **Freshness.** With WoW closed it is exact. With WoW running it is labelled "as of 14:05" and refreshed about 2 s after
  each save. Between saves it only animates, and never shows a catch or total the addon has not saved
  (CDC:265-270,309). An in-game "Sync to desktop" button is optional: a secure `/reload` on your click, out of combat
  (CDC:260-263). The companion never sends keys to WoW (CDC:114). **I**
- **One rulebook.** The page runs our 16 pure files unchanged on PUC Lua 5.1.5 compiled to WASM. **V** (run) / **I**
  - Native PUC, `lua-wasm-bindings` and `wasmoon-lua5.1` matched every test vector and a 900-step tank run bit for bit.
    Lua 5.3+, wasmoon 5.4 and Fengari did not (ST:12,147-155).
  - The build copies the files from `AzerothAquarium/`, so they never fork (ST:231).
  - Shared code stays plain 5.1: `%d` below 2^31 (ST:165), and no `bit` unless the WASM build adds it (`STATE.md:34`).
  - This answers the idle design's open question: the stack can embed Lua 5.1 (IDLE:268).
- **Rendering.** Canvas 2D first, WebGL later (ST:225). It is art-agnostic: one lookup maps the addon's IDs to the
  installed art set (CA:220). It caps at 20-30 fps (K401) and throttles when hidden (ST:113-119). **I**
- **Window mode (`.exe`)** (ST:16,102-112). A borderless `WS_POPUP` on the chosen monitor, optionally topmost.
  `WS_EX_TOOLWINDOW` and a tray icon keep it out of Alt+Tab. Electron's `focusable: false` (WS_EX_NOACTIVATE) stops a
  click from dropping WoW to 30 fps [L]. Click-through is optional. Per-monitor-v2 DPI handles your 100/150 % mix.
  **V** docs / **I**
- **Screensaver mode (`.scr`)**: the same binary, which picks its mode from its own extension (ST:64). Its name,
  `AzerothAquarium.scr`, has no space, because Windows 11 does not start a screensaver by itself once it has put the path in
  quotes (asap-plan.md §3.1). **V** docs / **I**
  - No argument or `/c` opens settings. `/p` exits at once in DC1, so the preview is blank; DC2 may add a small native
    launcher that draws a static preview (asap-plan.md S6). `/s` runs it (ST:55-60,76-78).
  - It opens one window per monitor and puts the tank on the chosen one (ST:72).
  - It exits on input through page events plus Electron's `powerMonitor.getSystemIdleTime()` (GetLastInputInfo) [L]
    (ST:69).
  - It installs per user to `%LOCALAPPDATA%\Programs\AzerothAquarium\` and registers through the shell's Install verb
    (ST:82-83).
  - With "On resume, display logon screen" on, Windows runs it on the ScreenSaver desktop in a job that is killed at
    unlock, so it gets its own Electron userData folder (ST:10,92-96).
  - DEFAULT: respect the power plan, with "keep display on" as an opt-in. Cap the fps, dim periodically and pause on
    battery (ST:89-90).

**Constants (K401-K403)**

| K | Constant | Value |
|---|---|---|
| K401 | Companion frame cap | 20-30 fps (ST:113-119) **V/I** |
| K402 | Export quiet wait | 1.5 s (CDC:229-239) **I** |
| K403 | Pinned-window size cap | above today's 1600×1000 (TW:21,138); the value is TBD from the span probe (P38) **V/I** |
| K404 | Companion poll interval | 2 s, size and modified time (Curator's app: 4 s, curator-standalone-client.md §2) **I** |

## 3. Options compared

### 3.1 Option 1: which second screen can be live?

| Route | Live | Clicks | Art | Cost and risk | Verdict |
|---|---|---|---|---|---|
| **A. In-game span, beside Offhand** | Yes (SS:8) | Yes, in combat (SS:169) | Blizzard's, in client (`AGENTS.md:40`) | Windowed, a drag, K34 all session; Offhand owns span, HUD, panels (SS:141-146) | **Recommended**, if the span probe passes |
| B. In-game span, our minimal viewport only | Yes | Yes | Blizzard's | We meet the seam problems Offhand spends 67 files on (SS:141) | Fallback without Offhand (SS:145) |
| C. `CreateWindow` OS window | Yes | Yes | Blizzard's | Probably nil in public clients (SS:216) | `/etrace` test; best if it works (SS:217) |
| D. External companion from SavedVariables | No: as of the last save (CDC:7) | Cosmetic | Ours (CA:21) | A loading screen per refresh (CDC:113) | Option 2's engine, not option 1 |
| E. D plus a pixel strip | Nearly: 0.25-1 s (CDC:143) | Cosmetic | Ours | Pixel bots' technique; a visible strip breaks Blizzlike (CDC:18,138,144-146) | Rejected |
| F. Chat-log hint | Flush unknown (CDC:122) | No | None | Logs all your chat; no tank state | Rejected: no tank state, and it reads all your chat; its flush is never probed (consolidation.md §4.2) |
| G. Second WoW client | No (SS:199-205) | No | None | A second account; save files clash | Rejected |

### 3.2 Option 2: the companion's stack

| Stack | Fit | Verdict |
|---|---|---|
| **C++ host on `webview/webview` (MIT) + WebView2 page + PUC 5.1 WASM** | One exe that embeds into the `/p` window; the MinGW cross-build is documented; llvm-mingw is 84 MB (ST:185) | Not chosen for DC1 (asap-plan.md §4); a small native launcher may serve DC2's `/p` preview |
| Rust (`windows` + `wry`) | `build_as_child`; unproven on gnullvm, so CI-built at first (ST:186,235) | Alternative |
| C# 5 on the in-box .NET Framework 4.8 | No toolchain download, but ships several DLLs (ST:187) | Prototype fallback |
| .NET 10 | SDK 243 MB, over the cap; you have no 10 runtime (ST:188) | No |
| **Electron + page + PUC 5.1 WASM** | Packages here with no wine, as a 158.6 MB zip; no foreign-window embed, so no `/p` preview in DC1; its page ran headless here (asap-plan.md S3, S9) | **Chosen** (asap-plan.md §4) |
| Tauri v2 / Godot | A sudo cross-build / 1.28 GB templates (ST:190-191) | No |
| Native Direct2D + C Lua | Smallest, but loses the only MIT M2 renderer, which is WebGL (ST:192; CA:16) | No, if 3D is likely |

- **Build and ship.** The Lua core runs and tests in WSL under Node (ST:7,145) **V**. The page's parts ran here in real
  Electron (asap-plan.md S9). The app packages on Linux with `@electron/packager` 20.3.1, which edits the exe in pure
  JS, so there is no wine and no Windows runner (asap-plan.md S3). Releases build in a companion job on ubuntu-latest
  and upload a zip to the addon's GitHub Release (ST:199,240). `.pkgmeta` keeps the companion out of the addon zip, and
  CurseForge cannot carry it, because it rejects executables (ST:200-202). **V/I**

## 4. Art and the rules

| | We may | We may not |
|---|---|---|
| Repo and releases | Use our own art in Blizzard's palette, including restyled CC0 bases (Kenney's fish pack, Quaternius's rigged fish) (`AGENTS.md:35-38`; CA:20,212-215) | Ship any Blizzard file, extracted or redrawn (`AGENTS.md:39-41`; CA:211) |
| In-game second screen | Show Blizzard models, icons and loading screens by fileID or path, inside the client (`AGENTS.md:40-41`) | Use Insaniquarium's names, art or look (`AGENTS.md:39-40`) |
| Companion code | Use MIT or Apache code with notices: CascLib, wow.export, TACTSharp, three.js (CA:14) | Copy GPL code (WoW Model Viewer, TACT.Net) or unlicensed code (CA:14,229) |
| Data sources | Read your own install, if you choose it (Fork 3) | Read game memory, download from Blizzard's CDN, or use Wowhead's hosted copies (CA:89,165,229) |

- **Three art routes, Art-1 to Art-3** (CA:7 calls them routes A-C). **V** quotes / **I** reading
  - **Art-1, our own art**, is clean everywhere.
  - **Art-2, Blizzard's API media**, is licensed, but it has no Forever namespace and no alpha. Its key cannot stay
    secret in a public download, and its terms conflict with Art-3 (CA:18,171-185).
  - **Art-3, reading your install at run time**, is what fan tools do. But the EULA bars "any unauthorized process or
    software that ... reads ... information ... stored by the Platform", and its carve-out is discretionary and
    unpublished (CA:8,52,59).
- **Recommended path** (CA:220-228). **I**
  - Every release ships complete with Art-1. Art-2 stays out of v1.
  - Art-3 runs only as a local module outside the public repo and releases, on your own PC, and stays off until you opt
    in and accept the risk (`owner-forks.md#decided-companion-order-2026-12-07`).
  - It reads only an allow-list of fileIDs that our data carries, so it needs no listfile, DB2 parser or CDN. It caches
    per client build and falls back per file to our art when a file is absent or encrypted (CA:88-90,126-128).
  - It starts in 2D: Forever's 2992×1684 loading screens as backdrops, and icons on labels only, because "icons do not
    swim". 3D follows, through wow.export's MIT M2 code (CA:17,226).
- **Disclaim Blizzard.** The companion states that it is "not affiliated with or endorsed by Blizzard Entertainment". The
  only tie it claims is to our addon (CA:19,189-192,228). **V/I**

## 5. Phased plan

The live path comes first because it needs only the addon. Each exit names its evidence tier (`AGENTS.md:23-27`).
Uncited phase items are my design, **I**.

**The span probe (in game; P38, P39).**
- Run SS §10's throwaway probe, or port it to `/aquarium screen` so the results land in the approved capture file
  (SS:219-236,355). Disable Offhand for it (SS:223), and restore your settings afterwards (SS:236).
- The steps: `/etrace`, Windowed with `ResizeConstraints 0`, the span, FPS A/B/C, `split`, tank clicks in combat, a
  window resize, then a reset and a relog.
- Questions for you (SS:357-361; ST:256): which monitor runs WoW? Is Offhand spanned today? It is installed and has
  saved data (SS:12). Are a title bar and a drag at each launch acceptable, or would you use Offhand's Companion app?
- *Exit (client-verified):* SS:343-353's table, filled from the capture. WorldFrame moves out of combat and is protected
  in combat. Tank clicks log `combat=true`. The world fills the window after a relog. FPS B against C shows whether the
  3D cost follows the window.

**The second screen (in game, after R1's tank window).**
- The pinned mode and layout of §2.1, standing down beside Offhand, and a minimal viewport toggle for players without a
  viewport addon (SS:142-146,156-160).
- The combat rules, plus a re-bench at second-monitor size (SS:184). 3D arrives with R4 (GDD:903-908).
- *Exit (client-verified):* while spanned, a fish you catch appears in the pinned tank with no reload. Clicks and drags
  work mid-combat with no `ADDON_ACTION_BLOCKED`. Escape leaves the pinned tank open, and its own button closes it
  (`owner-forks.md#decided-ui-style-amendments-2026-12-07`). The capture records the K34 mode. WorldFrame is restored
  after logout.

**The viewer (DC1 Spyglass: asap-plan.md §3).**
- The addon side comes first: the export line, the TOC change (`AzerothAquariumExport` declared last) and the export
  round-trip probe, P36 (CDC:245,318).
- The desktop side: the Electron shell, the page, PUC 5.1 in WASM, the reader, Canvas 2D with original art, the tray and
  the status panel.
- *Exit (stub-verified headless in WSL, then client-verified by the owner's report: ST:243):*
  - The WASM page reproduces the 900-step tank run (ST:143).
  - A torn or flipped-byte file is rejected, and the last snapshot is kept (CDC:214).
  - After a real logout, the window shows the in-game tank's residents within about 2 s (CDC:309).
  - A file-event trace of one `/reload` shows that the companion never blocked the save (CDC:320).
  - With WoW focused, a click on the window leaves WoW at foreground fps (ST:249).
  - The headless Electron smoke passes (asap-plan.md §3.8).

**The screensaver (DC1 Spyglass).**
- The `.scr` modes, the per-user install, several monitors and power (the preview, the secure desktop and backdrop
  rotation move to DC2). View-only.
- *Exit (client-verified by the owner's report; ST:245-252, steps 1-4 and 6-8):*
  - The preview is blank in DC1 (DC2 draws it).
  - `/s` covers negative x and exits on input.
  - It renders on the ScreenSaver desktop with lock-on-resume on.
  - Whether WoW stops it from starting is known.
  - 10-minute CPU, GPU and memory figures are recorded, and the unsigned-download prompt is noted.

**Desktop 3D.**
- Either Art-3's local module (backdrops and icons first, then M2 fish through wow.export's MIT loader, or baked glTF
  in three.js), if you opt in (Fork 3), or original 3D: restyled CC0 rigged fish, one mesh per body (CA:204,216,226).
- *Exit (client-verified by the owner's report):*
  - A full chamber swims in 3D at the fps cap, with CPU and GPU measured beside a running client.
  - Under Art-3, a missing or encrypted file falls back to our art, file by file (CA:225).
  - Neither the release zip nor the repo contains a Blizzard file.

**The watch log (P37; with R10, a Q4 default that `owner-forks.md#decided-asap-companion-2026-12-07` keeps; R10 now
lands once R6 has: asap-plan.md §1).**
- It ships with the idle design's screensaver door, with R10, never before that design's in-game door, which W1 (the
  Watch view) and W2 (its rewards) ship first (IDLE:56,392; R10: consolidation.md §4.4).
- It counts minutes only while the tank shows full-screen and `Wow.exe` is absent from the process list, and it records
  the chamber on view as `ch` (IDLE:250-253,277).
- The companion owns `Interface/AddOns/AzerothAquarium_Watch/` and writes `WatchLog.lua` rows
  `{seq, from, to, ch}` atomically, at most 64. They carry time only. It flushes as it goes and again at stop,
  because a secure screensaver is killed at unlock (IDLE:254-257; CDC:281-287; ST:95-97). Our release zip never
  contains that folder, or an update would overwrite the watch log (CDC:281). This PC lets ordinary users write under
  `AddOns/` (ST:47). If a write is refused, the companion says it is a viewer only (IDLE:224).
- The addon claims rows once, at an initial login, clamped to logged-out time. The export echoes the claimed `seq`, and
  the companion prunes (CDC:289-292; IDLE:258). That is R10's account schema bump, with a migration and a test
  (`AGENTS.md:34`). The echo rides idle's watch block (idle-progression.md §4.3), which makes the export line AAQ 2
  (consolidation.md §4.3).
- The screensaver may show finds as they happen through the shared `Sim/` code, marked "settles at your next login".
  The addon's claim wins (IDLE:261-263; IJ:111). The night scene (night light, behaviours, sky, the Reef's night glow
  and the watch-only visitors) needs our own drawings (IDLE:259-260).
- Without the watch log, the in-game Watch view carries idle play alone (NW:35).
- *Exit (client-verified; CDC:321; IDLE:395-398):*
  - After one restart, the stub addon loads.
  - With WoW closed, a screensaver session and then a login show its bells in the login line.
  - A `/reload` adds nothing, a re-copied watch log claims nothing twice, and a row outside (last logout, login] is
    dropped.

**Order (`owner-forks.md#decided-asap-companion-2026-12-07`, amending `#decided-companion-order-2026-12-07`).** W1 (Keep
watch, display-only) and DC1 (the viewer and the screensaver) now, before R1. The span probe on your next free evening;
the second screen right after R1, if the probe passes. W2 after R2. The watch log with R10, as Q4's default says; R10
now lands once R6 has (asap-plan.md §1). Desktop 3D after you opt in to Art-3, or with original 3D, in DC2 or later.
Q4's three attached defaults stand. The study of Curator's app feeds DC1's status panel and polling reader
(asap-plan.md §3).

## 6. How this fits your decisions

| Decision | What it means here |
|---|---|
| `owner-forks.md#decided-screensaver-idle-2026-12-01`, which amends `owner-forks.md#decided-away-2026-12-01` | The screensaver may feed bounded progress, under rules owned by the idle design. That design is DEFAULT: it pays 0 Glimmer, its watch log carries time only, and nothing is screensaver-only (IDLE:41,52,215; IJ:92-94). The companion carries the channel (the watch log), never the rules. **V** |
| The same decision | A second-screen tank while you play counts as played time, not a sitting (IDLE:151,360; IJ:60; TS:79). The second screen adds no idle reward. When you go AFK it pauses, or, if you chose Keep watch, it becomes the Watch view like any tank window: the view fills the whole WoW window, over both monitors, and Escape closes it (ui-style.md §2, row 36). When the watch ends, the tank goes back to its pinned place, where Escape leaves it open again (row 37; `owner-forks.md#decided-afk-choice-2026-12-07`; idle-progression.md §2.1, K301). **V/I** |
| The rest of `owner-forks.md#decided-away-2026-12-01` | Nothing starves or decays while you are logged out. The companion may estimate the rested pool but never credit it, and never shows production the addon has not saved (CDC:269,308; GDD:619). **V/I** |
| `owner-forks.md#decided-fish-look-2026-12-01`, `owner-forks.md#decided-look-fallback-2026-12-01` | In game: models plus icons, with the decided ladder under K34. In the companion icons do not swim, so it uses one original sprite or mesh per body (CA:17,216). **V/I** |
| `brief.md#decided-blizzlike-ui-2026-12-01`, `owner-forks.md#decided-ui-style-amendments-2026-12-07` | The pinned tank uses Blizzard's templates (SS:192), and ui-style.md §2, row 37 keeps it open on Escape (§2.1). The pixel strip would break this rule (CDC:144). The companion's own art follows ui-style.md's own-art rule: Blizzard's palette where the client has nothing (ui-style.md §1, Rule 3). **V/I** |
| `brief.md#decided-lean-progression-2026-12-01` | No desktop notifications, tray balloons, reminders or sync nags. Sync is a click, never a timer pop-up (CDC:263; TS:298; IDLE:264). **V/I** |
| `brief.md#decided-public-repo-2026-12-01`, `brief.md#decided-release-pipeline-2026-12-01` | The companion's source is MIT and lives in the public repo. Its zip ships on GitHub Releases only. The Art-3 module never enters the repo. **I** |
| `owner-forks.md#decided-tank-scope-2026-12-01` | One account-wide tank: the companion reads the account file, and asks which account if there are several (CDC:270). **V/I** |

- **View-only by default.** The viewer, the screensaver and desktop 3D write nothing into any WoW folder. Clicks in the
  companion are cosmetic (tap the glass, open a card) and never travel back. **I**
- **The Insaniquarium option is not offered.**
  - Insaniquarium's screensaver adds the shells it collects to your balance (VT:274). **V** A guide reports a hidden cap
    of about 5,000-9,000 shells a session, which interrupting the screensaver resets (VT:276; IJ:7). **L**
  - A "screensaver earns Glimmer" mode would be that printer. You named it as the failure to avoid, and your amendment
    favours discovery over raw currency (`owner-forks.md#decided-screensaver-idle-2026-12-01`). **V/I**
  - The idle judge cut the Glimmer share, and Night Watch lists screensaver Glimmer under "Not taken" (IJ:92-94;
    NW:320). The idle design pays 0 Glimmer; its fork 1 C, a small capped share, is now struck (IDLE:41,403-407;
    consolidation.md D50). **V**
  - So the Insaniquarium form (its hidden cap resets every session: VT:276) is not offered: a screensaver that earns
    Glimmer would break `owner-forks.md#decided-screensaver-idle-2026-12-01`'s bound. **L/I**

## 7. Risks

| Risk | Detail | Mitigation |
|---|---|---|
| **ToS: reading files** | The EULA bars software that "reads ... information generated or stored by the Platform" (CDC:170). **V** | Read only our own export line, the pattern long tolerated for WeakAuras Companion, Raider.IO and TSM. Curator's app has used it only since October 2026 (curator-standalone-client.md §5, §6). Stay free and open source (CDC:19,180-184,189). **V/I** |
| ToS: memory, input, automation | The EULA's "Cheating" and "Consent to Monitor" clauses (CDC:171-172). **V** | Never read memory or send keys, `/reload` included. Detect WoW by image name in the process list only (CDC:114,296-302; ST:97). **I** |
| ToS: pixel strip, Art-3 | The strip is the bots' technique (CDC:138,145). **L** Read literally, the EULA bars Art-3 (CA:8,59). **V** quotes / **I** reading | The strip is not built (§3.1, route E). Art-3 is opt-in, on your PC only (Fork 3). **I** |
| **ToS: the watch log** | The companion writes a data file the client loads (`AzerothAquarium_Watch`); the EULA bars software that "changes and/or facilitates … functionality" (CDC:171) **V** | The WeakAuras Companion pattern (CDC:152-154,281); time rows only; you accepted it, with R10 (`owner-forks.md#decided-companion-order-2026-12-07`) **V/I** |
| **IP** | `AGENTS.md:39-41`. **V** | No Blizzard files, original art, the disclaimer, and no GPL or unlicensed code (CA:220,228-229). **I** |
| **Platform** | The companion is Windows-only (ST:7,195). **V** A macOS screensaver was not researched. | The in-game second screen and the Watch view work wherever the addon runs, and nothing is screensaver-only (NW:31; IDLE:47,215). The page also runs in a browser (ST:233). **I** |
| Your save data | A reader that holds the file open could make WoW's save fail (CDC:225). **I** | Read and close with share-delete, which is Node's default (CDC:221-222,232). **V** |
| Offhand drift | All Rights Reserved and still changing: updated 2026-12-01 (SS:33,108). **V/L** | Coexist, never depend: stand down, and keep its window rules (SS:145,148-154). **I** |
| **Maintenance** | A second product: the C++ host, the WASM build, Windows CI and signing. SmartScreen reputation resets at every version (ST:204). The export schema, the watch log stub's TOC number on client patches (CDC:286), and Art-3 breakage at each patch (CA:206) all need upkeep. **V/I** | Keep the host thin and the logic in shared Lua. Version the export apart from the DB. Re-test at each client build. **I** |
| Performance | In game, the tank costs frame rate all session (SS:184). The companion's WebView2 takes about 84 MB (ST:48), and on your hybrid-GPU laptop a screensaver could run all night (ST:11,41). **V/I** | The K34 ladder, fps caps and power-plan defaults. **I** |

## Forks: where each went

1. **Option 1's live path:** A, the in-game span beside Offhand, plus route C (`CreateWindow`, §3.1) first if P39 shows
   `/etrace` opens a window (consolidation.md §7.2).
2. **The pinned tank in combat and instances:** A: the tank stays drawn and steps down Focus 3D, then icons; clicks wait
   for the sim (consolidation.md §7.2).
3. **Art from your WoW install (Art-3, §4):** Art-3 stays off until you opt in and accept the risk on your PC, and it
   never enters public builds or the repo (kept with Q4's answer: `owner-forks.md#decided-companion-order-2026-12-07`).
4. **The screensaver and progression:** A, the screensaver is view-only first (a default: consolidation.md §7.2, V49),
   then the time-only watch log comes with R10 (`owner-forks.md#decided-companion-order-2026-12-07`, kept by
   `#decided-asap-companion-2026-12-07`; R10 now lands once R6 has: asap-plan.md §1); C is removed
   (`owner-forks.md#decided-screensaver-idle-2026-12-01`); what the watch pays is idle fork 1 (IDLE:403).
5. **Signing:** prereleases ship unsigned, and we apply to SignPath Foundation (kept with Q4's answer:
   `owner-forks.md#decided-companion-order-2026-12-07`).
6. **When the companion is built:** as soon as possible (`owner-forks.md#decided-asap-companion-2026-12-07`, amending
   B): DC1 now (§5, Order).
