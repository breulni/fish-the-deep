-- Looks for rods and boats. Only paint: a skin never changes speed, bites or odds. Every skin can also be
-- bought with coins. colors are main, trim and glow.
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
		colors = { rgb(255, 120, 160), rgb(255, 240, 220), rgb(255, 170, 200) },
	},
	MoonSilver = {
		kind = "rod",
		name = "Moon Silver",
		coins = 45000,
		colors = { rgb(205, 215, 240), rgb(110, 130, 190), rgb(190, 215, 255) },
	},
	LavaVein = {
		kind = "rod",
		name = "Lava Vein",
		coins = 120000,
		colors = { rgb(52, 30, 36), rgb(255, 110, 40), rgb(255, 140, 50) },
	},
	Starlight = {
		kind = "rod",
		name = "Starlight",
		coins = 300000,
		colors = { rgb(44, 32, 110), rgb(255, 224, 120), rgb(160, 130, 255) },
	},
	SunsetStripe = {
		kind = "boat",
		name = "Sunset Stripe",
		coins = 20000,
		colors = { rgb(255, 128, 74), rgb(255, 214, 120), rgb(255, 170, 90) },
	},
	PirateNight = {
		kind = "boat",
		name = "Pirate Night",
		coins = 60000,
		colors = { rgb(40, 38, 58), rgb(200, 60, 70), rgb(255, 120, 90) },
	},
	GlowWhale = {
		kind = "boat",
		name = "Glow Whale",
		coins = 150000,
		colors = { rgb(30, 70, 130), rgb(90, 240, 230), rgb(90, 240, 230) },
	},
	RoyalPearl = {
		kind = "boat",
		name = "Royal Pearl",
		coins = 350000,
		colors = { rgb(245, 238, 255), rgb(232, 190, 90), rgb(255, 220, 150) },
	},
}

return Skins
