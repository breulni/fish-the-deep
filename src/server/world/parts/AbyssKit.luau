-- The signature pieces of the Crystal Abyss: quartz and amethyst from the mesh library, light shafts, dust and masonry.
local WorldKit = require(script.Parent.Parent.WorldKit)

local AbyssKit = {}

local rgb = Color3.fromRGB

AbyssKit.GRANITE = rgb(74, 70, 84)
AbyssKit.BRASS = rgb(142, 108, 62)
AbyssKit.FLAME = rgb(255, 190, 120)

-- glass is the clear outside, heart the coloured mineral that shows through it.
AbyssKit.TONES = {
	amethyst = { glass = rgb(176, 158, 206), heart = rgb(66, 32, 120), light = rgb(150, 110, 235) },
	indigo = { glass = rgb(150, 162, 206), heart = rgb(32, 38, 112), light = rgb(110, 130, 235) },
	quartz = { glass = rgb(196, 206, 220), heart = rgb(96, 108, 138), light = rgb(176, 200, 240) },
	smoke = { glass = rgb(126, 112, 140), heart = rgb(34, 24, 50), light = rgb(140, 120, 190) },
}

local function library(name: string): any
	return script.Parent.Parent.Parent.assets.Abyss[name]
end

local function clone(folder, name: string, base: CFrame, scale: Vector3): any
	local source = library(name)
	local part = source:Clone()
	part.Size = source.Size * scale
	part.CFrame = base * CFrame.new(source.Position * scale) * source.CFrame.Rotation
	part.Parent = folder
	return part
end

-- name: Point, Double, Grand, Spray, Low or Druse. base is the foot, its UpVector the growing direction.
-- options: scale, stretch (length only), tone, clear (0..1 transparency), hollow (no coloured heart), decor, glow.
function AbyssKit.crystal(folder, name: string, base: CFrame, options: any): any
	local tone = AbyssKit.TONES[options.tone or "amethyst"]
	local wide = options.scale or 1
	local scale = Vector3.new(wide, wide * (options.stretch or 1), wide)
	local shell = clone(folder, "Abys" .. name, base, scale)
	shell.Color = tone.glass
	shell.Transparency = options.clear or 0.42
	if options.decor then
		shell.CanCollide = false
		shell.CanQuery = false
	end
	if shell.Size.Magnitude < 14 then
		shell.CastShadow = false
	end
	if not options.hollow then
		local heart = clone(folder, "Abys" .. name .. "Core", base, scale)
		heart.Color = tone.heart
		if options.glow then
			heart.Material = Enum.Material.Neon
			heart.Color = tone.heart:Lerp(tone.light, options.glow)
		end
	end
	return shell
end

-- An invisible point that can hold lights, beams and emitters.
function AbyssKit.point(folder, at: CFrame, size: Vector3?): any
	return WorldKit.decor({
		CFrame = at,
		Size = size or Vector3.one * 0.5,
		Transparency = 1,
		CastShadow = false,
		Parent = folder,
	})
end

function AbyssKit.lightAt(folder, at: Vector3, color: Color3, range: number, brightness: number, shadows: boolean?)
	local light = WorldKit.light(AbyssKit.point(folder, CFrame.new(at)), color, range, brightness)
	light.Shadows = shadows == true
	return light
end

local function attachment(parent: BasePart, at: CFrame): Attachment
	local item = Instance.new("Attachment")
	item.CFrame = at
	item.Parent = parent
	return item
end

-- A soft ribbon of light that fades at both ends. frame says which way its flat side looks unless it turns to the camera.
function AbyssKit.ribbon(holder: BasePart, from: CFrame, to: CFrame, options: any): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = attachment(holder, from)
	beam.Attachment1 = attachment(holder, to)
	beam.Width0 = options.width
	beam.Width1 = options.width1 or options.width
	beam.FaceCamera = options.faceCamera == true
	beam.Segments = options.segments or 1
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Brightness = options.brightness or 1
	beam.Color = options.colors
	beam.Transparency = options.fade
	beam.Parent = holder
	return beam
end

-- Light falling through a crack in the roof: a few overlapping shafts, wider towards the water.
function AbyssKit.shaft(folder, top: Vector3, bottom: Vector3, width: number, color: Color3, strength: number)
	local holder = AbyssKit.point(folder, CFrame.new(top))
	for index, part in { { 0.35, 1 }, { 0.7, 0.7 }, { 1, 0.5 } } do
		local shift = Vector3.new((index - 2) * width * 0.16, 0, (index - 2) * width * 0.1)
		local dim = 1 - strength * part[2]
		AbyssKit.ribbon(holder, CFrame.new(shift * 0.3), CFrame.new(bottom - top + shift), {
			width = width * part[1] * 0.4,
			width1 = width * part[1] * 1.3,
			faceCamera = true,
			colors = ColorSequence.new(color),
			fade = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.12, dim),
				NumberSequenceKeypoint.new(0.6, 1 - (1 - dim) * 0.6),
				NumberSequenceKeypoint.new(1, 1),
			}),
		})
	end
end

-- Slow motes in the air; one emitter fills a whole hall.
function AbyssKit.dust(folder, at: CFrame, size: Vector3, color: Color3, rate: number)
	local dust = Instance.new("ParticleEmitter")
	dust.Color = ColorSequence.new(color)
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.2, 0.22),
		NumberSequenceKeypoint.new(0.8, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	dust.Transparency = NumberSequence.new(0.35)
	dust.LightEmission = 0.8
	dust.LightInfluence = 0
	dust.Lifetime = NumberRange.new(10, 18)
	dust.Speed = NumberRange.new(0.2, 0.9)
	dust.SpreadAngle = Vector2.new(180, 180)
	dust.Acceleration = Vector3.new(0, -0.03, 0)
	dust.Rate = rate
	dust.Shape = Enum.ParticleEmitterShape.Box
	dust.Parent = AbyssKit.point(folder, at, size)
end

local function stone(folder, cframe: CFrame, size: Vector3, color: Color3, material: Enum.Material?): any
	return WorldKit.part({
		CFrame = cframe,
		Size = size,
		Color = color,
		Material = material or Enum.Material.Slate,
		Parent = folder,
	})
end
AbyssKit.stone = stone

function AbyssKit.brass(folder, cframe: CFrame, size: Vector3, solid: boolean?): any
	local part = stone(folder, cframe, size, AbyssKit.BRASS, Enum.Material.Metal)
	part.Reflectance = 0.08
	part.CanCollide = solid == true
	part.CanQuery = solid == true
	return part
end

-- Paved terrace on a rough foundation. cframe is the centre of the walking surface.
function AbyssKit.terrace(folder, cframe: CFrame, width: number, depth: number, random: Random)
	local granite = AbyssKit.GRANITE
	stone(folder, cframe * CFrame.new(0, -1.9, 0), Vector3.new(width - 0.6, 3.2, depth - 0.6), granite:Lerp(rgb(20, 18, 30), 0.45))
	local rows = math.round((depth - 5) / 7)
	local rowDepth = (depth - 5) / rows
	for row = 1, rows do
		local z = -depth / 2 + 2.5 + (row - 0.5) * rowDepth
		local edge = -width / 2 + 2.5
		while edge < width / 2 - 2.6 do
			local left = width / 2 - 2.5 - edge
			local long = random:NextNumber(8, 13)
			if left - long < 6 then
				long = if left > 15 then left / 2 else left
			end
			stone(
				folder,
				cframe * CFrame.new(edge + long / 2, -0.35 + random:NextNumber(-0.05, 0.03), z),
				Vector3.new(long - 0.16, 0.7, rowDepth - 0.16),
				granite:Lerp(rgb(104, 96, 112), random:NextNumber(0, 0.55))
			)
			edge += long
		end
	end
	-- coping stones with a worn brass inlay
	for _, side in { -1, 1 } do
		local rim = granite:Lerp(rgb(112, 104, 120), 0.35)
		stone(folder, cframe * CFrame.new(side * (width / 2 - 1.15), -0.5, 0), Vector3.new(2.5, 1.2, depth), rim)
		stone(folder, cframe * CFrame.new(0, -0.5, side * (depth / 2 - 1.15)), Vector3.new(width - 5, 1.2, 2.5), rim)
		AbyssKit.brass(folder, cframe * CFrame.new(side * (width / 2 - 2.5), 0.02, 0), Vector3.new(0.35, 0.2, depth - 5))
		AbyssKit.brass(folder, cframe * CFrame.new(0, 0.02, side * (depth / 2 - 2.5)), Vector3.new(width - 5, 0.2, 0.35))
	end
end

-- Broad steps from the terrace down into the water. top is the middle of the upper edge, looking away from it.
function AbyssKit.steps(folder, top: CFrame, width: number)
	for index = 0, 6 do
		stone(
			folder,
			top * CFrame.new(0, -index - 1.6, -index * 1.7 - 0.9),
			Vector3.new(width, 1.2, 2.1),
			AbyssKit.GRANITE:Lerp(rgb(30, 28, 42), index / 9)
		)
	end
	for _, side in { -1, 1 } do
		local cheek = CFrame.new(side * (width / 2 + 0.7), -4.2, -6) * CFrame.Angles(-math.atan(1 / 1.7), 0, 0)
		stone(folder, top * cheek, Vector3.new(1.4, 2.4, 14), AbyssKit.GRANITE)
	end
end

return AbyssKit
