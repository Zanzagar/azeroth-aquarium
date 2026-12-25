-- Sim/Resident.lua: what is true of one fish.
-- Implements docs/design/brief.md#decided-brief-2026-12-01 (stub-verified: pure Lua, no WoW API).
-- Expected values are written out from docs/design/gdd.md (K13, K14, :271, :300, :307, :413-421) and
-- docs/design/living-barrel.md (sections 1 and 7), never worked out from the module or the K-table under test.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Resident = ns.Resident

local RUNT, SLIGHT, SOUND, HEFTY, PRIZE, COLOSSAL, LUNKER = 1, 2, 3, 4, 5, 6, 7
local COMMON, UNCOMMON, RARE, EPIC, LEGENDARY = 1, 2, 3, 4, 5

T.describe("Resident.quality", function()
  T.it("scores the seven grades alone (K13, K14)", function()
    T.deepEq(Resident.GRADES, { "Runt", "Slight", "Sound", "Hefty", "Prize", "Colossal", "Lunker" })
    T.deepEq(Resident.POINTS, { 0, 1, 2, 3, 5, 7, 10 })
    local want = { { COMMON, 0 }, { COMMON, 1 }, { COMMON, 2 }, { COMMON, 3 }, { UNCOMMON, 5 }, { RARE, 7 }, { EPIC, 10 } }
    for grade, w in ipairs(want) do
      local q, score, parts = Resident.quality({ grade = grade })
      T.eq(score, w[2], "score of grade " .. grade)
      T.eq(q, w[1], "quality of grade " .. grade)
      T.deepEq(parts, { { Resident.GRADES[grade], w[2] } }, "parts of grade " .. grade)
    end
  end)

  -- The module loads before the K-table and repeats these numbers, so a change in only one of the two must fail here.
  T.it("keeps the K-table's grades and points", function()
    local K13, K14 = ns.K.K13, ns.K.K14
    T.eq(#Resident.GRADES, #K13.grades + 1)
    T.eq(#Resident.POINTS, #K13.points + 1)
    for grade, name in ipairs(K13.grades) do
      T.eq(Resident.GRADES[grade], name)
      T.eq(Resident.POINTS[grade], K13.points[grade], name)
    end
    T.eq(Resident.POINTS[LUNKER], K14.lunkerGrade)
  end)

  -- gdd.md:193 and :307. Each tier's edge from both sides, the documents' "roads to the top", and every layer's points.
  T.it("adds the visible layers up to the tier K14 gives", function()
    local rows = {
      { "3", COMMON, 3, { grade = HEFTY } },
      { "4", UNCOMMON, 4, { grade = HEFTY, hardy = true } },
      { "6", UNCOMMON, 6, { grade = PRIZE, hardy = true } },
      { "7", RARE, 7, { grade = COLOSSAL } },
      { "9", RARE, 9, { grade = PRIZE, sheen = "Gleam" } },
      { "10, a Hardy Prize with Gleam", EPIC, 10, { grade = PRIZE, sheen = "Gleam", hardy = true } },
      { "12, a Hardy Colossal with Gleam", EPIC, 12, { grade = COLOSSAL, sheen = "Gleam", hardy = true } },
      { "13, a Colossal Ghost", LEGENDARY, 13, { grade = COLOSSAL, sheen = "Ghost" } },
      { "a Colossal with Opaline", EPIC, 10, { grade = COLOSSAL, sheen = "Opaline" } },
      { "a Colossal with Gleam", EPIC, 11, { grade = COLOSSAL, sheen = "Gleam" } },
      { "a Prize with Ghost", EPIC, 11, { grade = PRIZE, sheen = "Ghost" } },
      { "a Hardy Hefty with Ghost", EPIC, 10, { grade = HEFTY, sheen = "Ghost", hardy = true } },
      { "a sheened Lunker", LEGENDARY, 13, { grade = LUNKER, sheen = "Opaline" } },
      { "a Delicate, unsheened Runt pair", EPIC, 12, { grade = RUNT, pair = true } },
      { "a Hardy Runt pair", LEGENDARY, 13, { grade = RUNT, pair = true, hardy = true } },
      { "a Slight pair", LEGENDARY, 13, { grade = SLIGHT, pair = true } },
      { "everything", LEGENDARY, 29, { grade = LUNKER, sheen = "Ghost", hardy = true, pair = true } },
    }
    for _, row in ipairs(rows) do
      local q, score = Resident.quality(row[4])
      T.eq(score, row[3], row[1] .. ": score")
      T.eq(q, row[2], row[1] .. ": quality")
    end
  end)

  T.it("lists the parts in the card's order: grade, Hardy, sheen, matched pair (gdd.md:300)", function()
    local _, _, parts = Resident.quality({ grade = RUNT, sheen = "Opaline", hardy = true, pair = true })
    T.deepEq(parts, { { "Runt", 0 }, { "Hardy", 1 }, { "Opaline", 3 }, { "Matched pair", 12 } })
  end)

  -- gdd.md:271: a Bloated fish has an Uncommon floor and a "Bloated" tag. The tag is there above the floor too.
  T.it("never lets a Bloated fish fall below Uncommon, without giving it a point", function()
    local rows = { { RUNT, UNCOMMON, 0 }, { HEFTY, UNCOMMON, 3 }, { PRIZE, UNCOMMON, 5 }, { COLOSSAL, RARE, 7 }, { LUNKER, EPIC, 10 } }
    for _, row in ipairs(rows) do
      local q, score, parts = Resident.quality({ grade = row[1], bloated = true })
      T.eq(q, row[2], "quality of grade " .. row[1])
      T.eq(score, row[3], "score of grade " .. row[1])
      T.deepEq(parts, { { Resident.GRADES[row[1]], row[3] }, { "Bloated", 0 } }, "parts of grade " .. row[1])
    end
  end)
end)

T.describe("Resident.sum", function()
  local function sumOf(look) return Resident.sum(Resident.quality(look)) end

  T.it("reads as the document's own example, letter for letter (gdd.md:300)", function()
    T.eq(sumOf({ grade = HEFTY, sheen = "Gleam", hardy = true }), "Rare 8 = Hefty 3 + Hardy 1 + Gleam 4")
  end)

  T.it("leaves out a part worth nothing, except Bloated and a grade that stands alone", function()
    local rows = {
      { "Common 0 = Runt 0", { grade = RUNT } },
      { "Common 2 = Sound 2", { grade = SOUND } },
      { "Common 1 = Hardy 1", { grade = RUNT, hardy = true } },
      { "Epic 12 = Matched pair 12", { grade = RUNT, pair = true } },
      { "Legendary 13 = Hardy 1 + Matched pair 12", { grade = RUNT, hardy = true, pair = true } },
      { "Uncommon 2 = Sound 2 + Bloated 0", { grade = SOUND, bloated = true } },
      { "Uncommon 1 = Hardy 1 + Bloated 0", { grade = RUNT, hardy = true, bloated = true } },
      { "Uncommon 0 = Runt 0 + Bloated 0", { grade = RUNT, bloated = true } },
      { "Epic 10 = Lunker 10", { grade = LUNKER } },
    }
    for _, row in ipairs(rows) do T.eq(sumOf(row[2]), row[1]) end
  end)
end)

-- A saved traits string. Without `over` it is a plain Delicate, Curious fish; `over` replaces whole pairs.
local function traits(over)
  local g = { growth1 = { "0", "0" }, growth2 = { "0", "0" }, growth3 = { "0", "0" }, bounty1 = { "0", "0" }, bounty2 = { "0", "0" },
    hardiness = { "Delicate", "Delicate" }, temperament = { "Curious", "Curious" }, sheen = { "Plain", "Plain" },
    mark = { "none", "none" }, fertility = { "0", "0" }, tempo = { "0", "0" }, water = { "fresh", "fresh" } }
  for name, pair in pairs(over or {}) do g[name] = pair end
  return ns.Genetics.serialize(ns.Genes.defs, g)
end

-- A saved record (living-barrel.md section 1). 6291 is Raw Brilliant Smallfish, tier I; 13889 is tier V.
local function record(over)
  local r = { item = 6291, at = "brook", grade = SOUND, w = 88, q = COMMON, traits = traits(), stage = 3, careSec = 0,
    fedUntil = 1200, makeUntil = 0, acc = 0, flags = 0, origin = { map = 1429, ts = 1766600000, n = 7, who = 1001 } }
  for k, v in pairs(over or {}) do r[k] = v end
  return r
end

T.describe("Resident.facts", function()
  T.it("tells everything the other sims need of a sound fish", function()
    T.deepEq(Resident.facts(record()), { item = 6291, tier = 1, q = COMMON, score = 2, parts = { { "Sound", 2 } }, grade = SOUND, w = 88,
      hardy = false, temperament = "Curious", pair = false, carrier = false, yield = 0.9, style = "surface", seasonal = false,
      bloated = false, seeded = false, forced = false, lunker = false, unreadable = false })
    local rich = record({ item = 13889, grade = LUNKER, w = 2600, q = LEGENDARY, flags = 4, traits = traits({
      hardiness = { "Hardy", "Delicate" }, temperament = { "Flighty", "Ornery" }, sheen = { "Gleam", "Ghost" },
      mark = { "Starlit", "Starlit" }, bounty1 = { "2", "2" }, bounty2 = { "2", "2" } }) })
    T.deepEq(Resident.facts(rich), { item = 13889, tier = 5, q = LEGENDARY, score = 26,
      parts = { { "Lunker", 10 }, { "Hardy", 1 }, { "Opaline", 3 }, { "Matched pair", 12 } }, grade = LUNKER, w = 2600,
      hardy = true, temperament = "Flighty", sheen = "Opaline", mark = "Starlit", pair = true, carrier = false, yield = 1.3,
      style = "darter", seasonal = false, bloated = false, seeded = false, forced = true, lunker = true, unreadable = false })
  end)

  -- living-barrel.md section 7: a string that cannot be read does not refuse the fish, which was really caught.
  T.it("gives a fish whose traits cannot be read plain traits, and keeps its stored quality and its string", function()
    local good = traits({ hardiness = { "Hardy", "Hardy" }, sheen = { "Ghost", "Ghost" }, mark = { "Starlit", "Starlit" } })
    local otherDefs = ns.Util.deepCopy(ns.Genes.defs)
    otherDefs.loci[12].alleles[4] = "w5"
    otherDefs.loci[12].dominance = { { "fresh", "salt", "twilight", "w5" } }
    local other = ns.Genetics.serialize(otherDefs, ns.Genetics.deserialize(ns.Genes.defs, good))
    T.eq(#other, #good, "a sound string of the same length, from other definitions")
    local strings = { empty = "", ["one letter changed"] = good:sub(1, 9) .. "z" .. good:sub(11), ["cut short"] = good:sub(1, 20),
      ["too long"] = good .. "A", ["the chat escape"] = good:sub(1, 29) .. "|", bytes = "\0\255\1", huge = ("A"):rep(5000), ["other definitions"] = other }
    for name, str in pairs(strings) do
      local r = record({ traits = str, q = EPIC, grade = HEFTY, flags = 4 })
      local f = Resident.facts(r)
      T.deepEq(f, { item = 6291, tier = 1, q = EPIC, score = 3, parts = { { "Hefty", 3 } }, grade = HEFTY, w = 88, hardy = false,
        temperament = "Curious", pair = false, carrier = false, yield = 1, style = "surface", seasonal = false, bloated = false,
        seeded = false, forced = true, lunker = false, unreadable = true }, name)
      T.eq(r.traits, str, name .. ": the string stays as found")
    end
  end)

  T.it("never counts a hidden trait toward quality (gdd.md:300)", function()
    local visible = { hardiness = { "Hardy", "Hardy" }, sheen = { "Plain", "Plain" }, mark = { "none", "none" } }
    local hidden = { growth1 = { "3", "3" }, growth2 = { "3", "3" }, growth3 = { "3", "3" }, bounty1 = { "2", "2" }, bounty2 = { "2", "2" },
      fertility = { "2", "2" }, tempo = { "2", "2" }, water = { "twilight", "twilight" }, hardiness = { "Hardy", "Delicate" },
      temperament = { "Placid", "Ornery" }, sheen = { "Plain", "Ghost" }, mark = { "none", "Starlit" } }
    local plain = Resident.facts(record({ grade = HEFTY, traits = traits(visible) }))
    T.eq(plain.score, 4)
    for name, pair in pairs(hidden) do
      local over = { hardiness = visible.hardiness }
      over[name] = pair
      local f = Resident.facts(record({ grade = HEFTY, traits = traits(over) }))
      T.eq(f.q, plain.q, name .. ": quality")
      T.eq(f.score, plain.score, name .. ": score")
      T.deepEq(f.parts, plain.parts, name .. ": parts")
    end
  end)

  -- gdd.md:418: carriers glint at night. Which mark they carry is hidden until it is studied (K21), so `mark` stays nil.
  T.it("tells a mark's carrier from a matched pair, and names only the pair's mark", function()
    local rows = {
      { "one copy", { "none", "Starlit" }, nil, false, true },
      { "a matched pair", { "Starlit", "Starlit" }, "Starlit", true, false },
      { "two different marks", { "Starlit", "m2" }, nil, false, true },
      { "no mark", { "none", "none" }, nil, false, false },
    }
    for _, row in ipairs(rows) do
      local f = Resident.facts(record({ traits = traits({ mark = row[2] }) }))
      T.eq(f.mark, row[3], row[1] .. ": mark")
      T.eq(f.pair, row[4], row[1] .. ": pair")
      T.eq(f.carrier, row[5], row[1] .. ": carrier")
      T.eq(f.score, row[4] and 14 or 2, row[1] .. ": score")
    end
  end)

  T.it("works the quality out from the fish, not from the number saved beside it", function()
    T.eq(Resident.facts(record({ grade = COLOSSAL, q = COMMON })).q, RARE)
  end)

  T.it("knows the species' tier and season, for a fish without a row too", function()
    local rows = { { 13889, 5, false }, { 13759, 4, false }, { 13755, 1, true }, { 13756, 1, true }, { 990001, 1, false } }
    for _, row in ipairs(rows) do
      local f = Resident.facts(record({ item = row[1] }))
      T.eq(f.item, row[1])
      T.eq(f.tier, row[2], "tier of " .. row[1])
      T.eq(f.seasonal, row[3], "season of " .. row[1])
    end
  end)

  T.it("holds a Bloated fish at Uncommon", function()
    local f = Resident.facts(record({ grade = SLIGHT, flags = 1 }))
    T.eq(f.bloated, true)
    T.eq(Resident.sum(f.q, f.score, f.parts), "Uncommon 1 = Slight 1 + Bloated 0")
  end)

  T.it("calls only the seventh grade a Lunker", function()
    for grade = RUNT, LUNKER do T.eq(Resident.facts(record({ grade = grade })).lunker, grade == LUNKER, "grade " .. grade) end
  end)

  T.it("changes nothing in the record it reads", function()
    local r = record({ flags = 5 })
    Resident.facts(r)
    T.deepEq(r, record({ flags = 5 }))
  end)
end)

T.describe("Resident.style", function()
  -- gdd.md:416 lets the temperament choose the swim style; which one is a provisional choice of ours.
  T.it("gives each temperament a swim style that Sim/Motion.lua has, and midwater to anything else", function()
    local want = { Placid = "drifter", Shoaling = "midwater", Curious = "surface", Flighty = "darter", Ornery = "lurker" }
    for temperament, style in pairs(want) do
      T.eq(Resident.style(temperament), style, temperament)
      T.truthy(ns.Motion.STYLES[style], style .. " is a style")
      T.eq(Resident.facts(record({ traits = traits({ temperament = { temperament, temperament } }) })).style, style, temperament)
    end
    T.eq(Resident.style("Grumpy"), "midwater")
    T.eq(Resident.style(nil), "midwater")
    T.truthy(ns.Motion.STYLES.midwater, "midwater is a style")
    T.eq(Resident.TUNABLE.provisional, true)
  end)
end)

T.describe("Resident.has and Resident.set", function()
  local FLAGS = { "bloated", "seeded", "forced" } -- worth 1, 2 and 4 (living-barrel.md section 1)

  T.it("reads every mix of the three flags", function()
    for flags = 0, 7 do
      local want = { flags % 2 == 1, flags % 4 >= 2, flags >= 4 }
      for i, name in ipairs(FLAGS) do T.eq(Resident.has(record({ flags = flags }), name), want[i], name .. " in " .. flags) end
    end
  end)

  T.it("sets each flag once: setting it again changes nothing", function()
    local r = record()
    for i, want in ipairs({ 1, 3, 7 }) do
      Resident.set(r, FLAGS[i])
      T.eq(r.flags, want, FLAGS[i])
      Resident.set(r, FLAGS[i])
      T.eq(r.flags, want, FLAGS[i] .. " again")
    end
  end)

  T.it("leaves a later rung's flags alone (living-barrel.md section 7)", function()
    local r = record({ flags = 8 + 16 + 2 ^ 40 })
    for _, name in ipairs(FLAGS) do T.eq(Resident.has(r, name), false, name) end
    Resident.set(r, "seeded")
    T.eq(r.flags, 8 + 16 + 2 ^ 40 + 2)
    T.eq(Resident.has(r, "seeded"), true)
  end)

  -- check() lets damaged flags through, and Aquarium.repair makes them 0. Until then they read as 0 here too.
  T.it("takes damaged flags for none, in facts() too", function()
    local odd = { "x", "7", 0 / 0, 1 / 0, -1, -1 / 0, 7.5, 2 ^ 53, {}, true }
    for i = 0, #odd do
      local r = record()
      r.flags = odd[i] -- nil for i = 0
      local f = Resident.facts(r)
      for _, name in ipairs(FLAGS) do
        T.eq(Resident.has(r, name), false, name .. " in " .. tostring(odd[i]))
        T.eq(f[name], false, "facts: " .. name .. " in " .. tostring(odd[i]))
      end
      Resident.set(r, "forced")
      T.eq(r.flags, 4, "set over " .. tostring(odd[i]))
    end
  end)

  T.it("refuses a flag it does not know, instead of answering no", function()
    T.raises(function() Resident.has(record(), "bloted") end, "bloted")
    T.raises(function() Resident.set(record(), "bloted") end, "bloted")
  end)
end)

-- living-barrel.md section 7: only what cannot be a fish at all is refused. Everything else is mended where it stands.
T.describe("Resident.check", function()
  T.it("accepts a sound record", function()
    T.eq(Resident.check(record()), true)
  end)

  T.it("refuses each field a fish cannot be without, when it is missing or impossible, and says which", function()
    local function refused(field, value)
      local r = record()
      r[field] = value -- nil removes it
      local ok, why = Resident.check(r)
      T.eq(ok, nil, field .. " = " .. tostring(value))
      T.eq(why, "bad " .. field, field .. " = " .. tostring(value))
    end
    local top = { grade = 7, q = 5, stage = 3, item = 2 ^ 53 - 1, w = 2 ^ 53 - 1 }
    for field, hi in pairs(top) do
      refused(field, nil)
      for _, bad in ipairs({ 0, -1, 1.5, 0 / 0, 1 / 0, -1 / 0, hi + 1, "1", true, {} }) do refused(field, bad) end
      for _, good in ipairs({ 1, hi }) do
        T.eq(Resident.check(record({ [field] = good })), true, field .. " = " .. good)
      end
    end
    refused("traits", nil)
    for _, bad in ipairs({ 5, true, {}, 0 / 0 }) do refused("traits", bad) end
  end)

  T.it("refuses what is no table", function()
    for _, bad in ipairs({ "fish", 6291, true }) do
      local ok, why = Resident.check(bad)
      T.eq(ok, nil, tostring(bad))
      T.eq(why, "not a table", tostring(bad))
    end
    T.eq((Resident.check(nil)), nil)
  end)

  T.it("accepts what later rungs save, and facts() reads it", function()
    local later = { { at = "nursery" }, { at = "saltreach" }, { at = "waiting" }, { stage = 1 }, { stage = 2 }, { flags = 8 }, { flags = 1023 },
      { p1 = 4, p2 = 9, echo = { id = "x" } } }
    for i, over in ipairs(later) do
      T.eq(Resident.check(record(over)), true, "case " .. i)
      T.eq(Resident.facts(record(over)).item, 6291, "case " .. i)
    end
  end)

  T.it("leaves a damaged field that can be mended to Aquarium.repair, and facts() still reads the fish", function()
    for _, field in ipairs({ "at", "careSec", "fedUntil", "makeUntil", "acc", "flags", "origin", "name", "iq" }) do
      for _, bad in ipairs({ false, -1, 1.5, 0 / 0, "x", {} }) do
        local r = record({ [field] = bad })
        T.eq(Resident.check(r), true, field .. " = " .. tostring(bad))
        T.eq(Resident.facts(r).score, 2, field .. " = " .. tostring(bad))
      end
      local r = record()
      r[field] = nil
      T.eq(Resident.check(r), true, "no " .. field)
      T.eq(Resident.facts(r).score, 2, "no " .. field)
    end
    local r = record({ traits = "not a bloodline" })
    T.eq(Resident.check(r), true, "traits that cannot be read")
    T.eq(Resident.facts(r).unreadable, true)
  end)
end)

T.describe("Resident.new", function()
  -- The fields of ns.CatchRoll's result that a record keeps, and some that it does not.
  local function roll(over)
    local out = { item = 6291, caught = 6291, bloated = false, unknown = false, home = true, grade = HEFTY, w = 124, q = RARE, score = 8,
      parts = {}, traits = traits({ hardiness = { "Hardy", "Hardy" }, sheen = { "Gleam", "Gleam" } }), sheen = "Gleam", hardy = true,
      temperament = "Curious", lunker = false }
    for k, v in pairs(over or {}) do out[k] = v end
    return out
  end
  local ORIGIN = { map = 1429, ts = 1766600000, n = 41, who = 1001 }

  T.it("turns a roll into a saved record: an adult, with every counter at 0", function()
    local r = Resident.new(roll(), "brook", ORIGIN)
    T.deepEq(r, { item = 6291, at = "brook", grade = HEFTY, w = 124, q = RARE, traits = roll().traits, stage = 3, careSec = 0,
      fedUntil = 0, makeUntil = 0, acc = 0, flags = 0, origin = ORIGIN })
    T.eq(Resident.check(r), true)
    local f = Resident.facts(r)
    T.eq(Resident.sum(f.q, f.score, f.parts), "Rare 8 = Hefty 3 + Hardy 1 + Gleam 4")
  end)

  T.it("puts it where it is told, and flags a Bloated fish and a roll that pity forced", function()
    T.eq(Resident.new(roll(), "reserve", ORIGIN).at, "reserve")
    T.eq(Resident.new(roll({ bloated = true }), "brook", ORIGIN).flags, 1)
    T.eq(Resident.new(roll({ forced = { sheen = true } }), "brook", ORIGIN).flags, 4)
    T.eq(Resident.new(roll({ bloated = true, forced = { prize = true, sheen = true } }), "brook", ORIGIN).flags, 5)
  end)

  -- living-barrel.md section 1: origin = { map, ts, n, who, slot = nil or above 0 }; who 0 is unknown.
  T.it("copies the origin in the saved shape, so two fish never share one table", function()
    local given = { map = 1429, ts = 1766600000, n = 41, who = 1001, slot = 2, character = "not saved" }
    local a, b = Resident.new(roll(), "brook", given), Resident.new(roll(), "brook", given)
    T.deepEq(a.origin, { map = 1429, ts = 1766600000, n = 41, who = 1001, slot = 2 })
    given.n = 42
    b.origin.map = 1
    T.eq(a.origin.n, 41)
    T.eq(a.origin.map, 1429)
    T.deepEq(Resident.new(roll(), "brook", { ts = 1766600000, slot = 0 }).origin, { map = 0, ts = 1766600000, n = 0, who = 0 })
  end)
end)
