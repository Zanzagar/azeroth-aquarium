-- What the rest of Azeroth sends to the tank: zones, quests, dungeon bosses and standings, each by its plain ID. Pure.
-- Implements docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01: "visiting zones unlocks themed tank biomes and decor", and
-- "real quests, dungeon clears and reputations unlock rare decor, visitors and themes". The rules are K65 (docs/design/gdd.md:244),
-- docs/design/gdd.md:556-564 and docs/design/keepers-path.md:127 and :135-144 (kp below). None of it is required (gdd.md:564).
--
-- state is any table with newState's fields: rung 7 puts them into the saved `codex` (gdd.md:757).
--   postcards = { [pageID] = true }: the zones of ns.Pages whose postcard the account has. A zone's theme goes by its page's ID
--   relics = { sets = { [map] = true }: the dungeons that were cleared, by instance ID,
--              quests = { [questID] = true }: the quests of ns.Quests that were turned in,
--              standings = { [factionID] = name }: the highest standing with a home city, from Honored on }
-- ctx = { bank = the state of ns.Bank, week = the number of the server week, need = the XP to the next level (ns.KP.need), nil at the
--   last one; and what one function alone reads, as its lines say }
-- zone, quest, encounter and standing are for what has just happened: one call each. They return what it brought:
--   banked       the XP. It is in the bank already, so this is only to be shown. 0 for none
--   postcard     the page's ID
--   relic        the ID of its set in ns.DecorData, a dungeon's or a quest's
--   plaques      a list of keys for ns.Collections.plaque
--   feat         the code of a Feat of Strength
--   decor, trim  the city of ns.Factions whose decor set or chamber trim it is
-- Each but banked is there only for the account's first time, else nil. Giving it is the caller's part. Its parts can still be held in
-- the Data files, without an ID; the save remembers it all the same, for the day they have one. A full bank or a week's allowance
-- that is used up holds back the XP alone.
--   Events.newState()                          -> the state of an account that nothing was sent to
--   Events.zone(state, map, ctx)               The player came to this uiMapID, never nil. ctx.pageOf: a function from a map to its
--       page or nil, in place of ns.Pages.of
--   Events.quest(state, id, ctx)               A character turned it in. ctx.repeatable: whether the client says that it can be
--       repeated; then it banks nothing
--   Events.encounter(state, id, map, ctx)      The player won this fight in the instance `map`. ctx.raid: whether that is a raid;
--       then it brings nothing (kp:138, a later rung)
--   Events.standing(state, faction, name, ctx) A character stands there, by the standing's English name. It may be told again and
--       again. ctx.held: whether he stood there when the addon first saw him; then it banks nothing
--   Events.relicSets(state)                    -> themes, count. themes: { [theme] = true }, which is ctx.relics of ns.Visitors.
--       count: how many dungeons' relic sets the account has, which is ctx.relicSets of ns.Companions
--   Events.repair(state)                       -> notes. It mends the state where it stands and grants nothing. What a lost table held
--       is forgotten, so it can come again
-- The caller answers for ns.readOnly.
local _, ns = ...

local Events = {}
ns.Events = Events

local ipairs, pairs, tostring, type = ipairs, pairs, tostring, type

-- The standings from the first one on that brings something (gdd.md:561).
local RANK = { Honored = 1, Revered = 2, Exalted = 3 }

function Events.newState() return { postcards = {}, relics = { sets = {}, quests = {}, standings = {} } } end

-- A postcard does not wait for the XP: a page that comes with an update has one for a zone that was visited before.
function Events.zone(state, map, ctx)
  local got, page = { banked = ns.Bank.zone(ctx.bank, map) }, (ctx.pageOf or ns.Pages.of)(map)
  if page and not state.postcards[page.id] then
    state.postcards[page.id], got.postcard = true, page.id
  end
  return got
end

-- A Feat of Strength pays no XP (kp:127), so its quest banks nothing even if the client does not call it repeatable.
function Events.quest(state, id, ctx)
  local row, given = ns.Quests[id], state.relics.quests
  local isPaid = not ctx.repeatable and not (row and row.kind == "feat")
  local got = { banked = isPaid and ns.Bank.quest(ctx.bank, ctx.week, ctx.need) or 0 }
  if row and not given[id] then
    given[id] = true
    got.relic, got.plaques, got.feat = row.relic and row.relic.set, row.plaques, row.feat
  end
  return got
end

function Events.encounter(state, id, map, ctx)
  if ctx.raid then return { banked = 0 } end
  local keyOf, row, sets = ns.Encounters.key, ns.Encounters[map], state.relics.sets
  local isLast = row ~= nil and row.final ~= nil and keyOf(id) == keyOf(row.final[1])
  local got = { banked = ns.Bank.kill(ctx.bank, ctx.week, ctx.need, keyOf(id), isLast) }
  if isLast and not sets[map] then
    sets[map], got.relic = true, row.relic.theme
  end
  return got
end

-- Only a home city's standing is remembered here: a faction that an update makes one brings its decor the next time it is told.
function Events.standing(state, faction, name, ctx)
  local got = { banked = ns.Bank.standing(ctx.bank, faction, name, ctx.held) }
  local home, standings = ns.Factions[faction], state.relics.standings
  local before, now = RANK[standings[faction]] or 0, RANK[name] or 0
  if home and not home.held and now > before then
    standings[faction] = name
    if before < RANK.Honored then got.decor = home.city end
    if now == RANK.Exalted then got.trim = home.city end
  end
  return got
end

function Events.relicSets(state)
  local themes, count = {}, 0
  for map in pairs(state.relics.sets) do
    local row = ns.Encounters[map]
    if row and row.relic then themes[row.relic.theme] = true end
    count = count + 1
  end
  return themes, count
end

-- An ID that a save may hold (docs/design/living-barrel.md section 1).
local function isID(key) return type(key) == "number" and key >= 1 and key < 2 ^ 53 and key % 1 == 0 end
local function isPageID(key) return type(key) == "string" and key ~= "" end

-- An entry with a damaged value was given once, so it stays, as the least that it can have been. What stands under no ID goes.
function Events.repair(state)
  local notes = {}
  local function mend(t, field, path, value, now)
    t[field] = value
    notes[#notes + 1] = path .. " was damaged: " .. now
  end
  local function mendTable(t, field, path)
    if type(t[field]) ~= "table" then mend(t, field, path, {}, "now empty") end
  end
  local function mendEntries(t, path, isKey, isValue, least)
    local wrong = {}
    for key, value in pairs(t) do
      if not isKey(key) or not isValue(value) then wrong[#wrong + 1] = key end
    end
    table.sort(wrong, function(a, b) return tostring(a) < tostring(b) end)
    for _, key in ipairs(wrong) do
      local value = isKey(key) and least or nil
      mend(t, key, path .. "." .. tostring(key), value, value and "now " .. tostring(value) or "dropped")
    end
  end
  local function isTrue(value) return value == true end
  local function isRank(value) return RANK[value] ~= nil end

  mendTable(state, "postcards", "codex.postcards")
  mendEntries(state.postcards, "codex.postcards", isPageID, isTrue, true)
  if type(state.relics) ~= "table" then mend(state, "relics", "codex.relics", Events.newState().relics, "now empty") end
  for _, field in ipairs({ "sets", "quests", "standings" }) do
    local path, isStanding = "codex.relics." .. field, field == "standings"
    mendTable(state.relics, field, path)
    mendEntries(state.relics[field], path, isID, isStanding and isRank or isTrue, isStanding and "Honored" or true)
  end
  return notes
end
