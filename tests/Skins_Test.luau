-- Every skin in the game: complete, fair and impossible to fake.
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local Server = game:GetService("ServerScriptService").Server
	local Finish = require(Shared.models.Finish)
	local BobberModels = require(Shared.models.BobberModels)
	local Monsters = require(Shared.config.Monsters)
	local Mutations = require(Shared.config.Mutations)
	local PlayerData = require(Server.logic.PlayerData)
	local Purchases = require(Server.logic.Purchases)
	local SkinNeeds = require(Shared.SkinNeeds)
	local Skins = require(Shared.config.Skins)
	local Species = require(Shared.config.Species)
	local Wardrobe = require(Server.logic.Wardrobe)
	local Zones = require(Shared.config.Zones)
	local expect = t.expect
	local FLAGS = { doubleSell = false, vip = false, randomItemsRestricted = true }

	local function count(list): number
		local n = 0
		for _ in list do
			n += 1
		end
		return n
	end

	t.test("there are many skins of every kind, and each has exactly one free road", function()
		expect.truthy(count(Skins.defs) >= 80)
		for _, kind in Skins.KINDS do
			expect.truthy(#Skins.order[kind] >= 12)
			local earned, names = 0, {}
			for _, id in Skins.order[kind] do
				local def = Skins.defs[id]
				expect.equal(#def.colors, 3)
				expect.truthy((def.coins ~= nil) ~= (def.need ~= nil))
				expect.truthy(not def.coins or def.coins > 0 and def.coins % 1 == 0)
				earned += if def.need then 1 else 0
				expect.falsy(names[def.name])
				names[def.name] = true
			end
			expect.truthy(earned >= 4)
		end
	end)

	t.test("a new player can afford a skin of every kind soon", function()
		for kind, most in { rod = 1000, boat = 1000, bobber = 300, wake = 2000 } do
			local cheapest = math.huge
			for _, id in Skins.order[kind] do
				cheapest = math.min(cheapest, Skins.defs[id].coins or math.huge)
			end
			expect.truthy(cheapest <= most)
		end
	end)

	t.test("needs can be reached and read", function()
		for _, def in Skins.defs do
			local need = def.need
			if need then
				expect.truthy(#SkinNeeds.text(need) > 5)
				expect.truthy(need.n >= 1)
				expect.equal(
					SkinNeeds.have(PlayerData.template(), need),
					if need.kind == "level" then 1 else 0
				)
				expect.equal(
					SkinNeeds.have({}, if need.kind == "level" then { kind = "gifts", n = 1 } else need),
					0
				)
				expect.truthy(need.kind ~= "species" or need.n <= count(Species.defs))
				expect.truthy(need.kind ~= "monsters" or need.n <= #Monsters.ORDER)
				expect.truthy(need.kind ~= "monster" or Monsters.defs[need.of])
				expect.truthy(need.kind ~= "mutation" or Mutations.defs[need.of])
				expect.truthy(need.kind ~= "page" or Zones.defs[need.of])
			end
		end
	end)

	t.test("earned skins arrive once, at the right moment, and are not put on", function()
		local data = PlayerData.template()
		expect.equal(#Wardrobe.collect(data), 0)
		data.stats.catches = 24
		expect.equal(#Wardrobe.collect(data), 0)
		data.stats.catches = 25
		expect.deepEqual(Wardrobe.collect(data), { "FirstLight" })
		expect.equal(#Wardrobe.collect(data), 0)
		expect.equal(data.rodSkin, "")
		data.index.MintFin = { n = 1, w = 1, m = { Crystal = true } }
		expect.deepEqual(Wardrobe.collect(data), { "CrystalCore" })
		data.monsters.wins.NightMaw = { n = 1, w = 2000 }
		expect.deepEqual(Wardrobe.collect(data), { "InkTrail" })
		data.pages.CoralReef = true
		expect.deepEqual(Wardrobe.collect(data), { "ReefGuard" })
		data.stats.heaviest = 0 / 0
		expect.equal(#Wardrobe.collect(data), 0)
	end)

	t.test("an earned skin is never for sale", function()
		local data = PlayerData.template()
		data.coins = 1e9
		for id, def in Skins.defs do
			if def.need then
				expect.falsy(Purchases.buyWithCoins(data, FLAGS, id))
				expect.falsy(Purchases.coinPrice("skin", id))
				expect.falsy(Wardrobe.owns(data, def.kind, id))
			end
		end
		expect.equal(data.coins, 1e9)
	end)

	t.test("a bought skin of every kind is worn at once and changes nothing else", function()
		for _, id in { "Driftwood", "HarborBlue", "RubberDuck", "GoldDust" } do
			local data, fresh = PlayerData.template(), PlayerData.template()
			data.coins = Skins.defs[id].coins
			expect.truthy(Purchases.buyWithCoins(data, FLAGS, id))
			local kind = Skins.defs[id].kind
			expect.equal(Wardrobe.worn(data, kind), id)
			expect.falsy(Purchases.buyWithCoins(data, FLAGS, id))
			fresh.coins, fresh.skins[kind][id], fresh[kind .. "Skin"] = 0, true, id
			expect.deepEqual(data, fresh)
		end
	end)

	t.test("made-up requests are refused", function()
		local data = PlayerData.template()
		data.skins.bobber.RubberDuck = true
		for _, bad in { "Nope", "GoldDust", 0 / 0, {}, true, 5 } do
			for _, kind in Skins.KINDS do
				expect.falsy(Wardrobe.wear(data, kind, bad))
			end
			expect.falsy(Wardrobe.wear(data, bad, "RubberDuck"))
		end
		expect.falsy(Wardrobe.wear(data, "rod", "RubberDuck"))
		expect.truthy(Wardrobe.wear(data, "bobber", "RubberDuck"))
		data.wakeSkin, data.rodSkin = "GoldDust", 0 / 0
		PlayerData.sanitize(data)
		expect.equal(data.wakeSkin, "")
		expect.equal(data.rodSkin, "")
		expect.equal(data.bobberSkin, "RubberDuck")
	end)

	t.test("every bobber has its form and moving colours never jump", function()
		for _, def in Skins.defs do
			expect.truthy(def.kind ~= "bobber" or BobberModels.SHAPES[def.shape])
			for role, colors in def.cycle or {} do
				expect.truthy(#colors >= 2)
				local before = Finish.cycle(def, role, 0)
				for step = 1, 200 do
					local now = Finish.cycle(def, role, step / 200 * def.seconds)
					expect.truthy(
						math.abs(now.R - before.R) + math.abs(now.G - before.G) + math.abs(now.B - before.B)
							< 0.09
					)
					before = now
				end
			end
		end
	end)
end
