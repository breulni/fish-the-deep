-- Line icons, drawn as curves on a 24 x 24 grid so they stay sharp at every size. Kit.icon turns them into a frame.
-- Each stroke is a small path: M x y (start), L x y (line), C x1 y1 x2 y2 x y (curve), Z (close). "O x y r" is a circle.
local Icons = {}

local KAPPA = 0.5523 -- handle length that makes four curves look like a circle

Icons.paths = {
	-- menu
	book = {
		"M 12 6.5 C 10 5 7 4.5 3 4.5 L 3 18 C 7 18 10 18.5 12 20 C 14 18.5 17 18 21 18 L 21 4.5 C 17 4.5 14 5 12 6.5 Z",
		"M 12 6.5 L 12 20",
	},
	quests = {
		"M 6 3 L 18 3 L 18 21 L 6 21 Z",
		"M 9 8 L 15 8",
		"M 9 12 L 15 12",
		"M 9 16 L 12.5 16",
	},
	shop = {
		"M 5 8.5 L 19 8.5 L 20 21 L 4 21 Z",
		"M 8.5 11.5 L 8.5 7 C 8.5 2 15.5 2 15.5 7 L 15.5 11.5",
	},
	map = {
		"M 9 4 L 3 6 L 3 20 L 9 18 L 15 20 L 21 18 L 21 4 L 15 6 Z",
		"M 9 4 L 9 18",
		"M 15 6 L 15 20",
	},
	daily = {
		"M 3 11 L 3 9 C 3 6.5 4.5 5 7 5 L 17 5 C 19.5 5 21 6.5 21 9 L 21 19 L 3 19 Z",
		"M 3 11 L 10 11",
		"M 14 11 L 21 11",
		"M 10 9.5 L 14 9.5 L 14 13.5 L 10 13.5 Z",
	},
	aquarium = {
		"M 3 4 L 21 4 L 21 20 L 3 20 Z",
		"M 3 8.5 C 6 7 9 10 12 8.5 C 15 7 18 10 21 8.5",
		"M 7 14.5 C 9 11.8 12 11.8 14 14.5 C 12 17.2 9 17.2 7 14.5 Z",
		"M 14 14.5 L 16.8 12.5 L 16.8 16.5 Z",
	},
	invite = {
		"O 9 8 3.8",
		"M 2.5 20 C 2.5 12.5 15.5 12.5 15.5 20",
		"M 19 7.5 L 19 13.5",
		"M 16 10.5 L 22 10.5",
	},

	-- money and goods
	coin = { "O 12 12 9", "O 12 12 5.6" },
	bag = {
		"M 3.5 10 L 20.5 10 L 18.5 20.5 L 5.5 20.5 Z",
		"M 7 10 C 7 2.5 17 2.5 17 10",
		"M 9 13.5 L 9.5 17",
		"M 15 13.5 L 14.5 17",
		"M 12 13.5 L 12 17",
	},
	fish = {
		"M 2.5 12 C 6 6 13 6 17 12 C 13 18 6 18 2.5 12 Z",
		"M 17 12 L 21.5 7.5 C 20.3 10.5 20.3 13.5 21.5 16.5 Z",
		"O 6.8 11 0.5",
	},
	hook = {
		"O 15.5 4 1.8",
		"M 15.5 5.8 L 15.5 15 C 15.5 22.5 5.5 22.5 5.5 15 L 5.5 11.5 L 9 15",
	},
	trophy = {
		"M 7 4 L 17 4 L 17 9 C 17 16 7 16 7 9 Z",
		"M 7 5.5 L 3.5 5.5 C 3.5 9.5 5 11 7.5 11",
		"M 17 5.5 L 20.5 5.5 C 20.5 9.5 19 11 16.5 11",
		"M 12 14.2 L 12 20",
		"M 8 20 L 16 20",
	},
	boat = {
		"M 3 15 L 21 15 L 18 20 L 6 20 Z",
		"M 11 15 L 11 3 L 4.5 12 L 11 12",
		"M 14 5.5 C 17 7 18.5 9.5 18.5 12 L 14 12 Z",
	},

	-- sea monster
	harpoon = {
		"M 3.5 20.5 L 18 6",
		"M 21.5 2.5 L 20 10.5 L 17.5 6.5 L 13.5 4 Z",
		"M 3 15 C 3 18.5 5.5 21 9 21",
	},

	-- controls
	close = { "M 5 5 L 19 19", "M 19 5 L 5 19" },
	left = { "M 15 5 L 8 12 L 15 19" },
	right = { "M 9 5 L 16 12 L 9 19" },
	down = { "M 12 4 L 12 20", "M 6 14 L 12 20 L 18 14" },
	plus = { "M 12 5 L 12 19", "M 5 12 L 19 12" },
	check = { "M 4 12.5 L 9.5 18 L 20 6.5" },
	swap = {
		"M 4 9 L 20 9 L 16 5",
		"M 20 15 L 4 15 L 8 19",
	},
	keep = { "M 6.5 3.5 L 17.5 3.5 L 17.5 20.5 L 12 16.5 L 6.5 20.5 Z" },
	lock = {
		"M 5 11 L 19 11 L 19 21 L 5 21 Z",
		"M 8 11 L 8 8 C 8 2.7 16 2.7 16 8 L 16 11",
	},
	sound = {
		"M 3 9 L 7 9 L 12 5 L 12 19 L 7 15 L 3 15 Z",
		"M 15.5 9 C 17 10.5 17 13.5 15.5 15",
		"M 18.5 6.5 C 21.7 9.5 21.7 14.5 18.5 17.5",
	},
	music = {
		"O 6.5 17.5 2.6",
		"O 16.5 15.5 2.6",
		"M 9.1 17.5 L 9.1 5.5 L 19.1 3.5 L 19.1 15.5",
		"M 3.5 3.5 L 20.5 20.5",
	},
	mute = {
		"M 3 9 L 7 9 L 12 5 L 12 19 L 7 15 L 3 15 Z",
		"M 16 9.5 L 21 14.5",
		"M 21 9.5 L 16 14.5",
	},

	-- sky
	sun = {
		"O 12 12 4.2",
		"M 12 2.5 L 12 4.8",
		"M 12 19.2 L 12 21.5",
		"M 2.5 12 L 4.8 12",
		"M 19.2 12 L 21.5 12",
		"M 5.3 5.3 L 6.9 6.9",
		"M 17.1 17.1 L 18.7 18.7",
		"M 5.3 18.7 L 6.9 17.1",
		"M 17.1 6.9 L 18.7 5.3",
	},
	moon = { "M 14.5 3.5 C 6.5 2.5 2 11 6 16.5 C 9.5 22 18 21.5 20.5 15 C 13.5 17.5 9.5 10 14.5 3.5 Z" },
	fullMoon = { "O 12 12 8.5", "O 9 9.5 1.7", "O 14.5 14.5 2.3" },
	rain = {
		"M 7 14.5 C 2 14.5 2 8 7 8 C 8 2.5 16 2.5 17 8 C 22 8 22 14.5 17 14.5 Z",
		"M 8.5 17.5 L 7.5 20.5",
		"M 12.5 17.5 L 11.5 20.5",
		"M 16.5 17.5 L 15.5 20.5",
	},
} :: { [string]: { string } }

type Knot = { x: number, y: number, inX: number, inY: number, outX: number, outY: number }

local function knot(x: number, y: number): Knot
	return { x = x, y = y, inX = 0, inY = 0, outX = 0, outY = 0 }
end

local function circle(x: number, y: number, r: number): { Knot }
	local k = r * KAPPA
	return {
		{ x = x, y = y - r, inX = -k, inY = 0, outX = k, outY = 0 },
		{ x = x + r, y = y, inX = 0, inY = -k, outX = 0, outY = k },
		{ x = x, y = y + r, inX = k, inY = 0, outX = -k, outY = 0 },
		{ x = x - r, y = y, inX = 0, inY = k, outX = 0, outY = -k },
	}
end

-- Turns one stroke into knots with handles relative to their own point.
local function parse(path: string): ({ Knot }, boolean)
	local tokens = string.split(path, " ")
	local index = 1
	local function number(): number
		index += 1
		return tonumber(tokens[index]) :: number
	end
	local knots: { Knot } = {}
	while index <= #tokens do
		local command = tokens[index]
		if command == "O" then
			return circle(number(), number(), number()), true
		elseif command == "Z" then
			return knots, true
		elseif command == "C" then
			local last = knots[#knots]
			last.outX, last.outY = number() - last.x, number() - last.y
			local x2, y2 = number(), number()
			local point = knot(number(), number())
			point.inX, point.inY = x2 - point.x, y2 - point.y
			table.insert(knots, point)
		else
			table.insert(knots, knot(number(), number()))
		end
		index += 1
	end
	return knots, false
end

local cache = {} :: { [string]: { { points: { Path2DControlPoint }, closed: boolean } } }

-- Control points for every stroke of an icon, ready for Path2D:SetControlPoints.
function Icons.strokes(kind: string)
	local ready = cache[kind]
	if not ready then
		ready = {}
		for _, path in Icons.paths[kind] do
			local knots, closed = parse(path)
			local points = {}
			for _, k in knots do
				table.insert(
					points,
					Path2DControlPoint.new(
						UDim2.fromScale(k.x / 24, k.y / 24),
						UDim2.fromScale(k.inX / 24, k.inY / 24),
						UDim2.fromScale(k.outX / 24, k.outY / 24)
					)
				)
			end
			table.insert(ready, { points = points, closed = closed })
		end
		cache[kind] = ready
	end
	return ready
end

return Icons
