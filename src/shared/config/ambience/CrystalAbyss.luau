local rgb = Color3.fromRGB

return {
	-- An endless violet dusk: the clock stands still here (darkness over 0.9), so the aurora is always out.
	surface = {
		ambient = rgb(92, 84, 118),
		outdoor = rgb(124, 112, 158),
		brightness = 3,
		fogColor = rgb(160, 122, 176),
		fogDecay = rgb(84, 62, 132),
		fogDensity = 0.3,
		haze = 2.4,
		glare = 0,
		waterColor = rgb(48, 42, 78),
		waterTransparency = 0.3,
		tint = rgb(255, 244, 250),
		saturation = -0.08,
		contrast = 0.1,
		bloom = 0.5,
		rays = 0.02,
		clouds = 0.55,
		cloudDensity = 0.5,
		cloudColor = rgb(150, 116, 164),
		darkness = 0.95,
	},
	deep = {
		ambient = rgb(158, 150, 184),
		outdoor = rgb(158, 150, 184),
		brightness = 0,
		fogColor = rgb(48, 40, 78),
		fogDecay = rgb(20, 16, 38),
		fogDensity = 0.26,
		haze = 0,
		glare = 0,
		waterColor = rgb(62, 58, 92),
		waterTransparency = 0.75, -- black, but clear enough for the reflection and the drowned crystals
		tint = rgb(248, 244, 255),
		saturation = -0.06,
		contrast = 0.05,
		bloom = 0.45,
		clouds = 0,
		darkness = 1,
	},
}
