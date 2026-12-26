-- Adapters/Export.lua: the AAQ 1 export line written at PLAYER_LOGOUT (docs/design/asap-plan.md section 2.9 and
-- Appendix B). Evidence: stub-verified. That the client writes the line to disk whole is P36, the owner's logout.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local GOLDEN = dofile("tests/aaq1_golden.lua")

-- A catch record as Capture/Probe.lua stores one.
local function catch(itemID, quality)
  return { itemID = itemID, name = "Fish " .. tostring(itemID), qty = 1, quality = quality,
    item = { icon = 990000, classID = 7, subClassID = 8 } }
end

-- Saved data of account schema 4 whose capture holds these catches: at login the oldest four fish among them become the
-- tank's first residents (Sim/Seed.lua).
local function saved(catches, seq)
  return { schema = 4, export = { seq = seq or 0 },
    capture = { enabled = true, catches = catches, events = {}, meta = {}, apiPresence = {}, errors = {} } }
end

-- Logs in on what the last session saved: the account's data and the export line.
local function login(db, line, charDB)
  local env, ctl = W.new()
  local ns = W.boot(env, { AzerothAquariumDB = db, AzerothAquariumExport = line, AzerothAquariumCharDB = charDB })
  return env, ctl, ns
end

-- The JSON inside an AAQ 1 line, by this file's own decoder.
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function jsonOf(line)
  local coded = tostring(line):match("^!AAQ:1!([%w+/]*)=*!%x%x%x%x%x%x%x%x$")
  assert(coded, "not an AAQ 1 line: " .. tostring(line))
  local out, group, bits = {}, 0, 0
  for c in coded:gmatch(".") do
    group, bits = group * 64 + ALPHABET:find(c, 1, true) - 1, bits + 6
    if bits >= 8 then
      bits = bits - 8
      out[#out + 1] = string.char(math.floor(group / 2 ^ bits))
      group = group % 2 ^ bits
    end
  end
  return table.concat(out)
end

-- The fish of a line, as its JSON has them.
local function residentsIn(line) return jsonOf(line):match('"residents":(%b[])') end

-- The same in short: "item/quality", in order.
local function fishIn(line)
  local out = {}
  for item, q in residentsIn(line):gmatch('"item":(%d+),"name":"[^"]*","q":(%d),') do out[#out + 1] = item .. "/" .. q end
  return table.concat(out, " ")
end

-- From now on the clock of the PC gives half a second, which AAQ 1 has no form for.
local function halfSecond(env, ctl) env.time = function() return ctl.serverTime - 0.5 end end

T.describe("The export line", function()
  -- G2 is a line of W1: a tank for 12, and fish without a grade, a weight or a name. All else in it the export still writes.
  T.it("is Appendix B's G2, byte for byte, for G2's own tank and fish", function()
    local env, ctl, ns = login(saved({ catch(6291, 1), catch(6358, 1) }, 6))
    local encode = ns.Codec.exportLine
    ns.Codec.exportLine = function(payload)
      payload.tank, payload.residents = GOLDEN.G2.payload.tank, GOLDEN.G2.payload.residents
      return encode(payload)
    end
    ns.VERSION = "v0.1.0-beta1"
    ctl.serverTime = 1795000123
    env.time = function() return 1795000126 end -- the PC's clock, 3 s ahead of the server's
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumExport, GOLDEN.G2.line)
    T.eq(env.AzerothAquariumDB.export.seq, 7)
    T.deepEq(env.AzerothAquariumDB.capture.errors, {})
  end)

  -- The client writes a file's variables in the TOC's order, so this puts the export on the file's last line, as Curator
  -- does (docs/research/companion-data-channel.md section 8.1).
  T.it("is a saved variable, declared last", function()
    local _, ctl = login(saved({}))
    T.eq(ctl.toc.SavedVariables, "AzerothAquariumDB, AzerothAquariumExport")
  end)

  T.it("is written at the logout only, and counts its saves from one session to the next, 1 being the first", function()
    local old = saved({ catch(6291, 1) })
    old.schema, old.export = 3, nil -- saved by the last build that wrote no export line
    local env, ctl = login(old)
    T.eq(env.AzerothAquariumExport, nil, "nothing is written before the logout")
    ctl.fire("PLAYER_LOGOUT")
    T.truthy(jsonOf(env.AzerothAquariumExport):find('"savedAt":1795000000,"seq":1,', 1, true))
    T.eq(fishIn(env.AzerothAquariumExport), "6291/1")
    T.eq(env.AzerothAquariumDB.export.seq, 1)
    local env2, ctl2 = login(env.AzerothAquariumDB, env.AzerothAquariumExport)
    T.eq(env2.AzerothAquariumExport, env.AzerothAquariumExport, "the last save's line stays until then")
    ctl2.serverTime = 1795003600
    ctl2.fire("PLAYER_LOGOUT")
    T.truthy(jsonOf(env2.AzerothAquariumExport):find('"savedAt":1795003600,"seq":2,', 1, true))
    T.eq(env2.AzerothAquariumDB.export.seq, 2)
  end)

  T.it("holds the fish that swim as the player leaves, one caught this session included, and no other catch", function()
    local env, ctl, ns = login(saved({ catch(6291, 1) }))
    for _, id in ipairs({ 6358, 6301 }) do -- a fish and a skull, junk in Data/Catalog.lua
      ns.bus:Emit("CATCH_CONFIRMED", { itemID = id, qty = 1, quality = 1 })
    end
    ctl.fire("PLAYER_LOGOUT")
    T.eq(fishIn(env.AzerothAquariumExport), "6291/1 6358/1")
  end)

  T.it("is written with the capture switched off too: the companion's tank is not evidence", function()
    local env, ctl = login(saved({ catch(6291, 1) }))
    ctl.slash("capture off")
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumDB.export.seq, 1)
  end)
end)

-- What the line says of each fish, field by field. The fish are the first two golden rolls of tests/test_catchroll.lua, which
-- an independent Python model of the roll wrote: catch 7 of character "First-Last" in Elwynn Forest, and unit 1 of catch 277.
T.describe("The export line and the saved aquarium", function()
  local ELWYNN = 1429

  -- Logs in as that character on an account that has seen its first sheen, so that no counter forces anything.
  local function golden()
    local env, ctl = W.new()
    ctl.serverTime = 1766600000
    ctl.api("UnitFullName", function() return "First", "Last" end)
    local ns = W.boot(env, { AzerothAquariumDB = saved({}, 41) })
    ns.db.pity.firstSheen, ns.db.keeper.level = 1, 2 -- 2: from there on a fish can have a name (K57)
    local function fish(n, slot)
      ns.db.counts.live = n - 1
      ns.bus:Emit("CATCH_CONFIRMED", { itemID = 6291, qty = 1, quality = 1, mapID = ELWYNN, slot = slot })
    end
    fish(7)
    fish(277, 1)
    return env, ctl, ns
  end

  local ORDINARY = '{"grade":3,"item":6291,"name":"Raw Brilliant Smallfish","q":1,"style":"drifter","tier":1,"weight":54}'
  local LUNKER = '{"grade":7,"item":6291,"name":"Old Floss\195\169","q":1,"style":"lurker","tier":4,"weight":249}'

  T.it("say of each fish what it is, how it rolled and what it is called, by the player or else by its kind", function()
    local env, ctl, ns = golden()
    T.eq(ns.Living.Rename(2, "Old Floss\195\169"), true)
    ctl.fire("PLAYER_LOGOUT")
    T.eq(jsonOf(env.AzerothAquariumExport), '{"addon":"dev","clockOffset":0,"residents":[' .. ORDINARY .. "," .. LUNKER
      .. '],"savedAt":1766600000,"seq":42,"tank":{"capacity":4},"v":1}')
    T.deepEq(env.AzerothAquariumDB.capture.errors, {})

    local env2, ctl2 = login(env.AzerothAquariumDB, env.AzerothAquariumExport)
    ctl2.fire("PLAYER_LOGOUT")
    T.eq(residentsIn(env2.AzerothAquariumExport), "[" .. ORDINARY .. "," .. LUNKER .. "]", "and the same after a reload")
    T.eq(env2.AzerothAquariumDB.export.seq, 43)
  end)

  T.it("are the fish on display: none of the Reserve's, and none that was released", function()
    local env, ctl, ns = golden()
    ns.Living.Rename(2, "Old Floss\195\169")
    local function after(action, ...)
      T.eq(ns.Living[action](...), true)
      ctl.fire("PLAYER_LOGOUT")
      return residentsIn(env.AzerothAquariumExport)
    end
    T.eq(after("Move", 1, "reserve"), "[" .. LUNKER .. "]")
    T.eq(after("Release", 2), "[]")
    T.eq(after("Undo", 2), "[" .. LUNKER .. "]")
    T.eq(after("Swap", 1, 2), "[" .. ORDINARY .. "]")
    T.eq(after("Move", 2, "brook"), "[" .. ORDINARY .. "," .. LUNKER .. "]")
  end)

  -- docs/design/milestone-readiness.md:33.
  T.it("live in a tank for 6 once the Banded Cask is bought, the same fish in the same order", function()
    local env, ctl, ns = golden()
    ns.Living.Rename(2, "Old Floss\195\169")
    ns.db.wallet.glimmer = 300
    T.eq(ns.Living.Buy(), true)
    ns.tank.capacity = 4 -- what is drawn does not count
    ctl.fire("PLAYER_LOGOUT")
    T.eq(jsonOf(env.AzerothAquariumExport):match('"tank":(%b{})'), '{"capacity":6}')
    T.eq(residentsIn(env.AzerothAquariumExport), "[" .. ORDINARY .. "," .. LUNKER .. "]")
  end)

  -- A record that is no fish is set aside at login (ns.Aquarium.repair).
  T.it("leave out one that the save has damaged, and lose no other", function()
    local env, ctl = golden()
    ctl.fire("PLAYER_LOGOUT")
    env.AzerothAquariumDB.aquarium.residents[2].item = 1.5
    local env2, ctl2 = login(env.AzerothAquariumDB, env.AzerothAquariumExport)
    ctl2.fire("PLAYER_LOGOUT")
    T.eq(residentsIn(env2.AzerothAquariumExport), "[" .. ORDINARY .. "]")
    T.eq(env2.AzerothAquariumDB.export.seq, 43)
  end)

  -- docs/design/asap-plan.md section 2.9: "No capture data, character or realm names, chat or icons."
  T.it("say nothing about the character, the account's Glimmer and XP, or the capture", function()
    local env, ctl, ns = golden()
    ns.db.wallet.glimmer, ns.db.keeper.total, ns.db.seed = 424242, 535353, 646464
    ns.capture:Catch(catch(757575, 1))
    ctl.fire("PLAYER_LOGOUT")
    local json, keys, seen = jsonOf(env.AzerothAquariumExport), {}, {}
    for key in json:gmatch('"([^"]*)":') do
      if not seen[key] then seen[key], keys[#keys + 1] = true, key end
    end
    table.sort(keys)
    T.eq(table.concat(keys, " "), "addon capacity clockOffset grade item name q residents savedAt seq style tank tier v weight")
    for _, private in ipairs({ "First", "Last", "Tester", "424242", "535353", "646464", "757575", "990000" }) do
      T.eq(json:find(private, 1, true), nil, private)
    end
  end)
end)

T.describe("The export line of a session that never finished logging in", function()
  -- Main.lua fills the tank at PLAYER_LOGIN, so before that there is only an empty one to write. Nothing failed, either.
  T.it("stays as it was, and no error is recorded: before PLAYER_LOGIN the tank is not filled yet", function()
    local env, ctl = W.new()
    W.loadAddon(env, nil, { AzerothAquariumDB = saved({ catch(6291, 1) }, 41), AzerothAquariumExport = GOLDEN.G2.line })
    ctl.fire("ADDON_LOADED", "AzerothAquarium")
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumExport, GOLDEN.G2.line)
    T.eq(env.AzerothAquariumDB.export.seq, 41)
    T.deepEq(env.AzerothAquariumDB.capture.errors, {})
  end)
end)

T.describe("The export line and a newer addon's saved data", function()
  T.it("stays as it was, and so does the data, when the account's data comes from a newer version", function()
    local function newer()
      local db = saved({ catch(6291, 1) }, 41)
      db.schema = 999
      return db
    end
    local env, ctl = login(newer(), "!AAQ:2!the newer addon's line")
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumExport, "!AAQ:2!the newer addon's line")
    T.deepEq(env.AzerothAquariumDB, newer())
  end)

  -- Letting the older counterpart migrate before checking both versions changes a read-only save.
  T.it("skips character migrations and new saves for a future account", function()
    local env, ctl = login({ schema = 999 }, nil, { schema = 1 })
    ctl.fire("PLAYER_LOGOUT")
    T.deepEq(env.AzerothAquariumCharDB, { schema = 1 })
    local fresh = login({ schema = 999 })
    T.eq(fresh.AzerothAquariumCharDB, nil)
  end)

  T.it("stays as it was, and so does its count, when only the character's data comes from a newer version", function()
    local env, ctl = login(saved({ catch(6291, 1) }, 41), "!AAQ:2!the newer addon's line", { schema = 999 })
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumExport, "!AAQ:2!the newer addon's line")
    T.eq(env.AzerothAquariumDB.export.seq, 41)
  end)
end)

-- What the player reads while the history of catches is damaged.
local DAMAGED = "Saved catches are damaged. Your aquarium is safe. Export is paused."

T.describe("The export line when the export fails", function()
  local BROKEN = {
    { "the codec fails", function(_, ns) ns.Codec.exportLine = function() error("codec boom") end end, "codec boom" },
    { "the codec refuses a value", function(env, _, ctl) halfSecond(env, ctl) end, "cannot write the number 0.5" },
    { "the tank cannot be read", function(_, ns) ns.game.View = function() error("view boom") end end, "view boom" },
    { "the client's clock fails", function(env) env.GetServerTime = function() error("clock boom") end end, "clock boom" },
    { "the saved count is missing", function(_, ns) ns.db.export.seq = nil end, "missing" },
    -- AAQ 1 counts from 1, and the companion calls a line with a lower count damaged.
    { "the saved count is below 0", function(_, ns) ns.db.export.seq = -1 end, "the saved count is -1" },
  }
  for _, case in ipairs(BROKEN) do
    T.it("keeps the last line and its count, and records the error: " .. case[1], function()
      local env, ctl, ns = login(saved({ catch(6291, 1) }, 41), GOLDEN.G2.line)
      case[2](env, ns, ctl)
      local seq = env.AzerothAquariumDB.export.seq
      ctl.fire("PLAYER_LOGOUT")
      T.eq(env.AzerothAquariumExport, GOLDEN.G2.line)
      T.eq(env.AzerothAquariumDB.export.seq, seq)
      local errors = env.AzerothAquariumDB.capture.errors
      T.eq(#errors, 1)
      T.eq(errors[1].where, "export")
      T.truthy(errors[1].msg:find(case[3], 1, true), errors[1].msg)
      T.eq(#ctl.errors, 0, "nothing reaches the client's error handler at a logout")
    end)
  end

  -- Main.lua fills the tank from the capture's catches in one boot step. When that step fails, the tank is empty only
  -- because of the error (recorded as boot:tank), so the player's last line must stay.
  -- Removing the shape checks accepts string keys, holes or non-records. Defaulting false
  -- to {} or appending a new catch destroys evidence. Aborting boot disables live catches.
  for _, case in ipairs({
    { "true", true }, { "a string", "broken" }, { "false", false },
    { "a string key", { ["1"] = catch(6291, 1) } },
    { "a gap", { [2] = catch(6291, 1) } },
    { "a non-record", { catch(6291, 1), "broken" } },
    -- A check for tables alone accepts an unnamed value or an empty row.
    { "an unnamed value", { { 6291 } } }, { "an empty record", { {} } },
    -- Checking only for presence accepts impossible field types or a fabricated event.
    { "a boolean item", { { itemID = false } } }, { "a table as slot type", { { slotType = {} } } },
    { "a text currency", { { currencyID = "bad" } } }, { "a bad clock", { { via = "LOOT_READY", gt = true } } },
    { "an unknown event", { { via = "invalid", gt = 1000 } } },
    -- Zero is neither a currency identity nor a loot slot (ForeverAPI LootSlotType.None).
    { "no currency", { { currencyID = 0 } } },
    { "no slot", { { slotType = 0 } } },
    -- A secret marker alone carries no usable ID. Real redacted slots still have via and gt.
    { "only a secret marker", { { currencyID = "<secret>" } } },
    { "unknown slot type", { { slotType = 4 } } },
    { "a fractional ID", { { itemID = 1.5 } } }, { "a zero ID", { { itemID = 0 } } },
  }) do
    T.it("preserves the export and damaged catches with " .. case[1], function()
      local env, ctl = W.new()
      local ns = W.loadAddon(env, nil, { AzerothAquariumDB = saved(case[2], 41), AzerothAquariumExport = GOLDEN.G2.line })
      local original = ns.Util.deepCopy(case[2])
      ctl.fire("ADDON_LOADED", "AzerothAquarium")
      ctl.fire("PLAYER_LOGIN")
      T.truthy(ns.TankWindow.frame, "live tank")
      ns.capture:Catch(catch(6358, 1))
      ctl.fire("PLAYER_LOGOUT")
      T.eq(env.AzerothAquariumExport, GOLDEN.G2.line)
      T.eq(env.AzerothAquariumDB.export.seq, 41)
      T.eq(env.AzerothAquariumDB.capture.errors[1].where, "boot:tank")
      T.eq(env.AzerothAquariumDB.capture.errors[2].where, "export")
      T.deepEq(env.AzerothAquariumDB.capture.catches, original)
    end)
  end

  -- Validating only the temporary capture in read-only mode admits part of a damaged save.
  T.it("skips damaged history even when a newer character save disables recording", function()
    local data = saved({ catch(6291, 1), "broken" }, 41)
    local env, ctl, ns = login(data, GOLDEN.G2.line, { schema = 999 })
    T.eq(ns.tank:Count(), 0)
    T.truthy(table.concat(ctl.printed, " "):find(DAMAGED, 1, true))
    -- Clearing a temporary log cannot repair the saved history.
    for _, cmd in ipairs({ "capture", "capture clear", "capture" }) do
      local first = #ctl.printed + 1
      ctl.slash(cmd)
      local out = table.concat(ctl.printed, " ", first)
      T.truthy(out:find(DAMAGED, 1, true), cmd)
      T.truthy(out:find("cannot save", 1, true), cmd)
    end
    ctl.fire("PLAYER_LOGOUT")
    T.deepEq(env.AzerothAquariumDB, saved({ catch(6291, 1), "broken" }, 41))
  end)

  -- Rejecting zero at field validation loses the whole list. Letting a zero or a marker
  -- into the tank displaces a real fish and causes an avoidable export error.
  for _, missing in ipairs({ 0, "<secret>" }) do
    T.it("keeps a valid event with item ID " .. tostring(missing) .. " as evidence only", function()
      local hidden = catch(missing, 1)
      hidden.via, hidden.gt = "LOOT_READY", 1000
      local env, ctl, ns = login(saved({ catch(6291, 1), hidden }, 41), GOLDEN.G2.line)
      T.eq(ns.tank:Count(), 1)
      ns.capture:Catch(catch(6358, 1))
      T.eq(#env.AzerothAquariumDB.capture.catches, 3)
      T.eq(env.AzerothAquariumDB.capture.catches[2].itemID, missing)
      ctl.fire("PLAYER_LOGOUT")
      T.eq(env.AzerothAquariumDB.export.seq, 42)
      T.eq(fishIn(env.AzerothAquariumExport), "6291/1")
      T.deepEq(env.AzerothAquariumDB.capture.errors, {})
    end)
  end

  -- Requiring an item ID discards legitimate non-item slots from Probe:RecordCatch.
  T.it("restores fish alongside a loot slot with no item ID", function()
    local env, ctl, ns = login(saved({ catch(6291, 1), { slotType = 2, currencyID = 0 },
      { slotType = 0, currencyID = 0, via = "LOOT_READY", gt = 1000 },
      { via = "LOOT_READY", gt = 1000 }, { via = "LOOT_OPENED", gt = 1001 } }, 41))
    T.eq(ns.tank:Count(), 1)
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumDB.export.seq, 42)
  end)

  -- docs/design/owner-forks.md#decided-small-answers-2026-12-25: "from Living Barrel on, new fish are saved, and only the
  -- export pauses". Stopping at the damaged save loses the live window and bus listener.
  T.it("saves a new fish though the history is damaged, and leaves the history and the export as they were", function()
    local db, line = saved({ [2] = catch(6291, 1) }, 41), GOLDEN.G2.line
    for session = 1, 2 do
      local env, ctl, ns = login(db, line)
      T.truthy(ns.TankWindow.frame)
      T.eq(ns.tank:Count(), session - 1)
      ns.capture:Catch(catch(6358, 1))
      ns.bus:Emit("CATCH_CONFIRMED", catch(6358, 1))
      T.eq(ns.tank:Count(), session)
      T.eq(ns.tank.swimmers[session].itemID, 6358)
      ctl.fire("PLAYER_LOGOUT")
      db, line = env.AzerothAquariumDB, env.AzerothAquariumExport
      T.deepEq(db.capture.catches, { [2] = catch(6291, 1) })
      T.eq(db.aquarium.residents[session].item, 6358)
      T.eq(line, GOLDEN.G2.line)
      T.eq(db.export.seq, 41)
    end
  end)

  -- Capture can still record AFK evidence. Its ON/OFF switch says nothing about
  -- whether this session can save catches or replace the last good export.
  T.it("repeats the damage and export warning alongside capture status", function()
    local _, ctl = login(saved({ [2] = catch(6291, 1) }, 41), GOLDEN.G2.line)
    T.truthy(table.concat(ctl.printed, " "):find(DAMAGED, 1, true))
    for _, cmd in ipairs({ "capture", "capture off", "capture on" }) do
      local first = #ctl.printed + 1
      ctl.slash(cmd)
      local out = table.concat(ctl.printed, " ", first)
      T.truthy(out:find(cmd == "capture off" and "capture OFF" or "capture ON", 1, true), cmd)
      T.truthy(out:find(DAMAGED, 1, true), cmd)
    end
  end)

  -- Clearing the log allows new catches to persist, but this session still
  -- cannot replace the last good export with a partial tank.
  T.it("keeps the export warning after clearing a damaged list", function()
    local env, ctl = login(saved({ [2] = catch(6291, 1) }, 41), GOLDEN.G2.line)
    for _, cmd in ipairs({ "capture clear", "capture" }) do
      local first = #ctl.printed + 1
      ctl.slash(cmd)
      local out = table.concat(ctl.printed, " ", first)
      T.truthy(out:find("Export is paused", 1, true), cmd)
      T.eq(out:find("damaged", 1, true), nil, cmd)
    end
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumExport, GOLDEN.G2.line)
  end)

  -- An unconditional warning would make a healthy save look damaged.
  T.it("does not warn of damaged catches on an intact save", function()
    local _, ctl = login(saved({ catch(6291, 1) }, 41), GOLDEN.G2.line)
    ctl.slash("capture")
    local out = table.concat(ctl.printed, " ")
    T.eq(out:find("damaged", 1, true), nil)
    T.eq(out:find("Export is paused", 1, true), nil)
  end)

  -- Passing a broken parent into Capture, indexing it during restore or incrementing
  -- its session count aborts login. Replacing it with {} loses the evidence on disk.
  T.it("keeps a damaged capture intact and still shows live catches", function()
    for _, bad in ipairs({ true, false, "broken" }) do
      local db = saved({}, 41)
      db.capture = bad
      local env, ctl, ns = login(db, GOLDEN.G2.line)
      T.eq(#ctl.errors, 0)
      T.truthy(ns.TankWindow.frame)
      ns.bus:Emit("CATCH_CONFIRMED", catch(6358, 1))
      T.eq(ns.tank:Count(), 1)
      ctl.fire("PLAYER_LOGOUT")
      T.eq(env.AzerothAquariumDB.capture, bad)
      T.eq(env.AzerothAquariumDB.export.seq, 41)
      T.eq(env.AzerothAquariumExport, GOLDEN.G2.line)
    end
  end)

  -- Merging defaults before checking for missing history loses the last good pair.
  -- Saving the synthesized empty list makes the second login replace it anyway.
  for _, case in ipairs({
    { "previous line", 0, GOLDEN.G2.line },
    { "positive sequence", 41, nil },
    -- Lua arithmetic coerces a numeric string. Ignoring it here invents an empty history.
    { "numeric string sequence", "41", nil },
    -- A migration that resets the only evidence of earlier exports loses it on the next login.
    { "missing schema and numeric string sequence", "41", nil, true },
  }) do
    T.it("keeps missing catches missing across logins with a " .. case[1], function()
      local db, line = saved(nil, case[2]), case[3]
      if case[4] then db.schema = nil end
      for session = 1, 2 do
        local env, ctl, ns = login(db, line)
        ns.capture:Catch(catch(6358, 1))
        ns.bus:Emit("CATCH_CONFIRMED", catch(6358, 1))
        T.eq(ns.tank:Count(), session, "the fish are saved all the same")
        ctl.fire("PLAYER_LOGOUT")
        db, line = env.AzerothAquariumDB, env.AzerothAquariumExport
        T.eq(db.export.seq, case[2])
        T.eq(line, case[3])
        T.eq(db.capture.catches, nil)
        T.eq(db.capture.errors[1].where, "boot:tank")
      end
    end)
  end

  -- Treating all missing or empty lists as damage blocks first use or a valid empty tank.
  T.it("initializes a first upgrade and writes an explicitly empty tank", function()
    local old = { schema = 3, capture = {} }
    local env, ctl = login(old)
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumDB.export.seq, 1)
    local empty, ctl2 = login(saved({}, 41), GOLDEN.G2.line)
    ctl2.fire("PLAYER_LOGOUT")
    T.eq(empty.AzerothAquariumDB.export.seq, 42)
    T.eq(residentsIn(empty.AzerothAquariumExport), "[]")
  end)

  -- Incrementing a corrupt zero counter repeats sequence 1, which DC1 ignores.
  T.it("preserves an existing export when the counter was reset to zero", function()
    local env, ctl = login(saved({ catch(6358, 1) }, 0), GOLDEN.G1.line)
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumExport, GOLDEN.G1.line)
    T.eq(env.AzerothAquariumDB.export.seq, 0)
    T.eq(env.AzerothAquariumDB.capture.errors[1].where, "export")
  end)

  -- An and/or default erases false. Implicit arithmetic coercion accepts a text counter.
  T.it("preserves invalid saved counter types without advancing the pair", function()
    for _, bad in ipairs({ false, "41" }) do
      local db = saved({ catch(6358, 1) })
      db.export.seq = bad
      local env, ctl = login(db, GOLDEN.G2.line)
      ctl.fire("PLAYER_LOGOUT")
      T.eq(env.AzerothAquariumDB.export.seq, bad)
      T.eq(env.AzerothAquariumExport, GOLDEN.G2.line)
      T.eq(env.AzerothAquariumDB.capture.errors[1].where, "export")
    end
  end)

  -- Defaulting an absent saved sequence to zero can repeat the reader's last sequence.
  T.it("does not restart a missing sequence when a previous export exists", function()
    local db, line = saved({ catch(6358, 1) }), GOLDEN.G2.line
    db.export.seq = nil
    for _ = 1, 2 do
      local env, ctl = login(db, line)
      ctl.fire("PLAYER_LOGOUT")
      db, line = env.AzerothAquariumDB, env.AzerothAquariumExport
      T.eq(line, GOLDEN.G2.line)
      T.eq(db.export.seq, nil)
      T.eq(db.capture.errors[1].where, "export")
      T.truthy(db.capture.errors[1].msg:find("missing", 1, true))
    end
  end)

  -- Checking only one vector misses the other. Reading meta.selftest at logout trusts a later
  -- manual run, which overwrites the login evidence. Moving the guard below either write loses the pair.
  for _, name in ipairs({ "codec.aaq1", "codec.aaq1.g3" }) do
    T.it("keeps the pair after a failed login check even if a later self-test passes " .. name, function()
      local env, ctl = W.new()
      local ns = W.loadAddon(env, nil, { AzerothAquariumDB = saved({}, 41), AzerothAquariumExport = GOLDEN.G2.line })
      local encode = ns.Codec.exportLine
      ns.Codec.exportLine = function(payload)
        local line = encode(payload)
        if line == ns.SelfTest.EXPECTED[name] then return line .. "!" end
        return line
      end
      ctl.fire("ADDON_LOADED", "AzerothAquarium")
      ctl.fire("PLAYER_LOGIN")
      local db = env.AzerothAquariumDB
      T.eq(db.capture.meta.selftest.failed, 1)
      ns.Codec.exportLine = encode
      ctl.slash("selftest")
      T.eq(db.capture.meta.selftest.trigger, "command")
      T.eq(db.capture.meta.selftest.ok, true)
      ctl.fire("PLAYER_LOGOUT")
      T.eq(env.AzerothAquariumExport, GOLDEN.G2.line)
      T.eq(db.export.seq, 41)
      T.eq(db.capture.errors[1].where, "export")
    end)
  end

  -- The other checks say nothing about the codec. Their failure is recorded, and the player's tank still goes out.
  for _, name in ipairs({ "rolls.stream", "living.roll" }) do
    T.it("is written though the self-test failed, at login and by command, in " .. name, function()
      local env, ctl = W.new()
      local ns = W.loadAddon(env, nil, { AzerothAquariumDB = saved({}, 41), AzerothAquariumExport = GOLDEN.G2.line })
      ns.SelfTest.EXPECTED[name] = "another answer"
      ctl.fire("ADDON_LOADED", "AzerothAquarium")
      ctl.fire("PLAYER_LOGIN")
      ctl.slash("selftest")
      local failed = {}
      for _, c in ipairs(env.AzerothAquariumDB.capture.meta.selftest.checks) do
        if not c.ok then failed[#failed + 1] = c.name end
      end
      T.deepEq(failed, { name })
      ctl.fire("PLAYER_LOGOUT")
      T.eq(env.AzerothAquariumDB.export.seq, 42)
    end)
  end

  T.it("is written when only the tank's window failed to build: the fish are all there", function()
    local env, ctl = W.new()
    local ns = W.loadAddon(env, nil, { AzerothAquariumDB = saved({ catch(6291, 1) }, 41), AzerothAquariumExport = GOLDEN.G2.line })
    ns.TankWindow.Create = function() error("window boom") end
    ctl.fire("ADDON_LOADED", "AzerothAquarium")
    ctl.fire("PLAYER_LOGIN")
    ctl.fire("PLAYER_LOGOUT")
    T.eq(fishIn(env.AzerothAquariumExport), "6291/1")
    T.eq(env.AzerothAquariumDB.export.seq, 42)
  end)

  T.it("never raises at a logout, even when Capture/Probe.lua is not there to record the error", function()
    local env, ctl, ns = login(saved({ catch(6291, 1) }, 41), GOLDEN.G2.line)
    ns.Probe = nil
    halfSecond(env, ctl)
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumExport, GOLDEN.G2.line)
    T.eq(#ctl.errors, 0)
  end)

  T.it("is written again, with the next count, at the first logout that works", function()
    local env, ctl = login(saved({ catch(6291, 1) }, 41), GOLDEN.G2.line)
    local clock = env.time
    halfSecond(env, ctl)
    ctl.fire("PLAYER_LOGOUT")
    env.time = clock
    ctl.fire("PLAYER_LOGOUT")
    T.truthy(jsonOf(env.AzerothAquariumExport):find('"seq":42,', 1, true), jsonOf(env.AzerothAquariumExport))
    T.eq(env.AzerothAquariumDB.export.seq, 42)
  end)
end)

-- Core/SavedData.lua mends or sets aside what is damaged in the save, so a row this odd would be a fault of ours. One of them
-- must neither break the line nor stop the next ones.
T.describe("The export line and an odd fish", function()
  local env, ctl, ns = login(saved({ catch(6291, 1), catch(6303, 1), catch(6358, 1) }, 41), GOLDEN.G2.line)
  local view, change = ns.game.View, function() end
  ns.game.View = function(...)
    local seen = view(...)
    change(seen.display)
    return seen
  end
  ctl.fire("PLAYER_LOGOUT")
  local whole = residentsIn(env.AzerothAquariumExport)
  local first, second, third = whole:match("^%[(%b{}),(%b{}),(%b{})%]$")

  -- Logs out while alter(rows) makes the rows odd. Returns the fish of the new line and the errors that were recorded for it.
  local function exportWith(alter)
    local db = env.AzerothAquariumDB
    local seq = db.export.seq
    for i = #db.capture.errors, 1, -1 do db.capture.errors[i] = nil end
    change = alter
    ctl.fire("PLAYER_LOGOUT")
    T.eq(db.export.seq, seq + 1)
    return residentsIn(env.AzerothAquariumExport), db.capture.errors
  end

  T.it("leaves out a fish whose item is not a whole number above 0, records it once, and exports the rest", function()
    T.eq(fishIn(env.AzerothAquariumExport), "6291/1 6303/1 6358/1")
    for _, case in ipairs({ { "a fraction", 1.5 }, { "0", 0 }, { "a negative number", -6303 }, { "a string", "6303" },
      { "a secret the capture stored", "<secret>" }, { "nothing", nil }, { "NaN", 0 / 0 }, { "infinity", math.huge },
      { "a number past 2^53, which the format cannot write", 2 ^ 53 } }) do
      local residents, errors = exportWith(function(rows) rows[2].item = case[2] end)
      T.eq(residents, "[" .. first .. "," .. third .. "]", case[1])
      T.eq(#errors, 1, case[1])
      T.eq(errors[1].where, "export")
      T.truthy(errors[1].msg:find("^fish left out: 1 "), errors[1].msg)
    end
  end)

  T.it("makes one record for an export that leaves out several, naming how many", function()
    local residents, errors = exportWith(function(rows) rows[1].item, rows[2] = 0.5, true end)
    T.eq(residents, "[" .. third .. "]")
    T.eq(#errors, 1)
    T.eq(errors[1].n, 1)
    T.truthy(errors[1].msg:find("^fish left out: 2 "), errors[1].msg)
  end)

  -- The capture keeps 50 distinct errors (Capture/Probe.lua), and an odd fish stays in the tank from login to login.
  T.it("counts the same odd fish's later exports on one record", function()
    local _, errors = exportWith(function(rows) rows[2].item = "<secret>" end)
    ctl.fire("PLAYER_LOGOUT")
    T.eq(#errors, 1)
    T.eq(errors[1].n, 2)
  end)

  T.it("leaves out a grade, a tier or a weight that is no such number, and keeps the fish", function()
    for field, case in pairs({ q = { "tier", 6 }, grade = { "grade", 8 }, w = { "weight", 2 ^ 53 } }) do
      local expected = second:gsub('"' .. case[1] .. '":%d+,?', ""):gsub(",}$", "}")
      for _, odd in ipairs({ case[2], 0, -1, 1.5, 0 / 0, math.huge, "3", {}, true }) do
        local residents, errors = exportWith(function(rows) rows[2][field] = odd end)
        T.eq(residents, "[" .. first .. "," .. expected .. "," .. third .. "]", case[1] .. " " .. tostring(odd))
        T.deepEq(errors, {})
      end
    end
  end)

  T.it("keeps a fish that neither the catalogue nor the save knows, with quality 1", function()
    for _, id in ipairs({ 99, "2", false }) do
      local residents, errors = exportWith(function(rows) rows[2].item, rows[2].id = 990009, id or nil end)
      T.eq(residents:match("^%[%b{},(%b{}),%b{}%]$"),
        (second:gsub('"item":%d+,"name":"[^"]*","q":%d', '"item":990009,"name":"Item 990009","q":1')), tostring(id))
      T.deepEq(errors, {}, tostring(id))
    end
  end)

  -- The companion refuses a line whole when one byte of it is no UTF-8.
  T.it("cuts a style as it cuts a name: at 48 bytes, and before the first byte that is part of no letter", function()
    for _, case in ipairs({ { "darter\128", "darter" }, { ("a"):rep(49), ("a"):rep(48) }, { "a\0b", "a\\u0000b" } }) do
      local residents, errors = exportWith(function(rows) rows[2].style = case[1] end)
      T.eq(residents:match('"style":"([^"]*)"', #first + 2), case[2])
      T.deepEq(errors, {})
    end
  end)

  T.it("writes a style that is not a string as midwater, and gives a fish without a readable name its kind's", function()
    local expected = second:gsub('"style":"%a+"', '"style":"midwater"')
    for _, odd in ipairs({ 7, true, { "darter" } }) do
      local residents, errors = exportWith(function(rows) rows[2].style, rows[2].name = odd, odd end)
      T.eq(residents, "[" .. first .. "," .. expected .. "," .. third .. "]", type(odd))
      T.deepEq(errors, {}, type(odd))
    end
  end)
end)

-- Data/Catalog.lua lacks an item that a hotfix brought. The fish keeps the quality it was caught with (iq), and what the client
-- says of the item can come later or never.
T.describe("The export line and a fish that the catalogue lacks", function()
  local UNLISTED = 990009
  local env, ctl, ns = login(saved({ catch(UNLISTED, 3), catch(6291, "<secret>") }))
  local fish, listed = ns.db.aquarium.residents[1], ns.db.aquarium.residents[2]

  local function qualities()
    ctl.fire("PLAYER_LOGOUT")
    return fishIn(env.AzerothAquariumExport)
  end

  T.it("has the quality it was caught with, and the catalogue's goes before any other", function()
    T.eq(qualities(), "990009/3 6291/1")
    -- The client may know another quality than the catalogue by now. A body and its colours must not change with it.
    ctl.items[UNLISTED], ctl.items[6291] = { info = { "New Fish", nil, 4 } }, { info = { "Raw Brilliant Smallfish", nil, 4 } }
    listed.iq = 5 -- caught before the catalogue had it
    T.eq(qualities(), "990009/3 6291/1")
  end)

  T.it("has it as a whole number from 0 to 5, and 1 when it cannot be read", function()
    for _, case in ipairs({ { "a secret the capture stored", "<secret>", 1 }, { "nothing", nil, 1 }, { "a table", {}, 1 },
      { "NaN", 0 / 0, 1 }, { "0", 0, 0 }, { "5", 5, 5 }, { "a fraction", 2.9, 2 }, { "a number in a string", "3", 3 },
      { "below 0", -1, 0 }, { "past 5", 6, 5 }, { "infinity", math.huge, 5 }, { "minus infinity", -math.huge, 0 } }) do
      fish.iq = case[2]
      T.eq(qualities(), "990009/" .. case[3] .. " 6291/1", case[1])
    end
    T.deepEq(ns.db.capture.errors, {})
  end)

  -- The companion refuses a line whole when one byte of it is no UTF-8. The forms: RFC 3629 section 4.
  T.it("has the client's name for it up to the first byte that is part of no letter", function()
    for _, case in ipairs({ { "Bad\128", 3 }, { "Bad\195", 3 }, { "Bad\226\128", 3 }, { "Bad\240\159\144", 3 }, { "Caf\233 Fish", 3 },
      { "Bad\192\175", 3 }, { "Bad\224\159\191", 3 }, { "Bad\237\160\128", 3 }, { "Bad\240\143\191\191", 3 },
      { "Bad\244\144\128\128", 3 }, { "Bad\245\128\128\128", 3 }, { "\255Bad", 0 },
      { "\194\128\223\191\224\160\128\225\128\128\236\191\191\237\159\191\238\128\128\239\191\191", 22 },
      { "\240\144\128\128\241\128\128\128\243\191\191\191\244\143\191\191 ~\127", 19 } }) do
      ctl.items[UNLISTED].info[1] = case[1]
      ctl.fire("PLAYER_LOGOUT")
      T.eq(residentsIn(env.AzerothAquariumExport):match('"name":"([^"]*)"'), case[1]:sub(1, case[2]))
    end
  end)

  -- Two bytes, three and four make one letter.
  T.it("has the client's name for it, cut to 48 bytes between two letters", function()
    local E, DASH, FISH = "\195\169", "\226\128\147", "\240\159\144\159"
    for _, case in ipairs({ { ("a"):rep(48), 48 }, { ("a"):rep(49), 48 }, { E:rep(24), 48 }, { "a" .. E:rep(24), 47 },
      { ("a"):rep(46) .. E .. "b", 48 }, { "a" .. DASH:rep(16), 46 }, { "ab" .. DASH:rep(16), 47 }, { FISH:rep(13), 48 },
      { "a" .. FISH:rep(12), 45 }, { ("\128"):rep(60), 0 } }) do
      ctl.items[UNLISTED].info[1] = case[1]
      ctl.fire("PLAYER_LOGOUT")
      T.eq(residentsIn(env.AzerothAquariumExport):match('"name":"([^"]*)"'), case[1]:sub(1, case[2]))
    end
    ctl.items[UNLISTED] = nil
    ctl.fire("PLAYER_LOGOUT")
    T.eq(residentsIn(env.AzerothAquariumExport):match('"name":"([^"]*)"'), "Item 990009")
  end)
end)
