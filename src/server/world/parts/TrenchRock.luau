-- Basalt landscape of the Midnight Trench in terrain: sea stacks at the surface and the canyon in the deep.
-- Works on whole 4 stud voxels and keeps the water that is already there.
local Workspace = game:GetService("Workspace")

local TrenchRock = {}

local VOXEL = 4
local CHANNELS = { "SolidMaterial", "SolidOccupancy", "LiquidOccupancy" }
local AIR, BASALT, SLATE, ROCK =
	Enum.Material.Air, Enum.Material.Basalt, Enum.Material.Slate, Enum.Material.Rock

local function snap(value: number, up: boolean): number
	return (if up then math.ceil(value / VOXEL) else math.floor(value / VOXEL)) * VOXEL
end

-- Calls sample(x, z) once per column of voxels; it returns inside(y) -> (occupancy, material?).
-- carve = true also removes what was there, so a rebuild never leaves old rock behind.
local function sculpt(low: Vector3, high: Vector3, carve: boolean, sample)
	local terrain = Workspace.Terrain
	local slice = 64
	low = Vector3.new(snap(low.X, false), snap(low.Y, false), snap(low.Z, false))
	high = Vector3.new(snap(high.X, true), snap(high.Y, true), snap(high.Z, true))
	for startX = low.X, high.X - 1, slice do
		for startZ = low.Z, high.Z - 1, slice do
			local region = Region3.new(
				Vector3.new(startX, low.Y, startZ),
				Vector3.new(math.min(startX + slice, high.X), high.Y, math.min(startZ + slice, high.Z))
			)
			local data = terrain:ReadVoxelChannels(region, VOXEL, CHANNELS)
			local size = region.Size / VOXEL
			data.Size = nil -- the write below refuses it
			for ix = 1, size.X do
				local x = startX + (ix - 0.5) * VOXEL
				for iz = 1, size.Z do
					local inside = sample(x, startZ + (iz - 0.5) * VOXEL)
					if not inside then
						continue
					end
					for iy = 1, size.Y do
						local amount, material = inside(low.Y + (iy - 0.5) * VOXEL)
						amount = math.clamp(amount, 0, 1)
						local solids = data.SolidOccupancy[ix][iy]
						if amount > (if carve then -1 else solids[iz]) then
							solids[iz] = amount
							data.SolidMaterial[ix][iy][iz] = if amount > 0 then material or BASALT else AIR
						end
					end
				end
			end
			terrain:WriteVoxelChannels(region, VOXEL, data)
			task.wait()
		end
	end
end

local function noise(x: number, y: number, z: number): number
	return math.clamp(math.noise(x, y, z), -1, 1)
end

-- Broken basalt columns: every hexagon of the ground plan has its own height.
local function column(x: number, z: number, width: number): (number, number)
	local row = math.round(z / (width * 0.87))
	local shift = if row % 2 == 0 then 0 else 0.5
	local index = math.round(x / width - shift)
	return (index + shift) * width, row * width * 0.87
end

-- A sea stack with a wide foot and a broken crown. foot is on the sea bed, lean moves the top sideways.
function TrenchRock.stack(foot: Vector3, radius: number, height: number, seed: number, lean: Vector3?)
	local tilt = lean or Vector3.zero
	local reach = Vector3.new(radius * 1.5 + math.abs(tilt.X), 0, radius * 1.5 + math.abs(tilt.Z))
	sculpt(foot - reach, foot + reach + Vector3.new(0, height * 1.1, 0), false, function(x, z)
		local cx, cz = column(x, z, 9)
		local rough = noise(cx * 0.093, seed, cz * 0.093) * 0.34 + noise(cx * 0.31, cz * 0.31, seed) * 0.2
		return function(y)
			local up = (y - foot.Y) / height
			local dx, dz = cx - foot.X - tilt.X * up, cz - foot.Z - tilt.Z * up
			local out = math.sqrt(dx * dx + dz * dz) / radius + rough
			-- wide at the foot, almost straight in the middle, pointed on top
			local limit = 1 - 0.55 * up ^ 0.5 - 0.42 * math.max(0, up) ^ 5
			local ledge = noise(x * 0.05, y * 0.09, z * 0.05 + seed) * 0.16
			local amount = if up > 1.05 then 0 else (limit + ledge - out) * radius / VOXEL + 0.5
			local flat = noise(cx * 0.2, y * 0.03, cz * 0.2 + seed)
			return amount, if flat > 0.34 then SLATE elseif flat < -0.42 then ROCK else BASALT
		end
	end)
end

-- The deep canyon. origin is the centre of the water surface; the dock lies at +Z, the ravine runs on at -Z.
-- half: distance to the side walls at the water, floor and top: studs below and above the water.
function TrenchRock.canyon(origin: Vector3, half: number, floor: number, top: number)
	local edge = half + 48
	local low = origin + Vector3.new(-edge, -floor - 16, -196)
	local high = origin + Vector3.new(edge, top + 28, 176)
	sculpt(low, high, true, function(wx, wz)
		local x, z = wx - origin.X, wz - origin.Z
		local cx, cz = column(x, z, 11)
		local rough = noise(cx * 0.021, 3.3, cz * 0.021) * 26 + noise(cx * 0.12, 8.1, cz * 0.12) * 11
		-- the walls close in towards the far end and bend away there
		local far = math.clamp((-cz - 60) / 130, 0, 1)
		local width = half - far * 62
		local side = math.abs(cx + far * far * 46) + rough - width
		local back = math.max(cz + rough * 0.4 - 152, -cz + rough - 176)
		local rocky = noise(cx * 0.035, 21.7, cz * 0.035)
		local near = math.clamp((z - 40) / 30, 0, 1) -- deep and clear water around the dock
		local ground = -floor + 5 + noise(x * 0.04, 1.9, z * 0.04) * 9
		-- broken columns that come up out of the water along the walls
		local shore = math.clamp(1 + side / 34, 0, 1)
		ground += shore * (30 + rocky * 30) * (1 - near * 0.75)
		local roof = top
			- shore * 34
			+ noise(cx * 0.03, 40.2, cz * 0.03) * 24
			- math.max(0, noise(cx * 0.16, 9.4, cz * 0.16) - 0.25) * 90
		return function(wy)
			local y = wy - origin.Y
			local ledge = noise(cx * 0.05, y * 0.045, cz * 0.05) * 15
			local lean = math.max(0, y) * 0.16 -- the walls lean in over the water
			local wall = math.max(side + ledge + lean, back + ledge)
			local amount = math.max(wall, ground - y, y - roof) / VOXEL + 0.5
			local vein = noise(cx * 0.09, y * 0.02, cz * 0.09 + 5)
			return amount, if vein > 0.38 then SLATE elseif vein < -0.5 then ROCK else BASALT
		end
	end)
end

-- A natural rock arch between two points on the sea bed, rise studs high in the middle.
function TrenchRock.arch(from: Vector3, to: Vector3, rise: number, thick: number, seed: number)
	local points = {}
	for step = 0, 24 do
		local t = step / 24
		-- steep legs and a flatter crown
		local lift = 1 - math.abs(2 * t - 1) ^ 3.2
		table.insert(points, {
			at = from:Lerp(to, t) + Vector3.new(0, rise * lift, noise(t * 5, seed, 0.4) * 14),
			radius = thick * (1.75 - 1.05 * lift) * (1 + noise(t * 9, seed, 7.7) * 0.35),
		})
	end
	local pad = Vector3.new(thick * 2, 0, thick * 2 + 14)
	local low = from:Min(to) - pad
	local high = from:Max(to) + pad + Vector3.new(0, rise + thick * 1.6, 0)
	sculpt(low, high, false, function(x, z)
		local cx, cz = column(x, z, 9)
		local rough = noise(cx * 0.14, seed, cz * 0.14) * 0.45
		return function(y)
			local best = -math.huge
			for _, point in points do
				local gap = Vector3.new(cx, y, cz) - point.at
				local ledge = noise(x * 0.05, y * 0.1, seed) * 0.3
				best = math.max(best, (1 + rough + ledge) * point.radius - gap.Magnitude)
			end
			return best / VOXEL + 0.5, if noise(cx * 0.1, y * 0.03, cz * 0.1) > 0.3 then SLATE else BASALT
		end
	end)
end

return TrenchRock
