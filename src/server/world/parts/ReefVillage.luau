-- The stilt village of the Coral Reef: plank decks on piles, rope rails, ramps, thatched stalls and huts.
local WorldKit = require(script.Parent.Parent.WorldKit)

local ReefVillage = {}

local WOOD = Enum.Material.Wood
local PLANK = Color3.fromRGB(134, 116, 95)
local PLANK_DARK = Color3.fromRGB(96, 80, 65)
local PILE = Color3.fromRGB(84, 70, 58)
local WET = Color3.fromRGB(48, 50, 42)
local ROPE = Color3.fromRGB(164, 142, 106)
local GLOW = Color3.fromRGB(255, 176, 92)
local BOARD = 2.6

local rng = Random.new(41)

-- A round pole from a to b.
local function pole(folder, a: Vector3, b: Vector3, thickness: number, color: Color3, material, scenery: boolean?)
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
	local tide = Vector3.new(x, 0.9, z)
	pole(folder, tide - Vector3.new(0, 17, 0) + lean * 2, tide, thick * 1.16, WET, WOOD)
	pole(folder, tide - Vector3.new(0, 0.3, 0), Vector3.new(x, top, z) - lean * 0.2, thick, PILE, WOOD)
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
			local at = frame
				* Vector3.new(side * (across / 2 + 0.35), 0, (index / piles - 0.5) * (run - 2))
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
		local top = foot + Vector3.new(rng:NextNumber(-0.2, 0.2), rng:NextNumber(3, 3.6), rng:NextNumber(-0.2, 0.2))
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
		Size = Vector3.new(0.6, 1.1, 0.6),
		CFrame = hang,
		Color = GLOW,
		Material = Enum.Material.Neon,
		Transparency = 0.15,
		Parent = folder,
	})
	WorldKit.decor({
		Size = Vector3.new(0.9, 0.2, 0.9),
		CFrame = hang * CFrame.new(0, -0.62, 0),
		Color = Color3.fromRGB(94, 74, 44),
		Material = Enum.Material.CorrodedMetal,
		Parent = folder,
	})
	pole(folder, hang * Vector3.new(0, 0.8, 0), hang * Vector3.new(0, 1.5, 0), 0.1, PILE, WOOD, true)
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
	ReefVillage.sign(folder, frame * CFrame.new(0, height - 3.7, 0), Vector3.new(width * 0.78, 2.7, 0.4), text)
end

return ReefVillage
