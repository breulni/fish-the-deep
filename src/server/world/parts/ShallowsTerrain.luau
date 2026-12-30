-- The land around the start: one height map for the village island, the headland, the islets and the hall island.
-- The zone and the hall each write their own rectangle of it, so the seam between them never shows.
local Workspace = game:GetService("Workspace")

local Terrain = {}

local CELL = 4
local FLOOR_Y, TOP_Y = -44, 60
local SEABED = -40
local PLATEAU = 2.9 -- just below the decks and floors, which stand at 3
local RENDER_LIFT = 2 -- the drawn surface lies half a cell above the filled amount
-- x0, x1, z0, z1 under the floor of the hall: lower there, or the coarse far terrain pokes through the stone
local CELLAR = { 148, 280, 32, 88 }

-- x, z, radius: circles that melt together into one coast
local COAST = {
	{ 0, 144, 54 },
	{ -48, 156, 40 },
	{ 46, 166, 42 },
	{ 6, 212, 56 },
	{ -92, 142, 24 },
	{ -118, 108, 21 },
	{ -138, 66, 19 },
	{ -146, 18, 18 },
	{ -140, -32, 18 },
	{ -124, -74, 21 },
	{ -106, -104, 24 },
	{ 92, -66, 11 },
	-- the hall
	{ 170, 60, 46 },
	{ 214, 58, 54 },
	{ 262, 62, 48 },
}
local MELT = 16

-- x, z, radius, height: hills on top of the plateau
local HILLS = {
	{ -8, 238, 46, 26 },
	{ 40, 226, 34, 15 },
	{ -58, 206, 34, 13 },
	{ -96, 150, 24, 9 },
	{ -124, 110, 22, 12 },
	{ -144, 62, 20, 9 },
	{ -150, 14, 20, 12 },
	{ -146, -30, 20, 8 },
	{ -108, -102, 25, 11 },
	{ 92, -66, 10, 5 },
}

-- x, z, radius: ground that stays level for buildings and stations
local FLATS = {
	{ 0, 122, 36 },
	{ -42, 142, 20 },
	{ 44, 150, 20 },
	{ 214, 60, 70 },
	{ 158, 60, 40 },
	{ 270, 60, 40 },
}

-- Points of the footpaths: from the pier through the village, and along the headland to the lighthouse.
local PATHS = {
	{ { 0, 98 }, { 1, 122 }, { -2, 150 }, { 4, 178 } },
	{
		{ -1, 130 },
		{ -34, 127 },
		{ -72, 134 },
		{ -110, 116 },
		{ -132, 78 },
		{ -142, 20 },
		{ -134, -36 },
		{ -112, -88 },
	},
	{ { 1, 126 }, { 30, 128 }, { 44, 134 } },
}

local function smooth(from: number, to: number, value: number): number
	local t = math.clamp((value - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

local function noise(x: number, z: number, scale: number, seed: number): number
	return math.noise(x / scale, z / scale, seed)
end

-- Studs to the waterline; negative on land.
local function shore(x: number, z: number): number
	local total = 0
	for _, blob in COAST do
		local d = math.sqrt((x - blob[1]) ^ 2 + (z - blob[2]) ^ 2) - blob[3]
		total += math.exp(-d / MELT)
	end
	return -MELT * math.log(math.max(total, 1e-30)) + 7
end

local function flatness(x: number, z: number): number
	local best = 0
	for _, flat in FLATS do
		local d = math.sqrt((x - flat[1]) ^ 2 + (z - flat[2]) ^ 2)
		best = math.max(best, 1 - smooth(flat[3] * 0.8, flat[3] * 1.15, d))
	end
	return best
end

local function pathDistance(x: number, z: number): number
	local best = math.huge
	for _, path in PATHS do
		for index = 2, #path do
			local a, b = path[index - 1], path[index]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
			best = math.min(best, math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2))
		end
	end
	return best
end

function Terrain.trail(x: number, z: number): number
	return pathDistance(x, z)
end

-- Height of the ground, and how rocky it is (0..1).
function Terrain.height(x: number, z: number): (number, number)
	local flat = flatness(x, z)
	local d = shore(x, z) + (noise(x, z, 34, 1) * 9 + noise(x, z, 13, 2) * 3) * (1 - flat)
	local headland = smooth(-70, -100, x)
	if d > 0 then
		-- shallow turquoise shelf first, then the drop to the seabed
		local shelf = 34 - headland * 20
		local y = -d * 0.13 - headland * d * 0.25
		if d > shelf then
			y -= (d - shelf) * 0.75
		end
		y += noise(x, z, 22, 3) * math.min(d * 0.12, 3)
		return math.max(y, SEABED), headland * (1 - smooth(10, 26, d))
	end
	local inland = -d
	local rise = PLATEAU * smooth(0, 15 - headland * 9, inland)
	local dunes = math.max(noise(x, z, 17, 4) + 0.15, 0) * 4 * smooth(8, 20, inland) * (1 - flat)
	local hill = 0
	for _, item in HILLS do
		local distance = math.sqrt((x - item[1]) ^ 2 + (z - item[2]) ^ 2) / item[3]
		if distance < 1 then
			hill = math.max(hill, item[4] * (1 - distance * distance) ^ 2)
		end
	end
	hill *= (1 - flat) * smooth(2, 16 - headland * 9, inland)
	-- broken ground instead of smooth cones, and a low ridge that ties the headland together
	local rough = 0.85 + noise(x, z, 19, 5) * 0.9 + noise(x, z, 8, 8) * 0.55
	hill += headland * (1 - flat) * smooth(2, 15, inland) * math.max(1.5 + noise(x, z, 21, 9) * 9, 0)
	-- a trodden path is a little lower and smoother than the ground beside it
	local trail = 1 - smooth(4, 10, pathDistance(x, z))
	local bumps = (hill * rough + dunes) * (1 - trail) + hill * 0.78 * trail
	return rise + bumps, math.max(headland * 0.85, smooth(9, 18, hill))
end

local function groundMaterial(x: number, z: number, y: number, rocky: number, slope: number): Enum.Material
	local patch = noise(x, z, 9, 6)
	if y < -14 then
		return if patch > 0.25 then Enum.Material.Rock else Enum.Material.Sand
	end
	if rocky > 0.3 and (y < 2.2 or slope > 0.95) then
		return if patch > 0.1 then Enum.Material.Slate else Enum.Material.Rock
	end
	if slope > 1.05 then
		return Enum.Material.Rock
	end
	if y < 2.5 then
		return Enum.Material.Sand
	end
	local path = pathDistance(x, z) + patch * 3
	if path < 3.6 then
		return Enum.Material.Ground
	end
	if shore(x, z) + noise(x, z, 20, 7) * 14 < -24 or (rocky > 0.4 and y > 5) then
		return if patch > 0.05 then Enum.Material.LeafyGrass else Enum.Material.Grass
	end
	return Enum.Material.Sand
end

-- Writes land and sea for a rectangle; every number must be a multiple of 4.
function Terrain.build(center: Vector3, x0: number, x1: number, z0: number, z1: number)
	local SPAN = 64
	local layers = (TOP_Y - FLOOR_Y) / CELL
	local air, water = Enum.Material.Air, Enum.Material.Water
	for startX = x0, x1 - 1, SPAN do
		for startZ = z0, z1 - 1, SPAN do
			local endX, endZ = math.min(startX + SPAN, x1), math.min(startZ + SPAN, z1)
			local nx, nz = (endX - startX) / CELL, (endZ - startZ) / CELL
			local solid, amount, liquid = table.create(nx), table.create(nx), table.create(nx)
			for ix = 1, nx do
				solid[ix], amount[ix], liquid[ix] =
					table.create(layers), table.create(layers), table.create(layers)
				for iy = 1, layers do
					solid[ix][iy], amount[ix][iy] = table.create(nz, air), table.create(nz, 0)
					liquid[ix][iy] = table.create(nz, 0)
				end
			end
			for ix = 1, nx do
				for iz = 1, nz do
					local x, z = startX + (ix - 0.5) * CELL, startZ + (iz - 0.5) * CELL
					local y, rocky = Terrain.height(x, z)
					if x > CELLAR[1] and x < CELLAR[2] and z > CELLAR[3] and z < CELLAR[4] then
						y = -4
					end
					local east, south = Terrain.height(x + CELL, z), Terrain.height(x, z + CELL)
					local slope = math.max(math.abs(east - y), math.abs(south - y)) / CELL
					local material = groundMaterial(x, z, y, rocky, slope)
					for iy = 1, layers do
						local bottom = FLOOR_Y + (iy - 1) * CELL
						local fill = math.clamp((y - RENDER_LIFT - bottom) / CELL, 0, 1)
						if fill > 0 then
							solid[ix][iy][iz], amount[ix][iy][iz] = material, fill
						end
						if bottom < 0 and fill < 1 then
							liquid[ix][iy][iz] = 1
						end
					end
				end
			end
			local low = center + Vector3.new(startX, FLOOR_Y, startZ)
			local high = center + Vector3.new(endX, TOP_Y, endZ)
			Workspace.Terrain:WriteVoxelChannels(Region3.new(low, high), CELL, {
				SolidMaterial = solid,
				SolidOccupancy = amount,
				LiquidOccupancy = liquid,
			})
			task.wait()
		end
	end
	return water
end

-- A point on the finished ground, for everything that has to stand on it.
function Terrain.ground(center: Vector3, x: number, z: number): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	params.IgnoreWater = true
	local from = center + Vector3.new(x, TOP_Y, z)
	local hit = Workspace:Raycast(from, Vector3.new(0, FLOOR_Y - TOP_Y, 0), params)
	return if hit then hit.Position else center + Vector3.new(x, Terrain.height(x, z), z)
end

return Terrain
