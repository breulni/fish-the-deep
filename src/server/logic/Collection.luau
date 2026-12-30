-- Adds catches to the bag and the book, sells fish and pays out completed pages. Pure.
local Shared = game:GetService("ReplicatedStorage").Shared
local FishMath = require(Shared.FishMath)
local PlayerData = require(script.Parent.PlayerData)
local Species = require(Shared.config.Species)
local Zones = require(Shared.config.Zones)

local Collection = {}

local NEW_SPECIES_XP = 3 -- a first catch gives this many times the normal experience

-- Returns what the catch card shows: { fish, isNew, newMutation, record, xp, level }.
function Collection.add(data, rolled, xpMultiplier: number?)
	local fish = { u = data.nextId, s = rolled.s, w = rolled.w, m = rolled.m }
	-- Mutated and very rare fish are kept by default, so "sell all" can never eat a treasure.
	local rank = Species.defs[fish.s].rarity
	if fish.m or rank == "epic" or rank == "legendary" or rank == "secret" then
		fish.k = true
	end
	data.nextId += 1
	table.insert(data.fish, fish)

	local entry = data.index[fish.s]
	local isNew = entry == nil
	if not entry then
		entry = { n = 0, w = 0, m = {} }
		data.index[fish.s] = entry
	end
	local record = not isNew and fish.w > entry.w
	local newMutation = fish.m ~= nil and not entry.m[fish.m]
	entry.n += 1
	entry.w = math.max(entry.w, fish.w)
	if fish.m then
		entry.m[fish.m] = true
		data.stats.mutations += 1
	end
	data.stats.catches += 1
	data.stats.heaviest = math.max(data.stats.heaviest, fish.w)

	local xp =
		math.floor(FishMath.xp(fish) * (xpMultiplier or 1) * (if isNew then NEW_SPECIES_XP else 1) + 0.5)
	return {
		fish = table.clone(fish),
		isNew = isNew,
		newMutation = newMutation,
		record = record,
		xp = xp,
		level = PlayerData.addXp(data, xp),
	}
end

function Collection.isFull(data): boolean
	return #data.fish >= FishMath.bagSize(data)
end

-- mode "unkept" sells everything that is not marked to keep; ids sells exactly those fish.
-- Returns how many fish were sold and the coins paid.
function Collection.sell(data, mode: string?, ids: { any }?, multiplier: number?): (number, number)
	local chosen = {}
	if ids then
		for _, id in ids do
			if type(id) == "number" and id == id then
				chosen[id] = true
			end
		end
	end
	local count, coins, left = 0, 0, {}
	for _, fish in data.fish do
		local sell = if ids then chosen[fish.u] == true else mode == "unkept" and not fish.k
		if sell then
			count += 1
			coins += FishMath.value(fish) * (multiplier or 1)
		else
			table.insert(left, fish)
		end
	end
	if count > 0 then
		data.fish = left
		data.stats.sold += count
		PlayerData.addCoins(data, coins)
	end
	return count, coins
end

function Collection.keep(data, id: any, keep: any): boolean
	local fish = PlayerData.findFish(data, id)
	if not fish then
		return false
	end
	fish.k = if keep == true then true else nil
	return true
end

function Collection.found(data, zoneId: string): number
	local count = 0
	for _, speciesId in Species.byZone[zoneId] do
		if data.index[speciesId] then
			count += 1
		end
	end
	return count
end

function Collection.claimPage(data, zoneId: any): (boolean, any)
	local zone = type(zoneId) == "string" and Zones.defs[zoneId]
	if not zone then
		return false, "Unknown page."
	end
	if data.pages[zoneId] then
		return false, "You already have this reward."
	end
	if Collection.found(data, zoneId) < #Species.byZone[zoneId] then
		return false, "This page is not complete yet."
	end
	data.pages[zoneId] = true
	data.titles[zone.title] = true
	data.title = zone.title
	PlayerData.addCoins(data, zone.pageReward)
	PlayerData.addBait(data, "Radiant", 5)
	return true, { coins = zone.pageReward, title = zone.title }
end

return Collection
