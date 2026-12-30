-- The stilt village of the Coral Reef: plank decks on piles, rope rails, ramps, thatched stalls and huts.
local WorldKit = require(script.Parent.Parent.WorldKit)

local ReefVillage = {}

local WOOD = Enum.Material.Wood
local PLANK = Color3.fromRGB(128, 134, 118)
local PLANK_DARK = Color3.fromRGB(86, 88, 78)
local PILE = Color3.fromRGB(76, 73, 63)
local WET = Color3.fromRGB(48, 50, 42)
local ROPE = Color3.fromRGB(164, 142, 106)
local GLOW = Color3.fromRGB(255, 176, 92)
local BOARD = 3.1

local rng = Random.new(41)

-- A round pole from a to b.
local function pole(
	folder,
	a: Vector3,
	b: Vector3,
	thickness: number,
	color: Color3,
	material,
	scenery: boolean?
)
	local make = if scenery then WorldKit.decor else WorldKit.part
	return make({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new((b - a).Magnitude, thickness, thickness),
		CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0),
		Color = color,
		Material = material or WOOD,
		Parent = folder,
	})
end
ReefVillage.pole = pole

-- A pile that stands on the seabed, dark and overgrown below the tide line.
function ReefVillage.pile(folder, x: number, top: number, z: number, thickness: number?)
	local thick = thickness or rng:NextNumber(1.1, 1.5)
	local lean = Vector3.new(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5))
	local foot = Vector3.new(x, -15, z) + lean * 2
	local head = Vector3.new(x, top, z)
	if top < 3.2 then
		pole(folder, foot, head, thick, PILE) -- hidden under a deck edge, one piece will do
		return
	end
	local tide = Vector3.new(x, 0.9, z)
	pole(folder, foot, tide, thick * 1.14, WET)
	pole(folder, tide - Vector3.new(0, 0.3, 0), head, thick, PILE)
end

-- Loose boards on two beams. `along` is the walking direction; boards lie across it.
function ReefVillage.deck(folder, center: Vector3, width: number, depth: number, along: "x" | "z")
	local run = if along == "z" then depth else width
	local across = if along == "z" then width else depth
	local turn = if along == "z" then 0 else math.pi / 2
	local frame = CFrame.new(center) * CFrame.Angles(0, turn, 0)
	local rows = math.max(1, math.round(across / 20))
	local count = math.round(run / BOARD)
	local pitch, length = run / count, across / rows
	for row = 1, rows do
		for index = 1, count do
			local x = (row - 0.5) * length - across / 2 + rng:NextNumber(-0.25, 0.25)
			local z = (index - 0.5) * pitch - run / 2
			WorldKit.part({
				Name = "Plank",
				Size = Vector3.new(length + rng:NextNumber(-0.1, 0.7), 0.5, pitch - 0.14),
				CFrame = frame
					* CFrame.new(x, -0.25 - rng:NextNumber(0, 0.07), z)
					* CFrame.Angles(0, math.rad(rng:NextNumber(-0.7, 0.7)), 0),
				Color = PLANK:Lerp(PLANK_DARK, rng:NextNumber(0, 0.85)),
				Material = WOOD,
				CastShadow = false,
				Parent = folder,
			})
		end
	end
	for _, side in { -1, 1 } do
		WorldKit.part({
			Size = Vector3.new(0.9, 1.1, run),
			CFrame = frame * CFrame.new(side * (across / 2 - 1), -1.05, 0),
			Color = PILE,
			Material = WOOD,
			Parent = folder,
		})
		local piles = math.max(1, math.round(run / 15))
		for index = 0, piles do
			local at = frame * Vector3.new(side * (across / 2 + 0.35), 0, (index / piles - 0.5) * (run - 2))
			local tall = if index % 2 == 0 then rng:NextNumber(0.4, 2.2) else 0.1
			ReefVillage.pile(folder, at.X, center.Y + tall, at.Z)
		end
	end
end

-- A sloping gangway from a deck edge down into the water, so swimmers can walk out.
function ReefVillage.ramp(folder, edge: Vector3, direction: Vector3, width: number)
	local foot = edge + direction * 10 - Vector3.new(0, 7, 0)
	local frame = CFrame.lookAt((edge + foot) / 2, foot)
	local length = (foot - edge).Magnitude
	WorldKit.part({
		Name = "Ramp",
		Size = Vector3.new(width, 0.5, length),
		CFrame = frame * CFrame.new(0, -0.25, 0),
		Color = PLANK_DARK,
		Material = Enum.Material.WoodPlanks,
		Parent = folder,
	})
	for index = 1, 3 do
		WorldKit.decor({
			Size = Vector3.new(width - 0.6, 0.25, 0.4),
			CFrame = frame * CFrame.new(0, 0.08, length / 2 - index * 2),
			Color = PILE,
			Material = WOOD,
			CastShadow = false,
			Parent = folder,
		})
	end
end

-- Posts with a sagging rope between them, only for looks.
function ReefVillage.rail(folder, from: Vector3, to: Vector3)
	local count = math.max(1, math.round((to - from).Magnitude / 11))
	local previous
	for index = 0, count do
		local foot = from:Lerp(to, index / count)
		local top = foot
			+ Vector3.new(rng:NextNumber(-0.2, 0.2), rng:NextNumber(3, 3.6), rng:NextNumber(-0.2, 0.2))
		pole(folder, foot - Vector3.new(0, 1, 0), top, 0.6, PILE, WOOD, true)
		local knot = top - Vector3.new(0, 0.5, 0)
		if previous then
			local low = previous:Lerp(knot, 0.5) - Vector3.new(0, 0.7, 0)
			pole(folder, previous, low, 0.22, ROPE, Enum.Material.Fabric, true)
			pole(folder, low, knot, 0.22, ROPE, Enum.Material.Fabric, true)
		end
		previous = knot
	end
end

-- A lantern on a pole; only some of them carry a real light.
function ReefVillage.lantern(folder, foot: Vector3, toward: Vector3, lit: boolean?)
	local frame = CFrame.lookAt(foot, Vector3.new(toward.X, foot.Y, toward.Z))
	pole(folder, foot - Vector3.new(0, 1, 0), frame * Vector3.new(0.15, 9, 0.1), 0.55, PILE, WOOD, true)
	pole(folder, frame * Vector3.new(0, 8.3, 0.4), frame * Vector3.new(0, 8.6, -2.2), 0.34, PILE, WOOD, true)
	pole(folder, frame * Vector3.new(0, 6.7, 0), frame * Vector3.new(0, 8.4, -1.3), 0.24, PILE, WOOD, true)
	local hang = frame * CFrame.new(0, 7.1, -2)
	WorldKit.decor({
		Size = Vector3.new(0.9, 0.22, 0.9),
		CFrame = hang * CFrame.new(0, 0.72, 0),
		Color = Color3.fromRGB(94, 74, 44),
		Material = Enum.Material.CorrodedMetal,
		Parent = folder,
	})
	local glass = WorldKit.decor({
		Size = Vector3.new(0.66, 1.1, 0.66),
		CFrame = hang,
		Color = Color3.fromRGB(214, 176, 120),
		Material = Enum.Material.Glass,
		Transparency = 0.55,
		Parent = folder,
	})
	WorldKit.decor({
		Size = Vector3.new(0.9, 0.2, 0.9),
		CFrame = hang * CFrame.new(0, -0.62, 0),
		Color = Color3.fromRGB(94, 74, 44),
		Material = Enum.Material.CorrodedMetal,
		Parent = folder,
	})
	pole(
		folder,
		hang * Vector3.new(0, -0.35, 0),
		hang * Vector3.new(0, 0.2, 0),
		0.24,
		GLOW,
		Enum.Material.Neon,
		true
	)
	if lit then
		WorldKit.light(glass, GLOW, 22, 1.1)
	end
end

-- A carved plank with painted letters, hanging between two posts or on a stall.
function ReefVillage.sign(folder, frame: CFrame, size: Vector3, text: string)
	local board = WorldKit.decor({
		Name = "Sign",
		Size = size,
		CFrame = frame,
		Color = Color3.fromRGB(86, 66, 49),
		Material = Enum.Material.WoodPlanks,
		Parent = folder,
	})
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 1
		gui.MaxDistance = 160
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.fromScale(0.88, 0.72)
		label.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.SemiBold)
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(232, 218, 188)
		label.TextTransparency = 0.08
		label.Text = string.upper(text)
		label.Parent = gui
		gui.Parent = board
	end
	return board
end

-- The zone name on a beam between two tall piles.
function ReefVillage.gate(folder, frame: CFrame, width: number, height: number, text: string)
	for _, side in { -1, 1 } do
		local foot = (frame * CFrame.new(side * width / 2, 0, 0)).Position
		ReefVillage.pile(folder, foot.X, foot.Y + height, foot.Z, 1.4)
	end
	local a = frame * Vector3.new(-width / 2 - 1.5, height - 1, 0)
	local b = frame * Vector3.new(width / 2 + 1.5, height - 0.6, 0)
	pole(folder, a, b, 0.9, PILE, WOOD, true)
	for _, side in { -1, 1 } do
		pole(
			folder,
			frame * Vector3.new(side * width * 0.3, height - 0.9, 0),
			frame * Vector3.new(side * width * 0.3, height - 2.4, 0),
			0.2,
			ROPE,
			Enum.Material.Fabric,
			true
		)
	end
	ReefVillage.sign(
		folder,
		frame * CFrame.new(0, height - 3.7, 0),
		Vector3.new(width * 0.78, 2.7, 0.4),
		text
	)
end

-- An invisible counter in front of a mesh, so prompts float at hand height instead of in the roof.
local function counter(folder, frame: CFrame): BasePart
	return WorldKit.decor({
		Name = "Counter",
		Size = Vector3.new(7, 2, 2),
		CFrame = frame * CFrame.new(0, 3.4, -2),
		Transparency = 1,
		Parent = folder,
	})
end

-- A thatched stall with its name on a plank. Returns the counter that carries the prompt and the tag.
function ReefVillage.stall(folder, frame: CFrame, mesh: string, text: string): BasePart
	WorldKit.mesh("Reef", mesh, frame, folder, { height = 14.5 })
	ReefVillage.sign(folder, frame * CFrame.new(0, 9.6, -5.6), Vector3.new(7.4, 1.7, 0.3), text)
	return counter(folder, frame)
end

-- The board with the sea chart.
function ReefVillage.chart(folder, frame: CFrame): BasePart
	WorldKit.mesh("Reef", "Chart", frame, folder, { height = 9.5 })
	return counter(folder, frame)
end

local FLOORS = { Hut = 0.25, Shack = 0.3 } -- where the porch is, as part of the height of the mesh

-- A house on stilts. `foot` is at sea level; the porch ends up at deck height.
function ReefVillage.hut(folder, foot: Vector3, turn: number, height: number, mesh: string)
	local frame = CFrame.new(foot + Vector3.new(0, 3.2 - height * FLOORS[mesh], 0))
		* CFrame.Angles(0, math.rad(turn), 0)
	local house = WorldKit.mesh("Reef", mesh, frame, folder, { height = height })
	for _, corner in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local at = frame * Vector3.new(corner[1] * house.Size.X * 0.28, 0, corner[2] * house.Size.Z * 0.28)
		ReefVillage.pile(folder, at.X, 2.4, at.Z, 1.2)
	end
end

local PROPS = {
	-- mesh, x, height above the deck, z, turn, height
	{ "Cargo", 94, 0, 12, 40, 4.6 },
	{ "Cargo", 62, 0, 30, 200, 4 },
	{ "Cargo", 79, 0, -100, 120, 4.4 },
	{ "Cargo", 152, 0, 10, 300, 4.2 },
	{ "Cargo", -73, -1, 46, 10, 3.8 },
	{ "Cargo", 75, 0, 108, 80, 4.2 },
	{ "Rack", 95, 0, 33, 60, 6.5 },
	{ "Rack", 76, 0, 96, 100, 6.5 },
	{ "Rack", 76, 0, -86, 85, 6 },
}

function ReefVillage.props(folder, at: (number, number, number) -> Vector3, deck: number)
	for _, item in PROPS do
		local frame = CFrame.new(at(item[2], deck + item[3], item[4]))
			* CFrame.Angles(0, math.rad(item[5]), 0)
		WorldKit.mesh("Reef", item[1], frame, folder, { height = item[6] })
	end
	-- Outriggers: three in the water by the decks, one pulled up on the beach.
	for _, item in
		{ { 90, -0.9, 48, 8 }, { 84, -0.9, -74, 170 }, { 137, 4.4, 47, 60 }, { -82, -0.9, 38, 12 } }
	do
		local frame = CFrame.new(at(item[1], item[2], item[3])) * CFrame.Angles(0, math.rad(item[4]), 0)
		WorldKit.mesh("Reef", "Canoe", frame, folder, { length = 19 })
	end
end

return ReefVillage
