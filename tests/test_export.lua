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

-- Every fish swims in this style. Which one it has is rolled (Sim/Resident.lua), and most tests here are not about that.
local function styled(ns, style)
  for _, s in ipairs(ns.tank.swimmers) do s.styleName = style or "midwater" end
end

-- The fish of a line without their styles: "item/quality", in order.
local function fishIn(line)
  local out = {}
  for item, q in jsonOf(line):gmatch('{"item":(%d+),"q":(%d),"style":"%a+"}') do out[#out + 1] = item .. "/" .. q end
  return table.concat(out, " ")
end

T.describe("The export line", function()
  T.it("is the tank at logout: two fish give Appendix B's G2, byte for byte", function()
    local env, ctl, ns = login(saved({ catch(6291, 1), catch(6358, 1) }, 6))
    -- G2 is from W1: a tank for 12, and a second fish that no catalogue describes.
    ns.tank.capacity = 12
    ns.tank.swimmers[1].styleName, ns.tank.swimmers[2].styleName, ns.tank.swimmers[2].quality = "midwater", "darter", 2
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
    local env, ctl, ns = login(old)
    styled(ns)
    T.eq(env.AzerothAquariumExport, nil, "nothing is written before the logout")
    ctl.fire("PLAYER_LOGOUT")
    T.eq(jsonOf(env.AzerothAquariumExport), '{"addon":"dev","clockOffset":0,"residents":[{"item":6291,"q":1,"style":'
      .. '"midwater"}],"savedAt":1795000000,"seq":1,"tank":{"capacity":4},"v":1}')
    T.eq(env.AzerothAquariumDB.export.seq, 1)
    local env2, ctl2, ns2 = login(env.AzerothAquariumDB, env.AzerothAquariumExport)
    styled(ns2)
    T.eq(env2.AzerothAquariumExport, env.AzerothAquariumExport, "the last save's line stays until then")
    ctl2.serverTime = 1795003600
    ctl2.fire("PLAYER_LOGOUT")
    T.eq(jsonOf(env2.AzerothAquariumExport), '{"addon":"dev","clockOffset":0,"residents":[{"item":6291,"q":1,"style":'
      .. '"midwater"}],"savedAt":1795003600,"seq":2,"tank":{"capacity":4},"v":1}')
    T.eq(env2.AzerothAquariumDB.export.seq, 2)
  end)

  T.it("holds the fish that swim as the player leaves, one caught this session included, and no other catch", function()
    local env, ctl, ns = login(saved({ catch(6291, 1) }))
    for _, id in ipairs({ 6358, 6301 }) do -- a fish and a skull, junk in Data/Catalog.lua
      ns.bus:Emit("CATCH_CONFIRMED", { itemID = id, qty = 1, quality = 1 })
    end
    ctl.fire("PLAYER_LOGOUT")
    local first, second = unpack(ns.Living.View().display)
    T.eq(jsonOf(env.AzerothAquariumExport):match('"residents":(%b[])'),
      ('[{"item":6291,"q":1,"style":"%s"},{"item":6358,"q":1,"style":"%s"}]'):format(first.style, second.style))
  end)

  T.it("is written with the capture switched off too: the companion's tank is not evidence", function()
    local env, ctl = login(saved({ catch(6291, 1) }))
    ctl.slash("capture off")
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumDB.export.seq, 1)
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
    { "the codec refuses a value", function(_, ns) ns.tank.capacity = 12.5 end, "cannot write the number 12.5" },
    { "the client's clock fails", function(env) env.GetServerTime = function() error("clock boom") end end, "clock boom" },
    { "the saved count is missing", function(_, ns) ns.db.export.seq = nil end, "missing" },
    -- AAQ 1 counts from 1, and the companion calls a line with a lower count damaged.
    { "the saved count is below 0", function(_, ns) ns.db.export.seq = -1 end, "the saved count is -1" },
  }
  for _, case in ipairs(BROKEN) do
    T.it("keeps the last line and its count, and records the error: " .. case[1], function()
      local env, ctl, ns = login(saved({ catch(6291, 1) }, 41), GOLDEN.G2.line)
      case[2](env, ns)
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
    T.eq(jsonOf(empty.AzerothAquariumExport):match('"residents":(%b[])'), "[]")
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
    ns.Probe, ns.tank.capacity = nil, 12.5
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumExport, GOLDEN.G2.line)
    T.eq(#ctl.errors, 0)
  end)

  T.it("is written again, with the next count, at the first logout that works", function()
    local env, ctl, ns = login(saved({ catch(6291, 1) }, 41), GOLDEN.G2.line)
    ns.tank.capacity = 12.5
    ctl.fire("PLAYER_LOGOUT")
    ns.tank.capacity = 12
    ctl.fire("PLAYER_LOGOUT")
    T.truthy(jsonOf(env.AzerothAquariumExport):find('"seq":42,', 1, true), jsonOf(env.AzerothAquariumExport))
    T.eq(env.AzerothAquariumDB.export.seq, 42)
  end)
end)

-- Sim/Tank.lua copies a catch record's fields raw, and Core/Capture.lua stores a secret as the string "<secret>", so a
-- swimmer can hold values that AAQ 1 has no form for. One of them must neither break the line nor stop the next ones.
T.describe("The export line and an odd swimmer", function()
  -- Logs out with three fish after change(swimmers); returns the residents' JSON, the capture's errors and the count.
  local function exportWith(change)
    local env, ctl, ns = login(saved({ catch(6291, 1), catch(6303, 1), catch(6358, 1) }, 41), GOLDEN.G2.line)
    styled(ns)
    change(ns.tank.swimmers)
    ctl.fire("PLAYER_LOGOUT")
    return jsonOf(env.AzerothAquariumExport):match('"residents":(%b[])'), env.AzerothAquariumDB.capture.errors,
      env.AzerothAquariumDB.export.seq
  end

  T.it("leaves out a swimmer whose item is not a whole number above 0, records it once, and exports the rest", function()
    for _, case in ipairs({ { "a fraction", 1.5 }, { "0", 0 }, { "a negative number", -6303 }, { "a string", "6303" },
      { "a secret the capture stored", "<secret>" }, { "nothing", nil }, { "NaN", 0 / 0 }, { "infinity", math.huge },
      { "a number past 2^53, which the format cannot write", 2 ^ 53 } }) do
      local residents, errors, seq = exportWith(function(swimmers) swimmers[2].itemID = case[2] end)
      T.eq(residents, '[{"item":6291,"q":1,"style":"midwater"},{"item":6358,"q":1,"style":"midwater"}]', case[1])
      T.eq(seq, 42, case[1])
      T.eq(#errors, 1, case[1])
      T.eq(errors[1].where, "export")
      T.truthy(errors[1].msg:find("^swimmers left out: 1 "), errors[1].msg)
    end
  end)

  T.it("makes one record for an export that leaves out several, naming how many", function()
    local residents, errors = exportWith(function(swimmers) swimmers[1].itemID, swimmers[2] = 0.5, true end)
    T.eq(residents, '[{"item":6358,"q":1,"style":"midwater"}]')
    T.eq(#errors, 1)
    T.eq(errors[1].n, 1)
    T.truthy(errors[1].msg:find("^swimmers left out: 2 "), errors[1].msg)
  end)

  -- The capture keeps 50 distinct errors (Capture/Probe.lua), and an odd fish stays in the tank from login to login.
  T.it("counts the same odd swimmer's later exports on one record, however full the tank is by then", function()
    local env, ctl, ns = login(saved({ catch(6291, 1), catch(6303, 1) }))
    -- No saved fish can be as odd as this, and each catch draws the tank anew. So it is damaged after the login and the catch.
    ns.tank.swimmers[2].itemID = "<secret>"
    ctl.fire("PLAYER_LOGOUT")
    ns.bus:Emit("CATCH_CONFIRMED", { itemID = 6358, qty = 1, quality = 1 })
    T.eq(ns.tank:Count(), 3)
    ns.tank.swimmers[2].itemID = "<secret>"
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumDB.export.seq, 2)
    T.eq(#env.AzerothAquariumDB.capture.errors, 1)
    T.eq(env.AzerothAquariumDB.capture.errors[1].n, 2)
  end)

  T.it("writes a quality as a whole number from 0 to 5, and one it cannot read as 1", function()
    for _, case in ipairs({ { "a secret the capture stored", "<secret>", 1 }, { "nothing", nil, 1 }, { "a table", {}, 1 },
      { "NaN", 0 / 0, 1 }, { "0", 0, 0 }, { "5", 5, 5 }, { "a fraction", 2.9, 2 }, { "a number in a string", "3", 3 },
      { "below 0", -1, 0 }, { "past 5", 6, 5 }, { "infinity", math.huge, 5 }, { "minus infinity", -math.huge, 0 } }) do
      local residents, errors, seq = exportWith(function(swimmers) swimmers[2].quality = case[2] end)
      T.eq(residents, '[{"item":6291,"q":1,"style":"midwater"},{"item":6303,"q":' .. case[3] .. ',"style":"midwater"},'
        .. '{"item":6358,"q":1,"style":"midwater"}]', case[1])
      T.eq(seq, 42, case[1])
      T.deepEq(errors, {}, case[1])
    end
  end)

  T.it("exports a fish whose quality was secret when it was caught, as it swims at the next login", function()
    local env, ctl = login(saved({ catch(6291, "<secret>") }))
    ctl.fire("PLAYER_LOGOUT")
    T.eq(fishIn(env.AzerothAquariumExport), "6291/1")
  end)

  T.it("writes a style that is not a string as midwater", function()
    for _, odd in ipairs({ 7, true, { "darter" } }) do
      local residents, errors = exportWith(function(swimmers) swimmers[1].styleName, swimmers[2].styleName = odd, nil end)
      T.eq(residents, '[{"item":6291,"q":1,"style":"midwater"},{"item":6303,"q":1,"style":"midwater"},'
        .. '{"item":6358,"q":1,"style":"midwater"}]', type(odd))
      T.deepEq(errors, {}, type(odd))
    end
  end)
end)
