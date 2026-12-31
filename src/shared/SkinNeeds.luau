-- What a skin asks for that is earned by playing. Pure; the server decides with it and the client shows it.
local config = script.Parent.config
local BookMath = require(script.Parent.BookMath)
local Monsters = require(config.Monsters)
local Mutations = require(config.Mutations)
local Zones = require(config.Zones)

local SkinNeeds = {}

local function sub(data: any, key: string): any
	local value = if type(data) == "table" then data[key] else nil
	return if type(value) == "table" then value else {}
end

local function number(value: any): number
	return if type(value) == "number" and value == value then value else 0
end

local HAVE = {
	catches = function(data)
		return number(sub(data, "stats").catches)
	end,
	heaviest = function(data)
		return number(sub(data, "stats").heaviest)
	end,
	level = function(data)
		return number(data.level)
	end,
	-- Every daily gift counts, also with days in between.
	gifts = function(data)
		return number(sub(data, "daily").streak)
	end,
	species = function(data)
		return (BookMath.total(sub(data, "index")))
	end,
	-- Different species with this mutation.
	mutation = function(data, of)
		local count = 0
		for _, entry in sub(data, "index") do
			if type(entry) == "table" and type(entry.m) == "table" and entry.m[of] then
				count += 1
			end
		end
		return count
	end,
	monster = function(data, of)
		local entry = sub(sub(data, "monsters"), "wins")[of]
		return if type(entry) == "table" then number(entry.n) else 0
	end,
	monsters = function(data)
		local count, wins = 0, sub(sub(data, "monsters"), "wins")
		for _, id in Monsters.ORDER do
			count += if wins[id] then 1 else 0
		end
		return count
	end,
	page = function(data, of)
		return if sub(data, "pages")[of] then 1 else 0
	end,
} :: { [string]: (any, string) -> number }

-- How far this player is, never more than need.n.
function SkinNeeds.have(data: any, need: any): number
	return math.clamp(math.floor(HAVE[need.kind](data, need.of)), 0, need.n)
end

function SkinNeeds.met(data: any, need: any): boolean
	return SkinNeeds.have(data, need) >= need.n
end

function SkinNeeds.text(need: any): string
	local n, kind = need.n, need.kind
	if kind == "catches" then
		return `Catch {n} fish.`
	elseif kind == "heaviest" then
		return `Catch a fish of {n} kg or more.`
	elseif kind == "level" then
		return `Reach fisher level {n}.`
	elseif kind == "gifts" then
		return `Collect {n} daily gifts.`
	elseif kind == "species" then
		return `Find {n} different fish.`
	elseif kind == "mutation" then
		local name = Mutations.defs[need.of].name
		return if n == 1 then `Catch a fish with the {name} mutation.` else `Find {n} different {name} fish.`
	elseif kind == "monster" then
		local name = Monsters.defs[need.of].name
		return if n == 1 then `Beat {name}.` else `Beat {name} {n} times.`
	elseif kind == "monsters" then
		return if n == #Monsters.ORDER then "Beat every sea monster." else `Beat {n} different sea monsters.`
	end
	return `Collect the page reward of {Zones.defs[need.of].name}.`
end

return SkinNeeds
