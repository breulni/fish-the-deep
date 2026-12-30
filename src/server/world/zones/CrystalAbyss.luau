-- A ring of enormous crystals around a floating platform, with the crystal cathedral (parts/AbyssDeep) below.
local WorldKit = require(script.Parent.Parent.WorldKit)
local Kit = require(script.Parent.Parent.parts.TrenchKit)
local AbyssKit = require(script.Parent.Parent.parts.AbyssKit)
local AbyssDeep = require(script.Parent.Parent.parts.AbyssDeep)

local rgb = Kit.rgb
local ROCK = rgb(52, 36, 92)
local COLORS = AbyssKit.COLORS

local function ring(folder, center: Vector3, random: Random)
	-- angle 0 is +X; the gaps at 90 and 270 degrees keep the boat lane open
	for index, degrees in { -62, -38, -13, 14, 40, 63, 117, 141, 167, 193, 219, 243 } do
		local angle = math.rad(degrees)
		local at = center + Vector3.new(math.cos(angle) * 178, -18, math.sin(angle) * 215)
		local color = COLORS[index % 3 + 1]
		AbyssKit.cluster(folder, random, at, random:NextNumber(18, 28), random:NextNumber(90, 165), color, 2)
		Kit.solid(
			folder,
			CFrame.new(at + Vector3.new(0, 12, 0)) * CFrame.Angles(0.1, angle, 0.1),
			Vector3.new(44, 16, 40),
			ROCK,
			Enum.Material.Slate
		)
		if index % 2 == 1 then
			local lamp = Kit.glow(
				folder,
				CFrame.new(at + Vector3.new(0, 48, 0) - Vector3.new(math.cos(angle), 0, math.sin(angle)) * 24),
				Vector3.one,
				color,
				1
			)
			WorldKit.light(lamp, color, 60, 2)
		end
	end
end

-- Shards floating high above the water and a halo where the cathedral lies below.
local function sky(folder, center: Vector3, random: Random)
	local heart = center + Vector3.new(0, 96, -210)
	for index = 0, 7 do
		local angle = index * math.pi / 4
		local out = Vector3.new(math.cos(angle), math.sin(angle), 0)
		local base = CFrame.lookAt(heart + out * 38, heart + out * 80) * CFrame.Angles(-math.pi / 2, 0, 0)
		AbyssKit.shard(folder, base, 6, if index % 2 == 0 then 34 else 22, COLORS[index % 3 + 1])
	end
	AbyssKit.crystal(folder, CFrame.new(heart - Vector3.new(0, 22, 0)), 14, 46, rgb(205, 180, 255))
	for index = 1, 8 do
		local x = random:NextNumber(55, 140) * (if index % 2 == 0 then 1 else -1)
		local at = center + Vector3.new(x, random:NextNumber(34, 90), random:NextNumber(-170, 110))
		local turn =
			CFrame.Angles(random:NextNumber(-0.5, 0.5), random:NextNumber(0, 3), random:NextNumber(-0.5, 0.5))
		AbyssKit.crystal(
			folder,
			CFrame.new(at) * turn,
			random:NextNumber(2, 5),
			random:NextNumber(10, 22),
			COLORS[index % 3 + 1]
		)
	end
	for index = 1, 10 do
		local x = random:NextNumber(50, 130) * (if index % 2 == 0 then 1 else -1)
		local z = random:NextNumber(-180, 170)
		if not (x > 40 and math.abs(z) < 60) then
			local patch = Kit.orb(
				folder,
				CFrame.new(center + Vector3.new(x, 0.1, z)),
				Vector3.new(random:NextNumber(5, 14), 0.35, random:NextNumber(5, 14)),
				COLORS[index % 3 + 1],
				Enum.Material.Neon
			)
			patch.Transparency = 0.55
		end
	end
end

local function surface(folder, center: Vector3)
	local random = Random.new(51)
	ring(folder, center, random)
	sky(folder, center, random)
	Kit.platform(folder, center, "CrystalAbyss", rgb(96, 76, 132), AbyssKit.CYAN, AbyssKit.PINK)
	for _, spot in { { 126, -38, 1 }, { 128, 40, 3 }, { 84, 44, 2 } } do
		AbyssKit.cluster(
			folder,
			random,
			center + Vector3.new(spot[1], -3, spot[2]),
			5,
			22,
			COLORS[spot[3]],
			2
		)
	end
	WorldKit.sign(
		"Crystal Abyss",
		CFrame.new(center + Vector3.new(100, 22, -52)) * CFrame.Angles(0, -0.2, 0),
		Vector3.new(24, 5, 0.6),
		rgb(64, 30, 120),
		folder
	)
end

return {
	build = function(folder, center: Vector3, deepCenter: Vector3)
		surface(WorldKit.folder("Surface", folder), center)
		AbyssDeep.build(WorldKit.folder("Deep", folder), deepCenter)
	end,
}
