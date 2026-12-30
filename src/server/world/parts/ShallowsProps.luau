-- Low poly scenery for Sunny Shallows: palms, huts, villagers and lamps.
local WorldKit = require(script.Parent.Parent.WorldKit)

local Props = {}

local WOOD = Color3.fromRGB(150, 100, 62)
local DARK = Color3.fromRGB(70, 48, 40)

function Props.part(parent: Instance, cframe: CFrame, size: Vector3, color: Color3, extra: any?): any
	local props: any = { Parent = parent, CFrame = cframe, Size = size, Color = color }
	for key, value in extra or {} do
		props[key] = value
	end
	return WorldKit.part(props)
end

function Props.decor(parent: Instance, cframe: CFrame, size: Vector3, color: Color3, extra: any?): any
	local part = Props.part(parent, cframe, size, color, extra)
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	return part
end

-- An upright cylinder; `cframe` is its centre.
function Props.pole(
	parent: Instance,
	cframe: CFrame,
	height: number,
	width: number,
	color: Color3,
	solid: boolean?
): any
	local make = if solid then Props.part else Props.decor
	return make(
		parent,
		cframe * CFrame.Angles(0, 0, math.pi / 2),
		Vector3.new(height, width, width),
		color,
		{ Shape = Enum.PartType.Cylinder }
	)
end

-- A stretched ball; plain Ball parts are always round.
function Props.blob(parent: Instance, cframe: CFrame, size: Vector3, color: Color3): BasePart
	local part = Props.decor(parent, cframe, size, color)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

function Props.palm(parent: Instance, base: Vector3, height: number, lean: number)
	local turn = CFrame.Angles(0, lean, 0)
	local at = CFrame.new(base) * turn
	local step = height / 4
	for index = 1, 4 do
		at *= CFrame.Angles(math.rad(4.2), 0, 0)
		local shade = if index % 2 == 0 then Color3.fromRGB(150, 105, 66) else Color3.fromRGB(172, 124, 78)
		Props.pole(parent, at * CFrame.new(0, step / 2, 0), step + 0.3, 1.9 - index * 0.17, shade, index == 1)
		at *= CFrame.new(0, step, 0)
	end
	local crown = CFrame.new(at.Position)
	for index = 1, 6 do
		local yaw = CFrame.Angles(0, index / 6 * math.pi * 2 + lean, 0)
		local inner = crown * yaw * CFrame.Angles(math.rad(22), 0, 0) * CFrame.new(0, 0, -2.6)
		local green = if index % 2 == 0 then Color3.fromRGB(52, 178, 82) else Color3.fromRGB(96, 204, 74)
		Props.decor(parent, inner, Vector3.new(2.6, 0.3, 5.4), green)
		local outer = inner
			* CFrame.new(0, 0, -2.5)
			* CFrame.Angles(math.rad(-52), 0, 0)
			* CFrame.new(0, 0, -2.2)
		Props.decor(parent, outer, Vector3.new(1.7, 0.25, 4.6), green)
	end
	for index = 1, 2 do
		local offset = CFrame.Angles(0, index * 2.1, 0) * CFrame.new(0.8, -0.7, 0)
		Props.decor(parent, crown * offset, Vector3.new(1.3, 1.3, 1.3), Color3.fromRGB(116, 76, 44), {
			Shape = Enum.PartType.Ball,
		})
	end
end

-- A hut whose door looks along the front of `cframe` (on the ground).
function Props.hut(parent: Instance, cframe: CFrame, wall: Color3, roof: Color3)
	Props.part(parent, cframe * CFrame.new(0, 4, 0), Vector3.new(14, 8, 11), wall)
	for _, side in { -1, 1 } do
		local turn = if side == -1 then CFrame.new() else CFrame.Angles(0, math.pi, 0)
		Props.part(
			parent,
			cframe * CFrame.new(0, 10.4, side * 3.5) * turn,
			Vector3.new(16, 4.8, 7),
			roof,
			{ ClassName = "WedgePart" }
		)
		Props.decor(parent, cframe * CFrame.new(side * 7.1, 4, -5.6), Vector3.new(0.6, 8, 0.6), DARK)
		local window = cframe * CFrame.new(side * 4.2, 4.6, -5.55)
		Props.decor(parent, window, Vector3.new(3.4, 3.4, 0.3), Color3.fromRGB(245, 250, 255))
		Props.decor(
			parent,
			window * CFrame.new(0, 0, -0.1),
			Vector3.new(2.6, 2.6, 0.3),
			Color3.fromRGB(255, 214, 120),
			{
				Material = Enum.Material.Neon,
			}
		)
	end
	Props.decor(parent, cframe * CFrame.new(0, 2.8, -5.6), Vector3.new(3.4, 5.6, 0.3), DARK)
	Props.decor(parent, cframe * CFrame.new(0, 12.9, 0), Vector3.new(16.4, 0.6, 1), DARK)
end

-- A friendly shopkeeper made of parts, standing on the ground at `cframe` and looking forward.
function Props.villager(parent: Instance, cframe: CFrame, shirt: Color3, hat: Color3)
	local skin = Color3.fromRGB(240, 190, 140)
	local function add(x: number, y: number, z: number, size: Vector3, color: Color3, extra: any?): BasePart
		return Props.decor(parent, cframe * CFrame.new(x, y, z), size, color, extra)
	end
	for _, side in { -1, 1 } do
		add(side * 0.55, 1, 0, Vector3.new(0.9, 2, 1), Color3.fromRGB(58, 80, 130))
		add(side * 1.45, 3.1, 0, Vector3.new(0.7, 2.1, 0.8), shirt)
		add(side * 0.45, 5.3, -1.02, Vector3.new(0.28, 0.4, 0.15), DARK)
	end
	add(0, 3.1, 0, Vector3.new(2.2, 2.3, 1.3), shirt)
	add(0, 5.15, 0, Vector3.new(2.2, 2.2, 2.2), skin, { Shape = Enum.PartType.Ball })
	local lip = Color3.fromRGB(150, 70, 60)
	add(0, 4.62, -1.03, Vector3.new(0.6, 0.16, 0.12), lip)
	for _, side in { -1, 1 } do
		local corner = add(side * 0.4, 4.72, -0.99, Vector3.new(0.34, 0.16, 0.12), lip)
		corner.CFrame *= CFrame.Angles(0, 0, side * math.rad(38))
	end
	Props.pole(parent, cframe * CFrame.new(0, 6.15, 0), 0.25, 3.2, hat)
	Props.pole(parent, cframe * CFrame.new(0, 6.65, 0), 0.9, 1.9, hat)
end

function Props.lantern(parent: Instance, base: Vector3, lit: boolean?)
	Props.pole(parent, CFrame.new(base + Vector3.new(0, 3, 0)), 6, 0.55, DARK)
	local lamp = Props.decor(
		parent,
		CFrame.new(base + Vector3.new(0, 6.5, 0)),
		Vector3.new(1.3, 1.3, 1.3),
		Color3.fromRGB(255, 208, 110),
		{ Material = Enum.Material.Neon }
	)
	Props.decor(parent, lamp.CFrame * CFrame.new(0, 0.85, 0), Vector3.new(1.8, 0.4, 1.8), DARK)
	if lit then
		WorldKit.light(lamp, Color3.fromRGB(255, 200, 110), 16, 0.8)
	end
end

function Props.barrel(parent: Instance, base: Vector3)
	Props.pole(parent, CFrame.new(base + Vector3.new(0, 1.3, 0)), 2.6, 2.2, WOOD, true)
	for _, y in { 0.6, 2 } do
		Props.pole(parent, CFrame.new(base + Vector3.new(0, y, 0)), 0.25, 2.35, DARK)
	end
end

return Props
