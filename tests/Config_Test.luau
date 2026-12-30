-- The data has to keep the promises from GAME.md.
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local FishMath = require(Shared.FishMath)
	local Gear = require(Shared.config.Gear)
	local Mutations = require(Shared.config.Mutations)
	local Rarity = require(Shared.config.Rarity)
	local Species = require(Shared.config.Species)
	local Zones = require(Shared.config.Zones)
	local expect = t.expect

	t.test("60 species, 12 per zone, unique names", function()
		local names, total = {}, 0
		for _, zoneId in Zones.ORDER do
			expect.equal(#Species.byZone[zoneId], 12)
			for _, id in Species.byZone[zoneId] do
				local def = Species.defs[id]
				expect.falsy(names[def.name])
				names[def.name] = true
				total += 1
				expect.truthy(def.min > 0 and def.max > def.min)
				expect.truthy(Rarity.defs[def.rarity])
			end
		end
		expect.equal(total, 60)
	end)

	t.test("every rarity in every zone has a species without a condition", function()
		for _, zoneId in Zones.ORDER do
			for _, rarityId in Rarity.ORDER do
				local free = false
				for _, id in Species.byZone[zoneId] do
					local def = Species.defs[id]
					free = free or (def.rarity == rarityId and def.when == nil)
				end
				expect.truthy(free)
			end
		end
	end)

	t.test("odds add up to 100 with and without luck, and luck only helps rare and better", function()
		for _, zoneId in Zones.ORDER do
			for _, luck in { 0, 50, 100, 190, 1e6 } do
				local sum = 0
				for _, percent in FishMath.odds(zoneId, luck) do
					expect.truthy(percent > 0)
					sum += percent
				end
				expect.near(sum, 100, 1e-6)
			end
			expect.truthy(FishMath.odds(zoneId, 50).rare > FishMath.odds(zoneId, 0).rare)
			expect.truthy(FishMath.odds(zoneId, 50).common < FishMath.odds(zoneId, 0).common)
		end
	end)

	t.test("Sunny Shallows odds and prices match the design", function()
		local odds = FishMath.odds("SunnyShallows", 0)
		expect.near(odds.common, 62, 1e-9)
		expect.near(odds.secret, 0.05, 1e-9)
		local prices = {}
		for _, id in Gear.RODS do
			table.insert(prices, Gear.rods[id].price)
		end
		expect.deepEqual(prices, { 0, 250, 1200, 6000, 30000, 150000 })
		expect.equal(Zones.defs.CrystalAbyss.cost, 300000)
		expect.equal(Zones.defs.CrystalAbyss.level, 35)
	end)

	t.test("Abyssal only exists in the two deepest zones", function()
		expect.falsy(FishMath.mutationChances("KelpForest").Abyssal)
		expect.near(FishMath.mutationChances("CrystalAbyss").Abyssal, 1 / 5000, 1e-12)
		expect.near(Mutations.defs.Albino.chance + Mutations.defs.Golden.chance, 1 / 200, 1e-12)
	end)

	t.test("value grows with weight, zone and mutation", function()
		local light = { u = 1, s = "PebbleMinnow", w = 0.1 }
		local heavy = { u = 2, s = "PebbleMinnow", w = 0.6 }
		expect.equal(FishMath.value(light), 5)
		expect.equal(FishMath.value(heavy), 15)
		heavy.m = "Crystal"
		expect.equal(FishMath.value(heavy), 150)
		expect.equal(FishMath.value({ u = 3, s = "CoralChip", w = 2 }), 30)
	end)

	t.test("zones are found by position", function()
		expect.equal(Zones.at(Vector3.new(0, 3, 0)), "SunnyShallows")
		expect.equal(Zones.at(Vector3.new(100, 3, -760)), "CoralReef")
		expect.falsy(Zones.at(Vector3.new(0, 3, 900)))
		expect.falsy(Zones.at(Vector3.new(600, 3, 0)))
		local zoneId, surface, deep = Zones.at(Zones.deepCenter("CrystalAbyss"))
		expect.equal(zoneId, "CrystalAbyss")
		expect.equal(surface, Zones.DEEP_Y)
		expect.equal(deep, true)
		expect.falsy(Zones.at(Zones.deepCenter("CoralReef")))
	end)

	t.test("nothing that is only sold for Robux is stronger than what is free", function()
		expect.truthy(Gear.baits.Lucky.price) -- also sold for coins
		expect.truthy(Gear.baits.Radiant.luck > Gear.baits.Lucky.luck)
		expect.falsy(Gear.baits.Radiant.price)
	end)
end
