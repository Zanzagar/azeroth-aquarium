-- Adapters/Comm.lua: the social transport over addon messages (send queue, throttle, receive).
-- Implements docs/design/owner-forks.md#decided-social-2026-12-01. Evidence tier: stub-verified
-- (tests/stubs/wow_env.lua's C_ChatInfo stubs; result codes from the client docs' ChatConstants).
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local HELLO = { proto = 1, min = 1, addon = "0.1.0-dev" }

-- Boot the addon; setup(env, ctl) runs before load, for extra client stubs.
local function boot(setup)
  local env, ctl = W.new()
  if setup then setup(env, ctl) end
  local ns = W.boot(env)
  local got = {}
  ns.bus:On("COMM_MESSAGE", function(mtype, payload, info)
    got[#got + 1] = { type = mtype, payload = payload, info = info }
  end)
  return ns.Comm, ctl, got, ns, env
end

-- Our own addon messages, oldest first. Also asserts that nothing was reported to the error
-- handler (Comm's pump and Main's module hooks report errors there instead of raising).
local function sent(ctl)
  T.deepEq(ctl.errors, {}, "errors reported")
  local out = {}
  for _, s in ipairs(ctl.addonSends) do if s.prefix == "AzAq" then out[#out + 1] = s end end
  return out
end

-- Fire CHAT_MSG_ADDON as the client does: (prefix, text, channel, sender, target, zoneChannelID,
-- localID, name, instanceID).
local function deliver(ctl, line, channel, sender, prefix)
  ctl.fire("CHAT_MSG_ADDON", prefix or "AzAq", line, channel or "GUILD", sender or "Ann Lee", "Tester", 0, 0, "", 0)
end

T.describe("Comm basics", function()
  T.it("registers as a module and claims the AzAq prefix at load", function()
    local Comm, ctl, _, ns = boot()
    T.eq(ns.modules.Comm, Comm)
    T.eq(ctl.prefixes.AzAq, true)
    T.eq(Comm:Status().prefix, 0, "Enum.RegisterAddonMessagePrefixResult.Success")
  end)

  T.it("reports a prefix the client would not register (it can't hear anything then)", function()
    local Comm = boot(function(_, c)
      c.api("C_ChatInfo.RegisterAddonMessagePrefix", function() return 3 end)
    end)
    T.eq(Comm:Status().prefix, 3, "MaxPrefixes")
  end)

  T.it("sends a typed message as one addon message under its own prefix", function()
    local Comm, ctl = boot()
    local ok, id = Comm:Send("hello", HELLO, "GUILD")
    T.eq(ok, true)
    T.eq(type(id), "number")
    local out = sent(ctl)
    T.eq(#out, 1)
    T.eq(out[1].chatType, "GUILD")
    T.eq(out[1].target, nil)
    T.truthy(out[1].msg:find("^1:hello:[0-9a-z]+:1:1:{Saddon;S0%.1%.0%-dev;Smin;I1Sproto;I1}$"), out[1].msg)
  end)

  T.it("emits what another player sends as COMM_MESSAGE, with who sent it and how", function()
    local Comm, ctl, got = boot()
    Comm:Send("hello", HELLO, "GUILD")
    deliver(ctl, sent(ctl)[1].msg, "GUILD", "Ann Lee")
    T.eq(#got, 1)
    T.eq(got[1].type, "hello")
    T.deepEq(got[1].payload, HELLO)
    T.deepEq(got[1].info, { name = "Ann Lee", channel = "GUILD", isSelf = false })
  end)
end)

T.describe("Comm receive guards", function()
  T.it("processes nothing but its own prefix", function()
    local Comm, ctl, got = boot()
    Comm:Send("hello", HELLO, "GUILD")
    local line = sent(ctl)[1].msg
    for _, prefix in ipairs({ "AzAqProbe", "azaq", "AzAq ", "AzA", "OtherAddon", "" }) do
      deliver(ctl, line, "GUILD", "Ann Lee", prefix)
      deliver(ctl, "garbage", "GUILD", "Ann Lee", prefix)
    end
    T.eq(#got, 0, "no message from another prefix")
    local st = Comm:Stats()
    T.eq(st.received, 0)
    T.deepEq(st.dropped, {}, "not even counted as a drop")
  end)

  T.it("drops garbage under its prefix without raising, and counts why", function()
    local Comm, ctl, got = boot()
    local lines = { "garbage", "", "1:hello:1:1:1:{", "1:hello:2:1:1:\0", string.rep("x", 300), 42, nil,
      "1:hello:3:1:1:{Saddon;Sx;Sextra;TSmin;I1Sproto;I1}" }
    for i = 1, 8 do deliver(ctl, lines[i]) end -- 8: lines has a nil hole
    T.eq(#got, 0)
    T.deepEq(Comm:Stats().dropped, { header = 5, decode = 2, schema = 1 })
  end)

  T.it("drops lines that arrive on routes it never uses", function()
    local Comm, ctl, got = boot()
    Comm:Send("hello", HELLO, "GUILD")
    local line = sent(ctl)[1].msg
    for _, channel in ipairs({ "CHANNEL", "SAY", "OFFICER", "INSTANCE_CHAT", 5 }) do deliver(ctl, line, channel) end
    T.eq(#got, 0)
    T.deepEq(Comm:Stats().dropped, { route = 5 })
  end)

  T.it("never compares, measures or indexes a secret value", function()
    local secret = newproxy(true)
    local mt = getmetatable(secret)
    for _, ev in ipairs({ "__len", "__concat", "__index", "__lt", "__le", "__call", "__tostring" }) do
      mt[ev] = function() error("touched a secret value via " .. ev) end
    end
    local Comm, ctl, got = boot(function(env)
      env.issecretvalue = function(v) return v == secret end
    end)
    Comm:Send("hello", HELLO, "GUILD")
    local line = sent(ctl)[1].msg
    deliver(ctl, line, "GUILD", "Ann Lee", secret)
    T.deepEq(Comm:Stats().dropped, {}, "a secret prefix may not be ours; nothing to count")
    deliver(ctl, secret, "GUILD", "Ann Lee")
    deliver(ctl, line, secret, "Ann Lee")
    deliver(ctl, line, "GUILD", secret)
    T.eq(#got, 0)
    T.deepEq(Comm:Stats().dropped, { secret = 3 })
  end)
end)

T.describe("Comm pacing and priority", function()
  local function routes(list, from)
    local out = {}
    for i = from or 1, #list do out[#out + 1] = list[i].chatType .. (list[i].target and (">" .. list[i].target) or "") end
    return out
  end

  T.it("paces every route through one bucket: a burst of 4, then one message every 1.25 s", function()
    local Comm, ctl = boot()
    for _ = 1, 3 do Comm:Send("hello", HELLO, "GUILD") end
    for _ = 1, 3 do Comm:Send("hello", HELLO, "WHISPER", "Bob Ray") end
    T.eq(#sent(ctl), 4, "the burst")
    ctl.advance(1)
    T.eq(#sent(ctl), 4, "nothing before 1.25 s")
    ctl.advance(0.25)
    T.eq(#sent(ctl), 5)
    ctl.advance(1.25)
    T.eq(#sent(ctl), 6)
    ctl.advance(10)
    T.eq(#sent(ctl), 6, "nothing left")
    T.eq(Comm:Stats().queued, 0)
    T.deepEq(routes(sent(ctl)), { "GUILD", "GUILD", "GUILD", "WHISPER>Bob Ray", "WHISPER>Bob Ray", "WHISPER>Bob Ray" })
  end)

  T.it("takes turns between routes that are waiting", function()
    local Comm, ctl = boot()
    for _ = 1, 4 do Comm:Send("hello", HELLO, "PARTY") end
    Comm:Send("hello", HELLO, "GUILD")
    Comm:Send("hello", HELLO, "GUILD")
    Comm:Send("hello", HELLO, "WHISPER", "Bob Ray")
    Comm:Send("hello", HELLO, "WHISPER", "Bob Ray")
    ctl.advance(5)
    T.deepEq(routes(sent(ctl), 5), { "GUILD", "WHISPER>Bob Ray", "GUILD", "WHISPER>Bob Ray" })
  end)

  T.it("sends control messages before data queued earlier", function()
    local Comm, ctl = boot()
    for _ = 1, 4 do Comm:Send("tank-card", {}, "PARTY") end
    Comm:Send("tank-card", {}, "GUILD")
    Comm:Send("tank-card", {}, "GUILD")
    Comm:Send("hello", HELLO, "GUILD")
    ctl.advance(1.25)
    T.truthy(sent(ctl)[5].msg:find("^1:hello:"), "hello jumps the queue: " .. sent(ctl)[5].msg)
    ctl.advance(2.5)
    T.truthy(sent(ctl)[6].msg:find("^1:tank%-card:") and sent(ctl)[7].msg:find("^1:tank%-card:"))
  end)

  T.it("sends control on one route before data waiting on another, whoever's turn it is", function()
    local Comm, ctl = boot()
    for _ = 1, 4 do Comm:Send("hello", HELLO, "GUILD") end
    Comm:Send("tank-card", {}, "PARTY")
    Comm:Send("hello", HELLO, "WHISPER", "Bob Ray")
    ctl.advance(1.25)
    T.eq(sent(ctl)[5].chatType, "WHISPER", "control first, though PARTY was queued earlier")
    ctl.advance(1.25)
    T.eq(sent(ctl)[6].chatType, "PARTY")
  end)

  T.it("lets a started message finish before control queued after it (Codex pass 2)", function()
    local Comm, ctl = boot()
    Comm.ANSWER_HELLO = true -- the ten peers' asks are answered (R3 behaviour)
    Comm:RegisterType("test-blob", { priority = "data", fields = { text = { type = "string", maxLen = 4000 } } })
    Comm:Send("test-blob", { text = string.rep("0123456789", 100) }, "GUILD")
    T.eq(#sent(ctl), 4, "4 of 5 parts in the burst")
    Comm:Send("hello", HELLO, "GUILD")
    for i = 1, 10 do deliver(ctl, "1:hello:" .. i .. ":1:1:{Saddon;Sx;Sask;TSmin;I1Sproto;I1}", "GUILD", "Peer" .. i) end
    ctl.advance(1.25)
    T.truthy(sent(ctl)[5].msg:find("^1:test%-blob:[0-9a-z]+:5:5:"), "part 5 next: " .. sent(ctl)[5].msg:sub(1, 30))
    ctl.advance(20)
    T.eq(Comm:Stats().sent, 12, "then the hello and the ten answers")
  end)

  T.it("sends a long message as consecutive parts that arrive whole", function()
    local Comm, ctl, got = boot()
    Comm:RegisterType("test-blob", { priority = "data", fields = { text = { type = "string", maxLen = 4000 } } })
    local text = string.rep("0123456789", 100)
    T.eq(Comm:Send("test-blob", { text = text }, "GUILD"), true)
    T.eq(#sent(ctl), 4, "4 of 5 parts in the burst")
    ctl.advance(1.25)
    T.eq(#sent(ctl), 5)
    for _, s in ipairs(sent(ctl)) do deliver(ctl, s.msg, "GUILD", "Ann Lee") end
    T.eq(#got, 1)
    T.eq(got[1].type, "test-blob")
    T.eq(got[1].payload.text, text)
  end)
end)

T.describe("Comm send results", function()
  -- SendAddonMessage scripted per attempt: each call takes the next code (Success once the list is
  -- empty; false means "return nothing") and is logged with the clock.
  local function scripted(codes)
    local attempts = {}
    local function setup(_, ctl)
      ctl.api("C_ChatInfo.SendAddonMessage", function(prefix, msg, chatType, target)
        local code = 0
        if #codes > 0 then code = table.remove(codes, 1) end
        attempts[#attempts + 1] = { prefix = prefix, msg = msg, chatType = chatType, target = target, at = ctl.clock }
        if code == false then return nil end
        return code
      end)
    end
    return setup, attempts
  end
  local function at(attempts)
    local out = {}
    for i, a in ipairs(attempts) do out[i] = a.at - 1000 end
    return out
  end
  local function failures(ns)
    local list = {}
    ns.bus:On("COMM_SEND_FAILED", function(mtype, id, reason, route, target)
      -- No assertion in here: the bus catches handler errors. A bad id shows up in the record instead.
      list[#list + 1] = (type(id) == "number" and "" or "BAD-ID ") .. mtype .. ":" .. reason .. ":" .. route
        .. (target and (">" .. target) or "")
    end)
    return list
  end

  T.it("keeps a throttled message, drains the bucket, backs off and resends the same line", function()
    local setup, attempts = scripted({ 3, 3 })
    local Comm, ctl = boot(setup)
    Comm:Send("hello", HELLO, "GUILD")
    ctl.advance(20)
    T.deepEq(at(attempts), { 0, 1.25, 3.25 }, "1 s backoff (bucket refills at 1.25 s), then 2 s")
    T.eq(attempts[3].msg, attempts[1].msg)
    local st = Comm:Stats()
    T.eq(st.throttled, 2)
    T.eq(st.sent, 1)
    T.eq(st.queued, 0)
  end)

  T.it("treats ChannelThrottle like a throttle", function()
    local setup, attempts = scripted({ 8 })
    local Comm, ctl = boot(setup)
    Comm:Send("hello", HELLO, "GUILD")
    ctl.advance(20)
    T.deepEq(at(attempts), { 0, 1.25 })
    T.eq(Comm:Stats().throttled, 1)
  end)

  T.it("waits out a lockdown with a longer backoff, 5 s then 10 s", function()
    local setup, attempts = scripted({ 11, 11 })
    local Comm, ctl = boot(setup)
    Comm:Send("hello", HELLO, "GUILD")
    ctl.advance(60)
    T.deepEq(at(attempts), { 0, 5, 15 })
    T.eq(Comm:Stats().lockdowns, 2)
    T.eq(Comm:Stats().sent, 1)
  end)

  T.it("starts the backoff again from 1 s after a success", function()
    local setup, attempts = scripted({ 3, 0, 3 })
    local Comm, ctl = boot(setup)
    Comm:Send("hello", HELLO, "GUILD")
    ctl.advance(1.25)
    Comm:Send("hello", HELLO, "GUILD")
    ctl.advance(20)
    T.deepEq(at(attempts), { 0, 1.25, 2.5, 3.75 })
  end)

  T.it("drops everything queued for an offline whisper target, and says so", function()
    local setup = scripted({ 0, 0, 0, 0, 12 })
    local Comm, ctl, _, ns = boot(setup)
    local failed = failures(ns)
    for _ = 1, 4 do Comm:Send("hello", HELLO, "PARTY") end
    Comm:Send("hello", HELLO, "WHISPER", "Gone Guy")
    Comm:Send("tank-card", {}, "WHISPER", "Gone Guy")
    Comm:Send("hello", HELLO, "GUILD")
    ctl.advance(20)
    T.deepEq(failed, { "hello:offline:WHISPER>Gone Guy", "tank-card:offline:WHISPER>Gone Guy" })
    T.eq(Comm:Stats().sent, 5, "the guild message still went")
    T.deepEq(Comm:Stats().failed, { offline = 2 })
  end)

  T.it("drops a route's queue when the player is not in a group or guild", function()
    local setup = scripted({ 5, 10 })
    local Comm, ctl, _, ns = boot(setup)
    local failed = failures(ns)
    Comm:Send("hello", HELLO, "PARTY")
    Comm:Send("hello", HELLO, "GUILD")
    ctl.advance(20)
    T.deepEq(failed, { "hello:no-group:PARTY", "hello:no-guild:GUILD" })
  end)

  T.it("retries a general error or a missing answer up to 3 attempts, then gives up", function()
    local setup, attempts = scripted({ 9, false, 9 })
    local Comm, ctl, _, ns = boot(setup)
    local failed = failures(ns)
    Comm:Send("hello", HELLO, "GUILD")
    ctl.advance(60)
    T.deepEq(at(attempts), { 0, 2, 6 }, "2 s then 4 s")
    T.deepEq(failed, { "hello:error:GUILD" })
    T.eq(Comm:Stats().queued, 0)
  end)

  T.it("drops a message the client refuses outright and carries on with the next", function()
    local setup, attempts = scripted({ 2 })
    local Comm, ctl, _, ns = boot(setup)
    local failed = failures(ns)
    Comm:Send("hello", HELLO, "GUILD")
    Comm:Send("tank-card", {}, "GUILD")
    ctl.advance(5)
    T.deepEq(failed, { "hello:refused:GUILD" })
    T.eq(#attempts, 2)
    T.eq(Comm:Stats().sent, 1)
  end)
end)

T.describe("Comm restrictions", function()
  -- Enum.AddOnRestrictionType: Combat 0, Encounter 1, ..., Chat 5; AddOnRestrictionState: Inactive 0,
  -- Activating 1, Active 2 (ForeverAPI docs/systems/RestrictedActionsConstants.md).
  local CHAT, COMBAT, ENCOUNTER = 5, 0, 1

  T.it("queues but sends nothing while a restriction is active, then sends when it lifts", function()
    local Comm, ctl, _, ns = boot()
    local status = {}
    ns.bus:On("COMM_STATUS", function(s) status[#status + 1] = s end)
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", CHAT, 1)
    T.eq(Comm:Send("hello", HELLO, "GUILD"), true, "accepted into the queue")
    ctl.advance(50) -- under the 60 s a control message may wait
    T.eq(#sent(ctl), 0, "nothing while restricted, timers included")
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", CHAT, 0)
    T.eq(#sent(ctl), 1, "sent as soon as the restriction lifts")
    T.deepEq(status, { "paused", "ready" })
  end)

  T.it("stays paused until every restriction has lifted", function()
    local Comm, ctl = boot()
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", COMBAT, 1)
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", CHAT, 2)
    Comm:Send("hello", HELLO, "GUILD")
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", COMBAT, 0)
    ctl.advance(5)
    T.eq(#sent(ctl), 0, "chat still restricted")
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", CHAT, 0)
    T.eq(#sent(ctl), 1)
  end)

  T.it("reads the restriction state at login, outside the event", function()
    local Comm, ctl = boot(function(_, c)
      c.api("C_RestrictedActions.GetAddOnRestrictionState", function(t) return t == ENCOUNTER and 2 or 0 end)
    end)
    Comm:Send("hello", HELLO, "GUILD")
    T.eq(#sent(ctl), 0, "logged in during an encounter")
    T.eq(Comm:Status().state, "paused")
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", ENCOUNTER, 0)
    T.eq(#sent(ctl), 1)
    T.eq(Comm:Status().state, "ready")
  end)

  T.it("ignores malformed or secret restriction events", function()
    local secret = newproxy(true)
    getmetatable(secret).__index = function() error("touched a secret") end
    local Comm, ctl = boot(function(env) env.issecretvalue = function(v) return v == secret end end)
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", nil, nil)
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", "Chat", 2)
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", secret, 2)
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", CHAT, secret)
    Comm:Send("hello", HELLO, "GUILD")
    T.eq(#sent(ctl), 1)
  end)
end)

T.describe("Comm on Trial and Veteran accounts", function()
  for _, api in ipairs({ "IsTrialAccount", "IsVeteranTrialAccount" }) do
    T.it("receives but never sends when " .. api .. "() is true", function()
      local Comm, ctl, got = boot(function(_, c) c.api(api, function() return true end) end)
      T.deepEq({ Comm:Send("hello", HELLO, "GUILD") }, { false, "account" })
      ctl.advance(10)
      T.eq(#sent(ctl), 0)
      T.eq(Comm:Status().state, "account")
      deliver(ctl, "1:hello:5:1:1:{Saddon;Sx;Smin;I1Sproto;I1}", "GUILD", "Ann Lee")
      T.eq(#got, 1, "still hears others")
    end)
  end

  T.it("sends normally when both read false", function()
    local Comm, ctl = boot(function(_, c)
      c.api("IsTrialAccount", function() return false end)
      c.api("IsVeteranTrialAccount", function() return false end)
    end)
    T.eq(Comm:Send("hello", HELLO, "GUILD"), true)
    T.eq(#sent(ctl), 1)
    T.eq(Comm:Status().state, "ready")
  end)
end)

T.describe("Comm routes, broadcast and queue limits", function()
  T.it("broadcasts to the guild and to the party, under one id", function()
    local Comm, ctl = boot()
    ctl.guild, ctl.group = true, true
    local ok, id, routes = Comm:Broadcast("hello", HELLO)
    T.eq(ok, true)
    T.eq(type(id), "number")
    T.deepEq(routes, { "GUILD", "PARTY" })
    local out = sent(ctl)
    T.eq(#out, 2)
    T.eq(out[1].chatType, "GUILD")
    T.eq(out[2].chatType, "PARTY")
    T.eq(out[1].msg, out[2].msg, "the same line, so receivers keep one copy")
  end)

  T.it("broadcasts to the raid instead of the party when in a raid", function()
    local Comm, ctl = boot()
    ctl.group, ctl.raid = true, true
    local ok, _, routes = Comm:Broadcast("hello", HELLO)
    T.eq(ok, true)
    T.deepEq(routes, { "RAID" })
    T.eq(sent(ctl)[1].chatType, "RAID")
  end)

  T.it("has nobody to broadcast to outside a guild and a group", function()
    local Comm, ctl = boot()
    T.deepEq({ Comm:Broadcast("hello", HELLO) }, { false, "no-route" })
    T.eq(#sent(ctl), 0)
  end)

  T.it("delivers a broadcast heard on two routes once", function()
    local Comm, ctl, got = boot()
    ctl.guild, ctl.group = true, true
    Comm:Broadcast("hello", HELLO)
    local out = sent(ctl)
    deliver(ctl, out[1].msg, "GUILD", "Ann Lee")
    deliver(ctl, out[2].msg, "PARTY", "Ann Lee")
    T.eq(#got, 1)
    T.eq(got[1].info.channel, "GUILD", "the first route to arrive")
    T.deepEq(Comm:Stats().dropped, { dup = 1 })
  end)

  T.it("whispers the name exactly as given and ignores a target on group routes", function()
    local Comm, ctl = boot()
    Comm:Send("hello", HELLO, "WHISPER", "Ann Lee")
    Comm:Send("hello", HELLO, "WHISPER", "Ann-Lee")
    Comm:Send("hello", HELLO, "GUILD", "Bob Ray")
    local out = sent(ctl)
    T.eq(out[1].target, "Ann Lee")
    T.eq(out[2].target, "Ann-Lee")
    T.eq(out[3].target, nil)
  end)

  T.it("refuses bad routes, unusable whisper targets, unknown types and invalid payloads", function()
    local Comm, ctl = boot()
    local cases = {
      { { "hello", HELLO, "CHANNEL" }, "route" },
      { { "hello", HELLO, "SAY" }, "route" },
      { { "hello", HELLO, nil }, "route" },
      { { "hello", HELLO, "WHISPER" }, "target" },
      { { "hello", HELLO, "WHISPER", "" }, "target" },
      { { "hello", HELLO, "WHISPER", "Ann|Lee" }, "target" },
      { { "hello", HELLO, "WHISPER", "Ann\nLee" }, "target" },
      { { "hello", HELLO, "WHISPER", string.rep("a", 65) }, "target" },
      { { "hello", HELLO, "WHISPER", 42 }, "target" },
      { { "nope", {}, "GUILD" }, "type" },
      { { "hello", { proto = 1, min = 1 }, "GUILD" }, "missing:addon" },
    }
    for _, c in ipairs(cases) do
      local args = c[1]
      T.deepEq({ Comm:Send(args[1], args[2], args[3], args[4]) }, { false, c[2] }, c[2])
    end
    T.eq(#sent(ctl), 0)
    T.eq(Comm:Stats().queued, 0)
  end)

  T.it("holds at most 64 messages, refusing more rather than growing", function()
    local Comm, ctl = boot()
    ctl.guild, ctl.group = true, true
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 2)
    for i = 1, 63 do T.eq(Comm:Send("hello", HELLO, "GUILD"), true, "message " .. i) end
    T.deepEq({ Comm:Broadcast("hello", HELLO) }, { false, "queue-full" }, "two routes need two places")
    T.eq(Comm:Send("hello", HELLO, "GUILD"), true, "the 64th")
    T.deepEq({ Comm:Send("hello", HELLO, "GUILD") }, { false, "queue-full" })
    T.eq(Comm:Stats().queued, 64)
  end)

  T.it("makes room by dropping expired messages even while paused (Codex pass 2)", function()
    local Comm, ctl = boot()
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 2)
    for _ = 1, 64 do Comm:Send("hello", HELLO, "GUILD") end
    T.deepEq({ Comm:Send("hello", HELLO, "GUILD") }, { false, "queue-full" })
    ctl.advance(61)
    T.eq(Comm:Send("hello", HELLO, "GUILD"), true, "the 64 expired hellos no longer hold places")
    T.eq(Comm:Stats().queued, 1)
    T.eq(Comm:Stats().failed.expired, 64)
    local Comm2, ctl2 = boot()
    ctl2.guild, ctl2.group = true, true
    ctl2.fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 2)
    for _ = 1, 64 do Comm2:Send("hello", HELLO, "GUILD") end
    ctl2.advance(61)
    T.eq(Comm2:Broadcast("hello", HELLO), true, "a broadcast makes room the same way")
    T.eq(Comm2:Stats().queued, 2)
  end)

  T.it("drops messages that waited too long: control after 60 s, data after 300 s", function()
    local Comm, ctl, _, ns = boot()
    local failed = {}
    ns.bus:On("COMM_SEND_FAILED", function(mtype, _, reason) failed[#failed + 1] = mtype .. ":" .. reason end)
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 2)
    Comm:Send("hello", HELLO, "GUILD")
    Comm:Send("tank-card", {}, "GUILD")
    ctl.advance(61)
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 0)
    T.deepEq(failed, { "hello:expired" })
    T.eq(#sent(ctl), 1, "the data message still went")
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 2)
    Comm:Send("tank-card", {}, "GUILD")
    ctl.advance(301)
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", 5, 0)
    T.deepEq(failed, { "hello:expired", "tank-card:expired" })
  end)
end)

T.describe("Comm hello handshake", function()
  local ASK = "{Saddon;Sx;Sask;TSmin;I1Sproto;I1}"
  local NO_ASK = "{Saddon;Sx;Smin;I1Sproto;I1}"
  local function hello(id, body) return "1:hello:" .. id .. ":1:1:" .. body end

  -- ns.VERSION is the packager token's value: "dev" in an unpackaged checkout (Core/Init.lua).
  T.it("Hello asks with this build's protocol and version", function()
    local Comm, ctl, _, ns = boot()
    T.eq(ns.VERSION, "dev")
    T.eq(Comm:Hello("GUILD"), true)
    T.eq(sent(ctl)[1].msg:match("^1:hello:[0-9a-z]+:1:1:(.*)$"), "{Saddon;Sdev;Sask;TSmin;I1Sproto;I1}")
  end)

  T.it("answers nothing by default: an asking hello is recorded and reported, and nothing is sent", function()
    local Comm, ctl, got = boot()
    T.eq(Comm.ANSWER_HELLO, false, "answers are off until the social milestone (R3)")
    deliver(ctl, hello("a", ASK), "GUILD", "Ann Lee")
    ctl.advance(120)
    T.eq(#sent(ctl), 0, "an answer was sent")
    T.eq(#got, 1, "COMM_MESSAGE")
    T.eq(got[1].type, "hello")
    T.truthy(Comm:Peer("Ann Lee"), "the peer is recorded")
  end)

  T.it("answers a hello that asks, by whisper to the asker, at most once a minute", function()
    local Comm, ctl = boot()
    Comm.ANSWER_HELLO = true -- R3 behaviour
    deliver(ctl, hello("a", ASK), "GUILD", "Ann Lee")
    local out = sent(ctl)
    T.eq(#out, 1)
    T.eq(out[1].chatType, "WHISPER")
    T.eq(out[1].target, "Ann Lee")
    T.eq(out[1].msg:match("^1:hello:[0-9a-z]+:1:1:(.*)$"), "{Saddon;Sdev;Smin;I1Sproto;I1}", "no ask back")
    deliver(ctl, hello("b", ASK), "GUILD", "Ann Lee")
    ctl.advance(59)
    deliver(ctl, hello("c", ASK), "GUILD", "Ann Lee")
    T.eq(#sent(ctl), 1, "one answer a minute")
    ctl.advance(1)
    deliver(ctl, hello("d", ASK), "GUILD", "Ann Lee")
    T.eq(#sent(ctl), 2)
  end)

  T.it("stays quiet for a hello that does not ask, and for its own", function()
    local Comm, ctl = boot()
    deliver(ctl, hello("a", NO_ASK), "GUILD", "Ann Lee")
    deliver(ctl, hello("b", ASK), "GUILD", "Tester")
    T.eq(#sent(ctl), 0)
    T.eq(Comm:Peer("Tester"), nil, "never its own peer")
  end)

  T.it("remembers each peer's protocol and whether it can talk to them", function()
    local Comm, ctl = boot()
    deliver(ctl, hello("a", NO_ASK), "GUILD", "Ann Lee")
    deliver(ctl, hello("b", "{Saddon;S2.0;Smin;I2Sproto;I3}"), "GUILD", "Bob Ray")
    local ann = Comm:Peer("Ann Lee")
    T.deepEq({ ann.proto, ann.min, ann.addon, ann.compatible }, { 1, 1, "x", true })
    local bob = Comm:Peer("Bob Ray")
    T.deepEq({ bob.proto, bob.min, bob.addon, bob.compatible }, { 3, 2, "2.0", false })
    T.eq(Comm:Peer("Cy Doe"), nil)
  end)

  T.it("delivers a broadcast once even if another sender's 1024 lines arrive between its copies (verifier wire-1)", function()
    local _, ctl, got = boot()
    deliver(ctl, hello("a", NO_ASK), "GUILD", "Ann Lee")
    T.eq(#got, 1)
    local digits = "0123456789abcdefghijklmnopqrstuvwxyz"
    for n = 1, 1024 do -- valid headers whose chunks do not decode, as fast as whispers may come
      local id, m = "", n
      repeat
        local d = m % 36
        id = digits:sub(d + 1, d + 1) .. id
        m = math.floor(m / 36)
      until m == 0
      deliver(ctl, "1:hello:" .. id .. ":1:1:x", "WHISPER", "Bob Ray")
    end
    ctl.advance(1.25)
    deliver(ctl, hello("a", NO_ASK), "PARTY", "Ann Lee") -- the same broadcast's second route
    T.eq(#got, 1, "delivered twice")
    T.eq(#ctl.errors, 0)
  end)

  -- Codex integration pass 1: MAX_QUEUED bounds a sender's backlog, not its sends between a
  -- broadcast's two copies; the PARTY copy may wait while newer control messages go first.
  T.it("delivers a broadcast once even when its sender sends all its bucket allows between the copies", function()
    local Comm, ctl, got = boot()
    local digits = "0123456789abcdefghijklmnopqrstuvwxyz"
    local function b36(n)
      local out = ""
      repeat
        local d = n % 36
        out = digits:sub(d + 1, d + 1) .. out
        n = math.floor(n / 36)
      until n == 0
      return out
    end
    local ttl, pace = Comm.MAX_AGE.data + 30, 1 / Comm.RATE -- the receiver's memory; one refill
    deliver(ctl, hello("zz", NO_ASK), "GUILD", "Sam Fox") -- the broadcast's GUILD copy
    local n, t = 0, 0
    for _ = 2, Comm.BURST do n = n + 1; deliver(ctl, hello(b36(n), NO_ASK), "GUILD", "Sam Fox") end
    while t + 2 * pace < ttl do -- every token Sam's bucket refills, leaving one for the PARTY copy
      ctl.advance(pace)
      t = t + pace
      n = n + 1
      deliver(ctl, hello(b36(n), NO_ASK), "GUILD", "Sam Fox")
    end
    ctl.advance(pace)
    deliver(ctl, hello("zz", NO_ASK), "PARTY", "Sam Fox") -- the same broadcast's PARTY copy
    T.truthy(n > 250, "Sam sent " .. n .. " other messages between the copies")
    T.eq(#got, n + 1, "the broadcast was delivered twice")
    T.eq(Comm:Stats().dropped.dup, 1)
    T.eq(#ctl.errors, 0)
  end)

  T.it("keeps at most 200 peers, forgetting the one heard from longest ago", function()
    local Comm, ctl = boot()
    for i = 1, 201 do
      deliver(ctl, hello("a", NO_ASK), "GUILD", "Peer" .. i)
      ctl.advance(0.25)
    end
    T.eq(Comm:Peer("Peer1"), nil)
    T.truthy(Comm:Peer("Peer2"))
    T.truthy(Comm:Peer("Peer201"))
  end)

  T.it("recognises the player once the full name becomes known after an early message (Codex pass 1)", function()
    local surname
    local _, ctl, got = boot(function(_, c) c.api("UnitFullName", function() return "Tester", surname end) end)
    deliver(ctl, hello("1", NO_ASK), "GUILD", "Ann Lee")
    surname = "Smith"
    deliver(ctl, hello("2", ASK), "GUILD", "Tester Smith")
    T.eq(got[2].info.isSelf, true)
    T.eq(#sent(ctl), 0, "no answer to its own hello")
  end)

  T.it("marks the player's own messages by every form of their name", function()
    local _, ctl, got = boot(function(_, c) c.api("UnitFullName", function() return "Tester", "Smith" end) end)
    local names = { "Tester", "Tester-Smith", "Tester Smith", "Tester Smithy", "Smith", "Tester-Smit" }
    for i, name in ipairs(names) do deliver(ctl, hello(tostring(i), NO_ASK), "GUILD", name) end
    local flags = {}
    for i, g in ipairs(got) do flags[i] = g.info.isSelf end
    T.deepEq(flags, { true, true, true, false, false, false })
  end)
end)

T.describe("Comm long messages across a pause", function()
  local function blobComm()
    local Comm, ctl, got = boot()
    Comm:RegisterType("test-blob", { priority = "data", fields = { text = { type = "string", maxLen = 4000 } } })
    return Comm, ctl, got
  end
  local function partNumbers(list, from)
    local out = {}
    for i = from, #list do out[#out + 1] = tonumber(list[i].msg:match("^1:test%-blob:[0-9a-z]+:(%w+):"), 36) end
    return out
  end

  T.it("restarts at part 1 after a gap longer than receivers wait, and still arrives whole", function()
    local Comm, ctl, got = blobComm()
    local text = string.rep("0123456789", 100)
    Comm:Send("test-blob", { text = text }, "GUILD")
    T.eq(#sent(ctl), 4)
    for _, s in ipairs(sent(ctl)) do deliver(ctl, s.msg, "GUILD", "Ann Lee") end
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 1)
    ctl.advance(40)
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
    ctl.advance(1.25)
    T.deepEq(partNumbers(sent(ctl), 5), { 1, 2, 3, 4, 5 }, "the receiver dropped parts 1-4 after 30 s")
    for i = 5, #sent(ctl) do deliver(ctl, sent(ctl)[i].msg, "GUILD", "Ann Lee") end
    T.eq(#got, 1)
    T.eq(got[1].payload.text, text)
  end)

  T.it("carries on from the next part after a short gap", function()
    local Comm, ctl = blobComm()
    Comm:Send("test-blob", { text = string.rep("0123456789", 100) }, "GUILD")
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 1)
    ctl.advance(10)
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
    ctl.advance(5)
    T.deepEq(partNumbers(sent(ctl), 1), { 1, 2, 3, 4, 5 })
  end)
end)

T.describe("Comm broadcast copies far apart", function()
  T.it("delivers a broadcast once even when its second route copy leaves a minute later (Codex pass 2)", function()
    local Comm, ctl, got = boot(function(_, c)
      c.api("C_ChatInfo.SendAddonMessage", function(prefix, msg, chatType, target)
        c.addonSends[#c.addonSends + 1] = { prefix = prefix, msg = msg, chatType = chatType, target = target }
        c.fire("CHAT_MSG_ADDON", prefix, msg, chatType, "Ann Lee", "Tester", 0, 0, "", 0) -- heard as sent
        return 0
      end)
    end)
    ctl.guild, ctl.group = true, true
    for _ = 1, 55 do Comm:Send("tank-card", {}, "GUILD") end
    local _, id = Comm:Broadcast("tank-card", {})
    ctl.advance(120)
    local copies = 0
    for _, s in ipairs(sent(ctl)) do
      local sid = s.msg:match("^1:tank%-card:([0-9a-z]+):")
      if sid and tonumber(sid, 36) == id then copies = copies + 1 end
    end
    T.eq(copies, 2, "both route copies went out")
    T.eq(#got, 56, "55 guild messages and the broadcast once")
  end)
end)

T.describe("Comm across a reload", function()
  T.it("starts a new session past every id a peer still remembers (Codex pass 3 timing)", function()
    local _, pctl, heard = boot() -- the peer
    local A, actl = boot(function(_, c) c.clock, c.serverTime = 1000, 1795000000 end)
    for _ = 1, 1345 do -- one message every 1.25 s for 28 minutes; the peer hears each as it goes
      A:Send("tank-card", {}, "GUILD")
      pctl.clock = actl.clock
      deliver(pctl, actl.addonSends[#actl.addonSends].msg, "GUILD", "Ann Lee")
      actl.advance(1.25)
    end
    T.eq(#heard, 1345)
    -- /reload 1681 s after the first login: GetTime has moved on, and so has the server clock.
    local B, bctl = boot(function(_, c) c.clock, c.serverTime = 2680.816, 1795000000 + 1681 end)
    for i = 1, 3 do
      B:Send("tank-card", {}, "GUILD")
      pctl.clock = bctl.clock
      deliver(pctl, bctl.addonSends[#bctl.addonSends].msg, "GUILD", "Ann Lee")
      bctl.advance(1.25)
      T.eq(#heard, 1345 + i, "message " .. i .. " after the reload is new to the peer")
    end
  end)
end)

T.describe("Comm with many routes waiting", function()
  T.it("finishes multi-part messages to 30 whisper targets instead of restarting them forever (Codex pass 1)", function()
    local Comm, ctl, _, ns = boot()
    local failed = {}
    ns.bus:On("COMM_SEND_FAILED", function(_, _, reason) failed[#failed + 1] = reason end)
    Comm:RegisterType("test-blob", { priority = "data", fields = { text = { type = "string", maxLen = 4000 } } })
    for i = 1, 30 do
      T.eq(Comm:Send("test-blob", { text = string.rep("w", 300) }, "WHISPER", "Target" .. i), true)
    end
    ctl.advance(120)
    T.eq(Comm:Stats().sent, 30, "every message finished")
    T.eq(Comm:Stats().sentParts, 60, "no part was sent twice")
    T.deepEq(failed, {})
    local prev
    for _, s in ipairs(sent(ctl)) do
      local id, part = s.msg:match("^1:test%-blob:([0-9a-z]+):(%w+):")
      if part == "2" then T.eq(prev, id, "part 2 follows its own part 1") end
      prev = id
    end
  end)
end)

T.describe("Comm re-entrancy", function()
  T.it("survives a COMM_SEND_FAILED handler that sends again to the same offline target", function()
    local codes = { 0, 0, 0, 0, 12, 12, 12 }
    local Comm, ctl, _, ns = boot(function(_, c)
      c.api("C_ChatInfo.SendAddonMessage", function(prefix, msg, chatType, target)
        c.addonSends[#c.addonSends + 1] = { prefix = prefix, msg = msg, chatType = chatType, target = target }
        return table.remove(codes, 1) or 0
      end)
    end)
    local retries = 0
    ns.bus:On("COMM_SEND_FAILED", function(mtype, _, reason, route, target)
      if reason == "offline" and retries < 5 then
        retries = retries + 1
        Comm:Send(mtype, HELLO, route, target)
      end
    end)
    for _ = 1, 4 do Comm:Send("hello", HELLO, "PARTY") end
    Comm:Send("hello", HELLO, "WHISPER", "Gone Guy")
    Comm:Send("hello", HELLO, "WHISPER", "Gone Guy")
    ctl.advance(30)
    local whispers = 0
    for _, s in ipairs(sent(ctl)) do if s.chatType == "WHISPER" then whispers = whispers + 1 end end
    T.eq(retries, 5, "every failure reached the handler")
    T.eq(whispers, 4, "a resend queued during a failure is attempted, not dropped unseen")
    T.eq(Comm:Stats().failed.offline, 6)
    T.eq(Comm:Stats().sent, 5)
    T.eq(Comm:Stats().queued, 0)
  end)
end)
