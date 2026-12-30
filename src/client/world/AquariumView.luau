-- Fills the tanks of the aquarium hall with swimming fish, colours them by theme and writes the name signs.
-- Fish only exist on this client, only near the camera, and one loop moves them all on a fixed budget.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.config.Aquarium)
local FishMath = require(Shared.FishMath)
local FishModels = require(Shared.models.FishModels)
local Rarity = require(Shared.config.Rarity)
local Species = require(Shared.config.Species)
local Swim = require(script.Parent.Swim)

local AquariumView = {}

local RANGE = 70
local MAX_FISH = 24
local MOVES_PER_FRAME = 192 -- eight full tanks; a fish is one part, two with a mutation
local REFRESH = 0.25

export type Swimmer = {
	model: Model,
	root: BasePart, -- the rest is welded to it, so only this part has to move
	offset: CFrame,
	frame: CFrame,
	center: Vector3,
	radius: Vector3,
	speed: number,
	phase: number,
	style: Swim.Style,
	length: number,
	layers: { { part: BasePart, size: Vector3 } }?, -- only for jellyfish, which change shape
}

-- Small fish stay visible and a whale still fits: about 2 to 6 studs.
local function displayLength(size: number): number
	return math.min(1.4 * size ^ 0.55, 6.2)
end

local function createFish(entry: any, inside: BasePart, parent: Instance): (Model, CFrame, Vector3)
	local model = FishModels.build(entry.s, entry.m)
	local extents = model:GetExtentsSize()
	local longest = math.max(extents.X, extents.Y, extents.Z)
	local weight = FishMath.weightRatio(entry.s, entry.w or 0)
	local length = displayLength(Species.defs[entry.s].look.size) * (0.9 + 0.15 * weight)
	local scale = math.min(length / longest, inside.Size.Y * 0.55 / extents.Y)
	model:ScaleTo(model:GetScale() * scale)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CastShadow = false
		elseif item:IsA("Light") then
			item:Destroy() -- a hall full of lamps is too much; the skin glows by itself
		end
	end
	-- Models face -Z around the origin; the mesh inside may be turned.
	local offset = (model.PrimaryPart :: BasePart).CFrame
	FishModels.weldForMotion(model)
	model.Parent = parent
	return model, offset, extents * scale
end

function AquariumView.move(swimmer: Swimmer, now: number)
	local style, seed = swimmer.style, swimmer.phase
	local angle = seed + Swim.clock(style, now, seed) * swimmer.speed
	local cos, sin = math.cos(angle), math.sin(angle)
	local radius = swimmer.radius
	local bob = angle * 2 + seed
	local position = swimmer.center + Vector3.new(cos * radius.X, math.sin(bob) * radius.Y, sin * radius.Z)
	local facing = CFrame.new(position)
	if not style.sideways and not style.rest then
		-- Heading is the derivative of the path, with the climb softened so fish do not nose-dive.
		local climb = if style.upright then 0 else math.cos(bob) * radius.Y * 0.8
		local heading = Vector3.new(-sin * radius.X, climb, cos * radius.Z) * math.sign(swimmer.speed)
		facing = CFrame.lookAt(position, position + heading)
	end
	swimmer.root.CFrame = swimmer.frame
		* facing
		* Swim.pose(style, now, seed, swimmer.length)
		* swimmer.offset
	if swimmer.layers then
		local pulse = Swim.pulse(style, now, seed, swimmer.length)
		for _, layer in swimmer.layers do
			layer.part.Size = layer.size * pulse
		end
	end
end

-- Builds the fish of one tank. list is what the server published: { n, s, m, w } per fish.
function AquariumView.stock(inside: BasePart, list: { any }, parent: Instance): { Swimmer }
	local swimmers = {}
	local half = inside.Size / 2
	local count = math.min(#list, MAX_FISH)
	local columns = math.max(1, math.ceil(math.sqrt(count * 1.6)))
	local rows = math.max(1, math.ceil(count / columns))
	for index = 1, count do
		local entry = list[index]
		if type(entry) ~= "table" or not Species.defs[entry.s] then
			continue
		end
		local ok, model, offset, size = pcall(createFish, entry, inside, parent)
		if not ok then
			warn("[Aquarium] could not build", entry.s, model)
			continue
		end
		local random = Random.new(index * 7919 + #entry.s)
		local style = Swim.style(entry.s)
		local length = math.max(size.X, size.Y, size.Z)
		local column, row = (index - 1) % columns, (index - 1) // columns
		local reach = length / 2
		local room = Vector3.new(
			math.max(half.X - reach - 0.2, 0),
			math.max(half.Y - reach * 0.6 - 0.2, 0),
			math.max(half.Z - reach - 0.1, 0)
		)
		-- Every fish gets its own part of the tank and loops around it.
		local cx = ((column + 0.5) / columns * 2 - 1) * room.X * 0.75
		local cy = ((row + 0.5) / rows * 2 - 1) * room.Y * 0.85 + random:NextNumber(-0.4, 0.4)
		cy = math.clamp(cy, -room.Y, room.Y)
		local cz = random:NextNumber(-0.5, 0.5) * room.Z
		local climb = math.min(0.5, room.Y - math.abs(cy))
		if style.ground then
			cy, climb = size.Y * (0.5 + style.lift) - half.Y, 0
		end
		local layers
		if style.pulse then
			layers = {}
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") then
					table.insert(layers, { part = part, size = part.Size })
				end
			end
		end
		local swimmer: Swimmer = {
			model = model,
			root = model.PrimaryPart :: BasePart,
			offset = offset,
			frame = inside.CFrame,
			center = Vector3.new(cx, cy, cz),
			radius = Vector3.new(
				math.min(random:NextNumber(2, 6), room.X - math.abs(cx)),
				climb,
				math.max(math.min(random:NextNumber(0.8, 2.5), room.Z - math.abs(cz)), 0.15)
			),
			speed = random:NextNumber(0.3, 0.65) * style.pace * (if random:NextNumber() < 0.5 then -1 else 1),
			phase = random:NextNumber(0, math.pi * 2),
			style = style,
			length = length,
			layers = layers,
		}
		AquariumView.move(swimmer, os.clock())
		table.insert(swimmers, swimmer)
	end
	return swimmers
end

function AquariumView.paint(tank: Instance, themeId: string)
	local colours = (Config.themes[themeId] or Config.themes.Lagoon).colours
	for _, item in tank:GetDescendants() do
		local role = item:GetAttribute("Role")
		local color = role and colours[role]
		if color and item:IsA("BasePart") then
			item.Color = color
			local light = item:FindFirstChildOfClass("SpotLight")
			if light then
				light.Color = color
			end
		end
	end
end

function AquariumView.sign(tank: Instance, owner: string, rarest: string, rank: string)
	local face = tank:FindFirstChild("SignFace")
	local gui = face and face:FindFirstChild("Gui")
	local title = gui and gui:FindFirstChild("Title") :: TextLabel?
	local sub = gui and gui:FindFirstChild("Sub") :: TextLabel?
	if not title or not sub then
		return
	end
	local text, color = "Waiting for a fisher", Color3.fromRGB(150, 230, 255)
	if owner ~= "" then
		text = if rarest ~= "" then "Rarest: " .. rarest else "No fish yet"
		for _, def in Rarity.defs do
			if def.name == rank then
				color = def.color
			end
		end
	end
	title.Text = if owner ~= "" then owner .. "'s Aquarium" else "Free Tank"
	sub.Text, sub.TextColor3 = text, color
end

function AquariumView.start()
	local data = ReplicatedStorage:WaitForChild("Aquariums", 30)
	if not data then
		return
	end
	local holder = Instance.new("Folder")
	holder.Name = "AquariumFish"
	holder.Parent = workspace
	local tanks = {} -- [tank model] = { theme, fish, swimmers, folder }
	local moving: { Swimmer } = {}

	local function empty(state)
		if state.folder then
			state.folder:Destroy()
		end
		state.folder, state.swimmers, state.fish = nil, {}, nil
	end

	local function refresh()
		local camera = workspace.CurrentCamera
		local seen = {}
		local built = false -- one tank per refresh, so walking up to the hall never hitches
		moving = {}
		for _, tank in CollectionService:GetTagged("AquariumTank") do
			local inside = tank:FindFirstChild("Inside")
			local info = data:FindFirstChild("Tank" .. tostring(tank:GetAttribute("Index")))
			if not inside or not info or not tank:IsDescendantOf(workspace) then
				continue
			end
			seen[tank] = true
			local state = tanks[tank]
			if not state then
				state = { swimmers = {} }
				tanks[tank] = state
			end
			AquariumView.sign(
				tank,
				info:GetAttribute("Owner"),
				info:GetAttribute("Rarest"),
				info:GetAttribute("Rank")
			)
			local theme = info:GetAttribute("Theme")
			if state.theme ~= theme then
				state.theme = theme
				AquariumView.paint(tank, theme)
			end
			if camera and (camera.CFrame.Position - inside.Position).Magnitude <= RANGE then
				local fish = info:GetAttribute("Fish")
				if state.fish ~= fish and not built then
					built = true
					empty(state)
					state.fish = fish
					local ok, list = pcall(HttpService.JSONDecode, HttpService, fish)
					if ok and type(list) == "table" then
						local folder = Instance.new("Folder")
						folder.Name = tank.Name
						folder.Parent = holder
						state.folder = folder
						state.swimmers = AquariumView.stock(inside, list, folder)
					end
				end
				for _, swimmer in state.swimmers do
					table.insert(moving, swimmer)
				end
			elseif state.folder then
				empty(state)
			end
		end
		for tank, state in tanks do
			if not seen[tank] then
				empty(state)
				tanks[tank] = nil
			end
		end
	end

	local nextFish, pause = 0, 0
	RunService.PreRender:Connect(function(delta)
		pause -= delta
		if pause <= 0 then
			pause = REFRESH
			refresh()
		end
		local now = os.clock()
		for _ = 1, math.min(#moving, MOVES_PER_FRAME) do
			nextFish = nextFish % #moving + 1
			AquariumView.move(moving[nextFish], now)
		end
	end)
end

return AquariumView
