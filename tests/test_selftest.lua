-- Capture/SelfTest.lua: the in-client self-test. Stub-verified: these runs prove that the constants the
-- file embeds are exactly what this headless Lua 5.1 computes, so when the real client's run records a
-- failed check, the client's Lua computes differently. Whether it does is a client question.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local GOLDEN = dofile("tests/aaq1_golden.lua")

local function boot()
  local env, ctl = W.new()
  local ns = W.boot(env)
  return env, ctl, ns
end

local function checkNames(ns)
  local out = {}
  for i, c in ipairs(ns.SelfTest.CHECKS) do out[i] = c.name end
  return out
end

T.describe("SelfTest", function()
  T.it("passes every check in the headless Lua 5.1: the embedded constants are what this Lua computes", function()
    local env, ctl, ns = boot()
    ns.SelfTest:Run("test", true)
    local r = env.AzerothAquariumDB.capture.meta.selftest
    T.truthy(r, "the run recorded its result")
    T.eq(r.mode, "full")
    T.deepEq(checkNames(ns), { "rolls.murmur3", "rolls.seedFrom", "rolls.stream", "genetics.cross",
      "genetics.roundtrip", "wire.codec", "wire.chunks", "codec.aaq1", "codec.aaq1.g3", "living.roll" })
    for _, c in ipairs(r.checks) do
      T.truthy(c.ok, c.name .. " failed: got " .. tostring(c.got) .. " want " .. tostring(c.want) .. " err " .. tostring(c.err))
    end
    T.eq(r.passed, 10)
    T.eq(r.failed, 0)
    T.eq(r.ok, true)
    T.eq(r.lua, "Lua 5.1")
    T.eq(#ctl.errors, 0)
  end)

  T.it("agrees with the outside sources its vectors come from", function()
    local _, _, ns = boot()
    local X = ns.SelfTest.EXPECTED
    T.eq(X["rolls.murmur3"], tostring(0xB0F57EE3), "SMHasher's published verification value")
    T.truthy(X["rolls.seedFrom"]:find("^2288071014,2147461709,"), "tests/test_rolls.lua's reference vectors")
    T.truthy(X["genetics.roundtrip"]:find(",Bl7sABBBAW$"), "tests/test_genetics.lua's golden string")
    T.eq(X["codec.aaq1"], GOLDEN.G2.line, "asap-plan.md Appendix B's G2")
    T.eq(X["codec.aaq1.g3"], GOLDEN.G3.line, "asap-plan.md Appendix B's G3")
    T.eq(X["living.roll"], '{"bloated":false,"caught":6291,"grade":3,"hardy":true,"home":true,"item":6291,"lunker":false,'
      .. '"parts":[["Sound",2],["Hardy",1]],"q":1,"score":3,"temperament":"Placid","traits":"Bn9GACBCBBAAACABACACAAABACAAu7",'
      .. '"unknown":false,"w":54}', "tests/test_catchroll.lua's first golden roll, by an independent Python model")
  end)

  T.it("runs the quick set at login, leaving out the slow SMHasher check, and records what it left out", function()
    local env, ctl = boot()
    local r = env.AzerothAquariumDB.capture.meta.selftest
    T.eq(r.trigger, "login")
    T.eq(r.mode, "quick")
    T.eq(r.passed, 9)
    T.eq(r.failed, 0)
    T.deepEq(r.skipped, { "rolls.murmur3" })
    T.eq(#ctl.errors, 0)
  end)

  T.it("runs the full set on /aquarium selftest, records the trigger, and prints a summary", function()
    local env, ctl = boot()
    ctl.slash("selftest")
    local r = env.AzerothAquariumDB.capture.meta.selftest
    T.eq(r.trigger, "command")
    T.eq(r.mode, "full")
    T.eq(r.skipped, nil)
    T.truthy(ctl.printed[#ctl.printed]:find("self-test: 10/10 passed", 1, true), ctl.printed[#ctl.printed])
  end)

  T.it("reports a mismatch with what it got and wanted, as a client whose Lua differs would", function()
    local env, ctl, ns = boot()
    ns.SelfTest.EXPECTED["rolls.seedFrom"] = "1,2,3"
    ctl.slash("selftest")
    local r = env.AzerothAquariumDB.capture.meta.selftest
    T.eq(r.ok, false)
    T.eq(r.failed, 1)
    local c = r.checks[2]
    T.eq(c.name, "rolls.seedFrom")
    T.eq(c.ok, false)
    T.eq(c.want, "1,2,3")
    T.truthy(c.got:find("^2288071014,"), c.got)
    T.truthy(ctl.printed[#ctl.printed]:find("FAILED: rolls.seedFrom", 1, true), ctl.printed[#ctl.printed])
  end)

  T.it("never lets an error escape: a missing module fails its own checks with the error", function()
    local env, ctl, ns = boot()
    ns.Wire = nil
    T.truthy(pcall(ctl.slash, "selftest"), "no error escaped")
    local r = env.AzerothAquariumDB.capture.meta.selftest
    T.eq(r.passed, 8)
    T.eq(r.failed, 2)
    T.truthy(r.checks[6].err and r.checks[6].err:find("Wire", 1, true), tostring(r.checks[6].err))
    T.eq(#ctl.errors, 0)
  end)

  -- P36's half that the owner's next login answers: whether the client's Lua writes AAQ 1 byte for byte (asap-plan.md
  -- section 2.9). The quick set runs both vectors, so no step of his is needed for them.
  T.it("shows at login an export codec that writes other bytes, in both its vectors", function()
    local env, ctl = W.new()
    local ns = W.loadAddon(env)
    local encode = ns.Codec.exportLine
    ns.Codec.exportLine = function(payload) return (encode(payload):gsub("%x$", "x")) end
    ctl.fire("ADDON_LOADED", "AzerothAquarium")
    ctl.fire("PLAYER_LOGIN")
    local r, failed = env.AzerothAquariumDB.capture.meta.selftest, {}
    for _, c in ipairs(r.checks) do if not c.ok then failed[#failed + 1] = c.name end end
    T.eq(r.trigger, "login")
    T.deepEq(failed, { "codec.aaq1", "codec.aaq1.g3" })
  end)

  T.it("is fast at login: the quick set takes under 5 ms of CPU here (the full set about 10)", function()
    local _, _, ns = boot()
    collectgarbage() -- or what the boot left is swept inside the time that is measured
    local t0 = os.clock()
    for _ = 1, 10 do ns.SelfTest:Run("login", false) end
    local each = (os.clock() - t0) / 10
    T.truthy(each < 0.005, ("took %.4f s"):format(each))
  end)

  -- The last two stand behind the timed test on purpose: before it, the garbage they leave adds 2 to 3 ms to its 5.
  -- This one: what a client that rolls otherwise would show, whichever part of the roll it is that differs.
  T.it("shows a roll with any other field, and one with a field more", function()
    local _, _, ns = boot()
    local roll, fields = ns.CatchRoll.roll, {}
    local function failsWith(change)
      ns.CatchRoll.roll = function(...)
        local out = roll(...)
        for name in pairs(out) do fields[name] = true end
        change(out)
        return out
      end
      local result = { checks = {}, passed = 0, failed = 0 }
      for _, check in ipairs(ns.SelfTest.CHECKS) do
        if check.name == "living.roll" then ns.SelfTest:RunCheck(check, result) end
      end
      return result.failed == 1
    end
    T.eq(failsWith(function() end), false)
    for name in pairs(fields) do
      T.truthy(failsWith(function(out) out[name] = nil end), name)
    end
    T.truthy(failsWith(function(out) out.w = 55 end))
    T.truthy(failsWith(function(out) out.w = "54" end), "a number as text")
    T.truthy(failsWith(function(out) out.hardy = "true" end), "a truth as text")
    T.truthy(failsWith(function(out) out.parts[1][2] = "2" end), "points as text")
    T.truthy(failsWith(function(out) out.speed = 1 end), "a field that no roll has today")
    T.truthy(failsWith(function(out) out.parts[2][2] = 2 end))
    T.truthy(failsWith(function(out) out.sheen = "Gleam" end))
    T.truthy(failsWith(function(out) out.forced = { prize = true } end))
  end)

  -- A client whose arithmetic differs in the last bit must not fail here for a weight on the edge between two hundredths.
  -- Sim/CatchRoll.lua's header gives the draws, docs/design/gdd.md:192 (K13) the odds, Data/Species.lua the range.
  T.it("rolls a weight that lies well inside its hundredth", function()
    local _, _, ns = boot()
    local roll, facts, pity = ns.CatchRoll.roll, nil, nil
    ns.CatchRoll.roll = function(...)
      facts, pity = ...
      return roll(...)
    end
    ns.SelfTest:Run("test", true)
    T.eq(pity, nil, "nothing is forced")
    local R = ns.Rolls
    local rng = R.newStream(R.seedFrom(R.seedFrom(facts.character, facts.item, facts.time, facts.n, facts.slot or 0), "grade"))
    T.truthy(rng() >= 0.08, "no Prize")
    local u = 0.92 * rng()
    local w = 10 + (200 - 10) * u * u
    T.eq(math.floor(w + 0.5), roll(facts).w)
    local fromEdge = math.abs(w - math.floor(w) - 0.5) -- the edges are the halves
    T.truthy(fromEdge >= 0.05, ("%.3f lies %.3f from an edge"):format(w, fromEdge))
  end)
end)
