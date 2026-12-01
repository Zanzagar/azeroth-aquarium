-- Pure publish/subscribe bus. Handlers run in registration order; a failing handler
-- is reported through the injected error handler and never stops the others.
local _, ns = ...

local Bus = {}
Bus.__index = Bus
ns.EventBus = Bus

function Bus.new(onError)
  return setmetatable({ handlers = {}, nextId = 0, onError = onError }, Bus)
end

function Bus:On(event, fn)
  assert(type(fn) == "function", "handler must be a function")
  local list = self.handlers[event]
  if not list then list = {}; self.handlers[event] = list end
  self.nextId = self.nextId + 1
  local token = { event = event, id = self.nextId }
  list[#list + 1] = { token = token, fn = fn }
  return token
end

function Bus:Off(token)
  local list = token and self.handlers[token.event]
  if not list then return false end
  for i = 1, #list do
    if list[i].token == token then table.remove(list, i); return true end
  end
  return false
end

function Bus:Emit(event, ...)
  local list = self.handlers[event]
  if not list then return 0 end
  -- Copy so handlers may subscribe/unsubscribe while we iterate.
  local snapshot = {}
  for i = 1, #list do snapshot[i] = list[i].fn end
  for i = 1, #snapshot do
    local ok, err = pcall(snapshot[i], ...)
    if not ok and self.onError then self.onError(err, event) end
  end
  return #snapshot
end
