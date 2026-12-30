-- Tall, thin fish.
local V = Vector3.new
local rgb = Color3.fromRGB

local function disc(b: any, h: number, len: number, z: number)
	b.hull(V(0, 0, z), V(0.17, h, len))
	b.ball(V(0, 0, z), V(0.17, h, len), b.main)
end

local function stem(b: any, z: number, size: number, color: Color3)
	b.ball(V(0, 0, z), V(0.07, 0.14, 0.14), b.main, { tail = true })
	b.tri(
		V(0, 0, z + 0.02),
		V(0, size, z + 0.19),
		V(0, -size, z + 0.19),
		0.04,
		color,
		{ tail = true, full = true }
	)
end

local function flipper(b: any, y: number, z: number, color: Color3)
	for _, x in { 1, -1 } do
		b.ball(
			V(x * 0.1, y, z),
			V(0.03, 0.09, 0.17),
			color,
			{ rot = CFrame.Angles(math.rad(25), x * 0.3, 0) }
		)
	end
end

local function dot(b: any, y: number, z: number, d: number, color: Color3)
	local at = b.side(y, z, -0.004)
	for _, x in { 1, -1 } do
		b.ball(V(at.X * x, y, z), V(d * 0.4, d, d), color)
	end
end

local species = {}

-- a sand-coloured skipping stone with little legs
function species.SandSkipper(b)
	disc(b, 0.46, 0.76, -0.04)
	b.ball(V(0, -0.12, -0.06), V(0.18, 0.2, 0.62), b.light)
	b.eyes(V(0.06, 0.17, -0.22), 0.19, V(0.75, 0.25, -0.6), b.second)
	b.ball(V(0, -0.04, -0.415), V(0.07, 0.04, 0.05), b.black)
	stem(b, 0.31, 0.13, b.second)
	b.tri(V(0, 0.2, -0.05), V(0, 0.17, 0.2), V(0, 0.32, 0.14), 0.035, b.second)
	for _, x in { 1, -1 } do
		b.rod(V(x * 0.05, -0.19, -0.14), V(x * 0.09, -0.34, -0.2), 0.04, b.second)
		b.ball(V(x * 0.09, -0.34, -0.22), V(0.09, 0.04, 0.12), b.second)
	end
	dot(b, 0.05, -0.02, 0.07, b.second)
end

function species.TealTang(b)
	disc(b, 0.66, 0.68, -0.05)
	b.eyes(V(0.055, 0.09, -0.24), 0.18, V(0.8, 0, -0.6))
	-- little pointed snout
	b.ball(V(0, -0.08, -0.39), V(0.08, 0.1, 0.14), b.second)

	stem(b, 0.28, 0.2, b.second)
	b.tri(V(0, 0.27, -0.18), V(0, 0.2, 0.22), V(0, 0.45, 0.2), 0.035, b.second)
	b.tri(V(0, -0.27, -0.14), V(0, -0.2, 0.22), V(0, -0.43, 0.2), 0.035, b.second)
	flipper(b, -0.08, -0.04, b.second)
	-- the dark swoosh and the surgeon spine
	for _, x in { 1, -1 } do
		local m = V(x, 1, 1)
		b.rod(b.side(0.18, -0.12, 0.004) * m, b.side(0.12, 0.08, 0.004) * m, 0.07, b.dark)
		b.rod(b.side(0.12, 0.08, 0.004) * m, b.side(-0.06, 0.18, 0.004) * m, 0.06, b.dark)
		b.rod(b.side(-0.02, 0.19, 0.004) * m, V(x * 0.05, -0.01, 0.28), 0.04, b.second)
	end
end

function species.BarkBream(b)
	disc(b, 0.56, 0.7, -0.04)
	b.ball(V(0, -0.15, -0.06), V(0.18, 0.24, 0.52), b.second)
	b.eyes(V(0.055, 0.08, -0.25), 0.18, V(0.8, 0, -0.6))
	stem(b, 0.29, 0.18, b.dark)
	flipper(b, -0.1, -0.03, b.second)
	-- wood grain
	for i, z in { -0.08, 0.04, 0.16 } do
		for _, x in { 1, -1 } do
			local m = V(x, 1, 1)
			local lean = if i == 2 then -0.035 else 0.035
			b.rod(b.side(0.19, z - lean, 0.002) * m, b.side(-0.14, z + lean, 0.002) * m, 0.032, b.dark)
		end
	end
	-- a kelp leaf growing on top, so it blends in
	local leaf = rgb(110, 160, 60)
	b.rod(V(0, 0.26, 0.0), V(0, 0.37, 0.04), 0.025, b.dark)
	b.tri(V(0, 0.36, 0.03), V(0, 0.47, 0.06), V(0, 0.45, 0.22), 0.025, leaf)
end

return function(b: any)
	species[b.id](b)
end
