-- Rain around the camera, rings on the water and now and then a soft flash far away.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Store = require(script.Parent.Parent.Store)
local WorldState = require(Shared.WorldState)
local Zones = require(Shared.config.Zones)

local Weather = {}

local RAIN_HEIGHT = 30
local TEXTURES = "rbxasset://textures/particles/"
local FLASH_GAP = 8 -- seconds, never more often than this
local random = Random.new()

local drops: Part, rings: Part
local emitters: { ParticleEmitter } = {}
local raining = false

local function sheet(name: string, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

local function emitter(parent: Part, props: { [string]: any }): ParticleEmitter
	local particles = Instance.new("ParticleEmitter") :: any
	particles.Enabled = false
	particles.Shape = Enum.ParticleEmitterShape.Box
	particles.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	for key, value in props do
		particles[key] = value
	end
	particles.Parent = parent
	table.insert(emitters, particles)
	return particles
end

local function build()
	drops = sheet("RainDrops", Vector3.new(80, 1, 80))
	-- Long thin streaks that slant a little with the wind.
	emitter(drops, {
		Texture = TEXTURES .. "sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(196, 210, 222)),
		Size = NumberSequence.new(0.5),
		Squash = NumberSequence.new(-3),
		Transparency = NumberSequence.new(0.55),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		EmissionDirection = Enum.NormalId.Bottom,
		Speed = NumberRange.new(68, 82),
		Acceleration = Vector3.new(14, -10, 5),
		Lifetime = NumberRange.new(0.6),
		Rate = 750,
		LightInfluence = 0.7,
	})
	-- A veil of rain further off.
	emitter(drops, {
		Texture = TEXTURES .. "smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(170, 184, 196)),
		Size = NumberSequence.new(14, 20),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 0.94),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Rotation = NumberRange.new(0, 360),
		EmissionDirection = Enum.NormalId.Bottom,
		Speed = NumberRange.new(9, 14),
		Acceleration = Vector3.new(3, 0, 1),
		Lifetime = NumberRange.new(2.4, 3),
		Rate = 6,
		LightInfluence = 1,
	})
	rings = sheet("RainRings", Vector3.new(70, 0.05, 70))
	emitter(rings, {
		Texture = TEXTURES .. "explosion01_shockwave_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(214, 226, 232)),
		Size = NumberSequence.new(0.1, 1.3),
		Transparency = NumberSequence.new(0.4, 1),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(0.01),
		Lifetime = NumberRange.new(0.5, 0.9),
		Rate = 130,
		LightInfluence = 0.9,
	})
	-- The little crowns the drops throw up.
	emitter(rings, {
		Texture = TEXTURES .. "sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(226, 236, 240)),
		Size = NumberSequence.new(0.14, 0.05),
		Transparency = NumberSequence.new(0.2, 0.8),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(25, 25),
		Speed = NumberRange.new(4, 8),
		Acceleration = Vector3.new(0, -40, 0),
		Lifetime = NumberRange.new(0.2, 0.35),
		Rate = 120,
		LightInfluence = 0.8,
	})
end

local function follow()
	local camera = workspace.CurrentCamera
	local position, look = camera.CFrame.Position, camera.CFrame.LookVector
	local ahead = Vector3.new(look.X, 0, look.Z) * 25
	drops.CFrame = CFrame.new(position + ahead + Vector3.new(0, RAIN_HEIGHT, 0))
	local zone = Store.get("zone")
	local surface = if zone and zone.deep then Zones.DEEP_Y else 0
	rings.CFrame = CFrame.new(position.X + ahead.X, surface + 0.32, position.Z + ahead.Z)
end

local follower: RBXScriptConnection?

local function setRain(on: boolean)
	if on == raining then
		return
	end
	raining = on
	for _, particles in emitters do
		particles.Enabled = on
	end
	if on then
		follow()
		drops.Parent = workspace.CurrentCamera
		rings.Parent = workspace.CurrentCamera
		follower = follower or RunService.RenderStepped:Connect(follow)
	else
		-- Let the last drops fall before the parts go.
		task.delay(1.2, function()
			if not raining then
				if follower then
					follower:Disconnect()
					follower = nil
				end
				drops.Parent = nil
				rings.Parent = nil
			end
		end)
	end
end

-- Lives in the camera, so it never gets mixed up with the zone look in Lighting.
local function flash()
	if GuiService.ReducedMotionEnabled then
		return
	end
	local effect = Instance.new("ColorCorrectionEffect")
	effect.Name = "RainFlash"
	effect.Parent = workspace.CurrentCamera
	local up = TweenService:Create(effect, TweenInfo.new(0.35, Enum.EasingStyle.Sine), { Brightness = 0.16 })
	up.Completed:Once(function()
		local down =
			TweenService:Create(effect, TweenInfo.new(1.1, Enum.EasingStyle.Sine), { Brightness = 0 })
		down.Completed:Once(function()
			effect:Destroy()
		end)
		down:Play()
	end)
	up:Play()
end

function Weather.start()
	build()
	task.spawn(function()
		local nextFlash = os.clock() + FLASH_GAP
		while true do
			local zone = Store.get("zone")
			setRain(WorldState.read().rain and not (zone and zone.deep))
			if raining and os.clock() >= nextFlash then
				nextFlash = os.clock() + random:NextNumber(FLASH_GAP * 1.5, FLASH_GAP * 4)
				flash()
			end
			task.wait(0.5)
		end
	end)
end

return Weather
