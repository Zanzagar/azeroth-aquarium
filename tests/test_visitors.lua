-- Sim/Visitors.lua and Data/Visitors.lua: creatures that drop by, their log, and the Lurker
-- (docs/design/brief.md#decided-brief-2026-12-01; the rules are docs/design/gdd.md:209, :240, :242, :477 and :541-543).
-- Evidence tier: stub-verified. Pure arithmetic held against the documents; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local function load()
  local ns = {}
  for _, file in ipairs({ "Core/Util.lua", "Sim/Rolls.lua", "Sim/Talents.lua", "Sim/Visitors.lua", "Data/Constants.lua",
    "Data/Talents.lua", "Data/Companions.lua", "Data/Bodies.lua", "Data/Pages.lua", "Data/Catalog.lua", "Data/Decor.lua",
    "Data/Visitors.lua" }) do
    assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
  end
  return ns
end
local ns = load()
local Visitors = ns.Visitors

local MIN, HOUR = 60, 3600
local SEED = 2718281828 -- a made-up account seed

-- What a caller passes in, with any field changed.
local function ctx(changes)
  local c = { level = 8, chamber = "brook", rung = 6, seed = SEED }
  for field, value in pairs(changes or {}) do c[field] = value end
  return c
end

-- What ns.Talents.effects gives for these ranks, once every rung has shipped.
local function talents(ranks) return ns.Talents.effects(ranks, 7) end

-- An aquarium that calls step as its caller does, and keeps what comes out. A piece that a visitor leaves becomes the player's.
local function aquarium(changes)
  local a = { ctx = ctx(changes), state = Visitors.newState(), came = {}, left = {}, xp = 0, glimmer = 0 }
  local steps = 0
  function a.step(seconds)
    steps = steps + 1
    if steps > 20000 then error("nobody comes") end -- a test that waits for somebody fails instead of hanging
    local events = Visitors.step(a.state, seconds, a.ctx)
    for _, event in ipairs(events) do
      local list = a[event.kind]
      list[#list + 1] = event
      a.xp = a.xp + (event.xp or 0)
      a.glimmer = a.glimmer + (event.gift and event.gift.glimmer or 0)
      for i, piece in ipairs(event.gift and event.gift.piece and a.ctx.pieces or {}) do
        if piece == event.gift.piece then table.remove(a.ctx.pieces, i) break end
      end
    end
    return events
  end
  return a
end

-- 2,000 hours in steps of 10 minutes, played once for all the tests that look at them.
local long
local function longRun()
  if not long then
    long = aquarium()
    for _ = 1, 12000 do long.step(10 * MIN) end
  end
  return long
end

-- Tables with rows of these tags beside the real ones, with display IDs that no creature has.
local function tablesWith(tags)
  local other = load()
  for i, tag in ipairs(tags) do
    local row = { id = tag, display = 990000 + i, tag = tag, weight = 4, themes = {}, unlock = { rung = 6 } }
    other.VisitorsData.rows[#other.VisitorsData.rows + 1], other.VisitorsData.byID[row.id] = row, row
  end
  return other
end

T.describe("The first visitor", function()
  T.it("comes at Keeper 8 after exactly 20 played minutes, and never at Keeper 7", function()
    local young = Visitors.newState()
    T.deepEq(Visitors.step(young, 100 * HOUR, ctx({ level = 7 })), {})
    T.eq(Visitors.present(young, "brook"), nil)

    local state = Visitors.newState()
    T.deepEq(Visitors.step(state, 20 * MIN - 1, ctx()), {})
    T.eq(Visitors.present(state, "brook"), nil)
    local events = Visitors.step(state, 1, ctx())
    T.eq(#events, 1)
    T.eq(events[1].kind, "came")
    T.eq(events[1].chamber, "brook")
    T.eq(Visitors.present(state, "brook"), events[1].id)
    T.truthy(ns.VisitorsData.byID[events[1].id])
  end)
end)

T.describe("The table", function()
  local function line(path, n)
    local file, found = assert(io.open(path)), nil
    for text in file:lines() do
      n = n - 1
      if n == 0 then found = text break end
    end
    file:close()
    return found
  end

  T.it("has the creatures that the design names, each with the display of its source", function()
    local want = { bronzeCrab = 342, sapphireCrab = 979, makrura = 1246, siren = 4980, frog = 1924, threshadon = 2836, hydra = 10898,
      naga = 4763, hammerhead = 12198, lurker = 143835, seaSnake = "held", gilgoblin = "held" }
    local got = {}
    for _, row in ipairs(ns.VisitorsData.rows) do
      T.eq(got[row.id], nil, row.id .. " is there twice")
      T.eq(ns.VisitorsData.byID[row.id], row)
      got[row.id] = row.held and "held" or row.display
      local path, n = row.src:match("^(docs/[%w%-/]+%.md):(%d+)$")
      local text = line(path, tonumber(n))
      if row.held then
        T.eq(row.display, nil, row.id .. " has a display, so it need not be held")
        T.truthy(text:find("%*%*Visitors%*%*"), row.id .. " cites " .. row.src)
      else
        T.truthy(text:find("%f[%d]" .. row.display .. "%f[%D]"), row.id .. " cites " .. row.src)
      end
    end
    T.deepEq(got, want)
  end)

  T.it("gives each display one role: no companion and no fish wears a visitor's", function()
    local taken = {}
    for _, companion in ipairs(ns.CompanionsData.list) do taken[companion.display or 0] = companion.id end
    for item, body in pairs(ns.Bodies) do taken[body.display or 0] = item end
    for _, row in ipairs(ns.VisitorsData.rows) do
      if row.display then
        T.eq(taken[row.display], nil, row.id)
        taken[row.display] = row.id
      end
    end
  end)

  T.it("uses the tags, zones and relics that the rest of the addon knows", function()
    local tags, relics, base = {}, {}, 0
    for _, tag in ipairs(ns.K.K30.sources) do tags[tag] = true end
    for _, set in ipairs(ns.DecorData.sets) do relics[set.id] = set.source == "relic" or nil end
    for _, row in ipairs(ns.VisitorsData.rows) do
      T.truthy(tags[row.tag], row.id)
      T.truthy(row.weight > 0, row.id)
      for theme in pairs(row.themes) do T.truthy(ns.Pages.byID[theme] or relics[theme], row.id .. " likes " .. theme) end
      if row.unlock.relic then T.truthy(relics[row.unlock.relic], row.id) end
      if row.tag == "base" and not row.held then base = base + 1 end
    end
    T.eq(base, 8)
  end)

  T.it("makes three of them rare, and gives each its unlock", function()
    local function rowOf(id) return ns.VisitorsData.byID[id] end
    for _, id in ipairs({ "threshadon", "hydra", "hammerhead" }) do T.truthy(rowOf(id).weight < rowOf("frog").weight, id) end
    T.eq(rowOf("naga").weight, rowOf("frog").weight)
    T.deepEq(rowOf("frog").unlock, { rung = 6 })
    T.deepEq(rowOf("naga").unlock, { rung = 7, relic = "blackfathom" })
    T.deepEq(rowOf("hammerhead").unlock, { rung = 6, feats = 900 })
    T.deepEq(rowOf("lurker").unlock, { rung = 6, optIn = true })
    T.eq(rowOf("hammerhead").tag, "Feats")
    T.eq(rowOf("lurker").tag, "Lurker")
  end)
end)

T.describe("A visit", function()
  -- Seconds from each arrival to the end of that visit, as present tells them on arrival, and the visits seen to their end.
  local function stays(count, ranks)
    local a, seen = aquarium({ talents = talents({ openHouse = ranks }) }), {}
    while #seen < count do
      while #a.came == #seen do a.step(20 * MIN) end
      local id, left = Visitors.present(a.state, "brook")
      T.eq(id, a.came[#a.came].id)
      seen[#seen + 1] = left
      a.step(left - 1)
      T.eq(Visitors.present(a.state, "brook"), id)
      T.eq(select(2, Visitors.present(a.state, "brook")), 1)
      T.eq(#a.left, #seen - 1)
      local events = a.step(1)
      T.eq(events[1].kind, "left")
      T.eq(events[1].chamber, "brook")
      T.eq(events[1].id, id)
      -- To the next roll, so that every roll is met at its own second.
      a.step((-a.state.visitRoll.wait) % (20 * MIN))
    end
    table.sort(seen)
    return seen
  end

  T.it("lasts from 30 to 60 minutes, and 10 longer for each rank of Open House", function()
    for ranks = 0, 2 do
      local seen = stays(150, ranks)
      local least, most = (30 + 10 * ranks) * MIN, (60 + 10 * ranks) * MIN
      T.truthy(seen[1] >= least and seen[1] < least + MIN, "shortest: " .. seen[1])
      T.truthy(seen[150] <= most and seen[150] > most - MIN, "longest: " .. seen[150])
      T.near(seen[75], (least + most) / 2, 3 * MIN, "the middle one")
    end
  end)

  T.it("blocks every roll until it is over: the next visitor comes at the first roll after that", function()
    local a = aquarium()
    for _ = 1, 40 do
      while not Visitors.present(a.state, "brook") do a.step(20 * MIN) end
      local n, _, left = #a.came, Visitors.present(a.state, "brook")
      local rolls = math.floor((left - 1) / (20 * MIN)) -- those that find it there
      T.eq(rolls == 1 or rolls == 2, true)
      a.step(rolls * 20 * MIN)
      T.eq(#a.came, n)
      a.step(20 * MIN)
      T.eq(#a.came, n + 1)
      T.eq(#a.left, n)
    end
  end)
end)

T.describe("Who comes", function()
  -- The share of the visits that each row has over 300 hours, some 330 visits, or over so many.
  local function shares(changes, tables, hours)
    local kept = ns
    if tables then ns, Visitors = tables, tables.Visitors end
    local a = aquarium(changes)
    a.step((hours or 300) * HOUR)
    ns, Visitors = kept, kept.Visitors
    local share = {}
    for _, event in ipairs(a.came) do share[event.id] = (share[event.id] or 0) + 1 / #a.came end
    return share
  end

  -- Weights as Data/Visitors.lua has them: 4 for a common one, 1 for a rare one, three times that in its theme.
  local function near(share, want)
    local total = 0
    for _, weight in pairs(want) do total = total + weight end
    for id, weight in pairs(want) do
      T.near(share[id] or 0, weight / total, 0.07, id)
      T.truthy(share[id], id .. " never came")
    end
    for id in pairs(share) do T.truthy(want[id], id .. " came") end
  end

  local BASE = { bronzeCrab = 4, sapphireCrab = 4, makrura = 4, siren = 4, frog = 4, threshadon = 1, hydra = 1 }
  local function with(changes)
    local want = {}
    for id, weight in pairs(BASE) do want[id] = weight end
    for id, weight in pairs(changes) do want[id] = weight end
    return want
  end

  T.it("is each unlocked row by its weight, the two rare ones seldom", function()
    near(shares(), BASE)
  end)

  T.it("is likelier in a chamber with its theme", function()
    near(shares({ theme = "westfall" }), with({ bronzeCrab = 12 }))
    near(shares({ theme = "blackfathom" }), with({ threshadon = 3 }))
  end)

  T.it("is likelier beside a piece of its theme's set too, and no more than that beside both", function()
    local wreck = { { id = 200829, x = 0, y = 0, layer = 0 }, { id = 999999, x = 0, y = 0, layer = 0 }, { id = 190677, x = 1, y = 2, layer = 0 } }
    near(shares({ decor = wreck }), with({ bronzeCrab = 12 }))
    near(shares({ decor = wreck, theme = "westfall" }), with({ bronzeCrab = 12 }))
  end)

  T.it("is the naga only with its relic, once relics have shipped", function()
    near(shares({ rung = 7, relics = { blackfathom = true } }), with({ naga = 4 }))
    T.eq(shares({ rung = 7, relics = { deadmines = true } }, nil, 60).naga, nil)
    T.eq(shares({ rung = 6, relics = { blackfathom = true } }, nil, 60).naga, nil)
  end)

  T.it("is the hammerhead only from 900 Feat points on", function()
    near(shares({ feats = 900 }), with({ hammerhead = 1 }))
    T.eq(shares({ feats = 899 }, nil, 100).hammerhead, nil)
  end)

  -- A milestone that was crossed is never revoked (docs/design/feats.md:281), so an update may ask for more points later.
  T.it("is still the hammerhead for a player whose points no longer reach", function()
    local state = Visitors.newState()
    state.visitors.hammerhead = 1
    Visitors.step(state, 300 * HOUR, ctx({ feats = 895 }))
    T.truthy(state.visitors.hammerhead > 5, state.visitors.hammerhead)
  end)

  T.it("is the Lurker only for a player who switched it on", function()
    near(shares({ optIn = true }), with({ lurker = 4 }))
  end)

  T.it("is nobody before the rung of the visitors", function()
    local state = Visitors.newState()
    T.deepEq(Visitors.step(state, 20 * HOUR, ctx({ rung = 5 })), {})
    T.eq(#Visitors.step(state, 20 * MIN, ctx()), 1)
  end)

  T.it("is never a night row or one that is held, whatever its weight", function()
    local other = load()
    for i, row in ipairs({ { tag = "night" }, { tag = "base", held = true }, { tag = "holiday" } }) do
      row.id, row.display, row.weight, row.themes, row.unlock = "test" .. i, 990000 + i, 4, {}, { rung = 6 }
      other.VisitorsData.rows[#other.VisitorsData.rows + 1], other.VisitorsData.byID[row.id] = row, row
    end
    near(shares(nil, other), with({ test3 = 4 }))
  end)
end)

T.describe("How often they come", function()
  -- Worked out by hand from K30, for a stay of 30 to 60 minutes with every length as likely. Without extra rolls a stay of up to 40
  -- minutes frees the roll at 40, any other the one at 60: 53.3 minutes a visit on average.
  local function perHour(changes, hours)
    local a = aquarium(changes)
    for _ = 1, hours * 6 do a.step(10 * MIN) end
    return #a.came / hours
  end

  T.it("is 1.125 visits an hour, and 1.2 with the tide spirit in a slot", function()
    T.near(#longRun().came / 2000, 1.125, 1.125 * 0.03)
    T.near(perHour({ tideSpirit = true }, 600), 1.2, 1.2 * 0.03)
  end)

  T.it("is less with Open House, whose longer stays block more rolls", function()
    -- 50 to 80 minutes: a third of the stays free the roll at 60, the others the one at 80. So 73.3 minutes a visit.
    T.near(perHour({ talents = talents({ openHouse = 2 }) }, 600), 0.818, 0.818 * 0.03)
  end)

  -- One cycle for every fifth second of a stay from 30 to 60 minutes: the share of them after which the next visitor has come
  -- within so many minutes of the last one's arrival.
  local function followed(minutes, ranks, spirit)
    local n, cycles, c = 0, 0, ctx({ talents = talents({ welcomingWaters = ranks }), tideSpirit = spirit })
    for stay = 30 * MIN, 60 * MIN, 5 do
      c.seed, cycles = stay, cycles + 1
      -- A save in which that visitor has just come with the first 20-minute roll.
      local save = { visit = { brook = { id = "frog", till = 20 * MIN + stay, clicks = 0 } }, visitRoll = { n = 1, wait = 0 }, visitors = {} }
      for _, event in ipairs(Visitors.step(save, minutes * MIN, c)) do
        if event.kind == "came" then n = n + 1 break end
      end
    end
    return n / cycles
  end

  T.it("is never less for a rank of Welcoming Waters: each adds a tenth of the rolls between two others", function()
    -- A third of the stays end between minutes 40 and 50, where only an added roll finds the chamber empty before minute 60.
    T.near(followed(50, 0), 1 / 3, 0.003)
    T.near(followed(50, 1), 1 / 3 + 0.1 / 3, 0.016)
    T.near(followed(50, 2), 1 / 3 + 0.2 / 3, 0.016)
  end)

  T.it("is never less for a rank beside the spirit: that roll is certain then, and a rank adds another", function()
    -- A sixth of the stays end between minutes 40 and 45.
    T.near(followed(45, 0, true), 1 / 3, 0.003)
    T.near(followed(45, 1, true), 1 / 3 + 0.2 / 6, 0.016)
    T.near(followed(45, 2, true), 1 / 3 + 0.4 / 6, 0.016)
    T.near(followed(50, 0, true), 2 / 3, 0.003)
  end)
end)

T.describe("A first visit", function()
  T.it("is logged and pays 25 XP, once for each creature", function()
    local a, seen, different = aquarium(), {}, 0
    a.step(100 * HOUR)
    for _, event in ipairs(a.came) do
      T.eq(event.first, not seen[event.id], event.id)
      T.eq(event.xp, seen[event.id] and 0 or 25, event.id)
      if not seen[event.id] then different = different + 1 end
      seen[event.id] = (seen[event.id] or 0) + 1
    end
    T.deepEq(a.state.visitors, seen)
    T.eq(different, 7)
    T.eq(a.xp, 7 * 25)
  end)

  T.it("of a holiday, a likeness or a sighted rare is logged without XP", function()
    local other = tablesWith({ "holiday", "likeness", "sighting", "relic" })
    local state, xp = other.Visitors.newState(), {}
    for _, event in ipairs(other.Visitors.step(state, 100 * HOUR, ctx())) do
      if event.first then xp[event.id] = event.xp end
    end
    T.deepEq({ xp.holiday, xp.likeness, xp.sighting, xp.relic, xp.frog }, { 0, 0, 0, 25, 25 })
    T.truthy(state.visitors.holiday > 0)
  end)
end)

T.describe("The log", function()
  local function log(visitors, rung, tables)
    return (tables or ns).Visitors.log({ visit = {}, visitRoll = { n = 0, wait = 0 }, visitors = visitors }, rung)
  end
  local function first(n)
    local visitors = {}
    for i, id in ipairs({ "bronzeCrab", "sapphireCrab", "makrura", "siren", "frog", "threshadon", "hydra", "naga", "hammerhead", "lurker" }) do
      visitors[id] = i <= n and i or nil
    end
    return visitors
  end

  T.it("counts the visitors met, and those of the base roster that has shipped", function()
    T.deepEq(log({}, 6), { met = 0, base = 0, total = 7, stage = { false, false, false } })
    T.deepEq(log(first(4), 6), { met = 4, base = 4, total = 7, stage = { false, false, false } })
    T.deepEq(log({}, 7).total, 8)
    T.deepEq(log({}, 5), { met = 0, base = 0, total = 0, stage = { false, false, false } })
  end)

  T.it("reaches its steps at 5, at 10 and at the whole base roster, which comes before the 10", function()
    T.deepEq(log(first(5), 6).stage, { true, false, false })
    T.deepEq(log(first(7), 6).stage, { true, false, true })
    T.deepEq(log(first(7), 7).stage, { true, false, false }) -- the naga has joined the roster
    T.deepEq(log(first(8), 7).stage, { true, false, true })
    -- Eight met, but not all eight of the roster.
    T.deepEq(log({ bronzeCrab = 1, sapphireCrab = 1, makrura = 1, siren = 1, frog = 1, threshadon = 1, hammerhead = 1, lurker = 1 }, 7).stage,
      { true, false, false })
    T.deepEq(log(first(9), 7), { met = 9, base = 8, total = 8, stage = { true, false, true } })
    T.deepEq(log(first(10), 7), { met = 10, base = 8, total = 8, stage = { true, true, true } })
  end)

  T.it("asks neither the hammerhead nor the Lurker for the base roster", function()
    T.eq(log({ hammerhead = 1, lurker = 3 }, 7).base, 0)
    T.eq(log({ hammerhead = 1, lurker = 3 }, 7).met, 2)
  end)

  T.it("leaves holidays, the night and what this version does not know out of its steps", function()
    local other = tablesWith({ "holiday", "night", "relic" })
    T.eq(log({ holiday = 1, night = 1, relic = 1, fromALaterVersion = 2, frog = 1 }, 7, other).met, 2)
  end)
end)

T.describe("A gift", function()
  T.it("is left by one visitor in three: 20 to 100 Glimmer, 22.5 an hour in all", function()
    local a, gifts, least, most = longRun(), 0, 1000, 0
    for _, event in ipairs(a.left) do
      if event.gift then
        T.deepEq(event.gift, { glimmer = event.gift.glimmer })
        T.eq(event.gift.glimmer, math.floor(event.gift.glimmer))
        gifts, least, most = gifts + 1, math.min(least, event.gift.glimmer), math.max(most, event.gift.glimmer)
      end
    end
    T.near(gifts / #a.left, 1 / 3, 0.02)
    T.truthy(least >= 20 and least < 23 and most <= 100 and most > 97, least .. " to " .. most)
    T.near(a.glimmer / 2000, 22.5, 1.2)
  end)

  T.it("is one time in four a piece of decor that the player does not have, while there is one", function()
    local pieces, got, glimmer = {}, {}, 0
    for i = 1, 60 do pieces[i] = 990000 + i end
    local a = aquarium({ pieces = pieces })
    a.step(400 * HOUR)
    for _, event in ipairs(a.left) do
      if event.gift and event.gift.piece then
        T.deepEq(event.gift, { piece = event.gift.piece })
        T.eq(got[event.gift.piece], nil, "a piece came twice")
        got[event.gift.piece], got[#got + 1] = true, event.gift.piece
      elseif event.gift then
        glimmer = glimmer + 1
      end
    end
    T.near(#got / (#got + glimmer), 1 / 4, 0.08)
    T.eq(#a.ctx.pieces, 60 - #got)
    table.sort(got)
    T.truthy(got[1] <= 990010 and got[#got] > 990050, "from all of the list")
  end)

  T.it("is Glimmer again once there is no piece left", function()
    local a = aquarium({ pieces = { 990001, "icon:990002" } })
    a.step(300 * HOUR)
    local pieces, after = {}, 0
    for _, event in ipairs(a.left) do
      if event.gift and event.gift.piece then pieces[#pieces + 1] = tostring(event.gift.piece) end
      if event.gift and #pieces == 2 and event.gift.glimmer then after = after + 1 end
    end
    table.sort(pieces)
    T.deepEq(pieces, { "990001", "icon:990002" })
    T.truthy(after > 50, "gifts after the last piece: " .. after)
  end)
end)

T.describe("The Lurker", function()
  -- An aquarium in which it has just come.
  local function lurking(a)
    a = a or aquarium({ optIn = true })
    repeat a.step(20 * MIN - a.state.visitRoll.wait) until Visitors.present(a.state, "brook") == "lurker"
    return a
  end
  local function clicks(a, n)
    for _ = 1, n - 1 do T.eq(Visitors.click(a.state, "brook", a.ctx), nil, "an early click") end
    return Visitors.click(a.state, "brook", a.ctx)
  end

  T.it("circles for 60 seconds, however long Open House lets others stay, and leaves nothing", function()
    local a = aquarium({ optIn = true, talents = talents({ openHouse = 2 }) })
    for _ = 1, 12 do
      lurking(a)
      T.eq(select(2, Visitors.present(a.state, "brook")), 60)
      T.deepEq(a.step(59), {})
      T.eq(Visitors.present(a.state, "brook"), "lurker")
      T.deepEq(a.step(1), { { kind = "left", chamber = "brook", id = "lurker" } })
      T.eq(Visitors.present(a.state, "brook"), nil)
    end
  end)

  T.it("pays its purse at the fifth click, once, and is gone", function()
    local a = lurking()
    T.eq(clicks(a, 4), nil)
    T.eq(select(3, Visitors.present(a.state, "brook")), 4)
    T.deepEq(a.step(59), {})
    local purse = clicks(a, 1)
    T.truthy(purse >= 20 and purse <= 100 and purse == math.floor(purse), purse)
    T.eq(Visitors.present(a.state, "brook"), nil)
    T.eq(clicks(a, 5), nil)
    T.deepEq(a.step(1), {})
  end)

  T.it("pays nothing for a fifth click after its 60 seconds", function()
    local a = lurking()
    clicks(a, 4)
    a.step(60)
    T.eq(clicks(a, 1), nil)
  end)

  T.it("has a purse of 20 to 100, and 25 % more for each rank of Lurker Warden", function()
    local least, most, sum = 1000, 0, 0
    for seed = 1, 150 do
      local function purse(ranks)
        local save = { visit = { brook = { id = "lurker", till = 21 * MIN, clicks = 4 } }, visitRoll = { n = 1, wait = 0 }, visitors = {} }
        return Visitors.click(save, "brook", { seed = seed, talents = talents({ lurkerWarden = ranks }) })
      end
      local plain = purse(0)
      least, most, sum = math.min(least, plain), math.max(most, plain), sum + plain
      T.near(purse(1), plain * 1.25, 0.5)
      T.near(purse(2), plain * 1.5, 0.5)
      T.eq(purse(1) % 1 + purse(2) % 1, 0, "whole Glimmer")
    end
    T.truthy(least >= 20 and least < 23 and most <= 100 and most > 97, least .. " to " .. most)
    T.near(sum / 150, 60, 5)
  end)

  T.it("is the only one that a click drives off", function()
    local a = aquarium()
    a.step(20 * MIN)
    local id = Visitors.present(a.state, "brook")
    T.eq(clicks(a, 20), nil)
    T.eq(Visitors.present(a.state, "brook"), id)
    T.eq(Visitors.click(a.state, "saltreach", a.ctx), nil)
  end)

  T.it("is logged and pays XP the first time, as other visitors do", function()
    local a = lurking()
    local event = a.came[#a.came]
    T.deepEq(event, { kind = "came", chamber = "brook", id = "lurker", first = true, xp = 25 })
    T.eq(a.state.visitors.lurker, 1)
  end)
end)

T.describe("An invited visitor", function()
  T.it("comes at the next 20-minute roll, and pays its first visit then", function()
    local a = aquarium()
    T.eq(Visitors.invite(a.state, "hammerhead"), true)
    T.eq(Visitors.log(a.state, 6).met, 1) -- its entry appears at once (docs/design/feats.md:307)
    T.eq(Visitors.log(a.state, 6).base, 0)
    a.step(20 * MIN)
    T.deepEq(a.came, { { kind = "came", chamber = "brook", id = "hammerhead", first = true, xp = 25 } })
    T.eq(a.state.visitors.hammerhead, 1)
  end)

  -- The naga of a player without its relic: only an invitation brings it.
  T.it("comes once, waits while another is there, and takes the place of a roll instead of adding one", function()
    local a, b = aquarium({ rung = 7 }), aquarium({ rung = 7 })
    a.step(20 * MIN) b.step(20 * MIN)
    Visitors.invite(a.state, "naga")
    a.step(20 * HOUR) b.step(20 * HOUR)
    T.eq(a.came[2].id, "naga")
    T.eq(#a.came, #b.came)
    for i, event in ipairs(b.came) do
      T.truthy(event.id ~= "naga")
      if i ~= 2 then T.eq(a.came[i].id, event.id) end
    end
  end)

  T.it("is asked in twice to no effect, and not again once it has come", function()
    local a = aquarium({ rung = 7 })
    T.eq(Visitors.invite(a.state, "naga"), true)
    T.eq(Visitors.invite(a.state, "naga"), false)
    a.step(20 * MIN)
    T.eq(Visitors.invite(a.state, "naga"), false)
    a.step(10 * HOUR)
    T.eq(a.state.visitors.naga, 1)
  end)

  T.it("waits for the rung that ships it", function()
    local a = aquarium({ rung = 6 })
    Visitors.invite(a.state, "naga")
    a.step(10 * HOUR)
    T.eq(a.state.visitors.naga, 0)
    a.ctx.rung = 7
    a.step(2 * HOUR)
    T.eq(a.state.visitors.naga, 1)
  end)

  T.it("comes one a roll when there are two", function()
    local a = aquarium({ rung = 7 })
    Visitors.invite(a.state, "naga")
    Visitors.invite(a.state, "hammerhead")
    a.step(2 * HOUR)
    T.deepEq({ a.came[1].id, a.came[2].id }, { "naga", "hammerhead" })
  end)

  T.it("is never the Lurker, one of the night, one that is held or one that nobody knows", function()
    local other = tablesWith({ "night" })
    local state = other.Visitors.newState()
    for _, id in ipairs({ "lurker", "night", "seaSnake", "nobody" }) do T.eq(other.Visitors.invite(state, id), false, id) end
    T.deepEq(state, other.Visitors.newState())
    -- Nor does an entry that says so bring one of them.
    state.visitors = { lurker = 0, night = 0, seaSnake = 0, nobody = 0 }
    for _, event in ipairs(other.Visitors.step(state, 20 * HOUR, ctx())) do T.truthy(ns.VisitorsData.byID[event.id].tag == "base", event.id) end
    T.deepEq({ state.visitors.lurker, state.visitors.night, state.visitors.seaSnake, state.visitors.nobody }, { 0, 0, 0, 0 })
  end)
end)

T.describe("Time", function()
  local EVERYTHING = { level = 50, rung = 7, optIn = true, feats = 900, relics = { blackfathom = true }, theme = "darkshore",
    tideSpirit = true, talents = talents({ welcomingWaters = 2, openHouse = 1, lurkerWarden = 2 }) }

  T.it("passes the same in one step of three hours and in 180 of a minute", function()
    for seed = 1, 6 do
      local runs = {}
      for i, parts in ipairs({ 1, 180, 7 }) do
        local a = aquarium(EVERYTHING)
        a.ctx.seed, a.ctx.pieces = seed, { 990001, 990002, 990003 }
        a.step(12 * HOUR) -- in the middle of things
        for _ = 1, parts do a.step(math.floor(3 * HOUR / parts)) end
        a.step(3 * HOUR - parts * math.floor(3 * HOUR / parts))
        runs[i] = { a.state, a.came, a.left, a.xp, a.glimmer, a.ctx.pieces }
      end
      T.deepEq(runs[2], runs[1])
      T.deepEq(runs[3], runs[1])
    end
  end)

  T.it("stands still below Keeper 8 and in a step of no seconds", function()
    local state = Visitors.newState()
    Visitors.step(state, 5 * HOUR, ctx({ level = 7 }))
    T.deepEq(Visitors.step(state, 0, ctx()), {})
    T.deepEq(state, Visitors.newState())
    T.eq(#Visitors.step(state, 20 * MIN - 1, ctx()), 0)
    T.eq(#Visitors.step(state, 1, ctx()), 1)
    T.eq(#Visitors.step(state, 0, ctx()), 0)
  end)

  T.it("gives the save whole numbers alone, and only its three fields", function()
    local a = aquarium(EVERYTHING)
    a.step(50 * HOUR + 777)
    T.deepEq({ a.state.visitRoll.n, a.state.visitRoll.wait }, { 150, 777 })
    local function check(t, path)
      for key, value in pairs(t) do
        if type(value) == "table" then check(value, path .. "." .. key)
        elseif type(value) == "number" then T.eq(value, math.floor(value), path .. "." .. key)
        else T.eq(type(value), "string", path .. "." .. key) end
      end
    end
    check(a.state, "state")
    for key in pairs(a.state) do T.truthy(key == "visit" or key == "visitRoll" or key == "visitors", key) end
    for _, visit in pairs(a.state.visit) do
      for key in pairs(visit) do T.truthy(key == "id" or key == "till" or key == "clicks", key) end
    end
  end)
end)

T.describe("Several chambers", function()
  T.it("have a visitor each: rolls are for the one on view, and the others' visitors stay their time", function()
    local a = aquarium()
    a.step(20 * MIN)
    local id, left = Visitors.present(a.state, "brook")
    a.ctx.chamber = "saltreach"
    a.step(20 * MIN)
    T.eq(#a.came, 2)
    T.eq(a.came[2].chamber, "saltreach")
    T.eq(Visitors.present(a.state, "saltreach"), a.came[2].id)
    T.eq(select(2, Visitors.present(a.state, "brook")), left - 20 * MIN)
    a.ctx.chamber = "grotto"
    a.step(left - 20 * MIN)
    T.eq(a.left[1].chamber, "brook")
    T.eq(a.left[1].id, id)
    T.eq(Visitors.present(a.state, "brook"), nil)
    T.eq(Visitors.present(a.state, "saltreach"), a.came[2].id)
  end)

  T.it("tell of those who leave in the order of time, and of the same second by the chamber's id", function()
    local function save()
      local visit = {}
      for chamber, till in pairs({ wildwater = 1300, brook = 1290, court = 1290, grotto = 1250, saltreach = 1290 }) do
        visit[chamber] = { id = "frog", till = till, clicks = 0 }
      end
      return { visit = visit, visitRoll = { n = 1, wait = 0 }, visitors = { frog = 5 } }
    end
    local order = {}
    for i, event in ipairs(Visitors.step(save(), 100, ctx())) do order[i] = event.chamber end
    T.deepEq(order, { "grotto", "brook", "court", "saltreach", "wildwater" })
  end)
end)

T.describe("The rolls", function()
  -- Who comes and goes in six hours, each with the second and what it leaves: "7200 bronzeCrab, 9942 -bronzeCrab+71".
  local function timeline(changes)
    local a, out, till = aquarium(changes), {}, nil
    for at = 5 * MIN, 6 * HOUR, 5 * MIN do
      for _, event in ipairs(a.step(5 * MIN)) do
        if event.kind == "came" then
          out[#out + 1], till = at .. " " .. event.id, at + select(2, Visitors.present(a.state, "brook"))
        else
          local gift = event.gift and "+" .. (event.gift.piece or event.gift.glimmer) or ""
          out[#out + 1] = till .. " -" .. event.id .. gift
        end
      end
    end
    return table.concat(out, ", ")
  end

  -- Worked out apart from the addon, by a Python program written from the documents, the numbers marked [T] and the description
  -- at the top of Sim/Rolls.lua.
  T.it("come from the account and the played time alone, by the hash that every roll uses", function()
    T.eq(timeline(), "1200 sapphireCrab, 3212 -sapphireCrab, 3600 siren, 6105 -siren, 7200 bronzeCrab, 9942 -bronzeCrab+71, "
      .. "10800 bronzeCrab, 13346 -bronzeCrab, 14400 frog, 17650 -frog, 18000 threshadon, 21469 -threshadon, 21600 makrura")
    T.eq(timeline({ seed = 4294967295, theme = "westfall", talents = talents({ welcomingWaters = 2 }) }),
      "1200 bronzeCrab, 3332 -bronzeCrab, 3600 sapphireCrab, 6093 -sapphireCrab, 7200 sapphireCrab, 9183 -sapphireCrab, 9600 frog, "
      .. "12146 -frog+87, 13200 sapphireCrab, 15527 -sapphireCrab+50, 15600 threshadon, 17779 -threshadon, 18000 siren, 20383 -siren, "
      .. "20400 bronzeCrab")
    T.eq(timeline({ seed = 9, level = 50, rung = 7, theme = "blackfathom", relics = { blackfathom = true }, feats = 900, optIn = true,
      tideSpirit = true, talents = talents({ welcomingWaters = 1, openHouse = 1 }), pieces = { 990001, 990002, 990003 } }),
      "300 sapphireCrab, 3927 -sapphireCrab, 4200 naga, 6902 -naga+37, 7200 hydra, 9679 -hydra+32, 10200 hydra, 14247 -hydra, "
      .. "14400 lurker, 14460 -lurker, 15000 siren, 17782 -siren+990003, 18000 bronzeCrab, 20792 -bronzeCrab, 21000 bronzeCrab")
  end)

  T.it("ask for a plain true: a Lurker switched off stays away, and a number is no spirit", function()
    T.eq(timeline({ optIn = false, tideSpirit = false }), timeline())
    T.eq(timeline({ optIn = 1, tideSpirit = 0 }), timeline())
  end)

  T.it("are the same for a purse", function()
    for seed, purse in ipairs({ 53, 47, 82 }) do
      local save = { visit = { brook = { id = "lurker", till = 21 * MIN, clicks = 4 } }, visitRoll = { n = 1, wait = 0 }, visitors = {} }
      T.eq(Visitors.click(save, "brook", { seed = seed }), purse)
    end
  end)
end)

T.describe("A damaged save", function()
  local NOTHING = { visit = {}, visitRoll = { n = 0, wait = 0 }, visitors = {} }
  local function mended(save)
    local notes = Visitors.repair(save)
    T.deepEq(Visitors.repair(save), {}, "a second repair")
    return save, notes
  end

  T.it("is left alone when it is sound, what a later version saved included", function()
    local a = aquarium({ optIn = true })
    a.step(47 * HOUR + 5)
    T.deepEq(Visitors.repair(a.state), {})
    T.deepEq(Visitors.repair(Visitors.newState()), {})
    local later = { visit = { shore = { id = "waterSprite", till = 1500, clicks = 4, act = "sweep" } },
      visitRoll = { n = 1, wait = 0, last = "x" }, visitors = { waterSprite = 2, hammerhead = 0 } }
    local copy = ns.Util.deepCopy(later)
    T.deepEq(Visitors.repair(later), {})
    T.deepEq(later, copy)
    -- And that visitor is a visitor: it is there, no click drives it off, and it leaves when its time is up.
    T.eq(Visitors.present(later, "shore"), "waterSprite")
    T.eq(Visitors.click(later, "shore", ctx()), nil)
    T.eq(#Visitors.step(later, 299, ctx()), 0)
    T.eq(Visitors.step(later, 1, ctx())[1].id, "waterSprite")
    T.eq(later.visitors.waterSprite, 2)
  end)

  T.it("gets back what is missing", function()
    local save, notes = mended({})
    T.deepEq(save, NOTHING)
    T.deepEq(notes, { "visit was damaged: now a new one", "visitRoll was damaged: now a new one", "codex.visitors was damaged: now a new one" })
    save = mended({ visit = 1, visitRoll = "x", visitors = true })
    T.deepEq(save, NOTHING)
  end)

  T.it("loses a visit that nobody can tell the end or the visitor of, without a gift", function()
    for _, visit in ipairs({ 5, {}, { id = "frog", clicks = 0 }, { id = 7, till = 2000, clicks = 0 }, { id = "frog", till = 1500.5, clicks = 0 },
      { id = "frog", till = -1, clicks = 0 }, { id = "frog", till = 0 / 0, clicks = 0 }, { id = "frog", till = 1200 + 80 * MIN + 1, clicks = 0 },
      -- Over already, or a Lurker that would circle for more than its 60 seconds.
      { id = "frog", till = 1200, clicks = 0 }, { id = "lurker", till = 1200, clicks = 4 }, { id = "lurker", till = 1261, clicks = 0 } }) do
      local save, notes = mended({ visit = { brook = visit, court = { id = "siren", till = 1200 + 80 * MIN, clicks = 0 } },
        visitRoll = { n = 1, wait = 0 }, visitors = {} })
      T.deepEq(save.visit, { court = { id = "siren", till = 1200 + 80 * MIN, clicks = 0 } })
      T.deepEq(notes, { "visit.brook was damaged: now gone" })
    end
    T.eq(#Visitors.repair({ visit = { brook = { id = "lurker", till = 1260, clicks = 4 } }, visitRoll = { n = 1, wait = 0 }, visitors = {} }), 0)
    T.deepEq(mended({ visit = { [3] = { id = "frog", till = 1500, clicks = 0 } }, visitRoll = { n = 1, wait = 0 }, visitors = {} }).visit, {})
  end)

  T.it("counts the Lurker's clicks anew when their number is lost", function()
    for _, clicks in ipairs({ -1, 5, 2.5, "4", false }) do
      local save, notes = mended({ visit = { brook = { id = "lurker", till = 1230, clicks = clicks } }, visitRoll = { n = 1, wait = 0 }, visitors = {} })
      T.eq(save.visit.brook.clicks, 0)
      T.deepEq(notes, { "visit.brook.clicks was damaged: now 0" })
    end
  end)

  T.it("starts the rolls again when their time is lost, and lets no visitor stay for the difference", function()
    for _, roll in ipairs({ { n = -1, wait = 7 }, { n = 0.5, wait = 7 }, { n = "3", wait = 7 }, { wait = 7 }, { n = 2 ^ 52, wait = 7 }, { n = 1 / 0, wait = 7 } }) do
      local save, notes = mended({ visit = { brook = { id = "frog", till = 400 * HOUR, clicks = 0 } }, visitRoll = roll, visitors = {} })
      T.deepEq(save, { visit = {}, visitRoll = { n = 0, wait = 7 }, visitors = {} })
      T.eq(notes[1], "visitRoll.n was damaged: now 0")
    end
    for _, wait in ipairs({ -1, 20 * MIN, 0.5, "x" }) do
      T.deepEq(mended({ visit = {}, visitRoll = { n = 3, wait = wait }, visitors = {} }).visitRoll, { n = 3, wait = 0 })
    end
    local most = { visit = {}, visitRoll = { n = 2 ^ 41, wait = 1199 }, visitors = {} }
    T.deepEq(Visitors.repair(most), {})
    T.eq(#Visitors.step(most, 1, ctx()), 1)
  end)

  T.it("keeps a creature whose count is damaged as met, so no first visit pays twice", function()
    local save, notes = mended({ visit = {}, visitRoll = { n = 0, wait = 0 }, visitors = { siren = -1, frog = "x", naga = 3, hydra = 0.5, [4] = 1, [true] = 2 } })
    T.deepEq(save.visitors, { siren = 1, frog = 1, naga = 3, hydra = 1 })
    T.deepEq(notes, { "codex.visitors.4 was damaged: now gone", "codex.visitors.frog was damaged: now 1", "codex.visitors.hydra was damaged: now 1",
      "codex.visitors.siren was damaged: now 1", "codex.visitors.true was damaged: now gone" })
  end)
end)
