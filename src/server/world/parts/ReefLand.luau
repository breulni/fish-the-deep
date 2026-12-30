-- Terrain of the Coral Reef: a shallow lagoon, sand islets, and limestone stacks and arches with green on top.
-- Rocks are written as smooth voxels, so they get real cliffs and overhangs, and players can climb onto the beaches.
local ReefLand = {}

local M = Enum.Material
local CELL = 4
local CHUNK = 64
local FLOOR = -40
local TIDE = 3.5 -- rock below this stays dark and wet

type Rock = { min: Vector3, max: Vector3, density: (number, number, number) -> number }

local noise = math.noise
local rgb = Color3.fromRGB

-- Tinted copies of terrain materials that only this zone uses: name = { base, colour }.
local TINTS = {
	cliff = { M.Rock, rgb(148, 141, 126) },
	pale = { M.Rock, rgb(178, 168, 146) },
	stain = { M.Rock, rgb(116, 109, 97) },
	wet = { M.Slate, rgb(66, 66, 58) },
	reef = { M.Rock, rgb(96, 92, 74) },
	weed = { M.Ground, rgb(74, 84, 60) },
	sand = { M.Sand, rgb(204, 186, 150) },
	grass = { M.Grass, rgb(92, 104, 56) },
	bush = { M.LeafyGrass, rgb(74, 92, 48) },
}
local FIRST_FREE = 23 -- lower slots are the default materials

local function slots(): { [string]: number }
	local terrain = workspace.Terrain
	local found = {}
	for name, look in TINTS do
		local free
		for index = FIRST_FREE, 63 do
			local base, _, tint = terrain:GetMaterialSlot(index)
			if base == nil then
				free = free or index
			elseif base == look[1] and tint and tint:ToHex() == look[2]:ToHex() then
				found[name] = index
				break
			end
		end
		if not found[name] then
			terrain:SetMaterialSlot(free, look[1], "", look[2])
			found[name] = free
		end
	end
	return found
end

local function smooth(from: number, to: number, value: number): number
	local t = math.clamp((value - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

-- A karst tower: narrow notch at the waterline, bulging cliffs above it and a rounded top.
function ReefLand.stack(x: number, z: number, radius: number, height: number, seed: number): Rock
	local reach = radius * 1.5 + 8
	return {
		min = Vector3.new(x - reach, FLOOR - 4, z - reach),
		max = Vector3.new(x + reach, height + 14, z + reach),
		density = function(px, py, pz)
			local dx, dz = px - x, pz - z
			local distance = math.sqrt(dx * dx + dz * dz)
			if distance > reach then
				return -8
			end
			local up = math.clamp(py / height, 0, 1.2)
			local profile = 1.04 - 0.34 * up ^ 1.6
			if py < 9 then
				profile -= 0.2 * smooth(9, 2, py) -- the sea eats the foot of the rock
				profile += 0.5 * smooth(-3, -34, py)
			end
			-- Low frequency along Y gives the tall flutes of limestone cliffs.
			local flute = noise(px / 15 + seed, py / 70, pz / 15) * radius * 0.55
			local ledge = noise(px / 26, py / 11 + seed, pz / 26) * 6
				+ noise(px / 8, py / 13, pz / 8 + seed) * 4.5
			local side = radius * profile + flute + ledge - distance
			local crown = height
				+ noise(px / 17, seed, pz / 17) * height * 0.3
				- (distance / radius) ^ 2 * 10
				- py
			return math.min(side, crown)
		end,
	}
end

-- A natural arch: a thick, uneven rock bow between two feet.
function ReefLand.arch(from: Vector3, to: Vector3, apex: number, thick: number, seed: number): Rock
	local points = {}
	for index = 0, 22 do
		local t = index / 22
		local flat = from:Lerp(to, t)
		local rise = 1 - math.abs(2 * t - 1) ^ 3.2
		local bend = noise(t * 3, seed, 0.5) * 9
		table.insert(points, {
			at = Vector3.new(flat.X + bend, FLOOR + (apex - FLOOR) * rise, flat.Z + bend),
			radius = thick * (0.8 + 0.75 * math.abs(2 * t - 1) ^ 2),
		})
	end
	local reach = thick * 2.2 + 8
	local low = from:Min(to) - Vector3.new(reach, 0, reach)
	local high = from:Max(to) + Vector3.new(reach, 0, reach)
	return {
		min = Vector3.new(low.X, FLOOR - 4, low.Z),
		max = Vector3.new(high.X, apex + reach, high.Z),
		density = function(px, py, pz)
			local at = Vector3.new(px, py, pz)
			local best = -1000
			for _, point in points do
				best = math.max(best, point.radius - (at - point.at).Magnitude)
			end
			if best < -14 then
				return best
			end
			if py < 9 then
				best -= 3 * smooth(9, 2, py)
			end
			return best
				+ noise(px / 16 + seed, py / 34, pz / 16) * thick * 0.75
				+ noise(px / 7, py / 9, pz / 7 + seed) * 3
		end,
	}
end

-- Height of the seabed: a lagoon with a deeper boat lane, reef flats and islets that rise out of it.
local function bed(x: number, z: number, mounds: { any }): number
	local edge = math.sqrt((x / 350) ^ 2 + (z / 345) ^ 2)
	local lagoon = smooth(1, 0.72, edge)
	local lane = smooth(74, 34, math.abs(x))
	local floor = -13 + noise(x / 46, z / 46, 3.3) * 9 + noise(x / 15, z / 15, 8.1) * 2.5
	floor += (-25 + noise(x / 30, z / 60, 1.7) * 4 - floor) * lane
	local height = FLOOR + (floor - FLOOR) * lagoon
	for _, mound in mounds do
		local dx, dz = x - mound[1], z - mound[2]
		local radius, top = mound[3], mound[4]
		local distance = math.sqrt(dx * dx + dz * dz)
		if distance < radius * 2.4 then
			distance += noise(x / 19, z / 19, 5.5) * radius * 0.45
			local rise = smooth(radius * 1.9, radius * 0.35, distance)
			height = math.max(height, -15 + (top + 15) * rise)
		end
	end
	return height
end
ReefLand.bed = bed

-- Height of the topmost rock at a spot, for trees that grow on it. nil when there is only air.
function ReefLand.top(rock: Rock, x: number, z: number): number?
	for y = rock.max.Y, 8, -1 do
		if rock.density(x, y, z) > 0 then
			return y
		end
	end
	return nil
end

local CHANNELS = { "SolidMaterialIndex", "SolidOccupancy" }

-- Runs fill(x, y, z, oldOccupancy) -> occupancy?, material? for every cell between two corners, in small bites.
local function sculpt(center: Vector3, low: Vector3, high: Vector3, fill)
	local terrain = workspace.Terrain
	low = Vector3.new(low.X // CELL, low.Y // CELL, low.Z // CELL) * CELL
	high = Vector3.new(math.ceil(high.X / CELL), math.ceil(high.Y / CELL), math.ceil(high.Z / CELL)) * CELL
	for cx = low.X, high.X - 1, CHUNK do
		for cz = low.Z, high.Z - 1, CHUNK do
			local from = Vector3.new(cx, low.Y, cz)
			local to = Vector3.new(math.min(cx + CHUNK, high.X), high.Y, math.min(cz + CHUNK, high.Z))
			local region = Region3.new(center + from, center + to)
			local data = terrain:ReadVoxelChannels(region, CELL, CHANNELS)
			local materials, solids = data.SolidMaterialIndex, data.SolidOccupancy
			for ix, plane in solids do
				for iy, row in plane do
					for iz, old in row do
						local solid, material = fill(
							from.X + (ix - 0.5) * CELL,
							from.Y + (iy - 0.5) * CELL,
							from.Z + (iz - 0.5) * CELL,
							old
						)
						if solid then
							row[iz] = solid
							materials[ix][iy][iz] = material
						end
					end
				end
			end
			terrain:WriteVoxelChannels(
				region,
				CELL,
				{ SolidMaterialIndex = materials, SolidOccupancy = solids }
			)
		end
		task.wait()
	end
end

local function rockMaterial(rock: Rock, x: number, y: number, z: number): string
	-- Open air just above means a ledge or the top: that is where the green grows.
	if y > 9 and rock.density(x, y + 5, z) < 0 then
		return if noise(x / 9, y / 9, z / 9) > 0.1 then "grass" else "bush"
	elseif y < TIDE + noise(x / 12, z / 12, 2) * 2 then
		return "wet"
	end
	-- Rain leaves long vertical streaks on limestone.
	local grain = noise(x / 11, y / 52, z / 11)
	return if grain > 0.22 then "pale" elseif grain < -0.26 then "stain" else "cliff"
end

function ReefLand.build(center: Vector3, mounds: { any }, rocks: { Rock })
	local slot = slots()
	local column, bedHeight, patch = nil, 0, 0
	sculpt(center, Vector3.new(-352, FLOOR - 4, -348), Vector3.new(352, 12, 348), function(x, y, z)
		local key = x * 4096 + z
		if key ~= column then
			column, bedHeight = key, bed(x, z, mounds)
			patch = noise(x / 21, z / 21, 12.4)
		end
		local depth = bedHeight - y
		if depth <= -CELL / 2 then
			return nil
		end
		local solid = math.clamp(depth / CELL + 0.5, 0, 1)
		if bedHeight > 3.2 and depth < CELL and patch > -0.1 then
			return solid, slot.grass
		end
		-- Dark reef rock and weed between the sand give the lagoon its colours from above.
		if bedHeight < -4 and patch > 0.2 then
			return solid, if patch > 0.38 then slot.wet else slot.reef
		elseif bedHeight < -7 and patch < -0.36 then
			return solid, slot.weed
		end
		return solid, slot.sand
	end)
	for _, rock in rocks do
		sculpt(center, rock.min, rock.max, function(x, y, z, old)
			local solid = math.clamp(rock.density(x, y, z) / CELL + 0.5, 0, 1)
			if solid <= old or solid < 0.04 then
				return nil
			end
			return solid, slot[rockMaterial(rock, x, y, z)]
		end)
	end
end

return ReefLand
