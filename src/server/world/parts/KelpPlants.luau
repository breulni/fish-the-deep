-- Living and drowned things of the Kelp Forest: giant kelp, mangroves, driftwood and old pilings.
local WorldKit = require(script.Parent.Parent.WorldKit)

local KelpPlants = {}

local LIBRARY = "Kelp"
local TAU = math.pi * 2
-- Wet leathery tones; the meshes carry the Leather material, so the colour is free per plant.
local LEAVES = {
	Color3.fromRGB(104, 108, 58),
	Color3.fromRGB(88, 100, 52),
	Color3.fromRGB(116, 102, 58),
	Color3.fromRGB(82, 90, 56),
}

-- A round length of wood between two points.
function KelpPlants.log(folder: Instance, from: Vector3, to: Vector3, thickness: number, color: Color3): Part
	return WorldKit.decor({
		Name = "Log",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new((to - from).Magnitude, thickness, thickness),
		CFrame = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0),
		Color = color,
		Material = Enum.Material.Wood,
		Parent = folder,
	})
end

function KelpPlants.piling(folder: Instance, rng: Random, deck: Vector3)
	KelpPlants.log(
		folder,
		Vector3.new(deck.X, deck.Y - 16, deck.Z),
		deck + Vector3.new(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0.4, 1.6), rng:NextNumber(-0.3, 0.3)),
		rng:NextNumber(1.2, 1.7),
		Color3.fromRGB(60, 68, 60)
	)
end

-- Kelp that breaks the surface and leans over the water. `lean` is the tilt in degrees towards `heading` (radians).
function KelpPlants.kelp(
	folder: Instance,
	rng: Random,
	at: Vector3,
	height: number,
	heading: number,
	lean: number
)
	local frame = CFrame.new(at - Vector3.new(0, 8, 0))
		* CFrame.Angles(0, -heading, 0)
		* CFrame.Angles(0, 0, -math.rad(lean))
		* CFrame.Angles(0, rng:NextNumber(0, TAU), 0)
	local part = WorldKit.mesh(LIBRARY, "Frond", frame, folder, {
		height = height + 8,
		decor = true,
		color = LEAVES[rng:NextInteger(1, #LEAVES)],
	})
	-- Squeezed a little, each its own way: at full width the crowns look like willows.
	part.Size *= Vector3.new(rng:NextNumber(0.55, 0.85), 1, rng:NextNumber(0.55, 0.85))
end

-- A stand of kelp: one tall strand with shorter ones around it, all bent by the same current.
function KelpPlants.stand(folder: Instance, rng: Random, at: Vector3, height: number, count: number)
	local heading = rng:NextNumber(0, TAU)
	KelpPlants.kelp(folder, rng, at, height, heading, rng:NextNumber(7, 14))
	for index = 2, count do
		local angle = index * 2.4 + heading
		local away = Vector3.new(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(5, 11)
		KelpPlants.kelp(
			folder,
			rng,
			at + away,
			height * rng:NextNumber(0.4, 0.75),
			heading + rng:NextNumber(-0.6, 0.6),
			rng:NextNumber(14, 30)
		)
	end
end

function KelpPlants.mangrove(folder: Instance, at: Vector3, height: number, turn: number, sink: number?)
	WorldKit.mesh(
		LIBRARY,
		"Mangrove",
		CFrame.new(at) * CFrame.Angles(0, math.rad(turn), 0),
		folder,
		{ height = height, decor = true, sink = sink or 4 }
	)
end

-- Low kelp in the shallows.
function KelpPlants.bush(folder: Instance, rng: Random, at: Vector3, height: number)
	WorldKit.mesh(LIBRARY, "Bush", CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, TAU), 0), folder, {
		height = height,
		decor = true,
		color = LEAVES[rng:NextInteger(1, #LEAVES)],
		sink = height * 0.2,
	})
end

return KelpPlants
