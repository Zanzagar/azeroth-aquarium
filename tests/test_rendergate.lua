-- Sim/RenderGate.lua: how much of the tank may be 3D, and which fish (gdd.md:213 and section 7).
-- Implements docs/design/owner-forks.md#decided-look-fallback-2026-12-01. Evidence tier: stub-verified.
local T = ...

-- The gate comes first, as in the TOC, where Sim loads before Data: it can take nothing from the others while it loads.
local function fresh()
  local ns = {}
  for _, f in ipairs({ "Sim/RenderGate.lua", "Sim/Look.lua", "Data/Constants.lua", "Data/Bodies.lua" }) do
    assert(loadfile("AzerothAquarium/" .. f))("AzerothAquarium", ns)
  end
  return ns.RenderGate
end

local function row(actors, fpsLoss, ms) return { actors = actors, fpsLoss = fpsLoss, ms = ms } end
local function good(actors) return row(actors, 0.01, 0.2) end
local function bad(actors) return row(actors, 0.20, 0.2) end

local function expectMode(rows, wanted, mode, count, msg)
  local gotMode, gotCount = fresh().mode(rows, wanted)
  T.eq(gotMode, mode, msg)
  T.eq(gotCount, count, msg)
end

T.describe("the gate", function()
  T.it("exactly 5 % of the frame rate and 1.0 ms a frame pass", function()
    expectMode({ row(12, 0.05, 1.0) }, 12, "full", 12)
    -- As the bench measures it: 60 frames a second without models and 57 with them.
    expectMode({ row(12, (60 - 57) / 60, 1.0) }, 12, "full", 12)
  end)

  T.it("a hair more of either does not", function()
    expectMode({ row(12, 0.05001, 0) }, 12, "icons", 0, "frame rate")
    expectMode({ row(12, 0, 1.001) }, 12, "icons", 0, "addon time")
  end)
end)

T.describe("full 3D", function()
  T.it("needs the count that is wanted to pass, and no larger one", function()
    expectMode({ good(5), good(12), bad(30) }, 12, "full", 12)
  end)

  T.it("a count between two measured ones is judged by the larger", function()
    expectMode({ good(5), good(15), bad(30) }, 12, "full", 12)
    expectMode({ bad(30), bad(15), good(5) }, 12, "focus", 5)
  end)

  T.it("is not for more than was measured", function()
    expectMode({ good(5), good(15) }, 16, "focus", 15)
  end)
end)

T.describe("Focus 3D", function()
  T.it("takes the largest count that passes, in whatever order the rows come", function()
    expectMode({ good(3), good(8), good(5), bad(15) }, 12, "focus", 8)
    expectMode({ bad(15), good(5), good(8), good(3) }, 12, "focus", 8)
  end)

  T.it("needs three actors: with two passing the tank has icons", function()
    expectMode({ good(3), bad(12) }, 12, "focus", 3)
    expectMode({ good(2), bad(3), bad(12) }, 12, "icons", 0)
  end)

  T.it("stays below the count that failed, though a larger one passed by luck", function()
    expectMode({ good(4), bad(12), good(15) }, 12, "focus", 4)
    expectMode({ bad(12), good(15) }, 12, "icons", 0)
  end)
end)

T.describe("no proof", function()
  T.it("no rows, or none that passes, means icons", function()
    expectMode({}, 12, "icons", 0)
    expectMode({ bad(5), bad(15) }, 12, "icons", 0)
  end)

  T.it("a cost that was not measured does not pass", function()
    expectMode({ good(5), row(12, 0.01, nil) }, 12, "focus", 5, "no addon time")
    expectMode({ good(5), row(12, nil, 0.2) }, 12, "focus", 5, "no frame rate")
  end)

  T.it("a count measured twice passes only if it passed both times", function()
    expectMode({ good(5), good(12), bad(12) }, 12, "focus", 5)
    expectMode({ good(5), bad(12), good(12) }, 12, "focus", 5)
  end)
end)

local FRENZY, SQUID = 6317, 13755
local function fish(id, q, legend) return { id = id, item = FRENZY, q = q, legend = legend } end

local function expectPick(list, cap, ctx, ids, msg)
  local want = {}
  for _, id in ipairs(ids) do want[id] = true end
  T.deepEq(fresh().pick(list, cap, ctx), want, msg)
end

T.describe("showcase fish", function()
  T.it("are the newest catch, Epic and better, Legends and the hovered fish; the others are icons", function()
    local list = { fish(1, 1), fish(2, 3), fish(3, 4), fish(4, 5), fish(5, 5, true), fish(6, 1), fish(7, 2) }
    expectPick(list, 12, { newest = 7, hovered = 6 }, { 3, 4, 5, 6, 7 })
    expectPick(list, 12, {}, { 3, 4, 5 }, "nothing hovered or new")
  end)

  T.it("without one, nothing is 3D", function()
    expectPick({ fish(1, 1), fish(2, 2), fish(3, 3) }, 12, {}, {})
    expectPick({}, 12, { hovered = 9 }, {}, "a fish that has left")
  end)

  T.it("over the cap, the hovered fish comes first, then the newest, Legends, quality and the lower id", function()
    -- Best first. By the later rules alone, each of the first four would come after the next one.
    local order = { fish(99, 1), fish(98, 1), fish(97, 5, true), fish(50, 5), fish(10, 4), fish(11, 4) }
    local list = { order[4], order[6], order[2], order[5], order[1], order[3] }
    for cap = 0, 7 do
      local ids = {}
      for i = 1, math.min(cap, #order) do ids[i] = order[i].id end
      expectPick(list, cap, { hovered = 99, newest = 98 }, ids, "cap " .. cap)
    end
  end)

  T.it("of five, a cap of three keeps three, and a hovered Common beats a Legend", function()
    local list = { fish(1, 5, true), fish(2, 5, true), fish(3, 5), fish(4, 4), fish(5, 1) }
    expectPick(list, 3, { hovered = 5 }, { 5, 1, 2 })
    expectPick(list, 1, { hovered = 5 }, { 5 })
  end)

  T.it("a fish that is hovered and new takes one place", function()
    expectPick({ fish(1, 4), fish(2, 1) }, 2, { hovered = 2, newest = 2 }, { 1, 2 })
  end)

  T.it("a fish without a body takes no place, though it is hovered", function()
    local list = { { id = 1, item = SQUID, q = 5 }, fish(2, 4), { id = 3, item = 990001, q = 1 } }
    expectPick(list, 1, { hovered = 1, newest = 3 }, { 2 })
  end)

  T.it("a cap below nothing is nothing, and the list keeps its order", function()
    local list = { fish(3, 4), fish(1, 5), fish(2, 5) }
    expectPick(list, -2, {}, {})
    expectPick(list, 2, {}, { 1, 2 })
    T.eq(list[1].id, 3)
    T.eq(list[2].id, 1)
  end)
end)

T.describe("the budget", function()
  T.it("every kind of actor but the fish takes its share of the cap", function()
    local gate = fresh()
    T.eq(gate.budget({ fish = 9 }, 12), 12, "fish alone")
    for _, kind in ipairs({ "companions", "visitors", "sparkles", "decor" }) do
      T.eq(gate.budget({ fish = 9, [kind] = 2 }, 12), 10, kind)
    end
    T.eq(gate.budget({ fish = 9, companions = 1, visitors = 2, sparkles = 3, decor = 4 }, 12), 2)
  end)

  T.it("never goes below nothing", function()
    T.eq(fresh().budget({ decor = 8, companions = 4 }, 5), 0)
  end)

  T.it("gives the showcase what the gate allows: in Focus 3D only its sparkles count beside it", function()
    local gate = fresh()
    local mode, cap = gate.mode({ good(5), good(8), bad(15) }, 13)
    T.eq(mode, "focus")
    local epics = {}
    for id = 1, 9 do epics[id] = fish(id, 4) end
    T.deepEq(gate.pick(epics, gate.budget({ fish = 9, sparkles = 5 }, cap), {}), { [1] = true, [2] = true, [3] = true })
  end)
end)
