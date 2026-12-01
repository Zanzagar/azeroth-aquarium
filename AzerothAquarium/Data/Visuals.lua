-- Body data for the hybrid look (docs/design/owner-forks.md#decided-fish-look-2026-12-01): fish swim
-- as real creature models, species share bodies (scaled or skinned per species), and the exact item
-- icon is the fallback where no body fits. Pure: data and lookups only, no WoW API.
--
-- Sources. Display IDs come only from Data/ModelCandidates.lua (docs/research/wow-assets.md §3.1,
-- checked against the client's CreatureDisplayInfo for 1.60.1.71139); Visuals.Check enforces it.
-- The other numbers come from the client's own DB2 tables, build 1.60.1.71139 (wago.tools CSV exports,
-- wow-assets.md source [2]; local copies in ~/.cache/azeroth-aquarium-scratch/wow-assets/dl/), cited by
-- row ID and CSV line:
--   extent    the body's largest side-on size at scale 1: max(GeoBox x, GeoBox z) of its
--             CreatureModelData row (bodies face +x, so x is nose to tail and z is height);
--   CDI_SCALE the display's CreatureModelScale (CreatureDisplayInfo).
-- scale, style and the tiers are our own provisional design values, tuned in the client session.
local _, ns = ...

local Visuals = {}
ns.Visuals = Visuals

-- Bodies. scale: size relative to the standard fish (1 = the 2D sprite's box). swimAnim: 0 (Stand)
-- on every body, because no Forever AnimationData export exists to cite a swim animation from; needs
-- client probe (does a fish body swim in Stand?). yaw: 0, as creature bodies face +x; needs client
-- probe per body. style: the Sim/Motion style the body suits (Sim/Motion.lua STYLES).
-- Default skins are the displays Curator draws in Forever (ModelCandidates `curator = true`) where a
-- body has them; piranha, lionfish and sea snake have DB2-only displays (wow-assets.md §10, "P4").
Visuals.ARCHETYPES = {
  smallfish = { label = "small fish", displayIDs = { 4878 }, scale = 0.8, style = "midwater",
    extent = 6.01, -- CreatureModelData 512 (line 252); its box sits ~2 units up, so it may span a swim path or a shoal
    swimAnim = 0, yaw = 0 },
  frenzy = { label = "frenzy", displayIDs = { 245, 705, 7449, 15234 }, scale = 1, style = "darter",
    extent = 2.55, -- CreatureModelData 76 (line 74)
    swimAnim = 0, yaw = 0 },
  piranha = { label = "piranha", displayIDs = { 143514 }, scale = 0.9, style = "darter",
    extent = 5.96, -- CreatureModelData 17357 (line 1035); box like the small fish's
    swimAnim = 0, yaw = 0 },
  lionfish = { label = "lionfish", displayIDs = { 149177 }, scale = 1.1, style = "drifter",
    extent = 9.33, -- CreatureModelData 18452 (line 1169)
    swimAnim = 0, yaw = 0 },
  shark = { label = "shark", displayIDs = { 12192, 12193 }, scale = 1.5, style = "lurker",
    extent = 6.31, -- CreatureModelData 193 (line 181)
    swimAnim = 0, yaw = 0 },
  hammerhead = { label = "hammerhead", displayIDs = { 2851 }, scale = 1.5, style = "lurker",
    extent = 6.78, -- CreatureModelData 230 (line 212)
    swimAnim = 0, yaw = 0 },
  manaray = { label = "mana ray", displayIDs = { 130113 }, scale = 1.4, style = "drifter",
    extent = 8.79, -- CreatureModelData 16095 (line 809)
    swimAnim = 0, yaw = 0 },
  seasnake = { label = "sea snake (the eel stand-in: Forever has no eel creature)", displayIDs = { 142288 },
    scale = 1.5, style = "lurker",
    extent = 13.47, -- CreatureModelData 17127 (line 1002)
    swimAnim = 0, yaw = 0 },
  crab = { label = "crab (shellfish; no tier uses it, overrides may)", displayIDs = { 979, 1307, 342, 981 },
    scale = 0.8, style = "bottom",
    extent = 2.00, -- CreatureModelData 132 (line 130)
    swimAnim = 0, yaw = 0 },
}

-- CreatureModelScale per display (CreatureDisplayInfo 71139, CSV line in the comment). The renderer
-- divides by it so every skin of a body comes out the same size. A data knob: if the client turns
-- out not to apply CreatureModelScale to actors (needs client probe), set these to 1.
Visuals.CDI_SCALE = {
  [4878] = 1,      -- line 4105
  [245] = 1.25,    -- line 161
  [705] = 1.5,     -- line 445
  [7449] = 1.25,   -- line 5505
  [15234] = 2,     -- line 9621
  [143514] = 1.3,  -- line 13067 (1.29999995232)
  [149177] = 1,    -- line 14196
  [12192] = 1.15,  -- line 8302 (1.14999997616)
  [12193] = 0.85,  -- line 8303 (0.85000002384)
  [2851] = 1,      -- line 2267
  [130113] = 1,    -- line 11729
  [142288] = 1,    -- line 12835
  [979] = 1,       -- line 616
  [1307] = 0.75,   -- line 861
  [342] = 1,       -- line 207
  [981] = 1,       -- line 617
}

-- Catch kinds that swim as a body (the catch track's Sim/Classify.lua kinds). Every other kind (junk,
-- coin, treasure, reagent, other) keeps its item icon. A catch with no kind counts as a fish:
-- swimmers carry no kind yet (Sim/Tank.lua copies itemID, name, quality and icon).
Visuals.FISH_KINDS = { fish = true, trophy = true, quest = true }

-- Bodies by item quality, after wow-assets.md §10's suggested rarity ladder (INFERRED), fish bodies
-- only: Common "Frenzy, Fish"; Uncommon "piranha"; Rare "sharks, hammerhead, ... sea snake"; Epic
-- "mana ray, ... lionfish". The ladder's Legendary entries are visitors, so Legendary reuses Epic.
-- Fishing loot is almost all Common, so variety comes from the itemID spread within a tier.
Visuals.TIERS = {
  [0] = { "smallfish", "frenzy" },
  [1] = { "smallfish", "frenzy" },
  [2] = { "piranha" },
  [3] = { "shark", "hammerhead", "seasnake" },
  [4] = { "manaray", "lionfish" },
  [5] = { "manaray", "lionfish" },
}

-- Explicit bodies for single items, which win over the tiers. Empty: no research document maps item
-- IDs to visuals (docs/research/README.md, C7). Row shape, for the design's body map
-- (docs/design/gdd.md §7) once it is confirmed:
--   [itemID] = { archetype = "frenzy", displayID = 245, scale = 1.4 }  -- displayID and scale optional
--   [itemID] = { icon = true }                                          -- keep the item icon
Visuals.ITEM_OVERRIDES = {}

-- Optional tints for one fish (a variant or a mood), our own values. desaturation (0-1) reaches both
-- back ends; light (an r, g, b colour for PlayerModel:SetLight) and glow (PlayerModel:SetGlow) reach
-- only the PlayerModel back end, because ModelSceneActor has no tint, light or glow method
-- (docs/research/README.md:140).
Visuals.TINTS = {
  ghost = { desaturation = 1 },
  pale = { desaturation = 0.5 },
  ember = { light = { 1, 0.45, 0.3 }, glow = 0.3 },
  frost = { light = { 0.45, 0.65, 1 } },
  gilded = { light = { 1, 0.85, 0.4 }, glow = 0.5 },
}

local SIZE_MIN, SIZE_MAX = 0.5, 2

-- v as a number, or default when it is missing, not a number, or NaN (Lua 5.1's math.min and
-- math.max return the other argument when one is NaN).
local function number(v, default)
  v = tonumber(v)
  if v == nil or v ~= v then return default end
  return v
end

-- Resolve(info) -> look, or nil when no body fits (the caller keeps the item icon).
-- info: a swimmer or catch, all fields optional:
--   itemID   picks the body within a tier and the skin, so a species always looks the same;
--   kind     a catch kind; nil counts as a fish (swimmers carry no kind yet);
--   quality  item quality 0-5 (missing counts as Common), which picks the tier;
--   size     relative size (1 = an ordinary fish of its species, e.g. a rolled grade), which scales
--            the body but never changes it, so species keep their bodies;
--   tint     a Visuals.TINTS name.
-- An ITEM_OVERRIDES row wins over the kind and the tiers.
-- look: { archetype, displayID, scale, extent, cdi, swimAnim, yaw, style, tint }.
function Visuals.Resolve(info)
  local itemID = math.floor(number(info.itemID, 0))
  local o = Visuals.ITEM_OVERRIDES[itemID]
  local name, displayID, spread
  if o then
    if o.icon then return nil end
    name, displayID, spread = o.archetype, o.displayID, itemID
  else
    if info.kind ~= nil and not Visuals.FISH_KINDS[info.kind] then return nil end
    local q = math.max(0, math.min(5, math.floor(number(info.quality, 1))))
    local tier = Visuals.TIERS[q]
    name, spread = tier[itemID % #tier + 1], math.floor(itemID / #tier)
  end
  local a = Visuals.ARCHETYPES[name]
  if not a then return nil end
  displayID = displayID or a.displayIDs[spread % #a.displayIDs + 1]
  local size = math.max(SIZE_MIN, math.min(SIZE_MAX, number(info.size, 1)))
  return { archetype = name, displayID = displayID, scale = a.scale * (o and o.scale or 1) * size,
    extent = a.extent, cdi = Visuals.CDI_SCALE[displayID] or 1, swimAnim = a.swimAnim, yaw = a.yaw,
    style = a.style, tint = Visuals.TINTS[info.tint] }
end

local function positive(v) return type(v) == "number" and v > 0 end
local function unit(v) return v == nil or (type(v) == "number" and v >= 0 and v <= 1) end

-- Check(candidates) -> list of problems (empty when the data is sound). candidates: the
-- ModelCandidates list; every display ID used must be on it.
function Visuals.Check(candidates)
  local known, problems = {}, {}
  for _, c in ipairs(candidates or {}) do known[c.id] = true end
  local function bad(fmt, ...) problems[#problems + 1] = fmt:format(...) end
  local styles = ns.Motion and ns.Motion.STYLES or {}
  local function checkDisplay(where, id)
    if not known[id] then bad("%s: display %s is not in ModelCandidates", where, tostring(id)) end
    if not positive(Visuals.CDI_SCALE[id]) then bad("%s: display %s has no CDI_SCALE", where, tostring(id)) end
  end
  for name, a in pairs(Visuals.ARCHETYPES) do
    if type(a.displayIDs) ~= "table" or #a.displayIDs == 0 then bad("%s: no displayIDs", name) end
    for _, id in ipairs(a.displayIDs or {}) do checkDisplay(name, id) end
    if not positive(a.scale) then bad("%s: scale must be a positive number", name) end
    if not positive(a.extent) then bad("%s: extent must be a positive number", name) end
    if type(a.swimAnim) ~= "number" then bad("%s: swimAnim must be a number", name) end
    if type(a.yaw) ~= "number" then bad("%s: yaw must be a number", name) end
    if not styles[a.style] then bad("%s: style %s is not a Sim/Motion style", name, tostring(a.style)) end
  end
  for q = 0, 5 do
    local tier = Visuals.TIERS[q]
    if type(tier) ~= "table" or #tier == 0 then bad("tier %d: no bodies", q) end
    for _, name in ipairs(tier or {}) do
      if not Visuals.ARCHETYPES[name] then bad("tier %d: unknown body %s", q, tostring(name)) end
    end
  end
  for itemID, o in pairs(Visuals.ITEM_OVERRIDES) do
    local where = "override " .. tostring(itemID)
    if not o.icon then
      if not Visuals.ARCHETYPES[o.archetype] then bad("%s: unknown body %s", where, tostring(o.archetype)) end
      if o.displayID ~= nil then checkDisplay(where, o.displayID) end
      if o.scale ~= nil and not positive(o.scale) then bad("%s: scale must be a positive number", where) end
    end
  end
  for name, t in pairs(Visuals.TINTS) do
    if not unit(t.desaturation) or not unit(t.glow) then bad("tint %s: desaturation and glow must be 0-1", name) end
    if t.light ~= nil and (type(t.light) ~= "table" or #t.light ~= 3) then bad("tint %s: light must be {r, g, b}", name) end
  end
  return problems
end
