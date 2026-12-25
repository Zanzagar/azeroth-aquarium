-- Sim/SocialModel.lua: what we believe about other players' messages (gdd.md section 6.10).
-- Implements docs/design/owner-forks.md#decided-social-fallback-2026-12-01. Evidence tier: stub-verified.
-- Every name here is invented.
local T = ...

local function fresh()
  local ns = {}
  for _, f in ipairs({ "Core/Util.lua", "Core/Wire.lua", "Sim/Rolls.lua", "Sim/SocialModel.lua", "Data/Constants.lua",
    "Data/Catalog.lua" }) do
    assert(loadfile("AzerothAquarium/" .. f))("AzerothAquarium", ns)
  end
  return ns.SocialModel, ns
end

local ME = "Angler-Self"

local function profile(over)
  local p = { level = 12, tiers = { 3, 1, 0, 0, 0 }, codex = 31, optIn = { feed = true, gift = false } }
  for k, v in pairs(over or {}) do p[k] = v end
  return p
end

local function board(over)
  local b = { week = 2973, species = 9, fish = 140, trophies = 1, coins = 2,
    top = { { item = 6291, w = 512, grade = 5, flag = "rolled" }, { item = 6295, w = 1500, grade = 0, flag = "real" } } }
  for k, v in pairs(over or {}) do b[k] = v end
  return b
end

T.describe("the cache of other players", function()
  T.it("starts as exactly the saved shape", function()
    local SM = fresh()
    T.deepEq(SM.newState(), { optIn = {}, cache = {} })
  end)

  T.it("keeps a player's profile and board side by side, with the time last heard", function()
    local SM = fresh()
    local state = SM.newState()
    T.eq(SM.receive(state, "Angler-One", "profile", profile(), 100, ME), true)
    T.eq(SM.receive(state, "Angler-One", "board", board(), 160, ME), true)
    T.deepEq(SM.peer(state, "Angler-One"), { profile = profile(), board = board(), ts = 160 })
    T.eq(SM.receive(state, "Angler-One", "profile", profile({ level = 13 }), 170, ME), true)
    T.deepEq(SM.peer(state, "Angler-One"), { profile = profile({ level = 13 }), board = board(), ts = 170 })
    T.eq(SM.peer(state, "Angler-Two"), nil, "nobody we never heard")
  end)

  T.it("shares no table with the message or with the reader", function()
    local SM = fresh()
    local state = SM.newState()
    local sent = board()
    SM.receive(state, "Angler-One", "board", sent, 100, ME)
    sent.top[1].w = 9
    SM.peer(state, "Angler-One").board.top[1].w = 8
    T.eq(SM.peer(state, "Angler-One").board.top[1].w, 512)
  end)

  T.it("knows one player by either form of the name", function()
    local SM = fresh()
    local state = SM.newState()
    SM.receive(state, "Angler One", "profile", profile(), 100, ME)
    SM.receive(state, "Angler-One", "board", board(), 160, ME)
    T.deepEq(state.cache, { ["Angler-One"] = { profile = profile(), board = board(), ts = 160 } })
    T.eq(SM.peer(state, "Angler One").ts, 160)
  end)

  -- 200 is the gdd's cap (K44).
  T.it("the 201st player pushes out the longest unheard, not the newest", function()
    local SM = fresh()
    local state = SM.newState()
    for i = 1, 200 do SM.receive(state, "Angler-N" .. i, "profile", profile(), 1000 + i, ME) end
    SM.receive(state, "Angler-N1", "board", board(), 5000, ME) -- first in, but heard again
    T.eq(SM.receive(state, "Angler-New", "profile", profile(), 5001, ME), true)
    local n = 0
    for _ in pairs(state.cache) do n = n + 1 end
    T.eq(n, 200)
    T.eq(SM.peer(state, "Angler-N2"), nil, "the longest unheard")
    T.truthy(SM.peer(state, "Angler-N1"), "heard again since")
    T.truthy(SM.peer(state, "Angler-N3"), "only one goes")
    T.truthy(SM.peer(state, "Angler-New"), "the newest")
  end)

  T.it("a player already in a full cache pushes nobody out", function()
    local SM = fresh()
    local state = SM.newState()
    for i = 1, 200 do SM.receive(state, "Angler-N" .. i, "profile", profile(), 1000 + i, ME) end
    SM.receive(state, "Angler-N200", "board", board(), 5000, ME)
    T.truthy(SM.peer(state, "Angler-N1"))
  end)

  T.it("players heard in the same second leave in one fixed order, whatever order they came in", function()
    for _, step in ipairs({ 1, -1 }) do
      local SM = fresh()
      local state = SM.newState()
      for i = step == 1 and 1 or 200, step == 1 and 200 or 1, step do
        SM.receive(state, ("Angler-N%03d"):format(i), "profile", profile(), 1000, ME)
      end
      SM.receive(state, "Angler-New", "profile", profile(), 1000, ME)
      T.eq(SM.peer(state, "Angler-N001"), nil)
      T.truthy(SM.peer(state, "Angler-New"))
    end
  end)

  -- Lua's < on strings follows the C library's collation, which differs between machines and which no name shows on this
  -- one. So the module is loaded with string.byte mirrored: an order made from bytes turns round with it.
  T.it("and that order comes from the names' bytes, not from the machine's collation", function()
    local real = string.byte
    rawset(string, "byte", function(...)
      local b = { real(...) }
      for i = 1, #b do b[i] = 255 - b[i] end
      return unpack(b)
    end)
    local ok, SM, ns = pcall(fresh)
    rawset(string, "byte", real)
    T.truthy(ok and ns, SM)
    local state = SM.newState()
    for i = 1, 200 do SM.receive(state, ("Angler-N%03d"):format(i), "profile", profile(), 1000, ME) end
    SM.receive(state, "Angler-New", "profile", profile(), 1001, ME)
    T.eq(SM.peer(state, "Angler-N200"), nil)
    T.truthy(SM.peer(state, "Angler-N001"))
  end)

  T.it("a name that is the start of another goes first", function()
    local SM = fresh()
    local state = SM.newState()
    for i = 1, 198 do SM.receive(state, "Angler-N" .. i, "profile", profile(), 2000, ME) end
    SM.receive(state, "Angler-Onea", "profile", profile(), 1000, ME)
    SM.receive(state, "Angler-One", "profile", profile(), 1000, ME)
    SM.receive(state, "Angler-New", "profile", profile(), 2000, ME)
    T.eq(SM.peer(state, "Angler-One"), nil)
    T.truthy(SM.peer(state, "Angler-Onea"))
  end)

  T.it("a save with too many players, or a damaged one, is brought back to the cap", function()
    local SM = fresh()
    local state = SM.newState()
    for i = 1, 230 do state.cache["Angler-N" .. i] = { profile = profile(), ts = 1000 + i } end
    state.cache["Angler-N230"].ts = "yesterday"
    state.cache["Angler-N228"].ts = 0 / 0
    state.cache["Angler-N229"] = 7
    T.eq(SM.peer(state, "Angler-N229"), nil, "a damaged row reads as nobody")
    SM.receive(state, "Angler-New", "profile", profile(), 5000, ME)
    local n = 0
    for _ in pairs(state.cache) do n = n + 1 end
    T.eq(n, 200)
    T.eq(state.cache["Angler-N230"], nil, "no time: first to go")
    T.eq(state.cache["Angler-N229"], nil)
    T.eq(state.cache["Angler-N228"], nil)
    T.eq(state.cache["Angler-N28"], nil, "231 - 200 = 31 go: three damaged and the 28 oldest")
    T.truthy(state.cache["Angler-N29"])
    for i = 1, 30 do state.cache["Angler-M" .. i] = { profile = profile(), ts = 2000 + i } end
    SM.receive(state, "Angler-N31", "board", board(), 0, ME)
    n = 0
    for _ in pairs(state.cache) do n = n + 1 end
    T.eq(n, 200, "by a player we already know, too")
    T.truthy(state.cache["Angler-N31"], "who stays, even with the oldest time of all")
    state.cache["Angler-N30"] = 7
    T.eq(SM.receive(state, "Angler-N30", "profile", profile(), 5001, ME), true, "a damaged row is replaced")
    T.deepEq(SM.peer(state, "Angler-N30"), { profile = profile(), ts = 5001 })
  end)
end)

T.describe("what is refused leaves the cache as it was", function()
  local NAN, HUGE = 0 / 0, math.huge

  local function kept(kind, fields, msg)
    local SM = fresh()
    local state = SM.newState()
    local ok, why = SM.receive(state, "Angler-One", kind, fields, 200, ME)
    T.eq(why, nil, msg)
    T.eq(ok, true, msg)
    T.deepEq(SM.peer(state, "Angler-One")[kind], fields, msg)
  end

  -- One player heard, one refused message, and the cache compared with what one message alone leaves.
  local function refused(sender, kind, fields, now, me)
    local SM = fresh()
    local state = SM.newState()
    SM.receive(state, "Angler-One", "profile", profile(), 100, ME)
    local ok, why = SM.receive(state, sender, kind, fields, now, me)
    T.eq(ok, false)
    T.deepEq(state, { optIn = {}, cache = { ["Angler-One"] = { profile = profile(), ts = 100 } } })
    return why
  end

  T.it("our own messages, in either form of either name", function()
    T.eq(refused("Angler-Self", "board", board(), 200, "Angler-Self"), "self")
    T.eq(refused("Angler Self", "board", board(), 200, "Angler-Self"), "self")
    T.eq(refused("Angler-Self", "board", board(), 200, "Angler Self"), "self")
  end)

  T.it("everything while our own name is not known in full", function()
    T.eq(refused("Angler-One", "board", board(), 200, nil), "me")
    T.eq(refused("Angler-One", "board", board(), 200, "Angler"), "me")
  end)

  T.it("a sender without a first and a last name", function()
    for _, name in ipairs({ "", "Angler", "Angler-", "-One", "Ang|cler-One", "Angler-One\n",
      "Angler--", "Angler-One ", "Angler-One-Realm", "Angler One-Realm", "Angler-One Realm", " Angler-One", ("a"):rep(60) .. "-longer" }) do
      T.eq(refused(name, "board", board(), 200, ME), "sender", ("%q"):format(name))
    end
    T.eq(refused(nil, "board", board(), 200, ME), "sender")
    T.eq(refused(7, "board", board(), 200, ME), "sender")
    T.eq(refused({}, "board", board(), 200, ME), "sender")
  end)

  T.it("a time that is not a whole second", function()
    for _, now in ipairs({ -1, 1.5, HUGE, "200" }) do
      T.eq(refused("Angler-One", "board", board(), now, ME), "time", tostring(now))
    end
    T.eq(refused("Angler-One", "board", board(), NAN, ME), "time")
    T.eq(refused("Angler-One", "board", board(), nil, ME), "time")
  end)

  T.it("a kind that is not kept, and a message that is not a table", function()
    T.eq(refused("Angler-One", "ts", board(), 200, ME), "type")
    T.eq(refused("Angler-One", "wallet", { glimmer = 5 }, 200, ME), "type")
    T.eq(refused("Angler-One", nil, board(), 200, ME), "type")
    T.eq(refused("Angler-One", "board", "board", 200, ME), "payload")
  end)

  T.it("a profile field of the wrong type, missing, unknown or out of range", function()
    for _, case in ipairs({
      { "range:level", { level = 0 } }, { "range:level", { level = 51 } }, { "range:level", { level = 1e300 } },
      { "type:level", { level = "12" } }, { "type:level", { level = 12.5 } }, { "type:level", { level = NAN } },
      { "range:level", { level = HUGE } },
      { "range:codex", { codex = -1 } }, { "range:codex", { codex = 1e9 } },
      { "items:tiers", { tiers = { 1, 0, 0, 0 } } }, { "items:tiers", { tiers = { 1, 0, 0, 0, 0, 0 } } },
      -- Brookwater has 5 levels, Saltreach 4 and the other three 3 each (K26).
      { "range:tiers.1", { tiers = { 6, 0, 0, 0, 0 } } },
      { "range:tiers.1", { tiers = { 0, 0, 0, 0, 0 } } }, -- the Rain Barrel is the start, so it is never 0
      { "range:tiers.2", { tiers = { 1, 5, 0, 0, 0 } } },
      { "range:tiers.5", { tiers = { 1, 0, 0, 0, 4 } } }, { "range:tiers.3", { tiers = { 1, 0, -1, 0, 0 } } },
      { "type:optIn", { optIn = true } }, { "type:optIn.feed", { optIn = { feed = 1 } } },
      { "unknown:optIn.wallet", { optIn = { wallet = true } } }, { "unknown:wallet", { wallet = 5 } },
      -- Two bytes for the Feat total and one for the title (feats.md:486).
      { "range:feats", { feats = 65536 } }, { "range:title", { title = 256 } }, { "range:crest", { crest = 256 } },
    }) do
      T.eq(refused("Angler-One", "profile", profile(case[2]), 200, ME), case[1])
    end
    local p = profile()
    p.level = nil
    T.eq(refused("Angler-One", "profile", p, 200, ME), "missing:level")
  end)

  T.it("a board field of the wrong type, missing or out of range, in the rows too", function()
    local function row(over)
      local r = { item = 6291, w = 512, grade = 5, flag = "rolled" }
      for k, v in pairs(over) do r[k] = v end
      return { top = { r } }
    end
    for _, case in ipairs({
      { "range:week", { week = -1 } }, { "range:week", { week = 1e12 } }, { "type:species", { species = "9" } },
      { "range:species", { species = 1000, fish = 5000 } }, { "range:fish", { fish = -1 } }, { "range:fish", { fish = 604801 } },
      { "range:trophies", { trophies = 1e9 } }, { "range:coins", { coins = 1e9 } },
      { "range:top.1.item", row({ item = 0 }) }, { "range:top.1.item", row({ item = 1e15 }) },
      { "range:top.1.w", row({ w = -1 }) }, { "range:top.1.w", row({ w = 1e15 }) }, { "type:top.1.w", row({ w = 5.12 }) },
      { "range:top.1.grade", row({ grade = 8 }) }, { "range:top.1.flag", row({ flag = "verified" }) },
      { "type:top.1.flag", row({ flag = true }) },
      -- A grade is the addon's own dice, so a graded fish is never a real-item fact, and a rolled one always has a grade.
      { "range:top.1.flag", row({ flag = "real", grade = 7 }) }, { "range:top.1.flag", row({ flag = "real", grade = 1 }) },
      { "range:top.1.flag", row({ flag = "rolled", grade = 0 }) },
      -- What the catalogue knows: 6291 is a fish, 6718 a quest item, 6295 the "15 Pound Mud Snapper".
      { "range:top.1.item", row({ item = 6291, flag = "real", grade = 0 }) },
      { "range:top.1.item", row({ item = 6718, flag = "real", grade = 0 }) },
      { "range:top.1.item", row({ item = 6455 }) }, { "range:top.1.item", row({ item = 6718 }) }, -- junk and a quest item, rolled
      { "range:top.1.w", row({ item = 6295, w = 999900, flag = "real", grade = 0 }) },
      { "range:top.1.w", row({ item = 6295, w = 1499, flag = "real", grade = 0 }) },
      -- An item that weighs what its name says is never rolled; one whose name gives no weight has none that is real.
      { "range:top.1.flag", row({ item = 6295, w = 1500 }) }, { "range:top.1.flag", row({ item = 6295, w = 1499 }) },
      { "range:top.1.w", row({ item = 19803, w = 700, flag = "real", grade = 0 }) },
      { "items:top", { top = { row({}).top[1], row({}).top[1], row({}).top[1], row({}).top[1], row({}).top[1],
        row({}).top[1] } } },
    }) do
      T.eq(refused("Angler-One", "board", board(case[2]), 200, ME), case[1])
    end
    local b = board()
    b.week = nil
    T.eq(refused("Angler-One", "board", b, 200, ME), "missing:week")
  end)

  T.it("what our catalogue cannot say is taken on the sender's word", function()
    for _, item in ipairs({ 19808, 990001 }) do -- one with no name in the dump, and a test item
      kept("board", board({ top = { { item = item, w = 700, grade = 0, flag = "real" } } }), item)
      kept("board", board({ top = { { item = item, w = 700, grade = 3, flag = "rolled" } } }), item)
    end
    -- A tournament fish may live in the Tidal Court (gdd.md:274), so our dice may weigh one.
    kept("board", board({ top = { { item = 19803, w = 700, grade = 3, flag = "rolled" } } }))
    kept("board", board({ top = { { item = 19803, w = 0, grade = 0, flag = "real" } } }))
  end)

  T.it("the newest board heard is the one kept, so a wrong week never locks a player's row", function()
    local SM = fresh()
    local state = SM.newState()
    SM.receive(state, "Angler-One", "board", board({ week = 99999 }), 100, ME)
    T.eq(SM.receive(state, "Angler-One", "board", board(), 400, ME), true)
    T.deepEq(SM.peer(state, "Angler-One").board, board())
  end)

  -- 6291 and 6295 are the fish and the trophy of board(); 6303 is another fish, 19803 a tournament fish.
  T.it("a board whose totals cannot hold its best catches", function()
    local function rolled(...)
      local top = {}
      for i, item in ipairs({ ... }) do top[i] = { item = item, w = 100, grade = 3, flag = "rolled" } end
      return top
    end
    local function totals(species, fish, trophies, top)
      return board({ species = species, fish = fish, trophies = trophies, top = top })
    end
    for i, case in ipairs({
      { "range:top", totals(0, 0, 1, rolled(6291)) }, -- a trophy does not count as the fish
      { "range:top", totals(1, 1, 1, rolled(6291, 6291)) },
      { "range:top", totals(1, 1, 0, { { item = 6295, w = 1500, grade = 0, flag = "real" } }) },
      { "range:top", totals(1, 1, 0, { { item = 990001, w = 1500, grade = 0, flag = "real" } }) },
      { "range:top", totals(1, 1, 0, rolled(19803)) },
      { "range:top", totals(1, 1, 1, rolled(990001, 990001, 990001)) }, -- whichever they are, three are too many
      { "range:species", totals(9, 8, 1) },
      { "range:species", totals(2, 2, 0, rolled(6291, 6291)) }, -- both catches are one species
      { "range:species", totals(3, 3, 0, rolled(6291, 6291)) },
      { "range:species", totals(0, 5, 0, {}) },
    }) do
      T.eq(refused("Angler-One", "board", case[2], 200, ME), case[1], i)
    end
    kept("board", totals(1, 1, 1))
    kept("board", totals(1, 2, 0, rolled(6291, 6291)))
    kept("board", totals(2, 2, 0, rolled(6291, 6303)))
    kept("board", totals(2, 3, 0, rolled(6291, 6291)), "the third may be another species")
    kept("board", totals(2, 2, 0, rolled(990001, 990001)), "nor do we know what these are")
    kept("board", totals(0, 0, 1, rolled(19803)))
    kept("board", totals(1, 1, 1, rolled(990001, 990001)), "a fish and a tournament fish, perhaps")
  end)

  T.it("and nobody is pushed out of a full cache for it", function()
    local SM = fresh()
    local state = SM.newState()
    for i = 1, 200 do SM.receive(state, "Angler-N" .. i, "profile", profile(), 1000 + i, ME) end
    T.eq(SM.receive(state, "Angler-New", "profile", profile({ level = 99 }), 5000, ME), false)
    T.truthy(SM.peer(state, "Angler-N1"))
    T.eq(SM.peer(state, "Angler-New"), nil)
  end)

  T.it("the last allowed value of each range is kept", function()
    kept("profile", { level = 1, tiers = { 1, 0, 0, 0, 0 }, codex = 0, optIn = {} })
    kept("profile", { level = 50, tiers = { 5, 4, 3, 3, 3 }, codex = 999, feats = 65535, title = 255, crest = 255,
      optIn = { derby = true, feed = true, gift = true, visit = true } })
    kept("board", { week = 0, species = 0, fish = 0, trophies = 0, coins = 0, top = {} })
    kept("board", board({ fish = 604800, top = { { item = 1, w = 0, grade = 0, flag = "real" },
      { item = 1, w = 1, grade = 7, flag = "rolled" }, { item = 1, w = 1, grade = 1, flag = "rolled" },
      { item = 1, w = 1, grade = 1, flag = "rolled" }, { item = 1, w = 1, grade = 1, flag = "rolled" } } }))
  end)
end)

T.describe("the seed-check", function()
  local FACTS = { character = "Angler-One", item = 6291, time = 1798200000, n = 57, slot = 1, map = 1429 }

  -- A stand-in for R1's roll (its Sim/CatchRoll is not on this base): these facts always give a Hefty fish of 5.12 lb.
  -- `over` changes what this client can do or which versions it holds.
  local function recompute(over)
    local r = { version = 1, data = 3, lunkers = false, roll = function(facts, pity)
      T.deepEq(facts, FACTS)
      T.eq(pity, nil, "a guildmate's roll never sees our own counters")
      return { item = 6291, w = 512, grade = 4, traits = "AAECAwQFBgcICQoL" }
    end }
    for k, v in pairs(over or {}) do r[k] = v end
    return r
  end

  local function shared(over, drop)
    local s = { sender = "Angler-One", facts = FACTS, w = 512, grade = 4, traits = "AAECAwQFBgcICQoL", version = 1, data = 3 }
    for k, v in pairs(over or {}) do s[k] = v end
    if drop then s[drop] = nil end
    return s
  end

  T.it("a wild roll that comes out the same is seed-checked, the weight within one hundredth of a pound", function()
    local SM = fresh()
    for _, w in ipairs({ 511, 512, 513 }) do T.eq(SM.verdict(shared({ w = w }), recompute()), "seed-checked", w) end
  end)

  T.it("the name goes into the roll as First-Last, whichever form the client gave", function()
    local SM = fresh()
    local facts = {}
    for k, v in pairs(FACTS) do facts[k] = v end
    facts.character = "Angler One"
    T.eq(SM.verdict(shared({ facts = facts }), recompute()), "seed-checked")
    T.eq(facts.character, "Angler One", "the share itself is not changed")
    T.eq(SM.verdict(shared({ sender = "Angler One" }), recompute()), "seed-checked")
  end)

  -- One tank serves every character of an account (owner-forks.md#decided-tank-scope-2026-12-01), so an honest player
  -- may show a fish another of his characters caught. We cannot tell that from somebody else's catch.
  T.it("another character's catch is self-reported: neither struck nor vouched for", function()
    local SM = fresh()
    T.eq(SM.verdict(shared({ sender = "Angler-Two" }), recompute()), "self-reported")
    T.eq(SM.verdict(shared({ sender = "Angler-Two", w = 900 }), recompute()), "self-reported")
    T.eq(SM.verdict(shared({ w = 900 }, "sender"), recompute()), "self-reported", "no sender given")
  end)

  T.it("a wild roll that comes out different is struck", function()
    local SM = fresh()
    T.eq(SM.verdict(shared({ w = 510 }), recompute()), "struck", "two hundredths light")
    T.eq(SM.verdict(shared({ w = 514 }), recompute()), "struck", "two hundredths heavy")
    T.eq(SM.verdict(shared({ grade = 5 }), recompute()), "struck", "a wrong grade")
    T.eq(SM.verdict(shared({ traits = "AAECAwQFBgcICQoM" }), recompute()), "struck", "a wrong trait")
  end)

  T.it("a roll changed by local state and a bred fish are self-reported, never struck", function()
    local SM = fresh()
    T.eq(SM.verdict(shared({ forced = true, w = 900 }), recompute()), "self-reported", "a pity roll with a wrong weight")
    T.eq(SM.verdict(shared({ forced = { "prize" }, w = 900 }), recompute()), "self-reported", "R1's list of forced rolls")
    T.eq(SM.verdict(shared({ forced = true }), recompute()), "self-reported", "nor seed-checked when it happens to match")
    T.eq(SM.verdict(shared({ bred = true, w = 900 }), recompute()), "self-reported")
  end)

  T.it("another roll version, or another version of the species and page tables, is self-reported", function()
    local SM = fresh()
    for _, over in ipairs({ { version = 2 }, { data = 2 }, { data = 4 } }) do
      over.w = 900
      T.eq(SM.verdict(shared(over), recompute()), "self-reported")
    end
    for _, field in ipairs({ "version", "data" }) do
      local ours = recompute()
      ours[field] = nil
      T.eq(SM.verdict(shared({ w = 900 }, field), ours), "self-reported", "two unknown versions are not one version")
    end
  end)

  T.it("a Lunker is self-reported until our own roll can make one, and checked like any fish after that", function()
    local SM = fresh()
    local lunker = shared({ grade = 7, w = 2100 })
    T.eq(SM.verdict(lunker, recompute()), "self-reported")
    local function knows(w)
      return recompute({ lunkers = true, roll = function() return { w = w, grade = 7, traits = "AAECAwQFBgcICQoL" } end })
    end
    T.eq(SM.verdict(lunker, knows(2100)), "seed-checked")
    T.eq(SM.verdict(lunker, knows(2000)), "struck")
    T.eq(SM.verdict(lunker, recompute({ lunkers = true })), "struck", "a Lunker our roll says was a Hefty")
  end)

  T.it("a share that is not whole cannot be checked, so it is self-reported and never raises", function()
    local SM = fresh()
    for _, field in ipairs({ "facts", "w", "grade", "traits" }) do
      T.eq(SM.verdict(shared(nil, field), recompute()), "self-reported", field)
    end
    for _, over in ipairs({ { w = "512" }, { w = 0 / 0 }, { w = math.huge }, { grade = "4" }, { traits = 7 }, { facts = 7 } }) do
      T.eq(SM.verdict(shared(over), recompute()), "self-reported")
    end
    -- This roll never raises and never matches, so only the check of the facts keeps these from being struck.
    local anything = recompute({ roll = function() return { w = 900, grade = 1, traits = "" } end })
    T.eq(SM.verdict(shared(), anything), "struck")
    for _, field in ipairs({ "character", "item", "time", "n", "slot" }) do
      local facts = {}
      for k, v in pairs(FACTS) do facts[k] = v end
      facts[field] = nil
      T.eq(SM.verdict(shared({ facts = facts }), anything), "self-reported", field)
    end
    for field, bad in pairs({ character = "Angler", item = 1.5, time = "now", n = 0 / 0, slot = {}, map = "Elwynn" }) do
      local facts = {}
      for k, v in pairs(FACTS) do facts[k] = v end
      facts[field] = bad
      T.eq(SM.verdict(shared({ facts = facts }), anything), "self-reported", field)
    end
    for field, bad in pairs({ item = 0, time = -1, n = -1, slot = -1, map = -1 }) do
      local facts = {}
      for k, v in pairs(FACTS) do facts[k] = v end
      facts[field] = bad
      T.eq(SM.verdict(shared({ facts = facts }), anything), "self-reported", field .. " out of range")
      facts[field] = bad + 1
      T.eq(SM.verdict(shared({ facts = facts }), anything), "struck", field .. " at the end of its range")
    end
    local nameless = { item = 6291, time = 1798200000, n = 57, slot = 1 }
    T.eq(SM.verdict(shared({ facts = nameless }, "sender"), anything), "self-reported", "two missing names are not one name")
    T.eq(SM.verdict(nil, recompute()), "self-reported")
  end)

  T.it("a roll we cannot make is self-reported, not struck", function()
    local SM = fresh()
    T.eq(SM.verdict(shared({ w = 900 }), nil), "self-reported")
    T.eq(SM.verdict(shared({ w = 900 }), recompute({ roll = function() error("no such species") end })), "self-reported")
    T.eq(SM.verdict(shared({ w = 900 }), recompute({ roll = function() return nil end })), "self-reported")
    for _, field in ipairs({ "w", "grade", "traits" }) do
      local mine = { w = 512, grade = 4, traits = "AAECAwQFBgcICQoL" }
      mine[field] = nil
      T.eq(SM.verdict(shared(), recompute({ roll = function() return mine end })), "self-reported", "no " .. field)
    end
  end)
end)

-- Result codes: forever-api.md:282 (0 Success, 3 throttled, 11 lockdown, 12 target offline), and Adapters/Comm.lua:48-49
-- and curator-addon.md:311 (8 channel throttled, 9 general error).
T.describe("full, watch-only and local-only", function()
  local function guild(code) return { route = "GUILD", code = code, expected = true } end

  T.it("starts full, and a success keeps it so", function()
    local SM = fresh()
    local mode = SM.newMode()
    T.eq(mode.name, "full")
    T.eq(SM.note(mode, guild(0)), "full")
  end)

  T.it("a real failure on a route that should work leaves us watching; codes 3, 8, 11 and 12 never do", function()
    local SM = fresh()
    for _, route in ipairs({ "GUILD", "PARTY" }) do
      local mode = SM.newMode()
      for _, code in ipairs({ 3, 8, 11, 12 }) do
        T.eq(SM.note(mode, { route = route, code = code, expected = true }), "full", code)
      end
      T.eq(SM.note(mode, { route = route, code = 9, expected = true }), "watch")
      T.eq(mode.name, "watch")
      -- gdd.md:612 names four codes and no more, so 5 (no group) and 10 (no guild) count too.
      for _, code in ipairs({ 1, 2, 4, 5, 6, 7, 10 }) do
        T.eq(SM.note(SM.newMode(), { route = route, code = code, expected = true }), "watch", code)
      end
      for _, code in ipairs({ 3, 8, 11, 12 }) do
        T.eq(SM.note(mode, { route = route, code = code, expected = true }), "watch", "nor do they bring it back")
      end
    end
  end)

  T.it("a failure with no guild, no group, no answer, or on a whisper proves nothing", function()
    local SM = fresh()
    local mode = SM.newMode()
    T.eq(SM.note(mode, { route = "GUILD", code = 9, expected = false }), "full")
    T.eq(SM.note(mode, { route = "PARTY", code = 5 }), "full")
    T.eq(SM.note(mode, { route = "GUILD", expected = true }), "full", "no result code")
    -- "If only whispers fail: visiting and gene gifts wait" (owner-forks.md:126): no change of mode.
    T.eq(SM.note(mode, { route = "WHISPER", code = 9, expected = true }), "full")
  end)

  T.it("if receiving is known to fail too, local; a later real success brings everything back", function()
    local SM = fresh()
    local mode = SM.newMode()
    SM.note(mode, guild(9))
    T.eq(SM.noReceive(mode), "local")
    T.eq(mode.name, "local")
    T.eq(SM.note(mode, { route = "WHISPER", code = 0, expected = true }), "local", "a whisper is not such a route")
    T.eq(SM.note(mode, { route = "PARTY", code = 0, expected = false }), "local", "nor is a party we are not in")
    T.eq(SM.note(mode, guild(0)), "full")
    T.eq(mode.name, "full")
  end)

  T.it("not receiving alone changes nothing yet, and counts from the first failed send", function()
    local SM = fresh()
    local mode = SM.newMode()
    T.eq(SM.noReceive(mode), "full")
    T.eq(SM.note(mode, guild(9)), "local")
  end)

  T.it("a message that arrives after all takes us from local back to watching", function()
    local SM = fresh()
    local mode = SM.newMode()
    SM.note(mode, guild(9))
    SM.noReceive(mode)
    T.eq(SM.noReceive(mode, false), "watch")
  end)
end)

-- Every number here is gdd.md:246's (K67).
T.describe("when we may send", function()
  local function half() return 0.5 end
  local function due(SM, rates, ...)
    local ok, wait = SM.due(rates, ...)
    return tostring(ok) .. " " .. tostring(wait)
  end

  T.it("hello waits out a jitter after the login, goes once, then every 600 s", function()
    local SM = fresh()
    local rates = SM.newRates()
    T.eq(due(SM, rates, "hello", nil, 1000, half), "false 35")
    T.eq(due(SM, rates, "hello", nil, 1034, half), "false 1")
    T.eq(due(SM, rates, "hello", nil, 1035, half), "true 0")
    T.eq(due(SM, rates, "hello", nil, 1035, half), "false 600")
    T.eq(due(SM, rates, "hello", nil, 1634, half), "false 1")
    T.eq(due(SM, rates, "hello", nil, 1635, half), "true 0")
    T.eq(due(SM, SM.newRates(), "hello", nil, 1636, half), "false 35", "a new login")
  end)

  T.it("the jitter is always 10 to 60 whole seconds, and reaches both ends", function()
    local SM, ns = fresh()
    local lo, hi = 1e9, 0
    for seed = 1, 1000 do
      local _, wait = SM.due(SM.newRates(), "hello", nil, 0, ns.Rolls.newStream(seed))
      T.eq(wait, math.floor(wait))
      lo, hi = math.min(lo, wait), math.max(hi, wait)
    end
    T.eq(lo, 10)
    T.eq(hi, 60)
    for u, want in pairs({ [0] = 10, [1 - 2 ^ -53] = 60, [1] = 60 }) do
      T.eq(select(2, SM.due(SM.newRates(), "hello", nil, 0, function() return u end)), want)
    end
  end)

  T.it("board 300 s, feed 120 s and derby 10 s apart, the first at once and each on its own clock", function()
    local SM = fresh()
    local rates = SM.newRates()
    for kind, every in pairs({ board = 300, feed = 120, derby = 10 }) do
      T.eq(due(SM, rates, kind, nil, 1000, half), "true 0", kind)
      T.eq(due(SM, rates, kind, nil, 1000 + every - 1, half), "false 1", kind)
      T.eq(due(SM, rates, kind, nil, 1000 + every, half), "true 0", kind)
      T.eq(due(SM, rates, kind, nil, 1000 + every, half), "false " .. every, kind)
    end
  end)

  T.it("a visit and a gift 120 s apart for each partner, by either form of the name", function()
    local SM = fresh()
    local rates = SM.newRates()
    for _, kind in ipairs({ "visit", "gift" }) do
      T.eq(due(SM, rates, kind, "Angler-One", 1000, half), "true 0", kind)
      T.eq(due(SM, rates, kind, "Angler-Two", 1060, half), "true 0", kind)
      T.eq(due(SM, rates, kind, "Angler One", 1119, half), "false 1", kind)
      T.eq(due(SM, rates, kind, "Angler-One", 1120, half), "true 0", kind)
      T.eq(due(SM, rates, kind, "Angler-Two", 1120, half), "false 60", kind)
    end
  end)

  T.it("never to a partner with no usable name: names come from messages, so this does not raise", function()
    local SM = fresh()
    local rates = SM.newRates()
    for _ = 1, 2 do
      T.eq(due(SM, rates, "visit", "Angler", 1000, half), "false 120")
      T.eq(due(SM, rates, "gift", nil, 5000, half), "false 120")
    end
  end)

  T.it("raises on our own mistakes: a kind with no rate, or the saved state in place of the rates", function()
    local SM = fresh()
    T.raises(function() SM.due(SM.newRates(), "wallet", nil, 0, half) end, "wallet")
    local state = SM.newState()
    T.raises(function() SM.due(state, "board", nil, 0, half) end, "newRates")
    T.deepEq(state, { optIn = {}, cache = {} })
  end)
end)

T.describe("badges", function()
  T.it("the four real-item facts are real, what our dice made is rolled, all else is the sender's word", function()
    local SM = fresh()
    for _, f in ipairs({ "species", "fish", "trophies", "coins" }) do T.eq(SM.badge(f), "real", f) end
    for _, f in ipairs({ "w", "grade", "top" }) do T.eq(SM.badge(f), "rolled", f) end
    for _, f in ipairs({ "feats", "level", "codex", "tiers", "title", "crest", "something new" }) do
      T.eq(SM.badge(f), "self-reported", f)
    end
    T.eq(SM.badge(nil), "self-reported")
  end)
end)
