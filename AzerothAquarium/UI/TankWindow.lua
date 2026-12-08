-- Tank window: a movable, resizable window whose water layer draws the tank's swimmers. Its chrome is
-- Blizzard's own ButtonFrameTemplate (docs/design/ui-style.md section 4; section 8, steps M1-M3 and M7):
-- the template's frame, portrait, title and close button, with the water well in its Inset.
-- The render mode picks the look, saved per character in charDB.ui.renderMode:
--   "2d"      each fish is its item icon, mirrored to face its swim direction (the default until
--             /aquarium bench says the 3D look is affordable);
--   "scene"   the hybrid look (docs/design/owner-forks.md#decided-fish-look-2026-12-01) with every
--             fish an actor in one ModelScene;
--   "models"  the hybrid look with one PlayerModel per fish.
-- In both 3D modes a fish keeps its icon sprite while its model loads, when no body fits it, when
-- its model fails, or past the model cap (UI/Renderer3D.lua).
local _, ns = ...

local TankWindow = {}
ns.TankWindow = TankWindow

TankWindow.RENDER_MODES = { "2d", "scene", "models" }
local VALID_MODE = { ["2d"] = true, scene = true, models = true }
local NEXT_MODE = { ["2d"] = "scene", scene = "models", models = "2d" }
local MODE_LABEL = { ["2d"] = "2D", scene = "Scene", models = "Models" }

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
local GRABBER = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up"
local GRABBER_DOWN = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down"
local GRABBER_HL = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight"
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_Fish_02"

-- Older Blizzard art for a client without ButtonFrameTemplate: the classic dialog box's edge and dark fill
-- (docs/research/wow-assets.md:198-199, and its fallback backdrop at :483).
local DIALOG_EDGE = "Interface\\DialogFrame\\UI-DialogBox-Border"
local DIALOG_FILL = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark"

-- ui-style.md Rule 7: probe, then fall back to older Blizzard art, never to custom art. A probe asks the client once and
-- keeps the answer. Only the client's answer that it lacks the thing falls back: a client that cannot answer (no probe
-- function, or one that fails) keeps the designed art, which Forever's own windows use (ui-style.md section 2).
local probed = {}
local function clientHas(probe, what, isYes)
  local key = probe .. "|" .. tostring(what)
  if probed[key] == nil then
    local has = true
    local fn = ns.Env.resolve(probe)
    if type(fn) == "function" then
      local ok, answer = pcall(fn, what)
      if ok then has = isYes(answer) end
    end
    probed[key] = has
  end
  return probed[key]
end

-- C_XMLUtil.GetTemplateInfo returns nothing for a template the client lacks (ForeverAPI docs, systems/XMLUtil.md).
local function hasTemplate(name)
  return clientHas("C_XMLUtil.GetTemplateInfo", name, function(info) return info ~= nil end)
end

-- C_Texture.GetFilenameFromFileDataID is the probe ui-style.md section 9 runs on these files.
local function hasFile(fileID)
  return clientHas("C_Texture.GetFilenameFromFileDataID", fileID,
    function(name) return type(name) == "string" and name ~= "" end)
end

-- The window: Blizzard's ButtonFrameTemplate (ui-style.md section 4, item 1; SharedUIPanelTemplates.xml:711-719, which
-- Forever loads for camelot: Blizzard_SharedXML.toc:193): its frame, portrait, centred GameFontNormal title, close
-- button and Inset. A client without it gets the classic dialog box instead, with a title, a well where the template
-- has its Inset, and Blizzard's close button when it has one. Returns the frame, the well, the close button (or nil)
-- and the well's own border (or nil).
local function makeWindow()
  if hasTemplate("ButtonFrameTemplate") then
    local f = CreateFrame("Frame", FRAME_NAME, UIParent, "ButtonFrameTemplate")
    f:SetTitle(TITLE) -- TitledPanelMixin (UI/Blizzard_SharedXML/PortraitFrame.lua:12)
    f:SetPortraitToAsset(hasFile(PORTRAIT) and PORTRAIT or PORTRAIT_FALLBACK) -- PortraitFrameMixin (:47)
    return f, f.Inset, f.CloseButton, f.Inset.NineSlice
  end
  local backdrop = hasTemplate("BackdropTemplate")
  local f = CreateFrame("Frame", FRAME_NAME, UIParent, backdrop and "BackdropTemplate" or nil)
  if backdrop then
    f:SetBackdrop({ bgFile = DIALOG_FILL, edgeFile = DIALOG_EDGE, tile = true, tileSize = 32, edgeSize = 24,
      insets = { left = 6, right = 6, top = 6, bottom = 6 } })
  end
  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", f, "TOP", 0, -11)
  title:SetText(TITLE)
  local well = CreateFrame("Frame", nil, f)
  well:SetPoint("TOPLEFT", f, "TOPLEFT", 7, -60)
  well:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -7, 26)
  local close
  if hasTemplate("UIPanelCloseButtonNoScripts") then -- SharedUIPanelTemplates.xml:134-140
    close = CreateFrame("Button", nil, f, "UIPanelCloseButtonNoScripts")
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)
  end
  return f, well, close, nil
end

-- A sound of ours plays only while the account's Sounds setting is on (ui-style.md Rule 5; settings.sound arrived
-- with account schema 4, Core/SavedData.lua). Read at each sound, so a change applies at once.
local function playSound(kit)
  local db = ns.db
  local settings = type(db) == "table" and db.settings
  if type(settings) == "table" and settings.sound == true then ns.Env.call("PlaySound", kit) end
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

local function saveLayout(frame)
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
  self.modeButton:SetText(MODE_LABEL[mode])
end

function TankWindow:Create(tank)
  if self.frame then return self.frame end
  self.tank = tank
  self.sprites = {}  -- swimmer id -> texture
  self.free = {}     -- hidden textures for reuse (WoW never frees textures)

  local f, well, close, border = makeWindow()
  self.frame = f
  local layout = savedLayout() or {}
  f:SetSize(layout.w or DEFAULT_W, layout.h or DEFAULT_H)
  f:SetPoint("CENTER", UIParent, "CENTER", layout.x or 0, layout.y or 0)
  f:SetFrameStrata("MEDIUM")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:SetResizable(true)
  f:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(frame) frame:StartMoving() end)
  f:SetScript("OnDragStop", function(frame) frame:StopMovingOrSizing(); saveLayout(frame) end)
  f:Hide()
  table.insert(UISpecialFrames, FRAME_NAME) -- Escape closes it

  -- The water well is the template's Inset (ui-style.md section 4, item 5). Its first layer of ours is the water
  -- tint (item 5.2): a vertical gradient, darker at depth, drawn in the Inset over the Inset's own background
  -- (BACKGROUND sublevel -5: SharedUIPanelTemplates.xml:394-396). Opaque while no backdrop art lies under it.
  local water = well:CreateTexture(nil, "BACKGROUND")
  water:SetAllPoints(well)
  water:SetColorTexture(1, 1, 1, 1)
  water:SetGradient("VERTICAL", CreateColor(0.02, 0.10, 0.20, 1), CreateColor(0.10, 0.38, 0.55, 1))
  self.water = water

  -- The render-mode toggle cycles 2D, scene, models (UIPanelButtonTemplate, 22 px: ui-style.md row 8; it ships in
  -- Forever's Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:315). It and the fish count sit at the right of
  -- the band the template leaves between its title bar and the Inset (SharedUIPanelTemplates.xml:597-601,714-718),
  -- until ui-style.md section 8, steps M5 and M6, move them. Without the template, Blizzard's font object alone draws
  -- its label (Rule 7: no art of our own).
  local buttonTemplate = hasTemplate("UIPanelButtonTemplate") and "UIPanelButtonTemplate" or nil
  local modeButton = CreateFrame("Button", nil, f, buttonTemplate)
  if not buttonTemplate then modeButton:SetNormalFontObject("GameFontNormal") end
  modeButton:SetSize(70, 22)
  modeButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -29)
  modeButton:SetScript("OnClick", function() self:SetRenderMode(NEXT_MODE[self:GetRenderMode()]) end)
  self.modeButton = modeButton

  local count = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  count:SetPoint("RIGHT", modeButton, "LEFT", -6, 0)
  self.countText = count

  -- The template's close button hides through HideUIPanel, which refuses addon code in combat (ui-style.md
  -- section 1, Rule 1): ours is a plain Hide, which works in combat too.
  if close then close:SetScript("OnClick", function() self:Hide() end) end

  -- The fish layer fills the well and clips its children, so fish never draw outside the glass.
  local layer = CreateFrame("Frame", nil, well)
  layer:SetAllPoints(well)
  layer:SetClipsChildren(true)
  self.layer = layer

  -- Over the fish: Blizzard's shadow on the well's edges, then the Inset's own border (ui-style.md section 4, item
  -- 5.6), as Forever's stable lays them over its model (UI/Blizzard_StableUI/Camelot/Blizzard_StableUI.xml:160-171).
  -- The renderers' ModelScene and PlayerModels are the layer's children, a level above it, so the shadow goes two
  -- levels above the layer, as Blizzard's ScrollBox lifts its shadows over its content
  -- (UI/Blizzard_SharedXML/Shared/Scroll/ScrollBox.lua:46), and the border one more.
  if hasTemplate("ShadowOverlayTemplate") then
    local shadow = CreateFrame("Frame", nil, well, "ShadowOverlayTemplate") -- SharedUIPanelTemplates.xml:163
    shadow:SetAllPoints(well)
    shadow:SetFrameLevel(layer:GetFrameLevel() + 2)
  end
  if border then border:SetFrameLevel(layer:GetFrameLevel() + 3) end

  local grip = CreateFrame("Button", nil, f)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 4)
  grip:SetNormalTexture(GRABBER)
  grip:SetPushedTexture(GRABBER_DOWN)
  grip:SetHighlightTexture(GRABBER_HL)
  grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
  grip:SetScript("OnMouseUp", function() f:StopMovingOrSizing(); saveLayout(f) end)

  f:SetScript("OnUpdate", function(_, elapsed) self:OnUpdate(elapsed) end)
  -- Set after the Hide above, so logging in plays nothing. Show and Hide play the sounds however the window opens or
  -- closes (/aquarium, Escape, the close button), as Blizzard's panels do in their OnShow and OnHide.
  f:SetScript("OnShow", function() playSound(SOUND_OPEN) end)
  f:SetScript("OnHide", function()
    -- Closed windows hold no models (docs/design/gdd.md §7: "models clear on hide").
    if self.renderer then self.renderer:ReleaseAll() end
    playSound(SOUND_CLOSE)
  end)
  self:ApplyRenderMode()
  return f
end

function TankWindow:SpriteFor(swimmer)
  local sprite = self.sprites[swimmer.id]
  if sprite then return sprite end
  sprite = table.remove(self.free) or self.layer:CreateTexture(nil, "ARTWORK")
  sprite:SetTexture(swimmer.icon or FALLBACK_ICON)
  self.sprites[swimmer.id] = sprite
  return sprite
end

function TankWindow:OnUpdate(elapsed)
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
      local size = math.floor(math.min(w, h) * (0.10 + 0.06 * (1 - s.z)))
      sprite:SetSize(size, size)
      sprite:ClearAllPoints()
      sprite:SetPoint("CENTER", self.layer, "BOTTOMLEFT", s.x * w, s.y * h)
      if s.facing < 0 then sprite:SetTexCoord(1, 0, 0, 1) else sprite:SetTexCoord(0, 1, 0, 1) end
      sprite:Show()
    end
  end
  if models then models:EndFrame() end
  for id, sprite in pairs(self.sprites) do
    if not live[id] then
      sprite:Hide()
      self.sprites[id] = nil
      self.free[#self.free + 1] = sprite
    end
  end
  self.countText:SetText(("%d / %d fish"):format(tank:Count(), tank.capacity))
end

-- A plain Hide, never HideUIPanel (ui-style.md section 1, Rules 1 and 6): the close button's action.
function TankWindow:Hide()
  if self.frame then self.frame:Hide() end
end

function TankWindow:Toggle()
  if not self.frame then return end
  if self.frame:IsShown() then self:Hide() else self.frame:Show() end
end
