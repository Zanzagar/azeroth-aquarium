-- The fishing trace (capture.meta.fishingTrace, Capture/FishingTrace.lua), driven through the stub client's events:
-- stub-verified only. It must tell "the addon missed a catch" from "the fish were caught where the addon did not run",
-- long after the window log and the event ring rolled over. IDs are SYNTHETIC (99xxxx), except the Fishing spell 7620
-- (docs/research/forever-api.md section a3).
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local FISH, JUNK = 990001, 990002
local FISHING, UNKNOWN_FISHING, CRAFT = 7620, 990101, 990300
local POOL = "GameObject-0-1-2-3-990900-00004E2A3B"

-- opts: saved (the account save), rank, max, class, race, name (what the client calls spell 7620), secrets (a set).
local function login(opts)
  opts = opts or {}
  local env, ctl = W.new()
  ctl.zone.map = 9901
  ctl.spells[FISHING], ctl.spells[UNKNOWN_FISHING], ctl.spells[CRAFT] = opts.name or "Fishing", opts.name or "Fishing", "Test Bolt of Cloth"
  function ctl.setRank(rank, max)
    ctl.professions = { indices = { nil, nil, nil, 4, nil },
      info = { [4] = { "Fishing", 991000, rank, max or 75, 1, 0, 356, 0, 0, 0, "Fishing" } } }
  end
  if opts.rank then ctl.setRank(opts.rank, opts.max) end
  -- UnitClass and UnitRace: name, file name, ID (ForeverAPI docs/api.json, UnitDocumentation.lua, "verified").
  ctl.api("UnitClass", function() return "Test Class", "TESTCLASS", opts.class or 8 end)
  ctl.api("UnitRace", function() return "Test Race", "TestRace", opts.race or 1 end)
  if opts.secrets then env.issecretvalue = function(v) return v ~= nil and opts.secrets[v] == true end end
  local ns = W.boot(env, { AzerothAquariumDB = opts.saved })
  return env, ctl, ns
end

local function cap(env) return env.AzerothAquariumDB.capture end
local function trace(env) return cap(env).meta.fishingTrace end

-- What the client writes at logout and reads at the next login: the same data in fresh tables.
local function saved(env, ns) return ns.Util.deepCopy(env.AzerothAquariumDB) end

local function rowsOf(env, kind)
  local out = {}
  for _, r in ipairs(trace(env)) do if r.e == kind then out[#out + 1] = r end end
  return out
end

local function noErrors(env, ctl)
  T.deepEq(ctl.errors, {}, "errors reported to the client's handler")
  T.deepEq(cap(env).errors or {}, {}, "errors recorded in the capture")
end

local Replay = assert(loadfile("tools/replay.lua"))()
local Report = assert(loadfile("tools/capture-report.lua"))()

-- The report's fishing-trace section, one string: its header line to its conclusion.
local function section(db)
  local out, inside = {}, false
  for _, l in ipairs(Report.lines(db)) do
    if l:find("^fishing trace") then inside = true elseif not l:find("^  ") then inside = false end
    if inside then out[#out + 1] = l end
    if l:find("^  conclusion: ") then inside = false end
  end
  return table.concat(out, "\n")
end

local function has(text, part) T.truthy(text:find(part, 1, true), "no \"" .. part .. "\" in:\n" .. text) end

T.describe("Fishing trace: login rows", function()
  T.it("a login records the Fishing rank and max, the session, the server time and the map", function()
    local env, ctl = login({ rank = 1 })
    T.deepEq(trace(env), { { e = "login", at = ctl.serverTime, session = 1, map = 9901, rank = 1, max = 75, who = "8.1" } })
    noErrors(env, ctl)
  end)

  T.it("a second login on the same save adds a row with the last rank; a rank that rose unrecorded is a gap", function()
    local env, ctl, ns = login({ rank = 1 })
    noErrors(env, ctl)
    env, ctl, ns = login({ rank = 1, saved = saved(env, ns) })
    noErrors(env, ctl)
    T.eq(trace(env)[2].prev, 1)
    T.eq(trace(env)[2].gap, nil, "nothing rose")
    env, ctl = login({ rank = 4, saved = saved(env, ns) })
    T.eq(#trace(env), 3)
    local row = trace(env)[3]
    T.eq(row.session, 3)
    T.eq(row.prev, 1)
    T.eq(row.rank, 4)
    T.eq(row.gap, 3, "three skill-ups happened where nothing recorded them")
    noErrors(env, ctl)
    env = login({ rank = 2, saved = saved(env, ns) })
    T.eq(trace(env)[4].prev, 4)
    T.eq(trace(env)[4].gap, nil, "a lower rank is no gap")
  end)

  T.it("another character's higher rank is no gap, and each keeps its own last rank", function()
    local env, _, ns = login({ rank = 1 })
    env, _, ns = login({ rank = 60, class = 1, saved = saved(env, ns) })
    T.eq(trace(env)[2].prev, nil)
    T.eq(trace(env)[2].gap, nil)
    env, _, ns = login({ rank = 60, race = 2, saved = saved(env, ns) })
    T.eq(trace(env)[3].gap, nil)
    env = login({ rank = 2, saved = saved(env, ns) })
    T.eq(trace(env)[4].prev, 1)
    T.eq(trace(env)[4].gap, 1)
  end)

  T.it("a secret rank is stored as <secret>, never compared, and leaves the last known rank standing", function()
    local env, ctl, ns = login({ rank = 1 })
    noErrors(env, ctl)
    env, ctl, ns = login({ rank = 990077, max = 990078, secrets = { [990077] = true, [990078] = true }, saved = saved(env, ns) })
    T.eq(trace(env)[2].rank, "<secret>")
    T.eq(trace(env)[2].max, "<secret>")
    T.eq(trace(env)[2].prev, 1)
    T.eq(trace(env)[2].gap, nil)
    noErrors(env, ctl)
    env = login({ rank = 3, saved = saved(env, ns) })
    T.eq(trace(env)[3].gap, 2)
  end)

  T.it("a character without Fishing gets a row without a rank", function()
    local env, ctl = login()
    T.eq(#trace(env), 1)
    T.eq(trace(env)[1].rank, nil)
    noErrors(env, ctl)
  end)

  T.it("with capture off, the login row says so; with capture on it says nothing", function()
    local env, ctl, ns = login({ rank = 1 })
    T.eq(trace(env)[1].capture, nil)
    ctl.slash("capture off")
    env, ctl = login({ rank = 2, saved = saved(env, ns) })
    T.eq(trace(env)[2].capture, "off")
    T.eq(trace(env)[2].gap, 1)
    noErrors(env, ctl)
  end)
end)

local MOB = "Creature-0-1-2-3-990800-00000BEEF1"

local function cast(ctl, spell) ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", spell or FISHING) end

-- opts: fishing (IsFishingLoot at READY), id, source, noReceipt, keepOpen. An auto-loot window: READY, close, receipt.
local function link(id) return ("|cnIQ1:|Hitem:%d::::::::39:1490:::::::::|h[Test Item %d]|h|r"):format(id, id) end
local function loot(ctl, opts)
  opts = opts or {}
  local id = opts.id or FISH
  ctl.loot = { isFishing = opts.fishing ~= false, slots = { { link = link(id), name = "Test Item", qty = 1, quality = 1,
    texture = 991000, sources = { opts.source or POOL, 1 } } } }
  ctl.fire("LOOT_READY", true)
  if opts.keepOpen then return end
  ctl.advance(0.14)
  ctl.fire("LOOT_SLOT_CLEARED", 1)
  ctl.loot = nil
  ctl.fire("LOOT_CLOSED")
  if opts.noReceipt then return end
  ctl.advance(0.2)
  ctl.fire("CHAT_MSG_LOOT", "You receive loot: " .. link(id) .. ".", "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
end

T.describe("Fishing trace: rank rows", function()
  T.it("a skill-up seen live is one row, whichever event shows it first, with the last cast's and window's ages", function()
    for _, order in ipairs({ { "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL" }, { "CHAT_MSG_SKILL", "SKILL_LINES_CHANGED" } }) do
      local env, ctl = login({ rank = 1 })
      ctl.fire("SKILL_LINES_CHANGED") -- another skill's: Fishing did not move
      T.eq(#rowsOf(env, "rank"), 0)
      cast(ctl)
      ctl.advance(10)
      loot(ctl) -- its last read 0.34 s before the skill-up below
      ctl.advance(5)
      ctl.setRank(2)
      ctl.fire(order[1], order[1] == "CHAT_MSG_SKILL" and "Your skill in Fishing has increased to 2." or nil)
      T.eq(#rowsOf(env, "rank"), 1, order[1] .. " alone shows it")
      ctl.fire(order[2], order[2] == "CHAT_MSG_SKILL" and "Your skill in Fishing has increased to 2." or nil)
      T.deepEq(rowsOf(env, "rank"), { { e = "rank", at = ctl.serverTime, session = 1, map = 9901, who = "8.1", old = 1, rank = 2,
        max = 75, castAge = 15, windowAge = 5 } }, order[1])
      noErrors(env, ctl)
    end
  end)

  T.it("with no cast or window in the session, a skill-up has no ages", function()
    local env, ctl = login({ rank = 1 })
    ctl.setRank(2)
    ctl.fire("SKILL_LINES_CHANGED")
    T.eq(rowsOf(env, "rank")[1].castAge, nil)
    T.eq(rowsOf(env, "rank")[1].windowAge, nil)
    noErrors(env, ctl)
  end)

  T.it("a skill-up recorded live is no gap at the next login", function()
    local env, ctl, ns = login({ rank = 1 })
    ctl.setRank(2)
    ctl.fire("SKILL_LINES_CHANGED")
    env = login({ rank = 2, saved = saved(env, ns) })
    T.eq(rowsOf(env, "login")[2].prev, 2)
    T.eq(rowsOf(env, "login")[2].gap, nil)
  end)

  T.it("skill-ups while capture is off add no row; the next row counts them as its gap", function()
    local env, ctl, ns = login({ rank = 1 })
    ctl.slash("capture off")
    ctl.setRank(3)
    ctl.fire("SKILL_LINES_CHANGED")
    T.eq(#trace(env), 1)
    local later = login({ rank = 3, saved = saved(env, ns) })
    T.eq(rowsOf(later, "login")[2].gap, 2)
    ctl.slash("capture on")
    ctl.setRank(4)
    ctl.fire("SKILL_LINES_CHANGED")
    local row = rowsOf(env, "rank")[1]
    T.eq(row.old, 3)
    T.eq(row.rank, 4)
    T.eq(row.gap, 2, "from 1, the last recorded rank, to 3")
    noErrors(env, ctl)
  end)

  T.it("capture back on, the first skill event shows what rose while it was off, though nothing rises now", function()
    local env, ctl = login({ rank = 1 })
    ctl.slash("capture off")
    ctl.setRank(3)
    ctl.fire("SKILL_LINES_CHANGED")
    ctl.slash("capture on")
    ctl.fire("SKILL_LINES_CHANGED")
    ctl.fire("CHAT_MSG_SKILL", "Your skill in Fishing has increased to 3.")
    local rows = rowsOf(env, "rank")
    T.eq(#rows, 1)
    T.eq(rows[1].rank, 3)
    T.eq(rows[1].gap, 2)
    noErrors(env, ctl)
  end)

  T.it("a rank hidden while capture is off leaves what rose then to the gap, not to the next live row", function()
    local env, ctl = login({ rank = 10, secrets = { [990077] = true } })
    ctl.slash("capture off")
    ctl.setRank(990077)
    ctl.fire("SKILL_LINES_CHANGED")
    ctl.slash("capture on")
    ctl.setRank(11)
    ctl.fire("SKILL_LINES_CHANGED")
    local row = rowsOf(env, "rank")[1]
    T.eq(row.old, nil)
    T.eq(row.gap, 1)
    T.eq(row.unread, nil)
    has(section(env.AzerothAquariumDB), "conclusion: rank rose by 1 while the addon was not recording")
    noErrors(env, ctl)
  end)

  T.it("a secret rank is no change, and no value is compared while it is secret", function()
    local env, ctl = login({ rank = 1, secrets = { [990077] = true } })
    ctl.setRank(990077)
    ctl.fire("SKILL_LINES_CHANGED")
    T.eq(#rowsOf(env, "rank"), 0)
    ctl.setRank(2)
    ctl.fire("SKILL_LINES_CHANGED")
    T.eq(rowsOf(env, "rank")[1].old, 1)
    noErrors(env, ctl)
  end)

  T.it("a rise no skill event could show is a row at the next catch, which reads the rank too", function()
    local env, ctl, ns = login({ rank = 10, secrets = { [990077] = true } })
    ctl.setRank(990077)
    ctl.fire("SKILL_LINES_CHANGED")
    ctl.setRank(11)
    cast(ctl)
    loot(ctl)
    local rows = rowsOf(env, "rank")
    T.eq(#rows, 1)
    T.eq(rows[1].old, 10)
    T.eq(rows[1].rank, 11)
    env = login({ rank = 11, saved = saved(env, ns) })
    T.eq(rowsOf(env, "login")[2].gap, nil)
  end)

  T.it("a gap says when the rank could not be read since the last recorded one", function()
    local env, ctl, ns = login({ rank = 10, secrets = { [990077] = true } })
    ctl.setRank(990077)
    ctl.fire("SKILL_LINES_CHANGED")
    local later = login({ rank = 12, saved = saved(env, ns) })
    T.eq(rowsOf(later, "login")[2].gap, 2)
    T.eq(rowsOf(later, "login")[2].unread, "yes")
    local again = login({ rank = 13, saved = saved(later, ns) })
    T.eq(rowsOf(again, "login")[3].gap, 1)
    T.eq(rowsOf(again, "login")[3].unread, nil, "the row before this one had read it")
    later = login({ rank = 10, saved = saved(env, ns) })
    T.eq(rowsOf(later, "login")[2].unread, nil, "nothing rose")
    env, ctl, ns = login({ rank = 10, secrets = { [990077] = true } })
    ctl.slash("capture off")
    ctl.setRank(990077)
    ctl.fire("SKILL_LINES_CHANGED")
    later = login({ rank = 12, saved = saved(env, ns) })
    T.eq(rowsOf(later, "login")[2].unread, nil, "nothing was recording then: that is what the gap says")
    noErrors(later, ctl)
  end)

  T.it("a rise seen while capture was off is a gap of that time, though the rank is hidden once it is on", function()
    local HIDDEN = 990077
    local env, ctl = login({ rank = 1, secrets = { [HIDDEN] = true } })
    ctl.slash("capture off")
    ctl.setRank(3)
    ctl.fire("SKILL_LINES_CHANGED")
    ctl.slash("capture on")
    ctl.setRank(HIDDEN)
    ctl.fire("SKILL_LINES_CHANGED")
    ctl.fire("SKILL_LINES_CHANGED")
    local rows = rowsOf(env, "rank")
    T.eq(#rows, 1)
    T.eq(rows[1].rank, 3, "the last rank seen")
    T.eq(rows[1].gap, 2)
    T.eq(rows[1].unread, nil)
    ctl.setRank(4)
    ctl.fire("SKILL_LINES_CHANGED")
    rows = rowsOf(env, "rank")
    T.eq(#rows, 2)
    T.eq(rows[2].old, 3)
    T.eq(rows[2].gap, nil)
    has(section(env.AzerothAquariumDB), "conclusion: rank rose by 2 while the addon was not recording")
    noErrors(env, ctl)
  end)

  T.it("a login with capture off that cannot read the rank forgets no earlier read that could not", function()
    local env, ctl, ns = login({ rank = 1 })
    ctl.professions = { indices = {}, info = {} }
    ctl.fire("SKILL_LINES_CHANGED")
    ctl.slash("capture off")
    env, ctl, ns = login({ saved = saved(env, ns) })
    ctl.slash("capture on")
    env = login({ rank = 3, saved = saved(env, ns) })
    local rows = rowsOf(env, "login")
    T.eq(rows[3].gap, 2)
    T.eq(rows[3].unread, "yes")
  end)

  T.it("a rank the login could not read is a row only when it moved, and then a gap", function()
    local env, ctl, ns = login({ rank = 2 })
    noErrors(env, ctl)
    env, ctl, ns = login({ saved = saved(env, ns) }) -- the client names no Fishing profession yet
    ctl.setRank(2)
    ctl.fire("SKILL_LINES_CHANGED")
    T.eq(#rowsOf(env, "rank"), 0, "the same rank as the last row's")
    env, ctl = login({ saved = saved(env, ns) })
    ctl.setRank(5)
    ctl.fire("SKILL_LINES_CHANGED")
    T.eq(rowsOf(env, "rank")[1].old, nil)
    T.eq(rowsOf(env, "rank")[1].gap, 3)
    T.eq(rowsOf(env, "rank")[1].unread, "yes")
    noErrors(env, ctl)
  end)
end)

T.describe("Fishing trace: cast rows", function()
  T.it("a cast with a known Fishing ID is a row; another spell's is not", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl, 1240948)
    cast(ctl, CRAFT)
    T.deepEq(rowsOf(env, "cast"), { { e = "cast", at = ctl.serverTime, session = 1, map = 9901, spell = 1240948, known = "yes" } })
    noErrors(env, ctl)
  end)

  T.it("an unknown ID the client names as it names spell 7620 is a row marked unknown, in any language", function()
    for _, name in ipairs({ "Fishing", "Angeln" }) do
      local env, ctl = login({ rank = 1, name = name })
      cast(ctl, UNKNOWN_FISHING)
      T.eq(#rowsOf(env, "cast"), 1, name)
      T.eq(rowsOf(env, "cast")[1].spell, UNKNOWN_FISHING)
      T.eq(rowsOf(env, "cast")[1].known, "no")
      noErrors(env, ctl)
    end
  end)

  T.it("a secret spell ID or a secret name is never compared and adds no row", function()
    local SECRET_ID = 990088
    local env, ctl = login({ rank = 1, secrets = { [SECRET_ID] = true } })
    ctl.spells[SECRET_ID], ctl.spellNameCalls = "Fishing", {}
    cast(ctl, SECRET_ID)
    T.deepEq(ctl.spellNameCalls, {}, "a secret ID reaches no API")
    T.eq(#rowsOf(env, "cast"), 0)
    env.issecretvalue = function(v) return v == "Fishing" end -- now the client hides the name of the cast
    cast(ctl, UNKNOWN_FISHING)
    T.eq(#rowsOf(env, "cast"), 0)
    cast(ctl, FISHING)
    T.eq(rowsOf(env, "cast")[1].known, "yes", "a listed ID needs no name")
    noErrors(env, ctl)
    env, ctl = login({ rank = 1, secrets = { Fishing = true } }) -- hidden at login: nothing to compare with
    env.issecretvalue = function() return false end
    cast(ctl, UNKNOWN_FISHING)
    T.eq(#rowsOf(env, "cast"), 0)
    noErrors(env, ctl)
  end)

  -- In the client a secret raises when it is compared at all, which a stub string cannot show; these values do.
  T.it("a secret name reaches no comparison", function()
    local env, _, ns = login({ rank = 1 })
    T.eq(ns.FishingTrace:IsFishingName("Fishing"), true)
    local meta = { __eq = function() error("compared a secret") end }
    local plain, secret = setmetatable({}, meta), setmetatable({}, meta)
    env.issecretvalue = function(v) return rawequal(v, secret) end
    ns.FishingTrace.name = plain
    T.eq(ns.FishingTrace:IsFishingName(secret), nil)
  end)

  T.it("a name the client could not give at login is read again when the skill lines change", function()
    local env, ctl = W.new()
    ctl.spells[UNKNOWN_FISHING] = "Fishing" -- 7620 has no name yet
    W.boot(env)
    cast(ctl, UNKNOWN_FISHING)
    T.eq(#rowsOf(env, "cast"), 0)
    ctl.spells[FISHING] = "Fishing"
    ctl.fire("SKILL_LINES_CHANGED")
    cast(ctl, UNKNOWN_FISHING)
    T.eq(#rowsOf(env, "cast"), 1)
  end)

  T.it("another spell's cast asks the client nothing more than its name", function()
    local env, ctl = login({ rank = 1 })
    local before = #ctl.spellNameCalls
    local calls = 0
    for _, name in ipairs({ "GetServerTime", "GetProfessions", "UnitClass", "UnitRace" }) do
      local real = env[name]
      env[name] = function(...) calls = calls + 1 return real(...) end
    end
    for _ = 1, 50 do cast(ctl, CRAFT) end
    T.eq(#ctl.spellNameCalls - before, 50, "the probe's own read, one per cast")
    T.eq(calls, 0)
    T.eq(#trace(env), 1, "the login row alone")
  end)

  T.it("no cast is recorded while capture is off", function()
    local env, ctl = login({ rank = 1 })
    ctl.slash("capture off")
    cast(ctl)
    T.eq(#rowsOf(env, "cast"), 0)
    noErrors(env, ctl)
  end)
end)

T.describe("Fishing trace: window rows", function()
  T.it("a fishing window after a cast is one row, with what the client said, the loot, the catch and Catch's verdict", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl)
    ctl.advance(9)
    loot(ctl)
    T.deepEq(rowsOf(env, "window"), { { e = "window", at = ctl.serverTime, session = 1, map = 9901, window = "1.1", spell = FISHING,
      castAge = 9, ready = "yes", slots = 1, item = FISH, src = "GameObject", own = "yes", catch = "yes", confirmed = "yes" } })
    T.eq(cap(env).windows[1].id, "1.1")
    noErrors(env, ctl)
  end)

  T.it("a fish left behind is confirmed no; a verdict still to come is no value at all", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl)
    loot(ctl, { noReceipt = true })
    T.eq(rowsOf(env, "window")[1].confirmed, nil)
    ctl.advance(5)
    T.eq(rowsOf(env, "window")[1].confirmed, "no")
    T.eq(rowsOf(env, "window")[1].catch, "yes", "the probe recorded the loot")
    noErrors(env, ctl)
  end)

  T.it("fishing loot with no cast before it is a row without a cast", function()
    local env, ctl = login({ rank = 1 })
    loot(ctl)
    local row = rowsOf(env, "window")[1]
    T.eq(row.ready, "yes")
    T.eq(row.castAge, nil)
    T.eq(row.spell, nil)
    noErrors(env, ctl)
  end)

  T.it("other loot counts only within 40 s of a Fishing cast, and says what it came from", function()
    local env, ctl = login({ rank = 1 })
    loot(ctl, { fishing = false, source = MOB, id = JUNK })
    ctl.advance(10)
    cast(ctl)
    ctl.advance(40)
    loot(ctl, { fishing = false, source = MOB, id = JUNK })
    ctl.advance(10)
    loot(ctl, { fishing = false, source = "Creature-0-1-2-3-990800-00000BEEF2", id = JUNK })
    T.eq(#cap(env).windows, 3)
    local rows = rowsOf(env, "window")
    T.eq(#rows, 1)
    T.eq(rows[1].window, "1.2")
    T.eq(rows[1].castAge, 40)
    T.eq(rows[1].ready, "no")
    T.eq(rows[1].src, "Creature")
    T.eq(rows[1].catch, "no")
    T.eq(rows[1].confirmed, nil)
    noErrors(env, ctl)
  end)

  T.it("a window after an unknown Fishing ID's cast shows that nothing recorded its fish", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl, UNKNOWN_FISHING)
    ctl.advance(9)
    loot(ctl, { fishing = false }) -- IsFishingLoot() missed it too, and no rule infers it from an unlisted ID
    local row = rowsOf(env, "window")[1]
    T.eq(row.spell, UNKNOWN_FISHING)
    T.eq(row.item, FISH)
    T.eq(row.catch, "no")
    T.eq(#cap(env).catches, 0)
    noErrors(env, ctl)
  end)

  T.it("several reads of a window stay one row: READY and OPENED apart, a yes stands, and late slots count", function()
    local env, ctl = login({ rank = 1 })
    ctl.loot = { isFishing = false, slots = {} }
    ctl.fire("LOOT_READY", false)
    T.eq(#rowsOf(env, "window"), 0, "nothing says fishing yet")
    loot(ctl, { keepOpen = true }) -- LOOT_READY again: yes, one slot
    ctl.loot.isFishing, ctl.loot.slots[1].link = false, link(JUNK)
    ctl.fire("LOOT_READY", false)
    ctl.loot.slots[1] = nil
    ctl.fire("LOOT_OPENED", false, false)
    local rows = rowsOf(env, "window")
    T.eq(#rows, 1)
    T.eq(rows[1].ready, "yes")
    T.eq(rows[1].opened, "no")
    T.eq(rows[1].slots, 1, "the most any read listed")
    T.eq(rows[1].item, FISH, "from the first read that listed one")
    T.eq(rows[1].catch, "yes")
    noErrors(env, ctl)
  end)

  T.it("a window whose first read lists nothing is a catch once a read lists the fish", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl)
    ctl.advance(9)
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", true)
    T.eq(rowsOf(env, "window")[1].catch, "no", "nothing to record yet")
    ctl.advance(0.25)
    loot(ctl)
    T.eq(#rowsOf(env, "window"), 1)
    T.eq(rowsOf(env, "window")[1].catch, "yes")
    T.eq(rowsOf(env, "window")[1].confirmed, "yes")
    T.eq(#cap(env).catches, 1)
    has(section(env.AzerothAquariumDB), "conclusion: every fishing window after a cast was recorded as a catch")
    noErrors(env, ctl)
  end)

  T.it("a next cast before the window's last read splits its record, not its catch", function()
    for _, slots in ipairs({ { { link = link(FISH), sources = { POOL, 1 } } }, {} }) do
      local env, ctl = login({ rank = 1 })
      cast(ctl)
      ctl.advance(9)
      loot(ctl, { keepOpen = true })
      cast(ctl)
      ctl.advance(0.25)
      ctl.loot = { isFishing = true, slots = slots }
      ctl.fire("LOOT_OPENED", true, false)
      local rows = rowsOf(env, "window")
      T.eq(#rows, 2)
      T.eq(rows[1].catch .. rows[2].catch, "yesyes", #slots .. " slots in the second")
      T.eq(#cap(env).catches, 1)
      noErrors(env, ctl)
    end
  end)

  T.it("a next cast before the read that lists the fish leaves the empty window's row recorded too", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl)
    ctl.advance(9)
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", true)
    cast(ctl)
    ctl.advance(0.25)
    loot(ctl)
    local rows = rowsOf(env, "window")
    T.eq(#rows, 2)
    T.eq(rows[1].catch .. rows[2].catch, "yesyes", "one catch, and it was stored")
    T.eq(#cap(env).catches, 1)
    noErrors(env, ctl)
  end)

  T.it("a cast only its channel shows starts another window, which has no catch until one is stored", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl)
    ctl.advance(9)
    loot(ctl, { keepOpen = true }) -- its LOOT_CLOSED never comes
    ctl.advance(5)
    ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-2", FISHING)
    ctl.advance(8)
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", true)
    local rows = rowsOf(env, "window")
    T.eq(#rows, 2)
    T.eq(rows[1].catch, "yes")
    T.eq(rows[2].catch, "no")
    noErrors(env, ctl)
  end)

  -- The last window's fish is listed once more just after the next cast (0.15 s after a late LOOT_CLOSED).
  local function repeatAfterCast(spell, closes, off, uncast, deniedFirst)
    local env, ctl = login({ rank = 1 })
    if not uncast then cast(ctl) end
    ctl.advance(9)
    if deniedFirst then
      ctl.loot = { isFishing = false, slots = { { link = link(FISH) } } } -- naming no source
      ctl.fire("LOOT_READY", true)
    end
    loot(ctl, { keepOpen = true })
    ctl.advance(10)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.05)
    cast(ctl, spell)
    ctl.advance(0.1)
    if off then ctl.slash("capture off") end
    ctl.fire("LOOT_READY", true)
    if closes then ctl.fire("LOOT_CLOSED") end
    if off then ctl.slash("capture on") end
    ctl.advance(9)
    return env, ctl
  end

  T.it("the next cast's bite is its own window, whatever was read just after the cast", function()
    local env, ctl = repeatAfterCast(FISHING, false)
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", true)
    local rows = rowsOf(env, "window")
    T.eq(#rows, 3)
    T.eq(rows[1].catch .. rows[2].catch .. rows[3].catch, "yesyesno", "the bite listed nothing")
    T.eq(#cap(env).catches, 1)
    noErrors(env, ctl)
  end)

  T.it("a bite soon after the last window closed again is its own window too", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl)
    ctl.advance(9)
    loot(ctl, { keepOpen = true })
    ctl.advance(10)
    ctl.fire("LOOT_CLOSED")
    cast(ctl)
    ctl.advance(1.2)
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(1.8)
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", true)
    local rows = rowsOf(env, "window")
    T.eq(#rows, 3)
    T.eq(rows[3].catch, "no", "it listed nothing")
    noErrors(env, ctl)
  end)

  T.it("a next cast between a denied read and the one that calls it fishing takes nothing from either cast", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl, UNKNOWN_FISHING)
    ctl.advance(9)
    loot(ctl, { fishing = false, keepOpen = true })
    T.eq(#cap(env).catches, 0)
    cast(ctl, UNKNOWN_FISHING)
    ctl.advance(0.25)
    ctl.loot.isFishing = true
    ctl.fire("LOOT_OPENED", true, false)
    ctl.fire("LOOT_CLOSED")
    T.eq(#cap(env).catches, 1)
    has(section(env.AzerothAquariumDB), "conclusion: every fishing window after a cast was recorded as a catch")
    ctl.advance(9)
    loot(ctl, { fishing = false })
    local rows = rowsOf(env, "window")
    T.eq(rows[#rows].own, "yes", "the second cast's own fish, which nothing recorded")
    has(section(env.AzerothAquariumDB), "conclusion: 1 fishing windows were NOT recorded as catches: 1.3")
    noErrors(env, ctl)
  end)

  T.it("a mob's window is no catch, though it listed nothing at first and the bobber bit within 2 s of its close", function()
    local mob = { { link = link(JUNK), sources = { MOB, 1 } } }
    for _, second in ipairs({ mob, {} }) do -- a creature's loot at the second read, or nothing again
      local env, ctl = login({ rank = 1 })
      cast(ctl)
      ctl.advance(4)
      ctl.loot = { isFishing = false, slots = {} }
      ctl.fire("LOOT_OPENED", true, false)
      ctl.loot.slots = second
      ctl.fire("LOOT_READY", true)
      ctl.advance(1.3)
      ctl.fire("LOOT_CLOSED")
      ctl.advance(1)
      loot(ctl)
      local rows = rowsOf(env, "window")
      T.eq(#rows, 2)
      T.eq(rows[1].catch .. rows[2].catch, "noyes")
      T.eq(#cap(env).catches, 1)
      has(section(env.AzerothAquariumDB), "fishing windows: 1 recorded as a catch, 0 not")
      noErrors(env, ctl)
    end
  end)

  T.it("a catch only a listed ID's recast lets the addon infer, at a repeat, was no miss in its first window either", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl, UNKNOWN_FISHING)
    ctl.advance(4)
    loot(ctl, { fishing = false, keepOpen = true })
    ctl.advance(5)
    ctl.fire("LOOT_CLOSED")
    cast(ctl, FISHING)
    ctl.advance(0.1)
    ctl.fire("LOOT_READY", true)
    T.eq(#cap(env).catches, 1)
    local rows = rowsOf(env, "window")
    T.eq(#rows, 2)
    T.eq(rows[1].catch .. rows[2].catch, "yesyes")
    noErrors(env, ctl)
  end)

  T.it("a recast just before a bite is not that bite's cast: the next bite has it", function()
    for _, first in ipairs({ { true }, { false }, { true, true } }) do
      local said, deniedFirst = first[1], first[2]
      local env, ctl = login({ rank = 1 })
      cast(ctl, UNKNOWN_FISHING)
      ctl.advance(9)
      cast(ctl, UNKNOWN_FISHING)
      cast(ctl, UNKNOWN_FISHING) -- pressed twice
      ctl.advance(0.05)
      if deniedFirst then
        ctl.loot = { isFishing = false, slots = {} }
        ctl.fire("LOOT_READY", true)
      end
      loot(ctl, { fishing = said })
      ctl.advance(9)
      loot(ctl, { fishing = false })
      local rows = rowsOf(env, "window")
      T.eq(#rows, 2)
      T.eq(rows[1].castAge, 9)
      T.eq(rows[1].own, "yes", tostring(said) .. " " .. tostring(deniedFirst))
      T.eq(rows[2].castAge, 9)
      T.eq(rows[2].own, "yes")
      has(section(env.AzerothAquariumDB), said and "NOT recorded as catches: 1.2" or "NOT recorded as catches: 1.1 1.2")
      noErrors(env, ctl)
    end
  end)

  T.it("a cast just before a window is the only one to name when the one before it is too old", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl, UNKNOWN_FISHING)
    ctl.advance(41)
    cast(ctl)
    ctl.advance(0.05)
    loot(ctl)
    T.eq(rowsOf(env, "window")[1].spell, FISHING)
    T.eq(rowsOf(env, "window")[1].castAge, 0)
    noErrors(env, ctl)
  end)

  T.it("a chest's window stays other loot when a bite follows within 2 s of its close", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl)
    ctl.advance(4)
    cast(ctl, CRAFT) -- opening the chest, so nothing infers it from the Fishing cast
    loot(ctl, { fishing = false, source = "GameObject-0-1-2-3-990960-0000C4E5A1", id = JUNK, keepOpen = true })
    ctl.advance(2.5)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(1)
    ctl.loot = { isFishing = true, slots = { { link = link(FISH) } } } -- the client names no source for it
    ctl.fire("LOOT_READY", true)
    local rows = rowsOf(env, "window")
    T.eq(#rows, 2)
    T.eq(rows[1].catch .. rows[2].catch, "noyes")
    noErrors(env, ctl)
  end)

  T.it("an empty read just after the next cast does not take that cast's bite, though its window never closed", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl, UNKNOWN_FISHING)
    ctl.advance(9)
    loot(ctl, { keepOpen = true })
    ctl.advance(4)
    ctl.fire("LOOT_CLOSED")
    cast(ctl, UNKNOWN_FISHING)
    ctl.advance(0.1)
    ctl.loot = { isFishing = false, slots = {} }
    ctl.fire("LOOT_READY", true)
    ctl.advance(9)
    loot(ctl, { fishing = false })
    local rows = rowsOf(env, "window")
    T.eq(rows[#rows].own, "yes")
    T.eq(rows[#rows].spell, UNKNOWN_FISHING)
    has(section(env.AzerothAquariumDB), "conclusion: 1 fishing windows were NOT recorded as catches: " .. rows[#rows].window)
    noErrors(env, ctl)
  end)

  T.it("a denied read, a recast and an empty read before the fish is stored leave one catch and no miss", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl, UNKNOWN_FISHING)
    ctl.advance(9)
    loot(ctl, { fishing = false, keepOpen = true })
    cast(ctl, UNKNOWN_FISHING)
    ctl.advance(0.1)
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", true)
    loot(ctl)
    T.eq(#cap(env).catches, 1)
    has(section(env.AzerothAquariumDB), "conclusion: every fishing window after a cast was recorded as a catch")
    noErrors(env, ctl)
  end)

  T.it("an object another spell opened is not the Fishing cast's, though its loot joins an empty window's record", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl)
    ctl.advance(5)
    ctl.loot = { isFishing = false, slots = {} }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_CLOSED")
    cast(ctl, CRAFT)
    ctl.advance(1)
    loot(ctl, { fishing = false, source = "GameObject-0-1-2-3-990960-0000C4E5A1", id = JUNK })
    local rows = rowsOf(env, "window")
    T.eq(#rows, 1)
    T.eq(rows[1].own, "no")
    has(section(env.AzerothAquariumDB), "conclusion: fishing was seen, but no fishing window")
    noErrors(env, ctl)
  end)

  T.it("a cast's age is counted from the read that lists its loot, when an empty window's record was there before it", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl)
    ctl.advance(5)
    ctl.loot = { isFishing = false, slots = {} }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.1)
    cast(ctl, UNKNOWN_FISHING)
    ctl.advance(1.6)
    loot(ctl)
    local rows = rowsOf(env, "window")
    T.eq(#rows, 1)
    T.eq(rows[1].spell, UNKNOWN_FISHING)
    T.eq(rows[1].castAge, 1)
    noErrors(env, ctl)
  end)

  T.it("the last catch, read again after the next cast, does not use that cast up", function()
    for _, how in ipairs({ {}, { off = true }, { uncast = true }, { open = true }, { deniedFirst = true } }) do
      local env, ctl = repeatAfterCast(UNKNOWN_FISHING, not how.open, how.off, how.uncast, how.deniedFirst)
      loot(ctl, { fishing = false })
      local rows = rowsOf(env, "window")
      T.eq(rows[#rows].own, "yes")
      T.eq(rows[#rows].spell, UNKNOWN_FISHING)
      if not how.off then T.eq(rows[2].spell, not how.uncast and FISHING or nil, "the cast the last catch came from, if any") end
      has(section(env.AzerothAquariumDB), "conclusion: 1 fishing windows were NOT recorded as catches: " .. rows[#rows].window)
      noErrors(env, ctl)
    end
  end)

  T.it("a slot the client gave no item for is no recorded catch", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl)
    ctl.loot = { isFishing = true, slots = { { slotType = 1, sources = { POOL, 1 } } } }
    ctl.fire("LOOT_READY", true)
    T.eq(#cap(env).catches, 1, "what the read saw is kept")
    T.eq(rowsOf(env, "window")[1].catch, "no")
    loot(ctl, { keepOpen = true })
    T.eq(#cap(env).catches, 2)
    T.eq(rowsOf(env, "window")[1].catch, "yes")
    for _, slot in ipairs({ { slotType = 3, currencyID = 990790, sources = { POOL, 1 } }, { slotType = 2, sources = { POOL, 5 } } }) do
      env, ctl = login({ rank = 1 })
      cast(ctl)
      ctl.loot = { isFishing = true, slots = { slot } }
      ctl.fire("LOOT_READY", true)
      T.eq(rowsOf(env, "window")[1].catch, "yes", "a currency or money is: type " .. slot.slotType)
      noErrors(env, ctl)
    end
  end)

  T.it("LOOT_OPENED alone can say a window is fishing loot", function()
    local env, ctl = login({ rank = 1 })
    loot(ctl, { fishing = false, keepOpen = true })
    ctl.loot.isFishing = true
    ctl.fire("LOOT_OPENED", false, false)
    local row = rowsOf(env, "window")[1]
    T.eq(row.ready, "no", "from the read before the row began")
    T.eq(row.opened, "yes")
    noErrors(env, ctl)
  end)

  T.it("IsFishingLoot() true only at LOOT_CLOSED still makes a row", function()
    local env, ctl = login({ rank = 1 })
    loot(ctl, { fishing = false, keepOpen = true })
    T.eq(#rowsOf(env, "window"), 0)
    ctl.loot.isFishing = true
    ctl.fire("LOOT_CLOSED")
    local row = rowsOf(env, "window")[1]
    T.eq(row.ready, "no")
    T.eq(row.closed, "yes")
    noErrors(env, ctl)
  end)

  -- Adapters/Catch.lua's rules for loot IsFishingLoot() does not vouch for: only from objects, at most 30 s after the
  -- cast, no other cast since, and one cast for one window.
  T.it("own says whether a window's loot can only be the Fishing cast's", function()
    local CHEST = "GameObject-0-1-2-3-990960-0000C4E5A1"
    local function last(env) local rows = rowsOf(env, "window") return rows[#rows] end
    local function no(opts) opts.fishing, opts.noReceipt = false, true return opts end

    local env, ctl = login({ rank = 1 })
    cast(ctl, UNKNOWN_FISHING)
    ctl.advance(8)
    loot(ctl, no({}))
    T.eq(last(env).own, "yes", "an unlisted Fishing ID's cast counts too")
    ctl.advance(5)
    loot(ctl, no({ source = CHEST }))
    T.eq(last(env).window, "1.2")
    T.eq(last(env).own, "no", "the cast had its window")
    ctl.advance(5)
    cast(ctl)
    ctl.advance(30)
    loot(ctl, no({}))
    T.eq(last(env).own, "yes", "30 s after the cast")
    ctl.advance(5)
    cast(ctl)
    ctl.advance(31)
    loot(ctl, no({ source = CHEST }))
    T.eq(last(env).own, "no", "more than 30 s after the cast")
    ctl.advance(5)
    cast(ctl)
    cast(ctl, CRAFT) -- in the same clock tick
    ctl.advance(3)
    loot(ctl, no({ source = CHEST }))
    T.eq(last(env).own, "no", "another spell's cast came between")
    ctl.advance(5)
    cast(ctl)
    ctl.advance(3)
    loot(ctl, no({ source = MOB }))
    T.eq(last(env).own, "no", "a creature's loot")
    ctl.advance(5)
    loot(ctl, no({}))
    T.eq(last(env).own, "yes", "the creature's window left the cast to the bobber")

    ctl.advance(5)
    cast(ctl)
    ctl.advance(3)
    ctl.loot = { isFishing = false, slots = { { link = link(FISH), sources = { POOL, 1, MOB, 1 } } } }
    ctl.fire("LOOT_READY", true)
    T.eq(last(env).own, "no", "a slot that merges a creature's loot")
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")

    ctl.advance(10)
    cast(ctl)
    ctl.advance(3)
    loot(ctl, no({}))
    ctl.slash("capture off")
    cast(ctl, UNKNOWN_FISHING)
    ctl.advance(5)
    ctl.slash("capture on")
    loot(ctl, no({ source = CHEST }))
    T.eq(last(env).own, "yes", "a cast made while capture was off is a new cast")

    for _, fishing in ipairs({ true, false }) do
      ctl.advance(10)
      cast(ctl, UNKNOWN_FISHING)
      ctl.advance(3)
      ctl.slash("capture off")
      loot(ctl, { fishing = fishing })
      ctl.slash("capture on")
      ctl.advance(5)
      loot(ctl, no({ source = CHEST }))
      T.eq(last(env).own, "no", "the cast's fish was caught while capture was off")
      ctl.advance(10)
      cast(ctl, UNKNOWN_FISHING)
      ctl.advance(3)
      ctl.slash("capture off")
      loot(ctl, no({ source = MOB }))
      ctl.slash("capture on")
      ctl.advance(5)
      loot(ctl, no({}))
      T.eq(last(env).own, "yes", "a creature looted while capture was off left the cast")
    end

    ctl.advance(10)
    cast(ctl)
    ctl.advance(3)
    ctl.loot = { isFishing = false, slots = { { link = link(FISH) } } } -- an item that names no source
    ctl.fire("LOOT_READY", true)
    T.eq(last(env).own, "unclear")
    ctl.loot.isFishing = true
    ctl.fire("LOOT_CLOSED")
    ctl.advance(5)
    loot(ctl, no({ source = CHEST }))
    T.eq(last(env).own, "no", "a window LOOT_CLOSED called fishing had the cast")

    ctl.advance(10)
    cast(ctl)
    ctl.advance(3)
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(5)
    loot(ctl, no({}))
    T.eq(last(env).own, "yes", "a fishing window that listed nothing leaves it, as in Catch")
    noErrors(env, ctl)
  end)

  T.it("the cast vouches as long as it does for Adapters/Catch", function()
    local _, _, ns = login({ rank = 1 })
    T.eq(ns.FishingTrace.INFER_SECONDS, ns.Catch.CAST_SECONDS)
  end)

  T.it("own is unclear when the client hid what would decide it, until a read shows it", function()
    local HIDDEN = "hidden"
    local function read(env, ctl, fishing, slots, n)
      env.IsFishingLoot = function() return fishing end
      ctl.loot = { slots = slots }
      env.GetNumLootItems = function() return n or #slots end
      ctl.fire("LOOT_READY", false)
      return rowsOf(env, "window")[1]
    end
    local function start()
      local env, ctl = login({ rank = 1, secrets = { [HIDDEN] = true } })
      cast(ctl)
      ctl.advance(3)
      return env, ctl
    end
    local fishSlot, mobSlot = { link = link(FISH), sources = { POOL, 1 } }, { link = link(FISH), sources = { MOB, 1 } }
    local env, ctl = start()
    T.eq(read(env, ctl, false, {}).own, "no", "nothing listed, nothing hidden")
    T.eq(read(env, ctl, false, {}, HIDDEN).own, "unclear", "a hidden count")
    T.eq(rowsOf(env, "window")[1].slots, "<secret>")
    T.eq(read(env, ctl, false, {}).own, "unclear", "an empty read clears nothing up")
    T.eq(rowsOf(env, "window")[1].slots, "<secret>")
    T.eq(read(env, ctl, false, { mobSlot }).own, "no", "a creature's after all")
    T.eq(rowsOf(env, "window")[1].slots, 1)
    noErrors(env, ctl)
    env, ctl = start()
    T.eq(read(env, ctl, false, { { link = link(FISH), sources = { HIDDEN, 1 } } }).own, "unclear", "a hidden source")
    T.eq(read(env, ctl, false, { { slotType = 0 } }).own, "unclear", "an emptied slot clears nothing up")
    T.eq(read(env, ctl, false, { { link = link(FISH), sources = { POOL, 1, HIDDEN, 1 } } }).own, "unclear", "one of two hidden")
    T.eq(read(env, ctl, false, { fishSlot, { link = link(JUNK), sources = { HIDDEN, 1, MOB, 1 } } }).own, "unclear",
      "a sound slot cannot vouch for one whose source is hidden")
    T.eq(read(env, ctl, false, { fishSlot }).own, "yes")
    ctl.advance(31)
    T.eq(read(env, ctl, false, { fishSlot }).own, "yes", "a yes stands")
    T.eq(read(env, ctl, HIDDEN, { fishSlot }).own, "yes", "over a hidden answer too")
    T.eq(#rowsOf(env, "window"), 1)
    noErrors(env, ctl)
    env, ctl = start()
    T.eq(read(env, ctl, false, { { link = HIDDEN, sources = { POOL, 1 } } }).own, "unclear", "a hidden item")
    env, ctl = start()
    T.eq(read(env, ctl, HIDDEN, {}).own, "unclear", "a hidden answer")
    env, ctl = start()
    T.eq(read(env, ctl, HIDDEN, { { slotType = 2, sources = { MOB, 5 } } }).own, "no", "a creature's money needs no answer")
    env, ctl = start()
    ctl.advance(35)
    T.eq(read(env, ctl, HIDDEN, { fishSlot }).own, "unclear", "too late to infer, but the answer was hidden")
    noErrors(env, ctl)
  end)

  T.it("values the client hides are stored as <secret>, never tested", function()
    local env, ctl = login({ rank = 1 })
    local HIDDEN = "hidden"
    env.issecretvalue = function(v) return v == HIDDEN or v == link(FISH) end
    env.IsFishingLoot = function() return HIDDEN end
    cast(ctl)
    loot(ctl, { keepOpen = true })
    env.GetNumLootItems = function() return HIDDEN end
    loot(ctl, { keepOpen = true, source = MOB })
    local rows = rowsOf(env, "window")
    T.eq(rows[1].ready, "<secret>")
    T.eq(rows[1].item, nil)
    T.eq(rows[1].slots, 1)
    noErrors(env, ctl)
    env, ctl = login({ rank = 1 })
    env.issecretvalue = function(v) return v == HIDDEN end
    env.GetNumLootItems = function() return HIDDEN end
    loot(ctl, { keepOpen = true })
    T.eq(rowsOf(env, "window")[1].slots, "<secret>")
    T.eq(rowsOf(env, "window")[1].catch, "no", "no slot could be read")
    noErrors(env, ctl)
  end)

  T.it("a catch the damaged catch list could not take is not called recorded", function()
    local env, ctl = login({ rank = 1, saved = { schema = 4, capture = { enabled = true, catches = { [2] = { itemID = FISH } } } } })
    cast(ctl)
    loot(ctl)
    T.eq(rowsOf(env, "window")[1].catch, "no")
    T.eq(rowsOf(env, "window")[1].confirmed, "yes")
    local text = section(env.AzerothAquariumDB)
    has(text, "fishing windows: 0 recorded as a catch, 1 not; Catch confirmed 1, left 0 unconfirmed")
    has(text, "conclusion: 1 fishing windows were NOT recorded as catches: 1.1")
  end)

  T.it("no window is recorded while capture is off", function()
    local env, ctl = login({ rank = 1 })
    ctl.slash("capture off")
    cast(ctl)
    loot(ctl)
    T.eq(#rowsOf(env, "window"), 0)
    noErrors(env, ctl)
  end)
end)

T.describe("Fishing trace: the list", function()
  T.it("keeps the first 100 rows and the last 200, and counts the ones between, across logins", function()
    local env, ctl, ns = login({ rank = 1 })
    for i = 1, 450 do
      ctl.serverTime = i
      cast(ctl)
    end
    local rows = trace(env)
    T.eq(#rows, 300)
    T.eq(rows[1].e, "login")
    T.eq(rows[100].at, 99, "the 100th row is the 99th cast")
    T.eq(rows[101].at, 251, "then the last 200 casts")
    T.eq(rows[300].at, 450)
    T.eq(cap(env).meta.fishingTraceState.dropped, 151)
    env = login({ rank = 1, saved = saved(env, ns) })
    T.eq(#trace(env), 300)
    T.eq(trace(env)[101].at, 252)
    T.eq(trace(env)[300].e, "login")
    T.eq(cap(env).meta.fishingTraceState.dropped, 152)
    noErrors(env, ctl)
  end)

  T.it("a window whose row was dropped still takes its verdict without an error", function()
    local env, ctl = login({ rank = 1 })
    for _ = 1, 99 do cast(ctl) end
    loot(ctl, { noReceipt = true })
    for _ = 1, 250 do cast(ctl) end
    T.eq(#rowsOf(env, "window"), 0)
    ctl.advance(5)
    T.eq(#cap(env).windows[1].verdicts, 1)
    T.eq(cap(env).windows[1].verdicts[1].confirmed, false)
    T.eq(#rowsOf(env, "window"), 0)
    noErrors(env, ctl)
  end)

  T.it("a damaged trace keeps its readable rows in order, says so, and recording goes on", function()
    local one, two = { e = "cast", at = 1, spell = FISHING }, { e = "cast", at = 2, spell = FISHING }
    for _, case in ipairs({
      { trace = "broken", state = 5, kept = 0 },
      { trace = { [2] = one, [7] = two }, state = { ranks = "broken", dropped = "x" }, kept = 2 },
      { trace = { [2] = one, [7] = two }, state = { ranks = {}, pinned = {} }, kept = 2 },
      { trace = { one, two, "broken" }, state = { ranks = {}, pinned = {} }, kept = 2 },
      { trace = { one, "broken", two, note = one }, state = { ranks = { ["8.1"] = "x" }, pinned = {}, dropped = -1 }, kept = 2 },
    }) do
      local env, ctl = login({ rank = 3, saved = { schema = 4, capture = { enabled = true,
        meta = { fishingTrace = case.trace, fishingTraceState = case.state } } } })
      local rows = trace(env)
      T.eq(#rows, case.kept + 1)
      if case.kept > 0 then
        T.eq(rows[1].at, 1)
        T.eq(rows[2].at, 2)
      end
      T.eq(rows[#rows].e, "login")
      T.eq(rows[#rows].damaged, "yes")
      T.eq(rows[#rows].prev, nil)
      for _ = 1, 400 do cast(ctl) end
      T.eq(#rows, 300)
      T.eq(cap(env).meta.fishingTraceState.dropped, case.kept + 101)
      noErrors(env, ctl)
    end
    local env = login({ rank = 3 })
    T.eq(trace(env)[1].damaged, nil)
  end)

  T.it("a lost state is rebuilt from the rows: the last ranks and the pins", function()
    local env, ctl, ns = login({ rank = 1 })
    cast(ctl)
    loot(ctl)
    ctl.setRank(2)
    ctl.fire("SKILL_LINES_CHANGED")
    for _, lose in ipairs({ function(m) m.fishingTraceState = nil end, function(m) m.fishingTraceState = 5 end,
      function(m) m.fishingTraceState.ranks, m.fishingTraceState.pinned = nil, nil end }) do
      local db = saved(env, ns)
      lose(db.capture.meta)
      local later = login({ rank = 5, saved = db })
      local row = rowsOf(later, "login")[2]
      T.eq(row.prev, 2)
      T.eq(row.gap, 3)
      T.eq(row.damaged, "yes")
      T.deepEq(cap(later).meta.fishingTraceState.pinned, { "1.1" })
    end
  end)

  T.it("a damaged list of pins keeps the readable ids in order, the newest 100 at most", function()
    local env = login({ rank = 1, saved = { schema = 4, capture = { enabled = true, meta = { fishingTrace = {},
      fishingTraceState = { ranks = {}, pinned = { [1] = "1.1", [3] = "1.3", [4] = 5, [7] = "1.7" } } } } } })
    T.deepEq(cap(env).meta.fishingTraceState.pinned, { "1.1", "1.3", "1.7" })
    T.eq(trace(env)[1].damaged, "yes")
    -- The rows still name a window whose pin was lost: it takes its place among them, by session and number.
    env = login({ rank = 1, saved = { schema = 4, capture = { enabled = true, meta = {
      fishingTrace = { { e = "window", window = "2.9" }, { e = "window", window = "2.10" }, { e = "window", window = "x" } },
      fishingTraceState = { ranks = {}, pinned = { 7, "2.10", "10.1", "nonsense" } } } } } })
    T.deepEq(cap(env).meta.fishingTraceState.pinned, { "2.9", "2.10", "10.1" })
    env = login({ rank = 1, saved = { schema = 4, capture = { enabled = true, meta = { fishingTrace = {},
      fishingTraceState = { ranks = {}, pinned = { "1.1", "nonsense" } } } } } })
    T.eq(trace(env)[1].damaged, "yes", "an id that is no window's")
    local many = {}
    for i = 1, 130 do many[i] = "1." .. i end
    env = login({ rank = 1, saved = { schema = 4, capture = { enabled = true, meta = { fishingTrace = {},
      fishingTraceState = { ranks = {}, pinned = many } } } } })
    T.eq(#cap(env).meta.fishingTraceState.pinned, 100)
    T.eq(cap(env).meta.fishingTraceState.pinned[1], "1.31")
  end)

  T.it("survives the migrations untouched, and a save without one starts one", function()
    for schema = 1, 4 do
      local row = { e = "cast", at = 1, session = 1, map = 1, spell = FISHING, known = "yes" }
      local db = { schema = schema, capture = { enabled = true, sessions = 7,
        meta = { fishingTrace = { row }, fishingTraceState = { dropped = 3, ranks = { ["8.1"] = 2 }, pinned = {} } } } }
      local env, ctl = login({ rank = 4, saved = db })
      T.eq(env.AzerothAquariumDB.schema, 4)
      T.deepEq(trace(env)[1], { e = "cast", at = 1, session = 1, map = 1, spell = FISHING, known = "yes" })
      T.eq(trace(env)[2].session, 8)
      T.eq(trace(env)[2].gap, 2)
      T.eq(cap(env).meta.fishingTraceState.dropped, 3)
      noErrors(env, ctl)
      env = login({ rank = 4, saved = { schema = schema, capture = { enabled = true, meta = {} } } })
      T.eq(#trace(env), 1)
    end
  end)

  T.it("a save from a newer build stays as it is", function()
    local db = { schema = 999, capture = { enabled = true, meta = { fishingTrace = "newer" } } }
    local env, ctl = login({ rank = 4, saved = db })
    cast(ctl)
    loot(ctl)
    T.deepEq(env.AzerothAquariumDB, { schema = 999, capture = { enabled = true, meta = { fishingTrace = "newer" } } })
    T.deepEq(ctl.errors, {})
  end)

  T.it("/aquarium capture clear empties it, and keeps the rank the next gap is measured from", function()
    local env, ctl, ns = login({ rank = 1 })
    cast(ctl)
    ctl.slash("capture clear")
    T.deepEq(trace(env), {})
    cast(ctl)
    T.eq(#trace(env), 1, "recording goes on")
    env = login({ rank = 2, saved = saved(env, ns) })
    T.eq(trace(env)[2].gap, 1)
  end)

  T.it("a damaged event ring stops neither the trace nor the window cap", function()
    local env, ctl, ns = login({ rank = 1 })
    cap(env).events = 42
    local function try(event, ...) pcall(ns.Probe.OnEvent, ns.Probe, event, ...) end
    try("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
    ctl.setRank(2)
    try("SKILL_LINES_CHANGED")
    T.eq(#rowsOf(env, "cast"), 1)
    T.eq(#rowsOf(env, "rank"), 1)
    for i = 1, 405 do
      ctl.loot = { isFishing = true, slots = { { link = link(FISH), sources = { ("GameObject-0-1-2-3-990900-%010d"):format(i), 1 } } } }
      try("LOOT_READY", true)
      ctl.advance(3)
    end
    T.eq(#cap(env).windows, 400)
    T.eq(#rowsOf(env, "window"), 297, "with the login, the cast and the skill-up, the 300 rows")
  end)

  T.it("an error in the trace is recorded and costs the probe nothing", function()
    local env, ctl, ns = login({ rank = 1 })
    ns.FishingTrace.Add = function() error("trace boom") end
    cast(ctl)
    loot(ctl)
    T.eq(#cap(env).catches, 1)
    T.eq(#cap(env).windows, 1)
    T.eq(cap(env).windows[1].verdicts[1].confirmed, true)
    T.eq(cap(env).errors[1].where, "FishingTrace:Cast")
    T.deepEq(ctl.errors, {})
  end)
end)

local function mobs(ctl, n)
  for i = 1, n do
    loot(ctl, { fishing = false, id = JUNK, noReceipt = true, source = ("Creature-0-1-2-3-990800-%010d"):format(i) })
    ctl.advance(3)
  end
end

local function fish(ctl, n, opts)
  for i = 1, n do
    cast(ctl)
    ctl.advance(8)
    local o = { source = ("GameObject-0-1-2-3-990900-%010d"):format(i) }
    for k, v in pairs(opts or {}) do o[k] = v end
    loot(ctl, o)
    ctl.advance(10)
  end
end

local function ids(env)
  local out = {}
  for i, w in ipairs(cap(env).windows) do out[i] = w.id end
  return out
end

T.describe("Fishing trace: pinned windows", function()
  T.it("fishing windows outlast 500 later mob windows, in order, and the cap still holds", function()
    local env, ctl, ns = login({ rank = 1 })
    mobs(ctl, 5)
    fish(ctl, 3)
    ctl.advance(60)
    mobs(ctl, 500)
    local got = ids(env)
    T.eq(#got, 400)
    T.eq(table.concat(got, " ", 1, 4), "1.6 1.7 1.8 1.112", "the 3 fishing windows, then the newest 397")
    T.eq(got[400], "1.508")
    env, ctl = login({ rank = 1, saved = saved(env, ns) })
    mobs(ctl, 398)
    got = ids(env)
    T.eq(#got, 400)
    T.eq(table.concat(got, " ", 1, 4), "1.6 1.7 1.8 2.2", "also in a later session")
    noErrors(env, ctl)
  end)

  T.it("at most 100 are pinned: the oldest is let go first", function()
    local env, ctl = login({ rank = 1 })
    fish(ctl, 130)
    T.eq(#cap(env).windows, 130, "letting go of a pin removes nothing by itself")
    ctl.advance(60)
    mobs(ctl, 500)
    local got = ids(env)
    T.eq(#got, 400)
    T.eq(got[1], "1.31")
    T.eq(got[100], "1.130")
    T.eq(got[101], "1.331")
    noErrors(env, ctl)
  end)

  T.it("a new fishing window at the cap costs the pin it replaces, not a newer mob's record", function()
    local env, ctl = login({ rank = 1 })
    fish(ctl, 100)
    ctl.advance(60)
    mobs(ctl, 300)
    fish(ctl, 1)
    local got = ids(env)
    T.eq(#got, 400)
    T.eq(got[1], "1.2")
    T.eq(got[100], "1.101")
    noErrors(env, ctl)
  end)

  T.it("the replay and the report read the pinned windows as they did before the mobs came", function()
    local env, ctl, ns = login({ rank = 1 })
    ctl.items[FISH] = { instant = { FISH, "Trade Goods", "Cooking", "", 991001, 7, 8 } }
    mobs(ctl, 2)
    fish(ctl, 2)
    fish(ctl, 1, { noReceipt = true })
    cast(ctl)
    ctl.advance(3)
    mobs(ctl, 1) -- a mob looted before the bite: its window follows a cast
    fish(ctl, 2)
    ctl.advance(60)
    mobs(ctl, 1) -- ends the last fishing window's record
    -- Each window's replay status, and each of its lines in the report, by id.
    local function read(db)
      local status, lines, id = {}, {}, nil
      for _, w in ipairs(Replay.run(db).windows) do status[w.id] = w.status end
      for _, l in ipairs(Report.lines(db)) do
        if not l:find("^  ") then id = l:match("^window (%S+)") end
        if id then lines[id] = (lines[id] or "") .. l .. "\n" end
      end
      return status, lines
    end
    local before, beforeLines = read(saved(env, ns))
    mobs(ctl, 500)
    local db = saved(env, ns)
    T.eq(#db.capture.windows, 400)
    for i = #db.capture.windows, 12, -1 do db.capture.windows[i] = nil end -- a few mobs do: each replay takes a while
    local after, afterLines = read(db)
    for _, w in ipairs({ { "1.3", "MATCH" }, { "1.4", "MATCH" }, { "1.5", "MATCH" }, { "1.6", "NO-VERDICT" }, { "1.7", "MATCH" }, { "1.8", "MATCH" } }) do
      T.eq(before[w[1]], w[2], w[1])
      T.eq(after[w[1]], w[2], w[1] .. " after the mobs")
      T.eq(afterLines[w[1]], beforeLines[w[1]], w[1])
      T.truthy(beforeLines[w[1]]:find("score: ok", 1, true), beforeLines[w[1]])
    end
    noErrors(env, ctl)
  end)

  T.it("a record the cap dropped takes no verdict: it goes to the ring, as before", function()
    local env, ctl, ns = login({ rank = 1 })
    fish(ctl, 100)
    ctl.advance(60)
    env, ctl, ns = login({ rank = 1, saved = saved(env, ns) })
    local at = ctl.clock
    mobs(ctl, 301) -- with the 100 pinned ones, one too many: the first mob's record goes
    T.eq(ids(env)[101], "2.2")
    ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = FISH, qty = 1, reason = "noReceipt", windowID = 1, windowAt = at, unitAt = at })
    local ring = cap(env).events
    T.eq(ring[#ring].e, "CATCH_UNCONFIRMED")
    T.eq(ring[#ring].how, "none")
    noErrors(env, ctl)
  end)
end)

T.describe("Fishing trace: the report", function()
  T.it("says so when every fishing window was a catch, with the ranks and the casts", function()
    local env, ctl = login({ rank = 1 })
    fish(ctl, 2)
    ctl.setRank(2)
    ctl.fire("SKILL_LINES_CHANGED")
    cast(ctl)
    ctl.advance(2)
    mobs(ctl, 1)
    T.eq(section(env.AzerothAquariumDB), table.concat({
      "fishing trace: 8 rows",
      "  rank: 1/75 (session 1) > 2/75 (session 1)",
      "  casts: 7620 x3",
      "  fishing windows: 2 recorded as a catch, 0 not; Catch confirmed 2, left 0 unconfirmed, gave no verdict on 0",
      "  other windows after a cast (loot of something else, or empty): 1.3",
      "  conclusion: every fishing window after a cast was recorded as a catch",
    }, "\n"))
  end)

  T.it("names the fishing windows no catch was recorded for, and calls out a spell ID the list lacks", function()
    local env, ctl = login({ rank = 1 })
    fish(ctl, 1)
    for _ = 1, 2 do
      cast(ctl, UNKNOWN_FISHING)
      ctl.advance(8)
      loot(ctl, { fishing = false })
      ctl.advance(20)
    end
    local text = section(env.AzerothAquariumDB)
    has(text, "casts: 7620 x1, 990101 x2 (NOT in Data/FishingSpells.lua)")
    has(text, "fishing windows: 1 recorded as a catch, 2 not; Catch confirmed 1, left 0 unconfirmed, gave no verdict on 2")
    has(text, "conclusion: 2 fishing windows were NOT recorded as catches: 1.2 1.3")
  end)

  T.it("says when the rank rose while nothing recorded, and shows where, for each character apart", function()
    local ctl
    local env, _, ns = login({ rank = 1 })
    env, _, ns = login({ rank = 60, max = 150, class = 1, saved = saved(env, ns) })
    env, ctl, ns = login({ rank = 1, saved = saved(env, ns) }) -- unchanged: not shown again
    ctl.slash("capture off")
    env = login({ rank = 4, saved = saved(env, ns) })
    local text = section(env.AzerothAquariumDB)
    has(text, "rank (class.race 8.1): 1/75 (session 1) > 4/75 (session 4, gap +3)")
    has(text, "rank (class.race 1.1): 60/150 (session 2)")
    has(text, "logins with capture off: session 4")
    has(text, "conclusion: rank rose by 3 while the addon was not recording")
  end)

  T.it("a missed window outranks a gap in the conclusion; both stay visible above it", function()
    local env, ctl, ns = login({ rank = 1 })
    cast(ctl, UNKNOWN_FISHING)
    loot(ctl, { fishing = false })
    env = login({ rank = 3, saved = saved(env, ns) })
    local text = section(env.AzerothAquariumDB)
    has(text, "gap +2")
    has(text, "conclusion: 1 fishing windows were NOT recorded as catches: 1.1")
  end)

  T.it("an empty window IsFishingLoot() called fishing counts as one; an empty one it did not is no fishing", function()
    local env, ctl = login({ rank = 1 })
    cast(ctl)
    ctl.loot = { isFishing = false, slots = {} }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_CLOSED")
    has(section(env.AzerothAquariumDB), "or empty): 1.1")
    ctl.advance(10)
    cast(ctl)
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", true)
    has(section(env.AzerothAquariumDB), "conclusion: 1 fishing windows were NOT recorded as catches: 1.2")
  end)

  T.it("never says nothing was seen when casts or a live skill-up were, without a window", function()
    local env, ctl = login({ rank = 1 })
    has(section(env.AzerothAquariumDB), "conclusion: no fishing seen")
    has(section(env.AzerothAquariumDB), "casts: none")
    cast(ctl)
    has(section(env.AzerothAquariumDB), "conclusion: fishing was seen, but no fishing window")
    env, ctl = login({ rank = 1 })
    ctl.setRank(2)
    ctl.fire("SKILL_LINES_CHANGED")
    has(section(env.AzerothAquariumDB), "conclusion: fishing was seen, but no fishing window")
  end)

  T.it("says how many rows were dropped, and that its conclusion covers the rest", function()
    local env, ctl = login({ rank = 1 })
    fish(ctl, 1)
    for _ = 1, 300 do cast(ctl) end
    local text = section(env.AzerothAquariumDB)
    has(text, "fishing trace: 300 rows, 3 more dropped after the first 100")
    has(text, "conclusion: every fishing window after a cast was recorded as a catch (in the rows kept)")
  end)

  local function report(rows, state) return section({ capture = { meta = { fishingTrace = rows, fishingTraceState = state } } }) end
  local CAST = { e = "cast", session = 1, spell = FISHING, known = "yes" }
  -- A window row after a Fishing cast that nothing recorded a catch from; `extra` changes its fields ("none" removes one).
  local function after(id, extra)
    local row = { e = "window", session = 1, window = id, spell = FISHING, castAge = 8, ready = "no", slots = 1, item = FISH,
      src = "GameObject", own = "yes", catch = "no" }
    for k, v in pairs(extra or {}) do if v == "none" then row[k] = nil else row[k] = v end end
    return row
  end

  T.it("loot that is the cast's own, a catch or a verdict makes a window fishing, whatever its first source was", function()
    has(report({ CAST, after("1.1") }), "conclusion: 1 fishing windows were NOT recorded as catches: 1.1")
    has(report({ CAST, after("1.1", { own = "no", src = "Creature", catch = "yes" }) }), "conclusion: every fishing window")
    has(report({ CAST, after("1.1", { own = "no", src = "Creature", confirmed = "no" }) }), "NOT recorded as catches: 1.1")
    has(report({ after("1.1", { own = "no", castAge = "none", spell = "none", closed = "yes" }) }), "NOT recorded as catches: 1.1")
    local text = report({ CAST, after("1.1", { own = "no" }) }) -- a chest, say
    has(text, "or empty): 1.1")
    has(text, "conclusion: fishing was seen, but no fishing window")
  end)

  T.it("a window the client hid is unclear, not a miss, and the conclusion says so", function()
    has(report({ CAST, after("1.1", { ready = "yes", catch = "yes" }), CAST, after("1.2", { own = "unclear" }) }),
      "conclusion: every fishing window after a cast was recorded as a catch (unclear: 1.2)")
  end)

  T.it("a damaged window row is no miss, and leaves the trace without a conclusion", function()
    local NONE = "conclusion: none, the trace is damaged"
    local text = report({ CAST, { e = "window", ready = "yes", catch = "no" } })
    has(text, "fishing trace: 2 rows (damaged)")
    has(text, "0 not; Catch confirmed 0, left 0 unconfirmed, gave no verdict on 0")
    has(text, NONE)
    for _, catch in ipairs({ "none", "maybe" }) do
      text = report({ CAST, after("1.1", { ready = "yes", catch = catch, confirmed = "yes" }) })
      has(text, "fishing trace: 2 rows (damaged)")
      has(text, "0 recorded as a catch, 0 not")
      has(text, NONE)
    end
  end)

  T.it("a verdict that is neither yes nor no is damage and says nothing", function()
    local text = report({ CAST, after("1.1", { own = "no", src = "Creature", confirmed = "broken" }) })
    has(text, "fishing trace: 2 rows (damaged)")
    has(text, "or empty): 1.1")
  end)

  T.it("a window row that names a cast shows fishing though the cast's own row was dropped", function()
    has(report({ after("1.1", { own = "no", src = "Creature", castAge = 0 }) }, { dropped = 9 }),
      "conclusion: fishing was seen, but no fishing window (in the rows kept)")
  end)

  T.it("fishing windows no cast was seen before are named: \"after a cast\" would not cover them", function()
    local env, ctl = login({ rank = 1 })
    fish(ctl, 1)
    ctl.advance(60)
    loot(ctl)
    has(section(env.AzerothAquariumDB), "conclusion: every fishing window was recorded as a catch (no cast seen before: 1.2)")
  end)

  T.it("a first readable rank is no fishing", function()
    local env, ctl = login()
    ctl.setRank(57)
    ctl.fire("SKILL_LINES_CHANGED")
    T.eq(#rowsOf(env, "rank"), 1)
    has(section(env.AzerothAquariumDB), "conclusion: no fishing seen")
  end)

  T.it("a rise the login could not read is not blamed on a time nothing recorded", function()
    local ctl
    local env, _, ns = login({ rank = 1 })
    env, ctl = login({ saved = saved(env, ns) })
    fish(ctl, 1)
    ctl.setRank(2)
    ctl.fire("SKILL_LINES_CHANGED")
    has(section(env.AzerothAquariumDB), "conclusion: rank rose by 1 at times the addon could not read it")
    has(section(env.AzerothAquariumDB), "gap +1, not readable")
  end)

  T.it("a rank that falls means two characters share a class and race, so its gaps may not be gaps", function()
    local env, _, ns = login({ rank = 1 })
    env, _, ns = login({ rank = 60, saved = saved(env, ns) })
    has(section(env.AzerothAquariumDB), "conclusion: rank rose by 59 while the addon was not recording")
    env, _, ns = login({ rank = 1, saved = saved(env, ns) })
    local text = section(env.AzerothAquariumDB)
    has(text, "1/75 (session 3, fell: another character of this class and race?)")
    has(text, "conclusion: rank rose by 59 while the addon was not recording (or two characters share class.race 8.1)")
    env, _, ns = login({ rank = 60, saved = saved(env, ns) })
    env = login({ rank = 1, saved = saved(env, ns) })
    has(section(env.AzerothAquariumDB), "conclusion: rank rose by 118 while the addon was not recording (or two characters share class.race 8.1)")
    -- A key whose rank fell explains only its own gaps.
    text = report({ { e = "login", session = 1, who = "1.1", rank = 9 }, { e = "login", session = 2, who = "1.1", rank = 5 },
      { e = "login", session = 3, who = "8.1", rank = 3, prev = 1, gap = 2 } })
    has(text, "conclusion: rank rose by 2 while the addon was not recording")
    T.falsy(text:find("two characters", 1, true), text)
  end)

  T.it("reads a damaged trace, and one repaired at login, and says so", function()
    local row = { e = "cast", spell = FISHING, known = "yes" }
    local text = section({ capture = { meta = { fishingTrace = { [3] = row, [5] = "broken" }, fishingTraceState = 7 } } })
    has(text, "fishing trace: 1 rows (damaged)")
    has(report({ { e = "oops" } }), "fishing trace: 1 rows (damaged)")
    has(text, "casts: 7620 x1")
    has(section({ capture = { meta = { fishingTrace = "broken" } } }), "fishing trace: none recorded (damaged)")
    local env = login({ rank = 1, saved = { schema = 4, capture = { enabled = true, meta = { fishingTrace = { [3] = row } } } } })
    has(section(env.AzerothAquariumDB), "fishing trace: 2 rows (damaged)")
    fish(select(2, login({ rank = 1, saved = env.AzerothAquariumDB })), 1)
    has(section(env.AzerothAquariumDB), "conclusion: none, the trace is damaged") -- a sound catch after it proves nothing
    T.eq(section({ capture = { meta = {} } }), "fishing trace: none recorded")
  end)
end)

T.describe("Fishing trace: the client captures (client-verified inputs)", function()
  for _, c in ipairs({ { "capture-20261207-161832-1.lua", 343, 16 }, { "capture-20261210-190730-1.lua", 400, 40 } }) do
    T.it(c[1] .. ": this build's login adds one row, claims no gap or fishing, and leaves its windows alone", function()
      local path = "fixtures/captures/" .. c[1]
      T.eq(section(Report.load(path)), "fishing trace: none recorded")
      local env, ctl = login({ rank = 1, saved = Report.load(path) })
      T.eq(#trace(env), 1)
      T.eq(trace(env)[1].session, c[3])
      T.eq(trace(env)[1].gap, nil)
      T.eq(#cap(env).windows, c[2])
      T.deepEq(cap(env).windows, Report.load(path).capture.windows)
      has(section(env.AzerothAquariumDB), "conclusion: no fishing seen")
      noErrors(env, ctl)
    end)
  end
end)

T.describe("Fishing trace: the checklist", function()
  T.it("the fishing step says the trace keeps the evidence, and to note fishing the addon could not see", function()
    local f = assert(io.open("docs/client-checklist.md", "r"))
    local doc = f:read("*a")
    f:close()
    local step = doc:match("\n| 2 | ([^\n]+)")
    for _, part in ipairs({ "`capture.meta.fishingTrace`", "its first 100 and last 200 rows", "another PC", "addons off",
      "two characters of the same class and race share one history" }) do has(step, part) end
    has(doc:match("Do not run `/aquarium capture clear`[^\n]*\n[^\n]*"), "fishing trace")
  end)
end)
