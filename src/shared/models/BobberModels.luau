-- The float at the end of the line. Built from simple shapes, anchored; whoever uses it moves it with PivotTo.
-- The pivot is on the water line. Every piece has a role, so skins and moving colours work as on rods and boats.
local Shared = script.Parent.Parent
local Finish = require(script.Parent.Finish)
local Skins = require(Shared.config.Skins)

local BobberModels = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- What a skin leaves alone.
local FIXED = {
	dark = rgb(24, 24, 28),
	cork = rgb(178, 138, 94),
	glass = rgb(176, 214, 206),
	paper = rgb(232, 216, 176),
	rope = rgb(150, 124, 88),
}
local OWN = { rgb(245, 245, 240), rgb(240, 70, 70), rgb(255, 255, 255) }

type Piece = {
	form: string, -- "ball", "egg", "box", "can" (standing cylinder) or "wedge"
	role: string,
	size: Vector3,
	at: CFrame,
	material: string?,
	clear: number?, -- transparency
	shade: number?,
}

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function ball(role: string, size: number, x: number, y: number, z: number, material: string?): Piece
	return {
		form = "ball",
		role = role,
		size = Vector3.one * size,
		at = CFrame.new(x, y, z),
		material = material,
	}
end

local function egg(role: string, size: Vector3, at: Vector3, material: string?): Piece
	return { form = "egg", role = role, size = size, at = CFrame.new(at), material = material }
end

-- A standing cylinder: width, height.
local function can(role: string, width: number, height: number, at: CFrame, material: string?): Piece
	return { form = "can", role = role, size = v(height, width, width), at = at, material = material }
end

local function box(role: string, size: Vector3, at: CFrame, material: string?): Piece
	return { form = "box", role = role, size = size, at = at, material = material }
end

local rad = math.rad

-- top = where the line is tied, above the water.
local SHAPES: { [string]: { top: number, build: () -> { Piece } } } = {
	ball = {
		top = 0.62,
		build = function()
			return {
				ball("main", 0.75, 0, 0, 0),
				ball("trim", 0.62, 0, 0.17, 0),
				can("trim", 0.12, 0.3, CFrame.new(0, 0.5, 0)),
			}
		end,
	},
	buoy = {
		top = 1.05,
		build = function()
			return {
				can("main", 0.95, 0.36, CFrame.new(0, 0, 0)),
				can("trim", 0.97, 0.1, CFrame.new(0, 0.02, 0)),
				can("main", 0.5, 0.5, CFrame.new(0, 0.38, 0)),
				can("trim", 0.52, 0.14, CFrame.new(0, 0.42, 0)),
				can("dark", 0.16, 0.2, CFrame.new(0, 0.7, 0), "Metal"),
				ball("glow", 0.26, 0, 0.88, 0),
			}
		end,
	},
	duck = {
		top = 0.88,
		build = function()
			local list = {
				egg("main", v(0.86, 0.66, 1.15), v(0, 0.1, 0)),
				egg("main", v(0.36, 0.3, 0.5), v(0, 0.3, 0.46)), -- tail
				egg("main", v(0.56, 0.54, 0.56), v(0, 0.58, -0.32)), -- head
				egg("trim", v(0.3, 0.1, 0.34), v(0, 0.54, -0.64)), -- beak
			}
			for _, side in { -1, 1 } do
				local wing = egg("main", v(0.16, 0.36, 0.66), v(side * 0.4, 0.2, 0.06))
				wing.shade = -0.1
				table.insert(list, wing)
				table.insert(list, ball("dark", 0.09, side * 0.19, 0.67, -0.52))
			end
			return list
		end,
	},
	boat = {
		top = 0.88,
		build = function()
			-- A folded hull with a raised point at both ends, and a sail of two halves.
			local list = { box("main", v(0.42, 0.34, 0.5), CFrame.new(0, 0.06, 0)) }
			for _, ends in { -1, 1 } do
				local turn = CFrame.Angles(0, if ends == 1 then math.pi else 0, 0)
				table.insert(list, {
					form = "wedge",
					role = "main",
					size = v(0.42, 0.34, 0.42),
					at = CFrame.new(0, 0.06, ends * 0.45) * turn * CFrame.Angles(0, 0, math.pi),
					shade = if ends == 1 then -0.1 else 0,
				})
				table.insert(list, {
					form = "wedge",
					role = "trim",
					size = v(0.1, 0.62, 0.36),
					at = CFrame.new(0, 0.54, ends * 0.18) * turn,
					shade = if ends == 1 then -0.12 else 0,
				})
			end
			return list
		end,
	},
	bottle = {
		top = 0.85,
		build = function()
			local lean = CFrame.new(0, 0.1, 0) * CFrame.Angles(rad(58), 0, 0)
			local body, neck =
				can("main", 0.52, 0.9, lean, "Glass"),
				can("main", 0.2, 0.36, lean * CFrame.new(0, 0.6, 0), "Glass")
			body.clear, neck.clear = 0.45, 0.4
			return {
				body,
				neck,
				can("paper", 0.24, 0.66, lean * CFrame.new(0, -0.02, 0), "Fabric"),
				can("trim", 0.26, 0.1, lean * CFrame.new(0, 0.02, 0), "Fabric"),
				can("cork", 0.17, 0.2, lean * CFrame.new(0, 0.84, 0), "Sand"),
			}
		end,
	},
	barrel = {
		top = 0.72,
		build = function()
			local lying = CFrame.new(0, 0.06, 0) * CFrame.Angles(0, rad(20), rad(90))
			local list = {
				can("main", 0.7, 1.1, lying),
				can("main", 0.8, 0.6, lying),
				can("rope", 0.14, 0.2, CFrame.new(0, 0.48, 0), "Fabric"),
			}
			for _, along in { -0.42, -0.2, 0.2, 0.42 } do
				local wide = if math.abs(along) > 0.3 then 0.76 else 0.84
				table.insert(list, can("trim", wide, 0.07, lying * CFrame.new(0, along, 0)))
			end
			return list
		end,
	},
	lantern = {
		top = 1.2,
		build = function()
			local list = {
				can("main", 0.8, 0.22, CFrame.new(0, 0, 0)),
				can("trim", 0.62, 0.1, CFrame.new(0, 0.15, 0)),
				can("glow", 0.36, 0.52, CFrame.new(0, 0.45, 0)),
				can("trim", 0.62, 0.1, CFrame.new(0, 0.76, 0)),
				can("main", 0.4, 0.18, CFrame.new(0, 0.88, 0)),
				can("trim", 0.1, 0.2, CFrame.new(0, 1.05, 0)),
			}
			for turn = 0, 3 do
				local at = CFrame.Angles(0, turn * math.pi / 2, 0) * CFrame.new(0.25, 0.45, 0)
				table.insert(list, can("main", 0.05, 0.54, at))
			end
			return list
		end,
	},
	shell = {
		top = 0.78,
		build = function()
			local list = {
				egg("main", v(1.1, 0.3, 0.95), v(0, 0, 0)),
				ball("glow", 0.36, 0, 0.24, -0.08, "Glass"),
			}
			-- The open half stands up like a fan.
			for i = -2, 2 do
				local rib = egg("main", v(0.26, 0.86, 0.16), Vector3.zero)
				rib.at = CFrame.new(i * 0.13, 0.36 - math.abs(i) * 0.04, 0.34)
					* CFrame.Angles(rad(14), 0, rad(i * -17))
				rib.shade = if i % 2 == 0 then 0 else -0.14
				table.insert(list, rib)
			end
			table.insert(list, egg("trim", v(0.5, 0.2, 0.22), v(0, 0.06, 0.44)))
			return list
		end,
	},
	mine = {
		top = 0.86,
		build = function()
			local list = { ball("main", 0.95, 0, 0.1, 0), can("trim", 0.97, 0.08, CFrame.new(0, 0.1, 0)) }
			for _, up in { -30, 34 } do
				for turn = 0, 4 do
					local at = CFrame.new(0, 0.1, 0)
						* CFrame.Angles(0, rad(turn * 72 + up), 0)
						* CFrame.Angles(0, 0, rad(up - 90))
						* CFrame.new(0, 0.54, 0)
					table.insert(list, can("trim", 0.13, 0.2, at))
				end
			end
			table.insert(list, ball("glow", 0.2, 0, 0.62, 0))
			return list
		end,
	},
	jelly = {
		top = 0.72,
		build = function()
			local dome = egg("main", v(1, 0.86, 1), v(0, 0.16, 0))
			dome.clear = 0.35
			local list = {
				dome,
				egg("glow", v(0.46, 0.4, 0.46), v(0, 0.2, 0)),
				can("trim", 0.94, 0.07, CFrame.new(0, 0.05, 0)),
			}
			for turn = 0, 5 do
				local at = CFrame.Angles(0, turn * math.pi / 3, 0) * CFrame.new(0.36, -0.22, 0)
				table.insert(list, can("trim", 0.06, 0.5, at * CFrame.Angles(0, 0, rad(12))))
			end
			return list
		end,
	},
	bell = {
		top = 1.02,
		build = function()
			return {
				can("main", 0.92, 0.12, CFrame.new(0, 0, 0)),
				can("main", 0.74, 0.3, CFrame.new(0, 0.18, 0)),
				can("main", 0.6, 0.34, CFrame.new(0, 0.44, 0)),
				egg("main", v(0.6, 0.4, 0.6), v(0, 0.6, 0)),
				can("trim", 0.76, 0.06, CFrame.new(0, 0.16, 0)),
				can("trim", 0.14, 0.24, CFrame.new(0, 0.86, 0)),
				ball("trim", 0.22, 0, -0.1, 0),
			}
		end,
	},
	shard = {
		top = 1.1,
		build = function()
			local list = {}
			for i, item in
				{
					{ 0, 0, 1.2, 0.36 },
					{ 24, 40, 0.86, 0.26 },
					{ -22, 160, 0.8, 0.24 },
					{ 26, 260, 0.68, 0.22 },
				}
			do
				local at = CFrame.new(0, 0.05, 0)
					* CFrame.Angles(0, rad(item[2]), 0)
					* CFrame.Angles(rad(item[1]), 0, 0)
					* CFrame.new(0, item[3] * 0.4, 0)
				local size = v(item[4], item[3], item[4])
				local piece = box("main", size, at * CFrame.Angles(0, rad(45), 0))
				piece.clear = 0.25
				table.insert(list, piece)
				-- The point: a cube on its edge.
				local tip = Vector3.one * item[4] * 0.707
				local point = at
					* CFrame.Angles(0, rad(45), 0)
					* CFrame.new(0, item[3] / 2, 0)
					* CFrame.Angles(rad(45), 0, 0)
				local roof = box("main", v(item[4], tip.Y, tip.Z), point)
				roof.clear = 0.25
				table.insert(list, roof)
				table.insert(list, box(if i == 1 then "glow" else "trim", size * v(0.4, 0.86, 0.4), at))
			end
			return list
		end,
	},
	orb = {
		top = 0.72,
		build = function()
			local tilted = CFrame.new(0, 0.12, 0) * CFrame.Angles(rad(24), 0, rad(18))
			return {
				ball("main", 0.84, 0, 0.12, 0),
				can("trim", 1.16, 0.05, tilted),
				can("trim", 0.14, 0.24, CFrame.new(0, 0.56, 0)),
			}
		end,
	},
	eye = {
		top = 0.72,
		build = function()
			return {
				ball("main", 0.9, 0, 0.1, 0),
				egg("glow", v(0.62, 0.62, 0.3), v(0, 0.14, -0.34)),
				egg("dark", v(0.13, 0.5, 0.14), v(0, 0.14, -0.46)),
				egg("trim", v(0.94, 0.4, 0.94), v(0, 0.4, 0.05)),
				can("trim", 0.14, 0.2, CFrame.new(0, 0.62, 0)),
			}
		end,
	},
	star = {
		top = 1.1,
		build = function()
			local center = CFrame.new(0, 0.42, 0)
			local list = { can("main", 0.5, 0.2, center * CFrame.Angles(rad(90), 0, 0)) }
			-- Every point is two wedges back to back.
			for i = 0, 4 do
				local out = center * CFrame.Angles(0, 0, rad(i * 72)) * CFrame.new(0, 0.4, 0)
				for _, side in { -1, 1 } do
					table.insert(list, {
						form = "wedge",
						role = "main",
						size = v(0.18, 0.5, 0.17),
						at = out * CFrame.new(side * 0.085, 0, 0) * CFrame.Angles(0, side * rad(-90), 0),
						shade = if side == 1 then 0.12 else -0.1,
					})
				end
			end
			table.insert(list, can("trim", 0.5, 0.16, CFrame.new(0, -0.12, 0)))
			return list
		end,
	},
	gift = {
		top = 0.86,
		build = function()
			local at = CFrame.new(0, 0.12, 0) * CFrame.Angles(0, rad(24), rad(4))
			return {
				box("main", v(0.76, 0.6, 0.76), at),
				box("main", v(0.84, 0.16, 0.84), at * CFrame.new(0, 0.26, 0)),
				box("trim", v(0.18, 0.7, 0.86), at * CFrame.new(0, 0.01, 0)),
				box("trim", v(0.86, 0.7, 0.18), at * CFrame.new(0, 0.01, 0)),
				{
					form = "egg",
					role = "trim",
					size = v(0.36, 0.2, 0.18),
					at = at * CFrame.new(-0.17, 0.44, 0) * CFrame.Angles(0, 0, rad(-28)),
				},
				{
					form = "egg",
					role = "trim",
					size = v(0.36, 0.2, 0.18),
					at = at * CFrame.new(0.17, 0.44, 0) * CFrame.Angles(0, 0, rad(28)),
				},
				ball("trim", 0.15, 0, 0.52, 0),
			}
		end,
	},
	crown = {
		top = 0.86,
		build = function()
			local list = {
				can("main", 0.98, 0.26, CFrame.new(0, 0, 0)),
				can("trim", 0.86, 0.4, CFrame.new(0, 0.04, 0), "Fabric"),
				egg("trim", v(0.8, 0.5, 0.8), v(0, 0.22, 0), "Fabric"),
				ball("main", 0.16, 0, 0.52, 0),
			}
			for turn = 0, 5 do
				local at = CFrame.Angles(0, turn * math.pi / 3, 0) * CFrame.new(0, 0.26, -0.44)
				table.insert(list, box("main", v(0.2, 0.2, 0.07), at * CFrame.Angles(0, 0, rad(45))))
				table.insert(list, ball("main", 0.11, at.X, 0.44, at.Z))
				table.insert(list, ball("glow", 0.12, at.X * 1.1, 0, at.Z * 1.1))
			end
			return list
		end,
	},
}

BobberModels.SHAPES = SHAPES

-- Returns the model and the height at which the line is tied.
function BobberModels.build(skinId: any): (Model, number)
	local skin = Skins.get("bobber", skinId)
	local shape = SHAPES[if skin then skin.shape else "ball"]
	local colors: any = table.clone(FIXED)
	local paint = if skin then skin.colors else OWN
	colors.main, colors.trim, colors.glow = paint[1], paint[2], paint[3]

	local model = Instance.new("Model")
	model.Name = "Bobber"
	model:SetAttribute("Skin", if skin then skin.id else nil)
	for index, piece in shape.build() do
		local part = Instance.new(if piece.form == "wedge" then "WedgePart" else "Part") :: any
		part.Name = piece.role
		if piece.form == "ball" then
			part.Shape = Enum.PartType.Ball
		elseif piece.form == "can" then
			part.Shape = Enum.PartType.Cylinder
		elseif piece.form == "egg" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Size = piece.size
		-- A cylinder lies along X; "can" stands up.
		part.CFrame = if piece.form == "can" then piece.at * CFrame.Angles(0, 0, math.pi / 2) else piece.at
		part.Material = (Enum.Material :: any)[piece.material or "SmoothPlastic"]
		part.Color = Finish.shade(colors[piece.role], piece.shade)
		part.Transparency = piece.clear or 0
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part:SetAttribute("role", piece.role)
		part:SetAttribute("shade", piece.shade)
		Finish.apply(part, piece.role, skin)
		if index == 1 then
			part.PivotOffset = part.CFrame:Inverse()
			model.PrimaryPart = part
		end
		part.Parent = model
	end
	if skin and skin.light then
		local light = Instance.new("PointLight")
		light.Color = if skin.cycle and not skin.cycle.glow then colors.main else colors.glow
		light.Range = 10
		light.Brightness = 1.2
		light.Parent = model.PrimaryPart
	end
	return model, shape.top
end

return BobberModels
