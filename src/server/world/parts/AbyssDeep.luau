-- A geode as large as a cathedral at the bottom of the world: black lake, vaulted rock, crystals and one great fossil.
local AbyssKit = require(script.Parent.AbyssKit)
local AbyssLeviathan = require(script.Parent.AbyssLeviathan)
local AbyssTerrain = require(script.Parent.AbyssTerrain)
local Kit = require(script.Parent.TrenchKit)
local WorldKit = require(script.Parent.Parent.WorldKit)

local rgb = Color3.fromRGB
local noise, smooth = AbyssTerrain.noise, AbyssTerrain.smooth

local HALF_X, HALF_Z, MIDDLE_Z = 148, 156, -4
local TOP, FLOOR = 126, -38
local SHELL = 20 -- studs of rock kept around the cave

local AbyssDeep = {}

-- 0 in the middle of the lake, 1 at the wall; a rounded rectangle seen from above.
local function reach(x: number, z: number): number
	return ((math.abs(x) / HALF_X) ^ 2.6 + (math.abs(z - MIDDLE_Z) / HALF_Z) ^ 2.6) ^ (1 / 2.6)
end

local function vault(edge: number): number
	return TOP * math.sqrt(math.max(1 - edge ^ 3.6, 0))
end

local function shell(origin: Vector3)
	local basalt = AbyssTerrain.slot(Enum.Material.Basalt, rgb(64, 58, 78))
	local slate = AbyssTerrain.slot(Enum.Material.Slate, rgb(80, 72, 98))
	local shade = AbyssTerrain.slot(Enum.Material.Slate, rgb(62, 56, 78))
	local pale = AbyssTerrain.slot(Enum.Material.Limestone, rgb(94, 85, 110))
	AbyssTerrain.write(origin, Vector3.new(-184, -92, -188), Vector3.new(184, 152, 180), function(x, y, z)
		local edge = reach(x, z)
		local rock = (edge - 1) * 140
		if y > -20 then
			local roof = y - vault(math.min(edge, 1))
			rock = math.max(rock, roof * 0.7)
		end
		-- a shore of fallen rock runs around the lake
		local bed = FLOOR - 38 * smooth(30, -40, z) -- deeper under the fossil, whose reflection needs room
		rock = math.max(rock, bed + (7 - bed) * smooth(0.8, 1, edge) - y)
		if rock < -14 then
			return rock, basalt
		end
		if rock > SHELL + 8 then
			return -10, basalt
		end
		rock += noise(x, y * 0.7, z, 44) * 9 + noise(z, x, y * 1.6, 15) * 2.6
		-- upright ribs carry the roof, like the piers of a nave
		if y > 0 then
			rock += 5 * math.max(math.cos((z - 20) / 58 * 2 * math.pi), 0) ^ 5 * smooth(0.5, 0.95, edge)
		end
		local band = math.sin((y + noise(x, 0, z, 60) * 14) / 6.5)
		return rock,
			if y < 2 then basalt elseif band > 0.92 then pale elseif band > -0.2 then slate else shade
	end)
end

-- A place on the wall at the given angle (0 is +X, 90 is +Z) and height, its UpVector growing into the cave.
local function wall(origin: Vector3, degrees: number, height: number, lean: number): CFrame
	local angle = math.rad(degrees)
	local flat = Vector3.new(math.cos(angle) * HALF_X, 0, math.sin(angle) * HALF_Z)
	local unit = reach(flat.X, flat.Z + MIDDLE_Z)
	local shrink = (1 - math.clamp(height / TOP, 0, 0.98) ^ 2) ^ (1 / 3.6)
	local at = flat / unit * shrink + Vector3.new(0, height, MIDDLE_Z)
	local inward = (-flat.Unit + Vector3.new(0, lean, 0)).Unit
	return CFrame.lookAt(origin + at - inward * 4, origin + at + inward * 20)
		* CFrame.Angles(-math.pi / 2, 0, 0)
end

-- Crystals as thick as towers that grew right across the hall.
local function giants(folder, origin: Vector3)
	for _, giant in
		{
			{ Vector3.new(-150, -22, -46), Vector3.new(-72, 104, -72), 17, "amethyst" },
			{ Vector3.new(-146, -14, -70), Vector3.new(-104, 70, -78), 11, "quartz" },
			{ Vector3.new(154, -26, -22), Vector3.new(84, 98, -48), 19, "indigo" },
			{ Vector3.new(152, 4, -40), Vector3.new(118, 88, -20), 10, "amethyst" },
			{ Vector3.new(-152, -20, 26), Vector3.new(-100, 82, 12), 12, "indigo" },
			{ Vector3.new(-150, 62, 60), Vector3.new(-58, 104, 24), 9, "quartz" },
			{ Vector3.new(150, 40, 50), Vector3.new(74, 112, 20), 11, "amethyst" },
			{ Vector3.new(-96, 122, -120), Vector3.new(-22, 82, -138), 10, "quartz" },
		}
	do
		local from, to = origin + giant[1], origin + giant[2]
		local scale = giant[3] / 10
		AbyssKit.crystal(
			folder,
			"Point",
			CFrame.lookAt(from, to) * CFrame.Angles(-math.pi / 2, giant[3], 0),
			{ scale = scale, stretch = (to - from).Magnitude / 46 / scale, tone = giant[4], clear = 0.36 }
		)
	end
end

-- Druses and clusters line the walls like the inside of a geode, thicker towards the far end.
local function lining(folder, origin: Vector3, random: Random)
	local tones = { "amethyst", "amethyst", "indigo", "quartz", "amethyst", "smoke" }
	for index = 1, 34 do
		local degrees = 118 + index * 304 / 34 -- leaves the wall behind the dock bare
		local low = index % 2 == 0
		local height = if low then random:NextNumber(4, 16) else random:NextNumber(26, 92)
		local name = if low
			then ({ "Low", "Spray", "Druse" })[index % 3 + 1]
			else ({ "Druse", "Spray", "Druse", "Low" })[index % 4 + 1]
		AbyssKit.crystal(
			folder,
			name,
			wall(origin, degrees, height, if low then 0.9 else 0.1) * CFrame.Angles(0, index * 2, 0),
			{ scale = random:NextNumber(1, 1.7) * (if low then 1 else 1.15), tone = tones[index % 6 + 1] }
		)
	end
	for _, spot in
		{
			{ -112, -96, 1.15, "amethyst" },
			{ 122, -78, 0.95, "indigo" },
			{ -118, 58, 0.8, "amethyst" },
			{ 120, 64, 0.85, "smoke" },
			{ -26, -140, 1.2, "indigo" },
			{ 72, -138, 1.3, "amethyst" },
		}
	do
		AbyssKit.crystal(
			folder,
			"Grand",
			CFrame.new(origin + Vector3.new(spot[1], -8, spot[2])) * CFrame.Angles(0, spot[1], 0),
			{ scale = spot[3], tone = spot[4] }
		)
	end
end

-- The crack in the roof: pale quartz gathers whatever light there is and lets it fall on the lake.
local function crown(folder, origin: Vector3)
	for index, spot in
		{ { -8, -62, 1.5 }, { 22, -40, 1.1 }, { -36, -34, 1 }, { 40, -84, 1.2 }, { 6, 4, 0.9 } }
	do
		AbyssKit.crystal(
			folder,
			if index % 2 == 1 then "Spray" else "Low",
			CFrame.new(origin + Vector3.new(spot[1], 111, spot[2])) * CFrame.Angles(math.pi, index * 2, 0.1),
			{ scale = spot[3], tone = "moon", decor = true, glow = 0.3, clear = 0.4 }
		)
	end
	local moon = rgb(186, 190, 236)
	for _, ray in
		{
			{ -8, -62, -40, -74, 24, 0.17 },
			{ 4, -56, 26, -96, 30, 0.2 },
			{ 22, -40, 58, -30, 16, 0.12 },
			{ -36, -34, -62, -10, 15, 0.12 },
			{ 6, 4, 2, 26, 14, 0.08 },
		}
	do
		AbyssKit.shaft(
			folder,
			origin + Vector3.new(ray[1], 106, ray[2]),
			origin + Vector3.new(ray[3], 0, ray[4]),
			ray[5],
			moon,
			ray[6]
		)
	end
	AbyssKit.dust(folder, CFrame.new(origin + Vector3.new(0, 45, -30)), Vector3.new(200, 80, 200), moon, 16)
end

local function fossil(folder, origin: Vector3)
	AbyssLeviathan.build(folder, origin)
	for _, side in { { -34, -126, 2.4, 0.95, 0.16 }, { 66, -134, 2.8, 0.75, -0.2 } } do
		AbyssKit.crystal(
			folder,
			"Point",
			CFrame.new(origin + Vector3.new(side[1], -30, side[2])) * CFrame.Angles(0, side[3], side[5]),
			{ scale = side[3], stretch = side[4], tone = "quartz", clear = 0.55 }
		)
	end
end

local function lights(folder, origin: Vector3)
	for _, spot in
		{
			{ 14, 84, -84, rgb(206, 208, 240), 90, 2 }, -- over the ribs
			{ 24, 20, -124, rgb(150, 122, 226), 80, 2.6 }, -- behind them, through the great crystal
			{ -78, 34, -34, rgb(206, 208, 236), 60, 1.7 }, -- on the skull
			{ 100, 26, -46, rgb(150, 150, 226), 60, 1.4 },
			{ -120, 40, -70, rgb(150, 112, 220), 80, 1.7 },
			{ 122, 56, -30, rgb(128, 134, 222), 80, 1.6 },
			{ -112, 34, 36, rgb(130, 126, 214), 70, 1.2 },
			{ 108, 30, 58, rgb(150, 118, 212), 70, 1.2 },
			{ 0, 96, -52, rgb(206, 208, 244), 80, 1.4 },
			{ 0, 34, 104, rgb(214, 204, 214), 70, 0.8 }, -- keeps faces on the dock readable
			{ -52, -14, 40, rgb(130, 110, 230), 50, 1.8 }, -- under water, in the drowned clusters
			{ 58, -16, 16, rgb(110, 126, 230), 50, 1.8 },
		}
	do
		AbyssKit.lightAt(folder, origin + Vector3.new(spot[1], spot[2], spot[3]), spot[4], spot[5], spot[6])
	end
	for _, spot in
		{
			{ -58, 34, "Spray", 0.62, "amethyst" },
			{ 64, 10, "Spray", 0.66, "indigo" },
			{ -30, 6, "Low", 1.1, "indigo" },
		}
	do
		AbyssKit.crystal(
			folder,
			spot[3],
			CFrame.new(origin + Vector3.new(spot[1], -38, spot[2])),
			{ scale = spot[4], tone = spot[5], decor = true }
		)
	end
end

local function dock(folder, origin: Vector3, random: Random)
	local function at(x, y, z)
		return origin + Vector3.new(x, y, z)
	end
	AbyssKit.terrace(folder, CFrame.new(at(0, 4, 112)), 88, 64, random)
	for _, x in { -36, -12, 12, 36 } do
		AbyssKit.stone(folder, CFrame.new(at(x, -19, 84)), Vector3.new(6, 40, 6), AbyssKit.GRANITE)
		AbyssKit.brass(folder, CFrame.new(at(x, 0.4, 84)), Vector3.new(6.4, 0.6, 6.4))
	end
	for _, x in { -36, 36 } do
		AbyssKit.steps(folder, CFrame.new(at(x, 4, 80)), 10)
	end
	for _, side in { -1, 1 } do
		AbyssKit.railing(folder, at(side * 42.8, 4, 90), at(side * 42.8, 4, 142))
	end

	WorldKit.arrival(CFrame.new(at(0, 4.5, 90)), folder, "DeepArrival")
	Kit.market(folder, CFrame.lookAt(at(24, 4, 90), at(4, 4, 100)))
	Kit.shop(folder, CFrame.lookAt(at(-24, 4, 90), at(-4, 4, 100)))
	Kit.map(folder, CFrame.lookAt(at(-30, 4, 114), at(-6, 4, 104)))
	Kit.diveBell(folder, CFrame.new(at(28, 4, 118)), "CrystalAbyss", false, rgb(150, 130, 210))

	for index, spot in { { -13, 82.5 }, { 13, 82.5 }, { -41, 82.5 }, { 41, 82.5 }, { -14, 135 }, { 14, 135 } } do
		AbyssKit.lantern(folder, at(spot[1], 4, spot[2]), index ~= 3 and index ~= 4)
	end
	for _, spot in
		{ { -54, -4, 118, "Grand", 0.62 }, { 56, -4, 104, "Grand", 0.7 }, { 0, 3, 150, "Spray", 0.9 } }
	do
		AbyssKit.crystal(
			folder,
			spot[4],
			CFrame.new(at(spot[1], spot[2], spot[3])) * CFrame.Angles(0, spot[3], 0),
			{ scale = spot[5] }
		)
	end
end

function AbyssDeep.build(folder, origin: Vector3)
	local random = Random.new(52)
	shell(origin)
	giants(folder, origin)
	lining(folder, origin, random)
	fossil(folder, origin)
	crown(folder, origin)
	lights(folder, origin)
	dock(folder, origin, random)
end

return AbyssDeep
