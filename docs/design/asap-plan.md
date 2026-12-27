# ASAP plan: Keep watch and the standalone client before v1.0

Date: 2026-12-07 · Status: Claude's engineering plan under `owner-forks.md#decided-asap-companion-2026-12-07`. It adds no
decision anchors (`docs/design/README.md:7-9`). The choices below that no anchor names (the stack, the export format,
the rung names and places) are engineering, not owner decisions, and §6 lists the doc edits they imply. Revised the
same day after a write-nothing critic's review: the watch log stays with R10, the build is two runs, and the briefs
take the critic's fixes.

## How to read this

- **Evidence tiers** (`AGENTS.md:23-27`, with one word added for this box): **stub-verified**, our logic against our own
  stubs; **WSL-verified**, ran on this Linux box; **interop-observed**, a Windows binary started from WSL, no window;
  **desktop-verified**, the owner's report of the Windows app; **client-verified**, the owner's capture or report from
  the game. Nothing here is desktop- or client-verified yet.
- **Tags.** [V] read at the cited line, or measured here (Appendix A); [L] a lead (a vendor's docs or an author's claim
  not checked here); [I] my reasoning.
- **Aliases.** Paths are repo-relative. `SPK/` is `/home/corey/.cache/azeroth-aquarium-scratch/asap-plan/spike/`
  (scripts in `SPK/scripts/`, every command's output in `SPK/logs/`). `CRT/` and `REV/` are `critic/` and `revise/`
  beside it: the critic's re-runs and this revision's. `UI/` is the Forever UI source at
  `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/`.
- **Rung names.** W1 and W2 are the addon's side rungs for the Night Watch; DC1 and DC2 are the desktop companion's.
  (Not D1-D3: `consolidation.md` already numbers its decisions D1-D62.)
- **Decisions this plan serves**, all in `docs/design/owner-forks.md`: `#decided-asap-companion-2026-12-07` (both items
  as early as possible, ahead of v1.0; it amends `#decided-companion-order-2026-12-07` and Keep watch's R10 place),
  `#decided-afk-choice-2026-12-07` (pause, or the virtual-tank mode), `#decided-round3-defaults-2026-12-07` (Pause is the
  default, no rest-area gate, the 5-minute presence rule and 15-minute fallback, one account-wide setting, no Keep watch
  if P33 fails), `#decided-screensaver-idle-2026-12-01` (bounded idle progress), and Q4's three attached defaults, which
  the ASAP decision keeps (`owner-forks.md:228-231,290-291`): art from the install off until opted in; unsigned
  prereleases with a SignPath application; "the watch log comes with R10". Also, in `docs/design/brief.md`:
  `#decided-blizzlike-ui-2026-12-01`, `#decided-lean-progression-2026-12-01`, `#decided-public-repo-2026-12-01`,
  `#decided-release-pipeline-2026-12-01` and `#decided-test-latest-build-2026-12-01`.

## Summary

- **Two side rungs ship now, before R1, and neither waits for the fishing capture**, because neither touches catch
  detection (the handoff already lets non-catch work start early: `docs/handoffs/2026-12-01-recovery.md`, last update):
  - **W1 "Lantern"**, display-only Keep watch in the addon: the "When AFK" setting (default Pause), AFK detection with
    the presence rule and fallback, the Watch view and its lantern, the P33-P35 evidence, and the AAQ 1 export line the
    companion reads. Account schema 4.
  - **DC1 "Spyglass"**, the Windows companion's first version: a tank window with a tray icon and a small status panel,
    and a real `.scr` screensaver, both drawing the player's tank from the export line with our own art.
- **Later:** W2 (Keep watch's bounded rewards, right after R2) and DC2 (companion polish: the screensaver preview,
  signing, Linux). R10 keeps the night content that needs R4-R6, plus the screensaver's watch log, because Q4's default
  says the watch log comes with R10; R10 moves up to "once R6 lands". R1 becomes account schema 5 and reuses W1's code.
- **Stack, chosen by spike: Electron 45.6.1 with PUC Lua 5.1 in WASM (wasmoon-lua5.1).** It packages a Windows app on
  this box in 23.5 s with no wine (S3), its page stack already ran headless here with the addon's own Lua (S9), and
  every line we write is testable in Node here. The price is a 158.6 MB zip and no screensaver preview in DC1 (§4).
- **Two implement-slices runs, one track each:** run A builds `lantern` (5 slices, 3 write-nothing verifiers) and
  returns, so W1 is merged and deployed at once; run B then builds `spyglass` (4 slices, 3 verifiers) from a main that
  holds W1. The args for both are in `~/.cache/azeroth-aquarium-scratch/asap-plan/implement-slices-args.json` (§5).
- **Owner questions: none.** A few heads-ups are at the end.

## 1. Sequencing

| When | Rung | Ships | Waits on | First usable when |
|---|---|---|---|---|
| now (run A) | **W1 Lantern** (side) | display-only Keep watch; the export line; the tank window's Blizzlike chrome (ui-style §8 M1-M3, M7); account schema 4 | nothing | merged and deployed as soon as run A returns (stub-verified); client-verified at the owner's next session |
| right after W1 (run B) | **DC1 Spyglass** (side) | the companion: viewer, tray, status panel, `.scr` screensaver; an unsigned beta prerelease zip | W1 merged (run B's base); W1's export line in the client, to show real fish | the zip is on a beta prerelease (WSL-verified); desktop-verified by the owner |
| next | R1 Living Barrel | as gdd.md §14, at account schema 5; its ticker reads W1's `Sim/Away`; the export line takes its fish from the persistent aquarium | the fishing capture (P1) | unchanged |
| then | R2 Keeper's Path | unchanged | R1 | unchanged |
| after R2 | **W2 Night Watch** (side) | `Sim/Idle`: bells, reflection, dreams, shadows on K110 pages, the Night Log and the login line; the Watch view starts ringing | R1's Keeper XP; R2's login ledger and Codex journal; P34 | its owner session |
| any time after DC1 | **DC2 Spyglass II** (side) | owner-driven polish: a static `/p` preview, signed builds, an opt-in update check, Linux, then [original desktop 3D](owner-forks.md#decided-spyglass-original-3d-2026-12-18) | DC1's desktop report | — |
| once R6 lands | R10 Night Watch II | the night roster and mementos, Night Notes and the six behaviours, courtship reveals, the Keeper's sky; and the screensaver door, which Q4's default puts with R10: the export's watch block (AAQ 2), the companion's `WatchLog.lua`, the claim and clamps (K314) | R4, R5, R6; W2 first (the in-game door ships no later than the screensaver door: idle-progression.md §3); P36, P37 | its owner session |

Why this order:
- **W1 first, then DC1, as two runs.** The companion has nothing to show until a deployed W1 writes the export line. W1
  also needs to reach the client before the owner's next session, so that one sitting yields the fishing capture (P1),
  the AFK evidence (P33-P35) and the first export (P36) together. One run would hold W1 back until DC1's whole track and
  its verifiers had finished: implement-slices returns only at the end, and its verdicts exist only in its return value
  (`.claude/workflows/implement-slices.js:451-463`). Two runs cost no wall-clock time while only one track may run at
  a time, and run B then starts from a main that holds W1's real `Core/Codec`.
- **Schema numbers follow merge order** (consolidation.md §4.3's rule). W1 takes account 4, so R1's migration becomes
  4 → 5. Nothing else in R1 moves.
- **W2 after R2.** Reflection needs Keeper XP (R1). The night line folds into R2's login ledger, and the Night Log lives
  in R2's Codex journal. The night table already drops entries that are impossible (idle-progression.md §2.3, step 3),
  so W2 starts with what R1-R2 can fill and R10 adds the rest. That keeps every bound in idle-progression.md §1.
- **Right after R1:** the Line Home, its words first ([owner, 2026-12-25](owner-forks.md#decided-line-home-2026-12-25)). Then
  the in-game second screen, and the span probe on a free evening
  (`#decided-companion-order-2026-12-07`, kept by the ASAP decision); art from the install stays off until opted in;
  the watch log comes with R10, wherever R10 lands (Q4's default, kept by the ASAP decision); v1.0 is still R1-R7
  (`#decided-depths-after-v1-2026-12-07`).

## 2. W1 "Lantern": Keep watch, display-only

### 2.1 What ships

- `Sim/Away` (pure): K301's idle state, with the confirmed numbers.
- `Adapters/Away` (glue): the AFK flag, presence and combat/instance events, the P33-P34 evidence.
- `UI/Options`: our Blizzlike Settings category with "When AFK" and "Sounds".
- The Watch view as a mode of the tank window, with its lantern (ui-style.md row 36, `docs/design/ui-style.md:178`).
- The tank window's chrome on `ButtonFrameTemplate` first (ui-style.md §8, M1-M3 and M7), so the full-screen view is
  Blizzlike. M1-M3 were already due before R1, and M7 moves up from R2 because the view's open and close sounds need
  it (`docs/design/ui-style.md:546-552`).
- The AAQ 1 export line (§2.9), and two in-client self-test vectors for it (G2 and G3).

### 2.2 The setting

- One vertical-layout Settings category, "Azeroth Aquarium" (ui-style.md row 27; `UI/Blizzard_Settings_Shared/Blizzard_Settings.lua:134,154,174,410` [V]).
- **When AFK**: a dropdown, "Pause the tank" (default) or "Keep watch". One account-wide value, `AzerothAquariumDB.settings.afk`
  (`#decided-round3-defaults-2026-12-07`).
- **Sounds**: a checkbox, default on, `settings.sound`. ui-style.md Rule 5 puts every sound behind one mute, and its
  Options list already names "sounds on/off" (`docs/design/ui-style.md:99-103,334-345`).
- Nothing pops up to offer it. The lantern's tooltip names the current choice and where to change it (idle-progression.md §2.1, "The setting").

### 2.3 AFK detection: the presence rule and the fallback

- The flag is `UnitIsAFK("player")`, read at login and on each `PLAYER_FLAGS_CHANGED` whose unit is `"player"`; the
  event fires for other units too. `IsChatAFK()` is recorded beside it. Both exist in the client dump
  (`tools/forever_globals.lua:45521,23986` [V]). A secret read keeps the last plain answer (idle-progression.md §2.1).
- Recheck the flag at the idle deadline, including a secret transition after a plain false.
  If it is still secret, use the last plain answer to pause. Wait for
  plain AFK confirmation on the next player flag change, combat end or world entry before opening the view.
  There is no retry timer (owner, 2026-12-13).
- **Presence wins.** A cast (`UNIT_SPELLCAST_SENT` for player), a catch (`CATCH_CONFIRMED`), movement
  (`PLAYER_STARTED_MOVING`) or a tank click in the last 300 real seconds keeps the player present, so `/afk` while
  fishing never counts as away.
- **Away** = the flag on and 300 s with no presence (the trusted mode).
- **Fallback** = 900 s with no presence. It applies while the flag API is missing, before the first plain read of a
  session, or after a failed P33 flips one data switch (`Away.FLAG_TRUSTED`). A fallback away only pauses. It never
  opens the Watch view, because a guess must not cover the screen.
- **Idle** = away, or the Watch view open (idle-progression.md §2.1: "You are idle ... while the Watch view is up").
  R1's ticker will read `IsIdle`.

### 2.4 The Watch view, and leaving it (ui-style.md row 36)

- **Opens** from the lantern, `/aquarium watch`, or the AFK flag when "When AFK" is Keep watch. Under Keep watch it opens
  once per AFK spell, at the moment away begins. It never opens at login or after `/reload` (the first flag read is a
  baseline). After combat or an instance it opens again if the player is still away, unless he closed it in that spell.
  It opens only out of combat and outside instances. A refused manual open prints one line saying why.
  After login or reload, both manual and automatic Watch wait for a plain out-of-combat reading or
  `PLAYER_REGEN_ENABLED`. An absent or secret reading alone gives no clearance (owner, 2026-12-13).
  Choosing Pause the tank cancels a pending automatic opening and leaves a visible Watch alone
  (owner, 2026-12-13).
- **Looks:** the tank window in a night tint, filling UIParent inside its own chrome, at strata HIGH. Blizzard's popups
  take DIALOG (`UI/Blizzard_StaticPopup/StaticPopup.lua:908-910`, cited at ui-style.md:178), so a ready check or the
  logout countdown draws over it. It shows today's tank: the same swimmers as the window.
- **Closes** on Escape (through `UISpecialFrames`), the lantern, its close button, movement, a cast or a catch, combat,
  an instance, or the flag clearing. The window then returns to its exact earlier points, size, strata and shown state.
  A player close during an AFK spell, including the lantern, close button and slash commands, leaves the tank
  paused and stops the view reopening until the spell ends. Other tank clicks count as presence, including
  closing the ordinary tank window (owner, 2026-12-13).
  Alt-Z closes the view and restores the tank under the hidden UI. The second Alt-Z lets Blizzard close the
  restored window with the other windows. A cinematic closes windows twice without a second player action.
  Restore the pre-Watch tank after the cinematic ends and play the close sound only once (owner, 2026-12-13).
- **Recovery.** If WoW refuses to restore the normal size or anchors, hide the frame so it cannot cover
  the game. Keep the original layout and retry on the next open. Do not retry automatically on the next
  frame (owner, 2026-12-13).
- **W1 travel limit.** A loading screen between outdoor zones, such as a boat or zeppelin crossing, closes
  the Watch view. The tank stays paused. The crossing itself never reopens the view, so it can stay shut
  for the rest of the AFK spell. A later combat end or instance exit still follows the usual reopening rule.
  The lantern and `/aquarium watch` can still open it by hand.
- **Never** takes the keyboard (`EnableKeyboard` is never called), and saves no layout while open. It plays 839 and 840
  on open and close behind the Sounds setting, however it opens or closes (ui-style.md row 1).
- **The lantern** is `SquareIconButtonTemplate` (`UI/Blizzard_SharedXML/Shared/Button/IconButtonTemplate.xml:40`, loaded
  by `Blizzard_SharedXML.toc:76` [V]) wearing `INV_Misc_Lantern_01`, fileID 134249 (ui-style.md row 36). Its tooltip
  names the view and the AFK choice, says where to change it, and says in grey that Night Watch finds arrive in a later
  update. Bells and pity join in W2.

### 2.5 What Pause does while nothing produces yet

Nothing in R0 produces, gets hungry or breeds, so in W1 Pause changes no numbers. It still does three real things:
- `Sim/Away` tracks the idle state, which R1's ticker will read to stop production;
- an open tank window shows "Paused while away" in `GameFontDisableSmall` while away (idle-progression.md §2.1), and its fish keep swimming;
- the capture records each flag read and state change, which answers P33 before R1 depends on it.

### 2.6 Probe evidence, and the owner's steps

Every record goes into `capture.afk` (new in account schema 4, capped at 200), never while the save is read-only.

| Probe | What W1 records | The owner's step (added to `/aquarium checklist` and `docs/client-checklist.md`) |
|---|---|---|
| P33 AFK flag | each flag read (its source, including `PLAYER_FLAGS_CHANGED` or the timer, plain value or "<secret>", `IsChatAFK()`, combat, seconds since presence and its kind); each away change and why; the `autoClearAFK` CVar at login | confirm AFK is off before each trial, type `/afk`, wait 6 minutes, then move; later stand still until the client marks you AFK, test chat alone after `/afk`, then type `/afk` while fishing |
| P34 AFK logout | the AFK spell's age, resting state and zone at `PLAYER_CAMPING` and `PLAYER_LOGOUT` | optional: stay AFK in an inn until the client logs you out |
| P35 Watch view | each open and close: how, strata, its size against UIParent's, the keyboard flag, whether any popup was up (`StaticPopup_IsAnyDialogShown`); at a `PLAYER_CAMPING` while open, whether the logout countdown (`StaticPopupDialogs["CAMP"]`) is showing | choose Keep watch and move just before `/afk` in each trial. Report whether Escape closed the first automatic view before clearing AFK. Close the second by moving. Open Watch by hand and report whether `/camp` shows the countdown above it |
| P36 export | the self-test's `codec.aaq1` and `codec.aaq1.g3` results; the export line itself | log out once; the main session runs `tools/capped.sh node companion/src/cli/read-export.js` on the pulled file |

Each step joins the checklist in the slice that builds what it tests: P33-P34 with `away`, P35 with `keepwatch`, P36
with `export` (§5).

### 2.7 The pure logic (`Sim/Away`)

- Constants: `Away.PRESENCE_WINDOW = 300`, `Away.FALLBACK_IDLE = 900`, `Away.FLAG_TRUSTED = true`, citing
  idle-progression.md K301 and `#decided-round3-defaults-2026-12-07`. They stay out of `ns.K`, which holds exactly
  K1-K70 (`tests/test_constants.lua:41-52`).
- `Away.new{ choice, now }`. Inputs: `Flag(v, t)` (`nil` = secret or unreadable), `Presence(kind, t)`, `Combat(on, t)`,
  `Instance(on, t)`, `SetChoice(c)`, `WatchOpened(how, t)`, `WatchClosed(how, t)`, `Tick(t)`. Each returns a list of
  actions (`away` on or off with a reason, `open`, `close`, the next `deadline`). Queries: `IsAway(t)`, `IsIdle(t)`,
  `NextDeadline(t)`.
- The clock comes from the adapter (`GetTime()`), so the headless tests drive every edge (299, 300 and 301 s; 899 and
  900 s) with no client (`AGENTS.md:32-33`).

### 2.8 Saved data: account schema 4

- `settings = { afk = "pause", sound = true }`, `export = { seq = 0 }`, and `capture.afk = {}`.
- `accountMigrations[4]` repairs a damaged value and touches nothing else. A schema-5 save still opens read-only. This
  follows the account 2 and 3 precedent: even an additive change bumps, so an older build opens newer data read-only
  (`AzerothAquarium/Core/SavedData.lua:42-65`).
- All of it lands in the first slice (`away`), so the export slice, built last, changes no saved-data shape (§5).

### 2.9 The export line (written by W1, read by DC1)

- `AzerothAquariumExport = "!AAQ:1!<base64(json)>!<adler32>"`, declared last in the TOC, so the client writes it as the
  file's last line (Curator's layout: companion-data-channel.md §8.1). The exact format and three golden vectors are in
  Appendix B.
- `Core/Codec` (pure): canonical JSON, Base64 and Adler-32 in plain Lua 5.1. `Adapters/Export` builds the payload at
  `PLAYER_LOGOUT` inside `pcall`, normalising each resident first, so that one odd swimmer can neither break the line
  for the companion nor freeze it:
  - an `item` that is not a whole number above 0 is skipped, with one `capture.errors` record per export;
  - `q` is `math.floor(tonumber(quality) or 1)`, clamped to 0-5. `Sim/Tank` copies a capture record's quality raw
    (`AzerothAquarium/Sim/Tank.lua:47`), and the capture stores a secret as the string `"<secret>"`
    (`AzerothAquarium/Core/Capture.lua:37`) [V], which the companion's v1 shape check would call damaged;
  - a `style` that is not a string becomes `midwater`.

  Any other error keeps the old line and `seq`, including a failed AAQ 1 login vector.
- If the saved catches are not a dense list of records, keep that list intact for recovery. Skip restoration,
  record the damage and show new catches for this session only. Keep the last good export (owner, 2026-12-13).
  From R1 on new fish are saved, and only the export pauses ([owner, 2026-12-25](owner-forks.md#decided-small-answers-2026-12-25)).
  At login and with `/aquarium capture`, warn that new fish are session-only and export is paused.
  The ON/OFF status still describes recording other evidence, including AFK.
  Missing history counts as damage if a previous export or a positive sequence exists. First use and a
  first upgrade without either still initialize normally. An explicit empty list is valid. Preserve a
  missing or zero sequence when a previous export exists, since starting again at one can repeat an old sequence.
  An identifiable item, loot slot or currency record remains usable if its event or time metadata is wrong.
  Zero and a secret marker supply no identity. Without a positive identifier, require a `LOOT_READY` or
  `LOOT_OPENED` record with a numeric game time. Preserve such records as evidence. Restore swimmers
  only for positive numeric item IDs (owner, 2026-12-13).
- **Payload v1:** `v`, `seq`, `savedAt` (`GetServerTime()`), `clockOffset` (`GetServerTime() - time()`), `addon` (the
  version), `tank.capacity`, and per resident `item`, `q` (quality) and `style`. Later rungs add fields without a bump:
  grade, weight and name in R1, for example. No capture data, character or realm names, chat or icons.
- **Why not `C_EncodingUtil`'s CBOR and Gzip** (the format desktop-companion.md §2.2 planned): the pure codec runs in the
  headless tests, in the client, and against the companion's decoder here, so the whole round trip is testable today.
  It also leaves P36 testing only the client's file writer. The line is small: 1,344 bytes for today's 12-fish tank and
  12,228 bytes for a full 123-resident v1.0 tank with extra fields (S2). Curator's export uses the same frame idea, a prefix,
  Base64 and an Adler-32 built in plain Lua (curator-standalone-client.md §2).
- **Client-safe arithmetic.** The client's `string.format` `%d` and `%x` use a 32-bit C long
  (`AzerothAquarium/Capture/SelfTest.lua:21-22`), so numbers are written with `%.0f` and the checksum as two 16-bit halves.
  Object keys sort by byte value, never with `<`, which uses the C library's `strcoll` in Lua 5.1 [I]. No headless test
  can catch a `<` sort here, because this box's only locales (C, C.utf8 and POSIX) collate in byte order (S12). So the
  client self-test runs G3 as well as G2: G3's keys (`Zed`, `_x`, `capacity`) would come out in another order under a
  typical locale collation, and G2's would not [I]. A verifier also reads the comparator in the code.
- **Read-only saves** write neither the DB nor the export line.

### 2.10 Exit

- *Stub-verified at merge:* every slice's tests, the Lua suite (755 tests at base) and luacheck at 0/0.
- *Client-verified at the owner's next session:*
  - the capture's `meta.selftest` shows `codec.aaq1` and `codec.aaq1.g3` passing;
  - `capture.afk` answers P33 and shows Keep watch opening with no click and closing on movement;
  - the owner reports that the view filled the screen, that popups and the logout countdown drew over it, and that
    Escape closed it;
  - the pulled save's export line decodes on the PC (P36).
- *If P33 fails:* a follow-up slice sets `FLAG_TRUSTED = false` and removes "Keep watch" from the dropdown
  (`#decided-round3-defaults-2026-12-07`). The lantern still opens the view by hand.

## 3. DC1 "Spyglass": the standalone client, first version

### 3.1 What ships

- **Tank window** (`AzerothAquarium.exe`): the player's tank as of the last save, animated. Options: always on top,
  borderless, and "do not take focus" (Electron's `focusable: false`), so a click does not drop WoW to background fps
  (screensaver-tech.md §3 [L]).
- **Tray icon**, Curator-style: Show tank, Status, Quit. No balloons, no notifications, no auto-start
  (`brief.md#decided-lean-progression-2026-12-01`; curator-standalone-client.md §8.3).
- **Status panel**, Curator's idea 1 (curator-standalone-client.md §8.1):
  - the save file, with an account picker when there are several;
  - "As of 14:05 (save 12)";
  - the export's state in plain words;
  - whether WoW is running;
  - the addon version found in its TOC;
  - the viewer's three options, and the screensaver's display;
  - Show tank and Open save folder;
  - "Use as screensaver" and "Remove screensaver";
  - the line "Not affiliated with or endorsed by Blizzard Entertainment."
- **Screensaver** (`AzerothAquarium.scr`, without a space: on Apply, Windows 11 puts a path that still has one after its
  folders were shortened in quotes, and then never starts it by itself, 0 of 5 runs on 2026-12-25):
  - `/s` draws the tank at night on the chosen monitor and the reef without fish on the others, or one tank across all of
    them (section 3.5), and quits on input;
  - `/c` or no argument opens the status panel;
  - `/p` exits at once, so the preview stays blank in DC1.

### 3.2 The data path

- **Polling, Curator-style** (curator-standalone-client.md §2): every 2 s the companion compares the file's size and
  modified time (new constant K404). After a change it waits for 1.5 s of quiet (K402), reads the whole file once with
  `fs.readFile`, and closes it. Node opens files with read, write and delete sharing (companion-data-channel.md §7), so
  the companion never blocks WoW's own save from replacing the file.
- **Decoding:** it finds the one export line and reads its version first, so a newer frame reads as "newer", never as
  damaged (Appendix B). For AAQ 1 it checks the whole frame, decodes Base64, checks the Adler-32, then parses JSON and
  checks the v1 shape. It never executes, requires or evaluates any part of the file, and never writes in the WoW folder
  (companion-data-channel.md §6, §8.5).
- **States:** ok, missing ("log out or `/reload` once with the new addon"), torn, checksum and corrupt (all three
  "damaged: keeping the copy from 14:00"), newer ("made by a newer addon: update the companion").
- **Snapshots** follow companion-data-channel.md §7 step 4:
  - a higher `seq` is new;
  - an equal one is ignored;
  - a lower `seq` with a newer `savedAt` is a reset;
  - a lower and older one is stale.

  The last good snapshot lives in `%LOCALAPPDATA%\AzerothAquarium\last-good.json`, so the screensaver has a fallback.
- **Its own files** (`settings.json` and `last-good.json`) are replaced in one step, and Spyglass deletes none of them. Two
  copies that change either one take turns through `settings.lock`, an empty file that Windows frees when a copy ends, also
  after a crash ([the lock](owner-forks.md#decided-spyglass-lock-2026-12-25)). A backup never takes the place of one of the
  same account that was saved as late or later: `savedAt` decides there, not `seq`, which starts again after a reset.
- **Freshness**, honestly labelled:
  - exact with WoW closed;
  - with WoW running, "as of" the last logout or `/reload`.

  The client has no periodic save (companion-data-channel.md §1.2).

### 3.3 The art (Art-1 only)

- One procedural Canvas 2D sprite per body of `Data/Visuals.lua` (`smallfish`, `frenzy`, `piranha`, `lionfish`, `shark`,
  `hammerhead`, `manaray`, `seasnake`, `crab`), mirrored by facing and sized by depth, as the in-game sprites are
  (`AzerothAquarium/UI/TankWindow.lua:228-232`). That is desktop-companion.md §6's "one original sprite or mesh per body".
- Colours come only from a palette module whose every constant cites its source:
  - the font colours of ui-style.md §1;
  - the item-quality colours the game shows on item names, which the in-game tank uses too (ui-style.md §1:
    `ColorManager.GetColorDataForItemQuality(q)`, `UI/Blizzard_Colors/Mainline/ColorManager.lua:19-26`). Quality 0-5
    take GlobalColor rows 112, 113, 114, 120, 116 and 117 (`ITEM_POOR/STANDARD/GOOD/SUPERIOR/EPIC/LEGENDARY_COLOR`:
    #9D9D9D, #FFFFFF, #1EFF00, #0070DD, #A335EE, #FF8000) in
    `/home/corey/.cache/azeroth-aquarium-scratch/blizzlike-ui/dl/GlobalColor_71139.csv` [V]. That these rows are the
    defaults behind `C_ColorOverrides.GetColorForQuality` is [I]: the C side is not readable. Not
    `BAG_ITEM_QUALITY_COLORS` (`ColorConstants.lua:21-30`), whose rows 69-73 are bag-slot border shades (Common is
    #A8A8A8 there) with no Poor entry;
  - the addon's own water tint (`AzerothAquarium/UI/TankWindow.lua:153-154`).

  A fish is its quality colour blended into the water, plus sand and bubbles.
- No image, sound, model or font file of anyone's. That keeps every release free of Blizzard files
  (`AGENTS.md:39-41`) and Q4's default (art from the install off) intact.

### 3.4 Animation: the addon's own Lua

The page runs PUC Lua 5.1.5 compiled to WASM, from wasmoon-lua5.1 1.18.13 (MIT, a LICENSE file shipped). It loads six
pure files copied unchanged from `AzerothAquarium/` at build time: `Core/Init`, `Core/Util`, `Sim/Motion`,
`Data/ModelCandidates`, `Data/Catalog` and `Data/Visuals`.
- A swimmer comes from `Motion.newSwimmer` with the exported style. Its body comes from `Visuals.Resolve`, and its name
  from `Catalog`.
- On this box the same files reproduce native Lua 5.1's 900-step run to 17 digits. Node (not the page) steps 48
  swimmers in 0.094 ms a frame, before reading positions back (S1).
- **Positions cross to JS through one table made once.** wasmoon-lua5.1 1.18.13 hands JS a Lua table as a `LuaTable`
  proxy holding a Lua registry reference that only `$destroy()` releases, and nothing releases it for you: `dist/` has
  no `FinalizationRegistry`. A fresh table per frame left 97,701 KB of Lua heap after 20,000 frames and 272,009 KB
  after 54,000, growing linearly (S10), which would exhaust an overnight screensaver's WASM heap [I]. So `step` writes every
  swimmer's x, y, z and facing into one Lua table made once, which JS reads each frame with `$detach(DictType.Array)`
  (about 0.4 ms a frame for 48 swimmers), or returns them as one packed string (about 0.15 ms) (S10).
- One rulebook keeps W2's finds on screen possible later (idle-progression.md §4.2, item 5, option A).

### 3.5 Modes and windows

- **The mode comes from the file's own extension and arguments.** An `.exe` is the viewer, and an `.scr` follows
  screensaver-tech.md §2.1. Arguments are parsed case-insensitively: `/s`, `-s`, `/p N`, `/p:N`, `/c`, `/c:N`. On
  Windows, the spike's `.scr`-named binary chose "settings" from its extension (S5, interop-observed).
- **The `.scr` is an NTFS hard link** to `AzerothAquarium.exe` in the app's own folder: no second 250 MB file and no
  admin [I]. It is made by "Use as screensaver", which then opens Windows' own dialog through
  `rundll32.exe desk.cpl,InstallScreenSaver <path>` (this PC's Install verb: screensaver-tech.md §2.1 [V]). It is
  re-linked at each start of the viewer when the exe changed.
  - <a id="supported-disks-2026-12-24"></a>**Supported disks** ([owner, 2026-12-25](owner-forks.md#decided-spyglass-windows-run-2026-12-25)): an
    NTFS drive of the PC. This replaces the earlier fallback to a copy. Only NTFS gives a link that never replaces a file
    and the verified handles that [the installation decision](owner-forks.md#decided-spyglass-installation-2026-12-18)
    needs, so on FAT32, exFAT or a network drive a second copy of the app could displace the first. A folder that OneDrive
    or a similar service keeps in sync may refuse links too [I]. Status and both guides name the folder that works,
    `%LOCALAPPDATA%\Programs`. No build with the copy was ever released, so none is out there. Spyglass still checks a
    separate copy of the same build that it finds on NTFS, and replaces an older one there.
  - The verb passes `%l` unquoted, so the companion passes the one argument string `desk.cpl,InstallScreenSaver <path>`
    with `windowsVerbatimArguments`; otherwise Node would quote a path with a space [I].
  - "Remove screensaver" reads `SCRNSAVE.EXE` and leaves the choice to Windows
    ([owner, 2026-12-18](owner-forks.md#decided-spyglass-windows-selection-2026-12-18)).
    Check the [Windows policy override](https://learn.microsoft.com/en-us/windows/win32/devnotes/scrnsave-exe)
    as well as the ordinary setting. Stop if the policy applies or cannot be checked.
    Resolve paths with `fs.realpathSync.native` and compare without case, including 8.3 names.
    Compare file identities too. If the paths and identities disagree or either check is uncertain,
    leave the selection and all files alone. Two folders may differ only in case.
    If this copy is selected, tell the player how to switch in Windows and retry in Status.
    Keep all files in place. If the file is missing, say so. If it exists, verify that it belongs to the launched application.
    Check the physical folder, application identity and local file. Require the same file or a byte-for-byte copy of the
    application. Stop on a change or any uncertainty. Only after verification and two consistent checks showing that
    Windows uses another screensaver or none, [guide the player through final removal in Explorer](owner-forks.md#decided-spyglass-explorer-2026-12-18).
- **Screensaver windows:** one frameless, full-screen, always-on-top window per display, including negative x
  (screensaver-tech.md §2.2). It quits on a key, a click, the wheel, a mouse move over 12 px, or a drop in
  `powerMonitor.getSystemIdleTime()` after a 2 s grace (GetLastInputInfo [L]). When Windows adds, removes or moves a
  display meanwhile, main makes all windows anew for the displays that are there, whatever the player picked. No old one is
  kept, because Windows may have minimised it or moved it along with its display. The new ones are there before the old
  ones go. The mouse's 12 px then count from where it is next. When a page crashes, main makes all windows anew the same way, and all
  draw in 2D from then on. A second crash ends the screensaver.
- **The look** ([owner, 2026-12-25](owner-forks.md#decided-moonbell-standard-2026-12-25)): the window and every display
  of the screensaver show the Moonbell reef, unless the player picked 2D in Status.
  - `settings.json` names a look only once the player picked one. Everybody else gets the standard look.
  - 2D (section 3.3) is the choice for a slow PC. The page also draws in 2D by itself while the reef loads, and where the
    PC cannot draw the reef, lost its graphics or is too slow for it. For the window, Status then says why. None of that
    is stored, so the next start tries the reef again.
  - Only one display has the tank. The others show
    [the reef without fish](owner-forks.md#decided-both-monitors-2026-12-25), or 2D's night water where 2D was picked. Main
    tells their pages nothing of the save, and the pages know from their own address (`?water=1`) that they show scenery
    only: no fish, no text, and no jellyfish, which could be taken for a fish of the player's. Such a page closes its WebGL
    surface as soon as its reef is drawn. A display whose reef gives up goes to 2D alone.
- **One tank across the displays**, once the player [picked it](owner-forks.md#decided-both-monitors-2026-12-25). It is
  one more entry of *Tank on*, saved as `"screensaverDisplay": "all"`. A version that does not know it uses the primary
  display.
  - It is offered while no two displays share a column of the desktop. Otherwise Status says why it is not, and a saved
    `all` is the tank on the primary display. `displays.js` decides both.
  - The tank is as wide as the displays' shapes added up, 32:9 for two of 16:9. Each display shows its own part of it over
    the whole height of the water, whatever its size, scale or height on the desk.
  - The page on the primary display runs the one simulation. In every frame it hands main the clock and the places,
    headings and beats of the fish: numbers alone, at most 256 fish, by a bridge call of its own, `reportScene`. Main takes it
    from that page only, checks every number and passes it on at once by `onScene`. A scene that fails the check is dropped. The
    other pages run no Lua, hear nothing of the save, and draw the last scene they got. Nothing counts the scenes, for Electron
    delivers the messages from one page to main, and from main to one page, in the order they were sent.
  - All pages go from 2D to the reef in the same scene: each says by `reportLook` when it could draw it, and the first page waits
    for the others, for 10 s at most. A page that is later still shows 2D's water without fish until it can draw the reef, for in 2D
    the fish have other places. A page without news holds its picture for 2 s and then shows the reef without fish until
    scenes come again. When the look of one page gives up, main sends all of them to 2D.
  - When Windows adds, removes or moves a display meanwhile, main arranges the tank anew over the displays that are there, on
    new pages.
  - The simulation still runs for one display. So on displays of one shape that lie flat, every fish keeps its size, pace and
    rests. On others the fish follow the height of the whole glass. So on an upright display they are larger and faster than
    in a tank on that display alone, and on a flat one that is narrower than its neighbour faster. With three or more
    displays alike a fish near the glass can also be a little faster, by 12% at most on four of 1280 x 1024, for it comes
    nearer to the two ends (`placeOf` in `renderer/look/moonbell/fish-swim.js`). Where the simulation turns a fish, the fish
    may swim on instead, and so gets through the whole tank (`renderer/look/roam.js`).
  - The ornaments stand once each, whole on the display where their place falls, and smaller only where that has no room for
    them. The rocks are as many to a display as on one, and rise at the two ends only. The pages work the arrangement out
    from the same shapes in the same measure, so that no rounding sets them apart.
- **Power and frame rate:** no `powerSaveBlocker`, so the power plan wins. The page draws 30 fps (K401), 10 fps on
  battery, and nothing while hidden.
- **Hardening:**
  - a separate userData folder per mode (screensaver-tech.md §2.5);
  - a custom `app://` protocol for the app's own files only;
  - a request filter that cancels everything else;
  - CSP `default-src 'self'; script-src 'self' 'wasm-unsafe-eval'`;
  - sandboxed, context-isolated pages behind a thirteen-call preload bridge (`onSnapshot`, `onStatus`, `onScene`, `showTank`,
    `openStatus`, `quit`, `chooseSave`, `openSaveFolder`, `setOption`, `installScreensaver`, `removeScreensaver`,
    `reportLook`, `reportScene`), whose every argument main validates: a chosen save must be one of the found candidates;
  - fuses flipped: RunAsNode, NODE_OPTIONS and the inspect flags off, OnlyLoadAppFromAsar on (S4).

  Asar-integrity validation and cookie encryption stay at their defaults until a desktop-verified build has started
  with them.
- **The page stays host-agnostic:** Canvas plus wasmoon behind the preload bridge. A later native host could reuse it
  unchanged [I].

### 3.6 Packaging and distribution

- `make companion-package` runs: copy the Lua, bundle the page (esbuild), make the icon, run `@electron/packager` for
  win32-x64 with asar, flip the fuses, add `README-FIRST.txt` and the licence texts, then zip. The result is
  `companion/dist/AzerothAquarium-Companion-<version>-win-x64.zip`, about 158.6 MB (S3).
- **Release:**
  - a `companion` job in `.github/workflows/release.yml` (needs the addon job; ubuntu-latest, because packager edits
    the exe in pure JS: S3) uploads the zip to the same tag's GitHub Release, with `GH_TOKEN: ${{ github.token }}` on
    its upload step;
  - manual runs never upload, as for the addon, so one `workflow_dispatch` run on main checks both jobs before the first
    beta tag: this repo has had no real GitHub run yet (STATE.md, "Release");
  - CurseForge cannot carry executables (screensaver-tech.md §6), so the companion stays on GitHub.
  - `.pkgmeta` keeps `companion/` out of the addon zip.
- **Prereleases ship unsigned** (Q4's default). `README-FIRST.txt` explains the SmartScreen "More info, Run anyway" step.
  The SignPath Foundation application and a Microsoft Store channel (curator-standalone-client.md §8.1, idea 5) are DC2.

### 3.7 Where the code lives

`companion/` in the public repo, MIT:
- `src/shared/` holds the AAQ 1 reader and snapshot rules (pure), `src/main/` the Electron main process (thin glue over
  pure modules), `src/renderer/` the page, `src/cli/` the `read-export` tool, `scripts/` the build steps, and `test/`
  the `node --test` suites, every file `*.test.js`, run through the quoted glob `"test/**/*.test.js"`: Node 26.3.1
  treats a bare `node --test test/` as a module and reports one failed test (S11);
- `companion/lua/` is a build copy, gitignored;
- `make companion-test` runs the tests, passing `LUA51` from the Makefile's `LUA`, so the two native-Lua comparisons
  also run from a worktree, where the gitignored `tools/lua51` is absent. It stays out of `make check`, so the addon's
  deploy gate stays Lua-only.

### 3.8 Exit

- *WSL-verified at merge:*
  - the Node tests pass;
  - `make companion-smoke` boots the real Electron page headless from an `app.asar`, the layout the shipped exe loads,
    and reports the fixture's residents, with no request leaving the app and the app's own files (userData,
    `settings.json`, `last-good.json`) kept under `companion/out/smoke/` (S9's method, and S13);
  - `make companion-package` builds the zip, and the fuses read back as set;
  - the zip holds no Blizzard file type;
  - the cross-codec test decodes the addon's real encoder output, because run B starts from a main that holds W1's
    `Core/Codec`.
- *Desktop-verified by the owner's report* (desktop-companion.md §5's viewer and screensaver exits, trimmed to DC1):
  - the window shows the residents the in-game tank had at his last logout;
  - after a `/reload` it refreshes within about 5 s;
  - a click on it leaves WoW at foreground fps;
  - "Use as screensaver" selects this copy in the Windows dialog.
  - `/s` covers both monitors (one at negative x) and exits on mouse and key;
  - he notes whether a focused WoW stops the screensaver from starting;
  - he records 10-minute CPU, GPU and memory figures in both modes, and the SmartScreen prompt.
  - Test removal last. Skip this test until the build includes read-only removal. First quit every copy
    of Spyglass and close screensaver settings. From the verified app folder, start the intended read-only build
    with `.\AzerothAquarium.exe --status`. If you cannot confirm the build and folder, stop before clicking.
  - With this copy selected in Windows, press "Remove screensaver". Wait for the result.
    Status must identify the selected copy, including when Windows uses an 8.3 short path.
    Check that Windows still has this copy selected and the file remains in place.
    Stop unless Status positively identifies the intended selected copy. On a policy warning, an error,
    a mismatch or any doubt, keep the files and Windows selection unchanged.
  - Switch to another screensaver or (None) in Windows, click OK and close Screen Saver Settings.
    Retry "Remove screensaver" in Status. Verify the new choice and file both remain. Require explicit
    Explorer instructions for the intended folder. If the file or selection changed during the check,
    or anything is uncertain, leave all files in place.
  - Only after that confirmation, quit all copies and close screensaver settings. Show file name
    extensions in File Explorer and delete only `AzerothAquarium.scr` in the verified folder. Leave
    the folder and every other file in place. To confirm absence, relaunch the same
    `.\AzerothAquarium.exe --status` from that folder and press "Remove screensaver" again.
    Check that it reports the missing file and leaves the new Windows selection unchanged.

## 4. The stack, by spike

All numbers are from Appendix A (WSL-verified unless marked).

| Route | Builds here? | Ships | Native code we write | Testable here | `/p` preview | Verdict |
|---|---|---|---|---|---|---|
| **Electron 45.6.1 + page (Canvas, wasmoon-lua5.1)** | yes: `@electron/packager` 20.3.1, 23.5 s, no wine or rcedit (S3) | 158.6 MB zip; 250.8 MB exe (S3) | none | Node tests for all logic; the real Electron page ran headless (S1, S9) | none in DC1 | **Chosen** |
| C++ host on `webview/webview` + WebView2 + the same page | yes, after an 84 MB llvm-mingw download (621 MiB unpacked): the example built in 2.5 s (S6) | about 1-2 MB plus the page (S6) | all of it: modes, monitors, DPI, tray, input exit, polling, the bridge | the page only; no Win32 code can run here | a native child | Not for DC1; a small native launcher may draw DC2's preview (a 59 KB `.scr` built here in 0.6 s: S6) |
| Neutralino 6.11 + the page | a prebuilt 2.46 MB binary, nothing to compile (S7) | about 2.5 MB plus the page | none | the page only; its window, tray and monitor APIs were not exercised | none | Not chosen |
| C# on .NET 4.8 or 10, Rust/wry, Tauri, Godot | not re-run | — | — | — | — | Not chosen: screensaver-tech.md §5's reasons stand |

**Why Electron:**
- **It ships soonest.** We write no native code, and everything we write runs in Node tests on this box. The real page
  stack (custom protocol, CSP, sandbox, local WASM, the addon's Lua, a canvas) already ran here headless, with no display
  reachable (S9). The C++ route needs the same page plus a Win32 host that nothing here can run, so every behaviour would
  wait on the owner's desktop.
- **It stays maintainable.**
  - One language for shell and page, plus our own Lua.
  - Exact version pins.
  - Packaging and CI on Linux with no wine (S3).
  - The stack two companions on the owner's PC already use: Curator's app (Electron 44.7.0) and WeakAuras Companion
    (curator-standalone-client.md §5; screensaver-tech.md §1).
- **The costs, accepted:**
  - a 158.6 MB download, against Curator's 122.6 MB Linux archive (curator-standalone-client.md §5) and WeakAuras
    Companion's 335 MB install (screensaver-tech.md §1);
  - more memory than a WebView2 host (desktop-measured in §3.8);
  - no screensaver preview until DC2;
  - Electron upgrades, at least once per supported major.

**Ruled out along the way:**
- emsdk is 307 MB and not needed, because wasmoon-lua5.1 ships its WASM (S8).
- `lua-wasm-bindings` ships no licence file (screensaver-tech.md §4.2).
- wasmoon's page build silently fetches its WASM from unpkg.com unless given a local `customWasmUri`, and needs a bundler
  (S9). Both are written into the briefs.

## 5. Slices and tracks

Two implement-slices runs, one track each, one after the other (`maxTracks` 1 while the WoW client runs):
- **Run A, `lantern`:** base = main's full hash after this plan and its §6 edits are committed. Make the lantern
  worktree from it and copy `tools/forever_globals.lua` in, as earlier runs did.
- **Run B, `spyglass`:** base = main's full hash after W1 has merged. Make the spyglass worktree from that commit only
  then, and copy `tools/forever_globals.lua` in. Its worktree holds W1's `Core/Codec.lua`, so the cross-codec test runs
  for real inside the run, against the real encoder.
- Both suites use the main tree's `tools/lua51` and `tools/luacheck` by absolute path, because `tools/lua51` and
  luacheck's install under `tools/.cache/` are gitignored (`.gitignore:6-7`), and the spyglass check passes `LUA51` the
  same way.
- Run B's briefs assume W1 is in its base (the codec test must run, not skip), so run B never starts beside run A.

**Launching.** The args file holds both tracks; each run keeps only its own. Its `base` is empty on purpose:
implement-slices refuses an empty base before any agent spawns (`.claude/workflows/implement-slices.js:68`; checked:
`REV/logs/validate-args.txt`). The main session prints each run's args with:
```
python3 -I -c 'import json,re,subprocess,sys; run=sys.argv[1]; base=subprocess.check_output(["git","-C","/home/corey/projects/azeroth-aquarium","rev-parse","--verify","main^{commit}"],text=True).strip(); assert re.fullmatch("[0-9a-f]{40}",base), base; a=json.load(open("/home/corey/.cache/azeroth-aquarium-scratch/asap-plan/implement-slices-args.json")); a["tracks"]=[t for t in a["tracks"] if t["key"]==run]; assert len(a["tracks"])==1, "no track "+run; a["base"]=base; print(json.dumps(a))' lantern
```
and `spyglass` in place of `lantern` for run B, run only after W1 has merged. This revision generated the file with
`REV/make-args-v2.py`; `make-args.py` beside the args file built the first draft and is stale: do not re-run it.

| Track | # | Slice | Decided | What it adds |
|---|---|---|---|---|
| `lantern` (`AzerothAquarium/**`, `tests/**`, `tools/capture-report.lua`, `.luacheckrc`, `docs/client-checklist.md`) | 1 | `away` | `#decided-round3-defaults-2026-12-07` | account schema 4 whole (`settings`, `export.seq`, `capture.afk`); `Sim/Away`, `Adapters/Away`, P33-P34 records, the capture report's AFK section, the P33-P34 checklist steps |
| | 2 | `chrome` | `brief.md#decided-blizzlike-ui-2026-12-01` | the tank window on `ButtonFrameTemplate` (M1-M3), sounds behind the setting (M7), the template stubs |
| | 3 | `watchview` | `#decided-afk-choice-2026-12-07` | `UI/Options`, the Watch view by hand, the lantern, the "Paused while away" line |
| | 4 | `keepwatch` | `#decided-afk-choice-2026-12-07` | the AFK-driven open and close rules, P35 records and checklist step, the P33 gate's switch |
| | 5 | `export` | `#decided-asap-companion-2026-12-07` | `Core/Codec`; `Adapters/Export` with resident normalisation; the TOC's export variable; the `codec.aaq1` and `codec.aaq1.g3` self-test vectors; the P36 checklist step |
| `spyglass` (`companion/**`, `Makefile`, `.pkgmeta`, `.gitignore`, `.github/workflows/release.yml`, `THIRD-PARTY-NOTICES.md`) | 1 | `reader` | `#decided-asap-companion-2026-12-07` | the skeleton, the AAQ 1 reader, snapshot rules, modes, paths, the tasklist parser, `read-export`, the cross-codec test |
| | 2 | `tank` | `#decided-asap-companion-2026-12-07` | the Lua copy, the wasmoon sim, the procedural art, the bundled page |
| | 3 | `shell` | `#decided-asap-companion-2026-12-07` | Electron main, viewer, tray, status panel, poller, the preload allowlist, the headless smoke from an `app.asar` |
| | 4 | `screensaver` | `#decided-asap-companion-2026-12-07` | the `.scr` modes and exit policy, install and remove, the package script, the release job |

(The anchors are in `docs/design/owner-forks.md` unless a path is shown.) Each brief in the args file names its files,
the behaviour, the tests to write red first, and its evidence tier. The lantern track builds the codec last on purpose:
a chained track stops at its first slice that is not done (`.claude/workflows/implement-slices.js:445-448`), and a
slice whose Codex review has not approved after three passes ends partial (line 352), so the byte-exact codec can no
longer keep Keep watch from starting. Both tracks share Appendix B's golden vectors; run B's cross-codec test then
checks the reader against W1's real encoder.

**Verifier claims** (write nothing; headless on this box; 3 per run, 6 in all):
- `lantern` (run A):
  1. Schema 4 and the export: the migration, the read-only rule, the golden vectors byte for byte, a byte comparator
     for keys (read from the code), the two self-test vectors, resident normalisation, and a logout line that the
     verifier's own decoder reads back.
  2. `Sim/Away`: K301's edges, the secret read, the fallback that never opens, once per spell, no baseline open, and
     combat, instance and close rules.
  3. The chrome and the Watch view: ui-style §4 and row 36, exact restore, Settings defaults, and cited stubs.
- `spyglass` (run B):
  1. The reader: the golden vectors, every malformed state (an AAQ:2 line in another frame reads newer), the snapshot
     rules, no execution or writes in the WoW folder, and a preload that exposes exactly its ten calls.
  2. The sim against native Lua, flat Lua memory over 20,000 steps, the local WASM URI, the mode table, and the exit
     policy.
  3. The smoke from an `app.asar` with the app's files kept in its folder, the zip's PE header and fuses, no Blizzard
     file types, the licences, `.pkgmeta`, and the release job's tag-only upload with `GH_TOKEN`.

**After run A (main session):**
- commit each slice under the trailer its report ends with;
- merge `lantern` into main, run `make deploy` from a clean main, and push at once
  (`brief.md#decided-test-latest-build-2026-12-01`);
- update the README's Progress row for W1 and STATE, then launch run B.

**After run B:**
- commit each slice under its trailer, merge `spyglass`, run `make companion-test`, and push;
- run the release workflow once by `workflow_dispatch` on main (a manual run never uploads) and check that both jobs
  build their artifacts, since this repo has had no real GitHub run yet (STATE.md, "Release");
- then push a beta tag (for example `v0.1.0-beta1`), so the release job publishes both zips as a prerelease;
- update the README's Progress row for DC1 and STATE.

`make deploy` runs `make check` in its own tree, so deploy from a clean main (STATE.md, "Deploys").

## 6. Doc updates (exact edits, not applied)

Every gdd.md edit above line 250 replaces text inside one line, so the K-table keeps its lines and `Data/Constants.lua`'s
K1-K70 citations stay valid (`tests/test_constants.lua:70-84`). Run `make check` after applying them.

**gdd.md**
1. Line 141, last cell: "§5's played clock, §6.3's ticker, R1 and R10; idle-progression.md §2.1 (K301)" → "§5's played clock, §6.3's ticker, W1, R1 and W2; idle-progression.md §2.1 (K301); its detection defaults are decided by `owner-forks.md#decided-round3-defaults-2026-12-07`".
2. Line 144: at the end of the second cell add " Amended by `owner-forks.md#decided-asap-companion-2026-12-07`: Keep watch (W1) and the Windows viewer and screensaver (DC1) now ship before R1 (asap-plan.md §1)."; in the third cell, "desktop-companion.md §5;" → "desktop-companion.md §5; asap-plan.md;".
3. Line 173: "From R10 the player may have AFK open the Watch view" → "From W1 the player may have AFK open the Watch view".
4. Line 249 (K70): "(migration 3 → 4, §9)" → "(migration 4 → 5, §9)". Same change in `AzerothAquarium/Data/Constants.lua:321`'s comment: "(migration 3 -> 4)" → "(migration 4 -> 5)".
5. Line 580: "An export string (CBOR, then Gzip, then Base64, with `C_EncodingUtil`: forever-api.md:289; Gzip's CRC-32 is the checksum)" → "An export string in the AAQ format (canonical JSON, then Base64, with an Adler-32 checksum, all pure Lua in `Core/Codec`: asap-plan.md Appendix B)".
6. Line 628: "migrated to account schema 4 (migration 3 → 4: §9)" → "migrated to account schema 5 (migration 4 → 5: §9; W1 took schema 4)".
7. Line 714 (Options): "render mode and cap, verbosity, popups," → "render mode and cap, verbosity, sounds, popups,"; "from R10: idle-progression.md K301" → "from W1: idle-progression.md K301"; the Rung cell "R1" → "W1 (the category, When AFK and Sounds); R1 (the rest)".
8. Line 732: "R1 writes account schema 4, and each other part" → "W1 writes account schema 4 (`settings.afk`, `settings.sound`, `export.seq`, `capture.afk`), R1 writes account schema 5, and each other part".
9. Line 736: "schema = 4," → "schema = 5,".
10. Line 761: `afk = "pause" },  -- the render mode is per character (ui.renderMode); afk, "pause" or "watch", arrives with R10's bump (idle K301)` → `afk = "pause", sound = true },  -- the render mode is per character (ui.renderMode); afk ("pause" or "watch": idle K301) and sound arrive with W1's bump (account 4)`; then insert a new line after it: `  export = { seq = 0 },               -- W1: the AAQ export line's sequence (asap-plan.md Appendix B)`.
11. Line 770: "account (4 at R1, then one bump per rung" → "account (4 at W1, 5 at R1, then one bump per rung"; "(AAQ 1 at the viewer phase: desktop-companion.md; AAQ 2 adds idle's watch block at R10: consolidation.md §4.3)" → "(AAQ 1 from W1: asap-plan.md Appendix B; AAQ 2 adds idle's watch block at R10: consolidation.md §4.3)".
12. Line 772: "**Migration 3 → 4** (`SavedData.accountMigrations[4]`)." → "**Migration 4 → 5** (`SavedData.accountMigrations[5]`)."; and "and schema 3 holds the capture probe's verdict fields (shipped: f4f77b0; `REPO/AzerothAquarium/Core/SavedData.lua:9,53-65`)." → "schema 3 holds the capture probe's verdict fields (shipped: f4f77b0), and schema 4 (W1) holds `settings`, `export.seq` and `capture.afk`."
13. Line 782 (Core row): "SavedData (→ account schema 4)" → "SavedData (→ account schema 5)"; "`Codec` (bloodline ↔ base64, tokens; pure)" → "`Codec` (W1: AAQ's canonical JSON, Base64 and Adler-32; later bloodline ↔ base64 and tokens; pure)". Line 783 (Sim row), New column: add "`Away` (W1: K301's idle state)" before "`Resident`". Line 785 (Adapters row), New column: "`Export` (export strings and the export line)" → "`Export` (W1: the export line; R3: export strings)", and add "`Away` (W1: the AFK flag, presence and evidence)". Line 787 (UI row): "Options" → "Options (W1)".
14. §11: P33's last cell "R1" → "W1 (R1 reuses it)"; P34's "R10" → "W1 records it; W2 sizes the bell (K303)"; P35's "| the R10 build | R10 |" → "| the W1 build | W1 |"; P36's row → "| P36 | Export round trip: does the AAQ 1 line written at logout decode on the PC? W1's in-client self-test checks the encoder first | one logout with the W1 build; `node companion/src/cli/read-export.js` on the pulled file | DC1 |". P37's row stays "R10 (the screensaver door)": the watch log comes with R10.
15. §14 intro: after "R9-R12 name their In, Gate, exit and anchors in the doc their line points to." add " The side rungs W1, DC1, W2 and DC2 name theirs in asap-plan.md §1-§3."
16. §14 R1 *In*: "(K301's AFK pause behind P33: `owner-forks.md#decided-afk-choice-2026-12-07`; the Keep watch choice comes with R10)" → "(K301's AFK pause, read from W1's `Sim/Away`: `owner-forks.md#decided-afk-choice-2026-12-07`; the Keep watch choice ships earlier, in W1)"; "Account schema 4, with migration 3 → 4 and its test." → "Account schema 5 (W1 took 4), with migration 4 → 5 and its test. The export line (W1's `Adapters/Export`) takes its residents from the persistent aquarium and adds grade, weight and name, still AAQ 1."
17. §14 R1 *Gate*: "P33 for the AFK pause (if P33 fails," → "P33, answered by W1's capture, for the AFK pause (if P33 failed,".
18. §14 R1 *Done when*: "holds account schema 4 residents" → "holds account schema 5 residents".
19. §14 R1 *Anchors*: add "`owner-forks.md#decided-round3-defaults-2026-12-07` (K301's presence rule and fallback)," after the afk-choice anchor, and delete "K301's detection rules (the 5-minute presence rule and the 15-minute fallback) and" from the DEFAULT list.
20. §14: insert after R0's block: "**Side rungs before R1: W1 Lantern and DC1 Spyglass** (`owner-forks.md#decided-asap-companion-2026-12-07`; asap-plan.md §2-§3). W1: display-only Keep watch, the export line, the tank window's chrome, account schema 4; gate none (P33 decides whether Keep watch stays offered); done when the owner's capture answers P33, shows Keep watch opening and closing, and its export line decodes on the PC. DC1: the Windows viewer, tray, status panel and `.scr` screensaver on an unsigned beta prerelease; done when the owner reports the checks in asap-plan.md §3.8." Insert after R2's block: "**Side rung after R2: W2 Night Watch** (asap-plan.md §1; idle-progression.md §8)."
21. §14: "**R9-R12 (after v1.0).**" → "**R9-R12.** R9, R11 and R12 come after v1.0; R10 lands once R6 has (asap-plan.md §1)."; the R10 line → "- **R10 Night Watch II:** the night roster and mementos, Night Notes and the six behaviours, courtship reveals and the Keeper's sky, then the screensaver door with the companion's watch log, which comes with R10 (Q4's default, kept by `owner-forks.md#decided-asap-companion-2026-12-07`; idle-progression.md §8). W1 and W2 ship the rest of the Night Watch earlier."

**desktop-companion.md**
1. Line 3: append " Amended 2026-12-07 by `owner-forks.md#decided-asap-companion-2026-12-07`: the build plan is asap-plan.md, and DC1 ships now on Electron, chosen by spike."
2. Line 89: "**Windows only:** WebView2 and the `.scr` contract (ST:7,195)." → "**Windows only** for the screensaver (the `.scr` contract: ST:7,195); the Electron viewer could also run on Linux later (DC2)."
3. Lines 93-94: no change. The watch log still comes with R10 (Q4's default, kept by `owner-forks.md#decided-asap-companion-2026-12-07`).
4. §2.2's diagram (lines 143-149) → this block:
   ```
    addon ──PLAYER_LOGOUT──► WTF/.../SavedVariables/AzerothAquarium.lua  (last line: AzerothAquariumExport)
                                   │ polled every 2 s; read whole after 1.5 s of quiet; never executed
    AzerothAquarium.exe (Electron; "AzerothAquarium.scr" is a hard link to it): modes, windows, tray, poller
      └─ sandboxed page: Canvas 2D renderer + PUC Lua 5.1.5 (wasmoon-lua5.1, WASM) running Core/Sim/Data unchanged
    watch log only (with R10): companion ──► Interface/AddOns/AzerothAquarium_Watch/WatchLog.lua (time only) ──► addon, next login
   ```
5. Lines 151-153: "One versioned line, `AzerothAquariumExport = "!AAQ:1!<base64>"`, built inside `pcall` at `PLAYER_LOGOUT` by `Adapters/Export`, in gdd.md §6.10's export-string format: CBOR, then Gzip for its CRC-32, then Base64, via `C_EncodingUtil`. It is declared last in the TOC (CDC:27,245-246,255-257). **V** (APIs present) / **I**" → "One versioned line, `AzerothAquariumExport = "!AAQ:1!<base64>!<adler32>"`, built inside `pcall` at `PLAYER_LOGOUT` by `Adapters/Export` with the pure `Core/Codec` (asap-plan.md §2.9, Appendix B), declared last in the TOC (CDC:245-246). It needs no `C_EncodingUtil`. **V** (asap-plan.md S2) / **I**"; line 154's payload bullet → "Payload (AAQ 1 as W1 writes it): `v`, `seq`, `savedAt`, `clockOffset`, `addon`, `tank.capacity`, and each resident's item, quality and swim style. Later rungs add fields without a bump: grade, weight and names (R1), the rested pool (R2), chambers and decor (R6)."
6. Line 158: "Watch `SavedVariables/`, wait for 1.5 s of quiet (K402)" → "Poll the file's size and time every 2 s (K404), as Curator's app does every 4 s (curator-standalone-client.md §2), wait for 1.5 s of quiet (K402)".
7. Lines 175-176: "`WS_EX_NOACTIVATE` stops a click from dropping WoW to 30 fps." → "Electron's `focusable: false` (WS_EX_NOACTIVATE) stops a click from dropping WoW to 30 fps [L]."
8. Lines 178-186: "`/p <HWND>` draws a cheap preview as a child window at the parent's DPI." → "`/p` exits at once in DC1, so the preview is blank; DC2 may add a small native launcher that draws a static preview (asap-plan.md S6)."; "through page events plus `GetLastInputInfo`, because WebView2 swallows input" → "through page events plus Electron's `powerMonitor.getSystemIdleTime()` (GetLastInputInfo) [L]"; "so it gets its own WebView2 data folder" → "so it gets its own Electron userData folder".
9. K-table: add "| K404 | Companion poll interval | 2 s, size and modified time (Curator's app: 4 s, curator-standalone-client.md §2) **I** |".
10. §3.2's table: split the row "| Electron / Tauri v2 / Godot | 158.5 MB and no foreign-window embed / a sudo cross-build / 1.28 GB templates (ST:189-191) | No |" into "| **Electron + page + PUC 5.1 WASM** | Packages here with no wine, as a 158.6 MB zip; no foreign-window embed, so no `/p` preview in DC1; its page ran headless here (asap-plan.md S3, S9) | **Chosen** (asap-plan.md §4) |" and "| Tauri v2 / Godot | A sudo cross-build / 1.28 GB templates (ST:190-191) | No |"; the C++ row's "**Recommended** (ST:18,234)" → "Not chosen for DC1 (asap-plan.md §4); a small native launcher may serve DC2's `/p` preview"; the "Native Direct2D + C Lua" row is unchanged. The *Build and ship* bullet (lines 222-226): "The page is not built yet (ST:218,239). The host should cross-build with three user-local downloads, llvm-mingw, the WebView2 headers and the webview source, and no cmake (ST:18,240) **I**. Releases build on GitHub's `windows-2025` runner" → "The page's parts ran here in real Electron (asap-plan.md S9). The app packages on Linux with `@electron/packager` 20.3.1, which edits the exe in pure JS, so there is no wine and no Windows runner (asap-plan.md S3). Releases build in a companion job on ubuntu-latest".
11. §5: "**The viewer.**" → "**The viewer (DC1 Spyglass: asap-plan.md §3).**"; "The desktop side: the host, the page, PUC 5.1 in WASM, the reader, and Canvas 2D with original art. Window mode only." → "The desktop side: the Electron shell, the page, PUC 5.1 in WASM, the reader, Canvas 2D with original art, the tray and the status panel."; under its exit add "The headless Electron smoke passes (asap-plan.md §3.8)." "**The screensaver.**" → "**The screensaver (DC1 Spyglass).**"; "the per-user install, several monitors, the secure desktop, power, and backdrop rotation" → "the per-user install, several monitors and power (the preview, the secure desktop and backdrop rotation move to DC2)"; the exit bullet "The preview works on both monitors, at 100 % and at 150 %." → "The preview is blank in DC1 (DC2 draws it)."
12. §5 watch log, keeping "with R10": "(P37; with R10: `owner-forks.md#decided-companion-order-2026-12-07`)" → "(P37; with R10, a Q4 default that `owner-forks.md#decided-asap-companion-2026-12-07` keeps; R10 now lands once R6 has: asap-plan.md §1)"; "never before that design's in-game Watch view (IDLE:56,392; R10: consolidation.md §4.4)" → "never before that design's in-game door, which W1 (the Watch view) and W2 (its rewards) ship first (IDLE:56,392; R10: consolidation.md §4.4)". "That is R10's account schema bump" stays.
13. §5 Order (lines 332-338) → "**Order (`owner-forks.md#decided-asap-companion-2026-12-07`, amending `#decided-companion-order-2026-12-07`).** W1 (Keep watch, display-only) and DC1 (the viewer and the screensaver) now, before R1. The span probe on your next free evening; the second screen right after R1, if the probe passes. W2 after R2. The watch log with R10, as Q4's default says; R10 now lands once R6 has (asap-plan.md §1). Desktop 3D after you opt in to Art-3, or with original 3D, in DC2 or later. Q4's three attached defaults stand. The study of Curator's app feeds DC1's status panel and polling reader (asap-plan.md §3)."
14. Forks: item 4 "then the time-only watch log comes with R10 (`owner-forks.md#decided-companion-order-2026-12-07`)" → "then the time-only watch log comes with R10 (`owner-forks.md#decided-companion-order-2026-12-07`, kept by `#decided-asap-companion-2026-12-07`; R10 now lands once R6 has: asap-plan.md §1)"; item 6 "B, decided (`owner-forks.md#decided-companion-order-2026-12-07`; §5, Order)" → "as soon as possible (`owner-forks.md#decided-asap-companion-2026-12-07`, amending B): DC1 now (§5, Order)".

**idle-progression.md**
1. Line 3: append "; placement amended by owner-forks.md#decided-asap-companion-2026-12-07 (asap-plan.md)".
2. Lines 62-65 (Summary, Placement) → "The AFK pause and the AFK choice come first, display-only, in W1: Keep watch opens the Watch view, which rings nothing yet, and R1's ticker reads W1's `Sim/Away`. The Night Watch's rewards come in W2, right after R2, with its in-game door. The night roster, notes and courtship join in R10 (Night Watch II) once R6 has landed, and the screensaver door comes with R10 too: the companion's watch log, never before the in-game door (Q4's default: the watch log comes with R10)."
3. Line 178: "It comes with the Watch view (R10). Until then AFK always pauses, and Settings shows no choice that does nothing. If P33 failed, Keep watch is not offered;" → "It comes with the Watch view in W1. Until W2 the view rings no bells, and the lantern's tooltip says Night Watch finds arrive later. If P33 failed, Keep watch is not offered (a follow-up build removes it);".
4. Line 180: "P33, the flag (R1); P35, the view opening on the flag (R10); P34, the AFK logout, which sizes the bell (K303)." → "P33, the flag, and P35, the view opening on the flag (W1); P34, the AFK logout, recorded from W1, which sizes the bell (K303) for W2."
5. Line 304: "-- R10's account schema bump, with migration and test" → "-- W2's account schema bump, with migration and test; claimedThrough arrives with R10's watch log"; line 311: "-- the AFK choice, "pause" or "watch" (K301); the same bump" → "-- the AFK choice, "pause" or "watch" (K301); W1's bump (account 4), beside settings.sound".
6. Line 383 (K301): "The AFK choice, one account-wide setting from R10" → "The AFK choice, one account-wide setting from W1".
7. §8 (lines 399-420) → this text:
   ```
   ## 8. Release placement

   - **W1 "Lantern" (before R1; asap-plan.md §2; `owner-forks.md#decided-asap-companion-2026-12-07`).**
     - *In:* `Sim/Away` (K301's idle state, pure, with the clock injected) and its adapter; the AFK choice in Settings
       (Pause the tank, the default, or Keep watch); the Watch view and its lantern, display-only, so no bells yet;
       "Paused while away"; the P33-P35 evidence in `capture.afk`. Account schema 4.
     - *Gate:* none to build. P33 decides whether Keep watch stays offered: if it fails, a follow-up removes it, and the
       lantern still opens the view by hand (`owner-forks.md#decided-round3-defaults-2026-12-07`).
     - *Done when (client-verified):* the owner's capture answers P33 and shows, with Keep watch chosen, the Watch view
       opening on the AFK flag with no click and closing on movement; he reports that Blizzard's popups and the logout
       countdown draw over it.
   - **R1, amended (`owner-forks.md#decided-afk-choice-2026-12-07`).**
     - R1's 1 Hz ticker (`GDD:882`) reads W1's `Sim/Away` and pauses production, hunger and timers while it reports idle,
       because uncapped AFK production exists from R1 onward.
     - *Gate:* P33, answered by W1's capture; if it failed, the 15-minute fallback.
     - *Done when (client-verified):* a capture shows the played clock and production paused across an `/afk` span, then
       resuming, and running while the owner fishes under `/afk`.
   - **W2: the Night Watch with its in-game door (right after R2).**
     - *In:* `Sim/Idle` (pure, with clock and RNG injected); bells (K303); the night table (K304) with the entries R1 and
       R2 can fill (dreams, and shadows on K110 pages), the rest joining as their rungs land; reflection (K305); the Night
       Log in the Codex journal; the chapter's signals; the login line, folded into R2's ledger. The Watch view starts
       ringing. A schema bump ships with its migration and test, and `tools/pacing.lua` regenerates §1.4.
     - *Depends on:* R1 (Keeper XP) and R2 (the login ledger and the Codex journal).
     - *Gate:* P34, recorded from W1, which sizes the bell (K303).
     - *Done when (client-verified):* the owner opens the Watch view in an inn and rings bells (debug time allowed). The
       capture shows the finds, reflection written and then paid by his next catches, the week's 13th bell finding
       nothing (none carried over), and a `/reload` adding nothing.
   - **R10 Night Watch II, with the screensaver door (once R6 has landed, beside R7).**
     - *In:* night visitors and mementos (the night roster, §2.4); Night Notes and the six behaviours (about 30 lines plus
       Legend tales, shipped in batches); courtship reveals (K309); the Keeper's sky and the Reef's night glow.
     - *In, the screensaver door:* the companion's watch log, which comes with R10 (Q4's default, kept by
       `owner-forks.md#decided-asap-companion-2026-12-07`); the claim, the clamps and the export's watch block (AAQ 2).
       Only the watch log touches progression, and it never ships before the in-game door (W1, W2).
     - A schema bump ships with its migration and test (the night roster's fields and `watch.claimedThrough`).
     - *Depends on:* R4 (behaviours), R5 (courtship) and R6 (visitors and night light).
     - *Gate:* the night roster's five re-picked visitors and mementos in `Data/`, each citing its wow-assets.md row; P3,
       P4, P6; P37 and P36 for the screensaver door.
     - *Done when (client-verified):*
       - a watch brings a night visitor and its memento, a Night Note whose behaviour the live tank then plays at server
         night, and a courtship reveal;
       - with WoW closed, a screensaver session followed by a login shows its bells in the login line; a re-copied watch
         log claims nothing; a row outside (`lastLogout`, login] is dropped.
   - **Anchors.** Commits may cite `owner-forks.md#decided-screensaver-idle-2026-12-01` and
     `owner-forks.md#decided-away-2026-12-01`; `owner-forks.md#decided-afk-choice-2026-12-07` for the AFK pause and the
     choice itself; `owner-forks.md#decided-round3-defaults-2026-12-07` for the choice's default and the detection rules
     (the 5-minute presence rule, the 15-minute fallback, one account-wide setting, no rest-area gate, no Keep watch if
     P33 fails); `owner-forks.md#decided-asap-companion-2026-12-07` for the placement of W1, W2 and R10; and
     `owner-forks.md#decided-companion-order-2026-12-07` for Q4's default that the watch log comes with R10. Every other
     mechanic in this file is DEFAULT until the owner rules.
   ```
8. Forks, item 2: after "Pause is the default (§2.1)." add "(decided: `owner-forks.md#decided-round3-defaults-2026-12-07`)".
9. §4.4's probe table (lines 321-325): P33's last cell "R1 (K301)" → "W1 (R1 reuses it; K301)"; P34's "R10 (K303)" →
   "W1 records it; W2 (K303)"; P35's "| the R10 build | R10 |" → "| the W1 build | W1 |"; P36's question "Does
   `C_EncodingUtil`'s output decode on the PC: Gzip, CBOR, and one long line?" → "Does the AAQ 1 line written at logout
   decode on the PC?" and its last cell "the viewer" → "DC1". P37's row stays "R10, the screensaver door".

**consolidation.md**
1. §3.8, end of D52: add "**Amended 2026-12-07** by `owner-forks.md#decided-asap-companion-2026-12-07`: W1 (Keep watch, display-only) and DC1 (the viewer and screensaver) ship before R1; asap-plan.md sequences the rest."
2. §4.1 *New codes*: add "K404 companion poll interval: 2 s (asap-plan.md §3.2)."
3. §4.2: P33 "R1" → "W1 (R1 reuses it)"; P34 "R10" → "W1 (records); W2 (bell size)"; P35 "R10" → "W1"; P36 "export round trip: does `C_EncodingUtil`'s output (Gzip, CBOR, one long line) decode on the PC? | the viewer phase" → "export round trip: does the AAQ 1 line written at logout decode on the PC? | DC1". P37 stays "R10 (the screensaver door)".
4. §4.3: the account-4 row → "| | 4 | W1: `settings.afk`, `settings.sound`, `export.seq`, `capture.afk` (asap-plan.md §2.8) | next |"; insert "| | 5 | R1's persistent tank: the parts of gdd §9's sketch that R1 writes, among them `rested` and the Codex's species and pages, without `tidemarks`, talents or `settings.render`; every other part arrives with its rung's bump below. Migration 4 → 5 seeds K70 from `capture.catches` | |"; "5 and on" → "6 and on", listing W2 (`watch`) after R2 and R10 (the night roster's fields and the watch log's claim) after R6, and dropping "R10 (`watch`, `settings.afk`)"; the AAQ 1 row → "AAQ 1 | asap-plan.md Appendix B | W1 writes it, DC1 reads it". The AAQ 2 row ("R10's screensaver door") and the watch log's "R10" stay.
5. §4.4: insert after R0 "| W1 | Lantern (side rung) | display-only Keep watch, the AAQ 1 export line, the tank window's chrome (ui-style M1-M3, M7); account schema 4 (asap-plan.md §2) |" and "| DC1 | Spyglass (side rung) | the Windows companion: viewer, tray, status panel, `.scr` screensaver; an unsigned beta prerelease (asap-plan.md §3) |"; append to R1's row "; account schema 5; reuses W1's `Sim/Away` and export line"; insert after R2 "| W2 | Night Watch (side rung) | `Sim/Idle`: bells, reflection, dreams, shadows, the Night Log and login line |"; R10's row → "| R10 | Night Watch II | the night roster and mementos, Night Notes and behaviours, courtship reveals, the sky; then the screensaver door with the watch log (AAQ 2's watch block, `WatchLog.lua`, the claim and clamps: P37), which comes with R10 by Q4's default; once R6 has landed |"; the side-track row → "| side track | the companion | DC1 now; the span probe on a free evening; the second screen after R1, if it passes; DC2 after DC1; the watch log with R10; desktop 3D after the owner opts in to Art-3, or with original 3D (`owner-forks.md#decided-asap-companion-2026-12-07`) |". Under *Renumbering*, add "asap-plan: W1, W2, DC1 and DC2 are side rungs, not R numbers (not D numbers either, which name this file's decisions); R10 keeps its number for Night Watch II and the watch log."

**ui-style.md**
1. §8's table: M1 "now (bug)" → "W1 (bug)"; M2 and M3 "now" → "W1"; M7 "with Keeper's Path" → "W1 (behind the Sounds setting)".
2. Row 36's art cell: "its tooltip (row 13) carries the week's bells, the pity and the AFK choice" → "its tooltip (row 13) carries the AFK choice, and from W2 the week's bells and the pity".
3. §3, *Options* list: add "- When AFK (dropdown: Pause the tank or Keep watch; W1);".

**Elsewhere**
1. `docs/design/README.md` index: add "- `asap-plan.md`: the build plan for Keep watch (W1) and the standalone client (DC1) ahead of v1.0, under `owner-forks.md#decided-asap-companion-2026-12-07`."
2. `STATE.md`: "Next build rung: R1 ..." → "Next: W1 Lantern (implement-slices run A), then DC1 Spyglass (run B, from main with W1 merged), per asap-plan.md §5; R1 after the fishing capture, at account schema 5"; delete the answered "Open owner question: should a display-only Keep watch ship right after R1".
3. `README.md` Progress: rows for W1 ("Keep watch: let the tank fill your screen while you are away") and DC1 ("Desktop tank and screensaver for Windows"), each with its status, in the commit that lands it (`brief.md#decided-readme-status-2026-12-01`).

## 7. Risks

| Risk | Mitigation |
|---|---|
| P33 fails: the flag is secret or never set | The view opens only on a plain flag; fallback only pauses; one switch and a follow-up remove Keep watch (§2.10) |
| The Watch view misbehaves in the client: size, popups, Escape (P35) | Records in `capture.afk`; the owner's report; the window restores its exact layout |
| Electron as a screensaver on the secure ScreenSaver desktop | The owner's PC has it off (`ScreenSaverIsSecure` 0: screensaver-tech.md §1); its own userData per mode; checked in DC2 |
| Hard link refused (not NTFS, a synced folder, no write access) | Nothing is made or changed; Status says to move the app under `%LOCALAPPDATA%\Programs` ([supported disks](#supported-disks-2026-12-24)) |
| `InstallScreenSaver` gets a quoted path, because Node quotes an argument with a space and the verb passes `%l` unquoted [I] | One verbatim argument string (`windowsVerbatimArguments`), as the verb runs it; a unit test pins the exact command line; checked by the owner's "Use as screensaver" step (§3.8) |
| `SCRNSAVE.EXE` holds an 8.3 short path, so "Remove screensaver" misses a selected copy [I] | Resolve and case-fold both paths. Require matching file identities before reporting this copy as selected. Stop on disagreement. The Windows choice and the file must stay unchanged until the player switches (§3.8). |
| A 158.6 MB unsigned download meets SmartScreen | README-FIRST's steps; SignPath and the Store in DC2 |
| WSLg shows a test window on the owner's screen | Every Electron run here unsets DISPLAY and WAYLAND_DISPLAY and uses the headless platform (a binding line in the args) |
| A fresh Lua table per frame through wasmoon's proxies grows the Lua heap without bound (S10) | One table made once and read with `$detach`, or a packed string; a test keeps Lua memory under 2 MB over 20,000 steps; a verifier re-checks it |
| One odd resident (a secret quality, a fractional item) breaks or freezes the export | The export normalises or skips it, so the line stays readable and `seq` advances (§2.9) |
| The release job's first real run fails on the beta tag | One `workflow_dispatch` run on main first (§5), and the zip is always kept as a run artifact |
| Packager's 0.9 GB peak beside a 2.3 GB WoW client | One run and one track at a time; nothing else heavy beside it |
| The two tracks drift on the export format | Shared golden vectors in both briefs; run B's cross-codec test against W1's real encoder; P36 on a real save |

## Owner questions

None. Heads-ups that need no answer:
- **A public beta prerelease.** DC1 reaches you on a public GitHub prerelease with both zips. The README keeps its "not
  ready to download" notice, which already says test builds may appear there first.
- **Your next session gets a few AFK steps** (§2.6), shown by `/aquarium checklist`, beside the fishing steps.
- **After you try the companion,** tell us the desktop checks in §3.8.
- **SignPath later.** The SignPath Foundation application (Q4's default) needs your GitHub account when DC2 signs builds.
- **The watch log stays with R10,** as your Q4 default says and the ASAP decision kept. So the screensaver in DC1 is a
  viewer and earns nothing until then. Moving the watch log earlier (it could follow W2) would take your word.

## Appendix A: spike evidence (WSL-verified unless marked)

All scripts are in `SPK/scripts/`, and every output is in `SPK/logs/`. Host: Atman, WSL2, 7.4 GiB, 16 vCPU, Node 26.3.1,
npm 11.16.0, gcc 13.3; no cmake, mingw, clang, zig, emcc, wine or zip. `Wow.exe` was running at about 2.3 GB
(`logs/00-env.txt`).

- **S1. Lua 5.1 under Node** (`logs/02-lua-node.txt`, `logs/03-wasmoon-allpure.txt`).
  - Command: `tools/lua51/bin/lua scripts/native-run.lua <repo> scripts/motion-harness.lua`, then
    `node scripts/wasmoon-run.js dl/wasmoon/node_modules <repo> scripts/motion-harness.lua`.
  - wasmoon-lua5.1 1.18.13 (MIT, LICENSE shipped; its WASM is 206,406 bytes) loaded Init, Util, Motion, Tank,
    ModelCandidates, Catalog and Visuals unchanged. After 900 steps the six swimmers' x, y, z and facing equal native
    Lua 5.1's to 17 digits. `Visuals.Resolve` gives the same bodies, and `Visuals.Check` reports 0 problems. The only
    difference is `("%d"):format(2^31)`: 2147483648 native against 2147483647 in WASM, a known rule.
  - Timing: VM 48.6 ms; harness 35 ms; 1,800 frames with 48 swimmers at 0.0938 ms a frame.
  - All 16 pure files (196,053 bytes) load whole, one `loadstring` each.
- **S2. Export codec** (`logs/04-export-codec.txt`, `logs/17-aaq1-vectors.txt`).
  - A pure Lua 5.1 prototype wrote a 12-fish line of 1,344 bytes (994 bytes of JSON) and a 123-resident line of 12,228
    bytes (9,159 bytes of JSON), both encoded in 3.9 ms native.
  - Node decoded both. A file cut at 3,000 bytes was rejected (no complete line), and one flipped Base64 byte was
    rejected by the checksum.
  - The reference encoder `scripts/aaq1-reference.lua` produced Appendix B's vectors, and Node decoded all three with
    the checksum ok.
- **S3. Electron packaging on Linux** (`logs/05-electron-packager.txt`, `logs/06-electron-output.txt`, `logs/07-electron-zip.txt`).
  - Command: `node .../@electron/packager/bin/electron-packager.mjs scripts/electron-app AzerothAquarium --platform=win32 --arch=x64 --electron-version=45.6.1 --out=out/electron --overwrite --asar`.
  - Exit 0 in 23.5 s, peak RSS 883,352 KiB (about 0.9 GB).
  - It downloaded `electron-v45.6.1-win32-x64.zip` (158,652,403 bytes, cached in `~/.cache/electron/`). The output
    folder is 358 MiB, with a 250,807,296-byte `AzerothAquarium.exe` (PE32+ x86-64 GUI).
  - Packager 20.3.1 edits the version resources and embeds the asar integrity hash with resedit 2.0.3, in pure JS: no
    wine and no rcedit (`dist/win32.js`, `dist/resedit.js`).
  - The deflate zip (`python3 -m zipfile -c`) is 158,571,996 bytes: 76 entries, 375.0 MB unpacked.
- **S4. Fuses** (`logs/15-electron-fuses.txt`). `@electron/fuses` 2.1.3 flipped RunAsNode, the NODE_OPTIONS and inspect
  flags off, and OnlyLoadAppFromAsar, asar integrity and cookie encryption on, in pure JS. They read back as set.
- **S5. The `.scr`** (`logs/08-electron-scr.txt`, `logs/09-electron-scr-interop.txt`).
  - A hard link `Azeroth Aquarium.scr` → the same PE (machine 0x8664, PE32+, subsystem 2).
  - *Interop-observed, unplanned:* a run meant for Electron's node mode did not get its environment variable across
    WSL interop. So the binary started its browser process on Windows for about a second and ran the spike's `main.js`,
    which creates no window. It printed `{"mode":"settings"}` (the mode chosen from the `.scr` extension), logged a
    GPU-process launch error 18 (likely the `\\wsl.localhost` path), and exited 0.
  - No other Windows binary was started.
- **S6. The llvm-mingw route** (`logs/11-llvm-mingw-download.txt`, `logs/12-webview-sources.txt`, `logs/13-mingw-build.txt`).
  - `llvm-mingw-20261202-ucrt-ubuntu-22.04-x86_64.tar.xz` is 84,052,328 bytes, downloaded in 5.6 s and 621 MiB
    unpacked (clang 23.1.7). Root was not needed.
  - A `.scr`-shaped Win32 C program built in 0.62 s: 58,880 bytes.
  - `webview/webview` f244320 with the WebView2 SDK 1.0.4370.26 headers (a 9,829,410-byte nupkg) built its example in
    2.48 s: 1,556,480 bytes (845,824 stripped), peak RSS 206,960 KiB, importing only system DLLs and the UCRT. MinGW needs
    the repo's `compatibility/mingw/include` for `EventToken.h`.
  - All of it was deleted after measuring.
- **S7. Neutralino** v6.11.0: an 8,030,897-byte zip with `neutralino-win_x64.exe` at 2,455,040 bytes (PE32+ GUI). The
  release zip has no licence file; the repo's says MIT for the core. Not exercised further; deleted.
- **S8. emsdk** 7.0.3's `wasm-binaries.tar.xz` is 307,155,708 bytes (HEAD request only; not downloaded).
- **S9. The real Electron page, headless** (`logs/16-electron-headless.txt`).
  - Command: `env -u DISPLAY -u WAYLAND_DISPLAY -u XDG_SESSION_TYPE electron --ozone-platform=headless --no-sandbox --disable-gpu scripts/electron-headless`,
    with Electron 45.6.1's Linux build (124,250,018-byte zip, 275 MiB unpacked). With no display reachable, nothing could
    appear on the owner's screen.
  - The page: a custom `app://` protocol, CSP `default-src 'self'; script-src 'self' 'wasm-unsafe-eval'`, sandbox and
    context isolation, and wasmoon given a local `customWasmUri`.
  - Result: Init, Util, Motion and Tank ran 900 steps, and the first swimmer ended at x 0.75836179174950591, y
    0.66365781935483081, native's values. A canvas pixel read back #FFD200. 98 ms in the page; 0.73 s wall; peak RSS
    153,728 KiB; every request was `app://`.
  - Findings:
    - (a) wasmoon's page build fetches its WASM from unpkg.com unless given `customWasmUri`;
    - (b) its ESM build imports lodash and `node:` modules, so the page needs esbuild 0.28.2 (12 MiB installed) with
      `--alias:lodash=<a three-line shim>` and `--external:node:*`;
    - (c) a request filter must allow the protocol handler's own `file://` fetches.
- **S10. wasmoon's table proxies** (`CRT/s1-leak.txt`, `CRT/s1-transfer.txt`; re-run in `REV/logs/s10-leak.txt`).
  Scripts: `CRT/scripts/wasmoon-leak.js` and `wasmoon-leak2.js`, 48 midwater swimmers stepped by `Sim/Motion` in Node.
  - A fresh 192-number table returned to JS each frame: 97,701 KB of Lua heap (`collectgarbage("count")`) and 200 MiB
    RSS after 20,000 frames; 272,009 KB and 423 MiB after 54,000, growing linearly. Every proxy stays "Alive".
  - One table made once and read with `$detach(0)` (`DictType.Array`; the array keeps Lua's 1-based indices, so index 0
    is empty): 0.41-0.45 ms a frame, Lua heap 108-144 KB.
  - A packed string (`%.17g` per number): 0.146-0.163 ms a frame, Lua heap 100-112 KB.
  - A multi-return (`unpack`) reaches JS as its first value only.
  - The cause, read in `dist/index.js`: `getTable` takes a registry reference with `luaL_ref` (line 414) that only
    `$destroy()` releases (lines 343-345); neither `dist/index.js` nor `dist/index.mjs` uses `FinalizationRegistry`.
- **S11. `node --test` on Node 26.3.1** (`REV/logs/s11-node-test.txt`). With two test files, one skipped test and a
  helper: `node --test test/` fails ("Cannot find module .../test", 1 failed test); the quoted glob
  `"test/**/*.test.js"` runs 2 passing and 1 skipped, subfolders included; a bare `node --test` also runs the helper as
  a test.
- **S12. Collation** (`CRT/collate.txt`, `CRT/scripts/collate.lua`). `locale -a` lists only C, C.utf8 and POSIX. In
  each, Lua 5.1's default `table.sort` (`<`) orders `capacity`, `_x`, `Zed` exactly as a byte comparator does
  (`Zed,_x,capacity`), and `en_US.UTF-8` cannot be set. So no test here can tell a `<` sort from a byte sort.
- **S13. The page from an `app.asar`** (`CRT/s9-asar.txt`). S9's page, packed with `@electron/asar` 4.3.4 (the version
  packager 20.3.1 installs), ran headless with the same digest and pixel: 2.14 s wall, peak RSS 153,568 KiB.
- **The critic's re-runs** (`CRT/NOTES.txt`). A write-nothing critic re-ran S1, S2 (an independent Python codec), S3
  (8.15 s with a warm cache, peak RSS 857,656 KiB), S4 and S9 on this box and matched them.
- **Cleanup** (`logs/18-cleanup.txt`). Deleted llvm-mingw, the webview and WebView2 sources, Neutralino, the packaged
  output and the extracted Linux Electron. Kept the two Electron 45.6.1 zips in `~/.cache/electron/` (282.9 MB in all),
  because the companion's package and smoke steps use them. Kept the small npm spike folders (20 MiB).

## Appendix B: AAQ 1, the export line's format

- **Variable:** `AzerothAquariumExport`, account-wide, declared last in `## SavedVariables`.
- **Frame:** `"!AAQ:1!" .. base64(json) .. "!" .. adler32(json)`.
  - Base64 is standard, with `+` `/` and `=` padding.
  - The Adler-32 covers the JSON bytes and is written as 8 lowercase hex digits: `("%04x%04x"):format(b, a)`.
- **The companion's reading order:**
  1. the line that starts with `AzerothAquariumExport` (none: missing);
  2. `^AzerothAquariumExport = "!AAQ:(\d+)!` at its start (no match: torn). N > 1 is "newer" whatever follows, so AAQ 2
     may change the frame and still read as "update the companion", never as damaged;
  3. only for AAQ 1, the whole line pattern `^AzerothAquariumExport = "(!AAQ:(\d+)!([A-Za-z0-9+/=]*)!([0-9a-f]{8}))"\r?$`
     (no match: torn), then Base64, the Adler-32, JSON and the v1 shape.
- **JSON** (canonical, so the bytes are exact):
  - Objects have their keys sorted by byte value, compared with `string.byte`.
  - A table whose keys are exactly 1..n is an array, and an empty table is `[]`. Object keys are strings.
  - Numbers are integers only, written with `%.0f`.
  - Strings escape `"` and `\`, write `\b \f \n \r \t` for those bytes and `\u00XX` for other control bytes, and copy
    every other byte raw (UTF-8 passes through).
  - Booleans are `true` and `false`. `nil` fields are left out.
  - The encoder raises on anything else: a function, a non-integer, NaN or infinity, a non-string object key, or a mixed
    table.
- **Payload v1:** `{ v = 1, seq, savedAt, clockOffset, addon, tank = { capacity }, residents = { { item, q, style }, ... } }`;
  later fields are additive.
- **Resident normalisation** (the writer's side, §2.9): `item` a whole number above 0, else the swimmer is skipped;
  `q = math.floor(tonumber(quality) or 1)` clamped to 0-5; `style` a string, else `midwater`.
- **Golden vectors** (`SPK/scripts/aaq1-reference.lua` on Lua 5.1; decoded in Node: `SPK/logs/17-aaq1-vectors.txt`;
  re-derived by the critic's independent Python codec: `CRT/aaq1-check.txt`). The client self-test checks G2
  (`codec.aaq1`) and G3 (`codec.aaq1.g3`):

G1, an empty tank: `{ v = 1, seq = 1, savedAt = 1795000000, clockOffset = 0, addon = "dev", tank = { capacity = 12 }, residents = {} }`
```
!AAQ:1!eyJhZGRvbiI6ImRldiIsImNsb2NrT2Zmc2V0IjowLCJyZXNpZGVudHMiOltdLCJzYXZlZEF0IjoxNzk1MDAwMDAwLCJzZXEiOjEsInRhbmsiOnsiY2FwYWNpdHkiOjEyfSwidiI6MX0=!b84d1fdc
```

G2, two fish: `{ v = 1, seq = 7, savedAt = 1795000123, clockOffset = -3, addon = "v0.1.0-beta1", tank = { capacity = 12 }, residents = { { item = 6291, q = 1, style = "midwater" }, { item = 6358, q = 2, style = "darter" } } }`
```
!AAQ:1!eyJhZGRvbiI6InYwLjEuMC1iZXRhMSIsImNsb2NrT2Zmc2V0IjotMywicmVzaWRlbnRzIjpbeyJpdGVtIjo2MjkxLCJxIjoxLCJzdHlsZSI6Im1pZHdhdGVyIn0seyJpdGVtIjo2MzU4LCJxIjoyLCJzdHlsZSI6ImRhcnRlciJ9XSwic2F2ZWRBdCI6MTc5NTAwMDEyMywic2VxIjo3LCJ0YW5rIjp7ImNhcGFjaXR5IjoxMn0sInYiOjF9!66d8390a
```

G3, escapes and numbers past 2^31: `{ v = 1, seq = 4294967296, savedAt = 2147483648, clockOffset = -2147483649, addon = "q\"\\\n\t\1/é", tank = { capacity = 12, _x = true, Zed = false }, residents = {} }`
(the `é` is the UTF-8 bytes C3 A9; the sorted keys come out `Zed`, `_x`, `capacity`)
```
!AAQ:1!eyJhZGRvbiI6InFcIlxcXG5cdFx1MDAwMS/DqSIsImNsb2NrT2Zmc2V0IjotMjE0NzQ4MzY0OSwicmVzaWRlbnRzIjpbXSwic2F2ZWRBdCI6MjE0NzQ4MzY0OCwic2VxIjo0Mjk0OTY3Mjk2LCJ0YW5rIjp7IlplZCI6ZmFsc2UsIl94Ijp0cnVlLCJjYXBhY2l0eSI6MTJ9LCJ2IjoxfQ==!627c3033
```
