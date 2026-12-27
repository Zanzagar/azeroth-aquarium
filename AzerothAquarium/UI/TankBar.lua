-- The numbers and the buttons round the water: the subheader above it, with the water's name, the Keeper's XP and the rested
-- hours, and the button bar below it. So the next goal is always in view.
-- Implements docs/design/brief.md#decided-level-progression-2026-12-01, by docs/design/ui-style.md section 4, items 6 and 7, and
-- the Buy button of docs/design/gdd.md:702. Every number is ns.Living.View()'s, and every button goes through ns.Living
-- (docs/design/living-barrel.md sections 3 and 4). Tide's Favor never shows here. In citations UI/ is Blizzard's Forever
-- source, as in ui-style.md's path keys.
-- Evidence: stub-verified only (tests/test_tankbar.lua). How it looks is for ui-style.md section 9's probes.
--
-- ns.TankBar.Attach(TankWindow) builds it. Its parts, for tests: name, frameName, keeper, rested, ground; well, coins, buy,
-- feed and sweep; and trip and codex, once those panels are built.
local _, ns = ...
local Env, Kit = ns.Env, ns.Kit

local TankBar = {}
ns.TankBar = TankBar

local CLICK = 852 -- SOUNDKIT.IG_MAINMENU_OPTION (SoundKitConstants.lua:44), as Kit.Button plays it
local COINS = 120 -- SOUNDKIT.LOOT_WINDOW_COIN_SOUND (:3): Glimmer claimed or spent, once (docs/design/ui-style.md section 5)
local GLIMMER = 132877 -- docs/design/owner-forks.md#decided-glimmer-icon-2026-12-07, as the coin box has it
local CASK = 2 -- the Banded Cask's place among the frames (K26), which brings the first nursery slot (K23)

local L = {
  KEEPER = "Keeper %d · %s / %s",
  LAST = "Keeper %d · %s XP",
  KEEPER_TITLE = "Keeper %d",
  NEXT = "Level %d brings %s",
  TOTAL = "%s XP in all",
  RESTED = "Rested %.1f h",
  RESTED_TITLE = "Rested",
  RESTED_USE = "Used only while you fish. Production x%s",
  FISH = "Fish",
  OF = "%d/%d",
  FISH_TITLE = "Fish %d/%d",
  RESERVE = "Reserve %d/%d",
  SEE_ALL = "Click to see every fish",
  TRIP = "Trip", TRIP_TITLE = "Trip Summary", TRIP_USE = "What this fishing trip has brought so far",
  CODEX = "Codex", CODEX_USE = "Every kind of fish you have found",
  BUY = "%s  %s |T%d:14:14|t",
  COST = "%s Glimmer",
  PLACES = "Places for fish: from %d to %d",
  NURSERY = "Nursery slot %d: spawning arrives with R5", -- docs/design/gdd.md:202
  NEED = "You need %s Glimmer",
  OPENS = "Opens at Keeper %d",
  ASK_BUY = "Buy the %s for %s Glimmer?", YES = "Buy", NO = "Cancel",
  FEED = "Feed all", HUNGRY = "%d fish are hungry", HUNGRY_ONE = "1 fish is hungry", FREE = "Food is free",
  FED = "The tank is fed", NOBODY = "There is no fish in the tank",
  SWEEP = "Sweep", FLOOR = "%s Glimmer on the floor", FALLING = "%s Glimmer on the floor, %s still falling",
  FULL = "The floor is full: sweep to go on",
  EMPTY = "The floor is empty", WAIT = "The motes are still falling",
  UNKNOWN = "The tank does not answer yet",
  BOUGHT = "Just bought: one moment",
}

-- TUNABLE: numbers and small rules that no document gives. Provisional defaults.
local TUNABLE = {
  provisional = true,
  narrow = 440, -- below this window width the rested bar and the frame's name hide: both names and a bar would meet
  barWidth = 150, -- "Keeper 10 · 12,340 XP" fits
  track = 19, -- how high Blizzard's bar looks inside its 29: 15 of colour and its rim. The rest is empty and feels no mouse
  gap = 4, groupGap = 8, -- between two controls of the bar, and between its left and its right group
  -- The controls' widths, by an estimate of their longest texts ("Grand Basin  11,200" and the icon for Buy), a button with
  -- 12 to spare at both ends, as wide as the ends of its art.
  full = { well = 130, coins = 90, trip = 52, codex = 62, buy = 164, feed = 74, sweep = 62 },
  -- 24 is the least for a picture (docs/design/ui-style.md section 6); the well keeps "10/12".
  small = { well = 48, trip = 24, codex = 24, buy = 24, feed = 24, sweep = 24 },
  -- What shrinks first when the bar is too short for all. Buy last, under 452: its price goes with its words.
  steps = { { "trip", "codex" }, { "well" }, { "feed", "sweep" }, { "buy" } },
  -- A small button's picture: INV_Misc_Note_01, INV_Misc_Book_09 (the journal's portrait: ui-style.md section 3), INV_Cask_01,
  -- INV_Misc_Food_11 (a loaf) and the Glimmer shard, by the client's file manifest (ui-style.md Sources [S3]).
  pictures = { trip = 134327, codex = 133741, buy = 132620, feed = 133964, sweep = GLIMMER },
  countUp = 0.5, -- seconds the coin box takes to count up: long enough to see, over before the next click
  buyRest = 1, -- seconds after a purchase in which a click buys nothing: a double click is one purchase
  refreshEvery = 1, -- seconds between two looks at the view when nothing says that it has changed
}
TankBar.TUNABLE = TUNABLE

-- Where things stand in the subheader, counted from the window's own sides. The lantern takes the left up to 94.
local LEFT, RIGHT = 100, 10
local NAME_ROW = 32 -- the middle of the water's name; the paused line has the row below it (TankWindow:PlacePausedLine)
-- The middle of each bar, below where the title ends: that is lower in the classic box, and so are the buttons in its corner. Half
-- ones, for an odd height.
local WIDE_ROWS, NARROW_ROW = { keeper = 16.5, rested = 39.5 }, 41.5

local window
local view -- the last one, which the numbers and the tooltips show
local stale = true -- whether something has changed since they were drawn

-- Tooltips -------------------------------------------------------------------------------------------------------------

local function title(tooltip, text) Env.call("GameTooltip_SetTitle", tooltip, text) end
local function gold(tooltip, text) Env.call("GameTooltip_AddNormalLine", tooltip, text) end
local function white(tooltip, text) Env.call("GameTooltip_AddHighlightLine", tooltip, text) end
local function red(tooltip, text) Env.call("GameTooltip_AddErrorLine", tooltip, text) end
local function green(tooltip, text) Env.call("GameTooltip_AddInstructionLine", tooltip, text) end

-- Another window's Toggle, or nil while it is not built.
local function toggleOf(panel) return ns[panel] and ns[panel].Toggle end

local TIPS = {}

function TIPS.keeper(tooltip)
  local keeper = view.keeper
  title(tooltip, L.KEEPER_TITLE:format(keeper.level))
  if keeper.next then gold(tooltip, L.NEXT:format(keeper.next.level, ns.KeeperPath.line(keeper.next.level))) end
  white(tooltip, L.TOTAL:format(Kit.Number(keeper.total)))
end

function TIPS.rested(tooltip)
  title(tooltip, L.RESTED_TITLE)
  gold(tooltip, L.RESTED_USE:format(ns.K.K32.production))
end

function TIPS.well(tooltip)
  title(tooltip, L.FISH_TITLE:format(#view.display, view.chamber.capacity))
  gold(tooltip, L.RESERVE:format(#view.reserve.rows, view.reserve.slots))
  if toggleOf("Roster") then green(tooltip, L.SEE_ALL) end
end

function TIPS.trip(tooltip)
  title(tooltip, L.TRIP_TITLE)
  gold(tooltip, L.TRIP_USE)
end

function TIPS.codex(tooltip)
  title(tooltip, L.CODEX)
  gold(tooltip, L.CODEX_USE)
end

function TIPS.buy(tooltip)
  local offer = view.nextFrame
  if not offer then return false end
  title(tooltip, offer.name)
  local price = offer.can and white or red -- a small button has no other place for it
  price(tooltip, L.COST:format(Kit.Number(offer.cost)))
  gold(tooltip, L.PLACES:format(view.chamber.capacity, offer.capacity))
  if offer.level == CASK then gold(tooltip, L.NURSERY:format(ns.K.K23.withBandedCask)) end
end

function TIPS.feed(tooltip)
  title(tooltip, L.FEED)
  if view.hungry > 0 then gold(tooltip, view.hungry == 1 and L.HUNGRY_ONE or L.HUNGRY:format(view.hungry)) end
  gold(tooltip, L.FREE)
end

function TIPS.sweep(tooltip)
  local floor = view.floor
  local falling = floor.glimmer - floor.landed
  title(tooltip, L.SWEEP)
  if falling > 0 then
    gold(tooltip, L.FALLING:format(Kit.Number(floor.landed), Kit.Number(falling)))
  elseif floor.landed > 0 then
    gold(tooltip, L.FLOOR:format(Kit.Number(floor.landed)))
  end
  if floor.full then white(tooltip, L.FULL) end
end

-- Until the first view there is nothing to say.
for name, fill in pairs(TIPS) do
  TIPS[name] = function(tooltip) return view ~= nil and fill(tooltip) end
end

-- The parts ------------------------------------------------------------------------------------------------------------

local guard = ns.Probe and ns.Probe.Guard or function(_, fn) return fn end
local function presence() ns.Away.Presence("click") end

local function makeBar(name, color)
  local bar = Kit.Bar(window.subheader, color)
  if bar:GetObjectType() == "StatusBar" then bar:SetHeight(TUNABLE.track) end -- Blizzard's plain bar, drawn to its edges
  local clear = (bar:GetHeight() - TUNABLE.track) / 2
  bar:SetHitRectInsets(0, 0, clear, clear)
  Kit.Tooltip(bar, TIPS[name])
  bar:HookScript("OnMouseDown", presence) -- its tooltip takes the mouse from the window, where a click is presence
  TankBar[name] = bar
end

local function makeSubheader()
  local band = window.subheader
  if Kit.HasAtlas("ui-stables-subheader-bg") then -- the band of Forever's stable. Without it the window's own ground shows
    TankBar.ground = band:CreateTexture(nil, "BACKGROUND")
    TankBar.ground:SetAllPoints(band)
    Kit.Atlas(TankBar.ground, "ui-stables-subheader-bg")
  end
  TankBar.name = band:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  TankBar.name:SetPoint("LEFT", window.frame, "TOPLEFT", LEFT, -NAME_ROW)
  TankBar.frameName = band:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  TankBar.frameName:SetPoint("LEFT", TankBar.name, "RIGHT", 6, 0)
  TankBar.frameName:SetPoint("RIGHT", window.frame, "TOPRIGHT", -RIGHT - TUNABLE.barWidth - TUNABLE.groupGap, -NAME_ROW)
  TankBar.frameName:SetJustifyH("LEFT")
  TankBar.frameName:SetWordWrap(false)
  makeBar("keeper", "Green")
  makeBar("rested", "Blue")
end

-- Blizzard's count well, CollectionsCountTemplate, which only loads with its collections (UI/Blizzard_Collections/Shared/
-- Blizzard_CollectionTemplates.xml:38-60), rebuilt from the inset it stands on. Without that the two texts stand alone.
local function makeWell()
  local well = Kit.Make("Button", nil, window.buttonBar, "InsetFrameTemplate3") or CreateFrame("Button", nil, window.buttonBar)
  well:SetSize(130, 20)
  well.Label = well:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  well.Label:SetPoint("LEFT", 10, 0)
  well.Label:SetText(L.FISH)
  well.Count = well:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  well.Count:SetPoint("RIGHT", -10, 0)
  well:SetScript("OnClick", guard("Tank:well", function()
    presence()
    local toggle = toggleOf("Roster")
    if not toggle then return end
    Kit.Sound(CLICK)
    toggle()
  end))
  Kit.Tooltip(well, TIPS.well)
  TankBar.well = well
end

-- The coin box counts up when Glimmer comes in (docs/design/ui-style.md section 5). What was spent is gone at once.
local function makeCoins()
  local coins = Kit.CoinBox(window.buttonBar)
  coins.Count:SetPoint("LEFT", 5, 0) -- an amount too long for the box ends in dots, inside it
  coins.Count:SetWordWrap(false)
  local shown, from, to, spent
  local function say(n)
    shown = n
    coins:SetAmount(n)
  end
  function coins:Set(n)
    if n == to then return end
    local gone = not to or n < to
    from, to, spent = shown, n, 0
    if gone then say(n) end
  end
  function coins:Update(elapsed)
    if shown == to then return end
    spent = spent + elapsed
    say(math.floor(from + (to - from) * math.min(1, spent / TUNABLE.countUp)))
  end
  TankBar.coins = coins
end

local function makeButton(name, text, onClick)
  local button = Kit.Button(window.buttonBar, text, guard("Tank:" .. name, onClick))
  Kit.Tooltip(button, TIPS[name])
  button.Picture = button:CreateTexture(nil, "ARTWORK")
  button.Picture:SetSize(16, 16)
  button.Picture:SetPoint("CENTER")
  button.Picture:SetTexture(TUNABLE.pictures[name])
  button.Picture:Hide()
  button.words = text
  TankBar[name] = button
end

-- What the Buy button offers: the frame on sale, once its picture or its words stand on the button. From the first change to the
-- last it offers nothing, so one that was not drawn to its end neither sells nor asks (arrangeButtons).
local onSale

local function isOnSale(level) return view ~= nil and view.nextFrame ~= nil and view.nextFrame.level == level end

-- Buys the frame of this level and no other: what is on sale may have changed since the player read its price.
local refresh
local bought -- when the last frame was
local function buy(level)
  if stale and not pcall(refresh) then return Kit.Refuse("later") end
  if not isOnSale(level) or not ns.Living.Buy() then return end
  bought = Env.now()
  Kit.Sound(COINS)
end

-- With the price in sight on the button one click buys. A picture has the price in its tooltip alone, so it asks first, in one of
-- Blizzard's own dialogs (ui-style.md row 3), as the card does before a release. Enter answers nothing there: Blizzard's popup
-- presses its first button only for one with enterClicksFirstButton (UI/Blizzard_StaticPopup/StaticPopup.lua:833).
-- The question goes with the button that asked it, with the frame that it is about, and when a fight begins.
local ASK = "AZEROTHAQUARIUM_BUY"
local asked -- the level of the frame that the open question is about, or nil
StaticPopupDialogs.AZEROTHAQUARIUM_BUY = {
  text = L.ASK_BUY, button1 = L.YES, button2 = L.NO,
  timeout = 0, whileDead = true, hideOnEscape = true,
  OnAccept = function(_, level) buy(level) end,
  OnHide = function() asked = nil end,
}
local function withdraw() StaticPopup_Hide(ASK) end

-- How many seconds longer a click would be the second half of a double one, or 0. On a picture each click asks anyway.
local function rests()
  if not bought or TankBar.buy.Picture:IsShown() then return 0 end
  return math.max(0, bought + TUNABLE.buyRest - Env.now())
end

local function onBuy()
  local offer = onSale
  if not offer then return Kit.Refuse("later") end
  if TankBar.buy.Picture:IsShown() then
    if not asked and Kit.Ask(ASK, offer.name, Kit.Number(offer.cost), offer.level) then asked = offer.level end
  elseif rests() == 0 then
    buy(offer.level)
  end
end

local function makeButtons()
  for name, panel in pairs({ trip = "TripSummary", codex = "CodexWindow" }) do
    if toggleOf(panel) then makeButton(name, L[name:upper()], function() toggleOf(panel)() end) end
  end
  makeButton("buy", "", onBuy)
  makeButton("feed", L.FEED, function() ns.Living.FeedAll() end)
  makeButton("sweep", L.SWEEP, function() if ns.Living.Sweep() then Kit.Sound(COINS) end end)
end

-- reason: why the button cannot be pressed, or nil.
local function allow(button, reason)
  button:SetReason(reason)
  button.Picture:SetDesaturated(reason ~= nil)
end

-- Why Buy cannot be pressed, with the reason under the mouse. It is grey for as long as a click would buy nothing, no more and no
-- less: neither the next look at the view nor the seconds without a frame count, but the clock and what stands on the button.
local isResting = false -- whether Buy was drawn while it rests
local function allowBuy(offer)
  local rest = rests() > 0
  allow(TankBar.buy, not offer.can and (offer.why == "keeper" and L.OPENS:format(offer.keeper)
    or L.NEED:format(Kit.Number(offer.cost))) or rest and L.BOUGHT or nil)
  isResting = rest
end

local wordsFor -- the level of the frame that the Buy button's words are about
local function drawBuy(offer)
  TankBar.buy:SetShown(offer ~= nil)
  if not offer then return end
  local price, color = Kit.Number(offer.cost), Env.resolve("RED_FONT_COLOR")
  if not offer.can and color then price = color:WrapTextInColorCode(price) end
  TankBar.buy.words, wordsFor = L.BUY:format(offer.name, price, GLIMMER), offer.level
  allowBuy(offer)
end

local function draw()
  local keeper, rested = view.keeper, view.rested
  TankBar.name:SetText(view.chamber.name)
  TankBar.frameName:SetText(view.chamber.frame)
  if keeper.capped then
    TankBar.keeper:Set(1, L.LAST:format(keeper.level, Kit.Number(keeper.xp)))
  else
    TankBar.keeper:Set(keeper.xp / keeper.need, L.KEEPER:format(keeper.level, Kit.Number(keeper.xp), Kit.Number(keeper.need)))
  end
  -- A tenth that has begun counts, so that 0.0 is said only when none is left.
  TankBar.rested:Set(rested.centiHours / rested.max, L.RESTED:format(math.ceil(rested.centiHours / 10) / 10))
  TankBar.well.Count:SetText(L.OF:format(#view.display, view.chamber.capacity))
  TankBar.coins:Set(view.glimmer)
  drawBuy(view.nextFrame)
  allow(TankBar.feed, view.hungry == 0 and (#view.display == 0 and L.NOBODY or L.FED) or nil)
  allow(TankBar.sweep, view.floor.landed == 0 and (view.floor.glimmer > 0 and L.WAIT or L.EMPTY) or nil)
  -- A tooltip under the mouse says it anew. A button's does so with its reason.
  for _, name in ipairs({ "keeper", "rested", "well" }) do Kit.Tooltip(TankBar[name], TIPS[name]) end
end

-- Places -----------------------------------------------------------------------------------------------------------------

local function arrangeSubheader()
  local width, top = window.frame:GetWidth(), window.parts.titleEnds
  local wide = width >= TUNABLE.narrow
  TankBar.frameName:SetShown(wide)
  TankBar.rested:SetShown(wide)
  TankBar.rested:SetWidth(TUNABLE.barWidth)
  TankBar.rested:SetPoint("RIGHT", window.frame, "TOPRIGHT", -RIGHT, -top - WIDE_ROWS.rested)
  TankBar.keeper:SetWidth(wide and TUNABLE.barWidth or width - LEFT - RIGHT)
  TankBar.keeper:SetPoint("RIGHT", window.frame, "TOPRIGHT", -RIGHT, -top - (wide and WIDE_ROWS.keeper or NARROW_ROW))
  window:PlacePausedLine(wide and RIGHT + TUNABLE.barWidth + TUNABLE.groupGap or RIGHT)
end

-- The controls of the button bar from its two ends inwards.
local FROM_LEFT, FROM_RIGHT = { "well", "coins" }, { "sweep", "feed", "buy", "codex", "trip" }

local function isThere(name) return TankBar[name] ~= nil and (name ~= "buy" or view ~= nil and view.nextFrame ~= nil) end
local function widthOf(name, small) return (small[name] and TUNABLE.small or TUNABLE.full)[name] end

-- How wide the bar must be for all of its controls, those in small drawn small.
local function needed(small)
  local width = TUNABLE.groupGap - 2 * TUNABLE.gap
  for _, group in ipairs({ FROM_LEFT, FROM_RIGHT }) do
    for _, name in ipairs(group) do
      if isThere(name) then width = width + widthOf(name, small) + TUNABLE.gap end
    end
  end
  return width
end

-- A button as a picture, or with its words.
local function wear(button, isSmall)
  button:SetHeight(isSmall and 24 or 22)
  button.Picture:SetShown(isSmall)
  button:SetText(isSmall and "" or button.words)
end

local function place(group, point, direction, small)
  local x = 0
  for _, name in ipairs(group) do
    if isThere(name) then
      local control, width = TankBar[name], widthOf(name, small)
      control:SetWidth(width)
      -- A picture is 2 higher than the bar (docs/design/ui-style.md section 6). It hangs below it, clear of the water.
      control:SetPoint(point, window.buttonBar, point, direction * x, TUNABLE.pictures[name] and small[name] and -1 or 0)
      if TUNABLE.pictures[name] then wear(control, small[name] == true) end
      x = x + width + TUNABLE.gap
    end
  end
end

-- What does not fit is drawn small, one step after the other.
local function arrangeButtons()
  local small, room = {}, window:BarWidth()
  for _, step in ipairs(TUNABLE.steps) do
    if needed(small) <= room then break end
    for _, name in ipairs(step) do small[name] = true end
  end
  onSale = nil
  if asked and not small.buy then withdraw() end -- the price comes in sight
  place(FROM_LEFT, "LEFT", 1, small)
  place(FROM_RIGHT, "RIGHT", -1, small)
  TankBar.well.Label:SetShown(not small.well)
  if isOnSale(wordsFor) then onSale = view.nextFrame end -- they may be older than the view
end

function refresh()
  view = ns.Living.View()
  onSale = nil
  if asked and not isOnSale(asked) then withdraw() end
  draw()
  arrangeButtons() -- the frame on sale, and so the button's words, may be another
  stale = false
end

-- Called once by UI/TankWindow.lua, when the window's own parts are there. A failure in a frame is the window's to tell: once,
-- however often it comes (TankWindow.OnFrame). So the last numbers stay, and the view is asked again a second later. Until it
-- answers, Buy sells nothing.
function TankBar.Attach(tankWindow)
  window = tankWindow
  makeSubheader()
  makeWell()
  makeCoins()
  makeButtons()
  TankBar.buy:Hide() -- until the first view says what is on sale, and what there is to do
  allow(TankBar.feed, L.UNKNOWN)
  allow(TankBar.sweep, L.UNKNOWN)
  window.buttonBar:HookScript("OnHide", withdraw)
  window.buttonBar:RegisterEvent("PLAYER_REGEN_DISABLED")
  window.buttonBar:SetScript("OnEvent", withdraw)
  local width
  local due = 0 -- seconds until the next look at the view
  ns.bus:On("LIVING_CHANGED", function() stale, due = true, 0 end)
  window.OnFrame(function(elapsed)
    if not window.buttonBar:IsShown() then return end -- the Watch view and compact mode hide it, and the subheader with it
    if window.frame:GetWidth() ~= width then
      width = window.frame:GetWidth()
      arrangeSubheader()
      arrangeButtons()
    end
    TankBar.keeper:Update(elapsed)
    TankBar.rested:Update(elapsed)
    TankBar.coins:Update(elapsed)
    due = due - elapsed
    if due <= 0 then
      due = TUNABLE.refreshEvery
      refresh()
    end
    if view and view.nextFrame and (rests() > 0) ~= isResting then allowBuy(view.nextFrame) end
  end)
end
