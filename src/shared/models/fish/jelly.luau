-- Jellyfish: a dome with a face and tentacles below. Height is its length.
local V = Vector3.new
local rgb = Color3.fromRGB

local function dome(b: any, w: number, h: number, t: number?, plain: boolean?)
	b.hull(V(0, 0.22, 0), V(w, h, w), "front")
	b.ball(V(0, 0.22, 0), V(w, h, w), b.main, { t = t })
	b.eyes(V(0.13, 0.21, -w * 0.43), 0.17, V(0.25, 0, -1))
	b.ball(V(0, 0.11, -w * 0.47), V(0.08, 0.045, 0.04), b.black)
	if not plain then
		for _, x in { 1, -1 } do
			b.ball(V(x * 0.23, 0.13, -w * 0.38), V(0.08, 0.045, 0.05), b.second)
		end
	end
end

-- wavy tentacle from the rim downwards
local function tentacle(
	b: any,
	angle: number,
	radius: number,
	long: number,
	thick: number,
	color: Color3,
	opts: any?
)
	local out = V(math.sin(angle), 0, math.cos(angle))
	local last = out * radius + V(0, 0.08, 0)
	local steps = (opts and opts.steps) or 3
	for i = 1, steps do
		local at = out * (radius + (if i % 2 == 1 then 0.08 else -0.01)) + V(0, 0.08 - long * i / steps, 0)
		b.rod(last, at, thick * (1 - i * 0.18), color, opts)
		last = at
	end
	return last
end

local species = {}

-- a paper lantern made of sunset
function species.LagoonLantern(b)
	dome(b, 0.64, 0.46, nil, true)
	for _, turn in { 40, 90, 140 } do
		b.ball(V(0, 0.22, 0), V(0.66, 0.475, 0.035), b.second, {
			rot = CFrame.Angles(0, math.rad(turn + (if turn == 90 then 0 else 0)), 0),
			glow = true,
		})
	end
	b.disc(V(0, 0.45, 0), 0.22, 0.06, Vector3.yAxis, b.dark)
	b.rod(V(0, 0.47, 0), V(0, 0.55, 0), 0.03, b.dark)
	b.disc(V(0, 0.055, 0), 0.4, 0.055, Vector3.yAxis, b.dark)
	b.ball(V(0, 0.0, 0), 0.14, rgb(255, 245, 180), { neon = true })
	for i = 0, 3 do
		local tip = tentacle(b, math.rad(45 + i * 90), 0.16, 0.45, 0.045, b.second, { steps = 2 })
		b.ball(tip, 0.07, b.glow, { glow = true })
	end
end

function species.VoidJelly(b)
	dome(b, 0.62, 0.46, 0.25, true)
	b.disc(V(0, 0.09, 0), 0.7, 0.04, Vector3.yAxis, b.second, { glow = true, t = 0.2 })
	-- tiny stars floating inside
	for _, star in { V(0.14, 0.36, -0.2), V(-0.19, 0.3, -0.19), V(0.0, 0.41, -0.12), V(0.27, 0.24, -0.08) } do
		b.ball(star, 0.045, b.white, { neon = true })
	end
	for i = 0, 4 do
		local long = if i % 2 == 0 then 0.55 else 0.38
		tentacle(b, math.rad(36 + i * 72), 0.2, long, 0.042, if i % 2 == 0 then b.second else b.main, {
			glow = i % 2 == 0,
		})
	end
end

-- sings: sound rings ripple out below and above it
function species.EchoJelly(b)
	dome(b, 0.6, 0.42)
	b.ball(V(0, 0.43, 0), V(0.34, 0.18, 0.34), b.second, { glow = true })
	for i, ring in { { -0.04, 0.4 }, { -0.19, 0.5 }, { -0.34, 0.6 } } do
		local y, d = ring[1], ring[2]
		b.disc(V(0, y, 0), d, 0.022, Vector3.yAxis, if i == 2 then b.main else b.second, {
			t = 0.45 + i * 0.1,
			glow = true,
		})
	end
	for i = 0, 3 do
		tentacle(b, math.rad(45 + i * 90), 0.12, 0.52, 0.05, b.second)
	end
	-- a singing note
	b.ball(V(0.38, 0.3, -0.2), V(0.09, 0.07, 0.07), b.second, { glow = true })
	b.rod(V(0.42, 0.31, -0.2), V(0.42, 0.48, -0.2), 0.022, b.second, { glow = true })
	b.rod(V(0.42, 0.48, -0.2), V(0.49, 0.43, -0.2), 0.035, b.second, { glow = true })
end

return function(b: any)
	species[b.id](b)
end
