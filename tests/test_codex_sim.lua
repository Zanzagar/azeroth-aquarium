-- Sim/Codex.lua: what the account has caught, the pages' stars and what each pays once.
-- Implements docs/design/brief.md#decided-gdd-plan-2026-12-01 (stub-verified: pure Lua, no WoW API).
-- Expected values are written out from docs/design/gdd.md (K12 :191, K70 :249, :464, :470, :480),
-- docs/design/milestone-readiness.md:39-48 and docs/design/living-barrel.md (sections 1 and 7), never worked out from the
-- module or the K-table under test. Fish: 6291 Raw Brilliant Smallfish, 6303 Raw Slitherskin Mackerel, 13755 Raw Winter
-- Squid, 13756 Raw Summer Bass. Maps: 1429 Elwynn Forest, 1426 Dun Morogh, 1411 Durotar, 1427 Searing Gorge.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Codex = ns.Codex

local RUNT, SLIGHT, SOUND, HEFTY, PRIZE, COLOSSAL, LUNKER = 1, 2, 3, 4, 5, 6, 7
local COMMON, UNCOMMON, RARE, EPIC, LEGENDARY = 1, 2, 3, 4, 5
local SMALLFISH, MACKEREL, SQUID, BASS = 6291, 6303, 13755, 13756
local ELWYNN, DUN_MOROGH, DUROTAR = 1429, 1426, 1411
local NO_PAGE = 1427 -- Searing Gorge (tests/test_species.lua)
assert(not ns.Pages.of(NO_PAGE), "it has a page now: take another map")
local NOTHING = { w = 0, grade = 0, q = 0 }

local function fish(over)
  local unit = { item = SMALLFISH, grade = SOUND, w = 88, q = COMMON }
  for k, v in pairs(over or {}) do unit[k] = v end
  return unit
end

-- map = false: the client gave none.
local function at(map, ts) return { map = map or nil, ts = ts or 1766600000, who = 1001 } end

-- One live catch, on Elwynn's page unless told otherwise: what it paid, the star it reached, its firsts, and what it changed on the
-- page. talent: Seasoned Hand's amount.
local function catch(codex, unit, map, talent)
  if map == nil then map = ELWYNN end
  local firsts, paid, page, optional, discovered = Codex.record(codex, unit, at(map), true, talent)
  local glimmer, xp = Codex.reward(paid, page, unit.item)
  return { glimmer, xp }, page, firsts, optional, discovered
end

T.describe("The worked example (milestone-readiness.md:39-48)", function()
  T.it("pays 75 Glimmer and 80 XP for a Sound first catch, then 50 and 80 for a Hefty one, then nothing", function()
    local codex = Codex.new()
    local pay, page = catch(codex, fish())
    T.deepEq(pay, { 75, 80 }, "Sound, new species, Charted")
    T.deepEq(page, { id = "elwynn", from = 0, to = 1 })
    pay, page = catch(codex, fish({ grade = HEFTY, w = 124 }))
    T.deepEq(pay, { 50, 80 }, "Hefty, Surveyed")
    T.deepEq(page, { id = "elwynn", from = 1, to = 2 })
    pay, page = catch(codex, fish({ grade = PRIZE, w = 180 }))
    T.deepEq(pay, { 0, 0 }, "a third catch")
    T.eq(page, nil)
  end)
end)

T.describe("A page's stars (gdd.md:464)", function()
  T.it("gives both at once for a Hefty first catch, and pays both", function()
    local pay, page = catch(Codex.new(), fish({ grade = HEFTY }))
    T.deepEq(pay, { 125, 160 }, "50 + 25 + 50 Glimmer, 40 + 40 + 80 XP")
    T.deepEq(page, { id = "elwynn", from = 0, to = 2 })
  end)

  T.it("counts each grade from Hefty up for the second star, a Lunker's too, and none below", function()
    local want = { 1, 1, 1, 2, 2, 2, 2 }
    for grade = RUNT, LUNKER do
      local _, page = catch(Codex.new(), fish({ grade = grade }))
      T.eq(page.to, want[grade], "stars for grade " .. grade)
    end
  end)

  T.it("never takes a star back for a smaller fish", function()
    local codex = Codex.new()
    catch(codex, fish({ grade = COLOSSAL }))
    local pay, page = catch(codex, fish({ grade = RUNT }))
    T.deepEq(pay, { 0, 0 })
    T.eq(page, nil)
    T.eq(Codex.pageView(codex, "elwynn").stars, 2)
  end)

  -- No starter page asks for two fish, so this one runs on a page changed for it, in an addon of its own.
  T.it("waits for every species the page asks for, and for each of them at Hefty", function()
    local own = W.loadAddon((W.new()))
    own.Pages.byID.durotar.required = { MACKEREL, SMALLFISH }
    own.Pages.byID.durotar.also = {}
    local runs = {
      { { MACKEREL, HEFTY, nil }, { MACKEREL, LUNKER, nil }, { SMALLFISH, SOUND, 1 }, { MACKEREL, HEFTY, nil }, { SMALLFISH, SLIGHT, nil },
        { SMALLFISH, HEFTY, 2 } },
      { { SMALLFISH, PRIZE, nil }, { MACKEREL, SOUND, 1 }, { MACKEREL, HEFTY, 2 } },
    }
    for run, steps in ipairs(runs) do
      local codex = own.Codex.new()
      for i, step in ipairs(steps) do
        local _, _, page = own.Codex.record(codex, fish({ item = step[1], grade = step[2] }), at(DUROTAR), true)
        T.eq(page and page.to, step[3], "run " .. run .. ", after catch " .. i)
      end
    end
  end)

  T.it("looks only at what was caught on that page", function()
    local codex = Codex.new()
    catch(codex, fish({ grade = HEFTY }), DUN_MOROGH)
    T.eq(Codex.pageView(codex, "elwynn").stars, 0)
    local pay, page = catch(codex, fish({ grade = SOUND }), ELWYNN)
    T.deepEq(pay, { 25, 40 }, "the species was paid on the other page")
    T.deepEq(page, { id = "elwynn", from = 0, to = 1 })
  end)

  T.it("does not ask for the other fish of a page, nor for one it does not list", function()
    local codex = Codex.new()
    local pay, page = catch(codex, fish({ grade = HEFTY }), DUROTAR)
    T.deepEq(pay, { 50, 40 })
    T.eq(page, nil)
    pay, page = catch(codex, fish({ item = 8365, grade = HEFTY }), DUROTAR)
    T.deepEq(pay, { 50, 40 })
    T.eq(page, nil)
  end)

  -- A later version can ask a page for fewer fish. `stars` says what was paid, so the star it now has is still to pay.
  T.it("gives and pays, at the next catch, the star that a shorter list brings", function()
    local own = W.loadAddon((W.new()))
    local page, codex = own.Pages.byID.elwynn, own.Codex.new()
    page.required = { SMALLFISH, MACKEREL }
    own.Codex.record(codex, fish(), at(ELWYNN), true)
    page.required = { SMALLFISH }
    T.deepEq(own.Codex.repair(codex), {})
    T.eq(codex.pages.elwynn.stars, 0)
    local _, _, star = own.Codex.record(codex, fish(), at(ELWYNN), true)
    T.deepEq(star, { id = "elwynn", from = 0, to = 1 })
    _, _, star = own.Codex.record(codex, fish(), at(ELWYNN), true)
    T.eq(star, nil)
  end)

  T.it("keeps one page for Zephras Isle's two maps", function()
    local codex = Codex.new()
    local _, page = catch(codex, fish(), 2521)
    T.deepEq(page, { id = "zephras", from = 0, to = 1 })
    _, page = catch(codex, fish({ grade = HEFTY }), 2665)
    T.deepEq(page, { id = "zephras", from = 1, to = 2 })
  end)

  T.it("records a catch on a map without a page, or without a map, and pays its species alone", function()
    for _, map in ipairs({ NO_PAGE, false }) do
      local codex = Codex.new()
      local pay, page = catch(codex, fish({ grade = HEFTY }), map)
      T.deepEq(pay, { 50, 40 })
      T.eq(page, nil)
      T.deepEq(codex.pages, {})
      T.eq(codex.species[SMALLFISH].n, 1)
    end
  end)
end)

T.describe("A page beyond the starter ones", function()
  T.it("has no star before its first catch, whatever it asks for", function()
    for _, page in ipairs(ns.Pages.all) do
      local codex = Codex.new()
      T.eq(Codex.pageView(codex, page.id).stars, 0, page.id)
      codex.pages[page.id] = { stars = "x", seen = {}, best = {} }
      Codex.repair(codex)
      T.eq(codex.pages[page.id].stars, 0, page.id .. ", after a repair")
    end
  end)

  -- The Darkspear Islands: no source has a fish of their waters, and feats.md CX15 and CX16 ask for their star (docs/design/feats.md:129-130).
  T.it("gives its first star for any fish where it asks for none, and its second for a Hefty one [T]", function()
    for _, pair in ipairs({ { SMALLFISH, MACKEREL }, { MACKEREL, SMALLFISH } }) do
      local codex, small, big = Codex.new(), pair[1], pair[2]
      local pay, page = catch(codex, fish({ item = small, grade = RUNT }), 2524)
      T.deepEq({ pay, page }, { { 50 + 150, 40 + 250 }, { id = "darkspear", from = 0, to = 1 } })
      pay, page = catch(codex, fish({ item = small, grade = SOUND }), 2524)
      T.deepEq({ pay, page }, { { 0, 0 } })
      codex.pages.darkspear.seen.later = "x" -- what a later version may keep there: no repair touches it, and nothing reads it
      pay, page = catch(codex, fish({ item = big, grade = HEFTY }), 2524)
      T.deepEq({ pay, page }, { { 50 + 300, 40 + 500 }, { id = "darkspear", from = 1, to = 2 } })
      pay, page = catch(codex, fish({ item = small, grade = LUNKER }), 2524)
      T.deepEq({ pay, page }, { { 0, 0 } })
    end
  end)

  -- owner-forks.md#decided-ground-rules-2026-12-01: seasonal fish carry no power, and gdd.md:480 keeps them outside every completion total.
  T.it("gives no star for a seasonal fish where it asks for none", function()
    local codex = Codex.new()
    for _, item in ipairs({ SQUID, BASS }) do
      local pay, page = catch(codex, fish({ item = item, grade = HEFTY }), 2524)
      T.deepEq({ pay, page }, { { 0, 0 } }, item)
    end
    local _, page = catch(codex, fish({ grade = RUNT }), 2524)
    T.deepEq(page, { id = "darkspear", from = 0, to = 1 })
  end)

  T.it("remembers a fish whose own record is lost, so that it is not paid twice", function()
    local codex = Codex.new()
    catch(codex, fish({ item = 6361 }), 1436)
    codex.species = {}
    local pay, _, firsts = catch(codex, fish({ item = 6361 }), 1436)
    T.deepEq(pay, { 0, 0 })
    T.eq(firsts.species, false)
    T.eq(codex.species[6361].n, 2)
  end)

  T.it("pays its two stars by the class of its waters (K12)", function()
      -- One fish each: Rainbow Fin Albacore in Westfall, Lightning Eel in the Burning Steppes.
    for _, case in ipairs({ { 6361, 1436, "westfall", { 50 + 150 + 300, 40 + 250 + 500 } },
      { 13757, 1428, "burningsteppes", { 50 + 300 + 600, 40 + 500 + 1000 } } }) do
      local pay, page = catch(Codex.new(), fish({ item = case[1], grade = HEFTY }), case[2])
      T.deepEq(pay, case[4], case[3])
      T.deepEq(page, { id = case[3], from = 0, to = 2 })
    end
  end)
end)

-- docs/design/gdd.md:463 and :240 (K61). Loch Modan's two fish are both of the Classic lists: 6317 Raw Loch Frenzy and 21071 Raw Sagefish
-- (docs/research/forever-fishing.md:184, :186). A mid page pays 150 Glimmer and 250 XP for its first star, twice that for its second (K12).
local FRENZY, SAGEFISH = 6317, 21071
local LOCH_MODAN = 1432

T.describe("A fish of the Classic lists that nobody finds", function()
  T.it("turns optional at the 150th fish caught there without it, once, and that catch earns and pays the star", function()
    local codex = Codex.new()
    for n = 1, 151 do
      local pay, page, _, optional = catch(codex, fish({ item = FRENZY }), LOCH_MODAN)
      T.deepEq(optional, n == 150 and { SAGEFISH } or {}, "fish " .. n)
      T.deepEq(page or {}, n == 150 and { id = "lochmodan", from = 0, to = 1 } or {}, "fish " .. n)
      T.deepEq(pay, n == 150 and { 150, 250 } or n == 1 and { 50, 40 } or { 0, 0 }, "fish " .. n)
    end
  end)

  -- docs/design/keepers-path.md:205. The amount is the one that ns.Talents gives, whose files the TOC does not load yet.
  T.it("does so at the 125th for a Keeper with Seasoned Hand", function()
    local own = { K = ns.K }
    for _, file in ipairs({ "Sim/Talents.lua", "Data/Talents.lua" }) do assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", own) end
    local codex, talent = Codex.new(), own.Talents.effects({ seasonedHand = 1 }, 2).codexOptionalAfter
    for n = 1, 126 do
      local _, page, _, optional = catch(codex, fish({ item = FRENZY }), LOCH_MODAN, talent)
      T.deepEq(optional, n == 125 and { SAGEFISH } or {}, "fish " .. n)
      T.eq(page and page.to, n == 125 and 1 or nil, "fish " .. n)
    end
  end)

  -- "No page can dead-end on LEAD data" (gdd.md:463), and a sample is one too (docs/research/forever-fishing.md:13).
  T.it("does so for one that only a Forever sample gives the page as well", function()
    local codex = Codex.new() -- Mount Hyjal: 13758 Raw Redgill and 13889 Raw Whitescale Salmon, both of the samples
    for n = 1, 151 do
      local _, page, _, optional = catch(codex, fish({ item = 13758 }), 2482)
      T.deepEq(optional, n == 150 and { 13889 } or {}, "fish " .. n)
      T.deepEq(page, n == 150 and { id = "hyjal", from = 0, to = 1 } or nil, "fish " .. n)
    end
    T.eq(Codex.pageView(codex, "hyjal").missing, nil)
  end)

  T.it("leaves no page of the game without a way to both stars, whatever bites there", function()
    for _, page in ipairs(ns.Pages.all) do
      local codex, other = Codex.new(), nil
      for _, id in ipairs({ FRENZY, SAGEFISH, 8959, 6308 }) do
        if not page.info[id] then other = id end
      end
      for _ = 1, 150 do catch(codex, fish({ item = other, grade = HEFTY }), page.maps[1]) end
      T.eq(codex.pages[page.id].stars, 2, page.id)
    end
  end)

  T.it("never does once it was caught there, be it at the 149th fish", function()
    local codex = Codex.new()
    for _ = 1, 148 do catch(codex, fish({ item = FRENZY }), LOCH_MODAN) end
    local _, page = catch(codex, fish({ item = SAGEFISH }), LOCH_MODAN)
    T.eq(page.to, 1)
    for n = 150, 310 do
      local _, star, _, optional = catch(codex, fish({ item = FRENZY, grade = HEFTY }), LOCH_MODAN)
      T.deepEq({ optional, star }, { {} }, "fish " .. n)
    end
    _, page = catch(codex, fish({ item = SAGEFISH, grade = HEFTY }), LOCH_MODAN)
    T.eq(page.to, 2, "it is still asked for at Hefty")
  end)

  T.it("never does at the very fish that would have made it so", function()
    for _, case in ipairs({ { 149, nil }, { 124, -25 } }) do
      local codex, others, talent = Codex.new(), case[1], case[2]
      for _ = 1, others do catch(codex, fish({ item = FRENZY, grade = HEFTY }), LOCH_MODAN, talent) end
      local _, page, _, optional = catch(codex, fish({ item = SAGEFISH }), LOCH_MODAN, talent)
      T.deepEq({ optional, page }, { {}, { id = "lochmodan", from = 0, to = 1 } }, "after " .. others)
      _, page, _, optional = catch(codex, fish({ item = SAGEFISH, grade = HEFTY }), LOCH_MODAN, talent)
      T.deepEq({ optional, page }, { {}, { id = "lochmodan", from = 1, to = 2 } }, "after " .. others)
    end
  end)

  -- [T] A page that asks for no fish any more wants one of any kind, and a Hefty one for the second star.
  T.it("does so with the others of its page, and then any fish brings the stars, listed there or not", function()
    local codex = Codex.new()
    for n = 1, 150 do
      local pay, page, _, optional = catch(codex, fish({ grade = RUNT }), LOCH_MODAN)
      T.deepEq(optional, n == 150 and { FRENZY, SAGEFISH } or {}, "fish " .. n)
      T.deepEq(page or {}, n == 150 and { id = "lochmodan", from = 0, to = 1 } or {}, "fish " .. n)
      T.deepEq(pay, n == 150 and { 150, 250 } or n == 1 and { 50, 40 } or { 0, 0 }, "fish " .. n)
    end
    local _, page = catch(codex, fish({ grade = SOUND }), LOCH_MODAN)
    T.eq(page, nil)
    local pay
    pay, page = catch(codex, fish({ grade = HEFTY }), LOCH_MODAN)
    T.deepEq({ pay, page }, { { 300, 500 }, { id = "lochmodan", from = 1, to = 2 } })
    pay, page = catch(codex, fish({ grade = LUNKER }), LOCH_MODAN)
    T.deepEq({ pay, page }, { { 0, 0 } })
  end)

  T.it("leaves the stars to the fish that remain, and the second still wants each of those at Hefty (gdd.md:464)", function()
    local codex, BARRENS = Codex.new(), 1413
    catch(codex, fish({ item = 6361, grade = SOUND }), BARRENS)
    for _ = 1, 148 do catch(codex, fish({ item = 6522, grade = HEFTY }), BARRENS) end
    local _, page, _, optional = catch(codex, fish({ item = 6522, grade = LUNKER }), BARRENS)
    T.deepEq({ optional, page }, { { 6358, 6359 }, { id = "barrens", from = 0, to = 1 } })
    _, page = catch(codex, fish({ item = MACKEREL, grade = LUNKER }), BARRENS)
    T.eq(page, nil, "a fish it does not ask for")
    _, page = catch(codex, fish({ item = 6361, grade = HEFTY }), BARRENS)
    T.deepEq(page, { id = "barrens", from = 1, to = 2 })
  end)

  T.it("brings both stars at once when the fish that remain are Hefty", function()
    local codex, pay, page = Codex.new(), nil, nil
    for _ = 1, 150 do pay, page = catch(codex, fish({ item = FRENZY, grade = HEFTY }), LOCH_MODAN) end
    T.deepEq({ pay, page }, { { 150 + 300, 250 + 500 }, { id = "lochmodan", from = 0, to = 2 } })
  end)

  -- gdd.md:249 (K70): history is no proof that the fish is not there.
  T.it("counts no fish from the old captures, none of another page, and nothing that is no fish", function()
    local codex = Codex.new()
    for _ = 1, 150 do
      T.deepEq(select(4, Codex.record(codex, { item = FRENZY }, at(LOCH_MODAN), false)), {})
      Codex.count(codex, 6301, at(LOCH_MODAN), true) -- 6301 Old Teamster's Skull
      catch(codex, fish({ item = FRENZY }), 1437)
    end
    for n = 1, 150 do
      local optional = select(4, catch(codex, fish({ item = FRENZY }), LOCH_MODAN))
      T.deepEq(optional, n == 150 and { SAGEFISH } or {}, "fish " .. n)
    end
  end)

  T.it("counts every live fish there, a Bloated, a seasonal and an unknown one too", function()
    local codex = Codex.new()
    for n = 1, 150 do
      local _, _, _, optional = catch(codex, fish({ item = ({ 6643, SQUID, 990001 })[n % 3 + 1], grade = RUNT }), LOCH_MODAN)
      T.deepEq(optional, n == 150 and { FRENZY, SAGEFISH } or {}, "fish " .. n)
    end
  end)

  T.it("goes on counting after a save and a load", function()
    local codex = Codex.new()
    for n = 1, 150 do
      codex = ns.Util.deepCopy(codex)
      T.deepEq(Codex.repair(codex), {})
      local optional = select(4, catch(codex, fish({ item = FRENZY }), LOCH_MODAN))
      T.deepEq(optional, n == 150 and { SAGEFISH } or {}, "fish " .. n)
    end
    T.deepEq(codex.pages.lochmodan, { stars = 1, seen = { [FRENZY] = SOUND }, best = { [FRENZY] = 88 }, n = 150, opt = { [SAGEFISH] = true } })
  end)

  -- A later version can ask a page for one fish more. What was earned stays, and the new one heals like any other.
  T.it("takes no star away, and pays none twice, when a later list asks for one more", function()
    local own = W.loadAddon((W.new()))
    local page, codex = own.Pages.byID.elwynn, own.Codex.new()
    own.Codex.record(codex, fish({ grade = HEFTY }), at(ELWYNN), true)
    page.required, page.info[MACKEREL] = { SMALLFISH, MACKEREL }, { tag = "classic" }
    T.deepEq(own.Codex.repair(codex), {})
    for n = 1, 151 do
      local view = own.Codex.pageView(codex, "elwynn")
      T.deepEq({ view.stars, view.missing }, { 2, n <= 150 and MACKEREL or nil }, "before fish " .. n)
      local _, _, star, optional = own.Codex.record(codex, fish({ grade = LUNKER }), at(ELWYNN), true)
      T.deepEq({ optional, star }, { n == 150 and { MACKEREL } or {} }, "fish " .. n)
    end
    page.required, page.info[6361] = { SMALLFISH, MACKEREL, 6361 }, { tag = "classic" }
    T.deepEq(own.Codex.missing(codex, "elwynn"), { 6361 })
    local _, _, star, optional = own.Codex.record(codex, fish(), at(ELWYNN), true)
    T.deepEq({ optional, star }, { { 6361 } }, "150 fish have come without this one as well")
    T.deepEq(own.Codex.missing(codex, "elwynn"), {}, "and the first stays optional")
  end)

  T.it("does so at the next fish for a Keeper who learns Seasoned Hand later, and stays so when he gives it up", function()
    local codex = Codex.new()
    for _ = 1, 130 do catch(codex, fish({ item = FRENZY }), LOCH_MODAN) end
    local _, page, _, optional = catch(codex, fish({ item = FRENZY }), LOCH_MODAN, -25)
    T.deepEq(optional, { SAGEFISH })
    T.eq(page.to, 1)
    _, page, _, optional = catch(codex, fish({ item = FRENZY, grade = HEFTY }), LOCH_MODAN)
    T.deepEq(optional, {})
    T.deepEq(page, { id = "lochmodan", from = 1, to = 2 }, "still not asked for")
  end)
end)

T.describe("A fish caught where the page does not list it (gdd.md:463)", function()
  T.it("is discovered there once, at its first live catch, as the species of a Bloated one too", function()
    local codex = Codex.new()
    Codex.record(codex, { item = 6361 }, at(LOCH_MODAN), false) -- 6361 Raw Rainbow Fin Albacore, from the old captures
    for i, step in ipairs({ { FRENZY, nil }, { 6361, 6361 }, { 6361, nil }, { 6643, SMALLFISH }, { SMALLFISH, nil }, { SQUID, SQUID },
      { SAGEFISH, nil } }) do
      local _, _, _, _, discovered = catch(codex, fish({ item = step[1] }), LOCH_MODAN)
      T.eq(discovered, step[2], "catch " .. i)
    end
    local _, _, _, _, discovered = catch(codex, fish(), 2524)
    T.eq(discovered, SMALLFISH, "on a page that lists none")
    _, _, _, _, discovered = catch(codex, fish(), DUROTAR)
    T.eq(discovered, nil, "an extra that the page lists")
  end)

  -- The Codex shows no fish that Data/Species.lua does not know (tests/test_codexwindow.lua). The page keeps it until that does.
  T.it("is no discovery while nobody knows the fish, and becomes one when a later version does", function()
    local own = W.loadAddon((W.new()))
    local codex = own.Codex.new()
    local _, _, page, _, discovered = own.Codex.record(codex, fish({ item = 990001 }), at(2524), true)
    T.eq(discovered, nil)
    T.deepEq(page, { id = "darkspear", from = 0, to = 1 }, "it is a live fish all the same")
    T.deepEq(own.Codex.pageView(codex, "darkspear").rows, {})
    local of = own.Species.of
    own.Species.of = function(item)
      if item == 990001 then return { id = 990001, tier = 1, lo = 20, hi = 500 }, false, true end
      return of(item)
    end
    T.deepEq(own.Codex.pageView(codex, "darkspear").rows[1], { item = 990001, caught = 1, live = 1, best = { w = 88, grade = SOUND, q = COMMON },
      grades = 4, sheens = 0, first = { map = 2524, ts = 1766600000, who = 1001 }, required = false, tag = "observed", optional = false,
      discovered = true })
  end)

  T.it("leaves nothing of it on a map without a page", function()
    local codex = Codex.new()
    local _, _, _, optional, discovered = catch(codex, fish(), NO_PAGE)
    T.deepEq({ optional, discovered }, { {} })
    T.deepEq(codex.pages, {})
  end)
end)

T.describe("The record of a species (living-barrel.md section 1)", function()
  T.it("starts in the contract's shape, and new() with every table of it", function()
    T.deepEq(Codex.new(), { species = {}, pages = {}, counts = {}, live = {}, maps = {} })
    local codex = Codex.new()
    Codex.record(codex, fish({ grade = PRIZE, sheen = "Ghost", w = 180, q = EPIC }), at(ELWYNN), true)
    T.deepEq(codex.species, { [SMALLFISH] = { n = 1, live = 1, best = { w = 180, grade = PRIZE, q = EPIC }, grades = 16, sheens = 4,
      first = { map = ELWYNN, ts = 1766600000, who = 1001 }, paid = true } })
    T.deepEq(codex.pages, { elwynn = { stars = 2, seen = { [SMALLFISH] = PRIZE }, best = { [SMALLFISH] = 180 } } })
  end)

  T.it("keeps the best weight, grade and tier apart, and the first catch's place and time", function()
    local codex = Codex.new()
    catch(codex, fish({ grade = HEFTY, w = 124, q = COMMON }), NO_PAGE)
    catch(codex, fish({ grade = SOUND, w = 90, q = RARE }), ELWYNN)
    Codex.record(codex, fish({ grade = RUNT, w = 300, q = UNCOMMON }), { map = DUN_MOROGH, ts = 1766600500, who = 2002 }, true)
    local record = codex.species[SMALLFISH]
    T.deepEq(record.best, { w = 300, grade = HEFTY, q = RARE })
    T.deepEq(record.first, { map = NO_PAGE, ts = 1766600000, who = 1001 })
    T.eq(record.n, 3)
    T.eq(record.live, 3)
  end)

  T.it("writes the place and time into a record that counted nothing yet", function()
    local codex = Codex.new()
    codex.species[SMALLFISH] = { n = 0, live = 0, best = { w = 0, grade = 0, q = 0 }, grades = 0, sheens = 0, first = { map = 0, ts = 0, who = 0 }, paid = false }
    Codex.record(codex, { item = SMALLFISH }, at(DUN_MOROGH, 1766600500), false)
    T.deepEq(codex.species[SMALLFISH].first, { map = DUN_MOROGH, ts = 1766600500, who = 0 })
  end)

  T.it("keeps each page's own best grade and weight, for a fish the page does not list too", function()
    local codex = Codex.new()
    catch(codex, fish({ grade = HEFTY, w = 124 }))
    catch(codex, fish({ grade = SLIGHT, w = 150 }))
    catch(codex, fish({ grade = RUNT, w = 20 }))
    catch(codex, fish({ grade = SOUND, w = 90 }), DUN_MOROGH)
    catch(codex, fish({ item = 8365, grade = PRIZE, w = 1200 }), DUN_MOROGH)
    T.deepEq(codex.pages.elwynn, { stars = 2, seen = { [SMALLFISH] = HEFTY }, best = { [SMALLFISH] = 150 } })
    T.deepEq(codex.pages.dunmorogh, { stars = 1, seen = { [SMALLFISH] = SOUND, [8365] = PRIZE }, best = { [SMALLFISH] = 90, [8365] = 1200 } })
  end)

  -- Grade g is 2^(g-1); Opaline 1, Gleam 2, Ghost 4.
  T.it("marks each grade and each sheen once", function()
    local grades = { 1, 2, 4, 8, 16, 32, 64 }
    for grade, bit in ipairs(grades) do
      local codex = Codex.new()
      catch(codex, fish({ grade = grade }))
      catch(codex, fish({ grade = grade }))
      T.eq(codex.species[SMALLFISH].grades, bit, "grade " .. grade)
      T.eq(codex.species[SMALLFISH].sheens, 0, "no sheen")
    end
    for sheen, bit in pairs({ Opaline = 1, Gleam = 2, Ghost = 4 }) do
      local codex = Codex.new()
      catch(codex, fish({ sheen = sheen }))
      catch(codex, fish({ sheen = sheen }))
      T.eq(codex.species[SMALLFISH].sheens, bit, sheen)
    end
    local codex = Codex.new()
    for _, grade in ipairs({ LUNKER, RUNT, SOUND, LUNKER, RUNT }) do catch(codex, fish({ grade = grade, sheen = "Gleam" })) end
    catch(codex, fish({ sheen = "Opaline" }))
    T.eq(codex.species[SMALLFISH].grades, 69, "1 + 4 + 64")
    T.eq(codex.species[SMALLFISH].sheens, 3, "2 + 1")
  end)

  T.it("tells the account's first of a species, of its grade and of its sheen", function()
    local codex = Codex.new()
    local steps = {
      { fish(), { species = true, grade = true, sheen = false } },
      { fish(), { species = false, grade = false, sheen = false } },
      { fish({ sheen = "Gleam" }), { species = false, grade = false, sheen = true } },
      { fish({ grade = HEFTY, sheen = "Gleam" }), { species = false, grade = true, sheen = false } },
      { fish({ item = MACKEREL, grade = HEFTY, sheen = "Gleam" }), { species = true, grade = true, sheen = true } },
    }
    for i, step in ipairs(steps) do
      local _, _, firsts = catch(codex, step[1])
      T.deepEq(firsts, step[2], "catch " .. i)
    end
  end)

  T.it("counts a Bloated fish as its parent (gdd.md:271)", function()
    local codex = Codex.new()
    catch(codex, fish())
    local pay, _, firsts = catch(codex, fish({ item = 6643 }))
    T.deepEq(pay, { 0, 0 })
    T.eq(firsts.species, false)
    T.eq(codex.species[SMALLFISH].n, 2)
    T.eq(codex.species[6643], nil)
  end)
end)

-- The roll gives every live fish a grade. A caller that forgets it must not use up the species' one reward.
T.describe("A live fish without a grade", function()
  T.it("is refused before anything is written, and the species is still paid at its next catch", function()
    for _, case in ipairs({ { ELWYNN, { 75, 80 } }, { NO_PAGE, { 50, 40 } }, { false, { 50, 40 } } }) do
      local map, pay = case[1], case[2]
      local codex = Codex.new()
      local function refused(before)
        for _, bad in ipairs({ false, 0, 8, 2.5, -1, 0 / 0, "4" }) do -- false: none at all
          local unit, why = fish(), "grade " .. tostring(bad) .. ", map " .. tostring(map)
          unit.grade = bad or nil
          T.raises(function() Codex.record(codex, unit, at(map), true) end, "a live fish needs its grade", why)
          T.deepEq(codex, before, why)
        end
      end
      refused(Codex.new())
      T.deepEq(catch(codex, fish(), map), pay, "map " .. tostring(map))
      refused(ns.Util.deepCopy(codex))
    end
  end)
end)

-- K70 (gdd.md:249): history fills counts and firsts. It pays nothing and touches no page.
T.describe("A fish seeded from the old captures", function()
  local function seed(codex, unit, where) return Codex.record(codex, unit, where or at(ELWYNN), false) end

  T.it("counts, and pays nothing; then its first live catch pays the species and the star", function()
    local codex = Codex.new()
    for i = 1, 3 do
      local _, paid, page = seed(codex, fish({ grade = HEFTY }), at(ELWYNN, 1766000000 + i))
      T.eq(paid, false, "seed " .. i)
      T.eq(page, nil, "seed " .. i)
    end
    T.eq(codex.species[SMALLFISH].n, 3)
    T.eq(codex.species[SMALLFISH].live, 0)
    T.deepEq(codex.pages, {})
    local pay, page, firsts = catch(codex, fish())
    T.deepEq(pay, { 75, 80 }, "50 + 25 Glimmer, 40 + 40 XP")
    T.deepEq(page, { id = "elwynn", from = 0, to = 1 }, "the seeded Hefty gives no second star")
    T.eq(firsts.species, false, "the account's first ever was the seeded one")
    T.eq(codex.species[SMALLFISH].n, 4)
    T.eq(codex.species[SMALLFISH].live, 1)
    T.eq(codex.species[SMALLFISH].first.ts, 1766000001)
    T.deepEq((catch(codex, fish())), { 0, 0 }, "a second live catch")
  end)

  T.it("fills n and first alone when it was not rolled", function()
    local codex = Codex.new()
    local firsts = seed(codex, { item = SMALLFISH }, { map = ELWYNN, ts = 1766000000 })
    T.deepEq(firsts, { species = true, grade = false, sheen = false })
    T.deepEq(codex.species, { [SMALLFISH] = { n = 1, live = 0, best = { w = 0, grade = 0, q = 0 }, grades = 0, sheens = 0,
      first = { map = ELWYNN, ts = 1766000000, who = 0 }, paid = false } })
  end)

  T.it("is refused before anything is written when its grade is none of the seven", function()
    local codex = Codex.new()
    for _, bad in ipairs({ 0, 8, 2.5, false }) do
      T.raises(function() seed(codex, fish({ grade = bad })) end, "no such grade", tostring(bad))
      T.deepEq(codex, Codex.new(), tostring(bad))
    end
  end)

  -- `old` keeps apart what history marked, so that R2's feats can pay no XP for it (feats.md K203).
  T.it("fills best and the marks when it was rolled, and remembers which marks were history's", function()
    local codex = Codex.new()
    seed(codex, fish({ grade = PRIZE, w = 180, q = EPIC, sheen = "Ghost" }))
    seed(codex, fish({ grade = SOUND, w = 88 }))
    seed(codex, fish({ grade = SOUND, w = 90 }))
    local record = codex.species[SMALLFISH]
    T.eq(record.first.who, 0, "nobody knows whose fish it was (living-barrel.md section 7)")
    T.deepEq(record.best, { w = 180, grade = PRIZE, q = EPIC })
    T.eq(record.grades, 20, "4 + 16")
    T.eq(record.sheens, 4)
    T.deepEq(record.old, { grades = 20, sheens = 4 })
    local _, _, firsts = catch(codex, fish({ grade = PRIZE, sheen = "Gleam" }))
    T.deepEq(firsts, { species = false, grade = false, sheen = true })
    catch(codex, fish({ grade = RUNT }))
    T.eq(record.grades, 21)
    T.eq(record.sheens, 6)
    T.deepEq(record.old, { grades = 20, sheens = 4 }, "a live catch adds nothing to it")
  end)

  T.it("claims no mark that a live fish made first", function()
    local codex = Codex.new()
    catch(codex, fish({ sheen = "Gleam" }))
    seed(codex, fish({ sheen = "Gleam" }))
    T.eq(codex.species[SMALLFISH].old, nil)
    seed(codex, fish({ grade = HEFTY, sheen = "Gleam" }))
    T.deepEq(codex.species[SMALLFISH].old, { grades = 8, sheens = 0 })
  end)

  T.it("saves 0 where the old capture gives no sound place or time", function()
    for _, odd in ipairs({ "<secret>", -1, 1.5, 0 / 0, 1 / 0, 2 ^ 53, {}, true }) do
      local codex = Codex.new()
      seed(codex, { item = SMALLFISH }, { map = odd, ts = odd, who = odd })
      T.deepEq(codex.species[SMALLFISH].first, { map = 0, ts = 0, who = 0 }, tostring(odd))
      T.deepEq(codex.maps, {}, tostring(odd))
    end
  end)
end)

-- own#decided-ground-rules-2026-12-01: seasonal fish carry no power. gdd.md:480: they stay outside every completion total.
T.describe("A seasonal fish", function()
  T.it("is recorded like any other, and pays nothing", function()
    for _, item in ipairs({ SQUID, BASS }) do
      local codex = Codex.new()
      for i = 1, 2 do
        local _, paid, page = Codex.record(codex, fish({ item = item, grade = HEFTY, w = 700 }), at(ELWYNN), true)
        T.eq(paid, false, item .. ", catch " .. i)
        T.eq(page, nil)
      end
      T.deepEq(codex.species[item], { n = 2, live = 2, best = { w = 700, grade = HEFTY, q = COMMON }, grades = 8, sheens = 0,
        first = { map = ELWYNN, ts = 1766600000, who = 1001 }, paid = false })
      T.deepEq({ Codex.reward(true, nil, item) }, { 0, 0 }, "whatever the caller says")
    end
  end)
end)

T.describe("A fish the addon does not know yet", function()
  T.it("is recorded and paid as a new species (K12 leaves out only the seasonal ones)", function()
    local codex = Codex.new()
    T.deepEq((catch(codex, fish({ item = 990001 }))), { 50, 40 })
    T.deepEq((catch(codex, fish({ item = 990001 }))), { 0, 0 })
    T.eq(codex.species[990001].n, 2)
  end)
end)

-- living-barrel.md section 7. 6301 Old Teamster's Skull and 3820 Stranglekelp are rows of Data/Catalog.lua.
local SKULL, KELP = 6301, 3820

T.describe("Codex.count", function()
  T.it("counts each unit that is no fish, its live ones apart, and leaves the fish alone", function()
    local codex = Codex.new()
    Codex.count(codex, SKULL, at(ELWYNN), false)
    Codex.count(codex, SKULL, at(ELWYNN), false)
    for _ = 1, 2 do Codex.count(codex, SKULL, at(NO_PAGE), true) end
    Codex.count(codex, KELP, at(ELWYNN), false)
    T.deepEq(codex.counts, { [SKULL] = 4, [KELP] = 1 })
    T.deepEq(codex.live, { [SKULL] = 2 })
    T.deepEq(codex.species, {})
    T.deepEq(codex.pages, {})
  end)

  T.it("does not count a unit without an item ID, such as money", function()
    for _, none in ipairs({ false, 0, "<secret>" }) do
      local codex = Codex.new()
      Codex.count(codex, none or nil, at(ELWYNN), true)
      T.deepEq(codex, Codex.new(), tostring(none))
    end
  end)
end)

T.describe("The counts of each map", function()
  T.it("hold every kind of unit, live ones and Lunkers apart, with and without the seasonal fish", function()
    local codex = Codex.new()
    Codex.record(codex, { item = SMALLFISH }, at(ELWYNN), false)
    Codex.record(codex, fish({ grade = LUNKER }), at(ELWYNN), false)
    Codex.count(codex, SKULL, at(ELWYNN), false)
    Codex.count(codex, SKULL, at(ELWYNN), true)
    Codex.record(codex, fish(), at(ELWYNN), true)
    Codex.record(codex, fish({ grade = LUNKER }), at(ELWYNN), true)
    Codex.record(codex, fish({ item = SQUID }), at(ELWYNN), true)
    Codex.record(codex, fish({ item = BASS, grade = LUNKER }), at(ELWYNN), true)
    Codex.record(codex, fish({ item = SQUID }), at(ELWYNN), false)
    Codex.record(codex, fish({ item = BASS }), at(NO_PAGE), true)
    T.deepEq(codex.maps, {
      [ELWYNN] = { n = 9, live = 5, lunkers = 3, plain = { n = 6, live = 3, lunkers = 2 } },
      [NO_PAGE] = { n = 1, live = 1, lunkers = 0, plain = { n = 0, live = 0, lunkers = 0 } },
    })
  end)

  T.it("leave out a unit without a map", function()
    for _, map in ipairs({ false, 0 }) do
      local codex = Codex.new()
      Codex.record(codex, fish(), at(map), true)
      Codex.count(codex, SKULL, at(map), true)
      T.deepEq(codex.maps, {}, tostring(map))
      T.eq(codex.species[SMALLFISH].n, 1)
      T.eq(codex.counts[SKULL], 1)
    end
  end)
end)

T.describe("Codex.pageView", function()
  T.it("shows an untouched page: no star, each fish still to catch, the required ones first", function()
    local codex = Codex.new()
    T.deepEq(Codex.pageView(codex, "durotar"), { id = "durotar", name = "Durotar", stars = 0, missing = MACKEREL, rows = {
      { item = MACKEREL, caught = 0, live = 0, best = NOTHING, grades = 0, sheens = 0, required = true, tag = "classic", optional = false,
        discovered = false },
      { item = SMALLFISH, caught = 0, live = 0, best = NOTHING, grades = 0, sheens = 0, required = false, tag = "sampled", optional = false,
        discovered = false },
    } })
    T.deepEq(codex, Codex.new(), "a look writes nothing")
  end)

  T.it("shows what the account has caught, wherever that was, and the page's own stars", function()
    local codex = Codex.new()
    Codex.record(codex, { item = MACKEREL }, at(DUROTAR), false)
    catch(codex, fish({ item = MACKEREL, grade = SOUND, w = 90, sheen = "Gleam" }), DUROTAR)
    catch(codex, fish({ item = MACKEREL, grade = PRIZE, w = 250, q = UNCOMMON }), NO_PAGE)
    local view = Codex.pageView(codex, "durotar")
    T.eq(view.stars, 1)
    T.eq(view.missing, nil)
    T.deepEq(view.rows[1], { item = MACKEREL, caught = 3, live = 2, best = { w = 250, grade = PRIZE, q = UNCOMMON }, grades = 20, sheens = 2,
      first = { map = DUROTAR, ts = 1766600000, who = 0 }, required = true, tag = "observed", optional = false, discovered = false })
  end)

  -- gdd.md:249: a seeded fish is in the Codex, but only a live catch on the page brings its star.
  T.it("still names a fish as missing that was only seeded, or only caught elsewhere", function()
    local codex = Codex.new()
    Codex.record(codex, fish(), at(ELWYNN), false)
    catch(codex, fish(), DUN_MOROGH)
    local view = Codex.pageView(codex, "elwynn")
    T.eq(view.rows[1].caught, 2)
    T.eq(view.stars, 0)
    T.eq(view.missing, SMALLFISH)
    T.eq(Codex.pageView(codex, "dunmorogh").missing, nil)
  end)

  T.it("names the first of the required fish still missing, in the page's order", function()
    local own = W.loadAddon((W.new()))
    own.Pages.byID.durotar.required = { MACKEREL, SMALLFISH, 6361 }
    own.Pages.byID.durotar.also = {}
    local codex = own.Codex.new()
    for _, step in ipairs({ { SMALLFISH, MACKEREL }, { MACKEREL, 6361 }, { 6361, nil } }) do
      own.Codex.record(codex, fish({ item = step[1] }), at(DUROTAR), true)
      T.eq(own.Codex.pageView(codex, "durotar").missing, step[2], "after " .. step[1])
    end
  end)

  -- What a row says of its page: { item, tag, required, optional, discovered }.
  local function marks(codex, id)
    local out = {}
    for i, row in ipairs(Codex.pageView(codex, id).rows) do out[i] = { row.item, row.tag, row.required, row.optional, row.discovered } end
    return out
  end

  -- gdd.md:463: a fish is "observed" on the page where this account caught it live, not on the others.
  T.it("tells where each row comes from, and which fish the page no longer asks for", function()
    local codex = Codex.new()
    T.deepEq(marks(codex, "lochmodan"), { { FRENZY, "classic", true, false, false }, { SAGEFISH, "classic", true, false, false } })
    T.deepEq(marks(codex, "alterac"), { { 21153, "classic", true, false, false }, { 8365, "sampled", false, false, false } })
    Codex.record(codex, fish({ item = SAGEFISH }), at(LOCH_MODAN), false)
    catch(codex, fish({ item = SAGEFISH }), NO_PAGE)
    catch(codex, fish({ item = 8365 }), 1416)
    for _ = 1, 150 do catch(codex, fish({ item = FRENZY }), LOCH_MODAN) end
    T.deepEq(marks(codex, "lochmodan"), { { FRENZY, "observed", true, false, false }, { SAGEFISH, "classic", false, true, false } })
    T.deepEq(marks(codex, "alterac"), { { 21153, "classic", true, false, false }, { 8365, "observed", false, false, false } })
    catch(codex, fish({ item = SAGEFISH }), LOCH_MODAN)
    T.deepEq(marks(codex, "lochmodan")[2], { SAGEFISH, "observed", false, true, false }, "found late, it is still not asked for")
  end)

  T.it("still says that a fish turned optional when a later version lists it otherwise", function()
    local own = W.loadAddon((W.new()))
    local page, codex = own.Pages.byID.lochmodan, Codex.new()
    for _ = 1, 150 do catch(codex, fish({ item = FRENZY }), LOCH_MODAN) end
    catch(codex, fish({ item = SAGEFISH }), LOCH_MODAN)
    page.required, page.also = { FRENZY }, { SAGEFISH }
    local row = own.Codex.pageView(codex, "lochmodan").rows[2]
    T.deepEq({ row.item, row.required, row.optional, row.discovered }, { SAGEFISH, false, true, false })
    page.also = {}
    row = own.Codex.pageView(codex, "lochmodan").rows[2]
    T.deepEq({ row.item, row.required, row.optional, row.discovered }, { SAGEFISH, false, true, true })
  end)

  T.it("shows each fish discovered there once, after the page's own and by ascending ID, and never as missing", function()
    local codex = Codex.new()
    for _, item in ipairs({ SQUID, SMALLFISH, 6643, SMALLFISH, 990001 }) do catch(codex, fish({ item = item, w = 70 }), LOCH_MODAN) end
    T.deepEq(marks(codex, "lochmodan"), { { FRENZY, "classic", true, false, false }, { SAGEFISH, "classic", true, false, false },
      { SMALLFISH, "observed", false, false, true }, { SQUID, "observed", false, false, true } })
    T.deepEq(Codex.missing(codex, "lochmodan"), { FRENZY, SAGEFISH })
    T.deepEq(Codex.pageView(codex, "lochmodan").rows[3], { item = SMALLFISH, caught = 3, live = 3, best = { w = 70, grade = SOUND, q = COMMON },
      grades = 4, sheens = 0, first = { map = LOCH_MODAN, ts = 1766600000, who = 1001 }, required = false, tag = "observed", optional = false,
      discovered = true })
  end)

  T.it("has no view of a page that there is not", function()
    T.eq(Codex.pageView(Codex.new(), "searinggorge"), nil)
  end)
end)

T.describe("Codex.missing", function()
  T.it("names all the fish that a page still asks for, in its order", function()
    local codex = Codex.new()
    T.deepEq(Codex.missing(codex, "barrens"), { 6361, 6522, 6358, 6359 }) -- docs/research/forever-fishing.md:183, :188, :203
    T.deepEq(codex, Codex.new(), "a look writes nothing")
    catch(codex, fish({ item = 6522 }), 1413)
    catch(codex, fish(), 1413)
    T.deepEq(Codex.missing(codex, "barrens"), { 6361, 6358, 6359 })
    T.eq(Codex.pageView(codex, "barrens").missing, 6361, "the first of them")
    for _ = 1, 148 do catch(codex, fish({ item = 6522 }), 1413) end
    T.deepEq(Codex.missing(codex, "barrens"), {}, "after 150 fish")
    T.eq(Codex.pageView(codex, "barrens").missing, nil)
    T.deepEq(Codex.missing(codex, "darkspear"), {}, "a page that lists none")
  end)

  T.it("has no list for a page that there is not", function()
    T.eq(Codex.missing(Codex.new(), "searinggorge"), nil)
  end)
end)

-- The catalogue's 29 raw fish (docs/research/forever-fishing.md:180-204, :225) without the two seasonal ones.
local ALL = { 4603, 6289, 6291, 6303, 6308, 6317, 6358, 6359, 6361, 6362, 6458, 6522, 8365, 8959, 13422, 13754, 13757, 13758,
  13759, 13760, 13888, 13889, 13890, 13893, 21071, 21153, 251524 }

local function items(rows)
  local out = {}
  for i, row in ipairs(rows) do out[i] = row.item end
  return out
end

T.describe("Codex.speciesView and Codex.summary", function()
  T.it("list the 27 fish in ascending order and the two seasonal ones apart, none of them caught", function()
    local codex = Codex.new()
    local view = Codex.speciesView(codex)
    T.deepEq(items(view.rows), ALL)
    T.deepEq(items(view.seasons), { SQUID, BASS })
    for _, rows in pairs(view) do
      for _, row in ipairs(rows) do
        T.deepEq(row, { item = row.item, caught = 0, live = 0, best = NOTHING, grades = 0, sheens = 0, required = false })
      end
    end
    T.deepEq(Codex.summary(codex), { caught = 0, total = 27 })
    T.deepEq(codex, Codex.new(), "a look writes nothing")
  end)

  T.it("count a seeded species, and neither a seasonal fish nor an unknown one", function()
    local codex = Codex.new()
    Codex.record(codex, { item = SMALLFISH }, at(ELWYNN), false)
    catch(codex, fish({ item = 251524, grade = HEFTY, w = 100 }))
    catch(codex, fish({ item = 251524 }))
    catch(codex, fish({ item = SQUID, w = 400 }))
    catch(codex, fish({ item = 990001 }))
    T.deepEq(Codex.summary(codex), { caught = 2, total = 27 })
    local view = Codex.speciesView(codex)
    T.deepEq(items(view.rows), ALL)
    T.eq(view.rows[3].caught, 1)
    T.eq(view.rows[3].live, 0)
    T.deepEq(view.rows[27], { item = 251524, caught = 2, live = 2, best = { w = 100, grade = HEFTY, q = COMMON }, grades = 12, sheens = 0,
      first = { map = ELWYNN, ts = 1766600000, who = 1001 }, required = false })
    T.eq(view.seasons[1].caught, 1)
    T.eq(view.seasons[1].best.w, 400)
    T.eq(view.seasons[2].caught, 0)
  end)

  T.it("hand out copies, so nothing a window does reaches the save", function()
    local codex = Codex.new()
    catch(codex, fish())
    codex.species[SMALLFISH].best.later = { 1 }
    local before = ns.Util.deepCopy(codex)
    for _, row in ipairs({ Codex.speciesView(codex).rows[3], Codex.pageView(codex, "elwynn").rows[1] }) do
      T.eq(row.item, SMALLFISH)
      row.best.w, row.first.map, row.best.later[1] = 9999, 9999, 9999
    end
    T.deepEq(codex, before)
  end)
end)

-- A codex with something in every field: history, live catches, a seasonal fish, two pages, non-fish and maps.
local function lived()
  local codex = Codex.new()
  Codex.record(codex, fish({ grade = PRIZE, w = 180, sheen = "Ghost", q = EPIC }), at(NO_PAGE, 1766000000), false)
  Codex.record(codex, { item = MACKEREL }, at(DUROTAR, 1766000000), false)
  catch(codex, fish({ grade = HEFTY, w = 124 }))
  catch(codex, fish({ grade = SOUND }), DUN_MOROGH)
  catch(codex, fish({ item = SQUID, w = 400 }))
  Codex.count(codex, SKULL, at(ELWYNN), false)
  Codex.count(codex, SKULL, at(ELWYNN), true)
  return codex
end

T.describe("Codex.repair", function()
  T.it("leaves a sound codex as it is, a third star and what a later version added included", function()
    for _, codex in ipairs({ Codex.new(), lived() }) do
      local before = ns.Util.deepCopy(codex)
      T.deepEq(Codex.repair(codex), {})
      T.deepEq(codex, before)
    end
    local codex = lived()
    catch(codex, fish({ grade = LUNKER, q = LEGENDARY, w = 260 }))
    codex.pages.elwynn.stars, codex.pages.elwynn.legend, codex.pages.i48 = 3, 12, { stars = 1, seen = {}, best = {}, opt = { [6303] = true } }
    codex.species[SMALLFISH].tag, codex.finds, codex.species.later, codex.pages[5] = "observed", { [SKULL] = 1 }, 5, 7
    local before = ns.Util.deepCopy(codex)
    T.deepEq(Codex.repair(codex), {})
    T.deepEq(codex, before)
    T.deepEq((catch(codex, fish({ grade = PRIZE }))), { 0, 0 }, "a page with its Legend pays no lower star")
    T.eq(codex.pages.elwynn.stars, 3)
    T.deepEq((catch(codex, fish({ item = MACKEREL }), NO_PAGE)), { 50, 40 })
  end)

  -- living-barrel.md section 7: a lost table comes back empty.
  T.it("puts an empty table where one is lost, and leaves the others alone", function()
    for _, name in ipairs({ "species", "pages", "counts", "live", "maps" }) do
      for _, odd in ipairs({ false, 7, "x" }) do
        local codex, want = lived(), lived()
        codex[name], want[name] = odd or nil, {}
        T.deepEq(Codex.repair(codex), { "codex." .. name .. " was damaged: now a new one" })
        T.deepEq(codex, want)
      end
    end
  end)

  -- The entry proves one catch. Whether it was paid is lost, and no repair may let a species pay twice.
  T.it("puts a record in place of a species that is no table: caught once, and never paid again", function()
    local codex = lived()
    catch(codex, fish({ item = 8365 }), NO_PAGE)
    codex.species[8365] = 5
    T.deepEq(Codex.repair(codex), { "codex.species.8365 was damaged: now a new one" })
    T.deepEq(codex.species[8365], { n = 1, live = 0, best = NOTHING, grades = 0, sheens = 0, first = { map = 0, ts = 0, who = 0 }, paid = true })
    T.deepEq(Codex.summary(codex), { caught = 3, total = 27 }, "still in the Codex")
    T.deepEq((catch(codex, fish({ item = 8365 }), NO_PAGE)), { 0, 0 })
    T.eq(Codex.TUNABLE.provisional, true, "a rule of ours")
  end)

  T.it("notes the damage in ascending order", function()
    local codex, want = Codex.new(), {}
    for i, id in ipairs(ALL) do
      codex.live[id], want[i] = -1, "codex.live." .. id .. " was damaged: now 0"
    end
    T.deepEq(Codex.repair(codex), want)
  end)

  -- { the damaged fields, what they become }: the least that the rest of the record proves.
  T.it("mends the numbers of a species, so that nothing pays twice", function()
    local SOUND_ONLY = { grades = 4, sheens = 0 } -- no live catch: the mark counts as history's
    local rows = {
      { { n = -3 }, { n = 2 } },
      { { n = 1 }, { n = 2 } },
      { { n = -1, live = 0, paid = false }, { n = 1, live = 0, paid = false, old = SOUND_ONLY } },
      { { live = -1 }, { live = 1 } },
      { { live = "2", paid = 1 }, { live = 0, paid = true, old = SOUND_ONLY } },
      { { n = 0.5, live = 0 / 0 }, { n = 1, live = 1 } },
      { { paid = "yes" }, { paid = true } },
      { { live = 0, paid = "yes" }, { live = 0, paid = false, old = SOUND_ONLY } },
      { { grades = -8 }, { grades = 4 } }, -- the best grade is Sound
      { { sheens = {} }, { sheens = 0 } },
      { { grades = -1, sheens = -1, old = { grades = "x", sheens = "x" } }, { grades = 4, sheens = 0, old = SOUND_ONLY } },
      { { best = 5 }, { best = { w = 0, grade = SOUND, q = 0 } } }, -- the mark is Sound's
      { { first = "x" }, { first = { map = 0, ts = 0, who = 0 } } },
      { { best = { w = 1.5, grade = 8, q = 6 } }, { best = { w = 0, grade = SOUND, q = 0 } } },
      { { best = 5, grades = {} }, { best = NOTHING, grades = 0 } },
      { { best = { w = 90, grade = LUNKER, q = LEGENDARY } }, { best = { w = 90, grade = LUNKER, q = LEGENDARY } } },
      { { first = { map = -1, ts = 1766600000 } }, { first = { map = 0, ts = 1766600000, who = 0 } } },
    }
    for i, row in ipairs(rows) do
      local codex = Codex.new()
      for _ = 1, 2 do catch(codex, fish(), NO_PAGE) end
      local want = ns.Util.deepCopy(codex)
      for field, value in pairs(row[1]) do codex.species[SMALLFISH][field] = value end
      for field, value in pairs(row[2]) do want.species[SMALLFISH][field] = value end
      Codex.repair(codex)
      T.deepEq(codex, want, "row " .. i)
    end
  end)

  T.it("pays no species again whose record is gone, while a page remembers its live catch", function()
    for _, name in ipairs({ "one record", "every record" }) do
      local codex = lived()
      if name == "one record" then codex.species[SMALLFISH] = nil else codex.species = nil end
      Codex.repair(codex)
      T.deepEq(Codex.pageView(codex, "elwynn").rows[1], { item = SMALLFISH, caught = 1, live = 1, best = { w = 124, grade = HEFTY, q = 0 },
        grades = 12, sheens = 0, first = { map = 0, ts = 0, who = 0 }, required = true, tag = "observed", optional = false,
        discovered = false }, name .. ": the view")
      local pay, _, firsts = catch(codex, fish(), NO_PAGE)
      T.deepEq(pay, { 0, 0 }, name)
      T.deepEq(firsts, { species = false, grade = false, sheen = false }, name)
      T.deepEq(codex.species[SMALLFISH], { n = 2, live = 2, best = { w = 124, grade = HEFTY, q = COMMON }, grades = 12, sheens = 0,
        first = { map = 0, ts = 0, who = 0 }, paid = true }, name .. ": what Elwynn and Dun Morogh remember, and this catch")
      T.deepEq((catch(codex, fish({ item = MACKEREL }), NO_PAGE)), { 50, 40 }, name .. ": a species no page has seen")
    end
  end)

  T.it("takes a fish that a page has a weight or a grade of for one that was caught there", function()
    local codex = lived()
    codex.species, codex.pages.elwynn.seen, codex.pages.dunmorogh = nil, nil, nil
    Codex.repair(codex)
    T.deepEq(codex.pages.elwynn, { stars = 2, seen = { [SMALLFISH] = 1, [SQUID] = 1 }, best = { [SMALLFISH] = 124, [SQUID] = 400 } })
    T.deepEq((catch(codex, fish(), NO_PAGE)), { 0, 0 })
    codex = lived()
    codex.pages.elwynn.best = nil
    Codex.repair(codex)
    T.deepEq(codex.pages.elwynn, { stars = 2, seen = { [SMALLFISH] = HEFTY, [SQUID] = SOUND }, best = { [SMALLFISH] = 0, [SQUID] = 0 } })
  end)

  -- lived(): a Prize from history, a Hefty of 124 on Elwynn and a Sound on Dun Morogh.
  T.it("takes lost marks and bests back from history's list, from each other and from the pages", function()
    local codex = lived()
    codex.species[SMALLFISH].grades, codex.species[SMALLFISH].sheens = nil, -1
    Codex.repair(codex)
    T.eq(codex.species[SMALLFISH].grades, 28, "4 + 8 + 16")
    T.eq(codex.species[SMALLFISH].sheens, 4)
    codex.species[SMALLFISH].best = nil
    Codex.repair(codex)
    T.deepEq(codex.species[SMALLFISH].best, { w = 124, grade = PRIZE, q = 0 })
    codex.species[SMALLFISH].best = { w = -1, grade = 9, q = EPIC }
    codex.species[SQUID].live = -1
    Codex.repair(codex)
    T.deepEq(codex.species[SMALLFISH].best, { w = 124, grade = PRIZE, q = EPIC })
    T.eq(codex.species[SQUID].live, 1, "Elwynn remembers a live one")
    local seeded = Codex.new()
    for _, grade in ipairs({ RUNT, PRIZE }) do Codex.record(seeded, fish({ grade = grade }), at(ELWYNN), false) end
    seeded.species[SMALLFISH].grades = nil
    Codex.repair(seeded)
    T.eq(seeded.species[SMALLFISH].grades, 17, "history's list has the Runt too")
    local lunker = Codex.new()
    catch(lunker, fish({ grade = LUNKER }), NO_PAGE)
    lunker.species[SMALLFISH].grades = "x"
    Codex.repair(lunker)
    T.eq(lunker.species[SMALLFISH].grades, 64, "only the best grade tells of it")
    local _, _, firsts = catch(codex, fish({ grade = PRIZE, sheen = "Ghost" }))
    T.deepEq(firsts, { species = false, grade = false, sheen = false })
  end)

  T.it("still pays a species that was only seeded when `paid` is lost", function()
    local codex = lived()
    codex.species[MACKEREL].paid = nil
    T.deepEq(Codex.repair(codex), { "codex.species.6303.paid was damaged: now false" })
    T.deepEq((catch(codex, fish({ item = MACKEREL }), DUROTAR)), { 75, 80 })
  end)

  T.it("pays no species that a live catch was counted for, whatever `paid` says", function()
    local codex = Codex.new()
    catch(codex, fish(), NO_PAGE)
    codex.species[SMALLFISH].paid = false
    Codex.repair(codex)
    T.deepEq((catch(codex, fish(), NO_PAGE)), { 0, 0 })
  end)

  -- feats.md K203: history pays no XP. With the list lost, every mark so far counts as history.
  T.it("takes every mark for history when the list of history's marks is damaged", function()
    for _, odd in ipairs({ 5, { grades = -1, sheens = "x" }, {} }) do
      local codex = lived()
      codex.species[SMALLFISH].old = odd
      Codex.repair(codex)
      T.deepEq(codex.species[SMALLFISH].old, { grades = 28, sheens = 4 }, "4 + 8 + 16")
    end
  end)

  T.it("takes every mark for history when no live catch was counted and the list is gone", function()
    local codex = Codex.new()
    Codex.record(codex, fish({ grade = PRIZE, sheen = "Ghost" }), at(ELWYNN), false)
    codex.species[SMALLFISH].old = nil
    T.deepEq(Codex.repair(codex), { "codex.species.6291.old was damaged: now a new one" })
    T.deepEq(codex.species[SMALLFISH].old, { grades = 16, sheens = 4 })
  end)

  T.it("gives a page with an impossible star count the stars its fish prove", function()
    for _, odd in ipairs({ 9, -1, 1.5, "2", 0 / 0, false }) do
      local codex = lived()
      codex.pages.elwynn.stars, codex.pages.dunmorogh.stars = odd, odd
      codex.pages.later = { stars = odd, seen = {}, best = {} }
      codex.pages.durotar = { stars = odd, seen = { [SMALLFISH] = HEFTY }, best = { [SMALLFISH] = 124 } }
      T.eq(#Codex.repair(codex), 4, tostring(odd))
      T.eq(codex.pages.elwynn.stars, 2, "Hefty: " .. tostring(odd))
      T.eq(codex.pages.dunmorogh.stars, 1, "Sound: " .. tostring(odd))
      T.eq(codex.pages.later.stars, 0, "a page nobody knows: " .. tostring(odd))
      T.eq(codex.pages.durotar.stars, 0, "without the Mackerel it asks for: " .. tostring(odd))
      T.deepEq((catch(codex, fish())), { 0, 0 }, "nothing is paid again")
    end
  end)

  -- 150 fish on Loch Modan, all of them Raw Loch Frenzy.
  local function healed()
    local codex = Codex.new()
    for _ = 1, 150 do catch(codex, fish({ item = FRENZY }), LOCH_MODAN) end
    return codex
  end

  -- living-barrel.md section 1: every number of a save is below 2^53.
  T.it("never counts a page's fish beyond what a save may hold", function()
    local codex = Codex.new()
    codex.pages.lochmodan = { stars = 0, seen = {}, best = {}, n = 2 ^ 53 - 1 }
    T.deepEq(Codex.repair(codex), {})
    T.deepEq(select(4, catch(codex, fish(), LOCH_MODAN)), { FRENZY, SAGEFISH })
    T.truthy(codex.pages.lochmodan.n == 2 ^ 53 - 1)
    T.deepEq(Codex.repair(codex), {})
  end)

  T.it("starts a page's count again when it is damaged, and takes back neither star nor optional fish", function()
    for _, odd in ipairs({ "x", -1, 1.5, 0 / 0, false }) do
      local codex, want = healed(), healed()
      codex.pages.lochmodan.n, want.pages.lochmodan.n = odd, 0
      T.deepEq(Codex.repair(codex), { "codex.pages.lochmodan.n was damaged: now 0" }, tostring(odd))
      T.deepEq(codex, want, tostring(odd))
    end
  end)

  -- The list is there only once fish have turned optional. No repair may make them asked for again: a paid star could come twice.
  T.it("keeps the fish of a damaged optional list optional, and pays no star again, whatever else of the page is damaged", function()
    local NEW, TRUE = "opt was damaged: now a new one", "opt.21071 was damaged: now true"
    for _, case in ipairs({ { 5, NEW }, { "x", NEW }, { false, NEW }, { { [SAGEFISH] = 1 }, TRUE }, { { [SAGEFISH] = false }, TRUE } }) do
      for _, also in ipairs({ {}, { n = "x" }, { stars = 9 }, { n = -1, stars = -1 } }) do
        local codex, want, notes = healed(), healed(), {}
        local page, name = codex.pages.lochmodan, case[2] .. (also.n and ", n" or "") .. (also.stars and ", stars" or "")
        page.opt = ns.Util.deepCopy(case[1])
        for field, value in pairs(also) do page[field] = value end
        if also.n then notes[1], want.pages.lochmodan.n = "codex.pages.lochmodan.n was damaged: now 0", 0 end
        notes[#notes + 1] = "codex.pages.lochmodan." .. case[2]
        if also.stars then notes[#notes + 1] = "codex.pages.lochmodan.stars was damaged: now 1" end
        T.deepEq(Codex.repair(codex), notes, name)
        T.deepEq(codex, want, name)
        local pay, star, _, optional = catch(codex, fish({ item = SAGEFISH, grade = RUNT }), LOCH_MODAN)
        T.deepEq({ optional, pay, star }, { {}, { 50, 40 } }, name)
        pay, star = catch(codex, fish({ item = FRENZY, grade = HEFTY }), LOCH_MODAN)
        T.deepEq({ pay, star }, { { 300, 500 }, { id = "lochmodan", from = 1, to = 2 } }, name .. ": the late Runt is not asked for")
      end
    end
  end)

  T.it("makes no fish optional that was found when it mends a lost list", function()
    local codex = Codex.new()
    catch(codex, fish({ item = SAGEFISH }), LOCH_MODAN)
    catch(codex, fish({ item = 13758 }), 2482)
    codex.pages.lochmodan.opt, codex.pages.hyjal.opt, codex.pages.later = 5, 5, { stars = 1, seen = {}, best = {}, opt = 5 }
    T.eq(#Codex.repair(codex), 3)
    T.deepEq({ codex.pages.lochmodan.opt, codex.pages.hyjal.opt, codex.pages.later.opt }, { { [FRENZY] = true }, { [13889] = true }, {} })
  end)

  -- The least that is certain: nothing in the save says that it was optional when it was found. It can be found again.
  T.it("asks for a fish again that was found late and small, when the list that let it off is lost", function()
    local codex = healed()
    catch(codex, fish({ item = SAGEFISH, grade = RUNT }), LOCH_MODAN)
    codex.pages.lochmodan.opt = 5
    Codex.repair(codex)
    T.deepEq(codex.pages.lochmodan.opt, {})
    T.eq(select(2, catch(codex, fish({ item = FRENZY, grade = HEFTY }), LOCH_MODAN)), nil)
    T.eq(select(2, catch(codex, fish({ item = SAGEFISH, grade = HEFTY }), LOCH_MODAN)).to, 2)
  end)

  -- Which fish the page asked for when a star was paid is lost: it can have let some off since, and a later version can ask for more.
  -- But the first star always took a fish, and the second a Hefty one. So these are the most that can have been paid.
  T.it("pays no star of a healed page twice when the count of its stars is damaged", function()
    local own = W.loadAddon((W.new()))
    local page = own.Pages.byID.lochmodan
    page.required, page.info[MACKEREL] = { FRENZY, SAGEFISH, MACKEREL }, { tag = "classic" } -- a later version's
    for _, item in ipairs({ FRENZY, SAGEFISH, MACKEREL }) do -- what was caught last, and small
      for _, isLost in ipairs({ false, true }) do
        for _, C in ipairs({ Codex, own.Codex }) do
          local codex, name = healed(), item .. (isLost and ", its list lost" or "") .. (C ~= Codex and ", a later version" or "")
          T.eq(select(2, catch(codex, fish({ item = FRENZY, grade = HEFTY }), LOCH_MODAN)).to, 2)
          catch(codex, fish({ item = item, grade = RUNT }), LOCH_MODAN)
          if isLost then
            codex.pages.lochmodan.opt = "x"
            C.repair(codex)
          end
          codex.pages.lochmodan.stars = "x"
          T.deepEq(C.repair(codex), { "codex.pages.lochmodan.stars was damaged: now 2" }, name)
          for _, other in ipairs({ FRENZY, SAGEFISH, MACKEREL }) do
            local _, _, star = C.record(codex, fish({ item = other, grade = HEFTY }), at(LOCH_MODAN), true)
            T.eq(star, nil, name)
          end
        end
      end
    end
  end)

  T.it("gives a healed page with a damaged count one star when nothing Hefty was caught there, and none without a fish", function()
    local codex = healed()
    codex.pages.lochmodan.stars, codex.pages.barrens = 9, { stars = 9, seen = { [SQUID] = HEFTY }, best = { [SQUID] = 400 }, opt = {} }
    Codex.repair(codex)
    T.deepEq({ codex.pages.lochmodan.stars, codex.pages.barrens.stars }, { 1, 0 })
  end)

  T.it("mends a page's fish, and keeps its stars", function()
    local codex = lived()
    local page = codex.pages.elwynn
    page.seen[SMALLFISH], page.seen[SQUID], page.best[SMALLFISH] = 8, 0, -1
    T.deepEq(Codex.repair(codex), { "codex.pages.elwynn.seen.6291 was damaged: now 1", "codex.pages.elwynn.best.6291 was damaged: now 0",
      "codex.pages.elwynn.seen.13755 was damaged: now 1" })
    T.deepEq(page, { stars = 2, seen = { [SMALLFISH] = 1, [SQUID] = 1 }, best = { [SMALLFISH] = 0, [SQUID] = 400 } })
    page.seen, page.best = nil, 5
    Codex.repair(codex)
    T.deepEq(page, { stars = 2, seen = {}, best = {} })
    T.deepEq((catch(codex, fish())), { 0, 0 }, "a star it has is not paid again")
  end)

  T.it("goes on from the live count when a total is gone", function()
    local codex = lived()
    codex.live[SKULL], codex.counts = 3, nil
    Codex.repair(codex)
    Codex.count(codex, SKULL, at(ELWYNN), true)
    T.eq(codex.counts[SKULL], 4)
    T.eq(codex.live[SKULL], 4)
  end)

  T.it("starts a page again that is no table", function()
    local codex = lived()
    codex.pages.elwynn = 5
    T.deepEq(Codex.repair(codex), { "codex.pages.elwynn was damaged: now a new one" })
    T.deepEq(codex.pages.elwynn, { stars = 0, seen = {}, best = {} })
  end)

  T.it("mends the counts, and never turns history into live units", function()
    local codex = lived()
    codex.counts[SKULL], codex.live[SKULL], codex.counts[KELP], codex.counts[4603], codex.live[4603] = -1, 1.5, "x", 1, 3
    codex.maps[ELWYNN], codex.maps[NO_PAGE].plain = 5, nil
    codex.maps[DUN_MOROGH] = { n = 1, live = 3, lunkers = -1, plain = { n = "x", live = -1, lunkers = 2 } }
    codex.maps[1420] = { n = -1, live = -1, lunkers = 0, plain = { n = 5, live = 2, lunkers = 1 } }
    codex.maps[1412] = { n = -1, live = 3, lunkers = 1, plain = { n = 5, live = 1, lunkers = 1 } } -- 2 live seasonal ones
    codex.maps[1438] = { n = -1, live = 1, lunkers = 3, plain = { n = 5, live = 1, lunkers = 0 } } -- 3 seasonal Lunkers
    Codex.repair(codex)
    T.deepEq(codex.counts, { [SKULL] = 1, [KELP] = 1, [4603] = 3 })
    T.deepEq(codex.live, { [SKULL] = 0, [4603] = 3 })
    local none = { n = 0, live = 0, lunkers = 0 }
    T.deepEq(codex.maps, { [ELWYNN] = { n = 0, live = 0, lunkers = 0, plain = none }, [NO_PAGE] = { n = 1, live = 0, lunkers = 0, plain = none },
      [DUN_MOROGH] = { n = 5, live = 3, lunkers = 2, plain = { n = 2, live = 0, lunkers = 2 } },
      [1420] = { n = 5, live = 2, lunkers = 1, plain = { n = 5, live = 2, lunkers = 1 } },
      [1412] = { n = 7, live = 3, lunkers = 1, plain = { n = 5, live = 1, lunkers = 1 } },
      [1438] = { n = 8, live = 1, lunkers = 3, plain = { n = 5, live = 1, lunkers = 0 } },
      [DUROTAR] = { n = 1, live = 0, lunkers = 0, plain = { n = 1, live = 0, lunkers = 0 } } })
  end)

  -- living-barrel.md section 1: every number of a save is below 2^53. The total of a map is worked out from its two halves.
  T.it("never makes a map's total that no save may hold", function()
    local top = 2 ^ 53 - 1
    for n, notes in pairs({ [-1] = 1, [7] = 1, [top] = 0 }) do -- damaged, less than its parts prove, and as high as it can be
      local codex = Codex.new()
      codex.maps[ELWYNN] = { n = n, live = 3, lunkers = 0, plain = { n = top, live = 1, lunkers = 0 } } -- 2 seasonal ones
      T.eq(#Codex.repair(codex), notes, "with " .. n)
      T.truthy(codex.maps[ELWYNN].n == top, "with " .. n)
      T.deepEq(Codex.repair(codex), {}, "once is enough")
    end
  end)

  -- Every value of the whole codex, one at a time, lost or replaced by what no save may hold.
  T.it("mends any one damaged value in one go, pays nothing again, and the next catch and every view work", function()
    local odd, tried = { "x", -1, 0.5, {} }, 0
    local function each(t, path, visit)
      for k, v in pairs(t) do
        path[#path + 1] = k
        visit(path)
        if type(v) == "table" then each(v, path, visit) end
        path[#path] = nil
      end
    end
    local whole = lived()
    whole.pages.lochmodan = healed().pages.lochmodan
    each(whole, {}, function(path)
      for i = 1, #odd do
        local codex = ns.Util.deepCopy(whole)
        local t, name = codex, table.concat(path, ".") .. " = " .. tostring(odd[i])
        for j = 1, #path - 1 do t = t[path[j]] end
        if not (type(odd[i]) == "table" and type(t[path[#path]]) == "table") then
          t[path[#path]] = odd[i]
          T.truthy(#Codex.repair(codex) > 0, name .. " is noted")
          T.deepEq(Codex.repair(codex), {}, name .. " again")
          if path[1] ~= "species" or #path > 1 then
            local _, paid = Codex.record(codex, fish(), at(NO_PAGE), true)
            T.eq(paid, false, name .. " pays")
          end
          for id in pairs(ns.Pages.byID) do Codex.pageView(codex, id) end
          Codex.speciesView(codex)
          Codex.count(codex, SKULL, at(ELWYNN), true)
          tried = tried + 1
        end
      end
    end)
    T.truthy(tried > 200, tried .. " tried")
  end)
end)

T.describe("A roll of ns.CatchRoll", function()
  T.it("goes in as it is", function()
    local codex, pity = Codex.new(), ns.Pity.new()
    local heaviest, grade, sheens = 0, 0, {}
    for n = 1, 40 do -- a Bloated Smallfish; the 40 hold a guaranteed Prize and a guaranteed sheen (K15)
      local roll = ns.CatchRoll.roll({ character = "First-Last", item = 6643, time = 1766600000, n = n, map = ELWYNN }, pity)
      Codex.record(codex, roll, at(ELWYNN), true)
      heaviest, grade = math.max(heaviest, roll.w), math.max(grade, roll.grade)
      if roll.sheen then sheens[roll.sheen] = true end
    end
    local record = codex.species[SMALLFISH]
    T.eq(record.live, 40)
    T.eq(record.best.w, heaviest)
    T.eq(record.best.grade, grade)
    T.truthy(grade >= PRIZE, "a Prize or better among them")
    T.eq(record.sheens, (sheens.Opaline and 1 or 0) + (sheens.Gleam and 2 or 0) + (sheens.Ghost and 4 or 0))
    T.truthy(record.sheens > 0, "a sheen among them")
    T.eq(codex.pages.elwynn.stars, 2)
    T.deepEq(Codex.repair(codex), {}, "all of it is sound")
  end)
end)

T.describe("A save and a load", function()
  T.it("bring back the same views, and the next catch goes on from there", function()
    local codex = lived()
    local loaded = ns.Util.deepCopy(codex)
    T.deepEq(Codex.repair(loaded), {})
    T.deepEq(Codex.speciesView(loaded), Codex.speciesView(codex))
    T.deepEq(Codex.pageView(loaded, "elwynn"), Codex.pageView(codex, "elwynn"))
    T.deepEq(Codex.summary(loaded), Codex.summary(codex))
    T.deepEq({ catch(loaded, fish({ item = MACKEREL }), DUROTAR) }, { catch(codex, fish({ item = MACKEREL }), DUROTAR) })
    T.deepEq(loaded, codex)
  end)
end)

-- A save that Living Barrel's own code wrote (commit 4b6f741): history, live fish in Elwynn, Durotar and on Zephras Isle, and
-- two on maps that had no page then, Westfall 1436 and Stormwind City 1453.
local function livingBarrel()
  local function tally(n, live, plain) return { n = n, live = live, lunkers = 0, plain = plain or { n = n, live = live, lunkers = 0 } } end
  return {
    species = {
      [SMALLFISH] = { n = 4, live = 4, best = { w = 180, grade = PRIZE, q = UNCOMMON }, grades = 30, sheens = 0,
        first = { map = ELWYNN, ts = 1766600000, who = 1001 }, paid = true },
      [MACKEREL] = { n = 2, live = 1, best = { w = 90, grade = SOUND, q = UNCOMMON }, grades = 4, sheens = 2,
        first = { map = DUROTAR, ts = 1766000000, who = 0 }, paid = true },
      [6361] = { n = 1, live = 1, best = { w = 900, grade = HEFTY, q = COMMON }, grades = 8, sheens = 0,
        first = { map = 1436, ts = 1766600240, who = 1001 }, paid = true },
      [6289] = { n = 1, live = 1, best = { w = 60, grade = RUNT, q = COMMON }, grades = 1, sheens = 0,
        first = { map = 1453, ts = 1766600300, who = 1001 }, paid = true },
      [SQUID] = { n = 1, live = 1, best = { w = 400, grade = SOUND, q = COMMON }, grades = 4, sheens = 0,
        first = { map = ELWYNN, ts = 1766600360, who = 1001 }, paid = false },
    },
    pages = {
      elwynn = { stars = 2, seen = { [SMALLFISH] = HEFTY, [SQUID] = SOUND }, best = { [SMALLFISH] = 124, [SQUID] = 400 } },
      durotar = { stars = 1, seen = { [SMALLFISH] = PRIZE, [MACKEREL] = SOUND }, best = { [SMALLFISH] = 180, [MACKEREL] = 90 } },
      zephras = { stars = 1, seen = { [SMALLFISH] = SLIGHT }, best = { [SMALLFISH] = 40 } },
    },
    counts = { [SKULL] = 1 },
    live = { [SKULL] = 1 },
    maps = { [ELWYNN] = tally(3, 3, { n = 2, live = 2, lunkers = 0 }), [DUROTAR] = tally(3, 2), [2665] = tally(1, 1), [1436] = tally(2, 2),
      [1453] = tally(1, 1) },
  }
end

T.describe("A save of Living Barrel", function()
  T.it("has the same pages and stars, and its next catches pay the same", function()
    local codex = livingBarrel()
    T.deepEq(Codex.repair(codex), {})
    T.deepEq(codex, livingBarrel(), "nothing to mend")
    local stars, missing = {}, {}
    for _, page in ipairs(ns.Pages.list) do
      local view = Codex.pageView(codex, page.id)
      stars[page.id], missing[page.id] = view.stars, view.missing
    end
    T.deepEq(stars, { elwynn = 2, dunmorogh = 0, tirisfal = 0, mulgore = 0, durotar = 1, teldrassil = 0, zephras = 1 })
    T.deepEq(missing, { dunmorogh = SMALLFISH, tirisfal = SMALLFISH, mulgore = SMALLFISH, teldrassil = MACKEREL })
    T.deepEq(Codex.summary(codex), { caught = 4, total = 27 })
    for _, step in ipairs({ -- item, grade, map, what it pays, the star it reaches
      { SMALLFISH, COLOSSAL, ELWYNN, { 0, 0 } },
      { SMALLFISH, HEFTY, DUN_MOROGH, { 75, 120 }, 2 },
      { MACKEREL, HEFTY, DUROTAR, { 50, 80 }, 2 },
      { SMALLFISH, HEFTY, 2521, { 50, 80 }, 2 },
      { 6361, PRIZE, DUROTAR, { 0, 0 } },
      { 8365, HEFTY, ELWYNN, { 50, 40 } },
      { SQUID, HEFTY, DUROTAR, { 0, 0 } },
      { 6289, SOUND, NO_PAGE, { 0, 0 } },
      { SMALLFISH, SOUND, false, { 0, 0 } },
    }) do
      local pay, page = catch(codex, fish({ item = step[1], grade = step[2] }), step[3])
      T.deepEq(pay, step[4], step[1] .. " on map " .. tostring(step[3]))
      T.eq(page and page.to, step[5], step[1] .. " on map " .. tostring(step[3]))
    end
  end)

  -- A page whose required fish were all caught has nothing to mend, so its record keeps Living Barrel's fields and no other.
  T.it("gets no new field on the pages it has finished", function()
    local codex = livingBarrel()
    for _, step in ipairs({ { SMALLFISH, ELWYNN }, { 8365, ELWYNN }, { MACKEREL, DUROTAR }, { SMALLFISH, 2521 }, { SMALLFISH, DUN_MOROGH } }) do
      catch(codex, fish({ item = step[1] }), step[2])
    end
    T.deepEq(codex.pages, {
      elwynn = { stars = 2, seen = { [SMALLFISH] = HEFTY, [SQUID] = SOUND, [8365] = SOUND }, best = { [SMALLFISH] = 124, [SQUID] = 400, [8365] = 88 } },
      durotar = { stars = 1, seen = { [SMALLFISH] = PRIZE, [MACKEREL] = SOUND }, best = { [SMALLFISH] = 180, [MACKEREL] = 90 } },
      zephras = { stars = 1, seen = { [SMALLFISH] = SOUND }, best = { [SMALLFISH] = 88 } },
      dunmorogh = { stars = 1, seen = { [SMALLFISH] = SOUND }, best = { [SMALLFISH] = 88 } },
    })
  end)

  T.it("begins to count on a page where the Classic fish is still to be found, from its next fish on", function()
    local codex = livingBarrel()
    codex.pages.teldrassil = { stars = 0, seen = { [SMALLFISH] = SOUND, [8365] = RUNT }, best = { [SMALLFISH] = 88, [8365] = 20 } }
    T.deepEq(Codex.repair(codex), {})
    for n = 1, 151 do
      local pay, page, _, optional, discovered = catch(codex, fish({ item = n % 2 == 0 and 8365 or SMALLFISH, grade = RUNT }), 1438)
      T.deepEq({ optional, page }, n == 150 and { { MACKEREL }, { id = "teldrassil", from = 0, to = 1 } } or { {} }, "fish " .. n)
      T.deepEq(pay, n == 150 and { 25, 40 } or { 0, 0 }, "fish " .. n)
      T.eq(discovered, nil, "Living Barrel's save had both")
    end
  end)

  -- Living Barrel kept no page for Westfall, so what it caught there brings no star by itself.
  T.it("starts the new pages from nothing: their stars come with the next catch, their species are not paid again", function()
    local codex = livingBarrel()
    local view = Codex.pageView(codex, "westfall")
    T.deepEq({ view.stars, view.missing, view.rows[1].caught }, { 0, 6361, 1 })
    local pay, page = catch(codex, fish({ item = 6361 }), 1436)
    T.deepEq(pay, { 150, 250 })
    T.deepEq(page, { id = "westfall", from = 0, to = 1 })
  end)
end)
