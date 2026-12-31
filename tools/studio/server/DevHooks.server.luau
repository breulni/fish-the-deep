-- Studio only helper: ServerStorage.Dev:Invoke("give", { coins = 5000, level = 20 }) and friends.
-- Lives outside the Rojo project on purpose, so it can never end up in the published place.
if not game:GetService("RunService"):IsStudio() then
	return
end
local Players = game:GetService("Players")
local Server = game:GetService("ServerScriptService"):WaitForChild("Server")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Collection = require(Server.logic.Collection)
local Profiles = require(Server.Profiles)
local Species = require(Shared.config.Species)
local TravelService = require(Server.services.TravelService)
local Zones = require(Shared.config.Zones)

local hooks = {}

-- Merges values into the save of the first player.
function hooks.give(player, values)
	local data = Profiles.get(player)
	for key, value in values do
		data[key] = value
	end
	Profiles.changed(player)
	return "given"
end

function hooks.unlockAll(player)
	local data = Profiles.get(player)
	for _, zoneId in Zones.ORDER do
		data.zones[zoneId] = true
	end
	data.boats.Skiff, data.boat = true, "Skiff"
	data.level, data.coins = 40, 1e6
	Profiles.changed(player)
	return "unlocked"
end

-- Adds one fish of every species in the list (or of every species).
function hooks.fish(player, list)
	local data = Profiles.get(player)
	if not list then
		list = {}
		for _, zoneId in Zones.ORDER do
			for _, id in Species.byZone[zoneId] do
				table.insert(list, { s = id })
			end
		end
	end
	for _, item in list do
		local def = Species.defs[item.s]
		Collection.add(data, { s = item.s, m = item.m, w = item.w or (def.min + def.max) / 2 })
	end
	Profiles.changed(player)
	return #data.fish
end

function hooks.travel(player, zoneId, deep)
	return TravelService.move(player, zoneId, deep)
end

-- The next bite is the monster of the zone.
function hooks.monster(player)
	local data = Profiles.get(player)
	data.monsters.met = math.max(data.monsters.met, 1)
	data.monsters.since = 1000
	return "ready"
end

function hooks.data(player)
	return Profiles.view(player)
end

local dev = Instance.new("BindableFunction")
dev.Name = "Dev"
dev.OnInvoke = function(name, ...)
	return hooks[name](Players:GetPlayers()[1], ...)
end
dev.Parent = game:GetService("ServerStorage")
