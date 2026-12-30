-- Colours of the boats per role. The joinery in assets carries the role ("main", "trim", "deck", ...) and a small
-- shade per plank. A skin replaces main, trim and glow; wood, rope and metal stay what they are.
local Paint = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Too thin or too bright for a shadow.
Paint.NO_SHADOW = { rope = true, net = true, glow = true, glass = true }

local SHARED = {
	tar = rgb(44, 38, 36),
	iron = rgb(60, 54, 52),
	steel = rgb(170, 176, 180),
	brass = rgb(158, 118, 62),
	varnish = rgb(110, 60, 36),
	rope = rgb(160, 134, 96),
	canvas = rgb(164, 152, 126),
	net = rgb(84, 88, 66),
	rubber = rgb(32, 32, 34),
	glass = rgb(158, 190, 194),
	glow = rgb(255, 190, 104),
}

local BOATS = {
	Skiff = { main = rgb(128, 106, 82), trim = rgb(98, 76, 56), deck = rgb(146, 126, 102) },
	ReefRunner = { main = rgb(224, 218, 202), trim = rgb(34, 84, 92), deck = rgb(178, 144, 104) },
	KelpCutter = { main = rgb(46, 74, 58), trim = rgb(122, 88, 56), deck = rgb(126, 102, 78) },
	AbyssCruiser = {
		main = rgb(38, 40, 50),
		trim = rgb(166, 126, 82),
		deck = rgb(112, 84, 60),
		tar = rgb(66, 30, 28),
		iron = rgb(62, 64, 72),
	},
}

-- shade -1 is black, 1 is white.
function Paint.shade(color: Color3, shade: number?): Color3
	local s = shade or 0
	return color:Lerp(if s < 0 then Color3.new() else Color3.new(1, 1, 1), math.abs(s))
end

-- skin = { main, trim, glow } or nil.
function Paint.colors(boatId: string, skin: { Color3 }?): { [string]: Color3 }
	local colors = table.clone(SHARED)
	for role, color in BOATS[boatId] do
		colors[role] = color
	end
	if skin then
		colors.main, colors.trim, colors.glow = skin[1], skin[2], skin[3]
	end
	return colors
end

return Paint
