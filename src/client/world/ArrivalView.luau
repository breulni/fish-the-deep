-- After a trip the camera turns the way the arrival faces, so the first thing you see is the new water.
local Players = game:GetService("Players")
local Store = require(script.Parent.Parent.Store)

local ArrivalView = {}

local NEAR = 20
local PATIENCE = 2 -- seconds to wait for the character to show up at the arrival

local function look(info)
	local at, limit = info.at, os.clock() + PATIENCE
	while os.clock() < limit do
		local character = Players.LocalPlayer.Character
		local root = character and character.PrimaryPart
		if root and (root.Position - at.Position).Magnitude <= NEAR then
			local forward = at.LookVector
			workspace.CurrentCamera.CFrame = CFrame.lookAt(
				root.Position - forward * 13 + Vector3.new(0, 6, 0),
				root.Position + forward * 12
			)
			return
		end
		task.wait()
	end
end

function ArrivalView.start()
	Store.on("arrived", function(info)
		if info and info.at then
			task.spawn(look, info)
		end
	end)
end

return ArrivalView
