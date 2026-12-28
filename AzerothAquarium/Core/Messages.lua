-- Messages: the guild messages of R3, from the shapes of Sim/ to the payloads of Core/Wire's types, and back.
-- Implements docs/design/owner-forks.md#decided-social-2026-12-01 (rules: gdd.md:582-593, K67).
-- Evidence: stub-verified only (tests/test_messages.lua).
-- Pure: the server's week and clock come in as arguments. When to send is SocialModel.due's, how is Adapters/Comm's.
--   Builders give type, payload: what Comm:Send takes. Or nil and a reason, for facts no other client would read.
--   profile(facts): Sim/SocialModel's profile { level, tiers, codex, optIn, feats, title, crest }. An opt-in that is
--       off arrives as one that is not there. title and crest are indexes of one byte each (feats.md:486).
--   board(row): Boards.row(state, week). A row's flag is not sent, because its grade says it: 0 is a real trophy item.
--   derbyOpen(derby, data): the derby that Derby.open gave its host. data: a whole number in [0, 2^32) that names the
--       tables a derby's weights come from. It must change with R1's species table and with Rolls.VERSION. A client
--       with another number of its own weighs the same catch differently: it must stay out, and can say why.
--   derbyEntry(catches): one to five of { seq, item, at, w }, as Derby.add takes them. A resend changes nothing.
--   derbyEnd(hash): Derby.hash(derby). It is a control message, which overtakes data (Adapters/Comm), and the other
--       anglers' last batches come in their own time. So compare it again after each batch that arrives later.
--   feed(catch): one catch of Rare or better, { item, w, grade, q }, such as R1's catch result. q: 3 Rare to
--       5 Legendary. It has no seed inputs (gdd.md:605), for which K67's 40 bytes have no room: it is self-reported.
--   read(type, payload, ctx) -> the same facts, or nil and a reason. ctx = { week, now }: the server's week, and its
--       clock in seconds. "derby-open" gives { salt, start, minutes, data }; Derby.open also needs a host, the
--       message's sender, and a route, its channel. "derby-end" gives { hash }.
-- Reasons: Wire's ("type", "payload", "<problem>:<field>"), SocialModel's in the same form, "week" (not begun yet),
--   "minutes" (no derby's length), "over", "start" (too far ahead) and "catch" (nothing our dice could roll).
local _, ns = ...

local Messages = {}
ns.Messages = Messages

local type, ipairs, pairs, floor, huge = type, ipairs, pairs, math.floor, math.huge

-- TUNABLE [T]: no document gives it.
local TUNE = {
  openAheadSec = 86400, -- how long before its start a derby may be announced: it is never saved, so a day is ample
}

local registry -- compiled at the first message
local function validate(kind, payload)
  registry = registry or ns.Wire.newRegistry(ns.Wire.SCHEMAS)
  return registry:Validate(kind, payload)
end

-- What a builder answers: a payload that packs, or nil and the reason.
local function built(kind, payload)
  local ok, why = validate(kind, payload)
  if not ok then return nil, why end
  return kind, payload
end

-- The facts, if Sim/SocialModel would keep them, or nil and its reason. It is asked through its own door, with an empty
-- cache and two names made up for the question, so that its rules have no second copy here.
local function judged(kind, facts)
  local Social = ns.SocialModel
  local ok, why = Social.receive(Social.newState(), "Any-Sender", kind, facts, 0, "Any-Receiver")
  if not ok then return nil, why end
  return facts
end

-- Whether a week with these totals can have these best catches (Sim/Boards.lua): every fish among them was counted, and
-- its species too; every trophy was counted, and none is missing while there is room. An item our catalogue does not
-- know may be a fish or a trophy, but the same in every row, so each way is tried: five items at most.
local function addsUp(row)
  local top, items, rows, trophy = row.top, {}, {}, {}
  for i = 1, #top do
    local id = top[i].item
    if not rows[id] then items[#items + 1], rows[id] = id, 0 end
    rows[id] = rows[id] + 1
    local known = ns.Catalog.byID[id]
    if known then trophy[id] = known.kind == "trophy" elseif top[i].flag == "real" then trophy[id] = true end
  end
  local least = #top < ns.K.K67.board.top and row.trophies or 0
  local function fits(i, fish, species, trophies)
    local id = items[i]
    if not id then
      return trophies <= row.trophies and trophies >= least
        and species <= row.species and row.species <= species + row.fish - fish -- a species more for each other fish
    end
    return trophy[id] ~= true and fits(i + 1, fish + rows[id], species + 1, trophies)
      or trophy[id] ~= false and fits(i + 1, fish, species, trophies + rows[id])
  end
  return fits(1, 0, 0, 0)
end

-- A board that Sim/Boards could have kept, or nil and the reason: SocialModel's rules, and what they leave open.
local function kept(row)
  local ok, why = judged("board", row)
  if not ok then return nil, why end
  local states = {}
  for i, best in ipairs(row.top) do
    -- The weight an item's name states: whole pounds, or none, and then it may be rolled too. A roll weighs something.
    local rolled = best.flag == "rolled"
    local stated = rolled and 0 or best.w
    if rolled and best.w == 0 or stated % 100 ~= 0 or (states[best.item] or stated) ~= stated then
      return nil, "range:top." .. i .. ".w"
    end
    states[best.item] = stated
  end
  if not addsUp(row) then return nil, "range:top" end
  return row
end

-- Whether a fish of this grade can come to quality q (K13, K14): the grade's points, a sheen, Hardy and a matched pair.
local function comesTo(grade, q)
  local K14 = ns.K.K14
  local from, below = K14.tierFrom[q], K14.tierFrom[q + 1] or huge
  for _, sheen in ipairs({ 0, K14.sheen.Opaline, K14.sheen.Gleam, K14.sheen.Ghost }) do
    for _, hardy in ipairs({ 0, K14.hardy }) do
      for _, pair in ipairs({ 0, K14.mythicPair }) do
        local score = (ns.K.K13.points[grade] or K14.lunkerGrade) + sheen + hardy + pair
        if score >= from and score < below then return true end
      end
    end
  end
  return false
end

-- Whether our own dice could give this catch: it may stand on a board as a rolled one, and has a quality of its grade.
local function couldBeRolled(item, w, grade, q)
  return comesTo(grade, q) and judged("board", { week = 0, species = 1, fish = 1, trophies = 1, coins = 0,
    top = { { item = item, w = w, grade = grade, flag = "rolled" } } }) ~= nil
end

-- The derby that an opening is about, or nil and the field that is wrong. Its host and route do not matter here.
local function derbyOf(salt, start, minutes)
  return ns.Derby.open({ host = "Any-Host", salt = salt, start = start, minutes = minutes, route = "GUILD" })
end

-- Rows <-> columns: the wire's letter for each field of a row. A missing part becomes false and a gap between rows
-- stays one, so that Wire refuses the message and no row is lost in silence.
local BEST = { i = "item", w = "w", g = "grade" }
local CATCH = { n = "seq", i = "item", t = "at", w = "w" }

local function toColumns(payload, rows, names)
  for letter, name in pairs(names) do
    local column = {}
    for i, row in pairs(rows) do column[i] = type(row) == "table" and row[name] or false end
    payload[letter] = column
  end
  return payload
end

local function toRows(payload, names)
  local rows = {}
  for i = 1, #payload.i do
    rows[i] = {}
    for letter, name in pairs(names) do rows[i][name] = payload[letter][i] end
  end
  return rows
end

-- The opt-ins, from the lowest bit up. There is no bit library here.
local OPT_INS = { "derby", "feed", "gift", "visit" }

------------------------------------------------------------------------------------------------
-- Sending.

function Messages.profile(facts)
  local ok, why = judged("profile", facts)
  if not ok then return nil, why end
  local bits = 0
  for i, name in ipairs(OPT_INS) do
    if facts.optIn[name] then bits = bits + 2 ^ (i - 1) end
  end
  return built("profile", { l = facts.level, t = facts.tiers, c = facts.codex, o = bits,
    f = facts.feats, w = facts.title, k = facts.crest })
end

function Messages.board(row)
  local ok, why = kept(row)
  if not ok then return nil, why end
  return built("board", toColumns({ n = row.week, s = row.species, f = row.fish, t = row.trophies, c = row.coins },
    row.top, BEST))
end

function Messages.derbyOpen(derby, data)
  local ok, why = derbyOf(derby.salt, derby.start, derby.minutes)
  if not ok then return nil, why end
  return built("derby-open", { s = derby.salt, t = derby.start, m = derby.minutes, d = data })
end

function Messages.derbyEntry(catches) return built("derby-entry", toColumns({}, catches, CATCH)) end

function Messages.derbyEnd(hash) return built("derby-end", { h = hash }) end

function Messages.feed(catch)
  local kind, payload = built("feed", { i = catch.item, w = catch.w, g = catch.grade, q = catch.q })
  if kind and not couldBeRolled(catch.item, catch.w, catch.grade, catch.q) then return nil, "catch" end
  return kind, payload
end

------------------------------------------------------------------------------------------------
-- Receiving: what a payload of the right form says, or why it cannot be true.

local READ = {}

function READ.profile(p)
  local optIn = {}
  for i, name in ipairs(OPT_INS) do
    if floor(p.o / 2 ^ (i - 1)) % 2 == 1 then optIn[name] = true end
  end
  return judged("profile", { level = p.l, tiers = p.t, codex = p.c, optIn = optIn,
    feats = p.f, title = p.w, crest = p.k })
end

function READ.board(p, ctx)
  if p.n > ctx.week then return nil, "week" end
  local top = toRows(p, BEST)
  for i = 1, #top do top[i].flag = top[i].grade == 0 and "real" or "rolled" end
  return kept({ week = p.n, species = p.s, fish = p.f, trophies = p.t, coins = p.c, top = top })
end

READ["derby-open"] = function(p, ctx)
  local derby, why = derbyOf(p.s, p.t, p.m)
  if not derby then return nil, why end
  if ns.Derby.status(derby, ctx.now) == "over" then return nil, "over" end
  if p.t > ctx.now + TUNE.openAheadSec then return nil, "start" end
  return { salt = p.s, start = p.t, minutes = p.m, data = p.d }
end

-- Derby.add judges each catch. Nothing here may depend on our own clock, or two clients would count different catches.
READ["derby-entry"] = function(p) return toRows(p, CATCH) end

READ["derby-end"] = function(p) return { hash = p.h } end

function READ.feed(p)
  if not couldBeRolled(p.i, p.w, p.g, p.q) then return nil, "catch" end
  return { item = p.i, w = p.w, grade = p.g, q = p.q }
end

function Messages.read(kind, payload, ctx)
  local read = READ[kind]
  if not read then return nil, "type" end
  local ok, why = validate(kind, payload)
  if not ok then return nil, why end
  return read(payload, ctx)
end
