-- Story quests and hunts.
return function(t)
	local shared = game:GetService("ReplicatedStorage").Shared
	local logic = game:GetService("ServerScriptService").Server.logic
	local Config = require(shared.config.Quests)
	local FishMath = require(shared.FishMath)
	local Gear = require(shared.config.Gear)
	local PlayerData = require(logic.PlayerData)
	local Quests = require(logic.Quests)
	local Species = require(shared.config.Species)
	local Zones = require(shared.config.Zones)
	local expect = t.expect

	local function rng(seed)
		local state = seed
		return function()
			state = (state * 16807) % 2147483647
			return state / 2147483647
		end
	end

	local function fresh(seed)
		local data = PlayerData.template()
		Quests.ensure(data, rng(seed or 1))
		return data
	end

	local function fish(speciesId, w, m)
		local def = Species.defs[speciesId]
		return { u = 1, s = speciesId, w = w or def.min, m = m }
	end

	-- A catch that satisfies the hunt.
	local function solve(data, hunt)
		if hunt.kind == "sell" then
			Quests.onSell(data, 1, hunt.goal)
			return
		end
		for _ = 1, hunt.goal do
			local zoneId = hunt.zone or "SunnyShallows"
			local speciesId = hunt.species
			if not speciesId then
				for _, id in Species.byZone[zoneId] do
					if not hunt.rarity or Species.defs[id].rarity == hunt.rarity then
						speciesId = id
						break
					end
				end
			end
			local w = if hunt.weight then hunt.weight + 0.01 else nil
			Quests.onCatch(
				data,
				fish(speciesId, w, if hunt.kind == "mutation" then "Golden" else nil),
				zoneId
			)
		end
	end

	t.test("the story has about 25 quests with positive goals and rewards", function()
		expect.truthy(#Config.story >= 24)
		for _, quest in Config.story do
			expect.truthy(quest.goal >= 1 and quest.reward.coins > 0 and #quest.text > 0)
		end
	end)

	t.test("the first rewards and a few cheap fish pay for the Coral Rod", function()
		local coins = PlayerData.template().coins
		for index = 1, 3 do
			coins += Config.story[index].reward.coins
		end
		coins += 3 * 5
		expect.equal(Config.story[4].rod, "Coral")
		expect.truthy(coins >= Gear.rods.Coral.price)
	end)

	t.test("story progress, claim once, then the next quest", function()
		local data = fresh()
		expect.falsy(Quests.claim(data, "story", rng(1)))
		Quests.onCatch(data, fish("PebbleMinnow"), "SunnyShallows")
		local view = Quests.view(data)
		expect.truthy(view.story.done)
		local coins = data.coins
		expect.truthy(Quests.claim(data, "story", rng(1)))
		expect.equal(data.coins, coins + Config.story[1].reward.coins)
		expect.falsy(Quests.claim(data, "story", rng(1)))
		expect.equal(data.quests.story, 2)
		expect.equal(Quests.view(data).story.progress, 0)
	end)

	t.test("owned things count when the quest starts later", function()
		local data = fresh()
		data.quests.story = 4
		data.rods.Coral = true
		expect.truthy(Quests.view(data).story.done)
		expect.truthy(Quests.claim(data, "story", rng(1)))
		for index, quest in Config.story do
			if quest.kind == "zone" then
				data.quests.story = index
				data.zones[quest.zone] = true
				expect.truthy(Quests.view(data).story.done)
			elseif quest.kind == "level" then
				data.quests.story = index
				data.level = quest.goal
				expect.truthy(Quests.view(data).story.done)
			end
		end
		data.quests.story = #Config.story
		expect.falsy(Quests.view(data).story.done)
		data.pages.SunnyShallows = true
		expect.truthy(Quests.view(data).story.done)
		expect.truthy(Quests.claim(data, "story", rng(1)))
		expect.equal(Quests.view(data).story, nil)
		expect.falsy(Quests.claim(data, "story", rng(1)))
	end)

	t.test("rarity and zone story quests only count matching catches; sell counts fish", function()
		local data = fresh()
		data.quests.story = 7 -- uncommon or better
		Quests.onCatch(data, fish("PebbleMinnow"), "SunnyShallows")
		expect.equal(data.quests.progress, 0)
		Quests.onCatch(data, fish("MintFin"), "SunnyShallows")
		expect.equal(data.quests.progress, 1)
		data.quests.story, data.quests.progress = 14, 0 -- Coral Reef
		Quests.onCatch(data, fish("PebbleMinnow"), "SunnyShallows")
		expect.equal(data.quests.progress, 0)
		data.quests.story, data.quests.progress = 3, 0
		Quests.onSell(data, 2, 999)
		expect.equal(data.quests.progress, 2)
		Quests.onSell(data, 50, 999)
		expect.equal(data.quests.progress, 3)
		data.quests.story, data.quests.progress = 9, 0 -- earn
		Quests.onSell(data, 1, 150)
		expect.equal(data.quests.progress, 150)
	end)

	t.test("forged slots are refused", function()
		local data = fresh()
		for _, bad in { 0, 4, -1, 1.5, 0 / 0, math.huge, "1", "Story", {}, true } do
			expect.falsy(Quests.claim(data, bad, rng(1)))
		end
		expect.falsy(Quests.claim(data, nil, rng(1)))
		expect.falsy(Quests.claim(data, 1, rng(1)))
	end)

	t.test("three different hunts, the same for the same random numbers", function()
		local first, second = fresh(7), fresh(7)
		expect.deepEqual(first.quests.hunts, second.quests.hunts)
		local kinds = {}
		for slot = 1, 3 do
			local hunt = first.quests.hunts[slot]
			expect.falsy(kinds[hunt.kind])
			kinds[hunt.kind] = true
		end
		expect.falsy(Quests.ensure(first, rng(9)))
	end)

	t.test("a claimed hunt pays once and becomes a different one", function()
		for seed = 1, 60 do
			local data = fresh(seed)
			data.stats.catches = seed * 2
			local random = rng(seed + 100)
			for round = 1, 6 do
				local slot = (round % 3) + 1
				local old = Quests.view(data).hunts[slot]
				solve(data, data.quests.hunts[slot])
				expect.truthy(Quests.view(data).hunts[slot].done)
				local coins = data.coins
				local ok, result = Quests.claim(data, slot, random)
				expect.truthy(ok)
				expect.truthy(result.reward.coins > 0)
				expect.equal(data.coins, coins + result.reward.coins)
				local new = Quests.view(data).hunts[slot]
				expect.truthy(new.id ~= old.id and new.text ~= old.text)
				expect.falsy(Quests.claim(data, slot, random))
			end
		end
	end)

	t.test("hunts only ask for things in unlocked water that can be done", function()
		for seed = 1, 300 do
			local data = PlayerData.template()
			data.stats.catches = 100
			local zones = 1 + seed % 5
			for index = 1, zones do
				data.zones[Zones.ORDER[index]] = true
			end
			if seed % 2 == 0 then
				data.rods.AbyssCrown = true
			end
			Quests.ensure(data, rng(seed))
			for _, hunt in data.quests.hunts do
				expect.truthy(hunt.zone == nil or data.zones[hunt.zone])
				if hunt.species then
					local def = Species.defs[hunt.species]
					expect.truthy(data.zones[def.zone])
					expect.truthy(def.rarity ~= "legendary" and def.rarity ~= "secret")
				end
				if hunt.weight then
					local max = if data.rods.AbyssCrown then Gear.rods.AbyssCrown.maxWeight else 12
					local best = 0
					for index = 1, zones do
						best = math.max(best, Quests.heavyChance(Zones.ORDER[index], max, hunt.weight))
					end
					expect.truthy(best >= 0.15)
				end
			end
		end
	end)

	t.test("missing species hunts skip what is in the book", function()
		for seed = 1, 100 do
			local data = PlayerData.template()
			for _, id in Species.byZone.SunnyShallows do
				data.index[id] = { n = 1, w = 1, m = {} }
			end
			data.index.MintFin = nil
			Quests.ensure(data, rng(seed))
			for _, hunt in data.quests.hunts do
				if hunt.species then
					expect.equal(hunt.species, "MintFin")
				end
			end
		end
	end)

	t.test("rewards grow with the best zone", function()
		local low, high = 0, 0
		for seed = 1, 30 do
			local a = fresh(seed)
			local b = PlayerData.template()
			for _, zoneId in Zones.ORDER do
				b.zones[zoneId] = true
			end
			Quests.ensure(b, rng(seed))
			for slot = 1, 3 do
				low += a.quests.hunts[slot].coins
				high += b.quests.hunts[slot].coins
			end
		end
		expect.truthy(high > low * 10)
		expect.truthy(low / 90 < FishMath.value(fish("MintFin", 2)) * 30)
	end)

	t.test("broken hunts are replaced", function()
		local data = fresh()
		data.quests.hunts[2] = { kind = "rarity", zone = "Gone", goal = 1, progress = 0, coins = 1 }
		data.quests.hunts[3] = "junk"
		expect.truthy(Quests.ensure(data, rng(3)))
		local view = Quests.view(data)
		for slot = 1, 3 do
			expect.truthy(view.hunts[slot].text)
		end
	end)

	t.test("a hunt can be swapped, but not again right away and never when done", function()
		local data = fresh(5)
		local first, coins = data.quests.hunts[2], data.coins
		expect.truthy(Quests.swap(data, 2, 1e9, rng(9)))
		expect.truthy(data.quests.hunts[2] ~= first and data.quests.hunts[2].id ~= first.id)
		expect.equal(data.quests.hunts[2].progress, 0)
		expect.falsy(Quests.swap(data, 1, 1e9 + 10, rng(9)))
		expect.truthy(Quests.swap(data, 1, 1e9 + Config.SWAP_SECONDS, rng(9)))
		solve(data, data.quests.hunts[3])
		expect.falsy(Quests.swap(data, 3, 2e9, rng(9)))
		expect.equal(data.coins, coins)
		for _, slot in { 0 / 0, "story", 4, -1, {} } do
			expect.falsy(Quests.swap(data, slot, 3e9, rng(9)))
		end
	end)
end
