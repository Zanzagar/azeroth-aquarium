-- What each resident makes in a second, and why: its own rate, its mood, and the bonuses of the moment. Pure.
-- The rules are docs/design/gdd.md:185-189 (K6-K10), :221 (K42), :225 (K46) and :347-350. Implements
-- docs/design/owner-forks.md#decided-rested-spend-2026-12-01 with ns.Rested, and #decided-ground-rules-2026-12-01: a seasonal
-- fish has no production and no power. Food, sets, talents, habitat, Shoaling and a Legend's aura come with later rungs.
-- kinship is the saved list of catches, { at = played second, item = species, or 0 for one that is no fish }, oldest first
-- (docs/design/living-barrel.md section 1). note() and repair() alone write to it, and their caller answers for ns.readOnly.
local _, ns = ...

local Production = {}
ns.Production = Production

-- TUNABLE: numbers that no document gives. Provisional defaults.
Production.TUNABLE = {
  provisional = true,
  kinshipMax = 100, -- catches saved for Kinship: 120 an hour, the most gdd.md:355 plans for, make 60 in its 30 minutes
}

-- Glimmer in a played hour as a Content adult, before any bonus. Every fish on display is an adult in Living Barrel.
function Production.own(facts)
  local K6, K7 = ns.K.K6, ns.K.K7
  if facts.seasonal then return K6.seasonal end
  return K6.tier[facts.tier] * K7.quality[ns.K.K14.tiers[facts.q]] * facts.yield
end

-- The quality from which a fish gives its aura, as facts.q counts it.
local function auraFrom()
  for q, name in ipairs(ns.K.K14.tiers) do
    if name == ns.K.K7.auraFrom then return q end
  end
end

-- What the other fish of its chamber add to a fish's rate (K7), never the fish itself.
-- TUNABLE, no document says it: the auras of several fish add up, and a hungry fish still gives its own.
function Production.aura(list, id)
  local from, sum = auraFrom(), 0
  for _, other in ipairs(list) do
    if other.id ~= id and other.facts.q >= from and not other.facts.seasonal then sum = sum + ns.K.K7.aura end
  end
  return sum
end

-- Every bonus together, capped (K42). kin is both halves of Kinship, rested is 1.5 or 1.
function Production.bonus(kin, rested, aura)
  return math.min(ns.K.K42.cap, (1 + kin) * rested * (1 + aura))
end

-- Whether a catch still counts (K10): "for 30 played min". One from a later second than now does not. Only a save that
-- lost its played clock has one, and no repair grants anything (docs/design/living-barrel.md section 7).
local function holds(catch, now)
  local age = now - catch.at
  return age >= 0 and age < ns.K.K10.minutes * 60
end

-- Takes out of a list, where it stands, each entry that wanted(entry, i) refuses.
local function keep(list, wanted)
  local n = 0
  for i = 1, #list do
    local entry = list[i]
    list[i] = nil
    if wanted(entry, i) then
      n = n + 1
      list[n] = entry
    end
  end
end

-- Brings the catches down to the limit. A fish with enough newer ones of its species to fill K10's caps changes no bonus,
-- now or later. Nor does a catch that is no fish, if enough of any kind last as long. So the oldest of those go. Only past
-- 20 kinds of catch in half an hour can they be too few, and then the oldest of all go.
local function trim(kinship)
  local over = #kinship - Production.TUNABLE.kinshipMax
  if over <= 0 then return end
  local K10, newer, spare = ns.K.K10, {}, {}
  local enough = math.ceil(math.max(K10.cap / K10.perCatch, K10.speciesCap / K10.speciesPerCatch))
  local outlasted = kinship[#kinship - enough].at -- as many as are enough are newer than this one
  for i = #kinship, 1, -1 do
    local catch = kinship[i]
    if catch.item == 0 then
      spare[i] = catch.at <= outlasted
    else
      local n = newer[catch.item] or 0
      spare[i], newer[catch.item] = n >= enough, n + 1
    end
  end
  local function drop(candidate)
    keep(kinship, function(_, i)
      if over <= 0 or not candidate(i) then return true end
      over = over - 1
      return false
    end)
  end
  drop(function(i) return spare[i] end)
  drop(function() return true end)
end

-- A catch, now: item is its species, or 0 for one that is no fish.
function Production.note(kinship, item, now)
  kinship[#kinship + 1] = { at = now, item = item }
  keep(kinship, function(catch) return holds(catch, now) end)
  trim(kinship)
end

-- A number a save may hold (docs/design/living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == math.floor(v) end

-- Mends the catches out of a save where they stand. Returns a list of notes, empty when nothing was wrong. now is the
-- played second: a catch later than that would count once more when the clock comes round to it. rebuilt is true when
-- Clock.repair had to put a new second in `played`: then nobody knows how old any catch is, and none stays.
function Production.repair(kinship, now, rebuilt)
  local rows, damaged, astray, moved, notes = {}, 0, 0, false, {}
  for key, catch in pairs(kinship) do
    if not (sound(key) and key >= 1 and type(catch) == "table" and sound(catch.at) and sound(catch.item)) then
      damaged = damaged + 1
    elseif rebuilt or now and catch.at > now then
      astray = astray + 1
    else
      rows[#rows + 1] = { key = key, catch = catch }
    end
    kinship[key] = nil
  end
  table.sort(rows, function(a, b)
    if a.catch.at ~= b.catch.at then return a.catch.at < b.catch.at end
    return a.key < b.key
  end)
  for i, row in ipairs(rows) do
    kinship[i] = row.catch
    moved = moved or i > 1 and row.key < rows[i - 1].key
  end
  if damaged > 0 then notes[#notes + 1] = "kinship: damaged entries dropped: " .. damaged end
  if astray > 0 then notes[#notes + 1] = "kinship: catches out of step with the clock dropped: " .. astray end
  if moved then notes[#notes + 1] = "kinship: was out of order, now by time" end
  return notes
end

-- Kinship's two halves for a species: what every resident gains from the catches of the last 30 played minutes, and what
-- it gains on top from those of its own species (K10).
function Production.kinship(kinship, item, now)
  local K10, all, own = ns.K.K10, 0, 0
  for _, catch in ipairs(kinship) do
    if holds(catch, now) then
      all = all + 1
      if item ~= 0 and catch.item == item then own = own + 1 end
    end
  end
  return math.min(K10.cap, K10.perCatch * all), math.min(K10.speciesCap, K10.speciesPerCatch * own)
end

-- What each fish of a chamber makes now. list = { { id, facts, output }, ... }: the fish on display alone, since one in the
-- Reserve makes nothing, each with its Resident.facts and the Care.output of its mood. ctx = { kinship, now, fishing, rested }:
-- the saved catches, the played second, Clock.isFishing, and what Rested.spend gave.
-- Returns { [id] = { own, perHour, units } }: Glimmer an hour as an adult that is Content, Glimmer an hour as it is, and
-- the whole units it makes in a second. 3,600,000 units are one Glimmer, so the save needs no fraction.
function Production.rates(list, ctx)
  local rates = {}
  for _, one in ipairs(list) do
    local kin, rested = 0, 1
    if ctx.fishing then -- K46: neither counts otherwise
      local all, species = Production.kinship(ctx.kinship, one.facts.item, ctx.now)
      kin, rested = all + species, ctx.rested
    end
    local own = Production.own(one.facts)
    local perHour = own * one.output * Production.bonus(kin, rested, Production.aura(list, one.id))
    rates[one.id] = { own = own, perHour = perHour, units = math.floor(perHour * 1000 + 0.5) }
  end
  return rates
end
