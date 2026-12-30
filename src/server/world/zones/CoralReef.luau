-- Coral Reef: a stilt village in a tropical lagoon, between limestone stacks and arches, with an old ship on the reef.
local WorldKit = require(script.Parent.Parent.WorldKit)
local ReefCoral = require(script.Parent.Parent.parts.ReefCoral)
local ReefLand = require(script.Parent.Parent.parts.ReefLand)
local ReefVillage = require(script.Parent.Parent.parts.ReefVillage)
local ReefWreck = require(script.Parent.Parent.parts.ReefWreck)

local DECK = 3
local PALM = Color3.fromRGB(176, 184, 146)
local TREE = Color3.fromRGB(214, 214, 190)

-- Sand islets and reef flats: x, z, radius, height of the top.
local MOUNDS = {
	{ 116, -40, 24, 4.5 },
	{ 122, 62, 28, 5.5 },
	{ -150, 74, 18, 4 },
	{ -118, -52, 34, -5 }, -- the wreck lies here
	{ -88, 14, 14, -5 },
	{ -70, 60, 12, -6 },
	{ -66, -112, 14, -5 },
	{ 66, 156, 16, -5 },
	{ -90, 176, 18, -4 },
	{ 90, -140, 16, -5 },
	{ -68, 262, 14, -5 },
	{ 74, -250, 14, -5 },
}

local function rocks()
	local stack, arch = ReefLand.stack, ReefLand.arch
	return {
		-- West: what you see when you arrive.
		stack(-236, -100, 27, 92, 1.3),
		stack(-268, 10, 36, 122, 2.7),
		stack(-300, 104, 30, 84, 3.1),
		stack(-206, 154, 22, 66, 4.6),
		stack(-168, -196, 25, 78, 5.2),
		stack(-300, -196, 32, 104, 6.9),
		stack(-116, 236, 20, 56, 7.4),
		stack(-88, 112, 9, 24, 8.8),
		stack(-104, -300, 18, 48, 9.5),
		-- East: the wall behind the village.
		stack(176, -84, 27, 84, 10.2),
		stack(238, 6, 38, 124, 11.6),
		stack(190, 118, 24, 70, 12.1),
		stack(136, 208, 21, 60, 13.7),
		stack(262, -172, 32, 98, 14.3),
		stack(290, 150, 30, 90, 15.8),
		stack(126, -232, 20, 56, 16.4),
		stack(104, 300, 17, 44, 17.9),
		-- The big arch spans the boat lane, the small one frames the view.
		arch(Vector3.new(-92, 0, -172), Vector3.new(94, 0, -166), 66, 14, 18.2),
		arch(Vector3.new(-196, 0, 34), Vector3.new(-172, 0, 122), 44, 10, 19.4),
	}
end

local function build(folder: Instance, center: Vector3)
	local rng = Random.new(20)
	local function at(x: number, y: number, z: number): Vector3
		return center + Vector3.new(x, y, z)
	end
	local function bed(x: number, z: number): number
		return ReefLand.bed(x - center.X, z - center.Z, MOUNDS)
	end
	local function ground(x: number, z: number): Vector3
		return at(x, ReefLand.bed(x, z, MOUNDS), z)
	end
	local village = WorldKit.folder("Village", folder)
	local reef = WorldKit.folder("Reef", folder)
	local wreck = WorldKit.folder("Wreck", folder)

	local cliffs = rocks()
	ReefLand.build(center, MOUNDS, cliffs)

	-- Main deck, walkways along the lane with fishing decks at both ends, one deck across the lane.
	ReefVillage.deck(village, at(78, DECK, 6), 40, 60, "z")
	ReefVillage.deck(village, at(72, DECK, -52), 8, 56, "z")
	ReefVillage.deck(village, at(70, DECK, -92), 26, 24, "z")
	ReefVillage.deck(village, at(72, DECK, 64), 8, 56, "z")
	ReefVillage.deck(village, at(68, DECK, 102), 24, 22, "z")
	ReefVillage.deck(village, at(120, DECK, 20), 44, 8, "x")
	ReefVillage.deck(village, at(149, DECK, 20), 16, 28, "z")
	ReefVillage.deck(village, at(-68, DECK - 1, 40), 18, 18, "z")
	ReefVillage.deck(village, at(63, 1.2, -26), 16, 10, "x")
	ReefVillage.ramp(village, at(58, DECK, -14), Vector3.new(-1, 0, 0), 7)
	ReefVillage.ramp(village, at(98, DECK, -14), Vector3.new(1, 0, 0), 7)
	ReefVillage.ramp(village, at(57, DECK, -92), Vector3.new(-1, 0, 0), 8)
	ReefVillage.ramp(village, at(68, DECK, 113), Vector3.new(0, 0, 1), 8)
	ReefVillage.ramp(village, at(-59, DECK - 1, 40), Vector3.new(1, 0, 0), 8)
	ReefVillage.ramp(village, at(63, DECK, -24), Vector3.new(0, 0, -1), 6)

	WorldKit.arrival(CFrame.lookAt(at(70, DECK + 0.5, 6), at(0, DECK + 0.5, 6)), village)

	local market =
		ReefVillage.stall(village, CFrame.lookAt(at(86, DECK, 28), at(72, DECK, 12)), "Market", "Fish Market")
	WorldKit.tag(market, "Market")
	WorldKit.station(market, "Market", "Sell", "Fish Market")
	local shop =
		ReefVillage.stall(village, CFrame.lookAt(at(90, DECK, -7), at(72, DECK, 2)), "Tackle", "Tackle Shop")
	WorldKit.station(shop, "Shop", "Open", "Tackle Shop")
	local map = ReefVillage.chart(village, CFrame.lookAt(at(76.5, DECK, -21), at(70, DECK, 0)))
	WorldKit.station(map, "Map", "Open", "Sea Map")

	-- Boats tie up here: the front faces the open lane.
	local dock = WorldKit.part({
		Name = "BoatDock",
		Size = Vector3.new(16, 1, 6),
		CFrame = CFrame.lookAt(at(52, 0, -26), at(0, 0, -26)),
		Color = Color3.fromRGB(104, 88, 72),
		Material = Enum.Material.WoodPlanks,
		Parent = village,
	})
	dock:SetAttribute("ZoneId", "CoralReef")
	WorldKit.tag(dock, "BoatDock")
	ReefVillage.gate(village, CFrame.lookAt(at(60, DECK, 37), at(20, DECK, 0)), 15, 13, "Coral Reef")

	ReefVillage.rail(village, at(98, DECK, -4), at(98, DECK, 15))
	ReefVillage.rail(village, at(98, DECK, 25), at(98, DECK, 35))
	ReefVillage.rail(village, at(75.6, DECK, -26), at(75.6, DECK, -78))
	ReefVillage.rail(village, at(75.6, DECK, 38), at(75.6, DECK, 90))
	ReefVillage.rail(village, at(100, DECK, 23.6), at(140, DECK, 23.6))

	-- Houses: x, z, turn, height, mesh.
	local houses = {
		{ 110, 46, -120, 27, "Hut" },
		{ 134, 52, 170, 21, "Shack" },
		{ 155, 43, 200, 25, "Hut" },
		{ 116, -26, 0, 21, "Shack" },
		{ 90, -62, 80, 23, "Hut" },
		{ 93, 83, 110, 24, "Hut" },
		{ 97, -100, 70, 22, "Hut" },
	}
	for _, house in houses do
		ReefVillage.hut(village, at(house[1], 0, house[2]), house[3], house[4], house[5])
	end

	local lamps = {
		{ 59.5, 22, 40, 22, true },
		{ 59.5, -8, 40, -8, true },
		{ 96, 17, 80, 17, true },
		{ 69, -50, 40, -50, true },
		{ 69, 66, 40, 66, true },
		{ 58.5, -102, 40, -102, true },
		{ 57.5, 108, 40, 108, true },
		{ 142.5, 8, 120, 8, true },
		{ 120, 16.4, 120, 40, true },
		{ -75.5, 32.5, 0, 40, true },
	}
	for _, lamp in lamps do
		local y = if lamp[1] < 0 then DECK - 1 else DECK
		ReefVillage.lantern(village, at(lamp[1], y, lamp[2]), at(lamp[3], y, lamp[4]), lamp[5])
	end

	ReefVillage.props(village, at, DECK)

	ReefWreck.build(wreck, CFrame.lookAt(at(-124, -8, -44), at(-88, -8, 4)))

	-- Coral gardens: x, z, radius, number of colonies. The first ones lie in clear view of the decks.
	for _, spot in
		{
			{ -84, 14, 20, 16 },
			{ 52, 44, 9, 9 },
			{ 54, -52, 10, 9 },
			{ -66, 66, 14, 9 },
			{ -92, -76, 20, 13 },
			{ -66, -116, 13, 9 },
			{ 98, -118, 16, 5 },
			{ 58, 134, 13, 9 },
			{ 104, 8, 7, 5 },
			{ -84, 176, 16, 6 },
			{ 88, -144, 12, 4 },
		}
	do
		ReefCoral.garden(reef, rng, at(spot[1], 0, spot[2]), spot[3], spot[4], bed)
	end

	-- Palms on the islets and between the huts: x, z, height.
	for _, palm in
		{
			{ 104, -48, 30 },
			{ 124, -34, 36 },
			{ 130, -50, 27 },
			{ 138, 66, 38 },
			{ 118, 74, 31 },
			{ 104, 62, 34 },
			{ 134, 78, 26 },
			{ -154, 72, 32 },
			{ -146, 82, 25 },
		}
	do
		ReefCoral.place(reef, rng, "Palm", ground(palm[1], palm[2]), palm[3], PALM, 8)
	end
	-- Windswept trees on the rocks, larger on the far stacks so they still read from the water.
	for _, rock in cliffs do
		local middle, spread = (rock.min + rock.max) / 2, (rock.max.X - rock.min.X) * 0.13
		for index = 1, if rock.max.Y > 90 then 2 else 1 do
			local angle = rng:NextNumber(0, 6.28)
			local x = middle.X + math.cos(angle) * spread * index * 0.7
			local z = middle.Z + math.sin(angle) * spread * index * 0.7
			local top = ReefLand.top(rock, x, z)
			if top and top > 34 then
				local height = rng:NextNumber(11, 17)
				ReefCoral.place(reef, rng, "Tree", at(x, top - 0.5, z), height, TREE, 9)
			end
		end
	end
end

return { build = build }
