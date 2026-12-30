-- Keeper's Path. Pure. Implements docs/design/brief.md#decided-level-progression-2026-12-01.
-- The db passed here may be the draft of a catch. Never read the live account alongside it.
local _, ns = ...
local Path = {}
ns.Path = Path
local LIMIT = 2 ^ 53 - 1 -- largest whole count in a save (living-barrel.md section 1)

local L = {
  rank = "%s Keeper",
  purse = "%d Glimmer", food = "Premium food", respec = "Free respec", stall = "Stall credit",
  keepsake = "Keepsake",
  pieces = { -- names and model IDs from Data/Decor.lua:42-44,68-77
    [189093] = "Fishing pole", [189092] = "Tackle box", [189091] = "Fish rack",
    [201490] = "Darkshore anchor", [200952] = "Ahn'Qiraj chest", [219372] = "Treasure chest",
    [195179] = "Trunk", [201292] = "Coral tree", [200819] = "Water plant", [200822] = "Sea plant",
    [194204] = "Borean seaweed", [189085] = "Blue fish", [189086] = "Green fish",
  },
}

local ICON = {
  purse = 132877, stall = 133784, -- docs/design/ui-style.md:159,192
  food = 237349, respec = 237382, -- docs/research/wow-assets.md:187,345
}

-- Choices are permanent, so only offer food the account can use and pieces the stall can sell.
function Path.openEarned(db, mode)
  local k, rung = db.keeper, ns.KeeperPath.shipped
  if rung == 1 or mode == "waiting" or k.level < ns.Offers.MILESTONES[1] then return {} end
  -- A newer save can leave the temporary tank without an account seed. Use the same fallback
  -- as Living.Start for the draw alone. A read-only session never writes a seed (contract section 7).
  local account = db.seed
  if account == 0 and mode == "temporary" then account = 1 end
  if account == 0 then return {} end
  local owned, keepsakes, provisions = {}, {}, {}
  for id, count in pairs(db.aquarium.decor) do
    if count > 0 then owned[id] = true end
  end
  for _, piece in ipairs(ns.Stall.pool(ns.DecorData, rung)) do
    if type(piece.id) == "number" then keepsakes[#keepsakes + 1] = piece end
  end
  local tier = ns.Pantry.tier(k.skills.cooking or 0, k.level)
  for _, entry in ipairs(ns.Offers.PROVISIONS) do
    if entry.id ~= "food" or tier > 0 then provisions[#provisions + 1] = entry end
  end
  return ns.Offers.openEarned(k.offers, k.level, { account = account, rung = rung, owned = owned,
    pools = { keepsake = keepsakes, provision = provisions } })
end

-- Match the migration's handling of a nearly full wallet. Never turn a valid balance into
-- one that repair would discard. Only report what arrived.
function Path.credit(db, amount)
  local wallet = db.wallet
  local paid = math.min(amount, LIMIT - wallet.glimmer)
  wallet.glimmer = wallet.glimmer + paid
  return paid
end

-- Purses are already paid. The other results are the credited Glimmer, XP and the bank's part
-- of that XP. Only a catch supplies eligible XP. Give direct awards first so no banked XP is lost.
function Path.gain(db, xp, offerMode, eligible)
  local k = db.keeper
  local room = LIMIT - math.max(k.total, k.xp)
  xp = math.min(room, xp)
  local banked = 0
  if eligible and ns.KeeperPath.shipped > 1 then
    banked = ns.Bank.draw(k, math.min(eligible, room - xp))
    xp = xp + banked
  end
  local levels, purses = ns.Keeper.add(k, xp)
  local paid = Path.credit(db, purses)
  if paid < purses then
    local left = paid
    for _, row in ipairs(levels) do
      row.purse = math.min(row.purse, left)
      left = left - row.purse
    end
  end
  if #levels > 0 then Path.openEarned(db, offerMode) end
  return levels, paid, xp, banked
end

-- Rank keys and title formats follow Data/Feats.lua:21-22. The window supplies the player's name.
function Path.titles(k)
  local ranks, rows = ns.K.K57, {}
  local function add(level, name)
    if level <= k.level then
      rows[#rows + 1] = { key = "rank:" .. level, level = level, text = name .. " %s" }
    end
  end
  if ns.KeeperPath.shipped > 1 then
    for i, level in ipairs(ranks.rankLevels) do
      local name = ranks.ranks[i]
      add(level, name:match(" Keeper$") and name or L.rank:format(name))
    end
    add(ranks.levelCap, ranks.capTitle)
  end
  return rows
end

local function earned(k, key)
  if not key then return false end
  for _, row in ipairs(Path.titles(k)) do
    if key == row.key then return true end
  end
  return false
end

function ns.Game:Wear(key)
  local k = self.db.keeper
  if key ~= nil and not earned(k, key) then return nil, "title" end
  k.title = key
  return true
end

function Path.view(k)
  local view = ns.Keeper.view(k)
  if ns.KeeperPath.shipped > 1 then
    view.bank, view.waiting = k.bank, ns.Offers.waiting(k.offers)
    view.points = ns.Talents.points(k.level) - ns.Talents.spent(k.talents)
    if earned(k, k.title) then view.title = k.title end
  end
  return view
end

-- Only the three saved choices and the claim mark belong to the account. Build a fresh, dense
-- list for the window, even when repair has removed a missing keepsake.
local function choice(saved)
  local options = {}
  local piece = ns.DecorData.byID[saved.k]
  if piece then
    options[1] = { kind = "keepsake", id = saved.k, icon = piece.icon, name = L.pieces[saved.k] or L.keepsake }
  end
  options[#options + 1] = { kind = "purse", name = L.purse:format(saved.p), icon = ICON.purse, amount = saved.p }
  local id = saved.v
  if ICON[id] then
    local amount = id == "stall" and saved.p or id == "food" and ns.KP.K107.foodChamberDays or 1
    options[#options + 1] = { kind = "provision", id = id, name = L[id], icon = ICON[id], amount = amount }
  end
  return { k = saved.k, p = saved.p, v = id, taken = saved.taken, options = options }
end

-- One row for every level after the first. Reading never draws an offer.
function Path.cards(k)
  local rows = {}
  for level = 2, ns.KP.K101.cap do
    local saved = k.offers[level]
    rows[#rows + 1] = { level = level, reached = level <= k.level, reward = ns.KeeperPath.line(level),
      purse = ns.KP.K106.glimmerPerLevel * level, milestone = level % ns.KP.K107.every == 0,
      offer = saved and choice(saved) or nil }
  end
  return rows
end

-- Every price is a whole amount. An item paid for with a credit can cost zero.
function Path.pay(db, glimmer)
  local wallet = db.wallet
  if type(glimmer) ~= "number" or glimmer < 0 or glimmer > wallet.glimmer or glimmer ~= math.floor(glimmer) then
    return nil, "glimmer"
  end
  wallet.glimmer = wallet.glimmer - glimmer
  return true
end

-- A piece can already be standing in the tank when the player takes a second copy.
function Path.give(db, id)
  local owned = db.aquarium.decor
  owned[id] = (owned[id] or 0) + 1
end

-- Provision credits wait in the account until the player chooses to spend them.
local provisions = {
  food = function(db)
    local servings = ns.KP.K107.foodChamberDays
    if db.food.stock > LIMIT - servings then return nil, "full" end
    ns.Pantry.grant(db.food, servings)
    return true
  end,
  respec = function(db)
    local free = db.keeper.free
    if free.respec == LIMIT then return nil, "full" end
    free.respec = free.respec + 1
    return true
  end,
  stall = function(db, price)
    local credit = db.keeper.free.stall
    credit[#credit + 1] = price
    return true
  end,
}

function ns.Game:ClaimOffer(level, kind)
  local db = self.db
  local offer = db.keeper.offers[level]
  if not offer or ns.KeeperPath.shipped == 1 then return nil, "none" end
  -- Validate on a copy. Unlike an automatic purse, a choice can wait until all of it fits.
  local draft = ns.Util.shallowCopy(offer)
  local reward, why = ns.Offers.claim({ [level] = draft }, level, kind)
  if not reward then return nil, why end
  if kind == "keepsake" then
    if db.aquarium.decor[reward.id] == LIMIT then return nil, "full" end
    Path.give(db, reward.id)
  elseif kind == "purse" then
    if db.wallet.glimmer > LIMIT - reward.amount then return nil, "full" end
    Path.credit(db, reward.amount)
  else
    local give = provisions[reward.id]
    if not give then return nil, "absent" end
    local ok, reason = give(db, offer.p)
    if not ok then return nil, reason end
  end
  offer.taken = draft.taken
  return true
end
