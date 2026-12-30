-- The sound of the place itself: layers that cross-fade with zone, time and weather, single sounds at random spots
-- around the player, thunder, and music that comes and goes. What belongs where is decided in shared/SoundScape.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = script.Parent.Parent.Parent
local Mixer = require(script.Parent.Mixer)
local SoundScape = require(Shared.SoundScape)
local Sounds = require(Shared.config.Sounds)
local Store = require(Client.Store)
local Voices = require(script.Parent.Voices)
local WorldState = require(Shared.WorldState)
local Zones = require(Shared.config.Zones)

local Soundscape = {}

local TICK = 0.25
local LAYER_FADE = 3.5
local HALL = { x = { 140, 288 }, z = { 24, 96 }, roof = 45 }
local THUNDER_GAP = { 14, 38 }

local layers = {} -- layer name -> loop
local tracks = {} -- track -> loop
local nextDetail = {} -- detail name -> os.clock()
local music = SoundScape.newMusic(os.clock())
local musicOn = true
local nextThunder = 0
local where: SoundScape.Place = {}
local random = Random.new()

-- Only the terrain knows for sure: caves and docks also lie below the surface without being wet.
local function cameraInWater(position: Vector3, surface: number): boolean
	if position.Y >= surface then
		return false
	end
	local cell = Region3.new(position - Vector3.one * 2, position + Vector3.one * 2):ExpandToGrid(4)
	return workspace.Terrain:ReadVoxels(cell, 4)[1][1][1] == Enum.Material.Water
end

local function underRoof(position: Vector3): boolean
	if
		position.X < HALL.x[1]
		or position.X > HALL.x[2]
		or position.Z < HALL.z[1]
		or position.Z > HALL.z[2]
		or position.Y < -10
	then
		return false
	end
	return workspace:Raycast(position, Vector3.new(0, HALL.roof, 0)) ~= nil
end

local function look(): SoundScape.Place
	local zone, state = Store.get("zone"), WorldState.read()
	local eye = workspace.CurrentCamera.CFrame.Position
	local deep = zone ~= nil and zone.deep == true
	local event = state.eventId
	if
		event and (not zone or state.eventZone ~= zone.id or state.eventEndsAt < workspace:GetServerTimeNow())
	then
		event = nil
	end
	return {
		zoneId = zone and zone.id,
		deep = deep,
		hall = not deep and underRoof(eye),
		night = state.night,
		rain = state.rain,
		event = event,
		underwater = cameraInWater(eye, if deep then Zones.DEEP_Y else 0),
	}
end

local function updateLayers()
	local wanted = SoundScape.layers(where)
	-- First let go, then start, so new layers find room.
	for name, loop in layers do
		if not wanted[name] then
			loop.set(0, if name == "underwater" then 0.4 else LAYER_FADE)
		end
	end
	for name, strength in wanted do
		if not layers[name] then
			layers[name] = Voices.loop(Sounds.layers[name], "ambience", 7)
		end
		layers[name].set(strength, if name == "underwater" then 0.4 else LAYER_FADE)
	end
end

local function updateDetails(now: number)
	local surface = if where.deep then Zones.DEEP_Y else 0
	local eye = workspace.CurrentCamera.CFrame.Position
	local here = {}
	for _, name in SoundScape.details(where) do
		here[name] = true
		local detail = Sounds.details[name]
		if not nextDetail[name] then
			nextDetail[name] = now + detail.every[2] * random:NextNumber(0.15, 1)
		elseif now >= nextDetail[name] then
			nextDetail[name] = now + SoundScape.between(detail.every, random:NextNumber())
			local spot =
				SoundScape.spot(detail, random:NextNumber(), random:NextNumber(), random:NextNumber())
			Voices.shot(
				detail.shot,
				{ position = Vector3.new(eye.X + spot.X, surface + spot.Y, eye.Z + spot.Z) }
			)
		end
	end
	for name in nextDetail do
		if not here[name] then
			nextDetail[name] = nil
		end
	end
end

local function thunder(near: boolean)
	Voices.shot(if near then "thunderNear" else "thunderFar", { speed = if near then 1 else 0.9 })
end

local function updateThunder(now: number)
	if SoundScape.weather(where) ~= "storm" then
		nextThunder = now + SoundScape.between(THUNDER_GAP, random:NextNumber())
	elseif now >= nextThunder then
		nextThunder = now + SoundScape.between(THUNDER_GAP, random:NextNumber())
		thunder(false)
	end
end

local function updateMusic(now: number)
	if not musicOn then
		return
	end
	local playing = music.track
	local action, track = SoundScape.stepMusic(music, where, now, random:NextNumber())
	if action == "stop" and tracks[playing] then
		tracks[playing].set(0, SoundScape.MUSIC_FADE)
	elseif action == "play" and track then
		tracks[track] = tracks[track]
			or Voices.loop({ file = track, loud = Sounds.MUSIC_LOUD, looping = false }, "music", 8)
		tracks[track].set(1, SoundScape.MUSIC_FADE)
	end
end

function Soundscape.update()
	local now = os.clock()
	where = look()
	Mixer.setSpace(SoundScape.space(where))
	updateLayers()
	updateDetails(now)
	updateThunder(now)
	updateMusic(now)
end

-- Turning the music off silences the piece at once; turned on, it starts again after a short while.
function Soundscape.setMusic(on: boolean)
	if on == musicOn then
		return
	end
	musicOn = on
	for _, loop in tracks do
		loop.set(0, 0.8)
	end
	music = SoundScape.newMusic(os.clock())
end

function Soundscape.start()
	-- Weather shows a flash as an effect in the camera. Light first, then the sound, later when it is far away.
	local function onChild(child: Instance)
		if child.Name ~= "RainFlash" then
			return
		end
		local near = SoundScape.weather(where) == "storm" and random:NextNumber() < 0.45
		task.delay(if near then random:NextNumber(0.4, 1.1) else random:NextNumber(1.6, 3.4), thunder, near)
		nextThunder = os.clock() + SoundScape.between(THUNDER_GAP, 1)
	end
	local watching: RBXScriptConnection?
	local function watchCamera()
		if watching then
			watching:Disconnect()
		end
		watching = if workspace.CurrentCamera
			then workspace.CurrentCamera.ChildAdded:Connect(onChild)
			else nil
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
	watchCamera()

	task.spawn(function()
		while true do
			local ok, err = pcall(Soundscape.update)
			if not ok then
				warn("[Soundscape]", err)
				task.wait(5)
			end
			task.wait(TICK)
		end
	end)
end

return Soundscape
