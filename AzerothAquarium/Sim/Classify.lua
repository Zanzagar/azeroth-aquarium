-- Pure catch classification. Implements docs/design/owner-forks.md#decided-catch-types-2026-12-01:
-- fish live in the tank, junk becomes decor, coins and treasure become collections and treasure
-- decor, and trophy fish go on a trophy wall. No WoW API calls: the catalog is passed in.
local _, ns = ...

local Classify = {}
ns.Classify = Classify

-- Every kind a catch can have. Data/Catalog.lua may use only these.
Classify.KINDS = { "fish", "junk", "coin", "treasure", "trophy", "quest", "reagent", "other" }
Classify.isKind = {}
for i = 1, #Classify.KINDS do Classify.isKind[Classify.KINDS[i]] = true end

-- Where each kind goes, as the owner decided (docs/design/owner-forks.md#decided-catch-types-2026-12-01):
-- fish live in the tank (docs/design/brief.md); "Fished junk ... becomes placeable decor"; "Fished
-- coins ... and treasure become collections and treasure decor"; "Tournament or trophy fish ... get
-- mounted on a trophy wall". Quest, reagent and other catches have no decided destination yet.
Classify.DESTINATIONS = {
  fish = { "tank" },
  junk = { "decor" },
  coin = { "collection", "decor" },
  treasure = { "collection", "decor" },
  trophy = { "trophyWall" },
}

local function destinationsOf(kind)
  local out, src = {}, Classify.DESTINATIONS[kind] or {}
  for i = 1, #src do out[i] = src[i] end
  return out
end

-- Runtime fallback for items the catalog lacks: client class, subclass and quality only, so it works
-- in every locale. The rules follow docs/research/forever-fishing.md:379-390 and section 5 (:311-326).
local function fallback(classID, subclassID, quality)
  if quality == 0 then return "junk", "Poor quality" end
  if classID == 7 then
    if subclassID == 8 then return "fish", "class 7/8 Trade Goods: Cooking (raw fish)" end
    if subclassID == 11 then return "fish", "class 7/11 (alchemy fish, eels, Whimsyfin)" end
    return "reagent", "class 7 Trade Goods"
  end
  if classID == 0 and subclassID == 5 then return "fish", "class 0/5 Food & Drink (Deviate Fish, Winter Squid)" end
  if classID == 15 and (subclassID == 0 or subclassID == 4) then return "treasure", "class 15/0 or 15/4 (containers)" end
  if classID == 12 then return "quest", "class 12 Quest" end
  if classID == 5 then return "reagent", "class 5 Reagent" end
  if classID == nil then return "other", "no class data" end
  return "other", "no rule for class " .. tostring(classID) .. "/" .. tostring(subclassID)
end

-- catch(record, catalog) -> kind, details
-- record: { itemID, quality, classID, subclassID, ... } from the loot window; any field may be nil.
-- catalog: { byID = { [itemID] = { kind = ... } } } (Data/Catalog.lua), or nil.
-- details: { kind, source = "catalog" | "fallback", rule = why, entry = the catalog record or nil,
--            destinations = a fresh array from Classify.DESTINATIONS (empty when undecided) }
function Classify.catch(record, catalog)
  local itemID = type(record) == "table" and tonumber(record.itemID) or nil
  local byID = type(catalog) == "table" and type(catalog.byID) == "table" and catalog.byID or nil
  local entry = itemID and byID and byID[itemID]
  if type(entry) == "table" and Classify.isKind[entry.kind] then
    return entry.kind, { kind = entry.kind, source = "catalog", rule = "catalog " .. tostring(entry.src),
      entry = entry, destinations = destinationsOf(entry.kind) }
  end
  local r = type(record) == "table" and record or {}
  local kind, rule = fallback(tonumber(r.classID), tonumber(r.subclassID), tonumber(r.quality))
  return kind, { kind = kind, source = "fallback", rule = rule, destinations = destinationsOf(kind) }
end

local function isPositiveInteger(v)
  return type(v) == "number" and v > 0 and v == math.floor(v)
end

-- validateCatalog(catalog) -> ok, problems
-- A catalog is { items = { record, ... }, byID = { [id] = record } }. Each record needs a positive
-- integer id, a decided kind and a src citation; byID must index exactly the listed records.
function Classify.validateCatalog(catalog)
  local problems = {}
  local function bad(msg) problems[#problems + 1] = msg end
  if type(catalog) ~= "table" or type(catalog.items) ~= "table" or type(catalog.byID) ~= "table" then
    bad("not a catalog: needs items and byID tables")
    return false, problems
  end
  local seen, unique = {}, 0
  for i, r in ipairs(catalog.items) do
    if type(r) ~= "table" then
      bad(("item %d is not a table"):format(i))
    elseif not isPositiveInteger(r.id) then
      bad(("item %d has no positive integer id"):format(i))
    else
      if seen[r.id] then bad(("duplicate id %d"):format(r.id)) else seen[r.id] = true; unique = unique + 1 end
      if not Classify.isKind[r.kind] then bad(("id %d: bad kind %s"):format(r.id, tostring(r.kind))) end
      if type(r.src) ~= "string" or r.src == "" then bad(("id %d: no src citation"):format(r.id)) end
      if catalog.byID[r.id] ~= r then bad(("id %d: byID does not point at this record"):format(r.id)) end
    end
  end
  local indexed = 0
  for id, r in pairs(catalog.byID) do
    indexed = indexed + 1
    if not seen[id] or type(r) ~= "table" or r.id ~= id then bad(("byID[%s] does not match the items"):format(tostring(id))) end
  end
  if indexed ~= unique then bad(("byID has %d entries for %d unique items"):format(indexed, unique)) end
  return #problems == 0, problems
end
