-- The Codex: a record of each species, the stars of the zone pages, and what each pays once.
-- Implements docs/design/brief.md#decided-gdd-plan-2026-12-01. The rules are docs/design/gdd.md:191 (K12), :249 (K70), :464,
-- :470 and :480; the saved shape is docs/design/living-barrel.md sections 1 and 7.
-- Pure: no WoW API, no clock. It writes into the codex it is given, so its caller answers for ns.readOnly.
--   Codex.new()                              -> an empty codex
--   Codex.record(codex, unit, where, live)   -> firsts, paid, page. One fish.
--       unit = { item, grade, sheen, q, w }, as ns.CatchRoll gives them. Without a grade it was not rolled: a seeded fish.
--         A live one without a grade, or a grade that is none of the seven, is the caller's mistake: it raises, and nothing
--         is written.
--       where = { map, ts, who }. live = false for a fish seeded from the old captures: it pays nothing, reaches no star, and
--         its `who` is not kept.
--       firsts = { species, grade, sheen }, each true or false: the account's first of the species, and the species' first of
--         that grade and sheen. Seeded fish count, so the first live catch of a seeded species is no first and is still paid.
--       paid: this catch earns the species' reward. page = { id, from, to } when it reached a star, else nil.
--   Codex.count(codex, itemID, where, live)  one unit that is no fish. Without an item ID, such as money, it is not counted.
--   Codex.reward(paid, page, item)           -> glimmer, xp
--   Codex.pageView(codex, pageID)            -> { id, name, stars, rows, missing }, or nil for a page that there is not
--       rows: the fish its stars ask for, then the other fish of ns.Pages. A row is a copy:
--         { item, caught, live, best = { w, grade, q }, grades, sheens, first = { map, ts, who }, required }
--         It tells of the whole account, not of this page. caught and live are numbers of fish; caught = 0 is a species
--         still to find, and it has no first. A 0 in best or first is not known. grades and sheens are the saved bit masks.
--       missing: the first fish its stars ask for that was not caught live on this page, or nil
--   Codex.speciesView(codex)                 -> { rows, seasons }: the 27 species by ascending ID, and the two seasonal ones
--   Codex.summary(codex)                     -> { caught, total }, of those 27
--   Codex.repair(codex)                      -> notes. It mends the table where it stands and keeps what it does not know.
--       A damaged value becomes the least that the rest of the codex proves. A species whose record is gone goes on from what
--       the pages remember of it. A lost page starts again, and its stars can be earned again: nothing else remembers them.
local _, ns = ...

local Codex = {}
ns.Codex = Codex

local floor, max, min = math.floor, math.max, math.min

local HEFTY, LUNKER = 4, 7 -- grades (ns.Resident.GRADES)
local LEGENDARY = 5 -- the highest of K14's tiers
local SHEEN_BIT = { Opaline = 1, Gleam = 2, Ghost = 4 }

-- TUNABLE: a rule that no document gives. Provisional default.
Codex.TUNABLE = {
  provisional = true,
  -- What a species' lost record leaves behind. Something stood there, so the fish was caught, and its reward may have been
  -- paid: no repair may let it pay twice (living-barrel.md section 7).
  lost = { n = 1, paid = true },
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

-- The stars that the fish seen on a page have earned (docs/design/gdd.md:464). A page that asks for no fish has none, or it
-- would have them all before its first catch.
local function starsOf(page, seen)
  if #page.required == 0 then return 0 end
  local stars = 2
  for _, id in ipairs(page.required) do
    if not seen[id] then return 0 end
    if seen[id] < HEFTY then stars = 1 end
  end
  return stars
end

-- Writes a live fish on its page. Returns the star it reached, or nil. `stars` says which ones were paid: it can lag behind
-- what the fish prove when a later version asks a page for fewer fish, and then the star is still to pay.
local function chart(codex, page, id, unit)
  local entry = codex.pages[page.id]
  if not entry then
    entry = newPage()
    codex.pages[page.id] = entry
  end
  entry.seen[id] = max(entry.seen[id] or 0, unit.grade)
  entry.best[id] = max(entry.best[id] or 0, unit.w)
  local from, to = entry.stars, starsOf(page, entry.seen)
  if to <= from then return nil end
  entry.stars = to
  return { id = page.id, from = from, to = to }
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

function Codex.record(codex, unit, where, live)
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
  if not live then return firsts, false, nil end
  record.live = record.live + 1
  local paid = record.live == 1 and not record.paid and pays(species)
  record.paid = pays(species)
  return firsts, paid, page and chart(codex, page, id, unit)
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

function Codex.pageView(codex, pageID)
  local page, entry = ns.Pages.byID[pageID], codex.pages[pageID] or newPage()
  if not page then return nil end
  local view = { id = pageID, name = page.name, stars = entry.stars, rows = {} }
  for _, id in ipairs(page.required) do
    view.rows[#view.rows + 1] = rowOf(codex, id, true)
    if not entry.seen[id] and not view.missing then view.missing = id end
  end
  for _, id in ipairs(page.also) do view.rows[#view.rows + 1] = rowOf(codex, id, false) end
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
      whole(entry, "stars", path, 0, 3, page and starsOf(page, entry.seen) or 0) -- 3: its Legend, a later rung's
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
    whole(t, "n", path, min(part.n + max(t.live - part.live, t.lunkers - part.lunkers), 2 ^ 53 - 1)) -- the most a save holds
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
