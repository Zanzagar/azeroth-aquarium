-- Sim/Companions.lua and Data/Companions.lua: the seven helpers, who may join and when, the slots, and what each one does.
-- Implements docs/design/brief.md#decided-brief-2026-12-01, points 2 and 5. Rules: docs/design/gdd.md:204 (K25), :238 (K59),
-- :525-535 and :929, :959 (the rungs); docs/design/owner-forks.md:103-105 (seasonal fish).
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local ns = {}
for _, file in ipairs({ "Sim/Rolls.lua", "Sim/Companions.lua", "Data/Constants.lua", "Data/Species.lua",
  "Data/Companions.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end
local Companions = ns.Companions

T.describe("Companion slots", function()
  -- gdd.md:204: "1 / 2 / 3 / 4 at Keeper 3 / 12 / 24 / 36, aquarium-wide".
  T.it("come at Keeper 3, 12, 24 and 36 once rung 6 has shipped", function()
    for _, case in ipairs({ { 1, 0 }, { 2, 0 }, { 3, 1 }, { 11, 1 }, { 12, 2 }, { 23, 2 }, { 24, 3 }, { 35, 3 }, { 36, 4 },
      { 50, 4 } }) do
      T.eq(Companions.slots(case[1], 6), case[2], "Keeper " .. case[1])
    end
  end)

  -- gdd.md:929: R2 brings "companion slot 1"; :959: R6 brings "slots 2-4".
  T.it("are never more than one before rung 6, and none before rung 2", function()
    for _, case in ipairs({ { 2, 0 }, { 3, 1 }, { 11, 1 }, { 12, 1 }, { 24, 1 }, { 36, 1 }, { 50, 1 } }) do
      T.eq(Companions.slots(case[1], 2), case[2], "rung 2, Keeper " .. case[1])
      T.eq(Companions.slots(case[1], 5), case[2], "rung 5, Keeper " .. case[1])
      T.eq(Companions.slots(case[1], 1), 0, "rung 1, Keeper " .. case[1])
    end
  end)
end)

-- An account that nothing keeps from a companion once rung 6 has shipped.
local function facts(change)
  local ctx = { level = 50, rung = 6, glimmer = 100000, pagesAtOne = 45, relicSets = 9, fish = {} }
  for key, value in pairs(change or {}) do ctx[key] = value end
  return ctx
end

-- gdd.md:238, in its order.
local ALL = { "steward", "gleaner", "croaker", "tender", "seer", "valet", "spirit" }

local function status(id, change) return Companions.status(Companions.newState(), id, facts(change)) end

T.describe("A companion", function()
  -- gdd.md:238: Keeper 3 / 6 / 14 / 18 / 36.
  T.it("is locked below its Keeper level, and open from it on", function()
    for id, level in pairs({ steward = 3, gleaner = 6, croaker = 14, tender = 18, spirit = 36 }) do
      T.deepEq({ status(id, { level = level - 1 }) }, { "locked", { level = level } }, id)
      T.eq(status(id, { level = level }), "open", id)
      T.eq(status(id, { level = 50 }), "open", id)
      T.eq(status(id, { level = level, pagesAtOne = 0, relicSets = 0 }), "open", id .. " needs nothing else")
    end
  end)

  -- gdd.md:238: "Ray seer: Codex, 10 pages at one star".
  T.it("that sees traits asks for ten pages at one star, and for no level", function()
    T.deepEq({ status("seer", { pagesAtOne = 9 }) }, { "locked", { pagesAtOne = 10 } })
    T.eq(status("seer", { pagesAtOne = 10, level = 1, relicSets = 0 }), "open")
    T.eq(status("seer", { pagesAtOne = 11 }), "open")
  end)

  -- gdd.md:238: "Makrura valet: 21,000; Keeper 15, or any 3 relic sets".
  T.it("that keeps house comes by either of its two roads", function()
    T.deepEq({ status("valet", { level = 14, relicSets = 2 }) }, { "locked", { level = 15, relicSets = 3 } })
    T.eq(status("valet", { level = 15, relicSets = 0 }), "open")
    T.eq(status("valet", { level = 1, relicSets = 3 }), "open")
  end)

  -- gdd.md:929: rung 2 brings the steward and the gleaner; :959: rung 6 "the full companion roster".
  T.it("waits for the rung that ships it, whatever else is there", function()
    for i, id in ipairs(ALL) do
      local rung = i <= 2 and 2 or 6
      T.deepEq({ status(id, { rung = rung - 1 }) }, { "locked", { rung = rung } }, id)
      T.eq(status(id, { rung = rung }), "open", id)
    end
    T.deepEq({ status("tender", { rung = 5, level = 1 }) }, { "locked", { rung = 6 } }, "the rung comes first")
  end)

  T.it("that does not exist is unknown", function() T.eq(status("shark"), "unknown") end)
end)

T.describe("Joining", function()
  -- gdd.md:238. The croaker is free (K109), and the ray seer asks for pages instead of a price.
  T.it("costs what the design says, and makes the companion owned", function()
    local price = { steward = 300, gleaner = 1500, croaker = 0, tender = 11200, seer = 0, valet = 21000, spirit = 42000 }
    local state = Companions.newState()
    for _, id in ipairs(ALL) do
      T.eq(Companions.join(state, id, facts({ glimmer = price[id] })), price[id], id)
      T.eq(Companions.status(state, id, facts({ level = 1, rung = 1 })), "owned", id)
    end
    T.eq(Companions.status(Companions.newState(), "steward", facts()), "open", "each account has its own")
  end)

  T.it("is refused without the Glimmer, by one that is closed or unknown, and a second time, and then nothing changes", function()
    for _, case in ipairs({ { "steward", { glimmer = 299 }, "glimmer" }, { "spirit", { glimmer = 41999 }, "glimmer" },
      { "gleaner", { level = 5 }, "locked" }, { "croaker", { rung = 5 }, "locked" }, { "shark", {}, "unknown" } }) do
      local state = Companions.newState()
      T.deepEq({ Companions.join(state, case[1], facts(case[2])) }, { nil, case[3] }, case[1])
      T.deepEq(state, Companions.newState(), case[1])
    end
    local state = Companions.newState()
    Companions.join(state, "steward", facts())
    T.deepEq({ Companions.join(state, "steward", facts()) }, { nil, "owned" })
    T.deepEq(state, { owned = { steward = true }, slotted = {}, clock = { croaker = 0, seer = 0 } })
  end)
end)

-- The saved `companions` of an account that owns these.
local function owning(ids)
  local state = Companions.newState()
  for _, id in ipairs(ids) do assert(Companions.join(state, id, facts())) end
  return state
end

T.describe("Placing", function()
  T.it("puts these companions in the slots in the place of all others", function()
    local state = owning(ALL)
    T.deepEq({ Companions.place(state, { "steward", "seer", "valet", "spirit" }, 36, 6) }, { true })
    T.deepEq(state.slotted, { "steward", "seer", "valet", "spirit" })
    T.deepEq({ Companions.place(state, { "gleaner" }, 3, 2) }, { true })
    T.deepEq(state.slotted, { "gleaner" })
    T.deepEq({ Companions.place(state, {}, 2, 2) }, { true }, "nobody needs no slot")
    T.deepEq(state.slotted, {})
  end)

  T.it("is refused for more than there are slots, one that is not owned, or one twice, and then nothing changes", function()
    local state = owning({ "steward", "gleaner", "croaker" })
    Companions.place(state, { "croaker" }, 50, 6)
    Companions.step(state, 299, { fish = {} })
    for _, case in ipairs({ { { "steward", "gleaner" }, 11, 6, "slots" }, { { "steward", "gleaner" }, 12, 5, "slots" },
      { { "gleaner" }, 2, 6, "slots" }, { { "tender" }, 50, 6, "unowned" }, { { "gleaner", "shark" }, 50, 6, "unowned" },
      { { "gleaner", "croaker", "gleaner" }, 50, 6, "twice" }, { { "croaker" }, 50, 5, "rung" } }) do
      T.deepEq({ Companions.place(state, case[1], case[2], case[3]) }, { false, case[4] })
      T.deepEq(state, { owned = { steward = true, gleaner = true, croaker = true }, slotted = { "croaker" },
        clock = { croaker = 299, seer = 0 } })
    end
  end)

  T.it("keeps a list of its own", function()
    local state, picked = owning({ "steward" }), { "steward" }
    Companions.place(state, picked, 3, 2)
    picked[1] = "spirit"
    T.deepEq(state.slotted, { "steward" })
  end)
end)

-- An account that owns all seven, with these in its slots.
local function with(ids)
  local state = owning(ALL)
  assert(Companions.place(state, ids, 50, 6))
  return state
end

-- Fish in each of the moods that ns.Care.mood names, the seasonal two (gdd.md:185) among them.
local function fish(id, mood, item) return { id = id, mood = mood, seasonal = ns.Species.of(item or 6291).seasonal } end
local TANK = { fish = { fish(4, "content"), fish(7, "peckish"), fish(8, "making"), fish(9, "sulking"),
  fish(12, "content", 13755), fish(13, "content", 13756), fish(15, "peckish", 13755), fish(21, "content") } }

T.describe("A step of played time", function()
  -- gdd.md:238: "feeds basic food to hungry fish". Hungry is Peckish or Sulking (gdd.md:181-182).
  T.it("has the steward feed each hungry fish, seasonal ones too, and nobody else", function()
    T.deepEq(Companions.step(with({ "steward" }), 1, TANK).feed, { 7, 9, 15 })
    T.deepEq(Companions.step(with({ "steward" }), 1, { fish = {} }).feed, {}, "an empty tank")
    T.deepEq(Companions.step(with({ "gleaner", "croaker", "seer", "tender" }), 1, TANK).feed, {}, "owned, but in no slot")
  end)

  -- gdd.md:238: "collects settled motes".
  T.it("has the gleaner sweep", function()
    T.eq(Companions.step(with({ "gleaner" }), 1, TANK).sweep, true)
    T.eq(Companions.step(with({ "steward", "croaker", "seer", "tender" }), 1, TANK).sweep, false, "owned, but in no slot")
  end)

  -- gdd.md:238: "every 5 min, each Content fish except a seasonal one sheds one extra mote".
  T.it("has the croaker draw a mote from each Content fish at every fifth minute, never from a seasonal one", function()
    for _, case in ipairs({ { 299, {} }, { 300, { 4, 21 } }, { 599, { 4, 21 } }, { 900, { 4, 21, 4, 21, 4, 21 } } }) do
      T.deepEq(Companions.step(with({ "croaker" }), case[1], TANK).extra, case[2], case[1] .. " seconds")
    end
    T.deepEq(Companions.step(with({ "steward", "gleaner", "seer", "tender" }), 900, TANK).extra, {}, "owned, but in no slot")
  end)

  T.it("leaves the croaker's rest of five minutes for the next", function()
    local state = with({ "steward", "croaker" })
    local function motes(seconds) return #Companions.step(state, seconds, { fish = { fish(4, "content") } }).extra end
    T.eq(motes(299), 0)
    T.eq(motes(1), 1)
    T.eq(motes(299), 0)
    T.eq(motes(302), 2)
    T.eq(motes(298), 0)
    T.eq(motes(1), 1)
  end)

  -- [T] in Data/Companions.lua. gdd.md:238 counts the time in a slot: out of it the clock stands still, and it loses nothing.
  T.it("does not count while the croaker is out of its slot", function()
    local state = with({ "croaker" })
    Companions.step(state, 200, TANK)
    Companions.place(state, {}, 50, 6)
    T.deepEq(Companions.step(state, 5000, TANK).extra, {})
    Companions.place(state, { "croaker" }, 50, 6)
    T.deepEq(Companions.step(state, 99, TANK).extra, {})
    T.deepEq(Companions.step(state, 1, TANK).extra, { 4, 21 })
  end)

  -- gdd.md:238: "reveals one hidden trait per 2 played h slotted".
  T.it("has the ray seer see one trait every two hours, the rest kept", function()
    local state = with({ "croaker", "seer" })
    local function due(seconds) return Companions.step(state, seconds, { fish = {} }).reveal end
    T.eq(due(7199), 0)
    T.eq(due(1), 1)
    T.eq(due(7199), 0)
    T.eq(due(7202), 2)
    T.eq(due(7198), 0)
    T.eq(due(1), 1)
    T.eq(Companions.step(with({ "steward", "gleaner", "croaker", "tender" }), 7200, TANK).reveal, 0, "owned, but in no slot")
  end)
end)

T.describe("The effects", function()
  local NONE = { spawnTime = 0, roe = 0, comfort = 0, setBonus = 0, visitorRolls = 1 }

  -- gdd.md:238: "Nursery spawning -25 % time, +1 roe", "+5 Comfort per chamber, set bonuses +5 %", "doubles visitor rolls".
  T.it("are those of the companions in a slot", function()
    T.deepEq(Companions.effects(with({ "tender" })), { spawnTime = -0.25, roe = 1, comfort = 0, setBonus = 0, visitorRolls = 1 })
    T.deepEq(Companions.effects(with({ "valet" })), { spawnTime = 0, roe = 0, comfort = 5, setBonus = 0.05, visitorRolls = 1 })
    T.deepEq(Companions.effects(with({ "spirit" })), { spawnTime = 0, roe = 0, comfort = 0, setBonus = 0, visitorRolls = 2 })
    T.deepEq(Companions.effects(with({ "spirit", "valet", "steward", "tender" })),
      { spawnTime = -0.25, roe = 1, comfort = 5, setBonus = 0.05, visitorRolls = 2 })
  end)

  T.it("are none for those that wait outside, and for the four that act in a step", function()
    T.deepEq(Companions.effects(owning(ALL)), NONE)
    T.deepEq(Companions.effects(with({ "steward", "gleaner", "croaker", "seer" })), NONE)
  end)
end)

T.describe("The look of a companion", function()
  -- docs/research/wow-assets.md:506, :519, :501, :527, :522 and :117, as gdd.md:529-535 gives them out.
  T.it("is its sourced display; the ray seer has none yet and is held", function()
    local displays = { steward = 1244, gleaner = 15369, croaker = 6296, tender = 129945, valet = 2835, spirit = 4907 }
    for i, row in ipairs(ns.CompanionsData.list) do
      T.eq(row.id, ALL[i], "their order")
      T.eq(row.display, displays[row.id], row.id)
      T.eq(row.held, row.id == "seer" or nil, row.id)
    end
    T.eq(#ns.CompanionsData.list, 7)
  end)

  -- gdd.md:537 and owner-forks.md:305-307: later looks, still to be designed.
  T.it("has a place of its own for each one's liveries and outfits, empty until they are designed", function()
    local seen = {}
    for _, row in ipairs(ns.CompanionsData.list) do
      for _, name in ipairs({ "livery", "outfit" }) do
        T.deepEq(row[name], {}, row.id .. "'s " .. name)
        T.falsy(seen[row[name]], row.id .. " shares its " .. name)
        seen[row[name]] = true
      end
    end
  end)
end)

-- A sound save: four in the slots, and both clocks at the last second before their time comes round.
local function sound()
  local state = with({ "croaker", "seer", "steward", "tender" })
  Companions.step(state, 299, TANK)
  Companions.step(state, 6900, TANK)
  return state
end

T.describe("Repair", function()
  T.it("leaves a sound one as it is", function()
    for _, state in ipairs({ sound(), Companions.newState(), owning(ALL) }) do
      T.deepEq(Companions.repair(state, 36, 6), {})
    end
    local state = sound()
    Companions.repair(state, 36, 6)
    T.deepEq(state, sound())
  end)

  T.it("takes out what nobody can own, and gives nobody back", function()
    local state = owning({ "steward", "gleaner" })
    state.owned.shark, state.owned.valet, state.owned.gleaner, state.owned[3] = true, 1, "true", true
    T.deepEq(Companions.repair(state, 50, 6), { "companions.owned.3 was damaged: now gone",
      "companions.owned.gleaner was damaged: now gone", "companions.owned.shark was damaged: now gone",
      "companions.owned.valet was damaged: now gone" })
    T.deepEq(state.owned, { steward = true })
  end)

  T.it("leaves in the slots what may be there: owned, once, and no more than there are slots", function()
    for _, case in ipairs({
      { { "shark", "steward" }, 50, 6, { "steward" }, "steward" },
      { { "shark", "steward" }, 3, 2, { "steward" }, "steward" }, -- the only slot is not lost to what nobody can read
      { { "steward", "valet" }, 50, 6, { "steward" }, "steward" },
      { { "steward", "steward", "gleaner" }, 50, 6, { "steward", "gleaner" }, "steward gleaner" },
      { { [2] = "gleaner", [9] = "steward" }, 50, 6, { "gleaner" }, "gleaner" },
      { { "steward", name = "gleaner" }, 50, 6, { "steward" }, "steward" },
      { { "croaker", "steward", "gleaner" }, 23, 6, { "croaker", "steward" }, "croaker steward" },
      { { "gleaner", "steward" }, 50, 5, { "gleaner" }, "gleaner" },
      { { "croaker", "steward" }, 50, 5, { "steward" }, "steward" }, -- gdd.md:959: the croaker ships with rung 6
      { { "steward" }, 2, 6, {}, "empty" },
      { { 7, false, {} }, 50, 6, {}, "empty" },
    }) do
      local state = owning({ "steward", "gleaner", "croaker" })
      state.slotted = case[1]
      T.deepEq(Companions.repair(state, case[2], case[3]), { "companions.slotted was damaged: now " .. case[5] })
      T.deepEq(state.slotted, case[4])
      T.deepEq(state.owned, { steward = true, gleaner = true, croaker = true }, "nobody's price is lost")
      T.deepEq(Companions.repair(state, case[2], case[3]), {}, "a second time")
    end
  end)

  -- An account can come back to a build before rung 6. The time in a slot was earned, so it waits there for that rung.
  T.it("keeps the croaker's clock when it takes him out of his slot before rung 6", function()
    for _, slotted in ipairs({ { "croaker" }, { "croaker", "steward" } }) do
      local state = owning({ "steward", "croaker" })
      Companions.place(state, slotted, 50, 6)
      Companions.step(state, 299, TANK)
      T.eq(#Companions.repair(state, 50, 5), 1, "only the slot")
      T.deepEq(state.slotted, { slotted[2] })
      T.deepEq(state.clock, { croaker = 299, seer = 0 })
      Companions.place(state, { "croaker" }, 50, 6)
      T.deepEq(Companions.step(state, 1, TANK).extra, { 4, 21 }, "his fifth minute, once he is back")
    end
  end)

  -- A clock beyond its interval would pay motes and reveals that no time in a slot earned.
  T.it("starts a damaged clock again", function()
    for _, bad in ipairs({ -1, 0.5, "7", 300, 2 ^ 53, 1 / 0, 0 / 0, false }) do
      local state = sound()
      state.clock.croaker = bad
      T.deepEq(Companions.repair(state, 50, 6), { "companions.clock.croaker was damaged: now 0" })
      T.deepEq(state.clock, { croaker = 0, seer = 7199 })
    end
    local state = sound()
    state.clock.seer = 7200
    T.deepEq(Companions.repair(state, 50, 6), { "companions.clock.seer was damaged: now 0" })
    T.deepEq(state.clock, { croaker = 299, seer = 0 })
    state.clock = {}
    T.eq(#Companions.repair(state, 50, 6), 2)
    T.deepEq(state.clock, { croaker = 0, seer = 0 })
  end)

  T.it("leaves no time on the clock of one that nobody owns, for it never had a slot", function()
    local state = owning({ "steward", "croaker" })
    state.clock = { croaker = 299, seer = 7199 }
    T.deepEq(Companions.repair(state, 50, 6), { "companions.clock.seer was damaged: now 0" })
    T.deepEq(state.clock, { croaker = 299, seer = 0 }, "an owned one keeps its own, out of its slot too")
    state.owned.croaker = "yes"
    T.deepEq(Companions.repair(state, 50, 6), { "companions.owned.croaker was damaged: now gone",
      "companions.clock.croaker was damaged: now 0" })
  end)

  T.it("puts a new table in the place of a lost one", function()
    local state = { owned = 5, clock = "x" }
    T.deepEq(Companions.repair(state, 50, 6), { "companions.owned was damaged: now a new one",
      "companions.slotted was damaged: now a new one", "companions.clock was damaged: now a new one" })
    T.deepEq(state, { owned = {}, slotted = {}, clock = { croaker = 0, seer = 0 } })
  end)
end)
