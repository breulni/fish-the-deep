-- Writes limestone rocks into the open sea around the start as smooth terrain. The shapes come from ReefLand, and so
-- do the tints: equal tints share a terrain slot, so the start costs no slots of its own.
local ReefLand = require(script.Parent.ReefLand)

local Rock = {}

local M = Enum.Material
local CELL = 4
local CHUNK = 64
local CHANNELS = { "SolidMaterialIndex", "SolidOccupancy" }
local FIRST_FREE, LAST = 23, 63 -- lower slots are the default materials

local noise = math.noise
local rgb = Color3.fromRGB

local TINTS = {
	cliff = { M.Rock, rgb(148, 141, 126) },
	pale = { M.Rock, rgb(178, 168, 146) },
	stain = { M.Rock, rgb(116, 109, 97) },
	wet = { M.Slate, rgb(66, 66, 58) },
	grass = { M.Grass, rgb(92, 104, 56) },
	bush = { M.LeafyGrass, rgb(74, 92, 48) },
}

local function slotFor(look: { any }): number
	local terrain = workspace.Terrain
	local free
	for index = FIRST_FREE, LAST do
		local base, _, tint = terrain:GetMaterialSlot(index)
		if base == nil then
			free = free or index
		elseif base == look[1] and tint and tint:ToHex() == look[2]:ToHex() then
			return index
		end
	end
	assert(free, "no free terrain material slot")
	terrain:SetMaterialSlot(free, look[1], "", look[2])
	return free
end

local function material(rock, x: number, y: number, z: number): string
	-- Open air just above means a ledge or the top: that is where the green grows.
	if y > 9 and rock.density(x, y + 5, z) < 0 then
		return if noise(x / 9, y / 9, z / 9) > 0.1 then "grass" else "bush"
	elseif y < 3.5 + noise(x / 12, z / 12, 2) * 2 then
		return "wet"
	end
	local grain = noise(x / 11, y / 52, z / 11) -- long vertical rain streaks
	return if grain > 0.22 then "pale" elseif grain < -0.26 then "stain" else "cliff"
end

local function write(center: Vector3, rock, slot: { [string]: number })
	local terrain = workspace.Terrain
	local low = Vector3.new(rock.min.X // CELL, rock.min.Y // CELL, rock.min.Z // CELL) * CELL
	local high = Vector3.new(
		math.ceil(rock.max.X / CELL),
		math.ceil(rock.max.Y / CELL),
		math.ceil(rock.max.Z / CELL)
	) * CELL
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
						local x = from.X + (ix - 0.5) * CELL
						local y = from.Y + (iy - 0.5) * CELL
						local z = from.Z + (iz - 0.5) * CELL
						local solid = math.clamp(rock.density(x, y, z) / CELL + 0.5, 0, 1)
						if solid > old and solid >= 0.04 then
							row[iz] = solid
							materials[ix][iy][iz] = slot[material(rock, x, y, z)]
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

-- rocks: results of ReefLand.stack and ReefLand.arch, in studs from the center.
function Rock.build(center: Vector3, rocks: { any })
	local slot = {}
	for name, look in TINTS do
		slot[name] = slotFor(look)
	end
	for _, rock in rocks do
		write(center, rock, slot)
	end
end

Rock.top = ReefLand.top

return Rock
