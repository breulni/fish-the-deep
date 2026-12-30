-- The classic fish. Every species picks its build and adds its own details.
local V = Vector3.new
local rgb = Color3.fromRGB

local MIRROR = V(-1, 1, 1)

local function body(b: any, w: number, h: number, len: number, belly: boolean)
	b.hull(V(0, 0, -0.04), V(w, h, len))
	b.ball(V(0, 0, -0.04), V(w, h, len), b.main)
	if belly then
		b.ball(V(0, -h * 0.2, -0.07), V(w * 1.05, h * 0.62, len * 0.82), b.second)
	end
end

local function mouth(b: any, h: number, len: number, color: Color3?)
	b.ball(V(0, -h * 0.12, -0.035 - len / 2), V(0.1, 0.045, 0.05), color or b.black)
end

local function eyes(b: any, w: number, h: number, len: number, d: number, lid: Color3?)
	b.eyes(V(w / 2 - d * 0.3, h * 0.1, -0.04 - len * 0.25), d, V(0.8, 0, -0.6), lid)
end

local function tail(b: any, kind: string, len: number, size: number, color: Color3, opts: any?)
	local o = opts or {}
	local z = len / 2 - 0.06
	b.ball(V(0, 0, z), V(0.09, 0.13, 0.2), b.main, { tail = true })
	local part = { tail = true, glow = o.glow }
	if kind == "fork" then
		b.tri(V(0, 0.02, z + 0.04), V(0, size, z + 0.22), V(0, 0, z + 0.14), 0.04, color, part)
		b.tri(V(0, -0.02, z + 0.04), V(0, -size, z + 0.22), V(0, 0, z + 0.14), 0.04, color, part)
	elseif kind == "fan" then
		b.tri(
			V(0, 0, z + 0.03),
			V(0, size, z + 0.2),
			V(0, -size, z + 0.2),
			0.04,
			color,
			{ tail = true, glow = o.glow, full = true }
		)
	else
		b.ball(V(0, 0, z + 0.13), V(0.05, size * 1.7, 0.2), color, part)
	end
end

local function dorsal(b: any, h: number, front: number, back: number, tip: number, color: Color3, opts: any?)
	b.tri(V(0, h * 0.4, front), V(0, h * 0.36, back), V(0, h / 2 + tip, back - 0.04), 0.04, color, opts)
end

local function sideFins(b: any, w: number, h: number, size: number, color: Color3)
	for _, x in { 1, -1 } do
		b.ball(V(x * (w / 2 + 0.02), -h * 0.16, -0.05), V(0.035, size * 0.62, size), color, {
			rot = CFrame.Angles(math.rad(22), x * math.rad(24), 0),
		})
	end
end

-- A thin slice slightly bigger than the body, so it reads as a stripe all the way round.
local function band(b: any, z: number, thick: number, color: Color3, opts: any?)
	local c, s = b.hullCenter, b.hullSize
	local t = (z - c.Z) / (s.Z / 2)
	local k = math.sqrt(math.max(0.05, 1 - t * t)) * 1.09
	b.ball(V(0, c.Y, z), V(s.X * k, s.Y * k, thick), color, opts)
end

local function spots(b: any, list: { { number } }, d: number, color: Color3, opts: any?)
	for _, spot in list do
		local at = b.side(spot[1], spot[2], 0)
		for _, m in { V(1, 1, 1), MIRROR } do
			b.ball(at * m, V(d * 0.5, d, d), color, opts)
		end
	end
end

-- Zigzag along both flanks, through the given (height, length) points.
local function zigzag(b: any, points: { { number } }, thick: number, color: Color3, opts: any?)
	for _, m in { V(1, 1, 1), MIRROR } do
		for i = 1, #points - 1 do
			local p, q = points[i], points[i + 1]
			b.rod(b.side(p[1], p[2], 0.006) * m, b.side(q[1], q[2], 0.006) * m, thick, color, opts)
		end
	end
end

local species = {}

function species.PebbleMinnow(b)
	body(b, 0.36, 0.42, 0.7, true)
	mouth(b, 0.42, 0.7)
	eyes(b, 0.36, 0.42, 0.7, 0.19)
	tail(b, "round", 0.7, 0.13, b.dark)
	dorsal(b, 0.42, -0.06, 0.12, 0.09, b.dark)
	sideFins(b, 0.36, 0.42, 0.14, b.dark)
	-- pebbles it pretends to be
	b.ball(V(0.03, 0.2, -0.1), V(0.14, 0.08, 0.13), rgb(128, 132, 140))
	b.ball(V(-0.07, 0.19, 0.04), V(0.11, 0.07, 0.11), rgb(176, 168, 150))
	b.ball(V(0.06, 0.18, 0.09), V(0.09, 0.06, 0.09), rgb(104, 108, 118))
end

function species.SunnySprat(b)
	body(b, 0.21, 0.29, 0.74, true)
	mouth(b, 0.29, 0.74)
	eyes(b, 0.21, 0.29, 0.74, 0.17)
	tail(b, "fork", 0.74, 0.2, b.second)
	dorsal(b, 0.29, -0.12, 0.1, 0.15, b.second)
	sideFins(b, 0.21, 0.29, 0.15, b.second)
	zigzag(b, { { 0.02, -0.14 }, { 0.02, 0.24 } }, 0.04, b.second)
	-- a little sun on the forehead
	b.ball(V(0, 0.14, -0.23), 0.06, b.white)
	b.rod(V(-0.07, 0.14, -0.23), V(0.07, 0.14, -0.23), 0.018, b.second)
	b.rod(V(0, 0.12, -0.29), V(0, 0.15, -0.17), 0.018, b.second)
end

function species.MintFin(b)
	body(b, 0.26, 0.36, 0.66, true)
	mouth(b, 0.36, 0.66)
	eyes(b, 0.26, 0.36, 0.66, 0.18)
	tail(b, "fan", 0.66, 0.27, b.light)
	b.tri(V(0, 0.14, -0.16), V(0, 0.12, 0.18), V(0, 0.45, 0.08), 0.035, b.second)
	b.tri(V(0, 0.15, -0.12), V(0, 0.15, 0.08), V(0, 0.36, 0.03), 0.045, b.main)
	b.tri(V(0, -0.14, 0.0), V(0, -0.11, 0.2), V(0, -0.34, 0.2), 0.035, b.second)
	sideFins(b, 0.26, 0.36, 0.18, b.second)
	spots(b, { { 0.07, 0.04 }, { 0.02, 0.13 } }, 0.05, b.second)
end

function species.DuskDarter(b)
	body(b, 0.22, 0.3, 0.68, true)
	eyes(b, 0.22, 0.3, 0.68, 0.17, b.dark)
	-- pointed darting nose
	b.tri(V(0, 0.08, -0.31), V(0, -0.07, -0.31), V(0, -0.02, -0.49), 0.07, b.main)
	mouth(b, 0.34, 0.66, b.second)
	tail(b, "fork", 0.68, 0.23, b.second, { glow = true })
	b.tri(V(0, 0.12, -0.14), V(0, 0.12, 0.1), V(0, 0.35, 0.22), 0.04, b.dark)
	b.tri(V(0, -0.11, 0.02), V(0, -0.09, 0.18), V(0, -0.27, 0.26), 0.04, b.dark)
	sideFins(b, 0.22, 0.3, 0.16, b.dark)
	spots(b, { { 0.02, -0.07 }, { 0.05, 0.07 }, { 0.0, 0.19 } }, 0.05, b.glow, { glow = true })
end

function species.OldCaptainCarp(b)
	local gold = rgb(255, 196, 46)
	local navy = rgb(28, 44, 92)
	local cream = rgb(248, 244, 232)
	body(b, 0.34, 0.44, 0.68, true)
	mouth(b, 0.44, 0.68, rgb(150, 40, 24))
	eyes(b, 0.34, 0.44, 0.68, 0.17, b.dark)
	tail(b, "fork", 0.68, 0.3, b.second)
	b.tri(V(0, 0.02, 0.32), V(0, 0.14, 0.52), V(0, -0.14, 0.52), 0.025, b.main, { tail = true })
	dorsal(b, 0.44, -0.02, 0.24, 0.13, b.second)
	sideFins(b, 0.34, 0.44, 0.21, b.second)
	-- captain's cap
	b.disc(V(0, 0.22, -0.17), 0.27, 0.035, V(0, 1, -0.2), navy)
	b.disc(V(0, 0.27, -0.17), 0.22, 0.09, V(0, 1, -0.2), cream)
	b.disc(V(0, 0.235, -0.17), 0.232, 0.025, V(0, 1, -0.2), gold, { mat = Enum.Material.Metal })
	b.ball(V(0, 0.275, -0.285), V(0.07, 0.07, 0.03), gold, { mat = Enum.Material.Metal })
	-- white moustache and whiskers
	for _, x in { 1, -1 } do
		b.ball(V(x * 0.07, -0.07, -0.365), V(0.13, 0.055, 0.07), cream, {
			rot = CFrame.Angles(0, 0, x * math.rad(-18)),
		})
		b.rod(V(x * 0.11, -0.08, -0.35), V(x * 0.21, -0.2, -0.3), 0.022, cream)
		b.rod(V(x * 0.21, -0.2, -0.3), V(x * 0.23, -0.19, -0.18), 0.018, cream)
	end
	-- old battle scales
	spots(b, { { 0.09, 0.0 }, { 0.01, 0.09 }, { 0.09, 0.17 } }, 0.07, gold)
end

function species.CoralChip(b)
	body(b, 0.3, 0.42, 0.66, true)
	mouth(b, 0.42, 0.66)
	eyes(b, 0.3, 0.42, 0.66, 0.18)
	tail(b, "round", 0.66, 0.15, b.main)
	sideFins(b, 0.3, 0.42, 0.15, b.second)
	local coral = b.main:Lerp(b.black, 0.12)
	b.rod(V(0, 0.18, -0.08), V(0, 0.4, -0.1), 0.055, coral)
	b.rod(V(0, 0.28, -0.09), V(0, 0.36, -0.19), 0.04, coral)
	b.rod(V(0, 0.18, 0.08), V(0, 0.37, 0.14), 0.05, coral)
	b.rod(V(0, 0.27, 0.11), V(0, 0.36, 0.06), 0.035, coral)
	for _, tip in { V(0, 0.4, -0.1), V(0, 0.36, -0.19), V(0, 0.37, 0.14), V(0, 0.36, 0.06) } do
		b.ball(tip, 0.065, b.second)
	end
end

function species.ZigzagZeb(b)
	body(b, 0.27, 0.4, 0.68, false)
	mouth(b, 0.4, 0.68, b.second)
	eyes(b, 0.27, 0.4, 0.68, 0.18)
	tail(b, "fork", 0.68, 0.22, b.second)
	-- zigzag fin, naturally
	b.tri(V(0, 0.16, -0.14), V(0, 0.18, 0.02), V(0, 0.34, -0.02), 0.045, b.second)
	b.tri(V(0, 0.18, 0.02), V(0, 0.14, 0.18), V(0, 0.31, 0.16), 0.045, b.second)
	sideFins(b, 0.27, 0.4, 0.15, b.second)
	zigzag(b, { { -0.06, -0.14 }, { 0.11, -0.01 }, { -0.08, 0.1 }, { 0.07, 0.21 } }, 0.055, b.second)
end

function species.StormStripe(b)
	body(b, 0.25, 0.37, 0.7, true)
	mouth(b, 0.37, 0.7)
	eyes(b, 0.25, 0.37, 0.7, 0.17, b.dark)
	tail(b, "fork", 0.7, 0.24, b.second, { glow = true })
	-- lightning-shaped crest
	b.tri(V(0, 0.15, -0.12), V(0, 0.16, 0.04), V(0, 0.38, 0.06), 0.045, b.second, { glow = true })
	b.tri(V(0, 0.24, 0.02), V(0, 0.16, 0.12), V(0, 0.33, 0.23), 0.045, b.second, { glow = true })
	sideFins(b, 0.25, 0.37, 0.16, b.dark)
	zigzag(
		b,
		{ { 0.09, -0.13 }, { 0.01, 0.04 }, { 0.09, 0.05 }, { -0.02, 0.24 } },
		0.05,
		b.second,
		{ glow = true }
	)
end

function species.NeonNibbler(b)
	body(b, 0.34, 0.42, 0.62, false)
	eyes(b, 0.34, 0.42, 0.62, 0.21)
	mouth(b, 0.3, 0.62)
	for _, x in { 1, -1 } do
		b.block(V(x * 0.028, -0.095, -0.355), V(0.048, 0.085, 0.025), b.white)
	end
	tail(b, "fan", 0.62, 0.2, b.second, { glow = true })
	dorsal(b, 0.42, -0.08, 0.14, 0.13, b.second, { glow = true })
	sideFins(b, 0.34, 0.42, 0.16, b.second)
	band(b, -0.03, 0.045, b.second, { glow = true })
	band(b, 0.09, 0.035, b.second, { glow = true })
	-- snack-finding lamp
	b.rod(V(0, 0.18, -0.2), V(0, 0.34, -0.33), 0.022, b.dark)
	b.ball(V(0, 0.35, -0.34), 0.075, b.second, { glow = true })
end

function species.MossBack(b)
	body(b, 0.33, 0.4, 0.72, true)
	mouth(b, 0.4, 0.72)
	eyes(b, 0.33, 0.4, 0.72, 0.17)
	tail(b, "round", 0.72, 0.13, b.dark)
	sideFins(b, 0.33, 0.4, 0.17, b.dark)
	local moss = rgb(120, 170, 60)
	b.ball(V(0.02, 0.18, -0.05), V(0.22, 0.11, 0.2), moss)
	b.ball(V(-0.03, 0.17, 0.11), V(0.2, 0.12, 0.18), b.second)
	b.ball(V(0.03, 0.14, 0.23), V(0.14, 0.09, 0.14), moss)
	-- the riding snail
	b.ball(V(0, 0.24, -0.06), V(0.07, 0.06, 0.14), rgb(255, 214, 170))
	b.ball(V(0, 0.31, -0.03), V(0.09, 0.13, 0.13), rgb(198, 112, 70))
	b.ball(V(0, 0.315, -0.03), V(0.1, 0.06, 0.06), rgb(255, 214, 170))
	b.ball(V(0, 0.31, -0.13), 0.04, b.black)
end

function species.InkPip(b)
	b.hull(V(0, 0, -0.06), V(0.42, 0.48, 0.56))
	b.ball(V(0, 0, -0.06), V(0.42, 0.48, 0.56), b.main)
	b.ball(V(0, -0.11, -0.09), V(0.4, 0.27, 0.46), b.main:Lerp(b.second, 0.25))
	b.eyes(V(0.13, 0.04, -0.25), 0.23, V(0.6, 0, -0.8))
	b.ball(V(0, -0.11, -0.335), V(0.08, 0.05, 0.05), b.second)
	tail(b, "fan", 0.62, 0.17, b.second, { glow = true })
	sideFins(b, 0.42, 0.48, 0.15, b.second)
	b.rod(V(0, 0.22, -0.12), V(0, 0.38, -0.16), 0.022, b.dark)
	b.rod(V(0, 0.38, -0.16), V(0, 0.4, -0.28), 0.022, b.dark)
	b.ball(V(0, 0.39, -0.3), 0.09, b.glow, { glow = true })
	spots(b, { { 0.09, 0.02 }, { 0.0, 0.11 } }, 0.05, b.glow, { glow = true })
end

function species.NightNeedle(b)
	body(b, 0.17, 0.22, 0.66, false)
	eyes(b, 0.17, 0.22, 0.66, 0.155)
	-- needle nose with a thread through it
	b.rod(V(0, -0.02, -0.34), V(0, -0.02, -0.56), 0.028, rgb(215, 225, 240), { mat = Enum.Material.Metal })
	b.rod(V(0, 0.015, -0.47), V(0, 0.13, -0.3), 0.012, b.second, { glow = true })
	b.rod(V(0, 0.13, -0.3), V(0, 0.2, -0.05), 0.012, b.second, { glow = true })
	b.rod(V(0, 0.2, -0.05), V(0, 0.09, 0.08), 0.012, b.second, { glow = true })
	tail(b, "fork", 0.66, 0.17, b.second, { glow = true })
	b.tri(V(0, 0.08, 0.02), V(0, 0.08, 0.2), V(0, 0.25, 0.24), 0.035, b.dark)
	b.tri(V(0, -0.08, 0.02), V(0, -0.08, 0.2), V(0, -0.25, 0.24), 0.035, b.dark)
	sideFins(b, 0.17, 0.22, 0.14, b.second)
	zigzag(b, { { 0.0, -0.1 }, { 0.0, 0.24 } }, 0.03, b.second, { glow = true })
end

function species.ShardFry(b)
	body(b, 0.24, 0.34, 0.64, true)
	mouth(b, 0.34, 0.64)
	eyes(b, 0.24, 0.34, 0.64, 0.2)
	tail(b, "fork", 0.64, 0.24, b.second, { glow = true })
	local clear = { t = 0.2, glow = true }
	b.tri(V(0, 0.14, -0.18), V(0, 0.16, -0.02), V(0, 0.36, -0.04), 0.04, b.second, clear)
	b.tri(V(0, 0.16, -0.04), V(0, 0.14, 0.11), V(0, 0.44, 0.12), 0.05, b.main, clear)
	b.tri(V(0, 0.14, 0.08), V(0, 0.1, 0.2), V(0, 0.3, 0.23), 0.035, b.second, clear)
	b.tri(V(0, -0.14, -0.02), V(0, -0.12, 0.14), V(0, -0.33, 0.13), 0.04, b.second, clear)
	sideFins(b, 0.24, 0.34, 0.15, b.second)
	spots(b, { { 0.02, 0.05 } }, 0.09, b.white, { glow = true })
end

return function(b: any)
	species[b.id](b)
end
