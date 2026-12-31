-- The sea monster fight: the simulation, how often it comes and what it pays.
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local logic = game:GetService("ServerScriptService").Server.logic
	local Gear = require(Shared.config.Gear)
	local MonsterHunt = require(logic.MonsterHunt)
	local Monsters = require(Shared.config.Monsters)
	local MonsterSim = require(Shared.MonsterSim)
	local PlayerData = require(logic.PlayerData)
	local Species = require(Shared.config.Species)
	local Zones = require(Shared.config.Zones)
	local expect = t.expect
	local LEFT, RIGHT, HIT = MonsterSim.LEFT, MonsterSim.RIGHT, MonsterSim.HIT

	local function generator(seed)
		return function()
			seed = seed * 48271 % 2147483647
			return seed / 2147483647
		end
	end

	-- A person: sees a warning after `react` steps, sometimes leaps the wrong way, taps a few times per second.
	local function human(react: number, mistakes: number, tap: number, random)
		local seenSide, wait, wrong, nextTap, last = 0, 0, false, 0, nil
		return function(sim)
			if sim.phase == "windup" then
				if last ~= sim.dodged + sim.taken * 1000 or seenSide == 0 then
					last, seenSide = sim.dodged + sim.taken * 1000, sim.side
					wait, wrong = react * (0.7 + 0.6 * random()), random() < mistakes
				end
				-- Leaping at once would be too early for a slow monster, so people wait for the lunge.
				wait -= 1
				if wait <= 0 and sim.left <= 30 and sim.busy == 0 and sim.lane == 0 then
					local safe = if sim.side == 1 then LEFT else RIGHT
					return if wrong then (if safe == LEFT then RIGHT else LEFT) else safe
				end
				return nil
			end
			seenSide = 0
			nextTap -= 1
			if nextTap <= 0 and sim.phase ~= "intro" then
				nextTap = tap * (0.8 + 0.4 * random())
				return HIT
			end
			return nil
		end
	end

	local function play(params, seed, player)
		local sim, presses = MonsterSim.new(params, seed), {}
		while not sim.outcome do
			local press = player(sim)
			if press then
				table.insert(presses, MonsterSim.encode(sim.step + 1, press))
			end
			MonsterSim.step(sim, press)
		end
		return sim, presses
	end

	local function rate(params, rounds, make)
		local wins, seconds = 0, 0
		for seed = 1, rounds do
			local sim = play(params, seed * 7919, make(seed))
			wins += if sim.outcome == "won" then 1 else 0
			seconds += sim.step / 60
		end
		return wins / rounds, seconds / rounds
	end

	t.test("every zone has one monster with a real model and a sane fight", function()
		for _, zoneId in Zones.ORDER do
			local def = Monsters.defs[Monsters.byZone[zoneId]]
			expect.truthy(def)
			expect.equal(def.zone, zoneId)
			expect.truthy(Species.defs[def.mesh])
			expect.truthy(def.min < def.max)
			-- The leap must fit in the warning, also in a fast second attack during its rage.
			expect.truthy(def.windup * 0.8 * 0.85 > 28)
		end
		expect.equal(#Monsters.ORDER, #Zones.ORDER)
	end)

	t.test("the server replays exactly what the player played", function()
		for seed = 1, 40 do
			local id = Monsters.ORDER[seed % 5 + 1]
			local params = MonsterSim.params(Monsters.defs[id], seed % 6 + 1)
			local sim, presses = play(params, seed, human(18, 0.15, 21, generator(seed)))
			expect.equal(MonsterSim.replay(params, seed, sim.step, presses), sim.outcome)
			expect.equal(MonsterSim.replay(params, seed, sim.step - 1, presses), nil)
		end
	end)

	t.test("bad or impossible input is refused", function()
		local params = MonsterSim.params(Monsters.defs.Stormneck, 1)
		local nan = 0 / 0
		local bad = {
			{ nil, {} },
			{ "9", {} },
			{ nan, {} },
			{ 10.5, {} },
			{ -1, {} },
			{ math.huge, {} },
			{ 1e9, {} },
			{ 600, "x" },
			{ 600, { nan } },
			{ 600, { "x" } },
			{ 600, { math.huge } },
			{ 600, { 4.5 } },
			{ 600, { 5 * 4 } }, -- press 0 does not exist
			{ 600, { 7 * 4 + 1, 7 * 4 + 2 } }, -- two in one step
			{ 600, { 9 * 4 + 1, 7 * 4 + 2 } }, -- back in time
			{ 600, { 601 * 4 + 1 } },
			{ 1, { 5, 6 } },
			{ 600, {} }, -- not over yet
		}
		for _, case in bad do
			expect.equal(MonsterSim.replay(params, 5, case[1], case[2]), nil)
		end
	end)

	t.test("doing nothing, only hitting and mashing all lose", function()
		for _, id in Monsters.ORDER do
			local params = MonsterSim.params(Monsters.defs[id], #Gear.RODS)
			expect.equal(play(params, 3, function() end).outcome, "lost")
			local onlyHits = rate(params, 60, function()
				return function()
					return HIT
				end
			end)
			expect.equal(onlyHits, 0)
			-- Ten taps a second on anything.
			local mash = rate(params, 200, function(seed)
				local random = generator(seed + 1)
				return function()
					return if random() < 1 / 6 then math.floor(random() * 3) + 1 else nil
				end
			end)
			expect.truthy(mash < 0.05)
		end
	end)

	t.test("an average player usually wins and a careless one often loses", function()
		for index, id in Monsters.ORDER do
			local params = MonsterSim.params(Monsters.defs[id], index)
			local good, seconds = rate(params, 300, function(seed)
				return human(17, 0.08, 22, generator(seed))
			end)
			local poor = rate(params, 300, function(seed)
				return human(24, 0.3, 32, generator(seed))
			end)
			if _G.VERBOSE_REEL then
				print(
					string.format(
						"%-11s average %3d%% in %2ds, careless %3d%%",
						id,
						good * 100,
						seconds,
						poor * 100
					)
				)
			end
			expect.truthy(good > 0.72 and good < 0.99)
			expect.truthy(poor < 0.5)
			expect.truthy(seconds > 18 and seconds < 50)
		end
	end)

	t.test("the first monster is gentle", function()
		local params = MonsterSim.params(Monsters.defs.Stormneck, 1, true)
		local wins = rate(params, 300, function(seed)
			return human(22, 0.2, 28, generator(seed))
		end)
		expect.truthy(wins > 0.75)
	end)

	t.test("a leap away from the attack is safe and opens the monster", function()
		local params = MonsterSim.params(Monsters.defs.Stormneck, 1)
		local sim = MonsterSim.new(params, 77)
		while sim.phase ~= "windup" or sim.left > 10 do
			MonsterSim.step(sim, nil)
		end
		MonsterSim.step(sim, if sim.side == 1 then LEFT else RIGHT)
		while sim.phase == "windup" do
			MonsterSim.step(sim, nil)
		end
		expect.equal(sim.phase, "open")
		expect.equal(sim.hearts, MonsterSim.HEARTS)
		while sim.lane ~= 0 or sim.busy > 0 do
			MonsterSim.step(sim, nil)
		end
		local before = sim.health
		MonsterSim.step(sim, HIT)
		expect.equal(before - sim.health, 3)
		expect.equal(sim.heavy, true)
	end)

	t.test("the first monster comes after the eighth fish, the next ones about every 25 bites", function()
		local random, data = generator(4), PlayerData.template()
		for _ = 1, 50 do
			expect.equal(MonsterHunt.bites(data, random), false)
		end
		data.stats.catches = Monsters.FIRST_AT
		expect.equal(MonsterHunt.bites(data, random), true)
		local gaps, gap, longest, shortest = 0, 0, 0, math.huge
		for _ = 1, 20000 do
			gap += 1
			if MonsterHunt.bites(data, random) then
				gaps += 1
				longest, shortest, gap = math.max(longest, gap), math.min(shortest, gap), 0
			end
		end
		expect.truthy(longest <= Monsters.LATEST)
		expect.truthy(shortest > Monsters.QUIET)
		expect.near(20000 / gaps, 24.5, 2)
	end)

	t.test("a win pays once per fight, with title and bait only the first time", function()
		local data = PlayerData.template()
		local coins = data.coins
		local first = MonsterHunt.win(data, "Thornback", generator(8))
		expect.equal(first.first, true)
		expect.equal(first.title, "Thorn Breaker")
		expect.equal(data.titles["Thorn Breaker"], true)
		expect.equal(data.baits.Radiant, Monsters.FIRST_WIN_BAIT)
		expect.equal(data.coins, coins + first.coins)
		expect.truthy(first.coins >= 350 * 4 and first.coins <= 550 * 4)
		local second = MonsterHunt.win(data, "Thornback", generator(9))
		expect.equal(second.first, false)
		expect.equal(second.bait, nil)
		expect.equal(data.baits.Radiant, Monsters.FIRST_WIN_BAIT)
		expect.equal(data.monsters.wins.Thornback.n, 2)
		expect.equal(data.monsters.wins.Thornback.w, math.max(first.weight, second.weight))
		expect.equal(#data.fish, 0)
	end)

	t.test("a save with a monster that no longer exists is repaired", function()
		local data = PlayerData.template()
		data.monsters.wins.Gone = { n = 1, w = 5 }
		data.monsters.wins.NightMaw = { n = 1, w = 6000 }
		PlayerData.sanitize(data)
		expect.equal(data.monsters.wins.Gone, nil)
		expect.equal(data.monsters.wins.NightMaw.n, 1)
	end)
end
