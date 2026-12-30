local rgb = Color3.fromRGB

return {
	-- An endless violet dusk: the clock stands still here (darkness over 0.9), so the aurora is always out.
	surface = {
		ambient = rgb(58, 52, 82),
		outdoor = rgb(92, 82, 128),
		brightness = 2.2,
		fogColor = rgb(104, 88, 140),
		fogDecay = rgb(44, 34, 78),
		fogDensity = 0.3,
		haze = 2.2,
		glare = 0,
		waterColor = rgb(24, 20, 48),
		waterTransparency = 0.3,
		tint = rgb(244, 238, 255),
		saturation = 0,
		contrast = 0.12,
		bloom = 0.5,
		rays = 0.02,
		clouds = 0.52,
		cloudDensity = 0.5,
		cloudColor = rgb(112, 92, 150),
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
