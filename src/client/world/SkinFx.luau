-- What moves on a skin: colours that change, particles around it and the colour of the trail behind a boat.
-- Only on this device and only nearby. Works on every model with the tag "Skinned" (rods, bobbers) and every boat;
-- their attributes "Skin" and "Wake" say what they wear.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local BoatModels = require(Shared.models.BoatModels)
local Finish = require(Shared.models.Finish)
local Paint = require(Shared.models.boats.Paint)
local Skins = require(Shared.config.Skins)

local SkinFx = {}

SkinFx.TAG = "Skinned"
local RANGE = 130
local TICK = 1 / 12 -- slow colours do not need every frame
local TEXTURES = "rbxasset://textures/particles/"
local GLINT, MIST = TEXTURES .. "sparkles_main.dds", TEXTURES .. "smoke_main.dds"

local function curve(...: number): NumberSequence
	local values = { ... }
	local points = {}
	for i, value in values do
		points[i] = NumberSequenceKeypoint.new((i - 1) / (#values - 1), value)
	end
	return NumberSequence.new(points)
end

local rgb = Color3.fromRGB

-- Sizes are for a rod or bobber; a boat gets them bigger and more of them.
local KINDS: { [string]: any } = {
	embers = {
		Texture = GLINT,
		Color = ColorSequence.new(rgb(255, 176, 84), rgb(255, 70, 30)),
		Lifetime = NumberRange.new(0.9, 1.8),
		Speed = NumberRange.new(0.4, 1.4),
		Acceleration = Vector3.new(0, 1.6, 0),
		Size = curve(0.14, 0.1, 0),
		LightEmission = 1,
		LightInfluence = 0,
		Rate = 7,
	},
	goldDust = {
		Texture = GLINT,
		Color = ColorSequence.new(rgb(255, 224, 140), rgb(226, 164, 60)),
		Lifetime = NumberRange.new(1, 2),
		Speed = NumberRange.new(0.1, 0.5),
		Acceleration = Vector3.new(0, -1.2, 0),
		Size = curve(0, 0.13, 0.08, 0),
		LightEmission = 0.9,
		LightInfluence = 0,
		Rate = 8,
	},
	stars = {
		Texture = GLINT,
		Color = ColorSequence.new(rgb(255, 250, 236), rgb(176, 170, 255)),
		Lifetime = NumberRange.new(0.8, 1.6),
		Speed = NumberRange.new(0.05, 0.3),
		Size = curve(0, 0.22, 0),
		LightEmission = 1,
		LightInfluence = 0,
		Rate = 6,
	},
	frost = {
		Texture = GLINT,
		Color = ColorSequence.new(rgb(240, 250, 255)),
		Lifetime = NumberRange.new(1.2, 2.2),
		Speed = NumberRange.new(0.1, 0.5),
		Acceleration = Vector3.new(0.2, -0.9, 0),
		Size = curve(0, 0.11, 0.1, 0),
		LightEmission = 0.5,
		LightInfluence = 0.3,
		Rate = 9,
	},
	bubbles = {
		Texture = GLINT,
		Color = ColorSequence.new(rgb(190, 255, 130), rgb(90, 220, 150)),
		Lifetime = NumberRange.new(0.8, 1.6),
		Speed = NumberRange.new(0.3, 0.9),
		Acceleration = Vector3.new(0, 1.1, 0),
		Size = curve(0.05, 0.14, 0.16, 0),
		LightEmission = 0.8,
		LightInfluence = 0,
		Rate = 6,
	},
	plankton = {
		Texture = GLINT,
		Color = ColorSequence.new(rgb(120, 255, 226), rgb(80, 160, 255)),
		Lifetime = NumberRange.new(1.6, 3),
		Speed = NumberRange.new(0.1, 0.4),
		Size = curve(0, 0.13, 0.13, 0),
		LightEmission = 1,
		LightInfluence = 0,
		Rate = 7,
	},
	mist = {
		Texture = MIST,
		Color = ColorSequence.new(rgb(226, 234, 236)),
		Lifetime = NumberRange.new(1.4, 2.4),
		Speed = NumberRange.new(0.1, 0.3),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-14, 14),
		Size = curve(0.3, 0.7, 1),
		Transparency = curve(1, 0.86, 1),
		LightInfluence = 0.8,
		Rate = 4,
	},
	ink = {
		Texture = MIST,
		Color = ColorSequence.new(rgb(70, 40, 110), rgb(20, 12, 34)),
		Lifetime = NumberRange.new(1, 1.9),
		Speed = NumberRange.new(0.1, 0.4),
		Acceleration = Vector3.new(0, 0.5, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-20, 20),
		Size = curve(0.15, 0.45, 0.7),
		Transparency = curve(0.75, 0.7, 1),
		LightInfluence = 1,
		Rate = 6,
	},
}
SkinFx.KINDS = KINDS

local BOAT = { size = 3, rate = 2.5 }

local function scaled(sequence: NumberSequence, factor: number): NumberSequence
	local points = {}
	for i, point in sequence.Keypoints do
		points[i] = NumberSequenceKeypoint.new(point.Time, point.Value * factor)
	end
	return NumberSequence.new(points)
end

local function emitter(kind: string, parent: Instance, size: number, rate: number): ParticleEmitter
	local made = Instance.new("ParticleEmitter") :: any
	made.Name = "SkinFx"
	made.SpreadAngle = Vector2.new(180, 180)
	for key, value in KINDS[kind] do
		made[key] = value
	end
	made.Size = scaled(made.Size, size)
	made.Rate *= rate
	made.Parent = parent
	return made
end

type Entry = {
	key: string,
	skin: any,
	moving: { any },
	made: { Instance },
	wake: any,
	trails: { any },
}

local entries: { [Model]: Entry } = {}

local function particles(model: Model, kind: string, boat: boolean): { Instance }
	local made: { Instance } = {}
	if boat then
		-- All over the boat, a little above the deck.
		local hull = model.PrimaryPart :: BasePart
		local cloud = emitter(kind, hull, BOAT.size, BOAT.rate) :: any
		cloud.Shape = Enum.ParticleEmitterShape.Box
		cloud.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		table.insert(made, cloud)
	elseif model:FindFirstChild("Blank1") then
		for _, name in { "Blank1", "Blank3" } do
			local blank = model:FindFirstChild(name)
			if blank then
				table.insert(made, emitter(kind, blank, 1.5, 0.9))
			end
		end
	else
		table.insert(made, emitter(kind, model.PrimaryPart :: BasePart, 1.3, 1))
	end
	return made
end

-- The server paints a boat too, but this device may just have moved those colours along.
local function resetBoat(model: Model, skin: any)
	local boatId = model:GetAttribute("BoatId") :: string
	local colors = Paint.colors(boatId, if skin then skin.colors else nil)
	for _, part in model:GetDescendants() do
		local role = part:GetAttribute("role")
		if role and part:IsA("BasePart") then
			part.Color = Finish.shade(colors[role], part:GetAttribute("shade") :: number?)
		elseif part:IsA("PointLight") then
			part.Color = colors.glow
		end
	end
end

local PLAIN = { "Color", "LightEmission", "LightInfluence", "Size", "Transparency" }
-- A bought trail is wider and easier to see than foam.
local WAKE_SIZE, WAKE_CLEAR = curve(2, 4.6, 6.4), curve(0.2, 0.5, 1)

-- The colours of the trail near the boat, far behind it, and of the spray.
local function trailColor(wake: any, spray: boolean, now: number): ColorSequence
	local near = Finish.cycle(wake, "main", now) or wake.colors[1]
	if spray then
		return ColorSequence.new(wake.colors[3], near)
	end
	return ColorSequence.new(near, if wake.cycle then Finish.cycle(wake, "main", now + 1) else wake.colors[2])
end

local function trails(model: Model): { any }
	local list = {}
	for _, point in (model.PrimaryPart :: BasePart):GetChildren() do
		local trail = point.Name == "WakePoint" and point:FindFirstChildOfClass("ParticleEmitter") :: any
		if trail then
			local plain = {}
			for _, key in PLAIN do
				-- Remembered on the emitter itself, so a second skin does not take the first for the plain look.
				if trail:GetAttribute(key) == nil then
					trail:SetAttribute(key, trail[key])
				end
				plain[key] = trail:GetAttribute(key)
			end
			table.insert(list, {
				emitter = trail,
				plain = plain,
				spray = trail.Orientation == Enum.ParticleOrientation.VelocityParallel,
			})
		end
	end
	return list
end

local function dressWake(entry: Entry, now: number)
	local wake = entry.wake
	for _, trail in entry.trails do
		if wake then
			trail.emitter.Color = trailColor(wake, trail.spray, now)
			-- Light adds up with the blue of the sea and would turn every warm colour white, so only a little of it.
			trail.emitter.LightEmission = (wake.emission or 0) * 0.2
			trail.emitter.LightInfluence = 1 - (wake.emission or 0)
			if not trail.spray then
				trail.emitter.Size, trail.emitter.Transparency = WAKE_SIZE, WAKE_CLEAR
			end
		else
			for key, value in trail.plain do
				trail.emitter[key] = value
			end
		end
	end
end

local function drop(model: Model)
	local entry = entries[model]
	if entry then
		entries[model] = nil
		for _, made in entry.made do
			made:Destroy()
		end
	end
end

local function look(model: Model, boat: boolean, now: number)
	local root = model.PrimaryPart
	if not root or (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude > RANGE then
		drop(model)
		return
	end
	local key = tostring(model:GetAttribute("Skin")) .. "/" .. tostring(model:GetAttribute("Wake"))
	local entry = entries[model]
	if not entry or entry.key ~= key then
		local fresh = entry == nil
		drop(model)
		local skin = Skins.defs[model:GetAttribute("Skin") :: any]
		if boat and not fresh then
			resetBoat(model, skin)
		end
		entry = {
			key = key,
			skin = skin,
			moving = Finish.moving(model, skin),
			made = if skin and skin.fx then particles(model, skin.fx, boat) else {},
			wake = if boat then Skins.get("wake", model:GetAttribute("Wake")) else nil,
			trails = if boat then trails(model) else {},
		}
		entries[model] = entry
		dressWake(entry, now)
	end
	Finish.paint(entry.moving, entry.skin, now)
	if entry.wake and entry.wake.cycle then
		dressWake(entry, now)
	end
end

function SkinFx.start()
	local function watch(tag: string, boat: boolean)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model)
			drop(model :: Model)
		end)
		return function(now: number)
			for _, model in CollectionService:GetTagged(tag) do
				if model:IsA("Model") and model:IsDescendantOf(workspace) then
					look(model, boat, now)
				end
			end
		end
	end
	local things, boats = watch(SkinFx.TAG, false), watch(BoatModels.TAG, true)
	local waited = 0
	RunService.Heartbeat:Connect(function(dt)
		waited += dt
		if waited >= TICK then
			waited = 0
			local now = workspace:GetServerTimeNow() -- everybody sees the same colour
			things(now)
			boats(now)
		end
	end)
end

return SkinFx
