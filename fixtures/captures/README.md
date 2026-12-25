# Client captures

SavedVariables files the real Forever client wrote with the probe build (`make captures`). They are
**client-verified** evidence. Load them as data only (`tools/capture-report.lua` loads them in an
empty environment). No other player's names are recorded.

| File | Client | What it shows |
|---|---|---|
| `capture-20261201-043743-1.lua` | 1.60.1.71139 | About 62 min of tailoring and enchanting, no fishing (0 loot windows). It confirms: every probed API exists; every event registers; the hybrid-look widgets exist; Fishing reads 1/75 via GetProfessions; own UNIT_SPELLCAST_SENT/SUCCEEDED spellIDs are plain; CHAT_MSG_SKILL text is readable; own-loot detection by GUID works (95/95); item links use the `\|cnIQ2:` quality tag, not `\|cffRRGGBB`. |
| `capture-20261207-161832-1.lua` | 1.60.1.71309 | 15 sessions with build 08a1a0c (account schema 3), no fishing (Fishing still 1/75). It holds 343 loot windows from mobs and a few objects (335 with auto-loot). It confirms: the addon logged no Lua error (capture.errors is empty); every module boots and the login self-test passes 6/6; Catch confirmed none of the 343 windows as a catch, and none read IsFishingLoot true; money slots name their loot source (564 of 564, the creature); LOOT_READY usually fires twice in a window (311 of 343; once in 25, three or more times in 7), and LOOT_CLOSED twice in 242 (once in 97, never in 1); the client build moved from 71139 to 71309. |
| `capture-20261210-190730-1.lua` | 1.60.1.71346 | The deployed build, 8b905a8 (account schema 3), at session 39 (the counter runs from the first test build); still no fishing (Fishing 1/75). The log's cap keeps the last 400 loot windows (sessions 35-39, 12-09 and 12-10), from mobs, chests and opened items. It confirms: no addon Lua error logged, and the login self-test passes 6/6; Catch confirmed none of the 400 windows, and none read IsFishingLoot true; a replay gives 0 MISMATCH. New facts: LOOT_OPENED can come with no LOOT_READY at all (5 windows); a window's first read can list zero slots (15 windows), and in two of them (38.13, 38.28) the loot came in a repeated LOOT_READY about 1 s later; a chest's money slot names the chest, a GameObject (13 of 692 money slots; the rest name a creature). |

## Keep watch on December 16–17, 2026

**Client-verified** in six private Forever 1.60.1.71427 saves, sessions 61–66. All used
schema 4 with **Pause the tank** selected, capture enabled and zero recorded addon errors.
The latest save includes the earlier AFK history. It has 73 records in all.

Session 64 added 144 loot windows. Session 65 retained those same windows. Session 66
added seven. None of the 151 recorded a positive fishing flag or a catch verdict.
**Stub-verified** replays for sessions 64–66 each returned 400 NO-VERDICT windows and
zero mismatches. The windows overlap across saves. Count each window only once.

- **P33, partial.** All 57 player AFK reads were plain booleans and agreed with
  `IsChatAFK()`. All six logins recorded `autoClearAFK=1`. A player flag event reported AFK
  353.6 seconds after movement. The next login began AFK. The timer checked again after
  300.022 seconds and the addon entered Away. In session 63 the flag first read true
  210.118 seconds after login. The timer confirmed it and the addon entered Away
  at 300.008 seconds. All three transitions used the trusted flag.
  The saves cannot distinguish manual from automatic AFK or show what cleared it.
- **P34, partial.** The second session recorded camping while away and resting, then
  logout 20.302 seconds later while still away. Session 63 ended while away and outside
  a resting area, 714.364 seconds after Away began. The cause of each logout is unknown.
- **P35, open.** No save contains a Watch open or close. The countdown's visibility
  above the tank still needs a player report.
- **P36, empty tank.** Each login passed 8 of 8 checks, including `codec.aaq1` and
  `codec.aaq1.g3`. The saved export sequence advanced from 1 to 6. **WSL-verified**
  with Spyglass's `companion/src/cli/read-export.js`. All six AAQ 1 lines decoded with the
  matching sequence and zero residents. A populated tank still needs a fishing session.

## December 22, 2026

**Client-verified** in one private Forever 1.60.1.71542 save. The session
counter was 80. Account schema 4, capture enabled, eight quick login checks
passed and no recorded addon errors. The save contained no catches. None
of the 400 retained loot windows showed a positive fishing flag or a catch
verdict. **Stub-verified** replay returned 400 NO-VERDICT. These windows
may overlap earlier saves.

- **P33, partial.** The AFK buffer retained 197 player flag readings.
  All 25 plain booleans agreed with chat. The other 172 were recorded as
  `<secret>`, including 136 with combat lockdown reported false.
  These records cannot establish why the flag was hidden. The buffer
  also recorded entering and leaving Away on the trusted flag.
- **P34 and P35, open.** A logout record does not establish its cause.
  The retained records contain no Watch opening or closing.
- **P36, partial.** The saved export count and the line decoded in WSL
  both showed sequence 19. The tank was empty. This single save cannot
  establish that the sequence advanced across the two checklist stops.
