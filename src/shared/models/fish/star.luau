-- The Sunken Sun: a starfish that looks straight ahead, with a crown of rays.
local V = Vector3.new
local rgb = Color3.fromRGB

local function at(angle: number, radius: number, z: number): Vector3
	return V(math.sin(angle) * radius, math.cos(angle) * radius, z)
end

local species = {}

function species.SunkenSun(b)
	b.hull(V(0, 0, 0), V(0.54, 0.54, 0.24), "front")
	b.ball(V(0, 0, 0), V(0.54, 0.54, 0.24), b.main)
	for i = 0, 4 do
		local a = i * math.pi * 0.4
		local tip = at(a, 0.52, 0.02)
		b.tri(
			at(a - 0.62, 0.23, 0.02),
			at(a + 0.62, 0.23, 0.02),
			tip,
			0.09,
			b.main,
			{ tail = i == 2, full = true }
		)
		b.ball(tip, 0.07, b.second, { glow = true })
		-- sun rays between the arms
		local between = a + math.pi * 0.2
		b.rod(at(between, 0.31, 0.04), at(between, 0.47, 0.04), 0.035, b.second, { neon = true })
	end
	b.eyes(V(0.11, 0.05, -0.11), 0.17, V(0.12, 0, -1))
	b.ball(V(0, -0.11, -0.12), V(0.15, 0.075, 0.04), rgb(140, 50, 20))
	b.ball(V(0, -0.09, -0.135), V(0.17, 0.04, 0.03), b.main)
	for _, x in { 1, -1 } do
		b.ball(V(x * 0.18, -0.07, -0.095), V(0.085, 0.05, 0.03), b.second)
	end
	-- glowing halo behind it
	b.disc(V(0, 0, 0.13), 0.68, 0.02, Vector3.zAxis, b.second, { neon = true, t = 0.55 })
end

return function(b: any)
	species[b.id](b)
end
