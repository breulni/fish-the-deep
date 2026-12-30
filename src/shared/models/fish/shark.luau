-- Sharks: long body, tall fin, crescent tail.
local V = Vector3.new
local rgb = Color3.fromRGB

local function body(b: any, w: number, h: number)
	b.hull(V(0, 0, -0.06), V(w, h, 0.72))
	b.ball(V(0, 0, -0.06), V(w, h, 0.72), b.main)
	b.ball(V(0, -h * 0.2, -0.09), V(w * 1.04, h * 0.6, 0.62), b.second)
end

local function tail(b: any, up: number, down: number, color: Color3)
	b.ball(V(0, 0.01, 0.3), V(0.08, 0.11, 0.22), b.main, { tail = true })
	b.tri(V(0, 0.0, 0.34), V(0, up, 0.54), V(0, 0.02, 0.44), 0.04, color, { tail = true })
	b.tri(V(0, 0.0, 0.34), V(0, -down, 0.49), V(0, 0.0, 0.44), 0.04, color, { tail = true })
end

local function fins(b: any, w: number, top: number, color: Color3)
	b.tri(V(0, 0.12, -0.14), V(0, 0.11, 0.1), V(0, top, 0.09), 0.045, color)
	b.pair(V(w * 0.4, -0.07, -0.1), V(w * 0.4, -0.07, 0.07), V(w * 0.5 + 0.2, -0.2, 0.11), 0.035, color)
end

-- grin with teeth on both sides
local function teeth(b: any, y: number, z: number, x: number, count: number)
	for _, m in { 1, -1 } do
		b.rod(V(m * 0.01, y, z - 0.04), V(m * x, y + 0.02, z + 0.11), 0.028, b.black)
		for i = 1, count do
			local t = (i - 0.6) / count
			local at = V(m * (0.015 + (x - 0.008) * t), y + t * 0.02, z - 0.04 + 0.15 * t)
			b.tri(at + V(0, 0, -0.016), at + V(0, 0, 0.016), at + V(m * 0.006, -0.045, 0), 0.02, b.white)
		end
	end
end

local species = {}

function species.CoralKing(b)
	local gold = rgb(255, 208, 60)
	body(b, 0.3, 0.38)
	b.eyes(V(0.11, 0.07, -0.29), 0.15, V(0.75, 0.05, -0.65), b.main)
	teeth(b, -0.07, -0.35, 0.14, 2)
	tail(b, 0.29, 0.2, b.main)
	fins(b, 0.3, 0.33, b.main)
	-- crown grown from coral
	b.disc(V(0, 0.19, -0.19), 0.2, 0.055, Vector3.yAxis, gold)
	for i, spot in { V(0, 0.36, -0.28), V(0.11, 0.33, -0.2), V(-0.11, 0.33, -0.2), V(0, 0.33, -0.09) } do
		local base = V(spot.X * 0.7, 0.2, -0.19 + (spot.Z + 0.19) * 0.7)
		b.rod(base, spot, 0.038, gold)
		b.ball(spot, 0.06, if i == 1 then rgb(80, 220, 255) else b.second)
	end
	-- royal coral beard and cape
	for _, x in { 1, -1 } do
		b.rod(V(x * 0.07, -0.15, -0.26), V(x * 0.11, -0.31, -0.22), 0.03, b.second)
	end
	b.tri(V(0, 0.13, 0.12), V(0, 0.08, 0.24), V(0, 0.27, 0.24), 0.035, b.second)
end

-- sneaky: half closed eyes and shadow stripes
function species.ShadeStalker(b)
	body(b, 0.25, 0.31)
	b.eyes(V(0.09, 0.05, -0.29), 0.14, V(0.75, 0.05, -0.65), b.dark)
	for _, x in { 1, -1 } do
		b.rod(V(x * 0.08, 0.14, -0.37), V(x * 0.17, 0.11, -0.24), 0.035, b.black)
	end
	b.tri(V(0, 0.07, -0.37), V(0, -0.04, -0.37), V(0, 0.0, -0.5), 0.09, b.main)
	teeth(b, -0.07, -0.33, 0.12, 1)
	tail(b, 0.34, 0.13, b.dark)
	fins(b, 0.25, 0.27, b.dark)
	for i = 0, 1 do
		for _, x in { 1, -1 } do
			local z = -0.07 + i * 0.13
			b.rod(b.side(0.11, z, 0) * V(x, 1, 1), b.side(-0.02, z + 0.05, 0) * V(x, 1, 1), 0.035, b.dark)
		end
	end
	b.tri(V(0, 0.1, 0.16), V(0, 0.07, 0.24), V(0, 0.18, 0.27), 0.03, b.dark)
end

-- hammerhead
function species.HammerNight(b)
	body(b, 0.24, 0.32)
	b.ball(V(0, 0.02, -0.39), V(0.6, 0.13, 0.17), b.main)
	b.eyes(V(0.29, 0.03, -0.42), 0.15, V(0.65, 0, -0.75), b.main)
	for _, x in { 1, -1 } do
		b.rod(V(x * 0.21, 0.1, -0.4), V(x * 0.32, 0.12, -0.39), 0.03, b.second, { glow = true })
		for i = 0, 1 do
			local z = -0.13 + i * 0.07
			b.rod(
				b.side(0.05, z, 0) * V(x, 1, 1),
				b.side(-0.02, z, 0) * V(x, 1, 1),
				0.016,
				b.second,
				{ glow = true }
			)
		end
	end
	teeth(b, -0.09, -0.32, 0.11, 1)
	tail(b, 0.3, 0.17, b.main)
	fins(b, 0.24, 0.38, b.main)
	b.tri(V(0, 0.22, 0.02), V(0, 0.22, 0.09), V(0, 0.38, 0.09), 0.055, b.second, { glow = true })
end

function species.RubyReaper(b)
	body(b, 0.27, 0.34)
	b.eyes(V(0.1, 0.06, -0.29), 0.15, V(0.75, 0.05, -0.65), b.dark)
	b.tri(V(0, 0.09, -0.36), V(0, -0.03, -0.36), V(0, 0.04, -0.51), 0.08, b.main)
	teeth(b, -0.07, -0.34, 0.13, 3)
	-- scythe fin and scythe tail
	b.tri(V(0, 0.14, -0.13), V(0, 0.13, 0.02), V(0, 0.38, 0.08), 0.045, b.main)
	b.tri(V(0, 0.38, 0.08), V(0, 0.3, 0.05), V(0, 0.34, 0.27), 0.03, b.second, { glow = true })
	tail(b, 0.36, 0.22, b.second)
	b.pair(V(0.1, -0.08, -0.12), V(0.1, -0.08, 0.02), V(0.34, -0.21, 0.19), 0.03, b.main)
	-- rubies down the back
	for i = 0, 2 do
		local z = 0.05 + i * 0.09
		local at = V(0, 0.17 - i * 0.035, z)
		b.block(
			at,
			V(0.065, 0.065, 0.065),
			rgb(255, 30, 90),
			{ glow = true, rot = CFrame.Angles(math.rad(45), 0, math.rad(20)) }
		)
	end
end

return function(b: any)
	species[b.id](b)
end
