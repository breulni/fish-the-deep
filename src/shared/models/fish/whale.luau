-- Whales: a huge friendly body with flukes.
local V = Vector3.new
local rgb = Color3.fromRGB

local function body(b: any, lid: Color3?)
	b.hull(V(0, 0, -0.09), V(0.46, 0.48, 0.76))
	b.ball(V(0, 0, -0.09), V(0.46, 0.48, 0.76), b.main)
	local belly = b.main:Lerp(b.white, 0.3)
	b.ball(V(0, -0.11, -0.12), V(0.44, 0.29, 0.68), belly)
	b.eyes(V(0.18, 0.03, -0.32), 0.17, V(0.8, 0, -0.55), lid)
	for _, x in { 1, -1 } do
		b.rod(V(x * 0.025, -0.09, -0.475), b.side(-0.1, -0.33, 0.004) * V(x, 1, 1), 0.024, b.black)
		b.ball(V(x * 0.27, -0.17, -0.1), V(0.24, 0.045, 0.14), b.main, {
			rot = CFrame.Angles(0, x * math.rad(-35), x * math.rad(-28)),
		})
	end
	-- stock and flukes
	b.ball(V(0, 0.04, 0.31), V(0.14, 0.17, 0.3), b.main, { tail = true })
	local root = V(0, 0.07, 0.4)
	b.tri(root, V(0.25, 0.14, 0.52), V(0, 0.08, 0.5), 0.045, b.main, { tail = true })
	b.tri(root, V(-0.25, 0.14, 0.52), V(0, 0.08, 0.5), 0.045, b.main, { tail = true })
end

local species = {}

-- a swimming street of lanterns, with its school
function species.LanternLeviathan(b)
	local iron = rgb(70, 56, 46)
	body(b, b.main)
	for _, x in { 1, -1 } do
		for i = 0, 1 do
			local z = -0.1 + i * 0.2
			local hang = b.side(-0.07, z, 0.035) * V(x, 1, 1)
			b.rod(b.side(0.03, z, 0) * V(x, 1, 1), hang, 0.012, iron)
			b.ball(hang + V(0, -0.045, 0), V(0.065, 0.085, 0.065), b.second, { neon = true })
		end
	end
	-- lighthouse lamp
	b.rod(V(0, 0.22, -0.28), V(0, 0.36, -0.34), 0.03, iron)
	b.disc(V(0, 0.36, -0.34), 0.15, 0.03, Vector3.yAxis, iron)
	b.ball(V(0, 0.42, -0.34), 0.11, b.second, { neon = true })
	b.disc(V(0, 0.485, -0.34), 0.11, 0.035, Vector3.yAxis, iron)
	-- the little school
	for _, at in { V(0.02, 0.37, 0.02), V(-0.04, 0.44, 0.2) } do
		b.ball(at, V(0.045, 0.065, 0.11), b.second, { glow = true })
		b.tri(
			at + V(0, 0, 0.04),
			at + V(0, 0.04, 0.09),
			at + V(0, -0.04, 0.09),
			0.016,
			b.second,
			{ glow = true }
		)
	end
end

-- a beating heart of crystal in its side
function species.HeartOfTheDeep(b)
	body(b, b.main:Lerp(b.second, 0.25))
	local pink = b.second
	for _, x in { 1, -1 } do
		-- heart core: two lobes and a point
		local c = b.side(0.04, 0.02, 0.004)
		c = V(c.X * x, c.Y, c.Z)
		b.ball(c + V(0, 0.035, -0.045), V(0.05, 0.11, 0.11), pink, { neon = true })
		b.ball(c + V(0, 0.035, 0.045), V(0.05, 0.11, 0.11), pink, { neon = true })
		b.tri(
			c + V(0, 0.015, -0.095),
			c + V(0, 0.015, 0.095),
			c + V(0, -0.11, 0),
			0.04,
			pink,
			{ neon = true }
		)
		-- veins leading away from it
		b.rod(c + V(0, 0.07, 0.07), b.side(0.15, 0.19, 0) * V(x, 1, 1), 0.018, pink, { neon = true })
		b.rod(c + V(0, 0.0, -0.11), b.side(0.0, -0.18, 0) * V(x, 1, 1), 0.018, pink, { neon = true })
		b.rod(V(x * 0.27, -0.19, -0.1), V(x * 0.39, -0.26, -0.03), 0.02, pink, { neon = true })
		b.rod(V(x * 0.02, 0.08, 0.45), V(x * 0.24, 0.155, 0.52), 0.02, pink, { neon = true, tail = true })
	end
	-- crown of deep crystals
	local clear = { glow = true, t = 0.12 }
	b.tri(V(0, 0.2, -0.24), V(0, 0.23, -0.12), V(0, 0.43, -0.12), 0.06, pink, clear)
	b.tri(V(0, 0.23, -0.1), V(0, 0.22, 0.02), V(0, 0.5, 0.06), 0.07, rgb(190, 110, 255), clear)
	b.tri(V(0, 0.21, 0.04), V(0, 0.18, 0.14), V(0, 0.36, 0.2), 0.05, pink, clear)
end

return function(b: any)
	species[b.id](b)
end
