-- Milestone choices: at Keeper levels 5, 10 ... 50 the player takes one reward of three, whenever they like. Pure.
-- Implements docs/design/brief.md#decided-lean-ups-2026-12-01: "Pick-1-of-3 reward choices only at milestone levels". The
-- rules are docs/design/keepers-path.md:218-227 (kp below), the numbers K107 in ns.KP.
-- offers is the saved keeper.offers (kp:308): offers[level] = { k = the keepsake's id or nil, p = the purse in Glimmer,
-- v = the provision's id, taken = nil, "k", "p" or "v" }. A sound choice never moves. Repair can leave a gap until open.
-- ctx is what a new draw goes by:
--   account  the save's `seed`. Its login has to write it before the first offer (docs/design/living-barrel.md:237-241)
--   rung     the number of the rung that has shipped: an entry from a later one is not offered
--   owned    { [keepsake id] = true } for what the player has already
--   pools    { keepsake = { { id, rung }, ... }, provision = Offers.PROVISIONS }. A keepsake is a decor piece that the stall
--            also sells, and its id is a number: decor pieces are fileIDs (docs/design/gdd.md:514)
-- Nothing here pays a reward out. A refusal is nil and a reason, one word for the caller and not for the screen.
local _, ns = ...

local Offers = {}
ns.Offers = Offers

Offers.MILESTONES = { 5, 10, 15, 20, 25, 30, 35, 40, 45, 50 } -- kp:220
local isMilestone = {}
for _, level in ipairs(Offers.MILESTONES) do isMilestone[level] = true end

-- Every provision there is (kp:224), as a pool. Saves hold the ids, so they never change.
Offers.PROVISIONS = {
  { id = "food", rung = 2 }, -- K107.foodChamberDays of a premium food that the player has unlocked (K52)
  { id = "respec", rung = 2 }, -- a free respec (K55)
  { id = "stall", rung = 2 }, -- one free stall item
  { id = "study", rung = 5 }, -- a free Study (K21)
}
-- The same by id, for checkPools: a pool that a caller changed is not its own proof.
local SHIPS = {}
for _, provision in ipairs(Offers.PROVISIONS) do SHIPS[provision.id] = provision.rung end

local FIELD = { keepsake = "k", purse = "p", provision = "v" } -- K107's kinds and their fields in an offer

function Offers.newState() return {} end

local function isWhole(v) return type(v) == "number" and v >= 1 and v < 2 ^ 53 and v == math.floor(v) end

-- A table with the keys 1 to n and no others: ipairs would stop at a hole, and what lies behind it would never be offered.
local function isList(v)
  if type(v) ~= "table" then return false end
  local n = 0
  for _ in pairs(v) do n = n + 1 end
  for i = 1, n do
    if v[i] == nil then return false end
  end
  return true
end

-- What keeps an id out of a pool, or nil. Each pool takes one kind of thing, so a fish, roe, an egg, a talent point, odds
-- and a reroll (kp:221) fit in neither: a provision is one of the four, and a keepsake a number that is no fish's item ID.
local REFUSED = {
  provision = function(id) return not SHIPS[id] and "kind" or nil end,
  keepsake = function(id)
    if not isWhole(id) then return "kind" end
    local _, _, isFish = ns.Species.of(id)
    return isFish and "fish" or nil
  end,
}

-- true, or false with the reason and the id it is about: "pool" (no list of entries), "kind", "fish", "twice", or "rung" (no
-- whole number, or a provision before the rung that ships it).
function Offers.checkPools(pools)
  if type(pools) ~= "table" then return false, "pool" end
  for _, kind in ipairs({ "keepsake", "provision" }) do
    if not isList(pools[kind]) then return false, "pool" end
    local seen = {}
    for _, entry in ipairs(pools[kind]) do
      if type(entry) ~= "table" then return false, "pool" end
      local why = REFUSED[kind](entry.id)
      if why then return false, why, entry.id end
      if not isWhole(entry.rung) or entry.rung < (SHIPS[entry.id] or 1) then return false, "rung", entry.id end
      if seen[entry.id] then return false, "twice", entry.id end
      seen[entry.id] = true
    end
  end
  return true
end

-- A passed piece is free again (kp:226). The first draw excludes owned and taken pieces too.
-- The second draw, without an ownership list, excludes only pieces in offers still waiting.
local function heldBack(offers, owned)
  local out = {}
  if owned then
    for id in pairs(owned) do out[id] = true end
  end
  for _, offer in pairs(offers) do
    if offer.k and (not offer.taken or owned and offer.taken == "k") then out[offer.k] = true end
  end
  return out
end

-- One id of a pool, each as likely as the others, or nil when none is left. Each kind has its own stream.
local function draw(ctx, level, kind, without)
  local ids = {}
  for _, entry in ipairs(ctx.pools[kind]) do
    if entry.rung <= ctx.rung and not without[entry.id] then ids[#ids + 1] = entry.id end
  end
  local rng = ns.Rolls.newStream(ns.Rolls.seedFrom("offer", ctx.account, level, kind))
  return ns.Rolls.sample(rng, ids, 1)[1]
end

-- Returns the stored offer and whether it is new (kp:225). A waiting offer can lack a choice after damage or
-- an empty keepsake pool. Fill only those gaps, keeping the saved offer readable even if no draw is possible.
-- A new draw can refuse with "level" (no milestone), "account" (no seed), "provision" or checkPools' reasons.
function Offers.open(offers, level, ctx)
  if not isMilestone[level] then return nil, "level" end
  local saved = offers[level]
  if saved and (saved.taken or saved.k and saved.v) then return saved, false end
  if not ctx or not isWhole(ctx.account) or ctx.account >= 2 ^ 32 then return saved, not saved and "account" end
  local ok, why = Offers.checkPools(ctx.pools)
  if not ok then return saved, not saved and why end
  local offer = saved or { p = ns.KP.K107.pursePerLevel * level }
  if not offer.v then offer.v = draw(ctx, level, "provision", {}) end
  if not offer.v and not saved then return nil, "provision" end
  -- K107 promises three choices. Once all available pieces are owned, offer a second copy.
  if not offer.k then
    offer.k = draw(ctx, level, "keepsake", heldBack(offers, ctx.owned)) or draw(ctx, level, "keepsake", heldBack(offers))
  end
  offers[level] = offer
  return offer, not saved
end

-- Opens every milestone up to the Keeper's level that has no offer yet: at each level-up, and once for the levels that
-- rung 1 paid without one (docs/design/milestone-readiness.md:63-65). Returns the levels opened, and open's reason if it
-- refused.
function Offers.openEarned(offers, level, ctx)
  local opened = {}
  for _, milestone in ipairs(Offers.MILESTONES) do
    if milestone <= level then
      local offer, fresh = Offers.open(offers, milestone, ctx)
      if not offer then return opened, fresh end
      if fresh then opened[#opened + 1] = milestone end
    end
  end
  return opened
end

-- Takes one option, for good. kind is one of K107's. Returns { kind, id } or, for a purse, { kind, amount }: the caller pays
-- it out. Refusals: "none" (no offer at this level), "taken" (already claimed), "kind", "absent" (choice missing).
function Offers.claim(offers, level, kind)
  local offer, field = offers[level], FIELD[kind]
  if not offer then return nil, "none" end
  if offer.taken then return nil, "taken" end
  if not field then return nil, "kind" end
  if not offer[field] then return nil, "absent" end
  offer.taken = field
  if kind == "purse" then return { kind = kind, amount = offer.p } end
  return { kind = kind, id = offer[field] }
end

-- The levels whose offer is not yet claimed, lowest first. It waits forever (kp:226).
function Offers.waiting(offers)
  local levels = {}
  for _, level in ipairs(Offers.MILESTONES) do
    if offers[level] and not offers[level].taken then levels[#levels + 1] = level end
  end
  return levels
end

-- Never draw or pay during repair. The level proves the purse. A lost draw waits for open, and a claimed
-- level stays closed. An unreadable claim counts as taken without reserving a piece, as a purse would.
-- Only the current Stall.pool can supply a waiting keepsake. A taken choice is history even if the level was lost.
function Offers.repair(offers, rung, earned, pool)
  local notes, stray, available = {}, 0, {}
  for _, piece in ipairs(pool) do available[piece.id] = true end
  for level in pairs(offers) do
    if not isMilestone[level] then offers[level], stray = nil, stray + 1 end
  end
  if stray > 0 then notes[1] = "keeper.offers had entries outside milestones: dropped " .. stray end
  for _, level in ipairs(Offers.MILESTONES) do
    local offer, path = offers[level], "keeper.offers." .. level
    if type(offer) == "table" and (level <= earned or offer.taken ~= nil) then
      local function drop(field)
        offer[field] = nil
        notes[#notes + 1] = path .. "." .. field .. " was damaged: dropped"
      end
      local taken = offer.taken
      if taken ~= nil and taken ~= "k" and taken ~= "p" and taken ~= "v" then
        offer.taken = "p"
        notes[#notes + 1] = path .. ".taken was damaged: kept closed"
      end
      if offer.k ~= nil and (REFUSED.keepsake(offer.k) or not offer.taken and not available[offer.k]) then drop("k") end
      local purse = ns.KP.K107.pursePerLevel * level
      if offer.p ~= purse then
        offer.p = purse
        notes[#notes + 1] = path .. ".p was damaged: now " .. purse
      end
      if offer.v ~= nil and (REFUSED.provision(offer.v) or not offer.taken and SHIPS[offer.v] > rung) then drop("v") end
    elseif offer ~= nil then
      offers[level] = nil
      notes[#notes + 1] = path .. " was damaged: dropped"
    end
  end
  return notes
end
