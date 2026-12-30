-- The reel minigame as a pure, deterministic simulation. The client plays it live and sends only when the player
-- pressed and released; the server replays the same steps with the same seed and decides the outcome itself.
-- Only + - * / and comparisons are used, so every device computes exactly the same numbers.
local ReelSim = {}

ReelSim.STEP = 1 / 60
ReelSim.MAX_STEPS = 60 * 60 -- a fight never lasts longer than a minute
local GRACE_STEPS = 60 -- the meter cannot drop in the first second
-- The zone rests at the bottom when nobody plays. The fish stays above it, so doing nothing never wins.
local LOW_MARGIN = 0.03

export type Params = {
	bar: number, -- height of the player's zone
	speed: number, -- how fast the fish follows its target
	hop: number, -- steps between two new targets
	reach: number, -- how far a hop can go
	gain: number, -- meter per second while the fish is inside the zone
	drain: number, -- meter per second while it is outside
}

-- fight 0..1 comes from the rarity, zoneIndex makes deeper fish a little harder, bar comes from the rod.
function ReelSim.params(fight: number, zoneIndex: number, bar: number): Params
	local f = math.clamp(fight + (zoneIndex - 1) * 0.02, 0, 1)
	return {
		bar = bar * (1 - 0.22 * f),
		speed = 1.1 + 2.7 * f,
		hop = math.floor(95 - 55 * f),
		reach = 0.34 + 0.4 * f,
		gain = 0.34 - 0.17 * f,
		drain = 0.13 + 0.12 * f,
	}
end

function ReelSim.new(params: Params, seed: number)
	return {
		params = params,
		seed = seed % 2147483646 + 1,
		step = 0,
		fish = 0.5,
		fishVelocity = 0,
		target = 0.5,
		nextHop = 30,
		bar = 0.5, -- centre of the player's zone
		barVelocity = 0,
		meter = 0.3,
		inside = true,
		outcome = nil :: string?,
	}
end

local function random(sim): number
	sim.seed = sim.seed * 48271 % 2147483647
	return sim.seed / 2147483647
end

local LIFT, GRAVITY, MAX_SPEED = 3.4, 2.9, 1.35

function ReelSim.step(sim, holding: boolean)
	if sim.outcome then
		return
	end
	local params, dt = sim.params, ReelSim.STEP
	sim.step += 1

	if sim.step >= sim.nextHop then
		local offset = (random(sim) * 2 - 1) * params.reach
		local target = sim.fish + offset
		local low = params.bar + LOW_MARGIN
		-- bounce off the ends instead of sticking to them
		if target < low then
			target = 2 * low - target
		elseif target > 0.94 then
			target = 1.88 - target
		end
		sim.target = math.clamp(target, low, 0.94)
		sim.nextHop = sim.step + math.floor(params.hop * (0.6 + 0.8 * random(sim)))
	end
	local wanted = (sim.target - sim.fish) * params.speed
	sim.fishVelocity += (wanted - sim.fishVelocity) * 0.12
	sim.fish = math.clamp(sim.fish + sim.fishVelocity * dt, 0.03, 0.97)

	sim.barVelocity += (if holding then LIFT else -GRAVITY) * dt
	sim.barVelocity = math.clamp(sim.barVelocity * 0.985, -MAX_SPEED, MAX_SPEED)
	sim.bar += sim.barVelocity * dt
	local half = params.bar / 2
	if sim.bar < half then
		sim.bar = half
		sim.barVelocity = if sim.barVelocity < -0.25 then -sim.barVelocity * 0.25 else 0
	elseif sim.bar > 1 - half then
		sim.bar = 1 - half
		sim.barVelocity = 0
	end

	sim.inside = math.abs(sim.fish - sim.bar) <= half + 0.02
	if sim.inside then
		sim.meter += params.gain * dt
	elseif sim.step > GRACE_STEPS then
		sim.meter -= params.drain * dt
	end
	if sim.meter >= 1 then
		sim.meter = 1
		sim.outcome = "won"
	elseif sim.meter <= 0 or sim.step >= ReelSim.MAX_STEPS then
		sim.meter = math.max(sim.meter, 0)
		sim.outcome = "lost"
	end
end

-- toggles: ascending step numbers at which the player changed between released (start) and holding.
-- Returns the outcome after the given number of steps, or nil when the input is malformed or the fight is not over.
function ReelSim.replay(params: Params, seed: number, steps: any, toggles: any): string?
	if
		type(steps) ~= "number"
		or steps ~= steps
		or steps % 1 ~= 0
		or steps < 1
		or steps > ReelSim.MAX_STEPS
	then
		return nil
	end
	if type(toggles) ~= "table" or #toggles > steps then
		return nil
	end
	local last = 0
	for _, at in toggles do
		if type(at) ~= "number" or at % 1 ~= 0 or at <= last or at > steps then
			return nil
		end
		last = at
	end
	local sim = ReelSim.new(params, seed)
	local holding, index = false, 1
	for step = 1, steps do
		if toggles[index] == step then
			holding = not holding
			index += 1
		end
		ReelSim.step(sim, holding)
		if sim.outcome then
			return if step == steps then sim.outcome else nil
		end
	end
	return nil
end

return ReelSim
