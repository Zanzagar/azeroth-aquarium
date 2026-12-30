-- UI/MoteView: what can be seen and clicked in the water (docs/design/brief.md#decided-blizzlike-ui-2026-12-01, by
-- docs/design/ui-style.md section 4, item 10, and rows 13 and 33), driven through the tank window on the stub client: by the
-- bus events and the view of docs/design/living-barrel.md, by frames, and by the mouse. Stub-verified only.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local STAR = 131010 -- Interface\Cooldown\star4 (docs/research/wow-assets.md:213)
local WIDTH, HEIGHT = 400, 300

-- What ns.Living.View() says of these fish, as living-barrel.md section 3 has it, over an empty floor. changes replaces
-- whole fields.
local function view(rows, changes)
  local v = { chamber = { id = "brook", name = "Brookwater", frame = "Rain Barrel", level = 1, capacity = 4 }, display = rows,
    reserve = { slots = 10, rows = {} }, released = {}, glimmer = 120, floor = { glimmer = 0, landed = 0, cap = 480, full = false },
    keeper = { level = 2, xp = 18, need = 92, total = 83, capped = false, next = { level = 3, reward = "a slot", rung = 2 } },
    rested = { centiHours = 400, max = 800, active = false }, fishing = false, hungry = 0, live = 12, fast = false }
  for key, value in pairs(changes or {}) do v[key] = value end
  return v
end

-- A logged-in client whose tank window is open, 400 by 300 of water at 100, 50 on a screen drawn at half its size. ns.Living
-- answers with c.view and notes the clicks on motes in c.clicks; c.cards, c.presence and c.sounds note the cards asked for,
-- the presence told to ns.Away and the sounds. The fish hold still. c.stars lists each star made in the water, c.made each
-- frame, and c.shines each of Blizzard's shines, with how often it was started and stopped.
local function client(opts)
  opts = opts or {}
  local env, ctl = W.new()
  local c = { env = env, ctl = ctl, clicks = {}, cards = {}, presence = {}, sounds = {}, stars = {}, made = {}, asked = 0,
    mouse = { 0, 0 }, view = view({}), shines = {} }
  ctl.api("PlaySound", function(kit) c.sounds[#c.sounds + 1] = kit end)
  ctl.api("InCombatLockdown", function() return c.fighting == true end) -- the Watch view opens only when both say so
  ctl.api("IsInInstance", function() return false, "none" end)
  ctl.api("GetCursorPosition", function() return c.mouse[1], c.mouse[2] end)
  ctl.api("C_XMLUtil.GetTemplateInfo", function(name) if name ~= opts.lacks then return {} end end)
  env.NORMAL_FONT_COLOR, env.HIGHLIGHT_FONT_COLOR = env.CreateColor(1, 0.82, 0), env.CreateColor(1, 1, 0.75)
  local create = env.CreateFrame
  env.CreateFrame = function(ftype, name, parent, template)
    local frame = create(ftype, name, parent, template)
    c.made[#c.made + 1] = { ftype = ftype, parent = parent, template = template, frame = frame }
    if template == "AnimatedShineTemplate" then
      local shine = { frame = frame, starts = 0, stops = 0 }
      c.shines[#c.shines + 1] = shine
      for method, count in pairs({ Start = "starts", Stop = "stops" }) do
        local run = frame[method]
        rawset(frame, method, function(...) shine[count] = shine[count] + 1 return run(...) end)
      end
    end
    local makeTexture = frame.CreateTexture
    rawset(frame, "CreateTexture", function(self, ...)
      local texture = makeTexture(self, ...)
      local setTexture = texture.SetTexture
      rawset(texture, "SetTexture", function(t, file)
        if file == STAR then c.stars[#c.stars + 1] = { star = t, on = self } end
        return setTexture(t, file)
      end)
      return texture
    end)
    return frame
  end
  local ns = W.loadAddon(env, nil, { AzerothAquariumDB = opts.account or { schema = 4, settings = { afk = "pause", sound = true } } })
  ns.TankBar = nil -- it asks for the view on its own account
  local sync = ns.Tank.Sync
  if opts.failsToDraw then ns.Tank.Sync = function() error("nothing drawn", 0) end end
  ctl.fire("ADDON_LOADED", "AzerothAquarium")
  ctl.fire("PLAYER_LOGIN")
  if opts.failsToDraw then
    T.eq(ctl.errors[1], "nothing drawn")
    ns.Tank.Sync, ctl.errors = sync, {}
  end
  c.ns, c.win, c.frame, c.layer = ns, ns.TankWindow, ns.TankWindow.frame, ns.TankWindow.layer
  if not opts.real then
    ns.Living.View = function()
      c.asked = c.asked + 1
      return c.view
    end
    ns.Living.Click = function(id)
      c.clicks[#c.clicks + 1] = id
      return true, 1
    end
    ns.tank.Step = function() end
  end
  ns.ResidentCard.Open = function(id) c.cards[#c.cards + 1] = id end
  ns.Away.Presence = function(kind) c.presence[#c.presence + 1] = kind end
  c.layer:SetSize(WIDTH, HEIGHT) -- the stub computes no layout
  for _, m in ipairs(c.made) do if m.ftype == "Frame" and m.parent == c.layer then c.water = m.frame end end
  rawset(c.water, "GetLeft", function() return 100 end)
  rawset(c.water, "GetBottom", function() return 50 end)
  rawset(c.water, "GetEffectiveScale", function() return 0.5 end)
  c.win:Show()
  c.sounds = {}
  return c
end

-- One frame of the window, sec long, or many in a row.
local function frame(c, sec, times)
  for _ = 1, times or 1 do c.frame:GetScript("OnUpdate")(c.frame, sec or 1 / 30) end
  T.eq(c.ctl.errors[1], nil)
end

-- The game goes on: these fish are in the tank, { id =, x =, y =, z = } and what else ns.Living says of one, and the view says
-- so. x and y are parts of the water, from its bottom left corner.
local function shows(c, fish, changes)
  local rows, drawn = {}, {}
  for i, one in ipairs(fish) do
    rows[i] = { id = one.id, item = one.item or 990000 + one.id, name = one.name, grade = one.grade or 3, w = one.w or 124,
      q = one.q or 1, mood = one.mood or "content", moodLeft = one.moodLeft, perHour = one.perHour or 30 }
    drawn[i] = { id = one.id, itemID = rows[i].item, style = "midwater", mood = rows[i].mood, grade = one.grade, sheen = one.sheen }
  end
  c.view = view(rows, changes)
  c.ns.tank:Sync(drawn, 4)
  for i, one in ipairs(fish) do
    local s = c.ns.tank.swimmers[i]
    s.x, s.y, s.z = one.x or s.x, one.y or s.y, one.z or s.z
  end
  c.ns.bus:Emit("LIVING_CHANGED")
end

-- Where the middle of something in the water is, from the water's bottom left corner. Its last anchor says.
local function at(thing)
  local point, _, corner, x, y = unpack(thing.__points[#thing.__points])
  T.truthy(point == "CENTER" and corner == "BOTTOMLEFT", "placed by its middle")
  return x, y
end

-- The mote buttons on screen, from left to right.
local function motes(c)
  local out = {}
  for _, m in ipairs(c.made) do
    if m.ftype == "Button" and m.parent == c.water and m.frame:IsVisible() then out[#out + 1] = m.frame end
  end
  table.sort(out, function(a, b) return (at(a)) < (at(b)) end)
  return out
end

-- The client's left click on a button, and the stars that lie on the floor: every star made on no button of its own, none of them
-- the courting glint, which is over the floor.
local function click(button, which) button:GetScript("OnClick")(button, which or "LeftButton", true) end
local function floor(c)
  local out = {}
  for _, s in ipairs(c.stars) do
    if s.on.__type ~= "Button" and s.star:IsVisible() and select(2, at(s.star)) < 20 then out[#out + 1] = s.star end
  end
  return out
end
-- The last arguments of a call that the stub only records.
local function last(thing, method)
  local args
  for _, call in ipairs(thing.__calls) do if call[1] == method then args = { unpack(call, 2) } end end
  return args
end
local GOLD, WHITE = { 1, 0.82, 0 }, { 1, 1, 0.75 } -- as this client has NORMAL_FONT_COLOR and HIGHLIGHT_FONT_COLOR
local function shed(c, list)
  for i, mote in ipairs(list) do list[i] = { id = mote[1], from = mote[2], value = mote[3] } end
  c.ns.bus:Emit("LIVING_MOTES", list)
end
-- Nothing is left in the water, nothing on the floor, and nobody has clicked, asked or heard anything.
local function clear(c)
  c.win:ExitWatch("slash")
  if c.over then c.water:GetScript("OnLeave")(c.water) end
  c.mouse, c.over = { 0, 0 }, false
  shows(c, {})
  frame(c, 2, 5)
  c.clicks, c.cards, c.presence, c.sounds, c.asked = {}, {}, {}, {}, 0
  return c
end

-- The mouse goes to this place in the water, in units from its bottom left corner. GetCursorPosition counts the screen's own
-- pixels, before any scale. press is a click there, which the client gives to the topmost frame that feels the mouse.
local function point(c, x, y)
  c.mouse = { (x + 100) * 0.5, (y + 50) * 0.5 }
  if not c.over then
    c.over = true
    c.water:GetScript("OnEnter")(c.water)
  end
end
local function press(c, x, y, which)
  point(c, x, y)
  c.water:GetScript("OnMouseDown")(c.water, which or "LeftButton")
end

-- A login takes 25 ms, so most tests share this one. Each says first which fish there are, and leaves no mote behind.
local shared = client()

T.describe("A mote (ui-style.md section 4, item 10)", function()
  T.it("starts at its fish and sinks to the floor in the flight time of Sim/Motes, where it lands", function()
    local c = shared
    shows(c, { { id = 1, x = 0.25, y = 0.5 }, { id = 2, x = 0.75, y = 0.9 } })
    c.ns.bus:Emit("LIVING_MOTES", { { id = 1, from = 2, value = 1 } })
    c.ns.tank.swimmers[2].x = 0.8
    frame(c, 0)
    T.eq(#motes(c), 1)
    local mote = motes(c)[1]
    local x, y = at(mote)
    T.deepEq({ x, y }, { 320, 270 }, "at the second fish, where that is now")
    c.ns.tank.swimmers[2].x = 0.1
    frame(c, 0.5, 8)
    local half = mote:GetHeight() / 2
    x, y = at(mote)
    T.eq(x, 320, "straight down, wherever its fish goes")
    T.near(y, (270 + half) / 2, 1e-6, "half the way after half the time")
    frame(c, 0.5, 7)
    T.eq(mote:IsVisible(), true)
    frame(c, 0.5)
    T.eq(#motes(c), 0, "landed after 8 s")
  end)

  -- Adapters/Ticker.lua brings no more than 5 s in one step, whatever a hitch or a loading screen took, and the sim lets a mote
  -- fall for 8 s from the second it is shed. So one that is shed as the hitch ends has all of its time, and an older one loses 5 s.
  T.it("falls on by as much as the sim does when a frame takes long", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.2, y = 0.5 }, { id = 2, x = 0.7, y = 0.5 } })
    shed(c, { { 101, 1, 1 } })
    frame(c, 0)
    shed(c, { { 102, 2, 1 } })
    frame(c, 60)
    T.eq(#motes(c), 2)
    T.eq(select(2, at(motes(c)[2])), 150, "the new one is at its fish")
    T.near(select(2, at(motes(c)[1])), 12 + (150 - 12) * 3 / 8, 1e-6)
    frame(c, 0.5, 6)
    T.eq(#motes(c), 1)
    frame(c, 0.5, 9)
    T.eq(#motes(c), 1)
    frame(c, 0.5)
    T.eq(#motes(c), 0)
  end)

  T.it("never rises, and stays whole in the smallest water", function()
    local c = clear(shared)
    c.layer:SetSize(310, 116)
    for id, place in ipairs({ { 0.03, 0.02 }, { 0.97, 0.98 }, { 0.5, 0.08 } }) do
      shows(c, { { id = 1, x = place[1], y = place[2] } })
      shed(c, { { 110 + id, 1, 5 } })
      local above
      for _ = 1, 8 do
        frame(c, 0.9)
        local x, y = at(motes(c)[1])
        local half = motes(c)[1]:GetHeight() / 2
        T.truthy(x >= half and x <= 310 - half and y >= half and y <= 116 - half, x .. ", " .. y)
        T.truthy(not above or y <= above, "never up")
        above = y
      end
      frame(c, 1)
    end
    c.layer:SetSize(WIDTH, HEIGHT)
  end)

  T.it("is Blizzard's gold glint on a button of 24 or more, larger with its value", function()
    local c = clear(shared)
    local fish = {}
    for id = 1, 5 do fish[id] = { id = id, x = id / 6, y = 0.5 } end
    shows(c, fish)
    shed(c, { { 1, 1, 1 }, { 2, 2, 2 }, { 3, 3, 3 }, { 4, 4, 4 }, { 5, 5, 5 } })
    frame(c, 0)
    local smaller = 0
    T.eq(#motes(c), 5)
    for value, mote in ipairs(motes(c)) do
      local w, h = mote:GetSize()
      T.truthy(w == h and w >= 24 and w > smaller, "value " .. value .. ": " .. w)
      smaller = w
    end
    local worn = 0
    for _, s in ipairs(c.stars) do
      if s.on.__type == "Button" and s.star:IsVisible() then
        worn = worn + 1
        T.eq(s.star.__points[1][2], s.on, "over its whole button")
        T.deepEq({ last(s.star, "SetBlendMode"), last(s.star, "SetVertexColor") }, { { "ADD" }, GOLD })
      end
    end
    T.eq(worn, 5)
  end)

  T.it("is taken by a click in flight, once, at once and in silence", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.2, y = 0.5 }, { id = 2, x = 0.7, y = 0.5 } }, { floor = { glimmer = 2, cap = 480 } })
    shed(c, { { 11, 1, 1 }, { 12, 2, 1 } })
    frame(c)
    local first = motes(c)[1]
    T.deepEq(last(first, "RegisterForClicks"), { "AnyDown" }, "as the button goes down")
    click(first)
    T.deepEq(c.clicks, { 11 })
    T.deepEq(c.presence, { "click" })
    T.eq(first:IsVisible(), false, "before the next frame")
    click(first)
    T.eq(#c.clicks, 1, "it is not there any more")
    click(motes(c)[1], "RightButton")
    T.deepEq(c.clicks, { 11, 12 }, "whichever button")
    T.deepEq({ #motes(c), #c.sounds }, { 0, 0 })
  end)

  T.it("cannot be taken after it has landed", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.5, y = 0.5 } }, { floor = { glimmer = 1, cap = 480 } })
    shed(c, { { 21, 1, 1 } })
    frame(c)
    local mote = motes(c)[1]
    frame(c, 1, 8)
    click(mote)
    T.deepEq(c.clicks, {})
  end)

  -- The bound on the frames: "pooled, at most 60 mote buttons; the oldest in flight is drawn as landed".
  T.it("has one of at most 60 buttons, and the oldest lies on the floor when there are more", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.5, y = 0.5 } }, { floor = { glimmer = 200, cap = 480 } })
    local many = {}
    for i = 1, 200 do many[i] = { 1000 + i, 1, 1 } end
    shed(c, many)
    frame(c)
    T.eq(#motes(c), 60)
    T.truthy(#floor(c) > 0, "the 140 others")
    local buttons = {}
    for _, m in ipairs(c.made) do if m.ftype == "Button" and m.parent == c.water then buttons[#buttons + 1] = m end end
    T.eq(#buttons, 60)
    for _, mote in ipairs(motes(c)) do click(mote) end
    table.sort(c.clicks)
    T.deepEq({ #c.clicks, c.clicks[1], c.clicks[60] }, { 60, 1141, 1200 }, "the newest are those in the water")
  end)
end)

T.describe("The floor", function()
  local function lies(c, glimmer, cap)
    shows(c, {}, { floor = { glimmer = glimmer, cap = cap or 480 } })
    frame(c)
    return #floor(c)
  end

  T.it("shows up to 40 glints for its Glimmer: one for the first, all on a full floor, fewer as it empties", function()
    local c = clear(shared)
    T.eq(lies(c, 480), 40)
    T.deepEq(last(floor(c)[1], "SetVertexColor"), GOLD, "Glimmer")
    local before = 40
    for _, glimmer in ipairs({ 360, 240, 120, 40, 10, 3, 1 }) do
      local n = lies(c, glimmer)
      T.truthy(n < before and n <= glimmer, glimmer .. " Glimmer: " .. n .. " glints")
      before = n
    end
    T.eq(before, 1)
    T.eq(lies(c, 0), 0, "swept")
    T.eq(lies(c, 2000), 40, "over what it holds, as after a fish has left")
    T.eq(lies(c, 3, 0), 3, "with no fish in the tank")
    for glimmer = 1, 5 do T.eq(lies(c, glimmer, 3256), glimmer, "the first motes each add one, however much it holds") end
  end)

  T.it("spreads them evenly over its whole width, and moves none when one more comes", function()
    local c, places = clear(shared), {}
    for n = 1, 40 do
      local xs = {}
      T.eq(lies(c, n, 0), n) -- without fish the floor holds nothing, so each Glimmer has its glint
      for i, glint in ipairs(floor(c)) do
        local x, y = at(glint)
        local half = glint:GetWidth() / 2
        T.truthy(x - half >= 0 and x + half <= WIDTH and y == half, "whole, on the ground")
        T.eq(places[i] or x, x, "where it lay")
        places[i], xs[i] = x, x
      end
      table.sort(xs)
      local widest, from = 0, 0
      for _, x in ipairs(xs) do widest, from = math.max(widest, x - from), x end
      T.truthy(math.max(widest, WIDTH - from) <= 2.2 * WIDTH / (n + 1), n .. " glints leave " .. widest)
    end
  end)

  T.it("holds a mote from when it has landed, and none that is still in the water", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.5, y = 0.9 } }, { floor = { glimmer = 3, cap = 480 } })
    shed(c, { { 31, 1, 2 } })
    frame(c)
    T.eq(#floor(c), 1)
    frame(c, 1, 8)
    T.eq(#floor(c), 3)
  end)

  T.it("fits the water when the window is resized", function()
    local c = clear(shared)
    lies(c, 480)
    c.layer:SetSize(1000, HEIGHT)
    frame(c)
    local right = 0
    for _, glint in ipairs(floor(c)) do right = math.max(right, (at(glint))) end
    c.layer:SetSize(WIDTH, HEIGHT)
    T.truthy(right > 900, "up to " .. right)
  end)
end)

T.describe("The water as time goes by", function()
  -- docs/design/idle-progression.md section 2.1, Pause the tank: "keeps its fish swimming and drops nothing".
  T.it("holds the motes in flight still while the tank is paused, and lets them fall on afterwards", function()
    local c = clear(shared)
    local fish = { { id = 1, x = 0.5, y = 0.5 } }
    shows(c, fish, { floor = { glimmer = 1, cap = 480 } })
    shed(c, { { 41, 1, 1 } })
    frame(c, 1, 3)
    local _, held = at(motes(c)[1])
    shows(c, fish, { floor = { glimmer = 1, cap = 480 }, paused = "away" })
    frame(c, 1, 20)
    T.deepEq({ #motes(c), #floor(c), select(2, at(motes(c)[1])) }, { 1, 0, held })
    click(motes(c)[1])
    T.deepEq(c.clicks, { 41 }, "it can still be taken")
    shed(c, { { 42, 1, 1 } })
    shows(c, fish, { floor = { glimmer = 1, cap = 480 } })
    frame(c, 1, 8)
    T.eq(#motes(c), 1)
    frame(c, 1)
    T.deepEq({ #motes(c), #floor(c) }, { 0, 1 })
  end)

  -- The sim lands a mote with the eighth step after the one that shed it, however long the frames between them took.
  T.it("settles a mote with the step in which the sim does, and only draws its way there by frames", function()
    local c = clear(shared)
    local Living = c.ns.Living
    local function height() return select(2, at(motes(c)[1])) end
    local function after(sec) return 12 + (150 - 12) * (1 - sec / 8) end
    for what, sec in pairs({ ["long frames"] = 1.4, ["short ones"] = 0.5 }) do
      shows(c, { { id = 1, x = 0.5, y = 0.5 } }, { floor = { glimmer = 1, cap = 480 } })
      shed(c, { { 43, 1, 1 } })
      Living.Step(0) -- the end of the step that shed it, which is none of its eight
      frame(c, 0)
      local above = 150
      for step = 1, 7 do
        for _ = 1, 4 do
          frame(c, sec / 4)
          T.truthy(height() <= above, what .. ": never up")
          above = height()
        end
        T.near(above, after(step - 1 + math.min(sec, 1)), 1e-6, what .. ", step " .. step)
        Living.Step(1)
      end
      frame(c, 30)
      T.eq(#motes(c), 1, what .. ": it can still be taken")
      Living.Step(1)
      T.eq(#motes(c), 0, what)
      frame(c, 0)
      T.eq(#floor(c), 1)
    end
  end)

  T.it("draws a step of several seconds at once", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.5, y = 0.5 } })
    shed(c, { { 45, 1, 1 } })
    c.ns.Living.Step(0)
    frame(c, 0)
    c.ns.Living.Step(5)
    frame(c, 0)
    T.near(select(2, at(motes(c)[1])), 12 + (150 - 12) * 3 / 8, 1e-6)
    c.ns.Living.Step(5)
    T.eq(#motes(c), 0)
  end)

  T.it("asks for the view when it has changed and once a second, never with each frame", function()
    local c = clear(shared)
    c.ns.bus:Emit("LIVING_CHANGED")
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c, 0.01, 50)
    T.eq(c.asked, 1)
    frame(c, 0.01, 52)
    T.eq(c.asked, 2)
  end)

  T.it("keeps what it showed when the view fails, says so once, and asks again a second later", function()
    local c = client()
    shows(c, {}, { floor = { glimmer = 480, cap = 480 } })
    frame(c)
    local good, tries = c.ns.Living.View, 0
    c.ns.Living.View = function()
      tries = tries + 1
      error("no view", 0)
    end
    c.ns.bus:Emit("LIVING_CHANGED")
    local update = c.frame:GetScript("OnUpdate")
    for _ = 1, 4 do update(c.frame, 0.3) end
    T.eq(tries, 1)
    update(c.frame, 0.3)
    T.eq(tries, 2)
    T.deepEq(c.ctl.errors, { "no view" })
    T.eq(#floor(c), 40)
    c.ns.Living.View, c.view = good, view({})
    for _ = 1, 3 do update(c.frame, 0.5) end
    T.eq(#floor(c), 0)
    T.eq(#c.ctl.errors, 1)
  end)
end)

T.describe("What moves in the water", function()
  T.it("goes on while the view fails", function()
    local c = client()
    shows(c, { { id = 1, x = 0.5, y = 0.5, sheen = "Gleam" } })
    shed(c, { { 44, 1, 1 } })
    frame(c, 0)
    c.ns.Living.View = function() error("no view", 0) end
    local update = c.frame:GetScript("OnUpdate")
    for _ = 1, 2 do update(c.frame, 1) end
    T.near(select(2, at(motes(c)[1])), 12 + (150 - 12) * 6 / 8, 1e-6)
    T.eq(c.shines[1].stops, 1, "the shine had its 1.5 s")
    T.deepEq(c.ctl.errors, { "no view" })
  end)
end)

T.describe("A closed window", function()
  T.it("costs no frame work: nothing is made, asked or drawn for a mote", function()
    local c = clear(client())
    shows(c, { { id = 1, x = 0.5, y = 0.5 } })
    frame(c)
    c.frame:Hide()
    local made, stars = #c.made, #c.stars
    c.asked = 0
    for i = 1, 100 do shed(c, { { i, 1, 1 } }) c.ns.bus:Emit("LIVING_CHANGED") end
    T.deepEq({ #c.made - made, #c.stars - stars, c.asked }, { 0, 0, 0 })
  end)

  T.it("opens over the floor that the view gives, with no mote from before", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.5, y = 0.9 } }, { floor = { glimmer = 1, cap = 480 } })
    shed(c, { { 51, 1, 1 } })
    frame(c)
    T.eq(#motes(c), 1)
    c.frame:Hide()
    T.eq(#motes(c), 0)
    shed(c, { { 52, 1, 1 } })
    shows(c, { { id = 1, x = 0.5, y = 0.9 } }, { floor = { glimmer = 480, cap = 480 } })
    c.frame:Show()
    frame(c)
    T.deepEq({ #motes(c), #floor(c) }, { 0, 40 })
  end)

  T.it("looks anew as it opens, whether it was told of a change or not", function()
    local c = clear(shared)
    shows(c, {})
    frame(c)
    c.frame:Hide()
    c.view = view({}, { floor = { glimmer = 480, cap = 480 } })
    c.frame:Show()
    frame(c)
    T.eq(#floor(c), 40)
  end)

  -- Alt-Z and films hide the whole interface, and the window stays open.
  T.it("is one that hides with the whole interface too", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.5, y = 0.9 } })
    c.env.UIParent.__shown = false
    shed(c, { { 61, 1, 1 } })
    c.env.UIParent.__shown = true
    frame(c)
    T.eq(#motes(c), 0)
  end)
end)

T.describe("The Watch view", function()
  T.it("shows none of this, and the window has the floor again afterwards", function()
    local c = clear(shared)
    local fish, full = { { id = 1, x = 0.5, y = 0.9 } }, { floor = { glimmer = 480, cap = 480 } }
    shows(c, fish, full)
    shed(c, { { 71, 1, 1 } })
    frame(c)
    T.deepEq({ #motes(c), #floor(c) }, { 1, 40 })
    local mote = motes(c)[1]
    T.eq(c.win:EnterWatch("slash"), true)
    T.eq(c.water:IsVisible(), false, "at once")
    click(mote)
    T.deepEq(c.clicks, {})
    frame(c)
    shed(c, { { 72, 1, 1 } })
    c.asked = 0
    shows(c, fish, full)
    frame(c, 1, 2)
    T.deepEq({ #motes(c), #floor(c), c.asked }, { 0, 0, 0 })
    T.eq(c.water:IsVisible(), false, "a click there is the window's")
    c.win:ExitWatch("slash")
    frame(c)
    T.deepEq({ #motes(c), #floor(c) }, { 0, 40 })
    c.win:EnterWatch("slash")
    shed(c, { { 73, 1, 1 } })
    frame(c)
    c.win:ExitWatch("slash")
    shed(c, { { 74, 1, 1 } })
    frame(c)
    T.eq(#motes(c), 1, "what comes as the view closes is seen to fall")
    click(motes(c)[1])
    T.deepEq(c.clicks, { 74 })
  end)

  T.it("changes nothing in the water when it is refused", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.5, y = 0.9 } })
    shed(c, { { 75, 1, 1 } })
    frame(c)
    c.fighting = true
    T.eq(c.win:EnterWatch("slash"), false)
    c.fighting = false
    T.eq(#motes(c), 1)
  end)
end)

T.describe("A click on the water", function()
  T.it("opens the card of the fish under it, and is presence wherever it falls", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.25, y = 0.5, z = 1 }, { id = 2, x = 0.75, y = 0.5, z = 1 } })
    frame(c)
    T.deepEq(last(c.water, "EnableMouse"), { true }, "it feels the mouse")
    press(c, 310, 140)
    T.deepEq({ c.cards, c.presence }, { { 2 }, { "click" } })
    press(c, 200, 150)
    T.deepEq({ #c.cards, #c.presence }, { 1, 2 }, "empty water")
    press(c, 300, 150, "RightButton")
    T.deepEq({ #c.cards, #c.presence }, { 1, 3 }, "the right button")
    T.eq(#c.sounds, 0)
  end)

  T.it("hits a fish as far as it is drawn: larger near the glass, larger with its grade", function()
    local c = clear(shared)
    -- A tenth of the water's height at its far side and 0.16 at the glass, and half as much again for a Lunker.
    shows(c, { { id = 1, x = 0.2, y = 0.5, z = 1 }, { id = 2, x = 0.5, y = 0.5, z = 0 }, { id = 3, x = 0.8, y = 0.5, z = 1, grade = 7 } })
    frame(c)
    for id, half in ipairs({ 15, 24, 22 }) do
      local x = ({ 80, 200, 320 })[id]
      for _, by in ipairs({ { half - 1, 0 }, { 1 - half, 0 }, { 0, half - 1 }, { 0, 1 - half } }) do
        c.cards = {}
        press(c, x + by[1], 150 + by[2])
        T.deepEq(c.cards, { id })
      end
      for _, by in ipairs({ { half + 2, 0 }, { -2 - half, 0 }, { 0, half + 2 }, { 0, -2 - half } }) do
        c.cards = {}
        press(c, x + by[1], 150 + by[2])
        T.deepEq(c.cards, {}, "beside fish " .. id)
      end
    end
  end)

  T.it("takes the front one of two that overlap, as they are drawn, and the nearer of two as far back as each other", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.5, y = 0.5, z = 0.9 }, { id = 2, x = 0.52, y = 0.5, z = 0.1 }, { id = 3, x = 0.5, y = 0.5, z = 0.8 } })
    frame(c)
    local levels = {}
    for id = 1, 3 do levels[id] = last(c.win.sprites[id], "SetDrawLayer")[2] end
    T.truthy(levels[1] < levels[3] and levels[3] < levels[2], "each over those behind it")
    press(c, 200, 150)
    shows(c, { { id = 1, x = 0.5, y = 0.5, z = 0.5 }, { id = 2, x = 0.53, y = 0.5, z = 0.5 } })
    frame(c)
    press(c, 211, 150)
    press(c, 201, 150)
    T.deepEq(c.cards, { 2, 2, 1 })
  end)

  -- A client whose models load at once, in this look and with room for this many of them.
  local lifelike
  local function withModels(mode, cap)
    if not lifelike then
      lifelike = client()
      for _, a in pairs(lifelike.ns.Visuals.ARCHETYPES) do
        for _, id in ipairs(a.displayIDs) do lifelike.ctl.displayToFile[id] = 990000 + id end
      end
    end
    clear(lifelike)
    lifelike.win:SetRenderMode(mode)
    lifelike.win:SetModelCap(cap or 12)
    return lifelike
  end

  T.it("hits a fish that its model draws, as wide as its body", function()
    local c = withModels("scene")
    local item, scale = 990000, 1
    while scale == 1 do
      item = item + 1
      scale = c.ns.Visuals.Resolve({ itemID = item }).scale
    end
    for _, mode in ipairs({ "scene", "models" }) do
      c.win:SetRenderMode(mode)
      shows(c, { { id = 1, item = item, x = 0.5, y = 0.5, z = 1 } })
      frame(c, 0, 2)
      T.eq(next(c.win.sprites), nil, "no sprite")
      local half = 15 * scale
      c.cards = {}
      press(c, 200 + half - 1, 150)
      press(c, 200 + half + 1, 150)
      T.deepEq(c.cards, { 1 }, mode)
    end
  end)

  -- Every model lies over every sprite: the scene and the models are frames on the layer whose textures the sprites are.
  T.it("takes a fish that its model draws before one that is a sprite, over which it lies", function()
    local c = withModels("models", 1)
    shows(c, { { id = 1, x = 0.5, y = 0.5, z = 1 }, { id = 2, x = 0.5, y = 0.5, z = 0 } })
    frame(c, 0, 2)
    T.truthy(c.win.sprites[2] and not c.win.sprites[1])
    press(c, 200, 150)
    T.deepEq(c.cards, { 1 })
  end)

  -- The client can learn an item's quality late, and by it a fish has another body. The renderer keeps the one it has.
  T.it("goes by the body that is drawn, not by one the fish would have now", function()
    local c = withModels("models")
    shows(c, { { id = 1, x = 0.5, y = 0.5, z = 1 } })
    frame(c, 0, 2)
    local fish = c.ns.tank.swimmers[1]
    local drawn = c.ns.Visuals.Resolve(fish).scale
    for quality = 0, 5 do
      fish.quality = quality
      if c.ns.Visuals.Resolve(fish).scale > drawn then break end
    end
    T.truthy(c.ns.Visuals.Resolve(fish).scale > drawn, "a larger body by now")
    press(c, 200 + 15 * drawn - 1, 150)
    press(c, 200 + 15 * drawn + 1, 150)
    T.deepEq(c.cards, { 1 })
  end)

  T.it("opens nothing while there is no card to open", function()
    local c = clear(shared)
    local open = c.ns.ResidentCard.Open
    shows(c, { { id = 1, x = 0.5, y = 0.5 } })
    frame(c)
    for _, card in ipairs({ {}, false }) do
      c.ns.ResidentCard = card or nil
      press(c, 200, 150)
    end
    c.ns.ResidentCard = { Open = open }
    T.deepEq({ #c.cards, #c.presence, #c.ctl.errors }, { 0, 2, 0 })
  end)

  -- docs/design/ui-style.md section 4, item 5: fish, then motes, then Blizzard's shadow over the whole well.
  T.it("meets a mote before a fish: motes lie over the water, which lies over every model, all under the well's shadow", function()
    local c = withModels("scene")
    shows(c, { { id = 1, x = 0.5, y = 0.5 } })
    shed(c, { { 81, 1, 1 } })
    frame(c)
    local scene, shadow
    for _, m in ipairs(c.made) do
      if m.ftype == "ModelScene" then scene = m.frame end
      if m.template == "ShadowOverlayTemplate" then shadow = m.frame end
    end
    local mote = motes(c)[1]
    T.truthy(scene:GetFrameLevel() < c.water:GetFrameLevel(), "the scene under the water")
    T.truthy(c.water:GetFrameLevel() < mote:GetFrameLevel(), "the water under the mote")
    T.truthy(mote:GetFrameLevel() < shadow:GetFrameLevel(), "the mote under the shadow")
    click(mote)
    T.deepEq({ c.clicks, c.cards }, { { 81 }, {} })
  end)
end)

-- What our tooltip says, one line each with its colour in front when it has one of its own, or nothing when it does not show;
-- and the frame it stands beside.
local LINES = { GameTooltip_SetTitle = "title", GameTooltip_AddNormalLine = "normal", GameTooltip_AddHighlightLine = "white",
  GameTooltip_AddColoredLine = "coloured", GameTooltip_AddInstructionLine = "green" }
local function says(c)
  local tip, lines, owner
  for _, m in ipairs(c.made) do if m.template == "GameTooltipTemplate" then tip = m.frame end end
  if not tip or not tip:IsShown() then return {} end
  for _, call in ipairs(tip.__calls) do
    if call[1] == "SetOwner" then lines, owner = {}, call[2] end
    if call[1] == "GameTooltip_SetTitle" or call[1] == "ClearLines" then lines = {} end -- SharedTooltipTemplates.lua:128-131
    if LINES[call[1]] then
      local color = type(call[3]) == "table" and (" %.2f %.2f %.2f"):format(call[3]:GetRGB()) or ""
      lines[#lines + 1] = LINES[call[1]] .. color .. ": " .. call[2]
    end
  end
  return lines, owner
end

T.describe("A fish under the mouse", function()
  local function blue(c) return ("%.2f %.2f %.2f"):format(c.ns.Kit.QualityColor(3)) end

  T.it("says what it is, how it feels, what it makes and that it has a card", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.5, y = 0.5, name = "Bubbles", q = 3, grade = 4, w = 124, mood = "content", moodLeft = 759,
      perHour = 1234.6 } })
    frame(c)
    T.deepEq(says(c), {}, "no mouse, no words")
    point(c, 200, 150)
    frame(c)
    local lines, owner = says(c)
    T.deepEq(lines, { "title " .. blue(c) .. ": Bubbles", "coloured " .. blue(c) .. ": Rare", "white: Hefty · 1.24 lb (rolled)",
      "normal: Content · 12 min left", "normal: 1,235 Glimmer per hour", "green: Click for its card" })
    T.deepEq({ at(owner) }, { 200, 150 }, "beside the fish")
    T.deepEq({ owner:GetSize() }, { c.win.sprites[1]:GetSize() })
    T.deepEq({ #c.presence, #c.sounds }, { 0, 0 })
  end)

  T.it("has the species' name without one of its own, and a sulk no end", function()
    local c = clear(shared)
    shows(c, { { id = 1, item = 6291, x = 0.5, y = 0.5, mood = "sulking", perHour = 7.5 } })
    point(c, 200, 150)
    frame(c)
    local lines = says(c)
    T.deepEq({ lines[1]:match(": (.*)"), lines[4] }, { "Raw Brilliant Smallfish", "normal: Sulking" })
  end)

  T.it("promises no card before there is one", function()
    local c = clear(shared)
    local card = c.ns.ResidentCard
    c.ns.ResidentCard = {}
    shows(c, { { id = 1, x = 0.5, y = 0.5, moodLeft = 60 } })
    point(c, 200, 150)
    frame(c)
    local lines = says(c)
    c.ns.ResidentCard = card
    T.eq(lines[#lines], "normal: 30 Glimmer per hour")
  end)

  T.it("is told as the fish and the mouse go: another one, none, and what has changed", function()
    local c = clear(shared)
    local fish = { { id = 1, x = 0.25, y = 0.5, z = 1, name = "Bream" }, { id = 2, x = 0.75, y = 0.5, z = 1, name = "Eel" } }
    local function title()
      frame(c)
      local lines = says(c)
      return lines[1] and lines[1]:match(": (.*)")
    end
    shows(c, fish)
    point(c, 100, 150)
    T.eq(title(), "Bream")
    point(c, 300, 150)
    T.eq(title(), "Eel")
    c.ns.tank.swimmers[2].x = 0.5
    T.eq(title(), nil, "it has swum away")
    c.ns.tank.swimmers[1].x = 0.76
    T.eq(title(), "Bream", "and another came")
    T.eq((at(select(2, says(c)))), 304, "beside it")
    c.ns.tank.swimmers[1].x = 0.74
    T.eq(title(), "Bream")
    T.eq((at(select(2, says(c)))), 296, "the words go along with it")
    fish[1].x, fish[1].mood, fish[1].moodLeft = 0.75, "peckish", 300
    fish[2].x = 0.1
    shows(c, fish)
    frame(c)
    T.eq((says(c))[4], "normal: Peckish · 5 min left")
    c.water:GetScript("OnLeave")(c.water)
    c.over = false
    T.eq(title(), nil, "the mouse has gone")
  end)

  T.it("is told once and then once a second, not with each frame", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.5, y = 0.5 } })
    point(c, 200, 150)
    frame(c, 0.01)
    local tip = c.env.AzerothAquariumTooltip
    local calls = #tip.__calls
    frame(c, 0.01, 50)
    T.eq(#tip.__calls, calls)
    frame(c, 0.01, 52)
    T.truthy(#tip.__calls > calls)
  end)

  -- docs/design/ui-style.md section 6: the player can give a quality a colour of his own. UI/Kit.lua hears of it.
  T.it("takes the new colour of its quality while the mouse rests on it, and a closed tank asks for nothing", function()
    local c = clear(shared)
    local manager, colour = c.env.ColorManager, { r = 0, g = 0.5, b = 1 }
    c.ctl.api("ColorManager.GetColorDataForItemQuality", function() return colour end)
    shows(c, { { id = 1, x = 0.5, y = 0.5, name = "Bubbles", q = 3 } })
    point(c, 200, 150)
    frame(c)
    colour = { r = 1, g = 0.25, b = 0 }
    frame(c)
    T.eq(says(c)[1], "title 0.00 0.50 1.00: Bubbles", "nothing has told it yet")
    c.ctl.fire("COLOR_OVERRIDE_UPDATED", 3)
    c.ctl.advance(0)
    frame(c)
    T.eq(says(c)[1], "title 1.00 0.25 0.00: Bubbles")
    c.frame:Hide()
    c.asked = 0
    c.ctl.fire("COLOR_OVERRIDES_RESET")
    c.ctl.advance(0)
    T.eq(c.asked, 0)
    T.deepEq(says(c), {})
    c.frame:Show()
    c.env.ColorManager = manager
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("tells nothing once the window has closed, or the Watch view is up", function()
    local c = clear(shared)
    for _, close in ipairs({ function() c.frame:Hide() end, function() c.win:EnterWatch("slash") frame(c) end }) do
      shows(c, { { id = 1, x = 0.5, y = 0.5 } })
      point(c, 200, 150)
      frame(c)
      T.truthy(#says(c) > 0)
      close()
      T.deepEq(says(c), {})
      c.win:ExitWatch("slash")
      c.frame:Show()
      frame(c)
      T.deepEq(says(c), {}, "until the mouse comes again")
      c.over = false
    end
  end)

  T.it("tells nothing while the client does not say where the mouse is", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.5, y = 0.5 } })
    c.water:GetScript("OnEnter")(c.water)
    c.over, c.mouse = true, {}
    frame(c)
    T.deepEq(says(c), {})
    c.water:GetScript("OnMouseDown")(c.water, "LeftButton")
    T.eq(#c.cards, 0)
  end)
end)

-- docs/design/gdd.md:428, :645 and :923: the glint shows in R1, and spawning waits for R5.
T.describe("A pair that courts", function()
  local function glint(c)
    local found
    for _, s in ipairs(c.stars) do
      if s.on == c.water and s.star:IsVisible() then
        T.eq(found, nil, "one glint")
        found = s.star
      end
    end
    return found
  end
  local fish = { { id = 1, x = 0.2, y = 0.4, z = 1 }, { id = 2, x = 0.9, y = 0.1, z = 1 }, { id = 3, x = 0.6, y = 0.8, z = 1 } }

  T.it("has one soft glint between the two, which goes along with them until it ends", function()
    local c = clear(shared)
    shows(c, fish)
    frame(c)
    T.eq(glint(c), nil)
    shows(c, fish, { courting = { 1, 3 } })
    frame(c)
    local star = glint(c)
    T.near((at(star)), 160, 1e-6)
    T.near(select(2, at(star)), 180, 1e-6)
    T.truthy(star:GetAlpha() < 1 and star:GetAlpha() > 0.3, "soft")
    T.deepEq({ last(star, "SetBlendMode"), last(star, "SetVertexColor") }, { { "ADD" }, WHITE }, "gold is Glimmer")
    c.ns.tank.swimmers[3].x = 0.8
    frame(c)
    T.near((at(star)), 200, 1e-6)
    T.eq(glint(c), star)
    shows(c, fish, { courting = { 1, 9 } })
    frame(c)
    T.eq(glint(c), nil, "one of them does not swim here")
    shows(c, fish, { courting = { 1, 3 } })
    frame(c)
    T.truthy(glint(c))
    shows(c, fish)
    frame(c)
    T.eq(glint(c), nil)
  end)

  T.it("says so under the mouse, before a fish does, and a click there still means the fish", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.5, y = 0.5 }, { id = 2, x = 0.51, y = 0.5 } }, { courting = { 1, 2 } })
    point(c, 201, 151)
    frame(c)
    local lines, owner = says(c)
    T.deepEq(lines, { "normal: They are courting. Spawning arrives with R5." })
    T.near((at(owner)), 202, 1e-6, "beside the glint")
    press(c, 201, 151)
    T.eq(#c.cards, 1)
    point(c, 216, 150)
    frame(c)
    T.truthy(#says(c) > 1, "the fish, clear of the glint")
    shows(c, { { id = 1, x = 0.2, y = 0.5 }, { id = 2, x = 0.8, y = 0.5 } }, { courting = { 1, 2 } })
    for _, by in ipairs({ { 0, 0, 1 }, { 11, 11, 1 }, { 13, 0, 0 }, { 0, 13, 0 }, { -13, 0, 0 }, { 0, -13, 0 } }) do
      point(c, 200 + by[1], 150 + by[2])
      frame(c)
      T.eq(#says(c), by[3], by[1] .. ", " .. by[2])
    end
    point(c, 200, 150)
    frame(c)
    T.eq(#says(c), 1)
    shows(c, { { id = 1, x = 0.2, y = 0.5 }, { id = 2, x = 0.8, y = 0.5 } })
    frame(c)
    T.eq(#says(c), 0, "nor once it has ended")
  end)
end)

-- docs/design/ui-style.md row 33 and section 5: "New resident | AnimatedShineTemplate, once | none", and no animation of the
-- interface over 1.5 s.
T.describe("A new resident", function()
  -- How many of Blizzard's shines run, and all the starts there were.
  local function shining(c)
    local running, starts = {}, 0
    for _, s in ipairs(c.shines) do
      if s.frame:IsVisible() and s.frame.Shine1:IsShown() then running[#running + 1] = s.frame end
      starts = starts + s.starts
    end
    return running, starts
  end
  local old = { id = 1, x = 0.2, y = 0.3, z = 1 }
  -- A tank where one fish has lived for a while, and how many shines there have been.
  local quiet = client()
  local function settled()
    clear(quiet)
    shows(quiet, { old })
    frame(quiet, 0.1, 20)
    T.eq(#shining(quiet), 0)
    return quiet, select(2, shining(quiet))
  end

  T.it("shines once while it swims down from the surface, in silence, and for 1.5 s at most", function()
    local c, before = settled()
    local still = c.ns.tank.Step
    c.ns.tank.Step = nil -- it swims
    shows(c, { old, { id = 2, z = 1 } })
    frame(c, 0)
    local running, starts = shining(c)
    T.deepEq({ #running, starts }, { 1, before + 1 })
    local shine, fish = running[1], c.ns.tank.swimmers[2]
    T.near(select(2, at(shine)), 0.95 * HEIGHT, 1e-6, "at the surface")
    T.eq(shine:GetWidth(), c.win.sprites[2]:GetWidth())
    frame(c, 0.1, 14)
    T.eq(#shining(c), 1)
    T.deepEq({ at(shine) }, { fish.x * WIDTH, fish.y * HEIGHT }, "it follows the fish")
    T.truthy(fish.y < 0.95, "down")
    frame(c, 0.1)
    T.eq(#shining(c), 0)
    for _, s in ipairs(c.shines) do T.eq(s.stops, s.starts, "stopped, not only hidden") end
    c.ns.bus:Emit("LIVING_CHANGED")
    frame(c, 0.1, 30)
    c.ns.tank.Step = still
    T.eq(select(2, shining(c)), before + 1)
    T.eq(#c.sounds, 0)
  end)

  T.it("is none that was there at login", function()
    local saved = client({ real = true })
    for i = 1, 3 do
      saved.ns.bus:Emit("CATCH_CONFIRMED", { itemID = 6291, name = "Raw Brilliant Smallfish", quality = 1, qty = 1, slot = i })
    end
    frame(saved)
    T.eq(#shining(saved), 3, "three just caught")
    local c = client({ real = true, account = saved.ns.db })
    T.eq(#c.ns.tank.swimmers, 3)
    frame(c)
    T.eq(select(2, shining(c)), 0)
    c.ns.bus:Emit("CATCH_CONFIRMED", { itemID = 6291, name = "Raw Brilliant Smallfish", quality = 1, qty = 1, slot = 1 })
    frame(c)
    T.eq(#shining(c), 1, "the fourth")
  end)

  -- A closed window draws no frame, so a fish caught meanwhile only swims down when it opens.
  T.it("shines when the window opens, if it came while that was closed", function()
    local c, starts = settled()
    c.frame:Hide()
    shows(c, { old, { id = 2 } })
    T.eq(select(2, shining(c)), starts)
    c.frame:Show()
    frame(c, 0.1)
    T.eq(#shining(c), 1)
    c.frame:Hide()
    c.frame:Show()
    frame(c, 0.1)
    T.eq(#shining(c), 0, "a closed window ends it")
  end)

  T.it("shines again when it went to the Reserve and came back while the window was closed, for it swims down again", function()
    local c = settled()
    shows(c, { old, { id = 2 } })
    frame(c, 0.1, 20)
    c.frame:Hide()
    shows(c, { old })
    shows(c, { old, { id = 2 } })
    c.frame:Show()
    frame(c, 0.1)
    T.eq(#shining(c), 1)
  end)

  T.it("shines for its whole time from the first frame that shows it, however long that one took", function()
    local c = settled()
    shows(c, { old, { id = 2, x = 0.7, y = 0.4 } })
    frame(c, 5)
    T.eq(#shining(c), 1)
    T.deepEq({ at(shining(c)[1]) }, { 280, 120 }, "on its fish")
    frame(c, 0.1, 14)
    T.eq(#shining(c), 1)
    frame(c, 0.1)
    T.eq(#shining(c), 0)
  end)

  T.it("does not shine in the Watch view, nor after it", function()
    local c, starts = settled()
    c.win:EnterWatch("slash")
    frame(c)
    shows(c, { old, { id = 2 } })
    frame(c, 0.1, 5)
    c.win:ExitWatch("slash")
    frame(c)
    T.eq(select(2, shining(c)), starts)
  end)

  T.it("takes its shine with it when it leaves, and shines again when it comes back", function()
    local c = settled()
    for _ = 1, 3 do
      shows(c, { old, { id = 2 }, { id = 3 } })
      frame(c, 0.1)
      T.eq(#shining(c), 2)
      shows(c, { old })
      frame(c, 0.1)
      T.eq(#shining(c), 0)
    end
    T.eq(#c.shines, 2, "pooled")
  end)

  T.it("comes without a shine to a client that lacks Blizzard's", function()
    local c = client({ lacks = "AnimatedShineTemplate" })
    frame(c)
    shows(c, { old })
    frame(c, 0.1, 5)
    T.eq(#c.shines, 0)
  end)
end)

T.describe("The water on the running sim", function()
  local function smallfish(c, slot)
    c.ns.bus:Emit("CATCH_CONFIRMED", { itemID = 6291, name = "Raw Brilliant Smallfish", quality = 1, qty = 1, slot = slot })
  end

  T.it("lets the motes of saved fish fall, pays a click half as much again, and has the rest swept from its floor", function()
    local c = client({ real = true })
    c.ns.Living.Pause(nil)
    for slot = 1, 3 do smallfish(c, slot) end
    local start = c.ns.Living.View().glimmer
    local taken = 0
    for _ = 1, 300 do
      c.ns.Living.Step(1)
      frame(c, 1)
      if motes(c)[1] and taken < 2 then
        taken = taken + 1
        click(motes(c)[1])
        T.eq(c.ns.game.db.aquarium.chambers.brook.part, taken == 1 and 10 or 0, "twentieths after click " .. taken)
      end
    end
    local now = c.ns.Living.View()
    T.eq(taken, 2)
    T.eq(now.glimmer, start + 3, "two motes of 1 Glimmer pay 3 (K37)")
    T.truthy(now.floor.glimmer > 0)
    local flying = #motes(c)
    T.truthy(#floor(c) > 0 and #floor(c) <= now.floor.glimmer - flying)
    for _ = 1, 8 do frame(c, 1) end
    c.ns.Living.Step(1)
    T.eq(c.ns.Living.Sweep(), true)
    frame(c)
    T.eq(#floor(c), c.ns.Living.View().floor.glimmer - #motes(c), "bare but for what still falls")
  end)

  -- Has this fish finish a mote in the nth of its next seconds.
  local function finish(c, id, n)
    local row = c.ns.Living.View().display[id]
    c.ns.game.db.aquarium.residents[id].acc = 3600000 - math.floor((n - 0.5) * row.perHour * 1000)
  end
  local function falling(c)
    local on = c.ns.Living.View().floor
    return on.glimmer - on.landed
  end

  -- After a hitch one step brings up to 5 s (Adapters/Ticker.lua), and a mote can be shed in any of them. The sim gives it 8 more.
  T.it("has a mote that was shed early in a long step where the sim has it, and no longer than the sim does", function()
    local c = client({ real = true })
    c.ns.Living.Pause(nil)
    smallfish(c, 1)
    for _, two in ipairs({ { 1, 1 }, { 2, 1 }, { 5, 5 }, { 5, 3 }, { 5, 1 } }) do
      local step, shedIn = two[1], two[2]
      local gone, what = step - shedIn, "second " .. shedIn .. " of a step of " .. step
      finish(c, 1, shedIn)
      c.ns.Living.Step(step)
      c.ns.tank.swimmers[1].y = 0.5
      frame(c, 0)
      T.eq(#motes(c), 1, what)
      T.near(select(2, at(motes(c)[1])), 12 + (150 - 12) * (1 - gone / 8), 1e-6, what)
      for second = gone + 1, 8 do
        T.eq(#motes(c) .. " " .. falling(c), "1 1", what .. ", after " .. second - 1)
        c.ns.Living.Step(1)
        frame(c, 0)
      end
      T.eq(#motes(c) .. " " .. falling(c), "0 0", what)
    end
  end)

  -- The view says how much still falls, a click what it pays. Seeded, so it is the same run each time: a fight stops the tank
  -- between two steps, a hitch makes one longer, and a frame takes what it takes. Each of these motes is worth 1.
  T.it("shows just the motes that can still be taken, through fights, hitches and frames of any length", function()
    local c, random = client({ real = true }), shared.ns.Motion.newRng(7)
    c.ns.Living.Pause(nil)
    for slot = 1, 4 do smallfish(c, slot) end
    local fight, taken, seen, long = 0, 0, 0, 0
    for _ = 1, 150 do
      for _ = 1, 3 do frame(c, 0.1 + 0.4 * random()) end
      if fight > 0 then fight = fight - 1 elseif random() < 0.1 then fight = 3 end
      c.ns.Living.Pause(fight > 0 and "restricted" or nil)
      if fight == 0 then
        local step = random() < 0.2 and 2 + math.floor(4 * random()) or 1
        if random() < 0.4 then finish(c, 1 + math.floor(4 * random()), 1 + math.floor(step * random())) end
        c.ns.Living.Step(step)
        if step > 1 then long = long + 1 end
      end
      frame(c, 0)
      T.eq(#motes(c), falling(c))
      seen = seen + #motes(c)
      if motes(c)[1] and random() < 0.1 then
        local before, flying = c.ns.Living.View().glimmer, falling(c)
        click(motes(c)[1])
        taken = taken + 1
        T.truthy(c.ns.Living.View().glimmer > before, "paid")
        T.eq(falling(c), flying - 1)
      end
    end
    T.truthy(taken > 5 and seen > 100 and long > 10, taken .. " taken, " .. seen .. " seen, " .. long .. " long steps")
  end)

  -- A dungeon's loading screen closes the window, and there the sim's seconds stand still: a mote in flight would never land.
  T.it("has on its floor what was falling as it closed, and what was shed meanwhile, so that Sweep takes all that is seen", function()
    local c = client({ real = true })
    c.ns.Living.Pause(nil)
    smallfish(c, 1)
    finish(c, 1, 1)
    c.ns.Living.Step(1)
    frame(c, 0)
    T.eq(#motes(c) .. " " .. falling(c), "1 1")
    c.win:Hide()
    T.eq(falling(c), 0, "closed")
    c.ns.Living.Pause("instance")
    c.win:Show()
    frame(c, 0)
    T.deepEq({ #motes(c), #floor(c), falling(c) }, { 0, 1, 0 })
    c.win:Hide()
    c.ns.Living.Pause(nil)
    finish(c, 1, 1)
    c.ns.Living.Step(1)
    T.eq(falling(c), 0, "shed behind a closed window")
    c.win:Show()
    frame(c, 0)
    T.deepEq({ #motes(c), #floor(c) }, { 0, 2 })
    finish(c, 1, 1)
    c.ns.Living.Step(1)
    frame(c, 0)
    T.eq(falling(c), 1)
    T.eq(c.win:EnterWatch("slash"), true)
    T.eq(falling(c), 0, "behind the Watch view")
    local before = c.ns.Living.View().glimmer
    T.eq(c.ns.Living.Sweep(), true)
    T.eq(c.ns.Living.View().glimmer, before + 3, "each at its plain worth, and none is lost")
  end)

  T.it("begins a mote where its fish was, when that has left before the next frame", function()
    local c = clear(shared)
    shows(c, { { id = 1, x = 0.2, y = 0.5 }, { id = 2, x = 0.7, y = 0.9 } })
    shed(c, { { 93, 2, 1 } })
    shows(c, { { id = 1, x = 0.2, y = 0.5 } })
    frame(c)
    T.deepEq({ at(motes(c)[1]) }, { 280, 270 })
  end)

  T.it("leaves a mote whose fish nobody draws on the floor", function()
    local c = clear(shared)
    shows(c, {}, { floor = { glimmer = 1, cap = 480 } })
    shed(c, { { 91, 7, 1 } })
    frame(c)
    T.deepEq({ #motes(c), #floor(c) }, { 0, 1 })
  end)

  T.it("waits for the first view without a fault of its own", function()
    local c = client()
    local good = c.ns.Living.View
    -- (The window itself asks the view for the mark of a fish that has no sheen.)
    shows(c, { { id = 1, x = 0.5, y = 0.5, sheen = "Gleam" } }, { floor = { glimmer = 480, cap = 480 } })
    c.ns.Living.View = function() error("no view", 0) end
    shed(c, { { 92, 1, 1 } })
    c.water:GetScript("OnEnter")(c.water)
    local update = c.frame:GetScript("OnUpdate")
    for _ = 1, 3 do update(c.frame, 0.2) end
    press(c, 200, 150)
    T.deepEq({ c.ctl.errors, c.cards, #floor(c) }, { { "no view" }, {}, 0 })
    T.eq(#motes(c), 1, "a mote needs no view to fall")
    for _ = 1, 9 do update(c.frame, 1) end
    T.eq(#motes(c), 0)
    c.ns.Living.View = good
    update(c.frame, 1)
    T.eq(#floor(c), 40)
    T.eq(#c.ctl.errors, 1)
  end)

  -- Tank:Sync lets everyone start somewhere at random the first time, whenever that is, so nobody has just come.
  T.it("welcomes nobody in the first fish that are drawn, when that failed at login", function()
    local c = client({ failsToDraw = true })
    T.eq(c.ns.tank.synced, false)
    shows(c, { { id = 1 }, { id = 2 } })
    frame(c, 0.1)
    T.eq(#c.shines, 0)
    shows(c, { { id = 1 }, { id = 2 }, { id = 3 } })
    frame(c, 0.1)
    T.eq(#c.shines, 1)
  end)
end)
