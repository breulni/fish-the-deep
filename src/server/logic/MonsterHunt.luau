-- When a sea monster takes the line and what beating it pays. Pure: chance comes in as a function returning 0..1.
local Shared = game:GetService("ReplicatedStorage").Shared
local Gear = require(Shared.config.Gear)
local Monsters = require(Shared.config.Monsters)
local MonsterSim = require(Shared.MonsterSim)
local PlayerData = require(script.Parent.PlayerData)
local Zones = require(Shared.config.Zones)

local MonsterHunt = {}

local COINS_MIN, COINS_MAX = 350, 550 -- times the value of the zone: about a small epic fish
local XP = 100

-- Counts this bite and says whether it is a monster. Bait and purchases have no influence.
function MonsterHunt.bites(data, random: () -> number): boolean
	local hunt = data.monsters
	local comes
	if hunt.met == 0 then
		comes = data.stats.catches >= Monsters.FIRST_AT
	else
		hunt.since += 1
		comes = hunt.since >= Monsters.LATEST or (hunt.since > Monsters.QUIET and random() < Monsters.CHANCE)
	end
	if comes then
		hunt.met += 1
		hunt.since = 0
	end
	return comes
end

-- Gentle until the player has beaten one.
function MonsterHunt.params(data, monsterId: string): MonsterSim.Params
	local rank = table.find(Gear.RODS, data.rod) or 1
	return MonsterSim.params(Monsters.defs[monsterId], rank, next(data.monsters.wins) == nil)
end

-- Returns what the trophy card shows: { monster, weight, coins, xp, record, first, title?, bait?, level? }.
function MonsterHunt.win(data, monsterId: string, random: () -> number)
	local def = Monsters.defs[monsterId]
	local zone = Zones.defs[def.zone]
	local size = random() ^ 1.5
	local weight = math.floor(def.min + (def.max - def.min) * size + 0.5)
	local coins = math.floor((COINS_MIN + (COINS_MAX - COINS_MIN) * size) * zone.value + 0.5)
	local xp = math.floor(XP * zone.xp + 0.5)

	local entry = data.monsters.wins[monsterId]
	local first = entry == nil
	if not entry then
		entry = { n = 0, w = 0 }
		data.monsters.wins[monsterId] = entry
	end
	local result: any = {
		monster = monsterId,
		weight = weight,
		coins = coins,
		xp = xp,
		first = first,
		record = not first and weight > entry.w,
	}
	entry.n += 1
	entry.w = math.max(entry.w, weight)
	if first then
		data.titles[def.title] = true
		result.title = def.title
		result.bait = Monsters.FIRST_WIN_BAIT
		PlayerData.addBait(data, "Radiant", Monsters.FIRST_WIN_BAIT)
	end
	PlayerData.addCoins(data, coins)
	result.level = PlayerData.addXp(data, xp)
	return result
end

return MonsterHunt
