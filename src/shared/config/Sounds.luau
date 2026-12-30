-- Every sound in the game. All are free on Roblox: `source` says who published it. Pro Sound Effects and APM
-- are Roblox's licensed audio partners; rbxasset files ship with the client. length trims a long clip.
local Sounds = {}

local function asset(id: number): string
	return "rbxassetid://" .. id
end

local PSE, APM, BUILT_IN = "ProSoundEffects (Creator Store)", "APMOfficial (Creator Store)", "Roblox built-in"
local TICK = "rbxasset://sounds/volume_slider.ogg"

Sounds.effects = {
	cast = { id = asset(9120669145), source = PSE, volume = 0.45, speed = 1.15 }, -- Whip Swish 3
	splash = { id = asset(9125702803), source = PSE, volume = 0.5 }, -- Mud Puddle Splash 13
	splashBig = { id = asset(9117823374), source = PSE, volume = 0.6 }, -- Pool Jumps Splashes 4
	escape = { id = asset(9119293555), source = PSE, volume = 0.7, speed = 0.7 }, -- Small Splash Fountain 1
	bite = { id = asset(9113421363), source = PSE, volume = 0.6, speed = 1.3, length = 1.2 }, -- Bell Rings 10
	coin = { id = asset(9113421363), source = PSE, volume = 0.3, speed = 2.4, length = 0.18 }, -- Bell Rings 10
	reelClick = { id = TICK, source = BUILT_IN, volume = 0.35, speed = 1.7 },
	click = { id = TICK, source = BUILT_IN, volume = 0.5, speed = 1.2 },

	common = { id = asset(1841173427), source = APM, volume = 0.3, speed = 1.1, length = 1.4 }, -- Magical (c)
	uncommon = { id = asset(1841173427), source = APM, volume = 0.4, speed = 1.2, length = 2.4 }, -- Magical (c)
	rare = { id = asset(9044739323), source = APM, volume = 0.45 }, -- Sugar Crash (sting)
	epic = { id = asset(1841173594), source = APM, volume = 0.55, length = 5 }, -- Magical (k)
	legendary = { id = asset(9045751375), source = APM, volume = 0.6 }, -- 1812 Overture (sting b)
	secret = { id = asset(1836860398), source = APM, volume = 0.65 }, -- Winning Spirit
	newSpecies = { id = asset(9048757954), source = APM, volume = 0.5 }, -- White Owl, tag 2
	levelUp = { id = asset(9042409054), source = APM, volume = 0.5 }, -- Day Of The Election Sting 2
}

Sounds.loops = {
	sea = { id = asset(9120570701), source = PSE, volume = 0.18 }, -- Water Lap Active 1
	rain = { id = asset(9112856553), source = PSE, volume = 0.3 }, -- Rain On Window 3
}

Sounds.music = {
	shallows = { id = asset(1839578771), source = APM, volume = 0.22 }, -- Charming View Ukulele
	reef = { id = asset(9039994116), source = APM, volume = 0.2 }, -- Good Times Ahead
	kelp = { id = asset(1839737699), source = APM, volume = 0.22 }, -- Softhearted
	trench = { id = asset(9038128309), source = APM, volume = 0.25 }, -- Into The Void Drone Mix
	abyss = { id = asset(1838788988), source = APM, volume = 0.22 }, -- Underneath the Cosmos
}

-- zoneId -> music at the surface and, where there is one, in the deep area.
Sounds.zones = {
	SunnyShallows = { surface = "shallows" },
	CoralReef = { surface = "reef" },
	KelpForest = { surface = "kelp" },
	MidnightTrench = { surface = "kelp", deep = "trench" },
	CrystalAbyss = { surface = "trench", deep = "abyss" },
}

return Sounds
