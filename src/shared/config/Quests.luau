-- Story quests (played in this order) and the numbers behind the repeatable hunts.
-- Counted kinds (catch, sell, earn, mutation) start at 0 when the quest starts. The other kinds look at what the
-- player already has, so buying something early never blocks the story.
local Quests = {}

local function quest(kind: string, goal: number, text: string, hint: string, reward: any, extra: any?)
	local result = { kind = kind, goal = goal, text = text, hint = hint, reward = reward }
	for key, value in extra or {} do
		(result :: any)[key] = value
	end
	return result
end

-- The first rewards plus a handful of common fish must pay for the Coral Rod (250, you start with 100).
Quests.story = {
	quest("catch", 1, "Catch your first fish", "Tap Cast and aim at the water.", { coins = 30 }),
	quest("catch", 3, "Catch 3 fish", "Keep the fish inside the bar.", { coins = 50 }),
	quest("sell", 3, "Sell 3 fish", "Walk to the Fish Market.", { coins = 60, baits = { Shrimp = 5 } }),
	quest(
		"rod",
		1,
		"Buy the Coral Rod",
		"Open the shop. It costs 250 coins.",
		{ coins = 50, xp = 30, baits = { Shrimp = 5 } },
		{ rod = "Coral" }
	),
	quest("catch", 10, "Catch 10 fish", "A better rod gets bites faster.", { coins = 100, xp = 40 }),
	quest(
		"bag",
		2,
		"Buy a bigger bag",
		"The Fisher Bag holds 35 fish.",
		{ coins = 100, baits = { Lucky = 1 } }
	),
	quest(
		"catch",
		2,
		"Catch 2 uncommon or better fish",
		"About 1 in 3 fish is uncommon or better.",
		{ coins = 80, xp = 40 },
		{ rarity = "uncommon" }
	),
	quest("level", 3, "Reach fisher level 3", "Every catch gives experience.", { coins = 150 }),
	quest("earn", 400, "Sell fish for 400 coins", "Heavy fish are worth more.", { coins = 150, xp = 60 }),
	quest(
		"catch",
		1,
		"Catch a rare fish",
		"Lucky Bait helps.",
		{ coins = 250, baits = { Lucky = 2 } },
		{ rarity = "rare" }
	),
	quest("level", 5, "Reach fisher level 5", "New species give extra experience.", { coins = 300 }),
	quest("boat", 1, "Buy a boat", "The Little Skiff costs 500 coins.", { coins = 400, xp = 80 }),
	quest(
		"zone",
		1,
		"Unlock Coral Reef",
		"Open the map. It costs 2,000 coins.",
		{ coins = 500, baits = { Lucky = 2 } },
		{ zone = "CoralReef" }
	),
	quest(
		"catch",
		10,
		"Catch 10 fish in Coral Reef",
		"Reef fish sell for double.",
		{ coins = 800, xp = 120 },
		{
			zone = "CoralReef",
		}
	),
	quest(
		"rod",
		1,
		"Buy the Tidecaller rod",
		"It lands much heavier fish.",
		{ coins = 600, baits = { Shrimp = 10 } },
		{ rod = "Tidecaller" }
	),
	quest("species", 15, "Find 15 species", "Check the book for missing fish.", {
		coins = 1500,
		baits = { Lucky = 3 },
	}),
	quest(
		"catch",
		1,
		"Catch an epic fish",
		"Deeper zones have more epic fish.",
		{ coins = 2000, xp = 200 },
		{ rarity = "epic" }
	),
	quest(
		"zone",
		1,
		"Unlock Kelp Forest",
		"You need level 12 and 12,000 coins.",
		{ coins = 2000, baits = { Lucky = 3 } },
		{ zone = "KelpForest" }
	),
	quest("level", 15, "Reach fisher level 15", "Fish in your deepest zone.", { coins = 3000 }),
	quest(
		"zone",
		1,
		"Unlock Midnight Trench",
		"You need level 22 and 60,000 coins.",
		{ coins = 8000, baits = { Lucky = 5 } },
		{ zone = "MidnightTrench" }
	),
	quest("mutation", 1, "Catch a mutated fish", "Lucky Bait doubles the chance.", {
		coins = 8000,
		baits = { Radiant = 2 },
	}),
	quest("level", 30, "Reach fisher level 30", "The Trench gives a lot of experience.", { coins = 15000 }),
	quest(
		"zone",
		1,
		"Unlock Crystal Abyss",
		"You need level 35 and 300,000 coins.",
		{ coins = 30000, baits = { Radiant = 3 } },
		{ zone = "CrystalAbyss" }
	),
	quest("catch", 10, "Catch 10 fish in Crystal Abyss", "Take the diving bell too.", { coins = 50000 }, {
		zone = "CrystalAbyss",
	}),
	quest(
		"catch",
		1,
		"Catch a legendary fish",
		"Radiant Bait helps a lot.",
		{ coins = 100000, baits = { Radiant = 5 } },
		{ rarity = "legendary" }
	),
	-- Last on purpose: a full page needs the secret fish, which may take very long.
	quest("page", 1, "Complete a zone page", "Catch all 12 species of one zone.", {
		coins = 100000,
		baits = { Radiant = 10 },
	}),
}

Quests.HUNT_SLOTS = 3
Quests.SWAP_SECONDS = 300 -- pause between two swapped hunts
-- A hunt pays this share of what the fish caught along the way are worth.
Quests.HUNT_SHARE = 0.3
Quests.HUNT_MAX_EFFORT = 60 -- expected casts that still count towards the reward
Quests.RARITY_GOALS = { common = 8, uncommon = 4, rare = 2, epic = 1 }
Quests.EPIC_AFTER = 40 -- catches before a hunt may ask for an epic fish
Quests.MUTATION_AFTER = 30 -- catches before a hunt may ask for a mutation

return Quests
