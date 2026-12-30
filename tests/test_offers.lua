-- Sim/Offers.lua: the pick of one from three at milestone levels (docs/design/brief.md#decided-lean-ups-2026-12-01;
-- docs/design/keepers-path.md:218-227, kp below).
-- Evidence tier: stub-verified. Pure arithmetic held against the document; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local ns = {}
for _, file in ipairs({ "Sim/Rolls.lua", "Sim/Offers.lua", "Data/Constants.lua", "Data/Species.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end
local Offers, KP = ns.Offers, ns.KP

local ACCOUNT = 2718281828 -- a made-up account seed: living-barrel.md section 7 has them from 1 to 4294967295

-- What a caller passes in, with any field changed. The keepsakes are made-up pieces.
local function ctx(changes)
  local c = { account = ACCOUNT, rung = 2, owned = {}, pools = {
    keepsake = { { id = 990001, rung = 2 }, { id = 990002, rung = 2 }, { id = 990003, rung = 2 }, { id = 990004, rung = 2 } },
    provision = Offers.PROVISIONS,
  } }
  for field, value in pairs(changes or {}) do c[field] = value end
  return c
end

T.describe("A milestone choice", function()
  T.it("comes at every fifth level up to the last, ten in all", function()
    T.deepEq(Offers.MILESTONES, { 5, 10, 15, 20, 25, 30, 35, 40, 45, 50 })
    for i, level in ipairs(Offers.MILESTONES) do T.eq(level, KP.K107.every * i) end
    T.eq(Offers.MILESTONES[#Offers.MILESTONES], KP.K101.cap)
  end)

  -- kp:216: "27,500 if every milestone purse is taken".
  T.it("has a purse of 100 Glimmer a level: 500 at level 5, 5,000 at 50, 27,500 in all", function()
    local offers, all = Offers.newState(), 0
    T.deepEq(offers, {})
    for _, level in ipairs(Offers.MILESTONES) do
      local offer, fresh = Offers.open(offers, level, ctx())
      T.eq(fresh, true)
      T.eq(offers[level], offer, "the offer is stored")
      all = all + offer.p
    end
    T.eq(offers[5].p, 500)
    T.eq(offers[50].p, 5000)
    T.eq(all, 27500)
  end)

  T.it("never comes at another level", function()
    for _, level in ipairs({ 0, 1, 4, 5.5, 7, 49, 55 }) do
      local offers = Offers.newState()
      local offer, why = Offers.open(offers, level, ctx())
      T.eq(offer, nil)
      T.eq(why, "level")
      T.deepEq(offers, {})
    end
  end)
end)

T.describe("What an offer holds", function()
  T.it("is one of each kind: a keepsake and a provision out of their pools, and the purse", function()
    local offer = Offers.open(Offers.newState(), 5, ctx())
    T.eq(offer.p, 500)
    T.truthy(offer.k >= 990001 and offer.k <= 990004, "a keepsake of the pool")
    T.truthy(({ food = true, respec = true, stall = true })[offer.v], "a provision of the pool")
    T.eq(offer.taken, nil)
  end)

  -- The rows were worked out apart from the addon, by a Python program written from the description at the top of
  -- Sim/Rolls.lua. A save can hold an offer that was never claimed for years, and a lost one is drawn again: none may move.
  local DRAWS = { -- account, level, keepsake, provision
    { 2718281828, 5, 990001, "respec" }, { 2718281828, 10, 990002, "stall" }, { 2718281828, 25, 990004, "stall" },
    { 2718281828, 50, 990001, "food" }, { 1, 5, 990003, "study" }, { 4294967295, 5, 990004, "study" },
    { 4294967295, 50, 990002, "study" },
  }
  T.it("comes from the account and the level alone, by the hash that every roll uses", function()
    for _, row in ipairs(DRAWS) do
      local account, level, k, v = unpack(row)
      local offer = Offers.open(Offers.newState(), level, ctx({ account = account, rung = 5 }))
      T.eq(offer.k, k, ("account %.0f, level %d: keepsake"):format(account, level))
      T.eq(offer.v, v, ("account %.0f, level %d: provision"):format(account, level))
    end
  end)

  -- kp:221: "Each comes from a system that has already shipped, so a free Study is offered only from R5".
  T.it("never comes from a later rung: a free Study waits for rung 5", function()
    local function seen(rung)
      local ids = {}
      for account = 1, 40 do
        local offer = Offers.open(Offers.newState(), 5, ctx({ account = account, rung = rung, pools = {
          keepsake = { { id = 990001, rung = 2 }, { id = 990002, rung = 6 } }, provision = Offers.PROVISIONS } }))
        ids[offer.k], ids[offer.v] = true, true
      end
      return ids
    end
    T.deepEq(seen(2), { [990001] = true, food = true, respec = true, stall = true })
    T.deepEq(seen(4), seen(2))
    T.deepEq(seen(5), { [990001] = true, food = true, respec = true, stall = true, study = true })
    T.eq(seen(6)[990002], true)
  end)

  -- One stream for both kinds would tie them together: the first keepsake would always come with the first provision.
  T.it("is drawn apart for each kind, so a change in one pool moves nothing in the other", function()
    local four = { { id = 990001, rung = 2 }, { id = 990002, rung = 2 }, { id = 990003, rung = 2 }, { id = 990004, rung = 2 } }
    local with, apart = { food = 990001, respec = 990002, stall = 990003, study = 990004 }, 0
    for account = 1, 40 do
      local offer = Offers.open(Offers.newState(), 5, ctx({ account = account, rung = 5 }))
      if offer.k ~= with[offer.v] then apart = apart + 1 end
      local other = Offers.open(Offers.newState(), 5, ctx({ account = account, rung = 5,
        pools = { keepsake = { four[2], { id = 990005, rung = 2 } }, provision = Offers.PROVISIONS } }))
      T.eq(other.v, offer.v)
      other = Offers.open(Offers.newState(), 5, ctx({ account = account, rung = 5,
        pools = { keepsake = four, provision = { Offers.PROVISIONS[2] } } }))
      T.eq(other.k, offer.k)
    end
    T.truthy(apart > 20, "only " .. apart .. " of 40 pairs are apart")
  end)
end)

local function copy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for key, value in pairs(v) do out[key] = copy(value) end
  return out
end

-- The contexts that a reload, a wait or a release can bring. None may move an offer that is already there.
local LATER = {
  pool = { pools = { keepsake = { { id = 990009, rung = 2 } }, provision = { { id = "study", rung = 5 } } } },
  rung = { rung = 6 },
  owned = { owned = { [990001] = true, [990002] = true, [990003] = true, [990004] = true } },
  account = { account = 12345 },
  damaged = { account = 0, pools = {} },
}

T.describe("An offer that was drawn", function()
  T.it("stays as it is: a reload, a wait, a later pool or a later rung draws nothing again (kp:225)", function()
    local offers = Offers.newState()
    local first = Offers.open(offers, 5, ctx())
    local before = copy(offers)
    for name, changes in pairs(LATER) do
      local offer, fresh = Offers.open(offers, 5, ctx(changes))
      T.eq(offer, first, name)
      T.eq(fresh, false, name)
      T.deepEq(offers, before, name)
    end
  end)
end)

T.describe("Repairing milestone choices", function()
  local function repair(offers, rung)
    return Offers.repair(offers, rung, 50, ctx().pools.keepsake)
  end

  T.it("drops non-offers and non-milestones without moving or reopening other choices", function()
    local offers = Offers.newState()
    Offers.openEarned(offers, 15, ctx())
    Offers.claim(offers, 10, "provision")
    local before = copy(offers)
    offers[20], offers[21], offers["25"] = 7, copy(offers[5]), copy(offers[10])
    local notes = repair(offers, 2)
    T.deepEq(offers, before)
    T.truthy(table.concat(notes, " "):find("keeper.offers", 1, true))
    T.deepEq(repair(offers, 2), {})
  end)

  T.it("never makes a damaged reward claimable or forgets a choice that was taken", function()
    local offers = {
      [5] = { p = 500, v = "stall", k = 6291 }, -- fish, never a keepsake
      [10] = { p = 1000, v = "reroll" },
      [15] = { p = 1501, v = "food" },
      [20] = { p = 2000, v = 3, taken = "v" },
      [25] = { p = -1, v = "respec", taken = "p" },
      [30] = { p = 3000, v = "food", k = 3.5, taken = "k" },
      [35] = { p = 3500, v = "respec", taken = 1 },
    }
    local notes = repair(offers, 2)
    T.deepEq(offers, {
      [5] = { p = 500, v = "stall" },
      [10] = { p = 1000 },
      [15] = { p = 1500, v = "food" },
      [20] = { p = 2000, taken = "v" },
      [25] = { p = 2500, v = "respec", taken = "p" },
      [30] = { p = 3000, v = "food", taken = "k" },
      [35] = { p = 3500, v = "respec", taken = "p" },
    })
    T.truthy(table.concat(notes, " "):match("offers%.5%.k.*offers%.10%.v.*offers%.15%.p.*offers%.20%.v.*offers%.25%.p.*offers%.30%.k.*offers%.35%.taken"))
    T.deepEq(repair(offers, 2), {})
  end)

  T.it("restores the exact purse without redrawing either of the saved choices", function()
    local offers = { [5] = { k = 990003, v = "food" }, [10] = { k = 990002, p = 1, v = "respec" } }
    repair(offers, 2)
    local want = { [5] = { k = 990003, p = 500, v = "food" }, [10] = { k = 990002, p = 1000, v = "respec" } }
    T.deepEq(offers, want)
    Offers.openEarned(offers, 10, ctx(LATER.pool))
    T.deepEq(offers, want)
  end)

  T.it("fills only missing choices on reopening, leaving any claimed level closed", function()
    local offers = {
      [5] = { p = 500, v = "stall", k = -1 },
      [10] = { p = 1000, v = 3, k = 990001 },
      [15] = { p = 1500, taken = "v" },
    }
    repair(offers, 2)
    local c = ctx({ pools = { keepsake = { { id = 990001, rung = 2 }, { id = 990002, rung = 2 } },
      provision = { Offers.PROVISIONS[1] } } })
    T.deepEq(Offers.openEarned(offers, 15, c), {}, "filling a gap earns no new offer")
    T.deepEq(offers, {
      [5] = { p = 500, v = "stall", k = 990002 },
      [10] = { p = 1000, v = "food", k = 990001 },
      [15] = { p = 1500, taken = "v" },
    })
  end)

  T.it("keeps a two-choice offer readable without pools and fills the keepsake once one is available", function()
    local offers = Offers.newState()
    Offers.open(offers, 5, ctx({ pools = { keepsake = {}, provision = Offers.PROVISIONS } }))
    local before = copy(offers)
    local c = ctx()
    c.pools = nil
    T.deepEq(repair(offers, 2), {})
    T.deepEq(Offers.open(offers, 5, c), before[5])
    T.deepEq(Offers.open(offers, 5, ctx(LATER.pool)), { k = 990009, p = 500, v = "respec" })
  end)

  T.it("removes an unshipped Study before any claim, and preserves it once shipped", function()
    local offers = { [5] = { k = 990003, p = 500, v = "study" } }
    T.deepEq(repair(offers, 5), {})
    local notes = repair(offers, 2)
    T.eq(Offers.claim(offers, 5, "provision"), nil)
    T.truthy(table.concat(notes, " "):find("keeper.offers.5.v", 1, true))
    T.deepEq(repair(offers, 2), {})
    T.deepEq(Offers.open(offers, 5, ctx()), { k = 990003, p = 500, v = "respec" })
  end)
end)

T.describe("Opening every milestone reached", function()
  T.it("opens just level 5 when an account first looks at level 9", function()
    local offers = Offers.newState()
    T.deepEq(Offers.openEarned(offers, 9, ctx()), { 5 })
    T.deepEq(offers, { [5] = { k = 990001, p = 500, v = "respec" } })
  end)

  -- docs/design/milestone-readiness.md:63-65: rung 1 paid levels 5 and 10 without a choice.
  T.it("opens 5 and 10 once for an account that comes from rung 1 at level 10", function()
    local offers = Offers.newState()
    T.deepEq(Offers.openEarned(offers, 10, ctx()), { 5, 10 })
    T.eq(offers[5].p, 500)
    T.eq(offers[10].p, 1000)
    local before = copy(offers)
    for name, changes in pairs(LATER) do
      T.deepEq(Offers.openEarned(offers, 10, ctx(changes)), {}, name)
      T.deepEq(offers, before, name)
    end
  end)

  T.it("opens nothing below level 5, and one more at the next milestone", function()
    local offers = Offers.newState()
    T.deepEq(Offers.openEarned(offers, 4, ctx()), {})
    T.deepEq(offers, {})
    T.deepEq(Offers.openEarned(offers, 5, ctx()), { 5 })
    T.deepEq(Offers.openEarned(offers, 9, ctx()), {})
    T.deepEq(Offers.openEarned(offers, 10, ctx()), { 10 })
    T.deepEq(Offers.openEarned(offers, 50, ctx()), { 15, 20, 25, 30, 35, 40, 45, 50 })
  end)
end)

T.describe("An account without a seed", function()
  -- living-barrel.md section 7: 0 until the first login writes it, then a whole number up to 4294967295.
  T.it("opens nothing, and says why", function()
    for name, account in pairs({ missing = false, zero = 0, negative = -5, part = 1.5, large = 2 ^ 32, text = "1" }) do
      local offers, c = Offers.newState(), ctx()
      c.account = account or nil
      local offer, why = Offers.open(offers, 5, c)
      T.eq(offer, nil, name)
      T.eq(why, "account", name)
      local levels
      levels, why = Offers.openEarned(offers, 10, c)
      T.deepEq(levels, {}, name)
      T.eq(why, "account", name)
      T.deepEq(offers, {}, name)
    end
  end)
end)

T.describe("Claiming", function()
  T.it("pays the chosen level's reward and preserves every field when reopened", function()
    for kind, reward in pairs({ keepsake = { kind = "keepsake", id = 990002 },
        purse = { kind = "purse", amount = 1000 }, provision = { kind = "provision", id = "stall" } }) do
      local offers = Offers.newState()
      Offers.open(offers, 10, ctx({ rung = 5 }))
      Offers.open(offers, 5, ctx())
      T.deepEq(Offers.claim(offers, 10, kind), reward)
      local before = copy(offers)
      T.deepEq(Offers.open(offers, 10, ctx(LATER.pool)), before[10])
      T.deepEq(offers, before)
    end
  end)

  T.it("pays the one option that is taken, once", function()
    local want = { keepsake = { "k", { kind = "keepsake", id = 990001 } }, purse = { "p", { kind = "purse", amount = 500 } },
      provision = { "v", { kind = "provision", id = "respec" } } }
    T.eq(#KP.K107.kinds, 3)
    for _, kind in ipairs(KP.K107.kinds) do
      local offers, field, reward = Offers.newState(), unpack(want[kind])
      Offers.open(offers, 5, ctx())
      T.deepEq(Offers.claim(offers, 5, kind), reward)
      T.deepEq(offers, { [5] = { k = 990001, p = 500, v = "respec", taken = field } })
      for _, again in ipairs(KP.K107.kinds) do
        local second, why = Offers.claim(offers, 5, again)
        T.eq(second, nil)
        T.eq(why, "taken")
      end
      T.eq(offers[5].taken, field)
    end
  end)

  T.it("refuses a level without an offer, a kind that is none of the three, and a keepsake that is not there", function()
    local offers = Offers.newState()
    Offers.open(offers, 5, ctx({ pools = { keepsake = {}, provision = Offers.PROVISIONS } }))
    T.deepEq(offers, { [5] = { p = 500, v = "respec" } })
    for why, args in pairs({ none = { 10, "purse" }, kind = { 5, "taken" }, absent = { 5, "keepsake" } }) do
      local reward, reason = Offers.claim(offers, args[1], args[2])
      T.eq(reward, nil)
      T.eq(reason, why)
    end
    T.deepEq(offers, { [5] = { p = 500, v = "respec" } })
    T.eq(Offers.claim(offers, 5, "provision").id, "respec")
  end)

  -- kp:226: "An unclaimed offer waits forever".
  T.it("can wait: the levels not yet claimed are listed in order", function()
    local offers = Offers.newState()
    T.deepEq(Offers.waiting(offers), {})
    Offers.openEarned(offers, 20, ctx())
    T.deepEq(Offers.waiting(offers), { 5, 10, 15, 20 })
    Offers.claim(offers, 10, "purse")
    T.deepEq(Offers.waiting(offers), { 5, 15, 20 })
    T.deepEq(Offers.openEarned(offers, 20, ctx()), {}, "a claimed offer opened again")
    local reward, why = Offers.claim(offers, 10, "keepsake")
    T.eq(reward, nil, "a reload forgot what was taken")
    T.eq(why, "taken")
  end)
end)

T.describe("A keepsake", function()
  local ONE = { keepsake = { { id = 990001, rung = 2 } }, provision = Offers.PROVISIONS }

  T.it("that was passed can come again (kp:226)", function()
    local offers = Offers.newState()
    T.eq(Offers.open(offers, 5, ctx({ pools = ONE })).k, 990001)
    Offers.claim(offers, 5, "purse")
    T.eq(Offers.open(offers, 10, ctx({ pools = ONE })).k, 990001)
    Offers.claim(offers, 10, "provision")
    T.eq(Offers.open(offers, 15, ctx({ pools = ONE })).k, 990001)
  end)

  T.it("that was taken waits until all have been taken, then comes as a second copy", function()
    for account = 1, 40 do
      local offers, seen, c = Offers.newState(), {}, ctx({ account = account })
      for i, level in ipairs(Offers.MILESTONES) do
        local offer = Offers.open(offers, level, c)
        if i <= 4 then
          T.truthy(offer.k and not seen[offer.k], "a taken keepsake came again")
          seen[offer.k] = true
          Offers.claim(offers, level, "keepsake")
        else
          T.eq(seen[offer.k], true, "another copy")
          Offers.claim(offers, level, "keepsake")
          T.eq(offer.p, 100 * level)
          T.truthy(({ food = true, respec = true, stall = true })[offer.v], "a provision of the pool")
        end
      end
    end
  end)

  T.it("that the player owns already waits for the last new one", function()
    for account = 1, 40 do
      local c = ctx({ account = account, owned = { [990001] = true, [990002] = true, [990004] = true } })
      T.eq(Offers.open(Offers.newState(), 15, c).k, 990003)
    end
  end)

  T.it("can be a second copy when all are owned, but waiting offers still get different pieces", function()
    local c = ctx(LATER.owned)
    for account = 1, 40 do
      local offers = Offers.newState()
      c.account = account
      for _, level in ipairs({ 15, 20 }) do
        local offer = Offers.open(offers, level, c)
        T.eq(c.owned[offer.k], true, "a piece from the pool")
        T.eq(offer.p, 100 * level)
        T.truthy(({ food = true, respec = true, stall = true })[offer.v], "a provision of the pool")
      end
      T.truthy(offers[15].k ~= offers[20].k, "two offers waiting with the same piece")
    end
  end)

  -- Two offers can wait side by side. The same piece in both could be taken twice.
  T.it("that waits in another offer does not come until it is passed", function()
    local offers = Offers.newState()
    T.deepEq(Offers.openEarned(offers, 10, ctx({ pools = ONE })), { 5, 10 })
    T.eq(offers[5].k, 990001)
    T.eq(offers[10].k, nil)
    Offers.claim(offers, 5, "purse")
    T.eq(Offers.open(offers, 15, ctx({ pools = ONE })).k, 990001)
    for account = 1, 40 do
      offers = Offers.newState()
      Offers.openEarned(offers, 20, ctx({ account = account }))
      local pieces = { offers[5].k, offers[10].k, offers[15].k, offers[20].k }
      table.sort(pieces)
      T.deepEq(pieces, { 990001, 990002, 990003, 990004 }, "the four pieces, once each")
    end
  end)
end)

T.describe("The pools", function()
  local function pools(keepsakes, provisions)
    return { keepsake = keepsakes or {}, provision = provisions or Offers.PROVISIONS }
  end

  T.it("are required for a new offer", function()
    local offers, c = Offers.newState(), ctx()
    c.pools = nil
    local offer, why = Offers.open(offers, 5, c)
    T.eq(offer, nil)
    T.eq(why, "pool")
    T.deepEq(offers, {})
  end)

  T.it("can hold an otherwise available provision for a later rung", function()
    local c = ctx({ pools = pools(nil, { { id = "respec", rung = 5 } }) })
    local offers = Offers.newState()
    local offer, why = Offers.open(offers, 5, c)
    T.eq(offer, nil)
    T.eq(why, "provision")
    T.deepEq(offers, {})
    c.rung = 5
    T.eq(Offers.open(offers, 5, c).v, "respec")
  end)

  -- kp:224 names the four; kp:221 and gdd.md section 14 say from which rung.
  T.it("hold keepsakes by number, and the four provisions from the rung that ships each", function()
    T.deepEq(Offers.PROVISIONS, { { id = "food", rung = 2 }, { id = "respec", rung = 2 }, { id = "stall", rung = 2 },
      { id = "study", rung = 5 } })
    T.eq(Offers.checkPools(ctx().pools), true)
    T.eq(Offers.checkPools(pools()), true, "no keepsakes yet")
    -- The Booty Bay docks: gdd.md:519 (kp:222).
    T.eq(Offers.checkPools(pools({ { id = 189093, rung = 2 }, { id = 189092, rung = 2 }, { id = 189091, rung = 2 } })), true)
  end)

  -- kp:221: "Never a fish, roe or egg", "Never a talent point, odds or a reroll". And open must not draw from such a pool.
  T.it("never hold a fish, roe, an egg, a talent point, odds or a reroll", function()
    local function refused(p, reason, id)
      local ok, why, which = Offers.checkPools(p)
      T.eq(ok, false, tostring(id))
      T.eq(why, reason, tostring(id))
      T.eq(which, id)
      local offers = Offers.newState()
      local offer, whyNot = Offers.open(offers, 5, ctx({ pools = p }))
      T.eq(offer, nil)
      T.eq(whyNot, reason)
      T.deepEq(offers, {})
    end
    for _, id in ipairs({ "fish", "roe", "egg", "talentPoint", "odds", "reroll", 6291 }) do
      refused(pools(nil, { Offers.PROVISIONS[1], { id = id, rung = 2 } }), "kind", id)
      if id ~= 6291 then refused(pools({ { id = 990001, rung = 2 }, { id = id, rung = 2 } }), "kind", id) end
    end
    for _, row in ipairs(ns.Species.list) do refused(pools({ { id = row.id, rung = 2 } }), "fish", row.id) end
    refused(pools({ { id = 6643, rung = 2 } }), "fish", 6643) -- a Bloated fish: docs/research/forever-fishing.md:235
  end)

  -- An offer is kept for good, so a slip in the pool would give away what has not shipped.
  T.it("never bring a provision before the rung that ships it", function()
    for _, entry in ipairs(Offers.PROVISIONS) do
      local ok, why, id = Offers.checkPools(pools(nil, { { id = entry.id, rung = entry.rung - 1 } }))
      T.eq(ok, false, entry.id)
      T.eq(why, "rung")
      T.eq(id, entry.id)
      T.eq(Offers.checkPools(pools(nil, { { id = entry.id, rung = entry.rung + 1 } })), true, "one held for longer")
    end
  end)

  T.it("are held against the four provisions, whatever became of the pool that was passed", function()
    local stall = Offers.PROVISIONS[3]
    stall.id = "reroll"
    local ok, why, id = Offers.checkPools(pools())
    stall.id = "stall"
    T.eq(ok, false)
    T.eq(why, "kind")
    T.eq(id, "reroll")
    T.eq(Offers.checkPools(pools()), true)
  end)

  T.it("hold nothing that a draw would trip over", function()
    local function why(p)
      local ok, reason = Offers.checkPools(p)
      T.eq(ok, false)
      T.eq(Offers.open(Offers.newState(), 5, ctx({ pools = p })), nil)
      return reason
    end
    T.eq(why(pools({ { id = 990001, rung = 2 }, { id = 990001, rung = 3 } })), "twice")
    T.eq(why(pools(nil, { Offers.PROVISIONS[1], Offers.PROVISIONS[1] })), "twice")
    for name, rung in pairs({ missing = false, text = "2", part = 2.5, zero = 0 }) do
      T.eq(why(pools({ { id = 990001, rung = rung or nil } })), "rung", name)
      T.eq(why(pools(nil, { { id = "food", rung = rung or nil } })), "rung", name)
    end
    for name, id in pairs({ missing = false, part = 990001.5, zero = 0, nan = 0 / 0 }) do
      T.eq(why(pools({ { id = id or nil, rung = 2 } })), "kind", name)
    end
    T.eq(why(pools({ 990001 })), "pool")
    T.eq(why(pools({ [2] = { id = 990001, rung = 2 } })), "pool", "a hole hides what comes after it")
    T.eq(why(pools({ dock = { id = 990001, rung = 2 } })), "pool", "no list")
    T.eq(why({ provision = Offers.PROVISIONS }), "pool")
    T.eq(why({ keepsake = {} }), "pool")
  end)

  -- Every offer has a provision and a purse; only the keepsakes can run out. Better no offer yet than one short for good.
  T.it("without a provision to give open nothing", function()
    for _, provisions in ipairs({ {}, { Offers.PROVISIONS[4] } }) do
      local offers = Offers.newState()
      local levels, why = Offers.openEarned(offers, 10, ctx({ pools = pools(nil, provisions) }))
      T.deepEq(levels, {})
      T.eq(why, "provision")
      T.deepEq(offers, {})
    end
  end)
end)
