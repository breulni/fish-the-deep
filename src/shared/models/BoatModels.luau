-- The four boats, built from parts, plus how a boat handles. Models face -Z; the pivot is the middle of the boat at
-- floating height. The whole boat is one rigid assembly around "Hull", held level and at one height by constraints,
-- so waves, passengers and collisions can never flip or sink it.
-- Handling lives here because the skipper's client drives with it and the server checks against the same limits.
local Shared = script.Parent.Parent
local Gear = require(Shared.config.Gear)
local Skins = require(Shared.config.Skins)
local Zones = require(Shared.config.Zones)

local BoatModels = {}

BoatModels.FLOAT_Y = 0.4 -- height of the pivot above the water; the deck is 1.3 higher
BoatModels.DECK = 1.3
BoatModels.TAG = "Boat"
-- Where boats may sail: the playable sea, with some water left behind the first and the last zone.
BoatModels.SEA = {
	minX = -Zones.HALF_WIDTH,
	maxX = Zones.HALF_WIDTH,
	minZ = -(#Zones.ORDER - 1) * Zones.SPACING - 340,
	maxZ = 340,
}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- helm: Z of the skipper seat. side: Z of the two side seats. front: Z of the bow seat.
BoatModels.specs = {
	Skiff = {
		width = 12,
		length = 24,
		bow = 7,
		helm = 1.5,
		side = 6.5,
		front = -5,
		main = rgb(236, 110, 84),
		trim = rgb(255, 236, 200),
		glow = rgb(255, 214, 120),
		deck = rgb(196, 144, 92),
	},
	ReefRunner = {
		width = 13,
		length = 26,
		bow = 9,
		helm = 2,
		side = 7.2,
		front = -5.6,
		main = rgb(244, 250, 252),
		trim = rgb(0, 178, 190),
		glow = rgb(110, 246, 236),
		deck = rgb(214, 190, 152),
	},
	KelpCutter = {
		width = 14.5,
		length = 28,
		bow = 9,
		helm = 2,
		side = 8.2,
		front = -6.4,
		main = rgb(40, 104, 74),
		trim = rgb(240, 186, 82),
		glow = rgb(190, 255, 130),
		deck = rgb(150, 104, 66),
	},
	AbyssCruiser = {
		width = 16,
		length = 30,
		bow = 11,
		helm = 2.5,
		side = 9,
		front = -6.5,
		main = rgb(42, 40, 104),
		trim = rgb(134, 116, 226),
		glow = rgb(120, 220, 255),
		deck = rgb(74, 78, 132),
	},
}

local DARK = rgb(38, 42, 58)
local WOOD = rgb(128, 84, 52)
local GLASS = rgb(170, 226, 240)

type Build = { model: Model, hull: Part, spec: any, colors: any }

-- Adds one welded piece. Only the hull has mass, so decoration never changes how the boat floats.
local function add(b: Build, name: string, size: Vector3, at: CFrame, color: Color3, props: any?): any
	props = props or {}
	local part = Instance.new(props.ClassName or "Part") :: any
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Massless = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = size.X * size.Z > 40
	for key, value in props do
		if key ~= "ClassName" then
			part[key] = value
		end
	end
	part.CFrame = at
	part.Parent = b.model
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = b.hull, part
	weld.Parent = part
	return part
end

local function neon(b: Build, name: string, size: Vector3, at: CFrame, props: any?)
	props = props or {}
	props.Material = Enum.Material.Neon
	return add(b, name, size, at, b.colors.glow, props)
end

local function cylinder(b: Build, name: string, from: Vector3, to: Vector3, thick: number, color, props: any?)
	props = props or {}
	props.Shape = Enum.PartType.Cylinder
	local along = CFrame.lookAt(
		(from + to) / 2,
		to,
		if math.abs((to - from).Unit.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
	)
	local size = Vector3.new((to - from).Magnitude, thick, thick)
	return add(b, name, size, along * CFrame.Angles(0, math.pi / 2, 0), color, props)
end

local function beam(
	b: Build,
	name: string,
	from: Vector3,
	to: Vector3,
	width: number,
	height: number,
	color,
	props
)
	local size = Vector3.new(width, height, (to - from).Magnitude)
	return add(b, name, size, CFrame.lookAt((from + to) / 2, to), color, props)
end

local SOLID = { CanCollide = true, CanQuery = true }

-- The two halves of a pointed bow: wedges lying on their side.
local function bow(
	b: Build,
	name: string,
	width: number,
	low: number,
	high: number,
	length: number,
	color,
	props
)
	local back = -b.spec.length / 2 + b.spec.bow
	local size = Vector3.new(high - low, width / 2, length)
	for _, side in { -1, 1 } do
		local at = Vector3.new(side * width / 4, (low + high) / 2, back - length / 2)
		local wedge = table.clone(props or {})
		wedge.ClassName = "WedgePart"
		add(
			b,
			name,
			size,
			CFrame.fromMatrix(at, Vector3.new(0, -side, 0), Vector3.new(side, 0, 0), Vector3.zAxis),
			color,
			wedge
		)
	end
end

local function shell(b: Build)
	local spec, colors = b.spec, b.colors
	local width, deck = spec.width, BoatModels.DECK
	local half = spec.length / 2
	local back = -half + spec.bow -- where the bow starts
	local straight = spec.length - spec.bow
	local middle = (half + back) / 2
	bow(b, "Bow", width - 1, -1.3, deck, spec.bow - 0.7, colors.main, SOLID)
	-- A band around the waterline and planks on top.
	add(b, "Band", Vector3.new(width, 0.6, straight), CFrame.new(0, 0.55, middle), colors.trim)
	bow(b, "Band", width, 0.25, 0.85, spec.bow, colors.trim)
	add(b, "Deck", Vector3.new(width - 1.4, 0.1, straight - 0.4), CFrame.new(0, deck, middle), spec.deck)
	bow(b, "Deck", width - 1.4, deck - 0.05, deck + 0.05, spec.bow - 1.2, spec.deck)
	for i = 1, 3 do
		add(
			b,
			"Plank",
			Vector3.new(0.12, 0.12, straight - 0.6),
			CFrame.new((i - 2) * width / 4, deck, middle),
			spec.deck:Lerp(DARK, 0.3)
		)
	end
	-- The stem closes the point of the bow and lifts it a little.
	local stem = CFrame.new(0, deck + 0.4, -half + 0.6) * CFrame.Angles(math.rad(-10), 0, 0)
	add(b, "Stem", Vector3.new(1.3, 3.4, 1.3), stem * CFrame.Angles(0, math.pi / 4, 0), colors.trim)
	-- Low walls keep people aboard. The back is open in the middle, to walk on from a dock.
	local edge, top = width / 2 - 0.35, deck + 0.5
	for _, side in { -1, 1 } do
		add(
			b,
			"Wall",
			Vector3.new(0.6, 1.1, straight),
			CFrame.new(side * edge, top, middle),
			colors.main,
			SOLID
		)
		add(
			b,
			"Rail",
			Vector3.new(0.9, 0.25, straight + 0.2),
			CFrame.new(side * edge, top + 0.65, middle),
			colors.trim
		)
		local from, to = Vector3.new(side * edge, top, back), Vector3.new(0, top, -half + 0.5)
		beam(b, "Wall", from, to, 0.6, 1.1, colors.main, SOLID)
		local lift = Vector3.new(0, 0.65, 0)
		beam(b, "Rail", from + lift, to + lift, 0.9, 0.25, colors.trim)
		local stern = (width - 5) / 2
		local x = side * (2.5 + stern / 2)
		add(b, "Wall", Vector3.new(stern, 1.1, 0.6), CFrame.new(x, top, half - 0.3), colors.main, SOLID)
		add(b, "Rail", Vector3.new(stern, 0.25, 0.9), CFrame.new(x, top + 0.65, half - 0.3), colors.trim)
	end
end

local function lantern(b: Build, at: Vector3, height: number, light: boolean)
	local top = at + Vector3.new(0, height, 0)
	cylinder(b, "Pole", at, top, 0.35, DARK)
	add(b, "LanternCap", Vector3.new(1.3, 0.3, 1.3), CFrame.new(top + Vector3.new(0, 1.25, 0)), DARK)
	add(b, "LanternBase", Vector3.new(1.1, 0.25, 1.1), CFrame.new(top), DARK)
	local bulb = neon(
		b,
		"Lantern",
		Vector3.one * 1.1,
		CFrame.new(top + Vector3.new(0, 0.62, 0)),
		{ Shape = Enum.PartType.Ball }
	)
	if light then
		local lamp = Instance.new("PointLight")
		lamp.Color = b.colors.glow
		lamp.Range = 32
		lamp.Brightness = 1.3
		lamp.Shadows = false
		lamp.Parent = bulb
	end
end

local function seat(b: Build, index: number, at: CFrame)
	local skipper = index == 1
	local base = at.Position
	add(b, "SeatBase", Vector3.new(1.5, 1.3, 1.5), CFrame.new(base + Vector3.new(0, 0.65, 0)), DARK)
	local cushion = add(
		b,
		if skipper then "SkipperSeat" else "CrewSeat" .. index,
		Vector3.new(2.3, 0.5, 2.3),
		at * CFrame.new(0, 1.55, 0),
		b.colors.trim,
		{ ClassName = if skipper then "VehicleSeat" else "Seat" }
	)
	cushion:SetAttribute("Seat", index)
	if skipper then
		cushion.HeadsUpDisplay = false
	end
	-- People sit down through this prompt, not by walking into the seat: the server hands out every place.
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SeatPrompt"
	prompt.ActionText = if skipper then "Steer" else "Sit"
	prompt.ObjectText = "Boat"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY -- X casts the line
	prompt.Parent = cushion
	add(
		b,
		"SeatBack",
		Vector3.new(2.3, 1.7, 0.4),
		at * CFrame.new(0, 2.5, 1.25) * CFrame.Angles(math.rad(8), 0, 0),
		b.colors.main:Lerp(DARK, 0.15)
	)
end

local function helm(b: Build)
	local deck, z = BoatModels.DECK, b.spec.helm - 3
	add(b, "Console", Vector3.new(3.4, 2.3, 1.2), CFrame.new(0, deck + 1.15, z), b.colors.main)
	add(
		b,
		"ConsoleTop",
		Vector3.new(3.8, 0.3, 1.7),
		CFrame.new(0, deck + 2.4, z + 0.1) * CFrame.Angles(math.rad(18), 0, 0),
		b.colors.trim
	)
	local wheel = CFrame.new(0, deck + 2.3, z + 0.95) * CFrame.Angles(math.rad(-20), math.pi / 2, 0)
	add(b, "Wheel", Vector3.new(0.25, 1.9, 1.9), wheel, WOOD, { Shape = Enum.PartType.Cylinder })
	add(b, "WheelHub", Vector3.new(0.35, 0.7, 0.7), wheel, b.colors.trim, { Shape = Enum.PartType.Cylinder })
end

local styles = {}

function styles.Skiff(b: Build)
	local deck = BoatModels.DECK
	-- A crooked lantern pole on the bow, a barrel and two oars.
	lantern(b, Vector3.new(0, deck + 0.6, -10), 4.2, true)
	add(
		b,
		"Barrel",
		Vector3.new(2.2, 1.9, 1.9),
		CFrame.new(4, deck + 1.1, 0.6) * CFrame.Angles(0, 0, math.pi / 2),
		WOOD,
		{ Shape = Enum.PartType.Cylinder }
	)
	add(
		b,
		"BarrelRing",
		Vector3.new(0.3, 2.05, 2.05),
		CFrame.new(4, deck + 1.2, 0.6) * CFrame.Angles(0, 0, math.pi / 2),
		b.colors.trim,
		{ Shape = Enum.PartType.Cylinder }
	)
	for _, side in { -1, 1 } do
		local from, to = Vector3.new(side * 6.1, deck + 1.4, 10.5), Vector3.new(side * 6.1, deck + 1.4, 1)
		cylinder(b, "Oar", from, to, 0.3, WOOD)
		add(b, "OarBlade", Vector3.new(0.25, 1, 2.6), CFrame.new(to + Vector3.new(0, 0, -1)), b.colors.trim)
	end
	-- Life ring on the side wall.
	add(
		b,
		"Ring",
		Vector3.new(0.4, 2, 2),
		CFrame.new(-4.7, deck + 0.7, 0.4) * CFrame.Angles(0, 0, 0),
		rgb(255, 250, 240),
		{ Shape = Enum.PartType.Cylinder }
	)
	add(
		b,
		"RingHole",
		Vector3.new(0.5, 1, 1),
		CFrame.new(-4.7, deck + 0.7, 0.4),
		b.colors.main,
		{ Shape = Enum.PartType.Cylinder }
	)
end

local function motor(b: Build, x: number)
	local z = b.spec.length / 2 + 0.6
	add(b, "Motor", Vector3.new(1.7, 2, 1.9), CFrame.new(x, 2.4, z), b.colors.trim)
	add(b, "MotorCap", Vector3.new(1.9, 0.5, 2.1), CFrame.new(x, 3.5, z), DARK)
	add(b, "MotorLeg", Vector3.new(0.6, 2.8, 0.9), CFrame.new(x, 0.1, z + 0.2), DARK)
	neon(b, "MotorLight", Vector3.new(1.2, 0.25, 0.1), CFrame.new(x, 2.6, z + 1))
end

function styles.ReefRunner(b: Build)
	local deck, z = BoatModels.DECK, b.spec.helm - 3
	motor(b, -4.3)
	motor(b, 4.3)
	-- Swept windshield around the helm.
	local glass = { Transparency = 0.45, Material = Enum.Material.Glass }
	add(
		b,
		"Windshield",
		Vector3.new(5, 2.2, 0.2),
		CFrame.new(0, deck + 3.3, z - 0.9) * CFrame.Angles(math.rad(25), 0, 0),
		GLASS,
		glass
	)
	for _, side in { -1, 1 } do
		add(
			b,
			"Windshield",
			Vector3.new(0.2, 1.9, 2.4),
			CFrame.new(side * 2.7, deck + 3, z + 0.4) * CFrame.Angles(0, 0, math.rad(side * 10)),
			GLASS,
			glass
		)
		-- Roll bar behind the skipper and racing stripes on the hull.
		cylinder(
			b,
			"RollBar",
			Vector3.new(side * 5.4, deck + 1, 4.6),
			Vector3.new(side * 3.6, deck + 6.4, 5.4),
			0.5,
			b.colors.trim
		)
		neon(b, "Stripe", Vector3.new(0.1, 0.22, 14), CFrame.new(side * (b.spec.width / 2 + 0.02), 0.55, 4.5))
	end
	beam(
		b,
		"RollBarTop",
		Vector3.new(-3.8, deck + 6.4, 5.4),
		Vector3.new(3.8, deck + 6.4, 5.4),
		0.9,
		0.5,
		b.colors.trim
	)
	lantern(b, Vector3.new(0, deck + 6.5, 5.4), 0.5, true)
end

function styles.KelpCutter(b: Build)
	local deck = BoatModels.DECK
	local x, front, back = 4.6, -3, 5.4
	-- A roof on four posts over the helm.
	for _, side in { -1, 1 } do
		for _, z in { front, back } do
			cylinder(
				b,
				"Post",
				Vector3.new(side * x, deck, z),
				Vector3.new(side * x, deck + 7.4, z),
				0.55,
				WOOD
			)
		end
		add(
			b,
			"Roof",
			Vector3.new(6.2, 0.5, 10.6),
			CFrame.new(side * 2.8, deck + 8, 1.2) * CFrame.Angles(0, 0, math.rad(side * -17)),
			b.colors.main
		)
		add(
			b,
			"RoofEdge",
			Vector3.new(0.5, 0.65, 10.8),
			CFrame.new(side * 5.75, deck + 7.1, 1.2) * CFrame.Angles(0, 0, math.rad(side * -17)),
			b.colors.trim
		)
		lantern(b, Vector3.new(side * 6.2, deck + 1.1, -4.4), 2.4, side == 1)
	end
	add(b, "RoofRidge", Vector3.new(0.9, 0.6, 11), CFrame.new(0, deck + 8.95, 1.2), b.colors.trim)
	-- Smokestack with a glowing rim, crates and a rolled net.
	cylinder(b, "Stack", Vector3.new(0, deck + 8.8, 3.6), Vector3.new(0, deck + 11.4, 3.9), 1.5, DARK)
	cylinder(
		b,
		"StackRim",
		Vector3.new(0, deck + 11.1, 3.87),
		Vector3.new(0, deck + 11.5, 3.92),
		1.8,
		b.colors.glow,
		{ Material = Enum.Material.Neon }
	)
	add(b, "Crate", Vector3.new(2.2, 1.9, 2.2), CFrame.new(-4.8, deck + 1, 1.6), WOOD)
	add(b, "CrateLid", Vector3.new(2.4, 0.3, 2.4), CFrame.new(-4.8, deck + 2.05, 1.6), b.colors.trim)
	cylinder(
		b,
		"Net",
		Vector3.new(4.9, deck + 0.9, 0.2),
		Vector3.new(4.9, deck + 0.9, 3.4),
		1.6,
		rgb(206, 190, 140)
	)
	-- Bowsprit.
	cylinder(b, "Bowsprit", Vector3.new(0, deck + 0.9, -11.5), Vector3.new(0, deck + 2.6, -16), 0.7, WOOD)
end

function styles.AbyssCruiser(b: Build)
	local deck = BoatModels.DECK
	local half = b.spec.length / 2
	-- Light lines along the hull and swept wings over the helm.
	for _, side in { -1, 1 } do
		neon(
			b,
			"HullLight",
			Vector3.new(0.12, 0.3, b.spec.length - b.spec.bow - 1),
			CFrame.new(side * (b.spec.width / 2 + 0.02), 0.55, b.spec.bow / 2)
		)
		cylinder(
			b,
			"Arch",
			Vector3.new(side * 7, deck + 1, 7),
			Vector3.new(side * 4.6, deck + 7.6, 3.6),
			0.8,
			b.colors.main
		)
		add(
			b,
			"Wing",
			Vector3.new(5, 0.5, 8),
			CFrame.new(side * 2.45, deck + 7.8, 1.6) * CFrame.Angles(0, 0, math.rad(side * -5)),
			b.colors.main
		)
		neon(
			b,
			"WingLight",
			Vector3.new(0.3, 0.55, 8.1),
			CFrame.new(side * 4.95, deck + 7.6, 1.6) * CFrame.Angles(0, 0, math.rad(side * -5))
		)
		-- Jets under the stern.
		cylinder(
			b,
			"Jet",
			Vector3.new(side * 5, 1.5, half - 0.6),
			Vector3.new(side * 5, 1.5, half + 1.8),
			2.4,
			DARK
		)
		cylinder(
			b,
			"JetGlow",
			Vector3.new(side * 5, 1.5, half + 1.7),
			Vector3.new(side * 5, 1.5, half + 1.9),
			1.7,
			b.colors.glow,
			{ Material = Enum.Material.Neon }
		)
		-- Tail fins.
		add(
			b,
			"TailFin",
			Vector3.new(0.6, 3.4, 4),
			CFrame.new(side * 7.4, deck + 2.6, half - 2.4) * CFrame.Angles(0, 0, math.rad(side * -14)),
			b.colors.trim,
			{ ClassName = "WedgePart" }
		)
	end
	add(
		b,
		"Windshield",
		Vector3.new(7.6, 4.6, 0.25),
		CFrame.new(0, deck + 5, -3.2) * CFrame.Angles(math.rad(24), 0, 0),
		GLASS,
		{ Transparency = 0.5, Material = Enum.Material.Glass }
	)
	lantern(b, Vector3.new(0, deck + 8, 1.6), 0.6, true)
	-- Crystals growing out of the prow.
	for _, shard in { { 0, 4.6, -11.6, -20, 0 }, { -1.3, 3.2, -10.6, -8, 18 }, { 1.3, 3.5, -10.4, -10, -20 } } do
		neon(
			b,
			"Crystal",
			Vector3.new(1, shard[2], 1),
			CFrame.new(shard[1], deck + shard[2] / 2, shard[3])
				* CFrame.Angles(math.rad(shard[4]), math.rad(45), math.rad(shard[5])),
			{ Transparency = 0.15 }
		)
	end
end

local function wake(b: Build)
	local foam = Instance.new("ParticleEmitter")
	foam.Name = "Wake"
	foam.Rate = 0 -- BoatDriver raises it with the speed
	foam.Color = ColorSequence.new(rgb(235, 252, 255))
	foam.Size = NumberSequence.new(1.6, 4.2)
	foam.Transparency = NumberSequence.new(0.45, 1)
	foam.Lifetime = NumberRange.new(0.9, 1.5)
	foam.Speed = NumberRange.new(1, 3)
	foam.SpreadAngle = Vector2.new(70, 10)
	foam.LightInfluence = 1
	for _, side in { -1, 1 } do
		local point = Instance.new("Attachment")
		point.Name = "WakePoint"
		point.CFrame = b.hull.CFrame:ToObjectSpace(
			CFrame.new(side * (b.spec.width / 2 - 1), -0.2, b.spec.length / 2 + 0.5)
		)
		point.Parent = b.hull
		foam:Clone().Parent = point
	end
	foam:Destroy()
end

-- Constraints with their resting values. Only the skipper's client changes PlaneVelocity and AngularVelocity, so
-- the boat stops by itself as soon as the server takes over again.
local function float(hull: Part)
	local mass = hull:GetMass()
	local center = Instance.new("Attachment")
	center.Name = "Center"
	center.CFrame = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.xAxis) -- its X axis points up
	center.Parent = hull

	local height = Instance.new("AlignPosition")
	height.Name = "Height"
	height.Mode = Enum.PositionAlignmentMode.OneAttachment
	height.Attachment0 = center
	height.ApplyAtCenterOfMass = true
	height.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	height.ForceRelativeTo = Enum.ActuatorRelativeTo.World
	height.MaxAxesForce = Vector3.new(0, mass * 4000, 0)
	height.Responsiveness = 25
	height.Position = Vector3.new(0, BoatModels.FLOAT_Y, 0)
	height.Parent = hull

	local level = Instance.new("AlignOrientation")
	level.Name = "Level"
	level.Mode = Enum.OrientationAlignmentMode.OneAttachment
	level.Attachment0 = center
	level.PrimaryAxisOnly = true -- keep upright, leave the heading free
	level.AlignType = Enum.AlignType.PrimaryAxisParallel
	level.CFrame = center.CFrame
	level.RigidityEnabled = true
	level.Parent = hull

	local drive = Instance.new("LinearVelocity")
	drive.Name = "Drive"
	drive.Attachment0 = center
	drive.RelativeTo = Enum.ActuatorRelativeTo.World
	drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	drive.PrimaryTangentAxis = Vector3.xAxis
	drive.SecondaryTangentAxis = Vector3.zAxis
	drive.ForceLimitsEnabled = true
	drive.ForceLimitMode = Enum.ForceLimitMode.Magnitude
	drive.MaxForce = mass * 110
	drive.PlaneVelocity = Vector2.zero
	drive.Parent = hull

	local turn = Instance.new("AngularVelocity")
	turn.Name = "Turn"
	turn.Attachment0 = center
	turn.RelativeTo = Enum.ActuatorRelativeTo.World
	turn.MaxTorque = mass * 2500
	turn.AngularVelocity = Vector3.zero
	turn.Parent = hull
end

-- Unanchored; place it with PivotTo and give it a parent. Unknown skins fall back to the boat's own paint.
function BoatModels.build(boatId: string, skinId: string?): Model
	local spec = BoatModels.specs[boatId]
	local skin = skinId and Skins.defs[skinId]
	local colors = { main = spec.main, trim = spec.trim, glow = spec.glow }
	if skin and skin.kind == "boat" then
		colors.main, colors.trim, colors.glow = skin.colors[1], skin.colors[2], skin.colors[3]
	end
	local model = Instance.new("Model")
	model.Name = boatId
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- a boat without its seats or constraints is useless

	local hull = Instance.new("Part")
	hull.Name = "Hull"
	hull.Size = Vector3.new(spec.width - 1, 1.3 + BoatModels.DECK, spec.length - spec.bow)
	hull.CFrame = CFrame.new(0, (BoatModels.DECK - 1.3) / 2, spec.bow / 2)
	hull.PivotOffset = CFrame.new(0, 0, -spec.bow / 2)
	hull.Color = colors.main
	hull.Material = Enum.Material.SmoothPlastic
	hull.TopSurface = Enum.SurfaceType.Smooth
	hull.BottomSurface = Enum.SurfaceType.Smooth
	hull.RootPriority = 100
	-- About as heavy as the water it pushes away, so the height constraint has little to fight.
	hull.CustomPhysicalProperties = PhysicalProperties.new(0.45, 0.4, 0, 1, 100)
	hull.Parent = model
	model.PrimaryPart = hull

	local b: Build = { model = model, hull = hull, spec = spec, colors = colors }
	shell(b)
	helm(b)
	local deck, side = BoatModels.DECK, spec.width / 2 - 3
	seat(b, 1, CFrame.new(0, deck, spec.helm))
	-- The crew looks out over the water, ready to fish.
	seat(b, 2, CFrame.new(-side, deck, spec.side) * CFrame.Angles(0, math.pi / 2, 0))
	seat(b, 3, CFrame.new(side, deck, spec.side) * CFrame.Angles(0, -math.pi / 2, 0))
	seat(b, 4, CFrame.new(0, deck, spec.front))
	styles[boatId](b)
	wake(b)
	float(hull)
	model:SetAttribute("BoatId", boatId)
	return model
end

local REVERSE = 0.4
local TURN = 0.95 -- radians per second at speed

-- One step of driving. state = { speed, turn }; actual is the speed the boat really has, so pushing against a dock
-- does not store up a launch. Returns the same table.
function BoatModels.drive(
	state: any,
	throttle: number,
	steer: number,
	top: number,
	actual: number,
	dt: number
)
	throttle, steer = math.clamp(throttle, -1, 1), math.clamp(steer, -1, 1)
	local wanted = throttle * top * (if throttle < 0 then REVERSE else 1)
	local slowing = wanted == 0 or (wanted > 0) ~= (state.speed > 0)
	local change = top * (if wanted == 0 then 0.5 elseif slowing then 1.2 else 0.65) * dt
	state.speed += math.clamp(wanted - state.speed, -change, change)
	state.speed = math.clamp(state.speed, math.min(actual, 0) - 12, math.max(actual, 0) + 12)
	-- Always some turning, so a phone player can get away from a dock.
	local grip = math.clamp(math.abs(state.speed) / 14, 0.45, 1)
	state.turn += (-steer * TURN * grip - state.turn) * math.min(1, dt * 7)
	return state
end

-- Takes away the part of a velocity that would leave the sea.
function BoatModels.keepInside(position: Vector3, velocity: Vector3): Vector3
	local sea, x, z = BoatModels.SEA, velocity.X, velocity.Z
	if (position.X <= sea.minX and x < 0) or (position.X >= sea.maxX and x > 0) then
		x = 0
	end
	if (position.Z <= sea.minZ and z < 0) or (position.Z >= sea.maxZ and z > 0) then
		z = 0
	end
	return Vector3.new(x, 0, z)
end

function BoatModels.topSpeed(boatId: string): number
	return Gear.boats[boatId].speed
end

return BoatModels
