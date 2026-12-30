-- An offshore salvage platform in a black, stormy sea between basalt stacks. The deep part is parts/TrenchDeep.
local WorldKit = require(script.Parent.Parent.WorldKit)
local Kit = require(script.Parent.Parent.parts.TrenchKit)
local TrenchDeep = require(script.Parent.Parent.parts.TrenchDeep)
local TrenchRock = require(script.Parent.Parent.parts.TrenchRock)

local rgb = Kit.rgb
local WARM, COLD, WARNING = rgb(255, 188, 116), rgb(196, 222, 232), rgb(255, 84, 52)
local MIST = rgb(120, 134, 146)
local BED = Vector3.new(0, -44, 0)

-- { x, z, radius, height above the sea bed, lean x, lean z }
local STACKS = {
	-- the ones you see from the platform
	{ -76, -124, 19, 104, -8, 4 },
	{ -98, -142, 26, 142, 5, -6 },
	{ -124, -118, 20, 92, -10, 0 },
	{ 84, -176, 20, 118, 9, 0 },
	{ 108, -196, 27, 156, 6, -8 },
	{ 138, -172, 21, 100, 12, 4 },
	{ -112, -26, 17, 84, -6, 0 },
	{ -138, -44, 24, 124, -8, 6 },
	-- behind it
	{ 100, 150, 22, 108, 8, 6 },
	{ 126, 172, 28, 140, 6, 0 },
	{ -88, 136, 20, 96, -6, 5 },
	{ -116, 158, 27, 134, -4, 4 },
}

local function rocks(center: Vector3, random: Random)
	for index, spot in STACKS do
		TrenchRock.stack(
			center + BED + Vector3.new(spot[1], 0, spot[2]),
			spot[3],
			spot[4],
			index * 3.7,
			Vector3.new(spot[5], 0, spot[6])
		)
	end
	-- broken walls on both sides, with gaps where the storm light comes through
	for _, side in { -1, 1 } do
		for index = -6, 6 do
			if index % 4 == 2 then
				continue
			end
			local x = side * random:NextNumber(188, 226)
			local z = index * 52 + random:NextNumber(-12, 12)
			local lean = Vector3.new(random:NextNumber(-10, 10), 0, random:NextNumber(-10, 10))
			TrenchRock.stack(
				center + BED + Vector3.new(x, 0, z),
				random:NextNumber(27, 40),
				random:NextNumber(90, 154),
				index * 5.3 + side * 40,
				lean
			)
		end
	end
	-- the gate over the boat lane
	TrenchRock.arch(
		center + BED + Vector3.new(-104, 0, -268),
		center + BED + Vector3.new(98, 0, -262),
		134,
		20,
		12.5
	)
end

-- Loose rock at the foot of the stacks.
local function rubble(folder, center: Vector3, random: Random)
	for _, spot in STACKS do
		for _ = 1, 2 do
			local angle = random:NextNumber(0, 6.28)
			local out = spot[3] * 1.15 + 5
			local x, z = spot[1] + math.cos(angle) * out, spot[2] + math.sin(angle) * out
			if math.abs(x) > 56 then
				Kit.mesh(
					folder,
					"Columns",
					CFrame.new(center + Vector3.new(x, -5, z)) * CFrame.Angles(0, angle, 0.12),
					{ height = random:NextNumber(11, 20), collision = "Hull" }
				)
			end
		end
	end
end

-- Buoys along the lane. Only every other one still burns.
local function buoys(folder, center: Vector3)
	for index = -3, 3 do
		for _, side in { -1, 1 } do
			local z = index * 104 + 30
			-- leave the platform side clear for boats and casting
			if side == 1 and math.abs(z) < 90 then
				continue
			end
			local at = center + Vector3.new(side * 50, 0, z)
			local tilt = CFrame.Angles(math.sin(z) * 0.12, z, side * 0.1)
			Kit.mesh(folder, "Buoy", CFrame.new(at) * tilt, { height = 9, sink = 2.6, decor = true })
			if index % 2 == 0 then
				Kit.orb(
					folder,
					CFrame.new(at) * tilt * CFrame.new(0, 6.1, 0),
					Vector3.one * 0.7,
					WARNING,
					Enum.Material.Neon
				)
			end
		end
	end
end

-- What is left of an older platform, a silhouette in the mist.
local function ruin(folder, center: Vector3)
	local base = CFrame.new(center + Vector3.new(-122, 13, -232)) * CFrame.Angles(0.09, 0.5, -0.13)
	local rust = rgb(70, 54, 46)
	Kit.decor(folder, base, Vector3.new(46, 3, 34), rust, Enum.Material.CorrodedMetal)
	Kit.decor(folder, base * CFrame.new(-8, 7, 4), Vector3.new(18, 11, 14), rust, Enum.Material.CorrodedMetal)
	for _, x in { -19, 19 } do
		for _, z in { -13, 13 } do
			local top = (base * CFrame.new(x, 0, z)).Position
			Kit.pipe(folder, top, top - Vector3.new(x * 0.1, 50, z * 0.1), 4, rust)
		end
	end
	Kit.mesh(folder, "Crane", base * CFrame.new(12, 1, -4) * CFrame.Angles(0, 1.9, 0), {
		height = 44,
		decor = true,
	})
	Kit.orb(folder, base * CFrame.new(-8, 14, 4), Vector3.one * 1.1, WARNING, Enum.Material.Neon)
end

-- Banks of mist on the water; big and slow, so a few particles are enough.
local function mist(folder, center: Vector3)
	for _, spot in { { -60, -150 }, { 70, -215 }, { -120, 60 }, { 40, -90 } } do
		local bank = Kit.anchor(folder, center + Vector3.new(spot[1], 5, spot[2]), Vector3.new(120, 2, 70))
		Kit.smoke(bank, MIST, {
			rate = 1.6,
			life = 16,
			size = 58,
			start = 0.7,
			speed = 0.6,
			spread = 80,
			alpha = 0.13,
			light = 0.4,
		})
	end
end

local function surface(folder, center: Vector3)
	local random = Random.new(41)
	rocks(center, random)
	rubble(folder, center, random)
	Kit.platform(folder, center, "MidnightTrench", rgb(96, 84, 72), WARM, COLD)
	buoys(folder, center)
	ruin(folder, center)
	mist(folder, center)
	-- name of the platform on the rail beside the arrival
	local board = CFrame.new(center + Vector3.new(121.4, 9.4, -24)) * CFrame.Angles(0, math.pi / 2, 0)
	Kit.plate(folder, "Midnight Trench", board, Vector3.new(15, 2.6, 0.35))
	for _, side in { -6.5, 6.5 } do
		local foot = (board * CFrame.new(side, -5.4, -0.3)).Position
		Kit.pipe(folder, foot, foot + Vector3.new(0, 6.6, 0), 0.4)
	end
end

return {
	build = function(folder, center: Vector3, deepCenter: Vector3)
		surface(WorldKit.folder("Surface", folder), center)
		TrenchDeep.build(WorldKit.folder("Deep", folder), deepCenter)
	end,
}
