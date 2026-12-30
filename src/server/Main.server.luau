-- Server entry point: builds the world, starts every service and loads players.
-- A service is any module in services/ with start(); adding a system never means editing this file.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Bus = require(script.Parent.Bus)
local Profiles = require(script.Parent.Profiles)
local Router = require(script.Parent.Router)
local TravelService = require(script.Parent.services.TravelService)
local WorldBuilder = require(script.Parent.world.WorldBuilder)

WorldBuilder.build()

for _, module in script.Parent.services:GetChildren() do
	if module:IsA("ModuleScript") then
		-- One broken system should not take the others down.
		local ok, err = pcall(function()
			require(module).start()
		end)
		if not ok then
			warn("[Main] service", module.Name, "failed to start:", err)
		end
	end
end
Router.start()

local function join(player: Player)
	if not Profiles.load(player) then
		return
	end
	local data = Profiles.get(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local level = Instance.new("IntValue")
	level.Name = "Level"
	level.Value = data.level
	level.Parent = stats
	local caught = Instance.new("IntValue")
	caught.Name = "Caught"
	caught.Value = data.stats.catches
	caught.Parent = stats
	stats.Parent = player
	Bus.fire("loaded", player, {})
	Profiles.changed(player)
	TravelService.spawn(player)
end

local function updateStats(player: Player)
	local data, stats = Profiles.get(player), player:FindFirstChild("leaderstats")
	if data and stats then
		(stats :: any).Level.Value = data.level;
		(stats :: any).Caught.Value = data.stats.catches
		player:SetAttribute("Title", data.title)
	end
end
Bus.on("catch", updateStats)
Bus.on("page", updateStats)
Bus.on("loaded", updateStats)

Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end
Players.PlayerRemoving:Connect(Profiles.unload)
RunService.Heartbeat:Connect(Profiles.flush)
