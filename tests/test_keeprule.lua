-- The Keep rule at catch time, and what only the player does to a fish he owns: release, its 24 hours, and a name.
-- Implements docs/design/owner-forks.md#decided-keep-rule-2026-12-01. Rules: docs/design/gdd.md:222, :236, :239, :277-281;
-- shapes: docs/design/living-barrel.md sections 1, 2, 6 and 8.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local KeepRule = ns.KeepRule

-- A caught fish as the rule sees it: a Common repeat, unless `with` says otherwise. "species", "grade" and "sheen" are firsts.
local function caught(with)
  local fish = { firsts = { species = false, grade = false, sheen = false }, grade = 4, q = 1, lunker = false }
  for k, v in pairs(with or {}) do
    if fish.firsts[k] ~= nil then fish.firsts[k] = v else fish[k] = v end
  end
  return fish
end

-- What becomes of it with so many free places: "display species", "restock full (species)".
local function decided(fish, display, reserve, mode)
  local d = KeepRule.decide(fish, { display = display, reserve = reserve }, mode or "rule")
  return d.action .. " " .. d.reason .. (d.wanted and " (" .. d.wanted .. ")" or "")
end

-- Every reason to keep a fish wherever there is room, first to last (gdd.md:222).
local REASONS = { { "species", { species = true } }, { "grade", { grade = true } }, { "sheen", { sheen = true } },
  { "rare", { q = 3 } }, { "lunker", { lunker = true } }, { "rumour", { rumour = true } } }

T.describe("The Keep rule", function()
  T.it("keeps a first of the Codex, a Rare or better fish, a Lunker and a rumour's fish, each for its own reason", function()
    for _, row in ipairs(REASONS) do
      T.eq(decided(caught(row[2]), 1, 1), "display " .. row[1])
      T.eq(decided(caught(row[2]), 0, 1), "reserve " .. row[1])
    end
    T.eq(decided(caught({ q = 5 }), 0, 1), "reserve rare")
  end)

  -- docs/design/milestone-readiness.md:29: a full Rain Barrel restocks an ordinary repeat.
  T.it("keeps an ordinary repeat only while a display place is free, however empty the Reserve is", function()
    T.eq(decided(caught(), 1, 0), "display slot")
    T.eq(decided(caught(), 4, 10), "display slot")
    T.eq(decided(caught(), 0, 10), "restock repeat")
    T.eq(decided(caught(), 0, 0), "restock repeat")
    T.eq(decided(caught({ q = 2 }), 0, 10), "restock repeat", "an Uncommon is no keeper")
    T.eq(decided(caught({ q = 2 }), 1, 10), "display slot")
  end)

  T.it("gives the first reason that holds when several do", function()
    local fish = { species = true, grade = true, sheen = true, q = 4, lunker = true, rumour = true }
    local named = {}
    for i, row in ipairs(REASONS) do
      named[i] = decided(caught(fish), 1, 1)
      fish[row[1] == "rare" and "q" or row[1]] = nil
    end
    named[#named + 1] = decided(caught(fish), 1, 1)
    T.deepEq(named, { "display species", "display grade", "display sheen", "display rare", "display lunker", "display rumour",
      "display slot" })
  end)

  T.it("restocks a keeper that finds the display and the Reserve full, and says what it was wanted for", function()
    for _, row in ipairs(REASONS) do
      T.eq(decided(caught(row[2]), 0, 0), "restock full (" .. row[1] .. ")")
    end
  end)

  T.it("keeps every fish when the player chose to keep everything, as long as there is room", function()
    for _, with in ipairs({ {}, { species = true }, { q = 4, lunker = true } }) do
      T.eq(decided(caught(with), 1, 10, "all"), "display all")
      T.eq(decided(caught(with), 0, 1, "all"), "reserve all")
      T.eq(decided(caught(with), 0, 0, "all"), "restock full (all)")
    end
  end)

  -- living-barrel.md sections 1 and 8: "ask" is not in R1, and a saved word the rule does not know reads as "rule".
  T.it("decides as usual under any other word for the mode", function()
    for _, mode in ipairs({ "ask", "ALL", "", 5, false }) do
      local d = KeepRule.decide(caught(), { display = 0, reserve = 10 }, mode)
      T.eq(d.action .. " " .. d.reason, "restock repeat", tostring(mode))
    end
    T.eq(KeepRule.decide(caught(), { display = 0, reserve = 10 }).reason, "repeat", "no word at all")
  end)
end)

-- docs/design/owner-forks.md#decided-small-answers-2026-12-25: it is let go, and one function alone says so.
T.describe("A keeper with no place left anywhere", function()
  -- Runs `act` with whenFull replaced, and returns what it was asked, as "<reason> <the fish's q>".
  local function asked(act)
    local real, calls = KeepRule.whenFull, {}
    KeepRule.whenFull = function(fish, reason)
      calls[#calls + 1] = reason .. " " .. fish.q
      return "the answer"
    end
    local ok, err = pcall(act)
    KeepRule.whenFull = real
    if not ok then error(err, 0) end
    return table.concat(calls, ", ")
  end

  T.it("is whenFull's alone to decide, whatever the reason to keep it", function()
    T.eq(asked(function()
      for _, row in ipairs(REASONS) do
        T.eq(KeepRule.decide(caught(row[2]), { display = 0, reserve = 0 }, "rule"), "the answer", row[1])
      end
      T.eq(KeepRule.decide(caught({ q = 2 }), { display = 0, reserve = 0 }, "all"), "the answer")
    end), "species 1, grade 1, sheen 1, rare 3, lunker 1, rumour 1, all 2")
  end)

  T.it("is the only case that whenFull is asked about", function()
    T.eq(asked(function()
      for _, mode in ipairs({ "rule", "all" }) do
        for _, row in ipairs({ { "repeat", {} }, unpack(REASONS) }) do
          for _, free in ipairs({ { 1, 0 }, { 0, 1 }, { 1, 1 } }) do decided(caught(row[2]), free[1], free[2], mode) end
        end
      end
      decided(caught(), 0, 0, "rule")
    end), "")
  end)
end)

local Aquarium = ns.Aquarium

local NOW = 1766000000 -- a server time

-- A resident as the contract shapes it, with something in every field. w tells one from another.
local function fish(w)
  return { item = 990001, grade = 3, w = w, q = 2, traits = "synthetic", stage = 3, careSec = 61200, fedUntil = 1200,
    makeUntil = 900, acc = 3599999, flags = 5, name = "Bubbles", iq = 1,
    origin = { map = 37, ts = 1765000000, n = 7, who = 1007, slot = 2 } }
end

-- A new aquarium with so many fish on display and in the Reserve. Their ids run from 1, their weights from 101.
local function stocked(brook, reserve)
  local aq = Aquarium.new()
  for i = 1, brook + reserve do Aquarium.add(aq, fish(100 + i), i <= brook and "brook" or "reserve") end
  return aq
end

-- What an act answers, then the display, the Reserve and the released: "true: 1 2 / 3 / 4" or "nil late: 1 2 / 3 / 4".
local function after(aq, ok, why)
  local released = {}
  for i, row in ipairs(aq.released) do released[i] = row.id end
  return tostring(ok) .. (why and " " .. why or "") .. ": " .. table.concat(Aquarium.ids(aq, "brook"), " ") .. " / "
    .. table.concat(Aquarium.ids(aq, "reserve"), " ") .. " / " .. table.concat(released, " ")
end

T.describe("Releasing a fish", function()
  T.it("takes it out of the tank or the Reserve and keeps its whole record with the server time", function()
    local aq = stocked(2, 2)
    local two, four = ns.Util.deepCopy(aq.residents[2]), ns.Util.deepCopy(aq.residents[4])
    T.eq(after(aq, Aquarium.release(aq, 4, NOW)), "true: 1 2 / 3 / 4")
    T.eq(after(aq, Aquarium.release(aq, 2, NOW + 60)), "true: 1 / 3 / 2 4")
    T.deepEq(aq.released, { { id = 2, r = two, at = NOW + 60 }, { id = 4, r = four, at = NOW } })
    T.eq(Aquarium.free(aq, "brook"), 3)
    T.eq(Aquarium.free(aq, "reserve"), 9)
  end)

  T.it("is refused for a fish that is not there, and changes nothing", function()
    local aq = stocked(2, 1)
    Aquarium.release(aq, 2, NOW)
    aq.residents[3].at = "nursery" -- a later rung's place: living-barrel.md section 7
    local before = ns.Util.deepCopy(aq)
    for _, id in ipairs({ 2, 3, 99 }) do T.eq(after(aq, Aquarium.release(aq, id, NOW)), "nil gone: 1 /  / 2", id) end
    T.deepEq(aq, before)
  end)
end)

T.describe("Bringing a released fish back", function()
  T.it("puts the same fish, field for field, where it was under its own id for 24 hours", function()
    for _, id in ipairs({ 1, 3 }) do
      local aq = stocked(2, 2)
      local before = ns.Util.deepCopy(aq)
      Aquarium.release(aq, id, NOW)
      T.eq(after(aq, Aquarium.undo(aq, id, NOW + 86399)), "true: 1 2 / 3 4 / ")
      T.deepEq(aq, before)
    end
  end)

  T.it("is too late when they are over, and for a fish that was never released", function()
    local aq = stocked(2, 1)
    Aquarium.release(aq, 1, NOW)
    local before = ns.Util.deepCopy(aq)
    T.eq(after(aq, Aquarium.undo(aq, 1, NOW + 86400)), "nil late: 2 / 3 / 1")
    T.eq(after(aq, Aquarium.undo(aq, 2, NOW)), "nil gone: 2 / 3 / 1")
    T.eq(after(aq, Aquarium.undo(aq, 99, NOW)), "nil gone: 2 / 3 / 1")
    T.deepEq(aq, before)
  end)

  T.it("puts it in the other place when its own is taken, and changes nothing else about it", function()
    local aq = stocked(4, 1)
    Aquarium.release(aq, 2, NOW)
    Aquarium.add(aq, fish(106), "brook")
    T.eq(after(aq, Aquarium.undo(aq, 2, NOW + 1)), "true: 1 3 4 6 / 2 5 / ")
    local back = fish(102)
    back.at = "reserve"
    T.deepEq(aq.residents[2], back)
    aq = stocked(1, 10)
    Aquarium.release(aq, 5, NOW)
    Aquarium.add(aq, fish(112), "reserve")
    T.eq(after(aq, Aquarium.undo(aq, 5, NOW + 1)), "true: 1 5 / 2 3 4 6 7 8 9 10 11 12 / ")
  end)

  -- living-barrel.md section 4: no fish makes way for it, and its row stays until the 24 hours are over.
  T.it("waits for room when both are full", function()
    local aq = stocked(4, 10)
    Aquarium.release(aq, 2, NOW)
    Aquarium.add(aq, fish(115), "brook")
    local before = ns.Util.deepCopy(aq)
    T.eq(after(aq, Aquarium.undo(aq, 2, NOW + 1)), "nil full: 1 3 4 15 / 5 6 7 8 9 10 11 12 13 14 / 2")
    T.deepEq(aq, before)
    T.eq(select(2, Aquarium.undo(aq, 2, NOW + 86400)), "late", "too late comes before full")
    Aquarium.release(aq, 9, NOW + 5)
    T.eq(after(aq, Aquarium.undo(aq, 2, NOW + 9)), "true: 1 3 4 15 / 2 5 6 7 8 10 11 12 13 14 / 9")
  end)
end)

T.describe("When the 24 hours are over", function()
  T.it("a released fish leaves one row for the pedigree, once", function()
    local aq, logs = stocked(2, 1), ns.Log.new()
    Aquarium.release(aq, 3, NOW)
    Aquarium.release(aq, 1, NOW + 1)
    T.deepEq(Aquarium.expire(aq, NOW + 86399), {})
    T.eq(after(aq), "nil: 2 /  / 1 3")
    local stubs = Aquarium.expire(aq, NOW + 86400)
    T.deepEq(stubs, { "990001;3;103;2;7;1766000000" })
    T.eq(after(aq), "nil: 2 /  / 1", "the other one has a second left")
    T.deepEq(Aquarium.expire(aq, NOW + 86400), {})
    ns.Log.add(logs, "pedigree", 990001, 3, 103, 2, 7, NOW)
    T.deepEq(logs.pedigree, stubs, "the shape of a row of the log")
    T.eq(after(aq, Aquarium.undo(aq, 3, NOW + 86400)), "nil gone: 2 /  / 1")
  end)

  T.it("a server time that jumps backwards ends nobody's 24 hours", function()
    for _, now in ipairs({ NOW - 1, NOW - 86400, NOW - 10 * 86400, 0 }) do
      local aq = stocked(1, 1)
      Aquarium.release(aq, 1, NOW)
      T.deepEq(Aquarium.expire(aq, now), {}, now)
      T.eq(after(aq, Aquarium.undo(aq, 1, now)), "true: 1 / 2 / ", now)
    end
  end)

  -- Two fish, the second released after the first one's 24 hours, and then the time jumps back between the two. The first
  -- one's hours are over by either clock, and the second has all of its own.
  T.it("a fish whose own hours are over leaves, even when another was released later than now", function()
    local aq = stocked(2, 0)
    Aquarium.release(aq, 1, NOW)
    Aquarium.release(aq, 2, NOW + 90000)
    T.deepEq(Aquarium.expire(aq, NOW + 86399), {})
    T.deepEq(Aquarium.expire(aq, NOW + 86400), { "990001;3;101;2;7;1766000000" })
    T.eq(after(aq, Aquarium.undo(aq, 2, NOW + 86400)), "true: 2 /  / ")
  end)

  -- Env.serverTime gives 0, the contract's unknown time, when the client does not answer.
  T.it("counts them from the first time that is known, for a fish released while none was", function()
    local aq = stocked(2, 0)
    Aquarium.release(aq, 1, 0)
    Aquarium.release(aq, 2, 0)
    T.eq(after(aq, Aquarium.undo(aq, 2, NOW)), "true: 2 /  / 1")
    T.deepEq(Aquarium.expire(aq, 0), {})
    T.deepEq(Aquarium.expire(aq, NOW), {})
    T.deepEq(Aquarium.expire(aq, NOW + 86399), {})
    T.deepEq(Aquarium.expire(aq, NOW + 86400), { "990001;3;101;2;7;1766000000" })
  end)

  -- A later rung's place: living-barrel.md section 7.
  T.it("leaves a fish alone that was released from a place Living Barrel does not have", function()
    local aq = stocked(1, 0)
    aq.released[1] = { id = 9, r = fish(109), at = NOW }
    aq.released[1].r.at = "nursery"
    local before = ns.Util.deepCopy(aq)
    T.deepEq(Aquarium.expire(aq, NOW + 86400), {})
    T.eq(after(aq, Aquarium.undo(aq, 9, NOW)), "nil gone: 1 /  / 9")
    T.deepEq(aq, before)
  end)

  T.it("the row says every digit, and stays near 30 bytes for a fish of the catalogue", function()
    local aq = Aquarium.new()
    local r = fish(1234)
    r.item, r.grade, r.q, r.origin.n = 13755, 7, 4, 123456789012345
    Aquarium.add(aq, r, "brook")
    r.origin.n = 1234
    Aquarium.add(aq, r, "brook")
    Aquarium.release(aq, 1, NOW)
    Aquarium.release(aq, 2, NOW)
    local stubs = Aquarium.expire(aq, NOW + 90000)
    T.eq(#stubs[2], 30)
    T.deepEq(stubs, { "13755;7;1234;4;123456789012345;1766000000", "13755;7;1234;4;1234;1766000000" })
  end)
end)

-- Repairs, and holds that a second repair finds nothing. Returns the notes in one line.
local function repair(aq)
  local notes = Aquarium.repair(aq, ns.Resident.check)
  local once = ns.Util.deepCopy(aq)
  T.deepEq(Aquarium.repair(aq, ns.Resident.check), {}, "a second repair")
  T.deepEq(aq, once, "a second repair")
  return table.concat(notes, ", ")
end

-- living-barrel.md section 1: every number is whole, at least 0 and below 2^53.
local NO_NUMBER = { -1, 0.5, 0 / 0, 1 / 0, 2 ^ 53, "7", true, {} }

-- Three fish, the second and the third released from the display and the Reserve.
local function released()
  local aq = stocked(2, 1)
  Aquarium.release(aq, 2, NOW)
  Aquarium.release(aq, 3, NOW + 1)
  return aq
end

T.describe("Repairing the released fish", function()
  T.it("changes nothing about sound ones, whatever their hour", function()
    local aq = released()
    aq.released[1].at, aq.released[2].r.at = 0, "nursery"
    aq.released[2].by, aq.released[2].r.p1 = 5, 12 -- a later rung's fields
    local before = ns.Util.deepCopy(aq)
    T.eq(repair(aq), "")
    T.deepEq(aq, before)
  end)

  T.it("sets one aside whose time of release is lost", function()
    for i = 1, #NO_NUMBER + 1 do
      local aq = released()
      local r = ns.Util.deepCopy(aq.released[1].r)
      aq.released[1].at = NO_NUMBER[i]
      T.eq(repair(aq), "aquarium.released.2 was set aside: released, bad time", i)
      T.deepEq(aq.damaged, { { id = 2, r = r, why = "released, bad time" } })
      T.eq(after(aq), "nil: 1 /  / 3")
    end
  end)

  T.it("sets one aside whose record is no fish, with all there is of it", function()
    local aq = released()
    aq.released[1].r.w = nil
    aq.released[3], aq.released[4], aq.released[5] = "a fish, once", { id = 9, at = NOW, item = 990001 }, { id = 10, r = 5 }
    local r = ns.Util.deepCopy(aq.released[1].r)
    T.eq(repair(aq), "aquarium.nextId was damaged: now 11, aquarium.released.2 was set aside: released, bad w, "
      .. "a released row without an id was set aside: released, not a table, "
      .. "aquarium.released.9 was set aside: released, not a table, aquarium.released.10 was set aside: released, not a table")
    T.deepEq(aq.damaged, { { id = 2, r = r, why = "released, bad w" }, { r = "a fish, once", why = "released, not a table" },
      { id = 9, r = { id = 9, at = NOW, item = 990001 }, why = "released, not a table" },
      { id = 10, r = 5, why = "released, not a table" } })
    T.eq(after(aq), "nil: 1 /  / 3")
    T.eq(Aquarium.add(aq, fish(111), "brook"), 11, "no id is given twice")
  end)

  T.it("sets a row aside as a whole only when it has no record at all", function()
    local aq = released()
    aq.released[1].r, aq.released[2].r = false, nil
    repair(aq)
    T.deepEq(aq.damaged, { { id = 2, r = false, why = "released, not a table" },
      { id = 3, r = { id = 3, at = NOW + 1 }, why = "released, not a table" } })
  end)

  T.it("mends the rest where it stands, so that the fish can come back or leave its row", function()
    local aq = released()
    local r = aq.released[1].r
    r.at, r.acc, r.origin.n, r.name = "", -1, 0.5, "|cff"
    T.eq(repair(aq), "aquarium.released.2.at was damaged: now reserve, aquarium.released.2.origin was damaged: now a new one, "
      .. "aquarium.released.2.acc was damaged: now 0, aquarium.released.2.name was damaged: dropped")
    local copy = ns.Util.deepCopy(aq)
    T.eq(after(aq, Aquarium.undo(aq, 2, NOW)), "true: 1 / 2 / 3")
    T.deepEq(Aquarium.expire(copy, NOW + 86400), { "990001;3;102;2;0;1766000000" })
  end)

  T.it("gives one a new id when its own is damaged, or belongs to another fish", function()
    for i = 1, #NO_NUMBER + 1 do
      local aq = released()
      aq.released[1].id = NO_NUMBER[i]
      T.eq(repair(aq), "aquarium.released.4 is a new id: the old one was damaged or another fish's", i)
      T.eq(after(aq), "nil: 1 /  / 3 4")
      T.eq(aq.released[2].r.w, 102)
    end
    local aq = released()
    aq.released[1].id, aq.released[2].id = 1, 1
    T.eq(repair(aq), "aquarium.released.4 is a new id: the old one was damaged or another fish's, "
      .. "aquarium.released.5 is a new id: the old one was damaged or another fish's")
    T.eq(after(aq, Aquarium.undo(aq, 4, NOW)), "true: 1 4 /  / 5")
    T.eq(aq.residents[1].w .. " " .. aq.residents[4].w .. " " .. aq.released[1].r.w, "101 102 103")
    aq = released()
    aq.nextId = 2
    T.eq(repair(aq), "aquarium.nextId was damaged: now 4", "and no new fish gets the id of a released one")
    aq = released()
    aq.released[2].id = 2
    repair(aq)
    T.eq(after(aq), "nil: 1 /  / 2 4", "two that share one")
  end)

  -- It can still come back, and then its id must be nobody else's.
  T.it("keeps its id before a fish that is set aside with the same one", function()
    local aq = released()
    aq.residents[2], aq.damaged[1] = fish(202), { id = 3, r = "older", why = "bad w" }
    aq.residents[2].w = "heavy"
    local r = ns.Util.deepCopy(aq.residents[2])
    T.eq(repair(aq), "aquarium.residents.2 was set aside: bad w, aquarium.damaged.3 lost its id: another fish has it, "
      .. "aquarium.damaged.2 lost its id: another fish has it")
    T.deepEq(aq.damaged, { { r = "older", why = "bad w" }, { r = r, why = "bad w" } })
    T.eq(after(aq, Aquarium.undo(aq, 2, NOW)), "true: 1 2 /  / 3")
    T.eq(aq.residents[2].w, 102)
  end)

  T.it("loses none in a list that has holes or odd keys, and puts them in the order of their ids", function()
    local aq = stocked(0, 6)
    for id = 1, 6 do Aquarium.release(aq, id, NOW) end
    local rows = aq.released
    aq.released = { [1] = rows[6], [3] = rows[4], [40] = rows[1], [-2] = rows[3], x = rows[2], [2.5] = rows[5] }
    T.eq(repair(aq), "")
    T.eq(after(aq), "nil:  /  / 1 2 3 4 5 6")
  end)

  T.it("gives new ids in the order of the keys, so that every reload would give the same", function()
    local aq, weights = Aquarium.new(), {}
    for i = 1, 12 do aq.released["row" .. 10 + i] = { r = fish(100 + i), at = NOW } end
    repair(aq)
    for i, row in ipairs(aq.released) do weights[i] = row.r.w end
    T.eq(table.concat(weights, " "), "101 102 103 104 105 106 107 108 109 110 111 112")
  end)
end)

T.describe("Naming a fish", function()
  -- What naming resident 1 with this text answers, and its name after it: "true Bob". It was called Bubbles.
  local function named(text, keeperLevel)
    local aq = stocked(1, 1)
    local want = ns.Util.deepCopy(aq)
    local ok, why = Aquarium.rename(aq, 1, text, keeperLevel or 2)
    local name = aq.residents[1].name
    want.residents[1].name = name
    T.deepEq(aq, want, "nothing but the name changes")
    return tostring(ok) .. (why and " " .. why or "") .. " " .. tostring(name)
  end

  T.it("opens at Keeper level 2", function()
    T.eq(named("Bob", 1), "nil keeper Bubbles")
    T.eq(named("", 1), "nil keeper Bubbles", "clearing one too")
    T.eq(named("Bob", 2), "true Bob")
    T.eq(named("Bob", 10), "true Bob")
  end)

  T.it("is refused for a fish that is not there", function()
    local aq = stocked(2, 1)
    Aquarium.release(aq, 2, NOW)
    aq.residents[3].at = "nursery"
    local before = ns.Util.deepCopy(aq)
    for _, id in ipairs({ 2, 3, 99 }) do T.eq(after(aq, Aquarium.rename(aq, id, "Bob", 2)), "nil gone: 1 /  / 2", id) end
    T.eq(select(2, Aquarium.rename(aq, 99, "Bob", 1)), "keeper", "the level comes first")
    T.eq(select(2, Aquarium.rename(aq, 99, "|", 2)), "gone", "and the fish before its name")
    T.deepEq(aq, before)
  end)

  T.it("takes the name away again with an empty text", function()
    local aq, bare = stocked(1, 1), stocked(1, 1)
    bare.residents[1].name = nil
    T.eq(Aquarium.rename(aq, 1, "", 2), true)
    T.deepEq(aq, bare, "it has no name, and all else as before")
  end)

  T.it("leaves out the spaces around it, control characters and every |", function()
    T.eq(named("  Old  Bob "), "true Old  Bob")
    T.eq(named("|cff"), "true cff")
    T.eq(named("|cffff0000Bob|r"), "true cffff0000Bobr")
    T.eq(named("\0B\tO\r\nb\31\127"), "true BOb")
    T.eq(named("Zo\194\133\195\171\194\159"), "true Zo\195\171")
    T.eq(named("| \n Bob \0|"), "true Bob", "spaces that only then are at the end")
    T.eq(named("\195\160 la carte \195\160"), "true \195\160 la carte \195\160", "a letter that ends like a wide space")
  end)

  -- A pattern that tries every space inside a text needs about 13 seconds for 100,000 of them.
  T.it("answers at once for a text of any length", function()
    local started = os.clock()
    T.eq(named("a" .. (" "):rep(100000) .. "b"), "nil bad Bubbles")
    T.eq(named((" "):rep(100000)), "nil bad Bubbles")
    T.eq(named((" "):rep(100000) .. "Bob" .. (" "):rep(100000)), "true Bob")
    T.truthy(os.clock() - started < 0.5)
  end)

  T.it("is refused when nothing is left, or no text was given", function()
    for _, text in ipairs({ " ", "|", "\n", "\194\133", " | \0 " }) do T.eq(named(text), "nil bad Bubbles", text) end
    for _, text in ipairs({ 5, true, {} }) do T.eq(named(text), "nil bad Bubbles", tostring(text)) end
    T.eq(named(nil), "nil bad Bubbles")
  end)

  T.it("has room for 24 bytes, counted after that, and refuses more instead of cutting it", function()
    T.eq(named(("x"):rep(24)), "true " .. ("x"):rep(24))
    T.eq(named(("x"):rep(25)), "nil bad Bubbles")
    T.eq(named("  |" .. ("x"):rep(24) .. "\n "), "true " .. ("x"):rep(24))
    T.eq(named(("\195\171"):rep(12)), "true " .. ("\195\171"):rep(12))
    T.eq(named("x" .. ("\195\171"):rep(12)), "nil bad Bubbles", "the last letter lies across the edge")
    T.eq(named(("\195\171"):rep(13)), "nil bad Bubbles")
  end)

  T.it("is refused when it is no whole text", function()
    for i, text in ipairs({ "Zo\195", "\171Zo", "Zo\255", "\194\194\133\133", "x\240\159\144",
      "Zo\195|\171", "\194\0\133Zo", "Zo\195\194\133\171" }) do -- the last three: two halves around what is left out
      T.eq(named(text), "nil bad Bubbles", i)
    end
  end)

  -- What rename lets through, a repair at the next login must let stand.
  T.it("never gives one that a repair would take away", function()
    local rng = ns.Rolls.newStream(236)
    local bits = { "a", " ", "|", "\0", "\n", "\127", "\194", "\195", "\133", "\171", "\195\171", "\230\181\183",
      "\240\159\144\159", "\194\133", "\237\160\128", "%" }
    local aq, given, wrong = stocked(1, 0), 0, nil
    for _ = 1, 1500 do
      local text = {}
      for i = 1, 1 + math.floor(rng() * 8) do text[i] = bits[1 + math.floor(rng() * #bits)] end
      if Aquarium.rename(aq, 1, table.concat(text), 2) then given = given + 1 end
      if #Aquarium.repair(aq, ns.Resident.check) > 0 then wrong = wrong or table.concat(text) end
    end
    T.eq(wrong, nil)
    T.truthy(given > 200 and given < 1400, "both answers came up often: " .. given)
  end)
end)

T.describe("Fifteen hundred releases, returns and hours in a row", function()
  -- The test keeps its own books: each fish there has ever been is in one place, or gone as a row, and never in two.
  T.it("never lose a fish, bring one back too late, or let one go too early", function()
    local rng = ns.Rolls.newStream(86400)
    local function pick(n) return math.floor(rng() * n) + 1 end
    local aq, now, where, since, from, seen, wrong = Aquarium.new(), NOW, {}, {}, {}, {}, nil

    local function open(place)
      local n = place == "brook" and 4 or 10
      for _, at in pairs(where) do n = n - (at == place and 1 or 0) end
      return n > 0
    end

    local function anyone() -- a fish there still is, or now and then any id
      local ids = {}
      for id, at in ipairs(where) do
        if at ~= "gone" then ids[#ids + 1] = id end
      end
      return pick(8) > 1 and ids[pick(#ids)] or pick(#where + 3)
    end

    local function books()
      local met = {}
      for id, r in pairs(aq.residents) do
        if where[id] ~= r.at or r.w ~= id then return "resident " .. id end
        met[id] = true
      end
      for _, row in ipairs(aq.released) do
        if where[row.id] ~= "released" or row.r.w ~= row.id or row.at ~= since[row.id] then return "released " .. row.id end
        if met[row.id] then return "twice " .. row.id end
        met[row.id] = true
      end
      for id, at in ipairs(where) do
        if at ~= "gone" and not met[id] then return "lost " .. id end
      end
      if Aquarium.free(aq, "brook") < 0 or #Aquarium.ids(aq, "brook") > 4 or #Aquarium.ids(aq, "reserve") > 10 then
        return "too many"
      end
    end

    for step = 1, 1500 do
      now = now + pick(9000)
      local answer
      local act, id = pick(5), anyone()
      local at = pick(8) == 1 and now - pick(200000) or now -- the server's time can jump
      if act <= 2 then
        local place = pick(2) == 1 and "brook" or "reserve"
        local new = Aquarium.add(aq, fish(aq.nextId), place)
        if new then where[new] = place end
        answer = "add"
      elseif act == 3 then
        local ok, why = Aquarium.release(aq, id, at)
        local owned = where[id] == "brook" or where[id] == "reserve"
        if ok ~= (owned or nil) or why ~= (not owned and "gone" or nil) then wrong = wrong or step .. ": release" end
        if owned then where[id], since[id], from[id] = "released", at, where[id] end
        answer = "release " .. (why or "done")
      elseif act == 4 then
        local other = from[id] == "brook" and "reserve" or "brook"
        local home = open(from[id]) and from[id] or open(other) and other
        local no = where[id] ~= "released" and "gone" or at - since[id] >= 86400 and "late" or not home and "full" or nil
        local ok, why = Aquarium.undo(aq, id, at)
        if ok ~= (not no or nil) or why ~= no then wrong = wrong or step .. ": undo says " .. tostring(why) end
        if not no then where[id] = home end -- books() looks for it there
        answer = "undo " .. (why or home == from[id] and "to its place" or "to the other")
      else
        local over = {}
        for i, state in ipairs(where) do
          if state == "released" and at - since[i] >= 86400 then
            over[#over + 1] = "990001;3;" .. i .. ";2;7;" .. ("%d"):format(since[i])
            where[i] = "gone"
          end
        end
        local stubs = Aquarium.expire(aq, at)
        if table.concat(stubs, " ") ~= table.concat(over, " ") then
          wrong = wrong or step .. ": " .. table.concat(stubs, " ") .. " for " .. table.concat(over, " ")
        end
        answer = "expire " .. math.min(#stubs, 1)
      end
      seen[answer] = true
      local found = books()
      wrong = wrong or found and step .. ": " .. found
    end
    T.eq(wrong, nil)
    local kinds = {}
    for kind in pairs(seen) do kinds[#kinds + 1] = kind end
    table.sort(kinds)
    T.eq(table.concat(kinds, ", "), "add, expire 0, expire 1, release done, release gone, undo full, undo gone, undo late, "
      .. "undo to its place, undo to the other", "every answer came up")
  end)
end)

T.describe("Small first grades in the default Keep rule", function()
  T.it("keeps a place in the tank but requires another reason to take one in the Reserve", function()
    for grade = 1, 3 do
      local unit = caught({ grade = true })
      unit.grade = grade
      T.eq(decided(unit, 1, 1), "display grade")
      T.eq(decided(unit, 0, 1), "restock repeat")
      T.eq(decided(unit, 0, 0), "restock repeat")
      T.eq(decided(unit, 0, 1, "all"), "reserve all")
      unit.q = 3
      T.eq(decided(unit, 0, 1), "reserve rare")
      unit.firsts.sheen = true
      T.eq(decided(unit, 0, 1), "reserve sheen")
      unit.firsts.species = true
      T.eq(decided(unit, 0, 1), "reserve species")
    end
    local hefty = caught({ grade = true })
    hefty.grade = 4
    T.eq(decided(hefty, 0, 1), "reserve grade")
  end)
end)
