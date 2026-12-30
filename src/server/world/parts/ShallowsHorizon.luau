-- What the open sea promises: limestone islands that fade into the haze on both sides of the boat lane.
local Props = require(script.Parent.ShallowsProps)

local Horizon = {}

-- mesh, x, z, turn in degrees, height above the water
local ISLANDS = {
	{ "Stack", -196, -292, 20, 96 },
	{ "Stack", -262, -236, 140, 62 },
	{ "Arch", 148, -318, -28, 74 },
	{ "Stack", 226, -262, 250, 104 },
	{ "Stack", 96, -372, 80, 58 },
	{ "Stack", -96, -380, 200, 74 },
	{ "Stack", 300, -150, 310, 70 },
	{ "Arch", -190, 330, 60, 66 },
	{ "Stack", 150, 350, 100, 88 },
	{ "Stack", 40, 420, 10, 70 },
}

function Horizon.build(folder: Instance, center: Vector3)
	local model = Instance.new("Model")
	model.Name = "Horizon"
	-- streaming would otherwise drop the view that should pull players further out
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = folder
	for _, island in ISLANDS do
		local height = island[5]
		-- only the upper part of the stack rises from the sea, so it is broad at the waterline
		local scale = if island[1] == "Stack" then 2 else 1
		local spot = CFrame.new(center + Vector3.new(island[2], 0, island[3]))
		Props.mesh(
			model,
			island[1],
			spot * CFrame.Angles(0, math.rad(island[4]), 0),
			{ height = height * scale, sink = height * (scale - 1) * 1.15 + 3, decor = true }
		)
	end
end

return Horizon
