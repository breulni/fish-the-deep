-- Fittings that several boats share. Positions are relative to the boat; at = CFrame with its front (-Z) to the bow.
local Props = {}

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function ring(at: CFrame, radius: number, count: number): { Vector3 }
	local points = {}
	for i = 0, count do
		local a = i / count * math.pi * 2
		table.insert(points, (at * CFrame.new(math.cos(a) * radius, math.sin(a) * radius, 0)).Position)
	end
	return points
end
Props.ring = ring

-- A ship's wheel in the XY plane of `at`, seen from +Z by the skipper.
function Props.wheel(kit: any, at: CFrame, d: number, wood: string, metal: string)
	kit:sweep(wood, ring(at, d * 0.36, 14), d * 0.07, d * 0.07)
	kit:sweep(metal, ring(at * CFrame.new(0, 0, d * 0.03), d * 0.36, 14), d * 0.025)
	for i = 0, 7 do
		local spoke = at * CFrame.Angles(0, 0, i * math.pi / 4) * CFrame.Angles(math.pi / 2, 0, 0)
		kit:lathe(wood, spoke, {
			{ d * 0.05, d * 0.03 },
			{ d * 0.2, d * 0.05 },
			{ d * 0.34, d * 0.03 },
			{ d * 0.39, d * 0.035 },
			{ d * 0.45, d * 0.05 },
			{ d * 0.5, d * 0.025 },
		}, 1)
	end
	kit:rod(wood, (at * v(0, 0, -d * 0.06)), (at * v(0, 0, d * 0.06)), d * 0.2)
	kit:rod(metal, (at * v(0, 0, -d * 0.02)), (at * v(0, 0, d * 0.09)), d * 0.1)
end

-- Wooden stand for the wheel, with a compass on top.
function Props.stand(
	kit: any,
	z: number,
	deck: number,
	wood: string,
	metal: string,
	glass: string,
	wide: number?
)
	local w = wide or 1.5
	kit:box(wood, v(w + 0.3, 0.2, 1.2), CFrame.new(0, deck + 0.1, z))
	kit:box(wood, v(w, 2.1, 0.8), CFrame.new(0, deck + 1.2, z))
	for _, side in { -1, 1 } do
		kit:box(wood, v(0.16, 2.1, 0.95), CFrame.new(side * w / 2, deck + 1.2, z))
	end
	kit:box(wood, v(w + 0.35, 0.16, 1.15), CFrame.new(0, deck + 2.32, z))
	kit:lathe(metal, CFrame.new(0, deck + 2.38, z - 0.1) * CFrame.Angles(math.pi / 2, 0, 0), {
		{ 0, 0.62 },
		{ 0.1, 0.5 },
		{ 0.3, 0.56 },
		{ 0.36, 0.6 },
	}, 1)
	kit:rod(glass, v(0, deck + 2.7, z - 0.1), v(0, deck + 2.77, z - 0.1), 0.48)
end

-- Plain bench under a seat: the plank ends exactly below the sitting surface (1.8 above the deck).
function Props.bench(kit: any, at: CFrame, wood: string, cloth: string?)
	kit:box(wood, v(2.7, 0.16, 0.72), at * CFrame.new(0, 1.62, -0.78))
	kit:box(wood, v(2.7, 0.16, 0.72), at * CFrame.new(0, 1.62, 0))
	kit:box(wood, v(2.7, 0.16, 0.72), at * CFrame.new(0, 1.62, 0.78))
	for _, side in { -1, 1 } do
		kit:box(wood, v(0.18, 1.55, 1.9), at * CFrame.new(side * 1.05, 0.77, 0))
	end
	kit:box(wood, v(2.1, 0.3, 0.14), at * CFrame.new(0, 1.35, -0.85))
	kit:box(wood, v(2.1, 0.2, 0.2), at * CFrame.new(0, 0.5, 0.1))
	if cloth then
		kit:box(cloth, v(2, 0.1, 1.9), at * CFrame.new(0, 1.74, 0.05))
	end
end

function Props.crate(kit: any, at: CFrame, size: Vector3, wood: string, frame: string)
	kit:box(wood, size * 0.96, at * CFrame.new(0, size.Y / 2, 0))
	local x, z, t = size.X / 2 - 0.06, size.Z / 2 - 0.06, 0.2
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			kit:box(frame, v(t, size.Y, t), at * CFrame.new(sx * x, size.Y / 2, sz * z))
		end
		for _, y in { t / 2, size.Y - t / 2 } do
			kit:box(frame, v(t, t, size.Z), at * CFrame.new(sx * x, y, 0))
			kit:box(frame, v(size.X, t, t), at * CFrame.new(0, y, sx * z))
		end
	end
end

function Props.barrel(kit: any, at: CFrame, height: number, wood: string, iron: string)
	local d, h = height * 0.72, height
	kit:lathe(wood, at * CFrame.Angles(math.pi / 2, 0, 0), {
		{ 0, d * 0.82 },
		{ h * 0.25, d * 0.96 },
		{ h * 0.5, d },
		{ h * 0.75, d * 0.96 },
		{ h, d * 0.82 },
	}, 2)
	for _, y in { 0.08, 0.3, 0.7, 0.92 } do
		local wide = d * (1 - 0.72 * (y - 0.5) ^ 2) + 0.05
		kit:rod(iron, at * v(0, h * y - 0.05, 0), at * v(0, h * y + 0.05, 0), wide)
	end
end

function Props.coil(kit: any, at: Vector3, d: number, rope: string)
	for i, size in { 1, 0.92, 0.75 } do
		kit:sweep(
			rope,
			ring(
				CFrame.new(at + v(0, 0.08 + (i - 1) * 0.17, 0)) * CFrame.Angles(math.pi / 2, 0, 0),
				d / 2 * size,
				11
			),
			0.17,
			0.16
		)
	end
end

function Props.cleat(kit: any, at: CFrame, metal: string)
	kit:box(metal, v(0.3, 0.2, 0.16), at * CFrame.new(0, 0.1, 0))
	kit:lathe(metal, at * CFrame.new(-0.42, 0.24, 0) * CFrame.Angles(0, -math.pi / 2, 0), {
		{ 0, 0.06 },
		{ 0.25, 0.15 },
		{ 0.6, 0.15 },
		{ 0.84, 0.06 },
	}, 2)
end

-- Oar from grip to blade.
function Props.oar(kit: any, from: Vector3, to: Vector3, wood: string)
	local way = (to - from).Unit
	kit:rod(wood, from, to, 0.2)
	kit:rod(wood, from, from + way * 0.7, 0.27)
	kit:beam(wood, to - way * 0.3, to + way * 0.6, 0.1, 0.4)
	kit:beam(wood, to + way * 0.4, to + way * 2.4, 0.08, 0.62)
end

function Props.buoy(kit: any, at: CFrame, d: number, body: string, bands: string)
	kit:sweep(body, ring(at, d * 0.38, 12), d * 0.22)
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		local mid = at * v(math.cos(a) * d * 0.38, math.sin(a) * d * 0.38, 0)
		local along = (at.UpVector * math.cos(a) - at.RightVector * math.sin(a)) * d * 0.07
		kit:rod(bands, mid - along, mid + along, d * 0.26)
	end
end

function Props.anchor(kit: any, at: CFrame, height: number, iron: string)
	local h = height
	kit:rod(iron, at * v(0, h * 0.06, 0), at * v(0, h * 0.86, 0), h * 0.08)
	kit:sweep(iron, ring(at * CFrame.new(0, h * 0.93, 0), h * 0.07, 6), h * 0.035, h * 0.035)
	kit:rod(iron, at * v(-h * 0.24, h * 0.76, 0), at * v(h * 0.24, h * 0.76, 0), h * 0.055)
	local arm = {}
	for i = -4, 4 do
		local a = i / 4 * math.rad(62)
		table.insert(arm, at * v(math.sin(a) * h * 0.4, h * 0.44 - math.cos(a) * h * 0.4, 0))
	end
	kit:sweep(iron, arm, h * 0.075, h * 0.09)
	for _, i in { 1, #arm } do
		kit:box(iron, v(h * 0.13, h * 0.13, h * 0.13), CFrame.new(arm[i]) * CFrame.Angles(0, 0, math.pi / 4))
	end
end

-- Bracket that carries a lantern: a post with a curved arm. Returns the hook position.
function Props.crook(
	kit: any,
	foot: Vector3,
	height: number,
	reach: Vector3,
	group: string,
	thick: number
): Vector3
	local top = foot + v(0, height, 0)
	kit:lathe(group, CFrame.new(foot) * CFrame.Angles(math.pi / 2, 0, 0), {
		{ 0, thick * 1.5 },
		{ height * 0.12, thick * 1.1 },
		{ height, thick * 0.85 },
	}, 2)
	local arm = {}
	for i = 0, 6 do
		local a = i / 6 * math.pi * 0.62
		table.insert(
			arm,
			top + reach * (1 - math.cos(a)) * 0.6 + v(0, math.sin(a) * reach.Magnitude * 0.45, 0)
		)
	end
	kit:sweep(group, arm, thick * 0.7)
	return arm[#arm]
end

-- A block with sheaves for ropes.
function Props.block(kit: any, at: CFrame, size: number, wood: string, iron: string)
	kit:box(wood, v(size * 0.5, size, size * 0.8), at)
	kit:rod(iron, at * v(-size * 0.32, 0, 0), at * v(size * 0.32, 0, 0), size * 0.35)
end
-- Hanging or standing ship's lantern; `foot` is the underside. A small flame, clear glass and a cage around it.
function Props.lantern(kit: any, foot: Vector3, height: number, metal: string, glass: string, flame: string)
	local h = height
	local up = CFrame.new(foot) * CFrame.Angles(math.pi / 2, 0, 0)
	kit:lathe(metal, up, {
		{ 0, h * 0.5 },
		{ h * 0.07, h * 0.5 },
		{ h * 0.08, h * 0.4 },
		{ h * 0.17, h * 0.4 },
	}, 1)
	kit:rod(glass, foot + v(0, h * 0.17, 0), foot + v(0, h * 0.62, 0), h * 0.36)
	kit:rod(flame, foot + v(0, h * 0.2, 0), foot + v(0, h * 0.48, 0), h * 0.13)
	kit:lathe(metal, up, {
		{ h * 0.62, h * 0.46 },
		{ h * 0.67, h * 0.46 },
		{ h * 0.68, h * 0.4 },
		{ h * 0.8, h * 0.2 },
		{ h * 0.88, h * 0.18 },
	}, 2)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local p = foot + v(math.cos(a) * h * 0.21, 0, math.sin(a) * h * 0.21)
		kit:rod(metal, p + v(0, h * 0.1, 0), p + v(0, h * 0.64, 0), h * 0.035)
	end
	kit:sweep(metal, ring(CFrame.new(foot + v(0, h * 0.95, 0)), h * 0.09, 6), h * 0.03, h * 0.03)
	kit:lamp(foot + v(0, h * 0.4, 0))
end

-- A layer with straight sides and round ends, seen from above.
local function oval(kit: any, group: string, at: CFrame, width: number, length: number, height: number)
	local reach = (length - width) / 2
	kit:box(group, v(width, height, reach * 2), at)
	for _, z in { -reach, reach } do
		kit:rod(group, at * v(0, -height / 2, z), at * v(0, height / 2, z), width)
	end
end

-- Outboard motor hanging on the stern; at = top of the transom, propeller towards +Z.
function Props.motor(kit: any, at: CFrame, cowl: string, band: string, metal: string, dark: string)
	local body = at * CFrame.new(0, 0, 0.75)
	for _, layer in
		{
			{ 0.35, 1.05, 1.9, 0.5 },
			{ 0.9, 1.15, 2.05, 0.62 },
			{ 1.35, 1.1, 1.95, 0.3 },
			{ 1.6, 0.98, 1.75, 0.22 },
			{ 1.78, 0.78, 1.4, 0.16 },
		}
	do
		oval(kit, cowl, body * CFrame.new(0, layer[1], 0), layer[2], layer[3], layer[4])
	end
	oval(kit, band, body * CFrame.new(0, 0.6, 0), 1.19, 2.09, 0.09)
	oval(kit, dark, body * CFrame.new(0, 0.05, 0), 0.8, 1.5, 0.2)
	kit:box(dark, v(0.36, 2.9, 0.75), body * CFrame.new(0, -1.4, 0.1))
	kit:box(dark, v(0.75, 0.07, 1.35), body * CFrame.new(0, -2.3, 0.3))
	kit:lathe(dark, body * CFrame.new(0, -2.95, -0.55), {
		{ -1.35, 0.3 },
		{ -0.7, 0.44 },
		{ -0.1, 0.44 },
		{ 0.35, 0.12 },
	}, 2)
	kit:tri(
		dark,
		body * v(0, -3.1, -0.2),
		body * v(0, -3.1, 0.5),
		body * v(0, -3.75, 0.5),
		0.08,
		Vector3.xAxis
	)
	for i = 0, 2 do
		local blade = body * CFrame.new(0, -2.95, 0.98) * CFrame.Angles(0, 0, i * math.pi * 2 / 3)
		kit:box(metal, v(0.3, 0.5, 0.05), blade * CFrame.new(0, 0.38, 0) * CFrame.Angles(0, math.rad(32), 0))
	end
	-- Clamp over the transom.
	kit:box(metal, v(0.75, 0.9, 0.12), at * CFrame.new(0, -0.35, 0.14))
	kit:box(metal, v(0.75, 0.12, 0.6), at * CFrame.new(0, 0.08, -0.08))
	for _, side in { -1, 1 } do
		kit:box(metal, v(0.12, 0.7, 0.12), at * CFrame.new(side * 0.28, -0.2, -0.34))
	end
end

return Props
