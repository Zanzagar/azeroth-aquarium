-- Sim/Lineage.lua: a family tree that outlives its fish. Implements docs/design/owner-forks.md#decided-keep-rule-2026-12-01.
-- Rules: docs/design/gdd.md:438 and :952, rows K44 and K60, docs/design/feats.md:151. Resident.p1, p2 and gen are Sim/Nursery.lua's.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...
local ns = {}
for _, f in ipairs({ "Core/Util.lua", "Core/Log.lua", "Sim/Rolls.lua", "Sim/Genetics.lua", "Sim/Resident.lua", "Sim/Care.lua",
  "Sim/Aquarium.lua", "Sim/Breeding.lua", "Sim/Nursery.lua", "Sim/Lineage.lua", "Data/Constants.lua", "Data/Genes.lua",
  "Data/Species.lua" }) do
  assert(loadfile("AzerothAquarium/" .. f))("AzerothAquarium", ns)
end
local Lineage = ns.Lineage

-- A fish as Breeding and Nursery hand it on: its id and the save's record. Without parents it is wild.
local function fish(id, p1, p2, gen, fields)
  local r = { item = 6291, at = "brook", grade = 3, w = 120, q = 1, traits = "", stage = 3, careSec = 0, fedUntil = 0, makeUntil = 0,
    acc = 0, flags = 0, origin = { map = 37, ts = 1766000000, n = id, who = 0 }, p1 = p1, p2 = p2, gen = gen }
  for field, value in pairs(fields or {}) do r[field] = value end
  return { id = id, r = r }
end

T.describe("A released fish's stub", function()
  T.it("says who it was, what it was worth, who its parents were and how deep its line ran", function()
    local row = Lineage.stub(fish(812, 640, 655, 4, { grade = 5, q = 2 }))
    T.eq(row, "812;6291;5;2;640;655;4")
    T.deepEq(Lineage.read(row), { id = 812, item = 6291, grade = 5, q = 2, p1 = 640, p2 = 655, gen = 4 })
  end)

  T.it("is that of a first generation without parents for a wild fish", function()
    local row = Lineage.stub(fish(7))
    T.eq(row, "7;6291;3;1;0;0;1", "no value is empty: ns.Game takes a row apart where values are, not where they are missing")
    T.deepEq(Lineage.read(row), { id = 7, item = 6291, grade = 3, q = 1, gen = 1 })
  end)

  T.it("holds the largest ids a player can reach within 40 bytes, and the largest that a save can hold without a loss", function()
    -- 9,999,999 fish are a hundred an hour for eleven years without a pause, and a generation takes hours. An item's ID has six digits.
    local longest = Lineage.stub(fish(9999999, 9999998, 9999997, 99999, { item = 991234, grade = 7, q = 5 }))
    T.eq(#longest, 40)
    T.deepEq(Lineage.read(longest), { id = 9999999, item = 991234, grade = 7, q = 5, p1 = 9999998, p2 = 9999997, gen = 99999 })
    local most = 2 ^ 53 - 2 -- ns.Aquarium leaves room for one more above it
    T.deepEq(Lineage.read(Lineage.stub(fish(most, most - 1, most - 2, 2000))),
      { id = most, item = 6291, grade = 3, q = 1, p1 = most - 1, p2 = most - 2, gen = 2000 })
  end)

  T.it("takes about 30 bytes, as an average of 1,000 bred and wild fish", function()
    local rng, bytes = ns.Rolls.newStream(ns.Rolls.seedFrom("stubs")), 0
    for id = 4001, 5000 do
      local p1, p2, gen
      if rng() < 0.8 then p1, p2, gen = math.floor(rng() * 4000) + 1, math.floor(rng() * 4000) + 1, math.floor(rng() * 12) + 2 end
      bytes = bytes + #Lineage.stub(fish(id, p1, p2, gen))
    end
    T.truthy(bytes / 1000 <= 30, "bytes on average: " .. bytes / 1000)
  end)

  T.it("of Living Barrel reads as a stranger: a fish without an id and without parents", function()
    -- What ns.Aquarium.expire writes: item;grade;w;q;n;releasedAt.
    T.deepEq(Lineage.read("6317;4;250;2;19;1766000000"), { item = 6317, grade = 4, q = 2, gen = 1 })
  end)

  T.it("is nothing when its row is damaged, and never an error", function()
    for _, row in ipairs({ "", "7", "812;6291;5;2;640;655", "812;6291;5;2;640;655;4;1", "812;6291;5;2;640;;4", "812;6291;5;2;640;x;4",
      "812;6291;5;2;-640;655;4", "812;6291;5;2;640.5;655;4", "0;6291;5;2;640;655;4", "812;0;5;2;640;655;4", "812;6291;0;2;640;655;4",
      "812;6291;8;2;640;655;4", "812;6291;5;0;640;655;4", "812;6291;5;6;640;655;4", "812;6291;5;2;640;655;0",
      "9007199254740992;6291;5;2;640;655;4", "812;6291;5;2;9007199254740992;655;4", "812;6291;5;2;640;9007199254740992;4", "6317;8;250;2;19;1766000000", "0;4;250;2;19;1766000000",
      "6317;4;250;6;19;1766000000" }) do
      T.eq(Lineage.read(row), nil, row)
    end
    for _, row in ipairs({ 7, {}, true }) do T.eq(Lineage.read(row), nil) end
    T.eq(Lineage.read(nil), nil)
  end)
end)

T.describe("The log of stubs", function()
  T.it("holds 2,000, and the 2,001st drops the oldest", function()
    local logs = ns.Log.new()
    for id = 1, 2000 do Lineage.add(logs, fish(id)) end
    T.eq(#logs.pedigree, 2000)
    T.eq(logs.pedigree[1], "1;6291;3;1;0;0;1")
    T.deepEq(logs.dropped, {})
    Lineage.add(logs, fish(2001, 5, 6, 2))
    T.eq(#logs.pedigree, 2000)
    T.eq(logs.pedigree[1], "2;6291;3;1;0;0;1")
    T.eq(logs.pedigree[2000], "2001;6291;3;1;5;6;2", "the row that stub() gives")
    T.deepEq(logs.dropped, { pedigree = 1 })
  end)
end)

-- The index of these fish: `here` still swim, `gone` left a stub, `leaving` were released within the last day.
local function indexOf(here, gone, leaving)
  local logs, residents, released = ns.Log.new(), {}, {}
  for _, each in ipairs(gone or {}) do Lineage.add(logs, each) end
  for _, each in ipairs(here) do residents[each.id] = each.r end
  for i, each in ipairs(leaving or {}) do released[i] = { id = each.id, r = each.r, at = 1766000000 } end
  return Lineage.index(logs, residents, released)
end

-- Five generations. Of the four grandparents of fish 41, 21 swims, 22 was released, nobody knows 23 any more and 24 is wild.
--   1 x 2 = 11, 11 x 12 = 21, 21 x 22 = 31, 23 x 24 = 32, 31 x 32 = 41
local function family()
  return indexOf({ fish(1), fish(12), fish(21, 11, 12, 3), fish(24), fish(31, 21, 22, 4), fish(32, 23, 24, 2), fish(41, 31, 32, 5) },
    { fish(2, nil, nil, nil, { item = 6317, grade = 6, q = 3 }), fish(22), fish(11, 1, 2, 2) })
end

T.describe("The parents of a fish", function()
  T.it("are two, each marked as here, released or unknown", function()
    local index = family()
    local function parents(id)
      local a, b = Lineage.parents(index, id)
      return { a, b }
    end
    T.deepEq(parents(31), {
      { id = 21, state = "here", item = 6291, grade = 3, q = 1, p1 = 11, p2 = 12, gen = 3 },
      { id = 22, state = "released", item = 6291, grade = 3, q = 1, gen = 1 } })
    T.deepEq(parents(32), { { id = 23, state = "unknown" }, { id = 24, state = "here", item = 6291, grade = 3, q = 1, gen = 1 } })
    T.deepEq(parents(11)[2], { id = 2, state = "released", item = 6317, grade = 6, q = 3, gen = 1 }, "a released fish has parents too")
  end)

  T.it("are nobody's for a wild fish and for one that nobody knows", function()
    local index = family()
    for _, id in ipairs({ 1, 22, 23, 999 }) do T.eq(select("#", Lineage.parents(index, id)), 1, id) end
    for _, id in ipairs({ 1, 22, 23, 999 }) do T.eq(Lineage.parents(index, id), nil, id) end
  end)

  T.it("are released from the first hour on, while the player can still bring them back", function()
    local index = indexOf({ fish(9, 5, 6, 2) }, {}, { fish(5), fish(6) })
    local a, b = Lineage.parents(index, 9)
    T.eq(a.state .. " " .. b.state, "released released")
  end)

  T.it("are told from the fish as it is now, not from its stub, when a save gives one id twice", function()
    local index = indexOf({ fish(5, nil, nil, nil, { grade = 4 }), fish(9, 5, 6, 2) }, { fish(5, nil, nil, nil, { grade = 2 }) }, { fish(6) })
    local a = Lineage.parents(index, 9)
    T.eq(a.state .. " " .. a.grade, "here 4")
  end)
end)

T.describe("How deep a line runs", function()
  T.it("is 1 for a wild fish, and 3 and 5 for its descendants of those generations", function()
    local index = family()
    local depths = {}
    for i, id in ipairs({ 24, 1, 11, 21, 41 }) do depths[i] = Lineage.depth(index, id) end
    T.eq(table.concat(depths, " "), "1 1 2 3 5")
  end)

  T.it("is 1 for a fish that nobody knows, as if it were wild", function()
    T.eq(Lineage.depth(family(), 23), 1)
  end)

  T.it("stays what it was at the fish's birth when the stubs of its ancestors are gone", function()
    T.eq(Lineage.depth(indexOf({ fish(41, 31, 32, 5) }), 41), 5)
  end)

  T.it("is one more than the older parent's when the save lost it: from its stub, or as a wild one's when it left none", function()
    local index = indexOf({ fish(6, 2, 3), fish(7, 3, 2), fish(8, 3, 4), fish(9, 6, 8), fish(10, 5, nil) },
      { fish(2, 90, 91, 4), fish(3) })
    local depths = {}
    for i, id in ipairs({ 6, 7, 8, 9, 10 }) do depths[i] = Lineage.depth(index, id) end
    T.eq(table.concat(depths, " "), "5 5 2 6 2")
  end)
end)

-- A tree as text: "41 here (31 here, 32 here)" for a fish and its parents.
local function drawn(tree)
  local text = (tree.id or "?") .. " " .. tree.state
  if not tree.parents then return text end
  return text .. " (" .. drawn(tree.parents[1]) .. ", " .. drawn(tree.parents[2]) .. ")"
end

T.describe("The tree of a fish", function()
  T.it("goes back five generations, past a released grandparent, a missing one and a wild one", function()
    local tree = Lineage.tree(family(), 41, 5)
    T.eq(drawn(tree), "41 here (31 here (21 here (11 released (1 here, 2 released), 12 here), 22 released), "
      .. "32 here (23 unknown, 24 here))")
    T.eq(tree.gen, 5)
    T.eq(tree.parents[1].parents[1].parents[1].parents[2].item, 6317, "each says what fish it was")
  end)

  T.it("shows as many generations as were asked for, the fish itself being the first", function()
    local index = family()
    T.eq(drawn(Lineage.tree(index, 41, 1)), "41 here")
    T.eq(drawn(Lineage.tree(index, 41, 2)), "41 here (31 here, 32 here)")
    T.eq(drawn(Lineage.tree(index, 41, 3)), "41 here (31 here (21 here, 22 released), 32 here (23 unknown, 24 here))")
  end)

  T.it("shows an ancestor of both sides on each, with its own parents", function()
    -- 4 x 5 = 9, and its young of two others, 20 and 21, have 30.
    local index = indexOf({ fish(9, 4, 5, 2), fish(20, 9, 6, 3), fish(21, 7, 9, 3), fish(30, 20, 21, 4) }, { fish(4), fish(5) })
    T.eq(drawn(Lineage.tree(index, 30, 4)),
      "30 here (20 here (9 here (4 released, 5 released), 6 unknown), 21 here (7 unknown, 9 here (4 released, 5 released)))")
  end)

  T.it("is the fish alone for a wild one and for one that nobody knows", function()
    T.eq(drawn(Lineage.tree(family(), 24, 5)), "24 here")
    T.deepEq(Lineage.tree(family(), 999, 5), { id = 999, state = "unknown" })
  end)

  T.it("shows ten generations at most, however inbred the line and however many were asked for", function()
    local line = {}
    for gen = 1, 40 do
      line[#line + 1] = fish(2 * gen - 1, gen > 1 and 2 * gen - 3 or nil, gen > 1 and 2 * gen - 2 or nil, gen)
      line[#line + 1] = fish(2 * gen, gen > 1 and 2 * gen - 3 or nil, gen > 1 and 2 * gen - 2 or nil, gen)
    end
    local tree, generations = Lineage.tree(indexOf(line), 80, 40), 0
    while tree do tree, generations = tree.parents and tree.parents[1], generations + 1 end
    T.eq(generations, 10)
  end)
end)

local function idsOf(entries)
  local ids = {}
  for i, each in ipairs(entries) do ids[i] = each.id end
  return table.concat(ids, " ")
end

T.describe("Two fish with one shared parent and one of their own", function()
  -- 5 x 6 = 104, 5 x 7 = 99, and 7 is gone without a stub.
  local index = indexOf({ fish(5), fish(6), fish(104, 5, 6, 2) }, { fish(99, 7, 5, 2) })

  T.it("are both children of the one, whether it is their first parent or their second, and each is one of its other's", function()
    T.eq(idsOf(Lineage.children(index, 5)), "99 104")
    T.eq(idsOf(Lineage.children(index, 6)), "104")
    T.eq(idsOf(Lineage.children(index, 7)), "99", "a parent that nobody knows any more still has its children")
    T.deepEq(Lineage.children(index, 5)[1], { id = 99, state = "released", item = 6291, grade = 3, q = 1, p1 = 7, p2 = 5, gen = 2 })
  end)

  T.it("have one founder in common and one of their own", function()
    T.eq(idsOf(Lineage.founders(index, 104)), "5 6")
    T.eq(idsOf(Lineage.founders(index, 99)), "5 7")
    T.eq(Lineage.founders(index, 99)[2].state, "unknown")
  end)
end)

T.describe("The children of a fish", function()
  T.it("are none for one that never bred", function() T.deepEq(Lineage.children(family(), 41), {}) end)

  T.it("come in the order of their ids", function()
    local young, want = {}, {}
    for i = 1, 40 do
      young[i], want[i] = fish(1000 - 7 * i, 3, 4, 2), 1000 - 7 * (41 - i)
    end
    T.eq(idsOf(Lineage.children(indexOf(young), 4)), table.concat(want, " "))
  end)
end)

T.describe("The founders of a line", function()
  T.it("are the wild fish it goes back to, and those whose own parents nobody knows any more", function()
    T.eq(idsOf(Lineage.founders(family(), 41)), "1 2 12 22 23 24")
  end)

  T.it("are the fish itself for a wild one and for one that nobody knows", function()
    T.eq(idsOf(Lineage.founders(family(), 24)), "24")
    T.deepEq(Lineage.founders(family(), 999), { { id = 999, state = "unknown" } })
  end)
end)

T.describe("A damaged save", function()
  T.it("where a fish is among its own ancestors has a tree that ends at its second place", function()
    local index = indexOf({ fish(5, 8, 6, 3), fish(8, 5, 6, 2), fish(6), fish(9, 9, 9, 2) })
    T.eq(drawn(Lineage.tree(index, 5, 9)), "5 here (8 here (5 here, 6 here), 6 here)")
    T.eq(drawn(Lineage.tree(index, 9, 9)), "9 here (9 here, 9 here)")
    T.eq(idsOf(Lineage.founders(index, 5)), "6")
    T.eq(idsOf(Lineage.founders(index, 9)), "", "a closed ring has no founder")
    T.eq(idsOf(Lineage.children(index, 9)), "9", "once, though it is both parents")
  end)

  T.it("without generations gives the fish of a ring the same ones at every login", function()
    local up, down = {}, {}
    for pair = 1, 40 do
      local a, b = 7000 - 13 * pair, 9000 + 17 * pair
      up[2 * pair - 1], up[2 * pair] = fish(a, b, b), fish(b, a, a)
      down[81 - 2 * pair], down[82 - 2 * pair] = fish(b, a, a), fish(a, b, b)
    end
    for _, fishes in ipairs({ up, down }) do
      local index = indexOf(fishes)
      for pair = 1, 40 do
        T.eq(Lineage.depth(index, 7000 - 13 * pair), 3)
        T.eq(Lineage.depth(index, 9000 + 17 * pair), 2)
      end
    end
  end)

  T.it("loses only the rows that nobody can read, and the index counts them", function()
    local logs = ns.Log.new()
    Lineage.add(logs, fish(2))
    logs.pedigree[2], logs.pedigree[3], logs.pedigree[4] = "x", "6317;4;250;2;19;1766000000", "3;6291;3;1;0;0;0"
    Lineage.add(logs, fish(4, 2, 3, 2))
    local index = Lineage.index(logs, {})
    T.eq(index.damaged, 2, "a row of Living Barrel is none of them")
    T.eq(drawn(Lineage.tree(index, 4, 2)), "4 released (2 released, 3 unknown)")
    T.eq(Lineage.index(ns.Log.new(), {}).damaged, 0)
    T.eq(#logs.pedigree, 5, "the log stays as it was")
  end)

  T.it("with a bad parent or generation has a fish of one known parent, or of none", function()
    for _, bad in ipairs({ "x", -3, 0, 2.5, 2 ^ 53, {}, true }) do
      local index = indexOf({ fish(6, 4, bad, bad), fish(7, bad, 4, 3), fish(8, bad, bad, bad), fish(4) })
      T.eq(drawn(Lineage.tree(index, 6, 3)), "6 here (4 here, ? unknown)")
      T.eq(drawn(Lineage.tree(index, 7, 3)), "7 here (? unknown, 4 here)")
      T.eq(drawn(Lineage.tree(index, 8, 3)), "8 here")
      local a, b = Lineage.parents(index, 7)
      T.eq(a.state .. " " .. b.state, "unknown here")
      -- A window can ask on about each of them, the one without an id included.
      T.eq(drawn(Lineage.tree(index, a.id, 3)) .. " " .. Lineage.depth(index, a.id), "? unknown 1")
      T.eq(Lineage.parents(index, a.id), nil)
      T.deepEq(Lineage.children(index, a.id), {})
      T.deepEq(Lineage.founders(index, a.id), { { state = "unknown" } })
      T.eq(Lineage.depth(index, 6) .. " " .. Lineage.depth(index, 8), "2 1")
      T.eq(Lineage.stub(fish(6, 4, bad, bad)), "6;6291;3;1;4;0;2")
      T.eq(Lineage.stub(fish(8, bad, bad, bad)), "8;6291;3;1;0;0;1")
    end
  end)
end)

T.describe("The repair", function()
  T.it("changes nothing in a sound save", function()
    local residents, released = { [4] = fish(4).r, [9] = fish(9, 4, 2, 3).r }, { fish(5, 1, 2, 2) }
    local before = ns.Util.deepCopy({ residents, released })
    T.deepEq(Lineage.repair(ns.Log.new(), residents, released), {})
    T.deepEq({ residents, released }, before)
  end)

  T.it("drops a bad parent, and gives a bred fish the generation that its parents have", function()
    local logs = ns.Log.new()
    Lineage.add(logs, fish(3, 1, 2, 4))
    local residents = { [9] = fish(9, 3, "x", 2.5).r, [10] = fish(10, 9, 3).r, [4] = fish(4, -1, {}, "x").r }
    local released = { fish(6, 10, 4, 0) }
    T.deepEq(Lineage.repair(logs, residents, released), {
      "aquarium.residents.4.p1 was damaged: dropped",
      "aquarium.residents.4.p2 was damaged: dropped",
      "aquarium.residents.4.gen was damaged: dropped",
      "aquarium.residents.9.p2 was damaged: dropped",
      "aquarium.residents.9.gen was damaged: now 5",
      "aquarium.residents.10.gen was damaged: now 6",
      "aquarium.released.6.gen was damaged: now 7",
    })
    T.deepEq({ residents[4], residents[9], residents[10], released[1] },
      { fish(4).r, fish(9, 3, nil, 5).r, fish(10, 9, 3, 6).r, fish(6, 10, 4, 7) })
    T.eq(#logs.pedigree, 1)
    T.deepEq(Lineage.repair(logs, residents, released), {}, "once is enough")
  end)
end)

T.describe("The last generation that a save can hold", function()
  T.it("is that of its children too, so that their stubs can be read", function()
    local last, logs = 2 ^ 53 - 1, ns.Log.new()
    local residents = { [4] = fish(4, 2, 3, last).r, [9] = fish(9, 4, 5).r }
    Lineage.repair(logs, residents, {})
    T.eq(residents[9].gen, last)
    T.eq(Lineage.read(Lineage.stub({ id = 9, r = residents[9] })).gen, last)
  end)
end)

T.describe("A parent that is let go", function()
  T.it("looks the same to its young before and after its last day, and they keep its id", function()
    local aq, logs = ns.Aquarium.new(), ns.Log.new()
    aq.nursery = ns.Nursery.newState()
    local id = ns.Aquarium.add(aq, fish(0).r, "brook")
    aq.nursery.clutch[1] = { a = id, b = 77, gen = 2, item = 6291, left = 0, roe = { { traits = "" } } }
    local young = ns.Nursery.hatch(aq, 1, { 1 }, { hasCask = true, talents = {}, played = 100000 })[1].id
    local function tree() return Lineage.tree(Lineage.index(logs, aq.residents, aq.released), young, 2) end
    T.eq(drawn(tree()), "2 here (1 here, 77 unknown)")

    T.eq(ns.Aquarium.release(aq, id, 1766000000), true)
    local waiting = tree()
    T.eq(drawn(waiting), "2 here (1 released, 77 unknown)")
    -- ns.Aquarium.expire is to do this at the end of the day: the row goes and its stub comes.
    Lineage.add(logs, table.remove(aq.released, 1))
    T.deepEq(tree(), waiting)
    T.eq(aq.residents[young].p1, id)
  end)
end)
