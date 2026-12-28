# Azeroth Aquarium research: index and critic's review

Date: 2026-12-01 · Status: research

> Dated 2026-12-01. Since then there are three client captures (`fixtures/captures/README.md`) and later studies (below);
> a line saying nothing is client-verified yet is history.


## Summary

- **There are seven documents, not six.** `curator-addon.md` is a seventh study that the brief does not list. It was committed with three of the others in `472839d`. All seven are indexed below. [V] (§Premise errors P2)
- **Nothing is client-verified yet.** `fixtures/captures/` is empty. No fishing loot window has been captured anywhere: the probe's 3 loot traces are not fishing. Every "V" in these documents is the brief's VERIFIED (code, client tables or dump), not the repo's `client-verified` tier (`AGENTS.md:23-27`). [V]
- **37 claims were re-opened against their sources, at least 3 per document.** 26 held outright. The other 11 held only with a caveat, or failed, were overstated or ambiguous, or conflict with a sibling document. [V] (§Spot-checks)
- **The four documents that cover catch detection agree on it.** On `LOOT_READY`, check `IsFishingLoot()`, read the slots in the same handler, commit on `CHAT_MSG_LOOT`, and keep handlers idempotent. Blizzard's loot frame and at least six Forever addons do this, but nobody has seen it on a fishing window. [V code / open]
- **The biggest cross-document tension is catches versus visuals.** The catch catalogue has about 30 raw-fish species, but the Forever client has only 8 fish-shaped creature models (4 of them small-fish bodies) and no eel, squid or jellyfish creature. `ModelSceneActor` has no colour-tint method, and the existing tank slice draws fish as item icons. The visual direction is the first owner fork. [V/I] (C7)
- **The tank must assign rarity itself.** Fishing loot is almost all Common. No document has a Forever drop-rate or catch-rate source; the only odds in play are OneCast's CMaNGOS Classic tables, under an unclear licence. [V/L]
- **There is a clear niche.** Fishing earns no Legacy Points, Curator counts a catch as one "gather", and no competitor has a production economy, tank levels or rarity that changes how a fish plays. [L/V]
- **Four claims fail re-verification.** The dump does settle the options API that competitor-addons calls unsettled: `Settings.*` is present and `InterfaceOptions_AddCategory` is absent. forever-fishing's "LOOT_READY fires twice" is a LEAD, not V. wow-progression's "all 44 coins fishable" overstates the sibling's evidence, which covers 30 of 44. wow-assets' "3D fish are plentiful" overstates.
- **Premise errors in the brief.** Addon code already exists: a skeleton, a probe, tests and a first tank-window slice, deployed to the client with the owner's approval. `docs/checks.md` has no LOOT_READY entry, and `api_feasibility_raw.txt` marks Lua-table APIs as ABSENT when they are present.
- **Top gaps, in order:** a real fishing capture; mapping catch species to visuals; a render-cost benchmark; catches per hour, to pace the economy; IDs for Forever-only rare fish; and which Dalaran (the dungeon or the open-world city) yields the hero coins.
- **Platform limits to design around.** SavedVariables reach disk only on reload or logout, and `ReloadUI` is reported blocked [L]. Addons cannot post in public chat [V]. Addon messages are throttled [L] and blocked for Trial and Veteran accounts [L]. Lua 5.1 allows 200 locals per function, and cast events carry secret values [V].
- **13 questions only the owner can answer** are listed at the end: death, account scope, visuals, which catches count, care and away time, social features, chance mechanics, distance from My Aquarium, testing capacity, and more.

## How to read this

**Tiers.**
- **V** VERIFIED: client tables, the ForeverAPI dump, Blizzard's 71139 UI source, or working Forever addon code.
- **L** LEAD: wiki, guide, listing, forum or addon-author claims.
- **I** INFERRED: reasoning.
- "(re-graded)" means my tier differs from the document's own tag.

**Path aliases.** Each `alias/file:line` resolves to an absolute path.

| Alias | Absolute path |
|---|---|
| `R/` | `/home/corey/projects/azeroth-aquarium/docs/research/` |
| `REPO/` | `/home/corey/projects/azeroth-aquarium/` |
| `AO/` | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/` (client 1.60.1.71139) |
| `FA/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/` (commit d7ba56e; dump of build 70862) |
| `UI/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/` (Blizzard UI 71139) |
| `SCR/` | `/home/corey/.cache/azeroth-aquarium-scratch/` (researchers' scratch: downloads, CSVs) |
| `CR/` | `/home/corey/.cache/azeroth-aquarium-scratch/critic/` (my query scripts) |

## Index

| Document | What it covers |
|---|---|
| `R/forever-api.md` | Forever 1.60.1 API capabilities: catch detection, item data, Fishing skill reads, 3D and 2D rendering, UI plumbing, sound, time, map, comms, secret values and the TOC. Includes signatures for headless stubs and six in-game open questions. It has the strongest evidence base: dump, Blizzard 71139 UI source and installed addons. |
| `R/forever-fishing.md` | Forever fishing compared with Classic: ranks, camping items (Fish Bowl, Rack, Hut), hotfixes and the Extravaganza. A catch catalogue covers fish, pools, Bloated fish, containers, trophies, junk, quest fish and gear, with client item classes and a recipe for classifying catches. The zone and catch lists are Classic-derived, so they are LEAD for Forever. |
| `R/competitor-addons.md` | A code-level teardown of My Aquarium (the closest rival, ARR), Vibe (no licence) and SuperRod (its "aquarium" is decoration), plus a survey of about 15 other Forever fishing and collection addons. Ends with a comparison matrix and an adopt / improve / avoid list. |
| `R/curator-addon.md` | **Not in the brief's list of topics.** It studies Curator, an installed Forever card-collecting meta-game with 183,061 downloads: its progression stack, rarity without pity, NPC-service tie-ins, reveal UX, facts about the Forever client, and patterns to adopt or avoid (loot boxes, gambling, churn). |
| `R/insaniquarium-virtual-tank.md` | The mechanics of Insaniquarium Deluxe's Virtual Tank (shells, store, traits, growth, companions, screensaver), checked against PopCap's readme. Also a table of source conflicts, a neutral distillation for an addon, and a genre scan (Stardew, ACNH, Neko Atsume, AbyssRium, Fish Tycoon). |
| `R/wow-progression-systems.md` | WoW progression, rarity and collection systems, and which of them Forever actually ships (the Legacy System, achievements, Collections, calendar). Housing, garrisons and Archaeology are absent, and battle pets are unconfirmed. Ends with 12 ranked tank mappings and Blizzard's own fixes for common pitfalls. |
| `R/wow-assets.md` | Forever-client art and audio an addon can use: creature displays, fish icons, frames and atlases, water, backdrops, decor and effect models, sounds and music. Each item is graded A / B / Blizz / DB2 / Listed against the 71139 tables, with a starter palette and a probe list. |

### Later studies (not re-checked by this critic)

These came after the critic's pass. Each one's own V/L/I tags stand until a later check re-grades them.

| Document | What it covers | Source |
|---|---|---|
| `R/fishing-log-addon.md` | The Fishing Log addon: a systems study. | commit 9d63a9e |
| `R/blizzlike-ui.md` | Blizzlike UI in Forever: which mainline templates load (no standard-only ones such as the Encounter Journal), the 368 Forever-only atlases, the in-combat close-button limit, and the Legacy window as the model for progression UI. | workflow wf_a7cfbb31-fec |
| `R/instances-and-bosses.md` | Forever's aquatic dungeons, raids and rares: encounter, NPC and map IDs. | Depths & Shores, wf_2d578535-694 |
| `R/instance-signals.md` | What a passive addon can see in Forever dungeons and raids: encounter events, kill credit, restrictions and secret values. | Depths & Shores, wf_2d578535-694 |
| `R/boss-and-shore-assets.md` | Boss, rare and shore assets in the client: displays, animations, spell visual kits and shore props. | Depths & Shores, wf_2d578535-694 |
| `R/in-game-second-screen.md` | A live tank on a second monitor inside the Forever client. | Desktop companion, wf_31ef91ee-083 |
| `R/companion-data-channel.md` | Getting the tank's data out of the client, and how fresh it can be. SavedVariables are written only at logout, /reload, quit or disconnect. | Desktop companion, wf_31ef91ee-083 |
| `R/companion-assets.md` | WoW-looking fish and backdrops for a desktop companion, outside the client. | Desktop companion, wf_31ef91ee-083 |
| `R/screensaver-tech.md` | Building the Windows screensaver/companion from this WSL machine (webview host, cross-build, Lua 5.1 in WASM). | Desktop companion, wf_31ef91ee-083 |
| `R/curator-standalone-client.md` | Curator's standalone client (the "Curator Forever" app): a tray sync-and-install tool that polls Curator's SavedVariables and rewrites a Feed.lua stub; never touches the running game; licences allow ideas only. | owner-forks.md#decided-companion-order-2026-12-07 (round3-apply wf_b760f538-b2f) |
| [Fishing-interface addons](fishing-ui-addons.md) | What one-key fishing addons do well and badly, and what an addon may do while the line is out. | [The Line Home](../design/owner-forks.md#decided-line-home-2026-12-25) |
| [Original 3D fish for Spyglass](spyglass-3d-tools.md) | Blender, local and hosted tools, catalog variety and two offline model studies. | [Desktop art decision](../design/owner-forks.md#decided-spyglass-original-3d-2026-12-18) |
| [Fish dishes](cooked-fish.md) | The 28 cooked items made from our fish: item, fish, Cooking rank, spell and recipe, from the client's own tables. | [The two-key pantry](../design/owner-forks.md#decided-food-pantry-2026-12-01) |

## Premise errors (the brief versus the evidence)

| # | Premise | Evidence | Verdict |
|---|---|---|---|
| P1 | "No addon code exists yet" | Commits `b09a29f` (skeleton, probe, tests) and `b769ae8` (a tank window that draws caught fish as icon sprites, `REPO/AzerothAquarium/UI/TankWindow.lua:107-108`). See also `REPO/STATE.md:5-7`. A copy sits in `AO/AzerothAquarium/`; deploying is owner-approved (`REPO/docs/design/brief.md:30-37`). | **Wrong.** forever-fishing (`R/forever-fishing.md:47`), wow-progression (`R/wow-progression-systems.md:58`) and wow-assets (`R/wow-assets.md:50`) flag it; I re-verified it. |
| P2 | Researchers returned for six topics | `R/` holds 7 documents. `curator-addon.md` was committed in `472839d`. The kickoff handoff plans "6 researchers" (`REPO/docs/handoffs/2026-12-01-kickoff.md:21`). | **Wrong.** Indexed as an extra study. |
| P3 | LOOT_READY fires twice "(see docs/checks.md)" | `FA/docs/checks.md:1-45` covers PLAYER_DEAD, MERCHANT_CLOSED, AUCTION_HOUSE_CLOSED, zone text and "rested"; a grep for "loot" across the whole 228-line file finds nothing. | **Wrong** (`R/forever-api.md:48`; re-verified). |
| P4 | `api_feasibility_raw.txt` ABSENT rows are reliable | `SCR/api_feasibility_raw.txt:103-105,241-242` mark `Settings.*` and `GameTooltip:SetItemByID/SetHyperlink` absent. The dump's `tables.Settings` has 64 members, including `RegisterCanvasLayoutCategory`. `AO/RoadToSixty/GearCard.lua:86` calls `SetItemByID`. | **Wrong** for Lua-table members and widget methods (`R/forever-api.md:50`; re-verified). |
| P5 | "~150 working Forever addons" | `AO/` holds 146 folders, our own build included. forever-api counts 35 that never load on Forever (`R/forever-api.md:49`; I did not re-verify that count). | **Overstated** |
| P6 | Forever "loads MAINLINE API shims, not classic ones" | True for the API surface. But the creature tables are Classic-sized (`R/wow-assets.md:8`), the Classic pet journal loads for camelot (`UI/Blizzard_Collections/Blizzard_Collections.toc:28-29`), and `C_Housing` is present although housing is excluded (`R/wow-progression-systems.md:37,77`). | **Partly true.** Never infer a feature from API presence. |
| P7 | Topic-brief premises that researchers corrected (re-verified only where noted) | The VT has no unlock condition (`R/insaniquarium-virtual-tank.md:6`; readme re-verified). Pinchy, Ironjaw and Crafty are absent from Forever (`R/forever-fishing.md:44`). The wiki's patch pages are redirects (`:41`). Forge Fishing and SCHOOLED are Retail-only (`R/competitor-addons.md:16`). The achievement is "Fisherfriend", and Fish Feast is a Wrath recipe (`R/wow-progression-systems.md:50-51`). No jellyfish, squid, octopus or eel creature exists (`R/wow-assets.md:53`). | **Wrong premises**, each reported in its own document |

## Spot-checks

Each row re-opens the cited source. Results: **Held**, or the problem found.

| # | Doc | Claim checked | Source re-opened | Result |
|---|---|---|---|---|
| 1 | forever-api | `checks.md` has no LOOT_READY entry (`:48`) | `FA/docs/checks.md:1-45` | Held |
| 2 | forever-api | 3 loot traces show one LOOT_READY each. The auto-loot trace has LOOT_CLOSED ×2 at 139 ms and no LOOT_OPENED. Lifetime counts 648 / 167 / 826 (`:10,74`). | `FA/docs/api.json` `timeline.traces["loot window"]` and `events.LOOT_*` (`CR/q_traces_dump.py`, `CR/q_api.py`) | Held. None of the 3 is a fishing trace. |
| 3 | forever-api | The dump has `Settings.Register*`; `InterfaceOptions_AddCategory` is absent (`:16,50`) | `FA/dumps/1.60.1.70862/20261108-200900.json.gz` (`tables.Settings`; 48,422 globals). `UI/` grep: 0 files. | Held |
| 4 | forever-api | Two four-rank "Fishing" chains exist; 131474 is absent (`:9`) | `SCR/forever-api/dl-wago/SpellName_71139.csv` | Held |
| 5 | forever-api | Fishing is the 4th return of `GetProfessions()`; `GetProfessionInfo` has 11 returns (`:13,185-186`) | `UI/Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBook.lua:21,55`; api.json `GetProfessions` n=7 | Held |
| 6 | forever-api | The SOUNDKIT source file has "886 numeric lines" (`:255`) | `UI/Blizzard_SharedXML/Mainline/SoundKitConstants.lua` | Not reproduced: 894 lines match `= <digits>` (888 under a strict pattern). Trivial; wow-assets' 894 matches. |
| 7 | forever-fishing | Expert book 16083 needs skill 125 and level 20 (`:7,58`) | `SCR/forever-fishing/wago/itemsparse_csv/ItemSparse.1.60.1.71139.csv` (RequiredSkill 356, rank 125, level 20) | Held |
| 8 | forever-fishing | 10 of 12 Bloated fish are Uncommon + BoP (`:10`) | same CSV: quality 2, Bonding 1. 6644 and 6646 are quality 1, Bonding 0. | Held |
| 9 | forever-fishing | Tastyfish stack to 40 and last 4 h (`:105`) | same CSV, item 19807: Stackable 40, DurationInInventory 14400, BoP | Held |
| 10 | forever-fishing | Hotfix wording: Rack lures for everyone and Bloated fish odds (Nov 16), more tournament winners (Nov 13), "There is no loot" (Nov 10) (`:85-87,92`) | `SCR/forever-fishing/blizz/hotfix_us.txt:747-754,1072-1081,1448-1457` | Held |
| 11 | forever-fishing | "Forever fires LOOT_READY twice per window (~0.25 s apart)", tagged V (`:20`) | `AO/Farscribe/Loot.lua:19,129-131` and `AO/Curator/Quests.lua:2057` are code comments. The probe saw one per window (check 2). | **Tier overstated, re-graded to LEAD.** Unresolved for fishing windows. |
| 12 | forever-fishing | Subclass 7/8 is "Tradegoods/'Meat'" (`:313`) | `SCR/forever-api/dl-wago/ItemSubClass_71139.csv:84` reads `Cooking` for class 7, subclass 8 | **Failed** (minor) |
| 13 | competitor-addons | My Aquarium scans the loot window with `IsFishingLoot()` behind a secret guard (`:81`) | `SCR/competitor-addons/dl-myaquarium8/x/AnglersAquarium/Core.lua:433-455` | Held |
| 14 | competitor-addons | Vibe's rarity odds are 84 / 14 / 1.6 / 0.35 / 0.05 % and its variant odds 97 / 2 / 0.5 / 0.4 / 0.1 % (`:157-158`) | `SCR/refs/VibeAquarium/Core/VibeFishin.lua:1473,1491-1494` | Held |
| 15 | competitor-addons | SuperRod's aquarium strip never reacts to catches (`:211`) | `SCR/competitor-addons/dl-superrod140/x/SuperRod/Tracker.lua:855-866,1683-1684` | Held |
| 16 | competitor-addons | "The ForeverAPI dump doesn't list either function" (the options API) (`:191,356`) | as check 3 | **Failed.** The dump lists `Settings.RegisterCanvasLayoutCategory` and lacks `InterfaceOptions_AddCategory`, so Vibe's only call path is dead [I]. |
| 17 | competitor-addons | "No fishing, collection or aquarium addon is installed" (`:50`) | listing of `AO/` (146 folders) | **Partly failed.** No third-party fishing or aquarium addon is installed. But AllTheThings, AtlasLootContinued_Collections and Curator are, plus our own AzerothAquarium build. |
| 18 | curator-addon | Zone-booster odds per card: 0.05 / 0.25 / 1.2 / 6.5 / 22 %; titanforged 2 % (`:79`) | `AO/Curator/Collection.lua:9-21` | Held (common is 70 % by remainder) |
| 19 | curator-addon | A catch is `LOOT_READY` + `IsFishingLoot()`, deduplicated within 1 s, counted as one "gather" (`:265`) | `AO/Curator/Quests.lua:2057-2068` | Held |
| 20 | curator-addon | `ReloadUI` is blocked for addons, tagged L (`:45,353,387`) | `AO/Curator/UI/Save.lua:341-345,414-419`. In api.json, `ReloadUI` is an undocumented global and is absent from the 47 `blocked` records (`CR/q_blocked.py`). | Held as the author's report; **unresolved** |
| 21 | curator-addon | "Both functions are in the Forever UI source" (the options API) (`:372`) | `UI/Blizzard_Settings_Shared/Blizzard_Settings.lua` (cited `:134-162`); `InterfaceOptions_AddCategory` appears in 0 files under `UI/` | **Ambiguous.** True of the two Settings functions. The fallback named in the same bullet exists in neither the UI source nor the dump. |
| 22 | insaniquarium | The VT is playable "any time", with 200 starting shells (`:6`) | `SCR/insaniquarium-virtual-tank/popcap/popcap_readme_2011.txt:172-173,308-309` | Held |
| 23 | insaniquarium | Owned fish never die and need 3 pieces of food a day (`:8`) | same file `:311-313` | Held |
| 24 | insaniquarium | The screensaver earns shells only with a feeder pet and a collector pet (`:16-17`) | same file `:383-389` | Held |
| 25 | insaniquarium | The store has 8 slots (`:10`) | `SCR/insaniquarium-virtual-tank/wiki/pages/The_Fish_Emporium.wiki:10` says "eight slots"; `.../strategywiki/Insaniquarium_Deluxe_Virtual_Tank.wiki:20` says 3 static + 4 rotating | Held for its source, but **conflicts** with `R/competitor-addons.md:325` (both LEAD) |
| 26 | insaniquarium | Capacity goes from 10 to 20 (`:12`) | `.../wiki/pages/Bubbulator.wiki:5` | Held |
| 27 | wow-progression | The Legacy System loads only in camelot; its IDs are 2802 / 4225 / 1187-1189 (`:64`) | `UI/Blizzard_LegacySystem/Blizzard_LegacySystem.toc:3`; `UI/Blizzard_APIDocumentationGenerated/LegacyConstantsDocumentation.lua:10-14` | Held |
| 28 | wow-progression | The housing editor loads only in `standard`; the Garrison UI excludes camelot (`:77`) | `UI/Blizzard_HouseEditor/Blizzard_HouseEditor.toc:5`; `UI/Blizzard_GarrisonUI/Blizzard_GarrisonUI.toc:10-11` | Held |
| 29 | wow-progression | Battle-pet features are gated on an expansion level of Mists or higher (`:48`) | `UI/Blizzard_Collections/Classic/Blizzard_PetCollection.lua:8`; `.../Blizzard_Collections.toc:28-31` | Held |
| 30 | wow-progression | Legacy tradeskill points come only from non-gathering crafts, so fishing earns none (`:7`) | `SCR/wow-progression-systems/wiki/Legacy_System.raw.txt:36-51` | Held (the source is LEAD) |
| 31 | wow-progression | "44 Dalaran coins … all fishable" (`:17,282`) | `R/forever-fishing.md:12,112`: QuestieDB marks 30 as fished (one of them also shown on a Wowhead page), and the other 14 have no evidence | **Contradicted** by the cited sibling |
| 32 | wow-assets | Curator draws creatures with `SetModelByCreatureDisplayID` (`:10`) | `AO/Curator/UI/Card.lua:478` (a bare call) | Held |
| 33 | wow-assets | The decor route through `SetModelByFileID` is grade A (`:10,71`) | `AO/Curator/UI/DiscoveryPage.lua:6372` (inside a `pcall`); fileIDs at `:6886-6887` | Held, but **weaker than A**. The call is pcall-wrapped, so a failed load is silent. |
| 34 | wow-assets | Curator's data has display 4878 "School of Fish" and the mana ray 130113 (`:494,514`) | `AO/Curator/Data/Darkshore.lua:14`; `AO/Curator/Data/Dalaran.lua:22` | Held |
| 35 | wow-assets | `FISHING_REEL_IN = 3407`, and there are 894 SOUNDKIT constants (`:18,55`) | `UI/Blizzard_SharedXML/Mainline/SoundKitConstants.lua:74` | Held |
| 36 | wow-assets | Kit 12891 is absent; kits 3407, 3355, 888 and 31578 are present (`:18,441`) | `SCR/wow-assets/dl/SoundKit_71139.csv` | Held |
| 37 | wow-assets | "3D fish are real and plentiful" (`:9`) | the document's own model table (`R/wow-assets.md:82-118`); `FA/docs/api.json` `widgets.ModelSceneActor`, 107 methods (`CR/q_actor.py`) | **Overstated.** Only 8 of the 31 models are fish, and 4 of those are small-fish bodies. There is no actor tint method (C7). |

## Decision-relevant facts

**Catch pipeline**
- **Catch detection:** on `LOOT_READY`, check `IsFishingLoot()`, then read `GetLootSlotType` / `GetLootSlotLink` / `GetLootSlotInfo` in the same handler. Commit the catch when its `CHAT_MSG_LOOT` receipt arrives. Sources: forever-api `:7,63`, forever-fishing `:369-377`, competitor `:18,351`, curator `:265`. **V** (code), never seen on a fishing window.
- **Make loot handlers idempotent.** The auto-loot trace fired LOOT_CLOSED twice and never fired LOOT_OPENED [V]. "LOOT_READY twice" is an addon author's claim. forever-api `:10,74,111`; forever-fishing `:20`. **L (re-graded from V in forever-fishing)**.
- **Never identify Fishing from channel events.** Their spellIDs were secret in 708 of 708 (START) and 597 of 597 (STOP); `UNIT_SPELLCAST_SENT` was plain in 17,775 of 17,775. forever-api `:8,296-300`. **V**.
- **Two "Fishing" spell chains exist** (7620… and 1240948…), and which one a cast carries is unknown. forever-api `:9`. **V / open**. forever-fishing `:8` omits the second chain.
- **Fishing skill:** read the 4th return of `GetProfessions()`, then `GetProfessionInfo`, and refresh on `SKILL_LINES_CHANGED`. Don't parse `CHAT_MSG_SKILL`, which was secret in 13 of 55 events. forever-api `:13,178-191`. **V**. The owner's characters read Fishing 1/75 (`:189`).
- **Classify catches by curated itemID tables,** not by class or quality. Fish span classes 7/8, 7/11, 0/5 and 12/0, and tournament fish are 15/0 and 2/4. Forever renamed items, so read names at runtime. forever-fishing `:17,21`; forever-api `:12`. **V** (DB2).
- **Item quality cannot carry tank rarity.** Fishing loot is almost all Common, so the addon must assign rarity itself. forever-fishing `:18`; wow-progression `:10`. **V** (DB2).
- **No Forever catch-rate or drop-rate data exists in any document.** The competitors' odds are CMaNGOS Classic 1.12, labelled "Classic's odds: Forever's may differ". Wowhead's zone tabs were unreadable. competitor `:231`; forever-fishing `:421`. **Not found**.

**Fishing content**
- **Forever fishing is the Classic ladder to 300 plus camping items.**
  - The Expert book 16083 needs skill 125 and level 20; the Artisan quest 6607 needs 225.
  - Fish Bowl at skill 20; Fishing Rack at 140 ("catch uncommon fish", provides lures); Fishing Hut at 300 ("catch rare fish").
  - forever-fishing `:7,9`; forever-api `:333-338`; `AO/WhatsTraining/Crafting/Recipes/Camelot/Fishing.lua:4-9`. **V (DB2) / L**.
- **Nov 16 hotfix:** the Rack provides lures for everyone, and Bloated fish from the Rack effect got a higher drop chance. 10 of the 12 Bloated fish are Uncommon + BoP. forever-fishing `:10,85-87`. **V**.
- **Still unidentified:** the Hut's "rare fish", the Chef's Knife's "unique fish", and the source of Seasonal Fish Steaks. forever-fishing `:11,415-425`. **Not found**.
- **Zone bands and per-zone catch lists are Classic data.** The new zones have only Wowhead samples. forever-fishing `:13,16`. **L**.
- **Some fish are night-only, day-only or seasonal,** and sources disagree on the windows. No weather effect was found. forever-fishing `:19,355-367`. **L**.
- **The weekly Extravaganza exists** (Nov 13 hotfix). It runs Sundays 14:00–16:00 per the wiki, and whether the calendar shows it is unknown. forever-api `:18,272-274`; forever-fishing `:14`. **V / L**.
- **Fishing earns no Legacy Points.** Curator counts a catch as one "gather", and a player asked for fishing content. wow-progression `:7`; curator `:32,283`. **L** (wiki, comments) plus **V** (Curator code).
- **44 named hero coins exist** (Poor quality). 30 have fishing evidence (QuestieDB's object-drop field, read as fished). One coin's Wowhead page says it is "fished in City of Dalaran". That name matches a dungeon, but this is a name match, so treat it as an inference [I]. `SCR/wow-assets/dl/Map_71139.csv` has map 2959 "City of Dalaran" with InstanceType 1 [V], and map 2980 "Dalaran City" with InstanceType 0 [V]. The Legacy wiki lists City of Dalaran as an "Experienced" dungeon (`SCR/wow-progression-systems/wiki/Legacy_System.raw.txt:49`) [L]. forever-fishing `:12,112,137`.
- **Absent from Forever:** Mr. Pinchy, Old Ironjaw, Old Crafty, Darkmoon fish and later-expansion junk. forever-fishing `:15,293`. **V (DB2) / L**.

**Rendering and assets**
- **3D models work in Forever addons.**
  - Curator uses ModelScene actors with `SetModelByCreatureDisplayID` (`AO/Curator/UI/Card.lua:478`, a bare call).
  - Mobagotchi, ForeverCCG and FlightMinigames use `PlayerModel`.
  - wow-assets `:10`; forever-api `:14,203`; competitor `:19`. **V** (code), not client-verified.
- **Only 8 of the 31 sea-life models are fish:** Fish (1 display), Frenzy (3 skins), piranha, lionfish, shark, hammerhead, toothless shark and mana ray. No jellyfish, squid, octopus, eel or seahorse display exists, and 40 Forever creature models are still unidentified. `R/wow-assets.md:82-131`. **V** (DB2; re-counted).
- **`ModelSceneActor` has no tint, colour or light method.** It has only `SetDesaturation`, `SetAlpha`, `SetScale`, `SetSpellVisualKit` and `SetGradientMask*`. Lights and fog belong to the scene or to a `PlayerModel`. `FA/docs/api.json` widgets via `CR/q_actor.py`. **V** (method list) / **I** (consequence).
- **Unmeasured:** render cost per model, ModelScene clipping and actor alpha fading. forever-api `:212-213,419`. **Not found**.
- **Fish item icons** exist for the vanilla fish items (`INV_Misc_Fish_*`) and the new Forever fish. Read them at runtime with `C_Item.GetItemIconByID`. wow-assets `:133-190`. **V**.
- **UI art:**
  - DialogFrame and Tooltip textures and the WoodenNeutral nine-slice are drawn by Forever-native addons.
  - Quality borders and glows come from Blizzard's ColorConstants.
  - Read `ITEM_QUALITY_COLORS` at runtime, because players can override them.
  - wow-assets `:14-15,196-278`; wow-progression `:10,57`. **V**.
- **Sounds:** SOUNDKIT has 894 constants, including `FISHING_REEL_IN` 3407. Kit 12891 is absent. `PlaySoundFile(fileID)` works (Curator). wow-assets `:18,405-443`; forever-api `:17,255-258`. **V**.
- **Both are INFERRED, and no Forever addon does either:** backdrops from loading-screen fileIDs, and water animated by cycling the `ocean_h` frames. wow-assets `:17,264,374-375`. **I**.

**Platform constraints**
- **Options panel:** use `Settings.RegisterCanvasLayoutCategory` or `RegisterVerticalLayoutCategory`. `InterfaceOptions_AddCategory` is absent. forever-api `:16,241`. **V** (re-checked).
- **TOC:** ship one unsuffixed `.toc` with `## Interface: 16001`. Don't branch on `WOW_PROJECT_ID` (it is 18). forever-api `:21,323,329`. **V**.
- **SavedVariables reach disk only on reload or logout,** and `ReloadUI` is reportedly blocked; Curator puts a secure `/reload` macro button under the cursor instead. curator `:349-355`. **L** (unresolved).
- **Secret values:** guard with `issecretvalue`. Cast spellIDs, `PARTY_KILL` GUIDs and the `ENCOUNTER_END` success flag can all be secret. forever-api `:293-305`; curator `:255,262,390`. **V** (dump) / **L**.
- **Comms:**
  - Addons cannot post in public chat.
  - Addon messages are at most 255 bytes, with a burst of about 10 per prefix.
  - Trial and Veteran accounts cannot send them, and a custom channel was refused (The Fishing Log).
  - forever-api `:19,282-288`; competitor `:230,355`. **V / L**.
- **Lua 5.1:** Vibe hit the 200-local limit in a single 5,130-line file. competitor `:146`. **V**.
- **API presence is not a feature.** `C_Housing` and `C_ArtifactUI` are present in api.json while their UIs are excluded, so decide from the TOC gates. wow-progression `:37`. **V**.

**Design landscape**
- **My Aquarium (ARR):**
  - Loop: a bucket of 12, then a tank of 6, 8 or 10; pearls from care; utility-AI fish; dungeon and catch unlocks.
  - Gaps: shallow rarity, an inert water type, a 10-fish cap.
  - competitor `:7-9,127-132`. **V**.
- **No competitor has** a production economy, tank XP or levels, rarity that changes play, habitats or rotating shop stock. competitor `:17`. **V / I**.
- **The VT core:**
  - Fish never die; they need 3 meals a day and drop shells only when fed.
  - Capacity goes from 10 to 20; traits are the rarity layer; companions automate.
  - Nothing is produced while the game is closed.
  - insaniquarium `:6-17`. **V** (readme) / **L**.
- **What Forever ships:**
  - Native: the Legacy System (points feeding a reward track and 3 trees), achievements as Legacy Challenges, account-wide Collections, Statistics and the calendar.
  - Absent: housing and garrisons. Unconfirmed: battle pets.
  - wow-progression `:7-9,64-79`. **V**.
- **Curator proves an audience** for a Forever progression meta-game (183,061 downloads).
  - Adopt: commit-first reveals, a popup queue, inn rest.
  - Avoid: cases, the Gambler tree, weekly churn.
  - curator `:13,232-246,423-433`. **V / L**.

## Contradictions & weak claims

| # | Issue | Where | Evidence | Status / action | Impact |
|---|---|---|---|---|---|
| C1 | **Options API.** competitor-addons says the dump lists neither function and "can't settle this". forever-api says `Settings.*` is present and `InterfaceOptions_AddCategory` absent. | `R/competitor-addons.md:191,356` vs `R/forever-api.md:16,50` | Checks 3 and 16 | forever-api is right. Use `Settings.*`, and drop the legacy fallback as dead code. | Low (settled) |
| C2 | **LOOT_READY twice.** forever-fishing tags it V; forever-api calls it an author claim, since the probe saw one per window. | `R/forever-fishing.md:20` vs `R/forever-api.md:10,48` | Check 11. No fishing trace exists. | Unresolved for fishing windows. Both documents dedupe (2 s / 1 s), so it does not block. Capture it. | Low |
| C3 | **Which Fishing spell is cast.** forever-fishing says the classic chain and never mentions the 1240948 chain (0 hits). forever-api says unknown, and Farscribe recorded both IDs. | `R/forever-fishing.md:8` vs `R/forever-api.md:9,87` | Check 4 | Open. Commit `472839d` makes the probe learn it from SENT. | Low (cast effects only) |
| C4 | **Hero coins.** wow-progression says all 44 are fishable; forever-fishing has evidence for 30. The Wowhead label "City of Dalaran" matches the name of a dungeon map [I: name match only]. | `R/wow-progression-systems.md:17,282` vs `R/forever-fishing.md:12,112` | Check 31; `SCR/wow-assets/dl/Map_71139.csv` (2959 InstanceType 1; 2980 InstanceType 0); the Legacy wiki lists City of Dalaran as an "Experienced" dungeon (`SCR/wow-progression-systems/wiki/Legacy_System.raw.txt:49`, L) | The set-page mapping (#10, `R/wow-progression-systems.md:405`) rests on unverified coins that may need fishing inside an instance. | Medium |
| C5 | **Artisan requirement.** wow-progression gives the generic skill 200; forever-fishing and forever-api give 225 for quest 6607, while ATT has `learnedAt=200`. | `R/wow-progression-systems.md:12,149` vs `R/forever-fishing.md:7,59`, `R/forever-api.md:190` | `AO/WhatsTraining/Crafting/Recipes/Camelot/Fishing.lua:8` (225) | Unresolved (LEAD on both sides). Matters only if tank ranks mirror the fishing brackets. | Low |
| C6 | **Expert requirement.** The client data says 125; the wiki says 150. | `R/forever-fishing.md:7,58` | Check 7 | Settled at 125 for the book. | Low |
| C7 | **Catches versus visuals.** wow-assets calls 3D fish "plentiful", but its own table has 8 fish models. The catch catalogue has about 30 species. The actor has no tint. forever-api recommends one ModelScene per tank, which shares one set of lights. The current slice draws icons. | `R/wow-assets.md:9,82-118,529-534` vs `R/forever-fishing.md:178-207`, `R/forever-api.md:216-219`; `REPO/AzerothAquarium/UI/TankWindow.lua:107-108` | Check 37; actor method list | No document maps item IDs to visuals. wow-assets' rarity ladder assigns rarity by creature model, unrelated to the catch (and it is INFERRED). This needs an owner fork plus probes (G2). | **High** |
| C8 | **Curator call-site tiers.** curator-addon treats pcall-wrapped call sites as LEAD; wow-assets grades the same addon A and forever-api grades it V. | `R/curator-addon.md:287` vs `R/wow-assets.md:10,71` | Check 33: `Card.lua:478` is a bare call, `DiscoveryPage.lua:6372` is pcall-wrapped | The display-ID route is well evidenced. Probe the fileID decor and effects route before designing on it. | Medium |
| C9 | **ReloadUI.** Curator's author reports it blocked. The dump lists it as an undocumented global, and the probe's blocked records don't include it. | `R/curator-addon.md:45,353,387` | Check 20 | Unresolved; test it in the client. It decides how a "save now" works. | Medium |
| C10 | **"Feeding frenzy" handoff dropped.** competitor-addons asked forever-fishing to verify "feeding frenzy waters"; forever-fishing never mentions them. | `R/competitor-addons.md:389` | `SCR/competitor-addons/dl-fishinglog116/x/TheFishingLog/FrenzyLocations.lua:1-20` holds maintainer-approved, scheduled water patches | Probably The Fishing Log's own mechanic, not the game's [I]. Don't design around it as a game feature. | Low |
| C11 | **Insaniquarium store and pet cap.** competitor-addons gives 3 fixed + 4 rotating slots and pets 3→4→7; insaniquarium gives 8 slots and pets 3→4→7→11. | `R/competitor-addons.md:325,327` vs `R/insaniquarium-virtual-tank.md:10,16` | Check 25: StrategyWiki leaves out the backdrop slot | Both are LEAD. Prefer insaniquarium's detailed reading. Copying slot counts is not a goal anyway. | Low |
| C12 | **"No collection addon installed"** | `R/competitor-addons.md:50` | Check 17 | False as worded. Curator, the subject of `R/curator-addon.md`, is installed. | Low |
| C13 | **Subclass 7/8:** "Meat" versus "Cooking" | `R/forever-fishing.md:313` vs `R/forever-api.md:12,143` | Check 12 | Forever's name is "Cooking". Classify by ID anyway. | Low |
| C14 | **SOUNDKIT count:** 886 versus 894 | `R/forever-api.md:255` vs `R/wow-assets.md:55` | Check 6 | 894 | Trivial |
| C15 | **Unsupported bases for design decisions** | `R/competitor-addons.md:293` (rarity "grounded in loot odds", resting on OneCast's Classic tables, licence unknown, `:388`); `R/wow-progression-systems.md:7,396` (a "seasonal cap" inferred from a string name only); `R/insaniquarium-virtual-tank.md:310-326` (many conflicting numbers) | — | Treat these as ideas, not facts. | Medium |
| C16 | **Hygiene** | `R/wow-assets.md:595` prints the WTF account folder name, which `R/forever-api.md:30` deliberately withheld. `R/curator-addon.md:4-9` puts a preamble before `## Summary` (rule 7). | — | Consider redacting the folder name. This README does not repeat it. | Low |

## Gaps / follow-ups (ranked)

| Rank | Severity | Gap | Why it matters | Follow-up |
|---|---|---|---|---|
| 1 | Critical | **No client capture of any fishing window.** The whole catch pipeline is supported only by stubs and other addons' code (`REPO/STATE.md:27`; `fixtures/captures/` is empty). | Every catch, currency and rarity mechanic consumes it. | Run the merged checklist below with the probe build, then `make captures`. |
| 2 | High | **Mapping catch species to visuals.** About 30 species against 4 small-fish bodies, no actor tint, and 40 unnamed models. The current slice uses icons. | It sets the look, the art budget and how rarity variants are expressed. | Owner fork (Q3). In the client, probe actor `SetDesaturation`, `SetSpellVisualKit` and `SetGradientMask`, and per-`PlayerModel` `SetLight`/`SetFogColor` tints. Screenshot the 40 unnamed displays (`R/wow-assets.md:571`). Try the pool models 219404-219411 as shoals. |
| 3 | High | **Render budget.** Cost of N actors versus N PlayerModels, clipping inside a ModelScene, actor alpha (`R/forever-api.md:212-213,419`). | It decides tank capacity and frame rate, and whether one scene or one frame per fish. | Benchmark 5, 15 and 30 models with `C_AddOnProfiler.GetAddOnMetric` and `GetFramerate`; test `SetClipsChildren` on a ModelScene. |
| 4 | High | **Catches per hour in Forever,** by skill, zone and lure; no Forever drop rates (`R/forever-fishing.md:421`). | It is the input rate of the whole economy, XP curve and rarity pity. | Log every catch with zone, time and buffs over several sessions, and calibrate from those logs rather than from Classic odds. |
| 5 | High | **Forever-only rare content is unidentified:** the Hut's rare fish, the Chef's Knife targets, the source of Seasonal Fish Steaks, and the Rack, Hut and Luremaster aura IDs (`R/forever-fishing.md:404-413`). | These are the natural top-tier catches. The Rack needs skill 140 and the Hut 300, while the owner's characters are at 1/75. | Capture with the Rack or Hut active (Q13), and keep an unknown-ID logger in every build. |
| 6 | Medium | **Hero coins: which Dalaran,** and do loot reads behave the same inside instances under `C_RestrictedActions`? | The coins are Forever's main fishing-native set collection (`R/wow-progression-systems.md:17,405`). | Check the coins' Wowhead Forever pages and capture a session in Dalaran. |
| 7 | Medium | **Persistence and crash safety:** saves only on reload or logout, `ReloadUI` possibly blocked, 16-digit floats, no size budget (`R/curator-addon.md:349-361`). | A crash loses everything since the last reload or logout (`R/curator-addon.md:350-355`). | Test `ReloadUI` and a secure `/reload` button in the client. Grant first, animate second, and keep saves small and versioned (`REPO/AGENTS.md:34`). |
| 8 | Medium | **Encounter data for dungeon unlocks.** No document fetched the DungeonEncounter DB2. My Aquarium's boss lists are English names from before launch, and the `ENCOUNTER_END` success flag can be secret. | It decides whether WoW-wide unlocks work for Forever's new dungeons. | Fetch DungeonEncounter for `wowf` 71139; key unlocks by encounter ID (`R/competitor-addons.md:303`; `R/curator-addon.md:262`). |
| 9 | Medium | **Calendar timing.** The Forever holiday dates in the Holidays DB2 were not decoded, and whether `C_Calendar` shows the Extravaganza is unknown (`R/wow-progression-systems.md:431`; `R/forever-api.md:418`). | Seasonal fish, events and the weekly derby all depend on it. | Decode `Holidays.csv`; probe `C_Calendar.GetHolidayInfo` in the client. |
| 10 | Medium | **Tank UI in combat and instances:** protected movement calls (`R/forever-api.md:250`) and what pauses on `ADDON_RESTRICTION_STATE_CHANGED`. | Avoids taint errors and Curator's "popup over a game dialog" complaint (`R/curator-addon.md:243-246`). | Probe UI actions in combat and in instances. |
| 11 | Low | **Competitor-only mechanics are unverified,** such as frenzy waters (C10). | Avoids designing on an addon's invention. | Verify from client data or a capture if a design wants them. |
| 12 | Low | **Comms feasibility.** Whether `SendAddonMessage` works over CHANNEL is unresolved, and Trial and Veteran accounts are blocked (`R/curator-addon.md:326-331`; `R/forever-api.md:287`). | Only matters if the owner wants social features (Q7). | Test-send to guild and whisper before designing anything social. |
| 13 | Low | **Locales.** Which client locales Forever ships was not researched. | Name matching breaks outside English; the ID-based classifier does not. | Keep everything keyed by ID; confirm the locales. |
| 14 | Low | **Assets that are only Listed** (atlases, textures, loading screens, the Music channel) (`R/wow-assets.md:566-574`). | Picking art before the probe risks blank frames. | Run wow-assets §11 items 2-4. |

**Merged client-capture checklist** (from `R/forever-api.md:412-419`, `R/forever-fishing.md:404-413` and `R/wow-assets.md:566-574`):
1. On a fishing window, count LOOT_READY, LOOT_OPENED and LOOT_CLOSED. Read `IsFishingLoot()` at LOOT_READY, and record the return order of `GetLootSlotInfo`. Do this with auto-loot on and with it off.
2. Record the `UNIT_SPELLCAST_SENT` spellID while fishing (the 7620 or the 1240948 chain), and whether the player's own channel spellID is secret.
3. Compare `GetLootSourceInfo` between a pool and open water. Include one junk catch, one container and one catch with full bags.
4. Fish below the zone's skill to see whether get-aways fire `LE_GAME_ERR_FISH_ESCAPED`, and whether any Poor junk appears.
5. Read Fishing skill through `GetProfessions`/`GetProfessionInfo`, `C_SkillInfo.GetSkillLineInfoByID(356)` and line 2943, and compare.
6. Record the Rack, Hut and Luremaster aura IDs and the item IDs they yield, and what the Chef's Knife accepts. This needs skill 140/300.
7. Check whether `C_Calendar.GetHolidayInfo` shows the Extravaganza.
8. Rendering: ModelScene clipping, actor alpha, and the cost of N actors. Probe display IDs (`R/wow-assets.md:570-571`), fileID models (`:572`), atlases and textures (`:573`), and sounds, including the Music channel (`:574`).
9. Call `ReloadUI` from addon code, and test a secure `/reload` button.
10. Measure catches per hour at the owner's current skill, as a baseline.

## Questions only the owner (Corey) can answer

1. **Can an owned fish ever die or be lost?** The VT says never (`R/insaniquarium-virtual-tank.md:8`); both rivals use permanent death (`R/competitor-addons.md:267`). The documents suggest no death by default, with an optional hardcore tank (`:301`).
2. **What is the scope of a tank?** One account-wide tank (as in My Aquarium), per-character tanks (Vibe), or an account-wide collection that feeds per-character tanks (`R/competitor-addons.md:386`; `R/wow-progression-systems.md:390`)?
3. **What should the fish look like?**
   - 3D creature models: few fish bodies, many non-fish sea creatures, cost unmeasured.
   - 2D item icons: what the current slice does, and which competitor-addons says reads as an inventory grid (`R/competitor-addons.md:192`).
   - A hybrid of the two.
   - Are crabs, turtles, murlocs or naga acceptable as residents or visitors?
4. **Which catches can live in the tank?** Only fish, or also trophies, junk, containers, coins and quest fish as decor or collectibles?
5. **How does care work?** Should there be a daily feeding quota (the VT uses 3 a day), and is food free or paid in WoW items such as cooked fish or bait? What should the currency buy: fish, decor, upgrades, a rotating shop (`R/insaniquarium-virtual-tank.md:455-458`)?
6. **What happens while you're away?** No credit, a capped catch-up at login, or an idle mode only while AFK (`R/insaniquarium-virtual-tank.md:456`)? And how long is the daily session you have in mind?
7. **Solo only, or social?** Guild or party sharing and leaderboards are possible, but addon messages are throttled and Trial and Veteran accounts cannot send them.
8. **Is randomness with pity acceptable while loot-box and gambling patterns are ruled out?** These are the patterns curator-addon flags in Curator (`R/curator-addon.md:39-42,423-424`).
9. **How far from My Aquarium?** It is a near-identical concept under ARR. Should we avoid pearls, a bucket and dungeon ornaments entirely (`R/competitor-addons.md:315,387`)?
10. **Which non-fishing WoW activities feed progression,** and how much they weigh against fishing: dungeons, quests, inns, reputation, holidays.
11. **Breeding:** none, one-parent heirs (as in the VT), or two-parent genetics (`R/insaniquarium-virtual-tank.md:459`)?
12. **Seasonal content:** should every seasonal fish or decor return yearly and never carry power (`R/wow-progression-systems.md:406`)?
13. **What can you test in game?** Your characters read Fishing 1/75. Can you run the capture session (auto-loot on and off, a pool, Dalaran), and later the Rack (skill 140) and Hut (300) captures? Or should Forever-only rare catches be designed as "learned from your logs"?

## Sources

1. Research documents under review: `/home/corey/projects/azeroth-aquarium/docs/research/{forever-api,forever-fishing,competitor-addons,curator-addon,insaniquarium-virtual-tank,wow-progression-systems,wow-assets}.md`.
2. Repo state: `/home/corey/projects/azeroth-aquarium/STATE.md`, `AGENTS.md`, `docs/design/brief.md`, `docs/handoffs/2026-12-01-kickoff.md`, `AzerothAquarium/UI/TankWindow.lua`, and `git log` (commits `b09a29f`, `b769ae8`, `472839d`).
3. ForeverAPI @ d7ba56e (https://github.com/zmarotrix/ForeverAPI): `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/docs/api.json` (probe of build 1.60.1.70862) and `docs/checks.md`.
4. ForeverAPI in-game dump: `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/dumps/1.60.1.70862/20261108-200900.json.gz` (`globals`, `tables`).
5. Blizzard Forever UI source, build 71139 (Gethe/wow-ui-source, branch `forever`, https://github.com/Gethe/wow-ui-source/tree/forever): `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/` (files cited inline).
6. Installed Forever addons (client 1.60.1.71139), read only: `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/`: Farscribe `Loot.lua`; Curator `Quests.lua`, `Collection.lua`, `UI/Save.lua`, `UI/Options.lua`, `UI/Card.lua`, `UI/DiscoveryPage.lua`, `Data/Darkshore.lua`, `Data/Dalaran.lua`; WhatsTraining `Crafting/Recipes/Camelot/Fishing.lua`; RoadToSixty `GearCard.lua`.
7. Forever client DB2 exports, build 1.60.1.71139 (wago.tools): ItemSparse `/home/corey/.cache/azeroth-aquarium-scratch/forever-fishing/wago/itemsparse_csv/ItemSparse.1.60.1.71139.csv` and Item `.../item_csv/Item.1.60.1.71139.csv` (https://wago.tools/db2/ItemSparse/csv?build=1.60.1.71139); SpellName and ItemSubClass `/home/corey/.cache/azeroth-aquarium-scratch/forever-api/dl-wago/{SpellName,ItemSubClass}_71139.csv`; SoundKit and Map `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/{SoundKit,Map}_71139.csv` (https://wago.tools/db2/Map/csv?build=1.60.1.71139).
8. Blizzard forums, "WoW: Forever Hotfixes" (https://us.forums.blizzard.com/en/wow/t/2403040), local copy `/home/corey/.cache/azeroth-aquarium-scratch/forever-fishing/blizz/hotfix_us.txt:747-754,1072-1081,1448-1457`.
9. Competitor code, read only: My Aquarium `/home/corey/.cache/azeroth-aquarium-scratch/competitor-addons/dl-myaquarium8/x/AnglersAquarium/Core.lua`; SuperRod `.../dl-superrod140/x/SuperRod/Tracker.lua`; The Fishing Log `.../dl-fishinglog116/x/TheFishingLog/FrenzyLocations.lua`; Vibe `/home/corey/.cache/azeroth-aquarium-scratch/refs/VibeAquarium/Core/VibeFishin.lua` (no licence: ideas only).
10. Insaniquarium sources: PopCap readme v1.1 (Wayback, http://web.archive.org/web/20110722115404/http://www.popcap.com:80/games/insaniquarium/pc/readme), local `/home/corey/.cache/azeroth-aquarium-scratch/insaniquarium-virtual-tank/popcap/popcap_readme_2011.txt`; fandom wikitext `.../wiki/pages/{The_Fish_Emporium,Bubbulator}.wiki`; StrategyWiki `.../strategywiki/Insaniquarium_Deluxe_Virtual_Tank.wiki` (https://strategywiki.org/wiki/Insaniquarium!_Deluxe/Virtual_Tank).
11. warcraft.wiki.gg, "Legacy System" (https://warcraft.wiki.gg/wiki/Legacy_System), raw copy `/home/corey/.cache/azeroth-aquarium-scratch/wow-progression-systems/wiki/Legacy_System.raw.txt:36-51` (LEAD).
12. Pre-research API presence check: `/home/corey/.cache/azeroth-aquarium-scratch/api_feasibility_raw.txt:103-105,241-242`.
13. My query scripts (read-only, run with `python3 -I`): `/home/corey/.cache/azeroth-aquarium-scratch/critic/{q_api,q_traces_dump,q_blocked,q_itemsparse,q_items2,q_widgets,q_actor,q_map}.py`.
