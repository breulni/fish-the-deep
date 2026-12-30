-- A storm dark sea between tall black cliffs, with a second area deep down (parts/TrenchDeep).
local WorldKit = require(script.Parent.Parent.WorldKit)
local Kit = require(script.Parent.Parent.parts.TrenchKit)
local TrenchDeep = require(script.Parent.Parent.parts.TrenchDeep)

local rgb = Kit.rgb
local ROCK, ROCK_LIGHT = rgb(16, 18, 28), rgb(26, 29, 46)
local BLUE, CYAN, PINK = rgb(70, 96, 255), rgb(56, 220, 255), rgb(214, 84, 255)
local GLOWS = { BLUE, CYAN, BLUE, PINK }

local function cluster(folder, random: Random, at: Vector3, color: Color3)
	for _ = 1, 2 do
		local size = random:NextNumber(1.2, 3.2)
		local offset =
			Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-3, 3), random:NextNumber(-5, 5))
		Kit.orb(folder, CFrame.new(at + offset), Vector3.one * size, color, Enum.Material.Neon)
	end
end

local function cliffs(folder, center: Vector3, random: Random)
	for _, side in { -1, 1 } do
		for index = -7, 7 do
			local z = index * 47 + random:NextNumber(-8, 8)
			local x = side * random:NextNumber(176, 196)
			local height = random:NextNumber(90, 160)
			local turn =
				CFrame.Angles(0, random:NextNumber(-0.35, 0.35), side * random:NextNumber(-0.04, 0.1))
			local base = CFrame.new(center + Vector3.new(x, height / 2 - 40, z)) * turn
			Kit.solid(folder, base, Vector3.new(52, height, 46), ROCK, Enum.Material.Slate)
			Kit.solid(
				folder,
				base
					* CFrame.new(0, height / 2, 0)
					* CFrame.Angles(random:NextNumber(-0.3, 0.3), 0.7, random:NextNumber(-0.3, 0.3)),
				Vector3.new(30, random:NextNumber(18, 36), 30),
				ROCK_LIGHT,
				Enum.Material.Slate
			)
			local ledge = random:NextNumber(34, 66)
			local foot = CFrame.new(center + Vector3.new(x - side * 28, ledge / 2 - 40, z + 14))
				* CFrame.Angles(0, random:NextNumber(0, 1.5), side * 0.12)
			Kit.solid(folder, foot, Vector3.new(22, ledge, 22), ROCK_LIGHT, Enum.Material.Slate)
			local color = GLOWS[index % #GLOWS + 1]
			if index % 2 == 0 then
				cluster(
					folder,
					random,
					center + Vector3.new(x - side * 29, random:NextNumber(12, 44), z),
					color
				)
			else
				-- a glowing crack running down the wall
				local top = center + Vector3.new(x - side * 31, random:NextNumber(40, 66), z - 4)
				Kit.path(folder, {
					top,
					top + Vector3.new(-side * 1, -16, 6),
					top + Vector3.new(-side * 2, -30, 1),
					top + Vector3.new(-side * 3, -46, 7),
				}, 0.7, color, Enum.Material.Neon)
			end
		end
	end
end

-- A rock bridge high over the lane, the landmark seen from the platform.
local function arch(folder, center: Vector3, random: Random)
	local points = {}
	for step = 0, 10 do
		local t = step / 10
		local x = -175 + 350 * t
		local y = 30 + 70 * math.sin(math.pi * t) + random:NextNumber(-4, 4)
		table.insert(points, center + Vector3.new(x, y, -250))
	end
	Kit.path(folder, points, 17, ROCK, Enum.Material.Slate)
	for step = 2, 10, 2 do
		local at = points[step]
		local drop = random:NextNumber(10, 22)
		Kit.bar(folder, at, at - Vector3.new(0, drop, 0), 1, BLUE, Enum.Material.Neon)
		local lamp = Kit.orb(
			folder,
			CFrame.new(at - Vector3.new(0, drop + 2, 0)),
			Vector3.one * 4,
			CYAN,
			Enum.Material.Neon
		)
		if step == 6 then
			WorldKit.light(lamp, CYAN, 60, 2)
		end
	end
end

-- Sea stacks near the lane so the view along the canyon is never empty.
local function stacks(folder, center: Vector3, random: Random)
	local spots =
		{ { -72, -118, 58 }, { 80, -168, 84 }, { -108, -214, 74 }, { 98, 150, 66 }, { -86, 134, 52 } }
	for index, spot in spots do
		local height = spot[3]
		local base = center + Vector3.new(spot[1], 0, spot[2])
		local turn = CFrame.Angles(0, random:NextNumber(0, 1.5), random:NextNumber(-0.08, 0.08))
		Kit.solid(
			folder,
			CFrame.new(base + Vector3.new(0, height / 2 - 30, 0)) * turn,
			Vector3.new(20, height, 18),
			ROCK,
			Enum.Material.Slate
		)
		Kit.solid(
			folder,
			CFrame.new(base + Vector3.new(5, height - 26, 2)) * turn,
			Vector3.new(9, 24, 10),
			ROCK_LIGHT,
			Enum.Material.Slate
		)
		local color = GLOWS[index % #GLOWS + 1]
		cluster(folder, random, base + Vector3.new(0, height * 0.35, 10), color)
		Kit.glow(folder, CFrame.new(base + Vector3.new(0, 0.3, 0)), Vector3.new(26, 0.3, 24), color, 0.8)
	end
end

local function water(folder, center: Vector3, random: Random)
	for index = -3, 3 do
		for _, side in { -1, 1 } do
			local at = center + Vector3.new(side * 49, 0.8, index * 104 + 30)
			-- leave the platform side clear for boats and casting
			if not (side == 1 and math.abs(index * 104 + 30) < 90) then
				Kit.decor(folder, CFrame.new(at), Vector3.new(2.6, 1.8, 2.6), ROCK_LIGHT, Enum.Material.Metal)
				Kit.glow(folder, CFrame.new(at + Vector3.new(0, 1.7, 0)), Vector3.new(1.2, 1.6, 1.2), CYAN)
			end
		end
	end
	for index = 1, 10 do
		local x = random:NextNumber(48, 135) * (if index % 2 == 0 then 1 else -1)
		local z = random:NextNumber(-220, 180)
		if not (x > 40 and math.abs(z) < 60) then
			local color = GLOWS[index % #GLOWS + 1]
			local patch = Kit.orb(
				folder,
				CFrame.new(center + Vector3.new(x, 0.1, z)),
				Vector3.new(random:NextNumber(5, 12), 0.35, random:NextNumber(5, 12)),
				color,
				Enum.Material.Neon
			)
			patch.Transparency = 0.6
		end
	end
	local drifting = {
		{ -62, 22, -96 },
		{ -96, 40, -150 },
		{ 70, 30, -130 },
		{ 118, 46, -92 },
		{ -120, 18, -40 },
		{ 60, 58, -205 },
		{ -100, 34, 90 },
	}
	for index, spot in drifting do
		Kit.jellyfish(
			folder,
			center + Vector3.new(spot[1], spot[2], spot[3]),
			random:NextNumber(3, 6),
			GLOWS[index % #GLOWS + 1]
		)
	end
end

local function surface(folder, center: Vector3)
	local random = Random.new(41)
	cliffs(folder, center, random)
	arch(folder, center, random)
	water(folder, center, random)
	stacks(folder, center, random)
	Kit.platform(folder, center, "MidnightTrench", rgb(52, 48, 66), CYAN, BLUE)
	WorldKit.sign(
		"Midnight Trench",
		CFrame.new(center + Vector3.new(100, 22, -52)) * CFrame.Angles(0, -0.2, 0),
		Vector3.new(24, 5, 0.6),
		rgb(24, 30, 84),
		folder
	)
end

return {
	build = function(folder, center: Vector3, deepCenter: Vector3)
		surface(WorldKit.folder("Surface", folder), center)
		TrenchDeep.build(WorldKit.folder("Deep", folder), deepCenter)
	end,
}
