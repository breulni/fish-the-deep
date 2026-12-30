-- The 7 day gift and the daily quest. Coins are multiplied by the value of the best zone the player has open,
-- so the gift stays worth picking up later on.
local Daily = {}

Daily.rewards = {
	{ coins = 100 },
	{ coins = 150, baits = { Shrimp = 5 } },
	{ coins = 250 },
	{ coins = 350, baits = { Lucky = 1 } },
	{ coins = 500, baits = { Shrimp = 10 } },
	{ coins = 700, baits = { Lucky = 2 } },
	{ coins = 1000, baits = { Radiant = 3 } },
}

-- One per day, the same for everyone; all of them can be done with the starter rod in Sunny Shallows.
-- kind: catch (rarity or minKg optional), sell (fish), earn (coins).
Daily.quests = {
	{ kind = "catch", goal = 10, text = "Catch 10 fish" },
	{ kind = "catch", goal = 3, text = "Catch 3 uncommon or better fish", rarity = "uncommon" },
	{ kind = "sell", goal = 12, text = "Sell 12 fish" },
	{ kind = "catch", goal = 4, text = "Catch 4 fish of 1 kg or more", minKg = 1 },
	{ kind = "earn", goal = 300, text = "Sell fish for 300 coins" },
	{ kind = "catch", goal = 15, text = "Catch 15 fish" },
	{ kind = "catch", goal = 1, text = "Catch a rare or better fish", rarity = "rare" },
}

Daily.QUEST_COINS = 200
Daily.QUEST_XP = 40
Daily.QUEST_BAITS = { Lucky = 1 }

return Daily
