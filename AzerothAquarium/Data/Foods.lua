-- The five premium foods of the pantry. Implements docs/design/owner-forks.md#decided-food-pantry-2026-12-01: "Premium foods cost
-- Glimmer and open by BOTH the real Cooking skill and the Keeper rank". What they do is K52 (docs/design/gdd.md:231), what opens
-- a tier K53 and K57. Basic food is free and is not here (Sim/Care.lua). Used by Sim/Pantry.lua. Pure data; the TOC loads it
-- after Data/Constants.lua.
local _, ns = ...

local K52 = ns.K.K52

-- TUNABLE [T]: what no document gives. Provisional defaults.
local TUNE = {
  provisional = true,
  -- The price of a serving by tier, in Glimmer. K52 gives only its two ends, 60 and 300: these are even steps between them.
  prices = { 60, 120, 180, 240, 300 },
  -- Nor does it say which food has which tier. The rows' order is ours: the three that work without breeding come first.
}

-- One row a food:
--   id      what the save holds, so it never changes, and no row is ever taken out. It is no text for the screen
--   tier    1 to 5: what K53's two keys have to reach
--   price   Glimmer for a serving, which is a chamber-day
--   effect  what it changes in its chamber while it lasts, and amount, by how much, in K52's own units. Pantry.effects has them
--   rung    the rung that ships what it works on (docs/design/gdd.md section 14). The pantry itself comes with rung 2
ns.Foods = {
  TUNE = TUNE,
  list = {
    { id = "fed", tier = 1, price = TUNE.prices[1], effect = "fedMin", amount = K52.fedMin, rung = 2 },
    { id = "kinship", tier = 2, price = TUNE.prices[2], effect = "kinship", amount = K52.kinshipPoints, rung = 2 },
    { id = "production", tier = 3, price = TUNE.prices[3], effect = "production", amount = K52.production, rung = 2 },
    { id = "growth", tier = 4, price = TUNE.prices[4], effect = "growthHours", amount = K52.growthHours, rung = 5 }, -- once a fry
    { id = "roe", tier = 5, price = TUNE.prices[5], effect = "roe", amount = K52.roe, rung = 5 }, -- on the next clutch
  },
  byID = {},
}
for _, row in ipairs(ns.Foods.list) do ns.Foods.byID[row.id] = row end
