-- One fish at a glance, and every act on it: moving, swapping, naming and releasing.
-- Implements docs/design/owner-forks.md#decided-keep-rule-2026-12-01: "Release needs a confirmation and can be undone for 24 h."
-- Its look and its parts are docs/design/ui-style.md section 3, "Resident card", and docs/design/gdd.md:704. What it shows
-- comes from ns.Living.View(), and what the player does goes through ns.Living (docs/design/living-barrel.md sections 3 and 4).
-- A trait that nobody can see at a catch stays "Hidden": the view does not even bring it. In citations UI/ is Blizzard's Forever
-- source, as in ui-style.md's path keys.
-- Evidence: stub-verified only (tests/test_residentcard.lua). How it looks is for ui-style.md section 9's probes.
--
-- ns.ResidentCard (call with a dot):
--   Open(id)   the card of this resident, beside the tank window. Nothing for a fish that is gone: a toast can wait for long
--   Close()
--   Shown()    -> the id of the fish on the card, or nil while it is closed
local _, ns = ...
local Env, Kit = ns.Env, ns.Kit

local Card = {}
ns.ResidentCard = Card
ns.RegisterModule("ResidentCard", Card)

-- Every text of this file.
local L = {
  TITLE = "Resident",
  DOT = "%s · %s",
  CHOICE = "%s · %s · %s · %s", ALIKE = "%s · %s · %.0f an hour", NAMED = "%s (%s)",
  ROLLED = "rolled",
  GLINT = "A glint at night",
  HIDDEN = "? Hidden",
  LOST = "%s: some of its traits are lost",
  PER_HOUR = "Glimmer an hour",
  RESTING = "Resting: needs nothing, makes nothing",
  CAUGHT = "Caught in %s, %s", CAUGHT_IN = "Caught in %s", CAUGHT_ON = "Caught on %s",
  CAUGHT_SOMEWHERE = "Caught in unknown waters",
  SEEDED = "From before the Living Barrel",
  TO_RESERVE = "To the Reserve", TO_TANK = "To the tank", SWAP = "Swap in?", PAIR = "Pair", RELEASE = "Release", NAME = "Name",
  RESERVE_FULL = "The Reserve is full",
  STEPS_BACK = "Who steps back to the Reserve?",
  NO_PAIR = "Spawning arrives with R5",
  NAMING_AT = "Naming begins at Keeper level %d",
  ASK_RELEASE = "Release %s? You can bring it back for %d hours from the Reserve list.",
  ASK_NAME = "Name your %s. Leave this empty for no name.",
  ACCEPT = "Accept", CANCEL = "Cancel",
  REFUSED = { -- by the reasons of ns.Living (living-barrel.md section 4), and last by three of our own
    gone = "That fish is not here any more",
    there = "It is there already",
    full = "There is no room for it",
    bad = "That name is empty or too long",
    fight = "Not in a fight",
    busy = "Answer the open question first",
    later = "Not now. Try again in a moment",
  },
}

-- The twelve traits by their names on screen (docs/design/gdd.md:413-421), those that can show at a catch first.
local TRAITS = { "Hardiness", "Temperament", "Sheen", "Mark", "Growth I", "Growth II", "Growth III", "Bounty I", "Bounty II",
  "Fertility", "Tempo", "Water affinity" }

-- TUNABLE: numbers that no document gives. Provisional defaults.
local TUNABLE = {
  provisional = true,
  gap = 8, -- between the tank window and the card: clear of the portrait, which hangs over the card's left edge
  footer = 294, -- the height below the well: the stable's 150 holds a level and slots, ours a sum, twelve traits and buttons
  nameWidth = 260, -- in the middle, clear of the portrait. A longer name ends in dots
  icon = 96, -- the fish in the well, its border 121 across: the well is 156 high
  margin = 18, -- of the footer's text from the window's edges
  gutter = 16, -- between the two columns of traits
  rowHeight = 17, -- of a trait
  sumTop = 14, traitsTop = 52, glimmerTop = 166, originTop = 192, -- from the well's lower edge
  buttonTop = 258, buttonGap = 6, -- the buttons, from the well's lower edge and between two of them
  buttonWidth = { move = 104, pair = 64, release = 80, name = 64 }, -- "To the Reserve" is the longest text
  refreshEvery = 1, -- seconds: the time left of a mood runs down without a LIVING_CHANGED, and it is told in minutes
}
Card.TUNABLE = TUNABLE

local WIDTH, HEIGHT = 384, 522 -- ui-style.md section 3, "Resident card"

local FISH_ICON = 133888 -- INV_Misc_Fish_02, the TOC's icon: the portrait on a client without the item's, as in UI/Kit.lua

local frame -- made at the first Open
local shown -- the fish it shows: its row of the view, as last drawn

local function rowOf(view, wanted)
  for _, rows in ipairs({ view.display, view.reserve.rows }) do
    for _, row in ipairs(rows) do
      if row.id == wanted then return row end
    end
  end
end

-- One trait: its name on the left, what is known of it on the right.
local function traitRow(f, index)
  local perColumn = #TRAITS / 2
  local column, line = math.floor((index - 1) / perColumn), (index - 1) % perColumn
  local width = (WIDTH - 2 * TUNABLE.margin - TUNABLE.gutter) / 2
  local x, y = TUNABLE.margin + column * (width + TUNABLE.gutter), -TUNABLE.traitsTop - line * TUNABLE.rowHeight
  local name = f:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  name:SetPoint("TOPLEFT", f, "BOTTOMLEFT", x, TUNABLE.footer + y)
  name:SetText(TRAITS[index])
  local value = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  value:SetPoint("TOPRIGHT", f, "BOTTOMLEFT", x + width, TUNABLE.footer + y)
  return { name = name, value = value }
end

-- The art and its places are those of Forever's stable (UI/Blizzard_StableUI/Camelot/Blizzard_StableUI.xml:104-181), but for the
-- height of the footer. A client without it gets the marble of Blizzard's own insets, fileID 374154.
local MARBLE = "Interface\\FrameGeneral\\UI-Background-Marble"
local function buildGround(f)
  local top = f:CreateTexture(nil, "BACKGROUND")
  Kit.Atlas(top, "ui-stables-subheader-bg", MARBLE)
  top:SetHeight(50)
  top:SetPoint("TOPLEFT", 4, -20)
  top:SetPoint("TOPRIGHT", -4, -20)
  local bottom = f:CreateTexture(nil, "BACKGROUND")
  Kit.Atlas(bottom, "ui-stables-footer-bg", MARBLE)
  bottom:SetHeight(TUNABLE.footer - 2)
  bottom:SetPoint("BOTTOMLEFT", 4, 4)
  bottom:SetPoint("BOTTOMRIGHT", -4, 4)
  if not Kit.HasAtlas("common-insideframe") then return end -- an edge alone, with nothing older like it
  local edge = f:CreateTexture(nil, "BORDER")
  edge:SetAtlas("common-insideframe")
  edge:SetHeight(TUNABLE.footer - 8)
  edge:SetPoint("BOTTOMLEFT", 4, 6)
  edge:SetPoint("BOTTOMRIGHT", -6, 6)
end

-- The fish in its well (ui-style.md row 34, whose 3D view comes with R4), its mood at the top left.
local function buildWell(f)
  local well = CreateFrame("Frame", nil, f, Kit.HasTemplate("InsetFrameTemplate") and "InsetFrameTemplate" or nil)
  well:SetPoint("TOPLEFT", 6, -72)
  well:SetPoint("BOTTOMRIGHT", -6, TUNABLE.footer)
  local water = well:CreateTexture(nil, "BACKGROUND")
  water:SetAllPoints(well)
  Kit.Atlas(water, "ui-stables-pet-model-bg", MARBLE)
  if Kit.HasTemplate("ShadowOverlayTemplate") then
    local shadow = CreateFrame("Frame", nil, well, "ShadowOverlayTemplate")
    shadow:SetAllPoints(well)
    shadow:SetFrameLevel(well:GetFrameLevel()) -- as the stable's: under the fish and its mood
  end
  f.Icon = Kit.Icon(well, TUNABLE.icon)
  f.Icon:SetPoint("CENTER")
  f.Mood = Kit.Mood(well)
  f.Mood:SetPoint("TOPLEFT", 14, -18)
  f.Species = well:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.Species:SetPoint("BOTTOM", 0, 5)
end

-- What can be seen of a fish, by the trait's name. Every other trait stays a "?", and the row of the view holds none of them.
local function known(row)
  return { Hardiness = row.hardy and "Hardy" or "Delicate", Temperament = row.temperament, Sheen = row.sheen,
    Mark = row.mark or row.carrier and L.GLINT or nil }
end

local draw

-- Why something did not happen, on Blizzard's red error line (UI/Blizzard_UIErrorsFrame/Mainline/UIErrorsFrame.lua:166-168).
local function refuse(why)
  Env.call("UIErrorsFrame.AddExternalErrorMessage", Env.resolve("UIErrorsFrame"), L.REFUSED[why] or why)
end

-- What the player does goes through ns.Living, which saves it and tells every window. A refused act changes nothing: the player
-- hears why, and the card shows what is true now. Returns why not, or nothing.
local function act(name, ...)
  local ok, why = ns.Living[name](...)
  if ok then return end
  refuse(why)
  if Card.Shown() then draw() end
  return why
end

-- The two popups are Blizzard's own (ui-style.md row 3). Both stay until they are answered, and a dead player gets them too.
-- Release asks before it takes a fish away (docs/design/owner-forks.md#decided-keep-rule-2026-12-01). Enter answers nothing there:
-- Blizzard's popup presses its first button only for one with enterClicksFirstButton (UI/Blizzard_StaticPopup/StaticPopup.lua:833).
local RELEASE, RENAME = "AZEROTHAQUARIUM_RELEASE", "AZEROTHAQUARIUM_RENAME"
StaticPopupDialogs.AZEROTHAQUARIUM_RELEASE = {
  text = L.ASK_RELEASE, button1 = L.RELEASE, button2 = L.CANCEL,
  timeout = 0, whileDead = true, hideOnEscape = true,
  OnAccept = function(_, fishID) act("Release", fishID) end, -- LIVING_CHANGED closes the card
}

-- As Blizzard names pets (RENAME_PET: UI/Blizzard_StaticPopup_Game/Mainline/GameDialogDefs.lua:1057-1099). It takes the
-- keyboard, because the player pressed Name. The save holds NAME_BYTES of a name (living-barrel.md section 6), and the letters of
-- many languages take two or three, so the box counts both.
-- [I] The client counts the end of a text as one byte more: Blizzard's chat box asks for 1280 bytes to hold 255 that show and
-- 1023 that do not (UI/Blizzard_ChatFrameBase/Mainline/ChatFrameEditBox.xml:3). If it does not, a name of 25 is refused, and
-- the popup stays. Blizzard's popups share the box, and not each of them sets its limits, so it gets back what it had.
local NAME_BYTES = 24
local bytesBefore, lettersBefore
StaticPopupDialogs.AZEROTHAQUARIUM_RENAME = {
  text = L.ASK_NAME, button1 = L.ACCEPT, button2 = L.CANCEL,
  hasEditBox = true,
  timeout = 0, whileDead = true, hideOnEscape = true,
  OnShow = function(dialog, fishID)
    local box, row = dialog:GetEditBox(), rowOf(ns.Living.View(), fishID)
    bytesBefore, lettersBefore = box:GetMaxBytes(), box:GetMaxLetters()
    box:SetMaxBytes(NAME_BYTES + 1)
    box:SetMaxLetters(NAME_BYTES)
    box:SetText(row and row.name or "")
    box:HighlightText()
    box:SetFocus()
  end,
  OnHide = function(dialog)
    dialog:GetEditBox():SetMaxBytes(bytesBefore)
    dialog:GetEditBox():SetMaxLetters(lettersBefore)
  end,
  OnAccept = function(dialog, fishID)
    local bad = act("Rename", fishID, dialog:GetEditBoxText()) == "bad"
    if bad then dialog:GetEditBox():SetFocus() end -- the click on Accept took the keyboard from it
    return bad -- true keeps it open, to mend the name
  end,
  EditBoxOnEnterPressed = function(box) StaticPopup_OnClick(box:GetParent(), 1) end,
  EditBoxOnEscapePressed = StaticPopup_StandardEditBoxOnEscapePressed,
}

-- The card asks one thing at a time, and always about its own fish: a new question takes the place of the last, and none stays
-- when the card shows another fish, when it closes, or when a fight begins, where a box would keep the keyboard.
-- The menu of askWhoStepsBack may stay up all the same, so its answer counts only while no question has gone since.
local questions = 0
local function withdraw()
  questions = questions + 1
  StaticPopup_Hide(RELEASE)
  StaticPopup_Hide(RENAME)
end

-- Whether it may ask now. "Every popup waits out combat and game dialogs" (docs/design/gdd.md:698), so the player hears why not.
local function mayAsk()
  withdraw()
  local fighting = Env.call("InCombatLockdown")
  local why = (Env.isSecret(fighting) or fighting) and "fight" or StaticPopup_IsAnyDialogShown() and "busy"
  if why then refuse(why) end
  return not why
end

local function ask(which, ...)
  if mayAsk() and not StaticPopup_Show(which, ...) then refuse("later") end
end

-- The fish of a list in words: name and kind, quality, grade and weight. Two that read alike get what else their cards show.
local function choices(rows)
  local words, count = {}, {}
  for i, row in ipairs(rows) do
    local name = Env.itemName(row.item)
    if row.name then name = L.NAMED:format(row.name, name) end
    words[i] = L.CHOICE:format(name, Kit.QualityWord(row.q), ns.Resident.GRADES[row.grade], Kit.Weight(row.w))
    count[words[i]] = (count[words[i]] or 0) + 1
  end
  for i, row in ipairs(rows) do
    if count[words[i]] > 1 then
      local seen, told = known(row), {}
      for _, trait in ipairs(TRAITS) do told[#told + 1] = seen[trait] end
      words[i] = L.ALIKE:format(words[i], table.concat(told, ", "), row.perHour)
    end
  end
  return words
end

-- TUNABLE, no document says it: the player picks who makes room, out of all on display in the tank's own order
-- (docs/design/gdd.md:278 has the button alone). It is a trade of places, so a full Reserve does not stop it.
local function askWhoStepsBack(button, inID)
  if not mayAsk() then return end
  local rows, mine = ns.Living.View().display, questions
  MenuUtil.CreateContextMenu(button, function(_, root)
    root:CreateTitle(L.STEPS_BACK)
    for i, words in ipairs(choices(rows)) do
      root:CreateButton(words, function()
        if questions ~= mine then return refuse("later") end
        act("Swap", inID, rows[i].id)
      end)
    end
  end)
end

-- What the first button says, why it cannot be pressed, and what it does.
local function moveOf(view, row)
  if row.at == "brook" then
    return L.TO_RESERVE, #view.reserve.rows >= view.reserve.slots and L.RESERVE_FULL or nil,
      function() act("Move", row.id, "reserve") end
  elseif #view.display >= view.chamber.capacity then
    return L.SWAP, nil, function(button) askWhoStepsBack(button, row.id) end
  end
  return L.TO_TANK, nil, function() act("Move", row.id, "brook") end
end

local function build(icon)
  local f = Kit.Window("AzerothAquariumResidentCard", L.TITLE, icon, WIDTH, HEIGHT)
  local function text(font) return f:CreateFontString(nil, "ARTWORK", font) end
  local function footerText(font, point, x, top)
    local s = text(font)
    s:SetPoint(point, f, (point:gsub("TOP", "BOTTOM")), x, TUNABLE.footer - top)
    return s
  end
  f.Name = text("GameFontNormalLarge")
  f.Name:SetPoint("TOP", 0, -31)
  f.Name:SetWidth(TUNABLE.nameWidth)
  f.Name:SetWordWrap(false)
  f.Size = text("GameFontHighlight")
  f.Size:SetPoint("TOP", f.Name, "BOTTOM", 0, -3)
  f.Rolled = text("GameFontNormalSmall")
  f.Rolled:SetPoint("LEFT", f.Size, "RIGHT", 4, 0)
  f.Rolled:SetText(L.ROLLED)
  buildGround(f)
  buildWell(f)
  f.Sum = footerText("GameFontHighlight", "TOP", 0, TUNABLE.sumTop)
  f.Sum:SetWidth(WIDTH - 2 * TUNABLE.margin)
  f.Traits = {}
  for i = 1, #TRAITS do f.Traits[i] = traitRow(f, i) end
  f.Glimmer = footerText("GameFontNormal", "TOPLEFT", TUNABLE.margin, TUNABLE.glimmerTop)
  f.PerHour = Kit.CoinBox(f)
  f.PerHour:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -TUNABLE.margin, TUNABLE.footer - TUNABLE.glimmerTop)
  f.Origin = footerText("GameFontHighlightSmall", "TOPLEFT", TUNABLE.margin, TUNABLE.originTop)
  local last
  local function button(label, width, onClick)
    local b = Kit.Button(f, label, onClick)
    b:SetWidth(width)
    if last then
      b:SetPoint("LEFT", last, "RIGHT", TUNABLE.buttonGap, 0)
    else
      b:SetPoint("TOPLEFT", f, "BOTTOMLEFT", TUNABLE.margin, TUNABLE.footer - TUNABLE.buttonTop)
    end
    last = b
    return b
  end
  f.Move = button("", TUNABLE.buttonWidth.move, function(b) b.act(b) end)
  f.Pair = button(L.PAIR, TUNABLE.buttonWidth.pair, function() end)
  f.Pair:SetReason(L.NO_PAIR)
  button(L.RELEASE, TUNABLE.buttonWidth.release, function()
    ask(RELEASE, shown.name or Env.itemName(shown.item), ns.K.K60.undoHours, shown.id)
  end)
  f.Rename = button(L.NAME, TUNABLE.buttonWidth.name, function()
    ask(RENAME, Env.itemName(shown.item), nil, shown.id)
  end)
  local since = 0
  f:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed
    if since < TUNABLE.refreshEvery then return end
    since = 0
    draw()
  end)
  f:HookScript("OnHide", withdraw)
  f:RegisterEvent("PLAYER_REGEN_DISABLED")
  f:SetScript("OnEvent", withdraw)
  return f
end

-- Beside the tank, and with it when it moves, or in the middle of the screen while there is no tank to stand beside.
local function dock()
  local tank = ns.TankWindow.frame
  frame:ClearAllPoints()
  if tank and tank:IsShown() and not ns.TankWindow:IsWatching() then
    frame:SetPoint("TOPLEFT", tank, "TOPRIGHT", TUNABLE.gap, 0)
  else
    frame:SetPoint("CENTER")
  end
end

local function drawTraits(row)
  local seen = known(row)
  for i, line in ipairs(frame.Traits) do
    local value = seen[TRAITS[i]]
    line.name:SetFontObject(value and "GameFontNormalSmall" or "GameFontDisableSmall")
    line.value:SetFontObject(value and "GameFontHighlightSmall" or "GameFontDisableSmall")
    line.value:SetText(value or L.HIDDEN)
  end
end

-- Whether the parts of a fish add up to its quality (docs/design/gdd.md:193, K14; :271, a Bloated one is at least Uncommon). They
-- do not when its saved traits cannot be read: then its quality is the saved one (ns.Resident.facts), and nobody knows its sum.
local UNCOMMON = 2
local function addsUp(row)
  local q = row.bloated and UNCOMMON or 1
  for tier, from in ipairs(ns.K.K14.tierFrom) do
    if row.score >= from then q = math.max(q, tier) end
  end
  return q == row.q
end

local function sumOf(row)
  if not addsUp(row) then return L.LOST:format(Kit.QualityWord(row.q)) end
  return ns.Resident.sum(row.q, row.score, row.parts)
end

-- The day of a server time in the player's own way of writing it, or nil: 0 is a time that nobody knew.
local function dayOf(ts)
  local t = ts > 0 and Env.call("date", "*t", ts)
  return t and Env.call("FormatShortDate", t.day, t.month, t.year % 100) or nil
end

local function zoneOf(map)
  local info = map > 0 and Env.call("C_Map.GetMapInfo", map)
  return info and info.name or nil
end

-- A live catch has a number from 1 up. 0 is a fish seeded from the old captures, or one whose origin was damaged, and then
-- nothing else of it is known either (docs/design/living-barrel.md section 7).
local function originOf(origin)
  if origin.n == 0 and (origin.map > 0 or origin.ts > 0) then return L.SEEDED end
  local zone, day = zoneOf(origin.map), dayOf(origin.ts)
  if zone and day then return L.CAUGHT:format(zone, day) end
  return zone and L.CAUGHT_IN:format(zone) or day and L.CAUGHT_ON:format(day) or L.CAUGHT_SOMEWHERE
end

function draw()
  local view = ns.Living.View()
  local row = rowOf(view, shown.id)
  if not row then return frame:Hide() end -- released
  shown = row
  local species, icon, resting = Env.itemName(row.item), Env.itemIcon(row.item), row.at == "reserve"
  frame:SetPortraitToAsset(Kit.HasFile(icon) and icon or FISH_ICON)
  frame.Name:SetText(row.name or species)
  frame.Name:SetTextColor(Kit.QualityColor(row.q))
  frame.Size:SetText(L.DOT:format(ns.Resident.GRADES[row.grade], Kit.Weight(row.w, true)))
  frame.Icon:Set(row.item, row.q)
  frame.Species:SetText(row.name and species or "")
  frame.Mood:Set(row.mood, row.moodLeft)
  frame.Sum:SetText(sumOf(row))
  drawTraits(row)
  frame.Glimmer:SetText(resting and L.RESTING or L.PER_HOUR)
  frame.PerHour:SetShown(not resting)
  frame.PerHour:SetAmount(row.perHour)
  frame.Origin:SetText(originOf(row.origin))
  local label, reason, onClick = moveOf(view, row)
  frame.Move:SetText(label)
  frame.Move:SetReason(reason)
  frame.Move.act = onClick
  local from = ns.K.K57.namingAt
  frame.Rename:SetReason(view.keeper.level < from and L.NAMING_AT:format(from) or nil)
end

function Card.Open(wanted)
  local row = rowOf(ns.Living.View(), wanted)
  if not row then return end
  if shown and shown.id ~= wanted then withdraw() end
  frame, shown = frame or build(Env.itemIcon(row.item)), row
  draw()
  if frame:IsShown() then return end
  dock()
  frame:Show()
end

function Card:OnAddonLoaded()
  ns.bus:On("LIVING_CHANGED", function()
    if Card.Shown() then draw() end
  end)
end

function Card.Close()
  if frame then frame:Hide() end
end

-- Escape hides the frame itself, so the frame is what knows.
function Card.Shown() return frame and frame:IsShown() and shown.id or nil end
