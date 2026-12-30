-- Small particle and light effects, built once and reused.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Mutations = require(Shared.config.Mutations)
local Store = require(script.Parent.Parent.Store)

local Effects = {}

local VIEW_RANGE = 150
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local DROP = "rbxasset://textures/particles/smoke_main.dds"
local GLOWING = { Golden = true, Crystal = true, Abyssal = true }

local folder: Folder
local emitters = {} -- kind -> { list, next }
local rings = {}
local nextRing = 0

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

local function sequence(from: number, to: number): NumberSequence
	return NumberSequence.new(from, to)
end

local KINDS = {
	water = function(e: ParticleEmitter)
		e.Texture = DROP
		e.Lifetime = NumberRange.new(0.35, 0.7)
		e.Speed = NumberRange.new(7, 14)
		e.SpreadAngle = Vector2.new(38, 38)
		e.Acceleration = Vector3.new(0, -38, 0)
		e.Size = sequence(0.55, 0.15)
		e.Transparency = sequence(0.15, 1)
		e.LightInfluence = 0.4
		e.EmissionDirection = Enum.NormalId.Top
	end,
	sparkle = function(e: ParticleEmitter)
		e.Texture = SPARKLE
		e.Lifetime = NumberRange.new(0.5, 1.1)
		e.Speed = NumberRange.new(3, 8)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Drag = 2
		e.Size = sequence(0.7, 0)
		e.LightEmission = 1
		e.LightInfluence = 0
	end,
}

local function emit(kind: string, position: Vector3, color: Color3, count: number, scale: number?)
	local pool = emitters[kind]
	if not pool then
		pool = { list = {}, next = 0 }
		emitters[kind] = pool
	end
	pool.next = pool.next % 4 + 1
	local entry = pool.list[pool.next]
	if not entry then
		local at = Instance.new("Attachment")
		at.Name = "Effect"
		at.Parent = workspace.Terrain
		local emitter = Instance.new("ParticleEmitter")
		emitter.Enabled = false
		emitter.Rate = 0
		KINDS[kind](emitter)
		emitter.Parent = at
		entry = { at = at, emitter = emitter, size = emitter.Size }
		pool.list[pool.next] = entry
	end
	entry.at.WorldPosition = position
	entry.emitter.Color = ColorSequence.new(color)
	local factor = scale or 1
	entry.emitter.Size =
		sequence(entry.size.Keypoints[1].Value * factor, entry.size.Keypoints[2].Value * factor)
	entry.emitter:Emit(count)
end

-- A flat ring that spreads over the water.
local function ripple(position: Vector3, size: number)
	nextRing = nextRing % 6 + 1
	local ring = rings[nextRing]
	if not ring then
		ring = Instance.new("Part")
		ring.Name = "Ripple"
		ring.Shape = Enum.PartType.Cylinder
		ring.Material = Enum.Material.Neon
		ring.Color = Color3.fromRGB(215, 245, 255)
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.Parent = home()
		rings[nextRing] = ring
	end
	ring.CFrame = CFrame.new(position + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Size = Vector3.new(0.05, 0.6, 0.6)
	ring.Transparency = 0.55
	TweenService:Create(ring, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {
		Size = Vector3.new(0.05, size, size),
		Transparency = 1,
	}):Play()
end

function Effects.splash(position: Vector3, scale: number?)
	if not near(position) then
		return
	end
	local s = scale or 1
	emit("water", position, Color3.fromRGB(220, 245, 255), math.ceil(18 * s), s)
	ripple(position, 6 * s)
end

function Effects.sparkle(position: Vector3, color: Color3, count: number?)
	if near(position) then
		emit("sparkle", position, color, count or 16)
	end
end

-- A column of light from `position` upwards that fades away.
function Effects.beam(position: Vector3, color: Color3, seconds: number)
	if not near(position) then
		return
	end
	local pillar = Instance.new("Part")
	pillar.Name = "LightBeam"
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Material = Enum.Material.Neon
	pillar.Color = color
	pillar.Size = Vector3.new(30, 2.4, 2.4)
	pillar.CFrame = CFrame.new(position + Vector3.new(0, 13, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	pillar.Transparency = 0.65
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanQuery = false
	pillar.CanTouch = false
	pillar.CastShadow = false
	pillar.Parent = home()
	local goal = { Transparency = 1 }
	if not GuiService.ReducedMotionEnabled then
		goal.Size = Vector3.new(30, 0.6, 0.6)
	end
	TweenService:Create(pillar, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), goal)
		:Play()
	task.delay(seconds, pillar.Destroy, pillar)
end

-- Glow and twinkle on a fish model; goes away together with the model.
function Effects.mutation(model: Model, mutation: string?)
	local body = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not mutation or not GLOWING[mutation] or not body then
		return
	end
	local color = Mutations.defs[mutation].color
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 12
	light.Brightness = 2
	light.Parent = body
	local emitter = Instance.new("ParticleEmitter")
	KINDS.sparkle(emitter)
	emitter.Color = ColorSequence.new(color)
	emitter.Speed = NumberRange.new(0.5, 2)
	emitter.Rate = 14
	emitter.Parent = body
end

local COINS = 10
local coins = {}
local flying = 0 -- the number of the latest burst, which owns the coins

function Effects.coinBurst(position: Vector3)
	if not near(position) then
		return
	end
	emit("sparkle", position, Color3.fromRGB(255, 205, 60), 20)
	if GuiService.ReducedMotionEnabled then
		return
	end
	flying += 1
	local this = flying
	local velocities = {}
	for i = 1, COINS do
		local coin = coins[i]
		if not coin then
			coin = Instance.new("Part")
			coin.Name = "Coin"
			coin.Shape = Enum.PartType.Cylinder
			coin.Size = Vector3.new(0.14, 0.75, 0.75)
			coin.Color = Color3.fromRGB(255, 196, 46)
			coin.Material = Enum.Material.Neon
			coin.Anchored = true
			coin.CanCollide = false
			coin.CanQuery = false
			coin.CanTouch = false
			coin.CastShadow = false
			coins[i] = coin
		end
		coin.Parent = home()
		local angle = i / COINS * math.pi * 2
		velocities[i] = Vector3.new(math.cos(angle) * 6, 14 + (i % 3) * 3, math.sin(angle) * 6)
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
			local at = position + velocities[i] * age + Vector3.new(0, -22 * age * age, 0)
			coin.CFrame = CFrame.new(at) * CFrame.Angles(0, age * 12 + i, age * 5)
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
