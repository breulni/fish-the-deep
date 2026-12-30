-- What only the angler hears: ripples while waiting, the bite, the reel and the line during the fight, and the
-- motif of the catch. The throw and the splashes everybody hears come from CastView.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Client = script.Parent.Parent.Parent
local Fishing = require(Client.Fishing)
local FishingFeel = require(Shared.FishingFeel)
local Mixer = require(script.Parent.Mixer)
local Rarity = require(Shared.config.Rarity)
local Sounds = require(Shared.config.Sounds)
local Species = require(Shared.config.Species)
local Store = require(Client.Store)
local Voices = require(script.Parent.Voices)

local FishingSound = {}

local MOTIF_DELAY = 0.45 -- the splash first, then the motif
local CREAK_AT, CREAK_GAP = 0.55, 1.1

local loops: { [string]: any } = {}
local fighting: RBXScriptConnection?
local round = 0
local motifUntil = 0
local random = Random.new()

-- Motifs wait for each other instead of sounding together.
function FishingSound.motif(name: string, delay: number?)
	local now = os.clock()
	local at = math.max(now + (delay or 0), motifUntil)
	local def = Sounds.shots[name] :: any
	motifUntil = at + math.min(def.seconds or Sounds.files[def.files[1]].seconds, 4.5) * 0.8
	task.delay(at - now, Voices.shot, name)
end

local function endFight()
	if fighting then
		fighting:Disconnect()
		fighting = nil
	end
	for _, loop in loops do
		loop.set(0, 0.12)
	end
end

local function fight()
	endFight()
	local strain, nextCreak, last = 0, 0, os.clock()
	fighting = RunService.Heartbeat:Connect(function()
		local sim = Fishing.sim
		local now = os.clock()
		local dt = now - last
		if dt < 0.05 then
			return
		end
		last = now
		if not sim or sim.outcome then
			endFight()
			return
		end
		local strength, pitch = FishingFeel.ratchet(Fishing.holding, sim.inside, sim.meter)
		loops.ratchet.set(strength)
		loops.ratchet.speed(pitch)
		strain = FishingFeel.strain(strain, sim.inside, math.min(dt, 0.2))
		strength, pitch = FishingFeel.strainSound(strain)
		loops.strain.set(strength)
		loops.strain.speed(pitch)
		loops.drag.set(if sim.inside then 0 else 0.3 + 0.7 * strain)
		if strain > CREAK_AT and now >= nextCreak then
			nextCreak = now + CREAK_GAP * random:NextNumber(0.8, 1.2)
			Voices.shot("creakRod", { gain = strain, speed = 0.8 + 0.4 * strain })
		end
	end)
end

local function wait(target: Vector3?)
	round += 1
	local this, since = round, os.clock()
	Mixer.duck("fishing", 0.6, 1)
	task.spawn(function()
		while target do
			local pause, strength = FishingFeel.ripple(os.clock() - since, random:NextNumber())
			task.wait(pause)
			local state = Store.get("fishing")
			if round ~= this or not state or state.phase ~= "waiting" then
				return
			end
			local offset = Vector3.new(random:NextNumber(-3, 3), 0, random:NextNumber(-3, 3))
			Voices.shot("nibble", { position = target + offset, gain = strength * 1.6 })
		end
	end)
end

local function onFishing(state: any)
	local phase = state and state.phase or "idle"
	if phase == "waiting" then
		wait(state.target)
	elseif phase == "reel" then
		Mixer.duck("fishing", 0.3, 0.7)
		fight()
	else
		endFight()
		if phase ~= "casting" then
			Mixer.duck("fishing", nil)
		end
	end
end

local function onCatch(result: any)
	local species = result and result.fish and Species.defs[result.fish.s]
	local rarity = species and Rarity.defs[species.rarity]
	if not rarity then
		return
	end
	local rank = rarity.rank
	Mixer.duck("catch", if rank >= 4 then 0.05 else 0.35, if rank >= 4 then 0.45 else 0.8, 2 + rank)
	FishingSound.motif(species.rarity, MOTIF_DELAY)
	if result.isNew and rank < 5 then
		FishingSound.motif("newSpecies", MOTIF_DELAY)
	end
end

function FishingSound.start()
	for name, def in Sounds.fight do
		loops[name] = Voices.loop(def, "effects", 9)
	end
	Store.on("bite", function()
		Voices.shot("bite")
		task.delay(0.05, Voices.shot, "biteBell")
	end)
	Store.on("fishing", onFishing)
	Store.on("escaped", function()
		Voices.shot("snap")
	end)
	Store.on("catch", onCatch)
end

return FishingSound
