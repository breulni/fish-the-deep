-- Kelp Forest: twilight between giant kelp. The landing is on the west side of the boat lane.
local WorldKit = require(script.Parent.Parent.WorldKit)
local KelpPlants = require(script.Parent.Parent.parts.KelpPlants)
local KelpWalk = require(script.Parent.Parent.parts.KelpWalk)

local DECK = 3

local function build(folder: Instance, center: Vector3)
	local rng = Random.new(31)
	local function at(x: number, y: number, z: number): Vector3
		return center + Vector3.new(x, y, z)
	end
	local walk = WorldKit.folder("Walkways", folder)
	local forest = WorldKit.folder("Forest", folder)

	-- The landing and four hidden spots, linked by rope bridges.
	KelpWalk.platform(walk, at(-78, DECK, 0), 23)
	KelpWalk.platform(walk, at(-86, DECK, -66), 14)
	KelpWalk.platform(walk, at(-84, DECK, 70), 14)
	KelpWalk.platform(walk, at(-158, DECK, -52), 11)
	KelpWalk.platform(walk, at(-150, DECK, 54), 11)
	KelpWalk.platform(walk, at(78, DECK, -40), 12)
	KelpWalk.bridge(walk, at(-81, DECK, -21), at(-85, DECK, -53), 7)
	KelpWalk.bridge(walk, at(-80, DECK, 21), at(-83, DECK, 57), 7)
	KelpWalk.bridge(walk, at(-99, DECK, -65), at(-148, DECK, -55), 6)
	KelpWalk.bridge(walk, at(-96, DECK, 68), at(-140, DECK, 57), 6)
	KelpWalk.ramp(walk, at(-78, DECK, 22.5), Vector3.new(1, 0, 1).Unit, 7)
	KelpWalk.ramp(walk, at(-72, DECK, -67), Vector3.new(1, 0, 0), 7)
	KelpWalk.ramp(walk, at(-70, DECK, 70), Vector3.new(1, 0, 0), 7)
	KelpWalk.ramp(walk, at(-169, DECK, -52), Vector3.new(-1, 0, 0), 7)
	KelpWalk.ramp(walk, at(66.5, DECK, -40), Vector3.new(-1, 0, 0), 8)

	WorldKit.arrival(CFrame.lookAt(at(-67, DECK + 0.5, 0), at(0, DECK + 0.5, 0)), walk)

	local market = KelpWalk.stall(
		walk,
		CFrame.lookAt(at(-78, DECK, 15), at(-72, DECK, 0)),
		Color3.fromRGB(214, 140, 56),
		"Fish Market"
	)
	WorldKit.tag(market, "Market")
	WorldKit.station(market, "Market", "Sell", "Fish Market")
	local shop = KelpWalk.stall(
		walk,
		CFrame.lookAt(at(-78, DECK, -15), at(-72, DECK, 0)),
		Color3.fromRGB(62, 150, 122),
		"Tackle Shop"
	)
	WorldKit.station(shop, "Shop", "Open", "Tackle Shop")
	local map = KelpWalk.stall(
		walk,
		CFrame.lookAt(at(-95, DECK, 0), at(-70, DECK, 0)),
		Color3.fromRGB(106, 92, 170),
		"Sea Map"
	)
	WorldKit.station(map, "Map", "Open", "Sea Map")

	for _, spot in
		{
			{ -59, -12 },
			{ -59, 12 },
			{ -89, -72 },
			{ -87, 76 },
			{ -160, -59 },
			{ -152, 61 },
			{ 83, -47 },
		}
	do
		KelpWalk.lamp(walk, at(spot[1], DECK, spot[2]))
	end

	local dock = WorldKit.part({
		Name = "BoatDock",
		Size = Vector3.new(16, 1, 8),
		CFrame = CFrame.lookAt(at(-53, 0.2, 36), at(0, 0.2, 36)),
		Color = Color3.fromRGB(122, 88, 58),
		Material = Enum.Material.WoodPlanks,
		Parent = walk,
	})
	dock:SetAttribute("ZoneId", "KelpForest")
	WorldKit.tag(dock, "BoatDock")
	KelpWalk.bridge(walk, at(-70, DECK, 19), at(-56, 1.2, 33), 6)
	KelpPlants.lantern(forest, at(-55, 6, 45), true)
	KelpPlants.rod(forest, at(-55, -12, 45), at(-55, 5, 45), 0.8, Color3.fromRGB(78, 56, 42))

	-- A gate of two tall stems with a name board across the lane, high above the boats.
	for _, x in { -54, 54 } do
		KelpPlants.stem(forest, rng, at(x, 0, 150), 74, 6, 30)
	end
	WorldKit.sign(
		"Kelp Forest",
		CFrame.lookAt(at(0, 40, 150), at(0, 40, 300)),
		Vector3.new(36, 8, 0.8),
		Color3.fromRGB(46, 104, 66),
		forest
	)
	KelpPlants.rod(forest, at(-54, 45, 150), at(54, 45, 150), 0.6, Color3.fromRGB(176, 150, 104))
	for _, x in { -30, 0, 30 } do
		KelpPlants.lantern(forest, at(x, 34, 150), x == 0)
	end

	-- Stems that carry a platform: x, z, height.
	for _, item in
		{
			{ -104, 10, 112 },
			{ -101, -74, 90 },
			{ -98, 82, 96 },
			{ -171, -44, 78 },
			{ -163, 62, 84 },
			{ 91, -34, 104 },
		}
	do
		KelpPlants.stem(forest, rng, at(item[1], 0, item[2]), item[3], 8, 22)
		KelpPlants.lantern(forest, at(item[1] + 4, 14, item[2] + 3), false)
	end

	-- The forest itself: x, z, height. Near the lane first, then the far wall.
	local near = {
		{ -58, -120, 92 },
		{ -66, -200, 110 },
		{ -60, -290, 80 },
		{ -62, 118, 86 },
		{ -70, 215, 104 },
		{ -56, 300, 72 },
		{ 60, 40, 100 },
		{ 56, -110, 118 },
		{ 72, -190, 82 },
		{ 58, -285, 96 },
		{ 66, 100, 76 },
		{ 62, 230, 112 },
		{ 104, 20, 88 },
		{ -130, -12, 98 },
		{ -122, 112, 70 },
		{ -126, -118, 116 },
		{ 116, -92, 94 },
		{ 108, 140, 108 },
	}
	for _, item in near do
		local base = at(item[1], 0, item[2])
		KelpPlants.stem(forest, rng, base, item[3], 7, 9)
		KelpPlants.float(forest, rng, base)
	end
	local far = {
		{ -200, -180, 100 },
		{ -215, 10, 120 },
		{ -195, 165, 90 },
		{ -260, -80, 110 },
		{ -250, 90, 80 },
		{ -175, -270, 118 },
		{ -165, 265, 100 },
		{ 165, -10, 115 },
		{ 180, -160, 92 },
		{ 170, 90, 100 },
		{ 245, -80, 108 },
		{ 235, 190, 86 },
		{ 160, -270, 104 },
		{ 290, -220, 96 },
		{ 150, 280, 90 },
	}
	for _, item in far do
		KelpPlants.stem(forest, rng, at(item[1], 0, item[2]), item[3], 5, 24)
	end

	for _, spot in
		{
			{ -70, 90, 34 },
			{ 68, -70, 40 },
			{ -130, -70, 30 },
			{ 80, 70, 30 },
			{ -66, -170, 36 },
			{ 120, -200, 46 },
			{ -190, 40, 40 },
			{ 70, 180, 38 },
			{ -140, 190, 44 },
		}
	do
		KelpPlants.shaft(forest, at(spot[1], 0, spot[2]), spot[3])
	end
	for _, spot in { { -110, -30 }, { -112, 52 }, { -70, -105 }, { 76, 6 }, { -158, 0 }, { 66, -150 } } do
		KelpPlants.fireflies(forest, at(spot[1], 8, spot[2]))
	end

	-- Glowing mushrooms on mossy stumps that poke out of the water.
	for index, spot in
		{ { -116, -44 }, { -110, 40 }, { -66, -96 }, { -72, 104 }, { 64, -66 }, { 92, 4 }, { -170, 20 } }
	do
		local base = at(spot[1], 0, spot[2])
		KelpPlants.rod(
			forest,
			base - Vector3.new(0, 16, 0),
			base + Vector3.new(0, 1.6, 0),
			7,
			Color3.fromRGB(62, 52, 40)
		)
		for count = 1, 3 do
			local offset = Vector3.new(math.cos(count * 2.1), 0, math.sin(count * 2.1)) * 2
			local size = rng:NextNumber(1.8, 4)
			KelpPlants.mushroom(
				forest,
				rng,
				base + offset + Vector3.new(0, 1.6, 0),
				size,
				count == 1 and index <= 6
			)
		end
	end
end

return { build = build }
