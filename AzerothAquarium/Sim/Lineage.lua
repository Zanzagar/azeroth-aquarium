-- The lineage: who came from whom, and how deep a line runs. It outlives its fish, because a released one leaves a stub.
-- Implements docs/design/owner-forks.md#decided-keep-rule-2026-12-01: "Release needs a confirmation and can be undone for 24 h".
-- What stays after those hours is docs/design/gdd.md:239 (K60) and :438, and how many stay is :223 (K44). Lines are counted as
-- docs/design/feats.md:151 asks. Nothing here removes a fish; its release is Sim/Aquarium.lua's.
-- Pure: no WoW API, no clock, no rolls. The caller answers for ns.readOnly.
--
-- Saved: the rows of logs.pedigree, and p1, p2 (the parents' ids) and gen in a fish's record, which Sim/Nursery.lua writes at the
-- hatching and a wild fish does not have. Core/Log.lua makes and mends the log itself.
-- fish = { id, r = its record }, as in Breeding and Nursery. A row of aquarium.released is one too.
-- logs = the save's logs, residents = its aquarium.residents, released = its aquarium.released, all as their repairs leave them.
--   Lineage.stub(fish)  -> the row that a released fish leaves: "id;item;grade;q;p1;p2;gen", about 25 bytes, and 40 at most
--       for ids below 10,000,000. A parent that nobody knows is 0, never empty: ns.Game takes the rows of ns.Aquarium.expire apart
--       and would lose an empty value
--   Lineage.read(row)   -> { id, item, grade, q, p1, p2, gen }, or nil for a damaged row. p1 and p2 are nil without a parent.
--       A row of Living Barrel (docs/design/living-barrel.md section 1) has no id: a stranger, and nobody's parent
--   Lineage.add(logs, fish)   writes its stub into the log, where the oldest makes way beyond the cap
--   Lineage.index(logs, residents, released) -> a lookup for the functions below, good until a fish comes, goes or grows up. Its
--       field `damaged` counts the rows that nobody could read. Without `released`, a fish that can still come back is unknown
--   Lineage.repair(logs, residents, released) -> notes. It mends p1, p2 and gen where they stand and grants nothing.
--       Its place is after ns.Aquarium.repair and ns.Log.repair, and before any fish leaves a stub: that one has the parents' ids
--       alone, and cannot work out a generation that the save lost
--
-- An entry is a fish as the lineage knows it: { id, state, item, grade, q, p1, p2, gen }, the caller's own copy. state = "here",
-- "released" or "unknown". An unknown one left no stub, or its stub made way. It has only its id, and not even that where the
-- save lost it. Lists are in ascending id.
--   Lineage.parents(index, id)     -> two entries, in the order the save has them, or nil for a wild or an unknown fish
--   Lineage.children(index, id)    -> a list of entries. A fish that is unknown itself can have some
--   Lineage.tree(index, id, depth) -> its entry, with parents = { a tree, a tree } where it has any. depth: how many
--       generations to show, the fish itself being the first, and TUNABLE.treeDepth at most
--   Lineage.depth(index, id)       -> its generation: 1 for a wild fish, for a bred one 1 more than its older parent had. It is
--       saved at birth and stays when the ancestors' stubs make way. Where the save lost it, it is worked out from the parents, and
--       one that is unknown counts as wild
--   Lineage.founders(index, id)    -> a list of entries: those it descends from that have no parents themselves, the unknown ones
--       included. A fish without parents is its own founder. A line is a founder and all that descend from it
local _, ns = ...

local Lineage = {}
ns.Lineage = Lineage

local floor, max, min, ipairs, pairs, tonumber, type = math.floor, math.max, math.min, ipairs, pairs, tonumber, type

-- TUNABLE: what no document gives. Provisional defaults.
Lineage.TUNABLE = {
  provisional = true,
  treeDepth = 10, -- each generation can double the entries of a tree, so ten are up to 1,023, more than any window shows
}

local MAX = 9007199254740991 -- 2^53 - 1, the largest whole number a save may hold (living-barrel.md section 1)

local function isWhole(v, low, high) return type(v) == "number" and v >= low and v <= high and v == floor(v) end

-- An id, and a generation as well.
local function isCount(v) return isWhole(v, 1, MAX) end

local function countOrNil(v) return isCount(v) and v or nil end

-- A stub, and a row that ns.Aquarium.expire of Living Barrel writes, item;grade;w;q;n;releasedAt, with what counts here of it.
local STUB = "^" .. ("(%d+);"):rep(6) .. "(%d+)$"
local OLD = "^(%d+);(%d+);%d+;(%d+);%d+;%d+$"

local function valuesOf(fish)
  local r = fish.r
  local p1, p2 = countOrNil(r.p1), countOrNil(r.p2)
  return fish.id, r.item, r.grade, r.q, p1 or 0, p2 or 0, countOrNil(r.gen) or (p1 or p2) and 2 or 1
end

function Lineage.stub(fish) return ("%.0f;%.0f;%.0f;%.0f;%.0f;%.0f;%.0f"):format(valuesOf(fish)) end

function Lineage.add(logs, fish) ns.Log.add(logs, "pedigree", valuesOf(fish)) end

function Lineage.read(row)
  if type(row) ~= "string" then return nil end
  local id, item, grade, q, p1, p2, gen = row:match(STUB)
  if not id then item, grade, q = row:match(OLD) end
  if not item then return nil end
  local fish = { item = tonumber(item), grade = tonumber(grade), q = tonumber(q), gen = 1 }
  if not (isCount(fish.item) and isWhole(fish.grade, 1, #ns.Resident.GRADES) and isWhole(fish.q, 1, #ns.K.K14.tiers)) then return nil end
  if id then
    id, p1, p2, gen = tonumber(id), tonumber(p1), tonumber(p2), tonumber(gen)
    if not (isCount(id) and isCount(gen) and p1 <= MAX and p2 <= MAX) then return nil end
    fish.id, fish.p1, fish.p2, fish.gen = id, countOrNil(p1), countOrNil(p2), gen
  end
  return fish
end

-- The ids of the parents that an entry names, each once.
local function parentsOf(fish)
  local ids = {}
  if fish.p1 then ids[1] = fish.p1 end
  if fish.p2 and fish.p2 ~= fish.p1 then ids[#ids + 1] = fish.p2 end
  return ids
end

-- The generation of one of the known fish. Where it is lost, the parents' give it.
local function genOf(known, id)
  local fish = known[id]
  if not fish then return 1 end
  if not fish.gen then
    fish.gen = 1 -- while its ancestors are asked, so that a damaged save where it is one of them comes to an end
    for _, parent in ipairs(parentsOf(fish)) do fish.gen = max(fish.gen, min(genOf(known, parent) + 1, MAX)) end
  end
  return fish.gen
end

function Lineage.index(logs, residents, released)
  local known, children, damaged = {}, {}, 0
  local function add(id, r, state)
    known[id] = { id = id, state = state, item = r.item, grade = r.grade, q = r.q, p1 = countOrNil(r.p1), p2 = countOrNil(r.p2),
      gen = countOrNil(r.gen) }
  end
  for _, row in ipairs(logs.pedigree) do
    local fish = Lineage.read(row)
    if not fish then
      damaged = damaged + 1
    elseif fish.id then
      fish.state, known[fish.id] = "released", fish
    end
  end
  -- Where a save gives one id twice, the fish that is there or can come back is the one that counts.
  for _, row in ipairs(released or {}) do add(row.id, row.r, "released") end
  for id, r in pairs(residents) do add(id, r, "here") end

  local ids = {} -- pairs() has no order, and the generations in a ring depend on where one begins
  for id in pairs(known) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    genOf(known, id)
    for _, parent in ipairs(parentsOf(known[id])) do
      children[parent] = children[parent] or {}
      table.insert(children[parent], id)
    end
  end
  return { known = known, children = children, damaged = damaged }
end

local function entryOf(index, id)
  local fish = index.known[id]
  return fish and ns.Util.shallowCopy(fish) or { id = id, state = "unknown" }
end

local function entriesOf(index, ids)
  local entries = {}
  for i, id in ipairs(ids) do entries[i] = entryOf(index, id) end
  return entries
end

function Lineage.parents(index, id)
  local fish = index.known[id]
  if not fish or not (fish.p1 or fish.p2) then return nil end
  return entryOf(index, fish.p1), entryOf(index, fish.p2)
end

function Lineage.children(index, id) return entriesOf(index, index.children[id] or {}) end

function Lineage.depth(index, id) return genOf(index.known, id) end

function Lineage.tree(index, id, depth)
  local below = {} -- the fish between this one and the root: a damaged save can have it among its own ancestors
  local function grow(each, left)
    local fish = entryOf(index, each)
    if left > 1 and (fish.p1 or fish.p2) and not below[each] then
      below[each] = true
      fish.parents = { grow(fish.p1, left - 1), grow(fish.p2, left - 1) }
      below[each] = nil
    end
    return fish
  end
  return grow(id, min(depth, Lineage.TUNABLE.treeDepth))
end

function Lineage.founders(index, id)
  if not index.known[id] then return { entryOf(index, id) } end
  local seen, line, ids = { [id] = true }, { id }, {}
  for _, each in ipairs(line) do -- it grows while it is read
    local parents = parentsOf(index.known[each] or {})
    if #parents == 0 then ids[#ids + 1] = each end
    for _, parent in ipairs(parents) do
      if not seen[parent] then seen[parent], line[#line + 1] = true, parent end
    end
  end
  table.sort(ids)
  return entriesOf(index, ids)
end

function Lineage.repair(logs, residents, released)
  local notes, fishes = {}, {}
  for id, r in pairs(residents) do fishes[#fishes + 1] = { id = id, r = r, where = "residents" } end
  for _, row in ipairs(released or {}) do fishes[#fishes + 1] = { id = row.id, r = row.r, where = "released" } end
  table.sort(fishes, function(a, b)
    if a.where ~= b.where then return a.where == "residents" end
    return a.id < b.id
  end)
  local index = Lineage.index(logs, residents, released)
  for _, fish in ipairs(fishes) do
    local r = fish.r
    local function mend(field, value)
      if r[field] == value then return end
      r[field] = value
      notes[#notes + 1] = ("aquarium.%s.%.0f.%s was damaged: "):format(fish.where, fish.id, field)
        .. (value and ("now %.0f"):format(value) or "dropped")
    end
    mend("p1", countOrNil(r.p1))
    mend("p2", countOrNil(r.p2))
    mend("gen", countOrNil(r.gen) or (r.p1 or r.p2) and Lineage.depth(index, fish.id) or nil)
  end
  return notes
end
