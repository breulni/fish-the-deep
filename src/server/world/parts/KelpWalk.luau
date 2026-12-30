-- Boardwalks of the Kelp Forest: loose mossy planks, sagging bridges, rope railings and the way out of the water.
-- Players walk on invisible flat slabs, so every visible plank may lie crooked without tripping anyone.
local WorldKit = require(script.Parent.Parent.WorldKit)
local KelpLight = require(script.Parent.KelpLight)
local KelpPlants = require(script.Parent.KelpPlants)

local KelpWalk = {}

-- Cool on purpose: the board texture and the lamplight are both warm, together they give weathered grey-brown.
local WOODS = {
	Color3.fromRGB(122, 125, 114),
	Color3.fromRGB(104, 107, 97),
	Color3.fromRGB(88, 91, 83),
	Color3.fromRGB(134, 134, 122),
	Color3.fromRGB(100, 106, 82), -- moss has grown into this one
}
local BEAM = Color3.fromRGB(48, 54, 50)
local ROPE = Color3.fromRGB(148, 130, 98)
local PLANK = 3.1

local function plank(folder: Instance, rng: Random, frame: CFrame, length: number, width: number)
	WorldKit.decor({
		Name = "Plank",
		Size = Vector3.new(length, 0.45, width),
		CFrame = frame
			* CFrame.new(0, rng:NextNumber(-0.05, 0.05) - 0.22, 0)
			* CFrame.Angles(rng:NextNumber(-0.02, 0.02), rng:NextNumber(-0.025, 0.025), 0),
		Color = WOODS[rng:NextInteger(1, #WOODS)],
		Material = Enum.Material.WoodPlanks,
		Parent = folder,
	})
end

local function slab(folder: Instance, frame: CFrame, size: Vector3)
	WorldKit.part({
		Name = "Walk",
		Size = size,
		CFrame = frame * CFrame.new(0, -size.Y / 2, 0),
		Transparency = 1,
		CastShadow = false,
		Material = Enum.Material.WoodPlanks, -- decides the sound of footsteps
		Parent = folder,
	})
end

-- Rope wound around a post. Returns the point where a hanging rope starts.
local function hook(folder: Instance, at: Vector3): Attachment
	local winding = WorldKit.decor({
		Name = "Knot",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.45, 0.82, 0.82),
		CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2),
		Color = ROPE,
		Material = Enum.Material.Fabric,
		Parent = folder,
	})
	local attachment = Instance.new("Attachment")
	-- Beams bend along the X axis of their attachments: straight down gives a hanging rope.
	attachment.CFrame = winding.CFrame:ToObjectSpace(CFrame.new(at) * CFrame.Angles(0, 0, -math.pi / 2))
	attachment.Parent = winding
	return attachment
end

local function hang(from: Attachment, to: Attachment, sag: number, thickness: number)
	local beam = Instance.new("Beam")
	beam.Name = "Rope"
	beam.Attachment0 = from
	beam.Attachment1 = to
	beam.CurveSize0 = sag
	beam.CurveSize1 = -sag
	beam.Width0 = thickness
	beam.Width1 = thickness
	beam.Segments = 8
	beam.FaceCamera = true
	beam.LightInfluence = 1
	beam.Color = ColorSequence.new(ROPE)
	beam.Transparency = NumberSequence.new(0)
	beam.Parent = from
end

-- A rope that hangs between two points in the air, for lantern lines.
function KelpWalk.rope(folder: Instance, from: Vector3, to: Vector3, sag: number)
	hang(hook(folder, from), hook(folder, to), sag, 0.3)
end

-- Posts with two sagging ropes along a row of points on deck height.
function KelpWalk.railing(folder: Instance, rng: Random, points: { Vector3 })
	local high, low
	for _, point in points do
		KelpPlants.log(
			folder,
			point - Vector3.new(0, 1.5, 0),
			point + Vector3.new(rng:NextNumber(-0.25, 0.25), 3.5, rng:NextNumber(-0.25, 0.25)),
			0.65,
			WOODS[rng:NextInteger(1, #WOODS)]
		)
		local nextHigh = hook(folder, point + Vector3.new(0, 3, 0))
		-- the lower rope shares the winding, so it costs no extra part
		local nextLow = Instance.new("Attachment")
		nextLow.CFrame = nextHigh.CFrame * CFrame.new(1.4, 0, 0)
		nextLow.Parent = nextHigh.Parent
		if high then
			hang(high, nextHigh, 1.1, 0.22)
			hang(low, nextLow, 1.3, 0.16)
		end
		high, low = nextHigh, nextLow
	end
end

-- Deck of loose planks. `frame` is the middle of its top; planks run along X, `width` studs long.
function KelpWalk.deck(folder: Instance, rng: Random, frame: CFrame, width: number, depth: number)
	slab(folder, frame, Vector3.new(width, 1, depth))
	local rows = math.floor(depth / PLANK)
	local step = depth / rows
	for row = 1, rows do
		local z = -depth / 2 + (row - 0.5) * step
		local left = -width / 2 - rng:NextNumber(0, 0.9)
		local right = width / 2 + rng:NextNumber(0, 0.9)
		-- Long rows are two planks with the seam in a different place every time.
		local seam = if width > 22 then rng:NextNumber(-width * 0.25, width * 0.25) else right
		plank(folder, rng, frame * CFrame.new((left + seam) / 2, 0, z), seam - left, step - 0.14)
		if seam < right then
			plank(folder, rng, frame * CFrame.new((seam + right) / 2, 0, z), right - seam - 0.1, step - 0.14)
		end
	end
	for _, x in { -width / 2 + 1.2, width / 2 - 1.2 } do
		WorldKit.decor({
			Name = "Beam",
			Size = Vector3.new(0.9, 1.1, depth + 1),
			CFrame = frame * CFrame.new(x, -1.05, 0),
			Color = BEAM,
			Material = Enum.Material.Wood,
			Parent = folder,
		})
		for _, z in { -depth / 2 + 0.6, depth / 2 - 0.6 } do
			KelpPlants.piling(folder, rng, (frame * CFrame.new(x * 1.06, 0, z)).Position)
		end
	end
end

-- Plank bridge that sags a little, with rope railings on both sides.
function KelpWalk.bridge(folder: Instance, rng: Random, from: Vector3, to: Vector3, width: number)
	local length = (to - from).Magnitude
	local side = (to - from).Unit:Cross(Vector3.yAxis).Unit
	local sag = math.min(1.1, length / 45)
	local function point(t: number): Vector3
		return from:Lerp(to, t) - Vector3.new(0, math.sin(t * math.pi) * sag, 0)
	end
	local pieces = math.max(1, math.ceil(length / 7))
	for index = 1, pieces do
		local a, b = point((index - 1) / pieces), point(index / pieces)
		slab(folder, CFrame.lookAt((a + b) / 2, b), Vector3.new(width, 0.6, (b - a).Magnitude + 0.3))
	end
	local count = math.ceil(length / PLANK)
	for index = 1, count do
		local a, b = point((index - 1) / count), point(index / count)
		local frame = CFrame.lookAt((a + b) / 2, b) * CFrame.new(rng:NextNumber(-0.35, 0.35), 0, 0)
		plank(folder, rng, frame, width + rng:NextNumber(-0.2, 0.9), (b - a).Magnitude - 0.2)
	end
	local spans = math.max(1, math.ceil(length / 12))
	for _, sign in { -1, 1 } do
		local points = {}
		for index = 0, spans do
			table.insert(points, point(index / spans) + side * sign * (width / 2 + 0.1))
		end
		KelpWalk.railing(folder, rng, points)
	end
end

-- Slope with foot battens from the water up to the deck.
function KelpWalk.ramp(folder: Instance, rng: Random, edge: Vector3, direction: Vector3, width: number)
	local foot = edge + direction * 10 + Vector3.new(0, -7, 0)
	local length = (foot - edge).Magnitude
	local frame = CFrame.lookAt((edge + foot) / 2, foot)
	slab(folder, frame, Vector3.new(width, 0.8, length))
	for index = 0, 2 do
		plank(
			folder,
			rng,
			frame * CFrame.new((index - 1) * width / 3, 0, 0) * CFrame.Angles(0, math.pi / 2, 0),
			length,
			width / 3 - 0.12
		)
	end
	for index = 1, 4 do
		WorldKit.decor({
			Name = "Batten",
			Size = Vector3.new(width - 0.6, 0.25, 0.5),
			CFrame = frame * CFrame.new(0, 0.1, length * (index / 5 - 0.5)),
			Color = BEAM,
			Material = Enum.Material.Wood,
			Parent = folder,
		})
	end
end

-- Carved name board. Quiet lettering that still reads from a boat.
function KelpWalk.board(folder: Instance, text: string, frame: CFrame, size: Vector3)
	local board = WorldKit.decor({
		Name = "Sign",
		CFrame = frame,
		Size = size,
		Color = Color3.fromRGB(70, 58, 45),
		Material = Enum.Material.WoodPlanks,
		Parent = folder,
	})
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = math.clamp(120 / size.Y, 10, 50)
		gui.LightInfluence = 0.35
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.fromScale(0.9, 0.72)
		label.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.SemiBold)
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(232, 218, 184)
		label.Text = string.upper(text)
		label.Parent = gui
		gui.Parent = board
	end
end

-- Storm lantern: iron cap and foot, smoky glass and a burning wick. `range` nil leaves out the real light.
function KelpWalk.lantern(folder: Instance, at: Vector3, range: number?, brightness: number?)
	local iron = Color3.fromRGB(58, 48, 42)
	for _, piece in { { -0.75, 0.3, 1.3 }, { 0.75, 0.25, 1.4 }, { 0.98, 0.3, 0.8 }, { 1.3, 0.4, 0.2 } } do
		WorldKit.decor({
			Name = "Iron",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(piece[2], piece[3], piece[3]),
			CFrame = CFrame.new(at + Vector3.new(0, piece[1], 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = iron,
			Material = Enum.Material.CorrodedMetal,
			Parent = folder,
		})
	end
	WorldKit.decor({
		Name = "Glass",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.25, 1, 1),
		CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(255, 190, 120),
		Material = Enum.Material.Glass,
		Transparency = 0.6,
		Parent = folder,
	})
	KelpLight.flame(folder, at - Vector3.new(0, 0.15, 0), range, brightness)
end

-- Crooked post with a lantern on an arm; `turn` (radians) is where the arm points.
function KelpWalk.lamp(folder: Instance, rng: Random, at: Vector3, turn: number, range: number?)
	local out = Vector3.new(math.cos(turn), 0, math.sin(turn))
	local lean = Vector3.new(rng:NextNumber(-0.5, 0.5), 0, rng:NextNumber(-0.5, 0.5))
	local knee, top = at + Vector3.new(0, 4.5, 0) + lean, at + Vector3.new(0, 9, 0) - lean * 0.4
	KelpPlants.log(folder, at - Vector3.new(0, 2, 0), knee, 0.8, WOODS[2])
	KelpPlants.log(folder, knee - Vector3.new(0, 0.2, 0), top, 0.65, WOODS[3])
	local tip = top + out * 2.4 - Vector3.new(0, 0.5, 0)
	KelpPlants.log(folder, top - Vector3.new(0, 0.8, 0), tip, 0.4, WOODS[3])
	KelpWalk.lantern(folder, tip - Vector3.new(0, 1.6, 0), range)
end

return KelpWalk
