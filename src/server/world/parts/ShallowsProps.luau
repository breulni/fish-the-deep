-- Building blocks for the harbour: worn planks, piles, ropes, carved signs, lamps and the meshes of the zone.
local WorldKit = require(script.Parent.Parent.WorldKit)

local Props = {}

local TIMBER = {
	Color3.fromRGB(122, 104, 86),
	Color3.fromRGB(134, 115, 94),
	Color3.fromRGB(110, 94, 79),
	Color3.fromRGB(143, 126, 105),
	Color3.fromRGB(101, 87, 75),
}
local TARRED = Color3.fromRGB(62, 52, 45)
local ROPE = BrickColor.new(Color3.fromRGB(126, 108, 82))
local BRASS = Color3.fromRGB(176, 138, 74)
local LETTERS = Color3.fromRGB(236, 224, 198)
local LAMPLIGHT = Color3.fromRGB(255, 186, 104)

Props.TIMBER, Props.TARRED, Props.BRASS, Props.LAMPLIGHT = TIMBER, TARRED, BRASS, LAMPLIGHT

local random = Random.new(41)

function Props.part(parent: Instance, cframe: CFrame, size: Vector3, color: Color3, extra: any?): any
	local props: any = {
		Parent = parent,
		CFrame = cframe,
		Size = size,
		Color = color,
		Material = Enum.Material.Wood,
	}
	for key, value in extra or {} do
		props[key] = value
	end
	return WorldKit.part(props)
end

function Props.decor(parent: Instance, cframe: CFrame, size: Vector3, color: Color3, extra: any?): any
	local part = Props.part(parent, cframe, size, color, extra)
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	return part
end

function Props.mesh(parent: Instance, name: string, cframe: CFrame, options: any?): MeshPart
	return WorldKit.mesh("Shallows", name, cframe, parent, options)
end

-- Loose boards laid across the way from one point to the other; the points are on the walking height.
function Props.deck(
	parent: Instance,
	from: Vector3,
	to: Vector3,
	width: number,
	board: number?,
	pieces: number?
)
	local along = CFrame.lookAt(from, to)
	local length = (to - from).Magnitude
	local count = math.max(1, math.round(length / (board or 2)))
	local step = length / count
	local split = pieces or 1
	for index = 1, count do
		local left = -width / 2
		for piece = 1, split do
			-- staggered joints, so no seam runs through the whole deck
			local right = if piece == split
				then width / 2
				else -width / 2 + width * piece / split + ((index * 5) % 7 - 3) * 1.1
			local wear = random:NextNumber(-0.05, 0)
			local tilt = CFrame.Angles(random:NextNumber(-0.006, 0.006), 0, 0)
			Props.part(
				parent,
				along * CFrame.new((left + right) / 2, -0.25 + wear, -(index - 0.5) * step) * tilt,
				Vector3.new(right - left - 0.06, 0.5, step - 0.09),
				TIMBER[random:NextInteger(1, #TIMBER)]
			)
			left = right
		end
	end
	for _, side in { -0.42, 0, 0.42 } do
		local beam = along * CFrame.new(side * width, -0.95, -length / 2)
		Props.part(parent, beam, Vector3.new(0.9, 0.9, length), TARRED)
	end
end

-- A wooden pile from the seabed up; `top` is where it ends above the water.
function Props.pile(parent: Instance, x: number, z: number, water: number, top: number)
	local height = 10.4
	local lean = CFrame.Angles(0, random:NextNumber(0, 6), 0)
		* CFrame.Angles(random:NextNumber(-0.02, 0.02), 0, 0)
	Props.mesh(parent, "Pile", CFrame.new(x, water + top - height, z) * lean, { height = height })
end

-- A slack rope between two points; the engine draws the curve, so it costs no parts.
function Props.rope(parent: Instance, from: Vector3, to: Vector3, slack: number?)
	local holder = Props.decor(parent, CFrame.new(from), Vector3.one * 0.2, TARRED)
	holder.Name, holder.Transparency = "RopeEnd", 1
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	b.Position = to - from
	a.Parent, b.Parent = holder, holder
	local rope = Instance.new("RopeConstraint")
	rope.Attachment0, rope.Attachment1 = a, b
	rope.Length = (to - from).Magnitude * (slack or 1.06)
	rope.Thickness = 0.17
	rope.Color = ROPE
	rope.Visible = true
	rope.Parent = holder
end

-- Piles with a rope between them along the edge of a deck.
function Props.railing(parent: Instance, from: Vector3, to: Vector3, spacing: number?)
	local count = math.max(1, math.round((to - from).Magnitude / (spacing or 9)))
	local previous
	for index = 0, count do
		local spot = from:Lerp(to, index / count)
		Props.pile(parent, spot.X, spot.Z, spot.Y - 3, 6.1)
		local knot = spot + Vector3.new(0, 2.5, 0)
		if previous then
			Props.rope(parent, previous, knot)
		end
		previous = knot
	end
end

-- Carved letters on a plank, readable from both sides; `cframe` is the middle of the board.
function Props.sign(parent: Instance, cframe: CFrame, text: string, width: number, height: number): BasePart
	local board = Props.decor(parent, cframe, Vector3.new(width, height, 0.35), TARRED, { Name = "Sign" })
	for _, side in { -1, 1 } do
		Props.decor(
			parent,
			cframe * CFrame.new(0, side * height / 2, 0),
			Vector3.new(width + 0.3, 0.16, 0.5),
			BRASS,
			{ Material = Enum.Material.Metal }
		)
	end
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = math.clamp(110 / height, 16, 60)
		gui.LightInfluence = 0.75
		gui.MaxDistance = 220
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.48)
		label.Size = UDim2.fromScale(0.9, 0.78)
		label.FontFace = Font.fromName("Oswald", Enum.FontWeight.SemiBold)
		label.TextScaled = true
		label.TextColor3 = LETTERS
		label.Text = string.upper(text)
		label.Parent = gui
		gui.Parent = board
	end
	return board
end

-- A sign hanging from an arm on a post; `cframe` is on the ground and faces the reader.
function Props.signpost(parent: Instance, cframe: CFrame, text: string, width: number)
	local height = 8.4
	Props.part(parent, cframe * CFrame.new(0, height / 2 - 1, 0), Vector3.new(0.7, height + 2, 0.7), TARRED)
	Props.decor(
		parent,
		cframe * CFrame.new(width / 2 + 0.1, height - 0.6, 0),
		Vector3.new(width + 1.6, 0.45, 0.45),
		TARRED
	)
	for _, x in { 0.9, width - 0.3 } do
		Props.decor(
			parent,
			cframe * CFrame.new(x, height - 1.1, 0),
			Vector3.new(0.12, 0.7, 0.12),
			Color3.fromRGB(70, 62, 56),
			{ Material = Enum.Material.CorrodedMetal }
		)
	end
	Props.sign(parent, cframe * CFrame.new(width / 2 + 0.3, height - 2.3, 0), text, width, 1.7)
end

function Props.lamp(parent: Instance, cframe: CFrame, range: number?)
	local lamp = Props.mesh(parent, "Lamp", cframe, { height = 8.6, decor = true })
	local at = Instance.new("Attachment")
	at.Position = Vector3.new(0, lamp.Size.Y * 0.2, 0)
	at.Parent = lamp
	WorldKit.light(at :: any, LAMPLIGHT, range or 22, 0.75)
end

-- Rails and rungs to look at, with an invisible truss that lets swimmers climb out.
function Props.ladder(parent: Instance, cframe: CFrame)
	Props.part(
		parent,
		cframe * CFrame.new(0, -4, 0),
		Vector3.new(2, 8, 2),
		TARRED,
		{ ClassName = "TrussPart", Transparency = 1, CastShadow = false }
	)
	for _, side in { -1, 1 } do
		Props.decor(parent, cframe * CFrame.new(side, -2.6, 0.3), Vector3.new(0.3, 7.4, 0.35), TIMBER[5])
	end
	for rung = 0, 5 do
		Props.decor(
			parent,
			cframe * CFrame.new(0, 0.6 - rung * 1.2, 0.3),
			Vector3.new(2, 0.22, 0.3),
			TIMBER[2]
		)
	end
end

return Props
