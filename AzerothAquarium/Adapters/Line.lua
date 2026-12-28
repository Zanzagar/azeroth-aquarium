-- WoW glue: the fishing row's ears. This file hears what the client says of the pole, the cast, the line, its loot and the player,
-- tells it to the one ns.Line of the session (Sim/Line.lua, whose header is the contract between the two), and sends out what the
-- row says. Implements docs/design/owner-forks.md#decided-line-home-2026-12-25, step 1 ("the words"), by docs/design/
-- fishing-moment.md section 4. It only listens: it calls nothing that is protected or that changes anything, and borrows nothing.
-- Nobody can know a bite, so nothing here is about one.
-- Evidence: stub-verified only (tests/test_line_ears.lua). No fishing has been recorded yet, so each thing this file is not sure of
-- has a way out, and names the probe (docs/design/fishing-moment.md section 11) that will tell.
-- How much may go wrong: with one event of a line missing, told twice, late or secret, the row is right or says less, but for three
-- seconds at most. With more at once it may be wrong, but is right again with the next line whose cast the client tells.
--
-- On ns.bus: LINE_ROW(row or nil), each time the row changes. A row: Sim/Line.lua. UI/LineRow.lua draws it.
-- ns.LineEars (call with a dot):
--   IsLineOut()   whether a line is out now, for all we know. The client is asked too: nobody may have told that it went out, or the row is
--                 off and nobody listens. So a toast is silent, though its fish is in the bag, if the client still names that fish's channel
--   Refresh()     reads settings.line again. Only a plain false switches the row off. Then the client is not listened to, and once it
--                 is on again the row starts from what is true then. The trip's sums go on meanwhile, as the trip panel's do
--   keys          the one way in, and Adapters/LineKeys.lua's alone: function(hasCast, outAt) -> button, reel, reach, sound, as Sim/
--                 Line.lua has them. It is asked each time a row that can name a key is worked out, so before it goes out, at each event
--                 and at each look. hasCast: whether he cast in this session. outAt: when the line that is out went out, or nil. If it
--                 fails, all four are unknown
--   Ask()         asks it now
-- In citations FA/ is ForeverAPI d7ba56e, docs/systems/.
local _, ns = ...
local Env = ns.Env

local LINE = ns.Line.TUNABLE -- what both files need: land, rest, channel, longest, nearEnd and reeled

local LineEars = {}
ns.LineEars = LineEars
ns.RegisterModule("LineEars", LineEars)

-- TUNABLE: numbers that no document gives. Provisional defaults. Those that Sim/Line.lua needs too are its own (ns.Line.TUNABLE).
local TUNABLE = {
  provisional = true,
  look = 1, -- seconds between two looks at what has no event, as Adapters/Catch.lua's WATCH_SECONDS
  spare = 1, -- seconds past its end in which a line's own event may still come. Then it is taken for gone without one
  loots = 8, -- the last loots that a late receipt can belong to: more than can wait for one at a time
}
LineEars.TUNABLE = TUNABLE

-- Which line an event belongs to ---------------------------------------------------------------------------------------
-- The one place that decides it, by the contract at the head of Sim/Line.lua. It asks the client nothing: each event comes
-- with its time and with what the client says of it, so a test can drive it alone. Every fact goes to tell(fact, n, ...).
--
-- count   the number of the newest cast
-- cast    the newest cast { n, at, guid, out = its line was told out, ended = a STOP came before }, or nil once another spell was cast
-- other   whether another spell was cast after it, by which a chest may have been opened
-- brokeAt when he last did what ends a line, since that cast's line went out: another spell, a step, a mob's loot. A line that ends within
--         LINE.reeled of it, by its event or by a look, was not reeled in
-- before  what cast, other and brokeAt were before the last other spell { guid = its name, at, cast, other, brokeAt }, for the client may refuse
--         it, or nil
-- names   whether UnitChannelInfo has ever named a line of ours. From then on its silence means that no line is out
-- open    the line that was told out last and not told gone { n, at, from, ends, over = when its loot or a miss came: it is not out, missed }
-- went    the line that was told gone last { n, at, missed = its miss came: a line has one, untouched = it broke or lasted to its end }
-- loot    the open loot, or nil, and loots, the last ones: { n, at = when it was heard, over = when it closed }

local Lines = {}
Lines.__index = Lines
LineEars.Lines = Lines

function Lines.new(tell) return setmetatable({ tell = tell, count = 0, loots = {} }, Lines) end

local function newCast(self, at, guid)
  self.count, self.other, self.before = self.count + 1, false, nil
  self.cast = { n = self.count, at = at, guid = guid }
  return self.cast
end

-- guid: the client's own name of the cast, if it can be read. The same one again so soon is an event told twice.
function Lines:Sent(at, guid)
  local cast = self.cast
  if cast and guid and guid == cast.guid and at < cast.at + LINE.land then return end
  self.tell("cast", newCast(self, at, guid).n)
end

function Lines:Other(at, guid)
  self.before = guid and { guid = guid, at = at, cast = self.cast, other = self.other, brokeAt = self.brokeAt } or nil
  self.cast, self.other, self.brokeAt = nil, true, at
end

-- The cast of this name failed, so the next channel is none of its. A second press fails too, under a name of its own. Another spell that
-- the client refused ended no line, and all is as it was before.
function Lines:Failed(guid)
  local cast, before = self.cast, self.before
  if guid and before and guid == before.guid then
    self.cast, self.other, self.before = before.cast, before.other, nil
    if self.brokeAt == before.at then self.brokeAt = before.brokeAt end
    return
  end
  if not guid or not cast or guid ~= cast.guid or cast.out then return end
  self.cast = nil
  self.tell("gone", cast.n)
end

-- Nobody reeled in line n, which has gone.
local function broke(self, n)
  local went = self.went
  if went and went.n == n then went.untouched = true end
  self.tell("broke", n)
end

function Lines:Gone(at)
  local open = self.open
  if not open then return end
  self.open, self.went = nil, { n = open.n, at = at, missed = open.missed, untouched = at >= open.ends - LINE.nearEnd }
  self.tell("gone", open.n)
  if self.brokeAt and at <= self.brokeAt + LINE.reeled then broke(self, open.n) end
end

-- A channel began. named, from and ends: whether UnitChannelInfo names one, since when and until when, or nil. isFishing: it names
-- one that is plainly a Fishing cast's. The channel behind our own cast is our line, whatever spell it carries. Returns whether a
-- line went out.
function Lines:Started(at, named, from, ends, isFishing)
  local cast, open = self.cast, self.open
  local isRecent = cast and at <= cast.at + LINE.land
  if not named and (self.names or isRecent and cast.ended) then -- told late, and over already
    self:Gone(at)
    return false
  end
  local isOurs = isRecent and not cast.out
  if open and from and from == open.from then
    if not isOurs then return false end -- told twice
    from, ends = nil, nil -- the client still tells of the old one
  elseif open and isRecent and cast.out and not (from and open.from) then
    return false -- told twice, for all that can be read
  end
  if not isOurs and not isFishing then self.brokeAt = at end
  self:Gone(at) -- a player has one channel at a time
  if isOurs then
    self.brokeAt = nil
  else
    if not isFishing then return false end
    cast = newCast(self, at) -- nobody told of its cast
  end
  cast.out, self.names = true, self.names or named
  self.open = { n = cast.n, at = at, from = from, ends = ends or at + LINE.channel }
  self.tell("out", cast.n, ends)
  return true
end

-- A channel ended. While the client still names one, it was the old line's, behind the START of a new one. isBusy: he runs, rides or swims.
function Lines:Stopped(at, named, isBusy)
  if named then return end
  if isBusy then self.brokeAt = at end
  if not self.open and self.cast then self.cast.ended = true end
  self:Gone(at)
end

-- Once a second, for what nobody told: the end of a line, or its beginning when the client plainly names it. A line whose loot or
-- miss came a while ago, and which the client names on, was not the one that ended. Takes and returns what Started does.
function Lines:Look(at, named, from, ends, isFishing)
  self.names = self.names or isFishing
  local open = self.open
  if open and (self.names and not named or at >= open.ends + TUNABLE.spare) then
    self:Gone(at)
  elseif open and isFishing and not open.from and from and from <= open.at + LINE.land then
    open.from = from -- it could not be read before
  end
  if not isFishing then return false end
  if open and open.over and at >= open.over + TUNABLE.look then
    local loot = self.loots[#self.loots]
    if loot and loot.n == open.n then -- nor was that loot its own
      self:LootOver(at)
      self.loots[#self.loots] = nil
    end
    self:Gone(at)
  elseif open and (not from or from == open.from) or not open and not from and not ends then
    return false
  end
  return self:Started(at, named, from, ends, true)
end

-- What ends every line: no pole, a loading screen, the row switched off.
function Lines:Break(at)
  self.brokeAt = at
  self:Gone(at)
  self.cast = nil
end

-- The number of the line that loot or a miss belongs to now, or nil. A line that had its loot is done. In its first second nobody can
-- have taken anything from a line, so that is of the one before it, but for a second miss, or a click too early behind a line on which nobody had
-- clicked. The last case is a cast whose line was never told out. miss: its kind, or nil for a loot.
local function ownerOf(self, at, miss)
  local open, went, cast, loot = self.open, self.went, self.cast, self.loots[#self.loots]
  local done = loot and loot.n or 0
  local isBefore = went and went.n > done and at <= went.at + LINE.reeled
    and not (miss and (went.missed or miss == "early" and open and went.untouched))
  if open and open.n > done and not (isBefore and at < (open.from or open.at) + LINE.rest) then return open.n end
  if isBefore then return went.n end
  if cast and cast.n > done and not cast.out and at >= cast.at + LINE.land and at <= cast.at + LINE.longest then return cast.n end
  return nil
end

function Lines:LootOver(at)
  local loot = self.loot
  if not loot then return end
  self.loot, loot.over = nil, at
  self.tell("closed", loot.n)
end

-- isFishing: true when the client says that it is fishing loot, false when it plainly comes from elsewhere, nil when nobody can
-- say. The client shows one loot at a time, a line has one, and no fish bites so soon after the last one that a read could be of a
-- new line.
function Lines:Loot(at, isFishing)
  local loots, open = self.loots, self.open
  if isFishing == false then
    self.brokeAt = at
    local n = not open and ownerOf(self, at) -- nobody told of the loot before the line's end
    if n then broke(self, n) end
  end
  if isFishing == false or not isFishing and self.other then return self:LootOver(at) end
  local loot = loots[#loots]
  if not loot or at > loot.at + ns.Catch.SAME_WINDOW_SECONDS then
    local n = ownerOf(self, at)
    if not n then return end
    loot = { n = n, at = at }
    loots[#loots + 1] = loot
    if #loots > TUNABLE.loots then table.remove(loots, 1) end
  end
  if loot == self.loot then return end
  self:LootOver(at)
  self.loot, loot.over = loot, nil
  if open and open.n == loot.n then open.over = at end
  self.tell("loot", loot.n)
end

function Lines:Miss(at, kind)
  local n, open, went = ownerOf(self, at, kind), self.open, self.went
  if not n then return end
  if open and open.n == n then open.over, open.missed = at, true elseif went and went.n == n then went.missed = true end
  self.tell("miss", n, kind)
end

-- A loot window closed in which nobody saw a slot. A fish's would have said so, thus it was an empty mob's. Nobody told of the loot before
-- the line's end.
function Lines:Empty(at)
  local n = not self.open and ownerOf(self, at)
  if n then broke(self, n) end
end

function Lines:Full(words)
  if self.loot then self.tell("full", self.loot.n, words) end
end

-- The number of the line whose loot was open when the client was read at this time, or nil. The read and this file hear the same
-- events, but a loot may be read again behind its closing, and Adapters/Catch.lua may join it to a mob's before it.
function Lines:Of(readAt)
  local best, nearest = nil, ns.Catch.SAME_WINDOW_SECONDS
  for _, loot in ipairs(readAt and self.loots or {}) do
    local wasOpen = readAt >= loot.at and readAt <= (loot.over or readAt)
    local apart = wasOpen and 0 or math.abs(readAt - loot.at)
    if apart <= nearest then best, nearest = loot.n, apart end
  end
  return best
end

-- What the client says ---------------------------------------------------------------------------------------------------

local MAIN_HAND = 16 -- INVSLOT_MAINHAND
local WEAPON, FISHING_POLE = 2, 20 -- what Fishing asks for: SpellEquippedItems of 7620 (Data/FishingSpells.lua)

local line, lines -- the one ns.Line, and the numbers of its lines
local clock = 0 -- the time of the last fact. It never goes back
local isOn = false -- whether the player wants the row
local isAwake = false -- whether everything is listened to: a pole is in the hand, or the row still says something
local pole = false -- whether a pole is in the hand
local busy -- what the line was told of him last: "mounted", "swimming", "running" or nil
local map -- where he was when the page's wish was read last, or nil when nobody knew
local isFighting, isLoading, isRunning = false, false, false -- by the events that begin and end them
local row -- the row that went out last
local hiddenAt -- when the line was told last that something hides the row, or nil when that nothing does
local alarm -- when the timer that counts is due, or nil
local lookAt -- when to look next at what has no event
local hasCast = false -- whether a cast or a line of this session was told
local caughtIn -- the number of the line whose loot the catch came out of that is being told, or nil

-- A value that may be read, else nil: a secret must never be compared or looked up.
local function plain(v)
  if Env.isSecret(v) then return nil end
  return v
end

local function number(v)
  v = plain(v)
  return type(v) == "number" and v or nil
end

-- true, or false when the hand is plainly empty or holds something else, or nil: no answer. FA/Item.md:558-560: the sixth and seventh
-- values are the class and the subclass.
local function hasPole()
  local failures = Env.failures.GetInventoryItemID
  local item = Env.call("GetInventoryItemID", "player", MAIN_HAND)
  local isAnswer = type(Env.resolve("GetInventoryItemID")) == "function" and Env.failures.GetInventoryItemID == failures
  if isAnswer and not Env.isSecret(item) and item == nil then return false end
  item = number(item)
  if not item then return nil end
  local _, _, _, _, _, class, subclass = Env.call("C_Item.GetItemInfoInstant", item)
  class, subclass = number(class), number(subclass)
  if not class or not subclass then return nil end
  return class == WEAPON and subclass == FISHING_POLE
end

-- The player's channel: whether the client names one, since when and until when in seconds, and its spell, each nil when it cannot
-- be read (FA/Unit.md:758-767; P52), and whether the client keeps that spell secret. One whose end has passed is none, and one that began
-- longer ago than a line lasts is no line.
local function channel()
  local name, _, _, from, ends, _, _, spell = Env.call("UnitChannelInfo", "player")
  local now = Env.now()
  from, ends = number(from), number(ends)
  from, ends = from and from / 1000, ends and ends / 1000
  if not Env.isSecret(name) and name == nil or ends and ends <= now then return false end
  local isUnread = Env.isSecret(spell)
  if from and not (from <= now and from > now - LINE.longest) then return true, nil, nil, nil, isUnread end
  if ends and ends > now + LINE.longest then ends = nil end
  return true, from, ends, number(spell), isUnread
end

-- What the open loot is, for Lines:Loot. The client's own word may come late (IsFishingLoot: Adapters/Catch.lua), so a no of it
-- says nothing. Only a source that is no object, a mob say, proves that the loot is not out of the water. P1.
local function isFishing(count)
  if plain(Env.call("IsFishingLoot")) == true then return true end
  for slot = 1, count or 0 do
    local sources = { Env.call("GetLootSourceInfo", slot) } -- guid, quantity, guid, ...
    for i = 1, table.maxn(sources), 2 do
      local kind = Env.guidKind(sources[i])
      if kind and kind ~= "GameObject" then return false end
    end
  end
  return nil
end

-- The facts --------------------------------------------------------------------------------------------------------------

local function tell(fact, ...)
  hasCast = hasCast or fact == "cast" or fact == "out"
  line:Tell(fact, clock, ...)
end

local function hide(why)
  hiddenAt = why and clock
  tell("hidden", why)
end

-- What hides a popup hides the row, but for a dialog and a game window: the loot's own is one. ns.Popups.Blocked() names those two
-- last, so nothing else holds then. As a fight or a loading screen begins it may not know of it yet, so both have a mark here.
-- The dead can cast nothing, so they see none. Nor does whoever may be dead, riding or swimming, or have a line out that nobody told
-- (P52), for all that the client keeps secret.
local function tellHidden()
  local why = ns.Popups.Blocked()
  if why == "combat" then isFighting = false end -- from now on it knows, also when the fight is over
  if why == "dialog" or why == "window" then why = nil end
  if not why then
    local dead = Env.call("UnitIsDeadOrGhost", "player")
    local _, _, _, _, isUnread = channel()
    local isSecret = Env.isSecret(dead) or Env.isSecret(Env.call("IsMounted")) or Env.isSecret(Env.call("IsSwimming"))
      or isUnread and not lines.open
    why = isSecret and "secret" or dead and "dead" or nil
  end
  hide(isLoading and "loading" or why or isFighting and "fight" or nil)
end

-- A jump has no event of its own.
local function isFalling() return plain(Env.call("IsFalling")) == true end

-- Turning on the spot ends no line, and nobody knows whether the client calls it moving: so a line that is out proves that he stands. Else one
-- who jumped does so once he is down.
local function readRunning()
  local moves = plain(Env.call("IsPlayerMoving"))
  if moves == false then isRunning = isRunning and not lines.open and isFalling() elseif moves == true and not lines.open then isRunning = true end
end

-- Each of the three ends a line as it begins. Should the client name its channel all the same, the next look finds it again.
local function tellBusy()
  local how = plain(Env.call("IsMounted")) == true and "mounted" or plain(Env.call("IsSwimming")) == true and "swimming"
    or isRunning and "running" or nil
  if how and how ~= busy then lines:Break(clock) end
  busy = how
  tell("busy", how)
end

-- ns.Living has the Codex, and a page tells of its map alone: once for each stay there, and no species is named
-- (docs/design/fishing-moment.md section 12).
local WISH = {
  species = "A fish new to you may live here.", -- the lists of what lives where are leads (docs/research/forever-fishing.md:13)
  first = "Its own fish, caught here: first star",
  second = "One at Hefty or better: second star", secondOfSeveral = "Each at Hefty or better: second star",
  -- Where the page asks for no fish, or for none any more (ns.Codex.TUNABLE.anyFish)
  any = "Any but a seasonal fish: first star", anySecond = "A Hefty one, not seasonal: second star",
}
-- Only a fish that the page's stars ask for is worth a word: one that nobody found in 150 catches is not asked for any more (K61).
local function wishOf(place)
  local page = ns.Pages.of(place)
  if not page then return nil end
  local view, required = ns.Living.CodexPage(page.id), 0
  for _, fish in ipairs(view.rows) do
    if fish.required and fish.caught == 0 then return WISH.species end
    if fish.required then required = required + 1 end
  end
  if required == 0 then return view.stars == 0 and WISH.any or view.stars == 1 and WISH.anySecond or nil end
  if view.stars == 0 then return WISH.first end
  if view.stars == 1 then return required > 1 and WISH.secondOfSeveral or WISH.second end
  return nil
end

local function tellWish()
  map = number(Env.call("C_Map.GetBestMapForUnit", "player"))
  tell("wish", map and { stay = map, text = wishOf(map) })
end

-- How things stand now. No answer: no pole.
local function readAll()
  pole = hasPole() == true
  if not pole then lines:Break(clock) end
  tell("pole", pole)
  readRunning()
  tellHidden()
  tellBusy()
  tellWish()
end

-- Whether the loot that was open is over, though nobody told: the client shows another's now, or no slot. A first read may list
-- nothing, and Adapters/Catch.lua waits so long for the next one.
local function checkLoot()
  local loot, count = lines.loot, number(Env.call("GetNumLootItems"))
  if not loot then return end
  if isFishing(count) == false or count == 0 and clock > loot.at + ns.Catch.SAME_WINDOW_SECONDS then
    lines:LootOver(clock)
    tell("noReceipt", loot.n)
  end
end

-- As the row begins to listen, when the main hand changes, and behind a loading screen. A Fishing channel that runs already is a line
-- that is out: ns.Line is to hear of "loading" first and of the line then, both at the time it went out, and of the rest after them.
local function begin()
  checkLoot()
  local named, from, ends, spell = channel()
  if ns.FISHING_CASTS[spell] and not lines.open then
    clock = math.max(clock, from or Env.now())
    lines:Break(clock) -- "loading" breaks a cast that waits for its line, so this one gets a number of its own
    hide("loading")
    lines:Started(clock, named, from, ends, true)
  end
  clock = math.max(clock, Env.now())
  readAll()
end

-- A line that is plainly out gets its number here, though nobody told of it.
local function lookForLine()
  local named, from, ends, spell = channel()
  if lines:Look(clock, named, from, ends, pole and ns.FISHING_CASTS[spell]) then isFighting = false end -- as at a START
end

-- Once a second: what has no event, or none that is sure to come.
local function look()
  if hasPole() == false then return readAll() end
  lookForLine()
  checkLoot()
  readRunning()
  tellHidden()
  tellBusy()
  if number(Env.call("C_Map.GetBestMapForUnit", "player")) ~= map then tellWish() end
end

-- What goes out ----------------------------------------------------------------------------------------------------------

local update

-- The rows of Sim/Line.lua that name a key, or would if one were known.
local NAMES_KEY = { cast = true, hint = true, wait = true, turn = true }

local function tellKeys()
  local ok, button, reel, reach, sound = pcall(LineEars.keys, hasCast, lines.open and lines.open.at)
  if not ok then
    ns.Probe.RecordError("LineKeys", button)
    button = nil
  end
  tell("button", button)
  tell("reel", reel)
  tell("reach", reach)
  tell("sound", sound)
end

-- One timer of C_Timer.After counts at a time. It cannot be taken back, so one that an earlier one replaced does nothing.
local arm
function arm()
  local at = line:Until(clock)
  at = at and math.min(at, lookAt) or lookAt
  if alarm and alarm <= at then return end
  local wait = math.max(0, at - Env.now())
  alarm = at
  local failures = Env.failures["C_Timer.After"]
  Env.call("C_Timer.After", wait, ns.Probe.Guard("LineEars:time", function()
    if alarm ~= at then return end
    alarm = nil
    clock = math.max(clock, Env.now(), at)
    if not isAwake then return end
    local isDue = clock >= lookAt
    if isDue then lookAt = clock + TUNABLE.look end
    arm() -- the next one first: a fault in a look must not end them
    if isDue then look() end
    update()
  end))
  if Env.failures["C_Timer.After"] ~= failures then alarm = nil end
end

local ALWAYS = { "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD", "LOADING_SCREEN_ENABLED", "LOADING_SCREEN_DISABLED" }
local AWAKE = { "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "UI_ERROR_MESSAGE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
  "ADDON_RESTRICTION_STATE_CHANGED", "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING", "PLAYER_DEAD" }
local AWAKE_PLAYER = { "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_CHANNEL_START",
  "UNIT_SPELLCAST_CHANNEL_STOP" } -- his own alone

local function listen()
  local should = isOn and (pole or row ~= nil)
  if should == isAwake then return end
  isAwake = should
  local frame = LineEars.frame
  for _, event in ipairs(AWAKE) do
    if should then frame:RegisterEvent(event) else frame:UnregisterEvent(event) end
  end
  for _, event in ipairs(AWAKE_PLAYER) do
    if should then frame:RegisterUnitEvent(event, "player") else frame:UnregisterEvent(event) end
  end
  lookAt = clock + TUNABLE.look
  if not should then isFighting = false end -- nobody will tell of its end
end

-- After each fact, and when the row is due to change by itself.
function update()
  local open = lines.open
  if open and open.over == clock then -- the next look comes when it can tell whether the line goes on, so ask now what would wait
    if hiddenAt ~= clock then tellHidden() end -- but no warning of this moment is to be forgotten
    lookAt = clock + TUNABLE.look
  end
  local now = isOn and line:Row(clock) or nil
  if now and NAMES_KEY[now.state] and LineEars.keys then
    tellKeys()
    now = line:Row(clock)
  end
  if not ns.Line.Same(now, row) then
    row = now
    ns.bus:Emit("LINE_ROW", now)
  end
  listen()
  if isAwake then arm() end
end

-- The events -------------------------------------------------------------------------------------------------------------

local handlers = {}

-- (slot, hasCurrent: what that says no source read here tells, and it is not asked)
function handlers.PLAYER_EQUIPMENT_CHANGED(slot)
  slot = number(slot)
  if not slot or slot == MAIN_HAND then begin() end
end

function handlers.LOADING_SCREEN_ENABLED()
  isLoading = true
  lines:Break(clock)
  hide("loading")
end

-- No loot window outlives a loading screen. The end of "loading" itself has no event: Blocked() may say it a frame longer, and then
-- the next look finds it. If the client never tells LOADING_SCREEN_DISABLED, Blocked() says it until the next loading screen, and nothing shows.
function handlers.LOADING_SCREEN_DISABLED()
  isLoading = false
  handlers.LOOT_CLOSED()
  begin()
end
handlers.PLAYER_ENTERING_WORLD = handlers.LOADING_SCREEN_DISABLED

-- (unit, target, castGUID, spellID): FA/Unit.md:3359-3365. In our captures the START follows at the same moment.
function handlers.UNIT_SPELLCAST_SENT(_, _, guid, spell)
  spell = number(spell)
  if ns.FISHING_CASTS[spell] then
    lines:Sent(clock, plain(guid))
  elseif not ns.FISHING_SPELLS[spell] then -- the recipe window is no cast
    lines:Other(clock, plain(guid))
  end
end

-- (unit, castGUID, spellID): FA/Unit.md:3309-3323
function handlers.UNIT_SPELLCAST_FAILED(_, guid) lines:Failed(plain(guid)) end
handlers.UNIT_SPELLCAST_FAILED_QUIET = handlers.UNIT_SPELLCAST_FAILED

-- (unit, castGUID, spellID). The ID of a channel can differ from its cast's, and may be secret (P52). Nobody can cast in a fight
-- (docs/research/fishing-ui-addons.md section 10), so a line that goes out ends one of whose end nobody told.
function handlers.UNIT_SPELLCAST_CHANNEL_START(_, _, spell)
  local named, from, ends, itsSpell, isUnread = channel()
  if lines:Started(clock, named, from, ends, named and ns.FISHING_CASTS[itsSpell or number(spell)]) then
    isFighting = false
    tellHidden()
  elseif isUnread and not lines.open then
    tellHidden()
  end
end

-- Whether the client itself says so by now or not: the next look asks it. That he lives again only a look finds.
function handlers.PLAYER_DEAD()
  lines:Break(clock)
  hide("dead")
end

-- The line of one who jumps ends in the air. Then nothing shows, as for one who runs, until a look finds him on the ground.
function handlers.UNIT_SPELLCAST_CHANNEL_STOP()
  isRunning = isRunning or isFalling()
  tellBusy()
  if plain(Env.call("UnitIsDeadOrGhost", "player")) == true then handlers.PLAYER_DEAD() end
  lines:Stopped(clock, (channel()), busy ~= nil)
end

-- Which of the two comes, and how often, is P1. A first read can list nothing, a mob's too (fixtures/captures/README.md): then the next
-- one tells whose it is.
function handlers.LOOT_READY()
  local count = number(Env.call("GetNumLootItems"))
  local is = isFishing(count)
  if is or count ~= 0 then lines:Loot(clock, is) end
end
handlers.LOOT_OPENED = handlers.LOOT_READY

-- In our captures a window's last one comes with no slot left, and a first one before it while the slots still stand. The look finds
-- the end that nobody told.
function handlers.LOOT_CLOSED()
  if (number(Env.call("GetNumLootItems")) or 0) ~= 0 then return end
  lines:Empty(clock)
  lines:LootOver(clock)
end

-- (errorType, message): the client's own words, never English ones. That the two misses come this way is P14.
function handlers.UI_ERROR_MESSAGE(_, message)
  message = plain(message)
  if message == nil then return end
  if message == Env.resolve("ERR_FISH_NOT_HOOKED") then
    lines:Miss(clock, "early")
  elseif message == Env.resolve("ERR_FISH_ESCAPED") then
    lines:Miss(clock, "escaped")
  elseif message == Env.resolve("ERR_INV_FULL") then
    lines:Full(message)
  end
end

function handlers.PLAYER_REGEN_DISABLED()
  isFighting = true
  hide(isLoading and "loading" or "fight")
end

function handlers.PLAYER_REGEN_ENABLED()
  isFighting = false
  tellHidden()
end

-- (type, state): it comes before a restriction begins and after one has ended (FA/RestrictedActions.md:70-76). 0 is none.
function handlers.ADDON_RESTRICTION_STATE_CHANGED(_, state)
  if number(state) == 0 then tellHidden() else hide("restricted") end
end

handlers.PLAYER_MOUNT_DISPLAY_CHANGED = tellBusy

function handlers.PLAYER_STARTED_MOVING()
  isRunning = true
  tellBusy()
end

function handlers.PLAYER_STOPPED_MOVING()
  isRunning = isFalling()
  tellBusy()
end

-- The bus ----------------------------------------------------------------------------------------------------------------

local function onBus(event, hear)
  ns.bus:On(event, function(value)
    clock = math.max(clock, Env.now())
    hear(value)
    if isOn and not isAwake then tellHidden() end -- the closing line may show now, and nobody listened
    update()
  end)
end

-- By the read that listed the fish: the window's own time can be a mob's. Adapters/Catch.lua may tell of it inside the very event of
-- that read, before this file hears it.
local function lineOf(catch)
  local readAt = catch.unitAt or catch.windowAt
  if isAwake and readAt == Env.now() then
    clock = math.max(clock, readAt)
    handlers.LOOT_READY()
  end
  return lines:Of(readAt)
end

-- They stay for the whole session, also while the row is off. ns.Living.Start puts its own handler of CATCH_CONFIRMED behind ours,
-- and emits LIVING_CATCH inside it, once for each unit: so each of them is of the catch that was told just before.
function LineEars:OnAddonLoaded()
  line = ns.Line.new()
  lines = Lines.new(tell)
  ns.bus:On("CATCH_CONFIRMED", function(catch) caughtIn = isOn and lineOf(catch) or nil end)
  onBus("LIVING_CATCH", function(result)
    local name = result.name
    if caughtIn and (not name or name == "") then name = Env.itemName(result.caught) end
    if isAwake and not lines.open then lookForLine() end -- the next line may be out already, and this fish is the last one's
    tell("catch", caughtIn, result, name)
    if pole then tellWish() end
  end)
  onBus("CATCH_UNCONFIRMED", function(catch)
    local n = lineOf(catch)
    if n and not (lines.loot and lines.loot.n == n) then tell("noReceipt", n) end -- not while it is open for all we know
  end)
  onBus("LIVING_FISHING", function(isStill)
    if not isStill then tell("lapse") end
  end)
  -- It comes after each cast too, which Adapters/Ticker.lua hears: maybe nobody told that he took the pole, or the client failed then.
  ns.bus:On("LIVING_CHANGED", function()
    if not isOn or pole and isAwake or not hasPole() then return end
    begin()
    update()
  end)
end

function LineEars.IsLineOut()
  local open = lines and lines.open
  if open and not open.over and Env.now() < open.ends then return true end
  local _, from, _, spell = channel()
  return ns.FISHING_CASTS[spell] == true and not (open and from and from == open.from) -- that one is over, though the client names it still
end

function LineEars.Ask()
  clock = math.max(clock, Env.now())
  update()
end

-- settings.line, read each time. A save without it, or a newer addon's, has not switched the row off.
local function isWanted()
  local settings = type(ns.db) == "table" and ns.db.settings
  return not (type(settings) == "table" and settings.line == false)
end

-- Nobody will tell how a line, a loot or a loading screen ends while the row is off, and whether there is a pole is not known then.
-- What came of the lines until now is no news later: ns.Line hears of the loot of a newer one, which is over.
local function switchOff(frame)
  isLoading = false
  lines:Break(clock)
  lines.count = lines.count + 1
  tell("loot", lines.count)
  tell("noReceipt", lines.count)
  pole = false
  tell("pole", nil)
  for _, event in ipairs(ALWAYS) do frame:UnregisterEvent(event) end
end

function LineEars.Refresh()
  local frame, wanted = LineEars.frame, isWanted()
  if not frame or wanted == isOn then return end
  isOn = wanted
  if isOn then
    for _, event in ipairs(ALWAYS) do frame:RegisterEvent(event) end
    begin()
  else
    switchOff(frame)
  end
  update()
end

function LineEars:OnLogin()
  local frame = CreateFrame("Frame")
  self.frame = frame
  frame:SetScript("OnEvent", function(_, event, ...)
    clock = math.max(clock, Env.now())
    handlers[event](...)
    update()
  end)
  LineEars.Refresh()
end
