-- Builds a fish model from its look in config/Species. Models face -Z and are about look.size studs long.
-- Each shape lives in fish/<shape>.luau and draws in "unit space": a fish of length 1 around the origin.
local Shared = script.Parent.Parent
local Species = require(Shared.config.Species)
local Brush = require(script.Parent.fish.Brush)
local Mutate = require(script.Parent.fish.Mutate)

local FishModels = {}

function FishModels.build(speciesId: string, mutation: string?): Model
	local def = Species.defs[speciesId]
	local brush = Brush.new(speciesId, def.look)
	require(script.Parent.fish[def.look.shape])(brush)
	if mutation then
		Mutate.apply(brush, mutation)
	end
	return brush.finish()
end

-- Welds everything to the PrimaryPart so a fish can be moved by that one anchored part.
-- Tail pieces hang on the "Tail" part, so turning the tail's Weld moves the whole tail.
function FishModels.weldForMotion(model: Model)
	local root = model.PrimaryPart :: BasePart
	local tail = FishModels.tail(model)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part ~= root and not part:FindFirstChildOfClass("Weld") then
			local base = if tail and part ~= tail and part:GetAttribute("OnTail") then tail else root
			local weld = Instance.new("Weld")
			weld.Part0 = base
			weld.Part1 = part
			weld.C0 = base.CFrame:ToObjectSpace(part.CFrame)
			weld.Parent = part
			part.Anchored = false
		end
	end
end

function FishModels.tail(model: Model): BasePart?
	return model:FindFirstChild("Tail") :: BasePart?
end

return FishModels
