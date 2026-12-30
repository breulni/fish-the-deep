-- Low poly rods built from parts. The Handle is the PrimaryPart and the rod points along its -Z, so a grip
-- only has to place the handle. The blank is a chain of welds, which lets the view bend it.
local Shared = script.Parent.Parent
local Skins = require(Shared.config.Skins)

local RodModels = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local SEGMENTS = 4
local WHITE = rgb(245, 245, 240)

-- colors = main (blank), trim (grip and fittings), glow (accents); a skin replaces all three.
local STYLES = {
	Wooden = {
		length = 5.6,
		thick = 0.22,
		colors = { rgb(176, 124, 72), rgb(105, 68, 42), rgb(232, 196, 130) },
	},
	Coral = {
		length = 6.1,
		thick = 0.22,
		colors = { rgb(255, 112, 112), rgb(255, 236, 220), rgb(72, 220, 210) },
	},
	Tidecaller = {
		length = 6.6,
		thick = 0.27,
		colors = { rgb(40, 122, 220), rgb(222, 236, 250), rgb(90, 232, 255) },
	},
	Kelpweave = {
		length = 7.1,
		thick = 0.24,
		colors = { rgb(62, 120, 62), rgb(130, 190, 76), rgb(255, 190, 70) },
	},
	Trenchlight = {
		length = 7.6,
		thick = 0.25,
		colors = { rgb(30, 36, 72), rgb(86, 100, 170), rgb(60, 240, 220) },
	},
	AbyssCrown = {
		length = 8.1,
		thick = 0.27,
		colors = { rgb(58, 28, 98), rgb(255, 196, 64), rgb(200, 110, 255) },
	},
}

local function part(model: Model, name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.Parent = model
	return p
end

-- Puts child at offset from base and keeps it there.
local function attach(base: BasePart, child: BasePart, offset: CFrame)
	child.CFrame = base.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Part0 = base
	weld.Part1 = child
	weld.C0 = offset
	weld.Parent = child
end

local function block(model, base, name, size, offset, color, material): Part
	local p = part(model, name, size, color, material)
	attach(base, p, offset)
	return p
end

local function ball(model, base, name, diameter, offset, color, material): Part
	local p = part(model, name, Vector3.one * diameter, color, material)
	p.Shape = Enum.PartType.Ball
	attach(base, p, offset)
	return p
end

-- A disc or rod piece whose round axis lies along `offset`'s RightVector (the X axis of a Roblox cylinder).
local function cylinder(model, base, name, length, diameter, offset, color, material): Part
	local p = part(model, name, Vector3.new(length, diameter, diameter), color, material)
	p.Shape = Enum.PartType.Cylinder
	attach(base, p, offset)
	return p
end

local ALONG = CFrame.Angles(0, math.rad(90), 0) -- turns a cylinder so it runs along the rod

local function reel(model, handle, diameter, color, hub, material)
	cylinder(
		model,
		handle,
		"ReelFoot",
		0.35,
		0.14,
		CFrame.new(0, -0.2, -0.35) * CFrame.Angles(0, 0, math.pi / 2),
		hub
	)
	cylinder(
		model,
		handle,
		"Reel",
		0.26,
		diameter,
		CFrame.new(0, -0.2 - diameter / 2, -0.35),
		color,
		material
	)
	cylinder(model, handle, "ReelHub", 0.34, diameter * 0.4, CFrame.new(0, -0.2 - diameter / 2, -0.35), hub)
	ball(model, handle, "Knob", 0.17, CFrame.new(0.3, -0.2 - diameter / 2, -0.35), hub)
end

local details = {}

function details.Wooden(model, handle, blanks, c)
	reel(model, handle, 0.5, c[2], c[3], Enum.Material.Wood)
	for _, blank in blanks do
		blank.Material = Enum.Material.Wood
	end
	handle.Material = Enum.Material.Wood
	for i = 1, 3 do
		cylinder(model, handle, "Cork", 0.14, 0.42, CFrame.new(0, 0, 0.55 - i * 0.32) * ALONG, c[3])
	end
	-- A knot where a twig once grew.
	ball(model, blanks[2], "Knot", 0.24, CFrame.new(0.03, 0.05, 0), c[2], Enum.Material.Wood)
end

function details.Coral(model, handle, blanks, c)
	reel(model, handle, 0.58, c[3], c[2])
	ball(model, handle, "Butt", 0.46, CFrame.new(0, 0, 0.78), c[1])
	for i = 1, 3 do
		cylinder(model, handle, "Wrap", 0.12, 0.42, CFrame.new(0, 0, 0.45 - i * 0.3) * ALONG, c[1])
	end
	local base = blanks[1]
	for index, spec in { { 0.3, 35 }, { -0.15, -40 } } do
		local z, angle = spec[1], math.rad(spec[2])
		local stem = block(
			model,
			base,
			"Branch" .. index,
			Vector3.new(0.17, 0.8, 0.17),
			CFrame.new(0, 0, z) * CFrame.Angles(0, 0, angle) * CFrame.new(0, 0.45, 0),
			c[1]
		)
		ball(model, stem, "Bud", 0.34, CFrame.new(0, 0.42, 0), c[1])
		ball(model, stem, "Twig", 0.22, CFrame.new(0.2, 0.08, 0), c[3], Enum.Material.Neon)
	end
end

function details.Tidecaller(model, handle, blanks, c)
	reel(model, handle, 0.66, c[2], c[1], Enum.Material.Metal)
	ball(model, handle, "Pearl", 0.5, CFrame.new(0, 0, 0.8), c[3], Enum.Material.Neon)
	cylinder(model, handle, "PearlCup", 0.16, 0.5, CFrame.new(0, 0, 0.66) * ALONG, c[2], Enum.Material.Metal)
	cylinder(model, handle, "Collar", 0.16, 0.48, CFrame.new(0, 0, -0.68) * ALONG, c[2], Enum.Material.Metal)
	-- Wave crest: three fins that rise and curl.
	for i = 0, 2 do
		local fin = Instance.new("WedgePart")
		fin.Name = "Crest"
		fin.Size = Vector3.new(0.14, 0.95 - i * 0.2, 0.6)
		fin.Color = if i == 0 then c[3] else c[2]
		fin.CanCollide = false
		fin.CanQuery = false
		fin.CanTouch = false
		fin.CastShadow = false
		fin.Massless = true
		fin.Parent = model
		attach(blanks[1], fin, CFrame.new(0, 0.5 - i * 0.09, 0.45 - i * 0.55))
	end
	for i = 2, SEGMENTS do
		cylinder(model, blanks[i], "Ring", 0.1, 0.36 - i * 0.03, ALONG, c[2], Enum.Material.Metal)
	end
end

function details.Kelpweave(model, handle, blanks, c)
	reel(model, handle, 0.68, c[2], c[1])
	ball(model, handle, "Bulb", 0.55, CFrame.new(0, 0, 0.82), c[3], Enum.Material.Neon)
	for i = 1, 4 do
		cylinder(
			model,
			handle,
			"Vine",
			0.11,
			0.45,
			CFrame.new(0, 0, 0.55 - i * 0.26) * CFrame.Angles(0, math.rad(18), 0) * ALONG,
			c[2]
		)
	end
	-- Leaves spiral up the blank.
	for i, blank in blanks do
		for j = 0, 1 do
			local angle = math.rad(i * 110 + j * 180)
			local leaf = block(
				model,
				blank,
				"Leaf",
				Vector3.new(0.07, 0.85 - i * 0.09, 0.4),
				CFrame.new(0, 0, 0.3 - j * 0.6)
					* CFrame.Angles(0, 0, angle)
					* CFrame.new(0, 0.42, 0)
					* CFrame.Angles(math.rad(-35), 0, 0),
				c[2]
			)
			if j == 0 and i % 2 == 1 then
				ball(model, leaf, "Seed", 0.24, CFrame.new(0, 0.42, 0), c[3], Enum.Material.Neon)
			end
		end
	end
end

function details.Trenchlight(model, handle, blanks, c)
	reel(model, handle, 0.72, c[1], c[3], Enum.Material.Metal)
	ball(model, handle, "Butt", 0.5, CFrame.new(0, 0, 0.8), c[2], Enum.Material.Metal)
	cylinder(model, handle, "ReelRing", 0.1, 0.84, CFrame.new(0, -0.56, -0.35), c[3], Enum.Material.Neon)
	for i = 1, SEGMENTS do
		cylinder(model, blanks[i], "Band", 0.18, 0.4 - i * 0.04, ALONG, c[3], Enum.Material.Neon)
	end
	for _, side in { -1, 1 } do
		block(
			model,
			handle,
			"Fin",
			Vector3.new(0.08, 0.3, 0.9),
			CFrame.new(side * 0.24, 0, -0.45) * CFrame.Angles(0, side * math.rad(14), 0),
			c[2],
			Enum.Material.Metal
		)
	end
	-- The lantern of a deep sea hunter, hanging just behind the tip.
	local stalk = block(
		model,
		blanks[SEGMENTS],
		"Stalk",
		Vector3.new(0.07, 0.65, 0.07),
		CFrame.new(0, 0.32, -0.1) * CFrame.Angles(math.rad(-25), 0, 0),
		c[2]
	)
	local lamp = ball(model, stalk, "Lantern", 0.42, CFrame.new(0, 0.4, 0), c[3], Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Color = c[3]
	light.Range = 10
	light.Brightness = 1.2
	light.Parent = lamp
end

function details.AbyssCrown(model, handle, blanks, c)
	reel(model, handle, 0.8, c[2], c[1], Enum.Material.Metal)
	ball(model, handle, "Core", 0.55, CFrame.new(0, 0, 0.85), c[3], Enum.Material.Neon)
	cylinder(model, handle, "Guard", 0.18, 0.66, CFrame.new(0, 0, -0.66) * ALONG, c[2], Enum.Material.Metal)
	-- The crown: five points around the foot of the blank.
	for i = 0, 4 do
		local turn = CFrame.Angles(0, 0, math.rad(i * 72))
		local spike = block(
			model,
			handle,
			"Spike",
			Vector3.new(0.17, 0.17, 1),
			CFrame.new(0, 0, -0.95) * turn * CFrame.new(0, 0.52, 0) * CFrame.Angles(math.rad(26), 0, 0),
			c[2],
			Enum.Material.Metal
		)
		ball(model, spike, "Jewel", 0.3, CFrame.new(0, 0, -0.56), c[3], Enum.Material.Neon)
	end
	for i = 1, SEGMENTS do
		cylinder(
			model,
			blanks[i],
			"Band",
			0.14,
			0.44 - i * 0.045,
			CFrame.new(0, 0, 0.4) * ALONG,
			c[2],
			Enum.Material.Metal
		)
	end
	for i = 2, SEGMENTS do
		block(
			model,
			blanks[i],
			"Shard",
			Vector3.new(0.28, 0.28, 0.6),
			CFrame.new(0, 0.55 - i * 0.05, 0) * CFrame.Angles(0, 0, math.rad(45)),
			c[3],
			Enum.Material.Neon
		)
	end
	local light = Instance.new("PointLight")
	light.Color = c[3]
	light.Range = 12
	light.Brightness = 1.4
	light.Parent = handle
end

function RodModels.build(rodId: string, skinId: string?): Model
	local style = STYLES[rodId] or STYLES.Wooden
	local skin = if skinId then Skins.defs[skinId] else nil
	local colors = if skin and skin.kind == "rod" then skin.colors else style.colors

	local model = Instance.new("Model")
	model.Name = "Rod"
	local handle = part(model, "Handle", Vector3.new(0.34, 0.34, 1.4), colors[2])
	model.PrimaryPart = handle

	local segment = (style.length - 0.7) / SEGMENTS
	local blanks = {}
	local previous: BasePart = handle
	for i = 1, SEGMENTS do
		local thick = style.thick * (1 - (i - 1) * 0.17)
		local color = if i == SEGMENTS then colors[1]:Lerp(WHITE, 0.25) else colors[1]
		local blank = part(model, "Blank" .. i, Vector3.new(thick, thick, segment + 0.04), color)
		local joint = Instance.new("Weld")
		joint.Name = "Bend"
		joint.C0 = CFrame.new(0, 0, -previous.Size.Z / 2 + (if i == 1 then 0 else 0.02))
		joint.C1 = CFrame.new(0, 0, segment / 2)
		joint.Part0 = previous
		joint.Part1 = blank
		joint.Parent = blank
		blank.CFrame = previous.CFrame * joint.C0 * joint.C1:Inverse()
		blanks[i] = blank
		previous = blank
	end

	local build = details[rodId] or details.Wooden
	build(model, handle, blanks, colors)

	ball(model, previous, "Eye", 0.16, CFrame.new(0, 0, -segment / 2), colors[3], Enum.Material.Neon)
	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.Position = Vector3.new(0, 0, -segment / 2)
	tip.Parent = previous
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
