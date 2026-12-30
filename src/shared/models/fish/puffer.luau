-- Round fish with big faces.
local V = Vector3.new
local rgb = Color3.fromRGB

local CENTER = V(0, -0.02, -0.04)

local function ballBody(b: any, d: number, belly: Color3)
	b.hull(CENTER, V(d * 0.95, d, d))
	b.ball(CENTER, V(d * 0.95, d, d), b.main)
	b.ball(CENTER + V(0, -d * 0.17, -d * 0.05), V(d * 0.9, d * 0.68, d * 0.94), belly)
end

local function fins(b: any, color: Color3, glow: boolean?)
	b.ball(V(0, -0.02, 0.33), V(0.07, 0.1, 0.14), b.main, { tail = true })
	b.tri(
		V(0, -0.02, 0.36),
		V(0, 0.15, 0.5),
		V(0, -0.17, 0.5),
		0.04,
		color,
		{ tail = true, glow = glow, full = true }
	)
	for _, x in { 1, -1 } do
		b.ball(V(x * 0.35, -0.08, 0.02), V(0.035, 0.14, 0.18), color, {
			rot = CFrame.Angles(math.rad(20), x * math.rad(35), 0),
		})
	end
end

local function eyes(b: any, d: number, lid: Color3?)
	b.eyes(V(0.15, 0.08, -0.285), d, V(0.4, 0.05, -0.9), lid)
end

-- little cones poking out in the given directions
local function spikes(b: any, dirs: { Vector3 }, long: number, color: Color3, alt: Color3?, opts: any?)
	for i, dir in dirs do
		local u = dir.Unit
		for k, x in { 1, -1 } do
			if k == 1 or math.abs(u.X) > 0.05 then
				local d = V(u.X * x, u.Y, u.Z)
				local base = CENTER + d * 0.33
				b.rod(base, base + d * long, 0.038, if alt and i % 2 == 0 then alt else color, opts)
				b.ball(base + d * long, 0.044, if alt and i % 2 == 0 then alt else color, opts)
			end
		end
	end
end

local species = {}

function species.BubblePuff(b)
	ballBody(b, 0.7, b.second)
	eyes(b, 0.21)
	fins(b, b.second)
	b.ball(V(0, -0.1, -0.38), 0.09, b.main)
	b.ball(V(0, -0.1, -0.425), 0.04, b.black)
	for _, x in { 1, -1 } do
		b.ball(V(x * 0.22, -0.07, -0.31), V(0.1, 0.055, 0.05), rgb(255, 120, 150))
	end
	spikes(b, { V(0.4, 1, 0.1), V(1, 0.2, 0.4), V(0, 1, 0.7) }, 0.055, b.second)
	-- hiccup bubbles
	local bubble = rgb(195, 240, 255)

	b.ball(V(-0.03, 0.22, -0.48), 0.11, bubble, { t = 0.5 })
	b.ball(V(0.03, 0.4, -0.43), 0.14, bubble, { t = 0.55 })
end

function species.PartyPuffer(b)
	ballBody(b, 0.68, b.light)
	eyes(b, 0.21)
	fins(b, b.second)
	-- big laugh
	b.ball(V(0, -0.14, -0.36), V(0.19, 0.1, 0.07), b.black)

	spikes(b, { V(1, 0.45, 0.1), V(1, -0.3, 0.35), V(0.6, 0.8, 0.5) }, 0.09, b.second, rgb(60, 210, 190))
	-- party hat
	local top = V(0.02, 0.52, -0.08)
	for _, x in { 1, -1 } do
		b.tri(
			V(x * 0.11, 0.28, -0.08),
			V(0, 0.29, -0.08),
			top,
			0.11,
			if x > 0 then b.second else rgb(60, 210, 190)
		)
	end
	b.ball(top, 0.08, rgb(255, 235, 90))
end

function species.OliveOwlfish(b)
	ballBody(b, 0.7, b.light:Lerp(b.second, 0.4))
	for _, x in { 1, -1 } do
		b.disc(V(x * 0.15, 0.07, -0.335), 0.3, 0.04, V(x * 0.3, 0, -1), b.second, { glow = true })
	end
	b.eyes(V(0.15, 0.07, -0.355), 0.22, V(0.3, 0, -1))
	-- beak
	b.tri(V(-0.05, -0.05, -0.39), V(0.05, -0.05, -0.39), V(0, -0.17, -0.43), 0.06, rgb(255, 150, 40))
	fins(b, b.dark)
	for _, x in { 1, -1 } do
		-- ear tufts
		b.tri(V(x * 0.09, 0.3, -0.2), V(x * 0.22, 0.22, -0.14), V(x * 0.3, 0.45, -0.17), 0.06, b.dark)
	end
	for i, spot in { V(0, -0.2, -0.36), V(0.09, -0.25, -0.32), V(-0.09, -0.25, -0.32) } do
		b.ball(spot, V(0.075, 0.035 + i * 0.002, 0.03), b.dark)
	end
end

function species.GloomGuppy(b)
	ballBody(b, 0.66, b.second:Lerp(b.main, 0.45))
	eyes(b, 0.22)
	for _, x in { 1, -1 } do
		-- worried brows
		b.rod(V(x * 0.06, 0.26, -0.36), V(x * 0.27, 0.18, -0.3), 0.035, b.black)
		-- droopy mouth
		b.rod(V(0, -0.11, -0.385), V(x * 0.1, -0.16, -0.36), 0.03, b.black)
	end
	fins(b, b.second, true)

	b.ball(V(0.23, -0.06, -0.36), V(0.05, 0.085, 0.05), b.second, { glow = true })
	b.rod(V(0, 0.28, -0.04), V(0.02, 0.42, -0.06), 0.022, b.dark)
	b.rod(V(0.02, 0.42, -0.06), V(0.12, 0.4, -0.1), 0.022, b.dark)
	b.ball(V(0.13, 0.38, -0.1), 0.065, b.glow, { glow = true })
end

function species.GeodePuffer(b)
	ballBody(b, 0.66, b.main:Lerp(b.white, 0.22))
	eyes(b, 0.2, b.dark)
	b.ball(V(0, -0.13, -0.36), V(0.11, 0.04, 0.05), b.black)
	fins(b, b.second, true)
	local rock = rgb(92, 84, 100)
	for _, lump in { V(0.25, 0.11, 0.08), V(-0.24, 0.13, 0.11), V(0.2, -0.16, 0.19), V(-0.21, -0.17, 0.16) } do
		b.ball(lump, 0.18, rock)
	end
	-- crystals bursting out of the top
	local function crystal(x: number, z: number, tip: Vector3, color: Color3)
		local base = V(x, 0.26, z)
		b.tri(base + V(-0.06, 0, 0), base + V(0.06, 0, 0), tip, 0.06, color, { glow = true })
		b.tri(base + V(0, 0, -0.06), base + V(0, 0, 0.06), tip, 0.04, color, { glow = true })
	end
	crystal(0, -0.02, V(0, 0.52, 0.0), b.second)
	crystal(0.12, 0.06, V(0.22, 0.45, 0.1), b.light:Lerp(b.second, 0.6))
	crystal(-0.11, 0.08, V(-0.2, 0.42, 0.16), b.second)
end

return function(b: any)
	species[b.id](b)
end
