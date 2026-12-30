-- Buying, equipping and unlocking with coins.
return function(t)
	local logic = game:GetService("ServerScriptService").Server.logic
	local PlayerData = require(logic.PlayerData)
	local Store = require(logic.Store)
	local expect = t.expect

	t.test("a rod costs its price once and is equipped", function()
		local data = PlayerData.template()
		expect.falsy(Store.buyRod(data, "Coral"))
		data.coins = 600
		expect.truthy(Store.buyRod(data, "Coral"))
		expect.equal(data.coins, 350)
		expect.equal(data.rod, "Coral")
		expect.falsy(Store.buyRod(data, "Coral"))
		expect.equal(data.coins, 350)
	end)

	t.test("bags go up one size at a time and a double tap buys one", function()
		local data = PlayerData.template()
		data.coins = 1e6
		expect.falsy(Store.buyBag(data, 3))
		expect.truthy(Store.buyBag(data, 2))
		expect.falsy(Store.buyBag(data, 2))
		expect.falsy(Store.buyBag(data, 7))
		expect.falsy(Store.buyBag(data, 0 / 0))
		expect.equal(data.bag, 2)
	end)

	t.test("bait: Radiant is never for sale", function()
		local data = PlayerData.template()
		data.coins = 1e6
		expect.falsy(Store.buyBait(data, "Radiant"))
		expect.falsy(Store.buyBait(data, "Worm"))
		expect.truthy(Store.buyBait(data, "Lucky"))
		expect.equal(data.baits.Lucky, 6)
	end)

	t.test("only owned things can be equipped", function()
		local data = PlayerData.template()
		for _, bad in
			{
				{ "rod", "AbyssCrown" },
				{ "bait", "Radiant" },
				{ "boat", "Skiff" },
				{ "title", "Abyss Diver" },
				{ "rod", {} },
				{ {}, {} },
			}
		do
			expect.falsy(Store.equip(data, bad[1], bad[2]))
		end
		expect.truthy(Store.equip(data, "bait", "Lucky"))
		expect.truthy(Store.equip(data, "bait", "Worm"))
	end)

	t.test("zones need order, level, boat and coins", function()
		local data = PlayerData.template()
		data.coins = 1e7
		expect.falsy(Store.unlockZone(data, "CoralReef")) -- level
		data.level = 60
		expect.falsy(Store.unlockZone(data, "KelpForest")) -- order
		expect.falsy(Store.unlockZone(data, "CoralReef")) -- boat
		Store.buyBoat(data, "Skiff")
		expect.truthy(Store.unlockZone(data, "CoralReef"))
		expect.falsy(Store.unlockZone(data, "CoralReef"))
		data.coins = 11999
		expect.falsy(Store.unlockZone(data, "KelpForest"))
		expect.equal(data.coins, 11999)
		expect.falsy(Store.unlockZone(data, {}))
	end)

	t.test("a damaged save is repaired", function()
		local data = PlayerData.template()
		data.fish = {
			{ u = 1, s = "Removed", w = 1 },
			{ u = 2, s = "MintFin", w = 1 },
			{ u = 3, s = "MintFin", w = 0 / 0 },
		}
		data.rod, data.bait, data.boat, data.coins = "Gone", "Gone", "Gone", -5
		data.index.Removed = { n = 1, w = 1, m = {} }
		PlayerData.sanitize(data)
		expect.equal(#data.fish, 1)
		expect.equal(data.rod, "Wooden")
		expect.equal(data.bait, "Worm")
		expect.equal(data.boat, "")
		expect.equal(data.coins, 0)
		expect.falsy(data.index.Removed)
	end)

	t.test("levels carry over the rest and stop at the maximum", function()
		local Levels = require(game:GetService("ReplicatedStorage").Shared.Levels)
		local level, xp = Levels.add(1, 0, Levels.need(1) + 3)
		expect.equal(level, 2)
		expect.equal(xp, 3)
		expect.equal((Levels.add(1, 0, 1e9)), Levels.MAX)
	end)
end
