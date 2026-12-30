-- Rarity order, look, base value in Sunny Shallows, experience and how hard the fish fights.
local Rarity = {}

Rarity.ORDER = { "common", "uncommon", "rare", "epic", "legendary", "secret" }

-- fight: 0 = calm, 1 = the hardest fish in the game. Used by ReelSim.
Rarity.defs = {
	common = {
		name = "Common",
		rank = 1,
		color = Color3.fromRGB(190, 208, 222),
		valueMin = 5,
		valueMax = 15,
		xp = 6,
		fight = 0.05,
	},
	uncommon = {
		name = "Uncommon",
		rank = 2,
		color = Color3.fromRGB(92, 224, 128),
		valueMin = 20,
		valueMax = 45,
		xp = 12,
		fight = 0.18,
	},
	rare = {
		name = "Rare",
		rank = 3,
		color = Color3.fromRGB(70, 160, 255),
		valueMin = 80,
		valueMax = 180,
		xp = 30,
		fight = 0.35,
	},
	epic = {
		name = "Epic",
		rank = 4,
		color = Color3.fromRGB(190, 104, 255),
		valueMin = 350,
		valueMax = 800,
		xp = 90,
		fight = 0.5,
	},
	legendary = {
		name = "Legendary",
		rank = 5,
		color = Color3.fromRGB(255, 178, 48),
		valueMin = 2000,
		valueMax = 5000,
		xp = 300,
		fight = 0.6,
	},
	secret = {
		name = "Secret",
		rank = 6,
		color = Color3.fromRGB(255, 72, 128),
		valueMin = 15000,
		valueMax = 40000,
		xp = 1200,
		fight = 0.65,
	},
}

return Rarity
