local T = ...
local W = dofile("tests/stubs/wow_env.lua")

-- A capture record of a raw fish (class 7/8, Trade Goods: Cooking) as Capture/Probe.lua stores one;
-- Sim/Classify's fallback calls it a fish (the IDs are synthetic, so not in the catalog).
local function catch(id, quality)
  return { itemID = id, name = "Fish " .. id, quality = quality or 1, item = { icon = 990000 + id, classID = 7, subClassID = 8 } }
end

-- A CATCH_CONFIRMED event as Adapters/Catch.lua emits it (flat fields).
local function confirmed(id, quality)
  return { itemID = id, name = "Fish " .. id, qty = 1, quality = quality or 1, kind = "fish", classID = 7,
    subclassID = 8, icon = 990000 + id, confirmed = true }
end

T.describe("Tank", function()
  local env = W.new()
  local ns = W.loadAddon(env)
  local FISH = { kind = "fish", destinations = { "tank" } }
  -- docs/design/gdd.md:313: "There is no eviction".
  T.it("adds swimmers from catches up to its capacity, and a full tank refuses the next one", function()
    local tank = ns.Tank.new(ns.Motion.newRng(1), 3)
    for i = 1, 3 do T.eq(tank:AddFromCatch(catch(i), "fish", FISH), tank.swimmers[i]) end
    local first, second, third = unpack(tank.swimmers)
    for i = 4, 5 do T.eq(tank:AddFromCatch(catch(i), "fish", FISH), nil) end
    T.eq(tank:Count(), 3)
    T.truthy(tank.swimmers[1] == first and tank.swimmers[2] == second and tank.swimmers[3] == third, "nobody left")
    T.eq(tank.swimmers[1].itemID, 1)
    T.eq(tank.swimmers[3].icon, 990003)
    T.eq(tank.swimmers[3].kind, "fish")
    T.eq(tank.swimmers[3].details, FISH)
  end)
  T.it("ignores catches without an item (e.g. money)", function()
    local tank = ns.Tank.new(ns.Motion.newRng(1))
    T.eq(tank:AddFromCatch({ name = "Copper" }, "fish", FISH), nil)
    T.eq(tank:Admit({ name = "Copper" }, "fish", FISH), nil)
    T.eq(tank:Count(), 0)
    T.eq(#tank.finds, 0)
  end)
  T.it("lets only fish swim: a catch with no kind, or a kind that is not a living fish, adds no swimmer", function()
    local tank = ns.Tank.new(ns.Motion.newRng(1))
    T.eq(tank:AddFromCatch(catch(1)), nil, "unclassified")
    for _, kind in ipairs({ "junk", "coin", "treasure", "trophy", "quest", "reagent", "other" }) do
      T.eq(tank:AddFromCatch(catch(2), kind, { kind = kind, destinations = {} }), nil, kind)
    end
    T.eq(tank:Count(), 0)
    T.eq(ns.Tank.IsResident("trophy", { destinations = { "trophyWall" } }), false, "the classifier's trophy")
    T.eq(ns.Tank.IsResident("trophy", { destinations = { "trophyWall", "tank" } }), true, "a trophy marked living")
    T.eq(ns.Tank.IsResident("junk", { destinations = { "tank" } }), false, "junk never swims")
  end)
  T.it("admits a fish as one swimmer per unit (a Luremaster stack of 2 is two fish), as many as there is room for", function()
    local tank = ns.Tank.new(ns.Motion.newRng(1), 3)
    local stack = confirmed(7)
    stack.qty = 2
    local where, added = tank:Admit(stack, "fish", FISH)
    T.eq(where, "swim")
    T.eq(#added, 2)
    T.eq(tank:Count(), 2)
    T.eq(tank.swimmers[2].icon, 990007, "the event's flat icon")
    stack.qty = 40
    where, added = tank:Admit(stack, "fish", FISH)
    T.eq(where, "swim")
    T.eq(#added, 1, "the one place left")
    T.eq(tank:Count(), 3)
    where, added = tank:Admit(stack, "fish", FISH)
    T.eq(where, "swim")
    T.eq(#added, 0, "none for a full tank")
    T.eq(tank:Count(), 3)
    T.eq(#tank.finds, 0)
  end)
  T.it("keeps every other catch in a capped list of finds, oldest first out", function()
    local tank = ns.Tank.new(ns.Motion.newRng(1))
    local junk = { kind = "junk", destinations = { "decor" } }
    for i = 1, ns.Tank.MAX_FINDS + 5 do
      local where, find = tank:Admit(confirmed(1000 + i), "junk", junk)
      T.eq(where, "find")
      T.eq(find.kind, "junk")
    end
    T.eq(#tank.finds, ns.Tank.MAX_FINDS)
    T.eq(tank.finds[1].itemID, 1006, "the oldest five went first")
    T.eq(tank.finds[1].details, junk)
    T.eq(tank:Count(), 0)
  end)
end)

-- Tank:Sync (docs/design/brief.md#decided-gdd-plan-2026-12-01): what swims is a picture of the saved residents.
-- A row as ns.Living makes one of a resident. Its numbers are synthetic.
local function row(id, over)
  local r = { id = id, itemID = 990000 + id, name = "Fish " .. id, icon = 991000 + id, quality = 1, style = "midwater",
    mood = "content", q = 1, grade = 3, lunker = false }
  for k, v in pairs(over or {}) do r[k] = v end
  return r
end

T.describe("Tank:Sync", function()
  local ns = W.loadAddon((W.new()))
  local function newTank(seed) return ns.Tank.new(ns.Motion.newRng(seed or 1)) end

  T.it("draws the residents of the list in its order, each with its own facts, and leaves the list alone", function()
    local tank = newTank()
    local list = { row(3), row(7, { style = "bottom", mood = "peckish", quality = 2, q = 4, grade = 7, sheen = "Gleam", lunker = true }) }
    tank:Sync(list, 4)
    T.eq(tank:Count(), 2)
    T.eq(tank.capacity, 4)
    T.eq(tank.swimmers[1].id, 3)
    local s = tank.swimmers[2]
    T.deepEq({ s.id, s.itemID, s.name, s.icon, s.quality, s.styleName, s.mood, s.q, s.grade, s.sheen, s.lunker },
      { 7, 990007, "Fish 7", 991007, 2, "bottom", "peckish", 4, 7, "Gleam", true })
    tank:Step(1)
    T.deepEq(list, { row(3), row(7, { style = "bottom", mood = "peckish", quality = 2, q = 4, grade = 7, sheen = "Gleam",
      lunker = true }) }, "the list")
  end)

  -- Everything Motion keeps of where a swimmer is and where it is going.
  local function course(s)
    return { x = s.x, y = s.y, z = s.z, vx = s.vx, vy = s.vy, facing = s.facing, tx = s.tx, ty = s.ty, tz = s.tz, idle = s.idle,
      darting = s.darting }
  end

  T.it("keeps the place and course of a fish that stays, and copies what changed about it", function()
    local tank = newTank()
    tank:Sync({ row(1), row(2, { name = "Bubbles", sheen = "Ghost" }) }, 4)
    for _ = 1, 90 do tank:Step(1 / 30) end
    local first, second = course(tank.swimmers[1]), course(tank.swimmers[2])
    local changed = row(2, { icon = 123, quality = 3, q = 5, grade = 6, lunker = true })
    changed.name = nil
    tank:Sync({ row(1), changed }, 4)
    T.deepEq(course(tank.swimmers[1]), first)
    T.deepEq(course(tank.swimmers[2]), second)
    local s = tank.swimmers[2]
    T.deepEq({ s.icon, s.quality, s.q, s.grade, s.lunker }, { 123, 3, 5, 6, true })
    T.eq(s.name, nil, "a name taken away")
    T.eq(s.sheen, nil)
  end)

  local function ids(tank)
    local out = {}
    for i, s in ipairs(tank.swimmers) do out[i] = s.id end
    return out
  end

  T.it("drops a fish that is no longer on the list, and leaves the others in their places", function()
    local tank = newTank()
    tank:Sync({ row(1), row(2), row(3) }, 4)
    tank:Step(1)
    local first, third = course(tank.swimmers[1]), course(tank.swimmers[3])
    tank:Sync({ row(1), row(3) }, 4)
    T.deepEq(ids(tank), { 1, 3 })
    T.deepEq(course(tank.swimmers[1]), first)
    T.deepEq(course(tank.swimmers[2]), third)
    tank:Sync({}, 4)
    T.eq(tank:Count(), 0)
  end)

  T.it("places everyone at random at the first Sync, and a later arrival at the surface, from where it swims down", function()
    local tank = newTank()
    tank:Sync({ row(1), row(2), row(3), row(4, { style = "bottom" }) }, 6)
    local heights = {}
    for i = 1, 3 do
      local y = tank.swimmers[i].y
      T.truthy(y >= 0.25 and y <= 0.85, "in the band of a midwater fish: " .. y)
      heights[y] = true
    end
    T.truthy(tank.swimmers[4].y <= 0.22, "in the band of a bottom dweller")
    local places = 0
    for _ in pairs(heights) do places = places + 1 end
    T.eq(places, 3, "no two at one height")

    tank:Sync({ row(1), row(2), row(3), row(4, { style = "bottom" }), row(5), row(6, { style = "bottom" }) }, 6)
    local caught, bottom = tank.swimmers[5], tank.swimmers[6]
    T.eq(caught.y, 0.95)
    T.eq(bottom.y, 0.95)
    T.truthy(caught.x ~= bottom.x, "each where chance puts it along the surface")
    for _ = 1, 30 * 40 do tank:Step(1 / 30) end
    T.truthy(caught.y <= 0.86, "in the band of a midwater fish: " .. caught.y)
    T.truthy(bottom.y <= 0.23, "in the band of a bottom dweller: " .. bottom.y)
  end)

  T.it("the first catch into an aquarium that was empty at login comes from the surface too", function()
    local tank = newTank()
    tank:Sync({}, 4)
    tank:Sync({ row(1) }, 4)
    T.eq(tank.swimmers[1].y, 0.95)
  end)

  T.it("a fish whose style changed stays where it is and makes for its new depth", function()
    local tank = newTank()
    tank:Sync({ row(1) }, 4)
    local s = tank.swimmers[1]
    s.y, s.ty = 0.5, 0.85 -- halfway up, on its way higher
    local x, z = s.x, s.z
    tank:Sync({ row(1, { style = "bottom" }) }, 4)
    s = tank.swimmers[1]
    T.deepEq({ s.x, s.y, s.z }, { x, 0.5, z })
    T.eq(s.styleName, "bottom")
    for _ = 1, 60 do tank:Step(1 / 30) end
    T.truthy(s.y < 0.5, "it dives: " .. s.y)
    local top = 0
    for i = 1, 30 * 60 do
      tank:Step(1 / 30)
      if i > 30 * 20 then top = math.max(top, s.y) end
    end
    T.truthy(top <= 0.23, "and stays in the band of a bottom dweller: " .. top)
  end)

  T.it("takes the capacity of each Sync, and draws every fish of the list even above it", function()
    local tank = newTank()
    local four = { row(1), row(2), row(3), row(4) }
    tank:Sync(four, 4)
    tank:Step(1)
    local last = course(tank.swimmers[4])
    tank:Sync(four, 6)
    T.eq(tank.capacity, 6)
    T.deepEq(ids(tank), { 1, 2, 3, 4 })
    tank:Sync(four, 2)
    T.eq(tank.capacity, 2)
    T.deepEq(ids(tank), { 1, 2, 3, 4 }, "nothing leaves a tank by itself")
    T.deepEq(course(tank.swimmers[4]), last)
  end)

  -- The window keeps a sprite and a model by the id of its fish, so an id may never mean two fish.
  T.it("never takes a swimmer that Admit made for a resident, nor gives one a resident's id", function()
    local tank = newTank()
    tank:Admit(confirmed(21), "fish")
    tank:Admit(confirmed(22), "fish")
    local seen = {}
    for _, id in ipairs(ids(tank)) do seen[id] = true end
    tank:Sync({ row(1), row(2) }, 4)
    T.deepEq(ids(tank), { 1, 2 }, "only the residents swim")
    T.eq(tank.swimmers[1].itemID, 990001)
    T.eq(tank.swimmers[1].kind, nil, "a new swimmer, not Admit's")
    local _, added = tank:Admit(confirmed(23), "fish")
    seen[added[1].id] = true
    tank:Sync({ row(1), row(2), row(3) }, 4)
    T.eq(tank.swimmers[3].itemID, 990003)
    T.eq(tank.swimmers[3].y, 0.95, "a new swimmer, not Admit's")
    for id = 1, 3 do T.eq(seen[id], nil, "id " .. id .. " meant another fish before") end
  end)

  -- docs/design/gdd.md:317-320.
  T.it("a peckish fish swims at 0.6 of its own speed, however often it is told, and at its own again once fed", function()
    for _, fed in ipairs({ "content", "making" }) do
      local tank = newTank()
      tank:Sync({ row(1), row(2) }, 4)
      local own, other = tank.swimmers[1].speedScale, tank.swimmers[2].speedScale
      T.truthy(own ~= other, "each has a speed of its own")
      for _ = 1, 3 do
        tank:Sync({ row(1, { mood = "peckish" }), row(2) }, 4)
        T.near(tank.swimmers[1].speedScale, own * 0.6)
        T.eq(tank.swimmers[2].speedScale, other, "a content one keeps its own")
      end
      local lowest, highest = 1, 0 -- of where it is from side to side
      for _ = 1, 30 * 40 do
        tank:Step(1 / 30)
        lowest, highest = math.min(lowest, tank.swimmers[1].x), math.max(highest, tank.swimmers[1].x)
      end
      T.truthy(tank.swimmers[1].y > 0.2, "it does not sink: " .. tank.swimmers[1].y)
      T.truthy(highest - lowest > 0.1, "it swims about: " .. highest - lowest)
      tank:Sync({ row(1, { mood = fed }), row(2) }, 4)
      T.eq(tank.swimmers[1].speedScale, own, fed)
    end
    local hungry = newTank() -- since before this login
    hungry:Sync({ row(1, { mood = "peckish" }) }, 4)
    local slow = hungry.swimmers[1].speedScale
    hungry:Sync({ row(1) }, 4)
    T.near(slow, hungry.swimmers[1].speedScale * 0.6)
  end)

  T.it("a sulking fish of any style drifts to the floor, slower than a peckish one swims, and lies there until fed", function()
    for style, st in pairs(ns.Motion.STYLES) do
      local tank = newTank()
      tank:Sync({ row(1, { style = style }) }, 4)
      for _ = 1, 60 do tank:Step(1 / 30) end -- under way
      local s = tank.swimmers[1]
      s.y = 0.9
      local own, x, fastest = s.speedScale, s.x, 0
      for i = 1, 30 * 150 do
        if i % 30 == 1 then tank:Sync({ row(1, { style = style, mood = "sulking" }) }, 4) end -- as the ticker may, each second
        tank:Step(1 / 30)
        if i > 30 then fastest = math.max(fastest, math.sqrt(s.vx * s.vx + s.vy * s.vy)) end -- once it has slowed down
        if i > 30 * 120 then T.truthy(s.y <= 0.06, style .. " on the floor: " .. s.y) end
        T.near(s.x, x, 0.02, style .. " sinks where it is")
      end
      T.truthy(fastest > 0 and fastest < st.speed * own * 0.6, style .. " drifts: " .. fastest)

      tank:Sync({ row(1, { style = style, mood = "making" }) }, 4)
      T.eq(s.speedScale, own, style .. " at its own speed again")
      local highest, widest = 0, 0
      for _ = 1, 30 * 60 do
        tank:Step(1 / 30)
        highest, widest = math.max(highest, s.y), math.max(widest, math.abs(s.x - x))
      end
      T.truthy(widest > 0.1, style .. " swims about again: " .. widest)
      T.truthy(highest > 0.06, style .. " leaves the floor: " .. highest)
    end
  end)

  T.it("a fish that sulks at login starts anywhere, and sinks", function()
    local tank = newTank()
    tank:Sync({ row(1, { style = "surface", mood = "sulking" }), row(2, { style = "surface", mood = "sulking" }) }, 4)
    local s = tank.swimmers[1]
    T.truthy(s.y >= 0.78 and s.y <= 0.95, "in its style's band: " .. s.y)
    T.truthy(s.y ~= tank.swimmers[2].y, "not all at one height")
    for _ = 1, 30 * 60 do tank:Step(1 / 30) end
    T.truthy(s.y <= 0.06, "on the floor: " .. s.y)
  end)
end)

T.describe("Tank window", function()
  local env, ctl = W.new()
  local ns = W.boot(env, { AzerothAquariumDB = { schema = 1, capture = { enabled = true,
    catches = { catch(1), catch(2, 4), catch(3, 2) }, events = {}, meta = {}, apiPresence = {} } } })
  T.it("shows the residents at login, here three from the old catches, and registers for Escape", function()
    T.eq(ns.tank:Count(), 3)
    T.truthy(env.tContains(env.UISpecialFrames, "AzerothAquariumTankFrame"))
    T.eq(env.AzerothAquariumTankFrame:IsShown(), false)
  end)
  T.it("/aquarium toggles the window", function()
    ctl.slash("")
    T.eq(env.AzerothAquariumTankFrame:IsShown(), true)
    ctl.slash("")
    T.eq(env.AzerothAquariumTankFrame:IsShown(), false)
  end)
  T.it("renders one mirrored sprite per swimmer and reuses sprites when fish leave", function()
    local win = ns.TankWindow
    win.layer:SetSize(400, 300)
    ctl.slash("")
    for _ = 1, 30 do win.frame:GetScript("OnUpdate")(win.frame, 1 / 30) end
    local shown = 0
    for _, sprite in pairs(win.sprites) do
      shown = shown + 1
      T.truthy(#sprite.__points == 1, "anchored once per frame")
    end
    T.eq(shown, 3)
    T.eq(win.countText:GetText(), "3 / 4 fish")
    -- A new confirmed catch arrives through the bus and swims in.
    ns.bus:Emit("CATCH_CONFIRMED", confirmed(4))
    win.frame:GetScript("OnUpdate")(win.frame, 1 / 30)
    T.eq(ns.tank:Count(), 4)
    -- One goes to the Reserve, and the next fish wears its sprite.
    local sprite = win.sprites[4]
    T.eq(ns.Living.Move(4, "reserve"), true)
    win.frame:GetScript("OnUpdate")(win.frame, 1 / 30)
    T.eq(sprite:IsShown(), false)
    T.eq(win.countText:GetText(), "3 / 4 fish")
    ns.bus:Emit("CATCH_CONFIRMED", confirmed(5))
    win.frame:GetScript("OnUpdate")(win.frame, 1 / 30)
    T.eq(win.sprites[5], sprite)
    T.eq(sprite:IsShown(), true)
    T.eq(#ctl.errors, 0)
  end)
  T.it("a live fishing catch swims in once Catch confirms it, not on the Probe's record alone", function()
    ctl.items[990009] = { instant = { 990009, "Trade Goods", "Cooking", "", 991009, 7, 8 } }
    T.eq(ns.Living.Move(5, "reserve"), true, "room for it")
    local before, records = ns.tank:Count(), #ns.db.capture.catches
    ctl.loot = { isFishing = true, slots = { { link = "|Hitem:990009::|h[x]|h", name = "x", qty = 1, quality = 1, texture = 1 } } }
    ctl.fire("LOOT_READY", true)
    T.eq(#ns.db.capture.catches, records + 1, "the Probe still records the catch")
    T.eq(ns.tank:Count(), before, "the Probe's CATCH adds no swimmer")
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.fire("CHAT_MSG_LOOT", "You receive loot: |Hitem:990009::|h[x]|h.", "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
    local s = ns.tank.swimmers[#ns.tank.swimmers]
    T.eq(s.itemID, 990009, "a fish by its client class (7/8)")
    T.eq(s.icon, 991009)
    T.eq(#ctl.errors, 0)
  end)
end)

-- Render modes (docs/design/owner-forks.md#decided-fish-look-2026-12-01). Stub-verified only.
-- boot(charDB): a logged-in client with three catches, every body display "loading" at once
-- (synthetic files), and a record of every frame the client handed out, with its parent.
local function boot(charDB)
  local env, ctl = W.new()
  local made = {}
  local create = env.CreateFrame
  env.CreateFrame = function(ftype, name, parent, ...)
    local frame = create(ftype, name, parent, ...)
    made[#made + 1] = { ftype = ftype, parent = parent, frame = frame }
    return frame
  end
  local ns = W.boot(env, { AzerothAquariumCharDB = charDB, AzerothAquariumDB = { schema = 1, capture = { enabled = true,
    catches = { catch(1), catch(2, 4), catch(3, 2) }, events = {}, meta = {}, apiPresence = {} } } })
  for _, a in pairs(ns.Visuals.ARCHETYPES) do
    for _, id in ipairs(a.displayIDs) do ctl.displayToFile[id] = 990000 + id end
  end
  local win = ns.TankWindow
  win.layer:SetSize(400, 300)
  win.frame:Show()
  local function step(n) for _ = 1, n or 1 do win.frame:GetScript("OnUpdate")(win.frame, 1 / 30) end end
  local function liveSprites()
    local n = 0
    for _ in pairs(win.sprites) do n = n + 1 end
    return n
  end
  -- Model widgets made inside the tank's water layer (the capture probe makes its own at login).
  local function modelWidgets()
    local n = 0
    for _, f in ipairs(made) do
      if (f.ftype == "ModelScene" or f.ftype == "PlayerModel") and f.parent == win.layer then n = n + 1 end
    end
    return n
  end
  -- The ModelScenes the client handed out for the water layer.
  local function scenes()
    local out = {}
    for _, f in ipairs(made) do
      if f.ftype == "ModelScene" and f.parent == win.layer then out[#out + 1] = f.frame end
    end
    return out
  end
  return { env = env, ctl = ctl, ns = ns, win = win, modelWidgets = modelWidgets, step = step,
    liveSprites = liveSprites, scenes = scenes }
end

T.describe("Tank window render modes", function()
  T.it("starts in the 2D look and draws sprites only, creating no model widgets", function()
    local c = boot()
    T.eq(c.win:GetRenderMode(), "2d")
    c.step(5)
    T.eq(c.liveSprites(), 3)
    for _, s in ipairs(c.ns.tank.swimmers) do
      T.eq(c.win.sprites[s.id]:GetWidth(), math.floor(300 * c.ns.Renderer3D.SlotFraction(s.z)),
        "a sprite fills the same box a model would")
    end
    T.eq(c.modelWidgets(), 0)
    T.eq(c.env.AzerothAquariumCharDB.ui.renderMode, nil, "reading the mode writes nothing")
  end)

  for _, mode in ipairs({ "scene", "models" }) do
    T.it("SetRenderMode('" .. mode .. "') draws loaded fish as models instead of sprites, and is saved", function()
      local c = boot()
      T.eq(c.win:SetRenderMode(mode), true)
      T.eq(c.win:GetRenderMode(), mode)
      T.eq(c.env.AzerothAquariumCharDB.ui.renderMode, mode, "saved per character")
      c.step(3)
      T.eq(c.liveSprites(), 0, "every fish is a model")
      local st = c.win.renderer:Stats()
      T.eq(st.active, 3)
      T.eq(#c.ctl.errors, 0)
    end)
  end

  T.it("switching back to 2D hides every model and restores the sprites", function()
    local c = boot()
    c.win:SetRenderMode("scene")
    c.step(3)
    local scene = c.win.renderer
    T.eq(c.win:SetRenderMode("2d"), true)
    T.eq(c.win.renderer, nil)
    T.eq(scene:Stats().active, 0, "models released")
    c.step(1)
    T.eq(c.liveSprites(), 3)
  end)

  -- Verifier renderer-1: after 2d -> scene -> models -> 2d the full-size ModelScene stayed shown over
  -- the water, because a switch only released its actors.
  T.it("shows the scene's ModelScene only while scene is the look (verifier renderer-1)", function()
    local c = boot()
    local click = c.win.modeButton:GetScript("OnClick")
    click(c.win.modeButton) -- 2D -> scene
    c.step(2)
    local made = c.scenes()
    T.eq(#made, 1, "one ModelScene")
    local scene = made[1]
    T.eq(scene:IsShown(), true, "shown in scene")
    click(c.win.modeButton) -- scene -> models
    c.step(2)
    T.eq(scene:IsShown(), false, "hidden in models")
    click(c.win.modeButton) -- models -> 2D
    c.step(2)
    T.eq(c.win:GetRenderMode(), "2d")
    T.eq(scene:IsShown(), false, "hidden in 2D")
    T.eq(c.win:SetRenderMode("scene"), true)
    c.step(1)
    T.eq(scene:IsShown(), true, "shown again in scene")
    T.eq(c.win:SetRenderMode("2d"), true)
    T.eq(scene:IsShown(), false, "hidden after a direct switch to 2D")
    T.eq(#c.scenes(), 1, "the same ModelScene throughout")
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("refuses an unknown mode and keeps the current one", function()
    local c = boot()
    c.win:SetRenderMode("models")
    T.eq(c.win:SetRenderMode("hologram"), false)
    T.eq(c.win:GetRenderMode(), "models")
    T.eq(c.env.AzerothAquariumCharDB.ui.renderMode, "models")
  end)

  T.it("the title-bar button cycles 2D, scene, models and back, naming the current look", function()
    local c = boot()
    local button = c.win.modeButton
    local click = button:GetScript("OnClick")
    T.eq(button:GetText(), "2D")
    click(button)
    T.eq(c.win:GetRenderMode(), "scene"); T.eq(button:GetText(), "Scene")
    click(button)
    T.eq(c.win:GetRenderMode(), "models"); T.eq(button:GetText(), "Models")
    click(button)
    T.eq(c.win:GetRenderMode(), "2d"); T.eq(button:GetText(), "2D")
  end)

  T.it("restores the saved mode at login, and treats a bad saved value as 2D", function()
    local c = boot({ schema = 1, ui = { renderMode = "models" } })
    T.eq(c.win:GetRenderMode(), "models")
    T.eq(c.win.modeButton:GetText(), "Models")
    c.step(2)
    T.eq(c.liveSprites(), 0)
    local bad = boot({ schema = 1, ui = { renderMode = "holo" } })
    T.eq(bad.win:GetRenderMode(), "2d")
    T.eq(bad.win.renderer, nil)
  end)

  T.it("with read-only saved data, switches for the session without writing", function()
    local c = boot({ schema = 99 })
    T.truthy(c.ns.readOnly)
    T.eq(c.win:SetRenderMode("scene"), true)
    T.eq(c.win:GetRenderMode(), "scene")
    T.eq(c.env.AzerothAquariumCharDB.ui, nil, "nothing written")
  end)

  -- Closeout verifier (verify-schema): opening the window at login created an empty ui.tank in a character save from a
  -- newer version, which the addon had opened read-only. Moving or resizing the window writes nothing either.
  T.it("with read-only saved data, writes no window layout into the character save", function()
    local function future() return { schema = 99, ui = { renderMode = "models", futureField = { 1, 2 } } } end
    local saved = future()
    local c = boot(saved)
    T.truthy(c.ns.readOnly)
    T.eq(c.env.AzerothAquariumCharDB, saved, "the save the client loaded")
    c.win.frame:GetScript("OnDragStop")(c.win.frame)
    T.deepEq(saved, future(), "the character save after login and a moved window")
  end)

  T.it("writes no window layout into a character save while the account save is read-only", function()
    local env = W.new()
    local account = { schema = 99, capture = { enabled = true } }
    local ns = W.boot(env, { AzerothAquariumDB = account, AzerothAquariumCharDB = { schema = 2 } })
    T.truthy(ns.readOnly)
    T.eq(env.AzerothAquariumCharDB.ui, nil, "no layout table created")
  end)

  T.it("a fish that leaves the tank gives its model back to the next catch", function()
    local c = boot()
    c.win:SetRenderMode("scene")
    c.step(2)
    for i = 4, 23 do
      T.eq(c.ns.Living.Release(i - 3), true) -- the oldest
      c.ns.bus:Emit("CATCH_CONFIRMED", confirmed(i))
      c.step(1)
    end
    T.eq(c.ns.tank.swimmers[3].id, 23)
    local st = c.win.renderer:Stats()
    T.eq(c.ns.tank:Count(), 3)
    T.eq(st.active, 3, "one model per fish in the tank")
    T.truthy(st.created <= 4, "pooled: created " .. st.created)
    T.eq(c.liveSprites(), 0)
  end)

  T.it("hiding the window releases every model", function()
    local c = boot()
    c.win:SetRenderMode("models")
    c.step(2)
    local r = c.win.renderer
    T.eq(r:Stats().active, 3)
    c.win.frame:Hide()
    T.eq(r:Stats().active, 0)
    c.win.frame:Show()
    c.step(1)
    T.eq(r:Stats().active, 3, "back when shown")
    T.eq(r:Stats().created, 3, "from the pool")
  end)

  T.it("caps models per character, drawing the rest of the fish as sprites", function()
    local c = boot()
    c.win:SetRenderMode("scene")
    T.eq(c.win:SetModelCap(1), true)
    T.eq(c.env.AzerothAquariumCharDB.ui.modelCap, 1, "saved")
    c.step(2)
    T.eq(c.win.renderer:Stats().active, 1)
    T.eq(c.liveSprites(), 2, "the other fish keep sprites")
    for _, bad in ipairs({ -1, 2.5, "many", math.huge, 0 / 0 }) do T.eq(c.win:SetModelCap(bad), false, tostring(bad)) end
    T.eq(c.env.AzerothAquariumCharDB.ui.modelCap, 1)
    local again = boot({ schema = 1, ui = { renderMode = "scene", modelCap = 2 } })
    again.step(2)
    T.eq(again.win.renderer:Stats().active, 2, "the saved cap applies at login")
    local endless = boot({ schema = 1, ui = { modelCap = math.huge } })
    T.eq(endless.win:GetModelCap(), 12, "an endless saved cap is not a cap: the default applies")
  end)

  T.it("SetRenderMode before the window exists records the choice for when it opens", function()
    local env = W.new()
    local ns = W.loadAddon(env)
    T.eq(ns.TankWindow:SetRenderMode("scene"), true)
    T.eq(ns.TankWindow:GetRenderMode(), "scene")
    T.eq(ns.TankWindow:SetRenderMode("bogus"), false)
  end)
end)
