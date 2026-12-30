-- All audio of this client, built on the Audio API: AudioPlayer wired to the speakers (2D) or to an emitter in
-- the world (3D). A sound that cannot load is silent, never an error.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = script.Parent.Parent
local Fishing = require(Client.Fishing)
local Rarity = require(Shared.config.Rarity)
local Sounds = require(Shared.config.Sounds)
local Species = require(Shared.config.Species)
local Store = require(Client.Store)
local WorldState = require(Shared.WorldState)

local Sound = {}

local FADE = 2.5
local RANGE = 110
local VOICES = 3 -- how many of the same 3D sound can overlap

local mode = "all" -- "all" | "noMusic" | "off"
local speakers: AudioDeviceOutput
local flat = {} -- name -> { player, plays }
local spatial = {} -- name -> { voices, next }
local loops = {} -- name -> AudioPlayer
local musicName: string? = nil

local function wire(source: Instance, target: Instance, parent: Instance)
	local link = Instance.new("Wire")
	link.SourceInstance = source
	link.TargetInstance = target
	link.Parent = parent
end

local function newPlayer(def: any, parent: Instance): AudioPlayer
	local player = Instance.new("AudioPlayer")
	pcall(function()
		player.Asset = def.id
		player.PlaybackSpeed = def.speed or 1
	end)
	player.Volume = def.volume or 0.5
	player.Parent = parent
	return player
end

-- Plays from the start and cuts off after def.length seconds, unless it was restarted in the meantime.
local function start(entry: any, def: any, speed: number?)
	entry.plays += 1
	local this = entry.plays
	local player: AudioPlayer = entry.player
	pcall(function()
		player.PlaybackSpeed = speed or def.speed or 1
		player.TimePosition = 0
		player:Play()
	end)
	if def.length then
		task.delay(def.length, function()
			if entry.plays == this then
				player:Stop()
			end
		end)
	end
end

function Sound.play(name: string, speed: number?)
	local def = Sounds.effects[name]
	if not def or mode == "off" or not speakers then
		return
	end
	local entry = flat[name]
	if not entry then
		entry = { player = newPlayer(def, speakers), plays = 0 }
		wire(entry.player, speakers, entry.player)
		flat[name] = entry
	end
	start(entry, def, speed)
end

local function voice(def: any): any
	local at = Instance.new("Attachment")
	at.Name = "SoundAt"
	at.Parent = workspace.Terrain
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({ [0] = 1, [12] = 0.8, [45] = 0.25, [RANGE] = 0 })
	emitter.Parent = at
	local player = newPlayer(def, at)
	wire(player, emitter, emitter)
	return { at = at, player = player, plays = 0 }
end

-- At a place in the world, so others hear where it happens. Skipped when nobody here could hear it.
function Sound.playAt(name: string, position: Vector3, speed: number?)
	local def = Sounds.effects[name]
	if not def or mode == "off" then
		return
	end
	if (workspace.CurrentCamera.CFrame.Position - position).Magnitude > RANGE then
		return
	end
	local pool = spatial[name]
	if not pool then
		pool = { voices = {}, next = 0 }
		spatial[name] = pool
	end
	pool.next = pool.next % VOICES + 1
	local entry = pool.voices[pool.next]
	if not entry then
		entry = voice(def)
		pool.voices[pool.next] = entry
	end
	entry.at.WorldPosition = position
	start(entry, def, speed)
end

local function loop(name: string, def: any): AudioPlayer
	local player = loops[name]
	if not player then
		player = newPlayer(def, speakers)
		player.Name = name
		player.Looping = true
		player.Volume = 0
		wire(player, speakers, player)
		loops[name] = player
	end
	return player
end

local function fade(player: AudioPlayer, volume: number)
	if volume > 0 and not player.IsPlaying then
		player:Play()
	end
	local tween = TweenService:Create(player, TweenInfo.new(FADE), { Volume = volume })
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and volume == 0 then
			player:Stop()
		end
	end)
	tween:Play()
end

local wanted = {} -- loop name -> target volume, so a fade only starts on a change

local function setLoop(name: string, def: any, on: boolean)
	local volume = if on then def.volume else 0
	if wanted[name] == volume or (volume == 0 and not loops[name]) then
		return
	end
	wanted[name] = volume
	fade(loop(name, def), volume)
end

-- Matches music, sea and rain to where the player is, the weather and the sound setting.
local function refresh()
	local zone = Store.get("zone")
	local deep = zone ~= nil and zone.deep == true
	local tracks = Sounds.zones[zone and zone.id or "SunnyShallows"] or Sounds.zones.SunnyShallows
	local track = if deep and tracks.deep then tracks.deep else tracks.surface
	if musicName and musicName ~= track then
		setLoop(musicName, Sounds.music[musicName], false)
	end
	musicName = track
	setLoop(track, Sounds.music[track], mode == "all")
	setLoop("sea", Sounds.loops.sea, mode ~= "off" and not deep)
	setLoop("rain", Sounds.loops.rain, mode ~= "off" and not deep and WorldState.read().rain)
end

function Sound.mode(): string
	return mode
end

function Sound.setMode(value: string)
	mode = value
	if mode == "off" then
		for _, entry in flat do
			entry.player:Stop()
		end
	end
	refresh()
end

-- One click per bit of line, faster as the fish comes closer.
local reeling = false
local function reelClicks()
	if reeling then
		return
	end
	reeling = true
	task.spawn(function()
		while true do
			local state, sim = Store.get("fishing"), Fishing.sim
			if not state or state.phase ~= "reel" or not sim then
				break
			end
			local meter = math.clamp(sim.meter or 0, 0, 1)
			Sound.play("reelClick", 1.4 + meter * 0.8)
			task.wait((0.24 - meter * 0.18) * (if Fishing.holding then 1 else 1.8))
		end
		reeling = false
	end)
end

-- Buttons everywhere click, without every screen having to ask for it.
local function hookButton(object: Instance)
	if object:IsA("GuiButton") and object.Name ~= "Backdrop" then
		object.Activated:Connect(function()
			Sound.play("click")
		end)
	end
end

function Sound.start()
	speakers = Instance.new("AudioDeviceOutput")
	speakers.Name = "GameSpeakers"
	speakers.Parent = SoundService

	-- The engine makes its own listener, depending on a place setting that scripts cannot read. Only add one when
	-- it is missing, so sounds are never heard twice.
	task.delay(1, function()
		if not game:FindFirstChildWhichIsA("AudioListener", true) then
			local listener = Instance.new("AudioListener")
			listener.Parent = workspace.CurrentCamera
			wire(listener, speakers, listener)
		end
	end)

	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui.DescendantAdded:Connect(hookButton)
	for _, object in gui:GetDescendants() do
		hookButton(object)
	end

	local jingleUntil = 0
	local function jingle(name: string, seconds: number)
		local wait = math.max(0, jingleUntil - os.clock())
		jingleUntil = os.clock() + wait + seconds
		task.delay(wait, Sound.play, name)
	end

	Store.on("bite", function()
		Sound.play("bite")
	end)
	Store.on("fishing", function(state)
		if state and state.phase == "reel" then
			reelClicks()
		end
	end)
	Store.on("catch", function(result)
		local species = result and result.fish and Species.defs[result.fish.s]
		if not species or not Rarity.defs[species.rarity] then
			return
		end
		local rank = Rarity.defs[species.rarity].rank
		jingle(species.rarity, if rank >= 4 then 3 else 0.8)
		if result.isNew then
			jingle("newSpecies", 2)
		end
	end)
	local level, coins
	Store.observe("profile", function(profile)
		if not profile then
			return
		end
		if level and profile.level > level then
			jingle("levelUp", 3)
		end
		if coins and profile.coins > coins then
			for i = 0, 3 do
				task.delay(i * 0.09, Sound.play, "coin", 2.2 + i * 0.15)
			end
		end
		level, coins = profile.level, profile.coins
	end)

	Store.on("zone", refresh)
	task.spawn(function()
		-- Weather changes rarely; a slow look is simpler than following the folder's attributes.
		while true do
			refresh()
			task.wait(2)
		end
	end)
end

return Sound
