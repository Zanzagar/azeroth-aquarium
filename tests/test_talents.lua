-- Data/Talents.lua and Sim/Talents.lua: the three talent trees, and spending, reading and resetting their points
-- (docs/design/owner-forks.md#decided-power-from-levels-2026-12-07; docs/design/keepers-path.md:188-208, kp below).
-- Evidence tier: stub-verified. Pure data and arithmetic held against the document; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local ns = {}
for _, file in ipairs({ "Sim/Rolls.lua", "Sim/Keeper.lua", "Sim/Bank.lua", "Sim/Talents.lua", "Data/Constants.lua",
  "Data/Talents.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end
local Data, Talents, K = ns.TalentsData, ns.Talents, ns.K

-- "Legend's Pull" -> "legendsPull"
local function idOf(name)
  local id = name:gsub("%A", "")
  return id:sub(1, 1):lower() .. id:sub(2)
end

-- The document's own table (kp:201-208): a row a tier, a column a tree, and in each cell its nodes as
-- "Name: what it does (ranks) [K56]; ...". Returns the nodes tree by tree: { id, tree, tier, ranks, text, src }.
local function documentNodes()
  local path = "docs/design/keepers-path.md"
  local columns, trees, at = {}, nil, 0
  for line in io.lines(path) do
    at = at + 1
    local tier, opens, cells = line:match("^| (%d) %((%d+)%)[^|]* | (.+) |$")
    if line:find("^| Tier %(points in tree%)") then
      trees = {}
      for name in line:gmatch("| (%a+):") do trees[#trees + 1], columns[#trees + 1] = name, {} end
    elseif trees and tier then
      T.eq(tonumber(opens), 5 * (tier - 1), "the points that open tier " .. tier)
      local column = 0
      for cell in (cells .. " |"):gmatch("(.-) |%s*") do
        column = column + 1
        -- The ranks alone stay in brackets: the other brackets hold K-codes and anchors, some with a ";" of their own.
        local plain = cell:gsub("%b()", function(bracket) return bracket:match("^%(%d+%)$") or "" end)
        for entry in (plain .. ";"):gmatch("%s*(.-);") do
          local name, text, ranks = entry:match("^([^:]+): (.-) *%((%d+)%)")
          T.truthy(name, "a node that this test cannot read: " .. entry)
          table.insert(columns[column], { id = idOf(name), tree = trees[column], tier = tonumber(tier),
            ranks = tonumber(ranks), text = text, src = path .. ":" .. at })
        end
      end
      T.eq(column, 3, "the trees of tier " .. tier)
    elseif trees and line == "" then
      break
    end
  end
  local nodes = {}
  for _, column in ipairs(columns) do
    for _, node in ipairs(column) do nodes[#nodes + 1] = node end
  end
  return nodes, trees
end

T.describe("The talent trees", function()
  T.it("are the document's: its trees, and its nodes in their order with their tiers and ranks", function()
    local nodes, trees = documentNodes()
    T.eq(#nodes, 45, "the nodes in the document")
    T.deepEq(Data.trees, trees)
    for i, want in ipairs(nodes) do
      local node = Data.nodes[i]
      T.truthy(node, "no node " .. want.id)
      for _, field in ipairs({ "id", "tree", "tier", "ranks", "src" }) do
        T.eq(node[field], want[field], want.id .. "." .. field)
      end
    end
    T.eq(#Data.nodes, 45)
  end)

  -- kp:199: "Each of tiers 1-5 holds exactly 6 ranks and the capstone 1, so every tree holds 31."
  T.it("hold 6 ranks in each of tiers 1 to 5 and 1 in the last, 31 a tree", function()
    local ranks = {}
    for _, node in ipairs(Data.nodes) do
      ranks[node.tree] = ranks[node.tree] or { 0, 0, 0, 0, 0, 0 }
      ranks[node.tree][node.tier] = ranks[node.tree][node.tier] + node.ranks
    end
    T.deepEq(ranks, { Husbandry = { 6, 6, 6, 6, 6, 1 }, Angling = { 6, 6, 6, 6, 6, 1 }, Aquascaping = { 6, 6, 6, 6, 6, 1 } })
  end)
end)

-- What one rank gives: the document's words, the effect's key, and the amount in the units of the K-row it changes.
local ONE_RANK = {
  heartyRations = { "meals +5 %", "mealShare", 0.05 },
  patientWaters = { "sulking starts 5 min later", "peckishMin", 5 },
  broodKeeper = { "+1 roe", "roe", 1 },
  gentleCurrent = { "making up −3 min", "makingUpMin", -3 },
  carefulNetting = { "a hatched fry arrives fed 10 min longer", "fryFedMin", 10 },
  swiftFry = { "growth −2 played hours of care once per fry", "fryCareHours", -2 },
  hardyStock = { "Frail's penalty −3 points", "frailYield", 0.03 },
  nurseryWing = { "+1 Nursery slot", "nurserySlots", 1 },
  fondParents = { "a parent rests 2 played h less", "parentRestHours", -2 },
  bloodlineInsight = { "roe previews show one more hidden trait", "previewTraits", 1 },
  calmWaters = { "a Peckish fish produces +0.1 more", "peckishProduction", 0.1 },
  lineageLore = { "Study −10 %", "studyShare", -0.1 },
  mutationWatch = { "mythic-mark floor −25 roe", "mythicGuaranteedBy", -25 },
  kindredSpawn = { "breeding pity 2 → 1 clutch", "missedClutches", -1 },
  kindredWaters = { "Kinship +1 point per catch", "kinshipPerCatch", 0.01 },
  tallTales = { "one more rumour may hold at once", "rumoursHeld", 1 },
  practisedEye = { "Prize-floor pity 30 → 25", "prizeWithin", -5 },
  steadyLine = { "catch Glimmer +1", "catchGlimmer", 1 },
  longKinship = { "Kinship lasts 10 min longer", "kinshipMin", 10 },
  fieldNotes = { "Codex star Glimmer +10 %", "starGlimmerShare", 0.1 },
  lunkerLore = { "Lunker pity −25 catches", "lunkerWithin", -25 },
  seasonedHand = { "turns optional after 125 catches, not 150", "codexOptionalAfter", -25 },
  legendsPull = { "Legend roll ×1.05", "legendRollShare", 0.05 },
  sheenSeeker = { "sheen pity −25 catches", "sheenWithin", -25 },
  trophyEye = { "Lunker weight +5 %", "lunkerWeightShare", 0.05 },
  homeWaters = { "\"while fishing\" lasts 5 min longer", "whileFishingMin", 5 },
  patientAngler = { "Legend guarantee −5 catches", "legendWithin", -5 },
  secondChances = { "a get-away counts ⅝, then ¾,", "getAwayCounts", 0.125 },
  anglersInstinct = { "Lunker odds +0.1 point", "lunkerChance", 0.001 },
  deepFloor = { "floor cap +10 %", "floorShare", 0.1 },
  quickHands = { "click in flight +0.05", "clickInFlight", 0.05 },
  wideSweep = { "Sweep also gathers chambers off view", "sweepsOffView", 1 },
  shrewdBuilder = { "chamber upgrades −2.5 %", "chamberCostShare", -0.025 },
  welcomingWaters = { "visitor rolls +10 %", "visitorRollShare", 0.1 },
  openHouse = { "visitors stay 10 min longer", "visitorStayMin", 10 },
  stallholder = { "+1 stall slot", "stallSlots", 1 },
  comfortCraft = { "+1 Comfort per chamber level", "comfortPerLevel", 1 },
  decoratorsEye = { "decor −5 %", "decorCostShare", -0.05 },
  tidyShoals = { "Shoaling +1 %", "shoaling", 0.01 },
  habitatLore = { "wrong salinity ×0.95, not ×0.9", "wrongSalinity", 0.05 },
  lurkerWarden = { "the Lurker's purse +25 %", "lurkerPurseShare", 0.25 },
  trophyHall = { "Trophy Wall cap +2 %", "trophyMax", 0.02 },
  grandDesign = { "set bonus +1 %", "setBonus", 0.01 },
  reserveKeeper = { "+5 Reserve slots", "reserveSlots", 5 },
  masterAquascaper = { "+3 % per complete set, to 15 %", "productionPerSet", 0.03 },
}
local LAST = 7 -- the last rung that brings a talent's system

T.describe("A talent's effect", function()
  T.it("is what the document says a rank gives, under a key of its own", function()
    local seen = {}
    for _, node in ipairs((documentNodes())) do
      local want = ONE_RANK[node.id]
      T.truthy(node.text:find(want[1], 1, true), node.id .. " reads: " .. node.text)
      local got = Talents.effects({ [node.id] = 1 }, LAST)
      T.near(got[want[2]], want[3], 1e-12, node.id)
      got[want[2]] = nil
      T.eq(next(got), nil, node.id .. " has one effect")
      T.falsy(seen[want[2]], "two nodes give " .. want[2])
      seen[want[2]] = true
    end
  end)

  T.it("grows by the same amount with every rank, beside those of the other nodes", function()
    T.deepEq(Talents.effects({}, LAST), {})
    local got = Talents.effects({ patientWaters = 3, gentleCurrent = 2, kindredWaters = 0, reserveKeeper = 2 }, LAST)
    T.deepEq(got, { peckishMin = 15, makingUpMin = -6, reserveSlots = 10 })
  end)

  -- The end values that the document prints, or that other rows do.
  T.it("added to its K-row at full rank gives the values the documents print", function()
    local function full(id)
      for _, node in ipairs(Data.nodes) do
        if node.id == id then return Talents.effects({ [id] = node.ranks }, LAST)[ONE_RANK[id][2]] end
      end
    end
    T.eq(K.K15.prizeWithin + full("practisedEye"), 25, "Practised Eye: 30 -> 25")
    T.eq(K.K61.codexOptionalAfter + full("seasonedHand"), 125, "Seasoned Hand: 125, not 150")
    T.eq(K.K22.missedClutches + full("kindredSpawn"), 1, "Kindred Spawn: 2 -> 1")
    T.near(K.K62.wrongSalinity + full("habitatLore"), 0.95, 1e-12, "Habitat Lore")
    T.eq(K.K15.getAwayCounts + Talents.effects({ secondChances = 1 }, LAST).getAwayCounts, 5 / 8, "Second Chances, rank 1")
    T.eq(K.K15.getAwayCounts + full("secondChances"), 6 / 8, "Second Chances, rank 2")
    T.eq(K.K24.max + full("reserveKeeper"), K.K24.maxWithTalent, "Reserve Keeper: 70")
    T.near(K.K20.frailYield + full("hardyStock"), 0, 1e-12, "Hardy Stock takes all of the penalty")
    T.deepEq(Data.caps, { productionPerSet = 0.15 }, "Master Aquascaper: to 15 %") -- ONE_RANK holds the words
  end)

  T.it("never touches XP", function() -- kp:195
    for _, node in ipairs(Data.nodes) do
      T.falsy(node.effect:lower():find("xp", 1, true), node.id .. " gives " .. node.effect)
    end
  end)
end)

-- docs/design/gdd.md section 14: R5 has breeding, Study and the Nursery (:952), R6 chambers, decor sets, visitors, the
-- Lurker, Shoaling and mythic marks (:959), R7 rumours and Legends (:966). All else is in R1 or R2 (:929).
local LATER = {
  [5] = "broodKeeper carefulNetting swiftFry hardyStock nurseryWing fondParents bloodlineInsight lineageLore kindredSpawn",
  [6] = "wideSweep welcomingWaters openHouse comfortCraft tidyShoals habitatLore lurkerWarden mutationWatch grandDesign "
    .. "masterAquascaper",
  [7] = "tallTales legendsPull patientAngler",
}

T.describe("A talent whose system has not shipped", function()
  T.it("gives nothing until its rung", function()
    local from = {}
    for rung, ids in pairs(LATER) do
      for id in ids:gmatch("%a+") do from[id] = rung end
    end
    local all, later = {}, 0
    for _, node in ipairs(Data.nodes) do
      all[node.id] = node.ranks
      if from[node.id] then later = later + 1 end
    end
    T.eq(later, 22, "the nodes that wait for a later rung")
    for rung = 1, 8 do
      local got = Talents.effects(all, rung)
      for id, want in pairs(ONE_RANK) do
        T.eq(got[want[2]] ~= nil, rung >= (from[id] or 2), id .. " at rung " .. rung)
      end
    end
  end)
end)

T.describe("Talent points", function()
  T.it("come one a level from level 5: 46 by level 50", function() -- kp:319 (K106)
    for level, points in pairs({ [1] = 0, [4] = 0, [5] = 1, [6] = 2, [50] = 46 }) do
      T.eq(Talents.points(level), points, "level " .. level)
    end
  end)
end)

-- Spends one point for each rank of a build, in the trees' order, which goes up tier by tier. Returns the build that came
-- of it, and the first refusal's reason.
local function build(ranks, level)
  local got, refused = {}, nil
  for _, node in ipairs(Data.nodes) do
    for _ = 1, ranks[node.id] or 0 do
      local ok, reason = Talents.spend(got, node.id, level)
      refused = refused or (not ok and reason) or nil
    end
  end
  return got, refused
end

T.describe("Spending a point", function()
  T.it("gives the node a rank and counts in its tree", function()
    local ranks = {}
    T.eq(Talents.spent(ranks), 0)
    T.eq(Talents.canSpend(ranks, "heartyRations", 50), true)
    T.deepEq(ranks, {}, "asking spends nothing")
    T.eq(Talents.spend(ranks, "heartyRations", 50), true)
    T.eq(Talents.spend(ranks, "heartyRations", 50), true)
    T.eq(Talents.spend(ranks, "deepFloor", 50), true)
    T.deepEq(ranks, { heartyRations = 2, deepFloor = 1 })
    T.eq(Talents.spent(ranks, "Husbandry"), 2)
    T.eq(Talents.spent(ranks, "Aquascaping"), 1)
    T.eq(Talents.spent(ranks, "Angling"), 0)
    T.eq(Talents.spent(ranks), 3, "in all three")
  end)

  local function refuses(ranks, id, level, reason)
    local before = {}
    for each, rank in pairs(ranks) do before[each] = rank end
    local ok, why = Talents.canSpend(ranks, id, level)
    T.eq(ok, false, "canSpend " .. id)
    T.eq(why, reason, "canSpend " .. id)
    ok, why = Talents.spend(ranks, id, level)
    T.eq(ok, false, "spend " .. id)
    T.eq(why, reason, "spend " .. id)
    T.deepEq(ranks, before, "a refusal changes nothing")
  end

  T.it("needs a point the level has given", function()
    refuses({}, "heartyRations", 4, "points")
    local ranks = {}
    T.eq(Talents.spend(ranks, "heartyRations", 5), true)
    refuses(ranks, "heartyRations", 5, "points")
    refuses(ranks, "deepFloor", 5, "points") -- in another tree too
    T.eq(Talents.spend(ranks, "deepFloor", 6), true)
  end)

  T.it("stops at the node's ranks", function()
    refuses({ heartyRations = 3 }, "heartyRations", 50, "max")
    refuses({ heartyRations = 3, patientWaters = 2, broodKeeper = 1 }, "broodKeeper", 50, "max")
  end)

  T.it("in tier 2 needs 5 points in that tree, and points in the others do not count", function() -- kp:191
    local ranks = build({ heartyRations = 3, patientWaters = 1, kindredWaters = 3, deepFloor = 3 }, 50)
    refuses(ranks, "gentleCurrent", 50, "tier") -- 4 in Husbandry, 10 in all
    T.eq(Talents.spend(ranks, "patientWaters", 50), true)
    T.eq(Talents.spend(ranks, "gentleCurrent", 50), true)
  end)

  -- One tree filled from the bottom, all but one of the points that open each tier.
  T.it("in tier n needs 5 x (n - 1) points", function()
    local ranks = {}
    for _, step in ipairs({ { 5, "deepFloor deepFloor deepFloor quickHands quickHands", "openHouse" },
      { 10, "openHouse openHouse welcomingWaters welcomingWaters shrewdBuilder", "stallholder" },
      { 15, "stallholder comfortCraft comfortCraft comfortCraft decoratorsEye", "habitatLore" },
      { 20, "habitatLore tidyShoals tidyShoals tidyShoals lurkerWarden", "trophyHall" },
      { 25, "trophyHall trophyHall grandDesign grandDesign reserveKeeper", "masterAquascaper" } }) do
      for id in step[2]:gmatch("%a+") do
        refuses(ranks, step[3], 50, "tier")
        T.eq(Talents.spend(ranks, id, 50), true, id)
      end
      T.eq(Talents.spent(ranks, "Aquascaping"), step[1])
      T.eq(Talents.canSpend(ranks, step[3], 50), true, step[3] .. " at " .. step[1])
    end
    T.eq(Talents.spend(ranks, "masterAquascaper", 50), true)
    T.eq(Talents.spent(ranks), 26, "the price of a capstone") -- kp:199
  end)

  T.it("in a node whose system has not shipped opens the next tier, and gives nothing yet", function() -- kp:196
    local ranks = build({ kindredWaters = 3, tallTales = 2 }, 50)
    T.eq(Talents.canSpend(ranks, "steadyLine", 50), true)
    T.deepEq(Talents.effects(ranks, 2), { kinshipPerCatch = 0.03 })
    T.deepEq(Talents.effects(ranks, 7), { kinshipPerCatch = 0.03, rumoursHeld = 2 })
  end)

  T.it("names what stands in the way: a full node first, then its tier, then the points", function()
    refuses({ heartyRations = 3 }, "heartyRations", 5, "max")
    refuses({}, "masterAquascaper", 1, "tier")
    refuses({}, "noSuchTalent", 50, "unknown")
  end)
end)

-- A build with one point fewer in a node.
local function without(ranks, id)
  local less = {}
  for each, rank in pairs(ranks) do less[each] = rank end
  less[id] = less[id] - 1
  return less
end

T.describe("A whole build, from a save or from a pending Apply,", function()
  local function refused(ranks, level, reason)
    local ok, why = Talents.valid(ranks, level)
    T.eq(ok, false)
    T.eq(why, reason)
  end

  T.it("is sound when points spent one by one could make it", function()
    T.eq(Talents.valid({}, 1), true)
    T.eq(Talents.valid({ heartyRations = 1, deepFloor = 0 }, 5), true, "a rank of 0 is none")
    T.eq(Talents.valid({ heartyRations = 3, patientWaters = 2, gentleCurrent = 1 }, 10), true)
  end)

  T.it("is refused with more points than the level gives", function()
    refused({ heartyRations = 2 }, 5, "points")
    refused({ heartyRations = 1, deepFloor = 1 }, 5, "points")
  end)

  T.it("is refused with too many ranks in a node, or a node that does not exist", function()
    refused({ heartyRations = 4 }, 50, "max")
    refused({ noSuchTalent = 1 }, 50, "unknown")
  end)

  T.it("is refused with a rank that is no whole number, or when it is no table", function()
    for _, rank in ipairs({ -1, 0.5, 0 / 0, "1", true, false, {} }) do refused({ heartyRations = rank }, 50, "damaged") end
    refused({ heartyRations = math.huge }, 50, "max")
    refused(nil, 50, "damaged")
    refused("heartyRations", 50, "damaged")
  end)

  T.it("is refused with a tier that its tree had not opened", function()
    refused({ gentleCurrent = 1 }, 50, "tier")
    refused({ heartyRations = 3, patientWaters = 1, deepFloor = 3, gentleCurrent = 1 }, 50, "tier")
    -- 5 points in the tree, but the fifth could not have been spent: only the tiers below count.
    refused({ heartyRations = 3, patientWaters = 1, gentleCurrent = 3 }, 50, "tier")
    refused({ heartyRations = 3, patientWaters = 2, gentleCurrent = 3, broodKeeper = 1, swiftFry = 1 }, 50, "tier")
  end)

  T.it("never holds two capstones at level 50", function() -- kp:199: 52 points
    local two = build({ heartyRations = 3, patientWaters = 2, broodKeeper = 1, gentleCurrent = 3, carefulNetting = 1,
      swiftFry = 1, hardyStock = 4, nurseryWing = 1, fondParents = 1, bloodlineInsight = 2, calmWaters = 1,
      lineageLore = 3, mutationWatch = 2, kindredSpawn = 1,
      kindredWaters = 3, tallTales = 2, practisedEye = 1, steadyLine = 2, longKinship = 2, fieldNotes = 3, lunkerLore = 2,
      legendsPull = 2, sheenSeeker = 2, trophyEye = 1, homeWaters = 2, patientAngler = 2, secondChances = 1,
      anglersInstinct = 1 }, 56)
    T.eq(Talents.spent(two), 52)
    T.eq(Talents.valid(two, 56), true, "with 52 points")
    refused(two, 50, "points")
    for id in pairs(two) do -- no point can go without closing a capstone's tier
      if id ~= "kindredSpawn" and id ~= "anglersInstinct" then refused(without(two, id), 56, "tier") end
    end
  end)

  T.it("is sound exactly when spending can make it", function()
    local rng = ns.Rolls.newStream(20261227)
    local function to(n) return math.floor(rng() * (n + 1)) end -- 0 to n
    local sound, unsound = 0, 0
    for _ = 1, 400 do
      local ranks, level, top = {}, 5 + to(45), 1 + to(5)
      for _, node in ipairs(Data.nodes) do
        -- Mostly full nodes, up to a tier: with even odds hardly any build would reach a third tier.
        if node.tier <= top and to(9) > 1 then ranks[node.id] = to(3) > 0 and node.ranks or to(node.ranks) end
      end
      local ok = Talents.valid(ranks, level)
      local _, refusal = build(ranks, level)
      T.eq(ok, refusal == nil, "spending says " .. tostring(refusal))
      if ok then sound = sound + 1 else unsound = unsound + 1 end
    end
    T.truthy(sound > 40 and unsound > 40, "the mix had both kinds: " .. sound .. ", " .. unsound)
  end)
end)

T.describe("The fee of a respec (K55)", function()
  T.it("is 2,000 Glimmer on the day of the last one, and falls to 200 over 30 days", function() -- gdd.md:234
    local fees = { [0] = 2000, [1] = 1940, [15] = 1100, [29] = 260, [30] = 200, [100] = 200 }
    for days, fee in pairs(fees) do T.eq(Talents.fee(20000, 20000 + days), fee, days .. " days later") end
  end)

  T.it("is 2,000 before the stored day, from a clock set back", function()
    T.eq(Talents.fee(20000, 19999), 2000)
    T.eq(Talents.fee(20000, 1), 2000)
  end)

  T.it("is 200 for an account that never had one", function() -- gdd.md:741: respecFeeAt = 0
    T.eq(Talents.fee(0, 20000), 200)
    T.eq(Talents.fee(nil, 20000), 200)
    T.eq(Talents.fee(0, 5), 200, "a small day number")
  end)

  T.it("is whole Glimmer whatever K55 is tuned to", function()
    local tuned = K.K55.respecGlimmer
    K.K55.respecGlimmer = 2500
    local fee = Talents.fee(20000, 20001) -- 2,500 less a thirtieth of 2,300
    K.K55.respecGlimmer = tuned
    T.eq(fee, 2423)
  end)
end)

T.describe("A respec", function()
  T.it("gives every point back, costs the day's fee and starts the fee again", function()
    local state = Talents.newState()
    T.deepEq(state, { talents = {}, respecFeeAt = 0 })
    local ranks = state.talents
    for _ = 1, 3 do Talents.spend(ranks, "heartyRations", 7) end
    T.eq(Talents.canSpend(ranks, "deepFloor", 7), false)
    T.eq(Talents.respec(state, 20000), 200, "the first")
    T.deepEq(state, { talents = {}, respecFeeAt = 20000 })
    T.eq(state.talents, ranks, "the same table, so that whoever holds it sees it empty")
    for _ = 1, 3 do T.eq(Talents.spend(ranks, "deepFloor", 7), true) end
    T.eq(Talents.respec(state, 20001), 1940, "the next day")
    T.deepEq(state, { talents = {}, respecFeeAt = 20001 })
  end)

  T.it("that is free costs nothing and leaves the fee where it was", function() -- kp:224, a Provision
    local state = { talents = { heartyRations = 2 }, respecFeeAt = 20000 }
    T.eq(Talents.respec(state, 20010, true), 0)
    T.deepEq(state, { talents = {}, respecFeeAt = 20000 })
  end)

  T.it("that is free clears a damaged build too", function()
    local state = { talents = { heartyRations = "3", noSuchTalent = 1, deepFloor = {} }, respecFeeAt = 20000 }
    T.eq(Talents.respec(state, 20010, true), 0)
    T.eq(Talents.valid(state.talents, 1), true)
  end)

  T.it("with no point spent costs nothing and leaves the fee where it was", function()
    local state = { talents = { heartyRations = 0 }, respecFeeAt = 20000 }
    T.eq(Talents.respec(state, 20010), 0)
    T.deepEq(state, { talents = {}, respecFeeAt = 20000 })
  end)

  -- gdd.md:741: rung 2 puts these fields into the saved `keeper` table, beside the bank's.
  T.it("in the saved keeper touches no other field of it", function()
    local keeper, want = ns.Keeper.new(), ns.Keeper.new()
    for _, module in ipairs({ ns.Bank, Talents }) do
      for field, value in pairs(module.newState()) do
        T.eq(keeper[field], nil, field)
        keeper[field], want[field] = value, module.newState()[field]
      end
    end
    Talents.spend(keeper.talents, "heartyRations", 5)
    T.eq(Talents.respec(keeper, 20000), 200)
    want.respecFeeAt = 20000
    T.deepEq(keeper, want)
    T.falsy(Talents.newState().talents == Talents.newState().talents, "every state has a table of its own")
  end)
end)
