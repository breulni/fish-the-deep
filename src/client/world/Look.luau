-- Applies one ambience Look (see config/ambience) to Lighting and the water. Used by Ambience and by Studio previews.
local Lighting = game:GetService("Lighting")

local Look = {}

local function effect(class: string): any
	local found = Lighting:FindFirstChildOfClass(class)
	if not found then
		found = Instance.new(class)
		found.Parent = Lighting
	end
	return found
end

-- Every value a Look sets, as { instance, property, value }, so callers can set or tween them.
function Look.targets(look: any): { { any } }
	local atmosphere, grade, bloom =
		effect("Atmosphere"), effect("ColorCorrectionEffect"), effect("BloomEffect")
	bloom.Threshold, bloom.Size = 1.9, 28 -- lower makes white parts in the sun glow
	local terrain = workspace.Terrain
	return {
		{ Lighting, "Ambient", look.ambient },
		{ Lighting, "OutdoorAmbient", look.outdoor },
		{ Lighting, "Brightness", look.brightness },
		{ atmosphere, "Color", look.fogColor },
		{ atmosphere, "Decay", look.fogColor },
		{ atmosphere, "Density", look.fogDensity },
		{ atmosphere, "Haze", look.haze },
		{ grade, "TintColor", look.tint },
		{ grade, "Saturation", look.saturation },
		{ grade, "Contrast", look.contrast },
		{ bloom, "Intensity", look.bloom },
		{ terrain, "WaterColor", look.waterColor },
		{ terrain, "WaterTransparency", look.waterTransparency },
	}
end

function Look.apply(look: any)
	for _, target in Look.targets(look) do
		target[1][target[2]] = target[3]
	end
end

return Look
