-- Plays the whole progression like a sensible player and prints when milestones are reached.
-- lune run tools/balance [players]. Times are fishing time; walking and menus are a fixed cost per sale.
local process = require("@lune/process")
local env = require("./loader").new(".")
local CatchRoll = env.require(env.Server.logic.CatchRoll)
local Collection = env.require(env.Server.logic.Collection)
local FishMath = env.require(env.Shared.FishMath)
local Gear = env.require(env.Shared.config.Gear)
local PlayerData = env.require(env.Server.logic.PlayerData)
local Rarity = env.require(env.Shared.config.Rarity)
local ReelSim = env.require(env.Shared.ReelSim)
local Species = env.require(env.Shared.config.Species)
local Store = env.require(env.Server.logic.Store)
local Zones = env.require(env.Shared.config.Zones)

local Quests = env.require(env.Server.logic.Quests)

local function random(seed)
	return function()
		seed = seed * 48271 % 2147483647
		return seed / 2147483647
	end
end

local fights = {}
-- Win chance and duration of a fight, measured once per combination with an average reaction time.
local function fight(rarityId, zoneIndex, rodId)
	local key = rarityId .. zoneIndex .. rodId
	if not fights[key] then
		local params = ReelSim.params(Rarity.defs[rarityId].fight, zoneIndex, Gear.rods[rodId].bar)
		local wins, seconds = 0, 0
		for seed = 1, 60 do
			local sim, holding, history = ReelSim.new(params, seed * 7919), false, {}
			while not sim.outcome do
				table.insert(history, sim.fish - sim.bar - sim.barVelocity * 0.22)
				local seen = history[#history - 14] or 0
				if seen > 0.035 then
					holding = true
				elseif seen < -0.035 then
					holding = false
				end
				ReelSim.step(sim, holding)
			end
			wins += if sim.outcome == "won" then 1 else 0
			seconds += sim.step / 60
		end
		fights[key] = { win = wins / 60, seconds = seconds / 60 }
	end
	return fights[key]
end

local function play(seed, hours)
	local roll, data, time, log = random(seed), PlayerData.template(), 0, {}
	local function mark(name)
		log[name] = log[name] or time
	end
	local zoneId = "SunnyShallows"
	Quests.ensure(data, roll)
	local function claimAll()
		while Quests.claim(data, "story", roll) do
			time += 2
		end
		for slot = 1, 3 do
			if Quests.claim(data, slot, roll) then
				time += 2
			end
		end
	end
	local nextSale = 0
	while time < hours * 3600 do
		local state = { night = roll() < 0.4, rain = roll() < 0.2, fullMoon = false }
		time += CatchRoll.biteTime(data.rod, "Worm", zoneId, state, roll) + 0.9 + 3
		local rolled = CatchRoll.roll(zoneId, data.rod, "Worm", state, roll)
		local result = fight(Species.defs[rolled.s].rarity, Zones.defs[zoneId].index, data.rod)
		time += result.seconds
		if roll() < result.win then
			local added = Collection.add(data, rolled)
			Quests.onCatch(data, added.fish, zoneId)
			claimAll()
			mark("first fish")
			if added.level then
				for _, level in { 5, 12, 22, 35 } do
					if data.level >= level then
						mark("level " .. level)
					end
				end
			end
		end
		local value = 0
		for _, fish in data.fish do
			value += FishMath.value(fish)
		end
		if
			Collection.isFull(data)
			or (#data.fish >= (if data.stats.sold == 0 then 3 else 8) and time >= nextSale)
		then
			for _, fish in data.fish do
				fish.k = nil
			end
			local sold, paid = Collection.sell(data, "unkept")
			Quests.onSell(data, sold, paid)
			claimAll()
			time += 15
			nextSale = time + (if data.rods.Coral then 150 else 60)
			mark("first sale")
			local boatNeeded = next(data.boats) == nil and data.level >= 4 and data.rods.Coral
			-- What a sensible player does: rod first, boat when the level is near, then the next zone.
			for index, id in Gear.RODS do
				local target = Zones.ORDER[math.min(index - 1, 5)]
				if not data.rods[id] and (index == 2 or data.zones[target]) and not boatNeeded then
					if Store.buyRod(data, id) then
						mark("rod " .. id)
					end
					break
				end
			end
			if boatNeeded and Store.buyBoat(data, "Skiff") then
				mark("boat")
			end
			local nextBag = Gear.bags[data.bag + 1]
			if nextBag and data.coins > nextBag.price * 3 then
				Store.buyBag(data, data.bag + 1)
			end
			for _, id in Zones.ORDER do
				if not data.zones[id] and Store.unlockZone(data, id) then
					zoneId = id
					mark("zone " .. id)
				end
			end
		end
	end
	local found = 0
	for _ in data.index do
		found += 1
	end
	return log, data, found
end

local count = tonumber(process.args[1]) or 30
local all, totals = {}, { found = 0, catches = 0, level = 0, coins = 0 }
local HOURS = 10
for seed = 1, count do
	local log, data, found = play(seed * 104729, HOURS)
	totals.found += found
	totals.catches += data.stats.catches
	totals.level += data.level
	totals.coins += data.stats.earned
	for name, at in log do
		all[name] = all[name] or {}
		table.insert(all[name], at)
	end
end
local rows = {}
for name, times in all do
	table.sort(times)
	table.insert(rows, {
		name = name,
		median = times[math.ceil(#times / 2)],
		slow = times[math.ceil(#times * 0.9)],
		share = #times / count,
	})
end
table.sort(rows, function(a, b)
	return a.median < b.median
end)
print("with quests; without daily gifts, events or bait")
for _, row in rows do
	print(
		string.format(
			"%-22s median %6.1f min   slow %6.1f min   reached by %3d%%",
			row.name,
			row.median / 60,
			row.slow / 60,
			row.share * 100
		)
	)
end
print(
	string.format(
		"after %d hours: level %d, %d species, %d catches, %d coins earned",
		HOURS,
		totals.level / count,
		totals.found / count,
		totals.catches / count,
		totals.coins / count
	)
)
