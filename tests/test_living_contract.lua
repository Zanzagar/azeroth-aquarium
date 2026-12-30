-- The Living Barrel contract (docs/design/living-barrel.md): the first two rungs' file lists, its names, and the compartment entry.
-- Stub-verified only. That Forever's compartment shows and calls the entry is ui-style.md section 9, probe 9.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

-- The new files, in the TOC's order. A data table sharing its name with a sim gets a suffix.
local NEW_FILES = {
  "Core/Clock.lua", "Core/Log.lua",
  "Sim/Pity.lua", "Sim/Resident.lua", "Sim/CatchRoll.lua", "Sim/Codex.lua", "Sim/KeepRule.lua", "Sim/Aquarium.lua",
  "Sim/Care.lua", "Sim/Rested.lua", "Sim/Production.lua", "Sim/Motes.lua", "Sim/Keeper.lua", "Sim/Game.lua",
  "Sim/Seed.lua", "Sim/Trip.lua", "Sim/Line.lua",
  "Sim/Bank.lua", "Sim/Offers.lua", "Sim/Talents.lua", "Sim/Orders.lua", "Sim/Pantry.lua", "Sim/Companions.lua",
  "Sim/Collections.lua", "Sim/Chamber.lua", "Sim/Decor.lua", "Sim/Stall.lua", "Sim/Feats.lua", "Sim/FeatFacts.lua",
  "Sim/Goals.lua", "Sim/Path.lua", "Sim/Tending.lua",
  "Data/Genes.lua", "Data/Species.lua", "Data/Pages.lua", "Data/KeeperPath.lua",
  "Data/Talents.lua", "Data/Orders.lua", "Data/Foods.lua", "Data/Companions.lua", "Data/Finds.lua",
  "Data/Chambers.lua", "Data/Decor.lua", "Data/Dishes.lua", "Data/Feats.lua",
  "Adapters/Living.lua", "Adapters/World.lua", "Adapters/Credit.lua", "Adapters/Ticker.lua",
  "UI/Kit.lua", "UI/KitParts.lua", "UI/TankBar.lua", "UI/MoteView.lua", "UI/Popups.lua", "UI/CatchToast.lua",
  "UI/LevelBanner.lua", "UI/TripSummary.lua", "UI/ResidentCard.lua", "UI/Roster.lua", "UI/CodexWindow.lua",
  "UI/FindsTab.lua", "UI/TrophyTab.lua", "UI/DecorView.lua", "UI/CompanionBar.lua", "UI/Ledger.lua",
  "UI/FeatToast.lua", "UI/GoalTracker.lua", "UI/PathWindow.lua", "UI/PathTrack.lua", "UI/PathOrders.lua",
  "UI/PathTalents.lua", "UI/PathFeats.lua", "UI/SupplyWindow.lua", "UI/StallTab.lua", "UI/Compartment.lua",
}
local DATA_NAMES = {
  ["Data/Talents.lua"] = "TalentsData", ["Data/Orders.lua"] = "OrdersData", ["Data/Companions.lua"] = "CompanionsData",
  ["Data/Decor.lua"] = "DecorData", ["Data/Feats.lua"] = "FeatsData",
}

-- The TOC's files as the client loads them, and each one's place in that order. loadAddon raises for a missing file.
local function load()
  local env, ctl = W.new()
  local ns = W.loadAddon(env)
  local place = {}
  for i, f in ipairs(ctl.files) do
    T.eq(place[f], nil, f .. " is listed once")
    place[f] = i
  end
  return ns, place, ctl
end

-- Every file named is in the TOC, each one after the one before it.
local function inOrder(place, files)
  for i, f in ipairs(files) do
    T.truthy(place[f], f .. " is in the TOC")
    if i > 1 then T.truthy(place[files[i - 1]] < place[f], files[i - 1] .. " loads before " .. f) end
  end
end

T.describe("The TOC", function()
  T.it("loads the first two rungs in order with distinct namespace tables", function()
    local ns, place = load()
    inOrder(place, NEW_FILES)
    local seen = {}
    for _, f in ipairs(NEW_FILES) do
      local name = DATA_NAMES[f] or f:match("([^/]+)%.lua$")
      T.eq(type(ns[name]), "table", "ns." .. name)
      T.eq(seen[ns[name]], nil, f .. " has its own table")
      seen[ns[name]] = f
    end
  end)

  T.it("leaves the engines and data of later rungs out", function()
    local _, place = load()
    for _, name in ipairs({ "Breeding", "Nursery", "Reveal", "Lineage", "Habitat", "Echo", "Boards", "Derby",
      "SocialModel", "Messages", "Look", "RenderGate", "Bodies", "Visitors", "Legends", "Events", "Quests",
      "Encounters", "Factions" }) do
      for _, layer in ipairs({ "Core", "Sim", "Data", "Adapters", "UI" }) do
        T.eq(place[layer .. "/" .. name .. ".lua"], nil, name)
      end
    end
  end)

  -- AGENTS.md and the TOC's own comment: pure files first, then the client's glue, then what draws, and Main last.
  T.it("loads the layers in order: Core, Sim, Data, Adapters, Capture, UI, Main", function()
    local _, _, ctl = load()
    local layers = {}
    for _, f in ipairs(ctl.files) do
      local layer = f:match("^(%a+)/") or f
      if layers[#layers] ~= layer then layers[#layers + 1] = layer end
    end
    T.deepEq(layers, { "Core", "Sim", "Data", "Adapters", "Capture", "UI", "Main.lua" })
  end)

  -- Spyglass (branch side/dc1-spyglass) runs these files unchanged. Its companion/scripts/copy-lua.mjs stops the build
  -- when the TOC lists them in another order.
  T.it("keeps the order of the six files Spyglass copies", function()
    local _, place = load()
    inOrder(place, { "Core/Init.lua", "Core/Util.lua", "Sim/Motion.lua", "Data/ModelCandidates.lua", "Data/Catalog.lua",
      "Data/Visuals.lua" })
  end)

  -- Its companion/test/drivers/aaq1-encode.lua loads the Core files up to the codec with nothing else.
  T.it("loads the codec before the new Core files", function()
    local _, place = load()
    inOrder(place, { "Core/Codec.lua", "Core/Clock.lua" })
    inOrder(place, { "Core/Codec.lua", "Core/Log.lua" })
  end)
end)

T.describe("A plain boot", function()
  -- The evidence build's modules at f441f4c. Later slices register more, so this asks only that these stay as they were.
  T.it("raises nothing, and the six evidence modules start in their order with their hooks", function()
    local env, ctl = W.new()
    W.boot(env)
    T.deepEq(ctl.errors, {})
    local capture = env.AzerothAquariumDB.capture
    T.deepEq(capture.errors, {})
    T.deepEq(capture.meta.modules.boot, { savedData = "ok", probe = "ok", tank = "ok" })
    local hooks = {
      { "Catch", "none", "ok" }, { "Comm", "ok", "ok" }, { "Export", "none", "ok" }, { "Away", "none", "ok" },
      { "SelfTest", "none", "ok" }, { "Options", "ok", "none" },
    }
    local old, order = {}, {}
    for i, h in ipairs(hooks) do old[h[1]], order[i] = true, h[1] end
    local seen = {}
    for _, name in ipairs(capture.meta.modules.order) do if old[name] then seen[#seen + 1] = name end end
    T.deepEq(seen, order)
    for _, h in ipairs(hooks) do
      T.eq(capture.meta.modules.OnAddonLoaded[h[1]], h[2], h[1] .. ":OnAddonLoaded")
      T.eq(capture.meta.modules.OnLogin[h[1]], h[3], h[1] .. ":OnLogin")
    end
  end)
end)

-- A logged-in client out of combat and instances, with the "When AFK" choice given. click() is a click on our line in
-- the addon compartment: the client calls the global the TOC names, with the addon's name and the mouse button
-- (UI/Blizzard_Minimap/Mainline/AddonCompartment.lua:106-128). flag() is /afk; goAway() is that and the 300 s without
-- presence that make ns.Away say away (Sim/Away.lua, PRESENCE_WINDOW). The three APIs stubbed here exist in the dump and
-- are shaped as in tests/test_away.lua, from ForeverAPI d7ba56e: UnitIsAFK(unit) -> bool (docs/systems/Unit.md:1345-1354);
-- IsInInstance() -> bool, string (docs/systems/Instance.md:135-142); InCombatLockdown is undocumented there
-- (docs/globals-undocumented.md:962), and Blizzard's own code reads one boolean from it.
local function client(choice)
  local env, ctl = W.new()
  local afk = false
  ctl.api("UnitIsAFK", function(unit) return unit == "player" and afk end)
  ctl.api("InCombatLockdown", function() return false end)
  ctl.api("IsInInstance", function() return false, "none" end)
  local ns = W.boot(env, { AzerothAquariumDB = { schema = 4, settings = { afk = choice, sound = true } } })
  local function click() env[ctl.toc.AddonCompartmentFunc]("AzerothAquarium", "LeftButton") end
  local function flag()
    afk = true
    ctl.fire("PLAYER_FLAGS_CHANGED", "player")
  end
  local function goAway()
    flag()
    ctl.advance(300)
    T.eq(ns.Away.IsAway(), true, "away")
  end
  return { env = env, ctl = ctl, ns = ns, click = click, flag = flag, goAway = goAway,
    frame = env.AzerothAquariumTankFrame }
end

T.describe("The addon compartment entry (ui-style.md row 29)", function()
  T.it("opens the tank and closes it again", function()
    local c = client("pause")
    T.eq(c.frame:IsShown(), false)
    c.click()
    T.eq(c.frame:IsShown(), true)
    T.eq(c.ns.TankWindow:IsWatching(), false, "the ordinary window")
    c.click()
    T.eq(c.frame:IsShown(), false)
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("counts as presence when it opens or closes the ordinary window, as every tank click does", function()
    local c = client("pause")
    c.goAway()
    c.click()
    T.eq(c.frame:IsShown(), true)
    T.eq(c.ns.Away.IsAway(), false, "opening it ends the AFK spell")
    c.ctl.advance(300)
    T.eq(c.ns.Away.IsAway(), true, "away again, the window still open")
    c.click()
    T.eq(c.frame:IsShown(), false)
    T.eq(c.ns.Away.IsAway(), false, "so does closing it")
    T.deepEq(c.ctl.errors, {})
  end)

  -- docs/design/asap-plan.md section 2.4 and docs/design/idle-progression.md section 2.1 (owner, 2026-12-13): a close
  -- of the Watch view by the player's own hand in an AFK spell leaves the tank paused and the view shut.
  T.it("closes the Watch view in an AFK spell and leaves the player away", function()
    local c = client("watch")
    c.goAway()
    T.eq(c.ns.TankWindow:IsWatching(), true, "Keep watch opened the view")
    c.click()
    T.eq(c.ns.TankWindow:IsWatching(), false)
    T.eq(c.frame:IsShown(), false, "the window is as it was before the view: closed")
    T.eq(c.ns.Away.IsAway(), true, "still the same AFK spell")
    T.eq(c.ns.Away.IsIdle(), true, "so the tank stays paused")
    -- After combat the view opens again, unless the player closed it in this spell (Sim/Away.lua, Machine:canOpen).
    c.ctl.fire("PLAYER_REGEN_DISABLED")
    c.ctl.fire("PLAYER_REGEN_ENABLED")
    T.eq(c.ns.TankWindow:IsWatching(), false, "and the view stays shut")
    T.deepEq(c.ctl.errors, {})
  end)

  -- Codex review, pass 2: closing a view the player had opened himself, 1 s before away would begin, was no presence, so
  -- Keep watch opened it again a second later. The lantern's close is one (TankWindow:ExitWatch): so is this click.
  T.it("counts as presence when it closes the Watch view with no AFK spell on", function()
    local c = client("watch")
    c.ctl.slash("watch")
    T.eq(c.ns.TankWindow:IsWatching(), true, "the player opened it")
    c.flag()
    c.ctl.advance(299)
    c.click()
    T.eq(c.ns.TankWindow:IsWatching(), false)
    c.ctl.advance(299)
    T.eq(c.ns.Away.IsAway(), false, "present for 300 s from the click")
    T.eq(c.ns.TankWindow:IsWatching(), false, "so the view stays shut")
    c.ctl.advance(1)
    T.eq(c.ns.Away.IsAway(), true, "then away")
    T.deepEq(c.ctl.errors, {})
  end)

  -- Codex review, pass 3: the view closes even when its evidence cannot be taken, and the click must still count.
  T.it("counts as presence when the Watch view's closing evidence fails", function()
    local c = client("watch")
    c.ctl.slash("watch")
    c.flag()
    c.ctl.advance(299)
    c.ns.Away.Record = function() error("no evidence", 0) end
    T.eq(T.raises(c.click), "no evidence")
    T.eq(c.ns.TankWindow:IsWatching(), false)
    c.ctl.advance(299)
    T.eq(c.ns.Away.IsAway(), false, "present for 300 s from the click")
  end)

  -- As /aquarium and the window's own buttons do (Main.lua, UI/TankWindow.lua: ns.Probe.Guard).
  T.it("records an error of its own in the capture, then raises it as before", function()
    local c = client("pause")
    c.ns.TankWindow.Toggle = function() error("no window", 0) end
    T.eq(T.raises(c.click), "no window")
    local errors = c.env.AzerothAquariumDB.capture.errors
    T.eq(#errors, 1)
    T.eq(errors[1].where, "compartment")
    T.eq(errors[1].msg, "no window")
  end)
end)
