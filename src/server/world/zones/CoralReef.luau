-- Coral Reef: a dock village on the east side of the boat lane, ringed by giant coral arches and tables.
local WorldKit = require(script.Parent.Parent.WorldKit)
local ReefCoral = require(script.Parent.Parent.parts.ReefCoral)
local ReefVillage = require(script.Parent.Parent.parts.ReefVillage)

local COLORS = ReefCoral.COLORS
local SAND = Enum.Material.Sand
local DECK = 3

local function build(folder: Instance, center: Vector3)
	local rng = Random.new(20)
	local function at(x: number, y: number, z: number): Vector3
		return center + Vector3.new(x, y, z)
	end
	local village = WorldKit.folder("Village", folder)
	local reef = WorldKit.folder("Reef", folder)

	-- Main deck, three walkways with fishing pontoons, and one raft across the lane.
	ReefVillage.deck(village, at(78, DECK, 6), 40, 60, COLORS.pink)
	ReefVillage.deck(village, at(72, DECK, -52), 8, 56, COLORS.teal)
	ReefVillage.deck(village, at(70, DECK, -92), 26, 24, COLORS.teal)
	ReefVillage.deck(village, at(72, DECK, 64), 8, 56, COLORS.orange)
	ReefVillage.deck(village, at(68, DECK, 102), 24, 22, COLORS.orange)
	ReefVillage.deck(village, at(120, DECK, 20), 44, 8, COLORS.yellow)
	ReefVillage.deck(village, at(148, DECK, 20), 14, 28, COLORS.yellow)
	ReefVillage.deck(village, at(-68, DECK - 1, 40), 18, 18, COLORS.purple)
	ReefVillage.ramp(village, at(58, DECK, -14), Vector3.new(-1, 0, 0), 7)
	ReefVillage.ramp(village, at(98, DECK, -10), Vector3.new(1, 0, 0), 7)
	ReefVillage.ramp(village, at(57, DECK, -92), Vector3.new(-1, 0, 0), 8)
	ReefVillage.ramp(village, at(68, DECK, 113), Vector3.new(0, 0, 1), 8)
	ReefVillage.ramp(village, at(-59, DECK - 1, 40), Vector3.new(1, 0, 0), 8)

	ReefVillage.marker(village, at(46, 0.3, -96))
	ReefVillage.marker(village, at(52, 0.3, 122))
	ReefVillage.marker(village, at(168, 0.3, 20))
	ReefVillage.marker(village, at(-50, 0.3, 22))

	WorldKit.arrival(CFrame.lookAt(at(70, DECK + 0.5, 6), at(0, DECK + 0.5, 6)), village)

	local market = ReefVillage.stall(
		village,
		CFrame.lookAt(at(84, DECK, 27), at(70, DECK, 10)),
		COLORS.coral,
		"Fish Market"
	)
	WorldKit.tag(market, "Market")
	WorldKit.station(market, "Market", "Sell", "Fish Market")
	local shop = ReefVillage.stall(
		village,
		CFrame.lookAt(at(85, DECK, -14), at(70, DECK, 2)),
		COLORS.teal,
		"Tackle Shop"
	)
	WorldKit.station(shop, "Shop", "Open", "Tackle Shop")
	local map = ReefVillage.stall(
		village,
		CFrame.lookAt(at(70, DECK, -20), at(70, DECK, 0)),
		COLORS.purple,
		"Sea Map"
	)
	WorldKit.station(map, "Map", "Open", "Sea Map")

	ReefVillage.hut(village, at(112, 1, 52), 8, COLORS.pink)
	ReefVillage.bunting(village, at(97, DECK, -22), at(97, DECK, 34), 18)
	ReefVillage.bunting(village, at(60, DECK, -63), at(84, DECK, -40), 14)
	ReefVillage.hut(village, at(148, DECK, 28), 6, COLORS.orange)
	ReefVillage.hut(village, at(77, DECK, -99), 5.5, COLORS.yellow)

	ReefVillage.rail(village, at(98, DECK, -2), at(98, DECK, 15), COLORS.yellow)
	ReefVillage.rail(village, at(98, DECK, 25), at(98, DECK, 36), COLORS.yellow)
	ReefVillage.rail(village, at(77, DECK, -28), at(77, DECK, -78), COLORS.teal)
	ReefVillage.rail(village, at(76, DECK, 38), at(76, DECK, 90), COLORS.orange)

	-- Boats tie up here: the front faces the open lane.
	local dock = WorldKit.part({
		Name = "BoatDock",
		Size = Vector3.new(16, 1, 6),
		CFrame = CFrame.lookAt(at(52, 0, -26), at(0, 0, -26)),
		Color = COLORS.yellow,
		Material = Enum.Material.WoodPlanks,
		Parent = village,
	})
	dock:SetAttribute("ZoneId", "CoralReef")
	WorldKit.tag(dock, "BoatDock")
	ReefVillage.deck(village, at(63, 1.2, -26), 16, 10, COLORS.yellow)
	ReefVillage.ramp(village, at(63, DECK, -24), Vector3.new(0, 0, -1), 6)
	WorldKit.sign(
		"Coral Reef",
		CFrame.lookAt(at(62, 14, 36), at(20, 14, 6)),
		Vector3.new(18, 5, 0.6),
		COLORS.pink,
		village
	)
	for _, z in { 27, 45 } do
		ReefCoral.rod(village, at(62, -10, z), at(62, 12, z), 1.2, Color3.fromRGB(138, 94, 62))
	end

	-- Sandbars that peek out of the water, under and behind the village.
	for _, bar in { { 104, -24, 17 }, { 112, 52, 22 }, { 160, 44, 20 }, { -120, 70, 18 }, { 200, -90, 26 } } do
		local x, z, radius = bar[1], bar[2], bar[3]
		local terrain = workspace.Terrain
		terrain:FillCylinder(CFrame.new(at(x, -20, z)), 40, radius * 0.8, SAND)
		terrain:FillCylinder(CFrame.new(at(x, -3, z)), 8, radius, SAND)
		for index = 1, 3 do
			local angle = index * 2.3
			local spot = at(x + math.cos(angle) * radius * 0.55, 1, z + math.sin(angle) * radius * 0.55)
			if index == 1 then
				ReefCoral.fan(reef, rng, spot, 7, ReefCoral.pick(rng))
			else
				ReefCoral.branch(reef, rng, spot, rng:NextNumber(5, 9), ReefCoral.pick(rng))
			end
		end
	end

	-- Shallow reef heads with coral that shows through the water.
	local heads = {
		{ -62, -40 },
		{ -88, 4 },
		{ -64, 96 },
		{ -58, -112 },
		{ -105, 130 },
		{ -135, -20 },
		{ -60, -190 },
		{ -70, 190 },
		{ -150, -150 },
		{ 62, 160 },
		{ 100, -140 },
		{ 118, 96 },
		{ -68, 262 },
	}
	for _, head in heads do
		local position = at(head[1] + rng:NextNumber(-6, 6), -1.1, head[2] + rng:NextNumber(-8, 8))
		local radius = rng:NextNumber(9, 12)
		workspace.Terrain:FillCylinder(CFrame.new(position - Vector3.new(0, 18, 0)), 32, radius, SAND)
		ReefCoral.patch(reef, rng, position, radius * 0.8, 6.5)
		ReefCoral.glimpse(reef, rng, position, radius)
	end

	-- Arches over the lane and facing the dock: the silhouette of the zone.
	ReefCoral.arch(reef, rng, at(-72, -14, -135), at(76, -14, -135), 62, 9, COLORS.pink)
	ReefCoral.arch(reef, rng, at(-74, -14, 165), at(74, -14, 165), 52, 8, COLORS.orange)
	ReefCoral.arch(reef, rng, at(-112, -14, -55), at(-112, -14, 62), 55, 9, COLORS.purple)
	ReefCoral.arch(reef, rng, at(122, -14, -100), at(196, -14, -36), 44, 7, COLORS.coral)

	-- Table corals: x, z, height above the water, radius, colour.
	local tables = {
		{ -64, -82, 17, 13, COLORS.orange },
		{ -82, 108, 24, 16, COLORS.teal },
		{ -150, 20, 40, 24, COLORS.red },
		{ -165, -110, 30, 20, COLORS.yellow },
		{ -190, 160, 46, 26, COLORS.pink },
		{ -90, -215, 34, 20, COLORS.purple },
		{ -72, 225, 16, 12, COLORS.coral },
		{ 116, -66, 20, 14, COLORS.purple },
		{ 128, -8, 30, 17, COLORS.orange },
		{ 130, 90, 28, 18, COLORS.teal },
		{ 180, 30, 40, 22, COLORS.pink },
		{ 92, -205, 26, 17, COLORS.orange },
		{ 96, 205, 32, 19, COLORS.yellow },
		{ 235, -150, 50, 28, COLORS.red },
		{ -250, -40, 54, 30, COLORS.coral },
	}
	for _, item in tables do
		ReefCoral.table(reef, rng, at(item[1], -36, item[2]), 36 + item[3], item[4], item[5])
	end
end

return { build = build }
