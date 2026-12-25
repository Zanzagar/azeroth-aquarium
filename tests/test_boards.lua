-- Sim/Boards.lua: the weekly boards, a podium of real facts and a records board of rolled weights (gdd.md section 6.10).
-- Implements docs/design/owner-forks.md#decided-round2-confirmed-2026-12-07 (fork 9 D). Evidence tier: stub-verified.
-- Every name here is invented, and so is every item 99xxxx; the other items are Data/Catalog's.
local T = ...

-- Boards comes first, so that it can take nothing from the others while it loads: the TOC may list Sim in any order.
local function fresh()
  local ns = {}
  for _, f in ipairs({ "Sim/Boards.lua", "Core/Util.lua", "Core/Wire.lua", "Sim/SocialModel.lua", "Data/Constants.lua",
    "Data/Catalog.lua" }) do
    assert(loadfile("AzerothAquarium/" .. f))("AzerothAquarium", ns)
  end
  return ns.Boards, ns
end

local WEEK = 2973 -- any server week
local MUD_SNAPPER_15, ANGELFISH = 6295, 19805 -- two trophies: "15 Pound Mud Snapper", and one that names no weight
local COIN = 286263 -- a hero coin

local function fish(item, w, grade) return { item = item, kind = "fish", w = w, grade = grade or 3 } end

-- A week with these catches in it.
local function weekOf(B, catches)
  local state = B.newState(WEEK)
  for _, c in ipairs(catches) do B.add(state, c, WEEK) end
  return state
end

T.describe("our own week", function()
  T.it("starts as exactly the saved shape", function()
    T.deepEq(fresh().newState(WEEK), { week = WEEK, species = {}, fish = 0, trophies = 0, coins = 0, top = {} })
  end)

  T.it("counts every fish, and each species once", function()
    local B = fresh()
    local state = B.newState(WEEK)
    for i = 1, 10 do B.add(state, fish(990001 + i % 3, 100 + i), WEEK) end
    local row = B.row(state)
    T.eq(row.week, WEEK)
    T.eq(row.fish, 10)
    T.eq(row.species, 3)
    T.eq(row.trophies, 0)
    T.eq(row.coins, 0)
  end)

  T.it("a trophy item and a coin go to their own columns and never to fish or species", function()
    local B = fresh()
    local row = B.row(weekOf(B, { { item = MUD_SNAPPER_15, kind = "trophy" }, { item = COIN, kind = "coin" },
      { item = COIN, kind = "coin" } }))
    T.eq(row.trophies, 1)
    T.eq(row.coins, 2)
    T.eq(row.fish, 0)
    T.eq(row.species, 0)
  end)

  T.it("no other kind of catch counts for anything", function()
    local B, ns = fresh()
    assert(loadfile("AzerothAquarium/Sim/Classify.lua"))("AzerothAquarium", ns)
    local columns = { fish = "fish", trophy = "trophies", coin = "coins" }
    for _, kind in ipairs(ns.Classify.KINDS) do
      local row = B.row(weekOf(B, { { item = 990001, kind = kind, w = 100, grade = 3 } }))
      T.eq(row.fish + row.trophies + row.coins, columns[kind] and 1 or 0, kind)
      T.eq(#row.top, (kind == "fish" or kind == "trophy") and 1 or 0, kind .. " among the best")
      if columns[kind] then T.eq(row[columns[kind]], 1, kind) end
    end
  end)

  T.it("a Lunker is a fish: our own plaque for it is no trophy item", function()
    local B = fresh()
    local row = B.row(weekOf(B, { fish(990001, 4800, 7) }))
    T.eq(row.trophies, 0)
    T.eq(row.fish, 1)
    T.deepEq(row.top, { { item = 990001, w = 4800, grade = 7, flag = "rolled" } })
  end)

  T.it("keeps the five heaviest, heaviest first; the sixth drops out", function()
    local B = fresh()
    local top = B.row(weekOf(B, { fish(990001, 300), fish(990002, 700), fish(990003, 100), fish(990004, 500),
      fish(990005, 200), fish(990006, 600) })).top
    T.deepEq(top, {
      { item = 990002, w = 700, grade = 3, flag = "rolled" }, { item = 990006, w = 600, grade = 3, flag = "rolled" },
      { item = 990004, w = 500, grade = 3, flag = "rolled" }, { item = 990001, w = 300, grade = 3, flag = "rolled" },
      { item = 990005, w = 200, grade = 3, flag = "rolled" },
    })
  end)

  T.it("a lighter fish never replaces a heavier one, and of equal weights the earlier stays ahead", function()
    local B = fresh()
    local state = weekOf(B, { fish(990001, 500), fish(990002, 400), fish(990003, 400), fish(990004, 300),
      fish(990005, 200) })
    local function items()
      local out = {}
      for i, e in ipairs(B.row(state).top) do out[i] = e.item end
      return table.concat(out, " ")
    end
    T.eq(items(), "990001 990002 990003 990004 990005")
    B.add(state, fish(990006, 199), WEEK)
    B.add(state, fish(990007, 200), WEEK)
    T.eq(items(), "990001 990002 990003 990004 990005", "one lighter than the fifth, and one as heavy")
    B.add(state, fish(990008, 400), WEEK)
    T.eq(items(), "990001 990002 990003 990008 990004")
    T.eq(B.row(state).fish, 8, "each still counts as a fish")
  end)

  T.it("a trophy item is flagged real, with the weight its name states and no grade", function()
    local B = fresh()
    local row = B.row(weekOf(B, { { item = ANGELFISH, kind = "trophy" }, fish(990001, 1499), { item = MUD_SNAPPER_15,
      kind = "trophy", w = 9999, grade = 6 }, fish(990002, 1501) })) -- the weight and the grade given are not the item's
    T.deepEq(row.top, {
      { item = 990002, w = 1501, grade = 3, flag = "rolled" }, { item = MUD_SNAPPER_15, w = 1500, grade = 0, flag = "real" },
      { item = 990001, w = 1499, grade = 3, flag = "rolled" }, { item = ANGELFISH, w = 0, grade = 0, flag = "real" },
    })
  end)

  -- It may live in the tank too (gdd.md:274), and then it has a roll like any fish there.
  T.it("a tournament fish with a roll stands by it, flagged rolled, and still counts as a trophy item", function()
    local B = fresh()
    local row = B.row(weekOf(B, { fish(990001, 600), { item = ANGELFISH, kind = "trophy", w = 700, grade = 4 } }))
    T.eq(row.trophies, 1)
    T.eq(row.fish, 1)
    T.deepEq(row.top, { { item = ANGELFISH, w = 700, grade = 4, flag = "rolled" },
      { item = 990001, w = 600, grade = 3, flag = "rolled" } })
  end)

  T.it("a tournament fish without a whole roll has no known weight", function()
    local B = fresh()
    for _, c in ipairs({ { w = 700 }, { grade = 4 }, { w = 700, grade = 0 } }) do
      c.item, c.kind = ANGELFISH, "trophy"
      T.deepEq(B.row(weekOf(B, { c })).top, { { item = ANGELFISH, w = 0, grade = 0, flag = "real" } })
    end
  end)

  T.it("a trophy item that our catalogue does not name has no known weight", function()
    local B = fresh()
    for _, item in ipairs({ 990001, 19808 }) do -- not in the catalogue at all; in it, without a name
      T.deepEq(B.row(weekOf(B, { { item = item, kind = "trophy", w = 500 } })).top,
        { { item = item, w = 0, grade = 0, flag = "real" } })
    end
  end)

  T.it("a fish whose roll is missing or is none counts, and is not among the best", function()
    local B = fresh()
    for _, c in ipairs({ { item = 990001, kind = "fish" }, { item = 990001, kind = "fish", w = 100 },
      { item = 990001, kind = "fish", grade = 3 }, fish(990001, 0), fish(990001, 100, 0), fish(990001, 100, 8) }) do
      local row = B.row(weekOf(B, { c }))
      T.eq(row.fish, 1)
      T.eq(row.species, 1)
      T.deepEq(row.top, {})
    end
  end)

  T.it("asked for a week we have caught nothing in, the row is that week's empty one", function()
    local B = fresh()
    local state = weekOf(B, { fish(990001, 500) })
    T.eq(B.row(state, WEEK).fish, 1)
    for _, week in ipairs({ WEEK + 1, WEEK - 1 }) do
      T.deepEq(B.row(state, week), { week = week, species = 0, fish = 0, trophies = 0, coins = 0, top = {} })
    end
    T.eq(B.row(state).fish, 1, "asking clears nothing")
  end)

  T.it("the row is a copy", function()
    local B = fresh()
    local state = weekOf(B, { fish(990001, 500) })
    B.row(state).top[1].w = 9
    B.row(state).top[2] = {}
    T.deepEq(B.row(state).top, { { item = 990001, w = 500, grade = 3, flag = "rolled" } })
  end)
end)

T.describe("the change of week", function()
  T.it("clears our row at the first catch of the new week, and that catch counts", function()
    local B = fresh()
    local state = weekOf(B, { fish(990001, 500), { item = COIN, kind = "coin" }, { item = ANGELFISH, kind = "trophy" } })
    B.add(state, fish(990002, 300), WEEK + 1)
    T.deepEq(state, { week = WEEK + 1, species = { [990002] = true }, fish = 1, trophies = 0, coins = 0,
      top = { { item = 990002, w = 300, grade = 3, flag = "rolled" } } })
  end)

  T.it("clears it at any catch, and however many weeks have passed", function()
    local B = fresh()
    local state = weekOf(B, { fish(990001, 500) })
    B.add(state, { item = 990003, kind = "junk" }, WEEK + 4)
    T.deepEq(state, B.newState(WEEK + 4))
  end)

  T.it("a catch stamped with last week is ignored", function()
    local B = fresh()
    local state = weekOf(B, { fish(990001, 500) })
    local before = B.row(state)
    B.add(state, fish(990002, 900), WEEK - 1)
    T.deepEq(B.row(state), before)
  end)
end)

-- A guildmate's row, as a list of rows holds it.
local function rowOf(who, over)
  local r = { who = who, week = WEEK, species = 1, fish = 1, trophies = 0, coins = 0, top = {} }
  for k, v in pairs(over or {}) do r[k] = v end
  return r
end

-- A board as text: "who value #place", in order.
local function read(podium)
  local out = {}
  for i, e in ipairs(podium) do out[i] = e.who .. " " .. e.value .. " #" .. e.place end
  return table.concat(out, ", ")
end

T.describe("the podium", function()
  T.it("ranks each of the four real-item facts on its own", function()
    local B = fresh()
    local rows = { rowOf("Angler-One", { species = 9, fish = 40, trophies = 1, coins = 2 }),
      rowOf("Angler-Two", { species = 7, fish = 90, trophies = 2, coins = 3 }),
      rowOf("Angler-Three", { species = 8, fish = 60, trophies = 3, coins = 1 }) }
    T.eq(read(B.podium(rows, "species", WEEK)), "Angler-One 9 #1, Angler-Three 8 #2, Angler-Two 7 #3")
    T.eq(read(B.podium(rows, "fish", WEEK)), "Angler-Two 90 #1, Angler-Three 60 #2, Angler-One 40 #3")
    T.eq(read(B.podium(rows, "trophies", WEEK)), "Angler-Three 3 #1, Angler-Two 2 #2, Angler-One 1 #3")
    T.eq(read(B.podium(rows, "coins", WEEK)), "Angler-Two 3 #1, Angler-One 2 #2, Angler-Three 1 #3")
  end)

  T.it("equal values share a place and the next one is skipped", function()
    local B = fresh()
    local function places(...)
      local rows = {}
      for i, n in ipairs({ ... }) do rows[i] = rowOf("Angler-N" .. i, { fish = n }) end
      return read(B.podium(rows, "fish", WEEK))
    end
    T.eq(places(30, 50, 50), "Angler-N2 50 #1, Angler-N3 50 #1, Angler-N1 30 #3")
    T.eq(places(50, 30, 20, 30, 30, 10), "Angler-N1 50 #1, Angler-N2 30 #2, Angler-N4 30 #2, Angler-N5 30 #2, "
      .. "Angler-N3 20 #5, Angler-N6 10 #6")
  end)

  T.it("equal rows stand in one order on every machine, whatever order they came in", function()
    local B = fresh()
    local names = { "Angler-b", "Angler-C", "Angler-a", "Angler-B" }
    for turn = 1, 4 do
      table.insert(names, 1, table.remove(names))
      local rows = {}
      for i, who in ipairs(names) do rows[i] = rowOf(who, { fish = 5 }) end
      T.eq(read(B.podium(rows, "fish", WEEK)), "Angler-B 5 #1, Angler-C 5 #1, Angler-a 5 #1, Angler-b 5 #1", "turn " .. turn)
    end
  end)

  T.it("leaves out a row from another week, before or after", function()
    local B = fresh()
    local rows = { rowOf("Angler-One", { week = WEEK - 1, fish = 90 }), rowOf("Angler-Two", { fish = 40 }),
      rowOf("Angler-Three", { week = WEEK + 1, fish = 80 }) }
    T.eq(read(B.podium(rows, "fish", WEEK)), "Angler-Two 40 #1")
  end)

  T.it("gives no place for none", function()
    local B = fresh()
    local rows = { rowOf("Angler-One"), rowOf("Angler-Two", { coins = 1 }) }
    T.eq(read(B.podium(rows, "coins", WEEK)), "Angler-Two 1 #1")
  end)

  T.it("has no column for a rolled weight, Feat points or anything else that is no real-item fact", function()
    local B = fresh()
    local rows = { rowOf("Angler-One", { w = 900, feats = 700, top = { { item = 990001, w = 900, grade = 3, flag = "rolled" } } }) }
    for _, column in ipairs({ "w", "grade", "top", "feats", "week", "who" }) do
      local board, why = B.podium(rows, column, WEEK)
      T.eq(board, nil, column)
      T.eq(why, "column")
    end
    T.eq(select(2, B.podium(rows, nil, WEEK)), "column")
  end)

  T.it("says that it rests on honour, and an empty guild has an empty one", function()
    local B = fresh()
    T.deepEq(B.podium({}, "fish", WEEK), { honour = true })
    T.deepEq(B.podium({ rowOf("Angler-One") }, "fish", WEEK),
      { { who = "Angler-One", value = 1, place = 1 }, honour = true })
  end)

  T.it("changes nothing in the rows", function()
    local B = fresh()
    local rows = { rowOf("Angler-One", { fish = 3 }), rowOf("Angler-Two", { fish = 5 }) }
    B.podium(rows, "fish", WEEK)
    T.deepEq(rows, { rowOf("Angler-One", { fish = 3 }), rowOf("Angler-Two", { fish = 5 }) })
  end)
end)

-- One of a week's best catches, as a row holds it.
local function best(item, w, flag) return { item = item, w = w, grade = flag == "real" and 0 or 3, flag = flag or "rolled" } end

T.describe("the records board", function()
  T.it("lists every angler's rolled weights, heaviest first, each flagged rolled", function()
    local B = fresh()
    local rows = { rowOf("Angler-One", { top = { best(990001, 700), best(990002, 300) } }),
      rowOf("Angler-Two", { top = { best(990003, 500) } }) }
    T.deepEq(B.records(rows, WEEK, 10), {
      { who = "Angler-One", item = 990001, w = 700, flag = "rolled" },
      { who = "Angler-Two", item = 990003, w = 500, flag = "rolled" },
      { who = "Angler-One", item = 990002, w = 300, flag = "rolled" }, honour = true })
  end)

  T.it("leaves out a trophy item's real weight", function()
    local B = fresh()
    local rows = { rowOf("Angler-One", { top = { best(MUD_SNAPPER_15, 1500, "real"), best(990001, 700) } }) }
    T.deepEq(B.records(rows, WEEK, 10), { { who = "Angler-One", item = 990001, w = 700, flag = "rolled" }, honour = true })
  end)

  T.it("leaves out a row from another week, before or after", function()
    local B = fresh()
    local rows = { rowOf("Angler-One", { week = WEEK - 1, top = { best(990001, 700) } }),
      rowOf("Angler-Two", { week = WEEK + 1, top = { best(990001, 600) } }) }
    T.deepEq(B.records(rows, WEEK, 10), { honour = true })
  end)

  T.it("stops at the limit, and without one lists them all", function()
    local B = fresh()
    local rows = { rowOf("Angler-One", { top = { best(990001, 700), best(990002, 300) } }),
      rowOf("Angler-Two", { top = { best(990003, 500) } }) }
    local two = B.records(rows, WEEK, 2)
    T.eq(#two, 2)
    T.eq(two[1].w, 700)
    T.eq(two[2].w, 500)
    T.eq(#B.records(rows, WEEK, 3), 3)
    T.eq(#B.records(rows, WEEK, 0), 0)
    T.eq(#B.records(rows, WEEK), 3)
  end)

  T.it("equal weights stand by name, and one angler's in the order of his row", function()
    local B = fresh()
    local two = rowOf("Angler-b", { top = { best(990001, 500), best(990002, 500), best(990003, 500), best(990004, 500) } })
    local one = rowOf("Angler-C", { top = { best(990005, 500) } })
    for _, rows in ipairs({ { one, two }, { two, one } }) do
      local items = {}
      for i, e in ipairs(B.records(rows, WEEK, 10)) do items[i] = e.item end
      T.eq(table.concat(items, " "), "990005 990001 990002 990003 990004")
    end
  end)

  T.it("is empty for an empty guild, and for a week without a rolled weight", function()
    local B = fresh()
    T.deepEq(B.records({}, WEEK, 10), { honour = true })
    T.deepEq(B.records({ rowOf("Angler-One") }, WEEK, 10), { honour = true })
  end)
end)

T.describe("who a board is for", function()
  T.it("guild messages feed the guild's board, with or without a party derby", function()
    local B = fresh()
    T.eq(B.scope("GUILD", false), "guild")
    T.eq(B.scope("GUILD", true), "guild")
  end)

  T.it("a party has a board only while its derby is open, also when it has grown into a raid", function()
    local B = fresh()
    for _, route in ipairs({ "PARTY", "RAID" }) do
      T.eq(B.scope(route, true), "party", route)
      T.eq(B.scope(route, false), nil, route)
      T.eq(B.scope(route), nil, route)
    end
  end)

  T.it("nobody else has one: there is no realm-wide board", function()
    local B = fresh()
    for _, route in ipairs({ "WHISPER", "CHANNEL", "SAY", "guild" }) do T.eq(B.scope(route, true), nil, route) end
    T.eq(B.scope(nil, true), nil)
  end)
end)

T.describe("rows as they really come", function()
  T.it("other clients accept ours, and it ranks beside theirs", function()
    local B, ns = fresh()
    local SM = ns.SocialModel
    local mine = weekOf(B, { fish(6291, 40, 2), fish(6291, 60, 4), fish(990001, 4800, 7), { item = COIN, kind = "coin" },
      { item = MUD_SNAPPER_15, kind = "trophy" }, { item = ANGELFISH, kind = "trophy" }, { item = 19808, kind = "trophy",
        w = 900, grade = 5 } })
    local social = SM.newState()
    for _, state in ipairs({ mine, B.newState(WEEK) }) do -- a full week and an empty one
      local ok, why = SM.receive(social, "Angler-Self", "board", B.row(state), 1000, "Angler-Two")
      T.eq(why, nil)
      T.eq(ok, true)
      if state == mine then
        local heard = SM.peer(social, "Angler-Self").board
        heard.who = "Angler-Self"
        local rows = { heard, rowOf("Angler-Two", { fish = 3 }) }
        T.eq(read(B.podium(rows, "fish", WEEK)), "Angler-Self 3 #1, Angler-Two 3 #1")
        T.eq(read(B.podium(rows, "trophies", WEEK)), "Angler-Self 3 #1")
        T.deepEq(B.records(rows, WEEK, 1), { { who = "Angler-Self", item = 990001, w = 4800, flag = "rolled" }, honour = true })
      end
    end
  end)

  T.it("a name is shown in its one form, and a row without a full name is left out", function()
    local B = fresh()
    local top = { best(990001, 700) }
    local rows = { rowOf("Angler One", { top = top }), rowOf("Angler", { top = top }), rowOf(5, { top = top }),
      { week = WEEK, fish = 1, top = top } }
    T.eq(read(B.podium(rows, "fish", WEEK)), "Angler-One 1 #1")
    T.deepEq(B.records(rows, WEEK, 10), { { who = "Angler-One", item = 990001, w = 700, flag = "rolled" }, honour = true })
  end)

  -- A save can be damaged after a board was checked on arrival.
  T.it("a damaged row is left out, or the damaged part of it, and nothing raises", function()
    local B = fresh()
    local good = rowOf("Angler-One", { fish = 5, top = { best(990001, 700) } })
    for _, bad in ipairs({ "x", 0 / 0, math.huge, -1, 2.5, true, {} }) do
      local rows = { rowOf("Angler-Two", { fish = bad, top = bad }), good, bad,
        rowOf("Angler-Three", { fish = 2, top = { best(990002, bad), bad, best(990003, 300),
          { item = 990004, w = 900, grade = bad, flag = "rolled" }, { item = 990005, w = 800, flag = "rolled" },
          { item = 990006, w = 850, grade = 3 }, { item = 990006, w = 850, grade = 3, flag = "real" },
          { item = MUD_SNAPPER_15, w = 1500, grade = 0, flag = "rolled" } } }) }
      T.eq(read(B.podium(rows, "fish", WEEK)), "Angler-One 5 #1, Angler-Three 2 #2", tostring(bad))
      local out = {}
      for i, e in ipairs(B.records(rows, WEEK, 10)) do out[i] = e.w end
      T.eq(table.concat(out, " "), "700 300", tostring(bad))
    end
    local bare = { who = "Angler-Two", week = WEEK }
    T.deepEq(B.podium({ bare }, "fish", WEEK), { honour = true })
    T.deepEq(B.records({ bare }, WEEK, 10), { honour = true })
  end)
end)
