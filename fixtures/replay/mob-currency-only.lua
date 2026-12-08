-- SYNTHETIC replay fixture (stub-verified, not client evidence): the same with a mob that drops only currency; the bobber's READY reads IsFishingLoot false and its LOOT_OPENED true, and the fish is left in the window: unconfirmed, filed under the bobber's record
-- Recorded from the stub client by fixtures/replay/generator/make-fixtures.lua; every ID is synthetic (99xxxx).
AzerothAquariumDB = {
["capture"] = {
["apiPresence"] = {
},
["catches"] = {
},
["enabled"] = true,
["errors"] = {
},
["events"] = {
},
["meta"] = {
["fishingSpells"] = {
990100,
},
["synthetic"] = "the same with a mob that drops only currency; the bobber's READY reads IsFishingLoot false and its LOOT_OPENED true, and the fish is left in the window: unconfirmed, filed under the bobber's record",
},
["sessions"] = 1,
["windows"] = {
{
["at"] = 1795000002,
["cast"] = {
["name"] = "Fishing",
["spell"] = 990100,
["start"] = {
["name"] = "Fishing",
["spell"] = 990100,
["t"] = 1000,
},
["t"] = 1000,
},
["closes"] = 0,
["ended"] = "next",
["ev"] = {
{
["autoLoot"] = true,
["channelAge"] = 2,
["channelSpell"] = 990100,
["e"] = "LOOT_READY",
["isFishing"] = false,
["n"] = 1,
["slots"] = {
{
["currencyID"] = 990790,
["isActive"] = false,
["isQuest"] = false,
["locked"] = false,
["nSources"] = 1,
["name"] = "Test Token",
["qty"] = 1,
["quality"] = 1,
["slotType"] = 3,
["srcId"] = 990800,
["srcKind"] = "Creature",
["srcTag"] = "0BEEF1",
["texture"] = 991007,
},
},
["t"] = 1002,
},
{
["e"] = "LOOT_SLOT_CLEARED",
["slot"] = 1,
["t"] = 1002,
},
},
["id"] = "1.1",
["map"] = 990701,
["receipts"] = {
},
["t0"] = 1002,
["verdicts"] = {
},
},
{
["at"] = 1795000003,
["cast"] = {
["name"] = "Fishing",
["spell"] = 990100,
["start"] = {
["name"] = "Fishing",
["spell"] = 990100,
["t"] = 1000,
},
["t"] = 1000,
},
["closes"] = 1,
["ended"] = "tail",
["ev"] = {
{
["autoLoot"] = false,
["channelAge"] = 3,
["channelSpell"] = 990100,
["e"] = "LOOT_READY",
["isFishing"] = false,
["n"] = 1,
["slots"] = {
{
["isActive"] = false,
["isQuest"] = false,
["itemID"] = 990001,
["link"] = "|cnIQ1:|Hitem:990001::::::::39:1490:::::::::|h[Test Smallfish]|h|r",
["locked"] = false,
["nSources"] = 1,
["name"] = "Test Smallfish",
["qty"] = 1,
["quality"] = 1,
["slotType"] = 1,
["srcId"] = 990950,
["srcKind"] = "GameObject",
["srcTag"] = "0B0B01",
["texture"] = 991001,
},
},
["t"] = 1003,
},
{
["autoLoot"] = false,
["channelAge"] = 3.016,
["channelSpell"] = 990100,
["e"] = "LOOT_OPENED",
["isFishing"] = true,
["isFromItem"] = false,
["n"] = 1,
["slots"] = {
{
["isActive"] = false,
["isQuest"] = false,
["itemID"] = 990001,
["link"] = "|cnIQ1:|Hitem:990001::::::::39:1490:::::::::|h[Test Smallfish]|h|r",
["locked"] = false,
["nSources"] = 1,
["name"] = "Test Smallfish",
["qty"] = 1,
["quality"] = 1,
["slotType"] = 1,
["srcId"] = 990950,
["srcKind"] = "GameObject",
["srcTag"] = "0B0B01",
["texture"] = 991001,
},
},
["t"] = 1003.016,
},
{
["e"] = "LOOT_CLOSED",
["isFishing"] = false,
["n"] = 1,
["t"] = 1003.5,
},
},
["id"] = "1.2",
["map"] = 990701,
["receipts"] = {
},
["t0"] = 1003,
["verdicts"] = {
{
["catchAt"] = 1002,
["catchUnitAt"] = 1003,
["catchWindow"] = 1,
["confirmed"] = false,
["how"] = "window",
["inferred"] = false,
["itemID"] = 990001,
["kind"] = "fish",
["qty"] = 1,
["reason"] = "noReceipt",
["t"] = 1006.55,
["window"] = "1.2",
},
},
},
},
},
["schema"] = 4,
}
