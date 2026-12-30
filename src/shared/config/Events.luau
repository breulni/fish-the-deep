-- Server events, weather and day length. luck is extra percent on rare and better, bite multiplies waiting time.
local Events = {}

Events.DAY_SECONDS = 600 -- one full day and night; the night takes 240 seconds of it
Events.NIGHT_SECONDS = 240
Events.FULL_MOON_EVERY = 3 -- every third night
Events.RAIN_CHANCE = 0.35
Events.RAIN_BLOCK_SECONDS = 150 -- a shower lasts one block and is always followed by a dry one
Events.GAP_SECONDS = 240 -- quiet time between two events
Events.FIRST_EVENT_SECONDS = 150 -- a new server shows its first event a bit sooner
Events.FULL_MOON_LUCK = 15

Events.ORDER = { "Migration", "GiantShadow", "GlowTide" }
Events.defs = {
	Migration = {
		name = "Great Migration",
		seconds = 150,
		luck = 25,
		bite = 0.6,
		text = "Thousands of fish pass through %s! Bites come much faster.",
	},
	GiantShadow = {
		name = "Giant Shadow",
		seconds = 120,
		luck = 75,
		bite = 1,
		text = "Something huge swims below %s! Rare fish follow it.",
	},
	GlowTide = {
		name = "Glow Tide",
		seconds = 150,
		luck = 25,
		bite = 0.85,
		mutation = 3,
		text = "The water glows in %s! Mutations are 3x as likely.",
	},
}

return Events
