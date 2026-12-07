# Client captures

SavedVariables files the real Forever client wrote with the probe build (`make captures`). They are
**client-verified** evidence. Load them as data only (`tools/capture-report.lua` loads them in an
empty environment). No other player's names are recorded.

| File | Client | What it shows |
|---|---|---|
| `capture-20261201-043743-1.lua` | 1.60.1.71139 | About 62 min of tailoring and enchanting, no fishing (0 loot windows). It confirms: every probed API exists; every event registers; the hybrid-look widgets exist; Fishing reads 1/75 via GetProfessions; own UNIT_SPELLCAST_SENT/SUCCEEDED spellIDs are plain; CHAT_MSG_SKILL text is readable; own-loot detection by GUID works (95/95); item links use the `\|cnIQ2:` quality tag, not `\|cffRRGGBB`. |
| `capture-20261207-161832-1.lua` | 1.60.1.71309 | 15 sessions with build 08a1a0c (account schema 3), no fishing (Fishing still 1/75). It holds 343 loot windows from mobs and a few objects (335 with auto-loot). It confirms: the addon logged no Lua error (capture.errors is empty); every module boots and the login self-test passes 6/6; Catch confirmed none of the 343 windows as a catch, and none read IsFishingLoot true; money slots name their loot source (564 of 564, the creature); LOOT_READY usually fires twice in a window (311 of 343; once in 25, three or more times in 7), and LOOT_CLOSED twice in 242 (once in 97, never in 1); the client build moved from 71139 to 71309. |
