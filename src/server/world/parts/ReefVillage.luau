-- The floating dock village of the Coral Reef: decks, walkways, ramps, huts and stalls.
local WorldKit = require(script.Parent.Parent.WorldKit)
local ReefCoral = require(script.Parent.ReefCoral)

local ReefVillage = {}

local WOOD = Color3.fromRGB(196, 144, 92)
local WOOD_DARK = Color3.fromRGB(138, 94, 62)
local CREAM = Color3.fromRGB(255, 238, 210)
local COLORS = ReefCoral.COLORS

-- Plank deck with its top at `top`, a coral trim and barrel floats under it.
function ReefVillage.deck(folder, center: Vector3, width: number, depth: number, trim: Color3)
	local top = center.Y
	local planks = math.max(1, math.floor(depth / 6))
	for index = 1, planks do
		local z = center.Z - depth / 2 + (index - 0.5) * depth / planks
		WorldKit.part({
			Name = "Plank",
			Size = Vector3.new(width, 1, depth / planks),
			CFrame = CFrame.new(center.X, top - 0.5, z),
			Color = if index % 2 == 0 then WOOD else WOOD:Lerp(WOOD_DARK, 0.25),
			Material = Enum.Material.WoodPlanks,
			Parent = folder,
		})
	end
	for _, sign in { -1, 1 } do
		WorldKit.part({
			Size = Vector3.new(0.8, 1.4, depth + 0.4),
			CFrame = CFrame.new(center.X + sign * (width / 2 + 0.2), top - 0.8, center.Z),
			Color = trim,
			Parent = folder,
		})
		local other = sign
		do
			local x = center.X + sign * (width / 2 - 2)
			local z = center.Z + other * (depth / 2 - 2)
			ReefCoral.rod(
				folder,
				Vector3.new(x, top - 4.5, z),
				Vector3.new(x, top - 1, z),
				3.6,
				if sign == 1 then COLORS.orange else COLORS.teal
			)
		end
	end
end

-- A walkable slope from a deck edge down into the water, so swimmers can climb out.
function ReefVillage.ramp(folder, edge: Vector3, direction: Vector3, width: number)
	local foot = edge + direction * 9 + Vector3.new(0, -7, 0)
	local length = (foot - edge).Magnitude
	WorldKit.part({
		Name = "Ramp",
		Size = Vector3.new(width, 0.8, length),
		CFrame = CFrame.lookAt((edge + foot) / 2, foot) * CFrame.new(0, -0.4, 0),
		Color = WOOD,
		Material = Enum.Material.WoodPlanks,
		Parent = folder,
	})
end

function ReefVillage.post(folder, at: Vector3, color: Color3)
	ReefCoral.rod(folder, at, at + Vector3.new(0, 3.4, 0), 1, WOOD_DARK)
	ReefCoral.ball(folder, at + Vector3.new(0, 3.8, 0), Vector3.one * 1.6, color)
end

-- Rope fence between posts, only for looks.
function ReefVillage.rail(folder, from: Vector3, to: Vector3, color: Color3)
	local count = math.max(1, math.floor((to - from).Magnitude / 12))
	for index = 0, count do
		ReefVillage.post(folder, from:Lerp(to, index / count), color)
	end
	local lift = Vector3.new(0, 2.8, 0)
	ReefCoral.rod(folder, from + lift, to + lift, 0.35, CREAM)
end

-- Round hut with a layered shell-like roof.
function ReefVillage.hut(folder, base: Vector3, radius: number, roof: Color3)
	for index = 1, 6 do
		local angle = index * math.pi / 3
		local at = base + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius * 0.85
		ReefCoral.rod(folder, at, at + Vector3.new(0, 9, 0), 1, CREAM)
	end
	for index = 1, 5 do
		local size = radius * (1.45 - index * 0.25)
		ReefCoral.disc(
			folder,
			base + Vector3.new(0, 8.4 + index * 1.5, 0),
			size,
			1.6,
			if index % 2 == 1 then roof else CREAM
		)
	end
	ReefCoral.ball(folder, base + Vector3.new(0, 17.6, 0), Vector3.one * 2.4, COLORS.yellow)
end

-- A counter with a striped awning. Returns the counter so the caller can hang a prompt on it.
function ReefVillage.stall(folder, frame: CFrame, color: Color3, text: string): BasePart
	local counter = WorldKit.part({
		Name = "Counter",
		Size = Vector3.new(9, 3, 3),
		CFrame = frame * CFrame.new(0, 1.5, 0),
		Color = color,
		Parent = folder,
	})
	WorldKit.part({
		Size = Vector3.new(10, 0.6, 4),
		CFrame = frame * CFrame.new(0, 3.2, 0),
		Color = CREAM,
		Parent = folder,
	})
	for _, x in { -4.6, 4.6 } do
		WorldKit.decor({
			Size = Vector3.new(0.6, 10, 0.6),
			CFrame = frame * CFrame.new(x, 5, 2.5),
			Color = WOOD_DARK,
			Parent = folder,
		})
	end
	for index = 0, 5 do
		WorldKit.decor({
			Size = Vector3.new(1.8, 0.4, 6),
			CFrame = frame * CFrame.new(-4.5 + index * 1.8, 10, 0.8) * CFrame.Angles(math.rad(-14), 0, 0),
			Color = if index % 2 == 0 then color else CREAM,
			Parent = folder,
		})
	end
	WorldKit.sign(text, frame * CFrame.new(0, 12.4, -1.6), Vector3.new(10, 2.6, 0.4), color, folder)
	return counter
end

-- Two tall poles with a string of little flags.
function ReefVillage.bunting(folder, from: Vector3, to: Vector3, height: number)
	local lift = Vector3.new(0, height, 0)
	for _, foot in { from, to } do
		ReefCoral.rod(folder, foot, foot + lift, 0.9, CREAM)
		ReefCoral.ball(folder, foot + lift, Vector3.one * 2, COLORS.yellow)
	end
	ReefCoral.rod(folder, from + lift, to + lift, 0.2, WOOD_DARK)
	local flags = { COLORS.pink, COLORS.yellow, COLORS.teal, COLORS.orange, COLORS.purple }
	for index = 1, 7 do
		local at = (from + lift):Lerp(to + lift, index / 8)
		WorldKit.decor({
			Size = Vector3.new(0.2, 1.8, 1.8),
			CFrame = CFrame.lookAt(at, at + (to - from).Unit:Cross(Vector3.yAxis))
				* CFrame.new(0, -1.2, 0)
				* CFrame.Angles(0, 0, math.pi / 4)
				* CFrame.Angles(0, math.pi / 2, 0),
			Color = flags[(index - 1) % #flags + 1],
			Parent = folder,
		})
	end
end

-- Ring of floats that marks a good place to cast.
function ReefVillage.marker(folder, at: Vector3)
	for index = 1, 6 do
		local angle = index * math.pi / 3
		ReefCoral.ball(
			folder,
			at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 4,
			Vector3.one * 1.4,
			if index % 2 == 0 then COLORS.red else CREAM
		)
	end
end

return ReefVillage
