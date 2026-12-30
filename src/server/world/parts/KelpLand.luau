-- Terrain of the Kelp Forest: drowned banks, mossy islets and low cliffs that close the horizon.
local KelpLand = {}

local MATERIAL = Enum.Material

-- A dome that rises `top` studs above the water and is `radius` studs wide at the waterline.
local function dome(at: Vector3, radius: number, top: number, material: Enum.Material)
	local ball = (radius * radius + top * top) / (2 * top)
	-- Very flat domes would need a ball that reaches far below the seabed; a cap keeps the fill small.
	ball = math.min(ball, 70)
	workspace.Terrain:FillBall(Vector3.new(at.X, at.Y + top - ball, at.Z), ball, material)
end

-- Rock at the waterline, mud above it and moss on the crown, each a little off centre so it never reads as a circle.
function KelpLand.islet(rng: Random, at: Vector3, radius: number, top: number)
	local angle = rng:NextNumber(0, math.pi * 2)
	local side = Vector3.new(math.cos(angle), 0, math.sin(angle))
	dome(at - side * radius * 0.35, radius * 0.8, top * 0.55, MATERIAL.Slate)
	dome(at + side * radius * 0.4, radius * 0.7, top * 0.7, MATERIAL.Mud)
	dome(at, radius * 0.75, top, MATERIAL.Ground)
	dome(at + side * radius * 0.15, radius * 0.6, top + 0.8, MATERIAL.LeafyGrass)
end

-- Steep overgrown rock, built from stacked balls: a silhouette in the mist, not a place to walk.
function KelpLand.crag(rng: Random, at: Vector3, radius: number, height: number)
	local steps = 4
	for index = 1, steps do
		local t = (index - 1) / (steps - 1)
		local size = radius * (1 - t * 0.55)
		local offset = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * radius * 0.25
		local spot = at + offset + Vector3.new(0, -6 + (height - size) * t, 0)
		workspace.Terrain:FillBall(spot, size, if index % 2 == 0 then MATERIAL.Slate else MATERIAL.Rock)
		if index > 1 then
			workspace.Terrain:FillBall(
				spot + Vector3.new(0, size * 0.32, 0),
				size * 0.78,
				MATERIAL.LeafyGrass
			)
		end
	end
end

-- A tumble of wet stones, `height` studs above the water, with moss on the highest one.
function KelpLand.boulders(rng: Random, at: Vector3, height: number)
	local turn = rng:NextNumber(0, math.pi * 2)
	for index = 1, 3 do
		local angle = turn + index * 2.1
		local size = height * (1.05 - index * 0.2)
		local spot = at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * height * 0.8
		workspace.Terrain:FillBall(
			spot + Vector3.new(0, size * 0.1, 0),
			math.max(size, 2.5),
			if index == 2 then MATERIAL.Rock else MATERIAL.Slate
		)
		if index == 1 then
			workspace.Terrain:FillBall(
				spot + Vector3.new(0, size * 0.55, 0),
				math.max(size * 0.62, 2),
				MATERIAL.LeafyGrass
			)
		end
	end
end

return KelpLand
