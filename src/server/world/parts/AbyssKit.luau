-- Faceted glowing crystals, the signature shape of the Crystal Abyss.
local WorldKit = require(script.Parent.Parent.WorldKit)

local AbyssKit = {}

AbyssKit.VIOLET = Color3.fromRGB(146, 82, 255)
AbyssKit.CYAN = Color3.fromRGB(56, 214, 245)
AbyssKit.PINK = Color3.fromRGB(255, 96, 204)
AbyssKit.COLORS = { AbyssKit.VIOLET, AbyssKit.CYAN, AbyssKit.PINK }

local DARK = Color3.fromRGB(16, 8, 40)

local function piece(
	folder,
	class: string,
	cframe: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material
)
	return WorldKit.decor({
		ClassName = class,
		CFrame = cframe,
		Size = size,
		Color = color,
		Material = material,
		CastShadow = false,
		Parent = folder,
	})
end

-- A small crystal with a slanted point: two parts, so there can be many of them.
function AbyssKit.shard(folder, base: CFrame, width: number, length: number, color: Color3)
	local tip = math.min(width * 1.6, length * 0.45)
	local body = length - tip
	local size = Vector3.new(width, body, width)
	piece(folder, "Part", base * CFrame.new(0, body / 2, 0), size, color:Lerp(DARK, 0.4), Enum.Material.Neon)
	local point = base * CFrame.new(0, body + tip / 2, 0)
	local top = Vector3.new(width, tip, width)
	piece(folder, "WedgePart", point, top, color:Lerp(DARK, 0.1), Enum.Material.Neon)
end

-- A big crystal: square prism with a pyramid tip. base is the foot, its UpVector the growing direction.
-- Neon has no shading, so the facets get their own brightness.
function AbyssKit.crystal(folder, base: CFrame, width: number, length: number, color: Color3)
	local tip = math.min(width * 1.4, length * 0.4)
	local body = length - tip
	local middle = base * CFrame.new(0, body / 2, 0)
	local size = Vector3.new(width, body, width)
	piece(folder, "Part", middle, size, color:Lerp(DARK, 0.45), Enum.Material.Neon)
	local edge = piece(
		folder,
		"Part",
		middle * CFrame.Angles(0, math.pi / 4, 0),
		Vector3.new(width * 0.76, body, width * 0.76),
		color:Lerp(DARK, 0.2),
		Enum.Material.Neon
	)
	edge.Transparency = 0.1
	local half = width / 2
	for quarter = 0, 3 do
		local turn = base * CFrame.new(0, body, 0) * CFrame.Angles(0, quarter * math.pi / 2, 0)
		piece(
			folder,
			"CornerWedgePart",
			turn * CFrame.new(-half / 2, tip / 2, half / 2),
			Vector3.new(half, tip, half),
			color:Lerp(DARK, ({ 0.05, 0.3, 0.5, 0.25 })[quarter + 1]),
			Enum.Material.Neon
		)
	end
end

-- A big crystal with small ones leaning out around its foot.
function AbyssKit.cluster(
	folder,
	random: Random,
	foot: Vector3,
	width: number,
	length: number,
	color: Color3,
	small: number
)
	local upright = CFrame.Angles(
		random:NextNumber(-0.12, 0.12),
		random:NextNumber(0, 1.5),
		random:NextNumber(-0.12, 0.12)
	)
	AbyssKit.crystal(folder, CFrame.new(foot) * upright, width, length, color)
	for index = 1, small do
		local angle = index * math.pi * 2 / small + random:NextNumber(0, 0.8)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local lean = random:NextNumber(0.35, 0.7)
		AbyssKit.shard(
			folder,
			CFrame.new(foot + out * width * 0.6) * CFrame.Angles(out.Z * lean, 0, -out.X * lean),
			width * random:NextNumber(0.4, 0.55),
			length * random:NextNumber(0.3, 0.55),
			AbyssKit.COLORS[(index % 3) + 1]
		)
	end
end

return AbyssKit
