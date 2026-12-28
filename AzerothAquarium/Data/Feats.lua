-- The list of Feats: what each one asks for, what it is worth, and its words on the card. Implements
-- docs/design/brief.md#decided-lean-ups-2026-12-01: "One WoW-style achievement list with titles; no separate deed track." The
-- list is docs/design/feats.md sections 3 and 6 (feats below); Sim/Feats.lua is the engine that reads it. And what the Feats bring
-- besides XP, feats sections 4 and 5, under docs/design/owner-forks.md#decided-power-from-levels-2026-12-07: "The 19 point
-- milestones are looks and titles." Pure data; the TOC loads it after Data/Constants.lua, which has the thresholds of the point
-- milestones, and after Data/Pages.lua, whose pages some Feats name.
--
-- 129 of the 155 are here. The other 26 wait for their design, because the owner's V39 and V45 change them
-- (docs/design/owner-forks.md:314-317): the Depths without Relic Hunter, and the whole Night Watch. Their ids stay free.
--
-- ns.FeatsData = { version, facts, rows, milestones, metas, singles, titles }
--   version  of the list (feats:504)
--   facts    { [name] = { kind, rung, moment } }: FACTS below
--   rows     the Feats in the document's order: { id, key, cat, points, need, rung, retro, outside, hidden, name, text }. The first
--            eight are the engine's (Sim/Feats.lua). hidden: nobody sees it before it is earned (K210). name and text: the
--            two lines of its card
--   milestones  what the 19 point milestones bring: [n] = { n, at, name, reef, parts }. at: Feat points, from K205. reef: the stage
--            of the Heritage Reef that it is, 1 to 6 (K208). parts: what it brings, as REWARDS below has it
--   metas    what a meta brings: [id] = { parts }, its title, its emblem and its keepsake in this order
--   singles  the same for another Feat with a reward of its own
--   titles() -> every title that Feats bring, in a new list: { key, text, milestone = n or feat = id }. key is what the save holds
--            for the one that is worn, "milestone:<n>" or "feat:<id>". Those of the Keeper's ranks are "rank:<level>" and not in it
local _, ns = ...

-- Every text of this file. First the Feats: { the name, what the player does for it }. Each fits its card in one line: 361 wide on
-- the ribbon in 16 high letters, and 400 wide below it in 12 high ones, of a card that is 516 wide
-- (Blizzard_LegacySystemTemplates.xml:164-207 and Blizzard_LegacyChallengeButton.lua:2). tests/test_feats_data.lua says how that was
-- judged. Then the rewards.
local L = {
  firstSplash = { "First Splash", "Catch a fish into the aquarium." },
  apprenticeOfTheLine = { "Apprentice of the Line", "Reach Fishing 75 on any character." },
  journeymanOfTheLine = { "Journeyman of the Line", "Reach Fishing 150 on any character." },
  expertOfTheLine = { "Expert of the Line", "Reach Fishing 225 on any character." },
  artisanOfTheLine = { "Artisan of the Line", "Reach Fishing 300 on any character." },
  hundredBites = { "A Hundred Bites", "Land 100 catches." },
  thousandBites = { "A Thousand Bites", "Land 1,000 catches." },
  fiveThousandBites = { "Five Thousand Bites", "Land 5,000 catches." },
  tenWaters = { "Ten Waters", "Land a catch on 10 pages of the Codex." },
  twentyWaters = { "Twenty Waters", "Land a catch on 20 pages of the Codex." },
  thirtyWaters = { "Thirty Waters", "Land a catch on 30 pages of the Codex." },
  everyBand = { "Every Band", "Land a catch in waters of every skill band." },
  newShores = { "New Shores", "Land a catch in each of Forever's five own waters." },
  prizeOfTheDay = { "Prize of the Day", "Catch a Prize fish." },
  colossal = { "Colossal!", "Catch a Colossal fish." },
  lunker = { "Lunker!", "Catch a wild Lunker." },
  homeWaterHeavyweights = { "Home-Water Heavyweights", "Catch Lunkers on 5 different pages of the Codex." },
  longLine = { "The Long Line", "Earn the 5 Feats listed here." },

  fiveSpecies = { "Five Species", "Catch 5 different species, seasonal fish not counted." },
  tenSpecies = { "Ten Species", "Catch 10 different species, seasonal fish not counted." },
  twentySpecies = { "Twenty Species", "Catch 20 different species, seasonal fish not counted." },
  thirtySpecies = { "Thirty Species", "Catch 30 different species, seasonal fish not counted." },
  chartedThrice = { "Charted Thrice", "Chart 3 pages of the Codex." },
  tenPagesCharted = { "Ten Pages Charted", "Chart 10 pages of the Codex." },
  surveyor = { "Surveyor", "Survey 3 pages of the Codex." },
  masterSurveyor = { "Master Surveyor", "Survey 10 pages of the Codex." },
  surveyorGeneral = { "Surveyor General", "Survey 25 pages of the Codex." },
  legendLanded = { "A Legend Landed", "Catch a Legend." },
  fiveLegends = { "Five Legends", "Catch 5 Legends." },
  tenLegends = { "Ten Legends", "Catch 10 Legends." },
  fifteenLegends = { "Fifteen Legends", "Catch 15 Legends." },
  easternKingdoms = { "Charted: Eastern Kingdoms", "Chart every page of the Eastern Kingdoms." },
  kalimdor = { "Charted: Kalimdor", "Chart every page of Kalimdor." },
  foreversWaters = { "Charted: Forever's Waters", "Chart the page of each of Forever's five own waters." },
  everyWaterCharted = { "Every Water Charted", "Earn the 5 Feats listed here." },

  uncommonFind = { "Uncommon Find", "Keep your first Uncommon fish, wild or bred." },
  rareFind = { "Rare Find", "Keep your first Rare fish, wild or bred." },
  epicFind = { "Epic Find", "Keep your first Epic fish, wild or bred." },
  legendaryFind = { "Legendary Find", "Keep your first Legendary fish, wild or bred." },
  firstShimmer = { "First Shimmer", "Catch a fish with a sheen." },
  threeSheens = { "Three Sheens", "Own an Opaline, a Gleam and a Ghost at once." },
  blueWater = { "Blue Water", "Fill a chamber of 6+ places with Rare fish or better." },
  hallOfLegends = { "Hall of Legends", "Have 5 Legendary fish on display at once." },
  connoisseurOfScales = { "Connoisseur of Scales", "Earn the 4 Feats listed here." },

  newLife = { "New Life", "Hatch a fry." },
  allGrownUp = { "All Grown Up", "Raise a fry until it is grown." },
  bredShimmer = { "Bred Shimmer", "Hatch a fry that shows a sheen." },
  threeGenerations = { "Three Generations", "Breed a line 3 generations deep." },
  fiveGenerations = { "Five Generations", "Breed a line 5 generations deep." },
  starlitPair = { "Starlit Pair", "Hatch a fry with a matched Starlit pair." },
  bredToGlory = { "Bred to Glory", "Raise a bred Legendary fish until it is grown." },
  fullyRead = { "Fully Read", "Learn every hidden trait of one fish." },
  freshBlood = { "Fresh Blood", "Clear Frail from a line with a wild fish." },
  firstParagon = { "First Paragon", "Breed a fish that meets one of the 12 Paragon targets." },
  paragonLine = { "Paragon Line", "Meet 6 of the 12 Paragon targets." },
  lineOfKings = { "Line of Kings", "Earn the 5 Feats listed here." },

  bandedCask = { "Banded Cask", "Buy the Banded Cask for Brookwater." },
  glassTank = { "Glass Tank", "Buy the Glass Tank for Brookwater." },
  reefTank = { "Reef Tank", "Buy the Reef Tank for Brookwater." },
  grandBasin = { "Grand Basin", "Buy the Grand Basin for Brookwater." },
  fullSail = { "Full Sail", "Give Saltreach all of its 12 places." },
  lampsInTheGrotto = { "Lamps in the Grotto", "Give the Twilight Grotto all of its 8 places." },
  wildwaterTamed = { "Wildwater Tamed", "Give the Wildwater Basin all of its 8 places." },
  courtInSession = { "Court in Session", "Give the Tidal Court all of its 8 places." },
  helpingFin = { "A Helping Fin", "Own a companion." },
  fourCompanions = { "Four Companions", "Own 4 companions." },
  fullRoster = { "The Full Roster", "Own all 7 companions." },
  homelyWaters = { "Homely Waters", "Own 25 different pieces of decor." },
  wellAppointed = { "Well Appointed", "Own 50 different pieces of decor." },
  treasureKeeper = { "Treasure Keeper", "Own 75 different pieces of decor." },
  setPiece = { "Set Piece", "Complete a set of decor." },
  fourSets = { "Four Sets", "Complete 4 sets of decor." },
  comfortEverywhere = { "Comfort Everywhere", "Bring every open chamber to 80% Comfort or more." },
  firstVisitor = { "First Visitor", "Receive a visitor." },
  tenVisitors = { "Ten Visitors", "Log 10 different visitors." },
  visitorsLog = { "The Visitors' Log", "Log every regular visitor." },
  grandAquarium = { "The Grand Aquarium", "Earn the 7 Feats listed here." },
  heartOfTheAquarium = { "Heart of the Aquarium", "Earn the 6 Feats listed here." },

  tenCoins = { "Ten Hero Coins", "Catch 10 different hero coins." },
  twentyCoins = { "Twenty Hero Coins", "Catch 20 different hero coins." },
  thirtyCoins = { "Thirty Hero Coins", "Catch 30 different hero coins." },
  findersKeepers = { "Finders Keepers", "Catch 5 different Finds." },
  beachcomber = { "Beachcomber", "Catch 15 different Finds." },
  trophyShelf = { "Trophy Shelf", "Catch 5 different trophies named by their weight." },
  trophyRoom = { "Trophy Room", "Catch 15 different trophies named by their weight." },
  fullWall = { "A Full Wall", "Hang 10 plaques that add to the Trophy Wall's bonus." },
  tournamentCatch = { "Tournament Catch", "Catch a rare fish from a school of Speckled Tastyfish." },
  cabinetOfCuriosities = { "Cabinet of Curiosities", "Earn the 3 Feats listed here." },

  apprenticeCook = { "Apprentice Cook", "Reach Cooking 75 on any character." },
  journeymanCook = { "Journeyman Cook", "Reach Cooking 150 on any character." },
  expertCook = { "Expert Cook", "Reach Cooking 225 on any character." },
  artisanCook = { "Artisan Cook", "Reach Cooking 300 on any character." },
  fromLineToPan = { "From Line to Pan", "Cook 25 fish dishes." },
  pickyEater = { "Picky Eater", "Serve a picky eater the premium food it likes best." },
  bothKeys = { "Both Keys", "Open every tier of food: Cooking 300 and Master Keeper." },
  hearthside = { "Hearthside", "Log out while resting, in 10 different zones." },
  wishYouWereHere = { "Wish You Were Here", "Collect 10 postcards." },
  wellStamped = { "Well-Stamped", "Collect 25 postcards." },
  everyShoreAPostcard = { "Every Shore a Postcard", "Collect 40 postcards." },
  tramsAquarium = { "The Tram's Aquarium", "Visit the Deeprun Tram." },
  paglesPupil = { "Pagle's Pupil", "Complete Nat Pagle's quest for Artisan Fishing." },
  honoredAtHome = { "Honored at Home", "Be Honored with a home city." },
  threeBanners = { "Three Banners", "Be Honored with 3 home cities." },
  exaltedAtHome = { "Exalted at Home", "Be Exalted with a home city." },
  azerothFeedsTheWater = { "Azeroth Feeds the Water", "Earn the 5 Feats listed here." },

  relicHunter = { "Relic Hunter", "Earn the relic sets of 5 dungeons." },

  winterAtTheWater = { "Winter at the Water", "On a winter holiday, catch a fish and place its decor." },
  springAtTheWater = { "Spring at the Water", "On a spring holiday, catch a fish and place its decor." },
  summerAtTheWater = { "Summer at the Water", "On a summer holiday, catch a fish and place its decor." },
  autumnAtTheWater = { "Autumn at the Water", "On an autumn holiday, catch a fish and place its decor." },
  bothHalvesOfTheYear = { "Both Halves of the Year", "Catch a Raw Winter Squid and a Raw Summer Bass." },
  yearAtTheWater = { "A Year at the Water", "Earn the 5 Feats listed here." },

  houseCalls = { "House Calls", "Visit the shared chambers of 5 guildmates." },
  linesInTheWater = { "Lines in the Water", "Finish a derby with your guild or party." },
  derbyHost = { "Derby Host", "Host a derby that 3 or more anglers finish." },
  sharedBlood = { "Shared Blood", "Send a gene gift." },
  guildCross = { "Guild Cross", "Raise a \"guild cross\" fry until it is grown." },
  goodNeighbours = { "Good Neighbours", "Earn the 5 Feats listed here." },

  sundaysBest = { "Sunday's Best", "Win the Stranglethorn Fishing Extravaganza." },
  firstPastThePost = { "First Past the Post", "Finish first in a derby." },
  starlitTwins = { "Starlit Twins", "Catch a wild fish with a matched Starlit pair." },
  bigOne = { "The Big One", "Catch a Lunker in the top 5% of its rolled weights." },
  ghostOfTheDeep = { "Ghost of the Deep", "Catch a Lunker with a sheen, or a Colossal Ghost." },
  twoOnOneLine = { "Two on One Line", "Catch two or more fish in one loot slot." },
  stubbornAsTheTide = { "Stubborn as the Tide", "Catch the Legendary fish that the tide long owed you." },
  outOfTheForge = { "Out of the Forge", "Fish The 1 Ring out of the lava in Ironforge." },
  tenThousandFish = { "Ten Thousand Fish", "Catch 10,000 fish on one character." },
  blueprintBearer = { "Blueprint Bearer", "Loot the blueprint of a Fishing Rack or a Fishing Hut." },
  lordsPole = { "The Lord's Pole", "Loot the Ravaged Fishing Pole from Lord Angler." },

  -- The names of the point milestones.
  reef1 = "Heritage Reef I",
  reef2 = "Heritage Reef II",
  reef3 = "Heritage Reef III",
  reef4 = "Heritage Reef IV",
  reef5 = "Heritage Reef V",
  reef6 = "The finished Reef",
  greatBobber = "The Great Bobber",
  aquarist = "Title \"Aquarist\"",
  moonlitShallows = "Lighting mood \"Moonlit Shallows\"",
  bubbleColumn = "Bubble column",
  goldTrim = "Gold trim",
  codexCover = "Codex cover",
  standard = "The Standard",
  anglersRest = "Vista \"Angler's Rest\"",
  restockSchool = "The Restock School",
  heritageLight = "Heritage light",
  hammerhead = "A rare visitor, the violet hammerhead",
  waterfall = "Waterfall",
  featTrim = "The Feat trim",

  -- The parts of a reward, each a noun phrase, so that a list of them reads well after "brings". title: %s is the title alone.
  title = "the title \"%s\"",
  coral = "coral",
  risingBubbles = "rising bubbles",
  bobber = "a bobber that dips with a splash when you click it",
  moonlight = "moonlight for any chamber",
  barnacleRock = "a barnacle rock",
  seaweed = "seaweed",
  columnOfBubbles = "a column of bubbles for any chamber",
  goldFrame = "a gold frame for the water of any chamber",
  coralTree = "a coral tree",
  sparkles = "sparkles over the reef",
  parchment = "parchment pages for the Codex",
  banner = "a banner for your crest",
  journeymansHook = "its first emblem, the Journeyman's Hook",
  fishingBackdrop = "a backdrop for any chamber",
  lagoonCoral = "lagoon coral",
  bushCoral = "bush coral",
  school = "a school of the fish you restocked, behind the glass",
  goldLight = "a gold light for any chamber",
  azsharaBubbles = "bubbles from Azshara",
  coralTube = "a coral tube",
  visitor = "a violet hammerhead among your visitors",
  fallingWater = "a waterfall for the back wall of any chamber",
  woodFrame = "a wooden frame for the water of any chamber",
  abyssalCorals = "corals of the Abyssal Maw",
  greatPearl = "the Great Pearl",
  emblem = "an emblem for your crest",
  altar = "the Angler's Altar",
  chart = "the Codex cover \"Chart\"",
  crab = "a dark-diamond crab on the floor of Brookwater",
  pinkMurloc = "a pink look for the murloc gleaner",
  vortex = "the bubble column \"Vortex\"",
  titanChest = "a Titan chest for the floor of any chamber",
  tropicalFrog = "the look of a tropical frog for the croaker",
  seaSerpent = "a sea serpent that circles behind the glass of the Tidal Court",
  orca = "an orca that cruises Saltreach",
  dwarvenSign = "a Dwarven fishing sign for your shared chamber",
  whiteTurtle = "a white look for the turtle steward",
  tram = "a view from the Deeprun Tram as a backdrop",
  tramSound = "the sound of the water around it",
}

-- Every fact that a Feat asks for: what it counts, and after the colon the module or the field of the save that keeps it. Some of
-- those are still to come, each with its rung. A fact is the account's, over all its characters, and never tells which one. It may
-- fall again, for an earned Feat stays.
--   kind    "count" is a number, 0 where nobody counted yet. "list" is { [key] = true }
--   rung    the one whose play fills it first. Sim/FeatFacts.lua (still to come) gives those of rung 2, and 0 or nothing for the rest
--   moment  true for what a single catch or drop is: it is given while that one is judged, and is 0 or nothing after it
-- Seasonal fish "count only in the Seasons chapter" (feats:100). So the two of K6 are in no fact but `caught` and `seasons`, and
-- what a holiday or the night brings, visitors and decor, is in none but `seasons`.
local FACTS = {
  -- Rung 2: what was caught.
  catches = { kind = "count", rung = 2 }, -- confirmed catches of every kind: counts.live, less the live seasonal fish of codex.species
  species = { kind = "count", rung = 2 }, -- different species: codex.species, Sim/Codex.lua
  grades = { kind = "list", rung = 2 }, -- grades of a caught fish, 1 Runt to 7 Lunker: the bits of codex.species, Sim/Codex.lua
  sheensCaught = { kind = "count", rung = 2 }, -- different sheens on a caught fish: the bits of codex.species, Sim/Codex.lua
  caught = { kind = "list", rung = 2 }, -- item IDs of catches: a fish by codex.species, any other by codex.live, or for
    -- the old captures by what codex.counts has beyond that (living-barrel.md section 7)
  pagesFished = { kind = "count", rung = 2 }, -- pages with a catch of any kind: `plain` of codex.maps, Sim/Codex.lua, by ns.Pages.of
  fished = { kind = "list", rung = 2 }, -- the ids of those pages: the same
  bandsFished = { kind = "list", rung = 2 }, -- the skill bands of those pages, 1 to 6: the same, by the pages' `skill`
  lunkerPages = { kind = "count", rung = 2 }, -- pages with a Lunker: the same
  pagesCharted = { kind = "count", rung = 2 }, -- pages of ns.Pages, so none of the Depths (feats:125), with a star or more: codex.pages
  charted = { kind = "list", rung = 2 }, -- the ids of those pages: the same
  pagesSurveyed = { kind = "count", rung = 2 }, -- those with two stars or more: the same
  finds = { kind = "count", rung = 2 }, -- different Finds: Sim/Collections.lua, counts
  coins = { kind = "count", rung = 2 }, -- different hero coins: the same
  trophies = { kind = "count", rung = 2 }, -- different "N Pound" trophies: the same
  plaques = { kind = "count", rung = 2 }, -- plaques that add to the Trophy Wall's bonus: the same
  -- Rung 2: the tank.
  -- The first two are of every fish that ever lived here, released ones too: aquarium.residents, aquarium.released and logs.pedigree. All
  -- three have the seeded fish as well, with n = 0, whose Feats pay no XP (feats:271).
  residents = { kind = "count", rung = 2 }, -- how many
  tiers = { kind = "list", rung = 2 }, -- their quality tiers, 1 Common to 5 Legendary
  sheens = { kind = "list", rung = 2 }, -- sheens that residents have now, by name: aquarium.residents, by Sim/Resident.lua
  rareChambers = { kind = "count", rung = 2 }, -- chambers with 6 places or more, every place taken by a Rare fish or better: the same
  legendaries = { kind = "count", rung = 2 }, -- Legendary residents on display: the same
  frames = { kind = "count", rung = 2 }, -- frames bought for Brookwater: its saved level less the Rain Barrel, Sim/Aquarium.lua
  companions = { kind = "count", rung = 2 }, -- companions owned: Sim/Companions.lua
  decor = { kind = "count", rung = 2 }, -- different pieces owned: Sim/Decor.lua, unique
  -- Rung 2: the rest of Azeroth.
  fishing = { kind = "count", rung = 2 }, -- the best Fishing skill of any character: keeper.skills
  cooking = { kind = "count", rung = 2 }, -- the best Cooking skill of any character: the same
  -- 1 once a character knows the title "Master Angler", 1313. The client is asked with its mask, 37
  -- (docs/research/boss-and-shore-assets.md:351): Adapters/Credit.lua
  masterAngler = { kind = "count", rung = 2 },
  fishDishes = { kind = "count", rung = 2 }, -- fish dishes ever cooked: food.dishes
  foodTier = { kind = "count", rung = 2 }, -- the food tier that both keys open: Sim/Pantry.lua, tier
  restZones = { kind = "count", rung = 2 }, -- zones where a character logged out resting: feats.crit
  -- Rung 2: the moment of a catch, or of a foe's drop. The first three can still be seen on a fish that was kept, so a login looks for
  -- them among the wild residents as well. The seeded ones never had such a moment here, and earn Feats all the same (feats:271, K70).
  starlitCatch = { kind = "count", rung = 2, moment = true }, -- 1 for a wild fish with a matched Starlit pair: Sim/CatchRoll.lua
  greatLunker = { kind = "count", rung = 2, moment = true }, -- 1 for a Lunker of 1.58 times its species' most or more (feats:396): the same
  sheenedGiant = { kind = "count", rung = 2, moment = true }, -- 1 for a Lunker with a sheen or a Colossal Ghost: the same
  fishInSlot = { kind = "count", rung = 2, moment = true }, -- fish out of one slot of the loot window: Adapters/Catch.lua.
    -- One slot can come in two receipts, and its events do not name the slot yet: without that nobody can add the two up
  owedLegendary = { kind = "count", rung = 2, moment = true }, -- 1 for a fish that the Legendary guarantee made: Sim/CatchRoll.lua, forced
  looted = { kind = "list", rung = 2, moment = true }, -- the item ID of a drop: Adapters/Living.lua
  -- Rung 3. A derby is never saved, so these come with its end: Sim/Derby.lua.
  derbies = { kind = "count", rung = 3 }, -- guild or party derbies finished
  derbiesHosted = { kind = "count", rung = 3 }, -- derbies hosted that 3 or more anglers finished
  derbiesWon = { kind = "count", rung = 3 }, -- derbies finished in first place
  -- Rung 5.
  hatched = { kind = "count", rung = 5 }, -- fry hatched: Sim/Nursery.lua, hatch
  sheensHatched = { kind = "count", rung = 5 }, -- fry hatched that show a sheen: the same
  starlitHatched = { kind = "count", rung = 5 }, -- fry hatched with a matched Starlit pair: the same
  raised = { kind = "count", rung = 5 }, -- fry that grew up: Sim/Nursery.lua, mature
  legendariesRaised = { kind = "count", rung = 5 }, -- those that are Legendary then: the same
  guildCrosses = { kind = "count", rung = 5 }, -- those with a parent from a gene gift: the same
  generations = { kind = "count", rung = 5 }, -- how deep the deepest line runs, a wild fish being 1: Sim/Lineage.lua, depth
  frailCleared = { kind = "count", rung = 5 }, -- clutches that a wild parent freed of Frail: Sim/Breeding.lua
  fullyRead = { kind = "count", rung = 5 }, -- fish with every trait known: Sim/Reveal.lua, full
  geneGifts = { kind = "count", rung = 5 }, -- gene gifts sent: rung 5's own
  -- Rung 6.
  fullChambers = { kind = "list", rung = 6 }, -- the ids of the chambers at their last tier: Sim/Chamber.lua
  sets = { kind = "count", rung = 6 }, -- different sets of decor that stand complete: Sim/Decor.lua, sets
  comfortEverywhere = { kind = "count", rung = 6 }, -- 1 while each open chamber uses 80 % of its Comfort or more: Sim/Decor.lua
  visitors = { kind = "count", rung = 6 }, -- different visitors in the log: rung 6's own
  allVisitors = { kind = "count", rung = 6 }, -- 1 once each base row of the visitors (K30) is in the log: the same
  -- Rung 7: its own, where no module is named.
  legends = { kind = "count", rung = 7 }, -- different Legends caught
  pickyMeals = { kind = "count", rung = 7 }, -- picky eaters served the premium food they like best
  postcards = { kind = "count", rung = 7 }, -- postcards
  tramVisits = { kind = "count", rung = 7 }, -- visits to the Deeprun Tram, map 369 (docs/research/wow-assets.md:354)
  quests = { kind = "list", rung = 7 }, -- the IDs of quests that any character turned in
  honoredCities = { kind = "count", rung = 7 }, -- home cities at Honored or better, each with any character: Sim/Bank.lua, once.standings
  exaltedCities = { kind = "count", rung = 7 }, -- those at Exalted: the same
  relicSets = { kind = "count", rung = 7 }, -- relic sets of different dungeons
  seasons = { kind = "list", rung = 7 }, -- seasons with a holiday during which a fish was caught and that holiday's decor placed
  guildVisits = { kind = "count", rung = 7 }, -- different guildmates whose shared chamber was visited
  fishCaught = { kind = "count", rung = 7 }, -- the most "Fish caught" of a character, statistic 1518 (docs/research/instance-signals.md:17)
  -- Rung 8.
  paragons = { kind = "count", rung = 8 }, -- different Paragon targets met: rung 8's own
}

-- The four kinds of need, as Sim/Feats.lua has them.
local function count(fact, atLeast) return { fact = fact, atLeast = atLeast } end
local function every(fact, ...) return { every = fact, of = { ... } } end
local function all(...) return { all = { ... } } end
local function any(...) return { any = { ... } } end

-- One entry a page of the Codex for which pick(page) gives something: that, each thing once.
local function fromPages(pick)
  local out, had = {}, {}
  for _, page in ipairs(ns.Pages.all) do
    local got = pick(page)
    if got and not had[got] then out[#out + 1], had[got] = got, true end
  end
  return unpack(out)
end
local function pagesIn(region)
  return fromPages(function(page) return page.region == region and page.id end)
end
local function foreversPages()
  return fromPages(function(page) return page.forever and page.id end)
end

local PRIZE, COLOSSAL, LUNKER = 5, 6, 7 -- grades (ns.Resident.GRADES)
local UNCOMMON, RARE, EPIC, LEGENDARY = 2, 3, 4, 5 -- tiers (K14)

-- One row a Feat: { its number in feats.md, its key in L, points, need }. Its id is the block and the number together, so it never
-- changes, and the numbers that the document leaves out or that wait for their design stay free.
-- rung: where the content of a Feat comes later than rung 2 (docs/design/gdd.md section 14: :938, :952, :959, :966, :975). A meta
-- comes with the last of its parts. retro is the document's ↺ and outside its ◇.
local LIST = {
  { cat = "Angling", block = 100, -- feats:108-118
    { 1, "firstSplash", 5, count("residents", 1) }, -- not `species`: one that was put back is in no aquarium
    { 2, "apprenticeOfTheLine", 5, count("fishing", 75), retro = true },
    { 3, "journeymanOfTheLine", 10, count("fishing", 150), retro = true },
    { 4, "expertOfTheLine", 10, count("fishing", 225), retro = true },
    { 5, "artisanOfTheLine", 25, count("fishing", 300), retro = true },
    { 6, "hundredBites", 5, count("catches", 100) },
    { 7, "thousandBites", 10, count("catches", 1000) },
    { 8, "fiveThousandBites", 25, count("catches", 5000) },
    { 9, "tenWaters", 5, count("pagesFished", 10) },
    { 10, "twentyWaters", 10, count("pagesFished", 20) },
    { 11, "thirtyWaters", 25, count("pagesFished", 30) },
    -- feats:112 says five bands. Its own source has six (docs/research/forever-fishing.md:158-163), and so has Data/Pages.lua.
    { 12, "everyBand", 10, every("bandsFished", fromPages(function(page) return page.skill end)) },
    { 13, "newShores", 10, every("fished", foreversPages()) },
    { 14, "prizeOfTheDay", 5, every("grades", PRIZE) },
    { 15, "colossal", 10, every("grades", COLOSSAL) },
    { 16, "lunker", 10, every("grades", LUNKER) },
    { 17, "homeWaterHeavyweights", 25, count("lunkerPages", 5) },
    { 18, "longLine", 25, all(105, 107, 110, 115, 117) } },

  { cat = "Codex", block = 200, -- feats:124-131
    { 1, "fiveSpecies", 5, count("species", 5) },
    { 2, "tenSpecies", 10, count("species", 10) },
    { 3, "twentySpecies", 10, count("species", 20) },
    -- Data/Species.lua knows 27 fish that are not seasonal. Until the game shows three more, nobody can have this Feat, and neither
    -- the two that need it, 219 and 522.
    { 4, "thirtySpecies", 25, count("species", 30) },
    { 5, "chartedThrice", 5, count("pagesCharted", 3) },
    { 6, "tenPagesCharted", 10, count("pagesCharted", 10) },
    { 7, "surveyor", 10, count("pagesSurveyed", 3) },
    { 8, "masterSurveyor", 25, count("pagesSurveyed", 10) },
    { 9, "surveyorGeneral", 25, count("pagesSurveyed", 25) },
    { 10, "legendLanded", 25, count("legends", 1), rung = 7 },
    { 11, "fiveLegends", 25, count("legends", 5), rung = 7 },
    { 12, "tenLegends", 25, count("legends", 10), rung = 7 },
    { 13, "fifteenLegends", 50, count("legends", 15), rung = 7 },
    { 14, "easternKingdoms", 25, every("charted", pagesIn("ek")) },
    { 15, "kalimdor", 25, every("charted", pagesIn("kalimdor")) },
    { 16, "foreversWaters", 25, every("charted", foreversPages()) },
    { 19, "everyWaterCharted", 25, all(204, 208, 211, 214, 215), rung = 7 } },

  { cat = "Rarities", block = 300, -- feats:137-142
    { 1, "uncommonFind", 5, every("tiers", UNCOMMON) },
    { 2, "rareFind", 5, every("tiers", RARE) },
    { 3, "epicFind", 10, every("tiers", EPIC) },
    { 4, "legendaryFind", 10, every("tiers", LEGENDARY) },
    { 5, "firstShimmer", 5, count("sheensCaught", 1) },
    { 6, "threeSheens", 10, every("sheens", "Opaline", "Gleam", "Ghost") },
    { 7, "blueWater", 10, count("rareChambers", 1) },
    { 8, "hallOfLegends", 25, count("legendaries", 5) },
    { 9, "connoisseurOfScales", 25, all(304, 306, 307, 308) } },

  { cat = "Bloodlines", block = 400, -- feats:148-157
    { 1, "newLife", 5, count("hatched", 1), rung = 5 },
    { 2, "allGrownUp", 10, count("raised", 1), rung = 5 },
    { 3, "bredShimmer", 10, count("sheensHatched", 1), rung = 5 },
    { 4, "threeGenerations", 10, count("generations", 3), rung = 5 },
    { 5, "fiveGenerations", 25, count("generations", 5), rung = 5 },
    { 6, "starlitPair", 25, count("starlitHatched", 1), rung = 5 },
    { 7, "bredToGlory", 25, count("legendariesRaised", 1), rung = 5 },
    { 8, "fullyRead", 5, count("fullyRead", 1), rung = 5 },
    { 9, "freshBlood", 5, count("frailCleared", 1), rung = 5 },
    { 10, "firstParagon", 25, count("paragons", 1), rung = 8, outside = true },
    { 11, "paragonLine", 50, count("paragons", 6), rung = 8, outside = true },
    { 12, "lineOfKings", 25, all(402, 403, 405, 406, 407), rung = 5 } },

  { cat = "Aquarium", block = 500, -- feats:163-171
    { 1, "bandedCask", 5, count("frames", 1) },
    { 2, "glassTank", 5, count("frames", 2) },
    { 3, "reefTank", 10, count("frames", 3) },
    { 4, "grandBasin", 10, count("frames", 4) },
    { 5, "fullSail", 10, every("fullChambers", "saltreach"), rung = 6 },
    { 6, "lampsInTheGrotto", 10, every("fullChambers", "grotto"), rung = 6 },
    { 7, "wildwaterTamed", 10, every("fullChambers", "wildwater"), rung = 6 },
    { 8, "courtInSession", 10, every("fullChambers", "court"), rung = 6 },
    { 9, "helpingFin", 5, count("companions", 1) },
    { 10, "fourCompanions", 10, count("companions", 4), rung = 6 }, -- rung 2 has two of them
    { 11, "fullRoster", 25, count("companions", 7), rung = 6 },
    -- The 50 and the 75 wait for more rows in Data/Decor.lua: those of the Codex pages, of the stall and of later rungs.
    { 12, "homelyWaters", 5, count("decor", 25) },
    { 13, "wellAppointed", 10, count("decor", 50) },
    { 14, "treasureKeeper", 25, count("decor", 75) },
    { 15, "setPiece", 5, count("sets", 1), rung = 6 },
    { 16, "fourSets", 10, count("sets", 4), rung = 6 },
    { 17, "comfortEverywhere", 10, count("comfortEverywhere", 1), rung = 6 },
    { 18, "firstVisitor", 5, count("visitors", 1), rung = 6 },
    { 19, "tenVisitors", 10, count("visitors", 10), rung = 6 },
    { 20, "visitorsLog", 25, count("allVisitors", 1), rung = 6 },
    { 21, "grandAquarium", 25, all(504, 505, 506, 507, 508, 511, 513), rung = 6 },
    { 22, "heartOfTheAquarium", 50, all(118, 219, 309, 412, 521, 610), rung = 7 } },

  { cat = "Collections", block = 600, -- feats:177-182
    { 1, "tenCoins", 10, count("coins", 10), outside = true },
    { 2, "twentyCoins", 10, count("coins", 20), outside = true },
    { 3, "thirtyCoins", 25, count("coins", 30), outside = true },
    { 4, "findersKeepers", 5, count("finds", 5) },
    { 5, "beachcomber", 10, count("finds", 15) },
    { 6, "trophyShelf", 5, count("trophies", 5) },
    { 7, "trophyRoom", 10, count("trophies", 15) },
    { 8, "fullWall", 10, count("plaques", 10) },
    { 9, "tournamentCatch", 10, any(every("caught", 19803), every("caught", 19805), every("caught", 19806), every("caught", 19808)),
      outside = true }, -- docs/research/forever-fishing.md:102
    { 10, "cabinetOfCuriosities", 25, all(605, 607, 608) } }, -- and 602, once coins are confirmed fishable (feats:182)

  { cat = "Azeroth", block = 700, -- feats:188-197
    { 1, "apprenticeCook", 5, count("cooking", 75), retro = true },
    { 2, "journeymanCook", 5, count("cooking", 150), retro = true },
    { 3, "expertCook", 5, count("cooking", 225), retro = true },
    { 4, "artisanCook", 10, count("cooking", 300), retro = true },
    { 5, "fromLineToPan", 10, count("fishDishes", 25) },
    { 6, "pickyEater", 5, count("pickyMeals", 1), rung = 7 },
    { 7, "bothKeys", 10, count("foodTier", 5) },
    { 8, "hearthside", 10, count("restZones", 10) },
    { 9, "wishYouWereHere", 5, count("postcards", 10), rung = 7 },
    { 10, "wellStamped", 10, count("postcards", 25), rung = 7 },
    { 11, "everyShoreAPostcard", 25, count("postcards", 40), rung = 7 },
    { 12, "tramsAquarium", 5, count("tramVisits", 1), rung = 7, outside = true },
    { 13, "paglesPupil", 10, every("quests", 6607), rung = 7, retro = true }, -- docs/research/forever-fishing.md:59
    { 14, "honoredAtHome", 5, count("honoredCities", 1), rung = 7, retro = true },
    { 15, "threeBanners", 10, count("honoredCities", 3), rung = 7, retro = true },
    { 16, "exaltedAtHome", 10, count("exaltedCities", 1), rung = 7, retro = true },
    { 17, "azerothFeedsTheWater", 25, all(704, 708, 710, 713, 716), rung = 7 } },

  { cat = "Depths", block = 800, -- feats:211-225. 801, 805 to 819 and 821 wait for their design
    { 20, "relicHunter", 10, count("relicSets", 5), rung = 7, retro = true } },

  { cat = "Seasons", block = 900, -- feats:233-235
    { 1, "winterAtTheWater", 0, every("seasons", "winter"), rung = 7 },
    { 2, "springAtTheWater", 0, every("seasons", "spring"), rung = 7 },
    { 3, "summerAtTheWater", 0, every("seasons", "summer"), rung = 7 },
    { 4, "autumnAtTheWater", 0, every("seasons", "autumn"), rung = 7 },
    { 5, "bothHalvesOfTheYear", 0, every("caught", 13755, 13756) }, -- docs/research/forever-fishing.md:197
    { 6, "yearAtTheWater", 0, all(901, 902, 903, 904, 905), rung = 7 } },

  { cat = "Guild Waters", block = 1000, -- feats:241-246
    { 1, "houseCalls", 0, count("guildVisits", 5), rung = 7 },
    { 2, "linesInTheWater", 0, count("derbies", 1), rung = 3 },
    { 3, "derbyHost", 0, count("derbiesHosted", 1), rung = 3 },
    { 4, "sharedBlood", 0, count("geneGifts", 1), rung = 5 },
    { 5, "guildCross", 0, count("guildCrosses", 1), rung = 5 },
    { 6, "goodNeighbours", 0, all(1001, 1002, 1003, 1004, 1005), rung = 7 } },

  -- The Night Watch has the block 1100: 1101 to 1109 wait for their design.

  { cat = "Feats of Strength", block = 1200, hidden = true, -- feats:393-403. The document has no FS8
    -- The title is read at rung 2, and the quest from rung 7 on (K204). docs/research/forever-fishing.md:92
    { 1, "sundaysBest", 0, any(count("masterAngler", 1), every("quests", 8193)), retro = true },
    { 2, "firstPastThePost", 0, count("derbiesWon", 1), rung = 3 },
    { 3, "starlitTwins", 0, count("starlitCatch", 1) },
    { 4, "bigOne", 0, count("greatLunker", 1) },
    { 5, "ghostOfTheDeep", 0, count("sheenedGiant", 1) },
    { 6, "twoOnOneLine", 0, count("fishInSlot", 2) },
    { 7, "stubbornAsTheTide", 0, count("owedLegendary", 1) },
    { 9, "outOfTheForge", 0, every("caught", 8350) }, -- docs/research/forever-fishing.md:289
    { 10, "tenThousandFish", 0, count("fishCaught", 10000), rung = 7, retro = true },
    { 11, "blueprintBearer", 0, any(every("looted", 273141), every("looted", 273119)) }, -- docs/research/forever-fishing.md:78-79
    { 12, "lordsPole", 0, every("looted", 285094) } }, -- docs/research/forever-fishing.md:116
}

-- REWARDS. A reward has a part for each thing that the player sees or hears. All of it is looks and titles: "None carries power"
-- (feats:18). It is granted when it is earned, whatever has shipped (feats:288). A part is
--   { kind, text, rung, title, piece, src, art, fallback, needsStyleRow }
--   kind      what it is, in the words of the table of feats:290. Beside those there are an emblem for the crest, a livery, which is
--             the look of a companion, and an ambience, which is a sound. "living decor" is also what feats:351 calls a showpiece
--   text      its words for the player
--   rung      the one that can show it. Until then its card says "arrives with R6"
--   title     a text with one %s, where the player's name stands
--   piece     the id of its row in Data/Decor.lua, for whoever hands it out. src: the line that the number comes from
--   art       what it is drawn or played with, a list of { what it is = its ID, src = the line that the ID comes from }: the
--             fileID of a model, of a texture or of an icon; a creature's display; a visual, which is a spell's visual kit; a
--             sound, which is a SOUNDKIT's number; the name of an atlas; the layout of a nine-slice. The first is the thing itself
--   fallback  what the documents put in its place where that cannot be drawn: feats:290 and :316, and docs/design/gdd.md section
--             6.8 for a piece, a companion and a backdrop. nil where they name none, or where nothing can go wrong. It is a
--             word for whoever draws the part, and no text for a window
--   needsStyleRow  true when docs/design/ui-style.md has no row for it yet, so no window shows it. The owner approved the
--             three that this is about (X1 and X2, docs/design/owner-forks.md:337-338): the crest, the Standard and the Codex cover
local WOW, BOSS = "docs/research/wow-assets.md:", "docs/research/boss-and-shore-assets.md:"
local ICONS = "decor icons"

local function model(fileID, line) return { model = fileID, src = WOW .. line } end
local function display(id, line) return { display = id, src = WOW .. line } end
local function texture(fileID, line) return { texture = fileID, src = WOW .. line } end
local function icon(fileID, src) return { icon = fileID, src = src } end

-- A piece that has its row in Data/Decor.lua, which is flat until rung 6.
local function piece(text, id, line)
  return { kind = "cosmetic", text = text, rung = 2, piece = id, src = WOW .. line, fallback = ICONS }
end
-- A title is a text, so rung 2 can show it.
local function title(text)
  return { kind = "title", text = L.title:format((text:gsub("%s*%%s%s*", ""))), rung = 2, title = text }
end
-- What needs a model in the scene, a look of a chamber or a visitor comes with rung 6 (feats:288).
local function later(kind, text, fallback, ...)
  return { kind = kind, text = text, rung = 6, fallback = fallback, art = ... and { ... } }
end
-- The crest and its banner are of rung 2 (feats:355), once they have their row.
local function crest(kind, text, ...)
  return { kind = kind, text = text, rung = 2, art = { ... }, needsStyleRow = true }
end
local function cover(text, fallback, ...)
  local part = later("Codex cover", text, fallback, ...)
  part.needsStyleRow = true
  return part
end

-- The point milestones in their order (feats:290-310): { its name, the stage of the Reef, its parts }.
local MILESTONES = {
  { L.reef1, reef = 1, piece(L.coral, 201354, 303), later("cosmetic", L.risingBubbles, ICONS, model(165411, 382)) },
  -- The splash of a click: its model, and its sound.
  { L.greatBobber, later("toy", L.bobber, ICONS, model(201000, 318), model(469402, 392), { sound = 8437, src = WOW .. 411 }) },
  { L.aquarist, title("Aquarist %s") },
  -- A scene light and fog, whose values come with rung 6. The fallback is for the case that they do not reach the fish (P3).
  { L.moonlitShallows, later("lighting", L.moonlight, "a water-tint preset") },
  { L.reef2, reef = 2, later("cosmetic", L.barnacleRock, ICONS, model(201352, 304)),
    later("cosmetic", L.seaweed, ICONS, model(200840, 301)) },
  { L.bubbleColumn, later("effect", L.columnOfBubbles, ICONS, model(199932, 383)) },
  { L.goldTrim, later("trim", L.goldFrame, nil, { layout = "Dialog", src = "docs/research/blizzlike-ui.md:117" }) },
  { L.reef3, reef = 3, piece(L.coralTree, 201355, 302), later("cosmetic", L.sparkles, ICONS, model(166027, 388)) },
  -- The second is for the cells of what is still missing.
  { L.codexCover, cover(L.parchment, nil, texture(130661, 203), texture(130660, 204)) },
  { L.standard, crest("banner", L.banner, { texture = 1093802, src = BOSS .. 345 },
      { atlas = "BossBanner-BgBanner-Top", src = BOSS .. 345 }, { atlas = "BossBanner-BgBanner-Mid", src = BOSS .. 345 },
      { atlas = "BossBanner-BgBanner-Bottom", src = BOSS .. 345 }),
    -- No line of docs/research has this icon. ui-style.md has it out of the client's own table of files, which it calls MAN.
    crest("emblem", L.journeymansHook, icon(236573, "docs/design/ui-style.md, section 3")) },
  { L.anglersRest, later("backdrop", L.fishingBackdrop, "a light-and-tint mood of the same name", texture(4723316, 367)) },
  { L.reef4, reef = 4, later("cosmetic", L.lagoonCoral, ICONS, model(1103146, 308)),
    later("cosmetic", L.bushCoral, ICONS, model(344225, 306)) },
  { L.restockSchool, later("living decor", L.school, "faint icons", model(219404, 323)) },
  { L.heritageLight, later("lighting", L.goldLight, "a water-tint preset") },
  { L.reef5, reef = 5, later("cosmetic", L.azsharaBubbles, ICONS, model(201286, 384)),
    later("cosmetic", L.coralTube, ICONS, model(306867, 307)), title("%s the Reefwright") },
  { L.hammerhead, later("visitor", L.visitor, "a sprite", display(12198, 112)) },
  { L.waterfall, later("effect", L.fallingWater, ICONS, model(200202, 333), model(200203, 333)) }, -- one of the two
  { L.featTrim, later("trim", L.woodFrame, "a light-and-tint mood of the same name", texture(130672, 205)) },
  { L.reef6, reef = 6, later("cosmetic", L.abyssalCorals, ICONS, display(129919, 329), display(129920, 329)),
    later("cosmetic", L.greatPearl, ICONS, display(112666, 330)), title(ns.KP.K205.topTitle) },
}

-- The metas of the list by their ids (feats:359-369): { title, emblem, keepsake }. Fathoms Deep, 821, waits with its Feat.
local function emblem(fileID, src) return crest("emblem", L.emblem, icon(fileID, src)) end
local METAS = {
  -- The visual with its own model, and the invisible creature on which it plays (P5).
  [118] = { title("%s the Unhurried"), emblem(132931, WOW .. 344),
    later("cosmetic", L.altar, ICONS, { visual = 247439, src = BOSS .. 374 }, { model = 1450066, src = BOSS .. 374 },
      { display = 11686, src = BOSS .. 360 }) },
  -- Its picture lies over the first atlas. The other atlas is the fallback.
  [219] = { title("%s the Chartmaker"), emblem(237382, WOW .. 345),
    cover(L.chart, "the page of the quest log", icon(237382, WOW .. 345),
      { atlas = "delve-entrance-background-the-waterworks", src = WOW .. 256 },
      { atlas = "QuestLog-main-background", src = WOW .. 232 }) },
  [309] = { title("%s the Discerning"), emblem(134122, WOW .. 341), later("living decor", L.crab, nil, display(147042, 88)) },
  [412] = { title("Bloodline Sage %s"), emblem(134431, WOW .. 342), later("livery", L.pinkMurloc, "an icon sprite", display(15396, 98)) },
  [521] = { title("%s of the Glass"), emblem(136245, "docs/research/forever-api.md:341"),
    later("effect", L.vortex, ICONS, model(2398189, 395)) },
  [522] = { title("%s of the Endless Tide"), emblem(2743565, BOSS .. 332),
    later("living decor", L.seaSerpent, nil, display(138221, 109)) },
  [610] = { title("Hoardwarden %s"), emblem(133784, WOW .. 343), later("cosmetic", L.titanChest, ICONS, model(199748, 333)) },
  [717] = { title("%s the Well-Travelled"), emblem(134433, WOW .. 342),
    later("livery", L.tropicalFrog, "an icon sprite", display(6297, 92)) },
  [906] = { title("%s of Four Seasons"), emblem(134120, WOW .. 341), later("living decor", L.orca, nil, display(4591, 105)) },
  [1006] = { title("%s the Neighbourly"), emblem(2743564, BOSS .. 332), later("cosmetic", L.dwarvenSign, ICONS, model(197506, 333)) },
}

-- Two more Feats have a reward of their own (feats:372-373). If the tram cannot be told by its map (P18), both of its parts go to
-- point milestone 11.
local SINGLES = {
  [511] = { later("livery", L.whiteTurtle, "an icon sprite", display(2307, 111)) },
  [712] = { later("backdrop", L.tram, "today's water gradient", texture(131834, 354)),
    later("ambience", L.tramSound, nil, { sound = 6755, src = WOW .. 418 }) },
}

ns.FeatsData = { version = 1, facts = FACTS, rows = {}, milestones = {}, metas = {}, singles = {} }
for _, group in ipairs(LIST) do
  for _, feat in ipairs(group) do
    local number, key, points, need = unpack(feat)
    local name, text = unpack(L[key])
    ns.FeatsData.rows[#ns.FeatsData.rows + 1] = { id = group.block + number, key = key, cat = group.cat, points = points, need = need,
      rung = feat.rung or 2, retro = feat.retro, outside = feat.outside, hidden = group.hidden, name = name, text = text }
  end
end

for n, milestone in ipairs(MILESTONES) do
  ns.FeatsData.milestones[n] = { n = n, at = ns.KP.K205.points[n], name = milestone[1], reef = milestone.reef,
    parts = { select(2, unpack(milestone)) } }
end
for id, parts in pairs(METAS) do ns.FeatsData.metas[id] = { parts = parts } end
for id, parts in pairs(SINGLES) do ns.FeatsData.singles[id] = { parts = parts } end

function ns.FeatsData.titles()
  local out = {}
  local function add(whose, id, reward)
    for _, part in ipairs(reward and reward.parts or {}) do
      if part.title then out[#out + 1] = { key = whose .. ":" .. id, text = part.title, [whose] = id } end
    end
  end
  for n, milestone in ipairs(ns.FeatsData.milestones) do add("milestone", n, milestone) end
  for _, row in ipairs(ns.FeatsData.rows) do add("feat", row.id, ns.FeatsData.metas[row.id]) end
  return out
end
