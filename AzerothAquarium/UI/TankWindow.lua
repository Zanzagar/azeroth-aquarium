-- Tank window: a movable, resizable window whose water layer draws the tank's swimmers. Its chrome is
-- Blizzard's own ButtonFrameTemplate (docs/design/ui-style.md section 4; section 8, steps M1-M7):
-- the template's frame, portrait, title and close button, with the water well in its Inset. The title band moves it.
-- The render mode picks the look, saved per character in charDB.ui.renderMode:
--   "2d"      each fish is its item icon, mirrored to face its swim direction (the default until
--             /aquarium bench says the 3D look is affordable);
--   "scene"   the hybrid look (docs/design/owner-forks.md#decided-fish-look-2026-12-01) with every
--             fish an actor in one ModelScene;
--   "models"  the hybrid look with one PlayerModel per fish.
-- In both 3D modes a fish keeps its icon sprite while its model loads, when no body fits it, when
-- its model fails, or past the model cap (UI/Renderer3D.lua).
-- A sprite shows what its fish is: grade, mood, sheen and mark (docs/design/gdd.md:675-692). Compact mode leaves the title
-- band and the water.
local _, ns = ...

local TankWindow = {}
ns.TankWindow = TankWindow

local Kit = ns.Kit

TankWindow.RENDER_MODES = { "2d", "scene", "models" }
local VALID_MODE = { ["2d"] = true, scene = true, models = true }

local FRAME_NAME = "AzerothAquariumTankFrame"
local TITLE = "Azeroth Aquarium"
local DEFAULT_W, DEFAULT_H, MIN_W, MIN_H, MAX_W, MAX_H = 520, 340, 320, 220, 1600, 1000
-- The portrait (docs/design/ui-style.md section 4, item 1): Trade_Fishing, fileID 136245 (ui-style.md:187; the
-- client's own Fishing icon: docs/research/forever-api.md:341), else the TOC's icon INV_Misc_Fish_02, fileID 133888
-- (AzerothAquarium.toc:6; docs/research/wow-assets.md:140).
local PORTRAIT, PORTRAIT_FALLBACK = 136245, 133888
-- Open and close sounds (ui-style.md row 1): SOUNDKIT.IG_CHARACTER_INFO_OPEN and _CLOSE
-- (UI/Blizzard_SharedXML/Mainline/SoundKitConstants.lua:36-37), as Forever's Legacy window plays them
-- (UI/Blizzard_LegacySystem/Blizzard_LegacySystem.lua:23,54).
local SOUND_OPEN, SOUND_CLOSE = 839, 840
local SOUND_COMPACT = 856 -- in and out of compact mode (row 4): IG_MAINMENU_OPTION_CHECKBOX_ON (:48)
-- The lantern, the Watch view's toggle (ui-style.md row 36): INV_Misc_Lantern_01, fileID 134249
-- (docs/research/wow-assets.md:340).
local LANTERN_ICON = 134249
local GRABBER = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up"
local GRABBER_DOWN = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down"
local GRABBER_HL = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight"
local GLINT = 131010 -- Interface\Cooldown\star4, a star of four points (docs/research/wow-assets.md:213)

-- TUNABLE: numbers and small rules that no document gives. Provisional defaults.
local TUNABLE = {
  provisional = true,
  -- How far the well begins below the window's top. It leaves the subheader 56, where Forever's stable gives its own 50,
  -- from 20 to its scene at 72 (UI/Blizzard_StableUI/Camelot/Blizzard_StableUI.xml:109-121).
  wellTop = 78,
  -- What the paused line says while a restriction alone holds the tank, a fight outside an instance: nothing. A fight is
  -- short, and the line would only flicker.
  fightLine = false,
  -- The colour of a fish that makes up after a sulk, by K50's name for it. It makes half, as a peckish one does
  -- (docs/design/gdd.md:318-320, where its "colour returns").
  makingUp = "Peckish",
  -- Where each grade from Runt to Colossal lies between the sizes that K68 gives those two: in even steps, so that each looks
  -- as much larger than the last.
  gradeStep = { 0, 0.2, 0.4, 0.6, 0.8, 1 },
  -- A glint's size as a part of its sprite's: large enough to see on a small fish, and the icon stays easy to read.
  glint = 0.5,
}
TankWindow.TUNABLE = TUNABLE

-- How far below the window's top ButtonFrameTemplate begins its Inset (SharedUIPanelTemplates.xml:714-718), and the Watch
-- view its well. In compact mode the well begins where Blizzard has it without its attic (PANEL_INSET_TOP_OFFSET,
-- SharedUIPanelTemplates.lua:8), under the title in the classic box too.
local INSET_TOP, COMPACT_TOP = 60, 24
-- How far above the window's bottom the well ends: where the template's Inset does, over the button bar.
local INSET_BOTTOM = 26

-- The water tint, our one own-drawn layer (ui-style.md section 4, item 5.2; Rule 3): a vertical gradient, deep at the
-- bottom to shallow at the top. The Watch view shows it at night (idle-progression.md section 2.1: night is a state, not
-- a clock): the same gradient darkened by NIGHT_SHADE, so night adds no colour of its own.
local WATER_DEEP, WATER_SHALLOW = { 0.02, 0.10, 0.20 }, { 0.10, 0.38, 0.55 }
local DAY_SHADE, NIGHT_SHADE = 1, 0.4

local function tintWater(water, shade)
  local d, s = WATER_DEEP, WATER_SHALLOW
  water:SetGradient("VERTICAL", CreateColor(d[1] * shade, d[2] * shade, d[3] * shade, 1),
    CreateColor(s[1] * shade, s[2] * shade, s[3] * shade, 1))
end

-- Older Blizzard art for a client without ButtonFrameTemplate: the classic dialog box's edge and dark fill
-- (docs/research/wow-assets.md:198-199, and its fallback backdrop at :483).
local DIALOG_EDGE = "Interface\\DialogFrame\\UI-DialogBox-Border"
local DIALOG_FILL = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark"

-- The window: Blizzard's ButtonFrameTemplate (ui-style.md section 4, item 1; SharedUIPanelTemplates.xml:711-719, which
-- Forever loads for camelot: Blizzard_SharedXML.toc:193): its frame, portrait, centred GameFontNormal title, close
-- button and Inset. A client without it gets the classic dialog box instead, with a title, a well where the template
-- has its Inset, and Blizzard's close button when it has one (Rule 7: older Blizzard art, never our own). Returns the
-- frame and its parts: the well, the close button (or nil), the well's own border (or nil), the frame that holds the
-- title, how far the title reaches down, how far the well stays from the window's left and right side, and from its bottom
-- without a button bar, and whether it has Blizzard's portrait.
local function makeWindow()
  local f = Kit.Make("Frame", FRAME_NAME, UIParent, "ButtonFrameTemplate")
  if f then
    f:SetTitle(TITLE) -- TitledPanelMixin (UI/Blizzard_SharedXML/PortraitFrame.lua:12)
    f:SetPortraitToAsset(Kit.HasFile(PORTRAIT) and PORTRAIT or PORTRAIT_FALLBACK) -- PortraitFrameMixin (:47)
    return f, { well = f.Inset, close = f.CloseButton, border = f.Inset.NineSlice, title = f.TitleContainer,
      titleEnds = 20, left = 4, right = 6, bottom = 4, portrait = true } -- SharedUIPanelTemplates.lua:4-6
  end
  f = Kit.Make("Frame", FRAME_NAME, UIParent, "BackdropTemplate")
  if f then
    f:SetBackdrop({ bgFile = DIALOG_FILL, edgeFile = DIALOG_EDGE, tile = true, tileSize = 32, edgeSize = 24,
      insets = { left = 6, right = 6, top = 6, bottom = 6 } })
  else
    f = CreateFrame("Frame", FRAME_NAME, UIParent)
  end
  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", f, "TOP", 0, -11)
  title:SetText(TITLE)
  local close = Kit.Make("Button", nil, f, "UIPanelCloseButtonNoScripts") -- SharedUIPanelTemplates.xml:134-140
  if close then close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2) end
  -- The title's band, clear of the close button and of the lantern, which begins at 24.
  local band = CreateFrame("Frame", nil, f)
  band:SetHeight(17)
  band:SetPoint("TOPLEFT", f, "TOPLEFT", 30, -7)
  band:SetPoint("TOPRIGHT", f, "TOPRIGHT", -30, -7)
  return f, { well = CreateFrame("Frame", nil, f), close = close, title = band, titleEnds = 24, left = 7, right = 7, bottom = 7 }
end

-- The two frames round the well that others fill (UI/TankBar.lua). The subheader lies between the title and the well, as the
-- stable's, which ends 2 above its scene (ui-style.md section 4, item 6). The button bar lies in the template's bottom band
-- (item 7), where the template's own buttons go, 4 up and 22 high (MagicButton_OnLoad, SharedUIPanelTemplates.lua:32-39).
-- The resize grip keeps the corner.
-- The subheader is level with the window, as the Inset is (useParentLevel), so what it draws in the lower layers stays
-- under the window's own text and the lantern.
local BAR_END = 22 -- how far the button bar ends before the window's right side: the grip's 16, its margin of 4, and 2 between
local function makeBands(f, parts)
  local subheader, bar = CreateFrame("Frame", nil, f), CreateFrame("Frame", nil, f)
  subheader:SetFrameLevel(f:GetFrameLevel())
  subheader:SetPoint("TOPLEFT", f, "TOPLEFT", parts.left, -parts.titleEnds)
  subheader:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -parts.left, 2 - TUNABLE.wellTop)
  bar:SetHeight(22)
  bar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", parts.left, 4)
  bar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -BAR_END, 4)
  return subheader, bar
end

-- Where the well begins below the window's top and ends above its bottom. An anchor takes the place of the last one at its own
-- corner, as MagicButton_OnLoad moves its button (SharedUIPanelTemplates.lua:32-39), so the well is never without a place.
local function placeWell(self, top, bottom)
  local f, parts = self.frame, self.parts
  self.well:SetPoint("TOPLEFT", f, "TOPLEFT", parts.left, -top)
  self.well:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -parts.right, bottom)
end

-- Blizzard's window whole, as it comes, or without its portrait and the streaks under the title, whose width the title then
-- has to itself: by Blizzard's own functions, those for a window with two buttons in its corner (SharedUIPanelTemplates.lua:
-- 74-88, 101-109, 127-135). They move the Inset too, so the well is placed after them. What fails here is told and tried
-- again as any other part is (restoreAppearance). A window without compact mode, or not yet in it, needs none of this.
local CHROME = {
  [true] = { "ButtonFrameTemplateMinimizable_ShowPortrait", "ButtonFrameTemplate_ShowAttic" },
  [false] = { "ButtonFrameTemplateMinimizable_HidePortrait", "ButtonFrameTemplate_HideAttic" },
}
local function wearChrome(self, whole)
  if self.whole == whole or not self.parts.portrait then return end
  local f, title = self.frame, self.parts.title
  self.whole = nil -- neither, if one of these fails
  for _, name in ipairs(CHROME[whole]) do
    local change = ns.Env.resolve(name)
    if change then change(f) end
  end
  title:SetPoint("TOPLEFT", f, "TOPLEFT", whole and 58 or 0, -1)
  title:SetPoint("TOPRIGHT", f, "TOPRIGHT", whole and -24 or 0, -1)
  self.whole = whole
end

-- The border whose corner has room for two buttons, which ButtonFrameTemplateMinimizable wears (SharedUIPanelTemplates.xml:
-- 731-735). When it fails the window lacks nothing else, and the next open tries again. Returns whether it is there, and why not.
local function roomForTwo(self)
  local wear = self.parts.portrait and ns.Env.resolve("ButtonFrameTemplateMinimizable_ShowPortrait")
  local ok, err = true, nil
  if wear then ok, err = pcall(wear, self.frame) end
  self.cornerPending = not ok
  return ok, err
end

-- The lantern's tooltip, in Blizzard's tooltip helpers (ui-style.md row 13: UI/Blizzard_SharedXML/
-- SharedTooltipTemplates.lua:128-166): the view's name, the "When AFK" choice (UI/Options.lua) and where to change it,
-- and in grey that Night Watch finds come later (idle-progression.md section 2.1, The setting). Anchored as
-- UIButtonMixin anchors its own tooltips (UI/Blizzard_SharedXML/Shared/Button/UIButtonTemplate.lua:27).
local function showLanternTooltip(button)
  local tooltip = ns.Env.resolve("GameTooltip")
  if not tooltip then return end
  tooltip:SetOwner(button, "ANCHOR_RIGHT")
  ns.Env.call("GameTooltip_SetTitle", tooltip, "Watch view")
  ns.Env.call("GameTooltip_AddNormalLine", tooltip, "When AFK: " .. ns.Options.AfkLabel(ns.Away.Choice()))
  ns.Env.call("GameTooltip_AddInstructionLine", tooltip, "Change it in Options > AddOns > Azeroth Aquarium")
  ns.Env.call("GameTooltip_AddDisabledLine", tooltip, "Night Watch finds arrive in a later update")
  tooltip:Show()
end

-- The lantern's button: Blizzard's SquareIconButtonTemplate (UI/Blizzard_SharedXML/Shared/Button/
-- IconButtonTemplate.xml:40-57, loaded for every game type: Blizzard_SharedXML.toc:75-76) wearing the lantern. A client
-- without it (Rule 7) gets the template rebuilt from the files its own XML names, at its sizes (Rule 2: :24-29, 42, 44,
-- 53-54 and 56; their rows in the client's file manifest, build 1.60.1.71139, are 796424, 796423 and 130757: ui-style.md
-- Sources [S3]).
local SQUARE_UP, SQUARE_DOWN = "Interface\\Buttons\\UI-SquareButton-Up", "Interface\\Buttons\\UI-SquareButton-Down"
local SQUARE_HIGHLIGHT = "Interface\\Buttons\\UI-Common-MouseHilight"

local function makeLantern(parent)
  local button = Kit.Make("Button", nil, parent, "SquareIconButtonTemplate")
  if button then
    button:SetIcon(LANTERN_ICON) -- IconButtonMixin:SetIcon (IconButtonTemplate.lua:40-42)
    return button
  end
  button = CreateFrame("Button", nil, parent)
  button:SetSize(32, 32)
  button:SetNormalTexture(SQUARE_UP)
  button:SetPushedTexture(SQUARE_DOWN)
  button:SetHighlightTexture(SQUARE_HIGHLIGHT, "ADD")
  local icon = button:CreateTexture(nil, "OVERLAY")
  icon:SetSize(16, 16)
  icon:SetPoint("CENTER")
  icon:SetTexture(LANTERN_ICON)
  button.Icon = icon
  return button
end

-- The character's saved window layout, created when missing; nil while the saved data is read-only (a newer addon
-- version's), so not even an empty table is written into it.
local function savedLayout()
  local db = ns.charDB
  if not db or ns.readOnly then return nil end
  db.ui = db.ui or {}
  db.ui.tank = db.ui.tank or {}
  return db.ui.tank
end

-- Never while the Watch view fills the screen: that is not the window's layout.
local function saveLayout(frame)
  if TankWindow.stash and not TankWindow.stash.placed then return end
  local layout = savedLayout()
  if not layout or ns.readOnly then return end
  layout.w, layout.h = frame:GetWidth(), frame:GetHeight()
  local cx, cy = frame:GetCenter()
  local ux, uy = UIParent:GetCenter()
  if cx and ux then layout.x, layout.y = cx - ux, cy - uy end
end

-- The character's saved UI table, or nil. Reading never creates it.
local function savedUI()
  local db = ns.charDB
  return type(db) == "table" and type(db.ui) == "table" and db.ui or nil
end

-- One saved UI field, written unless the saved data is read-only (a newer addon version's).
-- renderMode and modelCap arrived with character schema 2 (Core/SavedData.lua); both are read with
-- validation and defaults, so a missing or bad value means the default.
local function saveUI(key, value)
  local db = ns.charDB
  if type(db) ~= "table" or ns.readOnly then return end
  if type(db.ui) ~= "table" then db.ui = {} end
  db.ui[key] = value
end

local function validCap(n)
  return type(n) == "number" and n >= 0 and n < math.huge and n == math.floor(n)
end

-- The render mode in use: this session's choice, else the saved one, else "2d".
function TankWindow:GetRenderMode()
  if self.renderMode then return self.renderMode end
  local ui = savedUI()
  local saved = ui and ui.renderMode
  return VALID_MODE[saved] and saved or "2d"
end

-- mode: "2d", "scene" or "models". Saves it for the character and switches the look at once (or
-- when the window is created). Returns false, changing nothing, for anything else.
function TankWindow:SetRenderMode(mode)
  if not VALID_MODE[mode] then return false end
  self.renderMode = mode
  saveUI("renderMode", mode)
  self:ApplyRenderMode()
  return true
end

-- The most models drawn at once: this session's choice, else the saved one, else the renderer's
-- default (12).
function TankWindow:GetModelCap()
  if self.modelCap then return self.modelCap end
  local ui = savedUI()
  local saved = ui and ui.modelCap
  return validCap(saved) and saved or ns.Renderer3D.DEFAULT_CAP
end

-- n: a whole number >= 0 (0 draws every fish as a sprite). Returns false, changing nothing, otherwise.
function TankWindow:SetModelCap(n)
  if not validCap(n) then return false end
  self.modelCap = n
  saveUI("modelCap", n)
  for _, r in pairs(self.renderers or {}) do r:SetCap(n) end
  return true
end

-- Release the old look's models and pick the renderer for the current mode (nil for "2d"). Each 3D
-- back end is made once and keeps its pooled widgets across switches. The scene back end's
-- full-size ModelScene is shown only while scene is the look (verifier renderer-1).
function TankWindow:ApplyRenderMode()
  if not self.frame then return end
  local mode = self:GetRenderMode()
  if self.renderer then self.renderer:ReleaseAll() end
  self.renderer = nil
  if mode ~= "2d" then
    self.renderers = self.renderers or {}
    if not self.renderers[mode] then
      self.renderers[mode] = ns.Renderer3D.new(self.layer, { mode = mode, cap = self:GetModelCap() })
    end
    self.renderer = self.renderers[mode]
  end
  for _, r in pairs(self.renderers or {}) do
    if r.scene then r.scene:SetShown(r == self.renderer) end
  end
end

-- The window's own look, full or compact, after the Watch view or after the other one. Each part takes it whatever happens to
-- the others, and the next open mends what failed.
local function restoreAppearance(self)
  local compact = self:IsCompact()
  local restored, firstError = true, nil
  local function try(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok and restored then restored, firstError = false, err end
  end
  try(self.grip.Show, self.grip)
  if self.compactButton then try(self.compactButton.Show, self.compactButton) end
  try(tintWater, self.water, DAY_SHADE)
  try(wearChrome, self, not compact)
  if compact then
    try(placeWell, self, COMPACT_TOP, self.parts.bottom)
  else
    try(placeWell, self, TUNABLE.wellTop, INSET_BOTTOM)
  end
  for _, part in ipairs({ self.subheader, self.buttonBar, self.lantern }) do try(part.SetShown, part, not compact) end
  self.appearancePending = not restored
  return restored, firstError
end

-- Compact mode (docs/design/ui-style.md section 4, item 9): the title band and the water, which takes the room of the
-- subheader and the button bar. It lasts for the session, whatever closes the window or fills the screen meanwhile. Without
-- Blizzard's button for it there is none, for nothing else could end it.
function TankWindow:IsCompact() return self.compact == true end

function TankWindow:SetCompact(compact)
  local button = self.compactButton
  if not button then return end
  if compact then button:Minimize() else button:Maximize() end -- first: one that fails leaves the window as it was
  self.compact = compact == true
  if self.watching then return end -- the view has its own look, and leaving it brings this one
  local ok, err = restoreAppearance(self)
  if not ok then error(err, 0) end
end

-- How wide the button bar is, for what stands in it.
function TankWindow:BarWidth() return self.frame:GetWidth() - self.parts.left - BAR_END end

-- The paused line's row, PAUSED_ROW below the window's top: beside the lantern, under the water's name (UI/TankBar.lua). It
-- ends `right` before the window's right side, where that has something of its own.
local LANTERN_ROW, PAUSED_ROW = 40, 47 -- where the middle of each lies
function TankWindow:PlacePausedLine(right)
  self.pausedText:SetPoint("LEFT", self.lantern, "RIGHT", 6, LANTERN_ROW - PAUSED_ROW)
  self.pausedText:SetPoint("RIGHT", self.frame, "TOPRIGHT", -right, -PAUSED_ROW)
end

-- What others put on the window ---------------------------------------------------------------------------------------
-- UI/TankBar.lua and UI/MoteView.lua build their parts in Attach(TankWindow), at the end of Create: on frame, subheader,
-- buttonBar and layer, the water. A part that fails is recorded and told to the client's error handler, and costs the
-- window nothing else.
local function report(where, err)
  if ns.Probe then ns.Probe.RecordError(where, err) end
  geterrorhandler()(err)
end

local function attach(name)
  local part = ns[name]
  if not part or not part.Attach then return end
  local ok, err = pcall(part.Attach, TankWindow)
  if not ok then report("Tank:" .. name, err) end
end

local onFrame = {} -- { fn =, failed = whether its failure has been told }

-- fn(elapsed, w, h) runs on each frame the window draws, after the fish: the seconds since the last one, and the water's
-- size. One that fails is told of once, not sixty times a second.
function TankWindow.OnFrame(fn) onFrame[#onFrame + 1] = { fn = fn } end

local function runOnFrame(elapsed, w, h)
  for i = 1, #onFrame do -- as many as there are now: one that a frame brings begins with the next
    local part = onFrame[i]
    local ok, err = pcall(part.fn, elapsed, w, h)
    if not ok and not part.failed then
      part.failed = true
      report("Tank:frame", err)
    end
  end
end

-- Why the tank stands still, in words, or false. A player who is away reads that he is, wherever he is, as before there was
-- another reason. In a dungeon Ticker's reason is "restricted", as in a fight: the client keeps a restriction of its own on
-- there (Adapters/Ticker.lua). So the place decides.
local AWAY_LINE, INSTANCE_LINE = "Paused while away", "Paused in an instance"
local function pausedLine()
  if ns.Away.IsAway() then return AWAY_LINE end
  local reason = ns.Ticker.Reason()
  if reason == "instance" then return INSTANCE_LINE end
  return reason == "restricted" and (ns.Env.inInstance() and INSTANCE_LINE or TUNABLE.fightLine)
end

function TankWindow:Create(tank)
  if self.frame then return self.frame end
  self.tank = tank
  self.sprites = {}  -- swimmer id -> texture
  self.free = {}     -- hidden textures for reuse (WoW never frees textures)
  self.glints = {}   -- sprite -> the star that is pooled with it, once it has had one
  self.pictures = {} -- sprite -> the file it wears

  -- Keep the controls usable even if the probe failed to load.
  local guard = ns.Probe and ns.Probe.Guard or function(_, fn) return fn end
  local f, parts = makeWindow()
  local well, close, border = parts.well, parts.close, parts.border
  self.frame, self.well, self.parts = f, well, parts
  self.whole, self.compact = true, false -- as it comes (wearChrome, SetCompact)
  local layout = savedLayout() or {}
  f:SetSize(layout.w or DEFAULT_W, layout.h or DEFAULT_H)
  -- Any place the client's layout cache gave the window when it was made is cleared first (see SetUserPlaced below).
  f:ClearAllPoints()
  f:SetPoint("CENTER", UIParent, "CENTER", layout.x or 0, layout.y or 0)
  f:SetFrameStrata("MEDIUM")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:SetResizable(true)
  f:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
  -- The window keeps its own layout (savedLayout), so it stays out of the client's layout cache, where a frame moved or
  -- sized by the mouse goes, as Blizzard's frames that keep their own position do
  -- (UI/Blizzard_DamageMeter/DamageMeterSourceWindow.lua:142-146; UI/Blizzard_TimeManager/Mainline/
  -- Blizzard_TimeManager.lua:613-620). Then a logout with the Watch view open stores nothing there. Said once the
  -- window is movable and resizable, as every one of those frames already is.
  f:SetUserPlaced(false)
  -- A click on the window, the water included, is presence. Only the title band moves it (ui-style.md section 4, item 3), and
  -- not while the Watch view is up. The band takes the clicks on the title, so it tells of them itself.
  local function present() ns.Away.Presence("click") end
  f:EnableMouse(true)
  f:SetScript("OnMouseDown", present)
  self.titleBand = Kit.DragBand(f, parts.title, function() return not self.watching end, saveLayout)
  self.titleBand:HookScript("OnMouseDown", present)
  f:Hide()
  table.insert(UISpecialFrames, FRAME_NAME) -- Escape closes it

  self.subheader, self.buttonBar = makeBands(f, parts)

  -- The water well is the template's Inset (ui-style.md section 4, item 5). Its first layer of ours is the water
  -- tint (item 5.2): a vertical gradient, darker at depth, drawn in the Inset over the Inset's own background
  -- (BACKGROUND sublevel -5: SharedUIPanelTemplates.xml:394-396). Opaque while no backdrop art lies under it.
  local water = well:CreateTexture(nil, "BACKGROUND")
  water:SetAllPoints(well)
  water:SetColorTexture(1, 1, 1, 1)
  tintWater(water, DAY_SHADE)
  self.water = water

  -- The template's close button hides through HideUIPanel, which refuses addon code in combat (ui-style.md
  -- section 1, Rule 1): ours is a plain Hide, which works in combat too.
  -- ExitWatch handles a closing click after the deadline check in WatchClosed.
  local function watchClick()
    if not self.watching then ns.Away.Presence("click") end
  end
  if close then
    close:SetScript("OnClick", guard("Tank:close", function()
      watchClick()
      self:Hide()
    end))
  end

  -- The fish layer fills the well and clips its children, so fish never draw outside the glass.
  local layer = CreateFrame("Frame", nil, well)
  layer:SetAllPoints(well)
  layer:SetClipsChildren(true)
  self.layer = layer

  -- Over the fish: Blizzard's shadow on the well's edges, then the Inset's own border (ui-style.md section 4, item
  -- 5.6), as Forever's stable lays them over its model (UI/Blizzard_StableUI/Camelot/Blizzard_StableUI.xml:160-171).
  -- The renderers' ModelScene and PlayerModels are the layer's children, a level above it. The next two levels are
  -- UI/MoteView.lua's: the water that feels the mouse, and the motes on it (item 5.5). So the shadow goes four levels above
  -- the layer, as Blizzard's ScrollBox lifts its shadows over its content
  -- (UI/Blizzard_SharedXML/Shared/Scroll/ScrollBox.lua:46), and the border one more.
  local shadow = Kit.Make("Frame", nil, well, "ShadowOverlayTemplate") -- SharedUIPanelTemplates.xml:163
  if shadow then
    shadow:SetAllPoints(well)
    shadow:SetFrameLevel(layer:GetFrameLevel() + 4)
  end
  if border then border:SetFrameLevel(layer:GetFrameLevel() + 5) end

  local grip = CreateFrame("Button", nil, f)
  grip:SetFrameLevel(layer:GetFrameLevel() + 6) -- in compact mode the well reaches under it, border and all
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 4)
  grip:SetNormalTexture(GRABBER)
  grip:SetPushedTexture(GRABBER_DOWN)
  grip:SetHighlightTexture(GRABBER_HL)
  grip:SetScript("OnMouseDown", function()
    ns.Away.Presence("click")
    if not self.watching then f:StartSizing("BOTTOMRIGHT") end
  end)
  grip:SetScript("OnMouseUp", function()
    f:StopMovingOrSizing()
    f:SetUserPlaced(false)
    saveLayout(f)
  end)
  self.grip = grip

  -- The lantern (ui-style.md row 36), in the subheader's left part, clear of the portrait (62 px wide from x -5:
  -- SharedUIPanelTemplates.xml:581-584). A click counts as presence unless it closes the view during an AFK spell, when
  -- the view must stay shut (asap-plan.md section 2.4).
  -- The template's own OnClick, UIButtonMixin's, would play 856 with no mute (UIButtonTemplate.lua:12-18;
  -- ui-style.md Rule 5), so ours replaces it: the view's 839 and 840 are the lantern's sounds.
  local lantern = makeLantern(f)
  lantern:SetPoint("TOPLEFT", f, "TOPLEFT", 62, -24)
  lantern:SetScript("OnClick", guard("Tank:lantern", function()
    watchClick()
    self:ToggleWatch("lantern")
  end))
  lantern:SetScript("OnEnter", showLanternTooltip)
  lantern:SetScript("OnLeave", function() ns.Env.call("GameTooltip_Hide") end) -- GameTooltip.lua:618-622
  -- Closing the view into compact mode hides it under the mouse, and no source says whether it then hears OnLeave.
  lantern:SetScript("OnHide", function(button)
    local tooltip = ns.Env.resolve("GameTooltip")
    if tooltip and tooltip:IsOwned(button) then tooltip:Hide() end
  end)
  self.lantern = lantern

  -- Blizzard's two buttons for compact mode, left of the red X (row 4; UI/Blizzard_Communities/CommunitiesFrame.xml:354-357).
  -- Their own scripts play 856 with no mute (SharedUIPanelTemplates.xml:1070-1095; ui-style.md Rule 5), so ours replace both.
  local compactButton = Kit.Make("Frame", nil, f, "MaximizeMinimizeButtonFrameTemplate")
  if compactButton then
    if close then
      compactButton:SetPoint("RIGHT", close, "LEFT", 0, 0)
    else
      compactButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2) -- where the classic box has its red X
    end
    for part, compact in pairs({ MinimizeButton = true, MaximizeButton = false }) do
      compactButton[part]:SetScript("OnClick", guard("Tank:compact", function()
        present()
        Kit.Sound(SOUND_COMPACT)
        self:SetCompact(compact)
      end))
    end
    local ok, err = roomForTwo(self) -- without the compact button the window keeps the border it came with
    if not ok then report("Tank:chrome", err) end
  end
  self.compactButton = compactButton
  placeWell(self, TUNABLE.wellTop, INSET_BOTTOM)

  -- The paused line (asap-plan.md section 2.5; idle-progression.md section 2.1, Pause the tank) in the subheader, beside
  -- the lantern, in Blizzard's disabled font object, on one line. OnUpdate shows it and says why (pausedLine). It and the
  -- lantern belong to the window, not to the subheader: that one hides under the Watch view, which the lantern closes.
  -- The fish keep swimming while it shows.
  local paused = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  paused:SetJustifyH("LEFT")
  paused:SetWordWrap(false)
  paused:SetText(AWAY_LINE)
  paused:Hide()
  self.pausedText = paused
  self:PlacePausedLine(10)

  f:SetScript("OnUpdate", function(_, elapsed) self:OnUpdate(elapsed) end)
  -- Hidden windows hold no models (docs/design/gdd.md §7: "models clear on hide"), hidden with the whole UI too.
  f:HookScript("OnHide", function() if self.renderer then self.renderer:ReleaseAll() end end) -- Kit.DragBand has its own
  -- The window closes when its own shown state goes, whoever hides it: our code, or the client, which hides every shown
  -- frame in UISpecialFrames at Escape and on its own (UIParentPanelManager.lua:1106-1116). OnHide cannot tell that: it
  -- follows visibility, so it also runs when only UIParent hides (Alt-Z: UI/Blizzard_ChatFrameBase/Mainline/
  -- FloatingChatFrame.lua:119), it can come late (UI/Blizzard_SharedXML/HelpTip.lua:415), and [I] it does not run at all
  -- for a window hidden while the whole UI already is. So the shown state is checked after each call that can change it:
  -- Show, Hide and SetShown are all the client has (ForeverAPI docs/widgets/Frame.md:111,210,219).
  local shown = f:IsShown()
  local checkShown = guard("Tank:hide", function()
    if f:IsShown() == shown then return end
    shown = not shown
    if not shown then self:OnClosed() end
  end)
  for _, method in ipairs({ "Show", "Hide", "SetShown" }) do hooksecurefunc(f, method, checkShown) end
  -- A loading screen is up from PLAYER_LEAVING_WORLD to PLAYER_ENTERING_WORLD, where the client closes every window
  -- itself. Whether its own frame hears that event before this window or after it is not known here, so loading, which
  -- hiddenBy and OnAwayAction ask, lasts until the next frame, or through another loading screen that begins before it.
  -- Then the last open or close Sim/Away asked for meanwhile is done, unless the view has opened or closed since.
  local screens = 0
  -- MovieFrame's OnHide shows UIParent and closes windows before our post-hook runs
  -- (UI/Blizzard_FrameXML/MovieFrame.lua:59-75, UI/Blizzard_Game/Shared/Game.lua:91-93).
  -- A movie can take over before CinematicStopped (MovieFrame.lua:77-83). Wait for
  -- both to finish so the second UIParent:Show cannot close the restored tank.
  local function restoreTank()
    if self.restoreShown and not self.cinematic and not self.movie then
      self.restoreShown = nil
      if self.appearancePending then restoreAppearance(self) end
      f:Show()
    end
  end
  local movie = ns.Env.resolve("MovieFrame")
  if movie and movie.HookScript then
    movie:HookScript("OnShow", function() self.movie = true end)
    movie:HookScript("OnHide", function()
      self.movie = false
      restoreTank()
    end)
  end
  -- The full-screen cinematic closes windows before hiding UIParent. The start notification
  -- precedes ShowUIPanel (Blizzard_FrameXML/Shared/CinematicFrame.lua:84-89,107).
  local registry = ns.Env.resolve("EventRegistry")
  if registry and registry.RegisterCallback then
    registry:RegisterCallback("CinematicFrame.CinematicStarting", function() self.cinematic = true end, self)
    registry:RegisterCallback("CinematicFrame.CinematicStopped", function()
      self.cinematic = false
      restoreTank()
    end, self)
  end
  -- If the view opened while dead or without control, only a new death or loss is a client close.
  -- ForeverAPI d7ba56e docs/systems/DeathInfo.md:111 and LossOfControl.md:96.
  f:RegisterEvent("PLAYER_ALIVE")
  f:RegisterEvent("PLAYER_CONTROL_GAINED")
  f:RegisterEvent("PLAYER_LEAVING_WORLD")
  f:RegisterEvent("PLAYER_ENTERING_WORLD")
  f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ALIVE" then
      self.alreadyDead = false
    elseif event == "PLAYER_CONTROL_GAINED" then
      self.controlLost = false
    elseif event == "PLAYER_LEAVING_WORLD" then
      screens, ns.Away.loading, self.loadClosed = screens + 1, true, false
    else
      -- With no view to close at world entry, a manual open and Escape before the timer
      -- are both the player's, even if this crossing never called OnClosed.
      if not self.watching then self.loadClosed = true end
      local this = screens
      C_Timer.After(0, guard("Tank:loading", function()
        if this ~= screens then return end
        ns.Away.loading = false
        local action = self.waiting
        self.waiting = nil
        if action and action.kind == "open" and not ns.Away.ConfirmPendingWatch() then return end
        if action then self:OnAwayAction(action) end
      end))
    end
  end)
  ns.Away.Subscribe(guard(nil, function(action) self:OnAwayAction(action) end))
  self:ApplyRenderMode()
  attach("TankBar")
  attach("MoteView")
  return f
end

-- What a fish shows of itself in the icon tank, one meaning for each channel (docs/design/gdd.md:675-692, K50 and K68). A
-- fish that its model draws has UI/Renderer3D.lua's look instead.
local COLOUR = { content = "Content", making = TUNABLE.makingUp, peckish = "Peckish", sulking = "Sulking" } -- names of K50

-- How many times its usual size a fish of this grade is, 1 to 7 as ns.Resident.GRADES has them. A catch that is no resident
-- has none.
local function gradeScale(grade)
  if not grade then return 1 end
  local K68, step = ns.K.K68, TUNABLE.gradeStep[grade]
  if not step then return K68.lunkerScale end
  return K68.gradeScale.Runt + (K68.gradeScale.Colossal - K68.gradeScale.Runt) * step
end

-- What shines: a Gleam, an Opaline or a matched mark (docs/design/gdd.md:683). A Ghost only lets the water through.
local SHINES = { Gleam = true, Opaline = true }
local function shines(swimmer) return SHINES[swimmer.sheen] or swimmer.mark ~= nil end

-- The sprite of this fish, in its present picture: the client may know that of a new item only after the catch.
function TankWindow:SpriteFor(swimmer)
  local sprite, picture = self.sprites[swimmer.id], Kit.Picture(swimmer.icon)
  if not sprite then
    sprite = table.remove(self.free) or self.layer:CreateTexture(nil, "ARTWORK")
    self.sprites[swimmer.id] = sprite
  end
  if self.pictures[sprite] ~= picture then
    sprite:SetTexture(picture)
    self.pictures[sprite] = picture
  end
  return sprite
end

-- How wide a fish is drawn, for the mouse and for what is put on it: its sprite, or the body of its model, which spans its slot
-- (Renderer3D.ActorScale). The renderer keeps the body that a fish had first, so it is asked and not ns.Visuals.
function TankWindow:DrawnSize(swimmer)
  local sprite = self.sprites[swimmer.id]
  if sprite then return sprite:GetWidth() end
  local slot = self.renderer and self.renderer.slots[swimmer.id]
  return math.min(self.layer:GetSize()) * ns.Renderer3D.SlotFraction(swimmer.z) * (slot and slot.look.scale or 1)
end

-- A fish that shines wears a glint: Blizzard's star, steady, for nothing of ours pulses (docs/design/ui-style.md section 5).
-- White, because the gold ones are motes. x, y: the middle of the sprite's upper edge in the water. A fish near the surface has
-- that edge above the glass, so there the star stays just below it.
local function showGlint(self, sprite, x, y, size, waterHeight)
  local glint = self.glints[sprite]
  if not glint then
    glint = self.layer:CreateTexture(nil, "ARTWORK", nil, 7) -- over every fish (sublevelOf), below OVERLAY
    glint:SetTexture(GLINT)
    glint:SetBlendMode("ADD")
    local white = ns.Env.resolve("HIGHLIGHT_FONT_COLOR")
    if white then glint:SetVertexColor(white:GetRGB()) end
    self.glints[sprite] = glint
  end
  glint:SetSize(size, size)
  glint:ClearAllPoints()
  glint:SetPoint("CENTER", self.layer, "BOTTOMLEFT", x, math.min(y, waterHeight - size / 2))
  glint:Show()
end

local function hideGlint(self, sprite)
  if self.glints[sprite] then self.glints[sprite]:Hide() end
end

-- Where a fish lies in its draw layer, whose sublevels go from -8 to 7 (UI/Blizzard_SharedXML/UI.xsd:901-908): one higher for
-- each fish that is farther from the glass. No chamber holds more than 12 (K26).
local function sublevelOf(swimmer, swimmers)
  local behind = 0
  for _, s in ipairs(swimmers) do if s.z > swimmer.z then behind = behind + 1 end end
  return math.min(6, behind - 8)
end

function TankWindow:OnUpdate(elapsed)
  local line = not self.watching and not self:IsCompact() and pausedLine() -- the water has its place in both
  if line then self.pausedText:SetText(line) end
  self.pausedText:SetShown(line ~= false)
  local tank = self.tank
  if not tank then return end
  tank:Step(elapsed)
  local w, h = self.layer:GetWidth(), self.layer:GetHeight()
  if not w or w <= 0 or not h or h <= 0 then return end
  local models = self.renderer -- nil in the 2D look
  if models then models:BeginFrame(elapsed, w, h) end
  local live = {}
  for _, s in ipairs(tank.swimmers) do
    -- A fish its model draws gets no sprite this frame, so the sweep below recycles its old one.
    if not (models and models:Draw(s)) then
      local sprite = self:SpriteFor(s)
      live[s.id] = true
      -- Nearer fish (smaller z) draw larger; size scales with the window (Renderer3D.SlotFraction).
      local size = ns.Util.round(math.floor(math.min(w, h) * (0.10 + 0.06 * (1 - s.z))) * gradeScale(s.grade))
      sprite:SetSize(size, size)
      sprite:ClearAllPoints()
      sprite:SetPoint("CENTER", self.layer, "BOTTOMLEFT", s.x * w, s.y * h)
      if s.facing < 0 then sprite:SetTexCoord(1, 0, 0, 1) else sprite:SetTexCoord(0, 1, 0, 1) end
      sprite:SetDrawLayer("ARTWORK", sublevelOf(s, tank.swimmers))
      -- Each with every frame, so that nothing stays of the fish that wore this sprite before.
      sprite:SetDesaturation(ns.K.K50[COLOUR[s.mood] or "Content"])
      sprite:SetAlpha(ns.K.K68.alpha[s.sheen] or 1)
      if shines(s) then
        showGlint(self, sprite, s.x * w, s.y * h + size / 2, size * TUNABLE.glint, h)
      else
        hideGlint(self, sprite)
      end
      sprite:Show()
    end
  end
  if models then models:EndFrame() end
  for id, sprite in pairs(self.sprites) do
    if not live[id] then
      sprite:Hide()
      hideGlint(self, sprite)
      self.sprites[id] = nil
      self.free[#self.free + 1] = sprite
    end
  end
  runOnFrame(elapsed, w, h)
end

-- The Watch view (docs/design/ui-style.md row 36; docs/design/asap-plan.md section 2.4; docs/design/idle-progression.md
-- section 2.1): the tank window grown to fill the screen inside its own chrome, at strata HIGH, below the DIALOG strata
-- where Blizzard's popups and the logout countdown draw (UI/Blizzard_StaticPopup/StaticPopup.lua:908-910). It never
-- takes the keyboard: Escape reaches it through UISpecialFrames, as it does the window.
function TankWindow:IsWatching() return self.watching == true end

-- Every value of a call, nils included.
local function pack(...) return { n = select("#", ...), ... } end

-- The player's own opens of the view: only a refused one prints why (asap-plan.md section 2.4: "a refused manual open
-- prints one line saying why").
local MANUAL = { lantern = true, slash = true }

-- A plain true (or false) answer from the client; a secret never counts, as in Adapters/Away.lua.
local function plainTrue(v) return not ns.Env.isSecret(v) and v == true end
local function plainFalse(v) return not ns.Env.isSecret(v) and v == false end

-- Why the view cannot open now, or nil: it opens only out of combat and outside instances (ui-style.md row 36).
local function blocked()
  local blocker = ns.Away.WatchBlocker()
  if blocker == "combat" then return "the Watch view opens only out of combat." end
  if blocker == "instance" then return "the Watch view opens only outside instances." end
end

-- GDD probe P35's evidence (docs/design/asap-plan.md section 2.6): each open and close of the view, as the client has
-- the window then: how it came, the strata it draws at, its size against UIParent's, whether it takes the keyboard, and
-- whether one of Blizzard's popups is up (UI/Blizzard_StaticPopup/StaticPopup.lua:1051-1053). ns.Away keeps it beside
-- the AFK records, in capture.afk, with their cap and guards.
local function recordView(open, how)
  local f = TankWindow.frame
  local w, h = f:GetSize()
  local uiw, uih = UIParent:GetSize()
  ns.Away.Record({ e = "watch", t = ns.Util.round(ns.Env.now(), 3), ts = ns.Env.call("time"), open = open, how = how,
    strata = f:GetFrameStrata(), w = w, h = h, uiw = uiw, uih = uih, kb = f:IsKeyboardEnabled(),
    popup = ns.Env.call("StaticPopup_IsAnyDialogShown") })
end

local function restoreBounds(f, stash)
  if stash.placed then return end -- the player can move or resize the normal tank after this point
  f:ClearAllPoints()
  for _, p in ipairs(stash.points) do f:SetPoint(unpack(p, 1, p.n)) end
  f:SetSize(stash.w, stash.h)
  f:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
  stash.placed = true
end

-- Keep the original geometry until every restore operation has succeeded. A failed
-- frame call cannot turn a partial layout into the baseline for the next open.
local function restoreWindow(self, silent)
  local f = self.frame
  local stash = self.stash
  -- A broken cosmetic must not prevent restoring the bounds, especially in combat.
  local restored, appearanceError = restoreAppearance(self)
  local sized, sizeError = pcall(restoreBounds, f, stash)
  if not sized then
    -- Never leave a full-screen mouse target up after a failed restore. This is
    -- our own hide, so keep the visibility the player wanted for the next open.
    local shown = stash.shown
    f:Hide()
    stash.shown = shown
    error(sizeError, 0)
  end
  -- A failed Hide must still leave a normal-sized window with its original strata.
  local hidden, hideError = true, nil
  if not stash.shown then hidden, hideError = pcall(f.Hide, f) end
  f:SetFrameStrata(stash.strata)
  if not hidden then error(hideError, 0) end
  -- 840 as the view closes: OnClosed plays it when the window hides; one that stays open never hides.
  if stash.shown and (self.cinematic or self.movie) then
    -- A flag clear can leave the tank shown under the movie. Hide it before the final
    -- UIParent sweep and restore silently afterwards. OnClosed owns the one close sound.
    self.restoreShown = true
    if f:IsShown() then f:Hide() end
  elseif stash.shown then
    if not f:IsShown() then
      f:Show() -- OnClosed plays 840 for a window hidden by the client.
    elseif not silent then
      Kit.Sound(SOUND_CLOSE)
    end
  end
  self.stash = nil
  if not restored and not silent then error(appearanceError, 0) end
end

local function showWatch(self, how)
  local f = self.frame
  if self.stash then restoreWindow(self, true) end
  -- A move or resize still under way (a key-bound /aquarium watch, mid-drag) ends here, or the mouse would carry the view
  -- off; then, as at any drag's end, the window leaves the client's layout cache and saves its own layout.
  f:StopMovingOrSizing()
  f:SetUserPlaced(false)
  saveLayout(f)
  local points = {}
  for i = 1, f:GetNumPoints() do points[i] = pack(f:GetPoint(i)) end
  local w, h = f:GetSize()
  self.controlLost = plainFalse(ns.Env.call("HasFullControl"))
  self.alreadyDead = plainTrue(ns.Env.call("UnitIsDead", "player"))
  self.stash = { points = points, w = w, h = h, strata = f:GetFrameStrata(), shown = self.restoreShown or f:IsShown() }
  self.restoreShown = nil
  self.watching, self.waiting = true, nil
  -- The window's own resize cap reaches at least the screen while the view fills it: whether the client applies resize
  -- bounds to the size anchors give a frame is not known here, and a screen can be larger than the cap in UI units.
  local uw, uh = UIParent:GetSize()
  f:SetResizeBounds(MIN_W, MIN_H, math.max(MAX_W, uw), math.max(MAX_H, uh))
  f:ClearAllPoints()
  f:SetAllPoints(UIParent)
  f:SetFrameStrata("HIGH")
  self.grip:Hide() -- no resizing, dragging or layout saving while it fills the screen
  -- The view only displays the tank, whose clock stands still (docs/design/milestone-readiness.md:16). It looks the same
  -- whether the window was in compact mode or not.
  if self.compactButton then self.compactButton:Hide() end
  wearChrome(self, true)
  placeWell(self, INSET_TOP, INSET_BOTTOM)
  self.subheader:Hide()
  self.buttonBar:Hide()
  self.lantern:Show() -- it closes the view
  tintWater(self.water, NIGHT_SHADE)
  f:Show()
  Kit.Sound(SOUND_OPEN) -- 839 as the view opens (ui-style.md row 36), over a hidden window or an open one
  recordView(true, how)
end

-- how: "lantern" or "slash" for the player's own opens, "afk" for Keep watch's (OnAwayAction). Returns true when the
-- view opened. The window's anchors, size, strata and shown state are kept, so leaving gives back exactly the window as
-- it was. Every open and close is told to ns.Away (WatchOpened, WatchClosed: Adapters/Away.lua), as Sim/Away expects: a
-- close of the player's own ("escape", "lantern", "close" or "slash": PLAYER_CLOSE in Sim/Away.lua) keeps the view shut
-- for the rest of an AFK spell; any other, such as the client's, does not.
function TankWindow:EnterWatch(how)
  local f = self.frame
  if not f or self.watching then return false end
  local why = blocked()
  if why then
    if MANUAL[how] then ns.Env.print(why) end
    return false
  end
  local ok, err = pcall(showWatch, self, how)
  if not ok then
    if self.watching then
      self.watching = false
      pcall(restoreWindow, self, true) -- a persistent error leaves the stash for the next open
    end
    self.waiting = nil -- even a failure before the first frame change cancels a queued open
    ns.Away.WatchClosed("failed")
    error(err, 0)
  end
  ns.Away.WatchOpened(how)
  return true
end

-- how: "lantern", "slash", "escape" or "close" for the player's own closes, "client" for the client's (hiddenBy), or the
-- reason Sim/Away gave. Returns true when the view closed.
function TankWindow:ExitWatch(how)
  local f = self.frame
  if not f or not self.watching then return false end
  -- A failed measurement still reaches the guard, after the window and machine are released.
  local recorded, measurementError = pcall(recordView, false, how)
  self.watching, self.waiting = false, nil
  local ok, err = pcall(restoreWindow, self)
  ns.Away.WatchClosed(how)
  if (how == "lantern" or how == "close") and not ns.Away.IsAway() then ns.Away.Presence("click") end
  if not recorded then error(measurementError, 0) end
  if not ok then error(err, 0) end
  return true
end

-- Who hid the window while the Watch view was up, for ns.Away: "escape" for the player's own key, or "client" for the
-- client closing every window by itself, as it does (files under UI/Blizzard_Game/):
--   * as a loading screen ends (Shared/EventImplementation.lua:306-307), so the view may open again after an instance
--     (idle-progression.md section 2.1);
--   * when the player loses control of his character off a flight path, to a fear or a charm
--     (Shared/EventImplementation.lua:168-174; [I] HasFullControl is false by then);
--   * at any time while the UI is hidden, for Escape then only shows the UI (Shared/Game.lua:29-37).
--   * when a movie ends (Shared/Game.lua:91-93), or the player dies (Hardcore/EventImplementation.lua:33-36).
-- In doubt use "escape", which keeps the view shut for the rest of the AFK spell.
local function hiddenBy()
  -- A loading screen closes windows once. A second close before the next frame can be Escape.
  if ns.Away.loading and not TankWindow.loadClosed then
    TankWindow.loadClosed = true
    return "client"
  end
  if TankWindow.movie or TankWindow.cinematic or not UIParent:IsShown() then return "client" end
  if not TankWindow.alreadyDead and plainTrue(ns.Env.call("UnitIsDead", "player")) then return "client" end
  local lost = not TankWindow.controlLost and plainFalse(ns.Env.call("HasFullControl"))
    and plainFalse(ns.Env.call("UnitOnTaxi", "player"))
  return lost and "client" or "escape"
end

-- The window closed, whoever hid it: the Watch view closes with it, and the close sound plays (ui-style.md row 1), as
-- Blizzard's panels play theirs. The open sound plays where the window opens (TankWindow:Show, EnterWatch).
function TankWindow:OnClosed()
  Kit.Sound(SOUND_CLOSE) -- the window has closed even if ExitWatch reports a failed measurement
  if self.watching then
    self:ExitWatch(hiddenBy())
  elseif self.stash and not self.restoreShown then
    self.stash.shown = false -- a later ordinary close supersedes a pending restore
  end
end

-- Keep watch (asap-plan.md section 2.4; idle-progression.md section 2.1): the view does what Sim/Away says (its open
-- and close actions: Adapters/Away.lua). It says open only under Keep watch and on a flag it trusts, and close however
-- the view was opened. During a loading screen the last of them waits for its end (Create's OnEvent): the client closes
-- every window there, so a view opened sooner would close with them, and so would a window given back sooner. An open
-- the window refuses is told as a close, or Sim/Away would go on as if the view were up.
function TankWindow:OnAwayAction(action)
  if action.kind ~= "open" and action.kind ~= "close" then return end
  if action.kind == "open" and self.watching then
    -- Only supersede a deferred close if the view could actually open now.
    local blocker = ns.Away.WatchBlocker()
    if not blocker then
      self.waiting = nil
      ns.Away.WatchOpened("afk")
      return
    end
    ns.Away.WatchClosed("refused")
    action = { kind = "close", reason = blocker }
  end
  if ns.Away.loading then
    self.waiting = action
  elseif action.kind == "open" then
    if not self:EnterWatch("afk") then ns.Away.WatchClosed("refused") end
  else
    self:ExitWatch(action.reason)
  end
end

function TankWindow:ToggleWatch(how)
  if self.watching then return self:ExitWatch(how) end
  return self:EnterWatch(how)
end

-- A plain Hide, never HideUIPanel (ui-style.md section 1, Rules 1 and 6): the close button's action. While watching it
-- closes the view, and the window goes back to how it was.
function TankWindow:Hide()
  if self.watching then return self:ExitWatch("close") end
  if self.frame then self.frame:Hide() end
end

-- A plain Show with the open sound (ui-style.md row 1: 839, behind the Sounds setting).
function TankWindow:Show()
  if not self.frame then return end
  if self.stash and not self.watching then
    restoreWindow(self, true)
  elseif self.appearancePending and not self.watching then
    restoreAppearance(self) -- a previously reported cosmetic error cannot block the window
  end
  if self.cornerPending and not self:IsCompact() then roomForTwo(self) end -- it brings the portrait, which compact mode hides
  self.restoreShown = nil
  self.frame:Show()
  Kit.Sound(SOUND_OPEN)
end

-- /aquarium. While watching it closes the view as /aquarium watch does.
function TankWindow:Toggle()
  if not self.frame then return end
  if self.watching then return self:ExitWatch("slash") end
  if self.frame:IsShown() then self:Hide() else self:Show() end
end
