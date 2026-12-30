-- Player aquariums: gives everyone a tank in the hall, publishes what is in it and handles the aquarium actions.
-- Visitors read ReplicatedStorage.Aquariums.Tank1..8 (attributes), so late joiners see everything at once.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Server = script.Parent.Parent
local Shared = ReplicatedStorage.Shared
local Aquarium = require(Server.logic.Aquarium)
local Bus = require(Server.Bus)
local Config = require(Shared.config.Aquarium)
local Profiles = require(Server.Profiles)
local Router = require(Server.Router)

local AquariumService = {}

local tanks = {} -- [index] = Folder
local owned = {} -- [player] = index

local function clear(tank: Instance)
	tank:SetAttribute("OwnerId", 0)
	tank:SetAttribute("Owner", "")
	tank:SetAttribute("Theme", "Lagoon")
	tank:SetAttribute("Fish", "[]")
	tank:SetAttribute("Rarest", "")
	tank:SetAttribute("Rank", "")
end

local function claim(player: Player): number?
	if owned[player] then
		return owned[player]
	end
	if player.Parent ~= Players then
		return nil
	end
	for index, tank in tanks do
		if tank:GetAttribute("OwnerId") == 0 then
			owned[player] = index
			tank:SetAttribute("Owner", player.DisplayName)
			tank:SetAttribute("OwnerId", player.UserId)
			return index
		end
	end
	return nil
end

-- Setting an attribute to the value it already has does not replicate, so this costs nothing when unchanged.
local function publish(player: Player, data: any): number?
	local index = claim(player)
	if index then
		local tank, snapshot = tanks[index], Aquarium.snapshot(data)
		tank:SetAttribute("Theme", snapshot.theme)
		tank:SetAttribute("Fish", if #snapshot.fish > 0 then HttpService:JSONEncode(snapshot.fish) else "[]")
		tank:SetAttribute("Rarest", snapshot.rarest)
		tank:SetAttribute("Rank", snapshot.rank)
	end
	return index
end

local function free(player: Player)
	local index = owned[player]
	if index then
		owned[player] = nil
		clear(tanks[index])
	end
end

local function action(name: string, run: (any, any) -> (boolean, string?))
	Router.on(name, function(player, payload)
		local data = Profiles.get(player)
		if not data then
			return false, "Still loading, one moment."
		end
		local ok, message = run(data, payload)
		if ok then
			Profiles.changed(player)
		end
		return ok, message
	end)
end

function AquariumService.start()
	local folder = Instance.new("Folder")
	folder.Name = "Aquariums"
	for index = 1, Config.TANKS do
		local tank = Instance.new("Folder")
		tank.Name = "Tank" .. index
		clear(tank)
		tank.Parent = folder
		tanks[index] = tank
	end
	folder.Parent = ReplicatedStorage

	-- Runs on every profile push, so grants from the shop show up in the tank too.
	Profiles.addView("aquariumTank", function(data, _, player)
		return publish(player, data)
	end)
	Bus.on("loaded", function(player)
		local data = Profiles.get(player)
		if data then
			publish(player, data)
		end
	end)
	Players.PlayerRemoving:Connect(free)

	action("aquariumPlace", function(data, payload)
		return Aquarium.place(data, payload.id, payload.slot)
	end)
	action("aquariumTake", function(data, payload)
		return Aquarium.take(data, payload.slot)
	end)
	action("aquariumBuySlot", function(data, payload)
		return Aquarium.buySlot(data, payload.slot)
	end)
	action("aquariumBuyTheme", function(data, payload)
		return Aquarium.buyTheme(data, payload.id)
	end)
	action("aquariumTheme", function(data, payload)
		return Aquarium.setTheme(data, payload.id)
	end)
end

return AquariumService
