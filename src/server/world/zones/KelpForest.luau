-- Kelp Forest: a drowned forest at twilight. The landing is on the west side of the boat lane and looks across the
-- water at an ancient sea gate.
local WorldKit = require(script.Parent.Parent.WorldKit)
local KelpHouse = require(script.Parent.Parent.parts.KelpHouse)
local KelpLand = require(script.Parent.Parent.parts.KelpLand)
local KelpLight = require(script.Parent.Parent.parts.KelpLight)
local KelpPlants = require(script.Parent.Parent.parts.KelpPlants)
local KelpWalk = require(script.Parent.Parent.parts.KelpWalk)

local LIBRARY = "Kelp"
local DECK = 3
local EAST, WEST = Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0)
local NORTH, SOUTH = Vector3.new(0, 0, -1), Vector3.new(0, 0, 1)

local function build(folder: Instance, center: Vector3)
	local rng = Random.new(31)
	local function at(x: number, y: number, z: number): Vector3
		return center + Vector3.new(x, y, z)
	end
	local function row(list: { { number } }): { Vector3 }
		local points = {}
		for _, item in list do
			table.insert(points, at(item[1], DECK, item[2]))
		end
		return points
	end
	local walk = WorldKit.folder("Walkways", folder)
	local forest = WorldKit.folder("Forest", folder)
	local air = WorldKit.folder("Air", folder)

	-- Banks under the walkways and drowned islets in the forest: x, z, radius, height.
	for _, item in
		{
			{ -112, 4, 17, 2.2 },
			{ -114, -34, 13, 3.2 },
			{ -112, 40, 13, 2.6 },
			{ -104, -92, 16, 3.4 },
			{ -103, 94, 16, 3 },
			{ -178, -70, 20, 4 },
			{ -172, 70, 18, 3.6 },
			{ -190, 4, 24, 5 },
			{ 104, -50, 20, 3 },
			{ 92, 18, 13, 2.4 },
			{ 148, -58, 22, 4 },
			{ 150, 28, 20, 3.4 },
			{ 86, -150, 18, 3.4 },
			{ 90, 128, 19, 3.6 },
			{ -84, -190, 18, 3.4 },
			{ -86, 200, 18, 3.2 },
			{ 92, 240, 17, 3 },
			{ 88, -260, 18, 3.4 },
		}
	do
		KelpLand.islet(rng, at(item[1], 0, item[2]), item[3], item[4])
	end
	task.wait()
	-- Cliffs in the mist: x, z, radius, height.
	for index, item in
		{
			{ -285, -40, 46, 74 },
			{ -270, 130, 42, 56 },
			{ -262, -210, 48, 84 },
			{ -230, 282, 44, 60 },
			{ 275, 60, 48, 70 },
			{ 285, -110, 50, 92 },
			{ 255, 226, 44, 62 },
			{ 235, -268, 46, 76 },
		}
	do
		KelpLand.crag(rng, at(item[1], 0, item[2]), item[3], item[4])
		if index % 2 == 0 then
			task.wait()
		end
	end

	-- Boulders at the shores and around the feet of the gate, low kelp in the shallows: x, z, height.
	for _, item in
		{
			{ -103, 34, 5 },
			{ -108, -26, 6 },
			{ -112, -104, 7 },
			{ -92, 104, 6 },
			{ 100, -26, 6 },
			{ 112, -36, 9 },
			{ 98, 30, 5 },
			{ 134, -62, 14 },
			{ 146, -78, 9 },
			{ 138, 36, 13 },
			{ 152, 48, 8 },
			{ 80, -164, 7 },
			{ 80, 142, 7 },
			{ -66, 160, 5 },
			{ -68, -148, 6 },
			{ 60, 12, 4 },
		}
	do
		KelpLand.boulders(rng, at(item[1], 0, item[2]), item[3])
	end
	for _, item in
		{
			{ -106, 18, 8 },
			{ -106, -14, 9 },
			{ -100, -40, 8 },
			{ -72, -84, 9 },
			{ -70, 88, 8 },
			{ -54, 58, 7 },
			{ -56, -40, 8 },
			{ 62, -20, 9 },
			{ 74, -60, 8 },
			{ 82, 8, 10 },
			{ 66, 70, 9 },
			{ 62, 124, 10 },
			{ -62, 128, 9 },
			{ 64, -134, 10 },
			{ -160, -36, 9 },
			{ -150, 40, 8 },
		}
	do
		KelpPlants.bush(forest, rng, at(item[1], 0, item[2]), item[3])
	end
	task.wait()

	-- The landing and the hidden spots, linked by sagging bridges.
	KelpWalk.deck(walk, rng, CFrame.new(at(-78, DECK, 0)), 46, 46)
	KelpWalk.deck(walk, rng, CFrame.new(at(-86, DECK, -66)), 26, 26)
	KelpWalk.deck(walk, rng, CFrame.new(at(-84, DECK, 70)), 26, 26)
	KelpWalk.deck(walk, rng, CFrame.new(at(-158, DECK, -52)), 20, 20)
	KelpWalk.deck(walk, rng, CFrame.new(at(-150, DECK, 54)), 20, 20)
	KelpWalk.deck(walk, rng, CFrame.new(at(80, DECK, -40)), 30, 28)
	KelpWalk.bridge(walk, rng, at(-81, DECK, -23), at(-85, DECK, -53), 7)
	KelpWalk.bridge(walk, rng, at(-80, DECK, 23), at(-83, DECK, 57), 7)
	KelpWalk.bridge(walk, rng, at(-99, DECK, -65), at(-148, DECK, -55), 6)
	KelpWalk.bridge(walk, rng, at(-97, DECK, 68), at(-140, DECK, 57), 6)
	KelpWalk.bridge(walk, rng, at(-66, DECK, 23), at(-57, 0.9, 33), 6)
	KelpWalk.ramp(walk, rng, at(-62, DECK, -23), NORTH, 7)
	KelpWalk.ramp(walk, rng, at(-93, DECK, 23), SOUTH, 7)
	KelpWalk.ramp(walk, rng, at(-73, DECK, -67), EAST, 7)
	KelpWalk.ramp(walk, rng, at(-71, DECK, 70), EAST, 7)
	KelpWalk.ramp(walk, rng, at(-168, DECK, -52), WEST, 7)
	KelpWalk.ramp(walk, rng, at(-160, DECK, 54), WEST, 7)
	KelpWalk.ramp(walk, rng, at(65, DECK, -40), WEST, 8)
	task.wait()

	-- Railings only where nobody casts: the water side of every deck stays open.
	KelpWalk.railing(walk, rng, row({ { -74, -23 }, { -67, -23 } }))
	KelpWalk.railing(walk, rng, row({ { -86, -23 }, { -101, -23 }, { -101, -8 }, { -101, 8 }, { -101, 23 } }))
	KelpWalk.railing(walk, rng, row({ { -99, -72 }, { -99, -79 }, { -86, -79 }, { -73, -79 } }))
	KelpWalk.railing(walk, rng, row({ { -97, 75 }, { -97, 83 }, { -84, 83 }, { -71, 83 } }))
	KelpWalk.railing(walk, rng, row({ { 65, -54 }, { 80, -54 }, { 95, -54 }, { 95, -40 }, { 95, -26 } }))

	WorldKit.arrival(CFrame.lookAt(at(-67, DECK + 0.5, 0), at(0, DECK + 0.5, 0)), walk)

	local market = KelpHouse.market(walk, rng, CFrame.lookAt(at(-80, DECK, 17), at(-76, DECK, 0)))
	WorldKit.tag(market, "Market")
	WorldKit.station(market, "Market", "Sell", "Fish Market")
	local shop = KelpHouse.tackle(walk, rng, CFrame.lookAt(at(-80, DECK, -17), at(-76, DECK, 0)))
	WorldKit.station(shop, "Shop", "Open", "Tackle Shop")
	local map = KelpHouse.chart(walk, rng, CFrame.lookAt(at(-96, DECK, 0), at(-70, DECK, 0)))
	WorldKit.station(map, "Map", "Open", "Sea Map")

	-- Lamps: x, z, direction of the arm in degrees, range.
	for _, item in
		{
			{ -56.5, -14, 0, 26 },
			{ -56.5, 14, 0, 26 },
			{ -97, -17, 45, 24 },
			{ -97, 17, -45, 24 },
			{ -75, -76, 0, 22 },
			{ -73, 80, 0, 22 },
			{ -166, -60, 60, 20 },
			{ -158, 62, -60, 20 },
			{ 67, -52, 180, 24 },
		}
	do
		KelpWalk.lamp(walk, rng, at(item[1], DECK, item[2]), math.rad(item[3]), item[4])
	end

	local dock = WorldKit.part({
		Name = "BoatDock",
		Size = Vector3.new(16, 1, 8),
		CFrame = CFrame.lookAt(at(-53, 0.2, 36), at(0, 0.2, 36)),
		Color = Color3.fromRGB(94, 110, 106),
		Material = Enum.Material.WoodPlanks,
		Parent = walk,
	})
	dock:SetAttribute("ZoneId", "KelpForest")
	WorldKit.tag(dock, "BoatDock")
	for _, z in { 28.5, 43.5 } do
		KelpPlants.piling(walk, rng, at(-56.6, 2, z))
	end
	KelpWalk.lamp(walk, rng, at(-56.4, 1, 42), 0, 22)

	-- The hermit lives across the water, in front of the sea gate.
	KelpHouse.hut(walk, rng, CFrame.lookAt(at(84, DECK, -43), at(66, DECK, -36)))
	KelpHouse.netRack(walk, rng, CFrame.new(at(-93, DECK, 78)), 9)
	KelpHouse.netRack(walk, rng, CFrame.new(at(-91, DECK, -76)), 10)
	KelpHouse.gear(walk, rng, CFrame.new(at(-96, DECK, -73)) * CFrame.Angles(0, 1.2, 0))
	KelpHouse.gear(walk, rng, CFrame.new(at(72, DECK, -51)))
	KelpHouse.gear(walk, rng, CFrame.new(at(-155, DECK, 61)) * CFrame.Angles(0, 0.4, 0))

	-- The landmark: an ancient gate that once closed this bay.
	WorldKit.mesh(
		LIBRARY,
		"Gate",
		CFrame.lookAt(at(150, 0, -14), at(0, 0, -4)),
		forest,
		{ height = 104, sink = 14, decor = true }
	)

	-- Two old masts and a rope across the lane, high above the boats.
	for _, x in { -52, 52 } do
		KelpPlants.log(forest, at(x, -20, 150), at(x * 1.02, 22, 149), 2.4, Color3.fromRGB(66, 74, 66))
		KelpPlants.log(forest, at(x * 1.02, 21, 149), at(x * 0.99, 46, 151), 1.9, Color3.fromRGB(74, 82, 74))
	end
	KelpWalk.rope(forest, at(-51.6, 44, 151), at(-12, 35, 150), 5)
	KelpWalk.rope(forest, at(12, 35, 150), at(51.6, 44, 151), 5)
	KelpWalk.board(
		forest,
		"Kelp Forest",
		CFrame.lookAt(at(0, 33, 150), at(0, 30, 300)) * CFrame.Angles(0, 0, math.rad(1.5)),
		Vector3.new(26, 5, 0.7)
	)
	for _, x in { -32, 32 } do
		KelpWalk.lantern(forest, at(x, 35, 150), 30)
	end

	-- Kelp along the lane: x, z, height, strands.
	for _, item in
		{
			{ -64, -120, 92, 2 },
			{ -70, -225, 112, 2 },
			{ -62, -295, 84, 2 },
			{ -66, 122, 88, 2 },
			{ -74, 235, 106, 2 },
			{ 64, 52, 104, 3 },
			{ 62, -104, 120, 3 },
			{ 74, -200, 86, 2 },
			{ 68, 104, 80, 2 },
			{ 66, 190, 114, 2 },
			{ 118, -92, 98, 2 },
			{ 112, 70, 92, 2 },
			{ -120, 24, 104, 3 },
			{ -122, -40, 84, 2 },
			{ -128, 104, 78, 2 },
			{ -126, -118, 118, 2 },
			{ -194, -110, 104, 1 },
			{ -206, 40, 122, 1 },
			{ -190, 170, 94, 1 },
			{ 196, -150, 110, 1 },
			{ 200, 96, 116, 1 },
			{ 172, 270, 96, 1 },
			{ 160, -260, 108, 1 },
			{ -160, -262, 118, 1 },
			{ -150, 266, 104, 1 },
		}
	do
		KelpPlants.stand(forest, rng, at(item[1], 0, item[2]), item[3], item[4])
	end

	-- Drowned trees on their islets: x, z, height, turn.
	for _, item in
		{
			{ -112, 6, 44, 20 },
			{ -106, -92, 50, 130 },
			{ -104, 96, 46, 250 },
			{ -178, -72, 54, 40 },
			{ -172, 72, 48, 300 },
			{ 108, -58, 52, 200 },
			{ 94, 20, 38, 80 },
			{ 88, -152, 48, 10 },
			{ 92, 130, 52, 170 },
			{ -86, 202, 46, 95 },
			{ -84, -192, 50, 320 },
		}
	do
		KelpPlants.mangrove(forest, at(item[1], 0, item[2]), item[3], item[4])
	end

	for _, spot in
		{
			{ 128, -10, 60 },
			{ 70, -78, 34 },
			{ -104, -34, 30 },
			{ 78, 78, 40 },
			{ -70, 150, 38 },
			{ -72, -160, 40 },
		}
	do
		KelpLight.shaft(air, at(spot[1], 0, spot[2]), spot[3])
	end
	for _, spot in { { 110, -10 }, { 20, 90 }, { 10, -90 }, { -120, 0 }, { 20, 220 }, { 20, -230 } } do
		KelpLight.mist(air, at(spot[1], 5, spot[2]), Vector3.new(110, 4, 90))
	end
	for _, spot in { { -108, -30 }, { -108, 44 }, { -100, -92 }, { 92, 8 }, { -168, 0 }, { 84, -76 } } do
		KelpLight.fireflies(air, at(spot[1], 8, spot[2]))
	end
end

return { build = build }
