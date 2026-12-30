-- The bottom of the Midnight Trench: a black canyon around a dark lake, with a dive deck in an air dome.
local WorldKit = require(script.Parent.Parent.WorldKit)
local Kit = require(script.Parent.TrenchKit)

local rgb = Kit.rgb
local ROCK, ROCK_LIGHT, METAL = rgb(14, 16, 30), rgb(26, 30, 52), rgb(92, 104, 150)
local BLUE, CYAN, PINK = rgb(70, 96, 255), rgb(56, 220, 255), rgb(214, 84, 255)
local LIME, AMBER = rgb(96, 255, 176), rgb(255, 190, 60)
local GLOWS = { BLUE, CYAN, LIME, PINK }

local HALF = 146 -- inner half size of the cave
local TOP = 124 -- ceiling above the water
local FLOOR = 40 -- lake depth

local TrenchDeep = {}

local function lightAt(folder, at: Vector3, color: Color3, range: number, brightness: number)
	local holder = Kit.decor(folder, CFrame.new(at), Vector3.one * 0.5, color)
	holder.Transparency = 1
	WorldKit.light(holder, color, range, brightness)
end

local function shell(folder, origin: Vector3, random: Random)
	WorldKit.fill(
		CFrame.new(origin - Vector3.new(0, FLOOR + 6, 0)),
		Vector3.new(HALF * 2, 12, HALF * 2),
		Enum.Material.Basalt
	)
	WorldKit.fill(
		CFrame.new(origin - Vector3.new(0, FLOOR / 2, 0)),
		Vector3.new(HALF * 2, FLOOR, HALF * 2),
		Enum.Material.Water
	)
	local height = TOP + FLOOR + 16
	local middle = (TOP - FLOOR - 16) / 2
	for turn = 0, 3 do
		local wall = CFrame.new(origin) * CFrame.Angles(0, turn * math.pi / 2, 0)
		Kit.solid(
			folder,
			wall * CFrame.new(0, middle, -HALF - 8),
			Vector3.new(HALF * 2 + 32, height, 16),
			ROCK,
			Enum.Material.Slate
		)
		for index = -4, 4 do
			local x = index * 34 + random:NextNumber(-7, 7)
			if turn == 2 and math.abs(x) < 70 then
				continue -- the dive deck stands against this wall
			end
			local tall = random:NextNumber(50, TOP + FLOOR)
			local tilt = CFrame.Angles(0, random:NextNumber(-0.6, 0.6), random:NextNumber(-0.09, 0.09))
			Kit.solid(
				folder,
				wall * CFrame.new(x, tall / 2 - FLOOR, -HALF + random:NextNumber(-2, 5)) * tilt,
				Vector3.new(random:NextNumber(22, 34), tall, random:NextNumber(12, 24)),
				if index % 2 == 0 then ROCK_LIGHT else ROCK,
				Enum.Material.Slate
			)
			if index % 2 == 1 then
				Kit.solid(
					folder,
					wall
						* CFrame.new(x + 12, TOP - 6, -HALF + 14)
						* CFrame.Angles(0.5, random:NextNumber(0, 1.5), 0.5),
					Vector3.new(22, 30, 22),
					ROCK,
					Enum.Material.Slate
				)
			end
		end
	end
	Kit.solid(
		folder,
		CFrame.new(origin + Vector3.new(0, TOP + 8, 0)),
		Vector3.new(HALF * 2 + 32, 16, HALF * 2 + 32),
		ROCK,
		Enum.Material.Slate
	)
	for _ = 1, 13 do
		local at = origin + Vector3.new(random:NextNumber(-110, 110), TOP, random:NextNumber(-120, 80))
		local long = random:NextNumber(16, 44)
		Kit.decor(
			folder,
			CFrame.new(at - Vector3.new(0, long / 2, 0)) * CFrame.Angles(0, random:NextNumber(0, 3), 0),
			Vector3.new(7, long, 7),
			ROCK_LIGHT,
			Enum.Material.Slate
		)
		Kit.glow(
			folder,
			CFrame.new(at - Vector3.new(0, long + 1, 0)),
			Vector3.new(1.4, 2.6, 1.4),
			GLOWS[random:NextInteger(1, 3)]
		)
	end
	-- cracks of light on the far and side walls
	for index = 1, 12 do
		local wall = CFrame.new(origin) * CFrame.Angles(0, (index % 3 - 1) * math.pi / 2, 0)
		local x, y = random:NextNumber(-125, 125), random:NextNumber(22, 100)
		local points = { wall:PointToWorldSpace(Vector3.new(x, y, -HALF + 15)) }
		for _ = 1, 3 do
			x += random:NextNumber(-9, 9)
			y -= random:NextNumber(6, 14)
			table.insert(points, wall:PointToWorldSpace(Vector3.new(x, y, -HALF + 15)))
		end
		Kit.path(folder, points, 0.7, GLOWS[index % #GLOWS + 1], Enum.Material.Neon)
	end
end

local function plant(folder, random: Random, root: Vector3, color: Color3)
	for _ = 1, 2 do
		local tip = root
			+ Vector3.new(random:NextNumber(-5, 5), random:NextNumber(6, 16), random:NextNumber(-5, 5))
		local bend = root:Lerp(tip, 0.5) + Vector3.new(random:NextNumber(-3, 3), 1, random:NextNumber(-3, 3))
		Kit.path(folder, { root, bend, tip }, 0.45, color:Lerp(ROCK, 0.55))
		Kit.orb(folder, CFrame.new(tip), Vector3.one * random:NextNumber(1.2, 2.4), color, Enum.Material.Neon)
	end
end

local function shores(folder, origin: Vector3, random: Random)
	local islands = {
		{ -76, 62 },
		{ 78, 56 },
		{ -104, -8 },
		{ 108, -26 },
		{ -86, -92 },
		{ 36, -112 },
		{ -30, -126 },
		{ -118, 72 },
		{ 120, 82 },
	}
	for index, spot in islands do
		local at = origin + Vector3.new(spot[1], 0, spot[2])
		local wide = random:NextNumber(14, 24)
		Kit.decor(
			folder,
			CFrame.new(at) * CFrame.Angles(0.12, random:NextNumber(0, 3), 0.1),
			Vector3.new(wide, 5, wide * 0.8),
			ROCK_LIGHT,
			Enum.Material.Slate
		)
		plant(folder, random, at + Vector3.new(0, 2, 0), GLOWS[index % #GLOWS + 1])
		if index % 3 == 0 then
			lightAt(folder, at + Vector3.new(0, 12, 0), GLOWS[index % #GLOWS + 1], 48, 1.4)
		end
	end
	for index = 1, 14 do
		local at = origin + Vector3.new(random:NextNumber(-95, 95), 0.1, random:NextNumber(-100, 55))
		local pad = Kit.orb(
			folder,
			CFrame.new(at),
			Vector3.new(random:NextNumber(3, 7), 0.35, random:NextNumber(3, 7)),
			GLOWS[index % #GLOWS + 1],
			Enum.Material.Neon
		)
		pad.Transparency = 0.45
	end
end

-- The giant angler hanging in the dark at the far wall, seen from the side.
local function angler(folder, origin: Vector3)
	local base = CFrame.new(origin + Vector3.new(14, 36, -108)) * CFrame.Angles(0, 0, math.rad(-6))
	local skin, fin = rgb(54, 42, 100), rgb(88, 62, 150)
	local function at(x, y, z)
		return base:PointToWorldSpace(Vector3.new(x, y, z or 0))
	end
	local function orb(x, y, z, size, color, material, roll)
		return Kit.orb(
			folder,
			base * CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(roll or 0)),
			size,
			color,
			material
		)
	end
	-- head faces -X
	orb(4, 4, 0, Vector3.new(66, 46, 30), skin)
	orb(36, 2, 0, Vector3.new(36, 22, 18), skin)
	orb(-12, -18, 2, Vector3.new(46, 13, 24), skin, nil, -13)
	orb(-14, -8, 9, Vector3.new(34, 13, 8), rgb(120, 24, 96), Enum.Material.Neon, -6).Transparency = 0.35
	for index = 0, 6 do
		local x = -31 + index * 6
		local long = if index % 2 == 0 then 8 else 5
		Kit.bar(
			folder,
			at(x, -2 - index * 0.2, 14.5),
			at(x + 0.8, -2 - long, 15.5),
			1,
			rgb(196, 232, 255),
			Enum.Material.Neon
		)
		Kit.bar(
			folder,
			at(x + 2, -17 + index * 0.7, 14.5),
			at(x + 1.2, -17 + long + index * 0.5, 15.5),
			1,
			rgb(196, 232, 255),
			Enum.Material.Neon
		)
	end
	orb(-17, 10, 14, Vector3.new(10, 10, 4), AMBER, Enum.Material.Neon)
	orb(-18, 10, 16, Vector3.new(2, 7, 1.4), ROCK)
	Kit.path(folder, { at(-17, 17, 13), at(-8, 16, 14) }, 2.4, fin)
	-- lure on a long bent stalk
	Kit.path(folder, { at(-14, 26), at(-22, 40, 4), at(-36, 44, 10), at(-47, 34, 15) }, 1.4, fin)
	local lure = orb(-47, 30, 15, Vector3.new(7, 8, 7), rgb(170, 250, 255), Enum.Material.Neon)
	WorldKit.light(lure, CYAN, 60, 3)
	orb(-47, 30, 15, Vector3.new(13, 14, 13), CYAN, Enum.Material.Neon).Transparency = 0.75
	-- fins with glowing rays
	for index = 0, 4 do
		local root = at(2 + index * 9, 24 - index * 3)
		local tip = at(12 + index * 11, 40 - index * 4)
		Kit.bar(folder, root, tip, 1.2, fin)
		Kit.orb(folder, CFrame.new(tip), Vector3.one * 2, PINK, Enum.Material.Neon)
		local tail = at(68, 20 - index * 9)
		Kit.bar(folder, at(50, 2), tail, 2.2, fin)
		Kit.orb(folder, CFrame.new(tail), Vector3.one * 2.2, BLUE, Enum.Material.Neon)
	end
	orb(10, -6, 16, Vector3.new(20, 9, 3), fin, nil, 25)
	for index = 0, 8 do
		orb(
			-6 + index * 6,
			-9 + index * 0.7,
			15.6 - math.max(0, index - 3) * 1.5,
			Vector3.one * 2,
			CYAN,
			Enum.Material.Neon
		)
	end
	lightAt(folder, at(-20, 0, 36), BLUE, 60, 1.6)
	lightAt(folder, at(32, 8, 34), PINK, 60, 1.2)
end

-- Pairs of eyes of things that stay out of the light. Tagged so the client can let them blink or pulse.
local function watchers(folder, origin: Vector3)
	local spots = {
		{ -92, 46, -116, 7, AMBER },
		{ -58, 82, -120, 4.5, rgb(255, 72, 96) },
		{ 108, 80, -112, 5, LIME },
		{ -126, 30, -48, 5, rgb(255, 72, 96) },
		{ 126, 52, -40, 6.5, AMBER },
		{ -124, 70, 30, 4, LIME },
		{ 80, 18, -122, 3, AMBER },
	}
	for _, spot in spots do
		local at = origin + Vector3.new(spot[1], spot[2], spot[3])
		local look = CFrame.lookAt(at, origin + Vector3.new(0, 20, 90))
		local size, color = spot[4], spot[5]
		for _, side in { -1, 1 } do
			local place = look * CFrame.new(side * size * 1.1, 0, 0) * CFrame.Angles(0, 0, side * 0.3)
			local eye = Kit.orb(folder, place, Vector3.new(size, size * 0.45, 1), color, Enum.Material.Neon)
			WorldKit.tag(eye, "GlowPulse")
			Kit.orb(folder, place * CFrame.new(0, 0, -0.5), Vector3.new(size * 0.14, size * 0.42, 0.4), ROCK)
		end
		Kit.orb(
			folder,
			look * CFrame.new(0, -size * 0.2, size),
			Vector3.new(size * 5, size * 3, size * 1.6),
			rgb(8, 8, 18)
		)
	end
end

local function dome(folder, origin: Vector3)
	local middle = origin + Vector3.new(0, 4, 112)
	local radius = 60
	local function point(turn: number, lift: number): Vector3
		return middle
			+ Vector3.new(
					math.sin(turn) * math.cos(lift),
					math.sin(lift),
					-math.cos(turn) * math.cos(lift)
				)
				* radius
	end
	-- ribs from the deck up to the crown, none straight ahead so the view stays open
	for _, degrees in { -90, -56, 56, 90 } do
		local points = {}
		for step = 0, 6 do
			table.insert(points, point(math.rad(degrees), math.rad(step * 15)))
		end
		Kit.path(folder, points, 1.6, METAL, Enum.Material.Metal)
		for step = 2, 5 do
			Kit.glow(folder, CFrame.new(points[step]), Vector3.one * 2.2, CYAN)
		end
	end
	for _, lift in { 40, 65 } do
		local points = {}
		for degrees = -90, 90, 22.5 do
			table.insert(points, point(math.rad(degrees), math.rad(lift)))
		end
		Kit.path(folder, points, 0.9, METAL, Enum.Material.Metal)
	end
end

local function deck(folder, origin: Vector3)
	local function at(x, y, z)
		return origin + Vector3.new(x, y, z)
	end
	local wood = rgb(120, 98, 112)
	Kit.deck(folder, CFrame.new(at(0, 4, 112)), 88, 64, wood, CYAN)
	for _, x in { -36, 0, 36 } do
		for _, z in { 86, 136 } do
			Kit.solid(folder, CFrame.new(at(x, -19, z)), Vector3.new(5, 42, 5), METAL, Enum.Material.Metal)
		end
	end
	Kit.ramp(folder, at(-36, 4, 80.5), at(-36, -3, 68), 10, wood)
	Kit.ramp(folder, at(36, 4, 80.5), at(36, -3, 68), 10, wood)

	WorldKit.arrival(CFrame.new(at(0, 4.5, 90)), folder, "DeepArrival")
	Kit.market(folder, CFrame.lookAt(at(24, 4, 90), at(4, 4, 100)))
	Kit.shop(folder, CFrame.lookAt(at(-24, 4, 90), at(-4, 4, 100)))
	Kit.map(folder, CFrame.lookAt(at(-30, 4, 114), at(-6, 4, 104)))
	Kit.diveBell(folder, CFrame.new(at(28, 4, 118)), "MidnightTrench", false, AMBER)

	Kit.lamp(folder, at(-13, 4, 82), CYAN, true)
	Kit.lamp(folder, at(13, 4, 82), CYAN, true)
	Kit.lamp(folder, at(-42, 4, 110), BLUE, true)
	Kit.lamp(folder, at(42, 4, 110), BLUE, true)
	lightAt(folder, at(0, 22, 104), rgb(255, 208, 160), 56, 2.6)
	WorldKit.sign(
		"Midnight Trench",
		CFrame.new(at(0, 17, 140)),
		Vector3.new(24, 5, 0.6),
		rgb(24, 30, 84),
		folder
	)
end

function TrenchDeep.build(folder, origin: Vector3)
	local random = Random.new(42)
	shell(folder, origin, random)
	shores(folder, origin, random)
	angler(folder, origin)
	watchers(folder, origin)
	dome(folder, origin)
	deck(folder, origin)
	local drifting = {
		{ -52, 34, -30 },
		{ 58, 46, -44 },
		{ -84, 56, -70 },
		{ 88, 28, 10 },
		{ -74, 22, 36 },
		{ 46, 66, -20 },
		{ -28, 78, -62 },
		{ 100, 62, -84 },
		{ 66, 20, 58 },
	}
	for index, spot in drifting do
		Kit.jellyfish(
			folder,
			origin + Vector3.new(spot[1], spot[2], spot[3]),
			random:NextNumber(2.6, 5.5),
			GLOWS[index % #GLOWS + 1]
		)
	end
end

return TrenchDeep
