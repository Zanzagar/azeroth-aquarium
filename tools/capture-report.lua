-- Summarise a client capture: lua tools/capture-report.lua fixtures/captures/<file>.lua
-- The SavedVariables file is loaded as DATA in an empty environment (no functions reachable).
local path = assert(arg[1], "usage: capture-report.lua <SavedVariables file>")
local chunk = assert(loadfile(path))
local env = {}
setfenv(chunk, env)
chunk()
local db = env.AzerothAquariumDB or {}
local cap = db.capture or {}
local meta = cap.meta or {}
local function p(...) print(string.format(...)) end
p("schema %s, sessions %s, events %d, catches %d", tostring(db.schema), tostring(cap.sessions),
  #(cap.events or {}), #(cap.catches or {}))
if meta.build then p("client %s build %s toc %s", tostring(meta.build.version), tostring(meta.build.build), tostring(meta.build.toc)) end
if meta.fishingSkill then p("fishing skill %s/%s (+%s) skillLine %s", tostring(meta.fishingSkill.rank),
  tostring(meta.fishingSkill.max), tostring(meta.fishingSkill.modifier), tostring(meta.fishingSkill.skillLine)) end
local missing = {}
for k, v in pairs(cap.apiPresence or {}) do if v ~= "function" then missing[#missing + 1] = k .. "=" .. tostring(v) end end
table.sort(missing)
p("APIs not functions: %s", #missing > 0 and table.concat(missing, ", ") or "none")
local w = {}
for k, v in pairs(meta.widgets or {}) do w[#w + 1] = k .. "=" .. tostring(v) end
table.sort(w)
p("widgets: %s", table.concat(w, " "))
local reg = {}
for k, v in pairs(meta.registeredEvents or {}) do if not v then reg[#reg + 1] = k end end
p("events that failed to register: %s", #reg > 0 and table.concat(reg, ", ") or "none")
for i, c in ipairs(cap.catches or {}) do
  local info = c.itemInfo or {}
  p("%3d %-28s id=%-6s q=%s x%s cls=%s/%s %s/%s map=%s src=%s:%s spell=%s(%s) skill=%s lure=%s hour=%s:%s",
    i, tostring(c.name), tostring(c.itemID), tostring(c.quality), tostring(c.qty),
    tostring(c.item and c.item.classID), tostring(c.item and c.item.subClassID),
    tostring(c.zone), tostring(c.sub), tostring(c.map), tostring(c.srcKind), tostring(c.srcId),
    tostring(c.channelName), tostring(c.channelSpell), tostring(c.skill and c.skill.rank),
    tostring(c.lure and c.lure.enchantID), tostring(c.hour), tostring(c.minute))
  if c.itemInfoPending then p("    (item info still pending)") end
  local _ = info
end
local seq = {}
for _, e in ipairs(cap.events or {}) do seq[#seq + 1] = e.e end
p("last events: %s", table.concat(seq, " > ", math.max(1, #seq - 40)))
