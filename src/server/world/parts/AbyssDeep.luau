-- The crystal cathedral at the bottom of the world: a lake, crystal columns and a sleeping crystal whale.
local WorldKit = require(script.Parent.Parent.WorldKit)
local Kit = require(script.Parent.TrenchKit)
local AbyssKit = require(script.Parent.AbyssKit)

local rgb = Kit.rgb
local VIOLET, CYAN, PINK = AbyssKit.VIOLET, AbyssKit.CYAN, AbyssKit.PINK
local COLORS = AbyssKit.COLORS
local ROCK, ROCK_LIGHT = rgb(36, 24, 68), rgb(58, 40, 100)
local BONE = rgb(112, 188, 232)

local HALF = 146
local TOP = 124
local FLOOR = 40

local AbyssDeep = {}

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
		for index = -3, 3 do
			local x = index * 42 + random:NextNumber(-6, 6)
			if turn == 2 and math.abs(x) < 70 then
				continue -- the dive deck stands against this wall
			end
			local tall = random:NextNumber(60, TOP + FLOOR)
			Kit.solid(
				folder,
				wall
					* CFrame.new(x, tall / 2 - FLOOR, -HALF + 2)
					* CFrame.Angles(0, math.pi / 4 + random:NextNumber(-0.3, 0.3), 0),
				Vector3.new(19, tall, 19),
				if index % 2 == 0 then ROCK_LIGHT else ROCK,
				Enum.Material.Slate
			)
		end
		-- crystals growing out of the walls
		for index = -2, 2, 2 do
			local at = wall * CFrame.new(index * 52 + 20, random:NextNumber(34, 96), -HALF + 6)
			local lean = CFrame.Angles(math.rad(random:NextNumber(45, 80)), 0, random:NextNumber(-0.5, 0.5))
			if not (turn == 2 and math.abs(index) < 2) then
				AbyssKit.shard(
					folder,
					at * lean,
					random:NextNumber(5, 9),
					random:NextNumber(20, 36),
					COLORS[(index + turn) % 3 + 1]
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
	for index = 1, 10 do
		local at = origin + Vector3.new(random:NextNumber(-100, 100), TOP, random:NextNumber(-125, 70))
		local hang = CFrame.new(at)
			* CFrame.Angles(math.pi, random:NextNumber(0, 1.5), random:NextNumber(-0.25, 0.25))
		AbyssKit.shard(
			folder,
			hang,
			random:NextNumber(3, 6),
			random:NextNumber(14, 34),
			COLORS[index % 3 + 1]
		)
	end
end

-- Two rows of columns and the pointed arches between them make the cave a cathedral.
local function nave(folder, origin: Vector3)
	for row, z in { -96, -38, 20 } do
		for _, side in { -1, 1 } do
			local color = COLORS[(row + (side + 1) / 2) % 3 + 1]
			local foot = origin + Vector3.new(side * 92, -18, z)
			AbyssKit.crystal(folder, CFrame.new(foot), 13, 104, color)
			Kit.solid(
				folder,
				CFrame.new(foot) * CFrame.Angles(0, 0.8, 0.1),
				Vector3.new(24, 36, 24),
				ROCK_LIGHT,
				Enum.Material.Slate
			)
			lightAt(folder, foot + Vector3.new(-side * 14, 40, 0), color, 60, 1.5)
			local points = {}
			for step = 0, 4 do
				local t = step / 4
				table.insert(
					points,
					origin + Vector3.new(side * 92 * (1 - t), 74 + 46 * math.sin(t * math.pi / 2), z)
				)
			end
			Kit.path(folder, points, 3.2, ROCK_LIGHT, Enum.Material.Slate)
			Kit.path(folder, {
				points[1] - Vector3.yAxis * 2,
				points[3] - Vector3.yAxis * 2.4,
				points[5] - Vector3.yAxis * 2,
			}, 0.6, color, Enum.Material.Neon)
		end
	end
end

-- The great window in the far wall: the first thing a new arrival looks at.
local function window(folder, origin: Vector3)
	local heart = origin + Vector3.new(0, 66, -132)
	Kit.orb(folder, CFrame.new(heart), Vector3.new(30, 30, 4), rgb(186, 156, 244), Enum.Material.Neon)
	for index = 0, 11 do
		local angle = index * math.pi / 6
		local out = Vector3.new(math.cos(angle), math.sin(angle), 0)
		local base = CFrame.lookAt(heart + out * 19, heart + out * 60) * CFrame.Angles(-math.pi / 2, 0, 0)
		AbyssKit.shard(folder, base, 7, if index % 2 == 0 then 30 else 20, COLORS[index % 3 + 1])
	end
	lightAt(folder, heart + Vector3.new(0, 0, 16), rgb(190, 160, 255), 60, 2.5)
end

local function beams(folder, origin: Vector3)
	for index, spot in
		{ { -54, -74, 0.2 }, { 40, -96, -0.14 }, { 68, -10, -0.24 }, { -70, 24, 0.18 }, { 6, -54, 0.06 } }
	do
		local turn = CFrame.Angles(0, 0, spot[3])
		for _, wide in { 7, 13 } do
			local beam = Kit.glow(
				folder,
				CFrame.new(origin + Vector3.new(spot[1], TOP / 2, spot[2]))
					* turn
					* CFrame.Angles(0, 0, math.pi / 2),
				Vector3.new(TOP + 8, wide, wide),
				COLORS[index % 3 + 1]:Lerp(Color3.new(1, 1, 1), 0.35),
				if wide == 7 then 0.91 else 0.95
			)
			beam.Shape = Enum.PartType.Cylinder
		end
	end
end

-- The sleeping whale: a curled crystal skeleton half sunk in the lake, head to the left.
local function whale(folder, origin: Vector3)
	local function spine(t: number): Vector3
		-- t 0 at the neck, 1 at the tail tip
		local x = -20 + 92 * t
		local y = 17 * math.sin(math.pi * math.min(t * 1.25, 1)) + 6 - 2 * t + 20 * math.max(t - 0.8, 0) * 5
		local z = -46 - 22 * math.sin(math.pi * t) + 34 * t * t
		return origin + Vector3.new(x, y, z)
	end
	local points = {}
	for step = 0, 16 do
		table.insert(points, spine(step / 16))
	end
	Kit.path(folder, points, 2.4, BONE:Lerp(ROCK, 0.3), Enum.Material.Neon)
	for step = 0, 15 do
		local at, ahead = points[step + 1], points[step + 2]
		local size = 6.5 - step * 0.26
		local frame = CFrame.lookAt(at, ahead)
		Kit.orb(folder, frame, Vector3.new(size, size, size * 0.6), BONE, Enum.Material.Neon)
		AbyssKit.shard(
			folder,
			CFrame.new(at + Vector3.new(0, size * 0.3, 0)) * CFrame.Angles(0, 0, -0.35),
			size * 0.34,
			size * 1.7,
			COLORS[step % 3 + 1]
		)
		if step <= 8 then
			local reach = 21 * math.sin(math.pi * (step + 2) / 13)
			for _, side in { -1, 1 } do
				local shoulder = at + Vector3.new(0, -1, side * reach * 0.75)
				local elbow = at + Vector3.new(2, -reach * 0.6, side * reach)
				local tip = at + Vector3.new(4, -reach * 1.2, side * reach * 0.5)
				Kit.path(folder, { at, shoulder, elbow, tip }, 1.1, BONE, Enum.Material.Neon)
			end
		end
	end
	-- skull, jaw and the closed eye
	local neck = points[1]
	local function at(x, y, z)
		return neck + Vector3.new(x, y, z or 0)
	end
	local skull = BONE:Lerp(VIOLET, 0.2)
	Kit.orb(
		folder,
		CFrame.new(at(-9, 0, 0)) * CFrame.Angles(0, 0, 0.18),
		Vector3.new(24, 16, 17),
		skull,
		Enum.Material.Neon
	).Transparency =
		0.15
	Kit.orb(
		folder,
		CFrame.new(at(-28, -3.5, 2)) * CFrame.Angles(0, 0, 0.12),
		Vector3.new(30, 6.5, 11),
		skull,
		Enum.Material.Neon
	).Transparency =
		0.15
	Kit.path(folder, { at(-3, -9, 7), at(-20, -13, 9), at(-42, -9, 4) }, 2, BONE, Enum.Material.Neon)
	Kit.path(folder, { at(-14, 2, 8.6), at(-11, 0.2, 9), at(-7, 0.2, 9), at(-4, 2, 8.6) }, 0.8, ROCK)
	for index = 0, 6 do
		Kit.bar(
			folder,
			at(-40 + index * 4.6, -6, 6),
			at(-39.6 + index * 4.6, -10, 6),
			0.8,
			rgb(232, 250, 255),
			Enum.Material.Neon
		)
	end
	for index, lean in { -0.7, -0.2, 0.35 } do
		AbyssKit.shard(
			folder,
			CFrame.new(at(-12 + index * 5, 6, 0)) * CFrame.Angles(0, 0, lean),
			3,
			16 - index * 2,
			COLORS[index]
		)
	end
	-- tail fluke
	local tail = points[17]
	for index, turn in { -1.1, -0.4, 0.5, 1.2 } do
		local frame = CFrame.new(tail) * CFrame.Angles(turn * 0.55, 0, -turn)
		AbyssKit.shard(folder, frame, 3.4, 18, COLORS[index % 3 + 1])
	end
	lightAt(folder, at(-12, 12, 20), CYAN, 56, 2)
	lightAt(folder, spine(0.5) + Vector3.new(0, 6, 22), PINK, 56, 1.6)
end

local function lake(folder, origin: Vector3, random: Random)
	local spots = {
		{ -66, 58, 1 },
		{ 70, 52, 2 },
		{ -110, -20, 3 },
		{ 118, -66, 1 },
		{ -58, -112, 2 },
		{ 60, -116, 3 },
		{ -118, 66, 2 },
		{ 116, 70, 3 },
	}
	for _, spot in spots do
		local at = origin + Vector3.new(spot[1], -4, spot[2])
		Kit.decor(
			folder,
			CFrame.new(at) * CFrame.Angles(0.1, random:NextNumber(0, 3), 0.1),
			Vector3.new(20, 10, 16),
			ROCK_LIGHT,
			Enum.Material.Slate
		)
		AbyssKit.cluster(
			folder,
			random,
			at + Vector3.new(0, 3, 0),
			random:NextNumber(4, 6),
			random:NextNumber(14, 28),
			COLORS[spot[3]],
			2
		)
	end
	for index = 1, 10 do
		local pad = Kit.orb(
			folder,
			CFrame.new(origin + Vector3.new(random:NextNumber(-80, 80), 0.1, random:NextNumber(-100, 55))),
			Vector3.new(random:NextNumber(2, 6), 0.3, random:NextNumber(2, 6)),
			COLORS[index % 3 + 1],
			Enum.Material.Neon
		)
		pad.Transparency = 0.35
	end
	for index = 1, 14 do
		local at = origin
			+ Vector3.new(random:NextNumber(-85, 85), random:NextNumber(4, 80), random:NextNumber(-100, 40))
		Kit.glow(folder, CFrame.new(at), Vector3.one * random:NextNumber(0.3, 0.7), COLORS[index % 3 + 1])
	end
end

local function deck(folder, origin: Vector3, random: Random)
	local function at(x, y, z)
		return origin + Vector3.new(x, y, z)
	end
	local wood = rgb(130, 108, 164)
	Kit.deck(folder, CFrame.new(at(0, 4, 112)), 88, 64, wood, CYAN)
	for _, x in { -36, 0, 36 } do
		for _, z in { 86, 136 } do
			Kit.solid(
				folder,
				CFrame.new(at(x, -19, z)),
				Vector3.new(5, 42, 5),
				ROCK_LIGHT,
				Enum.Material.Slate
			)
		end
	end
	Kit.ramp(folder, at(-36, 4, 80.5), at(-36, -3, 68), 10, wood)
	Kit.ramp(folder, at(36, 4, 80.5), at(36, -3, 68), 10, wood)

	WorldKit.arrival(CFrame.new(at(0, 4.5, 90)), folder, "DeepArrival")
	Kit.market(folder, CFrame.lookAt(at(24, 4, 90), at(4, 4, 100)))
	Kit.shop(folder, CFrame.lookAt(at(-24, 4, 90), at(-4, 4, 100)))
	Kit.map(folder, CFrame.lookAt(at(-30, 4, 114), at(-6, 4, 104)))
	Kit.diveBell(folder, CFrame.new(at(28, 4, 118)), "CrystalAbyss", false, PINK)

	Kit.lamp(folder, at(-13, 4, 82), PINK, true)
	Kit.lamp(folder, at(13, 4, 82), CYAN, true)
	for _, side in { -1, 1 } do
		AbyssKit.cluster(folder, random, at(side * 52, -4, 100), 6, 30, if side < 0 then VIOLET else CYAN, 2)
	end
	lightAt(folder, at(0, 24, 106), rgb(255, 214, 190), 56, 1)
	WorldKit.sign(
		"Crystal Abyss",
		CFrame.new(at(0, 18, 142)),
		Vector3.new(24, 5, 0.6),
		rgb(64, 30, 120),
		folder
	)
end

function AbyssDeep.build(folder, origin: Vector3)
	local random = Random.new(52)
	shell(folder, origin, random)
	nave(folder, origin)
	window(folder, origin)
	beams(folder, origin)
	whale(folder, origin)
	lake(folder, origin, random)
	deck(folder, origin, random)
end

return AbyssDeep
