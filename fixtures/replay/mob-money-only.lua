-- SYNTHETIC replay fixture (stub-verified, not client evidence): a mob looted 2 s after a Fishing cast drops only money, and its LOOT_CLOSED never comes; the bobber bites 1 s later. Catch reads only item slots, so it joins the bobber's read to the mob's window, while the probe sees the mob as the money's source and files the fish under the bobber's record, whose read listed it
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
["synthetic"] = "a mob looted 2 s after a Fishing cast drops only money, and its LOOT_CLOSED never comes; the bobber bites 1 s later. Catch reads only item slots, so it joins the bobber's read to the mob's window, while the probe sees the mob as the money's source and files the fish under the bobber's record, whose read listed it",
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
["isActive"] = false,
["isQuest"] = false,
["locked"] = false,
["nSources"] = 1,
["name"] = "12 Copper",
["qty"] = 0,
["quality"] = 0,
["slotType"] = 2,
["srcId"] = 990800,
["srcKind"] = "Creature",
["srcTag"] = "0BEEF1",
["texture"] = 991006,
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
{
["count"] = 1,
["itemID"] = 990001,
["t"] = 1003.18,
},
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
["closes"] = 2,
["ended"] = "tail",
["ev"] = {
{
["autoLoot"] = true,
["channelAge"] = 3,
["channelSpell"] = 990100,
["e"] = "LOOT_READY",
["isFishing"] = true,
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
["e"] = "LOOT_SLOT_CLEARED",
["slot"] = 1,
["t"] = 1003,
},
{
["e"] = "LOOT_CLOSED",
["isFishing"] = false,
["n"] = 0,
["t"] = 1003.14,
},
{
["e"] = "LOOT_CLOSED",
["isFishing"] = false,
["n"] = 0,
["t"] = 1003.14,
},
{
["count"] = 1,
["e"] = "CHAT_MSG_LOOT",
["itemID"] = 990001,
["mine"] = true,
["t"] = 1003.18,
["text"] = "You receive loot: |cnIQ1:|Hitem:990001::::::::39:1490:::::::::|h[Test Smallfish]|h|r.",
},
},
["id"] = "1.2",
["map"] = 990701,
["receipts"] = {
{
["count"] = 1,
["itemID"] = 990001,
["t"] = 1003.18,
},
},
["t0"] = 1003,
["verdicts"] = {
{
["catchAt"] = 1002,
["catchUnitAt"] = 1003,
["catchWindow"] = 1,
["confirmed"] = true,
["how"] = "window",
["inferred"] = false,
["itemID"] = 990001,
["kind"] = "fish",
["qty"] = 1,
["t"] = 1003.18,
["window"] = "1.2",
},
},
},
},
},
["schema"] = 4,
}
