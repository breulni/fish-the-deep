-- Everything sold for Robux. id = 0 means: not created yet. The owner fills in real ids before publishing
-- (see docs/PUBLISH.md). kind "product" can be bought again and again, kind "pass" is a game pass.
-- coins: the same thing for coins, so nothing is only for paying players.
-- once: a second purchase is turned into bait (see logic/Purchases).
-- random = true: it changes odds, so it is hidden where PolicyService restricts paid random items.
local Products = {}

Products.ORDER = {
	"LuckySmall",
	"LuckyMedium",
	"LuckyLarge",
	"DoubleSell",
	"Vip",
	"GrandAquarium",
	"RodCoralCandy",
	"RodMoonSilver",
	"RodLavaVein",
	"RodStarlight",
	"BoatSunsetStripe",
	"BoatPirateNight",
	"BoatGlowWhale",
	"BoatRoyalPearl",
}

Products.defs = {
	LuckySmall = {
		name = "10 Lucky Bait",
		kind = "product",
		id = 0,
		robux = 79,
		random = true,
		grant = { baits = { Lucky = 10 } },
	},
	LuckyMedium = {
		name = "30 Lucky Bait",
		kind = "product",
		id = 0,
		robux = 199,
		random = true,
		grant = { baits = { Lucky = 30 } },
	},
	LuckyLarge = {
		name = "90 Lucky Bait",
		kind = "product",
		id = 0,
		robux = 499,
		random = true,
		grant = { baits = { Lucky = 90 } },
	},
	DoubleSell = {
		name = "2x Fish Value",
		kind = "pass",
		id = 0,
		robux = 299,
		flag = "doubleSell",
		coins = 750000,
	},
	Vip = {
		name = "VIP Title and Gold Name",
		kind = "pass",
		id = 0,
		robux = 399,
		flag = "vip",
		coins = 500000,
	},
	GrandAquarium = {
		name = "Grand Aquarium",
		kind = "product",
		id = 0,
		robux = 499,
		once = true,
		coins = 250000,
		grant = { aquariumSlots = 8, theme = "Palace" },
	},
	RodCoralCandy = {
		name = "Coral Candy Rod",
		kind = "product",
		id = 0,
		robux = 199,
		once = true,
		grant = { skin = "CoralCandy" },
	},
	RodMoonSilver = {
		name = "Moon Silver Rod",
		kind = "product",
		id = 0,
		robux = 299,
		once = true,
		grant = { skin = "MoonSilver" },
	},
	RodLavaVein = {
		name = "Lava Vein Rod",
		kind = "product",
		id = 0,
		robux = 499,
		once = true,
		grant = { skin = "LavaVein" },
	},
	RodStarlight = {
		name = "Starlight Rod",
		kind = "product",
		id = 0,
		robux = 799,
		once = true,
		grant = { skin = "Starlight" },
	},
	BoatSunsetStripe = {
		name = "Sunset Stripe Boat",
		kind = "product",
		id = 0,
		robux = 199,
		once = true,
		grant = { skin = "SunsetStripe" },
	},
	BoatPirateNight = {
		name = "Pirate Night Boat",
		kind = "product",
		id = 0,
		robux = 299,
		once = true,
		grant = { skin = "PirateNight" },
	},
	BoatGlowWhale = {
		name = "Glow Whale Boat",
		kind = "product",
		id = 0,
		robux = 499,
		once = true,
		grant = { skin = "GlowWhale" },
	},
	BoatRoyalPearl = {
		name = "Royal Pearl Boat",
		kind = "product",
		id = 0,
		robux = 799,
		once = true,
		grant = { skin = "RoyalPearl" },
	},
}

return Products
