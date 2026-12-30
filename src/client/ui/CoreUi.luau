-- Roblox's player list sits in the top right corner, over the quest tracker and the close button of every screen,
-- and swallows clicks there. The same list is still in the Roblox menu.
local StarterGui = game:GetService("StarterGui")

local CoreUi = {}

function CoreUi.start()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end

return CoreUi
