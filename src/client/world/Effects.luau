-- Water, light and glint effects, built once and reused.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Mutations = require(Shared.config.Mutations)
local Store = require(script.Parent.Parent.Store)

local Effects = {}

local VIEW_RANGE = 150
local POOL = 4 -- emitters per kind, so splashes that follow each other do not change one another
local TEXTURES = "rbxasset://textures/particles/"
local GLOW = TEXTURES .. "forcefield_glow_main.dds"
local MIST = TEXTURES .. "smoke_main.dds"
local RING = TEXTURES .. "explosion01_shockwave_main.dds"
local GLINT = TEXTURES .. "sparkles_main.dds"
local ABOVE_WAVES = Vector3.new(0, 0.32, 0)
local FOAM = Color3.fromRGB(222, 234, 238)
local GLOWING = { Golden = true, Crystal = true, Abyssal = true }

local folder: Folder
local emitters = {} -- kind -> { list, next }

local function near(position: Vector3): boolean
	return (workspace.CurrentCamera.CFrame.Position - position).Magnitude <= VIEW_RANGE
end

local function home(): Folder
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Effects"
		folder.Parent = workspace
	end
	return folder
end

local function curve(...: number): NumberSequence
	local values = { ... }
	local points = {}
	for i, value in values do
		points[i] = NumberSequenceKeypoint.new((i - 1) / (#values - 1), value)
	end
	return NumberSequence.new(points)
end

local KINDS = {
	-- Drops thrown up in a crown, stretched along their flight.
	drops = {
		Texture = GLINT,
		Lifetime = NumberRange.new(0.45, 0.95),
		Speed = NumberRange.new(9, 21),
		SpreadAngle = Vector2.new(24, 24),
		Acceleration = Vector3.new(0, -46, 0),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = curve(-1.2, -0.3),
		Size = curve(0.26, 0.2, 0.1),
		Transparency = curve(0, 0.15, 0.9),
		LightInfluence = 0.8,
		EmissionDirection = Enum.NormalId.Top,
	},
	-- Fine spray that hangs in the air for a moment.
	mist = {
		Texture = MIST,
		Lifetime = NumberRange.new(0.5, 1.1),
		Speed = NumberRange.new(2, 6),
		SpreadAngle = Vector2.new(50, 50),
		Acceleration = Vector3.new(0, -5, 0),
		Drag = 3,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
		Size = curve(0.8, 2.2, 3),
		Transparency = curve(0.7, 0.85, 1),
		LightInfluence = 1,
		EmissionDirection = Enum.NormalId.Top,
	},
	-- Rings that run out over the surface.
	rings = {
		Texture = RING,
		Lifetime = NumberRange.new(1.1, 1.7),
		Speed = NumberRange.new(0.01),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Rotation = NumberRange.new(0, 360),
		Size = curve(0.6, 5, 7.5),
		Transparency = curve(0.15, 0.6, 1),
		LightInfluence = 0.9,
		EmissionDirection = Enum.NormalId.Top,
	},
	-- Small points of light that drift off, for what is really special.
	glints = {
		Texture = GLINT,
		Lifetime = NumberRange.new(0.7, 1.8),
		Speed = NumberRange.new(1, 5),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 0.8, 0),
		Drag = 2.5,
		Size = curve(0, 0.28, 0.16, 0),
		Transparency = curve(0, 0.2, 1),
		LightEmission = 1,
		LightInfluence = 0,
	},
}

local function build(kind: string): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter") :: any
	emitter.Enabled = false
	for key, value in KINDS[kind] do
		emitter[key] = value
	end
	return emitter
end

local function scaled(sequence: NumberSequence, factor: number): NumberSequence
	local points = {}
	for i, point in sequence.Keypoints do
		points[i] = NumberSequenceKeypoint.new(point.Time, point.Value * factor)
	end
	return NumberSequence.new(points)
end

local function emit(kind: string, position: Vector3, color: Color3, count: number, scale: number)
	local pool = emitters[kind]
	if not pool then
		pool = { list = {}, next = 0 }
		emitters[kind] = pool
	end
	pool.next = pool.next % POOL + 1
	local entry = pool.list[pool.next]
	if not entry then
		local at = Instance.new("Attachment")
		at.Name = "Effect"
		at.Parent = workspace.Terrain
		local emitter = build(kind)
		emitter.Parent = at
		entry = { at = at, emitter = emitter }
		pool.list[pool.next] = entry
	end
	entry.at.WorldPosition = position
	local emitter, base = entry.emitter, KINDS[kind]
	emitter.Color = ColorSequence.new(color)
	emitter.Size = scaled(base.Size, scale)
	if kind == "drops" then
		-- A bigger splash also goes higher, by about the square of this.
		local reach = math.sqrt(scale)
		emitter.Speed = NumberRange.new(base.Speed.Min * reach, base.Speed.Max * reach)
	end
	emitter:Emit(count)
end

function Effects.splash(position: Vector3, scale: number?)
	if not near(position) then
		return
	end
	local s = scale or 1
	emit("drops", position, FOAM, math.ceil(44 * s), s)
	emit("mist", position + Vector3.new(0, 0.3, 0), FOAM, math.ceil(5 * s), s)
	emit("rings", position + ABOVE_WAVES, FOAM, 2, s)
end

-- Only the rings: something touched the water without breaking it.
function Effects.ripple(position: Vector3, scale: number?)
	if near(position) then
		emit("rings", position + ABOVE_WAVES, FOAM, 1, scale or 0.5)
	end
end

function Effects.sparkle(position: Vector3, color: Color3, count: number?)
	if near(position) then
		emit("glints", position, color, count or 16, 1)
	end
end

-- Shafts of light that stand around `position` for a moment and fade away.
function Effects.beam(position: Vector3, color: Color3, seconds: number)
	if not near(position) then
		return
	end
	local still = GuiService.ReducedMotionEnabled
	local holder = Instance.new("Part")
	holder.Name = "LightShafts"
	holder.Size = Vector3.one
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CFrame = CFrame.new(position)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 18
	light.Brightness = 0
	light.Parent = holder
	local shafts = {}
	for i, offset in { Vector3.zero, Vector3.new(1.3, 0, 0.6), Vector3.new(-1.1, 0, -0.9) } do
		local bottom, top = Instance.new("Attachment"), Instance.new("Attachment")
		bottom.Position = offset
		top.Position = offset * 2.2 + Vector3.new(0, 20 - i * 3, 0)
		bottom.Parent, top.Parent = holder, holder
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = bottom, top
		beam.FaceCamera = true
		beam.Texture = GLOW
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.Width0, beam.Width1 = 3.6 / i, 7 / i
		beam.Color = ColorSequence.new(color)
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Transparency = NumberSequence.new(1)
		beam.Parent = holder
		shafts[i] = beam
	end
	holder.Parent = home()
	local age, connection = 0, nil
	connection = RunService.PreRender:Connect(function(dt)
		age += dt
		if age >= seconds then
			connection:Disconnect()
			holder:Destroy()
			return
		end
		-- Swells quickly, dies out slowly.
		local strength = math.min(age / 0.25, 1) * (1 - age / seconds)
		light.Brightness = 3 * strength
		for i, beam in shafts do
			local breath = if still then 1 else 0.8 + 0.2 * math.sin(age * 3 + i * 2)
			local alpha = strength * breath * 0.55
			beam.Transparency = curve(1, 1 - alpha, 1 - alpha * 0.4, 1)
		end
	end)
end

-- Glow and glints on a fish model; goes away together with the model.
function Effects.mutation(model: Model, mutation: string?)
	local body = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not mutation or not GLOWING[mutation] or not body then
		return
	end
	local color = Mutations.defs[mutation].color
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 12
	light.Brightness = 1.6
	light.Parent = body
	local emitter = build("glints")
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Color = ColorSequence.new(color)
	emitter.Speed = NumberRange.new(0.2, 0.9)
	emitter.Rate = 9
	emitter.Enabled = true
	emitter.Parent = body
end

local COINS = 8
local coins = {}
local flying = 0 -- the number of the latest burst, which owns the coins

local function coinAt(i: number): Part
	local coin = coins[i]
	if not coin then
		coin = Instance.new("Part")
		coin.Name = "Coin"
		coin.Shape = Enum.PartType.Cylinder
		coin.Size = Vector3.new(0.07, 0.42, 0.42)
		coin.Color = Color3.fromRGB(214, 164, 72)
		coin.Material = Enum.Material.Metal
		coin.Reflectance = 0.25
		coin.Anchored = true
		coin.CanCollide = false
		coin.CanQuery = false
		coin.CanTouch = false
		coin.CastShadow = false
		coins[i] = coin
	end
	return coin
end

-- A handful of gold coins tossed up and caught again.
function Effects.coinBurst(position: Vector3)
	if not near(position) then
		return
	end
	emit("glints", position, Color3.fromRGB(255, 214, 130), 8, 0.8)
	if GuiService.ReducedMotionEnabled then
		return
	end
	flying += 1
	local this = flying
	local velocities = {}
	for i = 1, COINS do
		coinAt(i).Parent = home()
		local angle = i / COINS * math.pi * 2
		local out = 2.5 + (i % 3)
		velocities[i] = Vector3.new(math.cos(angle) * out, 11 + (i % 4) * 1.6, math.sin(angle) * out)
	end
	local age, connection = 0, nil
	connection = RunService.PreRender:Connect(function(dt)
		age += dt
		if this ~= flying or age > 0.8 then
			connection:Disconnect()
			if this == flying then
				for _, coin in coins do
					coin.Parent = nil
				end
			end
			return
		end
		for i, coin in coins do
			local at = position + velocities[i] * age + Vector3.new(0, -20 * age * age, 0)
			coin.CFrame = CFrame.new(at) * CFrame.Angles(i, age * 11 + i, age * 6)
		end
	end)
end

function Effects.start()
	local last
	Store.observe("profile", function(profile)
		if not profile then
			return
		end
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if last and profile.coins > last and root then
			Effects.coinBurst(root.Position + Vector3.new(0, 2, 0))
		end
		last = profile.coins
	end)
end

return Effects
