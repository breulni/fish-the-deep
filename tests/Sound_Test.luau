-- What sounds where, how many sounds at once, and how fishing drives its sounds.
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local FishingFeel = require(Shared.FishingFeel)
	local Rarity = require(Shared.config.Rarity)
	local SoundScape = require(Shared.SoundScape)
	local Sounds = require(Shared.config.Sounds)
	local VoicePool = require(Shared.VoicePool)
	local Zones = require(Shared.config.Zones)
	local expect = t.expect

	local PUBLISHERS = { ProSoundEffects = true, APMOfficial = true, Roblox = true }

	-- Calls fn with every combination of place, time and weather.
	local function everywhere(fn)
		for _, zoneId in Zones.ORDER do
			for _, deep in { false, true } do
				if not deep or Zones.defs[zoneId].deep then
					for mask = 0, 15 do
						fn({
							zoneId = zoneId,
							deep = deep,
							night = mask % 2 == 1,
							rain = mask // 2 % 2 == 1,
							underwater = mask // 4 % 2 == 1,
							hall = not deep and mask // 8 % 2 == 1,
						})
					end
				end
			end
		end
	end

	t.test("every recording has a known publisher, a title, a length and a measured level", function()
		local ids = {}
		for name, file in Sounds.files do
			expect.truthy(PUBLISHERS[file.by], name)
			expect.truthy(string.match(file.id, "^rbxassetid://%d+$"), name)
			expect.falsy(ids[file.id], name .. " is listed twice")
			ids[file.id] = true
			expect.truthy(#file.title > 0 and file.seconds > 0 and file.level > 0, name)
		end
	end)

	t.test("every sound uses recordings that exist and can reach its loudness", function()
		local function check(name, def, file)
			expect.truthy(Sounds.files[file], name)
			expect.truthy(def.loud / Sounds.files[file].level <= 10.5, name .. " is too quiet: " .. file)
			if def.region then
				expect.truthy(def.region[1] < def.region[2], name)
				expect.truthy(def.region[2] <= Sounds.files[file].seconds, name)
			end
		end
		for _, group in { Sounds.layers, Sounds.sources, Sounds.fight } do
			for name, def in group do
				check(name, def, def.file)
			end
		end
		for name, def in Sounds.shots do
			for _, file in def.files do
				check(name, def, file)
			end
		end
		for name, detail in Sounds.details do
			local shot = Sounds.shots[detail.shot]
			expect.truthy(shot, name)
			expect.truthy(detail.away[1] < shot.range, name .. " is never heard")
		end
		for _, group in Sounds.first do
			for _, name in group do
				expect.truthy(Sounds.shots[name], name)
			end
		end
		for _, rarity in Rarity.ORDER do
			expect.truthy(Sounds.shots[rarity], rarity)
		end
	end)

	t.test("every place, time and weather has layers, music, a room and stays within the limit", function()
		everywhere(function(where)
			local count = 0
			for name, strength in SoundScape.layers(where) do
				count += 1
				expect.truthy(Sounds.layers[name], name)
				expect.truthy(strength > 0 and strength <= 1, name)
			end
			expect.truthy(count >= 1 and count <= SoundScape.MAX_LAYERS)
			expect.truthy(Sounds.files[SoundScape.music(where)])
			expect.truthy(Sounds.spaces[SoundScape.space(where)])
			for _, name in SoundScape.details(where) do
				expect.truthy(Sounds.details[name], name)
			end
		end)
	end)

	t.test("rain chases away gulls and crickets and never falls in the deep", function()
		everywhere(function(where)
			local layers = SoundScape.layers(where)
			local outside = not where.deep and not where.hall
			if where.rain and outside then
				expect.truthy(layers.rain or layers.storm)
				expect.falsy(layers.gulls or layers.crickets or layers.frogs)
				expect.falsy(table.find(SoundScape.details(where), "gull"))
			else
				expect.falsy(layers.rain or layers.storm)
			end
			expect.equal(layers.rainWindow ~= nil, where.rain and where.hall)
			expect.equal(layers.underwater ~= nil, where.underwater or where.hall)
		end)
	end)

	t.test("rain at night and on the trench is a storm", function()
		expect.equal(SoundScape.weather({ zoneId = "CoralReef", rain = true }), "rain")
		expect.equal(SoundScape.weather({ zoneId = "CoralReef", rain = true, night = true }), "storm")
		expect.equal(SoundScape.weather({ zoneId = "MidnightTrench", rain = true }), "storm")
		expect.equal(SoundScape.weather({ zoneId = "MidnightTrench", rain = true, deep = true }), "clear")
		expect.equal(SoundScape.weather({ night = true }), "clear")
	end)

	t.test("unknown places fall back and a giant shadow brings whales", function()
		expect.equal(SoundScape.placeId({}), "SunnyShallows")
		expect.equal(SoundScape.placeId({ zoneId = "Nowhere", deep = true }), "SunnyShallows")
		expect.equal(SoundScape.placeId({ zoneId = "CoralReef", deep = true }), "CoralReef")
		expect.truthy(
			table.find(SoundScape.details({ zoneId = "CoralReef", event = "GiantShadow" }), "whale")
		)
		expect.falsy(table.find(SoundScape.details({ zoneId = "CoralReef" }), "whale"))
	end)

	t.test("music plays once, rests, and stops when you travel but not at nightfall", function()
		local where = { zoneId = "SunnyShallows" }
		local music = SoundScape.newMusic(100)
		expect.equal(SoundScape.stepMusic(music, where, 101, 0), nil)
		local action, track = SoundScape.stepMusic(music, where, 110, 0)
		expect.equal(action, "play")
		expect.equal(track, "graceDay")
		where.night = true
		expect.equal(SoundScape.stepMusic(music, where, 150, 0), nil)
		local over = 110 + Sounds.files.graceDay.seconds
		expect.equal(SoundScape.stepMusic(music, where, over, 0), "stop")
		expect.equal(SoundScape.stepMusic(music, where, over + 45, 0), nil)
		action, track = SoundScape.stepMusic(music, where, over + 51, 0)
		expect.equal(action, "play")
		expect.equal(track, "graceNight")
		where.zoneId = "CoralReef"
		expect.equal(SoundScape.stepMusic(music, where, over + 60, 0), "stop")
		action, track = SoundScape.stepMusic(music, where, over + 70, 0)
		expect.equal(track, "watercolours")
	end)

	t.test("details land at the right distance and height", function()
		local detail = Sounds.details.gull
		for turn = 0, 1, 0.125 do
			local spot = SoundScape.spot(detail, turn, turn, turn)
			local flat = (spot * Vector3.new(1, 0, 1)).Magnitude
			expect.truthy(flat >= detail.away[1] - 0.01 and flat <= detail.away[2] + 0.01)
			expect.truthy(spot.Y >= detail.up[1] and spot.Y <= detail.up[2])
		end
	end)

	t.test("only the nearest sources in earshot play", function()
		local list = {}
		for i = 1, 10 do
			list[i] = { distance = 110 - i * 10, range = 75, id = i }
		end
		local near = SoundScape.nearest(list, 3)
		expect.equal(#near, 3)
		expect.equal(near[1].id, 10)
		expect.equal(#SoundScape.nearest(list, 20), 7)
		expect.equal(#SoundScape.nearest({}, 3), 0)
	end)

	t.test(
		"the pool never holds more than its maximum and drops the least important, oldest first",
		function()
			local pool = VoicePool.new(3)
			expect.truthy(VoicePool.ask(pool, "music", 8, math.huge, 0))
			expect.truthy(VoicePool.ask(pool, "drip", 2, 10, 1))
			expect.truthy(VoicePool.ask(pool, "gull", 2, 10, 2))
			local ok, victim = VoicePool.ask(pool, "splash", 4, 10, 3)
			expect.truthy(ok)
			expect.equal(victim, "drip")
			ok, victim = VoicePool.ask(pool, "creak", 1, 10, 4)
			expect.falsy(ok)
			expect.equal(victim, nil)
			expect.equal(VoicePool.count(pool, 5), 3)
			expect.equal(VoicePool.count(pool, 12.5), 2) -- the gull is over
			expect.equal(VoicePool.count(pool, 1e9), 1) -- a loop stays
			VoicePool.release(pool, "music")
			expect.equal(VoicePool.count(pool, 1e9), 0)
		end
	)

	t.test("asking again for a sound that already plays takes no extra room", function()
		local pool = VoicePool.new(2)
		VoicePool.ask(pool, "a", 5, 10, 0)
		VoicePool.ask(pool, "b", 5, 10, 0)
		local ok, victim = VoicePool.ask(pool, "a", 5, 10, 1)
		expect.truthy(ok)
		expect.equal(victim, nil)
		expect.equal(VoicePool.count(pool, 1), 2)
	end)

	t.test("a far throw lands softer and lower", function()
		local nearGain, nearSpeed, nearFar = FishingFeel.plop(5)
		local farGain, farSpeed, farFar = FishingFeel.plop(70)
		expect.truthy(farGain < nearGain and farSpeed < nearSpeed)
		expect.equal(nearFar, 0)
		expect.equal(farFar, 1)
	end)

	t.test("the reel follows hand and meter, the line follows the fish", function()
		local held, fast = FishingFeel.ratchet(true, true, 0.9)
		local loose, slow = FishingFeel.ratchet(false, true, 0.9)
		expect.truthy(held > loose and fast > slow)
		expect.truthy(fast > select(2, FishingFeel.ratchet(true, true, 0.1)))
		local strain = 0
		for _ = 1, 40 do
			strain = FishingFeel.strain(strain, false, 0.05)
		end
		expect.equal(strain, 1)
		for _ = 1, 20 do
			strain = FishingFeel.strain(strain, true, 0.05)
		end
		expect.equal(strain, 0)
		expect.equal((FishingFeel.strainSound(0)), 0)
	end)

	t.test("ripples come closer together while waiting but never stop or rush", function()
		local first, last = FishingFeel.ripple(0, 0.5), FishingFeel.ripple(60, 0.5)
		expect.truthy(last < first)
		expect.truthy(FishingFeel.ripple(1000, 0) > 1)
	end)

	t.test("bigger fish sound heavier, boats follow their speed", function()
		local small, high = FishingFeel.weight(0.05)
		local big, low = FishingFeel.weight(3)
		expect.truthy(big > small and low < high and big <= 1)
		expect.equal((FishingFeel.wash(0, 50)), 0)
		expect.truthy(FishingFeel.wash(50, 50) > FishingFeel.wash(20, 50))
		expect.equal((FishingFeel.engine(0, 50, false)), 0)
		expect.truthy(FishingFeel.engine(0, 50, true) > 0)
		expect.truthy(FishingFeel.wash(10, 0) <= 1)
	end)
end
