-- Mutations multiply the sale value. Chances are per catch, before bait.
local Mutations = {}

Mutations.ORDER = { "Albino", "Golden", "Crystal", "Abyssal" }

-- Albino and Golden share the 1 in 200 from GAME.md (60/40). deepOnly: only in zones with deep = true.
Mutations.defs = {
	Albino = { name = "Albino", multiplier = 3, chance = 0.6 / 200, color = Color3.fromRGB(255, 244, 248) },
	Golden = { name = "Golden", multiplier = 5, chance = 0.4 / 200, color = Color3.fromRGB(255, 200, 40) },
	Crystal = { name = "Crystal", multiplier = 10, chance = 1 / 1000, color = Color3.fromRGB(120, 240, 255) },
	Abyssal = {
		name = "Abyssal",
		multiplier = 25,
		chance = 1 / 5000,
		color = Color3.fromRGB(120, 40, 220),
		deepOnly = true,
	},
}

return Mutations
