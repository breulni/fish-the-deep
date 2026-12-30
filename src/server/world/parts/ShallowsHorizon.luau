-- The promise on the horizon: coral, giant kelp, the trench and a crystal peak, all beside the boat lane.
local Props = require(script.Parent.ShallowsProps)

local Horizon = {}

local NEON = { Material = Enum.Material.Neon }

local function beam(parent: Instance, base: Vector3, color: Color3, height: number)
	for width, clear in { [5] = 0.55, [13] = 0.88 } do
		local part =
			Props.pole(parent, CFrame.new(base + Vector3.new(0, height / 2, 0)), height, width, color)
		part.Material, part.Transparency, part.CastShadow = Enum.Material.Neon, clear, false
	end
end

local function coral(parent: Instance, base: Vector3, color: Color3, scale: number)
	local function branch(from: CFrame, length: number, width: number, depth: number)
		Props.pole(parent, from * CFrame.new(0, length / 2, 0), length, width, color)
		local tip = from * CFrame.new(0, length, 0)
		if depth == 0 then
			Props.blob(parent, tip, Vector3.one * width * 2, color)
			return
		end
		for _, side in { -1, 1 } do
			branch(tip * CFrame.Angles(side * 0.25, 0, side * 0.6), length * 0.7, width * 0.7, depth - 1)
		end
	end
	branch(CFrame.new(base), 14 * scale, 5 * scale, 2)
end

local function kelp(parent: Instance, base: Vector3, height: number, phase: number)
	local at = base
	for index = 1, 5 do
		local sway = math.sin(index * 1.4 + phase) * 5
		local top = Vector3.new(base.X + sway, base.Y + index * height / 5, base.Z)
		local green = Color3.fromRGB(46, 120 + index * 16, 74)
		local middle = CFrame.lookAt((at + top) / 2, top) * CFrame.Angles(math.pi / 2, 0, 0)
		Props.decor(parent, middle, Vector3.new(3.5, (top - at).Magnitude + 1, 1), green)
		local side = if index % 2 == 0 then 1 else -1
		Props.blob(
			parent,
			CFrame.new(top + Vector3.new(side * 5, -3, 0)) * CFrame.Angles(0, 0, side * 0.5),
			Vector3.new(10, 3.5, 1),
			green
		)
		at = top
	end
end

local function crystal(parent: Instance, cframe: CFrame, height: number, width: number, color: Color3)
	Props.decor(parent, cframe * CFrame.new(0, height / 2, 0), Vector3.new(width, height, width), color, NEON)
	local tip = cframe * CFrame.new(0, height + width * 0.45, 0) * CFrame.Angles(0, math.pi / 4, 0)
	Props.decor(
		parent,
		tip * CFrame.Angles(math.pi / 4, 0, math.pi / 4),
		Vector3.one * width * 0.68,
		color,
		NEON
	)
end

function Horizon.build(folder: Instance, center: Vector3)
	local model = Instance.new("Model")
	model.Name = "Horizon"
	-- streaming would otherwise drop the view that should pull players further out
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = folder
	local function at(x: number, y: number, z: number): Vector3
		return center + Vector3.new(x, y, z)
	end

	-- friendly clouds, also behind the island for the view from the sea
	for _, cloud in { { -220, 130, -330 }, { 40, 165, -380 }, { 260, 120, -250 }, { -120, 140, 420 } } do
		for index, size in { 34, 52, 30 } do
			local spot = at(cloud[1] + (index - 2) * 26, cloud[2] + (index % 2) * -4, cloud[3])
			local puff = Props.blob(
				model,
				CFrame.new(spot),
				Vector3.new(size, size * 0.45, size * 0.6),
				Color3.fromRGB(250, 252, 255)
			)
			puff.CastShadow = false
		end
	end
	-- Coral Reef
	local pink = Color3.fromRGB(255, 110, 150)
	coral(model, at(95, -3, -250), pink, 1.2)
	coral(model, at(128, -3, -268), Color3.fromRGB(255, 160, 60), 0.9)
	coral(model, at(72, -3, -280), Color3.fromRGB(190, 110, 255), 0.7)
	beam(model, at(110, 0, -285), pink, 170)
	-- Kelp Forest
	for index, spot in { { 170, -300 }, { 188, -285 }, { 204, -312 }, { 222, -292 } } do
		kelp(model, at(spot[1], -4, spot[2]), 48 + (index % 3) * 14, index * 2)
	end
	beam(model, at(196, 0, -320), Color3.fromRGB(120, 255, 140), 170)
	-- Midnight Trench: two dark cliffs with a blue glow between them
	local night = Color3.fromRGB(34, 40, 70)
	for _, side in { -1, 1 } do
		local x = -190 + side * 26
		Props.decor(
			model,
			CFrame.new(at(x, 16, -300)) * CFrame.Angles(0, 0.3, side * 0.12),
			Vector3.new(22, 44, 26),
			night
		)
		Props.decor(
			model,
			CFrame.new(at(x + side * 8, 42, -300)) * CFrame.Angles(0, 0, side * 0.3),
			Vector3.new(12, 20, 16),
			night
		)
		for dot = 1, 3 do
			local glow = at(x - side * 13, 8 + dot * 9, -286 - dot * 3)
			Props.decor(model, CFrame.new(glow), Vector3.one * 2, Color3.fromRGB(80, 220, 255), NEON)
		end
	end
	beam(model, at(-190, 0, -310), Color3.fromRGB(80, 130, 255), 180)
	-- Crystal Abyss: the far goal
	local rock = Color3.fromRGB(44, 30, 72)
	for index, level in { { 62, 16 }, { 46, 18 }, { 30, 20 }, { 17, 22 } } do
		local y = (index - 1) * 16 + 4
		Props.decor(
			model,
			CFrame.new(at(-92, y, -350)) * CFrame.Angles(0, index * 0.7, 0),
			Vector3.new(level[1], level[2], level[1]),
			rock
		)
	end
	local violet = Color3.fromRGB(196, 120, 255)
	crystal(model, CFrame.new(at(-92, 62, -350)), 30, 8, violet)
	crystal(
		model,
		CFrame.new(at(-104, 40, -344)) * CFrame.Angles(0, 0, 0.5),
		20,
		5,
		Color3.fromRGB(110, 230, 255)
	)
	crystal(model, CFrame.new(at(-80, 34, -343)) * CFrame.Angles(0, 0, -0.55), 22, 5.5, violet)
	crystal(model, CFrame.new(at(-112, 14, -336)) * CFrame.Angles(0, 0, 0.7), 14, 4, violet)
	for index, spot in { { -74, 6, -318 }, { -104, 22, -325 }, { -84, 38, -333 }, { -97, 52, -339 } } do
		local lean = CFrame.Angles(0, 0, (index % 2 - 0.5) * 0.8)
		crystal(model, CFrame.new(at(spot[1], spot[2], spot[3])) * lean, 11, 3.5, violet)
	end
	beam(model, at(-92, 60, -352), violet, 160)
end

return Horizon
