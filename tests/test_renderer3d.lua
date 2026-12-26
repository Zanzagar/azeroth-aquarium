-- Hybrid look renderer (docs/design/owner-forks.md#decided-fish-look-2026-12-01): the camera and
-- coordinate math, the two 3D back ends, and the body data. Stub-verified only: the stubs encode our
-- beliefs about the client, so these tests prove our logic, never how the client draws a model.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local env = W.new()
local ns = W.loadAddon(env)
local R = ns.Renderer3D

-- An independent pinhole camera at (-D, 0, 0) looking along +x with z up. Its focal length in
-- pixels follows the rule that the field of view spans the scene's diagonal (Curator,
-- UI/Card.lua:136-144). Screen right is -y in a right-handed z-up frame. Returns pixel offsets
-- from the scene's centre.
local function project(wy, wz, D, w, h, fov)
  local f = math.sqrt(w * w + h * h) / (2 * math.tan(fov / 2))
  return -wy * f / D, wz * f / D
end

T.describe("Renderer3D camera math", function()
  T.it("places the camera so that the tank's [0,1] box lands exactly on the scene's edges", function()
    local w, h, fov = 400, 300, 0.9
    local D = R.CameraDistance(w, h, fov)
    T.near(D, 17.2513113442, 1e-9, "camera distance (computed independently)")
    local cases = { { 1, 0.5, 200, 0 }, { 0, 0.5, -200, 0 }, { 0.5, 1, 0, 150 }, { 0.5, 0, 0, -150 },
      { 0.5, 0.5, 0, 0 }, { 0.25, 0.75, -100, 75 } }
    for _, c in ipairs(cases) do
      local wx, wy, wz = R.ToScene(c[1], c[2], w, h)
      T.eq(wx, 0, "actors sit on the x = 0 plane")
      local sx, sy = project(wy, wz, D, w, h, fov)
      T.near(sx, c[3], 1e-6, ("screen x of tank (%s, %s)"):format(c[1], c[2]))
      T.near(sy, c[4], 1e-6, ("screen y of tank (%s, %s)"):format(c[1], c[2]))
    end
  end)

  -- An actor at yaw a faces (cos a, sin a, 0); screen right is -y, so its screen-right component is
  -- -sin a and its component toward the far wall is cos a. A PlayerModel at facing f faces the viewer
  -- at 0 and turns toward screen right as f grows (Podium.lua:3304; Curator CrateCard.lua:824-830),
  -- so its screen-right component is sin f.
  T.it("turns a fish side-on toward its swim direction, plus the body's yaw offset", function()
    T.near(-math.sin(R.SceneYaw(1, 0)), 1, 1e-12, "scene: facing right")
    T.near(-math.sin(R.SceneYaw(-1, 0)), -1, 1e-12, "scene: facing left")
    T.near(math.cos(R.SceneYaw(1, 0)), 0, 1e-12, "scene: side-on, not toward the far wall")
    T.near(math.sin(R.ModelFacing(1, 0)), 1, 1e-12, "models: facing right")
    T.near(math.sin(R.ModelFacing(-1, 0)), -1, 1e-12, "models: facing left")
    T.near(R.SceneYaw(1, 0.3) - R.SceneYaw(1, 0), 0.3, 1e-12, "scene: yaw offset added")
    T.near(R.ModelFacing(-1, 0.3) - R.ModelFacing(-1, 0), 0.3, 1e-12, "models: yaw offset added")
  end)

  -- Rendered length = actor scale x the body's native extent x its display's CreatureModelScale,
  -- converted to pixels at UNITS_TALL world units per scene height.
  local function renderedPx(look, z, w, h)
    return R.ActorScale(look, z, w, h) * look.extent * look.cdi * h / R.UNITS_TALL
  end

  T.it("sizes a body like today's 2D sprite: 16% of the short side at the front glass, 10% at the back", function()
    local plain = { scale = 1, extent = 2.55, cdi = 1.25 }
    T.near(renderedPx(plain, 0, 400, 300), 48, 1e-9, "front glass")
    T.near(renderedPx(plain, 1, 400, 300), 30, 1e-9, "back wall")
    T.near(renderedPx(plain, 0, 200, 300), 32, 1e-9, "the short side is the width")
    local big = { scale = 1.5, extent = 13.47, cdi = 1 }
    T.near(renderedPx(big, 0.5, 400, 300), 58.5, 1e-9, "a body 1.5x the standard fish, mid-depth")
  end)
end)

T.describe("Visuals body data", function()
  local V = ns.Visuals

  -- Run fn with one temporary data entry, always restoring the table.
  local function withEntry(tbl, key, value, fn)
    local old = tbl[key]
    tbl[key] = value
    local ok, err = pcall(fn)
    tbl[key] = old
    if not ok then error(err, 0) end
  end

  local function reports(problems, text)
    for _, p in ipairs(problems) do if p:find(text, 1, true) then return true end end
    return false
  end

  T.it("uses only display IDs from the probe list, with every field a body needs", function()
    T.deepEq(V.Check(ns.ModelCandidates), {}, "shipped data")
    local shark = V.ARCHETYPES.shark
    withEntry(shark, "displayIDs", { 12192, 999999 }, function()
      T.truthy(reports(V.Check(ns.ModelCandidates), "display 999999 is not in ModelCandidates"),
        "an invented display ID is reported")
    end)
    withEntry(shark, "style", "hovering", function()
      T.eq(#V.Check(ns.ModelCandidates), 1, "a style Sim/Motion lacks is reported")
    end)
    withEntry(shark, "extent", 0, function()
      T.eq(#V.Check(ns.ModelCandidates), 1, "a body without a positive extent is reported")
    end)
  end)

  -- 6291 is Raw Brilliant Smallfish (docs/research/forever-fishing.md:180). The Common tier holds
  -- two bodies and the frenzy four skins: 6291 mod 2 = 1 picks the second body (frenzy), and
  -- floor(6291 / 2) mod 4 = 1 picks its second skin (705). A species keeps its look across versions.
  T.it("gives a catch with no kind a body from its quality's tier, the same look every time", function()
    local look = V.Resolve({ itemID = 6291, quality = 1 })
    T.eq(look.archetype, "frenzy")
    T.eq(look.displayID, 705)
    T.eq(look.cdi, 1.5, "the skin's CreatureModelScale")
    T.eq(look.extent, V.ARCHETYPES.frenzy.extent)
    T.deepEq(V.Resolve({ itemID = 6291, quality = 1 }), look, "deterministic")
    local seen = {}
    for id = 6000, 6011 do seen[V.Resolve({ itemID = id, quality = 1 }).archetype] = true end
    T.truthy(seen.smallfish and seen.frenzy, "both Common bodies appear across species")
  end)

  local function bodiesFor(quality)
    local seen = {}
    for id = 7000, 7011 do seen[V.Resolve({ itemID = id, quality = quality }).archetype] = true end
    return seen
  end

  T.it("climbs the research rarity ladder with item quality", function()
    T.deepEq(bodiesFor(2), { piranha = true }, "Uncommon")
    T.deepEq(bodiesFor(3), { shark = true, hammerhead = true, seasnake = true }, "Rare")
    T.deepEq(bodiesFor(4), { manaray = true, lionfish = true }, "Epic")
    T.deepEq(bodiesFor(0), { smallfish = true, frenzy = true }, "Poor shares Common's bodies")
    T.deepEq(bodiesFor(nil), { smallfish = true, frenzy = true }, "no quality counts as Common")
    T.deepEq(bodiesFor(9), bodiesFor(5), "out-of-range quality clamps to Legendary")
    T.deepEq(bodiesFor(-3), bodiesFor(0), "out-of-range quality clamps to Poor")
  end)

  T.it("keeps the item icon for catches that are not fish", function()
    for _, kind in ipairs({ "junk", "coin", "treasure", "reagent", "other", "anything-new" }) do
      T.eq(V.Resolve({ itemID = 7001, quality = 1, kind = kind }), nil, kind)
    end
    for _, kind in ipairs({ "fish", "trophy", "quest" }) do
      T.truthy(V.Resolve({ itemID = 7001, quality = 1, kind = kind }), kind .. " swims as a body")
    end
  end)

  T.it("lets an item override pick the body and skin, keep the icon, or fall back when its body is unknown", function()
    -- (7001 mod 4 = 1 would pick the crab's second skin, 1307; the row names its third, 342.)
    withEntry(V.ITEM_OVERRIDES, 7001, { archetype = "crab", displayID = 342, scale = 1.25 }, function()
      local look = V.Resolve({ itemID = 7001, quality = 4, kind = "junk" })
      T.eq(look and look.archetype, "crab", "the override beats the tier and the kind")
      T.eq(look.displayID, 342, "the row's own skin")
      T.near(look.scale, 1, 1e-12, "crab 0.8 x override 1.25")
    end)
    withEntry(V.ITEM_OVERRIDES, 7001, { archetype = "crab", displayID = 1307 }, function()
      T.eq(V.Resolve({ itemID = 7001, quality = 1 }).cdi, 0.75, "the CreatureModelScale of the row's skin")
    end)
    withEntry(V.ITEM_OVERRIDES, 7001, { archetype = "shark" }, function()
      local look = V.Resolve({ itemID = 7001, quality = 1 })
      T.eq(look.archetype, "shark")
      T.eq(look.displayID, 12193, "skin from the itemID: 7001 mod 2 picks the second")
    end)
    withEntry(V.ITEM_OVERRIDES, 7001, { icon = true, archetype = "shark" }, function()
      T.eq(V.Resolve({ itemID = 7001, quality = 1 }), nil, "icon = true keeps the icon even beside a body")
    end)
    withEntry(V.ITEM_OVERRIDES, 7001, { archetype = "kraken" }, function()
      T.eq(V.Resolve({ itemID = 7001, quality = 1 }), nil, "an unknown body keeps the icon")
      T.truthy(reports(V.Check(ns.ModelCandidates), "unknown body kraken"), "and Check reports it")
    end)
  end)

  -- 7001 at Common resolves to the frenzy (scale 1): 7001 mod 2 = 1.
  T.it("scales a body by the catch's relative size, within limits, and carries an optional tint", function()
    T.near(V.Resolve({ itemID = 7001, quality = 1, size = 1.5 }).scale, 1.5, 1e-12, "a big catch")
    T.near(V.Resolve({ itemID = 7001, quality = 1, size = 10 }).scale, 2, 1e-12, "clamped at 2x")
    T.near(V.Resolve({ itemID = 7001, quality = 1, size = 0.1 }).scale, 0.5, 1e-12, "clamped at 0.5x")
    T.eq(V.Resolve({ itemID = 7001, quality = 1, size = 1.5 }).archetype, "frenzy", "size never changes the body")
    T.eq(V.Resolve({ itemID = 7001, quality = 1, tint = "ghost" }).tint, V.TINTS.ghost)
    T.eq(V.Resolve({ itemID = 7001, quality = 1, tint = "nope" }).tint, nil, "an unknown tint is plain")
  end)

  -- Lua 5.1's math.min/max return the other argument when one is NaN, so NaN must be caught first.
  T.it("treats a NaN size or quality as an ordinary Common fish", function()
    local nan = 0 / 0
    local look = V.Resolve({ itemID = 7001, quality = nan, size = nan })
    T.eq(look.archetype, "frenzy", "Common tier, not Legendary")
    T.near(look.scale, 1, 1e-12, "ordinary size, not the 2x limit")
  end)
end)

-- Back ends ----------------------------------------------------------------------------------------
-- A fresh client with the addon loaded and a 400 x 300 water layer. The stub loads models at once;
-- the client loads them asynchronously, so here a body loads only when its display maps to a file
-- (ctl.displayToFile) AND the test lets it finish (c.ready[displayID], or c.allReady). Widget
-- creation is counted where the client hands widgets out (CreateFrame, ModelScene:CreateActor).
local function newClient()
  local cenv, ctl = W.new()
  local cns = W.loadAddon(cenv)
  local c = { env = cenv, ctl = ctl, ns = cns, created = {}, ready = {}, allReady = true }
  local function loaded(widget)
    local id = widget.__displayID
    return id ~= nil and ctl.displayToFile[id] ~= nil and (c.allReady or c.ready[id] == true)
  end
  local create = cenv.CreateFrame
  cenv.CreateFrame = function(ftype, ...)
    local f = create(ftype, ...)
    c.created[ftype] = (c.created[ftype] or 0) + 1
    if ftype == "ModelScene" then
      local createActor = f.CreateActor
      rawset(f, "CreateActor", function(scene, ...)
        local a = createActor(scene, ...)
        c.created.actor = (c.created.actor or 0) + 1
        rawset(a, "IsLoaded", function(actor) return loaded(actor) end)
        return a
      end)
    elseif ftype == "PlayerModel" then
      rawset(f, "GetModelFileID", function(m) return loaded(m) and ctl.displayToFile[m.__displayID] or nil end)
    end
    return f
  end
  for _, a in pairs(cns.Visuals.ARCHETYPES) do
    for _, id in ipairs(a.displayIDs) do ctl.displayToFile[id] = 990000 + id end -- synthetic files
  end
  c.layer = cenv.CreateFrame("Frame", nil, cenv.UIParent)
  c.layer:SetSize(400, 300)
  return c
end

-- 7001 at Common resolves to the frenzy, skin 245: floor(7001 / 2) mod 4 = 0 (see the Visuals tests).
local function swimmer(id, fields)
  local s = { id = id, itemID = 7001, quality = 1, x = 0.5, y = 0.5, z = 0.5, facing = 1 }
  for k, v in pairs(fields or {}) do s[k] = v end
  return s
end

-- One rendered frame: returns { [swimmer id] = drawn as a model }.
local function frame(r, swimmers, dt, w, h)
  r:BeginFrame(dt or 1 / 30, w or 400, h or 300)
  local drawn = {}
  for _, s in ipairs(swimmers) do drawn[s.id] = r:Draw(s) end
  r:EndFrame()
  return drawn
end

-- The arguments of the last call to a recorded widget method (stub-recorded calls).
local function last(widget, method)
  for i = #widget.__calls, 1, -1 do
    local call = widget.__calls[i]
    if call[1] == method then return { select(2, unpack(call)) } end
  end
end

for _, mode in ipairs({ "scene", "models" }) do
  T.describe("Renderer3D " .. mode .. " back end", function()
    T.it("shows a swimmer's model once its body loads, and its sprite until then", function()
      local c = newClient()
      c.allReady = false
      local r = c.ns.Renderer3D.new(c.layer, { mode = mode })
      local s = swimmer(1)
      T.eq(frame(r, { s })[1], false, "loading: the sprite shows")
      T.eq(frame(r, { s })[1], false, "still loading")
      local widget = r:WidgetFor(1)
      T.truthy(widget and widget:IsShown(), "the loading model is shown, so the client loads it")
      if mode == "scene" then
        T.truthy(last(widget, "SetPosition")[1] < -26.94, "parked behind the camera while it loads")
      else
        local pt = widget.__points[#widget.__points]
        T.truthy(pt[4] < -400 and pt[5] < -300, "parked outside the clipped water while it loads")
      end
      c.ready[245] = true
      T.eq(frame(r, { s })[1], true, "loaded: the model shows")
      T.eq(r:WidgetFor(1), widget, "the same widget")
      T.eq(widget.__displayID, 245, "the swimmer's own body")
      T.deepEq(r:Stats(), { created = 1, active = 1, free = 0 })
      T.eq(#c.ctl.errors, 0)
    end)

    -- The screen-right component of the widget's heading (see the facing maths test above).
    local function heading(widget)
      if mode == "scene" then return -math.sin(last(widget, "SetYaw")[1]) end
      return math.sin(last(widget, "SetFacing")[1])
    end

    T.it("turns the model whenever the swimmer turns", function()
      local c = newClient()
      local r = c.ns.Renderer3D.new(c.layer, { mode = mode })
      local s = swimmer(1, { facing = 1 })
      frame(r, { s })
      T.near(heading(r:WidgetFor(1)), 1, 1e-12, "facing right")
      s.facing = -1
      frame(r, { s })
      T.near(heading(r:WidgetFor(1)), -1, 1e-12, "turned left")
      s.facing = 1
      frame(r, { s })
      T.near(heading(r:WidgetFor(1)), 1, 1e-12, "and back")
    end)

    T.it("keeps the icon for a catch no body fits, without taking a model", function()
      local c = newClient()
      local r = c.ns.Renderer3D.new(c.layer, { mode = mode })
      T.eq(frame(r, { swimmer(1, { kind = "junk" }) })[1], false)
      T.deepEq(r:Stats(), { created = 0, active = 0, free = 0 })
      T.eq((c.created.actor or 0) + (c.created.PlayerModel or 0), 0, "no model widget")
    end)

    T.it("hands a body that never loads back to its icon, and stops asking for that display", function()
      local c = newClient()
      c.allReady = false
      local r = c.ns.Renderer3D.new(c.layer, { mode = mode })
      local s = swimmer(1)
      for _ = 1, (R.LOAD_TIMEOUT - 1) * 4 do T.eq(frame(r, { s }, 0.25)[1], false, "loading") end
      T.eq(r:Stats().active, 1, "still waiting before the timeout")
      for _ = 1, 8 do frame(r, { s }, 0.25) end
      T.deepEq(r:Stats(), { created = 1, active = 0, free = 1 }, "gave up: the widget is back in the pool")
      T.eq(r:WidgetFor(1), nil)
      c.ready[245] = true -- too late: that display is not asked for again
      local drawn = frame(r, { s, swimmer(2) })
      T.eq(drawn[1], false); T.eq(drawn[2], false, "a second fish with the same display keeps its icon")
      T.eq(r:Stats().active, 0)
      r:ReleaseAll() -- the window closed: next time, try again
      T.eq(frame(r, { s })[1], true, "retried after a release")
    end)

    T.it("does not let one long frame (a loading hitch) time out a model that is loading", function()
      local c = newClient()
      c.allReady = false
      local r = c.ns.Renderer3D.new(c.layer, { mode = mode })
      local s = swimmer(1)
      frame(r, { s }, 0.1)
      frame(r, { s }, 30)
      T.eq(r:Stats().active, 1, "still waiting")
      c.ready[245] = true
      T.eq(frame(r, { s }, 0.1)[1], true)
    end)

    T.it("caps simultaneous models: a fish keeps its model, and lowering the cap frees the newest", function()
      local c = newClient()
      local r = c.ns.Renderer3D.new(c.layer, { mode = mode, cap = 3 })
      local fish = {}
      for i = 1, 5 do fish[i] = swimmer(i, { itemID = 7000 + i }) end
      T.deepEq(frame(r, fish), { true, true, true, false, false }, "the first three get models")
      for _ = 1, 3 do T.deepEq(frame(r, fish), { true, true, true, false, false }, "and keep them") end
      r:SetCap(2)
      T.deepEq(frame(r, fish), { true, true, false, false, false }, "the newest model went back")
      T.deepEq(r:Stats(), { created = 3, active = 2, free = 1 })
      r:SetCap(5)
      T.deepEq(frame(r, fish), { true, true, true, true, true })
      local many = {}
      for i = 1, 13 do many[i] = swimmer(i, { itemID = 7000 + i }) end
      local r2 = c.ns.Renderer3D.new(c.layer, { mode = mode })
      local shown = 0
      for _, drawn in pairs(frame(r2, many)) do if drawn then shown = shown + 1 end end
      T.eq(shown, 12, "the default cap is 12")
      r2:SetCap(math.huge)
      shown = 0
      for _, drawn in pairs(frame(r2, many)) do if drawn then shown = shown + 1 end end
      T.eq(shown, 12, "an endless cap restores the default")
    end)

    -- Every Sync here takes the oldest fish out and brings a new one in. A departing fish's widget returns to the pool at
    -- the end of the frame in which the newcomer took one, so the pool holds at most the tank's capacity plus one.
    T.it("reuses pooled widgets: 100 fish through a tank of four stay within its capacity plus one", function()
      local c = newClient()
      local r = c.ns.Renderer3D.new(c.layer, { mode = mode })
      local tank = c.ns.Tank.new(c.ns.Motion.newRng(5), 4)
      local rows, left = {}, {}
      for i = 1, 100 do
        rows[#rows + 1] = { id = i, itemID = 6000 + i, quality = (i % 5 == 0) and 3 or 1, name = "Fish", style = "midwater",
          mood = "content" }
        if #rows > 4 then left[#left + 1] = table.remove(rows, 1).id end
        tank:Sync(rows, 4)
        tank:Step(1 / 30)
        frame(r, tank.swimmers)
      end
      T.eq(#left, 96)
      T.eq(r:WidgetFor(96), nil, "the last to leave has none")
      local st = r:Stats()
      T.eq(st.active, 4, "one model per swimmer")
      T.eq(st.created, 5, "all of them made and used again")
      T.eq(st.created, st.active + st.free, "every widget is either in use or pooled")
      T.eq((c.created.actor or 0) + (c.created.PlayerModel or 0), st.created, "the client handed out no others")
      T.truthy((c.created.ModelScene or 0) <= 1, "at most one scene")
    end)

    T.it("resets a pooled widget before it shows another fish", function()
      local c = newClient()
      c.ns.Visuals.TINTS.test = { desaturation = 1, light = { 1, 0, 0 }, glow = 0.7 }
      local r = c.ns.Renderer3D.new(c.layer, { mode = mode })
      frame(r, { swimmer(1, { tint = "test" }) })
      local w = r:WidgetFor(1)
      T.eq(last(w, "SetDesaturation")[1], 1, "the tint shows")
      frame(r, {})
      T.eq(w:IsShown(), false, "hidden in the pool")
      -- 7003 at Rare: 7003 mod 3 = 1 picks the hammerhead, display 2851
      frame(r, { swimmer(2, { itemID = 7003, quality = 3 }) })
      T.eq(r:WidgetFor(2), w, "the same widget")
      T.eq(w:IsShown(), true, "shown again")
      T.eq(w.__displayID, 2851, "the new fish's body")
      T.eq(last(w, "SetDesaturation")[1], 0, "no desaturation carried over")
      if mode == "models" then
        T.eq(last(w, "SetGlow")[1], 0, "no glow carried over")
        T.eq(last(w, "SetLight")[1], false, "back to the client's own lighting")
      end
    end)

    T.it("ReleaseAll hides every model and keeps the widgets for reuse", function()
      local c = newClient()
      local r = c.ns.Renderer3D.new(c.layer, { mode = mode })
      local fish = { swimmer(1), swimmer(2, { itemID = 7002 }), swimmer(3, { itemID = 7003 }) }
      frame(r, fish)
      local widgets = { r:WidgetFor(1), r:WidgetFor(2), r:WidgetFor(3) }
      r:ReleaseAll()
      T.deepEq(r:Stats(), { created = 3, active = 0, free = 3 })
      for i, w in ipairs(widgets) do T.eq(w:IsShown(), false, "widget " .. i .. " hidden") end
      frame(r, fish)
      T.deepEq(r:Stats(), { created = 3, active = 3, free = 0 }, "reused, none created")
    end)
  end)
end

T.describe("Renderer3D scene back end: camera and actors", function()
  T.it("points one camera at the actor plane from the field of view, refitting when the window resizes", function()
    local c = newClient()
    local r = c.ns.Renderer3D.new(c.layer, { mode = "scene" })
    frame(r, {}, 1 / 30, 400, 300)
    T.deepEq(last(r.scene, "SetCameraFieldOfView"), { 0.6 })
    T.deepEq(last(r.scene, "SetCameraOrientationByYawPitchRoll"), { 0, 0, 0 }, "yaw 0 looks along +x")
    local pos = last(r.scene, "SetCameraPosition")
    T.near(pos[1], -26.9394011980, 1e-9, "D for 400 x 300 (computed independently)")
    T.eq(pos[2], 0); T.eq(pos[3], 0)
    frame(r, {}, 1 / 30, 800, 300)
    T.near(last(r.scene, "SetCameraPosition")[1], -46.0340689465, 1e-9, "refit for 800 x 300")
    T.eq(c.created.ModelScene, 1, "one scene")
  end)

  -- CreateActor's documented arguments are both non-nilable (forever-api.md:208), so a client could
  -- refuse the nil-name call working addons make.
  T.it("leaves every fish as a sprite when the client will not make an actor", function()
    local c = newClient()
    local r = c.ns.Renderer3D.new(c.layer, { mode = "scene" })
    rawset(r.scene, "CreateActor", function() error("CreateActor refused") end)
    local drawn = frame(r, { swimmer(1), swimmer(2, { itemID = 7002 }) })
    T.eq(drawn[1], false); T.eq(drawn[2], false)
    T.deepEq(r:Stats(), { created = 0, active = 0, free = 0 })
  end)

  T.it("places, turns and scales each actor from its swimmer every frame", function()
    local c = newClient()
    local r = c.ns.Renderer3D.new(c.layer, { mode = "scene" })
    local s = swimmer(1, { x = 0.25, y = 0.75, z = 0.2, facing = -1 })
    frame(r, { s })
    local actor = r:WidgetFor(1)
    local p = last(actor, "SetPosition")
    T.eq(p[1], 0, "on the actor plane")
    T.near(p[2], 10 / 3, 1e-9, "a quarter in from the left is +y")
    T.near(p[3], 2.5, 1e-9, "three quarters up")
    T.near(last(actor, "SetYaw")[1], math.pi / 2, 1e-12, "facing left")
    -- frenzy skin 245: extent 2.55, CreatureModelScale 1.25; slot at z 0.2 = 14.8% of 300 px
    local px = last(actor, "SetScale")[1] * 2.55 * 1.25 * 300 / R.UNITS_TALL
    T.near(px, 44.4, 1e-9, "as long as the 2D sprite would be")
    s.x = 0.75
    frame(r, { s })
    T.near(last(actor, "SetPosition")[2], -10 / 3, 1e-9, "follows the swimmer")
  end)
end)

T.describe("Renderer3D models back end: frames", function()
  T.it("anchors each PlayerModel where the sprite would be, boxed by depth and body", function()
    local c = newClient()
    local r = c.ns.Renderer3D.new(c.layer, { mode = "models" })
    local s = swimmer(1, { x = 0.25, y = 0.75, z = 0.2 })
    for _ = 1, 3 do frame(r, { s }) end
    local m = r:WidgetFor(1)
    T.eq(#m.__points, 1, "anchored once per frame")
    local pt = m.__points[1]
    T.eq(pt[1], "CENTER"); T.eq(pt[2], c.layer); T.eq(pt[3], "BOTTOMLEFT")
    T.near(pt[4], 100, 1e-9); T.near(pt[5], 225, 1e-9)
    local w, h = m:GetSize()
    T.near(w, 66.6, 1e-9, "the 44.4 px sprite box with a 1.5x margin")
    T.eq(w, h, "square")
    T.eq(m:GetParent(), c.layer, "inside the clipped water layer")
  end)
end)
