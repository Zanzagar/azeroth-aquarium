-- Care: meals, moods and hours of care, on the played clock alone.
-- Implements docs/design/owner-forks.md#decided-fish-care-2026-12-01: neglect makes a fish sulk, and nothing the player owns
-- is ever lost. Rules: docs/design/gdd.md:180-184, :207 and :317-327; shapes: docs/design/living-barrel.md sections 1 and 3.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Care = ns.Care

-- A caught fish as the save holds it, before the tank has seen to it.
local function caught()
  local roll = { item = 990001, grade = 3, w = 120, q = 1, traits = "synthetic" }
  return ns.Resident.new(roll, "brook", { map = 37, ts = 1766000000, n = 7, who = 0 })
end

-- Its mood and the seconds left of it: "content 1200", or "sulking" alone.
local function mood(r, now)
  local name, left = Care.mood(r, now)
  return left and name .. " " .. left or name
end

T.describe("A new arrival", function()
  T.it("is fed for 20 played minutes, peckish for the next 60, and then sulks", function()
    local r = caught()
    Care.arrive(r, 0)
    T.eq(mood(r, 0), "content 1200")
    T.eq(mood(r, 1199), "content 1")
    T.eq(mood(r, 1200), "peckish 3600")
    T.eq(mood(r, 4799), "peckish 1")
    T.eq(mood(r, 4800), "sulking")
  end)

  -- living-barrel.md section 6: a fish from the Reserve is a new arrival too, whatever it was before.
  T.it("is Content, though it was sulking or making up when it left for the Reserve", function()
    local r = caught()
    T.eq(mood(r, 50000), "sulking")
    Care.arrive(r, 50000)
    T.eq(mood(r, 50000), "content 1200")
    Care.feed(r, 60000, false)
    T.eq(mood(r, 60100), "making 800")
    Care.arrive(r, 60100)
    T.eq(mood(r, 60100), "content 1200")
  end)

  -- K5's hours of care decide growth from R5 on, so a stay in the Reserve must not cost them.
  T.it("keeps the hours of care it had", function()
    local r = caught()
    Care.step(r, "content", 61200)
    Care.arrive(r, 70000)
    T.eq(r.careSec, 61200)
  end)
end)

T.describe("A meal", function()
  -- K1 with all three ranks of Hearty Rations, then K52's extra hour.
  T.it("can keep a Hardy fish fed for up to 232 minutes and 30 seconds", function()
    T.eq(Care.longest(), 232.5)
  end)

  -- K1 (gdd.md:180): 120 minutes, 30 more for a Hardy fish and 30 less for a Delicate one.
  T.it("lasts a Hardy fish 150 played minutes and a Delicate one 90", function()
    local hardy, delicate = caught(), caught()
    T.eq(Care.feed(hardy, 100000, true), true)
    T.eq(Care.feed(delicate, 100000, false), true)
    T.eq(mood(hardy, 108999), "content 1")
    T.eq(mood(hardy, 109000), "peckish 3600")
    T.eq(mood(delicate, 105399), "content 1")
    T.eq(mood(delicate, 105400), "peckish 3600")
  end)

  -- K3 (gdd.md:182, :320): the first 15 minutes of the meal that ends a sulk.
  T.it("has a sulking fish make up for 15 minutes first, and is no longer for it", function()
    local r = caught()
    Care.arrive(r, 0)
    T.eq(Care.feed(r, 4800, true), true)
    T.eq(mood(r, 4800), "making 900")
    T.eq(mood(r, 4800 + 899), "making 1")
    T.eq(mood(r, 4800 + 900), "content 8100")
    T.eq(mood(r, 4800 + 9000), "peckish 3600")
  end)

  T.it("leaves a fish that is fed as it is, making up or Content", function()
    local r = caught()
    Care.feed(r, 100000, true)
    for _, now in ipairs({ 100000, 100899, 100900, 108999 }) do
      T.eq(Care.feed(r, now, true), false, "at " .. now)
      T.eq(r.fedUntil, 109000, "at " .. now)
      T.eq(r.makeUntil, 100900, "at " .. now)
    end
    T.eq(Care.feed(r, 109000, true), true, "hungry again")
  end)

  T.it("makes a peckish fish Content at once", function()
    for _, now in ipairs({ 1200, 4799 }) do
      local r = caught()
      Care.arrive(r, 0)
      r.makeUntil = 9999 -- left over from another meal
      T.eq(Care.feed(r, now, false), true, "at " .. now)
      T.eq(mood(r, now), "content 5400", "at " .. now)
    end
  end)
end)

-- Only a save that was damaged, or that lost its played clock, holds such times. Making up takes at most 15 minutes (K3).
T.describe("A damaged pair of times", function()
  T.it("never shows more seconds than a meal can give", function()
    local function shows(fedUntil, makeUntil, want)
      local r = caught()
      r.fedUntil, r.makeUntil = fedUntil, makeUntil
      T.eq(mood(r, 1000), want, fedUntil .. " and " .. makeUntil)
    end
    shows(1200, 9999, "making 200") -- it is hungry again before it has made up
    shows(500000, 0, "content 13950")
    shows(500000, 1001, "making 1")
    shows(500000, 400000, "making 900")
    shows(2 ^ 53 - 1, 2 ^ 53 - 1, "making 900")
  end)
end)

T.describe("A mood", function()
  -- gdd.md:317-320.
  T.it("says how much of its Glimmer a fish makes", function()
    T.eq(Care.output("content"), 1)
    T.eq(Care.output("making"), 0.5)
    T.eq(Care.output("peckish"), 0.5)
    T.eq(Care.output("sulking"), 0)
  end)

  -- K5 (gdd.md:184): hours of care are played hours fed or peckish. Under /aquarium fast one second counts as 20.
  T.it("lets the hours of care grow, except while the fish sulks", function()
    local r = caught()
    Care.step(r, "content", 1)
    T.eq(r.careSec, 1)
    Care.step(r, "making", 20)
    T.eq(r.careSec, 21)
    Care.step(r, "peckish", 1)
    T.eq(r.careSec, 22)
    Care.step(r, "sulking", 20)
    T.eq(r.careSec, 22)
  end)
end)

-- The counts of a new save (living-barrel.md section 1), and a tank of so many hungry fish.
local function counts() return { live = 7, feedHour = 0, feedXP = 0 } end
local function hungry(n)
  local list = {}
  for i = 1, n do list[i] = { r = caught(), hardy = i % 2 == 1 } end
  return list
end

T.describe("Feed all", function()
  T.it("feeds the hungry fish, each its own meal, and pays one XP for the click", function()
    local list, c = hungry(4), counts()
    Care.arrive(list[1].r, 99000)
    Care.feed(list[2].r, 99000, false)
    T.deepEq(Care.feedAll(list, 100000, c), { fed = 2, xp = 1 })
    T.eq(mood(list[1].r, 100000), "content 200", "a new arrival is left alone")
    T.eq(mood(list[2].r, 101000), "content 3400", "a fed fish is left alone")
    T.eq(mood(list[3].r, 101000), "content 8000", "a Hardy one")
    T.eq(mood(list[4].r, 101000), "content 4400", "a Delicate one")
  end)

  T.it("changes nothing and pays nothing when no fish is hungry", function()
    local list, c = hungry(2), counts()
    Care.feedAll(list, 100000, c)
    local after = { ns.Util.deepCopy(list), ns.Util.deepCopy(c) }
    T.deepEq(Care.feedAll(list, 100000, c), { fed = 0, xp = 0 }, "the same second")
    T.deepEq(Care.feedAll(list, 105399, c), { fed = 0, xp = 0 }, "the last second they are both fed, an hour later")
    T.deepEq({ list, c }, after)
    T.deepEq(Care.feedAll({}, 200000, c), { fed = 0, xp = 0 }, "an empty tank")
    T.deepEq({ list, c }, after)
  end)

  -- K28 (gdd.md:207): 10 XP in a played hour. Hour 27 runs from 97,200 to 100,799.
  T.it("pays for ten clicks in a played hour, and again from the first second of the next", function()
    local c, paid = counts(), {}
    local function click(now)
      local got = Care.feedAll(hungry(1), now, c)
      T.eq(got.fed, 1, "fed at " .. now)
      return got.xp
    end
    for i = 1, 10 do paid[i] = click(97199 + i) end
    T.eq(table.concat(paid, " "), "1 1 1 1 1 1 1 1 1 1")
    T.eq(click(97210), 0, "the eleventh")
    T.eq(click(100799), 0, "the last second of the hour")
    T.deepEq(c, { live = 7, feedHour = 27, feedXP = 10 })
    T.eq(click(100800), 1, "the first of the next hour")
    T.deepEq(c, { live = 7, feedHour = 28, feedXP = 1 })
  end)
end)

-- The owner's rule itself: "nothing the player owns is ever lost".
T.describe("A fish nobody feeds for 1,000 hours", function()
  T.it("is still there, has lost nothing, and one meal brings it back", function()
    local aq = ns.Aquarium.new()
    local id = ns.Aquarium.add(aq, caught(), "brook")
    Care.arrive(aq.residents[id], 0)
    local before = ns.Util.deepCopy(aq)
    local now = 0
    local function live(sec)
      for _ = 1, sec / 60 do
        local r = aq.residents[id]
        Care.step(r, (Care.mood(r, now)), 60)
        now = now + 60
      end
    end
    live(1000 * 3600)
    T.eq(mood(aq.residents[id], now), "sulking")
    before.residents[id].careSec = 4800 -- the 80 minutes before it sulked
    T.deepEq(aq, before)

    T.eq(Care.feed(aq.residents[id], now, false), true)
    live(900)
    T.eq(mood(aq.residents[id], now), "content 4500")
    T.eq(aq.residents[id].careSec, 5700)
  end)
end)
