-- Sim/Feats.lua: the engine that turns facts into Feats, points, point milestones and Feat XP.
-- Implements docs/design/brief.md#decided-lean-ups-2026-12-01: "Tidemarks fold into Feats. One WoW-style achievement list".
-- Rules: docs/design/feats.md (feats below) sections 3.11, 4 and 10, K201 to K205 and K213.
-- Evidence tier: stub-verified. Pure logic held against the document with made-up rows; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local function modules()
  local ns = {}
  for _, file in ipairs({ "Sim/Feats.lua", "Data/Constants.lua" }) do
    assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
  end
  return ns
end
local Feats = modules().Feats

local DAY = 20450

-- A made-up row: an Angling Feat of rung 2 for 5 points, unless `change` says otherwise.
local function row(id, need, change)
  local out = { id = id, key = "feat" .. id, cat = "Angling", points = 5, need = need, rung = 2 }
  for key, value in pairs(change or {}) do out[key] = value end
  return out
end

local function now(change)
  local ctx = { rung = 2, day = DAY }
  for key, value in pairs(change or {}) do ctx[key] = value end
  return ctx
end

T.describe("A Feat that asks for a count", function()
  local rows = { row(1, { fact = "bites", atLeast = 100 }) }

  T.it("is earned at the count and not one before it", function()
    local state = Feats.newState()
    T.deepEq(Feats.evaluate(state, rows, { bites = 99 }, now()).earned, {})
    T.deepEq(Feats.evaluate(state, rows, {}, now()).earned, {}, "nobody counted yet")
    T.deepEq(state, Feats.newState(), "and leaves no trace")
    T.deepEq(Feats.evaluate(state, rows, { bites = 100 }, now()).earned, { 1 })
    T.deepEq(state.earned, { [1] = { d = DAY } }, "it keeps its day")
  end)

  -- feats K203: "3 Keeper XP a point".
  T.it("pays 3 XP a point, once an account", function()
    local state = Feats.newState()
    local got = Feats.evaluate(state, rows, { bites = 100 }, now())
    T.eq(got.xp, 15)
    T.eq(got.banked, 0)
    got = Feats.evaluate(state, rows, { bites = 5000 }, now({ day = DAY + 1 }))
    T.deepEq(got, { earned = {}, xp = 0, banked = 0, milestones = {} })
    T.eq(state.earned[1].d, DAY, "the day it was earned")
    Feats.evaluate(state, rows, { bites = 0 }, now())
    T.truthy(state.earned[1], "and it is never taken back")
  end)
end)

T.describe("A Feat that asks for a list", function()
  local rows = { row(1, { every = "waters", of = { "elwynn", "durotar", 2482 } }) }

  T.it("is earned with the last of its keys, whatever else is there", function()
    local state = Feats.newState()
    T.deepEq(Feats.evaluate(state, rows, {}, now()).earned, {}, "nobody looked yet")
    T.deepEq(Feats.evaluate(state, rows, { waters = { elwynn = true, durotar = true, teldrassil = true } }, now()).earned, {})
    T.deepEq(Feats.evaluate(state, rows, { waters = { elwynn = true, durotar = true, [2482] = true } }, now()).earned, { 1 })
  end)
end)

T.describe("A Feat with more than one way", function()
  local rows = { row(1, { any = { { fact = "wins", atLeast = 1 }, { fact = "titles", atLeast = 2 } } }) }

  T.it("is earned by any one of them alone", function()
    T.deepEq(Feats.evaluate(Feats.newState(), rows, { wins = 0, titles = 1 }, now()).earned, {})
    T.deepEq(Feats.evaluate(Feats.newState(), rows, { wins = 1 }, now()).earned, { 1 })
    T.deepEq(Feats.evaluate(Feats.newState(), rows, { titles = 2 }, now()).earned, { 1 })
    rows[1].need.any[2] = { fact = "bites", atLeast = 1000 }
    T.deepEq(Feats.evaluate(Feats.newState(), rows, { wins = 1, bites = 900 }, now()).earned, { 1 }, "far along on the other")
  end)
end)

T.describe("A meta", function()
  -- The metas stand before their parts: the order of the list is not the order of the needs.
  local rows = { row(1, { all = { 2, 5 } }, { points = 50 }), row(2, { all = { 3, 4 } }, { points = 25 }),
    row(3, { fact = "bites", atLeast = 100 }), row(4, { fact = "lunkers", atLeast = 1 }), row(5, { fact = "bites", atLeast = 10 }) }

  T.it("is earned in the same step as its last part, and so is a meta of metas", function()
    local state = Feats.newState()
    T.deepEq(Feats.evaluate(state, rows, { bites = 100 }, now()).earned, { 3, 5 })
    local got = Feats.evaluate(state, rows, { bites = 100, lunkers = 1 }, now())
    T.deepEq(got.earned, { 4, 2, 1 }, "each after its parts")
    T.eq(got.xp, 240, "80 points")
  end)
end)

-- feats K203: "Paid at once for the six water categories ...; banked for Azeroth ...; credit from before install banks in
-- every category. Chapters ... and Feats of Strength pay 0. Seeded catches earn feats but no XP."
T.describe("Feat XP", function()
  local function paid(cat, points, change)
    local got = Feats.evaluate(Feats.newState(), { row(1, { fact = "n", atLeast = 1 }, { cat = cat, points = points, retro = true }) },
      { n = 1 }, now(change))
    T.deepEq(got.earned, { 1 }, "it is earned")
    return got.xp .. " and " .. got.banked
  end

  T.it("comes at once for the water, and waits in the bank for the rest of Azeroth", function()
    for _, cat in ipairs({ "Angling", "Codex", "Rarities", "Bloodlines", "Aquarium", "Collections" }) do
      T.eq(paid(cat, 10), "30 and 0", cat)
    end
    T.eq(paid("Azeroth", 25), "0 and 75")
  end)

  T.it("goes into the bank for all that was done before the install", function()
    T.eq(paid("Angling", 25, { retro = true }), "0 and 75")
    T.eq(paid("Azeroth", 5, { retro = true }), "0 and 15")
  end)

  T.it("is none for what only the old captures brought", function()
    T.eq(paid("Angling", 25, { seeded = true }), "0 and 0")
    T.eq(paid("Azeroth", 25, { seeded = true }), "0 and 0")
    T.eq(paid("Angling", 25, { seeded = true, retro = true }), "0 and 0")
  end)

  T.it("is none for a Feat without points", function()
    T.eq(paid("Angling", 0), "0 and 0")
    T.eq(paid("Seasons", 0), "0 and 0")
  end)

  T.it("adds up over all that one step earns", function()
    local rows = { row(1, { fact = "n", atLeast = 1 }, { points = 10 }), row(2, { fact = "n", atLeast = 1 }, { points = 25 }),
      row(3, { fact = "n", atLeast = 1 }, { cat = "Azeroth" }), row(4, { all = { 1, 3 } }, { cat = "Azeroth", points = 25 }) }
    local got = Feats.evaluate(Feats.newState(), rows, { n = 1 }, now())
    T.eq(got.xp, 105)
    T.eq(got.banked, 90)
  end)
end)

-- feats section 3.11: only the rows marked for it get credit from before the install.
T.describe("Credit from before the install", function()
  T.it("judges the rows marked for it alone, and says so on the Feat", function()
    local rows = { row(1, { fact = "skill", atLeast = 75 }, { retro = true }), row(2, { fact = "skill", atLeast = 75 }) }
    local state = Feats.newState()
    T.deepEq(Feats.evaluate(state, rows, { skill = 75 }, now({ retro = true })).earned, { 1 })
    T.deepEq(Feats.evaluate(state, rows, { skill = 75 }, now()).earned, { 2 })
    T.deepEq(state.earned, { [1] = { d = DAY, r = true }, [2] = { d = DAY } })
  end)
end)

T.describe("A Feat of a later rung", function()
  T.it("waits for it, whatever the facts say, and is earned when it ships", function()
    local rows, state = { row(1, { fact = "n", atLeast = 1 }, { rung = 7 }) }, Feats.newState()
    T.deepEq(Feats.evaluate(state, rows, { n = 5 }, now({ rung = 6 })).earned, {})
    T.deepEq(Feats.evaluate(state, rows, { n = 5 }, now({ rung = 7 })).earned, { 1 })
    T.deepEq(Feats.evaluate(Feats.newState(), rows, { n = 5 }, now({ rung = 8 })).earned, { 1 }, "a later one too")
  end)
end)

-- One Feat for each number of points, earned by a fact of its own: { a = 1 } earns the first.
local function worth(...)
  local rows, names = {}, { "a", "b", "c", "d" }
  for i, points in ipairs({ ... }) do rows[i] = row(i, { fact = names[i], atLeast = 1 }, { points = points }) end
  return rows
end

-- The caller pays what evaluate returns, so what a failed look had already saved would never be paid.
T.describe("A look at the Feats", function()
  T.it("that fails on a bad fact has saved nothing, and the next one pays all of it", function()
    local rows, state = worth(25, 50), Feats.newState()
    T.raises(function() Feats.evaluate(state, rows, { a = 1, b = "many" }, now()) end)
    T.deepEq(state, Feats.newState())
    T.deepEq(Feats.evaluate(state, rows, { a = 1, b = 1 }, now()), { earned = { 1, 2 }, xp = 225, banked = 0, milestones = { 1, 2 } })
  end)

  T.it("fails on any fact of the wrong type, and takes nothing but true for a mark", function()
    local rows = { row(1, { fact = "bites", atLeast = 1 }), row(2, { every = "waters", of = { "elwynn" } }) }
    for _, facts in ipairs({ { bites = "1" }, { bites = true }, { waters = 1 }, { waters = "elwynn" }, { waters = true } }) do
      T.raises(function() Feats.evaluate(Feats.newState(), rows, facts, now()) end, "Feats: the fact %a+ is a %a+")
      T.raises(function() for _, each in ipairs(rows) do Feats.progress(Feats.newState(), each, facts) end end, "Feats: the fact")
    end
    -- 0 is true in Lua: a table of counts would earn a water where nothing was caught.
    for _, mark in ipairs({ 0, 3, "x", false }) do
      T.deepEq(Feats.evaluate(Feats.newState(), rows, { waters = { elwynn = mark } }, now()).earned, {}, tostring(mark))
    end
  end)

  T.it("on a day that nobody knows writes 0 for it, and does not repeat itself", function()
    local rows, state = worth(50), Feats.newState()
    T.deepEq(Feats.evaluate(state, rows, { a = 1 }, { rung = 2 }).milestones, { 1 })
    T.eq(state.earned[1].d, 0)
    T.eq(state.milestones[1], 0)
    T.deepEq(Feats.evaluate(state, rows, { a = 1 }, { rung = 2 }), { earned = {}, xp = 0, banked = 0, milestones = {} })
  end)

  -- feats section 3.11: "Seeded catches (K70) earn feats but no XP", those of a rung that ships later too.
  T.it("at every login pays nothing for what the old captures alone meet in a new rung", function()
    local rows, state = worth(5, 5, 5), Feats.newState()
    rows[2].rung, rows[3].rung = 3, 3
    local function login(rung)
      local old = Feats.evaluate(state, rows, { a = 1, b = 1 }, now({ rung = rung, seeded = true }))
      return old, Feats.evaluate(state, rows, { a = 3, b = 2, c = 1 }, now({ rung = rung }))
    end
    local old, live = login(2)
    T.deepEq({ old.earned, old.xp, live.earned, live.xp }, { { 1 }, 0, {}, 0 })
    old, live = login(3)
    T.deepEq({ old.earned, old.xp, live.earned, live.xp }, { { 2 }, 0, { 3 }, 15 })
  end)

  T.it("pays for a meta of a new rung, unless the old captures alone meet every part of it", function()
    local rows, state = worth(5, 5, 5), Feats.newState()
    rows[4], rows[5] = row(4, { all = { 1, 2 } }, { points = 25, rung = 3 }), row(5, { all = { 1, 3 } }, { points = 25, rung = 3 })
    local old, live = { a = 1, c = 1 }, { a = 2, b = 1, c = 2 }
    Feats.evaluate(state, rows, old, now({ seeded = true }))
    Feats.evaluate(state, rows, live, now())
    local got = Feats.evaluate(state, rows, old, now({ rung = 3, seeded = true }))
    T.deepEq({ got.earned, got.xp }, { { 5 }, 0 })
    got = Feats.evaluate(state, rows, live, now({ rung = 3 }))
    T.deepEq({ got.earned, got.xp }, { { 4 }, 75 }, "the second part was caught live")
  end)

  -- A resident of the old captures can be let go, and then the fact that earned the Feat is gone.
  T.it("remembers which Feats the old captures brought, when their facts are gone too", function()
    local rows, state = worth(5, 5), Feats.newState()
    rows[3] = row(3, { all = { 1, 2 } }, { points = 25, rung = 3 })
    Feats.evaluate(state, rows, { a = 1, b = 1 }, now({ seeded = true }))
    T.deepEq(state.earned, { [1] = { d = DAY, s = true }, [2] = { d = DAY, s = true } })
    local got = Feats.evaluate(state, rows, { b = 1 }, now({ rung = 3, seeded = true }))
    T.deepEq({ got.earned, got.xp }, { { 3 }, 0 })
    T.deepEq(Feats.evaluate(state, rows, { b = 1 }, now({ rung = 3 })).earned, {})
  end)

  T.it("leaves a Feat that was earned in play as it is when the old captures meet it too", function()
    local rows, state = worth(5), Feats.newState()
    Feats.evaluate(state, rows, { a = 1 }, now())
    T.deepEq(Feats.evaluate(state, rows, { a = 1 }, now({ day = DAY + 1, seeded = true })).earned, {})
    T.deepEq(state.earned, { [1] = { d = DAY } })
  end)
end)

T.describe("Points and counts", function()
  local rows = { row(1, { fact = "a", atLeast = 1 }, { points = 25 }), row(2, { fact = "b", atLeast = 1 }, { points = 10 }),
    row(3, { fact = "a", atLeast = 1 }, { cat = "Codex", outside = true }), row(4, { fact = "b", atLeast = 1 }, { cat = "Seasons", points = 0 }) }

  T.it("are worked out from what is earned", function()
    local state = Feats.newState()
    T.eq(Feats.points(state, rows), 0)
    T.deepEq(Feats.counts(state, rows), { Angling = { earned = 0, total = 2 }, Codex = { earned = 0, total = 1 },
      Seasons = { earned = 0, total = 1 } })
    Feats.evaluate(state, rows, { a = 1 }, now())
    T.eq(Feats.points(state, rows), 30, "one that lies outside the reachable base scores too")
    T.deepEq(Feats.counts(state, rows), { Angling = { earned = 1, total = 2 }, Codex = { earned = 1, total = 1 },
      Seasons = { earned = 0, total = 1 } })
    local dearer = { row(1, { fact = "a", atLeast = 1 }, { points = 50 }) }
    T.eq(Feats.points(state, dearer), 50, "a new value counts at once")
  end)
end)

-- feats K205: point milestones "at 30 / 60 / 100 / 140 / ... Granted at once, stored, never revoked, never a choice."
T.describe("A point milestone", function()
  T.it("is crossed at its points and not before, once", function()
    local rows, state = worth(25, 5, 5), Feats.newState()
    T.deepEq(Feats.evaluate(state, rows, { a = 1 }, now()).milestones, {}, "25 points")
    T.deepEq(Feats.evaluate(state, rows, { b = 1 }, now()).milestones, { 1 }, "30 points")
    T.deepEq(state.milestones, { [1] = DAY })
    T.deepEq(Feats.evaluate(state, rows, { c = 1 }, now({ day = DAY + 1 })).milestones, {}, "35 points")
    T.deepEq(state.milestones, { [1] = DAY })
  end)

  T.it("can come with another in one step", function()
    local rows, state = worth(50, 10, 5), Feats.newState()
    T.deepEq(Feats.evaluate(state, rows, { a = 1, b = 1, c = 1 }, now()).milestones, { 1, 2 }, "65 points")
  end)

  T.it("is crossed by credit from before the install and by old captures too", function()
    for _, how in ipairs({ "retro", "seeded" }) do
      local rows, state = { row(1, { fact = "a", atLeast = 1 }, { points = 50, retro = true }) }, Feats.newState()
      T.deepEq(Feats.evaluate(state, rows, { a = 1 }, now({ [how] = true })).milestones, { 1 }, how)
    end
  end)

  T.it("stays when a later version asks for more points, and one that then asks for less comes at the next look", function()
    local ns = modules()
    local rows, state = worth(50, 10), ns.Feats.newState()
    ns.Feats.evaluate(state, rows, { a = 1, b = 1 }, now())
    T.deepEq(state.milestones, { [1] = DAY, [2] = DAY })
    ns.KP.K205.points[1], ns.KP.K205.points[2] = 60, 90
    T.deepEq(ns.Feats.evaluate(state, rows, {}, now()).milestones, {})
    T.deepEq(state.milestones, { [1] = DAY, [2] = DAY })
    T.deepEq({ ns.Feats.nextMilestone(state, rows) }, { 3, 100 }, "nothing asks for the second again")
    ns.KP.K205.points[3] = 60
    T.deepEq(ns.Feats.evaluate(state, rows, {}, now({ day = DAY + 9 })), { earned = {}, xp = 0, banked = 0, milestones = { 3 } })
    T.eq(state.milestones[3], DAY + 9)
  end)
end)

-- feats:343: "After the top, the bar aims at the nearest unearned meta."
T.describe("The next point milestone", function()
  T.it("is the first one that is not crossed, with its points", function()
    local rows, state = worth(25, 5, 50), Feats.newState()
    T.deepEq({ Feats.nextMilestone(state, rows) }, { 1, 30 })
    Feats.evaluate(state, rows, { a = 1, b = 1 }, now())
    T.deepEq({ Feats.nextMilestone(state, rows) }, { 2, 60 })
  end)

  T.it("is a meta after the last: the one with the fewest Feats still to earn", function()
    local state = Feats.newState()
    for n = 1, 19 do state.milestones[n] = DAY end
    local grand, long, short = row(1, { all = { 3 } }), row(2, { all = { 4, 5, 6 } }), row(3, { all = { 4, 7 } })
    local rows = { grand, long, short, row(4, { fact = "a", atLeast = 1 }), row(5, { fact = "b", atLeast = 1 }),
      row(6, { fact = "c", atLeast = 1 }), row(7, { fact = "d", atLeast = 1 }) }
    local function aim(rung)
      local n, at, meta = Feats.nextMilestone(state, rows, rung)
      T.eq(n, nil)
      T.eq(at, nil)
      return meta and meta.id
    end
    T.eq(aim(), 3, "two are missing; the first needs these two and the third itself")
    Feats.evaluate(state, rows, { b = 1, c = 1 }, now())
    T.eq(aim(), 2, "one is missing")
    short.rung, grand.rung = 7, 7
    Feats.evaluate(state, rows, { a = 1 }, now())
    T.eq(aim(6), nil, "the others come with a later rung")
    T.eq(aim(7), 3)
    Feats.evaluate(state, rows, { d = 1 }, now({ rung = 7 }))
    T.eq(aim(7), nil, "every meta is earned")
    T.eq(select(3, Feats.nextMilestone(state, { row(8, { all = { 1, 9 } }) })).id, 8, "a part that the list lacks is one to earn")
  end)
end)

T.describe("The progress of a Feat", function()
  local rows = { row(1, { fact = "n", atLeast = 5 }), row(2, { every = "waters", of = { "a", "b", "c" } }), row(3, { all = { 1, 2 } }),
    row(4, { any = { { fact = "wins", atLeast = 1 }, { fact = "n", atLeast = 10 } } }) }

  T.it("is what the bar of its card shows", function()
    local state, facts = Feats.newState(), { n = 3, waters = { a = true, c = true, z = true } }
    T.deepEq({ Feats.progress(state, rows[1], {}) }, { 0, 5 }, "nobody counted yet")
    T.deepEq({ Feats.progress(state, rows[1], facts) }, { 3, 5 })
    T.deepEq({ Feats.progress(state, rows[1], { n = 9 }) }, { 5, 5 }, "never past the end")
    T.deepEq({ Feats.progress(state, rows[2], facts) }, { 2, 3 })
    T.deepEq({ Feats.progress(state, rows[3], facts) }, { 0, 2 })
    T.deepEq({ Feats.progress(state, rows[4], {}) }, { 0, 1 }, "the first way, while none has begun")
    T.deepEq({ Feats.progress(state, rows[4], facts) }, { 3, 10 }, "the way that is nearest")
    Feats.evaluate(state, rows, { n = 5 }, now())
    T.deepEq({ Feats.progress(state, rows[3], facts) }, { 1, 2 })
  end)

  T.it("is full for an earned one, even when the fact has gone down since", function()
    local state = Feats.newState()
    Feats.evaluate(state, rows, { n = 5 }, now())
    T.deepEq({ Feats.progress(state, rows[1], { n = 0 }) }, { 5, 5 })
  end)
end)

-- feats K213: "Up to 3 feats". feats section 8: "a Track toggle on each card".
T.describe("Pins", function()
  T.it("are three at most, and a second click takes one away", function()
    local state = Feats.newState()
    for id = 1, 3 do T.eq((Feats.pin(state, id)), true, id) end
    T.deepEq({ Feats.pin(state, 4) }, { false, "full" })
    T.deepEq(state.track, { 1, 2, 3 })
    T.eq((Feats.pin(state, 2)), true)
    T.deepEq(state.track, { 1, 3 })
    T.eq((Feats.pin(state, 4)), true)
    T.deepEq(state.track, { 1, 3, 4 })
  end)

  T.it("are for what is still to earn: an earned Feat gives its place back", function()
    local rows, state = worth(5, 5), Feats.newState()
    Feats.pin(state, 2)
    Feats.pin(state, 1)
    Feats.evaluate(state, rows, { b = 1 }, now())
    T.deepEq(state.track, { 1 })
    T.deepEq({ Feats.pin(state, 2) }, { false, "earned" })
    T.deepEq(state.track, { 1 })
  end)
end)

-- feats section 4: "A new reward wears `collections-newglow` until you view it"; section 8: "Unviewed feats and rewards are marked".
T.describe("What the player has not looked at yet", function()
  T.it("is every earned Feat until it is viewed", function()
    local state = Feats.newState()
    T.eq(Feats.view(state, 1), false, "it is not earned, so it can still be new one day")
    Feats.evaluate(state, worth(5, 5), { a = 1, b = 1 }, now())
    T.deepEq(state.seen.feats, {})
    T.eq(Feats.view(state, 1), true)
    T.eq(Feats.view(state, 1), false, "it was no longer new")
    T.deepEq(state.seen.feats, { [1] = true })
  end)

  T.it("is every point milestone after the last that was viewed", function()
    local state = Feats.newState()
    Feats.viewMilestones(state)
    T.eq(state.seen.milestone, 0)
    Feats.evaluate(state, worth(50, 10), { a = 1, b = 1 }, now())
    T.eq(state.seen.milestone, 0)
    Feats.viewMilestones(state)
    T.eq(state.seen.milestone, 2)
  end)
end)

T.describe("The check of a list of Feats", function()
  local function good()
    return { row(1, { fact = "bites", atLeast = 100 }), row(2, { every = "waters", of = { "a", "b" } }, { points = 10, retro = true }),
      row(3, { any = { { fact = "wins", atLeast = 1 }, { fact = "titles", atLeast = 1 } } }, { cat = "Strength", points = 0 }),
      row(4, { all = { 1, 2 } }, { points = 25 }), row(5, { all = { 4, 3 } }, { points = 50, rung = 7 }),
      row(6, { fact = "coins", atLeast = 10 }, { outside = true }) }
  end

  T.it("finds nothing in a sound one", function() T.deepEq(Feats.check(good()), {}) end)

  -- Each change makes one mistake. The check names its row and what is wrong, once.
  local function finds(id, words, change)
    local rows = good()
    change(rows)
    local problems = Feats.check(rows)
    T.eq(#problems, 1, table.concat(problems, " | ") .. " for " .. words)
    T.eq(problems[1], "Feat " .. id .. ": " .. words)
  end

  T.it("finds an id or a key that is there twice, or none at all", function()
    finds(1, "its id is there twice", function(rows) rows[6].id = 1 end)
    finds("nil", "its id is no whole number above 0", function(rows) rows[6].id = nil end)
    finds("6.5", "its id is no whole number above 0", function(rows) rows[6].id = 6.5 end)
    finds(6, "its key is there twice", function(rows) rows[6].key = "feat2" end)
    finds(6, "it has no key", function(rows) rows[6].key = "" end)
    finds(6, "it has no category", function(rows) rows[6].cat = nil end)
    finds(6, "it has no rung", function(rows) rows[6].rung = nil end)
  end)

  -- feats K201: "5 / 10 / 25 / 50 ... 0 for chapters and Feats of Strength."
  T.it("finds points that are no value of ours", function()
    finds(1, "it is worth 15 points", function(rows) rows[1].points = 15 end)
    finds(1, "it is worth nil points", function(rows) rows[1].points = nil end)
  end)

  T.it("finds a meta that nobody could earn", function()
    finds(4, "it needs Feat 9, which is not in the list", function(rows) rows[4].need.all[2] = 9 end)
    finds(1, "it needs itself", function(rows) rows[1].need = { all = { 1 } } end)
    local rows = good()
    rows[1].need = { any = { { fact = "bites", atLeast = 100 }, { all = { 4 } } } }
    T.deepEq(Feats.check(rows), { "Feat 1: it needs itself", "Feat 4: it needs itself" }, "through another one, and not the meta outside the ring")
  end)

  -- feats section 2: outside the reachable base "no meta needs one". A meta that shows with its rung can be earned with it.
  T.it("finds a meta whose part comes later or lies outside the reachable base", function()
    finds(4, "it comes before Feat 1, which it needs", function(rows) rows[1].rung = 6 end)
    finds(4, "it needs Feat 2, which lies outside the reachable base", function(rows) rows[2].outside = true end)
    finds(5, "it needs Feat 3, which lies outside the reachable base", function(rows) rows[3].outside, rows[5].outside = true, true end)
  end)

  T.it("finds a fact that is a count for one need and a list for another", function()
    finds(6, "its fact waters is a list elsewhere", function(rows) rows[6].need.fact = "waters" end)
    finds(2, "its fact bites is a count elsewhere", function(rows) rows[2].need.every = "bites" end)
    finds(3, "its fact wins is a count elsewhere", function(rows) rows[3].need.any[2] = { every = "wins", of = { "a" } } end)
  end)

  T.it("finds a need that asks for nothing, or for two things", function()
    local none = "its need is none of the four kinds"
    for _, need in ipairs({ false, {}, { atLeast = 5 }, { fact = "a", atLeast = 1, all = { 1 } }, { every = "a" }, { every = "a", of = {} },
      { any = {} }, { all = {} }, { any = { nil, { fact = "a", atLeast = 1 } } }, { all = { 1, nil, 2 } }, { every = "a", of = { "b", x = "c" } }, { every = "a", of = "b" },
      { fact = "a" }, { fact = "a", atLeast = 0 }, { fact = 7, atLeast = 1 }, { any = { { fact = "a" } } } }) do
      finds(6, none, function(rows) rows[6].need = need or nil end)
    end
  end)

  -- feats:38-39: "No login, streak, timer ... No feat counts played hours, idle or watched hours, logins or consecutive days."
  T.it("finds a fact about time, wherever it stands", function()
    -- One word of the list each.
    for _, fact in ipairs({ "hourOfFishing", "hoursOnline", "minuteMarks", "minutesHere", "secondsAway", "fishedDay", "daysFished", "playTime",
      "playtime", "playedTurns", "idleCatches", "watchedMotes", "login_count", "logins", "logInCount", "logIns", "whenLoggedIn", "longestStreak",
      "nightsInARow", "catches_in_a_row", "consecutiveCatches",
      "session", "sessionsSeen", "firstLogon", "totalLogons" }) do
      finds(6, "its fact " .. fact .. " is about time", function(rows) rows[6].need = { fact = fact, atLeast = 5 } end)
    end
    finds(2, "its fact logins is about time", function(rows) rows[2].need.every = "logins" end)
    finds(3, "its fact logins is about time", function(rows) rows[3].need.any[2].fact = "logins" end)
    local rows = good()
    for _, fact in ipairs({ "legendsDisplayed", "innZones", "arrowsInRowboat", "holidays", "nightNotes", "visitorsLog",
      "catalogInns", "lifetimeCatches" }) do
      rows[1].need.fact = fact
      T.deepEq(Feats.check(rows), {}, fact)
    end
  end)
end)

-- living-barrel.md section 7: a repair grants nothing, and what is gone reads as never there.
T.describe("The repair of the saved Feats", function()
  local function played()
    local state = Feats.newState()
    Feats.evaluate(state, worth(50, 10), { a = 1, b = 1 }, now())
    Feats.view(state, 1)
    Feats.viewMilestones(state)
    for id = 11, 13 do Feats.pin(state, id) end
    state.earned[1].r, state.earned[2].s = true, true
    state.featured, state.crit, state.crest = { 1, 2 }, { [31] = { [2] = true, winter = true } }, 236573
    state.later = { "kept" }
    return state
  end

  T.it("leaves a sound save as it is", function()
    for _, make in ipairs({ Feats.newState, played }) do
      local state = make()
      T.deepEq(Feats.repair(state), {})
      T.deepEq(state, make())
    end
  end)

  -- damage: what happens to the save. mended: what the repair changes in a sound one.
  local function mends(name, damage, mended, notes)
    local state, expected = played(), played()
    damage(state)
    mended(expected)
    local got = Feats.repair(state)
    T.deepEq(state, expected, name)
    T.eq(#got, notes or 1, name .. ": " .. table.concat(got, " | "))
    T.deepEq(Feats.repair(state), {}, name .. ": the second time")
  end

  T.it("puts an empty table for one that is lost", function()
    for _, field in ipairs({ "earned", "crit", "milestones", "track", "featured" }) do
      for _, value in ipairs({ "x", 7, false }) do
        mends(field, function(s) s[field] = value or nil end, function(s) s[field] = {} end)
      end
    end
    mends("seen", function(s) s.seen = 5 end, function(s) s.seen = { feats = {}, milestone = 0 } end)
    mends("seen.feats", function(s) s.seen.feats = nil end, function(s) s.seen.feats = {} end)
    mends("v", function(s) s.v = "x" end, function(s) s.v = 1 end)
    mends("crest", function(s) s.crest = {} end, function(s) s.crest = nil end)
  end)

  T.it("keeps a Feat whose record is damaged, so that it never pays again", function()
    mends("a mark for a record", function(s) s.earned[1] = true end, function(s) s.earned[1] = { d = 0 } end)
    mends("the day", function(s) s.earned[1].d = -4 end, function(s) s.earned[1].d = 0 end)
    mends("no day", function(s) s.earned[1].d = nil end, function(s) s.earned[1].d = 0 end)
    mends("a day too large", function(s) s.earned[1].d = 2 ^ 53 end, function(s) s.earned[1].d = 0 end)
    mends("the credit", function(s) s.earned[1].r = false end, function(s) s.earned[1].r = nil end)
    mends("the old captures", function(s) s.earned[1].s = 1 end, function(s) s.earned[1].s = nil end)
    local state = played()
    state.earned[1], state.milestones[1] = "x", 0 / 0
    Feats.repair(state)
    T.deepEq(Feats.evaluate(state, worth(50, 10), { a = 1, b = 1 }, now()), { earned = {}, xp = 0, banked = 0, milestones = {} })
  end)

  T.it("drops what is no Feat, no point milestone and no mark", function()
    mends("earned", function(s) s.earned.one, s.earned[2.5], s.earned[0] = {}, {}, {} end, function() end, 3)
    mends("not earned", function(s) s.earned[9] = false end, function() end)
    mends("milestones", function(s) s.milestones.top, s.milestones[-1] = 4, 4 end, function() end, 2)
    mends("not crossed", function(s) s.milestones[3] = false end, function() end)
    mends("a day", function(s) s.milestones[2] = "x" end, function(s) s.milestones[2] = 0 end)
    mends("seen.feats", function(s) s.seen.feats.x, s.seen.feats[2] = true, 1 end, function() end, 2)
    mends("seen.milestone", function(s) s.seen.milestone = 1.5 end, function(s) s.seen.milestone = 0 end)
    mends("crit", function(s) s.crit[30] = 3 end, function() end)
    mends("crit's marks", function(s) s.crit[31][5] = "x" end, function() end)
  end)

  T.it("keeps up to three pins that can be true, in their order", function()
    mends("twice", function(s) s.track = { 12, 12, 13 } end, function(s) s.track = { 12, 13 } end)
    mends("four", function(s) s.track[4] = 14 end, function() end)
    mends("a gap", function(s) s.track[1] = nil end, function(s) s.track = { 12, 13 } end)
    mends("no Feat", function(s) s.track[2] = "x" end, function(s) s.track = { 11, 13 } end)
    mends("an earned one", function(s) s.track[2] = 1 end, function(s) s.track = { 11, 13 } end)
    mends("beside the list", function(s) s.track.x = 12 end, function() end)
    mends("featured", function(s) s.featured = { 2, 2, false, 1 } end, function(s) s.featured = { 2 } end)
  end)
end)
