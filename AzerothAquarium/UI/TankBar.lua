-- The numbers and buttons round the water (docs/design/ui-style.md section 4, items 6 and 7).
-- So far the fish count alone, which step M6 of section 8 took out of UI/TankWindow.lua
-- (docs/design/owner-forks.md#decided-ui-style-amendments-2026-12-07). Slice tankview:bar builds the rest.
-- Evidence: stub-verified only (tests/test_tankbar.lua).
local _, ns = ...

local TankBar = {}
ns.TankBar = TankBar

-- Called once by UI/TankWindow.lua, when the window's own parts are there.
function TankBar.Attach(window)
  local count = window.buttonBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  count:SetPoint("LEFT", 4, 0)
  window.countText = count -- tests/test_wiring.lua reads it by this name
  window.OnFrame(function() count:SetText(("%d / %d fish"):format(window.tank:Count(), window.tank.capacity)) end)
end
