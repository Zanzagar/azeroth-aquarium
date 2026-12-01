-- Tank window (first slice): a movable, resizable window whose water layer draws the tank's
-- swimmers. Placeholder art: each fish is its item icon, mirrored to face its swim direction.
-- Real fish art (models or sprites) replaces the sprite factory once docs/research/wow-assets.md
-- candidates are client-verified with /aquarium models.
local _, ns = ...

local TankWindow = {}
ns.TankWindow = TankWindow

local FRAME_NAME = "AzerothAquariumTankFrame"
local DEFAULT_W, DEFAULT_H, MIN_W, MIN_H, MAX_W, MAX_H = 520, 340, 320, 220, 1600, 1000
local BORDER = "Interface\\DialogFrame\\UI-DialogBox-Border" -- used by working Forever addons (Vibe)
local GRABBER = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up"
local GRABBER_DOWN = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down"
local GRABBER_HL = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight"
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_Fish_02"

local function savedLayout()
  local db = ns.charDB
  if not db then return nil end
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

  local count = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  count:SetPoint("TOPRIGHT", f, "TOPRIGHT", -36, -12)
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
  local live = {}
  for _, s in ipairs(tank.swimmers) do
    local sprite = self:SpriteFor(s)
    live[s.id] = true
    -- Nearer fish (smaller z) draw larger; size scales with the window.
    local size = math.floor(math.min(w, h) * (0.10 + 0.06 * (1 - s.z)))
    sprite:SetSize(size, size)
    sprite:ClearAllPoints()
    sprite:SetPoint("CENTER", self.layer, "BOTTOMLEFT", s.x * w, s.y * h)
    if s.facing < 0 then sprite:SetTexCoord(1, 0, 0, 1) else sprite:SetTexCoord(0, 1, 0, 1) end
    sprite:Show()
  end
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
