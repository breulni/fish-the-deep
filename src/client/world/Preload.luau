-- Fetches the fish of the zone the player is in, so a catch never leaps out of the water without its skin.
local ContentProvider = game:GetService("ContentProvider")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Species = require(Shared.config.Species)
local Store = require(script.Parent.Parent.Store)

local Preload = {}

local done = {} -- [zoneId] = true

function Preload.start()
	Store.observe("zone", function(zone)
		if not zone or done[zone.id] then
			return
		end
		done[zone.id] = true
		task.spawn(function()
			local library = Shared:WaitForChild("assets"):WaitForChild("Fish")
			local meshes = {}
			for _, speciesId in Species.byZone[zone.id] or {} do
				table.insert(meshes, library:FindFirstChild(speciesId))
			end
			ContentProvider:PreloadAsync(meshes)
		end)
	end)
end

return Preload
