# WoW Forever 1.60.1 API capabilities for Azeroth Aquarium

Date: 2026-12-01 · Status: research

## Summary

- **Catch detection: use `LOOT_READY` plus `IsFishingLoot()`.** Read the slots in the same handler, then commit each item when its `CHAT_MSG_LOOT` receipt arrives, matched by itemID. All of these are confirmed in game. Four installed Forever addons rely on `IsFishingLoot()`, and Blizzard's own Forever loot frame uses it too. **V**
- **Don't identify Fishing from channel events.** The spellID arrived secret in every `UNIT_SPELLCAST_CHANNEL_START` (708/708) and `CHANNEL_STOP` (597/597) the probe saw. It was a plain number in every `UNIT_SPELLCAST_SENT` (17,775/17,775). Spell events are only good for "cast started" effects. **V**
- **Fishing spell IDs come straight from client data.** In build 71139, skill line 356 holds two rank chains, both named "Fishing": 7620→7731→7732→18248 and 1240948→1240959→1240970→1240983. Vibe's 131474 is not in Forever's spell table. Which ID a cast actually carries is still unknown. **V / open**
- **Brief corrections.** `docs/checks.md` has no LOOT_READY entry. Two addon authors say LOOT_READY fires twice per window, but each of the probe's 3 loot traces shows it once. The auto-loot trace also shows `LOOT_CLOSED` twice and no `LOOT_OPENED`. Lifetime counts are LOOT_READY 648, LOOT_OPENED 167, LOOT_CLOSED 826. Handlers must be idempotent. **V / L**
- **Item data is complete.** `C_Item.GetItemInfo` (18 returns, can return nothing before the item is cached), `GetItemInfoInstant`, `Item:CreateFromItemID():ContinueOnItemLoad` and `ITEM_DATA_LOAD_RESULT` all exist. The classic globals (`GetItemInfo`, `GetSpellInfo`, `GetAddOnMetadata`, ...) are gone, and each has a C_ replacement. **V**
- **Raw fish are class 7, subclass 8.** In Forever's Item table that means Trade Goods / "Cooking". Tournament fish are not: 19803/19805/19806 are Miscellaneous/Junk and 19808 is a one-handed mace. So detect fish by ID tables, gated by `IsFishingLoot()`, not by class alone. **V**
- **Fishing skill is easy to read.** Blizzard's own Forever UI reads Fishing as the 4th return of `GetProfessions()`, then `GetProfessionInfo` (11 returns). This client's saved data, recorded through that path, shows Fishing 1/75 and Cooking 300/300. The global `GetNumSkillLines`/`GetSkillLineInfo` are gone, but `C_SkillInfo.GetSkillLineInfoByID(356)` exists and Forever addons use it as a second read. **V**
- **Fish can be real 3D creature models.** Forever addons render them with both `ModelScene` + actors (`SetModelByCreatureDisplayID`) and `PlayerModel:SetDisplayInfo`. Curator runs two actors in one scene. No local data exists on per-model cost, alpha or clipping: plan an in-game benchmark (`C_AddOnProfiler` is available). **V / I**
- **2D effects and icons all work.** FlipBook, Translation/Alpha/Scale/Path animations, `Texture:SetRotation`, mirroring through `SetTexCoord`, and `MaskTexture` are each used by working Forever addons. **V**
- **UI plumbing is the modern mainline set.** `Settings.Register*` and `AddonCompartmentFrame` exist, plus the TOC field `AddonCompartmentFunc`, `SlashCmdList`, `Bindings.xml`, `CreateFramePool`/`CreateActorPool`, and C-implemented `Mixin`/`CreateFromMixins`. LibDBIcon is bundled by 15 installed addons. `InterfaceOptions_AddCategory` is absent. **V**
- **Sound, time and world.** `SOUNDKIT` has 894 members, and Blizzard plays `SOUNDKIT.FISHING_REEL_IN` (3407) on fishing loot. `PlaySoundFile(fileID, "SFX")` returns a handle. `GetGameTime` and `C_DateAndTime.IsDayTime` exist. `C_Map.GetBestMapForUnit("player")` returns Classic uiMapIDs (Elwynn 1429), plus Forever's own zones (Riverglades 2548, Zephras Isle 2521). **V**
- **Fishing tournament.** Blizzard's Forever hotfix post confirms a weekly Stranglethorn Fishing Extravaganza. Whether it shows on the calendar to `C_Calendar.GetHolidayInfo` is unverified. **V / open**
- **Comms.** `C_ChatInfo.SendAddonMessage` limits are 16-character prefix and 255-byte message (AceComm source); the wiki gives 10 messages per prefix, refilling at 1 per second. Results 11/12 are AddOnMessageLockdown and TargetOffline. `C_EncodingUtil` has CBOR, JSON, Deflate/Zlib/Gzip and Base64 for export strings. **V / L**
- **Restrictions.** Nothing the tank needs (loot, item, skill, model, texture, settings calls) was secret or blocked in the probe. The secret values are cast-event spellIDs, `CHAT_MSG_SKILL` text (13/55), and `C_Calendar.GetDayEvent` (doc flag). LibForever-1.0 is MIT but no installed addon ships it, so don't depend on it; copy ideas from it only if tank sharing gets built. **V / I**
- **TOC: ship one unsuffixed `.toc` with `## Interface: 16001`.** Every Forever-native addon here does that. `_Forever`, `-Forever` and `_Camelot` suffixes also load. Blizzard's own TOCs use the game-type token `camelot`, and `[Game]` expands to `Camelot`. **V**

## Conventions

**Path prefixes.** Each one stands for an absolute path.

| Prefix | Absolute path |
|---|---|
| `AO/` | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/` (installed client 1.60.1.71139) |
| `WTF/` | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/WTF/Account/<account>/` (folder name withheld) |
| `FA/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/` (commit d7ba56e) |
| `UI/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/` (Blizzard's Lua for 71139, datamined mirror) |
| `VA/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/VibeAquarium/` (no licence: ideas only) |
| `SC/` | `/home/corey/.cache/azeroth-aquarium-scratch/forever-api/` (my scratch: downloaded DB2 CSVs and query scripts) |

**api.json references.** `api["functions"]["X"]` means `FA/docs/api.json`. That file is the probe dump of build **70862**; the installed client is **71139**. I checked the documented APIs this doc relies on against the 71139 `UI/Blizzard_APIDocumentationGenerated` files:
- **Names:** 86 of 86 are still present (`SC/tools/docdiff.py`).
- **Signatures:** 96 functions, events and widget methods have identical argument, return and payload names and types (`SC/tools/sigdiff.py`: 96 identical, 0 differ, 0 missing).

**api.json status.** `verified` means it is in Blizzard's docs and was seen in game. `undocumented` means it was **seen in game** but is missing from Blizzard's docs, not that it is absent (`FA/docs/index.md:8-17`). `ABSENT` means the name is not in the dump.

**Tags.** **V** VERIFIED (client data, probe dump, Blizzard's own UI code, or working Forever addon code). **L** LEAD (wiki, forum, addon comments or hand-entered data). **I** INFERRED (my reasoning).

## Corrections to the brief

| # | Brief says | Evidence says |
|---|---|---|
| 1 | "LOOT_READY firing twice (see docs/checks.md)" | `FA/docs/checks.md` checks only PLAYER_DEAD (once), MERCHANT_CLOSED and AUCTION_HOUSE_CLOSED (twice) (`:7-25`). The double LOOT_READY is an addon-author claim: `AO/Farscribe/Loot.lua:19,129-131` and `AO/Curator/Quests.lua:2057`. ForeverAPI's 3 "loot window" traces show one LOOT_READY each, and two LOOT_CLOSED in the auto-loot trace (`api["timeline"]["traces"]["loot window"]`). **V/L** |
| 2 | "~150 working Forever addons" | There are 145 folders. 35 of them declare `## AllowLoadGameType` lists without camelot/mainline, so they never load on Forever. They are most DBM-Party-* and LittleWigs_* expansion modules (not DBM-Party-Forever, DBM-Party-Vanilla or LittleWigs_Forever), GatherMate2Storage_*, TitanClassic and TitanRegen. I treat an addon as working only if it is Forever-native or its `WTF/SavedVariables/<Addon>.lua` exists. **V** |
| 3 | `api_feasibility_raw.txt`: `Settings.*` and `GameTooltip:SetItemByID/SetHyperlink` ABSENT | These are artifacts. They are Lua members, which the function index doesn't list. The in-game dump has `tables["Settings"]` with `RegisterCanvasLayoutCategory`, `RegisterAddOnCategory`, `OpenToCategory`, ... (`FA/dumps/1.60.1.70862/20261108-200900.json.gz`). They are defined at `UI/Blizzard_Settings_Shared/Blizzard_Settings.lua:134-174`. `GameTooltip:SetItemByID` is called by `AO/RoadToSixty/GearCard.lua:86` and `AO/NeedRoll/UI/Wishlist.lua:224`. **V** |
| 4 | Restrictions affect "probably none" of the calls | Mostly true, but cast events carry secret spellIDs (section i). `CHAT_MSG_SKILL` text was secret in 13 of 55. `C_Calendar.GetDayEvent` is flagged `SecretInChatMessagingLockdown`. **V** |

**Related findings that are not errors in the brief.**
- The global skill functions are gone, but `C_SkillInfo.GetNumSkillLines`, `GetSkillLineInfo` and `GetSkillLineInfoByID` are `verified` and used by Forever addons (`AO/OpenMap/Map/Extras.lua:287-293`, `AO/ForeverCCG/Systems/Professions.lua:120-131`). **V**
- Vibe's 131474 is not in Forever's SpellName table for build 71139 (`SC/dl-wago/SpellName_71139.csv`, source 11). Forever has two four-rank Fishing chains (section a3). **V**

## (a) Catch detection

### a1. Options compared

| Option | What it gives | Evidence | Verdict |
|---|---|---|---|
| `LOOT_READY(autoloot)` + `IsFishingLoot()` + slot getters | The exact fishing window and its items (ID, count, quality, quest flag) before auto-loot removes them | `IsFishingLoot` is undocumented, returned `boolean` in and out of combat (`api["functions"]["IsFishingLoot"]`). `LOOT_READY` was seen 648 times with arg `b`. Used by `AO/RoadToSixty/Gathering.lua:198-224,439-442`, `AO/Farscribe/Loot.lua:129-154`, `AO/Curator/Quests.lua:2057-2069,2441,2463-2464` and `AO/ForeverCCG/Systems/Professions.lua:296-320`. Blizzard: `UI/Blizzard_UIPanels_Game/Mainline/LootFrame.lua:127-141` (loaded through `[Family]\LootFrame.lua`, `UI/Blizzard_UIPanels_Game/Blizzard_UIPanels_Game.toc:127`) | **Primary.** **V** |
| `CHAT_MSG_LOOT` parse | Receipt: the item is in your bags, with a count. Says nothing about where it came from | 2,746 seen. Text was never secret (`api["events"]["CHAT_MSG_LOOT"].live.sigs`). Globals `LOOT_ITEM_SELF`, `LOOT_ITEM_SELF_MULTIPLE` and `LOOT_ITEM_PUSHED_SELF` exist (dump `globals`). Pattern use: `AO/RoadToSixty/Sources.lua:275-276`, `AO/Farscribe/Loot.lua:635-636` | **Commit signal**, tied to the snapshot. **V** |
| Bag diff (`BAG_UPDATE_DELAYED`, `C_Container`) | Net change in bag contents | Events verified (BAG_UPDATE_DELAYED seen 897). `C_Container.GetContainerItemInfo` returns a table (`api`). Has no notion of the source | Reconciliation only. **I** |
| `UNIT_SPELLCAST_*` with the Fishing spell | When a cast starts and stops | CHANNEL_START/STOP spellID secret in 708/708 and 597/597. CHANNEL castGUID is always nil. SENT spellID plain in 17,775/17,775 (`api["events"]`) | **Effects only** (bobber timer). **V** |

### a2. Event order (probe timeline, build 70862)

These traces are not fishing (no fishing trace exists): `api["timeline"]["traces"]["loot window"]`, 3 traces.

| Trace | Sequence, in ms from LOOT_READY |
|---|---|
| auto-loot gather | SUCCEEDED/STOP −2 → **LOOT_READY 0** → LOOT_SLOT_CLEARED 139 → **LOOT_CLOSED 139 ×2** → ITEM_PUSH 179 → **CHAT_MSG_LOOT 180** → BAG_UPDATE 182 → BAG_UPDATE_DELAYED 183. **No LOOT_OPENED.** |
| two manual windows | LOOT_READY 0 → LOOT_OPENED 252-255 → LOOT_CLOSED 263-264 |

What follows from these traces:
- Read the slots on LOOT_READY. With auto-loot the window can empty within about 140 ms, and LOOT_OPENED may never fire. `AO/RoadToSixty/Gathering.lua:437-438` says the same. **V**
- `CHAT_MSG_LOOT` can arrive **after** `LOOT_CLOSED`. **V**
- `LOOT_SLOT_CLEARED` is unreliable by slot number. "A window of money and an item fires LOOT_SLOT_CLEARED(1) twice" (`AO/Farscribe/Loot.lua:165-168`). **L**

### a3. Fishing spell IDs (client data, build 71139)

| Spell | Name | SkillLineAbility row (line 356) | Notes |
|---|---|---|---|
| 7620 → 7731 → 7732 → 18248 | Fishing ×4 | `SupercedesSpell` chain; `SkillupSkillLineID` 2943 | Classic ranks (Apprentice→Artisan) |
| 1240948 → 1240959 → 1240970 → 1240983 | Fishing ×4 | chain; `NumSkillUps` 0 | New in Forever. This client's Farscribe data recorded both 1240948 and 7620 as "Fishing" on line 356 (`WTF/SavedVariables/Farscribe.lua:1630-1633,1690-1693`) |
| 43308 | Find Fish | row 16032, trivial 1/1 | effect not checked |
| 7738 | Fishing Poles | AcquireMethod 1 | effect not checked |
| 1278067 | Bait and Tackle | AcquireMethod 2 | effect not checked |
| 1229745 / 1262990 / 1262998 | Fish Bowl / Fishing Rack / Fishing Hut | trivial at 20 / 140 / 300 | Fishing **recipes** (see design notes) |

Sources: `SC/dl-wago/SpellName_71139.csv` and `SkillLineAbility_71139.csv` (sources 9, 11). **V**

Supporting leads: `AO/AllTheThings/db/Camelot/ReferenceDB.lua:727` (`SkillToSpell[356]=7620`) and `:828` (`SpellToSkill[7620]=356`). **L**

**Recommendation.** Match the set of all eight IDs. As a fallback, compare the name with `C_Spell.GetSpellName(7620)`, and only after an `issecretvalue` guard. **I**

### a4. What Vibe and the installed addons do

| Addon | Approach | Cite |
|---|---|---|
| Vibe (competitor) | `CHAT_MSG_LOOT` parse plus a recently-fished time window (65 s; 12 s for unknown items). Spell match on 7620/131474 and on the name. Polls `UnitChannelInfo` every frame as a fallback for cast events it found unreliable on Forever. Fish classified by an ID list and name fragments. Never calls `IsFishingLoot` | `VA/Core/VibeFishin.lua:4095-4111,4114-4123,4126-4157,4160-4202,4761-4772,4955,797-833` |
| RoadToSixty | `LOOT_READY` (or `LOOT_OPENED`) → `IsFishingLoot()` → `GetNumLootItems` / `GetLootSlotLink` / `GetLootSlotInfo`; counts each slot on `LOOT_SLOT_CLEARED` | `AO/RoadToSixty/Gathering.lua:13-22,113-128,198-236,437-442` |
| Farscribe | Snapshot at `LOOT_READY` with `GetLootSlotType` (Enum.LootSlotType), 2 s re-read window; commits on the chat receipt within 5 s | `AO/Farscribe/Loot.lua:1-25,89-127,129-181` |
| Curator | `LOOT_READY` → `IsFishingLoot()==true`, de-duplicated within 1 s | `AO/Curator/Quests.lua:2057-2069` |
| ForeverCCG | `LOOT_OPENED` → `IsFishingLoot()` (guarded with `issecretvalue`); falls back to a channel-stop timestamp, which is also secret-guarded | `AO/ForeverCCG/Systems/Professions.lua:296-320,532-540` |

### a5. Pitfalls

- **Double-firing.** Guard both LOOT_READY and LOOT_CLOSED. Key the window on the first LOOT_READY and ignore repeats within 2 s, which is Farscribe's `REREAD_SECONDS` (`AO/Farscribe/Loot.lua:19`). **V/L**
- **Junk and treasure.** Classify each item with `GetItemInfoInstant`: class 15/0 is Junk, and `C_Container` reports `hasLoot` for containers. Keep explicit ID tables, because the tournament fish are classed 15/0 and 2/4 (section b3). **V/I**
- **Money and currency slots.** Skip them with `GetLootSlotType(slot)`: `Enum.LootSlotType` is None 0, Item 1, Money 2, Currency 3 (`api["enums"]["LootSlotType"]`). Blizzard does the same check at `UI/Blizzard_UIPanels_Game/Mainline/LootFrame.lua:92-96`. **V**
- **Stacks.** The count is the 3rd return of `GetLootSlotInfo`, or "x%d" in `LOOT_ITEM_SELF_MULTIPLE`. **V**
- **Uncached items.** The loot link always carries the item ID. Name and quality may need `ITEM_DATA_LOAD_RESULT` (section b). **V**
- **Full bags.** The item stays in the window and no receipt arrives, so committing on the receipt avoids phantom catches. **I**
- **Pools versus open water.** Not determined. `GetLootSourceInfo(slot)` returns a GUID plus count per source (`AO/QuestieTrace/Modules/Trackers/Loot.lua:23-24`). Whether a school's GameObject GUID differs from the bobber's needs an in-game capture. **open**
- **No runtime catch data.** No fishing-loot rows exist in this client's recorder saved data (Farscribe, RoadToSixty, QuestieTrace, ProfPlanner); the characters' Fishing is 1/75. **not found**

## (b) Item data

| API | Shape (api.json) | Status / evidence |
|---|---|---|
| `C_Item.GetItemInfo(item)` | 18 returns: name, link, quality, itemLevel, minLevel, type, subType, stackCount, equipLoc, texture(fileID), sellPrice, classID, subclassID, bindType, expansionID, setID?, isCraftingReagent, itemDescription. `MayReturnNothing` | verified; probe got 18 values in and out of combat |
| `C_Item.GetItemInfoInstant(item)` | itemID, type, subType, equipLoc, icon, classID, subClassID | verified; needs no cache (`FA/docs/relocated.md:85`). Used for class lookup at `AO/RoadToSixty/Gathering.lua:104-109` |
| `C_Item.GetItemIconByID` / `GetItemQualityByID` / `GetItemNameByID` | fileID? / ItemQuality? / string? | verified |
| `C_Item.RequestLoadItemDataByID(item)` → `ITEM_DATA_LOAD_RESULT(itemID, success)` | async load | verified; event seen 41,898 times. Used at `AO/NeedRoll/Core/Items.lua:16-19` |
| `GET_ITEM_INFO_RECEIVED(itemID, success)` | async | verified, seen 977. Used at `AO/RoadToSixty/Gathering.lua:319-324` |
| `Item:CreateFromItemID(id):ContinueOnItemLoad(fn)` | Lua mixin | dump `tables["Item"]`, `tables["ItemMixin"]`; defined at `UI/Blizzard_ObjectAPI/Mainline/Item.lua:40,330`; used at `AO/RoadToSixty/GearScreen.lua:115` |
| `C_Item.GetItemSubClassInfo(class, sub)` / `GetItemClassInfo(class)` | localized names | verified; used at `AO/Syndicator/Search/CheckItem.lua:2190` (Syndicator's saved variables exist) |
| `C_Item.IsItemDataCachedByID` / `DoesItemExistByID` / `GetItemQualityColor(q)` | bool / bool / r, g, b, hex | verified |

### b1. Relevant enums (all `verified`, `api["enums"]`)

- **`Enum.ItemClass`:** Consumable 0, Tradegoods 7, Recipe 9, Questitem 12, Miscellaneous 15, Profession 19, Housing 20.
- **`Enum.ItemMiscellaneousSubclass`:** Junk 0, Reagent 1, CompanionPet 2, Holiday 3, Other 4, Mount 5.
- **`Enum.ItemWeaponSubclass.Fishingpole`:** 20.
- **`Enum.ItemRecipeSubclass.Fishing`:** 9.
- **`Enum.ItemProfessionSubclass.Fishing`:** 9.
- **`Enum.Profession.Fishing`:** 10.
- **`Enum.LootSlotType`** (above). **`Enum.ItemQuality`:** Poor 0 to WoWToken 8.

There is **no** Trade Goods subclass enum. Use the DB values instead: subclass 8 is "Cooking", 7 "Metal & Stone", 9 "Herb" (`SC/dl-wago/ItemSubClass_71139.csv`, source 8; matches `AO/RoadToSixty/Gathering.lua:68`). **V**

### b2. Classic globals that are gone, and their replacements

Source: `FA/docs/relocated.md`. Every row was checked against the 70862 dump.

| Gone | Use | relocated.md |
|---|---|---|
| `GetItemInfo`, `GetItemInfoInstant`, `GetItemIcon`, `GetItemCount`, `GetItemQualityColor` | `C_Item.*` (same returns, plus an 18th) | :83-87 |
| `GetSpellInfo` | `C_Spell.GetSpellInfo` (returns a table, no rank), `C_Spell.GetSpellName`/`GetSpellTexture` | :21, :113 |
| `GetAddOnMetadata`, `IsAddOnLoaded` | `C_AddOns.*` | :78, :121 |
| `GetNumSkillLines`, `GetSkillLineInfo` | `C_SkillInfo.*` (returns a table) | :37, :20 |
| `GetContainerItemInfo`/`NumSlots`/`ItemLink` | `C_Container.*` | :27-28, :80 |
| `SendAddonMessage`, `RegisterAddonMessagePrefix` | `C_ChatInfo.*` (returns enum result codes) | :143, :48 |

Also gone, not in the table above:
- `GetCoinTextureString`, `InterfaceOptions_AddCategory` and the global `GetTradeSkillLine` are absent from the dump. Use `C_CurrencyInfo.GetCoinTextureString` (`api`) and `Settings.*`. **V**
- `GetWeaponEnchantInfo` survives only as a deprecated Lua shim (`api["functions"]["GetWeaponEnchantInfo"].ui_lua` = `Blizzard_Deprecated/Shared/Deprecated_12_1_0.lua`). Prefer `C_Item.GetWeaponEnchantInfo(slot)`. **V**

### b3. Fish item classes (Forever Item DB2, build 71139)

Source 7, `SC/dl-wago/Item_71139.csv`. Names come from `AO/AtlasLootContinued_Crafting/data.lua:1910-1929`, `AO/NeedRoll/Data/Collections/FishingExtravaganza.lua:12-25` and `AO/ProfPlanner/CommunityData.lua:3079-3081`.

| Items | ClassID / SubclassID |
|---|---|
| Raw fish: 6291, 6289, 6303, 6308, 4603, 8365, 13754, 21071, 21153, and 13888 Darkclaw Lobster | **7 / 8** (Trade Goods / Cooking) |
| Tournament: 19803, 19805, 19806 | 15 / 0 (Misc / Junk) |
| Tournament: 19808 Rockhide Strongfish | 2 / 4 (one-handed mace) |
| Forever camp items: Fishing Rack 279965, Fishing Hut 279966, Fish Bowl 279967 | 0 / 8 |
| Arcanite Fishing Pole 19970 | 2 / 20 |

The Item DB2 has 32,011 rows, a Classic-sized item table. **V**

## (c) Fishing skill

**Recommended reads, in order** (**I**, built on the **V** evidence that follows):
1. `local _, _, _, fish = GetProfessions()`, then `GetProfessionInfo(fish)` for rank, maxRank and skillLine. This is the best-evidenced path: Blizzard's own Forever UI uses it, and the 1/75 runtime values below came from Farscribe's reader on this path.
2. Cross-check or fall back with `C_SkillInfo.GetSkillLineInfoByID(C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Fishing))` for `.rank`, `.maxRank` and `.modifier`. Blizzard maps skill lines this way at `UI/Blizzard_FrameXMLBase/Constants.lua:18`. Only addon code backs this read for Fishing (OpenMap hard-codes 356 at `AO/OpenMap/Map/Extras.lua:280-293`; ForeverCCG `:120-131`); no runtime capture shows its Fishing row.
3. Refresh on `SKILL_LINES_CHANGED` (verified, seen 201).

Evidence:
- **C_SkillInfo.** The probe saw `C_SkillInfo.GetSkillLineInfo(1)` return a `SkillLineAttributes` table in and out of combat. Fields: skillID, name, isHeader, isCollapsed, rank, tempPoints, modifier, maxRank, isAbandonable, stepCost, rankCost, minLevel, costType, parentSkillLineID, skillLineCategoryID, description (`api["functions"]["C_SkillInfo.GetSkillLineInfo"]`, `api["structures"]["SkillLineAttributes"]`). Curator iterates it at `AO/Curator/Rewards.lua:1775-1789`. **V**
- **GetProfessions.** It is undocumented and the probe got **7** returns. Blizzard's Forever UI names them `prim1, prim2, sec1..sec5` (`UI/Blizzard_Professions/Camelot/Blizzard_ProfessionsFrame.lua:4`) and `prof1, prof2, faid, fish, cook` (`UI/Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBook.lua:21`). Fishing is the **4th** return. Returns 6 and 7 have no known meaning. **V**
- **GetProfessionInfo.** Blizzard unpacks 11 returns: name, texture, rank, maxRank, numSpells, spellOffset, skillLine, rankModifier, specializationIndex, specializationOffset, skillLineName (`UI/Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBook.lua:55`). Farscribe uses positions 1/3/4/7 (`AO/Farscribe/Professions.lua:56-75`). **V**
- **Pitfall:** `C_TradeSkillUI.GetProfessionInfoBySkillLineID` can return `skillLevel == 0 and maxSkillLevel == 0`. Blizzard's own Forever ProfessionsBook then falls back to GetProfessionInfo's rank and maxRank (`UI/Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBook.lua:29-36`). Don't use it alone. **V**
- **Child skill line.** SkillLine 2943 is "Fishing" with ParentSkillLineID 356 and ParentTierIndex 4 (`SC/dl-wago/SkillLine_71139.csv`). The four classic cast spells skill up 2943 (SkillLineAbility `SkillupSkillLineID`). `GetProfessionInfo` still reports skillLine 356 with rank and max (next bullet). If a read of 356 ever returns 0, try 2943. **V / I**
- **Runtime values in this client.** Farscribe's `GetProfessions` → `GetProfessionInfo` reader (`AO/Farscribe/Professions.lua:56-75`) stored `Fishing {max=75, sl=356, r=1}`, `Cooking {max=300, r=300}` and `First Aid {max=150, r=140}` (`WTF/SavedVariables/Farscribe.lua:12215-12241`). RoadToSixty stored `Fishing {1, 75, 136245}` (`WTF/SavedVariables/RoadToSixty.lua:8509-8513`); I did not trace which API it used. **V**
- **Is it vanilla-style 1-300?** The four-rank chain exists, and Cooking reaches 300/300 (V). WhatsTraining's Forever data gives Journeyman at 50 (trainer), Expert at 125 (book 16083, vendor), Artisan at 225 (quest 6607), and Forever recipes up to 300 (`AO/WhatsTraining/Crafting/Recipes/Camelot/Fishing.lua:3-10`) (L). ForeverCCG assumes `MAX_SKILL = 300` (`AO/ForeverCCG/Systems/Professions.lua:37`) (L). Conclusion: a vanilla-style ladder with caps 75/150/225/300 (**I**, consistent with all of the above).
- **Skill-up chat is unreliable.** `CHAT_MSG_SKILL` text was secret in 13 of 55 events and is flagged `SecretInChatMessagingLockdown` (`api["events"]["CHAT_MSG_SKILL"]`). Don't parse it; re-read on `SKILL_LINES_CHANGED`. **V**

## (d) Rendering fish

### d1. 3D: ModelScene versus PlayerModel

| | ModelScene + ModelSceneActor | PlayerModel |
|---|---|---|
| Present | 265 / 107 methods (`api["widgets"]`) | 307 methods |
| Load a creature | `actor:SetModelByCreatureDisplayID(id[, useActivePlayerCustomizations]) → success`; `SetModelByFileID(asset[, useMips])` | `SetDisplayInfo(displayID[, mountDisplayID])`, `SetCreature(creatureID[, displayID])` |
| Place and animate | `SetPosition(x,y,z)`, `SetYaw/SetPitch/SetRoll`, `SetScale`, `SetAlpha`, `SetAnimation(anim[, variation, speed=1, offsetSec=0])`, `SetPaused`, `SetDesaturation`, `SetSpellVisualKit`, `PlayAnimationKit` | `SetFacing`, `SetPosition`, `SetCamDistanceScale`, `SetPortraitZoom`, `SetModelScale`, `SetAnimation(anim[, variation])`, `SetModelAlpha`, `SetKeepModelOnHide` |
| Camera and scene | `SetCameraPosition`, `SetCameraOrientationByYawPitchRoll`, `SetCameraFieldOfView/NearClip/FarClip`, `SetLightAmbientColor/DiffuseColor/Direction`, `SetFogColor/Near/Far`, `Project3DPointTo2D(x,y,z) → x2d, y2d, depth`, `SetAllowOverlappedModels` | `SetCamera(index)`, `SetLight(enabled, light)`, `SetViewTranslation` |
| Forever addons using it | Curator cards and cinematics (`AO/Curator/UI/Card.lua:498-528,462-485`); **2 actors in one scene** (`AO/Curator/UI/Cinematic.lua:452-485`); NodeSight (`AO/NodeSight/SparkleWindow.lua:813-819,2603-2606`); ExtendedVendorForever with a Blizzard scene template (`AO/ExtendedVendorForever/Forever.lua:124-131`) | ForeverCCG cards (`AO/ForeverCCG/UI/CardFX.lua:413-443`), FlightMinigames mascot (`AO/FlightMinigames/Games/PegCraft/Mascot.lua:79-144`), Podium (`AO/Podium/Podium.lua:2968-2969,3302-3304`), NeedRoll `SetCreature` (`AO/NeedRoll/UI/MapEdit.lua:1462-1477`) |

Signatures come from `api["widgets"][W]["methods"][M].doc`, dumped in `SC/wsig_modelscene.txt` and `SC/wsig_model_frame_tex.txt`. **V**

Pitfalls:
- `CreateActor(name, template)` lists **no return** in the client docs (both 70862 and 71139: `UI/Blizzard_APIDocumentationGenerated/FrameAPIModelSceneFrameDocumentation.lua:18-27`). Working code receives the actor as the first return and tries a nil template first, then `"ModelSceneActorTemplate"` (`AO/Curator/UI/Card.lua:503-509`). **V**
- Bounding boxes: the docs say `GetActiveBoundingBox()` returns two vector3. Curator accepts **either** two vectors or six numbers, and waits for `actor:IsLoaded()` (`AO/Curator/UI/Card.lua:108-133`). **V**
- Models load asynchronously. Re-frame on `OnModelLoaded` for PlayerModel (`AO/FlightMinigames/Games/PegCraft/Mascot.lua:107`), or poll `IsLoaded()` for actors (Curator `Poll`). **V**
- `SetAllowOverlappedModels(true)` is used when several model widgets share the screen (`AO/Curator/UI/Cinematic.lua:470-471`). **V**
- **Clipping.** A model "draws past its frame". FlightMinigames clips a PlayerModel with a parent frame set to `SetClipsChildren(true)` (`AO/FlightMinigames/Games/PegCraft/Mascot.lua:71-80`). That is one working datapoint. The wiki page only notes that clipping also flattens render layers (source 15). Whether actors inside a ModelScene are clipped to the scene rect is untested. **V (PlayerModel) / open (ModelScene)**
- **Cost and alpha.** No local or primary data exists on draw cost per model, the cost of N PlayerModels versus N actors in one scene, or whether `SetAlpha`/parent alpha fades models. `Frame:SetIsFrameBuffer` exists (docs) and is untested. **not found**
- **Fish display IDs** are not covered here (assets topic).

**Recommendation (I).**
- Build one `ModelScene` per tank, with actors from `CreateActorPool(parent, template, resetFunc, capacity)` (`UI/Blizzard_SharedXMLBase/Pools.lua:748,860`).
- Use `Project3DPointTo2D` for clicks and labels. One camera, light and fog setup then serves every fish.
- Before choosing, benchmark in game: 5/15/30 actors versus PlayerModels, reading `C_AddOnProfiler.GetAddOnMetric(name, Enum.AddOnProfilerMetric.RecentAverageTime)` (milliseconds; `api["functions"]`, `AddOnProfilerMetric` enum) and `GetFramerate()`.

### d2. 2D alternatives

All of these are present and used by Forever addons. **V**

| Technique | API (signature from `api["widgets"]`) | Working example |
|---|---|---|
| Item icon as a fish | `C_Item.GetItemIconByID(id)` → fileID (raw-fish icons 133887-134301 in source 7) | Vibe draws fish as item icons, with no 3D models (`VA/Core/VibeFishin.lua:1221,1746`) |
| Swim paths | `AnimationGroup:CreateAnimation("Translation"/"Path"/"Rotation"/"Scale"/"Alpha")`; `Path:CreateControlPoint(name?, template?, order?)`; `SetDuration`, `SetSmoothing`, `SetStartDelay`, `SetOrder`; `AnimationGroup:SetLooping`, `Play(reverse?, offset?)` | `AO/Podium/Podium.lua:2820-2822` (`Translation:SetOffset(0, -dist)`, Alpha); 73 Lua files in 30 installed addons create these types |
| Sprite sheet | `FlipBook:SetFlipBookRows/Columns/Frames/FrameWidth/FrameHeight` | `AO/FlightMinigames/Games/PegCraft/PegCraft.lua:7846-7855` (atlas `UI-HUD-ActionBar-Proc-Loop-Flipbook`, guarded by `HasAtlas`) |
| Turn and face | `Texture:SetRotation(radians[, normalizedRotationPoint])`; `SetTexCoord(1,0,0,1)` to mirror | `AO/NodeSight/Arrow.lua:159`; `AO/Curator/UI/Lair.lua:176` |
| Round masks | `Frame:CreateMaskTexture()` + `Texture:AddMaskTexture(mask)` | `AO/FlightMinigames/Games/PegCraft/Mascot.lua:88-92` |
| Tint and glow | `SetVertexColor`, `SetDesaturated`, `SetBlendMode("ADD")`, `SetGradient` | `AO/FlightMinigames/Games/PegCraft/PegCraft.lua:7843` |

api.json mis-joins to correct in stubs:
- `Translation:SetOffset` and `ControlPoint:SetOffset` show the TextureCoordTranslation doc (`offsetU, offsetV`). Real calls pass x, y (`AO/Podium/Podium.lua:2820`). **V**

## (e) UI plumbing

| Need | Use | Evidence |
|---|---|---|
| Options panel | `Settings.RegisterCanvasLayoutCategory(frame, name)` + `Settings.RegisterAddOnCategory(category)`, or `Settings.RegisterVerticalLayoutCategory(name)` with `Settings.RegisterAddOnSetting(cat, variable, key, tbl, type, name, default)` and `Settings.CreateCheckbox(cat, setting, tooltip)`. Open with `Settings.OpenToCategory(categoryID)` | Defined at `UI/Blizzard_Settings_Shared/Blizzard_Settings.lua:134,144,154,162,174,388`. Canvas: `AO/RoadToSixty/Options.lua:397-411`. Vertical: `AO/LootTriage/Settings.lua:229,245,275` and `AO/NodeSight/Settings.lua:64-73`. `InterfaceOptions_AddCategory` is absent (dump). **V** |
| Minimap / compartment | Either the TOC field `## AddonCompartmentFunc` (+`OnEnter`/`OnLeave`), which Blizzard reads at `UI/Blizzard_Minimap/Mainline/AddonCompartment.lua:102-106`, or `AddonCompartmentFrame:RegisterAddon{text, icon, func, funcOnEnter, funcOnLeave}` (`:152-164`) | `AddonCompartmentFrame` is a Button in the dump. TOC: `AO/RoadToSixty/RoadToSixty.toc:6` with `AO/RoadToSixty/MinimapButton.lua:117`. Runtime: `AO/Farscribe/Indicator.lua:84-104`. **V** |
| Classic minimap button | LibDBIcon-1.0 + LibDataBroker-1.1, bundled by 15 installed addons (Atlas, DBM-Core, Questie, WhatsTraining, ...); LibDBIcon also registers into the compartment | `AO/WhatsTraining/libs/LibDBIcon-1.0.lua:623-676`. **V** |
| Slash commands | `SLASH_X1 = "/x"; SlashCmdList.X = fn` | dump `tables["SlashCmdList"]`; `AO/RoadToSixty/Core.lua:445-446`. **V** |
| Saved data | TOC `## SavedVariables` (account) and `## SavedVariablesPerCharacter` | `AO/RoadToSixty/RoadToSixty.toc:8-9`. Vibe uses per-character only (`VA/VibeFishin.toc:6`). **V** |
| Key bindings | `Bindings.xml` with `<Binding name=".." category="..">` | `AO/OpenMap/Bindings.xml:4-12` (24 Bindings.xml files are installed). **V** |
| Pools | `CreateFramePool(frameType, parent, template, resetFunc, forbidden, postCreate, capacity)`, `CreateTexturePool`, `CreateObjectPool(createFunc, resetFunc, capacity)`, `CreateActorPool`; these are secure aliases | `UI/Blizzard_SharedXMLBase/Pools.lua:732-752,856-863`; `AO/RareScanner/RareScanner.lua:371`. **V** |
| Mixins | `Mixin(obj, ...)` and `CreateFromMixins(...)` are **C functions** here | `api["functions"]["Mixin"]` verified, `FrameScriptDocumentation.lua`. **V** |
| Menus | `MenuUtil` (modern menus) | dump `tables["MenuUtil"]`. **V** |
| Dragging | `SetMovable` + `StartMoving`/`StopMovingOrSizing`; `SetResizable` + `SetResizeBounds` | Docs flag `StartMoving`/`StartSizing`/`SetFrameStrata` as `IsProtectedFunction`, yet Forever addons call them on their own frames (`AO/RoadToSixty/WhatsNew.lua:142`). Avoid them in combat (I). **V** |

## (f) Sound and music

- **`PlaySound(soundKitID[, channel])`** is undocumented but in game. It returns `willPlay, soundHandle` (`UI/Blizzard_EncounterJournal/Mainline/Blizzard_MonthlyActivities.lua:1353`); channel "SFX" at `UI/Blizzard_FrameXML/Timer.lua:328`. `StopSound(handle)` at `...MonthlyActivities.lua:828`. **V**
- **`SOUNDKIT` is present.** It has 894 non-function members (dump `tables["SOUNDKIT"]`; 886 numeric lines in the source file), loaded from `[Family]\SoundKitConstants.lua` (`UI/Blizzard_SharedXML/Blizzard_SharedXML.toc:163`). Useful entries: `FISHING_REEL_IN = 3407` (`UI/Blizzard_SharedXML/Mainline/SoundKitConstants.lua:74`), which Blizzard plays when `IsFishingLoot()` (`UI/.../LootFrame.lua:138-139`), plus `LOOT_WINDOW_COIN_SOUND = 120` (:3) and `UI_EPICLOOT_TOAST = 31578` (:120). Forever addons use `IG_*` kits (`AO/LootTriage/SettingsWindow.lua:274`). **V**
- **`PlaySoundFile(fileID | "Interface\\AddOns\\..ogg", channel)`** returns `ok, handle`. FileDataIDs: `AO/FlightMinigames/Games/PegCraft/PegCraft.lua:1239-1241`, `AO/FlightMinigames/Games/GemWaves/GemWaves.lua:322-326` (567428), `AO/ShortestPathForever/UI/Alert.lua:26,38` (566652, channel "Master"). Addon `.ogg` files: `AO/FlightMinigames/UI/Media.lua:122-125`. **V**
- **`C_Sound.PlaySound(soundKitID, uiSoundSubType, forceNoDuplicates, runFinishCallback, overridePriority?, volumeOverride?) → success, handle`** and `PlaySoundWithOptions(params)` are verified docs. The `UISoundSubType` enum is not in api.json. **V / not found**
- **Channels.** Forever code passes "SFX" (Blizzard: 2 call sites in the 71139 UI; addons above) and "Master" (`AO/ShortestPathForever/UI/Alert.lua:38`). **V**
  - The client has volume and enable CVars for Master, SFX, Music, Ambience and Dialog (`FA/docs/cvars.md:1575-1611`), so those are the likely channel names. Only SFX and Master were seen passed. **I**
  - `PlayMusic`/`StopMusic` exist (undocumented), but no Forever addon was found using them. **V**

## (g) Time and world

| Need | Use | Evidence |
|---|---|---|
| In-game day/night | `GetGameTime() → hour, minute` (verified); `C_DateAndTime.IsDayTime() → bool` (verified) | `AO/TitanClock/TitanClock.lua:56` (its TOC lists 16001 and Titan's saved variables exist; a comment at :37 warns about UTC/DST on Linux) |
| Real time | `GetServerTime()`, `time()`/`date()` (in game), `C_DateAndTime.GetCurrentCalendarTime() → {year, month, monthDay, weekday, hour, minute}`, `GetServerTimeLocal()`, `GetSecondsUntilDailyReset()` | verified (`api`) |
| Holidays and tournament | `C_Calendar.OpenCalendar()`, then wait for `CALENDAR_UPDATE_EVENT_LIST` (seen 2) and call `GetNumDayEvents(0, day)` / `GetHolidayInfo(0, day, i) → {name, description, texture, startTime?, endTime?}`. Prefer GetHolidayInfo: `GetDayEvent` is flagged `SecretInChatMessagingLockdown` | Questie calls `OpenCalendar()` **and** `SetMonth(0)` because OpenCalendar alone was unreliable (`AO/Questie/Database/Corrections/Holidays/QuestieEvent.lua:154-164,216-229`); `AO/AllTheThings/src/Settings/Pages/General.lua:923-927` |
| Zone text | `GetZoneText`, `GetSubZoneText`, `GetRealZoneText(mapID?)`, `GetMinimapZoneText` (verified); events `ZONE_CHANGED_NEW_AREA`/`ZONE_CHANGED`/`ZONE_CHANGED_INDOORS` | Text is **stale** at PLAYER_ENTERING_WORLD (30 of 57 entries changed within 3 s) and at ZONE_CHANGED_NEW_AREA (10 of 91). Re-read after a delay (`FA/docs/checks.md:27-41`) |
| Map IDs | `C_Map.GetBestMapForUnit("player") → uiMapID?`, `C_Map.GetMapInfo(id) → {mapID, name, mapType, parentMapID, flags}` | Returned a number for "player" in every watched situation (`api["watch"]["situations"][*]["runs"]["player"]`). Forever uses **Classic uiMapIDs**: Elwynn 1429, Stranglethorn 1434, Stormwind 1453; Forever zones Riverglades 2548 and Zephras Isle 2521 (`AO/QuestieDB/support/Forever/Zones/areaIdToUiMapId.lua:1-3,77,91,705,1045-1046`, header "Reviewed Forever DBC relationships through build 1.60.1.70291"; `AO/OpenMap/Data/Forever/Levels.lua:51-54`). `FA/lib/LibForever-1.0/Base.lua:190-196` (`IsClassicWorld`) |

Status of the tournament:
- **It exists.** Blizzard's Forever hotfix post (Nov 13, 2026) says the weekly fishing tournament was improved by letting many more players per ruleset win (source 12; wording relayed by a page-fetch tool). Leads: `AO/NeedRoll/Data/Hotfixes.lua:302-303`, `AO/AllTheThings/db/Camelot/Categories/Holidays.lua:5`. **V**
- **Calendar visibility is unknown.** **open**

Avoid `UnitPosition("player")`: it returned nil x/y/z in all party/instance situations (`api["watch"]`). **V**

## (h) Comms (optional tank sharing)

| Item | Fact | Evidence |
|---|---|---|
| Send / receive | `C_ChatInfo.RegisterAddonMessagePrefix(prefix) → Enum.RegisterAddonMessagePrefixResult` (0 Success, 1 Duplicate, 2 Invalid, 3 MaxPrefixes); `SendAddonMessage(prefix, msg, chatType?, target?) → Enum.SendAddonMessageResult` (0-12, including 3 AddonMessageThrottle, 11 AddOnMessageLockdown, 12 TargetOffline); `CHAT_MSG_ADDON(prefix, text, channel, sender, target, zoneChannelID, localID, name, instanceID)` | `api` (verified); CHAT_MSG_ADDON seen 3,846 times. **V** |
| Limits | Prefix ≤ 16 characters, message ≤ 255 bytes | `FA/lib/AceComm-3.0/AceComm-3.0.lua:61-62,95`. **V** |
| Throttle | 10 messages per prefix, refilling at 1/s; WHISPER outside instances exempt; server may change this | source 14. **L** |
| Client queueing | ChatThrottleLib: MAX_CPS 800, BURST 4000 | `FA/lib/AceComm-3.0/ChatThrottleLib.lua:60-65`. **V** |
| Lockdown | `C_ChatInfo.InChatMessagingLockdown()` exists. `AreOutgoingAddonChatMessagesRestricted()` "read true on Forever while add-on messages kept arriving", so test-send instead of trusting it. LibForever queues sends during lockdown | `FA/lib/LibForever-1.0/Net.lua:1-8`. **V/L** |
| Who can send | Forever 1.60.1 blocked Trial/Veteran accounts from sending addon messages | source 14. **L** |
| No public chat | Addons cannot say, yell or emote (blocked from timers) | `FA/docs/checks.md:83-90`. **V** |
| Export strings | `C_EncodingUtil.SerializeCBOR(value?, options?)`/`DeserializeCBOR(src)`, `SerializeJSON`/`DeserializeJSON`, `CompressString(src, method=Deflate, level=Default)`/`DecompressString(src, method)`, `EncodeBase64(src, variant=Standard)`/`DecodeBase64`. `Enum.CompressionMethod` is Deflate 0, Zlib 1, Gzip 2 | `api` (verified); dump `tables["C_EncodingUtil"]`; CBOR → compress → base64 at `AO/GlowingBars/GlowingBars.lua:6359-6365`; decode at `AO/ShortestPathForever/Routing/PathGrid.lua:149-150`. **V** |

## (i) Restrictions, secret values, taint, LibForever

**Rule.** Addon code may not compare, add, format or branch on a secret value. It may pass one to widget setters marked `AllowedWhenTainted`. Test with `issecretvalue(v)` (verified, `FrameScriptDocumentation.lua`). Sources: `FA/lib/LibForever-1.0/Secret.lua:3-8`, `FA/lib/LibForever-1.0/Base.lua:196-210`. **V**

| Call or event | Observed | Impact on the tank |
|---|---|---|
| `UNIT_SPELLCAST_CHANNEL_START` / `_STOP` spellID | secret 708/708 and 597/597 (all units) | never identify Fishing from these |
| `UNIT_SPELLCAST_START` / `_STOP` spellID | secret 4,254/4,439 and 4,071/4,226 | avoid |
| `UNIT_SPELLCAST_SUCCEEDED` spellID | secret 3,464/15,305 | usable, behind a guard |
| `UNIT_SPELLCAST_SENT` spellID | plain 17,775/17,775 (target arg secret 10,400×) | best cast signal |
| `UnitChannelInfo` | doc flag `SecretWhenUnitSpellCastRestricted`; probe saw no channel | guard; Vibe polls it unguarded (`VA/Core/VibeFishin.lua:4116-4117`) |
| `IsFishingLoot`, `C_Item.*`, `C_SkillInfo.GetSkillLineInfo`, `GetGameTime`, zone text | plain in and out of combat | safe |
| `CHAT_MSG_LOOT` text / `CHAT_MSG_SKILL` text | plain 2,746/2,746 / secret 13/55 | parse loot; don't parse skill-ups |
| Model, texture and animation setters | `SecretArguments` allowed; we pass plain numbers | safe |
| `SendAddonMessage` | `SecretArguments: NotAllowed`; lockdown result 11 | gate it, retry later |

Sources for the counts: `api["events"][*].live.sigs` and `api["functions"][*].outside/combat`; combat getter changes in `FA/docs/restrictions.md:5-130`. **V**

**Blocked and forbidden calls.**
- The probe hit `ADDON_ACTION_FORBIDDEN`/`BLOCKED` only on `C_Discord.*`, `C_HousingDecor.GetAllPlacedDecor`, `C_Navigation...`, guild MOTD reads in combat and similar (`FA/docs/restrictions.md:140-190`). None of these are on our path. **V**
- `C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType.Combat|Encounter|ChallengeMode|PvPMatch|Map|Chat)` and `ADDON_RESTRICTION_STATE_CHANGED` (seen 994) let us pause comms and effects (`FA/docs/systems/RestrictedActionsConstants.md`). **V**

**LibForever-1.0** (MIT, `FA/lib/LICENSE`).
- **Modules:** Compat (classic replacements), Secret, combat queue, Names (first/last names), Net (compressed messages, lockdown queue), Say, SavedVars (`FA/lib/README.md:5-12`). **V**
- **Dependencies:** Net needs LibStub, CallbackHandler and AceComm with ChatThrottleLib (`FA/lib/README.md:20-29`). **V**
- **No installed addon ships it** (searched the mirror of all 8,984 Lua/XML/TOC files). **V**
- **Recommendation (I).** Don't add a dependency. Write roughly 30 lines of our own: an `issecretvalue` guard and an after-combat queue. If tank sharing ships, copy the *patterns* from Net: Z/T framing, a lockdown queue, and a test send. Vendor the code only if needed (MIT permits it; keep the licence file).

## (j) TOC

| Question | Answer | Evidence |
|---|---|---|
| File naming | **Ship one unsuffixed `AzerothAquarium.toc` with `## Interface: 16001`.** All 21 Forever-native addons checked do this (NeedRoll, OpenMap, Curator, Farscribe, ProfPlanner, NodeSight, ForeverCCG, ShortestPathForever, ...) | e.g. `AO/OpenMap/OpenMap.toc:1`, `AO/NeedRoll/NeedRoll.toc:1`. **V** |
| `_Forever` / `-Forever` | Both load | `AO/Questie/Questie.toc:1-8` is an `Interface: 00000` fallback with no saved variables, yet `WTF/SavedVariables/Questie.lua` (81 KB) exists, so `Questie_Forever.toc` (`:1`) loaded. QuestieTrace ships only `-Classic` (no 16001) and `-Forever` (`:1`), and its saved variables exist. **V/I** |
| `_Camelot` | Loads | AtlasLootContinued ships only `_Camelot` (16001), `_TBC`, `_Vanilla` and `_Wrath` TOCs, and its saved variables exist. `checkAddonVersion` stays at the default 1 (`FA/docs/cvars.md:507`; not overridden in Config.wtf). **V/I** |
| Game-type token | Blizzard's own TOCs use `camelot` (210 `AllowLoadGameType camelot` lines), never `forever`. `[Family]` = Mainline; `[Game]` = `Camelot` | `UI/*/*.toc` survey; `AO/WhatsTraining/WhatsTraining.toc:9-13,31,47,58-66` with `Classes/Camelot`; `AO/AllTheThings/AllTheThings.toc:40,97` with `db/Camelot`. The wiki lists `_Forever`/`_Camelot` and says Camelot "may be changed to Forever in the future" (source 13). **V/L** |
| Fields | `## Title`, `## Notes`, `## Category` (AddOn list header; `AO/Questie/Questie_Forever.toc:14`), `## IconTexture` (`AO/RoadToSixty/RoadToSixty.toc:5`), `## AddonCompartmentFunc` (+`OnEnter`/`OnLeave`, `AO/AllTheThings/AllTheThings.toc:33-35`), `## SavedVariables` / `## SavedVariablesPerCharacter`, `## LoadOnDemand: 1` (`AO/AtlasLootContinued_Crafting/AtlasLootContinued_Crafting_Camelot.toc:5-6`), optional `## AllowAddOnTableAccess: 1` (`C_AddOns.GetAddOnLocalTable` doc) | **V** |
| Line limit | The game reads only the first 1,024 characters of each TOC line | source 13. **L** |
| Client detection | Don't branch on `WOW_PROJECT_ID`: it is 18 (`WOW_PROJECT_CAMELOT`) (`FA/docs/checks.md:78-80`). Use the interface number from `select(4, GetBuildInfo())`, which is 16001 (`FA/lib/LibForever-1.0/Base.lua:154-170`) | **V** |

## Forever fishing facts found along the way (design-relevant)

- **Fishing has recipes in Forever.**
  - Fish Bowl: spell 1229745, item 279967, trivial at 20.
  - Fishing Rack: 1262990 → 279965, trivial at 140.
  - Fishing Hut: 1262998 → 279966, trivial at 300.
  - Sources: client data (source 9) and `AO/WhatsTraining/Crafting/Recipes/Camelot/Fishing.lua:4-9`. The Fish Bowl uses reagents 6291 + 3371 (`AO/ProfPlanner/CommunityData.lua:6034-6043`). **V/L**
- **The Fishing Rack is a camp item.** It provides lures to everyone nearby, and Bloated Fish caught under its effect got a higher drop chance and better loot (Blizzard hotfix post, Nov 10 and Nov 16 2026, source 12; wording relayed by a page-fetch tool). **V**
- **Fishing art in the client.**
  - Blizzard uses the atlas `worldquest-icon-fishing` for the Fishing skill line (`UI/Blizzard_FrameXMLBase/Constants.lua:18`).
  - The Fishing skill icon is fileID 136245 (source 10).
  - `SOUNDKIT.FISHING_REEL_IN` is the client's own "fish caught" sound. **V**
- **Zone base fishing levels.** OpenMap hand-entered these for 43 Classic zones and cities, with Forever's own zones missing (`AO/OpenMap/Data/Forever/Fishing.lua:1-58`). **L**

## Stubs for the headless test harness

These shapes come from the client: `api.json` docs, Blizzard's 71139 UI call sites, or the probe. Rows marked **(u)** have no signature in api.json; their shape comes from the cited call site or the probe result. "?" means nilable. Use 1-based indices.

| API | Signature → returns | Key / shape source |
|---|---|---|
| `IsFishingLoot()` (u) | → boolean | `api["functions"]["IsFishingLoot"]` (probe: boolean) |
| `GetNumLootItems()` (u) | → number | probe: number; `UI/.../LootFrame.lua:227` |
| `GetLootSlotInfo(slot)` (u) | → texture, item, quantity, currencyID, itemQuality, locked, isQuestItem, questID, isActive, isCoin | `UI/.../LootFrame.lua:228`; probe usage error "Usage: GetLootSlotInfo(slot)" |
| `GetLootSlotLink(slot)` (u) | → itemLink? | `UI/.../LootFrame.lua:69` |
| `GetLootSlotType(slot)` (u) | → Enum.LootSlotType (0-3) | `UI/.../LootFrame.lua:92-96` |
| `GetLootSourceInfo(slot)` (u) | → guid, quantity[, guid2, quantity2 ...] | `AO/QuestieTrace/Modules/Trackers/Loot.lua:23-24`; `AO/Farscribe/Loot.lua:115-123` |
| `LOOT_READY` | (autoloot: bool) | `api["events"]["LOOT_READY"]` |
| `LOOT_OPENED` | (autoLoot: bool, isFromItem: bool) | `api["events"]["LOOT_OPENED"]` |
| `LOOT_SLOT_CLEARED` / `LOOT_CLOSED` | (lootSlot) / () | `api["events"]` |
| `CHAT_MSG_LOOT` | (text, playerName, languageName, channelName, playerName2, specialFlags, zoneChannelID, channelIndex, channelBaseName, languageID, lineID, guid, bnSenderID, isMobile, isSubtitle, hideSenderInLetterbox, suppressRaidIcons, discordInfo) | `api["events"]["CHAT_MSG_LOOT"]` (guid nil in 886 of 2,746) |
| `ITEM_PUSH` / `BAG_UPDATE` / `BAG_UPDATE_DELAYED` | (bagSlot, iconFileID) / (bagID) / () | `api["events"]` |
| `UNIT_SPELLCAST_SENT` | (unitTarget, target, castGUID, spellID) | `api["events"]` |
| `UNIT_SPELLCAST_SUCCEEDED` | (unitTarget, castGUID, spellID, castBarID?) | `api["events"]` |
| `UNIT_SPELLCAST_CHANNEL_START` | (unitTarget, castGUID, spellID, castBarID?); castGUID nil in practice; spellID secret | `api["events"]` |
| `UNIT_SPELLCAST_CHANNEL_STOP` | (unitTarget, castGUID, spellID, interruptedBy, castBarID?) | `api["events"]` |
| `UnitChannelInfo(unit)` | → name, displayName, textureID, startTimeMs, endTimeMs, isTradeskill, notInterruptible?, spellID, isEmpowered, numEmpowerStages, castBarID? | `api["functions"]["UnitChannelInfo"]` |
| `C_Item.GetItemInfo(item)` | → 18 values (section b); may return nothing | `api["functions"]["C_Item.GetItemInfo"]` |
| `C_Item.GetItemInfoInstant(item)` | → itemID, itemType, itemSubType, itemEquipLoc, icon, classID, subClassID | `api[...]["C_Item.GetItemInfoInstant"]` |
| `C_Item.GetItemIconByID` / `GetItemQualityByID` / `GetItemNameByID` (item) | → fileID? / quality? / string? | `api` |
| `C_Item.RequestLoadItemDataByID(item)` / `IsItemDataCachedByID(item)` | → () / bool | `api` |
| `C_Item.GetItemSubClassInfo(classID, subClassID)` | → subClassName, subClassUsesInvType | `api` |
| `C_Item.GetItemCount(item, includeBank?, includeUses?, includeReagentBank?, includeAccountBank?)` | → number | `api` |
| `ITEM_DATA_LOAD_RESULT` / `GET_ITEM_INFO_RECEIVED` | (itemID, success) | `api["events"]` |
| `Item:CreateFromItemID(id)`; `item:ContinueOnItemLoad(fn)` | → ItemMixin; () | `UI/Blizzard_ObjectAPI/Mainline/Item.lua:40,330` |
| `C_Container.GetContainerNumSlots(bag)` / `GetContainerItemInfo(bag, slot)` | → number / {iconFileID, stackCount, isLocked, quality?, isReadable, hasLoot, hyperlink, isFiltered, hasNoValue, itemID, isBound, itemName}? | `api`, `api["structures"]["ContainerItemInfo"]` |
| `C_Spell.GetSpellInfo(spell)` / `GetSpellName` / `GetSpellTexture` | → {name, iconID, originalIconID, castTime, minRange, maxRange, spellID}? / cstring? / iconID, originalIconID, conditionalIconID? | `api` |
| `C_SpellBook.IsSpellKnown(spellID, spellBank = Player)` | → bool | `api` |
| `C_SkillInfo.GetSkillLineInfoByID(id)` / `GetSkillLineInfo(i)` / `GetNumSkillLines()` | → SkillLineAttributes? / SkillLineAttributes? / number | `api`, `api["structures"]["SkillLineAttributes"]` |
| `C_TradeSkillUI.GetProfessionSkillLineID(profession)` | → number | `api` |
| `C_TradeSkillUI.GetProfessionInfoBySkillLineID(id)` | → {profession?, professionID, sourceCounter, professionName, expansionName, skillLevel, maxSkillLevel, skillModifier, isPrimaryProfession, parentProfessionID?, parentProfessionName?} | `api["structures"]["ProfessionInfo"]` |
| `GetProfessions()` (u) | → up to 7 indices (prim1, prim2, faid, fish, cook, ?, ?); nil when unlearned | probe: 7 returns; `UI/.../Camelot/Blizzard_ProfessionsFrame.lua:4`, `.../Camelot/Blizzard_ProfessionsBook.lua:21` |
| `GetProfessionInfo(index)` (u) | → name, texture, rank, maxRank, numSpells, spellOffset, skillLine, rankModifier, specializationIndex, specializationOffset, skillLineName | `UI/.../Camelot/Blizzard_ProfessionsBook.lua:55` |
| `SKILL_LINES_CHANGED` / `SPELLS_CHANGED` | () | `api["events"]` |
| `CreateFrame(type, name?, parent?, template?)` (u) | → frame | in game; universal |
| `ModelScene:CreateActor(name?, template?)` | → actor (the doc omits the return) | doc + `AO/Curator/UI/Card.lua:503-509` |
| `ModelScene:SetCameraPosition(x,y,z)` / `SetCameraOrientationByYawPitchRoll(y,p,r)` / `SetCameraFieldOfView(fov)` / `SetCameraNearClip(n)` / `SetCameraFarClip(f)` / `Project3DPointTo2D(x,y,z) → x,y,depth` / `SetAllowOverlappedModels(bool)` / `GetNumActors() → n` | as listed | `SC/wsig_modelscene.txt` |
| `ModelSceneActor:SetModelByCreatureDisplayID(id, useActivePlayerCustomizations=false) → success` / `SetModelByFileID(asset, useMips=false) → success` / `SetPosition(x,y,z)` / `SetYaw(r)` / `SetPitch(r)` / `SetRoll(r)` / `SetScale(s)` / `SetAlpha(a)` / `SetAnimation(anim, variation?, speed=1, offset=0)` / `SetPaused(p, affectsGlobal=true)` / `IsLoaded() → bool` / `GetActiveBoundingBox() → bottom: vector3, top: vector3` / `ClearModel()` | as listed | same |
| `PlayerModel:SetDisplayInfo(displayID, mountDisplayID?)` / `SetCreature(creatureID, displayID=0)` / `SetFacing(r)` / `SetCamDistanceScale(s)` / `SetPortraitZoom(z)` / `SetAnimation(anim, variation?)` / `SetModelAlpha(a)` / `SetKeepModelOnHide(b)` | as listed | `SC/wsig_model_frame_tex.txt` |
| `Frame:SetClipsChildren(b)` / `CreateAnimationGroup(name?, template?) → group` / `CreateMaskTexture(name?, layer?, template?, sub?) → mask` | as listed | same |
| `Texture:SetRotation(radians, point?)` / `SetTexCoord(l,r,b,t)` / `SetAtlas(atlas, useSize=false, ...)` / `SetTexture(asset?, ...) → success` / `AddMaskTexture(mask)` | as listed | same |
| `AnimationGroup:CreateAnimation(type?, name?, template?) → anim` / `Play(reverse=false, offset=0)` / `Stop()` / `SetLooping(type)`; `Animation:SetDuration(sec)`; `Translation:SetOffset(x, y)`; `FlipBook:SetFlipBookRows(n)` (and Columns, Frames) | as listed | `SC/wsig_anim.txt`; for SetOffset see `AO/Podium/Podium.lua:2820` |
| `Settings.RegisterCanvasLayoutCategory(frame, name)` / `RegisterVerticalLayoutCategory(name)` / `RegisterAddOnCategory(cat)` / `OpenToCategory(id, scrollTo?)` | → category / category, layout / () / () | `UI/Blizzard_Settings_Shared/Blizzard_Settings.lua:134-174` |
| `AddonCompartmentFrame:RegisterAddon({text, icon, func, funcOnEnter, funcOnLeave})` | → () | `UI/Blizzard_Minimap/Mainline/AddonCompartment.lua:152-164` |
| `CreateFramePool(type, parent, template, reset, forbidden, postCreate, capacity)` / `CreateActorPool(parent, template, reset, capacity)` / `CreateObjectPool(create, reset, capacity)` | → pool | `UI/Blizzard_SharedXMLBase/Pools.lua:732-752,856-863` |
| `Mixin(obj, ...)` / `CreateFromMixins(...)` | → obj | `api["functions"]["Mixin"]` |
| `C_AddOns.GetAddOnMetadata(name, field)` | → cstring | `api` |
| `PlaySound(soundKitID, channel?)` (u) | → willPlay, soundHandle | `UI/.../Blizzard_MonthlyActivities.lua:1353`; `UI/Blizzard_FrameXML/Timer.lua:328` |
| `PlaySoundFile(fileIDOrPath, channel?)` (u) / `StopSound(handle)` (u) | → ok, handle / () | `AO/FlightMinigames/Games/PegCraft/PegCraft.lua:1240`; `UI/...MonthlyActivities.lua:828` |
| `GetGameTime()` / `GetServerTime()` / `GetTime()` / `C_DateAndTime.IsDayTime()` | → hour, minute / number / number / bool | `api` |
| `C_DateAndTime.GetCurrentCalendarTime()` | → {monthDay, month, weekday, year, hour, minute} | `api["structures"]["CalendarTime"]` |
| `C_Calendar.OpenCalendar()` / `GetNumDayEvents(offsetMonths, monthDay)` / `GetHolidayInfo(offset, day, i)` | → () / number / {name, description, texture, startTime?, endTime?}? | `api`, `api["structures"]["CalendarHolidayInfo"]` |
| `C_Map.GetBestMapForUnit(unit)` / `C_Map.GetMapInfo(id)` | → uiMapID? / {mapID, name, mapType, parentMapID, flags}? | `api`, `api["structures"]["UiMapDetails"]` |
| `GetZoneText()` / `GetSubZoneText()` / `GetMinimapZoneText()` / `GetRealZoneText(mapID?)` | → cstring | `api` |
| `C_ChatInfo.RegisterAddonMessagePrefix(p)` / `SendAddonMessage(p, msg, chatType?, target?)` | → result enum / result enum | `api`, `api["enums"]["SendAddonMessageResult"]` |
| `CHAT_MSG_ADDON` | (prefix, text, channel, sender, target, zoneChannelID, localID, name, instanceID) | `api["events"]` |
| `C_EncodingUtil.SerializeCBOR(v?, opts?)` / `DeserializeCBOR(s)` / `CompressString(s, method=0, level=0)` / `DecompressString(s, method=0)` / `EncodeBase64(s, variant=Standard)` / `DecodeBase64(s, variant)` | → string / value? / string? / string? / string? / string? | `api` |
| `issecretvalue(v)` / `InCombatLockdown()` (u) | → bool / bool | `api`; in game |
| `C_Timer.After(sec, fn)` / `C_Timer.NewTicker(sec, fn, iterations?)` | → () / ticker | `api` |
| `GetBuildInfo()` | → version, build, date, interface(16001), localizedVersion, buildInfo | `api` |
| `C_AddOnProfiler.GetAddOnMetric(name, metric)` / `GetFramerate()` | → milliseconds / number | `api` |

## Open questions (need an in-game capture)

1. Which spell ID does a Fishing cast carry: the 7620 chain or the 1240948 chain? Log `UNIT_SPELLCAST_SENT` while fishing.
2. Is the player's own Fishing channel spellID secret? The probe saw secret for every unit.
3. On a fishing window: how many LOOT_READY and LOOT_CLOSED events fire, and is IsFishingLoot true at LOOT_READY? Does `GetLootSourceInfo` differ between pools and open water?
4. Does `C_SkillInfo.GetSkillLineInfoByID(356)` report rank/max for Fishing, or must we read the child line 2943?
5. Is the weekly Extravaganza visible to `C_Calendar.GetHolidayInfo`? What are its hours in Forever?
6. ModelScene clipping, actor `SetAlpha` fading, and cost for N actors versus N PlayerModels.

## Sources

1. ForeverAPI reference clone, `FA/` = `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI` @ d7ba56e (https://github.com/zmarotrix/ForeverAPI): `docs/api.json` (probe of 1.60.1.70862), `docs/checks.md`, `docs/restrictions.md`, `docs/relocated.md`, `docs/events.md`, `docs/enums.md`, `docs/cvars.md`, `docs/index.md`, `docs/systems/RestrictedActionsConstants.md`.
2. ForeverAPI in-game dump: `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/dumps/1.60.1.70862/20261108-200900.json.gz` (keys `globals`, `tables`).
3. Blizzard UI source for 1.60.1.71139, `UI/` = `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns` (Gethe/wow-ui-source branch forever @ d9c22e3, https://github.com/Gethe/wow-ui-source/tree/forever).
4. Installed Forever client addons, `AO/` = `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns` (client 1.60.1.71139). Searched through a byte copy in `/home/corey/.cache/azeroth-aquarium-scratch/forever-api/addons-mirror` (same line numbers).
5. Installed client saved variables, `WTF/` = `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/WTF/Account/<account>/SavedVariables` (only aggregates quoted; copies in `/home/corey/.cache/azeroth-aquarium-scratch/forever-api/sv-copy`).
6. Vibe - Fishing Aquarium, `VA/` = `/home/corey/.cache/azeroth-aquarium-scratch/refs/VibeAquarium` @ d940b9c (https://github.com/peperonikiller/Vibe-Fishin---Aquarium); no licence (`VA/README.md:35`), ideas only.
7. Forever Item DB2, build 1.60.1.71139: https://wago.tools/db2/Item/csv?build=1.60.1.71139 (local: `/home/corey/.cache/azeroth-aquarium-scratch/forever-api/dl-wago/Item_71139.csv`).
8. ItemSubClass DB2: https://wago.tools/db2/ItemSubClass/csv?build=1.60.1.71139 (local: `.../dl-wago/ItemSubClass_71139.csv`).
9. SkillLineAbility DB2: https://wago.tools/db2/SkillLineAbility/csv?build=1.60.1.71139 (local: `.../dl-wago/SkillLineAbility_71139.csv`).
10. SkillLine DB2: https://wago.tools/db2/SkillLine/csv?build=1.60.1.71139 (local: `.../dl-wago/SkillLine_71139.csv`).
11. SpellName DB2: https://wago.tools/db2/SpellName/csv?build=1.60.1.71139 (local: `.../dl-wago/SpellName_71139.csv`).
12. Blizzard, "WoW: Forever Hotfixes – November 25, 2026" (Kaivax): https://us.forums.blizzard.com/en/wow/t/2403040 (retrieved 2026-12-01; read through character 100,000).
13. Warcraft Wiki, TOC format: https://warcraft.wiki.gg/wiki/TOC_format (LEAD).
14. Warcraft Wiki, C_ChatInfo.SendAddonMessage: https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage (LEAD).
15. Warcraft Wiki, Frame:SetClipsChildren: https://warcraft.wiki.gg/wiki/API_Frame_SetClipsChildren (LEAD).
16. LibForever-1.0 (MIT): `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/lib/README.md`, `lib/LICENSE`, `lib/LibForever-1.0/{Base,Net,Secret}.lua`, `lib/AceComm-3.0/{AceComm-3.0,ChatThrottleLib}.lua`.
17. My query scripts and outputs: `/home/corey/.cache/azeroth-aquarium-scratch/forever-api/tools/{q.py,wsig.py,docdiff.py,sigdiff.py}`, `.../wsig_*.txt`, `.../esig.txt`, `.../fsig_item.txt`. Earlier presence check: `/home/corey/.cache/azeroth-aquarium-scratch/api_feasibility_raw.txt`.
