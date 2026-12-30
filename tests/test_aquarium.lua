-- The aquarium: who lives where, Brookwater's frames, and what a repair does to a damaged save.
-- Shapes: docs/design/living-barrel.md sections 1 and 11. One account-wide tank:
-- docs/design/owner-forks.md#decided-tank-scope-2026-12-01. Nothing owned is ever lost: #decided-fish-care-2026-12-01.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Aquarium = ns.Aquarium

-- A resident as the contract shapes it. w tells one from another.
local function fish(w)
  return { item = 990001, grade = 3, w = w, q = 1, traits = "synthetic", stage = 3, careSec = 0, fedUntil = 1200,
    makeUntil = 0, acc = 0, flags = 0, origin = { map = 37, ts = 1766000000, n = 7, who = 0 } }
end

-- A new aquarium with so many fish on display and in the Reserve. Their ids run from 1, their weights from 101.
local function stocked(brook, reserve)
  local aq = Aquarium.new()
  for i = 1, brook + (reserve or 0) do
    Aquarium.add(aq, fish(100 + i), i <= brook and "brook" or "reserve")
  end
  return aq
end

local function list(aq, where) return table.concat(Aquarium.ids(aq, where), " ") end

T.describe("A new aquarium", function()
  T.it("is an empty Rain Barrel with ten Reserve places, in the contract's shape", function()
    T.deepEq(Aquarium.new(), { nextId = 1, chambers = { brook = { level = 1, floor = 0, part = 0 } }, residents = {},
      reserve = { slots = 10 }, released = {}, damaged = {} })
  end)

  T.it("has the Rain Barrel's four places", function()
    local aq = Aquarium.new()
    local name, level = Aquarium.frame(aq)
    T.eq(name, "Rain Barrel")
    T.eq(level, 1)
    T.eq(Aquarium.capacity(aq), 4)
    T.eq(Aquarium.free(aq, "brook"), 4)
    T.eq(Aquarium.free(aq, "reserve"), 10)
    T.deepEq(Aquarium.ids(aq, "brook"), {})
  end)
end)

T.describe("A fish that moves in", function()
  T.it("gets the next id, and the record it is saved as says where it lives", function()
    local aq = Aquarium.new()
    T.eq(Aquarium.add(aq, fish(101), "brook"), 1)
    T.eq(Aquarium.add(aq, fish(102), "reserve"), 2)
    T.eq(aq.nextId, 3)
    local saved = fish(101)
    saved.at = "brook"
    T.deepEq(aq.residents[1], saved)
    T.eq(aq.residents[2].at, "reserve")
    T.eq(Aquarium.free(aq, "brook"), 3)
    T.eq(Aquarium.free(aq, "reserve"), 9)
  end)

  T.it("is copied, so the caller's own record is neither changed nor kept", function()
    local aq, mine = Aquarium.new(), fish(101)
    Aquarium.add(aq, mine, "brook")
    T.deepEq(mine, fish(101))
    mine.w, mine.origin.map = 1, 1
    T.eq(aq.residents[1].w, 101)
    T.eq(aq.residents[1].origin.map, 37)
  end)

  T.it("is listed by its place, always in the order of the ids", function()
    local aq = Aquarium.new()
    aq.nextId = 90
    for i = 1, 13 do Aquarium.add(aq, fish(100 + i), i % 4 == 0 and "brook" or "reserve") end
    T.eq(list(aq, "brook"), "93 97 101")
    T.eq(list(aq, "reserve"), "90 91 92 94 95 96 98 99 100 102")
  end)

  T.it("is refused by a full barrel, and the four in it stay", function()
    local aq = stocked(4)
    local before = ns.Util.deepCopy(aq)
    local id, why = Aquarium.add(aq, fish(105), "brook")
    T.eq(id, nil)
    T.eq(why, "full")
    T.deepEq(aq, before)
    T.eq(Aquarium.add(aq, fish(105), "reserve"), 5, "the refusal used up no id")
  end)

  T.it("is refused by a full Reserve, and by a place that Living Barrel does not have", function()
    local aq = stocked(0, 10)
    local before = ns.Util.deepCopy(aq)
    for _, where in ipairs({ "reserve", "nursery" }) do
      local id, why = Aquarium.add(aq, fish(111), where)
      T.eq(id, nil, where)
      T.eq(why, "full", where)
    end
    T.eq(Aquarium.free(aq, "reserve"), 0)
    T.eq(Aquarium.free(aq, "nursery"), 0)
    T.deepEq(aq, before)
    local open = Aquarium.new()
    local id, why = Aquarium.add(open, fish(101), "nursery")
    T.eq(id, nil, "with room everywhere else")
    T.eq(why, "full")
    T.eq(Aquarium.free(open, "nursery"), 0)
    T.deepEq(open, Aquarium.new())
  end)

  -- A repair at login puts nextId right. Should one ever be missed, no fish pays for it.
  T.it("never takes an id that a fish has, whatever nextId says", function()
    local aq = stocked(2)
    aq.released[1], aq.nextId = { id = 3, r = fish(103), at = 5 }, 1
    T.eq(Aquarium.add(aq, fish(104), "reserve"), 4)
    T.eq(Aquarium.add(aq, fish(105), "reserve"), 5)
    T.eq(list(aq, "brook") .. " / " .. list(aq, "reserve"), "1 2 / 4 5")
    T.eq(aq.residents[1].w .. " " .. aq.residents[2].w, "101 102")
  end)
end)

-- What an act answers, and the display and the Reserve after it: "true: 1 2 / 3" or "nil full: 1 2 / 3".
local function after(aq, ok, why)
  return tostring(ok) .. (why and " " .. why or "") .. ": " .. list(aq, "brook") .. " / " .. list(aq, "reserve")
end

T.describe("Moving a fish", function()
  T.it("goes either way while there is room, and changes nothing else about it", function()
    local aq = stocked(2, 2)
    T.eq(after(aq, Aquarium.move(aq, 3, "brook")), "true: 1 2 3 / 4")
    T.eq(after(aq, Aquarium.move(aq, 1, "reserve")), "true: 2 3 / 1 4")
    for id = 1, 4 do
      local was = fish(100 + id)
      was.at = (id == 2 or id == 3) and "brook" or "reserve"
      T.deepEq(aq.residents[id], was)
    end
    T.eq(aq.nextId, 5)
    T.eq(after(aq, Aquarium.move(aq, 1, "nursery")), "nil full: 2 3 / 1 4", "a place that Living Barrel does not have")
  end)

  T.it("is refused into a full place, out of a wrong id and to where the fish is", function()
    local aq = stocked(4, 10)
    local before = ns.Util.deepCopy(aq)
    local same = ": 1 2 3 4 / 5 6 7 8 9 10 11 12 13 14"
    T.eq(after(aq, Aquarium.move(aq, 5, "brook")), "nil full" .. same)
    T.eq(after(aq, Aquarium.move(aq, 1, "reserve")), "nil full" .. same)
    T.eq(after(aq, Aquarium.move(aq, 1, "nursery")), "nil full" .. same)
    T.eq(after(aq, Aquarium.move(aq, 99, "brook")), "nil gone" .. same)
    T.eq(after(aq, Aquarium.move(aq, nil, "brook")), "nil gone" .. same)
    T.eq(after(aq, Aquarium.move(aq, 1, "brook")), "nil there" .. same, "though it is full")
    T.eq(after(aq, Aquarium.move(aq, 14, "reserve")), "nil there" .. same)
    T.deepEq(aq, before)
  end)
end)

T.describe("Swapping two fish", function()
  T.it("trades their places in one step, with both places full", function()
    local aq = stocked(4, 10)
    T.eq(after(aq, Aquarium.swap(aq, 9, 2)), "true: 1 3 4 9 / 2 5 6 7 8 10 11 12 13 14")
    T.eq(aq.residents[9].w, 109)
    T.eq(aq.residents[2].w, 102)
    T.eq(aq.nextId, 15)
  end)

  T.it("works with room as well", function()
    local aq = stocked(1, 1)
    T.eq(after(aq, Aquarium.swap(aq, 2, 1)), "true: 2 / 1")
  end)

  T.it("is refused as a whole when either fish is gone or already there", function()
    local aq = stocked(2, 2)
    local before = ns.Util.deepCopy(aq)
    local same = ": 1 2 / 3 4"
    T.eq(after(aq, Aquarium.swap(aq, 99, 1)), "nil gone" .. same)
    T.eq(after(aq, Aquarium.swap(aq, 3, 99)), "nil gone" .. same)
    T.eq(after(aq, Aquarium.swap(aq, 2, 1)), "nil there" .. same, "both are on display")
    T.eq(after(aq, Aquarium.swap(aq, 3, 4)), "nil there" .. same, "both are in the Reserve")
    T.eq(after(aq, Aquarium.swap(aq, 1, 3)), "nil there" .. same, "the wrong way round")
    T.eq(after(aq, Aquarium.swap(aq, 1, 1)), "nil there" .. same)
    T.deepEq(aq, before)
  end)

  -- living-barrel.md section 7: Living Barrel moves no fish in a place it does not have.
  T.it("and moving leave a fish alone that a later rung put in another place", function()
    local aq = stocked(1, 1)
    aq.residents[1].at, aq.residents[2].at = "nursery", "nursery"
    Aquarium.add(aq, fish(103), "brook")
    Aquarium.add(aq, fish(104), "reserve")
    local before = ns.Util.deepCopy(aq)
    T.eq(after(aq, Aquarium.move(aq, 1, "reserve")), "nil gone: 3 / 4")
    T.eq(after(aq, Aquarium.move(aq, 1, "nursery")), "nil gone: 3 / 4")
    T.eq(after(aq, Aquarium.swap(aq, 1, 3)), "nil gone: 3 / 4")
    T.eq(after(aq, Aquarium.swap(aq, 4, 2)), "nil gone: 3 / 4")
    T.deepEq(aq, before)
  end)
end)

-- An aquarium with the frame of one level, and a purse.
local function shop(level, glimmer)
  local aq = stocked(3, 2)
  aq.chambers.brook.level = level
  return aq, { glimmer = glimmer }
end

T.describe("Brookwater's next frame", function()
  -- K26: gdd.md:205 and :490; the levels it goes on sale at also in keepers-path.md:166, :169 and :172.
  T.it("is each of the four in turn, at its price and its Keeper level", function()
    local seen = {}
    for level = 1, 4 do
      local aq, wallet = shop(level, 11200)
      local f = Aquarium.nextFrame(aq, wallet, 12)
      T.eq(f.can, true)
      T.eq(f.why, nil)
      seen[level] = table.concat({ f.level, f.name, f.capacity, f.cost, f.keeper }, " ")
    end
    T.deepEq(seen, { "2 Banded Cask 6 300 1", "3 Glass Tank 8 900 4", "4 Reef Tank 10 4200 7", "5 Grand Basin 12 11200 12" })
    T.eq(Aquarium.nextFrame(shop(5, 11200), { glimmer = 99999 }, 12), nil, "nothing after the last")
  end)

  T.it("says what is missing, the Keeper level before the Glimmer", function()
    local function why(level, glimmer, keeper)
      local aq, wallet = shop(level, glimmer)
      local f = Aquarium.nextFrame(aq, wallet, keeper)
      return tostring(f.can) .. " " .. tostring(f.why)
    end
    T.eq(why(1, 299, 1), "false glimmer")
    T.eq(why(1, 300, 1), "true nil")
    T.eq(why(2, 899, 3), "false keeper")
    T.eq(why(2, 900, 3), "false keeper")
    T.eq(why(2, 899, 4), "false glimmer")
    T.eq(why(2, 900, 4), "true nil")
    T.eq(why(3, 4200, 6), "false keeper")
    T.eq(why(3, 4199, 7), "false glimmer")
    T.eq(why(3, 4200, 7), "true nil")
    T.eq(why(4, 11200, 11), "false keeper")
    T.eq(why(4, 11199, 12), "false glimmer")
    T.eq(why(4, 11200, 12), "true nil")
  end)
end)

T.describe("Buying a frame", function()
  T.it("costs 300 Glimmer and makes four places six, with the same fish in the same order", function()
    local aq, wallet = stocked(4, 1), { glimmer = 300 }
    local before = ns.Util.deepCopy(aq)
    T.eq(Aquarium.capacity(aq), 4)
    T.eq(Aquarium.buy(aq, wallet, 1), true)
    T.eq(wallet.glimmer, 0)
    T.eq(Aquarium.capacity(aq), 6)
    T.eq(Aquarium.free(aq, "brook"), 2)
    T.eq(Aquarium.frame(aq), "Banded Cask")
    T.eq(list(aq, "brook"), "1 2 3 4")
    before.chambers.brook.level = 2
    T.deepEq(aq, before, "nothing but the level has changed")
    T.eq(Aquarium.add(aq, fish(106), "brook"), 6, "a fifth fish fits now")
  end)

  T.it("changes nothing when it is refused", function()
    local function refused(level, glimmer, keeper)
      local aq, wallet = shop(level, glimmer)
      local before = ns.Util.deepCopy(aq)
      local ok, why = Aquarium.buy(aq, wallet, keeper)
      T.eq(ok, nil)
      T.deepEq(aq, before)
      T.eq(wallet.glimmer, glimmer)
      return why
    end
    T.eq(refused(1, 299, 1), "glimmer")
    T.eq(refused(2, 900, 3), "keeper")
    T.eq(refused(5, 99999, 12), "max")
  end)

  T.it("goes on frame by frame up to the last, and takes each price once", function()
    local aq, wallet = Aquarium.new(), { glimmer = 16605 }
    local names = {}
    for i = 1, 4 do
      T.eq(Aquarium.buy(aq, wallet, 12), true)
      names[i] = table.concat({ Aquarium.frame(aq) }, " ")
    end
    local ok, why = Aquarium.buy(aq, { glimmer = 99999 }, 12)
    T.eq(tostring(ok) .. " " .. why, "nil max")
    T.deepEq(names, { "Banded Cask 2", "Glass Tank 3", "Reef Tank 4", "Grand Basin 5" })
    T.eq(Aquarium.capacity(aq), 12)
    T.eq(wallet.glimmer, 5)
  end)
end)

local check = ns.Resident.check

-- Repairs, and holds that a second repair finds nothing. Returns the notes in one line.
local function repair(aq)
  local notes = Aquarium.repair(aq, check)
  local once = ns.Util.deepCopy(aq)
  T.deepEq(Aquarium.repair(aq, check), {}, "a second repair")
  T.deepEq(aq, once, "a second repair")
  return table.concat(notes, ", ")
end

-- living-barrel.md section 1: every number is whole, at least 0 and below 2^53, and a repair treats any other as damaged.
local DAMAGED = { -1, 0.5, 0 / 0, 1 / 0, 2 ^ 53, "7", true, {} }

T.describe("Repairing a sound aquarium", function()
  T.it("changes nothing and has nothing to say", function()
    local aq = stocked(4, 3)
    local r = aq.residents[2]
    r.name, r.iq, r.origin.slot, r.flags, r.acc, r.careSec = "Bubbles", 1, 3, 7, 3599999, 86400
    aq.chambers.brook = { level = 5, floor = 480, part = 19 }
    aq.nextId = 40
    local before = ns.Util.deepCopy(aq)
    T.eq(repair(aq), "")
    T.deepEq(aq, before)
    T.eq(repair(Aquarium.new()), "")
  end)

  T.it("keeps what a later rung saved: other chambers, places, stages, flags and fields", function()
    local aq = stocked(1, 1)
    for _, r in ipairs(aq.residents) do r.stage, r.flags, r.p1, r.origin.lure = 1, 72, 12, 5 end
    aq.residents[1].at = "nursery"
    aq.chambers.salt = { level = 2, floor = 9, half = 1, theme = "kelp" }
    aq.chambers.brook.theme, aq.nursery, aq.reserve.slots = "reeds", { slots = 1 }, 70
    local before = ns.Util.deepCopy(aq)
    T.eq(repair(aq), "")
    T.deepEq(aq, before)
    T.eq(Aquarium.free(aq, "reserve"), 69, "the places it paid for")
  end)

  -- living-barrel.md section 7: such a fish keeps its record as it is. Only what cannot be a fish at all is set aside.
  T.it("does not judge the fields of a fish in a place that Living Barrel does not have", function()
    local aq = stocked(0, 3)
    for id = 1, 3 do
      local r = aq.residents[id]
      r.at, r.careSec, r.flags, r.name, r.iq = "nursery", nil, "frail", "a name of more than twenty-four bytes", 9
      r.origin = { lure = 5, parents = "4;9" }
    end
    aq.residents[3].w = nil
    aq.residents["2"], aq.residents[2] = aq.residents[2], nil
    local one, two = ns.Util.deepCopy(aq.residents[1]), ns.Util.deepCopy(aq.residents["2"])
    T.eq(repair(aq), "aquarium.residents.3 was set aside: bad w, aquarium.residents.4 is a new id: the old one was damaged")
    T.deepEq(aq.residents, { [1] = one, [4] = two })
  end)
end)

T.describe("Repairing Brookwater and the Reserve", function()
  local function chamber(level, floor, part)
    local aq = Aquarium.new()
    aq.chambers.brook = { level = level, floor = floor, part = part }
    local notes = repair(aq)
    local c = aq.chambers.brook
    return c.level .. " " .. c.floor .. " " .. c.part .. ": " .. notes
  end

  T.it("keeps every whole twentieth of a Glimmer and clears a missing or excessive part", function()
    for part = 0, 19 do T.eq(chamber(3, 7, part), "3 7 " .. part .. ": ") end
    T.eq(chamber(3, 7, nil), "3 7 0: aquarium.chambers.brook.part was damaged: now 0")
    T.eq(chamber(3, 7, 20), "3 7 0: aquarium.chambers.brook.part was damaged: now 0")
  end)

  T.it("takes the lowest legal value for a damaged one, never a larger frame or Glimmer", function()
    T.eq(chamber("3", 7, 1), "1 7 1: aquarium.chambers.brook.level was damaged: now 1")
    T.eq(chamber(3, 7.5, 1), "3 0 1: aquarium.chambers.brook.floor was damaged: now 0")
    for _, bad in ipairs(DAMAGED) do
      T.eq(chamber(bad, 7, 1):sub(1, 6), "1 7 1:", "level " .. tostring(bad))
      T.eq(chamber(3, bad, 1):sub(1, 6), "3 0 1:", "floor " .. tostring(bad))
      T.eq(chamber(3, 7, bad):sub(1, 6), "3 7 0:", "part " .. tostring(bad))
    end
    T.eq(chamber(0, 0, 0):sub(1, 6), "1 0 0:")
    T.eq(chamber(6, 0, 0):sub(1, 6), "1 0 0:", "there is no sixth frame")
    T.eq(chamber(nil, nil, nil):sub(1, 6), "1 0 0:")
  end)

  T.it("gives the Reserve its ten places back, and never more", function()
    for _, bad in ipairs({ -1, 0, 9, 10.5, 71, 2 ^ 53, 0 / 0, "20", {} }) do
      local aq = Aquarium.new()
      aq.reserve.slots = bad
      T.eq(repair(aq), "aquarium.reserve.slots was damaged: now 10", tostring(bad))
      T.eq(aq.reserve.slots, 10, tostring(bad))
    end
  end)

  T.it("makes a missing table anew, empty, and leaves the others as they are", function()
    local aq = stocked(2, 1)
    aq.chambers.brook, aq.reserve, aq.released, aq.damaged = nil, "x", 5, nil
    T.eq(repair(aq), "aquarium.reserve was damaged: now a new one, aquarium.released was damaged: now a new one, "
      .. "aquarium.damaged was damaged: now a new one, aquarium.chambers.brook was damaged: now a new one")
    T.deepEq(aq, stocked(2, 1))
    aq.chambers, aq.residents = nil, 7
    T.eq(repair(aq), "aquarium.chambers was damaged: now a new one, aquarium.residents was damaged: now a new one")
    local empty = Aquarium.new()
    empty.nextId = 4
    T.deepEq(aq, empty)
    local nothing = {}
    repair(nothing)
    T.deepEq(nothing, Aquarium.new())
  end)
end)

T.describe("A resident that cannot be a fish", function()
  T.it("is set aside with everything it held and the reason, and takes no place", function()
    local aq = stocked(4, 1)
    aq.residents[2].w = "heavy"
    aq.residents[5] = "a fish, once"
    aq.residents[2].name = "Bubbles"
    local found = ns.Util.deepCopy(aq.residents[2])
    aq.damaged[1] = { id = 77, r = "older", why = "bad item" }
    aq.nextId = 78
    T.eq(repair(aq), "aquarium.residents.2 was set aside: bad w, aquarium.residents.5 was set aside: not a table")
    T.deepEq(aq.damaged, { { id = 77, r = "older", why = "bad item" }, { id = 2, r = found, why = "bad w" },
      { id = 5, r = "a fish, once", why = "not a table" } })
    T.eq(list(aq, "brook") .. " / " .. list(aq, "reserve"), "1 3 4 / ")
    T.eq(Aquarium.free(aq, "brook"), 1)
    T.eq(Aquarium.add(aq, fish(106), "brook"), 78)
  end)

  T.it("that was set aside earlier loses an id that is none, and nothing else", function()
    for _, bad in ipairs({ -2, 0, 0.5, 0 / 0, 2 ^ 53, "7", true, false }) do
      local aq = Aquarium.new()
      aq.nextId = 10
      aq.damaged = { { id = 3, r = "older", why = "bad item" }, { id = bad, r = "old", why = "bad w" }, 5 }
      T.eq(repair(aq), "aquarium.damaged.id was damaged: dropped", tostring(bad))
      T.deepEq(aq.damaged, { { id = 3, r = "older", why = "bad item" }, { r = "old", why = "bad w" }, 5 })
      T.eq(aq.nextId, 10)
    end
  end)

  -- A resident keeps its id. Of two records set aside with one id the first keeps it, by the order of the saved keys. The
  -- list comes back without holes, whatever order the client loads it in.
  T.it("that was set aside earlier loses an id that another fish has, and nothing else", function()
    for _, order in ipairs({ { 1, 2, 3, 4, 5 }, { 5, 4, 3, 2, 1 } }) do
      local aq, rows = stocked(2), {}
      rows[1] = { 2, { id = 1, r = "older", why = "bad item" } }
      rows[2] = { 3, { id = 8, r = "first", why = "bad w" } }
      rows[3] = { 20, { id = 8, r = "second", why = "bad w" } }
      rows[4] = { "3", { id = 8, r = "third", why = "bad w" } }
      rows[5] = { "a", { id = 9, r = "alone", why = "bad w" } }
      for _, i in ipairs(order) do aq.damaged[rows[i][1]] = rows[i][2] end
      aq.nextId = 10
      T.eq(repair(aq), "aquarium.damaged.1 lost its id: another fish has it, aquarium.damaged.8 lost its id: another fish has it, "
        .. "aquarium.damaged.8 lost its id: another fish has it")
      T.deepEq(aq.damaged, { { r = "older", why = "bad item" }, { id = 8, r = "first", why = "bad w" },
        { r = "second", why = "bad w" }, { r = "third", why = "bad w" }, { id = 9, r = "alone", why = "bad w" } })
      T.eq(list(aq, "brook"), "1 2")
    end
  end)

  T.it("goes behind those set aside earlier, also where that list has a hole", function()
    for _, order in ipairs({ { 1, 3, 4, 5 }, { 5, 4, 3, 1 }, { 4, 5, 1, 3 } }) do
      local aq = stocked(2)
      for _, key in ipairs(order) do aq.damaged[key] = { id = 5 + key, r = "row " .. key, why = "bad w" } end
      aq.residents[10], aq.nextId = "no fish", 11
      T.eq(repair(aq), "aquarium.residents.10 was set aside: not a table, aquarium.damaged.10 lost its id: another fish has it")
      T.deepEq(aq.damaged, { { id = 6, r = "row 1", why = "bad w" }, { id = 8, r = "row 3", why = "bad w" },
        { id = 9, r = "row 4", why = "bad w" }, { id = 10, r = "row 5", why = "bad w" }, { r = "no fish", why = "not a table" } })
    end
  end)

  T.it("never gives its id to another fish, even when the count was lost with it", function()
    local aq = stocked(2, 1)
    aq.residents[3].w, aq.nextId = nil, nil
    T.eq(repair(aq), "aquarium.nextId was damaged: now 4, aquarium.residents.3 was set aside: bad w")
    T.eq(Aquarium.add(aq, fish(104), "brook"), 4)
  end)
end)

T.describe("Ids after a repair", function()
  T.it("begin above every id there has been, wherever it is now", function()
    local function nextAfter(where, nextId)
      local aq = stocked(1)
      aq.nextId = nextId
      if where == "residents" then
        aq.residents[30] = ns.Util.deepCopy(aq.residents[1])
      elseif where then
        aq[where] = { { id = 12, r = fish(112) }, 5, { id = 30, r = fish(130) }, { id = "31", r = fish(131) } }
      end
      repair(aq)
      local promised = aq.nextId
      T.eq(Aquarium.add(aq, fish(102), "reserve"), promised)
      return promised
    end
    for _, where in ipairs({ "residents", "released", "damaged" }) do
      T.eq(nextAfter(where, 30), 31, where)
      T.eq(nextAfter(where, 2), 31, where)
      T.eq(nextAfter(where, 31), 31, where)
      T.eq(nextAfter(where, 45), 45, where)
    end
    for _, bad in ipairs(DAMAGED) do T.eq(nextAfter(nil, bad), 2, tostring(bad)) end
    local aq = Aquarium.new()
    aq.damaged[1], aq.nextId = { id = 123456789012345 }, nil
    T.eq(repair(aq), "aquarium.nextId was damaged: now 123456789012346", "every digit of it")
    T.eq(nextAfter(nil, 0), 2)
    T.eq(nextAfter(nil, 1), 2)
  end)

  T.it("are given anew to a sound fish whose own id is damaged, and no fish is lost", function()
    local aq = stocked(2, 1)
    for i, key in ipairs({ "7", 2.5, -4, 0, true }) do
      aq.residents[key] = fish(200 + i)
      aq.residents[key].at = "reserve"
    end
    aq.residents.x = "no fish"
    local notes = repair(aq)
    T.eq(#Aquarium.ids(aq, "reserve"), 6)
    T.eq(list(aq, "brook") .. " / " .. list(aq, "reserve"), "1 2 / 3 4 5 6 7 8")
    local want = {}
    for id = 4, 8 do want[id - 3] = "aquarium.residents." .. id .. " is a new id: the old one was damaged" end
    want[6] = "a resident with a damaged id was set aside: not a table"
    T.eq(notes, table.concat(want, ", "))
    T.deepEq(aq.damaged, { { r = "no fish", why = "not a table" } })
    local weights = {}
    for id = 4, 8 do weights[id - 3] = aq.residents[id].w end
    table.sort(weights)
    T.deepEq(weights, { 201, 202, 203, 204, 205 })
    T.eq(aq.nextId, 9)
  end)

  -- 4.5 and "4.5" are two keys that read alike. Numbers come first, then texts, whatever order the client loads them in.
  T.it("are given in the order of the damaged ones, so that every reload would give the same", function()
    for _, from in ipairs({ 1, 12 }) do
      local aq, weights = stocked(0), {}
      for i = from, 13 - from, from == 1 and 1 or -1 do
        aq.residents[i <= 6 and i * 2 + 0.5 or tostring(i * 2 - 11.5)] = fish(200 + i)
      end
      repair(aq)
      for id = 1, 12 do weights[id] = aq.residents[id].w end
      T.eq(table.concat(weights, " "), "201 202 203 204 205 206 211 212 207 208 209 210")
    end
  end)

  -- Close to 2^53 a number plus one can be the same number, and a new fish would take the place of an old one. Only a save
  -- changed by hand gets there. Then the lowest id that nobody has is given.
  T.it("never run past the whole numbers a save may hold, and are still nobody else's", function()
    local last = 2 ^ 53 - 2
    local aq = stocked(1)
    aq.residents[last], aq.residents[last + 1], aq.residents[2 ^ 53] = fish(102), fish(103), fish(104)
    for _, id in ipairs({ last, last + 1, 2 ^ 53 }) do aq.residents[id].at = "brook" end
    aq.released[1], aq.released[2], aq.damaged[1] = { id = 2 }, { id = 3 }, { id = 5 }
    repair(aq)
    T.eq(aq.residents[last].w, 102)
    T.eq(aq.nextId, last + 1)
    T.deepEq({ aq.residents[4].w + aq.residents[6].w }, { 207 }, "the two without a sound id")
    T.eq(#Aquarium.ids(aq, "brook"), 4)
    T.eq(Aquarium.add(aq, fish(105), "reserve"), 7)
    T.eq(Aquarium.add(aq, fish(106), "reserve"), 8)
    T.eq(repair(aq), "")
  end)

  T.it("use the last whole number but one before that", function()
    local aq = stocked(0)
    aq.nextId = 2 ^ 53 - 2
    T.eq(repair(aq), "")
    T.eq(Aquarium.add(aq, fish(101), "brook"), 2 ^ 53 - 2)
    T.eq(Aquarium.add(aq, fish(102), "brook"), 1)
    T.eq(repair(aq), "")
  end)
end)

T.describe("A fish with a damaged record", function()
  -- One sound resident, changed by hand, then mended: the record and the notes.
  local function mended(change)
    local aq = stocked(1)
    aq.residents[1].name, aq.residents[1].origin.who = "Bubbles", 1007
    change(aq.residents[1])
    local notes = repair(aq)
    T.deepEq(aq.damaged, {})
    return aq.residents[1], notes
  end
  local function whole(field, value)
    local r = fish(101)
    r.at, r.name, r.origin.who = "brook", "Bubbles", 1007
    if field then r[field] = value end
    return r
  end

  T.it("stays, with the damaged number at 0", function()
    for _, field in ipairs({ "careSec", "fedUntil", "makeUntil", "acc" }) do
      for _, bad in ipairs(DAMAGED) do
        local r, notes = mended(function(r) r[field] = bad end)
        T.deepEq(r, whole(field, 0), field .. " " .. tostring(bad))
        T.eq(notes, "aquarium.residents.1." .. field .. " was damaged: now 0", tostring(bad))
      end
      T.deepEq(mended(function(r) r[field] = nil end), whole(field, 0), field .. " missing")
    end
  end)

  -- living-barrel.md section 7: the lost Bloated flag decides which item was caught, so nobody can roll this fish again.
  T.it("loses who caught it together with its flags", function()
    for _, bad in ipairs(DAMAGED) do
      local r, notes = mended(function(r) r.flags = bad end)
      local want = whole("flags", 0)
      want.origin.who = 0
      T.deepEq(r, want, tostring(bad))
      T.eq(notes, "aquarium.residents.1.flags was damaged: now 0", tostring(bad))
    end
    local r = mended(function(r) r.flags, r.origin = nil, nil end)
    T.eq(r.flags .. " " .. r.origin.who, "0 0", "both lost")
  end)

  T.it("goes to the Reserve when its place cannot be read, even a full one", function()
    local aq = stocked(2, 10)
    aq.residents[1].at, aq.residents[2].at = "", 5
    T.eq(repair(aq), "aquarium.residents.1.at was damaged: now reserve, aquarium.residents.2.at was damaged: now reserve")
    T.eq(list(aq, "brook") .. " / " .. list(aq, "reserve"), " / 1 2 3 4 5 6 7 8 9 10 11 12")
    T.eq(Aquarium.free(aq, "reserve"), 0)
    T.eq(after(aq, Aquarium.move(aq, 1, "brook")), "true: 1 / 2 3 4 5 6 7 8 9 10 11 12")
  end)

  T.it("has an origin that says nothing when any part of it is damaged", function()
    local nowhere = { map = 0, ts = 0, n = 0, who = 0 }
    for _, field in ipairs({ "map", "ts", "n", "who", "slot" }) do
      for _, bad in ipairs(DAMAGED) do
        local r, notes = mended(function(r) r.origin[field] = bad end)
        T.deepEq(r, whole("origin", nowhere), field .. " " .. tostring(bad))
        T.eq(notes, "aquarium.residents.1.origin was damaged: now a new one")
      end
    end
    for _, field in ipairs({ "map", "ts", "n", "who" }) do
      T.deepEq(mended(function(r) r.origin[field] = nil end), whole("origin", nowhere), field .. " missing")
    end
    T.deepEq(mended(function(r) r.origin.slot = 0 end), whole("origin", nowhere), "slot 0")
    T.deepEq(mended(function(r) r.origin = "Elwynn" end), whole("origin", nowhere))
    T.deepEq(mended(function(r) r.origin.slot = 1 end).origin, { map = 37, ts = 1766000000, n = 7, who = 1007, slot = 1 })
  end)

  -- living-barrel.md section 6: 1 to 24 bytes of whole UTF-8 characters, without control characters or "|".
  T.it("loses a name that cannot be shown, and keeps every other", function()
    local good = { "B", ("x"):rep(24), "Zo\195\171", ("\195\171"):rep(12), "\230\181\183", "\240\159\144\159", "a  b", "\194\160",
      "\224\160\128", "\237\159\191", "\238\128\128", "\240\144\128\128", "\244\143\191\191" }
    for _, name in ipairs(good) do
      local r, notes = mended(function(r) r.name = name end)
      T.eq(r.name, name)
      T.eq(notes, "", name)
    end
    local bad = { "", ("x"):rep(25), ("\195\171"):rep(12) .. "x", "a\nb", "a\0b", "a\127", "|cff00ff00Red", "Zo\195", "\171b",
      "\194\133", "\195\194\169\169", "\224\194\169\160\128", "\192\128", "\224\159\191", "\237\160\128", "\240\143\191\191", "\244\144\128\128",
      "\245\128\128\128", "\230\181", "\240\159\144", 5, true, {} }
    for i, name in ipairs(bad) do
      local r, notes = mended(function(r) r.name = name end)
      T.deepEq(r, whole("name", nil), "name " .. i)
      T.eq(notes, "aquarium.residents.1.name was damaged: dropped", "name " .. i)
    end
  end)

  T.it("loses a damaged item quality and keeps a sound one", function()
    for _, bad in ipairs(DAMAGED) do
      local r, notes = mended(function(r) r.iq = bad end)
      T.eq(r.iq, nil, tostring(bad))
      T.eq(notes, "aquarium.residents.1.iq was damaged: dropped", tostring(bad))
    end
    T.eq(mended(function(r) r.iq = 0 end).iq, 0)
    T.eq(mended(function(r) r.iq = 7 end).iq, 7, "Heirloom, the client's best for a catch")
    T.eq(mended(function(r) r.iq = 8 end).iq, nil)
  end)
end)

-- A value with all it holds, as text. Unlike T.deepEq it finds a NaN equal to itself.
local function textOf(v)
  if type(v) ~= "table" then return type(v) .. " " .. tostring(v) end
  local parts = {}
  for k, x in pairs(v) do parts[#parts + 1] = tostring(k) .. "=" .. textOf(x) end
  table.sort(parts)
  return "{" .. table.concat(parts, ";") .. "}"
end

T.describe("Damage of every kind at once", function()
  -- Records come as residents and as released fish, under sound and damaged ids, whole, mended and refused. Each one is
  -- somewhere afterwards, once.
  T.it("never loses a record, sets one aside as it was, and leaves only sound ids behind", function()
    local rng = ns.Rolls.newStream(313)
    local function pick(n) return math.floor(rng() * n) + 1 end
    local fields = { "careSec", "fedUntil", "acc", "flags", "at", "origin", "name", "iq" }
    local wrong
    for round = 1, 200 do
      local aq, put, was, home = stocked(0), pick(20), {}, {}
      for i = 1, put do
        local r, key, at = fish(1000 + i), pick(60), 5
        r.at = pick(2) == 1 and "brook" or "reserve"
        if pick(3) == 1 then r[fields[pick(#fields)]] = DAMAGED[pick(#DAMAGED)] end
        if pick(4) == 1 then r.w = tostring(r.w) end
        if pick(3) == 1 then key = tostring(key) elseif pick(3) == 1 then key = key - 60.5 end
        if pick(3) == 1 then
          if pick(4) == 1 then at = DAMAGED[pick(#DAMAGED)] end
          aq.released[pick(2) == 1 and i or #aq.released + 1] = { id = key, r = r, at = at }
          home[1000 + i] = check(r) and at == 5 and "released" or "damaged"
        else
          while aq.residents[key] do key = key .. "x" end
          aq.residents[key], home[1000 + i] = r, check(r) and "residents" or "damaged"
        end
        was[1000 + i] = textOf(r)
      end
      aq.nextId = DAMAGED[pick(#DAMAGED + 2)] or pick(80)
      Aquarium.repair(aq, check)
      if #Aquarium.repair(aq, check) > 0 then wrong = wrong or round .. ": not done after one repair" end
      local ids, n = {}, 0
      local function see(where, r, id)
        local w = tonumber(r.w)
        if home[w] ~= where then wrong = wrong or round .. ": " .. w .. " in " .. where end
        home[w], n = nil, n + 1
        if where == "damaged" and textOf(r) ~= was[w] then wrong = wrong or round .. ": changed as it was set aside" end
        if where == "damaged" and id == nil then return end
        if type(id) ~= "number" or id < 1 or id % 1 ~= 0 or id >= aq.nextId or ids[id] then
          wrong = wrong or round .. ": the id of one in " .. where
        else
          ids[id] = true
        end
      end
      for id, r in pairs(aq.residents) do see("residents", r, id) end
      for _, row in ipairs(aq.released) do see("released", row.r, row.id) end
      for _, row in ipairs(aq.damaged) do see("damaged", row.r, row.id) end
      if n ~= put then wrong = wrong or round .. ": " .. n .. " of " .. put end
    end
    T.eq(wrong, nil)
  end)
end)

T.describe("More fish than the frame holds", function()
  T.it("all stay: a repair moves none, no place is open, and one can still move out or trade", function()
    local aq = stocked(4, 2)
    aq.residents[5].at, aq.residents[6].at = "brook", "brook"
    T.eq(repair(aq), "")
    T.eq(list(aq, "brook"), "1 2 3 4 5 6")
    T.eq(Aquarium.free(aq, "brook"), 0)
    T.eq(after(aq, Aquarium.add(aq, fish(107), "brook")), "nil full: 1 2 3 4 5 6 / ")
    T.eq(after(aq, Aquarium.move(aq, 6, "reserve")), "true: 1 2 3 4 5 / 6")
    T.eq(after(aq, Aquarium.swap(aq, 6, 1)), "true: 2 3 4 5 6 / 1")
    aq.chambers.brook.level = 9
    repair(aq)
    T.eq(Aquarium.capacity(aq), 4)
    T.eq(list(aq, "brook"), "2 3 4 5 6")
  end)
end)

T.describe("Two thousand acts in a row", function()
  -- The test keeps its own books from the answers alone, and after each act the save must agree with them.
  T.it("never lose a fish, double one, or put one where the answer did not", function()
    local rng = ns.Rolls.newStream(20261225)
    local function pick(n) return math.floor(rng() * n) + 1 end
    local aq, wallet = Aquarium.new(), { glimmer = 0 }
    local price, capacity = { 300, 900, 4200, 11200 }, { 4, 6, 8, 10, 12 }
    local where, weight, glimmer, level, seen, wrong = {}, {}, 0, 1, {}, nil
    local places = { "brook", "reserve" }

    local function books(step)
      local n, shown, held = 0, 0, 0
      for id, at in pairs(where) do
        local r = aq.residents[id]
        if not r or r.at ~= at or r.w ~= weight[id] then return step .. ": fish " .. id end
        n = n + 1
        if at == "brook" then shown = shown + 1 else held = held + 1 end
      end
      for _ in pairs(aq.residents) do n = n - 1 end
      if n ~= 0 then return step .. ": the number of fish" end
      if #Aquarium.ids(aq, "brook") ~= shown or #Aquarium.ids(aq, "reserve") ~= held then return step .. ": the lists" end
      if shown > capacity[level] or held > 10 then return step .. ": too many" end
      if wallet.glimmer ~= glimmer or Aquarium.capacity(aq) ~= capacity[level] then return step .. ": the purchase" end
    end

    for step = 1, 2000 do
      local act, name, ok, why
      act = pick(5)
      local a, b, at = pick(aq.nextId + 1), pick(aq.nextId + 1), places[pick(2)]
      if act == 1 then
        name, ok, why = "add", Aquarium.add(aq, fish(1000 + step), at)
        if ok then
          if where[ok] then wrong = wrong or step .. ": id " .. ok .. " twice" end
          where[ok], weight[ok] = at, 1000 + step
        end
      elseif act == 2 then
        name, ok, why = "move", Aquarium.move(aq, a, at)
        if ok then where[a] = at end
      elseif act == 3 then
        name, ok, why = "swap", Aquarium.swap(aq, a, b)
        if ok then where[a], where[b] = "brook", "reserve" end
      elseif act == 4 then
        glimmer = glimmer + pick(150)
        wallet.glimmer = glimmer
        name, ok, why = "buy", Aquarium.buy(aq, wallet, pick(12))
        if ok then glimmer, level = glimmer - price[level], level + 1 end
      else
        name, why = "repair", table.concat(Aquarium.repair(aq, check), ", ")
      end
      seen[name .. " " .. (ok and "done" or why)] = true
      wrong = wrong or books(step)
    end
    T.eq(wrong, nil)
    local kinds = {}
    for kind in pairs(seen) do kinds[#kinds + 1] = kind end
    table.sort(kinds)
    T.eq(table.concat(kinds, ", "), "add done, add full, buy done, buy glimmer, buy keeper, buy max, move done, move full, "
      .. "move gone, move there, repair , swap done, swap gone, swap there", "every answer came up")
    T.eq(level, 5)
  end)
end)
