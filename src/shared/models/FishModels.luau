-- Fish are textured meshes from assets/Fish, one MeshPart per species. Models face -Z, their middle is the origin
-- and the longest side is look.size studs. Mutations are dressed in fish/Mutate.
local Shared = script.Parent.Parent
local Species = require(Shared.config.Species)
local Mutate = require(script.Parent.fish.Mutate)

local FishModels = {}

-- Never yields and never errors: a species without a mesh becomes an invisible part and a warning.
local function template(speciesId: string): MeshPart?
	local assets = Shared:FindFirstChild("assets")
	local library = assets and assets:FindFirstChild("Fish")
	return library and library:FindFirstChild(speciesId) :: MeshPart?
end

-- picture = true for ViewportFrames, which draw no SurfaceAppearance and no lights.
function FishModels.build(speciesId: string, mutation: string?, picture: boolean?): Model
	local look = Species.defs[speciesId].look
	local model = Instance.new("Model")
	model.Name = speciesId
	local source = template(speciesId)
	local body: BasePart
	if source then
		body = source:Clone()
		local size = body.Size
		body.Size = size * (look.size / math.max(size.X, size.Y, size.Z))
	else
		warn("[FishModels] no mesh for", speciesId)
		body = Instance.new("Part")
		body.Size = Vector3.one * look.size
		body.Transparency = 1
	end
	body.Name = "Body"
	body.Anchored = true
	body.CanCollide = false
	body.CanTouch = false
	body.CanQuery = false
	body:PivotTo(CFrame.identity)
	body.Parent = model
	model.PrimaryPart = body
	if source then
		Mutate.apply(model, body :: MeshPart, look, mutation, picture == true)
	end
	return model
end

-- Welds the layers of a mutation to the body, so a fish can be moved by that one anchored part.
function FishModels.weldForMotion(model: Model)
	local root = model.PrimaryPart :: BasePart
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part ~= root and not part:FindFirstChildOfClass("Weld") then
			local weld = Instance.new("Weld")
			weld.Part0 = root
			weld.Part1 = part
			weld.C0 = root.CFrame:ToObjectSpace(part.CFrame)
			weld.Parent = part
			part.Anchored = false
		end
	end
end

-- Meshes are one piece. Kept for callers that wag a loose tail when there is one.
function FishModels.tail(model: Model): BasePart?
	return model:FindFirstChild("Tail") :: BasePart?
end

return FishModels
