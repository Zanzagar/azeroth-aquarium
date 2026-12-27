-- The trip summary's text: one summary of a fishing trip instead of a message per catch.
-- Implements docs/design/brief.md#decided-lean-progression-2026-12-01 ("one trip summary"). Rules: docs/design/gdd.md:227
-- (K48), :259 and :279, docs/design/keepers-path.md:286-291 (K112), and the catch result in docs/design/living-barrel.md.
-- Evidence tier: stub-verified. Hand-made catch results held against the documents; nothing here is client-verified.
local T = ...

-- Only the files the trip needs: it reads catch results and the Keeper's view, never the running game.
local ns = {}
for _, file in ipairs({ "Core/Util", "Sim/Resident", "Sim/Keeper", "Sim/Trip", "Data/Constants", "Data/KeeperPath" }) do
  assert(loadfile("AzerothAquarium/" .. file .. ".lua"))("AzerothAquarium", ns)
end
local Trip = ns.Trip

local SMALLFISH, MACKEREL = 6291, 6303 -- Data/Species.lua
local BLOATED = 6643 -- a Smallfish too: Data/Species.lua
local SKULL = 6301 -- Data/Catalog.lua, junk

local function with(result, change)
  for k, v in pairs(change or {}) do result[k] = v end
  return result
end

-- Catch results (living-barrel.md section 2). An ordinary Common repeat, put back, unless `change` says otherwise.
local function caught(change)
  local result = with({ kind = "fish", item = SMALLFISH, name = "Raw Brilliant Smallfish", bloated = false, grade = 3, q = 1,
    lunker = false, action = "restock", reason = "repeat", firsts = { species = false, grade = false, sheen = false },
    paidSpecies = false, glimmer = 4, xp = 4, levels = {} }, change)
  result.caught = result.caught or result.item
  return result
end
-- One that had a free place in the tank.
local function kept(change) return with(caught({ action = "display", reason = "slot", glimmer = 3, xp = 3 }), change) end
-- One that is no fish: it has no grade and no quality of ours.
local function skull()
  return { kind = "junk", item = SKULL, caught = SKULL, name = "Old Teamster's Skull", bloated = false, lunker = false, action = "log",
    firsts = { species = false, grade = false, sheen = false }, paidSpecies = false, glimmer = 1, xp = 3, levels = {} }
end

-- What the windows are shown of a Keeper at `level` with `xp` into it (living-barrel.md section 3, `keeper`).
local function keeper(level, xp) return ns.Keeper.view({ level = level, xp = xp, total = 0 }) end

T.describe("The trip", function()
  T.it("runs from the first catch to the stop", function()
    local trip = Trip.new()
    T.eq(trip:Active(), false, "before the first catch")
    trip:Add(caught())
    T.eq(trip:Active(), true)
    trip:Stop(keeper(3, 10))
    T.eq(trip:Active(), false, "stopped")
    trip:Add(caught())
    T.eq(trip:Active(), true, "a new trip")
  end)
end)

-- The rows as one text: "Raw Brilliant Smallfish x5 Restocked | ...". An item without a name shows its ID.
local function shown(trip)
  local rows = {}
  for i, row in ipairs(trip:Rows()) do
    local words = { row.name or row.item and "#" .. row.item or "-", "x" .. row.count, row.note }
    rows[i] = table.concat(words, " ")
  end
  return table.concat(rows, " | ")
end

T.describe("The trip summary's rows", function()
  T.it("merge equal catches, the newest group first", function()
    local trip = Trip.new()
    local kinds = { kept(), caught(), caught({ item = MACKEREL, name = "Raw Slitherskin Mackerel" }), skull() }
    for _, i in ipairs({ 1, 1, 1, 1, 2, 3, 2, 2, 4, 3, 2, 4, 2, 2 }) do trip:Add(kinds[i]) end
    T.eq(shown(trip), "Old Teamster's Skull x2 | Raw Slitherskin Mackerel x2 Restocked | Raw Brilliant Smallfish x6 Restocked"
      .. " | Raw Brilliant Smallfish x4 Joined the tank")
  end)

  T.it("say of a kept fish what is best about it", function()
    local function note(change)
      local trip = Trip.new()
      trip:Add(kept(change))
      return trip:Rows()[1].note
    end
    local function firsts(species, grade, sheen) return { species = species, grade = grade, sheen = sheen } end
    local lunker = { grade = 7, q = 4, lunker = true, reason = "rare" }
    T.eq(note({ firsts = firsts(true, true, true), reason = "species", sheen = "Gleam", q = 3 }), "New species")
    -- The first live catch of a species that only the old captures had: it is paid as a new one (living-barrel.md section 6).
    T.eq(note({ firstLive = true, reason = "species" }), "First for the Living Barrel", "recorded before, so no new one")
    T.eq(note({ firsts = firsts(false, true, true), reason = "grade", grade = 4, sheen = "Gleam", q = 3 }), "Kept: first Hefty")
    T.eq(note({ firsts = firsts(false, false, true), reason = "sheen", sheen = "Gleam", q = 3 }), "Kept: first Gleam")
    T.eq(note(lunker), "Lunker", "a Lunker is always Epic at least, and that alone would hide what it is")
    T.eq(note({ q = 3, reason = "rare" }), "Rare")
    T.eq(note({ q = 4, reason = "rare" }), "Epic")
    T.eq(note({ q = 5, reason = "rare" }), "Legendary")
    T.eq(note({ q = 2 }), "Joined the tank")
    T.eq(note({ action = "reserve", reason = "rare", q = 3 }), "Rare", "wherever it went")
    T.eq(note({ action = "reserve", reason = "all" }), "To the Reserve")
  end)

  T.it("keep the best news of the catches they merge, whichever came first, and the later of two alike", function()
    local ranked = { -- best first, all of them Epic
      { "New species", { firsts = { species = true } } }, { "Kept: first Hefty", { firsts = { grade = true }, grade = 4 } },
      { "Kept: first Ghost", { firsts = { sheen = true }, sheen = "Ghost" } }, { "Lunker", { lunker = true, grade = 7 } },
      { "Epic", {} },
    }
    local function merged(...)
      local trip = Trip.new()
      for _, kind in ipairs({ ... }) do trip:Add(kept(with({ q = 4 }, kind[2]))) end
      return shown(trip)
    end
    for i = 1, #ranked - 1 do
      local better, worse = ranked[i], ranked[i + 1]
      T.eq(merged(better, worse), "Raw Brilliant Smallfish x2 " .. better[1])
      T.eq(merged(worse, better, worse), "Raw Brilliant Smallfish x3 " .. better[1])
    end
    local prize = { "Kept: first Prize", { firsts = { grade = true }, grade = 5 } }
    T.eq(merged(ranked[2], prize), "Raw Brilliant Smallfish x2 Kept: first Prize")

    local trip = Trip.new()
    trip:Add(kept({ firsts = { grade = true }, grade = 2 }))
    trip:Add(kept())
    T.eq(shown(trip), "Raw Brilliant Smallfish x2 Kept: first Slight", "an ordinary one says less")
  end)

  T.it("keep apart what went another way, has another quality or came out of the water as another item", function()
    local trip = Trip.new()
    trip:Add(kept({ q = 2 }))
    trip:Add(kept({ q = 2, action = "reserve", reason = "all" }))
    trip:Add(kept({ q = 1 }))
    -- A result holds the parent's ID and the name of what was caught, so the two would share one name.
    trip:Add(kept({ q = 2, caught = BLOATED, bloated = true, name = "Bloated Brilliant Smallfish" }))
    T.eq(shown(trip), "Bloated Brilliant Smallfish x1 Joined the tank | Raw Brilliant Smallfish x1 Joined the tank"
      .. " | Raw Brilliant Smallfish x1 To the Reserve | Raw Brilliant Smallfish x1 Joined the tank")
    local rows = trip:Rows()
    T.eq(rows[2].q .. " " .. rows[4].q, "1 2")
    T.eq(rows[1].item .. " " .. rows[4].item, BLOATED .. " " .. SMALLFISH, "each has the picture of what came out of the water")
  end)

  -- docs/design/living-barrel.md section 6: "the fish is restocked with its own line".
  T.it("say so when a fish worth keeping found no room, whatever is best about it", function()
    local trip = Trip.new()
    trip:Add(caught({ reason = "full", wanted = "species", firsts = { species = true, grade = true }, paidSpecies = true }))
    trip:Add(caught())
    trip:Add(caught({ reason = "full", wanted = "grade", firsts = { grade = true }, grade = 4 }))
    trip:Add(caught({ reason = "full", wanted = "rare", q = 3 }))
    T.eq(shown(trip), "Raw Brilliant Smallfish x1 No room: restocked | Raw Brilliant Smallfish x1 Restocked"
      .. " | Raw Brilliant Smallfish x2 No room: restocked")
  end)

  T.it("give a catch without a name its item, and the name once one is known", function()
    local trip = Trip.new()
    local nameless = caught()
    nameless.name = nil
    trip:Add(nameless)
    local row = trip:Rows()[1]
    T.eq(row.item, SMALLFISH)
    T.eq(row.name, nil)
    trip:Add(caught())
    trip:Add(nameless)
    T.eq(shown(trip), "Raw Brilliant Smallfish x3 Restocked")
  end)

  T.it("tell a fish from a find, which has no quality of ours and no note", function()
    local trip = Trip.new()
    trip:Add(skull())
    trip:Add(caught({ q = 2 }))
    T.deepEq(trip:Rows(), {
      { item = SMALLFISH, name = "Raw Brilliant Smallfish", kind = "fish", q = 2, count = 1, note = "Restocked" },
      { item = SKULL, name = "Old Teamster's Skull", kind = "junk", count = 1 },
    })
  end)

  -- docs/design/gdd.md:259: an unconfirmed catch pays nothing, and the summary says "bags full". Of the reasons of
  -- Adapters/Catch.lua, noReceipt alone does not say where the item is: it may be in the bags.
  T.it("count the catches without a receipt, by why, and claim no more than is known", function()
    local trip = Trip.new()
    trip:Lost("bagsFull", true)
    trip:Add(caught())
    trip:Lost("leftInWindow")
    trip:Lost("bagsFull")
    trip:Lost("noReceipt")
    trip:Lost("noReceipt")
    T.deepEq(trip:Rows(), {
      { kind = "lost", count = 2, note = "No loot message seen" },
      { kind = "lost", count = 1, note = "Not picked up" },
      { item = SMALLFISH, name = "Raw Brilliant Smallfish", kind = "fish", q = 1, count = 1, note = "Restocked" },
      { kind = "lost", count = 2, note = "Bags full" },
    })
  end)

  T.it("show 50 groups, and then how many more there are", function()
    local trip = Trip.new()
    for i = 1, 50 do trip:Add(caught({ item = 990000 + i, name = "Fish " .. i })) end
    T.eq(#trip:Rows(), 50)
    for i = 51, 60 do trip:Add(caught({ item = 990000 + i, name = "Fish " .. i })) end
    trip:Add(caught({ item = 990010, name = "Fish 10" }))
    local rows = trip:Rows()
    T.eq(#rows, 51)
    T.eq(rows[1].name .. ", " .. rows[50].name, "Fish 60, Fish 11")
    T.deepEq(rows[51], { kind = "more", name = "and 10 more", count = 11 }, "ten groups, eleven catches")
  end)

  T.it("are the caller's own copies", function()
    local trip = Trip.new()
    trip:Add(caught())
    local row = trip:Rows()[1]
    row.count, row.note = 99, "changed"
    T.eq(shown(trip), "Raw Brilliant Smallfish x1 Restocked")
  end)
end)

-- Levels as a catch result lists them (ns.Keeper.add).
local function levels(...)
  local list = {}
  for i, level in ipairs({ ... }) do list[i] = { level = level, purse = 10 * level } end
  return list
end

T.describe("A new trip", function()
  T.it("starts from nothing at the first catch after a stop, and until then the last one stays", function()
    local trip = Trip.new()
    T.deepEq(trip:Rows(), {}, "before any trip")
    trip:Add(kept())
    trip:Stop(keeper(3, 10))
    trip:Stop(keeper(3, 10))
    T.eq(shown(trip), "Raw Brilliant Smallfish x1 Joined the tank")
    trip:Add(caught())
    T.eq(shown(trip), "Raw Brilliant Smallfish x1 Restocked")
  end)

  T.it("starts with a catch that never reached the bags too while the player fishes, or the next catch would sweep it away", function()
    local trip = Trip.new()
    trip:Add(caught())
    trip:Stop(keeper(3, 10))
    trip:Lost("bagsFull", true)
    T.eq(trip:Active(), true)
    trip:Add(kept())
    T.eq(shown(trip), "Raw Brilliant Smallfish x1 Joined the tank | - x1 Bags full")
  end)

  -- The receipt of the last catch is waited for, and fishing can lapse meanwhile.
  T.it("does not start with one that is told after fishing has stopped: it joins the trip that is over", function()
    local trip = Trip.new()
    trip:Add(caught({ glimmer = 28, xp = 83, levels = levels(2) }))
    trip:Stop(keeper(2, 18))
    local footer = trip:Footer()
    trip:Lost("leftInWindow", false)
    trip:Lost("leftInWindow", false)
    T.eq(shown(trip), "- x2 Not picked up | Raw Brilliant Smallfish x1 Restocked")
    T.eq(trip:Active(), false)
    T.deepEq(trip:Footer(), footer, "it pays nothing")
    trip:Add(kept())
    T.eq(shown(trip), "Raw Brilliant Smallfish x1 Joined the tank")
  end)

  T.it("nor with one before any trip, which is a row by itself", function()
    local trip = Trip.new()
    trip:Lost("bagsFull", false)
    T.eq(shown(trip), "- x1 Bags full")
    T.eq(trip:Active(), false)
  end)
end)

T.describe("The trip summary's footer (K112)", function()
  T.it("counts every catch at once, not only at a refresh", function()
    local trip = Trip.new()
    trip:Add(kept({ glimmer = 28, xp = 80 }))
    trip:Add(skull())
    trip:Lost("bagsFull")
    local footer = trip:Footer(keeper(2, 18))
    T.eq(footer.glimmer, 29)
    T.eq(footer.xp, 83)
    T.eq(footer.line, "Keeper +83 XP · 18 / 92 to level 3")
  end)

  -- The document's own example (docs/design/keepers-path.md:289), but for the banked share, which is R2's.
  T.it("tells how far the next level is while the player fishes", function()
    local trip = Trip.new()
    for _ = 1, 9 do trip:Add(caught()) end
    trip:Add(caught({ xp = 10 }))
    local at14 = { level = 14, xp = 640, need = 921, capped = false, next = { level = 15, reward = "Legend trails" } }
    T.eq(trip:Footer(at14).line, "Keeper +46 XP · 640 / 921 to level 15")
  end)

  -- keepers-path.md:290, and the reward as ns.KeeperPath.head gives it.
  T.it("keeps the trip's totals after a stop, and names what the next level brings", function()
    local trip = Trip.new()
    trip:Add(caught({ xp = 300, levels = levels(6) }))
    trip:Add(caught({ xp = 312, levels = levels(7) }))
    trip:Stop(keeper(7, 20))
    local footer = trip:Footer(keeper(7, 20))
    T.eq(footer.line, "Keeper +612 XP, levels 6-7 · next: level 8 brings visitors (arrives with R6)")
    T.eq(footer.glimmer, 8)
    -- Feed all pays XP after the trip too: then the level that comes next is another one.
    T.eq(trip:Footer(keeper(8, 0)).line, "Keeper +612 XP, levels 6-7 · next: level 9 brings a talent point (arrives with R2)")
    T.eq(trip:Footer().line, footer.line, "without a keeper: the one at the stop")
  end)

  T.it("reads several levels as one clause, one as itself and none as nothing", function()
    local trip = Trip.new()
    trip:Add(caught({ xp = 83, levels = {} }))
    T.eq(trip:Footer(keeper(1, 60)).line, "Keeper +83 XP · 60 / 65 to level 2")
    trip:Add(caught({ xp = 5, levels = levels(2) }))
    T.eq(trip:Footer(keeper(2, 0)).line, "Keeper +88 XP, level 2 · 0 / 92 to level 3")
    trip:Add(caught({ xp = 230, levels = levels(3, 4) }))
    T.eq(trip:Footer(keeper(4, 10)).line, "Keeper +318 XP, levels 2-4 · 10 / 170 to level 5")
    trip:Stop(keeper(4, 10))
    T.eq(trip:Footer(keeper(4, 10)).line, "Keeper +318 XP, levels 2-4 · next: level 5 brings"
      .. " talents, orders and your first choice (arrives with R2)")
  end)

  T.it("names the level alone at the last one, where nothing comes next", function()
    local trip = Trip.new()
    trip:Add(caught({ xp = 46 }))
    T.eq(trip:Footer(keeper(10, 340)).line, "Keeper +46 XP · level 10")
    trip:Stop(keeper(10, 340))
    T.eq(trip:Footer(keeper(10, 340)).line, "Keeper +46 XP · level 10", "stopped")
    trip:Add(caught({ xp = 500, levels = levels(9, 10) }))
    T.eq(trip:Footer(keeper(10, 0)).line, "Keeper +500 XP, levels 9-10", "once is enough")
  end)

  T.it("starts from nothing with a new trip", function()
    local trip = Trip.new()
    T.deepEq(trip:Footer(keeper(1, 0)), { glimmer = 0, xp = 0, line = "Keeper +0 XP · next: level 2 brings naming your residents" })
    trip:Add(caught({ xp = 70, levels = levels(2) }))
    trip:Stop(keeper(2, 5))
    trip:Add(caught({ glimmer = 5 }))
    T.deepEq(trip:Footer(keeper(2, 9)), { glimmer = 5, xp = 4, line = "Keeper +4 XP · 9 / 92 to level 3" })
  end)
end)
