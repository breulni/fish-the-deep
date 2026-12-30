-- Rods, baits, bags and boats. Everything here is bought with coins; the server checks price and ownership.
local Gear = {}

-- bite: multiplies the waiting time. bar: height of the reel zone (0..1). maxWeight: heaviest fish in kg.
-- Rods never change the odds.
Gear.RODS = { "Wooden", "Coral", "Tidecaller", "Kelpweave", "Trenchlight", "AbyssCrown" }
Gear.rods = {
	Wooden = { name = "Wooden Rod", price = 0, bite = 1, bar = 0.27, maxWeight = 12 },
	Coral = { name = "Coral Rod", price = 250, bite = 0.88, bar = 0.29, maxWeight = 35 },
	Tidecaller = { name = "Tidecaller", price = 1200, bite = 0.78, bar = 0.31, maxWeight = 90 },
	Kelpweave = { name = "Kelpweave Rod", price = 6000, bite = 0.68, bar = 0.325, maxWeight = 260 },
	Trenchlight = { name = "Trenchlight", price = 30000, bite = 0.59, bar = 0.34, maxWeight = 900 },
	AbyssCrown = { name = "Abyss Crown", price = 150000, bite = 0.5, bar = 0.36, maxWeight = 5000 },
}

-- luck: extra percent on rare and better. mutation: multiplies mutation chances. pack: how many you get per purchase.
-- Lucky is the only bait that is also sold for Robux; Radiant is stronger and can only be earned for free.
Gear.BAITS = { "Worm", "Shrimp", "Lucky", "Radiant" }
Gear.baits = {
	Worm = {
		name = "Wiggly Worm",
		bite = 1,
		luck = 0,
		mutation = 1,
		endless = true,
		text = "Free and endless.",
	},
	Shrimp = {
		name = "Glow Shrimp",
		bite = 0.6,
		luck = 0,
		mutation = 1,
		price = 120,
		pack = 10,
		text = "Bites come 40% faster.",
	},
	Lucky = {
		name = "Lucky Bait",
		bite = 0.85,
		luck = 50,
		mutation = 2,
		price = 1500,
		pack = 5,
		text = "+50% luck on rare or better, 2x mutation chance.",
	},
	Radiant = {
		name = "Radiant Bait",
		bite = 0.7,
		luck = 100,
		mutation = 3,
		text = "+100% luck on rare or better, 3x mutation chance. Earned with quests and daily gifts.",
	},
}

Gear.bags = {
	{ name = "Small Bag", price = 0, size = 20 },
	{ name = "Fisher Bag", price = 150, size = 35 },
	{ name = "Reef Bag", price = 900, size = 60 },
	{ name = "Kelp Crate", price = 5000, size = 100 },
	{ name = "Trench Trunk", price = 25000, size = 160 },
	{ name = "Abyss Vault", price = 120000, size = 250 },
}

-- speed in studs per second. Every boat seats four. Owning any boat is needed to unlock Coral Reef.
Gear.BOATS = { "Skiff", "ReefRunner", "KelpCutter", "AbyssCruiser" }
Gear.boats = {
	Skiff = { name = "Little Skiff", price = 500, speed = 36 },
	ReefRunner = { name = "Reef Runner", price = 5000, speed = 50 },
	KelpCutter = { name = "Kelp Cutter", price = 40000, speed = 64 },
	AbyssCruiser = { name = "Abyss Cruiser", price = 200000, speed = 80 },
}
Gear.BOAT_SEATS = 4

return Gear
