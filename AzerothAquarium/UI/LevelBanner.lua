-- The level-up banner: "Keeper Level 4", what the level brings and its purse. It is short, a click dismisses it, and
-- levels that come close together share one (docs/design/keepers-path.md section 5.2, K111).
-- Implements docs/design/brief.md#decided-level-progression-2026-12-01, by docs/design/ui-style.md row 20: Blizzard's own
-- level-up toast, EventToastManagerFrame (UI/Blizzard_FrameXML/EventToastManager.xml:536-720), rebuilt on a frame of our
-- own, because that one belongs to Blizzard's queue. UI/ is Blizzard's Forever source, as in ui-style.md's path keys. When
-- it shows, and for how long, is UI/Popups.lua's business. No window opens by itself.
-- Evidence: stub-verified only (tests/test_popups.lua). How it looks is for ui-style.md section 9, probe 12.
local _, ns = ...
local Kit = ns.Kit

local LevelBanner = {}
ns.LevelBanner = LevelBanner
ns.RegisterModule("LevelBanner", LevelBanner)

-- Every text of this file. What a level brings is Data/KeeperPath.lua's.
local L = {
  TITLE = "Keeper Level %d",
  PURSE = "%d Glimmer",
  DOT = " · ",
}

-- TUNABLE: numbers that no document gives. Provisional defaults.
local TUNABLE = {
  provisional = true,
  margin = 10, -- above the title and below the rewards: clear of the gold lines, 7 high
  gap = 3, -- between the two, as between Blizzard's title and subtitle (EventToastManager.xml:442-446)
  textWidth = 398, -- the banner's 418, less the margin on both sides
}
LevelBanner.TUNABLE = TUNABLE

local LEAST_HEIGHT = 72 -- EventToastManager.xml:539
local LEVEL_UP = 397908 -- LevelUpTex in the client's file manifest (ui-style.md Sources [S3]): the older art, for a client
-- without the atlases

-- One picture of the art at its atlas's size. older: its corners in the older file, or nil when Blizzard's Forever source
-- draws nothing like it from there; then a client without the atlas goes without.
local function picture(banner, sublevel, atlas, w, h, older)
  if not older and not Kit.HasAtlas(atlas) then return nil end
  local texture = banner:CreateTexture(nil, "BACKGROUND", nil, sublevel)
  texture:SetSize(w, h)
  if not Kit.Atlas(texture, atlas, LEVEL_UP) then texture:SetTexCoord(unpack(older)) end
  return texture
end

-- The corners: UI/Blizzard_BoostTutorial/Blizzard_TutorialMainFrame.xml:23 and :7.
local OLDER_GROUND = { 0.00195313, 0.6386719, 0.03710938, 0.23828125 }
local OLDER_LINE = { 0.00195313, 0.81835938, 0.01953125, 0.03320313 }

local function build(banner)
  banner:SetWidth(418)
  banner:SetPoint("TOP", 0, -190)
  local ground = picture(banner, 0, "LevelUp-Shadow-Upper", 326, 103, OLDER_GROUND)
  ground:SetPoint("BOTTOM")
  ground:SetAlpha(0.6)
  picture(banner, 2, "LevelUp-Bar-Gold", 418, 7, OLDER_LINE):SetPoint("TOP")
  picture(banner, 2, "LevelUp-Bar-Gold", 418, 7, OLDER_LINE):SetPoint("BOTTOM")
  -- The glow stands on the lower line and the dot lies on it, as in EventToastManagerSideDisplay (:706-722).
  local glow, dot = picture(banner, 1, "LevelUp-Glow-Gold", 224, 115), picture(banner, 3, "LevelUp-Dot-Gold", 21, 22)
  if glow then glow:SetPoint("BOTTOM") end
  if dot then dot:SetPoint("CENTER", banner, "BOTTOM") end
  banner.Title = banner:CreateFontString(nil, "ARTWORK", "GameFont_Gigantic")
  banner.Title:SetPoint("TOP", 0, -TUNABLE.margin)
  banner.Rewards = banner:CreateFontString(nil, "ARTWORK", "SystemFont_Shadow_Large")
  banner.Rewards:SetPoint("TOP", banner.Title, "BOTTOM", 0, -TUNABLE.gap)
  banner.Rewards:SetWidth(TUNABLE.textWidth)
end

-- What the levels bring, one after another on one line, and their purses in one sum.
local function rewards(levels)
  local parts, purse = {}, 0
  for _, gained in ipairs(levels) do
    parts[#parts + 1] = gained.reward
    purse = purse + gained.purse
  end
  parts[#parts + 1] = L.PURSE:format(purse)
  return (table.concat(parts, L.DOT):gsub("^%l", string.upper))
end

local function draw(banner, levels)
  banner.Title:SetText(L.TITLE:format(levels[#levels].level))
  banner.Rewards:SetText(rewards(levels))
  -- No height known yet: Blizzard's least height, which holds the title and one line.
  local text = (banner.Title:GetStringHeight() or 0) + TUNABLE.gap + (banner.Rewards:GetStringHeight() or 0)
  banner:SetHeight(math.max(LEAST_HEIGHT, text + 2 * TUNABLE.margin))
end

-- A new list: the old ones are the bus events' own.
local function merge(before, after)
  local levels = {}
  for _, list in ipairs({ before, after }) do
    for _, gained in ipairs(list) do levels[#levels + 1] = gained end
  end
  return levels
end

local K111 = ns.KP.K111
ns.Popups.Define("banner", {
  times = { K111.fadeIn, K111.hold, K111.fadeOut },
  first = true, -- a level is rarer than any catch
  build = build, draw = draw, merge = merge,
  sound = function() return K111.soundKit end,
})

function LevelBanner:OnAddonLoaded()
  ns.bus:On("LIVING_LEVELS", function(levels)
    if #levels > 0 then ns.Popups.Push("banner", levels) end
  end)
end
