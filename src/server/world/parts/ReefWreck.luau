-- The landmark of the Coral Reef: an old sailing ship that broke in two on the reef. Bare ribs, torn planking,
-- a leaning mast with the last rags of its sail. Hull planks can be walked on, the rigging is scenery.
local WorldKit = require(script.Parent.Parent.WorldKit)
local ReefVillage = require(script.Parent.ReefVillage)

local ReefWreck = {}

local WOOD = Enum.Material.Wood
local LIGHT = Color3.fromRGB(136, 126, 108)
local DARK = Color3.fromRGB(82, 74, 62)
local WET = Color3.fromRGB(46, 49, 40)
local LINEN = Color3.fromRGB(196, 182, 154)
local ROPE = Color3.fromRGB(120, 102, 76)

local HALF = 50 -- half the length of the ship
local BEAM = 14 -- half the width
local SIDE = 26 -- height of the sides
local STATIONS = 16
local ROWS = 6

local pole = ReefVillage.pole

-- A point on the hull. t runs from stern (-1) to bow (1), s from the keel (0) to the rail (1).
local function hull(t: number, s: number, side: number): Vector3
	local plan = if t > 0 then (1 - t ^ 2.6) ^ 0.75 else 1 - 0.32 * math.abs(t) ^ 2.4
	local lower = if t < 0 then s ^ (0.55 + 0.7 * math.abs(t) ^ 3) else s ^ (0.55 + 0.5 * t)
	local width = BEAM * plan * math.sin(math.min(lower, 1) * 1.72)
	local sheer = 5.5 * t * t + (if t < -0.55 then 7 else 0)
	return Vector3.new(side * width, s * (SIDE + sheer * s), -t * HALF)
end

local function plank(
	folder,
	frame: CFrame,
	a: Vector3,
	b: Vector3,
	out: Vector3,
	width: number,
	color: Color3
)
	local from, to = frame * a, frame * b
	local normal = frame:VectorToWorldSpace(out)
	return WorldKit.part({
		Size = Vector3.new(width, 0.55, (to - from).Magnitude + 0.5),
		CFrame = CFrame.lookAt((from + to) / 2, to, normal),
		Color = color,
		Material = WOOD,
		Parent = folder,
	})
end

-- One half of the hull, from station `first` to `last`. `whole` is the chance that a plank is still there.
local function section(folder, rng: Random, frame: CFrame, first: number, last: number, whole: number)
	local function at(index: number): number
		return index / STATIONS * 2 - 1
	end
	pole(folder, frame * hull(at(first), 0, 1), frame * hull(at(last), 0, 1), 1.8, WET)
	for index = first, last do
		local t = at(index)
		for _, side in { -1, 1 } do
			-- Ribs near the break are snapped off lower down.
			local broken = index == last or index == first
			local tall = if broken and rng:NextNumber() < 0.7 then 2 else 4
			for step = 1, tall do
				local a, b =
					hull(t, (step - 1) / 4, side), hull(t, step / 4 + (if step == 4 then 0.12 else 0), side)
				pole(
					folder,
					frame * a,
					frame * b,
					1.25 - step * 0.08,
					if step < 2 then WET else DARK,
					WOOD,
					true
				)
			end
		end
	end
	for index = first, last - 1 do
		for _, side in { -1, 1 } do
			for row = 1, ROWS do
				local s = (row - 0.5) / ROWS
				-- Low planks held better than the ones the storms could reach.
				local chance = whole + (if row <= 3 then 0.3 else 0) - (if row == ROWS then 0.1 else 0)
				if rng:NextNumber() < chance then
					local a, b = hull(at(index), s, side), hull(at(index + 1), s, side)
					local up = hull(at(index), s + 0.05, side) - hull(at(index), s - 0.05, side)
					local out = (b - a).Unit:Cross(up.Unit) * side
					local width = (
						hull(at(index), row / ROWS, side) - hull(at(index), (row - 1) / ROWS, side)
					).Magnitude
					local base = if row <= 2 then WET else LIGHT:Lerp(DARK, rng:NextNumber(0, 0.8))
					local piece = plank(folder, frame, a + out * 0.5, b + out * 0.5, out, width * 0.93, base)
					piece.CFrame *= CFrame.Angles(0, math.rad(rng:NextNumber(-1.2, 1.2)), 0)
				end
			end
		end
	end
end

local function deck(folder, rng: Random, frame: CFrame, from: number, to: number, s: number, gaps: number)
	for t = from, to, 0.075 do
		if rng:NextNumber() > gaps then
			local a, b = hull(t, s, -1), hull(t, s, 1)
			plank(folder, frame, a, b, Vector3.yAxis, 3.4, LIGHT:Lerp(DARK, rng:NextNumber(0.1, 0.9)))
		end
	end
end

-- Rags of canvas under a yard: strips of different length with a torn lower edge.
local function sail(folder, rng: Random, yard: CFrame, width: number, drop: number)
	local strips = 7
	local each = width / strips
	for index = 1, strips do
		local length = drop * rng:NextNumber(0.35, 1)
		local x = (index - 0.5) * each - width / 2
		local bend = CFrame.Angles(math.rad(8 + 6 * math.sin(index)), math.rad(rng:NextNumber(-7, 7)), 0)
		local color = LINEN:Lerp(DARK, rng:NextNumber(0.05, 0.3))
		WorldKit.decor({
			Size = Vector3.new(each + 0.25, length, 0.12),
			CFrame = yard * CFrame.new(x, 0, 0) * bend * CFrame.new(0, -length / 2, 0),
			Color = color,
			Material = Enum.Material.Fabric,
			Parent = folder,
		})
		WorldKit.decor({
			ClassName = "WedgePart",
			Size = Vector3.new(0.12, rng:NextNumber(2, 5), each + 0.2),
			CFrame = yard * CFrame.new(x, 0, 0) * bend * CFrame.new(0, -length - 1.2, 0) * CFrame.Angles(
				0,
				if index % 2 == 0 then math.pi / 2 else -math.pi / 2,
				math.pi
			),
			Color = color,
			Material = Enum.Material.Fabric,
			Parent = folder,
		})
	end
end

-- `frame` stands at the keel amidships; its front is the bow.
function ReefWreck.build(folder, frame: CFrame)
	local rng = Random.new(77)
	local stern = frame * CFrame.Angles(math.rad(5), 0, math.rad(17))
	local bow = frame * CFrame.new(5, -2, -5) * CFrame.Angles(math.rad(9), math.rad(-13), math.rad(27))
	section(folder, rng, stern, 0, 8, 0.62)
	section(folder, rng, bow, 10, 16, 0.5)
	deck(folder, rng, stern, -0.95, -0.55, 0.92, 0.12)
	deck(folder, rng, stern, -0.5, 0, 0.62, 0.45)
	deck(folder, rng, bow, 0.42, 0.8, 0.72, 0.35)

	-- Transom with the empty windows of the captain's cabin.
	for row = 2, ROWS do
		local s = (row - 0.5) / ROWS
		local a, b = hull(-1, s, -1), hull(-1, s, 1)
		if row == 5 then
			for index = 0, 4 do
				local x = a:Lerp(b, index / 4)
				plank(
					folder,
					stern,
					x - Vector3.yAxis * 1.9,
					x + Vector3.yAxis * 1.9,
					Vector3.zAxis,
					1.1,
					DARK
				)
			end
		else
			plank(folder, stern, a, b, Vector3.zAxis, 3.4, if row < 4 then WET else LIGHT:Lerp(DARK, 0.4))
		end
	end

	-- Bowsprit, the standing mast and the one that came down over the side.
	pole(
		folder,
		bow * hull(0.86, 0.95, 0),
		bow * (hull(1, 1.1, 0) + Vector3.new(0, 9, -20)),
		1.3,
		DARK,
		WOOD,
		true
	)
	local foot, top = stern * Vector3.new(0, 2, 12), stern * Vector3.new(1, 66, 17)
	pole(folder, foot, top, 2.3, DARK)
	local function onMast(share: number): Vector3
		return foot:Lerp(top, share)
	end
	for _, yard in { { 0.86, 27, 17, 5 }, { 0.55, 36, 15, -7 } } do
		local bar = stern.Rotation * CFrame.Angles(0, math.rad(yard[4]), math.rad(yard[4]))
		local at = bar + onMast(yard[1])
		pole(
			folder,
			at * Vector3.new(-yard[2] / 2, 0, -1),
			at * Vector3.new(yard[2] / 2, 0, -1),
			0.9,
			DARK,
			WOOD,
			true
		)
		sail(folder, rng, at * CFrame.new(yard[2] * 0.08, -0.3, -1.4), yard[2] * 0.78, yard[3])
	end
	for _, share in { 0.55, 0.88 } do
		for _, z in { 22, 4 } do
			for _, side in { -1, 1 } do
				local rail = stern * hull(-z / HALF, 1, side)
				pole(folder, rail, onMast(share), 0.2, ROPE, Enum.Material.Fabric, true)
			end
		end
	end
	pole(folder, stern * Vector3.new(6, 14, -6), bow * Vector3.new(34, 6, -4), 1.9, DARK)
	pole(folder, onMast(0.97), bow * hull(0.9, 1, 0), 0.2, ROPE, Enum.Material.Fabric, true)
end

return ReefWreck
