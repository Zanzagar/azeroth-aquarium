-- UI/TankBar: the numbers and the buttons round the water (docs/design/brief.md#decided-level-progression-2026-12-01, by
-- docs/design/ui-style.md section 4, items 6 and 7), driven through the tank window on the stub client, with views made by
-- hand (docs/design/living-barrel.md section 3). Stub-verified only: how it looks is for ui-style.md section 9's probes.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local CLICK, COINS = 852, 120 -- ui-style.md section 5: a button, and a currency claim

-- What ns.Living.View() says, as living-barrel.md section 3 has it: a Rain Barrel of four fish, whose Keeper is at
-- keepers-path.md's worked example. changes replaces whole fields.
local function view(changes)
  local rows, reserve = {}, {}
  for id = 1, 4 do rows[id] = { id = id, item = 990000 + id, mood = "content" } end
  for id = 5, 7 do reserve[#reserve + 1] = { id = id, item = 990000 + id } end
  local v = {
    chamber = { id = "brook", name = "Brookwater", frame = "Rain Barrel", level = 1, capacity = 4 }, display = rows,
    reserve = { slots = 10, rows = reserve }, released = {}, glimmer = 120,
    floor = { glimmer = 87, landed = 87, cap = 480, full = false },
    keeper = { level = 2, xp = 18, need = 92, total = 83, capped = false,
      next = { level = 3, reward = "companion slot 1 and the turtle steward (arrives with R2)", rung = 2 } },
    rested = { centiHours = 400, max = 800, active = false }, fishing = false, hungry = 0,
    nextFrame = { level = 2, name = "Banded Cask", cost = 300, keeper = 1, capacity = 6, can = false, why = "glimmer" },
    live = 12, fast = false,
  }
  for key, value in pairs(changes or {}) do v[key] = value end
  return v
end

-- A logged-in client whose tank window is open. ns.Living answers with c.view, and its actions are noted in c.done. opts:
--   panels   which of the three panels there are: all of them unless given
--   lacks    names of templates and atlases that the client does not have
--   account  the account save (Sounds on unless given)
--   real     ns.Living as it is, on that save
-- c.sounds, c.presence and c.opened list the sounds played, the presence told to ns.Away and the panels asked for; c.fonts has
-- each font string's font object, and c.asked says how often the view was asked for.
local PANELS = { "Roster", "TripSummary", "CodexWindow" }
local function client(opts)
  opts = opts or {}
  local env, ctl = W.new()
  local lacks = {}
  for _, name in ipairs(opts.lacks or {}) do lacks[name] = true end
  local c = { env = env, ctl = ctl, sounds = {}, presence = {}, opened = {}, done = {}, fonts = {}, made = {}, asked = 0,
    view = view() }
  ctl.api("PlaySound", function(kit) c.sounds[#c.sounds + 1] = kit end)
  ctl.api("InCombatLockdown", function() return false end) -- the Watch view opens only when both say so
  ctl.api("IsInInstance", function() return false, "none" end)
  local function probe(path) ctl.api(path, function(name) if not lacks[name] then return {} end end) end
  probe("C_XMLUtil.GetTemplateInfo")
  probe("C_Texture.GetAtlasInfo")
  env.RED_FONT_COLOR = env.CreateColor(1, 32 / 255, 32 / 255)
  local create = env.CreateFrame
  env.CreateFrame = function(ftype, name, parent, template)
    local frame = create(ftype, name, parent, template)
    c.made[#c.made + 1] = { ftype = ftype, parent = parent, template = template, frame = frame }
    local makeString = frame.CreateFontString
    rawset(frame, "CreateFontString", function(self, sname, layer, font)
      local s = makeString(self, sname, layer, font)
      c.fonts[s] = font
      return s
    end)
    return frame
  end
  local account = opts.account or { schema = 4, settings = { afk = "pause", sound = true } }
  local ns = W.loadAddon(env, nil, { AzerothAquariumDB = account })
  ns.MoteView = nil -- it asks for the view on its own account
  for _, name in ipairs(PANELS) do ns[name].Toggle = nil end -- one that is not built has none
  for _, name in ipairs(opts.panels or PANELS) do
    ns[name].Toggle = function() c.opened[#c.opened + 1] = name end
  end
  ctl.fire("ADDON_LOADED", "AzerothAquarium")
  ctl.fire("PLAYER_LOGIN")
  if not opts.real then
    ns.Living.View = function()
      c.asked = c.asked + 1
      return c.view
    end
  end
  for _, name in ipairs(opts.real and {} or { "Buy", "FeedAll", "Sweep" }) do
    ns.Living[name] = function()
      c.done[#c.done + 1] = name
      if not c.refuses then return true, 1 end
      return nil, "none"
    end
  end
  ns.Away.Presence = function(kind) c.presence[#c.presence + 1] = kind end
  c.ns, c.win, c.frame, c.bar = ns, ns.TankWindow, ns.TankWindow.frame, ns.TankBar
  c.win.layer:SetSize(400, 300) -- the stub computes no layout
  c.win.lantern:SetSize(32, 32) -- nor does its template bring its size (IconButtonTemplate.xml:44)
  if rawget(c.frame, "CloseButton") then -- nor its red X a place (UI/Blizzard_SharedXML/Camelot/SharedUIPanelTemplates.lua:1-5)
    c.frame.CloseButton:SetSize(28, 28)
    c.frame.CloseButton:SetPoint("TOPRIGHT", 0, 3)
  end
  c.win:Show()
  c.sounds = {}
  return c
end

-- One frame of the window, sec long.
local function frame(c, sec) c.frame:GetScript("OnUpdate")(c.frame, sec or 1 / 30) end

-- The game goes on: the view is now this one, and the next frames have shown it, eased bars and all.
local function shows(c, changes)
  c.view = view(changes)
  c.ns.bus:Emit("LIVING_CHANGED")
  for _ = 1, 4 do frame(c, 0.2) end
  T.eq(c.ctl.errors[1], nil)
end

-- The atlas a texture was last given.
local function atlasOf(texture)
  local atlas
  for _, call in ipairs(texture.__calls) do if call[1] == "SetAtlas" then atlas = call[2] end end
  return atlas
end

-- What our tooltip says while the mouse is over a control: "title: ...", "normal: ...", one for each line, or nothing when it
-- does not show. The mouse stays there until leave.
local LINES = { GameTooltip_SetTitle = "title: ", GameTooltip_AddNormalLine = "normal: ", GameTooltip_AddErrorLine = "error: ",
  GameTooltip_AddHighlightLine = "highlight: ", GameTooltip_AddInstructionLine = "instruction: " }
local function says(c)
  local tip, lines
  for _, m in ipairs(c.made) do if m.template == "GameTooltipTemplate" then tip = m.frame end end
  if not tip:IsShown() then return {} end
  for _, call in ipairs(tip.__calls) do
    if call[1] == "SetOwner" or call[1] == "GameTooltip_SetTitle" then lines = {} end -- it clears the rest
    if LINES[call[1]] then lines[#lines + 1] = LINES[call[1]] .. call[2] end
  end
  return lines
end
local function enter(control) control:GetScript("OnEnter")(control) end
local function leave(control) control:GetScript("OnLeave")(control) end
local function tip(c, control)
  enter(control)
  local lines = says(c)
  leave(control)
  return lines
end

-- A login takes 25 ms, so most tests share this one, or one of the others: a client without ButtonFrameTemplate, and an addon
-- without the list and the trip panel. Each says first what the view holds.
local shared = client()
local classic, unfinished = client({ lacks = { "ButtonFrameTemplate" } }), client({ panels = { "CodexWindow" } })
local bare = client({ lacks = { "ButtonFrameTemplate", "UIPanelCloseButtonNoScripts" } }) -- the classic box without a red X

T.describe("The subheader (ui-style.md section 4, item 6)", function()
  T.it("names the water and its frame, on Blizzard's stable band", function()
    local c = shared
    shows(c)
    T.deepEq({ c.bar.name:GetText(), c.bar.frameName:GetText() }, { "Brookwater", "Rain Barrel" })
    T.deepEq({ c.fonts[c.bar.name], c.fonts[c.bar.frameName] }, { "GameFontNormalLarge", "GameFontHighlight" })
    for _, part in ipairs({ "name", "frameName", "keeper", "rested" }) do
      T.eq(c.bar[part]:GetParent(), c.win.subheader, part .. " hides with it, under the Watch view")
    end
    T.eq(#c.ctl.errors, 0)
  end)

  -- keepers-path.md's worked example: Keeper 2 with 18 of the 92 XP that Keeper 3 takes.
  T.it("shows the Keeper's XP in green, eased over 0.3 s and in silence", function()
    local c = shared
    shows(c, { keeper = { level = 2, xp = 0, need = 92, total = 65, capped = false } })
    c.sounds = {}
    c.view = view()
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c, 0.01)
    T.eq(c.bar.keeper.Text:GetText(), "Keeper 2 · 18 / 92")
    T.eq(c.bar.keeper.fillPercent, 0)
    frame(c, 0.15)
    T.near(c.bar.keeper.fillPercent, 9 / 92, 1e-9, "half way")
    frame(c, 0.15)
    T.near(c.bar.keeper.fillPercent, 18 / 92)
    T.deepEq(c.sounds, {})
  end)

  T.it("shows a full bar and the XP gone by at the last level", function()
    local c = shared
    shows(c, { keeper = { level = 10, xp = 340, need = 524, total = 2915, capped = true } })
    T.eq(c.bar.keeper.Text:GetText(), "Keeper 10 · 340 XP")
    T.eq(c.bar.keeper.fillPercent, 1)
    shows(c, { keeper = { level = 10, xp = 12340, need = 524, total = 14915, capped = true } })
    T.eq(c.bar.keeper.Text:GetText(), "Keeper 10 · 12,340 XP")
  end)

  T.it("shows the rested hours in blue, of the 8 there can be", function()
    local c = shared
    shows(c)
    T.eq(c.bar.rested.Text:GetText(), "Rested 4.0 h")
    T.eq(c.bar.rested.fillPercent, 0.5)
    T.deepEq({ atlasOf(c.bar.keeper.Fill), atlasOf(c.bar.rested.Fill) }, { "common-stat-bar-green", "common-stat-bar-blue" })
    for centiHours, text in pairs({ [0] = "Rested 0.0 h", [1] = "Rested 0.1 h", [391] = "Rested 4.0 h", [390] = "Rested 3.9 h",
      [800] = "Rested 8.0 h" }) do
      shows(c, { rested = { centiHours = centiHours, max = 800, active = false } })
      T.eq(c.bar.rested.Text:GetText(), text, "it says none only when none is left: " .. centiHours)
      T.eq(c.bar.rested.fillPercent, centiHours / 800)
    end
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("says on the Keeper bar all that the next level brings, and the XP in all", function()
    local c = shared
    shows(c)
    T.deepEq(tip(c, c.bar.keeper), { "title: Keeper 2",
      "normal: Level 3 brings companion slot 1 and the turtle steward (arrives with R2)", "highlight: 83 XP in all" })
    -- The view has the first reward alone (docs/design/living-barrel.md section 2): the tooltip lists them all.
    shows(c, { keeper = { level = 6, xp = 1, need = 270, total = 1024, capped = false,
      next = { level = 7, reward = "the Reef Tank on sale" } } })
    T.deepEq(tip(c, c.bar.keeper), { "title: Keeper 6",
      "normal: Level 7 brings the Reef Tank on sale · a talent point (arrives with R2)", "highlight: 1,024 XP in all" })
    shows(c, { keeper = { level = 10, xp = 340, need = 524, total = 2915, capped = true } })
    T.deepEq(tip(c, c.bar.keeper), { "title: Keeper 10", "highlight: 2,915 XP in all" })
  end)

  T.it("says on the rested bar what the hours are for", function()
    local c = shared
    shows(c)
    T.deepEq(tip(c, c.bar.rested), { "title: Rested", "normal: Used only while you fish. Production x1.5" })
  end)

  T.it("brings a tooltip under the mouse up to date", function()
    local c = shared
    shows(c)
    enter(c.bar.keeper)
    shows(c, { keeper = { level = 10, xp = 340, need = 524, total = 2915, capped = true } })
    T.deepEq(says(c), { "title: Keeper 10", "highlight: 2,915 XP in all" })
    leave(c.bar.keeper)
    T.deepEq(says(c), {})
  end)

  T.it("counts a click on a bar as presence, as one on the window beneath it", function()
    local c = shared
    for _, bar in ipairs({ "keeper", "rested" }) do
      c.presence = {}
      c.bar[bar]:GetScript("OnMouseDown")(c.bar[bar], "LeftButton")
      T.deepEq(c.presence, { "click" }, bar)
    end
  end)
end)

T.describe("When the numbers are brought up to date", function()
  T.it("with the first frame of the window, the Glimmer at once", function()
    local c = classic
    T.eq(c.asked, 0)
    frame(c)
    T.deepEq({ c.asked, c.bar.name:GetText(), c.bar.coins.Count:GetText() }, { 1, "Brookwater", "120" })
  end)

  T.it("with the next frame after LIVING_CHANGED, once however many came, and once a second besides", function()
    local c = shared
    shows(c)
    c.asked = 0
    c.ns.bus:Emit("LIVING_CHANGED")
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(c.asked, 0, "nothing is worked out between two frames")
    for _ = 1, 9 do frame(c, 0.1) end
    T.eq(c.asked, 1)
    c.view = view({ glimmer = 121 })
    frame(c, 0.25)
    T.eq(c.asked, 2, "a second later")
    for _ = 1, 9 do frame(c, 0.1) end
    T.eq(c.asked, 2)
  end)

  T.it("not while the Watch view or compact mode hides them, and at once when they are back", function()
    local c = shared
    shows(c)
    for _, way in ipairs({ { function() c.win:SetCompact(true) end, function() c.win:SetCompact(false) end },
      { function() c.win:EnterWatch("slash") end, function() c.win:ExitWatch("slash") end } }) do
      way[1]()
      T.deepEq({ c.win.subheader:IsShown(), c.win.buttonBar:IsShown() }, { false, false })
      c.asked = 0
      c.ns.bus:Emit("LIVING_CHANGED")
      for _ = 1, 15 do frame(c, 0.1) end
      T.eq(c.asked, 0)
      way[2]()
      frame(c)
      T.eq(c.asked, 1)
    end
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("keeping the last numbers when the view fails, which is told once, and going on when it is back", function()
    local c = client()
    shows(c)
    local errors = c.ns.db.capture.errors
    local before, good = #errors, c.ns.Living.View
    local asked = 0
    c.ns.Living.View = function()
      asked = asked + 1
      error("no view today", 0)
    end
    c.ns.bus:Emit("LIVING_CHANGED")
    for _ = 1, 35 do frame(c, 0.1) end
    T.eq(asked, 4, "asked again each second, not with each frame")
    T.eq(c.bar.keeper.Text:GetText(), "Keeper 2 · 18 / 92")
    T.deepEq({ #errors - before, errors[#errors].msg }, { 1, "no view today" })
    T.deepEq(c.ctl.errors, { "no view today" })
    c.ns.Living.View = good
    c.view = view({ keeper = { level = 2, xp = 21, need = 92, total = 86, capped = false } })
    for _ = 1, 11 do frame(c, 0.1) end
    T.eq(c.bar.keeper.Text:GetText(), "Keeper 2 · 21 / 92")
  end)
end)

-- Where things stand ------------------------------------------------------------------------------------------------------
-- The stub lays nothing out, so this works out a region's edges from its anchors and its size, counted from the window's top
-- left corner, right and down. A text has no width of its own here: the edge that only its letters give is nil.
local function rect(c, region)
  if region == c.frame then return { left = 0, top = 0, right = c.frame:GetWidth(), bottom = c.frame:GetHeight() } end
  local at, middle, last = {}, {}, {}
  for _, p in ipairs(region.__points) do last[p[1]] = p end -- the client replaces an anchor at the same corner, the stub adds one
  for _, p in pairs(last) do
    local point, rel, relPoint, x, y = unpack(p)
    if type(rel) ~= "table" then rel, relPoint, x, y = region:GetParent(), point, rel, relPoint end
    local to, corner = rect(c, rel), relPoint or point
    local function place(low, high, near, far) -- one axis: where on rel the anchor lies
      return corner:find(low) and near or corner:find(high) and far or (near + far) / 2
    end
    local h, v = place("LEFT", "RIGHT", to.left, to.right) + (x or 0), place("TOP", "BOTTOM", to.top, to.bottom) - (y or 0)
    if point:find("LEFT") then at.left = h elseif point:find("RIGHT") then at.right = h else middle.h = h end
    if point:find("TOP") then at.top = v elseif point:find("BOTTOM") then at.bottom = v else
      T.eq(v, middle.v or v, "both ends of a line are level")
      middle.v = v
    end
  end
  local w, h = region:GetWidth(), region:GetHeight()
  if w == 0 then w = nil end
  if middle.v then at.top, at.bottom = middle.v - h / 2, middle.v + h / 2 end
  at.top, at.bottom = at.top or at.bottom - h, at.bottom or at.top + h
  if middle.h and w and not at.left and not at.right then at.left = middle.h - w / 2 end
  at.left = at.left or w and at.right and at.right - w
  at.right = at.right or w and at.left and at.left + w
  return at
end

-- The part of a control that feels the mouse.
local function hit(c, control)
  local at = rect(c, control)
  for _, call in ipairs(control.__calls) do
    if call[1] == "SetHitRectInsets" then
      at.left, at.right, at.top, at.bottom = at.left + call[2], at.right - call[3], at.top + call[4], at.bottom - call[5]
    end
  end
  return at
end

local function apart(a, b) return a.right <= b.left or b.right <= a.left or a.bottom <= b.top or b.bottom <= a.top end

local function click(control) control:GetScript("OnClick")(control, "LeftButton", false) end

local WIDE, NARROW = 1000, 320

local function resize(c, w)
  c.frame:SetSize(w, 340)
  frame(c, 0)
end

T.describe("The count well and the coin box (ui-style.md section 4, item 7)", function()
  T.it("counts the fish in Blizzard's own count well, and opens the list of them", function()
    local c = shared
    resize(c, WIDE)
    shows(c)
    local well = c.bar.well
    local made
    for _, m in ipairs(c.made) do if m.frame == well then made = m end end
    T.deepEq({ made.ftype, made.template, made.parent == c.win.buttonBar }, { "Button", "InsetFrameTemplate3", true })
    T.deepEq({ well:GetSize() }, { 130, 20 }, "Blizzard_CollectionTemplates.xml:39")
    T.deepEq({ well.Label:GetText(), well.Count:GetText() }, { "Fish", "4/4" })
    T.deepEq({ c.fonts[well.Label], c.fonts[well.Count] }, { "GameFontNormalSmall", "GameFontHighlightSmall" }, ":47, 52")
    T.deepEq(tip(c, well), { "title: Fish 4/4", "normal: Reserve 3/10", "instruction: Click to see every fish" })
    c.sounds, c.presence, c.opened = {}, {}, {}
    click(well)
    T.deepEq({ c.sounds, c.presence, c.opened }, { { CLICK }, { "click" }, { "Roster" } })
  end)

  T.it("keeps the count when there is no list to open", function()
    local c = unfinished
    shows(c, { display = {} })
    T.eq(c.bar.well.Count:GetText(), "0/4")
    T.eq(c.bar.well:IsVisible(), true)
    T.deepEq(tip(c, c.bar.well), { "title: Fish 0/4", "normal: Reserve 3/10" })
    c.sounds, c.presence = {}, {}
    click(c.bar.well)
    T.deepEq({ c.sounds, c.presence }, { {}, { "click" } }, "nothing opens, so nothing sounds")
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("counts the Glimmer up to what a sweep brought, and is at once at what is left after a purchase", function()
    local c = shared
    shows(c, { glimmer = 1000 })
    local function count() return c.bar.coins.Count:GetText() end
    T.eq(count(), "1,000")
    c.view = view({ glimmer = 1100 })
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c, 0)
    T.eq(count(), "1,000")
    local seen, last, sec = 0, 1000, 0
    while count() ~= "1,100" do
      frame(c, 0.05)
      sec = sec + 0.05
      local now = tonumber((count():gsub(",", "")))
      T.truthy(now >= last and now <= 1100, "never back, never past it: " .. now)
      if now > 1000 and now < 1100 then seen = seen + 1 end
      last = now
      T.truthy(sec <= 1.5, "no animation is longer (ui-style.md section 6)")
    end
    T.truthy(seen >= 3, "it can be seen to count: " .. seen)
    c.view = view({ glimmer = 800 })
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c)
    T.eq(count(), "800")
    c.view = view({ glimmer = 1800 })
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c, 0)
    frame(c, 0.05)
    T.eq(count(), "900")
    c.view = view({ glimmer = 1500 })
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c, 0)
    T.eq(count(), "1,500", "spent while it still counted")
  end)

  T.it("keeps any amount inside the coin box", function()
    local c = shared
    shows(c)
    local box, count = rect(c, c.bar.coins), c.bar.coins.Count
    count:SetHeight(12)
    local at, wraps = rect(c, count), nil
    T.truthy(at.left > box.left and at.right < box.right, "bounded on both sides, so the client ends a longer one in dots")
    for _, call in ipairs(count.__calls) do if call[1] == "SetWordWrap" then wraps = call[2] end end
    T.eq(wraps, false)
  end)
end)

local CANNOT, CAN = view().nextFrame, { level = 2, name = "Banded Cask", cost = 300, keeper = 1, capacity = 6, can = true }
local GLASS = { level = 3, name = "Glass Tank", cost = 900, keeper = 4, capacity = 8, can = false, why = "keeper" }
local GLIMMER = "|T132877:14:14|t" -- the icon of the coin box (docs/design/owner-forks.md#decided-glimmer-icon-2026-12-07)

T.describe("Trip and Codex", function()
  T.it("open their panels, with a button's sound and as presence", function()
    local c = shared
    shows(c)
    for _, width in ipairs({ WIDE, NARROW }) do
      resize(c, width)
      for name, panel in pairs({ trip = "TripSummary", codex = "CodexWindow" }) do
        c.sounds, c.presence, c.opened = {}, {}, {}
        c.bar[name]:Click()
        T.deepEq({ c.sounds, c.presence, c.opened }, { { CLICK }, { "click" }, { panel } }, name)
      end
    end
    T.deepEq(tip(c, c.bar.trip), { "title: Trip Summary", "normal: What this fishing trip has brought so far" })
    T.deepEq(tip(c, c.bar.codex), { "title: Codex", "normal: Every kind of fish you have found" })
  end)

  T.it("are not there while their panels are not", function()
    local c = unfinished
    shows(c)
    T.eq(c.bar.trip, nil)
    T.eq(c.bar.codex:IsVisible(), true)
    T.eq(#c.ctl.errors, 0)
  end)
end)

T.describe("Buy (gdd.md:702, 922)", function()
  T.it("names the next frame and its price, and buys it with one click and sound 120", function()
    local c = shared
    resize(c, WIDE)
    shows(c, { glimmer = 340, nextFrame = CAN })
    T.eq(c.bar.buy:GetText(), "Banded Cask  300 " .. GLIMMER)
    T.eq(c.bar.buy:IsEnabled(), true)
    c.sounds, c.presence, c.done = {}, {}, {}
    c.bar.buy:Click()
    T.deepEq({ c.sounds, c.presence, c.done }, { { CLICK, COINS }, { "click" }, { "Buy" } })
  end)

  T.it("tells what the frame brings", function()
    local c = shared
    c.ctl.advance(5) -- since the last purchase
    shows(c, { glimmer = 340, nextFrame = CAN })
    T.deepEq(tip(c, c.bar.buy), { "title: Banded Cask", "highlight: 300 Glimmer", "normal: Places for fish: from 4 to 6",
      "normal: Nursery slot 1: spawning arrives with R5" })
  end)

  T.it("cannot be pressed without the Glimmer: a red price, and why", function()
    local c = shared
    resize(c, WIDE)
    shows(c, { nextFrame = CANNOT })
    T.eq(c.bar.buy:GetText(), "Banded Cask  |cffff2020300|r " .. GLIMMER)
    c.sounds, c.done = {}, {}
    c.bar.buy:Click()
    T.deepEq({ c.sounds, c.done }, { {}, {} })
    T.deepEq(tip(c, c.bar.buy), { "title: Banded Cask", "error: 300 Glimmer", "normal: Places for fish: from 4 to 6",
      "normal: Nursery slot 1: spawning arrives with R5", "error: You need 300 Glimmer" }, "the price is red here too")
  end)

  T.it("nor below the Keeper's level it opens at", function()
    local c = shared
    resize(c, WIDE)
    shows(c, { chamber = { id = "brook", name = "Brookwater", frame = "Banded Cask", level = 2, capacity = 6 }, glimmer = 2000,
      nextFrame = GLASS })
    T.eq(c.bar.buy:GetText(), "Glass Tank  |cffff2020900|r " .. GLIMMER)
    c.done = {}
    c.bar.buy:Click()
    T.deepEq(c.done, {})
    T.deepEq(tip(c, c.bar.buy), { "title: Glass Tank", "error: 900 Glimmer", "normal: Places for fish: from 6 to 8",
      "error: Opens at Keeper 4" }, "the nursery slot came with the Cask")
  end)

  T.it("is gone at the last frame", function()
    local c = shared
    shows(c, { nextFrame = CAN })
    T.eq(c.bar.buy:IsShown(), true)
    local last = view()
    last.nextFrame = nil
    c.view = last
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c)
    T.eq(c.bar.buy:IsShown(), false)
    shows(c, { nextFrame = CAN })
    T.eq(c.bar.buy:IsShown(), true)
  end)

  T.it("claims nothing when the purchase is refused after all", function()
    local c = shared
    c.ctl.advance(5)
    shows(c, { nextFrame = CAN })
    c.sounds, c.done, c.refuses = {}, {}, true
    c.bar.buy:Click()
    c.refuses = nil
    T.deepEq({ c.sounds, c.done }, { { CLICK }, { "Buy" } })
    c.bar.buy:Click()
    T.deepEq(c.done, { "Buy", "Buy" }, "it can be tried again at once")
  end)

  -- The next frame of the ladder takes the button's place with the next frame drawn, at a price nobody has read yet.
  T.it("takes a double click for one", function()
    local c = shared
    c.ctl.advance(5)
    shows(c, { glimmer = 5000, nextFrame = CAN })
    c.done = {}
    c.bar.buy:Click()
    c.ctl.advance(0.3)
    c.bar.buy:Click()
    T.deepEq(c.done, { "Buy" })
    shows(c, { glimmer = 4700, nextFrame = CAN })
    T.eq(c.bar.buy:IsEnabled(), false, "it looks as it is")
    T.eq(tip(c, c.bar.buy)[5], "error: Just bought: one moment")
    c.ctl.advance(0.6)
    shows(c, { glimmer = 4700, nextFrame = CAN }) -- another change on the way, such as a sweep
    c.ctl.advance(0.05)
    frame(c, 0.05)
    T.eq(c.bar.buy:IsEnabled(), false, "0.95 s after it")
    c.ctl.advance(0.1)
    frame(c, 0.1)
    T.eq(c.bar.buy:IsEnabled(), true, "as soon as it works")
    c.bar.buy:Click()
    T.deepEq(c.done, { "Buy", "Buy" })
    c.ctl.advance(1)
    frame(c, 1)
  end)
end)

-- The brief buys with one click because the price is on the button. On a picture it is not, so that one asks, in Blizzard's own
-- dialog (ui-style.md row 3), as the card does before a release.
T.describe("Buy as a picture", function()
  local ASK = "AZEROTHAQUARIUM_BUY"
  local function popup(c) return rawget(c.env, "StaticPopup1") end
  local function asks(c) return c.env.StaticPopup_IsAnyDialogShown() end
  -- A client whose window is so narrow that Buy is a picture, with the Cask on sale. c.refused lists the texts of Blizzard's red
  -- error line.
  local function narrow(opts)
    local c = client(opts)
    c.refused = {}
    c.env.UIErrorsFrame = { AddExternalErrorMessage = function(_, text) c.refused[#c.refused + 1] = text end }
    resize(c, NARROW)
    if not (opts and opts.real) then shows(c, { glimmer = 5000, nextFrame = CAN }) end
    c.sounds = {}
    return c
  end
  local shop = narrow()

  T.it("asks first, by the frame's name and its price, and a No changes nothing", function()
    local c = shop
    c.bar.buy:Click()
    T.deepEq(c.done, {})
    T.eq(popup(c).which, ASK)
    T.eq(popup(c).Text:GetText(), "Buy the Banded Cask for 300 Glimmer?")
    T.deepEq({ popup(c):GetButton1():GetText(), popup(c):GetButton2():GetText() }, { "Buy", "Cancel" })
    c.ctl.popup(2)
    T.deepEq({ asks(c), c.done }, { false, {} })
    shows(c, { glimmer = 5000, nextFrame = { level = 5, name = "Grand Basin", cost = 11200, capacity = 12, can = true } })
    c.bar.buy:Click()
    T.eq(popup(c).Text:GetText(), "Buy the Grand Basin for 11,200 Glimmer?")
    c.ctl.popup(2)
    shows(c, { glimmer = 5000, nextFrame = CAN })
  end)

  T.it("buys it once at a Yes, with sound 120", function()
    local c = shop
    c.bar.buy:Click()
    c.sounds, c.done = {}, {}
    c.ctl.popup(1)
    T.deepEq(c.done, { "Buy" })
    T.deepEq(c.sounds, { COINS, 851 }, "the coins, and Blizzard's own as the dialog goes")
    T.eq(asks(c), false)
    shows(c, { glimmer = 5000, nextFrame = CAN })
    T.eq(c.bar.buy:IsEnabled(), true, "at once, for each click asks")
    c.bar.buy:Click()
    c.done = {}
    c.ctl.popup(1)
    T.deepEq(c.done, { "Buy" }, "an answer is no double click, however soon it comes")
  end)

  -- A wrong key must not spend anything (UI/Blizzard_StaticPopup/StaticPopup.lua:411, 833).
  T.it("has no answer on Enter, goes at Escape, and waits for the player, a dead one too", function()
    local dialog = shop.env.StaticPopupDialogs[ASK]
    T.deepEq({ dialog.enterClicksFirstButton, dialog.hideOnEscape, dialog.timeout, dialog.whileDead }, { nil, true, 0, true })
  end)

  T.it("asks once, however often it is clicked, and again after an answer", function()
    local c = shop
    c.done, c.sounds = {}, {}
    c.bar.buy:Click()
    c.bar.buy:Click()
    T.eq(rawget(c.env, "StaticPopup2"), nil)
    T.deepEq({ asks(c), c.done, c.refused }, { true, {}, {} })
    T.deepEq(c.sounds, { CLICK, 850, CLICK }, "the dialog stays as it is")
    c.ctl.popup(2)
    c.bar.buy:Click()
    T.eq(asks(c), true)
    c.ctl.popup(2)
  end)

  T.it("buys with one click again as soon as the price is in sight", function()
    local c = shop
    c.ctl.advance(5)
    resize(c, 520)
    c.done = {}
    c.bar.buy:Click()
    T.deepEq({ asks(c), c.done }, { false, { "Buy" } })
    resize(c, NARROW)
  end)

  -- docs/design/gdd.md:698: "Every popup waits out combat and game dialogs".
  T.it("does not ask in a fight or over a question of the game, and the player hears why", function()
    local c = narrow()
    local fighting = true
    c.ctl.api("InCombatLockdown", function() return fighting end)
    c.bar.buy:Click()
    T.eq(asks(c), false)
    fighting = false
    c.env.StaticPopupDialogs.TEST_EARLIER = { text = "Earlier", button1 = "OK" }
    c.env.StaticPopup_Show("TEST_EARLIER")
    c.bar.buy:Click()
    T.eq(rawget(c.env, "StaticPopup2"), nil)
    c.env.StaticPopup_Hide("TEST_EARLIER")
    c.env.InCinematic = function() return true end
    c.bar.buy:Click()
    T.deepEq(c.refused, { "Not in a fight", "Answer the open question first", "Not now. Try again in a moment" })
    T.deepEq(c.done, {})
    c.env.InCinematic = nil
    c.bar.buy:Click()
    T.deepEq({ asks(c), #c.refused }, { true, 3 }, "and asks as soon as it may")
  end)

  T.it("takes its question back when a fight begins, and when the button goes", function()
    local c = narrow()
    for how, go in pairs({ fight = function() c.ctl.fire("PLAYER_REGEN_DISABLED") end,
      compact = function() c.win:SetCompact(true) c.win:SetCompact(false) end,
      ["a wider window, whose button has the price"] = function() resize(c, 520) resize(c, NARROW) end,
      ["the Watch view"] = function() c.win:EnterWatch("slash") c.win:ExitWatch("slash") end,
      -- The client hides with the window all that stands on it, and the stub the window alone.
      close = function() c.win:Hide() c.win.buttonBar:GetScript("OnHide")(c.win.buttonBar) c.win:Show() end }) do
      c.bar.buy:Click()
      T.eq(asks(c), true, how)
      go()
      T.eq(asks(c), false, how)
    end
    T.deepEq(c.done, {})
  end)

  -- With the price in sight again one click buys, and the next frame of the ladder takes the button's place.
  T.it("never sells a frame other than the one it asked about", function()
    local c = narrow({ real = true })
    local game = c.ns.game
    local function owns() return { game.db.aquarium.chambers.brook.level, game.db.wallet.glimmer } end
    game.db.keeper.level, game.db.wallet.glimmer = 4, 5000
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c)
    c.bar.buy:Click()
    T.eq(popup(c).Text:GetText(), "Buy the Banded Cask for 300 Glimmer?")
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c)
    T.eq(asks(c), true, "the tank goes on")
    T.eq(c.ns.Living.Buy(), true)
    T.deepEq(owns(), { 2, 4700 })
    c.ctl.popup(1) -- before the next frame is drawn
    T.deepEq(owns(), { 2, 4700 })
    c.bar.buy:Click()
    T.eq(popup(c).Text:GetText(), "Buy the Glass Tank for 900 Glimmer?")
    c.ns.Living.Buy()
    frame(c)
    T.eq(asks(c), false, "the question goes with its frame")
    T.deepEq(owns(), { 3, 3800 })
  end)

  T.it("sells at a Yes that comes in the same frame as a change of the tank", function()
    local c = narrow({ real = true })
    c.ns.game.db.wallet.glimmer = 5000
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c)
    c.bar.buy:Click()
    c.ns.bus:Emit("LIVING_CHANGED")
    c.ctl.popup(1)
    T.eq(c.ns.game.db.aquarium.chambers.brook.level, 2)
  end)

  T.it("sells nothing at a Yes while the view fails, and says so", function()
    local c = narrow({ real = true })
    c.ns.game.db.wallet.glimmer = 5000
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c)
    c.bar.buy:Click()
    c.ns.Living.View = function() error("no view today", 0) end
    c.ns.bus:Emit("LIVING_CHANGED")
    c.ctl.popup(1)
    T.eq(c.ns.game.db.aquarium.chambers.brook.level, 1)
    T.deepEq(c.refused, { "Not now. Try again in a moment" })
  end)
end)

-- A click on the price buys nothing in the second after a purchase, so that a double click is one. On a picture each click asks.
T.describe("Buy in the second after a purchase", function()
  local shop = client()
  shop.ns.Living.Pause = function() end -- the Watch view's, which would draw the made-up fish of these views
  -- Has just bought the frame on sale, with the window this wide.
  local function bought(from)
    local c = shop
    c.ctl.advance(5)
    resize(c, from)
    shows(c, { glimmer = 5000, nextFrame = CAN })
    c.done = {}
    c.bar.buy:Click()
    if from == NARROW then c.ctl.popup(1) end
    T.deepEq(c.done, { "Buy" })
    c.ns.bus:Emit("LIVING_CHANGED") -- as the real ns.Living tells it
    return c
  end
  -- Lets time pass, with one frame at its end unless the window draws none, and says whether Buy is lit.
  local function after(c, sec, isHidden)
    c.ctl.advance(sec)
    if not isHidden then frame(c, sec) end
    return c.bar.buy:IsEnabled()
  end

  T.it("is lit at once when the window gets so narrow that each click asks, and grey again with the price", function()
    local c = bought(WIDE)
    T.eq(after(c, 0.25), false)
    resize(c, NARROW)
    T.eq(c.bar.buy:IsEnabled(), true)
    T.eq(after(c, 0.25), true)
    resize(c, WIDE)
    T.eq(c.bar.buy:IsEnabled(), false)
    T.eq(tip(c, c.bar.buy)[5], "error: Just bought: one moment")
    T.eq(after(c, 0.4375), false)
    T.eq(after(c, 0.0625), true, "a second after the purchase, to the frame")
    T.eq(tip(c, c.bar.buy)[5], nil)
  end)

  T.it("turns grey when a wider window brings the price back after a Yes", function()
    local c = bought(NARROW)
    T.eq(after(c, 0.25), true)
    resize(c, WIDE)
    T.eq(c.bar.buy:IsEnabled(), false)
    T.eq(after(c, 0.6875), false)
    T.eq(after(c, 0.0625), true)
  end)

  T.it("counts the time in which compact mode or a closed window draws nothing", function()
    for how, way in pairs({
      compact = { function(c) c.win:SetCompact(true) end, function(c) c.win:SetCompact(false) end },
      closed = { function(c) c.win:Hide() end, function(c) c.win:Show() end },
      watch = { function(c) c.win:EnterWatch("slash") end, function(c) c.win:ExitWatch("slash") end },
    }) do
      for away, lit in pairs({ [0.5] = false, [0.75] = true, [30] = true }) do
        local c = bought(WIDE)
        T.eq(after(c, 0.25), false, how)
        way[1](c)
        after(c, away, true)
        way[2](c)
        T.eq(after(c, 0), lit, how .. " for " .. away)
        T.eq(after(c, 0.25), true, how .. " for " .. away .. ", then a second is over")
      end
    end
  end)

  T.it("says why a frame that cannot be paid stays grey, then and after", function()
    local c = bought(WIDE)
    shows(c, { nextFrame = CANNOT })
    for _ = 1, 3 do
      T.eq(after(c, 0.5), false)
      T.eq(tip(c, c.bar.buy)[5], "error: You need 300 Glimmer")
    end
    resize(c, NARROW)
    T.eq(c.bar.buy:IsEnabled(), false)
  end)
end)

T.describe("On a client whose very first view fails", function()
  T.it("nothing can be pressed, and the two that show say why, until there is one", function()
    local c = client()
    local good = c.ns.Living.View
    c.ns.Living.View = function() error("no view today", 0) end
    for _ = 1, 5 do frame(c, 0.1) end
    T.eq(c.bar.buy:IsShown(), false)
    for _, name in ipairs({ "feed", "sweep" }) do
      T.eq(c.bar[name]:IsEnabled(), false, name)
      T.deepEq(tip(c, c.bar[name]), { "error: The tank does not answer yet" }, name)
    end
    T.eq(table.remove(c.ctl.errors), "no view today")
    c.ns.Living.View = good
    shows(c, { hungry = 1 })
    T.deepEq({ c.bar.feed:IsEnabled(), c.bar.sweep:IsEnabled(), c.bar.buy:IsShown() }, { true, true, true })
  end)
end)

T.describe("Buy on a client that fails to draw the button", function()
  T.it("sells nothing before it was drawn once", function()
    local c = client()
    c.view = view({ glimmer = 5000, nextFrame = CAN })
    local set = c.bar.buy.SetText
    rawset(c.bar.buy, "SetText", function() error("not drawn", 0) end)
    frame(c)
    local refused = {}
    c.env.UIErrorsFrame = { AddExternalErrorMessage = function(_, text) refused[#refused + 1] = text end }
    c.bar.buy:Click()
    T.deepEq({ c.done, c.env.StaticPopup_IsAnyDialogShown(), refused }, { {}, false, { "Not now. Try again in a moment" } })
    rawset(c.bar.buy, "SetText", set)
    frame(c, 1)
    c.bar.buy:Click()
    T.deepEq(c.done, { "Buy" })
  end)

  -- Codex pass 1 (major, reproduced red first): the button still said "Banded Cask 300", and the next click bought the Glass Tank.
  -- A client whose method on this button fails once, from now on.
  local function failsOnce(button, method)
    local run, failed = button[method], false
    rawset(button, method, function(...)
      if failed then return run(...) end
      failed = true
      error("not drawn", 0)
    end)
  end

  -- Codex passes 2 and 3 (major, reproduced red first): the picture was gone and the price not there yet, or the button too short
  -- for it, and a click bought.
  T.it("sells nothing half way between its words and its picture, and goes on once it is drawn", function()
    local c = client()
    local function asks() return c.env.StaticPopup_IsAnyDialogShown() end
    for _, method in ipairs({ "SetWidth", "SetPoint", "SetHeight", "SetText" }) do
      for from, to in pairs({ [NARROW] = 520, [520] = NARROW }) do
        local way = method .. " to " .. to
        c.env.StaticPopup_Hide("AZEROTHAQUARIUM_BUY")
        c.ctl.advance(5)
        resize(c, from)
        c.view, c.done = view({ glimmer = 5000, nextFrame = CAN }), {}
        frame(c, 1)
        failsOnce(c.bar.buy, method)
        resize(c, to)
        c.bar.buy:Click()
        T.deepEq({ c.done, asks() }, { {}, false }, way)
        frame(c, 1)
        c.bar.buy:Click()
        T.deepEq({ #c.done, asks() }, { to == NARROW and 0 or 1, to == NARROW }, way)
      end
    end
  end)

  T.it("takes its question back before anything changes, whatever fails after that", function()
    local c = client()
    for _, name in ipairs({ "sweep", "buy", "codex" }) do
      c.view = view({ glimmer = 5000, nextFrame = CAN })
      resize(c, NARROW)
      frame(c, 1)
      c.bar.buy:Click()
      T.eq(c.env.StaticPopup_IsAnyDialogShown(), true)
      failsOnce(c.bar[name], "SetText")
      resize(c, 520)
      T.eq(c.env.StaticPopup_IsAnyDialogShown(), false, name)
    end
  end)

  -- A real tank whose first frame has just been sold, before anything was drawn again: the button still offers it.
  local function sold()
    local c = client({ real = true })
    local game = c.ns.game
    game.db.keeper.level, game.db.wallet.glimmer = 4, 5000
    resize(c, WIDE)
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c)
    c.bar.buy:Click()
    c.ctl.advance(5)
    local function owns() return { game.db.aquarium.chambers.brook.level, game.db.wallet.glimmer } end
    T.deepEq(owns(), { 2, 4700 })
    return c, owns
  end
  local FIRST, SECOND = "Banded Cask  300 " .. GLIMMER, "Glass Tank  900 " .. GLIMMER

  T.it("sells only what stands on it when it could not be drawn after a purchase", function()
    local c, owns = sold()
    failsOnce(c.bar.buy, "SetText")
    frame(c)
    T.eq(c.bar.buy:GetText(), FIRST)
    c.bar.buy:Click()
    T.deepEq(owns(), { 2, 4700 })
    frame(c, 1)
    T.eq(c.bar.buy:GetText(), SECOND)
    c.bar.buy:Click()
    T.deepEq(owns(), { 3, 3800 })
  end)

  T.it("sells nothing and asks nothing when a part before it could not be drawn, and it was laid out anew", function()
    for _, width in ipairs({ WIDE + 10, NARROW }) do
      local c, owns = sold()
      failsOnce(c.bar.well.Count, "SetText")
      frame(c)
      resize(c, width)
      c.bar.buy:Click()
      T.deepEq({ owns(), c.env.StaticPopup_IsAnyDialogShown() }, { { 2, 4700 }, false }, "it was still about the Cask")
      frame(c, 1)
      c.bar.buy:Click()
      if width == NARROW then c.ctl.popup(1) end
      T.deepEq(owns(), { 3, 3800 })
    end
  end)

  T.it("takes a question back that is about a frame sold meanwhile, though nothing else can be drawn", function()
    local c = sold()
    resize(c, NARROW)
    frame(c, 1)
    c.bar.buy:Click()
    c.ns.Living.Buy()
    failsOnce(c.bar.well.Count, "SetText")
    frame(c)
    T.eq(c.env.StaticPopup_IsAnyDialogShown(), false)
    c.bar.buy:Click()
    T.eq(c.env.StaticPopup_IsAnyDialogShown(), false, "nor does it ask about that one again")
  end)
end)

T.describe("Buy on a client whose view fails after the purchase", function()
  T.it("sells nothing more until the button shows what is on sale", function()
    local c = client({ real = true })
    local game, good = c.ns.game, c.ns.Living.View
    game.db.keeper.level, game.db.wallet.glimmer = 4, 5000
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c)
    c.ns.Living.View = function() error("no view today", 0) end
    c.bar.buy:Click()
    T.deepEq({ game.db.aquarium.chambers.brook.level, game.db.wallet.glimmer }, { 2, 4700 })
    for _ = 1, 30 do frame(c, 0.1) end
    c.ctl.clock = c.ctl.clock + 30
    c.bar.buy:Click()
    T.deepEq({ game.db.aquarium.chambers.brook.level, game.db.wallet.glimmer }, { 2, 4700 }, "it still offers the first one")
    c.ns.Living.View = good
    for _ = 1, 11 do frame(c, 0.1) end
    c.bar.buy:Click()
    T.deepEq({ game.db.aquarium.chambers.brook.level, game.db.wallet.glimmer }, { 3, 3800 })
  end)
end)

T.describe("Feed all (gdd.md:324)", function()
  T.it("feeds while a fish is hungry, and says how many are", function()
    local c = shared
    for hungry, line in pairs({ [1] = "1 fish is hungry", [3] = "3 fish are hungry" }) do
      shows(c, { hungry = hungry })
      T.deepEq(tip(c, c.bar.feed), { "title: Feed all", "normal: " .. line, "normal: Food is free" })
      c.sounds, c.presence, c.done = {}, {}, {}
      c.bar.feed:Click()
      T.deepEq({ c.sounds, c.presence, c.done }, { { CLICK }, { "click" }, { "FeedAll" } })
    end
  end)

  T.it("has nothing to do while none is", function()
    local c = shared
    shows(c, { hungry = 0 })
    c.sounds, c.done = {}, {}
    c.bar.feed:Click()
    T.deepEq({ c.sounds, c.done }, { {}, {} })
    T.deepEq(tip(c, c.bar.feed), { "title: Feed all", "normal: Food is free", "error: The tank is fed" })
    shows(c, { display = {} })
    T.deepEq(tip(c, c.bar.feed), { "title: Feed all", "normal: Food is free", "error: There is no fish in the tank" })
    T.eq(c.bar.feed:IsEnabled(), false)
  end)
end)

T.describe("Sweep (ui-style.md section 5)", function()
  T.it("takes what lies on the floor, with one sound for all of it", function()
    local c = shared
    shows(c)
    T.deepEq(tip(c, c.bar.sweep), { "title: Sweep", "normal: 87 Glimmer on the floor" })
    c.sounds, c.presence, c.done = {}, {}, {}
    c.bar.sweep:Click()
    T.deepEq({ c.sounds, c.presence, c.done }, { { CLICK, COINS }, { "click" }, { "Sweep" } })
    c.sounds, c.refuses = {}, true
    c.bar.sweep:Click()
    c.refuses = nil
    T.deepEq(c.sounds, { CLICK }, "refused after all")
  end)

  -- living-barrel.md section 3, floor.landed: what a sweep takes now. The rest is in flight for up to 8 seconds more.
  T.it("tells what has landed from what still falls, and waits while nothing has landed", function()
    local c = shared
    shows(c, { floor = { glimmer = 1087, landed = 1080, cap = 1480, full = false } })
    T.deepEq(tip(c, c.bar.sweep), { "title: Sweep", "normal: 1,080 Glimmer on the floor, 7 still falling" })
    T.eq(c.bar.sweep:IsEnabled(), true)
    shows(c, { floor = { glimmer = 7, landed = 0, cap = 480, full = false } })
    T.deepEq(tip(c, c.bar.sweep), { "title: Sweep", "normal: 0 Glimmer on the floor, 7 still falling",
      "error: The motes are still falling" })
    c.sounds, c.done = {}, {}
    c.bar.sweep:Click()
    T.deepEq({ c.sounds, c.done }, { {}, {} })
  end)

  T.it("says when a full floor holds the tank up", function()
    local c = shared
    shows(c, { floor = { glimmer = 1480, landed = 1480, cap = 1480, full = true } })
    T.deepEq(tip(c, c.bar.sweep), { "title: Sweep", "normal: 1,480 Glimmer on the floor",
      "highlight: The floor is full: sweep to go on" })
    T.eq(c.bar.sweep:IsEnabled(), true)
  end)

  T.it("has nothing to do on an empty floor", function()
    local c = shared
    shows(c, { floor = { glimmer = 0, landed = 0, cap = 480, full = false } })
    c.sounds, c.done = {}, {}
    c.bar.sweep:Click()
    T.deepEq({ c.sounds, c.done }, { {}, {} })
    T.deepEq(tip(c, c.bar.sweep), { "title: Sweep", "error: The floor is empty" })
  end)
end)

T.describe("With the Sounds setting off", function()
  T.it("every control works in silence", function()
    local c = client({ account = { schema = 4, settings = { afk = "pause", sound = false } } })
    shows(c, { glimmer = 340, hungry = 2, nextFrame = CAN })
    for _, name in ipairs({ "well", "trip", "codex", "buy", "feed", "sweep" }) do click(c.bar[name]) end
    T.deepEq({ c.opened, c.done, c.sounds }, { { "Roster", "TripSummary", "CodexWindow" }, { "Buy", "FeedAll", "Sweep" }, {} })
  end)
end)

local BUTTONS = { "trip", "codex", "buy", "feed", "sweep" }
local CONTROLS = { "well", "coins", "trip", "codex", "buy", "feed", "sweep" }

-- Which of the bar's controls are drawn small.
local function small(c)
  local names = {}
  for _, name in ipairs(BUTTONS) do
    if c.bar[name]:IsShown() and c.bar[name]:GetWidth() == 24 then names[#names + 1] = name end
  end
  if not c.bar.well.Label:IsShown() then names[#names + 1] = "well" end
  return table.concat(names, " ")
end

T.describe("The button bar at every width the window can have", function()
  for what, c in pairs({ ["Blizzard's window"] = shared, ["the classic dialog box"] = classic }) do
    T.it("in " .. what .. ": nothing overlaps, and everything lies in the bar, clear of the resize grip", function()
      local grip = rect(c, c.win.grip)
      T.eq(grip.right - grip.left, 16)
      for _, offer in ipairs({ CAN, false }) do
        local v = view({ hungry = 2 })
        v.nextFrame = offer or nil
        c.view = v
        c.ns.bus:Emit("LIVING_CHANGED")
        -- 687 to 691 lie round the width from which all of it is drawn large.
        for _, w in ipairs({ 320, 321, 367, 400, 439, 440, 494, 519, 520, 521, 600, 687, 688, 689, 690, 691, 1000, 1600 }) do
          resize(c, w)
          grip = rect(c, c.win.grip)
          local bar, well, seen = rect(c, c.win.buttonBar), rect(c, c.win.well), {}
          for _, name in ipairs(CONTROLS) do
            local control = c.bar[name]
            if name ~= "buy" or offer then
              local at, where = rect(c, control), ("%s at %d"):format(name, w)
              T.eq(control:IsVisible(), true, where)
              T.truthy(at.left >= bar.left and at.right <= bar.right, where .. " is in the bar")
              T.truthy(at.top >= well.bottom and at.bottom <= c.frame:GetHeight() - 2, where .. " is under the water, in the window")
              T.truthy(apart(at, grip), where .. " leaves the grip its corner")
              for other, there in pairs(seen) do T.truthy(apart(at, there), where .. " overlaps " .. other) end
              seen[name] = at
            end
          end
          T.truthy(seen.trip.left - seen.coins.right >= 8, "the two groups stand apart at " .. w)
        end
      end
      T.eq(#c.ctl.errors, 0)
    end)
  end

  T.it("shrinks first Trip and Codex, then the count, then Feed all and Sweep, and Buy last of all", function()
    local c = shared
    shows(c, { hungry = 2, nextFrame = CAN })
    local seen, before = {}, nil
    for w = 1600, 320, -10 do
      resize(c, w)
      local now = small(c)
      if now ~= before then seen[#seen + 1] = now end
      before = now
    end
    T.deepEq(seen, { "", "trip codex", "trip codex well", "trip codex feed sweep well", "trip codex buy feed sweep well" })
    resize(c, 520)
    T.eq(small(c), "trip codex feed sweep well", "as the window first opens, with the price in sight")
  end)

  T.it("takes the room of a button that is not there", function()
    local c = shared
    local v = view()
    v.nextFrame = nil
    c.view = v
    c.ns.bus:Emit("LIVING_CHANGED")
    resize(c, 520)
    T.eq(small(c), "", "without Buy the rest fits as it is")
    shows(c, { nextFrame = CAN })
    T.eq(small(c), "trip codex feed sweep well")
  end)

  T.it("draws a small button as a picture of 24 by 24, which says the same and does it, but for Buy, which asks", function()
    local c = shared
    shows(c, { glimmer = 340, hungry = 2, nextFrame = CAN })
    local full = {}
    resize(c, WIDE)
    for _, name in ipairs(BUTTONS) do
      local button = c.bar[name]
      T.eq(button:GetHeight(), 22, "Blizzard's own height (ui-style.md section 6)")
      T.truthy(button:GetText() ~= "" and not button.Picture:IsShown(), name)
      full[name] = { button:GetText(), tip(c, button) }
    end
    resize(c, NARROW)
    local pictures = {}
    for _, name in ipairs(BUTTONS) do
      local button = c.bar[name]
      T.deepEq({ button:GetSize() }, { 24, 24 }, name)
      T.deepEq({ button:GetText(), button.Picture:IsShown() }, { "", true }, name)
      T.deepEq(tip(c, button), full[name][2], name)
      local file = button.Picture:GetTexture()
      T.eq(pictures[file], nil, "no two alike")
      pictures[file] = name
      local at, inside = rect(c, button), rect(c, button.Picture)
      T.truthy(inside.left > at.left and inside.right < at.right and inside.top > at.top and inside.bottom < at.bottom, name)
    end
    -- Rows of the client's file manifest, build 1.60.1.71139 (ui-style.md Sources [S3]).
    T.deepEq(pictures, { [134327] = "trip", [133741] = "codex", [132620] = "buy", [133964] = "feed", [132877] = "sweep" })
    c.ctl.advance(5)
    c.done, c.opened = {}, {}
    for _, name in ipairs(BUTTONS) do c.bar[name]:Click() end
    T.deepEq({ c.opened, c.done }, { { "TripSummary", "CodexWindow" }, { "FeedAll", "Sweep" } })
    c.ctl.popup(1)
    T.deepEq(c.done, { "FeedAll", "Sweep", "Buy" })
    resize(c, WIDE)
    for _, name in ipairs(BUTTONS) do
      T.deepEq({ c.bar[name]:GetText(), c.bar[name].Picture:IsShown() }, { full[name][1], false }, name)
    end
  end)

  T.it("greys the picture of a button that cannot be pressed", function()
    local c = shared
    resize(c, NARROW)
    local function grey(name)
      local calls = c.bar[name].Picture.__calls
      for i = #calls, 1, -1 do if calls[i][1] == "SetDesaturated" then return calls[i][2] end end
      return false
    end
    shows(c, { hungry = 0, floor = { glimmer = 0, landed = 0, cap = 480, full = false } })
    T.deepEq({ grey("buy"), grey("feed"), grey("sweep"), grey("trip"), grey("codex") }, { true, true, true, false, false })
    c.ctl.advance(5) -- since the last purchase
    shows(c, { hungry = 1, nextFrame = CAN })
    T.deepEq({ grey("buy"), grey("feed"), grey("sweep") }, { false, false, false })
    T.eq(c.bar.buy:GetText(), "", "another frame on sale is no text on a small button")
    T.eq(#c.ctl.errors, 0)
  end)
end)

T.describe("The subheader at every width", function()
  local NAME, SMALL_TEXT = 16, 10 -- the heights of GameFontNormalLarge and GameFontDisableSmall (Fonts.xml:597-600, 39-42)
  -- A line of text as high as its font, which the stub does not know, nor how wide its letters are: [I] about 83 for
  -- "Brookwater".
  local function line(c, text, height)
    text:SetHeight(height)
    if text == c.bar.name then text:SetWidth(83) end
    return rect(c, text)
  end
  for what, c in pairs({ ["Blizzard's window"] = shared, ["the classic dialog box"] = classic, ["a box without a red X"] = bare }) do
    T.it("in " .. what .. ": the lantern, the names, the bars and the paused line keep out of each other's way", function()
      shows(c)
      for _, w in ipairs({ 320, 439, 440, 520, 1000, 1600 }) do
        resize(c, w)
        local wide, at = w >= 440, "at " .. w
        T.deepEq({ c.bar.rested:IsShown(), c.bar.frameName:IsShown() }, { wide, wide }, at)
        local lantern, band = rect(c, c.win.lantern), rect(c, c.win.subheader)
        local name, paused = line(c, c.bar.name, NAME), line(c, c.win.pausedText, SMALL_TEXT)
        T.truthy(name.left >= lantern.right + 4 and paused.left == name.left, at)
        T.truthy(name.top >= band.top and name.bottom <= paused.top, "the paused line has a row of its own " .. at)
        local keeper, keeperBox = hit(c, c.bar.keeper), rect(c, c.bar.keeper)
        T.eq(keeperBox.bottom - keeperBox.top, 29, "ColoredProgressBar.xml:6")
        T.truthy(keeperBox.right - keeperBox.left >= 150, "room for its text " .. at)
        T.truthy(keeperBox.left > lantern.right and keeperBox.right <= band.right, at)
        T.truthy(keeper.top >= band.top and keeper.bottom <= band.bottom, at)
        T.truthy(apart(keeper, rect(c, c.win.compactButton)), "the button for compact mode has its own place " .. at)
        if wide then
          local rested, frameName = hit(c, c.bar.rested), line(c, c.bar.frameName, 12)
          T.truthy(apart(keeper, rested) and rested.top >= keeper.bottom, "the rested bar is under it " .. at)
          T.deepEq({ rested.left, rested.right }, { keeper.left, keeper.right })
          T.truthy(rested.bottom <= band.bottom, at)
          T.truthy(frameName.right < keeper.left and paused.right < keeper.left, "both lines end before the bars " .. at)
          T.eq((frameName.top + frameName.bottom) / 2, (name.top + name.bottom) / 2, "level with the water's name")
          T.truthy(frameName.right - name.left >= 164, "both names fit: about 83 and 75, and the space between")
        else
          T.truthy(keeper.top >= paused.bottom, "the bar is under both lines " .. at)
          T.eq(keeperBox.left, 100)
          T.truthy(paused.right > keeperBox.right - 5, "the whole row")
        end
      end
    end)
  end

  T.it("lies on Blizzard's stable band", function()
    local ground = shared.bar.ground
    T.eq(atlasOf(ground), "ui-stables-subheader-bg")
    T.eq(ground:GetParent(), shared.win.subheader)
    T.deepEq({ ground.__points[1][1], ground.__points[1][2] == shared.win.subheader }, { "ALL", true })
  end)

  T.it("on a client without that art: Blizzard's plain bars, as high as the others look, on the window's own ground", function()
    local c = client({ lacks = { "ColoredProgressBarTemplate", "ui-stables-subheader-bg", "InsetFrameTemplate3" } })
    shows(c)
    T.eq(c.bar.ground, nil)
    T.deepEq({ c.bar.well.Label:GetText(), c.bar.well.Count:GetText() }, { "Fish", "4/4" })
    resize(c, 520)
    local keeper, rested = rect(c, c.bar.keeper), rect(c, c.bar.rested)
    T.eq(c.bar.keeper:GetObjectType(), "StatusBar")
    T.truthy(apart(keeper, rested), "all of a plain bar is drawn")
    T.deepEq(hit(c, c.bar.keeper), keeper)
    T.eq(#c.ctl.errors, 0)
  end)
end)

T.describe("With the real tank behind it", function()
  T.it("catches, feeds, sweeps and buys", function()
    local c = client({ real = true })
    local game = c.ns.game
    local function look()
      for _ = 1, 4 do frame(c, 0.2) end
      return { c.bar.frameName:GetText(), c.bar.well.Count:GetText(), c.bar.coins.Count:GetText() }
    end
    resize(c, WIDE)
    T.deepEq(look(), { "Rain Barrel", "0/4", "0" })
    T.eq(c.bar.keeper.Text:GetText(), "Keeper 1 · 0 / 65")
    T.eq(c.bar.rested.Text:GetText(), "Rested 4.0 h")
    T.deepEq({ c.bar.buy:IsEnabled(), c.bar.feed:IsEnabled(), c.bar.sweep:IsEnabled() }, { false, false, false })
    c.ns.bus:Emit("CATCH_CONFIRMED", { itemID = 6291, qty = 1, mapID = 1429 })
    T.eq(look()[2], "1/4")
    T.truthy(c.bar.keeper.Text:GetText() ~= "Keeper 1 · 0 / 65", "the catch paid XP")
    game.db.aquarium.residents[1].fedUntil, game.db.clock.played = 0, 5 * 3600
    game.db.aquarium.chambers.brook.floor, game.db.wallet.glimmer = 40, 290
    c.ns.bus:Emit("LIVING_CHANGED")
    look()
    c.sounds = {}
    c.bar.feed:Click()
    c.bar.sweep:Click()
    T.deepEq(look(), { "Rain Barrel", "1/4", "330" })
    T.deepEq({ c.bar.buy:IsEnabled(), c.bar.feed:IsEnabled(), c.bar.sweep:IsEnabled() }, { true, false, false })
    c.bar.buy:Click()
    T.deepEq(look(), { "Banded Cask", "1/6", "30" })
    T.eq(c.bar.buy:GetText(), "Glass Tank  |cffff2020900|r " .. GLIMMER)
    T.deepEq(c.sounds, { CLICK, CLICK, COINS, CLICK, COINS })
    T.eq(#c.ctl.errors, 0)
  end)

  -- The sim gives a mote 8 seconds in the water after the one that sheds it (Sim/Motes.lua, flightSec).
  T.it("lights Sweep with the first frame after a mote has landed, and not before", function()
    local c = client({ real = true })
    c.ns.bus:Emit("CATCH_CONFIRMED", { itemID = 6291, qty = 1, mapID = 1429 })
    frame(c, 0.01)
    c.ns.game.db.aquarium.residents[1].acc = 3600000 - 1 -- its next second finishes a mote
    local lit = {}
    for second = 1, 9 do
      c.ns.Living.Step(1)
      frame(c, 0.01)
      lit[second] = c.bar.sweep:IsEnabled()
    end
    T.deepEq(lit, { false, false, false, false, false, false, false, false, true })
    c.sounds = {}
    c.bar.sweep:Click()
    frame(c, 0.01)
    T.deepEq({ c.sounds, c.bar.sweep:IsEnabled() }, { { CLICK, COINS }, false })
    T.eq(#c.ctl.errors, 0)
  end)
end)
