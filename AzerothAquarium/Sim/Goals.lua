-- Goals: the lines of the goal list, and what the login ledger says. Pure.
-- Implements docs/design/brief.md#decided-level-progression-2026-12-01: "so there is always something exciting to be progressing
-- toward". Rules: docs/design/keepers-path.md section 5.1 (kp below), K110 in ns.KP; docs/design/feats.md:472-475 (feats below)
-- for the pins, K204 and K211 for the ledger; docs/design/owner-forks.md#decided-line-home-2026-12-25, over kp:258: the list "opens
-- only when pinned".
-- Nothing here pays anything, and nothing tells of a guarantee against bad luck. Both functions are given plain copies of what other
-- modules reported, change none of them, and give back keys and numbers: the words belong to the windows. What never changes comes
-- out of the Data files: Constants, Pages, Species, Orders, Decor and Feats.
--   Goals.lines(ctx)  -> { { kind, done, have, need, args }, ... }, five at most, in the order in which they stand:
--       level      args = { level = the next one, reward and rung = as ns.Keeper.view has them }. have and need: XP
--       then the next unlock, one of these three
--       frame      { level, name, keeper = the Keeper level that is still missing, or nil }. Glimmer
--       companion  { companion = its id }. Glimmer; no count for one that joins for nothing
--       feat       { feat = its id, pinned = true or nil, rung = its own while that has not shipped, which only a pinned one can
--                  have }. As on its card. Pinned ones stand below the unlock
--       then up to three for the water where the player is: first the pinned Feats, then
--       species    { page, species = a fish still to find there, met = whether the account knows it }. No count
--       star       { page, star = 1 or 2, grade = the least that counts, or nil for any, any = true where any kind of fish
--                  counts }. Fish of the page. The bar can be full before the star is there: then the next catch on the page
--                  brings it (Sim/Codex.lua)
--       order      { cadence, index, t = its template, page, item, day = ctx.day }, as in ns.Orders. Its own count
--       page       { page, star = the next one there }: another page, only where this water gives none of the three above. No count
--     done: the goal of a line in ctx.before is reached. The line keeps its place, and what would follow waits. Without `before`
--       nothing comes back as done. A star of a page that the player has left in the meantime comes without its count.
--     ctx = {
--       pinned = the player has the list open; fight, instance, restricted = what hides it. Hidden, the answer is an empty list,
--         and nothing else of ctx is read
--       before     the lines of the last answer, or nil. The caller takes a finished one out when K110.doneHoldSec are over
--       rung       the one that has shipped
--       keeper     ns.Keeper.view's
--       glimmer    what is in the wallet
--       frame      ns.Aquarium.nextFrame's, nil after the last one
--       companions { { id, status = the first that ns.Companions.status says, price }, ... } of ns.CompanionsData.list
--       feats      { { id, rung, have, need = ns.Feats.progress's, earned }, ... }: the Feats that the player may see, so none that
--                  is hidden until it is earned (K210)
--       pins       the saved feats.track
--       page       ns.Codex.pageView's for the map of this moment, or nil
--       seen       { [species] = its best grade }: codex.pages[page.id].seen, or nil. pageView has only the whole account's best
--       stars      { [page's id] = its stars }. A page that is not in it has none
--       orders     { { cadence, index, t, page, item, n, target, done }, ... }: the saved ones, with their list and place in it
--       day        the saved orders.daily.day, by which a finished order is found again
--       fishing    the Fishing skill of the character, with what his pole and lure add if the caller knows that, or nil }
--   Goals.ledger(ctx) -> { { kind, args }, ... }: what this login brought, one entry a kind and none that has nothing to say
--     ctx: each field may be nil                                          entry
--       rested     hundredths of an hour, ns.Rested.loggedIn's            rested  { centiHours }
--       settled    { levels, glimmer }: ns.Keeper.add's, for old XP       levels  { level = the last one, count, glimmer = the purses }
--       credit     the ids of the Feats from before the install           credit  { count, points }
--       feats      the ids of the others that this login found            feats   { count, points }
--       offers     the levels that ns.Offers.openEarned opened            offers  { levels }
--       points     unspent talent points                                  points  { count }
--       late       ns.Orders.roll's                                       late    { count, glimmer, xp }
--       newOrders  { weekly, daily }: how many this login drew            orders  { weekly, daily }
--       bank       XP that waits in it                                    banked  { xp }
--       food       { id, left } of the one that still works, id or nil    food    { id, left = played seconds }
local _, ns = ...

local Goals = {}
ns.Goals = Goals

local ipairs, pairs, type = ipairs, pairs, type
local floor, max, min = math.floor, math.max, math.min

local HEFTY = 4 -- what the second star asks for (docs/design/gdd.md:464; ns.Resident.GRADES)
local STARS = 2 -- of a page. The third is its Legend, and rumours come with that rung too (docs/design/gdd.md:966)

-- From which Fishing skill each of the six bands of Data/Pages.lua is the player's: that at which nothing gets away any more in the
-- band before it, but for the last one that which its waters ask for, since the 300 of the band before it is too little there.
-- docs/research/forever-fishing.md:158-163, a lead from Classic.
local BANDS = { 1, 25, 75, 150, 225, 330 }

local function newLine(kind, args, have, need)
  return { kind = kind, done = false, have = have, need = need, args = args }
end

local function setOf(ids)
  local set = {}
  for _, id in ipairs(ids) do set[id] = true end
  return set
end

local function levelLine(ctx)
  local keeper = ctx.keeper
  local after = keeper.next
  if not after then return nil end
  return newLine("level", { level = after.level, reward = after.reward, rung = after.rung }, keeper.xp, keeper.need)
end

-- How much of the way is done, 0 to 1. Whatever costs nothing is there already.
local function share(have, need) return need > 0 and min(have / need, 1) or 1 end

-- What there is at most of the things that Feats count, where the list asks for more than there is yet (Data/Feats.lua).
local THERE = {
  species = function()
    local n = 0
    for _, species in ipairs(ns.Species.list) do
      if not species.seasonal then n = n + 1 end
    end
    return n
  end,
  decor = function(rung)
    local all = {}
    for _, piece in ipairs(ns.DecorData.rows) do
      if not piece.held and piece.rung <= rung then all[piece.id] = 1 end
    end
    return ns.Decor.unique(all)
  end,
  sets = function(rung)
    local n = 0
    for _, set in ipairs(ns.DecorData.sets) do
      local isWhole = set.rung <= rung
      for _, piece in ipairs(set.pieces) do isWhole = isWhole and not piece.held end
      if isWhole then n = n + 1 end
    end
    return n
  end,
}

-- Whether what there is allows this Feat, and every Feat that it needs.
local function isWithinReach(id, rung)
  for _, row in ipairs(ns.FeatsData.rows) do
    if row.id == id then
      local need = row.need
      if THERE[need.fact] and need.atLeast > THERE[need.fact](rung) then return false end
      for _, part in ipairs(need.all or {}) do
        if not isWithinReach(part, rung) then return false end
      end
    end
  end
  return true
end

-- Whether somebody can earn it today. The Feats of a later rung stand on their cards, but nothing can bring them yet.
local function isOpen(feat, ctx) return not feat.earned and feat.rung <= ctx.rung and isWithinReach(feat.id, ctx.rung) end

local function featLine(feat, ctx, pinned)
  return newLine("feat", { feat = feat.id, pinned = pinned, rung = feat.rung > ctx.rung and feat.rung or nil }, feat.have, feat.need)
end

-- TUNABLE [T]: kp:248 says "the nearest of", and not how Glimmer and a Feat's count compare. Here it is by the share of the way that
-- is done. A frame needs its Keeper level as well, so it is as near as the one of the two that is further away. Of two alike a frame
-- goes before a companion, and a companion before a Feat. "Within reach" is a Feat that somebody can earn today. Of a pinned one
-- nothing asks that, for the player chose it.
local function unlockLine(ctx)
  local nearest, most = nil, -1
  local function offer(line, way)
    if way > most then nearest, most = line, way end
  end
  local frame = ctx.frame
  if frame then
    local keeper = ctx.keeper.level < frame.keeper and frame.keeper or nil
    offer(newLine("frame", { level = frame.level, name = frame.name, keeper = keeper }, min(ctx.glimmer, frame.cost), frame.cost),
      min(share(ctx.glimmer, frame.cost), share(ctx.keeper.level, frame.keeper)))
  end
  for _, companion in ipairs(ctx.companions) do
    local price = companion.price
    if companion.status == "open" then
      local line = newLine("companion", { companion = companion.id })
      if price > 0 then line.have, line.need = min(ctx.glimmer, price), price end
      offer(line, share(ctx.glimmer, price))
    end
  end
  local pinned, feat, way = setOf(ctx.pins), nil, -1
  for _, each in ipairs(ctx.feats) do
    if not pinned[each.id] and share(each.have, each.need) > way and isOpen(each, ctx) then
      feat, way = each, share(each.have, each.need)
    end
  end
  if feat then offer(featLine(feat, ctx), way) end
  return nearest
end

-- As in Sim/Codex.lua.
local function isID(v) return type(v) == "number" and v > 0 and v < 2 ^ 53 and v == floor(v) end

local function isSeen(ctx, item) return ctx.seen ~= nil and ctx.seen[item] ~= nil end

local function speciesLine(ctx)
  for _, row in ipairs(ctx.page.rows) do
    if row.required and not isSeen(ctx, row.item) then
      return newLine("species", { page = ctx.page.id, species = row.item, met = row.caught > 0 })
    end
  end
end

-- The best fish caught on the page, of any kind but a seasonal one, which brings no star (Sim/Codex.lua). A key that is no item ID
-- is not ours: Codex.repair leaves it where it is.
local function bestSeen(ctx)
  local best = 0
  for item, grade in pairs(ctx.seen or {}) do
    if isID(item) and not ns.Species.of(item).seasonal then best = max(best, grade) end
  end
  return best
end

local function starLine(ctx, star)
  if star > STARS then return nil end
  local page, have, need = ctx.page, 0, 0
  local grade = star == 2 and HEFTY or nil
  for _, row in ipairs(page.rows) do
    if row.required then
      need = need + 1
      if (ctx.seen and ctx.seen[row.item] or 0) >= (grade or 1) then have = have + 1 end
    end
  end
  local any = need == 0 or nil -- Codex.TUNABLE.anyFish
  if any then have, need = bestSeen(ctx) >= (grade or 1) and 1 or 0, 1 end
  return newLine("star", { page = page.id, star = star, grade = grade, any = any }, have, need)
end

-- Whether a catch in this water brings an order forward. One of a template that Data/Orders.lua does not have does not count.
local function isAdvanced(order, page)
  local row = ns.OrdersData.byID[order.t]
  if order.done or not row then return false end
  if row.act == "star" then return page ~= nil and page.stars < row.stars end
  return row.act == "catch" and (not order.page or page ~= nil and order.page == page.id)
end

local function lineOfOrder(order, ctx)
  return newLine("order", { cadence = order.cadence, index = order.index, t = order.t, page = order.page, item = order.item,
    day = ctx.day }, order.n, order.target)
end

-- TUNABLE [T]: of several orders the first one that counts here alone, else the first of the list. No document says which.
local function orderLine(ctx)
  local first
  for _, order in ipairs(ctx.orders) do
    if isAdvanced(order, ctx.page) and (not first or order.page and not first.page) then first = order end
  end
  return first and lineOfOrder(first, ctx)
end

local function bandOf(fishing)
  local band = 1
  for i, from in ipairs(BANDS) do
    if fishing >= from then band = i end
  end
  return band
end

-- TUNABLE [T]: kp:255 says "the nearest page in your skill band with something missing", and no file knows a distance. Something is
-- missing while one of the first two stars is. The player's band comes first, then the easier ones, the hardest of them before the
-- others, so that there is a goal while he can fish one. Never a harder one. Within a band the pages of the continent where he stands
-- come first, in the order of the Codex. A page whose skill no source gives is in no band.
local function pageLine(ctx)
  local own, region = bandOf(ctx.fishing or 0), ctx.page and ns.Pages.byID[ctx.page.id].region
  local nearest, least
  for _, page in ipairs(ns.Pages.all) do
    if page.skill and page.skill <= own and (ctx.stars[page.id] or 0) < STARS then
      local far = own - page.skill
      if region and page.region ~= region then far = far + 0.5 end -- less than a band
      if not least or far < least then nearest, least = page.id, far end
    end
  end
  return nearest and newLine("page", { page = nearest, star = (ctx.stars[nearest] or 0) + 1 })
end

-- The order of an earlier line as it is now, or nil. A new day takes the finished dailies out and moves the others up (Orders.roll).
-- Two dailies can be alike, and the line was about the first open one of them: so on the same day it is the one in the same place,
-- and after a new day the first.
local function sameOrder(args, ctx)
  for _, order in ipairs(ctx.orders) do
    if order.cadence == args.cadence and order.t == args.t and order.page == args.page and order.item == args.item
      and (order.index == args.index or ctx.day ~= args.day) then return order end
  end
end

-- The line of an earlier one whose goal is reached by now, as it stands today, or nothing.
local REACHED = {
  level = function(line, ctx) return ctx.keeper.level >= line.args.level and line end,
  frame = function(line, ctx)
    local args = line.args
    return (not ctx.frame or ctx.frame.level > args.level)
      and newLine("frame", { level = args.level, name = args.name }, line.have, line.need)
  end,
  companion = function(line, ctx)
    for _, companion in ipairs(ctx.companions) do
      if companion.id == line.args.companion then return companion.status == "owned" and line end
    end
  end,
  feat = function(line, ctx)
    for _, feat in ipairs(ctx.feats) do
      if feat.id == line.args.feat then return feat.earned and line end
    end
  end,
  -- What was found on a page where the player is no more is not known here, nor how many fish it asks for now: only its stars are.
  species = function(line, ctx)
    local args = line.args
    return ctx.page and ctx.page.id == args.page and isSeen(ctx, args.species)
      and newLine("species", { page = args.page, species = args.species, met = true })
  end,
  star = function(line, ctx)
    local args = line.args
    if (ctx.stars[args.page] or 0) < args.star then return nil end
    return ctx.page and ctx.page.id == args.page and starLine(ctx, args.star) or newLine("star", args)
  end,
  order = function(line, ctx)
    local order = sameOrder(line.args, ctx)
    return order and order.done and lineOfOrder(order, ctx)
  end,
  page = function() return nil end, -- once he is there, the page's own goals follow
}

-- The finished ones of the earlier lines by their place in the list, and as pins all the pinned Feats in their order.
local PLACE = { frame = "unlock", companion = "unlock", feat = "unlock" }
local function heldLines(ctx)
  local held = { pins = {} }
  for _, line in ipairs(ctx.before or {}) do
    local now = not line.done and REACHED[line.kind](line, ctx)
    if now then line = { kind = now.kind, done = true, have = now.need, need = now.need, args = now.args } end
    if line.args.pinned then
      held.pins[#held.pins + 1] = line
    elseif line.done then
      held[PLACE[line.kind] or line.kind] = line
    end
  end
  return held
end

-- A finished one stays between those that stood beside it.
local function pinLines(ctx, before)
  local out, open, pinned = {}, {}, setOf(ctx.pins)
  for _, feat in ipairs(ctx.feats) do
    if not feat.earned then open[feat.id] = feat end
  end
  local function add(id)
    if pinned[id] and open[id] then out[#out + 1] = featLine(open[id], ctx, true) end
    pinned[id] = nil
  end
  for _, line in ipairs(before) do
    if line.done then out[#out + 1] = line else add(line.args.feat) end
  end
  for _, id in ipairs(ctx.pins) do add(id) end
  return out
end

-- TUNABLE [T]: a pinned Feat takes one of the three places (feats:473), and no document says which. It is the first, for the player
-- chose it, and it stays where it is when he goes to another water. A finished line keeps its place, whatever else there is to say.
function Goals.lines(ctx)
  local lines = {}
  if not ctx.pinned or ctx.fight or ctx.instance or ctx.restricted then return lines end
  local held = heldLines(ctx)
  lines[1] = held.level or levelLine(ctx)
  lines[#lines + 1] = held.unlock or unlockLine(ctx)

  local here, room = pinLines(ctx, held.pins), ns.KP.K110.suggestions
  local pins = #here
  here[#here + 1] = held.species or ctx.page and speciesLine(ctx) or nil
  here[#here + 1] = held.star or ctx.page and starLine(ctx, ctx.page.stars + 1) or nil
  here[#here + 1] = held.order or orderLine(ctx)
  if #here == pins then here[#here + 1] = pageLine(ctx) end
  for _, line in ipairs(here) do
    if line.done then room = room - 1 end
  end
  for _, line in ipairs(here) do
    if line.done or room > 0 then lines[#lines + 1] = line end
    if not line.done then room = room - 1 end
  end
  return lines
end

-- How many Feats these are, and what they are worth together.
local function worth(ids)
  local wanted, points = setOf(ids), 0
  for _, row in ipairs(ns.FeatsData.rows) do
    if wanted[row.id] then points = points + row.points end
  end
  return { count = #ids, points = points }
end

local function some(n) return n ~= nil and n > 0 end
local function any(list) return list ~= nil and #list > 0 end

-- TUNABLE [T]: no document gives the order. What came by itself stands first, then what waits for the player, then what goes on.
function Goals.ledger(ctx)
  local out = {}
  local function add(kind, args) out[#out + 1] = { kind = kind, args = args } end
  if some(ctx.rested) then add("rested", { centiHours = ctx.rested }) end
  local bought = ctx.settled and ctx.settled.levels
  if any(bought) then add("levels", { level = bought[#bought].level, count = #bought, glimmer = ctx.settled.glimmer }) end
  if any(ctx.credit) then add("credit", worth(ctx.credit)) end
  if any(ctx.feats) then add("feats", worth(ctx.feats)) end
  if any(ctx.offers) then add("offers", { levels = ns.Util.shallowCopy(ctx.offers) }) end
  if some(ctx.points) then add("points", { count = ctx.points }) end
  if any(ctx.late) then
    local sum = { count = #ctx.late, glimmer = 0, xp = 0 }
    for _, pay in ipairs(ctx.late) do sum.glimmer, sum.xp = sum.glimmer + pay.glimmer, sum.xp + pay.xp end
    add("late", sum)
  end
  local new = ctx.newOrders
  if new and new.weekly + new.daily > 0 then add("orders", { weekly = new.weekly, daily = new.daily }) end
  if some(ctx.bank) then add("banked", { xp = ctx.bank }) end
  local food = ctx.food
  if food and food.id then add("food", { id = food.id, left = food.left }) end
  return out
end
