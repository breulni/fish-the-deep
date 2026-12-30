-- Applies one ambience Look (see config/ambience) to Lighting, the sky and the water. Used by Ambience and by Studio previews.
local Lighting = game:GetService("Lighting")

local Look = {}

local rgb = Color3.fromRGB

-- What a Look gets for every key it leaves out: a clear afternoon at sea.
Look.DEFAULTS = {
	ambient = rgb(58, 66, 82),
	outdoor = rgb(92, 106, 128),
	brightness = 3,
	fogColor = rgb(205, 214, 220),
	fogDecay = rgb(120, 140, 160),
	fogDensity = 0.32,
	haze = 2,
	glare = 0.4, -- how much the haze lights up around the sun
	waterColor = rgb(14, 58, 72),
	waterTransparency = 0.35,
	tint = rgb(255, 247, 235),
	saturation = -0.05,
	contrast = 0.14,
	bloom = 0.4,
	rays = 0.08,
	blur = 0.12, -- softness of the far distance
	clouds = 0.6, -- part of the sky that is covered
	cloudDensity = 0.75,
	cloudColor = rgb(255, 250, 244),
	darkness = 0,
}

local function child(parent: Instance, class: string): any
	local found = parent:FindFirstChildOfClass(class)
	if not found then
		found = Instance.new(class)
		found.Parent = parent
	end
	return found
end

-- The part of the look that is the same everywhere.
function Look.setup()
	-- A place file built with Rojo opens with the old soft light, whatever the project says.
	Lighting.LightingStyle = Enum.LightingStyle.Realistic
	Lighting.PrioritizeLightingQuality = true
	Lighting.GeographicLatitude = 28
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ShadowSoftness = 0.25
	Lighting.ExposureCompensation = 0.1
	local bloom = child(Lighting, "BloomEffect")
	bloom.Threshold, bloom.Size = 1.6, 36
	child(Lighting, "SunRaysEffect").Spread = 0.7
	local focus = child(Lighting, "DepthOfFieldEffect")
	focus.FocusDistance, focus.InFocusRadius, focus.NearIntensity = 60, 120, 0
	child(Lighting, "Atmosphere").Offset = 0.05
	local sky = child(Lighting, "Sky")
	sky.SunAngularSize, sky.MoonAngularSize, sky.StarCount = 6, 9, 5000
	-- The sky images of Studio's own templates; a Sky made by a script starts with the old ones.
	for _, side in { "Bk", "Ft", "Lf", "Rt" } do
		sky["Skybox" .. side] = "rbxassetid://6444884337"
	end
	sky.SkyboxDn = "rbxassetid://6444884785"
	sky.SkyboxUp = "rbxassetid://6412503613"
	sky.SunTextureId = "rbxassetid://6196665106"
	sky.MoonTextureId = "rbxassetid://6444320592"
	for _, effect in Lighting:GetChildren() do
		if effect:IsA("PostEffect") then
			effect.Enabled = true
		end
	end
end

-- Every value a Look sets, as { instance, property, value }, so callers can set or tween them.
function Look.targets(look: any): { { any } }
	local atmosphere = child(Lighting, "Atmosphere")
	local grade = child(Lighting, "ColorCorrectionEffect")
	local terrain = workspace.Terrain
	local clouds = child(terrain, "Clouds")
	return {
		{ Lighting, "Ambient", look.ambient },
		{ Lighting, "OutdoorAmbient", look.outdoor },
		{ Lighting, "Brightness", look.brightness },
		{ atmosphere, "Color", look.fogColor },
		{ atmosphere, "Decay", look.fogDecay },
		{ atmosphere, "Density", look.fogDensity },
		{ atmosphere, "Haze", look.haze },
		{ atmosphere, "Glare", look.glare },
		{ grade, "TintColor", look.tint },
		{ grade, "Saturation", look.saturation },
		{ grade, "Contrast", look.contrast },
		{ child(Lighting, "BloomEffect"), "Intensity", look.bloom },
		{ child(Lighting, "SunRaysEffect"), "Intensity", look.rays },
		{ child(Lighting, "DepthOfFieldEffect"), "FarIntensity", look.blur },
		{ clouds, "Cover", look.clouds },
		{ clouds, "Density", look.cloudDensity },
		{ clouds, "Color", look.cloudColor },
		{ terrain, "WaterColor", look.waterColor },
		{ terrain, "WaterTransparency", look.waterTransparency },
	}
end

-- A Look with every key filled in. Without its own decay colour the far haze is a darker shade of the fog.
function Look.complete(look: any): any
	local full = table.clone(Look.DEFAULTS)
	for key, value in look do
		full[key] = value
	end
	if look.fogColor and not look.fogDecay then
		full.fogDecay = look.fogColor:Lerp(rgb(30, 45, 70), 0.45)
	end
	return full
end

function Look.apply(look: any)
	Look.setup()
	for _, target in Look.targets(Look.complete(look)) do
		target[1][target[2]] = target[3]
	end
end

return Look
