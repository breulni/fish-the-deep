-- Premium shop: receipts, passes, skins, coin prices and the promise that nothing is pay to win.
return function(t)
	local logic = game:GetService("ServerScriptService").Server.logic
	local Shared = game:GetService("ReplicatedStorage").Shared
	local Gear = require(Shared.config.Gear)
	local PlayerData = require(logic.PlayerData)
	local Products = require(Shared.config.Products)
	local Purchases = require(logic.Purchases)
	local Skins = require(Shared.config.Skins)
	local Wardrobe = require(game:GetService("ServerScriptService").Server.logic.Wardrobe)
	local Zones = require(Shared.config.Zones)
	local expect = t.expect

	local NAN = 0 / 0
	local FORGED = { NAN, 0, -1, 1e300, true, {}, { key = "Vip" }, "", "vip", "Nope", "__index", "coins" }

	local function setup(coins: number?)
		local data = PlayerData.template()
		data.coins = coins or data.coins
		return data, { doubleSell = false, vip = false, randomItemsRestricted = false }
	end

	-- Gives products an id for one test, like the owner will do.
	local function withIds(ids, fn)
		local before = {}
		for key, id in ids do
			before[key] = Products.defs[key].id
			Products.defs[key].id = id
		end
		local ok, err = pcall(fn)
		for key, id in before do
			Products.defs[key].id = id
		end
		if not ok then
			error(err, 0)
		end
	end

	t.test("the product list is complete and consistent", function()
		local seen, total = {}, 0
		for _, key in Products.ORDER do
			local def = Products.defs[key]
			expect.falsy(seen[key])
			seen[key] = true
			expect.truthy(def.robux > 0)
			expect.truthy(def.kind == "product" and def.grant or def.kind == "pass" and def.flag)
			-- A new way to change odds has to be marked, or restricted players would be able to buy it.
			expect.equal(def.random == true, def.grant ~= nil and def.grant.baits ~= nil)
			if def.id ~= 0 then
				expect.falsy(seen[def.kind .. def.id])
				seen[def.kind .. def.id] = true
			end
		end
		for key in Products.defs do
			expect.truthy(seen[key])
			expect.falsy(Skins.defs[key]) -- buyWithCoins takes both, so keys may not clash
			total += 1
		end
		expect.equal(total, #Products.ORDER)
	end)

	t.test("everything for Robux also has a road with coins", function()
		for _, def in Products.defs do
			local grant = def.grant or {}
			if grant.baits then
				for bait in grant.baits do
					expect.truthy(Gear.baits[bait].price)
				end
			elseif grant.skin then
				expect.truthy(Skins.defs[grant.skin].coins > 0)
			else
				expect.truthy(def.coins and def.coins > 0)
			end
		end
		for id, def in Skins.defs do
			if def.coins then
				local data, flags = setup(Skins.defs[id].coins)
				expect.truthy(Purchases.buyWithCoins(data, flags, id))
				expect.equal(data.coins, 0)
			end
		end
	end)

	t.test("no product gives coins, fish, zones, gear, levels or Radiant Bait", function()
		local allowed = { baits = true, skin = true, aquariumSlots = true, theme = true }
		for key, def in Products.defs do
			for field in def.grant or {} do
				expect.truthy(allowed[field])
			end
			for _, restricted in { false, true } do
				local data, fresh = setup(), PlayerData.template()
				if def.kind == "pass" then
					Purchases.applyPasses(data, { doubleSell = false, vip = false }, { [key] = true })
				else
					-- Three times, so the replacement for a double purchase is covered too.
					for _ = 1, 3 do
						Purchases.grant(data, key, restricted)
					end
				end
				for _, field in
					{ "coins", "level", "xp", "rods", "rod", "bag", "boats", "fish", "index", "zones" }
				do
					expect.deepEqual(data[field], fresh[field])
				end
				expect.deepEqual(data.pages, fresh.pages)
				expect.deepEqual(data.stats, fresh.stats)
				expect.falsy(data.baits.Radiant)
			end
		end
	end)

	t.test("id 0 and strange ids never match a product", function()
		for _, id in { 0, -0, NAN, -5, 1e300, "0", {}, true } do
			expect.equal(Purchases.byId(id), nil)
		end
		expect.equal(Purchases.byId(nil), nil)
	end)

	t.test("receipts match by product id only, not by pass id", function()
		withIds({ LuckySmall = 111, Vip = 222 }, function()
			expect.equal(Purchases.byId(111), "LuckySmall")
			expect.equal(Purchases.byId(222), nil)
			expect.equal(Purchases.byId(333), nil)
			expect.equal(Purchases.byId("111"), nil)
		end)
	end)

	t.test("a receipt is paid out exactly once", function()
		local data = setup()
		local function apply(save)
			Purchases.grant(save, "LuckySmall", false)
		end
		expect.truthy(Purchases.recordOnce(data, "a", apply))
		expect.falsy(Purchases.recordOnce(data, "a", apply))
		expect.equal(data.baits.Lucky, 11)
		expect.truthy(Purchases.recordOnce(data, "b", apply))
		expect.equal(data.baits.Lucky, 21)
	end)

	t.test("a receipt whose grant fails is not marked as paid", function()
		local data = setup()
		expect.throws(function()
			Purchases.recordOnce(data, "a", function()
				error("broken")
			end)
		end)
		expect.equal(#data.receipts, 0)
	end)

	t.test("the receipt list keeps the newest hundred", function()
		local data = setup()
		for index = 1, 130 do
			Purchases.recordOnce(data, "r" .. index, function() end)
		end
		expect.equal(#data.receipts, 100)
		expect.equal(data.receipts[1], "r31")
		expect.falsy(Purchases.recordOnce(data, "r130", function() end))
	end)

	t.test("a one-time item bought twice becomes Lucky Bait of at least shop value", function()
		for key, def in Products.defs do
			if def.once then
				local data = setup()
				Purchases.grant(data, key, false)
				expect.equal(data.baits.Lucky, 1)
				expect.truthy(Purchases.owns(data, key))
				Purchases.grant(data, key, false)
				local gained = data.baits.Lucky - 1
				for _, pack in { "LuckySmall", "LuckyMedium", "LuckyLarge" } do
					local shop = Products.defs[pack]
					expect.truthy(gained / def.robux >= shop.grant.baits.Lucky / shop.robux)
				end
			end
		end
	end)

	t.test("restricted players get bait that never changes odds instead", function()
		local data = setup()
		Purchases.grant(data, "RodCoralCandy", true)
		Purchases.grant(data, "RodCoralCandy", true)
		expect.equal(data.baits.Lucky, 1)
		expect.equal(data.baits.Shrimp, 900) -- 36 Lucky Bait at 300 coins, Glow Shrimp at 12
		expect.equal(Gear.baits.Shrimp.luck, 0)
		expect.equal(Gear.baits.Shrimp.mutation, 1)
	end)

	t.test("a restricted player still gets Lucky Bait that was paid for", function()
		local data = setup()
		Purchases.grant(data, "LuckyMedium", true)
		expect.equal(data.baits.Lucky, 31)
	end)

	t.test("a skin that was bought with coins counts as owned for the Robux version", function()
		local data, flags = setup(1e6)
		expect.truthy(Purchases.buyWithCoins(data, flags, "GlowWhale"))
		Purchases.grant(data, "BoatGlowWhale", false)
		expect.equal(data.baits.Lucky, 91)
	end)

	t.test("Grand Aquarium: slots, theme and the maximum", function()
		local data = setup()
		Purchases.grant(data, "GrandAquarium", false)
		expect.equal(data.aquarium.slots, 12)
		expect.truthy(data.aquarium.themes.Palace)
		expect.equal(data.baits.Lucky, 1)

		data = setup()
		data.aquarium.slots = 20
		Purchases.grant(data, "GrandAquarium", false)
		expect.equal(data.aquarium.slots, 24)
		expect.equal(data.baits.Lucky, 46) -- four of eight slots did not fit: half the price back as bait

		data = setup()
		data.aquarium.slots = 30 -- never take places away
		Purchases.grant(data, "GrandAquarium", false)
		expect.equal(data.aquarium.slots, 30)
	end)

	t.test("coins: price, ownership and double taps", function()
		local data, flags = setup(249999)
		expect.falsy(Purchases.buyWithCoins(data, flags, "GrandAquarium"))
		expect.equal(data.coins, 249999)
		data.coins = 600000
		expect.truthy(Purchases.buyWithCoins(data, flags, "GrandAquarium"))
		expect.falsy(Purchases.buyWithCoins(data, flags, "GrandAquarium"))
		expect.equal(data.coins, 350000)
		expect.equal(data.aquarium.slots, 12)
		expect.truthy(Purchases.buyWithCoins(data, flags, "CoralCandy"))
		expect.falsy(Purchases.buyWithCoins(data, flags, "CoralCandy"))
		expect.equal(data.coins, 335000)
		expect.equal(data.rodSkin, "CoralCandy")
	end)

	t.test("coins: forged keys and Robux-only packs are refused without a change", function()
		local data, flags = setup(1e9)
		local before = setup(1e9)
		local keys = table.clone(FORGED)
		for _, key in
			{ "LuckySmall", "LuckyLarge", "RodCoralCandy", "BoatRoyalPearl", "Radiant", "AbyssCrown" }
		do
			table.insert(keys, key)
		end
		for _, key in keys do
			expect.falsy(Purchases.buyWithCoins(data, flags, key))
		end
		expect.falsy(Purchases.buyWithCoins(data, flags, nil))
		expect.deepEqual(data, before)
	end)

	t.test("a pass bought with coins is saved and stays on", function()
		local data, flags = setup(750000)
		expect.truthy(Purchases.buyWithCoins(data, flags, "DoubleSell"))
		expect.equal(data.coins, 0)
		expect.equal(flags.doubleSell, true)
		data.coins = 750000
		expect.falsy(Purchases.buyWithCoins(data, flags, "DoubleSell"))
		Purchases.applyPasses(data, flags, { DoubleSell = false, Vip = false })
		expect.equal(flags.doubleSell, true)
	end)

	t.test("a pass owned through Robux works but is never written to the save", function()
		local data, flags = setup(1e6)
		expect.truthy(Purchases.applyPasses(data, flags, { DoubleSell = true, Vip = false }))
		expect.equal(flags.doubleSell, true)
		expect.equal(flags.vip, false)
		expect.equal(next(data.passes), nil)
		expect.falsy(Purchases.applyPasses(data, flags, { DoubleSell = true, Vip = false }))
		expect.falsy(Purchases.buyWithCoins(data, flags, "DoubleSell"))
		expect.equal(data.coins, 1e6)
		-- The free trial ended or the pass was refunded.
		expect.truthy(Purchases.applyPasses(data, flags, { DoubleSell = false, Vip = false }))
		expect.equal(flags.doubleSell, false)
	end)

	t.test("no answer from Roblox takes nothing away and gives nothing", function()
		local data, flags = setup()
		expect.falsy(Purchases.applyPasses(data, flags, {}))
		Purchases.applyPasses(data, flags, { Vip = true })
		expect.falsy(Purchases.applyPasses(data, flags, {}))
		expect.equal(flags.vip, true)
		expect.truthy(data.titles.VIP)
		local _, newSession = setup()
		Purchases.applyPasses(data, newSession, {})
		expect.equal(newSession.vip, false)
		expect.truthy(data.titles.VIP)
	end)

	t.test("VIP is only a title and it leaves with the pass", function()
		local data, flags = setup()
		Purchases.applyPasses(data, flags, { Vip = true })
		expect.equal(data.title, "VIP")
		local expected = setup()
		expected.titles.VIP, expected.title = true, "VIP"
		expect.deepEqual(data, expected)
		Purchases.applyPasses(data, flags, { Vip = false })
		expect.deepEqual(data, (setup()))

		-- A chosen title is left alone.
		data.titles["Reef Ranger"], data.title = true, "Reef Ranger"
		Purchases.applyPasses(data, flags, { Vip = true })
		expect.equal(data.title, "Reef Ranger")
		Purchases.applyPasses(data, flags, { Vip = false })
		expect.equal(data.title, "Reef Ranger")
	end)

	t.test("taking off the VIP title is respected on the next check", function()
		local data, flags = setup()
		Purchases.applyPasses(data, flags, { Vip = true })
		data.title = ""
		Purchases.applyPasses(data, flags, { Vip = true })
		expect.equal(data.title, "")
	end)

	t.test("only owned skins of the right kind can be worn", function()
		local data = setup()
		data.skins.rod.LavaVein = true
		data.skins.boat.LavaVein = true -- a damaged save must not put rod paint on a boat
		expect.truthy(Wardrobe.wear(data, "rod", "LavaVein"))
		expect.equal(data.rodSkin, "LavaVein")
		expect.falsy(Wardrobe.wear(data, "boat", "LavaVein"))
		expect.falsy(Wardrobe.wear(data, "rod", "Starlight"))
		for _, bad in FORGED do
			expect.falsy(Wardrobe.wear(data, bad, "LavaVein"))
			if bad ~= "" then
				expect.falsy(Wardrobe.wear(data, "rod", bad))
			end
		end
		expect.falsy(Wardrobe.wear(data, "rod", nil))
		expect.falsy(Wardrobe.wear(data, nil, nil))
		expect.equal(data.rodSkin, "LavaVein")
		expect.truthy(Wardrobe.wear(data, "rod", ""))
		expect.equal(data.rodSkin, "")
	end)

	t.test("coin prices for the statistics come from the config", function()
		expect.equal(Purchases.coinPrice("rod", "Coral"), 250)
		expect.equal(Purchases.coinPrice("bag", 2), 150)
		expect.equal(Purchases.coinPrice("bait", "Lucky"), 1500)
		expect.equal(Purchases.coinPrice("boat", "Skiff"), 500)
		expect.equal(Purchases.coinPrice("skin", "LavaVein"), 120000)
		expect.equal(Purchases.coinPrice("premium", "Vip"), 500000)
		expect.equal(Purchases.coinPrice("zone", "CoralReef"), Zones.defs.CoralReef.cost)
		for _, bad in FORGED do
			expect.falsy(Purchases.coinPrice("bag", bad))
			expect.falsy(Purchases.coinPrice("rod", bad))
		end
		expect.falsy(Purchases.coinPrice("unknown", "Coral"))
	end)
end
