# Curator's standalone client: the Curator app, and what it means for our desktop companion

Date: 2026-12-07 · Status: research

## Summary

- **It is a sync and install tool, not a viewer.** Curator's "standalone client" is the Curator app, called "Curator Forever" on the Microsoft Store. It is a small tray program for Windows 10 and 11, with a Linux and Steam Deck beta. It does four things: it installs and updates the Curator addon, sends your collection to curator-wow.com after every save, keeps an online backup of your save, and writes news signed by the website back into the addon. Its window shows only status and switches. You see your cards in the game or on your public page on the website. [V] (§1)
- **Game data out comes only from the SavedVariables file.** The app finds `WTF/Account/<account>/SavedVariables/Curator.lua` and checks its size and modified time every 4 s. When they change, it reads the whole file, takes the export line, `CuratorExport = "!CUR:1!…"`, and parses the rest with its own reader, without running it. The export is declared last, so it is the file's last line in a real save (`R/companion-data-channel.md:199`); the app's regex finds it on any line (`main.cjs:910`). It reads no log and no memory. Besides the save, it hashes only Curator's own addon files (§3), and it reads screenshots only for the author's own account (§1). [V] (§2)
- **The data is exactly as fresh as the last save.** The client writes the file only at logout or `/reload`. The app sends one code per save, at most once every 2 minutes, plus a gzip of the whole file as a backup. [V] code / [L] the author's timing claims (§2)
- **Data in: `Feed.lua` is not a SavedVariables file.** It is a code file inside Curator's own folder, shipped as an empty stub and listed in the TOC.
  - The app rewrites it with three things: "the app is linked here", the app's version, and news signed by the website. The news carries the proof of ownership the Exchange needs, bans, Exchange results and the Winter Veil gift post.
  - The addon accepts bans, gifts, the pass and Exchange news only when the website's RSA key signed them. The "linked" and version lines are unsigned, and they change only what the addon tells the player: they hide the "get the app" window and drive the update nag. The addon reads the file only at the next login or `/reload`.
  - App 1.3.7 fetches news only while WoW runs: every 30 minutes by default (the website can set anything from 30 s to 12 h), and also at once when WoW starts, when a new week appears and, since 1.3.6, right after each save is backed up.

  [V] (§3)
- **It never touches the running game.** It learns whether WoW runs from the process list, finds the install through the registry, and writes Curator's addon folder at any time (the change loads at the next `/reload`). It replaces a SavedVariables file only with the game closed. The shipped code contains no memory reading, input, injection or overlay. [V] code / [I] that one build stands for the others (§6)
- **It is built with Electron 44.7.0 and TypeScript.** Its app package (code, fonts and images) is 0.6 MB, about 0.3 MB of it code, inside a 117 MB archive. It talks only to curator-wow.com and its download host. Linking uses a code you type on the website after a Battle.net sign-in, and every addon update is checked against an Ed25519-signed file list. [V] (§4, §5)
- **It ships three ways, and it is new.** It is on the Microsoft Store, which signs and updates it (listed 17 October 2026). There is also an unsigned NSIS installer, which SmartScreen warns about and which does not update itself, and a Linux archive. It launched with Curator 1.8.0 on 10 October 2026, so it is about eight weeks old. [V] / [L] (the launch date) (§5)
- **The licences allow ideas only.** The addon is All Rights Reserved, except `Data/`, which is GPL-3.0 creature data we do not need. The app's package says `UNLICENSED` and it ships no licence text. I found no public source for it and no public API for the website. We may borrow ideas, never its code, art or server. [V] (§7)
- **What it means for us (§8 lists options, not decisions).** Our companion is a viewer and screensaver with no server. Curator's app is a sync tool around a website. Ideas worth weighing:
  - a small status panel;
  - a simple polling reader;
  - a `WatchLog.lua` stub inside our own addon, instead of a second addon folder;
  - a local backup with Curator's restore rules;
  - the Microsoft Store as a signed channel.

  Things to avoid: a website or accounts, features that need the app, mandatory updates, desktop notifications, auto-start, whole-save uploads, integrity telemetry and reading screenshots. [I]
- **What I could not find:** the app's source, a licence for it, a changelog of its own, or any Blizzard statement about it. I unpacked only the Linux 1.3.7 build. I only probed the Windows installer and did not open the Store package. Nothing was seen running: the app has never managed the Curator copy on this PC. (§9)

## How to read this

- **Tags.**
  - **[V]** I read it at the cited place: a line of the shipped addon or app files, a file I hashed or listed, or a primary record such as the Store listing.
  - **[L]** A lead: a claim by Curator's author (README, website, guide, patch notes, listings) that I did not check in code.
  - **[I]** My inference.
  - None of this is the repo's `client-verified` tier (`AGENTS.md`): I read the code and never ran it.
- **Reading is not reuse.** Curator's own licence says its code stays readable and that "being able to read it gives no right to reuse it" (`CUR/LICENSE.txt:34-35`). I read its files only to describe how they behave. This page copies no code, art or font file. Short quotes are evidence only.
- **Premise corrections.**
  1. The brief lists "SavedVariables files such as a Feed.lua". `Feed.lua` is the inbound channel. It is an addon code file the app writes, not a SavedVariables file (§3).
  2. `companion-data-channel.md` files `Feed.lua` under its option B, an addon folder the companion owns. In fact it sits inside Curator's own folder (§3).
  3. `R/companion-data-channel.md` §4 (line 152) says Curator's app writes no SavedVariables ("None found") and writes news "every quarter of an hour". In fact it replaces saves with the game closed (§6). App 1.3.7's news default is 30 minutes, and a quarter of an hour was the pace of apps older than 1.3.6 (§3).
- **Aliases.**

| Alias | Path |
|---|---|
| `CUR/` | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/Curator/`: Curator 1.15.9 as installed (`CUR/Curator.toc:14`), read only |
| `APP/` | `~/.cache/azeroth-aquarium-scratch/round3-apply/curator-app-linux/`: `Curator-1.3.7-linux-x64.tar.gz`, downloaded 2026-12-07. Its SHA-256 equals the site's published fingerprint (`WEB/download.txt:31`). `APP/listing.txt` is the archive listing, and `APP/asar/` is its `resources/app.asar`, unpacked, with no code run. A bare `main.cjs:N` means `APP/asar/dist/main.cjs:N`, the app's whole main process in one unminified bundle. |
| `WEB/` | `~/.cache/azeroth-aquarium-scratch/round3-apply/curator-text/`: text copies of the pages in Sources, fetched 2026-12-07. The raw HTML is beside it, in `curator-web/`. |
| `R/` | `docs/research/` |
| `DC` | `docs/design/desktop-companion.md` |

## 1. What the app is, and what it does for the player

| What it does | How | Source | Tag |
|---|---|---|---|
| Installs Curator in WoW Forever and keeps it current | It finds WoW, offers "Install Curator here", then installs each new version "checked against the author's signature". It checks at start, when WoW starts, every 60 minutes and on Check. The guide says every 20 minutes. | `APP/asar/dist/main.cjs:4806-4818,5339,5924-5933`; `WEB/download.txt:35,41`; `WEB/guide.txt:139` | [V] code / [L] page |
| Puts your collection on a public page | It sends the export code after each save. The page shows your cards, albums, rank and journal, and feeds the leaderboard. | `main.cjs:297-310,1679-1695`; `WEB/guide.txt:145,1232`; `WEB/privacy.txt:33` | [V] / [L] |
| Backs the save up online, restores it, merges collections | It uploads a gzip of the whole save. On another PC it shows "Online, not on this PC", then "Put it on this PC" once the game is closed. It merges two collections (app 1.3.5). It moved beta saves into the release folder by itself. | `main.cjs:261-294,342-372,1414-1440,4830-4851,5233-5256`; `WEB/guide.txt:146` | [V] / [L] |
| Brings the website's signed news into the game | The pass (proof that a collection is yours; since 1.14.3 only the Exchange asks for it), bans, Exchange results, and the Winter Veil gift post | `CUR/Pass.lua:6-26`; `CUR/Bans.lua:32-42`; `CUR/Market.lua:6-12`; `CUR/Discovery.lua:2929-2945` | [V] |
| Lives in the tray | It runs one copy only. By default it starts with Windows, hidden, once linked; the Store listing says the same. A silent desktop notice after each send that adds cards ("Tell me about new cards sent") is on by default too. | `main.cjs:1824-1825,4435,4686,5519-5532,5675,5945,5547-5560,2915-2917`; [S7] | [V] / [L] |
| Asks before the first send | For each Battle.net account found on the PC, it asks "Send" or "It is not mine". Nothing goes out until you answer. | `main.cjs:1205-1219`; `WEB/guide.txt:142` | [V] |
| Runs the author's portrait studio (author only) | It reads the game's screenshots from the last 7 days, decodes a band of pixels the author's build draws, and uploads cropped creature portraits. It runs only when the website marks the linked account as the author's. | `main.cjs:3091-3092,3227-3251,4756-4759,5407-5420,5937-5939` | [V] |

- **What it does not do is show your cards.** The window lists each game account (card count, last sent, last backup) and the addon's version, with a few switches: update by itself, start with Windows, notices, change folder and unlink. [V] (`WEB/guide.txt:143`, the screenshot `/guide/en/app.webp`, viewed; `APP/asar/dist/ui/app.js:317-319,377,403-404,464`)
- **The addon pushes players toward the app.** Without it, "a large part of Curator does not work":
  - each update must be installed by hand before the addon works again;
  - there is no page, ranking, backup or Exchange;
  - a window says so at the first login (not on a Mac);
  - since 28 November 2026, a chat line once a day tells players whose app is older than 1.3.3 to update it.

  [V] (`CUR/README.md:413`; `CUR/UI/Site.lua:8-14,28-35,292-297,332`)

## 2. Data out of the game, and how fresh it is

- **Where it looks.** It looks for each `<WoW>/<_flavor_>/WTF/Account/<account>/SavedVariables/Curator.lua` in three places:
  - the usual folders on drives C to H;
  - the install path in Blizzard's registry keys;
  - on Linux, the Wine, Proton, Bottles, Lutris and Heroic prefixes.

  [V] (`main.cjs:958-1027,1076-1088`)
- **What the addon puts there.** `CuratorDB` and, declared last, `CuratorExport`: a packed code made of "!CUR:1!", LEB128 numbers, base64 and an Adler-32 checksum. The addon rebuilds it in `pcall` at every `PLAYER_LOGOUT`, before it seals the save. `R/companion-data-channel.md` §4 already records this. [V] (`CUR/Curator.toc:19`; `CUR/Export.lua:5-12,515-538`; `CUR/Core.lua:948-979`)
- **How it reads.**
  - Every 4 s it compares each file's size and modified time. It uses no file watcher on the save, only on the addon folder.
  - On a change, it reads the whole file, takes the export line with a line regex and decodes it.
  - It then parses the whole file with its own Lua-table reader, to recompute the save's seal and to read the weekly PvP block. It never runs the file. The website reads the market block from the uploaded copy.

  [V] (`main.cjs:4431,5930,1618-1666,1679-1695,909-914,382-391,664-668,2245-2272,4301-4320`; `CUR/Market.lua:33`) / [L] (`WEB/privacy.txt:51`)
- **What it sends.**
  - the code, with its verdict on the seal and on the integrity of the addon's files;
  - a gzip of the whole save;
  - weekly PvP sums and enemy names read from the save. The app can send them, but addon 1.15.9 writes only the week marker (`CUR/Front.lua:286-290,321-323`), so they are empty today;
  - when linking, the PC's name.

  The privacy page says the stored save includes "the names of the players met with Curator". [V] code (`main.cjs:297-310,1414-1440,1748-1757,2350-2420,193-206,4619`) / [L] page (`WEB/download.txt:39`; `WEB/privacy.txt:22-24,31`)
- **How fresh.** It is as fresh as the last logout or `/reload`. [L] (`CUR/README.md:376`)
  - The app notices a change within about 4 s. It sends at most one code per save every 2 minutes, at most one backup every 20 s, retries after 30 s to 10 minutes, and waits 10 minutes when the server says it is busy. [V] (`main.cjs:1102-1107,1553`)
  - The guide says a save "reaches the site in a few seconds". [L] (`WEB/guide.txt:1195`)
- **Fresher data needs the player to save.** The addon offers a button that reloads through a game macro (`CUR/UI/Save.lua:410-422`) [V]. It does so because, by its author's test, the game blocks reloads that addons call (`CUR/UI/Save.lua:341-345`; our P15 probe has not run: `R/companion-data-channel.md:110-111`) [L]. The app has no way to type `/reload`: its bundle has no input APIs. [V] / [I]

## 3. Data back into the game: Feed.lua

- **What it is.** `CUR/Feed.lua` is listed in the TOC (`CUR/Curator.toc:143`). It ships as a stub saying the app writes it, and holds no news until then (`CUR/Feed.lua:3-5`). The client loads it as code at login or `/reload`. [V]
- **What the app writes there.** A comment, a line saying the app is linked here, the app's version, and a table of `{text, signature}` entries (`main.cjs:2274-2296`). The linked and version lines are unsigned. The addon uses them only for what it tells the player: it hides its "get the app" window, adjusts a few texts and warns about old apps (`CUR/UI/Site.lua:12-13,194,279,292-334`; `CUR/UI/Save.lua:329,581`). [V]
- **Trust.** The website signs with RSA (PKCS #1 v1.5 with SHA-256), and only the public key ships (`CUR/Data/FeedKey.lua:3-6`). Bans, gift codes, the pass and the Exchange believe only signed text (`CUR/Front.lua:5-9`). Exchange messages are numbered and applied once, so "an old Feed.lua kept on the disk delivers nothing twice" (`CUR/Market.lua:10-12`). [V]
- **Hygiene.** Before it calls a Curator folder intact, the app checks that `Feed.lua` is either the shipped stub or matches a strict line-by-line grammar. So code slipped into `Feed.lua` marks the folder "modified" in the verdict sent with the next code. The check detects and reports. It cannot stop the client from running the file. [V] (`main.cjs:4238-4256,4287-4299,1748-1757`)
- **Overwrites.** A package manager that replaces Curator's folder replaces `Feed.lua` too. The app remembers what it last wrote and writes the file again whenever it differs (a "1.3.0, CurseForge" comment). Its own updater always keeps the file. [V] (`main.cjs:2301-2319,3764,3768`)
- **Cadence.**
  - It asks for news only while WoW runs (since app 1.3.3, because of the author's hosting bill), and only for the weeks a save holds. [V] (`CUR/UI/Site.lua:292-294`; `CUR/Front.lua:284-291`; `main.cjs:2433`)
  - The default is every 30 minutes, and the website may set anything from 30 s to 12 h. [V] (`main.cjs:2205-2212,2422-2463,2490-2496`)
  - It also asks at once (at the next 4 s tick) when WoW starts, when a save shows a new week, and, since 1.3.6, right after each save is backed up. [V] (`main.cjs:4814,2383,5834-5840,4594-4602`)
  - The addon's comments still say "every quarter of an hour" (`CUR/Bans.lua:32`; `CUR/Pass.lua:17`), the pace the guide gives for apps older than 1.3.6. The guide says market news comes "right after" a save, "then every minute while the game runs", since app 1.3.6 (`WEB/guide.txt:1195`). "Right after" is the backup trigger in the code (`main.cjs:5834-5840`). "Every minute" would be a server setting, which I did not check. [V] / [L]
- **A sale's round trip.** You save (a reload), the save reaches the site in seconds, and the website judges the sale. The app asks for the news as soon as the backup is in, writes it into `Feed.lua`, and you see it at your next reload ("Receive … reloads your interface"). [V] (`CUR/Market.lua:8-12`; `main.cjs:5834-5840`) / [L] (`WEB/guide.txt:1190,1195`)

## 4. Installing and updating the addon

- **Where versions live.** The website gives the app a download base, plus the game folders that hold WoW Forever. That is how the app "follows WoW Forever into the folder of its release" (Store listing notes, [S7]). [V] (`main.cjs:330-341,5371-5380`)
- **How an update works.**
  - The app fetches `latest.json`, then `releases/<seq>.json` and its `.sig`, which it verifies with an Ed25519 key built into the app.
  - Every file's size and SHA-256 are checked, and the sequence number never goes backwards.
  - Files are staged, then swapped in, with the TOC last.
  - Author-only files are never installed, and a folder holding `.git` or admin files is left alone.
  - What it installed is recorded in `CuratorApp.json`, in the addon folder.

  [V] (`main.cjs:3401-3436,3486-3500,3568-3574,3712-3721,3843-3848,3909`)
- **While WoW runs.**
  - It installs anyway, and the new version "comes into the game at your next /reload" (`WEB/guide.txt:148`).
  - It asks for a game restart only when a top-level `.toc` is removed. Even after a fresh install of the whole folder, it tells the player to type `/reload` (`main.cjs:3937-3950,4170-4185,5402`).
  - This conflicts with WeakAuras Companion's note that a new addon folder needs a restart (`R/companion-data-channel.md:281`).
  - Players report that installing while WoW runs can crash it (`R/curator-addon.md:395`). [L]

  [V] code / [L] the author's belief, untested
- **Why Curator needs its own installer.** A full package is about 0.9 GB (`Curator-1.15.9.zip`, 944,168,577 bytes, [S8] files API). The app downloads only the files whose SHA-256 changed (`main.cjs:3757-3770`). Since 1.8.0, every new version except small ones is mandatory (`CUR/README.md:418`; mechanism: `CUR/Mandatory.lua:5-14`). Players complain about the update size (`R/curator-addon.md:395,431`). [V]

## 5. How the app is built, shipped and updated

- **Stack.**
  - The archive has Electron's layout: `chrome-sandbox`, `LICENSES.chromium.html` and `resources/app.asar` (`APP/listing.txt`). Its version file reads 44.7.0 (`APP/x/Curator/version`).
  - The app is TypeScript bundled into one file (the `src/core/*.ts` markers in `main.cjs`). Its package is called `curator-launcher` (`APP/asar/package.json:2`).
  - The UI is plain DOM under a content policy that allows the page no network at all (`APP/asar/dist/ui/index.html:6-7`).
  - The app package (`app.asar`: code, fonts and images) is 628,809 bytes, and about 0.3 MB of it is code (`main.cjs` alone is 237,904). The archive is 122,593,483 bytes.

  [V]
- **Look.** It has its own WoW-flavoured style: dark blue, parchment cards, gold, and the Marcellus and Alegreya Sans fonts, both under the SIL OFL 1.1 (`APP/asar/dist/ui/styles.css:3-39`; [S12]). It uses no Blizzard art: its only images are its own icon, tray icon and card back, which I viewed, beside four font files (`APP/asar/dist/assets/`; the UI loads nothing else: `APP/asar/dist/ui/app.js:613,638`). [V]
- **Secrets and network.** It keeps its link token in Electron's `safeStorage`. Its network session uses no cache, and its downloads refuse redirects. [V] (`main.cjs:5801-5803,5796,5345`)
- **Server.** The website runs on Vercel, with a Supabase database in Paris (`WEB/privacy.txt:72,77`). The addon's comments name the site's TypeScript files, for example `lib/front.ts`, `lib/bans.ts` and `lib/market/judge.ts` (`CUR/Front.lua:290`; `CUR/Bans.lua:33`; `CUR/Market.lua:10`). [V]

| Channel | Signed | Updates itself | Size | Source |
|---|---|---|---|---|
| Microsoft Store, "Curator Forever" (9NLCTQN5DG2D): Utilities & tools, x64, Windows 10 19041+. Released 2026-10-17, updated 2026-12-06. Permissions: "Uses all system resources", "Access your Internet connection". | By Microsoft: it is a packaged app (the code checks `process.windowsStore` and the `Packages` folder: `main.cjs:4437,4818-4826`), and the Store re-signs packages ([S13]) | Yes | About 154 MB; up to 345 MB installed | [S7] [V]; updates: `WEB/download.txt:19` [L] |
| NSIS installer `Curator-Setup-1.3.7.exe` | No: its PE certificate table is empty (I read the first MiB) | No: "come back here for each new version" | 108,738,930 bytes | [S10]; `WEB/download.txt:18-19,33,45-50` [V] |
| Linux archive (beta): Lutris, Bottles, Proton, Wine | — | No | 122,593,483 bytes | [S9]; `WEB/download.txt:21-31` [V] |

- **The addon keeps the app current.** The app warns when both the Store copy and the installer copy are present (`main.cjs:2904`). The addon nags once a day in chat if the app is older than 1.3.3, adding that "the one from the Microsoft Store updates itself" (`CUR/UI/Site.lua:292-334`; `WEB/patch-notes.txt:40`). [V]
- **History.** The website and the app launched with Curator 1.8.0 on 10 October 2026 (`WEB/patch-notes.txt:858-916`). Before that, players copied the export code into the site by hand (`/curator export`). It was removed once the app sent the code (`WEB/patch-notes.txt:807,941-945`). [L]

## 6. Does it touch the running game?

| Contact | What it does | Source | Tag |
|---|---|---|---|
| Game process | Lists processes only. On Windows it runs `tasklist /FO CSV /NH` every 60 s and matches `wow*.exe` names. On Linux it reads process names from `/proc/<pid>/cmdline`. | `main.cjs:2066-2095,4781-4818` | [V] |
| Memory, input, injection, overlay, screen capture | None found: the bundle has no native modules, no screen-capture or input APIs, and nothing that touches other programs' windows (its two windows are its own: `main.cjs:5449,5607`) | grep of `main.cjs`, `preload.cjs`, `encode-preload.cjs` | [V] this build / [I] others |
| Registry | Exports Blizzard's install-path keys with `reg.exe` | `main.cjs:1000-1027` | [V] |
| SavedVariables | Reads them at any time. It replaces `Curator.lua` only with the game closed (restore, merge, beta carry-over), keeps the old file beside the new one, and says why: the game "would write the old one again as it closes". "Keep the one of this PC" writes the online copy beside the save at any time; the client never reads that side copy. | `main.cjs:2894,4830-4852,4999,5161,5252`; side copy: `main.cjs:2879,4865-4881,1976-1987`; `WEB/download.txt:38` | [V] / [I] (never read) |
| Addon folder | Writes at any time: addon files, `Feed.lua` and `CuratorApp.json`. It also watches the folder for outside changes and reports them with the next upload. | `main.cjs:2422-2463,3401-3416,4301-4320,1748-1757` | [V] |
| Screenshots folder | Read, and the studio's own shots deleted once used, only for an account the website marks as the author's | `main.cjs:3287,3334,3350,5407-5420,5937-5939` | [V] |

- **Policy reading.** This is the file-only pattern in `R/companion-data-channel.md` §5, plus an addon installer and a server. I found no Blizzard statement about the app, and at about eight weeks old its record shows little about tolerance. [I]

## 7. Licences: what we may take

- **The addon.**
  - Its TOC says "All Rights Reserved (Data: GPL-3.0)" (`CUR/Curator.toc:15`).
  - Without written permission, nobody may "copy, modify, republish or distribute it, in whole or in part, including in another addon or under another name" (`CUR/LICENSE.txt:27-35`).
  - `Data/` is GPL-3.0, generated from QuestieDB and CMaNGOS classic-db (`CUR/LICENSE.txt:37-38`).
  - Its folder also carries a `CLAUDE.md` telling AI assistants not to edit or rewrite any of it (`CUR/CLAUDE.md:1-13`).
  - CurseForge lists a "Custom License" ([S8]).

  [V] / [L] (CurseForge)
- **The app.** Its package says `"license": "UNLICENSED"`, npm's marker for no licence grant (`APP/asar/package.json:8`). The archive carries only Electron's and Chromium's licences and a README that names no licence (`APP/listing.txt`; `APP/x/Curator/LISEZMOI-README.txt:1-11`). Neither the download page nor the Store listing names a licence, and I found no public repository. [V] / [L] (absence)
- **The website.** It documents no public API that I could find, and `robots.txt` disallows `/api/` ([S11]). [V] (robots.txt) / [L] (absence)
- **What follows.**
  - `AGENTS.md` lets us take only ideas from unlicensed work, never code or media.
  - So there is nothing of Curator's to build on: no code, art, font files, server or API. The two fonts are free from their own publishers if we ever want them.
  - The GPL `Data/` is creature data that our MIT repo neither needs nor could absorb without GPL terms.
  - Anything that talks to Curator itself would need its author's permission.

  [I]

## 8. What this means for our desktop companion

The decision in force is `owner-forks.md#decided-companion-order-2026-12-07`. Windows work comes after v1.0. Art from the WoW install stays off until the owner opts in. Prereleases ship unsigned, with a SignPath Foundation application, and the watch log comes with R10. Everything below is an option, not a decision.

| | Curator's app | Our companion (DC, DEFAULT) |
|---|---|---|
| Job | Sync, install, backup, signed news | Show the tank in a window and as a screensaver |
| Where you see your things | The website and the game | The companion itself |
| Data out | Export line plus the whole file, polled every 4 s | Export line only, file watched, 1.5 s quiet wait (DC §2.2, Reading) |
| Data in | `Feed.lua` stub inside its own addon | `WatchLog.lua` in a second addon folder, with R10 (DC §5, watch log) |
| Server | Yes: accounts, backups, market | None |
| Stack | Electron, 117 MB | C++ host, WebView2, Lua 5.1 in WASM |
| Channels | Store, unsigned installer, Linux | GitHub zip; unsigned, then SignPath (DC, Forks 5) |

### 8.1 Ideas worth borrowing (options)

1. **A status panel.** A small companion settings view could show:
   - when the last save was read ("as of 14:05", which DC already plans);
   - whether WoW is running;
   - the addon version found in our TOC (Curator's app reads `## Version`);
   - and the reason an export failed. Curator tells "made by a newer addon" apart from "corrupt" (`main.cjs:1127-1130`), and that split tells the player whether to update the companion or to save again. [I]
2. **A polling reader.** Checking size and time every 2 to 4 s is simpler than a file watcher, and likely sturdier under Wine. A torn read fails the checksum and is retried at the next change, which is how Curator copes. Either keep K402's 1.5 s quiet wait or let the checksum do the work. [I]
3. **The watch log as a stub inside our own addon.** We could ship an empty `WatchLog.lua`, listed in our TOC, and let the companion rewrite it, as Curator does with `Feed.lua`, instead of generating `AzerothAquarium_Watch/`.
   - *For:* no new folder, so the open question of a client restart goes away (§4), and so does keeping a second TOC's `## Interface:` line current.
   - *Against:* every addon update overwrites the file. The companion must keep the rows itself and rewrite the file when it differs, as Curator does (`main.cjs:2301-2319`). Rows wait until it does.
   - Either way, write our own strict line grammar. Take only the idea behind `main.cjs:4238-4256`: the app is unlicensed, so never its regexes. Let the addon check every field after the file loads.

   [I]
4. **A local backup and restore, with no server.** The companion could keep the last few copies of `AzerothAquarium.lua` and restore one only while WoW is closed, keeping the replaced file beside it. These are Curator's rules, and WowUp and TSM follow them too (`R/companion-data-channel.md` §4). This would loosen DC's "never write `WTF/`" rule only for a restore you ask for, since the copies can live in the companion's own folder. [I]
5. **The Microsoft Store as a signed channel.** Store MSIX is free and signed by Microsoft ([S13]), the Store keeps it updated (`WEB/download.txt:19`), and a Forever addon author uses it today ([S7]). It could suit the window-mode viewer. Whether a packaged app can register a `.scr` is still unresearched (`R/screensaver-tech.md:211`). [V] / [L] (updates) / [I]
6. **A version handshake.** The companion could write its version where the addon reads it, as Curator's `APP_VERSION` does. Like Curator's, that line would be unsigned (§3), so it should change only what the addon displays. It would show in the addon's options, never as a chat nag (`brief.md#decided-lean-progression-2026-12-01`). [I]
7. **Consent before anything leaves the PC.** We plan no uploads. If sharing ever comes, ask first and send nothing until the player answers, as Curator does (§1). [I]
8. **Linux.** Curator's Electron build finds WoW in Wine, Proton and Bottles prefixes. Our WebView2 host is Windows-only (DC §7, Platform). The browser page (`R/screensaver-tech.md:233`) is the cheapest place to start. [I]
9. **The look outside the client.** Curator's app does not imitate Blizzard's frames. It wears an original, WoW-flavoured skin with open fonts (§5). That is the shape of our own-art rule, though ours takes its colours from Blizzard's palette (`ui-style.md` §1, Rule 3; DC §6, Blizzlike row), not from Curator's. [I]

### 8.2 What we could build on

Nothing of Curator's, by licence (§7). We can use the same open parts from their own sources: Electron (MIT), if a later stack review ever picks it, and the OFL fonts. [I]

### 8.3 What to avoid

- **A website, accounts, Battle.net linking or backups held on our side.** Each brings a server to pay for and moderate (the author cut polling over his bill: `CUR/UI/Site.lua:292`) and personal data to guard (`WEB/privacy.txt`). Players called Curator's Battle.net link "sus" (`R/curator-addon.md:428`). Our social features run in game (`owner-forks.md#decided-social-2026-12-01`; boards confirmed by `owner-forks.md#decided-round2-confirmed-2026-12-07`). [I]
- **Making any feature need the app.** Curator locks features behind its app and installs updates through it (`CUR/README.md:413`). In our design the companion stays optional, and nothing is screensaver-only (DC §7, Platform). [V] / [I]
- **Mandatory updates, remote kill switches and bans sent by feed.** (`CUR/Mandatory.lua:5-14`; `CUR/Bans.lua:19-20`; `R/curator-addon.md:429`) [V] / [I]
- **A desktop notice after each sync, and starting with Windows by default.** Curator's app turns both on by default (`main.cjs:1824-1825`) [V]. `brief.md#decided-lean-progression-2026-12-01` bars notification spam, and DC §6 (its lean-progression row) already rules out tray balloons. [I]
- **Uploading whole saves, and integrity telemetry.** A whole save holds other players' names (`WEB/privacy.txt:22`), and Curator reports to its server whether the addon's files were changed (`main.cjs:1748-1757`; `WEB/privacy.txt:31`). Our boards are trust-based and labelled (`owner-forks.md#decided-social-2026-12-01`). [I]
- **Reading the Screenshots folder, or pixel bands.** Curator does both, for its author only. DC rejects the pixel strip (route E). Screenshots capture chat, so the owner allowed only two bench shots (`brief.md#decided-bench-screenshots-2026-12-01`). [I]
- **Writing a running game's SavedVariables.** Curator refuses to as well (`main.cjs:2894`), and our rule already forbids it (`R/companion-data-channel.md` §8.5). [V]

## 9. What I could not find

- **Source, licence or changelog.** I found no source repository, no licence text and no app changelog. The patch notes are the addon's, and they mention app versions 1.3.3 and 1.3.6 only in passing.
- **The Windows and Store builds.** I unpacked only the Linux 1.3.7 build. Its code carries the Windows branches (`reg.exe`, `tasklist`, Store detection), so I infer one codebase [I]. I read only the first MiB of the Windows installer, and did not inspect the Store package.
- **The server.** What the website stores and judges rests on the author's pages and the file names in comments. I could not check it.
- **Server-set intervals.** The interval the website really sets for news (the guide says one minute) is not visible offline.
- **Blizzard's view.** I found no statement about Curator's app.
- **`/reload` or restart for a new addon folder.** Curator's app says `/reload`, and WeakAuras Companion says restart. It is untested on Forever. P37's exit assumes a restart (DC §5).
- **The app running.** On this PC the app has never managed Curator: `Feed.lua` is the shipped stub (`CUR/Feed.lua:5`), and there is no `CuratorApp.json`.
- **A `.scr` in MSIX.** Whether a `.scr` inside an MSIX package can become the system screensaver is still open.

## Sources

- [S1] Curator, "Download the Curator app": https://www.curator-wow.com/download (`WEB/download.txt`)
- [S2] Curator home page: https://www.curator-wow.com/ (`WEB/home.txt`)
- [S3] Curator guide: https://www.curator-wow.com/guide (`WEB/guide.txt`), with its app screenshot https://www.curator-wow.com/guide/en/app.webp (viewed)
- [S4] Curator, "Privacy and legal notice": https://www.curator-wow.com/privacy (`WEB/privacy.txt`)
- [S5] Curator, "Link the Curator app": https://www.curator-wow.com/link (`WEB/link.txt`)
- [S6] Curator patch notes: https://www.curator-wow.com/patch-notes (`WEB/patch-notes.txt`)
- [S7] Microsoft Store, "Curator Forever": https://apps.microsoft.com/detail/9NLCTQN5DG2D. I read the product record embedded in the page: title, developer, category, platforms, sizes, permissions, release and update dates, features and notes (`curator-web/msstore.html`).
- [S8] CurseForge, Curator: https://www.curseforge.com/wow/addons/curator (read through a fetch tool, because direct requests got 403) and https://www.curseforge.com/api/v1/mods/1738264/files?pageIndex=0&pageSize=5&sort=dateCreated&sortDescending=true (JSON, `curator-web/`)
- [S9] Linux archive: https://dl.curator-wow.com/app/Curator-1.3.7-linux-x64.tar.gz, SHA-256 `bcb13ad3fc4b54b93f51c6f9cf0287c9f8351f6e135b177764be3e18c8fff524` (`APP/`)
- [S10] Windows installer: https://dl.curator-wow.com/app/Curator-Setup-1.3.7.exe, reached through `/download/app`. I read the first 1 MiB only; the size is from the response headers.
- [S11] https://www.curator-wow.com/robots.txt
- [S12] SIL OFL texts in google/fonts: https://raw.githubusercontent.com/google/fonts/main/ofl/marcellus/OFL.txt and https://raw.githubusercontent.com/google/fonts/main/ofl/alegreyasans/OFL.txt
- [S13] Microsoft Learn, "Code signing options for Windows app developers" (updated 2026-11-10): https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/code-signing-options
- Local, read only: the `CUR/` files cited above; `R/curator-addon.md`, `R/companion-data-channel.md`, `R/screensaver-tech.md` and `R/companion-assets.md`; `docs/design/desktop-companion.md`, `docs/design/ui-style.md`, `docs/design/owner-forks.md` and `docs/design/brief.md`.
