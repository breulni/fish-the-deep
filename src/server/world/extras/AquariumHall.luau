-- The aquarium hall: an open pavilion on its own sand island east of the village, with a tank for every player.
-- AquariumService decides who owns a tank; the client (AquariumView) fills it and writes the sign.
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.config.Aquarium)
local WorldKit = require(script.Parent.Parent.WorldKit)

local AquariumHall = {}

local FLOOR = 3
local CENTER_Z = 60
local TANK_X = { 166, 199, 232, 265 }
local ROW = 19 -- tank centre from the middle of the walkway
local LENGTH, HEIGHT, DEPTH = 26, 14, 12

local WOOD = Color3.fromRGB(176, 124, 82)
local DARK_WOOD = Color3.fromRGB(104, 70, 54)
local STONE = Color3.fromRGB(226, 222, 212)

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function block(parent, size: Vector3, at, color: Color3, material: Enum.Material?): any
	return WorldKit.part({
		Size = size,
		CFrame = if typeof(at) == "CFrame" then at else CFrame.new(at),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

local function deco(parent, size: Vector3, at, color: Color3, material: Enum.Material?, shape): any
	return WorldKit.decor({
		Shape = shape or Enum.PartType.Block,
		Size = size,
		CFrame = if typeof(at) == "CFrame" then at else CFrame.new(at),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

-- A cylinder that stands upright.
local function pillar(parent, height: number, width: number, at: Vector3, color: Color3, solid: boolean?): any
	local part = (if solid then block else deco)(
		parent,
		Vector3.new(height, width, width),
		CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2),
		color
	)
	part.Shape = Enum.PartType.Cylinder
	return part
end

local function island(folder)
	local terrain = Workspace.Terrain
	local function sand(x, z, radius)
		terrain:FillCylinder(CFrame.new(x, -20.5, z), 39, radius, Enum.Material.Sand)
	end
	for x = 160, 276, 29 do
		sand(x, CENTER_Z, 52)
	end
	terrain:FillBlock(CFrame.new(218, -20.5, CENTER_Z), Vector3.new(116, 39, 104), Enum.Material.Sand)

	-- Deck with a stone rim and a runner down the middle.
	block(
		folder,
		Vector3.new(144, 2, 66),
		Vector3.new(214, FLOOR - 1, CENTER_Z),
		WOOD,
		Enum.Material.WoodPlanks
	)
	for _, side in { -1, 1 } do
		block(folder, Vector3.new(148, 4.2, 2), Vector3.new(214, FLOOR - 2, CENTER_Z + side * 34), STONE)
		block(folder, Vector3.new(2, 4.2, 66), Vector3.new(214 + side * 73, FLOOR - 2, CENTER_Z), STONE)
		deco(folder, Vector3.new(132, 0.1, 0.8), Vector3.new(212, FLOOR + 0.05, CENTER_Z + side * 6), STONE)
	end
	deco(folder, Vector3.new(132, 0.08, 11.2), Vector3.new(212, FLOOR + 0.04, CENTER_Z), rgb(58, 128, 156))

	-- Boardwalk towards the village, and ramps so swimmers can climb out.
	block(
		folder,
		Vector3.new(22, 1, 14),
		Vector3.new(130, FLOOR - 0.55, CENTER_Z),
		WOOD,
		Enum.Material.WoodPlanks
	)
	for x = 121, 139, 9 do
		for _, side in { -1, 1 } do
			pillar(folder, 9, 1.2, Vector3.new(x, -1, CENTER_Z + side * 6.4), DARK_WOOD)
			pillar(folder, 3.4, 0.9, Vector3.new(x, FLOOR + 1.6, CENTER_Z + side * 6.4), DARK_WOOD, true)
		end
	end
	for _, side in { -1, 1 } do
		for _, x in { 182, 248 } do
			local top = Vector3.new(x, FLOOR - 0.1, CENTER_Z + side * 34)
			local bottom = Vector3.new(x, -3, CENTER_Z + side * 50)
			local ramp = CFrame.lookAt((top + bottom) / 2, bottom)
			block(
				folder,
				Vector3.new(10, 0.8, (bottom - top).Magnitude),
				ramp,
				DARK_WOOD,
				Enum.Material.WoodPlanks
			)
		end
	end
end

local function palm(folder, at: Vector3, lean: number)
	local top = at
	for step = 1, 6 do
		local nextTop = top + Vector3.new(lean * step * 0.16, 2.4, 0)
		deco(
			folder,
			Vector3.new(1.3 - step * 0.08, 1.3 - step * 0.08, 2.7),
			CFrame.lookAt((top + nextTop) / 2, nextTop),
			DARK_WOOD,
			Enum.Material.Wood
		)
		top = nextTop
	end
	for leaf = 0, 6 do
		local turn = CFrame.new(top) * CFrame.Angles(0, leaf * math.pi * 2 / 7, 0)
		deco(
			folder,
			Vector3.new(2.2, 0.25, 5),
			turn * CFrame.new(0, 0.2, -2.2) * CFrame.Angles(-0.15, 0, 0),
			rgb(70, 176, 100)
		)
		deco(
			folder,
			Vector3.new(1.4, 0.2, 4),
			turn * CFrame.new(0, -0.9, -5.8) * CFrame.Angles(-0.65, 0, 0),
			rgb(94, 200, 110)
		)
	end
	deco(folder, Vector3.one * 1.4, top - Vector3.new(0, 0.6, 0), DARK_WOOD, nil, Enum.PartType.Ball)
end

local function lantern(folder, at: Vector3, color: Color3, lit: boolean)
	deco(folder, Vector3.new(0.12, 2, 0.12), at + Vector3.new(0, 1.6, 0), DARK_WOOD)
	deco(folder, Vector3.new(1.8, 0.35, 1.8), at + Vector3.new(0, 0.85, 0), DARK_WOOD)
	local globe = deco(folder, Vector3.one * 1.5, at, color, Enum.Material.Neon, Enum.PartType.Ball)
	if lit then
		WorldKit.light(globe, color, 22, 0.8)
	end
end

local function bench(folder, at: Vector3, facing: number)
	local base = CFrame.new(at) * CFrame.Angles(0, facing, 0)
	block(folder, Vector3.new(7, 0.5, 2.2), base * CFrame.new(0, 1.4, 0), DARK_WOOD, Enum.Material.Wood)
	for _, x in { -2.8, 2.8 } do
		block(folder, Vector3.new(0.5, 1.2, 2), base * CFrame.new(x, 0.6, 0), STONE)
	end
end

-- Columns, beams and a striped canvas over the walkway.
local function pavilion(folder)
	local top = FLOOR + 20
	local posts = { 149.5, 182.5, 215.5, 248.5, 281.5 }
	for index, x in posts do
		for _, side in { -1, 1 } do
			local z = CENTER_Z + side * (ROW - 4)
			pillar(folder, 1.2, 3.2, Vector3.new(x, FLOOR + 0.6, z), STONE, true)
			pillar(folder, 20, 1.6, Vector3.new(x, FLOOR + 10, z), rgb(248, 242, 230), true)
			pillar(folder, 0.8, 2.6, Vector3.new(x, top, z), rgb(236, 190, 90))
		end
		deco(
			folder,
			Vector3.new(1.2, 1.2, 33),
			Vector3.new(x, top + 0.9, CENTER_Z),
			DARK_WOOD,
			Enum.Material.Wood
		)
		lantern(folder, Vector3.new(x, top - 2.4, CENTER_Z), rgb(255, 214, 140), index % 2 == 1)
	end
	for _, side in { -1, 1 } do
		deco(
			folder,
			Vector3.new(134, 0.9, 1.4),
			Vector3.new(215.5, top + 0.9, CENTER_Z + side * (ROW - 4)),
			DARK_WOOD,
			Enum.Material.Wood
		)
	end
	-- Slats with gaps, so the sun still reaches the floor.
	for index = 0, 14 do
		local x = 152 + index * 9
		local color = if index % 2 == 0 then rgb(255, 126, 112) else rgb(255, 240, 224)
		for _, side in { -1, 1 } do
			local slope = CFrame.new(x, top + 2.9, CENTER_Z + side * 8) * CFrame.Angles(side * 0.2, 0, 0)
			deco(folder, Vector3.new(5, 0.25, 16.6), slope, color, Enum.Material.Fabric).CastShadow = false
		end
	end
	deco(folder, Vector3.new(134, 0.8, 0.8), Vector3.new(215.5, top + 4.6, CENTER_Z), rgb(236, 190, 90))
end

local function role(part: BasePart, name: string): BasePart
	part:SetAttribute("Role", name)
	return part
end

-- Everything inside the glass. local space: -Z is the front, y = 0 is the sand.
local function scenery(tank: Model, base: CFrame, colours: any, random: Random)
	local function at(x, y, z)
		return base * CFrame.new(x, y, z)
	end
	for index = 1, 7 do
		local x = -10.5 + (index - 1) * 3.5 + random:NextNumber(-1, 1)
		local z = random:NextNumber(1.6, 4.2)
		if index % 3 ~= 0 then
			-- Kelp: a swaying strand with leaves.
			local segments = random:NextInteger(2, 4)
			local y, lean = 0, 0
			for segment = 1, segments do
				lean = (if segment % 2 == 0 then -1 else 1) * 0.22
				local piece = at(x, y + 1, z) * CFrame.Angles(0, 0, lean)
				role(deco(tank, Vector3.new(0.45, 2.3, 0.3), piece, colours.plant), "plant")
				local leaf = piece * CFrame.new(lean * 3, 0.4, 0) * CFrame.Angles(0, 0, -lean * 4)
				role(deco(tank, Vector3.new(1.3, 0.55, 0.15), leaf, colours.plant), "plant")
				y += 2
			end
		else
			-- Coral: a small branching bush with round tips.
			for branch = -1, 1 do
				local height = if branch == 0 then 2.8 else 2
				local stem = at(x + branch * 0.5, 0, z - 0.6)
					* CFrame.Angles(0, 0, -branch * 0.5)
					* CFrame.new(0, height / 2, 0)
				role(deco(tank, Vector3.new(0.5, height, 0.5), stem, colours.coral), "coral")
				local tip = stem * CFrame.new(0, height / 2, 0)
				role(deco(tank, Vector3.one * 0.85, tip, colours.coral, nil, Enum.PartType.Ball), "coral")
			end
		end
	end
	for _ = 1, 6 do
		local size = random:NextNumber(0.8, 2.6)
		deco(
			tank,
			Vector3.new(size, size * 0.6, size * 0.9),
			at(random:NextNumber(-11, 11), size * 0.2, random:NextNumber(-3.5, 4))
				* CFrame.Angles(0, random:NextNumber(0, 3), 0),
			rgb(138, 140, 156),
			Enum.Material.Slate
		)
	end
	for _ = 1, 5 do
		local where = at(random:NextNumber(-10, 10), 0.25, random:NextNumber(-4, -1.5))
		local shell = deco(
			tank,
			Vector3.one * random:NextNumber(0.4, 0.8),
			where,
			colours.glow,
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
		role(shell, "glow")
	end
end

-- The outer side of the backdrop: portholes and planters, so the hall also looks good from the water.
local function backside(tank: Model, base: CFrame, colours: any)
	local back = DEPTH / 2
	local function disc(x: number, width: number, depth: number, color: Color3, material: Enum.Material?): any
		local part = deco(
			tank,
			Vector3.new(0.2, width, width),
			base * CFrame.new(x, 8.6, back + depth) * CFrame.Angles(0, math.pi / 2, 0),
			color,
			material,
			Enum.PartType.Cylinder
		)
		part.CastShadow = false
		return part
	end
	for _, x in { -7.5, 0, 7.5 } do
		role(disc(x, 5.2, 0.05, colours.trim), "trim")
		role(disc(x, 4.4, 0.15, colours.glow, Enum.Material.Neon), "glow")
		disc(x, 3.6, 0.25, rgb(22, 46, 78))
	end
	role(
		deco(tank, Vector3.new(LENGTH, 0.5, 0.4), base * CFrame.new(0, 4.6, back + 0.1), colours.trim),
		"trim"
	)
	for _, x in { -9, 9 } do
		block(
			tank,
			Vector3.new(6, 1.4, 2),
			base * CFrame.new(x, 0.7, back + 1.6),
			DARK_WOOD,
			Enum.Material.Wood
		)
		for leaf = -2, 2 do
			local tilt = base * CFrame.new(x + leaf, 2.2, back + 1.6) * CFrame.Angles(0, 0, -leaf * 0.25)
			deco(tank, Vector3.new(0.7, 2, 0.25), tilt, rgb(76, 182, 104))
		end
	end
end

local function bubbles(tank: Model, position: Vector3)
	local source = deco(tank, Vector3.new(1.4, 0.3, 1.4), position, rgb(150, 160, 170))
	source.Name = "Bubbler"
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/whiteCircle.png"
	emitter.Rate = 4
	emitter.Lifetime = NumberRange.new(2.6, 3.2)
	emitter.Speed = NumberRange.new(2.6, 3.2)
	emitter.SpreadAngle = Vector2.new(5, 5)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 0.7),
	})
	emitter.Transparency = NumberSequence.new(0.2, 0.6)
	emitter.LightInfluence = 0.4
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Parent = source
end

local function label(gui: SurfaceGui, name: string, y: number, height: number, color: Color3, text: string)
	local item = Instance.new("TextLabel")
	item.Name = name
	item.BackgroundTransparency = 1
	item.Position = UDim2.fromScale(0.03, y)
	item.Size = UDim2.fromScale(0.94, height)
	item.Font = Enum.Font.FredokaOne
	item.TextScaled = true
	item.TextColor3 = color
	item.Text = text
	item.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = rgb(10, 24, 48)
	stroke.Parent = item
end

-- facing: +1 when the front looks towards +Z (north row), -1 for the south row.
local function buildTank(folder, index: number, x: number, facing: number)
	local colours = Config.themes.Lagoon.colours
	local random = Random.new(index * 71)
	local tank = Instance.new("Model")
	tank.Name = "Tank" .. index
	tank.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	tank:SetAttribute("Index", index)
	local z = CENTER_Z - facing * ROW
	-- Local frame at floor level whose -Z (LookVector) is the front.
	local base = CFrame.new(x, FLOOR, z) * CFrame.Angles(0, if facing > 0 then math.pi else 0, 0)
	local function at(px, py, pz)
		return base * CFrame.new(px, py, pz)
	end
	local halfL, halfD = LENGTH / 2, DEPTH / 2

	-- Plinth with a glowing line.
	role(block(tank, Vector3.new(LENGTH + 1.2, 1.6, DEPTH + 1.2), at(0, 0.8, 0), colours.trim), "trim")
	role(
		deco(
			tank,
			Vector3.new(LENGTH - 2, 0.3, 0.2),
			at(0, 0.75, -halfD - 0.65),
			colours.glow,
			Enum.Material.Neon
		),
		"glow"
	)
	role(block(tank, Vector3.new(LENGTH, 0.8, DEPTH), at(0, 2, 0), colours.sand, Enum.Material.Sand), "sand")

	-- Backdrop: dark at the top, a lighter band near the sand, so fish stand out.
	role(
		block(
			tank,
			Vector3.new(LENGTH, HEIGHT - 2.4, 0.6),
			at(0, 2.4 + (HEIGHT - 2.4) / 2, halfD - 0.3),
			colours.water
		),
		"water"
	)
	for step = 1, 3 do
		local band = deco(
			tank,
			Vector3.new(LENGTH, 1.5, 0.1),
			at(0, 1.7 + step * 1.5, halfD - 0.65),
			colours.glow,
			Enum.Material.Neon
		)
		band.Transparency = 0.6 + step * 0.1
		role(band, "glow")
	end

	for _, pane in
		{
			{ Vector3.new(LENGTH, HEIGHT - 2.4, 0.3), at(0, 2.4 + (HEIGHT - 2.4) / 2, -halfD + 0.15) },
			{
				Vector3.new(0.3, HEIGHT - 2.4, DEPTH - 0.9),
				at(-halfL + 0.15, 2.4 + (HEIGHT - 2.4) / 2, -0.15),
			},
			{
				Vector3.new(0.3, HEIGHT - 2.4, DEPTH - 0.9),
				at(halfL - 0.15, 2.4 + (HEIGHT - 2.4) / 2, -0.15),
			},
		}
	do
		local glass = block(tank, pane[1], pane[2], rgb(190, 236, 255))
		glass.Transparency = 0.9
		glass.Reflectance = 0.04
		glass.CastShadow = false
		glass.Name = "Glass"
	end
	for _, side in { -1, 1 } do
		for _, depth in { -1, 1 } do
			role(
				block(
					tank,
					Vector3.new(0.8, HEIGHT - 1.6, 0.8),
					at(side * halfL, 1.6 + (HEIGHT - 1.6) / 2, depth * halfD),
					colours.trim
				),
				"trim"
			)
		end
		role(deco(tank, Vector3.new(0.8, 0.8, DEPTH), at(side * halfL, HEIGHT, 0), colours.trim), "trim")
		role(deco(tank, Vector3.new(LENGTH, 0.8, 0.8), at(0, HEIGHT, side * halfD), colours.trim), "trim")
	end
	-- Water surface and lamp bar.
	local surface =
		deco(tank, Vector3.new(LENGTH - 0.8, 0.2, DEPTH - 0.8), at(0, HEIGHT - 0.9, 0), colours.glow)
	surface.Transparency = 0.8
	surface.CastShadow = false
	role(surface, "glow")
	local lamp = deco(
		tank,
		Vector3.new(LENGTH - 6, 0.35, 1.2),
		at(0, HEIGHT - 0.2, -2),
		colours.glow,
		Enum.Material.Neon
	)
	role(lamp, "glow")
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 150
	light.Range = 18
	light.Brightness = 1.4
	light.Color = colours.glow
	light.Shadows = false
	light.Parent = lamp

	scenery(tank, at(0, 2.4, 0), colours, random)
	backside(tank, base, colours)
	bubbles(tank, at(-halfL + 3, 2.6, 2).Position)
	bubbles(tank, at(halfL - 4, 2.6, 3).Position)

	local inside = deco(
		tank,
		Vector3.new(LENGTH - 1.4, HEIGHT - 3.8, DEPTH - 2.2),
		at(0, 2.6 + (HEIGHT - 3.8) / 2, -0.1),
		rgb(255, 255, 255)
	)
	inside.Name = "Inside"
	inside.Transparency = 1
	tank.PrimaryPart = inside

	local sign =
		role(deco(tank, Vector3.new(18, 3.6, 0.5), at(0, HEIGHT + 2.3, -halfD + 0.1), colours.trim), "trim")
	sign.Name = "Sign"
	local face = deco(tank, Vector3.new(17.2, 3, 0.2), sign.CFrame * CFrame.new(0, 0, -0.3), rgb(22, 46, 78))
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Gui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.2
	label(gui, "Title", 0.02, 0.6, rgb(255, 255, 255), "Free Tank")
	label(gui, "Sub", 0.62, 0.36, rgb(150, 230, 255), "Waiting for a fisher")
	gui.Parent = face
	face.Name = "SignFace"

	local post = block(
		tank,
		Vector3.new(1.8, 2.4, 1.2),
		at(halfL - 3, 1.2, -halfD - 1.4),
		DARK_WOOD,
		Enum.Material.Wood
	)
	post.Name = "Station"
	role(
		deco(
			tank,
			Vector3.one * 1.1,
			at(halfL - 3, 2.9, -halfD - 1.4),
			colours.glow,
			Enum.Material.Neon,
			Enum.PartType.Ball
		),
		"glow"
	)
	WorldKit.station(post, "Aquarium", "Open", "Aquarium")

	CollectionService:AddTag(tank, "AquariumTank")
	tank.Parent = folder
end

local function entrance(folder)
	local x = 142
	for _, side in { -1, 1 } do
		local z = CENTER_Z + side * 9
		pillar(folder, 18, 2.2, Vector3.new(x, FLOOR + 9, z), rgb(248, 242, 230), true)
		deco(
			folder,
			Vector3.one * 3,
			Vector3.new(x, FLOOR + 19.2, z),
			rgb(120, 232, 240),
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
	end
	WorldKit.sign(
		"Aquarium Hall",
		CFrame.new(x, FLOOR + 16.4, CENTER_Z) * CFrame.Angles(0, math.pi / 2, 0),
		Vector3.new(16, 3.6, 0.6),
		rgb(36, 112, 156),
		folder
	).Name =
		"HallSign"
	local desk = block(
		folder,
		Vector3.new(2.2, 3, 3),
		Vector3.new(x, FLOOR + 1.5, CENTER_Z + 12.5),
		DARK_WOOD,
		Enum.Material.Wood
	)
	desk.Name = "Station"
	deco(
		folder,
		Vector3.one * 1.6,
		Vector3.new(x, FLOOR + 4, CENTER_Z + 12.5),
		rgb(255, 214, 110),
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	WorldKit.station(desk, "Aquarium", "Open", "My Aquarium")
end

function AquariumHall.build(world: Instance)
	local folder = WorldKit.folder("AquariumHall", world)
	island(folder)
	entrance(folder)
	pavilion(folder)
	for index = 1, Config.TANKS do
		local column = (index - 1) % #TANK_X + 1
		buildTank(folder, index, TANK_X[column], if index <= #TANK_X then 1 else -1)
	end
	for _, x in { 182.5, 215.5, 248.5 } do
		bench(folder, Vector3.new(x, FLOOR, CENTER_Z - 2.6), 0)
		bench(folder, Vector3.new(x, FLOOR, CENTER_Z + 2.6), 0)
	end
	for _, spot in { { 145, 32 }, { 145, 88 }, { 284, 32 }, { 284, 88 }, { 284, 60 } } do
		palm(folder, Vector3.new(spot[1], FLOOR, spot[2]), if spot[1] > 200 then 1 else -1)
	end
end

return AquariumHall
