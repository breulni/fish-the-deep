-- Giant kelp, light shafts, lanterns, mushrooms and fireflies for the Kelp Forest.
local WorldKit = require(script.Parent.Parent.WorldKit)

local KelpPlants = {}

local STEM = Color3.fromRGB(58, 92, 46)
local LEAVES = {
	Color3.fromRGB(62, 118, 52),
	Color3.fromRGB(88, 138, 50),
	Color3.fromRGB(46, 104, 66),
	Color3.fromRGB(122, 140, 44),
}
local GLOW = Color3.fromRGB(150, 255, 190)
local AMBER = Color3.fromRGB(255, 112, 36)

local function ellipsoid(folder, frame: CFrame, size: Vector3, color: Color3, material: Enum.Material?)
	local part = WorldKit.decor({
		Size = size,
		CFrame = frame,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = folder,
	})
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end
KelpPlants.ellipsoid = ellipsoid

local function rod(folder, a: Vector3, b: Vector3, thickness: number, color: Color3)
	return WorldKit.decor({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new((b - a).Magnitude, thickness, thickness),
		CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0),
		Color = color,
		Parent = folder,
	})
end
KelpPlants.rod = rod

-- A blade that starts at `root`, points along `angle` and droops a little.
function KelpPlants.leaf(folder, rng: Random, root: Vector3, angle: number, length: number)
	local out = Vector3.new(math.cos(angle), rng:NextNumber(-0.55, 0.15), math.sin(angle)).Unit
	local frame = CFrame.lookAt(root + out * length / 2, root + out * length)
		* CFrame.Angles(0, 0, rng:NextNumber(-0.9, 0.9))
	local color = LEAVES[rng:NextInteger(1, #LEAVES)]
	ellipsoid(folder, frame, Vector3.new(length * 0.3, 0.5, length), color)
end

-- One stem from the seabed to `top` studs above the water, swaying in a slow S-curve.
-- Leaves below `clear` are skipped so decks and sightlines stay open.
function KelpPlants.stem(folder, rng: Random, base: Vector3, top: number, leaves: number, clear: number)
	local segments = 4
	local phase = rng:NextNumber(0, math.pi * 2)
	local sway = rng:NextNumber(2, 4.5)
	local thick = 1.6 + top / 45
	local seabed = -40
	local function point(t: number): Vector3
		return Vector3.new(
			base.X + math.sin(phase + t * 4.2) * sway * t * 1.6,
			seabed + (top - seabed) * t,
			base.Z + math.cos(phase + t * 3.3) * sway * t * 1.6
		)
	end
	for index = 1, segments do
		rod(
			folder,
			point((index - 1) / segments),
			point(index / segments),
			thick * (1.15 - index * 0.13),
			STEM
		)
	end
	local first = (clear - seabed) / (top - seabed)
	for index = 1, leaves do
		local t = first + (1 - first) * (index - 0.5) / leaves
		local root = point(t)
		local angle = phase + index * 2.4
		KelpPlants.leaf(folder, rng, root, angle, rng:NextNumber(17, 27))
		if index % 4 == 0 and clear < 20 then
			local bulb = root + Vector3.new(math.cos(angle + 2), -1, math.sin(angle + 2)) * thick * 0.6
			ellipsoid(folder, CFrame.new(bulb), Vector3.one * thick * 1.1, Color3.fromRGB(176, 168, 66))
		end
	end
	-- The crown leans over like a tuft.
	local crown = point(1)
	for index = 1, 2 do
		KelpPlants.leaf(folder, rng, crown, phase + index * 2.7, rng:NextNumber(22, 30))
	end
end

-- Flat leaves floating on the surface around a stem.
function KelpPlants.float(folder, rng: Random, center: Vector3)
	for index = 1, 2 do
		local angle = index * 2.6 + rng:NextNumber(-0.6, 0.6)
		local at = Vector3.new(center.X, 0.25 + index * 0.03, center.Z)
			+ Vector3.new(math.cos(angle), 0, math.sin(angle)) * 5
		local length = rng:NextNumber(8, 13)
		ellipsoid(
			folder,
			CFrame.new(at) * CFrame.Angles(0, -angle, 0),
			Vector3.new(length, 0.25, length * 0.32),
			LEAVES[rng:NextInteger(1, #LEAVES)]
		)
	end
end

-- Soft slanted beam of green light from high up down to the water.
function KelpPlants.shaft(folder, at: Vector3, width: number)
	local anchor = WorldKit.decor({
		Name = "LightShaft",
		Size = Vector3.one,
		CFrame = CFrame.new(at),
		Transparency = 1,
		Parent = folder,
	})
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(22, 95, 8)
	top.Parent = anchor
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -2, 0)
	bottom.Parent = anchor
	local beam = Instance.new("Beam")
	beam.Attachment0 = top
	beam.Attachment1 = bottom
	beam.FaceCamera = true
	beam.Width0 = width * 0.35
	beam.Width1 = width
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(GLOW)
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.45, 0.78),
		NumberSequenceKeypoint.new(1, 0.95),
	})
	beam.Parent = anchor
end

-- Hanging lantern. `lit` adds a real light; zones may only have a few of those.
function KelpPlants.lantern(folder, at: Vector3, lit: boolean)
	local glass = WorldKit.decor({
		Name = "Lantern",
		Size = Vector3.new(1.6, 2, 1.6),
		CFrame = CFrame.new(at),
		Color = AMBER,
		Material = Enum.Material.Neon,
		Parent = folder,
	})
	for _, y in { -1.25, 1.25 } do
		WorldKit.decor({
			Size = Vector3.new(2.2, 0.5, 2.2),
			CFrame = CFrame.new(at + Vector3.new(0, y, 0)),
			Color = Color3.fromRGB(52, 40, 34),
			Parent = folder,
		})
	end
	if lit then
		WorldKit.light(glass, AMBER, 22, 1.6)
	end
end

function KelpPlants.mushroom(folder, rng: Random, at: Vector3, size: number, lit: boolean)
	local color = if rng:NextInteger(1, 2) == 1
		then Color3.fromRGB(70, 236, 214)
		else Color3.fromRGB(190, 130, 255)
	rod(folder, at, at + Vector3.new(0, size, 0), size * 0.25, Color3.fromRGB(214, 228, 200))
	local cap = ellipsoid(
		folder,
		CFrame.new(at + Vector3.new(0, size, 0)),
		Vector3.new(size * 1.3, size * 0.6, size * 1.3),
		color,
		Enum.Material.Neon
	)
	if lit then
		WorldKit.light(cap, color, 16, 1.4)
	end
end

function KelpPlants.fireflies(folder, at: Vector3)
	local cloud = WorldKit.decor({
		Name = "Fireflies",
		Size = Vector3.new(36, 14, 36),
		CFrame = CFrame.new(at),
		Transparency = 1,
		Parent = folder,
	})
	local emitter = Instance.new("ParticleEmitter")
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Color = ColorSequence.new(Color3.fromRGB(215, 255, 120))
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Size = NumberSequence.new(0.45)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0),
		NumberSequenceKeypoint.new(0.7, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rate = 6
	emitter.Lifetime = NumberRange.new(4, 7)
	emitter.Speed = NumberRange.new(0.5, 2)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Parent = cloud
end

return KelpPlants
