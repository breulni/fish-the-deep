-- Turns a drawn fish into one of the four mutations. Light and dark areas are kept, so patterns stay.
local Mutate = {}

local rgb = Color3.fromRGB

local SKINS = {
	Albino = { low = rgb(255, 198, 212), high = rgb(255, 250, 250), neon = rgb(255, 150, 180) },
	Golden = { low = rgb(235, 150, 0), high = rgb(255, 232, 105), neon = rgb(255, 214, 70) },
	Crystal = { low = rgb(56, 190, 230), high = rgb(206, 252, 255), neon = rgb(150, 255, 255) },
	Abyssal = { low = rgb(10, 6, 18), high = rgb(48, 30, 70), neon = rgb(170, 60, 255) },
}

local function onHull(b: any, sideways: number, up: number, along: number): Vector3
	local half = b.hullSize / 2
	local dir = Vector3.new(sideways, up, along).Unit
	return b.hullCenter + dir * half * 1.04
end

local function shards(b: any, color: Color3)
	for index, spot in { { 0.3, -0.3 }, { -0.35, 0.05 }, { 0.2, 0.4 }, { -0.1, -0.55 } } do
		local base = onHull(b, spot[1], 0.9, spot[2])
		local tip = base + Vector3.new(spot[1] * 0.12, 0.13 - index * 0.012, 0.04)
		b.tri(base + Vector3.new(0, -0.02, -0.05), base + Vector3.new(0, -0.02, 0.05), tip, 0.035, color, {
			neon = true,
		})
	end
end

local function veins(b: any, color: Color3)
	local path = { { -0.55, 0.15 }, { -0.2, -0.2 }, { 0.15, 0.2 }, { 0.55, -0.1 } }
	for _, mirror in { 1, -1 } do
		local last
		for _, step in path do
			local point
			if b.face == "front" then
				local x, y = step[1] * 0.9, step[2] + mirror * 0.45
				point = onHull(b, x, y, -math.sqrt(math.max(0.1, 1 - x * x - y * y)))
			elseif b.face == "top" then
				local z, x = step[1], step[2] + mirror * 0.45
				point = onHull(b, x, math.sqrt(math.max(0.1, 1 - x * x - z * z)), z)
			else
				local z, y = step[1], step[2]
				point = onHull(b, mirror * math.sqrt(math.max(0.1, 1 - y * y - z * z)), y, z)
			end
			if last then
				b.rod(last, point, 0.028, color, { neon = true })
			end
			last = point
		end
	end
end

function Mutate.apply(b: any, mutation: string)
	local skin = SKINS[mutation]
	for _, part in b.model:GetChildren() do
		local role = part:GetAttribute("Role")
		if role == "pupil" then
			if mutation == "Albino" then
				part.Color = rgb(220, 20, 50)
			elseif mutation == "Abyssal" then
				part.Color = rgb(196, 90, 255)
				part.Material = Enum.Material.Neon
			elseif mutation == "Crystal" then
				part.Color = rgb(16, 50, 110)
			end
		elseif role == "eye" then
			if mutation == "Golden" then
				part.Color = rgb(255, 246, 200)
			elseif mutation == "Albino" then
				part.Color = rgb(255, 220, 228)
			end
		elseif role ~= "glint" then
			local c = part.Color
			local shade = math.clamp((c.R * 0.3 + c.G * 0.6 + c.B * 0.1 - 0.15) / 0.7, 0, 1)
			if part.Material == Enum.Material.Neon then
				part.Color = skin.neon
			else
				part.Color = skin.low:Lerp(skin.high, shade)
				if mutation == "Golden" then
					-- reflectance reads as metal; the Metal material turns olive in dim water
					part.Reflectance = 0.22
				elseif mutation == "Crystal" then
					part.Material = Enum.Material.Glass
					part.Reflectance = 0.15
					part.Transparency = math.max(part.Transparency, 0.28)
				end
			end
		end
	end
	if mutation == "Crystal" then
		shards(b, skin.neon)
	elseif mutation == "Golden" then
		for _, spot in { { 0.7, 0.6, -0.2 }, { -0.6, 0.7, 0.3 } } do
			local at = onHull(b, spot[1], spot[2], spot[3]) + Vector3.yAxis * 0.05
			b.rod(
				at - Vector3.yAxis * 0.06,
				at + Vector3.yAxis * 0.06,
				0.018,
				rgb(255, 255, 220),
				{ neon = true }
			)
			b.rod(
				at - Vector3.zAxis * 0.05,
				at + Vector3.zAxis * 0.05,
				0.018,
				rgb(255, 255, 220),
				{ neon = true }
			)
		end
	elseif mutation == "Abyssal" then
		veins(b, skin.neon)
		local aura = b.ball(b.hullCenter, b.hullSize * 1.22, rgb(110, 30, 200), { neon = true, t = 0.93 })
		local light = Instance.new("PointLight")
		light.Color = skin.neon
		light.Range = b.scale * 2
		light.Brightness = 1.5
		light.Parent = aura
	end
end

return Mutate
