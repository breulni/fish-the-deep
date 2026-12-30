-- Dresses a fish mesh: its own light when it is a glowing species, or one of the four mutations.
-- Game scripts cannot change the maps of a SurfaceAppearance, so every mesh in assets/Fish carries one that uses its
-- texture as colour and as emissive mask; here only strength and tints are set. The other layers are clones of the
-- mesh: without texture (metal, glass, bare skin) or as a thin see-through "veil" that keeps eyes and pattern visible.
local Mutate = {}

local rgb = Color3.fromRGB

local function light(body: BasePart, color: Color3, brightness: number, range: number)
	local lamp = Instance.new("PointLight")
	lamp.Color = color
	lamp.Brightness = brightness
	lamp.Range = range
	lamp.Shadows = false
	lamp.Parent = body
end

local function surface(body: BasePart): SurfaceAppearance?
	return body:FindFirstChildOfClass("SurfaceAppearance")
end

-- Bare mesh in one material.
local function strip(body: MeshPart)
	local skin = surface(body)
	if skin then
		skin:Destroy()
	end
	body.TextureID = ""
end

local function layer(model: Model, body: MeshPart, name: string, grow: number): MeshPart
	local copy = body:Clone()
	copy.Name = name
	copy.Size = body.Size * grow
	copy.CFrame = body.CFrame
	copy.CastShadow = false
	copy.Parent = model
	return copy
end

-- The texture as a thin film over the body, so the pattern and the eyes of this very fish stay readable.
local function veil(model: Model, body: MeshPart, transparency: number)
	local film = layer(model, body, "Veil", 1.006)
	local skin = surface(film)
	if skin then
		skin:Destroy()
	end
	film.Transparency = transparency
end

local function glow(body: BasePart, strength: number, tint: Color3, color: Color3?)
	local skin = surface(body)
	if skin then
		skin.EmissiveStrength = strength
		skin.EmissiveTint = tint
		if color then
			skin.Color = color
		end
	end
end

local MUTATIONS = {}

function MUTATIONS.Albino(model: Model, body: MeshPart)
	veil(model, body, 0.6)
	strip(body)
	body.Material = Enum.Material.SmoothPlastic
	body.Color = rgb(238, 212, 208)
end

function MUTATIONS.Golden(model: Model, body: MeshPart, _size: number, picture: boolean)
	veil(model, body, 0.86)
	strip(body)
	if picture then
		-- Pictures have no sky to reflect, so metal would look like mustard.
		body.Material = Enum.Material.SmoothPlastic
		body.Color = rgb(255, 196, 70)
	else
		body.Material = Enum.Material.Metal
		body.Color = rgb(255, 190, 62)
		body.Reflectance = 0.32
	end
end

function MUTATIONS.Crystal(model: Model, body: MeshPart, size: number, picture: boolean)
	-- The glass is the outer layer; the fish itself shines through as an icy core.
	local glass = layer(model, body, "Glass", 1.03)
	strip(glass)
	glass.Material = Enum.Material.Glass
	glass.Color = rgb(170, 236, 255)
	glass.Transparency = 0.45
	glass.Reflectance = 0.18
	if picture then
		strip(body)
		body.Color = rgb(196, 244, 255)
		body.Transparency = 0.25
	else
		glow(body, 0.9, rgb(130, 225, 255), rgb(150, 215, 245))
		body.Transparency = 0.35
		light(body, rgb(140, 230, 255), 1.1, size * 1.6 + 3)
	end
end

function MUTATIONS.Abyssal(model: Model, body: MeshPart, size: number, picture: boolean)
	if picture then
		veil(model, body, 0.7)
		strip(body)
		body.Material = Enum.Material.SmoothPlastic
		body.Color = rgb(38, 16, 66)
		local rim = layer(model, body, "Rim", 1.05)
		rim.Material = Enum.Material.Neon
		rim.Color = rgb(150, 60, 255)
		rim.Transparency = 0.94
	else
		glow(body, 45, rgb(130, 40, 255), rgb(30, 18, 48))
		light(body, rgb(140, 60, 255), 1.3, size * 1.6 + 3)
	end
end

function Mutate.apply(model: Model, body: MeshPart, look: any, mutation: string?, picture: boolean)
	local dress = mutation and MUTATIONS[mutation]
	if dress then
		dress(model, body, look.size, picture)
	elseif look.glow then
		if not picture then
			glow(body, 0.7, Color3.new(1, 1, 1))
			light(body, look.color2, 0.7, look.size * 1.3 + 3)
		end
	else
		-- The plain texture is cheaper to draw and looks the same.
		local skin = surface(body)
		if skin and skin.Color == Color3.new(1, 1, 1) then
			skin:Destroy()
		end
	end
	if picture then
		for _, part in model:GetChildren() do
			local skin = part:IsA("BasePart") and surface(part)
			if skin then
				skin:Destroy()
			end
		end
	end
end

return Mutate
