-- Walkable things of the Kelp Forest: round platforms, rope bridges, ramps and huts.
local WorldKit = require(script.Parent.Parent.WorldKit)
local KelpPlants = require(script.Parent.KelpPlants)

local KelpWalk = {}

local WOOD = Color3.fromRGB(122, 88, 58)
local WOOD_DARK = Color3.fromRGB(78, 56, 42)
local ROPE = Color3.fromRGB(176, 150, 104)
local MOSS = Color3.fromRGB(70, 112, 62)

-- Round deck with its top at `center`.
function KelpWalk.platform(folder, center: Vector3, radius: number)
	for index, layer in { { radius, 0, 1, WOOD }, { radius + 0.8, -0.9, 0.9, WOOD_DARK } } do
		WorldKit.part({
			Name = "Platform" .. index,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(layer[3], layer[1] * 2, layer[1] * 2),
			CFrame = CFrame.new(center + Vector3.new(0, layer[2] - layer[3] / 2, 0))
				* CFrame.Angles(0, 0, math.pi / 2),
			Color = layer[4],
			Material = Enum.Material.WoodPlanks,
			Parent = folder,
		})
	end
	for index = 1, 4 do
		local angle = index * math.pi / 2 + 0.4
		local at = center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius * 0.75
		KelpPlants.rod(folder, Vector3.new(at.X, -14, at.Z), at - Vector3.new(0, 1.8, 0), 1.3, WOOD_DARK)
	end
end

-- Plank bridge that sags a little, with rope rails on both sides.
function KelpWalk.bridge(folder, from: Vector3, to: Vector3, width: number)
	local length = (to - from).Magnitude
	local count = math.ceil(length / 5)
	local side = (to - from).Unit:Cross(Vector3.yAxis).Unit * (width / 2)
	local sag = math.min(1.2, length / 40)
	local function point(t: number): Vector3
		return from:Lerp(to, t) - Vector3.new(0, math.sin(t * math.pi) * sag + 0.3, 0)
	end
	for index = 1, count do
		local a, b = point((index - 1) / count), point(index / count)
		WorldKit.part({
			Name = "Plank",
			Size = Vector3.new(width, 0.6, (b - a).Magnitude - 0.3),
			CFrame = CFrame.lookAt((a + b) / 2, b),
			Color = if index % 2 == 0 then WOOD else WOOD:Lerp(WOOD_DARK, 0.35),
			Material = Enum.Material.WoodPlanks,
			Parent = folder,
		})
	end
	local lift = Vector3.new(0, 3, 0)
	for _, sign in { -1, 1 } do
		local edge = side * sign
		local posts = math.max(2, math.ceil(length / 16))
		for index = 0, posts - 1 do
			local a, b = point(index / posts) + edge, point((index + 1) / posts) + edge
			KelpPlants.rod(folder, a, a + lift, 0.5, WOOD_DARK)
			KelpPlants.rod(folder, a + lift, b + lift, 0.3, ROPE)
		end
		local last = point(1) + edge
		KelpPlants.rod(folder, last, last + lift, 0.5, WOOD_DARK)
	end
end

function KelpWalk.ramp(folder, edge: Vector3, direction: Vector3, width: number)
	local foot = edge + direction * 9 + Vector3.new(0, -7, 0)
	WorldKit.part({
		Name = "Ramp",
		Size = Vector3.new(width, 0.8, (foot - edge).Magnitude),
		CFrame = CFrame.lookAt((edge + foot) / 2, foot) * CFrame.new(0, -0.4, 0),
		Color = WOOD,
		Material = Enum.Material.WoodPlanks,
		Parent = folder,
	})
end

-- Stall under a mossy leaf roof. Returns the counter for the prompt.
function KelpWalk.stall(folder, frame: CFrame, color: Color3, text: string): BasePart
	local counter = WorldKit.part({
		Name = "Counter",
		Size = Vector3.new(8, 3, 3),
		CFrame = frame * CFrame.new(0, 1.5, 0),
		Color = WOOD_DARK,
		Material = Enum.Material.WoodPlanks,
		Parent = folder,
	})
	WorldKit.part({
		Size = Vector3.new(9, 0.5, 3.8),
		CFrame = frame * CFrame.new(0, 3.2, 0),
		Color = color,
		Parent = folder,
	})
	for _, x in { -4.4, 4.4 } do
		WorldKit.decor({
			Size = Vector3.new(0.7, 9, 0.7),
			CFrame = frame * CFrame.new(x, 4.5, 2),
			Color = WOOD_DARK,
			Parent = folder,
		})
	end
	for _, sign in { -1, 1 } do
		KelpPlants.ellipsoid(
			folder,
			frame * CFrame.new(sign * 2.6, 9.2, 1) * CFrame.Angles(0, 0, -sign * math.rad(20)),
			Vector3.new(8, 0.8, 7),
			if sign == 1 then MOSS else MOSS:Lerp(color, 0.25)
		)
	end
	WorldKit.sign(text, frame * CFrame.new(0, 11.4, -1), Vector3.new(9, 2.4, 0.4), color, folder)
	for _, x in { -5.2, 5.2 } do
		KelpPlants.lantern(folder, (frame * CFrame.new(x, 7, -0.5)).Position, false)
	end
	return counter
end

-- Lamp post with a lit lantern.
function KelpWalk.lamp(folder, at: Vector3)
	KelpPlants.rod(folder, at, at + Vector3.new(0, 6.5, 0), 0.6, WOOD_DARK)
	KelpPlants.lantern(folder, at + Vector3.new(0, 7.8, 0), true)
end

return KelpWalk
