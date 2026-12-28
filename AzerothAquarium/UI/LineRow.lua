-- The fishing row on the screen: one small row above Blizzard's cast bar that says what the next press does, then what was caught and
-- what became of it, a miss, and what the trip brought. "The words", step 1 of the Line Home:
-- docs/design/owner-forks.md#decided-line-home-2026-12-25, by docs/design/fishing-moment.md sections 3 and 4 and docs/design/ui-style.md
-- row 38.
-- It draws what LINE_ROW on ns.bus brings (Adapters/Line.lua), when it brings it, and nothing else. What a row says, and when, is decided in
-- Sim/Line.lua, whose header has its fields. This file knows no event and no name of fishing, and asks the client only about frames.
-- Nobody can know a bite, so nothing here moves, glows or sounds, and a row changes only as a new one comes. The one motion is the fade.
-- It borrows nothing: clicks pass through the row, but for the trip's closing line, which opens the trip summary, and for the example.
-- That one stands there while Blizzard's Edit Mode is open: the player drags it where he wants the row, and a right click takes the row
-- back to its own place above the cast bar. settings.line switches the row off (Adapters/Line.lua reads it), settings.places keeps its place
-- (both Core/SavedData.lua).
-- Evidence: stub-verified only (tests/test_linerow.lua). How it looks, and whether a Fishing cast shows in Blizzard's cast bar at all, is for
-- ui-style.md section 9, probe 13. The row has a place without that bar too.
--
-- ns.LineRow.Tops()   for the toast above it (UI/CatchToast.lua): how high the row's upper edge is, from the screen's lower one, where it comes
--                     next, and where it stands if it is there. Nothing when the player has moved the row or switched it off
-- In citations UI/ is Blizzard's Forever source, as in ui-style.md's path keys.
local _, ns = ...
local Env, Kit = ns.Env, ns.Kit

local LineRow = {}
ns.LineRow = LineRow
ns.RegisterModule("LineRow", LineRow)

-- fishing-moment.md section 3. The place of the key stays free when there is none, so that the words do not move.
local WIDTH, HEIGHT = 248, 32
local KEY_WIDTH, KEY_HEIGHT, KEY_SCALE = 40, 35, 0.8 -- KeyBindingTemplate's own size
local KEY_RIGHT = KEY_WIDTH * KEY_SCALE -- where it ends on the row
local PLATE_LEFT, PLATE_HEIGHT = 40, 28
local MARGIN = 8 -- from the plate's edge, or from the fish, to the words
local ABOVE_BAR = 8 -- from the top edge of the cast bar
local FADE = 0.2 -- seconds

-- TUNABLE: numbers that no document gives, or only as a first try. Provisional defaults.
local TUNABLE = {
  provisional = true,
  bottom = 240, -- the row's lower edge without a cast bar to go by, in the middle (section 3 marks it as one to tune)
  iconLeft = 4, -- the fish from the plate's left edge: its round border, 35 wide, then just stays on the plate
  textTop = 5, -- the first line from the row's top edge, and the second from the lower one: 12 and 10 high, they fill the plate
  keyRoom = 26, -- for a key's name on the cap, of its 40: about the flat part of the picture. A longer name makes the cap wider
}
LineRow.TUNABLE = TUNABLE

-- What stands in where a client lacks the art: the older tutorial's key and mouse, one sheet for both (UI/Blizzard_FrameXML/Mainline/
-- TutorialFrame.lua:214-220, TutorialFrame.xml:46-49), and a dialog's dark ground.
local TUTORIAL = "Interface\\TutorialFrame\\UI-TUTORIAL-FRAME"
local DARK = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark"

-- A line's fonts, each for when the one before it is too wide: one line alone, the first of two, and the second.
local ONE = { "GameFontHighlightLarge", "GameFontHighlight", "GameFontHighlightSmall" }
local FIRST = { "GameFontNormal", "GameFontNormalSmall" }
local SECOND = { "GameFontHighlightSmall" }
-- The parts of a catch's second line that go when it is too wide, in this order. What became of the fish stays.
local GOES = { "more", "glimmer", "grade", "special" }

local NAME = "AzerothAquariumLine" -- the frame's, and so its place's in settings.places
local EXAMPLE = { lines = { "Fishing row", "Drag to move, right-click to reset" } } -- in Edit Mode. It names no key, for none would do anything

local frame -- made with the first row
local truth -- the row that LINE_ROW brought last, or nil
local row -- what it shows: truth, EXAMPLE, or nil while it fades out and after
local alpha = 0
local spot -- its place above Blizzard's cast bar, { x, y } from the middle of the screen's lower edge, or nil
local standsAt -- how high it stands when it is at its own place
local chosen -- where the player put it in this session, as settings.places has it, or false once he took it back
local isMoving = false -- whether it hangs on the mouse

-- A plain number of the client's, else nil: a secret one says nothing.
local function number(v) return not Env.isSecret(v) and type(v) == "number" and v or nil end

-- The words ------------------------------------------------------------------------------------------------------------

-- Writes the text in the first of these fonts in which the room is enough, or else in the last. Returns whether it is enough, which it counts
-- as when nobody can tell, and if not, how wide the text is.
local function write(s, text, room, fonts)
  local width
  s:Show()
  s:SetWidth(0) -- as wide as its text
  s:SetTextScale(1)
  for _, font in ipairs(fonts) do
    s:SetFontObject(font)
    s:SetText(text)
    width = number(s:GetStringWidth()) or 0
    if width <= room then return true end
  end
  return false, width
end

-- The same for words that must stand there whole: no font of the client's should be too wide for them, but then they get smaller still.
local function writeWhole(s, text, room, fonts)
  local isEnough, width = write(s, text, room, fonts)
  if not isEnough then s:SetTextScale(room / width) end
end

-- A catch's second line, without the parts that are too much for it. Returns whether anything is left.
local function writeParts(parts, room)
  local gone, count, isEnough, width = {}
  for _, kind in ipairs({ "nothing", unpack(GOES) }) do
    gone[kind] = true
    local left = {}
    for _, part in ipairs(parts) do
      if not gone[part.kind] then left[#left + 1] = part end
    end
    if #left ~= count then -- else it is the text that was too wide already
      count = #left
      isEnough, width = write(frame.Second, ns.Line.Join(left), room, SECOND)
      if isEnough then return count > 0 end
    end
  end
  frame.Second:SetTextScale(room / width)
  return true
end

local function stand(s, point, left, y)
  s:ClearAllPoints()
  s:SetPoint(point, left, y)
end

-- Words are never cut, but for a fish's name, which ends in dots if it must. A sentence that is too wide for one line stands in its two halves,
-- and a second line that is too wide goes. The name of a find that is no fish may take both lines, "Prince Magni Bronzebeard's Silver Coin" say.
local function drawWords()
  local left = PLATE_LEFT + MARGIN + (row.item and TUNABLE.iconLeft + PLATE_HEIGHT or 0)
  local room = WIDTH - MARGIN - left
  local words, second, halves = row.lines[1], row.lines[2], row.halves
  for _, s in ipairs({ frame.One, frame.First, frame.Name, frame.Second }) do s:Hide() end
  local isTwo
  if row.parts then
    isTwo = writeParts(row.parts, room) and (row.q ~= nil or write(frame.Name, words, room, FIRST))
  elseif second then
    isTwo = write(frame.Second, second, room, SECOND)
  elseif halves and not write(frame.One, words, room, { ONE[1] }) then
    isTwo, words = true, halves[1]
    writeWhole(frame.Second, halves[2], room, SECOND)
  end
  for _, s in ipairs(isTwo and { frame.One } or { frame.Name, frame.Second }) do s:Hide() end
  local top = isTwo and (row.item and frame.Name or frame.First) or frame.One
  local fonts = isTwo and FIRST or ONE
  if not row.item then
    writeWhole(top, words, room, fonts)
  elseif not write(top, words, room, fonts) then
    top:SetWordWrap(row.q == nil)
    top:SetWidth(room)
  end
  if top == frame.Name then top:SetTextColor(Kit.QualityColor(row.q)) end -- behind the font's own. The player's too, and white for a find
  stand(top, isTwo and "TOPLEFT" or "LEFT", left, isTwo and -TUNABLE.textTop or 0)
  stand(frame.Second, "BOTTOMLEFT", left, TUNABLE.textTop)
end

-- Its place --------------------------------------------------------------------------------------------------------------

-- Where a frame is on the screen, its scale reckoned in: left, bottom, width, height, or nothing.
local function rectOf(name)
  local left, bottom, width, height = Env.call(name .. ".GetScaledRect", Env.resolve(name))
  left, bottom, width, height = number(left), number(bottom), number(width), number(height)
  if left and bottom and width and height then return left, bottom, width, height end
end

-- The place above Blizzard's cast bar, or nil: another addon may have replaced it, and the player can hang it on his portrait.
local function aboveCastBar()
  local bar = Env.resolve("PlayerCastingBarFrame")
  if type(bar) ~= "table" then return nil end
  local isVisible = Env.call("PlayerCastingBarFrame.IsVisible", bar)
  local isKnown, isAttached = pcall(bar.IsAttachedToPlayerFrame, bar) -- nil is a no: the bar has never hung there
  if Env.isSecret(isVisible) or Env.isSecret(isAttached) or not isVisible or not isKnown or isAttached then return nil end
  local left, bottom, width, height = rectOf("PlayerCastingBarFrame")
  local screenLeft, screenBottom, screenWidth, screenHeight = rectOf("UIParent")
  local scale = number(Env.call("UIParent.GetEffectiveScale", UIParent))
  if not left or not screenLeft or not scale then return nil end
  local x, y = left + width / 2 - screenLeft - screenWidth / 2, bottom + height - screenBottom
  if math.abs(x) > screenWidth / 2 or y < 0 or y > screenHeight then return nil end -- moved out of sight
  return { x = math.floor(x / scale + 0.5), y = math.floor(y / scale + 0.5) + ABOVE_BAR }
end

-- The player's settings and places. What is no table holds nothing: beside a newer addon's save nobody knows their shape.
local function settings()
  local found = type(ns.db) == "table" and ns.db.settings
  return type(found) == "table" and found or {}
end
local function places()
  local found = settings().places
  return type(found) == "table" and found or {}
end

-- Where the player moved the row. Nowhere: false or nil.
local function moved()
  if chosen ~= nil then return chosen end
  local place = places()[NAME]
  return ns.SavedData.IsPlace(NAME, place) and place or nil
end

-- place: or false, for its own one. The session keeps it as well, for beside a newer addon's save nothing is written.
local function keep(place)
  chosen = place
  if not ns.readOnly then places()[NAME] = place or nil end
end

-- The one function that places the row. It never moves by itself while it can be seen: this runs as it comes in from nothing, and as the
-- player takes it back.
local function place()
  local by = moved()
  frame:ClearAllPoints()
  if by then return frame:SetPoint(by.point, UIParent, by.relativePoint, by.x, by.y) end
  standsAt = spot and spot.y or TUNABLE.bottom
  frame:SetPoint("BOTTOM", UIParent, "BOTTOM", spot and spot.x or 0, standsAt)
end

function LineRow.Tops()
  if moved() or settings().line == false then return end
  local next = (spot and spot.y or TUNABLE.bottom) + HEIGHT
  if frame and frame:IsShown() then return next, standsAt + HEIGHT end
  return next
end

-- The mouse ------------------------------------------------------------------------------------------------------------

local function onDragStart()
  if row ~= EXAMPLE then return end
  isMoving = true
  frame:StartMoving()
end

-- The end of a move, once: at the drop, or before it when the row goes. As in UI/Kit.lua, the frame is told to stay out of the client's
-- layout cache, and the anchor to the screen that the client has given it is kept in whole numbers. GetPoint "may return nothing"
-- (ForeverAPI d7ba56e, docs/widgets/Frame.md:83).
local function letGo()
  if not isMoving then return end
  isMoving = false
  frame:StopMovingOrSizing()
  frame:SetUserPlaced(false)
  local point, _, relativePoint, x, y = frame:GetPoint(1)
  x, y = number(x), number(y)
  local by = x and y and { point = point, relativePoint = relativePoint, x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
  if ns.SavedData.IsPlace(NAME, by) then keep(by) end
end

local function onClick(_, button)
  if row == EXAMPLE and button == "RightButton" then
    letGo()
    keep(false)
    spot = aboveCastBar()
    place()
  elseif row and row.closing and button == "LeftButton" then
    ns.Away.Presence("click") -- like one on the tank (docs/design/idle-progression.md section 2.1)
    ns.TripSummary.Show()
  end
end

-- The row --------------------------------------------------------------------------------------------------------------

-- Blizzard's key cap, or one of the older picture.
local function makeCap(parent)
  local cap = Kit.Make("Frame", nil, parent, "KeyBindingTemplate")
  if not cap then
    cap = CreateFrame("Frame", nil, parent)
    cap.KeyIcon = cap:CreateTexture(nil, "ARTWORK")
    cap.KeyIcon:SetAllPoints(cap)
    cap.KeyBind = cap:CreateFontString(nil, "ARTWORK", "Number16Font")
    cap.KeyBind:SetPoint("CENTER")
    local black = Env.resolve("BLACK_FONT_COLOR")
    if black then cap.KeyBind:SetTextColor(black:GetRGB()) end
  end
  if not Kit.Atlas(cap.KeyIcon, "newplayertutorial-icon-key", TUTORIAL) then
    cap.KeyIcon:SetTexCoord(0.1542969, 0.3007813, 0.8046875, 0.9433594)
    cap.KeyBind:ClearAllPoints()
    cap.KeyBind:SetPoint("CENTER", 0, 5) -- the flat part of that key lies higher: 10 of 72 there
  end
  cap:SetHeight(KEY_HEIGHT)
  return cap
end

-- The name of a key is short already, in the client's own way (Adapters/LineKeys.lua). For a longer one, "Num Pad 5" say, Blizzard makes
-- the cap wider too (UI/Blizzard_TutorialManager/Blizzard_TutorialMainFrame.lua:234-243). It grows away from the words, and where the screen
-- ends beside the row it gets smaller instead.
local function drawCap(key)
  local cap = frame.Cap
  cap:SetShown(key ~= nil)
  if not key then return end
  cap.KeyBind:SetText(key)
  local width = KEY_WIDTH + math.max(0, (number(cap.KeyBind:GetStringWidth()) or 0) - TUNABLE.keyRoom)
  local room = KEY_RIGHT + math.max(0, number(frame:GetLeft()) or math.huge)
  local scale = math.min(KEY_SCALE, room / width)
  cap:SetWidth(width)
  cap:SetScale(scale)
  cap:ClearAllPoints()
  cap:SetPoint("RIGHT", frame, "LEFT", KEY_RIGHT / scale, 0) -- in its own scale
end

local function words(f, font)
  local s = f:CreateFontString(nil, "ARTWORK", font)
  s:SetJustifyH("LEFT")
  s:SetWordWrap(false)
  return s
end

local function build()
  local f = CreateFrame("Button", NAME, UIParent)
  f:Hide()
  f:SetSize(WIDTH, HEIGHT)
  f:SetClampedToScreen(true)
  f:SetHitRectInsets(PLATE_LEFT, 0, 0, 0) -- a click beside the plate goes through, always
  f:SetMovable(true)
  f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnClick", ns.Probe.Guard("LineRow:click", onClick))
  f:SetScript("OnDragStart", ns.Probe.Guard("LineRow:drag", onDragStart))
  f:SetScript("OnDragStop", ns.Probe.Guard("LineRow:drop", letGo))
  f:SetScript("OnHide", ns.Probe.Guard("LineRow:hide", letGo)) -- also when the whole interface is hidden: then no drop may come
  f.Plate = f:CreateTexture(nil, "BACKGROUND")
  f.Plate:SetSize(WIDTH - PLATE_LEFT, PLATE_HEIGHT)
  f.Plate:SetPoint("RIGHT")
  Kit.Atlas(f.Plate, "ui-castingbar-textbox", DARK) -- under Blizzard's own bar (UI/Blizzard_UIPanels_Game/Mainline/CastingBarFrame.xml:198)
  f.Cap = makeCap(f)
  f.Mouse = f:CreateTexture(nil, "ARTWORK")
  f.Mouse:SetSize(21, 28)
  f.Mouse:SetPoint("CENTER", f, "LEFT", KEY_RIGHT / 2, 0)
  if not Kit.Atlas(f.Mouse, "newplayertutorial-icon-mouse-rightbutton", TUTORIAL) then
    f.Mouse:SetTexCoord(0.0019531, 0.1484375, 0.6269531, 0.8222656)
  end
  f.Icon = Kit.Icon(f, PLATE_HEIGHT)
  f.Icon:SetPoint("LEFT", PLATE_LEFT + TUNABLE.iconLeft, 0)
  f.One, f.First, f.Name, f.Second = words(f, ONE[1]), words(f, FIRST[1]), words(f, FIRST[1]), words(f, SECOND[1])
  return f
end

local function draw()
  drawCap(row.cap)
  frame.Mouse:SetShown(row.mouse == "right")
  frame.Icon:SetShown(row.item ~= nil)
  if row.item then frame.Icon:Set(row.item, row.q) end
  drawWords()
end

-- A line is out for certain: one second after it went out, and so its bar is up.
local function isOut() return truth ~= nil and (truth.state == "wait" or truth.state == "turn") end

-- As the row comes to one of the two, and a frame later: at a /reload the bar may come up behind the row.
local readPlace = ns.Probe.Guard("LineRow:place", function()
  if isOut() then spot = aboveCastBar() end
end)

-- What comes ------------------------------------------------------------------------------------------------------------

-- Runs each frame, but only during a fade. What hides a popup, a fight above all, ends the row at once.
local fade = ns.Probe.Guard("LineRow:fade", function(_, elapsed)
  if not row and ns.Popups.Blocked() then elapsed = FADE end
  alpha = math.max(0, math.min(1, alpha + (row and elapsed or -elapsed) / FADE))
  frame:SetAlpha(alpha)
  if alpha ~= (row and 1 or 0) then return end
  frame:SetScript("OnUpdate", nil)
  if not row then frame:Hide() end
end)

local function show(new)
  local old = row
  row = new
  if not row and not frame then return end
  frame = frame or build()
  if row then
    if not frame:IsShown() then place() end
    draw()
    frame:Show()
  else -- the words fade, but a key or a button that stands there works, and so does one in the words: "Press K"
    frame.Cap:Hide()
    frame.Mouse:Hide()
    if old and old.state == "hint" then frame.Second:Hide() end
  end
  frame:EnableMouse(row ~= nil and (row == EXAMPLE or row.closing == true))
  -- Edit Mode has frames at MEDIUM that take the mouse (UI/Blizzard_EditMode/Shared/EditModeSystemTemplates.xml:11).
  frame:SetFrameStrata(row == EXAMPLE and "HIGH" or "MEDIUM")
  frame:SetScript("OnUpdate", fade)
  fade(frame, 0)
end

local function hear(new)
  local wasOut = isOut()
  truth = new
  if row ~= EXAMPLE then show(truth) end
  if isOut() and not wasOut then Env.call("C_Timer.After", 0, readPlace) end
end

-- Edit Mode ------------------------------------------------------------------------------------------------------------

local editor -- shown, and so at work in each frame, only while Edit Mode is open

-- Blizzard puts the window of its Edit Mode away for a while, for Quick Keybind say, and tells nobody (UI/Blizzard_EditMode/Shared/
-- EditModeSystemTemplates.lua:1204-1207). In doubt it is there.
local function isAway()
  local isShown = Env.call("EditModeManagerFrame.IsShown", Env.resolve("EditModeManagerFrame"))
  return not Env.isSecret(isShown) and isShown == false
end

-- Edit Mode stays open through a fight. That ends the example all the same, and so does whatever else hides a popup, until it is over.
local function look()
  local is = editor:IsShown() and not isAway() and settings().line ~= false and not ns.Popups.Blocked()
  if is == (row == EXAMPLE) then return end
  if is then
    spot = aboveCastBar() -- Edit Mode shows the bar too
    show(EXAMPLE)
  else
    letGo()
    show(truth)
  end
end

-- The example comes with the next frame, when everything of Edit Mode has its place, and goes at once.
local function onEditMode(isOpen)
  return ns.Probe.Guard("LineRow:edit", function()
    if not editor then
      editor = CreateFrame("Frame", nil, UIParent)
      editor:SetScript("OnUpdate", ns.Probe.Guard("LineRow:look", look))
    end
    editor:SetShown(isOpen)
    if not isOpen then look() end
  end)
end

function LineRow:OnAddonLoaded()
  ns.bus:On("LINE_ROW", hear)
  local registry = Env.resolve("EventRegistry") -- without it the row cannot be moved
  Env.call("EventRegistry.RegisterCallback", registry, "EditMode.Enter", onEditMode(true), LineRow)
  Env.call("EventRegistry.RegisterCallback", registry, "EditMode.Exit", onEditMode(false), LineRow)
end
