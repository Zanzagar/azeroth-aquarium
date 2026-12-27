-- What an order can ask for. Implements docs/design/owner-forks.md#decided-orders-cadence-2026-12-01: "Weekly + 1 banked
-- daily". Rules: docs/design/gdd.md:453; what they pay and how many there are: K29 in Data/Constants.lua. Orders ask only for
-- fishing and tank acts (docs/design/keepers-path.md:318). Used by Sim/Orders.lua. Pure data, no WoW API.
local _, ns = ...

-- TUNABLE [T]: how much an order asks for where gdd.md:453 gives no number. All of these are provisional.
local TUNE = {
  provisional = true,
  heftyFish = 5, -- weekly. 0.30 of the fish are Hefty or better (K13), so about 17 fish
  speciesFish = 10, -- weekly: half of the 20 fish that gdd.md:453 asks of a page, since not every bite is the right one
  dailyFish = 10, -- a quarter of an hour at 40 catches an hour, so three banked ones fit into one sitting
  dailyPageFish = 8, -- a little less than dailyFish: the player may have to go there
  dailyMeals = 5, -- one round of the 4 fish that a Rain Barrel holds (K26), and one more meal
}

-- One row a template:
--   id       what the save holds, so it never changes, and no row is ever taken out
--   cadence  "weekly" or "daily", K29's two
--   act      the kind of event that counts (Orders.event): "catch", "star", "hatch" or "feed"
--   grade    only a fish of this grade or better counts (docs/design/living-barrel.md section 1: 4 is Hefty)
--   stars    only a page that reaches just these stars counts
--   target   how many of them
--   needs    what a visited page must have for the order to be set:
--              "page"     nothing. The order names one such page, and counts there only
--              "species"  a fish of Data/Species.lua, none of the seasonal ones, that the account has caught there. The order
--                         names the page and the fish
--              "star"     fewer stars than the row's. The order names no page: any page's star will do
--   rung     the rung that ships what it asks for (docs/design/gdd.md section 14). Orders themselves come with rung 2
ns.OrdersData = {
  TUNE = TUNE,
  list = {
    { id = "pageFish", cadence = "weekly", act = "catch", target = 20, needs = "page", rung = 2 }, -- gdd.md:453
    { id = "hatch", cadence = "weekly", act = "hatch", target = 1, rung = 5 }, -- gdd.md:453: "hatch a fry"
    { id = "secondStar", cadence = "weekly", act = "star", stars = 2, target = 1, needs = "star", rung = 2 }, -- gdd.md:453
    { id = "heftyFish", cadence = "weekly", act = "catch", grade = 4, target = TUNE.heftyFish, rung = 2 },
    { id = "speciesFish", cadence = "weekly", act = "catch", target = TUNE.speciesFish, needs = "species", rung = 2 },
    { id = "anyFish", cadence = "daily", act = "catch", target = TUNE.dailyFish, rung = 2 },
    { id = "dailyPageFish", cadence = "daily", act = "catch", target = TUNE.dailyPageFish, needs = "page", rung = 2 },
    { id = "meals", cadence = "daily", act = "feed", target = TUNE.dailyMeals, rung = 2 }, -- a steward's meals count too
  },
  byID = {},
}
for _, row in ipairs(ns.OrdersData.list) do ns.OrdersData.byID[row.id] = row end
