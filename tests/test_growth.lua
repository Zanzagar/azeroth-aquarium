-- Sim/Nursery.lua: from a hatched fry to a grown fish. Implements docs/design/owner-forks.md#decided-played-hour-breeding-2026-12-07.
-- Rules: docs/design/gdd.md:413, :431, :437 and rows K3, K5, K13, K14, K19, K28, K41 and K52; Swift Fry: docs/design/keepers-path.md:205.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...
local ns = {}
for _, f in ipairs({ "Core/Util.lua", "Sim/Rolls.lua", "Sim/Genetics.lua", "Sim/Resident.lua", "Sim/Care.lua", "Sim/Aquarium.lua",
  "Sim/Breeding.lua", "Sim/Nursery.lua", "Data/Constants.lua", "Data/Genes.lua", "Data/Species.lua" }) do
  assert(loadfile("AzerothAquarium/" .. f))("AzerothAquarium", ns)
end
local Nursery, Genetics, defs = ns.Nursery, ns.Genetics, ns.Genes.defs

local HOUR = 3600

-- A plain Hardy fish's traits, but for the pairs that `with` names. Its tempo is the middle one, 0 hours.
local function traits(with)
  local g = { growth1 = { "0", "0" }, growth2 = { "0", "0" }, growth3 = { "0", "0" }, bounty1 = { "0", "0" }, bounty2 = { "0", "0" },
    hardiness = { "Hardy", "Hardy" }, temperament = { "Placid", "Placid" }, sheen = { "Plain", "Plain" }, mark = { "none", "none" },
    fertility = { "1", "1" }, tempo = { "1", "1" }, water = { "fresh", "fresh" } }
  for trait, pair in pairs(with or {}) do g[trait] = pair end
  return Genetics.serialize(defs, g)
end

-- A fry as Nursery.hatch saves it. 6291 is Brilliant Smallfish, 0.10 to 2.00 pounds (Data/Species.lua). fields: what is different.
local function fry(fields)
  local r = { item = 6291, at = "nursery", grade = 1, w = 10, q = 1, traits = traits(), stage = 1, careSec = 0, fedUntil = 0,
    makeUntil = 0, acc = 0, flags = 0, p1 = 11, p2 = 12, gen = 2, origin = { map = 0, ts = 0, n = 0, who = 0 } }
  for field, value in pairs(fields or {}) do r[field] = value end
  return r
end

T.describe("A fry", function()
  T.it("is a juvenile after two hours of care, to the second", function()
    local r = fry()
    T.eq(Nursery.stage(r, 0), 1)
    Nursery.care(r, 2 * HOUR - 1, "content")
    T.eq(Nursery.stage(r, 0), 1)
    Nursery.care(r, 1, "content")
    T.eq(Nursery.stage(r, 0), 2)
    T.eq(r.stage, 2, "saved")
  end)

  -- { hours its tempo adds, the seconds of care until it is grown }: K19's 6 hours, 2 less and 2 more.
  for name, case in pairs({ ["of a middle tempo"] = { 0, 21600 }, ["of the fastest"] = { -2, 14400 }, ["of the slowest"] = { 2, 28800 } }) do
    T.it("is grown after 6, 4 or 8 hours of care, to the second: one " .. name, function()
      local r = fry()
      Nursery.care(r, case[2] - 1, "content")
      T.eq(Nursery.stage(r, case[1]), 2)
      Nursery.care(r, 1, "content")
      T.eq(Nursery.stage(r, case[1]), 3)
    end)
  end

  T.it("gets on with it fed, Peckish or making up, and not while it sulks", function()
    local r = fry()
    for i, mood in ipairs({ "content", "making", "peckish" }) do
      Nursery.care(r, 600, mood)
      T.eq(r.careSec, i * 600, mood)
    end
    Nursery.care(r, 600, "sulking")
    T.eq(r.careSec, 1800)
  end)

  -- The played clock stands still for an idle player (K301), so none of its seconds come.
  T.it("does not grow while the player is idle", function()
    local r = fry({ careSec = 2 * HOUR - 1 })
    Nursery.care(r, 0, "content")
    T.eq(Nursery.stage(r, 0), 1)
  end)

  T.it("never grows back, however little care the save knows of", function()
    for stage = 2, 3 do
      for _, careSec in ipairs({ 0, 2 * HOUR }) do
        local r = fry({ stage = stage, careSec = careSec })
        Nursery.care(r, 1, "content")
        T.eq(Nursery.stage(r, 0), stage)
        T.eq(r.stage, stage, "saved")
      end
    end
  end)
end)

T.describe("A boost", function()
  -- The two copies of the tempo that adds so many hours.
  local TEMPO = { [-2] = { "0", "0" }, [-1] = { "0", "1" }, [0] = { "1", "1" }, [1] = { "1", "2" }, [2] = { "2", "2" } }

  -- The first second of care at which the fry is grown, looked at every ten minutes.
  local function grownAfter(r, tempoHours)
    for _ = 1, 100 do
      if Nursery.stage(r, tempoHours) == 3 then return r.careSec end
      Nursery.care(r, 600, "content")
    end
  end

  for kind, flag in pairs({ premiumFood = 16, swiftFry = 32 }) do -- its value in the saved flags
    T.it("saves a fry two hours, once: " .. kind, function()
      local r = fry()
      T.eq(Nursery.boost(r, kind), true)
      T.eq(Nursery.boost(r, kind), false, "a second time")
      T.eq(r.flags, flag)
      T.eq(Nursery.stage(r, 0), 2, "two hours older at once")
      T.eq(grownAfter(r, 0), 4 * HOUR)
    end)
  end

  T.it("adds to the other one, but the first two hours of care nobody is spared", function()
    for tempoHours, hours in pairs({ [2] = 4, [1] = 3, [0] = 2, [-1] = 2, [-2] = 2 }) do
      local r = fry()
      Nursery.boost(r, "swiftFry")
      Nursery.boost(r, "premiumFood")
      T.eq(grownAfter(r, tempoHours), hours * HOUR, "tempo " .. tempoHours)
    end
  end)

  T.it("cannot make a fry grow up before those two hours, to the second", function()
    local r = fry()
    Nursery.boost(r, "premiumFood")
    Nursery.boost(r, "swiftFry")
    Nursery.care(r, 2 * HOUR - 1, "content")
    T.eq(Nursery.stage(r, -2), 2)
    Nursery.care(r, 1, "content")
    T.eq(Nursery.stage(r, -2), 3)
  end)

  -- Between its last second of care and mature() the save still says 2.
  T.it("is not wasted on a fry whose hours are over, by its own tempo", function()
    for tempoHours, copies in pairs(TEMPO) do
      local r = fry({ stage = 2, careSec = (6 + tempoHours) * HOUR, traits = traits({ tempo = copies }) })
      T.eq(Nursery.boost(r, "premiumFood"), false, "tempo " .. tempoHours)
      T.eq(r.flags, 0)
      r.careSec = r.careSec - 1
      T.eq(Nursery.boost(r, "premiumFood"), true, "a second before, tempo " .. tempoHours)
    end
  end)

  T.it("is not wasted on a grown fish, and there are no others", function()
    local r = fry({ stage = 3 })
    T.eq(Nursery.boost(r, "premiumFood"), false)
    T.eq(Nursery.boost(r, "swiftFry"), false)
    T.eq(r.flags, 0)
    T.raises(function() Nursery.boost(fry(), "food") end, "no boost")
  end)

  -- Each comes at one of the hours 0 to 9 of its care, the food before Swift Fry in the same hour. By hour 9 every fry is grown,
  -- so that is never.
  T.it("helps at any hour until the fry is grown, and never lets it skip the juvenile stage", function()
    local runs = 0
    for tempoHours, copies in pairs(TEMPO) do
      for food = 0, 9 do
        for swift = 0, 9 do
          local name = ("tempo %d, food at %d, Swift Fry at %d"):format(tempoHours, food, swift)
          local r, seen = fry({ traits = traits({ tempo = copies }) }), "1"
          -- What the player can see: the stage after each thing that happens to it.
          local function look()
            local stage = Nursery.stage(r, tempoHours)
            if seen:sub(-1) ~= tostring(stage) then seen = seen .. stage end
            return stage
          end
          local function boost(kind)
            local isYoung = look() < 3
            T.eq(Nursery.boost(r, kind), isYoung, name)
          end
          for _ = 1, 40 do
            if r.careSec == food * HOUR then boost("premiumFood") end
            if r.careSec == swift * HOUR then boost("swiftFry") end
            if look() == 3 then break end
            Nursery.care(r, HOUR / 2, "content")
            look()
          end
          local hours = 2 -- the first half hour from here on at which its care and the boosts so far make up its 4 to 8 hours
          while hours + (food <= hours and 2 or 0) + (swift <= hours and 2 or 0) < 6 + tempoHours do hours = hours + 0.5 end
          T.eq(r.careSec, hours * HOUR, name)
          T.eq(seen, "123", name)
          runs = runs + 1
        end
      end
    end
    T.eq(runs, 500)
  end)
end)

T.describe("Growing up", function()
  -- The six copies of the three Growth traits, which add up to `sum`.
  local function growth(sum)
    local copies = {}
    for i = 1, 6 do
      local copy = math.min(3, sum)
      copies[i], sum = tostring(copy), sum - copy
    end
    return { growth1 = { copies[1], copies[2] }, growth2 = { copies[3], copies[4] }, growth3 = { copies[5], copies[6] } }
  end

  -- A juvenile that is due today.
  local function due(with, fields)
    local r = fry({ stage = 2, careSec = 6 * HOUR, traits = traits(with) })
    for field, value in pairs(fields or {}) do r[field] = value end
    return r
  end

  -- Each sum of the six copies, 0 to 18: sum / 18 is the place among wild fish. K13's shares give the grade: 15 % Runt (1), 25 %
  -- Slight, 30 % Sound, 22 % Hefty, 6 % Prize, 2 % Colossal (6). The weight in hundredths is 10 + 190 * (sum / 18)^2, by hand.
  T.it("gives the grade and the weight that a wild fish has at its place", function()
    local grades = { 1, 1, 1, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 4, 4, 4, 4, 5, 6 }
    local weights = { 10, 11, 12, 15, 19, 25, 31, 39, 48, 58, 69, 81, 94, 109, 125, 142, 160, 179, 200 }
    for sum = 0, 18 do
      local r = due(growth(sum))
      local fish = Nursery.mature(r)
      T.eq(fish.grade, grades[sum + 1], "the grade of sum " .. sum)
      T.eq(fish.w, weights[sum + 1], "the weight of sum " .. sum)
      T.eq(r.grade, fish.grade, "saved")
      T.eq(r.w, fish.w, "saved")
      T.eq(r.stage, 3, "saved")
    end
  end)

  T.it("gives the quality that its card adds up", function()
    local gleam = growth(18)
    gleam.sheen = { "Gleam", "Gleam" }
    local r = due(gleam)
    T.eq(Nursery.mature(r).q, 4, "Colossal 7 + Hardy 1 + Gleam 4 is Epic (K14)")
    T.eq(r.q, 4, "saved")
    T.eq(Nursery.mature(due(growth(13))).q, 2, "Hefty 3 + Hardy 1 is Uncommon")
    T.eq(Nursery.mature(due(growth(12))).q, 1, "Sound 2 + Hardy 1 is Common")
  end)

  T.it("pays 50 XP once, and asked again it is the same fish", function()
    local r = due(growth(9))
    T.deepEq(Nursery.mature(r), { grade = 3, w = 58, q = 1, xp = 50 })
    local before = ns.Util.deepCopy(r)
    T.deepEq(Nursery.mature(r), { grade = 3, w = 58, q = 1, xp = 0 })
    T.deepEq(r, before)
    r.stage = 2 -- a save changed by hand
    T.deepEq(Nursery.mature(r), { grade = 3, w = 58, q = 1, xp = 0 })
  end)

  T.it("pays a seasonal fish no XP", function()
    local winter = due(growth(18), { item = 13755 }) -- Raw Winter Squid: docs/research/forever-fishing.md:197
    T.deepEq(Nursery.mature(winter), { grade = 6, w = 900, q = 3, xp = 0 })
  end)

  T.it("comes up to two hours sooner or later by the two copies of its tempo", function()
    for pair, hours in pairs({ ["00"] = -2, ["01"] = -1, ["11"] = 0, ["20"] = 0, ["21"] = 1, ["22"] = 2 }) do
      T.eq(Nursery.tempoHours(due({ tempo = { pair:sub(1, 1), pair:sub(2, 2) } })), hours, pair)
    end
  end)

  T.it("waits until its own tempo says so", function()
    for tempo, hours in pairs({ ["0"] = 4, ["1"] = 6, ["2"] = 8 }) do
      local r = due({ tempo = { tempo, tempo } }, { careSec = hours * HOUR - 1 })
      local before = ns.Util.deepCopy(r)
      local fish, why = Nursery.mature(r)
      T.eq(fish, nil, "tempo " .. tempo)
      T.eq(why, "young")
      T.deepEq(r, before, "nothing changes")
      Nursery.care(r, 1, "content")
      T.eq(Nursery.mature(r).xp, 50, "tempo " .. tempo)
    end
  end)

  T.it("leaves a fish out of the wild as it was caught", function()
    local wild = ns.Resident.new({ item = 6291, grade = 7, w = 300, q = 4, traits = traits() }, "brook", {})
    wild.careSec = 9 * HOUR
    local before = ns.Util.deepCopy(wild)
    T.deepEq(Nursery.mature(wild), { grade = 7, w = 300, q = 4, xp = 0 })
    T.deepEq(wild, before)
  end)

  -- living-barrel.md section 7 keeps a fish whose traits nobody can read any more.
  T.it("comes to a fish whose traits cannot be read as well: a middle one, after six hours", function()
    local r = fry({ traits = "damaged", careSec = 6 * HOUR - 1, stage = 2 })
    T.eq(Nursery.tempoHours(r), 0)
    T.eq(select(2, Nursery.mature(r)), "young")
    Nursery.care(r, 1, "content")
    T.deepEq(Nursery.mature(r), { grade = 3, w = 58, q = 1, xp = 50 })
  end)
end)

T.describe("A grown fry", function()
  -- A save with Brookwater and the Reserve full, two fish in the tank that would spawn, and in the Nursery fry 21 to 23: one is
  -- grown, one a juvenile and one grown as well.
  local function crowded()
    local aq = ns.Aquarium.new()
    aq.nursery = Nursery.newState()
    for id = 1, 4 do aq.residents[id] = fry({ stage = 3, at = "brook", p1 = id * 100, p2 = id * 100 + 1 }) end
    for id = 5, 14 do aq.residents[id] = fry({ stage = 3, at = "reserve" }) end
    aq.residents[23] = fry({ careSec = 6 * HOUR, stage = 2, traits = traits({ sheen = { "Ghost", "Ghost" } }) })
    aq.residents[22] = fry({ careSec = 6 * HOUR - 1, stage = 2 })
    aq.residents[21] = fry({ careSec = 6 * HOUR, stage = 2 })
    aq.nextId = 24
    Nursery.mature(aq.residents[21])
    Nursery.mature(aq.residents[23])
    return aq
  end

  local function ids(list)
    local out = {}
    for i, fish in ipairs(list) do out[i] = fish.id end
    return table.concat(out, " ")
  end

  T.it("waits in the Nursery, the oldest first, and a younger one is not waiting yet", function()
    local aq = crowded()
    local list = Nursery.waiting(aq)
    T.eq(ids(list), "21 23")
    T.eq(list[2].r, aq.residents[23], "the saved one")
    T.eq(#Nursery.waiting(ns.Aquarium.new()), 0)
  end)

  local function room(aq) return { display = ns.Aquarium.free(aq, "brook"), reserve = ns.Aquarium.free(aq, "reserve") } end

  -- Whether fish 1 and 2 may spawn, or why not. The Nursery has slots enough.
  local function canPair(aq)
    local free = room(aq)
    local ok, why = ns.Breeding.canPair({ id = 1, r = aq.residents[1] }, { id = 2, r = aq.residents[2] }, { defs = defs, played = 0,
      moods = { [1] = "content", [2] = "content" }, chambers = aq.chambers, free = 1, waiting = #Nursery.waiting(aq),
      room = free.display + free.reserve })
    return ok or why
  end

  T.it("keeps its place and all it is while everything is full", function()
    local aq = crowded()
    local before = ns.Util.deepCopy(aq)
    for _, fish in ipairs(Nursery.waiting(aq)) do T.eq(Nursery.settle(fish.r, room(aq)), nil) end
    T.deepEq(aq, before)
    T.eq(canPair(aq), "room")
  end)

  T.it("moves out when there is room, into the tank before the Reserve, and only then may others spawn", function()
    local aq = crowded()
    ns.Aquarium.release(aq, 4, 1766000000)
    ns.Aquarium.release(aq, 14, 1766000000)
    T.eq(canPair(aq), "waiting")
    local first, second = aq.residents[21], aq.residents[23]
    T.eq(Nursery.settle(first, room(aq)), "display")
    T.eq(first.at, "brook")
    T.eq(ids(Nursery.waiting(aq)), "23")
    T.eq(canPair(aq), "waiting")
    T.eq(Nursery.settle(second, room(aq)), "reserve")
    T.eq(second.at, "reserve")
    T.eq(#Nursery.waiting(aq), 0)
    T.eq(canPair(aq), "room", "full again")
    ns.Aquarium.release(aq, 3, 1766000000)
    T.eq(canPair(aq), true)
  end)

  T.it("is the only one that moves: no juvenile does, and no fish that lives elsewhere", function()
    local free = { display = 1, reserve = 1 }
    local due = fry({ careSec = 6 * HOUR, stage = 2 }) -- it has no grade yet
    T.eq(Nursery.settle(due, free), nil)
    T.eq(due.at, "nursery")
    local settled = fry({ stage = 3, at = "reserve" })
    T.eq(Nursery.settle(settled, free), nil)
    T.eq(settled.at, "reserve")
  end)

  T.it("keeps its meal, and is left alone by the repair at the next login", function()
    local aq = crowded()
    ns.Aquarium.release(aq, 1, 1766000000)
    local r = aq.residents[21]
    r.fedUntil, r.flags = 7000, r.flags + 8 + 16 + 32
    T.eq(Nursery.settle(r, room(aq)), "display")
    T.eq(r.fedUntil, 7000)
    local before = ns.Util.deepCopy(aq)
    T.deepEq(ns.Aquarium.repair(aq, ns.Resident.check), {}, "notes")
    T.deepEq(aq, before)
  end)
end)

T.describe("From roe to a fish of the tank", function()
  T.it("a Frail gift of Tide's Favor grows up with both boosts, sulks on the way and keeps all it was born with", function()
    local aq = ns.Aquarium.new()
    aq.nursery = Nursery.newState()
    aq.nextId = 13
    local born = traits({ growth1 = { "3", "3" }, growth2 = { "3", "3" }, growth3 = { "3", "2" }, tempo = { "2", "1" } })
    aq.nursery.clutch[1] = { a = 11, b = 12, gen = 3, item = 6291, left = 0, roe = { { traits = born, frail = true, byPity = true } } }
    local r = Nursery.hatch(aq, 1, { 1 }, { hasCask = true, talents = {}, played = 1000 })[1].r
    local tempoHours = Nursery.tempoHours(r)
    T.eq(tempoHours, 1)

    Nursery.care(r, HOUR, "content")
    T.eq(Nursery.stage(r, tempoHours), 1)
    Nursery.boost(r, "premiumFood")
    T.eq(Nursery.stage(r, tempoHours), 2)
    Nursery.care(r, 5 * HOUR, "sulking")
    Nursery.boost(r, "swiftFry")
    Nursery.care(r, 2 * HOUR - 1, "peckish")
    T.eq(Nursery.stage(r, tempoHours), 2)
    Nursery.care(r, 1, "peckish")
    T.eq(Nursery.stage(r, tempoHours), 3, "3 hours of care and 4 of its boosts")

    T.deepEq(Nursery.mature(r), { grade = 5, w = 179, q = 2, xp = 50 })
    T.eq(Nursery.settle(r, { display = 1, reserve = 0 }), "display")
    -- Its flags: 4 the guarantee's, 8 Frail, 16 and 32 the boosts, 64 the XP it paid.
    T.deepEq(aq.residents[13], { item = 6291, at = "brook", grade = 5, w = 179, q = 2, traits = born, stage = 3, careSec = 3 * HOUR,
      fedUntil = 1000 + 20 * 60, makeUntil = 0, acc = 0, flags = 4 + 8 + 16 + 32 + 64, p1 = 11, p2 = 12, gen = 3,
      origin = { map = 0, ts = 0, n = 0, who = 0 } })
  end)
end)
