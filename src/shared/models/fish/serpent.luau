-- Sea serpents: a horned head and a humped body seen side on.
local V = Vector3.new
local rgb = Color3.fromRGB

local COUNT = 12

local function path(t: number): Vector3
	return V(
		math.sin(t * math.pi * 3) * 0.04,
		math.sin(t * math.pi * 3.2 + 2.4) * 0.14 * (1 - t * 0.3),
		-0.25 + t * 0.71
	)
end

local function body(b: any, colorAt: (number) -> Color3, thick: number): { Vector3 }
	local points = {}
	for i = 1, COUNT do
		local t = i / COUNT
		local at = path(t)
		points[i] = at
		b.ball(at, thick * (1 - t * 0.6), colorAt(i), { tail = i >= COUNT - 1 })
	end
	return points
end

local function head(b: any, color: Color3, belly: Color3, lid: Color3?): Vector3
	local at = V(0, 0.2, -0.31)
	b.hull(at, V(0.25, 0.25, 0.29))
	b.ball(at, V(0.25, 0.25, 0.29), color)
	b.ball(at + V(0, -0.05, -0.11), V(0.19, 0.14, 0.21), color)
	b.ball(at + V(0, -0.1, -0.08), V(0.18, 0.08, 0.23), belly)
	b.eyes(at + V(0.085, 0.05, -0.08), 0.14, V(0.75, 0.05, -0.65), lid)
	-- neck down into the body
	b.ball(V(0, 0.13, -0.24), 0.18, color)
	return at
end

local species = {}

local RAINBOW = {
	rgb(255, 80, 110),
	rgb(255, 160, 60),
	rgb(255, 232, 80),
	rgb(90, 230, 120),
	rgb(70, 200, 255),
	rgb(160, 110, 255),
}

function species.RainbowRift(b)
	local points = body(b, function(i)
		return RAINBOW[(i + 4) % 6 + 1]
	end, 0.19)
	local at = head(b, b.main, b.second)
	-- unicorn horn and a mane in every colour
	b.tri(
		at + V(0, 0.1, -0.09),
		at + V(0, 0.11, 0.0),
		at + V(0, 0.3, -0.12),
		0.05,
		rgb(255, 240, 160),
		{ neon = true }
	)
	for i = 1, 4 do
		local base = at + V(0, 0.09 - i * 0.02, i * 0.05 - 0.02)
		b.tri(
			base + V(0, 0, -0.03),
			base + V(0, -0.02, 0.04),
			base + V(0, 0.14, 0.11),
			0.03,
			RAINBOW[i + 1],
			{ glow = true }
		)
	end
	b.ball(points[7] + V(0, 0.1, 0), 0.04, b.white, { neon = true })
	-- the far end fades into a rift
	local last = points[COUNT]
	for k = 0, 5 do
		local a, c = k * math.pi / 3, (k + 1) * math.pi / 3
		b.rod(
			last + V(0, math.sin(a) * 0.11, math.cos(a) * 0.11 + 0.03),
			last + V(0, math.sin(c) * 0.11, math.cos(c) * 0.11 + 0.03),
			0.028,
			RAINBOW[k + 1],
			{ neon = true, tail = true }
		)
	end
end

-- looks like a very old kelp stem
function species.GreenWhisper(b)
	local points = body(b, function(i)
		return if i % 2 == 0 then b.second:Lerp(b.main, 0.3) else b.second:Lerp(b.main, 0.55)
	end, 0.17)
	local at = head(b, b.second:Lerp(b.main, 0.45), b.main)
	for i = 1, 10 do
		if i % 2 == 1 then
			local p = points[i]
			local up = if (i // 2) % 2 == 0 then 1 else -1
			local tip = p + V(0, up * (0.23 - i * 0.008), 0.13)
			local base = p + V(0, up * 0.05, -0.01)
			b.tri(base, p + V(0, up * 0.19, 0.0), tip, 0.022, b.main, { glow = true })
			if i == 1 or i == 5 then
				b.tri(base, p + V(0, up * 0.07, 0.11), tip, 0.022, b.second:Lerp(b.main, 0.55))
			end
		end
	end
	for _, x in { 1, -1 } do
		-- leafy crest and long whisper whiskers
		b.tri(
			at + V(x * 0.06, 0.09, 0),
			at + V(x * 0.08, 0.06, 0.09),
			at + V(x * 0.14, 0.26, 0.14),
			0.028,
			b.main,
			{ glow = true }
		)
		b.rod(at + V(x * 0.08, -0.06, -0.18), at + V(x * 0.17, -0.16, -0.08), 0.018, b.main, { glow = true })
	end
end

function species.CrystalWyrm(b)
	local points = body(b, function(i)
		return b.main:Lerp(b.second, (i - 1) / (COUNT - 1))
	end, 0.2)
	local at = head(b, b.main, b.white, b.second)
	local clear = { glow = true, t = 0.15 }
	for _, x in { 1, -1 } do
		b.tri(
			at + V(x * 0.06, 0.08, -0.02),
			at + V(x * 0.09, 0.07, 0.06),
			at + V(x * 0.16, 0.3, 0.14),
			0.05,
			b.second,
			clear
		)
		-- wings of crystal
		local root = points[3] + V(x * 0.07, 0.04, 0)
		b.tri(root, root + V(x * 0.21, 0.31, 0.05), root + V(x * 0.17, 0.07, 0.15), 0.025, b.second, clear)
		b.tri(root, root + V(x * 0.17, 0.07, 0.15), root + V(x * 0.11, -0.02, 0.19), 0.022, b.main, clear)
	end
	for i = 3, 9, 3 do
		local p = points[i]
		b.tri(
			p + V(0, 0.04, -0.04),
			p + V(0, 0.04, 0.04),
			p + V(0, 0.19 - i * 0.008, 0.05),
			0.04,
			b.white,
			clear
		)
	end
	b.tri(
		points[COUNT],
		points[COUNT] + V(0, 0.11, 0.11),
		points[COUNT] + V(0, -0.07, 0.09),
		0.035,
		b.second,
		{
			glow = true,
			tail = true,
		}
	)
end

return function(b: any)
	species[b.id](b)
end
