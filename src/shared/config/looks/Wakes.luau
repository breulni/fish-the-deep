-- The trail behind a boat, see config/Skins for the fields. colors: trail near the boat, trail far away, spray.
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

return {
	{
		id = "SoftBubbles",
		name = "Soft Bubbles",
		coins = 1500,
		colors = { rgb(196, 232, 240), rgb(150, 206, 226), rgb(236, 250, 255) },
		emission = 0.1,
	},
	{
		id = "GreenGlow",
		name = "Living Light",
		need = { kind = "catches", n = 200 },
		colors = { rgb(110, 255, 206), rgb(40, 140, 190), rgb(180, 255, 226) },
		emission = 0.8,
		text = "Plankton lights up behind the boat.",
	},
	{
		id = "RoseWater",
		name = "Rose Water",
		coins = 5000,
		colors = { rgb(232, 158, 164), rgb(196, 110, 132), rgb(255, 214, 214) },
		emission = 0.15,
	},
	{
		id = "SunsetTrail",
		name = "Sunset Trail",
		coins = 12000,
		colors = { rgb(255, 178, 102), rgb(206, 84, 88), rgb(255, 222, 160) },
		emission = 0.35,
	},
	{
		id = "StormFoam",
		name = "Storm Foam",
		need = { kind = "level", n = 25 },
		colors = { rgb(120, 138, 158), rgb(60, 72, 92), rgb(200, 226, 255) },
		emission = 0.1,
	},
	{
		id = "Moonlight",
		name = "Moonlight",
		coins = 30000,
		colors = { rgb(190, 206, 246), rgb(96, 116, 190), rgb(232, 240, 255) },
		emission = 0.55,
	},
	{
		id = "GoldDust",
		name = "Gold Dust",
		coins = 80000,
		colors = { rgb(255, 214, 118), rgb(196, 134, 44), rgb(255, 240, 180) },
		emission = 0.6,
	},
	{
		id = "InkTrail",
		name = "Ink Trail",
		need = { kind = "monster", of = "NightMaw", n = 1 },
		colors = { rgb(34, 24, 52), rgb(14, 10, 24), rgb(150, 100, 230) },
		emission = 0,
		text = "Black ink spreads behind the boat.",
	},
	{
		id = "EmberWake",
		name = "Ember Wake",
		coins = 130000,
		colors = { rgb(255, 136, 52), rgb(140, 30, 18), rgb(255, 206, 120) },
		emission = 0.85,
		text = "The water seems to burn.",
	},
	{
		id = "RoyalViolet",
		name = "Royal Violet",
		need = { kind = "species", n = 35 },
		colors = { rgb(186, 116, 255), rgb(84, 48, 170), rgb(230, 200, 255) },
		emission = 0.7,
	},
	{
		id = "FrostTrail",
		name = "Frost Trail",
		coins = 180000,
		colors = { rgb(214, 244, 255), rgb(120, 190, 236), rgb(255, 255, 255) },
		emission = 0.65,
	},
	{
		id = "Stardust",
		name = "Stardust",
		need = { kind = "gifts", n = 21 },
		colors = { rgb(250, 232, 190), rgb(116, 100, 220), rgb(255, 250, 230) },
		emission = 0.9,
	},
	{
		id = "RainbowTide",
		name = "Rainbow Tide",
		coins = 400000,
		colors = { rgb(255, 104, 104), rgb(110, 110, 255), rgb(255, 255, 255) },
		cycle = {
			main = {
				rgb(255, 104, 104),
				rgb(255, 196, 90),
				rgb(120, 230, 130),
				rgb(96, 200, 255),
				rgb(160, 120, 255),
				rgb(255, 120, 220),
			},
		},
		seconds = 6,
		emission = 0.7,
		text = "Runs through every colour.",
	},
}
