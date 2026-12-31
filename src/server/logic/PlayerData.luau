-- Shape of a save file and the basic changes to it. Pure: works on plain tables, no Roblox services.
local Shared = game:GetService("ReplicatedStorage").Shared
local Gear = require(Shared.config.Gear)
local Levels = require(Shared.Levels)
local Monsters = require(Shared.config.Monsters)
local Mutations = require(Shared.config.Mutations)
local Skins = require(Shared.config.Skins)
local Species = require(Shared.config.Species)
local Zones = require(Shared.config.Zones)

local PlayerData = {}

function PlayerData.template()
	return {
		coins = 100,
		level = 1,
		xp = 0,
		rods = { Wooden = true },
		rod = "Wooden",
		bag = 1,
		baits = { Lucky = 1 },
		bait = "Worm",
		boats = {},
		boat = "",
		fish = {}, -- { u = unique id, s = species id, w = kg, m = mutation or nil, k = kept (never sold in bulk) }
		nextId = 1,
		index = {}, -- [speciesId] = { n = caught, w = best kg, m = { [mutation] = true } }
		pages = {}, -- [zoneId] = true once the page reward is claimed
		monsters = { wins = {}, met = 0, since = 0 }, -- wins: [monsterId] = { n = beaten, w = best kg }
		titles = {},
		title = "",
		zones = { SunnyShallows = true },
		aquarium = { slots = 4, fish = {}, decor = {}, theme = "Lagoon", themes = { Lagoon = true } }, -- fish: ["1"] = fish
		quests = { story = 1, progress = 0, hunts = {}, huntCount = 0, swapAt = 0 },
		daily = { lastDay = 0, streak = 0 },
		dailyQuest = { day = 0, progress = 0, claimed = false },
		tournament = { week = 0, best = 0, species = "", claimedWeek = 0, lastWeek = 0, lastBest = 0 },
		skins = { rod = {}, boat = {}, bobber = {}, wake = {} },
		rodSkin = "",
		boatSkin = "",
		bobberSkin = "",
		wakeSkin = "",
		passes = {}, -- one-time products bought with Robux or coins
		receipts = {}, -- newest Robux receipts, so a purchase is never paid out twice
		stats = { catches = 0, sold = 0, earned = 0, robux = 0, mutations = 0, heaviest = 0 },
	}
end

function PlayerData.addCoins(data, amount: number)
	data.coins += amount
	data.stats.earned += amount
end

function PlayerData.spend(data, amount: number): boolean
	if data.coins < amount then
		return false
	end
	data.coins -= amount
	return true
end

-- Returns the new level when the player levelled up, otherwise nil.
function PlayerData.addXp(data, amount: number): number?
	local before = data.level
	data.level, data.xp = Levels.add(data.level, data.xp, amount)
	return if data.level > before then data.level else nil
end

function PlayerData.addBait(data, baitId: string, amount: number)
	data.baits[baitId] = (data.baits[baitId] or 0) + amount
end

function PlayerData.findFish(data, id: any): (any, number?)
	if type(id) == "number" and id == id then
		for index, fish in data.fish do
			if fish.u == id then
				return fish, index
			end
		end
	end
	return nil
end

local function validFish(fish): boolean
	return type(fish) == "table"
		and Species.defs[fish.s] ~= nil
		and type(fish.w) == "number"
		and fish.w == fish.w
		and type(fish.u) == "number"
		and (fish.m == nil or Mutations.defs[fish.m] ~= nil)
end

-- Repairs a save after content was renamed or removed, so an update can never break a profile.
function PlayerData.sanitize(data)
	for index = #data.fish, 1, -1 do
		if not validFish(data.fish[index]) then
			table.remove(data.fish, index)
		end
	end
	for slot, fish in data.aquarium.fish do
		if not validFish(fish) then
			data.aquarium.fish[slot] = nil
		end
	end
	for speciesId in data.index do
		if not Species.defs[speciesId] then
			data.index[speciesId] = nil
		end
	end
	for monsterId in data.monsters.wins do
		if not Monsters.defs[monsterId] then
			data.monsters.wins[monsterId] = nil
		end
	end
	for zoneId in data.zones do
		if not Zones.defs[zoneId] then
			data.zones[zoneId] = nil
		end
	end
	data.zones.SunnyShallows = true
	data.rods.Wooden = true
	if not Gear.rods[data.rod] or not data.rods[data.rod] then
		data.rod = "Wooden"
	end
	if not Gear.baits[data.bait] then
		data.bait = "Worm"
	end
	if data.boat ~= "" and not Gear.boats[data.boat] then
		data.boat = ""
	end
	for _, kind in Skins.KINDS do
		local key = kind .. "Skin"
		if not Skins.get(kind, data[key]) or not data.skins[kind][data[key]] then
			data[key] = ""
		end
	end
	data.bag = math.clamp(math.floor(data.bag), 1, #Gear.bags)
	data.coins = math.max(0, math.floor(data.coins))
end

return PlayerData
