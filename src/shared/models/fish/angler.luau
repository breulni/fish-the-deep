-- Anglerfish: big head, big jaw, a lamp on a stalk.
local V = Vector3.new
local rgb = Color3.fromRGB

local function body(b: any, lid: Color3?)
	b.hull(V(0, 0.01, -0.03), V(0.5, 0.54, 0.6))
	b.ball(V(0, 0.01, -0.03), V(0.5, 0.54, 0.6), b.main)
	-- underbite
	b.ball(V(0, -0.15, -0.12), V(0.46, 0.25, 0.52), b.main:Lerp(b.white, 0.14))
	b.ball(V(0, -0.075, -0.25), V(0.37, 0.085, 0.2), b.black)
	b.eyes(V(0.13, 0.13, -0.25), 0.16, V(0.5, 0.05, -0.85), lid)
	b.ball(V(0, 0.0, 0.29), V(0.12, 0.16, 0.2), b.main, { tail = true })
end

local function teeth(b: any, long: number, color: Color3)
	for i, x in { -0.13, -0.065, 0, 0.065, 0.13 } do
		local z = -0.36 + math.abs(x) * 0.35
		local h = if i % 2 == 1 then long else long * 0.55
		if i % 2 == 1 then
			b.tri(V(x - 0.026, -0.115, z), V(x + 0.026, -0.115, z), V(x, -0.115 + h, z - 0.01), 0.022, color)
		end
		if i == 2 or i == 4 then
			b.tri(
				V(x - 0.022, -0.035, z),
				V(x + 0.022, -0.035, z),
				V(x, -0.035 - long * 0.6, z - 0.01),
				0.022,
				color
			)
		end
	end
end

local function stalk(b: any): Vector3
	local a, c, d = V(0, 0.25, -0.1), V(0, 0.45, -0.2), V(0, 0.42, -0.4)
	b.rod(a, c, 0.028, b.dark)
	b.rod(c, d, 0.022, b.dark)
	return d
end

local function fins(b: any, color: Color3, opts: any?)
	b.tri(
		V(0, 0.0, 0.33),
		V(0, 0.19, 0.49),
		V(0, -0.19, 0.49),
		0.04,
		color,
		{ tail = true, glow = true, full = true }
	)
	for _, x in { 1, -1 } do
		b.ball(V(x * 0.26, -0.07, 0.07), V(0.035, 0.14, 0.19), color, {
			rot = CFrame.Angles(math.rad(20), x * math.rad(35), 0),
			t = opts and opts.t,
		})
	end
end

local species = {}

function species.SnagJaw(b)
	body(b, b.dark)
	teeth(b, 0.13, rgb(245, 240, 220))
	local lamp = stalk(b)
	-- a hook under the bait
	b.ball(lamp, 0.11, b.second, { neon = true })
	b.rod(lamp + V(0, -0.05, 0), lamp + V(0, -0.13, 0), 0.016, rgb(200, 200, 210))
	b.rod(lamp + V(0, -0.13, 0), lamp + V(0, -0.15, -0.05), 0.016, rgb(200, 200, 210))
	fins(b, b.main:Lerp(b.second, 0.35))
	for i = 0, 2 do
		local z = 0.02 + i * 0.08
		b.tri(
			V(0, 0.24 - i * 0.04, z - 0.04),
			V(0, 0.22 - i * 0.04, z + 0.03),
			V(0, 0.38 - i * 0.05, z + 0.07),
			0.028,
			b.second,
			{
				glow = true,
			}
		)
	end
end

-- a round moon for a lamp, craters and all
function species.MoonMaw(b)
	body(b)
	teeth(b, 0.08, b.second)
	local lamp = stalk(b) + V(0, -0.02, -0.03)
	b.ball(lamp, 0.22, b.second, { neon = true })
	for _, crater in { V(0.095, 0.035, -0.035), V(-0.05, -0.065, -0.065) } do
		b.ball(lamp + crater, 0.055, rgb(196, 204, 226))
	end
	fins(b, b.main:Lerp(b.second, 0.3))
	-- crescent on the back
	local arc = { V(0, 0.29, 0.02), V(0, 0.4, 0.1), V(0, 0.39, 0.22), V(0, 0.3, 0.27) }
	for i = 1, #arc - 1 do
		b.rod(arc[i], arc[i + 1], if i == 2 then 0.06 else 0.04, b.second, { glow = true })
	end
	for _, x in { 1, -1 } do
		b.ball(b.side(-0.01, 0.06, 0) * V(x, 1, 1), V(0.03, 0.07, 0.07), b.second, { glow = true })
	end
end

function species.DiamondAngler(b)
	body(b)
	teeth(b, 0.11, b.second)
	local lamp = stalk(b) + V(0, -0.02, -0.02)
	-- cut diamond lamp
	for _, turn in { 0, 90 } do
		local side = CFrame.Angles(0, math.rad(turn), 0) * V(0.12, 0, 0)
		b.tri(
			lamp + side + V(0, 0.03, 0),
			lamp - side + V(0, 0.03, 0),
			lamp + V(0, -0.13, 0),
			0.05,
			b.second,
			{ neon = true }
		)
		b.tri(
			lamp + side + V(0, 0.03, 0),
			lamp - side + V(0, 0.03, 0),
			lamp + V(0, 0.1, 0),
			0.05,
			b.white,
			{ neon = true }
		)
	end
	fins(b, b.second, { t = 0.2 })
	for i = 0, 1 do
		local z = 0.02 + i * 0.11
		local y = 0.25 - i * 0.05
		b.tri(
			V(0, y, z - 0.05),
			V(0, y - 0.02, z + 0.06),
			V(0, y + 0.19 - i * 0.03, z + 0.07),
			0.05,
			b.second,
			{
				glow = true,
				t = 0.15,
			}
		)
	end
	for _, x in { 1, -1 } do
		for _, spot in { { 0.03, 0.05 } } do
			b.block(b.side(spot[1], spot[2], -0.008) * V(x, 1, 1), V(0.035, 0.05, 0.05), b.second, {
				glow = true,
				rot = CFrame.Angles(math.rad(45), 0, 0),
			})
		end
	end
end

return function(b: any)
	species[b.id](b)
end
