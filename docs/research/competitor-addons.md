# Competitor Addons: Aquarium and Fish-Collection Addons on WoW Forever
Date: 2026-12-01 · Status: research

## Summary

- **Only two of the addons I inspected put fish you really catch into a tank:** *My Aquarium* (CurseForge, by "Thistlecrag") and *Vibe - Fishing Aquarium* (GitHub/WowUp Hub, by "Pepkilz"). CurseForge searches for "fish tank", "pond" and "virtual pet" found no third. [V/L] (§1, §2, §9)
- **My Aquarium is the closest rival to Azeroth Aquarium.** It has a currency (pearls), a shop, capacity upgrades, helper creatures, and unlocks from catches and dungeon clears. Vibe has more spectacle and less depth. [V]
- **My Aquarium's loop:** catches wait in a 12-slot bucket, then move to a tank of 6, 8 or 10 fish. Fish run on a utility-AI "brain" with 7 needs, grow from juvenile (4 h) to adult to elder (34 h), never get hungry offline, and take about 19 h of play to starve. [V]
- **My Aquarium's gaps:** rarity is not rolled per fish (3 species carry a "rare" flag that only raises the pearl bonus), water type is only a label, the tank caps at 10 fish, the shop is finite, the art is a custom pixel-art bundle of about 14 MB of uncompressed TGA, and its boss lists for the new dungeons are pre-launch guesses. [V/L]
- **Vibe draws item icons as fish** and gives each a cosmetic rarity (84 / 14 / 1.6 / 0.35 / 0.05 %), a variant (97 / 2 / 0.5 / 0.4 / 0.1 %) and a personality. It adds a journal, 8 achievements, Cooking badges, an auction-house value, a cinematic catch card and 8 themes, all in one 5,130-line Lua file. [V]
- **Vibe kills fish fast:** a fish starves 1 h after its last meal by wall clock, logged-out time included. In "cold" zones, a list that includes Dun Morogh, fish die about 3–4 min after the water settles if the heater stays at its default. [V/I] (§2.4)
- **Vibe's UX traps:** one footer click on RESET wipes every fish without confirmation; rarity has no gameplay effect; `bondScore` is never shown; `lifeStage` is always "adult". [V]
- **SuperRod exists, but its "animated aquarium" is decoration.** It is CurseForge project 1797782 (found by slug guess and by CurseForge's own search; web search misses it). The "aquarium" is a 62 px strip of 8 fixed, tinted sprites that never shows your catches. [V] (§3)
- **Release patterns:** Vibe shipped 10 releases in about 22 h (Nov 9–10) and nothing since; My Aquarium uploaded 5 files in about 24 h (Nov 27–28), and its latest file has no changelog; SuperRod has 6 versions from Nov 12 to Nov 26. [V/L]
- **Weight and rarity systems already exist in other Forever fishing addons.** *The Fishing Log* (98.8K downloads) gives every catch a weight skewed toward the low end, a 1 % "specimen" chance in native waters, and per-spot records. *OneCast* (202K) sorts catches into tiers using CMaNGOS Classic 1.12 loot odds. [V] (§4)
- **The brief's list of addons is partly wrong.** Forge Fishing and SCHOOLED are Retail-only. Splash Fish and Fishing Forever have no collection features. No addon is titled exactly "Hooked"; there are three near-matches. WoW Fish Counter and Avid Angler *do* ship Forever 1.60.1 files. [V/L] (§4, §9)
- **No competitor has an Insaniquarium-style production economy.** None has fish that generate collectible currency, tank XP or levels, rarity that changes how a fish plays, habitat rules, rotating shop stock or periodic tank events. This is the main room to differentiate. [V/I] (§7)
- **Two catch-detection patterns appear in shipping Forever code.** One scans the loot window with `IsFishingLoot()` (My Aquarium, SuperRod, The Fishing Log). The other parses `CHAT_MSG_LOOT` within a fishing-cast window (Vibe). SuperRod uses both. My Aquarium and SuperRod guard values with `issecretvalue`; Vibe never calls it. [V] (§8)
- **WoW-native 3D is used on Forever.** *Mobagotchi*, a virtual-pet addon, draws pets with `PlayerModel:SetCreature`/`SetDisplayInfo`. No fish addon does. [V] (§4, §8)
- **Licences:** My Aquarium is ARR and Vibe has no licence, so I took ideas only. SuperRod's page says ARR, but its bundled LICENSE is MIT for code with the art reserved. OneCast's page says MIT, but no LICENSE file ships. [V/L]

## Scope, method, evidence

**Evidence tags.**
- **[V] VERIFIED:** code I read, client data, saved API JSON, or working Forever addon code.
- **[L] LEAD:** listing, README or changelog text (the author's own claims), WebFetch extractions or wikis.
- **[I] INFERRED:** my own reasoning or arithmetic.

Listing quotes below come from a fetch tool's model and may be truncated ("…"). Anything not in quote marks is a summary.

**What I did.**
1. Fetched CurseForge pages, searches and the gallery with WebFetch. Plain `curl` to CurseForge's internal file API returned JSON (HTTP 200).
2. Downloaded 5 zips from `mediafilez.forgecdn.net`, each into its own new directory.
3. Unzipped them and **read** the TOC, README and Lua files. I executed nothing.
4. Read the local Vibe clone and queried GitHub's API for its commits and releases.

**Path aliases used in citations** (each `alias/file:line` resolves to an absolute path):

| Alias | Absolute root | Origin |
|---|---|---|
| MA | `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-myaquarium8/x/AnglersAquarium` | MyAquarium8.zip, CF file 9879323, sha256 `c144affb…7c4a` [S5] |
| VB | `/home/corey/.cache/azeroth-aquarium-scratch/refs/VibeAquarium` | GitHub clone @ d940b9c [S10] |
| SR | `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-superrod140/x/SuperRod` | SuperRod-1.4.0.zip, CF file 9833251, sha256 `91330726…5024` [S9] |
| TFL | `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-fishinglog116/x/TheFishingLog` | TheFishingLog-1.1.6.zip, CF file 9887233 [S14] |
| OC | `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-onecast127/x/OneCast` | OneCast-1.2.7.zip, CF file 9915081 [S16] |
| MG | `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-mobagotchiplain/x/Mobagotchi` | MobagotchiPlain.zip, CF file 9886094, sha256 `8b8bba2d…6165` [S46] |
| CF | `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/cf-api` | saved CurseForge file-list JSON [S3][S8][S49] |
| WOW | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns` | installed client 1.60.1.71139 |

No fishing, collection or aquarium addon is installed in WOW; I checked the full listing. [V]

---

## 1. My Aquarium (Thistlecrag): the closest rival

### 1.1 Identity

| Field | Value | Tag / source |
|---|---|---|
| CurseForge | slug `myaquarium`, project 1823656; `/my-aquarium` returns 404 | [V] [S1][S43] |
| Summary | "A wee aqarium that you need to manage. It is populated with fish you catch!" | [L] [S1] |
| Categories, licence | Fishing, Companions, Miscellaneous, Minigames; All Rights Reserved | [L] [S1] |
| Downloads | 337 total on the page; latest file 59 | [L] [S1] / [V] CF/myaq_files.json |
| Files | 5 files, `MyAquariumUI.zip` (2026-11-27T22:46Z) → `MyAquarium8.zip` (2026-11-28T23:10Z). The latest file's page says "File has no changelog"; I didn't check the other four. | [V] CF/myaq_files.json; [L] [S4] |
| Installed folder / TOC | Folder `AnglersAquarium`, `## Interface: 16001`, Title "My Aquarium", `## Version: 1.9.1`, `## SavedVariables: AnglersAquariumDB` (account-wide), `## Category: Collections` | [V] MA/AnglersAquarium.toc:1-9 |
| Shared tank | "All your characters share the same tank." | [L] MA/README.md:14; [V] TOC uses SavedVariables, not PerCharacter |
| Scale | 4,934 Lua lines in 6 files (`UI.lua` alone is 2,674); 14 MB of TGA art uncompressed (zip 309 KB) | [V] wc / du |
| Gallery | 13 images, e.g. `feeding.gif`, `03_fish_personalities.png`, `06_class_statues.png`, `07_dungeon_ornaments.png`, `12_fishing_journal.png` | [L] [S2] |

### 1.2 Core loop
1. Fish loot goes into a **bucket** of 12. When it is full, the oldest fish is released and the player is told in chat. [V] MA/Core.lua:17, 338-341
2. The player moves a fish from the bucket into the **tank** (capacity 6 at the start) or frees it. [V] MA/Core.lua:87; [L] MA/README.md:22
3. Care (feeding, water changes, wiping algae, medicine) keeps fish healthy and earns **pearls**. [V] (§1.4)
4. Pearls buy decor, statues and upgrades: two bigger tanks (8, then 10 fish) and a filter. [V] MA/Data.lua:161-166
5. WoW activity unlocks content for free: catching certain species unlocks backgrounds, and clearing a dungeon unlocks an ornament. [V] MA/Core.lua:286-311, 380-401

### 1.3 Systems inventory

| System | What it does | Tag / evidence |
|---|---|---|
| Catch detection | On `LOOT_READY`/`LOOT_OPENED`: `IsFishingLoot()` check, then `GetLootSlotLink`/`GetLootSlotInfo` for each slot. Handled once per loot window; the flag resets on `LOOT_CLOSED`. | [V] MA/Core.lua:433-455, 729-731, 758-767 |
| Identification | 1) item ID table (40 species); 2) trophy names like "17 Pound Catfish" → species plus lbs; 3) name match with "Raw"/"Large" stripped; 4) "fishy word" list minus not-fish words → a "mystery fish" keyed `x:<name>` | [V] MA/Core.lua:191-226; MA/Data.lua:30-107 |
| Mystery fish | Fish it doesn't know (new Forever fish) get a stable shape, colour and size hashed from the name | [V] MA/Core.lua:165-185; [L] MA/README.md:20 |
| Arrival | 25 % arrive adult; trophy-weight fish always do. Traits (bold/social/lazy) are jittered ±0.2 around species baselines. Some species arrive sick or oiled. | [V] MA/Sim.lua:125-157 |
| Needs (per fish) | hunger, energy, stress, curiosity, boredom, trust, health | [V] MA/Sim.lua:134-136 |
| Fish "brain" | Utility scores (sleep, seek_food, come_to_glass, rest, hide, follow_friend, inspect_decor, visit_bubbles, explore, dart_play). It softmax-samples a goal and sometimes hesitates when the top two are close. | [V] MA/Sim.lua:476-536 |
| Water / algae | Water fouls in proportion to fish load (filter ×0.6, bubbler ×0.85). Algae grows on a 40×22 tile film on the front glass, faster with the lights on and dirty water. The player drags to wipe it. | [V] MA/Sim.lua:665-690; MA/Data.lua:8 |
| Disease | White spot: 3 % chance a minute when stress > 70 and (water < 45 or hunger > 85). Treated with medicine (8 pearls). | [V] MA/Sim.lua:692-705, 253-263; MA/Data.lua:165 |
| Health / death | Health drains only from hunger ≥ 95, water < 20, sickness or oil. The worst cause counts in full, the others at half. Drain halves below 25 health. One chat warning at < 30. Dead fish go to **Memorials**. | [V] MA/Sim.lua:541, 600-622, 159-178 |
| Time to starve | Hunger +0.012/s while awake: 0→95 in about 2.2 h, then 100→25 health at 0.002/s (about 10.4 h) and 25→0 at half rate (about 6.9 h), so ≈ 19.5 h of play. Matches the README's "about 19 hours". | [I] from MA/Sim.lua:541, 562, 610; [L] MA/README.md:40 |
| Growth | Juvenile → adult at 4 h of tank time, elder at 34 h; sprite scale grows with stage | [V] MA/Data.lua:17-18; MA/Sim.lua:23-45 |
| Offline / pause | Offline: age credit at 25 % of time away (counting at most 48 h); no hunger, no water decay. Auto-pause in instances (can be toggled), plus manual pause. | [V] MA/Core.lua:516-541, 461-470 |
| Interaction | Click a fish for its card (rename, Treat, release). Holding on the glass draws fish whose trust is above 35. Tapping (rapping) the glass scares fish, adding stress and lowering trust. Shift-click hand-feeds. | [V] MA/Sim.lua:228-251, 490; [L] MA/README.md:67 |
| Lights | Fish sleep when the lights are off; a nocturnal species inverts this. The lights can follow the real clock (off 23:00–07:00). | [V] MA/Sim.lua:56-69, 415-420 |
| Helper creatures | Tidepool Snail eats algae along the path it takes; Shore Crab eats leftover food; Giant Clam gives 1 pearl an hour | [V] MA/Data.lua:128-132; MA/Sim.lua:381-410, 718-726 |
| Shop | Decor (21 kinds, prices 3–50), Statues (9 race/class figurines, 60 each), Dungeons (28 ornaments, free once unlocked), Upgrades (medicine 8, filter 60, tank 80, bigger tank 140), Scenery (5, free) | [V] MA/Data.lua:115-166, 185-286 |
| Ownership caps | Up to 5 of most decor, 3 of each statue, 3 snails, 2 crabs; clam, bubbler and ornaments are 1 each. "Arrange" mode drags decor, with front/back layers. | [V] MA/Data.lua:113; [L] MA/README.md:87-89 |
| Dungeon ornaments | Unlocked by a final-boss kill: `ENCOUNTER_END` with success = 1, `BOSS_KILL` (registered with pcall), or a fallback when you loot a dead target inside an instance. Boss names are normalised. For the 9 new Forever dungeons, killing every listed boss also counts. Kills on any character count. | [V] MA/Core.lua:380-431, 733-734, 760-765; MA/Data.lua:179-265; [L] MA/README.md:93, 97 |
| Scenery | Backgrounds unlock by catching a species (e.g. Speckled Tastyfish) or clearing a dungeon. Checked again at login, so earlier catches count. | [V] MA/Data.lua:267-286; MA/Core.lua:286-311 |
| Journal | Per species: count, first zone, first time, best weight in lbs. Totals for caught and released. Memorials. | [V] MA/Core.lua:328-336; MA/Sim.lua:168-177 |
| Chat noise | Levels All / Some / None. Reminders every 15 min on All, every 45 min on Some (and only while the tank is closed). | [V] MA/Core.lua:31-50, 475-492 |
| Version check | Hidden addon messages to guild/party/raid, never sent inside instances; a newer version is announced once | [V] MA/Version.lua:31-45, 56-69 |
| Rendering | Custom pixel art in 8 body shapes, pre-drawn at 7 tilts × 2 frames and tinted with each species' icon colours, plus a per-species pattern layer, drawn with `"NEAREST"` filtering. Window chrome is Blizzard's `DialogFrame` art. | [V] MA/UI.lua:18-23, 44-80; MA/Data.lua:13-29 |
| QA hooks | `/aq testcatch <fish>`, `/aq testclear <dungeon>` | [V] MA/Core.lua:693-716 |

### 1.4 Pearl economy

| Sources | Amount | Evidence |
|---|---|---|
| Starting balance | 5 | [V] MA/Core.lua:75 |
| First catch of a species | 3 (5 for a species flagged rare) | [V] MA/Core.lua:347 |
| Each happy fish (hunger < 50, stress < 40, health > 80, not sick) | 1 per 30 min | [V] MA/Sim.lua:707-716 |
| Hand-feeding a hungry fish | 1 per fish per 30 min | [V] MA/Sim.lua:780-787 |
| Wiping algae | 1 per 8 "units" wiped | [V] MA/Sim.lua:347-353 |
| Giant Clam | 1 per hour | [V] MA/Sim.lua:718-726 |

Pearls are spent only in the shop. By my reading, after the two tank upgrades and the statues there is little left to spend them on. [I]

### 1.5 Strengths and weaknesses
- **Strengths:**
  - The tank feels alive (utility AI, trust, sleep). [V]
  - Care is forgiving: no penalty offline, the tank pauses in instances, and one warning comes hours ahead. [V]
  - Unlocks are tied to real WoW play: dungeon ornaments and scenery from catches. [V]
  - The 9 race/class statues, five of them labelled by the addon as combos "new in WoW: Forever", are bought with pearls, not unlocked by play. [V] MA/Data.lua:141-158; [L] for the "new" label
  - Chat noise is controlled, and there is a tank-only compact view. [V]
- **Weaknesses:**
  - **Rarity is shallow.** It is a species flag (3 Stranglethorn tournament fish) that only adds pearls; there are no individual traits, variants or rolls. [V] MA/Data.lua:66-68; MA/Core.lua:347; MA/UI.lua:1307
  - **Water type is only a label.** "Freshwater/Saltwater" is shown on the card but nothing uses it. [V] MA/Data.lua:177; MA/UI.lua:1317
  - **Progression is shallow.** It has one tank with a 10-fish ceiling and a fixed catalogue. [V] MA/Data.lua:161-166
  - **Its art doesn't come from WoW.** It ships about 14 MB of uncompressed TGA instead of using in-client models or textures. [V]
  - **New dungeons may not unlock.** The 9 new Forever dungeons use "boss lists from before launch". [L] MA/README.md:97
  - **Fish can die permanently.** [V]

---

## 2. Vibe - Fishing Aquarium (Pepkilz)

### 2.1 Identity and scale

| Field | Value | Tag / source |
|---|---|---|
| Distribution | GitHub `peperonikiller/Vibe-Fishin---Aquarium`; WowUp Hub ID 2797991 (source: GitHub); not on CurseForge (a CF "aquarium" search shows 5 projects, none of them Vibe) | [V] [S10][S12]; [L] [S17] |
| Licence | "No open-source license has been granted." GitHub API: `license: null` | [V] VB/README.md:35; [S11] |
| Credits | "development and custom art assistance from OpenAI ChatGPT" | [L] VB/README.md:33 |
| TOC | Interface 16001, Version 4.1.0, `## SavedVariablesPerCharacter: VibeFishinDB` (two TOCs: plain and `_Forever`) | [V] VB/VibeFishin.toc:1-6 |
| Scale | One file, `Core/VibeFishin.lua`, 5,130 lines; it hit Lua 5.1's 200-local limit ("strict limit of 200 local variables"). Media 2.1 MB TGA. | [V] VB/Core/VibeFishin.lua:47-49 |
| Cadence | Repo created 2026-11-09T03:10Z. 80 commits. 10 releases from v2.0.0 (11-09 03:29Z) to v4.1.0 (11-10 00:58Z). No push since 2026-11-10. | [V] [S11] |
| Downloads | v4.1.0 asset: 181 on GitHub; WowUp page "214 downloads" | [V] [S11]; [L] [S12] |

### 2.2 Feature inventory

| Area | Mechanic | Tag / evidence |
|---|---|---|
| Catch detection | `UNIT_SPELLCAST_*` with spellID 7620/131474 sets a "fishing signal". `CHAT_MSG_LOOT` self-loot is parsed for the item ID. Loot is accepted if fishing mode is on, a fishing signal came < 65 s ago, or a pole is equipped. Unknown items count as treasure only within 12 s of a signal. | [V] VB/Core/VibeFishin.lua:4107-4110, 4126-4158, 4160-4202, 4955 |
| Fish test | 36 known item IDs plus name fragments ("fish", "salmon"…), with excluded names and IDs. An older build captured a Sharpening Wheel (279944) and later had to clean it out of saves. | [V] VB/Core/VibeFishin.lua:790-834, 4989-4995 |
| Fish drawing | Each fish is a square frame showing the **item icon** (`C_Item.GetItemIconByID`) and drifts in schools around species "territories" placed on a Vogel spiral. The README's preview image is marketing vector art, not the in-game look. | [V] VB/Core/VibeFishin.lua:1221, 1694-1703; VB/.previews/vibe-aquarium.png |
| Rarity (cosmetic) | Rolled on 1–10,000: Common 84 %, Uncommon 14 %, Rare 1.6 %, Epic 0.35 %, Legendary 0.05 %. Effects: label, colour, a gold border at Rare or above, and one achievement. Nothing else. | [V] VB/Core/VibeFishin.lua:1473, 1492, 1600, 1536; [I] odds arithmetic |
| Variants | Normal 97 %, Giant 2 % (scale ×1.17), Golden 0.5 %, Albino 0.4 %, Glowing 0.1 % (vertex tints only) | [V] VB/Core/VibeFishin.lua:1476, 1494, 1595-1599 |
| Personality | 6 types change movement: speed (Lazy ×0.65, Playful ×1.18), roaming, schooling distance, food pursuit (Forager) | [V] VB/Core/VibeFishin.lua:1475, 1574-1576, 4444-4445, 4498, 4596 |
| Friendship | Nearby fish of the same species build `bondScore`. It is only written, never read or shown. | [V] VB/Core/VibeFishin.lua:4555-4562 |
| Life stage | `lifeStage = 'adult'` at creation and never changed; it only appears in a tooltip | [V] VB/Core/VibeFishin.lua:1501, 1572, 3247 |
| Hunger | A fish starves when 3,600 s pass since its last meal. Feeding times are saved as epoch time and restored relative to it, so **logged-out time counts**. | [V] VB/Core/VibeFishin.lua:4228, 1559, 1580 |
| Temperature | Zone ambient comes from zone-name matches: cold 51 °F (list includes "dun morogh"), hot 78 °F, warm 72 °F, otherwise 65 °F. Water settles at ambient + heater % × 0.33. Fish pile up "exposure" outside 68–83 °F and die at 300. | [V] VB/Core/VibeFishin.lua:2754-2768, 2817, 4223-4229 |
| Time to die from cold/heat | Death after 1800 / (°F outside the band) s. Cold zone, default heater 25 % → 59.25 °F → ≈ 206 s (≈ 3.4 min) once settled (water gets 95 % of the way in about 60 s). Hot zone, default → 86.25 °F → ≈ 554 s. A cold zone needs the heater at ≥ 52 %. | [I] from the lines above and :2821; heater default VB/Core/VibeFishin.lua:103 |
| Simulation cadence | Survival and the heater run at 1 Hz even with the tank hidden. Visuals are capped at 10–30 FPS (12 in low-impact mode). | [V] VB/Core/VibeFishin.lua:4731-4747, 4776-4780 |
| Dead fish | Dead, then a skeleton icon after 300 s; it stays in the tank until a full reset | [V] VB/Core/VibeFishin.lua:4230-4249 |
| Feeding | FEED drops up to 16 pellets; each fish has a 5 s meal and a 300 s cooldown; pellets stay for 120 s | [V] VB/Core/VibeFishin.lua:27-28, 1296-1329 |
| Journal | Species browser with Profile / Awards / Recent tabs. Shows count, best rarity, variants found, last date, residents and share; "Recent" holds the last 40 real catches. Hover a species to flash that fish in the tank. | [V] VB/Core/VibeFishin.lua:1515-1545, 3038-3150, 3188 |
| Achievements | 8 milestones: catches 1/10/50/100, species 5/20, first Rare, first Golden | [V] VB/Core/VibeFishin.lua:1477-1486 |
| Treasure / plants | Fishing containers sink to the floor (8 shown, 24 kept). Floating plants such as Stranglekelp (6 shown). | [V] VB/Core/VibeFishin.lua:836-945, 1367 |
| Cooking | After you open Cooking, it reads learned recipes' reagents through `C_TradeSkillUI` and badges fish you can cook | [V] VB/Core/VibeFishin.lua:1090-1176 |
| AH value | Read-only use of Auctionator API v1, AHDB or legacy Auctionator: total value, and a gold border on the most valuable fish | [V] VB/Core/VibeFishin.lua:990-1080 |
| Catch presentation | "THE DAILY CATCH" card; the cast-timer bobber "hands off" to the card, then the icon flies into the tank with a splash | [V] VB/Core/VibeFishin.lua:1761-1879, 2312-2475 |
| Water motion | Turning your character (`GetPlayerFacing`) sloshes the water surface and spills droplets | [V] VB/Core/VibeFishin.lua:4270-4279 |
| Bag mode | Optional: the tank mirrors the fish currently in your bags instead of your catch history | [V] VB/Core/VibeFishin.lua:3854, 1656-1683 |
| Lure help | Builds a `/use <bait>` + `/use 16` macro for the player to press; nothing is automated | [V] VB/Core/VibeFishin.lua:643-692 |
| UI layout | A 52 px header, an inset glass viewport and an 87 px footer (heater on the left, actions on the right). The fish/journal drawer is 302×424 and widens to 596×454 for the journal. Settings are 454×620 with 6 tabs in a 2×3 grid. The theme gallery shows 8 rows of 392×39. The tank can be resized from 420×300 up to 720 px wide. | [L] VB/Docs/V4_DESIGN.md:3-9; [V] VB/Core/VibeFishin.lua:24, 3155, 5007 |
| Themes | 8 palettes, including "WoW Classic" built from Blizzard dialog art | [V] VB/Core/VibeFishin.lua:191-225; [L] VB/Docs/V4_DESIGN.md:11-23 |

### 2.3 Saved data model
Everything is stored per character in `VibeFishinDB`, schema 3. [V] VB/Core/VibeFishin.lua:84-133, 4969-4979
- **Residents:** each has `uid`, `species`, `name`, `rarity`, `variant`, `personality`, `happiness/hunger/temperatureExposure`, `lifeStage`, `friendUid/bondScore`, and timestamps. [V] VB/Docs/V3_DATA_MODEL.md:5-17
- **Journal:** `catchJournal.species[id] = {caught, bestRarity, variants, lastCaughtAt}`, plus `recent[40]` and `achievements`. [V] VB/Core/VibeFishin.lua:1515-1530
- **Schema bump:** moving to v3 wiped all v2 fish on purpose. [V] VB/Core/VibeFishin.lua:4969-4979

### 2.4 UX strengths and weaknesses
- **Strengths:** a cinematic catch moment, hover-to-locate, careful performance budgets, a low-impact mode, read-only integrations, and "Player actions are never automated" (VB/Core/VibeFishin.lua:2). [V]
- **Weakness: lethal clocks run all the time.** They run in every zone and continue offline. A 1 h meal clock and a starter zone that counts as "cold" make death the default outcome of normal play. [V/I]
- **Weakness: destructive actions without confirmation.** The footer **RESET** button sits next to the settings button and wipes all residents, catches, treasure and plants. `/vfish reset` and "CLEAR CATCHES" do the same. The file contains no `StaticPopup` at all. [V] VB/Core/VibeFishin.lua:2947-2955, 3883-3891, 5068-5075
- **Weakness: progression is mostly labels.** Rarity, variants and life stage are cosmetic or stubs; the bond is invisible. There is no currency, upgrade, capacity limit or unlock. [V]
- **Weakness: the options-panel entry may never register.** Vibe calls only `InterfaceOptions_AddCategory`, behind a nil check. Two working Forever addons call `Settings.RegisterCanvasLayoutCategory` first and keep the old function only as a fallback. The ForeverAPI dump doesn't list either function, so it can't settle this. [V] VB/Core/VibeFishin.lua:4002-4022; WOW/CheapUpgrades/Options.lua:975-987; WOW/Curator/UI/Options.lua:806-818; [I] that Vibe's entry is missing in game
- **Weakness: icons as fish.** Square item icons read as an inventory grid, not as fish. [I]

---

## 3. SuperRod (leetos)

| Field | Value | Tag / source |
|---|---|---|
| Page | `curseforge.com/wow/addons/superrod`, project 1797782, "SuperRod Team" (owner leetos); 233 downloads; Retail 12.1.7 + Forever 1.60.1; categories Fishing, Professions; page licence All Rights Reserved. It also appears in CurseForge's own "aquarium" search. | [L] [S7][S17] |
| Files | 6 versions: `SuperRod-V1.0.zip` 2026-11-12 (55 KB) → `SuperRod-1.4.0.zip` 2026-11-26 (4.7 MB zip; about 4.4 MB of its 12.4 MB unpacked is bundled fonts) | [V] CF/superrod_files.json; [V] `unzip -l` |
| TOC | `## Interface: 120105, 16001`; Notes "Fishing controls, sound boost, and character fishing journal"; account plus per-character SavedVariables | [V] SR/SuperRod.toc:1-7 |
| Licence (bundled) | "MIT License — source code and documentation"; the .tga artwork is "All rights reserved" with an exception for redistribution inside SuperRod | [V] SR/LICENSE:1-31 |
| Scale | 6,957 Lua lines in 19 files | [V] wc |

**What "Animated aquarium with fish and bubbles" (a listing quote [L] [S7]) actually is:**
- a 62 px strip at the top of the tracker window;
- **8 fixed swimmers**, the same sprite tinted from a hard-coded palette;
- swaying reef sprites and bubbles;
- clicking draws the fish to the cursor. [V] SR/Tracker.lua:696-760, 772-800
- **Catches never add fish.** A catch calls `environment.catch()`, and that environment is attached only when the scene is *not* the aquarium, so in "Classic Aquarium" nothing in the tank strip reacts. The cat-mascot hook still fires. [V] SR/Tracker.lua:855-866, 1683-1684
- The other scenes are Enchanted Grove, Ironwood Grove, Stormwatch Coast and Aurora Icefield. [V] SR/Environments.lua:10-30; [L] SR/CHANGELOG.md:32

**Other features:**
- One-key cast and interact through a secure button with override bindings. [V] SR/SuperRod.lua:413, 459-460
- A sound boost done by snapshotting and restoring CVars. [V] SR/SuperRod.lua:22-37
- A Journal with zones and search, and a **Trophy Room** for trophy/weighted fish, rare fish, bloated fish, gems and ores. [V] SR/CatchData.lua:3-56; [L] SR/CHANGELOG.md:9
- Session reports with charts and "Copy Report" Discord text. [L] SR/CHANGELOG.md:22-28
- An auction-house snapshot price cache that hooks `ReplicateItems`. [V] SR/Market.lua:397-418
- A cat mascot and a first-time wizard. [L] [S7]

**Relevance to Azeroth Aquarium:** low for tank mechanics. Worth borrowing: shareable session text, the trophy-room framing, and environment scenes. [I]

---

## 4. Other Forever fishing addons with collection or weight features (brief)

| Addon (slug / project) | Flavor, downloads | Relevant features | Tag / source |
|---|---|---|---|
| **The Fishing Log** (`the-fishing-log`, 1702832) | Forever; 98.8K; ARR; 31 files; v1.1.6 on 2026-11-29 | Listing: "A card for all 47 fish to collect, plus rare specimens to hunt"; "Every fish you catch gets a weight. Every lake has a record."; "Daily, weekly and monthly bounties"; ranks "from Fry to Legend of the Deep". Code: weight = min + (max − min) × rand^2.2 (skewed low; your skill raises the floor). In native waters, 1 % "specimen" chance (×2 in a feeding frenzy) at about 1.3–2× max weight. +15 % for time of day. Trophy items keep the weight in their name, plus a random fraction. Weights use `math.random`, so shared records rest on trust. ~~Records, bounties, matches and events go through hidden addon messages on custom channel `TFLAnglers`.~~ **► CORRECTED 2026-12-01 (fishing-log-addon.md): the code marks addon messages on custom channels as unsupported on Forever (TFL/Comm.lua:33-34). The channel only lists who is in it, so the addon can whisper them; real traffic goes over GUILD, PARTY/RAID and WHISPER.** Version 1.1.6 moved the roster channel because the server had begun refusing some players on the old `TheFishingLog` channel (`NOT_ALLOWED_IN_CHANNEL`). | [L] [S13]; [V] TFL/Fish.lua:23-25, 277-283, 569-602; TFL/Comm.lua:1-29; [I] trust point |
| **OneCast** (`onecast`, 1759549) | Forever; 202K; page says MIT (no LICENSE file in the zip; GitHub licence null) | Collection book of "114 catches…"; "Every catch has a rarity, from Common to Very rare, with its odds". Code: tier from best chance per catch, using **CMaNGOS Classic 1.12** loot tables: Common ≥ 10 %, Uncommon ≥ 1 %, Rare ≥ 0.1 %, Very rare below that. The code warns these are "Classic's odds: Forever's may differ". Rarity gems use Blizzard atlas `adventurers-followers-rare-gem`, with an icon fallback. | [L] [S15]; [V] OC/Odds.lua:1-7, 114-131; OC/Book.lua:899-930; [S16] |
| **Forever Fishing** (`forever-fishing`, 1708816) | Forever; about 1.6M; ARR | "Filter catches by All, Rare, Trophy or Common"; "22 achievements…"; "six Catch Mastery tiers… 10, 50, 100, 250, 500 and 1,000" catches | [L] [S28] |
| **Hooked!** (`hooked`, 1760811) | Forever; 464; ARR | "Reel in fast for a perfect catch and a higher combo multiplier"; "Fishing Dex: species catalogue with counts, rarity, zones and prices"; "Guild and party leaderboards (points, trophies, perfect streaks)…"; achievements as "collectible cards" | [L] [S30] |
| Hooked - Fishing Helper & Journal (`hooked-forever`) / Hooked - Fishing addon (`hooked-fishing-addon`) | Forever, 2.9K / **Retail** 12.1.5, 247 | "every fishing pool on your map, a spots journal…" / "tracks catches, time, value, skill…" (no collection or rarity in their summaries) | [L] [S21] |
| **WoW Fish Counter** (`wow-fish-counter`, 1294461) | Retail + **Forever**: files 1.4.0–1.4.7 tagged game version 1.60.1 since 2026-11-05; MIT | "Track your catches, build a fishing collection log, and fish with one key."; milestones; rare-catch sounds | [V] CF/files_1294461.json; [L] [S32] |
| **Avid Angler** (`avid-angler`, 1681877) | Retail + Forever (v1.2.0 tagged 12.1.5 and 1.60.1); 1.2K | The collection features it lists are Retail's "Midnight Anglin' Score" | [V] CF/files_1681877.json; [L] [S33] |
| **ForeverFishing** (`foreverfishing`, 1758005) | Forever; 6.2K; last update Oct 21, 2026 | "distributes a weight and length to the fish you catch"; "a leaderboard for this, shared with other people who use the addon" | [L] [S31] |
| **Improved Forever: Fishing** (`improved-forever-fishing`, 1755542) | Forever; 8.6K; MIT | "The session's catches hang on a rope stringer under the minimap"; "The first time you catch a new fish, it gets a cinematic of its own." | [L] [S35] |
| FishDex (`fishdex`) / Fishdex - Fishing Field Guide | Forever; 434 / 349 | "every fish, trophy and wreck you can fish, filled as you catch them" / "log every fish, trophy and treasure" | [L] [S18][S19] |
| Guild Fishing Forever / Vangarde Fishlog / Fishing Champion Forever | Forever; 107 / 48 / 7 | "achievements and a trophy page" / "badges, guild rankings, rival invitations and group tournaments" / "Guild fishing contests and tournaments" | [L] [S19][S20] |
| *Adjacent genre:* **Mobagotchi** (`mobagotchi`, 1822889) | Forever; 103; ARR | A virtual pet: "Each pet appears as its in-game 3D model"; hunger, happiness, energy, cleanliness and health; 5 growth stages; common, rare and legendary rarities; a farm with pens unlocked by raising Elders. Code: `PlayerModel` with `SetCreature(npcID)` or `SetDisplayInfo`, `SetPortraitZoom`, `SetCamDistanceScale` and `SetAnimation`. | [L] [S45]; [V] MG/Data.lua:4-5; MG/UI.lua:228, 701-704, 1057-1071; MG/Farm.lua:443-448, 512 |
| *Adjacent genre:* TravelArcade (`travelarcade`) | Forever; 41 | "quick minigames and a virtual pet" | [L] [S47] |
| *Brief-named, not a match:* Forge Fishing (`forge-fishing-forgedmc`, 1487432) | **Retail only** (12.0.5, last file 2026-03-25) | Weight and length are **rolled** per catch ("rolls a precise measurement within that species' real bounds"), graded Tiny…Trophy | [L] [S27] |
| *Brief-named, not a match:* SCHOOLED (`schooled`) | **Retail** 12.1.5; 109 | "Fishing achievement tracking made easy!" | [L] [S22] |
| *Brief-named, no collection features:* Splash Fish (`splash-fish`) · Fishing Forever (`fishing-forever`) | Forever | No collection, weight or record features in their descriptions | [L] [S34][S29] |

---

## 5. Comparison matrix

Key: ✔ = yes, ✖ = no, ◐ = partial. "L" marks a cell taken from the listing only. MA = My Aquarium, VB = Vibe, SR = SuperRod, TFL = The Fishing Log, OC = OneCast.

| Dimension | MA | VB | SR | TFL | OC | Hooked! (L) | Forever Fishing (L) |
|---|---|---|---|---|---|---|---|
| Real catches populate a tank | ✔ via the bucket | ✔ immediately (or mirrors bags) | ✖ (8 fixed sprites) | ✖ | ✖ | ✖ | ✖ |
| Catch detection | loot window + `IsFishingLoot` | `CHAT_MSG_LOOT` + cast window | both (loot window, confirmed by chat) | loot paths, deduplicated | (not inspected) | ? | ? |
| Fish rendering | custom pixel atlas (8 shapes × 7 tilts) | item icons in frames | 1 custom sprite, tinted | cards/icons | icons + Blizzard gem atlas | cards | list |
| Currency: sources | pearls from first catches, happy fish, hand-feeding, algae, clam | ✖ | ✖ | XP / bounties (L) | ✖ | points (L) | ✖ |
| Currency: sinks | decor, statues, filter, tank size, medicine | ✖ | ✖ | ? | ✖ | ? | ✖ |
| Capacity growth | 6 → 8 → 10, bucket 12 | unlimited (fish shrink) | n/a | n/a | n/a | n/a | n/a |
| Rarity source | species flag (3 fish) | random roll per fish, cosmetic | trophy/rare classes | weight roll + 1 % specimen | Classic loot odds → 4 tiers | ✔ (L) | All/Rare/Trophy/Common filter (L) |
| Size / weight | trophy lbs from item name | ✖ (README avoids "fabricated" sizes) | trophy names | rolled weight per catch | ✖ | ✖ | ✖ |
| Unlock triggers | dungeon final boss, species catches | ✖ (8 milestones only) | ✖ | bounties, ranks (L) | ✖ | achievements (L) | 22 achievements, mastery tiers (L) |
| Care simulation | hunger, water, algae, disease, oil, stress, trust, energy | hunger, temperature | ✖ | ✖ | ✖ | ✖ | ✖ |
| Fish AI | utility softmax with 10 goals | waypoints, schooling, personality | wander / click-follow | ✖ | ✖ | ✖ | ✖ |
| Growth / life stage | juvenile → adult → elder | stub (always adult) | ✖ | ✖ | ✖ | ✖ | ✖ |
| Death penalty | permanent; about 19 h of play; Memorials | permanent; 1 h wall clock; cold in ~3 min | n/a | n/a | n/a | n/a | n/a |
| Offline behaviour | growth at 25 %, no needs | clocks keep running | n/a | n/a | n/a | n/a | n/a |
| Instance pause | ✔ | ✖ | n/a | n/a | n/a | n/a | n/a |
| Account vs character data | account (one shared tank) | per character | both | both | both | ? | ? |
| WoW integrations | dungeons, zones in the journal | Cooking recipes, AH value, zone temperature | AH snapshot, gear, CVars | zones, frenzies, skill | zones, pools, recipes, gear | AH/TSM (L) | Cooking (L) |
| Social | version check only | ✖ | Discord text | records, matches, bounties via addon channel | ✖ | guild/party leaderboards (L) | ✖ |
| Themes / scenery | 5 backgrounds (some unlockable) | 8 colour themes | 5 environments | Blizzard-styled UI | 33 window themes (L) | ? | ? |
| Licence | ARR | none | page ARR / LICENSE MIT (code) | ARR | MIT (page) | ARR | ARR |

Sources for the cells are in §1–§4. "?" means not inspected.

---

## 6. Adopt / improve / avoid

**Adopt** (re-implement under our own names and art):
1. **A holding area before the tank.** The player chooses residents, and the cap creates pressure (MA). [V]
2. **Loot-window detection with `IsFishingLoot()`, guarded for secret values, plus chat confirmation** to cope with stacks and containers (MA, SR). [V]
3. **A stable look hashed from the name for unknown fish**, so new Forever fish still appear (MA). [V]
4. **Trophy fish whose weight is in the item name** ("N Pound X") become weight records (MA, TFL, SR). [V]
5. **Offline-safe care.** No needs offline; growth continues at a reduced rate; auto-pause in instances; one early warning (MA). [V]
6. **Tiered chat verbosity**, with reminders only while the tank is closed; a tank-only compact view; alpha and scale controls (MA). [V]
7. **A utility-AI fish brain** with needs and softmax goal selection, which makes fish read as alive (MA). [V]
8. **Helper creatures that automate one chore each**: one eats algae, one eats leftovers, one produces currency (MA). This maps directly onto Insaniquarium's helper pets. [V/I]
9. **WoW activity as unlock triggers.** Dungeon clears from `ENCOUNTER_END` (registered and live in the Forever dump), and species catches unlocking scenery (MA). [V] API: `ENCOUNTER_END` live=yes
10. **A cinematic catch-to-tank moment** (catch card, bobber hand-off, flight into the tank) and journal hover-to-locate (VB). [V]
11. **Rarity grounded in loot odds** (OC tiers) combined with **per-catch rolls** (TFL's low-skewed weight and 1 % specimen chance). [V]
12. **Blizzard UI art via atlas with a fallback** (OC gems, MA dialog frames), and **3D creature models through `PlayerModel`** (MG). [V]
13. **Shareable brag text** ("Copy Report", SR/TFL), and test slash commands for QA (MA). [V/L]

**Improve:**
1. **Make rarity mechanical.** It should change income, aura or growth, not only colour (VB is cosmetic; MA has only a flag). [V/I]
2. **Life stages and traits:** MA has 3 stages; VB has a stub. Add traits that are inherited or rolled and actually matter. [V/I]
3. **Capacity:** MA's single 10-fish tank becomes tiered tanks or biomes, such as fresh, salt and special water. MA's water label is inert. [V/I]
4. **Failure:** both rivals use permanent death. Use recoverable states such as sickness or dormancy by default, with an optional hardcore mode. [I]
5. **Visuals:** replace icons (VB) and bundled pixel art (MA) with in-client models and textures. Mobagotchi already ships `PlayerModel` creatures on Forever; the forever-api topic needs to confirm which fish models exist. [V/I]
6. **Unlock data:** match encounter IDs rather than English boss names, and verify the new Forever dungeons (MA's lists are pre-launch). [V/I]
7. **Social:** prefer guild and party addon messages over custom chat channels; TFL had to move channels after server refusals. Keep rolled-weight leaderboards honest by labelling them, or keep records personal. [V/I]

**Avoid:**
1. **Death clocks that run offline or in normal zones**: VB's 1 h meal clock and cold Dun Morogh. [V/I]
2. **One-click wipes without confirmation** (VB's RESET, CLEAR CATCHES, `/vfish reset`). [V]
3. **Stats the player never sees** (`bondScore`) and **stub fields** (`lifeStage`). [V]
4. **Classifying fish by name fragments alone.** VB caught a Sharpening Wheel; MA had to remove two quest items. Use explicit ID tables first. [V] MA/Core.lua:240-255; VB/Core/VibeFishin.lua:808, 4989-4995
5. **A single huge chunk** that hits Lua 5.1's 200-local limit (VB). [V]
6. **Calling `InterfaceOptions_AddCategory` alone.** [V/I]
7. **Bundling large fonts or art when in-client assets exist** (SR: about 4.4 MB of fonts; MA: 14 MB of TGA). [V]
8. **A decorative "aquarium" unconnected to play** (SR). [V]
9. **Borrowed trade dress:** MA's bucket, pearls, dungeon ornaments and class statues; VB's "THE DAILY CATCH". Keep ideas, rename everything. This follows owner rule 6. [I]
10. **Releases with no changelog** (MA: 5 zips in 24 h) and **a release burst followed by silence** (VB). [V/L]

---

## 7. Differentiation opportunities for Azeroth Aquarium

**Insaniquarium's Virtual Tank loop, mechanics only (StrategyWiki, [L] [S36]):**
- Fish "cannot die from any source".
- Fish drop currency (shells) that the player collects.
- A shop with 3 fixed slots and 4 rotating slots, including very rare stock.
- Sequential upgrades: housing capacity 10 → 20, a periodic event attractor, better food.
- A pet cap of 3 → 4 → 7.
- Growth over days; hunger shown about three times a day.
- A screensaver mode.

"Gap" below means a gap among the addons inspected in §1–§4.

| Opportunity | Gap in competitors | Tag |
|---|---|---|
| **A production economy.** Fish (by species, stage and rarity) produce collectible currency; reinvest it in fish, decor and upgrades | MA earns currency only from care (one clam produces); VB/SR have none | [V/I] |
| **RPG progression layer.** Aquarist level and XP, upgrade trees like talents, tank "gear" (filter, heater, lights) shown with WoW item-quality colours, quests and bounties | No tank addon has levels or XP (TFL ranks anglers; Hooked! has combos and bounties) | [V/L/I] |
| **Two-layer rarity.** Species tier from real catch odds (OC-style) plus individual rolls (size/specimen, variant) that **change mechanics** | VB is cosmetic; MA is a flag; TFL/OC are journal-only | [V/I] |
| **Habitats.** Fresh, salt and special waters (deviate, elemental, frenzy-caught) need tank upgrades; mixed tanks have trade-offs | MA's water type is a label; VB has only zone temperature | [V/I] |
| **WoW-wide unlock graph.** Dungeons *and* raids, fishing ranks, zones, reputation, holidays and tournaments feed one achievement tree with points and titles | MA covers dungeons and a few catches; VB has 8 milestones | [V/I] |
| **Forgiving by default.** No death in the default mode (as in Insaniquarium's VT), with an opt-in hardcore tank | Both rivals use permanent death | [V/L/I] |
| **Rotating shop stock and periodic tank events** (a defend-the-tank visitor, as a mechanic only) | Absent in all competitors | [V/I] |
| **WoW-native visuals:** 3D creature models (`PlayerModel`, as Mobagotchi does) or Blizzard textures | MA uses custom pixel art; VB uses icons | [V/I] (fish model availability belongs to another topic) |
| **Multiple tanks / endgame prestige** | MA has one 10-fish tank | [V/I] |

---

## 8. Technical lessons for design (from shipping Forever code)

| Lesson | Evidence | Tag |
|---|---|---|
| The loot-window pattern works on Forever. `LOOT_READY`/`LOOT_OPENED` are verified and live in the dump; `IsFishingLoot`/`GetLootSlotLink` are present ("undocumented") | MA/Core.lua:433-455; SR/Tracker.lua:1593-1625; API [S37] | [V] |
| The chat pattern also works but needs a time window and exclusions; `CHAT_MSG_LOOT` is verified live | VB/Core/VibeFishin.lua:4160-4202; API [S37] | [V] |
| Guard secret values (`issecretvalue` is verified in the dump) on zone names, unit names, loot links and encounter args | MA/Core.lua:19-23, 223-224, 404-450, 762; SR/Tracker.lua:1603-1617; SR/CatchData.lua:59 | [V] |
| `BOSS_KILL` registers but isn't seen live; use `ENCOUNTER_END` (live) and keep a fallback | MA/Core.lua:733-734; API: BOSS_KILL register=ok live=no | [V] |
| Addon messages: version check and records work. Skip them in instances (MA) and expect custom channels to be refused (TFL) | MA/Version.lua:31-38; TFL/Comm.lua:24-29 | [V] |
| Options panel: register through `Settings.RegisterCanvasLayoutCategory`, falling back to `InterfaceOptions_AddCategory`. The API dump lists neither. | WOW/CheapUpgrades/Options.lua:975-987; WOW/Curator/UI/Options.lua:806-818 | [V] |
| 3D creatures in addon frames: `PlayerModel` + `SetCreature`/`SetDisplayInfo`/`SetCamDistanceScale`/`SetAnimation` ship in a Forever addon. These methods appear under `FrameAPICharacterModelBase` in the dump. | MG/UI.lua:228, 701-704; MG/Farm.lua:443-448; API [S37] | [V] |
| `GetPlayerFacing` (verified) is a cheap source of "world motion" for tank flavour | VB/Core/VibeFishin.lua:4270-4279; API [S37] | [V] |
| Account-wide SavedVariables suit a shared "home" tank; per-character suits per-hero journals | MA TOC vs VB TOC | [V/I] |

---

## 9. Not found, and what I tried

| Target | Tried | Result |
|---|---|---|
| Superrod by web search | WebSearch `"SuperRod" World of Warcraft addon fishing aquarium` | No SuperRod hit (Retail look-alikes only) [S41] |
| Superrod on CurseForge | WebFetch `/wow/addons/superrod` and `/super-rod`; CF search "aquarium" | **Found** at `/superrod`, and listed in CF's own "aquarium" search; `/super-rod` returns 404 [S7][S17][S43] |
| Superrod / My Aquarium source repos | `gh search repos superrod`, `"super rod"`, `super-rod`, `AnglersAquarium`; `gh search code AnglersAquariumDB`, `SuperRodDB`, `"## Title: My Aquarium"` | No relevant repos [S42] |
| My Aquarium by slug | `/wow/addons/my-aquarium` and `/myaquarium` | 404 / **found** [S43][S1] |
| My Aquarium changelog and comments | CF file page for 9879323; API `/files/<id>/change-log` and `/changelog` | Latest file: "File has no changelog"; API 404; comments (2) not in the fetched page [S4] |
| Other tank or pet addons | CF searches "fish tank", "pond", "virtual pet" | No other fish-tank addon; adjacent pets Mobagotchi and TravelArcade [S47] |
| WowUp Hub search | `wowup.io/addons/search?q=aquarium`, `?q=vibe` | "No addons on the Hub match" for both, even though Vibe is at `/addons/2797991`, so the search isn't usable this way [S39] |
| WowUp page by CurseForge ID | `wowup.io/addons/1823656` (My Aquarium's CF project ID) | HTTP 404 [S48] |
| Wago search | `addons.wago.io/search?q=aquarium` | Rendered by the browser; no results visible [S40] |
| Exact-title "Hooked", "Schooled" | CF searches | None exact. Near-matches: "Hooked!", "Hooked - Fishing Helper & Journal", "Hooked - Fishing addon"; "SCHOOLED (Fishing achievements made easy!)" [S21][S22] |
| Forge Fishing for Forever | CF page and search | Retail only [S27] |
| Insaniquarium fandom wiki | WebFetch the Virtual Tank Mode page (current and oldid) | HTTP 402; used StrategyWiki instead [S44][S36] |

**Premise notes:**
- Plain `curl` to `www.curseforge.com/api/v1/mods/<id>/files` and `/files/<fileId>` returns JSON, and `mediafilez.forgecdn.net` serves zips. Only HTML pages, `/mods/<id>` and search returned 403. [V]
- `wowup.io/addons/<id>` takes **WowUp Hub IDs** (2797991 is Vibe's, sourced from GitHub). A CurseForge project ID there returned 404, and the Hub says it lists only GitHub/GitLab releases. [V] [S12][S48][S39]

## 10. Open questions
- Will the owner accept non-lethal care by default, or is permanent death wanted as an option?
- Should the tank be account-wide (as MA) or per character (as VB)?
- My Aquarium is a near-identical concept under ARR. Is the differentiation in §7 enough? Should we avoid pearls, bucket and ornament framing entirely?
- Can OneCast's CMaNGOS-derived odds be reused? The page says MIT but there is no LICENSE file, and the upstream data's own licence is unknown. Or should we generate our own from Forever observations?
- Forever-specific systems that only competitors mention need verification by the forever-fishing topic: "feeding frenzy" waters and the Luremaster Legacy talent (TFL, OC); the new fish "Whimsyfin", which MA says has an unconfirmed ID; and the 9 new dungeons. [L] TFL/FrenzyLocations.lua:1-20; MA/Data.lua:69-70
- Several 1.60.1/Forever projects show dates before 2026-11-04: Splash Fish (Oct 31), ForeverFishing (Oct 21), and TFL's "static-frenzy-research-2026-10-23". Was there a pre-launch period? I didn't pursue this.

## Sources
1. CurseForge, My Aquarium project page: https://www.curseforge.com/wow/addons/myaquarium
2. CurseForge, My Aquarium gallery: https://www.curseforge.com/wow/addons/myaquarium/gallery (5 screenshots saved to `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-myaq-shots/`)
3. CurseForge API, My Aquarium files: https://www.curseforge.com/api/v1/mods/1823656/files?pageIndex=0&pageSize=50&sort=dateCreated&sortDescending=true → `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/cf-api/myaq_files.json`
4. CurseForge, My Aquarium file page: https://www.curseforge.com/wow/addons/myaquarium/files/9879323
5. My Aquarium zip: https://mediafilez.forgecdn.net/files/9879/323/MyAquarium8.zip → `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-myaquarium8/` (alias MA)
6. My Aquarium screenshots: https://media.forgecdn.net/attachments/2289/94/01_my_aquarium-png.png (and /84/, /92/, /95/, /87/)
7. CurseForge, SuperRod: https://www.curseforge.com/wow/addons/superrod
8. CurseForge API, SuperRod files: https://www.curseforge.com/api/v1/mods/1797782/files?pageIndex=0&pageSize=50&sort=dateCreated&sortDescending=true → `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/cf-api/superrod_files.json`
9. SuperRod zip: https://mediafilez.forgecdn.net/files/9833/251/SuperRod-1.4.0.zip → `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-superrod140/` (alias SR)
10. Vibe repository: https://github.com/peperonikiller/Vibe-Fishin---Aquarium; local clone `/home/corey/.cache/azeroth-aquarium-scratch/refs/VibeAquarium` @ d940b9c (alias VB)
11. GitHub API for Vibe: https://api.github.com/repos/peperonikiller/Vibe-Fishin---Aquarium (with `/releases` and `/commits`)
12. WowUp Hub, Vibe: https://wowup.io/addons/2797991 (cached `/home/corey/.cache/azeroth-aquarium-scratch/refs/wowup.html`)
13. CurseForge, The Fishing Log: https://www.curseforge.com/wow/addons/the-fishing-log
14. The Fishing Log zip: https://mediafilez.forgecdn.net/files/9887/233/TheFishingLog-1.1.6.zip → `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-fishinglog116/` (alias TFL)
15. CurseForge, OneCast: https://www.curseforge.com/wow/addons/onecast
16. OneCast zip: https://mediafilez.forgecdn.net/files/9915/81/OneCast-1.2.7.zip → `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-onecast127/` (alias OC); repo https://github.com/rynmon/OneCast (GitHub API licence: null)
17. CurseForge search "aquarium": https://www.curseforge.com/wow/search?page=1&pageSize=50&sortBy=relevancy&search=aquarium&class=addons
18. CurseForge search "fish collection": https://www.curseforge.com/wow/search?page=1&pageSize=50&sortBy=relevancy&search=fish%20collection&class=addons
19. CurseForge search "fishing log": https://www.curseforge.com/wow/search?page=1&pageSize=50&sortBy=relevancy&search=fishing%20log&class=addons
20. CurseForge search "fishing forever": https://www.curseforge.com/wow/search?page=1&pageSize=50&sortBy=relevancy&search=fishing%20forever&class=addons
21. CurseForge search "hooked": https://www.curseforge.com/wow/search?page=1&pageSize=50&sortBy=relevancy&search=hooked&class=addons
22. CurseForge search "schooled": https://www.curseforge.com/wow/search?page=1&pageSize=50&sortBy=relevancy&search=schooled&class=addons
23. CurseForge search "forge fishing": https://www.curseforge.com/wow/search?page=1&pageSize=50&sortBy=relevancy&search=forge%20fishing&class=addons
24. CurseForge search "splashfish": https://www.curseforge.com/wow/search?page=1&pageSize=50&sortBy=relevancy&search=splashfish&class=addons
25. CurseForge search "avid angler": https://www.curseforge.com/wow/search?page=1&pageSize=50&sortBy=relevancy&search=avid%20angler&class=addons
26. CurseForge Fishing category: https://www.curseforge.com/wow/search?class=addons&page=1&pageSize=20&sortBy=latest+update&categories=fishing
27. Forge Fishing by ForgeDMC: https://www.curseforge.com/wow/addons/forge-fishing-forgedmc
28. Forever Fishing: https://www.curseforge.com/wow/addons/forever-fishing
29. Fishing Forever: https://www.curseforge.com/wow/addons/fishing-forever
30. Hooked!: https://www.curseforge.com/wow/addons/hooked
31. ForeverFishing: https://www.curseforge.com/wow/addons/foreverfishing
32. WoW Fish Counter: https://www.curseforge.com/wow/addons/wow-fish-counter
33. Avid Angler: https://www.curseforge.com/wow/addons/avid-angler
34. Splash Fish: https://www.curseforge.com/wow/addons/splash-fish
35. Improved Forever: Fishing: https://www.curseforge.com/wow/addons/improved-forever-fishing
36. StrategyWiki, Insaniquarium! Deluxe / Virtual Tank: https://strategywiki.org/wiki/Insaniquarium!_Deluxe/Virtual_Tank
37. ForeverAPI dump (client 1.60.1.70862): `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/docs/api.json`, queried with `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/tools/apiq.py` and inline `python3 -I`
38. Installed Forever addons: `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/CheapUpgrades/Options.lua:975-987`; `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/Curator/UI/Options.lua:806-818`
39. WowUp Hub search: https://wowup.io/addons/search?q=aquarium ; https://wowup.io/addons/search?q=vibe
40. Wago search: https://addons.wago.io/search?q=aquarium
41. WebSearch query `"SuperRod" World of Warcraft addon fishing aquarium` (2026-12-01): no SuperRod result
42. GitHub CLI searches, 2026-12-01 (`gh search repos/code`, terms listed in §9): no relevant results
43. 404s: https://www.curseforge.com/wow/addons/my-aquarium ; https://www.curseforge.com/wow/addons/super-rod
44. Insaniquarium fandom (HTTP 402): https://insaniquarium.fandom.com/wiki/Virtual_Tank_Mode
45. CurseForge, Mobagotchi: https://www.curseforge.com/wow/addons/mobagotchi
46. Mobagotchi plain zip: https://mediafilez.forgecdn.net/files/9886/94/MobagotchiPlain.zip → `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-mobagotchiplain/` (alias MG)
47. CurseForge searches "fish tank", "pond", "virtual pet": https://www.curseforge.com/wow/search?page=1&pageSize=50&sortBy=relevancy&search=fish%20tank&class=addons ; …&search=pond… ; …&search=virtual%20pet…
48. WowUp page by CurseForge ID (HTTP 404): https://wowup.io/addons/1823656
49. CurseForge API file lists: WoW Fish Counter https://www.curseforge.com/api/v1/mods/1294461/files?pageIndex=0&pageSize=10&sort=dateCreated&sortDescending=true ; Avid Angler https://www.curseforge.com/api/v1/mods/1681877/files?pageIndex=0&pageSize=10&sort=dateCreated&sortDescending=true → `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/cf-api/files_1294461.json`, `files_1681877.json`
