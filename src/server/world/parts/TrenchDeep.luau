-- The bottom of the Midnight Trench: a black canyon seen from a steel dock. Smoking vents on the right, a wrecked
-- submarine on the left and the bones of something enormous where the light ends.
local WorldKit = require(script.Parent.Parent.WorldKit)
local Kit = require(script.Parent.TrenchKit)
local TrenchRock = require(script.Parent.TrenchRock)

local rgb = Kit.rgb
local WARM, EMBER = rgb(255, 196, 132), rgb(255, 132, 72)
local LIVING, PALE = rgb(92, 196, 190), rgb(150, 190, 214) -- light of animals and bacteria
local SMOKE = rgb(104, 112, 120)
local RUST = rgb(96, 66, 48)

local HALF = 140 -- from the middle to the side walls at the water
local TOP = 112 -- height of the roof above the water
local FLOOR = 40 -- lake depth

local TrenchDeep = {}

local function lightAt(folder, at: Vector3, color: Color3, range: number, brightness: number)
	WorldKit.light(Kit.anchor(folder, at), color, range, brightness)
end

local function lake(origin: Vector3)
	WorldKit.fill(
		CFrame.new(origin + Vector3.new(0, -FLOOR / 2, -10)),
		Vector3.new(376, FLOOR, 372),
		Enum.Material.Water
	)
	TrenchRock.canyon(origin, HALF, FLOOR, TOP)
	-- broken columns that stand free in the water
	for index, spot in
		{ { -112, -52, 17, 74 }, { 118, 22, 16, 66 }, { 26, -150, 15, 92 }, { -52, -146, 18, 80 } }
	do
		TrenchRock.stack(origin + Vector3.new(spot[1], -FLOOR, spot[2]), spot[3], spot[4], index * 9.1)
	end
end

local function columns(folder, origin: Vector3, random: Random)
	for _, spot in
		{
			{ -66, 58, 15 },
			{ -84, 44, 24 },
			{ 72, 52, 18 },
			{ 92, 40, 27 },
			{ -98, -78, 30 },
			{ 112, -86, 32 },
			{ -120, 78, 34 },
			{ 122, 84, 38 },
			{ 104, 2, 20 },
			{ 50, -132, 24 },
		}
	do
		local turn = CFrame.Angles(0, random:NextNumber(0, 6), random:NextNumber(-0.08, 0.08))
		Kit.mesh(folder, "Columns", CFrame.new(origin + Vector3.new(spot[1], -6, spot[2])) * turn, {
			height = spot[3],
		})
	end
end

-- Black smokers. The heat only shows as a dull glow low between the chimneys.
local function vents(folder, origin: Vector3)
	for index, spot in { { 80, -20, 34 }, { 100, -46, 62 }, { 60, -58, 25 }, { 84, -84, 46 } } do
		local foot = origin + Vector3.new(spot[1], -9, spot[2])
		local tall = spot[3]
		Kit.mesh(folder, "Vent", CFrame.new(foot) * CFrame.Angles(0, index * 1.7, 0), { height = tall })
		local mouth = Kit.anchor(folder, foot + Vector3.new(0, tall - 1, 0), Vector3.new(3, 1, 3))
		Kit.smoke(mouth, SMOKE, {
			rate = 5,
			life = 9,
			size = 26,
			start = 0.12,
			speed = 7,
			up = 0.4,
			spread = 7,
			alpha = 0.5,
			light = 0.75,
		})
		if index <= 2 then
			lightAt(folder, foot + Vector3.new(-6, 14, 7), EMBER, 34, 2.6)
		end
	end
	for index, spot in { { 66, -8 }, { 86, -4 }, { 72, -34 }, { 52, -44 } } do
		local at = CFrame.new(origin + Vector3.new(spot[1], -1.5, spot[2])) * CFrame.Angles(0, index * 2, 0)
		Kit.mesh(folder, "Columns", at * CFrame.new(0, -7, 0), { height = 9 })
		Kit.mesh(folder, "Worms", at * CFrame.new(0, 1, 0), { height = 7, decor = true })
	end
	lightAt(folder, origin + Vector3.new(66, 7, -14), LIVING, 28, 2.2)
end

-- The wreck lies on its side against the rocks. One battery lamp inside never went out.
local function wreck(folder, origin: Vector3)
	local base = CFrame.new(origin + Vector3.new(-94, -8, 2))
		* CFrame.Angles(0, math.rad(-32), 0)
		* CFrame.Angles(math.rad(5), 0, math.rad(-17))
	Kit.mesh(folder, "Sub", base, { length = 74 })
	lightAt(folder, origin + Vector3.new(-70, 9, 6), WARM, 30, 2.4)
	lightAt(folder, origin + Vector3.new(-62, 30, -26), PALE, 56, 2.2)
end

-- One rib: the head sits on the spine, the tip bends back in towards the water.
local function rib(folder, along: CFrame, side: number, length: number)
	local out, up = along.RightVector * side, along.UpVector
	local angle = math.rad(55)
	local down = out * math.sin(angle) - up * math.cos(angle)
	local back = out * math.cos(angle) + up * math.sin(angle)
	local frame = CFrame.fromMatrix(along.Position, down:Cross(back), down, back)
	Kit.mesh(folder, "Rib", frame, { height = length, decor = true })
end

-- Colossal bones: the spine runs along the far side of the lake, the ribs come down into the water like arches.
local function bones(folder, origin: Vector3)
	local function spine(t: number): Vector3
		return origin + Vector3.new(-10 + 122 * t, 45 - 30 * t * t, -98 - 34 * math.sin(t * 2.4))
	end
	for index = 0, 15 do
		local t = index / 15
		local at = spine(t)
		local along = CFrame.lookAt(at, spine(t + 0.02))
		local size = 9.5 - 6 * t
		Kit.mesh(folder, "Vertebra", along * CFrame.new(0, -size / 2, 0), { height = size, decor = true })
		if index >= 1 and index <= 10 then
			local tall = (at.Y - origin.Y + 8) * 1.04
			for _, side in { -1, 1 } do
				rib(folder, along, side, tall)
			end
		end
	end
	Kit.mesh(
		folder,
		"Skull",
		CFrame.new(origin + Vector3.new(-32, -7, -68))
			* CFrame.Angles(0, math.rad(164), 0)
			* CFrame.Angles(math.rad(20), 0, math.rad(8)),
		{ length = 50 }
	)
	-- cold light from behind, so the bones stand out as a silhouette
	lightAt(folder, origin + Vector3.new(-6, 14, -124), LIVING, 60, 4.6)
	lightAt(folder, origin + Vector3.new(38, 10, -122), LIVING, 60, 5)
	lightAt(folder, origin + Vector3.new(80, 12, -116), PALE, 60, 3.6)
end

-- Sparse living light: jellyfish, plankton and, far away, the lures of things that stay out of sight.
local function life(folder, origin: Vector3, random: Random)
	for _, spot in
		{
			{ -26, 27, -44, 2.6 },
			{ -14, 36, -58, 1.7 },
			{ 34, 44, -66, 3.2 },
			{ 22, 21, -28, 1.5 },
			{ -58, 52, -66, 2.2 },
			{ 56, 30, 14, 1.8 },
			{ -46, 24, 40, 1.6 },
		}
	do
		Kit.jellyfish(folder, origin + Vector3.new(spot[1], spot[2], spot[3]), spot[4], PALE)
	end
	for _, spot in
		{ { -104, 38, -128 }, { 12, 62, -168 }, { 98, 54, -140 }, { -30, 24, -166 }, { 112, 26, -60 } }
	do
		local at = origin + Vector3.new(spot[1], spot[2], spot[3])
		local tint = if random:NextNumber() < 0.5 then LIVING else rgb(206, 226, 180)
		Kit.orb(folder, CFrame.new(at), Vector3.one * 0.9, tint, Enum.Material.Neon)
		Kit.orb(folder, CFrame.new(at), Vector3.one * 2.6, tint, Enum.Material.Neon).Transparency = 0.88
	end
	for _, field in { { 0, 10, 10, 190, 20, 110 }, { 10, 22, -80, 200, 44, 90 } } do
		local cloud = Kit.anchor(
			folder,
			origin + Vector3.new(field[1], field[2], field[3]),
			Vector3.new(field[4], field[5], field[6])
		)
		local glow = Instance.new("ParticleEmitter")
		glow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		glow.Color = ColorSequence.new(LIVING, PALE)
		glow.Shape = Enum.ParticleEmitterShape.Box
		glow.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		glow.Rate = 9
		glow.Lifetime = NumberRange.new(7, 12)
		glow.Speed = NumberRange.new(0.2, 0.9)
		glow.SpreadAngle = Vector2.new(180, 180)
		glow.LightEmission = 1
		glow.LightInfluence = 0
		glow.Size = NumberSequence.new(0.22)
		glow.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.25),
			NumberSequenceKeypoint.new(0.7, 0.4),
			NumberSequenceKeypoint.new(1, 1),
		})
		glow.Parent = cloud
	end
	local mist = Kit.anchor(folder, origin + Vector3.new(0, 3, -90), Vector3.new(180, 1, 90))
	Kit.smoke(mist, rgb(44, 62, 72), {
		rate = 2,
		life = 14,
		size = 46,
		start = 0.6,
		speed = 0.6,
		spread = 80,
		alpha = 0.16,
		light = 0.6,
	})
end

local function dock(folder, origin: Vector3)
	local function at(x, y, z)
		return origin + Vector3.new(x, y, z)
	end
	local wood = rgb(92, 84, 76)
	Kit.deck(folder, CFrame.new(at(0, 4, 112)), 88, 64, wood, WARM)
	for _, x in { -38, 0, 38 } do
		for _, z in { 85, 138 } do
			Kit.pipe(folder, at(x, 2.4, z), at(x, -40, z), 4, RUST, true)
		end
		Kit.pipe(folder, at(x, 1, 86), at(x, -16, 137), 1, RUST)
	end
	Kit.ramp(folder, at(-36, 4, 80.5), at(-36, -3, 68), 10, wood)
	Kit.ramp(folder, at(36, 4, 80.5), at(36, -3, 68), 10, wood)
	for _, side in { -1, 1 } do
		Kit.rail(folder, at(side * 43.6, 4, 82), at(side * 43.6, 4, 143))
	end
	Kit.rail(folder, at(-43, 4, 143.6), at(43, 4, 143.6))

	WorldKit.arrival(CFrame.new(at(0, 4.5, 90)), folder, "DeepArrival")
	Kit.market(folder, CFrame.lookAt(at(24, 4, 90), at(4, 4, 100)))
	Kit.shop(folder, CFrame.lookAt(at(-24, 4, 90), at(-4, 4, 100)))
	Kit.map(folder, CFrame.lookAt(at(-30, 4, 114), at(-6, 4, 104)))
	Kit.diveBell(folder, CFrame.new(at(28, 4, 118)), "MidnightTrench", false, WARM)

	Kit.mesh(folder, "Winch", CFrame.lookAt(at(14, 4, 130), at(28, 4, 122)), { length = 7 })
	Kit.mesh(folder, "Drums", CFrame.new(at(-36, 4, 134)) * CFrame.Angles(0, 0.8, 0), { length = 7.5 })
	Kit.mesh(folder, "Anchor", CFrame.new(at(-20, 4, 134)) * CFrame.Angles(0, 2.2, 0), { length = 7 })
	Kit.lamp(folder, at(-13, 4, 81.5), WARM, true)
	Kit.lamp(folder, at(13, 4, 81.5), WARM, true)
	Kit.lamp(folder, at(-42, 4, 104), WARM, true)
	Kit.lamp(folder, at(42, 4, 104), WARM, true)
	Kit.floodlight(folder, at(-43, 4, 82), at(-60, 2, 14))
	Kit.floodlight(folder, at(43, 4, 82), at(64, 0, 16))
	Kit.plate(folder, "Midnight Trench", CFrame.new(at(0, 12, 143)), Vector3.new(18, 3, 0.4))
	for _, x in { -8, 8 } do
		Kit.pipe(folder, at(x, 4, 143.4), at(x, 13.8, 143.4), 0.45, RUST)
	end
end

function TrenchDeep.build(folder, origin: Vector3)
	local random = Random.new(42)
	lake(origin)
	columns(folder, origin, random)
	vents(folder, origin)
	wreck(folder, origin)
	bones(folder, origin)
	life(folder, origin, random)
	dock(folder, origin)
end

return TrenchDeep
