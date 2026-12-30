-- Day and night, full moon, rain and the event schedule.
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local Sky = require(game:GetService("ServerScriptService").Server.logic.Sky)
	local Events = require(Shared.config.Events)
	local Zones = require(Shared.config.Zones)
	local expect = t.expect

	local function generator(seed)
		return function()
			seed = seed * 48271 % 2147483647
			return seed / 2147483647
		end
	end
	local function always(value)
		return function()
			return value
		end
	end

	-- Steps once per second and calls fn with every view.
	local function run(seconds, random, fn, counts)
		local sky = Sky.new(1000)
		for second = 0, seconds do
			fn(Sky.step(sky, 1000 + second, random, counts or {}), 1000 + second)
		end
	end

	t.test("night takes its share of every cycle and the clock wraps", function()
		local nights, previous, wraps = 0, nil, 0
		run(Events.DAY_SECONDS * 3 - 1, generator(2), function(view)
			nights += if view.night then 1 else 0
			expect.truthy(view.clockTime >= 0 and view.clockTime < 24)
			expect.equal(view.night, view.clockTime >= 18 or view.clockTime < 6)
			if previous and view.clockTime < previous then
				wraps += 1
			end
			previous = view.clockTime
		end)
		expect.equal(nights, Events.NIGHT_SECONDS * 3)
		expect.equal(wraps, 3)
	end)

	t.test("next night counts down to the moment night falls", function()
		local expected
		run(Events.DAY_SECONDS * 2, generator(4), function(view, now)
			if expected and view.night then
				expect.equal(now, expected)
				expected = nil
			elseif not view.night then
				expected = now + view.nextNightIn
			end
		end)
	end)

	t.test("every third night has a full moon", function()
		local moons, night, wasNight, announced = {}, 0, false, 0
		run(Events.DAY_SECONDS * 9, generator(3), function(view)
			if view.night and not wasNight then
				night += 1
				if view.fullMoon then
					table.insert(moons, night)
				end
			end
			announced += if table.find(view.news, "fullMoon") then 1 else 0
			expect.falsy(view.fullMoon and not view.night)
			wasNight = view.night
		end)
		expect.deepEqual(moons, { 3, 6, 9 })
		expect.equal(announced, 3)
	end)

	t.test("rain always stops, even when every roll says rain", function()
		local showers, length, longest, dry = 0, 0, 0, 0
		run(Events.RAIN_BLOCK_SECONDS * 20, always(0), function(view)
			if view.rain then
				length += 1
				longest = math.max(longest, length)
			else
				length = 0
				dry += 1
			end
			showers += if table.find(view.news, "rain") then 1 else 0
		end)
		expect.equal(longest, Events.RAIN_BLOCK_SECONDS)
		expect.truthy(showers >= 9)
		expect.truthy(dry > 0)
	end)

	t.test("a new server stays dry for five minutes, whatever night it starts on", function()
		for cycle = 0, 5 do
			local sky = Sky.new(1000, cycle)
			for second = 0, 299 do
				expect.falsy(Sky.step(sky, 1000 + second, always(0), {}).rain)
			end
			local rained = false
			for second = 300, 600 do
				rained = Sky.step(sky, 1000 + second, always(0), {}).rain or rained
			end
			expect.truthy(rained)
		end
	end)

	t.test("no rain when the roll stays high", function()
		run(Events.RAIN_BLOCK_SECONDS * 6, always(0.99), function(view)
			expect.falsy(view.rain)
		end)
	end)

	t.test("events do not overlap, last their duration and keep the gap", function()
		local current, startedAt, endedAt, total, previousId
		total = 0
		run(3 * 3600, generator(9), function(view, now)
			if view.eventEndsAt ~= (current and current.eventEndsAt or 0) then
				if current then
					expect.equal(now - startedAt, Events.defs[current.eventId].seconds)
					endedAt = now
					current = nil
				end
				if view.eventId then
					if endedAt then
						expect.equal(now - endedAt, Events.GAP_SECONDS)
					else
						expect.equal(now - 1000, Events.FIRST_EVENT_SECONDS)
					end
					expect.truthy(view.eventId ~= previousId)
					expect.equal(view.eventEndsAt - now, Events.defs[view.eventId].seconds)
					expect.truthy(table.find(view.news, "event"))
					current, startedAt, previousId = view, now, view.eventId
					total += 1
				end
			else
				expect.falsy(table.find(view.news, "event"))
			end
		end)
		expect.truthy(total > 20)
	end)

	t.test("events go where the players are", function()
		local random, seen = generator(6), {}
		for _ = 1, 3000 do
			local zone = Sky.pickZone({ CoralReef = 3, KelpForest = 1 }, random)
			seen[zone] = (seen[zone] or 0) + 1
		end
		expect.near(seen.CoralReef / 3000, 0.75, 0.05)
		expect.equal(seen.CoralReef + seen.KelpForest, 3000)
		expect.equal(Sky.pickZone({}, random), "SunnyShallows")
		expect.equal(Sky.pickZone({ Nowhere = 4, CrystalAbyss = -2 }, random), "SunnyShallows")
		for _, zoneId in Zones.ORDER do
			expect.equal(Sky.pickZone({ [zoneId] = 1 }, always(1)), "SunnyShallows")
			expect.equal(Sky.pickZone({ [zoneId] = 1 }, always(0.999)), zoneId)
		end
	end)

	t.test("overrides force night, day, rain and an event", function()
		local sky = Sky.new(0)
		local view = Sky.step(sky, 1, always(0.99), {}, { night = true, rain = true, event = "GlowTide" })
		expect.equal(view.night, true)
		expect.equal(view.clockTime, 0)
		expect.equal(view.rain, true)
		expect.equal(view.eventId, "GlowTide")
		expect.equal(view.eventEndsAt, 1 + Events.defs.GlowTide.seconds)
		view = Sky.step(sky, 2, always(0.99), {}, { night = false })
		expect.equal(view.night, false)
		expect.equal(view.rain, false)
		expect.equal(view.eventId, "GlowTide")
		view = Sky.step(sky, 3, always(0), {}, { event = "Migration" })
		expect.equal(view.eventId, "Migration")
	end)

	t.test("an unknown forced event is ignored", function()
		local view = Sky.step(Sky.new(0), 1, always(0.5), {}, { event = "Kraken" })
		expect.falsy(view.eventId)
		expect.equal(view.eventEndsAt, 0)
	end)

	t.test("a long stall does not break the schedule", function()
		local sky = Sky.new(0)
		Sky.step(sky, 1, generator(8), {})
		local view = Sky.step(sky, 10 ^ 7, generator(8), {})
		expect.truthy(view.eventId)
		expect.truthy(view.eventEndsAt > 10 ^ 7)
	end)
end
