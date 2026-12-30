-- Rain around the camera, rings on the water and now and then a soft flash far away.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Store = require(script.Parent.Parent.Store)
local WorldState = require(Shared.WorldState)
local Zones = require(Shared.config.Zones)

local Weather = {}

local RAIN_HEIGHT = 34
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
	drops = sheet("RainDrops", Vector3.new(90, 1, 90))
	emitter(drops, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(190, 215, 245)),
		Size = NumberSequence.new(0.55),
		Squash = NumberSequence.new(2.4),
		Transparency = NumberSequence.new(0.35),
		Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
		EmissionDirection = Enum.NormalId.Bottom,
		Speed = NumberRange.new(60, 70),
		Lifetime = NumberRange.new(0.7),
		Rate = 260,
		LightInfluence = 0.3,
	})
	rings = sheet("RainRings", Vector3.new(70, 0.05, 70))
	emitter(rings, {
		Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(220, 240, 255)),
		Size = NumberSequence.new(0.2, 2.4),
		Transparency = NumberSequence.new(0.35, 1),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(0.01),
		Lifetime = NumberRange.new(0.7, 1),
		Rate = 45,
		LightEmission = 0.3,
	})
end

local function follow()
	local camera = workspace.CurrentCamera
	local position, look = camera.CFrame.Position, camera.CFrame.LookVector
	local ahead = Vector3.new(look.X, 0, look.Z) * 25
	drops.CFrame = CFrame.new(position + ahead + Vector3.new(0, RAIN_HEIGHT, 0))
	local zone = Store.get("zone")
	local surface = if zone and zone.deep then Zones.DEEP_Y else 0
	rings.CFrame = CFrame.new(position.X + ahead.X, surface + 0.15, position.Z + ahead.Z)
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
		follower = RunService.RenderStepped:Connect(follow)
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
