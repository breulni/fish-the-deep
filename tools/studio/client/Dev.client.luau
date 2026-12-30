-- Studio only: lets a test drive this client through the same code a player uses.
-- ReplicatedStorage.DevClient:Invoke("auto", true) plays every fight like an average player.
-- Lives outside the Rojo project on purpose, so it can never end up in the published place.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Client = script.Parent.Parent:WaitForChild("Client")
local Api = require(Client:WaitForChild("Api"))
local Fishing = require(Client:WaitForChild("Fishing"))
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
