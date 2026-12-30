-- Long wavy swimmers, built from a chain of beads along a path.
local V = Vector3.new
local rgb = Color3.fromRGB

local COUNT = 8

local function wave(amp: number, lift: number)
	return function(t: number): Vector3
		return V(0, math.sin(t * math.pi * 2.3) * amp * (0.4 + t * 0.6) + lift * (1 - t), -0.34 + t * 0.78)
	end
end

local function chain(b: any, path: any, thick: number, opts: any?): { Vector3 }
	local o = opts or {}
	local count = o.count or COUNT
	local points = {}
	for i = 1, count do
		local t = i / count
		local at, after = path(t), path(t - 0.08)
		points[i] = at
		local d = thick * (1 - t * 0.55)
		local dir = after - at
		b.ball(at, V(d * (o.flat or 1), d, math.max(d, dir.Magnitude * 1.7)), b.main, {
			rot = CFrame.lookAt(Vector3.zero, dir.Unit),
			t = o.t,
			tail = i >= count - 1,
		})
	end
	return points
end

local function head(b: any, at: Vector3, d: number, eye: number, lid: Color3?)
	b.hull(at, V(d, d, d * 1.25))
	b.ball(at, V(d, d, d * 1.25), b.main)
	b.ball(at + V(0, -d * 0.2, -d * 0.1), V(d * 0.92, d * 0.6, d * 1.05), b.second)
	b.eyes(at + V(d * 0.33, d * 0.18, -d * 0.28), eye, V(0.75, 0.1, -0.65), lid)
end

local function tailFin(b: any, at: Vector3, size: number, color: Color3, opts: any?)
	local o = opts or {}
	o.tail = true
	b.tri(at, at + V(0, size, 0.13), at + V(0, -size * 0.8, 0.13), 0.035, color, o)
end

local function mouth(b: any, at: Vector3, d: number)
	b.ball(at + V(0, -d * 0.18, -d * 0.6), V(d * 0.4, 0.028, 0.05), b.black)
end

local species = {}

function species.RainRibbon(b)
	local path = wave(0.12, 0)
	local points = chain(b, path, 0.17)
	head(b, V(0, 0.02, -0.36), 0.23, 0.15)
	mouth(b, V(0, 0.02, -0.36), 0.23)
	-- flowing ribbon along the back
	for i = 1, 7 do
		local p, q = points[i], points[i + 1]
		b.tri(p + V(0, 0.04, 0), q + V(0, 0.04, 0), p + V(0, 0.19 - i * 0.012, 0.07), 0.022, b.second, {
			glow = true,
			t = 0.15,
		})
	end
	tailFin(b, points[COUNT], 0.15, b.second, { glow = true })
	-- raindrops
	for _, i in { 3, 6 } do
		b.ball(points[i] + V(0, -0.17, 0), V(0.05, 0.075, 0.05), b.second, { glow = true })
	end
end

function species.KelpKnot(b)
	-- the body ties one loop in itself
	local function path(t: number): Vector3
		if t <= 0.25 then
			return V(0, -0.06, -0.34 + t * 1.2)
		elseif t < 0.85 then
			local a = (t - 0.25) / 0.6 * math.pi * 2
			return V(0.02 * math.sin(a), 0.1 - math.cos(a) * 0.16, math.sin(a) * 0.16 + (t - 0.25) * 0.2)
		end
		return V(0, -0.06, 0.12 + (t - 0.85) * 2)
	end
	local points = chain(b, path, 0.15, { count = 10 })
	head(b, V(0, -0.05, -0.38), 0.23, 0.15)
	mouth(b, V(0, -0.05, -0.38), 0.23)
	tailFin(b, points[10], 0.14, b.second)
	b.tri(V(0, 0.05, -0.38), V(0, 0.05, -0.27), V(0, 0.22, -0.2), 0.025, b.second)
end

function species.ThunderNewt(b)
	local path = wave(0.08, 0.02)
	local points = chain(b, path, 0.2)
	local at = V(0, 0.05, -0.34)
	head(b, at, 0.28, 0.17)
	for _, x in { 1, -1 } do
		-- frilly gills and stubby legs
		for k, tip in { V(0.21, 0.19, -0.16), V(0.23, 0.0, -0.14) } do
			b.rod(
				V(x * 0.1, 0.07 - k * 0.03, -0.27),
				V(x * tip.X, tip.Y, tip.Z),
				0.03,
				b.second,
				{ glow = true }
			)
		end
		for _, i in { 2, 6 } do
			local from = points[i]
			b.rod(from, from + V(x * 0.12, -0.14, -0.03), 0.045, b.main)
		end
	end
	for i = 2, 6, 2 do
		local p = points[i]
		b.tri(
			p + V(0, 0.05, -0.04),
			p + V(0, 0.07, 0.07),
			p + V(0, 0.23, 0.02),
			0.035,
			b.second,
			{ glow = true }
		)
	end
	tailFin(b, points[COUNT], 0.17, b.second, { glow = true })
end

function species.RazorRibbon(b)
	local path = wave(0.06, 0)
	local points = chain(b, path, 0.19, { flat = 0.45 })
	local at = V(0, 0.01, -0.33)
	head(b, at, 0.2, 0.15, b.second)
	-- blade snout
	b.tri(V(0, 0.07, -0.4), V(0, -0.06, -0.4), V(0, -0.03, -0.57), 0.04, b.main)
	for i = 2, 6, 2 do
		local p = points[i]
		b.tri(p + V(0, 0.05, -0.05), p + V(0, 0.04, 0.06), p + V(0, 0.22 - i * 0.012, 0.13), 0.022, b.second)
		b.ball(p + V(0, 0.005, 0), V(0.1, 0.022, 0.07), b.glow, { glow = true })
	end
	tailFin(b, points[COUNT], 0.2, b.second)
	b.tri(V(0, -0.05, -0.24), V(0, -0.06, -0.12), V(0, -0.2, -0.08), 0.025, b.second)
end

function species.GlassEel(b)
	local path = wave(0.13, -0.02)
	local points = chain(b, path, 0.18, { t = 0.45 })
	local at = V(0, -0.02, -0.36)
	head(b, at, 0.24, 0.17)
	-- you can see its spine
	for i = 2, 6, 2 do
		b.ball(points[i], 0.048, b.white, { glow = true, tail = i >= COUNT - 1 })
	end
	tailFin(b, points[COUNT], 0.13, rgb(205, 235, 255), { t = 0.4 })
end

return function(b: any)
	species[b.id](b)
end
