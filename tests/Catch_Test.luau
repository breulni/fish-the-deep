-- What bites, how it is stored and what it sells for.
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local logic = game:GetService("ServerScriptService").Server.logic
	local CatchRoll = require(logic.CatchRoll)
	local Collection = require(logic.Collection)
	local FishMath = require(Shared.FishMath)
	local PlayerData = require(logic.PlayerData)
	local Species = require(Shared.config.Species)
	local Zones = require(Shared.config.Zones)
	local expect = t.expect
	local CALM = { night = false, rain = false, fullMoon = false }

	local function generator(seed)
		return function()
			seed = seed * 48271 % 2147483647
			return seed / 2147483647
		end
	end

	t.test("rolled rarities follow the published odds", function()
		local random, counts, total = generator(11), {}, 200000
		for _ = 1, total do
			local id = CatchRoll.rarity("SunnyShallows", 0, random)
			counts[id] = (counts[id] or 0) + 1
		end
		for id, percent in FishMath.odds("SunnyShallows", 0) do
			local got = (counts[id] or 0) / total * 100
			expect.near(got, percent, 0.05 + percent * 0.06)
		end
	end)

	t.test("mutation chances follow the published chances", function()
		local random, counts, total = generator(5), {}, 400000
		for _ = 1, total do
			local id = CatchRoll.mutation("CrystalAbyss", 3, random) or "none"
			counts[id] = (counts[id] or 0) + 1
		end
		for id, chance in FishMath.mutationChances("CrystalAbyss", 3) do
			expect.near((counts[id] or 0) / total, chance, chance * 0.25)
		end
	end)

	t.test("special fish only bite at their moment", function()
		local random = generator(3)
		local seen = {}
		for _ = 1, 3000 do
			local fish = CatchRoll.roll("SunnyShallows", "Wooden", "Worm", CALM, random)
			expect.falsy(Species.defs[fish.s].when)
			expect.equal(Species.defs[fish.s].zone, "SunnyShallows")
		end
		for _ = 1, 3000 do
			seen[CatchRoll.roll(
				"SunnyShallows",
				"Wooden",
				"Worm",
				{ night = true, rain = true, fullMoon = true },
				random
			).s] =
				true
		end
		expect.truthy(seen.DuskDarter and seen.RainRibbon)
	end)

	t.test("weights stay inside the species and the rod", function()
		local random = generator(9)
		for id, def in Species.defs do
			for _ = 1, 40 do
				local weight = CatchRoll.weight(id, "Wooden", random)
				expect.truthy(weight >= def.min and weight <= def.max)
				expect.truthy(weight <= math.max(12, def.min + (def.max - def.min) * 0.16))
			end
		end
	end)

	t.test("event and bait luck add up", function()
		local state =
			{ night = true, rain = false, fullMoon = true, eventId = "GiantShadow", eventZone = "CoralReef" }
		local luck = CatchRoll.boosts("CoralReef", "Lucky", state)
		expect.equal(luck, 50 + 75 + 15)
		expect.equal((CatchRoll.boosts("KelpForest", "Worm", state)), 15)
	end)

	t.test("first catch fills the book, a heavier one sets a record", function()
		local data = PlayerData.template()
		local first = Collection.add(data, { s = "MintFin", w = 1 })
		expect.truthy(first.isNew and not first.record)
		local second = Collection.add(data, { s = "MintFin", w = 2, m = "Golden" })
		expect.truthy(second.record and second.newMutation and not second.isNew)
		expect.equal(data.index.MintFin.n, 2)
		expect.equal(data.index.MintFin.w, 2)
		expect.truthy(first.xp > second.xp)
	end)

	t.test("bulk sale keeps treasures, exact sale takes only what you own", function()
		local data = PlayerData.template()
		Collection.add(data, { s = "MintFin", w = 1 })
		Collection.add(data, { s = "MintFin", w = 1, m = "Golden" })
		Collection.add(data, { s = "OldCaptainCarp", w = 10 })
		local count, coins = Collection.sell(data, "unkept")
		expect.equal(count, 1)
		expect.equal(data.coins, 100 + coins)
		expect.equal(#data.fish, 2)
		expect.equal((Collection.sell(data, nil, { 999, "2", {}, 0 / 0 })), 0)
		local id = data.fish[1].u
		expect.equal((Collection.sell(data, nil, { id, id, id })), 1) -- the same fish three times pays once
		expect.equal((Collection.sell(data, nil, { id })), 0)
	end)

	t.test("a page pays once and only when complete", function()
		local data = PlayerData.template()
		expect.falsy(Collection.claimPage(data, "SunnyShallows"))
		for _, id in Species.byZone.SunnyShallows do
			Collection.add(data, { s = id, w = Species.defs[id].min })
		end
		local coins = data.coins
		expect.truthy(Collection.claimPage(data, "SunnyShallows"))
		expect.equal(data.coins, coins + Zones.defs.SunnyShallows.pageReward)
		expect.equal(data.title, "Sunny Angler")
		expect.falsy(Collection.claimPage(data, "SunnyShallows"))
		expect.falsy(Collection.claimPage(data, {}))
		expect.falsy(Collection.claimPage(data, "Nowhere"))
	end)
end
