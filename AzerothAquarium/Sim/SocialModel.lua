-- SocialModel: what we believe about other players' messages: who we heard, how far to trust it, what still works,
-- and when we may send. Implements docs/design/owner-forks.md#decided-social-fallback-2026-12-01 (rules: gdd.md 6.10).
-- Evidence: stub-verified only (tests/test_social.lua).
-- Pure: time, random streams and our own name come in as arguments. Received data never changes our own collection
-- (gdd.md:608): nothing here takes an aquarium, a wallet or a Codex.
--   newState() -> the saved part: { optIn = {}, cache = { ["First-Last"] = { profile, board, ts } } }
--   receive(state, sender, kind, fields, now, me) -> true, or false and a reason. now: the server's clock, since ts
--       is saved. me: our own "First-Last". Reasons: "sender", "me", "self", "time", or Core/Wire's: "type" (not a
--       kind we keep), "payload", "<problem>:<field>".
--   peer(state, sender) -> a copy of { profile, board, ts }, or nil
--   verdict(shared, recompute) -> "seed-checked" | "struck" | "self-reported"
--   newMode(), note(mode, { route, code, expected }), noReceive(mode) -> "full" | "watch" | "local"; not saved
--   newRates(), due(rates, kind, partner, now, rng) -> may send now, seconds to wait; not saved
--   badge(field) -> "real" | "rolled" | "self-reported"
--   key(name) -> "First-Last", or nil; before(a, b): one order of names on every machine. For Derby and Boards too
--   statedWeight(item) -> the real weight of a trophy item, in hundredths of a pound, or nil. For Boards too
-- The words returned are keys; the text on screen comes from Locales.
local _, ns = ...

local SocialModel = {}
ns.SocialModel = SocialModel

local type, pairs, pcall, error, tonumber, tostring = type, pairs, pcall, error, tonumber, tostring
local byte, find, gsub, match = string.byte, string.find, string.gsub, string.match
local abs, floor, huge, max, min = math.abs, math.floor, math.huge, math.max, math.min

-- TUNABLE [T]: numbers no document gives. All are ceilings that only stop nonsense: an honest message is far below.
local TUNE = {
  codexMax = 999,       -- species in one Codex; the catalogue holds 41 fish today, and a newer version may know more
  indexMax = 255,       -- a worn title or a crest: feats.md:486 gives the title one byte; the crest has no figure
  weekMax = 99999,      -- a server week number (about 2,970 weeks since 1970 today)
  weekCatches = 604800, -- catches in one server week: K66's most, 3 in 3 s, kept up for all seven days
  itemMax = 9999999,    -- an item ID; the client's own are six digits today
  weightMax = 1000000,  -- hundredths of a pound: 10,000 lb, above any species until R1's weight table gives the real top
  nameBytes = 64,       -- a player's name, as Adapters/Comm allows a whisper target
}

-- A whole number of at least lo (0 unless given). Nothing here is ever negative.
local function whole(v, lo) return type(v) == "number" and v == floor(v) and v >= (lo or 0) and v < huge end

-- One key for a player: "First-Last" (gdd.md:602). The client also writes "First Last" (fishing-log-addon.md:421).
-- nil for anything else, a third part included: there are no realm names here. The bytes are listed because %s and %c
-- follow the client's locale, which could refuse a name with an accent.
local function keyOf(name)
  if type(name) ~= "string" or #name > TUNE.nameBytes then return nil end
  local key = gsub(name, " ", "-", 1)
  return find(key, "^[^%z\1-\32\127|%-]+%-[^%z\1-\32\127|%-]+$") and key or nil
end
SocialModel.key = keyOf

------------------------------------------------------------------------------------------------
-- The two kinds of message kept for each player, as Core/Wire field specs, so that one validator checks everything
-- received. Every number has a range, and a message with any bad field is refused whole.

-- A trophy's real weight is the one its name states ("15 Pound Mud Snapper"; the catalogue's names are the enUS dump's),
-- else 0. nil if our catalogue has no such item, or no name for it.
local function statedWeight(itemID)
  local item = ns.Catalog.byID[itemID]
  if not item or not item.name then return nil end
  return (tonumber(match(item.name, "^(%d+) Pound ")) or 0) * 100
end
SocialModel.statedWeight = statedWeight

-- Whether a row of `top` can be true: nil, or the field that cannot. Our own dice make every grade, so a graded row is
-- rolled and never passes for a real-item fact. A real row is a trophy item (gdd.md:578); a rolled one is a fish, or a
-- tournament fish, which may live in the tank too (gdd.md:274). An item our catalogue does not know passes: the
-- sender's may be newer.
local function wrongField(row)
  local real = row.flag == "real"
  if not real and row.flag ~= "rolled" or real ~= (row.grade == 0) then return "flag" end
  local item = ns.Catalog.byID[row.item]
  if not item then return nil end
  if item.kind ~= "trophy" then return (real or item.kind ~= "fish") and "item" or nil end
  local stated = statedWeight(row.item)
  if not stated then return nil end
  if stated > 0 and not real then return "flag" end
  if real and row.w ~= stated then return "w" end
end

-- Whether a board's totals can hold its rows, which are among the week's catches: nil, or the total that cannot. Only
-- what no honest board could say is refused, so a row of an unknown item may be either kind, and a Bloated fish counts
-- as a species of its own (which fish is its parent is R1's table).
local function wrongTotal(p)
  local fish, trophies, species, seen = 0, 0, 0, {}
  for i = 1, #p.top do
    local row = p.top[i]
    local item = ns.Catalog.byID[row.item]
    if row.flag == "real" or item and item.kind == "trophy" then
      trophies = trophies + 1
    elseif item then
      fish = fish + 1
      if not seen[row.item] then seen[row.item], species = true, species + 1 end
    end
  end
  if fish > p.fish or trophies > p.trophies or #p.top > p.fish + p.trophies then return "top" end
  -- Each of the week's other fish adds one species at most.
  if p.species > species + p.fish - fish or p.species == 0 and p.fish > 0 then return "species" end
end

local function schemas()
  local K = ns.K
  local function int(lo, hi, optional) return { type = "int", min = lo, max = hi, required = not optional } end
  local chambers, topTier = K.K26.chambers, 0
  for i = 1, #chambers do topTier = max(topTier, #chambers[i].capacity) end
  local yes = { type = "boolean" }
  return {
    -- What a player says of himself (gdd.md:588; HELLO's growth: K67). Not in the frozen "hello" (Core/Wire.lua:389).
    profile = {
      priority = "data",
      fields = {
        level = int(1, K.K57.levelCap),
        tiers = { type = "list", items = int(0, topTier), minItems = #chambers, maxItems = #chambers, required = true },
        codex = int(0, TUNE.codexMax),
        optIn = { type = "record", fields = { derby = yes, feed = yes, gift = yes, visit = yes }, required = true },
        feats = int(0, 65535, true), -- two bytes (feats.md:486)
        title = int(0, TUNE.indexMax, true), crest = int(0, TUNE.indexMax, true),
      },
      check = function(p)
        for i = 1, #chambers do
          local tier, first = p.tiers[i], chambers[i].startLevel or 0 -- only Brookwater is there from the start
          if tier < first or tier > #chambers[i].capacity then return false, "range:tiers." .. i end
        end
        return true
      end,
    },
    -- A player's week: the four real-item facts, and the best catches, each flagged (gdd.md:578, gdd.md:589).
    board = {
      priority = "data",
      fields = {
        week = int(0, TUNE.weekMax), species = int(0, TUNE.codexMax), fish = int(0, TUNE.weekCatches),
        trophies = int(0, TUNE.weekCatches), coins = int(0, TUNE.weekCatches),
        top = { type = "list", maxItems = K.K67.board.top, required = true, items = { type = "record", fields = {
          item = int(1, TUNE.itemMax), w = int(0, TUNE.weightMax),
          grade = int(0, 7), -- 0: a real trophy item, which has none; 1 Runt to 6 Colossal, 7 Lunker (R1)
          flag = { type = "string", maxLen = 8, required = true }, -- "real" or "rolled"
        } } },
      },
      check = function(p)
        for i = 1, #p.top do
          local wrong = wrongField(p.top[i])
          if wrong then return false, "range:top." .. i .. "." .. wrong end
        end
        local wrong = wrongTotal(p)
        if wrong then return false, "range:" .. wrong end
        return true
      end,
    },
  }
end

local registry -- compiled at the first message, once ns.K is there (the TOC loads Data after Sim)
local function validate(kind, fields)
  registry = registry or ns.Wire.newRegistry(schemas())
  return registry:Validate(kind, fields)
end

------------------------------------------------------------------------------------------------
-- The cache of other players.

function SocialModel.newState() return { optIn = {}, cache = {} } end

-- When a cached player was last heard. A damaged row counts as never.
local function heardAt(entry)
  local ts = type(entry) == "table" and entry.ts
  return whole(ts) and ts or -1
end

-- a before b by their bytes: Lua's < on strings follows the machine's collation.
local function byteLess(a, b)
  for i = 1, min(#a, #b) do
    local x, y = byte(a, i), byte(b, i)
    if x ~= y then return x < y end
  end
  return #a < #b
end
SocialModel.before = byteLess

-- Forget the longest unheard until the cache is within its cap, but never `keep`, who was heard just now. The name
-- settles a tie, so that the same messages always leave the same players.
local function trim(cache, keep)
  local cap, count = ns.K.K44.socialCachePlayers, 0
  for _ in pairs(cache) do count = count + 1 end
  while count > cap do
    local oldest, when
    for name, entry in pairs(cache) do
      if name ~= keep then
        local at = heardAt(entry)
        if not oldest or at < when or (at == when and byteLess(tostring(name), tostring(oldest))) then
          oldest, when = name, at
        end
      end
    end
    cache[oldest] = nil
    count = count - 1
  end
end

function SocialModel.receive(state, sender, kind, fields, now, me)
  local who, self = keyOf(sender), keyOf(me)
  if not who then return false, "sender" end
  if not self then return false, "me" end
  if who == self then return false, "self" end
  if not whole(now) then return false, "time" end
  local ok, why = validate(kind, fields)
  if not ok then return false, why end
  local cache = state.cache
  local entry = type(cache[who]) == "table" and cache[who] or {}
  entry[kind], entry.ts = ns.Util.deepCopy(fields), now
  cache[who] = entry
  trim(cache, who)
  return true
end

function SocialModel.peer(state, sender)
  local who = keyOf(sender)
  local entry = who and state.cache[who]
  if type(entry) ~= "table" then return nil end
  return ns.Util.deepCopy(entry)
end

------------------------------------------------------------------------------------------------
-- The seed-check (gdd.md:605): tamper-evident, never tamper-proof.

local LUNKER = 7 -- R1's grades: 1 Runt to 6 Colossal, 7 Lunker

-- The facts to roll from, with the name in the one form that is hashed (gdd.md:264), or nil if any is missing or odd.
local function soundFacts(f)
  if type(f) ~= "table" then return nil end
  local who = keyOf(f.character)
  if not (who and whole(f.item, 1) and whole(f.time) and whole(f.n) and whole(f.slot)) then return nil end
  if f.map ~= nil and not whole(f.map) then return nil end
  return { character = who, item = f.item, time = f.time, n = f.n, slot = f.slot, map = f.map }
end

-- What a roll came to, if it is all there.
local function isOutcome(r)
  return type(r) == "table" and whole(r.w) and whole(r.grade) and type(r.traits) == "string"
end

-- verdict(shared, recompute) -> "seed-checked", "struck" or "self-reported".
--   shared    = { sender, facts = { character, item, time, n, slot, map }, w, grade, traits, version, data, forced,
--               bred }: the name the message came from, what was rolled from (R1's CatchRoll facts), what came out (w
--               in hundredths of a pound), and what it was rolled under: the roll's version, and that of the tables
--               it reads (species, pages and genes). forced: any local state changed the roll (pity, a skill floor,
--               the camp's floor, the R8 echo).
--   recompute = { roll = function(facts) -> { w, grade, traits }, version, data, lunkers }: our own roll, the
--               versions it holds, and whether it can roll a Lunker.
-- Only a whole claim that our own roll could have made, and did not, is struck. Whatever we cannot check is
-- self-reported, so an honest player is never struck for our gaps. That includes a catch by another character than the
-- sender: one tank serves an account's characters, but it may as well be somebody else's catch.
function SocialModel.verdict(shared, recompute)
  local s, r = shared, recompute
  if type(s) ~= "table" or type(r) ~= "table" or s.forced or s.bred then return "self-reported" end
  if s.version == nil or s.data == nil or s.version ~= r.version or s.data ~= r.data then return "self-reported" end
  local facts = soundFacts(s.facts)
  if not facts or not isOutcome(s) or facts.character ~= keyOf(s.sender) then return "self-reported" end
  if s.grade == LUNKER and not r.lunkers then return "self-reported" end
  local ok, mine = pcall(r.roll, facts)
  if not ok or not isOutcome(mine) then return "self-reported" end
  -- One hundredth either way: the weight curve goes through the platform's pow (Sim/Rolls.lua:35-37).
  if abs(s.w - mine.w) <= 1 and s.grade == mine.grade and s.traits == mine.traits then return "seed-checked" end
  return "struck"
end

------------------------------------------------------------------------------------------------
-- What still works (gdd.md:571, gdd.md:612). For this session only: a login starts full and finds out again.
--   full   everything
--   watch  sending fails: receive only, plus tokens and export strings
--   local  receiving fails too: our own boards and copyable text

local SUCCESS = 0
local PROVES = { GUILD = true, PARTY = true } -- a whisper that fails changes no mode (owner-forks.md:126)
-- Throttled (3 the prefix, 8 the channel; Adapters/Comm sends again after both), lockdown, target offline
-- (forever-api.md:282, curator-addon.md:311): a send that failed for these would work later.
local PROVES_NOTHING = { [3] = true, [8] = true, [11] = true, [12] = true }

local function settle(mode)
  mode.name = not mode.sendFails and "full" or mode.receiveFails and "local" or "watch"
  return mode.name
end

-- newMode() -> { name = "full" | "watch" | "local", ... }
function SocialModel.newMode() return { name = "full", sendFails = false, receiveFails = false } end

-- note(mode, { route, code, expected }) -> the mode's name, after one real send. expected: the route should have
-- worked (GUILD while in a guild, PARTY while grouped).
function SocialModel.note(mode, result)
  local code = result.code
  if result.expected and PROVES[result.route] and type(code) == "number" and not PROVES_NOTHING[code] then
    mode.sendFails = code ~= SUCCESS
  end
  return settle(mode)
end

-- noReceive(mode) -> the mode's name, once receiving is known to fail. noReceive(mode, false) takes it back, for the
-- first message that arrives after all.
function SocialModel.noReceive(mode, fails)
  mode.receiveFails = fails ~= false
  return settle(mode)
end

------------------------------------------------------------------------------------------------
-- When we may send each kind of message (K67). The budget all routes share stays in Adapters/Comm.

-- The kinds K67 rates; true: each partner has a clock of its own.
local RATED = { hello = false, board = false, feed = false, derby = false, visit = true, gift = true }

-- newRates() -> what due() remembers: { nextAt = { [kind or "kind:First-Last"] = time } }. Make one at each login and
-- never save it, or a new login's hello would skip its jitter.
function SocialModel.newRates() return { nextAt = {} } end

-- due(rates, kind, partner, now, rng) -> may send now, seconds to wait. true also starts the next wait, so ask only
-- with a message in hand. now: any clock in seconds that never runs back. partner: a visit's requester or a gift's
-- partner, unused for the rest. rng: a stream in [0, 1), used only for the first hello's jitter.
function SocialModel.due(rates, kind, partner, now, rng)
  local at = rates.nextAt
  if type(at) ~= "table" then error("SocialModel.due: needs the table newRates() makes, not the saved state", 2) end
  if RATED[kind] == nil then error("SocialModel.due: no rate for the kind " .. tostring(kind), 2) end
  local rate, key = ns.K.K67[kind], kind
  if RATED[kind] then
    local who = keyOf(partner)
    if not who then return false, rate.everySec end
    key = kind .. ":" .. who
  end
  if kind == "hello" and not at.hello then
    local lo, hi = rate.jitterSec[1], rate.jitterSec[2]
    at.hello = now + floor(lo + (hi - lo) * rng() + 0.5)
  end
  local wait = (at[key] or now) - now
  if wait > 0 then return false, wait end
  at[key] = now + rate.everySec
  return true, 0
end

------------------------------------------------------------------------------------------------
-- Badges (gdd.md:578, gdd.md:607).

local BADGES = {
  species = "real", fish = "real", trophies = "real", coins = "real", -- the podium's four real-item facts
  w = "rolled", grade = "rolled", top = "rolled",                     -- the addon's own dice; a row of `top` has its flag
}

-- badge(field) -> "real", "rolled" or "self-reported": what a profile or board field rests on. A field nobody has
-- vouched for is the sender's word.
function SocialModel.badge(field) return field ~= nil and BADGES[field] or "self-reported" end
