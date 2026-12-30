-- Hand-built timber of the Kelp Forest: the three stalls and the hermit's hut, plank by plank in real materials.
local WorldKit = require(script.Parent.Parent.WorldKit)
local KelpLight = require(script.Parent.KelpLight)
local KelpPlants = require(script.Parent.KelpPlants)
local KelpWalk = require(script.Parent.KelpWalk)

local KelpHouse = {}

local M = Enum.Material
local GREY = Color3.fromRGB(98, 90, 78)
local BROWN = Color3.fromRGB(82, 68, 52)
local DARK = Color3.fromRGB(56, 48, 39)
local MOSS = Color3.fromRGB(72, 82, 48)
local CANVAS = Color3.fromRGB(122, 104, 74)
local NET = Color3.fromRGB(110, 98, 74)

-- Slightly different every time, so no two planks look alike.
local function shade(rng: Random, color: Color3): Color3
	return color:Lerp(if rng:NextNumber() < 0.5 then DARK else GREY, rng:NextNumber(0, 0.4))
end

local function box(folder: Instance, frame: CFrame, size: Vector3, color: Color3, material: Enum.Material?)
	return WorldKit.decor({
		Size = size,
		CFrame = frame,
		Color = color,
		Material = material or M.Wood,
		Parent = folder,
	})
end

local function pole(
	folder: Instance,
	rng: Random,
	frame: CFrame,
	from: Vector3,
	to: Vector3,
	thickness: number
)
	KelpPlants.log(
		folder,
		frame:PointToWorldSpace(from),
		frame:PointToWorldSpace(to),
		thickness,
		shade(rng, BROWN)
	)
end

local function drum(folder: Instance, frame: CFrame, height: number, width: number, color: Color3, material)
	return WorldKit.decor({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, width, width),
		CFrame = frame * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Material = material or M.Wood,
		Parent = folder,
	})
end

local function barrel(folder: Instance, rng: Random, frame: CFrame, height: number)
	drum(folder, frame, height, height * 0.72, shade(rng, BROWN), M.WoodPlanks)
	for _, y in { 0.2, 0.75 } do
		drum(folder, frame * CFrame.new(0, height * y, 0), 0.18, height * 0.76, DARK, M.CorrodedMetal)
	end
end

local function crate(folder: Instance, rng: Random, frame: CFrame, size: Vector3)
	box(folder, frame * CFrame.new(0, size.Y / 2, 0), size, shade(rng, GREY), M.WoodPlanks)
	for _, x in { -0.5, 0.5 } do
		box(
			folder,
			frame * CFrame.new(size.X * x * 0.92, size.Y / 2, 0),
			Vector3.new(0.25, size.Y + 0.12, size.Z + 0.12),
			shade(rng, DARK)
		)
	end
end

-- Net: crossing cords that hang from a rail, sagging at the bottom.
local function net(folder: Instance, frame: CFrame, width: number, height: number, columns: number)
	local function cord(from: Vector3, to: Vector3)
		KelpPlants.log(folder, frame:PointToWorldSpace(from), frame:PointToWorldSpace(to), 0.09, NET).Material =
			M.Fabric
	end
	local step = width / columns
	for index = 0, columns - 1 do
		local left, right = -width / 2 + index * step, -width / 2 + (index + 1) * step
		cord(Vector3.new(left, 0, 0), Vector3.new(right, -height, 0.25))
		cord(Vector3.new(right, 0, 0), Vector3.new(left, -height, 0.25))
	end
	for index = 1, 2 do
		local y = -height * index / 2
		cord(Vector3.new(-width / 2, y, 0.15), Vector3.new(width / 2, y - 0.2, 0.15))
	end
end

-- Pitched roof of overlapping boards. The ridge runs along X.
local function roof(folder: Instance, rng: Random, frame: CFrame, width: number, run: number, pitch: number)
	for _, sign in { -1, 1 } do
		local slope = frame
			* CFrame.Angles(0, if sign == 1 then 0 else math.pi, 0)
			* CFrame.Angles(pitch, 0, 0)
		for index = 1, 4 do
			local depth = run / 4
			box(
				folder,
				slope
					* CFrame.new(rng:NextNumber(-0.2, 0.2), 0.16 - index * 0.03, (index - 0.5) * depth)
					* CFrame.Angles(0.06, rng:NextNumber(-0.02, 0.02), rng:NextNumber(-0.012, 0.012)),
				Vector3.new(width + rng:NextNumber(-0.3, 0.5), 0.3, depth + 0.5),
				if rng:NextNumber() < 0.35 then MOSS else shade(rng, BROWN),
				M.WoodPlanks
			)
		end
	end
	box(folder, frame * CFrame.new(0, 0.3, 0), Vector3.new(width + 0.6, 0.4, 0.8), DARK)
end

-- Counter of upright boards with a thick top. This is the only solid part and it carries the prompt.
local function counter(folder: Instance, rng: Random, frame: CFrame, width: number): BasePart
	local solid = WorldKit.part({
		Name = "Counter",
		Size = Vector3.new(width, 3.2, 2.6),
		CFrame = frame * CFrame.new(0, 1.6, 0),
		Color = DARK,
		Material = M.WoodPlanks,
		Parent = folder,
	})
	local boards = 6
	for index = 1, boards do
		local x = -width / 2 + (index - 0.5) * width / boards
		box(
			folder,
			frame
				* CFrame.new(x, 1.5 + rng:NextNumber(-0.08, 0.08), -1.38)
				* CFrame.Angles(0, 0, rng:NextNumber(-0.02, 0.02)),
			Vector3.new(width / boards - 0.1, 3, 0.2),
			shade(rng, GREY)
		)
	end
	for _, z in { -0.95, 0.75 } do
		box(
			folder,
			frame * CFrame.new(rng:NextNumber(-0.15, 0.15), 3.35, z),
			Vector3.new(width + 0.9, 0.35, 1.6),
			shade(rng, GREY)
		)
	end
	return solid
end

local function frameOf(
	folder: Instance,
	rng: Random,
	frame: CFrame,
	width: number,
	front: number,
	back: number
)
	for _, x in { -width / 2, width / 2 } do
		pole(folder, rng, frame, Vector3.new(x, -0.5, -1.7), Vector3.new(x * 1.02, front, -2), 0.6)
		pole(folder, rng, frame, Vector3.new(x, -0.5, 2.6), Vector3.new(x * 0.98, back, 2.6), 0.6)
		pole(folder, rng, frame, Vector3.new(x, front - 0.4, -2.6), Vector3.new(x, back - 0.4, 3.2), 0.45)
	end
	pole(
		folder,
		rng,
		frame,
		Vector3.new(-width / 2 - 0.8, front, -2),
		Vector3.new(width / 2 + 0.8, front, -2),
		0.5
	)
	pole(
		folder,
		rng,
		frame,
		Vector3.new(-width / 2 - 0.8, back, 2.6),
		Vector3.new(width / 2 + 0.8, back, 2.6),
		0.5
	)
end

local function fish(folder: Instance, frame: CFrame, length: number, color: Color3)
	for _, piece in { { 0, 1, 0.34, 0.2 }, { 0.56, 0.24, 0.36, 0.06 } } do
		local part = box(
			folder,
			frame * CFrame.new(length * piece[1], 0, 0),
			Vector3.new(length * piece[2], length * piece[4], length * piece[3]),
			color,
			M.Metal
		)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
end

-- Fish market: patched canvas on driftwood poles, crates of fish and a hanging scale.
function KelpHouse.market(folder: Instance, rng: Random, frame: CFrame): BasePart
	local solid = counter(folder, rng, frame, 9.5)
	frameOf(folder, rng, frame, 10.5, 8.6, 10.2)
	local slope = math.atan2(1.6, 4.6)
	for index = 1, 5 do
		-- strips of old sailcloth, each hanging a little lower than its neighbour
		local x = (index - 3) * 2.45
		box(
			folder,
			frame
				* CFrame.new(x, 9.62 - (index % 2) * 0.1, 0.1)
				* CFrame.Angles(-slope, 0, rng:NextNumber(-0.03, 0.03)),
			Vector3.new(2.6, 0.12, 7.2),
			CANVAS:Lerp(if index % 2 == 0 then DARK else GREY, rng:NextNumber(0.1, 0.35)),
			M.Fabric
		)
		box(
			folder,
			frame
				* CFrame.new(x, 7.75 - rng:NextNumber(0, 0.25), -3.4)
				* CFrame.Angles(rng:NextNumber(-0.1, 0.15), 0, 0),
			Vector3.new(2.5, 1.3, 0.1),
			CANVAS:Lerp(DARK, rng:NextNumber(0.2, 0.45)),
			M.Fabric
		)
	end
	for _, x in { -2.7, 0.6 } do
		local tray = frame * CFrame.new(x, 3.5, -0.2) * CFrame.Angles(-0.12, rng:NextNumber(-0.1, 0.1), 0)
		box(folder, tray * CFrame.new(0, 0.2, 0), Vector3.new(2.9, 0.4, 2), shade(rng, DARK), M.WoodPlanks)
		for index = 1, 4 do
			fish(
				folder,
				tray
					* CFrame.new(0, 0.5, -0.9 + index * 0.38)
					* CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), 0),
				rng:NextNumber(1.8, 2.2),
				Color3.fromRGB(136, 148, 150):Lerp(DARK, rng:NextNumber(0, 0.35))
			)
		end
	end
	pole(folder, rng, frame, Vector3.new(3.5, 8.6, -2), Vector3.new(3.5, 6, -2), 0.08)
	drum(folder, frame * CFrame.new(3.5, 5.5, -2), 0.18, 1.5, Color3.fromRGB(140, 108, 58), M.Metal)
	barrel(folder, rng, frame * CFrame.new(-6.6, 0, -0.6), 3)
	crate(folder, rng, frame * CFrame.new(6.9, 0, 0.4) * CFrame.Angles(0, 0.3, 0), Vector3.new(2.6, 2, 2.4))
	KelpWalk.board(folder, "Fish Market", frame * CFrame.new(0, 10.3, -2.4), Vector3.new(7.5, 1.7, 0.3))
	KelpWalk.lantern(folder, frame:PointToWorldSpace(Vector3.new(-3.6, 6.4, -2)), 16, 1.2)
	return solid
end

-- Tackle shop: board roof, a wall of rods, jars and coils, a net over the side.
function KelpHouse.tackle(folder: Instance, rng: Random, frame: CFrame): BasePart
	local solid = counter(folder, rng, frame, 9.5)
	frameOf(folder, rng, frame, 10.5, 8.8, 8.8)
	roof(folder, rng, frame * CFrame.new(0, 10.8, 0.3), 12, 4.6, math.rad(28))
	for index = 1, 5 do
		box(
			folder,
			frame
				* CFrame.new(0, 0.8 + (index - 0.5) * 1.6, 2.9)
				* CFrame.Angles(0, 0, rng:NextNumber(-0.01, 0.01)),
			Vector3.new(10.4, 1.5, 0.25),
			shade(rng, BROWN)
		)
	end
	box(folder, frame * CFrame.new(0, 4.6, 2.2), Vector3.new(9.6, 0.25, 1.2), shade(rng, GREY))
	for index = 1, 5 do
		local x = -4 + index * 1.35
		drum(
			folder,
			frame * CFrame.new(x, 4.72, 2.2),
			rng:NextNumber(0.7, 1.1),
			0.7,
			Color3.fromRGB(112, 128, 112):Lerp(Color3.fromRGB(150, 108, 62), rng:NextNumber()),
			M.Glass
		)
	end
	for index = 1, 4 do
		local x = -3.6 + index * 1.5
		pole(folder, rng, frame, Vector3.new(x, 3.6, 1.5), Vector3.new(x + 0.4, 9.4, 2.6), 0.14)
	end
	for index = 1, 2 do -- line spools and a coil of rope on the counter
		drum(
			folder,
			frame * CFrame.new(-3.6 + index * 1.1, 3.55, -0.3),
			0.7,
			0.8,
			shade(rng, CANVAS),
			M.Fabric
		)
	end
	drum(folder, frame * CFrame.new(3, 3.55, -0.2), 0.5, 1.9, CANVAS, M.Fabric)
	net(folder, frame * CFrame.new(5.6, 8.4, 0.3) * CFrame.Angles(0, math.pi / 2, 0), 4.2, 5, 4)
	barrel(folder, rng, frame * CFrame.new(6.8, 0, -0.8), 2.7)
	KelpWalk.board(folder, "Tackle Shop", frame * CFrame.new(0, 9.1, -2.7), Vector3.new(7.5, 1.7, 0.3))
	KelpWalk.lantern(folder, frame:PointToWorldSpace(Vector3.new(3.6, 6.2, -2.2)), 16, 1.2)
	return solid
end

-- Chart table under a lean-to, with a worn map held down by a lantern.
function KelpHouse.chart(folder: Instance, rng: Random, frame: CFrame): BasePart
	local solid = counter(folder, rng, frame, 6.5)
	for _, x in { -4, 4 } do
		pole(folder, rng, frame, Vector3.new(x, -0.5, 2.4), Vector3.new(x * 0.97, 9.4, 2.2), 0.6)
	end
	local wall = Color3.fromRGB(150, 134, 100)
	for index = 1, 3 do
		box(
			folder,
			frame * CFrame.new(0, 4 + index * 1.5, 2.4),
			Vector3.new(8.4, 1.4, 0.25),
			shade(rng, BROWN)
		)
	end
	-- the sea chart: parchment with a few inked depth lines
	box(
		folder,
		frame * CFrame.new(0, 7, 2.2) * CFrame.Angles(0, 0, 0.02),
		Vector3.new(5.6, 3.6, 0.06),
		wall,
		M.Fabric
	)
	for index = 1, 3 do
		box(
			folder,
			frame
				* CFrame.new(-1.4 + index * 0.9, 6.4 + index * 0.4, 2.15)
				* CFrame.Angles(0, 0, 0.5 - index * 0.35),
			Vector3.new(2.2, 0.07, 0.03),
			DARK,
			M.Fabric
		)
	end
	box(
		folder,
		frame * CFrame.new(-0.4, 3.56, -0.1) * CFrame.Angles(0, 0.1, 0),
		Vector3.new(4, 0.05, 2.2),
		wall,
		M.Fabric
	)
	for index = 1, 3 do
		pole(
			folder,
			rng,
			frame,
			Vector3.new(1.6 + index * 0.4, 3.7, -0.9),
			Vector3.new(1.9 + index * 0.35, 3.7, 0.9),
			0.3
		)
	end
	roof(folder, rng, frame * CFrame.new(0, 10.2, 1.4), 9.4, 3.2, math.rad(24))
	KelpWalk.board(folder, "Sea Map", frame * CFrame.new(0, 9.5, -0.9), Vector3.new(5, 1.4, 0.3))
	KelpWalk.lantern(folder, frame:PointToWorldSpace(Vector3.new(-2.6, 4.5, -0.6)), 14, 1.1)
	return solid
end

-- Poles with nets hung out to dry.
function KelpHouse.netRack(folder: Instance, rng: Random, frame: CFrame, width: number)
	for _, x in { -width / 2, width / 2 } do
		pole(folder, rng, frame, Vector3.new(x, -0.5, -1.2), Vector3.new(x, 7.6, 0.1), 0.45)
		pole(folder, rng, frame, Vector3.new(x, -0.5, 1.2), Vector3.new(x, 7.4, -0.1), 0.45)
	end
	pole(folder, rng, frame, Vector3.new(-width / 2 - 1, 7.1, 0), Vector3.new(width / 2 + 1, 7.3, 0), 0.4)
	net(folder, frame * CFrame.new(0, 7, 0), width - 0.6, 5.4, math.ceil(width / 1.5))
end

function KelpHouse.gear(folder: Instance, rng: Random, frame: CFrame)
	crate(folder, rng, frame, Vector3.new(3, 2.4, 2.6))
	crate(
		folder,
		rng,
		frame * CFrame.new(0.2, 2.45, 0.1) * CFrame.Angles(0, 0.4, 0),
		Vector3.new(2.2, 1.6, 2)
	)
	barrel(folder, rng, frame * CFrame.new(2.9, 0, 0.5), 3)
	drum(folder, frame * CFrame.new(-2.7, 0, -0.4), 0.6, 2.2, CANVAS, M.Fabric)
end

-- The hermit's hut: crooked board walls, a sagging roof, lamplight behind one window.
function KelpHouse.hut(folder: Instance, rng: Random, frame: CFrame)
	local width, depth, height = 14, 11, 8.5
	WorldKit.part({
		Name = "HutWalls",
		Size = Vector3.new(width - 0.4, height, depth - 0.4),
		CFrame = frame * CFrame.new(0, height / 2, 0),
		Color = DARK,
		Material = M.WoodPlanks,
		Parent = folder,
	})
	for _, side in { { 0, depth, width }, { 90, width, depth }, { 180, depth, width }, { 270, width, depth } } do
		local face = frame * CFrame.Angles(0, math.rad(side[1]), 0) * CFrame.new(0, 0, -side[2] / 2)
		local boards = math.floor(side[3] / 1.55)
		for index = 1, boards do
			local x = -side[3] / 2 + (index - 0.5) * side[3] / boards
			local tall = height + rng:NextNumber(-0.5, 0.2)
			box(
				folder,
				face
					* CFrame.new(x, tall / 2, rng:NextNumber(-0.06, 0.06))
					* CFrame.Angles(0, 0, rng:NextNumber(-0.018, 0.018)),
				Vector3.new(side[3] / boards - 0.08, tall, 0.3),
				shade(rng, GREY)
			)
		end
	end
	local peak = frame * CFrame.new(0, height + 3.7, 0)
	roof(folder, rng, peak, width + 2.4, 7.6, math.rad(32))
	for _, x in { -width / 2 + 0.2, width / 2 - 0.2 } do -- gables
		for index = 1, 3 do
			box(
				folder,
				frame * CFrame.new(x, height + (index - 0.5) * 1.15, 0),
				Vector3.new(0.3, 1.1, depth * (1 - index * 0.27)),
				shade(rng, BROWN)
			)
		end
	end
	local front = frame * CFrame.new(0, 0, -depth / 2 - 0.25)
	box(
		folder,
		front * CFrame.new(3, 3.2, 0),
		Vector3.new(3.2, 6.4, 0.25),
		Color3.fromRGB(64, 78, 72),
		M.WoodPlanks
	)
	for _, x in { 1.2, 4.8 } do
		box(folder, front * CFrame.new(x, 3.4, -0.1), Vector3.new(0.45, 7, 0.4), DARK)
	end
	box(folder, front * CFrame.new(3, 6.8, -0.1), Vector3.new(4.4, 0.45, 0.4), DARK)
	-- the window: dim light through old glass, with a cross bar and a sill
	local pane = box(
		folder,
		front * CFrame.new(-3, 4.7, 0),
		Vector3.new(3, 2.6, 0.12),
		Color3.fromRGB(226, 146, 70),
		M.Neon
	)
	WorldKit.light(pane, Color3.fromRGB(255, 166, 86), 26, 1.8)
	for _, bar in
		{
			{ -3, 4.7, 0.22, 2.8 },
			{ -3, 4.7, 3.2, 0.2 },
			{ -4.6, 4.7, 0.35, 3.2 },
			{ -1.4, 4.7, 0.35, 3.2 },
			{ -3, 3.2, 3.8, 0.35 },
			{ -3, 6.2, 3.6, 0.35 },
		}
	do
		box(folder, front * CFrame.new(bar[1], bar[2], -0.14), Vector3.new(bar[3], bar[4], 0.3), DARK)
	end
	drum(folder, frame * CFrame.new(-4, height + 1, 2), 5.6, 0.9, Color3.fromRGB(72, 56, 46), M.CorrodedMetal)
	drum(
		folder,
		frame * CFrame.new(-4, height + 6.9, 2),
		0.25,
		1.5,
		Color3.fromRGB(60, 48, 42),
		M.CorrodedMetal
	)
	KelpLight.smoke(folder, frame:PointToWorldSpace(Vector3.new(-4, height + 7.4, 2)))
	net(folder, frame * CFrame.new(-width / 2 - 0.4, 7.4, 0) * CFrame.Angles(0, math.pi / 2, 0), 7, 5, 5)
	KelpWalk.lantern(folder, front:PointToWorldSpace(Vector3.new(0.3, 5.4, -0.8)), nil)
end

return KelpHouse
