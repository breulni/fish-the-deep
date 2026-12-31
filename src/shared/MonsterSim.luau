-- The fight with a sea monster as a pure, deterministic simulation, made like ReelSim: the client plays it live and
-- sends only when it pressed what, the server replays the same steps with the same seed and decides who won.
-- So a slow connection never costs a heart, and a client can never claim a hit it did not land.
--
-- The monster leans to one side (windup) and comes down on that side and the middle. Whoever is on the other side at
-- that moment is safe, and then it lies open for a moment: every hit counts three times.
local MonsterSim = {}

MonsterSim.STEP = 1 / 60
MonsterSim.MAX_STEPS = 60 * 90
MonsterSim.HEARTS = 3
MonsterSim.INTRO = 150 -- it rises from the water; nothing counts yet
MonsterSim.LEFT, MonsterSim.RIGHT, MonsterSim.HIT = 1, 2, 3

local DODGE_STEPS = 40 -- how long a leap keeps you on one side
local DODGE_REST = 6
local HIT_COOL = 20 -- steps between two hits
local HIT_BUFFER = 9 -- a tap that comes a little early still counts
local HIT_ROOT = 8 -- no leaping right after a throw
local OPEN_DAMAGE = 3
local STAGGER = 45 -- extra rest after the player was hit
local RAGE_AT = 1 / 3 -- below this share of its health everything goes faster
local RAGE_PACE = 0.85
local COMBO_PACE = 0.8
local FIRST_HEALTH, FIRST_PACE = 0.55, 1.2 -- gentle until the player has beaten one

export type Params = {
	health: number,
	power: number, -- damage of a normal hit
	windup: number, -- steps of warning before it comes down
	rest: number,
	open: number,
	combo: number, -- chance that a second attack follows at once
}

-- rodRank 1 is the wooden rod. A better rod hits harder.
function MonsterSim.params(def: any, rodRank: number, first: boolean?): Params
	local pace = if first then FIRST_PACE else 1
	return {
		health = def.health * (if first then FIRST_HEALTH else 1),
		power = 1 + 0.15 * (rodRank - 1),
		windup = math.floor(def.windup * pace),
		rest = def.rest,
		open = math.floor(def.open * pace),
		combo = if first then 0 else def.combo,
	}
end

function MonsterSim.new(params: Params, seed: number)
	return {
		params = params,
		seed = seed % 2147483646 + 1,
		step = 0,
		phase = "intro", -- "intro", "rest", "windup" or "open"
		left = MonsterSim.INTRO, -- steps until the phase ends
		length = MonsterSim.INTRO,
		side = 0, -- the side it attacks: -1 left, 1 right
		again = false, -- a second attack follows this one
		health = params.health,
		hearts = MonsterSim.HEARTS,
		lane = 0, -- where the player is: -1 left, 0 middle, 1 right
		laneLeft = 0,
		busy = 0,
		cool = 0,
		queued = false,
		-- Counters for the views, which only look for a change.
		landed = 0,
		heavy = false, -- the last hit was on an open monster
		taken = 0,
		dodged = 0,
		outcome = nil :: string?,
	}
end

local function random(sim): number
	sim.seed = sim.seed * 48271 % 2147483647
	return sim.seed / 2147483647
end

function MonsterSim.raging(sim): boolean
	return sim.health <= sim.params.health * RAGE_AT
end

local function enter(sim, phase: string, steps: number)
	sim.phase, sim.left, sim.length = phase, steps, steps
end

local function attack(sim, pace: number)
	if MonsterSim.raging(sim) then
		pace *= RAGE_PACE
	end
	sim.side = if random(sim) < 0.5 then -1 else 1
	enter(sim, "windup", math.floor(sim.params.windup * pace))
end

local function rest(sim, extra: number)
	local pace = if MonsterSim.raging(sim) then RAGE_PACE else 1
	enter(sim, "rest", math.floor(sim.params.rest * pace * (0.7 + 0.6 * random(sim))) + extra)
end

local function comeDown(sim)
	if sim.lane == -sim.side then
		sim.dodged += 1
		if sim.again then
			sim.again = false
			attack(sim, COMBO_PACE)
		else
			enter(sim, "open", sim.params.open)
		end
		return
	end
	sim.taken += 1
	sim.hearts -= 1
	sim.again = false
	if sim.hearts <= 0 then
		sim.outcome = "lost"
	else
		rest(sim, STAGGER)
	end
end

local function hit(sim)
	sim.cool, sim.busy, sim.queued = HIT_COOL, math.max(sim.busy, HIT_ROOT), false
	sim.landed += 1
	sim.heavy = sim.phase == "open"
	sim.health -= sim.params.power * (if sim.heavy then OPEN_DAMAGE else 1)
	if sim.health <= 0 then
		sim.health = 0
		sim.outcome = "won"
	end
end

-- press: LEFT, RIGHT, HIT or nil
function MonsterSim.step(sim, press: number?)
	if sim.outcome then
		return
	end
	sim.step += 1
	sim.busy = math.max(sim.busy - 1, 0)
	sim.cool = math.max(sim.cool - 1, 0)
	if sim.laneLeft > 0 then
		sim.laneLeft -= 1
		if sim.laneLeft == 0 then
			sim.lane = 0
		end
	end
	if sim.phase ~= "intro" then
		if press == MonsterSim.HIT then
			if sim.cool <= HIT_BUFFER then
				sim.queued = true
			end
		elseif press and sim.busy == 0 then
			sim.lane = if press == MonsterSim.LEFT then -1 else 1
			sim.laneLeft = DODGE_STEPS
			sim.busy = DODGE_STEPS + DODGE_REST
		end
		-- In the air you cannot throw, so mashing everything at once does not work.
		if sim.queued and sim.cool == 0 and sim.lane == 0 then
			hit(sim)
			if sim.outcome then
				return
			end
		end
	end
	sim.left -= 1
	if sim.left <= 0 then
		if sim.phase == "windup" then
			comeDown(sim)
		elseif sim.phase == "rest" then
			sim.again = random(sim) < sim.params.combo
			attack(sim, 1)
		else
			rest(sim, 0)
		end
	end
	if not sim.outcome and sim.step >= MonsterSim.MAX_STEPS then
		sim.outcome = "fled" -- it has had enough and swims off
	end
end

function MonsterSim.encode(step: number, press: number): number
	return step * 4 + press
end

-- presses: ascending encoded numbers, at most one per step. Returns the outcome after exactly `steps` steps, or nil
-- when the input is malformed or the fight is not over then.
function MonsterSim.replay(params: Params, seed: number, steps: any, presses: any): string?
	if
		type(steps) ~= "number"
		or steps ~= steps
		or steps % 1 ~= 0
		or steps < 1
		or steps > MonsterSim.MAX_STEPS
	then
		return nil
	end
	if type(presses) ~= "table" or #presses > steps then
		return nil
	end
	local last = 0
	for _, code in presses do
		if type(code) ~= "number" or code ~= code or code % 1 ~= 0 then
			return nil
		end
		local at, press = code // 4, code % 4
		if at <= last or at > steps or press == 0 then
			return nil
		end
		last = at
	end
	local sim = MonsterSim.new(params, seed)
	local index = 1
	for step = 1, steps do
		local press = nil
		local code = presses[index]
		if code and code // 4 == step then
			press = code % 4
			index += 1
		end
		MonsterSim.step(sim, press)
		if sim.outcome then
			return if step == steps then sim.outcome else nil
		end
	end
	return nil
end

return MonsterSim
