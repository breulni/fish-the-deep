-- Building blocks of the two deepest zones (Midnight Trench and Crystal Abyss).
local WorldKit = require(script.Parent.Parent.WorldKit)

local Kit = {}

local INK = Color3.fromRGB(18, 20, 34)

function Kit.rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Solid building part.
function Kit.solid(folder, cframe: CFrame, size: Vector3, color: Color3, material: Enum.Material?): any
	return WorldKit.part({
		CFrame = cframe,
		Size = size,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = folder,
	})
end

-- Scenery without collision or shadow.
function Kit.decor(folder, cframe: CFrame, size: Vector3, color: Color3, material: Enum.Material?): any
	return WorldKit.decor({
		CFrame = cframe,
		Size = size,
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		CastShadow = false,
		Parent = folder,
	})
end

function Kit.glow(folder, cframe: CFrame, size: Vector3, color: Color3, transparency: number?): any
	local part = Kit.decor(folder, cframe, size, color, Enum.Material.Neon)
	part.Transparency = transparency or 0
	return part
end

-- Stretched sphere; a Ball part can only be round.
function Kit.orb(folder, cframe: CFrame, size: Vector3, color: Color3, material: Enum.Material?): any
	local part = Kit.decor(folder, cframe, size, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- A square bar from one point to another.
function Kit.bar(
	folder,
	from: Vector3,
	to: Vector3,
	thick: number,
	color: Color3,
	material: Enum.Material?
): any
	local length = (to - from).Magnitude
	return Kit.decor(
		folder,
		CFrame.lookAt((from + to) / 2, to),
		Vector3.new(thick, thick, length + thick * 0.4),
		color,
		material
	)
end

function Kit.path(folder, points: { Vector3 }, thick: number, color: Color3, material: Enum.Material?)
	for index = 2, #points do
		Kit.bar(folder, points[index - 1], points[index], thick, color, material)
	end
end

function Kit.lamp(folder, foot: Vector3, color: Color3, lit: boolean?)
	Kit.decor(
		folder,
		CFrame.new(foot + Vector3.new(0, 4, 0)),
		Vector3.new(0.6, 8, 0.6),
		INK,
		Enum.Material.Metal
	)
	local bulb =
		Kit.glow(folder, CFrame.new(foot + Vector3.new(0, 8.6, 0)), Vector3.new(1.6, 1.8, 1.6), color)
	Kit.decor(
		folder,
		CFrame.new(foot + Vector3.new(0, 9.8, 0)),
		Vector3.new(2.4, 0.5, 2.4),
		INK,
		Enum.Material.Metal
	)
	if lit then
		WorldKit.light(bulb, color, 34, 1.6)
	end
end

function Kit.jellyfish(folder, at: Vector3, radius: number, color: Color3)
	local cap = Kit.orb(
		folder,
		CFrame.new(at),
		Vector3.new(radius * 2, radius * 1.3, radius * 2),
		color,
		Enum.Material.Neon
	)
	cap.Transparency = 0.45
	Kit.orb(
		folder,
		CFrame.new(at - Vector3.new(0, radius * 0.15, 0)),
		Vector3.new(radius, radius * 0.6, radius),
		color:Lerp(Color3.new(1, 1, 1), 0.4),
		Enum.Material.Neon
	)
	for index = 0, 2 do
		local angle = index * math.pi * 2 / 3 + 0.6
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius * 0.55
		local top = at + out - Vector3.new(0, radius * 0.4, 0)
		local bend = top + out * 0.5 - Vector3.new(0, radius * 1.3, 0)
		local tip = bend - out * 0.4 - Vector3.new(0, radius * 1.2, 0)
		for _, part in
			{
				Kit.bar(folder, top, bend, radius * 0.1, color, Enum.Material.Neon),
				Kit.bar(folder, bend, tip, radius * 0.06, color, Enum.Material.Neon),
			}
		do
			part.Transparency = 0.3
		end
	end
end

-- Plank deck with a glowing edge. cframe is the centre of the walking surface.
function Kit.deck(folder, cframe: CFrame, width: number, depth: number, wood: Color3, trim: Color3)
	Kit.solid(
		folder,
		cframe * CFrame.new(0, -1, 0),
		Vector3.new(width, 2, depth),
		wood,
		Enum.Material.WoodPlanks
	)
	for _, side in { -1, 1 } do
		Kit.glow(
			folder,
			cframe * CFrame.new(side * (width / 2 + 0.2), -0.4, 0),
			Vector3.new(0.5, 0.5, depth + 0.8),
			trim
		)
		Kit.glow(
			folder,
			cframe * CFrame.new(0, -0.4, side * (depth / 2 + 0.2)),
			Vector3.new(width + 0.8, 0.5, 0.5),
			trim
		)
	end
end

-- Walkable ramp from the deck edge into the water. top and bottom are points on the walking surface.
function Kit.ramp(folder, top: Vector3, bottom: Vector3, width: number, color: Color3)
	local length = (top - bottom).Magnitude
	Kit.solid(
		folder,
		CFrame.lookAt((top + bottom) / 2, top) * CFrame.new(0, -0.5, 0),
		Vector3.new(width, 1, length + 1),
		color,
		Enum.Material.WoodPlanks
	)
end

-- A stall. cframe is on the floor, its front (-Z) faces the customer.
function Kit.stall(folder, cframe: CFrame, title: string, accent: Color3): BasePart
	local wood = Color3.fromRGB(58, 46, 66)
	local counter =
		Kit.solid(folder, cframe * CFrame.new(0, 2, 0), Vector3.new(10, 4, 3), wood, Enum.Material.WoodPlanks)
	Kit.solid(folder, cframe * CFrame.new(0, 4.2, 0), Vector3.new(11, 0.5, 4), INK, Enum.Material.Metal)
	Kit.glow(folder, cframe * CFrame.new(0, 2.6, -1.6), Vector3.new(9, 0.4, 0.2), accent)
	for _, x in { -5, 5 } do
		Kit.decor(folder, cframe * CFrame.new(x, 5, 2.5), Vector3.new(0.6, 10, 0.6), INK, Enum.Material.Metal)
		Kit.glow(folder, cframe * CFrame.new(x, 8.6, -1.6), Vector3.new(0.9, 1.3, 0.9), accent)
	end
	Kit.decor(
		folder,
		cframe * CFrame.new(0, 10.2, 0.4) * CFrame.Angles(math.rad(-10), 0, 0),
		Vector3.new(12, 0.6, 6),
		wood
	)
	Kit.glow(folder, cframe * CFrame.new(0, 9.55, -2.65), Vector3.new(12, 0.35, 0.35), accent)
	WorldKit.sign(title, cframe * CFrame.new(0, 12, -1.5), Vector3.new(11, 2.8, 0.4), INK, folder)
	return counter
end

function Kit.market(folder, cframe: CFrame)
	local counter = Kit.stall(folder, cframe, "Fish Market", Color3.fromRGB(255, 176, 66))
	WorldKit.tag(counter, "Market")
	WorldKit.station(counter, "Market", "Sell", "Fish Market")
	for index, x in { -3, 0, 3 } do
		local color = Color3.fromHSV(0.45 + index * 0.12, 0.7, 1)
		Kit.orb(
			folder,
			cframe * CFrame.new(x, 4.9, 0) * CFrame.Angles(0, 0.4, 0),
			Vector3.new(2.4, 1, 0.9),
			color,
			Enum.Material.Neon
		)
	end
end

function Kit.shop(folder, cframe: CFrame)
	local counter = Kit.stall(folder, cframe, "Gear Shop", Color3.fromRGB(64, 230, 255))
	WorldKit.station(counter, "Shop", "Open", "Gear Shop")
	for index, x in { -3.4, -1.2, 1.2, 3.4 } do
		Kit.bar(
			folder,
			(cframe * CFrame.new(x, 4.4, 1)).Position,
			(cframe * CFrame.new(x + 0.8, 8.4 + index % 2, 1.6)).Position,
			0.3,
			Color3.fromHSV(index * 0.2, 0.6, 1)
		)
	end
end

function Kit.map(folder, cframe: CFrame)
	local board =
		Kit.solid(folder, cframe * CFrame.new(0, 4.5, 0), Vector3.new(8, 6, 0.8), INK, Enum.Material.Metal)
	WorldKit.station(board, "Map", "Open", "Sea Map")
	for _, x in { -3.5, 3.5 } do
		Kit.decor(folder, cframe * CFrame.new(x, 1, 0), Vector3.new(0.7, 2, 0.7), INK, Enum.Material.Metal)
	end
	-- A little route of five dots, one for every zone.
	local dots = { { -2.8, 6 }, { -1.3, 5.1 }, { 0.2, 4.4 }, { 1.6, 3.5 }, { 2.9, 2.6 } }
	for index, dot in dots do
		local at = (cframe * CFrame.new(dot[1], dot[2], -0.5)).Position
		Kit.glow(
			folder,
			CFrame.new(at) * cframe.Rotation,
			Vector3.new(0.8, 0.8, 0.2),
			Color3.fromHSV(0.45 + index * 0.07, 0.7, 1)
		)
		if index > 1 then
			local before = dots[index - 1]
			Kit.bar(
				folder,
				(cframe * CFrame.new(before[1], before[2], -0.5)).Position,
				at,
				0.15,
				Color3.fromRGB(150, 170, 220),
				Enum.Material.Neon
			)
		end
	end
	WorldKit.sign("Map", cframe * CFrame.new(0, 8.6, 0), Vector3.new(6, 2, 0.4), INK, folder)
end

-- Diving bell hanging from a crane. cframe is on the floor, down says where it brings the player.
function Kit.diveBell(folder, cframe: CFrame, zoneId: string, down: boolean, accent: Color3)
	local brass = Color3.fromRGB(150, 116, 66)
	local function at(x, y, z)
		return (cframe * CFrame.new(x, y, z)).Position
	end
	Kit.glow(folder, cframe * CFrame.new(0, 0.15, 0), Vector3.new(9, 0.2, 9), accent, 0.55)
	Kit.orb(folder, cframe * CFrame.new(0, 6.2, 0), Vector3.new(7, 8, 7), brass, Enum.Material.Metal)
	Kit.decor(folder, cframe * CFrame.new(0, 3.4, 0), Vector3.new(6.6, 0.8, 6.6), INK, Enum.Material.Metal)
	Kit.decor(folder, cframe * CFrame.new(0, 5.2, 0), Vector3.new(7.3, 0.5, 7.3), INK, Enum.Material.Metal)
	for _, turn in { 0, 90, 180, 270 } do
		Kit.orb(
			folder,
			cframe * CFrame.Angles(0, math.rad(turn), 0) * CFrame.new(0, 6.8, -3.35),
			Vector3.new(2.3, 2.3, 0.7),
			accent,
			Enum.Material.Neon
		)
	end
	Kit.path(folder, { at(-6, 0, 3), at(-5, 14, 2), at(0, 15, 0) }, 0.8, INK, Enum.Material.Metal)
	Kit.path(folder, { at(6, 0, 3), at(5, 14, 2), at(0, 15, 0) }, 0.8, INK, Enum.Material.Metal)
	Kit.bar(folder, at(0, 10, 0), at(0, 15, 0), 0.4, INK, Enum.Material.Metal)

	local bell = Kit.decor(folder, cframe * CFrame.new(0, 3, 0), Vector3.new(6, 5, 6), accent)
	bell.Name = "DiveBell"
	bell.Transparency = 1
	bell:SetAttribute("ZoneId", zoneId)
	bell:SetAttribute("Down", down)
	WorldKit.tag(bell, "DiveBell")
	local prompt = Instance.new("ProximityPrompt")
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY -- X casts the line
	prompt.ActionText = if down then "Dive down" else "Go up"
	prompt.ObjectText = "Diving Bell"
	prompt.MaxActivationDistance = 14
	prompt.HoldDuration = 0.3
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Action", "dive")
	prompt.Parent = bell
	WorldKit.sign(
		if down then "Dive Down" else "Go Up",
		cframe * CFrame.new(0, 16.8, 0),
		Vector3.new(10, 2.6, 0.4),
		INK,
		folder
	)
end

-- Invisible marker where boats appear. Its front (-Z) faces the open water.
function Kit.boatDock(folder, cframe: CFrame, zoneId: string)
	local dock = Kit.decor(folder, cframe, Vector3.new(12, 1, 2), INK)
	dock.Name = "BoatDock"
	dock.Transparency = 1
	dock:SetAttribute("ZoneId", zoneId)
	WorldKit.tag(dock, "BoatDock")
	WorldKit.sign(
		"Boats",
		cframe * CFrame.new(0, 9, 4) * CFrame.Angles(0, math.pi, 0),
		Vector3.new(7, 2, 0.4),
		INK,
		folder
	)
end

-- The floating platform at the surface, shared by both zones. It lies beside the boat lane.
function Kit.platform(folder, center: Vector3, zoneId: string, wood: Color3, accent: Color3, second: Color3)
	local function at(x, y, z)
		return center + Vector3.new(x, y, z)
	end
	Kit.deck(folder, CFrame.new(at(88, 4, 0)), 68, 68, wood, accent)
	for _, x in { 58, 88, 118 } do
		for _, z in { -30, 30 } do
			Kit.solid(folder, CFrame.new(at(x, -2, z)), Vector3.new(6, 8, 6), INK, Enum.Material.Metal)
			Kit.glow(folder, CFrame.new(at(x, 0.4, z)), Vector3.new(6.3, 0.4, 6.3), second)
		end
	end
	Kit.ramp(folder, at(66, 4, -33.5), at(66, -3, -45), 8, wood)
	Kit.ramp(folder, at(113, 4, 33.5), at(113, -3, 45), 8, wood)

	WorldKit.arrival(CFrame.new(at(84, 4.5, -24)), folder)
	Kit.market(folder, CFrame.lookAt(at(104, 4, -22), at(84, 4, -16)))
	Kit.shop(folder, CFrame.lookAt(at(108, 4, -2), at(90, 4, -10)))
	Kit.map(folder, CFrame.lookAt(at(62, 4, -12), at(84, 4, -14)))
	Kit.diveBell(folder, CFrame.new(at(96, 4, 20)), zoneId, true, second)
	Kit.boatDock(folder, CFrame.lookAt(at(52, 0.5, 6), at(0, 0.5, 6)), zoneId)

	Kit.lamp(folder, at(57, 4, -31), accent, true)
	Kit.lamp(folder, at(119, 4, -31), second, true)
	Kit.lamp(folder, at(57, 4, 31), second, true)
	Kit.lamp(folder, at(119, 4, 31), accent)
end

return Kit
