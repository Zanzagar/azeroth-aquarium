-- The toast for a notable catch: a new species, a Rare or better, a Lunker. Every other catch has its line in the trip
-- summary, and no more (docs/design/gdd.md:280; docs/design/brief.md#decided-lean-progression-2026-12-01).
-- Implements docs/design/brief.md#decided-level-progression-2026-12-01, by docs/design/ui-style.md row 18: Blizzard's loot
-- toast, LootWonAlertFrameTemplate (UI/Blizzard_FrameXML/Mainline/AlertFrameSystems.xml:953-1083), rebuilt on a frame of our
-- own, because Blizzard's alert system is not to be touched. UI/ is Blizzard's Forever source, as in ui-style.md's path
-- keys. When it shows, and for how long, is UI/Popups.lua's business.
-- Evidence: stub-verified only (tests/test_popups.lua). How it looks is for ui-style.md section 9, probe 12.
local _, ns = ...
local Env, Kit = ns.Env, ns.Kit

local CatchToast = {}
ns.CatchToast = CatchToast
ns.RegisterModule("CatchToast", CatchToast)

-- Every text of this file.
local L = {
  SPECIES = "New species",
  FIRST = "First for the Living Barrel", -- of a kind that was recorded before it (docs/design/gdd.md:249)
  LUNKER = "Lunker!",
  QUALITY = "%s catch",
  DOT = "%s · %s",
  ONE_MORE = "and 1 more notable catch",
  MORE = "and %d more notable catches",
  CLICK = "Click for the trip summary",
  -- What became of it at the catch, as the trip summary has it (Sim/Trip.lua). A toast can wait for long, and the player may have
  -- moved the fish or let it go since: this stays true.
  PLACE = { display = "Joined the tank", reserve = "To the Reserve", restock = "No room: restocked" },
}

-- TUNABLE: numbers that no document gives. Provisional defaults.
local TUNABLE = {
  provisional = true,
  bottom = 250, -- from the screen's lower edge: clear of one Blizzard alert, up to 101 high, on its stack at 128
  textLeft = 10, -- from the icon, as Blizzard's own name line stands (AlertFrameSystems.xml:1013)
  textWidth = 180, -- up to the art's right edge
  textTop = 5, -- above the icon's top, as Blizzard's own label stands (AlertFrameSystems.lua:453-456)
  lineGap = 2, -- between the lines, of which the lesser art then holds five
}
CatchToast.TUNABLE = TUNABLE

local ABOVE_ROW = 12 -- from the fishing row's upper edge (docs/design/fishing-moment.md section 3)
local RARE = 3 -- its place in K14's tiers
local LESSER_SOUND, GREATER_SOUND = 51402, 31578 -- SOUNDKIT.UI_RAID_LOOT_TOAST_LESSER_ITEM_WON, UI_EPICLOOT_TOAST
local LOOT_TOAST = "Interface\\LootFrame\\LootToast" -- fileID 609618: the older art, for a client without the atlases

-- Row 18's borders for the five tiers, each 58 x 58 round an icon of 52.
local BORDERS = { "gold", "green", "blue", "purple", "orange" }

local function newSpecies(result) return result.firsts.species or result.firstLive end
local function great(result) return result.lunker or result.q >= RARE end
local function notable(result) return result.action ~= "log" and (newSpecies(result) or great(result)) end

local function picture(toast, layer, w, h)
  local texture = toast:CreateTexture(nil, layer)
  texture:SetSize(w, h)
  return texture
end

-- A line of text under the one above, or beside the icon. rows: how many it may take.
local function line(toast, font, above, rows)
  local text = toast:CreateFontString(nil, "ARTWORK", font)
  if above then
    text:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -TUNABLE.lineGap)
  else
    text:SetPoint("TOPLEFT", toast.Icon, "TOPRIGHT", TUNABLE.textLeft, TUNABLE.textTop)
  end
  text:SetWidth(TUNABLE.textWidth)
  text:SetJustifyH("LEFT")
  text:SetMaxLines(rows)
  return text
end

local function build(toast)
  toast.Ground = toast:CreateTexture(nil, "BACKGROUND")
  toast.Ground:SetAllPoints(toast)
  toast.Icon = picture(toast, "BORDER", 52, 52)
  toast.Icon:SetPoint("LEFT", 22, 0)
  toast.IconBorder = picture(toast, "ARTWORK", 58, 58)
  toast.IconBorder:SetPoint("CENTER", toast.Icon, "CENTER")
  toast.Label = line(toast, "GameFontNormal", nil, 1)
  toast.Name = line(toast, "GameFontNormalMed3", toast.Label, 2) -- as Blizzard's: "Raw Bristle Whisker Catfish" is long
  toast.Weight = line(toast, "GameFontHighlightSmall", toast.Name, 1)
  toast.Place = line(toast, "GameFontHighlightSmall", toast.Weight, 1)
  toast.Glow = picture(toast, "OVERLAY", 286, 109)
  toast.Glow:SetPoint("CENTER")
  toast.Glow:SetBlendMode("ADD")
  toast.hasGlow = Kit.HasAtlas("loottoast-glow") -- the older file has none
  if toast.hasGlow then toast.Glow:SetAtlas("loottoast-glow") end
  toast.Sheen = picture(toast, "OVERLAY", 171, 75)
  toast.Sheen:SetBlendMode("ADD")
  if not Kit.Atlas(toast.Sheen, "loottoast-sheen", LOOT_TOAST) then
    toast.Sheen:SetTexCoord(0.56347656, 0.73046875, 0.57421875, 0.8671875)
  end
end

-- What a toast shows. data is a catch result, or { crowd = n } for the n that share the last one.
local function content(data)
  if data.crowd then
    return { q = 1, greater = false, label = data.crowd == 1 and L.ONE_MORE or L.MORE:format(data.crowd), weight = L.CLICK }
  end
  local quality = Kit.QualityWord(data.q)
  local name = data.name ~= "" and data.name or Env.itemName(data.caught)
  return { q = data.q, greater = great(data), item = data.caught, name = name,
    label = data.firsts.species and L.SPECIES or data.firstLive and L.FIRST or data.lunker and L.LUNKER or L.QUALITY:format(quality),
    weight = L.DOT:format(ns.Resident.GRADES[data.grade], Kit.Weight(data.w)),
    place = L.DOT:format(quality, L.PLACE[data.action]) }
end

-- Above the fishing row (UI/LineRow.lua) while that has its own place and stands higher than ours, or comes higher next, unless the
-- screen ends there. A toast is drawn only as it comes, so it never jumps: it has no merge (UI/Popups.lua).
local function place(toast)
  local bottom, highest = TUNABLE.bottom, UIParent:GetHeight() - toast:GetHeight()
  for _, top in ipairs({ ns.LineRow.Tops() }) do
    if top + ABOVE_ROW <= highest then bottom = math.max(bottom, top + ABOVE_ROW) end
  end
  toast:ClearAllPoints()
  toast:SetPoint("BOTTOM", 0, bottom)
end

local function draw(toast, data)
  local shown = content(data)
  toast.greater = shown.greater
  toast:SetSize(276, shown.greater and 96 or 80)
  place(toast)
  if not Kit.Atlas(toast.Ground, shown.greater and "LootToast-MoreAwesome" or "LootToast-LessAwesome", LOOT_TOAST) then
    toast.Ground:SetTexCoord(0.28222656, 0.55175781, 0.578125, 0.953125)
  end
  toast.Icon:SetTexture(Kit.Picture(Env.itemIcon(shown.item)))
  if not Kit.Atlas(toast.IconBorder, "loottoast-itemborder-" .. BORDERS[shown.q], LOOT_TOAST) then
    toast.IconBorder:SetTexCoord(0.73242188, 0.7890625, 0.57421875, 0.80078125)
  end
  toast.Label:SetText(shown.label)
  toast.Name:SetText(shown.name)
  toast.Name:SetTextColor(Kit.QualityColor(shown.q))
  toast.Weight:SetText(shown.weight)
  toast.Place:SetText(shown.place)
end

-- The glow and the sheen of a greater toast, once, as Blizzard's pass (AlertFrameSystems.xml:1030-1066): the glow comes in
-- 0.2 s and goes in 0.5 s; the sheen comes in 0.1 s, moves 165 to the right in 0.425 s and goes in the last 0.25 s of it.
local function animate(toast, age)
  local glow = math.min(age / 0.2, (0.7 - age) / 0.5)
  toast.Glow:SetShown(toast.greater and toast.hasGlow and glow > 0)
  toast.Glow:SetAlpha(math.max(0, math.min(1, glow)))
  local sheen = math.min(age / 0.1, (0.525 - age) / 0.25)
  toast.Sheen:SetShown(toast.greater and sheen > 0)
  toast.Sheen:SetAlpha(math.max(0, math.min(1, sheen)))
  toast.Sheen:ClearAllPoints()
  toast.Sheen:SetPoint("BOTTOMLEFT", -10 + 165 * math.max(0, math.min(1, (age - 0.1) / 0.425)), 12)
end

-- The fish's own card, or the trip summary for one that was not kept or has gone since.
local function click(data)
  local card, trip = ns.ResidentCard.Open, ns.TripSummary.Show
  if data.id and card and card(data.id) ~= false then return end
  if trip then trip() end
end

ns.Popups.Define("toast", {
  times = { 0.2, 4.05, 1.5 }, -- AlertFrameSystems.xml:956-971
  hovers = true, -- Blizzard's alerts wait for the mouse, its level-up does not
  build = build, draw = draw, animate = animate, click = click,
  sound = function(data) return not data.crowd and great(data) and GREATER_SOUND or LESSER_SOUND end,
  crowd = function(n) return { crowd = n } end,
})

function CatchToast:OnAddonLoaded()
  ns.bus:On("LIVING_CATCH", function(result)
    if notable(result) then ns.Popups.Push("toast", result) end
  end)
end
