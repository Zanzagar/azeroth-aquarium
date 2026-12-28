-- The fishing row's ears, Adapters/Line (ns.LineEars): what the client says becomes facts for Sim/Line, and what the row then says goes
-- out on the bus as LINE_ROW. Implements docs/design/owner-forks.md#decided-line-home-2026-12-25, step 1 ("the words"), by
-- docs/design/fishing-moment.md section 4 and the contract at the head of Sim/Line.lua.
-- Evidence tier: stub-verified. No fishing has been recorded yet: the order of the events is what documents and synthetic fixtures say
-- (P1, P14, P52).
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

-- The addon as the client loads it, read once: each test wants a client of its own. The self-test takes half of a login, so it is left out.
-- What the row has nothing to do with is there only for a test that wants the whole: the windows, and the tank's seconds, which take
-- most of an hour at the water. Adapters/LineKeys.lua has its own tests, so here nobody knows a key.
local ASIDE = {}
for path in ([[Adapters/Export Adapters/LineKeys Adapters/Ticker Capture/Bench Capture/CommTest UI/Renderer3D UI/TankBar UI/MoteView UI/CatchToast UI/LevelBanner
  UI/TripSummary UI/ResidentCard UI/Roster UI/CodexWindow UI/Compartment UI/Options]]):gmatch("%S+") do ASIDE[path .. ".lua"] = true end
local FILES = {}
for path in io.lines("AzerothAquarium/AzerothAquarium.toc") do
  path = path:gsub("\\", "/")
  if path:match("%.lua$") and path ~= "Capture/SelfTest.lua" then
    FILES[#FILES + 1] = { path = path, aside = ASIDE[path], chunk = assert(loadfile("AzerothAquarium/" .. path)) }
  end
end
-- The globals that Adapters/Line.lua reads in any of these tests, for the last one of them. It may write none.
local ASKED = {}
local function watched(env)
  return setmetatable({}, { __index = function(_, name)
    ASKED[name] = true
    return env[name]
  end, __newindex = function(_, name) error("Adapters/Line.lua writes the global " .. name, 2) end })
end
local function load(env, isWhole)
  local ns = {}
  for _, file in ipairs(FILES) do
    if isWhole or not file.aside then
      setfenv(file.chunk, file.path == "Adapters/Line.lua" and watched(env) or env)("AzerothAquarium", ns)
    end
  end
  return ns
end

-- Which line an event belongs to ---------------------------------------------------------------------------------------

T.describe("Which line an event belongs to", function()
  local Lines = load((W.new())).LineEars.Lines

  -- Plays events, each { its name, its time, its values }, and returns the facts that were told, as one text.
  local function told(...)
    local facts = {}
    local lines = Lines.new(function(fact, ...)
      local words = { fact }
      for i = 1, select("#", ...) do words[#words + 1] = tostring((select(i, ...))) end
      facts[#facts + 1] = table.concat(words, " ")
    end)
    for _, event in ipairs({ ... }) do lines[event[1]](lines, unpack(event, 2, 6)) end
    return table.concat(facts, ", ")
  end
  local function sent(at, guid) return { "Sent", at, guid } end
  -- What UnitChannelInfo says at a START: whether it names a channel, since when, until when. spell: it is plainly Fishing.
  local function started(at, named, from, ends, spell) return { "Started", at, named, from, ends, spell } end
  local function stopped(at, named) return { "Stopped", at, named } end
  local function loot(at, isFishing) return { "Loot", at, isFishing } end
  local function look(at, ...) return { "Look", at, ... } end -- what UnitChannelInfo says, as at a START

  T.it("numbers the casts, and the line of a cast by the START that follows it", function()
    T.eq(told(sent(100), started(100, true, 100, 130), stopped(110), sent(112), started(113.5, true, 113.5, 143.5), stopped(120)),
      "cast 1, out 1 130, gone 1, cast 2, out 2 143.5, gone 2")
    T.eq(told(sent(100), started(101.6, true, 101.6, 131.6)), "cast 1", "too late: some other channel")
    T.eq(told(sent(100), started(100)), "cast 1, out 1 nil", "whatever the client tells of it")
  end)

  T.it("hears an event told twice once", function()
    T.eq(told(sent(100, "a"), sent(100, "a"), started(100, true, 100, 130), started(100, true, 100, 130), started(105, true, 100, 130), stopped(110),
      stopped(110)), "cast 1, out 1 130, gone 1")
    T.eq(told(sent(100), started(100.2), started(101.5)), "cast 1, out 1 nil", "whose channel nobody knows")
    -- Another cast has a name of its own, or comes later.
    T.eq(told(sent(100, "a"), sent(100.5, "b"), sent(101)), "cast 1, cast 2, cast 3")
    T.eq(told(sent(100, "a"), sent(101.5, "a")), "cast 1, cast 2")
  end)

  T.it("forgets a cast that failed, and no other", function()
    local function failed(guid) return { "Failed", guid } end
    T.eq(told(sent(100, "a"), failed("a"), failed("a"), started(101.4, true, 101.4, 111.4)), "cast 1, gone 1", "some other channel, whose cast nobody told")
    T.eq(told(sent(100, "a"), failed("b"), failed(nil), started(100, true, 100, 130)), "cast 1, out 1 130", "a second press, or nobody can read whose")
    T.eq(told(sent(100), failed(nil), started(100, true, 100, 130)), "cast 1, out 1 130")
    T.eq(told(sent(100, "a"), started(100, true, 100, 130), failed("a"), stopped(110)), "cast 1, out 1 130, gone 1", "it brought its line")
    T.eq(told(sent(100, "a"), failed("a"), started(100.1, true, 100.1, 130.1, true)), "cast 1, gone 1, out 2 130.1", "and what is plainly a line is one")
  end)

  T.it("ends the old line before a new one goes out", function()
    local cast = { sent(100), started(100, true, 100, 130), sent(110) }
    T.eq(told(cast[1], cast[2], cast[3], started(110.1, true, 110.1, 140.1), stopped(110.2, true)),
      "cast 1, out 1 130, cast 2, gone 1, out 2 140.1", "its end is told late, while the client names the new channel")
    T.eq(told(cast[1], cast[2], cast[3], stopped(110), started(110.1, true, 110.1, 140.1), stopped(120)),
      "cast 1, out 1 130, cast 2, gone 1, out 2 140.1, gone 2")
    T.eq(told(cast[1], cast[2], cast[3], started(110.1, true, 100, 130)), "cast 1, out 1 130, cast 2, gone 1, out 2 nil",
      "though the client still tells of the old one, whose times say nothing then")
    -- Any other channel ends it too: a player has one at a time.
    T.eq(told(cast[1], cast[2], started(115, true, 115, 118)), "cast 1, out 1 130, gone 1, broke 1")
    T.eq(told(cast[1], cast[2], { "Other", 100.5 }, started(100.5, true, 100.5, 104)), "cast 1, out 1 130, gone 1, broke 1")
    T.eq(told(cast[1], { "Other" }, started(100.5, true, 100.5, 104)), "cast 1")
  end)

  T.it("gives a number to a line whose cast nobody told, when it is plainly Fishing", function()
    T.eq(told(started(100, true, 100, 130, true), started(100, true, 100, 130, true), started(101, true, nil, nil, true), stopped(110)),
      "out 1 130, gone 1")
    T.eq(told(sent(100), started(100, true, 100, 130), started(115, true, 115, 145, true), sent(120), started(120, true, 120, 150)),
      "cast 1, out 1 130, gone 1, out 2 145, cast 3, gone 2, out 3 150")
    T.eq(told(started(100, true, 100, 130)), "", "of any other channel it says nothing")
    T.eq(told(sent(100), started(100, true, 100, 130), stopped(101.15), started(101.25, true, 101.25, 131.25, true)),
      "cast 1, out 1 130, gone 1, out 2 131.25", "however soon it follows")
    T.eq(told(sent(100), started(100, true, 100, 130), started(101.25, true, 101.25, 131.25, true)), "cast 1, out 1 130, gone 1, out 2 131.25")
    T.eq(told(sent(100), started(100, true, 100, 130), stopped(110), started(111, true, 100, 130, true)), "cast 1, out 1 130, gone 1, out 2 130",
      "the client names it still, so it was not gone")
  end)

  T.it("takes no START for a line when the client, which names our channels, names none", function()
    local first = { sent(100), started(100, true, 100, 130), stopped(110) }
    T.eq(told(first[1], first[2], first[3], sent(120), stopped(120.3), started(120.4)), "cast 1, out 1 130, gone 1, cast 2", "he broke it off before the START came")
    T.eq(told(first[1], first[2], started(105)), "cast 1, out 1 130, gone 1")
    T.eq(told(sent(100), stopped(100.3), started(100.4)), "cast 1", "nor when it never named one before")
    T.eq(told(sent(100), stopped(100.1), started(100.2, true, 100.2, 130.2)), "cast 1, out 1 130.2", "but that was an older one's end")
    T.eq(told(sent(100), started(100), sent(110), stopped(110), started(110.1)), "cast 1, out 1 nil, cast 2, gone 1, out 2 nil", "and so was that")
    T.eq(told(first[1], first[2], first[3], sent(120), started(120.4), loot(130, true)), "cast 1, out 1 130, gone 1, cast 2, loot 2", "its loot proves it")
    T.eq(told(started(90, true, 90, 93), sent(100), started(100)), "cast 1, out 1 nil", "of others it may tell and not of ours")
  end)

  T.it("looks whether the line is still there, for an end that nobody told", function()
    local out = { sent(100), started(100, true, 100, 130) }
    T.eq(told(out[1], out[2], { "Look", 110, true }, { "Look", 111, false }, { "Look", 112, false }), "cast 1, out 1 130, gone 1")
    T.eq(told(out[1], out[2], { "Look", 130.9, true }), "cast 1, out 1 130")
    T.eq(told(out[1], out[2], { "Look", 131, true }), "cast 1, out 1 130, gone 1", "it cannot last longer")
    local unnamed = { sent(100), started(100) } -- the client did not name the channel then, so its silence says nothing
    T.eq(told(unnamed[1], unnamed[2], { "Look", 130.9 }), "cast 1, out 1 nil")
    T.eq(told(unnamed[1], unnamed[2], { "Look", 131 }), "cast 1, out 1 nil, gone 1")
    T.eq(told(unnamed[1], unnamed[2], look(102, true, 100.1, 130.1, true), look(110)), "cast 1, out 1 nil, gone 1", "unless it named it later")
  end)

  T.it("finds a line by looking that nobody told", function()
    T.eq(told(look(100, true, 99.5, 129.5, true), look(101, true, 99.5, 129.5, true)), "out 1 129.5")
    T.eq(told(look(100, true, nil, 129.5, true), look(103, true, nil, 129.5, true)), "out 1 129.5", "whose beginning is secret")
    T.eq(told(sent(100), started(100, true, 100, 130), look(103, true, nil, 130, true)), "cast 1, out 1 130", "the same one, now secret")
    T.eq(told(look(100, true, nil, nil, true)), "", "nobody could tell when it is over")
    T.eq(told(look(100, true, 99.5, 129.5)), "", "some other channel")
    T.eq(told(sent(100), started(100, true, 100, 130), sent(110), stopped(110.1, true), look(111, true, 110, 140, true)),
      "cast 1, out 1 130, cast 2, gone 1, out 2 140", "though the last one was never told gone")
    T.eq(told(sent(100), started(100), sent(110), look(112, true, 110, 140, true)), "cast 1, out 1 nil, cast 2, gone 1, out 3 140")
  end)

  T.it("finds a line that goes on though it seemed to be over", function()
    -- A miss of the last line that is told late, or a mob's loot of which nobody could read whose it was.
    for _, end_ in ipairs({ { { "Miss", 104, "escaped" }, "miss 1 escaped" }, { loot(104), "loot 1" } }) do
      T.eq(told(sent(100), started(100, true, 100, 130), end_[1], look(104.9, true, 100, 130, true)), "cast 1, out 1 130, " .. end_[2], "its end may be on its way")
      T.eq(told(sent(100), started(100, true, 100, 130), end_[1], look(105, true, 100, 130, true), look(106, true, 100, 130, true)),
        "cast 1, out 1 130, " .. end_[2] .. (end_[2] == "loot 1" and ", closed 1" or "") .. ", gone 1, out 2 130")
    end
    T.eq(told(sent(100), started(100, true, 100, 130), loot(104.8), look(106, true, 100, 130, true), loot(106.2)),
      "cast 1, out 1 130, loot 1, closed 1, gone 1, out 2 130, loot 2", "that loot was none of the water's")
  end)

  local out, gone = { sent(100), started(100, true, 100, 130) }, { sent(100), started(100, true, 100, 130), stopped(110) }
  local function outThen(...) return (told(out[1], out[2], ...):gsub("^cast 1, out 1 130,? ?", "")) end
  local function goneThen(...) return (told(gone[1], gone[2], gone[3], ...):gsub("^cast 1, out 1 130, gone 1,? ?", "")) end

  T.it("gives the loot to the line that is out, or went in the last 2 s", function()
    T.eq(outThen(loot(110), loot(110.2), { "LootOver", 0 }, { "LootOver", 0 }, stopped(110.3)), "loot 1, closed 1, gone 1")
    T.eq(goneThen(loot(112), loot(120), { "LootOver", 0 }), "loot 1, closed 1", "it keeps its number until it closes")
    T.eq(goneThen(loot(112.1)), "")
    T.eq(goneThen(loot(110.2), { "LootOver", 0 }, loot(110.4), { "LootOver", 0 }), "loot 1, closed 1, loot 1, closed 1", "LOOT_READY can come behind LOOT_CLOSED")
    T.eq(told(loot(110), { "LootOver", 0 }), "")
  end)

  T.it("gives it to the newest cast when nobody told that its line was out", function()
    T.eq(told(sent(100), loot(101.4)), "cast 1", "too soon")
    T.eq(told(sent(100), loot(101.5)), "cast 1, loot 1")
    T.eq(told(sent(100), loot(131)), "cast 1, loot 1")
    T.eq(told(sent(100), loot(131.1)), "cast 1", "no line lasts so long")
    T.eq(goneThen(sent(110.1), loot(111.8)), "cast 2, loot 1", "but first to the line that went just now")
    T.eq(goneThen(loot(125)), "", "and to no cast whose line was out and is gone")
  end)

  T.it("opens the loot of a new line though the last one never closed", function()
    T.eq(goneThen(loot(110.2), sent(111), started(111, true, 111, 141), loot(120)), "loot 1, cast 2, out 2 141, closed 1, loot 2")
  end)

  T.it("takes a loot that is told again for the same one, though the next line is out already", function()
    -- LOOT_READY can come twice about 0.25 s apart (docs/research/forever-api.md), and a quick player casts in between.
    T.eq(goneThen(loot(110.2), { "LootOver", 0 }, sent(110.25), started(110.3, true, 110.3, 140.3), loot(110.45), { "LootOver", 0 }, loot(120)),
      "loot 1, closed 1, cast 2, out 2 140.3, loot 1, closed 1, loot 2")
    T.eq(goneThen(loot(110.2), sent(110.25), started(110.3, true, 110.3, 140.3), loot(110.45), { "LootOver", 0 }, loot(112.3)),
      "loot 1, cast 2, out 2 140.3, closed 1, loot 2", "no fish bites within 2 s of the last one")
  end)

  T.it("gives what comes in the first second of a line to the one before it", function()
    local recast = { sent(110.1), started(110.1, true, 110.1, 140.1) }
    T.eq(goneThen(recast[1], recast[2], { "Miss", 111, "escaped" }), "cast 2, out 2 140.1, miss 1 escaped")
    T.eq(goneThen(recast[1], recast[2], loot(111)), "cast 2, out 2 140.1, loot 1")
    T.eq(goneThen(recast[1], recast[2], loot(111.1)), "cast 2, out 2 140.1, loot 2")
    T.eq(goneThen(sent(112.1), started(112.1, true, 112.1, 142.1), loot(112.5)), "cast 2, out 2 142.1, loot 2", "that one went too long ago")
    T.eq(outThen(loot(105), { "LootOver", 105 }, sent(107.5), started(107.5, true, 107.5, 137.5), loot(108)),
      "loot 1, closed 1, cast 2, gone 1, out 2 137.5, loot 2", "or had its loot")
  end)

  T.it("gives a line one loot", function()
    T.eq(outThen(loot(110), { "LootOver", 0 }, loot(113)), "loot 1, closed 1", "nobody told that it went")
    T.eq(outThen(loot(110), { "LootOver", 0 }, stopped(113), loot(114)), "loot 1, closed 1, gone 1", "or told it late")
    T.eq(told(sent(100), loot(110), { "LootOver", 0 }, loot(113)), "cast 1, loot 1, closed 1", "nor that it was out")
    T.eq(outThen({ "Miss", 110, "early" }, loot(110.5)), "miss 1 early, loot 1", "a miss is none")
    T.eq(goneThen({ "Miss", 110, "early" }, loot(110.5)), "miss 1 early, loot 1")
    T.eq(goneThen(loot(110.1), { "Miss", 110.2, "early" }), "loot 1", "and none comes behind the loot")
  end)

  T.it("takes no loot that plainly is not out of the water", function()
    T.eq(outThen(loot(105, false), { "LootOver", 0 }, loot(110)), "loot 1", "a mob's, and the line was still out")
    T.eq(goneThen(loot(110.1), loot(111, false)), "loot 1, closed 1", "one loot is open at a time")
    T.eq(goneThen({ "Other" }, loot(111)), "", "a chest, opened by a spell")
    T.eq(goneThen({ "Other" }, loot(111, true)), "loot 1", "unless the client says so")
    T.eq(goneThen({ "Other" }, sent(115), started(115, true, 115, 145), loot(120)), "cast 2, out 2 145, loot 2")
    T.eq(told(sent(100), { "Other" }, loot(110, true)), "cast 1", "that cast came to nothing")
  end)

  T.it("gives a miss to its line, and full bags to the open loot", function()
    T.eq(outThen({ "Miss", 110, "early" }, stopped(110)), "miss 1 early, gone 1")
    T.eq(goneThen({ "Miss", 112, "escaped" }), "miss 1 escaped")
    T.eq(goneThen({ "Miss", 112.1, "escaped" }), "")
    -- One click ends a line, so the next miss is the next line's.
    local again = { sent(110.5), started(110.5, true, 110.5, 140.5), { "Miss", 111.25, "early" } }
    T.eq(goneThen({ "Miss", 110, "escaped" }, unpack(again)), "miss 1 escaped, cast 2, out 2 140.5, miss 2 early")
    T.eq(outThen({ "Miss", 110, "escaped" }, stopped(110), unpack(again)), "miss 1 escaped, gone 1, cast 2, out 2 140.5, miss 2 early")
    -- A line that ran out has none to come, when the next one is out already.
    local next_ = { sent(130.3), started(130.4, true, 130.4, 160.4), { "Miss", 131.2, "early" } }
    for end_, n in pairs({ [130] = 2, [129.6] = 2, [129.4] = 1 }) do
      T.eq(outThen(stopped(end_), unpack(next_)), "gone 1, cast 2, out 2 160.4, miss " .. n .. " early", end_)
    end
    T.eq(outThen({ "Break", 125 }, sent(125.5), started(125.5, true, 125.5, 155.5), { "Miss", 126.2, "early" }), "gone 1, broke 1, cast 2, out 2 155.5, miss 2 early",
      "nor has one that broke")
    T.eq(outThen(stopped(125), loot(125.1, false), sent(125.5), started(125.5, true, 125.5, 155.5), { "Miss", 126.2, "early" }),
      "gone 1, broke 1, cast 2, out 2 155.5, miss 2 early", "by a mob's loot that is told behind its end")
    T.eq(outThen(stopped(129.6), { "Miss", 129.7, "early" }), "gone 1, miss 1 early", "but he may have clicked at its very end")
    T.eq(outThen(stopped(129.6), next_[1], next_[2], { "Miss", 131.2, "escaped" }), "gone 1, cast 2, out 2 160.4, miss 1 escaped", "nothing bites so soon")
    T.eq(told(sent(100), { "Miss", 110, "early" }), "cast 1, miss 1 early")
    T.eq(goneThen({ "Full", "No room." }, loot(110.1), { "Full", "No room." }, { "LootOver", 0 }, { "Full", "No room." }), "loot 1, full 1 No room., closed 1")
  end)

  T.it("says of a line that it broke when he did what ends one just before, or as it ended", function()
    local spell, broke = { "Other", 110 }, "gone 1, broke 1"
    T.eq(outThen(spell, stopped(110.1)), broke)
    T.eq(outThen(spell, stopped(112)), broke)
    T.eq(outThen(spell, stopped(112.1)), "gone 1", "that spell did not end it")
    T.eq(outThen(spell, look(111, true), look(111.9, false)), broke, "nobody told of its end")
    T.eq(outThen(spell, sent(110.1), stopped(110.2, true), started(110.2, true, 110.2, 140.2), stopped(111.9)), "cast 2, gone 1, broke 1, out 2 140.2, gone 2",
      "and nothing of the next one")
    T.eq(outThen(spell, sent(110.1, "b"), stopped(110.2), { "Failed", "b" }), "cast 2, gone 1, broke 1, gone 2", "though he pressed his key again behind it")
    T.eq(outThen(started(115, true, 115, 118)), broke, "another channel, whose cast nobody told")
    T.eq(outThen(loot(110, false), stopped(110.1)), broke, "a mob's loot")
    T.eq(goneThen(loot(112, false)), "broke 1", "or told behind the end")
    T.eq(goneThen(loot(112.1, false)), "")
    -- A lure, pressed on the way between a cast and its line.
    T.eq(told(sent(100), { "Other", 100.05 }, started(100.1, true, 100.1, 130.1, true), stopped(100.2)), "cast 1, out 2 130.1, gone 2, broke 2")
  end)

  T.it("forgets the line and its cast when they are broken", function()
    T.eq(outThen({ "Break", 110 }, stopped(110.1), loot(115)), "gone 1, broke 1")
    T.eq(told(sent(100), { "Break", 101 }, loot(110)), "cast 1")
  end)

  T.it("knows of which loot a catch is, by the time at which that loot was heard", function()
    local lines = Lines.new(function() end)
    local function at(n, time)
      lines:Sent(time - 10)
      lines:Started(time - 10, true, time - 10, time + 20)
      lines:Loot(time)
      lines:LootOver(time)
      T.eq(lines.count, n)
    end
    at(1, 110)
    at(2, 125)
    T.eq(lines:Of(110), 1)
    T.eq(lines:Of(125), 2)
    T.eq(lines:Of(123), 2, "Adapters/Catch.lua's window can begin with a mob's loot up to 2 s before")
    T.eq(lines:Of(122.9), nil)
    T.eq(lines:Of(127.1), nil)
    T.eq(lines:Of(nil), nil)
    at(3, 128.5)
    T.eq(lines:Of(126.8), 3, "the nearer one")
    T.eq(lines:Of(126.7), 2)
    lines:Sent(134) -- and nobody told that its line was out, nor that the last one went
    lines:Loot(140) -- open until 150
    T.eq(lines:Of(149), 4)
    lines:LootOver(150)
    T.eq(lines:Of(150), 4)
    T.eq(lines:Of(150.1), nil)
    lines:Loot(140.5) -- read again, and open again
    T.eq(lines:Of(170), 4)
    lines:Sent(150.2) -- a line whose miss came, and which goes on: that says nothing of the last loot
    lines:Started(150.2, true, 150.2, 180.2)
    lines:Miss(152.3, "escaped")
    T.eq(lines:Look(154, true, 150.2, 180.2, true), true)
    T.eq(lines:Of(145), 4)
    for n = 7, 14 do at(n, 100 + n * 20) end
    T.eq(lines:Of(380), 14)
    T.eq(lines:Of(240), 7)
    T.eq(lines:Of(145), nil, "the last eight are enough")
  end)
end)

-- The client ----------------------------------------------------------------------------------------------------------

local ELWYNN = 1429 -- a map with a page (Data/Pages.lua)
local POLE, SWORD = 6256, 25 -- a Fishing Pole, class 2 and subclass 20 (docs/research/forever-fishing.md section 6), and no pole
local FISHING, OTHER = 7620, 20578 -- and a channel that is no Fishing, Cannibalize's (fixtures/captures/capture-20261207)
local SMALLFISH = 6291
local BOBBER, MOB = "GameObject-0-1-2-3-35591-00000B0B01", "Creature-0-1-2-3-990800-00000BEEF1"

-- A value that the client keeps secret. An addon may hand it on, and nothing else.
local function never() error("a secret value was used", 2) end
local SECRET = setmetatable({}, { __index = never, __newindex = never, __call = never, __concat = never, __eq = never, __lt = never,
  __le = never, __add = never, __sub = never, __mul = never, __div = never, __mod = never, __unm = never, __tostring = never })

-- Values that the client keeps secret while they say something: type() still calls them numbers, or a string.
local SECRETS = { [1010000.5] = true, [7620.5] = true }

-- A row as one text, as tests/test_line.lua has it: "[3] Cast", two lines with " / " between them, "-" for none.
local function textOf(row)
  if not row then return "-" end
  local before = row.cap and "[" .. row.cap .. "] " or row.mouse and "(" .. row.mouse .. ") " or ""
  return before .. table.concat(row.lines, " / ")
end

-- The rows of all tests that went out though they said nothing new. The last test wants none.
local REPEATED = {}

-- A login at 1000, with the pole in the hand unless opts.pole is false. opts:
--   before(c)   what the client says otherwise from the start
--   settings    the saved settings
--   map         where he stands. Without it the client does not know, and there is no wish
--   whole       true: the whole addon, and the tank's seconds pass too
--   last        true: Adapters/Line.lua's frame hears each event after all others, and not before them. The client promises no order
-- c.rows lists every row that went out, as { time, text, row }. c.st is what the client answers: fighting, inside (an instance),
-- restricted (a type of addon restriction).
local function login(opts)
  opts = opts or {}
  local env, ctl = W.new()
  local c = { env = env, ctl = ctl, st = {}, rows = {}, frames = {} }
  ctl.clock, ctl.zone.map = 1000, opts.map
  ctl.items[POLE] = { instant = { POLE, "", "", "", 0, 2, 20 } }
  ctl.items[SWORD] = { instant = { SWORD, "", "", "", 0, 2, 7 } }
  if opts.pole ~= false then ctl.equip[16] = POLE end
  ctl.api("InCombatLockdown", function() return c.st.fighting == true end)
  ctl.api("IsInInstance", function() return c.st.inside == true, c.st.inside and "party" or "none" end)
  ctl.api("C_RestrictedActions.GetAddOnRestrictionState", function(kind) return kind == c.st.restricted and 2 or 0 end)
  env.issecretvalue = function(value) return rawequal(value, SECRET) or SECRETS[value] == true end
  local create = env.CreateFrame
  env.CreateFrame = function(...)
    c.frames[#c.frames + 1] = create(...)
    return c.frames[#c.frames]
  end
  if opts.before then opts.before(c) end
  local ns = load(env, opts.whole)
  c.ns, c.ears = ns, ns.LineEars
  if opts.settings then env.AzerothAquariumDB = ns.SavedData.AccountDefaults() env.AzerothAquariumDB.settings = opts.settings end
  -- As the stub's own ctl.fire, in an order that a test knows: the frames as they were made, but the one it is about.
  function c.fire(event, ...)
    local frames = {}
    for _, frame in ipairs(c.frames) do if frame ~= c.ears.frame then frames[#frames + 1] = frame end end
    if c.ears.frame then table.insert(frames, opts.last and #frames + 1 or 1, c.ears.frame) end
    for _, frame in ipairs(frames) do
      local heard, run = frame.__events[event], frame:GetScript("OnEvent")
      if run and heard and (heard == true or heard[1] == (...)) then run(frame, event, ...) end
    end
  end
  c.fire("ADDON_LOADED", "AzerothAquarium")
  ns.bus:On("LINE_ROW", function(row)
    if ns.Line.Same(row, c.row) then REPEATED[#REPEATED + 1] = ctl.clock .. " " .. textOf(row) end
    c.row = row
    c.rows[#c.rows + 1] = { ctl.clock, textOf(row), row }
  end)
  c.fire("PLAYER_LOGIN")
  return c
end

local function says(c) return textOf(c.row) end

-- Lets the time go on to `at`.
local function to(c, at) c.ctl.advance(at - c.ctl.clock) end

-- What the row said from now until `at`: "1000 Cast, 1010 -".
local function until_(c, at)
  local first = #c.rows + 1
  to(c, at)
  local out = {}
  for i = first, #c.rows do out[#out + 1] = c.rows[i][1] .. " " .. c.rows[i][2] end
  return table.concat(out, ", ")
end

-- A Fishing cast now, and its line at once, as the one channel in our captures began (fixtures/captures/capture-20261207).
local casts = 0
local function cast(c, isUnnamed) -- isUnnamed: UnitChannelInfo says nothing of it
  casts = casts + 1
  local now, spell = c.ctl.clock, FISHING
  c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-" .. casts, spell)
  c.ctl.channel = not isUnnamed and { "Fishing", now * 1000, (now + 30) * 1000, spell } or nil
  c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, spell)
end
local function stop(c)
  c.ctl.channel = nil
  c.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, FISHING)
end

local WAIT = "Reel in at the splash" -- beside no key and no mouse: how this player reels is Adapters/LineKeys.lua's to tell

T.describe("The fishing row with a pole in the hand", function()
  T.it("says Cast for 10 s from the login on", function()
    local c = login()
    T.eq(says(c), "Cast")
    T.eq(until_(c, 1030), "1010 -")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("says nothing without one, and Cast when he takes it into the hand", function()
    for _, item in ipairs({ false, SWORD, 999, SECRET }) do -- 999: an item that the client says nothing of
      local c = login({ pole = false, before = function(c) c.ctl.equip[16] = item or nil end })
      T.deepEq(c.rows, {})
      c.ctl.equip[16] = POLE
      T.eq(until_(c, 1002), "", "the client has not told of it yet")
      c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
      T.eq(until_(c, 1020), "1012 -")
      T.eq(c.rows[1][2], "Cast")
      T.deepEq(c.ctl.errors, {})
    end
  end)

  T.it("asks for the pole when the main hand changes, or nobody can tell what did", function()
    local c = login()
    c.ctl.equip[16] = nil
    c.fire("PLAYER_EQUIPMENT_CHANGED", 11) -- a ring
    T.eq(says(c), "Cast")
    c.fire("PLAYER_EQUIPMENT_CHANGED", SECRET)
    T.eq(says(c), "-")
  end)

  T.it("finds the pole by his first cast when nobody told that he took it", function()
    local c = login({ pole = false })
    c.ctl.equip[16] = POLE
    c.ctl.channel = { "Fishing", 1000000, 1030000, FISHING }
    to(c, 1001)
    c.ns.bus:Emit("LIVING_CHANGED") -- as after each cast that Adapters/Ticker.lua hears
    T.eq(says(c), WAIT)
    T.eq(#c.rows, 1)
    for _, pole in ipairs({ true, false }) do -- it comes often, so it costs next to nothing
      c = login({ pole = pole })
      local asked, rows = 0, #c.rows
      for _, name in ipairs({ "UnitChannelInfo", "InCombatLockdown", "C_Map.GetBestMapForUnit" }) do c.ctl.api(name, function() asked = asked + 1 end) end
      c.ns.bus:Emit("LIVING_CHANGED")
      T.eq(asked, 0)
      T.eq(#c.rows, rows)
    end
  end)

  T.it("follows a line from the cast to its end", function()
    local c = login()
    to(c, 1005)
    cast(c)
    T.eq(says(c), "Casting")
    T.eq(until_(c, 1034), "1006 " .. WAIT)
    to(c, 1035)
    stop(c)
    T.eq(says(c), "Cast", "it ran out")
    T.eq(until_(c, 1050), "1045 -")
    T.deepEq(c.ctl.errors, {})
  end)
end)

-- The loot --------------------------------------------------------------------------------------------------------------

-- The scenarios of fixtures/replay/*.lua, from the generator that wrote those files: the order and the gaps of the loot's events.
-- They hold no end of a line, so each is played with all that the client may do about it.
local REPLAY = (function()
  local chunk = assert(loadfile("fixtures/replay/generator/make-fixtures.lua"))
  return setfenv(chunk, setmetatable({ dofile = function() return W end }, { __index = _G }))()
end)()
local IDS = REPLAY.ids

-- Plays one scenario from now on. ends: "before" or "after" the first read of the loot, "silent" (no STOP, but the client names
-- no channel any more), "unknown" (nor did it ever name one).
local function play(c, scenario, ends)
  local base, isOut = c.ctl.clock - 1000, false
  local s = {}
  local function at(t) to(c, base + t) end
  function s.cast(t)
    at(t)
    cast(c, ends == "unknown")
    isOut = true
  end
  function s.read(t, event, autoLoot, isFishing, slots)
    at(t)
    local isMob = slots[1] and slots[1].sources[1]:find("^Creature")
    local goes = isOut and not isMob
    if goes then isOut = false end
    if goes and ends == "before" then stop(c) elseif goes then c.ctl.channel = nil end
    c.ctl.loot = { isFishing = isFishing, slots = slots }
    c.fire(event, autoLoot, false)
    if goes and ends == "after" then stop(c) end
  end
  function s.clear(t, index) at(t) c.fire("LOOT_SLOT_CLEARED", index) end
  function s.close(t, times, left)
    at(t)
    c.ctl.loot = left and { isFishing = false, slots = left } or nil
    for _ = 1, times do c.fire("LOOT_CLOSED") end
    if left then -- the client's last one comes with no slot left (fixtures/captures)
      c.ctl.loot = nil
      c.fire("LOOT_CLOSED")
    end
    c.ctl.loot = nil
  end
  function s.receipt(t, id, n)
    at(t)
    local link = REPLAY.slot(id).link
    c.fire("CHAT_MSG_LOOT", "You receive loot: " .. link .. (n and n > 1 and "x" .. n or "."), "", "", "", "", "", 0, 0, "", 0, 1, c.ctl.playerGUID)
  end
  function s.bagsFull(t) at(t) c.fire("UI_ERROR_MESSAGE", 3, c.env.ERR_INV_FULL) end
  s.finish = at
  scenario.play(s)
end

-- Every row of a catch from `first` on: "Test Smallfish", and with "+1" behind it when it says "and 1 more".
local function catches(c, first)
  local out = {}
  for i = first, #c.rows do
    local shown = c.rows[i][3]
    if shown and shown.state == "catch" then
      local more = (shown.lines[2] or ""):match("and (%d+) more")
      out[#out + 1] = shown.lines[1] .. (more and " +" .. more or "")
    end
  end
  return table.concat(out, ", ")
end

-- A catch through the addon's own bus, as Adapters/Catch.lua tells it, of the loot that was heard at this time.
local function confirm(c, windowAt, catch)
  local event = { itemID = SMALLFISH, qty = 1, mapID = ELWYNN, windowAt = windowAt, windowID = 1 }
  for k, v in pairs(catch or {}) do event[k] = v end
  c.ns.bus:Emit("CATCH_CONFIRMED", event)
end

-- A loot from `source` that opens now.
local function opens(c, source, isFishing, event)
  c.ctl.loot = { isFishing = isFishing == true, slots = { REPLAY.slot(IDS.FISH, 1, source) } }
  c.fire(event or "LOOT_READY", false)
end

T.describe("The fishing row over a loot", function()
  -- Each catch that reaches the bags before the next line is out has one true row. One that comes later, that stays in its window, that a
  -- mob dropped or that came out of a chest has none. The third of auto-loot-on is a stack of two, told one by one.
  local SHOWN = {
    ["auto-loot-on"] = "Test Smallfish, Test Wine Bottle, Test Smallfish, Test Smallfish +1", ["auto-loot-off"] = "Test Smallfish, Test Smallfish",
    ["double-ready"] = "Test Smallfish, Test Smallfish, Test Lakefish", ["late-receipt"] = "Test Wine Bottle",
    ["mob-after-cast"] = "Test Smallfish", pool = "Test Smallfish, Test Lakefish, Test Smallfish", ["full-bags"] = "Test Lakefish",
    ["mob-money-only"] = "Test Smallfish", ["mob-currency-only"] = "",
  }
  for i, ends in ipairs({ "before", "after", "silent", "unknown" }) do
    T.it("has one row for each catch in time, whatever the line's end (" .. ends .. ")", function()
      local c = login({ last = i % 2 == 0 })
      for id, class in pairs({ [IDS.FISH] = 7, [IDS.FISH2] = 7, [IDS.JUNK] = 15 }) do
        c.ctl.items[id] = { instant = { id, "", "", "", 0, class, class == 7 and 8 or 0 } }
      end
      local isSilent = ends == "silent" or ends == "unknown" -- then a few scenarios are enough
      for _, scenario in ipairs(isSilent and { REPLAY.scenarios[1], REPLAY.scenarios[4], REPLAY.scenarios[5] } or REPLAY.scenarios) do
        local first = #c.rows + 1
        play(c, scenario, ends)
        T.eq(catches(c, first), SHOWN[scenario.name], scenario.name)
        T.eq(c.ears.IsLineOut(), false, scenario.name)
        to(c, c.ctl.clock + 5)
        T.eq(says(c), "-", scenario.name)
      end
      T.deepEq(c.ctl.errors, {})
    end)
  end

  T.it("shows a fish that Adapters/Catch.lua confirms inside the event of its read, whoever hears that first", function()
    for _, last in ipairs({ false, true }) do
      local c = login({ last = last })
      c.ctl.items[IDS.FISH] = { instant = { IDS.FISH, "", "", "", 0, 7, 8 } }
      play(c, { play = function(s)
        s.cast(1000)
        s.read(1006, "LOOT_READY", true, false, {})
        s.receipt(1006.1, IDS.FISH)
        s.read(1006.2, "LOOT_READY", true, true, { REPLAY.slot(IDS.FISH, 1, BOBBER) })
      end }, "before")
      T.eq(c.row.lines[1], "Test Smallfish")
    end
  end)

  T.it("says that the bags are full while that loot is open", function()
    local c = login()
    local first = #c.rows + 1
    play(c, REPLAY.scenarios[7], "before")
    T.eq(REPLAY.scenarios[7].name, "full-bags")
    local said = {}
    for i = first, #c.rows do said[#said + 1] = c.rows[i][1] - 1000 .. " " .. c.rows[i][2] end
    T.eq(table.concat(said, ", ", 1, 7), "0 Casting, 1 " .. WAIT .. ", 6 " .. WAIT .. ", 6.02 Inventory is full. / Make room, then take the fish, 10 " .. WAIT
      .. ", 11 Cast, 20 Casting")
  end)

  T.it("tells of the full bags only while its loot is open", function()
    local c = login()
    cast(c)
    to(c, 1010)
    c.fire("UI_ERROR_MESSAGE", 3, c.env.ERR_INV_FULL) -- by anything else: a gift, a quest
    T.eq(says(c), WAIT)
  end)

  T.it("takes a loot for its line's when nobody can read what it holds", function()
    local c = login()
    cast(c)
    to(c, 1005)
    stop(c)
    c.ctl.api("GetNumLootItems", function() return SECRET end)
    opens(c, BOBBER)
    confirm(c, 1005)
    T.eq(c.row.lines[1], "Raw Brilliant Smallfish")
    c.fire("LOOT_CLOSED")
    T.eq(until_(c, 1010), "1008 Cast", "nor when it closes")
  end)

  -- In all 742 closed windows of two captures the last LOOT_CLOSED came with no slot left. In most a first one came at
  -- the same moment while the slots still stood (fixtures/captures).
  T.it("closes when the client shows no slot any more", function()
    local c = login()
    cast(c)
    to(c, 1005)
    stop(c)
    opens(c, BOBBER, true)
    c.fire("UI_ERROR_MESSAGE", 3, c.env.ERR_INV_FULL)
    c.ctl.loot.isFishing = false
    c.fire("LOOT_CLOSED")
    T.eq(until_(c, 1010), "")
    T.eq(says(c), "Inventory is full. / Make room, then take the fish")
    c.fire("LOOT_CLOSED") -- he closes the window, and leaves the fish
    c.ctl.loot = nil
    c.fire("LOOT_CLOSED")
    T.eq(until_(c, 1012), "1011 Cast")
    cast(c)
    to(c, 1015.5)
    stop(c)
    opens(c, BOBBER, true)
    c.ctl.loot.slots = {} -- he took it, whatever the client calls the window still
    c.fire("LOOT_CLOSED")
    T.eq(until_(c, 1017), "1016.5 Cast")
  end)

  T.it("waits a second for a first read that lists nothing", function()
    local c = login()
    cast(c)
    to(c, 1009.9)
    stop(c)
    c.ctl.loot = { isFishing = true, slots = {} }
    c.fire("LOOT_READY", true)
    to(c, 1010.8)
    c.ctl.loot.slots[1] = REPLAY.slot(IDS.FISH, 1, BOBBER)
    T.eq(until_(c, 1030), "", "the look at 1010 did not end it")
  end)

  T.it("knows of no loot that was closed while he had no pole", function()
    for _, next_ in ipairs({ false, MOB }) do -- and whether a mob's is open since
      local c = login()
      cast(c)
      to(c, 1010)
      stop(c)
      opens(c, BOBBER, true)
      c.fire("UI_ERROR_MESSAGE", 3, c.env.ERR_INV_FULL)
      local function takes(item)
        c.ctl.equip[16] = item
        c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
      end
      takes(SWORD)
      to(c, 1012)
      c.ctl.loot.isFishing = false -- the client's word, which says nothing; the source is still the bobber
      takes(POLE)
      T.eq(says(c), "Inventory is full. / Make room, then take the fish", "it is still open")
      takes(SWORD)
      to(c, 1014)
      c.ctl.loot = nil
      c.fire("LOOT_CLOSED")
      if next_ then opens(c, next_) end
      takes(POLE)
      T.eq(says(c), "Cast")
      to(c, 1014.5)
      confirm(c, 1014.5)
      T.eq(c.row.state, "closing", "nor is a later fish out of it: that one only counts")
    end
  end)

  T.it("waits for the read that lists the fish as long as Adapters/Catch.lua does", function()
    local c = login()
    cast(c)
    to(c, 1010)
    stop(c)
    c.ctl.loot = { isFishing = true, slots = {} }
    c.fire("LOOT_READY", true)
    to(c, 1012)
    opens(c, BOBBER, true, "LOOT_OPENED")
    c.fire("UI_ERROR_MESSAGE", 3, c.env.ERR_INV_FULL)
    T.eq(until_(c, 1030), "")
    T.eq(says(c), "Inventory is full. / Make room, then take the fish")
    c.ctl.loot = nil
    cast(c)
    to(c, 1035.5)
    c.ctl.loot = { isFishing = true, slots = {} }
    c.fire("LOOT_READY", true)
    stop(c)
    T.eq(until_(c, 1040), "1038.5 Cast", "and none came")
  end)

  T.it("ends when the client shows no loot any more, though it told of no closing", function()
    local c = login()
    cast(c)
    to(c, 1010.3)
    stop(c)
    c.ctl.loot = { isFishing = true, slots = {} } -- a first read can list nothing (fixtures/captures/README.md)
    c.fire("LOOT_READY", true)
    c.ctl.loot.slots[1] = REPLAY.slot(IDS.FISH, 1, BOBBER)
    T.eq(until_(c, 1040), "", "it is open")
    T.eq(c.row.state, "reeled")
    c.ctl.loot = nil
    T.eq(until_(c, 1060), "1041 Cast, 1051 -")
  end)
end)

T.describe("The fishing row and loot that is not out of the water", function()
  T.it("hears nothing of it", function()
    local c = login()
    cast(c)
    to(c, 1005)
    opens(c, MOB)
    c.fire("LOOT_CLOSED")
    c.ctl.loot = { isFishing = false, slots = {} } -- a first read can list nothing, as in 15 windows of mobs
    c.fire("LOOT_READY", false)
    opens(c, MOB)
    c.fire("LOOT_CLOSED")
    T.eq(until_(c, 1009), "", "a mob's, with the line still out")
    T.eq(c.ears.IsLineOut(), true)
    stop(c)
    T.eq(until_(c, 1010), "")
    opens(c, MOB)
    T.eq(says(c), "Cast", "or just after it went: so nobody reeled it in")
    T.eq(c.ears.IsLineOut(), false)
    T.eq(until_(c, 1030), "1020 -")
    c.ctl.loot = nil
    cast(c)
    to(c, 1035)
    c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-chest", OTHER)
    stop(c)
    T.eq(says(c), "Cast")
    opens(c, IDS.CHEST)
    T.eq(until_(c, 1050), "1045 -", "a chest's")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("trusts the client when it says that it is fishing loot", function()
    local c = login()
    cast(c)
    to(c, 1005)
    c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-x", OTHER)
    stop(c)
    opens(c, BOBBER, false)
    opens(c, BOBBER, true, "LOOT_OPENED")
    T.eq(until_(c, 1030), "")
    T.eq(says(c), WAIT)
  end)

  T.it("takes the recipe window for no cast", function()
    local c = login()
    cast(c)
    to(c, 1005)
    c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-y", 1240948)
    T.eq(says(c), WAIT)
    stop(c)
    opens(c, BOBBER, false)
    T.eq(until_(c, 1030), "")
  end)
end)

-- What ends a line beside a hand on the bobber: docs/research/fishing-ui-addons.md section 10. Its bobber is gone, so no word may ask for it.
T.describe("The fishing row when he breaks his line", function()
  local function spell(c) c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-other", OTHER) end

  T.it("says Cast at once when another spell did", function()
    for name, ends in pairs({ told = stop, silent = function(c) c.ctl.channel = nil end }) do
      local c = login()
      cast(c)
      to(c, 1005.5)
      spell(c)
      to(c, 1005.6)
      ends(c)
      T.eq(until_(c, 1010), name == "told" and "" or "1006 Cast", name)
      T.eq(says(c), "Cast")
      T.deepEq(c.ctl.errors, {})
    end
  end)

  -- "Out of range." and the like: 49 of 900 casts in our captures, each at the very moment of its SENT. The line stays out.
  T.it("keeps the words for a line that he reels in behind a spell that the client refused", function()
    local function refused(c, guid)
      c.fire("UNIT_SPELLCAST_SENT", "player", "", guid, OTHER)
      c.fire("UNIT_SPELLCAST_FAILED", "player", guid, OTHER)
    end
    for _, wait in ipairs({ 0.4, 1.5, 1.95 }) do
      local c = login()
      cast(c)
      to(c, 1005)
      refused(c, "Cast-3-refused")
      T.eq(says(c), WAIT)
      to(c, 1005 + wait)
      stop(c)
      T.eq(says(c), WAIT, "reeled in after " .. wait)
      to(c, c.ctl.clock + 0.2)
      opens(c, BOBBER, true)
      T.eq(says(c), WAIT)
      T.deepEq(c.ctl.errors, {})
    end
    local c = login()
    cast(c)
    to(c, 1005)
    spell(c) -- this one was cast
    refused(c, "Cast-3-refused")
    stop(c)
    T.eq(says(c), "Cast", "a spell before it still broke the line")
  end)

  T.it("takes the refusal of a spell for no word on the Fishing cast behind it", function()
    local c = login()
    to(c, 1001)
    c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-refused", OTHER)
    c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-ours", FISHING)
    c.fire("UNIT_SPELLCAST_FAILED", "player", "Cast-3-refused", OTHER)
    c.ctl.channel = { SECRET, 1001000, 1031000, SECRET } -- so only that cast says that the line is his
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, SECRET)
    to(c, 1005)
    T.eq(says(c), WAIT)
    stop(c)
    T.eq(says(c), WAIT)
    T.deepEq(c.ctl.errors, {})
  end)

  -- 26 of 743 windows in our captures never listed a slot. window 4.26: the STOP, a READY, an OPENED 0.26 s later and a CLOSED at once.
  T.it("says Cast as the empty loot of a mob closes, and a fish that comes all the same has its words", function()
    local c = login()
    cast(c)
    to(c, 1005)
    stop(c)
    c.ctl.loot = { isFishing = false, slots = {} }
    c.fire("LOOT_READY", false)
    to(c, 1005.26)
    c.fire("LOOT_OPENED", false)
    T.eq(says(c), WAIT)
    c.fire("LOOT_CLOSED")
    T.eq(says(c), "Cast")
    opens(c, BOBBER, true)
    T.eq(says(c), WAIT)
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("says nothing while he jumps, and Cast behind it", function()
    local c = login()
    cast(c)
    to(c, 1005.5)
    c.ctl.falling = true
    stop(c)
    T.eq(says(c), "-")
    c.fire("PLAYER_STOPPED_MOVING")
    T.eq(until_(c, 1006.4), "", "he is still in the air at the look")
    c.ctl.falling = nil
    T.eq(until_(c, 1020), "1007 Cast, 1017 -")
    cast(c)
    to(c, 1021.1)
    c.ctl.falling = true
    stop(c)
    to(c, 1021.2)
    cast(c) -- the line goes out, and he jumps once more before a look
    to(c, 1021.9)
    stop(c)
    c.ctl.falling = nil
    T.eq(until_(c, 1024.5), "1022 Cast")
    cast(c)
    to(c, 1025.5)
    c.ctl.api("IsFalling", function() return SECRET end)
    stop(c)
    T.eq(says(c), WAIT, "nobody can read it")
    T.deepEq(c.ctl.errors, {})
  end)

  -- That the end comes behind the first step, by the way to the server and back, is an assumption: no capture shows it.
  T.it("says Cast behind a step, though a look falls between it and the end of the line", function()
    for _, isTold in ipairs({ true, false }) do
      local c = login()
      cast(c)
      to(c, 1005.95)
      c.ctl.moving = true
      c.fire("PLAYER_STARTED_MOVING")
      to(c, 1006.02) -- the look at 1006 found the channel again
      if isTold then stop(c) else c.ctl.channel = nil end
      T.eq(says(c), "-")
      to(c, 1006.3)
      c.ctl.moving = false
      c.fire("PLAYER_STOPPED_MOVING")
      T.eq(says(c), isTold and "Cast" or "Casting")
      T.eq(until_(c, 1010), isTold and "" or "1007 Cast")
      T.eq(says(c), "Cast")
    end
  end)

  T.it("keeps the words when the other spell was long before, or he cast again since", function()
    local c = login()
    cast(c)
    to(c, 1005)
    spell(c)
    to(c, 1007.1)
    stop(c)
    T.eq(says(c), WAIT, "a line that lay on for 2 s was not broken by it")
    c = login()
    spell(c)
    cast(c)
    to(c, 1001.5)
    stop(c)
    T.eq(says(c), WAIT)
  end)
end)

T.describe("The fishing row for a miss", function()
  T.it("goes on with the line within two seconds when the miss was the last line's", function()
    local c = login()
    cast(c)
    to(c, 1005)
    stop(c)
    cast(c)
    to(c, 1006.3)
    c.fire("UI_ERROR_MESSAGE", 1, c.env.ERR_FISH_ESCAPED)
    T.eq(says(c), "It got away. / More fishing skill helps.")
    T.eq(until_(c, 1020), "1007.3 Casting, 1008.3 " .. WAIT)
  end)

  -- He presses again at once and clicks too soon. Whether the client's words or the end of the line comes first is P14.
  T.it("tells of the next line's miss too, however soon it follows", function()
    for _, isWordFirst in ipairs({ true, false }) do
      local c = login()
      local function miss(words)
        if not isWordFirst then stop(c) end
        c.fire("UI_ERROR_MESSAGE", 1, words)
        if isWordFirst then stop(c) end
      end
      cast(c)
      to(c, 1005)
      miss(c.env.ERR_FISH_ESCAPED)
      to(c, 1005.5)
      cast(c)
      to(c, 1006.25)
      miss(c.env.ERR_FISH_NOT_HOOKED)
      T.eq(says(c), "That was early. Wait for the splash.")
      T.eq(until_(c, 1010), "1009.25 Cast")
    end
  end)

  T.it("knows it by the client's own words", function()
    local c = login({ before = function(c) c.env.ERR_FISH_NOT_HOOKED, c.env.ERR_FISH_ESCAPED = "Kein Fisch am Haken.", "Der Fisch ist entkommen!" end })
    cast(c)
    to(c, 1005)
    for _, words in ipairs({ "No fish are hooked.", "Something else", SECRET, {} }) do c.fire("UI_ERROR_MESSAGE", 1, words) end
    c.fire("UI_ERROR_MESSAGE", 1)
    SECRETS["Kein Fisch am Haken."] = true
    c.fire("UI_ERROR_MESSAGE", 1, "Kein Fisch am Haken.")
    SECRETS["Kein Fisch am Haken."] = nil
    T.eq(says(c), WAIT)
    c.fire("UI_ERROR_MESSAGE", 1, "Kein Fisch am Haken.")
    T.eq(c.ears.IsLineOut(), false)
    stop(c)
    T.eq(says(c), "That was early. Wait for the splash.")
    T.eq(until_(c, 1010), "1008 Cast")
    c.fire("UI_ERROR_MESSAGE", 1, "Der Fisch ist entkommen!")
    T.eq(says(c), "Cast", "too late for that line")
    cast(c)
    to(c, 1015)
    stop(c)
    c.fire("UI_ERROR_MESSAGE", 1, "Der Fisch ist entkommen!")
    T.eq(says(c), "It got away. / More fishing skill helps.")
    T.deepEq(c.ctl.errors, {})
  end)
end)

-- One fish from the cast to the receipt, 10 s after the cast.
local function fish(c, catch)
  cast(c)
  to(c, c.ctl.clock + 10)
  stop(c)
  opens(c, BOBBER, true)
  c.ctl.loot = nil
  c.fire("LOOT_CLOSED")
  confirm(c, c.ctl.clock, catch)
end

T.describe("The fishing row when the client leaves an event out, or tells it twice or late", function()
  -- One fish, cast at 1001 and taken at 1011. order: the events, " SENT START STOP READY CLOSED " in the usual one.
  -- Returns what the row said until 1030.
  local function said(order)
    local c = login()
    to(c, 1001)
    local events = {
      SENT = function() c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-order", FISHING) end,
      START = function()
        c.ctl.channel = { "Fishing", 1001000, 1031000, FISHING }
        c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, FISHING)
      end,
      CHANNEL = function() c.ctl.channel = { "Fishing", 1001000, 1031000, FISHING } end, -- without its event
      wait = function() to(c, 1011) end,
      STOP = function() stop(c) end,
      READY = function() opens(c, BOBBER, true) end,
      CLOSED = function()
        c.ctl.loot, c.ctl.channel = nil, nil
        c.fire("LOOT_CLOSED")
      end,
      receipt = function() confirm(c, 1011) end,
      later = function() to(c, c.ctl.clock + 0.3) end,
    }
    for name in order:gmatch("%S+") do events[name]() end
    c.ctl.loot, c.ctl.channel = nil, nil
    to(c, 1030)
    T.deepEq(c.ctl.errors, {})
    local out = {}
    for _, row in ipairs(c.rows) do
      local isCatch = row[3] and row[3].state == "catch"
      out[#out + 1] = row[1] - 1000 .. " " .. (isCatch and "FISH" or row[2] == WAIT and "WAIT" or row[2])
    end
    return table.concat(out, ", ")
  end
  local USUAL = "0 Cast, 1 Casting, 2 WAIT, 11 WAIT, 11 FISH, 14 Cast, 24 -"

  T.it("says the same with any one of them twice", function()
    T.eq(said("SENT START wait STOP READY CLOSED receipt"), USUAL)
    T.eq(said("SENT SENT START START wait STOP STOP READY READY CLOSED CLOSED receipt"), USUAL)
  end)

  T.it("shows the fish all the same with any one of them missing", function()
    T.eq(said("START wait STOP READY CLOSED receipt"), USUAL, "the cast")
    T.eq(said("SENT wait STOP READY CLOSED receipt"), "0 Cast, 1 Casting, 2.5 Cast, 10 -, 11 WAIT, 11 FISH, 14 Cast, 24 -", "that its line is out")
    T.eq(said("SENT CHANNEL wait STOP READY CLOSED receipt"), "0 Cast, 1 Casting, 3 WAIT, 11 WAIT, 11 FISH, 14 Cast, 24 -", "that, but the client names it")
    T.eq(said("CHANNEL wait STOP READY CLOSED receipt"), "0 Cast, 2 Casting, 3 WAIT, 11 WAIT, 11 FISH, 14 Cast, 24 -", "both")
    T.eq(said("SENT START wait READY CLOSED receipt"), USUAL, "its end")
    T.eq(said("SENT START wait STOP READY receipt"), "0 Cast, 1 Casting, 2 WAIT, 11 WAIT, 11 FISH, 14 Cast, 24 -", "the closing of its loot")
    T.eq(said("SENT START wait STOP CLOSED"), "0 Cast, 1 Casting, 2 WAIT, 11 WAIT, 11 Cast, 21 -", "all that Adapters/Catch.lua goes by")
  end)

  T.it("says the same with one of them late", function()
    T.eq(said("SENT START wait READY STOP CLOSED receipt"), USUAL)
    T.eq(said("SENT START wait READY CLOSED receipt STOP"), USUAL)
    T.eq(said("SENT START wait STOP READY CLOSED later receipt"), "0 Cast, 1 Casting, 2 WAIT, 11 WAIT, 11.3 FISH, 14.3 Cast, 24.3 -")
    T.eq(said("SENT START wait READY CLOSED later STOP later READY CLOSED receipt"), "0 Cast, 1 Casting, 2 WAIT, 11 WAIT, 11.6 FISH, 14.6 Cast, 24.6 -")
  end)

  T.it("takes the channel of another spell for no line when his cast had failed", function()
    for _, event in ipairs({ "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET" }) do
      local c = login()
      to(c, 1002)
      c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-failed", FISHING)
      c.fire(event, "player", SECRET, SECRET)
      SECRETS["Cast-3-failed"] = true
      c.fire(event, "player", "Cast-3-failed", SECRET)
      SECRETS["Cast-3-failed"] = nil
      T.eq(says(c), "Casting", "nobody can read which")
      c.fire(event, "player", "Cast-3-failed", FISHING)
      T.eq(says(c), "Cast", event)
      to(c, 1003.4) -- and nobody told of the next cast
      c.ctl.channel = { "Cannibalize", 1003400, 1013400, OTHER }
      c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, OTHER)
      T.eq(until_(c, 1009), "")
      T.eq(c.ears.IsLineOut(), false)
      T.deepEq(c.ctl.errors, {})
    end
  end)

  T.it("knows whose loot it is though a first read lists nothing and he casts at once", function()
    local c = login()
    cast(c)
    to(c, 1010)
    stop(c)
    c.ctl.loot = { isFishing = false, slots = {} }
    c.fire("LOOT_READY", true)
    to(c, 1010.2)
    cast(c)
    to(c, 1010.25)
    opens(c, BOBBER, true)
    confirm(c, 1010.25)
    T.eq(says(c), "Casting", "that fish is the last line's, which has no row any more")
    T.eq(until_(c, 1030), "1011.2 " .. WAIT)
    stop(c)
    c.ns.bus:Emit("LIVING_FISHING", false)
    T.eq(says(c):match("^This trip: 1 home"), "This trip: 1 home", "but it counts")
  end)

  T.it("has no row for the last line's fish once the next line is out, though nobody told that it went out", function()
    for _, isOut in ipairs({ true, false }) do
      local c = login()
      cast(c)
      to(c, 1010)
      stop(c)
      opens(c, BOBBER, true)
      c.ctl.loot = nil
      c.fire("LOOT_CLOSED")
      to(c, 1010.1)
      c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-silent", FISHING)
      c.ctl.channel = isOut and { "Fishing", 1010100, 1040100, FISHING } or nil
      c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-again", FISHING) -- a second press, which fails
      c.fire("UNIT_SPELLCAST_FAILED", "player", "Cast-3-again", FISHING)
      confirm(c, 1010)
      T.eq(c.row.lines[1], isOut and "Casting" or "Raw Brilliant Smallfish")
      T.eq(until_(c, 1020), isOut and "1011.1 " .. WAIT or "1013.1 Cast")
      T.eq(c.ears.IsLineOut(), isOut)
    end
  end)

  T.it("goes on with the next line though the last loot is told once more", function()
    local c = login()
    cast(c)
    to(c, 1010)
    stop(c)
    opens(c, BOBBER, true)
    c.fire("LOOT_CLOSED")
    to(c, 1010.2)
    cast(c)
    opens(c, BOBBER, true)
    c.ctl.loot = nil
    c.fire("LOOT_CLOSED")
    T.eq(c.ears.IsLineOut(), true)
    T.eq(until_(c, 1030), "1011.2 " .. WAIT)
  end)

  -- A channel whose spell the client keeps secret may be a line, and then his key would throw it away: so the row says nothing (P52).
  T.it("takes a channel for a line without its cast only when it is plainly Fishing", function()
    for spell, text in pairs({ [FISHING] = "Casting", [OTHER] = "Cast", [1240948] = "Cast", [SECRET] = "-" }) do
      local c = login()
      c.ctl.channel = { SECRET, SECRET, SECRET, SECRET }
      c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, spell)
      T.eq(says(c), spell == FISHING and text or "-")
      c = login()
      c.ctl.channel = { "Fishing", 1000000, 1030000, spell }
      c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, SECRET)
      T.eq(says(c), text)
    end
    local c = login()
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, FISHING)
    T.eq(says(c), "Cast", "told so late that it is over")
    c.ctl.channel = { "Cannibalize", 1000000, 1010000, OTHER }
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, FISHING)
    T.eq(says(c), "Cast", "or that another channel runs")
    c.ctl.channel, SECRETS[FISHING] = { "Fishing", 1000000, 1030000, SECRET }, true
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, FISHING)
    SECRETS[FISHING] = nil
    T.eq(says(c), "-", "and nobody can read what this one is")
  end)

  T.it("knows a line whose first look failed, and its end", function()
    local c = login()
    local ask = c.env.UnitChannelInfo
    c.env.UnitChannelInfo = function() error("no answer") end
    cast(c)
    c.env.UnitChannelInfo = ask
    to(c, 1005.5)
    T.eq(says(c), WAIT)
    c.ctl.channel = nil
    T.eq(until_(c, 1015), "1006 " .. WAIT .. ", 1008 Cast")
  end)

  T.it("finds its line again after one answer of the client that failed", function()
    local c = login()
    cast(c)
    to(c, 1004.5)
    local channel, ask = c.ctl.channel, c.env.UnitChannelInfo
    c.env.UnitChannelInfo = function() error("no answer") end
    to(c, 1005.5)
    c.env.UnitChannelInfo = ask
    T.eq(c.ctl.channel, channel)
    T.eq(until_(c, 1010), "1006 Casting, 1007 " .. WAIT)
  end)
end)

T.describe("The fishing row for a catch", function()
  T.it("names the fish as the client does, or by its item", function()
    local c = login()
    fish(c, { name = "Client's name" })
    T.eq(c.row.lines[1], "Client's name")
    T.eq(c.row.item, SMALLFISH)
    for _, name in ipairs({ "", false }) do
      to(c, c.ctl.clock + 5)
      fish(c, { name = name or nil })
      T.eq(c.row.lines[1], "Raw Brilliant Smallfish")
    end
  end)

  T.it("has no row for a catch of which nobody knows the line, but counts it", function()
    local c = login()
    cast(c)
    to(c, 1005)
    confirm(c, 900)
    confirm(c, nil)
    T.eq(says(c), WAIT)
    stop(c)
    c.ns.bus:Emit("LIVING_FISHING", false)
    T.eq(says(c):match("^This trip: 2 home"), "This trip: 2 home")
  end)

  T.it("goes by the read that listed the fish, not by the window that a mob's loot began", function()
    local c = login()
    fish(c, { name = "First" })
    to(c, 1011)
    cast(c)
    to(c, 1013.5)
    stop(c)
    opens(c, BOBBER, true)
    confirm(c, 1011.6, { unitAt = 1013.5, name = "Second" })
    T.eq(c.row.lines[1], "Second")
    T.eq(c.row.lines[2]:find("more"), nil)
  end)

  T.it("waits for no receipt that will not come", function()
    local c = login()
    cast(c)
    to(c, 1010)
    stop(c)
    opens(c, BOBBER, true)
    c.ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = SMALLFISH, qty = 1, windowAt = 900, reason = "leftInWindow" })
    T.eq(says(c), WAIT, "that was of another loot")
    c.ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = SMALLFISH, qty = 1, windowAt = 1010, reason = "leftInWindow" })
    T.eq(says(c), WAIT, "it is still open")
    c.ctl.loot = nil
    c.fire("LOOT_CLOSED")
    c.ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = SMALLFISH, qty = 1, windowAt = 1010, reason = "leftInWindow" })
    T.eq(says(c), "Cast")
  end)

  T.it("says what the trip brought when it is over, as the trip panel does", function()
    local c = login({ whole = true })
    c.ns.bus:Emit("LIVING_FISHING", true)
    fish(c)
    to(c, 1020)
    local result
    c.ns.bus:On("LIVING_CATCH", function(r) result = r end)
    fish(c)
    T.truthy(result)
    local gained = c.ns.Living.View().glimmer
    c.ns.bus:Emit("LIVING_FISHING", true) -- it can come late, and begins no other trip
    to(c, 1400) -- "while fishing" lapses after 5 played minutes (K46)
    local last
    for _, row in ipairs(c.rows) do if row[3] and row[3].closing then last = row end end
    T.eq(last[2], "This trip: 2 home / +" .. gained .. " Glimmer")
    T.truthy(last[1] >= 1330 and last[1] < 1335, last[1])
    T.eq(#c.rows[#c.rows], 2, "and it is gone")
    fish(c)
    c.ns.bus:Emit("LIVING_FISHING", false)
    to(c, c.ctl.clock + 4)
    T.eq(says(c):match("^This trip: 1 home"), "This trip: 1 home", "another trip")
    T.deepEq(c.ctl.errors, {})
  end)
end)

T.describe("The fishing row where it is hidden", function()
  T.it("goes with a fight, before the client itself knows of the fight, and comes back behind it", function()
    for _, last in ipairs({ false, true }) do
      local c = login({ last = last })
      cast(c)
      to(c, 1005)
      c.fire("PLAYER_REGEN_DISABLED")
      T.eq(says(c), "-")
      T.eq(until_(c, 1010), "", "the client may never say it in another way")
      c.st.fighting = true
      T.eq(until_(c, 1015), "")
      c.st.fighting = false
      c.fire("PLAYER_REGEN_ENABLED")
      T.eq(says(c), WAIT, "the line is still out")
    end
  end)

  T.it("goes with a fight or a loading screen though the client then fails to say what else hides it", function()
    for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "LOADING_SCREEN_ENABLED" }) do
      local c = login()
      cast(c)
      to(c, 1005)
      local shown = c.env.UIParent.IsShown
      rawset(c.env.UIParent, "IsShown", function() error("no answer") end)
      c.fire(event)
      rawset(c.env.UIParent, "IsShown", shown)
      T.eq(says(c), "-", event)
      T.eq(until_(c, 1010), "", event)
    end
    local c = login()
    fish(c)
    c.fire("LOADING_SCREEN_ENABLED")
    c.fire("PLAYER_REGEN_DISABLED") -- a fight that begins behind it
    to(c, 1020)
    c.fire("PLAYER_REGEN_ENABLED")
    c.fire("LOADING_SCREEN_DISABLED")
    to(c, 1021)
    T.eq(says(c):match("^This trip: 1 home"), "This trip: 1 home", "takes nothing from its end")
  end)

  T.it("knows of a fight that no other word of the client tells of", function()
    local c = login()
    cast(c)
    to(c, 1005.5)
    c.fire("PLAYER_REGEN_DISABLED")
    c.ctl.channel = { "Cannibalize", 1005500, 1015500, OTHER }
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, OTHER)
    T.eq(says(c), "-", "some other channel")
    to(c, 1007)
    c.fire("PLAYER_REGEN_ENABLED")
    T.eq(says(c), "Cast", "which ended the line")
  end)

  T.it("forgets a fight of whose end it cannot hear", function()
    local c = login()
    c.fire("PLAYER_REGEN_DISABLED")
    c.ctl.equip[16] = SWORD
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    c.fire("PLAYER_REGEN_ENABLED")
    c.ctl.equip[16] = POLE
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    to(c, 1001)
    T.eq(says(c), "Cast")
  end)

  T.it("comes back within a second when nobody tells that the fight is over", function()
    local c = login()
    cast(c)
    to(c, 1005.5)
    c.fire("PLAYER_REGEN_DISABLED")
    c.st.fighting = true
    to(c, 1010.5)
    c.st.fighting = false
    T.eq(until_(c, 1015), "1011 " .. WAIT)
  end)

  T.it("comes back with the next line when it heard of a fight only behind the fight", function()
    local c = login()
    to(c, 1005)
    c.fire("PLAYER_REGEN_ENABLED")
    c.fire("PLAYER_REGEN_DISABLED")
    T.eq(until_(c, 1020), "")
    cast(c) -- which nobody can in a fight
    T.eq(says(c), "Casting")
    to(c, 1031)
    stop(c)
    c.fire("PLAYER_REGEN_ENABLED")
    c.fire("PLAYER_REGEN_DISABLED")
    c.ctl.channel = { "Fishing", 1031000, 1061000, FISHING } -- without its event
    T.eq(until_(c, 1033), "1032 Casting, 1033 " .. WAIT)
    c.fire("PLAYER_REGEN_DISABLED")
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, FISHING)
    T.eq(says(c), "-", "told twice, it is no other line")
    c.ctl.channel = { SECRET, SECRET, SECRET, SECRET }
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, SECRET)
    T.eq(says(c), "-", "nor for all that can be read")
    c.ctl.channel = nil
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, FISHING)
    T.eq(says(c), "-", "nor when it is over already")
  end)

  -- Every reason of ns.Popups.Blocked() but the last two, and what sets it. The look once a second finds those without an event.
  T.it("goes within a second wherever no popup may show, and comes back", function()
    local c = login()
    local reasons = {
      combat = function(on) c.st.fighting = on end,
      instance = function(on) c.st.inside = on end,
      restricted = function(on) c.st.restricted = on and 5 or nil end,
      hidden = function(on) c.env.UIParent:SetShown(not on) end,
      watch = function(on) c.ns.TankWindow.watching = on end,
    }
    for reason, set in pairs(reasons) do
      cast(c)
      to(c, c.ctl.clock + 5)
      set(true)
      T.eq(c.ns.Popups.Blocked(), reason)
      to(c, c.ctl.clock + 1)
      T.eq(says(c), "-", reason)
      set(false)
      to(c, c.ctl.clock + 1)
      T.eq(says(c), WAIT, reason)
    end
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("goes within that second also when a miss or a loot comes in it", function()
    for _, comes in ipairs({ function(c) c.fire("UI_ERROR_MESSAGE", 1, c.env.ERR_FISH_ESCAPED) end, function(c) opens(c, BOBBER, true) end }) do
      local c = login()
      cast(c)
      to(c, 1005.1)
      c.st.inside = true
      to(c, 1005.9)
      comes(c)
      to(c, 1006.1)
      T.eq(says(c), "-")
    end
  end)

  T.it("goes also when a look has just found nothing in the way, and a miss comes at that very moment", function()
    local c = login()
    cast(c)
    to(c, 1005) -- the look
    c.ns.TankWindow.watching = true
    c.fire("UI_ERROR_MESSAGE", 1, c.env.ERR_FISH_ESCAPED)
    T.eq(says(c), "-")
  end)

  T.it("goes also when the client warns of a restriction at the moment of a miss", function()
    for i = 1, 2 do
      local c = login()
      cast(c)
      to(c, 1005.5)
      if i == 1 then c.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1) end
      c.fire("UI_ERROR_MESSAGE", 1, c.env.ERR_FISH_ESCAPED)
      if i == 2 then c.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1) end
      T.eq(says(c), "-")
    end
  end)

  T.it("goes as a restriction begins, of which the client says no more yet", function()
    local c = login()
    cast(c)
    to(c, 1005.5)
    c.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 1)
    T.eq(says(c), "-")
    c.st.restricted = 1
    T.eq(until_(c, 1010), "")
    c.st.restricted = nil
    c.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 0)
    T.eq(says(c), WAIT)
    c.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, SECRET)
    T.eq(says(c), "-")
    T.eq(until_(c, 1012), "1011 " .. WAIT, "nothing came of it")
  end)

  T.it("is not there for the dead, who can cast nothing, nor for a ghost", function()
    local c = login()
    cast(c)
    to(c, 1005.5)
    c.ctl.dead = true -- he drowned, say
    stop(c)
    T.eq(says(c), "-", "with the end of the line")
    T.eq(until_(c, 1020), "")
    c.ctl.dead = nil
    T.eq(until_(c, 1040), "1021 Cast, 1031 -", "no word of the line")
    cast(c)
    to(c, 1045)
    c.fire("PLAYER_REGEN_DISABLED")
    c.st.fighting, c.ctl.dead = true, true
    to(c, 1046)
    stop(c)
    c.st.fighting = false
    c.fire("PLAYER_REGEN_ENABLED")
    T.eq(until_(c, 1060), "", "nor behind the fight in which he fell")
    c.ctl.dead = nil
    T.eq(until_(c, 1062), "1061 Cast")
    c.ctl.dead = true
    c.fire("PLAYER_DEAD")
    T.eq(says(c), "-", "at once, for his key does nothing any more")
    T.eq(until_(c, 1064), "")
    c.ctl.dead = nil
    T.eq(until_(c, 1066), "1065 Cast")
    c.fire("PLAYER_DEAD")
    T.eq(says(c), "-", "though the client says no more yet")
    T.eq(until_(c, 1068), "1067 Cast", "and nothing came of it")
    c.ctl.dead = true
    T.eq(until_(c, 1069), "1069 -", "nor for longer than a second when nobody told")
    c.ctl.dead = nil
    to(c, 1070)
    cast(c)
    to(c, 1075.5)
    c.ctl.dead = true
    stop(c)
    c.ctl.dead = nil
    T.eq(until_(c, 1076), "1076 Cast", "nor is that line called reeled in when he lives again at once")
    T.deepEq(c.ctl.errors, {})
    c = login({ before = function(made) made.ctl.api("UnitIsDeadOrGhost", function() return SECRET end) end })
    T.deepEq(c.rows, {}, "nor while nobody can say it")
  end)

  T.it("stays beside a dialog and a game window, such as the loot's own", function()
    local c = login()
    cast(c)
    to(c, 1005)
    c.env.MerchantFrame:Show()
    T.eq(c.ns.Popups.Blocked(), "window")
    c.fire("PLAYER_REGEN_ENABLED")
    T.eq(until_(c, 1010), "")
    c.env.StaticPopupDialogs.TEST = { text = "Test", button1 = "OK" }
    c.env.StaticPopup_Show("TEST")
    T.eq(c.ns.Popups.Blocked(), "dialog")
    T.eq(until_(c, 1015), "")
    T.eq(says(c), WAIT)
  end)
end)

T.describe("The fishing row of a player who rides, swims or runs", function()
  T.it("shows nothing that waits for a press", function()
    local c = login()
    local function begins(event, field, isTold)
      cast(c)
      to(c, c.ctl.clock + 5.5)
      c.ctl[field] = true
      stop(c) -- it ends the line
      if event then c.fire(event) end
      if not isTold then to(c, c.ctl.clock + 1) end
      T.eq(says(c), "-", field)
      T.eq(until_(c, c.ctl.clock + 10), "", field)
      c.ctl[field] = nil
    end
    begins("PLAYER_MOUNT_DISPLAY_CHANGED", "mounted", true)
    c.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
    T.eq(says(c), "Cast")
    begins(nil, "mounted")
    T.eq(until_(c, c.ctl.clock + 1):match("Cast$"), "Cast")
    begins(nil, "swimming")
    T.eq(until_(c, c.ctl.clock + 1):match("Cast$"), "Cast")
    begins("PLAYER_STARTED_MOVING", "moving", true)
    c.fire("PLAYER_STOPPED_MOVING")
    T.eq(says(c), "Cast")
    begins("PLAYER_STARTED_MOVING", "moving", true)
    T.eq(until_(c, c.ctl.clock + 1):match("Cast$"), "Cast", "nobody told that he stopped")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("sees that he runs though nobody told, and keeps it when he changes a ring", function()
    local c = login()
    c.ctl.moving = true
    T.eq(until_(c, 1002), "1001 -")
    c.ctl.moving = false
    T.eq(until_(c, 1003), "1003 Cast")
    cast(c)
    to(c, 1005.5)
    c.fire("PLAYER_STARTED_MOVING")
    c.ctl.moving = true
    c.fire("PLAYER_EQUIPMENT_CHANGED", 11) -- before the end of the line is told
    stop(c)
    T.eq(says(c), "-")
  end)

  -- UI/Popups.lua asks as a popup starts, which may be before the next look: a sound then could be taken for the bite.
  T.it("knows, for one who asks, of a line that went out though nobody told", function()
    local c = login()
    c.ctl.channel = { "Fishing", 1000000, 1030000, FISHING }
    T.eq(c.ears.IsLineOut(), true)
    T.deepEq(c.rows[#c.rows][2], "Cast", "to be asked changes nothing")
    to(c, 1010)
    opens(c, BOBBER, true)
    T.eq(c.ears.IsLineOut(), false, "its loot has come, and the client names it still")
    to(c, 1010.2)
    c.ctl.loot, c.ctl.channel = nil, { "Fishing", 1010100, 1040100, FISHING }
    T.eq(c.ears.IsLineOut(), true, "the next one")
    c.ctl.channel = { "Fishing", 1010000.5, 1040100, FISHING }
    T.eq(c.ears.IsLineOut(), true, "and when nobody can tell since when")
    c.ctl.channel = { "Cannibalize", 1010100, 1040100, OTHER }
    T.eq(c.ears.IsLineOut(), false)
    c.ctl.channel = nil
    T.eq(c.ears.IsLineOut(), false)
    c = login()
    for _, time in ipairs({ 1001, 1011 }) do -- the client never says since when: its loot has come, and what it names now is the next one
      c.ctl.channel = { "Fishing", SECRET, (time + 29) * 1000, FISHING }
      to(c, time)
      T.eq(c.ears.IsLineOut(), true, time)
      to(c, time + 8)
      opens(c, BOBBER, true)
      c.ctl.loot = nil
      c.fire("LOOT_CLOSED")
    end
    T.eq(c.ears.IsLineOut(), true, "when in doubt a popup is silent")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("finds the line again when the client told of a run that was over, or of none", function()
    local c = login()
    cast(c)
    to(c, 1005.5)
    c.fire("PLAYER_STARTED_MOVING") -- told late: he stands, and the channel goes on
    T.eq(says(c), "-")
    T.eq(c.ears.IsLineOut(), true, "the client says so")
    T.eq(until_(c, 1010), "1006 Casting, 1007 " .. WAIT)
    T.eq(c.ears.IsLineOut(), true)
  end)

  T.it("goes on listening for the line of one who rides or swims, for all that the client says", function()
    local c = login()
    c.ctl.swimming = true
    to(c, 1001)
    cast(c)
    to(c, 1005)
    T.eq(says(c), "-")
    T.eq(c.ears.IsLineOut(), true)
  end)

  T.it("lets him turn on the spot, should the client call that moving", function()
    local c = login()
    cast(c)
    to(c, 1005)
    c.ctl.moving = true
    c.fire("PLAYER_EQUIPMENT_CHANGED", 11)
    T.eq(until_(c, 1010), "")
    c.ctl.moving, c.ctl.falling = nil, true
    T.eq(until_(c, 1015), "", "or call him falling, on a deck that sinks, say")
    T.eq(says(c), WAIT)
    c.fire("PLAYER_STARTED_MOVING")
    c.fire("PLAYER_STOPPED_MOVING")
    T.eq(until_(c, 1020), "1016 Casting, 1017 " .. WAIT)
    c = login()
    c.ctl.falling = true
    T.eq(until_(c, 1005), "", "nor does that take Cast away from one who did not jump")
  end)

  T.it("says nothing while the client keeps it secret", function()
    local c = login({ before = function(c) c.ctl.api("IsSwimming", function() return SECRET end) end })
    T.deepEq(c.rows, {})
    c.ctl.api("IsSwimming", function() return false end)
    cast(c)
    to(c, 1005)
    c.ctl.api("IsSwimming", function() return SECRET end)
    T.eq(until_(c, 1006), "1006 -")
    c.ctl.api("IsSwimming", function() return false end)
    T.eq(until_(c, 1010), "1007 " .. WAIT, "and it broke no line")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("knows that he runs as he takes the pole into the hand", function()
    local c = login({ pole = false })
    c.ctl.moving, c.ctl.equip[16] = true, POLE
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    T.deepEq(c.rows, {})
    c.ctl.moving = false
    c.fire("PLAYER_STOPPED_MOVING")
    T.eq(says(c), "Cast")
  end)
end)

T.describe("The fishing row when the player stops", function()
  T.it("says what the trip brought when he takes the pole off, not in a fight, and listens until that is gone", function()
    local c = login()
    fish(c)
    to(c, 1012)
    c.ctl.equip[16] = SWORD
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    T.eq(says(c):match("^This trip: 1 home"), "This trip: 1 home")
    c.fire("PLAYER_REGEN_DISABLED")
    c.st.fighting = true
    T.eq(says(c), "-")
    T.eq(until_(c, 1040), "", "and nobody listens for the fight's end")
    c.st.fighting = false
    to(c, 1050)
    c.ctl.equip[16] = POLE
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    T.eq(says(c), "Cast")
    fish(c)
    to(c, 1062)
    c.ctl.equip[16] = nil
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    c.ctl.channel = { "Fishing", 1061000, 1091000, FISHING } -- which nobody can have without a pole
    T.eq(until_(c, 1080), "1066 -")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("says nothing of it when the last receipt comes in a fight that began meanwhile", function()
    for _, fighting in ipairs({ true, false }) do
      local c = login()
      cast(c)
      to(c, 1010)
      stop(c)
      opens(c, BOBBER, true)
      c.ctl.equip[16], c.ctl.loot = nil, nil
      c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
      c.fire("LOOT_CLOSED")
      c.st.fighting = fighting
      confirm(c, 1010)
      T.eq(says(c):match("^This trip"), not fighting and "This trip" or nil)
    end
  end)

  T.it("ends a line that was out as he takes the pole off", function()
    local c = login()
    cast(c)
    to(c, 1005)
    c.ctl.equip[16], c.ctl.channel = nil, nil
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    T.eq(says(c), "-")
    T.eq(c.ears.IsLineOut(), false)
    to(c, 1006)
    c.ctl.equip[16] = POLE
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    T.eq(says(c), "Cast")
    T.eq(until_(c, 1020), "1016 -")
  end)
end)

T.describe("The fishing row at a loading screen", function()
  local function loads(c, on)
    if not on then c.fire("PLAYER_ENTERING_WORLD", false, false) end
    c.fire(on and "LOADING_SCREEN_ENABLED" or "LOADING_SCREEN_DISABLED")
  end

  T.it("goes at once, and says behind it what the trip brought", function()
    for _, last in ipairs({ false, true }) do
      local c = login({ last = last })
      fish(c)
      to(c, 1015)
      cast(c)
      to(c, 1020.5)
      c.ctl.channel = nil
      loads(c, true)
      T.eq(says(c), "-")
      T.eq(c.ears.IsLineOut(), false)
      T.eq(until_(c, 1030), "")
      loads(c, false)
      to(c, 1031)
      T.eq(says(c):match("^This trip: 1 home"), "This trip: 1 home")
      T.eq(until_(c, 1050), last and "1034 Cast, 1040 -" or "1035 Cast, 1041 -", "it was over for UI/Popups.lua a moment later")
      T.deepEq(c.ctl.errors, {})
    end
  end)

  T.it("closes a loot of which the client told no closing", function()
    local c = login()
    cast(c)
    to(c, 1010)
    stop(c)
    opens(c, BOBBER, true)
    loads(c, true)
    c.ctl.loot = nil
    c.ctl.api("GetNumLootItems", function() return SECRET end)
    to(c, 1020.5)
    loads(c, false)
    to(c, 1021.5)
    T.eq(says(c), "Cast")
  end)

  T.it("knows a line whose cast it was told of just before the end of the loading screen", function()
    local c = login()
    to(c, 1005)
    c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-early", FISHING)
    c.ctl.channel = { "Fishing", 1005000, 1035000, FISHING }
    c.fire("LOADING_SCREEN_DISABLED") -- told late
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, FISHING)
    T.eq(says(c), "Casting")
    T.eq(until_(c, 1010), "1006 " .. WAIT)
  end)

  T.it("knows the pole again behind it", function()
    local c = login({ pole = false })
    loads(c, true)
    c.ctl.equip[16] = POLE
    loads(c, false)
    to(c, 1001)
    T.eq(says(c), "Cast")
  end)
end)

T.describe("The fishing row after a /reload while a line is out", function()
  -- UnitChannelInfo at the login, 10 s after the line went out.
  local function reload(channel)
    return login({ before = function(c) c.ctl.channel = channel end })
  end

  T.it("goes on with that line", function()
    local c = reload({ "Fishing", 990000, 1020000, FISHING })
    T.eq(says(c), WAIT)
    T.eq(c.ears.IsLineOut(), true)
    c.fire("PLAYER_ENTERING_WORLD", false, true)
    c.fire("LOADING_SCREEN_DISABLED")
    T.eq(until_(c, 1005), "")
    stop(c)
    opens(c, BOBBER, true)
    c.ctl.loot = nil
    c.fire("LOOT_CLOSED")
    confirm(c, 1005)
    T.eq(c.row.lines[1], "Raw Brilliant Smallfish")
    to(c, 1010)
    cast(c)
    T.eq(until_(c, 1012), "1011 " .. WAIT, "and the next one has another number")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("ends it when the client names no channel any more", function()
    local c = reload({ "Fishing", 990000, 1020000, FISHING })
    to(c, 1004.5)
    c.ctl.channel = nil
    T.eq(until_(c, 1010), "1005 " .. WAIT .. ", 1007 Cast")
  end)

  T.it("knows its end from its beginning, or from now, when the client does not say it", function()
    local c = reload({ "Fishing", 990000, SECRET, FISHING })
    T.eq(until_(c, 1050), "1020 Cast, 1030 -")
    c = reload({ "Fishing", SECRET, SECRET, FISHING })
    T.eq(says(c), "Casting")
    T.eq(until_(c, 1050), "1001 " .. WAIT .. ", 1030 Cast, 1040 -")
    T.eq(until_(reload({ "Fishing", 990000, 1010000.5, FISHING }), 1050), "1020 Cast, 1030 -", "a secret number")
    T.eq(until_(reload({ "Fishing", 990000, 1031500, FISHING }), 1050), "1020 Cast, 1030 -", "no line's end")
    T.eq(says(reload({ "Fishing", 970000, 1000000, FISHING })), "Cast", "it has passed")
    for _, from in ipairs({ 1001000, 968000 }) do T.eq(says(reload({ "Fishing", from, 1025000, FISHING })), "Cast", "nor its beginning") end
  end)

  T.it("says nothing of a channel that is not plainly Fishing", function()
    T.eq(says(reload({ "Fishing", 1000100, 1030100, SECRET })), "-", "which began just now, by another clock")
    for i, spell in ipairs({ SECRET, FISHING, 1240948, OTHER }) do
      SECRETS[FISHING] = true
      local c = reload({ "Fishing", 990000, 1020000, spell })
      T.eq(c.ears.IsLineOut(), false)
      T.eq(says(c), i <= 2 and "-" or "Cast", "a secret one may be his line")
      T.eq(until_(c, 1005), "")
      SECRETS[FISHING] = nil
      c.ctl.channel = nil
      to(c, 1006)
      T.eq(says(c), "Cast")
      T.deepEq(c.ctl.errors, {})
    end
  end)
end)

T.describe("What the page wishes", function()
  local MEET, FIRST = "A fish new to you may live here.", "Its own fish, caught here: first star"
  local BIG = "One at Hefty or better: second star"
  local DUROTAR, NO_PAGE = 1411, 1427 -- Durotar's page has two fish, and Searing Gorge has no page (Data/Pages.lua)

  -- The Codex of the running game, as a save would bring it: caught = how many of each fish, seen = the best grade of each on the page,
  -- optional = the fish that its stars ask for no more.
  local function codex(c, map, caught, seen, stars, optional)
    local data, page = c.ns.game.db.codex, c.ns.Pages.of(map)
    data.species, data.pages = {}, {}
    for id, n in pairs(caught) do
      data.species[id] = { n = n, live = n, paid = true, grades = 0, sheens = 0, best = { w = 1, grade = 1, q = 1 }, first = { map = map, ts = 1, who = 1 } }
    end
    data.pages[page.id] = { stars = stars, seen = seen, best = {}, opt = optional }
  end
  local function wish(c) return c.row and c.row.lines[2] end
  -- He arrives on this map. No event tells of every way there, so the look once a second finds it.
  local function goes(c, map)
    c.ctl.zone.map = map
    to(c, c.ctl.clock + 1)
  end
  -- A new Cast begins.
  local function again(c)
    c.fire("PLAYER_STARTED_MOVING")
    to(c, c.ctl.clock + 0.1)
    c.fire("PLAYER_STOPPED_MOVING")
    T.eq(c.row.lines[1], "Cast")
  end

  T.it("stands once for each stay on a map", function()
    local c = login({ map = ELWYNN })
    T.eq(says(c), "Cast / " .. MEET)
    to(c, 1002)
    again(c)
    T.eq(wish(c), nil)
    goes(c, nil)
    again(c)
    T.eq(wish(c), nil, "nobody knows where")
    goes(c, ELWYNN)
    again(c)
    T.eq(wish(c), nil, "and that was no journey")
    goes(c, NO_PAGE)
    again(c)
    T.eq(wish(c), nil)
    goes(c, ELWYNN)
    T.eq(wish(c), MEET, "another stay")
    again(c)
    T.eq(wish(c), nil)
    goes(c, SECRET)
    again(c)
    T.eq(wish(c), nil)
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("is the next thing that this water has for him", function()
    local c = login({ pole = false, map = NO_PAGE })
    T.eq(c.ns.Pages.of(NO_PAGE), nil)
    local function wishAt(map, ...)
      codex(c, map, ...)
      c.ctl.zone.map, c.ctl.equip[16] = map, POLE
      c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
      local text = wish(c)
      c.ctl.equip[16] = nil
      c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
      to(c, c.ctl.clock + 1)
      c.ctl.zone.map, c.ctl.equip[16] = NO_PAGE, POLE -- and away again
      c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
      T.eq(wish(c), nil)
      return text
    end
    T.eq(wishAt(ELWYNN, {}, {}, 0), MEET)
    T.eq(wishAt(ELWYNN, { [6291] = 2 }, {}, 0), FIRST, "caught elsewhere")
    T.eq(wishAt(ELWYNN, { [6291] = 2 }, { [6291] = 3 }, 1), BIG)
    T.eq(wishAt(ELWYNN, { [6291] = 2 }, { [6291] = 4 }, 2), nil)
    T.eq(wishAt(DUROTAR, { [6303] = 2 }, { [6303] = 4 }, 2), nil, "for one that no star asks for nobody needs to come back")
    T.eq(wishAt(DUROTAR, { [6303] = 2, [6291] = 1 }, { [6303] = 3 }, 1), BIG)
    local page = c.ns.Pages.of(DUROTAR) -- no page of today has two that its stars ask for
    page.required, page.also = { 6303, 6291 }, {}
    T.eq(wishAt(DUROTAR, { [6303] = 2, [6291] = 1 }, { [6303] = 3, [6291] = 3 }, 1), "Each at Hefty or better: second star")
    T.deepEq(c.ctl.errors, {})
  end)

  -- K61: after 150 catches without it a page asks no more for a fish, so nobody is told that it may live there. And two pages ask for none.
  T.it("asks for no fish that the page asks for no more, and for any where it asks for none", function()
    local ANY, ANY_BIG = "Any but a seasonal fish: first star", "A Hefty one, not seasonal: second star"
    local WESTFALL, HYJAL, ALBACORE = 1436, 2482, 6361
    for _, case in ipairs({
      { WESTFALL, {}, {}, 0, nil, MEET }, { WESTFALL, { [6291] = 1 }, { [6291] = 3 }, 1, { [ALBACORE] = true }, ANY_BIG },
      { WESTFALL, { [6291] = 1 }, { [6291] = 4 }, 2, { [ALBACORE] = true }, nil },
      { HYJAL, { [13758] = 1 }, { [13758] = 3 }, 1, { [13889] = true }, BIG }, { HYJAL, { [13758] = 1 }, { [13758] = 4 }, 2, { [13889] = true }, nil },
      { 1419, {}, {}, 0, nil, ANY }, { 1419, { [6291] = 1 }, { [6291] = 3 }, 1, nil, ANY_BIG }, { 1419, { [6291] = 1 }, { [6291] = 4 }, 2, nil, nil },
      { 2524, {}, {}, 0, nil, ANY }, { 2524, { [6291] = 1 }, { [6291] = 3 }, 1, nil, ANY_BIG }, { 2524, { [6291] = 1 }, { [6291] = 4 }, 2, nil, nil },
    }) do
      local map, caught, seen, stars, optional, want = unpack(case, 1, 6)
      local c = login({ pole = false, map = NO_PAGE })
      codex(c, map, caught, seen, stars, optional)
      c.ctl.zone.map, c.ctl.equip[16] = map, POLE
      c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
      T.eq(wish(c), want, c.ns.Pages.of(map).id .. " at " .. stars)
      T.deepEq(c.ctl.errors, {})
    end
  end)

  T.it("is not to be read once it is fulfilled", function()
    local c = login({ map = ELWYNN })
    fish(c, { mapID = ELWYNN })
    T.eq(c.ns.Living.CodexPage("elwynn").rows[1].caught, 1)
    to(c, c.ctl.clock + 3)
    T.eq(c.row.lines[1], "Cast")
    T.truthy(wish(c) ~= MEET and wish(c) ~= FIRST, wish(c))
  end)
end)

T.describe("The fishing row when the player does not want it", function()
  -- The events that the row's frame hears, in order, as one text.
  local function hears(c)
    local names = {}
    for name in pairs(c.ears.frame.__events) do names[#names + 1] = name end
    table.sort(names)
    return table.concat(names, " ")
  end
  -- How many timers of Adapters/Line.lua run: each is guarded (Capture/Probe.lua), so its function is a value inside another.
  local function timers(c)
    local n = 0
    for _, timer in ipairs(c.ctl.timers) do
      for i = 1, 4 do
        local _, fn = debug.getupvalue(timer.fn, i)
        if type(fn) == "function" and debug.getinfo(fn).source:match("Adapters/Line.lua$") then n = n + 1 end
      end
    end
    return n
  end
  local ASLEEP = "LOADING_SCREEN_DISABLED LOADING_SCREEN_ENABLED PLAYER_ENTERING_WORLD PLAYER_EQUIPMENT_CHANGED"
  local function set(c, value)
    c.ns.db.settings.line = value
    c.ears.Refresh()
  end

  T.it("is off for a plain false alone", function()
    for _, value in ipairs({ true, 0, "false" }) do T.eq(says(login({ settings = { line = value } })), "Cast") end
    T.eq(says(login({ settings = {} })), "Cast", "an older save")
    local c = login({ settings = { line = false } })
    T.deepEq(c.rows, {})
    T.eq(hears(c), "")
    c = login({ before = function(made) made.env.AzerothAquariumDB = { schema = 99, settings = "of another kind" } end })
    T.eq(says(c), "Cast", "beside a newer addon's save")
  end)

  T.it("goes at once, listens to nothing, and starts again from what is true then", function()
    local c = login()
    local awake = hears(c)
    fish(c)
    to(c, 1011)
    set(c, false)
    T.eq(says(c), "-")
    T.eq(hears(c), "")
    c.ears.Refresh()
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    confirm(c, 1010)
    T.eq(until_(c, 1030), "")
    T.eq(timers(c), 0, "nor does it wait for anything")
    set(c, true)
    T.eq(hears(c), awake)
    T.eq(until_(c, 1035), "", "Cast, at once")
    T.eq(says(c), "Cast")
    c.ns.bus:Emit("LIVING_FISHING", false)
    T.eq(says(c):match("^This trip: 2 home"), "This trip: 2 home", "the sums went on")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("comes back though it was switched off at a loading screen", function()
    local c = login()
    c.fire("LOADING_SCREEN_ENABLED")
    set(c, false)
    c.fire("LOADING_SCREEN_DISABLED")
    set(c, true)
    to(c, 1001)
    T.eq(says(c), "Cast")
  end)

  T.it("shows no old catch or miss as it comes on again", function()
    local c = login()
    fish(c, { name = "First" })
    T.eq(c.row.lines[1], "First")
    set(c, false)
    to(c, 1010.5)
    confirm(c, 1010.5, { name = "Second" }) -- which nobody heard of
    set(c, true)
    T.eq(says(c), "Cast")
    c.fire("UI_ERROR_MESSAGE", 1, c.env.ERR_FISH_ESCAPED)
    T.eq(says(c), "Cast", "that line is too old")
    fish(c, { name = "Third" })
    T.eq(c.row.lines[1], "Third")
    c.ns.bus:Emit("LIVING_FISHING", false)
    to(c, c.ctl.clock + 3)
    T.eq(says(c):match("^This trip: 3 home"), "This trip: 3 home")
  end)

  T.it("knows the line that is out as it comes on again, and none that is gone", function()
    local c = login()
    cast(c)
    to(c, 1005)
    set(c, false)
    T.eq(c.ears.IsLineOut(), true, "nobody listens, but the client says so when it is asked")
    to(c, 1007)
    set(c, true)
    T.eq(says(c), WAIT)
    T.eq(c.ears.IsLineOut(), true)
    T.eq(until_(c, 1015), "")
    set(c, false)
    c.ctl.channel = nil
    to(c, 1016)
    set(c, true)
    T.eq(says(c), "Cast", "no word of the old one")
    set(c, false)
    to(c, 1025)
    set(c, true)
    T.eq(says(c), "Cast")
    opens(c, IDS.CHEST)
    T.eq(says(c), "Cast")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("goes on after a timer that the client did not take", function()
    local c = login()
    local after, failed = c.env.C_Timer.After, 0
    c.env.C_Timer.After = function() failed = failed + 1 error("no timer") end
    to(c, 1001)
    T.truthy(failed > 0)
    c.env.C_Timer.After = after
    to(c, 1001.2)
    cast(c)
    T.eq(until_(c, 1010), "1002.2 " .. WAIT)
  end)

  T.it("goes on looking after a look that failed, and the client hears of it", function()
    local c = login()
    local shown = c.env.UIParent.IsShown
    rawset(c.env.UIParent, "IsShown", function() error("no answer") end)
    T.eq(pcall(to, c, 1001), false)
    rawset(c.env.UIParent, "IsShown", shown)
    T.eq(c.ns.capture.store.errors[1].where, "LineEars:time")
    c.st.fighting = true
    T.eq(until_(c, 1010), "1002 -")
  end)

  T.it("asks the client nothing for a catch while it is off", function()
    local c = login({ map = ELWYNN })
    set(c, false)
    local asked = 0
    for _, name in ipairs({ "InCombatLockdown", "C_Map.GetBestMapForUnit", "GetNumLootItems", "GetInventoryItemID", "UnitChannelInfo" }) do c.ctl.api(name, function() asked = asked + 1 end) end
    confirm(c, 1000)
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(asked, 0)
  end)

  T.it("listens from his next cast on when the client failed as he took the pole", function()
    local c = login({ pole = false })
    local shown = c.env.UIParent.IsShown
    rawset(c.env.UIParent, "IsShown", function() error("no answer") end)
    c.ctl.equip[16] = POLE
    T.eq(pcall(c.fire, "PLAYER_EQUIPMENT_CHANGED", 16), false)
    rawset(c.env.UIParent, "IsShown", shown)
    c.ctl.channel = { "Fishing", 1000000, 1030000, FISHING }
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(says(c), "Casting")
    stop(c)
    confirm(c, 900)
    c.ctl.equip[16] = SWORD
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    T.eq(c.row.state, "closing")
    c.ctl.equip[16] = POLE -- which nobody tells
    c.ctl.channel = { "Fishing", 1000000, 1030000, FISHING }
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(says(c), "Casting", "also while the closing line still stands")
  end)

  T.it("counts a catch though the client then fails to say whether a row may show", function()
    local c = login({ pole = false })
    local shown = c.env.UIParent.IsShown
    rawset(c.env.UIParent, "IsShown", function() error("no answer") end)
    confirm(c, 1000)
    rawset(c.env.UIParent, "IsShown", shown)
    c.ns.bus:Emit("LIVING_FISHING", false)
    T.eq(says(c):match("^This trip: 1 home"), "This trip: 1 home")
  end)

  T.it("may be told to look before the login", function()
    local env = W.new()
    load(env).LineEars.Refresh()
  end)

  T.it("costs nothing without a pole", function()
    local c = login({ pole = false })
    T.eq(hears(c), ASLEEP)
    T.eq(timers(c), 0)
    c.ctl.equip[16] = POLE
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    T.eq(timers(c), 1)
    to(c, 1060)
    T.eq(timers(c), 1, "one look a second, by one timer")
    to(c, 1060.1)
    c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-short", FISHING)
    c.ctl.channel = { "Fishing", 1060000, 1060400, FISHING } -- a line that ends before the next look
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, FISHING)
    T.eq(until_(c, 1060.5), "1060.4 Cast")
    to(c, 1065)
    T.eq(timers(c), 1, "also when another had to come first")
    for _ = 1, 5 do c.fire("PLAYER_EQUIPMENT_CHANGED", 1) end
    T.eq(timers(c), 1, "and however much happens meanwhile")
    local item = c.ctl.items[POLE]
    for _, unknown in ipairs({ false, { instant = { POLE, "", "", "", 0, 2, SECRET } } }) do
      c.ctl.items[POLE] = unknown or nil
      to(c, c.ctl.clock + 1)
      T.eq(hears(c) == ASLEEP, false, "no answer now, and it was a pole before")
    end
    c.ctl.items[POLE], c.ctl.equip[16] = item, SWORD
    to(c, 1069)
    T.eq(hears(c), ASLEEP, "nobody told that he took another weapon")
    c.ctl.equip[16] = POLE
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    T.eq(hears(c) == ASLEEP, false)
    c.ctl.equip[16] = nil
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    T.eq(hears(c), ASLEEP)
    to(c, 1071)
    T.eq(timers(c), 0)
  end)
end)

T.describe("The fishing row when the client keeps things secret", function()
  T.it("knows its own line though the channel's spell and times are secret", function()
    local c = login()
    c.fire("UNIT_SPELLCAST_SENT", "player", SECRET, SECRET, FISHING)
    c.ctl.channel = { SECRET, SECRET, SECRET, SECRET }
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", SECRET, SECRET)
    T.eq(says(c), "Casting")
    T.eq(until_(c, 1020), "1001 " .. WAIT)
    c.ctl.channel = nil
    c.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", SECRET, SECRET)
    T.eq(until_(c, 1024), "1022 Cast")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("says nothing over a channel of which it can read neither the cast nor the spell", function()
    local c = login()
    c.ns.FISHING_CASTS[7620.5] = true -- the one that is secret here
    c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-1", 7620.5)
    c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-1", SECRET)
    c.ctl.channel = { "Fishing", SECRET, SECRET, SECRET }
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, SECRET)
    T.eq(says(c), "-", "for he may have a line out")
    T.eq(until_(c, 1009), "")
    stop(c)
    opens(c, BOBBER, true)
    T.eq(until_(c, 1030), "1010 Cast, 1020 -")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("reads the loot's sources only when they are plain", function()
    local c = login()
    cast(c)
    to(c, 1005)
    stop(c)
    SECRETS[MOB] = true -- so nobody may read that it is a mob
    c.ctl.api("IsFishingLoot", function() return SECRET end)
    c.ctl.loot = { slots = { REPLAY.slot(IDS.FISH, 1, MOB), REPLAY.slot(IDS.FISH, 1, SECRET), { sources = { nil, 1, BOBBER } } } }
    c.fire("LOOT_READY", SECRET)
    T.eq(until_(c, 1030), "")
    T.eq(says(c), WAIT)
    SECRETS[MOB] = nil
    T.eq(until_(c, 1035), "1031 Cast", "until somebody may")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("does without every function that the client may lack", function()
    local c = login({ before = function(made)
      for _, name in ipairs({ "UnitChannelInfo", "IsFishingLoot", "GetLootSourceInfo", "IsMounted", "IsSwimming", "IsPlayerMoving", "IsFalling", "UnitIsDeadOrGhost",
        "ERR_FISH_NOT_HOOKED", "ERR_FISH_ESCAPED", "ERR_INV_FULL" }) do made.env[name] = nil end
      made.env.C_Map = nil
    end })
    cast(c)
    to(c, 1005)
    c.fire("UI_ERROR_MESSAGE", 1)
    T.eq(says(c), WAIT)
    stop(c)
    opens(c, BOBBER)
    c.fire("LOOT_CLOSED")
    confirm(c, 1005)
    T.eq(c.row.lines[1], "Raw Brilliant Smallfish")
    T.deepEq(c.ctl.errors, {})
  end)
end)

-- The promise "it borrows nothing", for this file: every function of the client that it calls or names, each of which only reads. Frame
-- methods aside: it has one frame of its own, for events.
T.describe("Adapters/Line.lua", function()
  T.it("sent no row in any test above that said nothing new", function() T.deepEq(REPEATED, {}) end)

  T.it("calls nothing of the client but what only reads, and in no test above did it ask for more", function()
    local READS = {}
    for name in ([[GetInventoryItemID C_Item.GetItemInfoInstant UnitChannelInfo IsFishingLoot GetNumLootItems GetLootSourceInfo IsMounted
      IsSwimming IsPlayerMoving IsFalling UnitIsDeadOrGhost C_Map.GetBestMapForUnit ERR_FISH_NOT_HOOKED ERR_FISH_ESCAPED ERR_INV_FULL C_Timer.After]]):gmatch("%S+") do
      READS[name] = true
    end
    local LUA = { setmetatable = true, ipairs = true, type = true, pcall = true, math = true, table = true, CreateFrame = true }
    local file = assert(io.open("AzerothAquarium/Adapters/Line.lua"))
    local code = file:read("*a"):gsub("%-%-[^\n]*", "")
    file:close()
    local _, uses = code:gsub("Env%.call", "")
    local named = 0
    for name in code:gmatch('Env%.call%("([%w_.]+)"') do
      named = named + 1
      T.truthy(READS[name], name)
    end
    T.eq(named, uses, "each call names its function")
    T.truthy(named > 10)
    for name in code:gmatch('Env%.resolve%(([^)]*)%)') do T.truthy(READS[name:gsub('"', "")], name) end
    for name in pairs(ASKED) do T.truthy(LUA[name], name) end
  end)
end)
