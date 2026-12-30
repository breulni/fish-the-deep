-- The starting island: a fishing village, a long pier towards the open sea and every station close to spawn.
local parts = script.Parent.Parent.parts
local WorldKit = require(script.Parent.Parent.WorldKit)
local Horizon = require(parts.ShallowsHorizon)
local Icons = require(parts.ShallowsIcons)
local Land = require(parts.ShallowsLand)
local Props = require(parts.ShallowsProps)

local DECK = 3 -- walking height of every deck; the water surface is at 0
local WOOD = Color3.fromRGB(184, 128, 78)
local WOOD_LIGHT = Color3.fromRGB(204, 150, 94)
local DARK = Color3.fromRGB(96, 62, 46)
local ROPE = Color3.fromRGB(232, 206, 150)
local WHITE = Color3.fromRGB(250, 250, 245)

local folder: Instance
local center: Vector3

local function at(x: number, y: number, z: number): Vector3
	return center + Vector3.new(x, y, z)
end

-- On the ground at (x, z), with the front looking at (towardX, towardZ).
local function facing(x: number, z: number, towardX: number, towardZ: number): CFrame
	return CFrame.lookAt(at(x, DECK, z), at(towardX, DECK, towardZ))
end

-- Planks between two points at deck height, with stilts below.
local function deck(from: Vector3, to: Vector3, width: number)
	local along = CFrame.lookAt(from, to)
	local length = (to - from).Magnitude
	local count = math.ceil(length / 4.5)
	local step = length / count
	for index = 1, count do
		local color = if index % 2 == 0 then WOOD else WOOD_LIGHT
		local plank = along * CFrame.new(0, -0.5, -(index - 0.5) * step)
		Props.part(folder, plank, Vector3.new(width, 1, step), color, { Material = Enum.Material.WoodPlanks })
	end
	for distance = 3, length, 14 do
		for _, side in { -1, 1 } do
			local top = along * CFrame.new(side * (width / 2 - 0.8), -1, -distance)
			Props.pole(folder, CFrame.new(top.Position - Vector3.new(0, 7, 0)), 14, 1.5, DARK, true)
		end
	end
end

local function rope(from: Vector3, to: Vector3)
	local count = math.max(1, math.ceil((to - from).Magnitude / 9))
	for index = 0, count do
		local base = from:Lerp(to, index / count)
		Props.pole(folder, CFrame.new(base + Vector3.new(0, 1.6, 0)), 3.2, 0.8, DARK)
	end
	local middle = CFrame.lookAt((from + to) / 2, to) + Vector3.new(0, 2.7, 0)
	Props.decor(folder, middle, Vector3.new(0.3, 0.3, (to - from).Magnitude), ROPE)
end

local function ladder(x: number, z: number)
	Props.part(folder, CFrame.new(at(x, -1.1, z)), Vector3.new(2, 8, 2), DARK, { ClassName = "TrussPart" })
end

-- A sign with its floating icon; `cf` is on the ground and faces the reader.
local function signpost(
	cf: CFrame,
	text: string,
	color: Color3,
	height: number,
	icon: (Instance, CFrame) -> ()
)
	WorldKit.sign(text, cf * CFrame.new(0, height, 0), Vector3.new(11, 2.6, 0.5), color, folder)
	icon(folder, cf * CFrame.new(0, height + 4, 0))
end

local function stall(
	cf: CFrame,
	title: string,
	color: Color3,
	shirt: Color3,
	icon: (Instance, CFrame) -> ()
): BasePart
	local counter = Props.part(folder, cf * CFrame.new(0, 1.6, -2), Vector3.new(10, 3.2, 2.4), color)
	Props.part(folder, cf * CFrame.new(0, 3.4, -2), Vector3.new(10.8, 0.5, 3), WOOD_LIGHT)
	for _, side in { -1, 1 } do
		for _, z in { -3, 3 } do
			Props.pole(folder, cf * CFrame.new(side * 5, 4, z), 8, 0.6, DARK, true)
		end
	end
	for stripe = -3, 2 do
		local x = (stripe + 0.5) * 1.9
		local shade = if stripe % 2 == 0 then WHITE else color
		local awning = cf * CFrame.new(x, 8.2, 0) * CFrame.Angles(math.rad(10), 0, 0)
		Props.decor(folder, awning, Vector3.new(1.9, 0.4, 8), shade)
		Props.blob(folder, cf * CFrame.new(x, 7.2, -3.9), Vector3.new(1.9, 1.4, 0.4), shade)
	end
	Props.villager(folder, cf * CFrame.new(0, 0, 0.8), shirt, color)
	WorldKit.sign(title, cf * CFrame.new(0, 10.2, -3), Vector3.new(11, 2.6, 0.5), color, folder)
	icon(folder, cf * CFrame.new(0, 14, -3))
	return counter
end

local function pier()
	deck(at(0, DECK, 70), at(0, DECK, 42), 56)
	deck(at(0, DECK, 103), at(0, DECK, 70), 16)
	for _, side in { -1, 1 } do
		rope(at(side * 7.5, DECK, 100), at(side * 7.5, DECK, 71))
		rope(at(side * 8, DECK, 69.5), at(side * 27.5, DECK, 69.5))
		Props.lantern(folder, at(side * 9.5, DECK, 69), true)
		Props.lantern(folder, at(side * 27, DECK, 43), true)
		Props.lantern(folder, at(side * 7.5, DECK, 88), false)
		ladder(side * 10, 41)
		-- little bollards mark the open fishing edge without blocking a cast
		for _, x in { 5, 16 } do
			Props.pole(folder, CFrame.new(at(side * x, DECK + 0.3, 42.6)), 0.8, 1.2, ROPE)
		end
	end
	ladder(29, 60)
	rope(at(27.5, DECK, 44), at(27.5, DECK, 69))
	Props.barrel(folder, at(25, DECK, 66))
	Props.barrel(folder, at(22.5, DECK, 67.5))
	Props.part(
		folder,
		CFrame.new(at(-24.5, DECK + 1.2, 67)) * CFrame.Angles(0, 0.3, 0),
		Vector3.new(2.4, 2.4, 2.4),
		WOOD
	)

	local market = stall(
		facing(19, 51, 3, 66),
		"FISH MARKET",
		Color3.fromRGB(240, 110, 70),
		Color3.fromRGB(70, 160, 220),
		Icons.fish
	)
	market.Name = "Market"
	WorldKit.tag(market, "Market")
	WorldKit.station(market, "Market", "Sell", "Fish Market")
	local shop = stall(
		facing(-19, 51, -3, 66),
		"GEAR SHOP",
		Color3.fromRGB(50, 150, 230),
		Color3.fromRGB(230, 90, 90),
		Icons.rod
	)
	shop.Name = "GearShop"
	WorldKit.station(shop, "Shop", "Shop", "Gear Shop")
end

local function boatDock()
	deck(at(-28, DECK, 62), at(-68, DECK, 62), 8)
	deck(at(-60, 1.9, 58), at(-60, 1.9, 55), 14)
	local dock = Props.part(folder, CFrame.new(at(-60, 0.2, 52)), Vector3.new(14, 1.2, 6), WOOD_LIGHT, {
		Name = "BoatDock",
		Material = Enum.Material.WoodPlanks,
	})
	dock:SetAttribute("ZoneId", "SunnyShallows")
	WorldKit.tag(dock, "BoatDock")
	for _, side in { -1, 1 } do
		Props.pole(folder, CFrame.new(at(-60 + side * 8, 0.5, 52)), 5, 1.4, DARK, true)
		Props.blob(
			folder,
			CFrame.new(at(-60 + side * 8, 3.2, 52)),
			Vector3.new(2, 1.4, 2),
			Color3.fromRGB(230, 70, 60)
		)
	end
	local cf = facing(-60, 65, -40, 80)
	local post = Props.part(folder, cf * CFrame.new(0, 2, 0), Vector3.new(1, 4, 1), DARK)
	WorldKit.station(post, "Map", "Open map", "Boat Dock")
	signpost(cf, "BOAT DOCK", Color3.fromRGB(40, 160, 170), 5.2, Icons.boat)
end

local function quests()
	local cf = facing(-21, 111, -4, 96)
	local board = Props.part(folder, cf * CFrame.new(0, 4, 0), Vector3.new(10, 5.4, 0.8), DARK)
	for index, x in { -3, 0, 3 } do
		local note = cf * CFrame.new(x, 4 + (index % 2) * 0.4, -0.5) * CFrame.Angles(0, 0, (index - 2) * 0.08)
		Props.decor(folder, note, Vector3.new(2.3, 3, 0.2), Color3.fromRGB(255, 244, 205))
		Props.decor(
			folder,
			note * CFrame.new(0, 1.1, -0.15),
			Vector3.new(0.5, 0.5, 0.2),
			Color3.fromRGB(230, 70, 70)
		)
	end
	for _, side in { -1, 1 } do
		Props.pole(folder, cf * CFrame.new(side * 5.4, 4, 0), 8, 0.9, WOOD, true)
	end
	WorldKit.station(board, "Quests", "Read", "Quest Board")
	signpost(cf, "QUESTS", Color3.fromRGB(150, 90, 220), 8.4, Icons.exclaim)
end

local function daily()
	local cf = facing(21, 111, 4, 96)
	local red = Color3.fromRGB(214, 66, 92)
	local gold = Color3.fromRGB(255, 200, 50)
	local chest = Props.part(folder, cf * CFrame.new(0, 1.7, 0), Vector3.new(6, 3.4, 4), red)
	Props.decor(
		folder,
		cf * CFrame.new(0, 3.4, 0),
		Vector3.new(6, 4, 4),
		red,
		{ Shape = Enum.PartType.Cylinder }
	)
	for _, x in { -2.2, 2.2 } do
		Props.decor(folder, cf * CFrame.new(x, 1.7, 0), Vector3.new(0.6, 3.5, 4.2), gold)
		Props.decor(
			folder,
			cf * CFrame.new(x, 3.4, 0),
			Vector3.new(0.6, 4.2, 4.2),
			gold,
			{ Shape = Enum.PartType.Cylinder }
		)
	end
	Props.decor(folder, cf * CFrame.new(0, 3, -2.1), Vector3.new(1.3, 1.5, 0.4), gold)
	WorldKit.station(chest, "Daily", "Open", "Daily Gift")
	signpost(cf, "DAILY GIFT", Color3.fromRGB(230, 80, 130), 7.6, Icons.gift)
end

local function book()
	local cf = facing(24, 135, 2, 118)
	local stand = Props.part(folder, cf * CFrame.new(0, 1.7, 0), Vector3.new(1.6, 3.4, 1.6), DARK)
	local open = cf * CFrame.new(0, 3.8, 0) * CFrame.Angles(math.rad(-25), 0, 0)
	for _, side in { -1, 1 } do
		local page = open * CFrame.new(side * 1.5, 0, 0) * CFrame.Angles(0, 0, side * 0.12)
		Props.decor(folder, page, Vector3.new(3, 0.4, 3.6), Color3.fromRGB(62, 110, 220))
		Props.decor(folder, page * CFrame.new(0, 0.3, 0), Vector3.new(2.7, 0.25, 3.2), WHITE)
	end
	WorldKit.station(stand, "Book", "Open", "Fish Book")
	signpost(cf, "FISH BOOK", Color3.fromRGB(62, 110, 220), 7, Icons.book)
end

local function tournament()
	local cf = facing(-19, 137, -4, 108)
	local board =
		Props.part(folder, cf * CFrame.new(0, 6.5, 0), Vector3.new(12, 8, 0.6), Color3.fromRGB(28, 44, 86), {
			Name = "TournamentBoard",
		})
	WorldKit.tag(board, "TournamentBoard")
	for _, side in { -1, 1 } do
		Props.pole(folder, cf * CFrame.new(side * 6.6, 5.5, 0), 11, 1.1, WOOD, true)
		Props.decor(
			folder,
			cf * CFrame.new(0, 6.5 + side * 4.3, 0),
			Vector3.new(13, 0.6, 0.9),
			Color3.fromRGB(255, 196, 44)
		)
	end
	local podium = Props.part(
		folder,
		cf * CFrame.new(0, 1.1, -3),
		Vector3.new(4, 2.2, 2.4),
		Color3.fromRGB(255, 196, 44)
	)
	WorldKit.station(podium, "Tournament", "View", "Tournament")
	signpost(cf, "TOURNAMENT", Color3.fromRGB(220, 150, 30), 12.4, Icons.trophy)
end

return {
	build = function(zoneFolder: Instance, zoneCenter: Vector3)
		folder, center = zoneFolder, zoneCenter
		Land.build(folder, center)
		pier()
		boatDock()
		quests()
		daily()
		book()
		tournament()
		-- towards the aquarium hall, which starts at x = 120
		deck(at(38, DECK, 120), at(120, DECK, 60), 10)
		rope(at(48, DECK, 107), at(116, DECK, 57))
		rope(at(58, DECK, 115), at(116, DECK, 69))
		Horizon.build(folder, center)
		WorldKit.arrival(CFrame.new(at(0, DECK + 0.5, 56)), folder)
	end,
}
