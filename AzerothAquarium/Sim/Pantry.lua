-- The two-key pantry: which premium foods are open, what one costs, how long it lasts, and the free servings that real cooking
-- gives. Pure.
-- Implements docs/design/owner-forks.md#decided-food-pantry-2026-12-01: "Premium foods cost Glimmer and open by BOTH the real
-- Cooking skill and the Keeper rank (GDD K53)", and "Cooking a real dish is only observed, never consumed, and grants a free
-- serving". The rules are docs/design/gdd.md:231-232 (K52, K53) and :551-552; the foods are Data/Foods.lua. Basic food is always
-- free and is not here: ns.Care.feed.
-- state is the saved `food`: { active = { [chamber's id] = { id = the food's, till = the played second it ends at } },
--   stock = free servings held, week = the server week that cooked counts in, cooked = the servings that its dishes gave }.
-- ctx = { cooking = the Cooking skill, 0 without it, level = the Keeper's, rung = the one that has shipped,
--   played = the played seconds, glimmer = what is in the wallet, useFree = true to take a free serving instead }
-- The caller answers for ns.readOnly.
--   Pantry.newState()                       -> the pantry of a new account
--   Pantry.tier(cooking, level)             -> the highest tier that both keys open, 0 to 5
--   Pantry.open(foodId, ctx)                -> true, or false and the first reason that holds: "unknown" (no such food), "rung"
--       (what it works on has not shipped), "cooking" or "keeper" (the key that is too low)
--   Pantry.dish(state, week)                -> the free servings that a cooked fish dish gave, 0 once the week has given all.
--       week = the number of the server week, 0 when unknown. The caller only saw the dish: no item is used, moved or deleted
--   Pantry.grant(state, n)                  adds free servings that no dish gave, such as a milestone's three chamber-days
--       (docs/design/keepers-path.md:224)
--   Pantry.serve(state, chamber, foodId, ctx) -> the Glimmer for the caller to take out of the wallet, 0 for a free serving; or
--       nil and the first reason that holds, and then nothing has changed: open's, "other" (another food is still there),
--       "serving" (no free one is left; Glimmer never steps in for it) or "glimmer" (not enough)
--   Pantry.active(state, chamber, played)   -> the food's id and the seconds left of it, or nil
--   Pantry.effects(state, chamber, played)  -> { fedMin, kinship, production, growthHours, roe }: what the food adds now, in
--       K52's units, 0 for what it leaves alone. "Once a fry" is ns.Nursery.boost's to keep, and "the next clutch" the caller's
--   Pantry.repair(state, rebuilt)           -> notes. It mends the state where it stands and grants nothing. rebuilt: Clock.repair
--       had to put a new second in `played`, so nobody knows how long any food still had, and none stays
local _, ns = ...

local Pantry = {}
ns.Pantry = Pantry

local ipairs, pairs, tostring, type = ipairs, pairs, tostring, type
local floor, min, sort = math.floor, math.min, table.sort

-- How many of these steps, lowest first, a value has reached.
local function reached(steps, value)
  local n = 0
  while steps[n + 1] and value >= steps[n + 1] do n = n + 1 end
  return n
end

local function cookingTier(cooking) return reached(ns.K.K53.cookingBrackets, cooking) end
local function keeperTier(level) return reached(ns.K.K57.rankLevels, level) end

-- K53.
function Pantry.tier(cooking, level) return min(cookingTier(cooking), keeperTier(level)) end

function Pantry.open(foodId, ctx)
  local food = ns.Foods.byID[foodId]
  if not food then return false, "unknown" end
  if food.rung > ctx.rung then return false, "rung" end
  if cookingTier(ctx.cooking) < food.tier then return false, "cooking" end
  if keeperTier(ctx.level) < food.tier then return false, "keeper" end
  return true
end

function Pantry.newState() return { active = {}, stock = 0, week = 0, cooked = 0, dishes = 0 } end

-- A week before the saved one, or an unknown one, counts as the saved one. A saved week of 0 is one that nobody knew, or that was
-- damaged: what was cooked in it counts in the first week that is known, or its 21 could be had twice.
function Pantry.dish(state, week)
  local K52 = ns.K.K52
  if week > state.week then
    if state.week > 0 then state.cooked = 0 end
    state.week = week
  end
  local credited = min(K52.freeServingsPerDish, K52.freeServingsPerWeek - state.cooked)
  state.cooked, state.stock = state.cooked + credited, state.stock + credited
  return credited
end

function Pantry.grant(state, n) state.stock = state.stock + n end

-- The seconds of a serving: a chamber-day, which counts played hours (docs/design/owner-forks.md:342, X4). So it never runs down
-- while the tank is paused or the player is logged out.
local function servingSec() return ns.Decided.playedHourBreeding.hoursPerServerDay * 3600 end

function Pantry.active(state, chamber, played)
  local had = state.active[chamber]
  if not had or played >= had.till then return nil end
  return had.id, had.till - played
end

-- [T] No document says what a second serving does: the same food adds its time, without a limit, and another one has to wait.
function Pantry.serve(state, chamber, foodId, ctx)
  local ok, reason = Pantry.open(foodId, ctx)
  if not ok then return nil, reason end
  local there, left = Pantry.active(state, chamber, ctx.played)
  if there and there ~= foodId then return nil, "other" end
  local cost = 0
  if ctx.useFree then
    if state.stock < 1 then return nil, "serving" end
    state.stock = state.stock - 1
  else
    cost = ns.Foods.byID[foodId].price
    if ctx.glimmer < cost then return nil, "glimmer" end
  end
  state.active[chamber] = { id = foodId, till = ctx.played + (left or 0) + servingSec() }
  return cost
end

function Pantry.effects(state, chamber, played)
  local out = { fedMin = 0, kinship = 0, production = 0, growthHours = 0, roe = 0 }
  local food = ns.Foods.byID[Pantry.active(state, chamber, played)]
  if food then out[food.effect] = food.amount end
  return out
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == floor(v) end

-- Whether it is a chamber's food that somebody can read.
local function isFood(chamber, had)
  return type(chamber) == "string" and chamber ~= "" and type(had) == "table" and ns.Foods.byID[had.id] ~= nil and sound(had.till)
end

-- A lost number becomes the one that gives least, so a lost count of dishes is a full week's.
function Pantry.repair(state, rebuilt)
  local notes = {}
  local function mend(field, value)
    state[field] = value
    notes[#notes + 1] = "food." .. field .. " was damaged: now " .. (type(value) == "table" and "a new one" or value)
  end
  if type(state.active) ~= "table" then mend("active", {}) end
  local gone = {}
  for chamber, had in pairs(state.active) do
    local why = not isFood(chamber, had) and "damaged" or rebuilt and "out of step with the clock"
    if why then
      state.active[chamber] = nil
      gone[#gone + 1] = "food.active." .. tostring(chamber) .. " was " .. why .. ": now gone"
    end
  end
  sort(gone)
  for _, note in ipairs(gone) do notes[#notes + 1] = note end
  if not sound(state.stock) then mend("stock", 0) end
  if not sound(state.dishes) then mend("dishes", 0) end
  if not sound(state.week) then mend("week", 0) end
  local most = ns.K.K52.freeServingsPerWeek
  if not sound(state.cooked) or state.cooked > most then mend("cooked", most) end
  return notes
end
