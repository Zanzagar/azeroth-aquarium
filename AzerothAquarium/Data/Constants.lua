-- The GDD's K-table (docs/design/gdd.md section 5, lines 178-249) as data. Implements
-- docs/design/brief.md#decided-gdd-plan-2026-12-01: "Numbers and minor details stay tunable through later forks".
-- Pure data, no WoW API (luacheck enforces it). tools/pacing.lua simulates the economy from these values.
--
-- * Every entry K1-K70 has named fields, `provisional = true` (gdd.md:7 and :170: every number is provisional
--   and DEFAULT unless an owner decision governs it) and, on its first line, the GDD line that defines it.
-- * A superseded row keeps only a pointer (gdd.md:170): `supersededBy` names the codes that replace it, which
--   live in other docs' blocks.
-- * Owner decisions: `decided` lists every owner anchor that governs an entry, at least each one its GDD row
--   cites. ns.Decided (end of file) records the tuning decisions of rounds 2 and 3 and the entries they govern.
-- * Readings: where a row leaves a value open, it takes the reading the section 6.4 tables imply, and a comment
--   beside it says so.
-- * IDs: only the GDD's own (in ns.KP below, those of the document that owns the row), each with its citation beside it.
local _, ns = ...

local OWNER = "docs/design/owner-forks.md#"
local GROUND_RULES = OWNER .. "decided-ground-rules-2026-12-01" -- forks 1, 2, 4: seasonal fish carry no power
local FOOD_PANTRY = OWNER .. "decided-food-pantry-2026-12-01"
local LOOK_FALLBACK = OWNER .. "decided-look-fallback-2026-12-01"
local SESSION = OWNER .. "decided-session-length-2026-12-01"
local ORDERS = OWNER .. "decided-orders-cadence-2026-12-01"
local RESTED = OWNER .. "decided-rested-spend-2026-12-01"
local KEEP_RULE = OWNER .. "decided-keep-rule-2026-12-01"
local POWER = OWNER .. "decided-power-from-levels-2026-12-07" -- round 3, Q2 C
local DEPTHS = OWNER .. "decided-depths-after-v1-2026-12-07" -- round 3, Q3 B
local PLAYED_HOURS = OWNER .. "decided-played-hour-breeding-2026-12-07" -- round 3, Q5 A
local ROUND2 = OWNER .. "decided-round2-confirmed-2026-12-07" -- round 3, Q6
local UI_STYLE = OWNER .. "decided-ui-style-amendments-2026-12-07" -- round 3, Q7 A
local TOP_TITLE = OWNER .. "decided-top-title-2026-12-07"
local LEAN_UPS = "docs/design/brief.md#decided-lean-ups-2026-12-01"

ns.K = {
  -- Care (section 6.3) -----------------------------------------------------------------------------------------
  K1 = { -- docs/design/gdd.md:180 Meal ("Fed")
    mealMin = 120, hardyDeltaMin = 30, delicateDeltaMin = -30, provisional = true },
  K2 = { -- docs/design/gdd.md:181 Peckish: the 60 min after a meal ends
    peckishMin = 60, production = 0.5, provisional = true },
  K3 = { -- docs/design/gdd.md:182 Sulking: growth credit and spawning pause
    production = 0, pausesGrowth = true, pausesSpawning = true,
    -- "After a meal, x0.5 for 15 played min, then Content": read with section 6.3's table (gdd.md:320) as the
    -- first 15 min of the meal that ends a sulk.
    makingUpMin = 15, makingUpProduction = 0.5, provisional = true },
  K4 = { -- docs/design/gdd.md:183 New arrival
    fedMin = 20, provisional = true },
  K5 = { -- docs/design/gdd.md:184 Hour of care: a played hour fed or Peckish (by you or a companion), never sulking
    fedCounts = true, peckishCounts = true, sulkingCounts = false, companionFeedingCounts = true,
    idleCounts = false, -- idle time (AFK, the Watch view) is never played time (K301)
    -- Breeding's clocks (K18, K19, K59's ray seer) count played hours: the approved server days at K35's 2 h each.
    decided = { PLAYED_HOURS }, provisional = true },

  -- Production (section 6.4) -----------------------------------------------------------------------------------
  K6 = { -- docs/design/gdd.md:185 Base production, Glimmer per played hour (Content adult)
    tier = { 30, 45, 70, 100, 130 }, -- species tier I-V
    seasonal = 0, -- the owner's ground rules: seasonal fish produce nothing
    -- Raw Winter Squid and Raw Summer Bass: docs/research/forever-fishing.md:197 (IDs) and :361-362 (seasonal)
    seasonalItemIDs = { 13755, 13756 },
    tournamentFishSeasonal = false,
    decided = { GROUND_RULES }, provisional = true },
  K7 = { -- docs/design/gdd.md:186 Quality multiplier; a resident's aura
    quality = { Common = 1.0, Uncommon = 1.2, Rare = 1.45, Epic = 1.75, Legendary = 2.2 },
    auraFrom = "Epic", aura = 0.05, -- an Epic or better resident lifts its chamber-mates
    legendPageAura = 0.10, -- a Legend lifts the residents from its page in its chamber
    seasonalAura = 0, decided = { GROUND_RULES }, provisional = true },
  K8 = { -- docs/design/gdd.md:187 Yield trait; life stage
    yieldMin = 0.9, yieldMax = 1.3, stage = { fry = 0, juvenile = 0.5, adult = 1 }, provisional = true },
  K9 = { -- docs/design/gdd.md:188 Floor cap with no gatherer: then shedding pauses; nothing is lost
    floorHours = 4, provisional = true },
  K10 = { -- docs/design/gdd.md:189 Kinship (while fishing, K46)
    perCatch = 0.03, cap = 0.15, -- every resident, for each catch in the last `minutes`
    speciesPerCatch = 0.05, speciesCap = 0.25, -- residents of the caught species, on top
    minutes = 30, oneSpecies = 1.40, mixed = { 1.15, 1.25 }, provisional = true },
  K11 = { -- docs/design/gdd.md:190 Catch Glimmer
    perFish = 3, perNonFish = 1,
    -- "+1 / +2 / +3 from 400 / 1,600 / 4,800 account catches": from that catch on (K35: an edge takes the higher band)
    bandFrom = { 400, 1600, 4800 }, bandBonus = { 1, 2, 3 },
    firstBonus = 5, firstCount = 10, restockGlimmer = 1, restockXP = 1, provisional = true },
  K12 = { -- docs/design/gdd.md:191 Codex rewards
    speciesGlimmer = 50, speciesXP = 40, seasonalPays = false, -- seasonal fish grant no Glimmer or XP
    starGlimmer = { starter = 25, mid = 150, high = 300 }, starXP = { starter = 40, mid = 250, high = 500 }, -- page *
    twoStarMult = 2, twoStarDecor = 1, -- page **: double, plus the page's own decor piece
    twoStarDecorFromSet = false, -- never a set's piece: a zone's theme set comes from its postcard (K65)
    threeStarMult = 5, threeStarPlaque = 1, -- page ***, its Legend
    decided = { GROUND_RULES }, provisional = true },

  -- Rarity (section 6.2) ---------------------------------------------------------------------------------------
  K13 = { -- docs/design/gdd.md:192 Grades below effective skill 150
    grades = { "Runt", "Slight", "Sound", "Hefty", "Prize", "Colossal" },
    odds = { 0.15, 0.25, 0.30, 0.22, 0.06, 0.02 }, points = { 0, 1, 2, 3, 5, 7 },
    -- The section 6.4 tables keep these odds throughout (gdd.md:351: 3.4 XP a catch), as K35 models no skill.
    skillRemovesRunt = 150, skillRemovesSlight = 225, skillDoublesPrizeAndColossal = 300, provisional = true },
  K14 = { -- docs/design/gdd.md:193 Quality score and tiers
    sheen = { Opaline = 3, Gleam = 4, Ghost = 6 }, hardy = 1, mythicPair = 12, lunkerGrade = 10,
    tiers = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }, tierFrom = { 0, 4, 7, 10, 13 },
    wildOdds = { 0.785, 0.180, 0.029, 0.0065, 0.0003 }, -- computed in home waters from K13, K41, K49
    provisional = true },
  K15 = { -- docs/design/gdd.md:194 Tide's Favor: every bad-luck guarantee (K17, K22 and K40's too), shown on hover
    prizeWithin = 30, sheenWithin = 300, newAccountSheenBy = 12, lunkerWithin = 250, legendaryWithin = 5000,
    getAwayCounts = 0.5, hoverOnly = true, decided = { GROUND_RULES, LEAN_UPS }, provisional = true },

  -- Genetics (section 6.5) -------------------------------------------------------------------------------------
  K16 = { -- docs/design/gdd.md:195 Bloodline record
    traits = 12, copies = 2, bitsPerCopy = 4, bytes = 12, base64Chars = 16, provisional = true },
  K17 = { -- docs/design/gdd.md:196 Mutation
    perCopy = 0.01, mythicMark = 0.002, mythicGuaranteedBy = 500, decided = { GROUND_RULES }, provisional = true },
  K18 = { -- docs/design/gdd.md:197 Spawning; the parents then rest, in played hours
    cost = 0, clutchMin = 2, clutchMax = 6, hours = 2, parentRestHours = 4, parentRestHoursMythicPair = 14,
    decided = { PLAYED_HOURS }, provisional = true },
  K19 = { -- docs/design/gdd.md:198 Growth, in hours of care (K5)
    juvenileAfterHours = 2, adultAfterMoreHours = 4, tempoHours = 2, decided = { PLAYED_HOURS }, provisional = true },
  K20 = { -- docs/design/gdd.md:199 Inbreeding: Frail, never lethal
    frailYield = -0.15, provisional = true },
  K21 = { -- docs/design/gdd.md:200 Study (reveal one hidden trait): deterministic, never a roll
    glimmerPerTier = 40, mythicMark = 200, provisional = true },
  K22 = { -- docs/design/gdd.md:201 Breeding pity
    missedClutches = 2, minOddsPerRoe = 0.25, decided = { GROUND_RULES }, provisional = true },

  -- Expansion (section 6.8) ------------------------------------------------------------------------------------
  K23 = { -- docs/design/gdd.md:202 Nursery slots
    -- No Keeper gate is stated for the extra slots; the section 6.4 tables' model sold them from Keeper 8.
    withBandedCask = 1, costs = { 2100, 8400, 25200 }, provisional = true },
  K24 = { -- docs/design/gdd.md:203 Reserve slots (dormant storage)
    keeper = 5, -- first evening 2E, docs/design/owner-forks.md#decided-first-evening-2026-12-29
    free = 10, step = 10, costs = { 1400, 4200, 11200, 22400, 42000 }, max = 60,
    maxWithTalent = 70, -- the Reserve Keeper talent (keepers-path.md section 4.2)
    provisional = true },
  K25 = { -- docs/design/gdd.md:204 Companion slots, aquarium-wide
    slotsAtKeeper = { 3, 12, 24, 36 }, roster = 7, provisional = true },
  K26 = { -- docs/design/gdd.md:205 Chambers (capacity by level; cost by level in Glimmer; opens at)
    -- The four later chambers open by deeds at these Keeper levels (K108): a deed opens the water with 2 free slots,
    -- and the paid tiers raise it to these capacities at these costs (keepers-path.md:212).
    chambers = {
      { name = "Brookwater", startLevel = 1, -- the Rain Barrel is the start (cost "-")
        frames = { "Rain Barrel", "Banded Cask", "Glass Tank", "Reef Tank", "Grand Basin" },
        capacity = { 4, 6, 8, 10, 12 }, cost = { 0, 300, 900, 4200, 11200 }, keeper = { 1, 1, 4, 7, 12 } },
      { name = "Saltreach", capacity = { 6, 8, 10, 12 }, cost = { 8400, 16800, 28000, 42000 }, keeper = 10 },
      { name = "Twilight Grotto", capacity = { 4, 6, 8 }, cost = { 33600, 50400, 70000 }, keeper = 20 },
      -- Reading of the key: the section 6.4 tables open it at Keeper 25, so the key is taken as met by then.
      { name = "Wildwater Basin", capacity = { 4, 6, 8 }, cost = { 33600, 50400, 70000 }, keeper = 25,
        key = "a Wailing Caverns clear or 3 wild-water species" },
      -- Reading: the section 6.4 tables open it at Keeper 30 and never take the Keeper 20 road.
      { name = "Tidal Court", capacity = { 4, 6, 8 }, cost = { 42000, 56000, 78400 }, keeper = 30,
        orKeeper = 20, orKey = "any tournament fish or 5 trophies" },
    },
    oneTimeSinksAbout = 789000, -- every chamber, Nursery, Reserve and companion purchase (section 6.8)
    provisional = true },

  -- Progression (section 6.6) ----------------------------------------------------------------------------------
  K27 = { -- docs/design/gdd.md:206 Keeper XP to the next level: superseded by K101 (keepers-path.md:314)
    supersededBy = { "K101" }, provisional = true },
  K28 = { -- docs/design/gdd.md:207 Keeper XP sources (plus Codex, K12, orders, K29, and Lunkers and skill-ups, K102)
    firstFish = 20, firstFishXP = 10, -- first evening 1D, docs/design/owner-forks.md#decided-first-evening-2026-12-29
    catch = 3, perGradeAboveSound = 1, restock = 1, feeding = 1, feedingPerHourMax = 10,
    spawn = 20, hatch = 15, fryGrowsUp = 50,
    -- A visitor's first visit pays 25: a finite pot, 25 x the visitors met (K30), not a rate. These rows pay none;
    -- holidays pay no XP, as seasonal content carries no power.
    firstVisit = 25, firstVisitNone = { "holiday", "night", "likeness", "sighting" },
    decided = { GROUND_RULES }, provisional = true },
  K29 = { -- docs/design/gdd.md:208 Orders (weekly-first)
    weekly = { count = 3, glimmer = 250, xp = 200 },
    daily = { count = 1, glimmer = 40, xp = 40, bankDays = 3 },
    fromKeeper = 5, visitedZonesOnly = true,
    decided = { ORDERS }, provisional = true },
  K30 = { -- docs/design/gdd.md:209 Visitors: one table of rows, each a creature display with a source tag
    fromKeeper = 8, rollEveryMin = 20, -- for the chamber on view
    perChamber = 1, -- one at a time; a roll while none is present brings one, weighted by the rows unlocked
    stayMin = { 30, 60 }, giftChance = 1 / 3, giftGlimmer = { 20, 100 }, -- a gift is Glimmer or a decor piece
    sources = { "base", "relic", "holiday", "likeness", "sighting", "Feats", "night", "Shore", "Lurker" },
    -- tools/pacing.lua is to derive visitor Glimmer and XP from this row (consolidation D16). The row gives no
    -- share of gifts that are decor, and the base roster's size is the count of base rows in Data/Visitors.
    provisional = true },

  -- Rested (section 6.11) --------------------------------------------------------------------------------------
  K31 = { -- docs/design/gdd.md:210 Rested accrual
    loggedOutHoursPerRested = 8, restingHoursPerRested = 4, cap = 8, newInstall = 4, provisional = true },
  K32 = { -- docs/design/gdd.md:211 Rested effect: each such hour uses 1 rested hour
    production = 1.5, usedPerHour = 1, onlyWhileFishing = true,
    decided = { RESTED }, provisional = true },

  -- Client, comms and render -----------------------------------------------------------------------------------
  K33 = { -- docs/design/gdd.md:212 Comms
    prefix = "AzAq", prefixMax = 16, messageBytes = 255, budget = 4, refillPerSec = 0.8,
    reportedCeiling = { budget = 10, refillPerSec = 1 }, sendWhileRestricted = false, provisional = true },
  K34 = { -- docs/design/gdd.md:213 Render gate: one budget for every 3D actor
    maxFpsLoss = 0.05, maxAddonMsPerFrame = 1.0, focusMinActors = 3, decided = { LOOK_FALLBACK }, provisional = true },

  K35 = { -- docs/design/gdd.md:214 Pacing assumptions (the section 6.4 tables)
    hoursPerDay = 2, decided = { SESSION },
    -- Average resident: base by account catches, quality and yield by played hours ("below X / after").
    base = { 30, 45, 70, 100, 130 }, baseBelowCatches = { 200, 800, 2400, 6000 },
    quality = { 1.03, 1.10, 1.25, 1.45, 1.65 }, yield = { 1.0, 1.0, 1.08, 1.15, 1.22 },
    qualityBelowHours = { 5, 20, 60, 150 },
    uptime = { beforeSteward = 0.85, afterSteward = 0.98 },
    kinship = { 1.4, 1.25, 1.15 }, kinshipBelowHours = { 1, 5 },
    restedThroughout = true, restedBankedPerDay = 2.75,
    codexGlimmer = { 50, 30, 15 }, codexXP = { 80, 50, 25 }, codexBelowHours = { 20, 100 },
    ordersGlimmerPerHour = 74, ordersGlimmerPerWeek = 1030, ordersWeekHours = 14, ordersFromKeeper = 5,
    visitorGifts = "K30", -- "as tools/pacing.lua is to derive them from K30" (consolidation D16), not an hourly figure
    otherMultipliers = 1, edgeTakesHigherBand = true, purchases = "cheapest-first", provisional = true },

  -- Decor, cap and the Keep rule -------------------------------------------------------------------------------
  K36 = { -- docs/design/gdd.md:215 Comfort (decor budget)
    pointsByLevel = { 10, 16, 22, 28, 34 }, pieceCost = { small = 1, medium = 2, large = 4, centrepiece = 8 },
    usedShare = 0.8, moodFloor = 0.10, setBonus = 0.05,
    -- Display decor costs no Comfort and counts toward neither the 80 % nor a set; each piece is still a K34 actor.
    displayDecorComfort = 0, displayDecorCounts = false,
    displayDecorSources = { "Feats", "Night Watch", "holiday", "social chapter" },
    decided = { GROUND_RULES }, provisional = true },
  K37 = { -- docs/design/gdd.md:216 Click in flight
    mult = 1.5, provisional = true },
  K38 = { -- docs/design/gdd.md:217 Activity XP cap: superseded by K104, the Wayfarer bank (keepers-path.md:317)
    supersededBy = { "K104" }, provisional = true },
  K39 = { -- docs/design/gdd.md:218 Tidemark thresholds and rewards: superseded (keepers-path.md:322)
    supersededBy = { "K109", "K205", "K208", "K106" }, decided = { POWER }, provisional = true },
  K40 = { -- docs/design/gdd.md:219 Legend trail; a Legend (its aura is K7's)
    fromKeeper = 15, pageStars = 2, rollByBand = { 0.020, 0.016, 0.013, 0.011, 0.009, 0.008 },
    guaranteedByBand = { 60, 80, 100, 130, 160, 200 }, scale = 1.5, seasonalLegend = false,
    decided = { GROUND_RULES }, provisional = true },
  K41 = { -- docs/design/gdd.md:220 Lunker: wild only, never inherited
    chance = 0.005, weightMult = { 1.2, 1.6 }, provisional = true },
  K42 = { -- docs/design/gdd.md:221 Multiplier cap on the product of every production bonus
    cap = 4, provisional = true },
  K43 = { -- docs/design/gdd.md:222 Keep rule (default)
    keep = { "codexFirst", "rareOrBetter", "lunker", "rumourTarget", "freeDisplaySlot" },
    otherKeepers = "reserve", rest = "restock", decided = { KEEP_RULE }, provisional = true },
  K44 = { -- docs/design/gdd.md:223 Log caps
    pedigreeStubs = 2000, restockLog = 500, socialCachePlayers = 200, unknownIDLog = 300, catchLog = 1000,
    provisional = true },
  K45 = { -- docs/design/gdd.md:224 Wildborn echo (R8)
    chance = 0.03, traitShare = 0.5, days = 30, maxLines = 20, paragonTargets = 12, provisional = true },
  K46 = { -- docs/design/gdd.md:225 "While fishing": a Fishing cast (ns.FISHING_SPELLS) or a recent catch
    catchWithinMin = 5, provisional = true },
  K47 = { -- docs/design/gdd.md:226 Tick rates
    simHz = 1, positionHzMax = 30, provisional = true },
  K48 = { -- docs/design/gdd.md:227 Trip summary (keepers-path's K112 adds an XP line, feats.md's K211 a Feats line)
    everyCatches = 10, onStop = true, provisional = true },
  K49 = { -- docs/design/gdd.md:228 Wild trait defaults (copy frequencies; each fish draws two copies)
    hardyCopy = 0.3, hardyShare = 0.51, gleamCopy = 0.079, ghostCopy = 0.079,
    sheenShare = { Opaline = 0.0125, Gleam = 0.00625, Ghost = 0.00625 },
    starlitCopy = 0.006, starlitCarriers = 0.012, starlitPairs = 0.000036, provisional = true },
  K50 = { -- docs/design/gdd.md:229 Mood look (SetDesaturation)
    Content = 0, Peckish = 0.4, Sulking = 0.85, provisional = true },
  K51 = { -- docs/design/gdd.md:230 Mote value
    min = 1, max = 5, provisional = true },
  K52 = { -- docs/design/gdd.md:231 Premium food
    costPerChamberDay = { 60, 300 }, production = 0.15, fedMin = 60, roe = 1,
    growthHours = 2, -- once per fry
    kinshipPoints = 0.10, pickyBonus = 0.25, pickyTiers = { 4, 5 },
    freeServingsPerDish = 1, freeServingsPerWeek = 21, -- a server week
    decided = { PLAYED_HOURS, FOOD_PANTRY }, provisional = true },
  K53 = { -- docs/design/gdd.md:232 Pantry tiers: the lower of the Cooking bracket and the Keeper rank (K57)
    cookingBrackets = { 1, 75, 150, 225, 300 }, decided = { FOOD_PANTRY }, provisional = true },
  K54 = { -- docs/design/gdd.md:233 Decor price per piece
    min = 50, max = 5000, provisional = true },
  K55 = { -- docs/design/gdd.md:234 Talent points and respec (every level's point: K106)
    fromKeeper = 5, perLevel = 1, byLevelCap = 46, -- from levels only
    trees = 3, pointsPerTree = 30, pointsPerTier = 5,
    respecGlimmer = 2000, respecFloor = 200, respecDays = 30, decided = { POWER }, provisional = true },
  K56 = { -- docs/design/gdd.md:235 Talent effects: the table in keepers-path.md section 4.2
    trees = { "Husbandry", "Angling", "Aquascaping" }, decided = { UI_STYLE }, provisional = true },
  K57 = { -- docs/design/gdd.md:236 Keeper ranks and unlocks
    rankLevels = { 1, 10, 20, 30, 40 }, ranks = { "Apprentice", "Journeyman", "Expert", "Artisan", "Master Keeper" },
    levelCap = 50, capTitle = "Grand Keeper", namingAt = 2, provisional = true },
  K58 = { -- docs/design/gdd.md:237 Tidemark deeds: superseded by feats.md section 3
    supersededBy = { "K202" }, provisional = true },
  K59 = { -- docs/design/gdd.md:238 Companions (price; gate; effect)
    companions = {
      { name = "Turtle steward", glimmer = 300, keeper = 3, effect = "feeds basic food to hungry fish" },
      { name = "Murloc gleaner", glimmer = 1500, keeper = 6, effect = "collects settled motes" },
      { name = "Croaker", keeper = 14, free = true, extraMoteEveryMin = 5, seasonalMote = false,
        effect = "each Content fish except a seasonal one sheds one extra mote" },
      { name = "Kelp tender", glimmer = 11200, keeper = 18, spawnTime = -0.25, roe = 1 },
      { name = "Ray seer", codexPagesAtOneStar = 10, revealEveryHours = 2 }, -- one hidden trait per 2 played h slotted
      { name = "Makrura valet", glimmer = 21000, keeper = 15, orRelicSets = 3, comfort = 5, setBonus = 0.05 },
      { name = "Tide spirit", glimmer = 42000, keeper = 36, visitorRolls = 2 },
    },
    decided = { GROUND_RULES, POWER, PLAYED_HOURS }, provisional = true },
  K60 = { -- docs/design/gdd.md:239 Release
    confirm = true, undoHours = 24, stubBytes = 30, decided = { KEEP_RULE }, provisional = true },
  K61 = { -- docs/design/gdd.md:240 Collections
    codexOptionalAfter = 150, coinDisplays = { 10, 20, 30 }, coins = 44,
    trophyPerPlaque = 0.01, trophyMax = 0.10, fishedTrophiesOnly = true, seasonalPlaque = 0,
    visitorSets = { 5, 10, "all" }, -- all: K30's base rows
    decided = { GROUND_RULES }, provisional = true },
  K62 = { -- docs/design/gdd.md:241 Habitat and schooling
    native = 1.0, wrongSalinity = 0.9, timeOfDay = 1.25, nightInGrotto = 1.25, shoaling = 0.05, provisional = true },
  K63 = { -- docs/design/gdd.md:242 The Lurker: an opt-in row of K30; nothing wards it off
    circleSec = 60, clicks = 5, purse = { 20, 100 }, optIn = true,
    -- Its weight is to come from tools/pacing.lua, which will count its purse in visitor income (consolidation D18).
    provisional = true },
  K64 = { -- docs/design/gdd.md:243 Rumours: one holds until caught, with no expiry
    maxHeld = 3, -- an inn visit brings a new one while fewer than 3 hold
    namesLegends = true, -- or, for a ** page whose Legend trail is open, that Legend
    newSpeciesMult = 2, -- catching a species rumour doubles its new-species reward (K12)
    provisional = true },
  K65 = { -- docs/design/gdd.md:244 World tie-in rewards
    postcardDecor = { 1, 3 }, relicDecor = 2, relicVisitors = 1,
    reputation = { Honored = "home city decor set", Exalted = "chamber trim" }, campGradeFloor = 1,
    decided = { ROUND2, DEPTHS }, provisional = true },
  K66 = { -- docs/design/gdd.md:245 Derbies
    minutes = { 30, 60 }, maxCatches = 3, perSeconds = 3, provisional = true },
  K67 = { -- docs/design/gdd.md:246 Wire rates and batch limits; byte counts are estimates, not limits
    hello = { jitterSec = { 10, 60 }, everySec = 600, bytes = 40,
      growthBytes = 6 }, -- Feat total, worn title and crest (R2), Depths count (R9)
    board = { top = 5, everySec = 300, bytes = 200 },
    visit = { decor = 8, residents = 12, everySec = 120, requestBytes = 12, replyParts = 2, replyBytes = 230,
      residentBytes = 18,
      replyGrowthBytes = { 1, 48, 8 } }, -- the Reef stage, the Feats comparison (R7), a likeness and Reliquary (R9)
    gift = { everySec = 120, bytes = 70, ackBytes = 20 }, -- per partner
    derby = { batch = 5, everySec = 10, openBytes = 40, entryBytes = 160, catchBytes = 30, endBytes = 40 },
    feed = { everySec = 120, bytes = 40 }, provisional = true },
  K68 = { -- docs/design/gdd.md:247 Actor channels
    gradeScale = { Runt = 0.85, Colossal = 1.35 }, lunkerScale = 1.5,
    alpha = { Ghost = 0.55, Opaline = 0.8 }, animSpeed = { Flighty = 1.3, Placid = 0.8 }, provisional = true },
  K69 = { -- docs/design/gdd.md:248 Real-time targets (section 6.4 is held to them)
    firstUpgradeMaxMin = { [30] = 30, [40] = 25 }, companionMaxMin = 60,
    -- "Journeyman inside a first long weekend": read as 3 server days, so 6 played h at K35's 2 h a day
    -- (the section 6.4 tables' 4.2 h meets it).
    journeymanMaxDays = 3,
    firstEpicMaxHours = 7, -- "an expected first Epic inside the first week at 1 h a day"
    -- "roughly 1.5-3 months at 2 h a day, about 90-180 played h"; tools/pacing.lua flags a finish under 90 h
    allSinksMonths = { 1.5, 3 }, allSinksHours = { 90, 180 },
    decided = { SESSION }, provisional = true },
  K70 = { -- docs/design/gdd.md:249 Seeded catches (migration 4 -> 5): history only
    paysGlimmer = false, paysXP = false, earnsCodexOneOffs = false, countsTowardFirstTen = false,
    countsTowardNewAccountSheen = false, fillsCodexCounts = true, residents = 4, provisional = true },
}

-- The Keeper's Path (K101 up: docs/design/keepers-path.md section 6) and Feats (K201 up: docs/design/feats.md section 11):
-- the codes built so far, in the form of ns.K. Implements docs/design/brief.md#decided-level-progression-2026-12-01.
ns.KP = {
  K101 = { -- docs/design/keepers-path.md:314 Keeper XP to the next level (supersedes K27)
    base = 50, coeff = 15, power = 1.5, cap = 50, provisional = true },
  K102 = { -- docs/design/keepers-path.md:315 Direct XP added to K28
    lunkerXP = 100,
    skillPointXP = 5, -- a Fishing skill point above the account's best
    provisional = true },
  K104 = { -- docs/design/keepers-path.md:317 Wayfarer bank (supersedes K38)
    -- Each catch draws as much from it as the catch itself pays (catch, grade and restock XP).
    capMin = 300, capLevels = 1.5, -- its cap: the larger of capMin and capLevels x the XP to the next level (need below)
    -- Only K105's sources with a perWeek stop at the cap, and then spend no allowance. Every other source goes past it.
    provisional = true },
  K105 = { -- docs/design/keepers-path.md:318 Adjacent amounts and allowances: XP into the bank (K104)
    zone = { xp = 40 }, -- keepers-path.md:135: a first visit, once per uiMapID and account
    quest = { xp = 12, perWeek = 25 }, -- :136: a character's first turn-in
    dungeonBoss = { xp = 30, finalXP = 60, perWeek = 10 }, -- :137: each encounter once a week; finalXP for a dungeon's last
    raidBoss = { xp = 60, perWeek = 6, rung = 9 }, -- :138: arrives with R9
    standing = { Friendly = 40, Honored = 60, Revered = 90, Exalted = 150 }, -- :139: the first time per faction and account
    provisional = true },
  K106 = { -- docs/design/keepers-path.md:319 Every level: a Glimmer purse of 10 x the new level, and a talent point
    glimmerPerLevel = 10, talentPointFrom = 5, decided = { POWER }, provisional = true },
  K107 = { -- docs/design/keepers-path.md:320 Milestone choices: pick 1 of 3
    every = 5, -- at levels 5, 10 ... 50
    kinds = { "keepsake", "purse", "provision" }, pursePerLevel = 100,
    foodChamberDays = 3, -- one of the four Provisions, a premium food (K52): keepers-path.md:224
    provisional = true },
  K108 = { -- docs/design/keepers-path.md:321 Chamber deeds (amends K26's "opens at")
    -- slots are the free ones; K26 has the paid tiers and what each key is. Until its rung ships, a deed waits.
    deeds = {
      { name = "Saltreach", keeper = 10, slots = 2, rung = 6 },
      { name = "Twilight Grotto", keeper = 20, slots = 2, rung = 6 },
      { name = "Wildwater Basin", keeper = 25, slots = 2, needsKey = true, rung = 6 },
      { name = "Tidal Court", keeper = 30, slots = 2, orKeeper = 20, rung = 6 }, -- orKeeper: with its key
      { name = "The Shore", keeper = 35, rung = 11 }, -- no slots in the row: depths-and-shores.md:495 has its pools
    }, provisional = true },
  K109 = { -- docs/design/keepers-path.md:322 Former Tidemark rewards (supersedes K39): the croaker joins, free
    croakerKeeper = 14, decided = { POWER }, provisional = true },
  K110 = { -- docs/design/keepers-path.md:323 Goal tracker: the next level, the next unlock and suggestions for this water
    maxLines = 5, suggestions = 3, doneHoldSec = 5, provisional = true },
  K111 = { -- docs/design/keepers-path.md:324 Level-up banner, in seconds
    fadeIn = 0.5, hold = 4, fadeOut = 1.0,
    soundKit = 888, -- LevelUp.ogg: docs/research/blizzlike-ui.md:231. Forever has no SOUNDKIT name for it
    provisional = true },
  K112 = { -- docs/design/keepers-path.md:325 Trip summary XP line (extends K48)
    everyCatches = 10, provisional = true },

  K203 = { -- docs/design/feats.md:549 Feat XP
    xpPerPoint = 3,
    -- Every Feat of these categories pays at once, and so do the Depths' fishing Feats; Azeroth's and the Depths' kills and
    -- sightings go into the bank (K104). Credit from before install goes there in every category.
    -- Seeded catches can earn Feats but give no XP.
    paidAtOnce = { "Angling", "Codex", "Rarities", "Bloodlines", "Aquarium", "Collections" },
    provisional = true },
  K205 = { -- docs/design/feats.md:551 Point milestones, in Feat points
    points = { 30, 60, 100, 140, 170, 250, 300, 360, 420, 480, 610, 670, 730, 790, 850, 900, 1000, 1050, 1100 },
    topTitle = "%s the Reefwarden", -- the last one's
    decided = { TOP_TITLE }, provisional = true },
}

-- K101's cost in XP of going from `level` to the next one, rounded. It knows no cap: the caller stops at its own.
function ns.KP.need(level)
  local c = ns.KP.K101
  return math.floor(c.base + c.coeff * level ^ c.power + 0.5)
end

-- The owner's tuning decisions (docs/design/owner-forks.md, rounds 2 and 3), each with the values it fixes and the
-- K entries it governs. tests/test_constants.lua checks that the K-table still agrees with every one.
ns.Decided = {
  sessionLength = { anchor = SESSION,
    hoursPerDay = 2,
    allSinksMonths = { 1.5, 3 }, -- "so all one-time sinks take roughly 1.5-3 months"
    governs = { "K35", "K69" } },
  ordersCadence = { anchor = ORDERS,
    weeklyFirst = true, dailies = 1, dailyBankDays = 3, governs = { "K29" } },
  restedSpend = { anchor = RESTED,
    onlyWhileFishing = true, governs = { "K32" } },
  seasonalFish = { anchor = GROUND_RULES,
    production = 0, power = false, itemIDs = { 13755, 13756 }, -- docs/research/forever-fishing.md:197
    governs = { "K6", "K7", "K12", "K40", "K59", "K61" } },
  playedHourBreeding = { anchor = PLAYED_HOURS,
    hoursPerServerDay = 2, -- "at the GDD's planning rate of 2 played hours per server day"
    governs = { "K5", "K18", "K19", "K52", "K59" } },
  powerFromLevels = { anchor = POWER,
    croakerAtKeeper = 14, talentPointsAtCap = 46, -- "Talent points come only from levels (46 at the cap)"
    governs = { "K39", "K55", "K59" } },
}
