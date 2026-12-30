-- Coral gardens under water and the plants, rocks and beached boats above it. All meshes come from assets/Reef.
local WorldKit = require(script.Parent.Parent.WorldKit)

local ReefCoral = {}

local rgb = Color3.fromRGB

-- Meshes per kind of garden, with their height range and natural tints (multiplied with the texture).
local KINDS = {
	Staghorn = { 5, 10, { rgb(255, 236, 214), rgb(214, 190, 150), rgb(196, 176, 214) } },
	Plate = { 3.5, 7, { rgb(255, 255, 255), rgb(206, 214, 170), rgb(214, 186, 160) } },
	Brain = { 3, 6.5, { rgb(200, 160, 116), rgb(180, 158, 124), rgb(214, 164, 122) } },
	Fan = { 6, 11, { rgb(255, 255, 255), rgb(214, 170, 214), rgb(255, 206, 150) } },
	Sponge = { 4, 8, { rgb(214, 196, 178), rgb(190, 178, 196) } },
	Anemone = { 2.5, 4, { rgb(222, 214, 190), rgb(200, 214, 190) } },
}
local MIX = {
	"Staghorn",
	"Plate",
	"Brain",
	"Staghorn",
	"Fan",
	"Plate",
	"Sponge",
	"Brain",
	"Staghorn",
	"Anemone",
	"Plate",
	"Fan",
}

function ReefCoral.tint(part: MeshPart, color: Color3)
	local look = part:FindFirstChildOfClass("SurfaceAppearance")
	if look then
		look.Color = color
	end
end

-- Scenery mesh with a turn, a small lean and a tint.
function ReefCoral.place(
	folder,
	rng: Random,
	name: string,
	at: Vector3,
	height: number,
	color: Color3?,
	lean: number?
)
	local tilt = math.rad(lean or 6)
	local frame = CFrame.new(at)
		* CFrame.Angles(rng:NextNumber(-tilt, tilt), rng:NextNumber(0, 6.28), rng:NextNumber(-tilt, tilt))
	local part =
		WorldKit.mesh("Reef", name, frame, folder, { height = height, decor = true, sink = height * 0.08 })
	if color then
		ReefCoral.tint(part, color)
	end
	return part
end

-- A garden: big colonies in the middle, small ones around it, all just under the surface.
-- ground(x, z) gives the seabed height at a world position.
function ReefCoral.garden(folder, rng: Random, center: Vector3, radius: number, count: number, ground)
	local start = rng:NextInteger(0, #MIX - 1)
	for index = 1, count do
		local share = math.sqrt((index - 0.5) / count)
		local angle = index * 2.4 + rng:NextNumber(-0.3, 0.3)
		local x = center.X + math.cos(angle) * radius * share
		local z = center.Z + math.sin(angle) * radius * share
		local y = ground(x, z)
		if y < -3 then
			local name = MIX[(start + index) % #MIX + 1]
			local kind = KINDS[name]
			local height = rng:NextNumber(kind[1], kind[2]) * (1.35 - share * 0.5)
			height = math.min(height, -y - 0.8)
			local part = ReefCoral.place(
				folder,
				rng,
				name,
				Vector3.new(x, y, z),
				height,
				kind[3][rng:NextInteger(1, #kind[3])]
			)
			part.CastShadow = height > 6
		end
	end
end

return ReefCoral
