-- Crabs face the viewer, prawns and the lamp snail swim side on.
local V = Vector3.new
local rgb = Color3.fromRGB

local function claw(b: any, x: number, at: Vector3, size: number, color: Color3, tip: Color3)
	b.rod(V(x * 0.22, -0.07, -0.05), at, 0.07, color)
	b.ball(at, V(size, size * 0.9, size * 0.7), color)
	for _, side in { 1, -1 } do
		b.tri(
			at + V(x * side * size * 0.05, size * 0.3, 0),
			at + V(x * side * size * 0.42, size * 0.25, 0),
			at + V(x * side * size * 0.14, size * 0.95, 0),
			0.05,
			tip
		)
	end
end

local function crabBody(b: any, mouth: boolean?)
	b.hull(V(0, -0.07, 0), V(0.56, 0.32, 0.4), "front")
	b.ball(V(0, -0.07, 0), V(0.56, 0.32, 0.4), b.main)
	b.ball(V(0, -0.12, -0.03), V(0.5, 0.2, 0.38), b.second)
	for _, x in { 1, -1 } do
		b.rod(V(x * 0.1, 0.03, -0.11), V(x * 0.12, 0.17, -0.15), 0.045, b.main)
		for i, z in { -0.05, 0.06, 0.15 } do
			b.rod(V(x * 0.21, -0.11, z), V(x * (0.44 - i * 0.02), -0.31, z), 0.045, b.second)
		end
	end
	b.eyes(V(0.12, 0.2, -0.16), 0.16, V(0.2, 0, -1))
	if mouth then
		b.ball(V(0, -0.08, -0.2), V(0.11, 0.035, 0.03), b.black)
	end
end

-- curved body seen from the side, tail tucked under
local function prawn(b: any, colors: { Color3 })
	local path = {
		{ V(0, 0.03, -0.17), 0.31 },
		{ V(0, 0.07, -0.01), 0.3 },
		{ V(0, 0.04, 0.13), 0.25 },
		{ V(0, -0.05, 0.23), 0.19 },
		{ V(0, -0.16, 0.25), 0.14 },
	}
	b.hull(V(0, 0.03, -0.17), V(0.24, 0.31, 0.36))
	for i, step in path do
		local d = step[2]
		b.ball(step[1], V(d * 0.75, d, d), colors[(i - 1) % #colors + 1], { tail = i >= 4 })
	end
	local fan = V(0, -0.2, 0.24)
	b.tri(fan, V(0, -0.34, 0.27), V(0, -0.31, 0.11), 0.04, colors[#colors], { tail = true })
	b.tri(fan, V(0, -0.34, 0.27), V(0, -0.24, 0.39), 0.04, colors[1], { tail = true })
	b.eyes(V(0.085, 0.1, -0.29), 0.16, V(0.7, 0.05, -0.7))
	b.tri(V(0, 0.17, -0.21), V(0, 0.12, -0.3), V(0, 0.19, -0.45), 0.04, colors[1])
	for _, x in { 1, -1 } do
		for _, z in { -0.13, 0.05 } do
			b.rod(V(x * 0.07, -0.08, z), V(x * 0.11, -0.25, z - 0.06), 0.028, b.second)
		end
	end
end

local species = {}

-- two pairs of crossed scissors
function species.PinkyPincher(b)
	crabBody(b, true)
	local steel = rgb(225, 232, 245)
	claw(b, 1, V(0.39, 0.05, -0.14), 0.17, b.main, steel)
	claw(b, -1, V(-0.39, 0.12, -0.14), 0.21, b.main, steel)
	for _, x in { 1, -1 } do
		b.disc(V(x * 0.035 - 0.39, 0.12, -0.215), 0.045, 0.02, Vector3.zAxis, b.second)
		b.tri(
			V(0.14, 0.07, -0.18),
			V(0.14 + x * 0.09, 0.11, -0.18),
			V(0.14 + x * 0.09, 0.02, -0.18),
			0.02,
			b.second
		)
	end
end

function species.PearlGuardian(b)
	crabBody(b)
	claw(b, 1, V(0.39, 0.04, -0.14), 0.19, b.main, b.second)
	claw(b, -1, V(-0.39, 0.04, -0.14), 0.19, b.main, b.second)
	-- the pearl on its open shell
	b.ball(V(0, 0.27, 0.09), 0.27, rgb(250, 252, 255), { glow = true })

	for i = -1, 1 do
		local a = i * 0.8
		local tip = V(math.sin(a) * 0.3, 0.1 + math.cos(a) * 0.38, 0.18)
		b.tri(V(-0.07, 0.07, 0.14), V(0.07, 0.07, 0.14), tip, 0.035, if i == 0 then b.second else b.main)
	end
end

function species.TanglePrawn(b)
	prawn(b, { b.main, b.main:Lerp(b.white, 0.18) })
	local string_ = b.second
	-- very long feelers and a ball of collected string
	b.rod(V(0.04, 0.16, -0.3), V(0.08, 0.42, -0.3), 0.018, b.main)
	b.rod(V(0.08, 0.42, -0.3), V(0.08, 0.46, 0.12), 0.018, b.main)
	b.rod(V(-0.04, 0.14, -0.31), V(-0.08, 0.3, -0.5), 0.018, b.main)
	local loop = {
		V(0, -0.06, -0.3),
		V(0, -0.16, -0.42),
		V(0, -0.3, -0.33),
		V(0, -0.19, -0.23),
		V(0, -0.15, -0.37),
	}
	for i = 1, #loop - 1 do
		b.rod(loop[i], loop[i + 1], 0.022, string_)
	end
	b.ball(V(0, -0.21, -0.32), 0.1, string_)
	b.rod(V(0, 0.2, 0.02), V(0, -0.02, 0.2), 0.02, string_)
end

function species.PrismShrimp(b)
	prawn(b, { b.main, rgb(255, 190, 130), rgb(255, 240, 140), b.second, rgb(140, 180, 255) })
	b.rod(V(0, 0.15, -0.3), V(0, 0.42, -0.4), 0.024, b.second, { glow = true })
	-- rainbow arching over it
	local colors = { rgb(255, 90, 100), rgb(90, 200, 255) }
	local arc = { V(0, 0.19, -0.18), V(0, 0.4, 0.05), V(0, 0.13, 0.29) }
	for i = 1, #arc - 1 do
		b.rod(arc[i], arc[i + 1], 0.04, colors[i], { glow = true, t = 0.15 })
	end
end

function species.LampSnail(b)
	local skin = b.main:Lerp(b.white, 0.35)
	b.hull(V(0, 0.02, 0.1), V(0.34, 0.5, 0.5))
	-- foot and head
	b.ball(V(0, -0.27, 0.02), V(0.3, 0.15, 0.72), skin, { tail = true })
	b.ball(V(0, -0.15, -0.26), V(0.27, 0.3, 0.26), skin)
	b.ball(V(0, -0.19, -0.385), V(0.09, 0.035, 0.04), b.black)
	for _, x in { 1, -1 } do
		b.rod(V(x * 0.07, -0.05, -0.29), V(x * 0.12, 0.09, -0.36), 0.045, skin)
	end
	b.eyes(V(0.12, 0.13, -0.37), 0.15, V(0.45, 0, -0.9))
	-- spiral shell
	b.ball(V(0, 0.02, 0.1), V(0.32, 0.52, 0.52), b.main)
	b.ball(V(0, 0.04, 0.13), V(0.36, 0.34, 0.34), b.dark)
	b.ball(V(0, 0.06, 0.15), V(0.4, 0.2, 0.2), b.main)
	b.ball(V(0, 0.07, 0.16), V(0.43, 0.08, 0.08), b.second, { glow = true })
	-- the lantern it never switches off
	b.disc(V(0, 0.28, 0.08), 0.16, 0.035, Vector3.yAxis, rgb(60, 50, 40))
	b.ball(V(0, 0.36, 0.08), V(0.13, 0.15, 0.13), b.second, { neon = true })
	b.disc(V(0, 0.44, 0.08), 0.17, 0.035, Vector3.yAxis, rgb(60, 50, 40))
	b.rod(V(0, 0.45, 0.08), V(0, 0.5, 0.08), 0.03, rgb(60, 50, 40))
end

return function(b: any)
	species[b.id](b)
end
