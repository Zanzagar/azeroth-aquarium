-- The Codex: a record of each species, the stars of the zone pages, and what each pays once.
-- Implements docs/design/brief.md#decided-brief-2026-12-01 and #decided-gdd-plan-2026-12-01. The rules are
-- docs/design/gdd.md:191 (K12), :240 (K61), :249 (K70), :463, :464, :470 and :480; the saved shape is
-- docs/design/living-barrel.md sections 1 and 7, and two fields of a page that came after it, both nil until they are needed:
--   n = the live fish caught there while a fish of the Classic lists was still to be found, opt = { [speciesID] = true }
-- Pure: no WoW API, no clock. It writes into the codex it is given, so its caller answers for ns.readOnly.
--   Codex.new()                              -> an empty codex
--   Codex.record(codex, unit, where, live, talent) -> firsts, paid, page, optional, discovered. One fish.
--       unit = { item, grade, sheen, q, w }, as ns.CatchRoll gives them. Without a grade it was not rolled: a seeded fish.
--         A live one without a grade, or a grade that is none of the seven, is the caller's mistake: it raises, and nothing
--         is written.
--       where = { map, ts, who }. live = false for a fish seeded from the old captures: it pays nothing, reaches no star, and
--         its `who` is not kept.
--       firsts = { species, grade, sheen }, each true or false: the account's first of the species, and the species' first of
--         that grade and sheen. Seeded fish count, so the first live catch of a seeded species is no first and is still paid.
--       talent: Seasoned Hand's amount, codexOptionalAfter of ns.Talents.effects, or nil.
--       paid: this catch earns the species' reward. page = { id, from, to } when it reached a star, else nil.
--       optional: the species, a list, that the page's stars stopped asking for at this catch: the lists have them there, and
--         nobody found one in 150 fish (K61). discovered: the species, if this is its first live catch on a page that does
--         not list it, else nil. Data/Species.lua must know it, or no view shows it: the page keeps it until then.
--   Codex.count(codex, itemID, where, live)  one unit that is no fish. Without an item ID, such as money, it is not counted.
--   Codex.reward(paid, page, item)           -> glimmer, xp
--   Codex.pageView(codex, pageID)            -> { id, name, stars, rows, missing }, or nil for a page that there is not
--       rows: the required fish of ns.Pages, then its other fish, then those discovered there, by ascending ID. A row is a copy:
--         { item, caught, live, best = { w, grade, q }, grades, sheens, first = { map, ts, who }, required, tag, optional, discovered }
--         Its first seven tell of the whole account, not of this page. caught and live are numbers of fish; caught = 0 is a
--         species still to find, and it has no first. A 0 in best or first is not known. grades and sheens are the saved bit masks.
--         required: the page's stars ask for it. optional: they did, until K61. discovered: the page does not list it.
--         tag: "observed" once it was caught live on this page, else what ns.Pages says, "classic" or "sampled" (gdd.md:463)
--       missing: the first of Codex.missing, or nil
--   Codex.missing(codex, pageID)             -> the fish its stars ask for that were not caught live there, in the page's order, or
--       nil for a page that there is not
--   Codex.speciesView(codex)                 -> { rows, seasons }: the 27 species by ascending ID, and the two seasonal ones
--   Codex.summary(codex)                     -> { caught, total }, of those 27
--   Codex.repair(codex)                      -> notes. It mends the table where it stands and keeps what it does not know.
--       A damaged value becomes the least that the rest of the codex proves. A species whose record is gone goes on from what
--       the pages remember of it. A lost page starts again, and its stars can be earned again: nothing else remembers them.
--       A page's damaged count starts at 0. Its optional fish stay so. With their list damaged, those are the listed ones that were
--       not found there: one found after it had turned optional is asked for again, since nothing else tells. A damaged count of
--       such a page's stars becomes the most that can have been paid.
local _, ns = ...

local Codex = {}
ns.Codex = Codex

local floor, max, min = math.floor, math.max, math.min

local MOST = 2 ^ 53 - 1 -- the highest number that a save holds (living-barrel.md section 1)
local HEFTY, LUNKER = 4, 7 -- grades (ns.Resident.GRADES)
local LEGENDARY = 5 -- the highest of K14's tiers
local SHEEN_BIT = { Opaline = 1, Gleam = 2, Ghost = 4 }

-- TUNABLE: a rule that no document gives. Provisional default.
Codex.TUNABLE = {
  provisional = true,
  -- What a species' lost record leaves behind. Something stood there, so the fish was caught, and its reward may have been
  -- paid: no repair may let it pay twice (living-barrel.md section 7).
  lost = { n = 1, paid = true },
  -- What a page that asks for no fish, or for none any more, wants for its two stars: one of any kind caught there, at this
  -- grade or better. No document says it; without it the achievement for all pages could not be had (docs/design/feats.md:129-131).
  -- The second is never above Hefty, which every other page asks for: Codex.repair counts on that.
  anyFish = { 1, HEFTY },
}

function Codex.new()
  return { species = {}, pages = {}, counts = {}, live = {}, maps = {} }
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == floor(v) end

local function known(v) return sound(v) and v or 0 end

local function newRecord()
  return { n = 0, live = 0, best = { w = 0, grade = 0, q = 0 }, grades = 0, sheens = 0, first = { map = 0, ts = 0, who = 0 },
    paid = false }
end

local function isID(v) return sound(v) and v > 0 end

-- The keys of one kind, in order, so that the notes always come in the same one. What stands under any other key was not
-- written here and is not read here, so it stays.
local function keysOf(t, isKey)
  local out = {}
  for key in pairs(t) do
    if isKey(key) then out[#out + 1] = key end
  end
  table.sort(out)
  return out
end

local function newTally() return { n = 0, live = 0, lunkers = 0 } end
local function newMap()
  local entry = newTally()
  entry.plain = newTally()
  return entry
end

-- Counts one unit of any kind on its map. `plain` leaves the seasonal fish out: they never advance a scoring feat.
local function tally(codex, map, live, lunker, seasonal)
  if not isID(map) then return end
  local entry = codex.maps[map]
  if not entry then
    entry = newMap()
    codex.maps[map] = entry
  end
  local function add(t)
    t.n = t.n + 1
    if live then t.live = t.live + 1 end
    if lunker then t.lunkers = t.lunkers + 1 end
  end
  add(entry)
  if not seasonal then add(entry.plain) end
end

local function newPage() return { stars = 0, seen = {}, best = {} } end

local function isGrade(v) return isID(v) and v <= LUNKER end
local function gradeBit(grade) return 2 ^ (grade - 1) end
local function has(mask, bit) return floor(mask / bit) % 2 == 1 end

-- Marks a grade or a sheen in the record. Says whether it is the first of its kind.
local function mark(record, field, bit, live)
  if not bit or has(record[field], bit) then return false end
  record[field] = record[field] + bit
  if not live then
    record.old = record.old or { grades = 0, sheens = 0 }
    record.old[field] = record.old[field] + bit
  end
  return true
end

-- Whether a fish that was caught on this page is a discovery there. One that nobody knows is none: no view shows those.
local function isDiscovery(page, id)
  for _, list in ipairs({ page.required, page.also }) do
    for _, listed in ipairs(list) do
      if listed == id then return false end
    end
  end
  local _, _, isKnown = ns.Species.of(id)
  return isKnown
end

-- Whether the stars of a page still ask for this one of its required fish: it stops when the fish has turned optional (K61).
local function isAsked(entry, id) return not (entry.opt and entry.opt[id]) end

-- The grade of the best fish seen on a page, of those it does not list too, or 0. A seasonal one does not count: it has no
-- power (docs/design/owner-forks.md#decided-ground-rules-2026-12-01), and a star pays.
local function bestSeen(entry)
  local best = 0
  for id, grade in pairs(entry.seen) do
    if isID(id) and not ns.Species.of(id).seasonal then best = max(best, grade) end
  end
  return best
end

-- The stars that any fish at all brings, listed there or not.
local function starsOfAny(entry)
  local best, wants = bestSeen(entry), Codex.TUNABLE.anyFish
  return best >= wants[2] and 2 or best >= wants[1] and 1 or 0
end

-- The stars that the fish seen on a page have earned (docs/design/gdd.md:464): the first when each fish it asks for was caught
-- there, the second when all of those are Hefty or better.
local function starsOf(page, entry)
  local least -- the lowest grade among the fish it asks for
  for _, id in ipairs(page.required) do
    if isAsked(entry, id) then
      if not entry.seen[id] then return 0 end
      least = min(least or LUNKER, entry.seen[id])
    end
  end
  if least then return least >= HEFTY and 2 or 1 end
  return starsOfAny(entry)
end

-- The required fish that were neither caught there nor turned optional yet. The Classic lists and the Forever samples are both
-- leads (docs/research/forever-fishing.md:13), and a page asks for a sample's fish where no Classic list names one (Data/Pages.lua).
local function waitedFor(page, entry)
  local waiting = {}
  for _, id in ipairs(page.required) do
    if not entry.seen[id] and isAsked(entry, id) then waiting[#waiting + 1] = id end
  end
  return waiting
end

local function makeOptional(entry, list)
  entry.opt = entry.opt or {}
  for _, id in ipairs(list) do entry.opt[id] = true end
end

-- Counts a live fish on a page while a listed fish is still to be found there. After enough of them every such fish turns optional, so
-- that no page can stay stuck (docs/design/gdd.md:463, K61). Returns those that just did.
local function heal(page, entry, talent)
  local waiting = waitedFor(page, entry)
  if #waiting == 0 then return waiting end
  entry.n = min((entry.n or 0) + 1, MOST)
  if entry.n < ns.K.K61.codexOptionalAfter + (talent or 0) then return {} end
  makeOptional(entry, waiting)
  return waiting
end

-- Writes a live fish on its page. Returns the star it reached, or nil, the fish that turned optional, and this fish if it is the
-- first of its species there and a discovery. `stars` says which ones were paid: it can lag behind what the fish prove when a
-- later version asks a page for fewer fish, and then the star is still to pay.
local function chart(codex, page, id, unit, talent)
  local entry = codex.pages[page.id]
  if not entry then
    entry = newPage()
    codex.pages[page.id] = entry
  end
  local discovered = not entry.seen[id] and isDiscovery(page, id) and id or nil
  entry.seen[id] = max(entry.seen[id] or 0, unit.grade)
  entry.best[id] = max(entry.best[id] or 0, unit.w)
  local optional = heal(page, entry, talent)
  local from, to = entry.stars, starsOf(page, entry)
  if to <= from then return nil, optional, discovered end
  entry.stars = to
  return { id = page.id, from = from, to = to }, optional, discovered
end

-- A grade that the species was certainly caught at.
local function prove(record, grade)
  mark(record, "grades", gradeBit(grade), true)
  record.best.grade = max(record.best.grade, grade)
end

-- A species' record when it has none: an empty one, unless a page remembers a live catch. Then an older record was lost,
-- and what the pages prove keeps the species from being new, and paid, a second time.
local function remembered(codex, id)
  local record = newRecord()
  for _, page in ipairs(ns.Pages.all) do
    local entry = codex.pages[page.id]
    if entry and entry.seen[id] then
      record.n, record.live = 1, 1
      record.best.w = max(record.best.w, entry.best[id])
      prove(record, entry.seen[id])
    end
  end
  return record
end

-- Seasonal fish carry no power, so their species pays nothing (K12).
local function pays(species) return not species.seasonal or ns.K.K12.seasonalPays end

function Codex.record(codex, unit, where, live, talent)
  if not isGrade(unit.grade) and (live or unit.grade ~= nil) then
    error(live and "Codex.record: a live fish needs its grade" or "Codex.record: no such grade", 2)
  end
  local species, page = ns.Species.of(unit.item), ns.Pages.of(where.map)
  local id = species.id
  local record = codex.species[id]
  if not record then
    record = remembered(codex, id)
    codex.species[id] = record
  end
  if record.n == 0 then
    local first = record.first
    first.map, first.ts, first.who = known(where.map), known(where.ts), live and known(where.who) or 0
  end
  local firsts = { species = record.n == 0, grade = false, sheen = false }
  record.n = record.n + 1
  if unit.grade then
    local best = record.best
    firsts.grade = mark(record, "grades", gradeBit(unit.grade), live)
    firsts.sheen = mark(record, "sheens", SHEEN_BIT[unit.sheen], live)
    best.w, best.grade, best.q = max(best.w, unit.w), max(best.grade, unit.grade), max(best.q, unit.q)
  end
  tally(codex, where.map, live, unit.grade == LUNKER, species.seasonal)
  if not live then return firsts, false, nil, {} end
  record.live = record.live + 1
  local paid = record.live == 1 and not record.paid and pays(species)
  record.paid = pays(species)
  if not page then return firsts, paid, nil, {} end
  return firsts, paid, chart(codex, page, id, unit, talent)
end

function Codex.count(codex, itemID, where, live)
  if not isID(itemID) then return end
  local before = codex.live[itemID] or 0
  codex.counts[itemID] = (codex.counts[itemID] or before) + 1
  if live then codex.live[itemID] = before + 1 end
  tally(codex, where.map, live)
end

function Codex.reward(paid, page, item)
  local K12, glimmer, xp = ns.K.K12, 0, 0
  if paid and pays((ns.Species.of(item))) then glimmer, xp = K12.speciesGlimmer, K12.speciesXP end
  if page then
    local band = ns.Pages.byID[page.id].band
    for star = page.from + 1, page.to do
      local times = star == 2 and K12.twoStarMult or 1
      glimmer, xp = glimmer + times * K12.starGlimmer[band], xp + times * K12.starXP[band]
    end
  end
  return glimmer, xp
end

local function rowOf(codex, id, required)
  local record = codex.species[id] or remembered(codex, id)
  local copy = ns.Util.deepCopy
  return { item = id, caught = record.n, live = record.live, best = copy(record.best), grades = record.grades, sheens = record.sheens,
    first = record.n > 0 and copy(record.first) or nil, required = required }
end

function Codex.missing(codex, pageID)
  local page, entry = ns.Pages.byID[pageID], codex.pages[pageID] or newPage()
  if not page then return nil end
  local missing = {}
  for _, id in ipairs(page.required) do
    if isAsked(entry, id) and not entry.seen[id] then missing[#missing + 1] = id end
  end
  return missing
end

function Codex.pageView(codex, pageID)
  local page, entry = ns.Pages.byID[pageID], codex.pages[pageID] or newPage()
  if not page then return nil end
  local view = { id = pageID, name = page.name, stars = entry.stars, rows = {}, missing = Codex.missing(codex, pageID)[1] }
  local function add(id, required, discovered)
    local row, info = rowOf(codex, id, required), page.info[id]
    row.tag = entry.seen[id] and "observed" or info and info.tag
    row.optional, row.discovered = not isAsked(entry, id), discovered
    view.rows[#view.rows + 1] = row
  end
  for _, id in ipairs(page.required) do add(id, isAsked(entry, id), false) end
  for _, id in ipairs(page.also) do add(id, false, false) end
  for _, id in ipairs(keysOf(entry.seen, isID)) do
    if isDiscovery(page, id) then add(id, false, true) end
  end
  return view
end

function Codex.speciesView(codex)
  local view = { rows = {}, seasons = {} }
  for _, species in ipairs(ns.Species.list) do
    local rows = species.seasonal and view.seasons or view.rows
    rows[#rows + 1] = rowOf(codex, species.id, false)
  end
  return view
end

function Codex.summary(codex)
  local rows, caught = Codex.speciesView(codex).rows, 0
  for _, row in ipairs(rows) do
    if row.caught > 0 then caught = caught + 1 end
  end
  return { caught = caught, total = #rows }
end

local function isName(key) return type(key) == "string" end
local function text(v) return type(v) == "number" and ("%.0f"):format(v) or type(v) == "table" and "a new one" or tostring(v) end

function Codex.repair(codex)
  local notes = {}
  -- Gives t[field] this value unless it is sound (ok). The note never repeats what was found.
  local function keep(ok, t, field, value, path)
    if ok then return end
    t[field] = value
    notes[#notes + 1] = path .. "." .. text(field) .. " was damaged: now " .. text(value)
  end
  -- A whole number from `least` (0) to `most` (no end). A damaged one becomes `other`, or else `least`.
  local function whole(t, field, path, least, most, other)
    local v = t[field]
    keep(sound(v) and v >= (least or 0) and v <= (most or v), t, field, other or least or 0, path)
  end
  local function isTable(t, field, path, value)
    local ok = type(t[field]) == "table"
    keep(ok, t, field, value or {}, path)
    return ok
  end

  -- A lost table comes back empty (living-barrel.md section 7).
  for _, name in ipairs({ "species", "pages", "counts", "live", "maps" }) do isTable(codex, name, "codex") end

  for _, id in ipairs(keysOf(codex.pages, isName)) do
    if isTable(codex.pages, id, "codex.pages", newPage()) then
      local entry, path, page = codex.pages[id], "codex.pages." .. id, ns.Pages.byID[id]
      isTable(entry, "seen", path)
      isTable(entry, "best", path)
      local caught = ns.Util.shallowCopy(entry.seen) -- a fish in one of the two was caught there, so it belongs in both
      for item in pairs(entry.best) do caught[item] = true end
      for _, item in ipairs(keysOf(caught, isID)) do
        whole(entry.seen, item, path .. ".seen", 1, LUNKER)
        whole(entry.best, item, path .. ".best")
      end
      if entry.n ~= nil then whole(entry, "n", path) end -- a page of Living Barrel has neither of these two
      if entry.opt ~= nil then
        -- The list came with the first fish that turned optional, and all that were waited for turned with it.
        if not isTable(entry, "opt", path) and page then makeOptional(entry, waitedFor(page, entry)) end
        for _, item in ipairs(keysOf(entry.opt, isID)) do keep(entry.opt[item] == true, entry.opt, item, true, path .. ".opt") end
      end
      -- What a page asked for when it paid a star is gone once a fish turned optional there. The most that it can have paid is
      -- what any fish brings, and no repair may let it pay twice.
      local stars = page and (entry.opt and starsOfAny(entry) or starsOf(page, entry)) or 0
      whole(entry, "stars", path, 0, 3, stars) -- 3: its Legend, a later rung's
    end
  end

  for _, id in ipairs(keysOf(codex.species, isID)) do
    local proof, lost = remembered(codex, id), Codex.TUNABLE.lost
    proof.n, proof.paid = lost.n, lost.paid
    if isTable(codex.species, id, "codex.species", proof) then
      local record, path = codex.species[id], "codex.species." .. text(id)
      local best = type(record.best) == "table" and record.best or {}
      local old = type(record.old) == "table" and record.old or {}
      -- What is left of the record proves more than the pages do.
      for grade = 1, LUNKER do
        local bit = gradeBit(grade)
        if best.grade == grade or has(known(record.grades), bit) or has(known(old.grades), bit) then prove(proof, grade) end
      end
      local live, paid = record.live, record.paid
      whole(record, "live", path, 0, nil, paid == true and 1 or proof.live)
      keep(type(paid) == "boolean", record, "paid", live ~= 0, path) -- unless no live catch was counted
      whole(record, "n", path, record.live, nil, max(proof.n, record.live))
      whole(record, "grades", path, 0, nil, proof.grades)
      whole(record, "sheens", path, 0, nil, known(old.sheens))
      if isTable(record, "best", path, proof.best) then
        whole(best, "w", path .. ".best", 0, nil, proof.best.w)
        whole(best, "grade", path .. ".best", 0, LUNKER, proof.best.grade)
        whole(best, "q", path .. ".best", 0, LEGENDARY)
      end
      if isTable(record, "first", path, proof.first) then
        for _, field in ipairs({ "map", "ts", "who" }) do whole(record.first, field, path .. ".first") end
      end
      -- Without a live catch every mark is history's. A lost list takes them all too: history never turns into a reward.
      if (record.old ~= nil or record.live == 0 and record.grades > 0)
        and isTable(record, "old", path, { grades = record.grades, sheens = record.sheens }) then
        for _, field in ipairs({ "grades", "sheens" }) do whole(old, field, path .. ".old", 0, nil, record[field]) end
      end
    end
  end

  for _, id in ipairs(keysOf(codex.live, isID)) do whole(codex.live, id, "codex.live") end
  for _, id in ipairs(keysOf(codex.counts, isID)) do
    local live = codex.live[id] or 0
    whole(codex.counts, id, "codex.counts", live, nil, max(1, live))
  end

  local function mendTally(t, path, part) -- part: a tally of some of the same units
    whole(t, "live", path, part.live)
    whole(t, "lunkers", path, part.lunkers)
    whole(t, "n", path, min(part.n + max(t.live - part.live, t.lunkers - part.lunkers), MOST))
  end
  for _, map in ipairs(keysOf(codex.maps, isID)) do
    if isTable(codex.maps, map, "codex.maps", newMap()) then
      local entry, path = codex.maps[map], "codex.maps." .. text(map)
      if isTable(entry, "plain", path, newTally()) then mendTally(entry.plain, path .. ".plain", newTally()) end
      mendTally(entry, path, entry.plain)
    end
  end
  return notes
end
