-- Living Barrel played from the outside: one first session on a fresh install, and one on a save of the evidence build (account
-- schema 4) with six recorded fish. They follow the exit of R1 (docs/design/gdd.md:925; docs/design/milestone-readiness.md:46-59).
-- Only what a client and a player can do drives them: loot events and receipts, casts, the AFK flag, instances, restrictions, clicks on
-- what is on screen, slash commands, and a logout with the next login on what was written. They check what the player then sees, and the
-- save where no window shows it.
-- Evidence tier: stub-verified. How a template looks and what the real client sends only the client can show.
-- The steps of a story share a client and run in their order, so one that fails can take those after it along.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

-- Four fish, the first of them the one of Elwynn's page, and a piece of junk.
local SMALLFISH, SNAPPER, MACKEREL, CATFISH, SKULL = 6291, 6289, 6303, 6308, 6301
local ELWYNN, FISHING = 1429, 7620 -- Fishing's first rank (Data/FishingSpells.lua)
local PAGE = "elwynn" -- its id in the journal (Data/Pages.lua)
local SHEENS = { Opaline = 1, Gleam = 2, Ghost = 4 } -- their bits in the journal (docs/design/living-barrel.md section 1)
local GRADES = { "Runt", "Slight", "Sound", "Hefty", "Prize", "Colossal", "Lunker" } -- docs/design/gdd.md:192, :220
local QUALITIES = { "Common", "Uncommon", "Rare", "Epic", "Legendary" } -- gdd.md:193
local START, NOW = 1000, 1795000000 -- GetTime and the server's time at the first login. They go on together through every reload

-- The client -----------------------------------------------------------------------------------------------------------

-- A value that the client keeps secret. An addon may hand it on, and nothing else.
local function never() error("a secret value was used", 2) end
local SECRET = setmetatable({}, { __index = never, __newindex = never, __call = never, __concat = never, __eq = never, __lt = never,
  __le = never, __add = never, __sub = never, __mul = never, __div = never, __mod = never, __unm = never, __tostring = never })

-- A saved variable as the text the client writes and reads again. It would lose anything but these four kinds.
local function written(value)
  local kind = type(value)
  if kind == "table" then
    local parts = {}
    for k, v in pairs(value) do parts[#parts + 1] = "[" .. written(k) .. "]=" .. written(v) end
    return "{" .. table.concat(parts, ",") .. "}"
  end
  if kind == "string" then return ("%q"):format(value) end
  if kind == "number" then return ("%.17g"):format(value) end
  if kind == "boolean" then return tostring(value) end
  error("the client cannot save a " .. kind)
end

-- Whether the one stands exactly where the other does.
local function fills(widget, other)
  local at = widget.__points[1]
  return widget:GetNumPoints() == 1 and at[1] == "ALL" and at[2] == other
end

-- A catch in the capture is noted as soon as it is there: at the login, and after each event and each wait.
local function notes(c)
  for _, row in ipairs(c.db.capture.catches) do c.written[row] = c.written[row] or c.ns.Util.deepCopy(row) end
end

-- A login. opts:
--   name   the character's made-up last name. It goes into the rolls (docs/design/gdd.md:264), so it decides what bites
--   saved  { [saved variable] = its text }, or nil on a fresh install
--   from   the session before this one, whose clock and catches go on
-- c.st is what the client answers from now on: afk, inside (an instance) and fighting. c.caught counts the bites since c.began.
local function login(opts)
  local env, ctl = W.new()
  local from = opts.from or {}
  local c = { env = env, ctl = ctl, st = { afk = false, inside = false, fighting = false }, strings = {}, frames = {}, drawn = {}, facts = {}, written = {},
    mouse = { 0, 0 }, name = opts.name, casts = from.casts or 0, caught = from.caught or 0, who = from.who, owed = 0, began = START }
  ctl.clock, ctl.zone.map = from.ctl and from.ctl.clock + 4 or START, ELWYNN
  local function serverTime() return NOW + math.floor(ctl.clock - START) end
  ctl.api("GetServerTime", serverTime)
  ctl.api("GetTime", function() return math.floor(ctl.clock * 2 ^ 20 + 0.5) / 2 ^ 20 end) -- so that a second is a second, whenever it begins
  ctl.api("C_DateAndTime.GetSecondsUntilDailyReset", function() return 43200 - math.floor(ctl.clock - START) end)
  env.time = function(day) return day and os.time(day) or serverTime() end
  env.issecretvalue = function(value) return rawequal(value, SECRET) end
  -- Fishing 1/75, as GetProfessions and GetProfessionInfo give it (tests/test_probe.lua).
  ctl.professions = { indices = { nil, nil, nil, 4, nil }, info = { [4] = { "Fishing", 136245, 1, 75, 1, 50, 356, 0, nil, nil, "Fishing" } } }
  ctl.api("UnitFullName", function() return "Tester", opts.name end)
  ctl.api("UnitClass", function() return "Mage", "MAGE", 8 end)
  ctl.api("UnitRace", function() return "Gnome", "Gnome", 7 end)
  ctl.api("UnitIsAFK", function(unit) return unit == "player" and c.st.afk end)
  ctl.api("IsInInstance", function() return c.st.inside, c.st.inside and "party" or "none" end)
  ctl.api("InCombatLockdown", function() return c.st.fighting end)
  ctl.api("GetCursorPosition", function() return c.mouse[1], c.mouse[2] end)
  -- The stub client does not have Blizzard's scroll list. The list of residents and the trip panel then make their own, of the same rows.
  -- tests/test_roster.lua and tests/test_tripsummary.lua have them in Blizzard's.
  ctl.api("C_XMLUtil.GetTemplateInfo", function(name) if name ~= "WowScrollBoxList" then return {} end end)
  -- Nor does it give the limits of the popups' edit box, which the client makes before any addon loads.
  env.StaticPopupDialogs.TEST_EARLIER = { text = "Earlier", button1 = "OK" }
  local box = env.StaticPopup_Show("TEST_EARLIER").EditBox
  env.StaticPopup_Hide("TEST_EARLIER")
  for _, limit in ipairs({ "MaxBytes", "MaxLetters" }) do
    local most = 0
    rawset(box, "Get" .. limit, function() return most end)
    rawset(box, "Set" .. limit, function(_, n) most = n end)
  end
  local create = env.CreateFrame
  env.CreateFrame = function(ftype, ...)
    local frame = create(ftype, ...)
    c.frames[#c.frames + 1] = frame
    rawset(frame, "ours", true)
    if ftype == "Slider" then
      rawset(frame, "knob", W.newWidget("Texture", nil, frame)) -- the stub records SetThumbTexture and answers nothing
      rawset(frame, "GetThumbTexture", function() return frame.knob end)
    end
    local makeString, setScript, listed = frame.CreateFontString, frame.SetScript, false
    rawset(frame, "CreateFontString", function(...)
      local text = makeString(...)
      c.strings[#c.strings + 1] = text
      return rawset(text, "ours", true)
    end)
    rawset(frame, "SetScript", function(self, script, fn)
      if script == "OnUpdate" and not listed then listed, c.drawn[#c.drawn + 1] = true, self end
      return setScript(self, script, fn)
    end)
    return frame
  end
  local saved = {}
  for name, text in pairs(opts.saved or {}) do saved[name] = assert(loadstring("return " .. text))() end
  c.ns = W.boot(env, saved)
  ctl.fire("PLAYER_ENTERING_WORLD", opts.from == nil, opts.from ~= nil) -- isInitialLogin, isReloadingUi
  T.deepEq(ctl.printed, {}, "a login says nothing in the chat")
  c.db, c.win, c.bar = env.AzerothAquariumDB, c.ns.TankWindow, c.ns.TankBar
  for _, frame in ipairs(c.frames) do
    if rawget(frame, "__parent") == c.win.layer and frame:GetScript("OnMouseDown") then c.water = frame end
  end
  -- The stub lays nothing out. The fish layer fills the window's well, and what feels the mouse fills that layer. So one size and one corner,
  -- where the mouse counts from, hold for both.
  T.truthy(fills(c.win.layer, c.win.well) and fills(c.water, c.win.layer), "the water fills the well")
  c.win.layer:SetSize(400, 300)
  for method, answer in pairs({ GetLeft = 0, GetBottom = 0, GetEffectiveScale = 1 }) do
    rawset(c.water, method, function() return answer end)
  end
  notes(c)
  return c
end

-- What may change ------------------------------------------------------------------------------------------------------

-- A copy of the tank's own tables, as the save has them now.
local TABLES = { "seed", "clock", "wallet", "keeper", "counts", "pity", "rested", "kinship", "aquarium", "codex", "logs",
  "orders", "food", "stall", "feats", "settings" }
local function saved(c)
  local tables = { character = c.ns.Util.deepCopy(c.env.AzerothAquariumCharDB) }
  for _, name in ipairs(TABLES) do tables[name] = c.ns.Util.deepCopy(c.db[name]) end
  return tables
end

-- The capture's evidence only grows. No list of it comes to its limit here, where the oldest rows would go.
local EVIDENCE = { "catches", "windows", "events", "afk" }
local function captured(c)
  local lists = {}
  for _, name in ipairs(EVIDENCE) do lists[name] = { unpack(c.db.capture[name]) } end
  return lists
end
local function keeps(c, lists)
  for _, name in ipairs(EVIDENCE) do
    for i, row in ipairs(lists[name]) do T.truthy(c.db.capture[name][i] == row, "the capture still has " .. name .. " " .. i) end
  end
  notes(c)
end

-- A catch in it stays as it was written, whatever came after it, but for its item, once the client has told what it had not known (Capture/Probe.lua).
local function asWritten(c)
  for i, row in ipairs(c.db.capture.catches) do
    local as, told = c.written[row], c.ctl.items[row.itemID]
    if as.itemInfoPending and told and row.itemInfo then
      T.deepEq({ row.itemInfo.name, row.itemInfo.quality }, { told.info[1], told.info[3] }, "what the client told of catch " .. i)
      as.itemInfoPending, as.itemInfo = nil, c.ns.Util.deepCopy(row.itemInfo)
    end
    T.deepEq(row, as, "catch " .. i .. " in the capture")
  end
end

-- Whatever the player does and the client tells goes through here: a click, a command, a cast, a bite, a portal. writes(save, now, is) turns the
-- save from before it into the one that must be there after it, and without writes that is the same one. now: the played second. is: the save
-- after it. Only a command (asked) is answered in the chat.
local function acts(c, act, writes, asked)
  local before, lists, lines = saved(c), captured(c), #c.ctl.printed
  act()
  local after = saved(c)
  if writes then writes(before, before.clock.played, after) end
  T.deepEq(after, before, "what it writes")
  keeps(c, lists)
  T.truthy(asked or #c.ctl.printed == lines, "it says nothing in the chat")
end

-- What the fish have made and nobody has taken, in the units of a fish's acc (docs/design/living-barrel.md section 1).
local function made(tables)
  local sum = tables.aquarium.chambers.brook.floor * 3600000
  for _, r in pairs(tables.aquarium.residents) do sum = sum + r.acc end
  return sum
end
-- The seconds of rested time left (the same).
local function restedLeft(tables) return 36 * tables.rested.centiHours - tables.rested.sec end

-- A fish is hungry when its meal is over, and sulks an hour later (docs/design/gdd.md:180-181, K1, K2).
local function isHungry(r, now) return now >= r.fedUntil end
local function sulks(r, now) return now >= r.fedUntil + 3600 end

-- What each fish on display makes in the second that begins now, and its mood in it, all by docs/design/gdd.md: :185 and :186 (its tier and its
-- quality, K6, K7), :181-182 (its mood), :189 (Kinship, K10), :211 (rested time, K32) and :225 (while fishing, K46). An Epic fish on display
-- adds a twentieth to the others (K7). left: the seconds of rested time. Only its gene for Bounty (:187) is the module's word, and its test's.
local TIER, WORTH = { 30, 45, 70, 100, 130 }, { 1, 1.2, 1.45, 1.75, 2.2 }
local SHARE = { content = 1, making = 0.5, peckish = 0.5, sulking = 0 }
local function works(c, tables, now, left)
  local fishedAt, residents, near, kin, epics, out = tables.clock.fishedAt, tables.aquarium.residents, 0, {}, 0, {}
  local isFishing = fishedAt ~= nil and now - fishedAt < 300
  for _, one in ipairs(tables.kinship) do
    if isFishing and now - one.at < 1800 then near, kin[one.item] = near + 1, (kin[one.item] or 0) + 1 end
  end
  for _, r in pairs(residents) do if r.at == "brook" and r.q >= 4 then epics = epics + 1 end end
  for id, r in pairs(residents) do
    if r.at == "brook" then
      local key = r.item .. ":" .. r.traits
      c.facts[key] = c.facts[key] or c.ns.Resident.facts(r)
      local mood = sulks(r, now) and "sulking" or isHungry(r, now) and "peckish" or now < r.makeUntil and "making" or "content"
      local own = TIER[c.facts[key].tier] * WORTH[r.q] * c.facts[key].yield
      local bonus = 1 + (math.min(0.15, 0.03 * near) + math.min(0.25, 0.05 * (kin[r.item] or 0)))
      bonus = bonus * (isFishing and left > 0 and 1.5 or 1) * (1 + 0.05 * (r.q >= 4 and epics - 1 or epics))
      out[id] = { mood = mood, perHour = own * SHARE[mood] * bonus }
    end
  end
  return out, isFishing
end

-- What time by itself changes between two copies of the save, second by second: the played clock, care for each fish that does not sulk
-- (gdd.md:184, K5), what the fish make, and rested time while the player fishes. A second that a pause holds back brings nothing. Under
-- /aquarium fast one plays 20 and pays for one (docs/design/living-barrel.md section 6). seconds: how many went by. While
-- nothing holds the tank back none may be missing for good. c.owed: those that went by since the login or the last pause and have not been played.
-- Less than one waits for the next tick, and less than one was cut off when the tank began to run. Of an absence the stories say it themselves.
local function ages(c, was, is, seconds)
  local speed = c.ns.Living.View().fast and 20 or 1
  local passed = (is.clock.played - was.clock.played) / speed
  T.truthy(passed >= 0 and passed % 1 == 0 and passed <= math.ceil(seconds), "whole seconds, and no more than went by")
  local isHeld = c.st.inside or c.st.fighting or c.win:IsWatching()
  if isHeld then T.eq(passed, 0, "nothing passes in a pause") end
  c.owed = (isHeld or c.ns.Away.IsAway()) and 0 or math.max(0, c.owed + seconds - passed)
  T.truthy(c.owed < 2, "every second passes")
  local left, sum, each = restedLeft(was), made(was), {}
  for i = 0, passed - 1 do
    local fish, isFishing = works(c, was, was.clock.played + i * speed, left)
    for id, one in pairs(fish) do
      local r, units = was.aquarium.residents[id], math.floor(one.perHour * 1000 + 0.5) -- living-barrel.md section 1, `acc`
      each[id], sum = (each[id] or 0) + units, sum + units
      if one.mood ~= "sulking" then r.careSec = r.careSec + speed end
    end
    if isFishing and left > 0 then left = left - 1 end
  end
  T.eq(restedLeft(is), left, "the rested time that is left")
  T.eq(made(is), sum, "what the fish have made")
  for id, units in pairs(each) do -- each Glimmer leaves it as a mote of its own, for the floor has room here
    local r = was.aquarium.residents[id]
    r.acc = (r.acc + units) % 3600000
  end
  for i, row in ipairs(was.logs.clock) do T.eq(is.logs.clock[i], row, "the log of the pauses") end
  was.clock.played, was.clock.fastSec = is.clock.played, was.clock.fastSec + passed * (speed - 1)
  was.aquarium.chambers.brook.floor, was.rested, was.logs.clock = is.aquarium.chambers.brook.floor, is.rested, is.logs.clock
  T.deepEq(is, was, "what time leaves alone")
end

local function noErrors(c)
  T.deepEq(c.ctl.errors, {})
  T.deepEq(c.ns.Env.failures, {}, "a call that the client refused")
  T.deepEq(c.db.capture.errors, {})
end

-- The session ends: the addon hears of it, and the client writes the variables that the TOC names, and no others. What the addon does after that
-- comes too late.
local function quits(c)
  asWritten(c)
  local left = { texts = {}, evidence = c.ns.Util.deepCopy(captured(c)) }
  c.ctl.fire("PLAYER_LOGOUT")
  T.eq(c.db.clock.lastLogout, c.env.GetServerTime())
  noErrors(c)
  for _, line in ipairs({ "SavedVariables", "SavedVariablesPerCharacter" }) do
    for name in (c.ctl.toc[line] or ""):gmatch("[%w_]+") do left.texts[name] = written(rawget(c.env, name)) end
  end
  return left
end

-- The player leaves, if he has not yet, and comes back 4 seconds later on what the client wrote.
local function reload(c, left)
  left = left or quits(c)
  local again = login({ name = c.name, saved = left.texts, from = c })
  local function sound(schema) return { created = false, from = schema, to = schema, applied = {}, future = false, notes = {} } end
  T.deepEq({ again.ns.dbReport, again.ns.charDBReport }, { sound(7), sound(3) }, "nothing to migrate and nothing to mend")
  for _, name in ipairs(EVIDENCE) do
    for i, row in ipairs(left.evidence[name]) do T.deepEq(again.db.capture[name][i], row, name .. " " .. i) end
  end
  return again
end

-- The seconds go by. After each the client draws: every frame on screen that asked for it has its OnUpdate. The chat has one thing to say by
-- itself (docs/design/gdd.md:326), and c.asked holds while a command of the evidence build has yet to give its answer.
local HUNGRY = "|cff33ccffAzeroth Aquarium|r: A fish is getting hungry. Feed all is free."
local function pass(c, seconds)
  local was, lists, whole, lines = saved(c), captured(c), seconds, #c.ctl.printed
  while seconds > 1e-6 do
    local step = math.min(1, seconds)
    seconds = seconds - step
    c.ctl.advance(step)
    for i = 1, #c.drawn do
      local frame = c.drawn[i]
      local run = frame:GetScript("OnUpdate")
      if run and frame:IsVisible() then run(frame, step) end
    end
  end
  ages(c, was, saved(c), whole)
  keeps(c, lists)
  for i = lines + 1, #c.ctl.printed do T.truthy(c.asked or c.ctl.printed[i] == HUNGRY, c.ctl.printed[i]) end
end
local function minutes(c) return (c.ctl.clock - c.began) / 60 end

-- Lets time pass, step seconds at once, until done() says so. It must within so many seconds.
local function wait(c, within, step, done)
  local till = c.ctl.clock + within
  while not done() do
    T.truthy(c.ctl.clock < till, "in time")
    pass(c, step)
  end
end

-- A fight, and a way through a portal: there the client closes every window itself, and a dungeon turns on the Map restriction until the
-- player leaves (docs/research/instance-signals.md section 1.1).
local MAP, COMBAT, ACTIVE = 4, 0, 2 -- Enum.AddOnRestrictionType and Enum.AddOnRestrictionState
local function restrict(c, kind, on) c.ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", kind, on and ACTIVE or 0) end
local function fight(c, on)
  acts(c, function()
    c.st.fighting = false -- the event of a fight's begin comes before InCombatLockdown says so (tests/test_keepwatch.lua)
    c.ctl.fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
    c.st.fighting = on
    restrict(c, COMBAT, on)
  end)
end
local function cross(c, inside)
  acts(c, function()
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    c.st.inside = inside
    for _, name in ipairs(c.env.UISpecialFrames) do c.env[name]:Hide() end
    restrict(c, MAP, inside)
    c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
  end)
end

local function afk(c, on)
  acts(c, function()
    c.st.afk = on
    c.ctl.fire("PLAYER_FLAGS_CHANGED", "player")
  end)
end
local function moves(c) acts(c, function() c.ctl.fire("PLAYER_STARTED_MOVING") end) end

-- Fishing --------------------------------------------------------------------------------------------------------------

local function cast(c)
  c.casts = c.casts + 1
  acts(c, function()
    c.ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-" .. c.casts, FISHING)
    c.ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, SECRET) -- as the client has it (docs/research/forever-api.md:66)
  end, function(save, now) save.clock.fishedAt = now end)
end

-- Where a bite leaves its one mark: the account's count, the log of catches and the capture's evidence.
local function marks(c) return { c.db.counts.live, #c.db.logs.catchLog, #c.db.capture.catches } end

-- What the journal has of the species and its page after one more live fish of it (docs/design/living-barrel.md section 1, `codex`). sheen: the
-- bit of the one it shows, or 0. Elwynn's page asks for this fish alone, and for a Hefty one for its second star (docs/design/gdd.md:191, K12).
local function records(was, fish, sheen, map, ts)
  local one = was.species[SMALLFISH] or { n = 0, live = 0, best = { w = 0, grade = 0, q = 0 }, grades = 0, sheens = 0 }
  one.first = one.first or { map = map, ts = ts, who = fish.origin and fish.origin.who }
  one.n, one.live, one.paid = one.n + 1, one.live + 1, true
  for _, name in ipairs({ "w", "grade", "q" }) do one.best[name] = math.max(one.best[name], fish[name]) end
  for field, bit in pairs({ grades = 2 ^ (fish.grade - 1), sheens = sheen }) do
    if bit > 0 and math.floor(one[field] / bit) % 2 == 0 then one[field] = one[field] + bit end
  end
  local page = was.pages[PAGE] or { stars = 0, seen = {}, best = {} }
  page.seen[SMALLFISH] = math.max(page.seen[SMALLFISH] or 0, fish.grade)
  page.best[SMALLFISH] = math.max(page.best[SMALLFISH] or 0, fish.w)
  page.stars = page.seen[SMALLFISH] >= 4 and 2 or 1
  local place = was.maps[map] or { n = 0, live = 0, lunkers = 0, plain = { n = 0, live = 0, lunkers = 0 } }
  for _, tally in ipairs({ place, place.plain }) do tally.n, tally.live = tally.n + 1, tally.live + 1 end
  was.species[SMALLFISH], was.pages[PAGE], was.maps[map] = one, page, place
end

-- Where a fish goes, by the Keep rule (docs/design/gdd.md:222, K43; the first live one of a recorded kind counts as a first one too:
-- docs/design/living-barrel.md section 6). was: the save before it.
local function goesTo(was, fish, sheen)
  local aq, known = was.aquarium, was.codex.species[SMALLFISH] or { live = 0, grades = 0, sheens = 0 }
  local free = { brook = 2 + 2 * aq.chambers.brook.level, reserve = aq.reserve.slots }
  for _, r in pairs(aq.residents) do free[r.at] = free[r.at] - 1 end
  local function isNew(mask, bit) return bit > 0 and math.floor(mask / bit) % 2 == 0 end
  local stays = known.live == 0 or fish.grade >= 4 and isNew(known.grades, 2 ^ (fish.grade - 1))
    or isNew(known.sheens, sheen) or fish.q >= 3 or fish.grade == 7
  if free.brook > 0 then return "display" end
  return stays and free.reserve > 0 and "reserve" or "restock"
end

-- What the catch writes. The roll itself is the log's word, and countsOnce() compares it with the fish.
local function brings(c, was, now, is)
  if is.counts.live > was.counts.live then
    local aq, n, row = was.aquarium, was.counts.live + 1, {}
    for part in (is.logs.catchLog[#is.logs.catchLog] .. ";"):gmatch("([^;]*);") do row[#row + 1] = part end
    local fish = { grade = tonumber(row[5]), w = tonumber(row[6]), q = tonumber(row[7]) }
    local new, sheen, at = is.aquarium.residents[aq.nextId], 0, c.env.GetServerTime()
    if new then
      local view = c.ns.Living.View()
      for _, list in ipairs({ view.display, view.reserve.rows }) do
        for _, one in ipairs(list) do if one.id == aq.nextId then sheen = SHEENS[one.sheen] or 0 end end
      end
      fish.origin = new.origin
    end
    local place = goesTo(was, fish, sheen)
    local isKept, isShown = place ~= "restock", place == "display"
    was.counts.live, was.clock.fishedAt = n, now
    was.logs.catchLog[#was.logs.catchLog + 1] = ("%d;%d;fish;%d;%d;%d;%d;%s;%d"):format(n, at, SMALLFISH, fish.grade, fish.w, fish.q, place, ELWYNN)
    if isKept then
      T.truthy(new, "the Keep rule keeps it")
      c.who = c.who or new.origin.who
      T.truthy(c.who > 0 and new.origin.who == c.who, "one and the same kind of character caught them all")
      -- Its flag 4 says that a guarantee made it: here the first sheen by the twelfth catch.
      T.deepEq(new, { item = SMALLFISH, at = isShown and "brook" or "reserve", grade = fish.grade, w = fish.w, q = fish.q, traits = new.traits,
        stage = 3, careSec = 0, fedUntil = isShown and now + 1200 or 0, makeUntil = 0, acc = 0,
        flags = n == 12 and not was.pity.firstSheen and 4 or 0, origin = { map = ELWYNN, ts = at, n = n, who = c.who } }, "a new fish")
      aq.residents[aq.nextId], aq.nextId = new, aq.nextId + 1
    else
      was.logs.restock[#was.logs.restock + 1] = ("%d;%d;%d;%d;%d;%d;%d"):format(n, at, SMALLFISH, fish.grade, fish.w, fish.q, ELWYNN)
    end
    -- docs/design/gdd.md:189 (K10): each catch counts for Kinship for 30 played minutes.
    local near = {}
    for _, one in ipairs(was.kinship) do if now - one.at < 1800 then near[#near + 1] = one end end
    near[#near + 1] = { at = now, item = SMALLFISH }
    was.kinship = near
    records(was.codex, fish, sheen, ELWYNN, at)
    -- gdd.md:194 (K15): what has not come yet comes nearer. No Lunker and no Legendary fish bites in these stories.
    local luck, prize = was.pity, "prize:" .. SMALLFISH
    luck[prize] = fish.grade >= 5 and 0 or (luck[prize] or 0) + 8
    luck.sheen, luck.firstSheen = sheen > 0 and 0 or (luck.sheen or 0) + 8, sheen > 0 and 1 or luck.firstSheen
    luck.lunker, luck.legendary = (luck.lunker or 0) + 8, (luck.legendary or 0) + 8
    -- gdd.md:190 (K11) and :207 (K28): what it pays when it is neither the species' first nor earns a star, including first evening 1D. The first two
    -- are, and the stories have their numbers.
    if n > 2 then
      local restock = isKept and 0 or 1
      local xp = 3 + math.max(0, fish.grade - 3) + restock + (n <= 20 and 10 or 0)
      was.wallet.glimmer = was.wallet.glimmer + 3 + (n <= 10 and 5 or 0) + restock
      was.keeper.xp, was.keeper.total = was.keeper.xp + xp, was.keeper.total + xp
      -- The next level now comes during these trips. K101 for levels 3 and 4, K106 for the purse.
      local need = ({ [3] = 128, [4] = 170 })[was.keeper.level]
      if need and was.keeper.xp >= need then
        was.keeper.level, was.keeper.xp = was.keeper.level + 1, was.keeper.xp - need
        was.wallet.glimmer = was.wallet.glimmer + 10 * was.keeper.level
      end
    else
      was.wallet, was.keeper = is.wallet, is.keeper
    end
  end
end

-- One bite as the client tells of it, with the seconds between its events: auto-loot on, then off (fixtures/replay/auto-loot-on.lua and
-- auto-loot-off.lua), and the three ways in which LOOT_READY comes twice (double-ready.lua). At a READY? IsFishingLoot still says no.
local BITES = {
  "READY CLEARED 0.14 CLOSED CLOSED 0.04 RECEIPT",
  "READY? 0.016 OPENED 2.184 CLEARED 0.05 RECEIPT 0.05 CLOSED",
  "READY? 0.25 READY 0.016 OPENED 1.034 CLEARED 0.05 RECEIPT 0.05 CLOSED",
  "READY CLEARED 0.14 CLOSED CLOSED 0.04 RECEIPT 0.07 READY 0.05 CLOSED",
  "EMPTY 0.14 CLOSED CLOSED 0.04 RECEIPT 0.07 READY",
}
local function linkTo(item) return ("|cnIQ1:|Hitem:%d::::::::39:1490:::::::::|h[%s]|h|r"):format(item.id, item.name) end
local function bite(c, events)
  local ctl, item = c.ctl, c.ns.Catalog.byID[SMALLFISH]
  local link = linkTo(item)
  local slot = { link = link, name = item.name, qty = 1, quality = 1, texture = item.icon,
    sources = { ("GameObject-0-1-2-3-990950-00000B%04d"):format(c.casts), 1 } } -- each cast has a bobber of its own
  local autoLoot, before = not events:find("OPENED"), marks(c)
  local function read(event, isFishing, slots, ...)
    ctl.loot = { isFishing = isFishing, slots = slots }
    ctl.fire(event, autoLoot, ...)
  end
  local does = {
    READY = function() read("LOOT_READY", true, { slot }) end,
    ["READY?"] = function() read("LOOT_READY", false, { slot }) end,
    EMPTY = function() read("LOOT_READY", true, {}) end,
    OPENED = function() read("LOOT_OPENED", true, { slot }, false) end, -- isFromItem
    CLEARED = function() ctl.fire("LOOT_SLOT_CLEARED", 1) end,
    CLOSED = function()
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
    end,
    RECEIPT = function() -- docs/design/gdd.md:259: until it comes, no catch counts
      T.deepEq({ c.db.counts.live, #c.db.logs.catchLog }, { before[1], before[2] }, "before the receipt")
      -- All 18 values that the client documents (ForeverAPI d7ba56e, docs/systems/ChatInfo.md): the 12th says whose line it is.
      ctl.fire("CHAT_MSG_LOOT", "You receive loot: " .. link .. ".", "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID, 0, false, false,
        false, false, {})
    end,
  }
  for word in events:gmatch("%S+") do
    if does[word] then
      acts(c, does[word], function(was, now, is) brings(c, was, now, is) end) -- nothing at all, or the catch
    else
      pass(c, tonumber(word))
    end
  end
end

-- The client did not know the fish yet when it bit. Now it has asked its server, and tells the addon.
local function learns(c, evidence)
  T.deepEq({ evidence.itemInfoPending, evidence.itemInfo == nil }, { true, true }, "not known yet")
  asWritten(c) -- until now it knows nothing of the others either
  local kind = c.ns.Catalog.byID[SMALLFISH]
  c.ctl.items[SMALLFISH] = { info = { kind.name, linkTo(kind), kind.quality, 5, 0, "Trade Goods", "Cooking", 20, "", kind.icon, 1,
    kind.classID, kind.subclassID, 0, 0, nil, true, "" } }
  acts(c, function() c.ctl.fire("GET_ITEM_INFO_RECEIVED", SMALLFISH, true) end)
  T.deepEq({ evidence.itemInfoPending == nil, evidence.itemInfo.name, evidence.itemInfo.quality, evidence.itemInfo.isReagent },
    { true, kind.name, kind.quality, true }, "known")
end

-- The next catch of a session at 40 an hour (docs/design/gdd.md section 6.4): the n-th fish bites 90 * n seconds after the first login, and
-- until then the player casts every 28 seconds. The five kinds of bite take turns. Each counts once, at its own time.
local function catch(c)
  c.caught = c.caught + 1
  local due = c.began + 90 * c.caught
  repeat
    cast(c)
    pass(c, math.min(28, due - c.ctl.clock))
  until c.ctl.clock > due - 1e-6
  local before, began = marks(c), c.env.GetServerTime()
  local events = BITES[(c.caught - 1) % #BITES + 1]
  bite(c, events)
  T.deepEq(marks(c), { before[1] + 1, before[2] + 1, before[3] + 1 }, "catch " .. c.caught)
  -- The newest row of both lists. The log has a row for each unit.
  local n, ts, item = c.db.logs.catchLog[#c.db.logs.catchLog]:match("^(%d+);(%d+);fish;(%d+);")
  local evidence = c.db.capture.catches[#c.db.capture.catches]
  T.deepEq({ tonumber(n), tonumber(item), evidence.itemID, evidence.qty, evidence.autoLoot, evidence.skill.rank, evidence.skill.max },
    { c.caught, SMALLFISH, SMALLFISH, 1, not events:find("OPENED"), 1, 75 })
  local function isNow(at) return at ~= nil and at >= began and at <= c.env.GetServerTime() end
  T.truthy(isNow(tonumber(ts)) and isNow(evidence.ts), "the time of the bite")
  if c.caught == 3 then learns(c, evidence) end
  asWritten(c)
end

-- The screen -----------------------------------------------------------------------------------------------------------

-- Whether the player can see it: it is there, shown and not transparent, like all that it stands on. The client draws nothing that has no
-- place. Blizzard's templates place their own parts, and a tooltip stands by its owner.
local function onScreen(widget)
  if not widget then return false end
  while widget do
    if not widget.__shown or widget.__alpha <= 0 then return false end
    if rawget(widget, "ours") and widget:GetNumPoints() == 0 and widget:GetObjectType() ~= "GameTooltip" then return false end
    widget = rawget(widget, "__parent")
  end
  return true
end

-- The text on screen that reads exactly so, or nil.
local function sees(c, words)
  for _, s in ipairs(c.strings) do
    if rawget(s, "__text") == words and onScreen(s) then return s end
  end
end

-- All that can be read on this frame, its buttons' own words apart, in the order the texts were made.
local function reads(c, frame)
  local out = {}
  for _, s in ipairs(c.strings) do
    local on = s
    while on and on ~= frame do on = rawget(on, "__parent") end
    if on and onScreen(s) and (rawget(s, "__text") or "") ~= "" then out[#out + 1] = s.__text end
  end
  return out
end

-- The button on screen that says this, itself or in one of its texts, or nil.
local function button(c, words)
  for _, b in ipairs(c.frames) do
    if b:GetObjectType() == "Button" and rawget(b, "__text") == words and onScreen(b) then return b end
  end
  local text = sees(c, words)
  return text and text:GetParent()
end

-- What this method was last told, for one that the stub only records.
local function told(widget, method)
  local args
  for _, call in ipairs(widget.__calls) do if call[1] == method then args = { unpack(call, 2) } end end
  return args
end
-- Whether the mouse finds it on screen: a button does by itself, and any other must have asked. how: "Click" or "Motion", which can also be asked
-- for one by one (ForeverAPI docs/widgets/Button.md:50-51, :227-228). Nothing of ours uses the other ways to turn the mouse away.
local OTHER_WAYS = { SetPassThroughButtons = true, SetPropagateMouseClicks = true, SetPropagateMouseMotion = true, SetHitRectInsets = true,
  RegisterForMouse = true }
local function feels(widget, how)
  local on = widget and widget:GetObjectType() == "Button"
  for _, call in ipairs(widget and widget.__calls or {}) do
    T.truthy(not OTHER_WAYS[call[1]], call[1])
    if call[1] == "EnableMouse" or call[1] == "EnableMouse" .. how or call[1] == "SetMouse" .. how .. "Enabled" then on = call[2] == true end
  end
  return on and onScreen(widget)
end
local function isEnabled(control)
  local on = true
  for _, call in ipairs(control.__calls) do
    if call[1] == "SetEnabled" then on = call[2] elseif call[1] == "Enable" or call[1] == "Disable" then on = call[1] == "Enable" end
  end
  return on
end

-- One whole click of the left button on it: the mouse comes to it, the button goes down and up, and the mouse leaves. The client runs OnClick
-- for what the button has asked for (RegisterForClicks), and for the left button as it comes up when it has asked for nothing. It runs none for
-- a disabled one. writes: as in acts(). onDown: this one must hear it go down.
local function press(c, control, writes, onDown)
  local function mouse(script, ...)
    local run = control:GetScript(script)
    if run then run(control, ...) end
  end
  local function click(isDown)
    local ran = 0
    for _, asked in ipairs(told(control, "RegisterForClicks") or { "LeftButtonUp" }) do
      if asked == (isDown and "AnyDown" or "AnyUp") or asked == (isDown and "LeftButtonDown" or "LeftButtonUp") then
        T.truthy(feels(control, "Click") and isEnabled(control), "it is on screen, enabled, and feels a click")
        mouse("OnClick", "LeftButton", isDown)
        ran = ran + 1
      end
    end
    return ran
  end
  if feels(control, "Motion") then acts(c, function() mouse("OnEnter") end) end
  T.truthy(feels(control, "Click") and isEnabled(control), "it is on screen, enabled, and feels a click")
  acts(c, function()
    mouse("OnMouseDown", "LeftButton")
    local down = click(true)
    if feels(control, "Click") then mouse("OnMouseUp", "LeftButton") end
    T.deepEq({ down, click(false) }, onDown and { 1, 0 } or { 0, 1 }, "one click, and when it hears it")
  end, writes)
  if feels(control, "Motion") then acts(c, function() mouse("OnLeave") end) end
end

-- The line of the list of residents that says this. The list shows as many as fit, and the mouse wheel brings the others, down and then up.
local function line(c, words)
  for i = 1, 40 do
    if button(c, words) then return button(c, words) end
    for _, frame in ipairs(c.frames) do
      local turn = frame:GetScript("OnMouseWheel")
      if turn and onScreen(frame) and (told(frame, "EnableMouseWheel") or {})[1] then turn(frame, i <= 20 and -1 or 1) end
    end
  end
end

-- What our tooltip says while the mouse is over something, line by line.
local LINES = { GameTooltip_SetTitle = true, GameTooltip_AddNormalLine = true, GameTooltip_AddHighlightLine = true,
  GameTooltip_AddErrorLine = true, GameTooltip_AddInstructionLine = true, GameTooltip_AddColoredLine = true }
local function tooltip(c)
  local lines, tip = {}, c.env.AzerothAquariumTooltip
  T.truthy(onScreen(tip), "a tooltip")
  for _, call in ipairs(tip.__calls) do
    if call[1] == "SetOwner" or call[1] == "GameTooltip_SetTitle" then lines = {} end
    if LINES[call[1]] then lines[#lines + 1] = call[2] end
  end
  return lines
end
local function hover(c, control)
  T.truthy(feels(control, "Motion"), "it is on screen and feels the mouse")
  T.truthy(isEnabled(control) or (told(control, "SetMotionScriptsWhileDisabled") or {})[1], "a disabled one must have asked for it")
  acts(c, function() control:GetScript("OnEnter")(control) end)
  local lines = tooltip(c)
  acts(c, function() control:GetScript("OnLeave")(control) end)
  return lines
end

local function size(r) return ("%s · %.2f lb (rolled)"):format(GRADES[r.grade], r.w / 100) end -- as every list words it, too

-- Where the middle of something in the water is, from the lower left corner that the fish layer and the water share: login(), above.
local function placeOf(c, thing)
  local point, on, corner, x, y = unpack(thing.__points[1])
  T.truthy(thing:GetNumPoints() == 1 and point == "CENTER" and corner == "BOTTOMLEFT" and (on == c.win.layer or on == c.water), "its anchor")
  local w, h = c.win.layer:GetSize()
  T.truthy(x >= 0 and x <= w and y >= 0 and y <= h, "in the water")
  return { x, y }
end

-- Whether a mote is before the mouse. It is a button over the water and takes the mouse from the fish.
local function underMote(c)
  for _, b in ipairs(c.frames) do
    if rawget(b, "__parent") == c.water and b:GetObjectType() == "Button" and onScreen(b) then
      local at, half = placeOf(c, b), b:GetWidth() / 2
      if math.abs(at[1] - c.mouse[1]) <= half and math.abs(at[2] - c.mouse[2]) <= half then return true end
    end
  end
  return false
end

-- The tooltip of a fish in the water. The mouse goes to where its picture is, and waits there while another fish or a mote is before it.
local function hoverFish(c, id)
  local wanted, lines = size(c.db.aquarium.residents[id]), {}
  for _ = 1, 20 do
    local sprite = c.win.sprites[id]
    T.truthy(onScreen(sprite) and feels(c.water, "Motion"), "it swims")
    c.mouse, lines = placeOf(c, sprite), {}
    if not underMote(c) then
      c.water:GetScript("OnEnter")(c.water)
      pass(c, 0.01)
      if not underMote(c) then lines = tooltip(c) end
      c.water:GetScript("OnLeave")(c.water)
      pass(c, 0.01) -- the client draws before the mouse is anywhere else
    end
    if lines[3] == wanted then break end
    pass(c, 1)
  end
  T.eq(lines[3], wanted, "the fish under the mouse")
  return lines
end

-- A window of ours closes by its red X.
local function close(c, name)
  press(c, c.env[name].CloseButton)
  T.eq(c.env[name]:IsShown(), false)
end

-- What the journal says of Elwynn's page. It opens in the middle, over the tank and the button that opened it.
local function stars(c)
  press(c, c.bar.codex)
  local says = hover(c, button(c, "Elwynn Forest"))[1]
  close(c, "AzerothAquariumCodex")
  return says
end

-- A toast with this title: all that it says of its fish.
local function toast(c, title)
  local text = sees(c, title)
  return text and reads(c, text:GetParent())
end

-- What the list of residents says from its top, as far as it can be seen, and what it should say of the fish with these ids.
local function listed(c) return reads(c, c.env.AzerothAquariumRoster) end
local function rowsOf(c, ids)
  local out = {}
  for _, id in ipairs(ids) do
    local fish = c.db.aquarium.residents[id]
    for _, words in ipairs({ fish.name or c.ns.Catalog.byID[fish.item].name, size(fish), QUALITIES[fish.q] }) do out[#out + 1] = words end
  end
  return out
end

-- A mote that falls through the water: a button of its own.
local function mote(c)
  for _, b in ipairs(c.frames) do
    if b:GetObjectType() == "Button" and rawget(b, "__parent") == c.water and onScreen(b) then return b end
  end
end

-- What the view says of a fish on display or in the Reserve is what the save has of it, and what its traits and flags make of it.
local FACTS = { "hardy", "temperament", "sheen", "mark", "carrier", "style", "lunker", "bloated", "seeded", "unreadable", "seasonal", "score", "parts" }
local function tells(c, row)
  local r = c.db.aquarium.residents[row.id]
  local facts, says, own = c.ns.Resident.facts(r), {}, {}
  for _, field in ipairs(FACTS) do says[field], own[field] = row[field], facts[field] end
  for _, field in ipairs({ "item", "name", "grade", "w", "q", "at", "origin" }) do says[field], own[field] = row[field], r[field] end
  T.deepEq(says, own, "fish " .. row.id .. " in the view")
  T.eq(row.style, c.ns.Resident.style(facts.temperament), "it swims as its temperament has it (docs/design/gdd.md section 6.5)")
  T.eq(row.seeded, r.origin.n == 0, "whether it was recorded before")
end

-- Who swims, in the order of the list: those on display and no others, each with its mood, its Glimmer an hour and all that can be seen of it.
local function swims(c)
  local view, lives, out = c.ns.Living.View(), works(c, c.db, c.db.clock.played, restedLeft(c.db)), {}
  T.eq(#c.ns.tank.swimmers, #view.display, "as many as live there")
  for i, s in ipairs(c.ns.tank.swimmers) do
    local row = view.display[i]
    local kind = c.ns.Catalog.byID[row.item]
    tells(c, row)
    T.eq(row.mood, lives[row.id].mood)
    T.near(row.perHour, lives[row.id].perHour, 1e-9, "its Glimmer an hour")
    lives[row.id] = nil
    T.deepEq({ id = s.id, item = s.itemID, name = s.name, style = s.styleName, icon = s.icon, quality = s.quality },
      { id = row.id, item = row.item, name = row.name or kind.name, style = row.style, icon = kind.icon, quality = kind.quality }, "fish " .. i)
    for _, field in ipairs({ "mood", "q", "grade", "sheen", "mark", "lunker" }) do T.eq(s[field], row[field], field) end
    out[i] = s.id .. " " .. s.name
  end
  T.eq(next(lives), nil, "nobody is missing")
  for _, row in ipairs(view.reserve.rows) do
    tells(c, row)
    T.eq(row.perHour, 0, "it makes nothing there")
  end
  return out
end

-- The numbers round the water, once they have counted up. They are the save's: the level and its XP out of what it takes (K101,
-- docs/design/keepers-path.md), the Glimmer, and the fish out of the places of the frame (docs/design/gdd.md:205, K26).
local function numbers(c)
  pass(c, 2)
  local seen, fish = {}, 0
  for i, text in ipairs({ c.bar.keeper.Text, c.bar.coins.Count, c.bar.well.Count }) do seen[i] = onScreen(text) and text:GetText() end
  local k, aq = c.db.keeper, c.db.aquarium
  for _, r in pairs(aq.residents) do if r.at == "brook" then fish = fish + 1 end end
  T.deepEq(seen, { ("Keeper %d · %d / %d"):format(k.level, k.xp, math.floor(50 + 15 * k.level ^ 1.5 + 0.5)), tostring(c.db.wallet.glimmer),
    ("%d/%d"):format(fish, 2 + 2 * aq.chambers.brook.level) }, "what the save has")
  swims(c)
  return seen
end
local function glimmer(c) return tonumber(numbers(c)[2]) end

-- "/aquarium ..." as it is typed. The client takes the words of SLASH_<name>1, 2 and so on up to the first that is missing, in any case of the
-- letters (UI/Blizzard_ChatFrameBase/Shared/ChatFrameUtil.lua:809-826). writes: as in acts().
local function slash(c, text, writes)
  for name, run in pairs(c.env.SlashCmdList) do
    local i = 1
    local word = rawget(c.env, "SLASH_" .. name .. i)
    while word do
      if word:upper() == "/AQUARIUM" then return acts(c, function() run(text) end, writes, text ~= "") end
      i = i + 1
      word = rawget(c.env, "SLASH_" .. name .. i)
    end
  end
  error("nobody knows /aquarium")
end
local function toggleTank(c) slash(c, "") end

-- One click on Sweep. What has landed goes to the player, and what is still falling can still be clicked (docs/design/living-barrel.md
-- section 3, floor.landed).
local function sweeps(c)
  local floor = c.ns.Living.View().floor
  local flying = floor.glimmer - floor.landed
  press(c, c.bar.sweep, function(save)
    save.wallet.glimmer, save.aquarium.chambers.brook.floor = save.wallet.glimmer + floor.landed, flying
  end)
  floor = c.ns.Living.View().floor
  T.deepEq({ floor.glimmer, floor.landed }, { flying, 0 })
end

-- Fishes on with the window closed, and looks in after each catch to sweep, until Buy can be pressed. docs/design/gdd.md:248 (K69): within
-- 25 minutes at 40 catches an hour.
local function saveUp(c)
  while true do
    T.truthy(minutes(c) < 25, "in time")
    catch(c)
    pass(c, 8)
    toggleTank(c)
    pass(c, 1)
    if c.bar.sweep:IsEnabled() then sweeps(c) end
    pass(c, 1)
    if c.bar.buy:IsEnabled() then return end
    toggleTank(c)
  end
end

local function said(c) return c.ctl.printed[#c.ctl.printed] or "" end
local function says(c, words) T.truthy(said(c):find(words, 1, true), said(c)) end

-- The save -------------------------------------------------------------------------------------------------------------

local function resident(c, id) return c.db.aquarium.residents[id] end

-- What must come back at the next login: the tank's own tables, the view and who swims.
local function state(c)
  return { view = c.ns.Living.View(), tables = saved(c), swims = swims(c) }
end
-- The same as the player leaves, with the time of it. The save does not say which motes can still be clicked, so all of them have landed when
-- he is back (living-barrel.md section 6).
local function leaves(c)
  local left = state(c)
  left.tables.clock.lastLogout = 0 -- the next login consumes it, including a UI reload
  left.view.floor.landed = left.view.floor.glimmer
  return left
end

-- A fish that comes into the tank is fed for 20 minutes (docs/design/gdd.md:183, K4).
local function arrives(r, now) r.at, r.fedUntil, r.makeUntil = "brook", now + 1200, 0 end
-- One click on Feed all, by gdd.md:180 and :182 (K1, K3): two hours for a hungry fish, half an hour more for a Hardy one and less for any
-- other, and 15 minutes of making up after a sulk. xp: what it pays.
local function feeds(c, xp)
  local fish = c.ns.Living.View().display
  press(c, c.bar.feed, function(save, now)
    for _, row in ipairs(fish) do
      local r = save.aquarium.residents[row.id]
      if isHungry(r, now) then r.makeUntil, r.fedUntil = sulks(r, now) and now + 900 or 0, now + (row.hardy and 9000 or 5400) end
    end
    save.keeper.xp, save.keeper.total = save.keeper.xp + xp, save.keeper.total + xp
    save.counts.feedHour, save.counts.feedXP = math.floor(now / 3600), 1 -- the first meal of its hour, and it counts there under fast, too
  end)
end
-- One click on Buy, for the Banded Cask (gdd.md:205, K26).
local function buys(c)
  local floor = c.ns.Living.View().floor
  press(c, c.bar.buy, function(save)
    save.wallet.glimmer, save.aquarium.chambers.brook.level = save.wallet.glimmer - 300, 2
  end)
  T.deepEq(c.ns.Living.View().floor, floor, "and what falls goes on falling")
end

-- Every second passes, and the fish work in it: pass() and ages() say what each brings. resumed: a pause has just ended, and the second in
-- which it did may be lost.
local function runs(c, seconds, resumed)
  local before, speed = saved(c), c.ns.Living.View().fast and 20 or 1
  pass(c, seconds)
  local passed = (c.db.clock.played - before.clock.played) / speed
  T.truthy(passed == seconds or resumed and passed == seconds - 1, ("%s of %d seconds passed"):format(passed, seconds))
  T.truthy(made(c.db) > made(before), "the fish work")
end

-- docs/design/gdd.md:732: whole numbers, texts, booleans and tables, and never a fraction.
local function fractions(value, path, found)
  if type(value) == "table" then
    for k, v in pairs(value) do fractions(v, path .. "." .. tostring(k), found) end
  elseif type(value) == "number" and value % 1 ~= 0 then
    found[#found + 1] = path
  end
  return found
end

-- The rows of a log, each split at its ";".
local function rows(c, name)
  local out = {}
  for i, row in ipairs(c.db.logs[name]) do
    out[i] = {}
    for part in (row .. ";"):gmatch("([^;]*);") do out[i][#out[i] + 1] = part end
  end
  return out
end

-- Each bite is one unit in every place that counts them, and either the one fish that has its number or a fish back in the water.
local function countsOnce(c, before)
  local live, stay, back = c.caught, {}, 0
  local residents = 0
  for _, r in pairs(c.db.aquarium.residents) do
    residents = residents + 1
    if r.origin.n > 0 then stay[r.origin.n] = ("%d;%d;%d"):format(r.item, r.grade, r.w) end
  end
  local kept = 0
  for i, row in ipairs(rows(c, "catchLog")) do
    T.eq(row[1], ("%d"):format(i), "the numbers run on")
    if row[8] == "restock" then
      back = back + 1
      T.eq(stay[i], nil, "catch " .. i .. " went back")
    else
      kept = kept + 1
      T.eq(stay[i], table.concat({ row[4], row[5], row[6] }, ";"), "the fish of catch " .. i)
    end
  end
  T.eq(kept + back, live, "the log of catches")
  T.eq(residents, before.residents + kept, "fish that stayed")
  T.eq(#c.db.logs.restock, back, "fish that went back")
  T.eq(c.db.counts.live, live, "the account's count")
  T.deepEq({ c.db.codex.species[SMALLFISH].live, c.db.codex.maps[ELWYNN].live }, { live, live }, "the journal's counts")
  T.eq(#c.db.capture.catches, before.captured + live, "the capture's own evidence")
  for i = 1, live do
    local row = c.db.capture.catches[before.captured + i]
    T.deepEq({ row.itemID, row.qty }, { SMALLFISH, 1 }, "catch " .. i .. " in it")
  end
end

-- The JSON of the export line, by this file's own reader of AAQ 1 (docs/design/asap-plan.md, Appendix B): the frame, the Base64 with its
-- padding, and the Adler-32.
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function exported(c)
  local coded, padding, sum = c.env.AzerothAquariumExport:match("^!AAQ:1!([%w+/]*)(=?=?)!(" .. ("[0-9a-f]"):rep(8) .. ")$")
  T.truthy(coded and (#coded + #padding) % 4 == 0, "an AAQ 1 line")
  local out, group, bits, low, high = {}, 0, 0, 1, 0
  for letter in coded:gmatch(".") do
    group, bits = group * 64 + ALPHABET:find(letter, 1, true) - 1, bits + 6
    if bits >= 8 then
      bits = bits - 8
      local byte = math.floor(group / 2 ^ bits)
      out[#out + 1], group = string.char(byte), group % 2 ^ bits
      low = (low + byte) % 65521
      high = (high + low) % 65521
    end
  end
  T.eq(group, 0, "no bits are left over")
  T.eq(sum, ("%04x%04x"):format(high, low), "its checksum")
  return table.concat(out)
end
-- What it must be if the player leaves now, byte for byte: Appendix B's JSON has its keys in order and no blanks. Each fish as the save has
-- it, and in the style it swims in.
local function toExport(c, capacity)
  local fish = {}
  for i, s in ipairs(c.ns.tank.swimmers) do
    local r = resident(c, s.id)
    T.eq(r.at, "brook")
    local item = c.ns.Catalog.byID[r.item]
    fish[i] = ('{"grade":%d,"item":%d,"name":"%s","q":%d,"style":"%s","tier":%d,"weight":%d}'):format(r.grade, r.item, r.name or item.name,
      item.quality, s.styleName, r.q, r.w)
  end
  return ('{"addon":"dev","clockOffset":0,"residents":[%s],"savedAt":%d,"seq":%d,"tank":{"capacity":%d},"v":1}'):format(
    table.concat(fish, ","), c.env.GetServerTime(), c.db.export.seq + 1, capacity)
end

-- "Story444" is a name whose first five rolls are Sound, Hefty, Sound, Sound and Sound, with no sheen among the first eleven, all of them
-- without Tide's Favor. Another version of ns.Rolls needs another name.
T.describe("A first session on a fresh install", function()
  local c = login({ name = "Story444" })

  T.it("opens on an empty barrel, which says what the next one costs", function()
    toggleTank(c)
    T.deepEq(numbers(c), { "Keeper 1 · 0 / 65", "0", "0/4" })
    T.truthy(sees(c, "Brookwater") and sees(c, "Rain Barrel"), "the water's names")
    local buy = hover(c, c.bar.buy)
    T.deepEq({ buy[1], buy[2], buy[5] }, { "Banded Cask", "300 Glimmer", "You need 300 Glimmer" })
    for _, name in ipairs({ "buy", "feed", "sweep" }) do T.eq(c.bar[name]:IsEnabled(), false, name) end
    -- docs/design/living-barrel.md section 7: the account's seed is written once, now. The day ends in twelve hours here.
    T.truthy(c.db.seed > 0, "the seed")
    T.eq(c.db.clock.serverDay, math.floor((NOW + 43200) / 86400))
  end)

  -- docs/design/milestone-readiness.md:47: 3 + 40 + 40 + 10 XP, and 8 + 50 + 25 + 20 Glimmer.
  T.it("greets the first fish with a toast, a swimmer, the page's first star, Keeper level 2 and 103 Glimmer", function()
    catch(c)
    pass(c, 1)
    T.deepEq(toast(c, "New species"), { "New species", "Raw Brilliant Smallfish", size(resident(c, 1)), "Common · Joined the tank" })
    T.deepEq(numbers(c), { "Keeper 2 · 28 / 92", "103", "1/4" })
    -- 30 of its tier, times 0.9 without a gene for Bounty, 1.5 on rested time and 1.08 for one catch of its own kind: 43.74 (gdd.md:185,
    -- :187, :189 and :211).
    T.deepEq(hoverFish(c, 1), { "Raw Brilliant Smallfish", "Common", size(resident(c, 1)), "Content · 19 min left", "44 Glimmer per hour",
      "Click for its card" })
    local before = placeOf(c, c.win.sprites[1])
    pass(c, 1)
    local now = placeOf(c, c.win.sprites[1])
    T.truthy(now[1] ~= before[1] and math.abs(now[1] - before[1]) < 200, "it swims on")
    T.eq(stars(c), "1 of 3 stars")
    pass(c, 12)
    T.truthy(sees(c, "Keeper Level 2") and sees(c, "Naming your residents · 20 Glimmer"), "the banner, once the toast is over")
  end)

  -- milestone-readiness.md:48: 4 + 80 + 10 XP, and 8 + 50 + 30 Glimmer.
  T.it("pays a Hefty second one with the second star, level 3 and 191 Glimmer in all", function()
    catch(c)
    T.deepEq(numbers(c), { "Keeper 3 · 30 / 128", "191", "2/4" })
    T.eq(stars(c), "2 of 3 stars")
  end)

  -- milestone-readiness.md:31: "Restock the repeat for one additional Glimmer and one XP. Never evict a resident."
  T.it("fills the barrel with four fish and puts the ordinary fifth back, with a row in the trip", function()
    toggleTank(c) -- the tank goes on with its window closed
    for _ = 3, 5 do catch(c) end
    toggleTank(c)
    T.deepEq(numbers(c), { "Keeper 3 · 70 / 128", "216", "4/4" }) -- 30 + 13 + 13 + 14, and 191 + 8 + 8 + 9
    local went = {}
    for i, row in ipairs(rows(c, "catchLog")) do went[i] = row[8] end
    T.deepEq(went, { "display", "display", "display", "display", "restock" })
    countsOnce(c, { residents = 0, captured = 0 })
    press(c, c.bar.trip)
    T.deepEq(reads(c, c.env.AzerothAquariumTripFrame), { "Keeper +227 XP, levels 2-3 · 70 / 128 to level 4", "216",
      "Raw Brilliant Smallfish", "Restocked", "Common", "Raw Brilliant Smallfish", "x4", "New species", "Common" })
    press(c, c.bar.trip)
  end)

  -- docs/design/gdd.md:188 (K9: nothing is lost), :216 (K37: half as much again in flight) and :343. These fish shed motes of 1.
  T.it("lets motes fall: two clicked on their way pay 3 Glimmer, and Sweep pays what the others are worth", function()
    local before, clicked = glimmer(c), 0
    while clicked < 2 do
      wait(c, 60, 1, function() return mote(c) ~= nil end)
      local falling = mote(c)
      local height = placeOf(c, falling)[2]
      pass(c, 1)
      T.truthy(onScreen(falling) and placeOf(c, falling)[2] < height, "it falls")
      clicked = clicked + 1
      press(c, falling, function(save)
        local brook = save.aquarium.chambers.brook
        brook.floor, brook.part = brook.floor - 1, (2 - clicked) * 10 -- one and a half each, and the halves add up
        save.wallet.glimmer = before + 2 * clicked - 1
      end, true) -- it falls on, so it counts where it is as the button goes down
    end
    wait(c, 60, 1, function() return mote(c) == nil end)
    local lying = c.ns.Living.View().floor.glimmer
    T.truthy(lying > 0, "motes that nobody clicked")
    sweeps(c)
    T.eq(glimmer(c), before + 3 + lying)
  end)

  T.it("goes on after a /reload in the middle as if there had been none, but for the trip, which is a new one", function()
    for _ = 6, 8 do catch(c) end -- the tank is open all the while, or no mote would be falling (docs/design/living-barrel.md section 6)
    -- The player makes the window larger by its corner. The client moves that along with the mouse.
    T.truthy(feels(c.win.grip, "Click") and isEnabled(c.win.grip), "the corner feels the mouse")
    c.win.grip:GetScript("OnMouseDown")(c.win.grip, "LeftButton")
    T.deepEq({ told(c.win.frame, "SetResizable"), told(c.win.frame, "StartSizing") }, { { true }, { "BOTTOMRIGHT" } })
    c.win.frame:SetSize(600, 400)
    c.win.grip:GetScript("OnMouseUp")(c.win.grip, "LeftButton")
    local floor = c.ns.Living.View().floor
    T.truthy(floor.landed < floor.glimmer, "a mote is still falling as he leaves")
    local before = leaves(c)
    noErrors(c)
    c = reload(c)
    T.deepEq(state(c), before)
    T.deepEq({ c.win.frame:GetSize() }, { 600, 400 })
    toggleTank(c)
    pass(c, 1)
    press(c, c.bar.trip)
    T.deepEq(reads(c, c.env.AzerothAquariumTripFrame), { "Nothing caught yet",
      "Keeper +0 XP · next: level 4 brings the Glass Tank on sale", "0" })
    press(c, c.bar.trip)
  end)

  -- docs/design/gdd.md:205 (K26): 300 Glimmer, for six fish.
  T.it("sells the Banded Cask by one click on Buy, within 25 minutes and without a debug command", function()
    toggleTank(c)
    saveUp(c)
    local before, fish = glimmer(c), swims(c)
    T.truthy(before >= 300, "enough")
    buys(c)
    T.eq(glimmer(c), before - 300)
    T.eq(numbers(c)[3], "4/6")
    T.truthy(sees(c, "Banded Cask"), "the frame's name")
    T.deepEq(swims(c), fish, "the same fish in the same order")
    local buy = hover(c, c.bar.buy)
    T.deepEq({ buy[1], buy[#buy] }, { "Glass Tank", "You need 900 Glimmer" })
    T.deepEq({ c.db.clock.fastSec, c.db.clock.dayOffset }, { 0, 0 })
  end)

  -- docs/design/gdd.md:194 (K15): a new account's first sheen comes by its twelfth catch. None of the eleven before it had one.
  T.it("shows the first sheen on the twelfth catch, in a toast whose click opens the fish's card", function()
    toggleTank(c)
    while c.caught < 12 do
      T.eq(c.db.pity.firstSheen, nil)
      catch(c)
    end
    pass(c, 1)
    press(c, button(c, "Rare catch"))
    T.truthy(sees(c, "Gleam"), "its sheen, on the card")
    local id = c.ns.ResidentCard.Shown()
    T.eq(resident(c, id).origin.n, 12, "the card of that fish")
    close(c, "AzerothAquariumResidentCard")
    toggleTank(c)
    pass(c, 1)
    for _, row in ipairs(c.ns.Living.View().display) do
      T.eq(onScreen(c.win.glints[c.win.sprites[row.id]]), row.id == id, "it alone wears a glint in the water")
    end
    toggleTank(c)
  end)

  T.it("counts each of 20 catches in 30 minutes once, whatever auto-loot does and however often LOOT_READY comes", function()
    while c.caught < 15 do catch(c) end
    afk(c, true) -- five of them come under the flag, one of each kind of bite
    while c.caught < 20 do catch(c) end
    afk(c, false)
    pass(c, 5)
    T.eq(math.floor(minutes(c)), 30)
    -- All of it was played, but for the 4 seconds of the reload, what each of two logins cut off, and the second that waits for its tick.
    local behind = c.ctl.clock - c.began - 4 - c.db.clock.played
    T.truthy(behind >= 0 and behind < 3, "the played clock")
    -- All of that fishing, but for the 3 seconds before the first cast, on the four rested hours of a new account (gdd.md:210-211).
    T.near(restedLeft(c.db), 4 * 3600 - c.db.clock.played, 3, "the rested hours")
    countsOnce(c, { residents = 0, captured = 0 })
    T.eq(#c.db.capture.windows, 20)
    T.deepEq(c.db.logs.clock, {}, "no pause")
    T.deepEq(c.ctl.printed, { HUNGRY }, "one line in the chat since the /reload")
    for _, window in ipairs(c.db.capture.windows) do T.deepEq({ #window.verdicts, window.verdicts[1].confirmed }, { 1, true }) end
    T.deepEq(fractions(c.db.aquarium, "aquarium", fractions(c.db.clock, "clock", fractions(c.db.codex, "codex", {}))), {})
    noErrors(c)
  end)

  -- docs/design/gdd.md:181-182 (K2, K3), :229 (K50) and :320. A sulking fish makes nothing, and half for 15 minutes after its meal.
  T.it("shows a sulk, a meal, the making up and a Content fish within ten minutes of /aquarium fast", function()
    toggleTank(c)
    local began = minutes(c)
    local function mood() return hoverFish(c, 1)[4]:match("^[%a ]*%a") end
    slash(c, "fast")
    says(c, "20 times as fast")
    pass(c, 0.01)
    for _, row in ipairs(c.ns.Living.View().display) do T.truthy(onScreen(c.win.sprites[row.id]), "fish " .. row.id .. " swims") end
    runs(c, 1)
    T.eq(mood(), "Peckish")
    wait(c, 540, 5, function() return mood() ~= "Peckish" end)
    T.eq(mood(), "Sulking")
    T.eq(hoverFish(c, 1)[5], "0 Glimmer per hour")
    local fish = resident(c, 1)
    local has = fish.acc
    for _ = 1, 5 do runs(c, 1) end
    T.eq(fish.acc, has, "it makes nothing")
    local grey
    for _, call in ipairs(c.win.sprites[1].__calls) do if call[1] == "SetDesaturation" then grey = call[2] end end
    T.eq(grey, 0.85)
    feeds(c, 0) -- no XP under fast
    local half = c.ns.Living.View().display[1].perHour
    runs(c, 1)
    T.eq(mood(), "Making up")
    T.eq(hover(c, c.bar.feed)[3], "The tank is fed")
    wait(c, 540, 5, function() return mood() ~= "Making up" end)
    T.eq(mood(), "Content")
    T.near(c.ns.Living.View().display[1].perHour, 2 * half, 1e-9, "all of its work again")
    runs(c, 1)
    T.truthy(minutes(c) - began < 10, "in time")
    slash(c, "fast")
    says(c, "at its own speed")
  end)

  -- docs/design/milestone-readiness.md:32: "Freeze played time and production while blocked. Resume without paying for the gap."
  local function stands(seconds)
    local before = saved(c)
    pass(c, seconds)
    local after = saved(c)
    before.logs.clock = after.logs.clock -- the pause has its row there: pauseInLog, below
    T.deepEq(after, before, "nothing passes")
  end
  -- The newest two rows of logs.clock, which tell of a pause from its begin to its end: the server's time, the played second, the Glimmer in
  -- hand and on the floor, and what held from then on. since: { played, Glimmer } as they stood in it. from, to: the server's times when it
  -- began and ended. The tank looks once a second.
  local function clockSays() return { c.db.clock.played, c.db.wallet.glimmer + c.db.aquarium.chambers.brook.floor } end
  local function pauseInLog(what, since, from, to)
    local log = rows(c, "clock")
    for i, one in ipairs({ { what, from }, { "run", to } }) do
      local row = log[#log - 2 + i]
      T.deepEq({ row[4], tonumber(row[2]), tonumber(row[3]) }, { one[1], since[1], since[2] })
      T.near(tonumber(row[1]), one[2], 1, "when")
    end
  end

  T.it("stands still in a fight and in an instance, says so there, and goes on without paying for the gap", function()
    fight(c, true)
    stands(20)
    fight(c, false)
    runs(c, 20, true)
    cross(c, true)
    local from = c.env.GetServerTime()
    T.eq(c.win.frame:IsVisible(), false, "the client has closed it")
    stands(600)
    local since = clockSays()
    toggleTank(c)
    stands(1)
    T.truthy(sees(c, "Paused in an instance"), "why")
    cross(c, false)
    local to = c.env.GetServerTime()
    toggleTank(c)
    runs(c, 20, true)
    T.eq(sees(c, "Paused in an instance"), nil)
    toggleTank(c)
    pauseInLog("instance", since, from, to)
  end)

  -- docs/design/owner-forks.md#decided-round3-defaults-2026-12-07 (K301): away begins five minutes after the last sign of the player.
  T.it("stands still while the player is away, and runs while he fishes under /afk", function()
    moves(c)
    afk(c, true)
    runs(c, 299)
    local from = c.env.GetServerTime() + 1
    pass(c, 1)
    stands(600)
    local since = clockSays()
    toggleTank(c)
    stands(1)
    T.truthy(sees(c, "Paused while away"), "why")
    afk(c, false)
    moves(c)
    local to = c.env.GetServerTime()
    runs(c, 20, true)
    T.eq(sees(c, "Paused while away"), nil)
    toggleTank(c)
    pauseInLog("away", since, from, to)
    local function recorded()
      local n = 0
      for _, event in ipairs(c.db.capture.events) do
        if event.e == "UNIT_SPELLCAST_SENT" and event.spellID == FISHING then n = n + 1 end
      end
      return n
    end
    local pauses, rested, casts = #c.db.logs.clock, restedLeft(c.db), recorded()
    afk(c, true)
    for _ = 1, 12 do
      cast(c)
      local view = c.ns.Living.View()
      T.deepEq({ c.db.clock.fishedAt, view.fishing, view.rested.active }, { c.db.clock.played, true, true }, "it is fishing")
      runs(c, 30)
    end
    afk(c, false)
    T.eq(#c.db.logs.clock, pauses, "six minutes under the flag without a pause")
    T.eq(restedLeft(c.db), rested - 360, "they use rested time")
    T.eq(recorded(), casts + 12, "the capture has the casts")
    local spells = {}
    for _, record in ipairs(c.db.capture.afk) do if record.e == "away" then spells[#spells + 1] = record.on end end
    T.deepEq(spells, { true, false }, "the capture tells of the one absence")
  end)

  -- docs/design/owner-forks.md#decided-keep-rule-2026-12-01: "Release needs a confirmation and can be undone for 24 h."
  T.it("names a fish, lets it go and brings it back, and trades another for one of the Reserve, all by the list and the card", function()
    toggleTank(c)
    pass(c, 1)
    press(c, c.bar.well)
    local first = resident(c, 1)
    press(c, line(c, size(first)))
    press(c, button(c, "Name"))
    acts(c, function() c.ctl.popup(1, "Bubbles") end, function(save) save.aquarium.residents[1].name = "Bubbles" end)
    for _, window in ipairs({ c.env.AzerothAquariumRoster, c.env.AzerothAquariumResidentCard }) do
      T.truthy(("|" .. table.concat(reads(c, window), "|") .. "|"):find("|Bubbles|", 1, true), "its name, in the list and on the card")
    end
    local order, left = swims(c), c.ns.Util.deepCopy(first)
    press(c, button(c, "Release")) -- it waits for an answer
    T.eq(c.env.StaticPopup1.Text:GetText(), "Release Bubbles? For 24 hours you can bring it back, from the list of residents.")
    acts(c, function() c.ctl.popup(2) end) -- no is no
    press(c, button(c, "Release"))
    acts(c, function() c.ctl.popup(1) end, function(save)
      save.aquarium.residents[1], save.aquarium.released = nil, { { id = 1, r = left, at = c.env.GetServerTime() } }
    end)
    T.eq(c.env.AzerothAquariumResidentCard:IsShown(), false, "the card closes")
    T.eq(numbers(c)[3], "5/6")
    T.truthy(line(c, "Released: 23 h left"), "the time it has")
    press(c, line(c, "Bring back"), function(save) -- as it left
      save.aquarium.residents[1], save.aquarium.released = left, {}
    end)
    T.deepEq(swims(c), order)
    local rests
    for id, r in pairs(c.db.aquarium.residents) do rests = r.at == "reserve" and math.min(id, rests or id) or rests end
    local function swap(comes, goes)
      press(c, line(c, size(resident(c, comes))))
      press(c, button(c, "Swap in?"))
      local asks, choices, asked = { "Who steps back to the Reserve?" }, {}, nil
      for i, entry in ipairs(c.ctl.menu().entries) do choices[i] = entry.text end
      for _, row in ipairs(c.ns.Living.View().display) do
        asks[#asks + 1] = ("%s · %s · %s"):format(row.name and row.name .. " (Raw Brilliant Smallfish)" or "Raw Brilliant Smallfish",
          QUALITIES[row.q], size(row))
        if row.id == goes then asked = asks[#asks] end
      end
      T.deepEq(choices, asks)
      acts(c, function() c.ctl.pick(asked) end, function(save, now)
        arrives(save.aquarium.residents[comes], now)
        save.aquarium.residents[goes].at = "reserve"
      end)
      pass(c, 1)
      T.eq(hoverFish(c, comes)[4], "Content · 19 min left", "fed as a new arrival (gdd.md:183)")
      T.eq(c.win.sprites[goes], nil, "the other has left the water")
    end
    swap(rests, 2)
    T.truthy(resident(c, 2).careSec > 0 and resident(c, 2).acc > 0, "it takes its care and what it has made along")
    swap(2, rests)
    noErrors(c)
  end)

  T.it("is all there after the logout, and the export line has the fish on display with grades, weights and names", function()
    pass(c, 5)
    local before, export = leaves(c), toExport(c, 6)
    c = reload(c)
    T.deepEq(state(c), before)
    T.eq(exported(c), export)
    T.truthy(export:find('"name":"Bubbles"', 1, true), "its name goes along")
    noErrors(c)
  end)

  T.it("still answers every command of the evidence build, and the tank is none the worse for it", function()
    local fish = swims(c)
    local function answers(command, words, seconds, writes)
      slash(c, command, writes)
      c.asked = true
      if seconds and seconds > 0 then runs(c, seconds) end
      c.asked = false
      says(c, words)
    end
    c.ctl.displayToFile[990700] = 990701
    toggleTank(c)
    answers("version", "version dev (interface 16001)")
    answers("help", "/aquarium (toggle the tank) | watch (the Watch view) | ")
    answers("capture", "capture ON: ")
    pass(c, 1) -- the first second of a session may be short
    answers("models 990700 990702", "model test: 1 of 2 display IDs loaded", 1)
    answers("bench", "benchmark done (avg fps): ", 45)
    answers("commtest", "comm test: sends {WHISPER=0}", 6)
    answers("selftest", "self-test: 10/10 passed")
    answers("checklist", "11) Export line (P36)")
    for _, mode in ipairs({ "scene", "models", "2d" }) do
      answers("render " .. mode, "render mode: " .. mode, 0, function(save) save.character.ui.renderMode = mode end)
      pass(c, 1)
      T.eq(c.win:GetRenderMode(), mode)
    end
    slash(c, "watch")
    T.eq(c.win:IsWatching(), true)
    stands(30)
    slash(c, "watch")
    T.eq(c.win:IsWatching(), false)
    local meta = c.db.capture.meta -- where the evidence goes (docs/client-checklist.md)
    T.deepEq({ meta.modelTests["990700"], #meta.bench.stages, meta.commTest.sends.WHISPER, meta.selftest.trigger },
      { 990701, 8, 0, "command" })
    T.deepEq(swims(c), fish)
    noErrors(c)
    pass(c, 1) -- the Watch view has gone, and with it the pause
    -- This one ends the session as it is typed: "a successful reload never gets here" (Capture/Probe.lua).
    local before, found, left = leaves(c), c.ns.Util.deepCopy({ meta.modelTests, meta.bench, meta.commTest }), nil
    c.ctl.api("ReloadUI", function() left = quits(c) end)
    answers("reloadtest", "the UI should reload now", 0, function(save) save.clock.lastLogout = c.env.GetServerTime() end)
    T.truthy(left, "it has called ReloadUI")
    c = reload(c, left)
    T.deepEq(state(c), before)
    meta = c.db.capture.meta
    T.deepEq({ meta.modelTests, meta.bench, meta.commTest, meta.reloadTest.result, meta.selftest.trigger },
      { found[1], found[2], found[3], "reloaded", "login" })
    T.eq(c.db.capture.sessions, 4, "logins of this story")
    noErrors(c)
  end)
end)

-- A save as the evidence build (account schema 4) wrote it, with six fish among what its probe recorded. Rows as Capture/Probe.lua has them.
local function evidence()
  local catches = {}
  for i, item in ipairs({ SKULL, SMALLFISH, SNAPPER, SMALLFISH, SKULL, MACKEREL, CATFISH, SMALLFISH }) do
    catches[i] = { itemID = item, qty = 1, quality = item == SKULL and 0 or 1, name = "A catch", slotType = 1, map = ELWYNN,
      ts = NOW - 86400 + 90 * i, gt = 100.5 + 90 * i, via = "LOOT_READY" }
  end
  return written({ schema = 4, settings = { afk = "watch", sound = false }, export = { seq = 3 }, capture = { enabled = true, meta = {},
    apiPresence = {}, events = {}, catches = catches, windows = {}, errors = {}, afk = {}, sessions = 2 } })
end

-- Another name, whose first two rolls are Sound and Hefty as well, and whose twelfth is an Epic fish.
T.describe("A first session on a save with six recorded fish", function()
  local c = login({ name = "Story605", saved = { AzerothAquariumDB = evidence() } })

  -- docs/design/gdd.md:249 (K70): "history only". docs/design/milestone-readiness.md:26: the first four in recorded order.
  T.it("begins with the four oldest of them, and with nothing earned", function()
    toggleTank(c)
    T.deepEq(numbers(c), { "Keeper 1 · 0 / 65", "0", "4/4" })
    local items = {}
    for id = 1, 4 do items[id] = resident(c, id).item end
    T.deepEq(items, { SMALLFISH, SNAPPER, SMALLFISH, MACKEREL })
    local recorded = {}
    for item, species in pairs(c.db.codex.species) do recorded[item] = { species.n, species.live, species.first } end
    local function kind(n, row) return { n, 0, { map = ELWYNN, ts = NOW - 86400 + 90 * row, who = 0 } } end
    T.deepEq(recorded, { [SMALLFISH] = kind(3, 2), [SNAPPER] = kind(1, 3), [MACKEREL] = kind(1, 6), [CATFISH] = kind(1, 7) },
      "the journal knows all six, and the first of each kind")
    T.deepEq({ c.db.counts.live, c.db.pity }, { 0, {} }, "no catch of R1 and no luck used up")
    press(c, c.bar.well)
    local list = rowsOf(c, { 1, 2, 3, 4 })
    for i, words in ipairs({ "In the tank", "4/4" }) do table.insert(list, i, words) end
    for _, words in ipairs({ "Reserve", "0/10" }) do list[#list + 1] = words end
    T.deepEq(listed(c), list)
    press(c, line(c, size(resident(c, 1))))
    T.truthy(sees(c, "From before the Living Barrel"), "where it is from")
    close(c, "AzerothAquariumResidentCard")
    close(c, "AzerothAquariumRoster")
    T.eq(stars(c), "0 of 3 stars")
    local old = loadstring("return " .. evidence())()
    T.deepEq({ c.db.settings.afk, c.db.settings.sound, c.db.export, c.db.capture.catches },
      { "watch", false, old.export, old.capture.catches }, "what the evidence build saved")
  end)

  T.it("pays the first live catch in full, though its kind was recorded, and keeps it in the Reserve of the full barrel", function()
    catch(c)
    pass(c, 1)
    T.deepEq(toast(c, "First for the Living Barrel"),
      { "First for the Living Barrel", "Raw Brilliant Smallfish", size(resident(c, 5)), "Common · To the Reserve" })
    T.deepEq({ resident(c, 5).at, resident(c, 5).origin.n }, { "reserve", 1 })
    T.deepEq(numbers(c), { "Keeper 2 · 28 / 92", "103", "4/4" })
  end)

  -- K70: old catches "fill Codex counts and firsts", so a grade that one of them had is no first any more. The star asks for a live fish.
  T.it("earns the second star with a Hefty one, which goes back as a repeat: one of the recorded fish was Hefty before it", function()
    T.eq(GRADES[resident(c, 3).grade], "Hefty")
    toggleTank(c)
    catch(c)
    toggleTank(c)
    T.deepEq(numbers(c), { "Keeper 3 · 31 / 128", "192", "4/4" }) -- milestone-readiness.md:48, and 1 of each for the restock
    T.eq(stars(c), "2 of 3 stars")
  end)

  T.it("sells the Banded Cask within 25 minutes, and the card brings a live fish out of the Reserve into it", function()
    toggleTank(c)
    saveUp(c)
    local before = glimmer(c)
    T.truthy(before >= 300, "enough")
    buys(c)
    T.eq(glimmer(c), before - 300)
    T.eq(numbers(c)[3], "4/6")
    press(c, c.bar.well)
    press(c, line(c, size(resident(c, 5))))
    local function comes()
      press(c, button(c, "To the tank"), function(save, now) arrives(save.aquarium.residents[5], now) end)
      T.eq(numbers(c)[3], "5/6")
      T.eq(hoverFish(c, 5)[4], "Content · 19 min left")
    end
    comes()
    press(c, button(c, "To the Reserve"), function(save) save.aquarium.residents[5].at = "reserve" end)
    T.eq(numbers(c)[3], "4/6")
    T.truthy(resident(c, 5).careSec > 0 and resident(c, 5).acc > 0, "it takes its care and what it has made along")
    comes()
    close(c, "AzerothAquariumResidentCard")
    press(c, c.bar.well)
  end)
  T.it("shows an Epic fish by its toast, and counts each of 15 catches once, beside the recorded ones", function()
    toggleTank(c)
    while c.caught < 12 do catch(c) end
    pass(c, 1)
    local epic
    for _, r in pairs(c.db.aquarium.residents) do if r.origin.n == 12 then epic = r end end
    T.deepEq(toast(c, "Epic catch"), { "Epic catch", "Raw Brilliant Smallfish", size(epic), "Epic · To the Reserve" })
    T.eq(c.db.pity.firstSheen, 1, "it is the account's first sheen too")
    while c.caught < 13 do catch(c) end
    pass(c, 1199 - c.db.clock.played) -- the recorded fish were fed for 20 minutes at the login
    T.deepEq({ #c.ctl.printed, c.ns.Living.View().hungry }, { 0, 0 })
    pass(c, 1)
    T.deepEq({ #c.ctl.printed, c.ns.Living.View().hungry }, { 1, 4 })
    while c.caught < 15 do catch(c) end
    pass(c, 5)
    countsOnce(c, { residents = 4, captured = 8 })
    noErrors(c)
  end)

  -- docs/design/gdd.md:183 (K4): a new arrival is fed for 20 minutes. :326: one line in the chat, and Feed all is free.
  T.it("says once that a fish gets hungry, and one click on Feed all ends it", function()
    T.deepEq(c.ctl.printed, { HUNGRY })
    toggleTank(c)
    pass(c, 1)
    T.truthy(hoverFish(c, 1)[4]:find("Peckish", 1, true), "its mood")
    feeds(c, 1) -- gdd.md:207
    pass(c, 1)
    T.eq(hover(c, c.bar.feed)[3], "The tank is fed")
    T.truthy(hoverFish(c, 1)[4]:find("Content", 1, true), "its mood after the meal")
  end)

  -- milestone-readiness.md:25: "A repeated load cannot grant currency, XP or residents again."
  T.it("is the same at the next two logins, and the export line goes on counting from the old one", function()
    for time = 1, 2 do
      local before, export = leaves(c), toExport(c, 6)
      c = reload(c)
      T.deepEq(state(c), before)
      T.eq(exported(c), export)
      T.deepEq({ c.db.schema, c.db.export.seq, #c.db.capture.catches }, { 7, 3 + time, 23 })
    end
    noErrors(c)
  end)
end)
