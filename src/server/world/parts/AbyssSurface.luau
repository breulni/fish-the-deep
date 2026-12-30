-- The sea above the Crystal Abyss: basalt islands torn open by crystal, a granite landing and an aurora.
local AbyssKit = require(script.Parent.AbyssKit)
local AbyssTerrain = require(script.Parent.AbyssTerrain)
local Kit = require(script.Parent.TrenchKit)
local WorldKit = require(script.Parent.Parent.WorldKit)

local rgb = Color3.fromRGB
local noise, smooth = AbyssTerrain.noise, AbyssTerrain.smooth

-- crack: direction of the split through the island in degrees, gape: its width in studs. |x| < 45 is the boat lane.
local ISLANDS = {
	{ x = 194, z = -16, r = 62, h = 50, crack = 70, gape = 15 },
	{ x = -112, z = -214, r = 46, h = 40, crack = 20, gape = 13 },
	{ x = 118, z = -236, r = 48, h = 46, crack = 150, gape = 13 },
	{ x = -172, z = 26, r = 54, h = 58, crack = 60, gape = 15 },
	{ x = -186, z = -110, r = 32, h = 24 },
	{ x = -132, z = 158, r = 38, h = 34, crack = 110, gape = 10 },
	{ x = 152, z = 162, r = 42, h = 40, crack = 40, gape = 12 },
	{ x = 214, z = -140, r = 34, h = 30 },
	{ x = -84, z = 62, r = 15, h = 11 },
	{ x = 88, z = -112, r = 17, h = 12 },
	{ x = -76, z = -104, r = 13, h = 9 },
}

local AbyssSurface = {}

local function islands(center: Vector3)
	local basalt = AbyssTerrain.slot(Enum.Material.Basalt, rgb(60, 56, 72))
	local slate = AbyssTerrain.slot(Enum.Material.Slate, rgb(74, 70, 90))
	local pale = AbyssTerrain.slot(Enum.Material.Limestone, rgb(104, 96, 118))
	local function rockAt(island, x, y, z)
		local dx, dz = x - island.x, z - island.z
		local distance = math.sqrt(dx * dx + dz * dz)
		if distance > island.r * 1.5 + 14 then
			return -10
		end
		-- steep stepped flanks: every few studs a harder layer sticks out
		local layer = math.sin((y + noise(x, 0, z, 50) * 10) / 4.6) * 1.8
		local lean = 1 - 0.42 * smooth(0, 1, math.max(y, 0) / island.h) + 0.35 * math.clamp(-y / 40, 0, 1)
		local flank = island.r * lean - distance + layer + noise(x, y * 0.6, z, 34) * island.r * 0.3
		local crown = island.h * (0.72 + 0.55 * noise(x + 300, 0, z, island.r * 0.7)) - y
		local rock = math.min(flank, crown) + noise(x, y, z, 13) * 2
		if island.crack then
			local angle = math.rad(island.crack)
			local side = math.abs(dx * math.sin(angle) - dz * math.cos(angle) + noise(x, y, z, 30) * 5)
			local open = island.gape * (0.35 + 0.65 * smooth(-4, island.h, y))
			rock = math.min(rock, math.max((side - open) * 0.8, -6 - y))
		end
		return rock
	end
	AbyssTerrain.write(center, Vector3.new(-256, -40, -304), Vector3.new(288, 88, 224), function(x, y, z)
		local rock = -10
		for _, island in ISLANDS do
			rock = math.max(rock, rockAt(island, x, y, z))
		end
		local band = math.sin((y + noise(x, 0, z, 60) * 12) / 5)
		return rock, if y < 3 then basalt elseif band > 0.9 then pale elseif band > 0 then slate else basalt
	end, function(x, z, block)
		for _, island in ISLANDS do
			local near = island.r * 1.5 + 14 + block
			if math.abs(x - island.x) < near and math.abs(z - island.z) < near then
				return true
			end
		end
		return false
	end)
end

local function crystals(folder, center: Vector3)
	local function put(name, x, y, z, turn, leanX, leanZ, options)
		AbyssKit.crystal(
			folder,
			name,
			CFrame.new(center + Vector3.new(x, y, z))
				* CFrame.Angles(leanX, 0, leanZ)
				* CFrame.Angles(0, turn, 0),
			options
		)
	end
	-- the crown of every split island
	put("Grand", 198, 2, -18, 1, 0, 0.12, { scale = 2.3, tone = "amethyst", glow = 0.16 })
	put("Spray", 176, 6, 18, 2, 0.3, 0.2, { scale = 1.6, tone = "indigo" })
	put("Grand", -176, 0, 24, 2.4, 0, -0.1, { scale = 2.5, tone = "indigo", glow = 0.16 })
	put("Spray", -150, 6, 44, 0.4, 0.2, -0.3, { scale = 1.5, tone = "amethyst" })
	put("Grand", -136, 0, 158, 4, 0, -0.1, { scale = 1.5, tone = "amethyst", glow = 0.16 })
	put("Grand", 154, 0, 164, 5, 0.1, 0.1, { scale = 1.7, tone = "smoke", glow = 0.16 })
	-- two giants lean over the boat lane and make a gate to the open sea
	put(
		"Point",
		-112,
		-10,
		-214,
		0,
		0.05,
		-0.62,
		{ scale = 2.9, stretch = 1.05, tone = "amethyst", glow = 0.16 }
	)
	put("Point", -122, -6, -224, 1, -0.12, -0.2, { scale = 2.2, stretch = 1, tone = "quartz" })
	put("Spray", -104, 8, -200, 1, 0.2, -0.2, { scale = 1.7, tone = "amethyst" })
	put("Point", 118, -10, -236, 2, 0.05, 0.6, { scale = 3.1, stretch = 1.05, tone = "indigo", glow = 0.16 })
	put(
		"Point",
		130,
		-6,
		-246,
		3,
		-0.1,
		0.16,
		{ scale = 2.4, stretch = 1.05, tone = "amethyst", glow = 0.16 }
	)
	put("Spray", 108, 8, -220, 4, 0.2, 0.2, { scale = 1.8, tone = "indigo" })
	-- small growths where players pass
	put("Low", -84, 5, 62, 0, 0, 0, { scale = 0.9, tone = "indigo" })
	put("Spray", 88, 5, -112, 2, 0, 0.1, { scale = 0.9, tone = "amethyst" })
	put("Low", -76, 4, -104, 3, 0, 0, { scale = 0.8, tone = "quartz" })
	put("Druse", 136, 6, -44, 1, 0.1, 0.3, { scale = 1.1, tone = "amethyst" })
	put("Low", 134, 3, 42, 4, 0, 0.3, { scale = 0.9, tone = "amethyst" })
	put("Low", -188, 18, -108, 1, 0, 0, { scale = 1.4, tone = "amethyst" })
	put("Spray", 214, 20, -140, 1, 0, 0, { scale = 1.3, tone = "smoke" })
end

local function lights(folder, center: Vector3)
	for _, spot in
		{
			{ 150, 62, -30, rgb(176, 140, 240), 80, 2.2 },
			{ -128, 60, 14, rgb(146, 156, 240), 80, 2.2 },
			{ -64, 46, -172, rgb(176, 140, 240), 80, 2.4 },
			{ 66, 48, -190, rgb(146, 156, 240), 80, 2.4 },
			{ 88, 26, -4, rgb(210, 200, 226), 60, 0.6 },
		}
	do
		AbyssKit.lightAt(folder, center + Vector3.new(spot[1], spot[2], spot[3]), spot[4], spot[5], spot[6])
	end
end

-- Curtains of upright rays along a winding line; neighbours differ in height and strength.
local function aurora(folder, center: Vector3)
	local green, violet = rgb(70, 255, 130), rgb(176, 96, 230)
	for index, curtain in
		{
			{
				from = Vector3.new(-360, 150, -330),
				to = Vector3.new(330, 190, -420),
				tall = 170,
				strength = 1.25,
			},
			{
				from = Vector3.new(-420, 170, 180),
				to = Vector3.new(-300, 210, -360),
				tall = 150,
				strength = 0.3,
			},
		}
	do
		local holder = AbyssKit.point(folder, CFrame.new(center + Vector3.new(0, 150, -200)))
		local count = 26
		local base = center - holder.Position
		local function foot(step: number): Vector3
			local t = step / count
			local swing = Vector3.new(0, math.sin(t * 9 + index) * 14, math.sin(t * 7 + index * 2) * 46)
			return base + curtain.from:Lerp(curtain.to, t) + swing
		end
		for step = 0, count - 1 do
			local a, b = foot(step), foot(step + 1)
			local along = (b - a) * Vector3.new(1, 0, 1)
			local tall = curtain.tall * (0.65 + 0.5 * math.noise(step * 0.7, index))
			local glow = curtain.strength
				* (0.55 + 0.7 * math.abs(math.noise(step * 0.45, index, 5) * 2))
				* math.sin(math.pi * (step + 0.5) / count) ^ 0.5
			-- a flat beam is as wide as its attachments' Y axis
			local turn = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, along.Unit)
			AbyssKit.ribbon(holder, turn + (a + b) / 2, turn + (a + b) / 2 + Vector3.new(0, tall, 0), {
				width = along.Magnitude * 2.6,
				colors = ColorSequence.new({
					ColorSequenceKeypoint.new(0, green),
					ColorSequenceKeypoint.new(0.35, green:Lerp(violet, 0.35)),
					ColorSequenceKeypoint.new(1, violet),
				}),
				fade = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.14, 1 - math.min(glow, 0.92)),
					NumberSequenceKeypoint.new(0.45, 1 - math.min(glow, 0.92) * 0.45),
					NumberSequenceKeypoint.new(1, 1),
				}),
			})
		end
	end
end

local function dock(folder, center: Vector3, random: Random)
	local function at(x, y, z)
		return center + Vector3.new(x, y, z)
	end
	AbyssKit.terrace(folder, CFrame.new(at(88, 4, 0)), 68, 68, random)
	for _, x in { 58, 88, 118 } do
		for _, z in { -30, 30 } do
			AbyssKit.stone(folder, CFrame.new(at(x, -19, z)), Vector3.new(6, 40, 6), AbyssKit.GRANITE)
			AbyssKit.brass(folder, CFrame.new(at(x, 0.8, z)), Vector3.new(6.4, 0.6, 6.4))
		end
	end
	AbyssKit.steps(folder, CFrame.new(at(66, 4, -34)), 8)
	AbyssKit.steps(folder, CFrame.new(at(113, 4, 34)) * CFrame.Angles(0, math.pi, 0), 8)
	AbyssKit.railing(folder, at(120.8, 4, -32), at(120.8, 4, 32))
	AbyssKit.railing(folder, at(56, 4, 32.8), at(106, 4, 32.8))

	WorldKit.arrival(CFrame.new(at(84, 4.5, -24)), folder)
	Kit.market(folder, CFrame.lookAt(at(104, 4, -22), at(84, 4, -16)))
	Kit.shop(folder, CFrame.lookAt(at(108, 4, -2), at(90, 4, -10)))
	Kit.map(folder, CFrame.lookAt(at(62, 4, -12), at(84, 4, -14)))
	Kit.diveBell(folder, CFrame.new(at(96, 4, 20)), "CrystalAbyss", true, rgb(150, 130, 210))
	Kit.boatDock(folder, CFrame.lookAt(at(52, 0.5, 6), at(0, 0.5, 6)), "CrystalAbyss")

	for index, spot in { { 56, -31.5 }, { 73, -31.5 }, { 56, 31 }, { 119.5, -31.5 }, { 119.5, 31 } } do
		AbyssKit.lantern(folder, at(spot[1], 4, spot[2]), index ~= 5)
	end
end

function AbyssSurface.build(folder, center: Vector3)
	islands(center)
	crystals(folder, center)
	lights(folder, center)
	aurora(folder, center)
	dock(folder, center, Random.new(51))
end

return AbyssSurface
