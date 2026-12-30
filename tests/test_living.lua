-- ns.Living (Adapters/Living.lua) and what Main.lua starts with it: a confirmed catch becomes a saved resident that swims.
-- Implements docs/design/owner-forks.md#decided-catch-types-2026-12-01. The names and events are docs/design/living-barrel.md
-- sections 2 to 5; docs/design/gdd.md:259 and docs/design/milestone-readiness.md:28 say what counts as a catch.
-- Evidence tier: stub-verified. Items are real rows of Data/Catalog.lua or 99xxxx. A login takes 25 ms here, so the tests of one
-- group share a client and run in their order.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local SMALLFISH, MACKEREL, SKULL = 6291, 6303, 6301
local UNLISTED = 990009 -- a raw fish (class 7/8) that the catalogue lacks
local ELWYNN = 1429
local NOW = 1795000000 -- the server's time, and the PC's
local NAME = { first = "Firstname", last = "Lastname" } -- a made-up character

local EVENTS = { "LIVING_CATCH", "LIVING_LEVELS", "LIVING_CHANGED", "LIVING_MOTES", "LIVING_FISHING", "LIVING_REMINDER" }

local function copy(value)
  if type(value) ~= "table" then return value end
  local out = {}
  for k, v in pairs(value) do out[k] = copy(v) end
  return out
end

-- Logs in on what the last session saved. `heard` keeps every Living event, in order: { name, its argument }.
-- before(ns, ctl): what is otherwise than usual, before the addon starts.
local function login(saved, before)
  local env, ctl = W.new()
  ctl.zone.map, ctl.serverTime = ELWYNN, NOW
  ctl.clock = 1000.0625
  ctl.api("UnitFullName", function() return NAME.first, NAME.last end)
  ctl.api("UnitClass", function() return "Mage", "MAGE", 8 end)
  ctl.api("UnitRace", function() return "Gnome", "Gnome", 7 end)
  local ns = W.loadAddon(env, nil, saved)
  if before then before(ns, ctl) end
  ctl.fire("ADDON_LOADED", "AzerothAquarium")
  ctl.fire("PLAYER_LOGIN")
  ctl.tickers[1]:Cancel() -- Adapters/Ticker.lua's second (tests/test_ticker.lua). Here a test brings each one itself: pass()
  local c = { env = env, ctl = ctl, ns = ns, heard = {}, db = env.AzerothAquariumDB }
  for _, event in ipairs(EVENTS) do
    ns.bus:On(event, function(arg) c.heard[#c.heard + 1] = { event, arg } end)
  end
  return c
end

-- The tables of a save that hold the tank.
local function living(db)
  local out = {}
  for _, name in ipairs({ "seed", "clock", "wallet", "keeper", "counts", "pity", "rested", "kinship", "aquarium", "codex", "logs" }) do
    out[name] = db[name]
  end
  return out
end

-- One loot window of the fishing bobber, through Adapters/Catch.lua. receipts = false: the bags were full. c.heard then holds
-- what this window caused and nothing else.
local function fish(c, items, receipts)
  local slots = {}
  for i, item in ipairs(items) do
    slots[i] = { link = "|cnIQ1:|Hitem:" .. item.id .. "::|h[A catch]|h|r", name = "A catch", qty = item.qty or 1,
      quality = item.quality or 1, texture = 1 }
  end
  c.heard = {}
  c.ctl.loot = { isFishing = true, slots = slots }
  c.ctl.fire("LOOT_READY", true)
  for i = 1, #slots do c.ctl.fire("LOOT_SLOT_CLEARED", i) end
  c.ctl.loot = nil
  c.ctl.fire("LOOT_CLOSED")
  if receipts ~= false then
    for _, item in ipairs(items) do
      local times = (item.qty or 1) > 1 and "x" .. item.qty or ""
      c.ctl.fire("CHAT_MSG_LOOT", ("You receive loot: |cnIQ1:|Hitem:%d::::::::|h[A catch]|h|r%s."):format(item.id, times),
        "", "", "", "", "", 0, 0, "", 0, 1, c.ctl.playerGUID)
    end
  end
  c.ctl.advance(10) -- past the receipt's time, and past what counts as the same window
end

-- The names of the events heard, in order.
local function names(c)
  local out = {}
  for i, e in ipairs(c.heard) do out[i] = e[1] end
  return table.concat(out, " ")
end

-- The ids of the fish in the water, in order.
local function swimming(c)
  local ids = {}
  for i, s in ipairs(c.ns.tank.swimmers) do ids[i] = s.id end
  return table.concat(ids, " ")
end

-- One call of ns.Living: its two answers, and the events it caused.
local function act(c, name, ...)
  c.heard = {}
  local ok, more = c.ns.Living[name](...)
  return { ok = ok, more = more, heard = names(c) }
end

-- Seconds of played time, one call for each, as Adapters/Ticker.lua brings them. Returns the events: { second, name, argument }.
local function pass(c, seconds)
  local out = {}
  for i = 1, seconds do
    c.heard = {}
    c.ns.Living.Step(1)
    for _, e in ipairs(c.heard) do out[#out + 1] = { i, e[1], e[2] } end
  end
  return out
end

local function only(events, name)
  local out = {}
  for _, e in ipairs(events) do if e[2] == name then out[#out + 1] = e end end
  return out
end

local function errorsAt(db, where)
  local out = {}
  for _, e in ipairs(db.capture.errors) do if e.where == where then out[#out + 1] = e.msg end end
  return out
end

local PLAYED -- a save of ours after some play, for the tests below that log in on one

T.describe("A confirmed catch", function()
  local c = login()

  -- docs/design/gdd.md:259: a catch counts once its receipt is seen. The Probe's CATCH only records evidence.
  T.it("is the only way in: an unconfirmed catch and the Probe's CATCH give nothing", function()
    fish(c, { { id = SMALLFISH } }, false)
    c.ns.bus:Emit("CATCH", { itemID = SMALLFISH, qty = 1, item = { classID = 7, subClassID = 8 } })
    T.deepEq(c.heard, {})
    T.eq(c.db.counts.live, 0)
    T.eq(next(c.db.aquarium.residents), nil)
    T.eq(#c.db.capture.catches, 1, "the first is still evidence")
    T.eq(swimming(c), "")
  end)

  T.it("is one saved resident, one LIVING_CATCH and one fish in the water", function()
    c.env.time = function() return NOW + 77 end -- the PC's clock is wrong
    fish(c, { { id = SMALLFISH } })
    T.eq(names(c), "LIVING_CATCH LIVING_LEVELS LIVING_CHANGED")
    local result = c.heard[1][2]
    T.deepEq({ result.item, result.n, result.action, result.map, result.ts }, { SMALLFISH, 1, "display", ELWYNN, NOW })
    T.eq(c.db.aquarium.residents[1].item, SMALLFISH)
    T.deepEq(c.db.aquarium.residents[1].origin, { map = ELWYNN, ts = NOW, n = 1, who = 8007 })
    T.eq(c.db.aquarium.nextId, 2)
    T.eq(swimming(c), "1")
  end)

  T.it("wears the species' own picture, name and item quality, and shows what the fish is", function()
    local s, row, entry = c.ns.tank.swimmers[1], c.ns.Living.View().display[1], c.ns.Catalog.byID[SMALLFISH]
    T.deepEq({ s.itemID, s.name, s.icon, s.quality }, { SMALLFISH, entry.name, entry.icon, entry.quality })
    T.deepEq({ s.q, s.grade, s.styleName, s.mood, s.sheen, s.lunker },
      { row.q, row.grade, row.style, "content", row.sheen, row.lunker })
  end)

  -- docs/design/keepers-path.md:146: "A catch made inside still pays at once, because it is fishing."
  T.it("counts at once in combat, in an instance and while the tank is paused", function()
    c.ctl.api("InCombatLockdown", function() return true end)
    c.ctl.api("IsInInstance", function() return true, "party" end)
    c.ns.Living.Pause("instance")
    c.ctl.items[UNLISTED] = { instant = { UNLISTED, "Trade Goods", "Cooking", "", 991009, 7, 8 } }
    fish(c, { { id = UNLISTED, quality = 3 } })
    T.eq(c.heard[1][2].glimmer > 0, true)
    T.eq(swimming(c), "1 2")
    T.deepEq({ c.ns.tank.swimmers[2].quality, c.ns.tank.swimmers[2].icon }, { 3, 991009 })
    T.eq(c.db.clock.played, 0)
    c.ns.Living.Pause(nil)
  end)

  T.it("that is no fish is counted and kept as a find of this session, outside the water", function()
    fish(c, { { id = SKULL, quality = 0 } })
    T.eq(c.heard[1][2].action, "log")
    T.eq(c.db.codex.counts[SKULL], 1)
    T.eq(swimming(c), "1 2")
    T.eq(#c.ns.tank.finds, 1, "and no fish is a find")
    T.deepEq({ c.ns.tank.finds[1].itemID, c.ns.tank.finds[1].kind }, { SKULL, "junk" })
    T.deepEq(c.ns.tank.finds[1].details.destinations, { "decor" })
  end)

  -- docs/design/living-barrel.md section 7: "ns.Living.Start writes the seed in that same login ... from
  -- ns.Rolls.seedFrom("account", Env.serverTime(), Env.now() in whole milliseconds)". "Nothing changes it afterwards": the
  -- next test. 0 becomes 1: further down.
  T.it("comes into an account that has its seed since the login", function()
    T.eq(c.db.seed, c.ns.Rolls.seedFrom("account", NOW, 1000062))
  end)

  -- R1's exit: "a confirmed catch survives /reload".
  T.it("comes back at the next login with everything it brought: the same fish, ids, order, Glimmer, XP and clock", function()
    c.ns.Living.Step(90)
    T.deepEq(c.ctl.errors, {})
    PLAYED = copy(c.db)
    T.truthy(PLAYED.wallet.glimmer > 0 and PLAYED.keeper.total > 0 and PLAYED.clock.played == 90 and PLAYED.clock.fishedAt == 0)
    local again = login({ AzerothAquariumDB = copy(c.db), AzerothAquariumCharDB = copy(c.env.AzerothAquariumCharDB) },
      function(_, ctl) ctl.clock = 5000 end)
    T.eq(swimming(again), "1 2")
    T.deepEq({ again.ns.tank.swimmers[1].itemID, again.ns.tank.swimmers[2].itemID }, { SMALLFISH, UNLISTED })
    T.eq(again.ns.tank.swimmers[2].quality, 3, "as it was caught: this client does not know the item yet")
    T.deepEq(living(again.db), living(PLAYED))
    T.deepEq(again.ns.Living.View(), c.ns.Living.View())
    T.deepEq(again.ctl.errors, {})
  end)
end)

T.describe("A stack of three", function()
  local c = login()
  local saved, drawn = {}, {}
  c.ns.bus:On("LIVING_CATCH", function(result)
    saved[result.n], drawn[result.n] = c.db.counts.live, #c.ns.tank.swimmers
  end)

  -- docs/design/milestone-readiness.md:42-51: the first Smallfish of an account pays 93 XP, which is level 2.
  T.it("is told unit by unit, the levels of each behind it, and once at the end that the view has changed", function()
    fish(c, { { id = SMALLFISH, qty = 3 } })
    local wanted, n, plain = {}, 0, 0
    for _, e in ipairs(c.heard) do
      if e[1] == "LIVING_CATCH" then
        n = n + 1
        T.eq(e[2].n, n)
        wanted[#wanted + 1] = { "LIVING_CATCH", e[2] }
        if #e[2].levels > 0 then wanted[#wanted + 1] = { "LIVING_LEVELS", e[2].levels } else plain = plain + 1 end
      end
    end
    wanted[#wanted + 1] = { "LIVING_CHANGED" }
    T.deepEq(c.heard, wanted)
    T.eq(n, 3)
    T.eq(c.heard[2][2][1].level, 2)
    T.truthy(plain > 0, "a unit without a new level")
    T.deepEq(saved, { 3, 3, 3 }, "the whole stack is saved before anyone hears of it")
    T.deepEq(drawn, { 3, 3, 3 }, "and swims")
  end)

  -- docs/design/gdd.md:313: "There is no eviction". :279: an ordinary repeat is restocked, and then it is no resident.
  T.it("into a full tank: some fish go to the Reserve and some back, and none of them is drawn", function()
    local seen = {}
    for _ = 1, 11 do
      fish(c, { { id = SMALLFISH, qty = 3 } })
      for _, e in ipairs(c.heard) do
        if e[1] == "LIVING_CATCH" then seen[e[2].action] = (seen[e[2].action] or 0) + 1 end
      end
    end
    T.eq(seen.display, 1)
    T.truthy(seen.restock > 0 and seen.reserve > 0)
    T.eq(swimming(c), "1 2 3 4")
    T.eq(c.ns.tank.capacity, 4)
    T.eq(c.db.counts.live, 36)
    T.deepEq(c.ctl.errors, {})
  end)

  -- Main.lua settles ns.readOnly before anything is written, and nothing changes it later. ns.Game writes wherever it is told
  -- to, so ns.Living asks before every write all the same.
  T.it("is never written into the saved aquarium while ns.readOnly says so, and still counts", function()
    c.ns.readOnly = true
    local before = copy(living(c.db))
    for _ = 1, 2 do fish(c, { { id = SMALLFISH, qty = 3 } }) end
    T.eq(c.ns.Living.View().live, 42)
    T.deepEq(living(c.db), before)
  end)
end)

-- docs/design/gdd.md:239 (K60) and living-barrel.md section 7: 24 hours by the server's clock, asked at each login too.
T.describe("A login after a release", function()
  T.it("lets go of the fish whose 24 hours are over, and keeps the other", function()
    local saved = copy(PLAYED)
    for id = 1, 2 do
      saved.aquarium.released[id] = { id = id, r = saved.aquarium.residents[id], at = NOW + id }
      saved.aquarium.residents[id] = nil
    end
    local c = login({ AzerothAquariumDB = saved }, function(_, ctl) ctl.serverTime = NOW + 1 + 86400 end)
    T.eq(#c.db.logs.pedigree, 1)
    T.eq(#c.db.aquarium.released, 1)
    T.eq(c.db.aquarium.released[1].id, 2)
    T.eq(c.ns.Living.View().released[1].left, 1)
    T.eq(swimming(c), "")

    -- The other's time ends while the player is there. The view then shows one row less.
    pass(c, 3)
    c.ctl.serverTime = NOW + 2 + 86400
    T.deepEq(act(c, "Step", 1), { ok = true, heard = "LIVING_CHANGED" })
    T.deepEq({ #c.db.aquarium.released, #c.db.logs.pedigree }, { 0, 2 })
    T.deepEq(act(c, "Step", 1), { ok = true, heard = "" })
  end)
end)

-- AGENTS.md: a save that a newer addon wrote is never written to. The player still has a tank for the evening.
T.describe("A read-only session", function()
  -- Logs in on the two saves, catches a fish and uses the tank. Neither save may change.
  local function play(account, character)
    local before = copy({ account, character })
    local c = login({ AzerothAquariumDB = account, AzerothAquariumCharDB = character })
    T.eq(c.ns.readOnly, true)
    fish(c, { { id = SMALLFISH } })
    T.eq(c.heard[1][1], "LIVING_CATCH")
    local Living = c.ns.Living
    Living.Step(1300)
    T.eq(Living.FeedAll(), true)
    T.eq(Living.Sweep(), true)
    T.eq(Living.Release(1), true)
    T.eq(Living.Undo(1), true)
    Living.SetDay(20800)
    Living.Logout()
    c.ctl.fire("PLAYER_LOGOUT")
    T.deepEq(c.ctl.errors, {})
    T.eq(c.db, account)
    T.eq(c.env.AzerothAquariumCharDB, character)
    T.deepEq({ account, character }, before)
    return c
  end

  T.it("plays on a tank of its own when the account's save is a newer addon's, and the windows read that one", function()
    local c = play({ schema = 6, aquarium = "another shape", codex = 7 }, { schema = 2 })
    T.eq(swimming(c), "1", "only the new fish: what the save holds cannot be read")
    local Living = c.ns.Living
    T.eq(Living.View().live, 1)
    T.deepEq(Living.CodexSummary(), { caught = 1, total = 27 })
    T.eq(Living.CodexPage("elwynn").rows[1].live, 1)
    T.eq(#Living.CodexSpecies().rows, 27)
    local labels = {}
    for i, row in ipairs(Living.Favor(SMALLFISH)) do labels[i] = row.id end
    T.deepEq(labels, { "prize", "sheen", "lunker", "legendary" })
    T.eq(#Living.Favor(nil), 3, "a Prize is a species' own")
  end)

  T.it("plays on a copy of the tank when only the character's save is a newer addon's, and draws no seed", function()
    local account = copy(PLAYED)
    account.seed = 0
    local c = play(account, { schema = 4 })
    T.eq(swimming(c), "1 2 3")
    T.eq(c.ns.Living.View().live, 4, "three fish and a skull")
    T.eq(c.ns.game.db.seed, 0)
  end)
end)

T.describe("A catch when something fails", function()
  local c = login(nil, function(ns)
    ns.RegisterModule("Broken", { OnAddonLoaded = function()
      ns.bus:On("LIVING_CATCH", function() error("listener boom") end)
    end })
    local draw = ns.Rolls.seedFrom
    ns.Rolls.seedFrom = function(first, ...) if first == "account" then return 0 end return draw(first, ...) end
  end)

  T.it("comes into an account whose seed is 1 when the draw gives 0, which would mean that it has none", function()
    T.eq(c.db.seed, 1)
  end)

  T.it("is saved and told to everyone, though one listener fails", function()
    fish(c, { { id = SMALLFISH } })
    T.eq(names(c), "LIVING_CATCH LIVING_LEVELS LIVING_CHANGED")
    T.eq(c.db.aquarium.residents[1].item, SMALLFISH)
    T.eq(swimming(c), "1")
    T.eq(#errorsAt(c.db, "bus:LIVING_CATCH"), 1)
  end)

  -- ns.Game: "When it raises, the save is as it was."
  T.it("is reported as an error when the sim cannot take it, saves nothing of it, and the next one counts", function()
    local before, roll, count = copy(living(c.db)), c.ns.CatchRoll.roll, c.ns.Codex.count
    c.ns.CatchRoll.roll = function() error("roll boom") end
    c.ns.Codex.count = function() error("count boom") end
    c.ctl.errors = {}
    fish(c, { { id = SMALLFISH } })
    T.deepEq(c.heard, {})
    fish(c, { { id = SKULL, quality = 0 } })
    T.deepEq(c.heard, {})
    T.deepEq(living(c.db), before)
    T.eq(swimming(c), "1")
    T.eq(#c.ns.tank.finds, 0)
    local found = errorsAt(c.db, "living:catch")
    T.eq(#found, 2)
    T.truthy(found[1]:find("roll boom", 1, true) and found[2]:find("count boom", 1, true), table.concat(found, "; "))
    -- The capture can be off, and beside a newer addon's save it always is. The client's error handler hears of it anyway.
    c.ctl.slash("capture off")
    fish(c, { { id = SMALLFISH } })
    c.ctl.slash("capture on")
    T.eq(#c.ctl.errors, 3)
    T.truthy(c.ctl.errors[3]:find("roll boom", 1, true), c.ctl.errors[3])
    c.ns.CatchRoll.roll, c.ns.Codex.count = roll, count
    fish(c, { { id = SMALLFISH } })
    T.eq(c.heard[1][2].n, 2)
    T.eq(swimming(c), "1 2")
  end)

  T.it("reaches the sim exactly once for each event", function()
    local taken, catch = {}, c.ns.Game.Catch
    c.ns.Game.Catch = function(game, ev)
      taken[#taken + 1] = ev
      return catch(game, ev)
    end
    fish(c, { { id = SMALLFISH }, { id = SKULL, quality = 0 } })
    c.ns.Game.Catch = catch
    T.eq(#taken, 2)
    T.deepEq(taken[1], { itemID = SMALLFISH, qty = 1, kind = "fish", name = "A catch", quality = 1, map = ELWYNN, ts = NOW,
      character = "Firstname-Lastname", who = 8007 })
    T.eq(taken[2].kind, "junk")
    T.eq(taken[2].character, nil, "only a fish is rolled")
  end)

  -- Adapters/Catch.lua gives no slot yet. Once it does, two equal fish of one window roll apart (gdd.md:264).
  T.it("passes the loot slot on when the event has one", function()
    c.ns.bus:Emit("CATCH_CONFIRMED", { itemID = SMALLFISH, qty = 1, quality = 1, slot = 2 })
    T.eq(c.db.aquarium.residents[4].origin.slot, 2)
  end)

  T.it("is saved and told while the tank cannot be drawn, and swims as soon as it can", function()
    local account, line, draw = copy(PLAYED), "!AAQ:1!the last good line", nil
    account.export.seq = 41
    local c2 = login({ AzerothAquariumDB = account, AzerothAquariumExport = line }, function(ns)
      draw, ns.Tank.Sync = ns.Tank.Sync, function() error("draw boom") end
    end)
    fish(c2, { { id = SMALLFISH } })
    T.eq(c2.db.aquarium.residents[3].item, SMALLFISH)
    T.truthy(names(c2):find("^LIVING_CATCH.* LIVING_CHANGED$"), names(c2))
    T.eq(#errorsAt(c2.db, "living:draw"), 1)
    T.eq(#c2.ctl.errors, 2, "at the login, on the day that the save has, and at the catch")
    c2.ns.Tank.Sync = draw
    fish(c2, { { id = SMALLFISH } })
    T.eq(swimming(c2), "1 2 3 4")
    c2.ctl.slash("")
    T.eq(c2.env.AzerothAquariumTankFrame:IsShown(), true, "the window is there")
    c2.ctl.fire("PLAYER_LOGOUT")
    T.eq(c2.env.AzerothAquariumExport, line, "a tank that was not drawn at the login never replaces the last good line")
  end)

  -- The repository is public. The name is hashed into the roll (gdd.md:264) and goes nowhere else.
  T.it("leaves the character's name in no saved table, event, error or line of the chat", function()
    local function texts(value, out)
      if type(value) == "string" then out[#out + 1] = value
      elseif type(value) == "table" then for k, v in pairs(value) do texts(k, out); texts(v, out) end end
      return out
    end
    T.eq(c.ns.Env.characterName(), "Firstname-Lastname")
    c.ctl.items[UNLISTED] = { instant = { UNLISTED, "Trade Goods", "Cooking", "", 991009, 7, 8 } }
    fish(c, { { id = SMALLFISH }, { id = UNLISTED }, { id = SKULL, quality = 0 } })
    local heard, kinds = c.heard, {}
    for _, e in ipairs(heard) do if e[1] == "LIVING_CATCH" then kinds[#kinds + 1] = e[2].kind end end
    T.deepEq(kinds, { "fish", "fish", "junk" })
    local encode, exported = c.ns.Codec.exportLine, nil -- the line itself is Base64
    c.ns.Codec.exportLine = function(payload)
      exported = payload
      return encode(payload)
    end
    c.ns.Living.Release(1)
    c.ctl.fire("PLAYER_LOGOUT")
    c.ctl.slash("capture")
    T.truthy(exported)
    local all = table.concat(texts({ c.db, c.env.AzerothAquariumCharDB, exported, heard, c.ctl.printed, c.ctl.errors }, {}), "\n")
    T.truthy(all:find("living:catch", 1, true) and all:find("roll boom", 1, true), "the errors are among them")
    T.eq(all:find(NAME.first, 1, true), nil)
    T.eq(all:find(NAME.last, 1, true), nil)
  end)
end)

-- living-barrel.md section 4: "An action returns true, or nil and a short reason key." A refused one changed nothing, so
-- nobody hears of it.
T.describe("What the player does with his fish", function()
  local c = login({ AzerothAquariumDB = copy(PLAYED) })
  fish(c, { { id = MACKEREL } })
  local db = c.db

  -- That the action was done, and who swims then; or why it was refused, with nobody told.
  local function does(swim, name, ...)
    T.deepEq(act(c, name, ...), { ok = true, heard = "LIVING_CHANGED" }, name)
    T.eq(swimming(c), swim, name)
  end
  local function refuses(why, name, ...)
    local before = swimming(c)
    T.deepEq(act(c, name, ...), { more = why, heard = "" }, name)
    T.eq(swimming(c), before, name)
  end

  T.it("moving a fish to the Reserve takes it out of the water, and moving or swapping it back brings it in", function()
    T.eq(swimming(c), "1 2 3")
    does("1 3", "Move", 2, "reserve")
    T.eq(db.aquarium.residents[2].at, "reserve")
    refuses("there", "Move", 2, "reserve")
    does("2 3", "Swap", 2, 1)
    refuses("there", "Swap", 2, 1)
    does("1 2 3", "Move", 1, "brook")
  end)

  T.it("a released fish leaves the water, can come back for 24 hours by the server's clock, and not after them", function()
    refuses("gone", "Release", 9)
    does("1 2", "Release", 3)
    T.eq(db.aquarium.released[1].at, NOW)
    c.ctl.serverTime = NOW + 86399
    T.eq(c.ns.Living.View().released[1].left, 1)
    does("1 2 3", "Undo", 3)
    does("1 2", "Release", 3)
    c.ctl.serverTime = c.ctl.serverTime + 86400
    refuses("late", "Undo", 3)
    c.ctl.serverTime = NOW
  end)

  T.it("a name shows on the swimmer, and is refused below Keeper level 2 (K57) and when it is none", function()
    db.keeper.level = 1
    refuses("keeper", "Rename", 1, "Bubbles")
    db.keeper.level = 2
    does("1 2", "Rename", 1, "Bubbles")
    T.eq(c.ns.tank.swimmers[1].name, "Bubbles")
    refuses("bad", "Rename", 1, ("x"):rep(25))
  end)

  -- docs/design/gdd.md:205 (K26): the Rain Barrel holds four, the Banded Cask six and costs 300 Glimmer.
  T.it("the next frame costs its Glimmer, and the tank says at once how many it holds", function()
    db.wallet.glimmer = 299
    refuses("glimmer", "Buy")
    T.eq(db.wallet.glimmer, 299)
    T.eq(c.ns.tank.capacity, 4)
    db.wallet.glimmer = 301
    does("1 2", "Buy")
    T.eq(db.wallet.glimmer, 1)
    T.eq(c.ns.tank.capacity, 6)
    T.deepEq(c.ctl.errors, {})
  end)
end)

T.describe("Played time", function()
  local c = login()
  fish(c, { { id = SMALLFISH } })
  local Living, db = c.ns.Living, c.db

  -- docs/design/gdd.md:225 (K46): "while fishing" lasts 5 played minutes after a catch. :185 and :230: a common fish makes 30
  -- Glimmer an hour, a mote at a time.
  T.it("begins and ends the fishing trip, sheds motes, and tells only of seconds in which the view changed", function()
    local events = pass(c, 400)
    T.deepEq(only(events, "LIVING_FISHING"), { { 1, "LIVING_FISHING", true }, { 300, "LIVING_FISHING", false } })
    local motes = only(events, "LIVING_MOTES")
    T.truthy(#motes >= 3 and #motes <= 5, #motes .. " motes")
    T.eq(motes[1][3][1].from, 1)
    T.eq(db.aquarium.chambers.brook.floor, #motes)
    T.eq(db.clock.played, 400)
    T.truthy(#only(events, "LIVING_CHANGED") < 60)
    local told = {}
    for _, e in ipairs(only(events, "LIVING_CHANGED")) do
      T.eq(told[e[1]], nil, "once a second at most, though nobody sees these motes and they land at once")
      told[e[1]] = true
    end
    T.deepEq({ events[1][2], events[2][2] }, { "LIVING_FISHING", "LIVING_CHANGED" }, "the change comes last")

    -- docs/design/living-barrel.md section 5: LIVING_MOTES are those "shed this second", and a trip begins and lapses, however
    -- many seconds come at once.
    db.clock.fishedAt = db.clock.played
    c.heard = {}
    Living.Step(400)
    local heard = {}
    for i, e in ipairs(c.heard) do heard[i] = { 0, e[1], e[2] } end
    T.eq(#only(heard, "LIVING_MOTES"), #motes)
    T.deepEq(only(heard, "LIVING_FISHING"), { { 0, "LIVING_FISHING", true }, { 0, "LIVING_FISHING", false } })

    -- docs/design/gdd.md:216 (K37): what has landed goes at its worth, and one in flight for half as much again.
    pass(c, 10)
    local before, lying = db.wallet.glimmer, db.aquarium.chambers.brook.floor
    T.deepEq(act(c, "Click", motes[1][3][1].id), { more = "gone", heard = "" }, "it has landed")
    T.deepEq(act(c, "Sweep"), { ok = true, more = lying, heard = "LIVING_CHANGED" })
    T.eq(db.wallet.glimmer, before + lying)
    T.deepEq(act(c, "Sweep"), { more = "none", heard = "" })
    c.ns.TankWindow:Show() -- only one that can be seen can be clicked
    local paid = 0
    for _ = 1, 2 do
      local flying
      for _ = 1, 300 do flying = flying or only(pass(c, 1), "LIVING_MOTES")[1] end
      T.truthy(flying, "a mote within 5 minutes")
      local clicked = act(c, "Click", flying[3][1].id)
      T.deepEq(clicked, { ok = true, more = clicked.more, heard = "LIVING_CHANGED" })
      paid = paid + clicked.more
    end
    T.eq(paid, 3, "two motes of 1")
    -- Only while the water that shows it is open is a mote in flight (docs/design/living-barrel.md section 6).
    Living.Settle()
    T.deepEq(act(c, "Settle"), { ok = true, heard = "" }, "nothing was in the water")
    db.aquarium.residents[1].acc = 3600000 - 1
    pass(c, 1)
    T.eq(Living.View().floor.landed, db.aquarium.chambers.brook.floor - 1)
    T.deepEq(act(c, "Settle"), { ok = true, heard = "LIVING_CHANGED" })
    T.eq(Living.View().floor.landed, db.aquarium.chambers.brook.floor)
    T.eq(db.wallet.glimmer, before + lying + 3)
  end)

  -- docs/design/gdd.md:326: "One reminder, at the first peckish fish, governed by a verbosity setting."
  T.it("reminds the player once when the first fish turns hungry, which then slows down", function()
    local function told()
      local n = 0
      for _, line in ipairs(c.ctl.printed) do
        if line:find("A fish is getting hungry. Feed all is free.", 1, true) then n = n + 1 end
      end
      return n
    end
    fish(c, { { id = SMALLFISH } })
    local first, second = db.aquarium.residents[1], db.aquarium.residents[2]
    first.fedUntil, second.fedUntil = db.clock.played + 3, db.clock.played + 6
    T.deepEq(only(pass(c, 2), "LIVING_REMINDER"), {})
    T.deepEq({ c.ns.tank.swimmers[1].mood, told() }, { "content", 0 })
    local given
    c.ns.bus:On("LIVING_REMINDER", function(...) given = select("#", ...) end)
    T.eq(#only(pass(c, 1), "LIVING_REMINDER"), 1)
    T.deepEq({ c.ns.tank.swimmers[1].mood, told() }, { "peckish", 1 })
    T.eq(given, 0, "it says nothing more")
    T.deepEq(only(pass(c, 5), "LIVING_REMINDER"), {}, "the second fish is not the first")
    T.eq(told(), 1)

    T.eq(Living.FeedAll(), true)
    db.settings.verbosity = 0
    first.fedUntil = db.clock.played + 1
    T.eq(#only(pass(c, 1), "LIVING_REMINDER"), 1, "the windows still hear of it")
    T.eq(told(), 1, "no line with verbosity 0")
  end)

  T.it("FeedAll feeds the hungry, tells of a new level before the change, and refuses when nobody is", function()
    local level = db.keeper.level
    db.keeper.xp = Living.View().keeper.need - 1
    T.deepEq(act(c, "FeedAll"), { ok = true, more = 1, heard = "LIVING_LEVELS LIVING_CHANGED" })
    T.eq(c.heard[1][2][1].level, level + 1)
    T.eq(c.ns.tank.swimmers[1].mood, "content")
    T.deepEq(act(c, "FeedAll"), { more = "none", heard = "" })
  end)

  -- living-barrel.md section 6: "fast runs the care clock at 20 times", and "Feeding while fast is on earns no XP".
  T.it("SetFast runs the care clock at 20 times from that moment on, and a meal then pays nothing", function()
    local played, total = db.clock.played, db.keeper.total
    T.deepEq(act(c, "SetFast", true), { ok = true, heard = "LIVING_CHANGED" })
    T.eq(Living.View().fast, true)
    T.eq(db.clock.played, played, "no time has passed")
    db.aquarium.residents[1].fedUntil = 0
    T.deepEq(act(c, "FeedAll"), { ok = true, more = 1, heard = "LIVING_CHANGED" })
    T.eq(db.keeper.total, total)
    Living.Step(3)
    T.deepEq({ db.clock.played, db.clock.fastSec }, { played + 60, 57 })
    Living.SetFast(false)
    T.eq(Living.View().fast, false)
    Living.Step(1)
    T.eq(db.clock.played, played + 61)
  end)

  T.it("NextDay moves the day on by one and says which it is, over the server's own", function()
    T.deepEq(act(c, "SetDay", 20800), { ok = true, heard = "LIVING_CHANGED" })
    T.deepEq(act(c, "NextDay"), { ok = true, more = 20801, heard = "LIVING_CHANGED" })
    T.deepEq(act(c, "NextDay"), { ok = true, more = 20802, heard = "LIVING_CHANGED" })
    T.deepEq({ db.clock.serverDay, db.clock.dayOffset }, { 20800, 2 })
  end)

  T.it("Cast begins the trip, and the next second tells of it", function()
    db.clock.fishedAt = nil
    pass(c, 1)
    T.eq(Living.View().fishing, false)
    T.deepEq(act(c, "Cast"), { ok = true, heard = "LIVING_CHANGED" })
    T.eq(Living.View().fishing, true)
    T.eq(only(pass(c, 1), "LIVING_FISHING")[1][3], true)
  end)

  T.it("Pause shows its reason, and tells only when the reason changes", function()
    T.deepEq(act(c, "Pause", "away"), { ok = true, heard = "LIVING_CHANGED" })
    T.eq(Living.View().paused, "away")
    T.deepEq(act(c, "Pause", "away"), { ok = true, heard = "" })
    T.deepEq(act(c, "Pause", "instance"), { ok = true, heard = "LIVING_CHANGED" })
    T.deepEq(act(c, "Pause", nil), { ok = true, heard = "LIVING_CHANGED" })
    T.eq(Living.View().paused, nil)
  end)

  T.it("Logout keeps the server's time, or 0 when nobody knows it", function()
    c.ctl.serverTime = NOW + 9000
    Living.Logout()
    T.eq(db.clock.lastLogout, NOW + 9000)
    c.ctl.api("GetServerTime", function() end)
    Living.Logout()
    T.eq(db.clock.lastLogout, 0)
    T.deepEq(c.ctl.errors, {})
  end)
end)

T.describe("Main.lua's evidence", function()
  T.it("records each thing that was mended in a damaged tank, and nothing for a sound one", function()
    T.deepEq(errorsAt(PLAYED, "boot:repair"), {})
    local damaged = copy(PLAYED)
    damaged.wallet, damaged.clock.dayOffset = nil, -1
    local c = login({ AzerothAquariumDB = damaged })
    local found = errorsAt(c.db, "boot:repair")
    T.eq(#found, 2)
    T.truthy(found[1]:find("wallet", 1, true) and found[2]:find("clock.dayOffset", 1, true), table.concat(found, "; "))
    T.deepEq(c.ctl.errors, {}, "not the client's business")
    T.eq(swimming(c), "1 2")
  end)

  local wanted, count = {}, 0
  local odd = login({ AzerothAquariumDB = { schema = 4, settings = { afk = "pause", sound = true }, export = { seq = 0 },
    capture = { enabled = true, catches = { { itemID = SMALLFISH, qty = 1 } } } } }, function(ns)
    ns.Seed.living = function() error("seed boom") end
    local function each(fn) for k, v in pairs(ns) do if type(v) == "table" and k:find("^[A-Z]") then fn(k) end end end
    each(function() count = count + 1 end)
    for i = count + 1, 70 do ns[("Extra%02d"):format(i)] = {} end
    each(function(name) wanted[#wanted + 1] = name end)
    table.sort(wanted)
  end)

  T.it("records why the old catches could not start the tank, and plays on with an empty one", function()
    local found = errorsAt(odd.db, "boot:repair")
    T.eq(#found, 1)
    T.truthy(found[1]:find("seed boom", 1, true), found[1])
    fish(odd, { { id = SMALLFISH } })
    T.eq(swimming(odd), "1")
  end)

  -- Core/Capture.lua keeps 64 entries of a table, and a file that failed to load "shows by its absence" from this list.
  T.it("lists every module that loaded, though there are 70", function()
    T.eq(#wanted, 70)
    T.truthy(count > 60, "ours alone: " .. count)
    T.deepEq(odd.db.capture.meta.modules.loaded, wanted)
    T.eq(odd.db.capture.meta.modules.boot.tank, "ok", "with the rest of the record")
  end)
end)

T.describe("The slash commands", function()
  local c = login()
  -- The lines that one command printed, without the addon's name before each.
  local function say(command)
    local from, out = #c.ctl.printed, {}
    c.ctl.slash(command)
    for i = from + 1, #c.ctl.printed do out[#out + 1] = (c.ctl.printed[i]:gsub("^.-|r: ", "")) end
    return table.concat(out, "\n")
  end

  T.it("fast switches the care clock to 20 times and back, and day moves the day on, in a dev build", function()
    T.eq(c.ns.VERSION, "dev")
    T.eq(say("fast"), "The care clock runs 20 times as fast. /aquarium fast again for its own speed.")
    T.eq(c.ns.Living.View().fast, true)
    T.eq(say("fast"), "The care clock runs at its own speed.")
    T.eq(c.ns.Living.View().fast, false)
    c.ns.Living.SetDay(20800)
    T.eq(say("day"), "It is day 20801 in the tank.")
    T.truthy(say("help"):find("| fast | day", 1, true))
  end)

  T.it("fast and day are unknown to a release build", function()
    c.ns.VERSION = "v0.2.0"
    local help, before = say("help"), copy(c.db)
    T.eq(say("nonsense"), help)
    T.eq(say("fast"), help)
    T.eq(say("day"), help)
    T.eq(c.ns.Living.View().fast, false)
    T.deepEq(c.db, before)
    T.eq(help:find("fast", 1, true), nil)
    T.eq(help:find("day", 1, true), nil)
  end)

  T.it("feed, sweep and buy do what their buttons will, and say how it went", function()
    local db = c.db
    T.truthy(say("help"):find("feed | sweep | buy", 1, true))
    T.eq(say("feed"), "No fish is hungry.")
    T.eq(say("sweep"), "There is no Glimmer on the floor.")
    fish(c, { { id = SMALLFISH, qty = 2 } })
    for id = 1, 2 do db.aquarium.residents[id].fedUntil = 0 end
    db.aquarium.chambers.brook.floor, db.wallet.glimmer = 7, 5
    T.eq(say("feed"), "2 fish fed.")
    T.eq(say("sweep"), "7 Glimmer taken from the floor.")
    T.eq(db.wallet.glimmer, 12)
    T.eq(say("buy"), "The Banded Cask costs 300 Glimmer. You have 12.")
    db.wallet.glimmer, db.keeper.level = 10 ^ 6, 1
    T.eq(say("buy"), "The Banded Cask is yours. It holds 6 fish.")
    T.eq(c.ns.tank.capacity, 6)
    T.eq(say("buy"), "The Glass Tank needs Keeper level 4.")
    db.keeper.level = 50
    for _ = 1, 3 do say("buy") end
    T.eq(say("buy"), "Brookwater has its last frame.")
    T.deepEq(c.ctl.errors, {})
  end)
end)

-- First evening 1D. Read through the same client events as the player, keeping the two saves separate.
T.describe("Fishing skill and the Keeper", function()
  local function rank(ctl, n)
    ctl.professions = { indices = { [4] = 7 }, info = { [7] = { "Fishing", 1, n } } }
  end
  local function gain(c, n)
    rank(c.ctl, n)
    c.ctl.fire("SKILL_LINES_CHANGED")
  end
  local function resume(c, n, alt)
    return login({ AzerothAquariumDB = copy(c.db), AzerothAquariumCharDB = not alt and copy(c.ns.charDB) or nil },
      function(_, ctl) rank(ctl, n) end)
  end

  T.it("sets a delayed baseline, pays once across logins and never claims a catch", function()
    local c = login()
    T.eq(c.ns.charDB.credit.fishing, nil)
    c.ns.Living.Skills({ fishing = 0 })
    T.eq(c.ns.charDB.credit.fishing, nil)
    gain(c, 4)
    T.eq(c.db.keeper.total, 0)
    T.truthy(c.ns.charDB.credit.fishing)
    gain(c, 17)
    T.eq(c.db.keeper.total, 65)
    T.eq(c.db.keeper.level, 2)
    T.eq(c.db.wallet.glimmer, 20)
    T.eq(c.heard[1][1], "LIVING_LEVELS")
    T.eq(c.heard[2][1], "LIVING_CHANGED")
    gain(c, 17)
    gain(c, 16)
    T.eq(c.db.keeper.total, 65)
    T.eq(c.db.counts.live, 0)
    T.eq(c.db.clock.fishedAt, nil)
    T.deepEq(c.db.logs.catchLog, {})
    local again = resume(c, 18)
    T.eq(again.db.keeper.total, 70)
    T.eq(again.db.keeper.skills.fishing, 18)
    T.deepEq(again.ctl.errors, {})
  end)

  T.it("does not pay an alt's old ranks or any rank over 300", function()
    local c = login()
    gain(c, 150)
    local alt = resume(c, 1, true)
    gain(alt, 150)
    T.eq(alt.db.keeper.total, 0)
    local master = resume(alt, 299, true)
    T.eq(master.db.keeper.total, 0)
    gain(master, 301)
    gain(master, 302)
    T.eq(master.db.keeper.total, 5)
    T.eq(master.db.keeper.skills.fishing, 302)
  end)

  T.it("leaves both original saves alone when the character belongs to a newer build", function()
    local c = login()
    gain(c, 4)
    local db, char = copy(c.db), { schema = 99, credit = { fishing = 1 } }
    local before = copy(db)
    local future = login({ AzerothAquariumDB = db, AzerothAquariumCharDB = char })
    gain(future, 250)
    future.ns.Living.Skills({ fishing = 250 })
    T.eq(future.ns.game.db.keeper.total, 0)
    T.deepEq(db, before)
    T.deepEq(char, { schema = 99, credit = { fishing = 1 } })
    T.deepEq(future.ctl.errors, {})
  end)
end)

T.describe("An unreadable previous Fishing record", function()
  T.it("rebuilds a broken account high without granting old points", function()
    local c = login()
    c.db.keeper.skills = { fishing = "bad" }
    c.ns.charDB.credit = { fishing = 1 }
    local again = login({ AzerothAquariumDB = copy(c.db), AzerothAquariumCharDB = copy(c.ns.charDB) }, function(_, ctl)
      ctl.professions = { indices = { [4] = 7 }, info = { [7] = { "Fishing", 1, 80 } } }
    end)
    T.eq(again.db.keeper.total, 0)
    T.eq(again.db.keeper.skills.fishing, 80)
    T.deepEq(again.ctl.errors, {})
  end)
end)

T.describe("The account best after damage", function()
  local function character(account, char, n)
    return login({ AzerothAquariumDB = copy(account), AzerothAquariumCharDB = copy(char) }, function(_, ctl)
      ctl.professions = { indices = { [4] = 7 }, info = { [7] = { "Fishing", 1, n } } }
    end)
  end
  T.it("does not pay a returning character's own ranks again after an alt rebuilds the best", function()
    local a = character(nil, nil, 1)
    local b = character(a.db, nil, 5)
    a = character(b.db, a.ns.charDB, 100)
    T.eq(a.db.keeper.total, 475)
    a.db.keeper.skills = false
    b = character(a.db, b.ns.charDB, 5)
    T.eq(b.db.keeper.total, 475)
    a = character(b.db, a.ns.charDB, 100)
    T.eq(a.db.keeper.total, 475)
    T.eq(a.db.keeper.skills.fishing, 100)
    a = character(a.db, a.ns.charDB, 101)
    T.eq(a.db.keeper.total, 480)
  end)
end)

T.describe("Recovering a remembered rank before the client answers", function()
  T.it("restores the account best even on a brief visit inside an instance", function()
    local c = login(nil, function(_, ctl)
      ctl.professions = { indices = { [4] = 7 }, info = { [7] = { "Fishing", 1, 100 } } }
    end)
    c.db.keeper.skills.fishing = 5 -- another character already rebuilt a lost record
    local visit = login({ AzerothAquariumDB = copy(c.db), AzerothAquariumCharDB = copy(c.ns.charDB) }, function(_, ctl)
      ctl.api("IsInInstance", function() return true, "party" end)
    end)
    visit.ctl.fire("PLAYER_LOGOUT")
    T.eq(visit.db.keeper.skills.fishing, 100)
    T.eq(visit.db.keeper.total, 0)
    T.deepEq(visit.ctl.errors, {})
  end)
end)
