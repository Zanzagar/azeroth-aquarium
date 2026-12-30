-- ns.Living: the only door from the client to the sim. A confirmed catch comes in here and becomes a saved fish, every
-- window's button goes through here, and here the drawn tank follows the saved one.
-- Implements docs/design/owner-forks.md#decided-catch-types-2026-12-01: "fish live in the tank"; of everything else the sim
-- keeps count, and the tank keeps it as a find in memory, until R2 gives it a home. The names, the view and the bus events are
-- docs/design/living-barrel.md sections 2 to 5.
-- Evidence: stub-verified only (tests/test_living.lua).
local _, ns = ...
local Env = ns.Env

local Living = {}
ns.Living = Living

-- The running game, for everything that writes. The sim never asks for ns.readOnly, so this does: such a session plays on, but
-- not on the table that the client saves.
local function playing()
  local game = ns.game
  if ns.readOnly and game.db == AzerothAquariumDB then game.db = ns.Util.deepCopy(game.db) end
  return game
end

local FAST = 20 -- how many times as fast the care clock runs under /aquarium fast (living-barrel.md section 6)
local pace -- { fast = FAST } while it does. It lasts until the interface loads again
local who -- which kind of character plays (Env.who). Read at login, because the client may hide it later

-- What the tank draws of one row of the view. The picture is the species'. Its quality is the item's, not the rolled one: for
-- a fish that the catalogue lacks, the one it was caught with (iq), since the client may not know the item yet.
local function drawn(row)
  local iq = ns.game.db.aquarium.residents[row.id].iq
  return { id = row.id, itemID = row.item, name = row.name or Env.itemName(row.item), icon = Env.itemIcon(row.item),
    quality = iq or Env.itemQuality(row.item), style = row.style, mood = row.mood, q = row.q, grade = row.grade, sheen = row.sheen,
    mark = row.mark, lunker = row.lunker }
end

local function sync()
  local view, list = Living.View(), {}
  for i, row in ipairs(view.display) do list[i] = drawn(row) end
  ns.tank:Sync(list, view.chamber.capacity)
end

-- A fault of ours, after which play goes on. The capture keeps it, and the client's error handler hears of it too, because
-- the capture can be off.
local function report(where, err)
  if ns.Probe then ns.Probe.RecordError(where, err) end
  geterrorhandler()(err)
end

-- Brings the drawn tank in line, and returns whether it could. Nothing else may stop for a picture.
local function draw()
  local ok, err = pcall(sync)
  if not ok then report("living:draw", err) end
  return ok
end

-- The save holds it already. First the drawn tank follows, then the bus hears what happened, one event after the other, and
-- last that the view has changed. events = { { name, its argument }, ... }.
local function tell(events)
  draw()
  for _, event in ipairs(events) do ns.bus:Emit(unpack(event)) end
  ns.bus:Emit("LIVING_CHANGED")
end

-- Adapters/Catch.lua's CATCH_CONFIRMED: the item reached the bags. It counts at once, in a fight, in an instance and while
-- the tank is paused, because it is fishing and not time (docs/design/keepers-path.md:146). The time of a catch is the
-- server's; the event's own is the PC's. The character's name goes into the roll of a fish and nowhere else.
local function onConfirmed(catch)
  local kind, details = ns.Classify.catch(catch, ns.Catalog)
  local game, isFish = playing(), kind == "fish"
  local ok, results = pcall(game.Catch, game, { itemID = catch.itemID, qty = catch.qty, kind = kind, name = catch.name,
    quality = catch.quality, map = catch.mapID, ts = Env.serverTime(), slot = catch.slot,
    character = isFish and Env.characterName() or nil, who = who })
  if not ok then return report("living:catch", results) end -- nothing of it was saved
  if not isFish then ns.tank:Admit(catch, kind, details) end
  local events = {}
  for _, result in ipairs(results) do
    events[#events + 1] = { "LIVING_CATCH", result }
    if #result.levels > 0 then events[#events + 1] = { "LIVING_LEVELS", result.levels } end
  end
  tell(events)
end

-- The reminder's line in the chat. settings.verbosity 0 turns it off. A newer addon's save may have no settings that we know.
local function remind()
  local settings = type(ns.db.settings) == "table" and ns.db.settings or {}
  if settings.verbosity ~= 0 then Env.print("A fish is getting hungry. Feed all is free.") end
end

-- Lets go of every released fish whose 24 hours are over (K60), and starts those of one that was released at an unknown time
-- (living-barrel.md section 6). They are the server's hours, so no pause stops them. Returns whether one has gone.
local function expire()
  local game = playing()
  local before = #game.db.aquarium.released
  game:Expire(Env.serverTime())
  return #game.db.aquarium.released < before
end

-- Main.lua calls it once at each login, before a catch can come. Returns whether the tank could be drawn. A save that a newer addon wrote has a shape nobody here knows,
-- so beside it the tank starts empty. The account's seed is drawn once and never again (living-barrel.md section 7).
function Living.Start()
  ns.game, who = ns.Game.new(ns.dbReport.future and ns.Game.newState() or ns.db), Env.who()
  local game = playing()
  local db = game.db
  -- A visit inside an instance may have no live skill read. Restore what this character can prove now.
  -- Only records still present on the account or a returning character can be recovered.
  local credit = not ns.readOnly and ns.charDB and ns.charDB.credit
  if credit and credit.fishingBest then game:Skills({ fishing = credit.fishingBest }, true) end
  if db.seed == 0 and not ns.readOnly then
    db.seed = math.max(1, ns.Rolls.seedFrom("account", Env.serverTime(), math.floor(Env.now() * 1000)))
  end
  expire()
  ns.bus:On("CATCH_CONFIRMED", onConfirmed)
  ns.bus:On("LIVING_REMINDER", remind)
  return draw()
end

-- sec whole seconds of played time go by. Adapters/Ticker.lua brings them, and knows when none do: never in a fight or an
-- instance, so the reminder never comes there either (docs/design/gdd.md:326).
function Living.Step(sec)
  for _ = 1, sec do -- one by one, so that a mote is told in the second it was shed
    local out, events = playing():Tick(1, pace), {}
    if #out.motes > 0 then events[#events + 1] = { "LIVING_MOTES", out.motes } end
    if out.fishing ~= nil then events[#events + 1] = { "LIVING_FISHING", out.fishing } end
    if out.reminder then events[#events + 1] = { "LIVING_REMINDER" } end
    if expire() or out.changed then tell(events) end
  end
  return true
end

function Living.SetFast(on)
  pace = on and { fast = FAST } or nil
  playing():Tick(0, pace) -- no time, so that the view and a meal know it before the next second
  tell({})
  return true
end

-- Why no time passes now: "away", "instance" or "restricted", or nil when it does. Only for the windows: who says so does
-- not call Step. It is called each second, so a released fish's 24 hours are seen to here while Step does not come.
function Living.Pause(reason)
  local game = playing()
  local isNew = game.paused ~= reason
  if isNew then game:SetPaused(reason) end
  if reason and expire() or isNew then tell({}) end
  return true
end

-- A Fishing cast, now.
function Living.Cast()
  playing():Cast()
  tell({})
  return true
end

-- A missing profession can simply be loading. Mark this character only on the first real answer.
function Living.Skills(read, leaving)
  if ns.readOnly or not read.fishing then return end
  local game, credit = playing(), ns.charDB.credit
  local xp, levels = game:Skills(read, not credit.fishing)
  if not xp then return end
  credit.fishingBest = game.db.keeper.skills.fishing
  if not credit.fishing then credit.fishing = math.max(1, game.db.clock.serverDay) end
  if xp > 0 and not leaving then tell(#levels > 0 and { { "LIVING_LEVELS", levels } } or {}) end
end

-- Every hungry fish eats. Returns true and how many did.
function Living.FeedAll()
  local fed, _, levels = playing():FeedAll()
  if fed == 0 then return nil, "none" end
  tell(#levels > 0 and { { "LIVING_LEVELS", levels } } or {})
  return true, fed
end

-- Takes the motes that have landed. Returns true and their Glimmer.
function Living.Sweep()
  local glimmer = playing():Sweep()
  if glimmer == 0 then return nil, "none" end
  tell({})
  return true, glimmer
end

-- A click on a mote in flight. Returns true and its Glimmer.
function Living.Click(moteID)
  local glimmer = playing():Click(moteID)
  if not glimmer then return nil, "gone" end
  tell({})
  return true, glimmer
end

-- UI/MoteView.lua says that nobody can see the water: what was falling lies on the floor now. isTold: it answers LIVING_MOTES,
-- behind which LIVING_CHANGED is on its way already.
function Living.Settle(isTold)
  if ns.game:Settle() and not isTold then tell({}) end
  return true
end

-- Before the client writes the save. 0 is a time that nobody knew.
function Living.Logout()
  playing().db.clock.lastLogout = Env.serverTime()
  expire()
end

function Living.View() return ns.game:View(Env.serverTime()) end

-- An action that ns.Game answers with true, or with nil and why not. A refused one has changed nothing.
local function act(name, ...)
  local game = playing()
  local ok, why = game[name](game, ...)
  if not ok then return nil, why end
  tell({})
  return true
end

function Living.Move(id, where) return act("Move", id, where) end
function Living.Swap(inID, outID) return act("Swap", inID, outID) end
function Living.Release(id) return act("Release", id, Env.serverTime()) end
function Living.Undo(id) return act("Undo", id, Env.serverTime()) end
function Living.Rename(id, text) return act("Rename", id, text) end
function Living.Buy() return act("Buy") end
function Living.BuyReserve(slots) return act("BuyReserve", slots) end
function Living.SetDay(day) return act("SetDay", day) end

-- /aquarium day. Returns true and the day it is now.
function Living.NextDay()
  act("NextDay")
  return true, ns.Clock.day(ns.game.db.clock)
end

-- What the windows read. The Codex is the running game's: beside a newer addon's save, ns.db holds that addon's shape.
function Living.Favor(speciesID) return ns.game:Favor(speciesID) end
function Living.CodexPage(pageID) return ns.Codex.pageView(ns.game.db.codex, pageID) end
function Living.CodexSpecies() return ns.Codex.speciesView(ns.game.db.codex) end
function Living.CodexSummary() return ns.Codex.summary(ns.game.db.codex) end
