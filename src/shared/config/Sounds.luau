-- Every sound in the game. Only audio published by Roblox itself or by its licensed partners Pro Sound Effects and
-- APM Music, free to use in any experience. Never add an upload of an ordinary user.
-- `level` is how loud the recording itself is, measured in Studio with GetWaveformAsync (loops: RMS of the whole
-- clip, shots: loudest 0.1 second). Sounds below only say how loud they should come out, so quiet and loud
-- recordings end up in balance without anybody turning knobs per file.
local Sounds = {}

local PSE, APM, RBX = "ProSoundEffects", "APMOfficial", "Roblox"

export type File = { id: string, title: string, by: string, seconds: number, level: number }

local function file(id: number, by: string, title: string, seconds: number, level: number): File
	return { id = "rbxassetid://" .. id, title = title, by = by, seconds = seconds, level = level }
end

Sounds.files = {
	-- Water
	lap = file(9120571336, PSE, "Water Lap Glugs 1", 27.0, 0.0096),
	lapDeep = file(9120571364, PSE, "Water Lap Deep Glugs 2", 57.8, 0.0184),
	lagoon = file(9120572579, PSE, "Water Lap Small Waves 2", 41.1, 0.0068),
	rolling = file(9120621776, PSE, "Waves Rolling 2", 33.1, 0.0087),
	openSea = file(9112865277, PSE, "Sailboat Wake 3 (middle of the ocean)", 65.7, 0.0408),
	marina = file(9112828759, PSE, "Marina Ambience 1", 46.0, 0.0023),
	underwater = file(9112889917, PSE, "Underwater Ambience 1", 59.4, 0.0032),
	-- Air and life
	gullsFar = file(9112870701, PSE, "Seagulls 2", 41.7, 0.0019),
	lake = file(9112761578, PSE, "Convict Lake 2", 44.8, 0.004),
	forest = file(9112781689, PSE, "Forest Ambience 2", 56.7, 0.0008),
	crickets = file(9112763273, PSE, "Crickets And Frogs 1", 36.0, 0.0072),
	frogs = file(9112809528, PSE, "Jungle Frogs 4", 43.2, 0.0034),
	howl = file(9118747853, PSE, "Rumble Ambience Interior Wind Turbo Shaft 5", 40.1, 0.0227),
	-- Rain
	rainWater = file(9112854469, PSE, "Rain On Water 1", 61.0, 0.0305),
	rainHeavy = file(9112855479, PSE, "Rain On Water 3", 47.2, 0.0316),
	rainWindow = file(9112856553, PSE, "Rain On Window 3", 63.0, 0.0061),
	-- Steel and depth
	refinery = file(9112839913, PSE, "Oil Refinery Ambience 2", 36.8, 0.0614),
	hollow = file(9112795571, PSE, "Hollow Rumble 2", 76.8, 0.0668),
	eerie = file(9112775175, PSE, "Eerie Ambience 1", 56.0, 0.0293),
	trickle = file(9120505101, PSE, "Water Cave Trickle Thin Into Small Puddles 4", 19.2, 0.0008),
	chimes = file(9120750072, PSE, "Wind Chimes 2", 31.1, 0.0032),
	harmonic = file(9125601864, PSE, "Heavenly Harmonic Presence", 36.0, 0.0822),
	-- Boats and stalls
	bowWash = file(9126173812, PSE, "Water Cutting Sailboat Maneuvers Bow Wash", 25.5, 0.0341),
	sternWash = file(9112871350, PSE, "Ship Stern Wash 2", 45.2, 0.0729),
	diesel = file(9112750624, PSE, "Bow Wash Slow Trolling Speed 2 (diesel boat)", 52.1, 0.0363),
	flag = file(9114461415, PSE, "Flag Flapping 1", 7.2, 0.0031),

	-- Details
	gull1 = file(9118858279, PSE, "Seagull Squawks 1", 5.97, 0.0365),
	gull2 = file(9118858265, PSE, "Seagull Squawks 2", 5.19, 0.0305),
	gull3 = file(9118858259, PSE, "Seagull Squawks 3", 3.53, 0.0324),
	buoy = file(9113804401, PSE, "Church Bell Soft Clanking Hits 2", 4.18, 0.0956),
	creak1 = file(9114835426, PSE, "House Creaks 3", 7.51, 0.0048),
	creak2 = file(9114839778, PSE, "House Creaks 1", 8.32, 0.007),
	creak3 = file(9114840081, PSE, "House Creaks 7", 6.4, 0.0066),
	rope = file(9118714213, PSE, "Rope Creaks Handling Various Creaks 2", 5.27, 0.0068),
	whale1 = file(9113906939, PSE, "Contrabass Clarinet Simulated Whale Sounds 1", 4.88, 0.0534),
	whale3 = file(9113907064, PSE, "Contrabass Clarinet Simulated Whale Sounds 3", 6.62, 0.1038),
	drip1 = file(9126190492, PSE, "Water Drips Into Filled Bowl Cave (a)", 5.01, 0.0556),
	drip2 = file(9126190343, PSE, "Water Drips Into Filled Bowl Cave (b)", 4.58, 0.0648),
	drip3 = file(9126190246, PSE, "Water Drips Into Filled Bowl Cave (c)", 2.67, 0.0735),
	drip4 = file(9126190364, PSE, "Water Drips Into Filled Bowl Cave (d)", 1.95, 0.1429),
	groan1 = file(9116637795, PSE, "Metal Groans 9", 7.18, 0.042),
	groan2 = file(9116638731, PSE, "Metal Groans Twisting Creaking Movement 4", 6.9, 0.1558),
	hull1 = file(9119387133, PSE, "Spacecraft Hull Buckle 8", 5.43, 0.0177),
	hull2 = file(9119387358, PSE, "Spacecraft Hull Buckle 11", 3.02, 0.0129),
	owl1 = file(9117181540, PSE, "Owl Hooting Reverberant Several 1", 5.47, 0.0912),
	owl2 = file(9117181886, PSE, "Owl Hooting Reverberant Several 2", 5.8, 0.0464),
	branch = file(9113582134, PSE, "Branch Snap Wood Stick Crack 5", 1.54, 0.055),
	wings = file(9113443901, PSE, "Bird Flying 1", 6.35, 0.0149),
	thunderFar1 = file(9120018216, PSE, "Thunder Distant Boom Thud Rapid Hits 21", 5.88, 0.0585),
	thunderFar2 = file(9120017047, PSE, "Thunder Distant Boom Thud Rapid Hits 5", 6.72, 0.0449),
	thunderFar3 = file(9120018172, PSE, "Thunder Distant Boom Thud Rapid Hits 20", 4.53, 0.0571),
	thunderNear1 = file(9120016037, PSE, "Thunder Cracks Big Rumbling Blasts Booming 1", 8.78, 0.1938),
	thunderNear2 = file(9120019063, PSE, "Thunder Lightning 4", 9.52, 0.0737),
	glow1 = file(9116395179, PSE, "Magic Glows Soft Clusters Of Chiming Hits 6", 3.23, 0.0122),
	glow2 = file(9116395085, PSE, "Magic Glows Soft Clusters Of Chiming Hits 5", 4.46, 0.0148),

	-- Diving bell
	ironDoor = file(9114883151, PSE, "Iron Doors 4", 7.74, 0.0768),
	elevator = file(9114533169, PSE, "Freight Elevator 1", 9.43, 0.026),
	bubbles = file(9120346478, PSE, "Underwater Movement 601", 5.74, 0.0547),
	airRelease = file(9116496074, PSE, "Medium Pressure Air Release 6", 5.05, 0.0434),

	-- Fishing
	swish1 = file(9113942508, PSE, "Cord Swishes Singles Fast 2", 1.38, 0.0277),
	swish2 = file(9113942732, PSE, "Cord Swishes Singles Fast 6", 1.43, 0.0834),
	swish3 = file(9120669145, PSE, "Whip Swish 3", 1.37, 0.0198),
	reelBuzz = file(9114449412, PSE, "Fishing Reel 19", 1.69, 0.0884),
	reelShort = file(9114452629, PSE, "Fishing Reel 6", 1.32, 0.0602),
	reelDrag = file(9114451373, PSE, "Fishing Reel 14", 3.26, 0.095),
	reelTurn = file(9114454019, PSE, "Fishing Reel 4", 11.06, 0.049),
	plopLight1 = file(9119481268, PSE, "Splashes Small Wet Sloshes Drips 13", 0.94, 0.0183),
	plopLight2 = file(9117947034, PSE, "Puddle Stomps Small Water Splashes 9", 1.24, 0.0299),
	plopHeavy = file(9118710042, PSE, "Rope And Water Heavy Plopping Impacts 4", 2.93, 0.1128),
	thunk1 = file(9119478389, PSE, "Splash Deep Thunking Impact 3", 3.24, 0.1255),
	thunk2 = file(9119481909, PSE, "Splash Thunking Impact 1", 2.3, 0.1601),
	thunk3 = file(9119482201, PSE, "Splash Thunking Impact 5", 2.95, 0.1442),
	bodyRoll = file(9125557770, PSE, "Fish Movement Mid-Low End Burst Bubbles", 3.84, 0.3151),
	ropeStress = file(9118719310, PSE, "Rope Stress 2", 9.42, 0.0045),
	bowStretch = file(9125405369, PSE, "Bow Stretches Wood Creaking", 1.5, 0.0638),
	rodBell = file(9114058995, PSE, "Desk Bell Rings 8", 3.36, 0.0513),
	lineTug = file(9113611449, PSE, "Buggy Whip Light Crack Swish 6", 0.6, 0.0633),
	lineSnap = file(9113612888, PSE, "Buggy Whip Quick Swish Crack 11", 0.44, 0.0192),
	fountain = file(9119293555, PSE, "Small Splash Shallow Water Fountain Pool 1", 2.79, 0.0262),
	yank = file(9118711394, PSE, "Rope And Water Pulling Out Hard Yanks 1", 3.26, 0.2173),
	burst = file(9120585252, PSE, "Water Splash Big Water Splash Dive In 1", 3.61, 0.1469),
	tail1 = file(9117283124, PSE, "Penguins Flop Watery Splatting Impacts 2", 0.75, 0.1205),
	tail2 = file(9119187058, PSE, "Slap And Grab 5", 0.92, 0.0619),

	-- Interface
	click = file(15675032796, RBX, "Roblox_UI_Small_Click", 0.13, 0.0385),
	switch = file(9119717523, PSE, "Switch Click On Or Off Toggle Button 2", 0.23, 0.0508),
	page1 = file(9118835414, PSE, "Scrapbook Open And Turn Pages 2", 1.49, 0.0591),
	page2 = file(9118835637, PSE, "Scrapbook Open And Turn Pages 5", 1.38, 0.0514),
	coins1 = file(9113849492, PSE, "Coins Or Keys Jingle 6", 1.24, 0.0293),
	coins2 = file(9113849445, PSE, "Coins Or Keys Jingle 5", 1.8, 0.0117),
	coinsWood = file(9113849011, PSE, "Coins Drop Wood Table Hits 6", 1.39, 0.0783),
	dullPop = file(9119717950, PSE, "Switch Clicks Metallic Dull Pops 7", 0.29, 0.0285),
	setDown = file(9120000278, PSE, "Thermos Set Down 13", 0.96, 0.0197),

	-- Rewards: one family of strings, harp and piano, all from the Juice Music catalogue of APM
	risingA = file(9043511769, APM, "Rising Together (sting a)", 4.05, 0.0158),
	drifting = file(9045758392, APM, "Gently Drifting Away (sting)", 6.66, 0.1215),
	truthB = file(9043512845, APM, "Quest for the Truth (sting b)", 7.24, 0.0838),
	risingB = file(9043511969, APM, "Rising Together (sting b)", 6.06, 0.0796),
	truthA = file(9043512848, APM, "Quest for the Truth (sting a)", 5.25, 0.1387),
	arrival = file(1840091916, APM, "Arrival (sting)", 7.72, 0.2461),
	levitate = file(9043495328, APM, "Levitate (sting)", 6.24, 0.1022),
	reflect = file(9045758799, APM, "Still Time to Reflect (sting)", 7.26, 0.1112),
	pianoWarm = file(9042154419, APM, "Emotional Cinematic Piano (sting)", 9.3, 0.064),

	-- Music
	graceDay = file(9042150095, APM, "Peaceful Grace (a)", 180.2, 0.047),
	graceNight = file(9042152099, APM, "Peaceful Grace (c)", 177.8, 0.041),
	driftingLong = file(9045754386, APM, "Gently Drifting Away (b)", 122.0, 0.025),
	watercolours = file(9042041264, APM, "Watercolours (a)", 156.4, 0.045),
	reflectLong = file(9045755390, APM, "Still Time to Reflect (c)", 134.3, 0.02),
	oceanic = file(9042042428, APM, "Oceanic (b)", 158.3, 0.042),
	restless = file(1842329220, APM, "The Restless Ocean", 99.4, 0.086),
	caught = file(1839956158, APM, "Caught in Time a", 134.9, 0.051),
	voidDrone = file(9038128309, APM, "Into The Void Drone Mix No Bass", 104.0, 0.068),
	echoes = file(1839853215, APM, "Distant Echoes (b)", 118.6, 0.06),
	mercury = file(9039650215, APM, "Mercury Lake 1", 193.5, 0.068),
} :: { [string]: File }

-- Loops around the player. loud = wanted loudness at full strength. fair = only in dry weather.
Sounds.layers = {
	lap = { file = "lap", loud = 0.02 },
	lapDeep = { file = "lapDeep", loud = 0.022, speed = 0.92 },
	lagoon = { file = "lagoon", loud = 0.02 },
	rolling = { file = "rolling", loud = 0.016 },
	openSea = { file = "openSea", loud = 0.026 },
	marina = { file = "marina", loud = 0.014 },
	gulls = { file = "gullsFar", loud = 0.01, fair = true },
	air = { file = "lake", loud = 0.016 },
	forest = { file = "forest", loud = 0.008 },
	crickets = { file = "crickets", loud = 0.014, fair = true },
	frogs = { file = "frogs", loud = 0.012, fair = true },
	wind = { file = "howl", loud = 0.016, speed = 1.25 },
	howl = { file = "howl", loud = 0.03, speed = 0.9 },
	rain = { file = "rainWater", loud = 0.032 },
	storm = { file = "rainHeavy", loud = 0.042 },
	rainWindow = { file = "rainWindow", loud = 0.02 },
	machinery = { file = "refinery", loud = 0.012, speed = 0.8 },
	rumble = { file = "hollow", loud = 0.03 },
	presence = { file = "eerie", loud = 0.018 },
	trickle = { file = "trickle", loud = 0.008 },
	shimmer = { file = "chimes", loud = 0.013 },
	harmonic = { file = "harmonic", loud = 0.008, speed = 0.8 },
	underwater = { file = "underwater", loud = 0.028 },
}

-- Loops that belong to a thing in the world. range = studs until silence.
Sounds.sources = {
	dock = { file = "lap", loud = 0.045, range = 60 },
	stall = { file = "flag", loud = 0.022, range = 45 },
	bell = { file = "refinery", loud = 0.03, range = 45, speed = 0.6 },
	tank = { file = "underwater", loud = 0.03, range = 35 },
	wash = { file = "bowWash", loud = 0.07, range = 130 },
	bigWash = { file = "sternWash", loud = 0.08, range = 170 },
	engine = { file = "diesel", loud = 0.05, range = 150 },
}

-- BoatId -> what it sounds like. pitch 1 is the diesel as recorded; the rowing boat has no engine.
Sounds.boats = {
	Skiff = { wash = "wash" },
	ReefRunner = { wash = "wash", engine = "engine", pitch = 1.25 },
	KelpCutter = { wash = "wash", engine = "engine", pitch = 1 },
	AbyssCruiser = { wash = "bigWash", engine = "engine", pitch = 0.75 },
}

-- Loops of the fight, on the ears of the angler only.
Sounds.fight = {
	-- The middle of the clip: the start and end are slower and would be heard on every round.
	ratchet = { file = "reelTurn", loud = 0.06, region = { 2, 9.5 } },
	drag = { file = "reelDrag", loud = 0.05, region = { 0.1, 2.5 }, speed = 0.8 },
	strain = { file = "ropeStress", loud = 0.045, region = { 2.3, 5.4 } },
}

-- Music of a fight with a sea monster.
Sounds.battle = { file = "restless", loud = 0.085, region = { 4, 94 } }

-- Single sounds. files: one is picked at random. loud = wanted loudness, spread = random pitch, seconds = cut off,
-- priority decides who gives way when too much sounds at once (see VoicePool).
Sounds.shots = {
	swish = { files = { "swish1", "swish2", "swish3" }, loud = 0.09, spread = 0.08, priority = 5 },
	whirr = { files = { "reelBuzz" }, loud = 0.07, spread = 0.05, seconds = 0.9, priority = 5 },
	reelIn = { files = { "reelShort" }, loud = 0.05, spread = 0.05, priority = 4 },
	plop = { files = { "plopLight1", "plopLight2" }, loud = 0.09, spread = 0.1, priority = 5 },
	plopFar = { files = { "plopHeavy" }, loud = 0.08, spread = 0.1, seconds = 1.6, priority = 5 },
	nibble = { files = { "plopLight1", "plopLight2" }, loud = 0.03, speed = 1.5, spread = 0.15, priority = 3 },
	bite = { files = { "lineTug" }, loud = 0.17, priority = 9 },
	biteBell = { files = { "rodBell" }, loud = 0.09, speed = 1.35, seconds = 0.9, priority = 9 },
	gulp = { files = { "plopHeavy" }, loud = 0.13, speed = 0.85, spread = 0.08, priority = 6 },
	fightSplash = { files = { "thunk1", "thunk2", "thunk3" }, loud = 0.08, spread = 0.12, priority = 4 },
	bodyRoll = { files = { "bodyRoll" }, loud = 0.07, spread = 0.12, seconds = 1.8, priority = 4 },
	creakRod = { files = { "bowStretch" }, loud = 0.07, spread = 0.12, priority = 6 },
	snap = { files = { "lineSnap" }, loud = 0.08, speed = 0.9, priority = 9 },
	escape = { files = { "fountain" }, loud = 0.09, speed = 0.75, priority = 6 },
	burst = { files = { "burst", "yank" }, loud = 0.15, spread = 0.06, priority = 7 },
	tail = { files = { "tail1", "tail2" }, loud = 0.08, spread = 0.1, priority = 7 },

	common = { files = { "risingA" }, loud = 0.05, priority = 8 },
	uncommon = { files = { "drifting" }, loud = 0.07, seconds = 4.5, priority = 8 },
	rare = { files = { "truthB" }, loud = 0.09, priority = 8 },
	epic = { files = { "risingB" }, loud = 0.11, priority = 8 },
	legendary = { files = { "truthA" }, loud = 0.14, priority = 9 },
	secret = { files = { "arrival" }, loud = 0.16, priority = 9 },
	newSpecies = { files = { "levitate" }, loud = 0.07, priority = 8 },
	questDone = { files = { "reflect" }, loud = 0.07, seconds = 5, priority = 8 },
	levelUp = { files = { "pianoWarm" }, loud = 0.09, seconds = 7, priority = 8 },

	click = { files = { "click" }, loud = 0.035, speed = 0.9, spread = 0.03, priority = 6 },
	toggle = { files = { "switch" }, loud = 0.045, speed = 0.9, priority = 6 },
	page = { files = { "page1", "page2" }, loud = 0.055, spread = 0.06, priority = 6 },
	coins = { files = { "coins1", "coins2" }, loud = 0.06, spread = 0.05, priority = 6 },
	purchase = { files = { "coinsWood" }, loud = 0.075, speed = 0.92, priority = 7 },
	error = { files = { "dullPop" }, loud = 0.06, speed = 0.6, priority = 6 },
	good = { files = { "setDown" }, loud = 0.045, priority = 5 },

	gull = { files = { "gull1", "gull2", "gull3" }, loud = 0.05, spread = 0.08, range = 220, priority = 2 },
	buoy = { files = { "buoy" }, loud = 0.05, speed = 0.7, spread = 0.03, range = 260, priority = 2 },
	creak = { files = { "creak1", "creak2", "creak3" }, loud = 0.05, spread = 0.12, range = 60, priority = 2 },
	rope = { files = { "rope" }, loud = 0.045, spread = 0.12, range = 50, priority = 2 },
	whale = {
		files = { "whale1", "whale3" },
		loud = 0.07,
		speed = 0.6,
		spread = 0.08,
		range = 320,
		priority = 2,
	},
	drip = {
		files = { "drip1", "drip2", "drip3", "drip4" },
		loud = 0.07,
		spread = 0.12,
		range = 90,
		priority = 2,
	},
	groan = {
		files = { "groan1", "groan2" },
		loud = 0.06,
		speed = 0.8,
		spread = 0.1,
		range = 220,
		priority = 2,
	},
	hull = {
		files = { "hull1", "hull2" },
		loud = 0.06,
		speed = 0.85,
		spread = 0.1,
		range = 200,
		priority = 2,
	},
	owl = { files = { "owl1", "owl2" }, loud = 0.045, spread = 0.05, range = 200, priority = 2 },
	branch = { files = { "branch" }, loud = 0.04, speed = 0.85, spread = 0.12, range = 120, priority = 2 },
	wings = { files = { "wings" }, loud = 0.04, spread = 0.1, range = 90, priority = 2 },
	glow = {
		files = { "glow1", "glow2" },
		loud = 0.03,
		speed = 0.8,
		spread = 0.12,
		range = 130,
		priority = 2,
	},
	thunderFar = {
		files = { "thunderFar1", "thunderFar2", "thunderFar3" },
		loud = 0.09,
		spread = 0.1,
		priority = 5,
	},
	thunderNear = { files = { "thunderNear1", "thunderNear2" }, loud = 0.16, spread = 0.06, priority = 6 },

	bellDoor = { files = { "ironDoor" }, loud = 0.11, priority = 7 },
	bellRide = { files = { "elevator" }, loud = 0.08, speed = 0.85, priority = 7 },
	bellBubbles = { files = { "bubbles" }, loud = 0.1, speed = 0.8, priority = 7 },
	bellAir = { files = { "airRelease" }, loud = 0.07, priority = 7 },
}

-- Random sounds around the player. every = seconds between two, away = studs, up = height above the water.
Sounds.details = {
	gull = { shot = "gull", every = { 14, 40 }, away = { 60, 160 }, up = { 25, 60 }, fair = true },
	buoy = { shot = "buoy", every = { 35, 90 }, away = { 120, 200 }, up = { 0, 2 } },
	creak = { shot = "creak", every = { 12, 35 }, away = { 8, 25 }, up = { 0, 3 } },
	rope = { shot = "rope", every = { 20, 50 }, away = { 6, 20 }, up = { 1, 5 } },
	owl = { shot = "owl", every = { 35, 90 }, away = { 60, 140 }, up = { 15, 30 }, fair = true },
	branch = { shot = "branch", every = { 25, 70 }, away = { 35, 90 }, up = { 2, 15 } },
	wings = { shot = "wings", every = { 25, 70 }, away = { 15, 50 }, up = { 10, 25 }, fair = true },
	whaleFar = { shot = "whale", every = { 60, 160 }, away = { 160, 260 }, up = { -30, -5 } },
	whale = { shot = "whale", every = { 28, 70 }, away = { 90, 220 }, up = { -30, 10 } },
	groan = { shot = "groan", every = { 25, 60 }, away = { 40, 120 }, up = { -5, 25 } },
	hull = { shot = "hull", every = { 25, 60 }, away = { 60, 140 }, up = { -20, 20 } },
	drip = { shot = "drip", every = { 4, 13 }, away = { 10, 45 }, up = { 0, 8 } },
	glow = { shot = "glow", every = { 10, 28 }, away = { 20, 80 }, up = { 2, 30 } },
}

-- What each place sounds like. layers: name -> strength 0..1. night replaces the whole list.
Sounds.places = {
	SunnyShallows = {
		space = "open",
		day = {
			layers = { lap = 1, marina = 0.8, rolling = 0.6, wind = 0.25, gulls = 1 },
			details = { "gull", "buoy", "creak", "rope" },
			music = "graceDay",
		},
		night = {
			layers = { lap = 1, marina = 0.8, rolling = 0.6, wind = 0.35, crickets = 1 },
			details = { "buoy", "creak", "rope", "owl" },
			music = "graceNight",
		},
	},
	CoralReef = {
		space = "open",
		day = {
			layers = { lagoon = 1, rolling = 0.8, air = 0.5, wind = 0.2, gulls = 0.6 },
			details = { "gull", "wings", "creak" },
			music = "driftingLong",
		},
		night = {
			layers = { lagoon = 1, rolling = 0.7, wind = 0.3, frogs = 1 },
			details = { "creak", "whaleFar", "buoy" },
			music = "watercolours",
		},
	},
	KelpForest = {
		space = "forest",
		day = {
			layers = { lapDeep = 0.8, forest = 1, air = 1, wind = 0.35 },
			details = { "wings", "branch", "creak", "rope" },
			music = "reflectLong",
		},
		night = {
			layers = { lapDeep = 0.8, forest = 1, crickets = 0.6, frogs = 1, wind = 0.4 },
			details = { "owl", "branch", "creak" },
			music = "oceanic",
		},
	},
	MidnightTrench = {
		space = "canyon",
		day = {
			layers = { howl = 0.8, openSea = 0.9, machinery = 1 },
			details = { "groan", "hull", "buoy", "whaleFar" },
			music = "restless",
		},
		night = {
			layers = { howl = 1, openSea = 1, machinery = 1 },
			details = { "groan", "hull", "buoy", "whaleFar" },
			music = "caught",
		},
	},
	CrystalAbyss = {
		space = "canyon",
		day = {
			layers = { openSea = 0.8, howl = 0.4, shimmer = 0.6 },
			details = { "glow", "whaleFar", "hull" },
			music = "echoes",
		},
		night = {
			layers = { openSea = 0.8, howl = 0.5, shimmer = 0.8 },
			details = { "glow", "whaleFar", "hull" },
			music = "echoes",
		},
	},
	MidnightTrenchDeep = {
		space = "cave",
		day = {
			layers = { rumble = 0.75, presence = 1, trickle = 0.6 },
			details = { "whale", "hull", "drip" },
			music = "voidDrone",
		},
	},
	CrystalAbyssDeep = {
		space = "cave",
		day = {
			layers = { rumble = 0.45, trickle = 1, shimmer = 1, harmonic = 1 },
			details = { "drip", "glow", "whale" },
			music = "mercury",
		},
	},
	Hall = {
		space = "hall",
		day = {
			layers = { underwater = 0.5, lap = 0.4 },
			details = { "creak" },
			music = "driftingLong",
		},
	},
}

-- Room sound. Levels in decibels; wet = reverb, low/mid/high = equalizer on everything except the interface.
Sounds.spaces = {
	open = { decay = 1.1, wet = -30, pre = 0.02, bright = 0.6, low = 0, mid = 0, high = 0 },
	forest = { decay = 1.7, wet = -19, pre = 0.03, bright = 0.35, low = 0, mid = 0, high = -3 },
	canyon = { decay = 2.8, wet = -19, pre = 0.08, bright = 0.45, low = 1, mid = 0, high = -1 },
	cave = { decay = 4.8, wet = -11, pre = 0.05, bright = 0.4, low = 2, mid = 0, high = -2 },
	hall = { decay = 2, wet = -15, pre = 0.02, bright = 0.4, low = 0, mid = -1, high = -4 },
	underwater = { decay = 2.4, wet = -14, pre = 0.01, bright = 0.1, low = 3, mid = -12, high = -40 },
}

Sounds.MUSIC_LOUD = 0.03

-- Loaded before anything else, in this order: what a new player hears in the first minute. inWorld come from a
-- place in the world, the others go straight to the ears.
Sounds.first = {
	inWorld = { "swish", "whirr", "plop", "gulp", "fightSplash", "burst", "tail" },
	flat = { "click", "bite", "biteBell", "snap", "common", "uncommon", "coins", "purchase", "error", "page" },
}

-- Gain that brings a recording to the wanted loudness. AudioPlayer.Volume stops at 10.
function Sounds.gain(name: string, loud: number): number
	return math.min(loud / Sounds.files[name].level, 10)
end

return Sounds
