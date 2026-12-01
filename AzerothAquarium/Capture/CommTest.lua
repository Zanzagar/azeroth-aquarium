-- Client probe: which addon-message distributions work on Forever
-- (docs/design/owner-forks.md#decided-social-2026-12-01 is built on the answer).
-- /aquarium commtest registers a probe prefix, sends one tiny "ping" on each distribution the
-- player can use (GUILD, RAID or PARTY, and WHISPER to themselves), and records each send's
-- result code (Enum.SendAddonMessageResult: 0 = Success, 3 = throttle, 11 = lockdown, ...)
-- plus which pings came back through CHAT_MSG_ADDON. It records no other player's name.
-- RegisterAddonMessagePrefix returns Enum.RegisterAddonMessagePrefixResult (0 Success,
-- 1 DuplicatePrefix, 2 InvalidPrefix, 3 MaxPrefixes) per the client docs.
local _, ns = ...
local Env = ns.Env

local CommTest = {}
ns.CommTest = CommTest

CommTest.PREFIX = "AzAqProbe" -- at most 16 characters
CommTest.WAIT = 5

function CommTest:Run(capture, onDone)
  if self.active then return nil end -- one run at a time; a second would race the first's timer
  local results = { prefix = CommTest.PREFIX, sends = {}, received = {} }
  results.registered = Env.call("C_ChatInfo.RegisterAddonMessagePrefix", CommTest.PREFIX)
  self.results, self.capture, self.active = results, capture, true
  local me = Env.call("UnitName", "player")
  self.me = me
  local plan = {}
  if Env.call("IsInGuild") then plan[#plan + 1] = { "GUILD" } end
  if Env.call("IsInRaid") then plan[#plan + 1] = { "RAID" }
  elseif Env.call("IsInGroup") then plan[#plan + 1] = { "PARTY" } end
  if type(me) == "string" and not Env.isSecret(me) then plan[#plan + 1] = { "WHISPER", me } end
  for _, p in ipairs(plan) do
    local chatType, target = p[1], p[2]
    local res = Env.call("C_ChatInfo.SendAddonMessage", CommTest.PREFIX, "ping:" .. chatType, chatType, target)
    results.sends[chatType] = res == nil and "no-result" or res
  end
  capture:SetMeta("commTest", results)
  C_Timer.After(CommTest.WAIT, function()
    self.active = false
    capture:SetMeta("commTest", results)
    if onDone then onDone(results) end
  end)
  return results
end

-- Called by the probe for every CHAT_MSG_ADDON (prefix, text, channel, sender, ...).
function CommTest:OnAddonMessage(prefix, text, channel, sender)
  if not self.active or not self.results or Env.isSecret(prefix) or prefix ~= CommTest.PREFIX then return end
  local fromSelf = false
  if type(sender) == "string" and not Env.isSecret(sender) and type(self.me) == "string" then
    fromSelf = sender == self.me or sender:match("^" .. self.me .. "%-") ~= nil
  end
  self.results.received[#self.results.received + 1] = {
    channel = (not Env.isSecret(channel)) and channel or "<secret>",
    text = (type(text) == "string" and not Env.isSecret(text) and text:match("^ping:%u+$")) and text or "<other>",
    fromSelf = fromSelf,
  }
  if self.capture then self.capture:SetMeta("commTest", self.results) end
end
