-- What a server event looks like: fish passing by, a huge shadow or glowing water, only where the player is.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Effects = require(script.Parent.Effects)
local Store = require(script.Parent.Parent.Store)
local WorldState = require(Shared.WorldState)
local Zones = require(Shared.config.Zones)

local EventView = {}

local FOLLOW_DISTANCE = 120 -- scenery moves along once the player is this far from it
local random = Random.new()

local function creature(parent: Instance, name: string, length: number, color: Color3?): MeshPart
	local new = Shared.assets.Scenery[name]:Clone() :: MeshPart
	new.Size *= length / new.Size.Z
	if color then
		-- Only a dark shape: its own skin would give away too much.
		new.TextureID = ""
		new.Material = Enum.Material.Slate
		new.Color = color
	end
	new.CastShadow = false
	new.Parent = parent
	return new
end

-- Each builder gets a folder and the water point to play around, and may return a per-frame function.
local builders = {}

-- Schools of tuna on their way through, that now and then arc clear of the water.
function builders.Migration(folder: Folder, anchor: Vector3)
	local parts, fish = {}, {}
	for school = 0, 2 do
		local heading = CFrame.Angles(0, school * 2.2 + random:NextNumber(), 0)
		for i = 0, 5 do
			table.insert(parts, creature(folder, "Tuna", random:NextNumber(6, 8.5)))
			table.insert(fish, {
				heading = heading,
				side = (school - 1) * 16 + (i % 3 - 1) * 4.5 + random:NextNumber(-1, 1),
				along = i * 5.5 + school * 30,
				phase = school * 2 + i * 0.35 + random:NextNumber(0, 0.3), -- a school leaps together
				above = false,
			})
		end
	end
	local frames = table.create(#parts)
	return function(now: number)
		for index, one in fish do
			local forward = (now * 13 + one.along) % 120 - 60
			local swing = math.sin(now * 9 + one.phase)
			-- Mostly under water; the top of the wave is a leap.
			local wave = now * 1.1 + one.phase
			local lift = math.max(0, math.sin(wave)) ^ 4
			local pitch = if lift > 0.02 then math.cos(wave) * 0.7 else 0
			local height = -2 + lift * 6
			frames[index] = CFrame.new(anchor)
				* one.heading
				* CFrame.new(one.side, height, -forward)
				* CFrame.Angles(pitch, swing * 0.09, 0)
			local above = height > 0
			if above ~= one.above then
				one.above = above
				Effects.splash(
					frames[index].Position * Vector3.new(1, 0, 1) + Vector3.new(0, anchor.Y, 0),
					1.1
				)
			end
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Something enormous circles just below the surface, and now and then its back comes up.
function builders.GiantShadow(folder: Folder, anchor: Vector3)
	local body = creature(folder, "Leviathan", 60, Color3.fromRGB(30, 36, 42))
	local depth = body.Size.Y / 2
	local nextWash = 0
	return function(now: number)
		local angle = now * 0.14
		local radius = 38 + math.sin(now * 0.11) * 8
		local rise = math.sin(now * 0.35) * 5.5
		body.CFrame = CFrame.new(
			anchor + Vector3.new(math.cos(angle) * radius, rise - depth, math.sin(angle) * radius)
		) * CFrame.Angles(0, -angle + math.pi + math.sin(now * 0.9) * 0.07, math.sin(now * 0.4) * 0.1)
		if rise > 0.8 and now >= nextWash then
			nextWash = now + 0.35
			local along = body.CFrame.LookVector * random:NextNumber(-14, 14)
			local side = body.CFrame.RightVector * random:NextNumber(-4, 4)
			Effects.splash(Vector3.new(body.Position.X, anchor.Y, body.Position.Z) + along + side, 1.6)
		end
	end
end

-- Plankton that lights up where the water moves.
function builders.GlowTide(folder: Folder, anchor: Vector3)
	local sheet = Instance.new("Part")
	sheet.Size = Vector3.new(120, 0.05, 120)
	sheet.CFrame = CFrame.new(anchor + Vector3.new(0, 0.32, 0))
	sheet.Transparency = 1
	sheet.Anchored = true
	sheet.CanCollide, sheet.CanQuery, sheet.CanTouch = false, false, false
	local function glow(props: { [string]: any })
		local emitter = Instance.new("ParticleEmitter") :: any
		emitter.Shape = Enum.ParticleEmitterShape.Box
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		emitter.LightEmission = 1
		emitter.LightInfluence = 0
		emitter.EmissionDirection = Enum.NormalId.Top
		for key, value in props do
			emitter[key] = value
		end
		emitter.Parent = sheet
	end
	local function breathe(peak: number): NumberSequence
		return NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.45, peak),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
	glow({
		Texture = "rbxasset://textures/particles/forcefield_glow_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(40, 190, 210), Color3.fromRGB(40, 90, 220)),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Speed = NumberRange.new(0.01),
		Size = NumberSequence.new(5, 13),
		Transparency = breathe(0.72),
		Lifetime = NumberRange.new(4, 7),
		Rate = 14,
	})
	glow({
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(150, 245, 255)),
		Speed = NumberRange.new(0.05, 0.4),
		Size = NumberSequence.new(0.18),
		Transparency = breathe(0.1),
		Lifetime = NumberRange.new(1.5, 4),
		Rate = 90,
	})
	for i = 1, 4 do
		local at = Instance.new("Attachment")
		at.Position = Vector3.new(math.cos(i * 1.6) * 26, -2, math.sin(i * 1.6) * 26)
		at.Parent = sheet
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(60, 190, 230)
		light.Range = 34
		light.Brightness = 1.2
		light.Parent = at
	end
	sheet.Parent = folder
	return nil
end

local shown -- { key, folder, anchor, connection }

local function clear()
	if shown then
		if shown.connection then
			shown.connection:Disconnect()
		end
		shown.folder:Destroy()
		shown = nil
	end
end

local function show(key: string, eventId: string, anchor: Vector3)
	clear()
	local folder = Instance.new("Folder")
	folder.Name = "EventScenery"
	folder.Parent = workspace.CurrentCamera
	local scenery = { key = key, folder = folder, anchor = anchor, connection = nil :: RBXScriptConnection? }
	shown = scenery
	local animate = builders[eventId](folder, anchor)
	if animate then
		animate(os.clock())
		scenery.connection = RunService.RenderStepped:Connect(function()
			animate(os.clock())
		end)
	end
end

-- On the water next to the player. The open sea lies along x = 0, clear of fixed scenery.
local function anchorFor(zone): Vector3
	local position = workspace.CurrentCamera.CFrame.Position
	if zone.deep then
		local deep = Zones.deepCenter(zone.id)
		return Vector3.new(deep.X, deep.Y, deep.Z)
	end
	local center = Zones.center(zone.id)
	local half = Zones.SPACING / 2 - 60
	return Vector3.new(
		math.clamp(position.X, -60, 60),
		0,
		math.clamp(position.Z, center.Z - half, center.Z + half)
	)
end

local function update()
	local state = WorldState.read()
	local zone = Store.get("zone")
	local active = state.eventId
		and builders[state.eventId]
		and zone
		and zone.id == state.eventZone
		and state.eventEndsAt > workspace:GetServerTimeNow()
	if not active then
		clear()
		return
	end
	local key = `{state.eventId}:{state.eventEndsAt}:{zone.deep}`
	local anchor = anchorFor(zone)
	if not shown or shown.key ~= key or (shown.anchor - anchor).Magnitude > FOLLOW_DISTANCE then
		show(key, state.eventId :: string, anchor)
	end
end

function EventView.start()
	task.spawn(function()
		while true do
			local ok, err = pcall(update)
			if not ok then
				warn("[EventView]", err)
			end
			task.wait(0.5)
		end
	end)
end

return EventView
