-- Our line in the minimap's addon compartment (docs/design/ui-style.md row 29). Blizzard draws it from the TOC: the
-- title, the IconTexture, and AddonCompartmentFunc, which names the global below (UI/Blizzard_Minimap/Mainline/
-- AddonCompartment.lua:102-138). It has no tooltip and no pulse (ui-style.md, "What this guide amends", item 5).
-- Evidence: stub-verified only (tests/test_living_contract.lua). The client's part is ui-style.md section 9, probe 9.
local _, ns = ...

ns.Compartment = {} -- empty, so the capture's list of loaded files names this one (Main.lua, saveStatus)

-- A click opens or closes the tank, as /aquarium does, and is presence like any tank click. The Watch view closes as with
-- its close button: that click is presence too, except in an AFK spell, which it must not end, or the tank would start
-- again (docs/design/asap-plan.md section 2.4). TankWindow:Hide sees to both.
local function click()
  local window = ns.TankWindow
  if window:IsWatching() then
    window:Hide()
  else
    ns.Away.Presence("click")
    window:Toggle()
  end
end
AzerothAquarium_OnAddonCompartmentClick = ns.Probe and ns.Probe.Guard("compartment", click) or click
