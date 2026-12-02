-- Tank window (first slice): a movable, resizable window whose water layer draws the tank's
-- swimmers. The render mode picks the look, saved per character in charDB.ui.renderMode:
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
local DEFAULT_W, DEFAULT_H, MIN_W, MIN_H, MAX_W, MAX_H = 520, 340, 320, 220, 1600, 1000
local BORDER = "Interface\\DialogFrame\\UI-DialogBox-Border" -- used by working Forever addons (Vibe)
local GRABBER = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up"
local GRABBER_DOWN = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down"
local GRABBER_HL = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight"
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_Fish_02"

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

  local f = CreateFrame("Frame", FRAME_NAME, UIParent, "BackdropTemplate")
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
  f:SetBackdrop({ edgeFile = BORDER, edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 } })
  f:Hide()
  table.insert(UISpecialFrames, FRAME_NAME) -- Escape closes it

  -- Water: a vertical gradient, darker at depth.
  local water = f:CreateTexture(nil, "BACKGROUND")
  water:SetPoint("TOPLEFT", f, "TOPLEFT", 7, -28)
  water:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -7, 7)
  water:SetColorTexture(1, 1, 1, 1)
  water:SetGradient("VERTICAL", CreateColor(0.02, 0.10, 0.20, 1), CreateColor(0.10, 0.38, 0.55, 1))
  self.water = water

  local titleBar = f:CreateTexture(nil, "BACKGROUND")
  titleBar:SetPoint("TOPLEFT", f, "TOPLEFT", 7, -7)
  titleBar:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -7, -28)
  titleBar:SetColorTexture(0.06, 0.05, 0.03, 0.95)

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -11)
  title:SetText("Azeroth Aquarium")

  -- Title-bar toggle: cycles 2D, scene, models (UIPanelButtonTemplate ships in Forever's
  -- Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:315; Curator UI/Merchant.lua:1277 uses it).
  local modeButton = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  modeButton:SetSize(60, 18)
  modeButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", -32, -7)
  modeButton:SetScript("OnClick", function() self:SetRenderMode(NEXT_MODE[self:GetRenderMode()]) end)
  self.modeButton = modeButton

  local count = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  count:SetPoint("RIGHT", modeButton, "LEFT", -6, 0)
  self.countText = count

  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)

  -- The water layer clips its children so fish never draw outside the glass.
  local layer = CreateFrame("Frame", nil, f)
  layer:SetPoint("TOPLEFT", water, "TOPLEFT")
  layer:SetPoint("BOTTOMRIGHT", water, "BOTTOMRIGHT")
  layer:SetClipsChildren(true)
  self.layer = layer

  local grip = CreateFrame("Button", nil, f)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 4)
  grip:SetNormalTexture(GRABBER)
  grip:SetPushedTexture(GRABBER_DOWN)
  grip:SetHighlightTexture(GRABBER_HL)
  grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
  grip:SetScript("OnMouseUp", function() f:StopMovingOrSizing(); saveLayout(f) end)

  f:SetScript("OnUpdate", function(_, elapsed) self:OnUpdate(elapsed) end)
  -- Closed windows hold no models (docs/design/gdd.md §7: "models clear on hide").
  f:SetScript("OnHide", function() if self.renderer then self.renderer:ReleaseAll() end end)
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

function TankWindow:Toggle()
  if not self.frame then return end
  if self.frame:IsShown() then self.frame:Hide() else self.frame:Show() end
end
