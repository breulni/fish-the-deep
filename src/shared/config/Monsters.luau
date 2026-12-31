-- Sea monsters: now and then one takes the line instead of a fish, and the angler has to fight to stay on dry land.
-- One per zone. mesh is a model from assets/Fish, dressed in its own colours so it never gives a secret fish away.
local Monsters = {}

Monsters.FIRST_AT = 8 -- catches before the very first monster, which then comes for certain
Monsters.QUIET = 12 -- bites after a monster in which no new one can come
Monsters.CHANCE = 1 / 14 -- per bite after that
Monsters.LATEST = 40 -- the longest anybody ever waits, in bites
Monsters.FIRST_WIN_BAIT = 3 -- Radiant Bait for the first win over each monster

local rgb = Color3.fromRGB

-- length: longest side in studs. rise: height of its middle above the water. rear: degrees it leans back at rest.
-- gap: how far from the angler its middle stops when it comes down (9 for a long neck).
-- bow: which part of the way to the angler it lies while it is open (0.35, less for a head that sticks out far).
-- health, windup, rest, open (in steps of 1/60 s) and combo go into MonsterSim.
Monsters.ORDER = { "Stormneck", "Reefbreaker", "Thornback", "NightMaw", "CrownWyrm" }
Monsters.defs = {
	Stormneck = {
		name = "Stormneck",
		zone = "SunnyShallows",
		mesh = "RainbowRift",
		length = 38,
		rise = 13,
		rear = 0,
		skin = rgb(120, 146, 168),
		glow = rgb(120, 200, 255),
		min = 900,
		max = 2400,
		title = "Storm Tamer",
		text = "It comes up when the harbour is too quiet.",
		health = 110,
		windup = 66,
		rest = 78,
		open = 112,
		combo = 0,
	},
	Reefbreaker = {
		name = "Reefbreaker",
		zone = "CoralReef",
		mesh = "ShadeStalker",
		length = 38,
		rise = 6.5,
		rear = 48,
		gap = 25,
		skin = rgb(178, 164, 158),
		glow = rgb(255, 150, 110),
		min = 1500,
		max = 4200,
		title = "Breaker Beater",
		text = "It broke the wreck. Then the rocks around it.",
		health = 125,
		windup = 62,
		rest = 72,
		open = 108,
		combo = 0.15,
	},
	Thornback = {
		name = "Old Thornback",
		zone = "KelpForest",
		mesh = "GreenWhisper",
		length = 40,
		rise = 12.5,
		rear = 0,
		gap = 27,
		bow = 0,
		skin = rgb(150, 150, 110),
		glow = rgb(190, 255, 120),
		min = 2600,
		max = 7000,
		title = "Thorn Breaker",
		text = "Half of the forest grows on its back.",
		health = 145,
		windup = 58,
		rest = 68,
		open = 104,
		combo = 0.28,
	},
	NightMaw = {
		name = "Night Maw",
		zone = "MidnightTrench",
		mesh = "MoonMaw",
		length = 34,
		rise = 7,
		rear = 14,
		gap = 23,
		bow = -0.1,
		skin = rgb(130, 126, 176),
		glow = rgb(150, 170, 255),
		min = 5200,
		max = 14000,
		title = "Maw Survivor",
		text = "The light is friendly. The rest is not.",
		health = 175,
		windup = 53,
		rest = 63,
		open = 100,
		combo = 0.38,
	},
	CrownWyrm = {
		name = "Crown Wyrm",
		zone = "CrystalAbyss",
		mesh = "CrystalWyrm",
		length = 44,
		rise = 15.5,
		rear = 0,
		gap = 33,
		bow = -0.15,
		skin = rgb(158, 128, 206),
		glow = rgb(200, 130, 255),
		min = 9000,
		max = 26000,
		title = "Wyrm Slayer",
		text = "It was here before the water.",
		health = 205,
		windup = 48,
		rest = 58,
		open = 96,
		combo = 0.48,
	},
} :: { [string]: any }

Monsters.byZone = {} :: { [string]: string }
for _, id in Monsters.ORDER do
	Monsters.byZone[Monsters.defs[id].zone] = id
end

return Monsters
