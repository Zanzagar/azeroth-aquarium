# Instance signals: what a passive addon can see in Forever dungeons and raids

Date: 2026-12-01 · Status: research

## Summary

- **Detecting that you are in an instance is solved.** Inside a party instance, `IsInInstance()` and all 11 returns of `GetInstanceInfo()` came back plain: idle, in trash combat and in a boss fight. Key on the 8th return, `instanceID`, which DBM and Curator treat as Map.ID (e.g. 2970 The Drowned City); no value was recorded. This answers GDD probe P18, on ForeverAPI's probe (build 70862), not yet on ours. **V** (plain), **L** (= Map.ID) (§2)
- **Entering a dungeon turns on the `Map` addon restriction until you leave.** A boss fight adds `Encounter`, and `Chat` was only ever seen during boss fights. `ADDON_RESTRICTION_STATE_CHANGED` and `C_RestrictedActions` report all of them. **V** (§1)
- **ENCOUNTER_START and ENCOUNTER_END fire and are readable.** Each fired 26 times. Every ENCOUNTER_END arrived as `n,s,n,n,n,t`, so `success` was never secret. Our docs say "success can be secret", but that comes from Curator's defensive guard, not from an observation. The inner fields of `encounterUnitStatus` have not been seen. Party instances only; no raid was probed. **V** (§3)
- **BOSS_KILL never fired: 0 times against 26 ENCOUNTER_ENDs**, at least three of which were kills (XP and reputation followed each traced one). Blizzard's boss banner, which Forever loads, still listens for it. Don't depend on it. **V/I** (§3)
- **Who died is hidden inside instances.** `PARTY_KILL` and `UNIT_DIED` GUIDs were secret at boss deaths, and enemy `UnitGUID` and `UnitName` were secret in every party situation. `UnitCreatureID` failed, and the combat log cannot be registered. So the GDD's fallback, borrowed from My Aquarium (loot your dead target), cannot work in Forever dungeons. **V/I** (§4)
- **What follows a boss death is readable.** Within 40 ms of ENCOUNTER_END come 5–6 `CRITERIA_UPDATE`s, a plain XP chat line, a plain reputation line and `UPDATE_FACTION`. Boss yells during the pull were secret. **V** (§3.2)
- **Encounter IDs come from the DungeonEncounter DB2** (376 rows at 71139). That includes all six Drowned City bosses (3474–3476, 3478, 3479 and 3511), but one boss can have up to three IDs: Blackfathom's Aku'mai is 2910, 2891 or 2767. DBM's comment says 2910 is Forever's. Key each relic on the whole set; the probe settles which ID fires. **V/L** (§3.3)
- **Raids are unconfirmed.** No raid was probed. Map and DungeonEncounter have no rows for Hyjal Summit (2981) or Barrow Deeps (3052), and wago has no JournalEncounter table for 71139. **V** (absence) (§3.4)
- **Loot stays readable in instances.** `CHAT_MSG_LOOT` has no chat-lockdown flag, and `IsFishingLoot()` and `GetNumLootItems()` came back plain in party instances. A fishing window inside a dungeon should be detectable, but nobody has captured one. **V/I** (§5)
- **Legacy Challenges are account-wide achievements.** Blizzard's Forever UI drives them with `ACHIEVEMENT_EARNED`, `CRITERIA_UPDATE` and `GetAchievementCriteriaInfo`. "Experienced Spelunker" has one boss-kill criterion per dungeon, including The Drowned City (creature 260243). Both row sets carry the account flag `0x20000`. **V** (DB2, UI source); live values **I** (§7)
- **Boss-kill statistics exist** in category 14821, for example 6137 "Aku'mai kills" and 63574 "Nanaya Kills". Alongside them sit "Total 5-player dungeons entered" (932) and "Fish caught" (1518). The client export has no stat row for The Drowned City, Krol'dok or Blackmaw. `GetStatistic` has never been called with an argument by any probe. **V/I** (§8)
- **Lockout APIs reach back one reset only.** `GetSavedInstanceInfo` (14 returns) covers saved lockouts. `GetInstanceLockTimeRemainingEncounter(i)` gives `isKilled` for the current run, and its return types came back plain. **V** (§8)
- **Reputation and quests are plain.** `C_Reputation.GetFactionDataByID` returned plain tables in combat; `GetFactionInfoByID` doesn't exist in Forever. `QUEST_TURNED_IN` was plain 53/53, and `C_QuestLog.GetAllCompletedQuestIDs()` returned 326+ IDs. Avoid the faction payload of `COMBAT_TEXT_UPDATE`, which is secret. **V** (§6)
- **Recommended stack:** `GetInstanceInfo` for where, `ENCOUNTER_END` with `success == 1` behind `issecretvalue` for kills, and `isKilled` plus a statistic or criterion re-read to confirm. Legacy criteria, statistics, quests and reputation give retroactive credit. Never use names, GUIDs, yells or the combat log. **I** (§9)
- **One dungeon run closes most of the rest** (§10). Record every ENCOUNTER_* argument with its secrecy, the `encounterUnitStatus` fields, BOSS_KILL, the restriction states, a fishing window inside the instance, and login reads of the Legacy criteria, statistics and lockouts. **I**

## Scope, evidence and tiers

**Question.** How can a passive addon in the Forever client (1.60.1.71139) detect dungeon and raid activity, and what is secret or restricted there? The addon only observes (`docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01`); this document covers signals, not rewards.

**Tiers.**
- **V = VERIFIED.** Client data or primary code. That covers DB2 CSVs for 71139, ForeverAPI's in-game probe dump, our own capture, Blizzard's UI source, and addon code I read.
- **L = LEAD.** Addon authors' comments, wikis and guides.
- **I = INFERRED.** My reasoning.

**The probe caveat applies to every count below.** The ForeverAPI dump is a third-party probe of build **70862**, not 71139 (`api.client_version`; `api.watch.build`). It records argument *kinds*, not values: `n`/`s`/`b`/`t` are plain and capitals are secret (`FA/docs/events.md:3`). Its instance data covers **party** instances only, in unnamed dungeons, with three boss pulls and three boss kills traced in detail, and no raid (`api.watch.situations` keys: `none/*`, `party/*`). In this document "V" never means our repo's `client-verified` tier.

**Path aliases.** `alias/file:line` resolves to these absolute roots.

| Alias | Absolute root | Notes |
|---|---|---|
| FA | `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI` | ForeverAPI @ d7ba56e |
| api | `FA/docs/api.json` | Cited by JSON key path; probe 1.60.1.70862 |
| UI | `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns` | Blizzard Forever UI @ d9c22e3 = 1.60.1.71139 |
| DOC | `UI/Blizzard_APIDocumentationGenerated` | Blizzard API docs for 71139 |
| AO | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns` | Installed Forever addons |
| DB2 | `/home/corey/.cache/azeroth-aquarium-scratch/instance-signals/db2` | wago.tools CSV, `https://wago.tools/db2/<Table>/csv?build=1.60.1.71139`, fetched 2026-12-01 |
| MA | `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-myaquarium8/x/AnglersAquarium` | My Aquarium 1.9.1 (ARR: read only) |
| REPO | `/home/corey/projects/azeroth-aquarium` | This project; `R/` = `REPO/docs/research`, `D/` = `REPO/docs/design` |

## 1. Restrictions and secrets inside an instance

### 1.1 Restriction types

`C_RestrictedActions.GetAddOnRestrictionState(type)` returns Inactive 0, Activating 1 or Active 2. `IsAddOnRestrictionActive` "will always return false during dispatch of ADDON_RESTRICTION_STATE_CHANGED". That event fires before a restriction turns on and after it turns off (`DOC/RestrictedActionsConstantsDocumentation.lua:13-15`; `DOC/RestrictedActionsDocumentation.lua:28-69,96-107`). So read the event's `state` argument, or check one frame later. **V**

| Type (value) | Blizzard's description | When the probe saw it on (`api.watch.transitions`) |
|---|---|---|
| Combat (0) | "actively affecting combat" | Open-world and dungeon combat |
| Encounter (1) | "actively participating in an instance encounter" | ENCOUNTER_START to ENCOUNTER_END. Restriction changes landed from 2 ms before to 2 ms after END (traces in §3.2), so don't assume Encounter has cleared when END arrives |
| ChallengeMode (2) | "active and incomplete challenge mode or mythic keystone" | Never |
| PvPMatch (3) | "active and incomplete PvP match" | Never |
| **Map (4)** | "on a map that applies addon restrictions" | **In every `party/*` record**, and set at PLAYER_ENTERING_WORLD into the dungeon. It went off ("none") on leaving |
| Chat (5) | "addon chat communications are restricted" | Only in `party/boss` and right after ENCOUNTER_END; never idle, never in the open world |

Descriptions: `DOC/RestrictedActionsConstantsDocumentation.lua:26-31`. The probe's situation key is `IsInInstance()`'s type plus a phase, and "boss" means between ENCOUNTER_START and END (`FA/addon/ForeverAPIProbe/watch.lua:76-82,277-279`). ForeverAPI's secret-getter run started with "Map" active (`FA/docs/restrictions.md:3-4`). **I:** that table was probably measured inside an instance. **V** (the rest)

### 1.2 What is secret or blocked

Secret values can't be compared, added or used as booleans; doing so raises an error. `issecretvalue`, `type`, `tostring` and concatenation work, though the last two return secrets (`api.secret_tests.runs.combat.ops`). So `success == 1` on a secret would throw: always guard. **V**

| Signal | Open world | In a party instance | Source |
|---|---|---|---|
| Enemy NPC `UnitGUID` / `UnitName` (target, nameplate, targettarget) | plain | **secret** in idle, combat and boss | `api.watch.situations[*].runs["target: enemy npc"]`, and `["nameplate: enemy npc"]` |
| `UnitCreatureID(unit)` | number (enemy) | nil and a string, never a number, for enemies and for the player. The doc flags `RequiresUnitIdentityAccess` | same; `DOC/UnitDocumentation.lua:1013-1027` |
| Player's own `UnitGUID`/`UnitName`; `C_Map.GetBestMapForUnit("player")` | plain | plain | `api.watch.situations["party/*"].runs.player` |
| `UnitPosition("player")` | numbers | nil x/y/z | same; `R/forever-api.md:276` |
| `PARTY_KILL(attackerGUID, targetGUID)` | — | `S,S` 934 of 1,385 overall, and at 2 of 3 traced boss deaths | `api.events.PARTY_KILL.live`; flag `SecretWhenUnitIdentityRestricted` (`DOC/UnitDocumentation.lua:3726-3732`) |
| `UNIT_DIED(unitGUID)` | — | `S` 978 of 1,872; secret at all 3 traced boss deaths | `api.events.UNIT_DIED.live`; `DOC/UnitDocumentation.lua:4226-4232` |
| `COMBAT_LOG_EVENT(_UNFILTERED)` | registering is **forbidden** | forbidden | `api.events.COMBAT_LOG_EVENT_UNFILTERED.check.register` |
| `CHAT_MSG_MONSTER_YELL` | split not recorded | secret 17 of 80 overall, including the boss yell in both traced pulls that had one | `api.events.CHAT_MSG_MONSTER_YELL.live`; flag `SecretInChatMessagingLockdown` (`DOC/ChatInfoDocumentation.lua:1982-1983`) |
| `CHAT_MSG_SYSTEM` | split not recorded | secret 4 of 612 overall | `api.events.CHAT_MSG_SYSTEM.live`; `DOC/ChatInfoDocumentation.lua:2454-2455` |
| `CHAT_MSG_LOOT`, `_COMBAT_XP_GAIN`, `_COMBAT_FACTION_CHANGE`, `_ACHIEVEMENT` | plain | No lockdown flag. Live: plain 2,746 / 992 / 263 (achievement chat never seen) | `DOC/ChatInfoDocumentation.lua:1816-1837,1458,1377-1398,776-797`; `api.events.*.live` |
| `COMBAT_TEXT_UPDATE("FACTION")` info | — | `GetCurrentCombatTextEventInfo` → `S,N` 263 of 263 | `FA/docs/checks.md:109-116` |

`C_Secrets.ShouldUnitIdentityBeSecret(unit)` predicts identity secrecy before you call (`DOC/SecretPredicateAPIDocumentation.lua:305-308`). **V**

**Comms.** `SendAddonMessage` returns 11, AddOnMessageLockdown, under the Chat restriction, so hold sends during encounters (`R/forever-api.md:282-286`). **V/L**

## 2. Am I in an instance?

| Signal | Returns | Inside a party instance | Use |
|---|---|---|---|
| `IsInInstance()` | isInInstance, instanceType (`DOC/InstanceDocumentation.lua:170-177`) | plain boolean and string in idle, combat and boss (`api.watch.situations["party/*"].runs.getters.results.IsInInstance`) | The gate. The probe keys its situations on this second return, which read `"party"` (`FA/addon/ForeverAPIProbe/watch.lua:79`). Curator tests `"party"`/`"raid"` from `GetInstanceInfo` (`AO/Curator/Rewards.lua:160-161`) |
| `GetInstanceInfo()` | name, instanceType, difficultyID, difficultyName, maxPlayers, dynamicDifficulty, isDynamic, **instanceID**, instanceGroupSize, lfgDungeonID, hasWorldTier (`DOC/InstanceDocumentation.lua:103-118`) | 11 plain values, lfgDungeonID nil (same key path) | **instanceID is the key.** It equals Map.ID: DBM's Drowned City mods `SetZone(2970)` (`AO/DBM-Party-Forever/TheDrownedCity/MinloththeSerpent.lua:7`), and Curator reads the 8th return behind a secret guard (`AO/Curator/Rewards.lua:131-142`) |
| `C_RestrictedActions` type Map (4) | state | Active throughout (§1.1) | A second opinion; also explains the secrets |
| `C_Map.GetBestMapForUnit("player")` | uiMapID | plain number | Optional. `C_Map.GetMapInfo(id).mapType == Enum.UIMapType.Dungeon (4)` (`DOC/MapConstantsDocumentation.lua:90-103`) is unprobed: "no sample for map" (`api.functions["C_Map.GetMapInfo"]`) |
| Zone text | string | plain | Stale at PLAYER_ENTERING_WORLD in 11 of 19 loading screens, so re-read later (`FA/docs/checks.md:27-33`). Localized; display only |
| Events | — | PLAYER_ENTERING_WORLD 99, INSTANCE_LOCK_STOP 99, ZONE_CHANGED_NEW_AREA 177, UPDATE_INSTANCE_INFO 256 (`api.events.*.live`) | Re-read the getters on PLAYER_ENTERING_WORLD, plus once a second later |

**Map DB2.** The five Forever-only dungeons are all InstanceType 1 (party): 2970 The Drowned City, 2974 Blackmaw Hold, 2994 Alcaz Prison, 3001 The Shaper's Terrace and 3039 Krol'dok Stronghold (`DB2/Map.csv:77-81`). Blackfathom Deeps is 48, type 1, MaxPlayers 10 (`DB2/Map.csv:17`). The 80 Map rows have no 2981 or 3052 (§3.4). **V**

**For the design.** The GDD pauses played time and the tank ticker in instances (`D/gdd.md:133,283`), and `IsInInstance` is the plain switch for that. **I:** catch detection must not pause. A fishing window inside a dungeon still has to count (§5).

## 3. Boss encounters

### 3.1 Payloads and what the probe saw

| Event | Payload (`DOC/…`) | Live (`api.events.*.live`) | Secrecy |
|---|---|---|---|
| ENCOUNTER_START | encounterID, encounterName, difficultyID, groupSize (`EncounterInfoDocumentation.lua:52-64`) | 26, kinds `n,s,n,n` ×26 (13 in combat) | plain |
| **ENCOUNTER_END** | + **success** (number), **encounterUnitStatus** (table of {creatureID, creatureName, remainingHealthPercent}, "all boss units engaged") (`:37-51,97-108`) | 26, kinds `n,s,n,n,n,t` ×26 | Top level plain. Inner fields **unknown** |
| BOSS_KILL | encounterID, encounterName (`:14-24`) | **never seen** | — |
| ENCOUNTER_STATE_CHANGED | isInProgress (`InstanceEncounterDocumentation.lua:53`) | 52 = 2 × 26, `b` | plain |
| INSTANCE_ENCOUNTER_ENGAGE_UNIT | none (`InstanceEncounterDocumentation.lua:75`) | never seen | — |
| ENCOUNTER_LOOT_RECEIVED | encounterID, itemID, itemLink, quantity, itemName, fileName (`LootDocumentation.lua:130-141`) | never seen | — |
| LOOT_HISTORY_UPDATE_ENCOUNTER | encounterID (`LootHistoryDocumentation.lua:119`) | 218, `n` | plain (§5) |

- **What `success` means.** 1 is a kill and 0 a wipe. Blizzard's docs don't say this; it comes from addon code. DBM nags only `if success == 0` and ends the fight with `success == 0` as the wipe flag (`AO/DBM-Core/modules/CombatDetection.lua:390-424`). Details sets `kill = true` when `endStatus == 1` (`AO/Details/core/parser_nocleu1.lua:3902-3930`, loaded by `Details_Camelot.toc:191`). Both compare unguarded on Forever. **L** (meaning); **V** (that they run)
- **Where "secret success" came from.** `R/curator-addon.md:262`, `R/README.md:216` and `D/gdd.md:559,804` all trace back to Curator's guard, `Secret(success) or success ~= 1` (`AO/Curator/Rewards.lua:1884-1888`). My Aquarium guards the same way (`MA/Core.lua:760-762`). These are defensive code; the probe never observed a secret `success`. Keep the guard anyway. **V**
- **BOSS_KILL.** Blizzard's `BossBannerToast.lua` registers it (`UI/Blizzard_FrameXML/BossBannerToast.lua:182,189`). Its TOC tag is `[AllowLoadGameType mainline]` (`UI/Blizzard_FrameXML/Blizzard_FrameXML.toc:100,102`), and **I:** that tag includes Forever, because files that must skip Forever say `[ExcludeLoadGameType camelot]` outright (`UI/Blizzard_FrameXMLUtil/Blizzard_FrameXMLUtil.toc:10`; `Blizzard_FrameXML.toc:131-132`). So the UI is ready, yet the server sent no BOSS_KILL in 26 encounters. DBM and Curator register it as a fallback (`AO/DBM-Core/modules/CombatDetection.lua:97,433-456`; `AO/Curator/Rewards.lua:1857`). **V/I**

### 3.2 Event order around a pull and a kill

ms are relative to the trigger. Three traces each; zoneType "party"; 1 s before and up to 4 s after, capped at 250 events, and all six are truncated (`api.timeline.traces["boss pull"|"boss end"]`; `FA/addon/ForeverAPIProbe/timeline.lua:11-14`).

| Phase | Sequence (ms) |
|---|---|
| Pull | ENCOUNTER_START 0 → ENCOUNTER_STATE_CHANGED and ADDON_RESTRICTION_STATE_CHANGED ×2 at 0–1 (705–706 in one trace) → PLAYER_REGEN_DISABLED and another restriction change at 38–50 (2 of 3) → CHAT_MSG_MONSTER_YELL **secret** (`S,S,…`) at 221 and 724 (2 of 3) |
| Kill | PARTY_KILL `S,S` −2…−1 (2 of 3) → restriction changes and ENCOUNTER_STATE_CHANGED from −2 to +2 → **ENCOUNTER_END 0** → CRITERIA_UPDATE ×3–4 at 1–2 → CHAT_MSG_COMBAT_XP_GAIN (plain) at 3–12 → UNIT_DIED `S` at 2–25 → CRITERIA_UPDATE ×2 at 17–36 → CHAT_MSG_COMBAT_FACTION_CHANGE (plain), COMBAT_TEXT_UPDATE and UPDATE_FACTION at 17–36 |

**I:** The CRITERIA_UPDATE burst marks server-side criteria moving: statistics and Legacy criteria (§7, §8). It is the hook to re-read them after a kill. No BOSS_KILL appears in any trace, though truncation makes that weak; the zero total above is the real evidence.

### 3.3 From encounter ID to instance (DungeonEncounter DB2, 71139)

Columns are Name_lang, ID, MapID, DifficultyID, OrderIndex, CompleteWorldStateID, Bit, Flags… (`DB2/DungeonEncounter.csv`: 376 rows, 47 MapIDs). Join `MapID` to `GetInstanceInfo()`'s instanceID. **V**

| Instance (Map) | Encounter IDs (name) | Notes |
|---|---|---|
| Blackfathom Deeps (48) | **2916** Ghamoo-ra, **2915** Lady Sarevess, **2914** "Geilhast", **2913** Lorgus Jett, **2912** Old Serra'kis, **2911** Twilight Lord Kelris, **2910** Aku'mai (`:245-251`) | Difficulty 0 or 1. Parallel sets are 2761–2767 (difficulty 201: 5-player Normal) and 2694, 2697, 2699, 2704, 2710, 2825, 2891 (198: 10-player; the only set with Baron Aquanis 2694) (`:162,197,243`; `DB2/Difficulty.csv:2,7,23`). DBM binds both 291x and 276x, with the comment "2910 is Forever" (`AO/DBM-Party-Vanilla/Classic/BlackfathomDeeps/Akumai.lua:8-11`; same for the others). **L** that 291x fires |
| The Drowned City (2970) | **3474** Zul'Alai, **3475** Var'Taka, **3476** Captain Dreadrise, **3478** Deathless Guardians, **3511** Primeval Elemental, **3479** Min'loth the Serpent (`:361-365,375`) | Same IDs as DBM-Party-Forever's `SetEncounterID` (`AO/DBM-Party-Forever/TheDrownedCity/*.lua:5`) |
| Zul'Gurub (309) | **790** Gahz'ranka (`:141`) | Linked to the Muddy Churning Waters fishing pool (`R/forever-fishing.md:227`, its tier) |
| Deadmines (36) | **2746** Cookie (`:176`) | — |
| Sunken Temple (109) | Three sets: 3582–3589 (difficulty 0), 486–488 + 490–493 + 2814 (201), 2952–2959 (215 = 20-player: `DB2/Difficulty.csv:14`) (`:77,261,334-335`) | DBM binds 486–488, 490–493 and 3582–3589, with "TODO: Verify 358x; may belong to a Forever version of the … raid" (`AO/DBM-Party-Vanilla/Shared/SunkenTemple/*.lua:9`). **L** |

- **The final boss is not the highest OrderIndex.** Blackmaw Hold's completion criterion names Varrox Bleakhoof (3334, OrderIndex 4000), but Unbound Spirit (3336) has 6000 (`DB2/DungeonEncounter.csv:349-350`; `DB2/CriteriaTree.csv:5354,5391-5392`). Take "clear" from the Legacy criterion (§7) or from a hand-checked table, not from ordering. **V/I**
- **Which IDs are water-themed** is a design call made from names only. **I**

### 3.4 Raids

The probe never entered a raid, so raid secrecy and payloads are **unconfirmed**. DungeonEncounter has rows for the classic raids: MC (409) 11, Onyxia (249) 1, ZG (309) 10, BWL (469) 8, AQ20 (509) 6, AQ40 (531) 9, Naxx (533) 15. It also has rows for later raid maps 2789, 2791, 2804, 2832 and 2856 (`DB2/DungeonEncounter.csv`; grouped in `DB2/encounters_by_map.txt`). Hyjal Summit (2981) and Barrow Deeps (3052) are named by Achievement rows 63580/63581 (`DB2/Achievement.csv:330-331`), but have **no** Map or DungeonEncounter rows. Map 3002 has 2 encounters (3369, 3371) and no Map row. `JournalEncounter` returns "Table not found" for 71139. So raid encounter IDs are "ID TBD from the probe". **V** (absence)

## 4. Kills outside the encounter frame

| Signal | In a Forever dungeon | Verdict |
|---|---|---|
| `PARTY_KILL` / `UNIT_DIED` | GUIDs secret (§1.2) | No creature ID. Curator guards and falls back (`AO/Curator/Rewards.lua:1876-1878`). **V** |
| Combat log | Registering is forbidden. DBM: "CLEU is completely gone in Midnight+" (`AO/DBM-Core/DBM-Core.lua:1403-1410`) | Unavailable. **V** |
| `CHAT_MSG_COMBAT_XP_GAIN` | Plain 992 of 992 (947 in combat); arrives 3–12 ms after END | The victim's name sits in localized text, which Curator parses (`AO/Curator/Rewards.lua:1388,1651-1671`). No line at the level cap (Curator's cap check: `:1110-1112`). Fallback only, below 60. **V/I** |
| My Aquarium's "loot your dead target" (`MA/Core.lua:422-430`) | Calls `UnitName("target")`, which is secret in party instances, so its own guard returns (`MA/Core.lua:403-404`) | **Never credits in Forever dungeons.** The GDD cites it as our fallback (`D/gdd.md:559`; `R/competitor-addons.md:98`), so replace it. **I** (from V data) |
| `GetInstanceLockTimeRemaining()` → encountersTotal, encountersCompleted; `GetInstanceLockTimeRemainingEncounter(i)` → encounterName, texture, **isKilled**, ineligible (`DOC/InstanceDocumentation.lua:122-148`) | `GetInstanceLockTimeRemaining()` was plain in all three party situations. `GetInstanceLockTimeRemainingEncounter(1)` returned `string,nil,boolean,boolean` in the main probe run (`api.functions.GetInstanceLockTimeRemainingEncounter`) | **The best fallback.** After ENCOUNTER_END, or on reload mid-run, re-read `isKilled`. Whether it reports this run's kills is untested. **V** (types), **I** (use) |

## 5. Loot and fishing inside instances

- **The loot window path is unchanged.** `LOOT_READY(autoloot)` has no secret flag (`DOC/LootDocumentation.lua:229-235`). `IsFishingLoot()` returned a plain boolean, and `GetNumLootItems()` a plain number, in party idle, combat and boss (`api.watch.situations["party/*"].runs.getters.results`). No window was open then, so "true at a fishing window in a dungeon" is **unobserved**. **V/I**
- **`CHAT_MSG_LOOT`** has no chat-lockdown flag (`DOC/ChatInfoDocumentation.lua:1816-1837`). It was plain 2,746 of 2,746, 753 of them in combat; the split by situation wasn't recorded (`api.events.CHAT_MSG_LOOT.live`). **V**
- **Group loot ties drops to encounters.** START_LOOT_ROLL fired 89 times, LOOT_ITEM_ROLL_WON 22, LOOT_HISTORY_UPDATE_ENCOUNTER 218 and LOOT_HISTORY_GO_TO_ENCOUNTER 87. `C_LootHistory.GetAllEncounterInfos()` returned entries during a boss. Its `EncounterLootInfo` = {encounterName, encounterID, startTime, duration} (`FA/docs/systems/LootHistory.md`; `api.watch.situations["party/boss"]`). Forever's UI keeps the frame from opening by itself (`UI/Blizzard_FrameXML/Camelot/LootHistory.lua:2-4`). Whether trash drops carry an encounterID is unknown. **V/I**
- **`GetLootSourceInfo(slot)`** returns the source's GUID. Inside an instance it is probably secret like other identities, but it is **untested**. **I**
- **Fishable dungeons** in Classic skill bands: BFD, Deadmines and WC at 1/75; Maraudon and Sunken Temple at 205/300; Scholomance, Stratholme and ZG at 330/425 (`R/forever-fishing.md:159-163`, **L**). Krol'dok lists Raw Redgill (`R/forever-fishing.md:134`, **L**). Gelihast (BFD, NPC 6243) drops the Fishing Rack blueprint (`R/forever-fishing.md:78`, **L**), and its receipt shows up as a plain `CHAT_MSG_LOOT`.
- **Verdict:** use the same `LOOT_READY` + `IsFishingLoot()` + `CHAT_MSG_LOOT` path as in the open world (`R/forever-api.md:7`), and tag each catch with instanceID. Unverified until the probe in §10. **I**

## 6. Quests and reputation

| Signal | Payload / returns | Live | Use |
|---|---|---|---|
| `QUEST_TURNED_IN` | questID, xpReward, moneyReward (`DOC/QuestLogDocumentation.lua:1396-1402`) | 53, `n,n,n` (none in combat) | Live dungeon-quest credit. Dungeon quest IDs: ID TBD from QuestieDB. **V** |
| `C_QuestLog.GetAllCompletedQuestIDs()` / `IsQuestFlaggedCompleted(id)` | table / bool (`DOC/QuestLogDocumentation.lua:116,916`) | A table of 326+ IDs; boolean (`api.functions["C_QuestLog.GetAllCompletedQuestIDs"]`) | Retroactive, per character. **I:** 326+ completed IDs against 53 turn-ins the probe saw suggests it returns quests finished before the probe ran. One `IsQuestFlaggedCompleted` on a known old quest settles P22 (`D/gdd.md:813`; §10 C). **V/I** |
| `UPDATE_FACTION` | none (`DOC/PaperDollInfoDocumentation.lua:432-433`) | 568 (220 in combat); fires at every boss kill (§3.2) | The trigger to re-read standings. **V** |
| `CHAT_MSG_COMBAT_FACTION_CHANGE` | chat args, no lockdown flag (`DOC/ChatInfoDocumentation.lua:1377-1398`) | Plain 263 of 263 (212 in combat) | Localized text; prefer the getter. **V** |
| `C_Reputation.GetFactionDataByID(id)` | {factionID, name, reaction, currentStanding, currentReactionThreshold, nextReactionThreshold, isAccountWide, …} (`DOC/ReputationInfoDocumentation.lua:48`) | Plain table with arg 72, in and out of combat (`api.functions["C_Reputation.GetFactionDataByID"]`) | **The reputation read API.** This closes P13's reputation half (`D/gdd.md:804`). `GetFactionInfoByID` is absent from the client (`api.functions`; no such global in `REPO/tools/forever_globals.lua`). **V** |
| `COMBAT_TEXT_UPDATE("FACTION")` | via `GetCurrentCombatTextEventInfo` | `S,N` secret | Avoid. **V** |

Forever's Legacy reward track is major faction **2802** (`DOC/LegacyConstantsDocumentation.lua:10`). Blizzard shows Legacy Challenges only when `C_MajorFactions.GetCurrentRenownLevel(2802) > 0` (`UI/Blizzard_AchievementUI/Camelot/Blizzard_AchievementUI.lua:3-10`). `MAJOR_FACTION_RENOWN_LEVEL_CHANGED` was never seen. **V**

## 7. Achievements and Legacy Challenges

- **They are the same thing.** "Camelot surfaces achievements as Legacy Challenges" (`UI/Blizzard_AchievementUI/Camelot/Blizzard_AchievementUI.lua:12`), with overrides in `UI/Blizzard_LegacySystem/Blizzard_LegacyAchievementOverrides.lua:1-57`. Blizzard's Forever UI registers `ACHIEVEMENT_EARNED` and `CRITERIA_UPDATE` (`UI/Blizzard_LegacySystem/Blizzard_LegacyChallenges.lua:3-22`). It also keeps an unviewed list keyed by `GetAchievementCategory(achievementID)` (`UI/Blizzard_LegacyChallengeTracker/Blizzard_LegacyChallengeTracker.lua:67-77`). **V**
- **Payloads.** `ACHIEVEMENT_EARNED(achievementID, alreadyEarned?)`, `CRITERIA_EARNED(achievementID, description, achievementAlreadyEarnedOnAccount)`, `CRITERIA_COMPLETE(criteriaID)`, and `CRITERIA_UPDATE` with none (`DOC/AchievementInfoDocumentation.lua:96-101,123-127,133-139,145`). Live: CRITERIA_UPDATE 7,548; the other three were never seen. **V**
- **Getters Blizzard uses.** `GetAchievementInfo(category, index)` has its 13th return `wasEarnedByMe` (`UI/Blizzard_LegacySystem/Blizzard_LegacyChallenges.lua:128`). `GetAchievementNumCriteria(id)` and `GetAchievementCriteriaInfo(id, i)` return criteriaString, type, completed, quantity, reqQuantity, charName, flags… (`UI/Blizzard_LegacySystem/Blizzard_LegacyChallengeButton.lua:162,172`). They are undocumented. Our 71139 capture proves only that `GetAchievementInfo` exists (`REPO/fixtures/captures/capture-20261201-043743-1.lua:64`); the criteria getters rest on Blizzard's 71139 UI calling them. No probe has called any of them with arguments, so their **secrecy is unknown**. **V/I**

**The DB2 structure (71139).** Legacy categories are Dungeons 15593 and Raids 15594. Statistics are 1 → Dungeons & Raids 14807 → Boss Kills 14821, and Secondary Skills is 178 (`DB2/Achievement_Category.csv:2,25,29-30,49-50`). **V**

| Legacy Challenge | IDs (both sets) | Criteria (`DB2/CriteriaTree.csv`, `DB2/Criteria.csv`) |
|---|---|---|
| Novice Spelunker, "Complete the following dungeons." | 62031 / 64016 | RFC or Hall of Thanes, Ruins of Lordaeron, WC, Deadmines, SFK, Excavation Site: Wetlands |
| **Experienced Spelunker** | **62032 / 64017** | City of Dalaran, **BFD (creature 4829)**, Gnomeregan, **The Drowned City (creature 260243)**, SM ×4, RFK, **Krol'dok (258968)** (`CriteriaTree.csv:5326-5336`; `Criteria.csv:2544,2915-2916`) |
| Master Spelunker | 62033 / 64018 | RFD, Uldaman, ZF, Maraudon, Alcaz Prison (255702), Sunken Temple, BRD, Blackmaw Hold (247234), LBRS, UBRS, Scholomance, Stratholme ×2 (Live is **encounter 478** via type 165), Dire Maul ×3, Shaper's Terrace (261809) (`CriteriaTree.csv:5337-5354`; `Criteria.csv:2918-2920,3306`) |
| Conqueror of the Lair / of the Wilds / of the Deeps | 684 / 64030, 62034 / 64019, 62035 / 64020 | Onyxia; Hyjal Summit encounters; 8 Barrow Deeps bosses |

- Achievement rows are at `DB2/Achievement.csv:69,299-303,384-388,398`. The two sets differ only in high flag bits (0x08020400 vs 0x10020400). Both have **0x20000 = `ACHIEVEMENT_FLAGS_ACCOUNT`** (`UI/Blizzard_FrameXMLBase/Constants.lua:106`), so they are **account-wide**, like our tank. Which set is live is unknown. **V** (flag), **I** (live set)
- **Criteria types.** Type 0 = kill creature and type 165 = defeat encounter. Both meanings are **I**: Blizzard's source names only types 8 and 46 (`UI/Blizzard_FrameXMLBase/Constants.lua:99`; `UI/Blizzard_FrameXMLUtil/AchievementUtil.lua:4-5`). The links between creatures and bosses come from sibling tree labels: 260243 sits in "Kill Min'loth the Serpent" (`CriteriaTree.csv:5397-5398`), 258968 in "Kill Overlord Mugg" (DungeonEncounter says "Overseer Mugg"), and 247234 in "Kill Varrox Bleakhoof" (`:5391-5394`). **I**
- **Naming.** The GDD rejected "Legacy" as a name because it clashes with this system (`D/gdd.md:79`). Read the challenges; don't borrow the name.

## 8. Retroactive credit (kills from before install)

Ranked by coverage of what the tank wants, which is a first clear per instance:

| # | Source | Proves | Scope | Covers | Limits | Tier |
|---|---|---|---|---|---|---|
| 1 | Legacy Spelunker and Conqueror criteria via `GetAchievementCriteriaInfo` | A completed criterion per dungeon (its end-boss kill) | **Account** (flag 0x20000) | 33 dungeon criteria, among them Drowned City, Krol'dok, BFD, Blackmaw, Alcaz, Shaper's Terrace | Which row set is live; secrecy; whether progress made before the Legacy track unlocks counts | V (data), I (behaviour) |
| 2 | `GetStatistic(statID)` (undocumented; used by Blizzard's AchievementUI: `api.functions.GetStatistic`) | A kill count for one boss | Per character (statistic rows lack 0x20000: `DB2/Achievement.csv:207`) | Category 14821 (42 rows): e.g. 1092–1098, 6137 Aku'mai, 6139–6146, 15027–15031, 63570–63575, 63580, 63581, 63589, 63590, 63592, 63593 (`:207,323-331`). Also 932 dungeons entered, 933/934/64184 raids entered (`:131-133,431`), and fishing: 1456 "Fish and other things caught", 1518 "Fish caught" (`:166,177`) | No row in the export for Drowned City, Krol'dok or Blackmaw. The "Kill …" trees 230983/230985/230989 exist with no Achievement row, so the IDs are "TBD", found by enumerating `GetCategoryNumAchievements(14821)` at runtime. Return value and secrecy unknown | V (data), I (behaviour) |
| 3 | `RequestRaidInfo()` → `UPDATE_INSTANCE_INFO` → `GetNumSavedInstances()`, `GetSavedInstanceInfo(i)`, `GetSavedInstanceEncounterInfo(i, j)` | Saved lockouts: name, instanceID, reset, difficultyID, locked, extended, …, encountersTotal, encountersCompleted, extendDisabled, **mapID** | Per character | Raids (dungeons unknown) | **This reset only**. `GetNumSavedInstances` was plain (`api.functions`) | V (Blizzard uses all 14 returns: `UI/Blizzard_GroupFinder_VanillaStyle/Blizzard_LFGVanilla_Listing.lua:158,214-226`; `UI/Blizzard_RaidFrame/Mainline/RaidFrame.lua:157`) |
| 4 | `GetInstanceLockTimeRemainingEncounter(i)` | isKilled for the current run | Character | The run in progress | Only while inside | V (types) |
| 5 | `C_QuestLog.GetAllCompletedQuestIDs()` | Dungeon quests done | Character | Every quest | Quest IDs TBD | V |
| 6 | `C_Reputation.GetFactionDataByID` | Standing now | Character or account (an `isAccountWide` field) | Every faction | No history | V |

**I:** On each character's first login with the addon, seed the account tank from rows 1, 2, 5 and 6 and mark those unlocks "earned before install". Key grants by instanceID or encounter set, so a later live kill never grants twice.

## 9. Recommended detection stack

**I**, built on the V facts above:
1. **Where.** On PLAYER_ENTERING_WORLD, and again 1 s later, read `IsInInstance()` and `select(8, GetInstanceInfo())`, guarding each with `issecretvalue`. Map restriction 4 is a cross-check. Pause the sim ticker; keep catch detection running.
2. **Kill.** On `ENCOUNTER_END(id, _, difficultyID, _, success, units)`, if `issecretvalue(success)`, queue it as pending. Otherwise `success == 1` credits encounterID `id` in that instance. Never key on `encounterName`, which is localized. Read `units` only through `type`/`issecretvalue` until the probe clears it.
3. **Confirm or recover.** Wait until `ADDON_RESTRICTION_STATE_CHANGED` takes Encounter to Inactive. Then re-read `GetInstanceLockTimeRemainingEncounter(i).isKilled`, and after the CRITERIA_UPDATE burst the matching statistic or Legacy criterion.
4. **Clear.** The instance's Legacy criterion completes, or our own final-encounter table (§3.3) fires. Never use OrderIndex.
5. **Never** use PARTY_KILL or UNIT_DIED GUIDs, enemy unit names or GUIDs, `CHAT_MSG_MONSTER_*`, `CHAT_MSG_SYSTEM`, COMBAT_TEXT or the combat log.
6. **Comms.** Send nothing while Chat (5) or Encounter (1) is active (`R/forever-api.md:282-286`).
7. **Retro.** Run §8 rows 1, 2, 5 and 6 once per character, out of combat and outside instances.

**What the signals allow (I; the design lives elsewhere).** Encounter IDs (Aku'mai 2910, Min'loth 3479, Gahz'ranka 790…) can unlock boss-themed visitors, cosmetics or companions. Account-wide Legacy criteria let veterans start with them unlocked. Instance-tagged fishing can feed a "dungeon waters" Codex page. The loot receipt for a boss's fishing drop, such as Gelihast's blueprint, is a natural trophy. None of this needs anything beyond §§2–8.

## 10. Probe plan: one dungeon run

These are additions to the capture probe's `Probe.EVENTS` and `Probe.API_LIST` (`REPO/AzerothAquarium/Capture/Probe.lua:12-22,33-57`). `ADDON_RESTRICTION_STATE_CHANGED` is already recorded as {type, state} (`:349-350`). **Rule for every argument and return:** record `{secret = issecretvalue(v), type = type(v)}`, and the value only when it is plain. Never record another player's name or GUID (the repo is public; `REPO/fixtures/captures/README.md`). Store chat text only for the player's own XP, faction and loot lines; for anything else store secrecy, length and, for loot, the itemID from the link.

**A. Events (record on each firing).**

| Event | Fields | Settles |
|---|---|---|
| ENCOUNTER_START | encounterID, encounterName, difficultyID, groupSize, and snapshot B | Which ID set fires (2910 vs 2767/2891; 358x vs 48x); difficultyID |
| ENCOUNTER_END | The same plus success, `#encounterUnitStatus`, and for each entry creatureID, creatureName and remainingHealthPercent (secrecy, type, value), then snapshot B at 0 s and +2 s | P13: success secrecy (again, at 71139); the inner fields; creature IDs for our tables |
| BOSS_KILL | encounterID, encounterName | Whether it ever fires on Forever |
| ENCOUNTER_STATE_CHANGED, INSTANCE_ENCOUNTER_ENGAGE_UNIT | isInProgress; on ENGAGE, `UnitExists("boss1".."boss5")` plus the secrecy of their GUID and name | Whether boss unit tokens exist |
| PARTY_KILL, UNIT_DIED | Secrecy and type of each GUID only | Confirms the identity restriction at 71139 |
| CHAT_MSG_COMBAT_XP_GAIN, CHAT_MSG_COMBAT_FACTION_CHANGE | text secrecy; text when plain (they describe only the player) | Fallback viability inside |
| CHAT_MSG_LOOT | text secrecy; text only for the player's own lines, told apart by GUID as the probe already does; otherwise length and itemID | Loot readability inside, without party members' names |
| CHAT_MSG_MONSTER_YELL, CHAT_MSG_SYSTEM | text secrecy and length | Lockdown scope |
| CRITERIA_UPDATE / CRITERIA_EARNED / ACHIEVEMENT_EARNED / CRITERIA_COMPLETE | Count per kill, or full payload | Whether Legacy progress raises events we can key on |
| QUEST_TURNED_IN | questID, xpReward, moneyReward | Dungeon quest IDs |
| UPDATE_FACTION | Diff of `C_Reputation.GetFactionDataByIndex` across all factions: factionID, reaction, currentStanding | Which reputations a dungeon moves |
| LOOT_HISTORY_UPDATE_ENCOUNTER, START_LOOT_ROLL, ENCOUNTER_LOOT_RECEIVED | encounterID → `C_LootHistory.GetInfoForEncounter(id)` {encounterName, encounterID} | Whether trash has encounter IDs; whether ENCOUNTER_LOOT_RECEIVED exists |
| PLAYER_ENTERING_WORLD, ZONE_CHANGED_NEW_AREA, UPDATE_INSTANCE_INFO, INSTANCE_LOCK_START/STOP/WARNING, RAID_INSTANCE_WELCOME | args, and snapshot B on PEW and +1 s | P18 at 71139; lock events |

**B. Snapshot** (at PEW, ENCOUNTER_START and ENCOUNTER_END, END +2 s, and on leaving):
- `IsInInstance()` ×2 and `GetInstanceInfo()` ×11.
- `C_Map.GetBestMapForUnit("player")`, then `C_Map.GetMapInfo(that).mapType`.
- `C_RestrictedActions.GetAddOnRestrictionState(t)` for t = 0..5, plus `C_ChatInfo.InChatMessagingLockdown()` and `C_InstanceEncounter.IsEncounterInProgress()`.
- `GetInstanceLockTimeRemaining()` ×4; for i = 1..encountersTotal, `GetInstanceLockTimeRemainingEncounter(i)` ×4.
- `C_Secrets.ShouldUnitIdentityBeSecret("target")`, with the secrecy of `UnitGUID` and `UnitName` for "target".

**C. Login reads** (out of combat; once outside, once inside):
- For 62031–62035, 64016–64020, 684 and 64030: `GetAchievementInfo(id)`, recording id, completed, flags and wasEarnedByMe. Then every `GetAchievementCriteriaInfo(id, i)`: criteriaString, type, completed, quantity, reqQuantity and assetID.
- `GetStatistic(id)` for 6137, 63570, 63574, 932, 933, 1456 and 1518. Enumerate `GetCategoryNumAchievements(14821)` and `GetAchievementInfo(14821, i)` to find the missing Drowned City, Krol'dok and Blackmaw IDs.
- `RequestRaidInfo()`, then on UPDATE_INSTANCE_INFO: `GetNumSavedInstances()`, every `GetSavedInstanceInfo(i)` (14 returns) and `GetSavedInstanceEncounterInfo(i, j)`.
- `#C_QuestLog.GetAllCompletedQuestIDs()`, and `C_QuestLog.IsQuestFlaggedCompleted(q)` for a quest the owner knows that character finished before install (ID from QuestieDB) (P22). Also `C_MajorFactions.GetCurrentRenownLevel(2802)` and `C_Reputation.GetNumFactions()`.

**D. Loot inside the instance.** For one fishing window, if the dungeon has water: `IsFishingLoot()` at LOOT_READY, `GetNumLootItems()`, and per slot `GetLootSlotLink`, `GetLootSlotInfo` and `GetLootSlotType`, plus the secrecy of each `GetLootSourceInfo(slot)` return. Tag the record with instanceID. Repeat once on a boss corpse for comparison.

**Run recipe.**
1. Choose a 1/75 dungeon with water. BFD is best: stat 6137, a Spelunker criterion, and DBM's "2910" claim to test (`R/forever-fishing.md:159`).
2. Before the run, `/reload` outside and take the login reads (C).
3. Inside, fish before the first pull (D).
4. Kill bosses through to Aku'mai, with one wipe if the group agrees (it captures `success == 0`).
5. Leave, and take the login reads again: statistic and criteria deltas.
6. On a second character with an earlier Drowned City or BFD clear, take only the login reads (retro test).
7. Do one raid (MC or Onyxia) later to fill the raid column.

**Still open after this run.** Raid secrecy, the new raids' encounter IDs (2981, 3052), achievement and Legacy events firing live, and whether Legacy progress from before the reward track unlocked counts.

## Sources

1. ForeverAPI @ d7ba56e (https://github.com/zmarotrix/ForeverAPI): `FA/docs/api.json` (probe 1.60.1.70862: `events`, `functions`, `watch.situations`, `watch.transitions`, `timeline.traces`, `secret_tests`), `FA/docs/events.md:3`, `FA/docs/checks.md:27-33,109-116`, `FA/docs/restrictions.md:3-4`, `FA/docs/systems/{EncounterInfo,InstanceEncounter,LootHistory,Instance}.md`, `FA/addon/ForeverAPIProbe/{watch.lua:76-82,277-279, timeline.lua:11-14}`.
2. Blizzard Forever UI @ d9c22e3, "1.60.1 (71139)" (https://github.com/Gethe/wow-ui-source, branch forever):
   - API docs: `DOC/EncounterInfoDocumentation.lua:14-108`, `RestrictedActionsConstantsDocumentation.lua:13-31`, `RestrictedActionsDocumentation.lua:28-107`, `InstanceDocumentation.lua:103-177`, `UnitDocumentation.lua:1013-1027,3726-3732,4226-4232`, `ChatInfoDocumentation.lua:293,776-797,1377-1398,1458,1816-1837,1982-1983,2454-2455`, `LootDocumentation.lua:130-141,229-235`, `LootHistoryDocumentation.lua:20,119`, `InstanceEncounterDocumentation.lua:11,53,75`, `AchievementInfoDocumentation.lua:96-145`, `QuestLogDocumentation.lua:116,916,1396-1402`, `ReputationInfoDocumentation.lua:48`, `PaperDollInfoDocumentation.lua:432-433`, `MapConstantsDocumentation.lua:90-103`, `SecretPredicateAPIDocumentation.lua:305-308`, `LegacyConstantsDocumentation.lua:10-24`.
   - UI code: `UI/Blizzard_FrameXML/BossBannerToast.lua:178-210`, `UI/Blizzard_FrameXML/Blizzard_FrameXML.toc:100-102,131-132`, `UI/Blizzard_FrameXMLUtil/Blizzard_FrameXMLUtil.toc:10`, `UI/Blizzard_FrameXML/Camelot/LootHistory.lua:2-4`, `UI/Blizzard_AchievementUI/Camelot/Blizzard_AchievementUI.lua:1-23` (3-10, 12), `UI/Blizzard_LegacySystem/{Blizzard_LegacyChallenges.lua:3-22,128, Blizzard_LegacyChallengeButton.lua:162,172, Blizzard_LegacyAchievementOverrides.lua:1-57}`, `UI/Blizzard_LegacyChallengeTracker/Blizzard_LegacyChallengeTracker.lua:67-77`, `UI/Blizzard_FrameXMLBase/Constants.lua:99-107`, `UI/Blizzard_FrameXMLUtil/AchievementUtil.lua:4-5`, `UI/Blizzard_GroupFinder_VanillaStyle/Blizzard_LFGVanilla_Listing.lua:158,214-226`, `UI/Blizzard_RaidFrame/Mainline/RaidFrame.lua:150-190`.
3. Client DB2, wago.tools CSV for build 1.60.1.71139, fetched 2026-12-01 into `DB2/`:
   - Tables: DungeonEncounter (https://wago.tools/db2/DungeonEncounter/csv?build=1.60.1.71139), Map, Difficulty, Achievement, Achievement_Category, CriteriaTree, Criteria (same URL pattern).
   - JournalEncounter and JournalInstance return `{"errors":"Table not found."}`. Creature (189 rows) holds no boss names.
4. Installed Forever addons (`AO/`):
   - DBM: `DBM-Core/modules/CombatDetection.lua:97,329-456`, `DBM-Core/DBM-Core.lua:475-505,1403-1410`, `DBM-Core/modules/objects/GameVersion.lua:14`, `DBM-Party-Forever/TheDrownedCity/*.lua:5-7`, `DBM-Party-Forever/DBM-Party-Forever.toc`, `DBM-Party-Vanilla/Classic/BlackfathomDeeps/*.lua:8-11`, `DBM-Party-Vanilla/Shared/SunkenTemple/*.lua:9`.
   - Details: `Details/core/parser_nocleu1.lua:3863-3930`, `Details/Details_Camelot.toc:191`.
   - Curator 1.15.8: `Curator/Rewards.lua:55-57,125-200,1105-1125,1388,1651-1671,1850-1900`.
5. My Aquarium 1.9.1 (`MA/Core.lua:403-430,734,760-765`), as catalogued in `R/competitor-addons.md:41,98`.
6. This project:
   - Code and captures: `REPO/AzerothAquarium/Capture/Probe.lua:12-57,349-350`, `REPO/tools/forever_globals.lua`, `REPO/fixtures/captures/capture-20261201-043743-1.lua:25,50,64`.
   - Design: `D/gdd.md:79,133,283,559,804,809,813`, `D/owner-forks.md` (decided-beyond-fishing).
   - Research: `R/README.md:216`, `R/curator-addon.md:262`, `R/forever-api.md:7,276,282-286,311`, `R/forever-fishing.md:78,134,159-163,227`.
