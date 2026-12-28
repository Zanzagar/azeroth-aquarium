-- The Wildborn echo: roe that were restocked leave a line in their water, and now and then a wild catch there has traits of it.
-- Implements docs/design/owner-forks.md#decided-breeding-2026-12-01 (inherited traits). The rule is docs/design/gdd.md:224 (K45)
-- and :441; its source is docs/design/pitches/living-tank.md:103.
-- Pure: no WoW API, no clock. Only the state it is given is written to; the caller answers for ns.readOnly.
--
-- state = the save's `echo`, a list with the oldest line first: { { item = a species' id, page = a page's id (ns.Pages),
-- traits = the traits of the roe, untilDay = the last server day that counts }, ... }.
-- day = ns.Clock.day. These days go by while nobody plays too, as docs/design/keepers-path.md:36 names, and no window counts them
-- down. It is 0 until the first login learns the server's: a line made before that is over with it.
--   Echo.newState()             -> the `echo` of a new account
--   Echo.add(state, roe, day)   -> true, or nil and "seasonal" (a seasonal fish makes no line), "page" (the water has none) or
--       "unreadable" (traits that ns.Genes.defs cannot read), and then nothing has changed.
--       roe = { item, page, traits }, a row of what ns.Nursery.hatch restocked, with the page it went to. Of a whole clutch the
--       last one counts
--   Echo.apply(state, catch)    -> genome, line. catch = { item, page, genome = the wild one, day, seed = the catch's }. item: a
--       Bloated fish counts as its species. page: nil in water without one.
--       line = { item, page, left } when it took from that line, and then the genome is a new one. Else nil and the same genome.
--       It changes traits alone, and knows no grade, weight or Lunker. Call it from the `alter` of ns.CatchRoll.roll, which has the
--       wild genome and the seed (living-barrel.md section 6). What comes after that sees the fish as it is then: a Hardy from the
--       line is worth its point (K14), and the guarantee of a Legendary goes by the quality with it
--       A catch with a line is self-reported (docs/design/gdd.md:605), and its card says that it descends from the player's line.
--       It draws from two streams of its own, so that no other roll of the catch moves: seedFrom(seed, "echo") for whether, and
--       seedFrom(seed, "echo traits") for which traits
--   Echo.lines(state, day)      -> { { item, page, left }, ... }, those that still count. left: the days after this one, 0 on the last
--   Echo.prune(state, day)      takes the lines out of the save whose days are over
--   Echo.repair(state)          -> notes. It drops what nobody can use, traits of other gene definitions among it, and a note says why.
--       It grants nothing. A species or a page that this version does not know stays
local _, ns = ...

local Echo = {}
ns.Echo = Echo

local floor, ipairs, pairs, sort, tostring, type = math.floor, ipairs, pairs, table.sort, tostring, type

-- TUNABLE [T]: what no document gives. Provisional defaults. More rules of the same kind are at isLive, take and Echo.add.
Echo.TUNABLE = {
  provisional = true,
  -- No catch takes these from a line. The sheen: K15 counts the catches without one, and ns.CatchRoll rolls it afterwards. The mark:
  -- it comes from the wild, from breeding and from the matching chamber.
  never = { sheen = true, mark = true },
}

function Echo.newState() return {} end

-- [T] The day of the restocking is day 0, so that the player has 30 whole days after it.
local function isLive(line, day) return day <= line.untilDay end

local function placeOf(state, item, page)
  for i, line in ipairs(state) do
    if line.item == item and line.page == page then return i end
  end
end

local function shown(line, day) return { item = line.item, page = line.page, left = line.untilDay - day } end

-- [T] The same species and page again renews the days and takes the newer traits, and a line beyond the most replaces the oldest.
function Echo.add(state, roe, day)
  local species, K45 = ns.Species.of(roe.item), ns.K.K45
  if species.seasonal then return nil, "seasonal" end -- owner-forks.md:103: it has no power
  if not roe.page then return nil, "page" end
  if not ns.Genetics.deserialize(ns.Genes.defs, roe.traits) then return nil, "unreadable" end
  local place = placeOf(state, species.id, roe.page)
  if place then table.remove(state, place) end
  ns.Util.pushCapped(state, { item = species.id, page = roe.page, traits = roe.traits, untilDay = day + K45.days }, K45.maxLines)
  return true
end

-- [T] Half of the twelve traits, both copies of each, out of the ten that a line gives. Each is as likely as the others.
local function take(genome, from, rng)
  local loci, open = ns.Genes.defs.loci, {}
  for _, locus in ipairs(loci) do
    if not Echo.TUNABLE.never[locus.name] then open[#open + 1] = locus.name end
  end
  local mixed = ns.Util.shallowCopy(genome)
  for _, trait in ipairs(ns.Rolls.sample(rng, open, floor(#loci * ns.K.K45.traitShare))) do mixed[trait] = from[trait] end
  return mixed
end

function Echo.apply(state, catch)
  local place, genome = placeOf(state, ns.Species.of(catch.item).id, catch.page), catch.genome
  local line = place and state[place]
  if not line or not isLive(line, catch.day) then return genome end
  local Rolls = ns.Rolls
  local function stream(purpose) return Rolls.newStream(Rolls.seedFrom(catch.seed, purpose)) end
  if not Rolls.chance(stream("echo"), ns.K.K45.chance) then return genome end
  local from = ns.Genetics.deserialize(ns.Genes.defs, line.traits)
  if not from then return genome end
  return take(genome, from, stream("echo traits")), shown(line, catch.day)
end

function Echo.lines(state, day)
  local lines = {}
  for _, line in ipairs(state) do
    if isLive(line, day) then lines[#lines + 1] = shown(line, day) end
  end
  return lines
end

function Echo.prune(state, day)
  for i = #state, 1, -1 do
    if not isLive(state[i], day) then table.remove(state, i) end
  end
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == floor(v) end

local function isCount(v) return sound(v) and v > 0 end

-- Why nobody can use what stands at this place, or nil.
local function faultOf(place, line)
  local isLine = isCount(place) and type(line) == "table" and isCount(line.item) and type(line.page) == "string" and sound(line.untilDay)
  if not isLine then return "damaged" end
  local species = ns.Species.of(line.item)
  if species.seasonal or species.id ~= line.item then return "its fish makes no line" end
  local genome, why = ns.Genetics.deserialize(ns.Genes.defs, line.traits)
  return not genome and why or nil
end

-- From the newest line to the oldest, so that of two in one place, or of too many, the older one goes, as in Echo.add.
function Echo.repair(state)
  local places, kept, notes = {}, {}, {}
  for place in pairs(state) do places[#places + 1] = place end
  sort(places, function(a, b)
    local isNumber = type(a) == "number"
    if isNumber ~= (type(b) == "number") then return isNumber end
    if isNumber then return a < b end
    return tostring(a) < tostring(b)
  end)
  for i = #places, 1, -1 do
    local place = places[i]
    local line = state[place]
    local why = faultOf(place, line) or placeOf(kept, line.item, line.page) and "a newer one is there"
      or #kept >= ns.K.K45.maxLines and "too many"
    if why then notes[#notes + 1] = "echo." .. tostring(place) .. " was dropped: " .. why else table.insert(kept, 1, line) end
    state[place] = nil
  end
  for i, line in ipairs(kept) do state[i] = line end
  return notes
end
