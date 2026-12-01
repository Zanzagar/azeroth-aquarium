local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local function catch(id, quality)
  return { itemID = id, name = "Fish " .. id, quality = quality or 1, item = { icon = 990000 + id } }
end

T.describe("Tank", function()
  local env = W.new()
  local ns = W.loadAddon(env)
  T.it("adds swimmers from catches and enforces capacity (oldest leaves)", function()
    local tank = ns.Tank.new(ns.Motion.newRng(1), 3)
    for i = 1, 5 do tank:AddFromCatch(catch(i)) end
    T.eq(tank:Count(), 3)
    T.eq(tank.swimmers[1].itemID, 3)
    T.eq(tank.swimmers[3].icon, 990005)
  end)
  T.it("ignores catches without an item (e.g. money)", function()
    local tank = ns.Tank.new(ns.Motion.newRng(1))
    T.eq(tank:AddFromCatch({ name = "Copper" }), nil)
    T.eq(tank:Count(), 0)
  end)
end)

T.describe("Tank window", function()
  local env, ctl = W.new()
  local ns = W.boot(env, { AzerothAquariumDB = { schema = 1, capture = { enabled = true,
    catches = { catch(1), catch(2, 0), catch(3, 2) }, events = {}, meta = {}, apiPresence = {} } } })
  T.it("loads recent catches into the tank at login and registers for Escape", function()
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
    T.truthy(win.countText:GetText():find("3 / 12"))
    -- A new catch arrives through the bus and swims in.
    ns.bus:Emit("CATCH", catch(4))
    win.frame:GetScript("OnUpdate")(win.frame, 1 / 30)
    T.eq(ns.tank:Count(), 4)
    T.eq(#ctl.errors, 0)
  end)
  T.it("a live fishing catch reaches the tank through the probe", function()
    ctl.loot = { isFishing = true, slots = { { link = "|Hitem:990009::|h[x]|h", name = "x", qty = 1, quality = 1, texture = 1 } } }
    ctl.fire("LOOT_READY", true)
    T.eq(ns.tank.swimmers[#ns.tank.swimmers].itemID, 990009)
  end)
end)
