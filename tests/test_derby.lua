-- Sim/Derby.lua: a derby on flat water that every receiver can check by itself (gdd.md section 6.10, K66).
-- Implements docs/design/owner-forks.md#decided-social-2026-12-01. Evidence tier: stub-verified.
-- Every name and item here is invented; no weight is a real species'.
local T = ...

-- Derby comes first, so that it can take nothing from the others while it loads: the TOC may list Sim in any order.
local function fresh()
  local ns = {}
  for _, f in ipairs({ "Sim/Derby.lua", "Sim/Rolls.lua", "Sim/SocialModel.lua", "Data/Constants.lua" }) do
    assert(loadfile("AzerothAquarium/" .. f))("AzerothAquarium", ns)
  end
  return ns.Derby, ns
end

local START = 1766930400 -- any server time in whole seconds

local function opening(over)
  local o = { host = "Angler-Host", salt = 77, start = START, minutes = 30, route = "GUILD" }
  for k, v in pairs(over or {}) do o[k] = v end
  return o
end

-- Six invented species, two of them of a single weight, and one Bloated fish that counts as the first (gdd.md:271).
local RANGES = { [990001] = { 10, 200 }, [990002] = { 100, 5000 }, [990003] = { 50, 900 }, [990004] = { 300, 3250 },
  [990005] = { 300, 300 }, [990006] = { 300, 300 }, [990011] = { 10, 200, 990001 } }
local CTX = {
  skew = 2,
  range = function(item)
    if RANGES[item] then return unpack(RANGES[item]) end
  end,
}

-- An honest catch in the derby of opening(), `at` seconds after its start.
local function caught(D, who, seq, item, at)
  local r = RANGES[item]
  return { seq = seq, item = item, at = START + at,
    w = D.weight(77, who, seq, item, { lo = r[1], hi = r[2], skew = CTX.skew }) }
end

-- n honest catches of one species, 10 s apart from the second `from` on, sent one by one.
local function fishFor(D, d, who, n, item, from)
  for i = 1, n do T.eq(D.add(d, who, { caught(D, who, i, item, from + 10 * i) }, CTX), 1) end
end

T.describe("opening a derby", function()
  T.it("waits for its start, is open for exactly its minutes, then is over", function()
    local D = fresh()
    for minutes, seconds in pairs({ [30] = 1800, [60] = 3600 }) do
      local d = D.open(opening({ minutes = minutes }))
      T.eq(D.status(d, START - 1), "waiting")
      T.eq(D.status(d, START), "open")
      T.eq(D.status(d, START + seconds - 1), "open", "the last second")
      T.eq(D.status(d, START + seconds), "over")
    end
  end)

  T.it("keeps what the OPEN message carries", function()
    local D = fresh()
    local d = D.open(opening({ host = "Angler Host", route = "PARTY" }))
    T.eq(d.host, "Angler-Host", "one form of the name")
    T.eq(d.salt, 77)
    T.eq(d.start, START)
    T.eq(d.minutes, 30)
    T.eq(d.route, "PARTY")
    T.truthy(D.open(opening({ route = "RAID" })), "a party grown into a raid")
  end)

  T.it("refuses what is no derby, and names the field", function()
    local D = fresh()
    for _, case in ipairs({
      { "host", "Angler" }, { "host", 5 }, { "host", "Angler-Host-Third" },
      { "salt", "77" }, { "salt", -1 }, { "salt", 1.5 }, { "salt", 2 ^ 53 }, { "salt", 0 / 0 },
      { "start", -1 }, { "start", START + 0.5 }, { "start", 2 ^ 53 }, { "start", "soon" },
      { "minutes", 45 }, { "minutes", 0 }, { "minutes", "30" },
      { "route", "WHISPER" }, { "route", "guild" }, { "route", 1 },
    }) do
      local d, why = D.open(opening({ [case[1]] = case[2] }))
      T.eq(d, nil, case[1] .. " " .. tostring(case[2]))
      T.eq(why, case[1])
    end
    for _, field in ipairs({ "host", "salt", "start", "minutes", "route" }) do
      local o = opening()
      o[field] = nil
      local d, why = D.open(o)
      T.eq(d, nil, "no " .. field)
      T.eq(why, field)
    end
  end)
end)

-- The weights below come from an independent program: murmur3, MRG32k3a and the skew written in Python from the header of
-- Sim/Rolls.lua, not from its code.
T.describe("the weight of a catch", function()
  local BIG = { lo = 100, hi = 5000, skew = 2 }

  T.it("is the same on any client, and another one when any of the five facts differs", function()
    for _ = 1, 2 do
      local D = fresh()
      T.eq(D.weight(77, "Angler-One", 1, 990001, BIG), 581)
      T.eq(D.weight(78, "Angler-One", 1, 990001, BIG), 468, "the host's salt")
      T.eq(D.weight(77, "Angler-Two", 1, 990001, BIG), 2205, "the sender")
      T.eq(D.weight(77, "Angler-One", 2, 990001, BIG), 415, "the number")
      T.eq(D.weight(77, "Angler-One", 1, 990002, BIG), 712, "the item")
      T.eq(D.weight(77, "Angler-One", 1, 990001, { lo = 10, hi = 200, skew = 2 }), 29, "the species' range")
    end
  end)

  T.it("does not depend on which form of the name a client was given", function()
    local D = fresh()
    T.eq(D.weight(77, "Angler One", 1, 990001, BIG), 581)
    T.eq(D.weight(77, "Angler", 1, 990001, BIG), nil, "no full name, no weight")
  end)

  -- glibc's pow rounds this roll's square up by one bit, and a range of 2^52 shows it: ...536. The product, rounded once
  -- from the exact square, is ...535, as IEEE 754 has it everywhere.
  T.it("squares the roll by a product, never by the platform's pow", function()
    T.eq(fresh().weight(77, "Angler-One", 6789, 990001, { lo = 0, hi = 4503599627370496, skew = 2 }), 2435441549072535)
  end)

  T.it("knows no other exponent, and stops rather than weigh by one", function()
    local D = fresh()
    for _, skew in ipairs({ 1, 2.2, 3, 0 / 0, "2", false }) do
      T.raises(function() D.weight(77, "Angler-One", 1, 990001, { lo = 100, hi = 5000, skew = skew }) end, "exponent",
        tostring(skew))
    end
    T.raises(function() D.weight(77, "Angler-One", 1, 990001, { lo = 100, hi = 5000 }) end, "exponent", "none")
    local d, c = D.open(opening()), caught(D, "Angler-One", 1, 990001, 60)
    T.raises(function() D.add(d, "Angler-One", { c }, { skew = 2.2, range = CTX.range }) end, "exponent", "a catch")
  end)
end)

T.describe("a catch that arrives", function()
  -- Sends one honest catch, number 4 at 60 s, with some of its facts changed: "kept", or the reason and the number told.
  local function try(change, item)
    local D = fresh()
    local d = D.open(opening())
    local c = caught(D, "Angler-One", 4, item or 990002, 60)
    for k, v in pairs(change) do c[k] = v end
    local empty = D.hash(d)
    local kept, refusals = D.add(d, "Angler-One", { c }, CTX)
    if kept == 1 then
      T.deepEq(refusals, {})
      T.eq(#D.table(d), 1)
      T.truthy(D.hash(d) ~= empty, "it is in the hash")
      return "kept"
    end
    T.eq(#refusals, 1)
    T.deepEq(D.table(d), {}, "a refused catch is not in the table")
    T.eq(D.hash(d), empty, "nor in the hash")
    T.deepEq(D.refused(d), {}, "and is told once, by add")
    return refusals[1].reason, refusals[1].seq
  end

  local function refusedFor(reason, change, item)
    local why, seq = try(change, item)
    T.eq(why, reason)
    T.eq(seq, 4)
  end

  T.it("counts from the first second of the window to the last", function()
    T.eq(try({ at = START }), "kept")
    T.eq(try({ at = START + 1799 }), "kept")
    refusedFor("window", { at = START - 1 })
    refusedFor("window", { at = START + 1800 })
  end)

  T.it("counts from second 0 when the derby starts there", function()
    local D = fresh()
    local d = D.open(opening({ start = 0 }))
    local c = caught(D, "Angler-One", 1, 990001, 0)
    c.at = 0
    T.eq(D.status(d, 0), "open")
    T.eq(D.add(d, "Angler-One", { c }, CTX), 1)
  end)

  T.it("weighs exactly what our own roll says, not one hundredth more or less", function()
    T.eq(try({ w = 1792 }), "kept") -- the Python program's
    refusedFor("weight", { w = 1793 })
    refusedFor("weight", { w = 1791 })
  end)

  T.it("never weighs more than its species can", function()
    T.eq(try({ w = 300 }, 990005), "kept")
    refusedFor("ceiling", { w = 301 }, 990005)
    refusedFor("ceiling", { w = 5001 })
  end)

  T.it("is of a species we know", function()
    refusedFor("unknown", { item = 990099 })
  end)

  T.it("is weighed as the sender's, whoever else could have caught it", function()
    local D = fresh()
    local d = D.open(opening())
    local kept, refusals = D.add(d, "Angler-Two", { caught(D, "Angler-One", 1, 990002, 60) }, CTX)
    T.eq(kept, 0)
    T.deepEq(refusals, { { seq = 1, reason = "weight" } })
  end)

  T.it("has all its facts, each a whole number", function()
    for _, field in ipairs({ "item", "at", "w" }) do
      for _, bad in ipairs({ "5", 60.5, 0 / 0, 1 / 0, -1, true, {} }) do
        refusedFor("malformed", { [field] = bad })
      end
    end
    refusedFor("malformed", { item = 0 })
    refusedFor("malformed", { w = 0 })
    for _, bad in ipairs({ "4", 1.5, 0 / 0, 1 / 0, 0, -1 }) do
      local why, seq = try({ seq = bad })
      T.eq(why, "malformed", tostring(bad))
      T.eq(seq, nil, "an odd number is not passed on")
    end
  end)

  -- 3 catches in 3 s for 30 minutes are 1,800.
  T.it("has a number that the window has room for", function()
    local D = fresh()
    for minutes, most in pairs({ [30] = 1800, [60] = 3600 }) do
      local d = D.open(opening({ minutes = minutes }))
      T.eq(D.add(d, "Angler-One", { caught(D, "Angler-One", most, 990002, 60) }, CTX), 1)
      local kept, refusals = D.add(d, "Angler-One", { caught(D, "Angler-One", most + 1, 990002, 60) }, CTX)
      T.eq(kept, 0)
      T.eq(refusals[1].reason, "malformed")
    end
  end)
end)

T.describe("a batch of catches", function()
  local function batch(D, n)
    local out = {}
    for i = 1, n do out[i] = caught(D, "Angler-One", i, 990001, 10 * i) end
    return out
  end

  T.it("holds at most five, and a longer one is refused whole", function()
    local D = fresh()
    local d = D.open(opening())
    local kept, refusals = D.add(d, "Angler-One", batch(D, 6), CTX)
    T.eq(kept, 0)
    T.deepEq(refusals, { { reason = "batch" } })
    T.deepEq(D.table(d), {})
    kept, refusals = D.add(d, "Angler-One", batch(D, 5), CTX)
    T.eq(kept, 5)
    T.deepEq(refusals, {})
    T.eq(D.table(d)[1].fish, 5)
  end)

  T.it("is a list without holes, however the table was made", function()
    local D = fresh()
    local c = batch(D, 5)
    local grown = { c[1], c[2], c[3] }
    grown[5] = c[5]
    local named = batch(D, 2)
    named.last = c[3]
    for _, sent in ipairs({ { c[1], c[2], c[3], nil, c[5] }, grown, { [2] = c[2] }, named }) do
      local d = D.open(opening())
      local kept, refusals = D.add(d, "Angler-One", sent, CTX)
      T.eq(kept, 0)
      T.deepEq(refusals, { { reason = "batch" } })
      T.deepEq(D.table(d), {})
    end
  end)

  T.it("keeps its good catches when some are bad, and says which", function()
    local D = fresh()
    local d = D.open(opening())
    local sent = batch(D, 4)
    sent[1].w = sent[1].w + 1
    sent[3].at = START - 5
    sent[4], sent[5] = "a catch", 7
    local kept, refusals = D.add(d, "Angler-One", sent, CTX)
    T.eq(kept, 1)
    T.deepEq(refusals, { { seq = 1, reason = "weight" }, { seq = 3, reason = "window" }, { reason = "malformed" },
      { reason = "malformed" } })
  end)

  T.it("needs a sender with a full name, and is a list", function()
    local D = fresh()
    local d = D.open(opening())
    local kept, refusals = D.add(d, "Angler", batch(D, 2), CTX)
    T.eq(kept, 0)
    T.deepEq(refusals, { { reason = "sender" } })
    for _, bad in ipairs({ "text", 5, false }) do
      kept, refusals = D.add(d, "Angler-One", bad, CTX)
      T.eq(kept, 0)
      T.deepEq(refusals, { { reason = "batch" } })
    end
  end)

  T.it("is copied, so that the message may change afterwards", function()
    local D = fresh()
    local d = D.open(opening())
    local sent = batch(D, 1)
    D.add(d, "Angler-One", sent, CTX)
    local w = sent[1].w
    sent[1].w, sent[1].at = 9, 9
    T.eq(D.heaviest(d).w, w)
  end)
end)

T.describe("three catches in three seconds", function()
  -- Catches at these seconds, numbered in this order (or as numbers says): how many fish count, and the numbers refused.
  local function burst(seconds, numbers)
    local D = fresh()
    local d = D.open(opening())
    for i = 1, #seconds do
      T.eq(D.add(d, "Angler-One", { caught(D, "Angler-One", numbers and numbers[i] or i, 990001, seconds[i]) }, CTX), 1)
    end
    local out = {}
    for _, r in ipairs(D.refused(d)) do
      T.eq(r.sender, "Angler-One")
      T.eq(r.reason, "burst")
      out[#out + 1] = r.seq
    end
    return D.table(d)[1].fish, table.concat(out, " ")
  end

  local function expect(seconds, numbers, fish, refused)
    local n, r = burst(seconds, numbers)
    T.eq(n, fish)
    T.eq(r, refused)
  end

  T.it("are the most that count, at once or not", function()
    expect({ 60, 60, 60 }, nil, 3, "")
    expect({ 60, 60, 60, 60 }, nil, 3, "4")
    expect({ 60, 60, 61, 62 }, nil, 3, "4")
    expect({ 60, 61, 62, 63 }, nil, 4, "") -- the same four over four seconds
    expect({ 60, 60, 60, 63 }, nil, 4, "")
  end)

  T.it("are the first three by time, and by number within a second, whenever they arrived", function()
    expect({ 62, 62, 61, 60 }, { 7, 1, 8, 9 }, 3, "7")
    expect({ 60, 60, 60, 60 }, { 12, 2, 10, 9 }, 3, "12")
  end)

  T.it("leave no room taken by a refused one", function()
    expect({ 60, 60, 60, 62, 63, 63, 63 }, nil, 6, "4")
  end)

  T.it("are each angler's own", function()
    local D = fresh()
    local d = D.open(opening())
    for _, who in ipairs({ "Angler-One", "Angler-Two" }) do
      D.add(d, who, { caught(D, who, 1, 990001, 60), caught(D, who, 2, 990001, 60), caught(D, who, 3, 990001, 60) }, CTX)
    end
    T.deepEq(D.refused(d), {})
  end)
end)

T.describe("a number sent twice", function()
  local function two(first, second, more)
    local D = fresh()
    local d = D.open(opening())
    D.add(d, "Angler-One", { caught(D, "Angler-One", 1, 990001, 60) }, CTX)
    local alone = D.hash(d)
    local kept, refusals = 0, 0
    for _, c in ipairs({ first(D), second(D), more and more(D) }) do
      local k, r = D.add(d, "Angler-One", { c }, CTX)
      kept, refusals = kept + k, refusals + #r
    end
    return D, d, alone, kept, refusals
  end
  local function honest(D) return caught(D, "Angler-One", 4, 990002, 90) end
  local function changed(field, by)
    return function(D)
      local c = honest(D)
      c[field] = c[field] + by
      return c
    end
  end

  T.it("for the same catch counts once", function()
    local D, d, alone, kept = two(honest, honest)
    T.eq(kept, 2)
    T.eq(D.table(d)[1].fish, 2)
    T.deepEq(D.refused(d), {})
    T.truthy(D.hash(d) ~= alone)
  end)

  T.it("for two different catches counts for neither, however often either comes again", function()
    local function otherItem(D) return caught(D, "Angler-One", 4, 990003, 90) end
    for _, other in ipairs({ otherItem, changed("at", 1) }) do
      for _, last in ipairs({ honest, other }) do
        local D, d, alone, kept = two(honest, other, last)
        T.eq(kept, 3, "each could have been true")
        T.eq(D.table(d)[1].fish, 1)
        T.eq(D.hash(d), alone)
        T.deepEq(D.refused(d), { { sender = "Angler-One", seq = 4, reason = "number" } })
      end
    end
  end)

  T.it("for two items is two catches, though all else is equal", function()
    local D = fresh()
    local d = D.open(opening())
    local a, b = caught(D, "Angler-One", 1, 990005, 60), caught(D, "Angler-One", 1, 990006, 60)
    T.eq(a.w, b.w)
    D.add(d, "Angler-One", { a, b }, CTX)
    T.deepEq(D.table(d), {})
  end)

  T.it("still counts when the other one could not have been true", function()
    local heavier, lighter = changed("w", 1), changed("w", -1)
    for _, order in ipairs({ { honest, heavier }, { heavier, honest }, { honest, lighter }, { lighter, honest } }) do
      local D, d, _, kept, refusals = two(order[1], order[2])
      T.eq(kept, 1)
      T.eq(refusals, 1)
      T.eq(D.table(d)[1].fish, 2)
      T.deepEq(D.refused(d), {})
    end
  end)

  T.it("takes no room in a burst", function()
    local D = fresh()
    local d = D.open(opening())
    D.add(d, "Angler-One", { caught(D, "Angler-One", 1, 990001, 60), caught(D, "Angler-One", 1, 990002, 60),
      caught(D, "Angler-One", 2, 990001, 60), caught(D, "Angler-One", 3, 990001, 60),
      caught(D, "Angler-One", 4, 990001, 60) }, CTX)
    T.eq(D.table(d)[1].fish, 3)
    T.deepEq(D.refused(d), { { sender = "Angler-One", seq = 1, reason = "number" } })
  end)

  T.it("is a matter of one angler: everybody numbers his own from 1", function()
    local D = fresh()
    local d = D.open(opening())
    D.add(d, "Angler-One", { caught(D, "Angler-One", 1, 990001, 60) }, CTX)
    D.add(d, "Angler-Two", { caught(D, "Angler-Two", 1, 990002, 70) }, CTX)
    T.eq(#D.table(d), 2)
    T.deepEq(D.refused(d), {})
  end)

  T.it("leaves no row to an angler with nothing else", function()
    local D = fresh()
    local d = D.open(opening())
    D.add(d, "Angler-One", { caught(D, "Angler-One", 1, 990001, 60), caught(D, "Angler-One", 1, 990002, 60) }, CTX)
    T.deepEq(D.table(d), {})
    T.eq(D.heaviest(d), nil)
    T.eq(D.finishers(d), 0)
  end)
end)

T.describe("the list of refused catches", function()
  T.it("goes by angler and then by number, whatever came first", function()
    local D = fresh()
    local d = D.open(opening())
    for _, who in ipairs({ "Angler-Two", "Angler-One" }) do
      D.add(d, who, { caught(D, who, 9, 990001, 90), caught(D, who, 9, 990002, 90) }, CTX)
      for i = 4, 1, -1 do D.add(d, who, { caught(D, who, i, 990001, 60) }, CTX) end
    end
    T.deepEq(D.refused(d), {
      { sender = "Angler-One", seq = 4, reason = "burst" }, { sender = "Angler-One", seq = 9, reason = "number" },
      { sender = "Angler-Two", seq = 4, reason = "burst" }, { sender = "Angler-Two", seq = 9, reason = "number" },
    })
  end)
end)

T.describe("the table", function()
  local function names(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = r.place .. " " .. r.sender end
    return table.concat(out, ", ")
  end

  T.it("goes by fish caught, whatever they weigh and however many species they are", function()
    local D = fresh()
    local d = D.open(opening())
    fishFor(D, d, "Angler-One", 4, 990001, 100) -- at most 2 lb each
    for i, item in ipairs({ 990002, 990003, 990004 }) do D.add(d, "Angler-Two", { caught(D, "Angler-Two", i, item, 9 * i) }, CTX) end
    T.deepEq(D.table(d), {
      { sender = "Angler-One", fish = 4, species = 1, place = 1 },
      { sender = "Angler-Two", fish = 3, species = 3, place = 2 },
    })
    T.eq(D.heaviest(d).sender, "Angler-Two", "the heavy fish has its badge")
  end)

  T.it("then by species, then by who had his last fish first", function()
    local D = fresh()
    local d = D.open(opening())
    fishFor(D, d, "Angler-Aa", 2, 990001, 0)   -- one species, done first
    fishFor(D, d, "Angler-Bb", 2, 990003, 500) -- one species, done later
    D.add(d, "Angler-Cc", { caught(D, "Angler-Cc", 1, 990001, 800), caught(D, "Angler-Cc", 2, 990002, 900) }, CTX)
    T.eq(names(D.table(d)), "1 Angler-Cc, 2 Angler-Aa, 3 Angler-Bb")
    fishFor(D, d, "Angler-Dd", 1, 990001, 0) -- the first fish of all, but its second came last
    D.add(d, "Angler-Dd", { caught(D, "Angler-Dd", 2, 990001, 700) }, CTX)
    T.eq(names(D.table(d)), "1 Angler-Cc, 2 Angler-Aa, 3 Angler-Bb, 4 Angler-Dd")
  end)

  T.it("has one row for an angler, whichever form of his name comes with a message", function()
    local D = fresh()
    local d = D.open(opening())
    D.add(d, "Angler One", { caught(D, "Angler-One", 1, 990001, 60) }, CTX)
    D.add(d, "Angler-One", { caught(D, "Angler-One", 2, 990001, 70) }, CTX)
    T.deepEq(D.table(d), { { sender = "Angler-One", fish = 2, species = 1, place = 1 } })
  end)

  T.it("and what is equal in all three shares a place, in the order of the names", function()
    local D = fresh()
    local d = D.open(opening())
    fishFor(D, d, "Angler-Dd", 1, 990002, 0)
    for _, who in ipairs({ "Cc", "Gg", "Aa", "Ff", "Bb", "Hh" }) do fishFor(D, d, "Angler-" .. who, 2, 990001, 0) end
    fishFor(D, d, "Angler-Ee", 3, 990001, 0)
    T.eq(names(D.table(d)), "1 Angler-Ee, 2 Angler-Aa, 2 Angler-Bb, 2 Angler-Cc, 2 Angler-Ff, 2 Angler-Gg, 2 Angler-Hh, "
      .. "8 Angler-Dd")
  end)

  T.it("counts a Bloated fish as its species", function()
    local D = fresh()
    local d = D.open(opening())
    D.add(d, "Angler-One", { caught(D, "Angler-One", 1, 990001, 60), caught(D, "Angler-One", 2, 990011, 70) }, CTX)
    T.deepEq(D.table(d), { { sender = "Angler-One", fish = 2, species = 1, place = 1 } })
  end)

  T.it("has as many finishers as rows", function()
    local D = fresh()
    local d = D.open(opening())
    for i, who in ipairs({ "Angler-One", "Angler-Two", "Angler-Three" }) do
      fishFor(D, d, who, i, 990001, 0)
      T.eq(D.finishers(d), i)
    end
  end)
end)

T.describe("the heaviest fish", function()
  T.it("is named with its angler and always badged as rolled", function()
    local D = fresh()
    local d = D.open(opening())
    fishFor(D, d, "Angler-One", 1, 990001, 0)
    D.add(d, "Angler-Two", { caught(D, "Angler-Two", 1, 990002, 60), caught(D, "Angler-Two", 2, 990001, 70) }, CTX)
    fishFor(D, d, "Angler-Three", 1, 990001, 0)
    T.deepEq(D.heaviest(d), { sender = "Angler-Two", item = 990002, w = 327, badge = "rolled" })
  end)

  T.it("is never one whose weight was edited, by however little", function()
    local D = fresh()
    local d = D.open(opening())
    D.add(d, "Angler-One", { caught(D, "Angler-One", 7, 990001, 60) }, CTX)
    local level = caught(D, "Angler-Two", 17, 990001, 90)
    T.eq(level.w, 14, "both fish weigh the same, and the first of them holds the badge")
    level.w = 15
    D.add(d, "Angler-Two", { level }, CTX)
    T.deepEq(D.heaviest(d), { sender = "Angler-One", item = 990001, w = 14, badge = "rolled" })
  end)

  T.it("is one that counts", function()
    local D = fresh()
    local d = D.open(opening())
    D.add(d, "Angler-One", { caught(D, "Angler-One", 1, 990001, 60), caught(D, "Angler-One", 2, 990001, 60),
      caught(D, "Angler-One", 3, 990001, 60), caught(D, "Angler-One", 4, 990004, 60) }, CTX)
    T.eq(D.heaviest(d).item, 990001)
  end)

  T.it("is the first of equals: by time, then by name, then by number", function()
    -- Every fish of these two species weighs 300.
    local function first(...)
      local D = fresh()
      local d = D.open(opening())
      for _, c in ipairs({ ... }) do T.eq(D.add(d, c[1], { caught(D, c[1], c[2], c[3], c[4]) }, CTX), 1) end
      local h = D.heaviest(d)
      return h.sender .. " " .. h.item
    end
    T.eq(first({ "Angler-Aa", 1, 990005, 90 }, { "Angler-Bb", 1, 990006, 89 }), "Angler-Bb 990006")
    T.eq(first({ "Angler-Aa", 1, 990006, 89 }, { "Angler-Bb", 1, 990005, 90 }), "Angler-Aa 990006")
    T.eq(first({ "Angler-Bb", 1, 990005, 90 }, { "Angler-Aa", 1, 990006, 90 }), "Angler-Aa 990006")
    T.eq(first({ "Angler-Aa", 2, 990005, 90 }, { "Angler-Aa", 1, 990006, 90 }), "Angler-Aa 990006")
  end)
end)

-- Literals from the same Python program: seed("derby-end", host, salt, start, minutes), plus seed(sender, number, item,
-- time, weight) for every catch that counts, all modulo 2^32.
T.describe("the closing hash", function()
  T.it("is the same number on every client", function()
    local D = fresh()
    local d = D.open(opening())
    T.eq(D.hash(d), 2717127395, "nobody yet")
    D.add(d, "Angler-One", { caught(D, "Angler-One", 1, 990002, 60) }, CTX)
    T.eq(D.hash(d), 1344835385)
    D.add(d, "Angler-Two", { caught(D, "Angler-Two", 7, 990001, 95) }, CTX)
    T.eq(D.hash(d), 3294590206)
  end)

  T.it("takes no edited weight, whether or not the honest one came too", function()
    local D = fresh()
    for _, by in ipairs({ 1, -1 }) do
      local d = D.open(opening())
      local edited = caught(D, "Angler-One", 1, 990002, 60)
      edited.w = edited.w + by
      D.add(d, "Angler-One", { edited }, CTX)
      T.eq(D.hash(d), 2717127395, "still nobody")
      D.add(d, "Angler-One", { caught(D, "Angler-One", 1, 990002, 60), edited }, CTX)
      T.eq(D.hash(d), 1344835385, "the honest catch alone")
    end
  end)

  T.it("tells two derbies apart, even when nobody entered", function()
    local D = fresh()
    local seen = {}
    for _, over in ipairs({ {}, { host = "Angler-Two" }, { salt = 78 }, { start = START + 1 }, { minutes = 60 } }) do
      local h = D.hash(D.open(opening(over)))
      T.eq(seen[h], nil)
      seen[h] = true
    end
  end)
end)

-- Lua's < on strings follows the C library's collation, which differs between machines and which no name shows on this
-- one. So the modules are loaded with string.byte mirrored: an order made from bytes turns round with it.
T.describe("the order of names", function()
  T.it("comes from their bytes, not from the machine's collation", function()
    local real = string.byte
    rawset(string, "byte", function(...)
      local b = { real(...) }
      for i = 1, #b do b[i] = 255 - b[i] end
      return unpack(b)
    end)
    local ok, D = pcall(fresh)
    rawset(string, "byte", real)
    T.truthy(ok, D)
    local d = D.open(opening())
    for _, who in ipairs({ "Angler-Aa", "Angler-Bb" }) do
      D.add(d, who, { caught(D, who, 1, 990005, 60), caught(D, who, 2, 990001, 70), caught(D, who, 2, 990002, 70) }, CTX)
    end
    T.eq(D.table(d)[1].sender, "Angler-Bb")
    T.eq(D.refused(d)[1].sender, "Angler-Bb")
    T.eq(D.heaviest(d).sender, "Angler-Bb")
  end)
end)

T.describe("a derby nobody entered", function()
  T.it("closes cleanly", function()
    local D = fresh()
    local d = D.open(opening())
    T.eq(D.status(d, START + 1800), "over")
    T.deepEq(D.table(d), {})
    T.deepEq(D.refused(d), {})
    T.eq(D.heaviest(d), nil)
    T.eq(D.finishers(d), 0)
    T.eq(D.hash(d), D.hash(D.open(opening())))
    local kept, refusals = D.add(d, "Angler-One", {}, CTX)
    T.eq(kept, 0)
    T.deepEq(refusals, {})
    T.deepEq(D.table(d), {})
  end)
end)

T.describe("two clients", function()
  -- A small derby with everything in it: { who, number, item, second, what is wrong with it }.
  local SENT = {
    { "Angler-One", 1, 990001, 30 }, { "Angler-One", 2, 990002, 45 },
    -- a burst of four; the fourth would be the heaviest fish of all, and leaves room for number 7
    { "Angler-One", 3, 990001, 100 }, { "Angler-One", 4, 990001, 100 }, { "Angler-One", 5, 990003, 101 },
    { "Angler-One", 6, 990004, 102, "burst" }, { "Angler-One", 7, 990001, 103 },
    -- two bursts side by side, and one number for two catches
    { "Angler-Two", 1, 990001, 200 }, { "Angler-Two", 2, 990001, 200 }, { "Angler-Two", 3, 990001, 200 },
    { "Angler-Two", 4, 990001, 200, "burst" }, { "Angler-Two", 5, 990001, 202, "burst" },
    { "Angler-Two", 6, 990002, 203 }, { "Angler-Two", 7, 990003, 400, "number" }, { "Angler-Two", 7, 990004, 400, "number" },
    { "Angler-Two", 8, 990011, 500 }, { "Angler-Two", 9, 990005, 600 },
    { "Angler-Three", 1, 990002, 1799 }, { "Angler-Three", 2, 990002, 1800, "window" },
    { "Angler-Three", 3, 990002, 700, "weight" },
  }

  local function message(D, e)
    local c = caught(D, e[1], e[2], e[3], e[4])
    if e[5] == "weight" then c.w = c.w + 1 end
    return c
  end

  local function same(D, d, clean, msg)
    T.deepEq(D.table(d), {
      { sender = "Angler-One", fish = 6, species = 3, place = 1 },
      { sender = "Angler-Two", fish = 6, species = 3, place = 2 }, -- the later last fish
      { sender = "Angler-Three", fish = 1, species = 1, place = 3 },
    }, msg)
    T.eq(D.hash(d), D.hash(clean), msg)
    T.deepEq(D.heaviest(d), D.heaviest(clean), msg)
    T.deepEq(D.refused(d), {
      { sender = "Angler-One", seq = 6, reason = "burst" }, { sender = "Angler-Two", seq = 4, reason = "burst" },
      { sender = "Angler-Two", seq = 5, reason = "burst" }, { sender = "Angler-Two", seq = 7, reason = "number" },
    }, msg)
  end

  T.it("that heard the same catches agree on everything, in any of 200 orders, resends and all", function()
    local D, ns = fresh()
    local clean, sent = D.open(opening()), {}
    for i, e in ipairs(SENT) do
      sent[i] = { who = e[1], c = message(D, e) }
      if not e[5] then T.eq(D.add(clean, e[1], { sent[i].c }, CTX), 1) end
    end
    T.deepEq(D.refused(clean), {})
    for order = 1, 200 do
      local rng, d = ns.Rolls.newStream(order), D.open(opening())
      local list = {}
      for i = 1, #sent do list[i] = sent[i] end
      list[#list + 1] = sent[1 + math.floor(rng() * #sent)] -- one of them comes twice
      for i = #list, 2, -1 do
        local j = 1 + math.floor(rng() * i)
        list[i], list[j] = list[j], list[i]
      end
      local i = 1
      while i <= #list do -- neighbours from one angler share a batch
        local who, batch = list[i].who, {}
        while list[i] and list[i].who == who and #batch < 5 do batch[#batch + 1], i = list[i].c, i + 1 end
        D.add(d, who, batch, CTX)
      end
      same(D, d, clean, "order " .. order)
    end
  end)
end)
