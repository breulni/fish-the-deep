-- Drawing tools shared by the fish shapes. Positions and sizes are in unit space (fish length = 1),
-- -Z is the nose, +Y is up. Everything is scaled to look.size here.
local Brush = {}

local function luminance(c: Color3): number
	return c.R * 0.3 + c.G * 0.6 + c.B * 0.1
end

function Brush.new(speciesId: string, look: any)
	local scale = look.size
	local model = Instance.new("Model")
	model.Name = speciesId

	local b = {
		id = speciesId,
		look = look,
		scale = scale,
		model = model,
		main = look.color,
		second = look.color2,
		dark = look.color:Lerp(Color3.new(0, 0, 0), 0.35),
		light = look.color:Lerp(Color3.new(1, 1, 1), 0.45),
		white = Color3.fromRGB(255, 255, 255),
		black = Color3.fromRGB(22, 22, 34),
		-- the brighter of the two species colours, so neon accents never come out muddy
		glow = if luminance(look.color2) >= luminance(look.color) then look.color2 else look.color,
		-- main body ellipsoid and the side mutations decorate
		hullCenter = Vector3.zero,
		hullSize = Vector3.new(0.3, 0.4, 0.7),
		face = "side",
	}

	-- opts: glow (neon when the species glows), neon (always), rot (CFrame angles), t (transparency),
	-- tail (part of the tail), role ("eye", "pupil", "glint"), mat
	local function finish(part: BasePart, color: Color3, opts: any): BasePart
		part.Color = color
		part.Material = opts.mat or Enum.Material.SmoothPlastic
		if opts.neon or (opts.glow and look.glow) then
			part.Material = Enum.Material.Neon
		end
		part.Transparency = opts.t or 0
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Massless = true
		if opts.role then
			part:SetAttribute("Role", opts.role)
		end
		if opts.tail then
			if model:FindFirstChild("Tail") then
				part:SetAttribute("OnTail", true)
			else
				part.Name = "Tail"
			end
		end
		part.Parent = model
		return part
	end

	local function place(pos: Vector3, opts: any): CFrame
		return CFrame.new(pos * scale) * (opts.rot or CFrame.identity)
	end

	-- Ellipsoid; size is a Vector3 or a diameter.
	function b.ball(pos: Vector3, size: any, color: Color3, opts: any?): BasePart
		local o = opts or {}
		local dims = if type(size) == "number" then Vector3.one * size else size
		local part = Instance.new("Part")
		part.Size = dims * scale
		part.CFrame = place(pos, o)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		return finish(part, color, o)
	end

	function b.block(pos: Vector3, size: Vector3, color: Color3, opts: any?): BasePart
		local o = opts or {}
		local part = Instance.new("Part")
		part.Size = size * scale
		part.CFrame = place(pos, o)
		return finish(part, color, o)
	end

	-- Flat round disc whose flat sides look along axis.
	function b.disc(pos: Vector3, diameter: number, thick: number, axis: Vector3, color: Color3, opts: any?)
		local o = opts or {}
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(thick, diameter, diameter) * scale
		local x = axis.Unit
		local helper = if math.abs(x.Y) > 0.9 then Vector3.zAxis else Vector3.yAxis
		local y = helper:Cross(x).Unit
		part.CFrame = CFrame.fromMatrix(pos * scale, x, y, x:Cross(y))
		return finish(part, color, o)
	end

	-- Stick from a to b.
	function b.rod(a: Vector3, c: Vector3, thick: number, color: Color3, opts: any?): BasePart
		local o = opts or {}
		local delta = c - a
		local x = delta.Unit
		local helper = if math.abs(x.Y) > 0.9 then Vector3.zAxis else Vector3.yAxis
		local y = helper:Cross(x).Unit
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(delta.Magnitude, thick, thick) * scale
		part.CFrame = CFrame.fromMatrix((a + c) / 2 * scale, x, y, x:Cross(y))
		return finish(part, color, o)
	end

	local function wedge(cf: CFrame, size: Vector3, color: Color3, o: any)
		if size.Z < 0.012 or size.Y < 0.012 then
			return
		end
		local part = Instance.new("WedgePart")
		part.Size = size * scale
		part.CFrame = cf - cf.Position + cf.Position * scale
		finish(part, color, o)
	end

	-- Flat triangle between three points. To save parts it is one wedge: the corner opposite the longest side
	-- slides until it is square above the nearer end. opts.full draws the exact triangle with two wedges.
	function b.tri(p: Vector3, q: Vector3, r: Vector3, thick: number, color: Color3, opts: any?)
		local o = opts or {}
		local ab, ac, bc = (q - p):Dot(q - p), (r - p):Dot(r - p), (r - q):Dot(r - q)
		if ab > ac and ab > bc then
			p, r = r, p
		elseif ac > bc and ac > ab then
			p, q = q, p
		end
		local right = (r - p):Cross(q - p).Unit
		-- up points from p down to the base line
		local back = (r - q).Unit
		local up = back:Cross(right).Unit
		if (q - p):Dot(up) < 0 then
			up = -up
		end
		local height = math.abs((q - p):Dot(up))
		local first = math.abs((q - p):Dot(back))
		local second = math.abs((r - p):Dot(back))
		local function frame(mid: Vector3, toward: Vector3): CFrame
			-- a wedge's tall face is at its local +Z and its bottom at -Y
			local z = toward.Unit
			local y = -up
			return CFrame.fromMatrix(mid, y:Cross(z), y, z)
		end
		local foot = p + up * (q - p):Dot(up)
		if not o.full then
			-- q is the near end when its piece of the base is the short one
			if first < second then
				p, first, second = q + (p - foot), 0, (r - q).Magnitude
			else
				p, second, first = r + (p - foot), 0, (r - q).Magnitude
			end
			foot = p + up * (q - p):Dot(up)
		end
		local mid1, mid2 = (p + q) / 2, (p + r) / 2
		if first >= 0.012 then
			wedge(frame(mid1, foot - q), Vector3.new(thick, height, first), color, o)
		end
		if second >= 0.012 then
			wedge(frame(mid2, foot - r), Vector3.new(thick, height, second), color, o)
		end
	end

	-- The same triangle on both sides of the fish (x mirrored).
	function b.pair(p: Vector3, q: Vector3, r: Vector3, thick: number, color: Color3, opts: any?)
		local m = Vector3.new(-1, 1, 1)
		b.tri(p, q, r, thick, color, opts)
		b.tri(p * m, q * m, r * m, thick, color, opts)
	end

	-- A big cute eye: white, pupil and glint, looking along dir.
	function b.eye(pos: Vector3, d: number, dir: Vector3, lid: Color3?)
		local look_ = dir.Unit
		b.ball(pos, d, b.white, { role = "eye" })
		local pupil = pos + look_ * d * 0.29
		b.ball(pupil, d * 0.62, b.black, { role = "pupil" })
		local side = Vector3.new(look_.Z, 0, -look_.X).Unit
		b.ball(pupil + look_ * d * 0.27 + Vector3.yAxis * d * 0.13 + side * d * 0.06, d * 0.2, b.white, {
			role = "glint",
		})
		if lid then
			b.ball(
				pos + Vector3.yAxis * d * 0.3 + look_ * d * 0.1,
				Vector3.new(d * 1.08, d * 0.5, d * 1.08),
				lid
			)
		end
	end

	-- Mirrored pair of eyes; pos and dir are given for the +X side.
	function b.eyes(pos: Vector3, d: number, dir: Vector3, lid: Color3?)
		local m = Vector3.new(-1, 1, 1)
		b.eye(pos, d, dir, lid)
		b.eye(pos * m, d, dir * m, lid)
	end

	function b.hull(center: Vector3, size: Vector3, face: string?)
		b.hullCenter, b.hullSize = center, size
		b.face = face or "side"
	end

	-- Point on the +X surface of the hull at height y and length z (unit space).
	function b.side(y: number, z: number, out: number?): Vector3
		local c, s = b.hullCenter, b.hullSize
		local dy, dz = (y - c.Y) / (s.Y / 2), (z - c.Z) / (s.Z / 2)
		local x = math.sqrt(math.max(0.04, 1 - dy * dy - dz * dz)) * s.X / 2
		return Vector3.new(c.X + x + (out or 0), y, z)
	end

	-- Adds an invisible centred root and returns the model.
	function b.finish(): Model
		local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, part in model:GetChildren() do
			local cf, half = (part :: BasePart).CFrame, (part :: BasePart).Size / 2
			local ext = cf.RightVector:Abs() * half.X
				+ cf.UpVector:Abs() * half.Y
				+ cf.LookVector:Abs() * half.Z
			low, high = low:Min(cf.Position - ext), high:Max(cf.Position + ext)
		end
		local root = Instance.new("Part")
		root.Name = "Root"
		root.Size = Vector3.one * 0.05
		root.CFrame = CFrame.new((low + high) / 2)
		finish(root, look.color, { t = 1 })
		model.PrimaryPart = root
		return model
	end

	return b
end

return Brush
