-- The collections: a home for every catch that is no tank fish. They are the Finds, the Coin Hoard and the Trophy Wall.
-- Implements docs/design/owner-forks.md#decided-catch-types-2026-12-01: "Fished junk ... becomes placeable decor", "Fished
-- coins ... and treasure become collections and treasure decor", "Tournament or trophy fish and record weights get mounted on
-- a trophy wall". The rules are docs/design/gdd.md:240 (K61), :274-275 and :474-476. Pure: no WoW API, no clock.
--
-- state is any table with the three fields of newState(): rung 2 puts them into the saved `codex` (gdd.md:757). Each holds
-- { [itemID] = how many were caught }. An entry is there from the first catch on, a repeat only raises its count, and nothing
-- takes one away. trophies also holds the plaques that no item brings, under the keys of their callers. One that hangs for show
-- has "show:" before its key. Every function writes into the state it is given and nowhere else, so its caller answers for
-- ns.readOnly. A piece is an id of Data/Decor.lua; giving it to the player (aquarium.decor) is the caller's part.
--   Collections.newState()            -> empty collections
--   Collections.add(state, catch)     -> { kind, first, piece, display }, or nil for a fish and for a unit without an item ID
--       catch: one unit, as ns.Game gives it; { kind, item } is read. kind: the collection it went to, by its field's name.
--       first: whether the entry is new. piece: the piece of decor that this catch brings, or nil. display: the display of
--       the Coin Hoard that this coin completes, 1 to 3, or nil; its gold pile is the piece.
--   Collections.plaque(state, key, opts) -> first. Hangs up a plaque that no item brings, such as a Lunker's. key: a text, one
--       for each plaque that counts as different, such as "lunker:6291". opts = { species, bonus } or nil. species: the ID of
--       its fish; a seasonal one's plaque is for show. bonus = false: this one is for show. A plaque stays as it was first hung.
--   Collections.fill(state, counts)   -> how many entries are new. For what was caught before there were collections: counts =
--       { [itemID] = units }. It pays and tells nothing, never lowers a count, and does nothing the second time.
--       A migration passes codex.live, not codex.counts, which has the old captures too (living-barrel.md section 7, K70), and
--       then gives the player each of Collections.pieces.
--   Collections.bonus(state, talent)  -> what the Trophy Wall adds to production, 0.10 for 10 %. talent: Trophy Hall's amount,
--       trophyMax of ns.Talents.effects, or nil. ns.Production decides what becomes of it
--   Collections.coinDisplay(state)    -> 0 to 3: how many gold piles the Coin Hoard shows
--   Collections.counts(state)         -> { finds, coins, trophies, plaques, onWall }, different ones, as docs/design/feats.md:176-181
--       asks: trophies are the real "N Pound" ones alone, plaques those that add to the bonus. onWall: all plaques, for show too
--   Collections.pieces(state)         -> the ids of the pieces that the finds and the coins brought, one entry for each copy
--   Collections.records(residents)    -> { [speciesID] = { id, w, rolled = true } }: the heaviest grown resident of each species, for
--       the wall. It is worked out from aquarium.residents, adds nothing, and is shown with the "rolled" badge (gdd.md:470)
--   Collections.repair(state)         -> notes. It mends the three where they stand and grants nothing
local _, ns = ...

local Collections = {}
ns.Collections = Collections

local ADULT = 3 -- the last stage of a fish (living-barrel.md section 1)
local SHOW = "show:" -- before the key of a plaque for show. It is in saves, so it never changes

function Collections.newState() return { finds = {}, coins = {}, trophies = {} } end

-- A whole number above 0 that a save may hold (living-barrel.md section 1).
local function isWhole(v) return type(v) == "number" and v >= 1 and v < 2 ^ 53 and v == math.floor(v) end

local function size(entries)
  local n = 0
  for _ in pairs(entries) do n = n + 1 end
  return n
end

-- Raises the count of an entry by one, or to n if it is lower. Says whether the entry is new.
local function enter(entries, key, n)
  local had = entries[key]
  entries[key] = math.min(n and math.max(had or 0, n) or (had or 0) + 1, 2 ^ 53 - 1)
  return had == nil
end

-- The collection for a kind of ns.Classify, or nil for a fish and for a unit without an item ID, such as money.
local function homeOf(kind, item)
  if not item or kind == "fish" then return nil end
  if kind == "coin" then return "coins" end
  if kind == "trophy" or kind == "quest" and ns.QuestFish[item] then return "trophies" end
  return "finds"
end

function Collections.coinDisplay(state)
  local coins, display = size(state.coins), 0
  for i, from in ipairs(ns.K.K61.coinDisplays) do
    if coins >= from then display = i end
  end
  return display
end

function Collections.add(state, catch)
  local item = catch.item
  local home = homeOf(catch.kind, item)
  if not home then return nil end
  local before = Collections.coinDisplay(state)
  local got = { kind = home, first = enter(state[home], item) }
  local display = Collections.coinDisplay(state)
  if display > before then
    got.display, got.piece = display, ns.CoinPiles[display].piece
  elseif home == "finds" and got.first and ns.Finds[item] then
    got.piece = ns.Finds[item].piece
  end
  return got
end

-- Whether the plaque that opts describe is for show. A seasonal species has no power
-- (docs/design/owner-forks.md#decided-ground-rules-2026-12-01).
local function addsNothing(opts)
  return opts.bonus == false or opts.species ~= nil and ns.Species.of(opts.species).seasonal == true
end

function Collections.plaque(state, key, opts)
  if key == "" or type(key) == "string" and key:sub(1, #SHOW) == SHOW then return false end
  local plaques, show = state.trophies, SHOW .. key
  if plaques[show] or not plaques[key] and opts and addsNothing(opts) then key = show end
  return enter(plaques, key)
end

function Collections.fill(state, counts)
  local added = 0
  for item, n in pairs(counts) do
    local home = isWhole(item) and isWhole(n) and homeOf((ns.Classify.catch({ itemID = item }, ns.Catalog)), item)
    if home and enter(state[home], item, n) then added = added + 1 end
  end
  return added
end

-- A real trophy, by its name in our own catalogue, which is English on every client.
local function isPoundTrophy(key)
  local row = ns.Catalog.byID[key]
  return row ~= nil and row.name ~= nil and row.name:find("^%d+ Pound ") ~= nil
end

local function isForShow(key) return type(key) == "string" and key:sub(1, #SHOW) == SHOW end

function Collections.counts(state)
  local counts = { finds = size(state.finds), coins = size(state.coins), trophies = 0, plaques = 0, onWall = size(state.trophies) }
  for key in pairs(state.trophies) do
    if isPoundTrophy(key) then counts.trophies = counts.trophies + 1 end
    if not isForShow(key) then counts.plaques = counts.plaques + 1 end
  end
  return counts
end

function Collections.bonus(state, talent)
  local K61 = ns.K.K61
  return math.min(Collections.counts(state).plaques * K61.trophyPerPlaque, K61.trophyMax + (talent or 0))
end

function Collections.pieces(state)
  local items, pieces = {}, {}
  for item in pairs(state.finds) do
    if ns.Finds[item] then items[#items + 1] = item end
  end
  table.sort(items)
  for i, item in ipairs(items) do pieces[i] = ns.Finds[item].piece end
  for i = 1, Collections.coinDisplay(state) do pieces[#pieces + 1] = ns.CoinPiles[i].piece end
  return pieces
end

function Collections.records(residents)
  local records = {}
  for id, r in pairs(residents) do
    local best = records[r.item]
    if r.stage == ADULT and (not best or r.w > best.w or r.w == best.w and id < best.id) then
      records[r.item] = { id = id, w = r.w, rolled = true }
    end
  end
  return records
end

-- What the entries of each collection stand under.
local function isPlaque(key) return isWhole(key) or type(key) == "string" and key ~= "" end
local KEYS = { { "finds", isWhole }, { "coins", isWhole }, { "trophies", isPlaque } }

-- An entry with a damaged count was caught, so it stays, as caught once. What stands under no item and no plaque's key goes: it
-- would count towards a gold pile or the bonus.
function Collections.repair(state)
  local notes = {}
  local function note(path, now) notes[#notes + 1] = path .. " was damaged: " .. now end
  for _, each in ipairs(KEYS) do
    local name, isKey = each[1], each[2]
    local path, wrong = "codex." .. name, {}
    if type(state[name]) ~= "table" then
      state[name] = {}
      note(path, "now empty")
    end
    for key, n in pairs(state[name]) do
      if not (isKey(key) and isWhole(n)) then wrong[#wrong + 1] = key end
    end
    table.sort(wrong, function(a, b) return tostring(a) < tostring(b) end)
    for _, key in ipairs(wrong) do
      state[name][key] = isKey(key) and 1 or nil
      note(path .. "." .. tostring(key), isKey(key) and "now 1" or "dropped")
    end
  end
  return notes
end
