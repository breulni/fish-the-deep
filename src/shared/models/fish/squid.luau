-- Upright squids: tall mantle, big face, tentacles below.
local V = Vector3.new
local rgb = Color3.fromRGB

local function mantle(b: any, lid: Color3?, mouth: boolean?)
	b.hull(V(0, 0.14, 0), V(0.38, 0.54, 0.34), "front")
	b.ball(V(0, 0.14, 0), V(0.38, 0.54, 0.34), b.main)
	b.ball(V(0, -0.06, -0.02), V(0.4, 0.24, 0.36), b.main)
	b.eyes(V(0.11, 0.0, -0.16), 0.18, V(0.25, 0, -1), lid)
	if mouth then
		b.ball(V(0, -0.11, -0.19), V(0.07, 0.035, 0.03), b.black)
	end
end

local function fins(b: any, y: number, size: number, color: Color3, opts: any?)
	for _, x in { 1, -1 } do
		b.tri(
			V(x * 0.1, y + 0.13, 0),
			V(x * 0.15, y - 0.08, 0),
			V(x * (0.15 + size), y, 0),
			0.04,
			color,
			opts
		)
	end
end

local function arms(b: any, color: Color3, tip: Color3?, long: number, opts: any?)
	for i, x in { -0.14, -0.07, 0.07, 0.14 } do
		local z = if i == 1 or i == 4 then 0.03 else -0.07
		local mid = V(x * 1.6, -0.27, z)
		local finish = V(x * (if i % 2 == 0 then 1.4 else 2.3), -long, z - 0.02)
		b.rod(V(x, -0.11, z), mid, 0.065, b.main, { tail = i == 2 })
		b.rod(mid, finish, 0.045, color, { tail = i == 2 })
		if tip then
			b.ball(finish, 0.065, tip, opts)
		end
	end
end

local species = {}

function species.CandySquid(b)
	mantle(b, nil, true)
	for _, stripe in { { 0.19, 0.385 }, { 0.3, 0.31 } } do
		local y, d = stripe[1], stripe[2]
		b.ball(V(0, y, 0), V(d, 0.05, d * 0.9), b.second, { glow = true })
	end
	fins(b, 0.25, 0.17, b.second)
	arms(b, b.second, b.main, 0.46)

	-- swirly lollipop
	b.rod(V(0.29, -0.2, -0.12), V(0.33, 0.02, -0.12), 0.026, b.white)
	b.disc(V(0.34, 0.09, -0.12), 0.18, 0.04, Vector3.zAxis, rgb(255, 80, 140))
	b.disc(V(0.34, 0.09, -0.125), 0.12, 0.045, Vector3.zAxis, b.second)
	b.disc(V(0.34, 0.09, -0.13), 0.06, 0.05, Vector3.zAxis, rgb(255, 80, 140))
end

function species.FireflySquid(b)
	mantle(b, b.main:Lerp(b.second, 0.25))
	fins(b, 0.3, 0.14, b.main:Lerp(b.white, 0.2))
	arms(b, b.main:Lerp(b.second, 0.3), nil, 0.45)
	for _, x in { 1, -1 } do
		b.ball(V(x * 0.098, -0.45, -0.09), 0.075, b.second, { neon = true })
	end
	-- light letters on its mantle
	for _, spot in
		{
			V(0, 0.31, -0.145),
			V(0.09, 0.19, -0.155),
			V(-0.09, 0.19, -0.155),
		}
	do
		b.ball(spot, 0.04, b.second, { glow = true })
	end
	for _, x in { 1, -1 } do
		b.rod(V(x * 0.06, 0.38, 0), V(x * 0.19, 0.5, -0.04), 0.022, b.dark)
		b.ball(V(x * 0.2, 0.51, -0.04), 0.075, b.second, { neon = true })
	end
end

-- older than the trench: horns, a third eye, a beard of arms and stars inside
function species.OldNight(b)
	mantle(b, b.main:Lerp(b.second, 0.3))
	local shade = b.main:Lerp(b.second, 0.28)
	fins(b, 0.24, 0.22, shade)
	arms(b, shade, nil, 0.47)
	for _, x in { 1, -1 } do
		b.rod(V(x * 0.2, -0.08, 0.02), V(x * 0.4, -0.2, 0), 0.055, shade)
		b.rod(V(x * 0.4, -0.2, 0), V(x * 0.46, -0.04, -0.02), 0.035, shade)

		-- curved horns
		b.rod(V(x * 0.12, 0.34, 0), V(x * 0.25, 0.43, 0), 0.06, shade)
		b.tri(
			V(x * 0.22, 0.4, 0),
			V(x * 0.28, 0.45, 0),
			V(x * 0.25, 0.6, 0),
			0.035,
			b.second,
			{ neon = true }
		)
		-- heavy brows
		b.rod(V(x * 0.05, 0.09, -0.21), V(x * 0.19, 0.13, -0.18), 0.03, b.second, { neon = true })
	end
	b.ball(V(0, 0.21, -0.165), V(0.1, 0.13, 0.04), b.second, { neon = true })
	b.ball(V(0, 0.21, -0.19), V(0.028, 0.095, 0.025), b.black, { role = "pupil" })
	-- crescent crown
	b.tri(V(-0.06, 0.39, 0), V(0.06, 0.39, 0), V(0, 0.55, 0), 0.04, b.second, { neon = true })
end

return function(b: any)
	species[b.id](b)
end
