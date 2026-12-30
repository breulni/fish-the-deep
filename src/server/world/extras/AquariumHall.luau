-- The aquarium hall: an open pavilion of limestone, brass and glass on its own sand island east of the village,
-- with a tank for every player. AquariumService decides who owns a tank; the client (AquariumView) fills it,
-- writes the sign and paints every part that has a Role in the colours of the theme.
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.config.Aquarium)
local World = script.Parent.Parent
local Props = require(World.parts.ShallowsProps)
local ReefCoral = require(World.parts.ReefCoral)
local Terrain = require(World.parts.ShallowsTerrain)
local WorldKit = require(World.WorldKit)

local AquariumHall = {}

local FLOOR = 3
local CENTER_X, CENTER_Z = 214.5, 60
local TANK_X = { 166, 199, 232, 265 }
local POST_X = { 149.5, 182.5, 215.5, 248.5, 281.5 }
local ROW = 19 -- tank centre from the middle of the walkway
local LENGTH, HEIGHT, DEPTH = 26, 14, 12
local ROOF_LENGTH = 147
local EAVES = FLOOR + 20
local INNER, OUTER = 15, 31 -- the two rows of columns on each side, from the middle

local M = Enum.Material
local LIMESTONE = Color3.fromRGB(150, 141, 126)
local PALE = Color3.fromRGB(132, 125, 114)
local SLATE = Color3.fromRGB(70, 74, 78)
local INLAY = Color3.fromRGB(46, 66, 72)
local BRASS = Color3.fromRGB(168, 130, 70)
local WARM = Color3.fromRGB(255, 186, 108)

local function frameOf(at: any): CFrame
	return if typeof(at) == "CFrame" then at else CFrame.new(at)
end

local function block(parent, size: Vector3, at: any, color: Color3, material: Enum.Material): any
	return Props.part(parent, frameOf(at), size, color, { Material = material })
end

local function deco(parent, size: Vector3, at: any, color: Color3, material: Enum.Material, shape): any
	return Props.decor(
		parent,
		frameOf(at),
		size,
		color,
		{ Material = material, Shape = shape or Enum.PartType.Block }
	)
end

local function ground(folder)
	Terrain.build(Vector3.zero, 124, 344, -160, 300)
	block(folder, Vector3.new(144, 2, 66), Vector3.new(214, FLOOR - 1, CENTER_Z), PALE, M.Limestone)
	for _, side in { -1, 1 } do
		-- a dark kerb around the floor, and brass lines along the walkway
		block(
			folder,
			Vector3.new(148, 4, 2),
			Vector3.new(214, FLOOR - 1.95, CENTER_Z + side * 34),
			SLATE,
			M.Slate
		)
		block(
			folder,
			Vector3.new(2, 4, 66),
			Vector3.new(214 + side * 73, FLOOR - 1.95, CENTER_Z),
			SLATE,
			M.Slate
		)
		deco(
			folder,
			Vector3.new(143, 0.1, 0.25),
			Vector3.new(214, FLOOR + 0.03, CENTER_Z + side * 6),
			BRASS,
			M.Metal
		)
	end
	deco(folder, Vector3.new(143, 0.08, 11.8), Vector3.new(214, FLOOR + 0.02, CENTER_Z), INLAY, M.Marble)

	-- Boardwalk towards the village, a hair higher than the bridge that meets it at an angle.
	Props.deck(folder, Vector3.new(118, FLOOR + 0.06, CENTER_Z), Vector3.new(141, FLOOR + 0.06, CENTER_Z), 13)
	for _, side in { -1, 1 } do
		local z = CENTER_Z + side * 6.9
		Props.railing(folder, Vector3.new(127, FLOOR, z), Vector3.new(140, FLOOR, z), 13)
	end
end

local function column(folder, x: number, z: number)
	WorldKit.mesh("Hall", "Column", CFrame.new(x, FLOOR, z), folder, { height = EAVES - FLOOR })
end

-- A glass barrel vault over the walkway, with slate roofs over the tanks on both sides.
local function roof(folder)
	for _, x in POST_X do
		for _, side in { -1, 1 } do
			column(folder, x, CENTER_Z + side * INNER)
			column(folder, x, CENTER_Z + side * OUTER)
		end
	end
	for _, side in { -1, 1 } do
		for _, row in { INNER, OUTER } do
			local beam = Vector3.new(CENTER_X, EAVES + 0.8, CENTER_Z + side * row)
			block(folder, Vector3.new(ROOF_LENGTH, 1.6, 2.2), beam, LIMESTONE, M.Limestone)
			local line = beam + Vector3.new(0, 0.95, 0)
			deco(folder, Vector3.new(ROOF_LENGTH + 0.4, 0.3, 2.7), line, BRASS, M.Metal)
		end
		local middle = CENTER_Z + side * 24.5
		local slope = CFrame.new(CENTER_X, EAVES + 2.6, middle) * CFrame.Angles(side * 0.07, 0, 0)
		block(folder, Vector3.new(ROOF_LENGTH + 2, 0.7, 24), slope, SLATE, M.Slate)
		-- the warm timber ceiling you see from below
		local ceiling = slope * CFrame.new(0, -0.45, 0)
		deco(
			folder,
			Vector3.new(ROOF_LENGTH, 0.2, OUTER - INNER - 1),
			ceiling,
			Color3.fromRGB(112, 84, 60),
			M.WoodPlanks
		)
	end
	local SEGMENTS, RISE, BAYS, RIBS = 6, 9, 4, 16
	local function curve(index: number): Vector3
		local angle = math.pi * index / SEGMENTS
		return Vector3.new(CENTER_X, EAVES + 1.8 + math.sin(angle) * RISE, CENTER_Z - math.cos(angle) * INNER)
	end
	for index = 1, SEGMENTS do
		local a, b = curve(index - 1), curve(index)
		local panel = CFrame.lookAt((a + b) / 2, b)
		local width = (b - a).Magnitude
		for bay = 1, BAYS do
			local x = (bay - 0.5 - BAYS / 2) * ROOF_LENGTH / BAYS
			local size = Vector3.new(ROOF_LENGTH / BAYS, 0.15, width)
			local glass =
				block(folder, size, panel * CFrame.new(-x, 0, 0), Color3.fromRGB(168, 196, 194), M.Glass)
			glass.Transparency, glass.CastShadow = 0.6, false
		end
		for rib = 0, RIBS do
			local x = (rib / RIBS - 0.5) * ROOF_LENGTH
			local thick = if rib % 4 == 0 then 0.8 else 0.35
			local size = Vector3.new(thick, thick + 0.1, width + 0.2)
			deco(folder, size, panel * CFrame.new(x, 0, 0), BRASS, M.Metal).CastShadow = rib % 4 == 0
		end
		if index < SEGMENTS then
			deco(folder, Vector3.new(ROOF_LENGTH, 0.3, 0.3), b, BRASS, M.Metal).CastShadow = false
		end
	end
	for _, x in POST_X do
		local tie = Vector3.new(x, EAVES + 1.4, CENTER_Z)
		deco(folder, Vector3.new(0.3, 0.3, INNER * 2), tie, BRASS, M.Metal)
		local globe = Vector3.new(x, EAVES - 3.2, CENTER_Z)
		deco(folder, Vector3.new(0.12, 4, 0.12), Vector3.new(x, EAVES - 0.6, CENTER_Z), BRASS, M.Metal)
		deco(folder, Vector3.new(1.7, 0.25, 1.7), globe + Vector3.new(0, 0.75, 0), BRASS, M.Metal)
		deco(folder, Vector3.new(1.3, 0.2, 1.3), globe - Vector3.new(0, 0.7, 0), BRASS, M.Metal)
		local lamp = deco(folder, Vector3.one * 1.05, globe, WARM, M.Neon, Enum.PartType.Ball)
		WorldKit.light(lamp, WARM, 28, 0.95)
	end
end

local function role(part: BasePart, name: string): any
	part:SetAttribute("Role", name)
	return part
end

-- The library keeps these meshes without a texture, so the theme can colour it.
local function living(tank, name: string, cframe: CFrame, height: number, color: Color3, roleName: string)
	local part = WorldKit.mesh("Hall", name, cframe, tank, { height = height, color = color, decor = true })
	part.Material = if name == "Coral" then M.Limestone else M.Fabric
	part.CastShadow = false
	role(part, roleName)
end

-- Everything inside the glass. local space: -Z is the front, y = 0 is the sand.
local function scenery(tank: Model, base: CFrame, colours: any, random: Random)
	local function at(x, y, z)
		return base * CFrame.new(x, y, z) * CFrame.Angles(0, random:NextNumber(0, math.pi * 2), 0)
	end
	-- two rock groups off centre, with open water between them for the fish
	local left = random:NextNumber(-9, -6.5)
	local right = random:NextNumber(5, 9)
	for _, rock in
		{
			{ left, 3, 5.6 },
			{ left + 3.4, 2, 2.8 },
			{ right, 3.2, 4.2 },
		}
	do
		local options = { height = rock[3], sink = rock[3] * 0.18, decor = true }
		local stone = WorldKit.mesh("Shallows", "RockA", at(rock[1], 0, rock[2]), tank, options)
		stone.CastShadow = false
	end
	for index = 1, 5 do
		local x = if index % 2 == 0 then right + index - 3 else left + 5 - index * 1.4
		x = math.clamp(x, -11, 11)
		living(
			tank,
			"Weed",
			at(x, 0, random:NextNumber(2.5, 4.4)),
			random:NextNumber(4, 8.4),
			colours.plant,
			"plant"
		)
	end
	for _, spot in
		{ { left + 1.6, 0.4, 2.6 }, { right - 1.4, -0.6, 2.2 }, { right + 2, 0.4, 3 }, { -1.5, 2.6, 1.7 } }
	do
		local x = math.clamp(spot[1], -10.5, 10.5)
		living(tank, "Coral", at(x, -0.15, spot[2]), spot[3], colours.coral, "coral")
	end
	for _ = 1, 4 do
		local where = at(random:NextNumber(-10, 10), 0.12, random:NextNumber(-3.6, -1))
		local size = Vector3.one * random:NextNumber(0.14, 0.24)
		role(deco(tank, size, where, colours.glow, M.Neon, Enum.PartType.Ball), "glow")
	end
end

-- The outer side of the tank: stone cladding and planters, so the hall also looks good from the water.
local function backside(tank: Model, base: CFrame, colours: any)
	local back = DEPTH / 2
	local wall = base * CFrame.new(0, HEIGHT / 2 + 0.6, back + 0.25)
	block(tank, Vector3.new(LENGTH + 0.6, HEIGHT - 1.2, 0.5), wall, LIMESTONE, M.Limestone)
	for _, y in { 2.4, HEIGHT - 1.4 } do
		local line = base * CFrame.new(0, y, back + 0.55)
		role(deco(tank, Vector3.new(LENGTH + 0.6, 0.3, 0.25), line, colours.trim, M.Metal), "trim")
	end
	for _, x in { -7.5, 7.5 } do
		block(tank, Vector3.new(8, 1.5, 2.2), base * CFrame.new(x, 0.75, back + 1.8), SLATE, M.Slate)
		local green = base * CFrame.new(x, 1.4, back + 1.8)
		for _, side in { -1.7, 1.9 } do
			local tuft = green * CFrame.new(side, 0, 0) * CFrame.Angles(0, x + side, 0)
			WorldKit.mesh(
				"Shallows",
				"Grass",
				tuft,
				tank,
				{ height = 3.6 - math.abs(side) * 0.3, decor = true }
			)
		end
	end
end

local function bubbles(tank: Model, position: Vector3)
	local source = deco(tank, Vector3.new(1.2, 0.3, 1.2), position, SLATE, M.Slate)
	source.Name = "Bubbler"
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/whiteCircle.png"
	emitter.Rate = 4
	emitter.Lifetime = NumberRange.new(2.6, 3.2)
	emitter.Speed = NumberRange.new(2.6, 3.2)
	emitter.SpreadAngle = Vector2.new(5, 5)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 0.28),
	})
	emitter.Transparency = NumberSequence.new(0.45, 0.8)
	emitter.LightInfluence = 0.4
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Parent = source
end

local function label(
	gui: SurfaceGui,
	name: string,
	font: string,
	y: number,
	height: number,
	color: Color3,
	text: string
)
	local item = Instance.new("TextLabel")
	item.Name = name
	item.BackgroundTransparency = 1
	item.Position = UDim2.fromScale(0.04, y)
	item.Size = UDim2.fromScale(0.92, height)
	item.FontFace = Font.fromName(font, Enum.FontWeight.SemiBold)
	item.TextScaled = true
	item.TextColor3 = color
	item.Text = text
	item.Parent = gui
end

-- The name plate above the glass. AquariumView writes into SignFace.Gui.Title and Sub.
local function nameplate(tank: Model, base: CFrame, colours: any)
	local plate = base * CFrame.new(0, HEIGHT + 2.1, -DEPTH / 2 + 0.1)
	local sign = role(deco(tank, Vector3.new(16.6, 3.2, 0.4), plate, colours.trim, M.Metal), "trim")
	sign.Name = "Sign"
	local face = deco(
		tank,
		Vector3.new(16.2, 2.8, 0.2),
		plate * CFrame.new(0, 0, -0.18),
		Color3.fromRGB(16, 26, 34),
		M.Slate
	)
	face.Name = "SignFace"
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Gui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.2
	label(gui, "Title", "Oswald", 0.06, 0.54, Color3.fromRGB(240, 230, 208), "Free Tank")
	label(gui, "Sub", "Montserrat", 0.64, 0.27, Color3.fromRGB(150, 206, 214), "Waiting for a fisher")
	gui.Parent = face

	-- a brass picture lamp over the plate washes the front of the tank in warm light
	local hood = plate * CFrame.new(0, 2.1, -1.1)
	for _, x in { -5, 5 } do
		deco(tank, Vector3.new(0.14, 0.14, 1.3), hood * CFrame.new(x, 0, 0.6), BRASS, M.Metal)
	end
	local lamp = deco(tank, Vector3.new(12, 0.3, 0.5), hood, BRASS, M.Metal)
	lamp.Name = "PictureLamp"
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 120
	light.Range = 20
	light.Brightness = 1.1
	light.Color = WARM
	light.Shadows = false
	light.Parent = lamp
end

local function glassBox(tank: Model, base: CFrame, colours: any)
	local halfL, halfD = LENGTH / 2, DEPTH / 2
	local tall = HEIGHT - 2.4
	local middle = 2.4 + tall / 2
	for _, pane in
		{
			{ Vector3.new(LENGTH, tall, 0.5), Vector3.new(0, middle, -halfD + 0.25) },
			{ Vector3.new(0.5, tall, DEPTH - 0.9), Vector3.new(-halfL + 0.25, middle, -0.1) },
			{ Vector3.new(0.5, tall, DEPTH - 0.9), Vector3.new(halfL - 0.25, middle, -0.1) },
		}
	do
		-- real Glass would hide the bubbles behind it
		local glass =
			block(tank, pane[1], base * CFrame.new(pane[2]), Color3.fromRGB(176, 214, 210), M.SmoothPlastic)
		glass.Transparency, glass.Reflectance, glass.CastShadow = 0.88, 0.06, false
		glass.Name = "Glass"
	end
	for _, side in { -1, 1 } do
		for _, depth in { -1, 1 } do
			local post = base * CFrame.new(side * halfL, 1.6 + (HEIGHT - 1.6) / 2, depth * halfD)
			role(block(tank, Vector3.new(0.6, HEIGHT - 1.6, 0.6), post, colours.trim, M.Metal), "trim")
		end
		local rail = base * CFrame.new(side * halfL, HEIGHT, 0)
		role(deco(tank, Vector3.new(0.6, 0.6, DEPTH), rail, colours.trim, M.Metal), "trim")
		rail = base * CFrame.new(0, HEIGHT, side * halfD)
		role(deco(tank, Vector3.new(LENGTH, 0.6, 0.6), rail, colours.trim, M.Metal), "trim")
	end
end

local function lighting(tank: Model, base: CFrame, colours: any)
	local size = Vector3.new(LENGTH - 0.8, 0.2, DEPTH - 0.8)
	local surface =
		role(deco(tank, size, base * CFrame.new(0, HEIGHT - 0.9, 0), colours.glow, M.SmoothPlastic), "glow")
	surface.Transparency, surface.CastShadow = 0.9, false
	-- a slate hood hides the lamp, so only its light on the water shows
	deco(
		tank,
		Vector3.new(LENGTH - 0.6, 0.5, DEPTH - 0.6),
		base * CFrame.new(0, HEIGHT + 0.3, 0),
		SLATE,
		M.Slate
	)
	local strip = base * CFrame.new(0, HEIGHT - 0.1, -DEPTH / 2 + 1)
	local lamp = role(deco(tank, Vector3.new(LENGTH - 4, 0.06, 0.08), strip, colours.glow, M.Neon), "glow")
	lamp.Transparency = 0.85
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 160
	light.Range = 18
	light.Brightness = 0.8
	light.Color = colours.glow
	light.Shadows = false
	light.Parent = lamp
end

-- facing: +1 when the front looks towards +Z (north row), -1 for the south row.
local function buildTank(folder, index: number, x: number, facing: number)
	local colours = Config.themes.Lagoon.colours
	local tank = Instance.new("Model")
	tank.Name = "Tank" .. index
	tank.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	tank:SetAttribute("Index", index)
	-- Local frame at floor level whose -Z (LookVector) is the front.
	local base = CFrame.new(x, FLOOR, CENTER_Z - facing * ROW)
		* CFrame.Angles(0, if facing > 0 then math.pi else 0, 0)
	local halfL, halfD = LENGTH / 2, DEPTH / 2

	block(tank, Vector3.new(LENGTH + 1.4, 1.6, DEPTH + 1.4), base * CFrame.new(0, 0.8, 0), SLATE, M.Slate)
	local lip = base * CFrame.new(0, 1.65, 0)
	role(deco(tank, Vector3.new(LENGTH + 0.9, 0.3, DEPTH + 0.9), lip, colours.trim, M.Metal), "trim")
	local bed = base * CFrame.new(0, 2, 0)
	role(block(tank, Vector3.new(LENGTH - 0.2, 0.9, DEPTH - 0.2), bed, colours.sand, M.Sand), "sand")
	local wall = base * CFrame.new(0, 2.4 + (HEIGHT - 2.4) / 2, halfD - 0.3)
	role(block(tank, Vector3.new(LENGTH, HEIGHT - 2.4, 0.6), wall, colours.water, M.Slate), "water")

	glassBox(tank, base, colours)
	lighting(tank, base, colours)
	scenery(tank, base * CFrame.new(0, 2.4, 0), colours, Random.new(index * 71))
	backside(tank, base, colours)
	bubbles(tank, (base * CFrame.new(-halfL + 3, 2.6, 2)).Position)
	bubbles(tank, (base * CFrame.new(halfL - 4, 2.6, 3)).Position)
	nameplate(tank, base, colours)

	local inside = deco(
		tank,
		Vector3.new(LENGTH - 1.4, HEIGHT - 3.8, DEPTH - 2.2),
		base * CFrame.new(0, 2.6 + (HEIGHT - 3.8) / 2, -0.1),
		PALE,
		M.SmoothPlastic
	)
	inside.Name = "Inside"
	inside.Transparency = 1
	tank.PrimaryPart = inside

	local stand = base * CFrame.new(halfL - 3, 0, -halfD - 1.5)
	local post = block(tank, Vector3.new(1.5, 2.8, 0.9), stand * CFrame.new(0, 1.4, 0), SLATE, M.Slate)
	post.Name = "Station"
	local plate = stand * CFrame.new(0, 2.95, 0) * CFrame.Angles(math.rad(-28), 0, 0)
	block(tank, Vector3.new(2, 0.2, 1.4), plate, BRASS, M.Metal)
	WorldKit.station(post, "Aquarium", "Open", "Aquarium")

	CollectionService:AddTag(tank, "AquariumTank")
	tank.Parent = folder
end

local function entrance(folder)
	local x = 142
	for _, side in { -1, 1 } do
		column(folder, x, CENTER_Z + side * 9)
		local bed = Terrain.ground(Vector3.zero, 137, CENTER_Z + side * 14)
		WorldKit.mesh(
			"Shallows",
			"Grass",
			CFrame.new(bed),
			folder,
			{ height = 4.4, sink = 0.3, decor = true }
		)
	end
	block(folder, Vector3.new(2, 1.4, 22), Vector3.new(x, EAVES + 0.7, CENTER_Z), LIMESTONE, M.Limestone)
	local board = CFrame.new(x, FLOOR + 16.8, CENTER_Z) * CFrame.Angles(0, math.pi / 2, 0)
	Props.sign(folder, board, "Aquarium Hall", 14, 2.8).Name = "HallSign"
	for _, z in { -5.6, 5.6 } do
		local chain = Vector3.new(x, FLOOR + 19.1, CENTER_Z + z)
		deco(folder, Vector3.new(0.14, 2, 0.14), chain, BRASS, M.Metal)
	end
	local stand = CFrame.new(144.5, FLOOR, CENTER_Z + 12) * CFrame.Angles(0, math.pi / 2, 0)
	local desk = Props.mesh(folder, "Book", stand, { height = 4.6 })
	desk.Name = "Station"
	WorldKit.station(desk, "Aquarium", "Open", "My Aquarium")
end

local function furniture(folder)
	for _, x in { 182.5, 215.5, 248.5 } do
		for _, side in { -1, 1 } do
			local z = CENTER_Z + side * 10.5
			block(folder, Vector3.new(7, 0.5, 2.2), Vector3.new(x, FLOOR + 1.6, z), PALE, M.Marble)
			for _, leg in { -2.6, 2.6 } do
				block(
					folder,
					Vector3.new(0.6, 1.4, 1.9),
					Vector3.new(x + leg, FLOOR + 0.7, z),
					SLATE,
					M.Slate
				)
			end
		end
	end
	local statue = CFrame.new(277, FLOOR, CENTER_Z) * CFrame.Angles(0, math.pi / 2, 0)
	WorldKit.mesh("Hall", "Statue", statue, folder, { height = 12 })
end

local function garden(folder)
	local random = Random.new(12)
	local function plant(name: string, x: number, z: number, height: number, decor: boolean)
		local spot = CFrame.new(Terrain.ground(Vector3.zero, x, z))
			* CFrame.Angles(0, random:NextNumber(0, 6), 0)
		Props.mesh(folder, name, spot, { height = height, sink = height * 0.04, decor = decor })
	end
	for _, palm in
		{
			{ 134, 34, 21 },
			{ 138, 92, 24 },
			{ 178, 14, 20 },
			{ 226, 105, 22 },
			{ 292, 28, 23 },
			{ 296, 84, 19 },
		}
	do
		plant("PalmA", palm[1], palm[2], palm[3], false)
	end
	for _, rock in
		{ { 152, 10, 6 }, { 250, 4, 8 }, { 306, 60, 9 }, { 200, 114, 7 }, { 270, 112, 6 }, { 130, 84, 4 } }
	do
		plant("RockA", rock[1], rock[2], rock[3], false)
	end
	for _, tree in { { 240, 18, 12 }, { 244, 103, 15 }, { 206, 19, 14 } } do
		local spot = Terrain.ground(Vector3.zero, tree[1], tree[2])
		ReefCoral.place(folder, random, "Tree", spot, tree[3], Color3.fromRGB(214, 214, 190), 7)
	end
	for index = 1, 26 do
		local side = if index % 2 == 0 then -1 else 1
		local x, z = random:NextNumber(136, 292), CENTER_Z + side * random:NextNumber(38, 46)
		local height = random:NextNumber(2.6, 4.4)
		if Terrain.height(x, z) > 1.6 then
			plant("Grass", x, z, height, true)
		end
	end
end

function AquariumHall.build(world: Instance)
	local folder = WorldKit.folder("AquariumHall", world)
	ground(folder)
	entrance(folder)
	roof(folder)
	for index = 1, Config.TANKS do
		local place = (index - 1) % #TANK_X + 1
		buildTank(folder, index, TANK_X[place], if index <= #TANK_X then 1 else -1)
	end
	furniture(folder)
	garden(folder)
end

return AquariumHall
