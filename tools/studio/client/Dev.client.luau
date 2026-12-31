-- Studio only: lets a test drive this client through the same code a player uses.
-- ReplicatedStorage.DevClient:Invoke("auto", true) plays every fight like an average player.
-- Lives outside the Rojo project on purpose, so it can never end up in the published place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Client = script.Parent.Parent:WaitForChild("Client")
local Api = require(Client:WaitForChild("Api"))
local Fishing = require(Client:WaitForChild("Fishing"))
local MonsterFight = require(Client:WaitForChild("MonsterFight"))
local MonsterSim = require(ReplicatedStorage:WaitForChild("Shared").MonsterSim)
local Store = require(Client:WaitForChild("Store"))

local auto = false
RunService.Heartbeat:Connect(function()
	local sim = Fishing.sim
	if auto and sim then
		local ahead = sim.fish - sim.bar - sim.barVelocity * 0.22
		if ahead > 0.02 then
			Fishing.holding = true
		elseif ahead < -0.02 then
			Fishing.holding = false
		end
	end
	local fight = MonsterFight.sim
	if auto and fight and fight.phase ~= "intro" then
		if fight.phase == "windup" then
			if fight.left < 26 and fight.lane == 0 then
				MonsterFight.press(if fight.side == 1 then MonsterSim.LEFT else MonsterSim.RIGHT)
			end
		elseif fight.cool == 0 then
			MonsterFight.press(MonsterSim.HIT)
		end
	end
end)

local commands = {}
function commands.auto(on)
	auto = on
	return auto
end
function commands.cast()
	Fishing.cast()
	return Store.get("fishing")
end
-- Stops the fight at this phase with this share of it gone, for pictures. freeze() lets it go on.
local realStep = MonsterSim.step
function commands.freeze(phase, share)
	MonsterSim.step = realStep
	if not phase then
		return
	end
	local deadline = os.clock() + 25
	while os.clock() < deadline do
		local sim = MonsterFight.sim
		if sim and sim.phase == phase and 1 - sim.left / sim.length >= share then
			MonsterSim.step = function() end
			return table.clone(sim)
		end
		RunService.Heartbeat:Wait()
	end
	return nil
end
-- What the running fight with a monster looks like.
function commands.fight()
	local sim = MonsterFight.sim
	return if sim then table.clone(sim) else nil
end
function commands.get(key)
	return Store.get(key)
end
function commands.set(key, value)
	Store.set(key, value)
end
function commands.request(action, payload)
	return { Api.request(action, payload) }
end
-- Casts and reels until count fish were landed or seconds passed.
function commands.fish(count, seconds)
	auto = true
	local deadline, landed, log = os.clock() + seconds, 0, {}
	local stop = Store.on("catch", function(result)
		landed += 1
		table.insert(
			log,
			result.fish.s .. (if result.fish.m then "*" .. result.fish.m else "") .. " " .. result.value
		)
	end)
	while landed < count and os.clock() < deadline do
		if (Store.get("fishing") or {}).phase == "idle" then
			Fishing.cast()
		end
		task.wait(0.2)
	end
	stop()
	return { landed = landed, log = log }
end

local bridge = Instance.new("BindableFunction")
bridge.Name = "DevClient"
bridge.OnInvoke = function(name, ...)
	return commands[name](...)
end
bridge.Parent = ReplicatedStorage
