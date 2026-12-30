-- Looks for rods and boats. Only paint: a skin never changes speed, bites or odds. Every skin can also be
-- bought with coins. colors are main (paint), trim (rails or fittings) and glow (lamps).
local Skins = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

Skins.ROD = { "CoralCandy", "MoonSilver", "LavaVein", "Starlight" }
Skins.BOAT = { "SunsetStripe", "PirateNight", "GlowWhale", "RoyalPearl" }

Skins.defs = {
	CoralCandy = {
		kind = "rod",
		name = "Coral Candy",
		coins = 15000,
		colors = { rgb(176, 84, 84), rgb(214, 190, 164), rgb(232, 160, 140) },
	},
	MoonSilver = {
		kind = "rod",
		name = "Moon Silver",
		coins = 45000,
		colors = { rgb(190, 198, 208), rgb(64, 72, 92), rgb(196, 214, 232) },
	},
	LavaVein = {
		kind = "rod",
		name = "Lava Vein",
		coins = 120000,
		colors = { rgb(40, 32, 32), rgb(156, 66, 34), rgb(255, 128, 52) },
	},
	Starlight = {
		kind = "rod",
		name = "Starlight",
		coins = 300000,
		colors = { rgb(30, 32, 66), rgb(204, 172, 104), rgb(168, 156, 240) },
	},
	SunsetStripe = {
		kind = "boat",
		name = "Sunset Stripe",
		coins = 20000,
		colors = { rgb(142, 70, 48), rgb(222, 186, 128), rgb(255, 176, 98) },
	},
	PirateNight = {
		kind = "boat",
		name = "Pirate Night",
		coins = 60000,
		colors = { rgb(34, 33, 38), rgb(126, 34, 36), rgb(255, 128, 72) },
	},
	GlowWhale = {
		kind = "boat",
		name = "Glow Whale",
		coins = 150000,
		colors = { rgb(30, 56, 84), rgb(88, 152, 150), rgb(120, 226, 214) },
	},
	RoyalPearl = {
		kind = "boat",
		name = "Royal Pearl",
		coins = 350000,
		colors = { rgb(228, 222, 214), rgb(190, 148, 76), rgb(255, 214, 150) },
	},
}

return Skins
