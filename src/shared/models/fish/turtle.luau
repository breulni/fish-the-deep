-- Turtles with something worth looking at on their backs.
local V = Vector3.new
local rgb = Color3.fromRGB

local SKIN_Y = -0.08

local function turtle(b: any, skin: Color3, shell: Color3, lid: Color3?)
	b.hull(V(0, 0.01, 0.04), V(0.62, 0.36, 0.6), "top")
	b.ball(V(0, 0.01, 0.04), V(0.62, 0.36, 0.6), shell)
	b.disc(V(0, -0.05, 0.04), 0.67, 0.07, Vector3.yAxis, b.second)
	b.ball(V(0, -0.1, 0.03), V(0.54, 0.13, 0.52), b.second)
	b.ball(V(0, SKIN_Y + 0.02, -0.33), V(0.27, 0.26, 0.27), skin)
	b.eyes(V(0.085, 0.01, -0.42), 0.14, V(0.55, 0.05, -0.85), lid)
	b.ball(V(0, -0.11, -0.455), V(0.1, 0.028, 0.05), b.black)
	for _, x in { 1, -1 } do
		b.ball(V(x * 0.34, -0.12, -0.15), V(0.32, 0.055, 0.17), skin, {
			rot = CFrame.Angles(0, x * math.rad(-30), x * math.rad(-16)),
		})
		b.ball(V(x * 0.28, -0.12, 0.27), V(0.2, 0.05, 0.13), skin, {
			rot = CFrame.Angles(0, x * math.rad(35), x * math.rad(-12)),
		})
	end
	b.ball(V(0, -0.08, 0.38), V(0.08, 0.07, 0.16), skin, { tail = true })
end

-- shell plates lying on the dome
local function plates(b: any, color: Color3, list: { { number } }, d: number)
	for _, p in list do
		local x, z = p[1], p[2]
		local dx, dz = x / 0.31, (z - 0.04) / 0.3
		local y = 0.01 + 0.18 * math.sqrt(math.max(0.05, 1 - dx * dx - dz * dz))
		local normal = V(x / 0.31 ^ 2, (y - 0.01) / 0.18 ^ 2, (z - 0.04) / 0.3 ^ 2)
		b.disc(V(x, y - 0.012, z), d, 0.035, normal, color)
	end
end

local species = {}

function species.PaddleTurtle(b)
	local skin = b.main:Lerp(b.white, 0.25)
	turtle(b, skin, b.main, b.main)
	plates(
		b,
		b.second,
		{ { 0, 0.04 }, { 0.17, -0.06 }, { -0.17, -0.06 }, { 0.17, 0.15 }, { -0.17, 0.15 } },
		0.15
	)
	for _, x in { 1, -1 } do
		-- broad wooden-looking paddle tips
		b.ball(V(x * 0.48, -0.16, -0.23), V(0.17, 0.04, 0.24), b.second, {
			rot = CFrame.Angles(0, x * math.rad(-30), x * math.rad(-16)),
		})
	end
end

function species.ElderShell(b)
	local skin = b.main:Lerp(rgb(190, 200, 150), 0.45)
	turtle(b, skin, b.main)
	local beard = rgb(240, 240, 225)
	for _, x in { 1, -1 } do
		-- old bushy brows
		b.ball(V(x * 0.1, 0.085, -0.44), V(0.13, 0.042, 0.06), beard, {
			rot = CFrame.Angles(0, 0, x * math.rad(-20)),
		})
	end
	b.tri(V(-0.08, -0.13, -0.43), V(0.08, -0.13, -0.43), V(0, -0.26, -0.39), 0.05, beard)
	-- the small forest
	local bark = rgb(120, 84, 50)
	local function tree(x: number, z: number, h: number, d: number, leaf: Color3)
		b.rod(V(x, 0.12, z), V(x, 0.12 + h, z), 0.045, bark)
		b.ball(V(x, 0.14 + h, z), V(d, d * 0.85, d), leaf)
		b.ball(V(x + 0.02, 0.14 + h + d * 0.4, z - 0.01), d * 0.6, leaf:Lerp(b.second, 0.3))
	end
	tree(0, 0.08, 0.2, 0.22, rgb(78, 160, 70))
	tree(0.17, -0.04, 0.12, 0.15, rgb(120, 180, 60))
	tree(-0.17, 0.18, 0.11, 0.16, rgb(60, 130, 70))
	for i, at in { V(-0.16, 0.18, -0.08), V(0.18, 0.17, 0.2), V(-0.02, 0.19, -0.15) } do
		b.ball(at, 0.055, if i == 2 then rgb(255, 120, 150) else b.second, { glow = true })
	end
	b.rod(V(0.06, 0.15, 0.25), V(0.06, 0.22, 0.25), 0.03, beard)
	b.ball(V(0.06, 0.23, 0.25), V(0.1, 0.05, 0.1), rgb(230, 80, 60))
end

-- carries a crystal cave
function species.OpalTitan(b)
	local skin = b.main:Lerp(b.second, 0.2):Lerp(b.black, 0.12)
	turtle(b, skin, b.main)
	plates(b, b.second, { { 0.2, -0.05 }, { -0.2, -0.05 }, { 0.2, 0.19 }, { -0.2, 0.19 } }, 0.14)
	local stone = rgb(150, 160, 195)
	b.ball(V(0, 0.2, 0.08), V(0.38, 0.3, 0.34), stone)
	b.ball(V(0, 0.18, -0.085), V(0.19, 0.18, 0.05), rgb(34, 24, 60))
	local function opal(base: Vector3, tip: Vector3, color: Color3)
		b.tri(base + V(-0.045, 0, 0), base + V(0.045, 0, 0), tip, 0.05, color, { glow = true, t = 0.1 })
	end
	opal(V(0.05, 0.31, 0.08), V(0.08, 0.53, 0.1), b.second)
	opal(V(-0.09, 0.29, 0.1), V(-0.17, 0.45, 0.14), rgb(150, 240, 255))
	opal(V(0.11, 0.26, 0.17), V(0.24, 0.39, 0.23), rgb(200, 170, 255))
	opal(V(-0.02, 0.29, 0.19), V(-0.04, 0.44, 0.29), b.second)
	-- crystals hanging in the cave mouth
	for _, x in { -0.05, 0.05 } do
		b.tri(
			V(x - 0.025, 0.26, -0.115),
			V(x + 0.025, 0.26, -0.115),
			V(x, 0.18, -0.115),
			0.025,
			rgb(150, 240, 255),
			{
				neon = true,
			}
		)
	end
end

return function(b: any)
	species[b.id](b)
end
