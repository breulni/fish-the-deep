-- The mixing desk: every sound goes through one of these buses to the speakers.
--   world (3D, heard by our own listener) + effects -> reverb -+
--   ambience (2D loops)                             ---------- +-> room equalizer -> master
--   music -> music equalizer -> master,  interface -> master
--   master -> compressor -> limiter -> speakers
-- 3D emitters use their own interaction group, so the listener the engine makes by itself never hears them twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared.config.Sounds)

local Mixer = {}

Mixer.GROUP = "FishTheDeep"
local ROOM_FADE = TweenInfo.new(1.6, Enum.EasingStyle.Sine)
local DIVE_FADE = TweenInfo.new(0.25)
local DUCK_FADE = TweenInfo.new(0.7, Enum.EasingStyle.Sine)

local built = false
local buses: { [string]: AudioFader } = {}
local folder: Folder
local listener: AudioListener
local reverb: AudioReverb, room: AudioEqualizer, musicTone: AudioEqualizer
local space: string? = nil
local ducks = {} -- reason -> { music, ambience }

function Mixer.wire(source: Instance, target: Instance, parent: Instance?)
	local link = Instance.new("Wire")
	link.SourceInstance = source
	link.TargetInstance = target
	link.Parent = parent or source
end

local function node(class: string, name: string, props: { [string]: any }?): any
	local object = Instance.new(class) :: any
	object.Name = name
	for key, value in props or {} do
		object[key] = value
	end
	object.Parent = folder
	return object
end

function Mixer.bus(name: string): AudioFader
	return buses[name]
end

local function tween(object: Instance, info: TweenInfo, goal: { [string]: any })
	TweenService:Create(object, info, goal):Play()
end

-- Changes the room around the player. Going under water is a cut, walking into another place a slow fade.
function Mixer.setSpace(name: string)
	if name == space or not built then
		return
	end
	local info = if name == "underwater" or space == "underwater" then DIVE_FADE else ROOM_FADE
	space = name
	local def = Sounds.spaces[name]
	tween(reverb, info, {
		DecayTime = def.decay,
		WetLevel = def.wet,
		LateDelayTime = def.pre,
		DecayRatio = def.bright,
	})
	tween(room, info, { LowGain = def.low, MidGain = def.mid, HighGain = def.high })
	-- Music is not in the room, but a dive still takes the top off it.
	local under = name == "underwater"
	tween(musicTone, info, { MidGain = if under then -6 else 0, HighGain = if under then -24 else 0 })
end

local function applyDucks()
	local music, ambience = 1, 1
	for _, duck in ducks do
		music, ambience = math.min(music, duck.music), math.min(ambience, duck.ambience)
	end
	tween(buses.music, DUCK_FADE, { Volume = music })
	tween(buses.ambience, DUCK_FADE, { Volume = ambience })
end

-- Makes room for something important. The deepest duck wins; nil lifts this one. seconds lifts it by itself.
function Mixer.duck(reason: string, music: number?, ambience: number?, seconds: number?)
	if not built then
		return
	end
	local duck = if music then { music = music, ambience = ambience or 1 } else nil
	ducks[reason] = duck
	applyDucks()
	if duck and seconds then
		task.delay(seconds, function()
			if ducks[reason] == duck then
				ducks[reason] = nil
				applyDucks()
			end
		end)
	end
end

function Mixer.setMuted(muted: boolean)
	if built then
		tween(buses.master, TweenInfo.new(0.3), { Volume = if muted then 0 else 1 })
	end
end

function Mixer.build(parent: Instance?)
	folder = Instance.new("Folder")
	folder.Name = "GameAudio"
	for _, name in { "world", "effects", "ambience", "music", "interface", "master" } do
		buses[name] = node("AudioFader", name)
	end
	reverb = node("AudioReverb", "Room", { WetLevel = -30, DecayTime = 1.1 })
	room = node("AudioEqualizer", "RoomTone", { MidRange = NumberRange.new(350, 2200) })
	musicTone = node("AudioEqualizer", "MusicTone", { MidRange = NumberRange.new(400, 2500) })
	-- Holds loud moments together; the limiter only catches what still comes through, so nothing clips.
	local glue =
		node("AudioCompressor", "Glue", { Threshold = -14, Ratio = 3, Attack = 0.015, Release = 0.25 })
	local ceiling = node("AudioLimiter", "Ceiling", { MaxLevel = -1, Release = 0.08 })
	local speakers = node("AudioDeviceOutput", "Speakers")

	Mixer.wire(buses.world, reverb)
	Mixer.wire(buses.effects, reverb)
	Mixer.wire(reverb, room)
	Mixer.wire(buses.ambience, room)
	Mixer.wire(room, buses.master)
	Mixer.wire(buses.music, musicTone)
	Mixer.wire(musicTone, buses.master)
	Mixer.wire(buses.interface, buses.master)
	Mixer.wire(buses.master, glue)
	Mixer.wire(glue, ceiling)
	Mixer.wire(ceiling, speakers)
	folder.Parent = parent or SoundService

	listener = Instance.new("AudioListener")
	listener.Name = "GameListener"
	listener.AudioInteractionGroup = Mixer.GROUP
	Mixer.wire(listener, buses.world)
	listener.Parent = workspace.CurrentCamera
	-- The engine sometimes replaces the camera; without this the world would fall silent.
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		if workspace.CurrentCamera then
			listener.Parent = workspace.CurrentCamera
		end
	end)
	built = true
	return folder
end

return Mixer
