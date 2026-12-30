-- Builds a fish model from its look in config/Species. Models face -Z and are about look.size studs long.
local Shared = script.Parent.Parent
local Mutations = require(Shared.config.Mutations)
local Species = require(Shared.config.Species)

local FishModels = {}

function FishModels.build(speciesId: string, mutation: string?): Model
	local look = Species.defs[speciesId].look
	local model = Instance.new("Model")
	model.Name = speciesId
	local body = Instance.new("Part")
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.one * look.size * 0.6
	body.Color = if mutation then Mutations.defs[mutation].color else look.color
	body.Anchored = true
	body.CanCollide = false
	body.Parent = model
	model.PrimaryPart = body
	return model
end

return FishModels
