# Blizzlike UI in WoW Forever

Date: 2026-12-01 · Status: research

**How to read this.** This page backs the owner's rule `docs/design/brief.md#decided-blizzlike-ui-2026-12-01` and feeds the coming style guide `docs/design/ui-style.md` (not written yet). Path keys:
- `UI/` = Blizzard's Forever UI source, Gethe/wow-ui-source branch `forever` @ d9c22e3 "1.60.1 (71139)", the installed build: `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/` [S1].
- `AO/` = installed addons, `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/`. `FMG/` = `AO/FlightMinigames/` (2.6.21, no licence file; Peg'gul is `FMG/Games/PegCraft/`). `CUR/` = `AO/Curator/` (1.15.8, All Rights Reserved). Patterns only: no code, text or media is copied here [S2].
- `AA/` = our addon, `/home/corey/projects/azeroth-aquarium/AzerothAquarium/` [S4].
- `DB2` = wago.tools CSV exports for product `wowf` 1.60.1.71139 [S3]. `DUMP` = the ForeverAPI in-game dump, build 1.60.1.70862, `globals` table [S5].
- `SC/` = my scratch, `/home/corey/.cache/azeroth-aquarium-scratch/blizzlike-ui/`. `tools/forever_load.py` resolves all 350 Blizzard TOCs for game type `camelot` (`out/toc_status.tsv`, `out/templates.tsv`). `tools/atlas_check.py` checks atlas names against DB2 (`atlas_check.tsv`). `tools/gametype_probe.py` tests TOC rules against DUMP [S7].

**Tags.**
- **VERIFIED**: read at the cited line.
  - A template "loads" when its file comes in through a TOC line that resolves for camelot (TOC line given).
  - An atlas exists when DB2 has its element row **and** a member row (size given).
  - A sound kit exists when DB2 SoundKit has its row.
  - DUMP facts hold for build 70862 only.
- **LEAD**: an author's comment or claim about client behaviour, not checked here.
- **INFERRED**: my reasoning. That includes which branch an exemplar takes in Forever, and anything inside a LoadOnDemand (LOD) addon, which DUMP cannot see.

Nothing here was watched rendering, so nothing is `client-verified`; §10 lists the probes.

**Premise check: what loads in Forever.** The task says `mainline` and `standard` may load. Only half of that holds:
- **`mainline` includes `camelot`** unless a line also excludes it. Example: `UI/Blizzard_UIPanels_Game/Blizzard_UIPanels_Game.toc:44-47` pairs `[Family]\CharacterFrame.xml` (mainline, camelot excluded) with a camelot-only `[Game]\CharacterFrame.xml`. Mainline-only, non-LOD addons (FriendsFrame, MailFrame, SocialUI, ZoneAbility, SplashFrame) have their globals in DUMP. **VERIFIED**
- **`standard` excludes `camelot`.** Eight standard-only, non-LOD addons have 0 of their globals in DUMP: ExpansionLandingPage, EncounterTimeline, DelvesToast, ClassTrial, ClassTrialSecure, EncounterWarnings, HousingTemplates and PhotoSharing (`SC/tools/gametype_probe.py`). TOCs that want both name both, e.g. `Blizzard_UIPanels_Game.toc:42` `[AllowLoadGameType standard, camelot]`. **VERIFIED** (DUMP 70862)
- In file paths, `[Family]` resolves to `Mainline/` and `[Game]` to `Camelot/`. 284 of 350 TOCs load for camelot (`SC/out/toc_status.tsv`). **VERIFIED**

## Summary

- **Blizzlike in Forever means Blizzard's Mainline templates wearing Forever's own art.**
  - Forever loads the retail template set, then adds camelot-only overrides. One retunes nine-slice offsets because the Forever metal art differs in size from Mainline's (`UI/Blizzard_SharedXML/Camelot/NineSliceLayoutOverrides.lua:1-53`). Another enlarges the close button to 28 px (`UI/Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua:1-5`).
  - DB2 has 368 atlas names containing "c60", all absent from retail and Classic Era.
  - A frame built from the templates and atlases inherits that look; hand-made chrome does not. **VERIFIED**
- **Blizzard's own Forever-only "Legacy" system is the model for our Keeper's Path.**
  - It is a 920×575 `PortraitFrameTemplate` window with three right-edge icon tabs: reward track, challenges, tree (`UI/Blizzard_LegacySystem/Blizzard_LegacySystem.xml:4-43`).
  - It uses Legacy-* art, a talent-style tree and open/close/tab sounds (`Blizzard_LegacySystem.lua:23,54`; `Blizzard_LegacyTree.lua:273`). **VERIFIED** (LOD)
- **Windows.**
  - Frame: `PortraitFrameTemplate` or `ButtonFrameTemplate`, with the metal nine-slice.
  - Title: centred `GameFontNormal`.
  - Tabs: `LargeSideTabButtonTemplate` on the right edge, `PanelTabButtonTemplate` along the bottom.
  - Content: `InsetFrameTemplate` or `CollectionsBackgroundTemplate`.
  - Curator does exactly this (`CUR/UI/Skin.lua:124-247`; `CUR/UI/Album.lua:160-199`). **VERIFIED**
- **Bars.**
  - `ColoredProgressBarTemplate` is camelot-only, and it is what Forever's own reputation panel uses (`UI/Blizzard_UIPanels_Game/Camelot/ReputationFrame.xml:56`).
  - The HUD XP bar's purple and rested fills (`UI/Blizzard_StatusTrackingBar/Mainline/ExpBarOverrides.lua:2-6`) match Keeper XP plus the rested-tank bonus. **VERIFIED**
- **Level-up and toasts are rebuilt from atlases; there is no template to call.**
  - The `LevelUp-*` banner art lives inside the singleton `EventToastManagerFrame` (`UI/Blizzard_FrameXML/EventToastManager.xml:536-718`), and `LevelUpDisplay` no longer exists (DUMP).
  - Both exemplars build their own toast frames on Blizzard's loot-toast and achievement-alert art (`CUR/UI/Toast.lua:37-158`; `FMG/Games/PegCraft/Trinkets.lua:276-286`). **VERIFIED/INFERRED**
- **Fonts: use font objects, never font files.**
  - Each `FontFamily` picks a different file per alphabet (`UI/Blizzard_Fonts_Shared/Shared/Fonts.xml:275-290`).
  - Curator follows the client font (`CUR/Core.lua:275-279`). Peg'gul hard-codes `FRIZQT__.TTF` (`FMG/UI/Media.lua:9,143-155`), which is Roman-only (INFERRED).
  - MORPHEUS "Fancy" fonts are for banners and parchment headings. **VERIFIED**
- **Colours.**
  - Gold `NORMAL_FONT_COLOR` is #FFD200, from DB2 GlobalColor.
  - Item quality colours must come from `ColorManager` / `ITEM_QUALITY_COLORS`. These already apply the player's `C_ColorOverrides` (`UI/Blizzard_Colors/Mainline/ColorManager.lua:19-26,52-60`).
  - Never hard-code quality RGB. **VERIFIED**
- **Sounds.**
  - Panels: `IG_CHARACTER_INFO_OPEN`/`_CLOSE`/`_TAB` (839/840/841).
  - Clicks: 852, 856, 857.
  - Rewards: 878, 73277, 31578, 63971.
  - Talents: 207765, 207762, 207763.
  - Level-up is kit **888**, which has no SOUNDKIT name in Forever. The achievement fanfare 12891 does not exist in Forever (§5). **VERIFIED**
- **The exemplars' recipe.**
  - Probe the client and fall back: templates via `C_XMLUtil.GetTemplateInfo`, atlases via `C_Texture.GetAtlasInfo`, both cached.
  - Prefer Blizzard art; play game sounds only, with a mute option.
  - Show one toast at a time, and hold toasts during combat and game dialogs.
  - Escape closes the window through `UISpecialFrames`; the title strip is the drag handle (§6). **VERIFIED**
- **Our TankWindow's chrome is hand-made, so it reads as an old addon** (§7; **VERIFIED** at the cited lines, the judgement is INFERRED):
  - a `BackdropTemplate` with the 2004 `UI-DialogBox-Border` edge;
  - a flat title strip with a left-aligned title;
  - an 18 px-tall mode button squeezed into the title bar;
  - no open or close sound;
  - the whole frame drags.
- **The tank water needs a frame, not a new colour.**
  - Blizzard frames a 3D view as background art, then a `ShadowOverlayTemplate`, then a `ModelScene` (`UI/Blizzard_Collections/Mainline/Blizzard_MountCollection.xml:435,452,509`).
  - Gradients themselves are acceptable: Peg'gul draws them too (`FMG/UI/Media.lua:91-102`). **VERIFIED/INFERRED**
- **Bug: our close button cannot work in combat.**
  - `UIPanelCloseButton` calls `HideUIPanel` (`UI/Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:152-164`), which refuses addon calls in combat (`UI/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:853-861,905-926`).
  - We use it at `AA/UI/TankWindow.lua:176`.
  - Both exemplars use `UIPanelCloseButtonNoScripts` with their own `Hide` instead (§6). **VERIFIED** (code path); the in-combat failure needs a client probe.
- **Pitfalls (§8; tags per row there):**
  - Classic-only templates, such as `CharacterFrameTabButtonTemplate`.
  - Standard-only UIs: the Encounter Journal does not load in Forever.
  - Removed globals: `EasyMenu`, `InterfaceOptions_AddCategory`, `AnimatedShine_Start`, `LevelUpDisplay`.
  - Templates inside LOD addons.
  - 253 member-less "c60" atlas names.
  - `C_SettingsUtil.OpenSettingsPanel` is flagged `HasRestrictions`.
- **Lean constraint.** The owner bans long unskippable reveals and pop-up spam (`docs/design/brief.md#decided-lean-progression-2026-12-01`). So copy the loot-toast and short-banner patterns, not Curator's full-screen sequences. **INFERRED**

## 1. What makes a UI Blizzlike in Forever

| Layer | Blizzlike in Forever | Evidence | Tag |
|---|---|---|---|
| Chrome | Template-built frames with nine-slice `layoutType`s; Forever retunes offsets for its own art | `UI/Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:566-720`; `UI/Blizzard_SharedXML/Mainline/NineSliceLayouts.lua:17-55`; `UI/Blizzard_SharedXML/Camelot/NineSliceLayoutOverrides.lua:1-53` | VERIFIED |
| Art | Atlases that Forever's Camelot code calls, by their element names (a plain name can carry the Forever "c60" member; e.g. `Profession-overview-card-generic-Fishing` → member `profession-overview-card-generic-fishing-c60`) | `UI/Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBookTemplates.xml:262`; DB2 UiTextureAtlasMember | VERIFIED |
| Text | Font objects (`GameFontNormal` gold title, `GameFontHighlight` white body, `GameFontNormalSmall` labels); parchment text in `QuestFont` black | `UI/Blizzard_Fonts_Shared/Shared/FontStyles.xml:42-92` | VERIFIED |
| Colour | GlobalColor constants; quality via `ColorManager` | DB2 GlobalColor; `UI/Blizzard_Colors/Mainline/ColorManager.lua:52-60` | VERIFIED |
| Sound | SOUNDKIT on open, close, tab, click; numeric kits for stings | `UI/Blizzard_LegacySystem/Blizzard_LegacySystem.lua:23,54`; §5 | VERIFIED |
| Behaviour | Escape closes; drag by title strip; clamped; toplevel; plain Show/Hide | `UI/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:21-27,1104-1116`; `CUR/UI/Skin.lua:149-166`; `FMG/UI/Window.lua:146-155,331-344` | VERIFIED |
| Feedback | Short toasts, queued, out of the way of game dialogs; one trip summary | `CUR/UI/Toast.lua:9-16,267-330`; `docs/design/brief.md#decided-lean-progression-2026-12-01` | VERIFIED |
| Gamepad | Templates carry Forever's gamepad focus (`FocusFramesInterfaceMixin`, focus glow, jump hints); hand-made frames do not | `SharedUIPanelTemplates.xml:566,599,618-620`; `UI/Blizzard_Menu/Camelot/Menu.xml:3,23-26` (TOC `Blizzard_Menu.toc:15`) | INFERRED |

## 2. Frame templates and widgets (a)

"Loads" = non-LOD and allowed for camelot by the TOC line shown. Exemplar branches in Forever are INFERRED from which templates load.

| Template / API | Defined at (`UI/`) | Forever TOC line | Typical use | Exemplar use | Tag |
|---|---|---|---|---|---|
| `PortraitFrameTemplate` | `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:658-662`; base `:566-622` (layout `PortraitFrameTemplate`; 62 px portrait masked by `TempPortraitAlphaMask` `:582-595`; `TitleContainer` with centred `GameFontNormal` `:600-617`) | `Blizzard_SharedXML.toc:193` | Main window with an icon; Legacy uses it (`Blizzard_LegacySystem/Blizzard_LegacySystem.xml:4`) | CUR `S.Window` (`CUR/UI/Skin.lua:124-147`), with album icon `CUR/UI/Album.lua:164-174` | VERIFIED |
| `PortraitFrameMixin` API | `SetTitle` (`Blizzard_SharedXML/PortraitFrame.lua:12`), `SetPortraitToAsset` (`:47`), `SetPortraitAtlasRaw` (`:63`) | `Blizzard_SharedXML.toc:192` | Title and portrait | Legacy portrait atlas `Blizzard_LegacySystem.lua:6-9` | VERIFIED |
| `PortraitFrameFlatTemplate` | `SharedUIPanelTemplates.xml:670` | `:193` | Flat-colour variant | — | VERIFIED |
| `ButtonFrameTemplate` (+`Minimizable`) | `SharedUIPanelTemplates.xml:711-735`: Inset at (4,-60)/(-6,26); `ButtonFrameTemplate_Hide/ShowButtonBar/Portrait` (`Mainline/SharedUIPanelTemplates.lua:66-119`) | `:193` | Window with an inset well and a bottom button bar | CUR merchant panel `CUR/UI/Merchant.lua:798-802` | VERIFIED |
| `DefaultPanelTemplate` (+`Flat`) | `SharedUIPanelTemplates.xml:528-558` (no portrait; `UI-Background-Rock` and `_UI-Frame-TopTileStreaks`; title at (30,-1) `:486-500`) | `:193` | Secondary windows without an icon | — | VERIFIED |
| `BasicFrameTemplate(WithInset)` | `Blizzard_UIPanelTemplates/Mainline/UIPanelTemplates.xml:575,602`; old `UI-Frame-*` texture set (`:514-570`) | `Blizzard_UIPanelTemplates.toc:10` | Older look; prefer Portrait or Default | — | VERIFIED (preference INFERRED) |
| `InsetFrameTemplate` (2, 3, 4) | `SharedUIPanelTemplates.xml:389`; `UIPanelTemplates.xml:673,724,802` | `:193`; `UIPanelTemplates.toc:10` | Content wells; `InsetFrameTemplate3` is the collection count well | CUR `S.Inset` `CUR/UI/Skin.lua:233-247` | VERIFIED |
| `NineSlicePanelTemplate` + `NineSliceUtil` | `SharedUIPanelTemplates.xml:381`; `ApplyLayout` / `ApplyLayoutByName` (`Blizzard_SharedXML/NineSlice.lua:160,226`); `SetCenterColor`/`SetBorderColor` (`:320,334`) | `:193`; `NineSlice.lua` via `:32`; layouts via `:30-31` | Any frame that should wear a layout | FMG uses `ApplyLayoutByName(…, "ButtonFrameTemplateNoPortrait")` only on clients without the metal atlas (`FMG/UI/Window.lua:166-178`); in Forever it draws `UI-Frame-Metal-*` itself (`FMG/UI/Border.lua:3-131`) | VERIFIED (branch INFERRED) |
| Nine-slice layouts | `Mainline/NineSliceLayouts.lua`: `PortraitFrameTemplate` `:17`, `ButtonFrameTemplateNoPortrait` `:43`, `InsetFrameTemplate` `:81`, `GenericMetal` `:145`, `Dialog` (DiamondMetal) `:157`, `WoodenNeutralFrameTemplate` `:169`, `TooltipDefaultLayout` `:257`, `UniqueCornersLayout` `:399` | `Blizzard_SharedXML.toc:30` | Pick by role: metal for windows, Dialog for popups, Tooltip for tooltip-like panels | — | VERIFIED |
| `DialogBorderTemplate`, `…Dark…`, `DialogHeaderTemplate` | `Blizzard_SharedXML/Shared/Dialog/DialogTemplates.xml:69,83,11` (layout `Dialog`) | `:209` | Confirmation popups, Game-Menu style boxes (`Mainline/Frame/MainMenuFrameTemplates.xml:35-40`) | CUR `DialogBorderDarkTemplate` `CUR/UI/Market.lua:1506-1510` | VERIFIED |
| `TooltipBackdropTemplate`, `TooltipBorderedFrameTemplate` | `Blizzard_SharedXML/SharedTooltipTemplates.xml:111,129` | `:161` | Tooltip-like info cards | — | VERIFIED |
| `GameTooltip` helpers | `GameTooltip_SetTitle`, `…AddNormalLine`, `…AddHighlightLine`, `…AddInstructionLine`, `…AddErrorLine`, `…AddColoredLine` (`Blizzard_SharedXML/SharedTooltipTemplates.lua:128-180`) | `:160` | Every hover | Both use `GameTooltip:SetOwner` with gold/white/grey lines (`CUR/UI/Minimap.lua:106-203`; `FMG/UI/Widgets.lua:46-55`) | VERIFIED |
| `CollectionsBackgroundTemplate` | `Blizzard_SharedXML/Mainline/SharedCollectionTemplates.xml:56` (tile plus shadow corners) | `:196` | Journal and collection pages | CUR `S.Background` `CUR/UI/Skin.lua:215-231` | VERIFIED |
| `ShadowOverlayTemplate` | `SharedUIPanelTemplates.xml:163` (`Interface\Common\ShadowOverlay-*`) | `:193` | Inner shadow over a model view (`Blizzard_Collections/Mainline/Blizzard_MountCollection.xml:452`) | — | VERIFIED |
| `UIPanelButtonTemplate` | `SharedUIPanelTemplates.xml:315`; base `SecureUIPanelTemplates.xml:39` (40×22, three-slice `UI-Panel-Button-Up`) | `:193`, `:187` | Standard red button, 22 px tall | CUR `S.Button` `CUR/UI/Skin.lua:263-290` | VERIFIED |
| `MainMenuFrameButtonTemplate` | `Blizzard_SharedXML/Mainline/Frame/MainMenuFrameTemplates.xml:11` (`BigRedThreeSliceButtonTemplate`, 200×36) | `:221` (excluded only for cata) | Big menu buttons | FMG uses it in Forever (`FMG/UI/Widgets.lua:115-133`) | VERIFIED (branch INFERRED) |
| `UIPanelCloseButton`, `…NoScripts`, `…DefaultAnchors` | `SharedUIPanelTemplates.xml:134-157` (`RedButton-Exit*` atlases); Camelot size 28×28 at TOPRIGHT (0,3) (`Camelot/SharedUIPanelTemplates.lua:1-5`) | `:193`, `:191` | Close X. Use `NoScripts` plus our own `Hide` (§8) | FMG `FMG/UI/Window.lua:303-306`; CUR `CUR/UI/Skin.lua:292-303`, `CUR/UI/Album.lua:175-177` | VERIFIED |
| Corner red buttons | `RedButton-Condense/-Expand/-Exit` (18×19) via `UIPanelHideButtonNoScripts` (`SharedUIPanelTemplates.xml:141`) and `MaximizeMinimizeButtonFrameTemplate` (`:1070`) | `:193` | Collapse and expand | CUR `S.RedButton` `CUR/UI/Skin.lua:305-341`; FMG fold arrow `FMG/UI/Window.lua:309-329,1659-1662` | VERIFIED |
| `PanelResizeButtonTemplate` | `SharedUIPanelTemplates.xml:1642-1652` (chat size-grabber art); `PanelResizeButtonMixin:Init(target, minW, minH, maxW, maxH)` (`Mainline/SharedUIPanelTemplates.lua:1637`) | `:193`, `:190` | Resize grip | — | VERIFIED |
| `PanelTabButtonTemplate`, `PanelTopTabButtonTemplate` | `SharedUIPanelTemplates.xml:932,1006` (`uiframe-tab-*`, `uiframe-activetab-*`); `PanelTemplates_SetNumTabs`/`_SetTab` (`Mainline/SharedUIPanelTemplates.lua:542,441`) | `:193` | Bottom and top tabs | CUR bottom tabs fall back to `PanelTabButtonTemplate` in Forever (`CUR/UI/Merchant.lua:775-776`); top tabs use `PanelTopTabButtonTemplate` (`CUR/UI/Market.lua:1425-1430`) | VERIFIED (branch INFERRED) |
| `LargeSideTabButtonTemplate` | `SharedUIPanelTemplates.xml:1008` (`common-sidetab`); Forever moves the icon left because its tab art has more space on the right (`Camelot/SharedUIPanelTemplates.lua:11-14`) | `:193`, `:191` | Right-edge icon tabs (Legacy: `Blizzard_LegacySystem/Blizzard_LegacySystemTemplates.xml:4`) | CUR `S.SideTab` `CUR/UI/Skin.lua:168-185` | VERIFIED |
| `TabSystemTemplate`, `TabSystemButtonTemplate`, `TabSystemOwnerTemplate` | `Blizzard_SharedXML/Shared/TabSystem/TabSystemTemplates.xml:144,123`; `TabSystemOwner.xml:3`; square mode uses `spellbook-Tab-Frame-C60` (`TabSystemTemplates.lua:93-111`) | `:132-134` | Tabs over a page (Forever's talent frame `Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.xml:89,345`) | — | VERIFIED |
| ScrollBox list and grid | `WowScrollBoxList`/`WowScrollBox` (`Shared/Scroll/ScrollTemplates.xml:4,12`); `MinimalScrollBar` (`MinimalScrollBar.xml:15`); `WowTrimScrollBar` (`TrimScrollBar.xml:25`); `ScrollUtil.InitScrollBoxListWithScrollBar` (`ScrollUtil.lua:137`); `CreateScrollBoxListLinearView` (`ScrollBoxLinearView.lua:246`); `CreateScrollBoxListGridView` (`ScrollBoxGridView.lua:103`); `CreateDataProvider` (`Blizzard_SharedXML/DataProvider.lua:277`) | `:116-122` | Journal lists and grids | — | VERIFIED |
| `UIPanelScrollFrameTemplate` | `Blizzard_SharedXML/SecureScrollTemplates.xml:44` | `:185` | Legacy scroll frame | FMG options `FMG/UI/OptionsView.lua:187` | VERIFIED |
| `ColoredProgressBarTemplate` | `Blizzard_SharedXML/Camelot/ProgressBars/ColoredProgressBar.xml:3-48` (67×29; `common-stat-bar-*`; text `GameFontHighlight`); `ColorType` Red/Green/Blue/White and `SetFillPercent` (`ColoredProgressBar.lua:3-47`) | `:204-205` (camelot only) | Forever's panel progress bar; its reputation bars inherit it (`Blizzard_UIPanels_Game/Camelot/ReputationFrame.xml:56`) | CUR `S.Bar` `CUR/UI/Skin.lua:645-684` | VERIFIED |
| XP-style `StatusBar` | Atlases `UI-HUD-ExperienceBar-*` (`Blizzard_StatusTrackingBar/Mainline/StatusTrackingBarTemplate.xml:20,28,52`; `StatusTrackingBar.xml:7`; `ExpBarOverrides.lua:2-6`); Forever draws 20 segments (`Camelot/StatusTrackingBarConstants.lua:4`) | `Blizzard_StatusTrackingBar.toc:7,9,28` (no LoadOnDemand) | Keeper XP bar, rested overlay | FMG uses the XP fill (`FMG/Games/PegCraft/PegCraft.lua:105`) | VERIFIED |
| `LegacyProgressBarTemplate` | `Blizzard_LegacySystem/Blizzard_LegacySystemTemplates.xml:88-100` (`Legacy-Progressbar-Fill/-Frame`; `NumberFontNormal` text) | `Blizzard_LegacySystem.toc:2` (`LoadOnDemand: 1`) | Reward-track bar: copy the atlases, not the template (§8) | — | VERIFIED (LOD) |
| Dropdown and context menu | `WowStyle1DropdownTemplate` (`Blizzard_Menu/Mainline/MenuTemplates.xml:3`), `WowStyle1FilterDropdownTemplate` (`:66`); `DropdownButtonMixin:SetupMenu` (`Blizzard_Menu/DropdownButton.lua:237`); `MenuUtil.CreateContextMenu` (`Blizzard_Menu/MenuUtil.lua:151`); Forever adds gamepad focus (`Blizzard_Menu/Camelot/Menu.xml:3,23-26`) | `Blizzard_Menu.toc:15,19-22` | Pickers and right-click menus | CUR `CUR/UI/Skin.lua:560-640`; FMG `FMG/UI/OptionsView.lua:11` | VERIFIED |
| Checkbox and radio | `UICheckButtonTemplate`, `CheckboxWithLabelTemplate`, `UIRadioButtonTemplate` (`Blizzard_SharedXML/Shared/Button/CheckButtonTemplates.xml:50,78,4`) | `Blizzard_SharedXML.toc:70` | Toggles | CUR `CUR/UI/Skin.lua:512-557`; FMG `FMG/UI/OptionsView.lua:93` | VERIFIED |
| EditBox | `InputBoxTemplate`, `InputBoxInstructionsTemplate`, `SearchBoxTemplate` (`Shared/InputBox/InputBoxTemplates.xml:70,180,209`) | `:213` | Search the journal; name a fish | CUR `CUR/UI/Market.lua:1453-1455` | VERIFIED |
| Sliders | `MinimalSliderWithSteppersTemplate`, `MinimalSliderTemplate` (`Shared/Slider/MinimalSlider.xml:34,3`); `UISliderTemplate` (`SharedUIPanelTemplates.xml:330`) | `:98`, `:193` | Volume, scale | CUR uses the deprecated `OptionsSliderTemplate` (`CUR/UI/Options.lua:369`) | VERIFIED |
| Settings panel | `Settings.RegisterVerticalLayoutCategory` (`Blizzard_Settings_Shared/Blizzard_Settings.lua:154`), `RegisterAddOnSetting` (`:174`), `CreateCheckbox`/`CreateSlider`/`CreateDropdown` (`:388,404,410`), `RegisterAddOnCategory` (`:134`), `RegisterCanvasLayoutCategory` (`:162`); Blizzard's own how-to `Blizzard_ImplementationReadme.lua:43-148` | `Blizzard_Settings_Shared.toc:14` (no LoadOnDemand) | The vertical layout gives a fully native page; a canvas page holds our own widgets | Both register a canvas page (`FMG/UI/Settings.lua:86-89`; `CUR/UI/Options.lua:806-834`) | VERIFIED |
| `Settings.OpenToCategory` | Calls `C_SettingsUtil.OpenSettingsPanel` (`Blizzard_Settings.lua:144-146`), which is flagged `HasRestrictions` and `AllowedWhenUntainted` (`Blizzard_APIDocumentationGenerated/SettingsUtilDocumentation.lua:15-18`) | — | Open options from a click only | FMG `FMG/Main.lua:301-302`; CUR `CUR/UI/Options.lua:825-834` | VERIFIED (restriction details need a probe) |
| `UIDropDownMenuTemplate` | `Blizzard_SharedXML/Mainline/UIDropDownMenuTemplates.xml:146` | `:218` | Legacy menus; Blizzard's own UI moved to `Blizzard_Menu` | Neither exemplar uses it | VERIFIED (avoid: INFERRED) |

## 3. Fonts and colours (b)

All font objects below are in DUMP (454 font objects at login). **VERIFIED**

| Font object | Family, size, colour | Defined at (`UI/Blizzard_Fonts_Shared/`) | Blizzard use | For us |
|---|---|---|---|---|
| `GameFontNormal` | `SystemFont_Shadow_Med1` (FRIZQT__ 12, 1,-1 shadow; other files for ko/zh/ru), `NORMAL_FONT_COLOR` | `Shared/FontStyles.xml:50-52`; `Shared/Fonts.xml:275-290` | Window titles (`SharedUIPanelTemplates.xml:608`) | Titles, labels |
| `GameFontHighlight` | as above, white | `Shared/FontStyles.xml:62` | Bar text (`ColoredProgressBar.xml:36`) | Values, body text |
| `GameFontNormalSmall` / `GameFontHighlightSmall` | `SystemFont_Shadow_Small`, gold / white | `Shared/FontStyles.xml:56,92` | Collection count label and number (`Blizzard_Collections/Shared/Blizzard_CollectionTemplates.xml:38-55`) | Count wells, captions |
| `GameFontDisable` | grey | `Shared/FontStyles.xml:86` | The red panel button's text set: gold, white on hover, grey when disabled (`UI/Blizzard_SharedXML/SecureUIPanelTemplates.xml:82-84`) | Locked items |
| `GameFontNormalLarge` / `GameFontNormalHuge` / `GameFontNormalHuge3` | `SystemFont_Shadow_Large` / `_Huge1` / `_Huge3` | `Shared/FontStyles.xml:172,212,302` | Toast titles and subtitles (`Blizzard_FrameXML/EventToastManager.xml:119,150,473,1308`) | Section heads |
| `GameFontNormalMed3` / `GameFontHighlightMedium` | `SystemFont_Shadow_Med3` | `Shared/FontStyles.xml:278,260` | Item name on the loot toast (`Blizzard_FrameXML/Mainline/AlertFrameSystems.xml:1010`; label `GameFontNormal` `:1004`); Legacy reward names (`Blizzard_LegacyRewardTrack.xml:60`) | Fish name on toasts |
| `Game32Font_Shadow2` | 32 px with shadow | `Shared/Fonts.xml:1604` | Big point counts: talent currency (`Blizzard_ClassTalentsFrame.xml:28`), Legacy points (`Blizzard_LegacyRewardTrack.xml:95`) | Unspent talent points, level number |
| `GameFont_Gigantic` | very large | `Shared/GameFonts.xml:1637` | Event-toast titles, which include level-up (`EventToastManager.xml:442,461,498`) | Level-up banner |
| `Fancy12Font` … `Fancy48Font` | MORPHEUS for Roman text, other files per alphabet | `Shared/GameFonts.xml:1146-1160` (Fancy16) | Decorative titles (`EventToastManager.xml:222` uses `Fancy30Font`) | Journal page heads, Legend names |
| `QuestFont` / `QuestTitleFont` | black on parchment | `Shared/FontStyles.xml:42-48` | Quest and parchment text | Codex lore pages |
| `NumberFontNormal`, `TextStatusBarText` | outlined numbers | `Shared/FontStyles.xml:389`; `Mainline/GameFontStyles.xml:69` | Numbers on bars and icons (`Blizzard_LegacySystemTemplates.xml:98`) | Stack counts, bar text |
| `SystemFont_Shadow_Large`, `DestinyFontHuge` | large label; event title | `Shared/Fonts.xml:597`; `Shared/GameFonts.xml:1451` | Toast subtitles (`EventToastManager.xml:114,362`) | Banner subtitle |

| Colour (DB2 GlobalColor row) | Value | Use | Tag |
|---|---|---|---|
| `NORMAL_FONT_COLOR` (ID 1) | #FFD200 (1, 0.824, 0) | Gold titles and labels; both exemplars use (1, 0.82, 0) (`CUR/UI/Skin.lua:11`; `FMG/UI/Media.lua:130`) | VERIFIED |
| `HIGHLIGHT_FONT_COLOR` / `WHITE_FONT_COLOR` (3 / 2) | #FFFFFF | Values, highlighted text | VERIFIED |
| `GRAY_FONT_COLOR` / `DISABLED_FONT_COLOR` (9 / 17) | #808080 | Disabled, hints | VERIFIED |
| `GREEN_FONT_COLOR` / `RED_FONT_COLOR` (8 / 4) | #19FF19 / #FF2020 | Can-do / error | VERIFIED |
| `YELLOW_FONT_COLOR`, `LIGHTYELLOW_FONT_COLOR`, `ORANGE_FONT_COLOR` (10 / 11 / 13) | #FFFF00, #FFFF99, #FF8040 | Talent "maxed", flavour, warnings | VERIFIED |
| `BRIGHTBLUE_FONT_COLOR`, `ACCOUNT_WIDE_FONT_COLOR` (19 / 270) | #66BBFF, #00CCFF | Links; "account-wide" tags (our tank is account-wide) | VERIFIED |
| `PARCHMENT_MATERIAL_TEXT_COLOR` / `…TITLETEXT…` (160 / 161) | #2E1F0F / #000000 | Text on parchment pages (`UI/Blizzard_Colors/Shared/ColorConstants.lua:1-20` maps material to colour) | VERIFIED |
| Item quality | read at run time: `ColorManager.GetColorDataForItemQuality(q)` / `ITEM_QUALITY_COLORS[q]`, built from `C_ColorOverrides.GetColorForQuality` (`UI/Blizzard_Colors/Mainline/ColorManager.lua:19-26,52-60`); event `COLOR_OVERRIDE_UPDATED` (`Blizzard_APIDocumentationGenerated/ColorOverridesDocumentation.lua:85-88`) | Our rarity tiers, mapped onto `Enum.ItemQuality`, so colour-blind overrides apply | VERIFIED (mapping INFERRED) |
| Talent node state colours (Forever override) | `YELLOW` normal/maxed, `GREEN` selectable, `DISABLED` gated/locked, `RED` refund-invalid/error | Our talent tree uses the same rule (`UI/Blizzard_SharedTalentUI/Camelot/Blizzard_SharedTalentOverrides.lua:1-16`) | VERIFIED |

## 4. Atlases for an aquarium and progression UI (c)

Every name below has a DB2 71139 element **and** member row (size = smallest member). "Forever-only" = absent from the retail 12.1.7 and Classic Era 1.15.9 element tables (`SC/atlas_check.tsv`). Use the exact casing shown; it is DB2's.

| Group | Atlas (size) | Blizzard user in Forever / evidence | Use for us | Tag |
|---|---|---|---|---|
| Fishing | `Profession-overview-card-generic-Fishing` (225×275, Forever-only member `…-c60`) | `UI/Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBookTemplates.xml:262` | Fishing header card | VERIFIED |
| Fishing | `worldquest-icon-fishing` (13×13) | `UI/Blizzard_FrameXMLBase/Constants.lua:18` | Inline glyph | VERIFIED |
| Fishing | `QuestBG-fishing` (299×407), `Professions-Recipe-Background-Fishing` (675×548), `Fishing-Hole` (32×32) | no Forever user (`wow-assets.md` §4.2) | Backdrop candidates | VERIFIED exists; render needs client probe |
| Window | `UI-Frame-PortraitMetal-CornerTopLeft`, `UI-Frame-Metal-CornerTopLeft` (150×150), `_UI-Frame-Metal-EdgeTop`, `!UI-Frame-Metal-EdgeLeft`, `UI-Frame-Metal-CornerBottomLeft` (64×64) | `Mainline/NineSliceLayouts.lua:17-55`; Forever offsets `Camelot/NineSliceLayoutOverrides.lua:2-25` | Comes free with the templates | VERIFIED |
| Window | `UI-Frame-DiamondMetal-CornerTopLeft` (128×128) | `NineSliceLayouts.lua:157-166` (`Dialog`) | Popups | VERIFIED |
| Window | `UI-Frame-InnerTopLeft` (6×6), `_UI-Frame-TopTileStreaks` (256×43) | `NineSliceLayouts.lua:81-90`; `SharedUIPanelTemplates.xml:539,635` | Inset edge, top streaks | VERIFIED |
| Pages | `collections-background-tile` (256×256), `collections-background-shadow-large` (145×147), `-shadow-small` (13×13), `collections-background-corner` (90×67), `_collections-background-line` (512×4) | `SharedCollectionTemplates.xml:56-110`; FMG inner shadows `FMG/UI/Window.lua:113-144,190-198` | Journal and tank-wall ground | VERIFIED |
| Pages | `Options_HorizontalDivider` (630×1), `common-framedivider` (11×50, Forever-only) | CUR `CUR/UI/Skin.lua:249-258` (`Options_HorizontalDivider`); FMG `FMG/UI/Window.lua:784-788` (`common-framedivider`) | Dividers | VERIFIED |
| Tabs | `common-sidetab` / `-selected` (45×60), `uiframe-tab-left` (35×36), `uiframe-activetab-left` (35×42), `spellbook-Tab-Frame-C60` (43×38, Forever-only) | `SharedUIPanelTemplates.xml:932-1016`; `TabSystemTemplates.lua:109-111` | Tabs | VERIFIED |
| Lists | `PetList-ButtonBackground` / `-ButtonSelect` / `-ButtonHighlight` (209×46) | CUR `CUR/UI/Skin.lua:486-510` | Journal rows | VERIFIED |
| XP | `UI-HUD-ExperienceBar-Frame` (571×17), `-Background` (563×9), `-Fill-Experience`, `-Fill-Rested`, `-Fill-Reputation-Faction-Green` (563×9), `UI-HUD-ExperienceBar-Divider` (4×7) | `StatusTrackingBar.xml:7`; `StatusTrackingBarTemplate.xml:20,52`; `ExpBarOverrides.lua:2,6`; `ReputationBarOverrides.lua:9-12` | Keeper XP bar with rested overlay | VERIFIED |
| XP FX | `UI-HUD-ExperienceBar-Flare-XP-2x-Flipbook` (456×140), `-Fill-Experience-2x-Flipbook` (1128×630), `XPBarAnim-OrangeGain` (64×8) | `ExpBarOverrides.lua:3-4`; `StatusTrackingBarTemplate.xml:28` | XP gain and level-up fill | VERIFIED |
| Bars | `common-stat-bar-BG` (67×29), `common-stat-bar-green` / `-blue` (240×15), `common-stat-bar-Mask` (all Forever-only) | `ColoredProgressBar.xml:16-33`; `ColoredProgressBar.lua:38-47` | Goal and capacity bars | VERIFIED |
| Bars | `Legacy-Progressbar-BG` / `-Fill` (117×12), `-Frame` (131×26) (Forever-only) | `Blizzard_LegacySystemTemplates.xml:88-114` | Reward-track bar | VERIFIED |
| Level-up | `LevelUp-Shadow-Upper` (326×103), `LevelUp-Bar-Gold` (418×7), `LevelUp-Glow-Gold` (224×115), `LevelUp-Shadow-Lower` (284×296), `LevelUp-Dot-Gold` (21×22) | `EventToastManager.xml:572-718`; white-line variant `EventToastManager.lua:202-210` | Keeper level-up banner, rebuilt in our own frame | VERIFIED (rebuild INFERRED) |
| Toasts | `LootToast-MoreAwesome` (276×96), `LootToast-LessAwesome` (276×80), `LegendaryToast-background` (302×119), `loottoast-bg-alliance` (278×98) | LootWon variants `Mainline/AlertFrameSystems.lua:455-456` (template `AlertFrameSystems.xml:953`); legendary toast `AlertFrameSystems.xml:2474-2486`; FMG `FMG/Games/PegCraft/Trinkets.lua:278-281` | Catch toast (rare / ordinary / Legend) | VERIFIED |
| Toasts | `loottoast-itemborder-gold` / `-green` / `-blue` / `-purple` / `-orange` (58×58), `loottoast-glow` (285×105), `loottoast-sheen` (171×75), `LegendaryToast-particles1` (124×170), `LegendaryToast-OrangeStarglow` (200×202) | FMG `Trinkets.lua:283-286,457-480`; CUR `CUR/UI/Toast.lua:52,85` | Rarity border, glow, sweep | VERIFIED |
| Toasts | `UI-Achievement-Alert-Background` (310×101), `UI-Achievement-IconFrame` (74×74), `UI-Achievement-Shield-1` (63×56), `UI-Achievement-Alert-Glow-glow` (400×171), `-Glow-shine` (67×85) | Achievement alert `Mainline/AlertFrameSystems.xml:173-195`, `.lua:362`; CUR `CUR/UI/Toast.lua:101-158` | Feat-earned toast | VERIFIED |
| Goals | `Legacy-Challenge-Cards` (484×120), `Legacy-Challenge-Cards-Ribbon-Brown` (479×46), `Legacy-Challenge-BG` (813×510) (Forever-only) | `Blizzard_LegacySystemTemplates.xml:158-199`; `Blizzard_LegacyChallenges.xml:41` | Feats list (Tidemarks fold into Feats: `brief.md#decided-lean-ups-2026-12-01`) | VERIFIED |
| Goals | `bonusobjectives-title-bg` (418×76), `bonusobjectives-bar-glow` (205×31), `-bar-starburst` (36×36), `-bar-sheen` (97×44), `worldquest-tracker-checkmark` (40×35), `ChallengeMode-Chest` (175×130), `BonusChest-OrangeGlow-Wide` (244×64), `AutoQuest-badgeborder` (44×45), `QuestTurnin` (32×32) | FMG weekly quests `FMG/Games/PegCraft/Quests.lua:224,305-312,395-410` and cache `:560-612` | Weekly orders and goal claims | VERIFIED |
| Talents | `Talents-Background-c60` (605×701), `Talents-inner-frame-c60` (170×170), `Talents-Main-Ring-c60` (55×55), `Talents-Main-Ring-Box-c60` (24×20), `Talents-Square-Box-c60` (125×45), `Talents-small-divider-c60` (355×64), `Talents-Checkmark-c60`, `Talents-lock-c60` (all Forever-only) | `Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.xml:8,65-80,177,314-337`; `…/Blizzard_ClassTalentsFrame.lua:6-7` | Talent page frame, header rings, unspent-points box | VERIFIED |
| Talents | `talents-node-square-yellow` / `-green` / `-gray` / `-locked` / `-red` (80×80), `talents-node-circle-yellow` (50×50), `talents-node-square-greenglow` (168×168), `talents-arrow-head-gray` (28×24) | `UI/Blizzard_SharedTalentUI/Blizzard_TalentButtonArt.lua:10-34` | Talent nodes and edges | VERIFIED |
| Talents | `Legacy-Tree-Frame-background` (813×510), `Legacy-Tree-Frame-Card` (127×93), `Legacy-Tree-Frame-Points-Bar` (187×37), `Legacy-Tree-Frame-level-circle` (64×64), `UI-Legacy-Points-icon-c60` (50×73) (Forever-only) | `Blizzard_LegacyTree.xml:20,130,277,306`; `Blizzard_LegacySystemTemplates.xml:20` | Account-wide tree page | VERIFIED |
| Reward track | `Legacy-Rewards-Tracker-background` (813×510), `Legacy-Rewards-Tracker-Icon` (108×155) (Forever-only); cards use `RenownLevelMixin` | `Blizzard_LegacyRewardTrack.xml:4,82,90` | Keeper level track with rewards (pick-1-of-3 only at milestones: `brief.md#decided-lean-ups-2026-12-01`) | VERIFIED |
| Reputation | Forever rep bar = `ColoredProgressBarTemplate` with `Interface\Common\ReputationStar` (838818); `ParagonReputation_Bag` (15×18) | `Blizzard_UIPanels_Game/Camelot/ReputationFrame.xml:56-117` | Faction-style standing bars | VERIFIED |
| Collections | `CollectionsCountTemplate` = `InsetFrameTemplate3`, 130×20, gold small label plus white small count (LOD: `Blizzard_Collections.toc:3,19`) | `Blizzard_Collections/Shared/Blizzard_CollectionTemplates.xml:38-55` | "Fish N/M" count well | VERIFIED (LOD) |
| Model view | `Interface\PetBattles\MountJournal-BG` (651761) + `ShadowOverlayTemplate` + `ModelScene` | `Blizzard_Collections/Mainline/Blizzard_MountCollection.xml:435,452,509` | How Blizzard frames 3D in a panel | VERIFIED |
| Journal | The Encounter Journal does **not** load in Forever (`Blizzard_EncounterJournal.toc:7` `standard, classic`); third-party `ForeverDungeonJournal` is in DUMP's addon list | — | Do not model on the EJ | VERIFIED (TOC) / INFERRED (runtime, LOD) |
| Parchment | `QuestBG-Parchment` (299×407), `QuestLog-main-background` (307×510), `UI-Frame-Neutral-CardParchmentWider` (515×438), `QuestLog-frame-devider` (93×15), `QuestLog-icon-checkmark-yellow` (17×14) | Forever quest frame `Blizzard_UIPanels_Game/Mainline/QuestFrameTemplates.xml:10` (TOC `:87`), books `Mainline/ItemTextFrame.xml:14`; others `wow-assets.md` §4.2 | Codex lore pages; trip summary | VERIFIED |
| Glow | `UI-HUD-ActionBar-Proc-Loop-Flipbook` (333×400), `OBJFX_StarBurst` (64×64), `newplayertutorial-yellowglow-redbutton-left` (50×98, plus `-middle`, `-right`) | GlowingBars (`wow-assets.md` §4.2); FMG `Trinkets.lua:464`; Legacy tree button glow `Blizzard_LegacyTree.xml:160-170` | "Ready to claim" glow, burst | VERIFIED |
| Shine | `AnimatedShineTemplate` (`UI/Blizzard_AnimatedShine/Shared/AnimatedShine.xml:3`, `:Start(r,g,b)` `AnimatedShine.lua:17`); `GlowEmitterFactory` (`UI/Blizzard_FrameEffects/GlowEmitter.lua:28-49`) | both present in DUMP | Sparkle on new fish | VERIFIED |
| Quality | `auctionhouse-itemicon-border-<quality>` (136×136), `bags-glow-<quality>` (39×39), `Professions-Slot-Frame-<tier>` (40×40) | `UI/Blizzard_Colors/Mainline/ColorConstants.lua:32-60` | Rarity frame and glow | VERIFIED |
| Masks, icons | `UI-Frame-IconMask` (64×64), `CircleMask` (64×64), `Interface\CharacterFrame\TempPortraitAlphaMask` (130924), `Interface\Common\WhiteIconFrame` (651080) | `Blizzard_LegacySystemTemplates.xml:49`; `SharedUIPanelTemplates.xml:587`; CUR `CUR/UI/Toast.lua:53` | Round fish icons; tintable frame | VERIFIED |

Avoid "c60" names that have no member row. Example: `Profession-overview-card-generic-Fishing-c60` and `Profession-background-card-Fishing-c60` are element-only, and Blizzard calls the plain name. They may draw nothing (INFERRED; needs client probe).

## 5. Sounds (d)

Names and values are from `UI/Blizzard_SharedXML/Mainline/SoundKitConstants.lua`, the only constants file Forever loads (`Blizzard_SharedXML.toc:163-164`). Every kit listed has a DB2 SoundKit row. **VERIFIED**

| Moment | SOUNDKIT = kit (line) | Blizzard use in Forever | Exemplar use |
|---|---|---|---|
| Open / close a main window | `IG_CHARACTER_INFO_OPEN` 839 / `_CLOSE` 840 (`:36-37`) | `Blizzard_LegacySystem.lua:23,54` | FMG `FMG/UI/Window.lua:379-392` |
| Switch tab | `IG_CHARACTER_INFO_TAB` 841 (`:38`) | `Blizzard_LegacyTree.lua:273` | NeedRoll (`wow-assets.md` §8) |
| Button click | `IG_MAINMENU_OPTION` 852 (`:44`) | — | FMG click table `FMG/UI/Widgets.lua:100-113` |
| Checkbox on / off | `IG_MAINMENU_OPTION_CHECKBOX_ON` 856 / `_OFF` 857 (`:48-49`) | `Blizzard_LegacyChallengeButton.lua:227` | FMG `Widgets.lua:104-105`; CUR click = 856 (`CUR/Core.lua:127`) |
| List select | `U_CHAT_SCROLL_BUTTON` 1115 (`:68`) | — | FMG `Widgets.lua:103` |
| Book or journal open / close | `IG_SPELLBOOK_OPEN` 829 / `_CLOSE` 830 (`:30-31`) | — | CUR `CUR/Core.lua:129-130` |
| Page turn | `IG_ABILITY_PAGE_TURN` 836 (`:34`) | — | CUR `CUR/Core.lua:128` |
| Goal or quest done | `IG_QUEST_LIST_COMPLETE` 878 (`:63`); `UI_WORLDQUEST_COMPLETE` 73277 (`:243`) | `Mainline/AlertFrameSystems.lua:1096` (73277) | CUR `CUR/Core.lua:113` |
| Level-up | kit **888** (LevelUp.ogg, file 567431; no SOUNDKIT name in Forever) | — | CUR `CUR/Core.lua:114,125-126`; FMG plays file 567431 first (`FMG/UI/EndScreen.lua:21`) |
| Rare and Legend toasts | `UI_EPICLOOT_TOAST` 31578 (`:120`); `UI_LEGENDARY_LOOT_TOAST` 63971 (`:235`) | `AlertFrameSystems.lua:614,1151` | CUR `CUR/Core.lua:125-126` |
| Ordinary / upgraded loot toast | `UI_RAID_LOOT_TOAST_LESSER_ITEM_WON` 51402 (`:209`); `UI_WARFORGED_ITEM_LOOT_TOAST` 51561 (`:210`) | `AlertFrameSystems.lua:455-456` | CUR titan fanfare lists 51561 first (`CUR/Core.lua:83`) |
| Currency / coins | `LOOT_WINDOW_COIN_SOUND` 120 (`:3`) | — | CUR `CUR/Core.lua:119`; FMG `EndScreen.lua:30` |
| Reward unwrap / claim | `UI_STORE_UNWRAP` 64329 (`:236`) | — | CUR `CUR/Core.lua:55,118` |
| Talent spend / refund / commit | `UI_CLASS_TALENT_NODE_SPEND` 207765 / `_REFUND` 207762 / `_SPEND_MAJOR` 207763 (`:590-592`) | `Blizzard_LegacyTree.xml:100-102` | — |
| Talent window | `UI_CLASS_TALENT_OPEN_WINDOW` 207757 / `_CLOSE_WINDOW` 207758 (`:586-587`) | — | — |
| Reward track | `UI_MAJOR_FACTION_RENOWN_OPEN_WINDOW` 175320 / `_CLOSE_WINDOW` 175321; slide start/loop/stop 175322 / 175328 / 213210 (`:548-552`) | — | — |
| Feats window | `ACHIEVEMENT_MENU_OPEN` 13832 / `_CLOSE` 13833 (`:97-98`) | — | — |
| Fish reeled in | `FISHING_REEL_IN` 3407 | `wow-assets.md` §8 (`Mainline/LootFrame.lua:139`) | — |
| **Missing in Forever** | Kit 12891 (retail achievement fanfare) has no SoundKit row. `SOUNDKIT.LEVELUP` and `SOUNDKIT.IG_QUEST_FAILED` are not defined, so they are `nil` | — | FMG names both as fallbacks (`EndScreen.lua:21,28`); CUR lists 12891 first, then falls back (`CUR/Core.lua:112`) |

## 6. How Peg'gul and Curator build their look (e)

Ideas only. "Forever branch" = what runs in Forever given §2's load results (INFERRED unless stated).

| Pattern | Peg'gul (FMG) | Curator (CUR) | Blizzard art or own media | Tag |
|---|---|---|---|---|
| Probe, then fall back | Atlas check cached per name (`FMG/UI/Media.lua:67-76`); file check via `GetFileIDFromPath` (`:50-65`); template check via `C_XMLUtil.GetTemplateInfo` (`FMG/UI/Widgets.lua:117-120`) | `S.Has`, `S.Make`, `S.HasAtlas`, `S.Atlas`, all cached and wrapped in `pcall` (`CUR/UI/Skin.lua:20-64`); the file comment states the goal: the client's own templates and art, older art where missing (`:5-8`) | Blizzard | VERIFIED |
| Detecting Forever | The presence of `heavybronze-frame-basic` means Forever's bronze art. On retail, silver art is tinted bronze (`FMG/UI/Media.lua:78-89`; `FMG/UI/Border.lua:19-25`) | — | Blizzard | LEAD (author's comment on the reskin) |
| Window chrome | In Forever, hand-drawn `UI-Frame-Metal-*` nine-slice at 0.8 scale over a dark ground (`FMG/UI/Window.lua:157-167`; `FMG/UI/Border.lua:33-131`), with Collections-style inner shadows (`Window.lua:113-144,190-198`). `NineSliceUtil` `ButtonFrameTemplateNoPortrait` is the other-client path (`:168-178`) | `PortraitFrameTemplate` with a portrait icon, `UISpecialFrames`, a drag strip, right-edge side tabs and a `CollectionsBackgroundTemplate` body (`CUR/UI/Album.lua:160-199,325-329`); `ButtonFrameTemplate` for NPC-side panels (`CUR/UI/Merchant.lua:798-802`) | Blizzard | VERIFIED (branch INFERRED) |
| Title band and drag | The title band is the drag strip; every band button centres on the close button's line; the position is saved on drop (`FMG/UI/Window.lua:57-67,297-345`) | `S.DragBar`: 22 px from after the portrait to before the close button (`CUR/UI/Skin.lua:149-166`) | — | VERIFIED |
| Close button | `UIPanelCloseButtonNoScripts` with its own click handler: play a sound, then `Hide` (`FMG/UI/Window.lua:303-306`) | `NoScripts` preferred (`CUR/UI/Skin.lua:292-303`); the template's X is re-scripted to `Hide` (`CUR/UI/Album.lua:175-177`) | Blizzard | VERIFIED |
| Buttons | `MainMenuFrameButtonTemplate` in Forever, gold / white / grey fonts (`FMG/UI/Widgets.lua:115-133`). Band buttons are cut from `128-RedButton-*` (`FMG/UI/Window.lua:201-295`) | `UIPanelButtonTemplate` (`CUR/UI/Skin.lua:263-290`); corner `RedButton-*` (`:305-341`); spellbook page arrows with hold-to-repeat (`:343-484`) | Blizzard | VERIFIED |
| Tabs | — | Right-edge `LargeSideTabButtonTemplate` (`CUR/UI/Skin.lua:168-213`). Bottom tabs try `CharacterFrameTabButtonTemplate`, which is absent in Forever, then `PanelTabButtonTemplate` (`CUR/UI/Merchant.lua:772-779`) | Blizzard | VERIFIED (branch INFERRED) |
| Lists and pages | Pager arrows from the spellbook (`FMG/UI/Widgets.lua:191-200`) | `PetList-Button*` rows (`CUR/UI/Skin.lua:486-510`); "Page 1/3" pager (`:466-484`) | Blizzard | VERIFIED |
| Progress bars | Weekly quest bar: gold fill, green when full, with `bonusobjectives-*` glow, starburst and sheen, and a world-quest checkmark (`FMG/Games/PegCraft/Quests.lua:305-312,395-410`) | `ColoredProgressBarTemplate` (`CUR/UI/Skin.lua:645-684`); thin bar with the achievement progress border (`:686-721`) | Blizzard | VERIFIED |
| Toasts | Trinket reveal on loot-toast art, with rarity borders and Legend particles. Beats: pop, slam, words, sheen, then fly to the socket (`FMG/Games/PegCraft/Trinkets.lua:261-286`) | Loot toast 276×96 and achievement banner 300×101, rebuilt with Blizzard atlases and fonts. Held 4.05 s, then a 1.5 s fade; its comment says this copies the game's alert timing (LEAD). One at a time, queued (`CUR/UI/Toast.lua:9-158`) | Blizzard (CUR's trophy toast `:161-265` is own media) | VERIFIED |
| Etiquette | Right clicks pass through to the world; mouse setters are deferred until combat ends (`FMG/UI/Window.lua:79-102`); the keyboard stays with the character (`:375`) | Pop-ups wait out combat, StaticPopups and game windows (quest, gossip, merchant…). Scale option 0.6-1.5 (`CUR/UI/Toast.lua:267-330,280`). Toast strata `FULLSCREEN_DIALOG` (`:471`) | — | VERIFIED |
| Level-up and big moments | End screen: darken, title drop, count-up with coin ticks, level-up sound on a record; a click hurries it (`FMG/UI/EndScreen.lua:3-33`) | Full-screen level-up on own media (rays, emblem), with game sounds; a click or Escape continues (`CUR/UI/LevelUp.lua:7-35`; `CUR/Core.lua:112-126`) | Own media plus Blizzard sounds | VERIFIED |
| Tooltips | `GameTooltip`, gold title, white body, grey hint lines (`FMG/UI/Widgets.lua:46-55`; `FMG/MinimapButton.lua:47-50`) | Title with version in a double line, coloured status lines, grey click hints (`CUR/UI/Minimap.lua:106-203`) | Blizzard | VERIFIED |
| Minimap entry | LibDataBroker launcher drawn by embedded LibDBIcon-1.0, so minimap-skin addons can reshape it (`FMG/MinimapButton.lua:3-59`; `FMG/FlightMinigames.toc:10-13`) | Hand-made 31×31: `UI-Minimap-Background`, `MiniMap-TrackingBorder`, zoom-button highlight, claim badge (`CUR/UI/Minimap.lua:50-78`); plus `AddonCompartmentFunc` (`CUR/Curator.toc:21`); Forever has `AddonCompartmentFrame` (`UI/Blizzard_Minimap/Mainline/Minimap.lua:462-474`; DUMP) | Blizzard textures | VERIFIED |
| Sounds | SOUNDKIT click table with mute (`FMG/UI/Widgets.lua:100-113`). End screen tries FileDataIDs, then kits (`FMG/UI/EndScreen.lua:17-33`) | Kit lists with fallbacks, game sounds only (`CUR/Core.lua:52-145`, the rule at `:80-81`), mute (`:151-153`) | Blizzard | VERIFIED |
| Fonts | Own `CreateFont` on `Fonts\FRIZQT__.TTF` with OUTLINE (`FMG/UI/Media.lua:9,127-155`) | Font objects (`CUR/UI/Skin.lua:66-93`); font file taken from `GameFontNormal` (`CUR/Core.lua:275-279`); MORPHEUS only for Latin locales (`CUR/UI/Card.lua:3840-3858`) | — | VERIFIED |
| Settings | One option list feeds both the in-window options view and the Esc > Options page (`FMG/UI/Settings.lua:4-9,86-89`) | Canvas page, with a legacy fallback (`CUR/UI/Options.lua:806-834`) | Blizzard | VERIFIED |
| HUD bar | — | Booster bar docked above Blizzard's XP bar via candidate frames; Shift-drag moves it (`CUR/UI/BoosterBar.lua:9-16,87-89`) | Own media | VERIFIED |

## 7. Gap analysis: TankWindow.lua and Renderer3D.lua (f)

P1 = fix before R1 ships, P2 = with the Keeper's Path UI, P3 = polish.

| # | Ours (`AA/UI/…`) | Blizzlike target | Evidence | P | Tag |
|---|---|---|---|---|---|
| 1 | `BackdropTemplate` with `UI-DialogBox-Border` edge 24, insets 6 (`TankWindow.lua:22,128,143`) | `ButtonFrameTemplate`: the tank sits in `.Inset`, actions in the button bar. Or `PortraitFrameTemplate` with `SetPortraitToAsset` of the TOC icon (`AA/AzerothAquarium.toc:6`) | Forever's own windows (`Blizzard_LegacySystem.xml:4`); CUR `Skin.lua:124-147`. The dialog-box edge is Blizzard's popup look (§2 `Dialog`) | P1 | VERIFIED |
| 2 | Flat title strip, colour 0.06/0.05/0.03 at 0.95 alpha (`TankWindow.lua:155-158`) | No strip; the title sits on the frame art in `TitleContainer` | `SharedUIPanelTemplates.xml:600-617` | P1 | VERIFIED |
| 3 | Title anchored TOPLEFT (14,-11), left-aligned, hard-coded English (`TankWindow.lua:160-162`) | `frame:SetTitle(L.TITLE)`: centred `GameFontNormal`, localized | `PortraitFrame.lua:12`; `SharedUIPanelTemplates.xml:608-613` | P1 | VERIFIED |
| 4 | Water is a vertical gradient on the frame background (`TankWindow.lua:147-153`) | Keep the gradient as a tint only, inside a Blizzard well: Inset (or `CollectionsBackgroundTemplate`), then backdrop art, then `ShadowOverlayTemplate`, then the fish layer. Art candidates: `wow-assets.md` §4.3/§6 (loading screen 131823, `ocean_h` frames) | `Blizzard_MountCollection.xml:435,452,509`; Peg'gul also draws gradients (`FMG/UI/Media.lua:91-102`) | P2 | VERIFIED / art needs client probe |
| 5 | Count `"%d / %d fish"` in `GameFontHighlightSmall`, beside the mode button (`TankWindow.lua:172-174,242`) | Count well: `InsetFrameTemplate3` 130×20, gold label in `GameFontNormalSmall` on the left, white number in `GameFontHighlightSmall` on the right. Or a `ColoredProgressBarTemplate` for capacity. Text localized | `Blizzard_CollectionTemplates.xml:38-55` (LOD, so rebuild it from `UIPanelTemplates.xml:724`); `ColoredProgressBar.xml:3` | P2 | VERIFIED |
| 6 | `UIPanelButtonTemplate` at 60×18 in the title strip, cycling "2D/Scene/Models" (`TankWindow.lua:164-170,119`) | Title strips hold only close and min/max. The art is 22 px tall. A look switch is a setting: `Settings.CreateDropdown`, a `WowStyle1DropdownTemplate` in the button bar, or a right-click `MenuUtil.CreateContextMenu`. A bench-only switch can live in the slash command and Settings | `SecureUIPanelTemplates.xml:39-70`; `Blizzard_Settings.lua:410`; `MenuUtil.lua:151` | P2 | VERIFIED |
| 7 | `UIPanelCloseButton` at TOPRIGHT (-2,-2) (`TankWindow.lua:176-177`) | `UIPanelCloseButtonNoScripts`, or the template's `CloseButton` re-scripted to `Hide()`. The camelot default anchor (28 px at (0,3)) comes with the template | `SharedUIPanelTemplates.lua:152-164`; `UIParentPanelManager.lua:853-861,905-926`; exemplars §6 | **P1 (bug)** | VERIFIED code path; combat test is a probe |
| 8 | The whole frame drags (`TankWindow.lua:139-142`) | A `PanelDragBarTemplate` strip on the title band only, leaving the tank free for clicks (cards, feeding) | `SharedUIPanelTemplates.xml:1628`; `CUR/UI/Skin.lua:149-166`; `FMG/UI/Window.lua:331-344` | P2 | VERIFIED |
| 9 | No sound on show or hide (`TankWindow.lua:195-197`) | 839 on show, 840 on hide, behind a mute option | §5; `Blizzard_LegacySystem.lua:23,54` | P2 | VERIFIED |
| 10 | Hand-built grip with the chat size-grabber textures (`TankWindow.lua:186-193`) | Inherit `PanelResizeButtonTemplate` and call `:Init(frame, MIN_W, MIN_H, MAX_W, MAX_H)` | `SharedUIPanelTemplates.xml:1642-1652`; `.lua:1637` | P3 | VERIFIED |
| 11 | Escape via `UISpecialFrames`; strata MEDIUM, toplevel, clamped (`TankWindow.lua:133-135,145`) | Keep as is | `UIParentPanelManager.lua:21-27,1104-1116`; `Blizzard_LegacySystem.xml:4` | — | VERIFIED |
| 12 | 2D fish are raw item-icon squares, mirrored (`TankWindow.lua:202-231`) | Blizzard never shows an icon unframed: mask it (`UI-Frame-IconMask` / `TempPortraitAlphaMask`) and add a quality ring or border | `Blizzard_LegacySystemTemplates.xml:49`; `SharedUIPanelTemplates.xml:587`; §4 Quality | P3 | INFERRED |
| 13 | `Renderer3D` is a bare `ModelScene` with its own light and camera, no chrome (`Renderer3D.lua:210-237`) | Fine for a passive tank once #4 frames it. `ModelSceneControlFrameTemplate` (rotate and zoom) only if the view becomes interactive | `Blizzard_MountCollection.xml:509-515` | P3 | INFERRED |
| 14 | Only `/aquarium tank` opens the window (`AA/Main.lua:183-187`) | Minimap button (Blizzard minimap textures, or embedded LibDBIcon) plus `## AddonCompartmentFunc` in the TOC | §6 Minimap entry | P2 | VERIFIED |
| 15 | English literals: `MODE_LABEL`, title, count (`TankWindow.lua:18,162,242`) | Every UI string goes through `AA/Locales/` | Fonts and strings are per locale (§3) | P3 | INFERRED |

**How we get there.** These recommendations are INFERRED from §2–§6; the binding version belongs in `ui-style.md`.
1. **Tank window.** `ButtonFrameTemplate`, with the fish icon as portrait and `SetTitle`.
   - Inside the Inset: water art and tint, then `ShadowOverlayTemplate`, then the fish layer.
   - Button bar: the count well on the left, actions on the right.
   - Close with `NoScripts` plus `Hide`; drag by the title strip; play 839/840.
2. **Keeper's Path.** A Legacy-style `PortraitFrameTemplate` window with `LargeSideTabButtonTemplate` tabs on the right:
   - Path: a reward track on Legacy-Rewards art.
   - Feats: Legacy-Challenge cards plus the achievement-toast art.
   - Talents: the `Talents-*-c60` frame with `talents-node-*` nodes and Forever's colour rule.
3. **Feedback.**
   - A catch toast on `LootToast-*`, with a quality border and 31578/63971 for Rare and Legend.
   - A Feat toast on `UI-Achievement-Alert-*`.
   - A short `LevelUp-*` banner with kit 888.
   - One at a time, held about 4 s, click to dismiss, held back in combat and dialogs.
   - One trip summary instead of per-catch pop-ups (`brief.md#decided-lean-progression-2026-12-01`).
4. **Bars.** Keeper XP on HUD XP art (purple, with the rested overlay); goals and capacity on `ColoredProgressBarTemplate`.
5. **Options.** `Settings.RegisterVerticalLayoutCategory` with `RegisterAddOnSetting` and `Create*`; this needs no custom widgets.

## 8. Pitfalls (g)

| Pitfall | Evidence | Do instead | Tag |
|---|---|---|---|
| Standard-only UIs are absent: Encounter Journal, expansion landing page, Delves toast, housing… | `Blizzard_EncounterJournal.toc:7`; `SC/out/toc_status.tsv`; DUMP probe (premise check) | Model on Collections, Legacy and Professions | VERIFIED (EJ runtime INFERRED) |
| Classic-only templates: `CharacterFrameTabButtonTemplate` loads only for cata and mists; `Blizzard_Menu/Classic/*`; the classic spellbook tabs | `Blizzard_FrameXML/Blizzard_FrameXML.toc:46-48`; `SC/out/templates.tsv` | `PanelTabButtonTemplate`, `WowStyle1DropdownTemplate`, `LargeSideTabButtonTemplate` | VERIFIED |
| Removed globals: `EasyMenu`, `InterfaceOptions_AddCategory`, `InterfaceOptionsFrame(_OpenToCategory)`, `AnimatedShine_Start`, `AutoCastShine_AutoCastStart`, `ActionButton_ShowOverlayGlow`, `LevelUpDisplay` | No definition anywhere in `UI/` (grep); absent from DUMP | `MenuUtil`, `Settings`, `AnimatedShineMixin`, `ActionButtonSpellAlertManager` (both present in DUMP), our own banner | VERIFIED |
| SOUNDKIT names differ: `LEVELUP` and `IG_QUEST_FAILED` are `nil`; kit 12891 has no row | §5 | Numeric kits that have rows (888), each guarded with a nil check | VERIFIED |
| Templates inside LOD addons cannot be inherited until their addon loads: `LegacyProgressBarTemplate`, `LegacySystemTabTemplate`, `CollectionsCountTemplate`, `AchievementCheckButtonBaseTemplate` | `Blizzard_LegacySystem.toc:2`, `Blizzard_Collections.toc:3`, `Blizzard_AchievementUI.toc:2` (`LoadOnDemand: 1`); `SC/out/templates.tsv` | Rebuild from the non-LOD base templates and atlases. Do not `LoadAddOn` Blizzard UIs for a template | VERIFIED / INFERRED |
| Blizzard talent and reward-track mixins are bound to game data: `TalentFrameBaseTemplate` reads `C_Traits`; `RenownLevelMixin` reads `RenownRewardUtil` | `UI/Blizzard_SharedTalentUI/Blizzard_SharedTalentFrame.lua:1191,1315,1345`; `UI/Blizzard_FrameXML/RewardTrackTemplates.lua:489-500` | Use their atlases on our own buttons, as CUR did for its Forever-style trees (`CUR/UI/Talents.lua:2-10`) | VERIFIED / INFERRED |
| 253 of 368 "c60" atlas elements have no member row | DB2 (`SC/c60_atlases.txt`) | Use the names Forever's Camelot code calls; check with `C_Texture.GetAtlasInfo` before use | VERIFIED / render INFERRED |
| Deprecated templates still ship and may go: `OptionsSliderTemplate`, `InterfaceOptionsCheckButtonTemplate`, `OptionsBaseCheckButtonTemplate` | `Blizzard_FrameXML/DeprecatedTemplates.xml:5-37` | `MinimalSliderWithSteppersTemplate`, Settings controls | VERIFIED / INFERRED |
| Combat taint: `ShowUIPanel`, `HideUIPanel` and `ToggleFrame` refuse addons in combat. `UIPanelCloseButton` routes through `HideUIPanel` | `UIParentPanelManager.lua:841-861,871-926`; `SharedUIPanelTemplates.lua:152-164` | Plain `Show`/`Hide`, `UISpecialFrames`, `NoScripts` close. Never `RegisterUIPanel` our frames (Blizzard's own use: `Blizzard_LegacySystemRegistration.lua:1-12`) | VERIFIED; probe in combat |
| Escape list | `CloseSpecialWindows` runs from secure code over possibly tainted values (`UIParentPanelManager.lua:1104-1116`); Blizzard seeds the list at `:21-27` | Append our frame names (`tinsert`); never replace the table | VERIFIED |
| `C_SettingsUtil.OpenSettingsPanel` is `HasRestrictions`, `AllowedWhenUntainted` | `UI/Blizzard_APIDocumentationGenerated/SettingsUtilDocumentation.lua:15-18` | Open options only from a user click; test in combat | VERIFIED / needs probe |
| Movable-frame conventions: drag by a title-bar region, not the whole frame; clamp to screen; save on drop, restore on create | Blizzard's own title-bar drag template `PanelDragBarTemplate` (`SharedUIPanelTemplates.xml:1628`; mixin `Mainline/SharedUIPanelTemplates.lua:1537-1605`; used by `UI/Blizzard_EventTrace/Blizzard_EventTrace.xml:174`). `ClickToDragTemplate` (`:1655`, mixin `.lua:1523-1535`) drags the whole frame. Exemplars: `CUR/UI/Skin.lua:149-166`; `FMG/UI/Window.lua:331-344` | A `PanelDragBarTemplate` strip over the title, `SetClampedToScreen`, the position saved relative to `UIParent` (ours already saves and clamps: `TankWindow.lua:36-43,135`) | VERIFIED |
| Secret values throw when tested; mouse setters are refused in combat | `curator-addon.md` §D5; `FMG/UI/Window.lua:79-102` | Guard event payloads; build frames out of combat | LEAD |
| Hard-coded font files break other alphabets | `Shared/Fonts.xml:275-290`; `FMG/UI/Media.lua:9` | Font objects, or `GameFontNormal:GetFont()` | VERIFIED / INFERRED |
| UI scale: frames under `UIParent` scale with the UI scale, and 1 px rules can blur or vanish | `UI/Blizzard_SharedXML/PixelUtil.lua:3-62`; exemplar scale options (`FMG/UI/Settings.lua:20-23`; `CUR/UI/Toast.lua:280`) | `PixelUtil` for hairlines; a window-scale setting; save the position relative to `UIParent` and clamp (we do: `TankWindow.lua:36-43,135`) | VERIFIED / INFERRED |
| Toasts over game dialogs: Curator lost a player who missed an escort prompt behind a pop-up | `CUR/UI/Toast.lua:267-273` (comment); `curator-addon.md` §B | Queue toasts, wait out combat and dialogs, keep them small; Blizzard's own banner is strata HIGH (`EventToastManager.xml:536`) | LEAD / VERIFIED |
| Plugging into Blizzard's `AlertFrame` queue: `AlertFrame:AddQueuedAlertFrameSubSystem` exists and drives loot and achievement toasts | `Blizzard_FrameXML/Mainline/AlertFrames.lua:348-354`; `AlertFrameSystems.lua:418,579` | Neither exemplar uses it. Run our own queue and anchor near `AlertFrame`, so tainting Blizzard's shared toasts is avoided | VERIFIED / INFERRED |

## 9. Evidence gaps

- The bronze-versus-silver reskin of non-"c60" atlases rests on Blizzard's offset comment and FMG's author comment. No screenshot was taken.
- Curator's runtime branches (which template the `S.Make` fallback picks) were not observed, only derived from §2.
- LOD addons (Legacy, Collections, AchievementUI, PlayerSpells, Settings) are invisible to DUMP. Their templates are verified as defined and allowed, not as loaded.
- DUMP's `globals` table seems to omit addon-created globals: it lists 48 third-party addons, BugSack among them, but no `LibStub`. So DUMP absence proves something only for Blizzard names, and those absences are backed by a grep of `UI/` (§8).

## 10. Client probe list

1. Run `C_Texture.GetAtlasInfo` over every name in `SC/atlas_list.txt`, plus the member-less "c60" names, to see whether those return info.
2. Run `C_XMLUtil.GetTemplateInfo` over every template in §2, with and without `C_AddOns.LoadAddOn("Blizzard_LegacySystem")`.
3. In combat, click a `UIPanelCloseButton` and a `NoScripts` close on a test frame; then press Escape.
4. Call `Settings.OpenToCategory` from a click, in and out of combat.
5. Call `PlaySound(kit, "SFX")` for every §5 kit and log `willPlay`.
6. Screenshot `PortraitFrameTemplate`, `ColoredProgressBarTemplate`, the Legacy frame and a `LootToast-MoreAwesome` test toast, to confirm the bronze look.

## Sources

- [S1] Blizzard Forever UI source, Gethe/wow-ui-source branch `forever` @ d9c22e3 "1.60.1 (71139)": https://github.com/Gethe/wow-ui-source/tree/forever (local `UI/`). Key files: `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml` and `.lua`, `Blizzard_SharedXML/Camelot/*`, `Blizzard_SharedXML/Mainline/NineSliceLayouts.lua`, `Blizzard_SharedXML/NineSlice.lua`, `Blizzard_SharedXML/Mainline/SoundKitConstants.lua`, `Blizzard_Fonts_Shared/Shared/{Fonts,GameFonts,FontStyles}.xml`, `Blizzard_Colors/Mainline/{ColorManager,ColorConstants}.lua`, `Blizzard_LegacySystem/*`, `Blizzard_PlayerSpells/Camelot/ClassTalents/*`, `Blizzard_SharedTalentUI/*`, `Blizzard_FrameXML/EventToastManager.xml`, `Blizzard_FrameXML/Mainline/AlertFrame*.{lua,xml}`, `Blizzard_StatusTrackingBar/*`, `Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua`, `Blizzard_Settings_Shared/Blizzard_Settings.lua`, `Blizzard_Menu/*`, `Blizzard_Collections/*`.
- [S2] Installed Forever addons, read only, nothing executed: `AO/FlightMinigames` 2.6.21 (TOC `## Interface: 11509, 16001, 20506, 120100, 120105`; no licence file; Peg'gul = `Games/PegCraft`), `AO/Curator` 1.15.8 (`## X-License: All Rights Reserved (Data: GPL-3.0)`; its `CLAUDE.md` forbids modification, and this page only reads it).
- [S3] wago.tools DB2 CSV, build 1.60.1.71139: `https://wago.tools/db2/<Table>/csv?build=1.60.1.71139`.
  - UiTextureAtlasElement, UiTextureAtlasMember, UiTextureAtlas, ManifestInterfaceData, SoundKit and SoundKitEntry: local copies in `/home/corey/.cache/azeroth-aquarium-scratch/wow-assets/dl/`.
  - GlobalColor: fetched 2026-12-01 to `SC/dl/GlobalColor_71139.csv`.
  - Retail 12.1.7.71138 and Classic Era 1.15.9.70576 UiTextureAtlasElement, for the "Forever-only" check.
- [S4] Our code: `AA/UI/TankWindow.lua`, `AA/UI/Renderer3D.lua`, `AA/Main.lua`, `AA/AzerothAquarium.toc`.
- [S5] ForeverAPI @ d7ba56e, https://github.com/zmarotrix/ForeverAPI: `dumps/1.60.1.70862/20261108-200900.json.gz` (`globals`, 48,422 entries; `addons`).
- [S6] Sibling and owner documents:
  - `docs/research/wow-assets.md`: §1.3 load rule, §4 art, §8 sounds.
  - `docs/research/curator-addon.md`: §B reveal UX, §D4-D6.
  - `docs/design/brief.md`: `#decided-blizzlike-ui-2026-12-01`, `#decided-lean-progression-2026-12-01`, `#decided-lean-ups-2026-12-01`.
  - `AGENTS.md`: the Blizzlike and IP rules.
- [S7] Scratch: `SC/tools/{forever_load,atlas_check,atlas_refs,filter_atlas,gametype_probe}.py`; `SC/out/{toc_status,templates,loaded_files,skipped_files}.tsv`; `SC/{atlas_list.txt,atlas_check.tsv,fmg_atlases.tsv,curator_atlases.tsv,c60_atlases.txt}`.
