-- Building blocks of the two deepest zones (Midnight Trench and Crystal Abyss): worn steel, brass and wet wood.
-- Meshes come from server/assets/Trench.rbxm.
local WorldKit = require(script.Parent.Parent.WorldKit)

local Kit = {}

local rgb = Color3.fromRGB
local LIBRARY = "Trench"
local STEEL, DARK, RUST = rgb(96, 98, 98), rgb(44, 47, 50), rgb(84, 58, 42)
local BONE, BRASS = rgb(214, 207, 188), rgb(142, 112, 66)
local WARM = rgb(255, 206, 148)
local PLANK = rgb(94, 82, 70)
local LETTERS = Font.fromName("Oswald", Enum.FontWeight.SemiBold)

function Kit.rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Solid building part.
function Kit.solid(folder, cframe: CFrame, size: Vector3, color: Color3, material: Enum.Material?): any
	return WorldKit.part({
		CFrame = cframe,
		Size = size,
		Color = color,
		Material = material or Enum.Material.Slate,
		Parent = folder,
	})
end

-- Scenery without collision or shadow.
function Kit.decor(folder, cframe: CFrame, size: Vector3, color: Color3, material: Enum.Material?): any
	return WorldKit.decor({
		CFrame = cframe,
		Size = size,
		Color = color,
		Material = material or Enum.Material.Slate,
		CastShadow = false,
		Parent = folder,
	})
end

function Kit.glow(folder, cframe: CFrame, size: Vector3, color: Color3, transparency: number?): any
	local part = Kit.decor(folder, cframe, size, color, Enum.Material.Neon)
	part.Transparency = transparency or 0
	return part
end

-- Stretched sphere; a Ball part can only be round.
function Kit.orb(folder, cframe: CFrame, size: Vector3, color: Color3, material: Enum.Material?): any
	local part = Kit.decor(folder, cframe, size, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- A square bar from one point to another.
function Kit.bar(
	folder,
	from: Vector3,
	to: Vector3,
	thick: number,
	color: Color3,
	material: Enum.Material?
): any
	local length = (to - from).Magnitude
	return Kit.decor(
		folder,
		CFrame.lookAt((from + to) / 2, to),
		Vector3.new(thick, thick, length + thick * 0.4),
		color,
		material
	)
end

function Kit.path(folder, points: { Vector3 }, thick: number, color: Color3, material: Enum.Material?)
	for index = 2, #points do
		Kit.bar(folder, points[index - 1], points[index], thick, color, material)
	end
end

-- A round pipe from one point to another.
function Kit.pipe(folder, from: Vector3, to: Vector3, thick: number, color: Color3?, solid: boolean?): any
	local part = (if solid then WorldKit.part else WorldKit.decor)({
		Shape = Enum.PartType.Cylinder,
		CFrame = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0),
		Size = Vector3.new((to - from).Magnitude, thick, thick),
		Color = color or STEEL,
		Material = Enum.Material.CorrodedMetal,
		Parent = folder,
	})
	return part
end

-- A model from the Trench library, see WorldKit.mesh.
function Kit.mesh(folder, name: string, cframe: CFrame, options: any?): MeshPart
	return WorldKit.mesh(LIBRARY, name, cframe, folder, options)
end

-- An invisible point that carries a light or particles.
function Kit.anchor(folder, at: Vector3, size: Vector3?): BasePart
	local part = Kit.decor(folder, CFrame.new(at), size or Vector3.one * 0.5, DARK)
	part.Transparency = 1
	return part
end

-- A soft cone of light in the mist. It fades out towards `to` and always turns to the camera.
function Kit.shaft(folder, from: Vector3, to: Vector3, width: number, color: Color3, strength: number)
	local holder = Kit.anchor(folder, from)
	local first, last = Instance.new("Attachment"), Instance.new("Attachment")
	first.Parent, last.Parent = holder, holder
	last.Position = to - from
	-- a beam has hard sides; a few of them inside each other look like one soft cone
	for _, part in { 0.2, 0.35, 0.5, 0.65, 0.8, 1 } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = first, last
		beam.Width0, beam.Width1 = 1.4 * part, width * part
		beam.Color = ColorSequence.new(color)
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.FaceCamera = true
		beam.Segments = 14 -- transparency only changes from segment to segment
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1 - strength * 0.3),
			NumberSequenceKeypoint.new(0.3, 1 - strength * 0.14),
			NumberSequenceKeypoint.new(0.8, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = holder
	end
	return holder
end

-- Rolling smoke or mist. options: rate, life, size, speed, spread, alpha (0..1), light (0..1, own light), up.
function Kit.smoke(part: BasePart, color: Color3, options: any): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(color)
	emitter.Rate = options.rate or 3
	emitter.Lifetime = NumberRange.new((options.life or 8) * 0.7, options.life or 8)
	emitter.Speed = NumberRange.new((options.speed or 3) * 0.7, options.speed or 3)
	emitter.SpreadAngle = Vector2.new(options.spread or 8, options.spread or 8)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0.4, options.up or 0, 0.2)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-8, 8)
	local size = options.size or 8
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * (options.start or 0.25)),
		NumberSequenceKeypoint.new(1, size),
	})
	local alpha = options.alpha or 0.3
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 1 - alpha),
		NumberSequenceKeypoint.new(0.6, 1 - alpha * 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.LightInfluence = 1 - (options.light or 0.6)
	emitter.LightEmission = 0
	emitter.Parent = part
	return emitter
end

-- A painted steel plate with stencilled letters on both sides, hanging or standing free.
function Kit.plate(folder, text: string, cframe: CFrame, size: Vector3): BasePart
	local board = Kit.decor(folder, cframe, size, rgb(46, 52, 56), Enum.Material.CorrodedMetal)
	board.Name = "Sign"
	for _, side in { -1, 1 } do
		Kit.decor(
			folder,
			cframe * CFrame.new(0, side * (size.Y / 2), 0),
			Vector3.new(size.X + 0.3, 0.22, size.Z + 0.2),
			RUST,
			Enum.Material.CorrodedMetal
		)
	end
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = math.clamp(120 / size.Y, 10, 50) -- scaled text stops at 100 pixels
		gui.LightInfluence = 0.55
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.fromScale(0.88, 0.7)
		label.FontFace = LETTERS
		label.TextScaled = true
		label.TextColor3 = BONE
		label.Text = string.upper(text)
		label.Parent = gui
		gui.Parent = board
	end
	return board
end

-- A round piece standing upright on its middle point, like a lamp hood or a foot plate.
local function disc(
	folder,
	cframe: CFrame,
	wide: number,
	high: number,
	color: Color3,
	material: Enum.Material?
)
	return WorldKit.decor({
		Shape = Enum.PartType.Cylinder,
		CFrame = cframe * CFrame.Angles(0, 0, math.pi / 2),
		Size = Vector3.new(high, wide, wide),
		Color = color,
		Material = material or Enum.Material.CorrodedMetal,
		CastShadow = false,
		Parent = folder,
	})
end

-- Deck lamp with a caged bulb. Accent colours are softened, so skin and clothes keep their own colour.
function Kit.lamp(folder, foot: Vector3, color: Color3, lit: boolean?)
	local function at(y: number): CFrame
		return CFrame.new(foot + Vector3.new(0, y, 0))
	end
	Kit.pipe(folder, foot, at(8).Position, 0.36, RUST)
	disc(folder, at(0.12), 1.3, 0.24, DARK)
	disc(folder, at(8.1), 1, 0.3, BRASS, Enum.Material.Metal)
	disc(folder, at(9.45), 1.7, 0.16, DARK)
	disc(folder, at(9.6), 0.8, 0.24, DARK)
	for index = 0, 3 do
		local turn = CFrame.Angles(0, index * math.pi / 2, 0) * CFrame.new(0.48, 0, 0)
		Kit.decor(folder, at(8.8) * turn, Vector3.new(0.08, 1.2, 0.08), BRASS, Enum.Material.Metal)
	end
	local soft = color:Lerp(WARM, 0.35)
	local bulb = disc(folder, at(8.75), 0.55, 0.9, soft, Enum.Material.Neon)
	if lit then
		WorldKit.light(bulb, soft, 34, 1)
	end
end

-- Mast with two floodlights that look at `target`; never aim it at the deck.
function Kit.floodlight(folder, foot: Vector3, target: Vector3, color: Color3?)
	local tint = color or rgb(226, 236, 244)
	local stand = CFrame.lookAt(foot, Vector3.new(target.X, foot.Y, target.Z))
	local head = (stand * CFrame.new(0, 15, 0)).Position
	Kit.pipe(folder, foot, head + Vector3.new(0, 0.8, 0), 0.7, RUST)
	disc(folder, CFrame.new(foot + Vector3.new(0, 0.2, 0)), 2.6, 0.4, DARK)
	for _, side in { -1, 1 } do
		Kit.pipe(folder, foot, (stand * CFrame.new(side * 0.9, 6, 0.9)).Position, 0.2, STEEL)
	end
	Kit.bar(
		folder,
		(stand * CFrame.new(-2.4, 14.6, 0)).Position,
		(stand * CFrame.new(2.4, 14.6, 0)).Position,
		0.45,
		DARK,
		Enum.Material.CorrodedMetal
	)
	local aim = CFrame.lookAt(head, target)
	local holder = Kit.anchor(folder, head)
	holder.CFrame = aim
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Angle = 52
	spot.Range = 60
	spot.Brightness = 3.2
	spot.Color = tint
	spot.Shadows = false
	spot.Parent = holder
	for _, side in { -1.5, 1.5 } do
		local lamp = aim * CFrame.new(side, 0, -0.5) * CFrame.Angles(math.pi / 2, 0, 0)
		disc(folder, lamp * CFrame.new(0, 0.35, 0), 1.3, 1.1, DARK)
		disc(folder, lamp * CFrame.new(0, -0.45, 0), 2, 0.7, STEEL)
		disc(folder, lamp * CFrame.new(0, -0.82, 0), 1.6, 0.08, tint, Enum.Material.Neon)
		local lens = (aim * CFrame.new(side, 0, -1.4)).Position
		Kit.shaft(folder, lens, lens + aim.LookVector * 62 + aim.RightVector * side * 4, 22, tint, 0.2)
	end
end

-- A drifting jellyfish. at is the middle of the bell; only a faint light from within.
function Kit.jellyfish(folder, at: Vector3, radius: number, color: Color3)
	local pale = color:Lerp(rgb(190, 214, 232), 0.55)
	local turn = CFrame.Angles(0, (at.X * 0.7 + at.Z) % 6, math.sin(at.X) * 0.16)
	local body = Kit.mesh(folder, "Jelly", CFrame.new(at - Vector3.new(0, radius * 3.4, 0)) * turn, {
		height = radius * 4.4,
		decor = true,
		color = pale,
	})
	body.Transparency = 0.35
	body.CastShadow = false
	local heart = Kit.orb(
		folder,
		CFrame.new(at + Vector3.new(0, radius * 0.25, 0)),
		Vector3.new(1.1, 0.6, 1.1) * radius,
		pale,
		Enum.Material.Neon
	)
	heart.Transparency = 0.72
end

-- Railing along the line from one point to another, both on the floor.
function Kit.rail(folder, from: Vector3, to: Vector3)
	local length = (to - from).Magnitude
	local count = math.max(1, math.round(length / 8))
	for index = 0, count do
		local foot = from:Lerp(to, index / count)
		Kit.pipe(folder, foot, foot + Vector3.new(0, 3.3, 0), 0.28, RUST)
	end
	for _, height in { 1.8, 3.3 } do
		Kit.pipe(folder, from + Vector3.new(0, height, 0), to + Vector3.new(0, height, 0), 0.24, RUST)
	end
	local wall = Kit.solid(
		folder,
		CFrame.lookAt((from + to) / 2 + Vector3.new(0, 1.7, 0), to + Vector3.new(0, 1.7, 0)),
		Vector3.new(0.3, 3.4, length),
		RUST
	)
	wall.Transparency = 1
	wall.CanQuery = false
	wall.CastShadow = false
end

-- Steel deck with worn planks between the beams. cframe is the centre of the walking surface.
function Kit.deck(folder, cframe: CFrame, width: number, depth: number, wood: Color3, trim: Color3)
	Kit.solid(
		folder,
		cframe * CFrame.new(0, -1.2, 0),
		Vector3.new(width, 1.6, depth),
		DARK,
		Enum.Material.CorrodedMetal
	)
	local plank = wood:Lerp(PLANK, 0.7)
	local fields = math.max(2, math.round(width / 11))
	local step = width / fields
	for index = 1, fields do
		local x = (index - 0.5) * step - width / 2
		local plated = index % 3 == 2
		local shade = 1 - (index * 7 % 5) * 0.05
		Kit.solid(
			folder,
			cframe * CFrame.new(x, -0.2, 0),
			Vector3.new(step - 0.5, 0.4, depth - 1),
			if plated then STEEL else Color3.new(plank.R * shade, plank.G * shade, plank.B * shade),
			if plated then Enum.Material.DiamondPlate else Enum.Material.WoodPlanks
		)
		if index > 1 then
			-- the steel beam between two fields
			Kit.solid(
				folder,
				cframe * CFrame.new(x - step / 2, -0.22, 0),
				Vector3.new(0.5, 0.4, depth - 1),
				RUST,
				Enum.Material.CorrodedMetal
			)
		end
	end
	for _, side in { -1, 1 } do
		for _, edge in
			{
				{ CFrame.new(side * (width / 2 + 0.1), -0.9, 0), Vector3.new(0.9, 2.2, depth + 1.1) },
				{ CFrame.new(0, -0.9, side * (depth / 2 + 0.1)), Vector3.new(width - 0.7, 2.2, 0.9) },
			}
		do
			Kit.solid(folder, cframe * edge[1], edge[2], RUST, Enum.Material.CorrodedMetal)
		end
		-- small marker lights at the corners show where the deck ends in the dark
		for _, front in { -1, 1 } do
			Kit.glow(
				folder,
				cframe * CFrame.new(side * (width / 2 + 0.1), 0.35, front * (depth / 2 + 0.1)),
				Vector3.new(0.4, 0.3, 0.4),
				trim:Lerp(WARM, 0.4)
			)
		end
	end
end

-- Walkable gangway from the deck edge into the water. top and bottom are points on the walking surface.
function Kit.ramp(folder, top: Vector3, bottom: Vector3, width: number, color: Color3)
	local length = (top - bottom).Magnitude
	local slope = CFrame.lookAt((top + bottom) / 2, top)
	Kit.solid(
		folder,
		slope * CFrame.new(0, -0.5, 0),
		Vector3.new(width, 1, length + 1),
		color:Lerp(PLANK, 0.75),
		Enum.Material.WoodPlanks
	)
	for index = 1, 4 do
		Kit.decor(
			folder,
			slope * CFrame.new(0, 0.05, (index - 2.5) * length / 4),
			Vector3.new(width - 0.8, 0.2, 0.4),
			STEEL,
			Enum.Material.Metal
		)
	end
	for _, side in { -1, 1 } do
		Kit.decor(
			folder,
			slope * CFrame.new(side * width / 2, -0.4, 0),
			Vector3.new(0.5, 1.5, length + 1),
			RUST,
			Enum.Material.CorrodedMetal
		)
	end
end

-- A trading booth. cframe is on the floor, its front (-Z) faces the customer. Returns the counter.
function Kit.stall(folder, cframe: CFrame, title: string, accent: Color3): BasePart
	Kit.mesh(folder, "Stall", cframe, { length = 12, decor = true })
	-- the part people bump into and the prompt hangs on
	local counter = Kit.solid(folder, cframe * CFrame.new(0, 2, 0), Vector3.new(10.4, 4, 7.6), DARK)
	counter.Transparency = 1
	counter.CastShadow = false
	Kit.plate(folder, title, cframe * CFrame.new(0, 12.9, -0.8), Vector3.new(8.6, 1.9, 0.3))
	for _, x in { -3.6, 3.6 } do
		local foot = cframe * CFrame.new(x, 11, -0.6)
		Kit.pipe(folder, foot.Position, (foot * CFrame.new(0, 2.4, 0)).Position, 0.3)
	end
	local hook = cframe * CFrame.new(0, 8.75, -1.4)
	disc(folder, hook, 1.3, 0.3, DARK)
	Kit.pipe(folder, hook.Position, (hook * CFrame.new(0, 2, 0)).Position, 0.12, DARK)
	local lamp = Kit.glow(
		folder,
		cframe * CFrame.new(0, 8.4, -1.4),
		Vector3.new(0.45, 0.45, 0.45),
		accent:Lerp(WARM, 0.75):Lerp(DARK, 0.25)
	)
	WorldKit.light(lamp, accent:Lerp(WARM, 0.75), 20, 0.9)
	return counter
end

function Kit.market(folder, cframe: CFrame)
	local counter = Kit.stall(folder, cframe, "Fish Market", rgb(255, 176, 66))
	WorldKit.tag(counter, "Market")
	WorldKit.station(counter, "Market", "Sell", "Fish Market")
	Kit.mesh(folder, "Catch", cframe * CFrame.new(-7.6, 0, -2.6) * CFrame.Angles(0, 0.3, 0), { length = 5 })
end

function Kit.shop(folder, cframe: CFrame)
	local counter = Kit.stall(folder, cframe, "Gear Shop", rgb(120, 200, 220))
	WorldKit.station(counter, "Shop", "Open", "Gear Shop")
	Kit.mesh(folder, "Rods", cframe * CFrame.new(7.8, 0, -1.6) * CFrame.Angles(0, -0.3, 0), { height = 7.5 })
end

-- The five zones as a sounding line on a sea chart, drawn on the board.
local function chart(board: BasePart)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.5
	local function frame(x: number, y: number, w: number, h: number, color: Color3, turn: number?): Frame
		local item = Instance.new("Frame")
		item.AnchorPoint = Vector2.new(0.5, 0.5)
		item.Position = UDim2.fromScale(x, y)
		item.Size = UDim2.fromOffset(w, h)
		item.BackgroundColor3 = color
		item.BorderSizePixel = 0
		item.Rotation = turn or 0
		item.Parent = gui
		return item
	end
	local ink = rgb(66, 74, 74)
	for index = 1, 5 do
		frame(0.5, index / 6, board.Size.X * 40, 1, ink)
		frame(index / 6, 0.5, 1, board.Size.Y * 40, ink)
	end
	local wide, high = board.Size.X * 40, board.Size.Y * 40
	local stops = { { 0.12, 0.3 }, { 0.31, 0.4 }, { 0.5, 0.52 }, { 0.68, 0.68 }, { 0.86, 0.84 } }
	for index, stop in stops do
		if index > 1 then
			local before = stops[index - 1]
			local dx, dy = (stop[1] - before[1]) * wide, (stop[2] - before[2]) * high
			frame(
				(stop[1] + before[1]) / 2,
				(stop[2] + before[2]) / 2,
				math.sqrt(dx * dx + dy * dy),
				3,
				BRASS,
				math.deg(math.atan2(dy, dx))
			)
		end
		local dot = frame(stop[1], stop[2], 18, 18, BONE)
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = dot
	end
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromScale(0.34, 0.04)
	title.Size = UDim2.fromScale(0.62, 0.2)
	title.FontFace = LETTERS
	title.TextScaled = true
	title.TextColor3 = BONE
	title.TextXAlignment = Enum.TextXAlignment.Right
	title.Text = "SEA MAP"
	title.Parent = gui
	gui.Parent = board
end

function Kit.map(folder, cframe: CFrame)
	local board = Kit.solid(
		folder,
		cframe * CFrame.new(0, 4.7, 0),
		Vector3.new(7.4, 4.8, 0.3),
		rgb(34, 44, 48),
		Enum.Material.Metal
	)
	WorldKit.station(board, "Map", "Open", "Sea Map")
	chart(board)
	local function at(x, y, z)
		return (cframe * CFrame.new(x, y, z)).Position
	end
	for _, x in { -3.9, 3.9 } do
		Kit.pipe(folder, at(x, 0, 0.1), at(x, 8, 0.1), 0.45, RUST)
		Kit.pipe(folder, at(x, 4, 0.1), at(x, 0, 2.4), 0.25, STEEL)
	end
	for _, y in { 2.2, 7.3 } do
		Kit.pipe(folder, at(-4, y, 0.05), at(4, y, 0.05), 0.35, RUST)
	end
	-- hooded lamp above the chart
	Kit.pipe(folder, at(0, 7.3, 0), at(0, 8.1, -1.3), 0.18, STEEL)
	Kit.decor(
		folder,
		cframe * CFrame.new(0, 8.1, -1.4) * CFrame.Angles(math.rad(-20), 0, 0),
		Vector3.new(3, 0.25, 0.9),
		DARK,
		Enum.Material.Metal
	)
	Kit.glow(folder, cframe * CFrame.new(0, 7.9, -1.35), Vector3.new(2.4, 0.12, 0.35), WARM, 0.1)
end

-- Steel pressure sphere on a winch cable. cframe is on the floor, down says where it brings the player.
function Kit.diveBell(folder, cframe: CFrame, zoneId: string, down: boolean, accent: Color3)
	local function at(x, y, z)
		return (cframe * CFrame.new(x, y, z)).Position
	end
	local sphere = Kit.mesh(folder, "Bell", cframe, { height = 10.5 })
	sphere.CanQuery = false
	-- light behind the glass of the hatch
	local soft = accent:Lerp(WARM, 0.55)
	local glass = WorldKit.decor({
		Shape = Enum.PartType.Cylinder,
		CFrame = cframe * CFrame.new(0, 5, -3.9) * CFrame.Angles(0, math.pi / 2, 0),
		Size = Vector3.new(0.12, 2.5, 2.5),
		Color = soft:Lerp(DARK, 0.6),
		Material = Enum.Material.Neon,
		Parent = folder,
	})
	glass.Transparency = 0.45
	WorldKit.light(glass, soft, 20, 1.2)
	Kit.pipe(folder, at(0, 10.2, 0), at(0, if down then 21 else 60, 0), 0.3, DARK)
	-- steel landing ring in the deck
	for index = 0, 7 do
		local turn = cframe * CFrame.Angles(0, index * math.pi / 4, 0)
		Kit.decor(
			folder,
			turn * CFrame.new(0, 0.06, -5.6),
			Vector3.new(4.75, 0.24, 0.7),
			if index % 2 == 0 then rgb(150, 118, 58) else DARK,
			Enum.Material.CorrodedMetal
		)
	end

	local bell = Kit.decor(folder, cframe * CFrame.new(0, 3, 0), Vector3.new(6, 5, 6), accent)
	bell.Name = "DiveBell"
	bell.Transparency = 1
	bell:SetAttribute("ZoneId", zoneId)
	bell:SetAttribute("Down", down)
	WorldKit.tag(bell, "DiveBell")
	local prompt = Instance.new("ProximityPrompt")
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY -- X casts the line
	prompt.ActionText = if down then "Dive down" else "Go up"
	prompt.ObjectText = "Diving Bell"
	prompt.MaxActivationDistance = 14
	prompt.HoldDuration = 0.3
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Action", "dive")
	prompt.Parent = bell
	-- a sign on a post beside it
	Kit.pipe(folder, at(-6.6, 0, -3), at(-6.6, 7.4, -3), 0.35, RUST)
	Kit.plate(
		folder,
		if down then "Dive Down" else "Go Up",
		cframe * CFrame.new(-6.6, 6.6, -3.3),
		Vector3.new(5, 1.5, 0.25)
	)
end

-- Invisible marker where boats appear. Its front (-Z) faces the open water.
function Kit.boatDock(folder, cframe: CFrame, zoneId: string)
	local dock = Kit.decor(folder, cframe, Vector3.new(12, 1, 2), DARK)
	dock.Name = "BoatDock"
	dock.Transparency = 1
	dock:SetAttribute("ZoneId", zoneId)
	WorldKit.tag(dock, "BoatDock")
	local post = cframe * CFrame.new(8.5, 3.5, 3.6)
	Kit.pipe(folder, post.Position, (post * CFrame.new(0, 7, 0)).Position, 0.35, RUST)
	Kit.plate(
		folder,
		"Boats",
		post * CFrame.new(0, 6.2, 0.35) * CFrame.Angles(0, math.pi, 0),
		Vector3.new(4.4, 1.5, 0.25)
	)
end

-- Salvage platform at the surface, shared by both zones. It lies beside the boat lane.
function Kit.platform(folder, center: Vector3, zoneId: string, wood: Color3, accent: Color3, second: Color3)
	local function at(x, y, z)
		return center + Vector3.new(x, y, z)
	end
	Kit.deck(folder, CFrame.new(at(88, 4, 0)), 68, 68, wood, accent)
	for _, x in { 58, 88, 118 } do
		for _, z in { -30, 30 } do
			Kit.pipe(folder, at(x, 2.4, z), at(x, -40, z), 4.6, RUST, true)
			Kit.pipe(folder, at(x, 0.6, z), at(x, -1.4, z), 5.3, rgb(42, 52, 40)) -- weed at the waterline
		end
		Kit.pipe(folder, at(x, 1, -29), at(x, -14, 29), 1.1, DARK)
	end
	for _, z in { -30, 30 } do
		Kit.pipe(folder, at(59, 1, z), at(87, -12, z), 1.1, DARK)
		Kit.pipe(folder, at(117, 1, z), at(89, -12, z), 1.1, DARK)
	end
	Kit.ramp(folder, at(66, 4, -33.5), at(66, -3, -45), 8, wood)
	Kit.ramp(folder, at(113, 4, 33.5), at(113, -3, 45), 8, wood)
	-- railings; the front stays open for casting and the west side for boats
	Kit.rail(folder, at(121.6, 4, -33), at(121.6, 4, 33))
	Kit.rail(folder, at(55, 4, 33.6), at(108, 4, 33.6))
	Kit.rail(folder, at(54.6, 4, 16), at(54.6, 4, 33))

	WorldKit.arrival(CFrame.new(at(84, 4.5, -24)), folder)
	Kit.market(folder, CFrame.lookAt(at(104, 4, -22), at(84, 4, -16)))
	Kit.shop(folder, CFrame.lookAt(at(108, 4, -2), at(90, 4, -10)))
	Kit.map(folder, CFrame.lookAt(at(62, 4, -12), at(84, 4, -14)))
	Kit.diveBell(folder, CFrame.new(at(96, 4, 20)), zoneId, true, second)
	Kit.boatDock(folder, CFrame.lookAt(at(52, 0.5, 6), at(0, 0.5, 6)), zoneId)

	Kit.mesh(folder, "Cabin", CFrame.new(at(68, 4, 24)), { length = 17 })
	Kit.mesh(folder, "Crane", CFrame.lookAt(at(103.6, 4, 23.4), at(114, 4, 28)), { height = 32 })
	Kit.mesh(folder, "Winch", CFrame.lookAt(at(83, 4, 27), at(96, 4, 24)), { length = 7 })
	Kit.mesh(folder, "Drums", CFrame.new(at(116, 4, 8)) * CFrame.Angles(0, 1.2, 0), { length = 7 })
	Kit.mesh(folder, "Drums", CFrame.new(at(59, 4, -22)) * CFrame.Angles(0, -0.6, 0), { length = 6 })
	Kit.mesh(folder, "Anchor", CFrame.new(at(79, 4, 14)) * CFrame.Angles(0, 0.5, 0), { length = 7 })

	Kit.lamp(folder, at(74, 4, -32), accent, true)
	Kit.lamp(folder, at(95, 4, -32), second, true)
	Kit.lamp(folder, at(57, 4, 13), second)
	Kit.lamp(folder, at(105, 4, 30), accent, true)
	Kit.floodlight(folder, at(56, 4, -32), at(38, 0, -84))
	Kit.floodlight(folder, at(120, 4, -32), at(132, 0, -88))
end

return Kit
