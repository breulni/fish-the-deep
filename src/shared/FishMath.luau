-- Shared formulas for odds and value. The book and shop show exactly what the server rolls with.
local config = script.Parent.config
local Gear = require(config.Gear)
local Mutations = require(config.Mutations)
local Rarity = require(config.Rarity)
local Species = require(config.Species)
local Zones = require(config.Zones)

local FishMath = {}

export type Fish = { u: number, s: string, w: number, m: string?, k: boolean? }

local LUCKY = { "rare", "epic", "legendary", "secret" }
local LUCKY_CAP = 90 -- percent; common and uncommon always keep a share

-- Percentages per rarity for a zone. luck is extra percent on rare and better; common and uncommon make room.
function FishMath.odds(zoneId: string, luck: number?): { [string]: number }
	local base = Zones.defs[zoneId].odds
	local factor = 1 + math.max(luck or 0, 0) / 100
	local lucky = 0
	for _, id in LUCKY do
		lucky += base[id]
	end
	if lucky * factor > LUCKY_CAP then
		factor = LUCKY_CAP / lucky
	end
	local result = {}
	for _, id in LUCKY do
		result[id] = base[id] * factor
	end
	local rest = (100 - lucky * factor) / (base.common + base.uncommon)
	result.common = base.common * rest
	result.uncommon = base.uncommon * rest
	return result
end

-- Chance (0..1) per mutation for one catch in this zone.
function FishMath.mutationChances(zoneId: string, multiplier: number?): { [string]: number }
	local result = {}
	for _, id in Mutations.ORDER do
		local def = Mutations.defs[id]
		if not def.deepOnly or Zones.defs[zoneId].deep then
			result[id] = def.chance * (multiplier or 1)
		end
	end
	return result
end

-- 0 for the lightest possible fish of its species, 1 for the heaviest.
function FishMath.weightRatio(speciesId: string, weight: number): number
	local def = Species.defs[speciesId]
	return math.clamp((weight - def.min) / (def.max - def.min), 0, 1)
end

-- Sale value in coins, before passes.
function FishMath.value(fish: Fish): number
	local def = Species.defs[fish.s]
	local rarity = Rarity.defs[def.rarity]
	local base = rarity.valueMin + (rarity.valueMax - rarity.valueMin) * FishMath.weightRatio(fish.s, fish.w)
	local mutation = if fish.m then Mutations.defs[fish.m].multiplier else 1
	return math.floor(base * Zones.defs[def.zone].value * mutation + 0.5)
end

function FishMath.xp(fish: Fish): number
	local def = Species.defs[fish.s]
	return math.floor(Rarity.defs[def.rarity].xp * Zones.defs[def.zone].xp + 0.5)
end

-- Length in centimetres, only for show.
function FishMath.length(fish: Fish): number
	local def = Species.defs[fish.s]
	return math.floor(def.look.size * 22 * (0.7 + 0.6 * FishMath.weightRatio(fish.s, fish.w)) + 0.5)
end

function FishMath.bagSize(data: any): number
	return Gear.bags[data.bag].size
end

-- "Golden Mint Fin"
function FishMath.fullName(fish: Fish): string
	local name = Species.defs[fish.s].name
	return if fish.m then Mutations.defs[fish.m].name .. " " .. name else name
end

return FishMath
