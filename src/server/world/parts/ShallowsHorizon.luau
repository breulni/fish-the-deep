-- What the open sea promises: limestone islands with green tops that fade into the haze on both sides of the lane.
local ReefCoral = require(script.Parent.ReefCoral)
local ReefLand = require(script.Parent.ReefLand)
local Rock = require(script.Parent.ShallowsRock)

local Horizon = {}

local TREE = Color3.fromRGB(214, 214, 190)

-- x, z, radius, height, seed. Everything stays outside the boat lane (x = -45 to 45) and outside the ground that
-- the zone and the hall write themselves (x -208 to 344, z -160 to 300).
local STACKS = {
	-- west of the lane
	{ -196, -292, 30, 96, 21.3 },
	{ -240, -330, 13, 42, 22.6 },
	{ -262, -236, 24, 62, 23.1 },
	{ -96, -380, 23, 74, 24.8 },
	{ -142, -372, 11, 34, 25.4 },
	-- east of the lane
	{ 226, -262, 33, 104, 26.2 },
	{ 276, -300, 15, 50, 27.7 },
	{ 96, -372, 19, 58, 28.5 },
	{ 322, -236, 25, 70, 29.9 },
	-- behind the island
	{ 150, 352, 28, 88, 30.4 },
	{ 104, 392, 15, 46, 31.2 },
	{ -262, 372, 22, 64, 32.6 },
}

local function arches()
	return {
		ReefLand.arch(Vector3.new(102, 0, -338), Vector3.new(188, 0, -300), 62, 12, 33.3),
		ReefLand.arch(Vector3.new(-222, 0, 336), Vector3.new(-148, 0, 354), 54, 11, 34.7),
	}
end

function Horizon.build(folder: Instance, center: Vector3)
	local model = Instance.new("Model")
	model.Name = "Horizon"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = folder

	local rocks = arches()
	for _, stack in STACKS do
		table.insert(rocks, ReefLand.stack(table.unpack(stack)))
	end
	Rock.build(center, rocks)

	-- Windswept trees on the tall ones give the cliffs their scale.
	local rng = Random.new(33)
	for _, stack in STACKS do
		local x, z, radius, height = table.unpack(stack)
		local rock = ReefLand.stack(table.unpack(stack))
		for index = 1, if height > 80 then 3 elseif height > 55 then 2 else 1 do
			local angle = rng:NextNumber(0, 6.28)
			local away = radius * 0.24 * index
			local px, pz = x + math.cos(angle) * away, z + math.sin(angle) * away
			local top = Rock.top(rock, px, pz)
			if top and top > height * 0.6 then
				local at = center + Vector3.new(px, top - 0.5, pz)
				ReefCoral.place(model, rng, "Tree", at, rng:NextNumber(11, 17), TREE, 9)
			end
		end
	end
end

return Horizon
