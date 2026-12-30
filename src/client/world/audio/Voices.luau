-- Plays the sounds of config/Sounds: short ones from a pool, loops as a handle with volume and speed. Everything
-- asks VoicePool for room first. A sound that cannot load stays silent, never an error.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Mixer = require(script.Parent.Mixer)
local Sounds = require(Shared.config.Sounds)
local VoicePool = require(Shared.VoicePool)

local Voices = {}

Voices.MAX = 24
local COPIES = 3 -- how often the same recording can overlap itself
local RANGE = 120
local INTERFACE = {
	click = true,
	toggle = true,
	page = true,
	coins = true,
	purchase = true,
	error = true,
	good = true,
	questDone = true,
	levelUp = true,
}

local pool = VoicePool.new(Voices.MAX)
local playing: { [any]: () -> () } = {} -- key -> stops it, for when something more important needs the room
local shelves = {} -- file and place -> { copies, next }
local muted = false
local random = Random.new()

local function ask(key: any, priority: number, seconds: number, stop: () -> ()): boolean
	local ok, victim = VoicePool.ask(pool, key, priority, seconds, os.clock())
	if victim ~= nil and playing[victim] then
		playing[victim]()
		playing[victim] = nil
	end
	if ok then
		playing[key] = stop
	end
	return ok
end

local function newPlayer(name: string, parent: Instance): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.Asset = Sounds.files[name].id
	player.Parent = parent
	return player
end

local function newEmitter(range: number, parent: Instance): AudioEmitter
	local emitter = Instance.new("AudioEmitter")
	emitter.AudioInteractionGroup = Mixer.GROUP
	emitter:SetDistanceAttenuation({
		[0] = 1,
		[range * 0.12] = 0.8,
		[range * 0.4] = 0.3,
		[range * 0.7] = 0.08,
		[range] = 0,
	})
	emitter.Parent = parent
	return emitter
end

local function newAnchor(parent: Instance?): Attachment
	local at = Instance.new("Attachment")
	at.Name = "SoundAt"
	at.Parent = parent or workspace.Terrain
	return at
end

local function newCopy(file: string, bus: string, range: number?): any
	if not range then
		local player = newPlayer(file, Mixer.bus(bus))
		Mixer.wire(player, Mixer.bus(bus))
		return { player = player, busyUntil = 0 }
	end
	local at = newAnchor()
	local player = newPlayer(file, at)
	Mixer.wire(player, newEmitter(range, at))
	return { player = player, at = at, busyUntil = 0 }
end

-- A free copy, else a new one, else the one that started longest ago.
local function takeCopy(file: string, bus: string, range: number?): any
	local id = file .. "/" .. (if range then `3d{range}` else bus)
	local shelf = shelves[id]
	if not shelf then
		shelf = {}
		shelves[id] = shelf
	end
	local oldest
	for _, copy in shelf do
		if copy.busyUntil <= os.clock() then
			return copy
		end
		if not oldest or copy.busyUntil < oldest.busyUntil then
			oldest = copy
		end
	end
	if #shelf < COPIES then
		local copy = newCopy(file, bus, range)
		table.insert(shelf, copy)
		return copy
	end
	return oldest
end

export type Options = { position: Vector3?, speed: number?, gain: number?, priority: number? }

-- One sound, by its name in Sounds.shots. With a position it comes from there, otherwise from everywhere.
function Voices.shot(name: string, options: Options?)
	local def = Sounds.shots[name] :: any
	if not def or muted then
		return
	end
	local o: Options = options or {}
	local range = if o.position then def.range or RANGE else nil
	if o.position and (workspace.CurrentCamera.CFrame.Position - o.position).Magnitude > range :: number then
		return
	end
	local file = def.files[random:NextInteger(1, #def.files)]
	local copy = takeCopy(file, if INTERFACE[name] then "interface" else "effects", range)
	local spread = def.spread or 0
	local speed = (def.speed or 1) * (o.speed or 1) * (1 + random:NextNumber(-spread, spread))
	local seconds = Sounds.files[file].seconds / speed
	seconds = if def.seconds then math.min(def.seconds, seconds) else seconds
	local player: AudioPlayer = copy.player
	if not ask(copy, o.priority or def.priority or 3, seconds, function()
		player:Stop()
	end) then
		return
	end
	if copy.at then
		copy.at.WorldPosition = o.position
	end
	local ends = os.clock() + seconds
	copy.busyUntil = ends
	if copy.fading then
		copy.fading:Cancel()
		copy.fading = nil
	end
	player:Stop()
	player.PlaybackSpeed = speed
	player.Volume = math.min(Sounds.gain(file, def.loud) * (o.gain or 1), 10)
	player.TimePosition = 0
	player:Play()
	if def.seconds and seconds == def.seconds then
		-- Fade the last bit instead of cutting it off.
		task.delay(seconds * 0.7, function()
			if copy.busyUntil == ends then
				copy.fading = TweenService:Create(player, TweenInfo.new(seconds * 0.3), { Volume = 0 })
				copy.fading:Play()
			end
		end)
	end
end

-- A loop that stays silent and costs nothing until it gets a volume. def comes from Sounds.layers, sources, fight.
-- Give a parent (part) to make it sound from there, otherwise a bus name.
function Voices.loop(def: any, bus: string, priority: number, parent: Instance?): any
	local loop = { strength = 0 }
	local at = if parent then newAnchor(parent) else nil
	local player = newPlayer(def.file, at or Mixer.bus(bus))
	Mixer.wire(player, if at then newEmitter(def.range or RANGE, at) else Mixer.bus(bus))
	player.Looping = def.looping ~= false
	player.Volume = 0
	player.PlaybackSpeed = def.speed or 1
	if def.region then
		player.LoopRegion = NumberRange.new(def.region[1], def.region[2])
	end
	local full = Sounds.gain(def.file, def.loud)
	local tween: Tween?

	local function halt()
		loop.on = false
		if tween then
			tween:Cancel()
			tween = nil
		end
		player:Stop()
	end

	-- strength 0..1. Silent loops give their place back.
	function loop.set(strength: number, fade: number?)
		strength = if muted then 0 else strength
		if strength == loop.strength and (strength == 0 or loop.on) then
			return
		end
		if strength > 0 and not loop.on then
			if not ask(loop, priority, math.huge, halt) then
				loop.strength = 0
				return
			end
			loop.on = true
			-- Not all from the start, or every loop would repeat in step with the others.
			local region = def.region or { 0, Sounds.files[def.file].seconds * 0.9 }
			player.TimePosition = if def.looping == false then 0 else random:NextNumber(region[1], region[2])
			player:Play()
		end
		loop.strength = strength
		if not loop.on then
			return
		end
		if tween then
			tween:Cancel()
			tween = nil
		end
		if fade and fade > 0 then
			local new = TweenService:Create(player, TweenInfo.new(fade), { Volume = full * strength })
			tween = new
			new.Completed:Once(function(state)
				if state == Enum.PlaybackState.Completed and loop.strength == 0 then
					VoicePool.release(pool, loop)
					playing[loop] = nil
					halt()
				end
			end)
			new:Play()
		else
			player.Volume = full * strength
			if strength == 0 then
				VoicePool.release(pool, loop)
				playing[loop] = nil
				halt()
			end
		end
	end

	function loop.speed(value: number)
		player.PlaybackSpeed = (def.speed or 1) * value
	end

	function loop.destroy()
		VoicePool.release(pool, loop)
		playing[loop] = nil
		if tween then
			tween:Cancel()
		end
		(at or player):Destroy()
	end

	return loop
end

-- Loads the copies of these sounds now, so the first cast or bite is not late.
function Voices.warm(names: { string }, inWorld: boolean)
	for _, name in names do
		local def = Sounds.shots[name] :: any
		for _, file in def.files do
			local range = if inWorld then def.range or RANGE else nil
			takeCopy(file, if INTERFACE[name] then "interface" else "effects", range)
		end
	end
end

function Voices.setMuted(value: boolean)
	muted = value
	if muted then
		for _, stop in playing do
			stop()
		end
		playing = {}
		pool = VoicePool.new(Voices.MAX)
	end
end

function Voices.count(): number
	return VoicePool.count(pool, os.clock())
end

return Voices
