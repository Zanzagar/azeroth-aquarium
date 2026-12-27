-- The trip panel: one running summary of a fishing trip in one small window, instead of a message for each catch. It never
-- opens itself, prints nothing and is not saved: the tank's button bar and a toast open it. The text of the trip is
-- Sim/Trip's; here it is drawn, and brought up to date while it is open. Accepted: it is a window that the player opened, like
-- the tank, and no popup, so it does not hide in a fight.
-- Implements docs/design/brief.md#decided-lean-ups-2026-12-01 (bad-luck protection shows on hover alone), by
-- docs/design/ui-style.md section 3, "The trip summary", docs/design/gdd.md:227 and :259, and docs/design/keepers-path.md
-- section 5.3. A row is rebuilt from the loot window's (UI/Blizzard_UIPanels_Game/Mainline/LootFrame.xml:3-98, its colours
-- and its number: LootFrame.lua:484-526). UI/ is Blizzard's Forever source, as in ui-style.md's path keys.
-- Evidence: stub-verified only (tests/test_tripsummary.lua). How it looks is for ui-style.md section 9's probes.
--
-- ns.TripSummary (call with a dot):
--   Show()     opens it beside the tank, at its first row and in front. An open one is brought up to date where it stands
--   Hide()
--   Toggle()   the one or the other
local _, ns = ...
local Env, Kit = ns.Env, ns.Kit

local TripSummary = {}
ns.TripSummary = TripSummary
ns.RegisterModule("TripSummary", TripSummary)

-- Every text of this file. The others are Sim/Trip's.
local L = {
  TITLE = "Trip Summary",
  EMPTY = "Nothing caught yet",
  COUNT = "x%d",
  LOST = "Unconfirmed catch",
  FAVOR = "Tide's Favor",
}

-- TUNABLE: numbers and small rules that no document gives. Provisional defaults.
local TUNABLE = {
  provisional = true,
  margin = 8, -- left of the rows, and under the footer: the rows and the bar then fill the 330
  gap = 6, -- between the rows and the footer, as the loot window pads its list (LootFrame.lua:2)
  textWidth = 195, -- of a row's name and note: "Raw Bristle Whisker Catfish" fits, and "x120" beside it
  textTop = 14, -- from the row's top: under the quality's word
  textGap = 2, -- between name and note, so that both end inside the row
  countInset = 8, -- from the row's right and lower edges, clear of the card's border
  footerLines = 3, -- what the longest XP line of R1 may take: "... brings talents, orders and your first choice (...)"
  footerHeight = 55, -- those three lines, a small space and the coin box, 17 high
}
TripSummary.TUNABLE = TUNABLE

local ROWS = 6 -- in sight at once
local ROW_WIDTH, ROW_HEIGHT, ROW_GAP = 298, 46, 2 -- ui-style.md section 3; LootFrame.lua:1; LootFrame.lua:3
local STEP = ROW_HEIGHT + ROW_GAP
local LIST_TOP = 28 -- ScrollingFlatPanel.xml:21, and the padding of LootFrame.lua:2
local LIST_HEIGHT = ROWS * STEP - ROW_GAP

local trip
local panel -- nil until it is first opened
local drawn = 0 -- how many groups the trip had when the panel was last drawn
local toTop -- whether the next drawing begins at the first row
local isStale = false -- whether something was caught since then

-- A row ----------------------------------------------------------------------------------------------------------------

-- A client without the loot window's art gets the older name frame of Blizzard's quest rewards, its picture alone (UI/
-- Blizzard_UIPanels_Game/Mainline/QuestInfo.xml:547-567). It has its own edge, and nothing like the quality's tag.
local OLDER_CARD = "Interface\\QuestFrame\\UI-QuestItemNameFrame"

local function picture(row, layer, sublevel, atlas, older)
  local texture = row:CreateTexture(nil, layer, nil, sublevel)
  if not Kit.Atlas(texture, atlas, older) and older then texture:SetTexCoord(0.078125, 0.9140625, 0.15625, 0.828125) end
  return texture
end

-- A text, or with a width one that is cut after so many lines.
local function words(parent, font, width, lines)
  local text = parent:CreateFontString(nil, "ARTWORK", font)
  if width then
    text:SetWidth(width)
    text:SetMaxLines(lines)
    text:SetJustifyH("LEFT")
  end
  return text
end

local dressed = {} -- the row frames that have their parts already
local function dress(row)
  dressed[row] = true
  row.Card = picture(row, "BACKGROUND", 0, "Looting_ItemCard_BG", OLDER_CARD)
  row.Card:SetAllPoints(row)
  picture(row, "BORDER", 0, "Looting_ItemCard_Stroke_Normal"):SetAllPoints(row)
  row.Tag = picture(row, "BACKGROUND", 1, "Looting_RarityTag_Frame")
  row.Tag:SetSize(208, 15)
  row.Tag:SetPoint("TOPRIGHT")
  row.Icon = Kit.Icon(row, 37)
  row.Icon:SetPoint("TOPLEFT", 5, -4)
  row.Name = words(row, "GameFontNormal", TUNABLE.textWidth, 1)
  row.Name:SetPoint("TOPLEFT", 50, -TUNABLE.textTop) -- 8 beside the icon, as the loot window's
  row.Count = words(row, "NumberFontNormal")
  row.Count:SetPoint("BOTTOMRIGHT", -TUNABLE.countInset, TUNABLE.countInset)
  row.Note = words(row, "GameFontHighlightSmall", TUNABLE.textWidth, 1)
  row.Note:SetPoint("TOPLEFT", row.Name, "BOTTOMLEFT", 0, -TUNABLE.textGap)
  row.Quality = words(row, "GameFontHighlightSmall")
  row.Quality:SetPoint("TOPRIGHT", -4, -2)
end

-- What a row wears, and the word that goes with the colour (ui-style.md section 6): our tier for a fish, the item's own
-- quality for a find, as the loot window showed it. Nothing without an item.
local function qualityOf(data)
  if data.q then return data.q, Kit.QualityWord(data.q) end
  if not data.item then return nil, nil end
  local q = Env.itemQuality(data.item)
  return q, Env.resolve("ITEM_QUALITY" .. q .. "_DESC")
end

local function nameOf(data)
  if data.kind == "lost" then return L.LOST end
  return data.name and data.name ~= "" and data.name or Env.itemName(data.item) -- the loot window may give an empty text
end

local function drawRow(row, data)
  if not dressed[row] then dress(row) end
  local more = data.kind == "more" -- the last row, for all groups past Sim/Trip's fiftieth
  local q, word = qualityOf(data)
  local r, g, b = 1, 1, 1
  if q then r, g, b = Kit.QualityColor(q) end
  row.Card:SetVertexColor(r, g, b)
  row.Icon:SetShown(not more)
  if not more then row.Icon:Set(data.item, q) end
  row.Name:SetText(nameOf(data))
  row.Name:SetTextColor(r, g, b)
  row.Count:SetText(data.count > 1 and not more and L.COUNT:format(data.count) or "") -- one alone has no number: LootFrame.lua:521-526
  row.Note:SetText(data.note or "")
  row.Quality:SetText(word or "")
  row.Tag:SetShown(word ~= nil)
end

-- The list -------------------------------------------------------------------------------------------------------------
-- list:Draw(rows, added) shows these rows. added: how many there are above the ones it had, or nil to begin at the first. One
-- who stands at the top, or less than half a row below it, stays there. One who reads further down keeps the rows he reads.
-- list:Repaint() draws the rows in sight again, where and as they stand.

-- Blizzard's own list and scroll bar (ui-style.md row 9): UI/Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua:137-139.
local function newList(list, bar)
  local view = CreateScrollBoxListLinearView(0, 0, 0, 0, ROW_GAP)
  view:SetElementExtent(ROW_HEIGHT)
  view:SetElementInitializer("Frame", drawRow)
  ScrollUtil.InitScrollBoxListWithScrollBar(list, bar, view)
  bar:SetHideIfUnscrollable(true)
  function list:Draw(rows, added)
    local before = self:GetDerivedScrollOffset()
    local keep = added ~= nil and before >= STEP / 2 -- a wheel that came back up can leave a tiny part of a pixel
    self:SetDataProvider(CreateDataProvider(rows), keep)
    if keep then self:ScrollToOffset(before + added * STEP) end
  end
  function list:Repaint()
    self:ForEachFrame(function(row, data) drawRow(row, data) end) -- without an answer: a true one would end it
  end
end

-- For a client without one of the two: six rows, and a slider with the knob of the older scroll bar (UI/Blizzard_SharedXML/
-- SecureScrollTemplates.xml:7-34).
local function olderList(list, bar)
  local lines, rows, offset = {}, {}, 0 -- offset: how many rows are above those in sight
  for i = 1, ROWS do
    lines[i] = CreateFrame("Frame", nil, list)
    lines[i]:SetSize(ROW_WIDTH, ROW_HEIGHT)
    lines[i]:SetPoint("TOPLEFT", 0, -(i - 1) * STEP)
  end
  local function place(at)
    offset = math.max(0, math.min(#rows - ROWS, math.floor(at + 0.5)))
    for i, line in ipairs(lines) do
      local data = rows[offset + i]
      line:SetShown(data ~= nil)
      if data then drawRow(line, data) end
    end
  end
  bar:SetWidth(8)
  bar:SetOrientation("VERTICAL")
  bar:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
  local knob = bar:GetThumbTexture()
  knob:SetSize(18, 24)
  knob:SetTexCoord(0.2, 0.8, 0.125, 0.875)
  bar:EnableMouse(true)
  bar:SetScript("OnValueChanged", function(_, value) place(value) end)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, notch) -- two rows, as in the newer list (Scroll/ScrollController.lua:77-81)
    place(offset - 2 * notch)
    bar:SetValue(offset)
  end)
  function list:Draw(new, added)
    local at = added and offset > 0 and offset + added or 0
    rows = new
    bar:SetShown(#rows > ROWS)
    bar:SetMinMaxValues(0, math.max(0, #rows - ROWS)) -- a shorter range may move the slider, and with it the rows
    place(at)
    bar:SetValue(offset)
  end
  function list:Repaint() place(offset) end
end

local function buildList(f)
  local list = Kit.Make("Frame", nil, f, "WowScrollBoxList")
  local bar = list and Kit.ScrollBar(f)
  if bar then
    newList(list, bar)
  else
    if list then list:Hide() end
    list, bar = CreateFrame("Frame", nil, f), CreateFrame("Slider", nil, f)
    olderList(list, bar)
  end
  list:SetSize(ROW_WIDTH, LIST_HEIGHT)
  list:SetPoint("TOPLEFT", TUNABLE.margin, -LIST_TOP)
  bar:SetPoint("TOPLEFT", list, "TOPRIGHT", 8, 0) -- 16 from the panel's edge (ScrollingFlatPanel.xml:25-30)
  bar:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", 8, 0)
  return list
end

-- The panel ------------------------------------------------------------------------------------------------------------

local function build()
  local f = Kit.Panel("AzerothAquariumTripFrame", L.TITLE, 330,
    LIST_TOP + LIST_HEIGHT + TUNABLE.gap + TUNABLE.footerHeight + TUNABLE.margin)
  f.List = buildList(f)
  f.Empty = words(f.List, "GameFontDisable")
  f.Empty:SetPoint("CENTER")
  f.Empty:SetText(L.EMPTY)
  f.Footer = CreateFrame("Frame", nil, f)
  f.Footer:SetSize(ROW_WIDTH, TUNABLE.footerHeight)
  f.Footer:SetPoint("BOTTOMLEFT", TUNABLE.margin, TUNABLE.margin)
  f.Line = words(f.Footer, "GameFontHighlightSmall", ROW_WIDTH, TUNABLE.footerLines)
  f.Line:SetPoint("TOPLEFT")
  f.Coins = Kit.CoinBox(f.Footer)
  f.Coins:SetPoint("BOTTOMRIGHT")
  return f
end

-- Tide's Favor for the whole account: a sheen, a Lunker and a Legendary. A species' own Prize shows with that species.
local function favor(tooltip)
  Env.call("GameTooltip_SetTitle", tooltip, L.FAVOR)
  Kit.FavorLines(tooltip, ns.Living.Favor(nil))
end

-- How many groups these rows tell of: the last one can stand for several, "and 3 more".
local function groupsIn(rows)
  local last = rows[#rows]
  return last and last.kind == "more" and #rows - 1 + last.name:match("%d+") or #rows
end

local function drawFooter()
  local footer = trip:Footer(ns.Living.View().keeper)
  panel.Line:SetText(footer.line)
  panel.Coins:SetAmount(footer.glimmer)
  -- TUNABLE: the place. gdd.md:302 wants every counter on hover alone, and ui-style.md section 4 none on the button bar.
  Kit.Tooltip(panel.Footer, favor) -- told again, a tooltip on screen says the new numbers too
end

local function draw()
  local rows = trip:Rows()
  local groups = groupsIn(rows)
  panel.List:Draw(rows, not toTop and groups - drawn or nil)
  drawn, toTop, isStale = groups, false, false
  panel.Empty:SetShown(#rows == 0)
  drawFooter()
end

local function redraw()
  if panel and panel:IsShown() then draw() end
end

-- TUNABLE, no document says it: beside the tank, whose button opens it, and not on it; without one in the middle of the screen.
local function dock()
  if not Kit.Dock(panel, "LEFT") then panel:SetPoint("CENTER") end
end

function TripSummary.Show()
  panel = panel or build()
  if not panel:IsShown() then dock() end
  toTop = true
  draw()
  panel:Show()
  panel:Raise()
end

function TripSummary.Hide()
  if panel then panel:Hide() end
end

function TripSummary.Toggle()
  if panel and panel:IsShown() then TripSummary.Hide() else TripSummary.Show() end
end

-- The trip goes on whether the panel is open or not.
function TripSummary:OnAddonLoaded()
  trip = ns.Trip.new()
  ns.bus:On("LIVING_CATCH", function(result)
    if not trip:Active() then toTop = true end -- a new trip, with rows of its own
    trip:Add(result)
    isStale = true -- drawn once, on the LIVING_CHANGED behind the last unit of the stack
  end)
  ns.bus:On("CATCH_UNCONFIRMED", function(catch)
    local isFishing = trip:Active() or ns.Living.View().fishing -- the view knows of a cast before LIVING_FISHING tells it
    for _ = 1, catch.qty do trip:Lost(catch.reason, isFishing) end
    redraw()
  end)
  ns.bus:On("LIVING_FISHING", function(on)
    if on then return end
    trip:Stop()
    redraw()
  end)
  -- TUNABLE: K48's one line every ten catches is for a text that comes by itself. Who looks at this one sees each catch.
  -- Without a catch, a quality's colour may have changed (UI/Kit.lua), or the Keeper's level or XP by a meal: the rows stay.
  ns.bus:On("LIVING_CHANGED", function()
    if not panel or not panel:IsShown() then return end
    if isStale then return draw() end
    panel.List:Repaint()
    drawFooter()
  end)
end
