-- Aquarium numbers and looks. Everything here is cosmetic: more room and prettier tanks, never better fishing.
local Aquarium = {}

Aquarium.MAX_SLOTS = 24
Aquarium.START_SLOTS = 4
Aquarium.TANKS = 8 -- one per player in a server

local FIRST_PRICE = 400
local LAST_PRICE = 60000

-- Coins for the next slot when you own this many; nil when the aquarium is full.
function Aquarium.slotPrice(slots: number): number?
	if slots >= Aquarium.MAX_SLOTS then
		return nil
	end
	local step = math.max(slots - Aquarium.START_SLOTS, 0)
	local last = Aquarium.MAX_SLOTS - 1 - Aquarium.START_SLOTS
	local raw = FIRST_PRICE * (LAST_PRICE / FIRST_PRICE) ^ (step / last)
	-- Two leading digits, so prices read easily.
	local unit = 10 ^ (math.floor(math.log10(raw)) - 1)
	return math.floor(raw / unit + 0.5) * unit
end

local function theme(name: string, price: number?, water, sand, plant, coral, glow, trim)
	local function rgb(c)
		return Color3.fromRGB(c[1], c[2], c[3])
	end
	return {
		name = name,
		price = price,
		colours = {
			water = rgb(water), -- backdrop
			sand = rgb(sand),
			plant = rgb(plant),
			coral = rgb(coral),
			glow = rgb(glow), -- light and neon strips
			trim = rgb(trim), -- frame and plinth
		},
	}
end

Aquarium.THEMES = { "Lagoon", "Reef", "Kelp", "Midnight", "Palace" }

-- A price of 0 is owned from the start; no price means it comes with the Grand Aquarium.
Aquarium.themes = {
	Lagoon = theme(
		"Lagoon",
		0,
		{ 24, 116, 160 },
		{ 236, 214, 160 },
		{ 70, 196, 130 },
		{ 255, 140, 120 },
		{ 110, 235, 240 },
		{ 236, 244, 248 }
	),
	Reef = theme(
		"Reef",
		3000,
		{ 58, 66, 148 },
		{ 248, 206, 184 },
		{ 255, 112, 150 },
		{ 255, 176, 60 },
		{ 255, 150, 190 },
		{ 255, 190, 170 }
	),
	Kelp = theme(
		"Kelp",
		12000,
		{ 18, 74, 60 },
		{ 160, 142, 100 },
		{ 120, 178, 52 },
		{ 222, 190, 76 },
		{ 170, 255, 130 },
		{ 122, 92, 62 }
	),
	Midnight = theme(
		"Midnight",
		40000,
		{ 10, 14, 40 },
		{ 62, 66, 98 },
		{ 60, 110, 255 },
		{ 190, 90, 255 },
		{ 90, 160, 255 },
		{ 44, 48, 78 }
	),
	Palace = theme(
		"Palace",
		nil,
		{ 52, 24, 98 },
		{ 250, 238, 214 },
		{ 180, 130, 255 },
		{ 120, 235, 255 },
		{ 255, 214, 110 },
		{ 240, 196, 80 }
	),
}

return Aquarium
