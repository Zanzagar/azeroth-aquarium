-- The fishing row's state machine, Sim/Line (ns.Line): what the row says at any moment of a trip.
-- Implements docs/design/owner-forks.md#decided-line-home-2026-12-25, step 1 ("the words"). The states are the table in
-- docs/design/fishing-moment.md section 4, without its columns for the small tank and the key. The contract with the adapter
-- stands at the head of Sim/Line.lua: facts in the client's order, each with its line's number, some of them twice or never.
-- Evidence tier: stub-verified. Facts and catch results are made by hand from the documents; nobody has recorded a real
-- fishing window yet (P1, P14, P52).
local T = ...

-- Only the files it needs: it knows no client and no running game.
local ns = {}
for _, file in ipairs({ "Core/Util", "Sim/Resident", "Sim/Keeper", "Sim/Trip", "Sim/Line", "Data/Constants", "Data/KeeperPath" }) do
  assert(loadfile("AzerothAquarium/" .. file .. ".lua"))("AzerothAquarium", ns)
end
local Line = ns.Line

-- The time of the last fact that each line was told: nobody may tell or ask of an earlier one.
local toldAt = setmetatable({}, { __mode = "k" })

-- The row as one text: "[3] Cast", "(right) Right-click the bobber at the splash", two lines with " / " between them, "-" for none.
local function says(line, at)
  assert(at >= toldAt[line], "this test asks for a time before its last fact")
  local row = line:Row(at)
  if not row then return "-" end
  local before = row.cap and "[" .. row.cap .. "] " or row.mouse and "(" .. row.mouse .. ") " or ""
  return before .. table.concat(row.lines, " / ")
end

-- Tells a line what happened: { time, fact, its values }, ...
local function tell(line, ...)
  for _, fact in ipairs({ ... }) do
    assert(fact[1] >= (toldAt[line] or 0), "this test tells of a time before its last fact")
    line:Tell(fact[2], fact[1], fact[3], fact[4], fact[5])
    toldAt[line] = fact[1]
  end
  return line
end

-- A player at the water: a pole in the hand since 100, Fishing on key 3, the bobber taken with the mouse.
local function angler(...)
  return tell(tell(Line.new(), { 100, "button", { key = "3" } }, { 100, "reel", { mouse = true } }, { 100, "pole", true }), ...)
end

-- Checks what the row says at each time: { time, text }, ...
local function follow(line, ...)
  for _, step in ipairs({ ... }) do T.eq(says(line, step[1]), step[2], "at " .. step[1]) end
end

T.describe("The fishing row before a cast", function()
  T.it("says nothing without a pole in the hand", function()
    follow(tell(Line.new(), { 90, "button", { key = "3" } }), { 90, "-" }, { 100, "-" })
  end)

  T.it("names the key for 10 s once the pole is in the hand", function()
    follow(angler(), { 100, "[3] Cast" }, { 109.9, "[3] Cast" }, { 110, "-" })
    follow(tell(angler(), { 105, "pole", true }), { 110, "-" }) -- told twice: it came into the hand once
    follow(tell(angler(), { 105, "pole", false }), { 105, "-" })
    follow(tell(angler(), { 105, "pole", false }, { 120, "pole", true }), { 120, "[3] Cast" }, { 130, "-" })
  end)

  T.it("says nothing while nobody knows whether there is a pole, which breaks no line", function()
    local line = angler({ 102, "out", 1, 132 }, { 110, "pole", nil })
    follow(line, { 110, "-" }, { 140, "-" })
    follow(tell(line, { 111, "pole", true }), { 111, "(right) Right-click the bobber at the splash" })
    follow(tell(line, { 112, "pole", nil }, { 113, "pole", false }, { 114, "pole", true }), { 114, "[3] Cast" })
  end)

  T.it("has no cap while the key is unknown", function()
    follow(tell(angler(), { 101, "button", nil }), { 102, "Cast" })
  end)
end)

T.describe("The fishing row when Fishing is on no bar", function()
  T.it("says where it is, in place of Cast", function()
    local line = angler({ 101, "button", { none = true, book = "K" } })
    follow(line, { 101, "Fishing is in your Professions window / Press K and drag it to your bar" }, { 110, "-" })
    follow(tell(line, { 102, "button", { none = true } }), { 102, "Fishing is in your Professions window / Drag it to your bar" })
    follow(tell(line, { 103, "reel", nil }), { 103, "Cast" }) -- whoever has another fishing addon needs no button
  end)
end)

local CLICK, REEL = "(right) Right-click the bobber at the splash", "Reel in at the splash"
local RESTING = "Right-click the bobber at the splash" -- the same words, and nothing that says "press now"

T.describe("The fishing row over a cast", function()
  -- Section 4: "Casting, until the bobber has lain 1.0 s", "Waiting", "Ran out". The channel lasts 30 s
  -- (docs/research/fishing-ui-addons.md section 10).
  T.it("goes from Casting to the wait, and back to Cast when the line runs out", function()
    local line = angler({ 102, "cast", 1 }, { 102.3, "out", 1, 132.3 })
    follow(line, { 102.3, "Casting" }, { 103.2, "Casting" }, { 103.3, CLICK }, { 132.2, CLICK }, { 132.3, "[3] Cast" }, { 142.2, "[3] Cast" },
      { 142.3, "-" })
    follow(tell(line, { 131.8, "gone", 1 }), { 131.8, "[3] Cast" }, { 141.7, "[3] Cast" }, { 141.8, "-" }) -- half a second before its end it ran out too
    follow(angler({ 102.3, "out", 1, 132.3 }, { 131.7, "gone", 1 }), { 131.7, RESTING })
    follow(angler({ 102.3, "out", 1, 132.3 }, { 134, "gone", 1 }), { 142.2, "[3] Cast" }, { 142.3, "-" }) -- told late, it ended at its end
  end)

  T.it("shows Casting from the cast on, and forgets a cast that brings no line within 1.5 s", function()
    follow(angler({ 102, "cast", 1 }), { 102, "Casting" }, { 103.4, "Casting" }, { 103.5, "[3] Cast" }, { 109.9, "[3] Cast" }, { 110, "-" })
    follow(angler({ 120, "cast", 1 }), { 120, "Casting" }, { 121.5, "-" })
    follow(angler({ 102, "cast", 1 }, { 102.5, "cast", 1 }), { 103.5, "[3] Cast" }) -- told twice
    follow(angler({ 102, "cast", 1 }, { 102.5, "cast", 2 }), { 103.9, "Casting" }, { 104, "[3] Cast" }) -- another one
    follow(angler({ 102, "cast", 1 }, { 104, "out", 1 }), { 104, "Casting" }, { 105, CLICK }) -- late, but it is out
    follow(angler({ 102, "out", 1 }), { 102, "Casting" }, { 103, CLICK }) -- nobody told of the cast
    follow(angler({ 102, "out", 1 }, { 103, "cast", 1 }), { 103, CLICK })
  end)

  T.it("keeps the words without the cap when the line is reeled in, for 2 s at most without loot", function()
    local line = angler({ 102, "cast", 1 }, { 102.3, "out", 1, 132.3 }, { 115, "gone", 1 })
    follow(line, { 115, RESTING }, { 116.9, RESTING }, { 117, "[3] Cast" }, { 126.9, "[3] Cast" }, { 127, "-" })
    follow(tell(line, { 115.5, "gone", 1 }), { 116.9, RESTING }, { 117, "[3] Cast" }) -- told twice
  end)

  T.it("says how this player reels", function()
    local function out(...) return tell(angler({ 102, "out", 1, 132 }), ...) end
    follow(out({ 104, "reel", nil }), { 105, REEL }) -- beside another fishing addon nobody knows its key
    local key = { 104, "reel", { key = "F" } }
    follow(out(key), { 105, CLICK }) -- out of reach or not: unknown, and the mouse always works
    follow(out(key, { 104, "reach", true }), { 105, "[F] " .. REEL })
    follow(out(key, { 104, "reach", false }), { 105, "Turn to the bobber" })
    follow(out(key, { 104, "reach", true }, { 106, "reach", nil }), { 106, CLICK })
    follow(out({ 104, "reach", false }), { 105, CLICK }) -- the mouse needs no turning
    follow(out({ 104, "sound", false }), { 105, "(right) Right-click the bobber when the bobber dips" })
    follow(out({ 104, "sound", false }, { 104, "reel", nil }), { 105, "Reel in when the bobber dips" })
    follow(out({ 104, "sound", false }, { 106, "sound", true }), { 106, CLICK })
  end)

  T.it("knows of the next bobber only what is told after it went out", function()
    local line = angler({ 101, "reel", { key = "F" } }, { 102, "out", 1, 132 }, { 103, "reach", true }, { 115, "gone", 1 }, { 121, "cast", 2 },
      { 121.2, "out", 2, 151.2 })
    follow(line, { 123, CLICK })
  end)

  T.it("keeps the words that stood as the line went", function()
    local function key(...) return angler({ 101, "reel", { key = "F" } }, { 102, "out", 1, 132 }, { 103, "reach", true }, ...) end
    follow(key({ 110, "gone", 1 }, { 110, "reach", nil }, { 110.1, "reel", nil }, { 110.3, "sound", false }), { 110.3, REEL }, { 111.9, REEL })
    follow(key({ 104, "reach", false }, { 110, "gone", 1 }), { 110, REEL }) -- he had turned to it after all
  end)

  T.it("hands a sentence over in two halves as well", function()
    local line = angler({ 102, "out", 1, 132 })
    T.deepEq(line:Row(110), { state = "wait", lines = { RESTING }, halves = { "Right-click the bobber", "at the splash" }, mouse = "right" })
    T.deepEq(tell(line, { 110, "gone", 1 }):Row(110), { state = "reeled", lines = { RESTING }, halves = { "Right-click the bobber", "at the splash" } })
  end)

  T.it("is right again a second after the longest line, when nobody tells its end", function()
    follow(angler({ 102, "out", 1 }), { 131.9, CLICK }, { 132, "[3] Cast" }) -- end unknown: the game's 30 s
    follow(angler({ 102, "out", 1, 500 }), { 132.9, CLICK }, { 133, "[3] Cast" }) -- no line lasts so long
    follow(angler({ 102, "out", 1, 102.5 }), { 102.4, "Casting" }, { 102.5, "[3] Cast" }) -- nor "Casting" longer than the line
  end)
end)

T.describe("The fishing row when the player casts again while a line is out", function()
  local function again(...) return angler({ 102, "cast", 1 }, { 102.2, "out", 1, 132.2 }, { 110, "cast", 2 }, ...) end

  T.it("shows Casting, and then the new line", function()
    follow(again(), { 110, "Casting" }, { 111.4, "Casting" })
    local line = again({ 110.1, "gone", 1 })
    follow(line, { 110.1, "Casting" })
    follow(tell(line, { 110.3, "out", 2, 140.3 }), { 111.2, "Casting" }, { 111.3, CLICK }, { 140.2, CLICK }, { 140.3, "[3] Cast" })
    follow(again({ 110.3, "out", 2, 140.3 }), { 111.3, CLICK }, { 140.2, CLICK }) -- the end of the old one was never told
  end)

  T.it("names no key over the cast, though the interact key still reaches the old bobber", function()
    local line = angler({ 101, "reel", { key = "F" } }, { 102, "out", 1, 132 }, { 103, "reach", true })
    follow(line, { 110, "[F] " .. REEL })
    follow(tell(line, { 110, "cast", 2 }), { 110, "Casting" }, { 111.4, "Casting" }, { 111.5, "[F] " .. REEL }) -- if nothing comes of it
    follow(tell(line, { 110.2, "out", 2, 140.2 }), { 110.2, "Casting" }, { 111.2, CLICK })
  end)

  T.it("goes back to the old line when nothing came of the cast", function()
    follow(again(), { 111.5, CLICK }, { 132.1, CLICK }, { 132.2, "[3] Cast" })
    follow(again({ 115, "gone", 1 }), { 115, RESTING })
  end)

  T.it("hears nothing more of the old line once the new one is out", function()
    for _, late in ipairs({ { 111, "gone", 1 }, { 111, "out", 1, 160 }, { 111, "cast", 1 } }) do
      follow(again({ 110.3, "out", 2, 140.3 }, late), { 111.2, "Casting" }, { 111.3, CLICK }, { 140.2, CLICK }, { 140.3, "[3] Cast" })
    end
  end)

  T.it("ends the new line as soon as its own end is told", function()
    follow(again({ 110.3, "out", 2, 140.3 }, { 110.6, "gone", 1 }, { 110.8, "gone", 2 }), { 110.8, RESTING }, { 112.8, "[3] Cast" })
  end)

  T.it("takes a line told twice for one, with its first time", function()
    follow(angler({ 102, "out", 1, 132 }, { 102.5, "out", 1, 132.5 }), { 103, CLICK }, { 132, "[3] Cast" })
    follow(angler({ 102, "out", 1, 132 }, { 110, "gone", 1 }, { 110.2, "out", 1, 132 }), { 110.3, RESTING }, { 112, "[3] Cast" })
  end)
end)

local FULL = "Inventory is full. / Make room, then take the fish"

T.describe("The fishing row over the loot", function()
  local function reeled(...) return angler({ 102, "cast", 1 }, { 102, "out", 1, 132 }, { 110, "gone", 1 }, ...) end

  T.it("keeps the words, without the cap, until a moment after the loot closed", function()
    local line = reeled({ 110.2, "loot", 1 })
    follow(line, { 110.2, RESTING }, { 125, RESTING })
    follow(tell(line, { 125, "closed", 1 }), { 125, RESTING }, { 125.9, RESTING }, { 126, "[3] Cast" }, { 135.9, "[3] Cast" }, { 136, "-" })
  end)

  T.it("opens for a line that had run out, or whose end is told later or never", function()
    follow(angler({ 102, "out", 1, 132 }, { 132, "gone", 1 }, { 133, "loot", 1 }), { 133, RESTING }, { 150, RESTING })
    follow(angler({ 102, "out", 1, 132 }, { 110, "loot", 1 }, { 110.1, "gone", 1 }), { 110.1, RESTING }, { 125, RESTING })
    follow(angler({ 102, "out", 1, 132 }, { 110, "loot", 1 }, { 110.5, "closed", 1 }, { 110.6, "gone", 1 }), { 111.4, RESTING }, { 111.5, "[3] Cast" })
  end)

  T.it("changes nothing when it is told twice", function()
    local line = reeled({ 110.2, "loot", 1 }, { 110.5, "closed", 1 }, { 110.7, "loot", 1 }, { 110.8, "closed", 1 }) -- LOOT_READY can come twice
    follow(line, { 111.4, RESTING }, { 111.5, "[3] Cast" })
  end)

  T.it("is over at once when no receipt will come", function()
    follow(reeled({ 110.2, "loot", 1 }, { 111, "closed", 1 }, { 111.5, "noReceipt", 1 }), { 111.5, "[3] Cast" }, { 121.4, "[3] Cast" }, { 121.5, "-" })
    follow(reeled({ 110.2, "loot", 1 }, { 111, "closed", 1 }, { 114, "noReceipt", 1 }), { 121.9, "[3] Cast" }, { 122, "-" }) -- it was over
    follow(reeled({ 110.2, "loot", 1 }, { 114, "noReceipt", 1 }), { 114, "[3] Cast" }) -- nobody told that it closed
    follow(reeled({ 110.2, "loot", 1 }, { 114, "noReceipt", 1 }, { 115, "closed", 1 }), { 115, "[3] Cast" }) -- or only later
    follow(reeled({ 110.2, "miss", 1, "early" }, { 118, "noReceipt", 1 }), { 123.1, "[3] Cast" }, { 123.2, "-" }) -- "Cast" stands its 10 s, no longer
  end)

  T.it("says that the bags are full while that loot is open", function()
    local line = reeled({ 110.2, "loot", 1 }, { 110.3, "full", 1, "Inventar voll." }, { 110.4, "loot", 1 })
    follow(line, { 110.4, "Inventar voll. / Make room, then take the fish" }, { 170.1, "Inventar voll. / Make room, then take the fish" })
    follow(tell(line, { 130, "closed", 1 }), { 130, RESTING }, { 131, "[3] Cast" })
    follow(reeled({ 110.2, "loot", 1 }, { 110.3, "full", 1 }), { 110.3, FULL }) -- the client's words cannot be read
    follow(reeled({ 110.3, "full", 1 }), { 110.3, FULL }, { 120, FULL }) -- nobody told of the loot
    follow(reeled({ 110.2, "loot", 1 }, { 110.3, "closed", 1 }, { 110.4, "full", 1 }), { 110.4, RESTING }, { 111.3, "[3] Cast" }) -- told again
    follow(reeled({ 110.2, "loot", 1 }, { 110.3, "closed", 1 }, { 112, "full", 1 }), { 112, "[3] Cast" })
  end)

  T.it("waits a minute at most for its closing", function()
    local line = reeled({ 110, "loot", 1 }, { 110.3, "full", 1 })
    follow(line, { 169.9, FULL }, { 170, "[3] Cast" }, { 180, "-" })
  end)

  T.it("shows a cast into it, and goes on when nothing came of the cast", function()
    local function cast(...) return reeled({ 110.2, "loot", 1 }, { 112, "cast", 2 }, ...) end
    follow(cast(), { 112, "Casting" }, { 113.4, "Casting" }, { 113.5, RESTING })
    follow(cast({ 112.1, "closed", 1 }), { 112.2, "Casting" }, { 113.4, "Casting" }, { 113.5, "[3] Cast" })
    follow(cast({ 112.3, "out", 2, 142.3 }, { 112.4, "closed", 1 }), { 112.4, "Casting" }, { 113.3, CLICK }, { 142.2, CLICK })
  end)

  T.it("changes nothing once a newer line is out", function()
    for _, late in ipairs({ "loot", "closed", "full", "noReceipt" }) do
      local line = reeled({ 111, "cast", 2 }, { 111.2, "out", 2, 141.2 }, { 113, late, 1 })
      follow(line, { 113, CLICK }, { 141.1, CLICK }, { 141.2, "[3] Cast" })
    end
  end)

  T.it("shows that a line was out of which nobody told", function()
    for _, before in ipairs({ { 111, "gone", 1 }, { 110.2, "loot", 1 } }) do
      local line = reeled(before, { 112, "cast", 2 }, { 125, "loot", 2 })
      follow(line, { 125, RESTING }, { 140, RESTING })
      follow(tell(line, { 141, "closed", 1 }), { 160, RESTING }) -- that was the last one's
      follow(tell(line, { 160, "closed", 2 }), { 160.9, RESTING }, { 161, "[3] Cast" })
    end
    follow(reeled({ 112, "cast", 2 }, { 112.5, "loot", 2 }), { 112.5, RESTING }) -- at once, so its cast waits for no line
    follow(angler({ 102, "cast", 1 }, { 110, "closed", 1 }), { 110, RESTING }, { 111, "[3] Cast" }) -- nor of its loot
  end)

  T.it("takes the end alone of such a line for no news", function()
    follow(reeled({ 118, "cast", 2 }, { 119, "gone", 2 }), { 119, "[3] Cast" }, { 124, "-" }) -- but nobody casts any more
    follow(reeled({ 118, "cast", 2 }, { 119, "gone", 1 }), { 119, "Casting" })
  end)

  T.it("keeps the words that stood as the line went", function()
    local line = angler({ 101, "reel", { key = "F" } }, { 102, "out", 1, 132 }, { 103, "reach", true }, { 110, "gone", 1 }, { 110, "reach", nil },
      { 110.1, "reel", nil }, { 110.2, "loot", 1 }, { 110.3, "sound", false })
    follow(line, { 110.3, REEL }, { 120, REEL })
  end)
end)

T.describe("The fishing row for a miss", function()
  local EARLY, AWAY = "That was early. Wait for the splash.", "It got away. / More fishing skill helps."
  local function out(...) return angler({ 102, "cast", 1 }, { 102.2, "out", 1, 132.2 }, ...) end

  T.it("says which it was for 3 s, before or after the line's end, or without it", function()
    for kind, text in pairs({ early = EARLY, escaped = AWAY }) do
      for _, facts in ipairs({ { { 110, "gone", 1 }, { 110.1, "miss", 1, kind } }, { { 110.1, "miss", 1, kind }, { 110.2, "gone", 1 } },
        { { 110.1, "miss", 1, kind } } }) do
        follow(out(unpack(facts)), { 110.2, text }, { 113, text }, { 113.1, "[3] Cast" }, { 123, "[3] Cast" }, { 123.1, "-" })
      end
    end
    T.deepEq(out({ 110, "miss", 1, "early" }):Row(111), { state = "early", lines = { EARLY }, halves = { "That was early.", "Wait for the splash." } })
    T.deepEq(out({ 110, "miss", 1, "escaped" }):Row(111), { state = "escaped", lines = { "It got away.", "More fishing skill helps." } })
  end)

  T.it("goes when the next line is out, not at the cast", function()
    local line = out({ 110, "miss", 1, "early" }, { 110.5, "cast", 2 })
    follow(line, { 111, EARLY }, { 113, "[3] Cast" })
    follow(tell(line, { 111, "out", 2, 141 }), { 111, "Casting" }, { 112, CLICK })
  end)

  T.it("shows that a line was out of which nobody told", function()
    follow(out({ 110, "miss", 1, "early" }, { 111, "cast", 2 }, { 111.5, "miss", 2, "escaped" }), { 111.5, AWAY }, { 114.4, AWAY }, { 114.5, "[3] Cast" })
  end)

  T.it("changes nothing when it is told twice, or once a newer line is out", function()
    follow(out({ 110, "miss", 1, "early" }, { 112, "miss", 1, "early" }), { 112.9, EARLY }, { 113, "[3] Cast" })
    follow(out({ 110, "gone", 1 }, { 111, "cast", 2 }, { 111.2, "out", 2, 141.2 }, { 113, "miss", 1, "early" }), { 113, CLICK }, { 141.1, CLICK })
  end)

  T.it("is none without a pole, nor when it was taken off meanwhile", function()
    follow(out({ 110, "miss", 1, "early" }, { 111, "pole", false }, { 112, "pole", true }), { 112, "[3] Cast" })
    follow(out({ 109, "pole", false }, { 110, "miss", 1, "early" }, { 110.5, "pole", true }), { 110.5, "[3] Cast" })
  end)

  T.it("names the skill only the first time on a trip", function()
    local line = out({ 110, "miss", 1, "escaped" })
    follow(line, { 110, AWAY }, { 112.9, AWAY })
    follow(tell(line, { 120, "out", 2, 150 }, { 130, "miss", 2, "escaped" }), { 130, "It got away." })
    follow(out({ 110, "miss", 1, "early" }, { 120, "out", 2, 150 }, { 130, "miss", 2, "escaped" }), { 130, AWAY })
  end)

  T.it("says nothing of a miss once there was loot", function() -- a second click on the bobber
    follow(out({ 110, "loot", 1 }, { 110.1, "miss", 1, "early" }), { 110.1, RESTING })
    follow(out({ 110, "loot", 1 }, { 110.1, "closed", 1 }, { 110.2, "miss", 1, "early" }), { 110.2, RESTING }, { 111.1, "[3] Cast" })
    for _, fact in ipairs({ "loot", "closed" }) do
      follow(out({ 110, "miss", 1, "early" }, { 110.1, fact, 1 }), { 110.1, RESTING })
    end
  end)
end)

-- Catch results (docs/design/living-barrel.md section 2): an ordinary Common repeat, put back, unless `change` says otherwise.
local units = 0
local function caught(change)
  units = units + 1
  local result = { kind = "fish", n = units, item = 6291, caught = 6291, name = "Raw Brilliant Smallfish", grade = 3, q = 1,
    lunker = false, action = "restock", reason = "repeat", firsts = { species = false, grade = false, sheen = false },
    firstLive = false, paidSpecies = false, glimmer = 4, xp = 4, levels = {}, bloated = false }
  for k, v in pairs(change or {}) do result[k] = v end
  return result
end
local function kept(change)
  local result = caught({ action = "display", reason = "slot", glimmer = 3, xp = 3 })
  for k, v in pairs(change or {}) do result[k] = v end
  return result
end
local function skull() -- no fish: it has no grade and no quality of ours
  units = units + 1
  return { kind = "junk", n = units, item = 6301, caught = 6301, name = "Old Teamster's Skull", lunker = false, action = "log",
    firsts = { species = false, grade = false, sheen = false }, firstLive = false, paidSpecies = false, glimmer = 1, xp = 3, levels = {} }
end
-- The fact of one unit: when, of which line, and what came of it.
local function unit(at, n, result) return { at, "catch", n, result, result.name } end

local FISH = "Raw Brilliant Smallfish"
local ROW, HOME = FISH .. " / Sound · Restocked, +4 Glimmer", FISH .. " / Sound · Joined the tank"

T.describe("The fishing row for a catch", function()
  -- One fish, taken in the usual order: the receipt comes just after the loot closed.
  local function closed(...)
    return angler({ 102, "cast", 1 }, { 102.3, "out", 1, 132.3 }, { 110, "gone", 1 }, { 110.2, "loot", 1 }, { 110.3, "closed", 1 }, ...)
  end
  local function took(result, ...) return closed(unit(110.4, 1, result), ...) end
  local function words(result) return took(result):Row(111).lines[2] end

  T.it("names it for 3 s, or until the next line is out", function()
    local line = took(caught())
    follow(line, { 110.4, ROW }, { 113.3, ROW }, { 113.4, "[3] Cast" }, { 123.3, "[3] Cast" }, { 123.4, "-" })
    follow(tell(line, { 111, "cast", 2 }), { 112, ROW })
    follow(tell(line, { 111.4, "out", 2, 141.4 }), { 111.4, "Casting" }, { 112.4, CLICK })
  end)

  T.it("says what became of a fish as the trip panel does", function()
    local fates = {
      [caught()] = "Restocked", [kept()] = "Joined the tank", [kept({ action = "reserve", reason = "all" })] = "To the Reserve",
      [caught({ reason = "full", wanted = "grade", grade = 4 })] = "No room: restocked",
    }
    for result, fate in pairs(fates) do
      local trip = ns.Trip.new()
      trip:Add(result)
      T.eq(trip:Rows()[1].note, fate, "the panel")
      local parts = took(result):Row(111).parts
      T.eq(parts[2].kind .. " " .. parts[2].text, "fate " .. fate, "the row")
    end
  end)

  T.it("puts the word of a special catch first, the best one alone, as the trip panel has it", function()
    local function first(name) return { species = name == "species", grade = name == "grade", sheen = name == "sheen" } end
    local page = { id = "elwynn", from = 0, to = 1 }
    T.eq(words(kept({ firsts = first("species"), firstLive = true, page = page, q = 3 })), "New species · Sound · Joined the tank")
    T.eq(words(kept({ firstLive = true, page = page })), "First for the Living Barrel · Sound · Joined the tank")
    T.eq(words(kept({ page = page, q = 4, lunker = true, grade = 7 })), "First star · Lunker · Joined the tank")
    T.eq(words(kept({ page = { id = "elwynn", from = 1, to = 2 }, grade = 4 })), "Second star · Hefty · Joined the tank")
    T.eq(words(kept({ page = { id = "elwynn", from = 2, to = 3 }, grade = 4 })), "Third star · Hefty · Joined the tank")
    T.eq(words(kept({ page = { id = "elwynn", from = 2, to = 2 }, grade = 4 })), "Hefty · Joined the tank")
    T.eq(words(kept({ q = 4, lunker = true, grade = 7 })), "Lunker · Joined the tank", "never twice")
    T.eq(words(kept({ q = 3, grade = 6 })), "Rare · Colossal · Joined the tank")
    T.eq(words(kept({ q = 5, sheen = "Ghost", grade = 6 })), "Legendary · Colossal · Joined the tank")
    T.eq(words(kept({ q = 2 })), "Sound · Joined the tank", "an Uncommon one has no word")
    T.eq(words(caught({ q = 3, reason = "full", wanted = "rare", glimmer = 12345 })), "Rare · Sound · No room: restocked, +12345 Glimmer")
    T.eq(words(caught({ glimmer = 0 })), "Sound · Restocked")
    for _, special in ipairs({ { firsts = first("species") }, { firstLive = true }, { q = 4, lunker = true, grade = 7 }, { q = 3 }, { q = 4 },
      { q = 5 } }) do
      local result, trip = kept(special), ns.Trip.new()
      trip:Add(result)
      local part = took(result):Row(111).parts[1]
      T.eq(part.kind .. " " .. part.text, "special " .. trip:Rows()[1].note)
    end
  end)

  T.it("hands over the picture, the quality and the second line in its parts", function()
    T.deepEq(took(caught({ caught = 6643, item = 6291, name = "Bloated Brilliant Smallfish", q = 3 })):Row(111), {
      state = "catch", lines = { "Bloated Brilliant Smallfish", "Rare · Sound · Restocked, +4 Glimmer" }, item = 6643, q = 3,
      parts = { { kind = "special", text = "Rare" }, { kind = "grade", text = "Sound" }, { kind = "fate", text = "Restocked" },
        { kind = "glimmer", text = "+4 Glimmer" } } })
    T.eq(Line.Join({ { kind = "special", text = "Rare" }, { kind = "fate", text = "Restocked" }, { kind = "more", text = "and 1 more" } }),
      "Rare · Restocked · and 1 more")
  end)

  T.it("names a find that is no fish, and no more", function()
    T.deepEq(took(skull()):Row(111), { state = "catch", lines = { "Old Teamster's Skull" }, item = 6301 })
  end)

  T.it("goes by the name it is told, and has no row without one", function()
    follow(closed({ 110.4, "catch", 1, caught(), "Item 6291" }), { 111, "Item 6291 / Sound · Restocked, +4 Glimmer" })
    follow(closed({ 110.4, "catch", 1, caught() }), { 110.4, RESTING }, { 111.3, "[3] Cast" })
    follow(closed({ 110.4, "catch", 1, caught(), "" }), { 111.3, "[3] Cast" })
    for _, order in ipairs({ { { 110.4, "catch", 1, caught() }, unit(110.5, 1, kept()) }, { unit(110.4, 1, kept()), { 110.5, "catch", 1, caught() } } }) do
      follow(closed(unpack(order)), { 111, HOME .. " · and 1 more" }) -- but it is one more
    end
    -- And it ends the word of a miss.
    follow(angler({ 102, "out", 1, 132 }, { 110, "miss", 1, "early" }, { 110.1, "catch", 1, caught() }), { 110.1, RESTING })
  end)

  T.it("makes one row of one line, with the best one's words", function()
    local rare = kept({ q = 3, name = "Raw Longjaw Mud Snapper", item = 6289, caught = 6289 })
    local line = took(caught(), unit(110.5, 1, rare), unit(110.6, 1, skull()))
    follow(line, { 110.6, "Raw Longjaw Mud Snapper / Rare · Sound · Joined the tank · and 2 more" },
      { 113.5, "Raw Longjaw Mud Snapper / Rare · Sound · Joined the tank · and 2 more" }, { 113.6, "[3] Cast" })
    T.eq(line:Row(111).item .. " " .. line:Row(111).q, "6289 3")
    follow(took(skull(), unit(110.5, 1, skull())), { 111, "Old Teamster's Skull / and 1 more" })
    follow(took(skull(), unit(110.5, 1, caught())), { 111, ROW .. " · and 1 more" })
    follow(took(caught(), unit(110.5, 1, caught({ name = "Another" }))), { 111, ROW .. " · and 1 more" }) -- of two alike the first
    -- Better: a new species before a star before a Lunker before a rare one, then the quality, then the grade.
    local ranked = { kept({ firsts = { species = true } }), kept({ firstLive = true }), kept({ page = { id = "elwynn", from = 0, to = 1 } }),
      kept({ lunker = true, q = 4, grade = 7 }), kept({ q = 5, grade = 6 }), kept({ q = 3, grade = 6 }), kept({ q = 3 }), kept({ q = 2 }),
      kept({ grade = 6 }), kept(), skull() }
    for i, result in ipairs(ranked) do if result.kind == "fish" then result.name = "Fish " .. i end end
    for i = 1, #ranked - 1 do
      local function best(a, b) return took(ranked[a], unit(110.5, 1, ranked[b])):Row(111).lines[1] end
      T.eq(best(i, i + 1), "Fish " .. i)
      T.eq(best(i + 1, i), "Fish " .. i, "whichever came first")
    end
  end)

  T.it("counts a unit once, however often it is told", function()
    local result = caught()
    follow(took(result, unit(112, 1, result)), { 113.3, ROW }, { 113.4, "[3] Cast" })
  end)

  T.it("joins a unit that is taken later from the same loot", function() -- a loot window that he empties by hand
    local line = angler({ 102, "out", 1, 132 }, { 110, "gone", 1 }, { 110.2, "loot", 1 }, unit(112, 1, caught()))
    follow(line, { 114.9, ROW }, { 115, RESTING })
    follow(tell(line, { 120, "closed", 1 }, unit(120.1, 1, skull())), { 120.1, ROW .. " · and 1 more" }, { 123.1, "[3] Cast" })
    follow(tell(line, unit(130, 1, skull())), { 130, ROW .. " · and 2 more" }, { 133, "[3] Cast" }) -- however late
  end)

  T.it("shows that there was room for it", function()
    local line = angler({ 102, "out", 1, 132 }, { 110, "loot", 1 }, { 110.2, "full", 1 }, unit(115, 1, caught()))
    follow(line, { 118, RESTING }, { 169.9, RESTING })
    follow(tell(line, { 119, "full", 1 }), { 119, RESTING }) -- told twice, as far as anybody knows
    follow(angler({ 102, "out", 1, 132 }, { 110, "loot", 1 }, unit(110.1, 1, caught()), { 110.2, "full", 1 }), { 113.1, FULL }) -- not for the next one
  end)

  T.it("shows that its loot is open, though nobody told that it opened", function()
    local line = angler({ 102, "out", 1, 132 }, { 110, "gone", 1 }, unit(110.3, 1, caught()))
    follow(line, { 113.2, ROW }, { 113.3, RESTING }, { 170.2, RESTING }, { 170.3, "[3] Cast" }) -- there may be more in it
    follow(tell(line, { 110.5, "full", 1 }), { 113.2, ROW }, { 113.3, FULL }, { 170.2, FULL }, { 170.3, "[3] Cast" })
    follow(tell(line, { 130, "closed", 1 }), { 130, RESTING }, { 131, "[3] Cast" })
  end)

  T.it("comes with the loot, after it, and without a word of it", function()
    local out, gone, loot, shut = { 102, "out", 1, 132 }, { 110, "gone", 1 }, { 110.2, "loot", 1 }, { 110.4, "closed", 1 }
    local fish = unit(110.3, 1, caught())
    for _, facts in ipairs({ { out, gone, loot, fish, shut }, { out, loot, fish, shut }, { out, gone, fish, shut }, { out, fish, shut },
      { fish, shut }, { { 102, "cast", 1 }, fish, shut }, { out, gone, loot, { 110.25, "closed", 1 }, fish }, { out, gone, { 110.25, "closed", 1 }, fish },
      { out, fish, { 110.4, "gone", 1 }, { 110.5, "loot", 1 }, { 110.6, "closed", 1 } } }) do
      follow(angler(unpack(facts)), { 113.2, ROW }, { 113.3, "[3] Cast" }, { 123.2, "[3] Cast" }, { 123.3, "-" })
    end
  end)

  T.it("beats a miss, whichever comes first", function() -- a second click on the bobber
    follow(closed({ 110.35, "miss", 1, "early" }, unit(110.4, 1, caught())), { 111, ROW }, { 113.4, "[3] Cast" })
    follow(took(caught(), { 110.5, "miss", 1, "early" }), { 111, ROW })
    follow(angler({ 102, "out", 1, 132 }, unit(110.4, 1, caught()), { 110.5, "miss", 1, "early" }), { 111, ROW })
    follow(angler({ 102, "out", 1, 132 }, { 110.3, "miss", 1, "early" }, unit(110.4, 1, caught())), { 111, ROW })
  end)

  T.it("comes late too, while no newer line is out", function()
    local line = closed()
    follow(line, { 113.4, "[3] Cast" })
    follow(tell(line, unit(113.5, 1, caught())), { 113.5, ROW }, { 116.4, ROW }, { 116.5, "[3] Cast" })
    follow(closed({ 111, "cast", 2 }, unit(111.1, 1, caught())), { 111.1, ROW }, { 113, ROW })
  end)

  T.it("has no row once a newer line is out, nor when that one ends", function()
    local line = closed({ 111, "cast", 2 }, { 111.4, "out", 2, 141.4 }, unit(111.5, 1, caught()))
    follow(line, { 111.5, "Casting" }, { 112.4, CLICK }, { 114, CLICK })
    follow(tell(line, { 115, "gone", 2 }), { 115, RESTING }, { 117, "[3] Cast" })
    follow(tell(line, { 115.2, "loot", 2 }, unit(115.3, 2, kept({ name = "Second fish" }))),
      { 115.3, "Second fish / Sound · Joined the tank" }) -- and alone: the late one is not its "1 more"
    follow(tell(line, unit(115.4, 1, kept({ q = 5 }))), { 115.4, "Second fish / Sound · Joined the tank" })
  end)

  T.it("shows that a line was out of which nobody told", function()
    local line = took(kept(), { 111, "cast", 2 }, unit(111.3, 2, caught()))
    follow(line, { 111.3, ROW }, { 114.2, ROW }, { 114.3, RESTING })
    follow(tell(line, { 111.4, "closed", 2 }), { 114.2, ROW }, { 114.3, "[3] Cast" })
  end)

  T.it("has no row when nobody knows of which line it is", function()
    follow(closed(unit(110.4, nil, caught())), { 110.4, RESTING }, { 111.3, "[3] Cast" })
  end)

  T.it("is not to be seen while nobody knows whether there is a pole", function()
    local line = took(caught(), { 111, "pole", nil }, unit(111.5, 1, kept({ name = "Better fish", q = 3 })))
    follow(line, { 111.5, "-" }, { 113, "-" })
    follow(tell(line, { 113, "pole", true }), { 114.4, "Better fish / Rare · Sound · Joined the tank · and 1 more" }, { 114.5, "[3] Cast" })
    follow(angler({ 102, "out", 1, 132 }, { 110, "pole", nil }, { 111, "miss", 1, "early" }, { 112, "pole", true }),
      { 113.9, "That was early. Wait for the splash." }, { 114, "[3] Cast" })
  end)

  T.it("goes with the pole", function()
    follow(took(caught(), { 111, "pole", false }, { 112, "pole", true }), { 112, "This trip: 1 restocked / +4 Glimmer" }, { 115, "[3] Cast" })
    follow(closed({ 110.35, "pole", false }, unit(110.4, 1, caught()), { 111, "pole", true }), { 115, "[3] Cast" })
  end)
end)

T.describe("The fishing row where it is hidden", function()
  T.it("goes at once, and time goes on meanwhile", function()
    local line = angler({ 102, "out", 1, 132 }, { 105, "hidden", "fight" })
    follow(line, { 105, "-" }, { 110, "-" })
    follow(tell(line, { 110, "hidden", nil }), { 110, CLICK }, { 131.9, CLICK }) -- still out
    line = angler({ 102, "out", 1, 132 }, { 110, "closed", 1 }, unit(110.1, 1, caught()), { 111, "hidden", "fight" }, { 112, "hidden", nil })
    follow(line, { 112, ROW }, { 113.1, "[3] Cast" })
    line = angler({ 102, "out", 1, 132 }, { 110, "hidden", "instance" }, { 111, "closed", 1 }, unit(111.1, 1, caught()), { 114.1, "hidden", nil })
    follow(line, { 114.1, "[3] Cast" }, { 124, "[3] Cast" }, { 124.1, "-" }) -- what ended does not come back
  end)

  T.it("names the key for 10 s from when it may show again", function()
    follow(angler({ 105, "hidden", "watch" }, { 150, "hidden", nil }), { 150, "[3] Cast" }, { 159.9, "[3] Cast" }, { 160, "-" })
    follow(angler({ 105, "hidden", "fight" }, { 106, "hidden", "restriction" }, { 107, "hidden", nil }, { 108, "hidden", nil }),
      { 116.9, "[3] Cast" }, { 117, "-" })
  end)

  T.it("goes on with a line that was out before a /reload", function()
    local line = tell(Line.new(), { 90, "hidden", "loading" }, { 90, "out", 1, 120 }, { 100, "pole", true }, { 100, "hidden", nil })
    follow(line, { 100, REEL }, { 119.9, REEL }, { 120, "Cast" })
    line = tell(Line.new(), { 90, "hidden", "loading" }, { 90, "out", 1, 120 }, { 100, "pole", true }, { 100, "hidden", nil }, { 101, "gone", 1 },
      { 101.2, "loot", 1 }, { 101.3, "closed", 1 }, unit(101.4, 1, kept()))
    follow(line, { 104.3, HOME }, { 104.4, "Cast" }) -- and he has not stopped
  end)
end)

T.describe("The fishing row of a player who rides, swims or runs", function()
  T.it("shows nothing that waits for a press, and the key again when he stands", function()
    for _, how in ipairs({ "mounted", "swimming", "running" }) do
      follow(angler({ 102, "busy", how }), { 102, "-" })
      follow(angler({ 102, "cast", 1 }, { 102.1, "busy", how }), { 102.2, "-" })
      follow(angler({ 102, "busy", how }, { 130, "busy", nil }, { 131, "busy", nil }), { 131, "[3] Cast" }, { 139.9, "[3] Cast" }, { 140, "-" })
      follow(angler({ 102, "out", 1, 132 }, { 110, "loot", 1 }, { 110.1, "busy", how }), { 110.1, "-" })
    end
  end)

  T.it("lets a catch and a miss finish their seconds", function()
    follow(angler({ 102, "out", 1, 132 }, { 110, "gone", 1 }, unit(110.1, 1, caught()), { 111, "busy", "running" }), { 113, ROW }, { 113.1, "-" })
    follow(angler({ 102, "out", 1, 132 }, { 110, "miss", 1, "early" }, { 111, "busy", "running" }), { 112.9, "That was early. Wait for the splash." },
      { 113, "-" })
  end)
end)

-- What breaks a line: { it begins, it is over }.
local BREAKS = {
  pole = { { "pole", false }, { "pole", true } }, mounted = { { "busy", "mounted" }, { "busy", nil } },
  swimming = { { "busy", "swimming" }, { "busy", nil } }, running = { { "busy", "running" }, { "busy", nil } },
  loading = { { "hidden", "loading" }, { "hidden", nil } },
}
local CAST, OUT, GONE = { 102, "cast", 1 }, { 102.2, "out", 1, 132.2 }, { 110, "gone", 1 }
local LOOT, SHUT = { 110.1, "loot", 1 }, { 110.2, "closed", 1 }

T.describe("The fishing row after what breaks a line", function()
  -- The line after `facts`, with a break from `at` to half a second later.
  local function broken(name, at, ...)
    local begins, ends = unpack(BREAKS[name])
    return tell(angler(...), { at, begins[1], begins[2] }, { at + 0.5, ends[1], ends[2] })
  end

  T.it("does not call a line reeled in that broke", function()
    for name in pairs(BREAKS) do
      local line = broken(name, 105, CAST, OUT)
      follow(line, { 105.5, "[3] Cast" }, { 115.4, "[3] Cast" }, { 115.5, "-" })
      follow(tell(line, { 105.6, "gone", 1 }), { 105.6, "[3] Cast" }, { 115.5, "-" }) -- its end, told late
      follow(broken(name, 110.1, CAST, OUT, GONE), { 110.6, "[3] Cast" }) -- or in time: then nobody waits for its loot
      follow(broken(name, 140, CAST, OUT), { 140.5, "[3] Cast" }) -- it had run out long ago
    end
  end)

  -- What breaks a line and is none of the facts above: a jump, another spell, a mob's loot (docs/research/fishing-ui-addons.md section 10).
  T.it("does not call a line reeled in of which it is told that it broke", function()
    local BROKE = { 110, "broke", 1 }
    follow(angler(CAST, OUT, GONE, BROKE), { 110, "[3] Cast" }, { 119.9, "[3] Cast" }, { 120, "-" })
    follow(angler(CAST, OUT, GONE, { 111, "broke", 1 }), { 111, "[3] Cast" }, { 121, "-" }) -- told late, and then twice
    follow(angler(CAST, OUT, GONE, BROKE, { 111, "broke", 1 }), { 111, "[3] Cast" }, { 120, "-" })
    follow(angler(CAST, OUT, BROKE), { 110, "[3] Cast" }, { 120, "-" }) -- nobody told that it was gone
    follow(angler(CAST, OUT, GONE, BROKE, LOOT), { 110.1, RESTING }, { 130, RESTING }) -- its loot opens after all
    follow(angler(CAST, OUT, GONE, LOOT, { 110.1, "broke", 1 }), { 110.1, RESTING }, { 130, RESTING })
    follow(angler(CAST, OUT, GONE, LOOT, SHUT, unit(110.3, 1, caught()), { 110.4, "broke", 1 }), { 113.2, ROW }, { 113.3, "[3] Cast" })
    follow(angler(CAST, OUT, GONE, BROKE, { 110.1, "miss", 1, "early" }), { 110.1, "That was early. Wait for the splash." }) -- a miss was one
    follow(angler(CAST, OUT, GONE, { 110.5, "cast", 2 }, { 110.6, "out", 2, 140.6 }, { 110.7, "broke", 1 }), { 111.6, CLICK }) -- of the last one
    follow(angler(CAST, OUT, GONE, { 110.6, "out", 2, 140.6 }, { 120, "gone", 2 }, { 120.1, "broke", 1 }), { 120.1, RESTING })
    follow(angler(CAST, OUT, { 132.5, "broke", 1 }), { 142.1, "[3] Cast" }, { 142.2, "-" }) -- it had run out before
  end)

  T.it("knows of no line that a cast from before it may still bring", function()
    for name in pairs(BREAKS) do
      local line = broken(name, 102.1, CAST)
      follow(line, { 102.6, "[3] Cast" })
      follow(tell(line, { 102.7, "out", 1, 132.7 }), { 102.7, "[3] Cast" }, { 104, "[3] Cast" })
      follow(tell(line, { 103, "cast", 1 }), { 103, "[3] Cast" }) -- told twice
      follow(tell(line, { 104, "cast", 2 }, { 104.2, "out", 2, 134.2 }), { 104.2, "Casting" }, { 105.2, CLICK }, { 134.1, CLICK }) -- the next one is out
      follow(tell(broken(name, 102.1, CAST), { 110, "loot", 1 }), { 110, RESTING }) -- but there was one, if its loot opens
      -- The same while the last line's receipt is on its way: that one still has its row.
      line = broken(name, 110.5, OUT, GONE, LOOT, SHUT, { 110.4, "cast", 2 })
      follow(tell(line, unit(111.1, 1, caught())), { 111.1, ROW })
    end
  end)

  T.it("leaves the loot open", function()
    for name in pairs(BREAKS) do
      local line = broken(name, 110.15, OUT, GONE, LOOT)
      follow(line, { 110.65, RESTING }, { 130, RESTING })
      follow(tell(line, { 130, "closed", 1 }), { 131, "[3] Cast" })
      follow(broken(name, 110.3, OUT, GONE, LOOT, { 110.2, "full", 1 }), { 110.8, FULL })
      follow(tell(broken(name, 110.05, OUT, GONE), { 110.6, "loot", 1 }), { 110.6, RESTING }) -- also when it opens after it
      follow(broken(name, 110.3, OUT, GONE, LOOT, SHUT), { 110.8, RESTING }, { 111.2, "[3] Cast" }) -- and the receipt is on its way
    end
  end)
end)

T.describe("Two rows", function()
  T.it("are the same when they say the same", function()
    local function row(change)
      local out = { state = "cast", lines = { "Cast" }, cap = "3" }
      for k, v in pairs(change or {}) do out[k] = v end
      return out
    end
    T.eq(Line.Same(row(), row()), true)
    T.eq(Line.Same(nil, nil), true)
    for _, other in ipairs({ row({ cap = "4" }), row({ lines = { "Cast", "A wish" } }), row({ mouse = "right" }) }) do
      T.eq(Line.Same(row(), other), false)
      T.eq(Line.Same(other, row()), false)
    end
    T.eq(Line.Same(row(), nil), false)
    T.eq(Line.Same(nil, row()), false)
  end)
end)

T.describe("The numbers", function()
  T.it("are marked as provisional", function() T.eq(Line.TUNABLE.provisional, true) end)
end)

T.describe("The fishing row's next change", function()
  -- Every time at which the row changes by itself, from `at` on.
  local function changes(line, at)
    local times = {}
    repeat
      local next = line:Until(at)
      assert(not next or next > at, "the next change is ahead")
      times[#times + 1], at = next and tostring(next), next
    until not at
    return table.concat(times, " ")
  end

  T.it("is told ahead, and none when it stays as it is", function()
    local out = { 102, "out", 1, 132 }
    T.eq(changes(Line.new(), 100), "")
    T.eq(changes(angler(), 100), "110")
    T.eq(changes(angler({ 102, "cast", 1 }), 102), "103.5 110")
    T.eq(changes(angler(out), 102), "103 132 142")
    T.eq(changes(angler(out, { 110, "gone", 1 }), 110), "112 122")
    T.eq(changes(angler(out, { 110, "gone", 1 }), 111), "112 122")
    T.eq(changes(angler(out, { 110, "loot", 1 }), 110), "170 180")
    T.eq(changes(angler(out, { 110, "loot", 1 }, { 111, "closed", 1 }), 111), "112 122")
    T.eq(changes(angler(out, { 110, "miss", 1, "early" }), 110), "113 123")
    T.eq(changes(angler(out, { 110, "closed", 1 }, unit(110, 1, caught())), 110), "113 123")
    T.eq(changes(angler(out, { 104, "hidden", "fight" }), 104), "", "nothing shows, whatever ends")
    T.eq(changes(angler({ 102, "busy", "running" }, { 104, "busy", nil }), 104), "114")
  end)
end)

T.describe("The page's wish", function()
  local NEW, STAR = "A fish you have not met lives here.", "One at Hefty or better: second star"
  local WISH, PLAIN = "[3] Cast / " .. NEW, "[3] Cast"
  local function here(...) return angler({ 100, "wish", { stay = 1, text = NEW } }, ...) end

  T.it("stands under the first Cast of a stay, and under no other", function()
    follow(here(), { 100, WISH }, { 109.9, WISH }, { 110, "-" })
    local line = here({ 104, "sound", false }, { 104.5, "cast", 1 }) -- some other news, and a cast that never was
    follow(line, { 106, WISH })
    follow(tell(line, { 106, "out", 1, 136 }, { 110, "miss", 1, "early" }), { 113, PLAIN })
    follow(tell(line, { 114, "wish", { stay = 1, text = STAR } }), { 114, PLAIN }) -- the same stay
    follow(tell(line, { 115, "wish", { stay = 2, text = STAR } }), { 115, "[3] Cast / " .. STAR }, { 122.9, "[3] Cast / " .. STAR })
    for _, breaks in pairs(BREAKS) do
      local begins, ends = unpack(breaks)
      follow(here({ 104, begins[1], begins[2] }, { 105, ends[1], ends[2] }), { 105, PLAIN })
    end
  end)

  T.it("waits for a Cast in which it can be read", function()
    for _, breaks in pairs(BREAKS) do -- it begins and is over
      local begins, ends = unpack(breaks)
      local line = here({ 100, begins[1], begins[2] }, { 105, ends[1], ends[2] })
      follow(line, { 105, WISH }, { 114.9, WISH })
      follow(tell(line, { 106, begins[1], begins[2] }, { 107, ends[1], ends[2] }), { 107, PLAIN })
    end
    follow(here({ 100, "button", { none = true } }, { 105, "button", { key = "3" } }), { 105, WISH })
    -- A stay that begins while a line is out: under the Cast after it, whatever that waits for.
    local function later(...) return angler({ 102, "out", 1, 132 }, { 105, "wish", { stay = 1, text = NEW } }, ...) end
    follow(later(), { 132, WISH })
    follow(later({ 110, "gone", 1 }), { 112, WISH })
    follow(later({ 110, "gone", 1 }, { 110.2, "loot", 1 }, { 110.3, "closed", 1 }, unit(110.4, 1, caught())), { 113.4, WISH })
    follow(later({ 110, "miss", 1, "early" }, { 112, "cast", 2 }, { 112.3, "out", 2, 142.3 }), { 142.3, WISH })
    follow(later({ 110, "miss", 1, "early" }, { 112.9, "cast", 2 }, { 113.2, "out", 2, 143.2 }), { 143.2, WISH }) -- Casting stood in its place
    follow(angler({ 115, "wish", { stay = 1, text = NEW } }, { 120, "out", 1, 150 }), { 150, WISH }) -- after a Cast that was over
  end)

  T.it("is what this water has now, or nothing", function()
    follow(here({ 101, "wish", { stay = 1, text = STAR } }), { 101, "[3] Cast / " .. STAR })
    follow(here({ 101, "wish", { stay = 1 } }), { 101, PLAIN })
    follow(here({ 101, "wish", nil }), { 101, PLAIN })
    follow(here({ 101, "wish", nil }, { 111, "wish", { stay = 1, text = NEW } }, { 112, "busy", "running" }, { 113, "busy", nil }),
      { 113, PLAIN }) -- the map was unknown for a moment: still the same stay
    follow(angler({ 100, "wish", { stay = 1 } }, { 112, "busy", "running" }, { 112, "wish", { stay = 1, text = NEW } }, { 113, "busy", nil }),
      { 113, WISH }) -- the page was read late
  end)
end)

T.describe("The closing line", function()
  -- A trip of two fish that stay and one that went back: the last taken at 160, its row gone at 163.
  local function trip(...)
    return angler(unit(110, 1, kept()), unit(130, 2, kept({ action = "reserve", reason = "all" })), { 160, "closed", 3 }, unit(160, 3, caught()), ...)
  end
  local LINE = "This trip: 2 home, 1 restocked / +10 Glimmer"
  local STOPS = { pole = BREAKS.pole, mounted = BREAKS.mounted, loading = BREAKS.loading }

  T.it("comes for 4 s when the pole leaves the hand, he mounts, a loading screen has passed or the trip lapses", function()
    T.deepEq(trip({ 170, "pole", false }):Row(170), { state = "closing", lines = { "This trip: 2 home, 1 restocked", "+10 Glimmer" }, closing = true })
    follow(trip({ 170, "pole", false }), { 173.9, LINE }, { 174, "-" })
    follow(trip({ 170, "busy", "mounted" }), { 170, LINE }, { 173.9, LINE }, { 174, "-" })
    follow(trip({ 169, "busy", "running" }, { 170, "busy", "mounted" }), { 170, LINE })
    follow(trip({ 180, "lapse" }), { 180, LINE }, { 183.9, LINE }, { 184, "-" })
    follow(trip({ 170, "hidden", "loading" }, { 190, "hidden", nil }), { 190, LINE }, { 193.9, LINE }, { 194, "[3] Cast" }, { 199.9, "[3] Cast" },
      { 200, "-" })
    follow(trip({ 170, "hidden", "loading" }, { 175, "hidden", "instance" }, { 176, "hidden", nil }), { 176, LINE }, { 179, "[3] Cast" })
    follow(trip({ 170, "pole", false }, { 171, "busy", "swimming" }, { 172, "pole", true }), { 173.9, LINE })
  end)

  T.it("does not come when he only swims or runs, or was hidden for another reason", function()
    follow(trip({ 170, "busy", "swimming" }), { 170, "-" })
    follow(trip({ 170, "busy", "running" }, { 171, "busy", nil }), { 171, "[3] Cast" })
    follow(trip({ 170, "hidden", "fight" }, { 171, "hidden", nil }), { 171, "[3] Cast" })
    follow(trip({ 170, "hidden", "loading" }), { 170, "-" }) -- nor before the loading screen has passed
  end)

  T.it("comes at once over anything but a catch, a miss or a line that is out", function()
    local steps = { -- the facts of a fourth line, and how long what they show stands
      { { { 170, "cast", 4 } }, 0 }, { { { 170, "out", 4, 200 } }, 0 }, { { { 170, "out", 4, 200 }, { 170.1, "gone", 4 } }, 0 },
      { { { 170, "loot", 4 } }, 0 }, { { { 170, "loot", 4 }, { 170.1, "closed", 4 } }, 0 },
      { { { 170, "miss", 4, "early" } }, 173, "That was early. Wait for the splash." },
    }
    for name, stop in pairs(STOPS) do
      for i, step in ipairs(steps) do
        local facts, stands, text = unpack(step)
        local line = tell(trip(unpack(facts)), { 171, stop[1][1], stop[1][2] })
        if name == "loading" then tell(line, { 171, stop[2][1], stop[2][2] }) end
        local from = name ~= "pole" and stands > 171 and stands or 171 -- without a pole nothing else shows
        if from > 171 then follow(line, { 171, text }, { from - 0.1, text }) end
        T.eq(says(line, from), LINE, name .. " in step " .. i)
        T.eq(says(line, from + 3.9), LINE, name .. " in step " .. i)
        T.truthy(says(line, from + 4) ~= LINE)
      end
    end
    follow(trip({ 161, "busy", "mounted" }), { 162.9, ROW }, { 163, LINE }, { 166.9, LINE }, { 167, "-" })
    follow(trip({ 161, "pole", false }), { 161, LINE }, { 164.9, LINE }, { 165, "-" })
    follow(trip({ 161, "busy", "mounted" }, { 162, "pole", false }), { 162, LINE }, { 165.9, LINE }, { 166, "-" }) -- it waits no longer
    follow(trip({ 161, "busy", "mounted" }, { 165, "pole", false }), { 166.9, LINE }, { 167, "-" }) -- it was there already
    follow(trip({ 161, "pole", false }, { 161.5, "pole", true }), { 164.9, LINE }, { 165, "[3] Cast" })
    follow(trip({ 170, "out", 4, 200 }, { 180, "lapse" }), { 180, CLICK }) -- he has not stopped
    follow(trip({ 170, "out", 4, 200 }, { 210, "lapse" }), { 210, LINE }) -- it ran out, though nobody told
  end)

  T.it("makes way for a miss that comes after it, and has its 4 s then", function()
    local line = trip({ 170, "out", 4, 200 }, { 175, "busy", "mounted" }, { 175.2, "miss", 4, "early" })
    follow(line, { 178.1, "That was early. Wait for the splash." }, { 178.2, LINE }, { 182.1, LINE }, { 182.2, "-" })
    line = trip({ 170, "out", 4, 200 }, { 175, "busy", "mounted" }, { 180, "miss", 4, "early" })
    follow(line, { 182.9, "That was early. Wait for the splash." }, { 183, "-" }) -- it had been there
    -- Loot ends the word of a miss or of the last catch, and the closing line does not wait any more.
    line = trip({ 170, "miss", 4, "early" }, { 171, "busy", "mounted" }, { 171.5, "loot", 4 })
    follow(line, { 171.5, LINE }, { 175.4, LINE }, { 175.5, "-" })
    line = trip({ 160.5, "cast", 4 }, { 161, "busy", "mounted" }, { 161.5, "loot", 4 })
    follow(line, { 161.5, LINE }, { 165.4, LINE }, { 165.5, "-" })
  end)

  T.it("comes once, and again only after another catch, with the whole trip's totals", function()
    local line = trip({ 170, "pole", false }, { 180, "busy", "mounted" }, { 181, "lapse" })
    follow(line, { 181, "-" })
    line = trip({ 170, "pole", false }, { 175, "pole", true }, { 179, "out", 4, 209 }, unit(180, 4, caught()), { 190, "busy", "mounted" })
    follow(line, { 190, "This trip: 2 home, 2 restocked / +14 Glimmer" })
    follow(tell(line, { 191, "busy", nil }, { 191.5, "busy", "mounted" }), { 193.9, "This trip: 2 home, 2 restocked / +14 Glimmer" }, { 194, "-" })
    follow(angler({ 170, "pole", false }), { 170, "-" }) -- nothing was caught
  end)

  T.it("is not to be seen while nobody knows whether there is a pole", function()
    local line = trip({ 170, "hidden", "loading" }, { 171, "pole", nil }, { 175, "hidden", nil })
    follow(line, { 175, "-" })
    follow(tell(line, { 177, "pole", true }), { 178.9, LINE }, { 179, "[3] Cast" })
  end)

  T.it("is lost when a fight hides it", function()
    local line = trip({ 170, "hidden", "fight" }, { 171, "pole", false }, { 180, "hidden", nil })
    follow(line, { 180, "-" })
    follow(tell(line, { 200, "pole", true }, { 210, "pole", false }), { 210, "-" })
  end)

  T.it("ends when the next line is out, not at the cast", function()
    local line = trip({ 170, "pole", false }, { 170.5, "pole", true }, { 171, "cast", 4 })
    follow(line, { 171.5, LINE })
    follow(tell(line, { 172, "out", 4, 202 }), { 172, "Casting" }, { 173, CLICK })
    follow(trip({ 170, "busy", "mounted" }, { 170.5, "busy", nil }, { 171, "loot", 4 }), { 171, RESTING }) -- or when loot tells of one
  end)

  T.it("has no part that is 0", function()
    local function after(...)
      local line = angler()
      for i, result in ipairs({ ... }) do tell(line, unit(110 + i, i, result)) end
      return says(tell(line, { 150, "pole", false }), 150)
    end
    T.eq(after(kept()), "This trip: 1 home / +3 Glimmer")
    T.eq(after(caught()), "This trip: 1 restocked / +4 Glimmer")
    T.eq(after(kept({ glimmer = 0 })), "This trip: 1 home")
    T.eq(after(kept(), caught(), kept(), caught(), kept(), caught(), kept(), caught(), caught()), "This trip: 4 home, 5 restocked / +32 Glimmer")
    T.eq(after(skull()), "This trip: +1 Glimmer")
    local nothing = skull()
    nothing.glimmer = 0
    T.eq(after(nothing), "-")
    follow(angler({ 110, "closed", 1 }, unit(110, 1, nothing), { 113, "busy", "mounted" }, { 114, "busy", nil }), { 114, "[3] Cast" }) -- and it covers nothing
    local line = angler({ 112, "wish", { stay = 1, text = "A wish" } }, { 112, "lapse" }, { 112, "hidden", "loading" }, { 112, "closed", 1 },
      unit(112, 1, nothing),
      { 116, "hidden", nil }, { 117, "busy", "running" }, { 118, "busy", nil })
    follow(line, { 118, "[3] Cast" }) -- so the wish has had its Cast before he ran
  end)

  T.it("counts what had no row: late, nameless, hidden, of an unknown line, and nothing twice", function()
    local late, nameless = caught(), caught({ name = "" })
    local line = angler({ 110, "out", 2, 140 }, unit(111, 1, late), unit(112, 1, late), unit(120, 2, nameless), { 130, "hidden", "fight" },
      unit(131, nil, kept()), { 140, "hidden", nil }, { 150, "pole", false })
    follow(line, { 150, "This trip: 1 home, 2 restocked / +11 Glimmer" })
  end)

  T.it("comes again with each catch between a stop and the next line", function()
    local ALL, MORE = "This trip: 3 home, 1 restocked / +13 Glimmer", "This trip: 3 home, 2 restocked / +17 Glimmer"
    local line = trip({ 170, "pole", false }, unit(171, 3, kept()))
    follow(line, { 171, ALL }, { 174.9, ALL }, { 175, "-" })
    follow(tell(line, unit(180, 3, caught())), { 180, MORE }, { 183.9, MORE }, { 184, "-" }) -- however late
    line = trip({ 170, "busy", "mounted" }, unit(171, 2, kept())) -- of an older line: no row of its own
    follow(line, { 171, ALL }, { 174.9, ALL }, { 175, "-" })
    line = trip({ 170, "out", 4, 200 }, { 180, "gone", 4 }, { 181, "busy", "mounted" }, { 181.1, "loot", 4 }, unit(181.3, 4, kept()))
    follow(line, { 184.2, HOME }, { 184.3, ALL }, { 188.2, ALL }, { 188.3, "-" }) -- the loot of the line he had reeled in
    line = angler({ 109, "loot", 1 }, { 110, "hidden", "loading" }, { 112, "hidden", nil }, unit(112.1, 1, kept())) -- the first of the trip
    follow(line, { 115, HOME }, { 115.1, "This trip: 1 home / +3 Glimmer" })
    follow(angler({ 110, "pole", false }, unit(110, nil, kept())), { 110, "This trip: 1 home / +3 Glimmer" }) -- nobody knows of which line
    -- He takes the pole off as the loot opens, and nobody told that this line was out.
    line = angler({ 102, "cast", 1 }, { 110, "pole", false }, { 110.1, "loot", 1 }, { 110.2, "closed", 1 }, unit(110.3, 1, kept()))
    follow(line, { 110.3, "This trip: 1 home / +3 Glimmer" }, { 114.2, "This trip: 1 home / +3 Glimmer" }, { 114.3, "-" })
    line = angler({ 109, "gone", 1 }, { 110, "pole", false }, { 110.1, "loot", 1 }, unit(110.3, 1, kept())) -- nor of its cast
    follow(line, { 110.3, "This trip: 1 home / +3 Glimmer" })
    line = trip({ 170, "cast", 4 }, { 171, "busy", "mounted" }, { 171.1, "loot", 4 })
    follow(line, { 171.1, LINE }, { 174.9, LINE }, { 175, "-" })
    -- He fishes on, and the last receipt comes behind the new line.
    line = trip({ 170, "busy", "mounted" }, { 175, "busy", nil }, { 176, "out", 4, 206 }, { 180, "gone", 4 }, unit(181, 3, kept()))
    follow(line, { 181.9, RESTING }, { 182, "[3] Cast" })
    -- Nobody told that it was out.
    line = trip({ 170, "busy", "mounted" }, { 175, "busy", nil }, { 176, "cast", 4 }, { 186, "closed", 4 }, unit(186, 4, kept()))
    follow(line, { 188.9, HOME }, { 189, "[3] Cast" })
    follow(tell(line, { 200, "pole", false }), { 200, ALL })
  end)

  T.it("belongs to the trip panel's trip: a lapse ends it, and the next catch begins another", function()
    local results = { kept(), caught({ q = 2, glimmer = 104 }), skull(), caught({ reason = "full", wanted = "rare", q = 3 }) }
    local panel, line = ns.Trip.new(), angler()
    for i, result in ipairs(results) do
      panel:Add(result)
      tell(line, unit(110 + 10 * i, i, result))
    end
    panel:Stop(ns.Keeper.view({ level = 1, xp = 0, total = 0 }))
    local ENDED = "This trip: 1 home, 2 restocked / +" .. panel:Footer().glimmer .. " Glimmer"
    follow(tell(line, { 159, "loot", 5 }, { 160, "lapse" }), { 160, ENDED })
    follow(tell(line, unit(161, 5, kept())), { 161, HOME }, { 164, "This trip: 1 home / +3 Glimmer" }) -- a late receipt: the next trip's first
    follow(tell(line, { 169, "out", 6, 199 }, unit(170, 6, caught()), { 180, "pole", false }), { 180, "This trip: 1 home, 1 restocked / +7 Glimmer" })
  end)

  T.it("ends no trip by itself: the skill is named once until the lapse", function()
    local n = 3
    local function away(line, at)
      n = n + 1
      return says(tell(line, { at, "out", n, at + 30 }, { at + 5, "miss", n, "escaped" }), at + 5)
    end
    local line = trip()
    T.eq(away(line, 200), "It got away. / More fishing skill helps.")
    T.eq(away(tell(line, { 209, "pole", false }, { 220, "pole", true }), 230), "It got away.")
    T.eq(away(tell(line, { 300, "lapse" }), 310), "It got away. / More fishing skill helps.")
    T.eq(away(tell(line, unit(320, n, kept())), 330), "It got away.", "the catch that begins the trip's list changes nothing")
  end)
end)

-- Two casts, each with its fish, and everything that the client says of them.
T.describe("The fishing row when a fact is told twice, late or never", function()
  local FIRST, SECOND = caught(), kept({ name = "Second fish" })
  local FACTS = { { 102, "cast", 1 }, { 102.3, "out", 1, 132.3 }, { 110, "gone", 1 }, { 110.3, "loot", 1 }, { 110.4, "full", 1 },
    { 110.6, "closed", 1 }, unit(110.7, 1, FIRST), { 112, "cast", 2 }, { 112.3, "out", 2, 142.3 }, { 120, "gone", 2 }, { 120.3, "loot", 2 },
    { 120.6, "closed", 2 }, unit(120.7, 2, SECOND) }

  -- Everything the row says from the first fact until it stays silent: "time text", one for each change.
  local function story(facts)
    local line, all, last = angler(), {}, nil
    for i, fact in ipairs(facts) do
      tell(line, fact)
      local at, stop = fact[1], facts[i + 1] and facts[i + 1][1] or math.huge
      while at and at < stop do
        local text = says(line, at)
        if text ~= last then all[#all + 1], last = at .. " " .. text, text end
        local next = line:Until(at)
        assert(not next or next > at, "the next change is ahead")
        at = next
      end
    end
    return table.concat(all, "\n")
  end
  -- The facts with one more, told right after the one at place i.
  local function with(i, fact)
    local facts = { unpack(FACTS) }
    table.insert(facts, i + 1, { FACTS[i][1], unpack(fact, 2, 5) })
    return facts
  end

  T.it("tells it as it was", function()
    T.eq(story(FACTS), table.concat({ "102 Casting", "103.3 " .. CLICK, "110 " .. RESTING, "110.4 " .. FULL, "110.6 " .. RESTING, "110.7 " .. ROW,
      "112.3 Casting", "113.3 " .. CLICK, "120 " .. RESTING, "120.7 Second fish / Sound · Joined the tank", "123.7 [3] Cast", "133.7 -" }, "\n"))
  end)

  T.it("changes nothing when one comes twice, at once or at any time later", function()
    local right = story(FACTS)
    for i, fact in ipairs(FACTS) do
      for later = i, #FACTS do T.eq(story(with(later, fact)), right, fact[2] .. " " .. fact[3] .. " again after " .. later) end
    end
  end)

  T.it("changes nothing when it is the first word of an older line", function()
    for i, fact in ipairs(FACTS) do
      if fact[3] == 1 and fact[2] ~= "cast" and fact[2] ~= "out" then
        local facts = { unpack(FACTS) }
        table.remove(facts, i)
        local right = story(facts)
        for later = 9, #FACTS do -- from the second line on
          local told = with(later, fact)
          table.remove(told, i)
          T.eq(story(told), right, fact[2] .. " after " .. later)
        end
      end
    end
  end)

  T.it("still tells of both fish when any other fact is missing, and is right again after it", function()
    for i, fact in ipairs(FACTS) do
      if fact[2] ~= "catch" then
        local facts = { unpack(FACTS) }
        table.remove(facts, i)
        local told = story(facts)
        T.truthy(told:find("110.7 " .. ROW, 1, true), fact[2] .. " " .. fact[3])
        T.truthy(told:find("120.7 Second fish / Sound · Joined the tank", 1, true), fact[2] .. " " .. fact[3])
        -- When nobody says that the loot has closed, its words come back behind the catch, for a minute at most.
        local rest = i == 12 and "123.7 " .. RESTING .. "\n180.3 [3] Cast\n190.3 -" or "123.7 [3] Cast\n133.7 -"
        T.eq(told:sub(-#rest), rest, fact[2] .. " " .. fact[3])
      end
    end
  end)
end)

-- A long walk with a client that casts, breaks off and loots as it likes, and an adapter that keeps its promises: the client's
-- order, the right numbers, some facts twice, some never. The generator is our own, so that every run is the same.
T.describe("The fishing row through a long day", function()
  local seed = 20261227
  local function random(n) -- 1 to n (Park and Miller's minimal standard generator)
    seed = seed * 16807 % 2147483647
    return seed % n + 1
  end
  local function pick(list) return list[random(#list)] end
  local NIL, NO, YES = {}, false, true
  local STANDS = {
    pole = { YES, YES, YES, YES, YES, NO, NIL }, button = { { key = "3" }, { key = "3" }, { none = true, book = "K" }, NIL },
    reel = { { key = "F" }, { key = "F" }, { mouse = true }, NIL }, reach = { YES, NO, NIL }, sound = { YES, NO },
    wish = { { stay = 1, text = "A wish" }, { stay = 2, text = "A wish" }, { stay = 2 }, NIL },
    hidden = { "fight", "loading", "instance", NIL, NIL, NIL, NIL, NIL }, busy = { "mounted", "swimming", "running", NIL, NIL, NIL, NIL, NIL },
    lapse = { NIL },
  }
  local OFTEN, SELDOM = { "wish", "pole", "busy", "hidden" }, { "pole", "button", "reel", "sound", "wish", "hidden", "busy", "lapse" }
  -- What the client can do next with its newest line, by the last thing that it did.
  local NEXT = {
    over = { "cast" }, cast = { "out", "out", "out", "out", "cast" }, out = { "gone", "gone", "gone", "gone", "cast" }, gone = { "loot", "loot", "miss", "cast", "broke" },
    broke = { "loot", "cast", "cast" },
    miss = { "cast" }, loot = { "catch", "catch", "catch", "full", "closed", "closed" }, full = { "catch", "closed" },
    catch = { "closed", "closed", "closed", "catch", "cast" }, closed = { "catch", "catch", "noReceipt", "cast", "cast" }, noReceipt = { "cast" },
  }

  -- What the facts of one line say, each with its first time, however they were told.
  local function isOut(its, at)
    return its.out and at < its.ends and not (its.gone or its.miss or its.opened or its.closed or its.noReceipt or its.broken or its.broke)
  end
  local function isOpen(its, at) return its.opened and at < its.opened + 60 and not (its.closed or its.noReceipt) end

  -- Walks and calls check(line, at, told, twin) after each fact.
  --   told   what was told, as this test understands it: lines[n][fact] = when, front, broken, units[name] = { n, at }
  --   twin   a second line, which hears nothing twice
  local function walk(steps, check)
    local line, twin, at, n, last, facts = Line.new(), Line.new(), 100, 0, "over", {}
    local told = { lines = { [0] = {} }, front = 0, broken = 0, cast = 0, units = {}, stays = 0, stands = {} }
    local place = 0
    for _ = 1, steps do
      at = at + pick({ 0, 0.05, 0.2, 0.2, 0.7, 1.3, 2.6, 6, 12 })
      local fact, values
      local again, dice = false, random(20)
      if dice <= 4 or last == "out" and dice <= 12 then -- how things stand
        fact = dice > 4 and "reach" or pick(dice == 1 and SELDOM or OFTEN)
        local value = pick(STANDS[fact])
        if value == NIL then value = nil end
        values = { value }
        local breaks = fact == "pole" and value == false or fact == "busy" and value or fact == "hidden" and value == "loading"
        local before, its = told.stands[fact], told.lines[told.front]
        told.stands[fact] = value
        if breaks and value ~= before then told.broken, its.broken = told.cast, its.broken or at end
        local stops = fact == "pole" and value == false or value == "mounted" or fact == "hidden" and before == "loading"
        if (stops and value ~= before or fact == "lapse") and not isOut(its, at) then told.stopped = told.cast end
        if fact == "wish" and value and value.stay ~= told.stay then told.stay, told.stays = value.stay, told.stays + 1 end
        if breaks and (last == "cast" or last == "out") then last = "over" end
      elseif dice <= 7 and facts[1] then -- one of the last ones once more
        fact, values = unpack(facts[random(#facts)])
        again = true
      elseif dice == 8 and n > 1 then -- word of the line before, late
        fact = pick({ "gone", "closed", "catch" })
        values = { n - 1, fact == "catch" and caught({ q = random(5) }) or nil }
      else
        fact = pick(NEXT[last])
        last = fact
        if fact == "cast" then n = n + 1 end
        values = { n, fact == "out" and pick({ at + 30, at + 30, at + 20, false }) or fact == "miss" and pick({ "early", "escaped" })
          or fact == "catch" and pick({ caught, kept, skull })({ q = random(5) }) or nil }
      end
      if fact == "catch" and not again then
        values[2].name = "Unit " .. values[2].n
        values[3] = values[2].name
        if random(12) == 1 then values[1] = nil end -- nobody knows of which line
      end
      if again or STANDS[fact] or random(8) > 1 then -- some facts about a line are never told
        line:Tell(fact, at, values[1], values[2] or nil, values[3])
        if not again then
          twin:Tell(fact, at, values[1], values[2] or nil, values[3])
          if not STANDS[fact] then
            place = place % 8 + 1
            facts[place] = { fact, values } -- the last eight
            local number = values[1] or 0
            local its = told.lines[number] or {}
            told.lines[number] = its
            if fact == "cast" or fact == "gone" or fact == "broke" then told.cast = math.max(told.cast, number) end
            if fact == "catch" then told.units[values[3]] = { n = number, at = at } end
            if fact == "miss" then its.kind = its.kind or values[2] end
            its[fact] = its[fact] or at
            if fact == "out" then its.ends = its.ends or values[2] or at + 30 end
            if fact == "loot" or fact == "full" or fact == "catch" then its.opened = its.opened or at end
            if fact ~= "cast" and fact ~= "gone" and fact ~= "broke" and fact ~= "noReceipt" and number > told.front and (fact ~= "out" or number > told.broken) then
              told.front = number
              if told.stopped and number > told.stopped then told.stopped = nil end
            end
          end
        end
        check(line, at, told, twin)
      end
    end
  end

  -- Whether what was told allows a row of this state at this time.
  local ALLOWED
  do
    local function within(at, since, seconds) return since ~= nil and at < since + seconds end
    local function news(kind)
      return function(its, at) return its.kind == kind and within(at, its.miss, 3) and not its.loot and not its.catch end
    end
    ALLOWED = {
      cast = function(its, at) return not isOut(its, at) and not isOpen(its, at) end,
      casting = function(its, at, told)
        local last = told.lines[told.cast]
        return told.cast > told.front and not last.gone and within(at, last.cast, 1.5) or within(at, its.out, 1)
      end,
      wait = isOut,
      reeled = function(its, at)
        return within(at, its.gone, 2) and not its.broken and not its.broke and not its.miss or isOpen(its, at) or within(at, its.closed, 1)
      end,
      full = function(its, at) return its.full and isOpen(its, at) end,
      early = news("early"), escaped = news("escaped"),
      closing = function(_, _, told) return told.stopped end,
    }
    ALLOWED.turn, ALLOWED.hint = ALLOWED.wait, ALLOWED.cast
  end

  local BITE = { "bite", "biting", "hook", "nibble", "now", "ready", "quick", "almost", "!" }

  T.it("keeps to its rules", function()
    local seen, wished, wish = {}, {}, nil -- wished: when each stay's wish was first seen. wish: seen at the last fact
    walk(3000, function(line, at, told, twin)
      if wish and at > wish.at then wished[wish.stay] = wished[wish.stay] or wish.at end -- else no time has passed
      wish = nil
      T.eq(Line.Same(line:Row(at), twin:Row(at)), true, "a fact told twice changes nothing")
      T.eq(line:Until(at), twin:Until(at))
      local its, stands, time, before = told.lines[told.front], told.stands, at, "nothing yet"
      while time do
        local row = line:Row(time)
        T.eq(Line.Same(row, line:Row(time)), true, "asked twice")
        T.eq(Line.Same(row, before), false, "something has changed")
        before = row
        local next = line:Until(time)
        if next then
          T.truthy(next > time, "the next change is ahead")
          if next - time > 1e-6 then T.eq(Line.Same(row, line:Row(time + (next - time) * 0.999)), true, "nothing changes before it") end
        end
        if row then
          local state = row.state
          local kind = state .. (row.cap and " with a cap" or "") .. (state == "cast" and row.lines[2] and " and a wish" or "")
          seen[kind] = (seen[kind] or 0) + 1
          T.eq(stands.hidden, nil, "nothing shows where it is hidden")
          T.truthy(stands.pole ~= nil, "nor while the pole is unknown")
          if state == "catch" then
            local one = told.units[row.lines[1]]
            T.truthy(one and one.n == told.front, "it was told, and is no older line's")
          else
            T.truthy(ALLOWED[state](its, time, told), state .. " at " .. time)
          end
          if state ~= "cast" and state ~= "wait" then T.eq(row.cap or row.mouse, nil, "a cap on " .. state) end
          if state ~= "catch" and state ~= "closing" and state ~= "early" and state ~= "escaped" then
            T.truthy(stands.pole and not stands.busy, "it waits for a press")
          end
          if state == "cast" and row.lines[2] and time == at then
            wish = { stay = told.stays, at = at }
            T.truthy(at < (wished[told.stays] or at) + 10, "a stay's wish stands under one Cast")
          end
          for _, text in ipairs(row.lines) do
            for _, word in ipairs(BITE) do T.eq(text:lower():find(word, 1, true), nil, text) end
          end
        end
        time = next
      end
      T.eq(before, nil, "it is silent in the end")
      T.eq(line:Row(at + 70.01), nil, "after 70 s at the latest, whatever was never told")
    end)
    for _, state in ipairs({ "cast", "cast with a cap", "cast with a cap and a wish", "hint", "casting", "wait", "wait with a cap", "turn", "reeled",
      "full", "catch", "early", "escaped", "closing" }) do
      T.truthy((seen[state] or 0) > 5, state .. " was seen " .. (seen[state] or 0) .. " times")
    end
  end)

  T.it("is right from the next cast on, whatever happened before", function()
    local steps = 0
    walk(1000, function(line, at)
      steps = steps + 1
      if steps % 25 > 0 then return end
      local before = ns.Util.deepCopy(line)
      line:Row(at + 1)
      line:Until(at)
      T.eq(Line.Same(before, line), true, "asking changes nothing")
      setmetatable(before, Line)
      tell(before, { at, "hidden", nil }, { at, "busy", nil }, { at, "pole", true }, { at, "button", { key = "3" } }, { at, "reel", { mouse = true } },
        { at, "sound", true }, { at, "wish", nil }, { at + 5, "cast", 5000 }, { at + 5.2, "out", 5000, at + 35.2 })
      follow(before, { at + 5.2, "Casting" }, { at + 6.3, CLICK }, { at + 35.1, CLICK }, { at + 35.3, "[3] Cast" })
      tell(before, { at + 20, "gone", 5000 })
      follow(before, { at + 20, RESTING })
      tell(before, { at + 20.1, "loot", 5000 }, { at + 20.2, "closed", 5000 }, unit(at + 20.3, 5000, caught()))
      follow(before, { at + 20.3, ROW }, { at + 23.4, "[3] Cast" }, { at + 33.4, "-" })
    end)
  end)
end)
