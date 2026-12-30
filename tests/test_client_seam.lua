-- The client calls R1 and R2 add to Adapters/WoWEnv.lua (docs/design/living-barrel.md), and the parts of the stub client that
-- answer them. Stub-verified only: what the real client answers is not proved here.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

-- The addon loaded but not logged in: Env only needs its own file and the catalogue.
local function client()
  local env, ctl = W.new()
  return W.loadAddon(env).Env, ctl, env
end

-- In the client a secret has the type of the value it hides, and comparing or joining it is an error. So these are
-- ordinary values that issecretvalue names: code that only looks at the type would let them through.
local function hide(env, ...)
  local secret = {}
  for i = 1, select("#", ...) do secret[select(i, ...)] = true end
  env.issecretvalue = function(v) return v ~= nil and secret[v] == true end
end

local function boom() error("the client refused") end

local MACKEREL = 6303 -- Data/Catalog.lua: Raw Slitherskin Mackerel, quality 1, icon 133910
local WAGONWHEEL = 6455 -- Old Wagonwheel, quality 0, icon 134955
local NAMELESS = 8350 -- a row without a name or a quality (served by hotfix)
local UNLISTED = 990001 -- synthetic, in no table

-- What C_Item.GetItemInfo answers: name, link, quality (ForeverAPI d7ba56e docs/systems/Item.md:547-549).
local function info(name, quality) return { info = { name, "|Hitem:1|h[link]|h", quality } } end

T.describe("The stub client's C_Item.GetItemInfo", function()
  T.it("answers with all 18 values that the client documents, a nil among them too", function()
    local _, ctl, env = client()
    local all = { "Name", "link", 1, 5, 0, "type", "subtype", 20, "", 133894, 1, 7, 8, 0, 0, nil, true, "words" }
    ctl.items[UNLISTED] = { info = all }
    local got = { env.C_Item.GetItemInfo(UNLISTED) }
    T.eq(select("#", env.C_Item.GetItemInfo(UNLISTED)), 18)
    for i = 1, 18 do T.eq(got[i], all[i], "value " .. i) end
  end)
end)

T.describe("Env.itemName", function()
  T.it("is the client's own name for the item", function()
    local Env, ctl = client()
    ctl.items[MACKEREL] = info("The client's own name", 1)
    T.eq(Env.itemName(MACKEREL), "The client's own name")
  end)

  T.it("is the catalogue's name while the client has none, then the item's number", function()
    local Env, ctl, env = client()
    local function fallsBack(why)
      T.eq(Env.itemName(MACKEREL), "Raw Slitherskin Mackerel", why)
      T.eq(Env.itemName(NAMELESS), "Item 8350", why)
      T.eq(Env.itemName(UNLISTED), "Item 990001", why)
    end
    fallsBack("not loaded yet")
    ctl.api("C_Item.GetItemInfo", function() return "" end)
    fallsBack("an empty name")
    ctl.api("C_Item.GetItemInfo", function() return "Hidden" end)
    hide(env, "Hidden")
    fallsBack("a secret")
    ctl.api("C_Item.GetItemInfo", boom)
    fallsBack("an error")
    env.C_Item = nil
    fallsBack("no API")
  end)
end)

T.describe("Env.itemIcon", function()
  T.it("is the client's own icon for the item", function()
    local Env, ctl = client()
    ctl.api("C_Item.GetItemIconByID", function(id) return id == MACKEREL and 237319 or nil end)
    T.eq(Env.itemIcon(MACKEREL), 237319)
  end)

  T.it("is the catalogue's icon while the client has none, then the addon's own fish icon", function()
    local Env, ctl, env = client()
    local function fallsBack(why)
      T.eq(Env.itemIcon(WAGONWHEEL), 134955, why)
      T.eq(Env.itemIcon(UNLISTED), 133888, why) -- the TOC's IconTexture, INV_Misc_Fish_02 (docs/research/wow-assets.md:140)
    end
    ctl.api("C_Item.GetItemIconByID", function() return nil end)
    fallsBack("no answer")
    ctl.api("C_Item.GetItemIconByID", function() return 0 end)
    fallsBack("no file")
    ctl.api("C_Item.GetItemIconByID", function() return 237319 end)
    hide(env, 237319)
    fallsBack("a secret")
    ctl.api("C_Item.GetItemIconByID", boom)
    fallsBack("an error")
    env.C_Item = nil
    fallsBack("no API")
  end)
end)

T.describe("Env.itemQuality", function()
  T.it("is the client's own quality, from Poor 0 to Heirloom 7", function()
    local Env, ctl = client()
    for quality = 0, 7 do
      ctl.items[MACKEREL] = info("Raw Slitherskin Mackerel", quality)
      T.eq(Env.itemQuality(MACKEREL), quality)
    end
  end)

  T.it("is the catalogue's quality while the client has none, then Common", function()
    local Env, ctl, env = client()
    local function fallsBack(why)
      T.eq(Env.itemQuality(WAGONWHEEL), 0, why)
      T.eq(Env.itemQuality(NAMELESS), 1, why)
      T.eq(Env.itemQuality(UNLISTED), 1, why)
    end
    local function answers(quality) ctl.api("C_Item.GetItemInfo", function() return "Name", "link", quality end) end
    fallsBack("not loaded yet")
    for _, bad in ipairs({ -1, 8, 0 / 0, "3" }) do
      answers(bad)
      fallsBack("no quality: " .. tostring(bad))
    end
    answers(4)
    hide(env, 4)
    fallsBack("a secret")
    ctl.api("C_Item.GetItemInfo", boom)
    fallsBack("an error")
    env.C_Item = nil
    fallsBack("no API")
  end)
end)

T.describe("Items without a usable ID", function()
  -- A unit may come without an item ID (living-barrel.md section 7). Nothing is asked of the client, whose item calls
  -- refuse nil (ItemInfo is not nilable: Item.md:537-549), so no failure is counted either.
  T.it("get the last answers, and the client is not asked", function()
    local Env, ctl, env = client()
    local asked = 0
    ctl.api("C_Item.GetItemInfo", function() asked = asked + 1 end)
    ctl.api("C_Item.GetItemIconByID", function() asked = asked + 1 end)
    hide(env, MACKEREL)
    for why, id in pairs({ none = false, secret = MACKEREL, text = "6303", zero = 0, fraction = 6303.5 }) do
      id = id or nil
      T.eq(Env.itemName(id), "Item ?", why)
      T.eq(Env.itemIcon(id), 133888, why)
      T.eq(Env.itemQuality(id), 1, why)
    end
    T.eq(asked, 0)
    T.deepEq(Env.failures, {})
  end)
end)

T.describe("Env.characterName", function()
  -- UnitFullName(unit) -> name, server (ForeverAPI d7ba56e docs/systems/Unit.md:976-978). In Forever the second value is
  -- the character's last name (docs/research/fishing-log-addon.md:421). The names here are made up.
  local function named(first, last)
    local Env, ctl, env = client()
    ctl.api("UnitFullName", function(unit) if unit == "player" then return first, last end end)
    return Env, env, ctl
  end

  T.it("joins the first and the last name", function()
    T.eq(named("Firstname", "Lastname").characterName(), "Firstname-Lastname")
  end)

  T.it("is the first name alone while the last one is missing, empty or secret", function()
    T.eq(named("Firstname", nil).characterName(), "Firstname")
    T.eq(named("Firstname", "").characterName(), "Firstname")
    T.eq(named("Firstname", 7).characterName(), "Firstname")
    local Env, env = named("Firstname", "Lastname")
    hide(env, "Lastname")
    T.eq(Env.characterName(), "Firstname")
  end)

  T.it("is ? without a first name", function()
    T.eq(named(nil, "Lastname").characterName(), "?")
    T.eq(named("", "Lastname").characterName(), "?")
    local Env, env, ctl = named("Firstname", "Lastname")
    hide(env, "Firstname")
    T.eq(Env.characterName(), "?", "a secret")
    ctl.api("UnitFullName", boom)
    T.eq(Env.characterName(), "?", "an error")
    env.UnitFullName = nil
    T.eq(Env.characterName(), "?", "no API")
  end)
end)

T.describe("Env.who", function()
  -- UnitClass(unit) and UnitRace(unit) -> name, English name, ID (ForeverAPI d7ba56e docs/systems/Unit.md:779-781,
  -- 2092-2094). The IDs here are only numbers to the code: no class or race is meant.
  local function being(class, race)
    local Env, ctl, env = client()
    ctl.api("UnitClass", function(unit) if unit == "player" then return "Class", "CLASS", class end end)
    ctl.api("UnitRace", function(unit) if unit == "player" then return "Race", "Race", race end end)
    return Env, env, ctl
  end

  T.it("is the class ID times 1000 plus the race ID (living-barrel.md section 7)", function()
    T.eq(being(1, 3).who(), 1003)
    T.eq(being(11, 84).who(), 11084)
  end)

  T.it("is 0 when the client gives no plain class or race ID", function()
    T.eq(being(nil, 3).who(), 0)
    T.eq(being(1, nil).who(), 0)
    local Env, env, ctl = being(1, 3)
    hide(env, 1)
    T.eq(Env.who(), 0, "a secret class")
    hide(env, 3)
    T.eq(Env.who(), 0, "a secret race")
    hide(env)
    ctl.api("UnitRace", boom)
    T.eq(Env.who(), 0, "an error")
    env.UnitRace = nil
    T.eq(Env.who(), 0, "no API")
  end)

  -- Below 100000 a number reads back as one class and one race; from there up the numbers are kept free (section 7).
  T.it("is 0 for IDs that would not read back", function()
    T.eq(being(99, 999).who(), 99999)
    T.eq(being(100, 3).who(), 0)
    T.eq(being(1, 1000).who(), 0)
    T.eq(being(0, 3).who(), 0)
    T.eq(being(1, 0).who(), 0)
  end)
end)

T.describe("Env.inInstance", function()
  -- IsInInstance() -> bool, string (ForeverAPI d7ba56e docs/systems/Instance.md:135-142). The stub has none of its own.
  T.it("is the client's plain answer, inside or outside", function()
    local Env, ctl = client()
    ctl.api("IsInInstance", function() return true, "party" end)
    T.eq(Env.inInstance(), true)
    ctl.api("IsInInstance", function() return false, "none" end)
    T.eq(Env.inInstance(), false)
  end)

  T.it("is nil when it is unknown or secret, never false", function()
    local Env, ctl, env = client()
    T.eq(Env.inInstance(), nil, "no API")
    ctl.api("IsInInstance", boom)
    T.eq(Env.inInstance(), nil, "an error")
    ctl.api("IsInInstance", function() return "party" end)
    T.eq(Env.inInstance(), nil, "no boolean")
    for _, inside in ipairs({ true, false }) do
      ctl.api("IsInInstance", function() return inside, "none" end)
      hide(env, inside)
      T.eq(Env.inInstance(), nil, "a secret " .. tostring(inside))
    end
  end)
end)

T.describe("Env.serverTime", function()
  T.it("is the server's clock in whole seconds", function()
    local Env, ctl, env = client()
    env.time = function() return 1795000999 end
    ctl.serverTime = 1795000123
    T.eq(Env.serverTime(), 1795000123, "not the client's own")
    ctl.serverTime = 1795000123.75
    T.eq(Env.serverTime(), 1795000123, "the save holds no fractions (gdd.md:732)")
  end)

  -- time() is the PC's clock (undocumented: ForeverAPI d7ba56e docs/globals-undocumented.md:1562), which can be days out.
  T.it("is 0, the unknown time, without the server's, and never the PC's", function()
    local Env, ctl, env = client()
    env.time = function() return 1795000999 end
    local function isUnknown(why) T.eq(Env.serverTime(), 0, why) end
    ctl.serverTime = nil
    isUnknown("no answer")
    ctl.serverTime = 0
    isUnknown("a clock not set yet")
    ctl.serverTime = 1795000123
    hide(env, 1795000123)
    isUnknown("a secret")
    ctl.api("GetServerTime", boom)
    isUnknown("an error")
    env.GetServerTime = nil
    isUnknown("no API")
  end)

  -- K60's 24 hours (docs/design/gdd.md:239) end for good, so one wrong reading must not end them.
  T.it("lets no released fish go while the server says nothing, though the PC is 25 hours ahead", function()
    local env, ctl = W.new()
    local ns = W.loadAddon(env)
    local Aquarium, Env, aq = ns.Aquarium, ns.Env, ns.Aquarium.new()
    env.time = function() return 1795000000 + 25 * 3600 end
    ctl.serverTime = 1795000000
    local roll = { item = UNLISTED, grade = 7, w = 900, q = 4, traits = "synthetic" }
    local id = Aquarium.add(aq, ns.Resident.new(roll, "brook", { map = 37, ts = 1795000000, n = 1, who = 0 }), "brook")
    T.eq(Aquarium.release(aq, id, Env.serverTime()), true)
    ctl.serverTime = nil
    T.eq(#Aquarium.expire(aq, Env.serverTime()), 0, "fish let go")
    ctl.serverTime = 1795000060
    T.eq(Aquarium.undo(aq, id, Env.serverTime()), true, "a minute after the release")
    T.eq(aq.residents[id].w, 900)
  end)
end)

T.describe("Env.untilDailyReset", function()
  -- C_DateAndTime.GetSecondsUntilDailyReset() -> seconds (ForeverAPI d7ba56e docs/systems/DateAndTime.md:71-73).
  T.it("is the client's seconds until the daily reset", function()
    local Env, ctl = client()
    T.truthy(Env.untilDailyReset() > 0, "the stub client always has an answer, as the real one does")
    ctl.untilReset = 4321
    T.eq(Env.untilDailyReset(), 4321)
    ctl.untilReset = 0
    T.eq(Env.untilDailyReset(), 0)
  end)

  T.it("is nil when the client gives no plain, sound number", function()
    local Env, ctl, env = client()
    ctl.untilReset = -1
    T.eq(Env.untilDailyReset(), nil, "in the past")
    ctl.untilReset = 4321
    hide(env, 4321)
    T.eq(Env.untilDailyReset(), nil, "a secret")
    ctl.api("C_DateAndTime.GetSecondsUntilDailyReset", boom)
    T.eq(Env.untilDailyReset(), nil, "an error")
    env.C_DateAndTime = nil
    T.eq(Env.untilDailyReset(), nil, "no API")
  end)
end)

T.describe("The stub client: item icons", function()
  T.it("gives the icon of GetItemInfoInstant, whether or not the item's data is loaded, and none for an unknown item", function()
    local Env, ctl, env = client()
    ctl.items[UNLISTED] = { instant = { UNLISTED, "Type", "SubType", "", 237319, 7, 8 }, cached = false }
    T.eq(env.C_Item.GetItemIconByID(UNLISTED), 237319)
    T.eq(env.C_Item.GetItemIconByID(MACKEREL), nil)
    T.eq(Env.itemIcon(UNLISTED), 237319)
  end)
end)

T.describe("The stub client: C_Timer.NewTicker", function()
  -- Every call as "what@seconds since the start", in the order they came.
  local function heard(ctl)
    local start, calls = ctl.clock, {}
    return calls, function(what)
      return function() calls[#calls + 1] = what .. "@" .. (ctl.clock - start) end
    end
  end

  T.it("fires a 1 s ticker 60 times in 60 s, in turn with a timer due at 30.5, each at its own time", function()
    local env, ctl = W.new()
    local calls, says = heard(ctl)
    env.C_Timer.After(30.5, says("timer"))
    env.C_Timer.NewTicker(1, says("tick"))
    ctl.advance(60)
    local expected = {}
    for second = 1, 60 do
      expected[#expected + 1] = "tick@" .. second
      if second == 30 then expected[#expected + 1] = "timer@30.5" end
    end
    T.deepEq(calls, expected)
    ctl.advance(0.5)
    T.eq(#calls, 61, "nothing between two ticks")
    ctl.advance(0.5)
    T.eq(calls[62], "tick@61")
  end)

  T.it("runs what is due at one moment in a fixed order: timers, then tickers as they were made", function()
    local env, ctl = W.new()
    local calls, says = heard(ctl)
    env.C_Timer.NewTicker(2, says("first"))
    env.C_Timer.NewTicker(1, says("second"))
    env.C_Timer.After(2, says("timer"))
    ctl.advance(2)
    T.deepEq(calls, { "second@1", "timer@2", "first@2", "second@2" })
  end)

  T.it("stops at Cancel, called from outside or from the ticker's own callback, which gets the ticker", function()
    local env, ctl = W.new()
    local calls, says = heard(ctl)
    local outside = env.C_Timer.NewTicker(1, says("outside"))
    local inside = env.C_Timer.NewTicker(1, function(ticker)
      says("inside")()
      if #calls == 4 then ticker:Cancel() end
    end)
    ctl.advance(2)
    T.eq(#calls, 4)
    T.eq(inside:IsCancelled(), true)
    T.eq(outside:IsCancelled(), false)
    ctl.advance(1)
    T.eq(calls[5], "outside@3")
    outside:Cancel()
    outside:Cancel()
    T.eq(outside:IsCancelled(), true)
    ctl.advance(10)
    T.eq(#calls, 5)
  end)

  T.it("stops by itself after its iterations", function()
    local env, ctl = W.new()
    local calls, says = heard(ctl)
    env.C_Timer.NewTicker(2, says("tick"), 3)
    ctl.advance(60)
    T.deepEq(calls, { "tick@2", "tick@4", "tick@6" })
  end)

  T.it("keeps its live tickers in ctl.tickers and never adds to ctl.timers", function()
    local env, ctl = W.new()
    local function nothing() end
    local first = env.C_Timer.NewTicker(1, nothing)
    env.C_Timer.NewTicker(1, nothing, 2)
    T.eq(#ctl.tickers, 2)
    ctl.advance(1)
    T.eq(#ctl.tickers, 2)
    ctl.advance(1)
    T.eq(#ctl.tickers, 1, "one has run out")
    T.eq(ctl.tickers[1], first)
    first:Cancel()
    T.eq(#ctl.tickers, 0)
    T.eq(#ctl.timers, 0)
  end)

  -- The client runs such a ticker once a frame. The stub has no frames: ctl.advance would never reach the end.
  T.it("refuses a ticker without a time to wait", function()
    local env = W.new()
    T.raises(function() env.C_Timer.NewTicker(0, function() end) end, "no frames")
    T.raises(function() env.C_Timer.NewTicker(-1, function() end) end, "no frames")
  end)
end)

T.describe("The stub client: W.addTemplate", function()
  -- What a test adds stays in this file's copy of the stub, so each test uses names of its own.
  local SOURCE = "a made-up template: tests/test_client_seam.lua"

  T.it("gives widgets with the template its methods and children, and no other widget", function()
    W.addTemplate("AaqWordTemplate", { source = SOURCE,
      methods = { SetWord = function(self, word) self.Word:SetText(word) end, Flash = true },
      children = function(frame, name, make) frame.Word = make("FontString", name .. "Word", frame) end })
    local env = W.new()
    local with = env.CreateFrame("Frame", "AaqTestFrame", nil, "BackdropTemplate, AaqWordTemplate")
    with:SetWord("hello")
    T.eq(with.Word:GetText(), "hello")
    T.eq(env.AaqTestFrameWord, with.Word)
    with:Flash(3)
    T.deepEq(with.__calls, { { "Flash", 3 } })
    with:SetBackdrop(nil)
    local without = env.CreateFrame("Frame", nil, nil, "BackdropTemplate")
    T.raises(function() without:SetWord("hello") end, "SetWord is not a method")
    T.raises(function() without:Flash() end, "Flash is not a method")
    T.raises(function() return without.Word end, "Word is not a method")
  end)

  T.it("needs only what the template has: methods or children alone will do", function()
    W.addTemplate("AaqMethodsTemplate", { source = SOURCE, methods = { Flash = true } })
    W.addTemplate("AaqChildrenTemplate", { source = SOURCE, children = function(frame, _, make) frame.Icon = make("Texture", nil, frame) end })
    local env = W.new()
    env.CreateFrame("Frame", nil, nil, "AaqMethodsTemplate"):Flash()
    T.eq(env.CreateFrame("Frame", nil, nil, "AaqChildrenTemplate").Icon:GetObjectType(), "Texture")
  end)

  T.it("refuses a template without a source", function()
    for _, def in ipairs({ { methods = { Flash = true } }, { source = "", methods = { Flash = true } }, { source = true } }) do
      T.raises(function() W.addTemplate("AaqSourcelessTemplate", def) end, "AaqSourcelessTemplate needs a source")
    end
    local plain = W.new().CreateFrame("Frame", nil, nil, "AaqSourcelessTemplate")
    T.raises(function() plain:Flash() end, "Flash is not a method")
  end)

  T.it("refuses a template it already has, its own or an added one", function()
    local function add(name) W.addTemplate(name, { source = SOURCE, methods = { Flash = true } }) end
    T.raises(function() add("ButtonFrameTemplate") end, "ButtonFrameTemplate is already")
    add("AaqTwiceTemplate")
    T.raises(function() add("AaqTwiceTemplate") end, "AaqTwiceTemplate is already")
  end)
end)

-- Stub-verified only. P9, P10, P14, P15 and P29 still require the client.
local secret = 127
local function world()
  local env, ctl = W.new()
  local ns = {}
  setfenv(assert(loadfile("AzerothAquarium/Adapters/WoWEnv.lua")), env)("AzerothAquarium", ns)
  local api = ns.Env
  hide(env, secret)
  return api, env, ctl
end

T.describe("Reading the world for Keeper's Path", function()
  T.it("distinguishes zero seconds and false from missing answers", function()
    local api, _, ctl = world()
    ctl.untilWeek, ctl.resting, ctl.titles[37] = 0, false, false -- Master Angler, boss-and-shore-assets.md:351
    T.eq(api.untilWeeklyReset(), 0)
    T.eq(api.resting(), false)
    T.eq(api.titleKnown(37), false)
    ctl.untilWeek, ctl.resting, ctl.titles[37] = 501.75, true, true
    T.eq(api.untilWeeklyReset(), 501)
    T.eq(api.resting(), true)
    T.eq(api.titleKnown(37), true)
    local asked = 0
    ctl.api("IsTitleKnown", function() asked = asked + 1 return true end)
    T.eq(api.titleKnown(secret), nil)
    T.eq(api.titleKnown("37"), nil)
    T.eq(api.titleKnown(37.5), nil)
    T.eq(asked, 0)
  end)

  T.it("treats bad, secret, absent and failing readers as no answer", function()
    local api, env = world()
    local function check(fn)
      env.C_DateAndTime.GetSecondsUntilWeeklyReset, env.IsResting, env.IsTitleKnown = fn, fn, fn
      T.eq(api.untilWeeklyReset(), nil)
      T.eq(api.resting(), nil)
      T.eq(api.titleKnown(37), nil)
    end
    check(nil)
    check(boom)
    hide(env, true, secret)
    check(function() return true end)
    for _, v in ipairs({ secret, "1", -1, math.huge, 0/0 }) do check(function() return v end) end
  end)

  T.it("reads the fourth and fifth professions independently, even after an empty first answer", function()
    local api, env, ctl = world()
    T.deepEq(api.skills(), {})
    ctl.professions = { indices = { nil, nil, nil, 8, 6 },
      info = { [8] = { "F", 1, 4 }, [6] = { "C", 1, 300 } } }
    T.deepEq(api.skills(), { fishing = 4, cooking = 300 })
    local getInfo, calls = env.GetProfessionInfo, 0
    env.GetProfessionInfo = function(i)
      calls = calls + 1
      return getInfo(i)
    end
    for _, bad in ipairs({ secret, "4", -1, 0, 1.1, math.huge, 0/0 }) do
      ctl.professions.info[8][3] = bad
      T.deepEq(api.skills(), { cooking = 300 })
      ctl.professions.info[8][3] = 4
      ctl.professions.indices[5], calls = bad, 0
      T.deepEq(api.skills(), { fishing = 4 })
      T.eq(calls, 1, "ask only for Fishing")
      ctl.professions.indices[5] = 6
    end
    hide(env, 8, 300)
    T.deepEq(api.skills(), {})
    hide(env)
    env.GetProfessionInfo = function(i) if i == 8 then boom() end return nil, nil, 5 end
    T.deepEq(api.skills(), { cooking = 5 })
    env.GetProfessionInfo = nil
    T.deepEq(api.skills(), {})
    env.GetProfessions = boom
    T.deepEq(api.skills(), {})
    env.GetProfessions = nil
    T.deepEq(api.skills(), {})
  end)
end)

local link = "|cnIQ1:|Hitem:990001:::::::::|h[Item]|h|r"
T.describe("The client's own messages", function()
  T.it("recognizes the localized escape text only", function()
    local api, env = world()
    env.ERR_FISH_ESCAPED = "Fort!"
    T.eq(api.gotAway(secret, "Fort!"), true)
    T.eq(api.gotAway(1, "Fort"), false)
    hide(env, "Fort!")
    T.eq(api.gotAway(1, "Fort!"), false)
    T.eq(api.gotAway(1, secret), false)
    T.eq(api.gotAway(1, 1), false)
    -- Same spelling, only the client's copy is hidden.
    local reads = 0
    env.issecretvalue = function()
      reads = reads + 1
      return reads == 2
    end
    T.eq(api.gotAway(1, "Fort!"), false)
    env.ERR_FISH_ESCAPED = secret
    hide(env, secret)
    T.eq(api.gotAway(1, "Fort!"), false)
    T.eq(api.gotAway(1, secret), false)
    env.ERR_FISH_ESCAPED = nil
    T.eq(api.gotAway(1, nil), false)
  end)

  T.it("recognizes one item or a stack made by the player with literal punctuation and reordered fields", function()
    local api, env = world()
    env.LOOT_ITEM_CREATED_SELF = "Créé (+) %s."
    env.LOOT_ITEM_CREATED_SELF_MULTIPLE = "Créé (%2$d×) %1$s."
    T.eq(api.createdItem("Créé (+) " .. link .. "."), 990001)
    T.eq(api.createdItem("Créé (12×) " .. link .. "."), 990001)
    T.eq(api.createdItem("Créé (12×) " .. link .. "!"), nil)
    T.eq(api.createdItem("Other: Créé (+) " .. link .. "."), nil)
    T.eq(api.createdItem("Créé (+) item:990001."), nil)
    env.LOOT_ITEM_CREATED_SELF_MULTIPLE = "You create: %sx%d."
    T.eq(api.createdItem("You create: " .. link .. "x12."), 990001)
    T.eq(api.createdItem("You create: " .. link .. "x12. Extra"), nil)
    hide(env, "You create: " .. link .. "x12.")
    T.eq(api.createdItem("You create: " .. link .. "x12."), nil)
    T.eq(api.createdItem(secret), nil)
    T.eq(api.createdItem(1), nil)
    env.LOOT_ITEM_CREATED_SELF = "%f %s"
    T.eq(api.createdItem("test"), nil, "a bad format is no answer")
    env.LOOT_ITEM_CREATED_SELF = nil
    hide(env, env.LOOT_ITEM_CREATED_SELF_MULTIPLE)
    T.eq(api.createdItem("You create: " .. link .. "x12."), nil)
  end)

  T.it("requires a matching plain player GUID and a real link on loot", function()
    local api, env, ctl = world()
    local line, own = "Loot " .. link .. ".", ctl.playerGUID
    T.eq(api.lootedItem(line, own), 990001)
    T.eq(api.lootedItem(line, "Other"), nil)
    T.eq(api.lootedItem("item:990001", own), nil)
    T.eq(api.lootedItem(secret, own), nil)
    T.eq(api.lootedItem(3, own), nil)
    hide(env, own)
    T.eq(api.lootedItem(line, own), nil)
    T.eq(api.lootedItem(line, secret), nil)
    hide(env, secret)
    ctl.playerGUID = secret
    T.eq(api.lootedItem(line, own), nil)
    env.UnitGUID = boom
    T.eq(api.lootedItem(line, own), nil)
    env.UnitGUID = nil
    T.eq(api.lootedItem(line, nil), nil)
  end)

  T.it("requests a reload only on a known clear combat check", function()
    local api, env, ctl = world()
    for _, bad in ipairs({ true, secret, "false" }) do
      env.InCombatLockdown = function() return bad end
      T.eq(api.reload(), false)
    end
    env.InCombatLockdown = function() return false end
    hide(env, false)
    T.eq(api.reload(), false)
    hide(env)
    env.InCombatLockdown = nil
    T.eq(api.reload(), false)
    env.InCombatLockdown = boom
    T.eq(api.reload(), false)
    T.eq(ctl.reloadCalls, 0)
    env.InCombatLockdown = function() return false end
    T.eq(api.reload(), true)
    T.eq(ctl.reloadCalls, 1)
    env.ReloadUI = boom
    T.eq(api.reload(), false)
    env.ReloadUI = nil
    T.eq(api.reload(), false)
  end)
end)

T.describe("Keeper's Path client contracts", function()
  T.it("provides the three non-nil answers of a fresh client", function()
    local api = world()
    T.eq(type(api.untilWeeklyReset()), "number")
    T.eq(api.resting(), false)
    T.eq(api.titleKnown(37), false)
  end)
  T.it("rejects junk after an item ID", function()
    local api, env, ctl = world()
    env.LOOT_ITEM_CREATED_SELF = "Made %s"
    local bad = "|Hitem:990001junk|h[Item]|h"
    T.eq(api.lootedItem(bad, ctl.playerGUID), nil)
    T.eq(api.createdItem("Made " .. bad), nil)
    T.eq(api.createdItem("Made |Hitem:990001|h[Item]|h"), 990001)
  end)
  T.it("requires a positive stack size", function()
    local api, env = world()
    env.LOOT_ITEM_CREATED_SELF_MULTIPLE = "Made %sx%d."
    T.eq(api.createdItem("Made " .. link .. "x0."), nil)
  end)
  T.it("recognizes widget methods in the generated signatures", function()
    local sig = dofile("tests/stubs/signatures.lua")
    for _, name in ipairs({ "EditModeManagerFrame.IsShown", "PlayerCastingBarFrame.IsVisible", "UIParent.GetEffectiveScale" }) do
      T.eq(sig[name].status, "IN-DUMP-UNDOCUMENTED", name)
    end
  end)
end)

T.describe("When the client cannot tell us which values it hides", function()
  T.it("does not pass the profession index along or trust a rank", function()
    local api, ctl, env = client()
    ctl.professions.indices[4] = 8
    local calls = 0
    env.GetProfessionInfo = function() calls = calls + 1 return nil, nil, 40 end
    env.issecretvalue = boom
    T.eq(api.isSecret(true), true)
    T.deepEq(api.skills(), {})
    env.issecretvalue = function() return nil end
    T.deepEq(api.skills(), {})
    env.issecretvalue = nil
    T.deepEq(api.skills(), {})
    T.eq(calls, 0)
  end)
end)

T.describe("Logging in without an answer to the secret check", function()
  T.it("can start the tank without indexing a hidden module report", function()
    for _, check in ipairs({ false, boom, function() return nil end }) do
      local env, ctl = W.new()
      env.issecretvalue = check or nil
      local ns = W.boot(env)
      T.deepEq(ctl.errors, {})
      T.truthy(ns.game)
      T.eq(ns.charDB.credit.fishing, nil)
    end
  end)
end)
