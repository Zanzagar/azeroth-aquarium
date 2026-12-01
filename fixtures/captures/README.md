# Client captures

SavedVariables files the real Forever client wrote with the probe build (`make captures`). They are
**client-verified** evidence. Load them as data only (`tools/capture-report.lua` loads them in an
empty environment). No other player's names are recorded.

| File | Client | What it shows |
|---|---|---|
| `capture-20261201-043743-1.lua` | 1.60.1.71139 | About 62 min of tailoring and enchanting, no fishing (0 loot windows). It confirms: every probed API exists; every event registers; the hybrid-look widgets exist; Fishing reads 1/75 via GetProfessions; own UNIT_SPELLCAST_SENT/SUCCEEDED spellIDs are plain; CHAT_MSG_SKILL text is readable; own-loot detection by GUID works (95/95); item links use the `\|cnIQ2:` quality tag, not `\|cffRRGGBB`. |
