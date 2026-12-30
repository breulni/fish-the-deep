-- Big part icons that float above the signs, so young players find a station without reading.
-- Every icon is built around `cframe`, facing its front, roughly 4 studs tall.
local Props = require(script.Parent.ShallowsProps)

local Icons = {}

local DARK = Color3.fromRGB(30, 40, 70)
local WHITE = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 196, 44)

local function box(
	parent: Instance,
	cf: CFrame,
	x: number,
	y: number,
	z: number,
	size: Vector3,
	color: Color3
): BasePart
	return Props.decor(parent, cf * CFrame.new(x, y, z), size, color)
end

local function blob(
	parent: Instance,
	cf: CFrame,
	x: number,
	y: number,
	z: number,
	size: Vector3,
	color: Color3
)
	Props.blob(parent, cf * CFrame.new(x, y, z), size, color)
end

function Icons.fish(parent: Instance, cf: CFrame)
	local orange = Color3.fromRGB(255, 138, 48)
	blob(parent, cf, -0.6, 0, 0, Vector3.new(5.6, 3.4, 1.6), orange)
	for _, side in { -1, 1 } do
		local turn = CFrame.Angles(0, 0, side * math.rad(35))
		Props.decor(parent, cf * CFrame.new(2.6, side * 0.8, 0) * turn, Vector3.new(2.2, 1.1, 0.7), GOLD)
	end
	blob(parent, cf, -2.1, 0.5, -0.75, Vector3.new(1.1, 1.1, 0.4), WHITE)
	blob(parent, cf, -2.2, 0.5, -0.95, Vector3.new(0.55, 0.55, 0.3), DARK)
	blob(parent, cf, -0.2, 1.8, 0, Vector3.new(2.2, 1.2, 0.5), GOLD)
end

-- Crossed rod and hook for the gear shop.
function Icons.rod(parent: Instance, cf: CFrame)
	local turn = cf * CFrame.Angles(0, 0, math.rad(-35))
	box(parent, turn, 0, 0, 0, Vector3.new(0.5, 6, 0.5), Color3.fromRGB(176, 116, 66))
	box(parent, turn, 0, -2.4, 0, Vector3.new(0.9, 1.6, 0.9), DARK)
	box(parent, turn, -0.6, -1.1, 0, Vector3.new(1.1, 1.1, 0.6), GOLD)
	box(parent, cf, 1.8, 0.5, 0, Vector3.new(0.18, 3.6, 0.18), WHITE)
	box(parent, cf, 1.8, -1.5, 0, Vector3.new(0.35, 1, 0.35), GOLD)
	box(parent, cf, 1.3, -1.9, 0, Vector3.new(1.3, 0.35, 0.35), GOLD)
	box(parent, cf, 0.8, -1.55, 0, Vector3.new(0.35, 0.9, 0.35), GOLD)
end

function Icons.boat(parent: Instance, cf: CFrame)
	box(parent, cf, 0, -1.2, 0, Vector3.new(4.4, 1.2, 1.2), Color3.fromRGB(214, 70, 60))
	for _, side in { -1, 1 } do
		local turn = CFrame.Angles(0, 0, side * math.rad(40))
		Props.decor(parent, cf * CFrame.new(side * 2.3, -0.9, 0) * turn, Vector3.new(1.4, 1.2, 1.2), WHITE)
	end
	box(parent, cf, 0, 0.8, 0, Vector3.new(0.3, 3, 0.3), DARK)
	Props.decor(
		parent,
		cf * CFrame.new(1.2, 0.9, 0) * CFrame.Angles(0, math.rad(90), 0),
		Vector3.new(0.3, 2.6, 2.1),
		WHITE,
		{
			ClassName = "WedgePart",
		}
	)
	box(parent, cf, -0.6, 2.1, 0, Vector3.new(1, 0.6, 0.2), GOLD)
end

function Icons.exclaim(parent: Instance, cf: CFrame)
	box(parent, cf, 0, 0.7, 0, Vector3.new(1.3, 3, 1.1), GOLD)
	blob(parent, cf, 0, -1.7, 0, Vector3.new(1.4, 1.4, 1.2), GOLD)
end

function Icons.gift(parent: Instance, cf: CFrame)
	local red = Color3.fromRGB(235, 70, 110)
	box(parent, cf, 0, -0.6, 0, Vector3.new(3.4, 2.6, 2.4), red)
	box(parent, cf, 0, 1, 0, Vector3.new(3.8, 0.8, 2.7), red)
	box(parent, cf, 0, -0.2, 0, Vector3.new(0.7, 3.4, 2.8), GOLD)
	for _, side in { -1, 1 } do
		blob(parent, cf, side * 0.8, 1.8, 0, Vector3.new(1.6, 1, 0.8), GOLD)
	end
end

function Icons.trophy(parent: Instance, cf: CFrame)
	box(parent, cf, 0, 0.9, 0, Vector3.new(2.6, 2.2, 1.4), GOLD)
	for _, side in { -1, 1 } do
		box(parent, cf, side * 1.8, 1.2, 0, Vector3.new(0.4, 1.4, 0.5), GOLD)
		box(parent, cf, side * 1.55, 0.6, 0, Vector3.new(0.6, 0.35, 0.5), GOLD)
	end
	box(parent, cf, 0, -0.7, 0, Vector3.new(0.7, 1.1, 0.7), GOLD)
	box(parent, cf, 0, -1.6, 0, Vector3.new(2.4, 0.7, 1.4), DARK)
end

function Icons.book(parent: Instance, cf: CFrame)
	for _, side in { -1, 1 } do
		local page = cf * CFrame.new(side * 1.45, 0, 0) * CFrame.Angles(0, side * math.rad(16), 0)
		Props.decor(parent, page, Vector3.new(2.9, 3.6, 0.5), Color3.fromRGB(62, 110, 220))
		Props.decor(parent, page * CFrame.new(-side * 0.1, 0, -0.3), Vector3.new(2.4, 3.1, 0.3), WHITE)
		Props.decor(parent, page * CFrame.new(-side * 0.1, 0.4, -0.5), Vector3.new(1.7, 0.3, 0.1), DARK)
	end
end

return Icons
