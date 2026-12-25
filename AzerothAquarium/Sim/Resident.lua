-- One fish: its quality as a readable sum, the facts the other sims need, and whether a saved record is sound.
-- Implements docs/design/brief.md#decided-brief-2026-12-01 ("a robust progression and rarity system"). The rules are
-- docs/design/gdd.md:192-193, :271 and :300; the record and its flags are docs/design/living-barrel.md sections 1 and 7.
-- Pure: no WoW API, no clock, no rolls. Resident.set alone writes, into the record it is given, so its caller answers for
-- ns.readOnly.
--   Resident.GRADES, POINTS       the seven grades and what each is worth
--   Resident.quality(look)        -> q (1 Common to 5 Legendary), score, parts = { { name, points }, ... }
--       look = { grade, hardy, sheen = nil, "Opaline", "Gleam" or "Ghost", pair = true for a matched mythic pair, bloated }
--   Resident.sum(q, score, parts) -> "Rare 8 = Hefty 3 + Hardy 1 + Gleam 4"
--   Resident.style(temperament)   -> a key of ns.Motion.STYLES
--   Resident.traits(genome)       -> { hardy, temperament, sheen, mark, pair, carrier, yield }, as in facts(); plain traits for nil
--   Resident.new(roll, at, origin) -> a record for the save, from ns.CatchRoll's result
--   Resident.has(r, flag), Resident.set(r, flag)      flag = "bloated", "seeded" or "forced"
--   Resident.check(r)             -> true, or nil and why: "not a table" or "bad <field>"
--   Resident.facts(r)             -> a new table; it never raises for a record that check() accepts
--       { item, tier, q, score, parts, grade, w, hardy, temperament, sheen, mark, pair, carrier, yield, style, seasonal,
--         bloated, seeded, forced, lunker, unreadable }
--       sheen is nil on a plain fish. mark names the mark of a matched pair. carrier: the fish carries a mark without
--       being a matched pair; it glints at night, and which mark it is stays hidden until it is studied (K21), so mark is nil.
--       unreadable: the traits string cannot be read. Then the traits are plain ones, score and parts hold only what the
--       record itself says (grade, Bloated), and q is the saved one, so the three need not agree.
local _, ns = ...

local Resident = {}
ns.Resident = Resident

local floor, error, ipairs, tostring, type = math.floor, error, ipairs, tostring, type

-- This file loads before ns.K, so K13's points and K14's Lunker grade stand here again.
Resident.GRADES = { "Runt", "Slight", "Sound", "Hefty", "Prize", "Colossal", "Lunker" }
Resident.POINTS = { 0, 1, 2, 3, 5, 7, 10 }

-- TUNABLE: what no document gives. Provisional defaults.
Resident.TUNABLE = {
  provisional = true,
  -- gdd.md:416 lets the temperament choose the swim style, but no document says which one.
  style = { Placid = "drifter", Shoaling = "midwater", Curious = "surface", Flighty = "darter", Ornery = "lurker" },
  otherStyle = "midwater", -- as ns.Motion falls back
  plain = { temperament = "Curious", yield = 1.0 }, -- traits that cannot be read: the middle temperament, the mean yield
}

local UNCOMMON = 2 -- its place in K14's tiers
local BLOATED = "Bloated" -- the one part that is shown though it is worth nothing
local FLAGS = { bloated = 1, seeded = 2, forced = 4 }
local MAX = 9007199254740991 -- 2^53 - 1, the largest whole number a save may hold

local function isWhole(v, lo, hi) return type(v) == "number" and v >= lo and v <= hi and v == floor(v) end

local function tierOf(score)
  local q = 1
  for tier, from in ipairs(ns.K.K14.tierFrom) do
    if score >= from then q = tier end
  end
  return q
end

function Resident.quality(look)
  local K14 = ns.K.K14
  local parts, score = {}, 0
  local function add(name, points)
    parts[#parts + 1] = { name, points }
    score = score + points
  end
  add(Resident.GRADES[look.grade], Resident.POINTS[look.grade])
  if look.hardy then add("Hardy", K14.hardy) end
  if look.sheen then add(look.sheen, K14.sheen[look.sheen]) end
  if look.pair then add("Matched pair", K14.mythicPair) end
  local q = tierOf(score)
  if look.bloated then
    add(BLOATED, 0)
    if q < UNCOMMON then q = UNCOMMON end
  end
  return q, score, parts
end

function Resident.sum(q, score, parts)
  local shown = {}
  for _, part in ipairs(parts) do
    -- With a score of 0 no part is worth anything, so the grade stands alone and is shown.
    if part[2] ~= 0 or score == 0 or part[1] == BLOATED then shown[#shown + 1] = part[1] .. " " .. part[2] end
  end
  return ns.K.K14.tiers[q] .. " " .. score .. " = " .. table.concat(shown, " + ")
end

function Resident.style(temperament)
  return Resident.TUNABLE.style[temperament] or Resident.TUNABLE.otherStyle
end

-- Damaged flags read as none, which is what ns.Aquarium.repair makes them.
local function flagsOf(r) return isWhole(r.flags, 0, MAX) and r.flags or 0 end

function Resident.has(r, flag)
  local value = FLAGS[flag]
  if not value then error("Resident: no flag " .. tostring(flag), 2) end
  return floor(flagsOf(r) / value) % 2 == 1
end

function Resident.set(r, flag)
  if not Resident.has(r, flag) then r.flags = flagsOf(r) + FLAGS[flag] end
end

-- Wild catches arrive adult (gdd.md:313). ns.Care sets fedUntil when the fish enters the tank. The origin is copied field
-- by field: whatever else the caller's table holds, such as the character's name, must never reach the save.
function Resident.new(roll, at, origin)
  local slot = origin.slot
  if slot == 0 then slot = nil end
  local r = { item = roll.item, at = at, grade = roll.grade, w = roll.w, q = roll.q, traits = roll.traits,
    stage = 3, careSec = 0, fedUntil = 0, makeUntil = 0, acc = 0, flags = 0,
    origin = { map = origin.map or 0, ts = origin.ts or 0, n = origin.n or 0, who = origin.who or 0, slot = slot } }
  if roll.bloated then Resident.set(r, "bloated") end
  if roll.forced then Resident.set(r, "forced") end
  return r
end

-- Only what a fish cannot be without, with its largest value (living-barrel.md section 7). ns.Aquarium.repair mends the
-- rest, and a later rung may have saved places, stages, flags and fields that this one does not know.
local NEEDED = { { "item", MAX }, { "grade", #Resident.GRADES }, { "w", MAX }, { "q", 5 }, { "stage", 3 } }

function Resident.check(r)
  if type(r) ~= "table" then return nil, "not a table" end
  for _, field in ipairs(NEEDED) do
    if not isWhole(r[field[1]], 1, field[2]) then return nil, "bad " .. field[1] end
  end
  if type(r.traits) ~= "string" then return nil, "bad traits" end
  return true
end

-- No hidden trait but the yield leaves here.
function Resident.traits(genome)
  if not genome then
    local plain = Resident.TUNABLE.plain
    return { hardy = false, temperament = plain.temperament, pair = false, carrier = false, yield = plain.yield }
  end
  local seen = ns.Genetics.express(ns.Genes.defs, genome)
  local a, b = genome.mark[1], genome.mark[2]
  local marked = a ~= "none" or b ~= "none"
  local pair = marked and a == b
  return { hardy = seen.hardiness == "Hardy", temperament = seen.temperament, sheen = seen.sheen ~= "Plain" and seen.sheen or nil,
    mark = pair and a or nil, pair = pair, carrier = marked and not pair, yield = seen.yield }
end

function Resident.facts(r)
  local species = ns.Species.of(r.item)
  local genome = ns.Genetics.deserialize(ns.Genes.defs, r.traits)
  local f = Resident.traits(genome)
  f.item, f.tier, f.seasonal = r.item, species.tier, species.seasonal == true
  f.grade, f.w, f.lunker = r.grade, r.w, r.grade == #Resident.GRADES
  f.bloated, f.seeded, f.forced = Resident.has(r, "bloated"), Resident.has(r, "seeded"), Resident.has(r, "forced")
  f.style, f.unreadable = Resident.style(f.temperament), genome == nil
  f.q, f.score, f.parts = Resident.quality(f)
  if f.unreadable then f.q = r.q end
  return f
end
