-- Probe tools added for the first client session: bench, comm test, reload test, and inferred
-- fishing windows. SYNTHETIC values only (99xxxx IDs, fake names).
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local function boot(saved)
  local env, ctl = W.new()
  local ns = W.boot(env, saved)
  return env, ctl, ns
end

T.describe("Bench", function()
  T.it("runs every stage, records frame rates, and cleans up", function()
    local env, ctl, ns = boot()
    ctl.displayToFile[ns.BENCH_DISPLAY_ID] = 991245 -- synthetic: the bench body "loads"
    local done
    T.truthy(ns.Bench:Run(ns.capture, function(r) done = r end))
    T.falsy(ns.Bench:Run(ns.capture), "a second run is refused while one runs")
    local frame = env.AzerothAquariumBenchFrame
    local onUpdate = frame:GetScript("OnUpdate")
    for _ = 1, (#ns.Bench.STAGES * ns.Bench.STAGE_SECONDS + 1) * 10 do
      if not frame:GetScript("OnUpdate") then break end
      ctl.framerate = 50
      onUpdate(frame, 0.1)
    end
    T.truthy(done, "finished")
    T.eq(#done.stages, #ns.Bench.STAGES)
    T.eq(done.stages[1].kind, "baseline")
    T.near(done.stages[2].fpsAvg, 50, 1e-9)
    T.eq(done.stages[4].n, 30)
    for _, st in ipairs(done.stages) do
      if st.kind ~= "baseline" then T.eq(st.loaded, st.n, st.kind .. st.n .. " loaded every model") end
    end
    T.eq(frame:IsShown(), false)
    T.eq(env.AzerothAquariumDB.capture.meta.bench.display, ns.BENCH_DISPLAY_ID)
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("CommTest", function()
  T.it("pings each distribution the player can use and records results and echoes", function()
    local env, ctl, ns = boot()
    ctl.guild = true
    local done
    ns.CommTest:Run(ns.capture, function(r) done = r end)
    T.truthy(ctl.prefixes.AzAqProbe)
    local types = {}
    for _, s in ipairs(ctl.addonSends) do types[s.chatType] = s.target or true end
    T.truthy(types.GUILD); T.eq(types.WHISPER, "Tester"); T.eq(types.PARTY, nil)
    ctl.fire("CHAT_MSG_ADDON", "AzAqProbe", "ping:GUILD", "GUILD", "Tester-Realm")
    ctl.fire("CHAT_MSG_ADDON", "OtherAddon", "secret stuff", "GUILD", "Someone")
    ctl.fire("CHAT_MSG_ADDON", "AzAqProbe", "ping:WHISPER", "WHISPER", "Tester")
    ctl.advance(6)
    T.truthy(done)
    T.eq(done.sends.GUILD, 0)
    T.eq(#done.received, 2)
    T.eq(done.received[1].fromSelf, true)
    T.eq(done.received[1].channel, "GUILD")
    local meta = env.AzerothAquariumDB.capture.meta.commTest
    T.eq(#meta.received, 2)
  end)
  T.it("records the documented registration result, refuses overlap, ignores late echoes", function()
    local env, ctl, ns = boot()
    local first = ns.CommTest:Run(ns.capture)
    T.eq(first.registered, 0)
    T.eq(ns.CommTest:Run(ns.capture), nil, "overlapping run refused")
    ctl.advance(6)
    ctl.fire("CHAT_MSG_ADDON", "AzAqProbe", "ping:WHISPER", "WHISPER", "Tester")
    T.eq(#env.AzerothAquariumDB.capture.meta.commTest.received, 0, "late echo ignored")
    local second = ns.CommTest:Run(ns.capture)
    T.eq(second.registered, 1, "re-registering reports DuplicatePrefix")
  end)
  T.it("uses PARTY or RAID depending on the group", function()
    local _, ctl, ns = boot()
    ctl.group, ctl.raid = true, true
    ns.CommTest:Run(ns.capture)
    local types = {}
    for _, s in ipairs(ctl.addonSends) do types[s.chatType] = true end
    T.truthy(types.RAID); T.eq(types.PARTY, nil)
  end)
end)

T.describe("Reload test", function()
  T.it("records a blocked ReloadUI", function()
    local env, ctl, ns = boot()
    ns.Probe:RequestReload()
    T.eq(ctl.reloadCalls, 1)
    ctl.fire("ADDON_ACTION_FORBIDDEN", "AzerothAquarium", "ReloadUI()")
    T.eq(env.AzerothAquariumDB.capture.meta.reloadTest.result, "blocked")
    T.eq(env.AzerothAquariumDB.capture.meta.reloadTest.blockedFn, "ReloadUI()")
  end)
  T.it("records no-reload when nothing happens within 2 s", function()
    local env, ctl, ns = boot()
    ns.Probe:RequestReload()
    ctl.advance(3)
    T.eq(env.AzerothAquariumDB.capture.meta.reloadTest.result, "no-reload")
  end)
  T.it("detects a successful reload on the next login", function()
    local env1 = boot()
    local saved = env1.AzerothAquariumDB
    saved.capture.meta.reloadTest = { requestedAt = env1.__ctl.serverTime - 5, result = "requested" }
    local env2 = boot({ AzerothAquariumDB = saved })
    T.eq(env2.AzerothAquariumDB.capture.meta.reloadTest.result, "reloaded")
  end)
end)

T.describe("Inferred fishing windows", function()
  local function loot(ctl, srcGuid)
    ctl.loot = { isFishing = false, slots = { { link = "|Hitem:990001::|h[x]|h", name = "x", qty = 1, quality = 1,
      texture = 1, sources = { srcGuid, 1 } } } }
  end
  T.it("accepts a game-object window right after a Fishing cast, flagged inferred", function()
    local env, ctl = boot()
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-9", 7620)
    ctl.advance(10)
    loot(ctl, "GameObject-0-1-2-3-990900-00AB")
    ctl.fire("LOOT_READY", true)
    local c = env.AzerothAquariumDB.capture.catches[1]
    T.truthy(c, "recorded")
    T.eq(c.inferred, true)
  end)
  T.it("rejects windows from items, or long after the cast", function()
    local env, ctl = boot()
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-9", 7620)
    loot(ctl, "Item-1-2-3-4-0000AB")
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(40)
    loot(ctl, "GameObject-0-1-2-3-990900-00AB")
    ctl.fire("LOOT_READY", true)
    T.eq(#env.AzerothAquariumDB.capture.catches, 0)
  end)
end)
