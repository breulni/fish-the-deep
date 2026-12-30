-- The village on the island, the lighthouse on its headland, and the plants, rocks and boats around them.
local WorldKit = require(script.Parent.Parent.WorldKit)
local ReefCoral = require(script.Parent.ReefCoral)
local Props = require(script.Parent.ShallowsProps)
local Terrain = require(script.Parent.ShallowsTerrain)

local Land = {}

local TREE = Color3.fromRGB(214, 214, 190)

local folder: Instance
local center: Vector3
local random: Random

-- x, z, radius: where nothing may grow
local KEEP = {
	{ 0, 100, 14 },
	{ -21, 113, 11 },
	{ 21, 113, 11 },
	{ 25, 137, 8 },
	{ -19, 138, 11 },
	{ -46, 146, 14 },
	{ 47, 158, 14 },
	{ 8, 194, 15 },
	{ -36, 176, 12 },
	{ 40, 192, 12 },
	{ -106, -103, 15 },
}

local function ground(x: number, z: number): Vector3
	return Terrain.ground(center, x, z)
end

local function free(x: number, z: number, room: number): boolean
	if Terrain.trail(x, z) < 4 + room then
		return false
	end
	for _, spot in KEEP do
		if (x - spot[1]) ^ 2 + (z - spot[2]) ^ 2 < (spot[3] + room) ^ 2 then
			return false
		end
	end
	return true
end

local function plant(name: string, x: number, z: number, height: number, sink: number, decor: boolean?)
	local lean = CFrame.Angles(random:NextNumber(-0.06, 0.06), random:NextNumber(0, math.pi * 2), 0)
	Props.mesh(folder, name, CFrame.new(ground(x, z)) * lean, { height = height, sink = sink, decor = decor })
end

local function smoke(position: Vector3)
	local source = Props.decor(folder, CFrame.new(position), Vector3.one * 0.4, Props.TARRED)
	source.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Rate = 1.6
	emitter.Lifetime = NumberRange.new(6, 9)
	emitter.Speed = NumberRange.new(1.4, 2)
	emitter.Acceleration = Vector3.new(0.35, 0.05, 0.15)
	emitter.RotSpeed = NumberRange.new(-12, 12)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Size = NumberSequence.new(0.9, 5)
	emitter.Color = ColorSequence.new(Color3.fromRGB(190, 190, 188))
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = source
end

-- A home that looks at the middle of the village.
local function house(library: string, name: string, x: number, z: number, height: number): (MeshPart, CFrame)
	local spot = ground(x, z)
	local cf = CFrame.lookAt(spot, Vector3.new(center.X, spot.Y, center.Z + 126))
	return WorldKit.mesh(library, name, cf, folder, { height = height, sink = 0.5 }), cf
end

local function village()
	for _, spot in { { -46, 146, 24 }, { 47, 158, 22 }, { 8, 194, 25 } } do
		local home, cf = house("Shallows", "Cottage", spot[1], spot[2], spot[3])
		local porch = cf * CFrame.new(0, 6.5, -home.Size.Z / 2 - 1.5)
		local glow = Props.decor(folder, porch, Vector3.one * 0.3, Props.LAMPLIGHT)
		glow.Transparency = 1
		WorldKit.light(glow, Props.LAMPLIGHT, 15, 1)
		smoke((cf * CFrame.new(home.Size.X * 0.3, home.Size.Y, 0)).Position)
	end
	house("Common", "FisherHut", -36, 176, 15)
	house("Common", "FisherHut", 40, 192, 15)
	house("Common", "FisherHut", -92, 152, 14)
	for _, lamp in { { -7, 109, 90 }, { 8, 131, -90 }, { -8, 160, 90 } } do
		local turn = CFrame.Angles(0, math.rad(lamp[3]), 0)
		Props.lamp(folder, CFrame.new(ground(lamp[1], lamp[2])) * turn, 24)
	end
	Props.mesh(folder, "Nets", CFrame.new(ground(-36, 118)) * CFrame.Angles(0, 0.7, 0), { height = 7 })
	for _, pile in { { 33, 146, 5.6 }, { -33, 150, 5 }, { -29, 121, 4 } } do
		local turn = CFrame.Angles(0, random:NextNumber(0, 6), 0)
		Props.mesh(folder, "Cargo", CFrame.new(ground(pile[1], pile[2])) * turn, { height = pile[3] })
	end
end

local function lighthouse()
	local spot = ground(-106, -103)
	local tower = Props.mesh(
		folder,
		"Lighthouse",
		CFrame.lookAt(spot, Vector3.new(center.X - 124, spot.Y, center.Z - 74)),
		{ height = 82, sink = 3 }
	)
	tower.Name = "Lighthouse"
	local lamp = Props.decor(folder, CFrame.new(spot + Vector3.new(0, 68, 0)), Vector3.one, Props.LAMPLIGHT)
	lamp.Transparency = 1
	WorldKit.light(lamp, Color3.fromRGB(255, 214, 150), 48, 2.4)
end

local function rocks()
	-- x, z, height, sink: wild coast on the headland, a few boulders on the beaches
	for _, item in
		{
			{ -88, -112, 11, 3 },
			{ -118, -128, 14, 4 },
			{ -96, -128, 9, 3 },
			{ -128, -96, 10, 3 },
			{ -104, -78, 7, 2 },
			{ -122, -42, 9, 3 },
			{ -160, -30, 13, 4 },
			{ -128, 6, 7, 2 },
			{ -164, 28, 12, 4 },
			{ -122, 52, 8, 3 },
			{ -154, 82, 11, 3 },
			{ -98, 100, 7, 2 },
			{ -72, 118, 5, 1.6 },
			{ -50, 104, 4, 1.4 },
			{ 60, 124, 5, 2.4 },
			{ 82, 152, 8, 3.4 },
			{ 88, 186, 10, 3 },
			{ 60, 246, 12, 4 },
			{ -44, 236, 10, 3 },
			{ -84, 186, 9, 3 },
			{ 100, -76, 9, 3 },
			{ 84, -56, 5, 2 },
			{ -14, 232, 13, 5 },
			{ 22, 224, 10, 4 },
		}
	do
		plant("RockA", item[1], item[2], item[3], item[4])
	end
end

local function scatter(name: string, count: number, low: number, high: number, minY: number, maxY: number)
	local placed, tries = 0, 0
	while placed < count and tries < count * 40 do
		tries += 1
		local x, z = random:NextNumber(-165, 88), random:NextNumber(-125, 250)
		local y = Terrain.height(x, z)
		if y > minY and y < maxY and free(x, z, 1.5) then
			placed += 1
			plant(name, x, z, random:NextNumber(low, high), 0.35, true)
		end
	end
	task.wait()
end

local function growth()
	-- x, z, height
	for _, palm in
		{
			{ -33, 108, 22 },
			{ -40, 113, 17 },
			{ 67, 131, 24 },
			{ 57, 133, 18 },
			{ -58, 119, 20 },
			{ 66, 142, 21 },
			{ 71, 150, 16 },
			{ -14, 158, 19 },
			{ 22, 164, 23 },
			{ -58, 168, 24 },
			{ 60, 180, 20 },
			{ -20, 200, 25 },
			{ 30, 212, 21 },
			{ -90, 141, 17 },
			{ -147, 97, 16 },
			{ 90, -64, 19 },
			{ 95, -68, 15 },
		}
	do
		plant("PalmA", palm[1], palm[2], palm[3], 0.4)
	end
	scatter("Grass", 46, 2.4, 4.4, 2.3, 9)
	scatter("Grass", 24, 3, 5, 5, 26)
	-- x, z, height: windswept trees on the hills, the same kind that grows on the rocks at sea
	for _, tree in
		{
			{ -10, 246, 17 },
			{ 8, 240, 13 },
			{ -22, 226, 14 },
			{ 46, 230, 15 },
			{ -62, 208, 14 },
			{ -98, 156, 12 },
			{ -122, 104, 14 },
			{ -152, 60, 12 },
			{ -154, 10, 15 },
			{ -148, -36, 12 },
			{ -98, -90, 11 },
		}
	do
		ReefCoral.place(folder, random, "Tree", ground(tree[1], tree[2]), tree[3], TREE, 7)
	end
end

local function water()
	-- the ketch at anchor frames the view from the quay, its sister lies along the quay
	local anchor = CFrame.new(center + Vector3.new(74, 0, -22)) * CFrame.Angles(0, 0.75, 0)
	Props.mesh(folder, "Ketch", anchor, { length = 40, sink = 3.6 })
	Props.mesh(folder, "Ketch", CFrame.new(center + Vector3.new(41, 0, 62)), { length = 36, sink = 3.4 })
	Props.rope(folder, center + Vector3.new(29.4, 5.4, 71.6), center + Vector3.new(36, 4, 70), 1.1)
	for _, boat in { { -24, 92, 0.5 }, { 64, 116, -0.9 } } do
		local spot = CFrame.new(ground(boat[1], boat[2])) * CFrame.Angles(0, boat[3], 0.12)
		WorldKit.mesh("Common", "Rowboat", spot, folder, { length = 13, sink = 0.5 })
	end
	for _, z in { -36, -150 } do
		for _, side in { -1, 1 } do
			local spot = CFrame.new(center + Vector3.new(side * 52, 0, z))
				* CFrame.Angles(0.05 * side, z, 0.06)
			Props.mesh(folder, "Buoy", spot, { height = 9, sink = 2.2 })
		end
	end
end

function Land.build(zoneFolder: Instance, zoneCenter: Vector3)
	folder, center = zoneFolder, zoneCenter
	random = Random.new(7)
	village()
	lighthouse()
	rocks()
	growth()
	water()
end

return Land
