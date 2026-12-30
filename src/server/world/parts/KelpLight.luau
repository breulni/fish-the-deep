-- Light and air of the Kelp Forest: pale shafts, drifting mist, fireflies and the glow inside the storm lanterns.
local WorldKit = require(script.Parent.Parent.WorldKit)

local KelpLight = {}

local FLAME = Color3.fromRGB(255, 124, 44)
local LAMPLIGHT = Color3.fromRGB(255, 196, 140) -- softer than the flame, or all wood turns red
local PALE = Color3.fromRGB(232, 226, 178)
local SOFT = "rbxasset://textures/particles/smoke_main.dds"

local function anchor(folder: Instance, name: string, at: Vector3, size: Vector3): Part
	return WorldKit.decor({
		Name = name,
		Size = size,
		CFrame = CFrame.new(at),
		Transparency = 1,
		CastShadow = false,
		Parent = folder,
	})
end

-- The burning wick of a lantern. `range` leaves out the real light when nil: a zone may only have 25.
function KelpLight.flame(folder: Instance, at: Vector3, range: number?, brightness: number?)
	local wick = WorldKit.decor({
		Name = "Flame",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.38,
		CFrame = CFrame.new(at),
		Color = FLAME,
		Material = Enum.Material.Neon,
		CastShadow = false,
		Parent = folder,
	})
	if range then
		WorldKit.light(wick, LAMPLIGHT, range, brightness or 1.3)
	end
end

-- Two soft layers read as one beam without hard edges.
function KelpLight.shaft(folder: Instance, at: Vector3, width: number)
	local part = anchor(folder, "LightShaft", at, Vector3.one)
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(34, 120, 14)
	top.Parent = part
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -12, 0)
	bottom.Parent = part
	for layer = 1, 2 do
		local beam = Instance.new("Beam")
		beam.Attachment0 = top
		beam.Attachment1 = bottom
		beam.FaceCamera = true
		beam.Texture = SOFT
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 0
		beam.Width0 = width * 0.5 / layer
		beam.Width1 = width * 1.5 / layer
		beam.LightEmission = 0.8
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(PALE)
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 0.72),
			NumberSequenceKeypoint.new(0.8, 0.8),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = part
	end
end

-- Low banks of mist that crawl over the water. Few and large, because a phone pays per covered pixel.
function KelpLight.mist(folder: Instance, at: Vector3, size: Vector3)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Texture = SOFT
	emitter.Color = ColorSequence.new(Color3.fromRGB(150, 178, 172))
	emitter.LightInfluence = 0.6
	emitter.Size = NumberSequence.new(22, 34)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.86),
		NumberSequenceKeypoint.new(0.7, 0.88),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-3, 3)
	emitter.Rate = 0.8
	emitter.Lifetime = NumberRange.new(14, 20)
	emitter.Speed = NumberRange.new(0.4, 1.2)
	emitter.SpreadAngle = Vector2.new(180, 10)
	emitter.Parent = anchor(folder, "Mist", at, size)
end

function KelpLight.fireflies(folder: Instance, at: Vector3)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Color = ColorSequence.new(Color3.fromRGB(226, 232, 140))
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Size = NumberSequence.new(0.22)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.1),
		NumberSequenceKeypoint.new(0.5, 0.8),
		NumberSequenceKeypoint.new(0.75, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rate = 5
	emitter.Lifetime = NumberRange.new(4, 7)
	emitter.Speed = NumberRange.new(0.4, 1.4)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Parent = anchor(folder, "Fireflies", at, Vector3.new(34, 10, 34))
end

-- Thin smoke from a chimney.
function KelpLight.smoke(folder: Instance, at: Vector3)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SOFT
	emitter.Color = ColorSequence.new(Color3.fromRGB(128, 140, 140))
	emitter.LightInfluence = 0.8
	emitter.Size = NumberSequence.new(1, 6)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.75),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Rate = 2
	emitter.Lifetime = NumberRange.new(5, 8)
	emitter.Speed = NumberRange.new(1.5, 2.5)
	emitter.SpreadAngle = Vector2.new(8, 8)
	emitter.Acceleration = Vector3.new(0.3, 0, 0.1)
	emitter.Parent = anchor(folder, "Smoke", at, Vector3.one * 0.5)
end

return KelpLight
