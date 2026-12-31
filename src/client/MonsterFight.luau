-- Runs the fight with a sea monster on this device. Knows nothing about how it looks: views read MonsterFight.sim.
-- Store "fishing" has phase "monster" meanwhile; Store "monster" = { id, at } or nil; Store "monsterEnd" = "won",
-- "lost", "fled" or "cut" at the moment it is over; Store "trophy" = what the server paid for a win.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Api = require(script.Parent.Api)
local MonsterSim = require(Shared.MonsterSim)
local Store = require(script.Parent.Store)

local MonsterFight = {}
MonsterFight.sim = nil :: any -- the running MonsterSim state, nil outside a fight
MonsterFight.at = Vector3.zero

local LOST_SECONDS = 2.4 -- until the character has washed ashore
local presses, waiting, accumulator = {}, nil :: number?, 0

local function close(result: string)
	MonsterFight.sim = nil
	Store.set("monsterEnd", result)
	Store.set("monster", nil)
	Store.set("fishing", { phase = "landing" })
end

local function finish()
	local sim = MonsterFight.sim
	local outcome = sim.outcome
	close(outcome)
	local ok, result = Api.request("monster", { steps = sim.step, presses = presses })
	if ok and result.won then
		Store.set("trophy", result)
	elseif outcome == "won" then
		Store.toast("It got away at the last moment.", "bad")
	elseif outcome == "fled" then
		Store.toast("It has had enough and swims off.", "info")
	else
		task.wait(LOST_SECONDS)
	end
	Store.set("fishing", { phase = "idle" })
end

-- A press counts in the next step. A dodge is never pushed aside by a throw in the same frame.
function MonsterFight.press(kind: number)
	if MonsterFight.sim and not (kind == MonsterSim.HIT and waiting) then
		waiting = kind
	end
end

-- Only while it is still rising from the water.
function MonsterFight.cut()
	local sim = MonsterFight.sim
	if not sim or sim.phase ~= "intro" then
		return
	end
	close("cut")
	Api.try("monster", { cut = true })
	Store.set("fishing", { phase = "idle" })
end

local function step(dt: number)
	local sim = MonsterFight.sim
	if not sim then
		return
	end
	-- A frozen window simply continues where it stopped.
	accumulator = math.min(accumulator + dt, 0.25)
	while accumulator >= MonsterSim.STEP and not sim.outcome do
		accumulator -= MonsterSim.STEP
		local press = waiting
		waiting = nil
		if press then
			table.insert(presses, MonsterSim.encode(sim.step + 1, press))
		end
		MonsterSim.step(sim, press)
	end
	if sim.outcome then
		task.spawn(finish)
	end
end

function MonsterFight.start()
	Store.on("monsterBite", function(bite)
		Store.set("screen", nil)
		presses, waiting, accumulator = {}, nil, 0
		MonsterFight.sim = MonsterSim.new(bite.params, bite.seed)
		MonsterFight.at = bite.at
		Store.set("monster", { id = bite.id, at = bite.at })
		Store.set("fishing", { phase = "monster" })
	end)
	-- The server gave up on this round: the character is gone or the fight took too long.
	Store.on("reelTimeout", function()
		if MonsterFight.sim then
			MonsterFight.sim = nil
			Store.set("monsterEnd", "lost")
			Store.set("monster", nil)
		end
	end)
	RunService.RenderStepped:Connect(step)
end

return MonsterFight
