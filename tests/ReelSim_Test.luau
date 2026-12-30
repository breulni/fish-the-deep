-- The fight has to be fair to play and impossible to fake.
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local Gear = require(Shared.config.Gear)
	local Rarity = require(Shared.config.Rarity)
	local ReelSim = require(Shared.ReelSim)
	local expect = t.expect

	-- Plays like a person: reacts late and only corrects when clearly off.
	local function play(params, seed, delay, sloppy)
		local sim = ReelSim.new(params, seed)
		local toggles, holding, history = {}, false, {}
		while not sim.outcome do
			table.insert(history, sim.fish - sim.bar - sim.barVelocity * 0.22)
			local seen = history[#history - delay] or 0
			local want = holding
			if seen > sloppy then
				want = true
			elseif seen < -sloppy then
				want = false
			end
			if want ~= holding then
				holding = want
				table.insert(toggles, sim.step + 1)
			end
			ReelSim.step(sim, holding)
		end
		return sim, toggles
	end

	local function winRate(rarityId, rodId, zoneIndex, delay, sloppy)
		local params = ReelSim.params(Rarity.defs[rarityId].fight, zoneIndex, Gear.rods[rodId].bar)
		local wins, steps = 0, 0
		for seed = 1, 200 do
			local sim = play(params, seed * 7919, delay, sloppy)
			if sim.outcome == "won" then
				wins += 1
				steps += sim.step
			end
		end
		return wins / 200, steps / math.max(wins, 1) / 60
	end

	t.test("replay gives exactly the outcome of the live fight", function()
		local params = ReelSim.params(0.5, 2, 0.3)
		for seed = 1, 50 do
			local sim, toggles = play(params, seed, 12, 0.03)
			expect.equal(ReelSim.replay(params, seed, sim.step, toggles), sim.outcome)
		end
	end)

	t.test("commons with the first rod are easy, also for slow players", function()
		expect.truthy(winRate("common", "Wooden", 1, 20, 0.05) > 0.95)
	end)

	t.test("harder fish are harder but never hopeless with the rod of that zone", function()
		local rods = { "Wooden", "Coral", "Tidecaller", "Kelpweave", "Trenchlight" }
		for zoneIndex, rodId in rods do
			local previous = 1.01
			for _, rarityId in Rarity.ORDER do
				local rate, seconds = winRate(rarityId, rodId, zoneIndex, 13, 0.03)
				if _G.VERBOSE_REEL then
					print(zoneIndex, rodId, rarityId, rate, string.format("%.1fs", seconds))
				end
				expect.truthy(
					rate
						> (
							if rarityId == "secret" then 0.05 elseif rarityId == "legendary" then 0.15 else 0.4
						)
				)
				expect.truthy(rate <= previous + 0.08)
				expect.truthy(seconds < 25)
				previous = rate
			end
		end
	end)

	t.test("doing nothing or always holding loses", function()
		for _, bar in { 0.27, 0.36 } do
			local params = ReelSim.params(0.05, 1, bar)
			for _, hold in { false, true } do
				local lost = 0
				for seed = 1, 60 do
					local sim = ReelSim.new(params, seed)
					while not sim.outcome do
						ReelSim.step(sim, hold)
					end
					lost += if sim.outcome == "lost" then 1 else 0
				end
				expect.truthy(lost >= (if hold then 33 else 57))
			end
		end
	end)

	t.test("forged input is refused", function()
		local params = ReelSim.params(0.05, 1, 0.27)
		local sim, toggles = play(params, 5, 12, 0.03)
		expect.equal(sim.outcome, "won")
		for _, bad in
			{
				{ sim.step - 1, toggles },
				{ sim.step + 1, toggles },
				{ 0 / 0, toggles },
				{ math.huge, toggles },
				{ -1, toggles },
				{ 1.5, {} },
				{ "10", {} },
				{ sim.step, "won" },
				{ sim.step, { 5, 5 } },
				{ sim.step, { 9, 3 } },
				{ sim.step, { 0 / 0 } },
				{ sim.step, { {} } },
				{ nil, nil },
			}
		do
			expect.falsy(ReelSim.replay(params, 5, bad[1], bad[2]) == "won")
		end
	end)
end
