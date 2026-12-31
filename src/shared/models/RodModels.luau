-- The rods. The Handle is the PrimaryPart and the rod points along its -Z, so a grip only has to place the handle.
-- The blank is a chain of welds, which lets the view bend it. Handle and Blank1..4 are invisible; what people see is
-- the joinery from assets/GearRod<Id> (made by tools/studio/gear/rods.luau), hung on those five parts.
local Shared = script.Parent.Parent
local Finish = require(script.Parent.Finish)
local Skins = require(Shared.config.Skins)

local RodModels = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local SEGMENTS = 4

-- colors = main (blank), trim (metal fittings), glow (inlay, gem or lamp); a skin replaces all three.
local STYLES = {
	Wooden = { length = 5.6, colors = { rgb(168, 134, 86), rgb(140, 104, 58), rgb(200, 176, 130) } },
	Coral = { length = 6.1, colors = { rgb(150, 74, 66), rgb(176, 140, 92), rgb(226, 204, 184) } },
	Tidecaller = { length = 6.6, colors = { rgb(52, 84, 122), rgb(176, 184, 192), rgb(96, 170, 206) } },
	Kelpweave = { length = 7.1, colors = { rgb(74, 92, 56), rgb(146, 104, 58), rgb(166, 148, 86) } },
	Trenchlight = { length = 7.6, colors = { rgb(38, 40, 46), rgb(112, 116, 124), rgb(150, 224, 214) } },
	AbyssCrown = { length = 8.1, colors = { rgb(18, 16, 22), rgb(178, 140, 84), rgb(134, 96, 190) } },
}

-- What a skin leaves alone.
local FIXED = {
	cork = rgb(182, 146, 104),
	leather = rgb(86, 56, 38),
	rope = rgb(150, 124, 88),
	rubber = rgb(30, 31, 34),
	line = rgb(206, 208, 196),
	glass = rgb(176, 208, 210),
}

local function part(model: Model, name: string, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Transparency = 1
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Parent = model
	return p
end

local function dress(model: Model, source: Instance, bases: { [number]: BasePart }, colors: any, skin: any)
	for _, item in source:GetChildren() do
		if not item:IsA("BasePart") then
			continue
		end
		local piece = item:Clone()
		local role = piece:GetAttribute("role")
		piece.Color = Finish.shade(colors[role], piece:GetAttribute("shade"))
		piece.Transparency = piece:GetAttribute("transparency") or 0
		piece.Reflectance = piece:GetAttribute("reflectance") or 0
		Finish.apply(piece, role, skin)
		piece.Anchored = false
		piece.CanCollide = false
		piece.CanQuery = false
		piece.CanTouch = false
		piece.CastShadow = false
		piece.Massless = true
		local base = bases[piece:GetAttribute("base") or 0]
		local offset = piece.PivotOffset:Inverse()
		piece.PivotOffset = CFrame.identity
		piece.CFrame = base.CFrame * offset
		piece.Parent = model
		local weld = Instance.new("Weld")
		weld.Part0 = base
		weld.Part1 = piece
		weld.C0 = offset
		weld.Parent = piece
	end
end

function RodModels.build(rodId: string, skinId: string?): Model
	local id = if STYLES[rodId] then rodId else "Wooden"
	local style = STYLES[id]
	local skin = Skins.get("rod", skinId)
	local paint = if skin then skin.colors else style.colors
	local colors: any = table.clone(FIXED)
	colors.main, colors.trim, colors.glow = paint[1], paint[2], paint[3]

	local model = Instance.new("Model")
	model.Name = "Rod"
	model:SetAttribute("Skin", if skin then skin.id else nil)
	local handle = part(model, "Handle", Vector3.new(0.34, 0.34, 1.4))
	model.PrimaryPart = handle

	local segment = (style.length - 0.7) / SEGMENTS
	local bases: { [number]: BasePart } = { [0] = handle }
	for i = 1, SEGMENTS do
		local previous = bases[i - 1]
		local blank = part(model, "Blank" .. i, Vector3.new(0.1, 0.1, segment + 0.04))
		local joint = Instance.new("Weld")
		joint.Name = "Bend"
		joint.C0 = CFrame.new(0, 0, -previous.Size.Z / 2 + (if i == 1 then 0 else 0.02))
		joint.C1 = CFrame.new(0, 0, segment / 2)
		joint.Part0 = previous
		joint.Part1 = blank
		joint.Parent = blank
		blank.CFrame = previous.CFrame * joint.C0 * joint.C1:Inverse()
		bases[i] = blank
	end

	local source = Shared.assets["GearRod" .. id]
	dress(model, source, bases, colors, skin)
	local spot = source:FindFirstChild("Lamp1")
	if spot then
		local point = Instance.new("Attachment")
		point.Name = "Lamp"
		point.Position = spot.Value
		point.Parent = handle
		local light = Instance.new("PointLight")
		light.Color = colors.glow
		light.Range = 9
		light.Brightness = 0.6
		light.Parent = point
	end

	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.Position = Vector3.new(0, 0, -segment / 2)
	tip.Parent = bases[SEGMENTS]
	return model
end

-- amount 0 is straight, 1 is a hard fight. Only welds move, so it is cheap enough for every frame.
function RodModels.bend(model: Model, amount: number)
	for i = 1, SEGMENTS do
		local blank = model:FindFirstChild("Blank" .. i)
		local joint = blank and blank:FindFirstChild("Bend") :: Weld?
		if joint then
			local base = joint.C0.Position
			joint.C0 = CFrame.new(base) * CFrame.Angles(math.rad(-amount * (2 + i * 3)), 0, 0)
		end
	end
end

return RodModels
