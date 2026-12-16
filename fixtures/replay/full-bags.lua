-- SYNTHETIC replay fixture (stub-verified, not client evidence): bags full: auto-loot cannot take the fish ("Inventory is full."), so the window stays until the player closes it; after making room, the next catch reaches the bags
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
["synthetic"] = "bags full: auto-loot cannot take the fish (\"Inventory is full.\"), so the window stays until the player closes it; after making room, the next catch reaches the bags",
},
["sessions"] = 1,
["windows"] = {
{
["at"] = 1795000006,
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
["autoLoot"] = true,
["channelAge"] = 6,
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
["t"] = 1006,
},
{
["e"] = "UI_ERROR_MESSAGE",
["errorType"] = 3,
["message"] = "Inventory is full.",
["t"] = 1006.02,
},
{
["e"] = "LOOT_CLOSED",
["isFishing"] = false,
["n"] = 1,
["t"] = 1010,
},
},
["id"] = "1.1",
["map"] = 990701,
["receipts"] = {
},
["t0"] = 1006,
["verdicts"] = {
{
["catchAt"] = 1006,
["catchUnitAt"] = 1006,
["catchWindow"] = 1,
["confirmed"] = false,
["how"] = "window",
["inferred"] = false,
["itemID"] = 990001,
["kind"] = "fish",
["qty"] = 1,
["reason"] = "bagsFull",
["t"] = 1013.05,
["window"] = "1.1",
},
},
},
{
["at"] = 1795000026,
["cast"] = {
["name"] = "Fishing",
["spell"] = 990100,
["start"] = {
["name"] = "Fishing",
["spell"] = 990100,
["t"] = 1020,
},
["t"] = 1020,
},
["closes"] = 2,
["ended"] = "tail",
["ev"] = {
{
["autoLoot"] = true,
["channelAge"] = 6,
["channelSpell"] = 990100,
["e"] = "LOOT_READY",
["isFishing"] = true,
["n"] = 1,
["slots"] = {
{
["isActive"] = false,
["isQuest"] = false,
["itemID"] = 990003,
["link"] = "|cnIQ1:|Hitem:990003::::::::39:1490:::::::::|h[Test Lakefish]|h|r",
["locked"] = false,
["nSources"] = 1,
["name"] = "Test Lakefish",
["qty"] = 1,
["quality"] = 1,
["slotType"] = 1,
["srcId"] = 990950,
["srcKind"] = "GameObject",
["srcTag"] = "0B0B02",
["texture"] = 991003,
},
},
["t"] = 1026,
},
{
["e"] = "LOOT_SLOT_CLEARED",
["slot"] = 1,
["t"] = 1026,
},
{
["e"] = "LOOT_CLOSED",
["isFishing"] = false,
["n"] = 0,
["t"] = 1026.14,
},
{
["e"] = "LOOT_CLOSED",
["isFishing"] = false,
["n"] = 0,
["t"] = 1026.14,
},
{
["count"] = 1,
["e"] = "CHAT_MSG_LOOT",
["itemID"] = 990003,
["mine"] = true,
["t"] = 1026.18,
["text"] = "You receive loot: |cnIQ1:|Hitem:990003::::::::39:1490:::::::::|h[Test Lakefish]|h|r.",
},
},
["id"] = "1.2",
["map"] = 990701,
["receipts"] = {
{
["count"] = 1,
["itemID"] = 990003,
["t"] = 1026.18,
},
},
["t0"] = 1026,
["verdicts"] = {
{
["catchAt"] = 1026,
["catchUnitAt"] = 1026,
["catchWindow"] = 2,
["confirmed"] = true,
["how"] = "window",
["inferred"] = false,
["itemID"] = 990003,
["kind"] = "fish",
["qty"] = 1,
["t"] = 1026.18,
["window"] = "1.2",
},
},
},
},
},
["schema"] = 4,
}
