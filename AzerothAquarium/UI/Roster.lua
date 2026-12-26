-- Every fish of the one tank in a list: who is on display, who rests in the Reserve, and who can still be brought back.
-- Implements docs/design/owner-forks.md#decided-tank-scope-2026-12-01: "one shared tank, collection and progression". Without this
-- list nobody could reach a fish in the Reserve. No document draws it, so all of it is a provisional default; its look is
-- docs/design/ui-style.md rows 2 and 9. What it shows comes from ns.Living.View(), and what the player does goes through
-- ns.Living (docs/design/living-barrel.md sections 3 and 4). In citations UI/ is Blizzard's Forever source, as in ui-style.md's
-- path keys.
-- Evidence: stub-verified only (tests/test_roster.lua). How it looks is for ui-style.md section 9's probes.
--
-- ns.Roster (call with a dot):
--   Toggle()   for the count well of the tank window
--   Show()     from the top of the list
--   Hide()
local _, ns = ...
local Env, Kit = ns.Env, ns.Kit

local Roster = {}
ns.Roster = Roster
ns.RegisterModule("Roster", Roster)

-- Every text of this file.
local L = {
  TITLE = "Residents",
  TANK = "In the tank", RESERVE = "Reserve", RELEASED = "Released",
  OF = "%d/%d", COUNT = "%d",
  DOT = "%s · %s",
  LEFT = "Released: %s left", BRING_BACK = "Bring back",
  RESTING = "Fish here need nothing and make nothing. %d places.",
  FULL = "Full. Release a fish or buy a larger frame to make room.",
  REFUSED = { -- by the reasons of ns.Living.Undo (living-barrel.md section 4)
    full = "Make room first",
    late = "Its 24 hours are over",
    gone = "That fish is not here any more",
  },
}

-- TUNABLE: numbers that no document gives. Provisional defaults.
local TUNABLE = {
  provisional = true,
  width = 330, height = 424, -- as wide as the trip summary (ui-style.md section 3), as high as Blizzard's own panels come
  gap = 8, -- between the panel and the tank window: clear of the tank's portrait, which hangs over its left edge
  besideCard = 200, -- left of the middle of the screen: half of the card's 384, and the gap
  left = 10, right = 20, top = 26, bottom = 6, -- the list's distance from the panel's edges: the title above, the bar beside
  headHeight = 26,
  rowHeight = 48, -- the art's 46 and a gap
  iconLeft = 4, icon = 38, -- as large as in Blizzard's own lists, and on the art, to leave room beside it
  textLeft = 46, textWidth = 160, -- the rest of the art's 209. A longer name ends in dots
  nameTop = 10, nameTopOfThree = 5, -- two lines of text, or three
  besideMiddle = 48, -- from the art to the middle of what stands beside it
  moodTop = 22, backTop = 20, backWidth = 84, -- under the word of the quality
  refreshEvery = 1, -- seconds: moods and released fish count their time down without a LIVING_CHANGED
}
Roster.TUNABLE = TUNABLE

local frame -- made at the first Show
local list -- its list, below
local draw

-- What a line can be ---------------------------------------------------------------------------------------------------

local function buildHead(line)
  local head = CreateFrame("Frame", nil, line)
  head:SetAllPoints(line)
  head.Label = head:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  head.Label:SetPoint("LEFT", 4, 0)
  head.Count = head:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  head.Count:SetPoint("LEFT", head.Label, "RIGHT", 4, 0)
  return head
end

local function drawHead(head, shows)
  head.Label:SetText(shows.head)
  head.Count:SetText(shows.count)
  Kit.Tooltip(head, shows.tip and function(tooltip)
    Env.call("GameTooltip_SetTitle", tooltip, shows.head)
    Env.call("GameTooltip_AddNormalLine", tooltip, shows.tip)
  end)
end

-- A released fish comes back (K60), or the player hears on Blizzard's red error line why it cannot (UI/Blizzard_UIErrorsFrame/
-- Mainline/UIErrorsFrame.lua:166-168). A refused act changes nothing, and the list shows what is true now.
local function bringBack(id)
  local ok, why = ns.Living.Undo(id)
  if ok then return end
  Env.call("UIErrorsFrame.AddExternalErrorMessage", Env.resolve("UIErrorsFrame"), L.REFUSED[why] or why)
  draw()
end

-- The art of Blizzard's collection lists at its own size (ui-style.md row 9; their button: UI/Blizzard_Collections/Mainline/
-- Blizzard_MountCollection.xml:80-190). A client without it gets the marble of Blizzard's own insets, fileID 374154, and the
-- light of its friends list, fileID 136809 (UI/Blizzard_FriendsFrame/Camelot/FriendsFrame.xml:358).
local MARBLE = "Interface\\FrameGeneral\\UI-Background-Marble"
local LIGHT = "Interface\\QUESTFRAME\\UI-QuestLogTitleHighlight"
local SELECT = 1115 -- SOUNDKIT.U_CHAT_SCROLL_BUTTON (UI/Blizzard_SharedXML/Mainline/SoundKitConstants.lua:68), by row 9

-- The art is the button. What feels the mouse itself, the mood and Bring back, stands beside it, so that no click is taken for
-- another.
local function buildRow(line)
  local row = CreateFrame("Frame", nil, line)
  row:SetAllPoints(line)
  local button = CreateFrame("Button", nil, row)
  row.Button = button
  button:SetSize(209, 46)
  button:SetPoint("TOPLEFT")
  button:SetScript("OnClick", function()
    Kit.Sound(SELECT)
    ns.Away.Presence("click") -- as on every button of ours (UI/Kit.lua)
    ns.ResidentCard.Open(row.id)
  end)
  local ground = button:CreateTexture(nil, "BACKGROUND")
  ground:SetAllPoints(button)
  Kit.Atlas(ground, "PetList-ButtonBackground", MARBLE)
  if Kit.HasAtlas("PetList-ButtonHighlight") then
    button:SetHighlightAtlas("PetList-ButtonHighlight")
  else
    button:SetHighlightTexture(LIGHT, "ADD")
  end
  row.Icon = Kit.Icon(button, TUNABLE.icon)
  row.Icon:SetPoint("LEFT", TUNABLE.iconLeft, 0)
  local function text(font)
    local s = button:CreateFontString(nil, "ARTWORK", font)
    s:SetWidth(TUNABLE.textWidth)
    s:SetJustifyH("LEFT")
    s:SetWordWrap(false)
    return s
  end
  row.Name, row.Size, row.Left = text("FriendsFont_Normal"), text("FriendsFont_Small"), text("FriendsFont_Small")
  row.Size:SetPoint("TOPLEFT", row.Name, "BOTTOMLEFT", 0, -3)
  row.Left:SetPoint("TOPLEFT", row.Size, "BOTTOMLEFT", 0, -2)
  row.Quality = row:CreateFontString(nil, "ARTWORK", "FriendsFont_Small")
  row.Mood = Kit.Mood(row)
  row.Mood:SetPoint("TOP", button, "TOPRIGHT", TUNABLE.besideMiddle, -TUNABLE.moodTop)
  row.Back = Kit.Button(row, L.BRING_BACK, function() bringBack(row.id) end)
  row.Back:SetWidth(TUNABLE.backWidth)
  row.Back:SetPoint("TOP", button, "TOPRIGHT", TUNABLE.besideMiddle, -TUNABLE.backTop)
  return row
end

-- fish: a row of the view. A released one has the seconds it has left, and no mood. isFull: neither place has room for one more.
local function drawRow(row, fish, isFull)
  local released = fish.left ~= nil
  row.id = fish.id
  row.Icon:Set(fish.item, fish.q)
  row.Name:SetText(fish.name or Env.itemName(fish.item))
  row.Name:SetTextColor(Kit.QualityColor(fish.q))
  row.Size:SetText(L.DOT:format(ns.Resident.GRADES[fish.grade], Kit.Weight(fish.w)))
  row.Left:SetText(released and L.LEFT:format(Kit.Ago(fish.left)) or "")
  row.Quality:SetText(Kit.QualityWord(fish.q))
  local top = released and TUNABLE.nameTopOfThree or TUNABLE.nameTop
  row.Name:ClearAllPoints()
  row.Name:SetPoint("TOPLEFT", TUNABLE.textLeft, -top)
  row.Quality:ClearAllPoints()
  row.Quality:SetPoint("TOP", row.Button, "TOPRIGHT", TUNABLE.besideMiddle, -top)
  row.Mood:Set(fish.mood, fish.moodLeft)
  row.Back:SetShown(released)
  row.Back:SetReason(isFull and L.REFUSED.full or nil)
  row.Button:EnableMouse(not released) -- the card shows residents only
end

-- Fills one line of the list, which may have shown anything before.
local parts = {} -- line -> { head =, row = }, each made when the line first needs it
local function drawLine(line, element)
  local shows, has = element.shows, parts[line] or {}
  parts[line] = has
  if shows.head then
    has.head = has.head or buildHead(line)
    drawHead(has.head, shows)
  else
    has.row = has.row or buildRow(line)
    drawRow(has.row, shows.fish, shows.isFull)
  end
  if has.head then has.head:SetShown(shows.head ~= nil) end
  if has.row then has.row:SetShown(shows.fish ~= nil) end
end

local function heightOf(element) return element.id and TUNABLE.rowHeight or TUNABLE.headHeight end

-- What the list says, from the top: { { group =, id =, shows = { head =, count =, tip = } or { fish =, isFull = } }, ... }. group and
-- id tell which line it is; a head has no id.
local function elementsOf(view)
  local elements = {}
  local noReserve = #view.reserve.rows >= view.reserve.slots
  local isFull = noReserve and #view.display >= view.chamber.capacity
  local function group(head, count, rows, tip)
    elements[#elements + 1] = { group = head, shows = { head = head, count = count, tip = tip } }
    for _, fish in ipairs(rows) do
      elements[#elements + 1] = { group = head, id = fish.id, shows = { fish = fish, isFull = isFull } }
    end
  end
  group(L.TANK, L.OF:format(#view.display, view.chamber.capacity), view.display)
  group(L.RESERVE, L.OF:format(#view.reserve.rows, view.reserve.slots), view.reserve.rows,
    noReserve and L.FULL or L.RESTING:format(view.reserve.slots))
  if #view.released > 0 then group(L.RELEASED, L.COUNT:format(#view.released), view.released) end
  return elements
end

local function sameLine(a, b) return a ~= nil and b ~= nil and a.group == b.group and a.id == b.id end

-- The list itself ------------------------------------------------------------------------------------------------------
-- Both kinds have two functions. Set(elements, fromTop) shows other elements, from the first on or at the place it had.
-- Redraw() fills the lines in view again, for elements that show something new.

local function place(ground)
  ground:SetPoint("TOPLEFT", TUNABLE.left, -TUNABLE.top)
  ground:SetPoint("BOTTOMRIGHT", -TUNABLE.right, TUNABLE.bottom)
end

-- Blizzard's own (ui-style.md row 9). The bar stands as the loot window's does (UI/Blizzard_UIPanels_Game/Mainline/
-- ScrollingFlatPanel.xml:26-31). Two things about it are ours:
--   its arrows and its thumb play their sounds past our mute (UI/Blizzard_SharedXML/Shared/Frame/EventButton.lua:14-34), so we play
--     them instead (ui-style.md Rule 5);
--   while one is held it scrolls by itself until the left button is let go over it (UI/Blizzard_SharedXML/Shared/Scroll/
--     ScrollBar.lua:35-40, 296-428). That never comes for a right click on an arrow, or when the panel closes or the list gets too
--     short for a thumb in the meantime, so it stops then as well.
local function scrolling(f, box, bar)
  place(box)
  bar:SetPoint("TOPLEFT", f, "TOPRIGHT", -16, -28)
  bar:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", -16, 6)
  local function stop() bar:UnregisterUpdate() end
  for _, button in ipairs({ bar.Back, bar.Forward, bar.Track.Thumb }) do
    local kit = button.mouseDownSoundKitID
    button.mouseDownSoundKitID = nil
    button:RegisterCallback("OnMouseDown", function() Kit.Sound(kit) end, Roster)
    button:RegisterCallback("OnMouseUp", stop, Roster)
  end
  bar:HookScript("OnHide", stop)
  bar.Track.Thumb:HookScript("OnHide", stop)
  local view = CreateScrollBoxListLinearView()
  view:SetElementInitializer("Frame", drawLine)
  view:SetElementExtentCalculator(function(_, element) return heightOf(element) end)
  ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
  return {
    -- Its second argument: whether to keep its place (UI/Blizzard_SharedXML/Shared/Scroll/ScrollBox.lua:703-715).
    Set = function(elements, fromTop) box:SetDataProvider(CreateDataProvider(elements), not fromTop) end,
    Redraw = function()
      box:ForEachFrame(function(line, element) drawLine(line, element) end) -- without an answer: a true one would end it
    end,
  }
end

-- For a client without it: a page of whole lines, which a notch of the mouse wheel moves by one.
local function paging(f)
  local page, lines, held, shown, first = CreateFrame("Frame", nil, f), {}, {}, nil, 1
  place(page)
  -- The last line that fits on the page with those from here on, downwards (step 1) or upwards (step -1).
  local function lastFrom(i, step)
    local room = TUNABLE.height - TUNABLE.top - TUNABLE.bottom
    while shown[i] and heightOf(shown[i]) <= room do
      room, i = room - heightOf(shown[i]), i + step
    end
    return i - step
  end
  local function fill()
    first = math.max(1, math.min(first, lastFrom(#shown, -1)))
    local last, y = lastFrom(first, 1), 0
    for i = first, last do
      local slot, element = i - first + 1, shown[i]
      local line = lines[slot] or CreateFrame("Frame", nil, page)
      lines[slot] = line
      -- Hidden before it shows another fish, as Blizzard's list does: a click half done on the first, or a tooltip of it, ends.
      if not sameLine(held[slot], element) then line:Hide() end
      held[slot] = element
      line:ClearAllPoints()
      line:SetPoint("TOPLEFT", 0, -y)
      line:SetPoint("TOPRIGHT", 0, -y)
      line:SetHeight(heightOf(element))
      drawLine(line, element)
      line:Show()
      y = y + heightOf(element)
    end
    for slot = last - first + 2, #lines do lines[slot]:Hide() end
  end
  page:EnableMouseWheel(true)
  page:SetScript("OnMouseWheel", function(_, delta)
    first = first - delta
    fill()
  end)
  return {
    Set = function(elements, fromTop)
      shown, first = elements, fromTop and 1 or first
      fill()
    end,
    Redraw = fill,
  }
end

-- A frame of one of Blizzard's templates, or nil when the client lacks it. A client that could not say may still refuse it.
local function make(ftype, f, template)
  if not Kit.HasTemplate(template) then return nil end
  local ok, made = pcall(CreateFrame, ftype, nil, f, template)
  return ok and made or nil
end

local function makeList(f)
  local box = make("Frame", f, "WowScrollBoxList")
  local bar = box and make("EventFrame", f, "MinimalScrollBar")
  if bar then return scrolling(f, box, bar) end
  if box then box:Hide() end
  return paging(f)
end

local function sameLines(a, b)
  if #a ~= #b then return false end
  for i, element in ipairs(a) do
    if not sameLine(element, b[i]) then return false end
  end
  return true
end

-- While the same fish live in the same places the lines stay as they are, and only what they say changes. Blizzard's list hides
-- each line to show other elements, and with it would go a click half done and a tooltip: motes come down every few seconds.
local elements = {} -- what the list shows
function draw(fromTop)
  local new = elementsOf(ns.Living.View())
  if fromTop or not sameLines(new, elements) then
    elements = new
    list.Set(elements, fromTop)
    return
  end
  for i, element in ipairs(elements) do element.shows = new[i].shows end
  list.Redraw()
end

-- The panel ------------------------------------------------------------------------------------------------------------

local function build()
  frame = Kit.Panel("AzerothAquariumRoster", L.TITLE, TUNABLE.width, TUNABLE.height)
  list = makeList(frame)
  local since = 0
  frame:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed
    if since < TUNABLE.refreshEvery then return end
    since = 0
    draw()
  end)
end

-- At the tank's left edge, since the card docks at its right one. Without a tank to stand beside, the card opens in the middle of
-- the screen, and the list stands left of that.
local function dock()
  local tank = ns.TankWindow.frame
  frame:ClearAllPoints()
  if tank and tank:IsShown() and not ns.TankWindow:IsWatching() then
    frame:SetPoint("TOPRIGHT", tank, "TOPLEFT", -TUNABLE.gap, 0)
  else
    frame:SetPoint("RIGHT", UIParent, "CENTER", -TUNABLE.besideCard, 0)
  end
end

-- Escape and the red X hide the frame itself, so the frame is what knows.
local function isShown() return frame ~= nil and frame:IsShown() end

function Roster.Show()
  if isShown() then return end
  if not frame then build() end
  dock()
  frame:Show() -- first: Blizzard's list has lines only for the height it has, and a hidden one may have none yet
  draw(true)
end

function Roster.Hide()
  if frame then frame:Hide() end
end

function Roster.Toggle()
  if isShown() then Roster.Hide() else Roster.Show() end
end

function Roster:OnAddonLoaded()
  ns.bus:On("LIVING_CHANGED", function()
    if isShown() then draw() end
  end)
end
