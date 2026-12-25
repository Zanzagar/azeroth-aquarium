-- Core/Messages.lua: the guild messages of R3, from the shapes of Sim/ to the wire and back (gdd.md section 6.10, K67).
-- Implements docs/design/owner-forks.md#decided-social-2026-12-01. Evidence tier: stub-verified.
-- Every name here is invented, and so is every item 99xxxx; the other items are Data/Catalog's.
local T = ...

local function fresh()
  local ns = {}
  for _, f in ipairs({ "Core/Util.lua", "Core/Wire.lua", "Core/Messages.lua", "Sim/Rolls.lua", "Sim/SocialModel.lua",
    "Sim/Derby.lua", "Sim/Boards.lua", "Data/Constants.lua", "Data/Catalog.lua" }) do
    assert(loadfile("AzerothAquarium/" .. f))("AzerothAquarium", ns)
  end
  return ns.Messages, ns
end

local WEEK, NOW = 2973, 1766930400 -- any server week, and any server time in whole seconds
local CTX = { week = WEEK, now = NOW }

local function with(base, over)
  for k, v in pairs(over or {}) do base[k] = v end
  return base
end

-- What a builder gave, as another client gets it: packed, sent as addon messages and put together again. The lines too.
local function sent(ns, kind, payload)
  local Wire = ns.Wire
  local registry = Wire.newRegistry(Wire.SCHEMAS)
  local lines, why = Wire.Pack(registry, kind, payload, 1)
  T.truthy(lines, tostring(kind) .. " packs: " .. tostring(why))
  local receiver, msg = Wire.newReceiver(registry), nil
  for i = 1, #lines do msg = receiver:Receive("Angler-One", lines[i], NOW) end
  T.eq(msg.type, kind)
  return msg.payload, lines
end

-- The facts on the other side, and the one line that carried them.
local function across(ns, ctx, kind, payload)
  local arrived, lines = sent(ns, kind, payload)
  T.eq(#lines, 1, kind .. " is one message")
  local facts, why = ns.Messages.read(kind, arrived, ctx or CTX)
  T.eq(why, nil, kind)
  return facts, lines[1]
end

local function profile(over)
  return with({ level = 12, tiers = { 3, 1, 0, 0, 0 }, codex = 31, optIn = { feed = true } }, over)
end

-- The lines below come from an independent program that writes the format described at the top of Core/Wire.lua.
T.describe("a profile", function()
  T.it("reaches another client as it was", function()
    local M, ns = fresh()
    local facts, line = across(ns, nil, M.profile(profile()))
    T.deepEq(facts, profile())
    T.eq(line, "1:profile:1:1:1:{Sc;IvSl;IcSo;I2St;[I3I1I0I0I0]}")
  end)

  T.it("brings the Feat total, the worn title and the crest when there are any", function()
    local M, ns = fresh()
    local mine = profile({ level = 50, tiers = { 5, 4, 3, 3, 3 }, codex = 41, feats = 1395, title = 12, crest = 7,
      optIn = { derby = true, feed = true, gift = true, visit = true } })
    local facts, line = across(ns, nil, M.profile(mine))
    T.deepEq(facts, mine)
    T.eq(line, "1:profile:1:1:1:{Sc;I15Sf;I12rSk;I7Sl;I1eSo;IfSt;[I5I4I3I3I3]Sw;Ic}")
  end)

  T.it("carries each opt-in by itself, and one that is off as one that is not there", function()
    local M, ns = fresh()
    for name, bit in pairs({ derby = 1, feed = 2, gift = 4, visit = 8 }) do
      local kind, payload = M.profile(profile({ optIn = { [name] = true } }))
      T.eq(payload.o, bit, name)
      T.deepEq(across(ns, nil, kind, payload).optIn, { [name] = true })
    end
    T.deepEq(across(ns, nil, M.profile(profile({ optIn = { derby = false, gift = true } }))).optIn, { gift = true })
    T.deepEq(across(ns, nil, M.profile(profile({ optIn = {} }))).optIn, {})
  end)
end)

-- 6291: a fish. 6295: "15 Pound Mud Snapper", a trophy whose name states its weight.
local function board(over)
  return with({ week = WEEK, species = 9, fish = 140, trophies = 1, coins = 2, top = {
    { item = 6295, w = 1500, grade = 0, flag = "real" }, { item = 6291, w = 512, grade = 5, flag = "rolled" } } }, over)
end

T.describe("a board", function()
  T.it("reaches another client as it was, each row still real or rolled", function()
    local M, ns = fresh()
    local row, line = across(ns, nil, M.board(board()))
    T.deepEq(row, board())
    T.eq(line, "1:board:1:1:1:{Sc;I2Sf;I3wSg;[I0I5]Si;[I4uvI4ur]Sn;I2alSs;I9St;I1Sw;[I15oIe8]}")
  end)

  T.it("is what Sim/Boards keeps, from an empty week to five rows, and the cache of players takes it", function()
    local M, ns = fresh()
    local week = ns.Boards.newState(WEEK)
    for n = 0, 6 do
      local mine = ns.Boards.row(week)
      local row = across(ns, nil, M.board(mine))
      T.deepEq(row, mine)
      T.eq(#row.top, math.min(n, 5))
      T.truthy(ns.SocialModel.receive(ns.SocialModel.newState(), "Angler-One", "board", row, NOW, "Angler-Two"))
      ns.Boards.add(week, { item = 990001 + n, kind = "fish", w = 100 + n, grade = 1 + n }, WEEK)
    end
  end)

  T.it("is never refused for an honest week: 300 of them, of fish and trophies that we know or do not", function()
    local M, ns = fresh()
    local seed = 77
    local function pick(n)
      seed = seed * 16807 % 2147483647
      return seed % n + 1
    end
    local ITEMS = { { 6291, "fish" }, { 6303, "fish" }, { 990001, "fish" }, { 990002, "fish" }, { 6295, "trophy" },
      { 19805, "trophy" }, { 990003, "trophy" }, { 286263, "coin" } }
    for n = 1, 300 do
      local week = ns.Boards.newState(WEEK)
      for _ = 1, pick(9) do
        local item = ITEMS[pick(#ITEMS)]
        local dice = item[1] ~= 6295 and pick(4) > 1 -- a trophy, or a fish of an older save, may have no roll
        ns.Boards.add(week, { item = item[1], kind = item[2], w = dice and pick(900) or nil, grade = dice and pick(7) or nil },
          WEEK)
      end
      local mine = ns.Boards.row(week)
      local kind, payload = M.board(mine)
      T.eq(kind, "board", "week " .. n .. ": " .. tostring(payload))
      T.deepEq(M.read(kind, payload, CTX), mine)
    end
  end)

  T.it("of a week that has not begun is refused, and one of an earlier week is read", function()
    local M, ns = fresh()
    local _, payload = M.board(board())
    local row, why = M.read("board", payload, { week = WEEK - 1, now = NOW })
    T.eq(row, nil)
    T.eq(why, "week")
    T.eq(across(ns, { week = WEEK + 1, now = NOW }, "board", payload).week, WEEK)
  end)
end)

T.describe("a profile or a board that makes no sense", function()
  -- Each one fits the wire's ranges. The rules are Sim/SocialModel's, so that both sides of the wire judge alike.
  local PROFILES = {
    { "a level above the cap", { l = 51 }, "range:level" },
    { "no Brookwater", { t = { 0, 1, 0, 0, 0 } }, "range:tiers.1" },
    { "a fifth Saltreach", { t = { 3, 5, 0, 0, 0 } }, "range:tiers.2" },
    { "a Codex longer than any", { c = 1000 }, "range:codex" },
  }
  local BOARDS = {
    { "a coin among the best", { i = { 6295, 286263 } }, "range:top.2.item" },
    { "a trophy item at another weight than its name states", { w = { 1501, 512 } }, "range:top.1.w" },
    { "a fish without a grade", { g = { 0, 0 } }, "range:top.2.item" },
    { "a rolled fish that weighs nothing", { w = { 1500, 0 } }, "range:top.2.w" },
    { "a trophy that states half a pound", { i = { 19808, 6291 }, w = { 1550, 512 } }, "range:top.1.w" },
    { "a trophy that states fifteen pounds, and a roll of it", { i = { 990001, 990001 }, w = { 1500, 1200 }, g = { 0, 4 },
      t = 2 }, "range:top.2.w" },
    { "a roll of a trophy that states fifteen pounds", { i = { 990001, 990001 }, w = { 1600, 1500 }, g = { 4, 0 }, t = 2 },
      "range:top.2.w" },
    { "one trophy that states two weights", { i = { 990001, 990001 }, w = { 1500, 1400 }, g = { 0, 0 }, t = 2 },
      "range:top.2.w" },
    { "a trophy that states a weight in one row and none in another", { i = { 19808, 19808 }, w = { 1500, 0 }, g = { 0, 0 },
      t = 2 }, "range:top.2.w" },
    { "more species than fish", { s = 141 }, "range:species" },
    { "more fish than a week has room for", { f = 604801 }, "range:fish" },
  }

  T.it("comes back as nil and the reason", function()
    local M = fresh()
    for kind, cases in pairs({ profile = PROFILES, board = BOARDS }) do
      for _, case in ipairs(cases) do
        local _, payload = M[kind](kind == "board" and board() or profile())
        T.truthy(M.read(kind, payload, CTX), kind)
        local facts, why = M.read(kind, with(payload, case[2]), CTX)
        T.eq(facts, nil, case[1])
        T.eq(why, case[3], case[1])
      end
    end
  end)

  -- Whether the totals can be those of a week with these rows. No catalogue of ours knows a 99xxxx: it may be a fish or a
  -- trophy, but the same one in every row.
  T.it("is one whose totals no week with such rows could have", function()
    local M = fresh()
    local function rolled(...)
      local top = {}
      for i, item in ipairs({ ... }) do top[i] = { item = item, w = 600 - i, grade = 5, flag = "rolled" } end
      return top
    end
    local real = { { item = 19805, w = 0, grade = 0, flag = "real" } }
    local both = rolled(990001, 990001, 6291, 6291, 6291) -- a tournament fish that had a roll once, and once had none
    both[1] = { item = 990001, w = 0, grade = 0, flag = "real" }
    local five = rolled(990001, 990001, 990001, 990001, 990001)
    for _, case in ipairs({ -- the rows; species, fish and trophies; whether they fit
      { real, 0, 0, 1, true }, { real, 0, 0, 2, false },
      { rolled(19805), 0, 0, 1, true }, { rolled(19805), 1, 1, 1, true }, { rolled(19805), 1, 1, 0, false },
      { rolled(6291), 1, 1, 0, true }, { rolled(6291), 1, 1, 1, false }, { rolled(6291), 3, 3, 0, true },
      { rolled(6291, 6291), 1, 2, 0, true }, { rolled(6291, 6291), 2, 2, 0, false, "range:species" }, { rolled(6291, 6291), 2, 3, 0, true },
      { rolled(6291, 6303), 2, 2, 0, true }, { rolled(6291, 6303), 1, 2, 0, false },
      { rolled(990001), 0, 0, 1, true }, { rolled(990001), 1, 1, 0, true }, { rolled(990001), 1, 1, 1, true },
      { rolled(990001, 990002), 1, 1, 1, true }, { rolled(990001, 990002), 1, 2, 0, false },
      { rolled(990001, 990001), 1, 1, 1, false }, { rolled(990001, 990001), 0, 0, 2, true },
      { both, 1, 3, 2, true }, { both, 2, 5, 1, false },
      { five, 1, 5, 0, true }, { five, 5, 5, 0, false }, { five, 1, 1, 9, true }, { five, 0, 0, 9, true },
      { rolled(6291, 6291, 6291, 6291, 6291), 1, 5, 9, true }, { {}, 1, 1, 0, true }, { {}, 0, 0, 1, false },
    }) do
      local kind, why = M.board(board({ top = case[1], species = case[2], fish = case[3], trophies = case[4] }))
      local name = ("%d rows of %s: %d %d %d"):format(#case[1], case[1][1] and case[1][1].item or "none", case[2], case[3],
        case[4])
      T.eq(kind, case[5] and "board" or nil, name)
      if not case[5] then T.eq(why, case[6] or "range:top", name) end
    end
  end)

  T.it("is never sent either", function()
    local M = fresh()
    for _, case in ipairs({
      { "profile", profile({ level = 51 }), "range:level" }, { "profile", profile({ tiers = false }), "type:tiers" },
      { "profile", {}, "missing:codex" }, { "profile", nil, "payload" },
      { "board", board({ top = { { item = 6291, w = 512, grade = 5, flag = "real" } } }), "range:top.1.flag" },
      { "board", board({ coins = 1.5 }), "type:coins" }, { "board", nil, "payload" },
      { "board", board({ top = { { item = 6291, w = 0, grade = 5, flag = "rolled" } } }), "range:top.1.w" },
    }) do
      local kind, why = M[case[1]](case[2])
      T.eq(kind, nil, case[3])
      T.eq(why, case[3])
    end
  end)
end)

local DATA = 3735928559 -- any number for a species table's version
local function opening(over)
  return with({ host = "Angler-Host", salt = 77, start = NOW, minutes = 30, route = "GUILD" }, over)
end

T.describe("a derby's opening", function()
  T.it("gives the other side the same derby, and the version of the species table it is weighed by", function()
    local M, ns = fresh()
    local mine = ns.Derby.open(opening())
    local open, line = across(ns, nil, M.derbyOpen(mine, DATA))
    T.deepEq(open, { salt = 77, start = NOW, minutes = 30, data = DATA })
    T.eq(line, "1:derby-open:1:1:1:{Sd;I1ps9wxbSm;IuSs;I25St;It7zg80}")
    open.host, open.route = "Angler Host", "GUILD" -- the message's sender and channel
    T.eq(ns.Derby.hash(ns.Derby.open(open)), ns.Derby.hash(mine))
  end)

  T.it("is never sent without that version", function()
    local M, ns = fresh()
    local kind, why = M.derbyOpen(ns.Derby.open(opening()))
    T.eq(kind, nil)
    T.eq(why, "missing:d")
  end)

  T.it("is refused for a length no derby has", function()
    local M, ns = fresh()
    local _, payload = M.derbyOpen(ns.Derby.open(opening({ minutes = 60 })), DATA)
    T.eq(M.read("derby-open", payload, CTX).minutes, 60)
    local open, why = M.read("derby-open", with(payload, { m = 45 }), CTX)
    T.eq(open, nil)
    T.eq(why, "minutes")
    local kind, reason = M.derbyOpen(opening({ minutes = 45 }), DATA)
    T.eq(kind, nil, "nor is it sent")
    T.eq(reason, "minutes")
  end)

  T.it("is read until the derby's last second, and from a day before its first", function()
    local M, ns = fresh()
    local _, payload = M.derbyOpen(ns.Derby.open(opening()), DATA)
    for _, case in ipairs({ { NOW + 1799 }, { NOW + 1800, "over" }, { NOW - 86400 }, { NOW - 86401, "start" } }) do
      local open, why = M.read("derby-open", payload, { week = WEEK, now = case[1] })
      T.eq(why, case[2], case[1] - NOW)
      T.eq(open ~= nil, case[2] == nil, case[1] - NOW)
    end
  end)
end)

T.describe("a batch of catches", function()
  -- An invented species of 10 to 200 hundredths of a pound, for any item.
  local RULES = { skew = 2, range = function() return 10, 200 end }
  local function caught(ns, seq, item, at)
    return { seq = seq, item = item, at = NOW + at,
      w = ns.Derby.weight(77, "Angler-One", seq, item, { lo = 10, hi = 200, skew = 2 }) }
  end

  T.it("counts on the other side as it does here, and once however often it is sent", function()
    local M, ns = fresh()
    local catches = {}
    for i = 1, 5 do catches[i] = caught(ns, 10 + i, 990000 + i, 100 * i) end
    local batch = across(ns, nil, M.derbyEntry(catches))
    T.deepEq(batch, catches)
    local mine, theirs = ns.Derby.open(opening()), ns.Derby.open(opening())
    T.eq(ns.Derby.add(mine, "Angler-One", catches, RULES), 5)
    for _ = 1, 2 do T.eq(ns.Derby.add(theirs, "Angler One", batch, RULES), 5) end
    T.eq(ns.Derby.table(theirs)[1].fish, 5)
    T.eq(ns.Derby.hash(theirs), ns.Derby.hash(mine))
  end)

  T.it("is written in columns, and only what a derby needs", function()
    local M, ns = fresh()
    local batch, line = across(ns, nil, M.derbyEntry({
      { seq = 4, item = 990001, at = NOW + 100, w = 29, species = 990001, mark = 5 },
      { seq = 5, item = 6291, at = NOW + 112, w = 712 } }))
    T.deepEq(batch, { { seq = 4, item = 990001, at = NOW + 100, w = 29 }, { seq = 5, item = 6291, at = NOW + 112, w = 712 } })
    T.eq(line, "1:derby-entry:1:1:1:{Si;[Il7w1I4ur]Sn;[I4I5]St;[It7zgasIt7zgb4]Sw;[ItIjs]}")
  end)

  -- What counts must not depend on when a message is read, or two clients' tables would differ (Sim/Derby).
  T.it("is read alike at any time", function()
    local M = fresh()
    local _, payload = M.derbyEntry({ { seq = 1, item = 990001, at = NOW, w = 29 } })
    for _, now in ipairs({ 0, NOW - 1, NOW + 604800 }) do
      T.deepEq(M.read("derby-entry", payload, { week = WEEK, now = now }), { { seq = 1, item = 990001, at = NOW, w = 29 } })
    end
  end)

  T.it("is never sent empty, longer than five, or with a part of a catch missing", function()
    local M = fresh()
    local function catches(n, without)
      local list = {}
      for i = 1, n do list[i] = { seq = i, item = 990001, at = NOW, w = 29 } end
      if without then list[n][without] = nil end
      return list
    end
    T.eq(M.derbyEntry(catches(5)), "derby-entry")
    for _, case in ipairs({ { catches(0), "items:i" }, { catches(6), "items:i" }, { catches(2, "at"), "type:t.2" },
      { catches(2, "seq"), "type:n.2" }, { catches(2, "w"), "type:w.2" }, { catches(2, "item"), "type:i.2" },
      { { {}, catches(1)[1] }, "type:i.1" }, { { catches(1)[1], {} }, "type:i.2" }, { { catches(1)[1], 5 }, "type:i.2" },
      { { catches(1)[1], [3] = catches(1)[1] }, "type:i" }, { { late = catches(1)[1] }, "type:i" },
    }) do
      local kind, why = M.derbyEntry(case[1])
      T.eq(kind, nil, case[2])
      T.eq(why, case[2])
    end
  end)
end)

T.describe("a derby's end", function()
  T.it("carries the hash", function()
    local M, ns = fresh()
    local hash = ns.Derby.hash(ns.Derby.open(opening()))
    T.deepEq(across(ns, nil, M.derbyEnd(hash)), { hash = hash })
    local _, line = across(ns, nil, M.derbyEnd(4022250974))
    T.eq(line, "1:derby-end:1:1:1:{Sh;I1uiqspq}")
  end)
end)

-- 6358: a fish. 6295: a trophy whose name states its weight. 19805: a tournament fish, which may live in the tank too.
local function notable(over) return with({ item = 6358, w = 1234, grade = 7, q = 4 }, over) end

T.describe("a notable catch", function()
  T.it("reaches another client as it was, without what stays at home", function()
    local M, ns = fresh()
    local seen, line = across(ns, nil, M.feed(notable({ kind = "fish", name = "Bubbles", sheen = "Gleam", map = 1429 })))
    T.deepEq(seen, notable())
    T.eq(line, "1:feed:1:1:1:{Sg;I7Si;I4wmSq;I4Sw;Iya}")
    T.deepEq(across(ns, nil, M.feed(notable({ item = 19805, q = 5 }))), notable({ item = 19805, q = 5 }))
    T.deepEq(across(ns, nil, M.feed(notable({ item = 990001 }))), notable({ item = 990001 }), "our catalogue may be older")
  end)

  T.it("is Rare or better, and a fish that our own dice rolled", function()
    local M = fresh()
    for _, case in ipairs({ { { q = 2 }, "range:q" }, { { q = 6 }, "range:q" }, { { grade = 0 }, "range:g" },
      { { w = 0 }, "range:w" }, { { item = 0 }, "range:i" }, { { item = 286263 }, "catch" }, { { item = 6295 }, "catch" },
    }) do
      local kind, why = M.feed(notable(case[1]))
      T.eq(kind, nil, case[2])
      T.eq(why, case[2])
    end
    local _, payload = M.feed(notable())
    local seen, why = M.read("feed", with(payload, { i = 286263 }), CTX)
    T.eq(seen, nil, "a coin")
    T.eq(why, "catch")
  end)

  -- K13 and K14 (gdd.md:192-193), worked out by hand: a grade's points, 3, 4 or 6 for a sheen, 1 for Hardy and 12 for a
  -- matched pair. Rare is 7 to 9 and Epic 10 to 12, so a Slight or a Sound fish jumps from 9 at most to 13 at least,
  -- and a Lunker starts at 10.
  T.it("has a quality that its grade can come to", function()
    local M = fresh()
    local QUALITIES = { "345", "35", "35", "345", "345", "345", "45" }
    for grade, can in ipairs(QUALITIES) do
      for q = 3, 5 do
        local fits = can:find(q, 1, true) ~= nil
        local name = "grade " .. grade .. ", quality " .. q
        local kind, why = M.feed(notable({ grade = grade, q = q }))
        T.eq(kind, fits and "feed" or nil, name)
        if not fits then T.eq(why, "catch", name) end
        local seen, reason = M.read("feed", { i = 6358, w = 1234, g = grade, q = q }, CTX)
        T.eq(seen ~= nil, fits, name)
        T.eq(reason, not fits and "catch" or nil, name)
      end
    end
  end)
end)

-- Counted by the independent program. K67's estimates: a profile about 45 bytes, a board 200, a derby's opening 40, a batch
-- 160, its end 40, a notable catch 40.
T.describe("the largest messages", function()
  local FISH = { 251524, 21243, 21164, 21163, 21162 } -- the five largest fish IDs in Data/Catalog

  T.it("that real clients send stay near K67's estimates, in one message each", function()
    local M, ns = fresh()
    local ids, top, catches = {}, {}, {}
    for _, item in ipairs(ns.Catalog.items) do
      if item.kind == "fish" then ids[#ids + 1] = item.id end
    end
    table.sort(ids, function(a, b) return a > b end)
    for i, id in ipairs(FISH) do
      T.eq(id, ids[i])
      top[i] = { item = id, w = 1000000, grade = 7, flag = "rolled" } -- the heaviest Sim/SocialModel takes
      catches[i] = { seq = 3595 + i, item = id, at = NOW + 3594 + i, w = 1000000 } -- the last of an hour's 3,600
    end
    local size = {}
    local function measure(kind, payload)
      T.truthy(kind, payload)
      size[kind] = #ns.Wire.Encode(payload)
      T.eq(#select(2, sent(ns, kind, payload)), 1, kind)
    end
    measure(M.profile(profile({ level = 50, tiers = { 5, 4, 3, 3, 3 }, codex = 999, feats = 65535, title = 255, crest = 255,
      optIn = { derby = true, feed = true, gift = true, visit = true } })))
    measure(M.board({ week = 99999, species = 999, fish = 604800, trophies = 604800, coins = 604800, top = top }))
    measure(M.derbyOpen(ns.Derby.open(opening({ salt = 2 ^ 32 - 1, minutes = 60 })), 2 ^ 32 - 1))
    measure(M.derbyEntry(catches))
    measure(M.derbyEnd(2 ^ 32 - 1))
    measure(M.feed({ item = FISH[1], w = 1000000, grade = 7, q = 5 }))
    T.deepEq(size, { profile = 54, board = 111, ["derby-open"] = 40, ["derby-entry"] = 123, ["derby-end"] = 13, feed = 28 })
  end)

  T.it("that the wire takes at all are one message each", function()
    local _, ns = fresh()
    local function five(v) return { v, v, v, v, v } end
    local LONG, WHOLE = 2 ^ 32 - 1, 2 ^ 53 - 1
    for kind, case in pairs({
      profile = { 80, { l = 255, t = five(255), c = 65535, o = 15, f = 65535, w = 255, k = 255 } },
      board = { 179, { n = LONG, s = LONG, f = LONG, t = LONG, c = LONG, i = five(LONG), w = five(LONG), g = five(7) } },
      ["derby-open"] = { 71, { d = LONG, m = 255, s = WHOLE, t = WHOLE } },
      ["derby-entry"] = { 210, { n = five(65535), i = five(LONG), t = five(WHOLE), w = five(LONG) } },
      ["derby-end"] = { 34, { h = LONG } },
      feed = { 50, { i = LONG, w = LONG, g = 7, q = 5 } },
    }) do
      local lines = ns.Wire.Pack(ns.Wire.newRegistry(ns.Wire.SCHEMAS), kind, case[2], ns.Wire.ID_SPACE - 1)
      T.eq(#lines, 1, kind)
      T.eq(#lines[1], case[1], kind)
    end
  end)
end)

T.describe("what arrives", function()
  -- One sound message of every type, as builders give them.
  local function sound(M, ns)
    local list = {}
    local function put(kind, payload) list[#list + 1] = { kind = kind, payload = payload } end
    put(M.profile(profile({ feats = 1395, title = 12, crest = 7 })))
    put(M.board(board()))
    put(M.derbyOpen(ns.Derby.open(opening()), DATA))
    put(M.derbyEntry({ { seq = 4, item = 990001, at = NOW + 100, w = 29 }, { seq = 5, item = 6291, at = NOW, w = 712 } }))
    put(M.derbyEnd(4022250974))
    put(M.feed(notable()))
    return list
  end

  -- The payload that these facts are sent as.
  local BUILD = { profile = "profile", board = "board", ["derby-entry"] = "derbyEntry", feed = "feed" }
  local function again(M, kind, facts)
    if kind == "derby-open" then return select(2, M.derbyOpen(facts, facts.data)) end
    if kind == "derby-end" then return select(2, M.derbyEnd(facts.hash)) end
    return select(2, M[BUILD[kind]](facts))
  end

  -- Park-Miller, as in tests/test_wire.lua: exact in Lua 5.1 numbers.
  local function rng(seed)
    return function(n)
      seed = seed * 16807 % 2147483647
      return seed % n + 1
    end
  end

  T.it("of a type that is not ours, or damaged, is refused by name", function()
    local M = fresh()
    for _, case in ipairs({ { "hello", { proto = 1, min = 1, addon = "x" }, "type" }, { "tank-card", {}, "type" },
      { "gift", {}, "type" }, { nil, {}, "type" }, { "board", nil, "payload" }, { "board", "x", "payload" },
      { "feed", {}, "missing:g" }, { "derby-end", { h = -1 }, "range:h" } }) do
      local facts, why = M.read(case[1], case[2], CTX)
      T.eq(facts, nil, tostring(case[1]))
      T.eq(why, case[3], tostring(case[1]))
    end
  end)

  T.it("never raises, and what is read is what these facts are sent as: 2,000 random payloads", function()
    local M, ns = fresh()
    local pick, list = rng(20261225), sound(M, ns)
    local registry = ns.Wire.newRegistry(ns.Wire.SCHEMAS)
    local values = { 0, 1, 2, 3, 5, 7, 8, 60, 255, 256, 2973, 65536, NOW, 2 ^ 32, 2 ^ 53, -1, 0.5, 0 / 0, math.huge, "x", "",
      true, false, {}, { 1 }, { 1, 2, 3, 4, 5 }, { 3, 0, 1, 0, 2 }, { 6291, 990001 }, { 5, 3 }, { [2] = 1 }, { x = 1 } }
    local read, refused = 0, 0
    for _ = 1, 2000 do
      local base = list[pick(#list)]
      local kind, p, names = base.kind, ns.Util.deepCopy(base.payload), {}
      for name in pairs(p) do names[#names + 1] = name end
      table.sort(names)
      for _ = 2, pick(3) do -- none, one or two changes
        local v, name = ns.Util.deepCopy(values[pick(#values)]), names[pick(#names)]
        local what = pick(8)
        if what == 1 then p[name] = nil
        elseif what == 2 then p[({ "z", 1, true })[pick(3)]] = v
        elseif what <= 5 and type(p[name]) == "table" then p[name][pick(3)] = v
        else p[name] = v end
      end
      if pick(50) == 1 then p = values[pick(#values)] end
      if pick(20) == 1 then kind = list[pick(#list)].kind end
      local packs, lines = pcall(ns.Wire.Pack, registry, kind, p, 1)
      T.truthy(packs, lines)
      local came = ns.Util.deepCopy(p)
      local ok, facts, why = pcall(M.read, kind, p, CTX)
      T.truthy(ok, facts)
      if facts then
        read = read + 1
        T.truthy(lines, "read, so it packs")
        T.deepEq(again(M, kind, facts), came, kind)
      else
        refused = refused + 1
        T.eq(type(why), "string", kind)
      end
    end
    T.truthy(read > 200 and refused > 1000, read .. " read, " .. refused .. " refused")
  end)

  T.it("never raises on a damaged line: 2,000 of them", function()
    local M, ns = fresh()
    local pick, lines = rng(4242), {}
    local registry = ns.Wire.newRegistry(ns.Wire.SCHEMAS)
    for i, m in ipairs(sound(M, ns)) do lines[i] = ns.Wire.Pack(registry, m.kind, m.payload, i)[1] end
    local receiver, read, refused = ns.Wire.newReceiver(registry), 0, 0
    for i = 1, 2000 do
      local s = lines[pick(#lines)]
      local at, op, c = pick(#s), pick(4), string.char(pick(256) - 1)
      if pick(2) == 1 then c = ("0123456789abcdefI[]{}S;:"):sub(pick(24), -1):sub(1, 1) end
      if op == 1 then s = s:sub(1, at - 1) .. s:sub(at + 1)
      elseif op == 2 then s = s:sub(1, at) .. c .. s:sub(at + 1)
      else s = s:sub(1, at - 1) .. c .. s:sub(at + 1) end
      local ok, msg = pcall(receiver.Receive, receiver, "Angler-N" .. i, s, NOW)
      T.truthy(ok, msg)
      if msg then
        local came = ns.Util.deepCopy(msg.payload)
        local fine, facts, why = pcall(M.read, msg.type, msg.payload, CTX)
        T.truthy(fine, facts)
        if facts then
          read = read + 1
          T.deepEq(again(M, msg.type, facts), came, s)
        else
          refused = refused + 1
          T.eq(type(why), "string", s)
        end
      end
    end
    T.truthy(read > 100 and refused > 20, read .. " read, " .. refused .. " refused")
  end)

  T.it("at a build that knows only hello is dropped by its type, and hello is still read", function()
    local M, ns = fresh()
    local Wire = ns.Wire
    local now, old = Wire.newRegistry(Wire.SCHEMAS), Wire.newRegistry({ hello = Wire.SCHEMAS.hello })
    local receiver = Wire.newReceiver(old)
    for i, m in ipairs(sound(M, ns)) do
      local msg, why = receiver:Receive("Angler-One", Wire.Pack(now, m.kind, m.payload, i)[1], NOW)
      T.eq(msg, nil, m.kind)
      T.eq(why, "type", m.kind)
      local hello = Wire.Pack(now, "hello", { proto = 1, min = 1, addon = "0.1.0" }, i)[1]
      T.deepEq(receiver:Receive("Angler-One", hello, NOW).payload, { proto = 1, min = 1, addon = "0.1.0" }, m.kind)
    end
  end)
end)
