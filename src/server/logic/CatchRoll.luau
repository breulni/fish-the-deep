-- Decides what bites. Pure: random numbers come in as a function returning 0..1, so tests can steer every roll.
local Shared = game:GetService("ReplicatedStorage").Shared
local Events = require(Shared.config.Events)
local FishMath = require(Shared.FishMath)
local Gear = require(Shared.config.Gear)
local Mutations = require(Shared.config.Mutations)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)

local CatchRoll = {}

local ACTIVE_WEIGHT = 2.5 -- a fish whose special moment has come bites more often than the others

type State = { night: boolean, rain: boolean, fullMoon: boolean, eventId: string?, eventZone: string? }

function CatchRoll.eventFor(zoneId: string, state: State)
	if state.eventId and state.eventZone == zoneId then
		return Events.defs[state.eventId]
	end
	return nil
end

-- Total luck in percent and mutation multiplier from bait, moon and event.
function CatchRoll.boosts(zoneId: string, baitId: string, state: State): (number, number)
	local bait, event = Gear.baits[baitId], CatchRoll.eventFor(zoneId, state)
	local luck = bait.luck
		+ (if event then event.luck else 0)
		+ (if state.fullMoon then Events.FULL_MOON_LUCK else 0)
	return luck, bait.mutation * (if event and event.mutation then event.mutation else 1)
end

-- Seconds between cast and bite.
function CatchRoll.biteTime(
	rodId: string,
	baitId: string,
	zoneId: string,
	state: State,
	random: () -> number
): number
	local event = CatchRoll.eventFor(zoneId, state)
	local base = 3 + 3.5 * random()
	return base * Gear.rods[rodId].bite * Gear.baits[baitId].bite * (if event then event.bite else 1)
end

local function pick(weights: { [string]: number }, order: { string }, random: () -> number): string
	local total = 0
	for _, id in order do
		total += weights[id] or 0
	end
	local roll = random() * total
	for _, id in order do
		roll -= weights[id] or 0
		if roll < 0 then
			return id
		end
	end
	return order[1]
end

function CatchRoll.rarity(zoneId: string, luck: number, random: () -> number): string
	return pick(FishMath.odds(zoneId, luck), Rarity.ORDER, random)
end

function CatchRoll.species(zoneId: string, rarityId: string, state: State, random: () -> number): string
	local weights, order = {}, {}
	for _, id in Species.byZone[zoneId] do
		local def = Species.defs[id]
		if def.rarity == rarityId and (def.when == nil or (state :: any)[def.when]) then
			table.insert(order, id)
			weights[id] = if def.when then ACTIVE_WEIGHT else 1
		end
	end
	return pick(weights, order, random)
end

function CatchRoll.mutation(zoneId: string, multiplier: number, random: () -> number): string?
	local chances = FishMath.mutationChances(zoneId, multiplier)
	local roll = random()
	for index = #Mutations.ORDER, 1, -1 do -- rarest first
		local id = Mutations.ORDER[index]
		local chance = chances[id]
		if chance then
			if roll < chance then
				return id
			end
			roll -= chance
		end
	end
	return nil
end

-- Light fish are more common than heavy ones. A weak rod cannot land the heaviest fish of a species.
function CatchRoll.weight(speciesId: string, rodId: string, random: () -> number): number
	local def = Species.defs[speciesId]
	local top = math.clamp(Gear.rods[rodId].maxWeight, def.min + (def.max - def.min) * 0.15, def.max)
	local weight = def.min + (top - def.min) * random() ^ 1.8
	return math.max(def.min, math.floor(weight * 100 + 0.5) / 100)
end

-- Returns a fish without unique id.
function CatchRoll.roll(zoneId: string, rodId: string, baitId: string, state: State, random: () -> number)
	local luck, mutation = CatchRoll.boosts(zoneId, baitId, state)
	local speciesId = CatchRoll.species(zoneId, CatchRoll.rarity(zoneId, luck, random), state, random)
	return {
		s = speciesId,
		m = CatchRoll.mutation(zoneId, mutation, random),
		w = CatchRoll.weight(speciesId, rodId, random),
	}
end

return CatchRoll
