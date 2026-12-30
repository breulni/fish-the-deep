-- Joinery for boats and rods: collects many small pieces per group and joins every group into one union, so a
-- detailed hull costs about twenty parts in the game. Works in Edit mode only; see build.luau.
local Kit = {}
Kit.__index = Kit

-- Far from every zone; pieces have to be in the world while they are joined.
local ORIGIN = CFrame.new(-2000, 400, 0)

function Kit.new(name: string)
	local yard = Instance.new("Folder")
	yard.Name = "GearYard"
	yard.Parent = workspace
	return setmetatable(
		{ name = name, yard = yard, groups = {}, order = {}, lamps = {}, base = 0, scale = 1 },
		Kit
	)
end

-- kit.fine rounds thin bars too; kit.scale joins small things enlarged, because joining is not exact below 0.01 stud.
-- Rods: pieces from here on belong to segment `base` of the blank (0 is the handle) and end up in their own parts.
function Kit:on(base: number)
	self.base = base
end

-- look = { role = "main" | "trim" | "deck" | ..., material =, shade = -1..1, color =, smooth = degrees }
function Kit:group(name: string, look: any)
	if not self.groups[name] then
		self.groups[name] = { look = look, parts = {} }
		table.insert(self.order, name)
	end
	return name
end

function Kit:piece(group: string, class: string, size: Vector3, at: CFrame, shape: Enum.PartType?): BasePart
	if self.base > 0 then
		local own = `{self.base}{group}`
		if not self.groups[own] then
			self:group(own, table.clone(self.groups[group].look))
			self.groups[own].look.base = self.base
		end
		group = own
	end
	local part = Instance.new(class) :: any
	if shape then
		part.Shape = shape
	end
	part.Anchored = true
	part.Size = size * self.scale
	part.CFrame = ORIGIN * (at.Rotation + at.Position * self.scale)
	part.Material = self.groups[group].look.material
	part.Parent = self.yard
	table.insert(self.groups[group].parts, part)
	return part
end

function Kit:box(group: string, size: Vector3, at: CFrame)
	return self:piece(group, "Part", size, at)
end

-- Where light comes from: BoatModels hangs a PointLight there.
function Kit:lamp(at: Vector3)
	table.insert(self.lamps, at)
end

function Kit:ball(group: string, diameter: number, at: Vector3)
	return self:piece(group, "Part", Vector3.one * diameter, CFrame.new(at), Enum.PartType.Ball)
end

local function towards(from: Vector3, to: Vector3): CFrame
	local steep = math.abs((to - from).Unit.Y) > 0.95
	return CFrame.lookAt((from + to) / 2, to, if steep then Vector3.xAxis else Vector3.yAxis)
end

-- Thin ropes and bars become four-sided: a round one costs ten times as many triangles and nobody sees it.
function Kit:rod(group: string, from: Vector3, to: Vector3, diameter: number)
	if diameter <= (if self.fine then 0.03 else 0.13) and (to - from).Magnitude > diameter then
		local side = diameter * 0.85
		local size = Vector3.new(side, side, (to - from).Magnitude)
		return self:box(group, size, towards(from, to) * CFrame.Angles(0, 0, math.pi / 4))
	end
	local coarse = self.groups[group].look.coarse
	if diameter < (if self.fine and not coarse then 0.2 else 0.7) then
		-- Three or four crossed bars make a six- or eight-sided one: a third of the triangles of a cylinder.
		local bars = if diameter < 0.3 and not coarse then 3 else 4
		local wide = diameter * 1.02
		local flat = Vector3.new(wide * math.tan(math.pi / bars / 2), wide, (to - from).Magnitude)
		for i = 1, bars do
			self:box(group, flat, towards(from, to) * CFrame.Angles(0, 0, i * math.pi / bars))
		end
		return
	end
	local size = Vector3.new((to - from).Magnitude, diameter, diameter)
	local at = towards(from, to) * CFrame.Angles(0, math.pi / 2, 0)
	return self:piece(group, "Part", size, at, Enum.PartType.Cylinder)
end

function Kit:beam(group: string, from: Vector3, to: Vector3, width: number, height: number)
	return self:box(group, Vector3.new(width, height, (to - from).Magnitude), towards(from, to))
end

-- A bent beam or rope through points; a little longer per piece so the corners close.
function Kit:sweep(group: string, points: { Vector3 }, width: number, height: number?)
	for i = 1, #points - 1 do
		local step = points[i + 1] - points[i]
		if step.Magnitude > 0.02 then
			local more = step.Unit * width * 0.12
			if height then
				self:beam(group, points[i] - more, points[i + 1] + more, width, height)
			else
				self:rod(group, points[i] - more, points[i + 1] + more, width)
			end
		end
	end
end

-- A turned shape along an axis: profile = { { distance, diameter }, ... } from `base` along its -Z.
function Kit:lathe(group: string, base: CFrame, profile: { { number } }, steps: number?)
	local n = steps or 3
	for i = 1, #profile - 1 do
		local a, b = profile[i], profile[i + 1]
		local count = if math.abs(a[2] - b[2]) < 0.004 then 1 else n
		for k = 1, count do
			local z0, z1 = a[1] + (b[1] - a[1]) * (k - 1) / count, a[1] + (b[1] - a[1]) * k / count
			local d = a[2] + (b[2] - a[2]) * (k - 0.5) / count
			if z1 - z0 > 0.001 then
				self:rod(
					group,
					(base * CFrame.new(0, 0, -z0)).Position,
					(base * CFrame.new(0, 0, -z1 - 0.002)).Position,
					d
				)
			end
		end
	end
end

-- A plate in the shape of a triangle. a, b, c lie on the outer face; the thickness goes along `inward`.
function Kit:tri(group: string, a: Vector3, b: Vector3, c: Vector3, thick: number, inward: Vector3)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local cross = ac:Cross(ab)
	if cross.Magnitude < 0.003 then
		return
	end
	local right = cross.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local shift = right * (if right:Dot(inward) > 0 then thick / 2 else -thick / 2)
	local l1, l2 = math.abs(ab:Dot(back)), math.abs(ac:Dot(back))
	if l1 > 0.004 then
		self:piece(
			group,
			"WedgePart",
			Vector3.new(thick, height, l1),
			CFrame.fromMatrix((a + b) / 2 + shift, right, up, back)
		)
	end
	if l2 > 0.004 then
		self:piece(
			group,
			"WedgePart",
			Vector3.new(thick, height, l2),
			CFrame.fromMatrix((a + c) / 2 + shift, -right, up, -back)
		)
	end
end

function Kit:quad(
	group: string,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	thick: number,
	inward: Vector3
)
	self:tri(group, a, b, c, thick, inward)
	self:tri(group, a, c, d, thick, inward)
end

local function join(parts: { BasePart }, angle: number): { BasePart }
	if #parts == 1 then
		return { parts[1]:Clone() }
	end
	local rest = table.move(parts, 2, #parts, 1, {})
	local ok, union = pcall(function()
		return (parts[1] :: any):UnionAsync(rest, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
	end)
	if ok and union then
		union.SmoothingAngle = angle
		union.UsePartColor = true
		return { union }
	end
	-- Too much for one union: two halves.
	local half = #parts // 2
	local out = join(table.move(parts, 1, half, 1, {}), angle)
	table.move(join(table.move(parts, half + 1, #parts, 1, {}), angle), 1, 100, #out + 1, out)
	return out
end

-- Returns a Model of joined parts. Every part has its pivot in the origin of the boat, plus Role and Shade.
function Kit:finish(): (Model, string)
	local model = Instance.new("Model")
	model.Name = self.name
	local report = {}
	for _, name in self.order do
		local group = self.groups[name]
		local pieces = #group.parts
		if pieces == 0 then
			continue
		end
		local joined = join(group.parts, group.look.smooth or 50)
		local triangles = 0
		for _, part in joined :: { any } do
			part.Name = name
			part.Material = group.look.material
			part.Color = group.look.color or Color3.new(1, 1, 1)
			part.Anchored = true
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			local pivot = part.CFrame:ToObjectSpace(ORIGIN)
			part.Size /= self.scale
			part.PivotOffset = pivot.Rotation + pivot.Position / self.scale
			for _, key in { "role", "shade", "transparency", "reflectance", "base" } do
				if group.look[key] ~= nil then
					part:SetAttribute(key, group.look[key])
				end
			end
			part.Parent = model
			triangles += if part:IsA("PartOperation") then part.TriangleCount else 12
		end
		table.insert(report, `{name}: {pieces} -> {#joined}, {triangles} tri`)
		task.wait()
	end
	for index, at in self.lamps do
		local lamp = Instance.new("Vector3Value")
		lamp.Name = "Lamp" .. index
		lamp.Value = at
		lamp.Parent = model
	end
	self.yard:Destroy()
	return model, table.concat(report, "\n")
end

return Kit
