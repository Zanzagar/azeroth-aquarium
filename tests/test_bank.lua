-- Sim/Bank.lua: the Wayfarer bank, XP from the rest of Azeroth that pays out only beside catches
-- (docs/design/brief.md#decided-level-progression-2026-12-01; docs/design/keepers-path.md, kp below).
-- Evidence tier: stub-verified. Pure arithmetic held against the document; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local ns = {}
for _, file in ipairs({ "Sim/Rolls.lua", "Sim/Keeper.lua", "Sim/Bank.lua", "Data/Constants.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end
local Bank = ns.Bank

T.describe("The Wayfarer bank", function()
  -- gdd.md:741-742 has the `keeper` table that these fields go into.
  T.it("begins empty, and every bank has tables of its own", function()
    local state = Bank.newState()
    T.deepEq(state, { bank = 0, bankWeek = { week = 0, quests = 0, kills = 0, encounters = {} },
      once = { zones = {}, standings = {} } })
    local other = Bank.newState()
    state.bankWeek.quests, state.bankWeek.encounters[1], state.once.zones[1], state.once.standings[1] = 5, true, true, "Friendly"
    T.deepEq(other, { bank = 0, bankWeek = { week = 0, quests = 0, kills = 0, encounters = {} },
      once = { zones = {}, standings = {} } })
  end)
end)

-- kp:317: "Cap = max(300, 1.5 × XP to the next level)", rounded here because XP is a whole number.
T.describe("The bank's cap (K104)", function()
  T.it("is one and a half levels, rounded, and never under 300", function()
    local caps = { [170] = 300, [200] = 300, [201] = 302, [218] = 327, [455] = 683, [5195] = 7793 }
    for need, cap in pairs(caps) do T.eq(Bank.cap(need), cap, need .. " XP to the next level") end
  end)

  T.it("is 300 at the last level, which has no next one", function() T.eq(Bank.cap(nil), 300) end)
end)

-- kp:317: "Each catch's XP (catch, grade, restock) draws the same amount from it".
T.describe("A catch's draw from the bank", function()
  T.it("pays as much as the catch itself, until the bank is empty", function()
    local state = Bank.newState()
    T.eq(Bank.credit(state, 20), 20)
    T.eq(Bank.draw(state, 8), 8)
    T.eq(state.bank, 12)
    T.eq(Bank.draw(state, 8), 8)
    T.eq(Bank.draw(state, 8), 4, "what is left")
    T.eq(state.bank, 0)
    T.eq(Bank.draw(state, 8), 0, "an empty bank")
    T.eq(state.bank, 0)
  end)

  T.it("is nothing for a catch that earns nothing", function()
    local state = Bank.newState()
    Bank.credit(state, 20)
    T.eq(Bank.draw(state, 0), 0)
    T.eq(state.bank, 20)
  end)
end)

local ROOM = 5195 -- the XP to the next level at which the cap is 7,793, far above a week's 900

-- kp:136 and kp:144.
T.describe("A quest", function()
  T.it("banks 12, for 25 quests a week, and begins again in a new week", function()
    local state = Bank.newState()
    for i = 1, 25 do T.eq(Bank.quest(state, 7, ROOM), 12, "quest " .. i) end
    T.eq(state.bank, 300)
    T.eq(Bank.quest(state, 7, ROOM), 0, "the 26th")
    T.eq(state.bank, 300)
    T.eq(Bank.quest(state, 8, ROOM), 12, "the first of the next week")
    T.eq(state.bankWeek.quests, 1)
    T.eq(state.bankWeek.week, 8)
  end)

  T.it("banks whole one XP under the cap, and nothing at the cap or past it, where it costs no allowance", function()
    local state = Bank.newState()
    Bank.credit(state, 299) -- 170 XP to the next level: a cap of 300
    T.eq(Bank.quest(state, 7, 170), 12)
    T.eq(state.bank, 311)
    T.eq(Bank.quest(state, 7, 170), 0, "past the cap")
    T.eq(Bank.draw(state, 11), 11)
    T.eq(Bank.quest(state, 7, 170), 0, "at the cap")
    T.eq(state.bank, 300)
    T.eq(state.bankWeek.quests, 1, "the allowance used")
    T.eq(Bank.quest(state, 7, 218), 12, "a higher level has a higher cap")
    T.eq(Bank.quest(state, 7, nil), 0, "the last level's cap is 300")
  end)

  T.it("in a week before the stored one brings back no allowance", function()
    local state = Bank.newState()
    for _ = 1, 25 do Bank.quest(state, 7, ROOM) end
    T.eq(Bank.quest(state, 6, ROOM), 0)
    T.eq(state.bankWeek.week, 7)
    T.eq(Bank.quest(state, 7, ROOM), 0, "back in the stored week")
  end)
end)

-- kp:137 and kp:144. The keys stand for encounter IDs; these are made up.
T.describe("A dungeon boss", function()
  T.it("banks 30, or 60 as its dungeon's last, for 10 kills a week", function()
    local state = Bank.newState()
    T.eq(Bank.kill(state, 7, ROOM, 990001, false), 30)
    T.eq(Bank.kill(state, 7, ROOM, 990002, true), 60)
    for i = 3, 10 do T.eq(Bank.kill(state, 7, ROOM, 990000 + i, false), 30, "kill " .. i) end
    T.eq(Bank.kill(state, 7, ROOM, 990011, true), 0, "the 11th")
    T.eq(state.bank, 330)
    T.eq(Bank.kill(state, 8, ROOM, 990011, true), 60, "in the next week")
  end)

  T.it("counts once a week, and again in the next", function()
    local state = Bank.newState()
    T.eq(Bank.kill(state, 7, ROOM, 990001, false), 30)
    T.eq(Bank.kill(state, 7, ROOM, 990001, false), 0)
    T.eq(state.bankWeek.kills, 1, "the allowance used")
    T.eq(Bank.kill(state, 6, ROOM, 990001, false), 0, "in a week before the stored one")
    T.eq(Bank.kill(state, 8, ROOM, 990001, false), 30, "in the next week")
  end)

  T.it("that met a full bank costs no allowance, and can still pay later that week", function()
    local state = Bank.newState()
    Bank.credit(state, 300)
    T.eq(Bank.kill(state, 7, 170, 990001, true), 0)
    T.eq(state.bankWeek.kills, 0, "the allowance used")
    Bank.draw(state, 1)
    T.eq(Bank.kill(state, 7, 170, 990001, true), 60, "one XP under the cap it banks whole")
    T.eq(state.bank, 359)
  end)

  T.it("has an allowance apart from the quests', and the two bank 900 a week at most", function() -- kp:318
    local state = Bank.newState()
    for week = 1, 2 do
      for i = 1, 40 do
        Bank.quest(state, week, ROOM)
        Bank.kill(state, week, ROOM, 990000 + i, true)
      end
      T.eq(state.bank, 900 * week, "after week " .. week)
    end
  end)
end)

-- kp:135 and kp:144. Made-up map IDs.
T.describe("The first visit to a zone", function()
  T.it("banks 40, once for each map, past the cap too", function()
    local state = Bank.newState()
    T.eq(Bank.zone(state, 990001), 40)
    T.eq(Bank.zone(state, 990001), 0, "a second visit")
    Bank.credit(state, 9000)
    T.eq(Bank.zone(state, 990002), 40, "a second zone, past every cap")
    T.eq(state.bank, 9080)
  end)
end)

-- kp:139 and kp:144. Made-up faction IDs.
T.describe("A standing with a faction", function()
  T.it("banks 40, 60, 90 and 150 on the way to Exalted, each once", function()
    local state = Bank.newState()
    for _, step in ipairs({ { "Friendly", 40 }, { "Honored", 60 }, { "Revered", 90 }, { "Exalted", 150 } }) do
      T.eq(Bank.standing(state, 990001, step[1]), step[2], step[1])
      T.eq(Bank.standing(state, 990001, step[1]), 0, step[1] .. " again")
    end
    T.eq(Bank.standing(state, 990001, "Honored"), 0, "a lower one, of another character")
    T.eq(Bank.standing(state, 990001, "Exalted"), 0, "and Exalted once more")
    T.eq(state.bank, 340)
    T.eq(Bank.standing(state, 990002, "Friendly"), 40, "another faction")
  end)

  T.it("banks every standing that a jump passes", function()
    local state = Bank.newState()
    T.eq(Bank.standing(state, 990001, "Honored"), 100, "Friendly and Honored")
    T.eq(Bank.standing(state, 990001, "Exalted"), 240, "Revered and Exalted")
  end)

  T.it("held at install banks nothing, then or later, and what follows it banks its own", function()
    local state = Bank.newState()
    T.eq(Bank.standing(state, 990001, "Honored", true), 0)
    T.eq(state.bank, 0)
    T.eq(Bank.standing(state, 990001, "Friendly"), 0)
    T.eq(Bank.standing(state, 990001, "Honored"), 0)
    T.eq(Bank.standing(state, 990001, "Revered"), 90)
  end)

  T.it("held by a character that logs in later never takes back a higher one", function()
    local state = Bank.newState()
    Bank.standing(state, 990001, "Revered")
    T.eq(Bank.standing(state, 990001, "Friendly", true), 0)
    T.eq(Bank.standing(state, 990001, "Revered"), 0)
    T.eq(state.bank, 190)
  end)

  T.it("below Friendly banks nothing and hides nothing", function()
    local state = Bank.newState()
    T.eq(Bank.standing(state, 990001, "Neutral"), 0)
    T.eq(Bank.standing(state, 990001, "Neutral", true), 0)
    T.deepEq(state, Bank.newState(), "nothing is written down")
    T.eq(Bank.standing(state, 990001, "Friendly"), 40)
    T.eq(Bank.standing(state, 990001, "Hostile"), 0)
    T.eq(Bank.standing(state, 990001, "Friendly"), 0)
  end)

  T.it("banks past the cap", function()
    local state = Bank.newState()
    Bank.credit(state, 9000)
    T.eq(Bank.standing(state, 990001, "Friendly"), 40)
    T.eq(state.bank, 9040)
  end)
end)

-- kp:150: "adjacent XP can never exceed catch XP".
T.describe("The bank over a long time", function()
  T.it("never pays more than the catches earn, and loses and makes no XP", function()
    local rng = ns.Rolls.newStream(20261227)
    local function to(n) return math.floor(rng() * n) + 1 end -- 1 to n
    local standings = { "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
    local state = Bank.newState()
    local banked, paid, dry, full = 0, 0, 0, 0
    for step = 1, 4000 do
      local week, need, before = math.floor(step / 100) + 1, ns.KP.need(to(49)), state.bank
      local kind, got = week % 4 == 0 and to(8) or 0, 0 -- one week in four has more than fishing in it
      if kind == 1 then got = Bank.zone(state, to(60))
      elseif kind == 2 then got = Bank.standing(state, to(40), standings[to(5)], to(4) == 1)
      elseif kind == 3 then got = Bank.credit(state, 3 * to(10))
      elseif kind == 4 or kind == 5 then got = Bank.quest(state, week, need)
      elseif kind == 6 then got = Bank.kill(state, week, need, to(30), to(3) == 1)
      else
        local xp = to(12)
        local share = Bank.draw(state, xp)
        T.eq(share, math.min(before, xp), "a catch of " .. xp .. " XP drew " .. share)
        paid, dry = paid + share, dry + (share == 0 and 1 or 0)
      end
      if kind >= 4 and kind <= 6 and before >= Bank.cap(need) then
        T.eq(got, 0, "a weekly row at the cap")
        full = full + 1
      end
      banked = banked + got
      T.truthy(state.bank >= 0, "a bank below 0")
    end
    T.eq(state.bank, banked - paid, "the bank is what went in and did not come out")
    T.truthy(dry > 50 and full > 50 and paid > 0, "the mix met an empty bank and a full one: " .. dry .. ", " .. full)
  end)
end)

T.describe("Repairing the Wayfarer bank", function()
  local function saved()
    return { level = 9, bank = 9000, bankWeek = { week = 7, quests = 25, kills = 1, encounters = { [990001] = true } },
      once = { zones = { [990002] = true }, standings = { [990003] = "Revered" } } }
  end

  T.it("keeps the quests and encounter already paid when the first known week replaces a lost one", function()
    local state = saved()
    state.bank, state.bankWeek.week = 0, nil
    Bank.repair(state)
    local quest = Bank.quest(state, 7, ROOM)
    local boss = Bank.kill(state, 7, ROOM, 990001, true)
    T.deepEq({ quest, boss, state.bank, state.bankWeek.week }, { 0, 0, 0, 7 })
    T.eq(Bank.quest(state, 8, ROOM), 12, "a later week renews the quest allowance")
    T.eq(Bank.kill(state, 8, ROOM, 990001, true), 60, "the same encounter in the next week")
  end)

  T.it("counts ten paid encounters against the week even when the kill count is lost or too low", function()
    for _, count in ipairs({ false, 9 }) do
      local state = Bank.newState()
      for i = 1, 10 do Bank.kill(state, 7, ROOM, 990000 + i, true) end
      state.bankWeek.kills = count or nil
      local notes = Bank.repair(state)
      T.eq(Bank.kill(state, 7, ROOM, 990011, true), 0, "the eleventh encounter")
      T.deepEq(notes, { "keeper.bankWeek.kills was damaged: now 10" })
      T.eq(state.bank, 600)
      T.deepEq(Bank.repair(state), {})
    end
  end)

  T.it("resets only the damaged field, leaving XP beyond the cap and all other marks intact", function()
    local function check(parent, field, bad, value)
      local state, want = saved(), saved()
      local path = "keeper." .. (parent and parent .. "." or "") .. field
      local found, expected = state[parent] or state, want[parent] or want
      found[field], expected[field] = bad, value
      local notes = Bank.repair(state)
      T.deepEq(state, want, path)
      T.truthy(notes[1] and notes[1]:find(path .. " was damaged", 1, true), path)
      T.deepEq(Bank.repair(state), {}, "second repair of " .. path)
    end

    local damaged = { -1, 1.5, 2 ^ 53, "1" }
    for i = 0, #damaged do -- [0] is absent
      check(nil, "bank", damaged[i], 0)
      for _, field in ipairs({ "week", "quests" }) do check("bankWeek", field, damaged[i], 0) end
      check("bankWeek", "kills", damaged[i], 1) -- one encounter is still marked
    end
    for i = 0, 1 do
      local bad = i == 1 and 1 or nil
      local new = Bank.newState()
      check(nil, "bankWeek", bad, new.bankWeek)
      check(nil, "once", bad, new.once)
      check("bankWeek", "encounters", bad, {})
      check("once", "zones", bad, {})
      check("once", "standings", bad, {})
    end
  end)

  T.it("keeps evidence of credit on real IDs, drops bad keys and reports fields in order", function()
    local state, want = saved(), saved()
    state.bankWeek.encounters[990001], state.bankWeek.encounters[-1] = 3, true
    state.bankWeek.encounters["990002"] = true -- Encounters.key returns a numeric ID
    state.once.zones[990002], state.once.zones[1.5] = false, true
    state.once.standings[990003], state.once.standings.bad = "Neutral", "Exalted"
    want.once.standings[990003] = "Friendly"
    local notes = Bank.repair(state)
    T.deepEq(state, want)
    T.truthy(table.concat(notes, " "):match("keeper%.bankWeek%.encounters.*keeper%.once%.zones.*keeper%.once%.standings"))
    T.deepEq(Bank.repair(state), {})
  end)
end)

-- gdd.md:741-742. Rung 2 puts these fields into the saved `keeper` table.
T.describe("Inside the saved keeper", function()
  T.it("has no field of the Keeper's own, and touches none", function()
    local keeper = ns.Keeper.new()
    for field, value in pairs(Bank.newState()) do
      T.eq(keeper[field], nil, field)
      keeper[field] = value
    end
    Bank.quest(keeper, 7, 65)
    Bank.kill(keeper, 7, 65, 990001, true)
    Bank.zone(keeper, 990001)
    Bank.standing(keeper, 990001, "Friendly")
    T.eq(Bank.draw(keeper, 5), 5)
    T.deepEq(keeper, { level = 1, xp = 0, total = 0, bank = 147,
      bankWeek = { week = 7, quests = 1, kills = 1, encounters = { [990001] = true } },
      once = { zones = { [990001] = true }, standings = { [990001] = "Friendly" } } })
  end)
end)
