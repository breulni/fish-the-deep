-- The five zones: place in the world, price, odds and value. The sea runs from the start towards negative Z.
-- Every zone has a sea area (surface at y = 0). The two deepest zones also have a deep area, reached by diving bell.
local Zones = {}

Zones.ORDER = { "SunnyShallows", "CoralReef", "KelpForest", "MidnightTrench", "CrystalAbyss" }
Zones.SPACING = 760 -- studs between zone centres
Zones.HALF_WIDTH = 340 -- playable half size of a zone along X
Zones.DEEP_X = 1100 -- deep areas are built away from the sea, under the horizon
Zones.DEEP_Y = -300 -- water surface inside a deep area
Zones.DEEP_HALF = 160

-- odds are percentages without luck and add up to 100.
Zones.defs = {
	SunnyShallows = {
		name = "Sunny Shallows",
		index = 1,
		cost = 0,
		level = 1,
		value = 1,
		xp = 1,
		deep = false,
		odds = { common = 62, uncommon = 25, rare = 10, epic = 2.5, legendary = 0.45, secret = 0.05 },
		title = "Sunny Angler",
		pageReward = 2500,
		color = Color3.fromRGB(64, 224, 208),
		blurb = "Warm turquoise water. A good place to start.",
	},
	CoralReef = {
		name = "Coral Reef",
		index = 2,
		cost = 2000,
		level = 5,
		value = 2,
		xp = 1.6,
		deep = false,
		odds = { common = 56, uncommon = 27, rare = 12.5, epic = 3.7, legendary = 0.72, secret = 0.08 },
		title = "Reef Ranger",
		pageReward = 12000,
		color = Color3.fromRGB(255, 122, 144),
		blurb = "A colourful reef with quick fish.",
	},
	KelpForest = {
		name = "Kelp Forest",
		index = 3,
		cost = 12000,
		level = 12,
		value = 4,
		xp = 2.6,
		deep = false,
		odds = { common = 50, uncommon = 28.5, rare = 15, epic = 5.3, legendary = 1.08, secret = 0.12 },
		title = "Kelp Keeper",
		pageReward = 50000,
		color = Color3.fromRGB(110, 190, 90),
		blurb = "Twilight between giant kelp. Many fish here wake up at night.",
	},
	MidnightTrench = {
		name = "Midnight Trench",
		index = 4,
		cost = 60000,
		level = 22,
		value = 9,
		xp = 4.2,
		deep = true,
		odds = { common = 43, uncommon = 30, rare = 18.5, epic = 6.8, legendary = 1.52, secret = 0.18 },
		title = "Trench Walker",
		pageReward = 250000,
		color = Color3.fromRGB(70, 96, 255),
		blurb = "A black canyon. Only the creatures give light.",
	},
	CrystalAbyss = {
		name = "Crystal Abyss",
		index = 5,
		cost = 300000,
		level = 35,
		value = 20,
		xp = 6.5,
		deep = true,
		odds = { common = 36, uncommon = 31, rare = 21.5, epic = 9, legendary = 2.2, secret = 0.3 },
		title = "Abyss Diver",
		pageReward = 1000000,
		color = Color3.fromRGB(176, 110, 255),
		blurb = "Crystal caves at the bottom of the world.",
	},
}

function Zones.center(zoneId: string): Vector3
	return Vector3.new(0, 0, -(Zones.defs[zoneId].index - 1) * Zones.SPACING)
end

function Zones.deepCenter(zoneId: string): Vector3
	return Vector3.new(Zones.DEEP_X, Zones.DEEP_Y, Zones.center(zoneId).Z)
end

-- Which zone a position belongs to, and the height of the water there. nil when outside the playable sea.
function Zones.at(position: Vector3): (string?, number?, boolean?)
	local index = math.round(-position.Z / Zones.SPACING) + 1
	local zoneId = Zones.ORDER[index]
	if not zoneId then
		return nil
	end
	if math.abs(position.X) <= Zones.HALF_WIDTH + 40 and position.Y > -100 then
		return zoneId, 0, false
	end
	local deep = Zones.deepCenter(zoneId)
	if
		Zones.defs[zoneId].deep
		and math.abs(position.X - deep.X) <= Zones.DEEP_HALF
		and math.abs(position.Z - deep.Z) <= Zones.DEEP_HALF
		and math.abs(position.Y - deep.Y) <= 160
	then
		return zoneId, deep.Y, true
	end
	return nil
end

return Zones
