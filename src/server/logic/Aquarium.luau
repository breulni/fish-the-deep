-- Moving fish between the bag and the aquarium, and buying slots and themes. Pure: works on plain tables.
-- A fish is always in exactly one of the two places.
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.config.Aquarium)
local FishMath = require(Shared.FishMath)
local Mutations = require(Shared.config.Mutations)
local PlayerData = require(script.Parent.PlayerData)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)
local Zones = require(Shared.config.Zones)

local Aquarium = {}

local function slotCount(data): number
	return math.min(data.aquarium.slots, Config.MAX_SLOTS)
end

local function validSlot(data, slot: any): boolean
	-- NaN fails the first comparison, fractions the last one.
	return type(slot) == "number" and slot >= 1 and slot <= slotCount(data) and slot % 1 == 0
end

local function themeDef(id: any): any
	return if type(id) == "string" then Config.themes[id] else nil
end

function Aquarium.place(data, id: any, slot: any): (boolean, string?)
	if not validSlot(data, slot) then
		return false, "This spot is not open yet."
	end
	local fish, index = PlayerData.findFish(data, id)
	if not fish or not index then
		return false, "That fish is not in your bag."
	end
	local key = tostring(slot)
	local old = data.aquarium.fish[key]
	-- Show fish stay kept, so "sell all" cannot eat them after they come back.
	fish.k = true
	data.aquarium.fish[key] = fish
	if old then
		data.fish[index] = old
	else
		table.remove(data.fish, index)
	end
	return true
end

-- Also works with a full bag: a fish must never be stuck in the tank.
function Aquarium.take(data, slot: any): (boolean, string?)
	if not validSlot(data, slot) then
		return false, "This spot is not open yet."
	end
	local key = tostring(slot)
	local fish = data.aquarium.fish[key]
	if not fish then
		return false, "This spot is empty."
	end
	data.aquarium.fish[key] = nil
	table.insert(data.fish, fish)
	return true
end

-- expected (optional) is the slot number the player saw for sale, so a double tap buys only one.
function Aquarium.buySlot(data, expected: any): (boolean, string?)
	local slots = data.aquarium.slots
	local price = Config.slotPrice(slots)
	if not price then
		return false, "Your aquarium is as big as it gets."
	elseif expected ~= nil and expected ~= slots + 1 then
		return false, "This spot is not for sale."
	elseif not PlayerData.spend(data, price) then
		return false, "Not enough coins."
	end
	data.aquarium.slots = slots + 1
	return true
end

function Aquarium.buyTheme(data, id: any): (boolean, string?)
	local theme = themeDef(id)
	if not theme then
		return false, "Unknown theme."
	elseif data.aquarium.themes[id] then
		return false, "You already own this theme."
	elseif not theme.price then
		return false, "This theme comes with the Grand Aquarium."
	elseif not PlayerData.spend(data, theme.price) then
		return false, "Not enough coins."
	end
	data.aquarium.themes[id] = true
	data.aquarium.theme = id
	return true
end

function Aquarium.setTheme(data, id: any): (boolean, string?)
	if not themeDef(id) or not data.aquarium.themes[id] then
		return false, "You do not own this theme yet."
	end
	data.aquarium.theme = id
	return true
end

-- How unlikely a catch is; lower is rarer.
local function chance(fish): number
	local def = Species.defs[fish.s]
	local mutation = if fish.m then Mutations.defs[fish.m].chance else 1
	return Zones.defs[def.zone].odds[def.rarity] / 100 * mutation
end

-- What visitors may see: fish in slot order, and the name and rarity colour key of the rarest one.
function Aquarium.snapshot(
	data
): { theme: string, slots: number, fish: { any }, rarest: string, rank: string }
	local list, best = {}, nil
	for slot = 1, slotCount(data) do
		local fish = data.aquarium.fish[tostring(slot)]
		if fish and Species.defs[fish.s] then
			table.insert(list, { n = slot, s = fish.s, m = fish.m, w = fish.w })
			if not best then
				best = fish
			else
				local a, b = chance(fish), chance(best)
				if a < b or a == b and FishMath.value(fish) > FishMath.value(best) then
					best = fish
				end
			end
		end
	end
	local theme = data.aquarium.theme
	return {
		theme = if Config.themes[theme] then theme else "Lagoon",
		slots = slotCount(data),
		fish = list,
		rarest = if best then FishMath.fullName(best) else "",
		rank = if best then Rarity.defs[Species.defs[best.s].rarity].name else "",
	}
end

return Aquarium
