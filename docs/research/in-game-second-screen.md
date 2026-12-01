# In-game second screen: a live tank on the second monitor inside the Forever client

Date: 2026-12-01 · Status: research

## Summary

- **Yes, it can be done inside the client, with one WoW window spread over both monitors.** The 3D world is confined to the main monitor, and the tank is an ordinary addon frame on the other half. Nothing here is client-verified. The evidence is Blizzard's 71139 code, the API docs, and a shipping Forever addon that already does it. Section 10 lists the one-session probes. VERIFIED (code, docs) / LEAD (author claims) / INFERRED.
- **It is live by construction.** The tank frame runs in the same Lua state as catch detection, so a catch redraws it on the same event. It needs no IPC, no SavedVariables round trip and no second program. INFERRED from `REPO/AzerothAquarium/Main.lua:72-77`, where `CATCH_CONFIRMED` feeds the tank in-process; `REPO/STATE.md:39` lists that wiring as not client-verified.
- **Forever has two display modes and both are windows.** `gxMaximize` true is "Windowed (Fullscreen)", false is "Windowed". There is no `gxWindow` CVar, and no CVar positions the window. The owner is on `GxMaximize 1` with `GxWindowedResolution 1920x1080` (`CFG:131,85`). VERIFIED.
- **"No external app" has a price.** The owner must switch to Windowed, set `ResizeConstraints 0` (the default 1 locks the aspect ratio), and drag the window across both monitors at every launch. The title bar stays visible. A single ultrawide monitor avoids the drag. VERIFIED (CVars) / LEAD (Offhand's guide) / INFERRED.
- **WorldFrame can be moved, but only out of combat. It is not forbidden.** `SetPoint`, `SetAllPoints`, `ClearAllPoints` and `SetSize` are protected functions. WorldFrame is implicitly protected through its nameplate children. Blizzard's own Forever code re-anchors it to letterbox cinematics. VERIFIED (docs, code) / LEAD (wiki).
- **The precedent is installed on this machine.** Offhand (Forever TOC, 396K downloads) keeps the world on the "Mainhand" monitor and turns the other into a UI workspace. It has saved data in the owner's client. Midnight Viewport also lists Forever. Offhand is All Rights Reserved, so we take ideas only. VERIFIED (files) / LEAD (listings).
- **The hard part is everything else, not WorldFrame.** UIParent spans both monitors, so Blizzard's centred panels open on the seam and the HUD must move into the main monitor through Edit Mode. Offhand reports that changing Edit Mode from addon code taints it. VERIFIED (code) / LEAD.
- **Recommendation: build a second-screen layout for the tank, and coexist with Offhand for spanning and the HUD.** Our own viewport code, if any, stays minimal, and stands down whenever another addon owns WorldFrame. INFERRED.
- **Combat.** Our tank stays clickable in combat because it is unprotected. Viewport changes wait for `PLAYER_REGEN_ENABLED`. A cinematic during combat resets the world to full width until combat ends. WorldFrame is restored on logout. VERIFIED / LEAD / INFERRED.
- **Performance has no numbers yet.** A span enlarges the window's backbuffer. Whether 3D cost follows the window or the confined WorldFrame is unknown, so an FPS A/B/C probe settles it. The tank never hides, so the GDD's K34 render gate applies the whole time. INFERRED.
- **A second WoW client is neither needed nor useful.** It has its own Lua state, and SavedVariables reach disk only on reload or logout. `CreateWindow` (a native second OS window) is in the docs, but the wiki says public clients always get nil. Typing `/etrace` tests it. VERIFIED / LEAD.
- **Our `TankWindow` needs four changes:** no Escape-close in this mode, a size cap above 1600x1000, a layout keyed to the window's shape, and no assumption that the window is ever hidden. It appears to meet Offhand's "Remember a Window" rules (to check in the client). An always-open tank also counts as an "in-game idle mode" under the amended away rule (`owner-forks.md:162-178`). VERIFIED / INFERRED.

## Conventions

**Tags.** VERIFIED means I read it at the cited line, which covers code, docs, client files and the dump. LEAD means an author's, wiki or forum claim that I did not check in the client. INFERRED means my reasoning. No item has reached the repo's `client-verified` tier (`REPO/AGENTS.md`, "Evidence tiers").

**Builds.**
- The installed client is 1.60.1.71139.
- The ForeverAPI dump (`api.json`, `cvars.md`) is build 70862 (`api["meta"]["build"]`).
- Blizzard's UI source and generated API docs are 71139.
- Wiki pages describe retail.

| Alias | Absolute path |
|---|---|
| `AO/` | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/` |
| `OH/` | `AO/Offhand/` (v2.1.5 beta.46, `OH/LICENSE:1-16` All Rights Reserved: ideas only, no code) |
| `CFG` | `/mnt/c/Program Files (x86)/World of Warcraft/_forever_/WTF/Config.wtf` (display lines only were read) |
| `FA/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/ForeverAPI/docs/` (`api["x"]` = `FA/api.json`) |
| `UI/` | `/home/corey/.cache/azeroth-aquarium-scratch/refs/wow-ui-source-forever/Interface/AddOns/` |
| `DOC/` | `UI/Blizzard_APIDocumentationGenerated/` |
| `REPO/` | `/home/corey/projects/azeroth-aquarium/` |
| `SCR/` | `/home/corey/.cache/azeroth-aquarium-scratch/in-game-second-screen/` (wiki copies in `web/`) |

## 1. The shape of the answer

```
 one WoW window, spread over both monitors (Windowed mode, dragged across the desktop)
┌──────────── main monitor ────────────┬────────── second monitor ──────────┐
│ WorldFrame (3D world), re-anchored   │ UIParent continues here            │
│ to this rectangle out of combat      │ ┌ Azeroth Aquarium (pinned) ──────┐│
│ HUD placed here with Edit Mode       │ │ live tank well     │ Codex /    ││
│ (by the player or by Offhand)        │ │ (ModelScene/icons) │ trip feed  ││
│                                      │ └────────────────────┴────────────┘│
└──────────────────────────────────────┴────────────────────────────────────┘
```

- UIParent covers the whole window. Offhand measures its canvas from UIParent (`OH/Core/Viewport.lua:692-695`), and Blizzard anchors UIParent to the screen's top-left (`UI/Blizzard_UIParentUtil/UIParentUtil.lua:13-18`). So any addon frame can sit on either monitor. VERIFIED (code) / LEAD (that it holds on a span) until probe step 4 confirms it.
- WorldFrame "renders the 3D world" in the WORLD strata behind every other frame. The world scales to WorldFrame's height, so a narrower WorldFrame keeps a normal picture (wiki `UIOBJECT_WorldFrame`). LEAD
- The tank lives in the same Lua state as fishing, and frames are clickable. That makes the owner's two conditions, live and interactive, the default case rather than extra work. INFERRED

## 2. One WoW window across two monitors

**Display CVars in this client.**

| CVar | Default | Forever meaning | Source |
|---|---|---|---|
| `GxMaximize` | 1 | Settings shows true as "Windowed (Fullscreen)" and false as "Windowed". It is the whole Display Mode setting. | `FA/cvars.md:938`; `UI/Blizzard_SettingsDefinitions_Shared/Graphics.lua:789-803` (values `:795-796`) |
| `GxMonitor` | 0 | "Monitor index. 0 means use the primary monitor". | `FA/cvars.md:940`; `Graphics.lua:750-786` |
| `GxWindowedResolution` | auto | The windowed size. Settings writes it through `C_VideoOptions.SetGameWindowSize(x, y)`. | `FA/cvars.md:963`; `Graphics.lua:852-855` |
| `GxFullscreenResolution` | auto | The size of the maximized window. | `FA/cvars.md:931` |
| `ResizeConstraints` | 1 | "0=None,1=AspectRatioLocked,2=DisableResizing". The wiki dates it to 10.2.0. | `FA/cvars.md:1412`; wiki Console variables |
| `reloadUIOnAspectChange` | 0 | "Reload the UI on aspect change". | `FA/cvars.md:1397` |
| `maxFPS` / `maxFPSBk` | 120 / 30 | The foreground FPS cap, and the cap used when WoW is not focused. | `FA/cvars.md:1084-1085` |
| `RenderScale` | 1.0 | "Render scale (for supersampling or undersampling)". | `FA/cvars.md:1401` |
| `uiScale` | 1.0 | UI scale. Settings offers 0.65-1.15. It is a secure CVar, which "cannot be set in combat". | `FA/cvars.md:1754`; `Graphics.lua:931`; wiki Console variables |

Defaults and help text are VERIFIED in the dump, and the Settings meanings in `Graphics.lua`. The wiki notes are LEAD. Meanings for CVars with empty help text (`GxWindowedResolution`, `GxFullscreenResolution`) are INFERRED. There is **no `gxWindow`** in the Forever CVar list (grep of `FA/cvars.md`). Offhand's code also notes that modern clients "may expose only gxMaximize" (`OH/UI/Onboarding.lua:126-127`). The wiki's `gxMaximize` page still describes the old `gxWindow` pairing, so it is stale for Forever. The dump also has no CVar for window position (grep of graphics CVars for pos/offset). VERIFIED

**The owner's current state** (`CFG:48,85,131`): `GxFullscreenResolution "2560x1440"`, `GxWindowedResolution "1920x1080"`, `GxMaximize "1"`. `ResizeConstraints` is not in the file, so he is probably on the aspect-locked default. INFERRED. His monitor count, sizes and arrangement are unknown (owner question, §10.4); the fullscreen resolution does not tell us.

**Spanning with no external app** (the path that satisfies "no external app").
1. **Set Windowed mode.** Choose Display Mode "Windowed", which sets `gxMaximize 0`. An addon can do the same out of combat: Offhand writes `gxMaximize 0` with `C_CVar.SetCVar` after checking `C_CVar.GetCVarInfo` for locked, secure or read-only, then calls `UpdateWindow` or `RestartGx` (`OH/UI/Onboarding.lua:42,104-106,119-120,134,161-172`). VERIFIED code; LEAD that it works on 71139.
2. **Unlock the aspect ratio:** `/console ResizeConstraints 0`. A forum user reports that since a February 2024 maintenance, the window is forced to the monitor's aspect ratio (Blizzard forum 1782283, LEAD). Offhand's manual guide says to "Drag and resize WoW across the intended screens" but never mentions this CVar (`OH/Locales/enUS.lua:220`), so check it first. INFERRED.
3. **Drag the window edges across both monitors.** Offhand's own manual path is the same: "Manual spanning leaves the Windows title bar visible and may need to be repeated after launch" (`OH/README.md:145-149`). LEAD
4. **Optional:** `C_VideoOptions.SetGameWindowSize(w, h)` is unrestricted in the docs: it carries no protection flag, only `SecretArguments: AllowedWhenUntainted` (`DOC/VideoDocumentation.lua:114-123`). It could set the combined size, but placement on the desktop stays manual. A probe question, not a claim. VERIFIED (docs) / INFERRED.

**Other setups.**
- **One ultrawide (21:9 or 32:9) monitor needs no drag.** "Windowed (Fullscreen)" fills it, and the world is confined to a 16:9 part. Offhand's single-21:9 path keeps a 16:9 Mainhand and gives the rest to the workspace (`OH/README.md:104-109`). LEAD
- **NVIDIA Surround and AMD Eyefinity** merge monitors at the driver, configured in the graphics card's control panel (Blizzard forum 336414). That is outside WoW. LEAD
- **The loading screen still spans or crops** across unequal displays (`OH/README.md:97-102`; Blizzard forum 1352770). Players also report a visible break at the bezel when nothing confines the world (forum 336414). LEAD
- **Blizzard has no native option.** Players on its forum ask for one, and none of the replies is a Blizzard post (forum 1352770). LEAD

## 3. Keeping the 3D world on the main monitor

**Blizzard moves WorldFrame itself in 71139.**
- Cinematic letterboxing does `WorldFrame:ClearAllPoints()` and then `SetPoint("TOPLEFT", nil, "TOPLEFT", 0, -halfDiff)` and `SetPoint("BOTTOMRIGHT", nil, ...)` (`UI/Blizzard_FrameXML/Shared/CinematicFrame.lua:25-27`). It sets pillarbox and letterbox sizes the same way (`:53-63`).
- It resets with `WorldFrame:SetAllPoints(nil)` on hide (`:77-78`), and with `SetAllPoints()` on `DISPLAY_SIZE_CHANGED` while shown (`:108-110`).
- Movies hide and show it (`UI/Blizzard_FrameXML/MovieFrame.lua:60,70`).
- So the renderer follows WorldFrame's rectangle. VERIFIED

**Protected, not forbidden.**
- In the 71139 docs, `ClearAllPoints`, `SetAllPoints`, `SetPoint` and `SetSize` carry `IsProtectedFunction` (`DOC/SimpleScriptRegionResizingAPIDocumentation.lua:22-24,111-113,135-137,163-165`). `SetAllPoints` and `SetPoint` also carry `CheckAllowInheritForbiddenLayoutAspects` (`:114,138`). The 70862 dump agrees (`api["objects"]["SimpleScriptRegionResizingAPI"]`). VERIFIED
- These methods are blocked only for protected frames under combat lockdown. "Anchoring or parenting a protected frame to another frame makes that frame implicitly protected as well", recursively (wiki `API_ScriptRegion_IsProtected`). WorldFrame's nameplate children are protected (wiki `UIOBJECT_WorldFrame`). So WorldFrame is locked in combat. LEAD; the probe reads `WorldFrame:IsProtected()` in combat (§10).
- "Forbidden" is a separate, explicit mark: `IsForbidden` is "True if this object has been explicitly marked as forbidden" (`DOC/SimpleFrameScriptObjectAPIDocumentation.lua:242-253`). Nothing in the Forever docs or code marks WorldFrame forbidden, and the restrictions run lists no WorldFrame action (`FA/restrictions.md`, whole file). The working precedent below calls these methods on WorldFrame. VERIFIED (absence in the files read) / INFERRED.
- The new flag only matters if we anchor to a frame with forbidden layout aspects: `UntrustedLayoutScriptExecution` propagates to "anything anchored to" such an object (`DOC/ForbiddenAspectConstantsDocumentation.lua:16`). Rule: anchor the tank to UIParent only, never to nameplates or Blizzard HUD frames. VERIFIED (doc) / INFERRED (rule).

**Precedents.**
- **Offhand** declares `## Interface: 16001` and `## AllowLoadGameType: camelot` (`OH/Offhand_Forever.toc:1-4`). VERIFIED
  - It re-anchors WorldFrame's two corners relative to UIParent (`OH/Core/Viewport.lua:505-508,1157-1168`) and resets with `SetAllPoints(UIParent)` (`:1181-1187`).
  - Every change is queued while `InCombatLockdown()` (`:1159-1162,1182-1185`; queue at `OH/Core/Init.lua:230-241`, drained on `PLAYER_REGEN_ENABLED`, `:1506,1814-1820`).
  - Its CurseForge page lists Forever, 396,107 downloads and an update on 2026-12-01. It also states that the optional Companion app injects no code, reads no process memory, and neither simulates input nor automates play. LEAD
  - It has run in this client: `Offhand.lua` SavedVariables exist, dated 2026-12-01 04:35. VERIFIED (file presence; not read).
- **Classic viewport addons.** SunnArt, CT_Viewport and similar resize WorldFrame and fill the margin with art (CurseForge "Sunn - Viewport Art"). They broke in mid-encounter cinematics "because of combat lockdown", and CTMod fixed that by blanking `CinematicFrame` OnShow and OnHide (WoWInterface thread, 2020). LEAD. Blanking a Blizzard script from addon code is a taint risk on a client that has secret values, so we do not do it. INFERRED.
- **Midnight Viewport** lists the Retail and Forever flavors (updated 2026-11-12). Auralin Viewport describes itself as close in spirit to SunnArt, but it is Retail-only. LEAD
- **Viewporter and Broker_Viewport:** my searches found no source for either, so SunnArt and CT_Viewport stand in as the classic cases.

**An open conflict on the anchor target.**
- Blizzard anchors WorldFrame to `nil`, the screen (`CinematicFrame.lua:25-27,78`).
- The wiki says "Avoid anchor families (e.g. UIParent) because nameplate child frames are protected".
- Offhand anchors to UIParent (`Viewport.lua:505-508`).
- My probe uses Blizzard's `nil` pattern, with offsets as a fraction of WorldFrame's own measured width. If both anchors work, `nil` is preferred because it adds no anchor family. INFERRED

**Side effects Offhand recorded** (LEAD, author's live tests).
- Forever's engine damage and XP text "ignores WorldFrame scaling", so Offhand compensates through `WorldTextScale_v2` and never scales WorldFrame (`OH/CHANGELOG.md:1088-1099`; `OH/Core/Viewport.lua:789-799`).
- The client could "permanently save the squished 3D viewport dimensions to its internal layout cache" if the addon was removed. The fix restores WorldFrame before shutdown or reload (`OH/CHANGELOG.md:1560`). Compare the wiki: `WorldFrame:SetUserPlaced(true)` saves its size.
- `gxWindowedResolution` can keep the pre-span size after an external resize (`OH/Core/Viewport.lua:1043-1044`).

## 4. Putting the tank on the second monitor

**Placement math.**
- Offhand converts pixels to UI units as `UIParent:GetWidth()/GetPhysicalScreenSize()` (`OH/Core/Viewport.lua:542,692-695`).
- Blizzard measures WorldFrame against a 768-unit-tall base (`UI/Blizzard_CombatText/Shared/CombatText.lua:330,484-485`).
- The client "cannot query native monitor rectangles", so a manual layout has to ask the player for the side and the seam (`OH/README.md:107-109,149`).
- On Forever, the physical-size API can still report one monitor during a span (`OH/CHANGELOG.md:791-794`). So measure the canvas from UIParent and confirm the seam with the player.
- With mixed heights, part of the window sits off the shorter monitor. Offhand asks the player to click the visible top and bottom (`OH/README.md:147`).
- VERIFIED (code) / LEAD (claims).

**What else lands on the tank screen.**
- Blizzard's panel manager anchors left panels to UIParent's `TOPLEFT` (`UI/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:644,662,689`) and centred panels to UIParent's `TOP` centre (`:696`). Spanned, that means the window's left edge and the bezel. VERIFIED (code) / INFERRED (effect).
- Offhand deliberately leaves action bars and combat frames to Blizzard Edit Mode, "because doing so can taint Edit Mode and break party or raid frame updates" (`OH/README.md:190`). Changing the preset manager at runtime "taints Blizzard Edit Mode and later secret-value reads in CompactUnitFrame" (`OH/CHANGELOG.md:934-939`). LEAD
- So the HUD move is the player's job in Edit Mode, or Offhand's. It is never ours.

**Build versus coexist.**
- Offhand's Forever TOC loads 67 Core files, and most of them deal with the seam: panels, popups, menus, chat, bags and maps (`OH/Offhand_Forever.toc` file list). That is a product of its own, not a tank feature. VERIFIED (list) / INFERRED.
- Recommendation:
  1. **Build** a "second-screen" tank layout: a pinned, large, live tank on whichever side the player picks.
  2. **Coexist** with Offhand. It handles spanning, the viewport, the HUD and Blizzard panels, and its "Remember a Window" keeps our frame on the workspace (`OH/README.md:15`).
  3. **Offer a minimal viewport toggle** only for players without a viewport addon. It stands down whenever Offhand is loaded or WorldFrame's anchors are already non-default.
- INFERRED

**Offhand's "Remember a Window" rules** (`OH/Core/LearnedAddonWindows.lua:15-19,49-95,122-128`; VERIFIED):
- no frame in the tree is forbidden, protected or anchoring-restricted, and the tree holds at most 256 frames;
- the window is a named, movable `Frame` whose parent is UIParent, created from an addon file;
- it has exactly one anchor, and that anchor is UIParent;
- its strata is LOW through FULLSCREEN_DIALOG.

Today's tank appears to meet these (`REPO/AzerothAquarium/UI/TankWindow.lua:128-140`). That judgement rests on lines 1-130 of a longer file, so confirm it in the client with Offhand's window finder (`/offhand window`, `OH/README.md:204`). Keep it so: models mode adds one frame per fish, so stay under the 256-frame cap. INFERRED

**What `TankWindow.lua` must change for this mode** (VERIFIED at the lines; fixes INFERRED):
- **Escape closes it** (`:145`, `UISpecialFrames`). A pinned display must ignore Escape.
- **The size cap is 1600x1000 units** (`:21`). A 1920-pixel monitor at a pixel-perfect scale needs more.
- **The layout is saved as an offset from UIParent's centre** (`:36-43`). When spanned, that centre is the seam; when not, the offset falls off-screen. Store a second-screen layout keyed to the canvas, either the window's aspect or a rounded `UIParent` size, and anchor it to the tank side's edge.
- **Hiding releases the models** (`:197`, GDD "models clear on hide", `REPO/docs/design/gdd.md:652`). A pinned tank never hides, so the render budget runs all session (§6).

## 5. Combat, secure frames and display changes

| Situation | Out of combat | In combat | Source and tag |
|---|---|---|---|
| Move or resize WorldFrame | Allowed (Blizzard and Offhand do it) | Blocked: protected method on an implicitly protected frame. Queue it for `PLAYER_REGEN_ENABLED`. | §3; VERIFIED / LEAD |
| A cinematic ends | Blizzard resets the world to full window (`CinematicFrame.lua:77-78`); re-apply on `CINEMATIC_STOP` | Cannot re-apply until combat ends. The world draws behind the tank meanwhile, and the tank (MEDIUM strata) stays on top. | VERIFIED / INFERRED |
| A movie plays | WorldFrame is hidden, then shown (`MovieFrame.lua:60,70`) | Same | VERIFIED |
| Show, hide, move or click our tank | Allowed | Allowed: an unprotected frame with no secure children and no protected anchors | wiki IsProtected; INFERRED; probe |
| `UIParent:SetScale` or the `uiScale` CVar | Allowed (`SetScale` is a protected method, `api["objects"]["SimpleFrameAPI"]`) | Blocked; `uiScale` is secure | VERIFIED / LEAD |
| The HUD layout | The player edits it in Edit Mode | Not allowed (`OH/README.md:61,192-194`) | LEAD |
| The window is resized | `DISPLAY_SIZE_CHANGED` fires; recompute the split and the tank layout. The UI reloads only if `reloadUIOnAspectChange` is 1. | Queue the WorldFrame part | `DOC/VideoDocumentation.lua:135-139`; `FA/cvars.md:1397`; VERIFIED |
| UI scale changes | `UI_SCALE_CHANGED` (in the dump) | Same | VERIFIED |
| Logout or reload | Restore WorldFrame on `PLAYER_LOGOUT` | Not applicable | `OH/CHANGELOG.md:1560`; LEAD |
| Blocked calls | `ADDON_ACTION_BLOCKED` and `ADDON_ACTION_FORBIDDEN` carry `isTainted` and the function name (`api["events"]`) | Same; log them in the probe | VERIFIED |

All events named in this table exist in the dump: `DISPLAY_SIZE_CHANGED`, `UI_SCALE_CHANGED`, `PLAYER_REGEN_*`, `CINEMATIC_START/STOP`, `PLAY_MOVIE`, `PLAYER_LOGOUT` and `CVAR_UPDATE`. VERIFIED

## 6. Performance cost

- **No measurements exist.** Offhand reports no FPS figures ("not an FPS claim", `OH/CHANGELOG.md:744`). For an FPS drop it tells users to "compare the same scene with WoW focused before and after spanning" (`OH/README.md:207`). VERIFIED
- **The backbuffer grows with the window.** Two side-by-side 2560x1440 monitors make a 5120x1440 window, twice the pixels. INFERRED arithmetic. Offhand will not equate those bounds with 3D work: "they do not claim that every pixel receives the same 3D workload" (`OH/Core/Viewport.lua:1040-1044`). Whether the scene is shaded only inside WorldFrame's rectangle is the open question, and the FPS A/B/C probe answers it. INFERRED
- **Reports of failure.** One player reports that the GPU could not draw the stretched window's resolution and crashed repeatedly (Blizzard forum 1352770, 2022). Surround users note the VRAM needed (forum 336414). LEAD
- **Our own cost is continuous.** The GDD's render gate K34 caps the tank at ≤5% FPS against the bench baseline and ≤1.0 ms/frame (`REPO/docs/design/gdd.md:173`). With a pinned tank that cost applies during every pull and raid, and nothing ever "clears on hide". Re-run `/aquarium bench` at second-monitor size, and plan a combat or instance fallback: fewer actors, or icons, from the decided fallback ladder (`REPO/docs/design/owner-forks.md:116-120`). INFERRED
- **Focus.** When another app takes focus, the whole window drops to `maxFPSBk` (30). The tank keeps animating at that cap. Clicking the tank keeps WoW focused, because it is the same window. VERIFIED (CVar) / INFERRED.
- **Desktop cost.** While spanned, WoW covers the second monitor. Other windows can sit on top of it, but WoW then loses focus and drops to `maxFPSBk`. INFERRED

## 7. How the tank could use the space

All INFERRED design notes. They add no mechanics and stay inside `REPO/docs/design/ui-style.md` (binding).
- **One pinned window, two panes.** On the left, a large live chamber well, the tank anatomy of ui-style §4 (`ui-style.md:345-405`) at monitor height. On the right, a docked Codex pane with the zone Codex, Legends and Lunkers, and below it a quiet trip feed for the current trip summary. Chamber tabs sit along the bottom, as in §4 item 8.
- **Blizzlike chrome.** `ButtonFrameTemplate` (`UI/Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:711`) with the Inset, `ShadowOverlayTemplate` and the chamber trim (ui-style §4 items 1 and 5). No custom full-screen art: backdrops come from Blizzard loading screens as already planned. In a "pinned" variant the drag bar and close button hide, and a lock icon replaces them.
- **Live moments.** A confirmed catch splashes into the well with the existing sound rules (ui-style §5), and its card opens in the Codex pane. Every interaction (feeding, motes, cards) is an unprotected click, so it works mid-combat. During combat, defer pop-ups and keep motes waiting rather than prompting.
- **Idle mode.** The amended away rule lets "any equivalent in-game idle mode" earn bounded progress (`REPO/docs/design/owner-forks.md:162-178`). A pinned second-screen tank qualifies. Flag it to the idle-progression design. That design run is in flight (`REPO/STATE.md:10-11`), and `docs/design/idle-progression.md` (`owner-forks.md:178`) did not exist at writing. Do not design it here.

## 8. A second WoW client?

- **Not needed: one spanned client already reaches both monitors.** §2-4. INFERRED
- **Not useful.**
  - A second client runs its own Lua state.
  - Its only live channel to the first is throttled addon messaging: about 10 per prefix refilling at 1/s, and blocked for Trial and Veteran accounts (`REPO/docs/research/forever-api.md:284,287`, LEAD).
  - SavedVariables reach disk only on reload or logout (`REPO/docs/research/curator-addon.md:350-355`, LEAD).
  - So a catch would not appear on the other client in real time, and two clients writing one account's SavedVariables would overwrite each other.
  - It also needs a second logged-in game account, which is multiboxing. Blizzard's policy targets input broadcasting (Blizzard news 23558957).
  - VERIFIED (repo) / LEAD / INFERRED
- **Precedents.** I found none of a second client used as an addon display. Multi-monitor WoW players use one stretched window plus a viewport addon (forum 1352770; Offhand). LEAD

## 9. CreateWindow: the native-window long shot

- **The API is real in 71139.**
  - `CreateWindow(popupStyle, topMost)` returns a nilable `SimpleWindow` (`DOC/FrameScriptDocumentation.lua:132-146`).
  - Frames have `SetWindow` and `GetWindow` (`DOC/SimpleFrameAPIDocumentation.lua:635,1529`).
  - Blizzard's Event Trace calls `MoveToNewWindow` in its `OnShow` (`UI/Blizzard_EventTrace/Blizzard_EventTrace.lua:124`, via `UI/Blizzard_SharedXML/ToolWindowOwnerMixin.lua:3-8`).
  - Table Inspector falls back to the main window when that fails (`UI/Blizzard_DebugTools/Blizzard_TableInspector.lua:284-287`).
  - VERIFIED
- **It is probably off.** The wiki: "This function is disabled in public clients and will always return nil" (`SCR/web/API_CreateWindow.html`). The ForeverAPI probe never called it, because its `api.json` entry has no observed returns. LEAD
- **If it ever returned a window, it would be the ideal second screen.** It is a real OS window that drags to any monitor, needs no span, and never touches WorldFrame. A ten-second check settles it: type `/etrace`, and if Event Trace opens as its own Windows window, CreateWindow works. INFERRED

## 10. One-session client probes

**10.1 Settings and CVars, in order.**
0. **Remove the confounds.**
   - Disable Offhand and any other viewport addon (Midnight Viewport, for example) in the AddOns list for this session. `/aqs split` must not fight another WorldFrame owner. `info` logs whether Offhand is loaded.
   - Turn vsync off and raise `maxFPS` for the session, or test in a scene that runs below the cap. Vsync is on (`CFG:37`) and `maxFPS` defaults to 120 (`FA/cvars.md:1084`), so otherwise A, B and C could all read the cap.
1. Baseline, unspanned: run `/aqs info` (below) in a fixed spot, facing a fixed view. This is FPS A.
2. Type `/etrace`. Note whether it opens as a separate OS window, then close it. Run `/aqs window`.
3. In Graphics, set Display Mode to Windowed (`gxMaximize 0`). Run `/console ResizeConstraints 0`.
4. Drag the window across both monitors. Optionally try `/aqs size <w> <h>`. Run `/aqs info` again. This is FPS B.
5. Run `/aqs split <keep> left|right`. `<keep>` is the main monitor's share of the window width, for example 2560/4480 = 0.571. Check that the character sits centred on the main monitor. Run `/aqs info`. This is FPS C.
6. Run `/aqs tank` and click it. Drag it to check it moves.
7. Enter combat (a training dummy or a weak mob). Combat start logs `IsProtected` automatically. Click the tank and drag it mid-fight, because §5 claims both work. Last and optional: run `/aqs provoke` once, then `/reload` after combat.
8. Drag the window narrower. `DISPLAY_SIZE_CHANGED` is logged. Check where the world and the tank end up.
9. Run `/aqs reset`, then `/reload`, then log out. On the next login, check that the world fills the window (the layout-cache question).
10. Optional: `/console rawMouseEnable 1` if right-drag camera turning stops at a mixed-height edge (`OH/README.md:27,68`).
11. Re-run `/aquarium bench` with the tank sized to the second monitor.
12. Restore the old settings: `GxMaximize 1`, `ResizeConstraints 1`, vsync on, `maxFPS`, or the previous values from `CFG`. Re-enable Offhand if it was on.

**10.2 Throwaway test addon.** Save two files in `AO/AqScreenProbe/`: the first block as `AqScreenProbe.toc` (`ADDON_LOADED` matches that name) and the second as `AqScreenProbe.lua`. They are not for the repo or for `make deploy`. It touches frames only through `/aqs split`, `/aqs reset`, `/aqs tank` and `/aqs provoke`. On logout it restores WorldFrame, but only if it cut the world itself in this session.

```
## Interface: 16001
## Title: Aquarium Screen Probe
## SavedVariables: AqScreenProbeDB
AqScreenProbe.lua
```

```lua
-- AqScreenProbe.lua: one-session second-screen probe (throwaway, not shipped).
local DB, tank, clicks = nil, nil, 0
local active -- this session's cut { keep, side }; logout restores only a world this probe cut
local ev = CreateFrame("Frame")
local function s(v) if issecretvalue and issecretvalue(v) then return "secret" end return tostring(v) end
local function log(fmt, ...)
  local line = date("%H:%M:%S ") .. string.format(fmt, ...)
  if DB then DB.log[#DB.log + 1] = line end
  print("|cff33ccffAqS|r " .. line)
end
local function info(tag) -- the protection line first, every value through s(): nothing can abort it
  local prot, explicit = WorldFrame:IsProtected()
  log("%s WorldFrame protected=%s explicit=%s forbidden=%s anchorRestricted=%s combat=%s offhand=%s", tag,
    s(prot), s(explicit), s(WorldFrame:IsForbidden()), s(WorldFrame:IsAnchoringRestricted()),
    s(InCombatLockdown()), s(C_AddOns.IsAddOnLoaded("Offhand")))
  local pw, ph = GetPhysicalScreenSize()
  local win = C_VideoOptions.GetCurrentGameWindowSize()
  log("  fps=%s phys=%sx%s window=%sx%s", s(GetFramerate()), s(pw), s(ph), s(win and win.x), s(win and win.y))
  log("  UIParent %sx%s eff=%s | WorldFrame %sx%s points=%s", s(UIParent:GetWidth()), s(UIParent:GetHeight()),
    s(UIParent:GetEffectiveScale()), s(WorldFrame:GetWidth()), s(WorldFrame:GetHeight()), s(WorldFrame:GetNumPoints()))
  for _, n in ipairs({ "gxMaximize", "GxWindowedResolution", "GxMonitor", "ResizeConstraints",
      "reloadUIOnAspectChange", "useUiScale", "uiScale", "RenderScale", "maxFPS", "maxFPSBk" }) do
    log("  %s = %s", n, s(C_CVar.GetCVar(n)))
  end
end
local function fullWorld() WorldFrame:ClearAllPoints(); WorldFrame:SetAllPoints(nil) end
local function split(keep, side) -- keep: share of window width the world keeps; side: where it stays
  if InCombatLockdown() then return log("split refused: in combat") end
  fullWorld()
  local cut = (1 - keep) * WorldFrame:GetWidth() -- in WorldFrame's own units
  WorldFrame:ClearAllPoints()
  if side == "right" then
    WorldFrame:SetPoint("TOPLEFT", nil, "TOPLEFT", cut, 0); WorldFrame:SetPoint("BOTTOMRIGHT", nil, "BOTTOMRIGHT", 0, 0)
  else
    WorldFrame:SetPoint("TOPLEFT", nil, "TOPLEFT", 0, 0); WorldFrame:SetPoint("BOTTOMRIGHT", nil, "BOTTOMRIGHT", -cut, 0)
  end
  active = { keep = keep, side = side }; DB.lastSplit = active
  info("split cut=" .. string.format("%.1f", cut))
end
local function showTank()
  if not active then return log("run /aqs split first") end
  if not tank then
    tank = CreateFrame("Frame", "AqScreenProbeTank", UIParent)
    tank:SetFrameStrata("MEDIUM"); tank:SetMovable(true); tank:EnableMouse(true)
    tank:RegisterForDrag("LeftButton")
    tank:SetScript("OnDragStart", tank.StartMoving); tank:SetScript("OnDragStop", tank.StopMovingOrSizing)
    local bg = tank:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.05, 0.25, 0.4, 0.9)
    tank.text = tank:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); tank.text:SetPoint("CENTER")
    tank:SetScript("OnMouseUp", function()
      clicks = clicks + 1; tank.text:SetText("clicks " .. clicks)
      log("tank click %d combat=%s", clicks, s(InCombatLockdown()))
    end)
  end
  local edge = active.side == "right" and "LEFT" or "RIGHT"
  tank:ClearAllPoints()
  tank:SetSize((1 - active.keep) * UIParent:GetWidth() - 40, UIParent:GetHeight() - 80)
  tank:SetPoint(edge, UIParent, edge, edge == "LEFT" and 20 or -20, 0)
  tank:Show(); info("tank")
end
SLASH_AQSCREENPROBE1 = "/aqs"
SlashCmdList.AQSCREENPROBE = function(msg)
  local cmd, a, b = (msg or ""):match("^(%S*)%s*(%S*)%s*(%S*)")
  if cmd == "split" then split(tonumber(a) or 0.5, b)
  elseif cmd == "reset" then
    if InCombatLockdown() then DB.pendingReset = true; log("reset queued until combat ends")
    else fullWorld(); active = nil; info("reset") end
  elseif cmd == "tank" then showTank()
  elseif cmd == "window" then
    local w = CreateWindow and CreateWindow(true, false); log("CreateWindow -> %s", s(w))
    if w then C_Timer.After(5, function() w:Close() end) end
  elseif cmd == "size" and tonumber(a) and tonumber(b) and not InCombatLockdown() then
    C_VideoOptions.SetGameWindowSize(tonumber(a), tonumber(b)); UpdateWindow(); log("asked for %sx%s", a, b)
  elseif cmd == "provoke" and InCombatLockdown() then
    WorldFrame:SetPoint("TOPLEFT", nil, "TOPLEFT", 0, 0) -- expect ADDON_ACTION_BLOCKED below
  else info("info") end
end
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "DISPLAY_SIZE_CHANGED",
    "UI_SCALE_CHANGED", "CINEMATIC_STOP", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "PLAYER_LOGOUT" }) do
  ev:RegisterEvent(e)
end
ev:SetScript("OnEvent", function(_, e, a1, a2)
  if e == "ADDON_LOADED" then
    if a1 == "AqScreenProbe" then AqScreenProbeDB = AqScreenProbeDB or {}; DB = AqScreenProbeDB; DB.log = DB.log or {} end
    return
  end
  if not DB then return end
  if e == "ADDON_ACTION_BLOCKED" or e == "ADDON_ACTION_FORBIDDEN" then log("%s %s %s", e, s(a1), s(a2))
  elseif e == "PLAYER_LOGOUT" then if active and not InCombatLockdown() then fullWorld() end
  elseif e == "PLAYER_REGEN_ENABLED" and DB.pendingReset then DB.pendingReset = nil; fullWorld(); active = nil; info(e)
  else info(e) end
end)
```

**10.3 What each result decides.**

| Result | Decides |
|---|---|
| `/etrace` opens its own OS window, or `/aqs window` prints a window | CreateWindow works, and §9 becomes the preferred design |
| `ResizeConstraints 0` lets the window span | The no-external-app path is viable |
| FPS A, B, C | Whether 3D cost follows the window (B ≈ C) or WorldFrame (C ≈ A) |
| `split` leaves the world on one monitor with the character centred | WorldFrame is movable on 71139, and the `nil` anchor works |
| `IsProtected` is true in combat; `provoke` logs `ADDON_ACTION_BLOCKED` | The combat lock is confirmed |
| Tank clicks log `combat=true` | The tank stays interactive in combat |
| After a window resize: the world and tank positions | The layout keying and the re-apply rules in §4-5 |
| The world fills the window after logout and re-login | No stuck layout cache |
| `phys=` against `window=` and `UIParent` | Which canvas source to trust |

Results print to chat and save to `AqScreenProbeDB`. Reading that file needs the owner's OK. Alternatively, port the probe to `/aquarium screen` under `REPO/AzerothAquarium/Capture/`, so results land in the approved `AzerothAquarium.lua` capture path.

**10.4 Questions for the owner.**
1. How many monitors do you have? Give each one's resolution, its side, and whether their heights or top edges line up.
2. Is Offhand enabled and spanned today? Its saved data exists (§3).
3. Is a visible title bar acceptable, with dragging the window across at every launch? Or would you accept Offhand's optional Companion, which is an external app?
4. Should the tank pause or drop to icons in combat and in instances? (§6)

## Sources

Local, primary (VERIFIED where cited):
- Blizzard UI 71139: `UI/Blizzard_FrameXML/Shared/CinematicFrame.lua`, `UI/Blizzard_FrameXML/MovieFrame.lua`, `UI/Blizzard_SharedXML/DebugBarManager.lua`, `UI/Blizzard_SettingsDefinitions_Shared/Graphics.lua`, `UI/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua`, `UI/Blizzard_UIParentUtil/UIParentUtil.lua`, `UI/Blizzard_CombatText/Shared/CombatText.lua`, `UI/Blizzard_SharedXML/ToolWindowOwnerMixin.lua`, `UI/Blizzard_EventTrace/Blizzard_EventTrace.lua`, `UI/Blizzard_DebugTools/Blizzard_TableInspector.lua`, `UI/Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml`.
- Generated docs 71139: `DOC/SimpleScriptRegionResizingAPIDocumentation.lua`, `DOC/SimpleScriptRegionAPIDocumentation.lua` (`IsAnchoringRestricted` :400, `IsProtected` :540-552), `DOC/SimpleFrameScriptObjectAPIDocumentation.lua`, `DOC/SimpleFrameAPIDocumentation.lua`, `DOC/ForbiddenAspectConstantsDocumentation.lua`, `DOC/FrameScriptDocumentation.lua`, `DOC/VideoDocumentation.lua`, `DOC/ScreenDocumentation.lua` (:19,38,47).
- ForeverAPI dump 70862: `FA/api.json` (functions, objects, events, meta), `FA/cvars.md`, `FA/restrictions.md`.
- Client files: `CFG` (lines 48, 85, 131 only); `OH/` (README.md, CHANGELOG.md, LICENSE, Offhand_Forever.toc, Core/Viewport.lua, Core/Init.lua, Core/LearnedAddonWindows.lua, UI/Onboarding.lua, Locales/enUS.lua), read for evidence only.
- Repo: `REPO/AGENTS.md`, `REPO/STATE.md`, `REPO/AzerothAquarium/UI/TankWindow.lua`, `REPO/docs/design/gdd.md`, `REPO/docs/design/owner-forks.md`, `REPO/docs/design/ui-style.md`, `REPO/docs/research/forever-api.md`, `REPO/docs/research/curator-addon.md`, `REPO/docs/research/insaniquarium-virtual-tank.md` (:17,73: the original screensaver is a separate program).

Web (LEAD unless noted; fetched 2026-12-01, wiki copies in `SCR/web/`):
- https://warcraft.wiki.gg/wiki/UIOBJECT_WorldFrame
- https://warcraft.wiki.gg/wiki/API_ScriptRegion_IsProtected
- https://warcraft.wiki.gg/wiki/API:CreateWindow
- https://warcraft.wiki.gg/wiki/API:Frame_SetWindow (added 10.2.0)
- https://warcraft.wiki.gg/wiki/Console_variables (`ResizeConstraints` 10.2.0; secure CVars "cannot be set in combat")
- https://warcraft.wiki.gg/wiki/CVar_gxMaximize (stale for Forever)
- https://www.curseforge.com/wow/addons/offhand
- https://www.curseforge.com/wow/addons/midnight-viewport
- https://www.curseforge.com/wow/addons/auralin-viewport
- https://www.curseforge.com/wow/addons/sunn-viewport-art
- https://www.wowinterface.com/forums/showthread.php?p=335847 (viewport addons and cinematics, 2020)
- https://us.forums.blizzard.com/en/wow/t/non-combat-ui-elements-on-a-second-monitor/1352770
- https://us.forums.blizzard.com/en/wow/t/is-it-possible-to-stretch-wow-across-two-screens-side-by-side/336414
- https://us.forums.blizzard.com/en/wow/t/cant-resize-game-in-windowed-mode-to-not-match-monitor-aspect-ratio/1782283
- https://worldofwarcraft.blizzard.com/en-us/news/23558957/policy-update-for-input-broadcasting-software
