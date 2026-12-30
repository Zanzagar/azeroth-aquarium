-- Sim/CatchRoll.lua and Sim/Pity.lua: one confirmed fish becomes one repeatable roll, with Tide's Favor.
-- Implements docs/design/owner-forks.md#decided-ground-rules-2026-12-01 (stub-verified: pure Lua, no WoW API).
-- Expected values are written out from docs/design/gdd.md (K13, K14, K15, K41, K49, :264, :271) and
-- docs/design/living-barrel.md (sections 6, 7 and 11), or come from an independent Python model of the roll.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local CatchRoll = ns.CatchRoll

local RUNT, SLIGHT, SOUND, HEFTY, PRIZE, COLOSSAL, LUNKER = 1, 2, 3, 4, 5, 6, 7

-- Maps: Elwynn Forest 1429 lists 6291; Durotar 1411 lists 6303 and 6291 (Data/Pages.lua).
local ELWYNN = 1429

-- The facts of a catch. 6291 is Raw Brilliant Smallfish, 6644 Bloated Mackerel, whose parent is 6303.
local function facts(over)
  local f = { character = "First-Last", item = 6291, time = 1766600000, n = 7, slot = 0, map = ELWYNN }
  for k, v in pairs(over or {}) do f[k] = v end
  return f
end

-- A roll whose draws are written out by purpose, in the order they are taken: { grade = { prize trial, place in the band },
-- sheen = { trial, pair }, lunker = { trial, weight }, legendary = { trial, weight } }. A purpose that is left out misses its
-- trial and gets a middle draw after it, and "genome" keeps its real stream. A draw too many raises.
local MISS = { grade = { 0.9, 0.5 }, sheen = { 0.9, 0 }, lunker = { 0.9 }, legendary = { 0.9, 0.5 } }
local function rollWith(draws, over, pity)
  local Rolls, purposeOf = ns.Rolls, {}
  local seedFrom, newStream = Rolls.seedFrom, Rolls.newStream
  Rolls.seedFrom = function(...)
    local seed = seedFrom(...)
    if select("#", ...) == 2 then purposeOf[seed] = select(2, ...) end
    return seed
  end
  Rolls.newStream = function(seed)
    local purpose, i = purposeOf[seed], 0
    local values = draws[purpose] or MISS[purpose]
    if not values then return newStream(seed) end
    return function()
      i = i + 1
      return values[i] or error("one draw too many from " .. purpose, 0)
    end
  end
  local ok, roll = pcall(ns.CatchRoll.roll, facts(over), pity)
  Rolls.seedFrom, Rolls.newStream = seedFrom, newStream
  if not ok then error(roll, 0) end
  return roll
end

-- Each expected roll is the Python model's, written from the documents before the addon had this code.
T.describe("The golden rolls", function()
  T.it("give an ordinary fish", function()
    T.deepEq(CatchRoll.roll(facts()), { item = 6291, caught = 6291, bloated = false, unknown = false, home = true,
      grade = SOUND, w = 54, traits = "Bn9GACBCBBAAACABACACAAABACAAu7", hardy = true, temperament = "Placid", lunker = false,
      q = 1, score = 3, parts = { { "Sound", 2 }, { "Hardy", 1 } } })
  end)

  T.it("give a Lunker in home water, to a fish without counters too", function()
    T.deepEq(CatchRoll.roll(facts({ n = 277, slot = 1 })), { item = 6291, caught = 6291, bloated = false, unknown = false, home = true,
      grade = LUNKER, w = 249, traits = "Bn9GBBBBAAACABABEEABAACCAAAAci", hardy = true, temperament = "Ornery", lunker = true,
      q = 4, score = 11, parts = { { "Lunker", 10 }, { "Hardy", 1 } } })
  end)

  T.it("give a Bloated fish its parent's roll, and what the counters forced", function()
    local pity = { ["prize:6303"] = 29 * 8, ["prize:6291"] = 4 * 8, sheen = 7 * 8, lunker = 9 * 8, legendary = 100 * 8 }
    T.deepEq(CatchRoll.roll(facts({ item = 6644, n = 5 }), pity), { item = 6303, caught = 6644, bloated = true, unknown = false,
      home = false, grade = COLOSSAL, w = 385, traits = "Bn9GBBABAAABAAABDECCAAACBBBBO1", sheen = "Ghost", hardy = true,
      temperament = "Flighty", lunker = false, q = 5, score = 14,
      parts = { { "Colossal", 7 }, { "Hardy", 1 }, { "Ghost", 6 }, { "Bloated", 0 } }, forced = { prize = true } })
    T.deepEq(pity, { ["prize:6303"] = 0, ["prize:6291"] = 4 * 8, sheen = 0, firstSheen = 1, lunker = 9 * 8, legendary = 0 })
  end)
end)

T.describe("A roll", function()
  T.it("is the same for the same facts and moves with each of them", function()
    local first = CatchRoll.roll(facts())
    T.deepEq(CatchRoll.roll(facts()), first)
    local others = { character = "Last-First", item = 6289, time = 1766600001, n = 8, slot = 1 }
    for name, value in pairs(others) do
      local roll = CatchRoll.roll(facts({ [name] = value }))
      T.truthy(roll.traits ~= first.traits, name)
    end
    local f = facts()
    f.slot = nil
    T.deepEq(CatchRoll.roll(f), first, "no slot is slot 0")
  end)

  -- The map is no part of the seed (gdd.md:264). It decides only where a Lunker can bite.
  T.it("changes with the map only by the home water", function()
    local at, away = CatchRoll.roll(facts({ item = 6303, map = 1411 })), CatchRoll.roll(facts({ item = 6303 }))
    T.eq(at.home, true)
    T.eq(away.home, false)
    away.home = true
    T.deepEq(away, at)
    T.eq(CatchRoll.roll(facts({ item = 6644, map = 1411 })).home, true, "a Bloated fish is at home where its parent is")
  end)

  T.it("treats an item the species table lacks as a small, ordinary fish", function()
    local roll = rollWith({ grade = { 0.9, 0.5 } }, { item = 990001 })
    T.eq(roll.item, 990001)
    T.eq(roll.unknown, true)
    T.eq(roll.w, 122) -- 20 + 480 x 0.46^2 = 121.6
  end)

  T.it("gives salt-water fish salt-water genes, and other fish fresh-water ones", function()
    local salt = { fresh = 0, salt = 0, twilight = 0 }
    local fresh = { fresh = 0, salt = 0, twilight = 0 }
    for n = 1, 40 do
      for item, seen in pairs({ [6303] = salt, [6291] = fresh }) do
        local genome = ns.Genetics.deserialize(ns.Genes.defs, CatchRoll.roll(facts({ item = item, n = n })).traits)
        for _, copy in ipairs(genome.water) do seen[copy] = seen[copy] + 1 end
      end
    end
    -- 96 % of 80 copies are 76.8, give or take 1.8.
    T.truthy(salt.salt >= 70, "salt copies: " .. salt.salt)
    T.truthy(fresh.fresh >= 70, "fresh copies: " .. fresh.fresh)
  end)

  T.it("leaves the facts alone", function()
    local f = facts()
    CatchRoll.roll(f, {})
    T.deepEq(f, facts())
  end)

  -- The record keeps the traits, and its facts are worked out from them again.
  T.it("agrees with the saved fish made from it", function()
    for _, over in ipairs({ {}, { n = 277, slot = 1 }, { item = 6644, n = 5 } }) do
      local roll = CatchRoll.roll(facts(over))
      local fish = ns.Resident.facts(ns.Resident.new(roll, "brook", {}))
      for _, name in ipairs({ "item", "grade", "w", "q", "score", "sheen", "hardy", "temperament", "lunker", "bloated" }) do
        T.eq(fish[name], roll[name], name)
      end
      T.deepEq(fish.parts, roll.parts)
    end
  end)

  T.it("marks its own rules as provisional", function()
    T.eq(CatchRoll.TUNABLE.provisional, true)
  end)
end)

-- K13 and gdd.md:294. One number u in [0, 1) is both: the grades begin at u = 0.15, 0.40, 0.70, 0.92 and 0.98, and the
-- weight is lo + (hi - lo) x u^2. Without a Prize hit u is 0.92 x the second draw, with one 0.92 + 0.08 x that draw. A u
-- exactly on an edge has the higher grade.
T.describe("Grade and weight", function()
  -- { grade, prize trial, the band's first and last second draw, { first, last weight } of 6291, 6289 and 13893 }
  local BANDS = {
    { RUNT, 0.08, 0, 0.163043, { 10, 14 }, { 50, 70 }, { 1000, 1122 } },
    { SLIGHT, 0.08, 0.15 / 0.92, 0.434782, { 14, 40 }, { 70, 192 }, { 1122, 1870 } },
    { SOUND, 0.08, 0.40 / 0.92, 0.760869, { 40, 103 }, { 192, 484 }, { 1870, 3663 } },
    { HEFTY, 0.08, 0.70 / 0.92, 0.999999, { 103, 171 }, { 484, 799 }, { 3663, 5600 } },
    { PRIZE, 0.0799, 0, 0.749999, { 171, 192 }, { 799, 900 }, { 5600, 6220 } },
    { COLOSSAL, 0.0799, 0.75, 0.999999, { 192, 200 }, { 900, 935 }, { 6220, 6435 } },
  }

  T.it("change at each grade's edge, for a small, a middling and a heavy species", function()
    for _, band in ipairs(BANDS) do
      for i, item in ipairs({ 6291, 6289, 13893 }) do
        for edge = 1, 2 do
          local roll = rollWith({ grade = { band[2], band[2 + edge] } }, { item = item })
          local what = item .. ", grade " .. band[1] .. ", edge " .. edge
          T.eq(roll.grade, band[1], what)
          T.eq(roll.w, band[4 + i][edge], what)
        end
      end
    end
  end)

  T.it("lift a Common fish to Uncommon when it is Bloated", function()
    local plain, bloated = rollWith({}, { item = 6303 }), rollWith({}, { item = 6644 })
    T.eq(plain.q, 1)
    T.eq(bloated.q, 2)
    T.eq(bloated.item, 6303)
    T.eq(bloated.w, plain.w)
    T.eq(bloated.score, plain.score)
  end)

  -- K41: the species' maximum x 1.2 to 1.6.
  T.it("give a Lunker 1.2 to 1.6 times its species' heaviest weight", function()
    for item, range in pairs({ [6291] = { 240, 320 }, [6289] = { 1122, 1496 }, [13893] = { 7722, 10296 } }) do
      for edge, draw in ipairs({ 0, 0.999999 }) do
        local roll = rollWith({ lunker = { 0.0049, draw } }, { item = item, map = 0 })
        T.eq(roll.w, range[edge], item .. ", edge " .. edge)
        T.eq(roll.lunker, true)
      end
      T.eq(rollWith({ lunker = { 0.005 } }, { item = item, map = 0 }).lunker, false, "the chance is 0.5 %")
    end
  end)

  -- pow can differ in the last bit between platforms (Sim/Rolls.lua:35-37), and then two clients could round one weight
  -- to two hundredths. No run on one machine shows that, so this reads the source.
  T.it("never use the platform's pow", function()
    for _, name in ipairs({ "CatchRoll", "Pity" }) do
      local file = assert(io.open("AzerothAquarium/Sim/" .. name .. ".lua", "r"))
      local code = file:read("*a"):gsub("%-%-[^\n]*", "")
      file:close()
      T.truthy(code:find("function " .. name, 1, true), name .. " was read")
      T.eq(code:find("^", 1, true), nil, name .. ": ^")
      T.eq(code:find("pow", 1, true), nil, name .. ": math.pow")
      T.eq(code:find("skewed", 1, true), nil, name .. ": Rolls.skewed")
    end
  end)

  T.it("refuse any exponent but 2", function()
    ns.Species.SKEW = 3
    local ok, why = pcall(rollWith, {})
    ns.Species.SKEW = 2
    T.eq(ok, false)
    T.truthy(tostring(why):find("exponent", 1, true), tostring(why))
  end)
end)

-- K49: 2.4964 % show one, Gleam and Ghost a quarter of them each, Opaline half. Of the others 72.71 % carry nothing.
T.describe("The sheen pair", function()
  T.it("follows the wild shares on both sides of the trial", function()
    local rows = {
      { 0.0249, 0, "Gleam", "Gleam" }, { 0.0249, 0.2499, "Gleam", "Gleam" }, { 0.0249, 0.2501, "Ghost", "Ghost" },
      { 0.0249, 0.4999, "Ghost", "Ghost" }, { 0.0249, 0.5001, "Gleam", "Ghost" }, { 0.0249, 0.9999, "Gleam", "Ghost" },
      { 0.0250, 0, "Plain", "Plain" }, { 0.0250, 0.7271, "Plain", "Plain" }, { 0.0250, 0.7272, "Plain", "Gleam" },
      { 0.0250, 0.8635, "Plain", "Gleam" }, { 0.0250, 0.8636, "Plain", "Ghost" }, { 0.0250, 0.9999, "Plain", "Ghost" },
    }
    local shows = { ["Gleam Gleam"] = "Gleam", ["Ghost Ghost"] = "Ghost", ["Gleam Ghost"] = "Opaline" }
    for _, row in ipairs(rows) do
      local roll, what = rollWith({ sheen = { row[1], row[2] } }), row[1] .. ", " .. row[2]
      local pair = ns.Genetics.deserialize(ns.Genes.defs, roll.traits).sheen
      T.deepEq(pair, { row[3], row[4] }, what)
      T.eq(roll.sheen, shows[row[3] .. " " .. row[4]], what)
    end
  end)
end)

-- living-barrel.md section 7: other clients can check a roll whose `forced` is nil from its facts alone.
T.describe("The counters", function()
  T.it("change nothing about a fish unless they are named in forced", function()
    local pity, forced = { legendary = 4940 * 8, lunker = 200 * 8 }, {}
    local made
    for n = 12, 111 do
      local roll = CatchRoll.roll(facts({ n = n }), pity)
      if roll.forced then
        forced[n], made = roll.forced, roll
      else
        T.deepEq(roll, CatchRoll.roll(facts({ n = n })), "catch " .. n)
      end
    end
    T.deepEq(forced, { [12] = { sheen = true }, [71] = { legendary = true } })
    T.eq(made.w, 197, "the forced Legendary's weight")
    -- As the Python model leaves them. A natural Lunker, sheen or Prize on the way set its counter back.
    T.deepEq(pity, { ["prize:6291"] = 8 * 8, sheen = 25 * 8, firstSheen = 1, lunker = 37 * 8, legendary = 40 * 8 })
  end)
end)

T.describe("Without counters", function()
  -- Fixed seeds, so this either always passes or never does. In home water 0.5 % become Lunkers, whatever their grade.
  T.it("4,000 fish keep to K13's grades and K14's tiers within four standard errors", function()
    local N, grades, tiers = 4000, { 0, 0, 0, 0, 0, 0, 0 }, { 0, 0, 0, 0, 0 }
    for n = 1, N do
      local roll = CatchRoll.roll(facts({ n = n }))
      T.eq(roll.forced, nil)
      grades[roll.grade], tiers[roll.q] = grades[roll.grade] + 1, tiers[roll.q] + 1
    end
    local function check(count, p, what)
      T.truthy(math.abs(count / N - p) <= 4 * math.sqrt(p * (1 - p) / N), what .. ": " .. count .. " of " .. N)
    end
    for grade, p in ipairs({ 0.15, 0.25, 0.30, 0.22, 0.06, 0.02 }) do check(grades[grade], p * 0.995, "grade " .. grade) end
    check(grades[LUNKER], 0.005, "Lunker")
    for tier, p in ipairs({ 0.785, 0.180, 0.029 }) do check(tiers[tier], p, "tier " .. tier) end
  end)
end)

T.describe("Prize or better", function()
  T.it("is certain on the 30th fish of a species without one, and no sooner", function()
    local pity = { ["prize:6303"] = 12 * 8 }
    for catch = 1, 29 do
      local roll = rollWith({}, {}, pity)
      T.eq(roll.grade, SOUND, "catch " .. catch)
      T.eq(roll.forced, nil, "catch " .. catch)
      T.eq(pity["prize:6291"], catch * 8)
    end
    local roll = rollWith({ grade = { 0.99, 0.1 } }, {}, pity)
    T.eq(roll.grade, PRIZE)
    T.deepEq(roll.forced, { prize = true })
    T.eq(pity["prize:6291"], 0)
    T.eq(pity["prize:6303"], 12 * 8, "another species counts for itself")
  end)

  T.it("is not forced when the draw alone would have hit", function()
    local pity = { ["prize:6291"] = 29 * 8 }
    T.eq(rollWith({ grade = { 0.0799, 0.1 } }, {}, pity).forced, nil)
    T.deepEq(pity, { ["prize:6291"] = 0, sheen = 8, lunker = 8, legendary = 8 })
  end)

  T.it("counts a Bloated fish with its parent", function()
    local pity = {}
    rollWith({}, { item = 6644 }, pity)
    rollWith({}, { item = 6303 }, pity)
    T.eq(pity["prize:6303"], 2 * 8)
    T.eq(pity["prize:6644"], nil)
  end)
end)

T.describe("A sheen", function()
  -- K15: "a new account: by catch 12". K70: only live catches count, and n is their number.
  T.it("is certain on the first fish from live catch 12 while the account has shown none", function()
    local pity = {}
    T.eq(rollWith({}, { n = 11 }, pity).sheen, nil, "catch 11")
    T.eq(pity.firstSheen, nil)
    local roll = rollWith({ sheen = { 0.9, 0.1 } }, { n = 12 }, pity)
    T.eq(roll.sheen, "Gleam", "catch 12")
    T.deepEq(roll.forced, { sheen = true })
    T.eq(pity.firstSheen, 1)
    T.eq(pity.sheen, 0)
    T.eq(rollWith({}, { n = 13 }, pity).sheen, nil, "catch 13")
    T.eq(pity.sheen, 8)
    T.eq(rollWith({ sheen = { 0.9, 0.1 } }, { n = 45 }, {}).sheen, "Gleam", "the first fish after 44 other catches")
  end)

  T.it("before catch 12 settles that promise", function()
    local pity = {}
    T.eq(rollWith({ sheen = { 0.02, 0.1 } }, { n = 3 }, pity).forced, nil)
    T.eq(pity.firstSheen, 1)
    T.eq(rollWith({}, { n = 12 }, pity).sheen, nil)
  end)

  T.it("is certain on the 300th fish without one after that", function()
    local pity = { firstSheen = 1, sheen = 298 * 8 }
    T.eq(rollWith({}, {}, pity).sheen, nil, "the 299th")
    local roll = rollWith({ sheen = { 0.9, 0.9 } }, {}, pity)
    T.eq(roll.sheen, "Opaline", "the 300th")
    T.deepEq(roll.forced, { sheen = true })
    T.eq(pity.sheen, 0)
  end)

  T.it("can be forced on the same fish as a Prize", function()
    local pity = { firstSheen = 1, sheen = 299 * 8, ["prize:6291"] = 29 * 8 }
    T.deepEq(rollWith({ grade = { 0.9, 0.1 }, sheen = { 0.9, 0.1 } }, {}, pity).forced, { prize = true, sheen = true })
  end)
end)

T.describe("A Lunker", function()
  T.it("is certain on the 250th fish without one in home water, and ends the wait for a Prize", function()
    local pity = { lunker = 248 * 8, ["prize:6291"] = 7 * 8, ["prize:6303"] = 7 * 8 }
    T.eq(rollWith({}, {}, pity).lunker, false, "the 249th")
    T.eq(pity["prize:6291"], 8 * 8)
    local roll = rollWith({ lunker = { 0.9, 0 } }, {}, pity)
    T.eq(roll.lunker, true, "the 250th")
    T.eq(roll.grade, LUNKER)
    T.eq(roll.w, 240)
    T.deepEq(roll.forced, { lunker = true })
    T.eq(pity.lunker, 0)
    T.eq(pity["prize:6291"], 0)
    T.eq(pity["prize:6303"], 7 * 8)
  end)

  -- gdd.md:605: only a fish that the counters changed is self-reported. A Lunker hides the Prize, forced or not.
  T.it("takes the place of a Prize that was forced on the same fish", function()
    local pity = { ["prize:6291"] = 29 * 8, firstSheen = 1 }
    T.deepEq(CatchRoll.roll(facts({ n = 277, slot = 1 }), pity), CatchRoll.roll(facts({ n = 277, slot = 1 })))
    T.deepEq(pity, { ["prize:6291"] = 0, sheen = 8, firstSheen = 1, lunker = 0, legendary = 8 })
  end)

  T.it("never comes away from home, where nothing is drawn and the counter stays", function()
    local pity = { lunker = 249 * 8 }
    local roll = rollWith({ lunker = {} }, { item = 6303 }, pity)
    T.eq(roll.home, false)
    T.eq(roll.lunker, false)
    T.eq(pity.lunker, 249 * 8)
  end)
end)

T.describe("Legendary", function()
  local GHOST = { "Ghost", 6 }

  T.it("is certain on the 5,000th fish without one: a Colossal Ghost", function()
    local pity = { legendary = 4998 * 8, ["prize:6291"] = 3 * 8, sheen = 40 * 8, lunker = 5 * 8 }
    local roll = rollWith({}, {}, pity)
    T.eq(roll.forced, nil, "the 4,999th")
    T.deepEq(pity, { legendary = 4999 * 8, ["prize:6291"] = 4 * 8, sheen = 41 * 8, lunker = 6 * 8 })
    roll = rollWith({ legendary = { 0.9, 0.25 } }, {}, pity)
    T.deepEq(roll.forced, { legendary = true }, "the 5,000th")
    T.eq(roll.grade, COLOSSAL)
    T.eq(roll.w, 194) -- 10 + 190 x 0.985^2 = 194.3
    T.eq(roll.sheen, "Ghost")
    T.eq(roll.q, 5)
    T.deepEq(roll.parts, { { "Colossal", 7 }, { "Hardy", 1 }, GHOST })
    T.eq(roll.score, 14)
    -- It is Prize or better and shows a sheen, so those two start again. The Lunker's counter does not.
    T.deepEq(pity, { legendary = 0, ["prize:6291"] = 0, sheen = 0, firstSheen = 1, lunker = 7 * 8 })
  end)

  -- living-barrel.md section 6: "a Colossal one, or the Lunker it already is".
  T.it("leaves a Lunker a Lunker and makes it a Ghost", function()
    local pity = { legendary = 4999 * 8, ["prize:6291"] = 3 * 8 }
    local roll = rollWith({ lunker = { 0.004, 0.5 }, legendary = { 0.9 } }, {}, pity)
    T.deepEq(roll.forced, { legendary = true })
    T.eq(roll.grade, LUNKER)
    T.eq(roll.w, 280) -- 200 x 1.4: its own weight
    T.eq(roll.lunker, true)
    T.deepEq(roll.parts, { { "Lunker", 10 }, { "Hardy", 1 }, GHOST })
    T.deepEq(pity, { legendary = 0, ["prize:6291"] = 0, sheen = 0, firstSheen = 1, lunker = 0 })
  end)

  T.it("starts its count again when the other rolls make a fish of 13 points or more", function()
    local pity = { legendary = 77 * 8 }
    -- Prize 5 + Ghost 6 + Hardy 1 = 12, then Colossal 7 + Ghost 6 + Hardy 1 = 14. The Ghost pair is the second quarter.
    rollWith({ grade = { 0.01, 0.1 }, sheen = { 0.01, 0.3 } }, {}, pity)
    T.eq(pity.legendary, 78 * 8, "Epic")
    local roll = rollWith({ grade = { 0.01, 0.8 }, sheen = { 0.01, 0.3 }, legendary = {} }, {}, pity)
    T.eq(roll.q, 5)
    T.eq(roll.forced, nil)
    T.eq(pity.legendary, 0, "Legendary")
    pity.legendary = 77 * 8
    -- The fish of catch 2 is Delicate: Colossal 7 + Ghost 6.
    roll = rollWith({ grade = { 0.01, 0.8 }, sheen = { 0.01, 0.3 }, legendary = {} }, { n = 2 }, pity)
    T.eq(roll.score, 13)
    T.eq(pity.legendary, 0, "Legendary with 13 points")
  end)

  T.it("replaces a Prize and a sheen that were forced on the same fish", function()
    local pity = { legendary = 4999 * 8, ["prize:6291"] = 29 * 8, sheen = 299 * 8, firstSheen = 1 }
    local roll = rollWith({ grade = { 0.9, 0.1 }, sheen = { 0.9, 0.1 } }, {}, pity)
    T.deepEq(roll.forced, { legendary = true })
    T.eq(roll.sheen, "Ghost")
    pity = { legendary = 4999 * 8, lunker = 249 * 8 }
    T.deepEq(rollWith({ lunker = { 0.9, 0.5 } }, {}, pity).forced, { lunker = true, legendary = true }, "it is still that Lunker")
  end)
end)

-- living-barrel.md section 7: R8's echo will use it. R1 passes none.
T.describe("alter", function()
  T.it("changes the wild genome once, before the sheen and the quality, and moves no other roll", function()
    local calls, seeds, wild = 0, nil, nil
    local function alter(genome, seed)
      calls, seeds = calls + 1, seed
      wild = genome.temperament[1] .. " " .. genome.hardiness[1]
      genome.hardiness, genome.mark, genome.sheen = { "Delicate", "Delicate" }, { "Starlit", "Starlit" }, { "Ghost", "Ghost" }
      return genome
    end
    local plain, roll = CatchRoll.roll(facts()), CatchRoll.roll(facts(), nil, alter)
    T.eq(calls, 1)
    T.eq(seeds, 3063746565, "the roll's own seed")
    T.eq(wild, "Placid Hardy")
    T.deepEq(roll.parts, { { "Sound", 2 }, { "Matched pair", 12 } }, "its Ghost pair gave way to the sheen's own roll")
    T.eq(roll.q, 5)
    T.eq(roll.w, plain.w)
    local genome = ns.Genetics.deserialize(ns.Genes.defs, roll.traits)
    T.deepEq(genome.mark, { "Starlit", "Starlit" })
    T.deepEq(genome.sheen, ns.Genetics.deserialize(ns.Genes.defs, plain.traits).sheen)
  end)

  T.it("may return another genome", function()
    local other = ns.Genetics.deserialize(ns.Genes.defs, "Bn9GBBBBAAACABABEEABAACCAAAAci")
    other.sheen = { "Ghost", "Ghost" }
    T.eq(CatchRoll.roll(facts(), nil, function() return other end).temperament, "Ornery")
    T.deepEq(other.sheen, { "Ghost", "Ghost" }, "which stays its owner's")
  end)
end)

T.describe("Pity.config and Pity.new", function()
  T.it("config holds K15's guarantees over the natural chances of K13, K41 and K49", function()
    T.deepEq(ns.Pity.config(), { prize = { base = 0.08, cap = 30, units = 8 }, sheen = { base = 0.024964, cap = 300, units = 8 },
      lunker = { base = 0.005, cap = 250, units = 8 }, legendary = { base = 0, cap = 5000, units = 8 } })
  end)

  T.it("new starts an account with no counters", function()
    T.deepEq(ns.Pity.new(), {})
    T.truthy(ns.Pity.new() ~= ns.Pity.new(), "a table of its own for each save")
  end)

  T.it("config is the caller's own", function()
    ns.Pity.config().prize.cap = 1
    T.eq(ns.Pity.config().prize.cap, 30)
  end)
end)

-- What a tooltip shows: fish `count` + 1 is the next one, and fish `within` is certain.
T.describe("Pity.view", function()
  local function view(...)
    local out = {}
    for i, row in ipairs(ns.Pity.view(...)) do
      T.truthy(type(row.label) == "string" and row.label ~= "", row.id .. " has a label")
      out[i] = { row.id, row.count, row.within }
    end
    return out
  end

  T.it("shows each counter with its guarantee, the species' own first", function()
    local pity = { ["prize:6291"] = 29 * 8, ["prize:6303"] = 4 * 8, sheen = 17 * 8, firstSheen = 1, lunker = 249 * 8 }
    T.deepEq(view(pity, 6291, 400), { { "prize", 29, 30 }, { "sheen", 17, 300 }, { "lunker", 249, 250 }, { "legendary", 0, 5000 } })
    T.deepEq(view(pity, nil, 400), { { "sheen", 17, 300 }, { "lunker", 249, 250 }, { "legendary", 0, 5000 } })
  end)

  T.it("shows a new account its first sheen by catch 12", function()
    T.deepEq(view({ sheen = 3 * 8 }, nil, 5)[1], { "sheen", 5, 12 })
    T.deepEq(view({ sheen = 3 * 8 }, nil, 11)[1], { "sheen", 11, 12 })
    T.deepEq(view({ sheen = 3 * 8 }, nil, 40)[1], { "sheen", 11, 12 }, "40 catches with few fish: the next fish is certain")
    T.deepEq(view({}, nil, 0)[1], { "sheen", 0, 12 })
  end)

  T.it("keeps each eighth through repair and counts only whole misses towards the next Prize", function()
    for eighths = 1, 7 do
      local pity = { ["prize:6291"] = 28 * 8 + eighths }
      T.deepEq(ns.Pity.repair(pity), {})
      T.deepEq(view(pity, 6291, 400)[1], { "prize", 28, 30 }, "two more fish")
      T.eq(rollWith({}, {}, pity).forced, nil)
      T.eq(pity["prize:6291"], 29 * 8 + eighths)
      T.deepEq(view(pity, 6291, 400)[1], { "prize", 29, 30 }, "one more fish")
      T.deepEq(rollWith({}, {}, pity).forced, { prize = true })
    end
  end)

  T.it("never shows more misses than the guarantee leaves", function()
    T.deepEq(view({ firstSheen = 1, sheen = 900 * 8, lunker = 250 * 8 }, nil, 400), { { "sheen", 299, 300 }, { "lunker", 249, 250 },
      { "legendary", 0, 5000 } })
  end)

  T.it("changes nothing", function()
    local pity = { sheen = 3 }
    ns.Pity.view(pity, 6291, 5)
    T.deepEq(pity, { sheen = 3 })
  end)
end)

-- Rolls.pity.trial raises for a counter that is no whole number, so one bad number would lose every later catch.
T.describe("Pity.repair", function()
  T.it("sets each damaged counter to 0, says so, and the next fish can be rolled", function()
    local bad = { { "negative", -1 }, { "fractional", 2.5 }, { "text", "12" }, { "NaN", 0 / 0 }, { "infinite", math.huge },
      { "2^53", 9007199254740992 }, { "a table", {} }, { "a boolean", true } }
    for _, b in ipairs(bad) do
      local pity = { ["prize:6291"] = 4, sheen = 5, lunker = b[2], legendary = 6, firstSheen = 1 }
      T.raises(function() CatchRoll.roll(facts(), ns.Util.shallowCopy(pity)) end, nil, b[1])
      T.deepEq(ns.Pity.repair(pity), { "pity.lunker was damaged: now 0" }, b[1])
      T.deepEq(pity, { ["prize:6291"] = 4, sheen = 5, lunker = 0, legendary = 6, firstSheen = 1 }, b[1])
      CatchRoll.roll(facts(), pity)
      T.eq(pity.lunker, 8, b[1])
    end
  end)

  T.it("names every counter it mended, in one order, and leaves a sound table alone", function()
    local pity = { sheen = -1, ["prize:6303"] = 0.5, ["prize:6291"] = "x", lunker = 3 }
    T.deepEq(ns.Pity.repair(pity), { "pity.prize:6291 was damaged: now 0", "pity.prize:6303 was damaged: now 0",
      "pity.sheen was damaged: now 0" })
    T.deepEq(ns.Pity.repair(pity), {})
    T.deepEq(pity, { sheen = 0, ["prize:6303"] = 0, ["prize:6291"] = 0, lunker = 3 })
    T.deepEq(ns.Pity.repair({ legendary = 9007199254740991 }), {}, "the largest number a save may hold")
  end)

  -- living-barrel.md section 7: "No repair grants anything". The mark is there only once a sheen was shown.
  T.it("keeps a damaged first-sheen mark set, so that nobody gets a second first sheen", function()
    for _, mark in ipairs({ "yes", 0, 2, -1, false }) do
      local pity = { firstSheen = mark, sheen = 2 }
      T.deepEq(ns.Pity.repair(pity), { "pity.firstSheen was damaged: now 1" }, tostring(mark))
      T.deepEq(pity, { firstSheen = 1, sheen = 2 }, tostring(mark))
      T.eq(rollWith({}, { n = 40 }, pity).sheen, nil, tostring(mark))
    end
  end)

  T.it("leaves the mark unset on an account that has shown no sheen", function()
    local pity = { sheen = "?" }
    ns.Pity.repair(pity)
    T.deepEq(pity, { sheen = 0 })
  end)

  T.it("gives an empty table for one that is none", function()
    for _, lost in ipairs({ "text", 5, false }) do
      local notes, pity = ns.Pity.repair(lost)
      T.deepEq(notes, { "pity was damaged: now empty" })
      T.deepEq(pity, ns.Pity.new())
    end
    local sound = {}
    local notes, pity = ns.Pity.repair(sound)
    T.deepEq(notes, {})
    T.truthy(pity == sound, "a table is mended where it stands")
  end)
end)
