-- The fishing row played from the outside: twenty lines with a fish on each, and then what can come between, on the whole addon. It is the exit of
-- "the words", step 1 of the Line Home: "20 fish, each with one true line, with and without another fishing addon" (docs/design/fishing-moment.md
-- section 10; docs/design/owner-forks.md#decided-line-home-2026-12-25).
-- Only what a client and a player can do drives it: casts, loot and its receipts, misses, fights, portals, his gear, a /reload, clicks. It reads
-- what stands on the screen. What is true it takes from the save (docs/design/living-barrel.md section 1), never from the row's own files.
-- Evidence tier: stub-verified. No fishing has been recorded yet (P1, P14, P52): the loot's events are those of the synthetic fixtures under
-- fixtures/replay/. The end of a line, the misses and how a line outlives a /reload are what documents say.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local FISHING, POLE, SWORD = 7620, 6256, 25 -- Fishing's first rank (Data/FishingSpells.lua), a Fishing Pole, and no pole
local SMALLFISH, SNAPPER, MACKEREL, CATFISH, FRENZY = 6291, 6289, 6303, 6308, 6317 -- five fish of Data/Catalog.lua
local ELWYNN = 1429 -- a map whose page asks for the first of them alone (Data/Pages.lua)
local BOBBER, CHEST = 35591, 2843 -- the object of the four casts (Data/FishingSpells.lua), and another one
local COMBAT, MAP, ACTIVE = 0, 4, 2 -- Enum.AddOnRestrictionType and Enum.AddOnRestrictionState
local NOW = 1795000000 -- the server's time at 1000 of the client's clock

-- What the row says, by the table of fishing-moment.md section 4. Beside another fishing addon nobody knows a key. SILENT: he has switched it off.
local ALONE = { CAST = "[3] Cast", WAIT = "(right) Right-click the bobber at the splash", REELED = "Right-click the bobber at the splash" }
local BESIDE = { CAST = "Cast", WAIT = "Reel in at the splash", REELED = "Reel in at the splash" }
local SILENT = { CAST = "", WAIT = "", REELED = "" }
local CASTING, WISH = "Casting", " / A fish you have not met lives here."

-- The client -----------------------------------------------------------------------------------------------------------

-- The addon as the client loads it, read once: each login runs its files anew.
local FILES = {}
for path in io.lines("AzerothAquarium/AzerothAquarium.toc") do
  path = path:gsub("\\", "/")
  if path:match("%.lua$") then FILES[#FILES + 1] = assert(loadfile("AzerothAquarium/" .. path)) end
end

-- Notes in c.asked each function of the client that is called from now on, and each global that is read and is not there.
local function listen(c)
  local function hear(functions, prefix)
    for name, run in pairs(functions) do
      if type(run) == "function" and type(name) == "string" then
        functions[name] = function(...)
          c.asked[prefix .. name] = true
          return run(...)
        end
      end
    end
    setmetatable(functions, { __index = function(_, name)
      if prefix == "" and _G[name] ~= nil then functions[name] = _G[name] else c.asked[prefix .. tostring(name)] = true end
      return rawget(functions, name)
    end })
  end
  for name, value in pairs(c.env) do
    if type(value) == "table" and type(name) == "string" and name:find("^C_") then hear(value, name .. ".") end
  end
  hear(c.env, "")
end

local function rowOf(c) return rawget(c.env, "AzerothAquariumLine") end

-- What a player reads on the row: "[3] Cast", "(right) First line / Second line", "{6291} " before the words for a picture, "-" for nothing.
local function read(c)
  local f = rowOf(c)
  if not f or not f:IsVisible() or f:GetAlpha() == 0 then return "-" end
  local lines = {}
  for _, s in ipairs({ f.One, f.First, f.Name, f.Second }) do
    if s:IsShown() then lines[#lines + 1] = s:GetText() end
  end
  return (f.Icon:IsShown() and "{" .. f.Icon.Icon:GetTexture() .. "} " or "") .. (f.Cap:IsShown() and "[" .. f.Cap.KeyBind:GetText() .. "] " or "")
    .. (f.Mouse:IsShown() and "(right) " or "") .. table.concat(lines, " / ")
end

-- Whether a click stays on the row.
local function takesClicks(c)
  local calls = rowOf(c) and rowOf(c).__calls or {}
  for i = #calls, 1, -1 do if calls[i][1] == "EnableMouse" then return calls[i][2] end end
end

-- What each frame shows. c.log gets what the row says when that is new, as { time, text }. What must always hold: nothing stands in a
-- fight or an instance, a key is named only while it casts, and a click stays on no row but the closing line.
local function look(c)
  local text = read(c)
  if text ~= "-" then
    T.falsy(c.world.isLocked or c.world.isInside, "a row in a fight or an instance: " .. text)
    T.eq(takesClicks(c), text:find("^This trip: ") ~= nil, "whether a click stays on: " .. text)
  end
  if text:find("^%[3%]") then
    local isOut = c.ctl.channel and c.ctl.channel[3] > c.ctl.clock * 1000
    T.falsy(isOut or c.isLooting or c.ctl.equip[16] ~= POLE, "a key that does not cast now: " .. text)
  end
  if text ~= c.log[#c.log][2] then c.log[#c.log + 1] = { c.ctl.clock, text } end
end

-- The client tells its frames, in the order in which they were made or in the other one: it promises none.
local function fire(c, event, ...)
  for i = 1, #c.frames do
    local frame = c.frames[c.isBackward and #c.frames + 1 - i or i]
    local heard, run = frame.__events[event], frame:GetScript("OnEvent")
    if run and heard and (heard == true or heard[1] == (...)) then run(frame, event, ...) end
  end
end

-- One frame: each that is on the screen gets its OnUpdate, and then the player sees it.
local function draw(c, elapsed)
  for i = 1, #c.drawn do
    local update = c.drawn[i]:GetScript("OnUpdate")
    if update and c.drawn[i]:IsVisible() then update(c.drawn[i], elapsed) end
  end
  look(c)
end

-- An event, and the frame behind it.
local function happens(c, ...)
  fire(c, ...)
  draw(c, 0)
end

-- The time goes on until `at`, with a frame each quarter of a second.
local function to(c, at)
  while c.ctl.clock < at do
    local next_ = math.min(at, math.floor(c.ctl.clock * 4 + 1) / 4)
    local elapsed = next_ - c.ctl.clock
    c.ctl.advance(elapsed)
    c.ctl.clock = next_
    draw(c, elapsed)
  end
end
local function pass(c, seconds) to(c, c.ctl.clock + seconds) end

-- A login at 1000 with a pole in the hand and Fishing on key 3. opts:
--   words       what the row says: ALONE, BESIDE another fishing addon, or SILENT
--   saved       { [saved variable] = its value }, or nil on a fresh install
--   from        the session before a /reload: its clock, its line, his gear and his sums go on
--   isBackward  the frames hear each event in the other order
local function login(opts)
  local env, ctl = W.new()
  local from = opts.from
  local c = { env = env, ctl = ctl, words = opts.words, isBackward = opts.isBackward, world = {}, frames = {}, drawn = {}, asked = opts.asked or {}, sounds = {},
    casts = from and from.casts or 0, isWaiting = from and from.isWaiting }
  ctl.clock, ctl.zone.map, ctl.equip[16] = 1000, ELWYNN, POLE
  if from then ctl.clock, ctl.channel, ctl.equip[16] = from.ctl.clock + 4, from.ctl.channel, from.ctl.equip[16] end
  c.log = { { ctl.clock, "-" } }
  ctl.items[POLE], ctl.items[SWORD] = { instant = { POLE, "", "", "", 0, 2, 20 } }, { instant = { SWORD, "", "", "", 0, 2, 7 } }
  ctl.bars()
  ctl.known[FISHING], ctl.slots[3], ctl.keys = true, { "spell", FISHING }, { { "3", "ACTIONBUTTON3" } }
  ctl.addons.Angleur = opts.words == BESIDE -- one with a Forever version (docs/research/fishing-ui-addons.md)
  ctl.api("GetServerTime", function() return NOW + math.floor(ctl.clock - 1000) end)
  ctl.api("InCombatLockdown", function() return c.world.isLocked == true end)
  ctl.api("IsInInstance", function() return c.world.isInside == true, c.world.isInside and "party" or "none" end)
  ctl.api("C_RestrictedActions.GetAddOnRestrictionState", function(kind) return c.world[kind] or 0 end)
  ctl.api("C_Item.GetItemIconByID", function(id) return id end)
  ctl.api("PlaySound", function(kit) c.sounds[#c.sounds + 1] = { kit = kit, isWaiting = c.isWaiting, at = ctl.clock } end)
  ctl.api("C_XMLUtil.GetTemplateInfo", function(name) if name ~= "WowScrollBoxList" then return {} end end) -- the stub client has no such list
  env.LootFrame = env.CreateFrame("Frame", "LootFrame", env.UIParent)
  env.LootFrame:Hide()
  local create = env.CreateFrame
  env.CreateFrame = function(kind, name, parent, template)
    local frame, isListed = create(kind, name, parent, template), false
    c.frames[#c.frames + 1] = frame
    if template and template:find("Secure") then c.isSecure = true end
    if kind == "Slider" then frame.GetThumbTexture = function() return W.newWidget("Texture", nil, frame) end end -- the stub client has none
    local setScript = frame.SetScript
    rawset(frame, "SetScript", function(self, script, run)
      if script == "OnUpdate" and not isListed then isListed, c.drawn[#c.drawn + 1] = true, self end
      return setScript(self, script, run)
    end)
    return frame
  end
  for name, value in pairs(opts.saved or {}) do env[name] = env.CopyTable(value) end
  listen(c)
  c.ns = {}
  for _, chunk in ipairs(FILES) do setfenv(chunk, env)("AzerothAquarium", c.ns) end
  fire(c, "ADDON_LOADED", "AzerothAquarium")
  fire(c, "PLAYER_LOGIN")
  fire(c, "PLAYER_ENTERING_WORLD", from == nil, from ~= nil) -- isInitialLogin, isReloadingUi
  happens(c, "LOADING_SCREEN_DISABLED")
  c.db = env.AzerothAquariumDB
  c.trip = { home = 0, restocked = 0, from = c.db.wallet.glimmer }
  return c
end

-- No error, no call that the client refused, no frame that takes keys or acts for the player, and no sound of ours from cast to loot, which could be
-- taken for the bite (docs/design/fishing-moment.md section 4).
local TAKES = { SetAttribute = true, EnableKeyboard = true, SetPropagateKeyboardInput = true, EnableGamePadButton = true, EnableGamePadStick = true }
local function isClean(c)
  for _, err in ipairs(c.db.capture.errors) do error(tostring(err.where) .. ": " .. tostring(err.msg)) end
  T.deepEq(c.ctl.errors, {})
  T.deepEq(c.ns.Env.failures, {}, "a call that the client refused")
  T.falsy(c.isSecure, "a secure frame")
  for _, frame in ipairs(c.frames) do
    for _, call in ipairs(frame.__calls) do T.falsy(TAKES[call[1]], call[1]) end
  end
  for _, sound in ipairs(c.sounds) do T.falsy(sound.isWaiting, "a sound from cast to loot, at " .. sound.at) end
end

-- What the client writes at the end of a session, for the next one.
local function savesOf(c)
  local saved = {}
  for _, name in ipairs({ "AzerothAquariumDB", "AzerothAquariumCharDB", "AzerothAquariumExport" }) do
    saved[name] = rawget(c.env, name)
  end
  return saved
end
-- A save in which he has unticked "Fishing row" (tests/test_options.lua).
local SWITCHED_OFF = savesOf(login({ words = ALONE }))
SWITCHED_OFF.AzerothAquariumDB.settings.line = false

-- At the water ---------------------------------------------------------------------------------------------------------

-- He presses 3, and the line is out at once: the cast takes no time, and its channel lasts 30 s (docs/research/fishing-ui-addons.md section 10).
local function sends(c)
  c.casts, c.isWaiting = c.casts + 1, true
  happens(c, "UNIT_SPELLCAST_SENT", "player", "", "Cast-3-" .. c.casts, FISHING)
end
local function goesOut(c)
  c.ctl.channel = { "Fishing", c.ctl.clock * 1000, (c.ctl.clock + 30) * 1000, FISHING }
  happens(c, "UNIT_SPELLCAST_CHANNEL_START", "player", nil, FISHING) -- the castGUID of a channel is always nil (docs/research/forever-api.md)
end
local function cast(c)
  sends(c)
  goesOut(c)
end

-- The line is over, whatever ended it: his click on the bobber, with loot or a miss to come, or anything else.
local function stop(c)
  if not c.ctl.channel then return end
  c.ctl.channel = nil
  happens(c, "UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, FISHING)
end
local function breaks(c)
  c.isWaiting = false
  stop(c)
end

-- The client's red line of text (P14).
local function complains(c, words)
  c.isWaiting = false
  happens(c, "UI_ERROR_MESSAGE", 1, words)
end

local function linkOf(c, item)
  local kind = c.ns.Catalog.byID[item]
  return ("|cnIQ%d:|Hitem:%d::::::::39:1490:::::::::|h[%s]|h|r"):format(kind.quality, item, kind.name)
end
-- What a slot of the loot holds: count of this item, out of the bobber of the newest cast unless it is another object.
local function slot(c, item, count, object)
  local kind = c.ns.Catalog.byID[item]
  local guid = ("GameObject-0-1-2-3-%d-00000B%04d"):format(object or BOBBER, c.casts)
  return { link = linkOf(c, item), name = kind.name, qty = count or 1, quality = kind.quality, texture = kind.icon, sources = { guid, count or 1 } }
end

local function opens(c, event, isAuto, isFishing, slots)
  c.isWaiting = false
  c.ctl.loot, c.isLooting = { isFishing = isFishing, slots = slots }, slots[1] and slots[1].sources[1]:find("-" .. BOBBER .. "-", 1, true) ~= nil
  if event == "LOOT_OPENED" then c.env.LootFrame:Show() end
  happens(c, event, isAuto, false)
end
-- One LOOT_CLOSED. left: what the client still shows then, though the window goes.
local function closes(c, left)
  c.env.LootFrame:Hide()
  c.ctl.loot = left and { isFishing = false, slots = left } or nil
  happens(c, "LOOT_CLOSED")
  c.ctl.loot, c.isLooting = nil, false
end

local GRADES = { "Runt", "Slight", "Sound", "Hefty", "Prize", "Colossal", "Lunker" } -- docs/design/gdd.md:192, :220
local TIERS = { [3] = "Rare", [4] = "Epic", [5] = "Legendary" } -- gdd.md:193
local PLACES = { display = "Joined the tank", reserve = "To the Reserve", restock = "Restocked" }
local STARS = { "First star", "Second star", "Third star" }

-- Whether the journal has this bit (docs/design/living-barrel.md section 1, `codex`).
local function has(mask, bit) return math.floor(mask / bit) % 2 == 1 end

local function starsOf(c) return c.db.codex.pages.elwynn and c.db.codex.pages.elwynn.stars or 0 end

-- "You receive loot", and what the save then has of it. Returns the row that each unit would have by that, or an empty list when it counted
-- nothing. A unit out of a stack goes without its Glimmer, of which the save has only the sum.
local function receives(c, item, count)
  local log, wallet, stars, known = c.db.logs.catchLog, c.db.wallet.glimmer, starsOf(c), c.db.codex.species[item]
  local firstLive = not known or known.live == 0
  local first, isKnown, grades, sheens = #log + 1, known ~= nil, known and known.grades or 0, known and known.sheens or 0
  happens(c, "CHAT_MSG_LOOT", "You receive loot: " .. linkOf(c, item) .. (count > 1 and "x" .. count or "."), "", "", "", "", "", 0, 0, "", 0, 1,
    c.ctl.playerGUID)
  local rows = {}
  for i = first, #log do
    local id, grade, q, place = log[i]:match("^%d+;%d+;fish;(%d+);(%d+);%d+;(%d+);(%a+);" .. ELWYNN .. "$")
    grade, q = tonumber(grade), tonumber(q)
    T.eq(tonumber(id), item, "what the save has of it")
    local isStar = stars < starsOf(c) and (stars == 0 or grade >= 4) -- the page asks for one species, and then for a Hefty one (gdd.md:191, K12)
    -- First evening 2E (owner-forks.md, December 29). A small grade alone no longer means "No room".
    local isWanted = firstLive or grade >= 4 and not has(grades, 2 ^ (grade - 1))
      or c.db.codex.species[item].sheens > sheens or q >= 3 or grade == 7
    firstLive = false
    if not has(grades, 2 ^ (grade - 1)) then grades = grades + 2 ^ (grade - 1) end
    local special = not isKnown and "New species" or isStar and STARS[starsOf(c)] or GRADES[grade] == "Lunker" and "Lunker" or TIERS[q]
    isKnown, stars = true, isStar and starsOf(c) or stars
    local glimmer = place == "restock" and count == 1 and (", +%d Glimmer"):format(c.db.wallet.glimmer - wallet) or ""
    rows[#rows + 1] = ("{%d} %s / %s%s%s%s"):format(item, c.ns.Catalog.byID[item].name, special and special .. " · " or "",
      special ~= "Lunker" and GRADES[grade] .. " · " or "", place == "restock" and isWanted and "No room: restocked" or PLACES[place], glimmer)
    local sum = place == "restock" and "restocked" or "home"
    c.trip[sum] = c.trip[sum] + 1
  end
  return rows
end

-- What the trip brought, by the save.
local function closing(c)
  local parts = {}
  for _, sum in ipairs({ "home", "restocked" }) do if c.trip[sum] > 0 then parts[#parts + 1] = c.trip[sum] .. " " .. sum end end
  return ("This trip: %s / +%d Glimmer"):format(table.concat(parts, ", "), c.db.wallet.glimmer - c.trip.from)
end

-- What he has in his main hand.
local function takes(c, item)
  c.ctl.equip[16] = item
  happens(c, "PLAYER_EQUIPMENT_CHANGED", 16, item == nil)
end

-- Twenty lines ---------------------------------------------------------------------------------------------------------

-- What a longer pause of a fixture is cut to: between two lines, when a catch's row and the wait for a receipt are over, and with a line out.
local PAUSE, WAITED = 3.25, 1.5

-- A capture under fixtures/replay/ as the steps of a player and his client: { at, does = "cast" or an event's name, line = its window, ev = what the
-- event brought }. Each receipt has the line that the capture's verdict gives it, or none: a chest's.
local function stepsOf(name)
  local file, steps, casts, owners = {}, {}, {}, {}
  setfenv(assert(loadfile("fixtures/replay/" .. name .. ".lua")), file)()
  local function add(step)
    step.i = #steps
    steps[#steps + 1] = step
  end
  local windows = file.AzerothAquariumDB.capture.windows
  for i, window in ipairs(windows) do
    if not casts[window.cast.t] then add({ at = window.cast.t, does = "cast", line = i }) else window.isChest = true end
    casts[window.cast.t] = true
    for _, verdict in ipairs(window.verdicts or {}) do if verdict.confirmed then owners[verdict.t .. " " .. verdict.itemID] = i end end
  end
  for i, window in ipairs(windows) do
    for _, ev in ipairs(window.ev) do
      local line = i
      if ev.e == "CHAT_MSG_LOOT" then line = owners[ev.t .. " " .. ev.itemID] end
      if not ev.e:find("^UNIT_") then add({ at = ev.t, does = ev.e, line = line, ev = ev, isChest = window.isChest }) end
    end
  end
  table.sort(steps, function(a, b) return a.at < b.at or a.at == b.at and a.i < b.i end)
  return steps
end
local ON, OFF, LATE = stepsOf("auto-loot-on"), stepsOf("auto-loot-off"), stepsOf("late-receipt")

-- What the row is to say next. What it says already is no news.
local function expects(c, text)
  if c.words ~= SILENT and text ~= c.want[#c.want] then c.want[#c.want + 1] = text end
end

-- Plays one of them from now on, with these fish of the catalogue for the fixture's three items, and notes what the row is to say.
local function plays(c, steps, fish)
  local kinds = { [990001] = fish[1], [990002] = fish[2], [990003] = fish[3] }
  local last, lines = steps[1].at - PAUSE, {}
  for _, step in ipairs(steps) do
    local isOut, ev = c.ctl.channel ~= nil, step.ev
    pass(c, math.min(step.at - last, isOut and WAITED or PAUSE))
    if step.at - last >= PAUSE and not isOut and c.casts > 0 then expects(c, c.words.CAST) end
    last = step.at
    if step.does == "cast" then
      expects(c, CASTING)
      cast(c)
      lines[step.line] = c.casts
    elseif step.does == "LOOT_READY" or step.does == "LOOT_OPENED" then
      local slots = {}
      for i, one in ipairs(ev.slots) do slots[i] = slot(c, kinds[one.itemID], one.qty, step.isChest and CHEST) end
      if isOut then
        expects(c, c.words.WAIT)
        expects(c, c.words.REELED)
      end
      if not c.isStopLate then stop(c) end
      opens(c, step.does, ev.autoLoot, ev.isFishing, slots)
      stop(c)
      c.slots = slots
    elseif step.does == "LOOT_SLOT_CLEARED" then
      happens(c, "LOOT_SLOT_CLEARED", ev.slot)
      table.remove(c.slots, ev.slot)
    elseif step.does == "LOOT_CLOSED" then
      closes(c, ev.n > 0 and c.slots or nil)
    else
      T.eq(#c.log, #c.want, "rows before the receipt")
      local rows = receives(c, kinds[ev.itemID], ev.count)
      T.eq(#rows, step.line and ev.count or 0, "what counts of it")
      if step.line and lines[step.line] == c.casts then -- no newer line is out
        c.shown = c.shown + 1
        local text = read(c)
        if #rows == 2 and c.words ~= SILENT then -- one row for both, with the better one's words
          local said = text:gsub(", %+%d+ Glimmer", "")
          T.truthy(said == rows[1] .. " · and 1 more" or said == rows[2] .. " · and 1 more", text)
        end
        expects(c, rows[2] and text or rows[1])
      elseif step.line then
        c.late = c.late + 1
      end
      T.eq(#c.log, #c.want, "rows with the receipt")
    end
  end
end

-- What the row said since the login is what it was to say, one after the other, and nothing else.
local function saidSo(c)
  for i = 1, math.max(#c.log, #c.want) do
    local at, text = unpack(c.log[i] or {})
    T.eq(text, c.want[i], ("row %d, at %s"):format(i, tostring(at)))
  end
end

-- Beginning from now: how the row goes on, as { seconds, text, ... }. What it says already is no news. Nothing, when he has switched it off.
local function begins(c) c.first, c.start = #c.log + 1, c.ctl.clock end
local function tells(c, ...)
  local got, want, last = {}, {}, c.log[c.first - 1][2]
  for i = c.first, #c.log do got[#got + 1] = ("%g %s"):format(c.log[i][1] - c.start, c.log[i][2]) end
  for i = 1, c.words ~= SILENT and select("#", ...) or 0, 2 do
    local at, text = select(i, ...)
    if text ~= last then want[#want + 1], last = ("%g %s"):format(at, text), text end
  end
  T.eq(table.concat(got, "; "), table.concat(want, "; "))
end

-- The three ways in which all that follows is played. asked: what each asked of the client.
local WAYS = { { name = "with the row alone", words = ALONE, asked = {} }, { name = "beside another fishing addon", words = BESIDE, isBackward = true, asked = {} },
  { name = "with the row switched off", words = SILENT, saved = SWITCHED_OFF, asked = {} } }

local FISH = { { SMALLFISH, SNAPPER }, { MACKEREL, CATFISH }, { FRENZY, SMALLFISH }, { SNAPPER, MACKEREL } }
T.describe("Twenty lines", function()
  -- A round is the five lines of the first two fixtures. In every other one a line's end is told behind its loot. The last fixture has the two
  -- receipts that come when the next line is out.
  local function played(way, rounds)
    local c = login(way)
    c.want, c.shown, c.late = { "-" }, 0, 0
    expects(c, c.words.CAST .. WISH)
    for i = 1, rounds do
      c.isStopLate = i % 2 == 0
      plays(c, ON, FISH[i])
      plays(c, OFF, FISH[i])
    end
    T.deepEq({ c.shown, c.late, c.trip.home + c.trip.restocked }, { 5 * rounds, 0, 6 * rounds }, "the lines, and the fish on them")
    plays(c, LATE, { CATFISH, FRENZY, SMALLFISH })
    T.deepEq({ c.shown, c.late, c.trip.home + c.trip.restocked }, { 5 * rounds + 1, 2, 6 * rounds + 3 }, "two of the last three came too late for a row")
    pass(c, PAUSE)
    expects(c, c.words.CAST)
    takes(c, SWORD)
    expects(c, closing(c))
    saidSo(c)
    isClean(c)
  end

  T.it("have one true row for each fish", function() played(WAYS[1], 4) end)
  T.it("have it beside another fishing addon too", function() played(WAYS[2], 4) end)
  T.it("have none with the row switched off, and each fish counts", function() played(WAYS[3], 1) end)
end)

-- What comes between ----------------------------------------------------------------------------------------------------

-- A fish with auto-loot on, up to its receipt. The gaps are those of auto-loot-on.lua to the next eighth of a second, so that times stay whole.
local function bites(c, item)
  stop(c)
  opens(c, "LOOT_READY", true, true, { slot(c, item) })
  happens(c, "LOOT_SLOT_CLEARED", 1)
  pass(c, 0.125)
  closes(c)
  closes(c)
  pass(c, 0.125)
  return receives(c, item, 1)[1]
end

-- A fight or an instance, as the client tells of them: the warning of a fight comes before anything else says so (docs/research/
-- fishing-ui-addons.md section 10), and an instance turns on the Map restriction (docs/research/instance-signals.md section 1.1).
local function restrict(c, kind, is)
  c.world[kind] = is and ACTIVE or 0
  fire(c, "ADDON_RESTRICTION_STATE_CHANGED", kind, c.world[kind])
end
local function fight(c, is)
  if not is then c.world.isLocked = false end
  fire(c, is and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
  c.world.isLocked = is
  restrict(c, COMBAT, is)
  draw(c, 0)
end
local function cross(c, is)
  happens(c, "LOADING_SCREEN_ENABLED")
  breaks(c)
  fire(c, "PLAYER_LEAVING_WORLD")
  c.world.isInside = is
  restrict(c, MAP, is)
  fire(c, "PLAYER_ENTERING_WORLD", false, false)
  happens(c, "LOADING_SCREEN_DISABLED")
end

-- He clicks on the closing line, and the trip panel says the same.
local function clicks(c)
  T.eq(read(c), closing(c))
  T.eq(takesClicks(c), true)
  rowOf(c):GetScript("OnClick")(rowOf(c), "LeftButton")
  local panel, caught = c.env.AzerothAquariumTripFrame, 0
  T.truthy(panel:IsVisible())
  for _, line in ipairs(c.frames) do
    if rawget(line, "Count") and line:IsVisible() and line:GetParent() == panel.List and line.Name:GetText() ~= "Unconfirmed catch" then
      caught = caught + (tonumber(line.Count:GetText():match("%d+")) or 1)
    end
  end
  T.eq(caught, c.trip.home + c.trip.restocked)
  T.eq(panel.Coins.Count:GetText(), tostring(c.db.wallet.glimmer - c.trip.from))
end

-- The toast on the screen: the one button that is 276 wide.
local function toastOf(c)
  for _, frame in ipairs(c.frames) do
    if frame:GetObjectType() == "Button" and frame:GetWidth() == 276 and frame:IsVisible() and frame:GetAlpha() > 0 then return frame end
  end
end

local EARLY, AWAY, SKILL = "That was early. Wait for the splash.", "It got away.", " / More fishing skill helps."

for _, way in ipairs(WAYS) do
  T.describe("A day at the water, " .. way.name, function()
    local c = login(way)
    local w = way.words

    T.it("a click too early", function()
      begins(c)
      pass(c, 1)
      cast(c)
      pass(c, 5)
      complains(c, c.env.ERR_FISH_NOT_HOOKED)
      stop(c)
      pass(c, 2)
      cast(c)
      pass(c, 2)
      tells(c, 0.25, w.CAST .. WISH, 1, CASTING, 2, w.WAIT, 6, EARLY, 8, CASTING, 9, w.WAIT)
    end)

    T.it("two fish that get away", function()
      begins(c)
      stop(c)
      complains(c, c.env.ERR_FISH_ESCAPED)
      pass(c, 4)
      cast(c)
      pass(c, 4)
      complains(c, c.env.ERR_FISH_ESCAPED)
      stop(c)
      pass(c, 4)
      tells(c, 0, w.REELED, 0, AWAY .. SKILL, 3, w.CAST, 4, CASTING, 5, w.WAIT, 8, AWAY, 11, w.CAST)
    end)

    T.it("a line that runs out", function()
      begins(c)
      cast(c)
      pass(c, 30)
      breaks(c)
      pass(c, 11)
      tells(c, 0, CASTING, 1, w.WAIT, 30, w.CAST, 40, "-")
    end)

    -- He takes his time over a loot window. What the client does with it when he casts is not known (P1): here it refuses the first one, and the
    -- second closes the window, with the fish in it.
    T.it("a cast into the loot", function()
      begins(c)
      cast(c)
      pass(c, 3)
      stop(c)
      local slots = { slot(c, SNAPPER) }
      opens(c, "LOOT_READY", false, false, slots)
      opens(c, "LOOT_OPENED", false, true, slots)
      pass(c, 2)
      sends(c)
      pass(c, 0.25)
      happens(c, "UNIT_SPELLCAST_FAILED", "player", "Cast-3-" .. c.casts, FISHING)
      pass(c, 0.75)
      sends(c)
      closes(c, slots)
      closes(c) -- the last one of a window came with no slot left (fixtures/captures)
      goesOut(c)
      pass(c, 5)
      local row = bites(c, SMALLFISH)
      pass(c, 3.75)
      tells(c, 0.25, CASTING, 1, w.WAIT, 3, w.REELED, 5, CASTING, 5.25, w.REELED, 6, CASTING, 7, w.WAIT, 11, w.REELED, 11.25, row, 14.25, w.CAST)
    end)

    T.it("a fight in the middle of a line, and one that begins before the receipt", function()
      begins(c)
      cast(c)
      pass(c, 2)
      fight(c, true)
      pass(c, 1)
      breaks(c)
      pass(c, 4)
      fight(c, false)
      pass(c, 1)
      cast(c)
      pass(c, 2)
      stop(c)
      opens(c, "LOOT_READY", true, true, { slot(c, SMALLFISH) })
      happens(c, "LOOT_SLOT_CLEARED", 1)
      closes(c)
      fight(c, true)
      T.eq(#receives(c, SMALLFISH, 1), 1, "it counts")
      pass(c, 5)
      fight(c, false)
      pass(c, 11)
      tells(c, 0, CASTING, 1, w.WAIT, 2, "-", 7.25, w.CAST, 8, CASTING, 9, w.WAIT, 10, w.REELED, 10, "-", 15.25, w.CAST, 25, "-")
    end)

    T.it("an instance, and what he caught there", function()
      begins(c)
      cast(c)
      pass(c, 2)
      cross(c, true)
      pass(c, 2)
      cast(c)
      pass(c, 2)
      T.truthy(bites(c, SMALLFISH), "it counts")
      pass(c, 5)
      cross(c, false)
      local trip = closing(c)
      pass(c, 11)
      tells(c, 0.25, CASTING, 1, w.WAIT, 2, "-", 12, trip, 16, w.CAST, 22, "-")
    end)

    -- docs/design/fishing-moment.md section 4: "None of ours from cast to loot: a splash in the tank could be taken for the bite."
    T.it("a new kind of fish that reaches the bags when the next line is out", function()
      begins(c)
      cast(c)
      pass(c, 2)
      stop(c)
      opens(c, "LOOT_READY", true, true, { slot(c, FRENZY) })
      happens(c, "LOOT_SLOT_CLEARED", 1)
      closes(c)
      cast(c)
      pass(c, 0.5)
      local sounds = #c.sounds
      T.truthy(receives(c, FRENZY, 1)[1]:find("New species", 1, true))
      pass(c, 0.5)
      T.truthy(toastOf(c), "its toast is there")
      T.eq(#c.sounds, sounds, "without a sound")
      pass(c, 9)
      local row = bites(c, CATFISH)
      pass(c, 0.25)
      T.truthy(toastOf(c), "and so is the next one's")
      T.eq(#c.sounds, sounds + 1, "with a sound")
      tells(c, 0.25, CASTING, 1, w.WAIT, 2, w.REELED, 2, CASTING, 3, w.WAIT, 12, w.REELED, 12.25, row)
    end)

    T.it("the pole taken off in the middle of a line, and a click on what the trip brought", function()
      begins(c)
      pass(c, 0.5)
      cast(c)
      pass(c, 2)
      takes(c, SWORD)
      breaks(c)
      pass(c, 1)
      if w ~= SILENT then clicks(c) end
      pass(c, 4)
      tells(c, 0.5, CASTING, 1.5, w.WAIT, 2.5, closing(c), 6.5, "-")
    end)

    -- The trip begins anew with it, as the trip panel's does.
    T.it("a /reload in the middle of a line", function()
      takes(c, POLE)
      cast(c)
      pass(c, 5)
      local before = c.env.CopyTable(c.db)
      happens(c, "PLAYER_LEAVING_WORLD")
      happens(c, "PLAYER_LOGOUT")
      isClean(c)
      c = login({ words = w, isBackward = way.isBackward, asked = way.asked, saved = savesOf(c), from = c })
      before.clock.lastLogout = c.db.clock.lastLogout
      for _, name in ipairs({ "schema", "seed", "clock", "wallet", "keeper", "counts", "pity", "rested", "kinship", "aquarium", "codex", "logs", "settings" }) do
        T.deepEq(c.db[name], before[name], name)
      end
      T.truthy(#c.db.logs.catchLog >= 5 and next(c.db.aquarium.residents) and c.db.wallet.glimmer > 0, "there was something to lose")
      begins(c)
      pass(c, 3)
      local row = bites(c, MACKEREL)
      pass(c, 1)
      takes(c, SWORD)
      pass(c, 5)
      tells(c, 0.25, w.WAIT, 3, w.REELED, 3.25, row, 4.25, closing(c), 8.25, "-")
    end)

    -- Five played minutes after his last catch (docs/design/gdd.md:225, K46). In a dev build "/aquarium fast" lets 20 of them pass in one.
    T.it("the end of the trip by itself, and a click on what it brought", function()
      takes(c, POLE)
      c.ctl.slash("fast")
      begins(c)
      cast(c)
      pass(c, 2)
      local row = bites(c, SNAPPER)
      pass(c, 15)
      if w ~= SILENT then clicks(c) end
      pass(c, 5)
      tells(c, 0.25, CASTING, 1, w.WAIT, 2, w.REELED, 2.25, row, 5.25, w.CAST, 15.25, "-", 16.75, closing(c), 20.75, "-")
    end)

    T.it("without an error", function() isClean(c) end)
  end)
end

-- What the row asks of the client that the addon without it does not, in all that was played above: it reads, and changes nothing.
T.describe("The row", function()
  local function words(text)
    local set = {}
    for word in text:gmatch("%S+") do set[word] = true end
    return set
  end

  T.it("asks the client only for what reads", function()
    local own = {}
    for name in pairs(WAYS[1].asked) do
      if not WAYS[3].asked[name] and not name:find("^AzerothAquarium") then own[name] = true end -- our saved variables are there from the start in the third
    end
    T.deepEq(own, words([[C_ActionBar.FindSpellActionButtons C_ActionBar.IsUsableAction C_AddOns.IsAddOnLoaded GetBindingAction GetBindingKey GetBindingText
      GetCurrentKeyBoardFocus IsBindingForGamePad IsFalling IsMounted IsPlayerMoving UnitCastingInfo UnitIsDeadOrGhost
      PlayerCastingBarFrame CoinPickupFrame QuickKeybindFrame StackSplitFrame
      LARGE_NUMBER_SEPERATOR]])) -- the last one is the trip panel's, which his click opened
  end)

  T.it("leaves the whole addon without a call that casts, loots, uses, or sets a key or a setting", function()
    local READS = words("C_CVar.GetCVar GetBindingAction GetBindingKey GetBindingText IsBindingForGamePad")
    local heard = 0
    for _, way in ipairs(WAYS) do
      for name in pairs(way.asked) do
        heard = heard + 1
        for _, change in ipairs({ "Set%u", "Binding", "CVar", "Cast%u", "Use%u", "AutoLoot", "Interact", "Target", "Equip", "Attack", "Macro", "^Pickup", "^LootSlot$",
          "^CloseLoot$" }) do T.truthy(READS[name] or not name:find(change), name) end
      end
    end
    T.truthy(heard > 200)
  end)
end)
