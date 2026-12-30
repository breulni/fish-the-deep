-- Flat winged rays that glide, wing tips raised a little.
local V = Vector3.new

local function body(b: any, lid: Color3?)
	b.hull(V(0, 0, -0.05), V(0.32, 0.2, 0.62), "top")
	b.ball(V(0, 0, -0.05), V(0.32, 0.2, 0.62), b.main)
	b.eyes(V(0.09, 0.09, -0.26), 0.15, V(0.4, 0.45, -0.8), lid)
	b.ball(V(0, -0.02, -0.355), V(0.1, 0.028, 0.04), b.black)
end

-- wing from the body to a tip, mirrored; returns the three corners of the +X wing
local function wings(b: any, front: number, back: number, tip: Vector3, color: Color3)
	local a, c = V(0.07, 0, front), V(0.07, 0, back)
	b.pair(a, c, tip, 0.04, color, { full = true })
	return a, c, tip
end

local function tailRod(b: any, to: Vector3, thick: number, color: Color3, opts: any?)
	local o = opts or {}
	o.tail = true
	b.rod(V(0, 0, 0.22), to, thick, color, o)
end

local function trim(b: any, a: Vector3, c: Vector3, thick: number, color: Color3, opts: any?)
	for _, x in { 1, -1 } do
		b.rod(a * V(x, 1, 1), c * V(x, 1, 1), thick, color, opts)
	end
end

local species = {}

function species.ReefRay(b)
	body(b)
	local a, c, tip = wings(b, -0.28, 0.2, V(0.54, 0.09, 0.02), b.main)
	trim(b, a, tip, 0.035, b.second)
	trim(b, tip, c, 0.035, b.second)
	tailRod(b, V(0, 0.02, 0.5), 0.035, b.main)
	-- two ribbons and a bow
	for _, x in { 1, -1 } do
		b.rod(V(0, 0.02, 0.48), V(x * 0.1, 0.09, 0.58), 0.03, b.second, { tail = true })
		b.tri(V(0, 0.11, 0.02), V(x * 0.13, 0.19, -0.02), V(x * 0.13, 0.08, 0.07), 0.03, b.second)
		b.ball(V(x * 0.24, 0.055, -0.03), V(0.12, 0.022, 0.07), b.second, {
			rot = CFrame.Angles(0, 0, x * 0.19),
		})
	end
end

function species.ForestManta(b)
	body(b, b.dark)
	local _, c, tip = wings(b, -0.24, 0.22, V(0.56, 0.12, 0.03), b.main)
	trim(b, V(0.07, 0, -0.24), tip, 0.04, b.second, { glow = true })
	for _, x in { 1, -1 } do
		-- curled head fins
		b.rod(V(x * 0.11, 0, -0.3), V(x * 0.16, 0.02, -0.47), 0.07, b.main)
		b.ball(V(x * 0.155, 0.02, -0.48), 0.075, b.second, { glow = true })
		-- kelp leaf pattern
		for i, spot in { V(0.2, 0.052, -0.04), V(0.31, 0.07, 0.04) } do
			b.ball(V(spot.X * x, spot.Y, spot.Z), V(0.13 - i * 0.02, 0.02, 0.06), b.second, {
				rot = CFrame.Angles(0, x * 0.7, x * 0.2),
			})
		end
		b.tri(c * V(x, 1, 1), V(x * 0.3, 0.04, 0.17), V(x * 0.24, 0.02, 0.34), 0.025, b.dark)
	end
	tailRod(b, V(0, 0.03, 0.46), 0.04, b.dark)
	b.tri(V(0, 0.03, 0.42), V(-0.09, 0.04, 0.52), V(0, 0.04, 0.6), 0.025, b.second, { tail = true })
	b.tri(V(0, 0.03, 0.42), V(0.09, 0.04, 0.52), V(0, 0.04, 0.6), 0.025, b.second, { tail = true })
end

-- hooded ghost with tattered, glowing wings
function species.AbyssPhantom(b)
	body(b, b.main)
	local _, c, tip = wings(b, -0.22, 0.14, V(0.52, 0.1, 0.1), b.main:Lerp(b.second, 0.2))
	trim(b, V(0.07, 0, -0.22), tip, 0.035, b.second, { neon = true })
	b.pair(c, V(0.2, 0.02, 0.13), V(0.19, 0.03, 0.37), 0.028, b.main)
	b.pair(V(0.21, 0.02, 0.12), V(0.33, 0.05, 0.12), V(0.38, 0.06, 0.31), 0.028, b.main)
	for _, x in { 1, -1 } do
		for _, spot in { V(0.19, 0.075, 0.35), V(0.52, 0.1, 0.1) } do
			b.ball(V(spot.X * x, spot.Y - 0.02, spot.Z), 0.045, b.second, { neon = true })
		end
		b.tri(V(x * 0.1, 0.07, -0.2), V(x * 0.14, 0.05, -0.02), V(x * 0.21, 0.23, 0.07), 0.035, b.dark)
	end
	for i = 0, 1 do
		b.ball(
			V(0, 0.095 - i * 0.008, -0.06 + i * 0.1),
			V(0.05 - i * 0.008, 0.035, 0.07),
			b.second,
			{ neon = true }
		)
	end
	tailRod(b, V(0, 0.05, 0.6), 0.03, b.second, { neon = true, t = 0.2 })
end

-- folded out of light
function species.QuartzRay(b)
	body(b)
	local nose, mid = V(0.07, 0, -0.28), V(0.3, 0.13, -0.02)
	local back, tip = V(0.07, 0, 0.22), V(0.54, 0.04, 0.05)
	b.pair(nose, back, mid, 0.035, b.main, { t = 0.12, full = true })
	b.pair(nose, mid, tip, 0.035, b.second, { t = 0.2, glow = true, full = true })
	b.pair(mid, back, tip, 0.035, b.light, { t = 0.12, full = true })
	trim(b, nose, mid, 0.022, b.white, { neon = true })
	trim(b, mid, tip, 0.022, b.white, { neon = true })
	-- quartz points down the spine
	for i = 0, 2 do
		local z = -0.08 + i * 0.11
		b.tri(V(0, 0.06, z), V(0, 0.05, z + 0.09), V(0, 0.27 - i * 0.045, z + 0.09), 0.045, b.second, {
			glow = true,
			t = 0.1,
		})
	end
	tailRod(b, V(0, 0.02, 0.45), 0.03, b.light)
	b.tri(
		V(0, -0.04, 0.45),
		V(0, 0.09, 0.45),
		V(0, 0.02, 0.58),
		0.035,
		b.second,
		{ glow = true, tail = true }
	)
end

return function(b: any)
	species[b.id](b)
end
