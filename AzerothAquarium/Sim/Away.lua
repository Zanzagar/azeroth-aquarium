-- K301's idle state as pure logic (docs/design/idle-progression.md section 2.1, "The idle state"; K301 in its
-- section 7). Pure: no WoW API; the clock comes in with every input (Adapters/Away.lua feeds GetTime()).
-- Exported as ns.AwaySim: ns.Away is the adapter's public face.
local _, ns = ...

local Away = {}
ns.AwaySim = Away

-- The confirmed numbers (idle-progression.md K301; docs/design/owner-forks.md#decided-round3-defaults-2026-12-07).
-- Real seconds. They stay out of ns.K, which holds exactly the GDD's K1-K70.
Away.PRESENCE_WINDOW = 300 -- presence (a cast, catch, movement or tank click) keeps the player present this long
Away.FALLBACK_IDLE = 900   -- with no plain flag read, this long with no presence counts as away (a guess)

-- The P33 gate, and its one switch: whether the AFK flag is trusted. The same decision allows no Keep watch at all if GDD
-- probe P33 fails, so a failed P33 capture flips this to false: every session then uses the fallback, which only pauses
-- the tank and never opens the view. A follow-up slice then removes "Keep watch" from the "When AFK" dropdown
-- (UI/Options.lua). The lantern still opens the view by hand (docs/design/asap-plan.md section 2.10).
Away.FLAG_TRUSTED = true

-- Presence: what keeps the player present for PRESENCE_WINDOW (idle-progression.md section 2.1, "Presence wins").
Away.PRESENCE = { cast = true, catch = true, move = true, click = true }
-- The presence that also closes the Watch view (ui-style.md row 36): a tank click is presence but leaves it open.
local CLOSING = { cast = true, catch = true, move = true }
-- The player's own closes: one of these in an AFK spell stops the view reopening until the spell ends.
local PLAYER_CLOSE = { escape = true, lantern = true, close = true, slash = true }

local Machine = {}
Machine.__index = Machine

-- Away.new{ choice = "pause" | "watch", now = t } -> a machine; lastPresence starts at the login time.
function Away.new(opts)
  opts = opts or {}
  local now = tonumber(opts.now) or 0
  return setmetatable({
    choice = opts.choice == "watch" and "watch" or "pause",
    lastPresence = now,
    lastKind = "login",
    flag = nil,      -- the last plain AFK flag (true or false); nil until the first plain read
    unreadable = false, -- keep the last plain answer for pausing, but never open on a secret
    awaitingFlag = false, -- an automatic open waiting for plain confirmation in this spell
    held = false,    -- the first plain read found the flag on: no AFK open until presence or a plain false
    away = false,    -- the state the actions last reported
    spell = 0,       -- AFK spells so far this session; an AFK spell is one unbroken stretch of away
    spellStart = nil, -- when the current spell began; nil while not away
    suppressed = false, -- the player closed the view in this AFK spell
    combat = false,
    instance = false,
    viewOpen = false,
    opening = false, -- automatic open requested, not yet confirmed by the window
  }, Machine)
end

-- "trusted" once a plain flag read arrived (and the flag is trusted), else "fallback".
function Machine:Mode()
  if self.flag ~= nil and Away.FLAG_TRUSTED then return "trusted" end
  return "fallback"
end

-- Away at time t: trusted, the flag on and PRESENCE_WINDOW without presence; fallback, FALLBACK_IDLE without it.
function Machine:IsAway(t)
  -- Compare the same absolute times as NextDeadline. Subtraction can round a
  -- fractional start down just enough to schedule the same deadline forever.
  if self:Mode() == "trusted" then return self.flag == true and t >= self.lastPresence + Away.PRESENCE_WINDOW end
  return t >= self.lastPresence + Away.FALLBACK_IDLE
end

-- Idle at time t: away, or the Watch view up (idle-progression.md section 2.1: "You are idle ... while the Watch view
-- is up").
function Machine:IsIdle(t)
  return self:IsAway(t) or self.viewOpen
end

-- The next idle deadline, possibly overdue. An unreadable transition after a plain false
-- also needs one sample at the deadline. Once sampled, wait for an event, never poll.
function Machine:NextDeadline(_t)
  if self.away then return nil end
  if self:Mode() == "trusted" then
    local due = self.lastPresence + Away.PRESENCE_WINDOW
    if self.flag == true or (self.unreadable and self.sampledAt < due) then return due end
    return nil
  end
  return self.lastPresence + Away.FALLBACK_IDLE
end

function Machine:NeedsFlag() return self.unreadable end

function Machine:Choice() return self.choice end

-- The last presence's time and kind ("login" until the first presence).
function Machine:LastPresence() return self.lastPresence, self.lastKind end

-- The current AFK spell's number (spells so far this session) and its start, nil while not away.
function Machine:Spell() return self.spell, self.spellStart end

-- Whether Keep watch may open the view now: trusted mode only, never in combat or an instance.
function Machine:canOpen()
  return self.choice == "watch" and self:Mode() == "trusted" and self.away and not self.held and not self.suppressed
    and not self.combat and not self.instance and not self.viewOpen
end

function Machine:open(reason, out, lockdown)
  if self.unreadable then
    self.awaitingFlag = true
    return
  end
  -- A positive sample blocks this attempt only. Unlike a combat-start event,
  -- it need not be followed by a combat-end event (for example at login).
  if lockdown then
    self.retryCombat = true
    return
  end
  self.viewOpen, self.opening = true, true
  out[#out + 1] = { kind = "open", reason = reason }
end

-- Closes the view, if it is open.
function Machine:close(reason, out)
  if not self.viewOpen then return end
  self.viewOpen, self.opening = false, false
  out[#out + 1] = { kind = "close", reason = reason }
end

-- Reports a change of the away state at t; under Keep watch the view opens as an AFK spell begins. cause is what
-- this input changed: "flag" when the plain flag changed, a presence kind, or nil. Away begins with why = "flag" when
-- the flag turning on began it, else "idle" (the window ran out); it ends with why = the presence kind or "flag".
function Machine:evaluate(t, cause, out, lockdown)
  local now = self:IsAway(t)
  if now ~= self.away then
    self.away = now
    self.suppressed, self.retryCombat = false, false -- a spell begins or ends
    self.awaitingFlag = false
    local why
    if now then
      self.spell, self.spellStart = self.spell + 1, t
      why = cause == "flag" and "flag" or "idle"
    else
      self.spellStart = nil
      why = cause or "mode"
    end
    out[#out + 1] = { kind = "away", on = now, why = why, spell = self.spell, mode = self:Mode() }
    if now and self:canOpen() then self:open("away", out, lockdown) end
  end
  return out
end

-- Ends an input's actions with the next deadline, while there is one.
function Machine:finish(t, out)
  local at = self:NextDeadline(t)
  if at then out[#out + 1] = { kind = "deadline", at = at } end
  return out
end

-- Save a read without evaluating the deadline yet. An overdue window report must
-- apply its own shown state before evaluation, or a close can request a new open.
function Machine:RefreshFlag(v, t)
  self.sampledAt = t
  local cleared, changed = false, false
  self.unreadable = v ~= true and v ~= false
  if not self.unreadable then
    if self.flag == nil then self.held = v elseif not v then self.held = false end
    cleared = self.flag == true and v == false
    changed = self.flag ~= v
    self.flag = v
  end
  return cleared, changed
end

-- The client can hide Watch before the first combat sample. Remember
-- the blocker for combat end even when there is no longer a view to close.
function Machine:ObserveLockdown()
  if self:canOpen() then self.retryCombat = true end
end

function Machine:closeForCombat(out)
  -- Combat can end before the window acknowledges a deferred close.
  self.retryCombat = self.away
  -- A manual view can occupy the screen at the secret deadline, so the
  -- pending confirmation would otherwise never reach open().
  if self.away and self.unreadable and self.choice == "watch" then self.awaitingFlag = true end
  self:close("combat", out)
end

-- Flag(v, t): the AFK flag read at t. true or false is a plain answer; nil (a secret or unreadable read) keeps the
-- last plain answer.
-- The first plain read is the baseline: a flag already on then was not seen turning on, so that spell never opens
-- the view (it lasts until presence or a plain false). After a secret first read, the first plain read is the baseline.
-- When combat or instance entry beats an overdue timer, apply the blocker and the
-- fresh flag in one evaluation. Neither the cached flag nor an unblocked view is current.
function Machine:Flag(v, t, entering, lockdown, combatCleared)
  local out = {}
  -- The window checks every new open itself. A positive sample also closes a
  -- view already up. Let it inhibit automatic opening during this evaluation.
  local closeForLockdown = lockdown and self.viewOpen and not self.opening
  if entering == "combat" or entering == "instance" then
    self[entering] = true
    self:close(entering, out)
  end
  local cleared, changed = self:RefreshFlag(v, t)
  self:evaluate(t, changed and "flag" or nil, out, lockdown)
  if closeForLockdown and self.viewOpen then self:closeForCombat(out) end
  if cleared then self:close("flag", out) end
  -- The window can still be waiting for a loading screen to end. Cancel that request on
  -- a secret read, without disturbing an already visible view.
  if self.unreadable and self.opening then
    self:close("flag", out)
    self.awaitingFlag = true
  end
  -- A sample has no guaranteed end event. Wait for plain AFK as well.
  if combatCleared and self.retryCombat and not self.combat then
    self.retryCombat, self.awaitingFlag = false, true
  end
  if self.awaitingFlag and not self.unreadable then
    self.awaitingFlag = false
    if self:canOpen() then self:open("away", out, lockdown) end
  end
  return self:finish(t, out)
end

-- Presence(kind, t): "cast", "catch", "move" or "click" at t. Any other kind is not presence and changes nothing.
function Machine:Presence(kind, t)
  if not Away.PRESENCE[kind] then return self:finish(t, {}) end
  self.lastPresence, self.lastKind = t, kind
  self.held = false
  local out = self:evaluate(t, kind, {})
  -- A click leaves a visible view up but cancels an unconfirmed open immediately.
  if CLOSING[kind] or self.opening then self:close(kind, out) end
  return self:finish(t, out)
end

-- Combat(on, t) and Instance(on, t): the view never opens in combat or an instance, and entering one closes it.
-- Leaving one while the player is still away opens it again (or opens it for the first time in an AFK spell that
-- began inside). Only a real change is a moment to open: a repeated report opens nothing.
function Machine:block(key, on, t)
  local was = self[key]
  -- A lockdown read can refuse an automatic open before a combat-start event.
  -- Count that refusal once, without blocking later spells if no combat event arrives.
  if key == "combat" and self.retryCombat then was, self.retryCombat = true, false end
  self[key] = on == true
  local out = self:evaluate(t, nil, {})
  if self[key] then
    self:close(key, out)
  elseif was and self:canOpen() then
    self:open(key, out)
  end
  return self:finish(t, out)
end

function Machine:Combat(on, t) return self:block("combat", on, t) end
function Machine:Instance(on, t)
  if on ~= nil then return self:block("instance", on, t) end
  -- The new world is unreadable. Close any visible view without inventing
  -- an instance transition. A queued open still has a check at the next frame.
  local out = {}
  if not self.opening then self:close("client", out) end
  return self:finish(t, out)
end

-- Refresh the blocker at a Watch check without treating the check as a new world entry.
function Machine:RefreshInstance(inside)
  if inside ~= nil then self.instance = inside end
  return self.instance
end

-- Pause cancels a pending automatic open. Neither choice changes a visible view.
function Machine:SetChoice(c)
  self.choice = c == "watch" and "watch" or "pause"
  local out = {}
  if self.choice == "pause" then
    self.awaitingFlag, self.retryCombat = false, false
    if self.opening then self:close("pause", out) end
  end
  return out
end

-- cause is "flag" if an overdue read just changed the flag.
-- WatchOpened(how, t, cause) and WatchClosed(how, t, cause): the window reports every open and close of the view, however it happened
-- ("lantern", "slash", "escape", "close", "client" for a close the client made by itself, or the reason this machine
-- gave), and an open it refused as a close ("refused"). A close of the player's own (PLAYER_CLOSE) in an AFK spell
-- stops the view reopening until the spell ends (a spell's start and end clear it, so such a close while present stops
-- nothing).
function Machine:WatchOpened(_how, t, cause, lockdown)
  self.awaitingFlag, self.opening, self.retryCombat = false, false, false
  self.viewOpen = true
  local out = self:evaluate(t, cause, {})
  if lockdown then self:closeForCombat(out) end
  return self:finish(t, out)
end

function Machine:WatchClosed(how, t, cause, combatRefusal)
  -- The view was up until now, whatever this machine last asked for (UI/TankWindow.lua holds a close back during a loading
  -- screen). So an AFK spell found begun here, before its timer has run, asks for no open.
  self.viewOpen = true
  local out = self:evaluate(t, cause, {})
  self.viewOpen, self.opening = false, false
  self.retryCombat = self.away and (combatRefusal or self.retryCombat) or false
  -- An automatic request refused for unknown combat or instance status
  -- can retry on a fresh flag confirmation. The window rechecks both.
  if how == "unconfirmed" then self.awaitingFlag = self.away end
  if PLAYER_CLOSE[how] then self.suppressed = true end
  return self:finish(t, out)
end

-- Tick(t): no event, only time passing.
function Machine:Tick(t)
  return self:finish(t, self:evaluate(t, nil, {}))
end
