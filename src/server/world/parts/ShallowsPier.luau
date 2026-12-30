-- The quay with its two shops, the causeway to the village, the boat landing and the bridge to the aquarium hall.
local Shared = game:GetService("ReplicatedStorage").Shared
local FishModels = require(Shared.models.FishModels)
local WorldKit = require(script.Parent.Parent.WorldKit)
local Props = require(script.Parent.ShallowsProps)

local Pier = {}

local DECK = 3 -- walking height of every deck; the water surface is at 0

local folder: Instance
local center: Vector3

local function at(x: number, y: number, z: number): Vector3
	return center + Vector3.new(x, y, z)
end

local function facing(x: number, z: number, towardX: number, towardZ: number): CFrame
	return CFrame.lookAt(at(x, DECK, z), at(towardX, DECK, towardZ))
end

local function turned(x: number, z: number, degrees: number): CFrame
	return CFrame.new(at(x, DECK, z)) * CFrame.Angles(0, math.rad(degrees), 0)
end

-- Piles under an edge that stop just below the boards.
local function supports(from: Vector3, to: Vector3, count: number)
	for index = 0, count do
		local spot = from:Lerp(to, index / count)
		Props.pile(folder, spot.X, spot.Z, center.Y, 2.4)
	end
end

local function shop(cf: CFrame, mesh: string, title: string, screen: string, action: string)
	local stall = Props.mesh(folder, mesh, cf, { height = 11.5 })
	stall.Name = if screen == "Market" then "Market" else "GearShop"
	WorldKit.station(stall, screen, action, title)
	for _, side in { -1, 1 } do
		Props.decor(folder, cf * CFrame.new(side * 3.4, 10.6, -2.6), Vector3.new(0.4, 4, 0.4), Props.TARRED)
	end
	Props.sign(folder, cf * CFrame.new(0, 12.3, -2.9), title, 8, 1.8)
	local glow = Props.decor(folder, cf * CFrame.new(0, 8.2, -3), Vector3.one * 0.4, Props.LAMPLIGHT)
	glow.Transparency = 1
	WorldKit.light(glow, Props.LAMPLIGHT, 13, 0.6)
	return stall
end

-- species, length, x along the counter, height above it, z in depth, turn in degrees
local CATCH = {
	{ "MintFin", 1.8, 2.65, 0, -0.1, 72 },
	{ "SunnySprat", 1.9, 0.95, 0, -0.25, 98 },
	{ "PebbleMinnow", 1.8, -0.95, 0, -0.3, 78 },
	{ "SandSkipper", 1.7, -2.7, 0, 0, 100 },
	{ "OldCaptainCarp", 2.7, 0, 0.48, 2.1, 84 },
}
local ICE = Color3.fromRGB(138, 156, 164)

local function ice(cframe: CFrame, size: Vector3)
	local block = Props.decor(folder, cframe, size, ICE, { Material = Enum.Material.Glacier })
	block.CastShadow = false
end

-- The catch of the day: real fish from the game on crushed ice, the big one on a slate step behind the others.
local function catch(cf: CFrame)
	local top = cf * CFrame.new(0, 3.95, -2.2)
	ice(top * CFrame.new(0, -0.2, 0), Vector3.new(7.2, 0.4, 1.5))
	Props.decor(
		folder,
		top * CFrame.new(0, 0.2, 2.1),
		Vector3.new(4.1, 1.2, 3.1),
		Color3.fromRGB(74, 78, 80),
		{ Material = Enum.Material.Slate }
	)
	ice(top * CFrame.new(0, 0.82, 2.1), Vector3.new(3.8, 0.14, 2.8))
	local random = Random.new(5)
	for index = 1, 24 do
		local spot = if index > 15
			then CFrame.new(random:NextNumber(-1.7, 1.7), 0.88, random:NextNumber(1, 3.2))
			else CFrame.new(random:NextNumber(-3.4, 3.4), 0, random:NextNumber(-0.65, 0.65))
		local turn = CFrame.Angles(random:NextNumber(0, 3), random:NextNumber(0, 3), random:NextNumber(0, 3))
		ice(top * spot * turn, Vector3.new(0.3, 0.16, 0.24) * random:NextNumber(0.6, 1.1))
	end
	for _, item in CATCH do
		local fish = FishModels.build(item[1])
		local body = fish.PrimaryPart :: BasePart
		fish:ScaleTo(item[2] / math.max(body.Size.X, body.Size.Y, body.Size.Z))
		-- on its side, tipped a little so the flank faces the customer
		fish:PivotTo(
			top
				* CFrame.new(item[3], item[4] + body.Size.X * 0.36, item[5])
				* CFrame.Angles(0, math.rad(item[6]), 0)
				* CFrame.Angles(0, 0, math.rad(-112))
		)
		fish.Parent = folder
	end
end

local function quay()
	-- boards run along the front edge
	Props.deck(folder, at(0, DECK, 72), at(0, DECK, 42), 60, 1.5, 3)
	Props.deck(folder, at(0, DECK, 106), at(0, DECK, 72), 14, 1.6)
	supports(at(-29, 0, 42.8), at(29, 0, 42.8), 6)
	supports(at(-28, 0, 57), at(28, 0, 57), 3)
	for _, side in { -1, 1 } do
		Props.railing(folder, at(side * 8, DECK, 73), at(side * 7.4, DECK, 104), 10.5)
		Props.railing(folder, at(side * 12, DECK, 71.6), at(side * 29.4, DECK, 71.6), 9)
		Props.lamp(folder, turned(side * 8.4, 71, side * 90))
		Props.lamp(folder, turned(side * 28.6, 43.4, side * 90))
		Props.ladder(folder, turned(side * 10, 41.2, 180))
	end
	Props.railing(folder, at(29.4, DECK, 71.6), at(29.4, DECK, 52), 9)
	Props.ladder(folder, turned(30.8, 47, 90))

	Props.mesh(folder, "Cargo", turned(24.5, 66, 200), { height = 5.4 })
	Props.mesh(folder, "Cargo", turned(-27.6, 69, 80), { height = 3.8 })
	Props.mesh(folder, "Nets", turned(-19, 69, 0), { height = 6 })

	local market = shop(facing(20, 52, 4, 65), "Market", "Fish Market", "Market", "Sell")
	WorldKit.tag(market, "Market")
	catch(facing(20, 52, 4, 65))
	shop(facing(-20, 52, -4, 65), "Gear", "Gear Shop", "Shop", "Shop")
end

local function landing()
	Props.deck(folder, at(-30, DECK, 62), at(-68, DECK, 62), 9, 2)
	Props.deck(folder, at(-60, 1.7, 57.6), at(-60, 1.7, 55), 14, 1.3)
	local dock = Props.part(
		folder,
		CFrame.new(at(-60, 0.2, 52)),
		Vector3.new(14, 1.2, 6),
		Props.TIMBER[3],
		{ Name = "BoatDock", Material = Enum.Material.WoodPlanks }
	)
	dock:SetAttribute("ZoneId", "SunnyShallows")
	WorldKit.tag(dock, "BoatDock")
	for _, side in { -1, 1 } do
		Props.pile(folder, center.X - 60 + side * 8, center.Z + 50, center.Y, 4.6)
	end
	supports(at(-38, 0, 58), at(-50, 0, 58), 1)
	Props.railing(folder, at(-31, DECK, 66.2), at(-67.6, DECK, 66.2), 9.2)
	Props.lamp(folder, turned(-67.2, 58.4, 0))
	Props.mesh(folder, "Cargo", turned(-65, 64, 130), { height = 3.8 })

	local cf = facing(-52.5, 65, -44, 40)
	local post = Props.part(folder, cf * CFrame.new(0, 1.6, 0), Vector3.new(1.1, 3.2, 1.1), Props.TARRED)
	WorldKit.station(post, "Map", "Open map", "Boat Dock")
	Props.signpost(folder, cf, "Boat Dock", 5.6)
	WorldKit.mesh(
		"Common",
		"Rowboat",
		CFrame.new(at(-40, -0.5, 72)) * CFrame.Angles(0, math.rad(82), 0),
		folder,
		{ length = 12 }
	)
	Props.rope(folder, at(-36, 4.4, 66.2), at(-36.5, 1, 71), 1.1)
end

local function bridge()
	local from, to = at(27, DECK, 127), at(121, DECK, 60)
	Props.deck(folder, from, to, 9, 2.6)
	local along = CFrame.lookAt(from, to)
	for _, side in { -4.9, 4.9 } do
		local first = (along * CFrame.new(side, 0, -12)).Position
		local last = (along * CFrame.new(side, 0, -108)).Position
		Props.railing(folder, first, last, 12)
	end
	for _, distance in { 34, 82 } do
		Props.lamp(folder, along * CFrame.new(5.2, 0, -distance) * CFrame.Angles(0, math.pi / 2, 0), 18)
	end
end

function Pier.build(zoneFolder: Instance, zoneCenter: Vector3)
	folder, center = zoneFolder, zoneCenter
	quay()
	landing()
	bridge()
end

return Pier
