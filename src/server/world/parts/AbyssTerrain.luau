-- Rock of the Crystal Abyss: a density field sampled per voxel, so cliffs and vaults look grown instead of stacked.
local Workspace = game:GetService("Workspace")

local AbyssTerrain = {}

local CELL = 4
local FIRST_SLOT, LAST_SLOT = 23, 63 -- the slots below hold the default materials of every zone
local AIR = 0

-- Tinted rock that only this zone uses; the plain materials keep their colour elsewhere.
function AbyssTerrain.slot(material: Enum.Material, color: Color3): number
	local terrain = Workspace.Terrain
	local free
	for index = FIRST_SLOT, LAST_SLOT do
		local base, _, tint = terrain:GetMaterialSlot(index)
		if base == nil then
			free = free or index
		elseif base == material and tint:ToHex() == color:ToHex() then
			return index
		end
	end
	assert(free, "no terrain material slot left")
	terrain:SetMaterialSlot(free, material, "", color)
	return free
end

function AbyssTerrain.smooth(from: number, to: number, value: number): number
	local t = math.clamp((value - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Fractal noise, about -1 to 1.
function AbyssTerrain.noise(x: number, y: number, z: number, size: number): number
	return math.noise(x / size, y / size, z / size)
		+ 0.45 * math.noise(x / size * 2.3 + 17, y / size * 2.3, z / size * 2.3)
end

-- Writes the box from low to high (relative to origin, multiples of 4). field(x, y, z) returns studs of rock around
-- that point (negative is open) and the material slot. Open cells below y = 0 become water.
-- needed(x, z) may skip whole blocks of 32 studs that hold no rock.
function AbyssTerrain.write(
	origin: Vector3,
	low: Vector3,
	high: Vector3,
	field: (number, number, number) -> (number, number),
	needed: ((number, number, number) -> boolean)?
)
	local block = 32
	local layers = (high.Y - low.Y) / CELL
	for blockX = low.X, high.X - 1, block do
		for blockZ = low.Z, high.Z - 1, block do
			local wide, deep = math.min(block, high.X - blockX), math.min(block, high.Z - blockZ)
			if needed and not needed(blockX + wide / 2, blockZ + deep / 2, block) then
				continue
			end
			local slots, solid, liquid = {}, {}, {}
			for i = 1, wide / CELL do
				local x = blockX + (i - 0.5) * CELL
				slots[i], solid[i], liquid[i] = {}, {}, {}
				for j = 1, layers do
					local y = low.Y + (j - 0.5) * CELL
					local slotRow, solidRow, liquidRow = {}, {}, {}
					for k = 1, deep / CELL do
						local density, slot = field(x, y, blockZ + (k - 0.5) * CELL)
						local filled = math.clamp(density / CELL + 0.5, 0, 1)
						slotRow[k] = if filled > 0 then slot else AIR
						solidRow[k] = filled
						liquidRow[k] = if y < 0 and filled < 1 then 1 else 0
					end
					slots[i][j], solid[i][j], liquid[i][j] = slotRow, solidRow, liquidRow
				end
			end
			local corner = origin + Vector3.new(blockX, low.Y, blockZ)
			Workspace.Terrain:WriteVoxelChannels(
				Region3.new(corner, corner + Vector3.new(wide, high.Y - low.Y, deep)),
				CELL,
				{ SolidMaterialIndex = slots, SolidOccupancy = solid, LiquidOccupancy = liquid }
			)
		end
		task.wait()
	end
end

return AbyssTerrain
