-- What a server event looks like: fish passing by, a huge shadow or glowing water, only where the player is.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Store = require(script.Parent.Parent.Store)
local WorldState = require(Shared.WorldState)
local Zones = require(Shared.config.Zones)

local EventView = {}

local FOLLOW_DISTANCE = 120 -- scenery moves along once the player is this far from it
local random = Random.new()

local function part(parent: Instance, size: Vector3, color: Color3, transparency: number): Part
	local new = Instance.new("Part")
	new.Size = size
	new.Color = color
	new.Transparency = transparency
	new.Material = Enum.Material.SmoothPlastic
	new.Anchored = true
	new.CanCollide = false
	new.CanQuery = false
	new.CanTouch = false
	new.CastShadow = false
	new.Parent = parent
	return new
end

local function ellipsoid(parent: Instance, size: Vector3, color: Color3, transparency: number): Part
	local new = part(parent, size, color, transparency)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = new
	return new
end

-- Each builder gets a folder and the water point to play around, and may return a per-frame function.
local builders = {}

function builders.Migration(folder: Folder, anchor: Vector3)
	local color = Color3.fromRGB(14, 40, 62)
	local parts, fish = {}, {}
	for school = 0, 2 do
		local heading = CFrame.Angles(0, school * 2.2 + random:NextNumber(), 0)
		for i = 0, 5 do
			local body = ellipsoid(folder, Vector3.new(0.9, 0.7, 3.2), color, 0.15)
			local tail = ellipsoid(folder, Vector3.new(0.25, 0.6, 1.3), color, 0.15)
			table.insert(parts, body)
			table.insert(parts, tail)
			table.insert(fish, {
				heading = heading,
				side = (school - 1) * 16 + (i % 3 - 1) * 3 + random:NextNumber(-1, 1),
				along = i * 2.6 + school * 30,
				phase = random:NextNumber(0, 6),
			})
		end
	end
	local frames = table.create(#parts)
	return function(now: number)
		for index, one in fish do
			local forward = (now * 11 + one.along) % 110 - 55
			local wiggle = math.sin(now * 7 + one.phase)
			local cf = CFrame.new(anchor - Vector3.new(0, 1.4, 0))
				* one.heading
				* CFrame.new(one.side + wiggle * 0.25, 0, -forward)
			frames[index * 2 - 1] = cf
			frames[index * 2] = cf
				* CFrame.new(0, 0, 1.6)
				* CFrame.Angles(0, wiggle * 0.5, 0)
				* CFrame.new(0, 0, 0.5)
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function builders.GiantShadow(folder: Folder, anchor: Vector3)
	local color = Color3.fromRGB(4, 10, 24)
	local shapes = {
		{ Vector3.new(14, 2.4, 38), CFrame.new(0, 0, 0) },
		{ Vector3.new(10, 1.6, 20), CFrame.new(0, 0, 22) },
		{ Vector3.new(16, 0.8, 6), CFrame.new(0, 0, 33) },
		{ Vector3.new(15, 0.8, 5), CFrame.new(-10, 0, -3) * CFrame.Angles(0, 0.55, 0) },
		{ Vector3.new(15, 0.8, 5), CFrame.new(10, 0, -3) * CFrame.Angles(0, -0.55, 0) },
	}
	local parts, frames = {}, table.create(#shapes)
	for index, shape in shapes do
		parts[index] = ellipsoid(folder, shape[1], color, 0.1)
	end
	return function(now: number)
		local angle = now * 0.16
		local radius = 40
		local head = CFrame.new(
			anchor + Vector3.new(math.cos(angle) * radius, -3.2, math.sin(angle) * radius)
		) * CFrame.Angles(0, -angle + math.pi, 0)
		for index, shape in shapes do
			-- The tail sways more than the body.
			local sway = if index == 2 or index == 3
				then math.sin(now * 1.4 - index) * (index - 1) * 1.3
				else 0
			frames[index] = head * CFrame.new(sway, 0, 0) * shape[2]
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function builders.GlowTide(folder: Folder, anchor: Vector3)
	local colors = {
		Color3.fromRGB(70, 255, 225),
		Color3.fromRGB(90, 170, 255),
		Color3.fromRGB(170, 130, 255),
	}
	for i = 1, 36 do
		local angle, distance = random:NextNumber(0, math.pi * 2), 6 + 54 * math.sqrt(random:NextNumber())
		local width = random:NextNumber(1.5, 6)
		local patch = part(folder, Vector3.new(0.05, width, width), colors[i % #colors + 1], 0.55)
		patch.Shape = Enum.PartType.Cylinder
		patch.Material = Enum.Material.Neon
		patch.CFrame = CFrame.new(
			anchor + Vector3.new(math.cos(angle) * distance, 0.12, math.sin(angle) * distance)
		) * CFrame.Angles(0, 0, math.pi / 2)
		local seconds = random:NextNumber(1.2, 2.8)
		local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		local tween = TweenService:Create(patch, info, {
			Transparency = 0.92,
			Size = Vector3.new(0.05, width * 1.5, width * 1.5),
		})
		tween:Play()
		patch.Destroying:Once(function()
			tween:Cancel()
		end)
	end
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
	local animate = builders[eventId](folder, anchor)
	local connection
	if animate then
		animate(os.clock())
		connection = RunService.RenderStepped:Connect(function()
			animate(os.clock())
		end)
	end
	shown = { key = key, folder = folder, anchor = anchor, connection = connection }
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
