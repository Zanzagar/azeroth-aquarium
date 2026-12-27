-- What the first of a find brings into the tank, the gold piles of the Coin Hoard, and the quest fish that hang on the wall.
-- Implements docs/design/owner-forks.md#decided-catch-types-2026-12-01: "Fished junk ... becomes placeable decor", "Fished
-- coins ... and treasure become collections and treasure decor". The mapping is docs/design/gdd.md:474-475 and :275;
-- Sim/Collections.lua applies it. Pure data.
-- src is where the piece's own ID comes from. The item's is in the comment, ffish being docs/research/forever-fishing.md.
-- A piece's id is the fileID of its model, or "icon:" .. itemID where no model is known and the item's own icon stands in the
-- tank. Data/Decor.lua (branch rung/engines) has the same ids, and the save holds them, so they never change.
local _, ns = ...

local ASSETS, FISHING = "docs/research/wow-assets.md:", "docs/research/forever-fishing.md:"

local function model(fileID, line) return { piece = fileID, src = ASSETS .. line } end
local function icon(itemID, line) return { piece = "icon:" .. itemID, src = FISHING .. line } end

local OPEN_BED, CLOSED_BED = model(196998, 291), model(196999, 292) -- giant clams

-- TUNABLE [T]: what no document gives. Provisional default.
local TUNE = {
  -- gdd.md:474 gives the three clams these two beds, and does not say which has which.
  clamBed = { [5523] = OPEN_BED, [5524] = CLOSED_BED, [7973] = OPEN_BED },
}

-- { [itemID] = { piece, src } }. A find without a row has no piece: it is an entry alone.
ns.Finds = {
  [6301] = model(190400, 314), -- ffish:285 Old Teamster's Skull: skull pile
  [6356] = model(196976, 286), -- ffish:252 Battered Chest: treasure chest
  [20708] = model(196982, 287), -- ffish:253 Tightly Sealed Trunk: treasure chest, another
  [3820] = model(200829, 300), -- ffish:206 Stranglekelp: seaweed
  [5523] = TUNE.clamBed[5523], -- ffish:207 Small Barnacled Clam
  [5524] = TUNE.clamBed[5524], -- ffish:207 Thick-shelled Clam
  [7973] = TUNE.clamBed[7973], -- ffish:207 Big-mouth Clam
  [6455] = icon(6455, 285), -- ffish:285 Old Wagonwheel
  [6352] = icon(6352, 257), -- ffish:257 Waterlogged Crate
  [6307] = icon(6307, 260), -- ffish:260 Message in a Bottle
}

-- The quest fish: a caught one is a plaque on the Trophy Wall (gdd.md:275). They are Nat Pagle's four (gdd.md:469). Every other
-- quest item is a find.
ns.QuestFish = {
  [16967] = { src = FISHING .. 300 }, -- Feralas Ahi
  [16968] = { src = FISHING .. 302 }, -- Sar'theris Striker
  [16969] = { src = FISHING .. 303 }, -- Savage Coast Blue Sailfin
  [16970] = { src = FISHING .. 301 }, -- Misty Reed Mahi Mahi
}

-- What the Coin Hoard shows at 10, 20 and 30 different coins (gdd.md:475, K61), as decor.
ns.CoinPiles = { model(200137, 290), model(200136, 289), model(200135, 333) }
