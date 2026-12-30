-- A fish as a 3D picture inside the interface. FishIcon.new({ Size =, Position =, Parent = }, "MintFin", options)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FishModels = require(Shared.models.FishModels)
local Species = require(Shared.config.Species)
local Kit = require(script.Parent.Kit)

local FishIcon = {}

local FOV = 30

-- Camera yaw and pitch in degrees. -90 is the fish's side with the nose to the left, -180 is head on.
local VIEWS = {
	fish = { -112, -8 },
	flat = { -105, -6 },
	eel = { -108, -10 },
	puffer = { -148, -8 },
	jelly = { -165, -8 },
	seahorse = { -112, -6 },
	turtle = { -125, -20 },
	star = { -168, -4 },
	crab = { -162, -16 },
	ray = { -125, -50 },
	squid = { -162, -6 },
	shark = { -110, -8 },
	serpent = { -103, -8 },
	angler = { -120, -6 },
	whale = { -115, -10 },
}

-- shapes that are not all built the same way
local SPECIES_VIEWS = {
	HammerNight = { -142, -16 },
	TanglePrawn = { -105, -8 },
	PrismShrimp = { -105, -8 },
	LampSnail = { -125, -8 },
	SandSkipper = { -125, -12 },
	-- curled up, so seen from above
	RainRibbon = { -125, -48 },
	GlassEel = { -125, -48 },
}

-- Rotation from the fish to the camera that pictures it.
function FishIcon.view(speciesId: string, turn: number?): CFrame
	local view = SPECIES_VIEWS[speciesId] or VIEWS[Species.defs[speciesId].look.shape]
	return CFrame.Angles(0, math.rad(view[1] + (turn or 0)), 0) * CFrame.Angles(math.rad(view[2]), 0, 0)
end

-- Camera distance at which the fish fits in a square picture. A mesh never fills the corners of its box, so those
-- count for less than the middle of each side.
local CORNER = 0.8

local function fit(model: Model, rotation: CFrame): number
	local slope = math.tan(math.rad(FOV / 2))
	local distance = 0
	local body = model.PrimaryPart :: BasePart
	local half = body.Size / 2
	for _, x in { -1, 0, 1 } do
		for _, y in { -1, 0, 1 } do
			for _, z in { -1, 0, 1 } do
				local reach = if math.abs(x) + math.abs(y) + math.abs(z) > 1 then CORNER else 1
				local at = rotation:PointToObjectSpace(body.CFrame * (half * Vector3.new(x, y, z) * reach))
				distance = math.max(distance, at.Z + math.max(math.abs(at.X), math.abs(at.Y)) / slope)
			end
		end
	end
	return distance * 1.04
end

-- options: mutation = "Golden", silhouette = true (undiscovered), spin = true (slow turn, use for one icon at a time)
function FishIcon.new(props: { [string]: any }, speciesId: string, options: { [string]: any }?): ViewportFrame
	local opts = options or {}
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		-- A cool room with one warm lamp from above: enough shadow to show the shape on dark glass.
		Ambient = Color3.fromRGB(122, 134, 154),
		LightColor = Color3.fromRGB(255, 240, 214),
		LightDirection = Vector3.new(-0.5, -1, -0.7),
	}
	for key, value in props do
		base[key] = value
	end
	local frame = Kit.make("ViewportFrame", base)
	local model = FishModels.build(speciesId, if opts.silhouette then nil else opts.mutation, true)
	if opts.silhouette then
		local body = model.PrimaryPart
		if body and body:IsA("MeshPart") then
			body.TextureID = ""
			body.Material = Enum.Material.SmoothPlastic
			body.Color = Color3.fromRGB(58, 74, 92)
		end
		frame.Ambient = Color3.new(1, 1, 1)
		frame.LightColor = Color3.new(0, 0, 0)
	end
	model.Parent = frame
	local camera = Kit.make("Camera", { FieldOfView = FOV, Parent = frame })
	frame.CurrentCamera = camera
	local distance = 0
	for turn = 0, if opts.spin then 330 else 0, 30 do
		distance = math.max(distance, fit(model, FishIcon.view(speciesId, turn)))
	end
	local function look(turn: number)
		camera.CFrame = FishIcon.view(speciesId, turn) * CFrame.new(0, 0, distance)
	end
	look(0)
	if opts.spin then
		task.spawn(function()
			local turn = 0
			while frame.Parent do
				turn += task.wait() * 32
				look(turn)
			end
		end)
	end
	return frame
end

return FishIcon
