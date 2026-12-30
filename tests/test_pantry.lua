-- Sim/Pantry.lua and Data/Foods.lua: which premium foods are open, what they cost, how long one lasts, and the free servings.
-- Implements docs/design/owner-forks.md#decided-food-pantry-2026-12-01: "Premium foods cost Glimmer and open by BOTH the real
-- Cooking skill and the Keeper rank". Rules: docs/design/gdd.md:231-232 (K52, K53) and :551-552; docs/design/owner-forks.md:342
-- (X4: "a "chamber-day" counts played hours"); docs/design/keepers-path.md:224.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local ns = {}
for _, file in ipairs({ "Sim/Pantry.lua", "Data/Constants.lua", "Data/Foods.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end
local Pantry = ns.Pantry

T.describe("The pantry's tier", function()
  -- gdd.md:232: "the lower of the Cooking bracket (1 / 75 / 150 / 225 / 300) and the Keeper rank", which gdd.md:236 puts at
  -- levels 1 / 10 / 20 / 30 / 40.
  T.it("goes up at each edge of either key, once the other allows it", function()
    for _, case in ipairs({ { 0, 0 }, { 1, 1 }, { 74, 1 }, { 75, 2 }, { 149, 2 }, { 150, 3 }, { 224, 3 }, { 225, 4 }, { 299, 4 },
      { 300, 5 } }) do
      T.eq(Pantry.tier(case[1], 50), case[2], "Cooking " .. case[1])
    end
    for _, case in ipairs({ { 1, 1 }, { 9, 1 }, { 10, 2 }, { 19, 2 }, { 20, 3 }, { 29, 3 }, { 30, 4 }, { 39, 4 }, { 40, 5 },
      { 50, 5 } }) do
      T.eq(Pantry.tier(300, case[1]), case[2], "Keeper " .. case[1])
    end
  end)

  T.it("is the lower of the two, whichever that is", function()
    T.eq(Pantry.tier(300, 1), 1, "Cooking 300 on day one")
    T.eq(Pantry.tier(74, 40), 1, "a Master Keeper who hardly cooks")
    T.eq(Pantry.tier(160, 35), 3)
    T.eq(Pantry.tier(0, 50), 0, "no Cooking, no premium food")
  end)
end)

-- An account whose keys and Glimmer are no hindrance once rung 5 has shipped, at played second 1000.
local function facts(change)
  local ctx = { cooking = 300, level = 50, rung = 5, played = 1000, glimmer = 100000 }
  for key, value in pairs(change or {}) do ctx[key] = value end
  return ctx
end

-- Tier 1 to 5, in the order that gdd.md:231 names their effects from the cheapest on; its rung 2 foods first ([T] all).
local FOODS = { "fed", "kinship", "production", "growth", "roe" }

local function opened(change)
  local ids = {}
  for _, food in ipairs(ns.Foods.list) do -- as a window goes through them
    if Pantry.open(food.id, facts(change)) then ids[#ids + 1] = food.id end
  end
  return table.concat(ids, " ")
end

T.describe("A premium food", function()
  -- owner-forks.md:112: "open by BOTH the real Cooking skill and the Keeper rank".
  T.it("is open when both keys reach its tier", function()
    T.eq(opened({ cooking = 300, level = 1 }), "fed")
    T.eq(opened({ cooking = 74, level = 40 }), "fed")
    T.eq(opened({ cooking = 0, level = 50 }), "")
    T.eq(opened({ cooking = 150, level = 29 }), "fed kinship production")
    T.eq(opened({ cooking = 225, level = 30 }), "fed kinship production growth")
    T.eq(opened({ cooking = 300, level = 40 }), "fed kinship production growth roe")
  end)

  -- docs/design/gdd.md section 14: breeding ships with rung 5, so its two foods have nothing to work on before.
  T.it("waits for the rung that ships what it works on", function()
    T.eq(opened({ rung = 2 }), "fed kinship production")
    T.eq(opened({ rung = 4 }), "fed kinship production")
    T.eq(opened({ rung = 1 }), "", "the pantry itself is rung 2's")
  end)

  T.it("says what keeps it closed: its rung, then Cooking, then the Keeper", function()
    for _, case in ipairs({ { "stew", {}, "unknown" }, { "roe", { rung = 2, cooking = 0, level = 1 }, "rung" },
      { "kinship", { cooking = 74, level = 9 }, "cooking" }, { "kinship", { cooking = 75, level = 9 }, "keeper" } }) do
      local ok, reason = Pantry.open(case[1], facts(case[2]))
      T.eq(ok, false, case[3])
      T.eq(reason, case[3])
    end
    T.deepEq({ Pantry.open("kinship", facts({ cooking = 75, level = 10 })) }, { true })
  end)
end)

T.describe("A serving", function()
  -- gdd.md:231: "60-300 Glimmer per chamber-day". The steps between are [T].
  T.it("costs from 60 Glimmer for the first tier to 300 for the last", function()
    for i, price in ipairs({ 60, 120, 180, 240, 300 }) do
      T.eq(Pantry.serve(Pantry.newState(), "brook", FOODS[i], facts({ glimmer = price })), price, FOODS[i])
    end
  end)

  T.it("is refused without the Glimmer for it, and then nothing has changed", function()
    for i, price in ipairs({ 60, 120, 180, 240, 300 }) do
      local state = Pantry.newState()
      T.deepEq({ Pantry.serve(state, "brook", FOODS[i], facts({ glimmer = price - 1 })) }, { nil, "glimmer" }, FOODS[i])
      T.deepEq(state, Pantry.newState())
    end
  end)

  T.it("is refused while its food is closed, for the reason that open gives", function()
    for _, case in ipairs({ { "stew", {}, "unknown" }, { "growth", { rung = 2 }, "rung" }, { "roe", { rung = 2 }, "rung" },
      { "fed", { cooking = 0 }, "cooking" }, { "roe", { level = 39 }, "keeper" } }) do
      local state = Pantry.newState()
      T.deepEq({ Pantry.serve(state, "brook", case[1], facts(case[2])) }, { nil, case[3] }, case[3])
      T.deepEq(state, Pantry.newState())
    end
  end)

  -- owner-forks.md:342 and gdd.md:184: a chamber-day is 2 played hours. So it stands still whenever the played clock does.
  T.it("lasts 7,200 played seconds, to the second", function()
    local state = Pantry.newState()
    Pantry.serve(state, "brook", "fed", facts({ played = 1000 }))
    T.deepEq({ Pantry.active(state, "brook", 1000) }, { "fed", 7200 })
    T.deepEq({ Pantry.active(state, "brook", 8199) }, { "fed", 1 })
    T.deepEq({ Pantry.active(state, "brook", 8200) }, {})
    T.deepEq({ Pantry.active(state, "brook", 100000) }, {})
  end)

  -- [T] No document says what a second serving does.
  T.it("of the food that is there already adds its time to what is left", function()
    local state = Pantry.newState()
    Pantry.serve(state, "brook", "fed", facts({ played = 1000 }))
    T.eq(Pantry.serve(state, "brook", "fed", facts({ played = 1000 })), 60, "at the full price")
    T.deepEq({ Pantry.active(state, "brook", 1000) }, { "fed", 14400 }, "two at once")
    T.eq(Pantry.active(state, "brook", 15399), "fed")
    T.eq(Pantry.active(state, "brook", 15400), nil)
    Pantry.serve(state, "brook", "fed", facts({ played = 15399 }))
    T.deepEq({ Pantry.active(state, "brook", 15400) }, { "fed", 7200 }, "in the last second")
  end)

  T.it("of another food is refused while one is there, and costs nothing", function()
    local state = Pantry.newState()
    Pantry.grant(state, 1)
    Pantry.serve(state, "brook", "fed", facts({ played = 1000 }))
    for _, useFree in ipairs({ false, true }) do
      T.deepEq({ Pantry.serve(state, "brook", "kinship", facts({ played = 8199, useFree = useFree })) }, { nil, "other" })
      T.deepEq(state, { active = { brook = { id = "fed", till = 8200 } }, stock = 1, week = 0, cooked = 0, dishes = 0 })
    end
    T.eq(Pantry.serve(state, "brook", "kinship", facts({ played = 8200 })), 120, "once it is over")
    T.deepEq({ Pantry.active(state, "brook", 8200) }, { "kinship", 7200 }, "with no time of the last one")
  end)

  T.it("is for one chamber alone", function()
    local state = Pantry.newState()
    Pantry.serve(state, "brook", "fed", facts({ played = 1000 }))
    T.eq(Pantry.active(state, "salt", 1000), nil)
    T.eq(Pantry.serve(state, "salt", "kinship", facts({ played = 2000 })), 120)
    T.deepEq({ Pantry.active(state, "brook", 2000) }, { "fed", 6200 })
    T.deepEq({ Pantry.active(state, "salt", 2000) }, { "kinship", 7200 })
  end)
end)

T.describe("A free serving", function()
  -- owner-forks.md:113: "Cooking a real dish is only observed, never consumed, and grants a free serving."
  T.it("comes with each dish cooked, and pays for any open food in place of Glimmer", function()
    local state = Pantry.newState()
    T.eq(Pantry.dish(state, 2900), 1)
    T.eq(Pantry.dish(state, 2900), 1)
    T.eq(state.stock, 2)
    T.eq(Pantry.serve(state, "brook", "roe", facts({ useFree = true, glimmer = 0 })), 0, "the dearest one, with an empty wallet")
    T.deepEq({ Pantry.active(state, "brook", 1000) }, { "roe", 7200 })
    T.eq(state.stock, 1, "one serving less")
    T.eq(Pantry.serve(state, "brook", "roe", facts({ useFree = true })), 0)
    T.deepEq({ Pantry.active(state, "brook", 1000) }, { "roe", 14400 }, "it adds its time as a bought one does")
    T.eq(state.stock, 0)
  end)

  T.it("stays when the player pays", function()
    local state = Pantry.newState()
    Pantry.grant(state, 3)
    T.eq(Pantry.serve(state, "brook", "fed", facts()), 60)
    T.eq(state.stock, 3)
  end)

  T.it("is never replaced by Glimmer when there is none", function()
    local state = Pantry.newState()
    T.deepEq({ Pantry.serve(state, "brook", "fed", facts({ useFree = true })) }, { nil, "serving" })
    T.deepEq(state, Pantry.newState())
  end)

  T.it("opens no food, and stays when its food is closed", function()
    local state = Pantry.newState()
    Pantry.grant(state, 1)
    T.deepEq({ Pantry.serve(state, "brook", "roe", facts({ useFree = true, level = 39 })) }, { nil, "keeper" })
    T.deepEq({ Pantry.serve(state, "brook", "roe", facts({ useFree = true, rung = 2 })) }, { nil, "rung" })
    T.deepEq(state, { active = {}, stock = 1, week = 0, cooked = 0, dishes = 0 })
  end)

  local function cook(state, week, times)
    local credited = 0
    for _ = 1, times do credited = credited + Pantry.dish(state, week) end
    return credited
  end

  -- gdd.md:231: "1 free serving, at most 21 a server week".
  T.it("comes with 21 dishes a server week, and no more", function()
    local state = Pantry.newState()
    T.eq(cook(state, 2900, 20), 20)
    T.eq(Pantry.dish(state, 2900), 1, "the 21st")
    T.eq(Pantry.dish(state, 2900), 0, "the 22nd")
    T.eq(cook(state, 2900, 10), 0)
    T.eq(state.stock, 21)
    T.eq(cook(state, 2901, 30), 21, "the next week")
    T.eq(state.stock, 42, "those held do not expire")
  end)

  T.it("counts against the week when it is cooked, not when it is eaten", function()
    local state = Pantry.newState()
    cook(state, 2900, 21)
    Pantry.serve(state, "brook", "fed", facts({ useFree = true }))
    T.eq(Pantry.dish(state, 2900), 0)
    T.eq(state.stock, 20)
  end)

  -- keepers-path.md:224: a milestone's Provision is "3 chamber-days of an unlocked premium food".
  T.it("comes with a milestone too, outside the week's 21", function()
    local state = Pantry.newState()
    Pantry.grant(state, 3)
    T.eq(cook(state, 2900, 22), 21)
    Pantry.grant(state, 3)
    T.eq(state.stock, 27)
  end)

  -- living-barrel.md section 7: 0 is a time that nobody knew, and a server's clock can be put back.
  T.it("begins no new week when the clock goes back or nobody knows the time", function()
    local state = Pantry.newState()
    cook(state, 2900, 21)
    T.eq(Pantry.dish(state, 2899), 0, "a week earlier")
    T.eq(Pantry.dish(state, 0), 0, "at no known time")
    T.eq(Pantry.dish(state, 2900), 0, "and back")
    state = Pantry.newState()
    T.eq(cook(state, 0, 5), 5)
    T.eq(cook(state, 2900, 21), 16, "what came before the first known week counts in it")
  end)
end)

local NOTHING = { fedMin = 0, kinship = 0, production = 0, growthHours = 0, roe = 0 }

T.describe("What a food does", function()
  -- gdd.md:231, in the units of Data/Constants.lua: "+15 %" is 0.15, and "+10 points" of Kinship 0.10.
  T.it("is one thing for its chamber, while it lasts", function()
    for i, want in ipairs({ { "fedMin", 60 }, { "kinship", 0.10 }, { "production", 0.15 }, { "growthHours", 2 }, { "roe", 1 } }) do
      local state, expected = Pantry.newState(), {}
      for key in pairs(NOTHING) do expected[key] = 0 end
      expected[want[1]] = want[2]
      Pantry.serve(state, "brook", FOODS[i], facts({ played = 1000 }))
      T.deepEq(Pantry.effects(state, "brook", 1000), expected, FOODS[i])
      T.deepEq(Pantry.effects(state, "brook", 8199), expected, "to its last second")
      T.deepEq(Pantry.effects(state, "brook", 8200), NOTHING, "and then no more")
      T.deepEq(Pantry.effects(state, "salt", 1000), NOTHING, "nor anywhere else")
    end
  end)

  T.it("grows no larger with a second serving", function()
    local state = Pantry.newState()
    for _ = 1, 2 do Pantry.serve(state, "brook", "production", facts()) end
    T.eq(Pantry.effects(state, "brook", 1000).production, 0.15)
  end)

  T.it("is nothing in a chamber without food, and asking changes no save", function()
    local state = Pantry.newState()
    T.deepEq(Pantry.effects(state, "brook", 0), NOTHING)
    Pantry.active(state, "brook", 0)
    T.deepEq(state, Pantry.newState())
  end)
end)

-- living-barrel.md section 7: a repair mends what is damaged where it stands, and grants nothing.
T.describe("A repair of the pantry", function()
  local function saved(change)
    local state = { active = { brook = { id = "fed", till = 8200 } }, stock = 2, week = 2900, cooked = 5, dishes = 66 }
    for key, value in pairs(change or {}) do state[key] = value end
    return state
  end
  local BAD = { -1, 0.5, 0 / 0, 1 / 0, 2 ^ 53, "3", true, {} }

  T.it("leaves a sound one as it is, and says nothing", function()
    for _, state in ipairs({ Pantry.newState(), saved(), saved({ cooked = 21 }), saved({ stock = 5000 }) }) do
      local before = { active = {}, stock = state.stock, week = state.week, cooked = state.cooked, dishes = state.dishes }
      for chamber, had in pairs(state.active) do before.active[chamber] = { id = had.id, till = had.till } end
      T.deepEq(Pantry.repair(state), {})
      T.deepEq(state, before)
    end
  end)

  T.it("makes a lost number the one that gives least", function()
    for _, case in ipairs({ { "stock", 0 }, { "week", 0 }, { "cooked", 21 }, { "dishes", 0 } }) do
      local field, mended = case[1], case[2]
      local function check(value)
        local state, expected = saved(), saved({ [field] = mended })
        state[field] = value
        T.deepEq(Pantry.repair(state), { "food." .. field .. " was damaged: now " .. mended }, tostring(value))
        T.deepEq(state, expected, field .. " " .. tostring(value))
        T.deepEq(Pantry.repair(state), {}, "once is enough")
      end
      check(nil)
      for _, value in ipairs(BAD) do check(value) end
    end
    local state = saved({ cooked = 22 })
    T.eq(#Pantry.repair(state), 1, "more than a week gives")
    T.eq(state.cooked, 21)
  end)

  T.it("gives no second 21 servings to a week that lost its number", function()
    local state = saved({ week = "2900", cooked = 21 })
    Pantry.repair(state)
    T.eq(Pantry.dish(state, 2900), 0)
    T.eq(Pantry.dish(state, 2901), 1, "but the next week is a new one")
  end)

  T.it("takes away a food that nobody can read, and no other", function()
    local function check(chamber, had, note)
      local state = saved()
      state.active[chamber] = had
      T.deepEq(Pantry.repair(state), { note }, note)
      T.deepEq(state, saved(), note)
    end
    for _, had in ipairs({ 5, "fed", {}, { id = "stew", till = 9000 }, { till = 9000 }, { id = "fed" } }) do
      check("salt", had, "food.active.salt was damaged: now gone")
    end
    for _, value in ipairs(BAD) do check("salt", { id = "fed", till = value }, "food.active.salt was damaged: now gone") end
    check("", { id = "fed", till = 9000 }, "food.active. was damaged: now gone")
    check(1, { id = "fed", till = 9000 }, "food.active.1 was damaged: now gone")

    local state = saved()
    state.active.twilight, state.active.salt = 1, 2
    T.deepEq(Pantry.repair(state), { "food.active.salt was damaged: now gone", "food.active.twilight was damaged: now gone" },
      "one note each, in the same order every time")
  end)

  T.it("makes a lost list of foods an empty one", function()
    for _, lost in ipairs({ false, 7, "brook" }) do
      local state = saved()
      state.active = lost or nil
      T.deepEq(Pantry.repair(state), { "food.active was damaged: now a new one" })
      T.deepEq(state, { active = {}, stock = 2, week = 2900, cooked = 5, dishes = 66 })
    end
  end)

  -- Clock.repair can put a new second in `played`. A food would then last for as long as the clock had run before.
  T.it("ends every food when the played clock had to be rebuilt", function()
    local state = saved()
    T.deepEq(Pantry.repair(state, true), { "food.active.brook was out of step with the clock: now gone" })
    T.deepEq(state, { active = {}, stock = 2, week = 2900, cooked = 5, dishes = 66 })
  end)
end)
