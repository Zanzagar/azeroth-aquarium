-- The GDD's K-table (docs/design/gdd.md section 5, lines 138-209) as data. Implements
-- docs/design/brief.md#decided-gdd-plan-2026-12-01: "Numbers and minor details stay tunable through later forks".
-- Pure data, no WoW API (luacheck enforces it). tools/pacing.lua simulates the economy from these values.
--
-- * Every entry K1-K70 has named fields, `provisional = true` (gdd.md:7 and :130: every number is provisional
--   and DEFAULT unless an owner decision governs it) and, on its first line, the GDD line that defines it.
-- * Owner decisions, round 2: ns.Decided (end of file) records the four tuning decisions, and every K entry they
--   govern names its anchor in `decided`.
-- * Readings: where the GDD is ambiguous (its Known issues appendix, gdd.md:940-969), a value takes the reading
--   the section 6.4 tables imply, and a comment beside it says so.
-- * Location: gdd.md:130 and :934-937 name this file Data/Costs.lua; the build plan's TOC lists
--   Data/Constants.lua, so the K-table lives here.
-- * IDs: only the GDD's own, each with its research citation beside it.
local _, ns = ...

local OWNER = "docs/design/owner-forks.md#"
local GROUND_RULES = OWNER .. "decided-ground-rules-2026-12-01" -- forks 1, 2, 4: seasonal fish carry no power

ns.K = {
  -- Care (section 6.3) -----------------------------------------------------------------------------------------
  K1 = { -- docs/design/gdd.md:140 Meal ("Fed")
    mealMin = 120, hardyDeltaMin = 30, delicateDeltaMin = -30, provisional = true },
  K2 = { -- docs/design/gdd.md:141 Peckish: the 60 min after a meal ends
    peckishMin = 60, production = 0.5, provisional = true },
  K3 = { -- docs/design/gdd.md:142 Sulking
    production = 0, pausesGrowth = true, pausesSpawning = true,
    -- "After a meal, x0.5 for 15 played min, then Content": read with section 6.3's table (gdd.md:280) as the
    -- first 15 min of the meal that ends a sulk.
    makingUpMin = 15, makingUpProduction = 0.5, provisional = true },
  K4 = { -- docs/design/gdd.md:143 New arrival
    fedMin = 20, provisional = true },
  K5 = { -- docs/design/gdd.md:144 Day of care: a server day in which the fish was fed at least once
    mealsPerDay = 1, companionFeedingCounts = true, provisional = true },

  -- Production (section 6.4) -----------------------------------------------------------------------------------
  K6 = { -- docs/design/gdd.md:145 Base production, Glimmer per played hour (Content adult)
    tier = { 30, 45, 70, 100, 130 }, -- species tier I-V
    seasonal = 0, -- the owner's ground rules: seasonal fish produce nothing
    -- Raw Winter Squid and Raw Summer Bass: docs/research/forever-fishing.md:197 (IDs) and :361-362 (seasonal)
    seasonalItemIDs = { 13755, 13756 },
    tournamentFishSeasonal = false,
    decided = GROUND_RULES, provisional = true },
  K7 = { -- docs/design/gdd.md:146 Quality multiplier
    quality = { Common = 1.0, Uncommon = 1.2, Rare = 1.45, Epic = 1.75, Legendary = 2.2 },
    auraFrom = "Epic", aura = 0.05, -- Epic and better lift their chamber-mates
    seasonalAura = 0, decided = GROUND_RULES, provisional = true },
  K8 = { -- docs/design/gdd.md:147 Yield trait; life stage
    yieldMin = 0.9, yieldMax = 1.3, stage = { fry = 0, juvenile = 0.5, adult = 1 }, provisional = true },
  K9 = { -- docs/design/gdd.md:148 Floor cap with no gatherer: then shedding pauses; nothing is lost
    floorHours = 4, provisional = true },
  K10 = { -- docs/design/gdd.md:149 Kinship (while fishing, K46)
    perCatch = 0.03, cap = 0.15, -- every resident, for each catch in the last `minutes`
    speciesPerCatch = 0.05, speciesCap = 0.25, -- residents of the caught species, on top
    minutes = 30, oneSpecies = 1.40, mixed = { 1.15, 1.25 }, provisional = true },
  K11 = { -- docs/design/gdd.md:150 Catch Glimmer
    perFish = 3, perNonFish = 1,
    -- "+1 / +2 / +3 from 400 / 1,600 / 4,800 account catches": from that catch on (K35: an edge takes the higher band)
    bandFrom = { 400, 1600, 4800 }, bandBonus = { 1, 2, 3 },
    firstBonus = 5, firstCount = 10, restockGlimmer = 1, restockXP = 1, provisional = true },
  K12 = { -- docs/design/gdd.md:151 Codex rewards
    speciesGlimmer = 50, speciesXP = 40, seasonalPays = false, -- seasonal fish grant no Glimmer or XP
    starGlimmer = { starter = 25, mid = 150, high = 300 }, starXP = { starter = 40, mid = 250, high = 500 }, -- page *
    twoStarMult = 2, twoStarDecor = 1, -- page **: double, plus a decor piece
    threeStarMult = 5, threeStarPlaque = 1, -- page ***, its Legend
    decided = GROUND_RULES, provisional = true },

  -- Rarity (section 6.2) ---------------------------------------------------------------------------------------
  K13 = { -- docs/design/gdd.md:152 Grades below effective skill 150
    grades = { "Runt", "Slight", "Sound", "Hefty", "Prize", "Colossal" },
    odds = { 0.15, 0.25, 0.30, 0.22, 0.06, 0.02 }, points = { 0, 1, 2, 3, 5, 7 },
    -- The section 6.4 tables keep these odds throughout (gdd.md:312: 3.4 XP a catch), as K35 models no skill.
    skillRemovesRunt = 150, skillRemovesSlight = 225, skillDoublesPrizeAndColossal = 300, provisional = true },
  K14 = { -- docs/design/gdd.md:153 Quality score and tiers
    sheen = { Opaline = 3, Gleam = 4, Ghost = 6 }, hardy = 1, mythicPair = 12, lunkerGrade = 10,
    tiers = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }, tierFrom = { 0, 4, 7, 10, 13 },
    wildOdds = { 0.785, 0.180, 0.029, 0.0065, 0.0003 }, -- computed in home waters from K13, K41, K49
    provisional = true },
  K15 = { -- docs/design/gdd.md:154 Tide's Favor (visible pity)
    prizeWithin = 30, sheenWithin = 300, newAccountSheenBy = 12, lunkerWithin = 250, legendaryWithin = 5000,
    getAwayCounts = 0.5, provisional = true },

  -- Genetics (section 6.5) -------------------------------------------------------------------------------------
  K16 = { -- docs/design/gdd.md:155 Bloodline record
    traits = 12, copies = 2, bitsPerCopy = 4, bytes = 12, base64Chars = 16, provisional = true },
  K17 = { -- docs/design/gdd.md:156 Mutation
    perCopy = 0.01, mythicMark = 0.002, mythicGuaranteedBy = 500, provisional = true },
  K18 = { -- docs/design/gdd.md:157 Spawning
    cost = 0, clutchMin = 2, clutchMax = 6, hours = 2, parentRestDays = 2, parentRestDaysMythicPair = 7,
    provisional = true },
  K19 = { -- docs/design/gdd.md:158 Growth, in days of care (K5)
    juvenileAfterDays = 1, adultAfterMoreDays = 2, tempoDays = 1, provisional = true },
  K20 = { -- docs/design/gdd.md:159 Inbreeding: Frail, never lethal
    frailYield = -0.15, provisional = true },
  K21 = { -- docs/design/gdd.md:160 Study (reveal one hidden trait): deterministic, never a roll
    glimmerPerTier = 40, mythicMark = 200, provisional = true },
  K22 = { -- docs/design/gdd.md:161 Breeding pity
    missedClutches = 2, minOddsPerRoe = 0.25, provisional = true },

  -- Expansion (section 6.8) ------------------------------------------------------------------------------------
  K23 = { -- docs/design/gdd.md:162 Nursery slots
    -- No Keeper gate is stated for the extra slots; the section 6.4 tables' model sold them from Keeper 8.
    withBandedCask = 1, costs = { 2100, 8400, 25200 }, provisional = true },
  K24 = { -- docs/design/gdd.md:163 Reserve slots (dormant storage)
    -- No Keeper gate is stated; the section 6.4 tables' model sold them from Keeper 5.
    free = 10, step = 10, costs = { 1400, 4200, 11200, 22400, 42000 }, max = 60, provisional = true },
  K25 = { -- docs/design/gdd.md:164 Companion slots, aquarium-wide
    slotsAtKeeper = { 3, 12, 24, 36 }, roster = 7, provisional = true },
  K26 = { -- docs/design/gdd.md:165 Chambers (capacity by level; cost by level in Glimmer; opens at)
    chambers = {
      { name = "Brookwater", startLevel = 1, -- the Rain Barrel is the start (cost "-")
        frames = { "Rain Barrel", "Banded Cask", "Glass Tank", "Reef Tank", "Grand Basin" },
        capacity = { 4, 6, 8, 10, 12 }, cost = { 0, 300, 900, 4200, 11200 }, keeper = { 1, 1, 4, 7, 12 } },
      { name = "Saltreach", capacity = { 6, 8, 10, 12 }, cost = { 8400, 16800, 28000, 42000 }, keeper = 10 },
      { name = "Twilight Grotto", capacity = { 4, 6, 8 }, cost = { 33600, 50400, 70000 }, keeper = 20 },
      -- Reading of the key: the section 6.4 tables open it at Keeper 25, so the key is taken as met by then.
      { name = "Wildwater Basin", capacity = { 4, 6, 8 }, cost = { 33600, 50400, 70000 }, keeper = 25,
        key = "a Wailing Caverns clear or 3 wild-water species" },
      -- Reading: the section 6.4 tables open it at Keeper 30 and never take the Keeper 20 path.
      { name = "Tidal Court", capacity = { 4, 6, 8 }, cost = { 42000, 56000, 78400 }, keeper = 30,
        orKeeper = 20, orKey = "any tournament fish or 5 trophies" },
    },
    oneTimeSinksAbout = 789000, -- every chamber, Nursery, Reserve and companion purchase (section 6.8)
    provisional = true },

  -- Progression (section 6.6) ----------------------------------------------------------------------------------
  K27 = { -- docs/design/gdd.md:166 Keeper XP to the next level: base + coeff * L^power
    base = 25, coeff = 12, power = 1.5,
    cumulative = { [10] = 1558, [20] = 8531, [30] = 23409, [40] = 48039, [50] = 83967 }, provisional = true },
  K28 = { -- docs/design/gdd.md:167 Keeper XP sources (plus Codex, K12, and orders, K29)
    catch = 3, perGradeAboveSound = 1, restock = 1, feeding = 1, feedingPerHourMax = 10,
    spawn = 20, hatch = 15, fryGrowsUp = 50,
    -- A first visit pays 25, but nothing gives a count or a rate of first visits (Known issue 19, gdd.md:962).
    firstVisit = 25, provisional = true },
  K29 = { -- docs/design/gdd.md:168 Orders (weekly-first)
    weekly = { count = 3, glimmer = 250, xp = 200 },
    daily = { count = 1, glimmer = 40, xp = 40, bankDays = 3 },
    fromKeeper = 5, visitedZonesOnly = true,
    decided = OWNER .. "decided-orders-cadence-2026-12-01", provisional = true },
  K30 = { -- docs/design/gdd.md:169 Visitors
    -- No chance per roll is given, so no Glimmer rate follows from this row (Known issue 19, gdd.md:962): the
    -- section 6.4 tables use K35's 30 Glimmer per played h instead.
    fromKeeper = 8, rollEveryMin = 20, stayMin = { 30, 60 }, giftChance = 1 / 3, giftGlimmer = { 20, 100 },
    provisional = true },

  -- Rested (section 6.11) --------------------------------------------------------------------------------------
  K31 = { -- docs/design/gdd.md:170 Rested accrual
    loggedOutHoursPerRested = 8, restingHoursPerRested = 4, cap = 8, newInstall = 4, provisional = true },
  K32 = { -- docs/design/gdd.md:171 Rested effect: each such hour uses 1 rested hour
    production = 1.5, usedPerHour = 1, onlyWhileFishing = true,
    decided = OWNER .. "decided-rested-spend-2026-12-01", provisional = true },

  -- Client, comms and render -----------------------------------------------------------------------------------
  K33 = { -- docs/design/gdd.md:172 Comms
    prefix = "AzAq", prefixMax = 16, messageBytes = 255, budget = 4, refillPerSec = 0.8,
    reportedCeiling = { budget = 10, refillPerSec = 1 }, sendWhileRestricted = false, provisional = true },
  K34 = { -- docs/design/gdd.md:173 Render gate: one budget for every 3D actor
    maxFpsLoss = 0.05, maxAddonMsPerFrame = 1.0, focusMinActors = 3, provisional = true },

  K35 = { -- docs/design/gdd.md:174 Pacing assumptions (the section 6.4 tables)
    hoursPerDay = 2, decided = OWNER .. "decided-session-length-2026-12-01",
    -- Average resident: base by account catches, quality and yield by played hours ("below X / after").
    base = { 30, 45, 70, 100, 130 }, baseBelowCatches = { 200, 800, 2400, 6000 },
    quality = { 1.03, 1.10, 1.25, 1.45, 1.65 }, yield = { 1.0, 1.0, 1.08, 1.15, 1.22 },
    qualityBelowHours = { 5, 20, 60, 150 },
    uptime = { beforeSteward = 0.85, afterSteward = 0.98 },
    kinship = { 1.4, 1.25, 1.15 }, kinshipBelowHours = { 1, 5 },
    restedThroughout = true, restedBankedPerDay = 2.75,
    codexGlimmer = { 50, 30, 15 }, codexXP = { 80, 50, 25 }, codexBelowHours = { 20, 100 },
    ordersGlimmerPerHour = 74, ordersGlimmerPerWeek = 1030, ordersWeekHours = 14, ordersFromKeeper = 5,
    visitorGlimmerPerHour = 30, visitorsFromKeeper = 8, -- the reading Known issue 19 leaves (K30)
    otherMultipliers = 1, edgeTakesHigherBand = true, purchases = "cheapest-first", provisional = true },

  -- Decor, cap and the Keep rule -------------------------------------------------------------------------------
  K36 = { -- docs/design/gdd.md:175 Comfort (decor budget)
    pointsByLevel = { 10, 16, 22, 28, 34 }, pieceCost = { small = 1, medium = 2, large = 4, centrepiece = 8 },
    usedShare = 0.8, moodFloor = 0.10, setBonus = 0.05, holidayDecorCounts = false, provisional = true },
  K37 = { -- docs/design/gdd.md:176 Click in flight
    mult = 1.5, provisional = true },
  K38 = { -- docs/design/gdd.md:177 Activity XP cap: non-fishing Keeper XP, share of the server day's total
    share = 0.25, provisional = true },
  K39 = { -- docs/design/gdd.md:178 Tidemark thresholds and rewards
    thresholds = { 10, 25, 40, 60, 80, 100 }, croakerAt = 25, talentPointsAt = 60, talentPoints = 2,
    powerCountsOnly = 99, provisional = true },
  K40 = { -- docs/design/gdd.md:179 Legend trail; a Legend
    fromKeeper = 15, pageStars = 2, rollByBand = { 0.020, 0.016, 0.013, 0.011, 0.009, 0.008 },
    guaranteedByBand = { 60, 80, 100, 130, 160, 200 }, scale = 1.5, pageAura = 0.10, seasonalLegend = false,
    decided = GROUND_RULES, provisional = true },
  K41 = { -- docs/design/gdd.md:180 Lunker: wild only, never inherited
    chance = 0.005, weightMult = { 1.2, 1.6 }, provisional = true },
  K42 = { -- docs/design/gdd.md:181 Multiplier cap on the product of every production bonus
    cap = 4, provisional = true },
  K43 = { -- docs/design/gdd.md:182 Keep rule (default)
    keep = { "codexFirst", "rareOrBetter", "lunker", "rumourTarget", "freeDisplaySlot" },
    otherKeepers = "reserve", rest = "restock", provisional = true },
  K44 = { -- docs/design/gdd.md:183 Ledger caps
    pedigreeStubs = 2000, restockLedger = 500, socialCachePlayers = 200, unknownIDLog = 300, catchLog = 1000,
    provisional = true },
  K45 = { -- docs/design/gdd.md:184 Wildborn echo (R8)
    chance = 0.03, traitShare = 0.5, days = 30, maxLines = 20, provisional = true },
  K46 = { -- docs/design/gdd.md:185 "While fishing": a Fishing cast (ns.FISHING_SPELLS) or a recent catch
    catchWithinMin = 5, provisional = true },
  K47 = { -- docs/design/gdd.md:186 Tick rates
    simHz = 1, positionHzMax = 30, provisional = true },
  K48 = { -- docs/design/gdd.md:187 Trip summary
    everyCatches = 10, onStop = true, provisional = true },
  K49 = { -- docs/design/gdd.md:188 Wild trait defaults (copy frequencies; each fish draws two copies)
    hardyCopy = 0.3, hardyShare = 0.51, gleamCopy = 0.079, ghostCopy = 0.079,
    sheenShare = { Opaline = 0.0125, Gleam = 0.00625, Ghost = 0.00625 },
    starlitCopy = 0.006, starlitCarriers = 0.012, starlitPairs = 0.000036, provisional = true },
  K50 = { -- docs/design/gdd.md:189 Mood look (SetDesaturation)
    Content = 0, Peckish = 0.4, Sulking = 0.85, provisional = true },
  K51 = { -- docs/design/gdd.md:190 Mote value
    min = 1, max = 5, provisional = true },
  K52 = { -- docs/design/gdd.md:191 Premium food
    costPerChamberDay = { 60, 300 }, production = 0.15, fedMin = 60, roe = 1, growthDays = 1, kinshipPoints = 0.10,
    pickyBonus = 0.25, pickyTiers = { 4, 5 }, freeServingsPerDish = 1, freeServingsPerDay = 3, provisional = true },
  K53 = { -- docs/design/gdd.md:192 Pantry tiers: the lower of the Cooking bracket and the Keeper rank (K57)
    cookingBrackets = { 1, 75, 150, 225, 300 }, provisional = true },
  K54 = { -- docs/design/gdd.md:193 Decor price per piece
    min = 50, max = 5000, provisional = true },
  K55 = { -- docs/design/gdd.md:194 Talent points and respec
    fromKeeper = 5, perLevel = 1, byLevelCap = 46, tidemarkPoints = 2, trees = 3, pointsPerTree = 30, pointsPerTier = 5,
    respecGlimmer = 2000, respecFloor = 200, respecDays = 30, provisional = true },
  K56 = { -- docs/design/gdd.md:195 Talent effects (one per tier; the last is the capstone)
    husbandry = { meals = 0.10, sulkDelayMin = 10, roe = 1, growthDays = -1, pityClutches = 1 },
    trade = { floorCap = 0.25, clickInFlight = 1.6, chamberUpgrades = -0.05, stallSlots = 1,
      perCompleteSet = 0.03, completeSetsMax = 0.15 },
    lore = { rumourDays = 1, visitorRolls = 0.20, prizePity = 25, legendRoll = 1.1,
      lunkerOdds = 0.001 }, -- "+0.1 point": a tenth of a percentage point
    provisional = true },
  K57 = { -- docs/design/gdd.md:196 Keeper ranks and unlocks
    rankLevels = { 1, 10, 20, 30, 40 }, ranks = { "Apprentice", "Journeyman", "Expert", "Artisan", "Master Keeper" },
    levelCap = 50, namingAt = 2, provisional = true },
  K58 = { -- docs/design/gdd.md:197 Tidemark deeds: { deed, Tidemarks[, times] }
    categories = {
      { name = "Angler", total = 10, deeds = { { "Fishing 75 on any character", 1 }, { "Fishing 150", 2 },
        { "Fishing 225", 3 }, { "Fishing 300", 4 } } },
      { name = "Codex", total = 27, deeds = { { "5 species", 1 }, { "10 species", 2 }, { "20 species", 3 },
        { "30 species", 4 }, { "3 pages *", 2 }, { "10 pages *", 3 }, { "3 pages **", 2 }, { "10 pages **", 3 },
        { "first Legend", 3 }, { "5 Legends", 4 } } },
      { name = "Rarity", total = 10, deeds = { { "first Uncommon", 1 }, { "first Rare", 1 }, { "first Epic", 2 },
        { "first Legendary", 3 }, { "first Lunker", 2 }, { "first sheen", 1 } } },
      { name = "Husbandry", total = 11, deeds = { { "first hatch", 2 }, { "a bred sheen", 2 },
        { "a 3-generation line", 3 }, { "a Paragon (R8)", 4 } } },
      { name = "Aquarium", total = 11, deeds = { { "Banded Cask", 1 }, { "Glass Tank", 1 }, { "Reef Tank", 2 },
        { "Grand Basin", 3 }, { "each further chamber", 1, 4 } } },
      { name = "Collections", total = 12, deeds = { { "10 coins", 1 }, { "20 coins", 2 }, { "30 coins", 3 },
        { "5 Finds", 1 }, { "15 Finds", 2 }, { "5 trophies", 1 }, { "15 trophies", 2 } } },
      { name = "Kitchen and inns", total = 6, deeds = { { "Cooking 75", 1 }, { "Cooking 150", 1 },
        { "Cooking 225", 1 }, { "Cooking 300", 1 }, { "10 nights logged out in an inn", 2 } } },
      { name = "Explorer", total = 6, deeds = { { "fish in 10 zones", 1 }, { "fish in 20 zones", 1 },
        { "fish in 30 zones", 2 }, { "5 zone themes", 2 } } },
      { name = "Expeditions", total = 6, deeds = { { "5 dungeon relic sets", 2 }, { "3 reputation themes", 2 },
        { "Nat Pagle's quest 6607", 2 } } }, -- quest 6607: docs/research/forever-fishing.md:59
      { name = "Seasons", total = 6, seasonal = true, deeds = { { "one holiday per season", 1, 4 },
        { "a tournament fish", 2 } } },
      { name = "Guild Waters", total = 4, social = true, deeds = { { "visit 5 tanks", 1 }, { "host a derby", 2 },
        { "send a gene gift", 1 } } },
    },
    total = 109, powerCountable = 99, provisional = true },
  K59 = { -- docs/design/gdd.md:198 Companions (price; gate; effect)
    companions = {
      { name = "Turtle steward", glimmer = 300, keeper = 3, effect = "feeds basic food to hungry fish" },
      { name = "Murloc gleaner", glimmer = 1500, keeper = 6, effect = "collects settled motes" },
      { name = "Croaker", tidemarks = 25, extraMoteEveryMin = 5, seasonalMote = false,
        effect = "each Content fish except a seasonal one sheds one extra mote" },
      { name = "Kelp tender", glimmer = 11200, keeper = 18, spawnTime = -0.25, roe = 1 },
      { name = "Ray seer", codexPagesAtOneStar = 10, revealsPerDay = 1 },
      { name = "Makrura valet", glimmer = 21000, keeper = 15, orRelicSets = 3, comfort = 5, setBonus = 0.05 },
      { name = "Tide spirit", glimmer = 42000, keeper = 36, visitorRolls = 2, wardsLurker = true },
    },
    decided = GROUND_RULES, provisional = true },
  K60 = { -- docs/design/gdd.md:199 Release
    confirm = true, undoHours = 24, stubBytes = 30, provisional = true },
  K61 = { -- docs/design/gdd.md:200 Collections
    codexOptionalAfter = 150, coinDisplays = { 10, 20, 30 }, coins = 44,
    trophyPerPlaque = 0.01, trophyMax = 0.10, seasonalPlaque = 0, visitorSets = { 5, 10, "all" },
    decided = GROUND_RULES, provisional = true },
  K62 = { -- docs/design/gdd.md:201 Habitat and schooling
    native = 1.0, wrongSalinity = 0.9, timeOfDay = 1.25, nightInGrotto = 1.25, shoaling = 0.05, provisional = true },
  K63 = { -- docs/design/gdd.md:202 The Lurker
    circleSec = 60, clicks = 5, purse = { 20, 100 }, provisional = true },
  K64 = { -- docs/design/gdd.md:203 Rumours
    perDay = 1, days = 3, codexMult = 2, provisional = true },
  K65 = { -- docs/design/gdd.md:204 World tie-in rewards
    postcardDecor = { 1, 3 }, relicDecor = 2, relicVisitors = 1,
    reputation = { Honored = "home city decor set", Exalted = "chamber trim" }, campGradeFloor = 1,
    provisional = true },
  K66 = { -- docs/design/gdd.md:205 Derbies
    minutes = { 30, 60 }, maxCatches = 3, perSeconds = 3, provisional = true },
  K67 = { -- docs/design/gdd.md:206 Wire rates and batch limits; byte counts are estimates, not limits
    hello = { jitterSec = { 10, 60 }, everySec = 600, bytes = 40 },
    board = { top = 5, everySec = 300, bytes = 200 },
    visit = { decor = 8, residents = 12, everySec = 120, requestBytes = 12, replyParts = 2, replyBytes = 230,
      residentBytes = 18 },
    gift = { perPartnerPerDay = 3, bytes = 70, ackBytes = 20 },
    derby = { batch = 5, everySec = 10, openBytes = 40, entryBytes = 160, catchBytes = 30, endBytes = 40 },
    feed = { everySec = 120, bytes = 40 }, provisional = true },
  K68 = { -- docs/design/gdd.md:207 Actor channels
    gradeScale = { Runt = 0.85, Colossal = 1.35 }, lunkerScale = 1.5,
    alpha = { Ghost = 0.55, Opaline = 0.8 }, animSpeed = { Flighty = 1.3, Placid = 0.8 }, provisional = true },
  K69 = { -- docs/design/gdd.md:208 Real-time targets (section 6.4 is held to them)
    firstUpgradeMaxMin = { [30] = 30, [40] = 25 }, companionMaxMin = 60,
    -- "Journeyman inside a first long weekend": read as 3 server days, so 6 played h at K35's 2 h a day
    -- (the section 6.4 tables' 4.2 h meets it).
    journeymanMaxDays = 3,
    firstEpicMaxHours = 7, -- "inside the first week at 1 h a day"
    allSinksMonths = { 2, 3 }, allSinksHours = { 120, 180 }, -- the owner's round 2 relaxed this: ns.Decided
    provisional = true },
  K70 = { -- docs/design/gdd.md:209 Seeded catches (migration 1 -> 2): history only
    paysGlimmer = false, paysXP = false, earnsCodexOneOffs = false, countsTowardFirstTen = false,
    countsTowardNewAccountSheen = false, fillsCodexCounts = true, residents = 4, provisional = true },
}

-- The owner's round-2 tuning decisions (docs/design/owner-forks.md, round 2), each with the values it fixes and
-- the K entries it governs. tests/test_constants.lua checks that the K-table still agrees with every one.
ns.Decided = {
  sessionLength = { anchor = OWNER .. "decided-session-length-2026-12-01",
    hoursPerDay = 2,
    -- "so all one-time sinks take roughly 1.5-3 months": wider than K69's 2-3 months, which the GDD has not
    -- been retuned to; tools/pacing.lua reports against both.
    allSinksMonths = { 1.5, 3 },
    governs = { "K35" } },
  ordersCadence = { anchor = OWNER .. "decided-orders-cadence-2026-12-01",
    weeklyFirst = true, dailies = 1, dailyBankDays = 3, governs = { "K29" } },
  restedSpend = { anchor = OWNER .. "decided-rested-spend-2026-12-01",
    onlyWhileFishing = true, governs = { "K32" } },
  seasonalFish = { anchor = GROUND_RULES,
    production = 0, power = false, itemIDs = { 13755, 13756 }, -- docs/research/forever-fishing.md:197
    governs = { "K6", "K7", "K12", "K40", "K59", "K61" } },
}
