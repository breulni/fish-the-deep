-- Pure sums behind the collection book. Every function accepts a profile (or index) that is nil or half filled,
-- because the client draws the book before the first push can be trusted to be complete.
local config = script.Parent.config
local FishMath = require(script.Parent.FishMath)
local Mutations = require(config.Mutations)
local Species = require(config.Species)
local Zones = require(config.Zones)

local BookMath = {}

BookMath.PAGE_BAIT = 5 -- Radiant Bait paid by Collection.claimPage

local WHEN_TEXT = {
	night = "Bites only at night",
	rain = "Bites only in the rain",
	fullMoon = "Bites only under a full moon",
}
local WHEN_SHORT = { night = "Night", rain = "Rain", fullMoon = "Moon" }

local function tableOr(value: any): any
	return if type(value) == "table" then value else {}
end

-- The book entry of a species ({ n, w, m }) or nil while it is still unknown.
function BookMath.entry(index: any, speciesId: string): any
	local entry = tableOr(index)[speciesId]
	return if type(entry) == "table" then entry else nil
end

function BookMath.zoneProgress(index: any, zoneId: string): (number, number)
	local found = 0
	for _, speciesId in Species.byZone[zoneId] do
		if BookMath.entry(index, speciesId) then
			found += 1
		end
	end
	return found, #Species.byZone[zoneId]
end

function BookMath.total(index: any): (number, number)
	local found, total = 0, 0
	for _, zoneId in Zones.ORDER do
		local zoneFound, zoneTotal = BookMath.zoneProgress(index, zoneId)
		found += zoneFound
		total += zoneTotal
	end
	return found, total
end

function BookMath.mutationPossible(zoneId: string, mutationId: string): boolean
	return not Mutations.defs[mutationId].deepOnly or Zones.defs[zoneId].deep
end

-- Different species and mutation pairs found, out of every pair that can exist.
function BookMath.mutationTotal(index: any): (number, number)
	local found, total = 0, 0
	for _, zoneId in Zones.ORDER do
		for _, speciesId in Species.byZone[zoneId] do
			local entry = BookMath.entry(index, speciesId)
			for _, mutationId in Mutations.ORDER do
				if BookMath.mutationPossible(zoneId, mutationId) then
					total += 1
					if entry and tableOr(entry.m)[mutationId] then
						found += 1
					end
				end
			end
		end
	end
	return found, total
end

-- The first unknown species of a zone, easiest rarity first. With a world state, one that can bite right
-- now wins over one that has to wait for its moment.
function BookMath.nextMissing(index: any, zoneId: string, state: any?): string?
	local waiting
	for _, speciesId in Species.byZone[zoneId] do
		if not BookMath.entry(index, speciesId) then
			local when = Species.defs[speciesId].when
			if not state or not when or state[when] then
				return speciesId
			end
			waiting = waiting or speciesId
		end
	end
	return waiting
end

-- "claimed", "claimable" or "incomplete"
function BookMath.pageState(data: any, zoneId: string): string
	local profile = tableOr(data)
	if tableOr(profile.pages)[zoneId] then
		return "claimed"
	end
	local found, total = BookMath.zoneProgress(profile.index, zoneId)
	return if found >= total then "claimable" else "incomplete"
end

function BookMath.unlocked(data: any, zoneId: string): boolean
	return Zones.defs[zoneId].index == 1 or tableOr(tableOr(data).zones)[zoneId] == true
end

-- What it takes to open a locked zone, or nil when it is open. commas formats the price.
function BookMath.requirement(data: any, zoneId: string, commas: (number) -> string): string?
	if BookMath.unlocked(data, zoneId) then
		return nil
	end
	local zone = Zones.defs[zoneId]
	local previous = Zones.defs[Zones.ORDER[zone.index - 1]].name
	return `Locked: needs {previous}, fisher level {zone.level}, a boat and {commas(zone.cost)} coins.`
end

-- Coins for the lightest and the heaviest fish of a species, without mutation.
function BookMath.valueRange(speciesId: string, multiplier: number?): (number, number)
	local def = Species.defs[speciesId]
	local times = multiplier or 1
	return FishMath.value({ u = 0, s = speciesId, w = def.min }) * times,
		FishMath.value({ u = 0, s = speciesId, w = def.max }) * times
end

-- 0.003 -> 333, as in "1 in 333"
function BookMath.oneIn(chance: number): number
	return math.floor(1 / chance + 0.5)
end

function BookMath.whenText(when: string?): string
	return if when then WHEN_TEXT[when] or "" else "Bites at any time"
end

function BookMath.whenShort(when: string?): string?
	return if when then WHEN_SHORT[when] else nil
end

return BookMath
