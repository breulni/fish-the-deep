-- The sums behind the collection book.
return function(t)
	local shared = game:GetService("ReplicatedStorage").Shared
	local BookMath = require(shared.BookMath)
	local Format = require(shared.Format)
	local FishMath = require(shared.FishMath)
	local Species = require(shared.config.Species)
	local Zones = require(shared.config.Zones)
	local expect = t.expect

	local function fill(index, zoneId, count)
		for i = 1, count do
			index[Species.byZone[zoneId][i]] = { n = 1, w = 1, m = {} }
		end
		return index
	end

	t.test("progress per zone and total", function()
		local index = fill(fill({}, "SunnyShallows", 7), "CoralReef", 2)
		expect.equal(BookMath.zoneProgress(index, "SunnyShallows"), 7)
		expect.equal(select(2, BookMath.zoneProgress(index, "SunnyShallows")), 12)
		local found, total = BookMath.total(index)
		expect.equal(found, 9)
		expect.equal(total, 60)
	end)

	t.test("nil and broken profiles count as empty", function()
		for _, bad in { false, 5, "x", {}, { index = 3, pages = "no" } } do
			local data = bad or nil
			expect.equal(BookMath.pageState(data, "CoralReef"), "incomplete")
			expect.falsy(BookMath.unlocked(data, "CoralReef"))
			expect.truthy(BookMath.unlocked(data, "SunnyShallows"))
		end
		expect.equal(BookMath.total(nil), 0)
		expect.equal(BookMath.mutationTotal(nil), 0)
		expect.equal(BookMath.entry({ PebbleMinnow = true }, "PebbleMinnow"), nil)
		expect.equal(BookMath.mutationTotal({ PebbleMinnow = { n = 1 } }), 0)
	end)

	t.test("mutations: abyssal only counts in the deep zones", function()
		expect.falsy(BookMath.mutationPossible("SunnyShallows", "Abyssal"))
		expect.truthy(BookMath.mutationPossible("CrystalAbyss", "Abyssal"))
		local index = { PebbleMinnow = { n = 2, w = 1, m = { Golden = true, Abyssal = true } } }
		local found, total = BookMath.mutationTotal(index)
		expect.equal(found, 1)
		expect.equal(total, 3 * 12 * 3 + 2 * 12 * 4)
	end)

	t.test("next missing species skips fish that cannot bite now", function()
		local list = Species.byZone.SunnyShallows
		expect.equal(BookMath.nextMissing({}, "SunnyShallows"), list[1])
		expect.equal(BookMath.nextMissing(fill({}, "SunnyShallows", 12), "SunnyShallows"), nil)
		local index = fill({}, "SunnyShallows", 12)
		local night, any
		for _, id in list do
			if Species.defs[id].when == "night" then
				night = night or id
			elseif not Species.defs[id].when then
				any = id
			end
		end
		index[night], index[any] = nil, nil
		expect.equal(BookMath.nextMissing(index, "SunnyShallows", { night = false }), any)
		index[any] = { n = 1 }
		expect.equal(BookMath.nextMissing(index, "SunnyShallows", { night = false }), night)
	end)

	t.test("a page can be claimed only when full and not claimed yet", function()
		local data = { index = fill({}, "KelpForest", 11), pages = {} }
		expect.equal(BookMath.pageState(data, "KelpForest"), "incomplete")
		fill(data.index, "KelpForest", 12)
		expect.equal(BookMath.pageState(data, "KelpForest"), "claimable")
		data.pages.KelpForest = true
		expect.equal(BookMath.pageState(data, "KelpForest"), "claimed")
	end)

	t.test("a locked zone names its requirements", function()
		local data = { zones = { CoralReef = true } }
		expect.equal(BookMath.requirement(data, "CoralReef", Format.commas), nil)
		local text = BookMath.requirement(data, "KelpForest", Format.commas) :: string
		expect.truthy(string.find(text, "Coral Reef", 1, true))
		expect.truthy(string.find(text, "level 12", 1, true))
		expect.truthy(string.find(text, "12,000", 1, true))
	end)

	t.test("value range, one in N and hints", function()
		local low, high = BookMath.valueRange("PebbleMinnow")
		expect.equal(low, 5)
		expect.equal(high, 15)
		expect.equal(select(2, BookMath.valueRange("PebbleMinnow", 2)), 30)
		expect.equal(BookMath.oneIn(FishMath.mutationChances("SunnyShallows").Albino), 333)
		expect.equal(BookMath.oneIn(FishMath.mutationChances("CrystalAbyss", 3).Abyssal), 1667)
		expect.equal(BookMath.whenShort("fullMoon"), "Moon")
		expect.equal(BookMath.whenShort(nil), nil)
		expect.equal(BookMath.whenText(nil), "Bites at any time")
	end)

	t.test("the odds shown per zone and bait add up to 100", function()
		for _, zoneId in Zones.ORDER do
			for _, luck in { 0, 50, 100 } do
				local sum = 0
				for _, percent in FishMath.odds(zoneId, luck) do
					sum += percent
				end
				expect.near(sum, 100, 1e-6)
			end
		end
	end)
end
