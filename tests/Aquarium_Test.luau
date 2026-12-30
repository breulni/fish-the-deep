-- Aquarium: moving fish, buying room and themes, forged input.
return function(t)
	local logic = game:GetService("ServerScriptService").Server.logic
	local Shared = game:GetService("ReplicatedStorage").Shared
	local Config = require(Shared.config.Aquarium)
	local Aquarium = require(logic.Aquarium)
	local PlayerData = require(logic.PlayerData)
	local expect = t.expect

	local function player(count: number)
		local data = PlayerData.template()
		for id = 1, count do
			table.insert(data.fish, { u = id, s = "MintFin", w = 1 })
		end
		return data
	end

	-- Every fish exactly once, wherever it is.
	local function census(data): number
		local seen, total = {}, 0
		local function add(fish)
			assert(not seen[fish.u], "fish exists twice")
			seen[fish.u] = true
			total += 1
		end
		for _, fish in data.fish do
			add(fish)
		end
		for _, fish in data.aquarium.fish do
			add(fish)
		end
		return total
	end

	t.test("the numbers match the save template", function()
		expect.equal(PlayerData.template().aquarium.slots, Config.START_SLOTS)
		for _, id in Config.THEMES do
			expect.truthy(Config.themes[id])
		end
		expect.falsy(Config.themes.Palace.price)
	end)

	t.test("slot prices rise from about 400 to about 60,000", function()
		expect.equal(Config.slotPrice(Config.START_SLOTS), 400)
		expect.equal(Config.slotPrice(Config.MAX_SLOTS - 1), 60000)
		expect.falsy(Config.slotPrice(Config.MAX_SLOTS))
		for slots = Config.START_SLOTS + 1, Config.MAX_SLOTS - 1 do
			expect.truthy(Config.slotPrice(slots) > Config.slotPrice(slots - 1))
		end
	end)

	t.test("place moves a fish in and take moves it back", function()
		local data = player(2)
		expect.truthy(Aquarium.place(data, 1, 3))
		expect.equal(#data.fish, 1)
		expect.equal(data.aquarium.fish["3"].u, 1)
		expect.truthy(Aquarium.take(data, 3))
		expect.equal(#data.fish, 2)
		expect.falsy(data.aquarium.fish["3"])
		expect.truthy(PlayerData.findFish(data, 1).k)
		expect.equal(census(data), 2)
	end)

	t.test("a taken spot swaps", function()
		local data = player(2)
		Aquarium.place(data, 1, 1)
		expect.truthy(Aquarium.place(data, 2, 1))
		expect.equal(data.aquarium.fish["1"].u, 2)
		expect.equal(#data.fish, 1)
		expect.equal(data.fish[1].u, 1)
		expect.equal(census(data), 2)
	end)

	t.test("a fish in the tank cannot be placed again", function()
		local data = player(1)
		Aquarium.place(data, 1, 1)
		expect.falsy(Aquarium.place(data, 1, 2))
		expect.falsy(Aquarium.take(data, 2))
		expect.equal(census(data), 1)
	end)

	t.test("take works with a full bag", function()
		local data = player(20)
		Aquarium.place(data, 20, 1)
		table.insert(data.fish, { u = 99, s = "MintFin", w = 1 })
		expect.truthy(Aquarium.take(data, 1))
		expect.equal(#data.fish, 21)
		expect.equal(census(data), 21)
	end)

	t.test("forged ids and spots are refused", function()
		local data = player(1)
		for _, slot in { 0, 5, -1, 1.5, 0 / 0, math.huge, -math.huge, "1", {}, true } do
			expect.falsy(Aquarium.place(data, 1, slot))
			expect.falsy(Aquarium.take(data, slot))
		end
		expect.falsy(Aquarium.place(data, 1, nil))
		for _, id in { 2, 0 / 0, "1", {}, math.huge } do
			expect.falsy(Aquarium.place(data, id, 1))
		end
		expect.falsy(Aquarium.place(data, nil, 1))
		expect.equal(census(data), 1)
		expect.falsy(next(data.aquarium.fish))
	end)

	t.test("buying room costs coins, stops at the top and ignores a double tap", function()
		local data = player(0)
		expect.falsy(Aquarium.buySlot(data))
		expect.equal(data.coins, 100)
		data.coins = 1000
		expect.truthy(Aquarium.buySlot(data, 5))
		expect.falsy(Aquarium.buySlot(data, 5))
		expect.equal(data.coins, 600)
		expect.falsy(Aquarium.buySlot(data, 0 / 0))
		expect.falsy(Aquarium.buySlot(data, {}))
		data.coins = 1e9
		for _ = 1, Config.MAX_SLOTS do
			Aquarium.buySlot(data)
		end
		expect.equal(data.aquarium.slots, Config.MAX_SLOTS)
		expect.truthy(Aquarium.place(player(1), 1, 4))
	end)

	t.test("themes are bought once; Palace is not for sale here", function()
		local data = player(0)
		expect.falsy(Aquarium.setTheme(data, "Reef"))
		expect.falsy(Aquarium.buyTheme(data, "Reef"))
		data.coins = 1e7
		expect.truthy(Aquarium.buyTheme(data, "Reef"))
		expect.equal(data.aquarium.theme, "Reef")
		local coins = data.coins
		expect.falsy(Aquarium.buyTheme(data, "Reef"))
		expect.falsy(Aquarium.buyTheme(data, "Palace"))
		expect.falsy(Aquarium.buyTheme(data, "Lagoon"))
		expect.equal(data.coins, coins)
		expect.truthy(Aquarium.setTheme(data, "Lagoon"))
		for _, bad in { "Palace", "Gone", "", 1, 0 / 0, {} } do
			expect.falsy(Aquarium.setTheme(data, bad))
		end
		expect.falsy(Aquarium.setTheme(data, nil))
		expect.falsy(Aquarium.buyTheme(data, nil))
		data.aquarium.themes.Palace = true
		expect.truthy(Aquarium.setTheme(data, "Palace"))
	end)

	t.test("visitors see the fish in order and the rarest name", function()
		local data = player(0)
		local empty = Aquarium.snapshot(data)
		expect.equal(#empty.fish, 0)
		expect.equal(empty.rarest, "")
		data.aquarium.fish["3"] = { u = 1, s = "MintFin", w = 1 }
		data.aquarium.fish["1"] = { u = 2, s = "SunkenSun", w = 20 }
		local snap = Aquarium.snapshot(data)
		expect.equal(snap.fish[1].s, "SunkenSun")
		expect.equal(snap.fish[2].n, 3)
		expect.equal(snap.rarest, "The Sunken Sun")
		expect.equal(snap.rank, "Secret")
		data.aquarium.fish["2"] = { u = 3, s = "PebbleMinnow", w = 0.2, m = "Abyssal" }
		expect.equal(Aquarium.snapshot(data).rarest, "Abyssal Pebble Minnow")
		data.aquarium.theme = "Gone"
		expect.equal(Aquarium.snapshot(data).theme, "Lagoon")
	end)
end
