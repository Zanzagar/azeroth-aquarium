-- The client's last plain answer about resting. Stub-verified only. P9 must check it at logout.
local _, ns = ...
local World = {}
ns.World = World

local resting, known
local updates = 0

function World.Refresh(changed)
  if changed then updates = updates + 1 end
  local answer = ns.Env.resting()
  known = answer ~= nil
  if known then resting = answer end
end

function World.Resting() return resting, known, updates end
