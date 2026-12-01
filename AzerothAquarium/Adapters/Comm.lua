-- WoW glue for the social transport: addon messages under the prefix "AzAq".
-- Implements docs/design/owner-forks.md#decided-social-2026-12-01. The pure parts (codec, framing,
-- reassembly, schemas, token bucket) live in Core/Wire.lua; this file only talks to the client.
-- Evidence: stub-verified only (tests/test_comm.lua); nothing here has run in the client yet.
--   Comm:Send(type, payload, route, target) -> true, id | false, reason
--       route: GUILD | PARTY | RAID | WHISPER (target = the name exactly as the client gave it)
--   Comm:Broadcast(type, payload) -> true, id, routes | false, reason  (guild + raid or party)
--   Comm:Hello(route, target)       version handshake; peers answer by whisper once ANSWER_HELLO is on (R3)
--   Comm:RegisterType(name, spec)   a social feature's message type (Wire schema spec)
--   Comm:Peer(name), Comm:Status(), Comm:Stats()
-- Bus events:
--   COMM_MESSAGE(type, payload, {name, channel, isSelf})  isSelf: our own GUILD/PARTY/RAID echo
--   COMM_SEND_FAILED(type, id, reason, route, target)     offline, no-group, no-guild, expired, error, refused
--   COMM_STATUS(state)                                    "ready" | "paused" | "account"
local _, ns = ...
local Env, Wire = ns.Env, ns.Wire

local Comm = {}
ns.Comm = Comm
ns.RegisterModule("Comm", Comm)

Comm.PREFIX = "AzAq" -- at most 16 characters (docs/research/forever-api.md:283)
-- Addon messages on custom channels don't work on Forever (docs/research/fishing-log-addon.md:418,420).
Comm.ROUTES = { GUILD = true, PARTY = true, RAID = true, WHISPER = true }
-- The server allows about 10 messages a prefix, refilling at 1 a second (forever-api.md:284, a
-- LEAD). One bucket for every route, since the limit is per prefix: a burst of 4, then 0.8 a
-- second, stays under both numbers however long we send.
Comm.BURST = 4
Comm.RATE = 0.8
-- Retry waits in seconds {first, cap}; each repeat doubles until a success resets them.
Comm.BACKOFF = { throttle = { 1, 30 }, lockdown = { 5, 60 }, error = { 2, 30 } }
Comm.MAX_ERRORS = 3 -- attempts for a message that keeps failing with GeneralError (or no answer)
Comm.MAX_QUEUED = 64 -- messages waiting, all routes together; more are refused, never piled up
Comm.MAX_AGE = { control = 60, data = 300 } -- seconds a message may wait before it is dropped
Comm.HELLO_COOLDOWN = 60 -- seconds between answers to one peer's hello
-- Comm sends nothing on its own until the social milestone (R3 in docs/design/gdd.md): it registers
-- its prefix and receives, but answering a hello that asks would be a send no one chose, so it is off.
-- R3 (or a test) turns it on; Hello, Send and Broadcast still send what a caller asks for.
Comm.ANSWER_HELLO = false
-- A message whose parts stopped for longer than this starts again at part 1: receivers drop a
-- reassembly after 30 s without a new part (Wire's receiver timeout).
Comm.RESEND_AFTER = 25
Comm.MAX_PEERS = 200     -- peers remembered from their hello; the longest-unheard is forgotten
Comm.RECENT_SENDERS = 128 -- senders whose message ids the receiver remembers (a tunable, untested pick)

-- Enum.SendAddonMessageResult, from the client when it has it, else the values its docs list
-- (ForeverAPI docs/systems/ChatConstants.md, build 70862).
local RESULT_DEFAULTS = { Success = 0, AddonMessageThrottle = 3, NotInGroup = 5, ChannelThrottle = 8,
  GeneralError = 9, NotInGuild = 10, AddOnMessageLockdown = 11, TargetOffline = 12 }
local RESULT = {}
do
  local enum = type(Enum) == "table" and type(Enum.SendAddonMessageResult) == "table" and Enum.SendAddonMessageResult
  for name, value in pairs(RESULT_DEFAULTS) do
    local v = enum and enum[name]
    RESULT[name] = type(v) == "number" and v or value
  end
end
-- Results after which nothing queued on that route can succeed: drop the whole route queue.
local ROUTE_GONE = { [RESULT.TargetOffline] = "offline", [RESULT.NotInGroup] = "no-group",
  [RESULT.NotInGuild] = "no-guild" }

function Comm:Init()
  if self.frame then return end
  self.registry = Wire.newRegistry(Wire.SCHEMAS)
  -- Receivers remember finished ids for as long as a sender may still be sending another route's
  -- copy of a broadcast (a data message may wait Comm.MAX_AGE.data), so it is delivered once. The
  -- memory is per sender (verifier wire-1) and holds every message a sender's own bucket lets it
  -- finish in that time: newer control messages may go before a waiting copy, so MAX_QUEUED, which
  -- bounds a backlog, is not enough (Codex integration pass 1). The RECENT_SENDERS heard most
  -- recently are remembered.
  local ttl = Comm.MAX_AGE.data + 30
  self.receiver = Wire.newReceiver(self.registry, { recentTTL = ttl,
    maxRecent = math.ceil(Comm.BURST + Comm.RATE * ttl) + 1, maxRecentSenders = Comm.RECENT_SENDERS })
  self.bucket = Wire.newBucket(Comm.BURST, Comm.RATE, Env.now())
  self.queues, self.order, self.rr, self.queued = {}, {}, 0, 0
  self.blockedUntil, self.backoffLevel = 0, {}
  self.restrictions = {} -- AddOnRestrictionType -> state, for every type not Inactive
  self.peers, self.peerCount = {}, 0
  self.stats = { sent = 0, sentParts = 0, received = 0, dropped = {}, failed = {}, throttled = 0, lockdowns = 0 }
  -- Ids start from the server clock at 10 a second, faster than Comm.RATE sends, so a new session
  -- (a /reload, a restart) starts past the ids the last one used, which peers remember for 330 s.
  -- Open limit: ids are taken when a message is queued, so a burst queued just before a reload
  -- (more than 10 a second since login) can still collide with the new session's first ids.
  -- GetTime would restart at a client restart, and at 1000 a second it would wrap the id space
  -- every 28 minutes.
  local clock = Env.call("GetServerTime")
  if Env.isSecret(clock) or type(clock) ~= "number" then clock = Env.now() end
  self.nextId = math.floor(clock * 10) % Wire.ID_SPACE
  -- Enum.RegisterAddonMessagePrefixResult: 0 Success, 1 DuplicatePrefix, 2 InvalidPrefix, 3 MaxPrefixes.
  self.prefixResult = Env.call("C_ChatInfo.RegisterAddonMessagePrefix", Comm.PREFIX)
  local frame = CreateFrame("Frame")
  frame:RegisterEvent("CHAT_MSG_ADDON")
  frame:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
  frame:SetScript("OnEvent", function(_, event, ...)
    if event == "CHAT_MSG_ADDON" then self:OnAddonMessage(...)
    elseif event == "ADDON_RESTRICTION_STATE_CHANGED" then self:OnRestriction(...) end
  end)
  self.frame = frame
  self:RefreshRestrictions()
  self:CheckAccount()
  self.state = self:StateNow()
end

-- Trial and Veteran accounts can't send addon messages on Forever (forever-api.md:287, a LEAD).
-- IsTrialAccount and IsVeteranTrialAccount are in the client dump (docs/systems/Expansion.md) and
-- Blizzard's GameLimitedMode_IsActive is exactly their OR; whether they read true on a Forever
-- trial is still unprobed. Such an account keeps receiving.
local function flag(api)
  local v = Env.call(api)
  if Env.isSecret(v) then return false end
  return v == true
end

function Comm:CheckAccount()
  self.limited = flag("IsTrialAccount") or flag("IsVeteranTrialAccount")
end

function Comm:OnAddonLoaded() self:Init() end

function Comm:OnLogin()
  self:Init()
  self:RefreshRestrictions()
  self:CheckAccount()
  self:UpdateState()
  self:Pump()
end

-- Restrictions ----------------------------------------------------------------------------------
-- While any addon restriction is active (combat, encounter, challenge mode, PvP match, map, chat),
-- nothing is sent; messages wait in their queues. ADDON_RESTRICTION_STATE_CHANGED(type, state)
-- fires before a restriction activates and after it lifts. IsAddOnRestrictionActive reads false
-- during that event (client docs), so the event's own payload is the truth there, and
-- GetAddOnRestrictionState is read only outside it. A SendAddonMessage lockdown answer (11) is
-- handled on its own (backoff), in case a restriction comes without the event.

local RESTRICTION_TYPES = { 0, 1, 2, 3, 4, 5 } -- Enum.AddOnRestrictionType (docs: RestrictedActionsConstants)

function Comm:RefreshRestrictions()
  local types = RESTRICTION_TYPES
  local enum = type(Enum) == "table" and type(Enum.AddOnRestrictionType) == "table" and Enum.AddOnRestrictionType
  if enum then
    types = {}
    for _, v in pairs(enum) do if type(v) == "number" then types[#types + 1] = v end end
  end
  for _, t in ipairs(types) do
    local state = Env.call("C_RestrictedActions.GetAddOnRestrictionState", t)
    if type(state) == "number" and not Env.isSecret(state) then
      self.restrictions[t] = state ~= 0 and state or nil
    end
  end
end

function Comm:OnRestriction(rtype, state)
  if Env.isSecret(rtype) or Env.isSecret(state) or type(rtype) ~= "number" or type(state) ~= "number" then return end
  self.restrictions[rtype] = state ~= 0 and state or nil -- 0 = Enum.AddOnRestrictionState.Inactive
  self:UpdateState()
  self:Pump()
end

function Comm:IsPaused() return next(self.restrictions) ~= nil end

-- "account" (this account can't send), "paused" (a restriction is active) or "ready".
function Comm:StateNow()
  if self.limited then return "account" end
  if self:IsPaused() then return "paused" end
  return "ready"
end

-- Emit COMM_STATUS(state) when the state changes.
function Comm:UpdateState()
  local now = self:StateNow()
  if now == self.state then return end
  self.state = now
  if ns.bus then ns.bus:Emit("COMM_STATUS", now) end
end

-- Status() -> { state, queued, restrictions = {type -> state}, prefix = the prefix registration
-- result (anything but 0 or 1 means this client hears nothing on our prefix) }.
function Comm:Status()
  self:Init()
  local r = {}
  for k, v in pairs(self.restrictions) do r[k] = v end
  return { state = self:StateNow(), queued = self.queued, restrictions = r, prefix = self.prefixResult }
end

-- Sending ---------------------------------------------------------------------------------------
-- One queue per route (GUILD, PARTY, RAID, and WHISPER per target). Each part spends one bucket
-- token. Between messages, control goes before data and routes take turns within a class; a
-- message already started finishes first, so its parts leave back to back.

local RANK = { control = 0, data = 1 }

local function count(t, reason) t[reason] = (t[reason] or 0) + 1 end

-- RegisterType(name, spec): a message type for a social feature (see Core/Wire.lua's schemas).
function Comm:RegisterType(name, spec)
  self:Init()
  return self.registry:Register(name, spec)
end

-- A whisper goes to the name exactly as the client gave it ("First Last" or "First-Last" on
-- Forever; realm names are empty): never shortened or given a realm (fishing-log-addon.md:421).
local function validTarget(t)
  if Env.isSecret(t) or type(t) ~= "string" then return false end
  return t ~= "" and #t <= 64 and not t:find("[%c|]")
end

-- Validate and pack once; the same parts and id may go out on several routes.
function Comm:Prepare(msgType, payload)
  local spec = self.registry:Get(msgType)
  if not spec then return nil, "type" end
  local id = (self.nextId + 1) % Wire.ID_SPACE
  local parts, why = Wire.Pack(self.registry, msgType, payload, id)
  if not parts then return nil, why end
  self.nextId = id
  return { id = id, type = msgType, parts = parts, rank = RANK[spec.priority], maxAge = Comm.MAX_AGE[spec.priority] }
end

function Comm:Enqueue(route, target, packed)
  local msg = { id = packed.id, type = packed.type, parts = packed.parts, rank = packed.rank, nextPart = 1,
    errors = 0, expires = Env.now() + packed.maxAge }
  local key = target and (route .. ":" .. target) or route
  local q = self.queues[key]
  if not q then
    q = { key = key, route = route, target = target, items = {} }
    self.queues[key] = q
    self.order[#self.order + 1] = key
  end
  local at = #q.items + 1
  local first = (q.items[1] and q.items[1].lastSent) and 2 or 1 -- never ahead of a started message
  while at > first and q.items[at - 1].rank > msg.rank do at = at - 1 end -- after its own class, FIFO
  table.insert(q.items, at, msg)
  self.queued = self.queued + 1
end

-- Send(type, payload, route, target) -> true, id | false, reason. The message waits in its route's
-- queue until the bucket, restrictions and backoff allow; failures later come as COMM_SEND_FAILED.
function Comm:Send(msgType, payload, route, target)
  self:Init()
  if self.limited then return false, "account" end
  self:ExpireOld(Env.now()) -- expired messages give up their places, even while paused
  if not Comm.ROUTES[route] then return false, "route" end
  if route == "WHISPER" then
    if not validTarget(target) then return false, "target" end
  else
    target = nil
  end
  if self.queued >= Comm.MAX_QUEUED then return false, "queue-full" end
  local packed, why = self:Prepare(msgType, payload)
  if not packed then return false, why end
  self:Enqueue(route, target, packed)
  self:Pump()
  return true, packed.id
end

-- Broadcast(type, payload) -> true, id, routes | false, reason: to the guild, plus the raid or the
-- party when grouped. Every route carries the same id, so a player on two of them gets it once.
function Comm:Broadcast(msgType, payload)
  self:Init()
  if self.limited then return false, "account" end
  self:ExpireOld(Env.now())
  local routes = {}
  if flag("IsInGuild") then routes[#routes + 1] = "GUILD" end
  if flag("IsInRaid") then
    routes[#routes + 1] = "RAID"
  elseif flag("IsInGroup") then
    routes[#routes + 1] = "PARTY"
  end
  if #routes == 0 then return false, "no-route" end
  if self.queued + #routes > Comm.MAX_QUEUED then return false, "queue-full" end
  local packed, why = self:Prepare(msgType, payload)
  if not packed then return false, why end
  for _, route in ipairs(routes) do self:Enqueue(route, nil, packed) end
  self:Pump()
  return true, packed.id, routes
end

-- Whether head a should go before head b: a message already started goes on, then lower rank.
-- Started first: turns taken part by part would space one message's parts by a whole rotation
-- (past receivers' 30 s timeout with ~25 routes waiting), and control arriving without pause
-- could hold a started message back until it expired.
local function before(a, b)
  local sa, sb = a.lastSent ~= nil, b.lastSent ~= nil
  if sa ~= sb then return sa end
  return a.rank < b.rank
end

-- The best waiting message, searching from the route after the one served last (so routes take
-- turns between messages). Returns the message, its queue and the queue's place in the rotation.
function Comm:NextMessage()
  local n = #self.order
  local best, bestQ, bestIdx
  for i = 1, n do
    local idx = (self.rr + i - 1) % n + 1
    local q = self.queues[self.order[idx]]
    local head = q.items[1]
    if head and (not best or before(head, best)) then best, bestQ, bestIdx = head, q, idx end
  end
  return best, bestQ, bestIdx
end

-- Take msg off its queue (and the queue off the rotation once it is empty). With a reason, the
-- message failed: count it and emit COMM_SEND_FAILED(type, id, reason, route, target).
function Comm:Finish(q, msg, reason)
  local found = false
  for i = 1, #q.items do
    if q.items[i] == msg then
      table.remove(q.items, i)
      found = true
      break
    end
  end
  if not found then return end
  self.queued = self.queued - 1
  if #q.items == 0 then
    self.queues[q.key] = nil
    for i = 1, #self.order do
      if self.order[i] == q.key then
        table.remove(self.order, i)
        if i <= self.rr then self.rr = self.rr - 1 end
        break
      end
    end
  end
  if reason then
    count(self.stats.failed, reason)
    if ns.bus then ns.bus:Emit("COMM_SEND_FAILED", msg.type, msg.id, reason, q.route, q.target) end
  end
end

function Comm:ExpireOld(now)
  local keys = {}
  for i, k in ipairs(self.order) do keys[i] = k end
  for _, k in ipairs(keys) do
    local q = self.queues[k]
    local i = 1
    while q and q.items[i] do
      if q.items[i].expires <= now then self:Finish(q, q.items[i], "expired") else i = i + 1 end
    end
  end
end

-- Drop what is queued now. A COMM_SEND_FAILED handler may queue more on the same route; that is
-- tried in its turn, not dropped unseen.
function Comm:DropQueue(q, reason)
  local doomed = {}
  for i, msg in ipairs(q.items) do doomed[i] = msg end
  for _, msg in ipairs(doomed) do self:Finish(q, msg, reason) end
end

function Comm:Backoff(kind, now)
  local first, cap = Comm.BACKOFF[kind][1], Comm.BACKOFF[kind][2]
  local level = self.backoffLevel[kind] or 0
  self.backoffLevel[kind] = level + 1
  local delay = math.min(first * 2 ^ level, cap)
  self.blockedUntil = now + delay
  self:Schedule(delay)
end

-- Act on SendAddonMessage's answer for msg's next part. Returns true when the pump must stop.
function Comm:HandleResult(result, msg, q, now)
  if Env.isSecret(result) then result = nil end
  if result == RESULT.Success then
    self.backoffLevel = {}
    self.stats.sentParts = self.stats.sentParts + 1
    msg.lastSent = now
    msg.nextPart = msg.nextPart + 1
    if msg.nextPart > #msg.parts then
      self.stats.sent = self.stats.sent + 1
      self:Finish(q, msg)
    end
    return false
  elseif result == RESULT.AddonMessageThrottle or result == RESULT.ChannelThrottle then
    self.stats.throttled = self.stats.throttled + 1
    self.bucket:Drain(now) -- the server counts differently from us: start again from empty
    self:Backoff("throttle", now)
    return true
  elseif result == RESULT.AddOnMessageLockdown then
    self.stats.lockdowns = self.stats.lockdowns + 1
    self:Backoff("lockdown", now)
    return true
  elseif ROUTE_GONE[result] then
    self:DropQueue(q, ROUTE_GONE[result])
    return false
  elseif result == nil or result == RESULT.GeneralError then
    msg.errors = msg.errors + 1
    if msg.errors >= Comm.MAX_ERRORS then
      self:Finish(q, msg, "error")
      return false
    end
    self:Backoff("error", now)
    return true
  end
  self:Finish(q, msg, "refused") -- InvalidPrefix, InvalidMessage, InvalidChatType, ...: never sendable
  return false
end

-- Run the pump again after `delay` seconds. One timer at a time: an earlier one wins.
function Comm:Schedule(delay)
  local now = Env.now()
  local due = now + math.max(delay, 0.05)
  if self.timerDue and self.timerDue <= due then return end
  self.timerDue = due
  Env.call("C_Timer.After", due - now, function()
    if self.timerDue ~= due then return end
    self.timerDue = nil
    self:Pump()
  end)
end

-- Send what the bucket allows now. Re-entrant calls (a handler of an event emitted while pumping
-- calls Send) return at once: the running loop picks up what they queued.
function Comm:Pump()
  if self.pumping then return end
  self.pumping = true
  local ok, err = pcall(self.PumpNow, self)
  self.pumping = false
  if not ok then
    local handler = geterrorhandler()
    handler(err)
  end
end

function Comm:PumpNow()
  if self:IsPaused() then return end -- OnRestriction pumps again when the last one lifts
  local now = Env.now()
  if now < self.blockedUntil then return self:Schedule(self.blockedUntil - now) end
  while true do
    self:ExpireOld(now)
    local msg, q, idx = self:NextMessage()
    if not msg then return end
    local wait = self.bucket:Wait(now)
    if wait > 0 then return self:Schedule(wait) end
    if msg.lastSent and now - msg.lastSent > Comm.RESEND_AFTER then msg.nextPart = 1 end
    self.bucket:Take(now)
    self.rr = idx -- this route had its turn
    local result = Env.call("C_ChatInfo.SendAddonMessage", Comm.PREFIX, msg.parts[msg.nextPart], q.route, q.target)
    if self:HandleResult(result, msg, q, now) then return end
  end
end

-- Receiving -------------------------------------------------------------------------------------

-- Never trust a line: a secret value is never compared or touched, anything but our prefix is
-- ignored before any work, and the pure receiver bounds-checks the rest (it never executes data).
function Comm:OnAddonMessage(prefix, text, channel, sender)
  if Env.isSecret(prefix) or prefix ~= Comm.PREFIX then return end
  local dropped = self.stats.dropped
  if Env.isSecret(text) or Env.isSecret(channel) or Env.isSecret(sender) then return count(dropped, "secret") end
  if type(channel) ~= "string" or not Comm.ROUTES[channel] then return count(dropped, "route") end
  local ok, msg, why = pcall(self.receiver.Receive, self.receiver, sender, text, Env.now())
  if not ok then return count(dropped, "error") end
  if not msg then
    if why ~= "pending" then count(dropped, why) end
    return
  end
  self.stats.received = self.stats.received + 1
  local info = { name = sender, channel = channel, isSelf = self:IsSelf(sender) }
  if msg.type == "hello" then self:OnHello(msg.payload, info, Env.now()) end
  if ns.bus then ns.bus:Emit("COMM_MESSAGE", msg.type, msg.payload, info) end
end

-- Whether a sender name is this player. Forever names have two parts and arrive as "First Last"
-- or "First-Last", while UnitName may give only "First" and UnitFullName puts the surname in the
-- realm slot (fishing-log-addon.md:421; curator-addon.md:321), so every form counts, exactly:
-- never a prefix match, which would also match someone else with the same first name.
-- Read afresh for every message: early in loading the client may not know the surname yet.
function Comm:IsSelf(name)
  local names = {}
  local function add(n)
    if not Env.isSecret(n) and type(n) == "string" and n ~= "" then names[n] = true end
  end
  add(Env.call("UnitName", "player"))
  local first, last = Env.call("UnitFullName", "player")
  add(first)
  if not Env.isSecret(first) and not Env.isSecret(last) and type(first) == "string" and type(last) == "string"
      and last ~= "" then
    add(first .. "-" .. last)
    add(first .. " " .. last)
  end
  add(Env.call("GetUnitName", "player", true))
  return names[name] == true
end

-- Hello -----------------------------------------------------------------------------------------
-- The version handshake. Hello(route, target) asks everyone it reaches to answer; each answers
-- once a minute at most, by whisper to the asker, and an answer never asks back.

local function addonVersion()
  local v = string.sub(string.gsub(tostring(ns.VERSION or ""), "[^%w%.%-%+]", ""), 1, 24)
  return v ~= "" and v or "unknown"
end

function Comm:Hello(route, target, ask)
  return self:Send("hello", { proto = Wire.PROTOCOL, min = Wire.MIN_PROTOCOL, addon = addonVersion(),
    ask = (ask ~= false) or nil }, route, target)
end

function Comm:OnHello(p, info, now)
  if info.isSelf then return end
  local peer = self.peers[info.name]
  if not peer then
    if self.peerCount >= Comm.MAX_PEERS then self:ForgetOldestPeer() end
    peer = {}
    self.peers[info.name] = peer
    self.peerCount = self.peerCount + 1
  end
  peer.proto, peer.min, peer.addon, peer.seen = p.proto, p.min, p.addon, now
  peer.compatible = p.proto >= Wire.MIN_PROTOCOL and p.min <= Wire.PROTOCOL
  if Comm.ANSWER_HELLO and p.ask and (not peer.answered or now - peer.answered >= Comm.HELLO_COOLDOWN) then
    peer.answered = now
    self:Hello("WHISPER", info.name, false)
  end
end

function Comm:ForgetOldestPeer()
  local oldest, when
  for name, peer in pairs(self.peers) do
    if not when or peer.seen < when then oldest, when = name, peer.seen end
  end
  if oldest then
    self.peers[oldest] = nil
    self.peerCount = self.peerCount - 1
  end
end

-- Peer(name) -> { proto, min, addon, seen, compatible } from their last hello, or nil.
function Comm:Peer(name)
  self:Init()
  local p = self.peers[name]
  if not p then return nil end
  return { proto = p.proto, min = p.min, addon = p.addon, seen = p.seen, compatible = p.compatible }
end

-- Stats() -> a copy of the counters: sent, sentParts, received, throttled, lockdowns, queued,
-- dropped[reason], failed[reason]. Reasons come from fixed sets, so the tables stay small.
function Comm:Stats()
  self:Init()
  local st = self.stats
  local out = { sent = st.sent, sentParts = st.sentParts, received = st.received, throttled = st.throttled,
    lockdowns = st.lockdowns, queued = self.queued, dropped = {}, failed = {} }
  for k, v in pairs(st.dropped) do out.dropped[k] = v end
  for k, v in pairs(st.failed) do out.failed[k] = v end
  return out
end
