-- UI/TankBar: the numbers and buttons round the water (docs/design/ui-style.md section 4, item 7), on the stub client.
-- Stub-verified only. So far the fish count (section 8, step M6: docs/design/owner-forks.md
-- #decided-ui-style-amendments-2026-12-07).
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local SMALLFISH = 6291

T.describe("The fish count in the button bar", function()
  T.it("says how many fish swim and how many the tank holds, as of each frame", function()
    local env, ctl = W.new()
    local ns = W.boot(env)
    local win = ns.TankWindow
    local count = win.countText -- tests/test_wiring.lua reads it by this name
    T.eq(count:GetParent(), win.buttonBar, "so it hides with the bar, under the Watch view")
    win.layer:SetSize(400, 300) -- the stub computes no layout
    win:Show()
    local function frame() win.frame:GetScript("OnUpdate")(win.frame, 1 / 30) end
    frame()
    T.eq(count:GetText(), "0 / 4 fish")
    ns.bus:Emit("CATCH_CONFIRMED", { itemID = SMALLFISH, qty = 3, mapID = 1429 })
    frame()
    T.eq(count:GetText(), "3 / 4 fish")
    T.deepEq(ctl.errors, {})
  end)
end)
