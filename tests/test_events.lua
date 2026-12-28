-- Sim/Events.lua: what zones, quests, dungeons and home cities send to the tank
-- (docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01; the rules are docs/design/gdd.md:244 and :556-564, gdd below, and
-- docs/design/keepers-path.md:127 and :135-144, kp below).
-- Evidence tier: stub-verified. Pure bookkeeping held against the documents; no event of the client is read here.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local ns = {}
for _, file in ipairs({ "Core/Util.lua", "Sim/Bank.lua", "Sim/Companions.lua", "Sim/Events.lua", "Data/Constants.lua",
  "Data/Pages.lua", "Data/Quests.lua", "Data/Encounters.lua", "Data/Factions.lua", "Data/Companions.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end
local Bank, Events = ns.Bank, ns.Events

local ROOM = 5195 -- the XP to the next level at which the bank holds 7,793, far more than any test here banks

-- A new account: its events, and what a caller passes with each of them.
local function account()
  return Events.newState(), { bank = Bank.newState(), week = 7, need = ROOM }
end

-- Maps of the client (Data/Pages.lua). No page has the Searing Gorge.
local WESTFALL, ZEPHRAS, ZEPHRAS_TOO, SEARING_GORGE = 1436, 2521, 2665, 1427

T.describe("The first visit to a zone", function()
  -- kp:135 (40 XP), gdd:556 (a postcard where there is water).
  T.it("banks 40 XP, and brings the postcard of a zone with water", function()
    local state, ctx = account()
    T.deepEq(Events.zone(state, WESTFALL, ctx), { banked = 40, postcard = "westfall" })
    T.eq(ctx.bank.bank, 40)
    T.deepEq(state.postcards, { westfall = true })
  end)

  T.it("is the only one that brings anything", function()
    local state, ctx = account()
    Events.zone(state, WESTFALL, ctx)
    T.deepEq(Events.zone(state, WESTFALL, ctx), { banked = 0 })
    T.eq(ctx.bank.bank, 40)
  end)

  T.it("brings no postcard where no page is", function()
    local state, ctx = account()
    T.deepEq(Events.zone(state, SEARING_GORGE, ctx), { banked = 40 })
    T.deepEq(state, Events.newState())
  end)

  -- One page with two maps: each map is a first visit (kp:135), and the postcard is the page's.
  T.it("brings one postcard of Zephras Isle and 80 XP by its two maps", function()
    local state, ctx = account()
    T.deepEq(Events.zone(state, ZEPHRAS_TOO, ctx), { banked = 40, postcard = "zephras" })
    T.deepEq(Events.zone(state, ZEPHRAS, ctx), { banked = 40 })
    T.eq(ctx.bank.bank, 80)
    T.deepEq(state.postcards, { zephras = true })
  end)

  -- A later version can have a page for a zone that the account has visited long ago.
  T.it("brings the postcard late to a zone whose page came after its XP", function()
    local state, ctx = account()
    Bank.zone(ctx.bank, WESTFALL)
    T.deepEq(Events.zone(state, WESTFALL, ctx), { banked = 0, postcard = "westfall" })
  end)

  T.it("goes by the caller's own way from a map to its page, if it has one", function()
    local state, ctx = account()
    ctx.pageOf = function(map) return map == 990001 and ns.Pages.byID.westfall or nil end
    T.deepEq(Events.zone(state, 990001, ctx), { banked = 40, postcard = "westfall" }, "a cave in Westfall")
    T.deepEq(Events.zone(state, ZEPHRAS, ctx), { banked = 40 }, "a map that it has no page for")
  end)

  T.it("banks past the cap, because it comes only once", function() -- kp:144
    local state, ctx = account()
    Bank.credit(ctx.bank, 300)
    ctx.need = 100
    T.eq(Events.zone(state, WESTFALL, ctx).banked, 40)
  end)
end)

T.describe("A quest", function()
  -- kp:136: 12 XP for the first turn-in of any quest, 25 a week.
  T.it("banks 12 XP, whichever it is, and brings nothing if no document gives it anything", function()
    local state, ctx = account()
    T.deepEq(Events.quest(state, 990001, ctx), { banked = 12 })
    T.deepEq(Events.quest(state, 990002, ctx), { banked = 12 })
    T.eq(ctx.bank.bank, 24)
    T.deepEq(state, Events.newState())
  end)

  T.it("that can be repeated banks nothing and uses none of the week's 25", function()
    local state, ctx = account()
    ctx.repeatable = true
    T.deepEq(Events.quest(state, 990001, ctx), { banked = 0 })
    T.eq(ctx.bank.bank, 0)
    ctx.repeatable = false
    local paid = 0
    for i = 1, 30 do paid = paid + (Events.quest(state, 990001 + i, ctx).banked > 0 and 1 or 0) end
    T.eq(paid, 25)
    ctx.week = 8
    T.eq(Events.quest(state, 990099, ctx).banked, 12, "the next week")
  end)

  -- gdd:559: the relics of Nat Pagle's quest and of Bottles and Baubles.
  T.it("brings its relic once, and each character's own first turn-in still banks", function()
    local state, ctx = account()
    T.deepEq(Events.quest(state, 6607, ctx), { banked = 12, relic = "anglersTackle" })
    T.deepEq(Events.quest(state, 6607, ctx), { banked = 12 }, "another character")
    T.deepEq(Events.quest(state, 99143, ctx), { banked = 12, relic = "coinFountain" })
    T.deepEq(state.relics.quests, { [6607] = true, [99143] = true })
  end)

  -- gdd:559: Tip the Scales, one for each of three fish.
  T.it("brings its plaque once, even if it can be repeated", function()
    local state, ctx = account()
    ctx.repeatable = true
    for _, id in ipairs({ 97065, 97066, 97067 }) do
      T.deepEq(Events.quest(state, id, ctx), { banked = 0, plaques = { "quest:" .. id } })
      T.deepEq(Events.quest(state, id, ctx), { banked = 0 }, "again")
    end
  end)

  -- docs/design/feats.md:393 and kp:127: a win in the Extravaganza is a Feat of Strength, which pays no XP.
  T.it("that wins the Extravaganza is a fact for its Feat and has no power, whatever the client calls it", function()
    for _, repeatable in ipairs({ true, false }) do
      local state, ctx = account()
      ctx.repeatable = repeatable
      T.deepEq(Events.quest(state, 8193, ctx), { banked = 0, feat = "FS1" })
      T.deepEq(Events.quest(state, 8193, ctx), { banked = 0 }, "the next win")
      T.eq(state.relics.quests[8193], true)
      T.deepEq(ctx.bank, Bank.newState(), "the bank")
    end
  end)

  T.it("gives its relic when the bank is full and refuses the XP", function() -- kp:144
    local state, ctx = account()
    Bank.credit(ctx.bank, 300)
    ctx.need = 100
    T.deepEq(Events.quest(state, 6607, ctx), { banked = 0, relic = "anglersTackle" })
    T.eq(ctx.bank.bank, 300)
  end)
end)

-- Encounters of the client (Data/Encounters.lua): Aku'mai's three IDs, one of Ghamoo-ra's, both in Blackfathom Deeps, and the last
-- bosses of two more dungeons. Edwin VanCleef of the Deadmines is in no row of that table
-- (docs/research/instances-and-bosses.md:328).
local BLACKFATHOM, AKUMAI, GHAMOO_RA = 48, { 2910, 2767, 2891 }, 2916
local DROWNED_CITY, MINLOTH, WAILING_CAVERNS, MUTANUS = 2970, 3479, 43, 592
local DEADMINES, VANCLEEF = 36, 2747

T.describe("A boss of a dungeon", function()
  -- kp:137 (60 XP for the last one, once a week) and gdd:560 (the relic of the first clear).
  T.it("clears it if he is the last, by any of his IDs, and the relic comes once", function()
    for i, id in ipairs(AKUMAI) do
      local state, ctx = account()
      T.deepEq(Events.encounter(state, id, BLACKFATHOM, ctx), { banked = 60, relic = "blackfathom" }, "encounter " .. id)
      T.deepEq(Events.encounter(state, AKUMAI[i % 3 + 1], BLACKFATHOM, ctx), { banked = 0 }, "the same week by another ID")
      ctx.week = 8
      T.deepEq(Events.encounter(state, id, BLACKFATHOM, ctx), { banked = 60 }, "the next week")
      T.deepEq(state.relics.sets, { [BLACKFATHOM] = true })
    end
  end)

  T.it("banks 30 and clears nothing if he is not the last", function()
    local state, ctx = account()
    T.deepEq(Events.encounter(state, GHAMOO_RA, BLACKFATHOM, ctx), { banked = 30 })
    T.deepEq(state, Events.newState())
  end)

  T.it("banks 30 once a week and clears nothing where no last boss is known", function()
    local state, ctx = account()
    T.deepEq(Events.encounter(state, VANCLEEF, DEADMINES, ctx), { banked = 30 })
    T.deepEq(Events.encounter(state, VANCLEEF, DEADMINES, ctx), { banked = 0 })
    T.deepEq(Events.encounter(state, 2772, 90, ctx), { banked = 30 }, "Gnomeregan, whose row has no last boss")
    T.eq(ctx.bank.bank, 60)
    T.deepEq(state, Events.newState())
  end)

  T.it("brings the relic when the bank is full, and the kill can still pay that week", function() -- kp:144
    local state, ctx = account()
    Bank.credit(ctx.bank, 300)
    ctx.need = 100
    T.deepEq(Events.encounter(state, MINLOTH, DROWNED_CITY, ctx), { banked = 0, relic = "drownedCity" })
    Bank.draw(ctx.bank, 100)
    T.deepEq(Events.encounter(state, MINLOTH, DROWNED_CITY, ctx), { banked = 60 })
  end)

  -- kp:138: raid bosses come with a later rung, and have an allowance of their own.
  T.it("of a raid brings nothing yet and uses none of the week's ten", function()
    local state, ctx = account()
    ctx.raid = true
    T.deepEq(Events.encounter(state, 990001, 990001, ctx), { banked = 0 })
    T.deepEq(ctx.bank, Bank.newState())
  end)
end)

T.describe("A standing", function()
  local STORMWIND, IRONFORGE, WINDSHAPERS = 72, 47, 2778 -- Data/Factions.lua

  -- kp:139 (40 / 60 / 90 / 150 XP) and gdd:561 (Honored the decor set, Exalted the trim).
  T.it("with a home city brings its decor at Honored and a trim at Exalted, each once", function()
    local state, ctx = account()
    T.deepEq(Events.standing(state, STORMWIND, "Friendly", ctx), { banked = 40 })
    T.deepEq(state.relics.standings, {})
    T.deepEq(Events.standing(state, STORMWIND, "Honored", ctx), { banked = 60, decor = "stormwind" })
    T.deepEq(Events.standing(state, STORMWIND, "Honored", ctx), { banked = 0 }, "again")
    T.deepEq(Events.standing(state, STORMWIND, "Revered", ctx), { banked = 90 })
    T.deepEq(Events.standing(state, STORMWIND, "Exalted", ctx), { banked = 150, trim = "stormwind" })
    T.deepEq(Events.standing(state, STORMWIND, "Exalted", ctx), { banked = 0 }, "again")
    T.deepEq(state.relics.standings, { [STORMWIND] = "Exalted" })
  end)

  T.it("that jumps brings all that lies below it", function()
    local state, ctx = account()
    T.deepEq(Events.standing(state, STORMWIND, "Exalted", ctx), { banked = 340, decor = "stormwind", trim = "stormwind" })
    T.deepEq(Events.standing(state, IRONFORGE, "Revered", ctx), { banked = 190, decor = "ironforge" })
    T.deepEq(state.relics.standings, { [STORMWIND] = "Exalted", [IRONFORGE] = "Revered" })
  end)

  T.it("of another character that is lower changes nothing", function()
    local state, ctx = account()
    Events.standing(state, STORMWIND, "Revered", ctx)
    for _, name in ipairs({ "Honored", "Friendly", "Neutral", "Hated" }) do
      T.deepEq(Events.standing(state, STORMWIND, name, ctx), { banked = 0 }, name)
    end
    T.deepEq(state.relics.standings, { [STORMWIND] = "Revered" })
  end)

  -- kp:139: "Standings held at install pay no per-standing XP".
  T.it("held at install brings its decor and trim, and no XP then or later", function()
    local state, ctx = account()
    ctx.held = true
    T.deepEq(Events.standing(state, STORMWIND, "Exalted", ctx), { banked = 0, decor = "stormwind", trim = "stormwind" })
    ctx.held = nil
    T.deepEq(Events.standing(state, STORMWIND, "Exalted", ctx), { banked = 0 })
    T.eq(ctx.bank.bank, 0)
  end)

  T.it("with anybody else banks its XP and brings nothing", function()
    local state, ctx = account()
    T.deepEq(Events.standing(state, 990001, "Honored", ctx), { banked = 100 })
    T.deepEq(Events.standing(state, WINDSHAPERS, "Exalted", ctx), { banked = 340 }, "a city that may become a home")
    T.deepEq(state, Events.newState())
  end)

  -- A later version can make a home city of a faction whose standing has paid already.
  T.it("brings the decor late with a city that became a home after its XP", function()
    local state, ctx = account()
    Bank.standing(ctx.bank, STORMWIND, "Honored")
    T.deepEq(Events.standing(state, STORMWIND, "Honored", ctx), { banked = 0, decor = "stormwind" })
  end)
end)

T.describe("The relic sets", function()
  -- gdd:238 (K59): the makrura valet joins at Keeper 15, or for any 3 relic sets.
  T.it("count for the valet, and their themes are what a visitor waits for", function()
    local state, ctx = account()
    T.deepEq({ Events.relicSets(state) }, { {}, 0 })
    Events.encounter(state, AKUMAI[1], BLACKFATHOM, ctx)
    Events.encounter(state, MINLOTH, DROWNED_CITY, ctx)
    Events.quest(state, 6607, ctx) -- a relic, and no dungeon's set
    local function valet()
      local _, sets = Events.relicSets(state)
      return (ns.Companions.status(ns.Companions.newState(), "valet", { level = 1, rung = 7, relicSets = sets }))
    end
    T.eq(valet(), "locked")
    Events.encounter(state, MUTANUS, WAILING_CAVERNS, ctx)
    T.eq(valet(), "open")
    T.deepEq({ Events.relicSets(state) }, { { blackfathom = true, drownedCity = true, wailingCaverns = true }, 3 })
  end)

  T.it("count one of a dungeon that this version does not know, without a theme", function()
    local state = account()
    state.relics.sets[990001] = true
    T.deepEq({ Events.relicSets(state) }, { {}, 1 })
  end)
end)

T.describe("What a save holds of it", function()
  T.it("belongs to one account alone", function()
    local state, ctx = account()
    Events.zone(state, WESTFALL, ctx)
    Events.quest(state, 6607, ctx)
    Events.encounter(state, MINLOTH, DROWNED_CITY, ctx)
    Events.standing(state, 72, "Honored", ctx)
    T.deepEq(Events.newState(), { postcards = {}, relics = { sets = {}, quests = {}, standings = {} } })
  end)

  T.it("is left as it is while it is sound, with what this version does not know", function()
    local function sound()
      return { species = { "another module's" }, postcards = { westfall = true, aLaterPage = true },
        relics = { sets = { [48] = true, [990001] = true }, quests = { [8193] = true, [990002] = true },
          standings = { [72] = "Honored", [47] = "Revered", [990003] = "Exalted" }, aLaterField = 1 } }
    end
    local state = sound()
    T.deepEq(Events.repair(state), {})
    T.deepEq(state, sound())
  end)

  T.it("is mended where it is damaged, and nothing is given that was not there", function()
    local state = { postcards = { westfall = 1, azshara = true, [5] = true, [""] = true },
      relics = { sets = { [48] = false, [43] = true, [0] = true, [1.5] = true, here = true }, quests = { [6607] = "yes", ["7"] = true },
        standings = { [72] = "Hated", [47] = 5, [69] = "Exalted", nowhere = "Honored" } } }
    T.deepEq(Events.repair(state), {
      "codex.postcards. was damaged: dropped", "codex.postcards.5 was damaged: dropped", "codex.postcards.westfall was damaged: now true",
      "codex.relics.sets.0 was damaged: dropped", "codex.relics.sets.1.5 was damaged: dropped",
      "codex.relics.sets.48 was damaged: now true", "codex.relics.sets.here was damaged: dropped",
      "codex.relics.quests.6607 was damaged: now true", "codex.relics.quests.7 was damaged: dropped",
      "codex.relics.standings.47 was damaged: now Honored", "codex.relics.standings.72 was damaged: now Honored",
      "codex.relics.standings.nowhere was damaged: dropped",
    })
    T.deepEq(state, { postcards = { westfall = true, azshara = true }, relics = { sets = { [48] = true, [43] = true },
      quests = { [6607] = true }, standings = { [72] = "Honored", [47] = "Honored", [69] = "Exalted" } } })
    T.deepEq(Events.repair(state), {}, "a second time")
  end)

  T.it("starts again where a whole table is damaged", function()
    local state = {}
    T.deepEq(Events.repair(state), { "codex.postcards was damaged: now empty", "codex.relics was damaged: now empty" })
    T.deepEq(state, Events.newState())
    state = { postcards = 5, relics = { sets = 5, quests = { [6607] = true } } }
    T.deepEq(Events.repair(state), { "codex.postcards was damaged: now empty", "codex.relics.sets was damaged: now empty",
      "codex.relics.standings was damaged: now empty" })
    T.deepEq(state, { postcards = {}, relics = { sets = {}, quests = { [6607] = true }, standings = {} } })
  end)
end)
