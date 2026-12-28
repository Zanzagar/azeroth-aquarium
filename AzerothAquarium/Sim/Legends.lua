-- Rumours from innkeepers, and the trail to a page's Legend. Pure.
-- Implements docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01: "innkeepers share rumours of missing fish". The rules are
-- K40 and K64 (docs/design/gdd.md:219, :243), docs/design/gdd.md:191, :465-468 and :555, and docs/design/keepers-path.md:203-207.
--
-- state is the account's save, or any table with these parts of it. The caller answers for ns.readOnly.
--   codex.rumours = { { item, page, legend }, ... }, the oldest first. legend: whether it names the page's Legend, or just a fish
--   codex.visits  = how many inn visits there were
--   codex.pages[page].sign = true once the trail has its sign, else nil. .legend = the id of the resident that is its Legend
--       (gdd.md:756): nil until it is caught, 0 until somebody tells Legends.settled. A Legend also writes the page's third star
--   codex.species = ns.Codex's records: the species that the account has. Without it, none. A Legend makes its species' best q a 5
--   pity["legend:" .. page] = the catches since the sign that were not the Legend. ns.Pity.repair mends it
-- ctx = { level = the Keeper's, seed = the save's, pages = { row, ... }, talents = what ns.Talents.effects gives or nil, rng = a stream
--   of this catch's own, p11 = false once it is certain that nobody can recognise an innkeeper (probe P11) }
--   row = { id, skill = the page's, 1 to 6 or nil, stars, visited = whether the account was there, missing = what ns.Codex.missing
--     gives, nil for a page of a later version too, also = the page's other fish (ns.Pages), legend = { item, name } or nil }.
--     visit reads all rows, always in one order such as that of ns.Pages.all. The others read only the row of their page, and neither
--     `missing` nor `also`. A page without a row has no Legend.
-- The same state and ctx give the same answer. Only visit reads the seed, and only caught rng: 1 draw for a roll, else none.
--   Legends.newState()              -> no rumour, no visit, no page
--   Legends.visit(state, ctx)       -> the rumour that this inn visit brings, a copy; or nil. One comes while fewer than three hold,
--       and one more for each rank of Tall Tales. Its choice, each step only when the one before has nothing: a Legend at Keeper 15 and
--       two stars [T], whose rumour is its trail's sign; a missing fish of a page that the account has visited; one of another page; and
--       in the same way one of the pages' other fish [T]. It is always a species that the Codex lacks altogether, and never a seasonal
--       one. Within a step every pair of a fish and its page is as likely [T].
--       A rumour never expires, and no two name the same thing. No rumour names a fish that its page has given up, since 150 catches
--       there found none (K61). [T] One that was told before still holds but takes no place: else three fish that Forever does not have
--       would end all rumours, and with them every trail.
--   Legends.wants(state, item)      -> whether a rumour names this fish, for ns.KeepRule.decide. Ask before Legends.caught. In any
--       water, since a species is new wherever it bites. Not for a plain fish of a Legend's species: a trail takes up to 200 of them.
--   Legends.caught(state, catch, ctx) -> { rumour, double, legend, forced, signed, glimmer, xp }. One live fish, after ns.Codex.record.
--       catch = { item = the species, page = the page's id or nil, paid = what ns.Codex.record says: it earns the species' reward,
--         lunker }
--       rumour: the one that this catch ended, or nil. double: it doubles the species' reward.
--       legend: nil, or { item, page, name, q = 5, scale, plaque }: this fish is the page's Legend, once an account. The caller marks
--         its resident with legend = true, which ns.Look and ns.RenderGate read, and hangs the plaque under that key
--         (ns.Collections.plaque).
--       forced: only the guarantee made it bite. signed: this Lunker is the page's sign, as it can be only when p11 is false.
--       glimmer, xp: what all of this adds to ns.Codex.reward, the third star with Field Notes included.
--       A Legend also restarts the count for a Legendary (K15), as any other Legendary does.
--   Legends.settled(state, page, id) -> whether it wrote down that the page's Legend is resident `id`. nil, for a fish that found no
--       room, changes nothing: the Legend stays caught
--   Legends.sign(state, page)       the page has its sign. visit and caught call it themselves
--   Legends.trail(state, page, ctx) -> "none" (no Legend here, or the page has given its fish up: K61), "locked" (below Keeper 15 or
--       two stars), "needsSign", "open" or "done"
--   Legends.hover(state, page, ctx) -> how many catches are left to the guarantee, that one included; nil when the trail is not open
--   Legends.config(skill, talents)  -> what ns.Rolls.pity takes
--   Legends.repair(state)           -> notes. After ns.Codex.repair. It mends the state where it stands and grants nothing
local _, ns = ...

local Legends = {}
ns.Legends = Legends

local ipairs, pairs, tostring, type = ipairs, pairs, tostring, type
local floor, max, min, remove, sort = math.floor, math.max, math.min, table.remove, table.sort

-- TUNABLE [T]: numbers that no document gives. Provisional defaults.
Legends.TUNE = {
  provisional = true,
  -- K40 has a chance for each of six skill bands, and no source gives a band for three zones (Data/Pages.lua). They are paid as the
  -- middle waters, bands 2 to 4, so their Legend bites as in the middle one of those.
  bandWithoutSkill = 3,
}

local LEGENDARY = 5 -- its place in K14's tiers
local MOST = 2 ^ 53 - 1 -- the highest number that a save holds (docs/design/living-barrel.md section 1)

function Legends.newState() return { codex = { rumours = {}, visits = 0, pages = {} }, pity = {} } end

local function amount(talents, effect) return talents and talents[effect] or 0 end
local function talent(ctx, effect) return amount(ctx.talents, effect) end

-- The key of the page's counter in the save's `pity`, and of its plaque on the Trophy Wall.
local function keyOf(page) return "legend:" .. page end

function Legends.config(skill, talents)
  local K40, band = ns.K.K40, skill or Legends.TUNE.bandWithoutSkill
  return { base = K40.rollByBand[band] * (1 + amount(talents, "legendRollShare")),
    cap = K40.guaranteedByBand[band] + amount(talents, "legendWithin") }
end

-- Such a fish is neither a Legend nor worth a rumour: it has no reward to double (K12, K40).
local function isSeasonal(item) return ns.Species.of(item).seasonal == true end

-- What the caller says of this page, or nil.
local function rowOf(ctx, page)
  for _, row in ipairs(ctx.pages) do
    if row.id == page then return row end
  end
end

-- The page's entry in the save. A new one is as ns.Codex makes it.
local function entryOf(codex, page)
  codex.pages[page] = codex.pages[page] or { stars = 0, seen = {}, best = {} }
  return codex.pages[page]
end

-- Whether the page stopped asking for this fish because nobody found one there (K61).
local function isGivenUp(entry, item)
  return entry ~= nil and entry.opt ~= nil and entry.opt[item] ~= nil and not entry.seen[item]
end

function Legends.sign(state, page) entryOf(state.codex, page).sign = true end

function Legends.trail(state, page, ctx)
  local K40, row, entry = ns.K.K40, rowOf(ctx, page), state.codex.pages[page]
  if entry and entry.legend ~= nil then return "done" end
  if not row or not row.legend or isSeasonal(row.legend.item) or isGivenUp(entry, row.legend.item) then return "none" end
  if ctx.level < K40.fromKeeper or row.stars < K40.pageStars then return "locked" end
  return entry and entry.sign and "open" or "needsSign"
end

-- The Codex's record of a species, or nil.
local function recordOf(codex, item) return codex.species and codex.species[item] end

-- Whether the Codex has the species, be it from the old captures (docs/design/consolidation.md:410).
local function isKnown(codex, item)
  local record = recordOf(codex, item)
  return record ~= nil and record.n > 0
end

local function has(list, item)
  for _, each in ipairs(list or {}) do
    if each == item then return true end
  end
  return false
end

-- Whether a rumour still says something: a Legend's always does, and a fish's until its page has given the fish up.
local function stands(rumour, ctx)
  local row = rowOf(ctx, rumour.page)
  return rumour.legend or not row or not row.missing or has(row.missing, rumour.item) or has(row.also, rumour.item)
end

-- What the rumours that stand name, and how many they are: { n, fish = { [item] = true }, legends = { [page] = true } }.
local function namedBy(rumours, ctx)
  local named = { n = 0, fish = {}, legends = {} }
  for _, rumour in ipairs(rumours) do
    if stands(rumour, ctx) then
      named.n = named.n + 1
      if rumour.legend then named.legends[rumour.page] = true else named.fish[rumour.item] = true end
    end
  end
  return named
end

-- The Legends that a rumour can name, in the pages' order.
local function legendsToName(state, ctx, named)
  local pool = {}
  for _, row in ipairs(ctx.pages) do
    local trail = Legends.trail(state, row.id, ctx)
    if (trail == "needsSign" or trail == "open") and not named.legends[row.id] then
      pool[#pool + 1] = { item = row.legend.item, page = row.id, legend = true }
    end
  end
  return pool
end

-- The fish that a rumour can name, in the pages' order: those in this list of the visited pages, or of the others.
local function fishToName(codex, ctx, named, list, isVisited)
  local pool = {}
  for _, row in ipairs(ctx.pages) do
    if (row.visited == true) == isVisited then
      for _, item in ipairs(row[list] or {}) do
        if not named.fish[item] and not isKnown(codex, item) and not isSeasonal(item) then
          pool[#pool + 1] = { item = item, page = row.id, legend = false }
        end
      end
    end
  end
  return pool
end

local function isOfFish(rumour, item) return not rumour.legend and rumour.item == item end
local function isOfLegend(rumour, page) return rumour.legend and rumour.page == page end

-- Takes out the first rumour that is one, and returns it; or nil.
local function take(rumours, isOne, of)
  for i, rumour in ipairs(rumours) do
    if isOne(rumour, of) then return remove(rumours, i) end
  end
end

-- Whether another rumour may come. K64's three count all that stand, so a Legend's rumour, and with it the sign of its trail, waits too
-- while three rumours of fish hold. That is the rule as it is written; this function is the one place that says so.
local function hasRoom(named, ctx) return named.n < ns.K.K64.maxHeld + talent(ctx, "rumoursHeld") end

function Legends.visit(state, ctx)
  if ctx.p11 == false then return nil end
  local codex = state.codex
  codex.visits = min(codex.visits + 1, MOST)
  local named = namedBy(codex.rumours, ctx)
  if not hasRoom(named, ctx) then return nil end
  local pool = legendsToName(state, ctx, named)
  for _, list in ipairs({ "missing", "also" }) do
    if #pool == 0 then pool = fishToName(codex, ctx, named, list, true) end
    if #pool == 0 then pool = fishToName(codex, ctx, named, list, false) end
  end
  if #pool == 0 then return nil end
  local rng = ns.Rolls.newStream(ns.Rolls.seedFrom(ctx.seed, "rumour", codex.visits))
  local rumour = pool[1 + floor(rng() * #pool)]
  if rumour.legend then
    Legends.sign(state, rumour.page)
  else
    take(codex.rumours, isOfFish, rumour.item) -- one that no longer stands
  end
  codex.rumours[#codex.rumours + 1] = rumour
  return ns.Util.shallowCopy(rumour)
end

function Legends.wants(state, item)
  for _, rumour in ipairs(state.codex.rumours) do
    if isOfFish(rumour, item) then return true end
  end
  return false
end

-- One roll for the page's Legend, 1 draw. Returns whether it bit, and whether only the guarantee made it.
local function roll(state, row, ctx)
  return ns.Rolls.pity.trial(ctx.rng, Legends.config(row.skill, ctx.talents), state.pity, keyOf(row.id))
end

-- What the third star pays: five times the first one (K12), and Field Notes adds to its Glimmer as to any star's.
local function starPay(page, ctx)
  if not ns.Pages.byID[page] then return 0, 0 end
  local glimmer, xp = ns.Codex.reward(false, { id = page, from = 0, to = 1 })
  local times = ns.K.K12.threeStarMult
  return floor(times * glimmer * (1 + talent(ctx, "starGlimmerShare")) + 0.5), times * xp
end

function Legends.caught(state, catch, ctx)
  local codex, page, item = state.codex, catch.page, catch.item
  local K12, more = ns.K.K12, ns.K.K64.newSpeciesMult - 1
  local got = { double = false, forced = false, signed = false, glimmer = 0, xp = 0 }
  local row, trail = rowOf(ctx, page), Legends.trail(state, page, ctx)

  got.rumour = take(codex.rumours, isOfFish, item)
  if got.rumour and catch.paid then
    got.double, got.glimmer, got.xp = true, more * K12.speciesGlimmer, more * K12.speciesXP
  end

  if trail == "needsSign" and ctx.p11 == false and catch.lunker then
    Legends.sign(state, page)
    got.signed = true
  end

  if trail ~= "open" or row.legend.item ~= item then return got end
  local hit, byPity = roll(state, row, ctx)
  if not hit then return got end
  local entry, glimmer, xp = entryOf(codex, page), starPay(page, ctx)
  local record = recordOf(codex, item)
  entry.legend, entry.stars = 0, 3
  if record then record.best.q = LEGENDARY end -- ns.Codex.record saw the fish as it was before this roll
  ns.Pity.reset(state.pity, "legendary") -- this fish is one, as when ns.CatchRoll makes one
  local ofLegend = take(codex.rumours, isOfLegend, page)
  got.rumour = got.rumour or ofLegend
  got.forced, got.glimmer, got.xp = byPity, got.glimmer + glimmer, got.xp + xp
  got.legend = { item = item, page = page, name = row.legend.name, q = LEGENDARY, scale = ns.K.K40.scale, plaque = keyOf(page) }
  return got
end

function Legends.settled(state, page, id)
  local entry = state.codex.pages[page]
  if id == nil or not entry or entry.legend == nil then return false end
  entry.legend = id
  return true
end

function Legends.hover(state, page, ctx)
  if Legends.trail(state, page, ctx) ~= "open" then return nil end
  local within = Legends.config(rowOf(ctx, page).skill, ctx.talents).cap
  return max(1, within - (state.pity[keyOf(page)] or 0))
end

-- A number a save may hold.
local function sound(v) return type(v) == "number" and v >= 0 and v <= MOST and v == floor(v) end

-- Whether a rumour can be of this item: of a species that is not seasonal, never of a Bloated fish, which is caught as its parent.
local function isTold(item)
  local _, isBloated = ns.Species.of(item)
  return not isBloated and not isSeasonal(item)
end

local function isRumour(v)
  return type(v) == "table" and sound(v.item) and v.item > 0 and type(v.page) == "string" and v.page ~= ""
    and (v.legend == nil or type(v.legend) == "boolean") and isTold(v.item)
end

-- Whether the save shows that the page's Legend was caught. Only a Legend gives a zone page its third star.
local function isCaught(codex, page)
  local entry = codex.pages[page]
  return entry ~= nil and (entry.legend ~= nil or entry.stars == 3 and ns.Pages.byID[page] ~= nil)
end

-- The keys of a table: numbers first, each kind in its order, so that the notes always come in the same one.
local function keysOf(t)
  local keys = {}
  for key in pairs(t) do keys[#keys + 1] = key end
  sort(keys, function(a, b)
    if type(a) == "number" and type(b) == "number" then return a < b end
    if type(a) == "number" or type(b) == "number" then return type(a) == "number" end
    return tostring(a) < tostring(b)
  end)
  return keys
end

function Legends.repair(state)
  local codex, notes = state.codex, {}
  local function note(path, value)
    local now = type(value) == "table" and "a new one" or value == nil and "gone" or tostring(value)
    notes[#notes + 1] = "codex." .. path .. " was damaged: now " .. now
  end
  local function mend(t, field, path, value)
    t[field] = value
    note(path .. field, value)
  end

  if type(codex.rumours) ~= "table" then mend(codex, "rumours", "", {}) end
  if not sound(codex.visits) then mend(codex, "visits", "", 0) end

  local kept, had, signed = {}, {}, {}
  for _, key in ipairs(keysOf(codex.rumours)) do
    local rumour = codex.rumours[key]
    local isGood = type(key) == "number" and isRumour(rumour)
    local thing = isGood and (rumour.legend and keyOf(rumour.page) or rumour.item)
    -- A second one of the same thing, or one of a Legend that was caught, would keep its place for ever.
    if not isGood or had[thing] or rumour.legend and isCaught(codex, rumour.page) then
      note("rumours." .. tostring(key), nil)
    else
      kept[#kept + 1], had[thing] = rumour, true
      if rumour.legend then signed[rumour.page] = entryOf(codex, rumour.page) end
    end
    codex.rumours[key] = nil
  end
  for i, rumour in ipairs(kept) do codex.rumours[i] = rumour end

  for _, id in ipairs(keysOf(codex.pages)) do
    local entry, path = codex.pages[id], "pages." .. tostring(id) .. "."
    if type(id) == "string" then -- what stands under any other key is not ours, and ns.Codex.repair leaves it too
      local sign = (signed[id] or entry.sign == true) and true or nil
      if entry.sign ~= sign then mend(entry, "sign", path, sign) end
      if isCaught(codex, id) then
        if not sound(entry.legend) then mend(entry, "legend", path, 0) end
        if entry.stars ~= 3 then mend(entry, "stars", path, 3) end
      end
    end
  end
  return notes
end
