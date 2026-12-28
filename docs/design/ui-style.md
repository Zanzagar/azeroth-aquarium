# UI style guide: Blizzlike everywhere

Date: 2026-12-01, amended 2026-12-07 (round 3: docs/design/owner-forks.md#decided-ui-style-amendments-2026-12-07) · Status: binding design rule, under docs/design/brief.md#decided-blizzlike-ui-2026-12-01

The owner: "ALL design elements should look blizzlike and fit in with the aesthetics of the game" (`docs/design/brief.md:90-99`). This guide makes that rule checkable. Every **MUST** binds every frame we ship, and a review that finds a breach blocks the slice. Mechanics stay in `docs/design/gdd.md`. This guide rules only on look, sound, motion, layout and frame behaviour.

**Path keys** (defined once).
- `UI/` is Blizzard's Forever UI source: Gethe/wow-ui-source branch `forever` @ d9c22e3 "1.60.1 (71139)", at `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/`. Short forms:
  - `SUPT.xml` / `SUPT.lua` = `UI/Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.{xml,lua}`. The XML loads via `UI/Blizzard_SharedXML/Blizzard_SharedXML.toc:193`.
  - `SKC` = `UI/Blizzard_SharedXML/Mainline/SoundKitConstants.lua`.
  - `LEG/` = `UI/Blizzard_LegacySystem/`.
  - `STABLE` = `UI/Blizzard_StableUI/Camelot/Blizzard_StableUI.xml`. It is non-LOD and allowed for `standard, camelot` (`UI/Blizzard_StableUI/Blizzard_StableUI.toc:2,6`).
  - `CTF` = `UI/Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.xml`.
  - `FRIENDS` = `UI/Blizzard_FriendsFrame/Camelot/FriendsFrame.xml` (`Blizzard_FriendsFrame.toc:19`).
- The exemplars are read for ideas only; no code, text or media is copied.
  - `FMG/` = `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/FlightMinigames/`. Peg'gul is `FMG/Games/PegCraft/`. No licence file.
  - `CUR/` = `.../AddOns/Curator/`. All Rights Reserved.
- `AA/` = `/home/corey/projects/azeroth-aquarium/AzerothAquarium/`.
- Project docs: `BUI` = `docs/research/blizzlike-ui.md`, `WA` = `docs/research/wow-assets.md`, `GDD` = `docs/design/gdd.md`, `brief` = `docs/design/brief.md`.
- `DB2` = wago.tools CSV exports for build 1.60.1.71139, with local copies in `~/.cache/azeroth-aquarium-scratch/wow-assets/dl/`. `MAN` = its ManifestInterfaceData table (texture path to fileID). This guide's atlas check: `~/.cache/azeroth-aquarium-scratch/ui-style/atlas_check_ui_style.tsv`.

**Tags.**
- **VERIFIED**: read at the cited line.
  - A template "loads" only when its file comes in through a TOC line that resolves for game type `camelot`.
  - An atlas exists only when DB2 has its element row and a member row; the size given is the smallest member.
  - A sound kit exists only when DB2 has its SoundKit row.
- **LEAD**: an author's claim that was not checked.
- **INFERRED**: my reasoning. That covers every judgement that something "looks Blizzlike", and anything inside a LoadOnDemand (LOD) addon at run time.
- Nothing here was watched rendering, so no row is client-verified. §9 lists the probes.

**Load rule.**
- Forever's game type is `camelot`.
  - A TOC line tagged `mainline` loads unless it also excludes camelot.
  - A line tagged only `standard` does not load (BUI:23-26).
- LOD addons are out of reach unless loaded, and we never load a Blizzard UI just for a template (BUI:316). The LOD ones that matter here:
  - Legacy: `LEG/Blizzard_LegacySystem.toc:2`.
  - Collections: `UI/Blizzard_Collections/Blizzard_Collections.toc:3`.
  - PlayerSpells: `UI/Blizzard_PlayerSpells/Blizzard_PlayerSpells.toc:2`.
  - PlayerChoice, AchievementUI: their TOC line 2.
- **VERIFIED**

**What this guide amends** (look only). Where an older GDD default disagrees, the owner's later words win.
1. **Pity.** The GDD wants:
   - every pity counter on screen (gdd.md:262);
   - a Tide's Favor meter on the tank (gdd.md:697);
   - a Legend-trail pity bar in the Codex (gdd.md:700).

   Lean-up 3 says pity shows in tooltips only (brief.md:124-125). Rule: pity lives in tooltips (§2 row 13). VERIFIED (both texts).
2. **Feats.** Lean-up 1 folds the GDD's Tidemarks into Feats (brief.md:121), which `feats.md` owns (GDD §6.6). Rule: the Feats tab carries them (§3). VERIFIED (both texts).
3. **Options.** The GDD names a canvas page (gdd.md:693). Rule: the vertical layout, which Blizzard calls "the technique used to display most of the WoW game settings" (`UI/Blizzard_Settings_Shared/Blizzard_ImplementationReadme.lua:46-48`). A canvas is allowed only for a control the list cannot hold. VERIFIED (source); the choice is INFERRED.
4. **Chamber frames.** Two sources put a theme frame on the window:
   - the GDD's chamber "Frame" layer: WoodenNeutral, then DiamondMetal, then Marine, then the gold dialog border (gdd.md:511);
   - WA's WoodenNeutral main window (wow-assets.md:481).

   Both become a trim around the water well. The window's own chrome is always the template's metal layout (§4). INFERRED.
5. **Compartment pulse.** The GDD pulses the compartment button at login (gdd.md:631). Rule: no pulse. Our minimap button may show a static count badge, plus a tooltip line (§5). INFERRED from the lean rule (brief.md:108-110).
6. **Keeper's Path.** `docs/design/keepers-path.md`, named in brief.md:88, holds its mechanics. §3's Keeper's Path anatomy follows brief.md:78-88 and brief.md:116-128, plus GDD §6.6, `keepers-path.md` §5.4 and `feats.md` §8. It is INFERRED and adds no mechanics.
7. **Level-up.** A short banner that a click dismisses, never a full-screen sequence: brief.md:110 bans long unskippable reveals. INFERRED.
8. **Research errata.**
   - BUI:173 says talent text is yellow for "normal/maxed".
   - In Forever's override, yellow means Maxed only. A Normal node, one that has points but is not full, falls into the `~= Maxed` branch and is green (`UI/Blizzard_SharedTalentUI/Camelot/Blizzard_SharedTalentOverrides.lua:1-16`). §6 follows the source.
   - VERIFIED

## 1. Principles

**Rule 1. Blizzard templates first (MUST).** Inherit a template only when all three tests pass:
- its file loads for camelot (cite the TOC line);
- it is not inside an LOD addon;
- its mixin neither reads game data nor routes through the UI-panel manager.

Templates that fail the third test:
- **Window close buttons.** `PortraitFrameTemplate` and `ButtonFrameTemplate` ship a `CloseButton` inheriting `UIPanelCloseButton` (`SUPT.xml:148-157,658-662,707`).
  - Its click calls `HideUIPanel` (`SUPT.lua:152-164`), which refuses addon calls in combat (`UI/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:853-861,905-921`).
  - So: re-script `.CloseButton`, or use `PortraitFrameTemplateNoCloseButton` (`SUPT.xml:656`) plus `UIPanelCloseButtonNoScripts` (`SUPT.xml:134-140`).
- **Talent buttons.** `TalentButtonArtTemplate` inherits `TalentDisplayTemplate`, which reads talent-tree data (`UI/Blizzard_SharedTalentUI/Blizzard_TalentButtonArt.xml:4`; `UI/Blizzard_SharedTalentUI/Blizzard_TalentDisplay.lua:143-160`).
- **Currency displays.** `CurrencyDisplayTemplate` formats real currency IDs (`UI/Blizzard_UIPanelTemplates/Shared/UIPanelTemplatesShared.lua:214-250`).
- **Merchant slots.** `MerchantItemTemplate` calls merchant handlers (`UI/Blizzard_UIPanels_Game/Mainline/MerchantFrame.xml:46-65`).
- **The loot window's panel.** `ScrollingFlatPanelTemplate` hides through `HideUIPanel` (`UI/Blizzard_UIPanels_Game/Mainline/ScrollingFlatPanel.lua:57-58`).
- **Model controls.** `ModelSceneControlFrameTemplate` drives a `ModelSceneMixin` camera (`UI/Blizzard_SharedXML/ModelSceneControlFrame.lua:99,249-257`; `UI/Blizzard_SharedXML/ModelSceneMixin.lua:295,391`).

VERIFIED

**Rule 2. Blizzard atlases and fileIDs second (MUST).**
- When a template is out of reach, rebuild it from the atlases and files its own XML names, at its sizes, with its font objects.
- Prefer art that Forever's own Camelot code calls: the Legacy system, the stable, the talent frame and the "c60" atlases.
- Every atlas needs DB2 element and member rows; 253 "c60" names lack a member row and are banned (BUI:318).
- Every texture path needs a MAN row. Use DB2 casing.

VERIFIED

**Rule 3. Our own art only where the client has nothing (MUST).**
- Today exactly one layer qualifies: the water tint (§4).
- Own art takes its colours from the palette below, never from hand-typed RGB; quality colours are read at run time.

The palette is VERIFIED; the scope is INFERRED.

**Rule 4. Font objects only (MUST).** Use `GameFontNormal` and its relatives, never a font file. Each font family picks a different file per alphabet (`UI/Blizzard_Fonts_Shared/Shared/Fonts.xml:275-290`). VERIFIED

**Rule 5. The client's sounds only (MUST).**
- Use `SOUNDKIT` names from `SKC`, or numeric kits that have a DB2 SoundKit row.
- Put every sound behind one mute option, and pair every sound with a visual.
- Absent in Forever: kit 12891 and `SOUNDKIT.LEVELUP` (BUI:241).

VERIFIED

**Rule 6. Behave like a Blizzard panel, without the panel manager (MUST).**
- Plain `Show` and `Hide`. Escape works through `UISpecialFrames`: append to the table, never replace it (`UIParentPanelManager.lua:21-27`). The one exception is the pinned second-screen tank (row 37): Escape leaves it open, and only its own button closes it (`owner-forks.md#decided-ui-style-amendments-2026-12-07`).
- Drag by the title band, clamp to the screen, save the position on drop, and play open and close sounds.
- Never call `ShowUIPanel`, `HideUIPanel` or `RegisterUIPanel` (see Rule 1's references).

VERIFIED

**Rule 7. Probe, then fall back to older Blizzard art, never to custom art (MUST).** Check `C_XMLUtil.GetTemplateInfo` and `C_Texture.GetAtlasInfo` once per name and cache the answer, as both exemplars do (`FMG/UI/Media.lua:66-76`; `CUR/UI/Skin.lua:22-47`). VERIFIED

**Rule 8. One meaning per channel, and never colour alone** (§6).

**Rule 9. Lean feedback** (§5), INFERRED from brief.md:102-112: commit first, animate second; spectacle grows with rarity; everything can be skipped; nothing covers a game dialog.

**Palette.** Global colour objects from DB2 GlobalColor (BUI:163-173). VERIFIED

| Global colour | Value | Our use |
|---|---|---|
| `NORMAL_FONT_COLOR` | #FFD200 | titles, labels, gold numbers, names of collected things |
| `HIGHLIGHT_FONT_COLOR` | #FFFFFF | values, body text |
| `DISABLED_FONT_COLOR` | #808080 | locked, disabled, hints |
| `GREEN_FONT_COLOR` | #19FF19 | can do; a talent that can take more points |
| `RED_FONT_COLOR` | #FF2020 | error, cannot afford |
| `YELLOW_FONT_COLOR` | #FFFF00 | a maxed talent |
| `ACCOUNT_WIDE_FONT_COLOR` | #00CCFF | "account-wide" tags (the tank is account-wide) |
| `PARCHMENT_MATERIAL_TEXT_COLOR` | #2E1F0F | text on parchment |
| Item quality | `ColorManager.GetColorDataForItemQuality(q)` | Our tiers map onto `Enum.ItemQuality`, so the player's colour overrides apply (`UI/Blizzard_Colors/Mainline/ColorManager.lua:19-26,52-60`; tiers drawn in quality colours: gdd.md:257) |

## 2. Component table

**How to read the table.**
- **Inherit** means use the template. **Rebuild** means our own frame wearing the named art and fonts.
- `SUPT.xml` templates load via `Blizzard_SharedXML.toc:193` unless the row says otherwise.
- Kits are cited as `SKC:line`.
- Atlases use DB2 casing and DB2 sizes.

| # | Element | Inherit or rebuild | Art (atlas or MAN fileID, size) | Font | Sound | Evidence | Tag |
|---|---|---|---|---|---|---|---|
| 1 | Main window | Inherit `PortraitFrameTemplate` (`SUPT.xml:658`; base `:566-622` gives the 62 px masked portrait and the centred title). Use `ButtonFrameTemplate` (`:711-719`, Inset at (4,-60)/(-6,26)) when a bottom bar is needed. Re-script `.CloseButton` (Rule 1). | The template's metal layout. Forever's offsets: `UI/Blizzard_SharedXML/Camelot/NineSliceLayoutOverrides.lua:1-53`. Close button 28×28: `UI/Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua:1-5` | `GameFontNormal` title | open 839, close 840 (`SKC:36-37`) | Legacy window `LEG/Blizzard_LegacySystem.xml:4-5`; its sounds `LEG/Blizzard_LegacySystem.lua:23,54` | VERIFIED |
| 2 | Flat panel (trip summary, docked panels) | Inherit `DefaultPanelFlatTemplate` (`SUPT.xml:549-558`) with `UIPanelCloseButtonNoScripts` (`:134-140`) | template | `GameFontNormal` | 850 / 851 (`SKC:42-43`) | Forever's friends window plays 850/851 (`UI/Blizzard_FriendsFrame/Camelot/FriendsFrame.lua:2450,2456`) | VERIFIED |
| 3 | Confirmation (release, respec, reset) | Inherit Blizzard's popup: `StaticPopupDialogs` plus `StaticPopup_Show` (`UI/Blizzard_StaticPopup/StaticPopup.lua:21,309`; `Blizzard_StaticPopup.toc:4`) | template | template | template | owner-forks.md:149-151 (release needs a confirmation) | VERIFIED; taint: probe 7 |
| 4 | Close, collapse, compact | Inherit `UIPanelCloseButtonNoScripts`; `MaximizeMinimizeButtonFrameTemplate` for compact mode (`SUPT.xml:1070`; callbacks `SUPT.lua:703-741`) | `RedButton-Exit`, `RedButton-MiniCondense`, `RedButton-Highlight` (18×19) | — | 856 on min/max (the template plays it) | `SUPT.xml:134-141,1070-1080` | VERIFIED |
| 5 | Side tabs | Inherit `LargeSideTabButtonTemplate` (`SUPT.xml:1008`) with `fillToInterior` set | `common-sidetab` and `-selected` (45×60); Forever moves the icon (`UI/Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua:11-14`) | tooltip | 841 (`SKC:38`) | Legacy tabs `LEG/Blizzard_LegacySystemTemplates.xml:4-11`; their sound `LEG/Blizzard_LegacyTree.lua:273` | VERIFIED |
| 6 | Bottom tabs | Inherit `PanelTabButtonTemplate` (`SUPT.xml:932`); drive it with `PanelTemplates_SetNumTabs` / `_SetTab` / `_DisableTab` (`SUPT.lua:542,441,574`) | `uiframe-tab-left` (35×36), `uiframe-activetab-left` (35×42) | `GameFontNormalSmall`; `GameFontHighlightSmall` for hover and disabled (`SUPT.xml:1001-1003`) | 841 | Forever's friends tabs inherit it (`FRIENDS:384`) and play 841 (`UI/Blizzard_FriendsFrame/Camelot/FriendsFrame.lua:395`) | VERIFIED |
| 7 | Tabs over a page | Inherit `TabSystemTemplate` (`UI/Blizzard_SharedXML/Shared/TabSystem/TabSystemTemplates.xml:144`); `SetTabEnabled(id, on, reason)` (`TabSystemTemplates.lua:337`) | `spellbook-Tab-Frame-C60` (43×38) | template | 841 | Forever's talent frame (`CTF:345`) | VERIFIED |
| 8 | Buttons | Inherit `UIPanelButtonTemplate` (`SUPT.xml:315`; 22 px; gold, white, grey: `UI/Blizzard_SharedXML/SecureUIPanelTemplates.xml:82-84`). At most one big call to action per window: `MainMenuFrameButtonTemplate` (`UI/Blizzard_SharedXML/Mainline/Frame/MainMenuFrameTemplates.xml:11`) | template three-slice | template | 852 (`SKC:44`) | FMG probes the big button first (`FMG/UI/Widgets.lua:117-133`) | VERIFIED |
| 9 | Scroll lists | Inherit `WowScrollBoxList` and `MinimalScrollBar`, with `ScrollUtil.InitScrollBoxListWithScrollBar` and a linear or grid view (BUI:131) | Rows: `PetList-ButtonBackground` / `-ButtonSelect` / `-ButtonHighlight` (209×46), or Forever's friends row (298×34, `FRIENDS:260-290`) | `FriendsFont_Normal` / `FriendsFont_Small` (`UI/Blizzard_Fonts_Shared/Shared/Fonts.xml:1807,1754`) | 1115 on select (`SKC:68`; `UI/Blizzard_FriendsFrame/Camelot/FriendsFrame.lua:1210`) | as cited | VERIFIED |
| 10 | Grid slots (Codex, Finds, trophies, decor) | Rebuild `CollectionsSpellButtonTemplate` (LOD: `UI/Blizzard_Collections/Shared/Blizzard_CollectionTemplates.xml:64-191`): 50×50 slot, 42 px icon | Collected: `collections-itemborder-collected` (56×56). Missing: `-uncollected` (100×100) plus `-uncollected-innerglow`, icon desaturated at alpha .18. New: `collections-newglow` | Collected name in gold `GameFontNormal`; missing name in (0.33, 0.27, 0.20); "NEW" in `GameFontHighlight` | — | toy-box states `UI/Blizzard_Collections/Mainline/Blizzard_ToyBox.lua:364-394` | VERIFIED |
| 11 | Paging | Inherit `PagingControlsHorizontalTemplate` (`UI/Blizzard_PagedContent/Blizzard_PagingControls.xml:54`; `Blizzard_PagedContent.toc:6`) | spellbook page arrows (`:4-18`) | page text `GameFontHighlight` (`:20`) | 836 (`SKC:34`) | sound keys `Blizzard_PagingControls.xml:35-46`; toy box `UI/Blizzard_Collections/Mainline/Blizzard_ToyBox.lua:31` | VERIFIED |
| 12 | Search, filter, menus | Inherit `SearchBoxTemplate` (`UI/Blizzard_SharedXML/Shared/InputBox/InputBoxTemplates.xml:209`) and `WowStyle1FilterDropdownTemplate` (`UI/Blizzard_Menu/Mainline/MenuTemplates.xml:66`). Right-click menus: `MenuUtil.CreateContextMenu` (`UI/Blizzard_Menu/MenuUtil.lua:151`) | template | template | template | toy-box header `UI/Blizzard_Collections/Mainline/Blizzard_ToyBox.xml:29-46` | VERIFIED |
| 13 | Tooltips, including pity | Lines: `GameTooltip_SetTitle`, `AddNormalLine`, `AddHighlightLine`, `AddInstructionLine`, `AddErrorLine`, `AddDisabledLine`, `AddColoredLine` (`UI/Blizzard_SharedXML/SharedTooltipTemplates.lua:128-166`). A pity meter is `GameTooltip_ShowProgressBar` (`UI/Blizzard_GameTooltip/Mainline/GameTooltip.lua:553-569`) on our own `GameTooltipTemplate` instance (`GameTooltip.xml:4`) | template | Blizzard's helper defaults: title white (`:128-131`), or the quality colour for a fish; normal lines gold (`:142-144`); highlight lines white; instructions green; errors red; disabled grey (`:150-164`) | — | lean-up 3 (brief.md:124-125) | VERIFIED; the own instance is INFERRED (probe 6) |
| 14 | Keeper XP and level bar in a window | Inherit `ColoredProgressBarTemplate` (`UI/Blizzard_SharedXML/Camelot/ProgressBars/ColoredProgressBar.xml:3-48`; `Blizzard_SharedXML.toc:204-205`) in Green, text "Keeper 12 · 340 / 900" | `common-stat-bar-BG`, `-green`, `-Mask` (Forever-only) | `GameFontHighlight` (template) | — | Forever's own pet XP bar is this template, in Green, with "XP cur/next" (`UI/Blizzard_UIPanels_Game/Camelot/PaperDollFrame.xml:10-15`; `UI/Blizzard_UIPanels_Game/Camelot/PaperDollFrame.lua:3697-3718`) | VERIFIED |
| 15 | Keeper level-track bar (Path tab) | Rebuild `LegacyProgressBarTemplate` (LOD: `LEG/Blizzard_LegacySystemTemplates.xml:88-100`) | `Legacy-Progressbar-BG` and `-Fill` (117×12), `-Frame` (131×26) | `NumberFontNormal` | — | Legacy track `LEG/Blizzard_LegacyRewardTrack.xml:105-118` | VERIFIED |
| 16 | Growth, rested and Comfort bars | Inherit `ColoredProgressBarTemplate`. Green = progress (XP, fry growth). Blue = rested hours. White = a budget (Comfort, capacity). Red = over budget | `common-stat-bar-{green,blue,white}`; red via the template | `GameFontHighlight` | — | colour types `ColoredProgressBar.lua:38-47`; Forever's reputation bars inherit it (`UI/Blizzard_UIPanels_Game/Camelot/ReputationFrame.xml:56`) | VERIFIED; colour map INFERRED |
| 17 | Currency (Glimmer) | Rebuild: one 16×16 icon plus a right-aligned count in the bag's coin box. Not a money frame (those mean real coin) and not `CurrencyDisplayTemplate` (Rule 1) | `common-coinbox-left`, `-right`, `_common-coinbox-center` (16×34). Icon: MAN 132877 `INV_Enchant_ShardGlimmeringSmall` (the owner's pick: `owner-forks.md#decided-glimmer-icon-2026-12-07`), also a real reagent's icon | count in `GameFontHighlight`, as Blizzard's currency layout sets it (`UI/Blizzard_UIPanelTemplates/Mainline/UIPanelTemplates.xml:1441-1452`) | 120 once per claim, never per mote (`SKC:3`) | bag coin box `UI/Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:171-210` | VERIFIED |
| 18 | Catch toast | Rebuild the loot toast (LootWon: `UI/Blizzard_FrameXML/Mainline/AlertFrameSystems.xml:953`). New species: `LootToast-LessAwesome` (276×80). Rare and Epic: `LootToast-MoreAwesome` (276×96). Legend: `LegendaryToast-background` (302×119) | Border `loottoast-itemborder-{gold,green,blue,purple,orange}` (58×58); `loottoast-glow`, `loottoast-sheen` | label `GameFontNormal`; name `GameFontNormalMed3` in the quality colour (BUI:155) | new species 51402 (`SKC:209`); Rare and Epic 31578 (`:120`); Legend 63971 (`:235`) | variants `AlertFrameSystems.lua:455-456` (BUI:196); FMG maps rarity to border (`FMG/Games/PegCraft/Trinkets.lua:278-285`) | VERIFIED; the tier map is INFERRED |
| 19 | Feat toast | Rebuild the achievement alert, 300×101 (`AlertFrameSystems.xml:173-200`) | `UI-Achievement-Alert-Background` (310×101), `UI-Achievement-IconFrame` (74×74), `UI-Achievement-Shield-1` (63×56), `UI-Achievement-Alert-Glow-glow` / `-shine` | "unlocked" in `GameFontBlackTiny` (`:195-200`) | 878 (`SKC:63`); 12891 is absent | timing for rows 18-20 is in §5 | VERIFIED |
| 20 | Level-up banner | Rebuild the event-toast level-up art (`UI/Blizzard_FrameXML/EventToastManager.xml:572-720`): anchored TOP (0,-190), strata HIGH, 418 wide (`:536-543`) | `LevelUp-Shadow-Upper` (alpha .6), `LevelUp-Bar-Gold` twice, `LevelUp-Glow-Gold`, `LevelUp-Dot-Gold` | subtitle `SystemFont_Shadow_Large`, title `GameFont_Gigantic` (`:434-447`) | kit 888 (DB2 row; no SOUNDKIT name: BUI:231) | `LevelUpDisplay` no longer exists (BUI:47) | VERIFIED; the rebuild is INFERRED |
| 21 | Reward choice (pick 1 of 3) | Inherit `LargeItemButtonTemplate` three times (147×41; `UI/Blizzard_ItemButton/Mainline/ItemButtonTemplate.xml:165-225`; `Blizzard_ItemButton.toc:8`) under a "choose one" line. The quest-bound templates and the LOD `PlayerChoice*` ones are out | Selected: `Interface\QuestFrame\UI-QuestItemHighlight` (MAN 136795, ADD blend). Quality via the button's `IconBorder` (`auctionhouse-itemicon-border-*`) | name `GameFontHighlight` (template); header `GameFontNormal` on dark ground, `QuestFont` on parchment | 1115 on select; 878 on claim | Blizzard's quest reward choice `UI/Blizzard_UIPanels_Game/Mainline/QuestInfo.xml:436,579-586`; `UI/Blizzard_UIPanels_Game/Mainline/QuestInfo.lua:15-16,756-767` | VERIFIED; the use is INFERRED |
| 22 | Talent tree | Rebuild: the nodes are data-bound and the frame is LOD (Rule 1) | Page: `Talents-Background-c60`, `Talents-inner-frame-c60`; columns split by `Talents-divider-vertical-c60` under `Talents-divider-left-c60` / `-right-c60`. Header: `Talents-Main-Ring-c60` plus `Talents-Main-Ring-Box-c60`. Unspent: `Talents-Square-Box-c60`. Nodes: `talents-node-square-{yellow,green,gray,locked,red}` (80×80 art on a 40×40 button), `-greenglow`, `-shadow`. Edges: `talents-arrow-head-gray` | unspent `Game32Font_Shadow2`; header `GameFontNormal`; rank `SystemFont16_Shadow_ThickOutline` | spend 207765, refund 207762, apply 207763 (`SKC:590-592`) | `CTF:4-30,39-80,177,314-337`; art set `UI/Blizzard_SharedTalentUI/Blizzard_TalentButtonArt.lua:6-34`; Legacy tree sounds `LEG/Blizzard_LegacyTree.xml:100-102` | VERIFIED |
| 23 | Codex and journal pages | Inherit `CollectionsBackgroundTemplate` (`UI/Blizzard_SharedXML/Mainline/SharedCollectionTemplates.xml:56`; toc `:196`). Stars: inherit `TalentFrameStarGridTemplate` (`UI/Blizzard_SharedTalentUI/Blizzard_SharedTalentFrameTemplates.xml:231`), call `:SetStars(filled, total)` (`.lua:277-298`) and leave its stride at 1 for a row of three: the grid is not horizontal, so its stride is how many stars stand in one column (`UI/Blizzard_SharedXML/LayoutFrame.lua:553-559`) | `collections-background-*` tiles. Page header card `Profession-overview-card-generic-Fishing` (225×275). Stars `auctionhouse-icon-favorite` and `-off` (40×36, drawn at 20×18). Lore on `QuestBG-Parchment` (299×407) | heads `GameFontNormalLarge`; Fancy fonts only in Latin locales; lore in `QuestFont`, parchment colour | open 839, close 840, tab 43938 (`SKC:153`), page 836 | Collections sounds `UI/Blizzard_Collections/Shared/Blizzard_Collections.lua:5,164,173`; the card `UI/Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBookTemplates.xml:262` | VERIFIED |
| 24 | Trophy wall | Rows 23 and 10: a mounted trophy uses the collected frame, an empty spot the uncollected one; a "rolled" text badge, never a colour | as rows 10 and 23 | weight in `GameFontHighlightSmall` | 836 page | gdd.md:479 | INFERRED |
| 25 | Decor editor | Rebuild: the tank scene, a decor grid (row 10) and the Comfort bar (row 16). For rotate and zoom, inherit `ModelSceneControlFrameTemplate` only over a `ModelSceneMixinTemplate` scene (`UI/Blizzard_SharedXML/ModelSceneMixin.xml:9`; toc `:157`); otherwise build our own buttons on its art | `common-button-square-gray-up` / `-down` (`UI/Blizzard_SharedXML/ModelSceneControlFrame.xml:24-31`) | labels `GameFontNormalSmall` | place 856, remove 857 (`SKC:48-49`) | Forever's stable puts the control frame on its pet scene (`STABLE:154-158`) | VERIFIED; the editor is INFERRED |
| 26 | Social panels | Inherit `ButtonFrameTemplate`, as Forever's friends window does (385×424: `FRIENDS:390-391`). Board headers: inherit `ColumnDisplayTemplate` (`SUPT.xml:1160`; `:LayoutColumns`, `SUPT.lua:863`) | Rows as row 9. Presence icons `Interface\FriendsFrame\StatusIcon-Online` / `-Away` / `-Offline` (MAN 374226 / 374223 / 374225) | `FriendsFont_Normal` / `FriendsFont_Small` | 850 / 851; tab 841 | bottom buttons `FRIENDS:123,682-691` | VERIFIED |
| 27 | Settings | Vertical layout: `Settings.RegisterVerticalLayoutCategory` (`UI/Blizzard_Settings_Shared/Blizzard_Settings.lua:154`), `RegisterAddOnSetting` (`:174`), `CreateCheckbox` / `CreateSlider` / `CreateDropdown` (`:388,404,410`), `RegisterAddOnCategory` (`:134`). Open it only from a click (`:144`; restricted: BUI:322) | native | native | native | `Blizzard_Settings_Shared.toc:14` | VERIFIED |
| 28 | Minimap button | Inherit `MiniMapButtonTemplate` (`UI/Blizzard_Minimap/Shared/MinimapButtonTemplate.xml:3-17`; `Blizzard_Minimap.toc:8-9`, classic and camelot). It needs a named button with a `<name>Icon` texture (`MinimapButtonTemplate.lua:6,16`) | 31×31 button, all files set with `SetTexture`, never `SetAtlas` (an atlas named like the highlight has no member row): `Interface\Minimap\UI-Minimap-Background` (MAN 136467); ring `Interface\Minimap\MiniMap-TrackingBorder` (MAN 136430) at 53×53; highlight `Interface\Minimap\UI-Minimap-ZoomButton-Highlight` (MAN 136477); icon MAN 133888 | tooltip as row 13 | 852 | Blizzard's own ring and highlight `UI/Blizzard_HelpPlate/Blizzard_HelpPlate.xml:255,285`; Curator's button `CUR/UI/Minimap.lua:50-68` | VERIFIED; the template use is INFERRED |
| 29 | Compartment | TOC fields `## AddonCompartmentFunc`, `## AddonCompartmentFuncOnEnter` / `OnLeave` and `## IconTexture` | Blizzard draws it (`ui-hud-minimap-addon-indicator`) | Blizzard's | Blizzard's | metadata read at `UI/Blizzard_Minimap/Mainline/AddonCompartment.lua:106-138`; Camelot skin `UI/Blizzard_Minimap/Camelot/AddonCompartment.lua:1-10`; `Blizzard_Minimap.toc:48-49`; Curator uses it (`CUR/Curator.toc:21`) | VERIFIED |
| 30 | Mood face | Rebuild Forever's pet-happiness face at 24×23 (`UI/Blizzard_FrameXML/PetHappiness.xml:3-4`); its mixin reads pet data (`PetHappiness.lua:40-50`) | `UI-PetHappiness` = Content, `UI-PetNeutral` = Peckish, `UI-PetMad` = Sulking (128×128, Forever-only) | the mood word in the tooltip | — | atlas table `PetHappiness.lua:8-25`; Forever's stable shows it over the model (`STABLE:177-181`) | VERIFIED; the mood mapping is INFERRED |
| 31 | Companion slots | Rebuild Forever's stable slots | `ui-stables-pet-frame-current` (52), `-stabled` (104, drawn at .8), `-locked` (52) plus `AdventureMapIcon-Lock` (28×37); `-current-glow` | — | 856 | `STABLE:13-42` | VERIFIED |
| 32 | Quality on icons | Rebuild | `auctionhouse-itemicon-border-{gray,white,green,blue,purple,orange}` and `bags-glow-*`. Round masks: `UI-Frame-IconMask`, `CircleMask`, `TempPortraitAlphaMask` (MAN 130924). Tintable ring: `Interface\Common\WhiteIconFrame` (MAN 651080) | — | — | `UI/Blizzard_Colors/Mainline/ColorConstants.lua:32-60`; the GDD's 2D badge gdd.md:680 | VERIFIED |
| 33 | Glow, shine, hint | Claim or apply ready: `newplayertutorial-yellowglow-redbutton-{left,middle,right}` around the button. New resident: `AnimatedShineTemplate` (`UI/Blizzard_AnimatedShine/Shared/AnimatedShine.xml:3`; `:Start`, `AnimatedShine.lua:17`). One-time tip: `HelpTip:Show` (`UI/Blizzard_SharedXML/HelpTip.lua:174`) without its `cvarBitfield` | as named | — | — | Legacy apply glow `LEG/Blizzard_LegacyTree.xml:143-175`; Forever's talent apply glow `Blizzard_SharedTalentOverrides.lua:42-51` | VERIFIED; HelpTip is INFERRED (probe 7) |
| 34 | 3D view in a panel | A pattern, not a template: a ModelScene over `ui-stables-pet-model-bg` (428×306), a ground shadow `perks-char-shadow` (alpha .6), then `InsetFrameTemplate` and `ShadowOverlayTemplate` (`SUPT.xml:163`) | as named; `Interface\Common\ShadowOverlay-*` (MAN 423809-423813) | — | — | Forever's stable `STABLE:130-175`; the LOD mount journal uses the same order (BUI:207) | VERIFIED |
| 35 | Goal tracker | Rebuild Blizzard's objective tracker in our own frame, anchored below Blizzard's tracker and never a module in it or in `AlertFrame` (the taint rule: BUI:328). Inherit only the collapse button, `ObjectiveTrackerModuleMinimizeButtonTemplate` (`UI/Blizzard_ObjectiveTracker/Blizzard_ObjectiveTrackerModule.xml:4-12`: three atlases, no script; loaded by `Blizzard_ObjectiveTracker.toc:15`). At most 5 lines, never a pity counter; shown only when pinned (`owner-forks.md#decided-line-home-2026-12-25`), hidden in combat, instances and restrictions (`keepers-path.md` §5.1, K110) | Header `UI-QuestTracker-Secondary-Objective-Header` (300×30), as the module header draws it (`Blizzard_ObjectiveTrackerModule.xml:22`). Progress: a thin bar on `bonusobjectives-bar-glow` (205×31), gold while filling, green when full. A done line shows `worldquest-tracker-checkmark` for 5 s | `ObjectiveTrackerHeaderFont`, `ObjectiveTrackerLineFont` (`UI/Blizzard_ObjectiveTracker/Blizzard_ObjectiveTrackerFonts.xml:202,210`) | none of its own; a finished order's 878 (`SKC:63`) plays once, as §5 lists | Forever loads the tracker: no game-type gate, plus a camelot override (`Blizzard_ObjectiveTracker.toc:36`). Peg'gul's quest bar (`FMG/Games/PegCraft/Quests.lua:304-312`); The Fishing Log's tracker sits under Blizzard's and holds "Done" for 5 s (fishing-log-addon.md:276) | VERIFIED; the layout and placement are INFERRED |
| 36 | Watch view and its lantern | Rebuild: the tank window (§4) in a night mode, grown to fill the screen inside its own frame, at strata HIGH or lower, so Blizzard's popups draw over it. It is a view the player chose, not feedback, so §5's ban on full-screen effects does not apply. Out of combat and outside instances only. It opens from the lantern, `/aquarium watch`, or the AFK flag when "When AFK" is Keep watch; otherwise never by itself, and never at login or after `/reload`. It closes on Escape (`UISpecialFrames`), the lantern, movement, a cast or catch, combat, an instance, or the AFK flag clearing, and the tank window goes back where it was (a pinned tank, row 37, returns to its pinned mode). It never takes the keyboard (`idle-progression.md` §2.1, K301-K302; GDD probe P35) | §4's layers, at night. Lantern: an icon button wearing `INV_Misc_Lantern_01` (MAN 134249: wow-assets.md:340); its tooltip (row 13) carries the AFK choice, and from W2 the week's bells and the pity | as §4 | as row 1 (839 on open, 840 on close, behind the mute), however it opens or closes (Rule 6) | Blizzard's popups take the `DIALOG` strata (`UI/Blizzard_StaticPopup/StaticPopup.lua:908-910`); the keyboard rule (§5, Never) | INFERRED; the strata line and the icon are VERIFIED |
| 37 | Pinned second-screen tank | The tank window (§4) in a pinned mode, for a WoW window spread over two monitors (`desktop-companion.md` §2.1): one anchor, to `UIParent`, at MEDIUM strata, drawn and clickable in combat. Escape leaves it open, because it stays out of `UISpecialFrames`; only its own button closes it (Rule 6's one exception) | as §4, up to the pinned size cap (`desktop-companion.md` K403) | as §4 | as row 1 | Offhand's window rules: one `UIParent` anchor, strata LOW to FULLSCREEN_DIALOG, at most 256 frames (`in-game-second-screen.md:148-152`); "A pinned display must ignore Escape" (`:157`); MEDIUM stays above the world in combat (`:167`) | INFERRED; the rules it follows are VERIFIED |
| 38 | Fishing row (the Line Home's words) | Rebuild: our own frame, 248×32 on `UIParent` at MEDIUM strata, 8 above the top edge of Blizzard's cast bar, or 240 above the bottom centre without one (`fishing-moment.md` §3). Inherit `KeyBindingTemplate` (`SUPT.xml:2292-2310`, 40×35) at scale .8 for the key cap, which gets wider for a long name, as Blizzard's own does (`UI/Blizzard_TutorialManager/Blizzard_TutorialMainFrame.lua:234-243`). It fades in and out in 0.2 s, but its key or mouse goes at once; nothing else in it moves or glows, because that could be taken for a bite. Clicks pass through, but for the trip's closing line. Hidden in combat, instances and restrictions. While Blizzard's Edit Mode is open (`EditMode.Enter` and `.Exit` of `EventRegistry`: `UI/Blizzard_EditMode/Shared/EditModeManager.lua:105,124`) it shows an example that can be dragged, clamped to the screen and saved on drop (Rule 6); a right-click takes it back to its own place. The example goes while that mode has put its own window away, as for Quick Keybind | Plate `ui-castingbar-textbox` (210×28), from under Blizzard's own bar (`UI/Blizzard_UIPanels_Game/Mainline/CastingBarFrame.xml:198`). Mouse `newplayertutorial-icon-mouse-rightbutton` (52×69, drawn at 21×28). The fish as row 32, 28 wide. Without the atlases: the older tutorial's key and mouse, `Interface\TutorialFrame\UI-TUTORIAL-FRAME` (MAN 341461), on a dialog's dark ground | One line: `GameFontHighlightLarge`. Two: `GameFontNormal` over `GameFontHighlightSmall`; a fish's name in its quality colour. Too wide: `GameFontNormalSmall`, then whole parts go; only a fish's name may end in dots, and the name of another find takes both lines. The key: `Number16Font`, black (the template's) | none: a sound could be taken for the splash | the template and the two atlases of the tutorial: `UI/Blizzard_TutorialManager/Blizzard_TutorialMainFrame.xml:74`; `owner-forks.md#decided-line-home-2026-12-25` | VERIFIED art; the use is INFERRED (probe 13) |

## 3. Screen-by-screen frame anatomy

**Window map.** Blizzard groups related pages into one tabbed window: Collections, Friends, Legacy. We do the same, so the GDD's 13 screens (gdd.md:695-709) fit into five windows plus transient frames. Each tab keeps its GDD screen's content. INFERRED.

| Window | Frame | Tabs | Portrait (MAN) |
|---|---|---|---|
| Tank | `ButtonFrameTemplate` (§4) | chambers, along the bottom | `Trade_Fishing` 136245 |
| Codex journal | `PortraitFrameTemplate` | Codex · Finds · Trophy Wall · Visitors · Postcards · Bloodlines (R5), along the bottom | `INV_Misc_Book_09` 133741 |
| Keeper's Path | `PortraitFrameTemplate` | Path · Orders · Feats · Talents, down the right edge | `INV_Fishingpole_02` 132932 |
| Guild Waters | `ButtonFrameTemplate` | Guildmates · Derby · Boards, along the bottom | candidate 236573 `Achievement_Profession_Fishing_JourneymanFisher` |
| Supply and stall | `ButtonFrameTemplate` | Supply · Stall, along the bottom | candidate 133784 `INV_Misc_Coin_01` |

- **Docked panels:** the resident card, the spawning grounds and the Arrange drawer.
- **Transient frames:** toasts, the level-up banner, the trip summary and confirmations.
- **Every window** follows rows 1, 4 and 5 or 6, Rule 6, and the sounds in row 1.

**Tank window** (gdd.md:697): see §4.

**Catch toast and trip summary** (gdd.md:698)
- **Toasts follow row 18.**
  - Common and Uncommon catches get no toast, only a trip-summary line.
  - Toasts: a first of species, Rare or better, and a Legend.
  - Left-click opens the resident card, where "Swap in?" lives as a button. Right-click dismisses. Blizzard alerts behave the same way (`UI/Blizzard_FrameXML/Mainline/AlertFrames.xml:4-10`; `AlertFrames.lua:895-905`).
  - The toast itself carries no buttons. INFERRED.
- **The trip summary is row 2, about 330 wide.**
  - Its rows rebuild Forever's loot-window rows: `Looting_ItemCard_BG` and `Looting_ItemCard_Stroke_Normal` (298×76), with a `Looting_RarityTag_Frame` (208×15) quality stripe (`UI/Blizzard_UIPanels_Game/Mainline/LootFrame.xml:7-80`).
  - In each row: the item icon with its quality border (row 32); the name in its quality colour (`GameFontNormal`); "×4" in `NumberFontNormal`.
  - In the footer: the Glimmer coin box (row 17) and the XP gained.
  - The ScrollBox and MinimalScrollBar sit as in the loot window (`UI/Blizzard_UIPanels_Game/Mainline/ScrollingFlatPanel.xml:15-25`), without inheriting it (Rule 1).
  - It refreshes in place at every catch while it is open (`living-barrel.md` section 6; K48's ten catches are for a line that comes by itself: gdd.md:636) and never opens itself. It opens from the tank's button bar or from a toast.
  - VERIFIED art; the layout is INFERRED.

**Resident card** (gdd.md:699): the anatomy of Forever's stable window (`STABLE:63-183`).
- **Frame:** `PortraitFrameTemplate`, 384×522, docked to the tank window's right edge.
  - The portrait is the fish's exact item icon, via `SetPortraitToAsset`.
- **Subheader:** `ui-stables-subheader-bg` (428×51). The name sits on it in `GameFontNormalLarge`, in the quality colour, with grade and weight under it in `GameFontHighlight` (`STABLE:72-118`).
- **Model well:** row 34, with the mood face (row 30) at top left.
  - From R4, "See in 3D" adds the controls of row 25.
- **Footer:** `ui-stables-footer-bg` (428×151) plus `common-insideframe`. It shows:
  - the quality sum ("Rare 8 = Hefty 3 + Hardy 1 + Gleam 4": gdd.md:260);
  - trait rows: revealed traits in white; hidden ones in grey with "?" and the word "Hidden";
  - Glimmer per hour in a coin box;
  - parents and origin.
- **Actions:** Move · Pair · Release (`UIPanelButtonTemplate`). Release goes through a StaticPopup (row 3).

VERIFIED anatomy; the mapping is INFERRED.

**Codex** (gdd.md:700): tab 1 of the journal.
- **Left:** a ScrollBox tree of world, band and page, with `PetList-Button*` rows (row 9).
- **Right:** the page on `CollectionsBackgroundTemplate`. On it:
  - a header with the fishing card art (row 23), the page name in `GameFontNormalLarge` and the stars (row 23: 3 stars, filled or outline);
  - the species grid (row 10): a caught species is the collected frame plus its icon; a missing one is a silhouette (uncollected frame, icon desaturated at .18, name shown as "?").
- **Count well:** "Species 12/45", rebuilt from the LOD `CollectionsCountTemplate`: `InsetFrameTemplate3` at 130×20, a gold label and a white number (`UI/Blizzard_Collections/Shared/Blizzard_CollectionTemplates.xml:38-55`; `UI/Blizzard_UIPanelTemplates/Mainline/UIPanelTemplates.xml:724`).
- **"Next missing":** one gold `GameFontNormal` line.
- **Legend trail:** its steps (gdd.md:468-471), each done step marked with `worldquest-tracker-checkmark`. Its pity lives in the tooltip (amend 1).
- **Rumours:** on a `QuestBG-Parchment` inset, in `QuestFont`.
- **Controls:** search and filter at the top (row 12, as the toy box lays them out); the pager at the bottom (row 11). INFERRED.

**Collections** (gdd.md:701): journal tabs 2 to 6.
- **Finds:** a decor-inventory grid (row 10) and a Coin Hoard count well ("Coins 23"), with threshold chips at 10, 20 and 30 marked done by a checkmark (gdd.md:478).
- **Trophy Wall:** row 24. Its bonus shows as one gold line, e.g. "+4 % production (max 10 %)" (gdd.md:479).
- **Visitors:** a list (row 9): the visitor's name, then the first-visit date in `GameFontHighlightSmall`. Set progress at 5 / 10 / all.
- **Postcards:** zone cards on `Legacy-Tree-Frame-Card` (127×93), named in `GameFontNormal`. A locked card is desaturated and carries `AdventureMapIcon-Lock`.
- **Seasons** are a Codex special page (gdd.md:472), labelled "Returns every year".
- **Bloodlines** (gdd.md:704, R5): a pedigree of `Legacy-Tree-Frame-Card` cards (icon, name, generation).
  - The links between cards are lines in `NORMAL_FONT_COLOR` at alpha .6 (own art in the palette, Rule 3), with `talents-arrow-head-gray` heads.
  - Paragons get `Legacy-Tree-Frame-Card-Glow` (95×76).
- All of this tab's layout is INFERRED.

**Keeper's Path** (gdd.md:702 as amended; brief.md:78-88,116-128): one window, laid out like Forever's Legacy window.
- **Frame:** `PortraitFrameTemplate` at about 920×575, the Legacy size (`LEG/Blizzard_LegacySystem.xml:4-5`).
  - Side tabs (row 5) start at the frame's TOPRIGHT, y −60, 2 px apart (`:7-33`).
  - Optional gamepad tab indicators (`:34-38`).
- **Path tab:** the Legacy reward-track page (`LEG/Blizzard_LegacyRewardTrack.xml:4-118`).
  - Background `Legacy-Rewards-Tracker-background` (813×510).
  - Level number on `Legacy-Rewards-Tracker-Icon` (108×155) in `Game32Font_Shadow2`, labelled in `SystemFont_Shadow_Large`.
  - XP shows on the row 15 bar.
  - A row of level cards (216×241):
    - card art: earned `Legacy-Rewards-Tracker-Cards`, last earned `-Cards-Green`, future `-Cards-Disable`;
    - icon frame `-Icons-Frame` (`-Disable` for future levels); level diamond `-Diamond` (`-Disable`);
    - a checkmark on earned levels (`worldquest-tracker-checkmark`);
    - level number in `GameFontNormal`, reward name in `GameFontHighlightMedium`;
    - text is white when earned and `DISABLED_FONT_COLOR` when not.
  - Every level shows its unlock in advance (gdd.md:406). A milestone card holds the pick-1-of-3 (row 21) until it is chosen, with a glowing claim button (row 33).
  - VERIFIED art; the use is INFERRED.
- **Orders tab:** the Legacy challenges page (`LEG/Blizzard_LegacyChallenges.xml:38-75`).
  - Background `Legacy-Challenge-BG`, a category list on the left (Weekly, Daily), and cards at 516×122 (`LEG/Blizzard_LegacySystemTemplates.xml:158-205`):
    - card art `Legacy-Challenge-Cards`, selected `-Cards-selected`;
    - title on the `-Cards-Ribbon-Brown` ribbon in `GameFontHighlightLarge`;
    - description in `SystemFont_Shadow_Med1`.
  - Progress shows as "12 / 20". Rewards show as a coin box plus XP. A done order gets the checkmark, and claiming it plays 878.
  - The banked daily reads "Banked: 2 of 3" and never shows a streak (brief.md:127-128; owner-forks.md:136-138).
  - Reset time in `GameFontDisableSmall`.
  - VERIFIED art; the use is INFERRED.
- **Feats tab:** the same page art, laid out as `feats.md` §8: a category tree on the left (row 9), one card per feat, a Summary page as the default view, a Point milestones view on the Path tab's card art, and a comparison mode (`feats.md` §9).
  - Points sit on `UI-Achievement-Shield-1`, not on Blizzard's Legacy-points emblem, which already means Forever's own Legacy points.
  - A bottom summary follows the Legacy point summary (520×36: `LEG/Blizzard_LegacyChallenges.xml:4-36`). The bar is row 15, aimed at the next point milestone, then at the nearest unearned meta (`feats.md` §8).
  - An earned feat: full card, checkmark, date and "earned by". An unearned one: `GameFontDisable` text and a desaturated icon. A count criterion shows the tracker's thin bar (row 35), and no bar is ever a pity meter.
  - INFERRED.
- **Talents tab:** three columns, Husbandry, Angling and Aquascaping (`keepers-path.md` §4.2), on the row 22 art.
  - Column head: a ring with the points spent; the tree name in `GameFontWhiteLarge` (`CTF:60`).
  - Unspent points at top right: `Talents-Square-Box-c60` with a `Game32Font_Shadow2` number and the label in `SystemFont_Shadow_Med1` (`CTF:4-30`).
  - Each tier of 5 points gates the next. A gated node shows locked art and the tooltip "Requires 5 points in Husbandry".
  - Spending is pending until Apply. Apply is a 164×22 button that glows when changes wait; Reset sits beside it (`LEG/Blizzard_LegacyTree.xml:143-175`).
  - The respec cost shows in a coin box, and a respec asks through a StaticPopup.
  - INFERRED.

**Spawning grounds** (gdd.md:703): `ButtonFrameTemplate` with the portrait hidden (`ButtonFrameTemplate_HidePortrait`: BUI:112), docked right of the tank.
- **Pair picker:** two parent slots (row 31 art) with "×" between them.
- **Punnett odds:** a `ColumnDisplayTemplate` table (Trait · Odds). Trait names in `GameFontNormal`, percentages in `GameFontHighlight`.
- **Clutch picker:** grid slots (row 10).
- **Nursery:** slots, each with a Green growth bar (row 16).
- **Breeding pity:** in the tooltip only.

INFERRED.

**Supply and stall** (gdd.md:705): Forever's merchant layout (`UI/Blizzard_UIPanels_Game/Mainline/MerchantFrame.xml:94-121`).
- **Frame:** `ButtonFrameTemplate`, 336×444.
- **Slots:** 2 × 5 slots at 153×44, rebuilt (Rule 1) on `Interface\MerchantFrame\UI-Merchant-LabelSlots` (MAN 136423).
  - Name in `GameFontNormalSmall`; price in a Glimmer coin box.
  - Cannot afford: the price in `RED_FONT_COLOR`, the button disabled, and a tooltip reason.
- **Bottom:** `UI-Merchant-BotFrame` (332×61), a pager (row 11) and the stall’s rotation date in `GameFontHighlightSmall`. Stock rotates by server date. See V12 in [the owner’s audit](owner-forks.md#decided-defaults-audit-2026-12-08).
- **Sounds:** 852 on click, 120 on a purchase.
- **Never sells fish** (gdd.md:705).

VERIFIED art; the use is INFERRED.

**Arrange** (gdd.md:706): a mode of the tank window.
- The button bar swaps to Done and Cancel.
- A drawer inside the frame lists decor as grid slots (row 10), with the Comfort bar (row 16): White, turning Red when over budget.
- Drag a piece onto the water to place it. The selected piece gets a `bags-glow-white` glow, and row 25 rotates it.
- Sounds: 856 to place, 857 to remove.

INFERRED.

**Guild Waters** (gdd.md:707): the layout of Forever's friends window (row 26).
- **Guildmates tab:** list rows of 298×34.
  - Each row: presence icon, name in `FriendsFont_Normal`, and "Keeper 23 · 31 species" in `FriendsFont_Small`.
  - Bottom buttons: Visit and Send gift (`FRIENDS:682-691` pattern). Right-click opens the menu (row 12).
- **Derby tab:** the live board, with `ColumnDisplayTemplate` headers (#, Angler, Fish, Weight) and a timer line.
- **Boards tab:** the podium (real-item facts) and the records (rolled weights, badged "rolled").
- **Every board footer** reads "Honour system" in `GameFontDisableSmall` (gdd.md:606).
- **The watch-only notice** is an `InsetFrameTemplate3` strip in `GameFontHighlightSmall`, never a pop-up (gdd.md:570; owner-forks.md:122-127).

INFERRED.

**Login ledger** (gdd.md:708): no window at login (gdd.md:631).
- One chat line at login.
- The full ledger is a strip at the top of the tank's water well on the window's first open of the session: an `InsetFrameTemplate3` with `GameFontHighlightSmall` lines.
- `UIPanelHideButtonNoScripts` dismisses it.

INFERRED.

**Options** (gdd.md:709): row 27, with subcategories through `RegisterVerticalLayoutSubcategory` (`UI/Blizzard_Settings_Shared/Blizzard_Settings.lua:158`). Controls:
- render mode (dropdown) and model cap (slider);
- sounds on/off;
- toasts and banners on/off;
- the fishing row on/off (it is moved in Blizzard's Edit Mode: row 38);
- one "Aquarium scale" slider (§6);
- minimap button on/off;
- the Keep rule;
- social opt-ins;
- When AFK (dropdown: Pause the tank or Keep watch; W1);
- debug controls (dev builds only).

VERIFIED API; the list is INFERRED.

**Level-up banner and reward choice.** Rows 20 and 21. A milestone level adds one line to the banner: "A reward awaits on the Keeper's Path". It never opens a window by itself, because lean-up 2 limits the choice to milestone levels (brief.md:122-123). INFERRED.

## 4. The tank window

```
┌[portrait: Trade_Fishing]────── Azeroth Aquarium ──────────[–][X]┐  title band = PanelDragBarTemplate
│ Brookwater · Glass Tank                 Keeper 12 [===XP===]      │  subheader (hidden in compact mode)
│                                         Rested 5 h [==blue==]     │
│ ┌───────────────────────────── Inset ──────────────────────────┐ │
│ │  backdrop art · water tint · fish · motes · badges           │ │  ShadowOverlay and the Inset
│ │                                                              │ │  border draw on top
│ └──────────────────────────────────────────────────────────────┘ │
│ [Fish 6/8] [◇ 1,240]    [c][c][lock][lock]      [Feed all][Sweep]  │  button bar
└──────────────────────────────────────────────────────────────────┘
  [Brookwater] [Saltreach] [Twilight Grotto] (locked: "Opens at Keeper 20")
```

Tags: the diagram and the layout of items 2 and 6-11 are INFERRED; the templates, art and lines they cite are VERIFIED.

1. **Frame.**
   - `ButtonFrameTemplate` (`SUPT.xml:711-719`), still named `AzerothAquariumTankFrame`.
   - Keep strata MEDIUM, toplevel, clamping and the `UISpecialFrames` entry (`AA/UI/TankWindow.lua:133-135,145`).
   - Portrait: `SetPortraitToAsset(136245)` (`Trade_Fishing`). Fall back to our TOC icon, 133888 (`AA/AzerothAquarium.toc:6`).
   - Title: `SetTitle(L.TITLE)`, centred `GameFontNormal` (`SUPT.xml:600-617`).
   - VERIFIED templates; the choices are INFERRED.
2. **Close and sounds.** Re-script `f.CloseButton` to our `Hide` (Rule 1). Play 839 on show and 840 on hide, behind the mute. Keep the model release on hide (`TankWindow.lua:195-197`).
3. **Drag.**
   - Only the title band drags: `PanelDragBarTemplate` (`SUPT.xml:1628`), `:Init(f)` (`SUPT.lua:1550`).
   - Save the layout from the target's drag-stop callback (`SUPT.lua:1583-1601`) through the existing `saveLayout` (`TankWindow.lua:36-43`).
   - The water never drags, so it stays free for clicks: motes, feeding, cards.
   - VERIFIED
4. **Resize.**
   - `PanelResizeButtonTemplate` (`SUPT.xml:1642-1652`), with `:Init(f, MIN_W, MIN_H, MAX_W, MAX_H)` (`SUPT.lua:1637`). Our bounds stay as they are (`TankWindow.lua:21`).
   - Init chains an existing `OnSizeChanged`, so set ours first (`SUPT.lua:1644-1646`).
   - VERIFIED
5. **The water well is `f.Inset`.** Layers from bottom to top follow Forever's stable (`STABLE:130-175`):
   1. **Backdrop art.** The chamber theme's loading screen where GDD probe P7 passes: 131823 Blackfathom or 7963741 Drowned City (wow-assets.md:351-352). Next candidate: `ui-stables-pet-model-bg`, Forever's creature backdrop (needs client probe).
   2. **Water tint.** Today's vertical gradient (`TankWindow.lua:147-153`), the only own-drawn layer (Rule 3).
      - Over art it becomes a translucent tint for biome and day or night. Under about .5 alpha it stops reading as a custom panel (INFERRED; Peg'gul also tints with gradients: `FMG/UI/Media.lua:91-102`).
      - It never leaves the Inset and never colours chrome.
   3. **Animated water:** the `ocean_h` frames (wow-assets.md:263), behind GDD probe P7.
   4. **Fish layer:** sprites or the ModelScene, which clips its children (`TankWindow.lua:180-184`).
   5. **Decor, motes and 2D badges** (row 32 ring).
   6. **`ShadowOverlayTemplate`** (`SUPT.xml:163`) over the whole well, then the Inset border, at a higher frame level than the scene.
   7. **Chamber trim** (amend 4): an optional nine-slice on the well's edge only. Candidates: the `WoodenNeutralFrameTemplate` layout or `Dialog` (`UI/Blizzard_SharedXML/Mainline/NineSliceLayouts.lua:157,169`), or `Marine` (GDD probe P7).
6. **Subheader.** The `ui-stables-subheader-bg` band between the title and the well, laid out as the stable's level band (`STABLE:72-118`):
   - left: the chamber name in `GameFontNormalLarge`, its tier in `GameFontHighlight`;
   - right: Keeper XP (row 14) and the Blue rested bar (row 16).
7. **Button bar,** below the Inset:
   - left: the count well ("Fish 6/8", as in the Codex) and the Glimmer coin box (row 17);
   - centre: four companion slots (row 31), 22 px;
   - right: Feed all and Sweep (`UIPanelButtonTemplate`).
   - Tide's Favor never shows here (amend 1).
8. **Chamber tabs.**
   - One `PanelTabButtonTemplate` per opened chamber, plus the next one disabled (`PanelTemplates_DisableTab`).
   - The disabled tab's tooltip names its gate as an error line, so the next goal stays in view (brief.md:86-88).
   - 841 on switch.
9. **Compact mode.** `MaximizeMinimizeButtonFrameTemplate` (row 4). Minimized, only the title band and the well remain; the subheader, button bar and tabs hide.
10. **Motes.**
    - Blizzard's glint `Interface\Cooldown\star4` (MAN 131010, A-grade: wow-assets.md:213), in ADD blend, tinted `NORMAL_FONT_COLOR`.
    - A click in flight is silent; Sweep plays 120 once.
11. **Labels over water** use shadowed or outlined font objects only (§6).

## 5. Motion and feedback

**Blizzard's timing, to copy.**
- **Alerts:** fade in over 0.2 s, hold 4.05 s, fade out over 1.5 s (`AlertFrameSystems.xml:179-184`).
  - Mouse-over pauses the fade (`AlertFrames.xml:6-7`; `AlertFrames.lua:834-850`).
  - Alerts stack from `AlertFrame` at BOTTOM (0,128) (`AlertFrames.xml:18-21`).
- **Event toasts:** fade in over 0.5 s, fade out over 1.0 s (`EventToastManager.xml:544-560`). They hide by themselves (`EventToastManager.lua:86-101`); right-click dismisses (`EventToastManager.lua:163`).
- **Windows** have no show animation, only sounds (`LEG/Blizzard_LegacySystem.xml:4-50`; `.lua:22-55`).

VERIFIED

**Our rules (MUST).**
- **Toasts.**
  - One at a time, queued. Blizzard allows 2 per subsystem (`AlertFrames.lua:95`); Curator shows one (`CUR/UI/Toast.lua:9-11`).
  - Hold toasts in combat, and while a game dialog or interaction window would be covered (the pattern: `CUR/UI/Toast.lua:267-280,316-334`).
  - The level-up banner holds about 4 s; a click dismisses it.
  - INFERRED
- **Commit first, animate second.** Grant and save, then show; skipping loses nothing. Spend spectacle on rarity (curator-addon.md:233-241). INFERRED from that study.
- **Common catches get no banner.** A banner needs a milestone, as The Fishing Log paces it (fishing-log-addon.md:370). INFERRED from that study.

Tags for the table: every kit is VERIFIED (DB2 row; `SKC` lines in §2); the visual for each moment is INFERRED.

| Moment | Visual | Sound |
|---|---|---|
| Ordinary catch | a splash if the tank is open; a trip-summary line; with the Line Home one line in its row, and the fish visits the tank (`owner-forks.md#decided-line-home-2026-12-25`) | none: the game already plays `FISHING_REEL_IN` 3407 (wow-assets.md:409) |
| New species / Rare or Epic / Legend | row 18 toast / with glow and sheen / Legendary art with `LegendaryToast-particles1` | 51402 / 31578 / 63971 |
| XP gain | the bar eases up over about 0.3 s | none |
| Level-up / milestone | row 20 banner / plus one line, and the claim glows on the Path tab | 888 / 878 on claim |
| Feat / order done | row 19 toast / a checkmark on its card | 878 |
| Talent spend, refund, apply | the node's border changes; Apply glows while changes wait | 207765 / 207762 / 207763 |
| Window open, close, tab | — | 839 / 840 / 841; journal tabs 43938 |
| Button, checkbox on, off | — | 852 / 856 / 857 |
| Sweep, currency claim | the coin box counts up | 120, once |
| New resident | `AnimatedShineTemplate` on its badge, once | none |
| Reward waiting | a yellow glow on its button; a static count badge on the minimap button | none |

**Never.**
- Full-screen darkening, letterboxing, rays or camera moves. Curator's level-up does all four (`CUR/UI/LevelUp.lua:7-11,34-35`).
- Screen shake.
- Looping sounds, or a sound per mote or per tick.
- Music stings. Ambience stays optional and plays through `PlaySound(kit)` (gdd.md:515).
- More than one toast on screen.
- Anything that takes the keyboard (`FMG/UI/Window.lua:375` leaves it with the character). One exception: the player's own Fishing key, one line at a time, never in a fight, only after a yes (`owner-forks.md#decided-line-home-2026-12-25`).
- Pulsing.

This list is INFERRED from the lean rule (brief.md:108-112); the lines it cites are VERIFIED.

## 6. Accessibility

**UI scale.**
- Parent every frame to `UIParent`, so the game's UI scale applies.
- Add one "Aquarium scale" slider that scales windows and toasts together. Curator's toast scale runs 0.6-1.5 (`CUR/UI/Toast.lua:280`); Peg'gul's window scale runs 0.4-1.6 (`FMG/UI/Settings.lua:20-23`).
- Draw hairlines through `PixelUtil.SetHeight`, `SetSize` and `SetPoint` (`UI/Blizzard_SharedXML/PixelUtil.lua:39-55`).
- Save positions relative to `UIParent` and clamp (already done: `TankWindow.lua:36-43,135`).

VERIFIED/INFERRED

**Never colour alone (MUST).** Every coloured state has a shape cue and a text cue.

| State | Colour | Shape or icon cue | Text cue |
|---|---|---|---|
| Quality | border and name colour | toast art grows by tier (row 18); the ring | the quality word on the card and in the tooltip ("Rare 8": gdd.md:260) |
| Mood | desaturation in the tank (gdd.md:676) | the pet face (row 30) | "Content", "Peckish" or "Sulking" |
| Talent node | Forever's rule: green = can take points (selectable, or partly ranked); yellow = maxed; grey = gated or locked; red = error (`Blizzard_SharedTalentOverrides.lua:1-40`) | locked art on gated nodes; the `talents-icon-learnableplus` plus (38×36) on selectable nodes in colour-blind mode, as Blizzard does (`Blizzard_TalentButtonArt.lua:290-299`; `.xml:59`) | rank "1/3" always; the state in the tooltip |
| Collected or missing | gold or brown name | a different frame plus a desaturated icon (`UI/Blizzard_Collections/Mainline/Blizzard_ToyBox.lua:364-394`) | "?" name; the count well |
| Locked chamber, slot or postcard | grey text | `AdventureMapIcon-Lock`; a disabled tab | the tooltip names the gate |
| Stars | gold | filled versus outline shape (row 23) | "2 stars: Surveyed" in the tooltip, in words, since the client font may lack a star glyph |
| Order done | — | checkmark | "Complete" |
| Rolled weight | — | — | a "rolled" badge (gdd.md:473) |
| Cannot afford | red price | the button disabled | the reason in the tooltip |

Tags: the Blizzard cues are VERIFIED at their lines; mapping them onto our states is INFERRED.

**Colour-blind mode.**
- Read `CVarCallbackRegistry:GetCVarValueBool("colorblindMode")` and register its callback, as Blizzard's talent frame does (`UI/Blizzard_SharedTalentUI/Blizzard_SharedTalentFrame.lua:191`).
- In that mode, add glyphs the way Blizzard adds strong and weak badges (`UI/Blizzard_FrameXML/SharedPetBattleTemplates.lua:410-420`).
- Quality colours go through `ColorManager`, so `C_ColorOverrides` apply; refresh on `COLOR_OVERRIDE_UPDATED` (BUI:172).

VERIFIED

**Fonts.**
- Font objects only (Rule 4).
- Body text never smaller than `GameFontHighlightSmall` (`SystemFont_Shadow_Small`: `UI/Blizzard_Fonts_Shared/Shared/FontStyles.xml:56,92`). `GameFontBlackTiny` appears only on the achievement toast, where Blizzard uses it.
- MORPHEUS "Fancy" fonts only for decorative heads, and only in Latin locales; Curator gates its MORPHEUS font that way (`CUR/UI/Card.lua:3830,3850-3858`).
- Text over the moving water uses shadowed objects or the outlined `NumberFontNormal` (`UI/Blizzard_Fonts_Shared/Shared/FontStyles.xml:389`).

VERIFIED/INFERRED

**Other rules.**
- Every string goes through `AA/Locales/` (BUI §7 row 15), and no text is baked into art.
- No information by sound alone.
- Buttons keep Blizzard's 22 px height. Icon buttons are at least 24×24, the close button's base size (`SUPT.xml:135`).
- Every animation lasts at most 1.5 s; the toast hold is the one exception. Ambient scene states, such as tides (`depths-and-shores.md` §3.2, K89) day and night, and swimming fish, are not UI animations, so the 1.5 s rule does not cover them.
- Toasts and banners can be switched off.
- Windows built from templates bring Forever's gamepad focus with them (BUI:101, INFERRED).

## 7. Do and don't (ideas from Peg'gul and Curator, in our own words)

Every citation below is VERIFIED at its line. Each do or don't is an INFERRED judgement.

**Do**
1. Build windows from the client's own frame template, and fall back only to older client art (`CUR/UI/Skin.lua:5-8,124-147`).
2. Ask once whether a template or atlas exists, and remember the answer (`FMG/UI/Media.lua:66-76`; `CUR/UI/Skin.lua:22-47`).
3. Close with the no-script red X, your own hide and a sound (`FMG/UI/Window.lua:303-306`; `CUR/UI/Album.lua:175-177`).
4. Move a window only by its title band, and save the spot when it is dropped (`FMG/UI/Window.lua:331-344`; `CUR/UI/Skin.lua:150-166`).
5. Put sections on right-edge icon tabs, with their names in tooltips (`CUR/UI/Skin.lua:170-213`; `CUR/UI/Album.lua:181-197`).
6. Give journal pages the collections ground (`CUR/UI/Skin.lua:217-231`).
7. Dress reward toasts in the client's loot and achievement art, with the border chosen by rarity (`FMG/Games/PegCraft/Trinkets.lua:278-285`; `CUR/UI/Toast.lua:9-18,39-60`).
8. Wait out combat and the game's own questions before showing a pop-up, and let players scale or switch pop-ups off (`CUR/UI/Toast.lua:267-280,316-334`).
9. Play only the game's sounds, keep an older kit as the fallback for a missing one, and put everything behind one mute (`CUR/Core.lua:52-53,80-81,147-160`; `FMG/UI/Widgets.lua:101-113`).
10. Leave the keyboard to the character, and wait for combat to end before changing mouse settings (`FMG/UI/Window.lua:79-101,375`).
11. Keep gradients as tints inside a Blizzard well (`FMG/UI/Media.lua:91-102`).

**Don't**
1. Hard-code a font file: FRIZQT__ covers only Roman alphabets (`FMG/UI/Media.lua:9,143-155`; BUI:51).
2. Stage a full-screen level-up on your own art (`CUR/UI/LevelUp.lua:7-11,34-35`). Ours is §2 row 20.
3. Hand-draw window metal where the template exists. Peg'gul does it only because it serves several clients (`FMG/UI/Border.lua:3-6`; BUI:116).
4. Try another client's template first. Curator's tabs try `CharacterFrameTabButtonTemplate`, which Forever lacks (`CUR/UI/Merchant.lua:775-776`; BUI:313).
5. Use deprecated templates such as `OptionsSliderTemplate` (`CUR/UI/Options.lua:369`; `UI/Blizzard_FrameXML/DeprecatedTemplates.xml:5-37`).
6. Close through `UIPanelCloseButton`; ours still does (`AA/UI/TankWindow.lua:176`).
7. Put mode switches or counters in the title band. It holds the title, close and min/max only; ours breaks this (`TankWindow.lua:164-174`). If a band button cannot be avoided, centre it on the close button's line (`FMG/UI/Window.lua:57-64`).
8. Ship alerts that cannot be muted; a whole guild dropped Curator over it (curator-addon.md:248, LEAD).
9. Build core frames from your own media. Curator's trophy toast is the counter-example (`CUR/UI/Toast.lua:161-163`; BUI:258).
10. Frame a main window with the 2004 dialog-box edge, which is Blizzard's popup look; ours uses it (`TankWindow.lua:22,143`; BUI:118).
11. Pulse anything for attention. A static count badge is the ceiling (`CUR/UI/Minimap.lua:75-78`).

## 8. Migration plan: `TankWindow.lua` and `Renderer3D.lua`

Three slices, in this order:
- **Chrome:** M1-M3.
- **Behaviour:** M4-M7.
- **Polish:** M8-M11.

Each slice is test-first where the stubs can see it. Each is stub-verified until §9's probes pass, per the evidence tiers in `AGENTS.md`. When: now = before R1 ships; with Keeper's Path = with the Keeper's Path UI; polish = last (BUI:270 calls these P1, P2 and P3). Tags: the line references to today's code are VERIFIED; every step, including the four `Renderer3D.lua` items, is an INFERRED plan.

| Step | From (ours) | To | When |
|---|---|---|---|
| M1 | `UIPanelCloseButton` (`TankWindow.lua:176-177`), which fails in combat | the template's `CloseButton`, re-scripted to `TankWindow:Hide()` with 840. Test: a click hides the frame and never calls `HideUIPanel` | W1 (bug) |
| M2 | `BackdropTemplate` with the dialog-box edge (`:22,128,143`); the flat title strip (`:155-158`); a left-aligned title (`:160-162`) | `ButtonFrameTemplate`; the strip deleted; `SetTitle(L.TITLE)`; `SetPortraitToAsset(136245)`. The stubs gain these templates and methods from ForeverAPI | W1 |
| M3 | water and layer on the frame (`:147-153,180-184`) | both anchored to `f.Inset`; `ShadowOverlayTemplate` above the layer; the gradient demoted to a tint (§4.5). Test: the layer's rect equals the Inset's | W1 |
| M4 | whole-frame drag (`:139-142`) | `PanelDragBarTemplate` on the title band; `saveLayout` (`:36-43`) on drag stop | with Keeper's Path |
| M5 | the mode button in the title strip (`:164-170`), `MODE_LABEL` (`:18`), the label line (`:119`) | deleted. Render mode becomes a Settings dropdown (row 27); `/aquarium render` stays (`AA/Main.lua:164-179`) | with Keeper's Path |
| M6 | the loose fish count in the title band (`:172-174,242`, as of `325e632`) | the count well in the button bar, localized (R1 has the well, in English: [TankBar.lua](../../AzerothAquarium/UI/TankBar.lua)) | with Keeper's Path |
| M7 | no sounds on show or hide (`:195-197`) | 839 / 840 behind the mute; the model release on hide stays | W1 (behind the Sounds setting) |
| M8 | hand-made grip (`:186-193`) | `PanelResizeButtonTemplate` with `:Init(f, MIN_W, MIN_H, MAX_W, MAX_H)` (`:21`) | polish |
| M9 | — | chamber tabs, the subheader, the button-bar actions and compact mode, each landing with its GDD rung | R1/R2 |
| M10 | raw icon sprites (`:202-231`) | masked with `UI-Frame-IconMask`, plus the `WhiteIconFrame` quality ring (gdd.md:680); mirroring by tex coords stays | polish |
| M11 | English literals (`:18,162,242`) | `AA/Locales/` | polish |

**`Renderer3D.lua`**
1. **No code change for the frame.** The scene fills its parent (`Renderer3D.lua:211-212`). After M3 that parent sits inside the Inset, so the scene moves with it.
   - The ShadowOverlay and the Inset border need a frame level above the ModelScene's (INFERRED; probe 10).
2. **Clicks.** `EnableMouse(false)` (`:213`) carries the comment "clicks fall through to the window, which drags".
   - After M4 the water no longer drags, so update the comment and route those clicks to the layer for motes and feeding.
3. **Camera and light stay manual for the tank** (`:219-237`).
   - "See in 3D" and the decor preview get a separate `ModelSceneMixinTemplate` scene, so `ModelSceneControlFrameTemplate` works there (row 25).
   - The GDD's per-chamber light and fog presets (gdd.md:514) are scene settings, not chrome.
4. **Models mode** already clips to the layer (`:292-295`). It stays inside the well unchanged.

## 9. Client probes

These confirm the unverified rows. Run them in a `/aquarium uiprobe`-style capture, out of combat unless a probe says otherwise, and save the results to SavedVariables. Claude may view only the bench's two screenshots (`brief.md#decided-bench-screenshots-2026-12-01`), so where a probe needs eyes, the owner views it and reports.

1. **Templates.** Run `C_XMLUtil.GetTemplateInfo` over every template in §2. Must-pass:
   - `PortraitFrameTemplate`, `ButtonFrameTemplate`, `DefaultPanelFlatTemplate`;
   - `ColoredProgressBarTemplate`, `LargeItemButtonTemplate`, `TalentFrameStarGridTemplate`, `PagingControlsHorizontalTemplate`;
   - `PanelDragBarTemplate`, `PanelResizeButtonTemplate`, `MaximizeMinimizeButtonFrameTemplate`;
   - `WowScrollBoxList` and `MinimalScrollBar` (row 9), for the list of residents and the trip summary;
   - `MiniMapButtonTemplate`, `ModelSceneMixinTemplate`, `GameTooltipTemplate`.
2. **Atlases.** Run `C_Texture.GetAtlasInfo` over `~/.cache/azeroth-aquarium-scratch/ui-style/atlas_check_ui_style.tsv`. For the Forever-only art (`UI-Pet*`, `ui-stables-*`, `Legacy-*`, `Talents-*-c60`, `common-stat-bar-*`) and the trip summary's loot cards (`Looting_ItemCard_BG`, `Looting_ItemCard_Stroke_Normal`, `Looting_RarityTag_Frame`), the owner views it once and reports.
3. **Files.** Run `C_Texture.GetFilenameFromFileDataID` on 136245, 133888, 132932, 133741, 136467, 136430, 136477, 136795, 136423, 374223-374226, 423809-423813, 651080, 130924, 131010, 132877 and 134249. Run the backdrops through WA §11 (GDD probe P7).
4. **Sounds.** `PlaySound(kit, "SFX")` must return `willPlay` for 120, 836, 839, 840, 841, 850, 851, 852, 856, 857, 878, 888, 1115, 31578, 43938, 51402, 63971, 207762, 207763 and 207765.
5. **Combat.** In combat, click the re-scripted close button, press Escape, and switch a tab. Each must work and raise no `ADDON_ACTION_BLOCKED`.
6. **Tooltip bar.** `GameTooltip_ShowProgressBar` on our own `GameTooltipTemplate` instance must render, and must leave no taint report after a later world-quest tooltip.
7. **Blizzard helpers.** `StaticPopup_Show` and `HelpTip:Show` (without `cvarBitfield`), from addon code, in and out of combat: no taint, and Blizzard's own popups still work afterwards.
8. **Settings.** The vertical-layout category shows; `Settings.OpenToCategory` from a click works in and out of combat (BUI §10, probe 4).
9. **Minimap and compartment.** The `MiniMapButtonTemplate` press nudge works; the compartment entry shows our `IconTexture`.
10. **Scene layering.** The ShadowOverlay and the Inset border draw above the ModelScene and the PlayerModels: the owner views it and reports.
11. **Scale and colour-blind mode.** At UI scale 0.64 and 1.15, hairlines stay visible and text stays legible. With `colorblindMode` on, the §6 glyphs appear. The owner views it and reports.
12. **Bronze.** `PortraitFrameTemplate`, `ColoredProgressBarTemplate` and a test catch toast show Forever's bronze look: the owner views it and reports (BUI §10, probe 6).
13. **Fishing row** (row 38), with a pole in the hand. The owner views it and reports:
    - **Art.** `KeyBindingTemplate`, `ui-castingbar-textbox`, `newplayertutorial-icon-key` and `newplayertutorial-icon-mouse-rightbutton` are there and drawn. The key's name sits in the middle of the cap, also a long one ("Num Pad 5", "Mouse Button 4").
    - **Words.** These fit on the plate with nothing cut: "Fishing is in your Professions window" with its second line, "Right-click the bobber" over "at the splash", and "One at Hefty or better: second star" under "Cast".
    - **Place.** Fish one line, wait until the row is gone (10 s after its last news), and cast again: now it stands 8 above the cast bar, at UI scale 0.64 and 1.15, and with the bar moved in Edit Mode. With the cast bar locked to the player frame it stands 240 above the bottom centre. Neither place covers action bars, the bobber or a toast.
    - **Moving.** Open Edit Mode, also without a pole: "Fishing row" stands above Blizzard's example of the cast bar, not under one of Edit Mode's own frames, and can be dragged. It stays there after `/reload`. A right-click takes it back. When a fight begins with Edit Mode open, it is gone.
    - **The cast bar.** `PlayerCastingBarFrame` shows itself for a Fishing line at all.

## Sources

- [S1] Blizzard Forever UI source, Gethe/wow-ui-source branch `forever` @ d9c22e3 "1.60.1 (71139)": https://github.com/Gethe/wow-ui-source/tree/forever (local `UI/`).
- [S2] Installed Forever addons, read only: FlightMinigames 2.6.21 (Peg'gul), Curator 1.15.8.
- [S3] wago.tools DB2, build 1.60.1.71139: `https://wago.tools/db2/<Table>/csv?build=1.60.1.71139`. Tables: UiTextureAtlasElement, UiTextureAtlasMember, UiTextureAtlas, ManifestInterfaceData, SoundKit. Local copies in `~/.cache/azeroth-aquarium-scratch/wow-assets/dl/`. This guide's checks: `~/.cache/azeroth-aquarium-scratch/ui-style/`.
- [S4] Our code: `AA/UI/TankWindow.lua`, `AA/UI/Renderer3D.lua`, `AA/Main.lua`, `AA/AzerothAquarium.toc`.
- [S5] Project documents:
  - `docs/research/blizzlike-ui.md` and `docs/research/wow-assets.md`;
  - `docs/research/curator-addon.md`, `docs/research/fishing-log-addon.md` and `docs/research/in-game-second-screen.md`;
  - `docs/design/brief.md`, `docs/design/owner-forks.md` and `docs/design/gdd.md`, plus the docs rows 35-37 and the round-3 lines follow: `keepers-path.md`, `feats.md`, `idle-progression.md`, `desktop-companion.md`, `depths-and-shores.md` and `consolidation.md`;
  - `AGENTS.md`, for the Blizzlike, IP and evidence-tier rules.
