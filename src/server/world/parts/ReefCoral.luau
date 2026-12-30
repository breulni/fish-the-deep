-- Coral shapes for the Coral Reef. Everything is scenery, so lines and boats pass through it.
local WorldKit = require(script.Parent.Parent.WorldKit)

local ReefCoral = {}

ReefCoral.COLORS = {
	pink = Color3.fromRGB(255, 92, 138),
	coral = Color3.fromRGB(255, 118, 92),
	orange = Color3.fromRGB(255, 158, 54),
	yellow = Color3.fromRGB(255, 214, 72),
	purple = Color3.fromRGB(168, 98, 232),
	teal = Color3.fromRGB(36, 201, 186),
	red = Color3.fromRGB(232, 62, 82),
}

local LIST = { "pink", "coral", "orange", "yellow", "purple", "teal", "red" }

function ReefCoral.pick(rng: Random): Color3
	return ReefCoral.COLORS[LIST[rng:NextInteger(1, #LIST)]]
end

local function lighter(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

local function ball(folder, position: Vector3, size: Vector3, color: Color3)
	local part = WorldKit.decor({
		Size = size,
		CFrame = CFrame.new(position),
		Color = color,
		Parent = folder,
	})
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end
ReefCoral.ball = ball

-- A round stick from a to b.
local function rod(folder, a: Vector3, b: Vector3, thickness: number, color: Color3)
	local length = (b - a).Magnitude
	return WorldKit.decor({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(length, thickness, thickness),
		CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0),
		Color = color,
		Parent = folder,
	})
end
ReefCoral.rod = rod

local function disc(folder, position: Vector3, radius: number, height: number, color: Color3, tilt: CFrame?)
	return WorldKit.decor({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, radius * 2, radius * 2),
		CFrame = CFrame.new(position) * (tilt or CFrame.identity) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
		Parent = folder,
	})
end
ReefCoral.disc = disc

-- Antler coral: a trunk with arms that bend upwards and end in pale knobs.
function ReefCoral.branch(folder, rng: Random, base: Vector3, height: number, color: Color3)
	local thick = math.max(height * 0.13, 0.7)
	local fork = base + Vector3.new(0, height * 0.4, 0)
	rod(folder, base, fork, thick * 1.4, color)
	local start = rng:NextNumber(0, 6)
	for index = 1, 2 do
		local angle = start + index * math.pi + rng:NextNumber(-0.5, 0.5)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * height * rng:NextNumber(0.22, 0.34)
		local elbow = fork + out + Vector3.new(0, height * 0.18, 0)
		local tip = elbow + out * 0.3 + Vector3.new(0, height * rng:NextNumber(0.24, 0.42), 0)
		rod(folder, fork, elbow, thick, color)
		rod(folder, elbow, tip, thick * 0.8, color)
		ball(folder, tip, Vector3.one * thick * 1.5, lighter(color, 0.45))
	end
end

-- Table coral: a leaning trunk that carries a wide flat plate, sometimes with a smaller shelf below.
function ReefCoral.table(folder, rng: Random, base: Vector3, height: number, radius: number, color: Color3)
	local top = base + Vector3.new(rng:NextNumber(-3, 3), height, rng:NextNumber(-3, 3))
	local middle = base:Lerp(top, 0.55) + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
	local thick = radius * 0.34
	rod(folder, base, middle, thick * 1.25, color)
	rod(folder, middle, top, thick, color)
	ball(folder, middle, Vector3.one * thick * 1.2, color)
	ball(folder, top - Vector3.new(0, radius * 0.16, 0), Vector3.new(radius, radius * 0.45, radius), color)
	disc(folder, top, radius, 1.6, color)
	disc(folder, top + Vector3.new(0, 1.2, 0), radius * 0.78, 1, lighter(color, 0.15))
	disc(folder, top + Vector3.new(0, 1.8, 0), radius * 0.4, 0.8, color:Lerp(Color3.new(0, 0, 0), 0.12))
	for index = 1, 4 do
		local angle = index * math.pi / 2 + 0.6
		local at = top + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius * 0.92
		local size = radius * rng:NextNumber(0.18, 0.3)
		ball(folder, at + Vector3.new(0, 1.2, 0), Vector3.new(size, size * 0.6, size), lighter(color, 0.45))
	end
	if height > 14 then
		local angle = rng:NextNumber(0, 6)
		local at = base:Lerp(top, 0.55)
		local shelf = at + Vector3.new(math.cos(angle), 0.1, math.sin(angle)) * radius * 0.65
		rod(folder, at, shelf, thick * 0.5, color)
		disc(folder, shelf, radius * 0.45, 1.2, lighter(color, 0.12))
	end
end

-- A huge arch between two points on the seabed, high enough in the middle to sail under.
function ReefCoral.arch(
	folder,
	rng: Random,
	from: Vector3,
	to: Vector3,
	apex: number,
	thick: number,
	color: Color3
)
	local steps = 11
	local function point(t: number): Vector3
		local flat = from:Lerp(to, t)
		local rise = 1 - (2 * t - 1) ^ 4
		return Vector3.new(flat.X, from.Y + (apex - from.Y) * rise, flat.Z)
	end
	local side = (to - from).Unit:Cross(Vector3.yAxis)
	for index = 1, steps do
		local a, b = point((index - 1) / steps), point(index / steps)
		local width = thick * (1 + 0.55 * math.abs(2 * (index - 0.5) / steps - 1))
		local shade = if index % 2 == 0 then color else lighter(color, 0.1)
		rod(folder, a, b, width, shade)
		ball(folder, b, Vector3.one * width * 1.08, shade)
		if index >= 2 and index <= steps - 1 then
			local sign = if index % 2 == 0 then 1 else -1
			local root = b + side * sign * width * 0.3
			if b.Y > 8 and index % 3 == 0 then
				ReefCoral.branch(folder, rng, root, thick * rng:NextNumber(1.5, 2.1), ReefCoral.pick(rng))
			end
			local bump = width * rng:NextNumber(0.5, 0.75)
			ball(folder, a - side * sign * width * 0.4, Vector3.one * bump, lighter(color, 0.3))
		end
	end
end

-- Flat sea fan standing upright.
function ReefCoral.fan(folder, rng: Random, base: Vector3, size: number, color: Color3)
	local turn = CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
	local center = base + Vector3.new(0, size * 0.55, 0)
	local leaf = ball(folder, center, Vector3.one, color)
	leaf.Size = Vector3.new(size, size * 0.85, 0.6)
	leaf.CFrame = CFrame.new(center) * turn
	rod(folder, base, center, size * 0.08, lighter(color, 0.35))
end

-- Bundle of open tubes.
function ReefCoral.tubes(folder, rng: Random, base: Vector3, height: number, color: Color3)
	for index = 1, 3 do
		local offset = Vector3.new(math.cos(index * 2.1), 0, math.sin(index * 2.1)) * height * 0.22
		local top = base + offset * 1.5 + Vector3.new(0, height * rng:NextNumber(0.5, 1), 0)
		rod(folder, base + offset, top, height * 0.22, color)
		disc(folder, top, height * 0.14, 0.4, lighter(color, 0.5))
	end
end

-- Water hides most of what lies under it on low graphics, so shallow reefs also paint their colours on top.
function ReefCoral.glimpse(folder, rng: Random, center: Vector3, radius: number)
	local flat = Vector3.new(center.X, 0.3, center.Z)
	for index = 1, 3 do
		local angle = index * 2.1 + rng:NextNumber(-0.6, 0.6)
		local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius * 0.8
		local part = disc(
			folder,
			flat + offset + Vector3.new(0, index * 0.02, 0),
			radius * rng:NextNumber(0.35, 0.65),
			0.05,
			ReefCoral.pick(rng)
		)
		part.Transparency = 0.6
		part.CastShadow = false
	end
end

-- A patch of mixed small coral around a point; used on the shallow reef mounds.
function ReefCoral.patch(folder, rng: Random, center: Vector3, radius: number, maxHeight: number)
	local color = ReefCoral.pick(rng)
	ball(folder, center, Vector3.new(radius * 1.3, radius * 0.6, radius * 1.3), color)
	for index = 1, 2 do
		local angle = index * math.pi + rng:NextNumber(-0.8, 0.8)
		local at = center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius * 0.75
		local kind = rng:NextInteger(1, 4)
		local other = ReefCoral.pick(rng)
		local height = maxHeight * rng:NextNumber(0.7, 1)
		if kind == 1 then
			ReefCoral.branch(folder, rng, at, height, other)
		elseif kind == 2 then
			ReefCoral.fan(folder, rng, at, height, other)
		elseif kind == 3 then
			ReefCoral.tubes(folder, rng, at, height, other)
		else
			disc(folder, at + Vector3.new(0, height * 0.6, 0), radius * 0.45, 0.8, other)
			rod(folder, at, at + Vector3.new(0, height * 0.6, 0), 1.2, other)
		end
	end
end

return ReefCoral
