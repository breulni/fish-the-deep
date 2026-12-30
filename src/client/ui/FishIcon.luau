-- A fish as a 3D picture inside the interface. FishIcon.new({ Size =, Position =, Parent = }, "MintFin", options)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FishModels = require(Shared.models.FishModels)
local Kit = require(script.Parent.Kit)

local FishIcon = {}

-- options: mutation = "Golden", silhouette = true (undiscovered), spin = true (slow turn, use for one icon at a time)
function FishIcon.new(props: { [string]: any }, speciesId: string, options: { [string]: any }?): ViewportFrame
	local opts = options or {}
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(190, 200, 220),
		LightColor = Color3.fromRGB(255, 250, 235),
		LightDirection = Vector3.new(-0.5, -1, -0.7),
	}
	for key, value in props do
		base[key] = value
	end
	local frame = Kit.make("ViewportFrame", base)
	local model = FishModels.build(speciesId, opts.mutation)
	if opts.silhouette then
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Color = Color3.fromRGB(10, 22, 48)
				part.Material = Enum.Material.SmoothPlastic
				part.Transparency = math.min(part.Transparency, 0)
			elseif part:IsA("ParticleEmitter") or part:IsA("Light") then
				part:Destroy()
			end
		end
		frame.Ambient = Color3.new(1, 1, 1)
		frame.LightColor = Color3.new(0, 0, 0)
	end
	model.Parent = frame
	local box, size = model:GetBoundingBox()
	local camera = Kit.make("Camera", { FieldOfView = 30, Parent = frame })
	frame.CurrentCamera = camera
	-- Fish models look towards -Z; the picture shows their side, turned a little towards the viewer.
	local distance = math.max(size.Z, size.Y * 1.25, size.X) / 2 / math.tan(math.rad(15)) * 1.12 + size.X / 2
	local function look(angle: number)
		camera.CFrame = CFrame.new(box.Position)
			* CFrame.Angles(0, math.rad(angle), 0)
			* CFrame.Angles(math.rad(-12), 0, 0)
			* CFrame.new(0, 0, distance)
	end
	look(-62)
	if opts.spin then
		task.spawn(function()
			local angle = -62
			while frame.Parent do
				angle += task.wait() * 32
				look(angle)
			end
		end)
	end
	return frame
end

return FishIcon
