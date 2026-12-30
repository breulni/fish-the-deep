-- The starting island: a weathered harbour village in a rocky bay, with a lighthouse on the headland.
-- Every station is close to the quay where players arrive.
local parts = script.Parent.Parent.parts
local WorldKit = require(script.Parent.Parent.WorldKit)
local Horizon = require(parts.ShallowsHorizon)
local Land = require(parts.ShallowsLand)
local Pier = require(parts.ShallowsPier)
local Props = require(parts.ShallowsProps)
local Terrain = require(parts.ShallowsTerrain)

local DECK = 3
local STONE = Color3.fromRGB(126, 122, 114)

local folder: Instance
local center: Vector3

-- On the ground at (x, z), with the front looking at (towardX, towardZ).
local function facing(x: number, z: number, towardX: number, towardZ: number): CFrame
	local ground = Terrain.ground(center, x, z)
	return CFrame.lookAt(ground, Vector3.new(center.X + towardX, ground.Y, center.Z + towardZ))
end

local function step(cf: CFrame, size: Vector3)
	Props.part(folder, cf, size, STONE, { Material = Enum.Material.Slate })
end

local function quests()
	local cf = facing(-21, 113, -3, 100)
	local board = Props.mesh(folder, "Quest", cf, { height = 10, sink = 0.4 })
	WorldKit.station(board, "Quests", "Read", "Quest Board")
	Props.sign(folder, cf * CFrame.new(0, 10.6, -0.4), "Quests", 6, 1.7)
	Props.lamp(folder, cf * CFrame.new(-6.6, 0, 0), 18)
end

local function daily()
	local cf = facing(21, 113, 3, 100)
	-- a low stone step makes it a place instead of a lost box
	step(cf * CFrame.new(0, 0.1, 0), Vector3.new(9, 0.9, 6.6))
	local chest = Props.mesh(folder, "Chest", cf * CFrame.new(0, 0.55, 0), { length = 6.4 })
	WorldKit.station(chest, "Daily", "Open", "Daily Gift")
	Props.signpost(folder, cf * CFrame.new(-6, 0, 2.6), "Daily Gift", 5.6)
end

local function book()
	local cf = facing(25, 137, 2, 120)
	local stand = Props.mesh(folder, "Book", cf, { height = 5.2 })
	WorldKit.station(stand, "Book", "Open", "Fish Book")
	Props.signpost(folder, cf * CFrame.new(-3.4, 0, 2.4), "Fish Book", 5.6)
end

local function tournament()
	local cf = facing(-19, 138, -2, 108)
	local board = Props.part(
		folder,
		cf * CFrame.new(0, 7, 0),
		Vector3.new(12, 8, 0.6),
		Color3.fromRGB(38, 40, 42),
		{ Name = "TournamentBoard", Material = Enum.Material.Slate }
	)
	WorldKit.tag(board, "TournamentBoard")
	for _, side in { -1, 1 } do
		Props.part(folder, cf * CFrame.new(side * 6.7, 5.4, 0), Vector3.new(1.2, 12.8, 1.2), Props.TARRED)
		Props.decor(folder, cf * CFrame.new(0, 7 + side * 4.2, 0), Vector3.new(13.2, 0.7, 1), Props.TIMBER[5])
	end
	Props.sign(folder, cf * CFrame.new(0, 12.7, -0.3), "Tournament", 9, 2)
	Props.mesh(
		folder,
		"Trophy",
		cf * CFrame.new(0, 13.7, 0) * CFrame.Angles(0, math.pi / 2, 0),
		{ length = 8, decor = true }
	)
	step(cf * CFrame.new(0, 0.7, -2.6), Vector3.new(4.4, 1.8, 2.4))
	local prize = Props.mesh(folder, "Chest", cf * CFrame.new(0, 1.6, -2.6), { length = 3 })
	WorldKit.station(prize, "Tournament", "View", "Tournament")
	Props.lamp(folder, cf * CFrame.new(-8.6, 0, -0.6), 20)
end

return {
	build = function(zoneFolder: Instance, zoneCenter: Vector3)
		folder, center = zoneFolder, zoneCenter
		Terrain.build(center, -208, 124, -160, 300)
		Land.build(folder, center)
		Pier.build(folder, center)
		quests()
		daily()
		book()
		tournament()
		Horizon.build(folder, center)
		WorldKit.arrival(CFrame.new(center + Vector3.new(0, DECK + 0.5, 56)), folder)
	end,
}
