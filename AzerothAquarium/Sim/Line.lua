-- The fishing row's state machine: it is told what happened, and knows what the row says at any time. "The words", step 1 of
-- the Line Home: docs/design/owner-forks.md#decided-line-home-2026-12-25, by the table in docs/design/fishing-moment.md
-- section 4. It borrows nothing and knows no client: Adapters/Line.lua and Adapters/LineKeys.lua tell it, UI/LineRow.lua draws.
-- Pure: no clock, every time comes in. Evidence: stub-verified only (tests/test_line.lua). P1, P14 and P52 are open.
-- Nobody can know a bite, so no fact, state or word here is about one.
--
--   Line.new()                -> line
--   line:Tell(fact, at, ...)  something happened at this time, in seconds of the client's clock
--   line:Row(at)              -> what the row shows then, a new table each time, or nil. at: no earlier than the last fact
--   line:Until(at)            -> when Row changes next if nothing more is told, or nil
--   Line.Join(parts)          -> a second line from its parts, all or some of them
--   Line.Same(a, b)           -> whether two rows are the same
--
-- The contract. Every cast has a number n, counted up from 1 in a session, and every fact about a line names it. Adapters/Line.lua
-- tells the facts in the client's order, at times that never go back, with the number they belong to: it alone decides that,
-- because it alone can ask the client. It may tell a fact twice, and one may be missing. Here two rules are enough:
--   1. Only the newest line that has been out counts for the row, the front line. A fact of an older one changes nothing there, but
--      its catch counts for the trip. Loot, a miss or a catch of a newer line shows that it was out, and makes it the front line.
--   2. A line only moves forward: out, gone, missed, loot, closed. A fact of a step that it has reached or passed changes nothing.
-- With one fact missing the others make up for it. With more the row may say less, and is right again from the next line on.
--
-- Facts about a line:
--   cast n, out n ends     a Fishing cast was sent; its line is out, until then. ends: nil when unknown
--   gone n                 it is not out any more
--   broke n                nor did anybody reel it in: he jumped, cast something else, looted a mob. A loot of its own may still come
--   miss n kind            "early" (that was early) or "escaped" (it got away)
--   loot n, closed n       its loot opened, and closed or is empty
--   full n words           the bags have no room for it, in the client's own words, or nil for ours
--   catch n result name    for each unit, a catch result (docs/design/living-barrel.md section 2). n: nil when nobody knows it
--   noReceipt n            nobody will tell what was in the loot that closed
-- How things stand. Each holds until it is told otherwise. nil is "unknown", and then the row says less:
--   pole     true or false: a pole is in the hand, or none is, which breaks a line. While it is unknown nothing shows
--   button   { key = its key's text }, or { none = true, book = the Professions window's key or nil }: Fishing is learned and on no
--            bar for certain
--   reel     how this player reels: { key = the interact key's text } or { mouse = true }. nil: beside another fishing addon, whose
--            users need no button on a bar either
--   reach    whether the interact key reaches the bobber. A line that goes out forgets it, so tell it after
--   sound    false: the game is mute
--   wish     { stay = anything that names this stay, text = the page's wish or nil }
--   hidden   why nothing may show ("fight", "instance", ...), or nil. "loading" means more: it breaks a line, and its end is a stop
--   busy     "mounted", "swimming" or "running", the first that holds, or nil. Each breaks a line as it begins
-- lapse: "while fishing" is over (K46), and so is the trip, as the trip panel's is. The next catch begins another, so tell it once.
-- After a /reload while a line is out tell "loading" first, then the line, both at the time it went out, then all the rest.
--
-- A row: { state, lines = { first, second or nil }, halves, parts, cap, mouse, item, q, closing }
--   state    "cast", "hint", "casting", "wait", "turn", "reeled" (until its loot has closed), "full", "catch", "early", "escaped"
--            or "closing"
--   halves   the one line of a sentence as two, for a plate too small for it
--   parts    a catch's second line: { { kind = "special", "grade", "fate", "glimmer" or "more", text }, ... }
--   cap      the key that does now what the first line says, or nil. mouse = "right": that button does
--   item, q  a catch's picture, as it came out of the water, and its quality; q is nil for a find that is no fish
--   closing  true on the trip's closing line
local _, ns = ...

local Line = {}
ns.Line = Line
Line.__index = Line

-- Every text of this file.
local L = {
  CAST = "Cast",
  HINT = "Fishing is in your Professions window", HINT_KEY = "Press %s and drag it to your bar", HINT_DRAG = "Drag it to your bar",
  CASTING = "Casting",
  REEL = "Reel in", CLICK = "Right-click the bobber", SPLASH = "at the splash", DIPS = "when the bobber dips",
  TURN = "Turn to the bobber",
  FULL = "Inventory is full.", ROOM = "Make room, then take the fish",
  EARLY = "That was early.", WAIT = "Wait for the splash.",
  AWAY = "It got away.", SKILL = "More fishing skill helps.",
  -- What became of a fish at the catch, which stays true, and what is special about it: Sim/Trip.lua's words, private there.
  FATE = { display = "Joined the tank", reserve = "To the Reserve", restock = "Restocked" }, NO_ROOM = "No room: restocked",
  SPECIES = "New species", FIRST = "First for the Living Barrel", LUNKER = "Lunker",
  STARS = { "First star", "Second star", "Third star" },
  GLIMMER = "+%d Glimmer", MORE = "and %d more",
  TRIP = "This trip: ", HOME = "%d home", RESTOCKED = "%d restocked",
}

-- TUNABLE: seconds, provisional defaults. Those with a section number stand in fishing-moment.md, the rest in no document.
local TUNABLE = {
  provisional = true,
  prompt = 10, -- "[3] Cast" stands so long (section 4)
  land = 1.5, -- a cast that brings no line in this time never was: longer than a slow answer of the server
  rest = 1.0, -- "Casting" until the bobber has lain so long (section 4)
  channel = 30, -- a line whose end is not told: the game's own (docs/research/fishing-ui-addons.md section 10)
  longest = 31, -- and no line lasts longer, whatever its end was said to be: a second for two clocks
  nearEnd = 0.5, -- a line that goes so close to its end ran out: two clocks, and the way from the server
  reeled = 2, -- a line that went, until its loot, a miss or full bags: the way from the server (P1, P14). What comes later belongs to no line
  loot = 60, -- a loot whose closing was never told: time to make room for it
  receipt = 1, -- from the loot to the receipt: 0.04 s in fixtures/replay, and time for a slow server
  catch = 3, -- a catch's row (section 4)
  miss = 3, -- a miss's row (section 4, there for "Too early" alone)
  closing = 4, -- the closing line (section 4)
}
Line.TUNABLE = TUNABLE

local max, min = math.max, math.min
local NEVER = -math.huge
local RARE = 3 -- its place in K14's tiers
local OUT, GONE, MISSED, LOOT, CLOSED = 1, 2, 3, 4, 5 -- a line's steps

local function newTrip() return { home = 0, restocked = 0, glimmer = 0 } end

-- front    the front line { n, step, from = when it went out, over = when it has no more to say, words = the instruction that
--          stood as it went, full = the client's words on full bags, or false once room was made, best and name = the best one
--          caught, units = how many }
-- cast     the last cast { n, at }
-- broken   the newest cast before the last break: no line can come of it any more
-- news     the front line's catch or miss on the row { ends, miss, skill }, or nil
-- told     the units that were told, by their number
-- skilled  whether the word on skill was said on this trip
-- clear    since when a pole is in the hand and nothing hides the row
-- trip     { home, restocked, glimmer, owed = something was caught since the last closing line, over = it has lapsed }
-- closing  when the closing line ends, or nil
-- stopped  the newest cast before the player stopped, or nil once a later one has been out
-- wish     { stay, text, prompt = the "Cast" under which it stands, by the time its 10 s begin, shows = when it is seen there }
function Line.new()
  return setmetatable({ front = { n = 0, step = CLOSED, over = NEVER }, cast = { n = 0, at = NEVER }, broken = 0, clear = NEVER, told = {},
    trip = newTrip(), wish = {} }, Line)
end

-- Whether the last cast still waits for its line.
local function isCasting(self, at)
  local cast = self.cast
  return cast.n > self.front.n and cast.n > self.broken and at < cast.at + TUNABLE.land
end

-- When the present 10 s of "Cast" began, or will if nothing more is told.
local function promptFrom(self) return max(self.front.over, self.clear, self.news and self.news.ends or NEVER) end

-- What to do at the bobber, in two halves, and whether the mouse does it. The mouse always can. The interact key is named only
-- when it is known whether it reaches the bobber.
local function instruction(self)
  local mouse = self.reel and (self.reel.mouse or self.reach == nil)
  return { mouse and L.CLICK or L.REEL, self.sound == false and L.DIPS or L.SPLASH }, mouse
end

-- A catch in words -----------------------------------------------------------------------------------------------------

-- The word of a special catch, and its place among them: 1 is best. A Lunker comes before its tier, as in Sim/Trip.lua.
local function special(result)
  local page = result.page
  if result.firsts.species then return 1, L.SPECIES end
  if result.firstLive then return 2, L.FIRST end
  if page and page.to > page.from then return 3, L.STARS[page.to] end
  if result.lunker then return 4, L.LUNKER end
  if result.q and result.q >= RARE then return 5, ns.K.K14.tiers[result.q] end
  return 6, nil
end

-- How good a unit is, to find the best one of a loot: its special word, then the quality, then the grade.
local function worth(result)
  if not result.grade then return 0 end -- no fish
  return (7 - special(result)) * 100 + result.q * 10 + result.grade
end

-- Glimmer is named where the fish was given back for it.
local function partsOf(result, more)
  local parts = {}
  local function add(kind, text)
    if text then parts[#parts + 1] = { kind = kind, text = text } end
  end
  local _, word = special(result)
  add("special", word)
  if word ~= L.LUNKER then add("grade", ns.Resident.GRADES[result.grade]) end -- a Lunker's grade is the same word
  add("fate", result.reason == "full" and L.NO_ROOM or L.FATE[result.action])
  if result.action == "restock" and result.glimmer > 0 then add("glimmer", L.GLIMMER:format(result.glimmer)) end
  if more > 0 then add("more", L.MORE:format(more)) end
  return parts
end

function Line.Join(parts)
  local text = ""
  for i, part in ipairs(parts) do
    text = text .. (i == 1 and "" or part.kind == "glimmer" and ", " or " · ") .. part.text
  end
  return text
end

-- The row --------------------------------------------------------------------------------------------------------------

local function sentence(state, halves)
  return { state = state, lines = { halves[1] .. " " .. halves[2] }, halves = { halves[1], halves[2] } }
end

local function waitRow(self)
  local key = self.reel and self.reel.key
  if key and self.reach == false then return { state = "turn", lines = { L.TURN } } end
  local halves, mouse = instruction(self)
  local row = sentence("wait", halves)
  if mouse then row.mouse = "right" elseif self.reach then row.cap = key end
  return row
end

-- Whether the Professions hint stands in the place of "Cast".
local function isHint(self) return self.button and self.button.none and self.reel end

local function castRow(self)
  local button, wish = self.button or {}, self.wish
  if isHint(self) then return { state = "hint", lines = { L.HINT, button.book and L.HINT_KEY:format(button.book) or L.HINT_DRAG } } end
  return { state = "cast", lines = { L.CAST, wish.prompt == promptFrom(self) and wish.text or nil }, cap = button.key }
end

local function catchRow(front)
  local parts = partsOf(front.best, front.units - 1)
  if not parts[1] then parts = nil end
  return { state = "catch", lines = { front.name, parts and Line.Join(parts) }, parts = parts, item = front.best.caught, q = front.best.q }
end

local function missRow(news)
  if news.miss == "early" then return sentence("early", { L.EARLY, L.WAIT }) end
  return { state = "escaped", lines = { L.AWAY, news.skill and L.SKILL or nil } }
end

-- nil when there is nothing to tell.
local function closingRow(trip)
  local parts, glimmer = {}, trip.glimmer > 0 and L.GLIMMER:format(trip.glimmer) or nil
  if trip.home > 0 then parts[1] = L.HOME:format(trip.home) end
  if trip.restocked > 0 then parts[#parts + 1] = L.RESTOCKED:format(trip.restocked) end
  if not parts[1] then parts, glimmer = { glimmer }, nil end
  return parts[1] and { state = "closing", lines = { L.TRIP .. table.concat(parts, ", "), glimmer }, closing = true }
end

function Line:Row(at)
  if self.hidden or self.pole == nil then return nil end
  local front, news = self.front, self.news
  if news and at < news.ends then return news.miss and missRow(news) or catchRow(front) end
  if self.closing and at < self.closing then return closingRow(self.trip) end
  if not self.pole or self.busy then return nil end
  local isOut = front.step == OUT and at < front.over
  if isCasting(self, at) or isOut and at < front.from + TUNABLE.rest then return { state = "casting", lines = { L.CASTING } } end
  if isOut then return waitRow(self) end
  if at < front.over then
    if front.step == LOOT and front.full then return { state = "full", lines = { front.full, L.ROOM } } end
    return sentence("reeled", front.words)
  end
  return at < promptFrom(self) + TUNABLE.prompt and castRow(self) or nil
end

function Line.Same(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return a == b end
  for k, v in pairs(a) do
    if not Line.Same(v, b[k]) then return false end
  end
  for k in pairs(b) do
    if a[k] == nil then return false end
  end
  return true
end

-- When Row changes next: the first of all the times at which something ends, where it says something else.
function Line:Until(at)
  local row, front, times = self:Row(at), self.front, {}
  local function add(from, seconds)
    if from and from + seconds > at then times[#times + 1] = from + seconds end
  end
  add(self.cast.at, TUNABLE.land)
  add(front.from, TUNABLE.rest)
  add(front.over, 0)
  add(self.news and self.news.ends, 0)
  add(self.closing, 0)
  add(promptFrom(self), TUNABLE.prompt)
  table.sort(times)
  for _, time in ipairs(times) do
    if not Line.Same(row, self:Row(time)) then return time end
  end
  return nil
end

-- The facts ------------------------------------------------------------------------------------------------------------

local HEAR = {} -- fact -> function(self, now, its values)

-- The closing line, behind a catch or a miss that still shows, if there is anything to tell.
local function close(self, now)
  self.closing = closingRow(self.trip) and max(now, self.news and self.news.ends or NEVER) + TUNABLE.closing or nil
  self.trip.owed = false
end

-- The player stops. While a line is out he has not.
local function stop(self, now)
  if self.front.step == OUT and now < self.front.over then return end
  self.stopped = self.cast.n
  if self.trip.owed then close(self, now) end
end

-- Nothing is news any more, and the closing line waits for it no longer.
local function dropNews(self, now)
  self.news, self.closing = nil, self.closing and min(self.closing, now + TUNABLE.closing)
end

-- A newer line than the front one has been out. That ends every row of the last one, and the player fishes again if he cast it
-- after he had stopped.
local function lead(self, now, n, ends)
  self.front = { n = n, step = OUT, from = now, over = min(ends or now + TUNABLE.channel, now + TUNABLE.longest) }
  dropNews(self, now)
  if n > (self.stopped or 0) then self.closing, self.stopped = nil, nil end
end

-- The two rules: moves line n on to this step and returns it, the front line now. nil when the fact changes nothing there.
local function forward(self, now, n, step)
  if n > self.front.n then lead(self, now, n) end
  local front = self.front
  if n < front.n or step <= front.step then return nil end
  front.step, front.words = step, front.words or instruction(self)
  return front
end

function HEAR.cast(self, now, n)
  if n > self.cast.n then self.cast = { n = n, at = now } end
end

function HEAR.out(self, now, n, ends)
  if n <= self.front.n or n <= self.broken then return end
  lead(self, now, n, ends)
  self.reach = nil
end

-- A line that ran out was not reeled in. The end of a line that was never told to be out says only that nobody casts any more: its
-- loot or a miss will tell the rest.
function HEAR.gone(self, now, n)
  if n >= self.cast.n then self.cast = { n = n, at = NEVER } end
  local ends = self.front.over
  local front = n == self.front.n and forward(self, now, n, GONE)
  if front then front.over = now < ends - TUNABLE.nearEnd and now + TUNABLE.reeled or min(now, ends) end
end

-- Nobody reeled it in, so nobody waits for its loot any more. A loot that is open stays open.
function HEAR.broke(self, now, n)
  HEAR.gone(self, now, n)
  local front = self.front
  if n == front.n and front.step == GONE then front.over = min(front.over, now) end
end

-- One click on the bobber ends the line, so there is one miss at most, and none once there was loot. It comes before the closing line.
function HEAR.miss(self, now, n, kind)
  local front = forward(self, now, n, MISSED)
  if not front then return end
  front.over = now
  if self.pole == false then return end
  local away = kind == "escaped"
  self.news = { ends = now + TUNABLE.miss, miss = kind, skill = away and not self.skilled }
  self.skilled = self.skilled or away
  if self.closing and now < self.closing then close(self, now) end
end

function HEAR.loot(self, now, n)
  local front = forward(self, now, n, LOOT)
  if not front then return end
  front.over = now + TUNABLE.loot
  dropNews(self, now)
end

-- Once room was made, nobody can tell a second time from the first one told again.
function HEAR.full(self, now, n, words)
  HEAR.loot(self, now, n)
  local front = self.front
  if n == front.n and front.step == LOOT and front.full == nil then front.full = words or L.FULL end
end

function HEAR.closed(self, now, n)
  HEAR.loot(self, now, n)
  local front = forward(self, now, n, CLOSED)
  if front then front.over = now + TUNABLE.receipt end
end

function HEAR.noReceipt(self, now, n)
  local front = self.front
  if n ~= front.n then return end
  forward(self, now, n, CLOSED)
  front.over = min(front.over, now)
end

local function count(trip, result)
  if result.action == "restock" then
    trip.restocked = trip.restocked + 1
  elseif result.action ~= "log" then
    trip.home = trip.home + 1
  end
  trip.glimmer, trip.owed = trip.glimmer + result.glimmer, true
end

-- The row of a catch. Its loot is open until its closing is told: there may be more in it.
local function show(self, now, n, result, name)
  HEAR.loot(self, now, n)
  local front = self.front
  front.units = (front.units or 0) + 1
  if front.full then front.full = false end -- there was room for it
  if not name or name == "" then return end
  if not front.best or worth(result) > worth(front.best) then front.best, front.name = result, name end
  if self.pole ~= false then self.news = { ends = now + TUNABLE.catch } end
end

function HEAR.catch(self, now, n, result, name)
  if self.told[result.n] then return end
  self.told[result.n] = true
  if self.trip.over then self.trip = newTrip() end
  count(self.trip, result)
  if n and n >= self.front.n then show(self, now, n, result, name) end
  if self.stopped then close(self, now) end
end

function HEAR.lapse(self, now)
  self.trip.over, self.skilled = true, false
  stop(self, now)
end

-- What ends a line that is out, or that the last cast may still bring, whether its end is told or not
-- (docs/research/fishing-ui-addons.md section 10).
local function breakLine(self, now)
  HEAR.broke(self, now, self.front.n)
  self.broken = self.cast.n
end

function HEAR.pole(self, now, held)
  if held == self.pole then return end
  self.pole = held
  if held then self.clear = now end
  if held ~= false then return end
  dropNews(self, now)
  breakLine(self, now)
  stop(self, now)
end

function HEAR.hidden(self, now, why)
  local before = self.hidden
  if why == before then return end
  self.hidden = why
  if not why then self.clear = now end
  if why == "loading" then breakLine(self, now) end
  if before == "loading" then stop(self, now) end
end

function HEAR.busy(self, now, how)
  if how == self.busy then return end
  self.busy = how
  if how then breakLine(self, now) else self.clear = now end
  if how == "mounted" then stop(self, now) end
end

for _, fact in ipairs({ "button", "reel", "reach", "sound" }) do
  HEAR[fact] = function(self, _, value) self[fact] = value end
end

function HEAR.wish(self, _, wish)
  if wish and wish.stay ~= self.wish.stay then self.wish = { stay = wish.stay } end
  self.wish.text = wish and wish.text
end

-- The wish stands under one "Cast" of a stay: the next one that begins, if no other fact comes before it.
local function placeWish(self, now)
  local wish, from = self.wish, promptFrom(self)
  if wish.prompt and wish.shows < now then return end -- it had its "Cast"
  wish.prompt = nil
  wish.shows = max(now, from, self.closing or NEVER, isCasting(self, now) and self.cast.at + TUNABLE.land or NEVER)
  local may = self.pole and not self.hidden and not self.busy and not isHint(self)
  if may and wish.text and wish.shows < from + TUNABLE.prompt then wish.prompt = from end
end

function Line:Tell(fact, at, ...)
  assert(HEAR[fact], fact)(self, at, ...)
  placeWish(self, at)
end
