-- The one door to all audio of this client. Names are in config/Sounds.shots; the work is done in audio/:
-- Mixer (buses and room), Voices (playing and limits), Soundscape, WorldSources, FishingSound, InterfaceSound.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FishingFeel = require(Shared.FishingFeel)
local FishingSound = require(script.Parent.audio.FishingSound)
local InterfaceSound = require(script.Parent.audio.InterfaceSound)
local Mixer = require(script.Parent.audio.Mixer)
local MonsterSound = require(script.Parent.audio.MonsterSound)
local Sounds = require(Shared.config.Sounds)
local Soundscape = require(script.Parent.audio.Soundscape)
local Voices = require(script.Parent.audio.Voices)
local WorldSources = require(script.Parent.audio.WorldSources)

local Sound = {}

local mode = "all" -- "all" | "noMusic" | "off"
local started = false

function Sound.play(name: string, speed: number?)
	if started then
		Voices.shot(name, { speed = speed })
	end
end

-- At a place in the world, so others hear where it happens. Skipped when nobody here could hear it.
function Sound.playAt(name: string, position: Vector3, speed: number?, gain: number?)
	if started then
		Voices.shot(name, { position = position, speed = speed, gain = gain })
	end
end

-- The bobber landing after a throw from there.
function Sound.plop(position: Vector3, from: Vector3)
	local gain, speed, far = FishingFeel.plop((position - from).Magnitude)
	Sound.playAt("plop", position, speed, gain)
	Sound.playAt("plopFar", position, 1, far)
end

-- A fish breaking out of the water, or slapping its tail. size 0..1.
function Sound.fish(name: string, position: Vector3, size: number)
	local gain, speed = FishingFeel.weight(size)
	Sound.playAt(name, position, speed, gain)
end

function Sound.mode(): string
	return mode
end

function Sound.setMode(value: string)
	mode = value
	Voices.setMuted(mode == "off")
	Mixer.setMuted(mode == "off")
	Soundscape.setMusic(mode == "all")
	MonsterSound.setMusic(mode == "all")
end

function Sound.start()
	Mixer.build()
	started = true
	Voices.warm(Sounds.first.inWorld, true)
	Voices.warm(Sounds.first.flat, false)
	FishingSound.start()
	InterfaceSound.start()
	MonsterSound.start()
	WorldSources.start()
	Soundscape.start()
end

return Sound
