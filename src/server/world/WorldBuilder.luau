-- Builds the sea and lets every zone builder place its own part of the world.
-- A zone builder is a module in world/zones named after its zone, with build(folder, center, deepCenter).
local Shared = game:GetService("ReplicatedStorage").Shared
local WorldKit = require(script.Parent.WorldKit)
local Zones = require(Shared.config.Zones)

local WorldBuilder = {}

WorldBuilder.SEA_DEPTH = 40

function WorldBuilder.sea()
	local length = (#Zones.ORDER - 1) * Zones.SPACING + 2 * 480
	local middle = -(#Zones.ORDER - 1) * Zones.SPACING / 2
	local width = 2 * Zones.HALF_WIDTH + 560
	WorldKit.fill(
		CFrame.new(0, -WorldBuilder.SEA_DEPTH - 4, middle),
		Vector3.new(width, 8, length),
		Enum.Material.Sand
	)
	WorldKit.fill(
		CFrame.new(0, -WorldBuilder.SEA_DEPTH / 2, middle),
		Vector3.new(width, WorldBuilder.SEA_DEPTH, length),
		Enum.Material.Water
	)
end

function WorldBuilder.build()
	if workspace:FindFirstChild("World") then
		return -- already baked into the place
	end
	local world = WorldKit.folder("World", workspace)
	WorldBuilder.sea()
	local terrain = workspace.Terrain
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8
	terrain.WaterReflectance = 0.6
	terrain.WaterTransparency = 0.55
	for _, zoneId in Zones.ORDER do
		local folder = WorldKit.folder(zoneId, world)
		local module = script.Parent.zones:FindFirstChild(zoneId)
		if module then
			local ok, err = pcall(function()
				require(module).build(folder, Zones.center(zoneId), Zones.deepCenter(zoneId))
			end)
			if not ok then
				warn("[World]", zoneId, "failed to build:", err)
			end
		end
		task.wait()
	end
	local extras = script.Parent:FindFirstChild("extras")
	for _, module in if extras then extras:GetChildren() else {} do
		local ok, err = pcall(function()
			require(module).build(world)
		end)
		if not ok then
			warn("[World]", module.Name, "failed to build:", err)
		end
	end
end

return WorldBuilder
