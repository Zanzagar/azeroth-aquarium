# Companion data channel: getting the tank out of WoW Forever, and how fresh it can be

Date: 2026-12-01 · Status: research

## Summary

- **The answer depends on whether WoW is running.** With WoW closed (the screensaver), the addon's save file is final, and the companion shows the tank exactly as the last logout left it. With WoW running (the second screen), the file is only as fresh as the last `/reload` or logout. A fish caught now cannot appear until the next save. Between saves the companion can animate the tank, but it cannot learn anything new. **V/I** (§1, §8.6)
- **SavedVariables are the only file an addon can write.** The client writes them on logout, `/reload`, quit and disconnect, never on a timer, so a crash loses everything since the last save. On the owner's client, a 33-minute session left no save in between. The client running today (up since about 12:47) had not rewritten our file by 14:40. **L** (wiki, authors) / **V** (files) / **I** (no timer; n = 2) (§1)
- **One save rewrites every addon's file in a single burst.** Here, 47 files took 0.62 s at 04:35:30, and each `.bak` then held the previous save. How the client swaps the files is undocumented, and the timestamps show two patterns, so the reader must expect a torn file. **V** (files) / **I** (§1.3, §7)
- **The addon cannot save on its own.** `ReloadUI` from addon code is reported blocked on Forever (Curator's author, **L**); our P15 probe has not run. A secure `/reload` macro button works on a real click out of combat, at the cost of a loading screen. The companion must never type `/reload` into WoW for the player: that is automation under the EULA's "bots" clause. **L/V** (§2)
- **No other channel is known to be live.**
  - The chat log holds the client's own loot lines but no tank state. The player must switch it on, and when it reaches disk is unknown.
  - On Forever, addons cannot even register the combat log. Retail reports say its file has been written only after combat since patch 10.2.
  - A screenshot shows "Screen captured" and photographs the whole screen.
  - `CopyToClipboard` is protected, so the clipboard needs the player's own Ctrl+C.

  **V/L** (§3)
- **Live data needs screen reading.** PixelBridge and ForeverPresence (Forever addons, November 2026) draw a strip of coloured cells that a Windows app reads off the screen every 0.25 s. Their author warns this is "the technique pixel bots use". The strip also breaks the Blizzlike rule. This is a fork for the owner, not a recommendation. **L/I** (§3.2)
- **What Blizzard's policy allows.** The EULA bars "any unauthorized process or software that intercepts, collects, reads, or “mines” information generated or stored by the Platform", but Blizzard may allow third-party user interfaces. The client may also scan memory. Reading game memory is out. Companions that read files (Warcraft Logs, Raider.IO, TSM, WeakAuras Companion, WowUp, and on Forever Curator's app) are tolerated, most of them for years, though no Blizzard text authorises them. **V** (text) / **I** (practice) (§5)
- **Precedents keep one writer per file.**
  - Apps read SavedVariables or logs after the client has written them.
  - Data goes back into the game through an addon folder the app owns, which loads at the next `/reload`.
  - They write SavedVariables only with WoW closed (WowUp, TSM, SV Cleaner), or never (WeakAuras Companion).
  - Curator on Forever is the template: one export line per save, uploaded at logout.

  **V/L** (§4)
- **Outbound design.** One versioned line, `AzerothAquariumExport = "!AAQ:1!<base64>"`, built at `PLAYER_LOGOUT` with `C_EncodingUtil` (CBOR, then Gzip or Zlib for the checksum, then Base64) and listed last in the TOC. The companion finds it with a line regex and never parses the rest. **V** (APIs present in our capture) / **I** (§8.1)
- **Reader rules.** Open the file with read, write and delete sharing; read it all and close at once; wait 1.5 s after the last change; then check the prefix, CRC and `seq`, retry on failure, and keep the last good snapshot. Node shares delete by default; Python's default `open` on Windows does not. Never write into `WTF/`. **V** (docs) / **I** (§7)
- **Inbound is new.** `owner-forks.md#decided-screensaver-idle-2026-12-01` (recorded 14:17 today) amends the brief's "nothing runs offline": watching the screensaver may now earn bounded progress.
  - The companion writes its watch ledger to an addon folder it generates (`AzerothAquarium_Watch/Ledger.lua`), not to a SavedVariables file, because the client rewrites those from memory at every logout.
  - The addon claims the ledger at login, once only, clamped to logged-out time.

  **V** (decision) / **I** (§8.4)
- **The freshness to promise.**
  - Screensaver: exact as of logout.
  - Second screen: as of the last save, refreshed about 2 s after each `/reload` or logout.
  - Live only through the in-client second screen (`R/in-game-second-screen.md`) or the pixel fork.

  Probes still owed: P15, an export round trip, a chat-log flush test, and a file-event trace of one `/reload` (§9). **I**

## How to read this

**Tags.**
- **V** (VERIFIED): read at the cited line or page, or observed read-only on the owner's install on 2026-12-01.
- **L** (LEAD): author, wiki, forum or secondary claims.
- **I** (INFERRED): my reasoning.

Observations of the owner's files are real-client evidence, but they are not a committed capture, so nothing here has reached the repo's `client-verified` tier (`REPO/AGENTS.md:23-27`). "stub-verified" marks my own synthetic test. The dump's `status: verified` means "documented", not "callable by an addon".

**Builds.**
- The client is 1.60.1.71139.
- The ForeverAPI dump is build 70862.
- The Blizzard UI source is 71139.
- Wiki pages describe retail.

**Aliases.** Each `alias/file:line` resolves as follows. `[Sn]` points to Sources.

| Alias | Absolute path |
|---|---|
| `REPO/` | `/home/corey/projects/azeroth-aquarium/` |
| `R/` | `REPO/docs/research/` |
| `FF/` | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/` (the owner's client; read only) |
| `SV/` | `FF/WTF/Account/<account>/SavedVariables/` |
| `CUR/` | `FF/Interface/AddOns/Curator/` (v1.15.9 as installed today; All Rights Reserved, read only) |
| `FA/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/` |
| `UI/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/` |
| `SCR/` | `/home/corey/.cache/azeroth-aquarium-scratch/companion-data-channel/` (fetched pages, sources, my scripts and their output) |

## 1. When the client writes SavedVariables

### 1.1 What the sources say

| Claim | Source | Tag |
|---|---|---|
| Written "when you log out, disconnect, quit the game, or reload your user interface (`/reload`)". The page names no other trigger. | [S1] | L |
| `PLAYER_LOGOUT` is "Sent when the player logs out or the UI is reloaded, just before SavedVariables are saved." | [S2] | L |
| `PLAYER_LOGOUT` (no payload) and `PLAYER_ENTERING_WORLD(isInitialLogin, isReloadingUi)` exist on Forever. The probe saw them 47 and 99 times. | `FA/docs/api.json` `events.PLAYER_LOGOUT`, `events.PLAYER_ENTERING_WORLD` | V (dump) |
| "The game writes the save of an addon to the disk only when the interface reloads or the character logs out: a game that closes on its own (a crash, a computer turned off) loses all that came since." | `CUR/UI/Save.lua:9-10`; `CUR/README.md:376` | L |
| "the game only saves when you log out or /reload" | [S20] | L |
| A Forever beta bug wrote the files at logout but did not load them at login. Players report it fixed in 1.60.1.70009 (23 September 2026). | [S21]; [S20] | L |

### 1.2 What the owner's client shows (read only)

- **One burst per save.** 47 of the 63 account files in `SV/` share a write time inside 04:35:30.133–.756, the largest 4.9 MB. The other 16 are Blizzard's glue files and addons with older dates. The per-character file `FF/WTF/Account/<account>/<realm>/<character>/SavedVariables/AzerothAquarium.lua` was written in the same second. **V** (`stat`)
- **The glue screen saves separately.** Blizzard's glue files (`Blizzard_SavedSets.lua` and two others) were written at 04:35:42, 12 s after the burst, and again at 12:48:18. **V** (mtimes) / **I** (meaning)
- **No save inside a 33-minute session.**
  - `SV/AzerothAquarium.lua.bak` (written 04:01:29) records `lastLogin` 02:31:23 and `sessions = 1`.
  - `SV/AzerothAquarium.lua` (written 04:35:30) records `lastLogin` 04:02:25 and `sessions = 2`.
  - So no save rotated the backup between the 04:02:25 login and 04:35:30. **V** (contents) / **I** (n = 1; assumes every save rotates `.bak`)
- **Nearly two hours in the current session, and still no save.**
  - `Wow.exe` was running at 14:40 (`tasklist`).
  - The client's logs start at 12:47:35 (`FF/Logs/Client.log` and others).
  - The glue files were written at 12:48:18, probably on entering the world.
  - Yet `SV/AzerothAquarium.lua` and `SV/Curator.lua` still carry 04:35:30. **V** (observations) / **I** (in the world since 12:48)
- **Conclusion: there is no periodic flush.** No source documents one, and two observations show none. **I**

### 1.3 The `.bak` files

- **`.bak` holds the previous save.** 62 of the 63 files here have one, and its mtime is the previous save (04:01:29 for this burst). **V**
- **The swap mechanism is unknown.**
  - For `AzerothAquarium.lua.bak` and `WhisperMessenger.lua.bak`, the change time (ctime) equals the new `.lua`'s to the 100 ns.
  - The other 60 `.bak` files kept a ctime within 23 ms of their own mtime.
  - So rename, copy or replace is not visible, and the procedure may not even be uniform. **V** (`stat`) / **I**
- **An old report says otherwise.** A 2014 forum post says the `.lua` "is renamed AddonName.bak" and that `.bak` is "never updated again" [S22]. On this client, each `.bak` I checked is one save older than its `.lua`. **L** / **V**
- **Use for the companion.** `.bak` is a ready fallback snapshot, one save older. **I**

## 2. Can the addon force a save?

- **What the code shows.** `ReloadUI` is Blizzard Lua that calls `C_UI.Reload()` (`UI/Blizzard_SharedXML/InterfaceUtil.lua:1-3`), and `/reload` calls `ReloadUI` (`UI/Blizzard_ChatFrameBase/Shared/SlashCommands.lua:1441-1443`). The generated docs give `C_UI.Reload` no restriction flag (`UI/Blizzard_APIDocumentationGenerated/UIManagerDocumentation.lua:65-67`). Documentation does not show runtime protection. **V**
- **What Curator found.** Since its 1.13.0, "its Reload, called by Curator, is blocked ('Interface action failed because of an AddOn')... A macro of the game still reloads it" (`CUR/UI/Save.lua:341-345`). Its save key is a `SecureActionButtonTemplate` with `macrotext` `/reload` (`CUR/UI/Save.lua:410-422`). **L** (the author's test)
- **Our probe has not run.** `/aquarium reloadtest` (`REPO/AzerothAquarium/Capture/Probe.lua:202-224`) records "blocked", "no-reload" or "reloaded". The committed capture has no `reloadTest` (`REPO/fixtures/captures/capture-20261201-043743-1.lua`). That leaves P15 open (`REPO/docs/design/gdd.md:806`). **V**
- **Logout and quit are protected too.** `Logout()` and `Quit()` have been protected since 7.3.2, and only a button with a macro text worked [S23]. **L**
- **The cost.** A reload is a loading screen of "a few seconds" (`CUR/README.md:376`). It is never done in a fight (`CUR/UI/Save.lua:341-342`). Curator's reminders fire after 45 min with unsaved progress, or after a great pull (`CUR/UI/Save.lua:12-15`, `:20`). **L/V**
- **The line we never cross.** A companion that sends keys to the WoW window to trigger `/reload` is "code and/or software, not expressly authorized by Blizzard, that allows the automated control of a Game" ([S6] "Cheating"). Never. **V** (text) / **I**

## 3. Other ways out of the client

### 3.1 The channels, one by one

| Channel | Can our addon put data there? | When it reaches disk | Verdict |
|---|---|---|---|
| Chat log (`/chatlog` → `Logs\WoWChatLog.txt`: [S4], [S5], `UI/Blizzard_ChatFrameBase/Shared/SlashCommands.lua:845-853`) | The client logs its own loot lines, such as "6/15 06:43:40.158  You receive loot: Thread of Stamina" ([S25], **L**), so raw catches land there without the addon. No source says addon prints are logged; the community advice is to whisper yourself so a line is logged [S25], which suggests prints are not (**I**). Addons cannot speak on channels in Forever (`CUR/Channel.lua:9-16`, **L**). | Unknown. Prat's ChatLog module says "only upon logout" (`:55,176`), but its twin string says the same of the combat log (`:52`), which Warcraft Logs reads during play [S10]. So that source is stale ([S24], **L**). | No: the player must switch it on, the file holds all their chat, and it carries no tank state (rolls, grade, Keep rule). A probe could still make it a live "new catch" hint (§9). |
| Combat log (`/combatlog`) | No. Forever even forbids addons to register `COMBAT_LOG_EVENT` (`FA/docs/restrictions.md:159-161`, **V** dump). | Since patch 10.2 the client holds it until combat ends, to stop out-of-game overlays ([S8], **L**). Solo, it "can be very slow to update" ([S10], **L**); one developer saw delays "of several minutes" ([S9], **L**). | No: it has no loot and no addon state |
| Screenshot | `Screenshot()` carries no restriction flag (`UI/Blizzard_APIDocumentationGenerated/ClientDocumentation.lua:95-97`, **V**). A barcode drawn by the addon would come through. | At once, but the UI shows "Screen captured" each time (`UI/Blizzard_ActionStatus/Mainline/ActionStatus.lua:24-33`, **V**), and the image is the whole screen, chat included (`REPO/docs/design/brief.md:71-76`) | No |
| Clipboard | `CopyToClipboard` has `HasRestrictions` (`UI/Blizzard_APIDocumentationGenerated/OsDocumentation.lua:10-13`, **V**) and is "#protected - This can only be called from secure code" ([S3], **L**). An addon can only show selected text for the player to copy. | When the player presses Ctrl+C | Manual fallback only: the GDD's export strings (`REPO/docs/design/gdd.md:579`) |
| Screen pixels | Yes, as a visible strip (§3.2) | Every frame, about 0.25 s | Owner fork |
| Game memory | Not applicable | Not applicable | Never ([S6] "Data Mining", "Consent to Monitor") |
| Network | No: "Addons, macros can't write to disk other than throught the SavedVariables system" ([S25], **L**) | None | Not applicable |
| A second WoW client | It has its own Lua state and saves only on reload or logout (`R/in-game-second-screen.md`, Summary) | Same as SavedVariables | No |

The owner's `FF/Logs/` has no `WoWChatLog.txt` or `WoWCombatLog*.txt`, so both logs are off today. **V** (`ls`)

### 3.2 The pixel strip, the only live channel

- **PixelBridge** "Carries data from addons to desktop apps through a small pixel strip".
  - Defaults: cells of 3 physical pixels, 6 data rows per frame, each frame held 0.25 s, and every state resent every 30 s.
  - "The data is encoded, not encrypted, so anything that can see your screen could read it."
  - "Reading the screen from outside the game is the technique pixel bots use." "I do not know how Blizzard treats this on WoW Forever."
  - Forever flavour 1.60.1, updated 2026-11-06, 100 downloads, All Rights Reserved [S16]. **L**
- **ForeverPresence** puts the character on Discord through PixelBridge (2026-11-19, 127 downloads) [S17]. **L**
- **LibSerpix** (MIT) encodes 3 bytes per pixel over 512 pixels and "expects that an external program is continuously reading the screen" [S18]. **L**
- **Assessment.**
  - Latency would be 0.25–1 s.
  - The cost is a strip that is always visible, which conflicts with `REPO/docs/design/brief.md#decided-blizzlike-ui-2026-12-01`, a game window that can be captured, and a capture loop running beside WoW.
  - It reads no memory, but it is plainly software that "reads ... information generated ... by the Platform" ([S6] "Data Mining"). It uses the bots' technique, against the direction of Blizzard's 10.2 change.
  - Do not ship it by default. If the owner ever wants it, it is opt-in, display-only, never in combat, and labelled with the author's own warning. **I**

## 4. Precedents and how they sync

| App | Reads | Puts into the game | Writes SavedVariables? | Tag |
|---|---|---|---|---|
| **Curator app** (Forever) | `CuratorExport`: "!CUR:1!" + base64 + Adler-32, rewritten "Each time the game saves (a logout, a /reload)" (`CUR/Export.lua:5-12`, `:37`, `:514-537`; `CUR/Curator.toc:19`). The site: "Each time you log out of the game, it sends your collection to this site" [S15]. | `Feed.lua`, news signed by the website, written "every quarter of an hour" and read at the next login or `/reload` (`CUR/Feed.lua:3-5`; `CUR/Bans.lua:32-34`; `CUR/README.md:430`) | None found | V (code) / L (site) |
| **WeakAuras Companion** | `WTF/Account/<acct>/SavedVariables/WeakAuras.lua` (`src/libs/grab-sv-files.ts:12-19`), parsed with luaparse at `luaVersion: "5.1"` (`src/libs/compare-sv-with-wago.ts:124-140`) [S12] | Writes its own addon, `Interface/AddOns/WeakAurasCompanion/` (`data.lua`, `init.lua`, TOCs: `src/libs/write-addon-data.ts:21-40,180-196`). It fetches hourly, then "Restart World of Warcraft or reload your UI"; the first run needs a restart (`README.md:31-32`). | None found in the files read. Its backup note says "close WoW first" (`src/libs/backup.ts:177`). | V |
| **WowUp** | Addon folders | `wowup_data_addon/{data.lua, wowup_data_addon.toc}` with updates available (`wowup-addon.service.ts:52-56,185`) [S13] | A WTF backup is applied only after "Make sure that the World of Warcraft game is not running" (`en.json:680-683`) | V |
| **TSM desktop app** | Not checked | Pricing data: "You can run the /reload command in-game to populate newer pricing data from the App" (TSM's article, quoted in [S14]) | A backup restore wants the "WoW game client fully closed" (search snippet of [S14b]; TSM's site refuses automated readers, so I did not open it) | L |
| **Raider.IO client** | The combat log, for live tracking (Advanced Combat Logging) [S11] | Keeps the addon's database current, four times a day for Revered users [S11] | Not stated | L |
| **Warcraft Logs uploader** | "monitors the log file and whenever it sees new events tacked on to the end of the file" sends them [S10] | Nothing | No | L |
| **SV Cleaner** | Requests the addon saved | "the companion applies them to files while WoW is closed" [S19] | Yes, only with WoW closed | L |
| **PixelBridge / ForeverPresence** | The screen strip [S16][S17] | Nothing | No | L |
| **CurseForge app** | Not applicable | Addon files | No such feature found | L (absence) |

**The pattern.**
- Each file has exactly one writer.
- The client owns `WTF/`.
- An app owns its own addon folder, which loads at the next `/reload` or login.
- Nobody writes a SavedVariables file that a running client will overwrite from memory at logout. **I**

## 5. Blizzard policy

- **Data mining.** "Use any unauthorized process or software that intercepts, collects, reads, or “mines” information generated or stored by the Platform; provided, however, that Blizzard may, at its sole and absolute discretion, allow the use of certain third-party user interfaces." This is EULA §1.C.vi; the text itself calls the previous item "Section 1.C.v" ([S6], last revised 21 March 2024; copy at `SCR/dl/eula.html`). **V**
- **Bots.** "any code and/or software, not expressly authorized by Blizzard, that allows the automated control of a Game, or any other feature of the Platform" ([S6] "Cheating"). Next to it, the same clause bars unauthorized software "which changes and/or facilitates the gameplay or other functionality". **V**
- **Monitoring.** "THE PLATFORM (INCLUDING A GAME) MAY MONITOR YOUR COMPUTER, CONSOLE, OR MOBILE DEVICE'S MEMORY FOR UNAUTHORIZED THIRD PARTY PROGRAMS" ([S6] "Consent to Monitor"). **V**
- **The add-on policy (2009, still posted).**
  - Add-ons must be free, with no charge "for services related to the add-on".
  - Their code must be "completely visible".
  - They must not cause "excessive use of the chat system, unnecessary loading from the hard disk".
  - They must follow the EULA.
  - Blizzard may disable any add-on function [S7]. **V**
- **Combat log, patch 10.2 (November 2023).** Wowhead's headline reads "Measures to Prevent Out of Game Overlays" [S8]. Secondary reports say the log is now held in memory until combat ends. **V** (headline) / **L** (mechanism)
- **Reading files versus memory.**
  - Read literally, even reading a log or a SavedVariables file is software reading "information generated ... by the Platform".
  - In practice, file readers have run for years. Warcraft Logs is built on a client option, Advanced Combat Logging [S10]; Raider.IO, TSM, WeakAuras Companion and WowUp are mainstream.
  - Reading memory is what the client says it monitors, and it is out.
  - A companion that reads only our addon's own export, and writes only its own addon folder, follows the long-tolerated pattern. The pixel strip follows the bots' pattern instead. **I**
- **Data going back into the game.**
  - Precedents push prices (TSM), scores (Raider.IO), aura updates (WeakAuras Companion), and Curator's signed news and bans into their addons.
  - Ours would touch only addon-internal progress: no gold, items, XP, chat or combat, so nobody else in the game is affected.
  - The addon stays authoritative and caps every claim (§8.4). **I**
- **Keep the companion free and its source open,** in line with policy rules 1 and 2. **I**

## 6. Parsing SavedVariables outside Lua

**What the files look like** (owner's client; **V**):
- CRLF line endings and a leading blank line (`SV/AzerothAquarium.lua` begins `0d0a`).
- No indentation, and no `-- [n]` index comments in any of the 63 account files.
- List items are positional; sparse keys are written `[58] = 1,`.
- Floats carry up to 17 significant digits (`29747.30200000026`) or exponents (`7.62939453125e-06`).
- Strings use escapes such as `\n` and the decimal `\000`.
- Each variable is one top-level assignment; Curator's two appear in TOC order. `SV/Curator.lua` has `CuratorDB = {` on line 2, and its 2,306-character `CuratorExport = "..."` is the last line, 5656.

**Options, best first.**
1. **Export a single line, and parse nothing else (recommended).**
   - Match `^AzerothAquariumExport = "(![A-Z]+:\d+![A-Za-z0-9+/=]*)"\r?$`, then decode Base64, inflate, and decode CBOR or JSON.
   - Base64 needs no Lua unescaping.
   - A torn file fails the closing-quote match, and a damaged payload fails the CRC.
2. **Parse to an AST without executing anything,** with luaparse (MIT, 0.3.1), as WeakAuras Companion does.
   - Pass `encodingMode: 'pseudo-latin1'` and read the file as latin1. The default, `'none'`, leaves every string literal's value `null` ([S30] README).
   - Use this only for debugging tools such as `make captures`.
3. **Never execute the file in a real Lua VM.** A SavedVariables file is code. Lua's loader "automatically detects whether the chunk is text or binary" [S31], and "running maliciously crafted bytecode can crash the interpreter" [S32]. If a VM is ever used: text chunks only, an empty environment, and an instruction limit. **V** (manuals) / **I**

**Tests** (`SCR/scripts/`, output in `SCR/*.out`).
- **Real file:** luaparse (5.1, `pseudo-latin1`) parsed the real 94,993-byte `SV/AzerothAquarium.lua` in 27.7 ms. It found one top-level assignment, 690 tables, 4,334 strings, 1,872 numbers, 202 booleans, and 0 calls or functions. **V**
- **Curator's line:** the line regex, adapted to `CuratorExport`, found Curator's real export as the last non-empty line, with prefix `!CUR:1!` and 2,280 Base64 characters. I did not decode or print the payload. **V**
- **Synthetic file:** on a file shaped like the client's output, the default mode returned `null` for strings and `pseudo-latin1` decoded `\000` and `\n` correctly. The `!AAQ:1!` + base64(gzip(JSON)) line round-tripped in Node. A truncated file failed the regex, a truncated payload failed gunzip (`Z_BUF_ERROR`), and one flipped byte failed it too (`Z_DATA_ERROR`). Raw Deflate, the GDD's current export plan, has no checksum, so it would need one of its own. **stub-verified**

## 7. File locking and races on Windows

**What the docs say.**
- **Share modes.** A file opened without `FILE_SHARE_DELETE` blocks any other open that "requests delete access", and "Delete access allows both delete and rename operations" ([S26], `dwShareMode`). **V**
- **ReplaceFile.** It opens the replaced file with `DELETE` access, and on failure returns `ERROR_UNABLE_TO_REMOVE_REPLACED` or `ERROR_UNABLE_TO_MOVE_REPLACEMENT` [S27]. **V**
- **Node.** libuv opens every file with `FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE` "to match UNIX semantics" (`src/win/fs.c:497-511`). Its directory watcher uses the same flags with `ReadDirectoryChangesW` (`src/win/fs-event.c:319-325`) [S28]. **V**
- **Python.** `io.open()` and `os.open()` "use FILE_SHARE_READ | FILE_SHARE_WRITE", without share-delete. The issue has been open since 2012 [S29]. **V**

**What can go wrong.**
1. **We block WoW's save (the serious one).** The client's save of our file probably needs to rename or replace it (§1.3). A companion holding the file open without share-delete at 04:35:30 could make that fail, and the player could lose that session's save. Which failure the client takes is unknown. **I**
2. **A torn read.** A reader that wakes inside the 0.62 s burst can catch half a file. **I**
3. **A second writer on one file.** If the companion edits a file the running client owns, the client writes its in-memory copy at logout and the edit is lost silently. **I** (follows from §1.1)

**The reader algorithm.**
1. Watch `SV/` with `ReadDirectoryChangesW` (Node `fs.watch`, .NET `FileSystemWatcher`).
2. After the last event, wait 1.5 s with no further change.
3. Read the whole file in one call with full sharing (Node `fs.readFile`; .NET `FileShare.ReadWrite | FileShare.Delete`), and close at once. Never `mmap`, lock, or keep a handle.
4. Check the prefix, the format version and the CRC, then compare with the last good snapshot.
   - A higher `seq` is new: accept it.
   - An equal `seq` means nothing changed. A failed export leaves the old line in place (§8.1).
   - A lower `seq` with a newer `savedAt` is a reset (a wiped or reinstalled `WTF/`): accept it and start again from it.
   - A lower `seq` with an older `savedAt` is stale: ignore it.
   - If the regex or CRC fails, retry after 1 s, five times. Read `AzerothAquarium.lua.bak` only when the companion has no good snapshot at all.
5. Keep the last good snapshot in the companion's own folder, so a reset or a torn file never blanks the tank.

## 8. Recommended sync design

### 8.1 Outbound: addon to companion (snapshot at every save)

- **Declaration.** `## SavedVariables: AzerothAquariumDB, AzerothAquariumExport`, with the export last, so it lands on the last line. That is Curator's layout (`CUR/Curator.toc:19`). **V** (Curator) / **I** (ours)
- **When it is written.** On `PLAYER_LOGOUT` (logout and `/reload` both fire it [S2]), inside `pcall`, after rolls and grants commit. A failure leaves the previous line in place, as Curator's does (`CUR/Export.lua:514-519`; `CUR/Core.lua:948-985`).
- **Payload.** `{v, seq, savedAt = GetServerTime(), clockOffset = GetServerTime() - time()}` (both calls exist: `R/forever-api.md:267`), plus what a viewer needs:
  - chambers, decor and the night preset;
  - residents (item, display and file IDs, grade, traits, sheen, name);
  - the Codex and Keeper headline numbers;
  - the rested pool, with `IsResting` at logout;
  - `ledgerClaimedThrough` (§8.4).
- **Reload or logout?** `PLAYER_LOGOUT` fires for both, so the export cannot say which. The next load can, from `PLAYER_ENTERING_WORLD`'s `isReloadingUi` (§8.4). **V** (dump) / **I**
- **What stays out.** No capture data, character names or chat. IDs only, never art (art is `R/companion-assets.md`).
- **Encoding.** `C_EncodingUtil.SerializeCBOR`, then `CompressString(…, Enum.CompressionMethod.Gzip)` (Gzip carries a CRC-32), then `EncodeBase64`.
  - All three exist on the live client: our capture lists `SerializeCBOR`, `CompressString` and `EncodeBase64` (`REPO/fixtures/captures/capture-20261201-043743-1.lua:10,29,51`), and the docs list Deflate, Zlib and Gzip (`UI/Blizzard_APIDocumentationGenerated/EncodingUtilDocumentation.lua:207-217`).
  - Their byte output is not client-verified. The C_EncodingUtil calls belong in an adapter, because the core makes no WoW API calls (`REPO/AGENTS.md:32-33`). **V** (presence) / **I**
- **Separate from the DB.** The export is its own schema, versioned by its prefix, so DB migrations never break the companion. Reading this one line keeps the companion off all internal state. **I**

### 8.2 "Sync to desktop": a save the player asks for

- A Blizzlike button on the tank window, and an optional line on the trip summary. It is a `SecureActionButtonTemplate` with macro text `/reload`, as Curator does (`CUR/UI/Save.lua:410-422`). A plain button would do if P15 shows that `ReloadUI` works for addons.
- It is out of combat only and always the player's click. It is never automatic and never a timer popup (`REPO/docs/design/brief.md#decided-lean-progression-2026-12-01`). **I**

### 8.3 How the companion behaves

- **WoW closed.** It shows the last export, exact. This is the screensaver case.
- **WoW running.** It still shows the last export, labelled "as of 14:05: press Sync in game to refresh". It knows WoW is running from the process list, which reads no memory. **I**
- **Animation only.** Between saves it animates swimming and night lighting from the snapshot. It never shows a catch, a production total or a reward the addon has not saved. **I**
- **Account folder.** It takes the newest `AzerothAquarium.lua` under `FF/WTF/Account/*/` and lets the player choose if there are several. WeakAuras Companion builds the same path (`src/libs/grab-sv-files.ts:12-19`). **V/I**

### 8.4 Inbound: the screensaver's watch ledger (companion to addon)

**The decision.** `REPO/docs/design/owner-forks.md:162-178` amends the brief's "nothing runs offline" note. Watching the tank may now earn bounded progress. Two lens pitches (DEFAULT, in progress) depend on this channel. `REPO/docs/design/idle/night-watch.md` proposes a time-only ledger that the addon claims at login, and leaves the data path to this document as a hypothesis: a stub addon's SavedVariables file (`:271-292`). `REPO/docs/design/idle/tank-sitting.md` adopts this section (`:325-327`). **V**

**Two ways to write the ledger.**

| Option | For | Against |
|---|---|---|
| **A.** The companion writes `SV/AzerothAquarium_Watch.lua`, a stub addon's SavedVariables, only while WoW is closed (night-watch's hypothesis) | Precedented when WoW is closed (WowUp, TSM, SV Cleaner, §4) | Two writers on one file. The running client rewrites it from memory at every logout, so a write made while WoW runs, or racing a launch, is lost silently (§7, failure 3). |
| **B.** The companion generates `Interface/AddOns/AzerothAquarium_Watch/` (TOC plus `Ledger.lua`, which holds `AzerothAquariumWatchLedger = {...}`) | One writer per file. Safe while WoW runs: it takes effect at the next `/reload` or login. Matches WeakAuras Companion, WowUp, TSM and Curator's `Feed.lua` (§4). | A brand-new addon folder needs one client restart before it loads (WeakAuras Companion `README.md:31-32`). The folder must stay out of our release package, or every update would overwrite the ledger. |

**Recommendation: B.**
- The companion owns `AzerothAquarium_Watch/` entirely. It writes `Ledger.lua` atomically: a temporary file in the same folder, then a replace.
- The file holds data only: one table of `{seq, from, to, chamber}` rows in companion time, plus the PC-to-server clock offset copied from the last export. **I**
- The generated TOC copies its `## Interface:` number from our installed addon, as WeakAuras Companion copies it from WeakAuras (`src/libs/write-addon-data.ts:160-168`). A stale number after a client patch may stop the stub loading, so the companion rewrites the TOC whenever ours changes. **V** (precedent) / **I**
- The companion needs write access under `FF/Interface/AddOns/`. Raider.IO's KB keeps an article on EPERM errors from its client writing there [S11]. On a refusal, the companion stays a viewer and says so. **L/I**

**What the addon does at the next load.**
1. **Claim once.** Accept rows with `seq > ledgerClaimedThrough`, recorded in `AzerothAquariumDB`.
2. **Clamp to logged-out time.** Count a row only between the last logout's `savedAt` and this login, and only when `PLAYER_ENTERING_WORLD` reports `isInitialLogin` (`FA/docs/api.json`). A `/reload` adds no idle time.
3. **Apply the idle rules' caps.** Then advance `ledgerClaimedThrough`; the next export echoes it, and the companion prunes the claimed rows. **I**

**What a forged ledger buys.** An edited ledger gains nothing beyond leaving the screensaver on, as night-watch requires (`REPO/docs/design/idle/night-watch.md:209`). Social boards must not trust idle-derived numbers (`REPO/docs/design/owner-forks.md:47`). **I**

### 8.5 What we will not do

- **Read memory** ([S6] "Data Mining", "Consent to Monitor").
- **Send keys** to WoW, including to trigger `/reload` ([S6] "Cheating").
- **Write `WTF/` while WoW runs,** or own a file the client also writes.
- **Pass data through chat** ([S7] rule 3).
- **Ship the pixel strip by default** (§3.2).

### 8.6 The freshness the player can expect

| Situation | What the companion shows | Lag |
|---|---|---|
| WoW closed (screensaver) | The tank exactly as the last logout saved it. Watch time is credited at the next login (§8.4). | None. Nothing in the tank changes offline except the rested pool, which the companion may estimate but never credit (`REPO/docs/design/gdd.md:616`). |
| After a logout or a Sync (`/reload`) | That save | About 2 s: the event, a 1.5 s quiet wait, then decoding. The client's whole burst took 0.62 s here (§1.2). |
| Playing with no save | The last save | Grows without limit. Today our file was still 04:35:30 at 14:40, with the client up since 12:47. |
| After a crash | The last save; the game lost the same session | Not applicable |
| Live (pixel fork only) | Near-live | 0.25–1 s |
| Live with no external app | The tank in an in-client second-screen frame (`R/in-game-second-screen.md`) | Same frame as the catch |

## 9. Open questions and probes

1. **P15**: run `/aquarium reloadtest`, which decides between the secure button and a plain `ReloadUI` (`REPO/docs/design/gdd.md:806`).
2. **Export round trip.** One logout with a dev build that writes `AzerothAquariumExport`, decoded on the PC with Node's `zlib` and a CBOR decoder. This confirms that `C_EncodingUtil`'s Gzip output is standard RFC 1952 (or Zlib, RFC 1950), that `SerializeCBOR` output is standard CBOR, and that a long string survives the client's writer on one line.
3. **Chat log flush.** With `/chatlog` on, fish once and watch `WoWChatLog.txt`. Does the loot line reach disk during play or only at logout, and do addon prints appear? If it flushes during play, it could become an opt-in, near-live "new catch" hint, with no tank state.
4. **File-event trace of one `/reload`.** A watcher on `SV/` (Node `fs.watch` or PowerShell `FileSystemWatcher`) records the create, rename and change order. That settles rename versus replace (§1.3) and the safe read window.
5. **Ledger load.** After one client restart, does `AzerothAquarium_Watch/Ledger.lua` load, and does an edited copy load again on `/reload`? This is the client side of option B.
6. **Variable order.** Does the client always write variables in TOC order (Curator's file suggests it does)? The regex does not depend on it.

## Sources

- [S1] Warcraft Wiki, "Saving variables between game sessions" (edited 11 Dec 2023): https://warcraft.wiki.gg/wiki/Saving_variables_between_game_sessions
- [S2] Warcraft Wiki, "PLAYER_LOGOUT": https://warcraft.wiki.gg/wiki/PLAYER_LOGOUT
- [S3] Warcraft Wiki, "API CopyToClipboard": https://warcraft.wiki.gg/wiki/API_CopyToClipboard
- [S4] Warcraft Wiki, "API LoggingChat": https://warcraft.wiki.gg/wiki/API_LoggingChat
- [S5] Warcraft Wiki, "MACRO chatlog": https://warcraft.wiki.gg/wiki/MACRO_chatlog
- [S6] Blizzard End User License Agreement, last revised 21 March 2024: https://www.blizzard.com/en-us/legal/fba4d00f-c7e4-4883-b8b9-1b4500a402ea/blizzard-end-user-license-agreement (copy: `SCR/dl/eula.html`, `SCR/dl/eula.txt`)
- [S7] World of Warcraft UI Add-On Development Policy (2009): https://us.forums.blizzard.com/en/wow/t/24534 (raw copy: `SCR/dl/addon-policy.raw`)
- [S8] Wowhead, "Combat Log Changes with Patch 10.2 - Measures to Prevent Out of Game Overlays" (2023-11-06): https://www.wowhead.com/news/combat-log-changes-with-patch-10-2-measures-to-prevent-out-of-game-overlays-335813. My fetch got only the headline; the mechanism comes from search summaries of it and of https://wowcarry.com/blog/wow/patch-102-introduces-updates-to-combat-logs-measures-against-out-of-game-overlays
- [S9] Blizzard forums, "WoW Combat Log Delay – Seeking API or Workaround" (2025-08-28): https://us.forums.blizzard.com/en/blizzard/t/wow-wow-combat-log-delay-%E2%80%93-seeking-api-or-workaround/55869
- [S10] Warcraft Logs, "Getting Started": https://warcraftlogs.com/help/start
- [S11] Raider.IO KB, "Raider.IO Addon and Client": https://support.raider.io/kb/raider-dot-io-mythic-plus-addon
- [S12] WeakAuras Companion, GPL-2.0, `main` fetched 2026-12-01: https://github.com/WeakAuras/WeakAuras-Companion (copies in `SCR/dl/wac/`)
- [S13] WowUp, GPL-3.0, `master` fetched 2026-12-01: https://github.com/WowUp/WowUp; files under `wowup-electron/src/app/services/wowup/` and `wowup-electron/src/assets/i18n/` (copies in `SCR/dl/wowup/`)
- [S14] Blizzard forums, a TSM support article quoted (2024-11-09): https://us.forums.blizzard.com/en/wow/t/update-it-please/2005157. [S14b] TSM, "How do I restore a backup of my addon settings" (search snippet only): https://support.tradeskillmaster.com/how-do-i-restore-a-backup-of-my-addon-settings
- [S15] Curator website: https://www.curator-wow.com/
- [S16] PixelBridge, CurseForge (Forever): https://www.curseforge.com/wow/addons/pixelbridge
- [S17] ForeverPresence, CurseForge (Forever): https://www.curseforge.com/wow/addons/forever-presence
- [S18] LibSerpix, MIT: https://github.com/alex-berliner/LibSerpix
- [S19] SV Cleaner, CurseForge: https://www.curseforge.com/wow/addons/svcleaner
- [S20] Forever Data Protect, CurseForge (2026-10-02): https://www.curseforge.com/wow/addons/forever-data-protect
- [S21] Blizzard forums, "WOWF Beta: Addon SavedVariables appear to write correctly to disk but are not restored at startup" (2026-09-21): https://us.forums.blizzard.com/en/wow/t/2356559
- [S22] WoWInterface, thread on `.bak` files (2014-12-01): https://wowinterface.com/forums/showthread.php?p=301484
- [S23] WoWInterface, thread on protected `Quit`/`Logout` (2017-10-25): https://wowinterface.com/forums/showthread.php?p=325651
- [S24] Prat-3.0, `modules/ChatLog.lua`: https://github.com/sylvanaar/prat-3-0/blob/master/modules/ChatLog.lua (copy: `SCR/dl/prat-ChatLog.lua`)
- [S25] Blizzard forums, "Is there no way to dump data into /say?" (2024-06-14): https://us.forums.blizzard.com/en/wow/t/is-there-no-way-to-dump-data-into-say/1876407
- [S26] Microsoft Learn, CreateFileW: https://learn.microsoft.com/en-us/windows/win32/api/fileapi/nf-fileapi-createfilew
- [S27] Microsoft Learn, ReplaceFileW: https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-replacefilew
- [S28] libuv `v1.x` (last commit d26e23d, 2026-12-01): https://github.com/libuv/libuv/blob/v1.x/src/win/fs.c and https://github.com/libuv/libuv/blob/v1.x/src/win/fs-event.c (copies in `SCR/dl/`)
- [S29] CPython issue #59449 (bpo-15244), still open: https://github.com/python/cpython/issues/59449
- [S30] luaparse 0.3.1 README, MIT: https://github.com/fstirlitz/luaparse (copy: `SCR/dl/luaparse-README.md`, lines 65-73 and 139-151)
- [S31] Lua 5.1 Reference Manual, `lua_load`: https://www.lua.org/manual/5.1/manual.html#lua_load
- [S32] Lua 5.4 Reference Manual, `load`: https://www.lua.org/manual/5.4/manual.html#pdf-load
- Local, read only: `CUR/` (Curator.toc, Export.lua, Core.lua, UI/Save.lua, Feed.lua, Bans.lua, Channel.lua, README.md); `SV/` metadata and our own `AzerothAquarium.lua(.bak)`; `FF/Logs/` (names and times only); `FA/docs/api.json`, `FA/docs/restrictions.md`; `UI/` (the Blizzard 71139 files cited inline); and REPO files cited inline.
